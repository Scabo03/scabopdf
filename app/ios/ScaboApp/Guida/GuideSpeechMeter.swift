//
//  GuideSpeechMeter.swift
//  ScaboApp — QUANTO DURA un testo detto da VoiceOver (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026): la guida lascia a VoiceOver il nome dell'elemento, quindi deve sapere quanto ci mette.
//
//  iOS non dice a un'app a che velocità parla VoiceOver. Permette però di sintetizzare un testo in memoria, senza suono, «con la voce,
//  la velocità e le altre impostazioni scelte dalla persona» per la tecnologia assistiva accesa
//  (`AVSpeechUtterance.prefersAssistiveTechnologySettings`, da iOS 14; testo dell'intestazione di Apple). I campioni dicono la durata
//  vera, coi numeri e le abbreviazioni come si leggono, e a qualunque velocità.
//

import AVFoundation

/// Sintetizza i testi in memoria e ne dice la durata. Non suona niente e non tocca la sessione audio.
@MainActor
final class GuideSpeechMeter {

    /// La durata di un testo, in secondi.
    struct Measure: Equatable, Sendable {
        /// Il silenzio prima del primo suono.
        var lead: TimeInterval
        /// Dal primo all'ultimo suono.
        var voiced: TimeInterval
        /// Il silenzio dopo l'ultimo suono.
        var tail: TimeInterval
        /// Dall'inizio dei campioni all'ultimo suono: quanto VoiceOver ci mette a dire il testo.
        var spoken: TimeInterval { lead + voiced }
    }

    private let synthesizer = AVSpeechSynthesizer()

    /// Carica la voce prima che serva (la prima sintesi ci mette mezzo secondo, le altre qualche centesimo).
    func prepare() { measure("Guida") { _ in } }

    /// Misura `text`; `completion` arriva sul filo principale, con `nil` se il sistema non dà campioni.
    func measure(_ text: String, completion: @escaping @MainActor (Measure?) -> Void) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.prefersAssistiveTechnologySettings = true
        let samples = Samples()
        synthesizer.write(utterance) { buffer in
            guard let result = samples.add(buffer) else { return }
            DispatchQueue.main.async { MainActor.assumeIsolated { completion(result.measure) } }
        }
    }

    /// I campioni arrivano a pezzi, su un filo del sistema; l'ultimo pezzo è vuoto.
    private final class Samples: @unchecked Sendable {
        private let lock = NSLock()
        private var rate: Double = 0
        private var total = 0
        private var first: Int?
        private var last = 0
        private var done = false

        struct Result: Sendable { var measure: Measure? }

        /// `nil` finché il testo non è finito.
        func add(_ buffer: AVAudioBuffer) -> Result? {
            lock.lock()
            defer { lock.unlock() }
            guard !done else { return nil }
            guard let pcm = buffer as? AVAudioPCMBuffer, pcm.frameLength > 0 else {
                done = true
                guard rate > 0, let first else { return Result(measure: nil) }
                return Result(measure: Measure(lead: Double(first) / rate, voiced: Double(last - first) / rate,
                                               tail: Double(total - last) / rate))
            }
            rate = pcm.format.sampleRate
            let count = Int(pcm.frameLength)
            for i in 0..<count where Self.isAudible(pcm, i) {
                if first == nil { first = total + i }
                last = total + i
            }
            total += count
            return nil
        }

        /// Un campione oltre 0,005, dove 1 è il massimo (circa -46 dB): i silenzi della sintesi sono zero o quasi.
        private static func isAudible(_ pcm: AVAudioPCMBuffer, _ i: Int) -> Bool {
            let stride = pcm.stride
            if let f = pcm.floatChannelData { return abs(f[0][i * stride]) > 0.005 }
            if let s = pcm.int16ChannelData { return abs(Int(s[0][i * stride])) > 164 }
            if let l = pcm.int32ChannelData { return abs(Int(l[0][i * stride])) > 10_737_418 }
            return true
        }
    }
}
