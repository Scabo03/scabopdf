//
//  GuideVoiceOverGate.swift
//  ScaboApp — il CANCELLO DI VOICEOVER della guida su iPhone e iPad (decisione 47): dice al motore quando la voce della
//  guida può parlare senza sovrapporsi a VoiceOver, e gli dice subito quando VoiceOver riprende a parlare per un'azione della
//  persona.
//
//  ── Il meccanismo ─────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  iOS non dice a un'app quando VoiceOver ha finito di parlare. Dice però due cose: quando il fuoco di VoiceOver si sposta
//  (`elementFocusedNotification`, anche per i fuochi chiesti dall'app) e quando un ANNUNCIO dell'app è stato pronunciato
//  per intero (`announcementDidFinishNotification`, con l'esito). E un annuncio a priorità bassa si mette IN CODA a ciò che
//  VoiceOver sta dicendo. Da qui la regola:
//
//   1. silenzio: nessuno spostamento di fuoco, nessun cambio di schermata o d'orientamento, nessun testo reimpaginato per
//      almeno `quietPeriod` secondi (gli eventi li porta anche l'ospite, `noteActivity`);
//   2. sentinella: un annuncio brevissimo, a priorità bassa, che VoiceOver pronuncia DOPO quello che sta dicendo (anche il
//      suggerimento che arriva un attimo dopo il nome di un elemento);
//   3. quando VoiceOver dice di aver pronunciato la sentinella per intero, VoiceOver tace: la guida parla. Se la sentinella
//      è interrotta (la persona si è mossa) o un evento arriva nel frattempo, si ricomincia dal punto 1.
//
//  Ogni evento che fa parlare VoiceOver mentre la guida parla ferma la guida subito (il motore la ferma con una dissolvenza
//  di 60 ms). Con VoiceOver spento il cancello è sempre aperto. Un tetto di sicurezza (`sentinelTimeout`) apre il cancello
//  anche se la conferma della sentinella non arriva mai, perché la guida non resti muta per sempre.
//
//  Quale testo usare per la sentinella l'ha deciso la sonda del giro (`GuideProbe`, prova `GuideUITests`, VoiceOver vero
//  sull'iPad iOS 27 del simulatore, 14 dicembre 2026): tutte le candidate (spazio indivisibile, spazio, unione di parola,
//  punto, punto medio) ricevono la conferma di fine, e a VoiceOver occupato da una frase lunga la conferma arriva solo alla
//  fine della frase (11-12 secondi: in coda davvero). A VoiceOver zitto l'«unione di parola» (U+2060) si conferma in 103 ms,
//  le altre in 0,7-1,2 s (VoiceOver vi dice qualcosa): la sentinella è l'unione di parola, che non si sente. Nota della
//  sonda: pubblicare la sentinella fa arrivare «interrotto» alla conferma di un annuncio dell'app ancora in lettura, anche
//  se VoiceOver lo legge fino in fondo; nessuna parte dell'app dipende da quella conferma (verificato nel giro).
//

import ScaboGuide
import UIKit

final class GuideVoiceOverGateIOS: GuideVoiceOverGate {

    /// Silenzio richiesto prima della sentinella.
    var quietPeriod: TimeInterval = 0.9
    /// Dopo quanto una sentinella senza risposta si manda di nuovo (potrebbe essersi persa).
    var sentinelTimeout: TimeInterval = 10
    /// Quante sentinelle senza risposta al più, prima che la guida parli comunque (l'ultima difesa contro un avviso perso: circa
    /// 50 secondi). Prima del giro di revisione il cancello apriva alla prima scadenza, dopo 10 secondi, e la guida poteva
    /// partire sopra VoiceOver che leggeva ancora un paragrafo lungo (la sonda ha misurato 11-12 secondi per una frase lunga).
    var maxSentinels = 5
    private var sentinelsSent = 0
    /// Il testo della sentinella (vedi l'intestazione).
    var sentinelText = GuideVoiceOverGateIOS.defaultSentinel
    /// L'unione di parola (U+2060): in coda come ogni annuncio a priorità bassa, e muta (vedi l'intestazione).
    static let defaultSentinel = "\u{2060}"

    /// Chiamato a ogni attività di VoiceOver: il motore ferma la voce.
    var onActivity: (() -> Void)?
    /// Diario della sonda (solo le prove): «evento:dettaglio».
    var trace: ((String) -> Void)?

    private var ready: (() -> Void)?
    private var lastActivity = ProcessInfo.processInfo.systemUptime
    private var sentinelPostedAt: TimeInterval?
    private var check: DispatchWorkItem?
    private var observers: [NSObjectProtocol] = []

    init() {
        // Le notifiche arrivano sulla coda principale: si resta sul filo principale.
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil, queue: .main) {
            [weak self] _ in MainActor.assumeIsolated { self?.noteActivity("fuoco") }
        })
        observers.append(center.addObserver(forName: UIAccessibility.announcementDidFinishNotification, object: nil,
                                            queue: .main) { [weak self] note in
            let said = note.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String
            let ok = (note.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? NSNumber)?.boolValue ?? false
            MainActor.assumeIsolated { self?.announcementFinished(said: said, ok: ok) }
        })
        observers.append(center.addObserver(forName: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil,
                                            queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.noteActivity("voiceover") } })
        observers.append(center.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: .main) {
            [weak self] _ in MainActor.assumeIsolated { self?.noteActivity("orientamento") }
        })
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
        check?.cancel()
    }

    // MARK: - GuideVoiceOverGate

    func whenQuiet(_ ready: @escaping () -> Void) {
        self.ready = ready
        schedule(after: 0)
    }

    func cancel() {
        ready = nil
        sentinelPostedAt = nil
        sentinelsSent = 0
        check?.cancel()
        check = nil
    }

    // MARK: - Attività

    /// Un evento che fa (o farà) parlare VoiceOver: fuoco, schermata, orientamento, testo reimpaginato, un annuncio dell'app.
    func noteActivity(_ what: String) {
        lastActivity = ProcessInfo.processInfo.systemUptime
        sentinelPostedAt = nil
        sentinelsSent = 0
        trace?("attivita:\(what)")
        guard UIAccessibility.isVoiceOverRunning || what == "voiceover" else { return }
        onActivity?()
        if ready != nil { schedule(after: quietPeriod) }
    }

    // MARK: - Il ciclo

    private func schedule(after delay: TimeInterval) {
        check?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.evaluate() }
        check = item
        DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
    }

    private func evaluate() {
        guard ready != nil else { return }
        guard UIAccessibility.isVoiceOverRunning else {
            trace?("aperto:voiceover-spento")
            open()
            return
        }
        let now = ProcessInfo.processInfo.systemUptime
        let quietFor = now - lastActivity
        if quietFor < quietPeriod {
            schedule(after: quietPeriod - quietFor)
            return
        }
        if let posted = sentinelPostedAt {
            if now - posted >= sentinelTimeout {
                if sentinelsSent >= maxSentinels {
                    trace?("aperto:tetto")
                    open()
                } else {
                    // Nessuna risposta: forse VoiceOver legge ancora (un paragrafo lungo), forse la sentinella si è persa.
                    // Se ne manda un'altra, che VoiceOver mette in coda come la prima.
                    trace?("sentinella:scaduta")
                    sentinelPostedAt = nil
                    schedule(after: 0)
                }
            } else {
                schedule(after: sentinelTimeout - (now - posted))
            }
            return
        }
        sentinelsSent += 1
        sentinelPostedAt = now
        trace?("sentinella:inviata")
        let text = NSAttributedString(string: sentinelText, attributes: [
            .accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low,
        ])
        UIAccessibility.post(notification: .announcement, argument: text)
        schedule(after: sentinelTimeout)
    }

    private func announcementFinished(said: String?, ok: Bool) {
        guard said == sentinelText, let posted = sentinelPostedAt else { return }
        let ms = Int((ProcessInfo.processInfo.systemUptime - posted) * 1000)
        trace?("sentinella:\(ok ? "finita" : "interrotta"):\(ms)ms")
        guard ready != nil else { return }
        if ok {
            open()
        } else {
            // Interrotta: VoiceOver ha ripreso a parlare per qualcos'altro; si ricomincia dal silenzio.
            sentinelPostedAt = nil
            lastActivity = ProcessInfo.processInfo.systemUptime
            schedule(after: quietPeriod)
        }
    }

    private func open() {
        check?.cancel()
        check = nil
        sentinelPostedAt = nil
        sentinelsSent = 0
        let r = ready
        ready = nil
        r?()
    }
}
