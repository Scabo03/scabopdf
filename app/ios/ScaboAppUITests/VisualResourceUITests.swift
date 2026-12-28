//
//  VisualResourceUITests.swift
//  ScaboAppUITests
//
//  La RISORSA VISIVA nella lettura (giro 2026-10-12, `docs/RISORSE_VISIVE.md`), dall'albero di accessibilità reale:
//  l'elemento è annunciato come tale, il testo della tabella resta raggiungibile come elementi ordinari subito dopo, e
//  l'audit di accessibilità della schermata di lettura con la risorsa NON aggiunge rilievi rispetto allo stesso libro
//  senza l'elemento (seme `-uiTestSeedVisualResourceControl`). Il confronto conta i rilievi per tipo e descrizione
//  completa: un testo tagliato nella cella nuova non si nasconde dietro un rilievo già presente nella barra. I rilievi
//  già presenti (su iPhone: il selettore del layout troncato in «L…», `ReadingInterfaceBar`, preesistente al giro) sono
//  allegati al risultato e dichiarati nel referto. Seme DEBUG `-uiTestSeedVisualResource`: un libro sintetico (PDF
//  generato, parole neutre) con una tabella già riconosciuta. Le azioni personalizzate sono verificate nei test unitari
//  ospitati (`VisualResourceTests`), dove sono leggibili; qui nessun foglio di sistema viene aperto.
//

import XCTest

final class VisualResourceUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    private func element(_ app: XCUIApplication, _ format: String, _ text: String) -> XCUIElement {
        app.descendants(matching: .any).matching(NSPredicate(format: format, text)).firstMatch
    }

    func testVisualResource_isAnnounced_textStaysReachable_andAuditAddsNothing() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedVisualResource"]
        app.launch()

        let book = app.cells.containing(NSPredicate(format: "label CONTAINS %@", "Libro con tabella")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nei Recenti")
        book.tap()

        let resource = element(app, "label == %@", "Risorsa visiva. Tabella: Il raccolto per stagione")
        XCTAssertTrue(resource.waitForExistence(timeout: 15), "la risorsa visiva è un elemento annunciato come tale")
        let firstRow = element(app, "label == %@", "Stagione Raccolto Primavera Grano")
        let secondRow = element(app, "label == %@", "Estate Orzo Autunno Uva")
        XCTAssertTrue(firstRow.exists, "il testo della tabella resta un elemento raggiungibile")
        XCTAssertTrue(secondRow.exists)
        // Ordine di lettura: annuncio, poi il testo della regione, poi il paragrafo che segue.
        let after = element(app, "label == %@", "Il paragrafo che segue la tabella.")
        XCTAssertTrue(after.exists)
        let ys = [resource, firstRow, secondRow, after].map { $0.frame.minY }
        XCTAssertTrue(ys[0] < ys[1] && ys[1] < ys[2] && ys[2] < ys[3], "ordine verticale: \(ys)")
        let withResource = auditIssues(app)
        app.terminate()

        // Lo stesso libro, nella stessa vista di lettura, senza l'elemento «risorsa visiva».
        let control = XCUIApplication()
        control.launchArguments += ["-uiTestSeedVisualResourceControl"]
        control.launch()
        let plain = control.cells.containing(NSPredicate(format: "label CONTAINS %@", "Libro con tabella")).firstMatch
        XCTAssertTrue(plain.waitForExistence(timeout: 15), "il libro di controllo è nei Recenti")
        plain.tap()
        XCTAssertTrue(element(control, "label == %@", "Il paragrafo che segue la tabella.").waitForExistence(timeout: 15))
        XCTAssertFalse(element(control, "label BEGINSWITH %@", "Risorsa visiva").exists, "il controllo non ha la risorsa")
        let baseline = auditIssues(control)

        let extra = withResource.filter { key, n in n > baseline[key, default: 0] }
        attach("Rilievi audit della lettura con la risorsa visiva", withResource)
        attach("Rilievi audit della stessa lettura senza risorse (preesistenti)", baseline)
        XCTAssertTrue(extra.isEmpty, "la risorsa visiva aggiunge rilievi di accessibilità:\n"
                      + extra.map { "• \($0.key) ×\($0.value)" }.sorted().joined(separator: "\n"))
    }

    /// La tabella il cui testo sta dentro la risorsa (decisione 56): nel flusso c'è un elemento solo, e il paragrafo dopo viene subito
    /// dopo. La finestra si apre dal menù dell'elemento (le azioni di VoiceOver da qui non si leggono: stanno nelle prove d'unità), dice
    /// tipo, didascalia, pagina e righe, supera l'audit, e «Chiudi» riporta alla lettura.
    func testVisualResourceInside_isOneElement_opensReadsAndCloses() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedVisualResourceInside"]
        app.launch()
        let book = app.cells.containing(NSPredicate(format: "label CONTAINS %@", "Libro con tabella")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nei Recenti")
        book.tap()

        let resource = element(app, "label == %@", "Tabella: Il raccolto per stagione")
        XCTAssertTrue(resource.waitForExistence(timeout: 15), "la tabella è un elemento solo, annunciato col suo tipo")
        XCTAssertTrue(element(app, "label == %@", "Il paragrafo che segue la tabella.").exists)
        XCTAssertFalse(element(app, "label CONTAINS %@", "Primavera").exists, "le scritte della tabella non sono nel flusso")

        resource.press(forDuration: 1.2)
        let read = app.buttons["Leggi la tabella"].firstMatch
        XCTAssertTrue(read.waitForExistence(timeout: 10), "il menù dell'elemento offre di leggere la tabella")
        read.tap()
        XCTAssertTrue(app.navigationBars["Tabella"].waitForExistence(timeout: 10), "si apre la finestra della tabella")
        // Cella per cella: la divide il lettore di sistema, dal PDF di prova. La prima volta prepara il suo modello, e può metterci di più.
        for cell in ["Stagione", "Raccolto", "Primavera", "Grano", "Estate", "Orzo"] {
            XCTAssertTrue(element(app, "label == %@", cell).waitForExistence(timeout: cell == "Stagione" ? 60 : 5), cell)
        }
        XCTAssertTrue(app.staticTexts["risorsa.affidabilita"].exists, "prima della tabella si dice quanto fidarsi")
        // Sull'iPad il foglio lascia vedere ai lati la lettura, che è fuori da VoiceOver: il rilievo di sistema numero 2 (`SystemAuditRule`).
        let issues = auditIssues(app, accepting: SystemAuditRule(app: app, screen: "Tabella aperta"))
        attach("Rilievi audit della tabella aperta", issues)
        XCTAssertTrue(issues.isEmpty, issues.map { "• \($0.key) ×\($0.value)" }.sorted().joined(separator: "\n"))
        // E riga per riga, com'è stampata; poi di nuovo le celle.
        app.buttons["Riga per riga"].firstMatch.tap()
        for row in ["Stagione, Raccolto", "Primavera, Grano", "Estate, Orzo"] {
            XCTAssertTrue(element(app, "label == %@", row).waitForExistence(timeout: 5), row)
        }
        let rowIssues = auditIssues(app, accepting: SystemAuditRule(app: app, screen: "Tabella aperta, riga per riga"))
        XCTAssertTrue(rowIssues.isEmpty, rowIssues.map { "• \($0.key) ×\($0.value)" }.sorted().joined(separator: "\n"))
        app.buttons["Cella per cella"].firstMatch.tap()
        XCTAssertTrue(element(app, "label == %@", "Primavera").waitForExistence(timeout: 5))
        app.buttons["Chiudi"].firstMatch.tap()
        XCTAssertTrue(resource.waitForExistence(timeout: 10), "si torna alla lettura")
        XCTAssertFalse(element(app, "label == %@", "Primavera, Grano").exists)
    }

    /// I rilievi dell'audit sulla schermata, contati per (tipo, descrizione completa, etichetta dell'elemento).
    private func auditIssues(_ app: XCUIApplication, accepting rule: SystemAuditRule? = nil) -> [String: Int] {
        var issues: [String: Int] = [:]
        do {
            try app.performAccessibilityAudit { issue in
                if rule?.accept(issue) == true { return true }
                let key = "[\(issue.auditType.rawValue)] \(issue.detailedDescription) — «\(issue.element?.label ?? "?")»"
                issues[key, default: 0] += 1
                return true  // raccolto qui: il confronto con la vista di controllo decide
            }
        } catch {
            // Non fra i rilievi: se capitasse a tutte e due le letture il confronto lo toglierebbe.
            XCTFail("audit non eseguito: \(error)")
        }
        return issues
    }

    private func attach(_ name: String, _ issues: [String: Int]) {
        let text = issues.isEmpty ? "nessun rilievo" : issues.map { "• \($0.key) ×\($0.value)" }.sorted().joined(separator: "\n")
        let a = XCTAttachment(string: text)
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }
}
