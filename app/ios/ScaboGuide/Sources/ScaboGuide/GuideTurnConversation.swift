//
//  GuideTurnConversation.swift
//  ScaboGuide — la guida A TURNI collegata alla regola comune (`GuideFloor`): l'ospite del Mac (giro «la guida, chiusura e test esterno»,
//  19 dicembre 2026). Sta nel pacchetto, e non nell'app del Mac, perché non usa niente di AppKit e così si prova col motore vero e le sue
//  prove (`GuideTurnConversationTests`), anche con VoiceOver, che nelle prove dell'app del Mac è spento.
//
//  Il motore comune (`GuideEngine`) dà la frase di un traguardo anche a traguardo passato («Questa è una nota» su un paragrafo), e ridice
//  un'istruzione anche a chi ha già fatto ciò che chiede. Su iPhone e iPad lo corregge la regola (`GuideConversation`, nell'app); qui la
//  stessa regola, adattata ai turni:
//
//  - con VoiceOver la guida parla solo dopo «Ascolta», nella sua finestra: la frase si decide quando viene il turno, con lo stato vero
//    della lettura dietro (la finestra del documento resta la principale, e la lettura è ferma dove la persona l'ha lasciata). «Ascolta» è
//    una richiesta: la frase di un traguardo che aspetta in coda diventa l'istruzione, e se il traguardo non vale più si dice l'istruzione
//    del passo. E vale per tutto il turno, non solo per la sua prima frase (deciso il 20 dicembre 2026): con la lettura
//    ferma sulla nota da un'altra finestra «Questa è una nota» si sente anche dietro «Riprendiamo»;
//  - il riquadro mostra ciò che si sentirà premendo «Ascolta» (`caption(for:)`): VoiceOver legge quello, prima;
//  - senza VoiceOver la guida parla da sé, come su iPhone e iPad;
//  - le forme per il posto (`.fra_i_comandi`, `.altrove`) e la precedenza sulla coda di VoiceOver sono di iPhone e iPad: qui non servono
//    (a turni VoiceOver e la guida non si sovrappongono per costruzione). Nemmeno la risposta «dovuta» a chi ha chiesto e non ha sentito
//    niente: a turni «Ascolta» rende dovuta l'istruzione, e il turno non resta vuoto; ridarlo dopo, a turno chiuso, parlerebbe sopra
//    VoiceOver che dice la finestra tornata davanti.
//
//  Il percorso del Mac non ha errori da spiegare; se ne avrà, la regola li mette davanti all'istruzione come su iPhone e iPad.
//

import Foundation

@MainActor
public final class GuideTurnConversation {

    private var floor: GuideFloor
    private let copione: Copione
    private weak var engine: GuideEngine?
    private weak var host: GuideHost?
    /// La frase che la guida sta dicendo davvero.
    private var speaking: String?

    public init(engine: GuideEngine, copione: Copione, speaker: GuideSpeakerTap, host: GuideHost) {
        floor = GuideFloor(platform: host.platform)
        floor.isWithVoiceOver = host.isVoiceOverRunning
        self.copione = copione
        self.engine = engine
        self.host = host
        engine.onMistake = { [weak self] in self?.floor.mistakeHappened($0) }
        speaker.turn = { [weak self] clip in
            guard let self else { return .say(clip) }
            let id = Self.queueId(of: clip.clipId), said = self.said(for: clip.clipId)
            if said == nil, self.floor.isAnUnexplainedMistake(id) { self.engine?.mistakeNotExplained(id, timesSaid: self.floor.timesSaid[id] ?? 0) }
            self.floor.tookItsTurn(id, saying: said.map { Self.queueId(of: $0.clipId) })
            // La frase di un traguardo passato il motore la dia per detta, se no la rimette in coda.
            return said.map { .say($0) } ?? .skip(countsAsSaid: self.floor.isOfAMilestone(id))
        }
        speaker.onStart = { [weak self] clip in
            guard let self else { return }
            let id = Self.queueId(of: clip.clipId)
            self.speaking = id
            self.floor.guideSpoke(id)
        }
        speaker.onEnd = { [weak self] clip, isComplete in
            guard let self else { return }
            let id = Self.queueId(of: clip.clipId)
            if isComplete { self.floor.wasHeard(id) } else { self.floor.wasStopped(id) }
            self.speaking = nil
        }
    }

    /// Che cosa si dice al posto della frase `clipId` che il motore propone, quando viene il suo turno; `nil`, niente. Se la frase non cambia,
    /// vale nella forma scelta dal motore.
    public func said(for clipId: String) -> ResolvedClip? { said(for: clipId, by: floor) }

    /// Che cosa scrivere nel riquadro per la frase `clipId` che il motore vi mostra. A turni, mentre la frase aspetta «Ascolta», il riquadro
    /// dice ciò che si sentirà premendolo: la regola come se la persona l'avesse appena premuto (su una copia: la regola vera non cambia), con
    /// la coda come sarà quando la frase parte, senza di lei; e se la regola la salta, la prima frase dopo che non salta, come nel turno (terza
    /// revisione del giro del 19 dicembre 2026, m-D: il riquadro restava col testo di prima, e nascosto). Dentro un turno chiesto, e senza
    /// turni, ciò che la voce sta per dire.
    public func caption(for clipId: String) -> ResolvedClip? {
        guard let engine, engine.isWaitingForTurn else { return said(for: clipId) }
        var asked = floor
        asked.personAsked()
        asked.instructionIsDue(queue: engine.queuedClipIds)
        var rest = engine.queuedClipIds
        if let first = rest.first, Self.queueId(of: first) == Self.queueId(of: clipId) { rest.removeFirst() }
        var next: String? = clipId
        while let clip = next {
            if let said = said(for: clip, by: asked, before: rest) { return said }
            asked.tookItsTurn(Self.queueId(of: clip))
            next = rest.isEmpty ? nil : rest.removeFirst()
        }
        return nil
    }

    private func said(for clipId: String, by floor: GuideFloor, before queue: [String]? = nil) -> ResolvedClip? {
        guard let engine else { return nil }
        let id = Self.queueId(of: clipId)
        guard let said = floor.sentence(for: id, before: queue ?? engine.queuedClipIds, now: now) else { return nil }
        return copione.resolve(said == id ? clipId : said, for: engine.variant)
    }

    // MARK: - Ciò che succede nell'app

    /// «Ascolta»: con VoiceOver il turno della guida, senza VoiceOver ridice l'istruzione. È una richiesta della persona. `activity`: la
    /// pressione del pulsante, che VoiceOver dice (il cancello aspetta, e la frase che la guida stava dicendo si ferma).
    public func listen(activity: () -> Void) {
        guard let engine else { return }
        if engine.variant.voiceOver {
            gesture(cursorInText: false, stopsTheGuide: true)
            activity()
            floor.personAsked()
            engine.handle(.listenRequested)
        } else {
            floor.personAsked()
            engine.handle(.repeatRequested)
        }
        instructionIsDue()
    }

    /// Un gesto della persona. `cursorInText`: il cursore della lettura si è spostato su un altro elemento. `stopsTheGuide`: VoiceOver lo dice
    /// e il cancello ferma la frase della guida (succede solo con VoiceOver; si chiama prima del cancello, perché la frase è ancora quella).
    public func gesture(cursorInText: Bool, stopsTheGuide: Bool) {
        let stops = stopsTheGuide && engine?.variant.voiceOver == true
        floor.voiceOverSpoke(stopping: stops ? speaking : nil, cursorMoved: cursorInText, inTheText: cursorInText)
    }

    /// La domanda d'uscita si è chiusa con «Continua la guida»: la frase fermata riparte per intero.
    public func release() {
        floor.personAsked(closingWindow: true)
        engine?.release()
        instructionIsDue()
    }

    /// La guida si chiude, perché la persona esce: l'ultima frase.
    public func exit(choices: GuideFinalChoices) {
        floor.personAsked(closingWindow: true)
        engine?.exit(choices: choices)
    }

    public func finalChoicesMade(_ choices: GuideFinalChoices) {
        floor.personAsked(closingWindow: true)
        engine?.finalChoicesMade(choices)
    }

    /// Un'azione chiesta dal motore è finita. Se non è riuscita la guida si chiude, e lo dice.
    public func hostActionFinished(_ action: GuideHostAction, success: Bool) {
        if !success { floor.personAsked(closingWindow: true) }
        engine?.hostActionFinished(action, success: success)
    }

    /// L'app in secondo piano e di ritorno: la guida tace, poi riprende il filo.
    public func interruption(began: Bool) {
        engine?.handle(.interruption(began: began))
        if !began { instructionIsDue() }
    }

    /// VoiceOver acceso o spento a metà: la guida lo dice, e ridice l'istruzione per la variante nuova.
    public func voiceOverChanged(_ isOn: Bool) {
        floor.isWithVoiceOver = isOn
        engine?.handle(.voiceOverChanged(isOn))
        instructionIsDue()
    }

    /// Il motore ha appena messo in coda che cosa ridire.
    private func instructionIsDue() { floor.instructionIsDue(queue: engine?.queuedClipIds ?? []) }

    private func now() -> GuideObservation { host?.observe() ?? GuideObservation() }

    /// Il nome della frase nella coda del motore: la versione `.prima` ci sta col nome senza suffisso.
    private static func queueId(of clipId: String) -> String {
        clipId.hasSuffix(Copione.firstMentionSuffix) ? String(clipId.dropLast(Copione.firstMentionSuffix.count)) : clipId
    }
}
