//
//  GuideFloor.swift
//  ScaboApp — A CHI TOCCA LA PAROLA fra la guida e VoiceOver, su iPhone e iPad (decisione 47; decisione del maintainer del 15 dicembre
//  2026). Le frasi della guida hanno la precedenza sulla coda di VoiceOver; un gesto nuovo della persona ridà la precedenza a
//  VoiceOver. Da qui il cancello (`GuideVoiceOverGateIOS`) sa quanto lasciar dire a VoiceOver prima di ogni frase:
//
//  - la guida RISPONDE a un fatto appena successo: conferme, errori spiegati, finestre che si aprono, traguardi. Precedenza: basta la
//    parte essenziale dell'elemento. Una risposta interrotta non torna (salvo quella di un traguardo, che diventa l'istruzione); se il
//    fatto succede di nuovo, la precedenza è di nuovo sua;
//  - la guida risponde, ma il passo chiedeva di ASCOLTARE: avanzare nel testo, la nota col suono all'inizio dell'elemento. La
//    persona sente tutto il testo; poi la precedenza vale sulla coda delle azioni e dei suggerimenti;
//  - la persona CHIEDE la frase (avvio, «Ripeti», il tocco magico, «Continua la guida»): precedenza. Se prima che la guida parli sposta
//    il cursore, la parola torna a lei;
//  - altrimenti la parola è della persona: un'istruzione interrotta da un suo gesto, che torna una volta; un promemoria, detto perché
//    non è successo nulla; il testo del riquadro letto con VoiceOver; VoiceOver appena acceso, che dice prima di essere attivo e poi
//    dove si è. La guida aspetta che VoiceOver abbia finito tutto. Serve anche a chi cerca un'azione col rotore: VoiceOver ne dice il
//    nome senza spostare il cursore, e l'app non lo può sapere.
//
//  Un'istruzione interrotta che aspetta di tornare è SUPERATA quando in coda c'è già la frase di un traguardo dello stesso passo, e il
//  traguardo vale ancora: chi è già sulla nota non deve risentire «muoviti fino a una nota» (trovato con la persona a caso di
//  `GuideVoiceOverPlayTests`; era così anche nella build 71). Non si dice, e si passa alla frase del traguardo. Chi sulla nota ci è solo
//  passato, invece, l'istruzione la risente. Un'istruzione mai cominciata si dice comunque, anche a traguardo già raggiunto: può spiegare
//  altro (il suono che annuncia le note).
//

import ScaboGuide

struct GuideFloor {

    /// Le frasi dove la persona deve prima sentire il testo dell'elemento.
    static let afterListening: Set<String> = ["lettore.scorri.conferma", "lettore.nota.trovata"]

    /// I traguardi dei passi: le loro frasi rispondono a un fatto, e poi diventano la nuova istruzione.
    private let milestones: [GuideMilestone]
    /// Le frasi che rispondono a un fatto e basta: conferme, errori spiegati, imprevisti. Interrotte, non tornano.
    private let answers: Set<String>
    /// La persona ha chiesto la prossima frase (o la guida intera).
    private var isRequested = true
    /// La richiesta è venuta da una finestra che si chiude: il cursore si sposta una volta da sé, e non è un gesto della persona.
    private var isWindowClosing = true
    /// Le istruzioni che VoiceOver ha fermato a metà e che tornano, finché non ricominciano.
    private var stopped: Set<String> = []

    init(platform: GuidePlatform) {
        let steps = GuideFlows.steps(for: platform)
        milestones = steps.flatMap(\.milestones)
        answers = Set(steps.flatMap(\.confirm)).union(steps.flatMap(\.mistakes).map(\.clip)).union(GuideFlows.Clips.all)
    }

    /// La persona chiede alla guida di parlare. `closingWindow`: da una finestra che si chiude.
    mutating func personAsked(closingWindow: Bool = false) {
        isRequested = true
        isWindowClosing = closingWindow
    }

    /// VoiceOver ha ripreso a parlare, e ha fermato la frase `clip` (`nil`: la guida non parlava). `cursorMoved`: il cursore si è spostato.
    mutating func voiceOverSpoke(stopping clip: String?, cursorMoved: Bool) {
        if let clip, !answers.contains(clip) { stopped.insert(clip) }
        if clip != nil || (cursorMoved && !isWindowClosing) { isRequested = false }
        if cursorMoved { isWindowClosing = false }
    }

    /// La guida ha cominciato la frase `clip`.
    mutating func guideSpoke(_ clip: String) {
        isRequested = false
        stopped.remove(clip)
    }

    /// L'istruzione `clip`, già cominciata e fermata, è superata dalla frase di un traguardo che la segue in coda e che, con lo stato
    /// dell'app di adesso, vale ancora.
    func isOutdated(_ clip: String, before queue: [String], now: () -> GuideObservation) -> Bool {
        guard stopped.contains(clip) else { return false }
        let reached = milestones.filter { $0.becomesInstruction && $0.clips.contains(where: queue.contains) }
        guard !reached.isEmpty else { return false }
        let state = now()
        return reached.contains { $0.reached(state, state) }
    }

    /// La prossima frase che si dirà davvero.
    private func next(in queue: [String], now: () -> GuideObservation) -> String? {
        queue.indices.first { !isOutdated(queue[$0], before: Array(queue[($0 + 1)...]), now: now) }.map { queue[$0] }
    }

    /// Quanto si lascia dire a VoiceOver prima della prossima frase della coda. `now`: lo stato vero dell'app.
    func courtesy(queue: [String], isReadingPanel: Bool, now: () -> GuideObservation) -> GuideVoiceOverGateIOS.Courtesy {
        if isRequested { return .essential }
        guard let clip = next(in: queue, now: now), !isReadingPanel, !stopped.contains(clip), answersAFact(clip) else { return .everything }
        return Self.afterListening.contains(clip) ? .text : .essential
    }

    /// La frase risponde a un fatto appena successo. VoiceOver appena acceso no: dice lui di esserlo, e dove si è.
    private func answersAFact(_ clip: String) -> Bool {
        clip != GuideFlows.Clips.voiceOverOn && (answers.contains(clip) || milestones.contains { $0.clips.contains(clip) })
    }
}

/// Il motore, la voce della guida e il cancello di VoiceOver, collegati secondo `GuideFloor`: un posto solo, per l'app
/// (`GuideCoordinator`) e per le prove.
final class GuideConversation {

    private var floor: GuideFloor
    private weak var engine: GuideEngine?
    private weak var gate: GuideVoiceOverGateIOS?
    private weak var host: GuideHost?

    /// `isReadingPanel`: il cursore di VoiceOver è sul testo del riquadro della guida.
    init(engine: GuideEngine, gate: GuideVoiceOverGateIOS, speaker: GuideSpeakerTap, host: GuideHost,
         isReadingPanel: @escaping () -> Bool) {
        floor = GuideFloor(platform: host.platform)
        self.engine = engine
        self.gate = gate
        self.host = host
        gate.onActivity = { [weak self] cursorMoved in
            guard let self, let engine = self.engine else { return }
            self.floor.voiceOverSpoke(stopping: engine.playingClipId, cursorMoved: cursorMoved)
            engine.handle(.voiceOverActivity)
        }
        gate.courtesy = { [weak self] in
            guard let self, let engine = self.engine else { return .everything }
            return self.floor.courtesy(queue: engine.queuedClipIds, isReadingPanel: isReadingPanel(), now: self.now)
        }
        speaker.isOutdated = { [weak self] in self?.isOutdated($0) ?? false }
        speaker.onStart = { [weak self] in self?.floor.guideSpoke(Self.queueId(of: $0)) }
        speaker.onEnd = { [weak gate] in gate?.guideSpeechEnded() }
    }

    /// La frase che il motore ha appena tolto dalla coda è superata: non si dice, e non passa nemmeno dal riquadro.
    func isOutdated(_ clipId: String) -> Bool {
        guard let engine else { return false }
        return floor.isOutdated(Self.queueId(of: clipId), before: engine.queuedClipIds, now: now)
    }

    /// Lo stato vero dell'app.
    private func now() -> GuideObservation { host?.observe() ?? GuideObservation() }

    /// Il nome della frase nella coda del motore: la versione `.prima` ci sta col nome senza suffisso.
    private static func queueId(of clipId: String) -> String {
        clipId.hasSuffix(Copione.firstMentionSuffix) ? String(clipId.dropLast(Copione.firstMentionSuffix.count)) : clipId
    }

    /// «Ripeti».
    func repeatRequested() {
        floor.personAsked()
        engine?.handle(.repeatRequested)
    }

    /// Il tocco magico: a voce ferma riprende o ripete, mentre la guida parla è una pausa.
    func magicTap() {
        if engine?.playingClipId == nil { floor.personAsked() }
        engine?.handle(.magicTap)
    }

    /// La domanda d'uscita è aperta: la guida tace, e una frase che aspettava non zittisce VoiceOver mentre la legge.
    func hold() {
        engine?.hold()
        gate?.standDown()
    }

    /// «Continua la guida»: la frase fermata riparte per intero.
    func release() {
        floor.personAsked(closingWindow: true)
        engine?.release()
    }
}
