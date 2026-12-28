//
//  VisualResourceIsolationTests.swift
//  ScaboCoreTests
//
//  Le risorse visive sicure escono dal flusso (LAYER2 § 12.16, decisione 56): quando una regione è sicura, che cosa esce, dove si
//  colloca l'elemento, e che niente si perde. Dati sintetici: parole di prova, mai testo di volumi.
//

import XCTest
@testable import ScaboCore

final class VisualResourceIsolationTests: XCTestCase {

    private let W = 600.0, H = 800.0

    private func line(_ text: String, l: Double, t: Double, r: Double, b: Double, size: Double = 11, color: String = "#000000") -> PdfTextLine {
        let box = BBox(x: l, y: H - b, width: r - l, height: b - t)
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: color, bbox: box)], bbox: box)
    }

    private func extraction(_ pages: [[PdfTextLine]]) -> PdfExtraction {
        PdfExtraction(version: 2, pageCount: pages.count,
                      pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: W, height: H, lines: $0.element) })
    }

    private func candidate(_ label: String, page: Int = 0, _ bbox: [Double], confidence: Double = 0.97, caption: [Double]? = nil,
                           graphics: Int? = 12) -> VisualRegionCandidate {
        VisualRegionCandidate(pageIndex: page, label: label, bbox: bbox, confidence: confidence, captionBBox: caption,
                              pageWidth: W, pageHeight: H, graphicsInside: graphics)
    }

    /// Un capoverso, la didascalia, una tabella di tre righe in due colonne a corpo piccolo, un altro capoverso.
    private func page() -> [PdfTextLine] {
        [
            line("Il primo capoverso parla dei campi e chiude la sua frase.", l: 50, t: 100, r: 550, b: 112),
            line("Tabella 3. Il raccolto per stagione", l: 60, t: 180, r: 320, b: 190, size: 9),
            line("Stagione", l: 60, t: 200, r: 120, b: 210, size: 8), line("Raccolto (1)", l: 300, t: 200, r: 360, b: 210, size: 8),
            line("Primavera", l: 60, t: 214, r: 120, b: 224, size: 8), line("120", l: 300, t: 214, r: 320, b: 224, size: 8),
            line("Autunno", l: 60, t: 228, r: 120, b: 238, size: 8), line("85", l: 300, t: 228, r: 320, b: 238, size: 8),
            line("Il secondo capoverso riprende il discorso dei campi.", l: 50, t: 300, r: 550, b: 312),
        ]
    }
    private let table = [55.0, 195, 545, 240]

    /// La lettura intera come la fa la catena: isolamento, classificazione, note, granularità, inserimento.
    private func reading(_ ex: PdfExtraction, _ candidates: [VisualRegionCandidate]) -> (segments: [ContentSegment], report: VisualResourcesReport) {
        let isolation = isolatingSureVisualResources(candidates, extraction: ex)
        let raw = buildDocumentFromPdf(isolation.extraction, sourceName: "prova.pdf")
        let doc = bindAndPlaceNotes(raw, isolation.extraction).document
        let segments = granularizeBody(buildLayout(doc, .continuous))
        return insertingVisualResources(segments, candidates: candidates, extraction: isolation.extraction, isolation: isolation)
    }

    private func letters(_ s: String) -> [Character: Int] {
        s.lowercased().filter { $0.isLetter || $0.isNumber }.reduce(into: [:]) { $0[$1, default: 0] += 1 }
    }

    // MARK: Che cosa esce

    func test_tabellaSicura_unElementoSolo_colSuoTestoDentro() {
        let ex = extraction([page()])
        let (segs, report) = reading(ex, [candidate("table", table, caption: [55, 178, 330, 192])])
        XCTAssertEqual(segs.map(\.text), ["Il primo capoverso parla dei campi e chiude la sua frase.",
                                          "Tabella 3. Il raccolto per stagione",
                                          "Il secondo capoverso riprende il discorso dei campi."])
        XCTAssertEqual(segs[1].role, VISUAL_RESOURCE_ROLE)
        XCTAssertEqual(segs[1].acousticIntro, "", "l'elemento dice da sé che cos'è")
        XCTAssertEqual(segs[1].visualResource?.content?.rows, [["Stagione", "Raccolto (1)"], ["Primavera", "120"], ["Autunno", "85"]])
        XCTAssertEqual(segs[1].visualResource?.content?.caption, "Tabella 3. Il raccolto per stagione")
        XCTAssertEqual(segs[1].visualResource?.containedElements, 0)
        XCTAssertEqual(report.decisions.first?.isolated, true)
        XCTAssertEqual(report.decisions.first?.insertedAt, 1)
    }

    /// Nessuna lettera e nessuna cifra persa: il flusso più ciò che sta dentro le risorse è la pagina intera.
    func test_nessunaLetteraNéCifraPersa() {
        let ex = extraction([page(), page()])
        let (segs, _) = reading(ex, [candidate("table", table, caption: [55, 178, 330, 192]), candidate("table", page: 1, table)])
        let printed = ex.pages.flatMap(\.lines).flatMap(\.spans).map(\.text).joined()
        XCTAssertEqual(letters(segs.map(\.searchableText).joined()), letters(printed))
    }

    func test_leRigheSegnate_nonDiventanoNoteNéTitoli() {
        let ex = extraction([page(), prose()])
        let doc = buildDocumentFromPdf(isolatingSureVisualResources([candidate("table", table)], extraction: ex).extraction, sourceName: "prova.pdf")
        XCTAssertFalse(doc.structure.contains { ($0.text ?? "").contains("Primavera") })
        // Senza la cura le celle, più piccole del testo, sono note.
        let before = buildDocumentFromPdf(ex, sourceName: "prova.pdf")
        XCTAssertTrue(before.structure.contains { $0.type == .NOTE && ($0.text ?? "").contains("Primavera") })
    }

    // MARK: Nel dubbio il testo resta dov'è

    private func doubt(_ c: VisualRegionCandidate, _ ex: PdfExtraction) -> VisualDoubt? {
        let r = isolatingSureVisualResources([c], extraction: ex)
        XCTAssertTrue(r.resources.isEmpty)
        XCTAssertEqual(r.extraction, ex, "nel dubbio nessuna riga è segnata")
        return r.doubts[0]
    }

    func test_pocoSicura_restaNelFlusso_conLaDizioneGenerica() {
        let ex = extraction([page()])
        let c = candidate("table", table, confidence: 0.89)
        XCTAssertEqual(doubt(c, ex), .lowConfidence)
        let (segs, _) = reading(ex, [candidate("table", table, confidence: 0.89, graphics: nil)])
        XCTAssertTrue(segs.contains { $0.role != VISUAL_RESOURCE_ROLE && $0.text.contains("Primavera") }, "il testo è rimasto nel flusso")
        for s in segs where s.role == VISUAL_RESOURCE_ROLE { XCTAssertEqual(s.text, "Risorsa visiva") }
    }

    /// Il marchio dell'editore con sotto la sua riga, che ricorre in fondo a ogni pagina: è arredo, il flusso non lo legge, e una risorsa lì
    /// sarebbe un passo in più. Con una scritta sua, la figura è una risorsa.
    func test_soloArredoDiPagina_nonÈUnaRisorsa() {
        func pages(_ inside: [PdfTextLine]) -> PdfExtraction {
            var out: [[PdfTextLine]] = []
            for p in 0..<12 {
                var lines: [PdfTextLine] = []
                for k in 0..<20 {
                    let t = 100 + Double(k) * 14
                    lines.append(line("La riga \(k) della pagina \(p) parla dei campi della valle e del suo mulino.", l: 50, t: t, r: 550, b: t + 11))
                }
                lines.append(line("Edizioni della Valle", l: 60, t: 760, r: 200, b: 770, size: 8))
                if p == 4 { lines += inside }
                out.append(lines)
            }
            return extraction(out)
        }
        let mark = candidate("picture", page: 4, [50, 600, 300, 775])
        XCTAssertEqual(doubt(mark, pages([])), .noText)
        let own = isolatingSureVisualResources([mark], extraction: pages([line("Il mulino", l: 60, t: 640, r: 140, b: 652)]))
        XCTAssertEqual(own.resources[0]?.content.rows.first, ["Il mulino"])
    }

    func test_quasiSoloProsa_restaNelFlusso() {
        // Una tavola di legge a fronte: due colonne di capoversi lunghi, che il modello potrebbe dare per sicura.
        let words = "Il regolamento dei campi comuni stabilisce le regole della semina e del raccolto per tutti"
        let lines = (0..<30).map { line(words, l: 60, t: 100 + Double($0) * 14, r: 540, b: 110 + Double($0) * 14) }
        let ex = extraction([lines])
        XCTAssertEqual(doubt(candidate("table", [55, 95, 545, 520]), ex), .prose)
    }

    func test_leGuardieDiGeometria() {
        let ex = extraction([page()])
        XCTAssertEqual(doubt(candidate("table", [0, 0, 600, 790]), ex), .wholePage)
        XCTAssertEqual(doubt(candidate("picture", [55, 195, 100, 240]), ex), .ornament)
        XCTAssertEqual(doubt(candidate("table", table, graphics: 0), ex), .plainText)
        XCTAssertEqual(doubt(candidate("table", [55, 400, 545, 500]), ex), .noText)
        XCTAssertEqual(doubt(candidate("text", table), ex), .notVisual)
        // Una figura attraversata da una riga di testo che ne esce.
        var crossed = page()
        crossed.append(line("Una riga di testo lunga che attraversa la figura", l: 20, t: 420, r: 580, b: 432))
        XCTAssertEqual(doubt(candidate("picture", [100, 350, 500, 500]), extraction([crossed])), .crossedByText)
    }

    /// Una tabella con del testo barrato resta nel flusso: gli avvisi del barrato si dicono lì (`RevisedText.swift`), e dentro la risorsa andrebbero persi.
    func test_laTabellaBarrata_restaNelFlusso() {
        var lines = page()
        XCTAssertEqual(isolatingSureVisualResources([candidate("table", table)], extraction: extraction([lines])).resources.count, 1)
        lines[4].spans[0].struck = true
        let r = reading(extraction([lines]), [candidate("table", table)])
        XCTAssertTrue(r.segments.contains { $0.text.contains("nizio testo barrato, Primavera, fine testo barrato") }, r.segments.map(\.text).joined(separator: " | "))
        XCTAssertFalse(r.segments.contains { $0.visualResource?.content != nil })
    }

    /// Un titolo stampato a cavallo del riquadro di un grafico non è una sua scritta: resta nel flusso.
    func test_laRigaCheSporge_restaNelFlusso() {
        var lines = page()
        lines.insert(line("Appendice dei campi", l: 20, t: 196, r: 200, b: 208), at: 2)
        let r = isolatingSureVisualResources([candidate("table", table)], extraction: extraction([lines]))
        XCTAssertNil(r.extraction.pages[0].lines[2].insideVisualResource)
        XCTAssertFalse(r.resources[0]?.content.rows.flatMap { $0 }.contains("Appendice dei campi") ?? true)
    }

    /// Il testo chiaro non si sa se si vede: nel flusso si scarta, dentro la tabella si legge (la testata bianca su fondo scuro). Da solo non fa una
    /// risorsa sicura, e fuori dalla regione resta scartato.
    func test_ilTestoChiaro_siLeggeSoloDentro() {
        var lines = page()
        lines.append(line("testata chiara", l: 200, t: 214, r: 280, b: 224, size: 8, color: "#ffffff"))
        lines.append(line("ancora nascosta", l: 200, t: 700, r: 280, b: 710, size: 8, color: "#ffffff"))
        let r = isolatingSureVisualResources([candidate("table", table)], extraction: extraction([lines]))
        XCTAssertTrue(r.resources[0]?.content.plainText.contains("testata chiara") ?? false)
        let doc = buildDocumentFromPdf(r.extraction, sourceName: "prova.pdf")
        XCTAssertFalse(doc.structure.contains { ($0.text ?? "").contains("nascosta") || ($0.text ?? "").contains("testata chiara") })
    }

    // MARK: La didascalia

    func test_didascaliaSenzaEtichetta_restaNelFlusso_eSiRipete() {
        var lines = page()
        lines[1] = line("i campi della valle visti da vicino", l: 60, t: 180, r: 320, b: 190, size: 9)
        let (segs, _) = reading(extraction([lines]), [candidate("table", table, caption: [55, 178, 330, 192])])
        XCTAssertTrue(segs.contains { $0.role != VISUAL_RESOURCE_ROLE && $0.text.contains("visti da vicino") })
        XCTAssertEqual(segs.first { $0.role == VISUAL_RESOURCE_ROLE }?.text, "Tabella: i campi della valle visti da vicino")
        XCTAssertNil(segs.first { $0.role == VISUAL_RESOURCE_ROLE }?.visualResource?.content?.caption)
    }

    /// Il modello lega la didascalia alla metà sbagliata della tabella, nell'altra colonna: la geometria la ridà a quella che tocca.
    func test_didascaliaLegataAllAltraColonna_passaAQuellaCheTocca() {
        let lines = [
            line("Il capoverso della colonna sinistra chiude la sua frase.", l: 40, t: 100, r: 280, b: 112),
            line("Tabella A", l: 40, t: 300, r: 100, b: 312),
            line("Roma Milano", l: 45, t: 320, r: 270, b: 332), line("Torino Genova", l: 45, t: 336, r: 270, b: 348),
            line("Napoli Bari", l: 325, t: 100, r: 550, b: 112), line("Palermo Catania", l: 325, t: 116, r: 550, b: 128),
            line("Il capoverso della colonna destra viene dopo la tabella.", l: 320, t: 200, r: 560, b: 212),
        ]
        let (segs, _) = reading(extraction([lines]), [candidate("table", [40, 316, 280, 352]),
                                                      candidate("table", [320, 96, 560, 132], caption: [38, 298, 104, 314])])
        let resources = segs.filter { $0.role == VISUAL_RESOURCE_ROLE }
        XCTAssertEqual(resources.map(\.text), ["Tabella A", "Tabella"])
        XCTAssertEqual(resources.map { $0.visualResource?.content?.rows.first }, [["Roma Milano"], ["Napoli Bari"]],
                       "la metà in cima alla colonna destra viene dopo quella in fondo alla sinistra")
        XCTAssertEqual(segs.map(\.role).firstIndex(of: VISUAL_RESOURCE_ROLE), 1)
        XCTAssertEqual(segs.last?.text, "Il capoverso della colonna destra viene dopo la tabella.")
    }

    // MARK: Il posto

    /// Un capoverso interrotto dalla tabella si ricuce, e la risorsa viene dopo: nessuna frase si spezza.
    func test_laFraseInterrotta_siRicuce_laRisorsaVieneDopo() {
        var lines = page()
        lines[0] = line("Il primo capoverso parla dei campi, che nella valle si", l: 50, t: 100, r: 550, b: 112)
        lines[8] = line("coltivano da secoli.", l: 50, t: 300, r: 200, b: 312)
        let (segs, _) = reading(extraction([lines, prose()]), [candidate("table", table, caption: [55, 178, 330, 192])])
        let resource = segs.firstIndex { $0.role == VISUAL_RESOURCE_ROLE }
        XCTAssertTrue(segs[0].text.hasPrefix("Il primo capoverso parla dei campi, che nella valle si coltivano da secoli."), segs[0].text)
        XCTAssertEqual(resource, 1)
        // Lo stesso in un documento a un solo carattere, dove ogni nodo di corpo apre un paragrafo dell'editor.
        var mono = buildDocumentFromPdf(isolatingSureVisualResources([candidate("table", table)], extraction: extraction([lines, prose()])).extraction,
                                        sourceName: "prova.pdf")
        mono.profile.editorial_family = MONOTYPOGRAPHIC_FAMILY
        XCTAssertTrue(granularizeBody(buildLayout(mono, .continuous)).contains { $0.text.contains("valle si coltivano da secoli.") })
    }

    /// Una pagina di solo corpo, perché la taglia del corpo del libro sia quella dei capoversi e non quella delle celle.
    private func prose() -> [PdfTextLine] {
        (0..<20).map { line("Una riga di corpo del libro sui campi della valle, la numero \($0).", l: 50, t: 100 + Double($0) * 14, r: 550, b: 111 + Double($0) * 14) }
    }

    func test_unaPaginaDiSoleTabelle_leRisorseNelloroOrdine() {
        let only = Array(page()[2...7])
        let ex = extraction([page(), only, [line("Il capoverso della terza pagina.", l: 50, t: 100, r: 400, b: 112)]])
        let (segs, _) = reading(ex, [candidate("table", table), candidate("table", page: 1, table)])
        XCTAssertEqual(segs.filter { $0.role == VISUAL_RESOURCE_ROLE }.compactMap { $0.visualResource?.pageIndex }, [0, 1])
        XCTAssertEqual(segs.last?.text, "Il capoverso della terza pagina.")
        XCTAssertEqual(segs.compactMap(\.sourcePage), segs.compactMap(\.sourcePage).sorted(), "le pagine restano in ordine")
    }

    func test_unDocumentoDiSoleTabelle_nonÈVuoto() {
        let ex = extraction([Array(page()[2...7])])
        let (segs, _) = reading(ex, [candidate("table", table)])
        XCTAssertEqual(segs.count, 1)
        XCTAssertEqual(segs[0].visualResource?.content?.rows.count, 3)
    }

    /// Una regione dubbia che si sovrappone a una sicura è un doppione, anche se sulla pagina viene prima.
    func test_laDubbiaSovrapposta_eUnDoppione() {
        let ex = extraction([page()])
        let (segs, report) = reading(ex, [candidate("table", [55, 190, 545, 238], confidence: 0.6), candidate("table", table)])
        XCTAssertEqual(segs.filter { $0.role == VISUAL_RESOURCE_ROLE }.count, 1)
        XCTAssertEqual(report.decisions.map(\.outcome), [.duplicate, .accepted])
    }

    // MARK: Come si annuncia

    func test_ilTipo_soloSeÈSicuro() {
        func word(_ label: String, _ confidence: Double, _ caption: String, _ lines: [String]) -> String {
            visualResourceWord(candidate(label, table, confidence: confidence), caption: caption, lines: lines)
        }
        XCTAssertEqual(word("table", 0.95, "", []), "Tabella")
        XCTAssertEqual(word("picture", 0.95, "", ["10", "20", "30 40", "2019"]), "Grafico", "i numeri degli assi")
        XCTAssertEqual(word("picture", 0.95, "", ["2015 2016 2017 2018"]), "Grafico", "gli anni")
        XCTAssertEqual(word("picture", 0.95, "", ["0,5%", "1,0%", "1,5%", "2,0%"]), "Grafico")
        XCTAssertEqual(word("picture", 0.95, "", ["–10", "0", "10", "20"]), "Grafico")
        XCTAssertEqual(word("picture", 0.95, "", ["0", "1", "2", "3"]), "Grafico", "una scala comincia da zero, una legenda no")
        // Una carta e uno schema: i numeri della legenda, le consistenze, le quote. Contarli soltanto li faceva «Grafico».
        XCTAssertEqual(word("picture", 0.95, "", ["1 mulino", "2 ponte", "3 chiusa", "4 forno", "5 pozzo", "6 aia"]), "Figura")
        XCTAssertEqual(word("picture", 0.95, "", ["15.000", "11.500", "3.500", "3.600", "5.000"]), "Figura")
        XCTAssertEqual(word("picture", 0.95, "", ["1.a", "2.a", "2/3", "3.", "4.", "(12)"]), "Figura")
        XCTAssertEqual(word("picture", 0.95, "Grafico 2 – Il raccolto", []), "Grafico", "lo dice la didascalia")
        XCTAssertEqual(word("picture", 0.95, "Figura 2 – Il raccolto", ["semina", "raccolto"]), "Figura")
        XCTAssertEqual(word("table", 0.7, "", []), "Risorsa visiva")
        XCTAssertEqual(word("picture", 0.7, "Grafico 2", ["1", "2", "3", "4"]), "Risorsa visiva")
        XCTAssertEqual(visualResourceText(word: "Tabella", caption: "Tabella 3. Il raccolto"), "Tabella 3. Il raccolto")
        XCTAssertEqual(visualResourceText(word: "Tabella", caption: "Table 3. The harvest"), "Tabella: Table 3. The harvest")
    }

    func test_etichetteDelleDidascalie() {
        for s in ["Tabella 3. Il raccolto", "Tab. 5.6", "Table A1: Il raccolto", "Fig. 2 Il raccolto", "Figure 1.5. Il raccolto", "Chart B Il raccolto",
                  "Segue Tab. 8", "Cont. Tab. 4.3", "Annex Table 7.D.9. Il raccolto", "Grafico 7", "TABELLA A (1)"] {
            XCTAssertTrue(opensWithResourceLabel(s), s)
        }
        for s in ["Il raccolto per stagione", "La tabella 3 mostra il raccolto", "Figure di campi nella valle", "Tavolata di campi", "(in milioni di euro)"] {
            XCTAssertFalse(opensWithResourceLabel(s), s)
        }
    }

    // MARK: Le azioni, le parole della risorsa aperta, la ricerca

    func test_leAzioni_eLaRicerca() {
        let ex = extraction([page()])
        let (segs, _) = reading(ex, [candidate("table", table, caption: [55, 178, 330, 192])])
        let model = ReadingSpeechModel(segments: segs)
        XCTAssertEqual(model.visualResourceActions(forIndex: 1).map(\.name), ["Leggi la tabella", "Estrai come immagine"])
        XCTAssertEqual(VisualResourceReading.spokenRows(segs[1].visualResource!.content!), ["Stagione, Raccolto (1)", "Primavera, 120", "Autunno, 85"])
        // Ciò che sta nella tabella si trova ancora cercandolo, e porta al suo elemento; la parola dell'annuncio no.
        let corpus = BookSearchCorpus(segments: segs)
        let found = corpus.search("primavera")
        XCTAssertEqual(found.totalCount, 1)
        XCTAssertEqual(found.hits.first?.segmentIndex, 1)
        XCTAssertTrue(corpus.snippet(for: found.hits[0], segments: segs).text.contains("Primavera 120"))
        XCTAssertEqual(corpus.search("raccolto per stagione").hits.first?.segmentIndex, 1, "la didascalia uscita dal flusso")
        XCTAssertEqual(corpus.search("campi chiude la sua frase. tabella").totalCount, 0, "una frase non attraversa il confine della risorsa")
        XCTAssertEqual(BookSearchWording.place(of: segs[1], section: "Capitolo II"), "nella tabella, Capitolo II")
    }

    func test_ilSegno_nonSiScriveNelleEstrazioni() throws {
        let ex = extraction([page()])
        let json = String(decoding: try JSONEncoder().encode(ex), as: UTF8.self)
        XCTAssertFalse(json.contains("insideVisualResource"))
    }
}
