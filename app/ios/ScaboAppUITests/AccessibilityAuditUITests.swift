//
//  AccessibilityAuditUITests.swift
//  ScaboAppUITests
//
//  La RETE DI VERIFICA dell'accessibilità (giro «aree scoperte»). Esegue
//  `performAccessibilityAudit` (iOS 17+) su ogni schermata raggiungibile senza un
//  documento: controlla contrasto, dimensione dei bersagli, etichette mancanti,
//  Dynamic Type, clipping del testo, tratti. Il test FALLISCE se l'audit trova
//  problemi — è lo strumento che sostituisce il collaudo umano mancante.
//
//  Nota: le schermate che richiedono un documento aperto (reading view, split) sono
//  verificate a livello unit (dimensioni dei pulsanti barra, etichette, registro
//  earcon→alternativa) in `ScaboAppTests`, perché aprire un PDF reale in un UI-test
//  richiederebbe un fixture fuori dal repo.
//

import XCTest

final class AccessibilityAuditUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true  // vogliamo l'elenco COMPLETO dei problemi, non solo il primo
    }

    /// Audit di ogni schermata raggiungibile dalla navigazione a tab + il chooser.
    func testAccessibilityAudit_reachableScreens() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestFreshStart"]
        app.launch()

        // 1. Schermata di scelta tema alla prima apertura (accessibile PRIMA di ogni config). Si guarda che sia lei prima dell'audit:
        // senza, l'audit «Prima apertura» era un altro audit della Home, e passava.
        let followSystem = app.staticTexts["Segui il sistema"].firstMatch
        if followSystem.waitForExistence(timeout: 15) {
            audit(app, screen: "Prima apertura (scelta tema)")
            followSystem.tap()
        } else { XCTFail("alla prima apertura la scelta del tema non compare") }

        // 2. Home (Recenti / Spazi).
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 15), "la Home compare")
        audit(app, screen: "Home")

        // 3. Ricerca. (Sull'iPad la barra delle schede galleggiante non è un `tabBar` per i test: prima del giro
        // «accessibilità e completamento» il tocco della scheda falliva in silenzio e l'audit ripeteva la Home.)
        XCTAssertTrue(app.tapTab("Ricerca"), "scheda Ricerca")
        XCTAssertTrue(app.waitForScreen("Ricerca"))
        audit(app, screen: "Ricerca")

        // 4. Impostazioni.
        XCTAssertTrue(app.tapTab("Impostazioni"), "scheda Impostazioni")
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        audit(app, screen: "Impostazioni")

        // 5. Pannello «Comandi da tastiera» dentro Impostazioni.
        let keyboardRow = app.cells.staticTexts["Comandi da tastiera"].firstMatch
        if keyboardRow.waitForExistence(timeout: 5) {
            keyboardRow.tap()
            XCTAssertTrue(app.waitForScreen("Comandi da tastiera"))
            audit(app, screen: "Comandi da tastiera")
            app.backButton.tap()
        } else { XCTFail("riga «Comandi da tastiera» assente") }

        // 6. La sezione «Ricerca» delle Impostazioni (giro «scansioni, ricerca e build», 2026-11-28): la riga «Come cerca ScaboPDF»
        // apre la schermata con la frase in cima e le otto domande.
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        let searchRow = app.cells.staticTexts["Come cerca ScaboPDF"].firstMatch
        var swipes = 0
        while !searchRow.isHittable && swipes < 6 { app.swipeUp(); swipes += 1 }
        XCTAssertTrue(searchRow.waitForExistence(timeout: 3), "la riga della sezione Ricerca")
        searchRow.tap()
        // Una riga col tratto «testo statico» è uno StaticText per i test, una col tratto «pulsante» un Button: si cercano per
        // identificativo, di qualunque tipo.
        let intro = app.descendants(matching: .any)["ricerca.impostazioni.introduzione"].firstMatch
        XCTAssertTrue(intro.waitForExistence(timeout: 5), "la frase in cima alla sezione")
        XCTAssertTrue(app.descendants(matching: .any)["ricerca.impostazioni.order.0"].firstMatch.isSelected,
                      "il predefinito: prima le corrispondenze esatte")
        audit(app, screen: "Ricerca (impostazioni)")
    }

    // MARK: - Helper

    private func audit(_ app: XCUIApplication, screen: String) {
        var report: [String] = []
        let systemRule = SystemAuditRule(app: app, screen: screen)
        do {
            try app.performAccessibilityAudit { issue in
                let el = issue.element
                // Rilievi del SISTEMA sull'iPad (barra delle schede galleggiante, testo attorno a un foglio), misurati e
                // descritti in `SystemAuditRule`: accettati con condizioni e tetti e stampati; ogni altro rilievo fa fallire.
                if systemRule.accept(issue) { return true }
                // FALSO POSITIVO documentato: la `UISearchBar` di sistema (il campo della Ricerca)
                // gestisce da sé il layout del placeholder; il clip del placeholder non è
                // controllabile dall'autore e la barra ha già un `accessibilityLabel` corretto.
                // Oltre ai rilievi di sistema dell'iPad qui sopra, è l'unico caso soppresso (solo textClipped su un searchField).
                if issue.auditType == .textClipped, el?.elementType == .searchField {
                    return true  // gestito: non è un difetto d'autore
                }
                let label = el?.label ?? "?"
                let type = el.map { "\($0.elementType.rawValue)" } ?? "?"
                let frame = el.map { "\($0.frame)" } ?? "?"
                report.append("• [\(issue.auditType.rawValue)] \(issue.compactDescription) — «\(label)» type:\(type) frame:\(frame)")
                print("AUDIT «\(screen)» RILIEVO: \(issue.compactDescription) — \(issue.detailedDescription) — «\(label)» frame:\(frame)")
                return false  // non sopprimere: ogni altro problema è un fallimento reale
            }
        } catch {
            // Coi rilievi già nel resoconto lo dice lui; se è vuoto l'audit non è stato eseguito: nessuno ha guardato la schermata.
            if report.isEmpty { XCTFail("Audit su «\(screen)» non eseguito: \(error)") }
        }
        XCTAssertTrue(
            report.isEmpty,
            "Audit accessibilità FALLITO su «\(screen)» (\(report.count)):\n" + report.joined(separator: "\n"))
    }

}
