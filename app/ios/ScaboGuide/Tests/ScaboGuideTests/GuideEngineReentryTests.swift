//
//  GuideEngineReentryTests.swift
//  ScaboGuideTests — il motore con la voce che dà la fine della fermata SUBITO, dentro `stop()` (come la voce vera dopo la prima
//  revisione), e il cancello aperto a mano (asincrono, come i cancelli veri). Scenari della seconda revisione indipendente del giro
//  «tutorial guidato con voce» (14 dicembre 2026): con la coda ripartita dal di dentro della fermata, un passo avanzava prima
//  della sua conferma, «Ripeti» saltava un passo o faceva partire l'importazione, VoiceOver acceso faceva saltare i passi dei
//  contenitori; sul Mac un'attività durante il turno non lo chiudeva davvero.
//

import XCTest
@testable import ScaboGuide

@MainActor
final class GuideEngineReentryTests: XCTestCase {

    private func bench(_ platform: GuidePlatform, _ voiceOver: Bool) throws -> GuideBench {
        let b = try GuideBench(platform: platform, voiceOver: voiceOver)
        b.gate.automatic = false
        return b
    }

    /// Fa girare cancello e voce finché la guida tace.
    private func settle(_ b: GuideBench, max: Int = 80) {
        var n = 0
        while n < max && (b.gate.isWaiting || b.speaker.isPlaying) {
            n += 1
            if b.gate.isWaiting { b.gate.open(); continue }
            if b.speaker.isPlaying { b.speaker.finishCurrent() }
        }
    }

    private func walk(_ b: GuideBench, to stepId: String) {
        settle(b)
        var n = 0
        while b.engine.currentStepId != stepId && n < 30 {
            n += 1
            switch b.engine.currentStepId {
            case "home.importa": b.host.obs.voiceOverFocusId = "home.importa"
            case "lettore.scorri":
                b.host.obs.readerFocusMoves += 2
                b.host.obs.readerScrolls += 1
            case "lettore.zeta": b.host.obs.readerContainer = .interface
            case "lettore.ritorno": b.host.obs.readerContainer = .text
            case "lettore.dimensione": b.host.obs.textSizeChangesApplied += 1
            case "lettore.segnalibro": b.host.obs.bookmarkCount += 1
            case "lettore.sottolineatura": b.host.obs.underlineCount += 1
            case "lettore.nota": b.host.obs.noteToCallJumps += 1
            case "lettore.titoli":
                b.host.obs.readerFocusIsHeading = true
                b.host.obs.readerFocusMoves += 1
            case "lettore.uscita":
                b.host.obs.tourDocumentOpen = false
                b.host.obs.screen = .home
            default: break
            }
            b.engine.handle(.stateChanged)
            settle(b)
        }
        XCTAssertEqual(b.engine.currentStepId, stepId)
    }

    /// Senza VoiceOver la persona fa il passo mentre la guida dice ancora l'istruzione: prima la conferma, poi il passo dopo.
    func testStepDoneWhileTheInstructionPlaysConfirmsFirst() throws {
        let b = try bench(.iphone, false)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.scorri")
        b.engine.handle(.repeatRequested)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        let mark = b.speaker.played.count
        b.host.obs.readerScrolls += 1
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), ["lettore.scorri.conferma", "lettore.dimensione.istruzione"])
    }

    /// Lo stesso sul Mac senza VoiceOver, con le frecce.
    func testStepDoneWhileTheInstructionPlaysConfirmsFirstOnTheMac() throws {
        let b = try bench(.mac, false)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.scorri")
        b.engine.handle(.repeatRequested)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        let mark = b.speaker.played.count
        b.host.obs.readerFocusMoves += 2
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), ["lettore.scorri.conferma", "lettore.titoli"])
    }

    /// Lo stesso col promemoria in corso.
    func testStepDoneWhileTheReminderPlaysConfirmsFirst() throws {
        let b = try bench(.iphone, false)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.scorri")
        b.clock.advance(26)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.promemoria")
        let mark = b.speaker.played.count
        b.host.obs.readerScrolls += 1
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), ["lettore.scorri.conferma", "lettore.dimensione.istruzione"])
    }

    /// «Ripeti» mentre la guida dice la conferma: si ridice la conferma, il passo dopo non parte prima.
    func testRepeatDuringTheConfirmationSaysItAgain() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.host.obs.textSizeChangesApplied += 1
        b.engine.handle(.stateChanged)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.conferma")
        let mark = b.speaker.played.count
        b.engine.handle(.repeatRequested)
        XCTAssertEqual(b.engine.currentStepId, "lettore.dimensione", "il passo non avanza a metà")
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)).first, "lettore.dimensione.conferma")
    }

    /// «Ripeti» mentre la guida dice l'ultima frase del benvenuto: si ridice il benvenuto, il passo non si salta.
    func testRepeatDuringTheLastWelcomeSentenceSaysTheWelcomeAgain() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        b.speaker.finishCurrent()
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.comandi")
        b.engine.handle(.repeatRequested)
        b.gate.open()
        XCTAssertEqual(b.engine.currentStepId, "benvenuto")
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
    }

    /// «Ripeti» mentre la guida annuncia l'importazione: l'importazione non parte prima della fine dell'annuncio.
    func testRepeatDuringTheImportAnnouncementDoesNotStartTheImport() throws {
        let b = try bench(.ipad, true)
        b.host.autoOpenReader = false
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "home.importa")
        b.host.obs.voiceOverFocusId = "home.importa"
        b.engine.handle(.stateChanged)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "home.importa.conferma")
        b.speaker.finishCurrent()
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "importa.annuncio")
        b.engine.handle(.repeatRequested)
        XCTAssertFalse(b.host.performed.contains(.importTourDocument), "«Ripeti» non fa partire l'importazione")
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "importa.annuncio", "l'annuncio si ridice")
        b.speaker.finishCurrent()
        XCTAssertTrue(b.host.performed.contains(.importTourDocument), "e dopo l'annuncio l'importazione parte")
    }

    /// iPhone: VoiceOver acceso mentre la guida dice la conferma di «lettore.scorri», con l'attività prima del cambio (l'ordine
    /// degli osservatori dell'ospite): i passi dei contenitori, solo con VoiceOver, non si saltano.
    func testVoiceOverTurnedOnDuringAConfirmationDoesNotSkipTheContainerSteps() throws {
        let b = try bench(.iphone, false)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.scorri")
        b.host.obs.readerScrolls += 1
        b.engine.handle(.stateChanged)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.conferma")
        b.engine.handle(.voiceOverActivity)
        b.engine.handle(.voiceOverChanged(true))
        settle(b)
        XCTAssertEqual(b.engine.currentStepId, "lettore.zeta")
        XCTAssertTrue(b.speaker.played.contains(GuideFlows.Clips.voiceOverOn))
    }

    /// Mac con VoiceOver: un'attività durante il turno chiude il turno; la frase interrotta non riparte con la voce della guida.
    func testMacActivityDuringTheTurnClosesIt() throws {
        let b = try bench(.mac, true)
        b.engine.start(snapshot: GuideSnapshot())
        b.engine.handle(.listenRequested)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverActivity)
        b.gate.open()
        b.clock.advance(1)
        b.gate.open()
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), [], "fuori turno la voce della guida non parla")
        XCTAssertEqual(b.host.captions.last, "benvenuto.saluto", "il riquadro mostra la frase in attesa")
    }

    /// Mac con VoiceOver: attività fra due frasi del turno (il cancello aspettava già): l'attesa si annulla.
    func testMacActivityBetweenTwoSentencesOfTheTurn() throws {
        let b = try bench(.mac, true)
        b.engine.start(snapshot: GuideSnapshot())
        b.engine.handle(.listenRequested)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        b.speaker.finishCurrent()
        XCTAssertTrue(b.gate.isWaiting)
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverActivity)
        b.gate.open()
        b.clock.advance(1)
        b.gate.open()
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), [], "fuori turno la voce della guida non parla")
    }

    /// Mac con VoiceOver: «Ascolta» premuto due volte durante la stessa istruzione (attività, poi ascolto, come l'ospite): la
    /// frase si dice, e il turno non si chiude (la finestra della prova non torna davanti a metà).
    func testMacListenTwiceDuringTheSameInstruction() throws {
        let b = try bench(.mac, true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.engine.resume(GuideProgress(stepId: "lettore.scorri", snapshot: GuideSnapshot(), startedAt: Date()))
        b.engine.handle(.listenRequested)
        b.gate.open()
        while b.speaker.isPlaying && b.speaker.currentId != "lettore.scorri.istruzione" {
            b.speaker.finishCurrent()
            b.gate.open()
        }
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        let ended = b.host.turnsEnded
        b.engine.handle(.voiceOverActivity)
        b.engine.handle(.listenRequested)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        b.engine.handle(.voiceOverActivity)
        b.engine.handle(.listenRequested)
        b.clock.advance(1)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione", "la frase si dice")
        XCTAssertEqual(b.host.turnsEnded, ended, "l'ascolto chiesto non chiude il turno")
    }

    /// VoiceOver cambiato con le scelte finali aperte: l'avviso, ma il riepilogo non si ridice sopra la schermata delle scelte.
    func testVoiceOverChangeDuringTheFinalChoicesDoesNotRepeatTheRecap() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "fine")
        settle(b)
        XCTAssertTrue(b.host.performed.contains(.showFinalChoices))
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverChanged(false))
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), [GuideFlows.Clips.voiceOverOff])
    }
}
