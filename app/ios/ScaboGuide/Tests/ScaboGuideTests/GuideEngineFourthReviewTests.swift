//
//  GuideEngineFourthReviewTests.swift
//  ScaboGuideTests — scenari della quarta revisione indipendente del giro «tutorial guidato con voce» (14 dicembre 2026): sul
//  Mac l'importazione bloccata da finestre che convivono con la Home (regressione della correzione precedente), «Ripeti» e
//  «Ascolta» fuori posto, i promemoria del Mac con VoiceOver che non si sentivano, gli avvisi di VoiceOver persi.
//

import XCTest
@testable import ScaboGuide

@MainActor
final class GuideEngineFourthReviewTests: XCTestCase {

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
            default: break
            }
            b.engine.handle(.stateChanged)
            settle(b)
        }
        XCTAssertEqual(b.engine.currentStepId, stepId)
    }

    /// Porta il banco del Mac fino al passo «importa», con la voce ferma prima dell'azione.
    private func macToImport(_ b: GuideBench) {
        var n = 0
        while b.engine.currentStepId != "importa" && n < 20 {
            n += 1
            if b.gate.isWaiting { b.gate.open() } else if b.speaker.isPlaying { b.speaker.finishCurrent() }
        }
    }

    /// Mac: la finestra principale è la lettura di un altro libro (le finestre convivono) e l'ospite dice che l'importazione può
    /// partire: parte. Prima della correzione la guida restava muta al passo «importa».
    func testMacImportStartsWithAnotherWindowInFront() throws {
        let b = try bench(.mac, false)
        b.host.autoOpenReader = false
        b.host.obs.screen = .modal("otherReader")
        b.host.obs.canStartImport = true
        b.engine.start(snapshot: GuideSnapshot())
        macToImport(b)
        settle(b)
        XCTAssertTrue(b.host.performed.contains(.importTourDocument))
    }

    /// Mac: un foglio sulla Home (il pannello d'apertura) o un'importazione in corso bloccano: la guida aspetta; poi parte.
    func testMacImportWaitsWhileTheHostSaysItCannotStart() throws {
        let b = try bench(.mac, false)
        b.host.autoOpenReader = false
        b.host.obs.screen = .home
        b.host.obs.canStartImport = false
        b.engine.start(snapshot: GuideSnapshot())
        macToImport(b)
        settle(b)
        XCTAssertFalse(b.host.performed.contains(.importTourDocument))
        b.host.obs.canStartImport = true
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertTrue(b.host.performed.contains(.importTourDocument))
        XCTAssertEqual(b.speaker.played.last, "importa.annuncio")
    }

    /// iPad con VoiceOver, scelta dei file aperta al passo «importa»: «Ripeti» ridice l'avviso, non l'annuncio dell'importazione;
    /// chiusa la scelta, l'annuncio una volta sola e l'importazione.
    func testRepeatWhileOutOfPlaceSaysTheNotice() throws {
        let b = try bench(.ipad, true)
        b.host.autoOpenReader = false
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "home.importa")
        b.host.obs.voiceOverFocusId = "home.importa"
        b.engine.handle(.stateChanged)
        b.host.obs.screen = .modal("documentPicker")
        b.engine.handle(.stateChanged)
        settle(b)
        let mark = b.speaker.played.count
        b.engine.handle(.repeatRequested)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), [GuideFlows.Clips.otherWindow])
        b.host.obs.screen = .home
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)).filter { $0 == "importa.annuncio" }.count, 1)
        XCTAssertTrue(b.host.performed.contains(.importTourDocument))
    }

    /// «Ripeti» fuori posto e la finestra richiusa prima che il cancello apra: l'istruzione una volta sola.
    func testRepeatOutOfPlaceThenWindowClosedSaysTheInstructionOnce() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        settle(b)
        let mark = b.speaker.played.count
        b.engine.handle(.repeatRequested)
        b.host.obs.screen = .reader
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)).filter { $0 == "lettore.dimensione.istruzione" }.count, 1)
    }

    /// Mac con VoiceOver: il riquadro mostra il promemoria; «Ascolta» fa sentire il promemoria, non l'istruzione.
    func testMacListenAfterAReminderPlaysTheReminder() throws {
        let b = try bench(.mac, true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.engine.resume(GuideProgress(stepId: "lettore.scorri", snapshot: GuideSnapshot(), startedAt: Date()))
        b.engine.handle(.listenRequested)
        settle(b)
        b.clock.advance(26)
        XCTAssertEqual(b.host.captions.last, "lettore.scorri.promemoria", "il riquadro mostra il promemoria")
        let mark = b.speaker.played.count
        b.engine.handle(.listenRequested)
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), ["lettore.scorri.promemoria"])
    }

    // MARK: - Quinta revisione

    /// Mac senza VoiceOver: l'importazione bloccata (un foglio sulla Home) ha il suo avviso, detto dalla guida; poi parte.
    func testMacBlockedImportIsSaidAndThenStarts() throws {
        let b = try bench(.mac, false)
        b.host.autoOpenReader = false
        b.host.obs.screen = .home
        b.host.obs.canStartImport = false
        b.engine.start(snapshot: GuideSnapshot())
        macToImport(b)
        settle(b)
        XCTAssertTrue(b.speaker.played.contains(GuideFlows.Clips.importBlocked))
        XCTAssertFalse(b.host.performed.contains(.importTourDocument))
        b.host.obs.canStartImport = true
        b.engine.handle(.stateChanged)
        settle(b)
        XCTAssertTrue(b.host.performed.contains(.importTourDocument))
    }

    /// Mac con VoiceOver: dentro il turno d'ascolto l'avviso dell'importazione bloccata lo dice la voce della guida (la persona
    /// sta ascoltando); poi il turno si chiude, e al ritorno libero VoiceOver dice come tornare alla guida.
    func testMacBlockedImportWithVoiceOverIsSaidThenTheWayBackIsAnnounced() throws {
        let b = try bench(.mac, true)
        b.host.autoOpenReader = false
        b.host.obs.screen = .home
        b.host.obs.canStartImport = false
        b.engine.start(snapshot: GuideSnapshot())
        b.engine.handle(.listenRequested)
        macToImport(b)
        settle(b)
        XCTAssertTrue(b.speaker.played.contains(GuideFlows.Clips.importBlocked))
        XCTAssertFalse(b.host.performed.contains(.importTourDocument))
        let before = b.host.announcements.count
        b.host.obs.canStartImport = true
        b.engine.handle(.stateChanged)
        XCTAssertEqual(b.host.announcements.count, before + 1)
        XCTAssertEqual(b.host.announcements.last, GuideWording.turnHint)
    }

    /// Il documento della guida già aperto al passo «importa» (una ripresa): la guardia non vale, anche se l'ospite dice che
    /// l'importazione sarebbe bloccata.
    func testTourDocumentAlreadyOpenAtImportIsNotBlocked() throws {
        let b = try bench(.mac, false)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.host.obs.canStartImport = false
        b.engine.resume(GuideProgress(stepId: "importa", snapshot: GuideSnapshot(values: ["documento": "d"]), startedAt: Date()))
        settle(b)
        XCTAssertNotEqual(b.engine.currentStepId, "importa", "il passo è fatto: si va avanti")
        XCTAssertFalse(b.speaker.played.contains(GuideFlows.Clips.importBlocked))
    }

    /// Mac con VoiceOver: dopo un traguardo «Ascolta» non fa sentire il promemoria vecchio.
    func testMacListenAfterAMilestoneDoesNotPlayAStaleReminder() throws {
        let b = try bench(.mac, true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.engine.resume(GuideProgress(stepId: "lettore.nota", snapshot: GuideSnapshot(), startedAt: Date()))
        b.engine.handle(.listenRequested)
        settle(b)
        b.clock.advance(26)
        XCTAssertEqual(b.host.captions.last, "lettore.nota.promemoria")
        b.host.obs.readerFocusIsNote = true
        b.engine.handle(.stateChanged)
        b.engine.handle(.listenRequested)
        settle(b)
        let mark = b.speaker.played.count
        b.engine.handle(.listenRequested)
        settle(b)
        XCTAssertFalse(Array(b.speaker.played.dropFirst(mark)).contains("lettore.nota.promemoria"),
                       "\(Array(b.speaker.played.dropFirst(mark)))")
    }

    /// Più interruzioni di fila con la domanda d'uscita aperta: «Riprendiamo» una volta sola.
    func testResumeNoticeIsNotDuplicated() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.engine.hold()
        for _ in 0..<3 {
            b.engine.handle(.interruption(began: true))
            b.engine.handle(.interruption(began: false))
        }
        let mark = b.speaker.played.count
        b.engine.release()
        settle(b)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)).filter { $0 == GuideFlows.Clips.resume }.count, 1)
    }

    /// iPad: VoiceOver spento con una finestra inattesa aperta in un passo che vale solo con VoiceOver: si sentono l'avviso di
    /// VoiceOver e quello della finestra (prima il secondo cancellava il primo).
    func testVoiceOverOffOutOfPlaceInAStepThatNoLongerAppliesKeepsBothNotices() throws {
        let b = try bench(.ipad, true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.zeta")
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        settle(b)
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverChanged(false))
        settle(b)
        let after = Array(b.speaker.played.dropFirst(mark))
        XCTAssertTrue(after.contains(GuideFlows.Clips.voiceOverOff), "\(after)")
        XCTAssertTrue(after.contains(GuideFlows.Clips.otherWindow), "\(after)")
    }
}
