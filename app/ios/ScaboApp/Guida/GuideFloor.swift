//
//  GuideFloor.swift
//  ScaboApp — la guida di iPhone e iPad collegata alla sua regola (decisione 47; decisione del maintainer del 15 dicembre 2026).
//
//  La regola, cioè CHE COSA dice la guida quando viene il turno di una frase e A CHI TOCCA LA PAROLA fra lei e VoiceOver, sta nel pacchetto
//  ScaboGuide (`GuideFloor`, con le sue spiegazioni), comune col Mac dal giro «la guida, chiusura e test esterno» (19 dicembre 2026). Qui c'è
//  il collegamento di iPhone e iPad: il motore, la voce e il cancello di VoiceOver (`GuideVoiceOverGateIOS`), con la precedenza delle frasi
//  sulla coda di VoiceOver, la forma con lo scrub nominato per intero, e i fatti dell'app che la regola deve sapere.
//

import Foundation
import ScaboGuide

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
    /// Lo scrub è già stato nominato per intero («lo strofinamento a due dita, detto anche scrub»), e le frasi sentite in quella forma: ripetute, si
    /// ridicono uguali. È la regola del motore, che però non sa delle frasi dette al posto delle sue: su iPhone e iPad la forma si sceglie qui.
    private var scrubWasNamed = false
    private var heardInFull: Set<String> = []
    private var startedAt: TimeInterval = 0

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
            let state = self.now()
            self.floor.voiceOverSpoke(stopping: self.speaking, cursorMoved: cursorMoved,
                                      inTheText: state.screen == .reader && state.readerContainer == .text,
                                      silencedFor: wasSilenced ? self.waiting : nil)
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
        engine.onMistake = { [weak self] in self?.floor.mistakeHappened($0) }
        speaker.turn = { [weak self] clip in
            guard let self else { return .say(clip) }
            let id = Self.queueId(of: clip.clipId), said = self.said(for: clip.clipId)
            if said == nil, self.floor.isAnUnexplainedMistake(id) { self.engine?.mistakeNotExplained(id, timesSaid: self.floor.timesSaid[id] ?? 0) }
            self.floor.tookItsTurn(id, saying: said.map { Self.queueId(of: $0.clipId) })
            // Il motore dia per detta la frase di un traguardo passato, se no la rimette in coda; le altre no: possono nominare lo scrub.
            return said.map { .say($0) } ?? .skip(countsAsSaid: self.floor.isOfAMilestone(id))
        }
        speaker.onStart = { [weak self] clip in
            guard let self else { return }
            let id = Self.queueId(of: clip.clipId)
            self.speaking = id
            self.startedAt = self.gate?.uptime ?? 0
            self.floor.guideSpoke(id)
        }
        speaker.onEnd = { [weak self] clip, isComplete in
            guard let self else { return }
            let id = Self.queueId(of: clip.clipId), elapsed = (self.gate?.uptime ?? 0) - self.startedAt
            if isComplete { self.floor.wasHeard(id) } else { self.floor.wasStopped(id) }
            if let after = Self.secondsUntilScrubIsNamed(in: clip), isComplete || elapsed >= after {
                self.scrubWasNamed = true
                if id != clip.clipId { self.heardInFull.insert(id) }
            }
            self.speaking = nil
            self.gate?.guideSpeechEnded()
        }
        speaker.onSkip = { [weak gate] in gate?.guideSpeechEnded() }   // la frase dopo la segue subito
    }

    /// Che cosa si dice, e si scrive nel riquadro, al posto della frase `clipId` che il motore ha appena tolto dalla coda; `nil`, niente.
    func said(for clipId: String) -> ResolvedClip? {
        guard let engine, let id = floor.sentence(for: Self.queueId(of: clipId), before: engine.queuedClipIds, now: now) else { return nil }
        let isInFull = !scrubWasNamed || heardInFull.contains(id)
        let full = isInFull ? copione.resolve(id + Copione.firstMentionSuffix, for: engine.variant) : nil
        if let resolved = full ?? copione.resolve(id, for: engine.variant) { return resolved }
        // La forma per il posto (`.fra_i_comandi`, `.altrove`) c'è solo dove serve: altrove vale la frase di sempre.
        let placeless = GuideFloor.samePlaceless(id)
        guard placeless != id else { return nil }
        let fullPlaceless = isInFull ? copione.resolve(placeless + Copione.firstMentionSuffix, for: engine.variant) : nil
        return fullPlaceless ?? copione.resolve(placeless, for: engine.variant)
    }

    /// Dopo quanti secondi dall'inizio la frase ha nominato lo scrub per intero; `nil` se non lo fa. Gli stessi conti del motore: il momento
    /// misurato sull'audio (giro del 19 dicembre 2026), o la stima dalla posizione del nome nel testo.
    private static func secondsUntilScrubIsNamed(in clip: ResolvedClip) -> TimeInterval? { GuideEngine.secondsUntilScrubIsNamed(in: clip) }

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
        if floor.isReturning || floor.owesAnAnswer { notePlace() }
    }

    /// Se la persona è tornata a un traguardo la cui frase non è ancora arrivata in fondo (sulla nota c'era solo passata), la si ridice. E chi ha
    /// chiesto quando in coda c'era solo ciò che non valeva più sente l'istruzione.
    private func notePlace() {
        guard let engine, engine.state == .running else { return }
        let isIdle = engine.queuedClipIds.isEmpty && engine.playingClipId == nil
        let isBack = floor.isBackAtMilestone(of: engine.currentStepId, isIdle: isIdle, now: now)
        if isIdle && floor.owesAnAnswer {
            request(.repeatRequested, hasPrecedence: !floor.hasMovedSinceItOwes)
        } else if isBack {
            engine.handle(.repeatRequested)
        }
    }

    /// «Ripeti».
    func repeatRequested() { request(.repeatRequested) }

    /// Il tocco magico: a voce ferma riprende o ripete. Mentre la guida parla è una pausa, e la richiesta resta per quando riprende.
    func magicTap() { request(.magicTap) }

    /// `hasPrecedence` falso: la persona aveva chiesto, non ha avuto risposta, e intanto si è mossa; la risposta aspetta VoiceOver.
    private func request(_ event: GuideEvent, hasPrecedence: Bool = true) {
        floor.personAsked(hasPrecedence: hasPrecedence)
        if hasPrecedence { gate?.personAsked() }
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
