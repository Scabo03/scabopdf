//
//  GuideSilencerProbe.swift
//  ScaboApp — la SONDA DELLO ZITTITORE della guida (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026). SOLO nelle build di sviluppo e SOLO con l'argomento di lancio `-uiTestGuideSondaZittitore`: assente dalle build di
//  TestFlight.
//
//  La domanda: quando la guida deve parlare e VoiceOver sta ancora leggendo, quale annuncio lo fa tacere, e che cosa fa
//  VoiceOver dopo (riprende quello che diceva, dice i suggerimenti e le azioni, o tace)? Con VoiceOver vero (lo accende la prova
//  d'interfaccia `GuideVoiceOverUITests`) la sonda sposta il cursore su due elementi finti, uno breve (un pulsante con un suggerimento) e
//  uno lungo (un paragrafo con azioni e suggerimento), e in momenti diversi pubblica lo zittitore da provare; una sentinella di
//  priorità bassa, pubblicata subito dopo, dice quando VoiceOver ha finito tutto quello che aveva in coda. Intanto la prova
//  registra ciò che VoiceOver dice (`voiceOverService.currentSpeech`), e il registro di VoiceOver del simulatore dice quando
//  comincia e finisce ogni parlata. La sonda annota anche se il sistema dice all'app che suona altro audio
//  (`isOtherAudioPlaying`): se la voce di VoiceOver contasse, sarebbe un segnale diretto.
//
//  Esiti in `Documents/guida_sonda_zittitore.txt` (ora del sistema in millisecondi, come la traccia della guida) e, alla fine,
//  nell'etichetta `guida.sonda.esito`.
//

#if DEBUG
@preconcurrency import UIKit
import AVFoundation

@MainActor
enum GuideSilencerProbe {

    static var isRequested: Bool { CommandLine.arguments.contains("-uiTestGuideSondaZittitore") }
    /// Con `-uiTestGuideSondaDurate`: la durata dei nomi al variare di lunghezza, ruolo e suggerimento.
    static var measuresDurations: Bool { CommandLine.arguments.contains("-uiTestGuideSondaDurate") }
    /// Con `-uiTestGuideSondaVoce`: le durate vere e quelle della sintesi in memoria (`GuideSpeechMeter`) a confronto.
    static var measuresVoice: Bool { CommandLine.arguments.contains("-uiTestGuideSondaVoce") }

    /// I testi della misura della voce: nomi, un titolo, un paragrafo, una nota con numeri e abbreviazioni, e un paragrafo di quattrocento
    /// caratteri, che la sintesi consegna in più parti.
    static let voiceTexts = [
        "Aiuto", "Importa un documento", "Vai al testo che richiama la nota", "Apri la guida di ScaboPDF dalle Impostazioni in fondo",
        "Intestazione di livello 2. La prova della barca", longText,
        "Nota 12. La ruota fece 2043 giri, cfr. p. 118 ss.; 5 anni di prove, cominciate il 1° gennaio 2026, finite il 31 dicembre 2030.",
        "La barca esce dal porto prima dell'alba, quando sul molo c'è solo il guardiano con la sua lanterna. Il mare è fermo, e si sente "
            + "il motore fino alla punta del faro. Chi pesca da una vita non guarda le carte: conosce le secche, le correnti e il vento che "
            + "gira a metà mattina. Al ritorno le cassette sono piene a metà, e va bene così; il resto lo si lascia per domani, perché il "
            + "mare, se lo si rispetta, non manca mai di parola.",
    ]

    /// Le etichette della misura delle durate: testo, tratti, suggerimento.
    static let durationLabels: [(String, UIAccessibilityTraits, String?)] = [
        ("Aiuto", .staticText, nil), ("Segnalibri", .staticText, nil), ("Importa un documento", .staticText, nil),
        ("Vai al testo che richiama la nota", .staticText, nil), ("Apri la guida di ScaboPDF dalle Impostazioni in fondo", .staticText, nil),
        ("Aiuto", .button, nil), ("Importa un documento", .button, nil), ("Importa un documento", .button, "Apre la scelta di un file"),
        ("Aiuto", .header, nil), ("Importa un documento", .header, nil),
    ]

    /// Gli zittitori provati: nome, testo, priorità (`nil`: il vecchio attributo «non in coda»).
    enum Silencer: String, CaseIterable {
        case altaUnione, altaVuoto, altaSpazio, normaleUnione, nonInCodaUnione, nessuno

        var text: String {
            switch self {
            case .altaVuoto: return ""
            case .altaSpazio: return " "
            default: return "\u{2060}"
            }
        }

        var attributes: [NSAttributedString.Key: Any] {
            switch self {
            case .altaUnione, .altaVuoto, .altaSpazio: return [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.high]
            case .normaleUnione: return [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.default]
            case .nonInCodaUnione: return [.accessibilitySpeechQueueAnnouncement: false]
            case .nessuno: return [:]
            }
        }
    }

    /// Una prova: su quale elemento, dopo quanto dal cursore si pubblica lo zittitore, e se prima si aspetta la fine del testo
    /// (la sentinella bassa messa in coda appena il cursore arriva).
    struct Case {
        let name: String
        let long: Bool
        let silencer: Silencer
        let delay: TimeInterval
        let afterTextEnd: Bool
        /// Dopo lo zittitore la persona si muove sull'altro elemento: quando parla VoiceOver?
        var moveAfter: TimeInterval? = nil
        /// Quanto si ascolta dopo lo zittitore.
        var listen: TimeInterval = 8
    }

    static let cases: [Case] = [
        Case(name: "breve-naturale", long: false, silencer: .nessuno, delay: 0, afterTextEnd: true, listen: 8),
        Case(name: "lungo-naturale", long: true, silencer: .nessuno, delay: 0, afterTextEnd: true, listen: 10),
        Case(name: "lungo-alta", long: true, silencer: .altaUnione, delay: 1.5, afterTextEnd: false),
        Case(name: "lungo-normale", long: true, silencer: .normaleUnione, delay: 1.5, afterTextEnd: false),
        Case(name: "lungo-non-in-coda", long: true, silencer: .nonInCodaUnione, delay: 1.5, afterTextEnd: false),
        Case(name: "lungo-alta-vuoto", long: true, silencer: .altaVuoto, delay: 1.5, afterTextEnd: false),
        Case(name: "lungo-alta-spazio", long: true, silencer: .altaSpazio, delay: 1.5, afterTextEnd: false),
        Case(name: "breve-alta", long: false, silencer: .altaUnione, delay: 0.5, afterTextEnd: false),
        Case(name: "breve-alta-presto", long: false, silencer: .altaUnione, delay: 0.1, afterTextEnd: false),
        Case(name: "lungo-coda-alta", long: true, silencer: .altaUnione, delay: 0, afterTextEnd: true),
        Case(name: "lungo-alta-poi-gesto", long: true, silencer: .altaUnione, delay: 1.5, afterTextEnd: false, moveAfter: 0.05),
        Case(name: "lungo-normale-poi-gesto", long: true, silencer: .normaleUnione, delay: 1.5, afterTextEnd: false, moveAfter: 0.05),
    ]

    static let sentinel = "\u{2060}"
    /// Unione di parola, due unioni di parola, applicazione di funzione, spazio a larghezza zero, marca da sinistra a destra.
    static let silentCandidates = ["\u{2060}", "\u{2060}\u{2060}", "\u{2061}", "\u{200B}", "\u{200E}"]
    static let longText = "Questo è un paragrafo di prova per la sonda della guida. VoiceOver lo legge dall'inizio alla fine, "
        + "e la sonda misura quanto tempo impiega e che cosa dice quando il testo è finito."

    static func run(in window: UIWindow) {
        guard isRequested || measuresDurations || measuresVoice else { return }
        let cover = ProbeView(frame: window.bounds)
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(cover)
        Task { @MainActor in
            for _ in 0..<60 where !UIAccessibility.isVoiceOverRunning { try? await Task.sleep(nanoseconds: 500_000_000) }
            log("voiceover:\(UIAccessibility.isVoiceOverRunning)")
            let sampler = AudioSampler()
            sampler.start()
            await pause(3)
            if measuresDurations || measuresVoice {
                if measuresVoice { await runVoice(cover) } else { await runDurations(cover) }
                finish(cover, sampler)
                return
            }
            // A VoiceOver zitto: quali testi sono muti (la conferma arriva subito)? Servono due testi distinti, uno per lo
            // zittitore e uno per la sentinella, così la conferma dell'uno non si scambia per quella dell'altra.
            for text in silentCandidates {
                await waitQuiet()
                let outcome = await announce(text, [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low], timeout: 6)
                log("zitto:\(text.unicodeScalars.map { String($0.value, radix: 16) }.joined(separator: "+")):\(outcome)")
            }
            for c in cases {
                await runCase(c, cover)
                await pause(1.0)
            }
            finish(cover, sampler)
        }
    }

    private static func finish(_ cover: ProbeView, _ sampler: AudioSampler) {
        sampler.stop()
        log("fine")
        cover.result.text = "fine"
        cover.result.accessibilityLabel = "fine"
    }

    /// Ogni etichetta due volte: il cursore, poi la sentinella in coda (finisce quando VoiceOver ha detto tutto l'elemento). Le durate
    /// vere si leggono nel registro di VoiceOver (`unisci_registri.py`); qui si annota l'arrivo del cursore con la sua notifica.
    private static func runDurations(_ view: ProbeView) async {
        let token = NotificationCenter.default.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil,
                                                           queue: .main) { _ in MainActor.assumeIsolated { log("notifica-cursore") } }
        for round in 1...2 {
            for (label, traits, hint) in durationLabels {
                UIAccessibility.post(notification: .layoutChanged, argument: view.other)
                await waitFocus(view.other)
                await waitQuiet()
                let role = traits == .button ? "pulsante" : traits == .header ? "titolo" : "testo"
                view.name.text = label
                view.name.accessibilityLabel = label
                view.name.accessibilityTraits = traits
                view.name.accessibilityHint = hint
                log("durata:\(round):\(role):\(hint == nil ? "senza" : "con")-suggerimento:\(label.count)")
                UIAccessibility.post(notification: .layoutChanged, argument: view.name)
                await waitFocus(view.name)
                try? await Task.sleep(nanoseconds: 100_000_000)
                let end = await announce(sentinel, [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low], timeout: 20)
                log("durata:fine:\(end)")
                await pause(0.5)
            }
        }
        NotificationCenter.default.removeObserver(token)
    }

    private static let meter = GuideSpeechMeter()

    /// Ogni testo due volte: VoiceOver lo dice (la durata vera sta nel suo registro), e nello stesso momento la sintesi in memoria lo
    /// misura con la voce e la velocità della persona. La seconda volta senza la sintesi: se VoiceOver ci mette lo stesso tempo, la
    /// sintesi non lo disturba.
    private static func runVoice(_ view: ProbeView) async {
        for round in 1...2 {
            for text in voiceTexts {
                UIAccessibility.post(notification: .layoutChanged, argument: view.other)
                await waitFocus(view.other)
                await waitQuiet()
                view.name.text = text
                view.name.accessibilityLabel = text
                view.name.accessibilityTraits = .staticText
                view.name.accessibilityHint = nil
                log("voce:\(round):\(text.count)")
                UIAccessibility.post(notification: .layoutChanged, argument: view.name)
                await waitFocus(view.name)
                log("voce:cursore")
                if round == 1 {
                    let t0 = ProcessInfo.processInfo.systemUptime
                    meter.measure(text) { m in
                        let ms = Int((ProcessInfo.processInfo.systemUptime - t0) * 1000)
                        guard let m else { log("voce:sintesi:nessun-campione:\(ms)ms"); return }
                        log(String(format: "voce:sintesi:%d caratteri:prima 0:suono %.0f:dopo %.0f:calcolata in %dms",
                                   text.count, m.spoken * 1000, m.silence * 1000, ms))
                    }
                }
                try? await Task.sleep(nanoseconds: 100_000_000)
                let end = await announce(sentinel, [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low], timeout: 60)
                log("voce:fine:\(end)")
                await pause(0.5)
            }
        }
    }

    private static func runCase(_ c: Case, _ view: ProbeView) async {
        // Si parte dall'elemento neutro, con VoiceOver zitto.
        UIAccessibility.post(notification: .layoutChanged, argument: view.other)
        await waitFocus(view.other)
        await waitQuiet()
        await pause(1.0)
        let target = c.long ? view.long : view.short
        log("caso:\(c.name):inizio")
        UIAccessibility.post(notification: .layoutChanged, argument: target)
        await waitFocus(target)
        log("caso:\(c.name):cursore")
        if c.afterTextEnd {
            // La sentinella bassa messa in coda appena il cursore arriva: quando finisce, il testo dell'elemento è finito?
            try? await Task.sleep(nanoseconds: 150_000_000)
            let end = await announce(sentinel, [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low], timeout: 30)
            log("caso:\(c.name):fine-testo:\(end)")
        } else {
            await pause(c.delay)
        }
        if c.silencer != .nessuno {
            log("caso:\(c.name):zittitore:\(c.silencer.rawValue)")
            if let moveAfter = c.moveAfter {
                UIAccessibility.post(notification: .announcement,
                                     argument: NSAttributedString(string: c.silencer.text, attributes: c.silencer.attributes))
                await pause(moveAfter)
                log("caso:\(c.name):gesto")
                UIAccessibility.post(notification: .layoutChanged, argument: view.short)
                await waitFocus(view.short)
                log("caso:\(c.name):gesto:cursore")
            } else {
                let outcome = await announce(c.silencer.text, c.silencer.attributes, timeout: 3)
                log("caso:\(c.name):zittitore-finito:\(outcome)")
                // Tutto quello che VoiceOver ha ancora in coda passa prima di questa.
                let after = await announce(sentinel, [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low], timeout: 30)
                log("caso:\(c.name):coda-finita:\(after)")
            }
        }
        // Si ascolta: suggerimenti e azioni possono arrivare più tardi.
        await pause(c.listen)
        log("caso:\(c.name):fine")
    }

    // MARK: - Aiuti

    static func pause(_ seconds: TimeInterval) async { try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000)) }

    /// Aspetta che VoiceOver dica (con una sentinella) di non avere altro in coda.
    private static func waitQuiet() async {
        _ = await announce(sentinel, [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low], timeout: 30)
        await pause(0.5)
    }

    /// Aspetta che VoiceOver metta il cursore sull'elemento (al più 3 secondi).
    private static func waitFocus(_ element: NSObject) async {
        for _ in 0..<60 {
            if UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject === element { return }
            await pause(0.05)
        }
        log("cursore:mancato")
    }

    private final class Wait: @unchecked Sendable {
        var done = false
        var token: NSObjectProtocol?
    }

    /// Pubblica un annuncio e aspetta la sua conferma di fine: «<ms>ms|riuscito», «<ms>ms|interrotto» o «nessuna-conferma».
    private static func announce(_ text: String, _ attributes: [NSAttributedString.Key: Any], timeout: TimeInterval) async -> String {
        await withCheckedContinuation { (cont: CheckedContinuation<String, Never>) in
            let t0 = ProcessInfo.processInfo.systemUptime
            let wait = Wait()
            wait.token = NotificationCenter.default.addObserver(forName: UIAccessibility.announcementDidFinishNotification,
                                                                object: nil, queue: .main) { note in
                guard !wait.done, (note.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String) == text else { return }
                wait.done = true
                if let token = wait.token { NotificationCenter.default.removeObserver(token) }
                let ok = (note.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? NSNumber)?.boolValue ?? false
                let ms = Int((ProcessInfo.processInfo.systemUptime - t0) * 1000)
                cont.resume(returning: "\(ms)ms|\(ok ? "riuscito" : "interrotto")")
            }
            UIAccessibility.post(notification: .announcement, argument: NSAttributedString(string: text, attributes: attributes))
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
                guard !wait.done else { return }
                wait.done = true
                if let token = wait.token { NotificationCenter.default.removeObserver(token) }
                cont.resume(returning: "nessuna-conferma")
            }
        }
    }

    static func log(_ event: String) {
        let line = "\(Int(ProcessInfo.processInfo.systemUptime * 1000)) \(event)\n"
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = dir.appendingPathComponent("guida_sonda_zittitore.txt")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile()
            h.write(Data(line.utf8))
            try? h.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
    }

    /// Ogni 50 ms: il sistema dice che suona altro audio? Si annota solo quando cambia.
    @MainActor private final class AudioSampler {
        private var timer: Timer?
        private var last: (Bool, Bool)?
        func start() {
            GuideCoordinator.prepareAudioSession()
            timer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
                MainActor.assumeIsolated {
                    let s = AVAudioSession.sharedInstance()
                    let now = (s.isOtherAudioPlaying, s.secondaryAudioShouldBeSilencedHint)
                    if let last = self?.last, last == now { return }
                    self?.last = now
                    GuideSilencerProbe.log("audio:altro-\(now.0):da-zittire-\(now.1)")
                }
            }
        }
        func stop() { timer?.invalidate(); timer = nil }
    }
}

/// Gli elementi finti della sonda: uno neutro, uno breve, uno lungo, e l'esito.
private final class ProbeView: UIView {
    let other = UILabel()
    let short = UIButton(type: .system)
    let long = UILabel()
    /// L'elemento della misura delle durate: etichetta, ruolo e suggerimento cambiano a ogni prova.
    let name = UILabel()
    let result = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        accessibilityViewIsModal = true
        other.text = "Elemento di partenza"
        short.setTitle("Pulsante di prova", for: .normal)
        short.accessibilityHint = "Suggerimento del pulsante di prova"
        long.text = GuideSilencerProbe.longText
        long.numberOfLines = 0
        long.accessibilityHint = "Suggerimento del paragrafo di prova"
        long.accessibilityCustomActions = ["Aggiungi un segno di prova", "Vai al punto di prova", "Altra azione di prova"].map {
            UIAccessibilityCustomAction(name: $0) { _ in true }
        }
        result.text = "sonda: in corso"
        result.accessibilityIdentifier = "guida.sonda.esito"
        name.text = "Elemento da misurare"
        name.isAccessibilityElement = true
        let stack = UIStackView(arrangedSubviews: [other, short, long, name, result])
        stack.axis = .vertical
        stack.spacing = 40
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 60),
        ])
        accessibilityElements = [other, short, long, name, result]
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }
}
#endif
