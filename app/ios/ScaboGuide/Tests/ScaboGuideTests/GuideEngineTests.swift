//
//  GuideEngineTests.swift
//  ScaboGuideTests — il motore della guida con ospite, voce, cancello e orologio finti, sul copione e sui percorsi veri: il
//  percorso intero, gli errori, il silenzio, le interruzioni di VoiceOver, il tocco magico e «Ripeti», VoiceOver spento a
//  metà, il documento chiuso, un'altra scheda, la ripresa dopo la riapertura dell'app, l'uscita, l'importazione fallita, la
//  dimensione del testo che vale solo a reimpaginazione finita, il Mac a turni.
//

import XCTest
@testable import ScaboGuide

@MainActor
final class GuideEngineTests: XCTestCase {

    // MARK: - Percorso intero

    /// iPad con VoiceOver: ogni passo parla, aspetta lo stato vero, conferma e avanza fino alle scelte e al saluto.
    func testFullIPadTourWithVoiceOver() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot(values: ["prova": "1"]))
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "home.importa")
        XCTAssertEqual(Array(b.speaker.played), ["benvenuto.saluto", "benvenuto.comandi", "home.panoramica",
                                                 "home.importa.istruzione"])

        b.change { $0.voiceOverFocusId = "home.importa" }
        XCTAssertEqual(b.speaker.currentId, "home.importa.conferma")
        b.drain()   // conferma, poi l'annuncio dell'importazione, poi l'importazione (l'ospite finto apre subito), poi «aperto»
        XCTAssertTrue(b.host.performed.contains(.importTourDocument))
        XCTAssertEqual(b.engine.currentStepId, "lettore.scorri")
        XCTAssertTrue(b.speaker.played.contains("importa.aperto"))

        b.change { $0.readerFocusMoves += 1 }
        XCTAssertNil(b.speaker.currentId, "un passo solo non basta")
        b.change { $0.readerFocusMoves += 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.zeta")

        b.change { $0.readerContainer = .interface }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.ritorno")
        b.change { $0.readerContainer = .text }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.dimensione")
        XCTAssertTrue(b.speaker.played.contains("lettore.dimensione.istruzione"))

        b.change { $0.textSizeChangesApplied += 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.segnalibro")
        b.change { $0.screen = .modal("bookmarkEditor") }
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.finestra", "la finestra del segnalibro ha la sua frase")
        b.drain()
        b.change { $0.screen = .reader; $0.bookmarkCount = 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.nota", "con VoiceOver la sottolineatura si salta")

        b.change { $0.readerFocusIsNote = true }
        XCTAssertEqual(b.speaker.currentId, "lettore.nota.trovata")
        b.drain()
        b.change { $0.readerFocusIsNote = false; $0.noteToCallJumps = 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.uscita")

        b.change { $0.screen = .home; $0.tourDocumentOpen = false; $0.readerContainer = nil }
        XCTAssertFalse(b.speaker.played.contains(GuideFlows.Clips.documentClosed), "chiudere il documento qui è il passo")
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "fine")
        XCTAssertEqual(b.host.performed.last, .showFinalChoices)

        b.engine.finalChoicesMade(GuideFinalChoices(keepDocument: false, keepTextSize: true))
        XCTAssertEqual(b.host.applied, [GuideFinalChoices(keepDocument: false, keepTextSize: true)])
        XCTAssertEqual(b.speaker.currentId, "fine.saluto")
        b.drain()
        XCTAssertEqual(b.engine.state, .finished)
        XCTAssertEqual(b.host.ended, 1)
        XCTAssertEqual(b.host.saved.last!, nil, "a guida finita il punto salvato si cancella")
    }

    /// Senza VoiceOver: niente contenitori, niente nota; la sottolineatura sì; lo scorrimento col dito vale come avanzare.
    func testTourWithoutVoiceOverSkipsVoiceOverSteps() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: false)
        b.engine.start(snapshot: GuideSnapshot())
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.scorri", "senza VoiceOver la ricerca di «Importa» non c'è")
        b.change { $0.readerScrolls += 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.dimensione")
        b.change { $0.textSizeChangesApplied += 1 }
        b.drain()
        b.change { $0.bookmarkCount += 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.sottolineatura")
        b.change { $0.screen = .modal("underline") }
        XCTAssertNil(b.speaker.currentId, "la finestra della sottolineatura è attesa: nessun avviso")
        b.change { $0.screen = .reader; $0.underlineCount += 1 }
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.uscita")
        XCTAssertFalse(b.speaker.played.contains("lettore.zeta.istruzione"))
        XCTAssertFalse(b.speaker.played.contains("lettore.nota.istruzione"))
    }

    // MARK: - Errori, silenzio, interruzioni

    func testMistakeIsExplainedAtMostTwiceAndNotTooOften() throws {
        let b = try goTo("lettore.zeta")
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertEqual(b.speaker.currentId, "lettore.zeta.scorrimento")
        b.drain()
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertNil(b.speaker.currentId, "non prima di venti secondi")
        b.clock.advance(21)
        b.drain()   // il promemoria può essere scattato nel frattempo
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertEqual(b.speaker.currentId, "lettore.zeta.scorrimento")
        b.drain()
        b.clock.advance(30)
        b.drain()
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertNotEqual(b.speaker.currentId, "lettore.zeta.scorrimento", "al più due volte")
    }

    /// Quante volte si è detta una spiegazione lo sa l'ospite, che cambia e salta le frasi della coda. Una mai detta (per lui non era un errore)
    /// non conta fra le due del passo, e non fa riposare il motore; quelle dette contano, anche al posto di un'altra frase (19, 22 e 28 dicembre
    /// 2026).
    func testTheHostCountsTheExplanationsItSays() throws {
        let b = try goTo("lettore.zeta")
        let clip = "lettore.zeta.scorrimento"
        var said = 0
        b.engine.timesExplained = { $0 == clip ? said : 9 }
        func err() -> Int {
            b.drain()
            let before = b.speaker.played.filter { $0 == clip }.count
            b.change { $0.readerFocusMoves += 1 }
            b.drain()
            return b.speaker.played.filter { $0 == clip }.count - before
        }
        XCTAssertEqual(err(), 1)        // l'ospite l'ha saltata
        XCTAssertEqual(err(), 1, "non conta, e il riposo non vale")
        said = 1
        XCTAssertEqual(err(), 0, "detta: il riposo vale")
        b.clock.advance(21)
        XCTAssertEqual(err(), 1)
        b.clock.advance(30)
        XCTAssertEqual(err(), 1, "tre messe in coda, una sola detta")
        said = 2
        b.clock.advance(30)
        XCTAssertEqual(err(), 0, "al più due volte")
    }

    /// Una spiegazione persa prima del suo turno («Ripeti» svuota la coda, un altro avviso ne prende il posto) non conta e non fa riposare: il
    /// prossimo errore ha la sua, subito, e il passo ne ha ancora due (28 dicembre 2026). Quella ancora in coda invece non si raddoppia.
    func testAnExplanationLostInTheQueue_doesNotCount() throws {
        let b = try goTo("lettore.zeta")
        let clip = "lettore.zeta.scorrimento"
        for _ in 0..<2 {
            b.gate.automatic = false
            b.change { $0.readerFocusMoves += 1 }
            b.change { $0.readerFocusMoves += 1 }
            XCTAssertEqual(b.engine.queuedClipIds.filter { $0 == clip }.count, 1, "in coda, una volta sola")
            b.engine.handle(.repeatRequested)
            XCTAssertFalse(b.engine.queuedClipIds.contains(clip))
            b.gate.automatic = true
            b.gate.open()
            b.drain()
        }
        XCTAssertFalse(b.speaker.played.contains(clip))
        for n in 1...3 {
            b.change { $0.readerFocusMoves += 1 }
            b.drain()
            XCTAssertEqual(b.speaker.played.filter { $0 == clip }.count, min(n, 2))
            b.clock.advance(30)
            b.drain()
        }
    }

    /// La spiegazione fermata da una pausa riparte da capo, e conta una volta sola anche per il motore da solo.
    func testAnExplanationPausedAndRestarted_countsOnce() throws {
        let b = try goTo("lettore.zeta")
        let clip = "lettore.zeta.scorrimento"
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertEqual(b.speaker.currentId, clip)
        b.engine.handle(.magicTap)
        b.engine.handle(.magicTap)
        XCTAssertEqual(b.speaker.currentId, clip)
        b.drain()
        b.clock.advance(30)
        b.drain()
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertEqual(b.speaker.currentId, clip, "la seconda")
        b.drain()
        XCTAssertEqual(b.speaker.played.filter { $0 == clip }.count, 3)
        b.clock.advance(30)
        b.drain()
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertNotEqual(b.speaker.currentId, clip, "al più due")
    }

    /// L'ospite sa di ogni errore fatto passato il riposo: anche del terzo, che il motore non spiega più, perché può darsi che lui ne abbia dette
    /// meno di quante il motore ne ha contate. Di quelli fatti nel riposo no (22 dicembre 2026).
    func testTheHostIsToldOfEachMistakeAfterTheRest() throws {
        let b = try goTo("lettore.zeta")
        var told: [String] = []
        b.engine.onMistake = { told.append($0.clip) }
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertEqual(told, ["lettore.zeta.scorrimento"])
        b.drain()
        b.change { $0.readerFocusMoves += 1 }
        XCTAssertEqual(told.count, 1, "nel riposo no")
        for n in 2...3 {
            b.clock.advance(30)
            b.drain()
            b.change { $0.readerFocusMoves += 1 }
            XCTAssertEqual(told.count, n)
            b.drain()
        }
        XCTAssertEqual(b.speaker.played.filter { $0 == "lettore.zeta.scorrimento" }.count, 2, "il motore ne spiega due")
    }

    func testSilenceGetsAReminderThenHelpThenNothingMore() throws {
        let b = try goTo("lettore.zeta")
        b.clock.advance(24)
        XCTAssertNil(b.speaker.currentId)
        b.clock.advance(2)
        XCTAssertEqual(b.speaker.currentId, "lettore.zeta.promemoria")
        b.drain()
        b.clock.advance(41)
        XCTAssertEqual(b.speaker.currentId, "lettore.zeta.aiuto")
        b.drain()
        b.clock.advance(600)
        XCTAssertNil(b.speaker.currentId, "dopo l'aiuto la guida tace (resta «Ripeti»)")
    }

    /// Un'istruzione interrotta da VoiceOver si ridice una volta, quando il cancello riapre; la seconda volta no.
    func testInterruptedInstructionIsRepeatedOnceAfterVoiceOverFinishes() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.gate.automatic = false
        b.engine.start(snapshot: GuideSnapshot())
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        b.engine.handle(.voiceOverActivity)
        XCTAssertNil(b.speaker.currentId, "la guida tace subito")
        XCTAssertTrue(b.gate.isWaiting, "e aspetta che VoiceOver finisca")
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto", "ridetta una volta")
        b.engine.handle(.voiceOverActivity)
        b.gate.open()
        XCTAssertEqual(b.speaker.currentId, "benvenuto.comandi", "la seconda interruzione non la ridice")
    }

    func testMagicTapPausesResumesAndRepeats() throws {
        let b = try goTo("lettore.zeta")
        b.engine.handle(.repeatRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.contenitori")
        b.engine.handle(.magicTap)
        XCTAssertNil(b.speaker.currentId)
        XCTAssertTrue(b.engine.isPaused)
        b.clock.advance(120)
        XCTAssertNil(b.speaker.currentId, "in pausa nessun promemoria")
        b.engine.handle(.magicTap)
        XCTAssertEqual(b.speaker.currentId, "lettore.contenitori", "riprende dalla frase fermata")
        b.drain()
        b.engine.handle(.magicTap)
        XCTAssertEqual(b.speaker.currentId, "lettore.contenitori", "a voce ferma il tocco magico ripete l'istruzione")
    }

    func testAudioInterruptionStopsAndResumesWithANotice() throws {
        let b = try goTo("lettore.segnalibro")
        b.engine.handle(.repeatRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione")
        b.engine.handle(.interruption(began: true))
        XCTAssertNil(b.speaker.currentId)
        b.clock.advance(300)
        XCTAssertNil(b.speaker.currentId, "durante l'interruzione nessuna voce")
        b.engine.handle(.interruption(began: false))
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.resume)
        b.speaker.finishCurrent()
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione")
    }

    // MARK: - VoiceOver a metà, documento chiuso, altra scheda

    func testVoiceOverTurnedOffMidStepSkipsVoiceOverOnlySteps() throws {
        let b = try goTo("lettore.zeta")
        b.engine.handle(.voiceOverChanged(false))
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.voiceOverOff)
        XCTAssertEqual(b.engine.currentStepId, "lettore.dimensione", "i passi dei contenitori esistono solo con VoiceOver")
        b.speaker.finishCurrent()
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.istruzione")
        XCTAssertEqual(b.host.captions.last, "lettore.dimensione.istruzione")
        // La variante è cambiata: la frase è quella senza VoiceOver.
        let c = try Copione.bundled()
        XCTAssertEqual(c.resolve("lettore.dimensione.istruzione", for: b.engine.variant)?.key.voiceOver, false)
    }

    func testVoiceOverTurnedOnMidStepSpeaksTheVoiceOverInstruction() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: false)
        b.engine.start(snapshot: GuideSnapshot())
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.scorri")
        b.engine.handle(.voiceOverChanged(true))
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.voiceOverOn)
        b.speaker.finishCurrent()
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        XCTAssertTrue(b.engine.variant.voiceOver)
    }

    func testDocumentClosedTooEarlyIsReopenedAndTheInstructionRepeated() throws {
        let b = try goTo("lettore.segnalibro")
        let opened = b.host.performed.filter { $0 == .openTourDocument }.count
        b.change { $0.screen = .home; $0.tourDocumentOpen = false }
        XCTAssertEqual(b.host.performed.filter { $0 == .openTourDocument }.count, opened + 1, "la guida riapre il documento")
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.documentClosed)
        b.speaker.finishCurrent()
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione", "e ridice l'istruzione")
        XCTAssertEqual(b.engine.currentStepId, "lettore.segnalibro")
    }

    func testUnexpectedWindowIsNamedAndAfterClosingTheInstructionReturns() throws {
        let b = try goTo("lettore.dimensione")
        b.change { $0.screen = .modal("bookmarksWindow") }
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.otherWindow)
        b.drain()
        b.change { $0.textSizeChangesApplied += 1 }
        XCTAssertNotEqual(b.engine.currentStepId, "lettore.segnalibro", "fuori posto il passo non si valuta")
        b.change { $0.screen = .reader }
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.conferma",
                       "tornati a posto, il cambio già avvenuto conta: il passo è fatto")
    }

    func testOtherTabDuringHomeStepsAsksToComeBack() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "home.importa")
        b.change { $0.screen = .otherTab }
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.otherTab)
        b.drain()
        b.change { $0.screen = .home }
        XCTAssertEqual(b.speaker.currentId, "home.importa.istruzione")
    }

    func testDocumentPickerOpenedByMistakeCountsAsFoundOnceClosed() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        b.drain()
        b.change { $0.screen = .modal("documentPicker"); $0.documentPickerOpenedCount = 1 }
        XCTAssertEqual(b.speaker.currentId, "home.importa.aperto")
        b.drain()
        b.change { $0.screen = .home }
        XCTAssertEqual(b.speaker.currentId, "home.importa.conferma")
    }

    // MARK: - Dimensione del testo, segnalibro annullato

    /// La conferma arriva solo a reimpaginazione FINITA (il contatore dei cambi applicati), non al tocco.
    func testTextSizeConfirmsOnlyWhenTheRepaginationIsDone() throws {
        let b = try goTo("lettore.dimensione")
        b.change { $0.readerContainer = .interface; $0.canIncreaseTextSize = true }
        XCTAssertNil(b.speaker.currentId)
        b.change { $0.textSizeChangesApplied += 1 }
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.conferma")
    }

    func testTextAlreadyAtMaximumAsksForTheOtherButton() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.host.obs.canIncreaseTextSize = false
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.engine.handle(.repeatRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.istruzione_piu_piccolo")
    }

    func testBookmarkEditorCancelledIsExplained() throws {
        let b = try goTo("lettore.segnalibro")
        b.change { $0.screen = .modal("bookmarkEditor") }
        b.drain()
        b.change { $0.screen = .reader }
        XCTAssertNil(b.speaker.currentId, "l'annullamento si giudica dopo l'assestamento, non alla chiusura")
        b.clock.advance(1.6)
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.annullato")
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.segnalibro")
    }

    /// Il salvataggio del segnalibro arriva un attimo DOPO la chiusura della finestra (misurato nel simulatore): nessun
    /// «annullato», solo la conferma.
    func testBookmarkSavedJustAfterTheEditorClosesIsNotACancellation() throws {
        let b = try goTo("lettore.segnalibro")
        b.change { $0.screen = .modal("bookmarkEditor") }
        b.drain()
        b.change { $0.screen = .reader }
        b.clock.advance(0.3)
        b.change { $0.bookmarkCount += 1 }
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.conferma")
        b.clock.advance(2)
        XCTAssertFalse(b.speaker.played.contains("lettore.segnalibro.annullato"), "nessun annullamento detto")
    }

    // MARK: - Ripresa, uscita, importazione fallita

    func testResumeAfterRelaunchReopensTheDocumentSilently() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.host.obs.screen = .home
        b.host.obs.tourDocumentOpen = false
        b.engine.resume(GuideProgress(stepId: "lettore.segnalibro", snapshot: GuideSnapshot(values: ["k": "v"]),
                                      startedAt: Date()))
        XCTAssertTrue(b.host.performed.contains(.openTourDocument))
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.reopened)
        b.speaker.finishCurrent()
        // Dopo la riapertura è la prima frase che nomina lo scrub: la sua versione «per la prima volta».
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione" + Copione.firstMentionSuffix)
        XCTAssertFalse(b.speaker.played.contains(GuideFlows.Clips.documentClosed), "dopo una riapertura nessun «si è chiuso»")
    }

    func testResumeSkipsStepsAlreadyDone() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.host.obs.readerContainer = .text
        b.engine.resume(GuideProgress(stepId: "importa", snapshot: GuideSnapshot(), startedAt: Date()))
        XCTAssertEqual(b.engine.currentStepId, "lettore.scorri", "il documento è già aperto: l'importazione si salta")
        XCTAssertFalse(b.host.performed.contains(.importTourDocument))
    }

    func testExitMidwayAppliesTheChoicesAndSaysGoodbye() throws {
        let b = try goTo("lettore.zeta")
        b.engine.exit(choices: .restoreAll)
        XCTAssertEqual(b.host.applied, [.restoreAll])
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.exit)
        b.drain()
        XCTAssertEqual(b.engine.state, .finished)
        XCTAssertEqual(b.host.ended, 1)
        b.change { $0.readerContainer = .interface }
        XCTAssertNil(b.speaker.currentId, "a guida chiusa nulla parla più")
    }

    func testImportFailureEndsTheTourRestoringEverything() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.host.autoOpenReader = false
        b.engine.start(snapshot: GuideSnapshot())
        b.drain()
        b.change { $0.voiceOverFocusId = "home.importa" }
        b.drain()
        XCTAssertEqual(b.host.performed.last, .importTourDocument)
        b.engine.hostActionFinished(.importTourDocument, success: false)
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.importFailed)
        b.drain()
        XCTAssertEqual(b.host.applied, [.restoreAll])
        XCTAssertEqual(b.engine.state, .finished)
    }

    /// L'identificatore del documento importato durante la guida arriva alla fotografia del MOTORE: le scelte finali lo
    /// ricevono (per toglierlo) e l'avanzamento salvato lo porta (per la ripresa). Difetto trovato dalla prima prova del
    /// percorso intero nel simulatore: la fotografia aggiornata era solo quella dell'ospite e il documento restava.
    func testSnapshotNotedByTheHostReachesChoicesAndProgress() throws {
        let b = try goTo("lettore.dimensione")
        b.engine.noteSnapshot("documento", "doc-guida")
        XCTAssertEqual(b.host.saved.last??.snapshot["documento"], "doc-guida")
        XCTAssertEqual(b.host.saved.last??.stepId, "lettore.dimensione")
        b.engine.exit(choices: .restoreAll)
        XCTAssertEqual(b.host.appliedSnapshots.last?["documento"], "doc-guida")
    }

    /// La domanda d'uscita chiede silenzio: a voce ferma nessun «ripeti», nessun promemoria, nessun passo che avanza; alla
    /// ripresa la frase fermata riparte per intero. Difetto trovato nel simulatore: la pausa passava per il tocco magico, che
    /// a voce ferma vuol dire «ripeti», e l'istruzione si ridiceva con la domanda aperta.
    func testHoldKeepsSilenceUntilRelease() throws {
        let b = try goTo("lettore.segnalibro")
        b.drain()
        XCTAssertNil(b.speaker.currentId, "istruzione detta, la guida aspetta")
        let played = b.speaker.played.count
        b.engine.hold()
        b.clock.advance(120)
        b.change { $0.bookmarkCount += 1 }
        XCTAssertEqual(b.speaker.played.count, played, "con la domanda aperta nulla parla")
        XCTAssertEqual(b.engine.currentStepId, "lettore.segnalibro", "e nessun passo avanza")
        b.engine.release()
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.conferma", "alla ripresa la conferma del fatto avvenuto")
    }

    func testReleaseAfterSilentHoldSaysTheInstructionAgain() throws {
        let b = try goTo("lettore.segnalibro")
        XCTAssertNil(b.speaker.currentId)
        b.engine.hold()
        b.engine.release()
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione", "chi torna dalla domanda ritrova il filo")
        b.drain()
        XCTAssertNil(b.speaker.currentId, "una volta sola")
    }

    func testHoldStopsTheSentenceAndReleaseReplaysItWhole() throws {
        let b = try goTo("lettore.segnalibro")
        b.engine.handle(.repeatRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione")
        b.engine.hold()
        XCTAssertNil(b.speaker.currentId, "la frase si ferma")
        b.engine.release()
        XCTAssertEqual(b.speaker.currentId, "lettore.segnalibro.istruzione", "e riparte per intero")
    }

    func testProgressIsSavedAtEveryStep() throws {
        let b = try goTo("lettore.dimensione")
        let ids = b.host.saved.compactMap { $0?.stepId }
        XCTAssertEqual(ids.prefix(5), ["benvenuto", "home.panoramica", "home.importa", "importa", "lettore.scorri"])
        XCTAssertEqual(ids.last, "lettore.dimensione")
    }

    // MARK: - Mac

    /// Sul Mac con VoiceOver la voce aspetta «Ascolta»; a fatto compiuto in un'altra finestra l'avviso lo dice VoiceOver.
    func testMacWithVoiceOverIsTurnBased() throws {
        let b = try GuideBench(platform: .mac, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        XCTAssertNil(b.speaker.currentId, "a turni: nessuna voce prima di «Ascolta»")
        XCTAssertEqual(b.host.captions.last, "benvenuto.saluto", "il riquadro mostra già la frase")
        b.engine.handle(.listenRequested)
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        b.drain()
        // Il turno dura fino all'azione dell'ospite (l'importazione) e lì si chiude: il documento aperto in una finestra nuova
        // lo dice VoiceOver, in coda al suo annuncio della finestra, mai la voce della guida sopra.
        XCTAssertTrue(b.speaker.played.contains("home.modelli"))
        XCTAssertTrue(b.speaker.played.contains("importa.annuncio"))
        XCTAssertFalse(b.speaker.played.contains("importa.aperto"), "la conferma dell'importazione non è della voce della guida")
        XCTAssertEqual(b.host.turnsEnded, 1, "l'azione chiude il turno")
        XCTAssertEqual(b.host.announcements.count, 1)
        XCTAssertTrue(b.host.announcements[0].hasSuffix(GuideWording.turnHint))
        XCTAssertEqual(b.engine.currentStepId, "lettore.scorri")
        XCTAssertNil(b.speaker.currentId, "il passo dopo aspetta «Ascolta»")
        b.engine.handle(.listenRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        b.drain()
        XCTAssertEqual(b.host.turnsEnded, 2, "finito l'ascolto, la finestra della prova torna davanti")
        b.change { $0.readerFocusMoves += 2 }
        XCTAssertNil(b.speaker.currentId, "fuori turno la voce della guida non parla")
        XCTAssertEqual(b.host.announcements.count, 2)
        XCTAssertTrue(b.host.announcements[1].hasSuffix(GuideWording.turnHint))
        XCTAssertEqual(b.engine.currentStepId, "lettore.titoli")
        b.engine.handle(.listenRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.titoli")
    }

    /// Sul Mac con VoiceOver, a guida finita (qui dopo l'uscita, quando la domanda si è appena chiusa e VoiceOver dice la finestra
    /// che torna), l'ultima frase la dice VoiceOver in coda: mai la voce della guida sopra.
    func testMacWithVoiceOverFinishingIsAnnouncedByVoiceOver() throws {
        let b = try GuideBench(platform: .mac, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        b.engine.handle(.listenRequested)
        b.drain()
        let before = b.host.announcements.count
        b.engine.exit(choices: .restoreAll)
        XCTAssertNil(b.speaker.currentId, "nessuna voce della guida")
        XCTAssertEqual(b.host.announcements.count, before + 1)
        XCTAssertEqual(b.engine.state, .finished)
        XCTAssertEqual(b.host.ended, 1)
    }

    func testMacWithoutVoiceOverSpeaksByItself() throws {
        let b = try GuideBench(platform: .mac, voiceOver: false)
        b.engine.start(snapshot: GuideSnapshot())
        XCTAssertEqual(b.speaker.currentId, "benvenuto.saluto")
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.scorri")
        b.change { $0.readerFocusMoves += 2 }
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.conferma")
        b.drain()
        XCTAssertEqual(b.engine.currentStepId, "lettore.titoli")
    }

    // MARK: - Aiuti

    /// Porta il banco (iPad con VoiceOver) fino al passo dato, facendo le azioni giuste.
    private func goTo(_ stepId: String) throws -> GuideBench {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: stepId)
        return b
    }

    private func walk(_ b: GuideBench, to stepId: String) {
        var guardCount = 0
        b.drain()
        while b.engine.currentStepId != stepId && guardCount < 30 {
            guardCount += 1
            switch b.engine.currentStepId {
            case "home.importa": b.change { $0.voiceOverFocusId = "home.importa" }
            case "lettore.scorri": b.change { $0.readerFocusMoves += 2 }
            case "lettore.zeta": b.change { $0.readerContainer = .interface }
            case "lettore.ritorno": b.change { $0.readerContainer = .text }
            case "lettore.dimensione": b.change { $0.textSizeChangesApplied += 1 }
            case "lettore.segnalibro": b.change { $0.bookmarkCount += 1 }
            case "lettore.sottolineatura": b.change { $0.underlineCount += 1 }
            case "lettore.nota": b.change { $0.noteToCallJumps += 1 }
            default: break
            }
            b.drain()
        }
        XCTAssertEqual(b.engine.currentStepId, stepId)
    }
}
