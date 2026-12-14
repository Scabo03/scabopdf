//
//  GuideEngineLateStopTests.swift
//  ScaboGuideTests — il motore con una voce che dà la fine della fermata PIÙ TARDI (come faceva la voce vera con la sua
//  dissolvenza di 70 ms, prima della correzione). Scenari trovati dalla revisione indipendente del giro «tutorial guidato con
//  voce» (14 dicembre 2026): con la fine in ritardo il motore rimetteva in coda frasi già fermate e le diceva due o tre volte.
//  Qui le asserzioni dicono che cosa deve succedere.
//

import XCTest
@testable import ScaboGuide

/// La voce finta con la fine della fermata in ritardo: `stop()` non chiama la fine; la chiama `flushStops()`.
final class LateStopSpeaker: GuideSpeaker {
    var played: [String] = []
    private var current: (id: String, done: (Bool) -> Void)?
    private var pendingStops: [() -> Void] = []
    private var stopping = false
    var isPlaying: Bool { current != nil }
    var currentId: String? { stopping ? nil : current?.id }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        if let c = current { current = nil; stopping = false; c.done(false) }
        played.append(clip.clipId)
        current = (clip.clipId, finished)
    }

    func stop() {
        guard let c = current, !stopping else { return }
        stopping = true
        pendingStops.append { [weak self] in
            guard let self, let cur = self.current, cur.id == c.id else { return }
            self.current = nil
            self.stopping = false
            cur.done(false)
        }
    }

    /// La dissolvenza finisce: arrivano le fini delle fermate.
    func flushStops() {
        let s = pendingStops
        pendingStops = []
        s.forEach { $0() }
    }

    func finishCurrent() {
        guard let c = current, !stopping else { return }
        current = nil
        c.done(true)
    }
}

@MainActor
final class GuideEngineLateStopTests: XCTestCase {

    private struct Bench {
        let host: FakeHost
        let speaker: LateStopSpeaker
        let engine: GuideEngine
    }

    private func bench(platform: GuidePlatform = .ipad, voiceOver: Bool = true) throws -> Bench {
        let host = FakeHost(platform: platform, voiceOver: voiceOver)
        let speaker = LateStopSpeaker()
        let engine = GuideEngine(copione: try Copione.bundled(), platform: platform, voiceOver: voiceOver, host: host,
                                 speaker: speaker, gate: FakeGate(), clock: FakeClock())
        host.engine = engine
        return Bench(host: host, speaker: speaker, engine: engine)
    }

    private func drain(_ s: LateStopSpeaker) {
        var n = 0
        while s.isPlaying && n < 60 { s.flushStops(); s.finishCurrent(); n += 1 }
    }

    private func walk(_ b: Bench, to stepId: String) {
        drain(b.speaker)
        var n = 0
        while b.engine.currentStepId != stepId && n < 30 {
            n += 1
            switch b.engine.currentStepId {
            case "home.importa": b.host.obs.voiceOverFocusId = "home.importa"
            case "lettore.scorri": b.host.obs.readerFocusMoves += 2
            case "lettore.zeta": b.host.obs.readerContainer = .interface
            case "lettore.ritorno": b.host.obs.readerContainer = .text
            default: break
            }
            b.engine.handle(.stateChanged)
            drain(b.speaker)
        }
        XCTAssertEqual(b.engine.currentStepId, stepId)
    }

    /// «Ripeti» due volte mentre l'istruzione parla: l'istruzione riparte una volta sola.
    func testRepeatWhileSpeakingSaysTheInstructionOnceMore() throws {
        let b = try bench()
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        let mark = b.speaker.played.count
        b.engine.handle(.repeatRequested)
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.istruzione")
        b.engine.handle(.repeatRequested)
        b.speaker.flushStops()
        drain(b.speaker)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)),
                       ["lettore.dimensione.istruzione", "lettore.dimensione.istruzione"])
    }

    /// Una finestra inattesa mentre l'istruzione parla: l'avviso, senza ridire prima l'istruzione.
    func testUnexpectedWindowWhileSpeakingSaysTheNoticeOnly() throws {
        let b = try bench()
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        let mark = b.speaker.played.count
        b.engine.handle(.repeatRequested)
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        b.speaker.flushStops()
        drain(b.speaker)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)),
                       ["lettore.dimensione.istruzione", GuideFlows.Clips.otherWindow])
    }

    /// VoiceOver spento mentre l'istruzione parla: l'avviso e l'istruzione della variante nuova, una volta.
    func testVoiceOverOffWhileSpeaking() throws {
        let b = try bench()
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        let mark = b.speaker.played.count
        b.engine.handle(.repeatRequested)
        b.engine.handle(.voiceOverChanged(false))
        b.speaker.flushStops()
        drain(b.speaker)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)),
                       ["lettore.dimensione.istruzione", GuideFlows.Clips.voiceOverOff, "lettore.dimensione.istruzione"])
    }

    /// Mac con VoiceOver: «Ascolta» premuto mentre la guida parla (prima l'attività del pulsante, poi l'ascolto): la frase
    /// riparte da capo una volta sola.
    func testMacListenWhileSpeakingRestartsOnce() throws {
        let b = try bench(platform: .mac, voiceOver: true)
        b.host.obs.screen = .reader
        b.host.obs.tourDocumentOpen = true
        b.engine.resume(GuideProgress(stepId: "lettore.scorri", snapshot: GuideSnapshot(), startedAt: Date()))
        b.engine.handle(.listenRequested)
        while b.speaker.isPlaying && b.speaker.currentId != "lettore.scorri.istruzione" { b.speaker.finishCurrent() }
        XCTAssertEqual(b.speaker.currentId, "lettore.scorri.istruzione")
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverActivity)
        b.engine.handle(.listenRequested)
        b.speaker.flushStops()
        drain(b.speaker)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), ["lettore.scorri.istruzione"], "una volta sola, da capo")
    }

    /// Il tocco magico durante la frase d'uscita: la guida finisce (prima restava «in chiusura» per sempre).
    func testMagicTapDuringTheExitSentenceEndsTheTour() throws {
        let b = try bench()
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.engine.exit(choices: .restoreAll)
        XCTAssertEqual(b.speaker.currentId, GuideFlows.Clips.exit)
        b.engine.handle(.magicTap)
        b.speaker.flushStops()
        drain(b.speaker)
        XCTAssertEqual(b.engine.state, .finished)
        XCTAssertEqual(b.host.ended, 1)
    }

    /// Fine di un'interruzione con una finestra inattesa aperta: «Riprendiamo», ma l'istruzione no (sarebbe fuori posto).
    func testInterruptionEndWithAGuardDoesNotSayTheInstruction() throws {
        let b = try bench()
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.host.obs.screen = .modal("bookmarksWindow")
        b.engine.handle(.stateChanged)
        drain(b.speaker)
        let mark = b.speaker.played.count
        b.engine.handle(.interruption(began: true))
        b.engine.handle(.interruption(began: false))
        drain(b.speaker)
        XCTAssertEqual(Array(b.speaker.played.dropFirst(mark)), [GuideFlows.Clips.resume])
    }

    /// VoiceOver cambiato a passo già fatto (mentre parla la conferma): niente istruzione del passo fatto.
    func testVoiceOverChangeAfterTheStepIsDoneDoesNotSayItsInstruction() throws {
        let b = try bench()
        b.engine.start(snapshot: GuideSnapshot())
        walk(b, to: "lettore.dimensione")
        b.host.obs.textSizeChangesApplied += 1
        b.engine.handle(.stateChanged)
        XCTAssertEqual(b.speaker.currentId, "lettore.dimensione.conferma")
        let mark = b.speaker.played.count
        b.engine.handle(.voiceOverChanged(false))
        b.speaker.flushStops()
        drain(b.speaker)
        let after = Array(b.speaker.played.dropFirst(mark))
        XCTAssertFalse(after.contains("lettore.dimensione.istruzione"), "\(after)")
        XCTAssertEqual(after.first, GuideFlows.Clips.voiceOverOff)
    }
}
