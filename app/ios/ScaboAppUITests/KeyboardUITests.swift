//
//  KeyboardUITests.swift
//  ScaboAppUITests
//
//  La TASTIERA (WCAG 2.1.1 Keyboard e 2.1.2 No Keyboard Trap, livello A; giro «accessibilità e completamento»,
//  2026-10-18), provata con la tastiera hardware del simulatore dentro XCTest (`typeKey`). Seme `-uiTestSeedKeyboardBooks`:
//  due libri con titoli, un richiamo e la sua nota lunga letta a fine sezione, trenta paragrafi più in là; il primo libro si
//  riapre sulla nota (testo inventato).
//
//  Che cosa si prova: i tasti arrivano al lettore (⌘E apre gli strumenti dell'elemento) ed Esc chiude la lettura; ⌘J porta
//  dalla nota al testo del richiamo e ritorno; con la tastiera italiana ⌘+ ingrandisce e ⌘- rimpicciolisce il testo; nello
//  split screen (iPad) i comandi di lettura valgono per la metà che comanda, ⌥⌘← e ⌥⌘→ scelgono la metà, Esc chiede se
//  chiudere la metà, nella domanda Esc annulla e A capo chiude, e dallo split si torna alla Home con la sola tastiera.
//
//  Due cose imparate misurando (registro dell'app, iPad iOS 27): `typeKey` manda il tasto nella posizione della tastiera
//  americana e il simulatore in italiano lo legge con la disposizione italiana («=» diventa «ì», «]» diventa «+», «/»
//  diventa «-»; lettere, frecce e A capo restano uguali); il tasto Esc non arriva all'app e si prova con Comando-punto, che
//  il sistema consegna come Esc, e A capo con «\n»; con VoiceOver acceso, nel simulatore i comandi col Comando
//  non scattano (la lettera arriva senza il modificatore riconosciuto), quindi qui si prova senza VoiceOver e il punto
//  d'arrivo si legge dalla posizione degli elementi sullo schermo.
//

import XCTest

final class KeyboardUITests: XCTestCase {

    override func setUpWithError() throws {
        try super.setUpWithError()
        continueAfterFailure = false
        try voiceOverOff()
    }

    override func tearDownWithError() throws {
        try voiceOverOff()
        try super.tearDownWithError()
    }

    /// VoiceOver spento prima e dopo ogni test: con VoiceOver acceso un tocco seleziona e non attiva, e un test che lo
    /// lasciasse acceso farebbe cadere il seguente al primo tocco.
    private func voiceOverOff() throws {
        guard #available(iOS 27.0, *) else { return }
        let vo = XCUIDevice.shared.voiceOverService
        guard vo.isEnabled else { return }
        try vo.disable()
        let deadline = Date().addingTimeInterval(10)
        while vo.isEnabled, Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.25)) }
        sleep(1)
    }

    private func launch(_ more: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedKeyboardBooks", XCUIApplication.reportsKeysArgument] + more
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        app.warmUpKeyboard()   // nel simulatore la prima combinazione dopo l'avvio non arriva (`KeyTyping.swift`)
        return app
    }

    /// Esc. XCTest nel simulatore non fa arrivare all'app il tasto Esc (`XCUIKeyboardKey.escape` sintetizzato, nessuna
    /// pressione nel registro dell'app; nemmeno il carattere di escape); Comando-punto sì, e il sistema lo consegna come
    /// `UIKeyInputEscape`, lo stesso ingresso del tasto Esc (campo, registro dell'app, iPad iOS 27): si prova con quello.
    private func escape(_ app: XCUIApplication, line: UInt = #line) { app.pressEscape(line: line) }

    /// Un elemento di lettura che contiene `text`.
    private func reading(_ app: XCUIApplication, _ text: String) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    /// Vero se l'elemento è in vista nella parte alta della schermata (dove la lettura porta l'elemento raggiunto).
    private func isNearTheTop(_ app: XCUIApplication, _ element: XCUIElement) -> Bool {
        element.exists && element.frame.minY < app.frame.height * 0.4
    }

    private func open(_ app: XCUIApplication, _ title: String, showing text: String) {
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 10), "«\(title)» fra i recenti")
        book.tap()
        let opened = reading(app, text).waitForExistence(timeout: 20)
        if !opened { print("GERARCHIA dopo l'apertura di «\(title)»:\n\(app.debugDescription)") }
        XCTAssertTrue(opened, "il libro è aperto")
        sleep(1)   // il lettore diventa destinatario dei tasti quando è comparso
        app.warmUpKeyboard()
    }

    /// Sceglie `title` nel foglio «Aggiungi un file» dello split: le righe della Home, dietro il foglio, hanno lo stesso
    /// testo e non vanno toccate (la riga si cerca dentro la larghezza del foglio, data dalla sua barra).
    private func choose(_ app: XCUIApplication, _ title: String, withVoiceOver: Bool = false) {
        let bar = app.navigationBars["Aggiungi un file"]
        XCTAssertTrue(bar.waitForExistence(timeout: 10), "la scelta del file è aperta")
        sleep(1)
        let sheet = bar.frame
        let row = app.cells.allElementsBoundByIndex.first { cell in
            cell.frame.minX >= sheet.minX - 1 && cell.frame.maxX <= sheet.maxX + 1 && cell.staticTexts[title].exists
        }
        if row == nil { print("GERARCHIA della scelta:\n\(app.debugDescription)") }
        XCTAssertNotNil(row, "«\(title)» nella scelta")
        row?.tap()
        if withVoiceOver {   // il tocco porta lì il cursore, il doppio tocco attiva
            sleep(1)
            row?.doubleTap()
            return
        }
        sleep(2)   // il foglio si chiude; dopo il primo libro se ne apre un altro con lo stesso titolo
    }

    // MARK: - Lettore a schermo intero

    /// Nel lettore Esc chiude la lettura: dalla lettura si esce con la sola tastiera.
    func testReader_escapeReturnsHome() throws {
        let app = launch()
        open(app, "Libro tastiera due", showing: "Capitolo primo del libro due")
        escape(app)
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 10), "Esc torna alla Home")
    }

    /// ⌘E apre gli strumenti dell'elemento come finestra di dialogo, e lì Esc è «Annulla»: nessuna trappola.
    func testReader_commandE_opensTheTools_andEscapeCancels() throws {
        let app = launch()
        open(app, "Libro tastiera due", showing: "Capitolo primo del libro due")
        app.press("e", .command)
        let tools = app.alerts["Strumenti elemento"]
        let shown = tools.waitForExistence(timeout: 5)
        if !shown { print("GERARCHIA dopo ⌘E:\n\(app.debugDescription)") }
        XCTAssertTrue(shown, "⌘E apre gli strumenti dell'elemento")
        XCTAssertTrue(tools.buttons["Aggiungi segnalibro"].exists)
        XCTAssertTrue(tools.buttons["Annulla"].exists)
        escape(app)
        XCTAssertTrue(tools.waitForNonExistence(timeout: 5), "Esc chiude gli strumenti")
        // Si aspetta la lettura: subito dopo la chiusura della finestra, sull'iPad iOS 26.5, l'albero non mostra ancora gli
        // elementi sotto (campo: con una sonda il lettore non riceve «Indietro» e la lettura resta).
        let stayed = reading(app, "Capitolo primo del libro due").waitForExistence(timeout: 5)
        if !stayed { print("GERARCHIA dopo Esc negli strumenti:\n\(app.debugDescription)") }
        XCTAssertTrue(stayed, "si resta nella lettura")
    }

    /// Esc dato subito dopo ⌘E, prima che la finestra degli strumenti prenda i tasti, chiude solo la finestra: la lettura
    /// resta. Prima della cura, sull'iPad iOS 26.5, quell'Esc arrivava al lettore come «Indietro» (campo, 2 corse su 3).
    /// Prima un giro con calma: da lì ogni tasto arriva, e se ne manca uno la prova lo dice invece di passare a vuoto.
    func testReader_escapeRightAfterCommandE_closesOnlyTheTools() throws {
        let app = launch()
        open(app, "Libro tastiera due", showing: "Capitolo primo del libro due")
        let tools = app.alerts["Strumenti elemento"]
        app.press("e", .command)
        XCTAssertTrue(tools.waitForExistence(timeout: 5), "⌘E apre gli strumenti")
        escape(app)
        XCTAssertTrue(tools.waitForNonExistence(timeout: 5) && reading(app, "Capitolo primo del libro due").waitForExistence(timeout: 5))
        sleep(1)
        app.pressInARow([("e", .command), (".", .command)])
        XCTAssertTrue(tools.waitForNonExistence(timeout: 5), "la finestra degli strumenti è chiusa")
        let stayed = reading(app, "Capitolo primo del libro due").waitForExistence(timeout: 5)
        if !stayed { print("GERARCHIA dopo ⌘E ed Esc di seguito:\n\(app.debugDescription)") }
        XCTAssertTrue(stayed, "si resta nella lettura")
    }

    /// ⌘J: il libro si riapre sulla nota, lontana dal richiamo; ⌘J porta il testo del richiamo in cima, ⌘J riporta la nota.
    func testReader_commandJ_jumpsBetweenNoteAndCall() throws {
        let app = launch()
        open(app, "Libro tastiera uno", showing: "Una nota di prova lunga")
        let note = reading(app, "Una nota di prova lunga")
        let call = reading(app, "Nel libro uno si racconta")
        sleep(1)
        print("TASTI|apertura: nota \(note.exists ? "\(note.frame)" : "assente"), richiamo \(call.exists ? "\(call.frame)" : "assente"), schermo \(app.frame)")
        XCTAssertTrue(isNearTheTop(app, note), "la lettura si riapre sulla nota")
        XCTAssertFalse(isNearTheTop(app, call), "il richiamo è lontano dalla nota")
        app.press("j", .command)
        XCTAssertTrue(call.waitForExistence(timeout: 5) && isNearTheTop(app, call), "⌘J porta al testo del richiamo")
        XCTAssertFalse(isNearTheTop(app, note), "la nota non è più in cima")
        app.press("j", .command)
        XCTAssertTrue(note.waitForExistence(timeout: 5) && isNearTheTop(app, note), "⌘J dal richiamo torna alla nota")
    }

    /// ⌘+ ingrandisce e ⌘- rimpicciolisce il testo, con la disposizione della tastiera fisica che il simulatore usa. Con
    /// quella italiana il «+» è un tasto a sé (l'«=» del comando principale lì è Maiuscole+0, che il sistema non riconosce)
    /// e vale l'alias «+»; con quella americana vale l'«=». La disposizione non si legge dalla lingua: l'iPad iOS 26.5 usa
    /// quella americana anche in italiano e con le stesse impostazioni degli altri simulatori (campo, giro «accessibilità e
    /// completamento»: il tasto alla posizione americana «]» arriva come «]» e non come «+»), e quello iOS 27 può cambiarla da
    /// una battuta all'altra (`KeyTyping.swift`). Perciò la si guarda a ogni battuta, nel carattere arrivato all'app, e mai
    /// dall'effetto: un alias «+» rotto fa cadere la prova appena arriva un «+».
    func testReader_textSizeKeys_workOnTheSimulatorLayout() throws {
        let app = launch()
        open(app, "Libro tastiera due", showing: "Capitolo primo del libro due")
        let heading = reading(app, "Capitolo primo del libro due")
        let before = heading.frame.height
        let plus = app.pressTextLarger() ?? "nessuno"
        let larger = height(of: heading) { $0 > before }
        let minus = app.pressTextSmaller() ?? "nessuno"
        let back = height(of: heading) { $0 < larger }
        print("TASTI|arrivati ⌘\(plus) e ⌘\(minus); altezza del titolo \(before), poi \(larger), poi \(back)")
        XCTAssertGreaterThan(larger, before, "⌘\(plus) ingrandisce il testo")
        XCTAssertEqual(back, before, accuracy: 0.5, "⌘\(minus) riporta il testo com'era")
    }

    /// L'altezza dell'elemento, appena soddisfa `done`, o quella che ha dopo cinque secondi.
    private func height(of element: XCUIElement, once done: (CGFloat) -> Bool) -> CGFloat {
        let deadline = Date().addingTimeInterval(5)
        while !done(element.frame.height), Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.2)) }
        return element.frame.height
    }

    // MARK: - Split screen (solo iPad)

    /// Due libri affiancati con VoiceOver vero: il cursore si posa al punto di lettura del primo, e chiudendo il punto è ancora quello. Prima
    /// si posava sul primo elemento del libro, e quell'inizio si salvava al posto del punto vero (23 dicembre 2026).
    func testVoiceOver_splitOpensAtTheSavedPlace_andKeepsIt() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("lo split screen è solo dell'iPad (§ 11.1)") }
        let vo = XCUIDevice.shared.voiceOverService
        let app = launch()   // il punto di lettura del primo libro è sulla nota, trentadue elementi dopo l'inizio
        app.buttons["Affianca due documenti"].firstMatch.tap()
        choose(app, "Libro tastiera uno")
        try vo.enable()
        sleep(3)
        choose(app, "Libro tastiera due", withVoiceOver: true)
        var heard: [String] = []
        let end = Date().addingTimeInterval(12)
        while Date() < end {
            let now = (try? vo.currentSpeech())?.utterance ?? ""
            if !now.isEmpty, heard.last != now { heard.append(now) }
            usleep(200_000)
        }
        print("VOCE|split|all'apertura|\(heard.map { String($0.prefix(48)) }.joined(separator: " | "))")
        XCTAssertFalse(heard.contains { $0.contains("Capitolo primo del libro uno") }, "il cursore non passa dall'inizio: \(heard)")
        let next = (try? vo.moveForward())?.utterance ?? ""
        print("VOCE|split|avanti|\(next)")
        XCTAssertTrue(next.contains("Sezione seconda del libro uno"), "dopo la nota c'è il secondo titolo: «\(next)»")
        // Riaperto a schermo intero, senza VoiceOver, il libro è ancora lì.
        try voiceOverOff()
        XCUIDevice.shared.press(.home)
        sleep(2)
        app.terminate()
        app.launchArguments = [XCUIApplication.reportsKeysArgument]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home ricompare")
        open(app, "Libro tastiera uno", showing: "Sezione seconda del libro uno")
        XCTAssertFalse(reading(app, "Capitolo primo del libro uno").exists, "il libro non è tornato all'inizio")
    }

    /// Due libri collegati di lunghezza diversa con VoiceOver vero. Il primo si muove e il secondo lo segue; col cursore si passa al secondo, si
    /// lascia l'app e si torna, e il primo è ancora dov'era. Prima, passando all'altro, quello che si lasciava andava con lui (22 dicembre 2026), e
    /// tornando da un'altra app bastava che VoiceOver si posasse da sé su un elemento vicino (23 dicembre 2026).
    func testVoiceOver_linkedBooks_theOneLeftBehindStaysWhereItWas_parallel() throws {
        try linkedBooks(by: ["Parallele"], secondArrivesAt: "La neve copre i tetti")   // la sua fine
    }

    func testVoiceOver_linkedBooks_theOneLeftBehindStaysWhereItWas_followingTheLevel() throws {
        try linkedBooks(by: ["Collegate", "Segui livello"], secondArrivesAt: "Sezione terza del libro due")
    }

    func testVoiceOver_linkedBooks_theOneLeftBehindStaysWhereItWas_followingThePage() throws {
        try linkedBooks(by: ["Collegate", "Segui pagina"], secondArrivesAt: "Sezione terza del libro due")
    }

    private func linkedBooks(by link: [String], secondArrivesAt second: String) throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("lo split screen è solo dell'iPad (§ 11.1)") }
        let vo = XCUIDevice.shared.voiceOverService
        /// Ciò che VoiceOver dice nei prossimi secondi, una volta per frase.
        func listen(_ seconds: TimeInterval) -> [String] {
            var heard: [String] = []
            let end = Date().addingTimeInterval(seconds)
            while Date() < end {
                let now = (try? vo.currentSpeech())?.utterance ?? ""
                if !now.isEmpty, heard.last != now { heard.append(now) }
                usleep(100_000)
            }
            return heard
        }
        /// Lo strofinamento a due dita, `times` volte: un contenitore avanti ogni volta (testo e comandi di sinistra, comandi in alto, comandi e
        /// testo di destra, linea). Torna ciò che si sente all'arrivo.
        func scrub(_ times: Int) -> [String] {
            for _ in 1..<times { GuideBridge.send("scrub"); sleep(2) }
            GuideBridge.send("scrub")
            return listen(4)
        }
        let name = link.joined(separator: ", ")
        let app = launch(["-uiTestSecondBookShorter", "-uiTestGuidePonte"])   // il punto di lettura del primo libro è sulla nota
        app.buttons["Affianca due documenti"].firstMatch.tap()
        choose(app, "Libro tastiera uno")
        choose(app, "Libro tastiera due")
        try vo.enable()
        print("VOCE|collegati|\(name)|aperti|\(listen(5))")
        _ = scrub(2)   // i comandi in alto
        for button in link {
            var said = (try? vo.moveForward())?.utterance ?? ""
            // Il pulsante già scelto si dice con «Selezionato» davanti al nome (qui «Segui pagina», la scelta di partenza).
            for _ in 0..<10 where !said.contains(button) { said = (try? vo.moveForward())?.utterance ?? "" }
            XCTAssertTrue(said.contains(button), "il pulsante «\(button)»: «\(said)»")
            GuideBridge.send("attiva")
            sleep(1)
        }
        _ = scrub(4)   // il testo di sinistra
        var said = ""
        // In «Parallele» il primo libro qui riparte dall'inizio: appena collegati, i due si allineano a quello che il cursore tocca per primo, e lo
        // strofinamento passa prima dal secondo.
        for _ in 0..<45 where !said.contains("Riga 4 in fondo al libro uno") { said = (try? vo.moveForward())?.utterance ?? "" }
        XCTAssertTrue(said.contains("Riga 4 in fondo al libro uno"), "il primo libro si è mosso: «\(said)»")
        /// Da sinistra a destra, e ritorno: ognuno dei due è dov'era.
        func passToTheOther(_ when: String) {
            let right = scrub(4)
            print("VOCE|collegati|\(name)|\(when), a destra|\(right)")
            XCTAssertTrue(right.last?.contains(second) == true, "\(name), \(when): il secondo ha seguito: \(right)")
        }
        func passBack(_ when: String) {
            let left = scrub(2)
            print("VOCE|collegati|\(name)|\(when), a sinistra|\(left)")
            XCTAssertTrue(left.last?.contains("Riga 4 in fondo al libro uno") == true, "\(name), \(when): il primo è ancora lì: \(left)")
        }
        passToTheOther("senza lasciare l'app")
        passBack("senza lasciare l'app")
        passToTheOther("prima di lasciare l'app")
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.activate()
        let back = listen(6)
        print("VOCE|collegati|\(name)|tornati|\(back)")
        XCTAssertTrue(back.last?.contains(second) == true, "\(name): tornati, il cursore è al suo punto: \(back)")
        passBack("tornati da un'altra app")
    }

    /// Comandi alla metà che comanda, scelta della metà, Esc e la domanda, uscita da tastiera.
    func testSplit_keyboardCommandsFollowTheCommandingHalf_andThereIsNoTrap() throws {
        guard UIDevice.current.userInterfaceIdiom == .pad else { throw XCTSkip("lo split screen è solo dell'iPad (§ 11.1)") }
        let app = launch()
        app.buttons["Affianca due documenti"].firstMatch.tap()
        for title in ["Libro tastiera uno", "Libro tastiera due"] { choose(app, title) }
        // all'ingresso è esposto solo il testo della metà sinistra (i contenitori sono sigillati, § 2.3)
        let opened = reading(app, "del libro uno").waitForExistence(timeout: 20)
        if !opened { print("GERARCHIA dello split:\n\(app.debugDescription)") }
        XCTAssertTrue(opened, "lo split è aperto, con la metà sinistra")
        sleep(1)
        // ⌥⌘←: comanda la sinistra; ⌥↓: il titolo seguente della metà sinistra va in cima
        app.press(.leftArrow, [.command, .alternate])
        sleep(1)
        app.press(.downArrow, .alternate)
        let left = reading(app, "Sezione seconda del libro uno")
        XCTAssertTrue(left.waitForExistence(timeout: 5) && isNearTheTop(app, left),
                      "il comando di lettura vale per la metà sinistra")
        // ⌥⌘→: comanda la destra (ora è esposto il suo testo); ⌥↓ vale per lei
        app.press(.rightArrow, [.command, .alternate])
        XCTAssertTrue(reading(app, "Capitolo primo del libro due").waitForExistence(timeout: 5),
                      "⌥⌘→ porta alla metà destra")
        app.press(.downArrow, .alternate)
        let right = reading(app, "Sezione seconda del libro due")
        XCTAssertTrue(right.waitForExistence(timeout: 5) && isNearTheTop(app, right),
                      "dopo ⌥⌘→ il comando di lettura vale per la metà destra")
        // Esc chiede se chiudere la metà che comanda; nella domanda Esc annulla
        escape(app)
        let question = app.alerts.firstMatch
        XCTAssertTrue(question.waitForExistence(timeout: 5), "Esc chiede se chiudere la metà che comanda")
        XCTAssertTrue(question.staticTexts["Chiudi metà destra"].exists, "la domanda è sulla metà destra, quella che comanda")
        sleep(1)
        escape(app)
        XCTAssertTrue(question.waitForNonExistence(timeout: 5), "nella domanda Esc annulla")
        sleep(1)
        // di nuovo Esc, e A capo chiude la metà: la metà che resta torna a schermo intero, poi Esc alla Home
        escape(app)
        XCTAssertTrue(app.alerts.firstMatch.waitForExistence(timeout: 5), "dopo «Annulla» lo split riceve di nuovo i tasti")
        sleep(1)   // la finestra della domanda finisce di comparire e riceve i tasti
        app.pressReturn()
        XCTAssertTrue(app.alerts.firstMatch.waitForNonExistence(timeout: 5), "A capo chiude la metà")
        XCTAssertTrue(reading(app, "libro uno").waitForExistence(timeout: 20), "la metà che resta torna a schermo intero")
        sleep(2)
        escape(app)
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 15), "dallo split alla Home con la sola tastiera")
    }
}
