//
//  ReadingOrderUITests.swift
//  ScaboAppUITests
//
//  L'ORDINE DI LETTURA delle schermate con le schede (giro «accessibilità e completamento», 2026-10-18; LAYER2 § 12.1):
//  VoiceOver legge il TITOLO della schermata, subito dopo le TRE SCHEDE (Home, Ricerca, Impostazioni, quella selezionata
//  segnata), poi i COMANDI della barra in alto (Indietro, Tag, Affianca, Importa, …), poi il CONTENUTO; nessun elemento
//  due volte. Prima della cura, sull'iPad con iPadOS 27 e sull'iPhone le schede si leggevano per ULTIME, dopo tutta la
//  libreria (misura del giro). Il test fissa l'ordine su ogni schermata con le schede, sull'iPad e sull'iPhone: una
//  regressione futura, anche un cambio del sistema, lo fa diventare rosso.
//
//  Strumento: l'albero d'accessibilità esposto ai test d'interfaccia (lo stesso che percorre VoiceOver), letto in
//  profondità; ogni foglia ha una ZONA: titolo (`screen.title`), scheda (pulsante col nome di una scheda fuori dalla barra
//  in alto e dalle liste), barra (dentro la barra di navigazione), contenuto (il resto). Il seme `-uiTestSeedHomeOrder`
//  crea tre libri, due workspace (il primo con una cartella) e un segnalibro con un tag: nomi inventati.
//

import Vision
import XCTest

final class ReadingOrderUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true   // vogliamo tutte le schermate, non solo la prima che cade
    }

    func testReadingOrder_titleTabsCommandsContent_onEveryScreenWithTabs() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")

        check(app, screen: "ScaboPDF", tab: "Home", content: [
            "Libro di prova tre, documento, 3 pagine", "Libro di prova due, documento, 3 pagine",
            "Libro di prova uno, documento, 3 pagine", "Workspaces", "Nuovo workspace",
            "Workspace di prova A, workspace, 1 cartella", "Workspace di prova B, workspace, vuoto"])

        XCTAssertTrue(app.tapTab("Ricerca"), "scheda Ricerca")
        XCTAssertTrue(app.waitForScreen("Ricerca"))
        check(app, screen: "Ricerca", tab: "Ricerca", content: ["Cerca nei documenti"])

        XCTAssertTrue(app.tapTab("Impostazioni"), "scheda Impostazioni")
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        check(app, screen: "Impostazioni", tab: "Impostazioni", content: ["Comandi da tastiera"])
        let keyboardRow = app.cells.staticTexts["Comandi da tastiera"].firstMatch
        if keyboardRow.waitForExistence(timeout: 5) {
            keyboardRow.tap()
            XCTAssertTrue(app.waitForScreen("Comandi da tastiera"))
            check(app, screen: "Comandi da tastiera", tab: "Impostazioni",
                  content: ["Scorri avanti. Tasti: Comando più freccia giù. Avanza di una schermata nella lettura."])
            app.backButton.tap()
        } else { XCTFail("riga «Comandi da tastiera» assente") }

        XCTAssertTrue(app.tapTab("Home"), "scheda Home")
        XCTAssertTrue(app.waitForScreen("ScaboPDF"))
        app.buttons["Tag"].firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Tag"))
        check(app, screen: "Tag", tab: "Home", content: ["Importante"])
        app.cells.staticTexts["Importante"].firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Segnalibri per tag"))
        check(app, screen: "Segnalibri per tag", tab: "Home", content: ["Filtra per tag"])
        app.backButton.tap()
        XCTAssertTrue(app.waitForScreen("Tag"))
        app.backButton.tap()
        XCTAssertTrue(app.waitForScreen("ScaboPDF"))

        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Workspace di prova A")).firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Workspace di prova A"))
        check(app, screen: "Workspace di prova A", tab: "Home", content: ["Cartella di prova, cartella, 1 file"])
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Cartella di prova")).firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Cartella di prova"))
        check(app, screen: "Cartella di prova", tab: "Home", content: ["Libro di prova uno, documento, 3 pagine"])
    }

    // MARK: - Verifica di una schermata

    private struct Leaf {
        let type: String, label: String, identifier: String, frame: CGRect, selected: Bool, zone: String, inCell: Bool
    }

    private func check(_ app: XCUIApplication, screen: String, tab: String, content expected: [String],
                       file: StaticString = #filePath, line: UInt = #line) {
        sleep(1)
        let leaves = self.leaves(app, screen: screen)
        let zones = leaves.map(\.zone)
        let names = leaves.map { "\($0.zone):\($0.label)" }.joined(separator: " | ")
        // 1. prima il titolo della schermata
        XCTAssertEqual(leaves.first?.zone, "titolo", "«\(screen)»: il primo elemento è il titolo — \(names)", file: file, line: line)
        XCTAssertEqual(leaves.first?.label, screen, "«\(screen)»: titolo giusto", file: file, line: line)
        // 2. subito dopo le tre schede, nell'ordine, con quella giusta selezionata
        let tabs = Array(leaves.dropFirst().prefix(3))
        XCTAssertEqual(tabs.map(\.zone), ["scheda", "scheda", "scheda"], "«\(screen)»: le schede subito dopo il titolo — \(names)",
                       file: file, line: line)
        XCTAssertEqual(tabs.map(\.label), XCUIApplication.tabNames, "«\(screen)»: schede nell'ordine", file: file, line: line)
        XCTAssertEqual(tabs.filter(\.selected).map(\.label), [tab], "«\(screen)»: scheda selezionata", file: file, line: line)
        // 3. poi la barra (comandi), poi il contenuto; titolo e schede mai più
        let rest = Array(zones.dropFirst(4))
        XCTAssertFalse(rest.contains("titolo") || rest.contains("scheda"), "«\(screen)»: titolo e schede una volta sola — \(names)",
                       file: file, line: line)
        if let firstContent = rest.firstIndex(of: "contenuto"), let lastBar = rest.lastIndex(of: "barra") {
            XCTAssertLessThan(lastBar, firstContent, "«\(screen)»: i comandi della barra prima del contenuto — \(names)", file: file, line: line)
        }
        // 4. il contenuto atteso c'è, una volta. È una riga e non un'intestazione di sezione: le intestazioni e i piè di
        // sezione delle tabelle di sistema compaiono anche in coda all'albero (il sistema le ripete), e VoiceOver vero su
        // iOS 27 le dice una volta sola (`VoiceOverOrderUITests` legge le Impostazioni fino in fondo: campo, giro
        // «accessibilità e completamento»).
        for label in expected {
            let n = leaves.filter { $0.zone == "contenuto" && $0.label == label }.count
            XCTAssertEqual(n, 1, "«\(screen)»: «\(label)» nel contenuto una volta (trovato \(n)) — \(names)", file: file, line: line)
        }
        // 5. nessun elemento due volte (stessa etichetta, stesso tipo, stessa cornice). Fuori dalle righe delle liste: lì
        // il difetto nasce (una lista ripete in coda le viste accessibili delle sue intestazioni); dentro, righe diverse
        // fuori schermo possono avere la stessa cornice fittizia.
        var seen = Set<String>()
        for l in leaves where !l.inCell {
            let key = "\(l.type)|\(l.label)|\(Int(l.frame.minX)),\(Int(l.frame.minY)),\(Int(l.frame.width)),\(Int(l.frame.height))"
            XCTAssertTrue(seen.insert(key).inserted, "«\(screen)»: elemento doppio «\(l.label)»", file: file, line: line)
        }
    }

    /// Le foglie dell'albero d'accessibilità in profondità, con la zona. Le figlie di un pulsante (la sua etichetta) e di una
    /// cella con etichetta propria non sono elementi a sé; le barre di scorrimento non si leggono.
    private func leaves(_ app: XCUIApplication, screen: String) -> [Leaf] {
        guard let snapshot = try? app.snapshot() else { XCTFail("snapshot non riuscito"); return [] }
        var out: [Leaf] = []
        var raw: [String] = []
        let leafTypes: Set<XCUIElement.ElementType> = [.button, .staticText, .searchField, .switch, .textField, .link, .image,
                                                       .segmentedControl, .slider, .cell, .tab, .other]
        func walk(_ s: XCUIElementSnapshot, depth: Int, inBar: Bool, inList: Bool, inLeaf: Bool, inCell: Bool = false) {
            let f = s.frame
            raw.append("ORDINE|\(screen)|\(depth)|\(Self.typeName(s.elementType))|\(s.label)|\(s.identifier)|"
                + String(format: "(%.0f,%.0f %.0fx%.0f)", f.minX, f.minY, f.width, f.height) + "|sel=\(s.isSelected)")
            let bar = inBar || s.elementType == .navigationBar
            let list = inList || [.table, .collectionView, .cell].contains(s.elementType)
            let cell = inCell || s.elementType == .cell
            let labelled = !s.label.isEmpty && !s.label.hasPrefix("Barra di scorrimento")
            var isLeaf = false
            if !inLeaf, leafTypes.contains(s.elementType), labelled {
                switch s.elementType {
                case .cell, .other: isLeaf = s.children.isEmpty || s.elementType == .cell
                default: isLeaf = true
                }
            }
            if isLeaf {
                let zone: String
                if s.identifier == "screen.title" { zone = "titolo" }
                else if bar { zone = "barra" }
                else if !list, s.elementType == .button, XCUIApplication.tabNames.contains(s.label) { zone = "scheda" }
                else { zone = "contenuto" }
                out.append(Leaf(type: Self.typeName(s.elementType), label: s.label, identifier: s.identifier, frame: f,
                                selected: s.isSelected, zone: zone, inCell: cell))
            }
            for c in s.children {
                walk(c, depth: depth + 1, inBar: bar, inList: list, inLeaf: inLeaf || isLeaf, inCell: cell)
            }
        }
        walk(snapshot, depth: 0, inBar: false, inList: false, inLeaf: false)
        // Fotografia per il laboratorio (righe ORDINE/VO nel registro del test; nessun testo dei volumi: seme inventato).
        let order = out.enumerated().map { "VO|\(screen)|\($0.offset + 1)|\($0.element.zone)|\($0.element.type)|\($0.element.label)|"
            + String(format: "(%.0f,%.0f %.0fx%.0f)", $0.element.frame.minX, $0.element.frame.minY, $0.element.frame.width,
                     $0.element.frame.height) + "|sel=\($0.element.selected)" }
        print((raw + order).joined(separator: "\n"))
        if let dir = ProcessInfo.processInfo.environment["SCABO_SHOTS"], !dir.isEmpty {
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            let file = URL(fileURLWithPath: dir).appendingPathComponent(screen.replacingOccurrences(of: " ", with: "_") + ".png")
            try? XCUIScreen.main.screenshot().pngRepresentation.write(to: file)
        }
        return out
    }

    static func typeName(_ t: XCUIElement.ElementType) -> String {
        switch t {
        case .application: return "application"
        case .window: return "window"
        case .other: return "other"
        case .button: return "button"
        case .staticText: return "staticText"
        case .cell: return "cell"
        case .table: return "table"
        case .collectionView: return "collectionView"
        case .navigationBar: return "navigationBar"
        case .tabBar: return "tabBar"
        case .toolbar: return "toolbar"
        case .image: return "image"
        case .searchField: return "searchField"
        case .switch: return "switch"
        case .segmentedControl: return "segmentedControl"
        case .scrollView: return "scrollView"
        case .textField: return "textField"
        default: return "type\(t.rawValue)"
        }
    }

    // MARK: - Il numero di pagina segue lo scorrimento (giro «verifiche e rifiniture», 22 dicembre 2026)

    /// Scorrendo col dito, avanti e indietro, la pagina scritta in alto è a ogni passo quella del primo paragrafo sullo schermo; e il libro
    /// chiuso e riaperto riparte dal punto a cui si era arrivati. Nel libro di prova ogni paragrafo comincia dicendo la sua pagina.
    func testThePageNumberFollowsTheScroll_andTheBookReopensThere() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedPagedBook", XCUIApplication.reportsKeysArgument]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro di molte pagine")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nella Home")
        book.tap()
        XCTAssertEqual(try settledTopPage(app), 1, "il libro si apre all'inizio")
        XCTAssertEqual(try writtenPage(app), 1, "e in alto c'è scritto che si è a pagina 1")

        var last = 1
        for step in 1...8 {
            let forward = step != 5 && step != 6   // due passi indietro in mezzo
            if forward { app.swipeUp() } else { app.swipeDown() }
            let top = try settledTopPage(app), written = try writtenPage(app)
            print("passo \(step): in alto \(written), primo paragrafo sullo schermo a pagina \(top)")
            XCTAssertEqual(written, top, "passo \(step): la pagina scritta è quella del primo paragrafo sullo schermo")
            last = top
        }
        XCTAssertGreaterThan(last, 5, "si è andati avanti nel libro")

        // Usciti dall'app e tornati (un messaggio, una telefonata): lo schermo è com'era.
        let before = try settledTop(app)
        XCUIDevice.shared.press(.home)
        app.activate()
        sleep(2)
        let after = try settledTop(app)
        print("tornati nell'app: in cima \(after), prima \(before)")
        XCTAssertEqual(after.page, before.page, "tornando nell'app si ritrova la stessa pagina")
        XCTAssertEqual(after.y, before.y, accuracy: 1, "e il testo non si è spostato")

        // Chiuso e riaperto: la lettura riparte da lì (il paragrafo in cima può essere il seguente, se il primo era tagliato).
        app.pressEscape()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 15), "si torna alla Home")
        book.tap()
        let reopened = try settledTopPage(app)
        print("riaperto: primo paragrafo sullo schermo a pagina \(reopened); prima era \(last)")
        XCTAssertTrue((last...(last + 1)).contains(reopened), "riaperto a pagina \(reopened), si era a pagina \(last)")
    }

    /// Girando lo schermo si resta sullo stesso passo: le righe cambiano lunghezza, il paragrafo in cima no.
    func testTurningTheScreen_keepsThePlaceInTheBook() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedPagedBook"]
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro di molte pagine")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nella Home")
        book.tap()
        _ = try settledTopPage(app)
        for _ in 1...8 { app.swipeUp(velocity: .fast) }
        let start = try settledTopPage(app)
        XCTAssertGreaterThan(start, 24, "si è andati lontano nel libro")
        for (name, orientation) in [("in orizzontale", UIDeviceOrientation.landscapeLeft), ("di nuovo in verticale", .portrait)] {
            XCUIDevice.shared.orientation = orientation
            sleep(1)
            let now = try settledTopPage(app)
            print("\(name): in cima la pagina \(now), prima della rotazione la \(start)")
            XCTAssertLessThanOrEqual(abs(now - start), 1, "\(name): in cima c'è la pagina \(now), prima la \(start)")
        }
        XCTAssertEqual(try writtenPage(app), try settledTopPage(app), "la pagina scritta è quella del primo paragrafo sullo schermo")
    }

    /// Avanti nel libro col dito, un tocco in cima allo schermo per tornare all'inizio, e poi VoiceOver (vero): il cursore parte dall'inizio.
    /// Prima ripartiva dal vecchio punto (28 dicembre 2026).
    func testVoiceOver_afterTheTapAtTheTop_startsFromTheBeginning() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let vo = XCUIDevice.shared.voiceOverService
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedPagedBook"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro di molte pagine")).firstMatch.tap()
        _ = try settledTopPage(app)
        for _ in 1...6 { app.swipeUp() }
        XCTAssertGreaterThan(try settledTopPage(app), 5, "si è andati avanti nel libro")
        // Sull'iPhone accanto all'isola; sull'iPad al centro, fra l'ora e la batteria.
        let x = UIDevice.current.userInterfaceIdiom == .pad ? 0.4 : 0.2
        app.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0)).withOffset(CGVector(dx: 0, dy: 8)).tap()
        sleep(2)
        XCTAssertEqual(try settledTopPage(app), 1, "il tocco in cima riporta all'inizio")
        try vo.enable()
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(4)
        func page(_ text: String) -> Int? { text.firstMatch(of: /Pagina ([0-9]+)/).flatMap { Int($0.1) } }
        let next = (try? vo.moveForward())?.utterance ?? "", back = (try? vo.moveBackward())?.utterance ?? ""
        print("VOCE|tocco in cima|avanti «\(next.prefix(24))», indietro «\(back.prefix(24))»")
        XCTAssertEqual(page(next), 2, "avanti c'è il secondo paragrafo: «\(next)»")
        XCTAssertEqual(page(back), 1, "e indietro il primo: «\(back)»")
    }

    /// Lo stesso con VoiceOver vero: girando lo schermo il cursore resta sul suo paragrafo. Prima restava nello stesso posto dello schermo,
    /// dove intanto era arrivato un altro paragrafo.
    func testVoiceOver_turningTheScreen_keepsTheCursorOnItsParagraph() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let vo = XCUIDevice.shared.voiceOverService
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedPagedBook"]
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro di molte pagine")).firstMatch.tap()
        _ = try settledTopPage(app)
        try vo.enable()
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(3)
        var said = ""
        for _ in 0..<20 { said = (try? vo.moveForward())?.utterance ?? said }
        /// La pagina con cui comincia ciò che VoiceOver dice: ogni paragrafo comincia dicendo la sua.
        func page(_ text: String) -> Int? { text.firstMatch(of: /Pagina ([0-9]+)/).flatMap { Int($0.1) } }
        let start = try XCTUnwrap(page(said), "il cursore è su un paragrafo: «\(said)»")
        XCTAssertGreaterThan(start, 10, "si è andati avanti nel libro")
        for (name, orientation) in [("in orizzontale", UIDeviceOrientation.landscapeLeft), ("di nuovo in verticale", .portrait)] {
            XCUIDevice.shared.orientation = orientation
            sleep(4)
            let next = (try? vo.moveForward())?.utterance ?? "", back = (try? vo.moveBackward())?.utterance ?? ""
            print("VOCE|rotazione|\(name)|era a pagina \(start); avanti «\(next.prefix(20))», indietro «\(back.prefix(20))»")
            XCTAssertEqual(page(next), start + 1, "\(name): avanti c'è il paragrafo dopo: «\(next)»")
            XCTAssertEqual(page(back), start, "\(name): e indietro quello di prima: «\(back)»")
        }
    }

    /// Con VoiceOver vero, scorrere di una schermata dalla tastiera e girare subito lo schermo: il cursore è ancora sul suo paragrafo. Prima
    /// lo scorrimento spostava il punto dell'app e non il cursore, e la rotazione portava lì anche lui (23 dicembre 2026).
    func testVoiceOver_scrollingByAScreenful_thenTurning_keepsTheCursor() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let vo = XCUIDevice.shared.voiceOverService
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedPagedBook", "-uiTestGuidePonte"]
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro di molte pagine")).firstMatch.tap()
        _ = try settledTopPage(app)
        try vo.enable()
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(3)
        func page(_ text: String) -> Int? { text.firstMatch(of: /Pagina ([0-9]+)/).flatMap { Int($0.1) } }
        var said = ""
        for _ in 0..<20 { said = (try? vo.moveForward())?.utterance ?? said }
        let start = try XCTUnwrap(page(said), "il cursore è su un paragrafo: «\(said)»")
        let topBefore = try settledTopPage(app)
        GuideBridge.send("schermata-avanti")
        sleep(1)
        let top = try settledTopPage(app), now = (try? vo.currentSpeech())?.utterance ?? ""
        print("VOCE|schermata|cursore a pagina \(start), in cima \(topBefore) e poi \(top); si sente «\(now.prefix(24))»")
        XCTAssertGreaterThan(top, topBefore, "lo schermo è scorso")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(4)
        let next = (try? vo.moveForward())?.utterance ?? "", back = (try? vo.moveBackward())?.utterance ?? ""
        print("VOCE|schermata|girato: avanti «\(next.prefix(24))», indietro «\(back.prefix(24))»")
        XCTAssertEqual(page(next), start + 1, "avanti c'è il paragrafo dopo: «\(next)»")
        XCTAssertEqual(page(back), start, "e indietro il suo: «\(back)»")
    }

    /// La pagina scritta in alto, letta dalla fotografia dello schermo: mentre si legge, la barra dei comandi non è fra gli elementi
    /// d'accessibilità (i due contenitori separati, LAYER2 § 2.3), quindi il suo testo non si può cercare.
    private func writtenPage(_ app: XCUIApplication) throws -> Int {
        let photo = try XCTUnwrap(app.screenshot().image.cgImage, "la fotografia dello schermo")   // dritta solo in verticale
        let scale = CGFloat(photo.width) / app.frame.width
        let height = app.collectionViews.firstMatch.frame.minY * scale
        var words: [String] = []
        // Il numero sta a destra: prima quel pezzo da solo, che si riconosce meglio, poi tutta la barra (sull'iPhone va a capo).
        for x in [0.8, 0.5, 0] {
            let part = CGRect(x: CGFloat(photo.width) * x, y: 0, width: CGFloat(photo.width) * (1 - x), height: height)
            let request = VNRecognizeTextRequest()
            request.usesLanguageCorrection = false
            try VNImageRequestHandler(cgImage: XCTUnwrap(photo.cropping(to: part))).perform([request])
            let found = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            if let page = found.lazy.compactMap({ $0.firstMatch(of: /([0-9]+) di 120/).flatMap { Int($0.1) } }).first { return page }
            words += found
        }
        return try XCTUnwrap(nil, "in alto non c'è «N di 120»: \(words)")
    }

    private func settledTopPage(_ app: XCUIApplication) throws -> Int { try settledTop(app).page }

    /// Il primo paragrafo (uno per pagina) di cui si vede il testo sotto la barra, quando lo scorrimento si è fermato: la pagina, e dove comincia.
    private func settledTop(_ app: XCUIApplication) throws -> (page: Int, y: CGFloat) {
        let text = app.collectionViews.firstMatch
        XCTAssertTrue(text.waitForExistence(timeout: 30), "il testo del libro")
        var before: (page: Int, y: CGFloat)?
        for _ in 0..<20 {
            let edge = text.frame.minY + 8   // il margine sotto il testo di un paragrafo già passato non conta
            let rows = try text.snapshot().children.compactMap { row -> (page: Int, y: CGFloat)? in
                guard row.frame.maxY > edge, let m = row.label.firstMatch(of: /^Pagina ([0-9]+):/), let page = Int(m.1) else { return nil }
                return (page, row.frame.minY)
            }
            let now = rows.min { $0.y < $1.y }
            if let now, let before, now == before { return now }
            before = now
            usleep(200_000)
        }
        return try XCTUnwrap(before, "nessun paragrafo sullo schermo")
    }

    // MARK: - Il testo dentro lo schermo (giro «la guida, chiusura e test esterno», 19 dicembre 2026)

    /// Un libro aperto già in orizzontale: ogni elemento del testo sta dentro la finestra, e così dopo una rotazione in verticale e di nuovo
    /// in orizzontale. Prima della cura (`ContinuousReadingView.columnWidth`), sull'iPhone 16 in orizzontale, le celle uscivano dal bordo
    /// destro di 59 punti e il testo di 39, aperto in orizzontale e anche ruotato di nuovo in orizzontale (misurato il 19 dicembre 2026).
    func testTheTextStaysOnScreen_whenABookOpensInLandscape() throws {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedLongParagraphs"]
        XCUIDevice.shared.orientation = .landscapeLeft
        addTeardownBlock { XCUIDevice.shared.orientation = .portrait }
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro dei paragrafi lunghi")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 15), "il libro è nella Home")
        book.tap()
        let heading = app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Capitolo dei paragrafi lunghi")).firstMatch
        XCTAssertTrue(heading.waitForExistence(timeout: 30), "il lettore si apre")
        sleep(2)
        assertTextInsideTheWindow(app, when: "aperto in orizzontale")
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        assertTextInsideTheWindow(app, when: "ruotato in verticale")
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        assertTextInsideTheWindow(app, when: "di nuovo in orizzontale")
    }

    /// Gli elementi del testo visibili (le celle del lettore) stanno dentro la finestra, con un punto di tolleranza.
    private func assertTextInsideTheWindow(_ app: XCUIApplication, when: String, file: StaticString = #filePath, line: UInt = #line) {
        let window = app.windows.firstMatch.frame
        let texts = app.staticTexts.matching(NSPredicate(format: "label BEGINSWITH %@ OR label CONTAINS %@",
                                                         "Paragrafo lungo", "Capitolo dei paragrafi")).allElementsBoundByIndex
        var seen = 0
        for t in texts where t.exists && t.frame.intersects(window) {
            seen += 1
            XCTAssertLessThanOrEqual(t.frame.maxX, window.maxX + 1,
                                     "\(when): «\(t.label.prefix(30))» esce a destra di \(t.frame.maxX - window.maxX) punti", file: file, line: line)
            XCTAssertGreaterThanOrEqual(t.frame.minX, window.minX - 1, "\(when): «\(t.label.prefix(30))» esce a sinistra", file: file, line: line)
        }
        XCTAssertGreaterThan(seen, 0, "\(when): qualche elemento del testo in vista", file: file, line: line)
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = "testo-\(when)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }
}
