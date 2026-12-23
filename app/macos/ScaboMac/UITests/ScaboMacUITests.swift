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
    private func lanciaConModelli(argomenti: [String] = []) -> XCUIApplication {
        let app = app()
        app.launchArguments = ["--libreria-di-prova"] + argomenti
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
        AuditContrasto.preparaSchermo(app)
        try app.performAccessibilityAudit { issue in
            let e = issue.element
            // Un rilievo di contrasto su un elemento che esce dalla cornice della sua finestra o dalla parte visibile della sua area
            // di scorrimento non è misurabile qui: l'audit fotografa un rettangolo quasi vuoto (misurato l'8 novembre 2026 sul
            // pannello dei modelli). Si annota e si rimisura dopo, con l'elemento portato in vista; ogni altro rilievo fa rosso.
            if issue.auditType == .contrast, let el = e, !AuditContrasto.inVista(el, app) {
                tagliati.append(el)
                print("RISULTATO audit_\(nome)_tagliato {\"descrizione\": \"\(issue.compactDescription)\", \"cornice\": \"\(el.frame)\"}")
                return true
            }
            // In vista: la grana della fotografia sui fondi scuri può ingannare l'audit, e dalla terza tappa dell'overhaul anche «Modelli e
            // officina» ha i fondi della tavolozza: si rimisura, come nelle prove della finestra principale (`AuditContrasto.misura`).
            if issue.auditType == .contrast, let el = e, AuditContrasto.smentito(el, nome) { return true }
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
        try rimisuraContrastoInVista(app, nome, tagliati)
    }

    /// Diagnostica a richiesta (`TEST_RUNNER_SCABOMAC_PUNTATORE=1`, con `TEST_RUNNER_SCABOMAC_AUDIT_SUBITO=1` perché il puntatore resti
    /// dov'è): il puntatore messo in più punti sopra e accanto alla descrizione d'una voce, e ogni volta l'audit del contrasto, coi
    /// rilievi scritti sul registro e mai rossi (manutenzione del 20 dicembre 2026: i due rilievi occasionali avevano il puntatore
    /// sopra la scritta segnalata).
    func test_diagnostica_puntatoreSopraIlTesto() throws {
        guard ProcessInfo.processInfo.environment["SCABOMAC_PUNTATORE"] == "1" else { throw XCTSkip("a richiesta") }
        let app = lanciaConModelli()
        defer { app.terminate() }
        let d = app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH %@", "Legge le scansioni e insieme")).firstMatch
        XCTAssertTrue(d.waitForExistence(timeout: 5))
        Thread.sleep(forTimeInterval: 1)
        let punti: [(CGFloat, CGFloat)] = [(0.5, -300), (0.1, -40), (0.3, -40), (0.5, -40), (0.5, -25), (0.5, -10), (0.5, 0), (0.8, -40),
                                          (0.5, -300)]
        for (dx, dy) in punti {
            d.coordinate(withNormalizedOffset: CGVector(dx: dx, dy: 0)).withOffset(CGVector(dx: 0, dy: dy)).hover()
            Thread.sleep(forTimeInterval: 0.6)
            var rilievi: [String] = []
            try app.performAccessibilityAudit(for: .contrast) { issue in
                rilievi.append("\(issue.element?.frame ?? .zero)")
                return true
            }
            print("RISULTATO puntatore {\"dx\": \(dx), \"dy\": \(dy), \"cornice_testo\": \"\(d.frame)\", \"rilievi\": \"\(rilievi.joined(separator: "; "))\"}")
        }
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
    /// Code non cambia mai le impostazioni di sistema del maintainer, e per un'app sola non si può accenderla: l'argomento
    /// `-AppleKeyboardUIMode 3` arriva alle preferenze dell'app, ma AppKit continua a dire che è spenta (misurato il 22 dicembre 2026).
    /// Per una finestra AppKit si prova dentro il processo (`DiagnosticaTests.test_pannello_giroDiTab_…`); questa è SwiftUI, e resta il
    /// limite.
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

    /// Il contrasto del pannello con la finestra di altezze diverse (la cornice salvata, data all'avvio), e ogni volta anche subito
    /// dopo che la finestra si riapre, due volte, il momento del rilievo occasionale (manutenzione del 20 dicembre 2026). Prima della
    /// prima riapertura il pannello scorre di 600 punti, e la finestra riaperta tiene lo scorrimento: l'audit trova voci scorse sotto
    /// il selettore delle schede, che non si vedono; prima della seconda torna in cima. Il puntatore messo sopra la descrizione d'una
    /// voce, e quello che gli scorrimenti portano al centro dell'area, mettono alla prova il suo parcheggio fuori dalla finestra
    /// (`AuditContrasto.parcheggiaPuntatore`). L'ultima altezza è la minima, con la posizione di sempre: la cornice che l'app si salva
    /// alla fine è quella che trovava la prova di sempre. Lanciata da xcodebuild con `TEST_RUNNER_SCABOMAC_AUDIT_SUBITO=1`, l'audit
    /// non sposta il puntatore e non aspetta che la finestra stia ferma, per riprodurre il rilievo.
    func test_auditAccessibilita_pannello_altezzeDiverseERiaperture() throws {
        let schermo = try XCTUnwrap(NSScreen.main, "lo schermo principale")
        let tutto = schermo.frame, visibile = schermo.visibleFrame
        // 540 è sotto l'altezza minima del contenuto: la finestra resta alla minima (572 punti col titolo). La più alta è quella che
        // entra nella parte visibile dello schermo, dove l'app riporta una cornice salvata.
        let altezze = [620.0, 700.0, (visibile.height - 10).rounded(.down), 540.0]
        // La cornice in coordinate di Cocoa (dal basso dello schermo), col bordo alto a 73 punti dall'alto se entra, e lo schermo.
        func cornice(_ altezza: Double) -> String {
            let y = max(visibile.minY, tutto.maxY - 73 - altezza)
            return "336 \(Int(y)) 680 \(Int(altezza)) \(Int(tutto.minX)) \(Int(tutto.minY)) \(Int(tutto.width)) \(Int(tutto.height)) "
        }
        // Con la libreria di prova l'app legge la cornice e non la salva: niente da rimettere, nemmeno se la prova si ferma a metà (rilievo S5
        // della seconda revisione; `ScaboPDFUITests.test_libreriaDiProva_nonToccaLeFinestreDiChiUsaLApp`).
        for altezza in altezze {
            let app = lanciaConModelli(argomenti: ["-NSWindow Frame modelliEOfficina", cornice(altezza)])
            defer { app.terminate() }
            let finestra = app.windows["modelli.finestra"]
            XCTAssertTrue(app.descendants(matching: .any)["voce.glm-ocr"].waitForExistence(timeout: 5), "il pannello deve essere aperto")
            if altezza == 540 {
                XCTAssertGreaterThan(finestra.frame.height, altezza, "sotto la minima la finestra resta alla minima")
            } else {
                XCTAssertEqual(finestra.frame.height, altezza, accuracy: 1, "la finestra ha l'altezza chiesta")
            }
            let descrizione = app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH %@", "Legge le scansioni e insieme")).firstMatch
            // Il puntatore nel punto che fa scattare il rilievo (a metà della descrizione di Surya, dieci punti sopra il suo bordo,
            // `test_diagnostica_puntatoreSopraIlTesto`), se la descrizione è in vista: il parcheggio dell'audit lo deve togliere di lì,
            // altrimenti l'audit è rosso (rilievo S2 della seconda revisione: prima il puntatore andava al centro, dove non scatta).
            func puntatoreSulTesto() -> Bool {
                guard descrizione.exists, descrizione.isHittable else { return false }
                descrizione.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: -10)).hover()
                return true
            }
            // La sentinella dev'essere armata almeno all'apertura, quando la descrizione è in vista (rilievo T1 della terza revisione):
            // se non lo fosse, la prova non metterebbe alla prova niente.
            let armata = puntatoreSulTesto()
            print("RISULTATO audit_altezza {\"chiesta\": \(Int(altezza)), \"cornice\": \"\(finestra.frame)\", \"puntatore_sul_testo\": \(armata)}")
            XCTAssertTrue(armata, "il puntatore va sopra la descrizione, nel punto che fa scattare il rilievo")
            try audit(app, "pannello_altezza_\(Int(altezza))")
            XCTAssertTrue(AuditContrasto.puntatoreFuori(app), "dopo il parcheggio il puntatore sta fuori dalle finestre dell'app")
            for volta in 1...2 {
                let area = finestra.scrollViews.firstMatch
                for _ in 0..<3 { area.scroll(byDeltaX: 0, deltaY: volta == 1 ? -200 : 400) }
                app.typeKey("w", modifierFlags: [.command])
                let chiusa = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: finestra)
                wait(for: [chiusa], timeout: 10)
                app.typeKey("m", modifierFlags: [.command, .shift])
                XCTAssertTrue(finestra.waitForExistence(timeout: 10), "la finestra si riapre")
                print("RISULTATO audit_riapertura {\"volta\": \(volta), \"puntatore_sul_testo\": \(puntatoreSulTesto())}")
                try audit(app, "pannello_altezza_\(Int(altezza))_riaperta_\(volta)")
                XCTAssertTrue(AuditContrasto.puntatoreFuori(app), "dopo il parcheggio il puntatore sta fuori dalle finestre dell'app")
            }
        }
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

    /// Che cosa trova VoiceOver nel pannello dei modelli, letto dall'app vera: il titolo, poi i tre ruoli, ognuno con le sue voci sotto, nell'ordine
    /// del catalogo; ogni voce è un gruppo che dice da sola nome, ruolo, stato e dimensione, e contiene i suoi pulsanti. Prima lo guardava solo
    /// `AccessibilitaVisteTests`, che si salta in ogni corsa: nel processo delle prove SwiftUI non costruisce l'albero d'accessibilità
    /// (verifiche del 23 dicembre 2026). Chi aggiunge una voce a `Resources/catalogo.json` la scrive anche qui.
    func test_pannello_ruoliEVoci_nellOrdineDiVoiceOver() throws {
        continueAfterFailure = true
        let ruoli: [(id: String, nome: String, voci: [(id: String, nome: String, azioni: Set<String>)])] = [
            ("lettore_scansioni", "Lettore di scansioni", [
                ("apple-vision-testo", "Lettura del testo di Apple", ["verificaSistema"]), ("surya-2", "Surya 2", []),
                ("granite-docling-258m", "Granite Docling", []), ("glm-ocr", "GLM lettura pagine", ["scarica", "rimuovi", "verificaFunzionamento"]),
                ("xiaomi-ocr-0", "Xiaomi lettura pagine", [])]),
            ("ricostruttore_struttura_ordine", "Ricostruttore di struttura e ordine", [
                ("apple-vision-documenti", "Struttura dei documenti di Apple", ["verificaSistema"]), ("docling", "docling", []),
                ("docling-layout-heron", "Struttura di pagina di docling (Heron)", [])]),
            ("ricucitore_senso", "Ricucitore del senso", [
                ("apple-modello-di-sistema", "Modello di linguaggio di Apple", ["verificaSistema"]), ("qwen3-0.6b", "Qwen3 piccolo", []),
                ("qwen3-4b", "Qwen3 medio", []), ("phi-4-mini", "Phi-4 mini", [])]),
        ]
        let app = lanciaConModelli()
        defer { app.terminate() }
        XCTAssertTrue(app.descendants(matching: .any)["voce.glm-ocr"].waitForExistence(timeout: 5), "il pannello deve essere aperto")
        /// L'albero in una lettura sola, nell'ordine in cui lo percorre VoiceOver.
        func inOrdine(_ e: XCUIElementSnapshot) -> [XCUIElementSnapshot] { [e] + e.children.flatMap(inOrdine) }
        let elementi = inOrdine(try app.windows["modelli.finestra"].snapshot())
        let segnati = elementi.filter { $0.identifier.hasPrefix("ruolo.") || $0.identifier.hasPrefix("voce.") }
        XCTAssertEqual(segnati.map(\.identifier), ruoli.flatMap { r in ["ruolo.\(r.id)"] + r.voci.map { "voce.\($0.id)" } }, "ruoli e voci, in ordine")
        let titolo = elementi.firstIndex { $0.elementType == .staticText && $0.label == "Modelli" }
        let primoRuolo = elementi.firstIndex { $0.identifier == "ruolo.\(ruoli[0].id)" }
        XCTAssertLessThan(try XCTUnwrap(titolo, "il titolo del pannello"), try XCTUnwrap(primoRuolo), "il titolo viene prima dei ruoli")
        for ruolo in ruoli {
            XCTAssertEqual(segnati.first { $0.identifier == "ruolo.\(ruolo.id)" }?.label, ruolo.nome)
            for voce in ruolo.voci {
                let gruppo = try XCTUnwrap(segnati.first { $0.identifier == "voce.\(voce.id)" }, voce.id)
                XCTAssertEqual(gruppo.elementType, .group, voce.id)
                let inizio = "\(voce.nome). \(ruolo.nome). Stato: "
                XCTAssertTrue(gruppo.label.hasPrefix(inizio), "\(voce.id): \(gruppo.label)")
                let resto = gruppo.label.dropFirst(inizio.count)
                XCTAssertNotNil(resto.range(of: #"^\S.*\. Occupa \S"#, options: .regularExpression), "\(voce.id) dice lo stato e la dimensione: \(gruppo.label)")
                // Gli strumenti di lettura di Apple ci sono su ogni Mac che apre l'app, e il pannello lo dice senza che li si controlli.
                if voce.id.hasPrefix("apple-vision") { XCTAssertTrue(resto.hasPrefix("disponibile su questo Mac"), gruppo.label) }
                let pulsanti = inOrdine(gruppo).filter { $0.identifier.hasPrefix("azione.") }
                XCTAssertEqual(pulsanti.isEmpty, voce.azioni.isEmpty, "\(voce.id): ha azioni se il catalogo gliene dà")
                for p in pulsanti {
                    XCTAssertEqual(p.elementType, .button, p.identifier)
                    XCTAssertTrue(voce.azioni.contains(p.identifier.split(separator: ".")[1].description), "\(voce.id): \(p.identifier)")
                    XCTAssertGreaterThan(p.label.count, 6, "\(p.identifier) ha un nome")
                }
            }
        }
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

// MARK: - L'audit del contrasto, comune alle due classi di prove d'interfaccia del Mac

/// Il puntatore fuori dalla finestra, l'attesa della finestra ferma e la regola dell'elemento in vista, comuni a `ScaboMacUITests` e
/// `ScaboPDFUITests` (manutenzione del 20 dicembre 2026: prima ciascuna classe ne aveva una copia, e quella di `ScaboPDFUITests` era
/// rimasta indietro).
enum AuditContrasto {

    /// La soglia del testo (WCAG 1.4.3).
    static let sogliaTesto = 4.5

    /// Il contrasto di un elemento in vista, misurato sulla sua fotografia, quando l'audit di sistema dice «Contrast failed».
    ///
    /// Perché (giro dell'overhaul grafico, 21 dicembre 2026): sui fondi scuri della decisione 48 la fotografia dello schermo di
    /// questo Mac è sgranata di un'unità (nei valori originali Display P3 il nero è un nero e tre neri da 1, un terzo dei pixel; lo
    /// stesso per il blu scuro dei riquadri), e l'audit prende una di quelle tinte per la scritta: bocciava a 1:1 il titolo della
    /// guida, bianco su nero, che sull'immagine misura 21:1, e la riga della Home, 18,9:1. Coi colori di sistema di prima la grana
    /// non c'era e l'audit passava (stessa prova, stessa finestra, cambiati solo i colori: `registri/mac_audit_5_*`, `mac_audit_9_*`
    /// nel laboratorio del giro). Come si misura: le tinte che distano al più 3 per canale si contano insieme; il fondo è il gruppo
    /// più grande; per la scritta si prende il gruppo più distante dal fondo, purché abbia un centesimo dei pixel o più; il
    /// rapporto è quello delle WCAG. Un testo poco contrastato resta rosso: la sua tinta è un gruppo grande vicino al fondo. Si conta
    /// solo dove sta la scritta (`interno`): una forma molto contrastata dentro la cornice, come il contorno di un pulsante o la barra
    /// della riga scelta, altrimenti copre una scritta debole (giro «verifiche e rifiniture», 22 dicembre 2026: con la scritta messa
    /// apposta nel colore del rialzo la riga misurava lo stesso 18,91, e l'audit diventava rosso solo perché il sistema segnalava anche la
    /// scritta da sola; ora la riga misura 1,19).
    static func misura(_ el: XCUIElement) -> Double? {
        guard let cg = el.screenshot().image.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let spazio = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let w = cg.width, h = cg.height
        guard w > 0, h > 0 else { return nil }
        var px = [UInt8](repeating: 0, count: w * h * 4)
        let disegnato: Bool = px.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: spazio,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard disegnato else { return nil }
        let dentro = interno(el), scala = CGFloat(w) / max(el.frame.width, 1)
        let colonne = Int(dentro.minX * scala)..<max(Int(dentro.minX * scala) + 1, min(w, Int(dentro.maxX * scala)))
        let righe = Int(dentro.minY * scala)..<max(Int(dentro.minY * scala) + 1, min(h, Int(dentro.maxY * scala)))
        guard colonne.upperBound <= w, righe.upperBound <= h else { return nil }
        var conta: [UInt32: Int] = [:]
        for y in righe {
            for x in colonne {
                let i = (y * w + x) * 4
                conta[UInt32(px[i]) << 16 | UInt32(px[i + 1]) << 8 | UInt32(px[i + 2]), default: 0] += 1
            }
        }
        func canali(_ k: UInt32) -> (Int, Int, Int) { (Int(k >> 16 & 0xFF), Int(k >> 8 & 0xFF), Int(k & 0xFF)) }
        func vicine(_ a: UInt32, _ b: UInt32) -> Bool {
            let (r1, g1, b1) = canali(a), (r2, g2, b2) = canali(b)
            return abs(r1 - r2) <= 3 && abs(g1 - g2) <= 3 && abs(b1 - b2) <= 3
        }
        // I gruppi, dalle tinte più frequenti: ogni tinta va nel primo gruppo con un capo vicino.
        var gruppi: [(capo: UInt32, n: Int)] = []
        for (k, n) in conta.sorted(by: { $0.value > $1.value }) {
            if let j = gruppi.firstIndex(where: { vicine($0.capo, k) }) { gruppi[j].n += n } else { gruppi.append((k, n)) }
        }
        guard let fondo = gruppi.max(by: { $0.n < $1.n }) else { return nil }
        func lum(_ k: UInt32) -> Double {
            func lin(_ c: Int) -> Double { let v = Double(c) / 255; return v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            let (r, g, b) = canali(k)
            return 0.2126 * lin(r) + 0.7152 * lin(g) + 0.0722 * lin(b)
        }
        func rapporto(_ a: UInt32, _ b: UInt32) -> Double {
            let la = lum(a), lb = lum(b)
            return (max(la, lb) + 0.05) / (min(la, lb) + 0.05)
        }
        let minimo = max(1, colonne.count * righe.count / 100)
        let scritte = gruppi.filter { $0.capo != fondo.capo && $0.n >= minimo }
        guard let scritta = scritte.max(by: { rapporto($0.capo, fondo.capo) < rapporto($1.capo, fondo.capo) }) else { return nil }
        return rapporto(scritta.capo, fondo.capo)
    }

    /// La parte della cornice dove sta la scritta, in punti dall'angolo in alto a sinistra. Restano fuori le forme che contrastano per
    /// mestiere: di un pulsante il contorno e gli angoli, di una casella o di un'opzione il segno, di un menu le frecce, della riga di un
    /// libro il bordo e la barra della scelta. Di un testo si prende tutta la cornice.
    static func interno(_ el: XCUIElement) -> CGRect {
        let m = el.frame.size
        func senza(_ sinistra: CGFloat, _ destra: CGFloat, _ sopraESotto: CGFloat) -> CGRect {
            let s = min(sinistra, m.width / 4), d = min(destra, m.width / 4), v = min(sopraESotto, m.height / 4)
            return CGRect(x: s, y: v, width: m.width - s - d, height: m.height - v * 2)
        }
        switch el.elementType {
        case .button: return senza(12, 12, 6)
        case .radioButton, .checkBox: return senza(24, 0, 0)
        case .popUpButton, .menuButton: return senza(6, 28, 4)
        default: return el.identifier.hasPrefix("home.libro.") ? senza(12, 8, 5) : CGRect(origin: .zero, size: m)
        }
    }

    /// Un rilievo di contrasto dell'audit di sistema su un elemento in vista: si rimisura sulla fotografia (vedi `misura`); vero se
    /// la misura arriva alla soglia del testo, e allora il rilievo si scarta. Sempre scritto sul registro, col numero.
    static func smentito(_ el: XCUIElement, _ nome: String) -> Bool {
        let m = misura(el)
        let valore = m.map { String(format: "%.2f", $0) } ?? "null"
        print("RISULTATO audit_\(nome)_rimisura_foto {\"id\": \"\(el.identifier)\", \"cornice\": \"\(el.frame)\", \"rapporto\": \(valore), \"soglia\": \(sogliaTesto)}")
        return (m ?? 0) >= sogliaTesto
    }

    /// Le finestre che un audit misura anche quando sono davanti: ciò che un'altra finestra copre lì si misura quando tocca a loro. Sono la
    /// libreria e il libro, in ogni tema e in ogni atmosfera, nelle prove `test_temi_auditDellaHomeEDelLibro_…`, che controllano anche chi
    /// sta davanti. Il libro mancava: la prova della guida, la cui finestra copre un pezzo del documento, cadeva senza che l'app avesse un
    /// difetto (23 dicembre 2026).
    static let misurateDavanti: Set<String> = ["home.finestra", "lettura.finestra"]

    /// Un elemento d'una finestra dell'app coperta da un'altra finestra dell'app (per esempio il titolo della Home dietro la
    /// lettura): l'audit, e la fotografia dell'elemento, mostrano la finestra che lo copre. Torna l'identificatore della sua finestra,
    /// che si misura quando è davanti; `nil` se niente lo copre.
    static func coperto(_ el: XCUIElement, _ app: XCUIApplication) -> String? {
        // Le finestre dell'app dalla più avanti: l'elemento sta in una, e una di quelle davanti a lei gli passa sopra.
        let finestre = app.windows.allElementsBoundByIndex
        guard let sua = finestre.firstIndex(where: { contiene($0, el) }), sua > 0,
              finestre[..<sua].contains(where: { $0.frame.intersects(el.frame) }) else { return nil }
        return finestre[sua].identifier
    }

    /// Un elemento coperto si scrive sul registro e si conta; rosso se la sua finestra non è fra quelle misurate davanti, perché allora
    /// resterebbe senza misura.
    static func annotaCoperto(_ el: XCUIElement, _ finestra: String, _ nome: String) {
        print("RISULTATO audit_\(nome)_coperto {\"finestra\": \"\(finestra)\", \"id\": \"\(el.identifier)\", \"valore\": \"\(String(describing: el.value ?? "").prefix(60))\", \"cornice\": \"\(el.frame)\"}")
        XCTAssertTrue(misurateDavanti.contains(finestra), "coperto da un'altra finestra e mai misurato: \(el.elementType.rawValue) \(el.frame), finestra «\(finestra)»")
    }

    /// Prepara lo schermo per un audit: il puntatore fuori dalla finestra, poi la finestra ferma. Lanciata da xcodebuild con
    /// `TEST_RUNNER_SCABOMAC_AUDIT_SUBITO=1` (la prova vede `SCABOMAC_AUDIT_SUBITO`) non sposta il puntatore e non aspetta: per
    /// riprodurre il rilievo.
    static func preparaSchermo(_ app: XCUIApplication) {
        guard ProcessInfo.processInfo.environment["SCABOMAC_AUDIT_SUBITO"] != "1" else { return }
        parcheggiaPuntatore(app)
        aspettaFinestraFerma(app)
        // Dopo l'attesa il puntatore si ricontrolla e si scrive sul registro (rilievo S3 della seconda revisione): se è tornato sopra
        // una finestra dell'app, si sposta di nuovo.
        if !puntatoreFuori(app) {
            parcheggiaPuntatore(app)
            Thread.sleep(forTimeInterval: 0.3)
        }
        let p = posizionePuntatore()
        print("RISULTATO audit_puntatore {\"x\": \(Int(p.x)), \"y\": \(Int(p.y)), \"fuori_dalle_finestre\": \(puntatoreFuori(app))}")
    }

    /// Il disegno del puntatore col suo punto in `p`: dal punto in giù e a destra, una settantina di punti su questo Mac (il puntatore
    /// è ingrandito), con un margine.
    static func disegnoPuntatore(_ p: CGPoint) -> CGRect { CGRect(x: p.x - 5, y: p.y - 5, width: 60, height: 85) }

    /// Il punto del puntatore adesso, nelle coordinate delle prove (dall'alto a sinistra dello schermo principale).
    static func posizionePuntatore() -> CGPoint {
        let m = NSEvent.mouseLocation
        let schermo = NSScreen.screens.first?.frame ?? .zero
        return CGPoint(x: m.x - schermo.minX, y: schermo.maxY - m.y)
    }

    /// Se il disegno del puntatore sta fuori da tutte le finestre dell'app.
    static func puntatoreFuori(_ app: XCUIApplication) -> Bool {
        let disegno = disegnoPuntatore(posizionePuntatore())
        return !app.windows.allElementsBoundByIndex.map(\.frame).contains { $0.intersects(disegno) }
    }

    /// Il puntatore del mouse fuori da tutte le finestre dell'app, in un punto dello schermo libero. È la causa del rilievo di
    /// contrasto occasionale della finestra «Modelli e officina» (misurata il 20 dicembre 2026): l'audit misura il contrasto su ciò che
    /// lo schermo mostra, puntatore compreso, e il puntatore di questo Mac è grande. Col punto del puntatore dieci punti sopra la
    /// descrizione d'una voce, a metà larghezza, l'audit segnala quella descrizione (3 volte su 3, la stessa cornice del rilievo del
    /// 12 dicembre); con il puntatore altrove, mai (`test_diagnostica_puntatoreSopraIlTesto`). Nella registrazione dello schermo del
    /// 12 dicembre il puntatore stava sopra la scritta segnalata; il 20 ce l'aveva portato uno scorrimento della prova, che sposta il
    /// puntatore al centro dell'area. La fotografia d'un elemento (`screenshot()`) non mostra il puntatore: per questo la fotografia
    /// del rilievo era pulita. Il punto si sceglie guardando tutte le finestre dell'app, non solo quella in primo piano (l'audit le
    /// misura tutte: rilievo S1 della seconda revisione), e lontano dai bordi dello schermo, dove stanno la barra dei menu, il Dock e
    /// gli angoli attivi (rilievo S4).
    static func parcheggiaPuntatore(_ app: XCUIApplication) {
        let finestra = app.windows.element(boundBy: 0)
        guard finestra.exists, let schermo = NSScreen.screens.first?.frame else { return }
        let f = finestra.frame
        let finestre = app.windows.allElementsBoundByIndex.map(\.frame).filter { !$0.isEmpty }
        let unione = finestre.reduce(f) { $0.union($1) }
        let utile = CGRect(origin: .zero, size: schermo.size).insetBy(dx: 15, dy: 40)
        func libero(_ p: CGPoint) -> Bool {
            let disegno = disegnoPuntatore(p)
            return utile.contains(disegno) && !finestre.contains { $0.intersects(disegno) }
        }
        let candidati = [
            CGPoint(x: unione.minX - 70, y: unione.minY + 10), CGPoint(x: unione.maxX + 15, y: unione.minY + 10),
            CGPoint(x: unione.minX + 10, y: unione.maxY + 15), CGPoint(x: unione.minX + 10, y: unione.minY - 95),
            CGPoint(x: utile.minX + 5, y: utile.midY), CGPoint(x: utile.maxX - 60, y: utile.midY),
            CGPoint(x: utile.midX, y: utile.maxY - 85), CGPoint(x: utile.midX, y: utile.minY + 5),
        ]
        // Se nessun punto è libero, il ripiego: il bordo destro dello schermo a metà altezza, dove il disegno del puntatore esce quasi
        // tutto dallo schermo (rilievo T2 della terza revisione: prima il puntatore restava dov'era, spesso sopra il testo).
        let punto = candidati.first(where: libero) ?? CGPoint(x: schermo.width - 3, y: schermo.height / 2)
        if !libero(punto) {
            print("RISULTATO audit_puntatore {\"ripiego\": true, \"finestre\": \"\(finestre)\"}")
        }
        finestra.coordinate(withNormalizedOffset: .zero).withOffset(CGVector(dx: punto.x - f.minX, dy: punto.y - f.minY)).hover()
    }

    /// Aspetta che la finestra in primo piano stia ferma sullo schermo: quattro fotografie del suo riquadro di fila, a un quarto di
    /// secondo l'una dall'altra, uguali. Una precauzione (la causa del rilievo era il puntatore): l'audit misura ciò che lo schermo
    /// mostra in quel momento, e una finestra appena aperta esiste già nell'albero dell'accessibilità mentre compare, o uno
    /// scorrimento rimbalza. Quattro fotografie uguali coprono più di tre quarti di secondo. Entro dieci secondi; altrimenti l'audit
    /// parte comunque, e il registro lo dice.
    static func aspettaFinestraFerma(_ app: XCUIApplication, entro secondi: TimeInterval = 10) {
        let finestra = app.windows.element(boundBy: 0)
        let inizio = Date()
        var precedente: [UInt8]?
        var uguali = 0
        var ultima = 0.0
        while Date().timeIntervalSince(inizio) < secondi {
            let ora = finestra.exists ? pixel(finestra.screenshot().image) : nil
            if let p = precedente, let o = ora, p.count == o.count {
                ultima = parteUguale(p, o)
                uguali = ultima >= 0.999 ? uguali + 1 : 0
                if uguali >= 3 { break }
            } else {
                uguali = 0
            }
            precedente = ora
            Thread.sleep(forTimeInterval: 0.25)
        }
        print("RISULTATO audit_attesa_finestra {\"secondi\": \(String(format: "%.1f", Date().timeIntervalSince(inizio))), \"ferma\": \(uguali >= 3), \"uguaglianza\": \(String(format: "%.4f", ultima))}")
    }

    /// I pixel d'un'immagine, quattro byte ciascuno (rosso, verde, blu, alfa); `nil` se l'immagine non si legge.
    static func pixel(_ immagine: NSImage) -> [UInt8]? {
        guard let img = immagine.cgImage(forProposedRect: nil, context: nil, hints: nil),
              let spazio = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        var px = [UInt8](repeating: 0, count: img.width * img.height * 4)
        let disegnata = px.withUnsafeMutableBytes { buffer -> Bool in
            guard let ctx = CGContext(data: buffer.baseAddress, width: img.width, height: img.height, bitsPerComponent: 8,
                                      bytesPerRow: img.width * 4, space: spazio,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
            ctx.draw(img, in: CGRect(x: 0, y: 0, width: img.width, height: img.height))
            return true
        }
        return disegnata ? px : nil
    }

    /// La parte dei pixel uguali, a meno di dieci livelli per canale, fra due immagini della stessa misura: un pixel su quattro.
    static func parteUguale(_ a: [UInt8], _ b: [UInt8]) -> Double {
        var uguali = 0, tutti = 0
        for i in stride(from: 0, to: min(a.count, b.count) - 3, by: 16) {
            tutti += 1
            if abs(Int(a[i]) - Int(b[i])) <= 10, abs(Int(a[i + 1]) - Int(b[i + 1])) <= 10, abs(Int(a[i + 2]) - Int(b[i + 2])) <= 10 {
                uguali += 1
            }
        }
        return tutti > 0 ? Double(uguali) / Double(tutti) : 0
    }

    /// Un elemento si misura solo se è tutto in vista: dentro una finestra, non tagliato dal bordo della sua area di scorrimento né
    /// scorso tutto fuori dalla sua parte visibile, raggiungibile sullo schermo.
    static func inVista(_ el: XCUIElement, _ app: XCUIApplication) -> Bool {
        let f = el.frame
        let finestre = app.windows.allElementsBoundByIndex.map(\.frame)
        let aree = app.scrollViews.allElementsBoundByIndex
        return finestre.contains { $0.insetBy(dx: -1, dy: -1).contains(f) }
            // La SUA area: quella di un'altra finestra dell'app che gli passa dietro non lo taglia (giro dell'Ambra, 21 dicembre 2026: un
            // paragrafo del libro, con l'elenco della finestra principale sotto).
            && !aree.contains { $0.frame.intersects(f) && !$0.frame.insetBy(dx: -1, dy: -1).contains(f) && contiene($0, el) }
            // Un elemento d'un'area di scorrimento scorso tutto fuori dalla parte visibile non si vede, anche se la sua cornice sta
            // dentro la finestra: per esempio sotto il selettore delle schede, sopra l'area (manutenzione del 20 dicembre 2026,
            // finestra alta 620 punti riaperta dopo una rimisura: una voce del pannello passata sopra l'area).
            && !aree.contains { !$0.frame.intersects(f) && contiene($0, el) }
            && el.isHittable
    }

    /// Se l'elemento sta dentro l'area: una sola fotografia dell'albero dell'area, cercandovi un nodo dello stesso tipo, con la
    /// stessa etichetta, lo stesso valore e la stessa cornice.
    static func contiene(_ area: XCUIElement, _ el: XCUIElement) -> Bool {
        guard let radice = try? area.snapshot() else { return false }
        let f = el.frame, tipo = el.elementType, etichetta = el.label, valore = el.value.map { "\($0)" } ?? ""
        func cerca(_ nodo: XCUIElementSnapshot) -> Bool {
            (nodo.elementType == tipo && nodo.label == etichetta && (nodo.value.map { "\($0)" } ?? "") == valore && nodo.frame == f)
                || nodo.children.contains { cerca($0) }
        }
        return cerca(radice)
    }
}

extension XCTestCase {

    /// Gli elementi che l'audit ha trovato tagliati si portano in vista scorrendo la loro area e il contrasto si rimisura: nessuno
    /// di loro resta senza misura (revisione del giro della tappa A, rilievo R7). Dal 20 dicembre 2026 uno per volta, con un audit
    /// del contrasto per ciascuno appena è in vista e la finestra è ferma: lo scorrimento per un elemento può portarne fuori un altro,
    /// e gli elementi non hanno un nome unico per riconoscerli da un audit all'altro (più voci dicono «voce provvisoria»). Rosso se un
    /// elemento non è in vista quando parte il suo audit (rilievo R2 della revisione) o se, in vista, il contrasto non basta. Gli
    /// elementi che l'audit non vede perché stanno fuori dalla finestra non sono fra questi (limite che resta). Torna quanti elementi
    /// sono rimasti coperti da un'altra finestra dell'app, senza misura in questo audit (fino al 22 dicembre 2026 il registro diceva
    /// sempre zero, anche coi coperti saltati).
    @discardableResult
    func rimisuraContrastoInVista(_ app: XCUIApplication, _ nome: String, _ tagliati: [XCUIElement]) throws -> Int {
        var coperti = 0
        for (n, el) in tagliati.enumerated() {
            // Coperto da un'altra finestra dell'app (giro dell'overhaul, 21 dicembre 2026: il titolo della Home dietro la lettura): nessuno
            // scorrimento lo porta in vista. Prima si guarda questo: i dodici scorrimenti a vuoto erano metà del tempo di ogni tema.
            if let sua = AuditContrasto.coperto(el, app) {
                AuditContrasto.annotaCoperto(el, sua, nome)
                coperti += 1
                continue
            }
            if !AuditContrasto.inVista(el, app) {
                // L'area di scorrimento dell'elemento: nella finestra in primo piano (quella dell'audit; le finestre dell'app si
                // sovrappongono sullo schermo), la più vicina fra quelle che lo contengono in orizzontale (in verticale ne esce).
                let f = el.frame
                let candidate = app.windows.element(boundBy: 0).scrollViews.allElementsBoundByIndex
                    .filter { $0.frame.minX <= f.midX && f.midX <= $0.frame.maxX }
                func distanza(_ a: XCUIElement) -> CGFloat { max(0, a.frame.minY - f.maxY, f.minY - a.frame.maxY) }
                if let area = candidate.min(by: { distanza($0) < distanza($1) }) {
                    // Il verso secondo dove sta l'elemento: sotto l'area il contenuto sale, sopra scende. Passi di 200 punti non
                    // saltano la parte visibile, alta più di 400. (Prima si provavano sei passi in un verso e sei nell'altro: un
                    // elemento sopra l'area tornava al punto di partenza senza mai entrare in vista.)
                    let passo: CGFloat = f.midY < area.frame.midY ? 200 : -200
                    for _ in 0..<12 where !AuditContrasto.inVista(el, app) { area.scroll(byDeltaX: 0, deltaY: passo) }
                }
            }
            // Lo scorrimento ha portato il puntatore al centro dell'area, sopra il testo: si sposta fuori prima dell'audit.
            AuditContrasto.preparaSchermo(app)
            let portato = AuditContrasto.inVista(el, app)
            print("RISULTATO audit_rimisura_scorrimento {\"in_vista\": \(portato), \"cornice\": \"\(el.frame)\"}")
            XCTAssertTrue(portato, "elemento rimasto senza misura del contrasto: \(el.elementType.rawValue) \(el.frame)")
            guard portato else { continue }
            let aree = app.scrollViews.allElementsBoundByIndex.map { "\($0.frame)" }.joined(separator: "; ")
            try app.performAccessibilityAudit(for: .contrast) { issue in
                if let e = issue.element, !AuditContrasto.inVista(e, app) {
                    print("RISULTATO audit_\(nome)_tagliato_dopo {\"descrizione\": \"\(issue.detailedDescription)\", \"cornice\": \"\(e.frame)\", \"aree\": \"\(aree)\"}")
                    return true
                }
                if let e = issue.element, let sua = AuditContrasto.coperto(e, app) {
                    AuditContrasto.annotaCoperto(e, sua, nome)
                    return true
                }
                if let e = issue.element, AuditContrasto.smentito(e, nome) { return true }
                print("RISULTATO audit_\(nome)_in_vista {\"descrizione\": \"\(issue.detailedDescription)\", \"cornice\": \"\(issue.element?.frame ?? .zero)\", \"aree\": \"\(aree)\"}")
                let foto = XCTAttachment(screenshot: app.windows.element(boundBy: 0).screenshot())
                foto.name = "audit_\(nome)_rilievo_dopo_\(n)"
                foto.lifetime = .keepAlways
                self.add(foto)
                return false
            }
        }
        if !tagliati.isEmpty {
            print("RISULTATO audit_\(nome)_rimisurati {\"tagliati\": \(tagliati.count), \"coperti\": \(coperti)}")
        }
        return coperti
    }
}
