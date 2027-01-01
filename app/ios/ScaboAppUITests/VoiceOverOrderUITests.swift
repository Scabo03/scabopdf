//
//  VoiceOverOrderUITests.swift
//  ScaboAppUITests
//
//  L'ordine di lettura misurato con VOICEOVER VERO (giro «accessibilità e completamento», 2026-10-18). Da iOS 27 i test
//  d'interfaccia possono accendere VoiceOver e farlo avanzare come lo swipe a destra, leggendo che cosa pronuncia
//  (`XCUIDevice.voiceOverService`). Il test accende VoiceOver, va al primo elemento della schermata e avanza fino in fondo:
//  la sequenza pronunciata deve cominciare col titolo, poi le tre schede, poi i comandi, poi il contenuto, e nessuna voce
//  deve tornare due volte. Su iOS 26.5 il servizio non c'è: lì vale l'albero d'accessibilità (`ReadingOrderUITests`).
//

import XCTest

final class VoiceOverOrderUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    func testVoiceOverSpeaksTitleThenTabsThenCommandsThenContent_home() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let spoken = try speakScreen("Home")
        assertOrder(spoken, screen: "Home", title: "ScaboPDF", selected: "Home",
                    commands: ["Tag", "Importa un documento"],
                    content: ["Libro di prova tre", "Workspaces", "Nuovo workspace", "Workspace di prova B"])
    }

    func testVoiceOverSpeaksTitleThenTabsThenCommandsThenContent_otherScreens() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        XCTAssertTrue(app.tapTab("Ricerca"))
        XCTAssertTrue(app.waitForScreen("Ricerca"))
        assertOrder(try speakScreen("Ricerca"), screen: "Ricerca", title: "Ricerca", selected: "Ricerca", commands: [],
                    content: ["Cerca nei documenti", "Libro di prova uno"])
        XCTAssertTrue(app.tapTab("Impostazioni"))
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        let settings = try speakScreen("Impostazioni")
        assertOrder(settings, screen: "Impostazioni", title: "Impostazioni", selected: "Impostazioni",
                    commands: [], content: ["Tema"])
        assertSettingsRoles(settings)
        XCTAssertTrue(app.tapTab("Home"))
        XCTAssertTrue(app.waitForScreen("ScaboPDF"))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Workspace di prova A")).firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Workspace di prova A"))
        assertOrder(try speakScreen("Workspace"), screen: "Workspace", title: "Workspace di prova A", selected: "Home",
                    commands: ["ScaboPDF", "Opzioni del contenitore"], content: ["Cartella di prova"])
    }

    /// La lingua dell'interfaccia (WCAG 3.1.1): VoiceOver dice i tratti («Pulsante», «Intestazione») nella lingua
    /// dell'elemento, quindi la lingua dichiarata si sente. Significativo su un simulatore in un'altra lingua
    /// (laboratorio: un iPad in inglese); su uno in italiano passa comunque. Anche «Workspaces»: fino alla build 82 era dichiarato inglese, e si sentiva
    /// «Heading» (decisione 59).
    func testInterfaceIsSpokenInItalian_alsoOnADeviceInAnotherLanguage() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let spoken = try speakScreen("Lingua")
        let all = spoken.joined(separator: " | ")
        XCTAssertTrue(spoken.contains { $0.hasPrefix("ScaboPDF") && $0.contains("Intestazione") }, "titolo in italiano — \(all)")
        XCTAssertTrue(spoken.contains { $0.hasPrefix("Tag") && $0.contains("Pulsante") }, "comandi in italiano — \(all)")
        XCTAssertTrue(spoken.contains { $0.hasPrefix("Recenti") && $0.contains("Intestazione") }, "contenuto in italiano — \(all)")
        XCTAssertTrue(spoken.contains { $0.hasPrefix("Workspaces") && $0.contains("Intestazione") }, "«Workspaces», intestazione — \(all)")
        for u in spoken {
            XCTAssertFalse(u.contains(" Button") || u.contains(" Heading"), "nessun tratto in inglese: «\(u)»")
        }
    }

    /// In un libro inglese le parole che VoiceOver aggiunge di suo restano in italiano, e nessuna si sente due volte (decisione 59): con l'elemento
    /// dichiarato inglese diceva «Actions available».
    func testEnglishBook_theWordsOfVoiceOverStayItalian() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedEnglishBook"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro inglese di prova")).firstMatch.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "The old mill")).firstMatch.waitForExistence(timeout: 20), "la lettura si apre")
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        defer { try? vo.disable() }
        sleep(3)
        var spoken: [String] = []
        for _ in 0..<12 {
            if let u = (try? vo.moveForward())?.utterance { spoken.append(u); print("VOCE|inglese|\(u)") }
            sleep(1)
        }
        let all = spoken.joined(separator: " | ")
        XCTAssertTrue(spoken.contains { $0.contains("Intestazione di livello 2") && $0.contains("The wheel") && $0.contains("Azioni disponibili") }, "il titolo — \(all)")
        XCTAssertTrue(spoken.contains { $0.contains("Tabella: ") && $0.contains("Flour") && $0.contains("pagina 1 del file") }, "la tabella — \(all)")
        for u in spoken {
            XCTAssertFalse(u.contains("Actions available") || u.contains("Heading") || u.contains("Button"), "una parola di VoiceOver in inglese: «\(u)»")
            XCTAssertLessThanOrEqual(u.components(separatedBy: "Intestazione").count, 2, "detta due volte: «\(u)»")
        }
    }

    /// Le righe delle Impostazioni hanno il loro ruolo anche dopo lo scorrimento (le righe si riusano): «Comandi da tastiera»
    /// e «Apri le impostazioni di iOS» sono pulsanti, «Interruttore» si sente solo sulle quattro righe con l'interruttore, e
    /// nessuna riga porta il suggerimento di un'altra (revisione indipendente del giro: prima VoiceOver diceva «Comandi da
    /// tastiera, interruttore non attivo» e «Fine — 400 caratteri … Apre Impostazioni iOS»). E le scelte con una spiegazione la dicono
    /// insieme al nome.
    private func assertSettingsRoles(_ spoken: [String], file: StaticString = #filePath, line: UInt = #line) {
        let switches = ["Guida di lettura", "Annuncia le note a voce", "Riquadro visivo per le note",
                        "Mostra numero pagine file originale"]
        for row in ["Comandi da tastiera", "Apri le impostazioni di iOS"] {
            let said = spoken.filter { $0.hasPrefix(row) }
            XCTAssertFalse(said.isEmpty, "«\(row)» pronunciato", file: file, line: line)
            for u in said {
                XCTAssertTrue(u.contains("Pulsante"), "«\(row)» è un pulsante: «\(u)»", file: file, line: line)
                XCTAssertFalse(u.contains("Interruttore"), "«\(row)» non è un interruttore: «\(u)»", file: file, line: line)
            }
        }
        for u in spoken where u.contains("Interruttore") {
            XCTAssertTrue(switches.contains { u.hasPrefix($0) }, "«Interruttore» solo sulle righe con l'interruttore: «\(u)»",
                          file: file, line: line)
        }
        // Il servizio dà solo i primi 64 caratteri di ciò che VoiceOver dice: si cerca l'inizio del suggerimento.
        let hinted = spoken.filter { $0.contains("Apre le Impostazioni") }
        XCTAssertFalse(hinted.isEmpty, "il suggerimento della riga di iOS si sente", file: file, line: line)
        for u in hinted {
            XCTAssertTrue(u.hasPrefix("Apri le impostazioni di iOS"), "suggerimento di un'altra riga: «\(u)»", file: file, line: line)
        }
        for (name, explanation) in [("Compatta", "Le righe sono più vicine"), ("Generosa", "Molto spazio fra le righe"),
                                    ("Senza colore", "I titoli, i pulsanti, i segni accanto al testo"), ("Piene", "Scintille e fulmini")] {
            XCTAssertTrue(spoken.contains { $0.hasPrefix("\(name). \(explanation)") || $0.contains("\(name). \(explanation)") },
                          "«\(name)» si sente con la sua spiegazione", file: file, line: line)
        }
    }

    // MARK: - VoiceOver

    /// Accende VoiceOver, torna al primo elemento della schermata e avanza fino all'ultimo: le voci pronunciate in ordine.
    @available(iOS 27.0, *)
    private func speakScreen(_ screen: String) throws -> [String] {
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        sleep(2)
        // al primo elemento: indietro finché la voce non cambia più
        var last = (try? vo.currentSpeech())?.utterance ?? ""
        for _ in 0..<150 {
            let u = (try? vo.moveBackward())?.utterance ?? last
            if u == last { break }
            last = u
        }
        var spoken = [last]
        var same = 0
        for _ in 0..<150 {
            let u = (try? vo.moveForward())?.utterance ?? spoken.last!
            if u == spoken.last! { same += 1; if same >= 2 { break }; continue }
            same = 0
            spoken.append(u)
        }
        try vo.disable()
        sleep(1)
        let text = spoken.enumerated().map { "VOCE|\(screen)|\($0.offset + 1)|\($0.element)" }.joined(separator: "\n")
        print(text)
        let attachment = XCTAttachment(string: text)
        attachment.name = "voiceover-\(screen)"
        attachment.lifetime = .keepAlways
        add(attachment)
        return spoken
    }

    /// Titolo, poi le tre schede (con la selezionata), poi i comandi attesi, poi il contenuto atteso; nessuna voce due volte.
    private func assertOrder(_ spoken: [String], screen: String, title: String, selected: String, commands: [String],
                             content: [String], file: StaticString = #filePath, line: UInt = #line) {
        let all = spoken.joined(separator: " | ")
        func index(_ text: String, from: Int = 0) -> Int? {
            spoken.indices.first { $0 >= from && spoken[$0].contains(text) }
        }
        XCTAssertTrue(spoken.first?.hasPrefix(title) ?? false, "«\(screen)»: prima il titolo — \(all)", file: file, line: line)
        // le tre schede, nell'ordine: VoiceOver dice «Home, pannello 1 di 3» (e «è selezionato» per quella selezionata, prima
        // del nome; sull'iPhone entrando nella barra anche «Barra pannelli»)
        let tabs = Array(spoken.dropFirst().prefix(3))
        XCTAssertEqual(tabs.count, 3, "«\(screen)»: tre schede dopo il titolo — \(all)", file: file, line: line)
        for (k, name) in XCUIApplication.tabNames.enumerated() where k < tabs.count {
            XCTAssertTrue(tabs[k].contains(name) && tabs[k].contains("\(k + 1) di 3"),
                          "«\(screen)»: scheda \(k + 1) «\(name)» — \(all)", file: file, line: line)
            XCTAssertEqual(tabs[k].localizedCaseInsensitiveContains("selezionat"), name == selected,
                           "«\(screen)»: selezionata solo «\(selected)» — \(all)", file: file, line: line)
        }
        // poi i comandi, nell'ordine, poi il contenuto
        var last = 3
        for c in commands {
            guard let i = index(c, from: 4) else {
                XCTFail("«\(screen)»: comando «\(c)» non pronunciato — \(all)", file: file, line: line); continue
            }
            XCTAssertGreaterThan(i, last, "«\(screen)»: comandi nell'ordine — \(all)", file: file, line: line)
            last = i
        }
        for c in content {
            guard let i = index(c, from: 4) else {
                XCTFail("«\(screen)»: «\(c)» non pronunciato — \(all)", file: file, line: line); continue
            }
            XCTAssertGreaterThan(i, last, "«\(screen)»: il contenuto dopo i comandi — \(all)", file: file, line: line)
        }
        var seen: [String: Int] = [:]
        for u in spoken where !u.hasPrefix("Opzioni") { seen[u, default: 0] += 1 }
        for (u, n) in seen where n > 1 {
            XCTFail("«\(screen)»: «\(u)» pronunciato \(n) volte — \(all)", file: file, line: line)
        }
    }

    // MARK: - Paragrafi più alti dello schermo (giro «la guida, chiusura e test esterno», 19 dicembre 2026)

    /// Col testo del lettore alla dimensione massima, senza la guida e con VoiceOver acceso normalmente, «avanti» passa da un paragrafo
    /// più alto dello schermo al successivo, fino in fondo al libro, e «indietro» fa la strada opposta fino al titolo. Prima della cura
    /// (`ContinuousReadingView.revealTheNextElementBeyondATallOne`) restava fermo sul primo paragrafo, sull'iPhone, anche senza la guida.
    /// Ogni paragrafo comincia con «Paragrafo lungo numero N». `SCABO_DIAGNOSI_PARAGRAFI` stampa a ogni passo dove sta il testo.
    func testVoiceOverMovesPastParagraphsTallerThanTheScreen() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedLongParagraphs"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro dei paragrafi lunghi")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nella Home")
        book.tap()
        let heading = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Capitolo dei paragrafi lunghi")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 30), "il lettore si apre")
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(3)
        // Nel testo: con VoiceOver acceso a lettore aperto il cursore va sul testo; si aspetta che ci arrivi.
        var current = (try? vo.currentSpeech())?.utterance ?? ""
        for _ in 0..<20 where !(current.contains("Capitolo") || current.contains("Paragrafo")) {
            sleep(1)
            current = (try? vo.currentSpeech())?.utterance ?? ""
        }
        XCTAssertTrue(current.contains("Capitolo") || current.contains("Paragrafo"), "il cursore è nel testo: «\(current)»")
        var spoken = [current], same = 0
        let diagnosis = ProcessInfo.processInfo.environment["SCABO_DIAGNOSI_PARAGRAFI"] != nil
        for step in 0..<40 {
            let u = (try? vo.moveForward())?.utterance ?? ""
            if diagnosis {
                // Dove sta il testo dopo il passo: la cornice dei primi elementi visibili, e una fotografia.
                sleep(1)
                let frames = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Paragrafo lungo")).allElementsBoundByIndex
                    .prefix(3).map { "\($0.label.prefix(26)) y=\(Int($0.frame.minY)) h=\(Int($0.frame.height))" }
                print("PASSO|\(step)|\(u.prefix(40))|\(frames.joined(separator: " ; "))")
                let shot = XCTAttachment(screenshot: app.screenshot())
                shot.name = "passo-\(step)"
                shot.lifetime = .keepAlways
                add(shot)
            }
            if u == spoken.last { same += 1; if same >= 4 { break }; continue }
            same = 0
            spoken.append(u)
            if u.hasPrefix("Ultimo paragrafo") { break }
        }
        let text = spoken.enumerated().map { "VOCE|paragrafi-lunghi|\($0.offset + 1)|\($0.element)" }.joined(separator: "\n")
        print(text)
        let attachment = XCTAttachment(string: text)
        attachment.name = "voiceover-paragrafi-lunghi"
        attachment.lifetime = .keepAlways
        add(attachment)
        for k in 1...8 {
            XCTAssertTrue(spoken.contains { $0.contains("Paragrafo lungo numero \(k).") }, "il paragrafo \(k) si raggiunge — \(spoken)")
        }
        XCTAssertTrue(spoken.last?.hasPrefix("Ultimo paragrafo") == true, "avanti fino in fondo — \(spoken)")
        // E indietro, fino al titolo.
        var back = [spoken.last ?? ""]
        same = 0
        for step in 0..<40 {
            let u = (try? vo.moveBackward())?.utterance ?? ""
            if diagnosis {
                sleep(1)
                let frames = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Paragrafo lungo")).allElementsBoundByIndex
                    .prefix(3).map { "\($0.label.prefix(26)) y=\(Int($0.frame.minY)) h=\(Int($0.frame.height))" }
                print("INDIETRO|\(step)|\(u.prefix(40))|\(frames.joined(separator: " ; "))")
            }
            if u == back.last { same += 1; if same >= 4 { break }; continue }
            same = 0
            back.append(u)
            if u.contains("Capitolo dei paragrafi") { break }
        }
        print(back.enumerated().map { "VOCE|indietro|\($0.offset + 1)|\($0.element)" }.joined(separator: "\n"))
        for k in 1...8 {
            XCTAssertTrue(back.contains { $0.contains("Paragrafo lungo numero \(k).") }, "indietro, il paragrafo \(k) si raggiunge — \(back)")
        }
        XCTAssertTrue(back.last?.contains("Capitolo dei paragrafi") == true, "indietro fino al titolo — \(back)")
        // E cambiando verso proprio su un paragrafo più alto dello schermo (§ 2.2: nessun suono di bordo, salvo al primo e all'ultimo
        // elemento): avanti, avanti, indietro, avanti, avanti, indietro. Ogni passo si giudica da dove sta il cursore. «Avanti» va sempre
        // al paragrafo dopo. «Indietro» è il limite noto (vedi `ContinuousReadingView.revealTheNextElementBeyondATallOne`): l'attesa resta
        // scritta come la vuole il § 2.2, segnata come errore previsto, e il cursore può solo restare dov'è. Non rigoroso, perché col
        // VoiceOver vero i tempi variano fra una corsa e l'altra: una cura non farà cadere la prova, e lo mostrerà la riga dei passi
        // riusciti; allora l'attesa va tolta (terza revisione, m-A). Fino al 22 dicembre 2026 l'errore previsto copriva tutti e sei i passi:
        // la prova restava verde anche se «avanti» avesse smesso di andare avanti.
        var at = 0, done = 0   // 0: il titolo
        var turned: [String] = []
        for (i, forward) in [true, true, false, true, true, false].enumerated() {
            let u = (forward ? try? vo.moveForward() : try? vo.moveBackward())?.utterance ?? ""
            turned.append(String(u.prefix(60)))
            if diagnosis {
                sleep(1)
                let frames = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@", "Paragrafo lungo")).allElementsBoundByIndex
                    .prefix(3).map { "\($0.label.prefix(26)) y=\(Int($0.frame.minY)) h=\(Int($0.frame.height))" }
                print("VERSO|\(forward ? "avanti" : "indietro")|\(u.prefix(40))|\(frames.joined(separator: " ; "))")
            }
            let number = (0...9).first { u.contains("Paragrafo lungo numero \($0).") }
            let wanted = at + (forward ? 1 : -1)
            let step = "cambio di verso, passo \(i + 1) (\(forward ? "avanti" : "indietro") dal paragrafo \(at)) — \(turned)"
            if number == wanted { done += 1 }
            if forward {
                XCTAssertEqual(number, wanted, step)
            } else {
                XCTAssertTrue(number == wanted || number == at, "o al precedente, o fermo: \(step)")
                XCTExpectFailure("limite noto del § 2.2: cambiando verso su un paragrafo più alto dello schermo VoiceOver dà il suono di bordo",
                                 strict: false) {
                    XCTAssertEqual(number, wanted, step)
                }
            }
            at = number ?? at
        }
        print(turned.map { "VOCE|cambio-di-verso|\($0)" }.joined(separator: "\n"))
        print("VOCE|cambio-di-verso|riusciti \(done) passi su \(turned.count)")
    }

    // MARK: - Il cursore dopo Annulla nella finestra del segnalibro (giro «la guida, chiusura e test esterno», 19 dicembre 2026)

    /// Dal paragrafo, «Aggiungi segnalibro» apre la finestra; «Annulla» la chiude e il cursore di VoiceOver torna sul paragrafo (CARRYOVER
    /// § 4: sull'iPad simulato era finito sulla maniglia di sistema «Ridimensiona»). Le azioni passano dal ponte delle prove (l'azione
    /// del rotore e il doppio tocco, come li fa VoiceOver), senza la guida.
    func testTheCursorReturnsToTheParagraph_afterCancellingTheBookmarkWindow() throws {
        try cancelTheBookmarkWindow(afterWriting: false)
    }

    /// Come sopra, ma prima si scrive il nome, con la tastiera aperta: così, sull'iPad, il cursore finiva su «Ridimensiona».
    func testTheCursorReturnsToTheParagraph_afterWritingAndCancellingTheBookmarkWindow() throws {
        try cancelTheBookmarkWindow(afterWriting: true)
    }

    private func cancelTheBookmarkWindow(afterWriting: Bool) throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedLongParagraphs", "-uiTestGuidePonte"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro dei paragrafi lunghi")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nella Home")
        book.tap()
        let heading = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Capitolo dei paragrafi lunghi")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 30), "il lettore si apre")
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(3)
        var current = (try? vo.currentSpeech())?.utterance ?? ""
        for _ in 0..<20 where !(current.contains("Capitolo") || current.contains("Paragrafo")) {
            sleep(1)
            current = (try? vo.currentSpeech())?.utterance ?? ""
        }
        if !current.contains("Paragrafo lungo numero 1.") { current = (try? vo.moveForward())?.utterance ?? "" }
        XCTAssertTrue(current.contains("Paragrafo lungo numero 1."), "il cursore è sul primo paragrafo: «\(current)»")
        bridge("azione-segnalibro")
        sleep(3)
        current = (try? vo.currentSpeech())?.utterance ?? ""
        if afterWriting {
            for _ in 0..<12 where !current.contains("ampo di testo") {
                current = (try? vo.moveForward())?.utterance ?? ""
            }
            XCTAssertTrue(current.contains("ampo di testo"), "il campo del nome: «\(current)»")
            bridge("attiva")
            XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "la tastiera è aperta")
            app.typeText("mul")
            sleep(2)
        }
        for _ in 0..<12 where !current.hasPrefix("Annulla") {
            current = (try? vo.moveBackward())?.utterance ?? ""
        }
        XCTAssertTrue(current.hasPrefix("Annulla"), "nella finestra, sul pulsante Annulla: «\(current)»")
        bridge("attiva")
        // Tutto ciò che VoiceOver comincia a dire nei quattro secondi dopo Annulla, un campione ogni decimo di secondo: nemmeno per un attimo
        // un altro elemento (sull'iPad la maniglia di sistema «Ridimensiona»), prima del paragrafo.
        var heard: [String] = []
        for _ in 0..<40 {
            let u = (try? vo.currentSpeech())?.utterance ?? ""
            if !u.isEmpty, u != heard.last { heard.append(u) }
            usleep(100_000)
        }
        let after = (try? vo.currentSpeech())?.utterance ?? ""
        print(heard.map { "VOCE|dopo-annulla|\($0.prefix(60))" }.joined(separator: "\n"))
        XCTAssertFalse(heard.contains { $0.contains("Ridimensiona") }, "dopo Annulla, un altro elemento prima del paragrafo: \(heard)")
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "dopo-annulla"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertTrue(after.contains("Paragrafo lungo numero 1."), "dopo Annulla il cursore torna sul paragrafo: «\(after)»")
    }

    /// Un comando del ponte delle prove (`GuideTestBridge`, solo con `-uiTestGuidePonte`): ciò che fa VoiceOver, sull'elemento a fuoco.
    private func bridge(_ command: String) { GuideBridge.send(command) }
}
