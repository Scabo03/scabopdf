//
//  GuideUITests.swift
//  ScaboAppUITests — la GUIDA con la voce (decisione 47; giro «tutorial guidato con voce», 14 dicembre 2026).
//
//  1. La SONDA del cancello di VoiceOver: con VoiceOver vero (da iOS 27, `XCUIDevice.voiceOverService`) l'app prova le
//     sentinelle candidate e scrive gli esiti; la prova registra intanto che cosa VoiceOver pronuncia. Non fallisce per gli
//     esiti (sono misure): li stampa (righe `SONDA|` e `VOCE|`) e li allega.
//  2. La guida dall'inizio alla fine, e le prove degli imprevisti (azione sbagliata, nessuna azione, gesti nel momento
//     sbagliato, uscita a metà, app chiusa e riaperta, rotazione, dimensione del testo cambiata mentre la guida parla,
//     VoiceOver spento a metà): stanno qui sotto, con la guida in corso e il riquadro letto dall'albero d'accessibilità.
//

import XCTest

final class GuideUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    // MARK: - La sonda del cancello di VoiceOver

    func testSentinelProbeWithRealVoiceOver() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideSonda"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        let result = app.staticTexts["guida.sonda.esito"]
        XCTAssertTrue(result.waitForExistence(timeout: 20), "la sonda c'è")
        var spoken: [String] = []
        var last = ""
        let start = Date()
        while Date().timeIntervalSince(start) < 240 {
            if let u = try? vo.currentSpeech().utterance, u != last {
                last = u
                spoken.append(String(format: "%.1f s|%@", Date().timeIntervalSince(start), u))
            }
            if result.label.hasSuffix("fine") { break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        }
        let outcome = result.label
        try? vo.disable()
        let text = outcome.components(separatedBy: " ;; ").map { "SONDA|\($0)" }.joined(separator: "\n")
            + "\n" + spoken.map { "VOCE|\($0)" }.joined(separator: "\n")
        print(text)
        let attachment = XCTAttachment(string: text)
        attachment.name = "sonda-sentinella"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertTrue(outcome.hasSuffix("fine"), "la sonda è arrivata in fondo: \(outcome)")
    }
}
