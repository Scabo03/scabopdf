//
//  GuideFakes.swift
//  ScaboGuideTests — l'ospite, la voce, il cancello e l'orologio finti delle prove del motore.
//

import Foundation
@testable import ScaboGuide

final class FakeHost: GuideHost {
    var platform: GuidePlatform
    var isVoiceOverRunning: Bool
    var obs = GuideObservation()
    var performed: [GuideHostAction] = []
    var captions: [String] = []
    var announcements: [String] = []
    var applied: [GuideFinalChoices] = []
    var appliedSnapshots: [GuideSnapshot] = []
    var ended = 0
    var saved: [GuideProgress?] = []
    /// Se vero, l'azione d'importazione e d'apertura riesce subito aprendo il lettore sul documento della guida.
    var autoOpenReader = true
    weak var engine: GuideEngine?

    init(platform: GuidePlatform = .ipad, voiceOver: Bool = true) {
        self.platform = platform
        self.isVoiceOverRunning = voiceOver
        obs.screen = .home
    }

    func observe() -> GuideObservation { obs }

    func perform(_ action: GuideHostAction) {
        performed.append(action)
        switch action {
        case .importTourDocument, .openTourDocument:
            guard autoOpenReader else { return }
            obs.screen = .reader
            obs.tourDocumentOpen = true
            obs.readerContainer = .text
            obs.readerFocusIndex = 0
            engine?.hostActionFinished(action, success: true)
        case .showFinalChoices:
            break
        }
    }

    func showCaption(_ text: String, clipId: String) { captions.append(clipId) }
    func announceForTurn(_ text: String) { announcements.append(text) }
    func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot) {
        applied.append(choices)
        appliedSnapshots.append(snapshot)
    }
    func tourDidEnd() { ended += 1 }
    var turnsEnded = 0
    func turnEnded() { turnsEnded += 1 }
    func saveProgress(_ progress: GuideProgress?) { saved.append(progress) }
}

/// La voce finta: tiene la frase in corso finché la prova non la fa finire (`finishCurrent`) o il motore non la ferma.
final class FakeSpeaker: GuideSpeaker {
    var played: [String] = []
    var stops = 0
    private var current: (id: String, done: (Bool) -> Void)?
    var isPlaying: Bool { current != nil }
    var currentId: String? { current?.id }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        played.append(clip.clipId)
        current = (clip.clipId, finished)
    }

    func stop() {
        guard let c = current else { return }
        stops += 1
        current = nil
        c.done(false)
    }

    /// La frase in corso arriva in fondo.
    func finishCurrent() {
        guard let c = current else { return }
        current = nil
        c.done(true)
    }
}

/// Il cancello finto: apre subito (VoiceOver zitto) o aspetta che la prova lo apra.
final class FakeGate: GuideVoiceOverGate {
    var automatic = true
    private var waiting: (() -> Void)?
    var waits = 0
    var isWaiting: Bool { waiting != nil }

    func whenQuiet(_ ready: @escaping () -> Void) {
        waits += 1
        if automatic { ready() } else { waiting = ready }
    }

    func cancel() { waiting = nil }

    func open() {
        let w = waiting
        waiting = nil
        w?()
    }
}

/// L'orologio finto: il tempo avanza solo quando la prova lo dice.
final class FakeClock: GuideClock {
    var now: TimeInterval = 1000
    private var timers: [(at: TimeInterval, timer: T, block: () -> Void)] = []

    nonisolated final class T: GuideTimer {
        var cancelled = false
        func cancel() { cancelled = true }
    }

    @discardableResult
    func schedule(after seconds: TimeInterval, _ block: @escaping () -> Void) -> GuideTimer {
        let t = T()
        timers.append((now + seconds, t, block))
        return t
    }

    func advance(_ seconds: TimeInterval) {
        let target = now + seconds
        while let i = timers.indices.filter({ timers[$0].at <= target && !timers[$0].timer.cancelled })
                .min(by: { timers[$0].at < timers[$1].at }) {
            let item = timers.remove(at: i)
            now = item.at
            item.block()
        }
        now = target
        timers.removeAll { $0.timer.cancelled }
    }
}

/// Il banco di prova: copione vero, percorso vero, ospite e servizi finti.
@MainActor
final class GuideBench {
    let host: FakeHost
    let speaker = FakeSpeaker()
    let gate = FakeGate()
    let clock = FakeClock()
    let engine: GuideEngine

    init(platform: GuidePlatform = .ipad, voiceOver: Bool = true) throws {
        host = FakeHost(platform: platform, voiceOver: voiceOver)
        engine = GuideEngine(copione: try Copione.bundled(), platform: platform, voiceOver: voiceOver, host: host,
                             speaker: speaker, gate: gate, clock: clock)
        host.engine = engine
    }

    /// Fa finire la frase in corso e tutte quelle in coda finché la guida non tace.
    func drain(max: Int = 50) {
        var n = 0
        while speaker.isPlaying && n < max {
            speaker.finishCurrent()
            n += 1
        }
    }

    /// Cambia lo stato vero e lo dice al motore.
    func change(_ edit: (inout GuideObservation) -> Void) {
        edit(&host.obs)
        engine.handle(.stateChanged)
    }
}
