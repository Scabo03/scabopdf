//
//  GuideTurnConversationTests.swift
//  ScaboGuideTests — la guida a turni del Mac con la regola comune (`GuideTurnConversation`; giro «la guida, chiusura e test esterno»,
//  19 dicembre 2026). Il motore vero sul percorso del Mac con VoiceOver, la voce con la traccia sopra la voce finta, il cancello aperto a
//  mano come fa quello del Mac (mai nello stesso momento della richiesta). Nelle prove dell'app del Mac VoiceOver è spento.
//

import XCTest
@testable import ScaboGuide

@MainActor
final class GuideTurnConversationTests: XCTestCase {

    private var host: FakeHost!
    private var speaker: FakeSpeaker!
    private var gate: FakeGate!
    private var engine: GuideEngine!
    private var conversation: GuideTurnConversation!

    private func make(voiceOver: Bool = true) throws {
        host = FakeHost(platform: .mac, voiceOver: voiceOver)
        speaker = FakeSpeaker()
        gate = FakeGate()
        let tap = GuideSpeakerTap(inner: speaker)
        let copione = try Copione.bundled()
        engine = GuideEngine(copione: copione, platform: .mac, voiceOver: voiceOver, host: host, speaker: tap, gate: gate, clock: FakeClock())
        host.engine = engine
        conversation = GuideTurnConversation(engine: engine, copione: copione, speaker: tap, host: host)
    }

    /// Il cursore della lettura su un altro elemento: con VoiceOver lo dice, e ferma la frase della guida (a turni il turno si chiude).
    private func move(onNote: Bool? = nil, heading: Bool? = nil) {
        change {
            if let onNote { $0.readerFocusIsNote = onNote }
            if let heading { $0.readerFocusIsHeading = heading }
            $0.readerFocusMoves += 1
        }
        let withVoiceOver = engine.variant.voiceOver
        conversation.gesture(cursorInText: true, stopsTheGuide: withVoiceOver)
        if withVoiceOver { engine.handle(.voiceOverActivity) }
    }

    private func change(_ edit: (inout GuideObservation) -> Void) {
        edit(&host.obs)
        engine.handle(.stateChanged)
    }

    private func drain() {
        var n = 0
        while speaker.isPlaying && n < 50 {
            speaker.finishCurrent()
            n += 1
        }
    }

    /// «Ascolta», e il turno viene dopo (il cancello del Mac aspetta un breve silenzio, mai nello stesso momento della richiesta); le frasi
    /// dopo, nello stesso turno, passano senza attese.
    private func listen() {
        gate.automatic = false
        conversation.listen(activity: {})
        gate.automatic = true
        gate.open()
    }

    /// Fino al passo delle note, sul Mac con VoiceOver, facendo ogni volta ciò che il passo chiede; l'istruzione delle note sentita per intero.
    private func goToTheNoteStep() throws {
        try make()
        engine.start(snapshot: GuideSnapshot())
        listen()
        drain()
        XCTAssertEqual(engine.currentStepId, "lettore.scorri")
        listen()
        drain()
        change { $0.readerFocusMoves += 2 }
        XCTAssertEqual(engine.currentStepId, "lettore.titoli")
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

    /// La persona arriva sulla nota: «Questa è una nota» aspetta «Ascolta», e il riquadro la mostra. Va oltre, e poi preme «Ascolta»: sente
    /// l'istruzione del passo, non «Questa è una nota» su un paragrafo; il riquadro l'aveva già detto.
    func testTheNoteSentence_afterThePersonLeftTheNote_isTheInstruction() throws {
        try goToTheNoteStep()
        change {
            $0.readerFocusIsNote = true
            $0.readerFocusMoves += 1
        }
        conversation.gesture(cursorInText: true, stopsTheGuide: true)
        XCTAssertNil(speaker.currentId, "a turni la voce aspetta «Ascolta»")
        XCTAssertEqual(conversation.caption(for: "lettore.nota.trovata")?.clipId, "lettore.nota.trovata")
        change {
            $0.readerFocusIsNote = false
            $0.readerFocusMoves += 1
        }
        conversation.gesture(cursorInText: true, stopsTheGuide: true)
        XCTAssertEqual(conversation.caption(for: "lettore.nota.trovata")?.clipId, "lettore.nota.istruzione",
                       "il riquadro dice ciò che si sentirà premendo «Ascolta»")
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione", "giocate: \(speaker.played)")
        XCTAssertFalse(speaker.played.contains("lettore.nota.trovata"))
    }

    /// Sulla nota, «Ascolta» fa sentire «Questa è una nota».
    func testTheNoteSentence_onTheNote_isSaid() throws {
        try goToTheNoteStep()
        change {
            $0.readerFocusIsNote = true
            $0.readerFocusMoves += 1
        }
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.trovata", "giocate: \(speaker.played)")
    }

    /// Senza VoiceOver il riquadro mostra ciò che si dice, come su iPhone e iPad, e la guida parla da sé.
    func testWithoutVoiceOver_theCaptionIsWhatIsSaid() throws {
        try make(voiceOver: false)
        engine.start(snapshot: GuideSnapshot())
        XCTAssertEqual(speaker.currentId, "benvenuto.saluto")
        XCTAssertEqual(conversation.caption(for: "benvenuto.saluto")?.clipId, "benvenuto.saluto")
    }

    // MARK: - Terza revisione del giro del 19 dicembre 2026 (m-C: il collegamento provato poco; m-D: il riquadro)

    /// «Ascolta» con VoiceOver è una richiesta. L'istruzione delle note, chiesta di nuovo, è fermata da VoiceOver (un passo nel testo) e torna
    /// col turno dopo; poi la persona passa sulla nota e la lascia: premendo «Ascolta» sente l'istruzione del passo. Senza la richiesta
    /// l'istruzione tornata da sé non si ridiceva al posto di «Questa è una nota», e il turno chiesto restava muto (terza revisione, T04).
    func testListen_withVoiceOver_isARequest_evenWhenTheInstructionHasAlreadyReturned() throws {
        try goToTheNoteStep()
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione", "giocate: \(speaker.played)")
        move(onNote: false)
        XCTAssertNil(speaker.currentId, "VoiceOver ferma la frase e chiude il turno")
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione", "giocate: \(speaker.played)")
        drain()
        move(onNote: true)
        move(onNote: false)
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione", "giocate: \(speaker.played)")
        XCTAssertFalse(speaker.played.contains("lettore.nota.trovata"), "«Questa è una nota» non si dice su un paragrafo")
    }

    /// Il riquadro, mentre la frase aspetta «Ascolta»: se la regola salta la frase in testa (l'istruzione delle note, sentita per intero,
    /// tornata in coda dopo che VoiceOver l'aveva fermata, con la persona ormai sulla nota e «Questa è una nota» dietro), mostra la frase che
    /// si sentirà davvero; e premendo «Ascolta» si sente quella. La stessa scena prova che la fine delle frasi arriva alla regola attraverso
    /// il collegamento: l'istruzione sentita per intero non si ridice a chi è già sulla nota (terza revisione, m-D e T14).
    func testTheCaption_whenTheRuleSkipsTheHead_isTheSentenceThatWillBeHeard() throws {
        try goToTheNoteStep()
        listen()
        XCTAssertEqual(speaker.currentId, "lettore.nota.istruzione")
        move(onNote: false)
        XCTAssertNil(speaker.currentId)
        move(onNote: true)
        XCTAssertEqual(engine.queuedClipIds.first, "lettore.nota.istruzione", "coda: \(engine.queuedClipIds)")
        XCTAssertTrue(engine.queuedClipIds.contains("lettore.nota.trovata"), "coda: \(engine.queuedClipIds)")
        XCTAssertTrue(engine.isWaitingForTurn)
        let caption = conversation.caption(for: "lettore.nota.istruzione")
        XCTAssertEqual(caption?.clipId, "lettore.nota.trovata", "coda: \(engine.queuedClipIds)")
        listen()
        XCTAssertEqual(speaker.currentId, caption?.clipId, "giocate: \(speaker.played)")
    }

    /// Senza VoiceOver l'uscita è una richiesta: dopo più di quattro spostamenti la frase d'uscita si dice lo stesso.
    func testWithoutVoiceOver_theExitSentence_isSaid_afterManyMoves() throws {
        try make(voiceOver: false)
        engine.start(snapshot: GuideSnapshot())
        drain()
        XCTAssertEqual(engine.currentStepId, "lettore.scorri")
        for _ in 1...6 { move() }
        drain()
        conversation.exit(choices: GuideFinalChoices(keepDocument: false, keepTextSize: false))
        XCTAssertEqual(speaker.currentId, GuideFlows.Clips.exit, "giocate: \(speaker.played)")
    }

    /// Senza VoiceOver le scelte finali sono una richiesta: «Buona lettura» si dice, alla fine del percorso fatto col cursore.
    func testWithoutVoiceOver_theFinalChoices_bringTheGoodbye() throws {
        try make(voiceOver: false)
        engine.start(snapshot: GuideSnapshot())
        drain()
        XCTAssertEqual(engine.currentStepId, "lettore.scorri")
        move()
        move()
        drain()
        XCTAssertEqual(engine.currentStepId, "lettore.titoli")
        move(heading: true)
        drain()
        XCTAssertEqual(engine.currentStepId, "lettore.uscita", "senza VoiceOver la nota si salta")
        move()
        move()
        change {
            $0.screen = .home
            $0.tourDocumentOpen = false
            $0.readerContainer = nil
        }
        drain()
        XCTAssertEqual(engine.currentStepId, "fine")
        XCTAssertEqual(host.performed.last, .showFinalChoices)
        conversation.finalChoicesMade(GuideFinalChoices(keepDocument: false, keepTextSize: true))
        XCTAssertEqual(speaker.currentId, GuideFlows.Clips.goodbye, "giocate: \(speaker.played)")
        // Detta, non è più chiesta: chi esce dall'app mentre la sente non la ritrova al ritorno, e la guida finisce.
        conversation.interruption(began: true)
        conversation.interruption(began: false)
        XCTAssertNil(speaker.currentId, "giocate: \(speaker.played)")
        XCTAssertEqual(engine.state, .finished)
    }
}
