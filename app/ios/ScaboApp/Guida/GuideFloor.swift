//
//  GuideFloor.swift
//  ScaboApp — A CHI TOCCA LA PAROLA fra la guida e VoiceOver, su iPhone e iPad (decisione 47; decisione del maintainer del 15 dicembre
//  2026). Le frasi della guida hanno la precedenza sulla coda di VoiceOver; un gesto nuovo della persona ridà la precedenza a
//  VoiceOver. Da qui il cancello (`GuideVoiceOverGateIOS`) sa quanto lasciar dire a VoiceOver prima di ogni frase:
//
//  - la guida RISPONDE a un fatto appena successo: conferme, errori spiegati, finestre che si aprono, traguardi. Precedenza: basta la
//    parte essenziale dell'elemento;
//  - la guida risponde, ma il passo chiedeva di ASCOLTARE: avanzare nel testo, la nota col suono all'inizio dell'elemento. La
//    persona sente tutto il testo; poi la precedenza vale sulla coda delle azioni e dei suggerimenti;
//  - la persona CHIEDE la frase (avvio, «Ripeti», il tocco magico, «Continua la guida»): precedenza. Se prima che la guida parli sposta
//    il cursore, la parola torna a lei;
//  - altrimenti la parola è della persona: un'istruzione interrotta da un suo gesto, che torna una volta; un promemoria, detto perché
//    non è successo nulla; il testo del riquadro letto con VoiceOver; VoiceOver appena acceso, che dice prima di essere attivo e poi
//    dove si è. La guida aspetta che VoiceOver abbia finito tutto. Serve anche a chi cerca un'azione col rotore: VoiceOver ne dice il
//    nome senza spostare il cursore, e l'app non lo può sapere.
//
//  Un'istruzione interrotta che aspetta di tornare è SUPERATA quando in coda c'è già la frase di un traguardo dello stesso passo: chi
//  è già sulla nota non deve risentire «muoviti fino a una nota» (trovato con la persona a caso di `GuideVoiceOverPlayTests`; era così
//  anche nella build 71). Non si dice, e si passa alla frase del traguardo. Un'istruzione mai cominciata si dice comunque, anche a
//  traguardo già raggiunto: può spiegare altro (il suono che annuncia le note).
//

import ScaboGuide

struct GuideFloor {

    /// Le frasi dove la persona deve prima sentire il testo dell'elemento.
    static let afterListening: Set<String> = ["lettore.scorri.conferma", "lettore.nota.trovata"]

    /// Le frasi dei traguardi dei passi, che diventano la nuova istruzione.
    private let milestones: Set<String>
    /// Le frasi con cui la guida risponde a qualcosa di appena successo, traguardi compresi.
    private let answers: Set<String>
    /// La persona ha chiesto la prossima frase (o la guida intera).
    private var isRequested = true
    /// La richiesta è venuta da una finestra che si chiude: il cursore si sposta una volta da sé, e non è un gesto della persona.
    private var isWindowClosing = true
    /// Le frasi che VoiceOver ha fermato a metà, finché non ricominciano.
    private var stopped: Set<String> = []

    init(platform: GuidePlatform) {
        let steps = GuideFlows.steps(for: platform)
        milestones = Set(steps.flatMap(\.milestones).filter(\.becomesInstruction).flatMap(\.clips))
        answers = Set(steps.flatMap(\.confirm)).union(steps.flatMap(\.mistakes).map(\.clip))
            .union(steps.flatMap(\.milestones).flatMap(\.clips)).union(GuideFlows.Clips.all)
            .subtracting([GuideFlows.Clips.voiceOverOn])
    }

    /// La persona chiede alla guida di parlare. `closingWindow`: da una finestra che si chiude.
    mutating func personAsked(closingWindow: Bool = false) {
        isRequested = true
        isWindowClosing = closingWindow
    }

    /// VoiceOver ha ripreso a parlare, e ha fermato la frase `clip` (`nil`: la guida non parlava). `cursorMoved`: il cursore si è spostato.
    mutating func voiceOverSpoke(stopping clip: String?, cursorMoved: Bool) {
        if let clip { stopped.insert(clip) }
        if clip != nil || (cursorMoved && !isWindowClosing) { isRequested = false }
        if cursorMoved { isWindowClosing = false }
    }

    /// La guida ha cominciato la frase `clip`.
    mutating func guideSpoke(_ clip: String) {
        isRequested = false
        stopped.remove(clip)
    }

    /// L'istruzione `clip`, già cominciata e fermata, è superata dalla frase di un traguardo che la segue in coda (le risposte e gli
    /// imprevisti non lo sono mai).
    func isOutdated(_ clip: String, before queue: [String]) -> Bool {
        stopped.contains(clip) && !answers.contains(clip) && !GuideFlows.Clips.all.contains(clip)
            && queue.contains(where: milestones.contains)
    }

    /// La prossima frase che si dirà davvero.
    private func next(in queue: [String]) -> String? {
        queue.indices.first { !isOutdated(queue[$0], before: Array(queue[($0 + 1)...])) }.map { queue[$0] }
    }

    /// Quanto si lascia dire a VoiceOver prima della prossima frase della coda.
    func courtesy(queue: [String], isReadingPanel: Bool) -> GuideVoiceOverGateIOS.Courtesy {
        if isRequested { return .essential }
        guard let clip = next(in: queue), !isReadingPanel, !stopped.contains(clip), answers.contains(clip) else { return .everything }
        return Self.afterListening.contains(clip) ? .text : .essential
    }
}

/// Il motore, la voce della guida e il cancello di VoiceOver, collegati secondo `GuideFloor`: un posto solo, per l'app
/// (`GuideCoordinator`) e per le prove.
final class GuideConversation {

    private var floor: GuideFloor
    private weak var engine: GuideEngine?
    private weak var gate: GuideVoiceOverGateIOS?

    /// `isReadingPanel`: il cursore di VoiceOver è sul testo del riquadro della guida.
    init(engine: GuideEngine, gate: GuideVoiceOverGateIOS, speaker: GuideSpeakerTap, platform: GuidePlatform,
         isReadingPanel: @escaping () -> Bool) {
        floor = GuideFloor(platform: platform)
        self.engine = engine
        self.gate = gate
        gate.onActivity = { [weak self] cursorMoved in
            guard let self, let engine = self.engine else { return }
            self.floor.voiceOverSpoke(stopping: engine.playingClipId, cursorMoved: cursorMoved)
            engine.handle(.voiceOverActivity)
        }
        gate.courtesy = { [weak self] in
            guard let self, let engine = self.engine else { return .everything }
            return self.floor.courtesy(queue: engine.queuedClipIds, isReadingPanel: isReadingPanel())
        }
        speaker.isOutdated = { [weak self] in self?.isOutdated($0) ?? false }
        speaker.onStart = { [weak self] in self?.floor.guideSpoke(Self.queueId(of: $0)) }
        speaker.onEnd = { [weak gate] in gate?.guideSpeechEnded() }
    }

    /// La frase che il motore ha appena tolto dalla coda è superata: non si dice, e non passa nemmeno dal riquadro.
    func isOutdated(_ clipId: String) -> Bool {
        guard let engine else { return false }
        return floor.isOutdated(Self.queueId(of: clipId), before: engine.queuedClipIds)
    }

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
