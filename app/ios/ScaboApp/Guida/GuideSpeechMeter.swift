//
//  GuideSpeechMeter.swift
//  ScaboApp — QUANTO DURA un testo detto da VoiceOver (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026): la guida lascia a VoiceOver il nome dell'elemento, quindi deve sapere quanto ci mette.
//
//  iOS non dice a un'app a che velocità parla VoiceOver. Permette però di sintetizzare un testo in memoria, senza suono, con la voce,
//  la velocità e le altre impostazioni scelte dalla persona per la tecnologia assistiva accesa
//  (`AVSpeechUtterance.prefersAssistiveTechnologySettings`, da iOS 14, secondo l'intestazione di Apple). I campioni dicono la durata
//  vera, coi numeri e le abbreviazioni come si leggono, e a qualunque velocità.
//
//  Misurato con VoiceOver vero nel simulatore dell'iPad (iOS 27, sonda `GuideSilencerProbe.runVoice`, 15 dicembre 2026), sette testi da
//  5 a 179 caratteri, due volte ciascuno: VoiceOver finisce dopo la durata calcolata di 43 ms (mediana) alla velocità di serie, 61 all'82
//  per cento, 198 al 31 per cento; una quarantina sono la conferma con cui si misura. La sintesi ci mette 30-110 ms (mezzo secondo la
//  prima volta) e non cambia il parlato di VoiceOver. Una voce che VoiceOver ha e le app no potrebbe durare diversamente: per questo il
//  cancello aggiunge un margine in proporzione.
//

import AVFoundation

/// Sintetizza i testi in memoria e ne dice la durata. Non suona niente e non tocca la sessione audio.
@MainActor
final class GuideSpeechMeter {

    /// La durata di un testo, in secondi.
    struct Measure: Equatable, Sendable {
        /// Dall'inizio all'ultimo suono: quanto VoiceOver ci mette a dire il testo.
        var spoken: TimeInterval
        /// Il silenzio che la voce lascia dopo, più lungo a voce lenta: VoiceOver ne aggiunge altrettanto prima del ruolo.
        var silence: TimeInterval
    }

    private var synthesizer = AVSpeechSynthesizer()
    /// I testi che aspettano il loro turno: due sintesi insieme si mescolano i campioni (trovato dalla revisione del giro).
    private var waiting: [(text: String, completion: @MainActor (Measure?) -> Void)] = []
    /// Il numero della sintesi in corso; `nil` se non ce n'è.
    private var current: Int?
    private var started = 0
    /// La fine della sintesi in corso: il sintetizzatore la tiene con un riferimento debole.
    private var ending: Ending?
    /// Dopo quanto si abbandona una sintesi che non finisce (i testi più lunghi della guida ci mettono un secondo).
    private let timeout: TimeInterval

    init(timeout: TimeInterval = 10) { self.timeout = timeout }

    /// Carica la voce prima che serva (la prima sintesi ci mette mezzo secondo, le altre qualche centesimo).
    func prepare() { measure("Guida") { _ in } }

    /// Misura `text`; `completion` arriva sul filo principale, con `nil` se il sistema non dà campioni.
    func measure(_ text: String, completion: @escaping @MainActor (Measure?) -> Void) {
        waiting.append((text, completion))
        if current == nil { next() }
    }

    private func next() {
        guard !waiting.isEmpty else { return }
        let (text, completion) = waiting.removeFirst()
        started += 1
        let number = started
        current = number
        let finish: @MainActor @Sendable (Measure?) -> Void = { [weak self] measure in
            guard let self, self.current == number else { return }   // già finita, o abbandonata
            self.current = nil
            completion(measure)
            if self.current == nil { self.next() }
        }
        let samples = Samples()
        let ending = Ending { isComplete in
            let measure = isComplete ? samples.measure : nil
            DispatchQueue.main.async { MainActor.assumeIsolated { finish(measure) } }
        }
        self.ending = ending
        let utterance = AVSpeechUtterance(string: text)
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.delegate = ending
        synthesizer.write(utterance) { samples.add($0) }
        DispatchQueue.main.asyncAfter(deadline: .now() + timeout) { [weak self] in
            guard let self, self.current == number else { return }
            // Il sistema non risponde: si continua con un sintetizzatore nuovo, se no nessuna durata arriverebbe più.
            self.synthesizer = AVSpeechSynthesizer()
            finish(nil)
        }
    }

    /// La fine di una sintesi. Un testo lungo arriva in più parti, e ognuna si chiude con un pezzo vuoto (misurato: 408 caratteri, due
    /// parti uguali): il pezzo vuoto non dice che il testo è finito, il delegato sì.
    private nonisolated final class Ending: NSObject, AVSpeechSynthesizerDelegate, Sendable {
        private let done: @Sendable (_ isComplete: Bool) -> Void
        init(_ done: @escaping @Sendable (Bool) -> Void) { self.done = done }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { done(true) }
        func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) { done(false) }
    }

    /// I campioni di un testo, che arrivano a pezzi su un filo del sistema.
    private nonisolated final class Samples: @unchecked Sendable {
        private let lock = NSLock()
        private var rate: Double = 0
        private var total = 0
        private var last: Int?

        func add(_ buffer: AVAudioBuffer) {
            guard let pcm = buffer as? AVAudioPCMBuffer, pcm.frameLength > 0 else { return }
            lock.withLock {
                rate = pcm.format.sampleRate
                let count = Int(pcm.frameLength)
                if let i = (0..<count).last(where: { Self.isAudible(pcm, $0) }) { last = total + i }
                total += count
            }
        }

        /// La durata di ciò che è arrivato finora; `nil` se non si è sentito niente.
        var measure: Measure? {
            lock.withLock {
                guard rate > 0, let last else { return nil }
                return Measure(spoken: Double(last + 1) / rate, silence: Double(total - last - 1) / rate)
            }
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
