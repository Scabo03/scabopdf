//
//  GuideEngineFirstMentionTests.swift
//  ScaboGuideTests — lo scrub nominato per intero la prima volta (correzione del maintainer, 14 dicembre 2026): la prima frase
//  che lo nomina dice «lo strofinamento a due dita, detto anche scrub», tutte quelle dopo solo «scrub». Nel percorso normale la
//  prima è `lettore.zeta.istruzione`; dopo una ripresa, con VoiceOver acceso a metà o con la prima spiegazione interrotta, la
//  prima è un'altra, e la guida ne dice la versione `.prima`.
//

import XCTest
@testable import ScaboGuide

@MainActor
final class GuideEngineFirstMentionTests: XCTestCase {

    private let prima = Copione.firstMentionSuffix

    private func walk(_ b: GuideBench, to stepId: String) {
        var n = 0
        b.drain()
        while b.engine.currentStepId != stepId && n < 30 {
            n += 1
            switch b.engine.currentStepId {
            case "home.importa": b.change { $0.voiceOverFocusId = "home.importa" }
            case "lettore.scorri": b.change { $0.readerFocusMoves += 2 }
            case "lettore.zeta": b.change { $0.readerContainer = .interface }
            case "lettore.ritorno": b.change { $0.readerContainer = .text }
            case "lettore.dimensione": b.change { $0.textSizeChangesApplied += 1 }
            case "lettore.segnalibro": b.change { $0.bookmarkCount += 1 }
            case "lettore.sottolineatura": b.change { $0.underlineCount += 1 }
            case "lettore.nota": b.change { $0.noteToCallJumps += 1 }
            case "lettore.uscita": b.change { $0.tourDocumentOpen = false; $0.screen = .home }
            default: break
            }
            b.drain()
        }
        XCTAssertEqual(b.engine.currentStepId, stepId)
    }

    private func firstMentions(_ b: GuideBench) -> [String] {
        b.speaker.played.filter { $0.hasSuffix(prima) }
    }

    /// Il percorso normale con VoiceOver: la forma completa una volta sola, nella prima spiegazione; poi solo le frasi di sempre.
    func testNormalPathNamesTheScrubInFullOnlyInTheFirstExplanation() throws {
        for platform in [GuidePlatform.iphone, .ipad] {
            let b = try GuideBench(platform: platform, voiceOver: true)
            b.engine.start(snapshot: GuideSnapshot())
            walk(b, to: "fine")
            b.drain()
            let played = b.speaker.played
            for id in ["lettore.zeta.istruzione", "lettore.ritorno.istruzione", "lettore.ritorno.conferma",
                       "lettore.dimensione.istruzione", "lettore.segnalibro.istruzione", "lettore.uscita.istruzione",
                       "fine.riepilogo"] {
                XCTAssertTrue(played.contains(id), "\(platform): «\(id)» detta; storia: \(played)")
            }
            XCTAssertEqual(firstMentions(b), [], "\(platform): nessuna versione «per la prima volta»")
        }
    }

    /// La guida ripresa dopo la riapertura dell'app al passo del ritorno: è la prima frase che nomina lo scrub in questa guida,
    /// quindi la forma completa; le frasi dopo tornano a «scrub».
    func testResumeAtTheReturnStepSaysTheFullFormFirst() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.host.obs.readerContainer = .interface
        b.engine.resume(GuideProgress(stepId: "lettore.ritorno", snapshot: GuideSnapshot(), startedAt: Date()))
        b.drain()
        XCTAssertTrue(b.speaker.played.contains("lettore.ritorno.istruzione" + prima), "storia: \(b.speaker.played)")
        XCTAssertFalse(b.speaker.played.contains("lettore.ritorno.istruzione"))
        walk(b, to: "lettore.uscita")
        b.drain()
        XCTAssertTrue(b.speaker.played.contains("lettore.ritorno.conferma"), "dopo la forma completa, solo «scrub»")
        XCTAssertTrue(b.speaker.played.contains("lettore.dimensione.istruzione"))
        XCTAssertTrue(b.speaker.played.contains("lettore.uscita.istruzione"))
        XCTAssertEqual(firstMentions(b), ["lettore.ritorno.istruzione" + prima])
    }

    /// Ripresa al passo del segnalibro e all'uscita: la loro istruzione è la prima che nomina lo scrub.
    func testResumeLaterSaysTheFullFormInThatStepsInstruction() throws {
        for (step, clip) in [("lettore.segnalibro", "lettore.segnalibro.istruzione"),
                             ("lettore.uscita", "lettore.uscita.istruzione"),
                             ("lettore.dimensione", "lettore.dimensione.istruzione")] {
            let b = try GuideBench(platform: .ipad, voiceOver: true)
            b.host.obs.screen = .reader
            b.host.obs.tourDocumentOpen = true
            b.host.obs.readerContainer = .text
            b.engine.resume(GuideProgress(stepId: step, snapshot: GuideSnapshot(), startedAt: Date()))
            b.drain()
            XCTAssertEqual(firstMentions(b), [clip + prima], "ripresa a «\(step)»; storia: \(b.speaker.played)")
        }
    }

    /// Ripresa al passo della nota (che non nomina lo scrub): la forma completa passa all'istruzione dell'uscita.
    func testResumeAtTheNoteStepLeavesTheFullFormToTheExit() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.host.obs.readerContainer = .text
        b.engine.resume(GuideProgress(stepId: "lettore.nota", snapshot: GuideSnapshot(), startedAt: Date()))
        walk(b, to: "lettore.uscita")
        b.drain()
        XCTAssertEqual(firstMentions(b), ["lettore.uscita.istruzione" + prima])
        b.change { $0.tourDocumentOpen = false; $0.screen = .home }
        b.drain()
        XCTAssertTrue(b.speaker.played.contains("fine.riepilogo"), "il riepilogo, dopo, dice solo «scrub»")
    }

    /// La prima spiegazione interrotta due volte da VoiceOver (non arriva in fondo): il promemoria che segue è la prima frase
    /// sentita per intero che nomina lo scrub, e dice la forma completa.
    func testInterruptedFirstExplanationLeavesTheFullFormToTheReminder() throws {
        let b2 = try GuideBench(platform: .iphone, voiceOver: true)
        b2.engine.start(snapshot: GuideSnapshot())
        // Una frase alla volta, fino alla spiegazione dello scrub (che resta in corso).
        var n = 0
        while b2.speaker.currentId != "lettore.zeta.istruzione" && n < 80 {
            n += 1
            if b2.speaker.isPlaying { b2.speaker.finishCurrent(); continue }
            switch b2.engine.currentStepId {
            case "home.importa": b2.change { $0.voiceOverFocusId = "home.importa" }
            case "lettore.scorri": b2.change { $0.readerFocusMoves += 2 }
            default: break
            }
        }
        XCTAssertEqual(b2.engine.currentStepId, "lettore.zeta")
        XCTAssertEqual(b2.speaker.currentId, "lettore.zeta.istruzione")
        b2.engine.handle(.voiceOverActivity)          // fermata: si ridice una volta
        b2.clock.advance(0.05)
        XCTAssertEqual(b2.speaker.currentId, "lettore.zeta.istruzione", "ridetta una volta")
        b2.engine.handle(.voiceOverActivity)          // fermata di nuovo: non si ridice più
        b2.clock.advance(0.05)
        XCTAssertNil(b2.speaker.currentId)
        b2.clock.advance(30)                          // il silenzio: arriva il promemoria
        XCTAssertEqual(b2.speaker.currentId, "lettore.zeta.promemoria" + prima, "storia: \(b2.speaker.played)")
        b2.speaker.finishCurrent()
        b2.clock.advance(45)                          // l'aiuto non nomina lo scrub
        b2.drain()
        b2.change { $0.readerContainer = .interface }
        b2.drain()
        walk(b2, to: "lettore.dimensione")
        b2.drain()
        XCTAssertTrue(b2.speaker.played.contains("lettore.dimensione.istruzione"), "dopo il promemoria completo, solo «scrub»")
        XCTAssertEqual(firstMentions(b2), ["lettore.zeta.promemoria" + prima])
    }

    /// Porta la guida, una frase alla volta, fino alla prima spiegazione dello scrub, che resta in corso.
    private func toFirstExplanation(_ b: GuideBench) {
        var n = 0
        while b.speaker.currentId != "lettore.zeta.istruzione" && n < 80 {
            n += 1
            if b.speaker.isPlaying { b.speaker.finishCurrent(); continue }
            switch b.engine.currentStepId {
            case "home.importa": b.change { $0.voiceOverFocusId = "home.importa" }
            case "lettore.scorri": b.change { $0.readerFocusMoves += 2 }
            default: break
            }
        }
        XCTAssertEqual(b.speaker.currentId, "lettore.zeta.istruzione")
    }

    /// Chi fa lo scrub mentre la guida lo spiega, dopo che il nome è stato detto: la forma completa conta come detta, e le frasi
    /// dopo dicono solo «scrub» (revisione del giro: prima le due frasi dopo ridicevano la forma completa).
    func testDoingTheGestureAfterTheNameCountsAsNamed() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        toFirstExplanation(b)
        // Subito dopo il momento stimato del nome (settima revisione: prima la stima lasciava una finestra di uno-tre secondi).
        b.clock.advance(try nameMoment("lettore.zeta.istruzione") + 0.1)
        b.change { $0.readerContainer = .interface }
        walk(b, to: "lettore.dimensione")
        b.drain()
        XCTAssertTrue(b.speaker.played.contains("lettore.ritorno.istruzione"), "storia: \(b.speaker.played)")
        XCTAssertEqual(firstMentions(b), [])
    }

    /// Chi fa lo scrub nei primi secondi, prima che il nome sia stato detto: la forma completa passa alla frase dopo.
    func testDoingTheGestureBeforeTheNameLeavesTheFullFormToTheNextStep() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        toFirstExplanation(b)
        b.clock.advance(2)
        b.change { $0.readerContainer = .interface }
        walk(b, to: "lettore.dimensione")
        b.drain()
        XCTAssertEqual(firstMentions(b), ["lettore.ritorno.istruzione" + prima], "storia: \(b.speaker.played)")
    }

    /// «Ripeti» dopo una frase sentita nella forma completa la ridice uguale, non nella forma breve.
    func testRepeatKeepsTheFirstMentionForm() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.host.obs.readerContainer = .interface
        b.engine.resume(GuideProgress(stepId: "lettore.ritorno", snapshot: GuideSnapshot(), startedAt: Date()))
        b.drain()
        XCTAssertEqual(firstMentions(b), ["lettore.ritorno.istruzione" + prima])
        b.engine.handle(.repeatRequested)
        b.drain()
        XCTAssertEqual(firstMentions(b), ["lettore.ritorno.istruzione" + prima, "lettore.ritorno.istruzione" + prima],
                       "storia: \(b.speaker.played)")
        XCTAssertFalse(b.speaker.played.contains("lettore.ritorno.istruzione"))
    }

    /// Il momento stimato del nome in una frase (variante iPhone con VoiceOver).
    private func nameMoment(_ clipId: String) throws -> TimeInterval {
        let c = try Copione.bundled()
        let clip = try XCTUnwrap(c.resolve(clipId, for: GuideVariant(platform: .iphone, voiceOver: true)))
        return try XCTUnwrap(GuideEngine.secondsUntilScrubIsNamed(in: clip))
    }

    /// Fermata appena prima del momento stimato del nome: la forma completa non conta ancora come detta.
    func testStoppingJustBeforeTheNameDoesNotCountAsNamed() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: true)
        b.engine.start(snapshot: GuideSnapshot())
        toFirstExplanation(b)
        b.clock.advance(try nameMoment("lettore.zeta.istruzione") - 0.3)
        b.change { $0.readerContainer = .interface }
        walk(b, to: "lettore.dimensione")
        b.drain()
        XCTAssertEqual(firstMentions(b), ["lettore.ritorno.istruzione" + prima], "storia: \(b.speaker.played)")
    }

    /// Quando il nome è detto: il momento MISURATO sull'audio (giro del 19 dicembre 2026, `Audio/momenti_scrub.json`), per ogni frase che
    /// dice la forma completa, su ogni piattaforma con VoiceOver; misurato proprio sul file di adesso (l'impronta), dentro il file, e vicino a
    /// dove il nome sta nel testo (una tabella scambiata si vedrebbe). Nessun momento per un file sparito dal manifesto.
    func testTheMomentTheNameIsSaidIsMeasuredOnTheRealAudio() throws {
        let c = try Copione.bundled()
        let manifest = try XCTUnwrap(GuideAudioLibrary.manifest())
        let moments = try XCTUnwrap(GuideAudioLibrary.scrubMoments(), "manca \(GuideScrubMoments.fileName)")
        let dir = try XCTUnwrap(GuideAudioLibrary.directory)
        var files = Set<String>()
        for platform in GuidePlatform.allCases {
            let v = GuideVariant(platform: platform, voiceOver: true)
            for clip in c.clips {
                guard let r = c.resolve(clip.id, for: v), r.displayText.contains(GuideEngine.scrubFullForm) else { continue }
                files.insert(r.audioFileName)
                let moment = try XCTUnwrap(moments.voci[r.audioFileName], "\(r.audioFileName): il momento del nome non è misurato")
                let data = try Data(contentsOf: dir.appendingPathComponent(r.audioFileName))
                XCTAssertEqual(GuideAudioManifest.fingerprint(of: data), moment.sha256,
                               "\(r.audioFileName): il file è cambiato dopo la misura, va rimisurato")
                let duration = Double(try XCTUnwrap(manifest.voci[r.audioFileName], clip.id).durataMs) / 1000
                let at = try XCTUnwrap(GuideEngine.secondsUntilScrubIsNamed(in: r), clip.id)
                XCTAssertEqual(at, Double(moment.fineScrubMs) / 1000 + GuideEngine.measuredNameMarginSeconds, accuracy: 0.001, clip.id)
                XCTAssertLessThanOrEqual(Double(moment.fineScrubMs) / 1000, duration, "\(clip.id): dentro il file")
                let text = r.displayText
                let upTo = Double(text.distance(from: text.startIndex, to: try XCTUnwrap(text.range(of: GuideEngine.scrubFullForm)).upperBound))
                XCTAssertEqual(Double(moment.fineScrubMs) / 1000, upTo / Double(text.count) * duration, accuracy: 2,
                               "\(clip.id): il momento misurato è lontano da dove il nome sta nel testo")
            }
        }
        XCTAssertGreaterThanOrEqual(files.count, 14, "la prima spiegazione e le frasi .prima")
        XCTAssertEqual(Set(moments.voci.keys), files, "un momento per ogni file con la forma completa, e nessuno di più")
        let short = try XCTUnwrap(c.resolve("lettore.ritorno.istruzione", for: GuideVariant(platform: .iphone, voiceOver: true)))
        XCTAssertNil(GuideEngine.secondsUntilScrubIsNamed(in: short), "la forma breve non conta")
    }

    /// Una frase .prima fermata prima del nome non conta come «sentita»: se poi lo scrub lo nomina per intero un'altra frase (qui il
    /// promemoria), «Ripeti» ridice la prima frase nella forma breve (settima e ottava revisione: col codice di prima la frase
    /// contava come sentita appena partita, e tornava completa).
    func testFirstMentionStoppedBeforeTheNameIsNotRememberedAsHeard() throws {
        let b = try GuideBench(platform: .ipad, voiceOver: true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.host.obs.readerContainer = .interface
        b.engine.resume(GuideProgress(stepId: "lettore.ritorno", snapshot: GuideSnapshot(), startedAt: Date()))
        var n = 0
        while b.speaker.currentId != "lettore.ritorno.istruzione" + prima && n < 10 {
            n += 1
            b.speaker.finishCurrent()
        }
        XCTAssertEqual(b.speaker.currentId, "lettore.ritorno.istruzione" + prima)
        // Fermata due volte da VoiceOver nel primo secondo, prima del nome: la seconda volta non si ridice più.
        b.clock.advance(1)
        b.engine.handle(.voiceOverActivity)
        b.clock.advance(0.05)
        XCTAssertEqual(b.speaker.currentId, "lettore.ritorno.istruzione" + prima, "ridetta una volta")
        b.clock.advance(1)
        b.engine.handle(.voiceOverActivity)
        b.clock.advance(0.05)
        XCTAssertNil(b.speaker.currentId)
        // Il silenzio: il promemoria, nella forma completa (lo scrub non è ancora stato nominato), detto fino in fondo.
        b.clock.advance(30)
        XCTAssertEqual(b.speaker.currentId, "lettore.ritorno.promemoria" + prima, "storia: \(b.speaker.played)")
        b.speaker.finishCurrent()
        // «Ripeti»: l'istruzione, fermata prima del nome, torna nella forma breve.
        b.engine.handle(.repeatRequested)
        b.drain()
        XCTAssertEqual(b.speaker.played.last, "lettore.ritorno.istruzione", "storia: \(b.speaker.played)")
    }

    /// VoiceOver acceso a metà (dopo i passi dei contenitori, che senza VoiceOver non ci sono): l'istruzione rifatta nella variante
    /// con VoiceOver è la prima a nominare lo scrub.
    func testVoiceOverTurnedOnLateUsesTheFullFormAtTheFirstMention() throws {
        let b = try GuideBench(platform: .iphone, voiceOver: false)
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.drain()
        XCTAssertEqual(firstMentions(b), [], "senza VoiceOver lo scrub non si nomina")
        b.engine.handle(.voiceOverChanged(true))
        b.drain()
        XCTAssertEqual(firstMentions(b), ["lettore.dimensione.istruzione" + prima], "storia: \(b.speaker.played)")
    }

    /// Sul Mac e senza VoiceOver non ci sono versioni «per la prima volta»: lo scrub non si nomina.
    func testNoFirstMentionVersionsOnTheMacOrWithoutVoiceOver() throws {
        for (platform, vo) in [(GuidePlatform.mac, true), (.mac, false), (.iphone, false), (.ipad, false)] {
            let b = try GuideBench(platform: platform, voiceOver: vo)
            b.engine.start(snapshot: GuideSnapshot())
            var n = 0
            while b.engine.state == .running && n < 60 {
                n += 1
                b.drain()
                switch b.engine.currentStepId {
                case "lettore.scorri": b.change { $0.readerFocusMoves += 2; $0.readerScrolls += 1 }
                case "lettore.titoli": b.change { $0.readerFocusIsHeading = true; $0.readerFocusMoves += 1 }
                case "lettore.dimensione": b.change { $0.textSizeChangesApplied += 1 }
                case "lettore.segnalibro": b.change { $0.bookmarkCount += 1 }
                case "lettore.sottolineatura": b.change { $0.underlineCount += 1 }
                case "lettore.nota": b.change { $0.noteToCallJumps += 1 }
                case "lettore.uscita": b.change { $0.tourDocumentOpen = false; $0.screen = .home }
                default: b.engine.handle(.listenRequested)
                }
            }
            XCTAssertEqual(firstMentions(b), [], "\(platform) \(vo ? "con" : "senza") VoiceOver")
            XCTAssertTrue(b.speaker.played.contains("fine.riepilogo") || b.host.announcements.contains { $0.contains("Abbiamo finito") },
                          "\(platform) \(vo ? "con" : "senza") VoiceOver: la guida arriva in fondo; storia: \(b.speaker.played)")
        }
    }

    /// La stabilità della voce di una versione `.prima` è quella della sua frase.
    func testFirstMentionVersionsKeepTheStabilityOfTheirClip() {
        XCTAssertEqual(GuideVoiceSettings.stability(forClipId: "fine.riepilogo" + prima),
                       GuideVoiceSettings.stability(forClipId: "fine.riepilogo"))
        XCTAssertEqual(GuideVoiceSettings.stability(forClipId: "lettore.ritorno.conferma" + prima),
                       GuideVoiceSettings.stability(forClipId: "lettore.ritorno.conferma"))
        XCTAssertEqual(GuideVoiceSettings.stability(forClipId: "lettore.zeta.promemoria" + prima),
                       GuideVoiceSettings.stability(forClipId: "lettore.zeta.promemoria"))
    }
}
