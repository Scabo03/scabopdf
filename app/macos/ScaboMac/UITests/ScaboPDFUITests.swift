//
//  ScaboPDFUITests.swift
//  ScaboMacUITests — i test d'interfaccia della Home, dell'importazione e della lettura di ScaboPDF per Mac (giro «app unica
//  per Mac, tappa A», 2026-11-08), visti DA FUORI come li vede un client d'accessibilità: il runner di XCUITest passa dallo
//  stesso servizio di sistema di VoiceOver (DISEGNO_LETTURA_MAC § 3.3). Nella modalità automazione, senza tasti sintetici fuori
//  da XCTest, sull'app già assemblata da `scripts/build_app.sh`, sempre sulla libreria di prova (`--libreria-di-prova`): la
//  libreria vera del Mac non si tocca.
//
//  Il libro è il PDF sintetico che l'app scrive da sé (`--libro-di-prova`, nessun testo dei volumi) oppure, per la misura da
//  fuori su un volume vero, un file messo dal laboratorio nel contenitore dell'app (variabile SCABOMAC_LIBRO; la descrizione
//  dalla vista la scrive l'app in SCABOMAC_DESCRIZIONE). Il runner non può scrivere nel laboratorio: i risultati escono sul
//  registro come righe «RISULTATO <nome> <json>».
//
import AppKit
import XCTest

final class ScaboPDFUITests: XCTestCase {

    private func app(_ argomenti: [String]) -> XCUIApplication {
        let path = ProcessInfo.processInfo.environment["SCABOMAC_APP"]
            ?? URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("build/ScaboPDF.app").path
        let a = XCUIApplication(url: URL(fileURLWithPath: path))
        a.launchArguments = argomenti
        return a
    }

    override func setUp() { continueAfterFailure = false }

    /// L'audit d'accessibilità del sistema, con ogni rilievo scritto sul registro (elemento e motivo) prima di fallire.
    /// `conFoglio`: mentre un foglio è aperto, macOS scurisce la finestra sotto (misurato l'8 novembre 2026: il testo delle righe
    /// della Home vi risulta grigio): il contrasto si misura allora sulla stessa finestra senza foglio, in un audit a parte, e
    /// qui si fanno tutti gli altri controlli. Torna quanti elementi sono rimasti coperti da un'altra finestra dell'app, senza misura del
    /// contrasto in questo audit.
    @discardableResult
    private func audit(_ app: XCUIApplication, _ nome: String, conFoglio: Bool = false) throws -> Int {
        let tipi: XCUIAccessibilityAuditType = conFoglio ? XCUIAccessibilityAuditType.all.subtracting(.contrast) : .all
        var tagliati: [XCUIElement] = [], coperti = 0
        // Il puntatore fuori dalla finestra e la finestra ferma prima dell'audit, e la regola dell'elemento in vista e la rimisura
        // comuni a `ScaboMacUITests` (`AuditContrasto`, manutenzione del 20 dicembre 2026: qui c'era una copia rimasta indietro).
        AuditContrasto.preparaSchermo(app)
        if ProcessInfo.processInfo.environment["SCABOMAC_FOTO_AUDIT"] == "1" {
            let foto = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            foto.name = "prima_dell_audit_\(nome)"
            foto.lifetime = .keepAlways
            add(foto)
        }
        try app.performAccessibilityAudit(for: tipi) { issue in
            let e = issue.element
            // Un rilievo di contrasto su un elemento che esce dalla cornice della sua finestra o dalla parte visibile della sua area
            // di scorrimento non è misurabile qui: l'audit fotografa un rettangolo quasi vuoto (misurato l'8 novembre 2026 sul
            // pannello dei modelli). Si annota e si rimisura dopo, con l'elemento portato in vista; ogni altro rilievo fa rosso.
            if issue.auditType == .contrast, let el = e, !AuditContrasto.inVista(el, app) {
                tagliati.append(el)
                print("RISULTATO audit_\(nome)_tagliato {\"descrizione\": \"\(issue.compactDescription)\", \"cornice\": \"\(el.frame)\"}")
                return true
            }
            // Coperto: la fotografia mostra la finestra che sta davanti (la riga della Home dietro un libro misurava 21:1, il bianco e nero
            // della pagina). Si misura quando la sua finestra è davanti.
            if issue.auditType == .contrast, let el = e, let sua = AuditContrasto.coperto(el, app) {
                AuditContrasto.annotaCoperto(el, sua, nome)
                coperti += 1
                return true
            }
            // In vista: la grana della fotografia sui fondi scuri può ingannare l'audit; si rimisura (`AuditContrasto.misura`).
            if issue.auditType == .contrast, let el = e, AuditContrasto.smentito(el, nome) { return true }
            print("RISULTATO audit_\(nome) {\"tipo\": \"\(issue.auditType.rawValue)\", \"descrizione\": \"\(issue.compactDescription)\", \"elemento\": \"\(e.map { "\($0.elementType.rawValue) id=\($0.identifier) label=\($0.label.prefix(40)) valore=\(String(describing: $0.value ?? "").prefix(40)) cornice=\($0.frame)" } ?? "-")\"}")
            // La fotografia dell'elemento segnalato, fra gli allegati della prova: dice che cosa l'audit ha misurato.
            print("RISULTATO audit_\(nome)_dettaglio {\"testo\": \"\(issue.detailedDescription.replacingOccurrences(of: "\"", with: "'"))\"}")
            if let el = e {
                let foto = XCTAttachment(screenshot: el.screenshot())
                foto.name = "audit_\(nome)_\(el.identifier)"
                foto.lifetime = .keepAlways
                self.add(foto)
            }
            return false
        }
        coperti += try rimisuraContrastoInVista(app, nome, tagliati)
        return coperti
    }

    /// Diagnostica a richiesta (SCABOMAC_ALBERI=1): gli alberi della Home e della finestra «Modelli e officina» sul registro.
    func test_diagnostica_alberi() throws {
        guard ProcessInfo.processInfo.environment["SCABOMAC_ALBERI"] == "1" else { throw XCTSkip("a richiesta") }
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        XCTAssertTrue(app.windows["home.finestra"].waitForExistence(timeout: 10))
        print("ALBERO home INIZIO\n\(app.debugDescription)\nALBERO FINE")
        app.typeKey("m", modifierFlags: [.command, .shift])
        XCTAssertTrue(app.windows["modelli.finestra"].waitForExistence(timeout: 10))
        print("ALBERO modelli INIZIO\n\(app.windows["modelli.finestra"].debugDescription)\nALBERO FINE")
    }

    /// Diagnostica a richiesta (TEST_RUNNER_SCABOMAC_ALBERI=1): le voci del menu «Finestra» con la lettura davanti e poi con la Home,
    /// per confrontare due versioni dell'app (giro dell'overhaul, 21 dicembre 2026: le voci dei pannelli).
    func test_diagnostica_menuFinestra() throws {
        guard ProcessInfo.processInfo.environment["SCABOMAC_ALBERI"] == "1" else { throw XCTSkip("a richiesta") }
        let app = app(["--libreria-di-prova", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        XCTAssertTrue(app.windows["lettura.finestra"].waitForExistence(timeout: 60))
        sleep(1)
        func voci(_ nome: String) {
            let titoli = app.menuBars.menuBarItems["Finestra"].menuItems.allElementsBoundByIndex.map { "\($0.identifier)=\($0.title)" }
            print("RISULTATO menu_finestra_\(nome) {\"voci\": \"\(titoli.joined(separator: "; "))\"}")
        }
        voci("lettura")
        app.windows["lettura.finestra"].typeKey("w", modifierFlags: [.command])
        XCTAssertTrue(app.windows["home.finestra"].waitForExistence(timeout: 10))
        sleep(1)
        voci("home")
    }

    /// Importa un file come farebbe l'utente: ⌘O, poi «Vai alla cartella» (⌘⇧G) col percorso, poi Invio. L'app nella sandbox legge
    /// solo i file scelti così (o quelli nel suo contenitore, che le prove non toccano).
    private func importaDalPannello(_ app: XCUIApplication, _ file: String) {
        XCTAssertTrue(app.windows["home.finestra"].waitForExistence(timeout: 30))
        app.typeKey("o", modifierFlags: .command)
        let pannello = app.sheets.firstMatch
        XCTAssertTrue(pannello.waitForExistence(timeout: 20), "il pannello d'apertura")
        app.typeKey("g", modifierFlags: [.command, .shift])
        let campo = pannello.textFields.firstMatch
        XCTAssertTrue(campo.waitForExistence(timeout: 10))
        campo.typeText(file + "\r")
        sleep(1)
        app.typeKey(.return, modifierFlags: [])
    }

    private func scrivi(_ nome: String, _ dati: [String: Any]) {
        let d = (try? JSONSerialization.data(withJSONObject: dati, options: [.sortedKeys])) ?? Data()
        print("RISULTATO \(nome) \(String(data: d, encoding: .utf8) ?? "{}")")
    }

    /// Il percorso dei contenitori dalla finestra all'elemento con l'identificatore dato (indentazione dell'albero del runner).
    private func percorso(in albero: String, finoA id: String) -> [String] {
        let righe = albero.components(separatedBy: "\n")
        guard let k = righe.firstIndex(where: { $0.contains("identifier: '\(id)'") }) else { return [] }
        func rientro(_ r: String) -> Int { r.prefix { $0 == " " }.count }
        var out = [righe[k].trimmingCharacters(in: .whitespaces)]
        var livello = rientro(righe[k])
        var j = k - 1
        while j >= 0 {
            let r = righe[j]
            if rientro(r) < livello, !r.trimmingCharacters(in: .whitespaces).isEmpty {
                out.insert(r.trimmingCharacters(in: .whitespaces), at: 0)
                livello = rientro(r)
                if r.contains("Window") { break }
            }
            j -= 1
        }
        return out.map { String($0.prefix(90)) }
    }

    func test_home_vuota_ordineDiLetturaEAudit() throws {
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        XCTAssertEqual(home.title, "ScaboPDF", "il titolo della Home, come la schermata dell'iPad")
        XCTAssertTrue(home.buttons["home.barra.importa"].exists, "«Importa un documento» nella barra")
        XCTAssertTrue(home.buttons["home.barra.modelli"].exists, "la finestra in più, «Modelli e officina»")
        // Da fuori danno il nome come titolo, come un pulsante di AppKit qualunque (una barra «solo icona» lo darebbe come descrizione).
        for (id, nome) in [("home.barra.importa", "Importa un documento"), ("home.barra.modelli", "Modelli e officina")] {
            XCTAssertEqual(home.buttons[id].title, nome)
            XCTAssertEqual(home.buttons[id].label, "")
        }
        XCTAssertTrue(home.staticTexts["home.vuota"].exists, "la libreria vuota lo dice")
        // Ordine: la barra (i comandi) viene prima del contenuto nell'albero della finestra.
        let albero = app.debugDescription
        let iBarra = albero.range(of: "home.barra.importa")?.lowerBound, iVuota = albero.range(of: "home.vuota")?.lowerBound
        XCTAssertNotNil(iBarra); XCTAssertNotNil(iVuota)
        if let a = iBarra, let b = iVuota { XCTAssertLessThan(a, b, "prima i comandi, poi il contenuto") }
        XCTAssertTrue(app.menuBars.menuBarItems["Archivio"].exists)
        XCTAssertTrue(app.menuBars.menuBarItems["Libro"].exists)
        XCTAssertTrue(app.menuBars.menuBarItems["Lettura"].exists)
        XCTAssertTrue(app.menuBars.menuBarItems["Finestra"].exists)
        // Le voci dei pannelli che il sistema mette nel menu «Finestra» (unire le finestre dei libri in una, la barra dei pannelli):
        // la barra del titolo trasparente le toglieva (giro dell'overhaul, 21 dicembre 2026), e qui si controlla che ci siano.
        for azione in ["mergeAllWindows:", "toggleTabBar:", "selectNextTab:"] {
            XCTAssertTrue(app.menuBars.menuBarItems["Finestra"].menuItems.matching(identifier: azione).firstMatch.exists, azione)
        }
        try audit(app, "home")
        scrivi("home_vuota", ["voci_barra_menu": app.menuBars.menuBarItems.allElementsBoundByIndex.map(\.title)])
    }

    /// Diagnostica a richiesta (SCABOMAC_ALBERI=1): tutti gli attributi con cui i pulsanti dell'app si presentano da fuori, per confrontare
    /// due versioni dell'app. VoiceOver legge gli stessi.
    func test_diagnostica_attributiDeiPulsanti() throws {
        guard ProcessInfo.processInfo.environment["SCABOMAC_ALBERI"] == "1" else { throw XCTSkip("a richiesta") }
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        app.typeKey(",", modifierFlags: [.command])
        XCTAssertTrue(app.windows["impostazioni.finestra"].waitForExistence(timeout: 10))
        for (finestra, id) in [(home, "home.barra.importa"), (home, "home.barra.modelli"), (app.windows["impostazioni.finestra"], "impostazioni.guida")] {
            let e = finestra.descendants(matching: .any)[id].firstMatch
            guard e.exists else { print("RISULTATO attributi \(id) assente"); continue }
            let tutti = (try? e.snapshot().dictionaryRepresentation).map { d in d.map { "\($0.key.rawValue)=\($0.value)" }.sorted().joined(separator: "; ") } ?? "-"
            print("RISULTATO attributi \(id) titolo=«\(e.title)» etichetta=«\(e.label)» valore=«\(String(describing: e.value ?? "nil"))» | \(tutti)")
        }
    }

    /// Il menu contestuale che macOS dà alla barra (icona e scritta, solo icona, solo scritta): in ogni modo i due comandi hanno un nome, fra
    /// titolo e descrizione (quinta revisione, 21 dicembre 2026).
    func test_barraDellaHome_ogniModoHaUnNome() throws {
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        func nomi(_ modo: String) {
            for (id, nome) in [("home.barra.importa", "Importa un documento"), ("home.barra.modelli", "Modelli e officina")] {
                let e = home.descendants(matching: .any)[id].firstMatch
                let c = e.exists ? e : home.toolbars.firstMatch.buttons[nome].firstMatch
                let (titolo, etichetta) = c.exists ? (c.title, c.label) : ("assente", "assente")
                print("RISULTATO barra_modo {\"modo\": \"\(modo)\", \"id\": \"\(id)\", \"titolo\": \"\(titolo)\", \"etichetta\": \"\(etichetta)\"}")
                XCTAssertTrue(titolo == nome || etichetta == nome, "\(modo): \(id) senza nome")
            }
        }
        nomi("di serie")
        let barra = home.toolbars.firstMatch
        func apriMenu() -> [XCUIElement] {
            barra.coordinate(withNormalizedOffset: CGVector(dx: 0.35, dy: 0.5)).rightClick()
            _ = app.menuItems.firstMatch.waitForExistence(timeout: 2)
            return barra.menuItems.allElementsBoundByIndex + home.menus.firstMatch.menuItems.allElementsBoundByIndex
        }
        let voci = apriMenu().filter(\.isHittable).map(\.title)
        print("RISULTATO barra_menu {\"voci\": \(voci)}")
        app.typeKey(.escape, modifierFlags: [])
        for voce in Set(voci).subtracting([""]).sorted() {
            guard let v = apriMenu().first(where: { $0.isHittable && $0.title == voce }) else { continue }
            v.click()
            Thread.sleep(forTimeInterval: 0.5)
            nomi(voce)
        }
    }

    /// Con la libreria di prova la finestra principale e «Modelli e officina» non lasciano misura e posto nelle preferenze, che sono quelle
    /// dell'app vera (21 dicembre 2026: una prova aveva lasciato la principale larga 97 punti; «Modelli e officina» dal 22 dicembre).
    func test_libreriaDiProva_nonToccaLeFinestreDiChiUsaLApp() throws {
        let app = app(["--libreria-di-prova"])
        defer { app.terminate() }
        let home = app.windows["home.finestra"], modelli = app.windows["modelli.finestra"]
        func apriHome() -> CGRect {
            app.launch()
            XCTAssertTrue(home.waitForExistence(timeout: 10))
            return home.frame
        }
        func apriModelli() -> CGRect {
            app.typeKey("m", modifierFlags: [.command, .shift])
            XCTAssertTrue(modelli.waitForExistence(timeout: 10))
            return modelli.frame
        }
        let laHome = apriHome()
        let angolo = home.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -2, dy: -2))
        angolo.click(forDuration: 0.3, thenDragTo: angolo.withOffset(CGVector(dx: -60, dy: -40)))
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertLessThan(home.frame.width, laHome.width - 30, "la prova deve averla stretta davvero")
        let iModelli = apriModelli()
        // Si sposta dal titolo, verso il centro dello schermo: può essere già alla misura più piccola.
        let schermo = try XCTUnwrap(NSScreen.main).frame
        let titolo = modelli.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0)).withOffset(CGVector(dx: 0, dy: 10))
        titolo.click(forDuration: 0.3, thenDragTo: titolo.withOffset(CGVector(dx: iModelli.midX < schermo.midX ? 60 : -60, dy: 0)))
        Thread.sleep(forTimeInterval: 0.6)
        XCTAssertGreaterThan(abs(modelli.frame.minX - iModelli.minX), 30, "la prova deve averla spostata davvero")
        app.terminate()
        XCTAssertEqual(apriHome(), laHome)
        XCTAssertEqual(apriModelli(), iModelli)
    }

    /// Col tema dal testo più grande i due comandi stanno interi nella barra; con la finestra stretta quanto si può, ciascuno è nella barra o
    /// nel menu in fondo alla barra, col suo nome.
    func test_barraDellaHome_testoGrandeEFinestraStretta() throws {
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"], impostazioni = app.windows["impostazioni.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        app.typeKey(",", modifierFlags: [.command])
        XCTAssertTrue(impostazioni.waitForExistence(timeout: 10))
        impostazioni.popUpButtons["impostazioni.tema"].click()
        let tema = app.menuItems.matching(NSPredicate(format: "title BEGINSWITH %@", "Testo grande")).firstMatch
        XCTAssertTrue(tema.waitForExistence(timeout: 5))
        tema.click()
        impostazioni.typeKey("w", modifierFlags: [.command])
        let comandi = [("home.barra.importa", "Importa un documento"), ("home.barra.modelli", "Modelli e officina")]
        func fotografa(_ nome: String) {
            let foto = XCTAttachment(screenshot: home.screenshot())
            foto.name = nome
            foto.lifetime = .keepAlways
            add(foto)
        }
        fotografa("barra_testo_grande")
        for (id, _) in comandi {
            let b = home.buttons[id]
            XCTAssertTrue(b.isHittable, id)
            XCTAssertTrue(home.toolbars.firstMatch.frame.contains(b.frame), "\(id) esce dalla barra: \(b.frame) in \(home.toolbars.firstMatch.frame)")
        }
        // Una scritta tagliata non cambia il nome per l'accessibilità: si vede dalla larghezza, e la prima scritta è la più lunga.
        XCTAssertGreaterThan(home.buttons[comandi[0].0].frame.width, home.buttons[comandi[1].0].frame.width + 10, "«\(comandi[0].1)» tagliato")
        // Dall'angolo in basso a destra, fino a una finestra larga 400 punti.
        let angolo = home.coordinate(withNormalizedOffset: CGVector(dx: 1, dy: 1)).withOffset(CGVector(dx: -2, dy: -2))
        angolo.click(forDuration: 0.3, thenDragTo: angolo.withOffset(CGVector(dx: 400 - home.frame.width, dy: 0)))
        Thread.sleep(forTimeInterval: 0.7)
        fotografa("barra_testo_grande_stretta")
        print("RISULTATO barra_stretta {\"larghezza\": \(home.frame.width), \"in_vista\": \(comandi.map { home.buttons[$0.0].exists && home.buttons[$0.0].isHittable })}")
        let fuori = comandi.filter { !(home.buttons[$0.0].exists && home.buttons[$0.0].isHittable) }
        if !fuori.isEmpty {
            let altri = home.toolbars.firstMatch.descendants(matching: .any).allElementsBoundByIndex
                .filter { [.popUpButton, .menuButton].contains($0.elementType) }
            print("RISULTATO barra_stretta_menu {\"candidati\": \(altri.map { "\($0.elementType.rawValue) \($0.title) \($0.label)" })}")
            let menu = try XCTUnwrap(altri.first, "nessun menu in fondo alla barra")
            menu.click()
            _ = app.menuItems.firstMatch.waitForExistence(timeout: 2)
            Thread.sleep(forTimeInterval: 0.5)
            let voci = menu.menuItems.allElementsBoundByIndex
            print("RISULTATO barra_stretta_voci {\"voci\": \(voci.map(\.title))}")
            for (id, nome) in fuori {
                XCTAssertTrue(voci.contains { $0.title == nome && $0.isEnabled && $0.isHittable }, "\(id) non è nel menu")
            }
            app.typeKey(.escape, modifierFlags: [])
        }
    }

    /// Le parti che si fermano quando un'altra finestra è davanti: la Home si muove da finestra principale, si ferma sotto un foglio e accanto
    /// a un libro, e riprende dopo. Le decorazioni non esistono per l'accessibilità, quindi lo dice il diario dell'app (SCABOMAC_DIARIO, un
    /// percorso nella cartella dei diari): qui si fanno i gesti e se ne scrive l'ora, il laboratorio legge il diario e confronta.
    func test_decorazioni_gestiPerIlDiario() throws {
        guard let diario = ProcessInfo.processInfo.environment["SCABOMAC_DIARIO"], ProcessInfo.processInfo.environment["SCABOMAC_DECORAZIONI"] == "1" else {
            throw XCTSkip("a richiesta: SCABOMAC_DECORAZIONI=1 e SCABOMAC_DIARIO=<percorso>")
        }
        let app = app(["--libreria-di-prova", "--diario", diario])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        func gesto(_ nome: String, _ secondi: TimeInterval = 3) {
            print("RISULTATO gesto \(nome) \(Date().timeIntervalSince1970)")
            Thread.sleep(forTimeInterval: secondi)
        }
        gesto("home_principale", 4)
        app.typeKey("o", modifierFlags: .command)   // il pannello d'apertura è un foglio della Home
        XCTAssertTrue(app.sheets.firstMatch.waitForExistence(timeout: 20))
        gesto("foglio_aperto")
        app.typeKey(.escape, modifierFlags: [])
        let chiuso = NSPredicate(format: "exists == false")
        wait(for: [XCTNSPredicateExpectation(predicate: chiuso, object: app.sheets.firstMatch)], timeout: 10)
        gesto("foglio_chiuso")
        app.typeKey(",", modifierFlags: [.command])   // un'altra finestra dell'app diventa la principale
        XCTAssertTrue(app.windows["impostazioni.finestra"].waitForExistence(timeout: 10))
        gesto("altra_finestra_davanti")
        app.windows["impostazioni.finestra"].typeKey("w", modifierFlags: [.command])
        gesto("home_di_nuovo_principale")
        Thread.sleep(forTimeInterval: 2.5)   // il diario si scrive ogni due secondi
    }

    /// Lo stesso accanto a un libro aperto.
    func test_decorazioni_accantoAUnLibro_perIlDiario() throws {
        guard let diario = ProcessInfo.processInfo.environment["SCABOMAC_DIARIO_LIBRO"], ProcessInfo.processInfo.environment["SCABOMAC_DECORAZIONI"] == "1" else {
            throw XCTSkip("a richiesta: SCABOMAC_DECORAZIONI=1 e SCABOMAC_DIARIO_LIBRO=<percorso>")
        }
        let app = app(["--libreria-di-prova", "--libro-di-prova", "--diario", diario])
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60))
        print("RISULTATO gesto libro_aperto \(Date().timeIntervalSince1970)")
        Thread.sleep(forTimeInterval: 4)
        XCTAssertTrue(app.windows["home.finestra"].exists, "la Home resta accanto al libro")
        lettura.typeKey("w", modifierFlags: [.command])
        XCTAssertTrue(app.windows["home.finestra"].waitForExistence(timeout: 10))
        print("RISULTATO gesto libro_chiuso \(Date().timeIntervalSince1970)")
        Thread.sleep(forTimeInterval: 5.5)
    }

    /// Il primo avvio (decisione 49): cinque temi descritti a parole, le frecce passano dall'uno all'altro, i comandi dell'app aspettano,
    /// Invio conferma e arriva la Home.
    func test_primoAvvio_sceltaDaTastiera_poiLaHome() throws {
        let app = app(["--libreria-di-prova", "--primo-avvio"])
        app.launch()
        defer { app.terminate() }
        let finestra = app.windows["primoAvvio.finestra"]
        XCTAssertTrue(finestra.waitForExistence(timeout: 10))
        XCTAssertFalse(app.windows["home.finestra"].exists, "prima si sceglie")
        let nomi = ["Segui il sistema", "Scuro ad alto contrasto", "Chiaro e caldo", "Testo grande", "Calma"]
        let opzioni = (0..<5).map { finestra.radioButtons["primoAvvio.tema.\($0)"] }
        for (o, nome) in zip(opzioni, nomi) {
            XCTAssertTrue(o.exists, nome)
            XCTAssertTrue(o.label.hasPrefix(nome) && o.label.contains(". "), "nome e descrizione insieme: \(o.label)")
        }
        XCTAssertEqual(opzioni[0].value as? Int, 1, "si parte da «Segui il sistema»")
        // Da fuori macOS mette fra i testi anche il titolo della barra: contano le scritte dell'app.
        let scritte = finestra.staticTexts.allElementsBoundByIndex.map { "\($0.value ?? "")" }
        scrivi("primo_avvio", ["scritte": scritte, "opzioni": opzioni.map(\.label)])
        XCTAssertEqual(scritte.filter { $0 != "Come vuoi leggere?" }.count, 2, "la domanda e che cosa si potrà fare dopo; le descrizioni le dicono già i pulsanti")
        XCTAssertLessThanOrEqual(scritte.filter { $0 == "Come vuoi leggere?" }.count, 1, "il titolo una volta sola")
        try audit(app, "primo_avvio")
        app.typeKey(.downArrow, modifierFlags: [])
        app.typeKey(.downArrow, modifierFlags: [])
        XCTAssertEqual(opzioni[2].value as? Int, 1, "le frecce passano da un tema all'altro")
        try audit(app, "primo_avvio_crema")
        app.typeKey("o", modifierFlags: .command)
        XCTAssertFalse(app.sheets.firstMatch.waitForExistence(timeout: 2), "i comandi dell'app aspettano la scelta")
        app.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(app.windows["home.finestra"].waitForExistence(timeout: 10))
        XCTAssertFalse(finestra.exists)
        app.typeKey(",", modifierFlags: [.command])
        let tema = app.windows["impostazioni.finestra"].popUpButtons["impostazioni.tema"]
        XCTAssertTrue(tema.waitForExistence(timeout: 10))
        XCTAssertTrue((tema.value as? String ?? "").hasPrefix("Chiaro e caldo"), "la scelta è rimasta")
    }

    /// Ogni tema passa l'audit di sistema nella finestra principale e in un libro, in ogni atmosfera; e non cambia ciò che VoiceOver trova.
    /// Prima col libro davanti, che copre una parte della libreria; poi, chiuso il libro, con la libreria sola, dove niente resta coperto
    /// (dal giro «verifiche e rifiniture», 22 dicembre 2026: prima, nei cinque temi, titolo e righe della libreria restavano sempre senza
    /// misura). Una prova per atmosfera: tutte e tre in una sola, quindici temi con un audit e un albero ciascuno, l'esecutore delle prove si
    /// è chiuso a metà della terza (22 dicembre 2026).
    func test_temi_auditDellaHomeEDelLibro_acido() throws { try temiAudit("Acido") }
    func test_temi_auditDellaHomeEDelLibro_ambra() throws { try temiAudit("Ambra") }
    func test_temi_auditDellaHomeEDelLibro_elettrico() throws { try temiAudit("Elettrico") }

    private func temiAudit(_ atmosfera: String) throws {
        let app = app(["--libreria-di-prova", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"], home = app.windows["home.finestra"], impostazioni = app.windows["impostazioni.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60))
        let primo = lettura.descendants(matching: .any).matching(identifier: "lettura.elemento.0").firstMatch
        XCTAssertTrue(primo.waitForExistence(timeout: 10))
        func elementi() -> [String] {
            lettura.groups["Testo del documento"].descendants(matching: .any).allElementsBoundByIndex.map { "\($0.elementType.rawValue)|\($0.identifier)|\($0.label)|\($0.value ?? "")" }
        }
        let prima = elementi()
        XCTAssertGreaterThan(prima.count, 5)
        func scegli(_ menu: String, _ voce: String) {
            app.typeKey(",", modifierFlags: [.command])
            XCTAssertTrue(impostazioni.waitForExistence(timeout: 10))
            let m = impostazioni.popUpButtons[menu]
            m.click()
            let v = app.menuItems.matching(NSPredicate(format: "title BEGINSWITH %@", voce + ",")).firstMatch
            XCTAssertTrue(v.waitForExistence(timeout: 5), voce)
            v.click()
            impostazioni.typeKey("w", modifierFlags: [.command])
        }
        scegli("impostazioni.aspetto.atmosphere", atmosfera)
        let temi = ["Scuro ad alto contrasto", "Chiaro e caldo", "Testo grande", "Calma", "Segui il sistema"]
        func scegliTema(_ tema: String) {
            let intero = ["Chiaro e caldo": "Chiaro e caldo, lettura riposante", "Testo grande": "Testo grande, contrasto massimo", "Calma": "Calma, poche distrazioni"][tema] ?? tema
            scegli("impostazioni.tema", intero)
        }
        for tema in temi {
            scegliTema(tema)
            XCTAssertEqual(elementi().count, prima.count, tema)
            XCTAssertEqual(elementi().map { $0.split(separator: "|", omittingEmptySubsequences: false).dropFirst().joined(separator: "|") },
                           prima.map { $0.split(separator: "|", omittingEmptySubsequences: false).dropFirst().joined(separator: "|") }, "\(tema): le stesse parole")
            // Il libro è davanti, e quindi misurato tutto: ci contano gli audit che lo trovano coperto (`AuditContrasto.misurateDavanti`).
            XCTAssertEqual(app.windows.element(boundBy: 0).identifier, "lettura.finestra", "\(tema): il libro è la finestra davanti")
            try audit(app, "tema_\(atmosfera)_\(tema)")
        }
        XCTAssertTrue(home.exists)
        lettura.typeKey("w", modifierFlags: [.command])
        XCTAssertTrue(lettura.waitForNonExistence(timeout: 10), "il libro si chiude e resta la libreria")
        let riga = home.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.libro.")).firstMatch
        for tema in temi {
            scegliTema(tema)
            XCTAssertTrue(riga.isHittable, "\(tema): la riga del libro è in vista")
            XCTAssertEqual(try audit(app, "libreria_\(atmosfera)_\(tema)"), 0, "\(tema): con la libreria sola niente resta coperto")
        }
    }

    /// Le scelte dell'aspetto (decisioni 48 e 49): si trovano, si scelgono da menu, valgono subito e non aggiungono né tolgono niente a
    /// ciò che VoiceOver trova nella Home.
    func test_impostazioni_aspetto_scelteEAudit() throws {
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        func elementi() -> [String] {
            // Senza ciò che sta dentro i comandi della finestra del sistema (chiudi, riduci, a tutto schermo): sotto il pulsante verde
            // macOS mette ora uno ora due gruppi, da solo (misurato il 21 dicembre 2026: alberi identici, conteggio diverso).
            let sistema = home.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "_XCUI:")).allElementsBoundByIndex.map(\.frame)
            return home.descendants(matching: .any).allElementsBoundByIndex
                .filter { e in !(e.elementType == .group && sistema.contains { $0.contains(e.frame) }) }
                .map { "\($0.elementType.rawValue)|\($0.identifier)|\($0.label)|\($0.title)" }
        }
        let prima = elementi()
        let alberoPrima = home.debugDescription
        XCTAssertFalse(prima.isEmpty)
        app.typeKey(",", modifierFlags: [.command])
        let impostazioni = app.windows["impostazioni.finestra"]
        XCTAssertTrue(impostazioni.waitForExistence(timeout: 10))
        for (asse, nome, scelta) in [("tema", "Tema", "Scuro ad alto contrasto"), ("aspetto.atmosphere", "Atmosfera", "Ambra"),
                                     ("aspetto.decorations", "Decorazioni", "Nessuna"), ("aspetto.buttons", "Pulsanti", "Solo contorno"),
                                     ("aspetto.brightness", "Luminosità del testo", "Massima")] {
            let menu = impostazioni.popUpButtons["impostazioni.\(asse)"]
            XCTAssertTrue(menu.exists, nome)
            XCTAssertEqual(menu.label, nome)
            XCTAssertEqual(impostazioni.staticTexts.matching(NSPredicate(format: "value == %@", nome)).count, 0, "\(nome): si sente una volta sola, dal menu")
            menu.click()
            // Le voci hanno anche la spiegazione sotto il nome (il sottotitolo), e il loro titolo per l'accessibilità è «nome,
            // spiegazione»: si cercano dal nome, nel menu aperto.
            let voce = app.menuItems.matching(NSPredicate(format: "title BEGINSWITH %@", scelta + ",")).firstMatch
            if !voce.waitForExistence(timeout: 5) {
                let voci = app.menuItems.allElementsBoundByIndex.filter(\.isHittable).map { "\($0.title)|\($0.label)" }
                print("RISULTATO impostazioni_voci {\"cercata\": \"\(scelta)\", \"voci\": \"\(voci.joined(separator: "; "))\"}")
            }
            XCTAssertTrue(voce.exists, scelta)
            voce.click()
            // Il valore detto da VoiceOver: il nome della scelta, poi la sua spiegazione.
            let valore = menu.value as? String ?? ""
            XCTAssertTrue(valore.hasPrefix(scelta + ","), valore)
        }
        try audit(app, "impostazioni_aspetto")
        impostazioni.typeKey("w", modifierFlags: [.command])
        let dopo = elementi()
        if dopo != prima { print("ALBERO home_prima INIZIO\n\(alberoPrima)\nALBERO FINE\nALBERO home_dopo INIZIO\n\(home.debugDescription)\nALBERO FINE") }
        XCTAssertEqual(dopo, prima, "la Home per VoiceOver è la stessa, con e senza decorazioni")
    }

    func test_importazione_libroDiProva_lettura_menu_audit() throws {
        let app = app(["--libreria-di-prova", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60), "dopo l'importazione si apre la lettura, come sull'iPad")
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 10), "il gruppo «Testo del documento»")
        // Gli elementi del testo per identificatore: dal giro «ScaboPDF per Mac su TestFlight» (2026-11-12) i titoli hanno il ruolo
        // d'intestazione (una forma sola dal 18 novembre 2026, la variante C di allora) e non sono più fra i testi statici; il testo del titolo è nella descrizione,
        // senza la qualifica del modulo, che dice VoiceOver.
        let testi = gruppo.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "lettura.elemento."))
        let n = testi.count
        XCTAssertGreaterThanOrEqual(n, 10)
        let primo = gruppo.descendants(matching: .any).matching(identifier: "lettura.elemento.0").firstMatch
        XCTAssertTrue(primo.waitForExistence(timeout: 5))
        let valorePrimo = primo.label
        XCTAssertFalse(valorePrimo.isEmpty, "il titolo ha il suo testo")
        XCTAssertFalse(valorePrimo.hasPrefix("Intestazione di livello"), "la qualifica la dice VoiceOver, una volta sola: \(valorePrimo)")
        XCTAssertGreaterThanOrEqual(gruppo.staticTexts.count, 10, "i capoversi e le note restano testi statici")
        // Il libro è entrato nella libreria: la Home lo elenca.
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.exists)
        XCTAssertGreaterThanOrEqual(home.tables["home.libri"].tableRows.count, 1)
        // Il menu «Lettura» con le sue scorciatoie (DISEGNO § 5.2).
        app.menuBars.menuBarItems["Lettura"].click()
        let voci = app.menuBars.menuBarItems["Lettura"].menuItems
        let titoli = voci.allElementsBoundByIndex.map(\.title).filter { !$0.isEmpty }
        XCTAssertEqual(titoli, ["Nota e richiamo", "Intestazione successiva", "Intestazione precedente", "Leggi la tabella", "Estrai come immagine",
                                "Salta la risorsa", "Salta la bibliografia"])
        // Le scorciatoie (⌘J, ⌥⌘↓, ⌥⌘↑) le prova il test d'unità del menu: il runner non le espone.
        app.typeKey(.escape, modifierFlags: [])
        // Contenitori: dalla finestra al primo elemento.
        let albero = app.debugDescription
        let via = percorso(in: albero, finoA: "lettura.elemento.0")
        XCTAssertFalse(via.isEmpty)
        try audit(app, "lettura")
        scrivi("lettura_sintetica", ["elementi_da_fuori": n, "primo": String(valorePrimo.prefix(40)),
                                     "percorso_finestra_primo_elemento": via, "profondita": max(0, via.count - 1),
                                     "menu_lettura": titoli])
    }

    func test_libroGiaPresente_poiEliminazioneConConferma() throws {
        // Primo lancio: la libreria di prova vuota, il libro importato.
        let primo = app(["--libreria-di-prova", "--libro-di-prova"])
        primo.launch()
        XCTAssertTrue(primo.windows["lettura.finestra"].waitForExistence(timeout: 60))
        primo.terminate()
        // Secondo lancio, la stessa libreria: lo stesso file è riconosciuto dall'impronta.
        let app = app(["--libreria-di-prova-continua", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        let domanda = app.staticTexts["Questo libro è già nella tua libreria"]
        XCTAssertTrue(domanda.waitForExistence(timeout: 30), "«Libro già presente», con le parole dell'iPad")
        XCTAssertTrue(app.buttons["Apri il libro che hai già"].exists)
        XCTAssertTrue(app.buttons["Importa come copia a parte"].exists)
        XCTAssertTrue(app.buttons["Annulla"].exists)
        try audit(app, "doppione", conFoglio: true)
        app.buttons["Apri il libro che hai già"].click()
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 30), "si apre il libro che c'era")
        lettura.typeKey("w", modifierFlags: [.command])
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 10))
        XCTAssertEqual(home.tables["home.libri"].tableRows.count, 1, "un libro solo: nessuna copia")
        try audit(app, "home_con_libro")   // il contrasto delle righe, senza fogli
        app.terminate()

        // Terzo lancio: lo stesso file importato come copia a parte. Le due righe dicono le stesse parole, e all'apertura è scelta la prima:
        // cliccando la seconda deve andarsene lei (con un libro solo la prova passava anche se il clic non sceglieva niente, giro
        // «verifiche e rifiniture», 22 dicembre 2026).
        let due = self.app(["--libreria-di-prova-continua", "--libro-di-prova"])
        due.launch()
        defer { due.terminate() }
        let copia = due.buttons["Importa come copia a parte"]
        XCTAssertTrue(copia.waitForExistence(timeout: 30))
        copia.click()
        XCTAssertTrue(due.windows["lettura.finestra"].waitForExistence(timeout: 60), "la copia si apre")
        due.windows["lettura.finestra"].typeKey("w", modifierFlags: [.command])
        let libreria = due.windows["home.finestra"]
        XCTAssertTrue(libreria.waitForExistence(timeout: 10))
        let scritte = libreria.tables["home.libri"].descendants(matching: .any)
        func libri() -> [String] {
            scritte.matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.libro.")).allElementsBoundByIndex.map(\.identifier)
        }
        let prima = libri()
        XCTAssertEqual(Set(prima).count, 2, "il libro e la sua copia: \(prima)")

        /// Sceglie la riga, apre la domanda dal menu «Libro» (l'eliminazione definitiva, con la conferma in prosa) e risponde.
        func elimina(_ libro: String, poi risposta: String) throws {
            // Il clic sulla scritta della riga, dove clicca chi guarda: dal riquadro della decisione 48 XCTest dà la riga intera per
            // «non colpibile» nello stesso punto in cui la sua scritta lo è (misurato il 21 dicembre 2026), e la riga si sceglie uguale.
            let scritta = scritte.matching(identifier: libro).firstMatch
            XCTAssertTrue(scritta.isHittable)
            scritta.click()
            due.menuBars.menuBarItems["Libro"].click()
            let voce = due.menuBars.menuBarItems["Libro"].menuItems["Elimina definitivamente…"]
            XCTAssertTrue(voce.waitForExistence(timeout: 5))
            let attiva = expectation(for: NSPredicate(format: "isEnabled == true"), evaluatedWith: voce)
            wait(for: [attiva], timeout: 10)
            voce.click()
            let domanda = due.staticTexts["Eliminare definitivamente?"]
            XCTAssertTrue(domanda.waitForExistence(timeout: 10))
            if risposta == "Annulla" { try audit(due, "elimina", conFoglio: true) }
            due.buttons[risposta].click()
            XCTAssertTrue(domanda.waitForNonExistence(timeout: 10))
        }
        try elimina(prima[1], poi: "Annulla")
        XCTAssertEqual(libri(), prima, "«Annulla» non toglie niente")
        try elimina(prima[1], poi: "Elimina definitivamente")
        XCTAssertEqual(libri(), [prima[0]], "se ne va il libro cliccato, e solo lui")
        try elimina(prima[0], poi: "Elimina definitivamente")
        XCTAssertTrue(libreria.staticTexts["home.vuota"].waitForExistence(timeout: 10), "la libreria è di nuovo vuota")
    }

    func test_tastiera_titoloSuccessivoEFuoco() throws {
        let app = app(["--libreria-di-prova", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60))
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 10))
        // Freccia giù sposta il fuoco di un elemento; ⌥⌘↓ va al titolo successivo (il menu «Lettura»).
        lettura.typeKey(.downArrow, modifierFlags: [])
        lettura.typeKey(.downArrow, modifierFlags: [.command, .option])
        let col = gruppo.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
        var identificatore = ""
        if col.waitForExistence(timeout: 5) { identificatore = col.identifier }
        scrivi("tastiera", ["elemento_col_fuoco": identificatore])
        XCTAssertEqual(identificatore, "lettura.elemento.4", "il fuoco è sul titolo successivo, quello del secondo capitolo")
    }

    /// ⌘J con un tasto vero (giro «prova 4, segnalibri e sigle», 2026-11-11): nel diario delle prove 3 rifatta e 4 nessun ⌘J è
    /// arrivato all'app con VoiceOver acceso. Senza VoiceOver la scorciatoia deve arrivare: dal capoverso col richiamo della nota 1
    /// alla sua nota e ritorno, come la voce «Nota e richiamo» del menu. Gli elementi si riconoscono dall'identificatore (titolo
    /// 0, capoverso col richiamo 1, nota 2 nel libro sintetico), non dalle parole: così il test non dipende dall'annuncio delle
    /// note a voce. Se passa, la via dei tasti dell'app funziona a VoiceOver spento.
    func test_tastiera_notaERichiamo() throws {
        let app = app(["--libreria-di-prova", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60))
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 10))
        func colFuoco() -> String {
            let e = gruppo.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            return e.waitForExistence(timeout: 5) ? e.identifier : ""
        }
        // Dal titolo del primo capitolo al capoverso col richiamo della nota 1, poi ⌘J: la nota; ⌘J di nuovo: il capoverso.
        lettura.typeKey(.downArrow, modifierFlags: [])
        let capoverso = colFuoco()
        lettura.typeKey("j", modifierFlags: [.command])
        let nota = colFuoco()
        lettura.typeKey("j", modifierFlags: [.command])
        let ritorno = colFuoco()
        scrivi("tastiera_nota", ["capoverso": capoverso, "nota": nota, "ritorno": ritorno])
        XCTAssertEqual(capoverso, "lettura.elemento.1", "dopo Freccia giù il fuoco è sul capoverso col richiamo")
        XCTAssertEqual(nota, "lettura.elemento.2", "⌘J porta alla nota di quel richiamo")
        XCTAssertEqual(ritorno, "lettura.elemento.1", "⌘J di nuovo riporta al capoverso col richiamo")
    }

    /// I titoli avanti e indietro con i tasti veri, e il diario dei tasti (giro «comandi da tastiera e VoiceOver sul Mac»,
    /// 2026-11-11): ⌥⌘↓ due volte e ⌥⌘↑ una, dal titolo del primo capitolo: titoli 4, 8 e di nuovo 4 del libro sintetico (per
    /// identificatore). Con SCABOMAC_DIARIO (un percorso nel contenitore dell'app, dato dal laboratorio) l'app tiene il diario
    /// delle prove: il laboratorio controlla poi che i tasti vi siano arrivati coi loro comandi, la stessa traccia che leggerà
    /// nella prova d'orecchio 6, con VoiceOver acceso.
    func test_tastiera_titoliAvantiEIndietro_eDiarioDeiTasti() throws {
        var argomenti = ["--libreria-di-prova", "--libro-di-prova"]
        let diario = ProcessInfo.processInfo.environment["SCABOMAC_DIARIO"]
        if let d = diario { argomenti += ["--diario", d] }
        let app = app(argomenti)
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60))
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 10))
        func colFuoco() -> String {
            let e = gruppo.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            return e.waitForExistence(timeout: 5) ? e.identifier : ""
        }
        lettura.typeKey(.downArrow, modifierFlags: [.command, .option])
        let primo = colFuoco()
        lettura.typeKey(.downArrow, modifierFlags: [.command, .option])
        let secondo = colFuoco()
        lettura.typeKey(.upArrow, modifierFlags: [.command, .option])
        let indietro = colFuoco()
        scrivi("tastiera_titoli", ["primo": primo, "secondo": secondo, "indietro": indietro, "diario": diario == nil ? "no" : "sì"])
        XCTAssertEqual(primo, "lettura.elemento.4", "⌥⌘↓: il titolo del secondo capitolo")
        XCTAssertEqual(secondo, "lettura.elemento.8", "⌥⌘↓ di nuovo: il titolo del terzo")
        XCTAssertEqual(indietro, "lettura.elemento.4", "⌥⌘↑: di nuovo il titolo del secondo")
        if diario != nil { Thread.sleep(forTimeInterval: 2.5) }   // il diario si scrive ogni due secondi
    }

    /// Le scorciatoie alternative dei titoli, ⌃⌘↓ e ⌃⌘↑ (giro «titoli di VoiceOver: le varianti», 2026-11-12, DISEGNO § 5.5),
    /// con tasti veri: la vista di lettura le prende (non sono voci del menu) e fa lo stesso comando di ⌥⌘↓ e ⌥⌘↑.
    func test_tastiera_titoliConControlComando_alternativa() throws {
        var argomenti = ["--libreria-di-prova", "--libro-di-prova"]
        let diario = ProcessInfo.processInfo.environment["SCABOMAC_DIARIO"]
        if let d = diario { argomenti += ["--diario", d] }
        let app = app(argomenti)
        app.launch()
        defer { app.terminate() }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 60))
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 10))
        func colFuoco() -> String {
            let e = gruppo.descendants(matching: .any).matching(NSPredicate(format: "hasKeyboardFocus == true")).firstMatch
            return e.waitForExistence(timeout: 5) ? e.identifier : ""
        }
        lettura.typeKey(.downArrow, modifierFlags: [.command, .control])
        let primo = colFuoco()
        lettura.typeKey(.downArrow, modifierFlags: [.command, .control])
        let secondo = colFuoco()
        lettura.typeKey(.upArrow, modifierFlags: [.command, .control])
        let indietro = colFuoco()
        scrivi("tastiera_titoli_alternativa", ["primo": primo, "secondo": secondo, "indietro": indietro])
        XCTAssertEqual(primo, "lettura.elemento.4", "⌃⌘↓: il titolo del secondo capitolo")
        XCTAssertEqual(secondo, "lettura.elemento.8", "⌃⌘↓ di nuovo: il titolo del terzo")
        XCTAssertEqual(indietro, "lettura.elemento.4", "⌃⌘↑: di nuovo il titolo del secondo")
        if diario != nil { Thread.sleep(forTimeInterval: 2.5) }   // il diario si scrive ogni due secondi
    }

    /// La misura da fuori su un volume vero (a richiesta: SCABOMAC_LIBRO e SCABOMAC_DESCRIZIONE, percorsi nel contenitore).
    /// LA SCANSIONE NELL'APP VERA (giro «modelli e scansioni», 2026-11-18; LAYER2 § 12.16, decisione 21), sulla libreria di
    /// prova. La scansione sintetica (`--scansione-di-prova`) o, con `SCABOMAC_SCANSIONE`, un file vero scelto dal pannello
    /// d'apertura come farebbe l'utente. La schermata dice che è una scansione, mostra i lettori col predefinito già scelto e
    /// «Avvia»; l'audit di sistema; il lettore di `SCABOMAC_LETTORE` (predefinito: quello della schermata); la lettura si apre e
    /// la riga della libreria dice da dove viene il testo. I tempi vanno nel registro (RISULTATO).
    func test_scansione_schermataDelLettore_audit_letturaERiga() throws {
        let env = ProcessInfo.processInfo.environment
        let file = env["SCABOMAC_SCANSIONE"]
        let app = app(file == nil ? ["--libreria-di-prova", "--scansione-di-prova"] : ["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        if let file { importaDalPannello(app, file) }
        let foglio = app.descendants(matching: .any)["scansione.finestra"]
        XCTAssertTrue(foglio.waitForExistence(timeout: 60), "la schermata della scansione")
        XCTAssertTrue(app.staticTexts["È una scansione"].exists)
        XCTAssertTrue((app.staticTexts["scansione.spiegazione"].value as? String ?? "").contains("è una scansione"))
        let apple = app.radioButtons["scansione.lettore.apple"]
        XCTAssertTrue(apple.exists)
        let glm = app.radioButtons["scansione.lettore.glm"]
        XCTAssertTrue(glm.exists)
        let avvia = app.buttons["scansione.avvia"]
        XCTAssertTrue(avvia.isEnabled)
        try audit(app, "scansione", conFoglio: true)
        let scelto = env["SCABOMAC_LETTORE"] ?? ""
        if scelto == "glm" {
            XCTAssertTrue(glm.isEnabled, "GLM lettura pagine installato nel contenitore")
            glm.click()
        } else if scelto == "apple" {
            apple.click()
        }
        let selezionato = (glm.value as? Int) == 1 ? "glm" : "apple"
        let t0 = Date()
        avvia.click()
        let lettura = app.windows["lettura.finestra"]
        // Un avviso al posto della lettura (l'elaborazione non riuscita, o il lettore non partito): il test lo dice subito, col suo
        // testo, invece di aspettare la mezz'ora (giro «migliorie del banco nelle app», 2026-11-21).
        let fine = Date().addingTimeInterval(1800)
        var avviso: String?
        while Date() < fine, !lettura.exists {
            let aperti = app.sheets.allElementsBoundByIndex + app.dialogs.allElementsBoundByIndex
            if let a = aperti.first(where: { !["elaborazione.finestra", "scansione.finestra"].contains($0.identifier) && $0.buttons.count > 0 }) {
                avviso = a.staticTexts.allElementsBoundByIndex.map { ($0.value as? String) ?? $0.label }.joined(separator: " | ")
                break
            }
            _ = lettura.waitForExistence(timeout: 2)
        }
        XCTAssertNil(avviso, "al posto della lettura, un avviso: \(avviso ?? "")")
        XCTAssertTrue(lettura.exists, "la scansione si legge e si apre")
        let secondi = Date().timeIntervalSince(t0)
        app.typeKey("0", modifierFlags: .command)   // la Home
        let riga = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.libro.")).firstMatch
        XCTAssertTrue(riga.waitForExistence(timeout: 20))
        let valore = riga.value as? String ?? ""
        XCTAssertTrue(valore.contains("da una scansione"), "la riga dice da dove viene il testo: \(valore)")
        scrivi("scansione_app_vera", ["lettore": selezionato, "secondi_avvia_lettura": secondi, "file": file == nil ? "sintetica" : "vero",
                                      "riga_dice_scansione": valore.contains("da una scansione")])
    }

    /// LE PAGINE RUOTATE (giro globale del banco OCR, 2026-11-19): la scansione del libro sintetico salvata in orizzontale con
    /// `/Rotate 270`, come molti scanner, si legge INTERA con la lettura del testo di Apple: il titolo in testa alla prima pagina (nel terzo
    /// alto, che prima della correzione restava fuori dalla tela) e la nota in fondo arrivano alla lettura. Il file è quello che l'app
    /// scrive da sé (`--scansione-ruotata-di-prova`) o, per la prova al contrario su una build di prima, un file messo dal laboratorio e
    /// importato dal pannello (variabile SCABOMAC_SCANSIONE_RUOTATA).
    func test_scansioneRuotata_siLeggeIntera_titoloInTestaENotaInFondo() throws {
        let env = ProcessInfo.processInfo.environment
        let file = env["SCABOMAC_SCANSIONE_RUOTATA"]
        let app = app(file == nil ? ["--libreria-di-prova", "--scansione-ruotata-di-prova"] : ["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        if let file { importaDalPannello(app, file) }
        let foglio = app.descendants(matching: .any)["scansione.finestra"]
        XCTAssertTrue(foglio.waitForExistence(timeout: 60), "la schermata della scansione")
        let apple = app.radioButtons["scansione.lettore.apple"]
        XCTAssertTrue(apple.exists)
        apple.click()
        app.buttons["scansione.avvia"].click()
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 600), "la scansione ruotata si legge e si apre")
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 10))
        let elementi = gruppo.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "lettura.elemento."))
        XCTAssertGreaterThanOrEqual(elementi.count, 6)
        func trova(_ s: String) -> Bool {
            gruppo.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] %@ OR value CONTAINS[c] %@", s, s)).count > 0
        }
        let titolo = trova("Capitolo primo"), nota = trova("Nota numero 1")
        XCTAssertTrue(titolo, "il titolo in testa alla prima pagina (terzo alto) arriva alla lettura")
        XCTAssertTrue(nota, "la nota in fondo alla prima pagina arriva alla lettura")
        scrivi("scansione_ruotata", ["file": file == nil ? "sintetica" : "laboratorio", "elementi": elementi.count,
                                     "titolo_in_testa": titolo, "nota_in_fondo": nota])
    }

    /// LA LETTURA MIGLIORE DAL MENU DEL LIBRO (giro «modelli e scansioni», 2026-11-18; LAYER2 § 12.16, decisione 20): il foglio
    /// «Prepara una lettura migliore» coi modelli per ruolo e il predefinito già scelto, l'audit; «Prepara» lavora in sottofondo
    /// (la riga lo dice); alla fine o arriva l'offerta (segno nella riga e «Apri ora») o la riga resta senza segno: niente arriva in
    /// silenzio e nulla si offre se la lettura non cambia. «Informazioni sul libro…» dice da dove viene il testo.
    func test_letturaMigliore_dalMenuDelLibro_modelliPerRuolo_eArrivo() throws {
        let app = app(["--libreria-di-prova", "--libro-di-prova"])
        app.launch()
        defer { app.terminate() }
        XCTAssertTrue(app.windows["lettura.finestra"].waitForExistence(timeout: 60), "il libro di prova si apre")
        app.typeKey("0", modifierFlags: .command)
        let riga = app.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.libro.")).firstMatch
        XCTAssertTrue(riga.waitForExistence(timeout: 20))
        riga.rightClick()
        let prepara = app.menuItems["Prepara una lettura migliore…"]
        XCTAssertTrue(prepara.waitForExistence(timeout: 5))
        prepara.click()
        let foglio = app.descendants(matching: .any)["prepara.finestra"]
        XCTAssertTrue(foglio.waitForExistence(timeout: 10), "il foglio coi modelli per ruolo")
        XCTAssertTrue(app.staticTexts["Struttura della pagina"].exists)
        XCTAssertTrue(app.popUpButtons["Struttura della pagina"].exists, "la scelta del ruolo, già fatta")
        try audit(app, "prepara", conFoglio: true)
        app.buttons["Prepara"].click()
        XCTAssertTrue(foglio.waitForNonExistence(timeout: 10), "«Prepara» chiude il foglio")
        // Qui si aspetta la fine e basta. Sul libro di prova la preparazione dura meno di tre decimi di secondo: leggendo la riga di
        // continuo, da fuori «in preparazione» non si vede mai (misurato il 22 dicembre 2026), e questa attesa passerebbe anche se
        // «Prepara» non facesse niente. Che cominci, che la riga lo dica e che la fine si senta lo prova, dentro il processo,
        // `ScansioniEOffertaTests.test_prepara_laRigaLoDiceFinoAllaFine_eLEsitoSiSente`.
        let finita = NSPredicate(format: "NOT (value CONTAINS %@)", "in preparazione")
        expectation(for: finita, evaluatedWith: riga)
        waitForExpectations(timeout: 300)
        let valore = riga.value as? String ?? ""
        let arrivata = valore.contains("lettura migliore disponibile")
        XCTAssertEqual(arrivata, app.buttons["home.apriOra"].exists, "segno nella riga e «Apri ora» insieme, o nessuno dei due")
        riga.rightClick()
        app.menuItems["Informazioni sul libro…"].click()
        XCTAssertTrue(app.descendants(matching: .any)["informazioni.finestra"].waitForExistence(timeout: 10))
        app.typeKey(.return, modifierFlags: [])
        scrivi("lettura_migliore_libro_di_prova", ["offerta_arrivata": arrivata])
    }

    /// LE CURE A UN LIBRO GIÀ IMPORTATO (LAYER2 § 12.16, decisione 54, 23 dicembre 2026). Un libro letto dalla build 13 ha il segno nella riga; la
    /// voce del menu apre il foglio che dice cosa cambia, con l'audit; Esc non cambia niente; «Prepara» lo rilegge. Il libro di prova non cambia:
    /// resta com'è, e il segno sparisce. (Quando cambia: `ScansioniEOffertaTests`, e i volumi veri nel laboratorio.)
    func test_curaAUnLibroGiaImportato_segno_foglio_eRilettura() throws {
        let segno = "lettura migliore disponibile"
        let prima = app(["--libreria-di-prova", "--libro-di-prova"])
        prima.launch()
        XCTAssertTrue(prima.windows["lettura.finestra"].waitForExistence(timeout: 60), "il libro di prova si apre")
        prima.typeKey("0", modifierFlags: .command)
        func riga(_ a: XCUIApplication) -> XCUIElement {
            a.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "home.libro.")).firstMatch
        }
        XCTAssertTrue(riga(prima).waitForExistence(timeout: 20))
        XCTAssertFalse((riga(prima).value as? String ?? segno).contains(segno), "appena importato ha già tutte le cure")
        prima.terminate()

        let app = app(["--libreria-di-prova-continua", "--libri-letti-dalla-build", "13"])
        app.launch()
        defer { app.terminate() }
        app.typeKey("0", modifierFlags: .command)
        XCTAssertTrue(riga(app).waitForExistence(timeout: 20))
        XCTAssertTrue((riga(app).value as? String ?? "").contains(segno), "la riga lo dice: \(riga(app).value ?? "")")
        let foglio = app.descendants(matching: .any)["rilettura.finestra"]
        func apri() {
            riga(app).rightClick()
            let voce = app.menuItems["Lettura migliore disponibile…"]
            XCTAssertTrue(voce.waitForExistence(timeout: 5) && voce.isEnabled)
            voce.click()
            XCTAssertTrue(foglio.waitForExistence(timeout: 10), "il foglio che dice cosa cambia")
        }
        apri()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "value BEGINSWITH %@ OR label BEGINSWITH %@", "Cosa cambia.", "Cosa cambia."))
            .firstMatch.exists)
        try audit(app, "rilettura", conFoglio: true)
        app.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(foglio.waitForNonExistence(timeout: 10), "Esc vale «Non ora»")
        XCTAssertTrue((riga(app).value as? String ?? "").contains(segno), "niente è cambiato")
        apri()
        app.buttons["Prepara"].click()
        XCTAssertTrue(foglio.waitForNonExistence(timeout: 10))
        expectation(for: NSPredicate(format: "NOT (value CONTAINS %@) AND NOT (value CONTAINS %@)", "in preparazione", segno), evaluatedWith: riga(app))
        waitForExpectations(timeout: 120)
        XCTAssertFalse(app.buttons["home.apriOra"].exists, "la lettura è uguale: niente da aprire")
    }

    func test_misuraDaFuori_volumeVero() throws {
        let env = ProcessInfo.processInfo.environment
        guard let libro = env["SCABOMAC_LIBRO"], let descr = env["SCABOMAC_DESCRIZIONE"] else {
            throw XCTSkip("a richiesta: SCABOMAC_LIBRO e SCABOMAC_DESCRIZIONE")
        }
        let t0 = Date()
        // Un file fuori dal contenitore dell'app si sceglie dal pannello d'apertura (la sandbox non lo lascerebbe leggere con
        // `--importa`, giro «modelli e scansioni», 2026-11-18); dentro il contenitore resta `--importa`.
        let nelContenitore = libro.contains("/Library/Containers/com.scabo.scabopdf/")
        let app = app(nelContenitore ? ["--libreria-di-prova", "--importa", libro, "--descrivi-in", descr]
                                     : ["--libreria-di-prova", "--descrivi-in", descr])
        app.launch()
        defer { app.terminate() }
        if !nelContenitore { importaDalPannello(app, libro) }
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 900), "il volume si importa e si apre")
        let gruppo = lettura.groups["Testo del documento"]
        XCTAssertTrue(gruppo.waitForExistence(timeout: 60))
        let tApertura = Date().timeIntervalSince(t0)
        // Dal giro «prove della tappa A» (2026-11-09) un libro lungo espone come figli il primo elemento, una finestra attorno
        // al fuoco (all'apertura: dall'inizio) e l'ultimo (DISEGNO § 2.3-2.4): il runner li conta tutti, e l'ultimo figlio è
        // l'ultimo elemento del libro.
        let figli = gruppo.descendants(matching: .any).matching(NSPredicate(format: "identifier BEGINSWITH %@", "lettura.elemento."))
        let n = figli.count
        let ultimoFiglio = n > 0 ? figli.element(boundBy: n - 1).identifier : ""
        // Un campione di elementi della finestra, per identificatore.
        let indici = (env["SCABOMAC_INDICI"] ?? "0,1,2,10,100,200,300,400")
            .split(separator: ",").compactMap { Int($0) }
        var campione: [[String: Any]] = []
        for i in indici {
            let e = app.descendants(matching: .any).matching(NSPredicate(format: "identifier == %@", "lettura.elemento.\(i)")).firstMatch
            guard e.waitForExistence(timeout: 5) else { campione.append(["i": i, "esiste": false]); continue }
            campione.append(["i": i, "esiste": true, "testo": e.value as? String ?? "", "valore": e.label])
        }
        let via = percorso(in: app.debugDescription, finoA: "lettura.elemento.0")
        scrivi("misura_da_fuori", ["secondi_fino_alla_lettura": tApertura, "elementi_contati_dal_runner": n,
                                   "ultimo_figlio": ultimoFiglio,
                                   "campione": campione, "percorso_finestra_primo_elemento": via,
                                   "profondita": max(0, via.count - 1)])
    }

    /// IL PANNELLO «DIAGNOSTICA» (giro «ScaboPDF per Mac su TestFlight», 2026-11-12; LAYER2 § 12.16, decisione 17): nascosto agli
    /// utenti comuni — nel menu «Finestra» la voce non c'è — finché la scelta delle Impostazioni non lo mostra; poi dal menu; il
    /// diario si sceglie, e la scelta fra le varianti dei titoli non c'è più (giro «titoli definitivi», 2026-11-18); l'audit d'accessibilità del sistema sul pannello; Esc chiude.
    /// Sulla libreria di prova: le scelte non restano e il diario va nella cartella della libreria di prova.
    func test_diagnostica_nascostaPoiDalMenu_diarioSenzaVarianti_audit() throws {
        let app = app(["--libreria-di-prova"])
        app.launch()
        defer { app.terminate() }
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.waitForExistence(timeout: 30))
        // La Home si chiude prima: una finestra dietro, inattiva, ha i testi attenuati e l'audit del contrasto la boccerebbe
        // (misurato: il titolo «ScaboPDF» della Home; lo stesso accorgimento del test del pannello dei modelli).
        home.typeKey("w", modifierFlags: [.command])
        let chiusa = expectation(for: NSPredicate(format: "exists == false"), evaluatedWith: home)
        wait(for: [chiusa], timeout: 10)
        let finestra = app.menuBars.menuBarItems["Finestra"]
        finestra.click()
        XCTAssertFalse(finestra.menuItems["Diagnostica…"].exists, "nascosta agli utenti comuni")
        app.typeKey(.escape, modifierFlags: [])
        app.typeKey(",", modifierFlags: [.command])
        let impostazioni = app.windows["impostazioni.finestra"]
        XCTAssertTrue(impostazioni.waitForExistence(timeout: 10))
        let scelta = impostazioni.checkBoxes["impostazioni.diagnostica"]
        XCTAssertTrue(scelta.waitForExistence(timeout: 5))
        XCTAssertEqual(scelta.value as? Int, 0, "spenta di partenza")
        scelta.click()
        XCTAssertEqual(scelta.value as? Int, 1)
        impostazioni.typeKey("w", modifierFlags: [.command])
        finestra.click()
        let voce = finestra.menuItems["Diagnostica…"]
        XCTAssertTrue(voce.waitForExistence(timeout: 5), "mostrata dalle Impostazioni")
        voce.click()
        let pannello = app.windows["diagnostica.finestra"]
        XCTAssertTrue(pannello.waitForExistence(timeout: 10))
        XCTAssertEqual(pannello.radioButtons.count, 0, "nessuna scelta fra le varianti dei titoli")
        XCTAssertTrue(pannello.staticTexts["diagnostica.versione"].exists, "la versione e la build in chiaro")
        try audit(app, "diagnostica")
        let diario = pannello.checkBoxes["diagnostica.diario"]
        XCTAssertEqual(diario.value as? Int, 0, "il diario è spento di serie")
        diario.click()
        XCTAssertEqual(diario.value as? Int, 1)
        diario.click()
        XCTAssertEqual(diario.value as? Int, 0)
        pannello.typeKey(.escape, modifierFlags: [])
        XCTAssertTrue(pannello.waitForNonExistence(timeout: 5), "Esc chiude il pannello")
        scrivi("diagnostica", ["varianti": 0])
    }

    /// Solo a richiesta (`TEST_RUNNER_SCABO_GUIDA_MISURE=1`): le posizioni vere delle finestre e dei loro elementi sullo schermo,
    /// per le frasi del copione della guida che dicono dove stanno le cose (correzione del maintainer, 14 dicembre 2026). Una
    /// riga per elemento («MISURA|…»: centro e misura in frazioni dello schermo) e la fotografia.
    func test_guida_misureDellaDisposizione() throws {
        guard ProcessInfo.processInfo.environment["SCABO_GUIDA_MISURE"] == "1" else { throw XCTSkip("solo a richiesta") }
        let app = app(["--libreria-di-prova", "--guida-azzera", "--guida-avvia", "--guida-voce-veloce"])
        app.launch()
        // Anche quando la prova cade a metà (un `defer` non basta: un fallimento interrompe il metodo).
        addTeardownBlock { app.terminate() }
        let schermo = NSScreen.main?.frame ?? CGRect(x: 0, y: 0, width: 1440, height: 900)
        let tipi: [XCUIElement.ElementType: String] = [.button: "pulsante", .staticText: "testo", .checkBox: "casella",
                                                       .radioButton: "scelta", .table: "elenco", .outline: "elenco",
                                                       .group: "gruppo", .scrollView: "scorrimento", .textView: "testo-lungo"]
        func misura(_ nome: String) {
            var righe: [String] = []
            // Per nome, e da una fotografia della gerarchia presa una volta sola: durante l'elaborazione un foglio compare e
            // sparisce, e interrogare gli elementi uno per uno fallirebbe a metà.
            for id in ["home.finestra", "guida.finestra", "lettura.finestra", "impostazioni.finestra", "guida.uscita", "guida.scelte"] {
                let w = id.hasPrefix("guida.") && id != "guida.finestra" ? app.dialogs[id] : app.windows[id]
                guard w.exists, let foto = try? w.snapshot() else { continue }
                let f = foto.frame
                righe.append(String(format: "MISURA|mac|%@|finestra|%@|%@|cx=%.2f cy=%.2f w=%.2f h=%.2f", nome, foto.title, id,
                                    (f.midX - schermo.minX) / schermo.width, (f.midY - schermo.minY) / schermo.height,
                                    f.width / schermo.width, f.height / schermo.height))
                var coda: [XCUIElementSnapshot] = foto.children
                var visti = 0
                while !coda.isEmpty, visti < 400 {
                    let e = coda.removeFirst()
                    visti += 1
                    coda.append(contentsOf: e.children)
                    guard let nomeTipo = tipi[e.elementType] else { continue }
                    let g = e.frame
                    guard g.width > 1, g.height > 1 else { continue }
                    // Nella finestra: frazioni della finestra (0 = in alto a sinistra).
                    righe.append(String(format: "MISURA|mac|%@|%@|%@|%@|%@|nella-finestra cx=%.2f cy=%.2f w=%.2f h=%.2f", nome, id,
                                        nomeTipo, String(e.label.prefix(50)), e.identifier,
                                        (g.midX - f.minX) / max(f.width, 1), (g.midY - f.minY) / max(f.height, 1),
                                        g.width / max(f.width, 1), g.height / max(f.height, 1)))
                }
            }
            print(righe.joined(separator: "\n"))
            let foto = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
            foto.name = "misura-mac-\(nome)"
            foto.lifetime = .keepAlways
            add(foto)
        }
        XCTAssertTrue(app.windows["guida.finestra"].waitForExistence(timeout: 30))
        sleep(2)
        misura("home-guida")
        XCTAssertTrue(app.windows["lettura.finestra"].waitForExistence(timeout: 120))
        sleep(2)
        misura("lettura")
        app.typeKey(",", modifierFlags: [.command])
        XCTAssertTrue(app.windows["impostazioni.finestra"].waitForExistence(timeout: 10))
        sleep(1)
        misura("impostazioni")
        app.windows["impostazioni.finestra"].typeKey("w", modifierFlags: [.command])
        sleep(1)
        // La domanda d'uscita e le scelte finali (avvisi del sistema).
        app.windows["guida.finestra"].buttons["guida.esci"].click()
        let domanda = app.dialogs["guida.uscita"]
        XCTAssertTrue(domanda.waitForExistence(timeout: 10))
        sleep(1)
        misura("uscita")
        domanda.buttons["Esci dalla guida"].click()
        let scelte = app.dialogs["guida.scelte"]
        XCTAssertTrue(scelte.waitForExistence(timeout: 10))
        sleep(1)
        misura("scelte")
        scelte.buttons["Chiudi la guida"].click()
        sleep(2)
    }

    /// LA GUIDA CON LA VOCE (decisione 47, giro «tutorial guidato con voce», 14 dicembre 2026), avviata da sola con la voce finta
    /// (`--guida-avvia --guida-voce-veloce`, nessun audio): la finestra «Guida di ScaboPDF» col testo della frase e i pulsanti
    /// «Ascolta» ed «Esci dalla guida»; il menu «Aiuto» con la guida; il documento della guida importato con la catena vera e aperto
    /// in una finestra sua; l'audit d'accessibilità del sistema; «Esci dalla guida» chiede conferma e le scelte; alla fine la guida
    /// si chiude, le sue finestre se ne vanno e il documento non resta nella libreria.
    func test_guida_finestraMenuDocumentoEUscita() throws {
        let app = app(["--libreria-di-prova", "--guida-azzera", "--guida-avvia", "--guida-voce-veloce"])
        app.launch()
        defer { app.terminate() }
        let guida = app.windows["guida.finestra"]
        XCTAssertTrue(guida.waitForExistence(timeout: 30), "la finestra della guida")
        XCTAssertEqual(guida.title, "Guida di ScaboPDF")
        XCTAssertTrue(guida.buttons["guida.ascolta"].exists, "«Ascolta»")
        XCTAssertTrue(guida.buttons["guida.esci"].exists, "«Esci dalla guida»")
        XCTAssertTrue(guida.staticTexts["guida.testo"].exists, "il testo della frase")
        let aiuto = app.menuBars.menuBarItems["Aiuto"]
        XCTAssertTrue(aiuto.exists, "il menu «Aiuto»")
        aiuto.click()
        XCTAssertTrue(aiuto.menuItems["Guida di ScaboPDF…"].exists)
        XCTAssertTrue(aiuto.menuItems["Torna alla guida"].exists)
        app.typeKey(.escape, modifierFlags: [])
        let lettura = app.windows["lettura.finestra"]
        XCTAssertTrue(lettura.waitForExistence(timeout: 120), "il documento della guida in una finestra sua")
        XCTAssertEqual(lettura.title, "Documento della guida")
        // Senza VoiceOver la guida chiede di avanzare con le frecce: il testo della frase è quello del passo.
        let testo = guida.staticTexts["guida.testo"]
        let passo = expectation(for: NSPredicate(format: "value CONTAINS[c] %@", "frecc"), evaluatedWith: testo)
        wait(for: [passo], timeout: 30)
        try audit(app, "guida")
        guida.buttons["guida.esci"].click()
        let domanda = app.dialogs["guida.uscita"]
        XCTAssertTrue(domanda.waitForExistence(timeout: 10), "la conferma dell'uscita")
        XCTAssertTrue(domanda.buttons["Continua la guida"].exists, "«Continua la guida» c'è")
        domanda.buttons["Esci dalla guida"].click()
        let scelte = app.dialogs["guida.scelte"]
        XCTAssertTrue(scelte.waitForExistence(timeout: 10), "le scelte: il documento si può tenere")
        XCTAssertEqual(scelte.checkBoxes["guida.scelte.documento"].value as? Int, 0, "di serie non si tiene")
        scelte.buttons["Chiudi la guida"].click()
        XCTAssertTrue(guida.waitForNonExistence(timeout: 30), "la finestra della guida se ne va")
        XCTAssertTrue(lettura.waitForNonExistence(timeout: 30), "il documento della guida si chiude")
        let home = app.windows["home.finestra"]
        XCTAssertTrue(home.staticTexts["home.vuota"].waitForExistence(timeout: 10), "il documento non resta nella libreria")
        scrivi("guida", ["finita": true])
    }
}
