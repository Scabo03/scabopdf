//
//  GuideSpeechMeterTests.swift
//  ScaboAppTests — la durata di un testo sintetizzato in memoria (`GuideSpeechMeter`, decisione 47). A VoiceOver spento la sintesi usa la
//  voce di serie: qui si prova che i conti tornano. Quanto la misura somiglia al parlato di VoiceOver lo dicono le prove d'interfaccia
//  (`GuideVoiceOverUITests`).
//

import AVFoundation
import XCTest
@testable import ScaboApp

@MainActor
final class GuideSpeechMeterTests: XCTestCase {

    private let sentence = "Il mulino sta sulla riva del fiume, e la ruota gira anche di notte. "

    /// Le durate dei testi, chieste ogni `gap` secondi, col numero di risposte arrivate per ciascuno.
    private func measure(_ texts: [String], gap: TimeInterval = 0,
                         with other: GuideSpeechMeter? = nil) -> [(measure: GuideSpeechMeter.Measure?, answers: Int)] {
        let meter = other ?? GuideSpeechMeter()
        var results = texts.map { _ in (measure: GuideSpeechMeter.Measure?.none, answers: 0) }
        let done = expectation(description: "tutte le durate")
        done.expectedFulfillmentCount = texts.count
        for (i, text) in texts.enumerated() {
            if i > 0 && gap > 0 { RunLoop.main.run(until: Date(timeIntervalSinceNow: gap)) }
            meter.measure(text) { measure in
                results[i] = (measure, results[i].answers + 1)
                done.fulfill()
            }
        }
        wait(for: [done], timeout: 60)
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.3))   // una seconda risposta arriverebbe adesso
        return results
    }

    /// Quanto dura la sintesi di un testo, silenzi compresi, contata qui senza il misuratore.
    private func wholeLength(_ text: String) -> TimeInterval {
        final class Count: NSObject, AVSpeechSynthesizerDelegate, @unchecked Sendable {
            let done: XCTestExpectation
            var seconds = 0.0
            init(_ done: XCTestExpectation) { self.done = done }
            func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { done.fulfill() }
        }
        let count = Count(expectation(description: "fine della sintesi"))
        let synthesizer = AVSpeechSynthesizer()
        synthesizer.delegate = count
        let utterance = AVSpeechUtterance(string: text)
        utterance.prefersAssistiveTechnologySettings = true
        synthesizer.write(utterance) {
            if let pcm = $0 as? AVAudioPCMBuffer { count.seconds += Double(pcm.frameLength) / pcm.format.sampleRate }
        }
        wait(for: [count.done], timeout: 60)
        return count.seconds
    }

    func testTheMeasure_isTheWholeText_soundAndSilence() throws {
        // La sintesi consegna un testo lungo in più parti: fermarsi alla prima dimezzava la durata, e la guida tagliava il paragrafo che
        // aveva chiesto di ascoltare.
        for text in [sentence, String(repeating: sentence, count: 12)] {
            let length = wholeLength(text)
            let result = measure([text])[0]
            let measure = try XCTUnwrap(result.measure)
            XCTAssertEqual(result.answers, 1, "una risposta sola")
            XCTAssertEqual(measure.spoken + measure.silence, length, accuracy: 0.05, "\(text.count) caratteri")
            XCTAssertGreaterThan(measure.spoken, length - 1.5, "in fondo c'è solo il silenzio dopo l'ultima parola")
            XCTAssertGreaterThan(measure.silence, 0.02, "che la voce lascia sempre")
            XCTAssertLessThan(Double(text.count) / measure.spoken, 30, "a una velocità da persona")
        }
    }

    func testTextsAskedTogetherOrOverlapping_keepTheirOwnDurations() throws {
        // Due sintesi insieme si mescolano i campioni: la prima usciva sbagliata quasi sempre, se la seconda partiva pochi centesimi dopo.
        let texts = [String(repeating: sentence, count: 3), "Sì", sentence, String(repeating: sentence, count: 6)]
        let alone = try texts.map { try XCTUnwrap(measure([$0])[0].measure) }
        for gap in [0, 0.02, 0.06, 0.11] {
            let results = measure(texts, gap: gap)
            for (i, result) in results.enumerated() {
                XCTAssertEqual(try XCTUnwrap(result.measure).spoken, alone[i].spoken, accuracy: 0.05, "testo \(i), a \(gap) s")
                XCTAssertEqual(result.answers, 1)
            }
        }
    }

    func testASynthesisThatDoesNotEnd_isGivenUp_andDoesNotBlockTheNext() {
        // Col tempo a zero nessuna sintesi arriva in fondo: ogni testo riceve la sua risposta, una sola, e si passa al prossimo. La fine
        // vera, che arriva dopo, non conta.
        let results = measure([sentence, "Il mulino", sentence], with: GuideSpeechMeter(timeout: 0))
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 2))
        XCTAssertEqual(results.map(\.answers), [1, 1, 1])
        XCTAssertTrue(results.allSatisfy { $0.measure == nil })
    }

    func testATextWithNothingToSay_hasNoDuration_andDoesNotBlockTheNext() {
        let results = measure(["\u{2060}", "Il mulino"])
        XCTAssertNil(results[0].measure)
        XCTAssertEqual(results[0].answers, 1, "ma la risposta arriva: il cancello non la aspetta invano")
        XCTAssertNotNil(results[1].measure)
    }
}
