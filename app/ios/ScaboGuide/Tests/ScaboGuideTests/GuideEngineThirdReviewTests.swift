//
//  GuideEngineThirdReviewTests.swift
//  ScaboGuideTests — scenari della terza revisione indipendente del giro «tutorial guidato con voce» (14 dicembre 2026), con la
//  voce che dà la fine subito e il cancello aperto a mano: frasi vecchie di un passo già fatto, l'importazione con la scelta dei
//  file aperta o un'altra scheda davanti, avvisi di guardie ormai chiuse, VoiceOver cambiato fuori posto, VoiceOver acceso sul
//  Mac, la chiusura con un'interruzione senza fine; e la ripartenza rimandata dopo un'attività, nei casi di confine.
//

import XCTest
@testable import ScaboGuide

@MainActor
final class GuideEngineThirdReviewTests: XCTestCase {

    private func bench(_ platform: GuidePlatform, _ voiceOver: Bool) throws -> GuideBench {
        let b = try GuideBench(platform: platform, voiceOver: voiceOver)
        b.gate.automatic = false
        return b
    }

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
            default: break
            }
            b.engine.handle(.stateChanged)
            settle(b)
        }
        XCTAssertEqual(b.engine.currentStepId, stepId)
    }

    private func played(_ b: GuideBench, since mark: Int) -> [String] { Array(b.speaker.played.dropFirst(mark)) }

    /// Passo fatto (la conferma aspetta VoiceOver), una finestra inattesa si apre e si chiude: l'istruzione del passo già fatto
    /// non si ridice, e il passo avanza.
    func testWindowOpenedAndClosedAfterTheStepIsDoneDoesNotRepeatItsInstruction() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        let mark = b.speaker.played.count
        b.host.obs.textSizeChangesApplied += 1
        b.engine.handle(.stateChanged)
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        b.host.obs.screen = .reader
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertFalse(played(b, since: mark).contains("lettore.dimensione.istruzione"), "\(played(b, since: mark))")
        XCTAssertEqual(b.engine.currentStepId, "lettore.segnalibro")
    }

    /// Segnalibro salvato; la persona apre e chiude la finestra dei segnalibri (prima l'attività di VoiceOver): niente frase
    /// della finestra del segnalibro, niente istruzione del passo fatto.
    func testBookmarksWindowAfterTheBookmarkWasSaved() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.segnalibro")
        b.host.obs.screen = .modal("bookmarkEditor")
        b.engine.handle(.stateChanged)
        settle(b)
        let mark = b.speaker.played.count
        b.host.obs.screen = .reader
        b.host.obs.bookmarkCount += 1
        b.engine.handle(.stateChanged)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.conferma")
        b.engine.handle(.voiceOverActivity)
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        b.clock.advance(0.05)
        settle(b)
        b.host.obs.screen = .reader
        b.engine.handle(.stateChanged)
        b.clock.advance(0.05)
        settle(b)
        let after = played(b, since: mark)
        XCTAssertFalse(after.contains("lettore.segnalibro.istruzione"), "\(after)")
        XCTAssertFalse(after.contains("lettore.segnalibro.finestra"), "\(after)")
    }

    /// Con VoiceOver il fuoco su «Importa un documento» fa il passo; la persona apre poi la scelta dei file: l'importazione non
    /// parte con la scelta aperta; chiusa, la guida annuncia l'importazione e la fa partire.
    func testFilePickerOpenedAfterTheButtonWasFound() throws {
        let b = try bench(.ipad, true)
        b.host.autoOpenReader = false
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "home.importa")
        b.host.obs.voiceOverFocusId = "home.importa"
        b.engine.handle(.stateChanged)
        b.host.obs.screen = .modal("documentPicker")
        b.host.obs.documentPickerOpenedCount += 1
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertFalse(b.host.performed.contains(.importTourDocument), "con la scelta dei file aperta l'importazione aspetta")
        XCTAssertTrue(b.speaker.played.contains(GuideFlows.Clips.otherWindow), "la guida chiede di chiuderla")
        b.host.obs.screen = .home
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertTrue(b.host.performed.contains(.importTourDocument), "chiusa, l'importazione parte")
        XCTAssertEqual(b.speaker.played.last, "importa.annuncio")
    }

    /// iPhone senza VoiceOver: un'altra scheda davanti durante l'annuncio dell'importazione: l'importazione aspetta la Home.
    func testImportWaitsForTheHomeWhenAnotherTabIsInFront() throws {
        let b = try bench(.iphone, false)
        b.host.autoOpenReader = false
        b.engine.start(snapshot: GuideSnapshot())
        var n = 0
        while b.engine.currentStepId != "importa" && n < 20 {
            n += 1
            if b.gate.isWaiting { b.gate.open() } else if b.speaker.isPlaying { b.speaker.finishCurrent() }
        }
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "importa.annuncio")
        b.host.obs.screen = .otherTab
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertFalse(b.host.performed.contains(.importTourDocument), "con un'altra scheda davanti l'importazione aspetta")
        b.host.obs.screen = .home
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertTrue(b.host.performed.contains(.importTourDocument))
    }

    /// Lo strofinamento fatto (la conferma aspetta VoiceOver), la persona torna al testo e si muove: nessuna spiegazione dello
    /// «scorrimento» per un passo già fatto.
    func testNoMistakeExplanationAfterTheStepIsDone() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.zeta")
        let mark = b.speaker.played.count
        b.host.obs.readerContainer = .interface
        b.engine.handle(.stateChanged)
        b.host.obs.readerContainer = .text
        b.engine.handle(.stateChanged)
        b.host.obs.readerFocusMoves += 1
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertFalse(played(b, since: mark).contains("lettore.zeta.scorrimento"), "\(played(b, since: mark))")
    }

    /// Mac: VoiceOver acceso a metà passo: l'avviso lo dice VoiceOver stesso (in coda), con il modo di tornare alla guida.
    func testMacVoiceOverTurnedOnIsAnnouncedByVoiceOver() throws {
        let b = try bench(.mac, false)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.engine.resume(GuideProgress(stepId: "lettore.scorri", snapshot: GuideSnapshot(), startedAt: Date()))
        settle(b)
        let mark = b.speaker.played.count
        let announced = b.host.announcements.count
        b.engine.handle(.voiceOverChanged(true))
        settle(b)
        XCTAssertEqual(played(b, since: mark), [], "a turni la voce della guida non parla da sé")
        XCTAssertEqual(b.host.announcements.count, announced + 1)
        XCTAssertTrue(b.host.announcements.last?.hasSuffix(GuideWording.turnHint) ?? false)
    }

    /// Una finestra inattesa richiusa prima che il cancello apra: il suo avviso, ormai superato, non si dice.
    func testStaleNoticeIsDroppedWhenTheWindowClosesAgain() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        let mark = b.speaker.played.count
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        XCTAssertTrue(b.gate.isWaiting)
        b.host.obs.screen = .reader
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(played(b, since: mark), ["lettore.dimensione.istruzione"])
    }

    /// VoiceOver spento con una finestra inattesa aperta: l'avviso della guardia, non l'istruzione; chiusa la finestra,
    /// l'istruzione una volta sola.
    func testVoiceOverOffWhileAWindowIsOpen() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        settle(b)
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverChanged(false))
        settle(b)
        let during = played(b, since: mark)
        XCTAssertEqual(during, [GuideFlows.Clips.voiceOverOff, GuideFlows.Clips.otherWindow])
        b.host.obs.screen = .reader
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(played(b, since: mark).filter { $0 == "lettore.dimensione.istruzione" }.count, 1)
    }

    /// «Esci» durante un'interruzione dell'audio di cui non arriva la fine: la guida si chiude lo stesso.
    func testExitDuringAnInterruptionWithoutEnd() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.engine.handle(.interruption(began: true))
        b.engine.hold()
        b.engine.exit(choices: .restoreAll)
        settle(b)
        XCTAssertEqual(b.engine.state, .finished)
        XCTAssertEqual(b.host.ended, 1)
    }

    /// La ripartenza rimandata dopo un'attività non muove nulla durante la domanda d'uscita; alla ripresa l'istruzione.
    func testDeferredRestartDoesNothingWhileHeld() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverActivity)
        b.engine.hold()
        b.clock.advance(1)
        settle(b)
        XCTAssertEqual(played(b, since: mark), [])
        XCTAssertEqual(b.engine.currentStepId, "lettore.dimensione")
        b.engine.release()
        settle(b)
        XCTAssertEqual(played(b, since: mark), ["lettore.dimensione.istruzione"])
    }

    /// Un'attività durante la conferma (ripartenza rimandata), poi l'uscita prima del giro dopo: la frase d'uscita si dice e la
    /// guida finisce una volta sola.
    func testDeferredRestartThenExit() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.host.obs.textSizeChangesApplied += 1
        b.engine.handle(.stateChanged)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.conferma")
        b.engine.handle(.voiceOverActivity)
        b.engine.exit(choices: .restoreAll)
        b.clock.advance(1)
        settle(b)
        XCTAssertEqual(b.engine.state, .finished)
        XCTAssertEqual(b.host.ended, 1)
        XCTAssertTrue(b.speaker.played.contains(GuideFlows.Clips.exit))
    }
}
