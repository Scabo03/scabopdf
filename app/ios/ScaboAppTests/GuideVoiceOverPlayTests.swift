//
//  GuideVoiceOverPlayTests.swift
//  ScaboAppTests — la guida intera con una PERSONA A CASO (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026): il motore, il cancello e i passi veri, un VoiceOver simulato che parla nel tempo, un orologio finto e l'app ridotta al suo
//  stato. La persona fa il gesto giusto o uno sbagliato, aspetta o ha fretta, sfoglia le azioni, legge il riquadro, apre la domanda
//  d'uscita; il cursore arriva subito, in ritardo, o non arriva. Qualunque cosa faccia, devono valere le regole della decisione:
//
//   - le due voci non si sovrappongono mai, e nessuna frase comincia mentre la sessione audio di VoiceOver è ancora attiva (volume
//     abbassato);
//   - nessuna frase comincia mentre il cursore sta per arrivare altrove (VoiceOver la taglierebbe, e una conferma non torna);
//   - il nome dell'elemento, il testo dove il passo chiede di ascoltare, e tutto quando la parola è della persona, non si tagliano;
//   - la guida non resta muta, e non aspetta più del necessario.
//
//  Nato dal banco della prima revisione del giro, che ha trovato così due difetti. I tempi di VoiceOver sono quelli misurati con
//  VoiceOver vero (`GuideVoiceOverUITests`, sonde).
//

import ScaboGuide
import UIKit
import XCTest
@testable import ScaboApp

@MainActor
final class GuideVoiceOverPlayTests: XCTestCase {

    /// Con tutte le voci (lenta, di serie, veloce) e con la misura della voce esatta, sbagliata di poco o assente.
    func testARandomPerson_neverHearsTheTwoVoicesTogether_norLosesWhatSheNeeds() throws {
        var broken: [String: [String]] = [:]
        var sentences = 0, guides = 0, unknowable = 0, skipped = 0
        for (haste, rate, meter) in [(0.0, 17.7, 1.0), (0.2, 17.7, 1.0), (0.2, 9, 1.0), (0.2, 42, 1.0), (0.2, 17.7, 0.96), (0.2, 17.7, 1.2),
                                     (0.2, 17.7, nil)] as [(Double, Double, Double?)] {
            for seed in 1...25 {
                let play = try Play(seed: UInt64(seed), haste: haste, rate: rate, meterError: meter)
                play.run()
                guides += 1
                sentences += play.spoken
                unknowable += play.unknowable
                skipped += play.skipped
                for problem in play.problems {
                    broken[problem.rule, default: []].append("\(problem.detail) (seme \(seed), fretta \(haste), voce \(rate), misura \(meter.map { "\($0)" } ?? "assente"))")
                }
            }
        }
        for (rule, cases) in broken { XCTFail("\(rule): \(cases.count) volte; \(cases.prefix(4).joined(separator: "; "))") }
        print("PERSONA A CASO|guide \(guides), frasi \(sentences), istruzioni superate \(skipped), sopra un'azione sfogliata \(unknowable)")
        XCTAssertEqual(guides, 175)
        XCTAssertGreaterThan(skipped, 10, "il caso dell'istruzione superata capita")
        XCTAssertGreaterThan(sentences, 175 * 20, "le guide si svolgono davvero")
        XCTAssertLessThan(Double(unknowable) / Double(sentences), 0.03, "l'unico caso che l'app non può sapere resta raro")
    }

    /// Per rivedere una guida sola: `TEST_RUNNER_SCABO_SEME=<seme>,<fretta>,<voce>,<misura>` ne stampa la cronaca.
    func testOneSeed() throws {
        guard let text = ProcessInfo.processInfo.environment["SCABO_SEME"] else { throw XCTSkip("si lancia a mano, con un seme") }
        let v = text.split(separator: ",").map { Double($0) }
        let play = try Play(seed: UInt64(v[0] ?? 1), haste: v[1] ?? 0, rate: v[2] ?? 17.7, meterError: v.count > 3 ? v[3] : nil)
        play.chronicle = []
        play.run()
        print("CRONACA\n" + (play.chronicle ?? []).joined(separator: "\n"))
        print("PROBLEMI\n" + play.problems.map { "\($0.rule): \($0.detail)" }.joined(separator: "\n"))
    }

    /// Le stesse regole non le rispetterebbe chiunque: con un cancello che apre subito le violazioni si vedono.
    func testTheRulesCatchAGateThatNeverWaits() throws {
        var rules: Set<String> = []
        for seed in 1...5 {
            let play = try Play(seed: UInt64(seed), haste: 0.2, rate: 17.7, meterError: 1, careless: true)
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
        /// Il nome di un'azione sfogliata col rotore.
        var isAction = false
    }

    private let clock: PlayClock
    private let rate: Double
    private let meterError: Double?
    weak var gate: GuideVoiceOverGateIOS?
    private(set) var current: Utterance?
    /// Quando VoiceOver ha finito l'ultima parlata, anche muta (la sua sessione audio resta attiva un altro secondo), e se era il nome
    /// di un'azione.
    private(set) var lastEnd: TimeInterval = 0
    private(set) var lastWasAction = false
    /// L'ultima parlata non muta, coi tempi che avrebbe avuto da sé.
    private(set) var lastSpoken: Utterance?
    private var queue: [String] = []
    private var stop: (() -> Void)?
    /// Lo zittitore ha interrotto una parlata.
    var onCut: ((Utterance) -> Void)?

    init(_ clock: PlayClock, rate: Double, meterError: Double?) {
        self.clock = clock
        self.rate = rate
        self.meterError = meterError
    }

    var isSpeaking: Bool { current.map { !$0.isMute } ?? false }
    /// Di quanto la misura può essere più lunga della voce vera.
    var longestMeasure: Double { max(1, meterError ?? 1.7) }

    /// Le cifre si leggono per esteso: ognuna vale tre caratteri (una nota con date e articoli dura il doppio del suo testo).
    private func length(_ text: String) -> TimeInterval { text.reduce(0.0) { $0 + ($1.isNumber ? 3 : 1) } / rate }

    /// La sintesi in memoria: la stessa voce, con l'errore dato; arriva dopo qualche centesimo.
    func measure(_ text: String, _ done: @escaping (GuideSpeechMeter.Measure?) -> Void) {
        let measure = meterError.map { GuideSpeechMeter.Measure(spoken: length(text) * $0, silence: 3.9 / rate) }
        clock.after(0.05) { done(measure) }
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
            queue.append(text)
            speakQueue()
        }
    }

    private func mute(_ text: String) -> Utterance {
        Utterance(text: text, start: clock.now, essentialEnd: clock.now, textEnd: clock.now, end: clock.now + 0.05, isMute: true)
    }

    private func start(_ u: Utterance) {
        current = u
        if !u.isMute { lastSpoken = u }
        stop = clock.after(u.end - clock.now) { [weak self] in
            guard let self, let u = self.current else { return }
            self.close(u)
            if u.isMute { self.confirm(u.text, true) }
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
        start(mute(queue.removeFirst()))
    }

    /// Un gesto o un annuncio ad alta priorità: tace tutto, anche ciò che era in coda.
    private func interrupt() {
        stop?()
        stop = nil
        let dropped = (current?.isMute == true ? [current!.text] : []) + queue
        if let current { close(current) }
        queue = []
        for text in dropped { confirm(text, false) }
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
    var onEnd: (() -> Void)?
    var isPlaying: Bool { current != nil }
    init(_ clock: PlayClock) { self.clock = clock }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        current = (clip.clipId, finished)
        onStart?(clip.clipId)
        stopTimer = clock.after(Double(clip.displayText.count) / 14) { [weak self] in self?.close(true) }
    }

    func stop() { close(false) }

    private func close(_ completed: Bool) {
        guard let c = current else { return }
        stopTimer?()
        current = nil
        onEnd?()
        c.done(completed)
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

    struct Problem { let rule: String; let detail: String }

    private(set) var problems: [Problem] = []
    private(set) var spoken = 0

    private let clock = PlayClock()
    private let vo: PlayVoiceOver
    private let speaker: PlaySpeaker
    private let gate: GuideVoiceOverGateIOS
    private let watched: WatchedGate
    private var engine: GuideEngine!
    private var conversation: GuideConversation!
    /// Quanto il cancello ha deciso di lasciar dire, l'ultima volta che l'ha chiesto.
    private var courtesy = GuideVoiceOverGateIOS.Courtesy.essential
    private var dice: Dice
    private let haste: Double

    // L'app.
    let platform = GuidePlatform.ipad
    let isVoiceOverRunning = true
    private var state = GuideObservation()
    private var lastState: GuideObservation?
    private var cursor: PlayElement?
    private var pendingCursors = 0
    /// Il cursore che non arriva, o fuori dall'app: la guida non può saperlo, e aspetta la sua finestra.
    private var cursorWasLost = false
    private var lastChange: TimeInterval = 0
    private var isFinished = false
    private var textIndex = 0, barIndex = 0, homeIndex = 0
    private var lastGesture: TimeInterval = 0

    private static let copione = try? Copione.bundled()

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
    ]
    private static let panel = PlayElement(
        label: "Guida: muoviti fra gli elementi finché VoiceOver dice il comando che cerchi, e fermati lì, senza attivarlo.", place: .home,
        tail: 0, isPanelText: true)

    init(seed: UInt64, haste: Double, rate: Double, meterError: Double?, careless: Bool = false) throws {
        dice = Dice(seed)
        self.haste = haste
        vo = PlayVoiceOver(clock, rate: rate, meterError: meterError)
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
        watched = WatchedGate(gate, careless: careless)
        // Il motore, la voce e il cancello collegati come nell'app.
        let tap = GuideSpeakerTap(inner: speaker)
        engine = GuideEngine(copione: try XCTUnwrap(Self.copione), platform: .ipad, voiceOver: true, host: self, speaker: tap,
                             gate: watched, clock: clock)
        conversation = GuideConversation(engine: engine, gate: gate, speaker: tap, platform: .ipad) { [weak self] in
            self?.cursor?.isPanelText == true
        }
        gate.isFocusCurrent = { [weak self] in self?.isCursorInPlace ?? true }
        // Le spie delle regole.
        let decide = gate.courtesy
        gate.courtesy = { [weak self] in
            let c = decide()
            self?.courtesy = c
            return c
        }
        watched.onRequest = { [weak self] in self?.requestedAt = clock.now }
        speaker.onStart = { [weak self] in self?.guideStarts($0) }
        speaker.onEnd = { [weak self] in
            self?.note("guida: tace")
            self?.guideEnd = clock.now
        }
        tap.log = { [weak self] in if $0.hasPrefix("voce:superata") { self?.skipped += 1; self?.note("guida: \($0)") } }
        gate.trace = { [weak self] in self?.note("  cancello \($0)") }
        vo.onCut = { [weak self] in self?.voiceOverIsCut($0) }
    }

    /// Le istruzioni superate che la guida non ha detto.
    private(set) var skipped = 0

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

    private func guideStarts(_ clip: String) {
        spoken += 1
        let now = clock.now
        note("guida: \(clip)")
        // Un'azione sfogliata proprio nell'attimo prima di una frase: VoiceOver parla senza che iOS avvisi l'app, e il cancello non lo
        // può sapere (era così anche prima). Si conta a parte.
        if vo.isSpeaking {
            if vo.current?.isAction == true { unknowable += 1 } else { report("voci sovrapposte", clip) }
        } else if now - vo.lastEnd < 1 {
            if vo.lastWasAction { unknowable += 1 } else { report("volume abbassato", String(format: "%@ dopo %.2f s", clip, now - vo.lastEnd)) }
        }
        if pendingCursors > 0 && !cursorWasLost { report("frase prima del cursore", clip) }
        if engine.queuedClipIds.contains("lettore.nota.trovata") || engine.queuedClipIds.contains("lettore.segnalibro.finestra") {
            if clip.contains(".istruzione") { report("istruzione superata", clip) }
        }
        // Quanto la guida ha aspettato oltre ciò che doveva lasciar dire: da quando ha chiesto di parlare, dall'ultimo fatto, o dalla
        // fine di ciò che VoiceOver doveva dire. Il di più che serve: l'assestamento o il silenzio prima della sentinella, la conferma,
        // il volume che torna, il margine (più largo se la misura della voce sbaglia).
        if let said = vo.lastSpoken, !said.isAction, !cursorWasLost, now - guideEnd > 1 {
            let due: TimeInterval
            switch courtesy {
            case .essential: due = min(said.essentialEnd, said.end)
            case .text: due = min(said.start + (said.textEnd - said.start) * 1.1 * vo.longestMeasure, said.end)
            case .everything: due = said.end
            }
            let waited = now - max(due, lastChange, requestedAt)
            if waited > (vo.longestMeasure > 1 ? 3.6 : 2.6) { report("attesa evitabile", String(format: "%@ dopo %.1f s", clip, waited)) }
        }
        lastChange = now
    }

    private var guideEnd: TimeInterval = 0
    private var requestedAt: TimeInterval = 0
    private(set) var unknowable = 0

    private func voiceOverIsCut(_ u: PlayVoiceOver.Utterance) {
        let now = clock.now, clip = engine.queuedClipIds.first ?? "-", said = String(u.text.prefix(24))
        switch courtesy {
        case .essential:
            // Il nome di un'azione sfogliata può essere tagliato da una risposta della guida: l'app non sa che VoiceOver lo dice.
            if u.essentialEnd - now > 0.03, u.text == cursor?.speech.text {
                report("nome tagliato", String(format: "«%@» di %.2f s, prima di %@", said, u.essentialEnd - now, clip))
            }
        case .text:
            if u.textEnd - now > 0.03, u.text == cursor?.speech.text {
                report("testo tagliato dove si ascolta", String(format: "«%@» di %.2f s, prima di %@", said, u.textEnd - now, clip))
            }
        case .everything:
            report("VoiceOver tagliato quando la parola è della persona", "«\(said)» prima di \(clip)")
        }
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

    /// Il cursore arriva su un elemento: VoiceOver parla, le notifiche arrivano (a volte due, a volte una senza elemento).
    private func land(on element: PlayElement) {
        note("cursore su «\(element.label.prefix(40))»")
        cursor = element
        cursorWasLost = false
        lastChange = clock.now
        if element.place == .text {
            state.readerFocusMoves += 1
            state.readerFocusIndex = textIndex
            state.readerFocusIsNote = element.isNote
            changed()
        }
        vo.say(element)
        gate.focusMoved(to: element.speech)
        if dice.chance(0.3) { clock.after(0.01) { [weak self] in self?.gate.focusMoved(to: nil) } }
        state.voiceOverFocusId = element.label == "Importa un documento" ? "home.importa" : element.label
        changed()
    }

    /// L'app chiede il cursore su un elemento: arriva dopo un po', e qualche volta non arriva.
    private func askCursor(on element: PlayElement) {
        if dice.chance(0.03) { cursorWasLost = true; return }
        pendingCursors += 1
        clock.after(dice.between(0.15, 1.3)) { [weak self] in
            self?.pendingCursors -= 1
            self?.land(on: element)
        }
    }

    private func scrub() {
        let opening = state.readerContainer != .interface
        state.readerContainer = opening ? .interface : .text
        lastChange = clock.now
        gate.expectFocus("contenitore")
        changed()
        if opening { barIndex = 0 }
        askCursor(on: opening ? Self.bar[0] : Self.text[textIndex])
    }

    // MARK: La persona

    func run() {
        land(on: Self.home[0])
        clock.advance(8)
        engine.start(snapshot: GuideSnapshot())
        poll()
        let limit = clock.now + 3000
        while !isFinished && clock.now < limit {
            clock.advance(dice.between(0.05, 1.2))
            let isQuiet = !speaker.isPlaying && engine.queuedClipIds.isEmpty
            guard dice.chance(isQuiet ? 0.5 : haste), pendingCursors == 0, clock.now - lastGesture > 0.35 else { continue }
            lastGesture = clock.now
            act()
        }
        if !isFinished { report("la guida non finisce", engine.currentStepId ?? "-") }
    }

    private func act() {
        let step = engine.currentStepId ?? "-"
        let right = dice.chance(0.65)
        note("persona: agisce al passo \(step), schermata \(state.screen), contenitore \(state.readerContainer?.rawValue ?? "-")")
        if engine.held { return }
        if dice.chance(0.02), engine.state == .running, state.screen == .home || state.screen == .reader { askToLeave(); return }
        switch state.screen {
        case .home:
            if dice.chance(0.06) { land(on: Self.panel); return }
            homeIndex = right && step == "home.importa" ? min(homeIndex + 1, Self.home.count - 1) : Int(dice.between(0, 4.99))
            land(on: Self.home[homeIndex])
        case .reader where state.readerContainer != .interface:
            switch step {
            case "lettore.zeta" where right, "lettore.dimensione" where right, "lettore.uscita" where right:
                scrub()
            case "lettore.segnalibro" where right:
                if dice.chance(0.6) { vo.sayAction("Aggiungi segnalibro"); return }   // la cerca col rotore, e la sente
                openBookmark()
            case "lettore.nota" where right && state.readerFocusIsNote:
                if dice.chance(0.6) { vo.sayAction("Vai al testo che richiama la nota"); return }
                jumpToCall()
            default:
                textIndex = (textIndex + 1) % Self.text.count
                land(on: Self.text[textIndex])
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
                    self.gate.noteActivity("reimpaginazione", speaks: false)
                    self.changed()
                }
            case "lettore.uscita" where right && barIndex == 0:
                state.screen = .home
                state.tourDocumentOpen = false
                state.readerContainer = nil
                lastChange = clock.now
                homeIndex = 0
                askCursor(on: Self.home[0])
            default:
                barIndex = step == "lettore.dimensione" && right ? min(barIndex + 1, 5) : step == "lettore.uscita" ? 0 : (barIndex + 1) % Self.bar.count
                land(on: Self.bar[barIndex])
            }
        case .modal("bookmarkEditor"):
            if cursor?.label == "Conferma" && right {
                state.screen = .reader
                state.bookmarkCount += 1
                lastChange = clock.now
                askCursor(on: Self.text[textIndex])
            } else {
                land(on: PlayElement(label: cursor?.label == "Annulla" ? "Nuovo segnalibro" : "Conferma", place: .window, traits: .button))
            }
        default:
            break
        }
    }

    private func openBookmark() {
        state.screen = .modal("bookmarkEditor")
        lastChange = clock.now
        askCursor(on: PlayElement(label: "Annulla", place: .window, traits: .button))
    }

    private func jumpToCall() {
        state.noteToCallJumps += 1
        lastChange = clock.now
        gate.expectFocus("salto", mustMove: true)
        changed()
        textIndex = 1
        askCursor(on: Self.text[1])
    }

    /// «Esci dalla guida», la domanda, e poi «Continua»: con la domanda aperta VoiceOver deve poterla leggere per intero.
    private func askToLeave() {
        let before = (state, cursor)
        conversation.hold()
        state.screen = .modal("guide")
        askCursor(on: PlayElement(label: GuideWording.exitTitle, place: .window, tail: 12, traits: .header))
        clock.after(4) { [weak self] in
            self?.land(on: PlayElement(label: GuideWording.exitText, place: .window, tail: 0))
            self?.clock.after(9) { [weak self] in
                guard let self else { return }
                self.state.screen = before.0.screen
                self.lastChange = self.clock.now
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
