//
//  VisualResourceTests.swift
//  ScaboAppTests
//
//  Le RISORSE VISIVE nella lettura (giro 2026-10-12, `docs/RISORSE_VISIVE.md`): l'elemento additivo annunciato come
//  tale, le sue azioni, il testo della regione che resta raggiungibile con lo swipe, i rotori «Tabelle» e «Immagini»,
//  la Consultazione Rapida e il ritaglio della SOLA regione. Testi sintetici e neutri; il PDF è generato qui. Il foglio
//  di condivisione è intercettato: nessuna interfaccia di sistema compare durante le prove.
//

import XCTest
import PDFKit
import ScaboCore
@testable import ScaboApp
import ScaboChain

final class VisualResourceTests: XCTestCase {

    // MARK: - Fixture

    private func seg(_ id: String, _ text: String, role: String = "BODY", page: Int = 1) -> ContentSegment {
        ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: page)
    }

    private func visual(_ kind: VisualResourceKind, id: String, contained: Int, caption: String? = nil,
                        bbox: [Double] = [60, 200, 360, 320]) -> ContentSegment {
        let text = caption.map { "\(kind.word): \($0)" } ?? kind.word
        return ContentSegment(id: id, role: VISUAL_RESOURCE_ROLE, text: text, lengthCategory: "",
                              acousticIntro: acousticIntroFor(VISUAL_RESOURCE_ROLE, ""), memoryRefresh: "", sourcePage: 1,
                              visualResource: VisualResourcePayload(kind: kind, pageIndex: 0, bbox: bbox, containedElements: contained))
    }

    /// Titolo, paragrafo, TABELLA con due elementi di testo, paragrafo, FIGURA senza testo, paragrafo.
    private func flow() -> [ContentSegment] {
        [seg("n0", "Capitolo primo", role: "HEADING_1"),
         seg("n1", "Il paragrafo che precede la tabella del raccolto."),
         visual(.table, id: "vr_p0_0", contained: 2, caption: "Il raccolto per stagione"),
         seg("n2", "Stagione Raccolto Primavera Grano"),
         seg("n3", "Estate Orzo Autunno Uva"),
         seg("n4", "Il paragrafo che segue la tabella."),
         visual(.figure, id: "vr_p0_1", contained: 0),
         seg("n5", "L'ultimo paragrafo dopo la figura.")]
    }

    private func content(_ segs: [ContentSegment]) -> PaginatedContent {
        PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segs)], totalSegments: segs.count)
    }

    private func renderedView(_ segs: [ContentSegment]) -> ContinuousReadingView {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        view.render(content(segs))
        return view
    }

    private func actionNames(_ view: ContinuousReadingView, _ index: Int) -> [String] {
        (view.makeConfiguredCellForTesting(at: index)?.accessibilityCustomActions ?? []).map { $0.name }
    }

    /// Un PDF di una pagina 420×595 con una tabella disegnata (filetti e parole neutre) fra due paragrafi.
    private func syntheticPDF() -> Data {
        UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 420, height: 595)).pdfData { ctx in
            ctx.beginPage()
            let font = UIFont.systemFont(ofSize: 12)
            ("Il paragrafo che precede la tabella del raccolto." as NSString).draw(at: CGPoint(x: 60, y: 120), withAttributes: [.font: font])
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor.black.cgColor); cg.setLineWidth(1)
            for r in 0...3 { cg.move(to: CGPoint(x: 60, y: 200 + r * 40)); cg.addLine(to: CGPoint(x: 360, y: 200 + r * 40)) }
            for c in 0...2 { cg.move(to: CGPoint(x: 60 + c * 150, y: 200)); cg.addLine(to: CGPoint(x: 60 + c * 150, y: 320)) }
            cg.strokePath()
            for (i, w) in ["Stagione", "Raccolto", "Primavera", "Grano", "Estate", "Orzo"].enumerated() {
                (w as NSString).draw(at: CGPoint(x: 70 + (i % 2) * 150, y: 212 + (i / 2) * 40), withAttributes: [.font: font])
            }
            ("Il paragrafo che segue la tabella." as NSString).draw(at: CGPoint(x: 60, y: 360), withAttributes: [.font: font])
        }
    }

    // MARK: - Annuncio e testo raggiungibile

    func test_elementIsAnnounced_asVisualResource_withTypeAndCaption() {
        let view = renderedView(flow())
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 2)?.accessibilityLabel,
                       "Risorsa visiva. Tabella: Il raccolto per stagione")
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 6)?.accessibilityLabel, "Risorsa visiva. Figura")
    }

    /// Il vincolo del giro: il testo della regione resta nel flusso, elemento per elemento, subito dopo l'annuncio.
    func test_textOfRegion_staysReachable_asOrdinaryElements() {
        let view = renderedView(flow())
        XCTAssertEqual(view.currentSegments.count, 8)
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 3)?.accessibilityLabel, "Stagione Raccolto Primavera Grano")
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 4)?.accessibilityLabel, "Estate Orzo Autunno Uva")
        // Tolti gli elementi «risorsa visiva», il flusso è quello del libro.
        XCTAssertEqual(view.currentSegments.filter { $0.visualResource == nil }.map { $0.id }, ["n0", "n1", "n2", "n3", "n4", "n5"])
    }

    // MARK: - Il testo dentro la risorsa (decisione 56)

    /// Titolo, paragrafo, TABELLA che porta dentro di sé le sue scritte, paragrafo, GRAFICO con le sue scritte, FIGURA senza scritte.
    private func isolatedFlow() -> [ContentSegment] {
        func inside(_ kind: VisualResourceKind, _ id: String, _ text: String, _ rows: [[String]]?) -> ContentSegment {
            ContentSegment(id: id, role: VISUAL_RESOURCE_ROLE, text: text, lengthCategory: "", acousticIntro: "", memoryRefresh: "", sourcePage: 1,
                           visualResource: VisualResourcePayload(kind: kind, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 0,
                                                                 content: rows.map { VisualResourceContent(rows: $0) }))
        }
        return [seg("n0", "Capitolo primo", role: "HEADING_1"),
                seg("n1", "Il paragrafo che precede la tabella del raccolto."),
                inside(.table, "vr_p0_0", "Tabella: Il raccolto per stagione", [["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]]),
                seg("n2", "Il paragrafo che segue la tabella."),
                inside(.figure, "vr_p0_1", "Grafico", [["10", "20", "30"], ["Primavera", "Estate"]]),
                inside(.figure, "vr_p0_2", "Figura", nil)]
    }

    /// La tabella è un elemento solo: si annuncia col suo tipo e la sua didascalia, e lo swipe porta al paragrafo dopo.
    func test_isolatedResource_isOneElement_andTheNextOneIsTheText() {
        let view = renderedView(isolatedFlow())
        XCTAssertEqual((1...5).map { view.makeConfiguredCellForTesting(at: $0)?.accessibilityLabel },
                       ["Il paragrafo che precede la tabella del raccolto.", "Tabella: Il raccolto per stagione",
                        "Il paragrafo che segue la tabella.", "Grafico", "Figura"])
        XCTAssertEqual(actionNames(view, 2).prefix(2), ["Leggi la tabella", "Estrai come immagine"])
        XCTAssertEqual(actionNames(view, 4).prefix(2), ["Leggi le scritte", "Estrai come immagine"])
        XCTAssertEqual(actionNames(view, 5).first, "Estrai come immagine", "senza scritte niente lettura")
        for i in [2, 4, 5] { XCTAssertFalse(actionNames(view, i).contains("Salta la risorsa"), "un elemento solo: lo swipe la supera") }
    }

    /// L'azione arriva alla lettura con la risorsa giusta e il posto a cui tornare.
    func test_readAction_reachesTheReading_withTheResourceAndThePlace() throws {
        final class Spy: ReadingElementCoordinator {
            var read: [(VisualResourcePayload, String, Int, String)] = []
            func existingBookmark(forSegmentId id: String) -> Bookmark? { nil }
            func addBookmark(segmentId: String, orderIndex: Int, segmentText: String) {}
            func editBookmark(_ bookmark: Bookmark) {}
            func removeBookmark(_ bookmark: Bookmark) {}
            func presentElementMenu(segmentId: String, orderIndex: Int, segmentText: String, sourcePoint: CGPoint) {}
            func readVisualResource(_ payload: VisualResourcePayload, segmentId: String, orderIndex: Int, label: String) {
                read.append((payload, segmentId, orderIndex, label))
            }
        }
        let view = renderedView(isolatedFlow())
        let spy = Spy()
        view.elementCoordinator = spy
        let action = try XCTUnwrap(view.makeConfiguredCellForTesting(at: 2)?.accessibilityCustomActions?.first)
        XCTAssertEqual(action.actionHandler?(action), true)
        XCTAssertEqual(spy.read.count, 1)
        XCTAssertEqual(spy.read.first?.0.content?.rows.count, 3)
        XCTAssertEqual(spy.read.first?.1, "vr_p0_0")
        XCTAssertEqual(spy.read.first?.2, 2)
        XCTAssertEqual(spy.read.first?.3, "Tabella: Il raccolto per stagione")
    }

    /// La finestra: la testata con tipo, didascalia e pagina, poi una riga stampata per riga; chiusa, avvisa una volta sola.
    func test_reader_saysHeadingPageAndRows_andClosesOnce() throws {
        let resource = isolatedFlow()[2]
        var closed = 0
        let reader = VisualResourceReaderViewController(payload: try XCTUnwrap(resource.visualResource), heading: resource.text, language: "en") { closed += 1 }
        let window = sceneWindow(width: 393, height: 852)
        let nav = UINavigationController(rootViewController: reader)
        window.rootViewController = nav; window.makeKeyAndVisible(); reader.loadViewIfNeeded(); nav.view.layoutIfNeeded()
        defer { window.isHidden = true }
        XCTAssertEqual(reader.title, "Tabella")
        XCTAssertEqual(reader.rowsForTesting, ["Stagione, Raccolto", "Primavera, Grano", "Estate, Orzo"])
        let table = try XCTUnwrap(reader.view.subviews.compactMap { $0 as? UITableView }.first)
        let head = reader.tableView(table, cellForRowAt: IndexPath(row: 0, section: 0))
        XCTAssertEqual(head.accessibilityLabel, "Tabella: Il raccolto per stagione")
        XCTAssertEqual(spokenRuns(of: head), [SpokenRun("it", "Tabella: "), SpokenRun("en", "Il raccolto per stagione")], "il tipo lo dice l'app, la didascalia è del libro")
        XCTAssertEqual(head.accessibilityValue, "pagina 1 del file originale")
        XCTAssertEqual(head.accessibilityLanguage, "it", "il valore e «intestazione» si dicono in italiano")
        XCTAssertTrue(head.accessibilityTraits.contains(.header))
        let row = reader.tableView(table, cellForRowAt: IndexPath(row: 1, section: 1))
        XCTAssertEqual(row.accessibilityLabel, "Primavera, Grano")
        XCTAssertEqual(spokenRuns(of: row).map(\.language), ["en"], "la voce è quella del libro")
        // Il sistema, con l'accessibilità già caricata, dà una stringa vuota al posto di niente: per VoiceOver è lo stesso.
        XCTAssertTrue((row.accessibilityValue ?? "").isEmpty)
        XCTAssertEqual(table.numberOfRows(inSection: 1), 3)
        XCTAssertTrue(reader.accessibilityPerformEscape())
        let done = expectation(description: "chiusa")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { done.fulfill() }
        wait(for: [done], timeout: 5)
        XCTAssertLessThanOrEqual(closed, 1)
    }

    // MARK: - Cella per cella (giro 6)

    private func harvestGrid(doubts: Set<TableGridDoubt> = []) -> TableGrid {
        let rows = [["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", ""]]
        let cells = rows.enumerated().flatMap { r, row in row.enumerated().map { TableGrid.Cell(row: r, rowCount: 1, column: $0.offset, columnCount: 1, text: $0.element) } }
        return TableGrid(rows: 3, columns: 2, cells: cells, headerRows: 1, namesRows: true, above: [], below: ["Fonte: il mugnaio"], doubts: doubts)
    }
    private func openedReader(_ outcome: TableGridReader.Outcome) throws -> VisualResourceReaderViewController {
        let resource = isolatedFlow()[2]
        let reader = VisualResourceReaderViewController(payload: try XCTUnwrap(resource.visualResource), heading: resource.text, language: "en", cells: { outcome }, onClose: {})
        let nav = UINavigationController(rootViewController: reader)
        let window = sceneWindow(width: 393, height: 852)
        window.rootViewController = nav; window.makeKeyAndVisible(); reader.loadViewIfNeeded()
        addTeardownBlock { @MainActor in window.isHidden = true }
        XCTAssertNil(reader.gridViewForTesting, "finché le celle non sono pronte non c'è una tabella vuota")
        let ready = expectation(for: NSPredicate { _, _ in MainActor.assumeIsolated { reader.gridViewForTesting != nil || reader.navigationItem.leftBarButtonItem == nil } }, evaluatedWith: nil)
        wait(for: [ready], timeout: 5)
        nav.view.layoutIfNeeded()
        return reader
    }

    /// La tabella è una tabella di dati del sistema: righe, colonne, intestazioni, e una cella vuota che si dice.
    func test_reader_cellByCell_isASystemDataTable() throws {
        let reader = try openedReader(.grid(harvestGrid()))
        let grid = try XCTUnwrap(reader.gridViewForTesting), board = grid.boardForTesting
        XCTAssertEqual(board.accessibilityContainerType, .dataTable)
        XCTAssertEqual([board.accessibilityRowCount(), board.accessibilityColumnCount()], [3, 2])
        XCTAssertEqual(grid.cellsForTesting.map(\.accessibilityLabel), ["Stagione", "Raccolto", "Primavera", "Grano", "Estate", "vuota"])
        XCTAssertEqual(grid.cellsForTesting.flatMap { spokenRuns(of: $0).map(\.language) }, ["en", "en", "en", "en", "en", "it"])
        XCTAssertEqual(Set(grid.cellsForTesting.map(\.accessibilityLanguage)), ["it"], "riga e colonna, che le dice VoiceOver, in italiano")
        let cell = try XCTUnwrap(board.accessibilityDataTableCellElement(forRow: 1, column: 1))
        XCTAssertEqual([cell.accessibilityRowRange(), cell.accessibilityColumnRange()], [NSRange(location: 1, length: 1), NSRange(location: 1, length: 1)])
        XCTAssertEqual(board.accessibilityHeaderElements?(forColumn: 1)?.compactMap { ($0 as? TableCellView)?.cell.text }, ["Raccolto"])
        XCTAssertEqual(board.accessibilityHeaderElements?(forRow: 1)?.compactMap { ($0 as? TableCellView)?.cell.text }, ["Primavera"])
        XCTAssertNil(board.accessibilityHeaderElements?(forRow: 0))
        // Prima della tabella il tipo e l'affidabilità; dopo, la fonte.
        XCTAssertEqual(reader.textsForTesting.count, 4)
        XCTAssertTrue(reader.textsForTesting[2].contains("può sbagliare lo stesso"))
        XCTAssertEqual(reader.textsForTesting.last, "Fonte: il mugnaio")
        XCTAssertGreaterThan(board.bounds.height, 100)
        XCTAssertTrue(grid.cellsForTesting.allSatisfy { board.bounds.contains($0.frame) && $0.frame.height > 0 })
        XCTAssertEqual(reader.otherModeForTesting, "Riga per riga")
    }

    /// Col testo più grande che c'è ogni cella resta abbastanza grande per il suo testo, e nessuna copre l'altra.
    func test_reader_cells_fitTheLargestText() throws {
        let window = sceneWindow(width: 393, height: 852), host = UIViewController()
        window.rootViewController = host; window.makeKeyAndVisible()
        defer { window.isHidden = true }
        let grid = TableGridView(grid: harvestGrid(), language: "it", name: "Tabella")
        host.view.addSubview(grid)
        let before = grid.cellsForTesting.map(\.frame.height).max() ?? 0
        window.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        window.layoutIfNeeded()
        XCTAssertGreaterThan(grid.cellsForTesting.map(\.frame.height).max() ?? 0, before, "il carattere è cresciuto, e la tabella con lui")
        for c in grid.cellsForTesting {
            XCTAssertGreaterThanOrEqual(c.frame.height, c.size(within: c.frame.width, traits: grid.traitCollection).height, c.cell.text)
            XCTAssertEqual(c.size(within: c.frame.width, traits: grid.traitCollection).width <= c.frame.width + 1, true, c.cell.text)
        }
        for (i, a) in grid.cellsForTesting.enumerated() { for b in grid.cellsForTesting[(i + 1)...] { XCTAssertLessThan(a.frame.intersection(b.frame).width * a.frame.intersection(b.frame).height, 1) } }
    }

    /// Il testo lo disegna il piano, a mattonelle: ogni cella con del testo ha del segno dentro, quella vuota no; e coi colori scuri il segno cambia.
    func test_reader_cells_areDrawn() throws {
        let grid = TableGridView(grid: harvestGrid(), language: "it", name: "Tabella")
        func ink(_ style: UIUserInterfaceStyle) throws -> [Int] {
            let window = sceneWindow(width: 393, height: 852), host = UIViewController()
            window.rootViewController = host; window.overrideUserInterfaceStyle = style; window.makeKeyAndVisible()
            defer { window.isHidden = true }
            host.view.addSubview(grid)
            window.layoutIfNeeded()
            let board = grid.boardForTesting, w = Int(board.bounds.width), h = Int(board.bounds.height)
            var pixels = [UInt8](repeating: 0, count: w * h * 4)
            let context = try XCTUnwrap(CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
                                                  bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
            context.translateBy(x: 0, y: CGFloat(h)); context.scaleBy(x: 1, y: -1)   // dall'alto, come le viste
            board.layer.draw(in: context)
            return grid.cellsForTesting.map { c in
                let inner = c.frame.insetBy(dx: 4, dy: 4)
                return (Int(inner.minY)..<min(h, Int(inner.maxY))).reduce(0) { n, y in
                    n + (Int(inner.minX)..<min(w, Int(inner.maxX))).filter { pixels[(y * w + $0) * 4 + 3] > 40 }.count
                }
            }
        }
        for style in [UIUserInterfaceStyle.light, .dark] {
            let found = try ink(style)
            XCTAssertTrue(found.dropLast().allSatisfy { $0 > 20 }, "\(found)")
            XCTAssertEqual(found.last, 0, "la cella vuota non ha segni")
        }
    }

    func test_reader_warnsWhenTheCellsAreUncertain() throws {
        XCTAssertTrue(try openedReader(.grid(harvestGrid(doubts: [.twoValues]))).textsForTesting[2].hasPrefix("Attenzione"))
    }

    /// Senza celle si leggono le righe, e si dice perché.
    func test_reader_withoutCells_readsTheRows() throws {
        let reader = try openedReader(.noGrid)
        XCTAssertNil(reader.gridViewForTesting)
        let table = try XCTUnwrap(reader.view.subviews.compactMap { $0 as? UITableView }.first)
        XCTAssertEqual(table.numberOfRows(inSection: 1), 3)
        let note = reader.tableView(table, cellForRowAt: IndexPath(row: 1, section: 0))
        XCTAssertEqual(note.accessibilityLabel, VisualResourceReading.noCells)
        XCTAssertEqual(note.accessibilityLanguage, "it")
        XCTAssertNil(reader.navigationItem.leftBarButtonItem)
    }

    /// Nella Consultazione Rapida la risorsa ha la stessa azione.
    func test_quickConsult_offersToReadTheResource() {
        let leaf = QuickConsultNode(role: "HEADING_1", depth: 1, title: "Capitolo primo", headingId: "n0",
                                    firstPage: 0, lastPage: 0, children: [], contentIds: ["n1", "n2"])
        let segs = isolatedFlow()
        let placement = QuickVisualPlacement.build(segments: segs, tree: [leaf])
        XCTAssertEqual(placement.placedCount, 3)
        let tree = QuickConsultView(roots: [leaf], nodeText: ["n1": segs[1].text, "n2": segs[3].text], documentTitle: "Libro", visual: placement)
        tree.expandForTesting(headingId: "n0")
        let labels = tree.rowLabelsForTesting
        XCTAssertTrue(labels.contains("Tabella: Il raccolto per stagione"), "\(labels)")
        XCTAssertTrue(labels.contains("Grafico"), "\(labels)")
    }

    // MARK: - Azioni

    func test_actions_extractAlways_skipOnlyWithText() {
        let view = renderedView(flow())
        XCTAssertEqual(Array(actionNames(view, 2).prefix(2)), ["Estrai come immagine", "Salta la risorsa"])
        let figure = actionNames(view, 6)
        XCTAssertEqual(figure.first, "Estrai come immagine")
        XCTAssertFalse(figure.contains("Salta la risorsa"), "una figura senza testo è un elemento solo: lo swipe la supera")
        XCTAssertFalse(actionNames(view, 3).contains("Estrai come immagine"), "il testo della regione non porta l'estrazione")
    }

    /// Il valore annunciato: la pagina vera della regione e, se la pagina ha più risorse, quale (annunci altrimenti
    /// identici di fila si distinguono: rilievo della revisione indipendente).
    func test_visualValue_saysThePage_andWhichOneOnThePage() {
        let view = renderedView(flow())
        XCTAssertEqual(view.visualResourceValue(forIndex: 2), "pagina 1 del file originale, 1 di 2")
        XCTAssertEqual(view.visualResourceValue(forIndex: 6), "pagina 1 del file originale, 2 di 2")
        XCTAssertNil(view.visualResourceValue(forIndex: 1), "nessun valore sugli altri elementi")
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 2)?.accessibilityValue, "pagina 1 del file originale, 1 di 2")
        XCTAssertNil(view.makeConfiguredCellForTesting(at: 1)?.accessibilityValue)
    }

    func test_skip_landsOnFirstElementAfterTheContainedText() {
        let view = renderedView(flow())
        XCTAssertEqual(view.indexAfterVisualResource(at: 2), 5)
        // Due risorse di fila sulla stessa regione di testo: si contano solo gli elementi di testo.
        let stacked = [visual(.table, id: "vr_p0_0", contained: 2), visual(.figure, id: "vr_p0_1", contained: 0),
                       seg("a", "uno due tre"), seg("b", "quattro cinque"), seg("c", "dopo")]
        XCTAssertEqual(renderedView(stacked).indexAfterVisualResource(at: 0), 4)
        // L'annuncio di un'altra risorsa DENTRO il testo della prima (il flusso ha fuso il testo di due tabelle): il
        // salto si ferma sull'annuncio, che non va perso.
        let nested = [visual(.table, id: "vr_p0_0", contained: 3), seg("a", "uno due tre"), visual(.table, id: "vr_p0_1", contained: 2),
                      seg("b", "quattro cinque"), seg("c", "sei sette"), seg("d", "dopo")]
        let view2 = renderedView(nested)
        XCTAssertEqual(view2.indexAfterVisualResource(at: 0), 2)
        XCTAssertEqual(view2.indexAfterVisualResource(at: 2), 5)
    }

    // MARK: - Rotori

    func test_tableAndImageRotors_onlyWhenPresent_andNavigate() {
        let view = renderedView(flow())
        let types = view.systemRotorTypesForTesting
        XCTAssertTrue(types.contains(.table))
        XCTAssertTrue(types.contains(.image))
        XCTAssertTrue(types.contains(.heading))
        XCTAssertEqual(view.nextVisualIndex(from: -1, kind: .table, forward: true), 2)
        XCTAssertEqual(view.nextVisualIndex(from: 2, kind: .figure, forward: true), 6)
        XCTAssertNil(view.nextVisualIndex(from: 6, kind: .figure, forward: true))
        XCTAssertEqual(view.nextVisualIndex(from: 7, kind: .table, forward: false), 2)
        let plain = renderedView(flow().filter { $0.visualResource == nil }).systemRotorTypesForTesting
        XCTAssertFalse(plain.contains(.table)); XCTAssertFalse(plain.contains(.image))
    }

    // MARK: - Segnalibri e sottolineature

    func test_bookmarkActions_workOnTheElement() {
        // Un documento con identità (senza, i segnalibri non si agganciano per costruzione) e senza segnalibri salvati.
        let docId = "vr-test-\(UUID().uuidString)"
        let vc = ContinuousReadingViewController(content: content(flow()), documentId: docId, signalPlayer: SilentSignalsForVisual())
        let window = sceneWindow(width: 393, height: 852)
        window.rootViewController = vc; window.makeKeyAndVisible(); vc.loadViewIfNeeded(); vc.view.layoutIfNeeded()
        let names = (vc.textContainerForTesting.makeConfiguredCellForTesting(at: 2)?.accessibilityCustomActions ?? []).map { $0.name }
        XCTAssertTrue(names.contains("Estrai come immagine"))
        XCTAssertTrue(names.contains("Aggiungi segnalibro"), "il segnalibro si posa anche sulla risorsa visiva")
        window.isHidden = true
    }

    // MARK: - Consultazione Rapida

    func test_quickConsult_showsTheResource_beforeTheContentThatCarriesItsText() {
        let leaf = QuickConsultNode(role: "HEADING_1", depth: 1, title: "Capitolo primo", headingId: "n0",
                                    firstPage: 0, lastPage: 0, children: [], contentIds: ["n1", "n2", "n3", "n4", "n5"])
        let vc = ContinuousReadingViewController(content: content(flow()), documentId: "", quickConsultTree: [leaf],
                                                 signalPlayer: SilentSignalsForVisual())
        let items = vc.quickVisualItemsForTesting
        XCTAssertEqual(items.before["n2"]?.map { $0.label }, ["Tabella: Il raccolto per stagione"])
        XCTAssertEqual(items.before["n5"]?.map { $0.label }, ["Figura"])
        XCTAssertEqual(items.placedCount, 2)
        let window = sceneWindow(width: 393, height: 852)
        window.rootViewController = vc; window.makeKeyAndVisible(); vc.loadViewIfNeeded(); vc.view.layoutIfNeeded()
        vc.switchLayoutForTesting(to: .quick)
        let tree = try? XCTUnwrap(vc.quickConsultViewForTesting)
        tree?.expandForTesting(headingId: "n0")
        let labels = tree?.rowLabelsForTesting ?? []
        let table = labels.firstIndex(of: "Risorsa visiva. Tabella: Il raccolto per stagione")
        let text = labels.firstIndex(of: "Stagione Raccolto Primavera Grano")
        XCTAssertNotNil(table); XCTAssertNotNil(text)
        if let table, let text { XCTAssertEqual(table + 1, text, "la risorsa sta subito prima del contenuto col suo testo") }
        XCTAssertTrue(labels.contains("Risorsa visiva. Figura"))
        window.isHidden = true
    }

    /// Una risorsa seguita da un'intestazione (le tabelle in fondo a un allegato, prima della legge che segue) compare
    /// nella sua unità, in coda ai contenuti; in un'unità che ha solo risorse, l'unità diventa apribile e le mostra; in
    /// un'unità con sotto-unità, le sue risorse vengono prima dei figli (rilievo della revisione indipendente).
    func test_quickConsult_resourceFollowedByHeading_staysInItsUnit() {
        let segs = [seg("h1", "Allegato primo", role: "HEADING_2"),
                    seg("c1", "Il testo dell'allegato."),
                    visual(.table, id: "vr_p0_0", contained: 0),
                    seg("h2", "Allegato secondo", role: "HEADING_2"),
                    visual(.table, id: "vr_p0_1", contained: 0, bbox: [60, 400, 360, 500]),
                    seg("h3", "Parte terza", role: "HEADING_1"),
                    visual(.figure, id: "vr_p0_2", contained: 0, bbox: [60, 100, 360, 180]),
                    seg("h4", "Capo primo", role: "HEADING_2"),
                    seg("c4", "Il testo del capo.")]
        let leaf1 = QuickConsultNode(role: "HEADING_2", depth: 1, title: "Allegato primo", headingId: "h1",
                                     firstPage: 0, lastPage: 0, children: [], contentIds: ["c1"])
        let leaf2 = QuickConsultNode(role: "HEADING_2", depth: 1, title: "Allegato secondo", headingId: "h2",
                                     firstPage: 0, lastPage: 0, children: [], contentIds: [])
        let leaf4 = QuickConsultNode(role: "HEADING_2", depth: 2, title: "Capo primo", headingId: "h4",
                                     firstPage: 0, lastPage: 0, children: [], contentIds: ["c4"])
        let parte = QuickConsultNode(role: "HEADING_1", depth: 1, title: "Parte terza", headingId: "h3",
                                     firstPage: 0, lastPage: 0, children: [leaf4], contentIds: [])
        let placement = QuickVisualPlacement.build(segments: segs, tree: [leaf1, leaf2, parte])
        XCTAssertEqual(placement.placedCount, 3, "nessuna risorsa persa")
        XCTAssertEqual(placement.inUnit["h1"]?.count, 1)
        XCTAssertEqual(placement.inUnit["h2"]?.count, 1)
        XCTAssertEqual(placement.inUnit["h3"]?.count, 1)
        let tree = QuickConsultView(roots: [leaf1, leaf2, parte], nodeText: ["c1": "Il testo dell'allegato.", "c4": "Il testo del capo."],
                                    documentTitle: "Libro", visual: placement)
        tree.expandForTesting(headingId: "h1")
        tree.expandForTesting(headingId: "h2")
        tree.expandForTesting(headingId: "h3")
        let labels = tree.rowLabelsForTesting
        let a1 = labels.firstIndex(of: "Il testo dell'allegato.")
        XCTAssertNotNil(a1)
        if let a1 { XCTAssertEqual(labels[a1 + 1], "Risorsa visiva. Tabella", "in coda ai contenuti della sua unità") }
        XCTAssertEqual(labels.filter { $0 == "Risorsa visiva. Tabella" }.count, 2, "anche l'unità con sole risorse si apre e la mostra")
        // L'etichetta della «Parte» riassume anche i suoi figli: la riga del figlio è l'ultima che ne porta il titolo.
        let fig = labels.firstIndex(of: "Risorsa visiva. Figura"), capo = labels.lastIndex { $0.contains("Capo primo") }
        XCTAssertNotNil(fig); XCTAssertNotNil(capo)
        if let fig, let capo { XCTAssertLessThan(fig, capo, "prima delle sotto-unità") }
    }

    // MARK: - Estrai come immagine

    func test_crop_isOnlyTheRegion_at300dpi() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("vr_prova_\(UUID().uuidString).pdf")
        try syntheticPDF().write(to: url)
        defer { try? FileManager.default.removeItem(at: url); VisualResourceExport.cleanUp() }
        let payload = VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 2)
        guard case .success(let png) = VisualResourceExport.makePNG(sourcePDF: url, payload: payload) else {
            return XCTFail("ritaglio non riuscito")
        }
        XCTAssertEqual(png.lastPathComponent, "Tabella pagina 1.png")
        let image = try XCTUnwrap(UIImage(contentsOfFile: png.path))
        // 300 × 120 pt più 4 pt di margine per lato, a 300 punti per pollice → 1283 × 533 pixel: la regione, non la
        // pagina (420 × 595 pt).
        XCTAssertEqual(image.size.width * image.scale, 1283, accuracy: 2)
        XCTAssertEqual(image.size.height * image.scale, 533, accuracy: 2)
        // Una regione che copre quasi tutta la pagina non si ritaglia mai.
        let whole = VisualResourcePayload(kind: .figure, pageIndex: 0, bbox: [0, 0, 420, 595], containedElements: 0)
        XCTAssertEqual(VisualResourceExport.makePNG(sourcePDF: url, payload: whole).failure, .notCroppable)
        // Il file originale assente si dice in prosa.
        XCTAssertEqual(VisualResourceExport.makePNG(sourcePDF: URL(fileURLWithPath: "/nonesiste.pdf"), payload: payload).failure, .missingSource)
        XCTAssertFalse(VisualResourceExport.Failure.notCroppable.prose.isEmpty)
    }

    /// Due estrazioni ravvicinate non si tolgono il file a vicenda; alla chiusura di una condivisione si toglie solo il suo
    /// ritaglio (rilievo della revisione indipendente).
    func test_twoCrops_doNotRemoveEachOther() throws {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("vr_due_\(UUID().uuidString).pdf")
        try syntheticPDF().write(to: url)
        defer { try? FileManager.default.removeItem(at: url); VisualResourceExport.cleanUp() }
        let payload = VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 2)
        guard case .success(let first) = VisualResourceExport.makePNG(sourcePDF: url, payload: payload),
              case .success(let second) = VisualResourceExport.makePNG(sourcePDF: url, payload: payload) else {
            return XCTFail("ritagli non riusciti")
        }
        XCTAssertNotEqual(first, second)
        XCTAssertTrue(FileManager.default.fileExists(atPath: first.path), "il primo ritaglio resta mentre si prepara il secondo")
        VisualResourceExport.cleanUp(first)
        XCTAssertFalse(FileManager.default.fileExists(atPath: first.path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: second.path), "chiudere una condivisione non toglie l'altro ritaglio")
    }

    /// Le pagine ruotate non vanno al modello e non si ritagliano (righe, regioni e ritaglio sono nello spazio non
    /// ruotato della pagina; nei volumi della rete le pagine ruotate sono 0): rilievo della revisione indipendente.
    func test_rotatedPage_isExcludedFromTheModel_andNotCropped() throws {
        let doc = try XCTUnwrap(PDFDocument(data: syntheticTwoPagePDF()))
        doc.page(at: 1)?.rotation = 90
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("vr_ruotata_\(UUID().uuidString).pdf")
        XCTAssertTrue(doc.write(to: url))
        defer { try? FileManager.default.removeItem(at: url); VisualResourceExport.cleanUp() }
        let cg = try XCTUnwrap(CGPDFDocument(url as CFURL))
        XCTAssertEqual(cg.page(at: 2)?.rotationAngle, 90)
        XCTAssertEqual(VisualRegionDetector.excludingRotated([0, 1]) { cg.page(at: $0 + 1)?.rotationAngle ?? 0 }, [0])
        XCTAssertEqual(VisualRegionDetector.excludingRotated([0, 1]) { $0 == 1 ? -270 : 360 }, [0])
        let payload = VisualResourcePayload(kind: .table, pageIndex: 1, bbox: [60, 200, 360, 320], containedElements: 1)
        XCTAssertEqual(VisualResourceExport.makePNG(sourcePDF: url, payload: payload).failure, .rotatedPage)
        XCTAssertFalse(VisualResourceExport.Failure.rotatedPage.prose.isEmpty)
        let upright = VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 1)
        XCTAssertNil(VisualResourceExport.makePNG(sourcePDF: url, payload: upright).failure, "la pagina diritta si ritaglia")
    }

    /// Lo spazio dei riquadri dalla lettura in uso (giro «modulo e sommario», 2026-11-21, rilievo della revisione): le letture
    /// preparate prima della cura 67, e quelle arrivate da un Mac con un livello delle cure di prima, si ritagliano nello spazio
    /// della resa di prima (come faceva la build che le ha preparate); quelle dalla 67, e quelle preparate da questa stessa build,
    /// sulla pagina come si mostra.
    func test_export_regionSpace_followsTheReadingCureLevel() {
        func earlier(_ processed: String?, _ current: String?) -> Bool {
            VisualResourceExport.savedByTheEarlierRender(processedAppBuild: processed, currentAppBuild: current)
        }
        XCTAssertTrue(earlier("66", "67"), "elaborato con la 66: spazio della resa di prima")
        XCTAssertTrue(earlier("53", "67"))
        XCTAssertTrue(earlier(nil, "67"), "senza etichetta: una lettura vecchia")
        XCTAssertFalse(earlier("67", "67"), "elaborato con la 67: pagina come si mostra")
        XCTAssertFalse(earlier("68", "67"))
        XCTAssertEqual(ProcessingChain.displayedPageRegionsCure, 67)
        // Una build di sviluppo ha un numero fittizio: la lettura che ha preparato lei è nello spazio nuovo, una di prima no.
        XCTAssertFalse(earlier("7", "7"))
        XCTAssertTrue(earlier("7", "67"))
    }

    private func syntheticTwoPagePDF() -> Data {
        UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 420, height: 595)).pdfData { ctx in
            for k in 0..<2 {
                ctx.beginPage()
                ("Pagina di prova \(k + 1)" as NSString).draw(at: CGPoint(x: 60, y: 70), withAttributes: [.font: UIFont.systemFont(ofSize: 12)])
                let cg = ctx.cgContext
                cg.setStrokeColor(UIColor.black.cgColor); cg.setLineWidth(1)
                cg.stroke(CGRect(x: 60, y: 200, width: 300, height: 120))
            }
        }
    }

    func test_extractAction_handsTheCropToTheShareSheet_fromTheArchive() throws {
        let docId = "vr-test-\(UUID().uuidString)"
        let archived = LibraryService.shared.archivedPDFURL(forDocumentId: docId)
        try FileManager.default.createDirectory(at: archived.deletingLastPathComponent(), withIntermediateDirectories: true)
        try syntheticPDF().write(to: archived)
        defer { try? FileManager.default.removeItem(at: archived); VisualResourceExport.cleanUp() }
        let vc = ContinuousReadingViewController(content: content(flow()), documentId: docId, signalPlayer: SilentSignalsForVisual())
        let window = sceneWindow(width: 393, height: 852)
        window.rootViewController = vc; window.makeKeyAndVisible(); vc.loadViewIfNeeded(); vc.view.layoutIfNeeded()
        let shared = expectation(description: "foglio di condivisione")
        var file: URL?
        vc.shareSheetInterceptorForTesting = { _, url in file = url; shared.fulfill() }
        let action = try XCTUnwrap(vc.textContainerForTesting.makeConfiguredCellForTesting(at: 2)?.accessibilityCustomActions?
            .first { $0.name == "Estrai come immagine" })
        _ = action.actionHandler?(action)
        wait(for: [shared], timeout: 10)
        XCTAssertEqual(file?.pathExtension, "png")
        XCTAssertNotNil(file.flatMap { UIImage(contentsOfFile: $0.path) })
        window.isHidden = true
    }

    // MARK: - Offerta della lettura migliore

    func test_offer_listsTheVisualResourcesCure_onDevicesThatCanRecognise() {
        // L'ultima cura è quella della catena (58 dal 2026-10-18: la ricucitura vicino alle glosse a margine); la cura delle
        // risorse visive (53) resta nell'elenco ed è l'ultima che l'iPad offre a una lettura arrivata dal Mac: la 55 il Mac la
        // fa da sempre, la 56, la 57 e la 58 il Mac le porta con una lettura nuova (rielaborare sull'iPad toglierebbe
        // l'innesto del Mac; decisione 1 del maintainer, 2026-10-17).
        XCTAssertEqual(ReprocessOffer.policy.latestCureBuild, ProcessingChain.cureLevel)
        XCTAssertEqual(ReprocessOffer.policy.latestCureBuildForMacReadings, 53)
        XCTAssertTrue(ProcessingChain.curesFromTheMacOnly.isSuperset(of: [56, 57, 58]), "decisione 1: le cure delle note dal Mac")
        XCTAssertTrue(ReprocessOffer.isNotOfferedToMacReadings(55) && ReprocessOffer.isNotOfferedToMacReadings(56)
                      && ReprocessOffer.isNotOfferedToMacReadings(57) && ReprocessOffer.isNotOfferedToMacReadings(58))
        XCTAssertTrue(ReprocessOffer.cures.contains { $0.build == ProcessingChain.cureLevel },
                      "la cura dell'ultima build ha il suo testo in «Cosa cambia»")
        XCTAssertFalse(ReprocessOffer.isNotOfferedToMacReadings(53))
        XCTAssertTrue(ReprocessOffer.cures.contains { $0.build == 53 && $0.text.contains("risorse visive") })
    }

    /// Cure mirate (LAYER2 § 0-ter, giro del 2026-11-06): l'offerta arriva solo al libro la cui impronta è nel registro, con la
    /// frase della cura dedicata e nessun titolo né nome di file; un altro libro elaborato dalla stessa build non riceve nulla,
    /// e il livello di cure generale della catena non cambia.
    func test_offer_targetedCure_onlyForRegisteredFingerprints() {
        guard let entry = TargetedCures.registry.first, let sha = entry.fingerprints.first else {
            return XCTFail("registro delle cure mirate vuoto")
        }
        func pdf(_ sha: String?, build: String) -> ArchivedDocument {
            ArchivedDocument(id: "p", title: "t", sourceFileName: "t.pdf", importedAt: Date(), sourcePageCount: 10,
                             processedSystemVersion: SystemGeneration.current, processedAppBuild: build, sourceSha256: sha)
        }
        XCTAssertGreaterThan(ProcessingChain.cureLevel, entry.cureBuild,
                             "le cure mirate non alzano il livello di cure generale (64: le cure per capacità)")
        // Le build relative alla build della cura della voce (62 nel giro che l'ha introdotta, 63 dopo le rifiniture).
        let b = entry.cureBuild
        let cured = pdf(sha, build: String(b - 1))
        XCTAssertEqual(ReprocessOffer.policy.reason(for: cured, currentSystemVersion: SystemGeneration.current,
                                                    currentAppBuild: String(b)), .cure)
        let text = ReprocessOffer.whatChanges(cured, reason: .cure)
        XCTAssertTrue(text.contains("cura dedicata") && text.contains(entry.whatChanges), text)
        XCTAssertFalse(text.lowercased().contains(".pdf"), text)
        // La cura per capacità della build 64 lascia identici i documenti delle cure mirate: non si promette loro.
        XCTAssertFalse(text.contains(ReprocessOffer.cures.first { $0.build == 64 }?.text ?? "—"), text)
        let other = pdf(String(repeating: "b", count: 64), build: String(ProcessingChain.cureLevel))
        XCTAssertNil(ReprocessOffer.policy.reason(for: other, currentSystemVersion: SystemGeneration.current,
                                                  currentAppBuild: String(ProcessingChain.cureLevel + 1)))
        XCTAssertFalse(ReprocessOffer.whatChanges(other, reason: .cure).contains("cura dedicata"))
        // Già rielaborato con la build della cura: niente più offerta.
        XCTAssertNil(ReprocessOffer.policy.reason(for: pdf(sha, build: String(b)), currentSystemVersion: SystemGeneration.current,
                                                  currentAppBuild: String(b + 1)))
    }

    /// Cure misurate della build 64 (giro «rifiniture e cure per capacità», 2026-11-07), della build 66 (giro «prova 4,
    /// segnalibri e sigle», 2026-11-11), della build 67 (giro «modulo e sommario», 2026-11-21: la resa della pagina come si
    /// mostra nel modulo dell'impaginazione) e della build 70 (giro «build 7 del Mac e 70 dell'iPad», 2026-12-09: il testo chiaro
    /// su sfondo scuro): l'offerta va a tutti e soli i libri la cui lettura cambia, per quanto si sa senza
    /// rielaborarli. Un libro misurato al banco che le cure lasciano identico non la riceve; un libro che solo una delle due
    /// cambia la riceve con la frase di quella sola; un libro sconosciuto sì, con le frasi; le letture del Mac la ricevono dal Mac.
    func test_offer_capabilityCure_reachesAllAndOnlyTheBooksItChanges() {
        XCTAssertEqual(ProcessingChain.cureLevel, 83)
        XCTAssertTrue(ProcessingChain.curesFromTheMacOnly.isSuperset(of: Set([64, 66, 67, 70]).union(78...83)))
        for cure in 78...83 { XCTAssertTrue(ReprocessOffer.isNotOfferedToMacReadings(cure), "la cura \(cure) arriva alle letture del Mac dal Mac") }
        guard let major = ReprocessingPolicy.major(of: SystemGeneration.current),
              let by64 = ProcessingChain.booksUnchangedByCure[64]?[major],
              let by66 = ProcessingChain.booksUnchangedByCure[66]?[major],
              let by67 = ProcessingChain.booksUnchangedByCure[67]?[major],
              let by70 = ProcessingChain.booksUnchangedByCure[70]?[major],
              let by78 = ProcessingChain.booksUnchangedByCure[78]?[major],
              let by79 = ProcessingChain.booksUnchangedByCure[79]?[major],
              let by80 = ProcessingChain.booksUnchangedByCure[80]?[major],
              let by81 = ProcessingChain.booksUnchangedByCure[81]?[major],
              let by82 = ProcessingChain.booksUnchangedByCure[82]?[major],
              let by83 = ProcessingChain.booksUnchangedByCure[83]?[major],
              let unchanged = [by66, by67, by70, by78, by79, by80, by81, by82, by83].reduce(by64, { $0.intersection($1) }).sorted().first,
              let only64 = by64.subtracting(by66).sorted().first,
              let changedBy67 = by66.union(by64).subtracting(by67).sorted().first else {
            return XCTFail("nessuna misura per questa generazione delle cure 64, 66, 67, 70 e da 78 a 83")
        }
        func pdf(_ sha: String?, build: String, origin: String? = nil) -> ArchivedDocument {
            ArchivedDocument(id: "c", title: "t", sourceFileName: "t.pdf", importedAt: Date(), sourcePageCount: 10,
                             processedSystemVersion: SystemGeneration.current, processedAppBuild: build, sourceSha256: sha,
                             readingOrigin: origin)
        }
        func reason(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "66")
        }
        XCTAssertNil(reason(pdf(unchanged, build: "63")), "misurato identico per la 64 e la 66: nessuna offerta")
        XCTAssertNil(reason(pdf(unchanged, build: "58")))
        XCTAssertNil(reason(pdf(unchanged, build: "64")))
        let unknown = pdf(String(repeating: "f", count: 64), build: "63")
        XCTAssertEqual(reason(unknown), .cure, "sconosciuto: l'offerta c'è")
        let cure64 = ReprocessOffer.cures.first { $0.build == 64 }?.text ?? ""
        let cure66 = ReprocessOffer.cures.first { $0.build == 66 }?.text ?? ""
        XCTAssertFalse(cure64.isEmpty || cure66.isEmpty)
        let unknownText = ReprocessOffer.whatChanges(unknown, reason: .cure)
        XCTAssertTrue(unknownText.contains(cure64) && unknownText.contains(cure66), unknownText)
        // Identico per la 64 ma cambiato dalla 66: l'offerta c'è, con la sola frase della 66.
        let changedBy66 = pdf(only64, build: "63")
        XCTAssertEqual(reason(changedBy66), .cure)
        let text66 = ReprocessOffer.whatChanges(changedBy66, reason: .cure)
        XCTAssertTrue(text66.contains(cure66) && !text66.contains(cure64), text66)
        XCTAssertEqual(reason(pdf(only64, build: "64")), .cure)
        // Gli manca una cura più vecchia: l'offerta c'è, e la frase non promette la 64 e la 66 che non lo cambiano.
        let older = pdf(unchanged, build: "57")
        XCTAssertEqual(reason(older), .cure)
        let olderText = ReprocessOffer.whatChanges(older, reason: .cure)
        XCTAssertFalse(olderText.contains(cure64) || olderText.contains(cure66)
                       || olderText.contains(ReprocessOffer.cures.first { $0.build == 67 }?.text ?? "—"), olderText)
        // Lettura arrivata dal Mac: le cure 64, 66 e 67 arrivano dal Mac con una lettura nuova.
        XCTAssertNil(reason(pdf(String(repeating: "f", count: 64), build: "58", origin: ReadingOrigin.mac)))
        XCTAssertNil(reason(pdf(String(repeating: "f", count: 64), build: "66", origin: ReadingOrigin.mac)))
        // Cura 67 (giro «modulo e sommario», 2026-11-21): elaborato con la 66, il libro misurato identico non riceve nulla; quello
        // che la 67 cambia e lo sconosciuto la ricevono, con la sola frase della 67 (la 64 e la 66 le hanno già).
        func reason67(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "67")
        }
        let cure67 = ReprocessOffer.cures.first { $0.build == 67 }?.text ?? ""
        XCTAssertFalse(cure67.isEmpty)
        XCTAssertNil(reason67(pdf(unchanged, build: "66")), "misurato identico per la 67: nessuna offerta")
        XCTAssertNil(reason67(pdf(unchanged, build: "67")))
        let by67Changed = pdf(changedBy67, build: "66")
        XCTAssertEqual(reason67(by67Changed), .cure, "cambiato dalla 67: l'offerta c'è")
        let text67 = ReprocessOffer.whatChanges(by67Changed, reason: .cure)
        XCTAssertTrue(text67.contains(cure67) && !text67.contains(cure66) && !text67.contains(cure64), text67)
        let unknown66 = pdf(String(repeating: "e", count: 64), build: "66")
        XCTAssertEqual(reason67(unknown66), .cure, "sconosciuto: l'offerta c'è")
        let unknown66Text = ReprocessOffer.whatChanges(unknown66, reason: .cure)
        XCTAssertTrue(unknown66Text.contains(cure67) && !unknown66Text.contains(cure66) && !unknown66Text.contains(cure64), unknown66Text)
        XCTAssertNil(reason67(pdf(changedBy67, build: "67")), "già elaborato con la 67: niente")
        // Cura 70 (giro «build 7 del Mac e 70 dell'iPad», 2026-12-09: il testo chiaro su sfondo scuro). Elaborato con la 69, il libro
        // misurato identico non riceve nulla, anche se la 67 lo cambiava; lo sconosciuto la riceve, con la sola frase della 70; già
        // elaborato con la 70, niente; una lettura arrivata dal Mac la riceve dal Mac, non dall'iPad.
        func reason70(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "70")
        }
        let cure70 = ReprocessOffer.cures.first { $0.build == 70 }?.text ?? ""
        XCTAssertFalse(cure70.isEmpty)
        XCTAssertFalse(olderText.contains(cure70), "misurato identico per la 70: la frase non la promette")
        XCTAssertNil(reason70(pdf(unchanged, build: "69")), "misurato identico per la 70: nessuna offerta")
        XCTAssertTrue(by70.isSuperset(of: by67) && by70.contains(changedBy67), "la 70 non cambia nessun libro misurato")
        // Cambiato dalla 67 ma identico per la 70: la 70 non gli si promette; l'offerta c'è solo se lo cambia una cura più nuova.
        XCTAssertEqual(reason70(pdf(changedBy67, build: "69")), [by78, by79, by80, by81, by82, by83].allSatisfy { $0.contains(changedBy67) } ? nil : .cure)
        XCTAssertFalse(ReprocessOffer.whatChanges(pdf(changedBy67, build: "69"), reason: .cure).contains(cure70))
        let unknown69 = pdf(String(repeating: "d", count: 64), build: "69")
        XCTAssertEqual(reason70(unknown69), .cure, "sconosciuto: l'offerta c'è")
        let unknown69Text = ReprocessOffer.whatChanges(unknown69, reason: .cure)
        XCTAssertTrue(unknown69Text.contains(cure70) && !unknown69Text.contains(cure67) && !unknown69Text.contains(cure66), unknown69Text)
        XCTAssertNil(reason70(pdf(String(repeating: "d", count: 64), build: "70")), "già elaborato con la 70: niente")
        XCTAssertNil(reason70(pdf(String(repeating: "d", count: 64), build: "67", origin: ReadingOrigin.mac)),
                     "lettura arrivata dal Mac: la 70 arriva dal Mac")
        // Cura 78 (2026-12-23, le note che non si leggevano mai): elaborati con la 77, la ricevono i due volumi del banco che cambiano e lo
        // sconosciuto, con la sua sola frase; il libro misurato identico no.
        func reason78(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "78")
        }
        let cure78 = ReprocessOffer.cures.first { $0.build == 78 }?.text ?? ""
        XCTAssertFalse(cure78.isEmpty)
        XCTAssertNil(reason78(pdf(unchanged, build: "77")), "misurato identico per la 78: nessuna offerta")
        XCTAssertFalse(olderText.contains(cure78))
        let changedBy78 = by70.subtracting(by78).sorted()
        XCTAssertEqual(changedBy78.count, 2)
        for sha in changedBy78 + [String(repeating: "c", count: 64)] {
            let d = pdf(sha, build: "77"), text = ReprocessOffer.whatChanges(d, reason: .cure)
            XCTAssertEqual(reason78(d), .cure)
            XCTAssertTrue(text.contains(cure78) && !text.contains(cure70), text)
            XCTAssertNil(reason78(pdf(sha, build: "78")), "già elaborato con la 78: niente")
            XCTAssertNil(reason78(pdf(sha, build: "77", origin: ReadingOrigin.mac)), "lettura arrivata dal Mac: la 78 arriva dal Mac")
        }
        // Cura 79 (2026-12-23, le note nel posto sbagliato): la stessa regola, con cinque volumi del banco.
        func reason79(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "79")
        }
        let cure79 = ReprocessOffer.cures.first { $0.build == 79 }?.text ?? ""
        XCTAssertFalse(cure79.isEmpty)
        XCTAssertNil(reason79(pdf(unchanged, build: "78")), "misurato identico per la 79: nessuna offerta")
        XCTAssertFalse(olderText.contains(cure79))
        let changedBy79 = by70.subtracting(by79).sorted()
        XCTAssertEqual(changedBy79.count, 5)
        for sha in changedBy79 + [String(repeating: "b", count: 64)] {
            let d = pdf(sha, build: "78"), text = ReprocessOffer.whatChanges(d, reason: .cure)
            XCTAssertEqual(reason79(d), .cure)
            XCTAssertTrue(text.contains(cure79) && !text.contains(cure78), text)
            XCTAssertNil(reason79(pdf(sha, build: "79")), "già elaborato con la 79: niente")
            XCTAssertNil(reason79(pdf(sha, build: "78", origin: ReadingOrigin.mac)), "lettura arrivata dal Mac: la 79 arriva dal Mac")
        }
        // Cura 80 (2026-12-28, risorse visive col testo dentro, note e titoli alla taglia del testo): la stessa regola, con tredici volumi del
        // banco e un documento della rete delle cure mirate.
        func reason80(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "80")
        }
        let cure80 = ReprocessOffer.cures.first { $0.build == 80 }?.text ?? ""
        XCTAssertFalse(cure80.isEmpty)
        XCTAssertNil(reason80(pdf(unchanged, build: "79")), "misurato identico per la 80: nessuna offerta")
        XCTAssertFalse(olderText.contains(cure80))
        let changedBy80 = by70.subtracting(by80).sorted()
        XCTAssertEqual(changedBy80.count, 14)
        for sha in changedBy80 + [String(repeating: "a", count: 64)] {
            let d = pdf(sha, build: "79"), text = ReprocessOffer.whatChanges(d, reason: .cure)
            XCTAssertEqual(reason80(d), .cure)
            XCTAssertTrue(text.contains(cure80) && !text.contains(cure79), text)
            XCTAssertNil(reason80(pdf(sha, build: "80")), "già elaborato con la 80: niente")
            XCTAssertNil(reason80(pdf(sha, build: "79", origin: ReadingOrigin.mac)), "lettura arrivata dal Mac: la 80 arriva dal Mac")
        }
        // Cura 81 (2026-12-28, bibliografie voce per voce, scritte chiare, seconda colonna, barrato): la stessa regola, con otto volumi del banco.
        func reason81(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "81")
        }
        let cure81 = ReprocessOffer.cures.first { $0.build == 81 }?.text ?? ""
        XCTAssertFalse(cure81.isEmpty)
        XCTAssertNil(reason81(pdf(unchanged, build: "80")), "misurato identico per la 81: nessuna offerta")
        XCTAssertFalse(olderText.contains(cure81))
        let changedBy81 = by70.subtracting(by81).sorted()
        XCTAssertEqual(changedBy81.count, 8)
        for sha in changedBy81 + [String(repeating: "a", count: 64)] {
            let d = pdf(sha, build: "80"), text = ReprocessOffer.whatChanges(d, reason: .cure)
            XCTAssertEqual(reason81(d), .cure)
            XCTAssertTrue(text.contains(cure81) && !text.contains(cure80), text)
            XCTAssertNil(reason81(pdf(sha, build: "81")), "già elaborato con la 81: niente")
            XCTAssertNil(reason81(pdf(sha, build: "80", origin: ReadingOrigin.mac)), "lettura arrivata dal Mac: la 81 arriva dal Mac")
        }
        // Cura 82 (2026-12-28, pagine e righe che si perdevano, testo aggiunto, note e titoli spezzati): la stessa regola, con ventidue volumi del banco.
        func reason82(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "82")
        }
        let cure82 = ReprocessOffer.cures.first { $0.build == 82 }?.text ?? ""
        XCTAssertFalse(cure82.isEmpty)
        XCTAssertNil(reason82(pdf(unchanged, build: "81")), "misurato identico per la 82: nessuna offerta")
        XCTAssertFalse(olderText.contains(cure82))
        let changedBy82 = by70.subtracting(by82).sorted()
        XCTAssertEqual(changedBy82.count, 22)
        for sha in changedBy82 + [String(repeating: "a", count: 64)] {
            let d = pdf(sha, build: "81"), text = ReprocessOffer.whatChanges(d, reason: .cure)
            XCTAssertEqual(reason82(d), .cure)
            XCTAssertTrue(text.contains(cure82) && !text.contains(cure81), text)
            XCTAssertNil(reason82(pdf(sha, build: "82")), "già elaborato con la 82: niente")
            XCTAssertNil(reason82(pdf(sha, build: "81", origin: ReadingOrigin.mac)), "lettura arrivata dal Mac: la 82 arriva dal Mac")
        }
        // Cura 83 (1 gennaio 2027, i segni dei caratteri di simboli): la stessa regola, con cinque volumi del banco.
        func reason83(_ d: ArchivedDocument) -> ReprocessingReason? {
            ReprocessOffer.policy.reason(for: d, currentSystemVersion: SystemGeneration.current, currentAppBuild: "83")
        }
        let cure83 = ReprocessOffer.cures.first { $0.build == 83 }?.text ?? ""
        XCTAssertFalse(cure83.isEmpty)
        XCTAssertNil(reason83(pdf(unchanged, build: "82")), "misurato identico per la 83: nessuna offerta")
        XCTAssertFalse(olderText.contains(cure83))
        let changedBy83 = by70.subtracting(by83).sorted()
        XCTAssertEqual(changedBy83.count, 5)
        for sha in changedBy83 + [String(repeating: "a", count: 64)] {
            let d = pdf(sha, build: "82"), text = ReprocessOffer.whatChanges(d, reason: .cure)
            XCTAssertEqual(reason83(d), .cure)
            XCTAssertTrue(text.contains(cure83) && !text.contains(cure82), text)
            XCTAssertNil(reason83(pdf(sha, build: "83")), "già elaborato con la 83: niente")
            XCTAssertNil(reason83(pdf(sha, build: "82", origin: ReadingOrigin.mac)), "lettura arrivata dal Mac: la 83 arriva dal Mac")
        }
    }

    /// Decisione 1 del maintainer (giro «pulizia e rifinitura finale del capitolo note», 2026-10-17): un testo normativo già
    /// importato riceve le cure della SUA catena (i pezzi nuovi delle note), con un testo che parla di lui; mai quelle dei
    /// soli PDF, e nessun discorso sul lettore di sistema.
    func test_offer_reachesNormativeTexts_withTheirOwnCures() {
        XCTAssertEqual(ReprocessOffer.latestCureForAknActs, ProcessingChain.curesForAknActs.filter { $0 <= ProcessingChain.cureLevel }.max())
        XCTAssertNotNil(ReprocessOffer.latestCureForAknActs)
        func akn(_ build: String) -> ArchivedDocument {
            ArchivedDocument(id: "a", title: "t", sourceFileName: "t.xml", importedAt: Date(), sourcePageCount: 0,
                             sourceKind: "akn", processedSystemVersion: SystemGeneration.current, processedAppBuild: build)
        }
        let old = akn("55")
        XCTAssertEqual(ReprocessOffer.policy.reason(for: old, currentSystemVersion: SystemGeneration.current, currentAppBuild: "999"), .cure)
        let text = ReprocessOffer.whatChanges(old, reason: .cure)
        XCTAssertTrue(text.contains("testo normativo") && text.contains("pezzi"), text)
        XCTAssertFalse(text.contains("pagina") || text.contains("lettore di sistema"), text)
        // importato con la 56 (i pezzi nuovi già fatti): riceve le cure 57 e 66 della sua catena, dette per lui
        let mid = akn("56")
        XCTAssertEqual(ReprocessOffer.latestCureForAknActs, 66)
        XCTAssertEqual(Set(ReprocessOffer.aknCures.map { $0.build }), ProcessingChain.curesForAknActs)
        XCTAssertEqual(ReprocessOffer.policy.reason(for: mid, currentSystemVersion: SystemGeneration.current, currentAppBuild: "999"), .cure)
        let midText = ReprocessOffer.whatChanges(mid, reason: .cure)
        XCTAssertTrue(midText.contains("elenco") && midText.contains("non ha note di questo tipo"), midText)
        XCTAssertFalse(midText.contains("di solito a fine frase") || midText.contains("pagina"), midText)
        // l'esito senza le pagine del file originale: vicino al punto di prima, mai «inizio della pagina»
        var report = ReanchorReport()
        report.bookmarksRelocated = 2
        report.bookmarksOrphaned = 1
        let result = ReprocessOffer.resultText(report, positionApproximate: true, hasOriginalPages: false)
        XCTAssertTrue(result.contains("vicino al punto da cui venivano") && result.contains("vicino al punto di prima"), result)
        XCTAssertFalse(result.contains("pagina"), result)
        let pdfResult = ReprocessOffer.resultText(report, positionApproximate: true)
        XCTAssertTrue(pdfResult.contains("all'inizio della pagina da cui venivano") && pdfResult.contains("dall'inizio della stessa pagina"),
                      pdfResult)
        let current = akn(String(ReprocessOffer.latestCureForAknActs ?? 0))
        XCTAssertNil(ReprocessOffer.policy.reason(for: current, currentSystemVersion: SystemGeneration.current, currentAppBuild: "999"),
                     "con i pezzi nuovi già fatti, nessuna offerta")
        XCTAssertEqual(ReprocessOffer.whatChanges(current, reason: .cure), "")
        // Cura 66 (giro «prova 4, segnalibri e sigle»): un atto misurato che la cura lascia identico non la riceve; se gli
        // manca una cura più vecchia, la frase non promette la 66.
        guard let same = ProcessingChain.aknActsUnchangedByCure[66]?.sorted().first else { return XCTFail("misure della cura 66") }
        func measured(_ build: String) -> ArchivedDocument {
            ArchivedDocument(id: "m", title: "t", sourceFileName: "t.xml", importedAt: Date(), sourcePageCount: 0, sourceKind: "akn",
                             processedSystemVersion: SystemGeneration.current, processedAppBuild: build, sourceSha256: same)
        }
        XCTAssertNil(ReprocessOffer.policy.reason(for: measured("57"), currentSystemVersion: SystemGeneration.current, currentAppBuild: "999"))
        let aknCure66 = ReprocessOffer.aknCures.first { $0.build == 66 }?.text ?? "—"
        XCTAssertEqual(ReprocessOffer.policy.reason(for: measured("56"), currentSystemVersion: SystemGeneration.current, currentAppBuild: "999"), .cure)
        let measuredText = ReprocessOffer.whatChanges(measured("56"), reason: .cure)
        XCTAssertTrue(measuredText.contains("elenco") && !measuredText.contains(aknCure66), measuredText)
        XCTAssertTrue(ReprocessOffer.whatChanges(mid, reason: .cure).contains(aknCure66))
    }
}

// MARK: - Protezione della memoria (giro «costruzione della linea Mac», 2026-10-16)

/// Il riconoscimento di tabelle e figure quando il modello d'impaginazione non si carica o la memoria scarseggia:
/// l'elaborazione prosegue senza risorse visive, l'esito lo dice con una ragione da riprovare, il libro si segna e
/// l'offerta di rielaborazione glielo propone. Il fallimento si SIMULA con `VisualRegionDetector.testing`.
final class VisualResourcesMemoryTests: XCTestCase {

    private var service: LibraryService { .shared }
    private var created: [String] = []
    private var files: [URL] = []

    override func tearDown() {
        VisualRegionDetector.testing = .init()
        for id in created { service.deleteFiles(forDocumentId: id); service.store.deleteDocumentFromArchive(id: id) }
        for f in files { try? FileManager.default.removeItem(at: f) }
        created = []; files = []
        super.tearDown()
    }

    /// Dieci pagine di testo neutro; la decima ha una tabella a filetti: il prefiltro manda al modello solo quella.
    private func tenPagesOneTable() throws -> URL {
        let data = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 420, height: 595)).pdfData { ctx in
            let font = UIFont.systemFont(ofSize: 12)
            for p in 0..<10 {
                ctx.beginPage()
                for k in 0..<12 {
                    ("Riga \(k + 1) della pagina \(p + 1): il mulino sul fiume e le chiuse aperte di notte." as NSString)
                        .draw(at: CGPoint(x: 40, y: 40 + k * 18), withAttributes: [.font: font])
                }
                if p == 9 {
                    let cg = ctx.cgContext
                    cg.setStrokeColor(UIColor.black.cgColor); cg.setLineWidth(1)
                    for r in 0...5 { cg.move(to: CGPoint(x: 40, y: 300 + r * 40)); cg.addLine(to: CGPoint(x: 380, y: 300 + r * 40)) }
                    for c in 0...3 { cg.move(to: CGPoint(x: 40 + c * 113, y: 300)); cg.addLine(to: CGPoint(x: 40 + c * 113, y: 500)) }
                    cg.strokePath()
                    for (i, w) in ["Stagione", "Raccolto", "Resa", "Primavera", "Grano", "Alta", "Estate", "Orzo", "Media"].enumerated() {
                        (w as NSString).draw(at: CGPoint(x: 50 + (i % 3) * 113, y: 312 + (i / 3) * 40), withAttributes: [.font: font])
                    }
                }
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("memoria_\(UUID().uuidString).pdf")
        try data.write(to: url)
        files.append(url)
        return url
    }

    func test_modelloNonCaricato_eMemoriaScarsa_ilRiconoscimentoSalta_eLoDice() throws {
        let url = try tenPagesOneTable()
        let normal = VisualRegionDetector.detect(pdfURL: url)
        XCTAssertEqual(normal.modelPages, [9], "il prefiltro manda al modello solo la pagina con la tabella")
        XCTAssertNil(normal.skippedReason)
        XCTAssertEqual(normal.analyzedPages, 1)

        VisualRegionDetector.testing = .init(failModelLoad: true)
        let failed = VisualRegionDetector.detect(pdfURL: url)
        XCTAssertEqual(failed.skippedReason, VisualRegionDetector.modelUnavailableReason)
        XCTAssertEqual(failed.analyzedPages, 0); XCTAssertTrue(failed.candidates.isEmpty)
        XCTAssertTrue(VisualRegionDetector.retryableSkipReasons.contains(failed.skippedReason!))

        VisualRegionDetector.testing = .init(availableMemoryBytes: 200 * 1024 * 1024)
        let low = VisualRegionDetector.detect(pdfURL: url)
        XCTAssertEqual(low.skippedReason, VisualRegionDetector.memoryBeforeLoadReason, "sotto la soglia il modello non si carica")
        XCTAssertEqual(low.analyzedPages, 0)

        VisualRegionDetector.testing = .init(availableMemoryBytes: 2_000 * 1024 * 1024, availableMemoryDuringModelBytes: 100 * 1024 * 1024)
        let during = VisualRegionDetector.detect(pdfURL: url)
        XCTAssertEqual(during.skippedReason, VisualRegionDetector.memoryDuringModelReason, "fra una pagina e l'altra il modello si ferma")
        XCTAssertEqual(during.analyzedPages, 0)

        VisualRegionDetector.testing = .init(availableMemoryBytes: 2_000 * 1024 * 1024)
        XCTAssertNil(VisualRegionDetector.detect(pdfURL: url).skippedReason, "con memoria sufficiente il modello gira")
    }

    /// Il percorso dell'app: l'elaborazione senza modello PROSEGUE (nessuna chiusura, lettura completa), il libro si
    /// segna, l'offerta di rielaborazione glielo propone con la spiegazione; una rielaborazione riuscita toglie il segno.
    func test_elaborazioneSenzaModello_prosegue_segnaIlLibro_eLOffertaRiprova() throws {
        let url = try tenPagesOneTable()
        func process() throws -> (outcome: DocumentProcessor.Outcome, missing: String?) {
            let processor = DocumentProcessor()
            let done = expectation(description: "elaborazione")
            var out: DocumentProcessor.Outcome?
            processor.process(fileURL: url, sourceName: "prova.pdf", onProgress: { _ in }) { out = $0; done.fulfill() }
            wait(for: [done], timeout: 120)
            return (try XCTUnwrap(out), processor.visualResourcesMissingReason)
        }
        VisualRegionDetector.testing = .init(failModelLoad: true)
        let first = try process()
        guard case .success(_, let content, _) = first.outcome else { return XCTFail("l'elaborazione deve proseguire") }
        XCTAssertFalse(content.pages.flatMap { $0.segments }.isEmpty, "la lettura c'è, intera, senza risorse visive")
        XCTAssertEqual(first.missing, VisualRegionDetector.modelUnavailableReason)

        let doc = service.store.addDocument(title: "Prova memoria", sourceFileName: "prova.pdf", sourcePageCount: 10)
        created.append(doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild,
                                      visualResourcesSkipped: first.missing)
        let marked = try XCTUnwrap(service.store.document(id: doc.id))
        XCTAssertEqual(marked.visualResourcesSkipped, VisualRegionDetector.modelUnavailableReason)
        XCTAssertEqual(ReprocessOffer.policy.reason(for: marked, currentSystemVersion: SystemGeneration.current,
                                                    currentAppBuild: SystemGeneration.appBuild), .cure,
                       "anche elaborato da questa build, il libro riceve l'offerta di riprovare")
        XCTAssertTrue(ReprocessOffer.whatChanges(marked, reason: .cure).contains("tabelle e figure"))

        VisualRegionDetector.testing = .init()
        let second = try process()
        XCTAssertNil(second.missing)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild,
                                      visualResourcesSkipped: second.missing)
        let cleared = try XCTUnwrap(service.store.document(id: doc.id))
        XCTAssertNil(cleared.visualResourcesSkipped)
        XCTAssertNil(ReprocessOffer.policy.reason(for: cleared, currentSystemVersion: SystemGeneration.current,
                                                  currentAppBuild: SystemGeneration.appBuild), "riuscito il riconoscimento, nessuna offerta")
    }
}

private extension Result {
    var failure: Failure? { if case .failure(let f) = self { return f }; return nil }
}

/// Segnali muti per i test (nessun suono).
private final class SilentSignalsForVisual: SignalPlaying {
    func play(_ signal: AudioSignal) {}
    func playLooping(_ signal: AudioSignal) {}
    func stop(_ signal: AudioSignal) {}
}
