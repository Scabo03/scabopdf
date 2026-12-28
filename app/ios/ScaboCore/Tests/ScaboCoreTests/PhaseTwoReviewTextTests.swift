//
//  PhaseTwoReviewTextTests.swift
//  ScaboCoreTests
//
//  La seconda passata di revisione della fase 2 (giro «arretrati», 29 dicembre 2026): parole spezzate, numeri di fonte, titoli. Sul codice revisionato erano
//  quasi tutte rosse. Frasi inventate.
//

import XCTest
@testable import ScaboCore

final class PhaseTwoReviewTextTests: XCTestCase {
    private let BODY = SemanticCategory.BODY.rawValue, NOTE = SemanticCategory.NOTE.rawValue
    private func seg(_ role: String, _ text: String, _ id: String, page: Int? = nil) -> ContentSegment {
        ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: page)
    }

    // MARK: il numero della fonte dopo una sigla in minuscolo che l'elenco non ha

    func test_C3_altreSigleMinuscole() {
        var bad: [String] = []
        for s in ["Varr. ling. lat.", "Cic. de inv.", "Cic. de nat. deor.", "App. bell. civ.", "Sen. de ben.", "Sen. de clem.", "Gell. noct. att.", "Quint. inst. or.",
                  "Cic. de leg. agr.", "Dion. Hal. ant. rom.", "Val. Max. mem.", "Hor. carm.", "Hor. sat.", "Iust. inst.", "Paul. sent.", "Cic. de off.", "Cic. de rep.",
                  "Plin. nat. hist.", "Suet. div. iul.", "vedi la reg.", "vedi la tav.", "vedi la cl.", "vedi lo schema e la prop.", "vedi la def.", "vedi il considerando e la racc.",
                  "vedi il punto e il punt.", "vedi la subsec.", "vedi il subpar.", "vedi la fn.", "vedi l'es.", "vedi l'eq.", "vedi l'ex.", "vedi il mod.", "vedi il prot."] {
            let sentences = ["Lo racconta anche \(s)", "3.28.", "Il ponte regge la piena."]
            if joiningParagraphNumbers(sentences) != sentences { bad.append(s) }
        }
        XCTAssertEqual(bad, [])
    }

    // MARK: la coda che non è una coda

    private func joinedBody(_ out: [ContentSegment]) -> String { out.filter { $0.role == BODY }.map(\.text).joined(separator: " ") }
    func test_B2_notaCheComincia_conUnArticolo() {
        let elsewhere = seg(BODY, "Il mugnaio parla della lavandaia del ponte, sulla riva, con lo stesso garbo.", "z"), head = seg("HEADING_2", "La valle", "t")
        let out = granularizeBody([elsewhere, head, seg(BODY, "Nel registro della chiusa grande, scritto ogni anno prima della mietitura, c'è il disegno di un del-", "a"),
                                   seg(NOTE, "la stessa fonte, p. 14", "n"), seg(BODY, "fino che salta davanti al molo.", "b")])
        XCTAssertTrue(joinedBody(out).contains("di un delfino che salta"), joinedBody(out))
    }
    func test_B3_notaCheComincia_conNota() {
        let elsewhere = seg(BODY, "Il segno denota la piena, e la nota del custode lo dice.", "z"), head = seg("HEADING_2", "La valle", "t")
        let out = granularizeBody([elsewhere, head, seg(BODY, "Il registro della chiusa grande, scritto ogni anno prima della mietitura, racconta la de-", "a"),
                                   seg(NOTE, "nota 12", "n"), seg(BODY, "vozione del mugnaio per la ruota.", "b")])
        XCTAssertTrue(joinedBody(out).contains("la devozione del mugnaio"), joinedBody(out))
    }

    /// La coda di una nota della pagina prima («…, | ma v. p. 14»): «for» + «ma» fa «forma», cinque lettere, che c'è in ogni libro.
    func test_B4_codaDiNotaCheComincia_conMa() {
        let elsewhere = seg(BODY, "La forma della ruota piace al mugnaio, ma costa.", "z"), head = seg("HEADING_2", "La valle", "t")
        let out = granularizeBody([elsewhere, head, seg(BODY, "Il registro della chiusa grande, scritto ogni anno prima della mietitura, porta il nome di tutti i for-", "a"),
                                   seg(NOTE, "ma v. p. 14", "n"), seg(BODY, "nitori del mulino, dal primo all'ultimo.", "b")])
        XCTAssertTrue(joinedBody(out).contains("tutti i fornitori del mulino"), joinedBody(out))
    }

    // MARK: titoli

    private let W = 600.0, H = 800.0
    private func tl(_ text: String, x: Double = 50, t: Double, size: Double = 12, bold: Bool = false) -> PdfTextLine {
        let w = Double(text.count) * size * 0.45
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: bold, italic: false, color: "#000000", bbox: BBox(x: x, y: H - t, width: w, height: size))],
                           bbox: BBox(x: x, y: H - t, width: w, height: size))
    }
    private func filler(_ page: Int, from t: Double = 100, count: Int = 24) -> [PdfTextLine] {
        (0..<count).map { k in
            var l = tl("Il mugnaio \(["ripara", "guarda", "pulisce", "chiude", "apre"][(k + page) % 5]) la ruota numero \(page * 100 + k) del vecchio mulino prima dell'alba, poi riposa a lungo", t: t + Double(k) * 15)
            if k % 5 == 4 { for i in l.spans.indices { l.spans[i].italic = true } }
            return l
        }
    }
    private func headings(_ pages: [[PdfTextLine]]) -> [String] {
        let ex = PdfExtraction(version: 2, pageCount: pages.count, pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: W, height: H, lines: $0.element) })
        let d = bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: "prova.pdf"), ex).document
        return d.structure.filter { [.HEADING_1, .HEADING_2, .HEADING_3, .HEADING_4].contains($0.type) }.compactMap(\.text)
    }

    /// Una sentenza: capoversi numerati, uno per sezione di una riga (che per l'app è già un titolo, e finisce col punto), uno di cinque righe, e l'ultimo di due.
    func test_G3_ultimoCapoversoNumerato_diDueRighe() {
        var pages: [[PdfTextLine]] = []
        for p in 0..<3 {
            var t = 100.0
            var lines = filler(p, count: 5); t += 5 * 15 + 10
            lines.append(tl("\(p + 2).1. \(["Il motivo del mugnaio è infondato.", "La lavandaia ha ragione.", "Il custode non ha risposto."][p])", t: t)); t += 25
            var long = filler(p + 10, from: t, count: 5)
            long[0] = tl("\(p + 2).2. Il mugnaio ripara la ruota numero \(p) del vecchio mulino prima dell'alba, e poi riposa a lungo", t: t)
            lines += long; t += 5 * 15 + 10
            lines += [tl("\(p + 2).3. Neppure \(["il secondo motivo può essere accolto", "la domanda di sconto è fondata", "il ricorso merita il pane"][p]), perché la ruota della valle non è mai stata ferma", t: t), tl("nei giorni della piena.", t: t + 15)]; t += 40
            lines += filler(p + 20, from: t, count: 12)
            pages.append(lines)
        }
        let h = headings(pages)
        XCTAssertFalse(h.contains { $0.contains("Neppure") }, "\(h)")
    }
    /// Lo stesso senza capoversi corti: l'ultima clausola di due righe, senza il punto in fondo.
    func test_G4_ultimaVoceSenzaPunto_sottoUnaLunga() {
        var t = 215.0
        var lines = filler(0, count: 7)
        lines += [tl("4.1. Il mugnaio consegna la farina entro trenta giorni dalla mietitura, salvo che la piena abbia", t: t), tl("portato via il ponte della valle", t: t + 15)]; t += 40
        var long = filler(3, from: t, count: 5)
        long[0] = tl("4.2. Il mugnaio ripara la ruota numero 7 del vecchio mulino prima dell'alba, e poi riposa a lungo", t: t)
        lines += long; t += 85
        lines += [tl("4.3. La chiusa resta aperta di notte, e nessuno può chiuderla senza il permesso scritto lasciato dal", t: t), tl("custode del canale", t: t + 15)]; t += 40
        lines += filler(9, from: t, count: 8)
        XCTAssertEqual(headings([lines, filler(20), filler(21)]), [])
    }
    /// Un titolo vero di due righe, e nel testo sopra, a tre righe, una riga che comincia per caso col numero prima.
    func test_G5_titoloVero_rigaColNumeroPrimaSopra() {
        var pages: [[PdfTextLine]] = []
        for p in 0..<4 {
            var lines = filler(p, count: 6)
            if p == 2 { lines[4] = tl("2 della legge sulla ruota numero 55 del vecchio mulino prima dell'alba, poi riposa ancora un poco", t: 160) }
            let t = 100.0 + 6 * 15 + 15
            lines += [tl("\(p + 1). La ruota del vecchio mulino e la fatica del mugnaio nelle carte della valle, dalla \(["piena", "neve", "secca", "guerra"][p]) alla", t: t), tl(["mietitura del grano", "festa del ponte", "prima neve", "fiera di maggio"][p], t: t + 15)]
            lines += filler(p + 30, from: t + 45, count: 14)
            pages.append(lines)
        }
        XCTAssertEqual(headings(pages).count, 4, "\(headings(pages))")
    }
    /// Titoli veri di due righe uno sotto l'altro: il paragrafo e il suo primo sottoparagrafo.
    func test_G6_titoloEsottotitolo() {
        var pages: [[PdfTextLine]] = []
        for p in 0..<4 {
            var lines = filler(p, count: 6)
            let t = 100.0 + 6 * 15 + 15
            lines += [tl("\(p + 1). La ruota del vecchio mulino e la fatica del mugnaio nelle carte della valle, dalla \(["piena", "neve", "secca", "guerra"][p]) alla", t: t), tl(["mietitura del grano", "festa del ponte", "prima neve", "fiera di maggio"][p], t: t + 15)]
            lines += [tl("\(p + 1).1. La farina e il pane nelle case dei contadini della valle alta, dal \(["registro", "quaderno", "diario", "libro"][p]) del custode alla", t: t + 42), tl(["memoria di oggi", "voce dei vecchi", "carta del comune", "lettera del parroco"][p], t: t + 57)]
            lines += filler(p + 30, from: t + 87, count: 12)
            pages.append(lines)
        }
        XCTAssertEqual(headings(pages).count, 8, "\(headings(pages))")
    }

    // MARK: fusione

    private func hl(_ text: String, x0: Double, x1: Double, yTop: Double) -> LineSummary {
        LineSummary(text: text, fontSize: 13.6, bold: true, italic: false, color: "#000000", x0: x0, x1: x1, yTop: yTop, yBottom: yTop - 18, width: x1 - x0, height: 18, spans: [])
    }
    private func fused(_ a: LineSummary, _ b: LineSummary, bodyRight: Double) -> Int {
        let text = (0..<4).map { k in LineSummary(text: "Il mugnaio ripara la ruota del vecchio mulino", fontSize: 11, bold: false, italic: false, color: "#000000", x0: 60, x1: bodyRight, yTop: 500 - Double(k) * 14,
                                                  yBottom: 489 - Double(k) * 14, width: bodyRight - 60, height: 11, spans: []) }
        let out = consolidateAdjacentHeadings([.heading(a, level: 2), .heading(b, level: 2), .run(.body, text)], Profile(bodySize: 11, bodyColor: "#000000", isRivistaDpc: false))
        return out.filter { if case .heading = $0 { return true } else { return false } }.count
    }
    /// Un titolo che riempie quasi la riga e sotto, più staccato (1,44), un altro titolo dello stesso stile.
    func test_H3_titoloPienoEpoiUnAltro() {
        XCTAssertEqual(fused(hl("IL MULINO DELLA VALLE E LE CHIUSE DEL CANALE GRANDE", x0: 60, x1: 455, yTop: 700), hl("Considerazioni introduttive", x0: 60, x1: 260, yTop: 674), bodyRight: 500), 2)
    }
}
