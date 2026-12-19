//
//  GuideTurnCaptionTests.swift
//  ScaboGuideTests — il riquadro della guida a turni del Mac come lo tiene l'ospite vero (`GuidaMac.showCaption`), confrontato con ciò che
//  la voce dice davvero (giro «la guida, chiusura e test esterno», 19 dicembre 2026; scene della quarta revisione indipendente). A guida in
//  corso l'ospite chiede `caption(for:)` alla guida a turni, e se la risposta è `nil` lascia il testo di prima; a guida in chiusura scrive
//  la frase com'è. Le scene prendono i guasti che le prove di `GuideTurnConversationTests` lasciavano vivi: il riquadro «come se si
//  chiedesse» anche dentro il turno (nel collegamento o nel motore), la copia del riquadro senza la richiesta, il turno non annotato nella
//  regola.
//

import XCTest
@testable import ScaboGuide

/// L'ospite finto col riquadro tenuto come lo tiene il Mac.
final class MacCaptionHost: GuideHost {
    var platform: GuidePlatform = .mac
    var isVoiceOverRunning: Bool
    var obs = GuideObservation()
    var performed: [GuideHostAction] = []
    weak var engine: GuideEngine?
    weak var conversation: GuideTurnConversation?
    /// Il riquadro: la frase che mostra adesso, e la sua storia.
    var caption: String?
    var history: [String] = []

    init(voiceOver: Bool) {
        isVoiceOverRunning = voiceOver
        obs.screen = .home
    }

    func observe() -> GuideObservation { obs }

    func perform(_ action: GuideHostAction) {
        performed.append(action)
        switch action {
        case .importTourDocument, .openTourDocument:
            obs.screen = .reader
            obs.tourDocumentOpen = true
            obs.readerContainer = .text
            obs.readerFocusIndex = 0
            engine?.hostActionFinished(action, success: true)
        case .showFinalChoices:
            break
        }
    }

    func showCaption(_ text: String, clipId: String) {
        var id = clipId
        if engine?.state == .running, let conversation {
            guard let said = conversation.caption(for: clipId) else {
                history.append("(resta \(caption ?? "-"))")
                return
            }
            id = said.clipId
        }
        caption = id
        history.append(id)
    }

    func announceForTurn(_ text: String) {}
    func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot) {}
    func tourDidEnd() {}
    func saveProgress(_ progress: GuideProgress?) {}
}

@MainActor
final class GuideTurnCaptionTests: XCTestCase {

    private var host: MacCaptionHost!
    private var speaker: FakeSpeaker!
    private var gate: FakeGate!
    private var clock: FakeClock!
    private var engine: GuideEngine!
    private var conversation: GuideTurnConversation!

    private func make() throws {
        host = MacCaptionHost(voiceOver: true)
        speaker = FakeSpeaker()
        gate = FakeGate()
        clock = FakeClock()
        let tap = GuideSpeakerTap(inner: speaker)
        let copione = try Copione.bundled()
        engine = GuideEngine(copione: copione, platform: .mac, voiceOver: true, host: host, speaker: tap, gate: gate, clock: clock)
        host.engine = engine
        conversation = GuideTurnConversation(engine: engine, copione: copione, speaker: tap, host: host)
        host.conversation = conversation
    }

    private func change(_ edit: (inout GuideObservation) -> Void) {
        edit(&host.obs)
        engine.handle(.stateChanged)
    }

    /// Il cursore della lettura su un altro elemento, con VoiceOver: lo dice, e ferma la frase della guida (il turno si chiude).
    private func move(onNote: Bool? = nil, heading: Bool? = nil) {
        change {
            if let onNote { $0.readerFocusIsNote = onNote }
            if let heading { $0.readerFocusIsHeading = heading }
            $0.readerFocusMoves += 1
        }
        conversation.gesture(cursorInText: true, stopsTheGuide: true)
        engine.handle(.voiceOverActivity)
    }

    private func drain() {
        var n = 0
        while speaker.isPlaying && n < 50 {
            speaker.finishCurrent()
            n += 1
        }
    }

    /// «Ascolta»: il cancello del Mac apre dopo, mai nello stesso momento; le frasi dopo, nello stesso turno, passano subito.
    private func listen() {
        gate.automatic = false
        conversation.listen(activity: {})
        gate.automatic = true
        gate.open()
    }

    /// Fino al passo delle note, sul Mac con VoiceOver; l'istruzione delle note sentita per intero.
    private func goToTheNoteStep() throws {
        try make()
        engine.start(snapshot: GuideSnapshot())
        listen()
        drain()
        listen()
        drain()
        change { $0.readerFocusMoves += 2 }
        listen()
        drain()
        change {
            $0.readerFocusIsHeading = true
            $0.readerFocusMoves += 1
        }
        XCTAssertEqual(engine.currentStepId, "lettore.nota")
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione")
        drain()
    }

    /// Dentro il turno il riquadro è la voce. La persona arriva sulla nota: «Questa è una nota» aspetta «Ascolta». Passa alla finestra della
    /// libreria (la lettura resta ferma sulla nota), esce dall'app e ci torna: davanti c'è «Riprendiamo». Preme «Ascolta»: sente
    /// «Riprendiamo»; la frase della nota, seconda del turno, la regola la salta (la lettura è ferma lì da un'altra finestra, e la richiesta è
    /// già andata alla prima frase). Il riquadro resta su ciò che si è sentito.
    func testTheCaptionInsideTheTurn_isWhatTheVoiceSays_whenTheSecondSentenceIsSkipped() throws {
        try goToTheNoteStep()
        move(onNote: true)
        XCTAssertEqual(engine.queuedClipIds, ["lettore.nota.trovata"])
        change { $0.screen = .home }
        XCTAssertEqual(host.caption, "lettore.nota.trovata", "storia: \(host.history)")
        conversation.interruption(began: true)
        conversation.interruption(began: false)
        XCTAssertEqual(engine.queuedClipIds, [GuideFlows.Clips.resume, "lettore.nota.trovata"])
        listen()
        XCTAssertEqual(speaker.currentId, GuideFlows.Clips.resume, "giocate: \(speaker.played)")
        XCTAssertEqual(host.caption, GuideFlows.Clips.resume)
        speaker.finishCurrent()
        XCTAssertNil(speaker.currentId, "giocate: \(speaker.played)")
        XCTAssertFalse(speaker.played.contains("lettore.nota.trovata"), "giocate: \(speaker.played)")
        XCTAssertEqual(host.caption, speaker.played.last, "il riquadro mostra una frase che la voce non dice; storia: \(host.history)")
    }

    /// Mentre si aspetta «Ascolta», dopo un'istruzione tornata. L'istruzione delle note, fermata da VoiceOver, torna come seconda frase di un
    /// turno (dopo «Riprendiamo»): per la regola è un'istruzione «tornata». Poi la persona arriva sulla nota e la supera: il riquadro dice
    /// l'istruzione, che è ciò che «Ascolta» farà sentire, e non resta su «Questa è una nota».
    func testTheCaptionWhileWaiting_afterAnInstructionThatReturned_isWhatListenSays() throws {
        try goToTheNoteStep()
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione")
        move(onNote: false)                                 // VoiceOver la ferma: torna in coda
        conversation.interruption(began: true)
        conversation.interruption(began: false)             // «Riprendiamo» davanti
        XCTAssertEqual(engine.queuedClipIds, [GuideFlows.Clips.resume, "lettore.nota.istruzione"])
        listen()
        XCTAssertEqual(speaker.currentId, GuideFlows.Clips.resume)
        speaker.finishCurrent()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione", "giocate: \(speaker.played)")
        drain()
        move(onNote: true)
        XCTAssertEqual(host.caption, "lettore.nota.trovata", "storia: \(host.history)")
        move(onNote: false)
        let shown = host.caption
        listen()
        XCTAssertEqual(speaker.currentId, shown, "giocate: \(speaker.played); storia: \(host.history)")
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione")
    }

    /// Il promemoria mostrato mentre si aspetta «Ascolta» (non è in coda): il traguardo raggiunto e lasciato, il promemoria del traguardo
    /// diventa per la regola quello del passo; il riquadro dice quello, e «Ascolta» fa sentire quello.
    func testTheReminderShownWhileWaiting_isWhatListenSays() throws {
        try goToTheNoteStep()
        move(onNote: true)
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.trovata", "giocate: \(speaker.played)")
        drain()
        move(onNote: false)
        XCTAssertTrue(engine.queuedClipIds.isEmpty, "coda: \(engine.queuedClipIds)")
        clock.advance(26)
        XCTAssertTrue(engine.isWaitingForTurn)
        let shown = host.caption
        XCTAssertNotNil(shown, "storia: \(host.history)")
        listen()
        XCTAssertEqual(speaker.currentId, shown, "giocate: \(speaker.played); storia: \(host.history)")
    }

    /// Prima di ogni «Ascolta», su tutto il percorso del Mac con VoiceOver: mentre si aspetta il turno, il riquadro dice ciò che «Ascolta»
    /// farà sentire.
    func testBeforeEveryListen_theCaptionIsWhatWillBeHeard() throws {
        try make()
        engine.start(snapshot: GuideSnapshot())
        var checks = 0
        func withoutFirstMention(_ id: String?) -> String? {
            id.map { $0.hasSuffix(Copione.firstMentionSuffix) ? String($0.dropLast(Copione.firstMentionSuffix.count)) : $0 }
        }
        func listenAndCheck(_ place: String) {
            if engine.isWaitingForTurn, !engine.queuedClipIds.isEmpty {
                let shown = host.caption
                listen()
                XCTAssertEqual(withoutFirstMention(speaker.currentId), withoutFirstMention(shown),
                               "\(place): giocate \(speaker.played); storia \(host.history)")
                checks += 1
            } else {
                listen()
            }
        }
        listenAndCheck("benvenuto")
        drain()
        XCTAssertEqual(engine.currentStepId, "lettore.scorri")
        listenAndCheck("scorri")
        drain()
        change { $0.readerFocusMoves += 2 }
        XCTAssertEqual(engine.currentStepId, "lettore.titoli")
        listenAndCheck("titoli")
        drain()
        change {
            $0.readerFocusIsHeading = true
            $0.readerFocusMoves += 1
        }
        XCTAssertEqual(engine.currentStepId, "lettore.nota")
        listenAndCheck("nota")
        move(onNote: false)                         // l'istruzione fermata da VoiceOver, e tornata in coda
        listenAndCheck("nota, istruzione fermata")
        drain()
        move(onNote: true)
        move(onNote: false)                         // la nota raggiunta e passata
        listenAndCheck("nota passata")
        drain()
        move(onNote: true)
        listenAndCheck("di nuovo sulla nota")
        drain()
        XCTAssertGreaterThanOrEqual(checks, 6, "controlli fatti: \(checks)")
    }
}
