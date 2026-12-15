//
//  GuideVoiceOverGate.swift
//  ScaboApp — il CANCELLO DI VOICEOVER della guida su iPhone e iPad (decisione 47): dice al motore quando la voce della
//  guida può parlare senza sovrapporsi a VoiceOver, e gli dice subito quando VoiceOver riprende a parlare per un'azione della
//  persona.
//
//  ── La regola (decisione del maintainer, 15 dicembre 2026) ────────────────────────────────────────────────────────────
//
//  Le frasi della guida hanno la precedenza sulla coda di VoiceOver. Quando la guida deve parlare:
//
//   1. si aspetta il cursore: se una schermata, un contenitore o un salto lo stanno per spostare (`expectFocus`, o il cursore è
//      ancora fuori dalla schermata di adesso: `isFocusCurrent`), la guida non parte prima che arrivi, altrimenti VoiceOver la
//      taglierebbe leggendo il nuovo elemento; al più `focusWait`;
//   2. si lascia dire la parte essenziale: il nome dell'elemento appena raggiunto, o l'inizio del blocco, dal testo
//      dell'elemento (`GuideEssentialSpeech`) e dalla velocità di VoiceOver;
//   3. si zittisce VoiceOver: un annuncio muto ad alta priorità, che interrompe ciò che VoiceOver sta dicendo (Apple: «will
//      interrupt other speech and cannot be interrupted once started»);
//   4. arrivata la conferma, si aspetta che il volume degli altri suoni torni quello di sempre (`duckRelease`), poi la guida parla.
//
//  Dove il passo chiede di ascoltare il testo (`listensToText`: avanzare nel testo, la nota col suo suono) il testo non si taglia
//  mai. Finché non si sa a che velocità parla VoiceOver si aspetta che abbia finito, con una SENTINELLA, un annuncio muto a bassa
//  priorità che VoiceOver dice dopo ciò che sta dicendo, azioni e suggerimenti compresi. Da quando la si è misurata (su un blocco
//  letto per intero) si calcola la fine del testo e si zittisce solo la coda: la velocità misurata conta anche la coda, quindi è al più
//  quella vera, e la fine calcolata non viene mai prima di quella vera.
//
//  Fra due frasi consecutive della guida non si aspetta nulla: VoiceOver tace già dalla frase di prima.
//
//  Un gesto nuovo della persona ridà la precedenza a VoiceOver: ogni spostamento del cursore, anche mentre la guida parla, ferma la
//  guida (il motore la ferma con una dissolvenza di 60 ms) e ricomincia dal punto 1.
//
//  ── Che cosa fa VoiceOver (misurato) ─────────────────────────────────────────────────────────────────────────────────
//
//  Con VoiceOver vero nel simulatore (iPad, iOS 27, sonda `GuideSilencerProbe` e registro di sistema di VoiceOver, 15 dicembre 2026):
//  - di un elemento VoiceOver fa UNA parlata sola: nome, ruolo, suggerimento, «Azioni disponibili, usa il rotore…». Un annuncio in
//    coda la aspetta tutta: la sentinella non può dire dove finisce il nome, quindi la durata del nome si calcola;
//  - un annuncio ad alta priorità la interrompe in un paio di millesimi; così quello normale e quello «non in coda» di prima di iOS
//    17. Dopo, VoiceOver non riprende né il testo né i suggerimenti (otto secondi d'ascolto), e un gesto fatto subito dopo parla
//    senza ritardo. Si usa l'alta priorità perché un altro annuncio dell'app non la possa interrompere prima della conferma;
//  - di un testo vuoto VoiceOver non dà conferma; uno spazio lo dice («spazio»); l'unione di parola (U+2060), anche doppia, è muta e
//    la conferma arriva in 40-60 millesimi. Zittitore (una) e sentinella (due) hanno testi diversi, così la conferma dell'uno non si
//    scambia per quella dell'altra;
//  - dopo ogni parlata, anche muta, la sessione audio di VoiceOver resta attiva un secondo. Se è quella che abbassa gli altri suoni
//    (Apple: «the other audio will be ducked for as long as the current session is active»), una frase della guida cominciata prima
//    entrerebbe col volume sfumato: è il secondo difetto sentito dal maintainer con la build 71.
//
//  iOS non dice a un'app quando VoiceOver comincia o finisce di parlare. Dice però quando il cursore si sposta
//  (`elementFocusedNotification`, anche per i cursori chiesti dall'app) e quando un ANNUNCIO dell'app è stato detto
//  (`announcementDidFinishNotification`, con l'esito). Con VoiceOver spento il cancello è sempre aperto. Conferme perse: lo zittitore
//  si ripete una volta, la sentinella fino a cinque (circa 50 secondi), poi la guida parla comunque: non resta muta per sempre.
//

import ScaboGuide
import UIKit

final class GuideVoiceOverGateIOS: GuideVoiceOverGate {

    /// I tempi del cancello, in secondi (misurati con VoiceOver vero: diario del giro del 15 dicembre 2026).
    struct Timing: Equatable {
        /// Dopo uno spostamento del cursore, quanto si aspettano gli altri dello stesso gesto.
        var settle: TimeInterval = 0.25
        /// Due notifiche del cursore entro questo tempo sono lo stesso spostamento.
        var sameMove: TimeInterval = 0.3
        /// Il cursore che deve ancora arrivare: al più quanto lo si aspetta.
        var focusWait: TimeInterval = 1.5
        /// Senza un elemento da cui ricavarla (cursore mai arrivato, rotazione, testo reimpaginato): quanto si lascia dire.
        var unknownEssential: TimeInterval = 1.0
        /// Dal cursore che arriva alla voce che si sente.
        var voiceLatency: TimeInterval = 0.2
        /// La velocità di VoiceOver finché non è misurata, in caratteri al secondo: prudente (di serie sono 17,7), perché chi tiene
        /// VoiceOver un po' più lento non perda la fine del nome.
        var defaultRate: Double = 14
        /// Dopo un nome, un margine che cade nella pausa prima del ruolo: la stima non ne taglia la coda.
        var nameMargin: TimeInterval = 0.35
        /// Dove si ascolta il testo: il silenzio prima della sentinella.
        var quiet: TimeInterval = 0.9
        /// Dopo la conferma di VoiceOver: la sua sessione audio si chiude un secondo dopo, più la risalita del volume.
        var duckRelease: TimeInterval = 1.3
        /// Dopo quanto uno zittitore senza conferma si ripete; e quante volte al più.
        var silencerTimeout: TimeInterval = 0.8
        var maxSilencers = 2
        /// Dopo quanto una sentinella senza risposta si manda di nuovo; e quante al più, prima di parlare comunque.
        var sentinelTimeout: TimeInterval = 10
        var maxSentinels = 5
        /// Entro quanto dalla fine di una frase della guida la frase dopo la segue senza aspettare.
        var sequenceWindow: TimeInterval = 1
        /// Un blocco letto per intero di almeno tanti caratteri misura la velocità di VoiceOver.
        var calibrationCharacters = 120
        var rateRange: ClosedRange<Double> = 8...50
    }

    /// Ciò che il cancello chiede al sistema; le prove lo sostituiscono con un VoiceOver finto.
    struct Environment {
        var isVoiceOverRunning: () -> Bool = { UIAccessibility.isVoiceOverRunning }
        var now: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
        var post: (String, UIAccessibilityPriority) -> Void = { text, priority in
            UIAccessibility.post(notification: .announcement, argument: NSAttributedString(
                string: text, attributes: [.accessibilitySpeechAnnouncementPriority: priority]))
        }
        /// Esegue il blocco dopo i secondi dati; torna come annullarlo.
        var schedule: (TimeInterval, @escaping () -> Void) -> (() -> Void) = { delay, block in
            let item = DispatchWorkItem(block: block)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            return { item.cancel() }
        }
    }

    var timing: Timing
    private let environment: Environment

    /// Lo zittitore (alta priorità) e la sentinella (bassa priorità): muti e distinti.
    static let silencerText = "\u{2060}"
    static let sentinelText = "\u{2060}\u{2060}"

    /// Chiamato a ogni attività di VoiceOver: il motore ferma la voce.
    var onActivity: (() -> Void)?
    /// Il passo di adesso chiede di ascoltare il testo (lo dice l'ospite): il testo non si taglia.
    var listensToText: () -> Bool = { false }
    /// Il cursore di VoiceOver è nella schermata (e nel contenitore) di adesso? Lo dice l'ospite. Se no, sta per spostarsi.
    var isFocusCurrent: () -> Bool = { true }
    /// Diario delle prove: «evento:dettaglio».
    var trace: ((String) -> Void)?

    private enum Phase {
        /// Si aspetta: il cursore, l'assestamento, la parte essenziale, o il silenzio prima della sentinella.
        case waiting
        /// La sentinella è in coda a VoiceOver, da quando.
        case listening(since: TimeInterval)
        /// Lo zittitore è partito, da quando.
        case silencing(since: TimeInterval)
        /// VoiceOver tace: si aspetta che il volume torni quello di sempre.
        case releasing
    }

    private var ready: (() -> Void)?
    private var phase: Phase = .waiting
    /// L'ultima attività di VoiceOver.
    private var lastActivity: TimeInterval
    /// Fino a quando VoiceOver dice la parte essenziale.
    private var essentialEnd: TimeInterval
    /// L'elemento su cui il cursore è arrivato, e quando; `nil` dopo un'attività senza elemento.
    private var focused: (speech: GuideEssentialSpeech, at: TimeInterval)?
    /// Fino a quando si aspetta un cursore che deve arrivare; `nil`: non se ne aspetta nessuno.
    private var focusDeadline: TimeInterval?
    /// VoiceOver ha confermato di tacere, e da allora nessuna attività.
    private var isSilent = false
    /// Quando la guida ha finito (o interrotto) l'ultima frase.
    private var guideEndedAt: TimeInterval?
    /// La velocità di VoiceOver misurata da un blocco letto per intero, in caratteri al secondo.
    private(set) var measuredRate: Double?
    private var silencersSent = 0
    private var sentinelsSent = 0
    private var cancelTimer: (() -> Void)?
    /// Annulla la sentinella di misura non ancora partita (`measureWhileIdle`).
    private var cancelMeasure: (() -> Void)?
    private var observers: [NSObjectProtocol] = []
    /// Un tempo raggiunto a meno di un millesimo è raggiunto: un timer che scatta un soffio prima non si rimanda all'infinito.
    private static let tolerance: TimeInterval = 0.001

    init(timing: Timing = Timing(), environment: Environment = Environment()) {
        self.timing = timing
        self.environment = environment
        lastActivity = environment.now()
        essentialEnd = lastActivity
        // Le notifiche arrivano sulla coda principale: si resta sul filo principale.
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil, queue: .main) {
            [weak self] note in
            let element = note.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject
            MainActor.assumeIsolated { self?.focusMoved(to: element.map { GuideEssentialSpeech(element: $0) }) }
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
        cancelTimer?()
        cancelMeasure?()
    }

    // MARK: - GuideVoiceOverGate

    func whenQuiet(_ ready: @escaping () -> Void) {
        self.ready = ready
        phase = .waiting
        silencersSent = 0
        sentinelsSent = 0
        schedule(after: 0)
    }

    func cancel() {
        ready = nil
        phase = .waiting
        silencersSent = 0
        sentinelsSent = 0
        cancelTimer?()
        cancelTimer = nil
    }

    // MARK: - Che cosa succede a VoiceOver e alla guida

    /// Il cursore di VoiceOver si è spostato su un elemento: VoiceOver lo sta per dire. Lo stesso spostamento manda a volte due o tre
    /// notifiche, e una può arrivare senza l'elemento (misurato nel simulatore): vale allora quello appena arrivato.
    func focusMoved(to speech: GuideEssentialSpeech?) {
        focusDeadline = nil
        let now = environment.now()
        let element: (speech: GuideEssentialSpeech, at: TimeInterval)?
        if let speech {
            element = (speech, now)
            trace?("essenziale:\(speech.characters):\(speech.isName ? "nome" : "blocco"):\(Int(duration(of: speech) * 1000))ms")
        } else if let focused, now - focused.at <= timing.sameMove {
            element = focused
        } else {
            element = nil
        }
        activity("fuoco", essential: element.map { $0.at + duration(of: $0.speech) - now } ?? timing.unknownEssential)
        focused = element
        measureWhileIdle()
    }

    /// Mentre la guida aspetta la persona, un blocco lungo che VoiceOver legge per intero misura la sua velocità: una sentinella in
    /// coda, muta (il display braille non se ne accorge: misurato), che arriva in fondo solo se nessuno la interrompe. Parte poco dopo
    /// il cursore, quando VoiceOver ha già cominciato il blocco, e una volta sola: trovata la velocità, non si misura più.
    private func measureWhileIdle() {
        cancelMeasure?()
        cancelMeasure = nil
        guard ready == nil, measuredRate == nil, let focused, !focused.speech.isName,
              focused.speech.labelCharacters >= timing.calibrationCharacters else { return }
        let at = focused.at
        cancelMeasure = environment.schedule(timing.quiet) { [weak self] in
            guard let self, self.ready == nil, self.focused?.at == at, self.environment.isVoiceOverRunning() else { return }
            self.trace?("sentinella:misura")
            self.environment.post(Self.sentinelText, .low)
        }
    }

    /// Un evento che fa (o farà) parlare VoiceOver senza un elemento da cui ricavare la parte essenziale: orientamento, VoiceOver
    /// acceso. `essential`: quanto si lascia dire, se si sa (0: VoiceOver non dice niente di nuovo, come dopo la reimpaginazione).
    func noteActivity(_ what: String, essential: TimeInterval? = nil) {
        activity(what, essential: essential ?? timing.unknownEssential)
        focused = nil
    }

    /// Il cursore di VoiceOver sta per spostarsi (un contenitore, un salto): la guida lo aspetta, al più `focusWait`.
    func expectFocus(_ why: String) {
        guard environment.isVoiceOverRunning() else { return }
        trace?("cursore-atteso:\(why)")
        focusDeadline = environment.now() + timing.focusWait
        isSilent = false
    }

    /// La guida ha finito o interrotto una frase: se nel frattempo VoiceOver non si è mosso, tace ancora, e la frase dopo può seguirla.
    func guideSpeechEnded() { guideEndedAt = environment.now() }

    /// Quanto dura la parte essenziale alla velocità di VoiceOver (misurata, o prudente finché non lo è).
    func duration(of speech: GuideEssentialSpeech) -> TimeInterval {
        duration(speech.characters, margin: speech.isName, rate: measuredRate ?? timing.defaultRate)
    }

    /// Quanto dura tutto il testo dell'elemento, senza azioni e suggerimenti: solo a velocità misurata, che è al più quella vera.
    private func fullDuration(of speech: GuideEssentialSpeech, rate: Double) -> TimeInterval {
        duration(speech.allCharacters, margin: true, rate: rate)
    }

    private func duration(_ characters: Int, margin: Bool, rate: Double) -> TimeInterval {
        guard characters > 0 else { return 0 }
        let voice = timing.voiceLatency + Double(characters) / rate
        // La pausa di VoiceOver dopo il testo si accorcia con la velocità, e il margine con lei.
        return margin ? voice + timing.nameMargin * timing.defaultRate / rate : voice
    }

    private func activity(_ what: String, essential: TimeInterval) {
        lastActivity = environment.now()
        essentialEnd = lastActivity + essential
        isSilent = false
        phase = .waiting
        silencersSent = 0
        sentinelsSent = 0
        trace?("attivita:\(what)")
        guard environment.isVoiceOverRunning() || what == "voiceover" else { return }
        onActivity?()
        if ready != nil { schedule(after: timing.settle) }
    }

    /// VoiceOver ha detto (o interrotto) un annuncio: conta solo la conferma di quello che il cancello aspetta adesso.
    func announcementFinished(said: String?, ok: Bool) {
        let now = environment.now()
        switch phase {
        case .listening(let since) where said == Self.sentinelText:
            trace?("sentinella:\(ok ? "finita" : "interrotta"):\(Int((now - since) * 1000))ms")
            guard ready != nil else { return }
            if ok {
                calibrate(at: now)
                release()
            } else {
                restart(at: now)
            }
        case .silencing(let since) where said == Self.silencerText:
            trace?("zittitore:\(ok ? "finito" : "interrotto"):\(Int((now - since) * 1000))ms")
            guard ready != nil else { return }
            if ok { release() } else { restart(at: now) }
        case .waiting where said == Self.sentinelText && ready == nil:
            // La sentinella messa in coda mentre la guida aspettava (`measureWhileIdle`): il blocco è stato letto per intero.
            if ok && measuredRate == nil { calibrate(at: now) }
        default:
            return
        }
    }

    /// Un blocco lungo letto per intero dice a che velocità parla VoiceOver: i caratteri dell'etichetta nel tempo fra il cursore e la
    /// fine. In fondo VoiceOver dice anche le azioni, che qui non si contano: la velocità trovata è al più quella vera, quindi i nomi
    /// non si tagliano. Dove VoiceOver non parla (voce spenta, solo braille) il tempo è troppo breve e non si misura nulla.
    private func calibrate(at now: TimeInterval) {
        guard let focused, !focused.speech.isName, focused.speech.labelCharacters >= timing.calibrationCharacters else { return }
        let spoken = now - focused.at - timing.voiceLatency
        guard spoken >= 2 else { return }
        let rate = Double(focused.speech.labelCharacters) / spoken
        measuredRate = min(max(rate, timing.rateRange.lowerBound), timing.rateRange.upperBound)
        trace?(String(format: "velocita:%.1f", measuredRate ?? 0))
    }

    // MARK: - Il ciclo

    private func schedule(after delay: TimeInterval) {
        cancelTimer?()
        cancelTimer = environment.schedule(max(0, delay)) { [weak self] in self?.evaluate() }
    }

    /// Ricomincia dopo una conferma mancata: VoiceOver ha ripreso a parlare per qualcos'altro.
    private func restart(at now: TimeInterval) {
        lastActivity = now
        essentialEnd = max(essentialEnd, now)
        phase = .waiting
        schedule(after: timing.settle)
    }

    /// VoiceOver tace: si aspetta il volume pieno, poi si apre.
    private func release() {
        isSilent = true
        phase = .releasing
        schedule(after: timing.duckRelease)
    }

    private func evaluate() {
        cancelTimer = nil
        guard ready != nil else { return }
        guard environment.isVoiceOverRunning() else {
            trace?("aperto:voiceover-spento")
            open()
            return
        }
        let now = environment.now() + Self.tolerance
        switch phase {
        case .waiting:
            evaluateWaiting(now)
        case .listening(let since):
            guard now - since >= timing.sentinelTimeout else { schedule(after: timing.sentinelTimeout - (now - since)); return }
            if sentinelsSent >= timing.maxSentinels {
                trace?("aperto:tetto")
                open()
            } else {
                // Nessuna risposta: forse VoiceOver legge ancora (un paragrafo lungo), forse la sentinella si è persa. Se ne manda
                // un'altra, che VoiceOver mette in coda come la prima.
                trace?("sentinella:scaduta")
                listen(now)
            }
        case .silencing(let since):
            guard now - since >= timing.silencerTimeout else { schedule(after: timing.silencerTimeout - (now - since)); return }
            if silencersSent >= timing.maxSilencers {
                trace?("zittitore:scaduto:avanti")
                release()
            } else {
                trace?("zittitore:scaduto")
                silence()
            }
        case .releasing:
            trace?("aperto")
            open()
        }
    }

    private func evaluateWaiting(_ now: TimeInterval) {
        // 1. Il cursore deve ancora arrivare.
        if focusDeadline == nil, !isFocusCurrent() {
            trace?("cursore-atteso:schermata")
            focusDeadline = now + timing.focusWait
            isSilent = false
        }
        if let deadline = focusDeadline {
            if now < deadline {
                // Arriva con la sua notifica (`focusMoved`); si controlla anche ogni tanto, se è già nella schermata nuova.
                if isFocusCurrent() && lastActivity > deadline - timing.focusWait {
                    focusDeadline = nil
                } else {
                    schedule(after: min(0.1, deadline - now))
                    return
                }
            } else {
                trace?("cursore-mancato")
                focusDeadline = nil
                essentialEnd = max(essentialEnd, now + timing.unknownEssential)
            }
        }
        // 2. Una frase della guida è appena finita e VoiceOver tace da prima che cominciasse: la frase dopo la segue subito.
        if isSilent, let ended = guideEndedAt, now - ended <= timing.sequenceWindow {
            trace?("aperto:di-seguito")
            open()
            return
        }
        // 3. L'assestamento dopo l'ultima attività.
        let quietFor = now - lastActivity
        if quietFor < timing.settle { schedule(after: timing.settle - quietFor); return }
        // 4. Dove si ascolta il testo: tutto il testo, poi si zittisce la coda (azioni e suggerimenti), se si sa a che velocità
        //    parla VoiceOver; altrimenti il silenzio, poi la sentinella, che aspetta anche la coda.
        if listensToText() {
            if let rate = measuredRate, let focused {
                let textEnd = focused.at + fullDuration(of: focused.speech, rate: rate)
                if now < textEnd { schedule(after: textEnd - now); return }
                silence()
                return
            }
            if quietFor < timing.quiet { schedule(after: timing.quiet - quietFor); return }
            listen(now)
            return
        }
        // 5. La parte essenziale, poi lo zittitore.
        if now < essentialEnd { schedule(after: essentialEnd - now); return }
        silence()
    }

    private func listen(_ now: TimeInterval) {
        sentinelsSent += 1
        phase = .listening(since: now)
        trace?("sentinella:inviata")
        environment.post(Self.sentinelText, .low)
        schedule(after: timing.sentinelTimeout)
    }

    private func silence() {
        silencersSent += 1
        phase = .silencing(since: environment.now())
        trace?("zittitore:inviato")
        environment.post(Self.silencerText, .high)
        schedule(after: timing.silencerTimeout)
    }

    private func open() {
        cancelTimer?()
        cancelTimer = nil
        phase = .waiting
        silencersSent = 0
        sentinelsSent = 0
        guideEndedAt = nil
        let r = ready
        ready = nil
        r?()
    }
}
