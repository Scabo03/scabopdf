//
//  AtmosphereUITests.swift
//  ScaboAppUITests
//
//  L'aspetto nuovo dall'esterno (decisioni 48 e 49): le voci delle Impostazioni si trovano, si scelgono e restano; la Home decorata
//  passa l'audit d'accessibilità di sistema in ogni tema; le decorazioni non aggiungono né tolgono niente a ciò che VoiceOver trova.
//

import XCTest

final class AtmosphereUITests: XCTestCase {

    override func setUpWithError() throws {
        try super.setUpWithError()
        continueAfterFailure = true
        if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
    }

    override func tearDownWithError() throws {
        XCUIDevice.shared.orientation = .portrait
        try super.tearDownWithError()
    }

    private func launch(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-uiTestSeedHomeOrder", "-scabo.guida.proposta", "1"] + arguments
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        return app
    }

    private func option(_ app: XCUIApplication, _ axis: String, _ row: Int) -> XCUIElement {
        app.descendants(matching: .any)["aspetto.\(axis).\(row)"].firstMatch
    }

    private func reveal(_ app: XCUIApplication, _ element: XCUIElement) {
        var swipes = 0
        while !(element.exists && element.isHittable), swipes < 8 { app.swipeUp(velocity: .slow); swipes += 1 }
        XCTAssertTrue(element.isHittable, "si raggiunge scorrendo")
    }

    private func audit(_ app: XCUIApplication, _ screen: String, decorations: Bool = true) throws {
        let rule = SystemAuditRule(app: app, screen: screen, decorations: decorations)
        try app.performAccessibilityAudit { issue in
            if rule.accept(issue) { return true }
            print("AUDIT «\(screen)» RILIEVO: \(issue.compactDescription) — \(issue.detailedDescription) — «\(issue.element?.label ?? "?")» "
                + "\(issue.element.map { "\($0.frame)" } ?? "?")")
            return false
        }
    }

    /// Le domande si trovano, una scelta per volta, e la scelta resta alla riapertura dell'app.
    func testNewSettings_areReachable_choosable_andRemembered() throws {
        let app = launch()
        XCTAssertTrue(app.tapTab("Impostazioni"))
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        for (axis, before, row) in [("atmosphere", 0, 1), ("decorations", 0, 1), ("buttons", 0, 1), ("brightness", 1, 2)] {
            let target = option(app, axis, row)
            reveal(app, target)
            XCTAssertTrue(option(app, axis, before).isSelected, "\(axis): si parte da qui")
            target.tap()
            XCTAssertTrue(target.waitForExistence(timeout: 3))
            XCTAssertTrue(target.isSelected, "\(axis): la scelta nuova è selezionata")
            XCTAssertFalse(option(app, axis, before).isSelected, "\(axis): quella di prima non lo è più")
        }
        try audit(app, "Impostazioni, aspetto")
        app.terminate()

        // Senza il seme: il seme riporta le scelte ai valori iniziali, per le altre prove. `-uiTestSenzaSeme` non semina niente:
        // tiene lontana la domanda della ripresa della guida, che le prove della guida girate prima nella suite possono aver
        // lasciato a metà e che coprirebbe le schede.
        let again = XCUIApplication()
        again.launchArguments = ["-scabo.guida.proposta", "1", "-uiTestSenzaSeme", "1"]
        again.launch()
        XCTAssertTrue(again.waitForScreen("ScaboPDF", timeout: 30), "la Home ricompare")
        XCTAssertTrue(again.tapTab("Impostazioni"))
        XCTAssertTrue(again.waitForScreen("Impostazioni"))
        for (axis, row) in [("atmosphere", 1), ("decorations", 1), ("buttons", 1), ("brightness", 2)] {
            let target = option(again, axis, row)
            reveal(again, target)
            XCTAssertTrue(target.isSelected, "\(axis): ricordata")
        }
        // Si rimettono le scelte iniziali del tema: le prove che seguono trovano l'app come l'ha chi la apre.
        for (axis, row) in [("brightness", 1), ("buttons", 0), ("decorations", 0), ("atmosphere", 0)] {
            let target = option(again, axis, row)
            var swipes = 0
            while !(target.exists && target.isHittable), swipes < 8 { again.swipeDown(velocity: .slow); swipes += 1 }
            target.tap()
            XCTAssertTrue(target.isSelected, axis)
        }
    }

    /// «Apri le impostazioni di iOS» le apre davvero, e il cammino scritto nella spiegazione esiste, coi nomi che la spiegazione gli dà:
    /// dall'elenco principale, Accessibilità, «Schermo e dimensioni testo», «Filtri colore». Non accende niente. In quale pagina si aprono le
    /// Impostazioni lo decide il sistema: se non è l'elenco principale si torna indietro, come dice la spiegazione.
    func testSettings_systemSettingsRow_leadsToTheColourFilters() throws {
        let app = launch()
        XCTAssertTrue(app.tapTab("Impostazioni"))
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        let row = app.descendants(matching: .any).matching(NSPredicate(format: "label == %@", "Apri le impostazioni di iOS")).firstMatch
        reveal(app, row)
        row.tap()
        let system = XCUIApplication(bundleIdentifier: "com.apple.Preferences")
        defer { system.terminate() }
        XCTAssertTrue(system.wait(for: .runningForeground, timeout: 20), "si aprono le Impostazioni di iOS")
        sleep(3)   // il salto alla pagina scelta dal sistema arriva dopo l'elenco, e porterebbe via la pagina aperta nel frattempo
        print("IMPOSTAZIONI DI iOS|si aprono a «\(system.navigationBars.allElementsBoundByIndex.map(\.identifier).joined(separator: "», «"))»")
        // Fino a iOS 26 la stessa voce si legge anche «Schermo e dimensioni del testo».
        let textSize = "Schermo e dimensioni testo"
        func named(_ name: String) -> XCUIElement {
            let names = name == textSize ? [name, "Schermo e dimensioni del testo"] : [name]
            return system.buttons.matching(NSPredicate(format: "label IN %@ OR label BEGINSWITH %@", names, name + ",")).firstMatch
        }
        var steps = 0
        while !named("Accessibilità").waitForExistence(timeout: 5), steps < 3 {
            system.navigationBars.buttons.firstMatch.tap()
            steps += 1
        }
        for (name, next) in [("Accessibilità", textSize), (textSize, "Filtri colore")] {
            let row = named(name)
            var swipes = 0
            while !row.isHittable, swipes < 8 { system.swipeUp(velocity: .slow); swipes += 1 }
            row.tap()
            swipes = 0
            // Su iPad l'elenco principale resta di fianco: si scorre la pagina, non l'elenco.
            let page = system.coordinate(withNormalizedOffset: CGVector(dx: 0.7, dy: 0.7))
            while !named(next).waitForExistence(timeout: 3), swipes < 8 {
                page.press(forDuration: 0.05, thenDragTo: page.withOffset(CGVector(dx: 0, dy: -250)))
                swipes += 1
            }
            let found = named(next).exists
            print("IMPOSTAZIONI DI iOS|da «\(name)» a «\(found ? named(next).label : "niente")»")
            if !found { print("GERARCHIA delle Impostazioni di iOS dopo «\(name)»:\n\(system.debugDescription)") }
            XCTAssertTrue(found, "da «\(name)» si arriva a «\(next)»")
            if ProcessInfo.processInfo.operatingSystemVersion.majorVersion >= 27, found {
                XCTAssertEqual(named(next).label.components(separatedBy: ",")[0], next, "col nome che la spiegazione gli dà")
            }
        }
    }

    /// L'audit di sistema (contrasto, aree da toccare, testo tagliato, elementi senza nome) sulla Home decorata, tema per tema.
    func testHome_passesTheSystemAudit_inEveryTheme() throws { try auditEveryTheme("elettrico") }

    /// Lo stesso con l'Ambra: oro e arancio sono i toni più a rischio.
    func testHome_passesTheSystemAudit_inEveryTheme_amber() throws { try auditEveryTheme("ambra") }

    /// Lo stesso con l'Acido: il verde acido e il lime abbagliano facilmente.
    func testHome_passesTheSystemAudit_inEveryTheme_acid() throws { try auditEveryTheme("acido") }

    private func auditEveryTheme(_ atmosphere: String) throws {
        let themes: [(String, [String])] = [
            // «Segui il sistema», col simulatore chiaro: la famiglia Bruma, che nessun tema usa.
            ("sistema", ["-@scabopdf/reading/appearanceSource", "followSystem", "-@scabopdf/appearance/decorations", "full"]),
            ("standard", ["-@scabopdf/reading/appearanceSource", "appTheme", "-@scabopdf/reading/preset", "standard"]),
            ("comfort", ["-@scabopdf/reading/appearanceSource", "appTheme", "-@scabopdf/reading/preset", "comfort", "-@scabopdf/appearance/decorations", "full"]),
            ("ipovisione", ["-@scabopdf/reading/appearanceSource", "appTheme", "-@scabopdf/reading/preset", "ipovisione", "-@scabopdf/appearance/decorations", "full"]),
            ("calma", ["-@scabopdf/reading/appearanceSource", "appTheme", "-@scabopdf/reading/preset", "calma", "-@scabopdf/appearance/decorations", "full"]),
        ]
        for (name, arguments) in themes {
            let app = launch(arguments + ["-@scabopdf/appearance/atmosphere", atmosphere])
            sleep(2)
            if name == "sistema" {
                // Col simulatore scuro «Segui il sistema» sarebbe la Notte, che «standard» prova già: la prova direbbe di aver guardato la
                // Bruma senza averla vista. Il chiaro lo mette chi lancia; cambiato da dentro la prova non arriva all'app.
                // Si guarda la luminosità media dello schermo intero: un punto solo potrebbe cadere su una scintilla.
                let screen = try XCTUnwrap(XCUIScreen.main.screenshot().image.cgImage)
                var pixels = [UInt8](repeating: 0, count: 32 * 32)
                let context = try XCTUnwrap(CGContext(data: &pixels, width: 32, height: 32, bitsPerComponent: 8, bytesPerRow: 32, space: CGColorSpaceCreateDeviceGray(),
                                                      bitmapInfo: CGImageAlphaInfo.none.rawValue))
                context.draw(screen, in: CGRect(x: 0, y: 0, width: 32, height: 32))
                let mean = pixels.reduce(0) { $0 + Int($1) } / pixels.count
                XCTAssertGreaterThan(mean, 128, "il simulatore va messo in chiaro: `xcrun simctl ui <UDID> appearance light`")
            }
            try audit(app, "Home, \(name), \(atmosphere)")
        }
    }

    /// La controprova dell'eccezione sulle scintille (`SystemAuditRule`, 3): senza decorazioni, nessun rilievo di quel tipo.
    func testHome_withoutDecorations_passesTheStrictAudit() throws {
        for preset in ["standard", "ipovisione"] {
            let app = launch(["-@scabopdf/reading/appearanceSource", "appTheme", "-@scabopdf/reading/preset", preset,
                              "-@scabopdf/appearance/decorations", "none"])
            sleep(1)
            try audit(app, "Home senza decorazioni, \(preset)", decorations: false)
        }
    }

    /// Gli elementi che VoiceOver può trovare nella Home sono gli stessi con le decorazioni piene e senza, in ogni atmosfera.
    func testDecorations_addNothingToTheAccessibilityTree() {
        func elements(_ level: String, _ atmosphere: String = "elettrico") -> [String] {
            let app = launch(["-@scabopdf/appearance/decorations", level, "-@scabopdf/appearance/atmosphere", atmosphere])
            sleep(2)
            return app.descendants(matching: .any).allElementsBoundByIndex
                .filter { !$0.label.isEmpty || !$0.identifier.isEmpty }
                .map { "\($0.elementType.rawValue)|\($0.identifier)|\($0.label)" }
                .filter { !$0.contains(":") && !$0.contains("%") }   // l'ora e la carica della barra di stato
        }
        let full = elements("full")
        XCTAssertFalse(full.isEmpty)
        XCTAssertEqual(full, elements("none"))
        XCTAssertEqual(full, elements("full", "ambra"))
        XCTAssertEqual(full, elements("full", "acido"))
    }
}
