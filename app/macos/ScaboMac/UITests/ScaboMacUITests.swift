//
//  ScaboMacUITests.swift
//  ScaboMacUITests — test d'interfaccia (XCUITest) dell'officina dentro ScaboPDF per Mac (giro «costruzione della linea
//  Mac», 2026-10-16; dal giro «app unica per Mac, tappa A», 2026-11-08, l'officina e il pannello stanno nella finestra «Modelli
//  e officina» dell'app unica, che ⌘⇧M apre come prima apriva il pannello; i test della Home e della lettura sono in
//  ScaboPDFUITests.swift).
//
//  COME SI LANCIANO. Su macOS XCUITest richiede la «modalità automazione», che si abilita UNA volta con la password
//  dell'amministratore (senza, il runner si blocca e lascia a schermo un dialogo di sistema — accaduto il 2026-10-05):
//
//      automationmodetool enable-automationmode-without-authentication
//      cd app/macos/ScaboMac && scripts/build_app.sh && \
//        xcodebuild test -project UITests/ScaboMacUITests.xcodeproj -scheme ScaboMacUITests -destination 'platform=macOS'
//
//  I test aprono l'app GIÀ ASSEMBLATA da `scripts/build_app.sh` (variabile SCABOMAC_APP per un'altra copia), firmata e con
//  la sandbox: è l'app vera, non una variante di prova. Non dipendono da ScaboMacKit (identificativi d'accessibilità
//  letterali) e non avviano MAI uno scaricamento vero: arrivano alla domanda di conferma e rispondono «No, lascia».
//
//  Che cosa provano: audit d'accessibilità sulla finestra dell'officina e sul pannello (gli audit validi su macOS:
//  contrasto, rilevamento degli elementi, area, descrizione sufficiente, gerarchia, azioni — niente Dynamic Type né testo
//  tagliato, che su macOS non esistono); il percorso SOLO TASTIERA del pannello: Cmd+Shift+M apre il pannello, Tab arriva
//  a «Scarica» di GLM-OCR, Spazio chiede conferma con dimensione e fonte, Tab arriva a «No, lascia», Spazio chiude la
//  domanda e nulla parte; la voce di Heron dice «già incluso» e non ha azioni.
//

import XCTest

final class ScaboMacUITests: XCTestCase {

    private func app() -> XCUIApplication {
        let path = ProcessInfo.processInfo.environment["SCABOMAC_APP"]
            ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("build/ScaboPDF.app").path
        return XCUIApplication(url: URL(fileURLWithPath: path))
    }

    override func setUp() {
        continueAfterFailure = false
    }

    /// Lancia l'app sulla libreria di prova (vuota) e apre la finestra «Modelli e officina» con ⌘⇧M, come prima il pannello.
    private func lanciaConModelli() -> XCUIApplication {
        let app = app()
        app.launchArguments = ["--libreria-di-prova"]
        app.launch()
        XCTAssertTrue(app.windows["home.finestra"].waitForExistence(timeout: 10))
        // La Home si chiude (si nasconde, l'app resta aperta): la finestra dei modelli resta sola sullo schermo, e l'audit
        // non misura il titolo della Home inattiva coperto da lei (rilievo di contrasto del sistema, non dell'app).
        app.typeKey("w", modifierFlags: [.command])
        let nascosta = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: app.windows["home.finestra"])
        wait(for: [nascosta], timeout: 10)
        app.typeKey("m", modifierFlags: [.command, .shift])
        XCTAssertTrue(app.windows["modelli.finestra"].waitForExistence(timeout: 10), "la finestra «Modelli e officina»")
        return app
    }

    /// L'audit d'accessibilità del sistema, con ogni rilievo scritto sul registro (elemento e motivo) prima di fallire.
    private func audit(_ app: XCUIApplication, _ nome: String) throws {
        var tagliati: [XCUIElement] = []
        var descrizioniTagliate = Set<String>()
        try app.performAccessibilityAudit { issue in
            let e = issue.element
            // Un rilievo di contrasto su un elemento che esce dalla cornice della sua finestra o dalla parte visibile della sua area
            // di scorrimento non è misurabile qui: l'audit fotografa un rettangolo quasi vuoto (misurato l'8 novembre 2026 sul
            // pannello dei modelli). Si annota e si rimisura dopo, con l'elemento portato in vista; ogni altro rilievo fa rosso.
            if issue.auditType == .contrast, let el = e, !Self.inVista(el, app) {
                tagliati.append(el)
                descrizioniTagliate.insert(issue.detailedDescription)
                print("RISULTATO audit_\(nome)_tagliato {\"descrizione\": \"\(issue.compactDescription)\", \"cornice\": \"\(el.frame)\"}")
                return true
            }
            print("RISULTATO audit_\(nome) {\"tipo\": \"\(issue.auditType.rawValue)\", \"descrizione\": \"\(issue.compactDescription)\", \"elemento\": \"\(e.map { "\($0.elementType.rawValue) id=\($0.identifier) label=\($0.label.prefix(40)) cornice=\($0.frame)" } ?? "-")\"}")
            // Il contesto del rilievo, per capirne la causa quando capita di rado (giro «manutenzione», 12 dicembre 2026): la
            // descrizione intera, lo stato dell'app, le finestre con la loro cornice, la cornice dell'elemento rimisurata poco
            // dopo (se cambia, l'elemento si stava muovendo) e la fotografia del riquadro della finestra in primo piano (ciò che
            // c'è davvero sullo schermo in quel riquadro, sovrapposizioni comprese, e niente del resto dello schermo), conservata
            // nel risultato del test. La descrizione si ripulisce di virgolette e a capo perché la riga resti leggibile.
            let finestre = app.windows.allElementsBoundByIndex.map { "\($0.identifier)=\($0.frame)" }.joined(separator: "; ")
            let prima = e?.frame ?? .zero
            Thread.sleep(forTimeInterval: 0.3)
            let dettaglio = issue.detailedDescription.replacingOccurrences(of: "\"", with: "'").replacingOccurrences(of: "\n", with: " ")
            print("RISULTATO audit_\(nome)_contesto {\"dettaglio\": \"\(dettaglio)\", \"stato_app\": \(app.state.rawValue), \"finestre\": \"\(finestre)\", \"cornice_prima\": \"\(prima)\", \"cornice_dopo\": \"\(e?.frame ?? .zero)\", \"colpibile\": \(e?.isHittable ?? false)}")
            let foto = XCTAttachment(screenshot: app.windows.element(boundBy: 0).screenshot())
            foto.name = "audit_\(nome)_rilievo"
            foto.lifetime = .keepAlways
            self.add(foto)
            return false
        }
        try rimisuraInVista(app, nome, tagliati, descrizioniTagliate)
    }

    /// Un elemento si misura solo se è tutto in vista: dentro una finestra, non tagliato dal bordo della sua area di
    /// scorrimento, raggiungibile sullo schermo.
    private static func inVista(_ el: XCUIElement, _ app: XCUIApplication) -> Bool {
        let f = el.frame
        let finestre = app.windows.allElementsBoundByIndex.map(\.frame)
        let scorrimenti = app.scrollViews.allElementsBoundByIndex.map(\.frame)
        return finestre.contains { $0.insetBy(dx: -1, dy: -1).contains(f) }
            && !scorrimenti.contains { $0.intersects(f) && !$0.insetBy(dx: -1, dy: -1).contains(f) }
            && el.isHittable
    }

    /// Gli elementi che l'audit ha trovato tagliati si portano in vista scorrendo la loro area e il contrasto si rimisura:
    /// nessun elemento resta senza misura (revisione del giro della tappa A, rilievo R7). Rosso se un elemento non si porta in
    /// vista o se, in vista, il contrasto non basta.
    private func rimisuraInVista(_ app: XCUIApplication, _ nome: String, _ tagliati: [XCUIElement], _ descrizioni: Set<String>) throws {
        guard !tagliati.isEmpty else { return }
        for el in tagliati where !Self.inVista(el, app) {
            // L'area di scorrimento dell'elemento: nella finestra in primo piano (quella dell'audit; le finestre dell'app si
            // sovrappongono sullo schermo), la più vicina fra quelle che lo contengono in orizzontale (in verticale ne esce).
            let f = el.frame
            let candidate = app.windows.element(boundBy: 0).scrollViews.allElementsBoundByIndex
                .filter { $0.frame.minX <= f.midX && f.midX <= $0.frame.maxX }
            func distanza(_ a: XCUIElement) -> CGFloat { max(0, a.frame.minY - f.maxY, f.minY - a.frame.maxY) }
            guard let area = candidate.min(by: { distanza($0) < distanza($1) }) else { continue }
            for passo in [-200.0, 200.0] where !Self.inVista(el, app) {
                for _ in 0..<6 where !Self.inVista(el, app) { area.scroll(byDeltaX: 0, deltaY: passo) }
            }
            print("RISULTATO audit_rimisura_scorrimento {\"in_vista\": \(Self.inVista(el, app)), \"cornice\": \"\(el.frame)\"}")
        }
        var ancoraTagliate = Set<String>()
        try app.performAccessibilityAudit(for: .contrast) { issue in
            if let el = issue.element, !Self.inVista(el, app) {
                ancoraTagliate.insert(issue.detailedDescription)
                print("RISULTATO audit_\(nome)_tagliato_dopo {\"descrizione\": \"\(issue.detailedDescription)\", \"cornice\": \"\(el.frame)\"}")
                return true
            }
            print("RISULTATO audit_\(nome)_in_vista {\"descrizione\": \"\(issue.detailedDescription)\"}")
            return false
        }
        let senzaMisura = descrizioni.intersection(ancoraTagliate)
        XCTAssertTrue(senzaMisura.isEmpty, "elementi rimasti senza misura del contrasto: \(senzaMisura)")
        print("RISULTATO audit_\(nome)_rimisurati {\"tagliati\": \(descrizioni.count), \"senza_misura\": \(senzaMisura.count)}")
    }

    /// Diagnostica a richiesta (TEST_RUNNER_SCABOMAC_ALBERI=1): chi ha il fuoco della tastiera a ogni Tab nella finestra dei modelli.
    func test_diagnostica_giroDiTab() throws {
        guard ProcessInfo.processInfo.environment["SCABOMAC_ALBERI"] == "1" else { throw XCTSkip("a richiesta") }
        let app = lanciaConModelli()
        defer { app.terminate() }
        for k in 0..<14 {
            let f = app.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true AND elementType != %d", XCUIElement.ElementType.window.rawValue)).firstMatch
            print("RISULTATO tab_\(k) \(f.exists ? "\(f.elementType.rawValue) id=\(f.identifier) label=\(f.label.prefix(30))" : "nessuno")")
            app.typeKey(.tab, modifierFlags: [])
        }
    }

    /// Il percorso solo tastiera con Tab vale solo con la «navigazione da tastiera» di sistema accesa (Impostazioni di Sistema,
    /// Tastiera): spenta, Tab non porta ai pulsanti in nessuna app del Mac. Misurato l'8 novembre 2026: su questo Mac è
    /// spenta, e i due test falliscono allo stesso modo anche sull'officina di prima (codice `358617b`): si saltano col motivo.
    /// Code non cambia mai le impostazioni di sistema del maintainer.
    private func richiedeNavigazioneDaTastiera() throws {
        if UserDefaults.standard.integer(forKey: "AppleKeyboardUIMode") & 2 == 0 {
            throw XCTSkip("la navigazione da tastiera di sistema è spenta: Tab non porta ai pulsanti (vale con l'impostazione accesa)")
        }
    }

    /// Fuoco della tastiera: su macOS `hasFocus` non esiste (è di tvOS); l'attributo è `hasKeyboardFocus`.
    private func haFuoco(_ e: XCUIElement) -> Bool { (e.value(forKey: "hasKeyboardFocus") as? Bool) ?? false }

    func test_auditAccessibilita_officinaEPannello() throws {
        let app = lanciaConModelli()
        defer { app.terminate() }
        XCTAssertTrue(app.descendants(matching: .any)["voce.glm-ocr"].waitForExistence(timeout: 5), "il pannello deve essere aperto")
        try audit(app, "pannello")
        app.windows["modelli.finestra"].radioButtons["Officina"].click()
        XCTAssertTrue(app.buttons["preparaLettura"].waitForExistence(timeout: 5), "la scheda dell'officina")
        try audit(app, "officina")
    }

    func test_pannello_soloTastiera_confermaENo_nienteParte() throws {
        try richiedeNavigazioneDaTastiera()
        let app = lanciaConModelli()
        defer { app.terminate() }
        let scarica = app.buttons["azione.scarica.glm-ocr"]
        if !scarica.waitForExistence(timeout: 5), app.buttons["azione.rimuovi.glm-ocr"].exists {
            throw XCTSkip("GLM lettura pagine è già installato nel contenitore in comune: il percorso «Scarica» non si prova")
        }
        XCTAssertTrue(scarica.exists, "GLM-OCR non scaricato: c'è «Scarica»")
        for _ in 0..<60 where !haFuoco(scarica) { app.typeKey(.tab, modifierFlags: []) }
        XCTAssertTrue(haFuoco(scarica), "«Scarica» si raggiunge con Tab")
        app.typeKey(" ", modifierFlags: [])
        let domanda = app.staticTexts["conferma.scarica.domanda.glm-ocr"]
        XCTAssertTrue(domanda.waitForExistence(timeout: 3), "prima la domanda, con dimensione e fonte")
        XCTAssertTrue((domanda.value as? String ?? domanda.label).contains("gigabyte"))
        let no = app.buttons["conferma.scarica.no.glm-ocr"]
        for _ in 0..<10 where !haFuoco(no) { app.typeKey(.tab, modifierFlags: []) }
        XCTAssertTrue(haFuoco(no), "«No, lascia» si raggiunge con Tab")
        app.typeKey(" ", modifierFlags: [])
        XCTAssertFalse(domanda.waitForExistence(timeout: 1), "la domanda si chiude")
        XCTAssertFalse(app.buttons["azione.annulla.glm-ocr"].exists, "nessuno scaricamento è partito")
        XCTAssertTrue(app.buttons["azione.scarica.glm-ocr"].exists)
    }

    /// SCARICA GLM lettura pagine nel contenitore in comune (giro «modelli e scansioni», 2026-11-18): solo a richiesta
    /// (`SCABOMAC_SCARICA_GLM=1`), col consenso del maintainer; circa 1,4 GB dall'indirizzo ufficiale del catalogo, impronta
    /// controllata dall'app. Alla fine la voce è installata («Rimuovi» c'è, e non si preme): resta nel contenitore.
    func test_pannello_scaricaGlm_aRichiesta() throws {
        guard ProcessInfo.processInfo.environment["SCABOMAC_SCARICA_GLM"] == "1" else { throw XCTSkip("a richiesta: SCABOMAC_SCARICA_GLM=1") }
        let app = lanciaConModelli()
        defer { app.terminate() }
        if app.buttons["azione.rimuovi.glm-ocr"].waitForExistence(timeout: 5) { return }   // già installato
        let scarica = app.buttons["azione.scarica.glm-ocr"]
        XCTAssertTrue(scarica.waitForExistence(timeout: 5))
        scarica.click()
        let si = app.buttons["conferma.scarica.glm-ocr"]
        XCTAssertTrue(si.waitForExistence(timeout: 5), "la domanda, con dimensione e fonte")
        si.click()
        XCTAssertTrue(app.buttons["azione.rimuovi.glm-ocr"].waitForExistence(timeout: 2400), "scaricato e verificato dall'app")
    }

    func test_heron_giaIncluso_senzaAzioni() {
        let app = lanciaConModelli()
        defer { app.terminate() }
        let heron = app.descendants(matching: .any)["voce.docling-layout-heron"]
        XCTAssertTrue(heron.waitForExistence(timeout: 5))
        XCTAssertTrue(heron.label.contains("già incluso"), heron.label)
        XCTAssertEqual(heron.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'azione.'")).count, 0)
    }

    func test_officina_pulsantePrincipale_daTastiera() throws {
        try richiedeNavigazioneDaTastiera()
        let app = lanciaConModelli()
        defer { app.terminate() }
        app.windows["modelli.finestra"].radioButtons["Officina"].click()
        let prepara = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Prepara la lettura'")).firstMatch
        XCTAssertTrue(prepara.waitForExistence(timeout: 10))
        for _ in 0..<30 where !haFuoco(prepara) { app.typeKey(.tab, modifierFlags: []) }
        XCTAssertTrue(haFuoco(prepara), "«Prepara la lettura di un PDF…» si raggiunge con Tab")
    }
}
