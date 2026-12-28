//
//  GuideEngine.swift
//  ScaboGuide — il MOTORE della guida. Esegue i passi di un percorso (`GuideFlows`) parlando con le frasi del copione, sempre
//  attraverso il cancello di VoiceOver dell'ospite: la voce della guida parte solo quando il cancello si apre, e si ferma appena
//  VoiceOver riprende a parlare per un'azione della persona. Fra una frase e l'altra legge lo stato VERO dell'app dall'ospite e
//  avanza solo quando il passo è davvero fatto.
//
//  Le regole, in breve (il perché nel referto del giro e nella decisione 47):
//  - una frase sola per volta, in coda; ogni frase aspetta il cancello, che su iPhone e iPad lascia dire a VoiceOver quanto serve
//    (la parte essenziale, il testo o tutto) e poi, se serve, lo zittisce (`GuideVoiceOverGateIOS`), e sul Mac si apre a turno;
//  - un'attività di VoiceOver (fuoco spostato, schermata cambiata…) ferma la frase in corso; un'istruzione interrotta si
//    ridice una volta sola, quando il cancello si riapre; le conferme e gli avvisi interrotti no;
//  - un passo è fatto quando la sua condizione sullo stato vero è vera; allora la guida conferma (aperto il cancello) e avanza;
//  - chi non agisce riceve un promemoria dopo un po', poi un aiuto più ampio, poi più nulla (c'è sempre «Ripeti»);
//  - un errore riconoscibile riceve una spiegazione calma, al più due volte e non troppo spesso;
//  - fuori posto (un'altra scheda, una finestra inattesa, il documento chiuso) la guida lo dice una volta, aspetta (o riapre
//    il documento) e, tornato tutto a posto, ridice l'istruzione;
//  - il tocco magico ferma la voce (pausa) o, a voce ferma, ripete; «Ripeti» ridice l'istruzione del passo;
//  - VoiceOver acceso o spento a metà: la guida lo dice, passa alle frasi dell'altra variante e salta i passi che lì non
//    esistono;
//  - un'interruzione (chiamata, app in secondo piano) ferma la voce; al ritorno «Riprendiamo» e l'istruzione;
//  - sul Mac con VoiceOver la guida parla a turni: le frasi aspettano che la persona chieda di ascoltare; a fatto compiuto in
//    un'altra finestra l'avviso lo dice VoiceOver stesso, in coda (nessuna sovrapposizione per costruzione).
//

import Foundation

@MainActor
public final class GuideEngine {

    public enum State: Equatable, Sendable {
        case notStarted, running, finishing, finished
    }

    /// I tempi del motore.
    public struct Timing: Equatable, Sendable {
        /// Silenzio senza il passo fatto prima del promemoria.
        public var reminderAfter: TimeInterval = 25
        /// Silenzio dopo il promemoria prima dell'aiuto più ampio.
        public var helpAfter: TimeInterval = 40
        public init() {}
    }

    public private(set) var state: State = .notStarted
    public private(set) var variant: GuideVariant
    public var timing = Timing()

    /// Il passo in corso.
    public var currentStepId: String? { state == .running && stepIndex < steps.count ? steps[stepIndex].id : nil }
    /// Il testo dell'ultima frase detta o in attesa (quello del riquadro).
    public private(set) var currentCaption: String?
    /// La voce è in pausa (tocco magico).
    public private(set) var isPaused = false
    /// Silenzio chiesto da una finestra della guida (`hold()`/`release()`).
    public private(set) var held = false
    /// Sul Mac con VoiceOver: le frasi aspettano che la persona chieda di ascoltare.
    public var isTurnBased: Bool { variant.platform == .mac && variant.voiceOver }
    /// A turni, la frase in testa aspetta «Ascolta» (il riquadro la mostra già); dentro un turno chiesto, no.
    public var isWaitingForTurn: Bool { isTurnBased && !turnGranted && state == .running }
    /// Le frasi in coda (per le prove).
    public var queuedClipIds: [String] { queue.map(\.clipId) }
    /// La frase che sta suonando (per le prove).
    public var playingClipId: String? { playing?.clipId }
    /// Un errore fatto quando il riposo da quello di prima è passato: la sua spiegazione è di nuovo dovuta. Serve all'ospite, che può averla già
    /// detta al posto di un'altra frase mentre la sua voce è ancora in coda (22 dicembre 2026).
    public var onMistake: ((GuideMistake) -> Void)?
    /// Quante volte la spiegazione `clipId` si è DETTA nel passo. La dà l'ospite che cambia o salta le frasi della coda (`GuideFloor`): solo lui
    /// lo sa. Senza, conta il motore.
    public var timesExplained: ((_ clipId: String) -> Int)?

    private let copione: Copione
    private let steps: [GuideStep]
    private weak var host: GuideHost?
    private let speaker: GuideSpeaker
    private let gate: GuideVoiceOverGate
    private let clock: GuideClock

    private var stepIndex = 0
    private var snapshot = GuideSnapshot()
    private var startedAt = Date()

    // La coda delle frasi.
    private struct Queued: Equatable {
        enum Kind: Equatable { case instruction, confirmation, notice, reminder }
        let clipId: String
        let kind: Kind
    }
    private var queue: [Queued] = []
    private var playing: Queued?
    private var waitingForGate = false
    /// La frase in corso che si sta fermando e non torna in coda (ripeti, cambio di variante, guardia, fine), anche se la voce
    /// ne dà la fine più tardi.
    private var droppedClip: Queued?
    private var turnGranted = false

    // Lo stato del passo.
    private var base = GuideObservation()
    private var previous = GuideObservation()
    private var instruction: [String] = []
    private var reminderClip: String?
    private var milestonesReached: Set<String> = []
    /// L'ultimo errore di ogni specie messo in coda: quando, e quante volte la sua spiegazione si era già detta.
    private var lastMistake: [String: (at: TimeInterval, said: Int)] = [:]
    /// Le spiegazioni dette nel passo, per chi non ha `timesExplained`.
    private var explanationsSaid: [String: Int] = [:]
    /// A turni: il promemoria mostrato nel riquadro, da far sentire al prossimo «Ascolta».
    private var pendingTurnReminder: String?
    /// Cresce a ogni passo: un controllo rimandato (assestamento di un errore) di un passo vecchio non vale più.
    private var stepGeneration = 0
    private var settleTimers: [GuideTimer] = []
    private var replayedThisStep: Set<String> = []
    private var stepDone = false
    private var actionRequested = false
    private var awaitingFinalChoices = false
    private var reminderTimer: GuideTimer?
    private var reminderStage = 0
    private var activeGuard: Guard?
    private var interrupted = false
    /// Appena ripresa la guida dopo una riapertura dell'app: il documento chiuso si riapre senza avviso.
    private var resumingSilently = false

    private enum Guard: Equatable { case otherTab, otherWindow, documentClosed, importBlocked }

    public init(copione: Copione, platform: GuidePlatform, voiceOver: Bool, host: GuideHost,
                speaker: GuideSpeaker, gate: GuideVoiceOverGate, clock: GuideClock? = nil,
                steps: [GuideStep]? = nil) {
        self.copione = copione
        self.variant = GuideVariant(platform: platform, voiceOver: voiceOver)
        self.host = host
        self.speaker = speaker
        self.gate = gate
        self.clock = clock ?? GuideMainClock()
        self.steps = steps ?? GuideFlows.steps(for: platform)
    }

    // MARK: - Avvio, ripresa, uscita

    /// Comincia dal primo passo. `snapshot`: ciò che l'ospite ha fotografato prima di cambiare qualcosa.
    public func start(snapshot: GuideSnapshot) {
        guard state == .notStarted else { return }
        self.snapshot = snapshot
        startedAt = Date()
        state = .running
        stepIndex = firstApplicable(from: 0)
        enterStep()
    }

    /// Riprende dal passo salvato (l'app si era chiusa a metà guida).
    public func resume(_ progress: GuideProgress) {
        guard state == .notStarted else { return }
        snapshot = progress.snapshot
        startedAt = progress.startedAt
        state = .running
        let saved = steps.firstIndex { $0.id == progress.stepId } ?? 0
        stepIndex = firstApplicable(from: saved)
        enqueue([GuideFlows.Clips.reopened], .notice)
        resumingSilently = true
        enterStep()
    }

    /// L'ospite aggiunge alla fotografia qualcosa nato durante la guida (per esempio l'identificatore del documento della
    /// guida, appena importato): la fotografia del motore è l'unica che va alle scelte finali e alla ripresa, quindi
    /// l'aggiunta si salva subito anche nell'avanzamento.
    public func noteSnapshot(_ key: String, _ value: String) {
        guard state == .running || state == .finishing else { return }
        snapshot[key] = value
        guard state == .running, stepIndex < steps.count else { return }
        host?.saveProgress(GuideProgress(stepId: steps[stepIndex].id, snapshot: snapshot, startedAt: startedAt))
    }

    /// Una finestra della guida (la domanda d'uscita, le scelte dell'uscita) chiede silenzio: la frase in corso si ferma e
    /// resta in testa alla coda; nulla parte, nemmeno i promemoria, e nessun passo avanza finché `release()`. Diversa dal
    /// tocco magico, che a voce ferma vuol dire «ripeti» (difetto trovato nel simulatore: con la domanda d'uscita aperta la
    /// guida ridiceva l'istruzione).
    public func hold() {
        guard state == .running, !held else { return }
        held = true
        reminderTimer?.cancel()
        stopPlaying(drop: false)   // con `held` la frase fermata torna in testa alla coda
    }

    /// Fine del silenzio chiesto da `hold()`: la frase fermata riparte per intero; se nessuna frase era in corso, la guida
    /// ridice l'istruzione del passo (chi torna da una finestra ritrova il filo). Poi tutto riprende.
    public func release() {
        guard held else { return }
        held = false
        guard state == .running else { return }
        if queue.isEmpty && playing == nil && !stepDone && !awaitingFinalChoices && activeGuard == nil {
            enqueue(instruction, .instruction)
        }
        // Lo stato può essere cambiato mentre la finestra era aperta: si rivaluta (e la valutazione fa ripartire la coda).
        evaluate()
        pump()
    }

    /// La persona esce dalla guida a metà (dopo la conferma dell'ospite), con le sue scelte.
    public func exit(choices: GuideFinalChoices) {
        guard state == .running else { return }
        stopEverything()
        state = .finishing
        host?.saveProgress(nil)
        host?.applyFinalChoices(choices, snapshot: snapshot)
        enqueue([GuideFlows.Clips.exit], .notice)
        pump()
    }

    /// L'ospite ha mostrato le scelte finali e la persona ha scelto.
    public func finalChoicesMade(_ choices: GuideFinalChoices) {
        guard state == .running, awaitingFinalChoices else { return }
        awaitingFinalChoices = false
        stopEverything()
        state = .finishing
        host?.saveProgress(nil)
        host?.applyFinalChoices(choices, snapshot: snapshot)
        enqueue([GuideFlows.Clips.goodbye], .confirmation)
        pump()
    }

    /// L'ospite ha finito un'azione chiesta dal motore.
    public func hostActionFinished(_ action: GuideHostAction, success: Bool) {
        guard state == .running else { return }
        switch action {
        case .importTourDocument, .openTourDocument:
            if success {
                evaluate()
            } else {
                // Il documento della guida non si prepara: lo si dice e la guida si chiude rimettendo tutto com'era.
                stopEverything()
                state = .finishing
                host?.saveProgress(nil)
                host?.applyFinalChoices(.restoreAll, snapshot: snapshot)
                enqueue([GuideFlows.Clips.importFailed], .notice)
                pump()
            }
        case .showFinalChoices:
            if !success {
                // Le scelte non si sono potute mostrare: nessuna scelta, tutto torna com'era.
                awaitingFinalChoices = true
                finalChoicesMade(.restoreAll)
            }
        }
    }

    // MARK: - Eventi

    public func handle(_ event: GuideEvent) {
        guard state == .running || state == .finishing else { return }
        switch event {
        case .stateChanged:
            evaluate()

        case .voiceOverActivity:
            // VoiceOver parla per un'azione della persona: la guida tace subito; il cancello aspetta il silenzio.
            stopPlaying(drop: false)
            // A turni (Mac con VoiceOver) la persona che agisce altrove chiude il turno: ciò che segue lo dice VoiceOver in
            // coda, non la voce della guida dopo un silenzio breve sopra l'annuncio di VoiceOver; anche un'attesa del cancello
            // già armata si annulla (revisioni del giro).
            if isTurnBased {
                turnGranted = false
                gate.cancel()
                waitingForGate = false
            }
            if state == .running { restartReminderCountdown() }
            // Una frase da ridire riparte subito (il cancello aspetta comunque il silenzio). Se non c'è nulla da dire, i passaggi
            // che ne seguono (un passo fatto che avanza, un'azione dell'ospite) aspettano il giro dopo: un cambio di VoiceOver
            // annunciato insieme a questa attività deve arrivare prima (seconda revisione: altrimenti il passo avanzava con la
            // variante vecchia e i passi dei contenitori si saltavano).
            if queue.isEmpty { pumpSoon() } else { pump() }

        case .voiceOverChanged(let on):
            guard on != variant.voiceOver else { return }
            variant.voiceOver = on
            guard state == .running else { return }
            stopPlaying(drop: true)
            // Le conferme in coda restano (il passo fatto si conferma); istruzioni, promemoria e avvisi si rifanno per la
            // variante nuova.
            dropQueued(kinds: [.instruction, .reminder, .notice])
            turnGranted = false
            let notice = on ? GuideFlows.Clips.voiceOverOn : GuideFlows.Clips.voiceOverOff
            if isTurnBased {
                // Sul Mac, VoiceOver appena acceso: l'avviso lo dice VoiceOver stesso, in coda, col modo di tornare alla guida
                // (terza revisione: nella coda della voce della guida restava muto, in attesa di un «Ascolta» che la persona non
                // sapeva di dover premere).
                if let text = copione.resolve(notice, for: variant)?.displayText {
                    host?.announceForTurn(text + " " + GuideWording.turnHint)
                }
            } else {
                queue.insert(Queued(clipId: notice, kind: .notice), at: 0)
            }
            if !steps[stepIndex].applies(variant) {
                advance()
            } else {
                refreshInstructionForVariant()
                if let g = activeGuard, g != .documentClosed {
                    // Fuori posto: si ridice l'avviso della guardia nella variante nuova, non l'istruzione (terza revisione).
                    enqueue([Self.noticeClip(for: g)], .notice)
                } else if !stepDone && !awaitingFinalChoices && activeGuard == nil {
                    // Un passo già fatto non ridice la sua istruzione, e con le scelte finali aperte il riepilogo non si ridice
                    // sopra la schermata (revisioni del giro).
                    enqueue(instruction, .instruction)
                }
                pump()
            }

        case .interruption(let began):
            if began {
                guard !interrupted else { return }
                interrupted = true
                stopPlaying(drop: false)   // la frase interrotta resta in testa alla coda
                gate.cancel()
                waitingForGate = false
                reminderTimer?.cancel()
            } else {
                guard interrupted else { return }
                interrupted = false
                guard state == .running else { pump(); return }
                // L'istruzione si ridice solo se il passo aspetta davvero la persona: non fuori posto (una guardia attiva,
                // il suo avviso è già stato detto) né sopra le scelte finali (revisione del giro).
                if queue.isEmpty && !stepDone && activeGuard == nil && !awaitingFinalChoices {
                    enqueue(instruction, .instruction)
                }
                // Una volta sola, anche dopo più interruzioni di fila (quinta revisione: si accumulava).
                if !queue.contains(where: { $0.clipId == GuideFlows.Clips.resume }) {
                    queue.insert(Queued(clipId: GuideFlows.Clips.resume, kind: .notice), at: 0)
                }
                pump()
            }

        case .repeatRequested:
            repeatInstruction()

        case .magicTap:
            if state == .finishing {
                // A guida che si chiude il tocco magico non mette in pausa (la fine non arriverebbe mai: revisione del
                // giro): la frase d'uscita o di saluto si ferma e la guida finisce.
                queue.removeAll()
                stopPlaying(drop: true)
                if playing == nil { pump() }
            } else if playing != nil {
                // Pausa: la frase si ferma e resta in testa alla coda.
                isPaused = true
                reminderTimer?.cancel()
                stopPlaying(drop: false)
            } else if isPaused {
                isPaused = false
                pump()
            } else {
                repeatInstruction()
            }

        case .listenRequested:
            turnGranted = true
            isPaused = false
            if state == .running {
                if let current = playing, current.kind != .confirmation {
                    // «Ascolta» mentre la guida parla: la frase riparte da capo, una volta sola, anche se la voce dà la fine
                    // della fermata più tardi.
                    stopPlaying(drop: true)
                    queue.removeAll { $0 == current }
                    queue.insert(current, at: 0)
                } else if queue.isEmpty && playing == nil && !stepDone {
                    if let r = pendingTurnReminder, activeGuard == nil {
                        // Sul Mac con VoiceOver il riquadro mostrava un promemoria: «Ascolta» fa sentire quello (quarta
                        // revisione: si sentiva l'istruzione, e i comandi di VoiceOver, che stanno nei promemoria, mai).
                        enqueue([r], .reminder)
                    } else {
                        enqueue(whatToRepeat(), whatToRepeatKind())
                    }
                    pendingTurnReminder = nil
                }
            }
            pump()
        }
    }

    // MARK: - Passi

    private func firstApplicable(from index: Int) -> Int {
        var i = index
        while i < steps.count && !steps[i].applies(variant) { i += 1 }
        return i
    }

    private func enterStep() {
        guard state == .running else { return }
        guard stepIndex < steps.count else {
            // Nessun passo in più (il percorso finisce sempre con le scelte: qui solo per sicurezza).
            awaitingFinalChoices = true
            finalChoicesMade(.restoreAll)
            return
        }
        let step = steps[stepIndex]
        host?.saveProgress(GuideProgress(stepId: step.id, snapshot: snapshot, startedAt: startedAt))
        let obs = host?.observe() ?? GuideObservation()
        base = obs
        previous = obs
        milestonesReached = []
        lastMistake = [:]
        explanationsSaid = [:]
        pendingTurnReminder = nil
        stepGeneration += 1
        settleTimers.forEach { $0.cancel() }
        settleTimers = []
        replayedThisStep = []
        stepDone = false
        actionRequested = false
        reminderStage = 0
        reminderTimer?.cancel()
        reminderClip = step.reminder
        instruction = step.intro(variant, obs)
        activeGuard = nil
        // Un passo già fatto all'ingresso (per esempio dopo una ripresa: il documento è già aperto) si salta in silenzio.
        if let done = step.done, done(obs, obs) {
            advance()
            return
        }
        enqueue(instruction, .instruction)
        // La valutazione controlla subito le guardie (dopo una ripresa il documento può essere chiuso) e fa partire la voce.
        evaluate()
    }

    private func advance() {
        stepIndex = firstApplicable(from: stepIndex + 1)
        enterStep()
    }

    /// Le frasi dell'istruzione per la variante di adesso (dopo un cambio di VoiceOver): quelle del traguardo raggiunto, se
    /// ce n'è uno, altrimenti quelle d'ingresso.
    private func refreshInstructionForVariant() {
        let step = steps[stepIndex]
        instruction = step.intro(variant, base)
        reminderClip = step.reminder
        for m in step.milestones where milestonesReached.contains(m.id) {
            if m.becomesInstruction { instruction = m.clips }
            if let r = m.reminder { reminderClip = r }
        }
    }

    // MARK: - Valutazione dello stato vero

    private func evaluate() {
        guard state == .running, stepIndex < steps.count, let host else { return }
        let step = steps[stepIndex]
        let obs = host.observe()
        let before = previous
        // La fotografia «di prima» si aggiorna SUBITO: un'azione chiesta all'ospite qui sotto può tornare con una nuova
        // valutazione dentro questa, che deve partire da quella di adesso.
        previous = obs

        // Le guardie: fuori posto non si valuta il passo.
        let wanted = guardFor(step, obs)
        if wanted != activeGuard {
            let was = activeGuard
            activeGuard = wanted
            if let g = wanted {
                reminderTimer?.cancel()
                dropQueued(kinds: [.instruction, .reminder])
                if playing?.kind == .instruction || playing?.kind == .reminder {
                    stopPlaying(drop: true)
                }
                switch g {
                case .otherTab: deliverNotice(GuideFlows.Clips.otherTab)
                case .otherWindow: deliverNotice(GuideFlows.Clips.otherWindow)
                case .importBlocked: deliverNotice(GuideFlows.Clips.importBlocked)
                case .documentClosed:
                    // Dopo una riapertura dell'app il documento è chiuso per forza: si riapre senza dirlo.
                    if !resumingSilently { deliverNotice(GuideFlows.Clips.documentClosed) }
                    resumingSilently = false
                    pump()
                    host.perform(.openTourDocument)
                    return
                }
                pump()
                return
            } else if let g = was {
                // Tutto di nuovo a posto. L'avviso della guardia ancora in coda non vale più (terza revisione: si diceva «si è
                // aperta un'altra schermata» a schermata già chiusa), e si ridice l'istruzione, se il passo non è già fatto.
                // Il documento chiuso fa eccezione: lo riapre la guida stessa, e l'avviso («lo riapro») va detto anche se la
                // riapertura è immediata.
                if g != .documentClosed {
                    queue.removeAll { $0.kind == .notice && $0.clipId == Self.noticeClip(for: g) }
                    if playing?.kind == .notice && playing?.clipId == Self.noticeClip(for: g) { stopPlaying(drop: true) }
                }
                if !stepDone && playing?.kind != .instruction {
                    // Una volta sola: anche se «Ripeti» l'aveva già messa in coda, e non se la si sta già dicendo (quinta
                    // revisione).
                    dropQueued(kinds: [.instruction])
                    enqueue(instruction, .instruction)
                    // A turni, chi è tornato al posto in un'altra finestra sente da VoiceOver come tornare alla guida.
                    if isTurnBased && !turnGranted { host.announceForTurn(GuideWording.turnHint) }
                }
            }
        }
        resumingSilently = false
        if activeGuard != nil { return }

        // I traguardi intermedi e gli errori riconoscibili valgono solo finché il passo non è fatto (terza revisione: a passo
        // fatto, una finestra aperta e richiusa ridiceva la frase della finestra, uno scorrimento la spiegazione dell'errore).
        guard !stepDone else { pump(); return }
        for m in step.milestones where !milestonesReached.contains(m.id) && m.reached(base, obs) {
            milestonesReached.insert(m.id)
            isPaused = false
            dropQueued(kinds: [.reminder])
            enqueue(m.clips, .instruction)
            if m.becomesInstruction { instruction = m.clips }
            if let r = m.reminder { reminderClip = r }
            reminderStage = 0
        }

        // Gli errori riconoscibili (quelli con assestamento si giudicano più tardi, sullo stato di allora).
        for m in step.mistakes where m.happened(before, obs) {
            if m.settle > 0 {
                let generation = stepGeneration
                settleTimers.append(clock.schedule(after: m.settle) { [weak self] in
                    self?.settledMistake(m, before: before, generation: generation)
                })
            } else {
                noteMistake(m)
            }
        }

        // Il passo fatto.
        if !stepDone, let done = step.done, done(base, obs) {
            stepDone = true
            pendingTurnReminder = nil
            isPaused = false
            reminderTimer?.cancel()
            // Via istruzioni, promemoria e avvisi del passo; restano gli avvisi della guida stessa (VoiceOver cambiato, la
            // ripresa: quinta revisione, «Riprendiamo la guida da qui» si perdeva se il passo si chiudeva subito).
            queue.removeAll { $0.kind == .instruction || $0.kind == .reminder
                || ($0.kind == .notice && !Self.durableNotices.contains($0.clipId)) }
            if playing != nil && playing?.kind != .confirmation
                && !(playing?.kind == .notice && Self.durableNotices.contains(playing?.clipId ?? "")) {
                stopPlaying(drop: true)
            }
            if isTurnBased && !turnGranted {
                // Sul Mac con VoiceOver, a fatto compiuto in un'altra finestra: lo dice VoiceOver, in coda.
                let text = step.confirm.compactMap { copione.resolve($0, for: variant)?.displayText }.joined(separator: " ")
                host.announceForTurn([text, GuideWording.turnHint].filter { !$0.isEmpty }.joined(separator: " "))
            } else {
                enqueue(step.confirm, .confirmation)
            }
            if step.confirm.isEmpty || (isTurnBased && !turnGranted) {
                // Nessuna conferma da dire con la voce della guida: si passa subito al passo dopo.
                if queue.isEmpty && playing == nil { advance(); return }
            }
        }
        pump()
    }

    /// Un errore riconosciuto: la spiegazione, al più `maxTimes` volte e non più spesso di `cooldown`.
    ///
    /// Le spiegazioni si contano quando si DICONO, non quando si mettono in coda (28 dicembre 2026). Fra le due cose la voce può sparire: un
    /// altro avviso ne prende il posto, «Ripeti» svuota la coda, o per l'ospite non era un errore (il cursore che si posa da sé sul documento
    /// riaperto, un passo fatto prima che l'istruzione cominciasse). Contandole in coda, la persona ne sentiva una sola invece di due, o
    /// nessuna. E una spiegazione mai detta non fa riposare: il riposo vale da un errore spiegato, o che sta per esserlo.
    private func noteMistake(_ m: GuideMistake) {
        let said = timesExplained?(m.clip) ?? explanationsSaid[m.clip, default: 0]
        let isPending = queue.contains { $0.clipId == m.clip }      // quella che suona è già nel conto, se è la spiegazione che dice
        if let last = lastMistake[m.id], clock.now - last.at < m.cooldown, isPending || said > last.said { return }
        if said < m.maxTimes {
            lastMistake[m.id] = (clock.now, said)
            deliverNotice(m.clip)
        }
        onMistake?(m)
    }

    /// Il conto del motore: la frase `clip`, se è la spiegazione di un errore del passo, comincia adesso (`by` 1), o tornerà da capo (-1).
    private func countExplanation(_ clip: String, by n: Int) {
        guard stepIndex < steps.count, steps[stepIndex].mistakes.contains(where: { $0.clip == clip }) else { return }
        explanationsSaid[clip, default: 0] += n
    }

    /// Un errore con assestamento, passato il suo tempo: vale solo se lo stesso passo è ancora in corso, non è fatto, nessuna
    /// guardia è attiva, e la condizione vale ancora sullo stato di adesso.
    private func settledMistake(_ m: GuideMistake, before: GuideObservation, generation: Int) {
        guard state == .running, generation == stepGeneration, !stepDone, activeGuard == nil, let host else { return }
        guard m.happened(before, host.observe()) else { return }
        noteMistake(m)
        pump()
    }

    /// L'avviso di una guardia.
    private static func noticeClip(for g: Guard) -> String {
        switch g {
        case .otherTab: return GuideFlows.Clips.otherTab
        case .otherWindow: return GuideFlows.Clips.otherWindow
        case .documentClosed: return GuideFlows.Clips.documentClosed
        case .importBlocked: return GuideFlows.Clips.importBlocked
        }
    }

    /// La guardia che vale adesso, o nessuna.
    private func guardFor(_ step: GuideStep, _ obs: GuideObservation) -> Guard? {
        if obs.isGuideModal || obs.screen == .unknown { return activeGuard }   // le finestre della guida non contano
        switch step.phase {
        case .welcome, .closing:
            return nil
        case .importing:
            // L'importazione parte solo dalla Home libera (terza revisione: partiva con la scelta dei file ancora aperta, o con
            // un'altra scheda davanti). Una volta chiesta, la sua schermata d'elaborazione e il lettore che si apre vanno bene.
            guard !actionRequested else { return nil }
            // Il documento della guida già aperto (una ripresa dopo la registrazione): niente da bloccare, il passo è fatto
            // (quinta revisione).
            if obs.tourDocumentOpen { return nil }
            if case .otherTab = obs.screen { return .otherTab }
            // Se l'ospite dice che cosa blocca l'importazione, vale il suo giudizio (quarta revisione: sul Mac ogni finestra
            // principale diversa dalla Home contava come «un'altra finestra», e la guida restava muta al passo «importa»); col suo
            // avviso (quinta revisione: sul Mac l'avviso della finestra è vuoto, e la guida taceva).
            if let can = obs.canStartImport { return can ? nil : .importBlocked }
            switch obs.screen {
            case .modal, .processing: return .otherWindow
            case .reader where !obs.tourDocumentOpen: return .otherWindow
            default: return nil
            }
        case .home:
            // Sul Mac le finestre convivono: un'altra finestra davanti non è «fuori posto» nei passi della Home (lì l'avviso è
            // vuoto, e un passo solo parlato restava fermo in silenzio: quarta revisione).
            if variant.platform == .mac { return nil }
            switch obs.screen {
            case .home: return nil
            case .otherTab: return .otherTab
            case .modal(let kind): return step.allowedModals.contains(kind) ? nil : .otherWindow
            case .reader, .processing: return .otherWindow
            case .unknown: return nil
            }
        case .reader:
            if !obs.tourDocumentOpen {
                if step.expectsReaderToClose { return nil }
                if case .processing = obs.screen { return activeGuard }
                return .documentClosed
            }
            if case .modal(let kind) = obs.screen, !step.allowedModals.contains(kind) { return .otherWindow }
            return nil
        }
    }

    // MARK: - La coda e il cancello

    private func enqueue(_ ids: [String], _ kind: Queued.Kind) {
        for id in ids where copione.resolve(id, for: variant) != nil {
            queue.append(Queued(clipId: id, kind: kind))
        }
    }

    private func dropQueued(kinds: [Queued.Kind]) {
        queue.removeAll { kinds.contains($0.kind) }
    }

    /// Un avviso fuori dal passo: con la voce della guida, o (Mac con VoiceOver fuori turno) detto da VoiceOver in coda.
    private func deliverNotice(_ clipId: String) {
        if isTurnBased && !turnGranted {
            if let text = copione.resolve(clipId, for: variant)?.displayText {
                countExplanation(clipId, by: 1)
                host?.announceForTurn(text)
            }
            return
        }
        // Un avviso nuovo prende il posto degli avvisi in attesa, ma non di quelli che dicono un cambio di stato della guida
        // stessa (VoiceOver acceso o spento, la ripresa): quelli restano (quarta revisione: andavano persi).
        queue.removeAll { $0.kind == .notice && !Self.durableNotices.contains($0.clipId) }
        enqueue([clipId], .notice)
    }

    private func pump() {
        guard state == .running || state == .finishing else { return }
        guard playing == nil, !waitingForGate, !interrupted, !held else { return }
        guard let first = queue.first else {
            queueDrained()
            return
        }
        if isPaused && state == .running { return }   // a guida che si chiude la pausa non trattiene la fine
        if isTurnBased && !turnGranted && state == .running {
            // Il Mac con VoiceOver: la frase aspetta che la persona chieda di ascoltare; il riquadro la mostra già.
            if let r = copione.resolve(first.clipId, for: variant) { show(r.displayText, clipId: r.clipId) }
            return
        }
        if isTurnBased && state == .finishing {
            // Il Mac con VoiceOver, a guida finita (dopo le scelte o l'uscita, quando una domanda si è appena chiusa e VoiceOver
            // dice la finestra che torna): le ultime frasi le dice VoiceOver stesso, in coda, mai la voce della guida sopra.
            let testi = queue.compactMap { copione.resolve($0.clipId, for: variant) }
            queue.removeAll()
            if let ultimo = testi.last { show(ultimo.displayText, clipId: ultimo.clipId) }
            let frase = testi.map(\.displayText).joined(separator: " ")
            if !frase.isEmpty { host?.announceForTurn(frase) }
            queueDrained()
            return
        }
        waitingForGate = true
        gate.whenQuiet { [weak self] in self?.gateOpened() }
    }

    private func gateOpened() {
        waitingForGate = false
        guard state == .running || state == .finishing, playing == nil, !interrupted, !(isPaused && state == .running), !held,
              !queue.isEmpty else {
            pump()
            return
        }
        if isTurnBased && !turnGranted && state == .running {
            // Il turno si è chiuso mentre il cancello aspettava (seconda revisione): la frase resta in coda, il riquadro la
            // mostra, e la voce della guida aspetta di nuovo «Ascolta».
            if let first = queue.first, let r = copione.resolve(first.clipId, for: variant) { show(r.displayText, clipId: r.clipId) }
            return
        }
        let next = queue.removeFirst()
        // La versione `<nome>.prima`, se il copione ne ha una per questa variante e lo scrub non è ancora stato nominato per
        // intero in questa guida: dopo una ripresa, o con VoiceOver acceso a metà, la prima frase che lo nomina dice la forma
        // completa (correzione del maintainer, 14 dicembre 2026). Una frase già sentita in quella forma la ridice uguale («Ripeti»,
        // un promemoria ripetuto: revisione del giro, la frase breve dava meno di quella appena sentita).
        var playId = next.clipId
        let firstMentionId = next.clipId + Copione.firstMentionSuffix
        if !scrubNamed || heardInFirstMentionForm.contains(next.clipId),
           copione.resolve(firstMentionId, for: variant) != nil {
            playId = firstMentionId
        }
        guard let resolved = copione.resolve(playId, for: variant) else { pump(); return }
        playing = next
        countExplanation(next.clipId, by: 1)
        playSerial += 1
        let serial = playSerial
        show(resolved.displayText, clipId: resolved.clipId)
        // Quando la forma completa è stata pronunciata: la frase può essere fermata subito dopo (la persona fa il gesto mentre la
        // guida lo spiega e il passo si chiude): conta come detta se la voce è arrivata oltre il nome (revisioni del giro: senza
        // questo, chi faceva subito lo scrub sentiva di nuovo la forma completa nelle due frasi dopo). Solo allora la frase conta
        // anche come «sentita nella versione .prima» (ripetuta, si ridice uguale).
        let namedAfter = Self.secondsUntilScrubIsNamed(in: resolved)
        let started = clock.now
        speaker.play(resolved) { [weak self] completed in
            guard let self else { return }
            if let at = namedAfter, completed || self.clock.now - started >= at {
                self.scrubNamed = true
                if playId == firstMentionId { self.heardInFirstMentionForm.insert(next.clipId) }
            }
            self.playFinished(next, serial: serial, completed: completed)
        }
    }

    /// La forma completa dello scrub, come la dice il copione nella prima spiegazione e nelle frasi `.prima`.
    public nonisolated static let scrubFullForm = "strofinamento a due dita, detto anche scrub"
    /// Senza il file audio (una frase assente dal manifesto): una voce più lenta della più lenta misurata nell'audio della guida (giro
    /// del 14 dicembre 2026: da 12,8 a 16,6 caratteri al secondo, da 13,4 nelle frasi con la forma completa).
    static let slowestCharactersPerSecond = 12.0
    /// Il margine dopo il punto stimato del nome, con la durata vera del file (settima revisione: con 0,4 secondi la stima resta
    /// dopo il nome vero in tutte le frasi misurate, con una finestra fra 0,2 e 1 secondo).
    static let nameMarginSeconds = 0.4
    /// Il margine dopo il momento misurato (la fine della parola): l'avvio della riproduzione.
    static let measuredNameMarginSeconds = 0.15
    /// Le durate dei file audio, dal manifesto delle risorse.
    private static let audioDurationsMs: [String: Int] = (GuideAudioLibrary.manifest()?.voci ?? [:]).mapValues(\.durataMs)
    /// I momenti misurati della fine di «scrub» (`Audio/momenti_scrub.json`).
    private static let measuredScrubMs: [String: Int] = (GuideAudioLibrary.scrubMoments()?.voci ?? [:]).mapValues(\.fineScrubMs)
    /// Dopo quanti secondi dall'inizio della frase la forma completa è stata pronunciata; `nil` se la frase non la contiene. Il momento
    /// misurato sull'audio, se c'è (giro del 19 dicembre 2026); altrimenti, con il file audio, la posizione del nome nel testo in
    /// proporzione alla durata del file, più un margine; senza: alla voce più lenta. Lo usano il motore e l'ospite di iPhone e iPad.
    public static func secondsUntilScrubIsNamed(in clip: ResolvedClip) -> TimeInterval? {
        let text = clip.displayText
        guard let r = text.range(of: scrubFullForm, options: .caseInsensitive), !text.isEmpty else { return nil }
        if let ms = measuredScrubMs[clip.audioFileName], ms > 0 { return Double(ms) / 1000 + measuredNameMarginSeconds }
        let upToName = Double(text.distance(from: text.startIndex, to: r.upperBound))
        if let ms = audioDurationsMs[clip.audioFileName], ms > 0 {
            return upToName / Double(text.count) * Double(ms) / 1000 + nameMarginSeconds
        }
        return upToName / slowestCharactersPerSecond
    }
    /// Lo scrub è stato nominato per intero («lo strofinamento a due dita, detto anche scrub») in questa guida. Una guida ripresa
    /// ricomincia da capo (è un motore nuovo).
    private var scrubNamed = false
    /// Le frasi già dette nella loro versione `.prima`: ripetute, si ridicono uguali.
    private var heardInFirstMentionForm: Set<String> = []

    /// Il numero della riproduzione in corso: la fine di una riproduzione vecchia (arrivata tardi) non tocca quella nuova, anche
    /// se è la stessa frase.
    private var playSerial = 0

    private func playFinished(_ clip: Queued, serial: Int, completed: Bool) {
        guard serial == playSerial, playing == clip else { return }
        playing = nil
        let dropped = droppedClip == clip
        droppedClip = nil
        if !completed && !dropped {
            if isPaused || interrupted || held {
                // Pausa o interruzione: la frase resta in testa, si ridice per intero alla ripresa.
                queue.insert(clip, at: 0)
                countExplanation(clip.clipId, by: -1)
            } else if clip.kind == .instruction && !stepDone && !replayedThisStep.contains(clip.clipId) {
                // Un'istruzione interrotta da VoiceOver si ridice una volta, quando il cancello si riapre.
                replayedThisStep.insert(clip.clipId)
                queue.insert(clip, at: 0)
            }
        }
        // Dentro `stopPlaying` la coda non riparte: la fa ripartire il gestore che ha fermato, quando ha finito.
        if !insideStop { pump() }
    }

    private func queueDrained() {
        switch state {
        case .finishing:
            state = .finished
            reminderTimer?.cancel()
            host?.tourDidEnd()
        case .running:
            guard stepIndex < steps.count else { return }
            let step = steps[stepIndex]
            if activeGuard != nil { turnGranted = false; return }
            if stepDone { advance(); return }
            if let action = step.action, !actionRequested {
                actionRequested = true
                if action == .showFinalChoices { awaitingFinalChoices = true }
                // A turni (Mac con VoiceOver) un'azione dell'ospite chiude il turno: ciò che ne segue (il documento aperto in
                // una finestra nuova, una domanda) lo dice VoiceOver, e la conferma arriva in coda al suo annuncio, non con la
                // voce della guida sopra la finestra che si apre.
                if isTurnBased && turnGranted {
                    turnGranted = false
                    host?.turnEnded()
                }
                host?.perform(action)
                return
            }
            if step.done == nil && step.action == nil { advance(); return }
            // In attesa dell'azione della persona. A turni: il turno d'ascolto è finito, l'ospite riporta la finestra di lavoro.
            if isTurnBased && turnGranted { host?.turnEnded() }
            turnGranted = false
            restartReminderCountdown()
        default:
            break
        }
    }

    // MARK: - Promemoria

    private func restartReminderCountdown() {
        reminderTimer?.cancel()
        guard state == .running, stepIndex < steps.count, !stepDone, activeGuard == nil, !isPaused, !held,
              steps[stepIndex].done != nil, reminderStage < 2 else { return }
        let delay = reminderStage == 0 ? timing.reminderAfter : timing.helpAfter
        reminderTimer = clock.schedule(after: delay) { [weak self] in self?.reminderFired() }
    }

    private func reminderFired() {
        guard state == .running, !stepDone, activeGuard == nil, !isPaused, !held, stepIndex < steps.count else { return }
        guard playing == nil, queue.isEmpty, !waitingForGate else { restartReminderCountdown(); return }
        let step = steps[stepIndex]
        let clip = reminderStage == 0 ? reminderClip : (step.help ?? reminderClip)
        reminderStage += 1
        guard let clip else { return }
        if isTurnBased {
            // A turni non si parla da soli: il riquadro mostra il promemoria, la persona lo ascolta con «Ascolta».
            if let r = copione.resolve(clip, for: variant) {
                show(r.displayText, clipId: r.clipId)
                pendingTurnReminder = clip
            }
            restartReminderCountdown()
            return
        }
        enqueue([clip], .reminder)
        pump()
    }

    // MARK: - Ripeti

    private func repeatInstruction() {
        guard state == .running else { return }
        isPaused = false
        // La persona chiede di ripetere: un'interruzione dell'audio di cui non è arrivata la fine non tiene più muta la guida.
        interrupted = false
        reminderTimer?.cancel()
        stopPlaying(drop: true)
        dropQueued(kinds: [.instruction, .reminder, .notice])
        if isTurnBased { turnGranted = true }
        if stepDone {
            if queue.isEmpty { enqueue(steps[stepIndex].confirm, .confirmation) }
        } else {
            enqueue(whatToRepeat(), whatToRepeatKind())
        }
        pump()
    }

    /// Che cosa ridire a richiesta (Ripeti, tocco magico, Ascolta) a passo non fatto: fuori posto l'avviso della guardia, se in
    /// questa variante ne ha uno (quarta revisione: si diceva l'istruzione con la finestra ancora aperta); altrimenti
    /// l'istruzione del passo.
    private func whatToRepeat() -> [String] {
        if let g = activeGuard, copione.resolve(Self.noticeClip(for: g), for: variant) != nil { return [Self.noticeClip(for: g)] }
        return instruction
    }

    private func whatToRepeatKind() -> Queued.Kind {
        if let g = activeGuard, copione.resolve(Self.noticeClip(for: g), for: variant) != nil { return .notice }
        return .instruction
    }

    private func stopEverything() {
        reminderTimer?.cancel()
        pumpSoonTimer?.cancel()
        settleTimers.forEach { $0.cancel() }
        settleTimers = []
        gate.cancel()
        waitingForGate = false
        queue.removeAll()
        isPaused = false
        held = false
        // Un'interruzione dell'audio di cui non è arrivata la fine non trattiene la chiusura (terza revisione: la guida restava
        // «in chiusura» finché l'app non andava in secondo piano e tornava).
        interrupted = false
        stopPlaying(drop: true)
        // La frase fermata non conta più, anche se la voce ne darà la fine più tardi (la sua fine non trova `playing`).
        playing = nil
        droppedClip = nil
    }

    /// Ferma la frase in corso. `drop`: la frase non torna in coda, qualunque cosa succeda e QUANDO la voce ne dia la fine
    /// (subito o dopo la dissolvenza: la revisione del giro ha trovato istruzioni dette due o tre volte quando la fine arrivava
    /// dopo); altrimenti decide la fine (pausa, interruzione, silenzio chiesto, istruzione interrotta da VoiceOver).
    private func stopPlaying(drop: Bool) {
        guard let p = playing else { return }
        if drop { droppedClip = p }
        insideStop = true
        speaker.stop()
        insideStop = false
    }

    /// Vero mentre la voce si ferma dentro `stopPlaying`: una fine data subito, lì dentro, non fa ripartire la coda dal di dentro
    /// del gestore che ha fermato (seconda revisione: la coda ripartita a metà gestore faceva avanzare un passo prima della sua
    /// conferma, saltare un passo a «Ripeti», partire l'importazione durante il suo annuncio). Ci pensa il gestore, alla fine.
    private var insideStop = false

    /// La coda riparte al giro dopo (vedi `.voiceOverActivity`).
    private func pumpSoon() {
        pumpSoonTimer?.cancel()
        pumpSoonTimer = clock.schedule(after: 0.01) { [weak self] in self?.pump() }
    }
    private var pumpSoonTimer: GuideTimer?

    private func show(_ text: String, clipId: String) {
        currentCaption = text
        // Il promemoria in attesa di «Ascolta» vale solo finché il riquadro lo mostra (quinta revisione: dopo un traguardo
        // «Ascolta» faceva sentire un promemoria vecchio).
        if clipId != pendingTurnReminder { pendingTurnReminder = nil }
        host?.showCaption(text, clipId: clipId)
    }

    /// Gli avvisi che dicono un cambio di stato della guida stessa: non li toglie né un avviso nuovo né un passo fatto.
    private static let durableNotices: Set<String> = [GuideFlows.Clips.voiceOverOn, GuideFlows.Clips.voiceOverOff,
                                                     GuideFlows.Clips.resume, GuideFlows.Clips.reopened]
}

/// Le parole fisse della guida fuori dal copione: pulsanti, schermate, avvisi di VoiceOver. Le stesse su iPhone, iPad e Mac.
public enum GuideWording {
    /// Sul Mac con VoiceOver, in coda all'avviso a fatto compiuto.
    public static let turnHint = "Per continuare, torna alla guida con Comando Opzione G."

    // Il riquadro.
    public static let repeatButton = "Ripeti"
    public static let repeatHint = "Ripete l'ultima istruzione della guida"
    public static let listenButton = "Ascolta"
    public static let listenHint = "La guida dice la frase in attesa, o ripete l'ultima istruzione"
    public static let exitButton = "Esci dalla guida"
    public static let exitHint = "Chiude la guida e chiede che cosa tenere"
    public static let captionPrefix = "Guida:"
    public static let captionEmpty = "Guida"
    public static let paused = "La guida è in pausa: un doppio tocco con due dita la fa riprendere."

    // La proposta.
    public static let proposalTitle = "Una guida con la voce"
    public static let proposalTitleExisting = "Novità: una guida con la voce"
    public static let proposalText = "ScaboPDF ha una guida parlata: in pochi minuti ti mostra com'è fatta l'app e ti fa provare "
        + "le cose più importanti, su un documento scritto apposta. Puoi uscire quando vuoi, e riaprirla dalle Impostazioni."
    public static let proposalStart = "Inizia la guida"
    public static let proposalLater = "Non ora"
    public static let proposalLaterNote = "La guida resta nelle Impostazioni, alla voce «Guida di ScaboPDF»."

    // La ripresa dopo una chiusura dell'app.
    public static let resumeTitle = "La guida era a metà"
    public static let resumeText = "L'ultima volta l'app si è chiusa con la guida a metà. Puoi riprenderla da dove eri, oppure "
        + "chiuderla: in quel caso scegli che cosa tenere e il resto torna com'era."
    public static let resumeContinue = "Riprendi la guida"
    public static let resumeClose = "Chiudi la guida"

    // L'uscita a metà.
    public static let exitTitle = "Uscire dalla guida?"
    public static let exitText = "La guida si chiude adesso. Prima scegli che cosa tenere; il resto torna com'era."
    public static let exitContinue = "Continua la guida"
    public static let exitConfirm = "Esci dalla guida"

    // Le scelte finali.
    public static let choicesTitle = "Prima di chiudere la guida"
    public static let choicesText = "Scegli che cosa tenere. Quello che non tieni torna com'era prima della guida."
    public static let keepDocument = "Tieni il documento della guida nella libreria"
    public static let keepDocumentAlreadyThere = "Il documento della guida c'era già nella tua libreria: resta com'era, e la "
        + "copia aperta dalla guida si toglie."
    public static let keepTextSize = "Tieni la nuova dimensione del testo"
    public static let choicesDone = "Chiudi la guida"

    // Le Impostazioni.
    public static let settingsSection = "Guida di ScaboPDF"
    public static let settingsOpen = "Apri la guida di ScaboPDF"
    public static let settingsHint = "Una visita guidata con la voce, su un documento di prova"
    public static let settingsFooter = "La guida mostra com'è fatta l'app e fa provare le cose più importanti su un documento "
        + "scritto apposta. Si chiude quando vuoi, e alla fine rimette tutto com'era, salvo quello che scegli di tenere."
    public static let settingsRunning = "La guida è già in corso"

    // Il Mac.
    public static let macWindowTitle = "Guida di ScaboPDF"
    public static let macMenuOpen = "Guida di ScaboPDF…"
    public static let macMenuBack = "Torna alla guida"
    public static let macMenuRepeat = "Ascolta la guida"

    /// Il nome del documento della guida nella libreria.
    public static let documentTitle = "Documento della guida"
}
