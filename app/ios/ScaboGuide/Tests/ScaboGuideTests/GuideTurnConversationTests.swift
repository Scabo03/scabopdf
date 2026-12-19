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

    private func make() throws {
        host = FakeHost(platform: .mac, voiceOver: true)
        speaker = FakeSpeaker()
        gate = FakeGate()
        let tap = GuideSpeakerTap(inner: speaker)
        let copione = try Copione.bundled()
        engine = GuideEngine(copione: copione, platform: .mac, voiceOver: true, host: host, speaker: tap, gate: gate, clock: FakeClock())
        host.engine = engine
        conversation = GuideTurnConversation(engine: engine, copione: copione, speaker: tap, host: host)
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
        host = FakeHost(platform: .mac, voiceOver: false)
        speaker = FakeSpeaker()
        gate = FakeGate()
        let tap = GuideSpeakerTap(inner: speaker)
        let copione = try Copione.bundled()
        engine = GuideEngine(copione: copione, platform: .mac, voiceOver: false, host: host, speaker: tap, gate: gate, clock: FakeClock())
        host.engine = engine
        conversation = GuideTurnConversation(engine: engine, copione: copione, speaker: tap, host: host)
        engine.start(snapshot: GuideSnapshot())
        XCTAssertEqual(speaker.currentId, "benvenuto.saluto")
        XCTAssertEqual(conversation.caption(for: "benvenuto.saluto")?.clipId, "benvenuto.saluto")
    }
}
