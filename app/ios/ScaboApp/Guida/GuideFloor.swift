//
//  GuideFloor.swift
//  ScaboApp — CHE COSA dice la guida quando viene il turno di una frase, e A CHI TOCCA LA PAROLA fra lei e VoiceOver, su iPhone e iPad
//  (decisione 47; decisione del maintainer del 15 dicembre 2026).
//
//  ── La parola ─────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  Le frasi della guida hanno la precedenza sulla coda di VoiceOver; un gesto nuovo della persona ridà la precedenza a VoiceOver. Da qui il
//  cancello (`GuideVoiceOverGateIOS`) sa quanto lasciar dire a VoiceOver prima di ogni frase:
//
//  - la guida RISPONDE a un fatto appena successo: conferme, errori spiegati, finestre che si aprono, traguardi. Precedenza: basta la
//    parte essenziale dell'elemento. Una risposta interrotta non torna (salvo quella di un traguardo, che diventa l'istruzione); se il
//    fatto succede di nuovo, la precedenza è di nuovo sua;
//  - la guida risponde, ma il passo chiedeva di ASCOLTARE: avanzare nel testo, la nota col suono all'inizio dell'elemento. La
//    persona sente tutto il testo; poi la precedenza vale sulla coda delle azioni e dei suggerimenti;
//  - la persona CHIEDE la frase (avvio, «Ripeti», il tocco magico, «Continua la guida», la chiusura): precedenza. Se prima che la guida
//    parli sposta il cursore, la parola torna a lei: chi ha chiuso la guida e apre un suo libro non se lo sente tagliare;
//  - altrimenti la parola è della persona: un'istruzione interrotta da un suo gesto, che torna una volta; un promemoria, detto perché
//    non è successo nulla; il testo del riquadro letto con VoiceOver; VoiceOver appena acceso, che dice prima di essere attivo e poi
//    dove si è. La guida aspetta che VoiceOver abbia finito tutto. Serve anche a chi cerca un'azione col rotore: VoiceOver ne dice il
//    nome senza spostare il cursore, e l'app non lo può sapere;
//  - e lo è quando la guida ha zittito VoiceOver A VUOTO: la persona si è mossa prima che la frase cominciasse. Sta esplorando: per quella
//    frase la guida non la zittisce a ogni passo, e parla quando si ferma.
//
//  ── Le frasi che non valgono più ──────────────────────────────────────────────────────────────────────────────────────
//
//  Una frase può aspettare a lungo il suo turno, e intanto le cose cambiano. Quando il turno viene, si confronta con lo stato vero
//  dell'app. Le conferme dei contenitori: chi fa lo scrub e ci ripensa subito non sente «ora sei nella barra dei comandi» nel testo, ma «sei
//  di nuovo nel testo». E i passi con un traguardo a metà strada (la nota raggiunta, la finestra del segnalibro o la scelta dei file
//  aperta):
//
//  - a traguardo raggiunto, le frasi che lo chiedono lasciano il posto alla sua: chi è nella finestra del segnalibro non deve sentirsi
//    dire «torna al testo con lo scrub», che lì vuol dire Annulla. L'istruzione delle note spiega anche il suono che le annuncia:
//    interrotta, torna anche sulla nota;
//  - a traguardo passato (la persona ha superato la nota, la finestra si è chiusa) la sua frase non si dice: «Questa è una nota» su un
//    paragrafo è falso. Se la persona la chiede, o se la frase torna, si dice l'istruzione del passo, salvo che un errore spiegato la aspetti
//    già; se torna sulla nota, la frase. Nella barra dei comandi, con la lettura ferma sulla nota, la si ridice solo a chi preme «Ripeti»;
//  - l'istruzione del segnalibro comincia con «torna al testo»: chi c'è già, e l'ha sentita cominciare, sente il promemoria, che parte da lì.
//
//  Il motore (`GuideEngine`, comune col Mac) dà la frase di un traguardo una volta e non ci torna su; sul Mac, dove si ascolta da
//  un'altra finestra, va bene così. Per questo la regola sta qui.
//

import Foundation
import ScaboGuide

struct GuideFloor {

    /// Le frasi dove la persona deve prima sentire il testo dell'elemento.
    static let afterListening: Set<String> = ["lettore.scorri.conferma", "lettore.nota.trovata"]
    /// Le istruzioni che spiegano anche altro: servono pure a traguardo raggiunto, finché non si sono sentite per intero.
    static let explanations: Set<String> = ["lettore.nota.istruzione"]
    /// Le conferme di uno scrub: dicono in quale contenitore si è.
    static let confirmsAScrub: Set<String> = ["lettore.zeta.conferma", "lettore.ritorno.conferma"]
    /// Le istruzioni che cominciano con «torna al testo».
    static let fromTheCommands: Set<String> = ["lettore.segnalibro.istruzione"]
    /// Rispondono a un fatto, ma senza precedenza loro. VoiceOver appena acceso dice lui di esserlo, e dove si è. Le ultime parole della
    /// guida ce l'hanno come frasi chieste, finché la persona non si muove; il saluto, dopo, non si dice proprio, e l'uscita solo finché la
    /// persona non è andata altrove (`movesToBeElsewhere` spostamenti).
    static let withoutPrecedence: Set<String> = [GuideFlows.Clips.voiceOverOn, GuideFlows.Clips.exit, GuideFlows.Clips.importFailed]
    static let movesToBeElsewhere = 4

    /// Un passo con un traguardo a metà strada, e le frasi che valgono solo prima, o solo finché il traguardo vale.
    private struct Passage {
        let step: String
        /// Il traguardo vale. La nota vale anche dalla barra dei comandi, se la lettura è ferma lì: ma la persona non c'è sopra (`isThere`).
        let isReached: (GuideObservation) -> Bool
        /// La frase del traguardo, e il promemoria da lì in avanti, se è suo.
        let sentence: String
        let laterReminder: String?
        let instruction: String
        /// Il promemoria del passo e l'aiuto; gli errori spiegati.
        let reminders: [String]
        let mistakes: [String]

        init?(_ step: GuideStep, platform: GuidePlatform) {
            guard let milestone = step.milestones.first(where: \.becomesInstruction), let sentence = milestone.clips.first,
                  let instruction = step.intro(GuideVariant(platform: platform, voiceOver: true), GuideObservation()).last else { return nil }
            self.step = step.id
            isReached = { milestone.reached($0, $0) }
            self.sentence = sentence
            laterReminder = milestone.reminder
            self.instruction = instruction
            reminders = [step.reminder, step.help].compactMap { $0 }
            mistakes = step.mistakes.map(\.clip)
        }

        func isThere(_ state: GuideObservation) -> Bool {
            isReached(state) && (state.screen != .reader || state.readerContainer != .interface)
        }

        /// La frase vale solo prima del traguardo.
        func isBefore(_ clip: String) -> Bool { clip == instruction || reminders.contains(clip) || mistakes.contains(clip) }
        func contains(_ clip: String) -> Bool { isBefore(clip) || clip == sentence || clip == laterReminder }
    }

    private let passages: [Passage]
    /// Le frasi dei traguardi: rispondono a un fatto, e poi diventano la nuova istruzione.
    private let milestones: Set<String>
    /// Le frasi che rispondono a un fatto e basta: conferme, errori spiegati, imprevisti. Interrotte, non tornano.
    private let answers: Set<String>

    /// La persona ha chiesto la prossima frase (o la guida intera), che non ha ancora avuto il suo turno.
    private var wasAsked = true
    /// L'ha chiesta, e da allora non si è mossa.
    private(set) var isRequested = true
    /// La richiesta è venuta da una finestra che si chiude: il cursore si sposta una volta da sé, e non è un gesto della persona.
    private var isWindowClosing = true
    /// Quante volte la persona si è spostata dall'ultima richiesta.
    private var moves = 0
    /// La frase per cui la guida ha zittito VoiceOver a vuoto: la persona si è mossa prima che cominciasse.
    private var inVain: String?
    /// Le istruzioni che VoiceOver ha fermato a metà e che tornano, finché non ricominciano.
    private var stopped: Set<String> = []
    /// Le frasi cominciate almeno una volta, e quelle sentite per intero.
    private var begun: Set<String> = []
    private var heard: Set<String> = []
    /// Le frasi dei traguardi il cui turno è già venuto: il motore da sé non le dà più.
    private var passed: Set<String> = []
    /// Le frasi dei traguardi che adesso valgono come istruzione del passo: se il traguardo non vale, si dice l'istruzione al loro posto.
    private var instructions: Set<String> = []
    /// La persona è al traguardo del passo; e ci è tornata, ma la guida non ha ancora potuto dirglielo.
    private var isAtMilestone = false
    private(set) var isReturning = false
    /// Con VoiceOver spento i contenitori non ci sono, e nessuna frase parla di scrub.
    var isWithVoiceOver = true

    init(platform: GuidePlatform) {
        let steps = GuideFlows.steps(for: platform)
        passages = steps.compactMap { Passage($0, platform: platform) }
        milestones = Set(steps.flatMap(\.milestones).flatMap(\.clips))
        answers = Set(steps.flatMap(\.confirm)).union(steps.flatMap(\.mistakes).map(\.clip)).union(GuideFlows.Clips.all)
    }

    // MARK: - Che cosa succede

    /// La persona chiede alla guida di parlare. `closingWindow`: da una finestra che si chiude.
    mutating func personAsked(closingWindow: Bool = false) {
        wasAsked = true
        isRequested = true
        isWindowClosing = closingWindow
        moves = 0
        inVain = nil
    }

    /// La prossima frase sarà l'istruzione del passo: la persona l'ha chiesta, o la guida riprende il filo. La frase di un traguardo ancora in
    /// coda (`queue`) non si può più saltare in silenzio.
    mutating func instructionIsDue(queue: [String]) { instructions.formUnion(milestones.intersection(queue)) }

    /// VoiceOver ha ripreso a parlare, e ha fermato la frase `clip` (`nil`: la guida non parlava). `cursorMoved`: il cursore si è spostato.
    /// `silencedFor`: la frase per cui la guida aveva appena zittito VoiceOver, e che non è cominciata.
    mutating func voiceOverSpoke(stopping clip: String?, cursorMoved: Bool, silencedFor waiting: String? = nil) {
        if let clip, !answers.contains(clip) { stopped.insert(clip) }
        // Un'istruzione detta al posto della frase del traguardo torna anche lei.
        if let clip, let p = passages.first(where: { $0.instruction == clip }) { instructions.insert(p.sentence) }
        if clip == nil, cursorMoved, let waiting { inVain = waiting }
        if clip != nil || (cursorMoved && !isWindowClosing) { isRequested = false }
        if cursorMoved {
            moves += 1
            isWindowClosing = false
        }
    }

    /// È venuto il turno di `clip`, che si dica o no.
    mutating func tookItsTurn(_ clip: String) {
        if milestones.contains(clip) {
            passed.insert(clip)
            instructions.insert(clip)
        }
        wasAsked = false
        isRequested = false
        inVain = nil
    }

    /// La guida ha cominciato la frase `clip`. Se è un'istruzione, quella del suo traguardo torna a essere una risposta: se non vale, non c'è altro
    /// da dire.
    mutating func guideSpoke(_ clip: String) {
        begun.insert(clip)
        stopped.remove(clip)
        if let p = passages.first(where: { $0.instruction == clip }) { instructions.remove(p.sentence) }
    }

    /// La persona ha sentito la frase per intero.
    mutating func wasHeard(_ clip: String) { heard.insert(clip) }

    /// La persona è passata in un altro contenitore: un fatto nuovo, e la frase che lo conferma ha di nuovo la sua precedenza.
    mutating func containerChanged() {
        if let clip = inVain, Self.confirmsAScrub.contains(clip) { inVain = nil }
    }

    /// Lo stato dell'app è cambiato, al passo `step`. Arrivare al traguardo, anche di nuovo, è un fatto nuovo: la sua frase è una risposta, con la
    /// sua precedenza. Torna vero se la persona ci è tornata, e la frase ha già avuto il suo turno senza arrivare in fondo: il motore da sé non
    /// la darà più. Se la guida ha altro da dire (`isIdle` falso), lo tiene a mente.
    mutating func isBackAtMilestone(of step: String?, isIdle: Bool, now: () -> GuideObservation) -> Bool {
        guard let p = passages.first(where: { $0.step == step }) else { return false }
        let wasThere = isAtMilestone
        isAtMilestone = p.isThere(now())
        if isAtMilestone && !wasThere {
            stopped.remove(p.sentence)
            if inVain == p.sentence { inVain = nil }
        }
        isReturning = isAtMilestone && (isReturning || !wasThere) && passed.contains(p.sentence) && !heard.contains(p.sentence)
        guard isReturning, isIdle else { return false }
        isReturning = false
        instructions.remove(p.sentence)     // di nuovo una risposta: se la persona passa oltre, non c'è altro da dire
        return true
    }

    // MARK: - Che cosa si dice

    /// Quando viene il turno di `clip`, con `queue` dietro di lei in coda: che cosa si dice davvero, con lo stato dell'app di adesso; `nil`,
    /// niente.
    func sentence(for clip: String, before queue: [String], now: () -> GuideObservation) -> String? {
        switch clip {
        case GuideFlows.Clips.goodbye: return isRequested ? clip : nil      // «Buona lettura» a chi sta già leggendo non serve
        case GuideFlows.Clips.exit: return moves < Self.movesToBeElsewhere ? clip : nil
        case _ where Self.confirmsAScrub.contains(clip): return Self.confirmation(clip, in: now().readerContainer)
        default: break
        }
        guard let p = passages.first(where: { $0.contains(clip) }) else { return clip }
        let state = now()
        if p.isThere(state) {
            guard p.isBefore(clip) else { return clip }
            if Self.explanations.contains(clip) && !heard.contains(clip) { return clip }
            if p.reminders.contains(clip) { return p.laterReminder ?? p.sentence }
            return queue.contains(p.sentence) ? nil : p.sentence
        }
        // La persona è nella barra dei comandi, e la lettura l'aspetta sulla nota.
        let isWaitingThere = p.isReached(state)
        switch clip {
        case p.laterReminder: return isWaitingThere ? clip : p.reminders.first
        case p.sentence:
            // La prima volta la persona ci è solo passata, e sa già che cosa cercare; dopo, la frase è l'istruzione che chiede o che torna.
            guard instructions.contains(clip) else { return nil }
            if isWaitingThere { return wasAsked ? clip : nil }
            return p.mistakes.contains(where: queue.contains) ? nil : instruction(of: p, in: state)
        case p.instruction: return instruction(of: p, in: state)
        default: return clip
        }
    }

    /// La conferma di uno scrub, nel contenitore di adesso: la persona può averci ripensato.
    private static func confirmation(_ clip: String, in container: GuideObservation.Container?) -> String? {
        switch container {
        case .text: return "lettore.ritorno.conferma"
        case .interface: return clip == "lettore.zeta.conferma" ? clip : nil
        case .other: return clip
        case nil: return nil     // il documento si è chiuso
        }
    }

    /// L'istruzione del passo, per dove la persona è adesso.
    private func instruction(of p: Passage, in state: GuideObservation) -> String? {
        guard isWithVoiceOver, Self.fromTheCommands.contains(p.instruction), begun.contains(p.instruction), state.screen == .reader,
              state.readerContainer == .text else { return p.instruction }
        return p.reminders.first
    }

    /// Saltata, la frase di un traguardo non torna in coda.
    func isOfAMilestone(_ clip: String) -> Bool { milestones.contains(clip) }

    /// La prossima frase della coda che si dirà davvero: com'è in coda, e com'è quando si dice.
    func next(in queue: [String], now: () -> GuideObservation) -> (clip: String, said: String)? {
        for (i, clip) in queue.enumerated() {
            if let said = sentence(for: clip, before: Array(queue[(i + 1)...]), now: now) { return (clip, said) }
        }
        return nil
    }

    /// Quanto si lascia dire a VoiceOver prima della prossima frase della coda. `now`: lo stato vero dell'app.
    func courtesy(queue: [String], isReadingPanel: Bool, now: () -> GuideObservation) -> GuideVoiceOverGateIOS.Courtesy {
        if isRequested { return .essential }
        guard let (clip, said) = next(in: queue, now: now), !isReadingPanel, said != inVain, !stopped.contains(said),
              // Un promemoria resta un promemoria, anche se al suo posto si dice la frase del traguardo.
              answersAFact(clip), answersAFact(said) else { return .everything }
        return Self.afterListening.contains(said) ? .text : .essential
    }

    private func answersAFact(_ clip: String) -> Bool {
        !Self.withoutPrecedence.contains(clip) && (answers.contains(clip) || milestones.contains(clip))
    }
}

/// La guida di iPhone e iPad vista dall'app: il motore, la voce e il cancello di VoiceOver, collegati secondo `GuideFloor`. Un posto solo,
/// per l'app (`GuideCoordinator`) e per le prove.
final class GuideConversation {

    private var floor: GuideFloor
    private let copione: Copione
    private weak var engine: GuideEngine?
    private weak var gate: GuideVoiceOverGateIOS?
    private weak var host: GuideHost?
    /// La frase che la guida sta dicendo davvero, e quella per cui il cancello aspettava l'ultima volta che ha chiesto.
    private var speaking: String?
    private var waiting: String?
    /// Il contenitore del lettore, l'ultima volta che si è guardato.
    private var container: GuideObservation.Container?
    /// La persona ha sentito fino in fondo una frase che nomina lo scrub per intero (`GuideEngine.scrubFullForm`).
    private var scrubWasNamed = false

    /// `isReadingPanel`: il cursore di VoiceOver è sul testo del riquadro della guida. `isTyping`: la persona sta scrivendo in un campo.
    init(engine: GuideEngine, copione: Copione, gate: GuideVoiceOverGateIOS, speaker: GuideSpeakerTap, host: GuideHost,
         isReadingPanel: @escaping () -> Bool, isTyping: @escaping () -> Bool) {
        floor = GuideFloor(platform: host.platform)
        floor.isWithVoiceOver = host.isVoiceOverRunning
        self.copione = copione
        self.engine = engine
        self.gate = gate
        self.host = host
        gate.onActivity = { [weak self] cursorMoved, wasSilenced in
            guard let self, let engine = self.engine else { return }
            self.floor.voiceOverSpoke(stopping: self.speaking, cursorMoved: cursorMoved, silencedFor: wasSilenced ? self.waiting : nil)
            engine.handle(.voiceOverActivity)
            // Se non resta niente da dire la guida finisce subito, senza aspettare il silenzio di VoiceOver.
            if engine.state == .finishing, let last = engine.queuedClipIds.first, self.said(for: last) == nil { self.gate?.standDown() }
        }
        gate.courtesy = { [weak self] in
            guard let self, let engine = self.engine else { return .everything }
            self.waiting = self.floor.next(in: engine.queuedClipIds, now: self.now)?.said
            return self.floor.courtesy(queue: engine.queuedClipIds, isReadingPanel: isReadingPanel(), now: self.now)
        }
        gate.mustWait = { [weak self] in isTyping() && self?.floor.isRequested == false }
        speaker.turn = { [weak self] clip in
            guard let self else { return .say(clip) }
            let id = Self.queueId(of: clip.clipId)
            defer { self.floor.tookItsTurn(id) }
            // Il motore dia per detta la frase di un traguardo passato, se no la rimette in coda; le altre no: possono nominare lo scrub.
            return self.said(for: clip.clipId).map { .say($0) } ?? .skip(countsAsSaid: self.floor.isOfAMilestone(id))
        }
        speaker.onStart = { [weak self] clip in
            let id = Self.queueId(of: clip.clipId)
            self?.speaking = id
            self?.floor.guideSpoke(id)
        }
        speaker.onEnd = { [weak self] clip, isComplete in
            guard let self else { return }
            if isComplete {
                self.floor.wasHeard(Self.queueId(of: clip.clipId))
                if clip.displayText.localizedCaseInsensitiveContains(GuideEngine.scrubFullForm) { self.scrubWasNamed = true }
            }
            self.speaking = nil
            self.gate?.guideSpeechEnded()
        }
        speaker.onSkip = { [weak gate] in gate?.guideSpeechEnded() }   // la frase dopo la segue subito
    }

    /// Che cosa si dice, e si scrive nel riquadro, al posto della frase `clipId` che il motore ha appena tolto dalla coda; `nil`, niente.
    func said(for clipId: String) -> ResolvedClip? {
        guard let engine else { return nil }
        let id = Self.queueId(of: clipId)
        guard let chosen = floor.sentence(for: id, before: engine.queuedClipIds, now: now) else { return nil }
        guard chosen != id else { return copione.resolve(clipId, for: engine.variant) }
        // Chi non ha ancora sentito lo scrub per intero (una guida ripresa da qui) sente la versione che lo spiega.
        let full = scrubWasNamed ? nil : copione.resolve(chosen + Copione.firstMentionSuffix, for: engine.variant)
        return full ?? copione.resolve(chosen, for: engine.variant)
    }

    /// Lo stato vero dell'app.
    private func now() -> GuideObservation { host?.observe() ?? GuideObservation() }

    /// Il nome della frase nella coda del motore: la versione `.prima` ci sta col nome senza suffisso.
    private static func queueId(of clipId: String) -> String {
        clipId.hasSuffix(Copione.firstMentionSuffix) ? String(clipId.dropLast(Copione.firstMentionSuffix.count)) : clipId
    }

    // MARK: - Ciò che succede nell'app

    /// Lo stato dell'app è cambiato: il motore lo valuta.
    func stateChanged() {
        engine?.handle(.stateChanged)
        let container = now().readerContainer
        if container != self.container {
            self.container = container
            if let clip = waiting, GuideFloor.confirmsAScrub.contains(clip) { waiting = nil }  // se ha zittito, era per dire lo scrub di prima
            floor.containerChanged()
        }
        notePlace()
    }

    /// L'app si è guardata di nuovo, ed è come prima: forse adesso la guida può dire ciò che teneva a mente.
    func stateIsTheSame() {
        if floor.isReturning { notePlace() }
    }

    /// Se la persona è tornata a un traguardo la cui frase non è ancora arrivata in fondo (sulla nota c'era solo passata), la si ridice.
    private func notePlace() {
        guard let engine else { return }
        let isIdle = engine.queuedClipIds.isEmpty && engine.playingClipId == nil
        if floor.isBackAtMilestone(of: engine.currentStepId, isIdle: isIdle, now: now) { engine.handle(.repeatRequested) }
    }

    /// «Ripeti».
    func repeatRequested() { request(.repeatRequested) }

    /// Il tocco magico: a voce ferma riprende o ripete, mentre la guida parla è una pausa.
    func magicTap() {
        if engine?.playingClipId == nil { request(.magicTap) } else { engine?.handle(.magicTap) }
    }

    private func request(_ event: GuideEvent) {
        floor.personAsked()
        gate?.personAsked()
        engine?.handle(event)
        instructionIsDue()
    }

    /// Una chiamata, un'altra app: la guida tace; alla fine riprende il filo.
    func interruption(began: Bool) {
        engine?.handle(.interruption(began: began))
        if !began { instructionIsDue() }
    }

    /// VoiceOver si è acceso o spento: la guida lo dice, e ridice l'istruzione per la variante nuova.
    func voiceOverChanged(_ isOn: Bool) {
        floor.isWithVoiceOver = isOn
        engine?.handle(.voiceOverChanged(isOn))
        instructionIsDue()
    }

    /// Il motore ha appena messo in coda che cosa ridire (il turno viene dopo: il cancello non apre mai subito).
    private func instructionIsDue() { floor.instructionIsDue(queue: engine?.queuedClipIds ?? []) }

    /// La domanda d'uscita è aperta: la guida tace, e una frase che aspettava non zittisce VoiceOver mentre la legge.
    func hold() {
        engine?.hold()
        gate?.standDown()
    }

    /// «Continua la guida»: la frase fermata riparte per intero.
    func release() {
        floor.personAsked(closingWindow: true)
        engine?.release()
        instructionIsDue()
    }

    /// La guida si chiude, perché la persona esce o ha fatto le sue scelte: l'ultima frase.
    func exit(choices: GuideFinalChoices) {
        floor.personAsked(closingWindow: true)
        engine?.exit(choices: choices)
    }

    func finalChoicesMade(_ choices: GuideFinalChoices) {
        floor.personAsked(closingWindow: true)
        engine?.finalChoicesMade(choices)
    }

    /// Un'azione chiesta dal motore è finita. Se non è riuscita la guida si chiude, e lo dice.
    func hostActionFinished(_ action: GuideHostAction, success: Bool) {
        if !success { floor.personAsked(closingWindow: true) }
        engine?.hostActionFinished(action, success: success)
    }
}
