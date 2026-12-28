//
//  VisualResourceReviewTests.swift
//  ScaboCoreTests
//
//  I difetti trovati dalla revisione del 28 dicembre 2026 sulle risorse col testo dentro (decisione 56), ognuno con la sua prova. Testi sintetici.
//

import XCTest
@testable import ScaboCore

final class VisualResourceReviewTests: XCTestCase {

    private let W = 600.0, H = 800.0

    private func line(_ text: String, l: Double, t: Double, r: Double, b: Double, size: Double = 11, color: String = "#000000") -> PdfTextLine {
        let box = BBox(x: l, y: H - b, width: r - l, height: b - t)
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: color, bbox: box)], bbox: box)
    }
    private func extraction(_ pages: [[PdfTextLine]]) -> PdfExtraction {
        PdfExtraction(version: 2, pageCount: pages.count,
                      pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: W, height: H, lines: $0.element) })
    }
    private func candidate(_ label: String, page: Int = 0, _ bbox: [Double], caption: [Double]? = nil) -> VisualRegionCandidate {
        VisualRegionCandidate(pageIndex: page, label: label, bbox: bbox, confidence: 0.97, captionBBox: caption, pageWidth: W, pageHeight: H, graphicsInside: 12)
    }
    private static let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo", "La fornaia", "Il campanaro"]
    private static let what = ["ripara la ruota", "conta le reti", "apre la chiusa", "raccoglie le noci", "accende il lume", "scende al molo", "pulisce il pozzo",
                               "porta la farina", "chiama i ragazzi", "guarda le nuvole", "lega la barca"]
    private static let when = ["prima dell'alba", "dopo la pioggia", "alla fine di marzo", "ogni domenica", "quando soffia il vento", "nelle sere d'estate",
                               "appena suona la campana", "col primo gelo", "durante la fiera", "a metà mattina", "verso il tramonto", "nei giorni di mercato", "d'inverno"]
    /// Una pagina di prosa, righe da `t` in giù; nessuna riga ricorre, se no sarebbe arredo. La prima dice la pagina.
    private func prose(_ page: Int, from t: Double = 100, count: Int = 20) -> [PdfTextLine] {
        (0..<count).map { k in
            let n = page * 20 + k
            let text = (k == 0 ? "Comincia la pagina \(page), e " : "") + "\(Self.who[n % 7]) \(Self.what[n % 11]) \(Self.when[n % 13])."
            return line(text, l: 50, t: t + Double(k) * 14, r: 550, b: t + Double(k) * 14 + 11)
        }
    }
    private let table = [55.0, 500, 545, 580]
    private func cells(_ rows: [[String]]) -> [PdfTextLine] {
        rows.enumerated().flatMap { r, row in
            row.enumerated().map { c, text in
                line(text, l: 60 + Double(c) * 240, t: 505 + Double(r) * 18, r: 60 + Double(c) * 240 + 200, b: 515 + Double(r) * 18, size: 8)
            }
        }
    }
    private func flow(_ ex: PdfExtraction, _ c: [VisualRegionCandidate], forgettingFurniture: Bool = false) -> [ContentSegment] {
        var isolation = isolatingSureVisualResources(c, extraction: ex)
        if forgettingFurniture { isolation.furniture = [] }
        let doc = buildDocumentFromPdf(isolation.extraction, sourceName: "prova.pdf")
        return insertingVisualResources(granularizeBody(buildLayout(doc, .continuous)), candidates: c, extraction: isolation.extraction, isolation: isolation).segments
    }

    /// 1. L'intestazione bianca su fondo scuro: il flusso la scarta, la finestra della tabella la dice.
    func test_leScritteChiare_siLegganoDentroLaTabella() {
        var page = prose(0) + cells([["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]])
        page[20].spans[0].color = "#ffffff"; page[21].spans[0].color = "#ffffff"
        let r = isolatingSureVisualResources([candidate("table", table)], extraction: extraction([page, prose(1)]))
        XCTAssertEqual(r.resources[0]?.content.rows, [["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]])
        // Una regione con sole scritte chiare non diventa sicura per loro.
        for i in 20..<26 { page[i].spans[0].color = "#ffffff" }
        XCTAssertEqual(isolatingSureVisualResources([candidate("table", table)], extraction: extraction([page, prose(1)])).doubts[0], .noText)
    }

    /// 2. Due tabelle senza didascalia dicono la stessa parola: il segnalibro resta sulla sua, o si dichiara da ricollocare.
    func test_ilSegnalibroSullaTabella_nonPassaAUnAltra() throws {
        func resource(_ id: String, page: Int, top: Double, text: String = "Tabella") -> ContentSegment {
            ContentSegment(id: id, role: VISUAL_RESOURCE_ROLE, text: text, lengthCategory: "", acousticIntro: "", sourcePage: page + 1,
                           visualResource: VisualResourcePayload(kind: .table, pageIndex: page, bbox: [50, top, 550, top + 100], containedElements: 0))
        }
        let before = ContentAnchorIndex(segments: [resource("a", page: 0, top: 100), resource("b", page: 0, top: 400)])
        let anchor = try XCTUnwrap(before.anchor(forIndex: 1))
        // Ne nasce una e ne sparisce un'altra: il numero è lo stesso, il rango no.
        XCTAssertEqual(ContentAnchorIndex(segments: [resource("x", page: 0, top: 402), resource("y", page: 0, top: 650)]).resolve(anchor).index, 0)
        // Ha preso la didascalia: è sempre lei.
        XCTAssertEqual(ContentAnchorIndex(segments: [resource("x", page: 0, top: 100), resource("y", page: 0, top: 398, text: "Tabella 3. Il raccolto")])
            .resolve(anchor).index, 1)
        XCTAssertNil(ContentAnchorIndex(segments: [resource("x", page: 0, top: 100), resource("y", page: 0, top: 250)]).resolve(anchor).index)
        // L'id è finito su un'altra tabella, la cui didascalia contiene la parola: non è al suo posto, e si riancora.
        let reused = ContentAnchorIndex(segments: [resource("b", page: 0, top: 100, text: "Tabella 3. Il raccolto"), resource("c", page: 0, top: 400)])
        XCTAssertFalse(reused.anchor(anchor, isAtSegmentId: "b"))
        XCTAssertEqual(reused.resolve(anchor).index, 1)
        // Un segnalibro di prima, senza la regione, la prende alla prima apertura, e poi si ritrova.
        var old = anchor; old.region = nil
        let b = Bookmark(id: "b1", anchorSegmentId: "b", orderIndexHint: 1, preview: "", createdAt: Date(), anchor: old)
        let minted = AnnotationReanchoring.mintMissingAnchors(bookmarks: [b], underlines: [], readingPosition: 1, readingAnchor: old, in: before)
        XCTAssertEqual(minted.bookmarks[0].anchor?.region, VisualRegionAnchor(pageIndex: 0, bbox: [50, 400, 550, 500]))
        XCTAssertEqual(minted.readingAnchor?.region?.pageIndex, 0)
        XCTAssertEqual(AnnotationReanchoring.mintMissingAnchors(bookmarks: minted.bookmarks, underlines: [], readingPosition: 1,
                                                                readingAnchor: minted.readingAnchor, in: before).minted, 0)
        XCTAssertFalse(AnnotationReanchoring.needsReanchoring(bookmarks: minted.bookmarks, underlines: [], readingPosition: 1,
                                                              readingAnchor: minted.readingAnchor, in: before))
        XCTAssertNil(before.anchor(forIndex: 0).flatMap { try? JSONDecoder().decode(ContentAnchor.self, from: JSONEncoder().encode($0)) }?.familyTwins)
    }

    /// 4. Una testatina che ripete le parole del testo di prima non dice dove sta la tabella.
    func test_laTestatina_nonPortaLaTabellaIndietro() throws {
        let header = "I campi della valle e il mulino"
        let pages = (0..<12).map { p -> [PdfTextLine] in
            var lines = [line(header, l: 200, t: 30, r: 400, b: 40, size: 9)]
            // In una pagina il testo comincia con le stesse parole della testatina.
            if p == 5 { lines.append(line(header + " sono il tema di questo capitolo, che comincia qui.", l: 50, t: 86, r: 550, b: 97)) }
            if p == 7 { return lines + cells([["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]]) + prose(p, from: 600, count: 10) }
            return lines + prose(p)
        }
        let segs = flow(extraction(pages), [candidate("table", page: 7, table)])
        let at = try XCTUnwrap(segs.firstIndex { $0.role == VISUAL_RESOURCE_ROLE })
        let after = segs[(at + 1)...].map(\.text).joined(separator: " ")
        XCTAssertFalse(segs[..<at].contains { $0.text.contains("pagina 7") })
        XCTAssertTrue(after.contains("pagina 7") && !after.contains("pagina 6"), "la tabella sta fra la fine della pagina 6 e il testo della 7")
        // Senza guardare che è arredo, la testatina la porterebbe dopo la frase della pagina 5: la prova vede il difetto.
        let wrong = flow(extraction(pages), [candidate("table", page: 7, table)], forgettingFurniture: true)
        let there = try XCTUnwrap(wrong.firstIndex { $0.role == VISUAL_RESOURCE_ROLE })
        XCTAssertTrue(wrong[(there + 1)...].contains { $0.text.contains("pagina 6") })
    }

    /// 5. Una parola spezzata a capo dentro la sua cella torna intera, nella finestra e nella ricerca.
    func test_laParolaSpezzata_tornaIntera() {
        XCTAssertEqual(printedRows([("Stagione del raccol-", [60, 100, 200, 110]), ("Grano", [300, 100, 400, 110]),
                                    ("to nella valle", [60, 112, 200, 122]), ("tenero", [300, 112, 400, 122])]),
                       [["Stagione del raccolto", "Grano"], ["nella valle", "tenero"]])
        // Il pezzo sotto era solo la fine della parola: la riga vuota non resta.
        XCTAssertEqual(printedRows([("raccol-", [60, 100, 200, 110]), ("to", [60, 112, 200, 122])]), [["raccolto"]])
        // Un trattino che non spezza una parola, e un pezzo di un'altra colonna, restano com'erano.
        XCTAssertEqual(printedRows([("anni 1990-", [60, 100, 200, 110]), ("2000", [60, 112, 200, 122])]), [["anni 1990-"], ["2000"]])
        XCTAssertEqual(printedRows([("raccol-", [60, 100, 200, 110]), ("to", [300, 112, 400, 122])]), [["raccol-"], ["to"]])
    }

    /// Il seguito della parola è nella sua cella, non in quella accanto che le sta sotto per un punto.
    func test_laParolaSpezzata_nonPrendeDallaCellaAccanto() {
        XCTAssertEqual(printedRows([("il raccol-", [60, 100, 200, 110]), ("anno buono", [199, 112, 300, 122])]), [["il raccol-"], ["anno buono"]])
        XCTAssertEqual(printedRows([("il raccol-", [60, 100, 200, 110]), ("anno", [199, 112, 300, 122]), ("to", [60, 113, 72, 123])]),
                       [["il raccolto"], ["anno"]])
    }

    /// Tre tabelle, ognuna col suo titoletto senza punto: ogni titoletto resta sopra la sua tabella, non si leggono in fila.
    func test_ilTitolettoSenzaPunto_restaSopraLaSuaTabella() {
        func small(_ top: Double) -> [PdfTextLine] {
            [["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]].enumerated().flatMap { r, row in
                row.enumerated().map { c, text in
                    line(text, l: 60 + Double(c) * 240, t: top + 5 + Double(r) * 18, r: 260 + Double(c) * 240, b: top + 15 + Double(r) * 18, size: 8)
                }
            }
        }
        let page = [line("Il lavoro nei campi della valle alta", l: 50, t: 100, r: 300, b: 111)] + small(120)
            + [line("La semina e il raccolto della pianura", l: 50, t: 200, r: 300, b: 211)] + small(220)
            + [line("Le barche e le reti del lago grande", l: 50, t: 300, r: 300, b: 311)] + small(320) + prose(3, from: 420, count: 10)
        let segs = flow(extraction([page, prose(1), prose(2)]), [120.0, 220, 320].map { candidate("table", [55, $0, 545, $0 + 60]) })
        XCTAssertEqual(segs.prefix(6).map(\.role), ["BODY", VISUAL_RESOURCE_ROLE, "BODY", VISUAL_RESOURCE_ROLE, "BODY", VISUAL_RESOURCE_ROLE])
        XCTAssertEqual(segs[2].text, "La semina e il raccolto della pianura")
    }

    /// Una frase che si ferma a metà di un'espressione continua anche davanti a una maiuscola.
    func test_laFraseAMetà_siRicuceAncheDavantiAUnaMaiuscola() {
        for (text, open) in [("il grano della", true), ("il grano, l'orzo,", true), ("il raccol-", true), ("il grano dell’", true), ("the fields of the", true),
                             ("Il lavoro nei campi", false), ("Tabella B", false), ("Il lavoro nei campi.", false), ("", false)] {
            XCTAssertEqual(stopsMidPhrase(text), open, text)
        }
    }

    /// 6. Una frase interrotta da una tabella: il contesto del risultato è la frase, non la didascalia; e un titolo corto davanti a una tabella porta
    /// al testo dopo.
    func test_laRicerca_scavalcaLaRisorsaInMezzo() throws {
        func seg(_ id: String, _ text: String, role: String = "BODY") -> ContentSegment {
            ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: 1)
        }
        let resource = ContentSegment(id: "vr", role: VISUAL_RESOURCE_ROLE, text: "Tabella 3. Il raccolto", lengthCategory: "", acousticIntro: "", sourcePage: 1,
                                      visualResource: VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [0, 0, 10, 10], containedElements: 0,
                                                                            content: VisualResourceContent(rows: [["Primavera", "Grano"]], caption: "Tabella 3. Il raccolto")))
        let segs = [seg("a", "La ruota del vecchio"), resource, seg("b", "mulino gira piano lungo il fiume.")]
        let corpus = BookSearchCorpus(segments: segs)
        let hit = try XCTUnwrap(corpus.search("vecchio mulino").hits.first)
        XCTAssertEqual(corpus.snippet(for: hit, segments: segs).text, "La ruota del vecchio mulino gira piano lungo il fiume.")
        let long = "Il mulino della valle macina il grano di tutta la pianura da più di tre secoli, e i carri arrivano ogni mattina prima dell'alba lungo l'argine."
        let titled = [seg("t", "La semina", role: "HEADING_2"), resource, seg("b", long)]
        let words = BookWordIndex(corpus: BookSearchCorpus(segments: titled))
        XCTAssertEqual(words.representative, [2, 1, 2])
    }

    /// 8. La didascalia stampata di fianco alla figura è la sua; quella della colonna accanto no.
    func test_laDidascaliaDiFianco_siAnnuncia() {
        let page = prose(0, count: 10) + [line("Il mulino", l: 70, t: 420, r: 130, b: 430, size: 8), line("Fig. 2. Il mulino visto dal fiume", l: 356, t: 450, r: 540, b: 460, size: 8)]
        let figure = [60.0, 400, 350, 600]
        func text(_ caption: [Double]) -> String? {
            flow(extraction([page, prose(1)]), [candidate("picture", figure, caption: caption)]).first { $0.role == VISUAL_RESOURCE_ROLE }?.text
        }
        XCTAssertEqual(text([354, 445, 545, 465]), "Figura: Fig. 2. Il mulino visto dal fiume")
        XCTAssertEqual(text([380, 445, 545, 465]), "Figura", "lontana di fianco: non è a ridosso")
    }

    /// La didascalia stampata dentro il riquadro si sente nell'annuncio, non solo aprendo la figura; e non si legge due volte.
    func test_laDidascaliaDentroIlRiquadro_siAnnuncia() throws {
        let inner = [line("Figura 4. Le acque del fiume", l: 80, t: 505, r: 300, b: 515, size: 8), line("nei mesi di piena", l: 80, t: 518, r: 200, b: 528, size: 8)]
            + (0..<3).map { line("Marzo \($0)", l: 90 + Double($0) * 120, t: 560, r: 150 + Double($0) * 120, b: 568, size: 8) }
        let segs = flow(extraction([prose(0) + inner, prose(1)]), [candidate("picture", [55, 500, 545, 580])])
        let resource = try XCTUnwrap(segs.first { $0.role == VISUAL_RESOURCE_ROLE })
        XCTAssertEqual(resource.text, "Figura 4. Le acque del fiume nei mesi di piena")
        XCTAssertEqual(resource.visualResource?.content?.rows, [["Marzo 0", "Marzo 1", "Marzo 2"]])
        // Una riga qualunque in cima al riquadro non è una didascalia.
        let plain = flow(extraction([prose(0) + inner.dropFirst(), prose(1)]), [candidate("picture", [55, 500, 545, 580])])
        XCTAssertEqual(plain.first { $0.role == VISUAL_RESOURCE_ROLE }?.text, "Figura")
    }

    /// 10. Anche negli appunti e nei Cortina il testo dopo la tabella sa di venire dopo di lei.
    func test_gliAltriPlugin_dividonoIlTestoDopoLaTabella() {
        var page = prose(0, count: 10) + cells([["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]]) + prose(9, from: 600, count: 10)
        page[9] = line("Qui il primo capoverso finisce.", l: 50, t: 226, r: 200, b: 237)
        let marked = isolatingSureVisualResources([candidate("table", table)], extraction: extraction([page, prose(1)])).extraction
        for doc in [UserNotesPlugin().build(marked, sourceName: "a.pdf"), RaffaelloCortinaPlugin().build(marked, sourceName: "b.pdf"),
                    genericPlugin.build(marked, sourceName: "c.pdf")] {
            let after = doc.structure.first { ($0.text ?? "").contains("pagina 9") }
            XCTAssertEqual(after?.followsVisualResource, true, doc.profile.profile_id)
        }
    }
}
