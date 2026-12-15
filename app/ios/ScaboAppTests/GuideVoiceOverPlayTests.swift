//
//  GuideVoiceOverPlayTests.swift
//  ScaboAppTests — la guida intera con una PERSONA A CASO (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026): il motore, il cancello e i passi veri, un VoiceOver simulato che parla nel tempo, un orologio finto e l'app ridotta al suo
//  stato. La persona fa il gesto giusto o uno sbagliato, aspetta o ha fretta, sfoglia le azioni, legge il riquadro, chiede di ripetere,
//  ferma la voce, apre la domanda d'uscita; il cursore arriva subito, in ritardo, o non arriva. Qualunque cosa faccia, devono valere le
//  regole della decisione:
//
//   - le due voci non si sovrappongono mai, e nessuna frase comincia mentre la sessione audio di VoiceOver è ancora attiva (volume
//     abbassato);
//   - nessuna frase comincia mentre il cursore sta per arrivare altrove (VoiceOver la taglierebbe, e una conferma non torna);
//   - il nome dell'elemento, il testo dove il passo chiede di ascoltare, e tutto quando la parola è della persona, non si tagliano; con
//     la domanda d'uscita aperta non si taglia niente;
//   - un'istruzione non si salta se la persona non l'ha mai sentita o se al traguardo c'è solo passata, e non si ridice se è superata;
//   - la guida non resta muta, non aspetta più del necessario, e fra due frasi di seguito non fa pause.
//
//  Che cosa spetta alla persona prima di ogni frase lo dice il banco (`owed`), non il codice che si prova. Nato dalle revisioni del giro,
//  che hanno trovato così i loro difetti. I tempi di VoiceOver e l'ordine delle sue notifiche sono quelli misurati con VoiceOver vero
//  (`GuideVoiceOverUITests`, sonde e tracce).
//

import ScaboGuide
import UIKit
import XCTest
@testable import ScaboApp

@MainActor
final class GuideVoiceOverPlayTests: XCTestCase {

    /// Con tutte le voci (lenta, di serie, veloce) e con la misura della voce esatta, sbagliata di poco, in ritardo o assente.
    func testARandomPerson_neverHearsTheTwoVoicesTogether_norLosesWhatSheNeeds() throws {
        let cases: [(name: String, settings: Play.Settings)] = [
            ("senza fretta", .init(haste: 0)), ("con fretta", .init()), ("voce lenta", .init(rate: 9)), ("voce veloce", .init(rate: 42)),
            ("misura corta", .init(meter: 0.93)), ("misura lunga", .init(meter: 1.2)), ("misure in ritardo", .init(isLate: true)),
            ("nessuna misura", .init(meter: nil)),
        ]
        // Per una ricerca più larga: `TEST_RUNNER_SCABO_SEMI=<quanti>`.
        let seeds = ProcessInfo.processInfo.environment["SCABO_SEMI"].flatMap(Int.init) ?? 25
        var broken: [String: [String]] = [:]
        var sentences = 0, guides = 0, unknowable = 0, skipped = 0, asked = 0
        for (name, settings) in cases {
            for seed in 1...seeds {
                let play = try Play(seed: UInt64(seed), settings)
                play.run()
                guides += 1
                sentences += play.spoken
                unknowable += play.unknowable
                skipped += play.skipped
                asked += play.requests
                for problem in play.problems { broken[problem.rule, default: []].append("\(problem.detail) (\(name), seme \(seed))") }
            }
        }
        for (rule, cases) in broken { XCTFail("\(rule): \(cases.count) volte; \(cases.prefix(4).joined(separator: "; "))") }
        print("PERSONA A CASO|guide \(guides), frasi \(sentences), chieste \(asked), istruzioni superate \(skipped), sopra un'azione sfogliata \(unknowable)")
        XCTAssertEqual(guides, seeds * cases.count)
        XCTAssertGreaterThan(skipped, 10, "il caso dell'istruzione superata capita")
        XCTAssertGreaterThan(asked, 200, "la persona chiede la voce della guida")
        XCTAssertGreaterThan(sentences, guides * 20, "le guide si svolgono davvero")
        XCTAssertLessThan(Double(unknowable) / Double(sentences), 0.03, "l'unico caso che l'app non può sapere resta raro")
    }

    /// Per rivedere una guida sola: `TEST_RUNNER_SCABO_SEME=<seme>,<fretta>,<voce>,<misura>[,tardi]` ne stampa la cronaca.
    func testOneSeed() throws {
        guard let text = ProcessInfo.processInfo.environment["SCABO_SEME"] else { throw XCTSkip("si lancia a mano, con un seme") }
        let words = text.split(separator: ","), v = words.map { Double($0) }
        let settings = Play.Settings(haste: v[1] ?? 0, rate: v[2] ?? 17.7, meter: v.count > 3 ? v[3] : nil, isLate: words.last == "tardi")
        let play = try Play(seed: UInt64(v[0] ?? 1), settings)
        play.chronicle = []
        play.run()
        print("CRONACA\n" + (play.chronicle ?? []).joined(separator: "\n"))
        print("PROBLEMI\n" + play.problems.map { "\($0.rule): \($0.detail)" }.joined(separator: "\n"))
    }

    /// Le stesse regole non le rispetterebbe chiunque: con un cancello che apre subito le violazioni si vedono.
    func testTheRulesCatchAGateThatNeverWaits() throws {
        var rules: Set<String> = []
        for seed in 1...5 {
            let play = try Play(seed: UInt64(seed), .init(isCareless: true))
            play.run()
            rules.formUnion(play.problems.map(\.rule))
        }
        XCTAssertTrue(rules.isSuperset(of: ["voci sovrapposte", "volume abbassato"]), "\(rules)")
    }
}

// MARK: - L'orologio e i dadi

@MainActor
private final class PlayClock: GuideClock {
    private(set) var now: TimeInterval = 100
    private var timers: [(id: Int, at: TimeInterval, block: () -> Void)] = []
    private var nextId = 0

    nonisolated final class Timer: GuideTimer {
        let stop: () -> Void
        init(_ stop: @escaping () -> Void) { self.stop = stop }
        func cancel() { stop() }
    }

    @discardableResult
    func after(_ seconds: TimeInterval, _ block: @escaping () -> Void) -> () -> Void {
        let id = nextId
        nextId += 1
        timers.append((id, now + max(1e-6, seconds), block))
        return { [weak self] in self?.timers.removeAll { $0.id == id } }
    }

    @discardableResult
    func schedule(after seconds: TimeInterval, _ block: @escaping () -> Void) -> GuideTimer { Timer(after(seconds, block)) }

    func advance(_ seconds: TimeInterval) {
        let target = now + seconds
        while let next = timers.filter({ $0.at <= target }).min(by: { ($0.at, $0.id) < ($1.at, $1.id) }) {
            timers.removeAll { $0.id == next.id }
            now = max(now, next.at)
            next.block()
        }
        now = target
    }
}

private struct Dice: RandomNumberGenerator {
    private var state: UInt64
    init(_ seed: UInt64) { state = (seed &* 0x9E37_79B9_7F4A_7C15) | 1 }
    mutating func next() -> UInt64 { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state }
    mutating func between(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &self) }
    mutating func chance(_ p: Double) -> Bool { between(0, 1) < p }
}

// MARK: - VoiceOver che parla

/// Un elemento dell'app: il testo che VoiceOver ne dice, quanto dice dopo (ruolo, suggerimento, azioni), e dove sta.
private struct PlayElement {
    enum Place { case home, text, bar, window, outside }
    let label: String
    let place: Place
    var tail = 60
    var traits: UIAccessibilityTraits = .staticText
    var isNote = false
    var isPanelText = false
    var speech: GuideEssentialSpeech { GuideEssentialSpeech(label: label, value: nil, traits: traits) }
}

@MainActor
private final class PlayVoiceOver {

    struct Utterance {
        let text: String
        let start: TimeInterval
        let essentialEnd: TimeInterval
        let textEnd: TimeInterval
        let end: TimeInterval
        var isMute = false
        /// L'app ne sa già l'esito.
        var isReported = false
        /// Il nome di un'azione sfogliata col rotore.
        var isAction = false
    }

    private let clock: PlayClock
    private let rate: Double
    private let meter: Double?
    weak var gate: GuideVoiceOverGateIOS?
    private(set) var current: Utterance?
    /// Quando VoiceOver ha finito l'ultima parlata, anche muta (la sua sessione audio resta attiva un altro secondo), e se era il nome
    /// di un'azione.
    private(set) var lastEnd: TimeInterval = 0
    private(set) var lastWasAction = false
    /// L'ultima parlata non muta, coi tempi che avrebbe avuto da sé.
    private(set) var lastSpoken: Utterance?
    private var queue: [(text: String, isReported: Bool)] = []
    private var stop: (() -> Void)?
    /// Dopo quanto arriva la misura di un testo.
    var measureDelay: () -> TimeInterval = { 0.05 }
    /// Lo zittitore ha interrotto una parlata.
    var onCut: ((Utterance) -> Void)?

    init(_ clock: PlayClock, rate: Double, meter: Double?) {
        self.clock = clock
        self.rate = rate
        self.meter = meter
    }

    var isSpeaking: Bool { current.map { !$0.isMute } ?? false }

    /// Le cifre si leggono per esteso: ognuna vale tre caratteri (una nota con date e articoli dura il doppio del suo testo).
    private func length(_ text: String) -> TimeInterval { text.reduce(0.0) { $0 + ($1.isNumber ? 3 : 1) } / rate }

    /// La sintesi in memoria: la stessa voce, con l'errore dato.
    func measure(_ text: String, _ done: @escaping (GuideSpeechMeter.Measure?) -> Void) {
        let measure = meter.map { GuideSpeechMeter.Measure(spoken: length(text) * $0, silence: 3.9 / rate) }
        clock.after(measureDelay()) { done(measure) }
    }

    func say(_ element: PlayElement) {
        interrupt()
        let speech = element.speech
        let pause = 0.72 * 17.7 / rate
        let essential = clock.now + length(speech.essential), text = clock.now + length(speech.text)
        start(Utterance(text: speech.text, start: clock.now, essentialEnd: essential, textEnd: text,
                        end: element.tail == 0 ? text : text + pause + Double(element.tail) / rate))
    }

    /// Un'azione del rotore: VoiceOver ne dice il nome, il cursore resta dov'è, e l'app non riceve nessuna notifica.
    func sayAction(_ name: String) {
        interrupt()
        let end = clock.now + 0.2 + length(name)
        start(Utterance(text: name, start: clock.now, essentialEnd: end, textEnd: end, end: end, isAction: true))
    }

    func post(_ text: String, _ priority: UIAccessibilityPriority) {
        if priority == .high {
            if let current, !current.isMute { onCut?(current) }
            interrupt()
            start(mute(text))
        } else {
            // Un annuncio in coda fa risultare interrotti quelli che aspettavano già, anche se poi VoiceOver li dice tutti (misurato).
            for i in queue.indices where !queue[i].isReported {
                queue[i].isReported = true
                confirm(queue[i].text, false)
            }
            queue.append((text, false))
            speakQueue()
        }
    }

    private func mute(_ text: String, isReported: Bool = false) -> Utterance {
        Utterance(text: text, start: clock.now, essentialEnd: clock.now, textEnd: clock.now, end: clock.now + 0.05, isMute: true,
                  isReported: isReported)
    }

    private func start(_ u: Utterance) {
        current = u
        if !u.isMute { lastSpoken = u }
        stop = clock.after(u.end - clock.now) { [weak self] in
            guard let self, let u = self.current else { return }
            self.close(u)
            if u.isMute && !u.isReported { self.confirm(u.text, true) }
            self.speakQueue()
        }
    }

    private func close(_ u: Utterance) {
        current = nil
        lastEnd = clock.now
        lastWasAction = u.isAction
    }

    private func speakQueue() {
        guard current == nil, !queue.isEmpty else { return }
        let next = queue.removeFirst()
        start(mute(next.text, isReported: next.isReported))
    }

    /// Un gesto o un annuncio ad alta priorità: tace tutto, anche ciò che era in coda.
    private func interrupt() {
        stop?()
        stop = nil
        var dropped = queue
        if let current {
            if current.isMute { dropped.insert((current.text, current.isReported), at: 0) }
            close(current)
        }
        queue = []
        for announcement in dropped where !announcement.isReported { confirm(announcement.text, false) }
    }

    private func confirm(_ text: String, _ ok: Bool) {
        clock.after(0.005) { [weak self] in self?.gate?.announcementFinished(said: text, ok: ok) }
    }
}

// MARK: - La guida, l'app e la persona

@MainActor
private final class PlaySpeaker: GuideSpeaker {
    private let clock: PlayClock
    private var current: (id: String, done: (Bool) -> Void)?
    private var stopTimer: (() -> Void)?
    var onStart: ((String) -> Void)?
    var onEnd: ((_ clipId: String, _ isComplete: Bool) -> Void)?
    var isPlaying: Bool { current != nil }
    init(_ clock: PlayClock) { self.clock = clock }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        current = (clip.clipId, finished)
        onStart?(clip.clipId)
        stopTimer = clock.after(Double(clip.displayText.count) / 14) { [weak self] in self?.close(true) }
    }

    func stop() { close(false) }

    private func close(_ isComplete: Bool) {
        guard let c = current else { return }
        stopTimer?()
        current = nil
        onEnd?(c.id, isComplete)
        c.done(isComplete)
    }
}

/// Il cancello che il motore vede: annota quando la guida chiede di parlare. Con `careless` apre subito, per la controprova.
private final class WatchedGate: GuideVoiceOverGate {
    let inner: GuideVoiceOverGateIOS
    let careless: Bool
    var onRequest: (() -> Void)?
    init(_ inner: GuideVoiceOverGateIOS, careless: Bool) { self.inner = inner; self.careless = careless }
    func whenQuiet(_ ready: @escaping () -> Void) {
        onRequest?()
        if careless { ready() } else { inner.whenQuiet(ready) }
    }
    func cancel() { inner.cancel() }
}

@MainActor
private final class Play: GuideHost {

    struct Settings {
        /// Quanto spesso la persona si muove mentre la guida ha qualcosa da dire.
        var haste = 0.2
        /// La voce di VoiceOver, in caratteri al secondo.
        var rate = 17.7
        /// La misura di un testo in proporzione alla sua durata vera; `nil`: il sistema non la dà.
        var meter: Double? = 1
        /// Una misura su due arriva in ritardo, fino a tre secondi.
        var isLate = false
        /// Il cancello apre subito, per la controprova.
        var isCareless = false
    }

    struct Problem { let rule: String; let detail: String }

    private(set) var problems: [Problem] = []
    private(set) var spoken = 0
    /// Le istruzioni superate che la guida non ha detto.
    private(set) var skipped = 0
    /// Le volte che la persona ha chiesto la voce della guida.
    private(set) var requests = 0
    /// Le frasi cominciate sopra il nome di un'azione che la persona sfogliava.
    private(set) var unknowable = 0

    private let settings: Settings
    private let clock = PlayClock()
    private let vo: PlayVoiceOver
    private let speaker: PlaySpeaker
    private let gate: GuideVoiceOverGateIOS
    private let watched: WatchedGate
    private var engine: GuideEngine!
    private var conversation: GuideConversation!
    private var dice: Dice

    // L'app.
    let platform = GuidePlatform.ipad
    let isVoiceOverRunning = true
    private var state = GuideObservation()
    private var lastState: GuideObservation?
    private var cursor: PlayElement?
    private var pendingCursors = 0
    /// Il cursore che non arriva, o fuori dall'app: la guida non può saperlo, e aspetta la sua finestra.
    private var cursorWasLost = false
    private var isFinished = false
    private var textIndex = 0, barIndex = 0, homeIndex = 0
    /// L'ultimo gesto della persona, o l'ultimo arrivo del cursore: prima di farne un altro ci vuole un attimo.
    private var lastGesture: TimeInterval = 0

    // Che cosa la persona ha chiesto e sentito.
    /// Ha chiesto la prossima frase, e da allora non ha spostato il cursore.
    private var hasAsked = true
    /// Se la richiesta vale ancora non si può dire: dopo una finestra il cursore non è arrivato e la persona si è mossa da sé, o il cursore
    /// di un gesto fatto prima della richiesta arriva dopo.
    private var isUnsure = false
    /// Le frasi che VoiceOver ha fermato a metà e che non sono ricominciate; e tutte quelle cominciate almeno una volta.
    private var stopped: Set<String> = []
    private var started: Set<String> = []
    /// VoiceOver sta ricominciando a parlare proprio adesso.
    private var isVoiceOverTakingTheFloor = false
    /// L'ultima parlata che lo zittitore ha interrotto, finché la guida non parla.
    private var cut: (said: PlayVoiceOver.Utterance, at: TimeInterval)?

    // Gli istanti da cui si misurano le attese: l'ultimo fatto, l'ultima cosa che fa aspettare il cancello, la guida.
    private var lastChange: TimeInterval = 0
    private var lastDisturbance: TimeInterval = 0
    private var guideStart: TimeInterval = 0
    private var guideEnd: TimeInterval = 0
    private var requestedAt: TimeInterval = 0
    private var isWaiting = false

    private static let copione = try? Copione.bundled()
    private static let milestones: Set<String> = ["home.importa.aperto", "lettore.segnalibro.finestra", "lettore.nota.trovata"]

    private static let home = ["ScaboPDF", "Home", "Ricerca", "Impostazioni", "Affianca due documenti", "Importa un documento"]
        .map { PlayElement(label: $0, place: .home, traits: .button) }
    private static let bar = ["Indietro", "Layout di lettura, Lettura Continua", "Cerca nel libro", "Segnalibri", "Testo più piccolo",
                              "Testo più grande", "Pagina 1 di 3"].map { PlayElement(label: $0, place: .bar, traits: .button) }
    private static let text = [
        PlayElement(label: "Intestazione di livello 2. Il mulino e la sua ruota", place: .text),
        PlayElement(label: "Il mulino sta sulla riva del fiume, e la ruota gira anche di notte, quando in paese dormono tutti e sulla "
                    + "strada non passa nessuno.", place: .text),
        PlayElement(label: "Costruito nel 1874 e rifatto nel 1921, il mulino ha 3 piani e 12 finestre: vedi l'art. 2043 e la p. 118.",
                    place: .text, isNote: true),
        PlayElement(label: "La farina scende dal secondo piano in un sacco di tela, e chi passa la sente prima ancora di vederla.",
                    place: .text),
        PlayElement(label: "Intestazione di livello 2. La strada che dal mulino sale al paese, passando per il bosco di castagni", place: .text),
        PlayElement(label: "D'inverno la strada gela e il mugnaio scende col carretto vuoto, piano, tenendo l'asino per la cavezza. In cima "
                    + "lo aspettano in quattro o cinque, con i sacchi già pesati, e nessuno ha fretta di ripartire finché il sole non arriva "
                    + "sul tetto della chiesa. Poi si torna giù tutti insieme, e chi è più giovane porta il peso di chi è più vecchio; il "
                    + "cane va avanti, conosce la strada, e si ferma solo al ponte.", place: .text),
    ]
    private static let panel = PlayElement(
        label: "Guida: muoviti fra gli elementi finché VoiceOver dice il comando che cerchi, e fermati lì, senza attivarlo.", place: .home,
        tail: 0, isPanelText: true)

    init(seed: UInt64, _ settings: Settings) throws {
        self.settings = settings
        dice = Dice(seed)
        vo = PlayVoiceOver(clock, rate: settings.rate, meter: settings.meter)
        speaker = PlaySpeaker(clock)
        var environment = GuideVoiceOverGateIOS.Environment()
        let clock = clock, vo = vo
        environment.isVoiceOverRunning = { true }
        environment.now = { clock.now }
        environment.schedule = { seconds, block in clock.after(seconds, block) }
        environment.post = { text, priority in vo.post(text, priority) }
        environment.measure = { text, done in vo.measure(text, done) }
        gate = GuideVoiceOverGateIOS(environment: environment)
        vo.gate = gate
        state.screen = .home
        watched = WatchedGate(gate, careless: settings.isCareless)
        // Il motore, la voce e il cancello collegati come nell'app.
        let tap = GuideSpeakerTap(inner: speaker)
        engine = GuideEngine(copione: try XCTUnwrap(Self.copione), platform: .ipad, voiceOver: true, host: self, speaker: tap,
                             gate: watched, clock: clock)
        conversation = GuideConversation(engine: engine, gate: gate, speaker: tap, host: self) { [weak self] in
            self?.cursor?.isPanelText == true
        }
        gate.isFocusCurrent = { [weak self] in self?.isCursorInPlace ?? true }
        // Le spie delle regole.
        watched.onRequest = { [weak self] in
            self?.requestedAt = clock.now
            self?.isWaiting = true
        }
        speaker.onStart = { [weak self] in self?.guideStarts(Self.baseId($0)) }
        speaker.onEnd = { [weak self] in self?.guideEnds(Self.baseId($0), isComplete: $1) }
        tap.log = { [weak self] in self?.guideSkips($0) }
        gate.trace = { [weak self] in self?.note("  cancello \($0)") }
        vo.onCut = { [weak self] in self?.voiceOverIsCut($0) }
        if settings.isLate {
            vo.measureDelay = { [weak self] in self?.dice.chance(0.5) == true ? self!.dice.between(0.3, 3) : 0.05 }
        }
    }

    private static func baseId(_ clipId: String) -> String { clipId.replacingOccurrences(of: Copione.firstMentionSuffix, with: "") }

    private func report(_ rule: String, _ detail: String) {
        problems.append(Problem(rule: rule, detail: detail))
        note("*** \(rule): \(detail)")
    }

    /// La cronaca, se la si vuole.
    var chronicle: [String]?
    private func note(_ event: @autoclosure () -> String) {
        guard chronicle != nil else { return }
        chronicle?.append(String(format: "%8.2f  %@", clock.now - 100, event()))
    }

    // MARK: Le regole

    private enum Owed { case name, text, everything }

    /// Che cosa la persona deve poter sentire da VoiceOver prima della frase `clip`, secondo la decisione del maintainer.
    private func owed(before clip: String) -> Owed {
        if hasAsked { return .name }
        if cursor?.isPanelText == true || stopped.contains(clip) || clip == "imprevisto.voiceover_acceso" { return .everything }
        if clip == "lettore.scorri.conferma" || clip == "lettore.nota.trovata" { return .text }
        return Self.isAnswerOnly(clip) || Self.milestones.contains(clip) ? .name : .everything
    }

    /// Le frasi che rispondono a un fatto e basta: interrotte non tornano, e se il fatto si ripete la precedenza è di nuovo loro.
    private static func isAnswerOnly(_ clip: String) -> Bool {
        let kind = String(clip.split(separator: ".").last ?? "")
        return clip == "fine.saluto" || clip == "importa.aperto" || clip.hasPrefix("imprevisto.")
            || ["conferma", "scorrimento", "annullato"].contains(kind)
    }

    /// Il traguardo vale ancora, adesso.
    private func holds(_ milestone: String) -> Bool {
        switch milestone {
        case "lettore.nota.trovata": return state.readerFocusIsNote
        case "lettore.segnalibro.finestra": return state.screen == .modal("bookmarkEditor")
        default: return false
        }
    }

    private func guideStarts(_ clip: String) {
        spoken += 1
        isWaiting = false
        let now = clock.now, owed = owed(before: clip)
        note("guida: \(clip) (spetta: \(owed))")
        // Un'azione sfogliata proprio nell'attimo prima di una frase: VoiceOver parla senza che iOS avvisi l'app, e il cancello non lo
        // può sapere (era così anche prima). Si conta a parte.
        if vo.isSpeaking {
            if vo.current?.isAction == true { unknowable += 1 } else { report("voci sovrapposte", clip) }
        } else if now - vo.lastEnd < 1 {
            if vo.lastWasAction { unknowable += 1 } else { report("volume abbassato", String(format: "%@ dopo %.2f s", clip, now - vo.lastEnd)) }
        }
        if pendingCursors > 0 && !cursorWasLost { report("frase prima del cursore", clip) }
        if stopped.contains(clip), clip.hasSuffix(".istruzione"), engine.queuedClipIds.contains(where: holds) {
            report("istruzione superata", clip)
        }
        if !isUnsure {
            judgeCut(before: clip, owed)
            judgeWait(before: clip, owed)
        }
        if lastDisturbance < guideStart, requestedAt >= guideEnd, requestedAt - guideEnd < 0.01, now - requestedAt > 0.05 {
            report("pausa fra due frasi di seguito", String(format: "%@ dopo %.2f s", clip, now - requestedAt))
        }
        cut = nil
        isUnsure = false
        hasAsked = false
        stopped.remove(clip)
        started.insert(clip)
        lastChange = now
        guideStart = now
    }

    private func guideEnds(_ clip: String, isComplete: Bool) {
        note("guida: \(isComplete ? "finita" : "fermata")")
        guideEnd = clock.now
        if !isComplete && isVoiceOverTakingTheFloor && !Self.isAnswerOnly(clip) { stopped.insert(clip) }
    }

    private func guideSkips(_ event: String) {
        guard event.hasPrefix("voce:superata:") else { return }
        note("guida: \(event)")
        skipped += 1
        let clip = Self.baseId(String(event.dropFirst("voce:superata:".count)))
        if !started.contains(clip) { report("istruzione mai sentita", clip) }
        if !engine.queuedClipIds.contains(where: holds) { report("istruzione saltata a chi al traguardo c'è solo passato", clip) }
    }

    private func voiceOverIsCut(_ said: PlayVoiceOver.Utterance) {
        if engine.held { report("VoiceOver tagliato con la domanda d'uscita aperta", "«\(said.text.prefix(24))»") }
        cut = (said, clock.now)
    }

    /// Lo zittitore ha interrotto VoiceOver: aveva già detto ciò che spettava alla persona prima di questa frase?
    private func judgeCut(before clip: String, _ owed: Owed) {
        guard let (said, at) = cut else { return }
        if said.isAction {
            // Prima di una risposta l'app non può sapere che la persona sfoglia le azioni; quando la parola è sua, sì.
            if owed == .everything { report("azione sfogliata tagliata", "«\(said.text)» prima di \(clip)") }
            return
        }
        let due: TimeInterval, rule: String
        switch owed {
        case .name: (due, rule) = (said.essentialEnd, "nome tagliato")
        case .text: (due, rule) = (said.textEnd, "testo tagliato dove si ascolta")
        case .everything: (due, rule) = (said.end, "VoiceOver tagliato quando la parola è della persona")
        }
        if due - at > 0.03 { report(rule, String(format: "«%@» di %.2f s, prima di %@", String(said.text.prefix(24)), due - at, clip)) }
    }

    /// Quanto la guida ha aspettato oltre ciò che doveva lasciar dire: da quando ha chiesto di parlare, dall'ultimo fatto, o dalla fine di
    /// ciò che spettava a VoiceOver. Il di più che serve: l'assestamento o il silenzio prima della sentinella, i margini, la conferma, il
    /// volume che torna.
    private func judgeWait(before clip: String, _ owed: Owed) {
        guard let said = vo.lastSpoken, !said.isAction, !cursorWasLost, !settings.isLate, clock.now - guideEnd > 1 else { return }
        let due: TimeInterval
        let share = 1.1 * max(1, settings.meter ?? 1)
        switch owed {
        case .name where settings.meter != nil: due = min(said.start + (said.essentialEnd - said.start) * share, said.end)
        case .text where settings.meter != nil: due = min(said.start + (said.textEnd - said.start) * share, said.end)
        default: due = said.end     // la parola è della persona, o la durata non si sa
        }
        let waited = clock.now - max(due, lastChange, requestedAt)
        if waited > 2.6 { report("attesa evitabile", String(format: "%@ dopo %.1f s", clip, waited)) }
    }

    // MARK: L'app

    private var isCursorInPlace: Bool {
        guard let cursor else { return false }
        switch state.screen {
        case .home, .otherTab: return cursor.place == .home
        case .reader: return cursor.place == (state.readerContainer == .interface ? .bar : .text)
        default: return cursor.place == .window
        }
    }

    private func changed() {
        guard engine.state == .running, state != lastState else { return }
        if state.screen != lastState?.screen { gate.screenChanged() }
        lastState = state
        engine.handle(.stateChanged)
    }

    private func poll() {
        clock.after(0.5) { [weak self] in
            self?.changed()
            self?.poll()
        }
    }

    /// Il cursore arriva su un elemento: VoiceOver parla, e le notifiche arrivano come si sono misurate, quasi sempre prima una senza
    /// l'elemento, poi quella con l'elemento, e a volte un'altra ancora.
    private func land(on element: PlayElement) {
        note("cursore su «\(element.label.prefix(40))»")
        cursor = element
        cursorWasLost = false
        lastGesture = clock.now
        lastChange = clock.now
        lastDisturbance = clock.now
        if element.place == .text {
            state.readerFocusMoves += 1
            state.readerFocusIndex = textIndex
            state.readerFocusIsNote = element.isNote
            changed()
        }
        cut = nil
        vo.say(element)
        isVoiceOverTakingTheFloor = true
        if dice.chance(0.7) { gate.focusMoved(to: nil) }
        gate.focusMoved(to: element.speech)
        isVoiceOverTakingTheFloor = false
        if dice.chance(0.3) { clock.after(0.01) { [weak self] in self?.gate.focusMoved(to: nil) } }
        state.voiceOverFocusId = element.label == "Importa un documento" ? "home.importa" : element.label
        changed()
    }

    /// L'app chiede il cursore su un elemento: arriva dopo un po', e qualche volta non arriva. Se si apre o si chiude una finestra la prima
    /// notifica, senza elemento, può arrivare subito, e il cursore fino a due secondi dopo.
    private func askCursor(on element: PlayElement, window: Bool = true) {
        lastDisturbance = clock.now
        if window && dice.chance(0.5) {
            isVoiceOverTakingTheFloor = true
            gate.focusMoved(to: nil)
            isVoiceOverTakingTheFloor = false
        }
        if dice.chance(0.03) { cursorWasLost = true; return }
        pendingCursors += 1
        clock.after(dice.between(0.15, window ? 2 : 1.3)) { [weak self] in
            self?.pendingCursors -= 1
            self?.land(on: element)
        }
    }

    private func scrub() {
        takeTheFloor()
        let opening = state.readerContainer != .interface
        state.readerContainer = opening ? .interface : .text
        lastChange = clock.now
        gate.expectFocus("contenitore")
        changed()
        if opening { barIndex = 0 }
        askCursor(on: opening ? Self.bar[0] : Self.text[textIndex], window: false)
    }

    // MARK: La persona

    func run() {
        land(on: Self.home[0])
        clock.advance(8)
        engine.start(snapshot: GuideSnapshot())
        poll()
        let limit = clock.now + 8000
        while !isFinished && clock.now < limit {
            clock.advance(dice.between(0.05, 1.2))
            let isQuiet = !speaker.isPlaying && engine.queuedClipIds.isEmpty
            guard dice.chance(isQuiet ? 0.5 : settings.haste), pendingCursors == 0, clock.now - lastGesture > 0.35 else { continue }
            lastGesture = clock.now
            act()
        }
        if !isFinished { report("la guida non finisce", engine.currentStepId ?? "-") }
    }

    /// Un gesto della persona che sposta il cursore, da sé o attraverso l'app: la parola torna a lei.
    private func takeTheFloor() {
        isUnsure = hasAsked && cursorWasLost
        hasAsked = false
        cut = nil   // ciò che spettava prima del gesto non si giudica con la frase che viene dopo
    }

    private func move(to element: PlayElement) {
        takeTheFloor()
        land(on: element)
    }

    /// «Ripeti», o il tocco magico: la persona vuole la voce della guida. A guida che parla il tocco magico è una pausa, e lo ripete per
    /// riprendere.
    private func callTheGuide() {
        guard dice.chance(0.5) else { tap(); return }
        note("persona: Ripeti")
        request()
        conversation.repeatRequested()
    }

    private func request() {
        isUnsure = pendingCursors > 0
        hasAsked = true
        requests += 1
        lastChange = clock.now
    }

    private func tap() {
        let isPause = speaker.isPlaying
        note("persona: tocco magico\(isPause ? " (pausa)" : "")")
        if !isPause { request() }
        conversation.magicTap()
        guard isPause else { return }
        clock.after(dice.between(1, 6)) { [weak self] in
            guard let self, self.engine.state == .running, !self.engine.held, !self.speaker.isPlaying else { return }
            self.tap()
        }
    }

    private func act() {
        let step = engine.currentStepId ?? "-"
        let right = dice.chance(0.65)
        note("persona: agisce al passo \(step), schermata \(state.screen), contenitore \(state.readerContainer?.rawValue ?? "-")")
        if engine.held { return }
        if engine.state == .running, isCursorInPlace, state.screen == .home || state.screen == .reader {
            if dice.chance(isWaiting ? 0.08 : 0.02) { askToLeave(); return }
            if dice.chance(0.06) { callTheGuide(); return }
        }
        switch state.screen {
        case .home:
            if dice.chance(0.06) { move(to: Self.panel); return }
            homeIndex = right && step == "home.importa" ? min(homeIndex + 1, Self.home.count - 1) : Int(dice.between(0, 4.99))
            move(to: Self.home[homeIndex])
        case .reader where state.readerContainer != .interface:
            switch step {
            case "lettore.zeta" where right, "lettore.dimensione" where right, "lettore.uscita" where right:
                scrub()
            case "lettore.segnalibro" where right:
                if dice.chance(0.6) { browse("Aggiungi segnalibro"); return }   // la cerca col rotore, e la sente
                openBookmark()
            case "lettore.nota" where right && state.readerFocusIsNote:
                if dice.chance(0.6) { browse("Vai al testo che richiama la nota"); return }
                jumpToCall()
            default:
                textIndex = (textIndex + 1) % Self.text.count
                move(to: Self.text[textIndex])
            }
        case .reader:
            switch step {
            case "lettore.ritorno" where right, "lettore.segnalibro" where right, "lettore.nota" where right, "lettore.scorri" where right:
                scrub()
            case "lettore.dimensione" where right && barIndex == 5:
                clock.after(dice.between(0.05, 0.5)) { [weak self] in
                    guard let self else { return }
                    self.state.textSizeChangesApplied += 1
                    self.lastChange = self.clock.now
                    self.lastDisturbance = self.clock.now
                    self.isVoiceOverTakingTheFloor = true
                    self.gate.noteActivity("reimpaginazione")
                    self.isVoiceOverTakingTheFloor = false
                    self.changed()
                }
            case "lettore.uscita" where right && barIndex == 0:
                takeTheFloor()
                state.screen = .home
                state.tourDocumentOpen = false
                state.readerContainer = nil
                lastChange = clock.now
                homeIndex = 0
                askCursor(on: Self.home[0])
            default:
                barIndex = step == "lettore.dimensione" && right ? min(barIndex + 1, 5) : step == "lettore.uscita" ? 0 : (barIndex + 1) % Self.bar.count
                move(to: Self.bar[barIndex])
            }
        case .modal("bookmarkEditor"):
            if cursor?.label == "Conferma" && right {
                takeTheFloor()
                state.screen = .reader
                state.bookmarkCount += 1
                lastChange = clock.now
                askCursor(on: Self.text[textIndex])
            } else {
                move(to: PlayElement(label: cursor?.label == "Annulla" ? "Nuovo segnalibro" : "Conferma", place: .window, traits: .button))
            }
        default:
            break
        }
    }

    private func browse(_ action: String) {
        cut = nil
        vo.sayAction(action)
    }

    private func openBookmark() {
        takeTheFloor()
        state.screen = .modal("bookmarkEditor")
        lastChange = clock.now
        askCursor(on: PlayElement(label: "Annulla", place: .window, traits: .button))
    }

    private func jumpToCall() {
        takeTheFloor()
        state.noteToCallJumps += 1
        lastChange = clock.now
        gate.expectFocus("salto", mustMove: true)
        changed()
        textIndex = 1
        askCursor(on: Self.text[1], window: false)
    }

    /// «Esci dalla guida», la domanda, e poi «Continua»: con la domanda aperta VoiceOver deve poterla leggere per intero.
    private func askToLeave() {
        note("persona: Esci dalla guida")
        let before = (state, cursor)
        conversation.hold()
        isWaiting = false
        state.screen = .modal("guide")
        askCursor(on: PlayElement(label: GuideWording.exitTitle, place: .window, tail: 12, traits: .header))
        clock.after(4) { [weak self] in
            self?.land(on: PlayElement(label: GuideWording.exitText, place: .window, tail: 0))
            self?.clock.after(9) { [weak self] in
                guard let self else { return }
                self.note("persona: Continua la guida")
                self.state.screen = before.0.screen
                self.request()
                self.conversation.release()
                self.changed()
                if let element = before.1 { self.askCursor(on: element) }
            }
        }
    }

    // MARK: GuideHost

    func observe() -> GuideObservation { state }
    func showCaption(_ text: String, clipId: String) {}
    func announceForTurn(_ text: String) {}
    func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot) {}
    func saveProgress(_ progress: GuideProgress?) {}
    func tourDidEnd() { isFinished = true }

    func perform(_ action: GuideHostAction) {
        switch action {
        case .importTourDocument, .openTourDocument:
            state.screen = .processing
            lastChange = clock.now
            askCursor(on: PlayElement(label: "Estrazione del testo", place: .window))
            clock.after(3) { [weak self] in
                guard let self else { return }
                self.state.screen = .reader
                self.state.tourDocumentOpen = true
                self.state.readerContainer = .text
                self.textIndex = 0
                self.lastChange = self.clock.now
                self.engine.hostActionFinished(action, success: true)
                self.askCursor(on: Self.text[0])
            }
        case .showFinalChoices:
            state.screen = .modal("guide")
            askCursor(on: PlayElement(label: "Che cosa vuoi tenere?", place: .window, traits: .header))
            clock.after(5) { [weak self] in
                guard let self else { return }
                self.state.screen = .home
                self.lastChange = self.clock.now
                self.engine.finalChoicesMade(.restoreAll)
                self.askCursor(on: Self.home[0])
            }
        }
    }
}
