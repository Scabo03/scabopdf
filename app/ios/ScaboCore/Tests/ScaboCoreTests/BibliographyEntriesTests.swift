//
//  BibliographyEntriesTests.swift
//  ScaboCoreTests
//
//  La bibliografia voce per voce e il suo salto (`BibliographyEntries.swift`, giro 7 del banco di finanza). Autori e opere inventati.
//

import XCTest
@testable import ScaboCore

final class BibliographyEntriesTests: XCTestCase {

    private let W = 600.0, H = 800.0

    private func line(_ text: String, x: Double, t: Double, size: Double = 10, bold: Bool = false, right: Double? = nil) -> PdfTextLine {
        let box = BBox(x: x, y: H - t - size, width: (right ?? min(550, x + Double(text.count) * size * 0.5)) - x, height: size)
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: bold, italic: false, color: "#000000", bbox: box)], bbox: box)
    }
    private func body(_ page: Int, from t: Double = 100, count: Int = 20) -> [PdfTextLine] {
        let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo"], what = ["ripara la ruota", "conta le reti", "apre la chiusa", "raccoglie le noci"]
        return (0..<count).map { k in
            let n = page * 20 + k
            return line("\(who[n % 5]) \(what[n % 4]) del paese numero \(n) prima che il sole tramonti dietro il monte", x: 50, t: t + Double(k) * 14, right: 550)
        }
    }
    private let authors = ["Bianchi A.", "Conti B.", "Delfini C.", "Esposito D.", "Ferrari E.", "Galli F.", "Longo G.", "Marini H.", "Neri I.", "Oliva L."]
    /// Una voce col rientro sporgente: due righe.
    private func entry(_ k: Int, t: Double, x: Double = 50) -> [PdfTextLine] {
        [line("\(authors[k % 10]) (\(1950 + k)), La lunga storia dei campi e delle acque della valle", x: x, t: t, right: 550), line("raccontata dai mugnai, Il Mulino Vecchio.", x: x + 20, t: t + 13)]
    }
    private func document(_ pages: [[PdfTextLine]]) -> ScabopdfDocument {
        let ex = PdfExtraction(version: 2, pageCount: pages.count,
                               pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: W, height: H, lines: $0.element) })
        return bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: "prova.pdf"), ex).document
    }
    private func entries(_ pages: [[PdfTextLine]]) -> [String] { buildBaseSegments(document(pages)).filter { $0.role == "LETTERATURA" }.map(\.text) }
    private func letters(_ s: String) -> [Character: Int] { Dictionary(s.filter { $0.isLetter || $0.isNumber }.map { ($0, 1) }, uniquingKeysWith: +) }
    private let title = "Riferimenti bibliografici"

    /// Ogni voce è un elemento; la voce a cavallo di due pagine torna intera; il testo prima e dopo resta com'era, e nessuna lettera si perde.
    func test_ogniVoceEUnElemento() {
        let first = [line(title, x: 50, t: 100, size: 14, bold: true)] + (0..<8).flatMap { entry($0, t: 140 + Double($0) * 34) } + [entry(8, t: 420)[0]]
        let second = [entry(8, t: 90)[1]].map { l in var q = l; q.spans[0].bbox.y = H - 100; q.bbox.y = H - 100; return q } + entry(9, t: 120)
            + [line("Appendice", x: 50, t: 200, size: 14, bold: true)] + body(5, from: 240, count: 10)
        let pages = [body(0), body(1), first, second]
        let found = entries(pages)
        XCTAssertEqual(found.count, 10)
        XCTAssertEqual(found[8], "Neri I. (1958), La lunga storia dei campi e delle acque della valle raccontata dai mugnai, Il Mulino Vecchio.")
        let doc = document(pages)
        XCTAssertTrue(doc.structure.contains { $0.type.rawValue.hasPrefix("HEADING") && $0.text == "Appendice" })
        XCTAssertEqual(letters(doc.structure.compactMap(\.text).joined()), letters(pages.flatMap { $0 }.flatMap(\.spans).map(\.text).joined()))
    }

    /// Senza rientro: decide lo stacco fra le voci.
    func test_senzaRientro_decideLoStacco() {
        let list = [line(title, x: 50, t: 100, size: 14, bold: true)] + (0..<7).flatMap { k -> [PdfTextLine] in
            let e = entry(k, t: 140 + Double(k) * 40)
            return [e[0], line("raccontata dai mugnai, Il Mulino Vecchio.", x: 50, t: 153 + Double(k) * 40)]
        }
        XCTAssertEqual(entries([body(0), body(1), list]).count, 7)
    }

    /// L'anno da solo a capo, la virgola staccata dal PDF e il numero a margine stanno con la loro voce.
    func test_iPezziStaccati_stannoConLaLoroVoce() {
        var list = [line(title, x: 50, t: 100, size: 14, bold: true)] + (0..<7).flatMap { entry($0, t: 140 + Double($0) * 34) }
        let t = 140 + 7 * 34.0
        list += [line("Pini M., Il lago", x: 50, t: t, right: 130), line(",", x: 132, t: t), line("in Rivista delle acque, Torre del Lago,", x: 140, t: t, right: 550),
                 line("1993.", x: 70, t: t + 13), line("[8]", x: 575, t: t, size: 8, right: 590)]
        XCTAssertEqual(entries([body(0), body(1), list]).last, "Pini M., Il lago, in Rivista delle acque, Torre del Lago, 1993. [8]")
    }

    /// La sezione finisce dove finiscono le voci, anche senza un titolo che la chiuda; una nota al piede resta una nota.
    func test_laFineDelleVoci() {
        let list = [line(title, x: 50, t: 100, size: 14, bold: true)] + (0..<7).flatMap { entry($0, t: 140 + Double($0) * 34) }
        let tables = (0..<12).map { k -> PdfTextLine in
            let x = 60 + Double(k % 3) * 160
            return line("Mulino \(k) ruota pala canale", x: x, t: 120 + Double(k / 3) * 20, right: x + 140)
        }
        XCTAssertEqual(entries([body(0), body(1), list, tables]).count, 7)
    }

    /// Una bibliografia scritta come un discorso, poche voci, o un elenco senza date: tutto resta com'era.
    func test_leGuardie() {
        func section(_ lines: [PdfTextLine]) -> [[PdfTextLine]] { [body(0), body(1), [line(title, x: 50, t: 100, size: 14, bold: true)] + lines] }
        XCTAssertTrue(entries(section((0..<4).flatMap { entry($0, t: 140 + Double($0) * 34) })).isEmpty, "quattro voci")
        let talk = (0..<9).map { k in
            line("(Torre 19\(50 + k)); B. Conti, Le acque della valle (Lago 19\(60 + k)); C. Delfini, Il mulino", x: k % 2 == 0 ? 50 : 70, t: 140 + Double(k) * 14, right: 550)
        }
        XCTAssertTrue(entries(section(talk)).isEmpty, "un discorso")
        let plain = (0..<9).flatMap { k -> [PdfTextLine] in
            let t = 140 + Double(k) * 34
            return [line("\(authors[k]) ripara la ruota del mulino e poi riposa a lungo sotto il noce", x: 50, t: t, right: 550), line("del cortile grande.", x: 70, t: t + 13)]
        }
        XCTAssertTrue(entries(section(plain)).isEmpty, "senza date")
        XCTAssertTrue(entries([body(0), body(1), (0..<8).flatMap { entry($0, t: 140 + Double($0) * 34) }]).isEmpty, "senza il titolo della sezione")
    }

    // MARK: Il salto

    private func segment(_ id: Int, _ role: String) -> ContentSegment {
        ContentSegment(id: "s\(id)", role: role, text: "Testo \(id)", lengthCategory: "", acousticIntro: "", sourcePage: 1)
    }

    func test_saltaLaBibliografia() {
        func some(_ n: Int) -> [String] { Array(repeating: "LETTERATURA", count: n) }
        var roles: [String] = ["BODY", "HEADING_1"]
        roles += some(3); roles.append("NOTE"); roles += some(4)
        roles += ["HEADING_1", "BODY"]; roles += some(4); roles.append("BODY")
        let model = ReadingSpeechModel(segments: roles.enumerated().map { segment($0.offset, $0.element) })
        XCTAssertEqual(model.bibliographies, [ReadingBibliography(first: 2, last: 9, count: 7)], "un'etichetta in mezzo non la spezza; quattro voci non bastano")
        for i in 2...9 { XCTAssertEqual(model.bibliographyActions(forIndex: i), [.skipBibliography(target: 10)]) }
        for i in [0, 1, 10, 11, 12, 16] { XCTAssertEqual(model.bibliographyActions(forIndex: i), []) }
        XCTAssertEqual(model.value(forIndex: 2), "prima di 7 voci di bibliografia")
        XCTAssertNil(model.value(forIndex: 3))
        XCTAssertEqual(ReadingAction.skipBibliography(target: 10).name, "Salta la bibliografia")
        // In fondo al libro non c'è dove saltare: resta il numero delle voci.
        let end = ReadingSpeechModel(segments: (0..<6).map { segment($0, "LETTERATURA") })
        XCTAssertEqual(end.bibliographyActions(forIndex: 0), [])
        XCTAssertEqual(end.value(forIndex: 0), "prima di 6 voci di bibliografia")
    }

    // ── Dalla revisione del 28 dicembre 2026 ──

    private func head(_ s: String, t: Double = 60, size: Double = 14) -> PdfTextLine { line(s, x: 50, t: t, size: size, bold: true) }
    private func list(_ ks: Range<Int>, t: Double, step: Double = 30, x: Double = 50) -> [PdfTextLine] { ks.enumerated().flatMap { j, k in entry(k, t: t + Double(j) * step, x: x) } }
    private func startsWithAuthor(_ s: String) -> Bool { authors.contains { s.hasPrefix($0) } }

    /// L'autore in maiuscoletto: di lettere piccole ce n'è di più, ma la riga è la testa di una voce, non una nota.
    func test_autoreInMaiuscoletto() {
        var page = [head(title)] + list(0..<9, t: 100)
        let y = page[7].bbox.y
        page[7] = PdfTextLine(spans: [PdfSpan(text: "E", fontSize: 10, bold: false, italic: false, color: "#000000", bbox: BBox(x: 50, y: y, width: 6, height: 10)),
                                      PdfSpan(text: "SPOSITO DELLA TORRE GRANDE E DEL MOLINO VECCHIO, 1953", fontSize: 7.5, bold: false, italic: false, color: "#000000", bbox: BBox(x: 56, y: y, width: 494, height: 7.5))],
                              bbox: BBox(x: 50, y: y, width: 500, height: 10))
        let found = entries([body(0), body(1), page])
        XCTAssertEqual(found.count, 9)
        XCTAssertTrue(found[3].hasPrefix("ESPOSITO DELLA TORRE"), found[3])
    }

    /// Una nota lunga in fondo alla pagina del titolo non decide la taglia delle voci, e non diventa una voce.
    func test_laNotaLungaSottoLeVoci() {
        let foot = (0..<14).map { line("e perciò la diga nuova fu alzata di due palmi, come aveva chiesto il sindaco del paese nella lettera \($0)", x: 50, t: 480 + Double($0) * 11, size: 9, right: 550) }
        let found = entries([body(0), body(1), [head(title)] + list(0..<6, t: 100) + foot, list(6..<20, t: 60)])
        XCTAssertEqual(found.count, 20)
        XCTAssertFalse(found.contains { $0.contains("diga nuova") })
    }

    /// Voci quasi tutte di una riga, staccate: il passo più frequente è lo stacco. E la riga corta di una voce che va a capo non la chiude.
    func test_vociDiUnaRigaConLoStacco() {
        var t = 100.0, page = [head(title)]
        for k in 0..<14 {
            page.append(line("\(authors[k % 10]) (\(1950 + k)), Il lago e la valle \(k), Torre del Lago, pp. \(k)-\(k + 9).", x: 50, t: t, right: k % 3 == 0 ? 440 : 520))
            if k % 3 == 0 { t += 13; page.append(line("Ristampa del molo.", x: 50, t: t)) }
            t += 20
        }
        let found = entries([body(0), body(1), page])
        XCTAssertEqual(found.count, 14)
        XCTAssertTrue(found.allSatisfy(startsWithAuthor))
    }

    /// Dopo una pagina bianca vengono la nota di stampa e gli altri titoli dell'editore: non sono voci.
    func test_laPaginaBiancaChiude() {
        let others = (0..<16).map { k in line("\(k + 1). \(authors[k % 10]), Altri libri della valle e del molo di Torre del Lago, \(1970 + k), nella collana del Mulino.", x: 50, t: 100 + Double(k) * 24, right: 540) }
        let found = entries([body(0), body(1), [head(title)] + list(0..<9, t: 100), [], others])
        XCTAssertEqual(found.count, 9)
        XCTAssertFalse(found.contains { $0.contains("Altri libri") })
    }

    /// Due colonne, e nell'ultima pagina la destra è corta: ogni voce resta nella sua colonna.
    func test_dueColonne_ultimaPaginaCorta() {
        func column(_ ks: Range<Int>, x: Double, t: Double) -> [PdfTextLine] {
            ks.enumerated().flatMap { j, k -> [PdfTextLine] in
                [line("\(authors[k % 10]) (\(1950 + k)), I campi della valle", x: x, t: t + Double(j) * 27, right: x + 230), line("raccontati dal mugnaio \(k), Il Mulino.", x: x + 20, t: t + 13 + Double(j) * 27, right: x + 180)]
            }
        }
        let first = [head(title)] + column(0..<20, x: 50, t: 100) + column(20..<40, x: 320, t: 100), last = column(40..<62, x: 50, t: 60) + column(62..<66, x: 320, t: 60)
        let found = entries([body(0), body(1), first, last])
        XCTAssertEqual(found.count, 66)
        for (k, e) in found.enumerated() { XCTAssertTrue(e.hasPrefix("\(authors[k % 10]) (\(1950 + k))") && e.hasSuffix("mugnaio \(k), Il Mulino."), e) }
    }

    /// Il capitolo dopo, alla stessa taglia e con un titolo che non si riconosce, non finisce nell'ultima voce.
    func test_laProsaDopoLeVoci() {
        func prose(_ p: Int) -> [PdfTextLine] {
            (0..<8).flatMap { k -> [PdfTextLine] in
                let t = 100 + Double(k) * 60
                return [line("Nel \(1800 + p * 8 + k) il paese contava trecento mugnai, e ognuno aveva la sua ruota e la sua chiusa,", x: 65, t: t, right: 550),
                        line("che si passavano di padre in figlio insieme ai debiti e alle noci del cortile, finché la grande", x: 50, t: t + 13, right: 550),
                        line("piena non mise fine a tutto quanto, e la valle rimase muta per molti anni ancora.", x: 50, t: t + 26, right: 500)]
            }
        }
        let pages = [body(0), body(1), [head(title)] + list(0..<16, t: 100), [line("CAPITOLO SECONDO", x: 250, t: 60)] + prose(1), prose(2), prose(3)]
        XCTAssertFalse(entries(pages).contains { $0.contains("trecento mugnai") })
        let read = document(pages).structure.compactMap(\.text)
        XCTAssertLessThan(read.firstIndex { $0.contains("CAPITOLO SECONDO") }!, read.firstIndex { $0.contains("trecento mugnai") }!)
    }

    /// «Letteratura» è anche il titolo di un capitolo; e «riferimenti.» in minuscolo è la fine di un capoverso.
    func test_titoliCheNonLoSono() {
        let study = (0..<9).flatMap { k -> [PdfTextLine] in
            let t = 100 + Double(k) * 50
            return [line("Il lavoro di \(authors[k]) (\(1990 + k)) mostra che le ruote del mulino girano più piano quando", x: 50, t: t, right: 550),
                    line("il fiume è in secca, e che i mugnai perdono per questo una parte del raccolto di ogni estate.", x: 50, t: t + 13, right: 520)]
        }
        XCTAssertEqual(entries([body(0), body(1), [head("2. Letteratura")] + study, [head("3. I dati")] + body(6)]), [])
        XCTAssertEqual(entries([body(0), body(1), body(2, from: 60, count: 2) + [line("riferimenti.", x: 50, t: 88)] + study, body(4)]), [])
        XCTAssertEqual(entries([body(0), body(1), [head("Letteratura citata")] + list(0..<9, t: 100)]).count, 9)
    }

    /// Il numero della voce stampato a sinistra, in una riga sua, si legge in testa alla voce.
    func test_ilNumeroASinistra() {
        for mark in ["[%d]", "%d."] {
            let page = [head(title)] + (0..<10).flatMap { k -> [PdfTextLine] in
                let t = 100 + Double(k) * 34
                return [line(String(format: mark, k + 1), x: 50, t: t, right: 62), line("\(authors[k]), La lunga storia dei campi e delle acque della valle, vol. \(k)", x: 90, t: t, right: 550),
                        line("raccontata dai mugnai, Il Mulino Vecchio, \(1950 + k).", x: 90, t: t + 13, right: 540)]
            }
            let found = entries([body(0), body(1), page])
            XCTAssertEqual(found.count, 10, mark)
            for (k, e) in found.enumerated() { XCTAssertTrue(e.hasPrefix(String(format: mark, k + 1) + " " + authors[k]), e) }
        }
    }

    /// Le pagine pari e dispari hanno margini diversi: poche voci di una riga nell'ultima restano voci.
    func test_marginiAlternati() {
        let few = (20..<24).map { k in line("\(authors[k % 10]) (\(1950 + k)), Il lago e la valle, Torre del Lago.", x: 90, t: 60 + Double(k - 20) * 15, right: 360) }
        XCTAssertEqual(entries([body(0), body(1), [head(title)] + list(0..<20, t: 100), few]).count, 24)
    }

    /// Un'etichetta in grassetto, sotto il titolo o a metà, non spegne le voci.
    func test_leEtichetteInGrassetto() {
        let page = [head(title), line("Manuali", x: 50, t: 90, bold: true)] + list(0..<9, t: 103, step: 26) + [line("Monografie", x: 50, t: 350, bold: true)] + list(9..<18, t: 363, step: 26)
        let found = entries([body(0), body(1), page])
        XCTAssertEqual(found.count, 18)
        XCTAssertTrue(found.allSatisfy(startsWithAuthor))
    }

    /// Le note della pagina in mezzo alle voci non spezzano la bibliografia; e sulla prima voce si sentono sia il risultato della ricerca sia quante sono.
    func test_leNoteInMezzo_eIlValoreConLaRicerca() {
        func seg(_ i: Int, _ role: String) -> ContentSegment { ContentSegment(id: "s\(i)", role: role, text: "Testo \(i)", lengthCategory: "", acousticIntro: "", sourcePage: 1) }
        let roles = Array(repeating: "LETTERATURA", count: 7) + ["NOTE"] + Array(repeating: "NOTE_CONTINUATION", count: 4) + Array(repeating: "LETTERATURA", count: 9) + ["HEADING_1", "BODY"]
        let model = ReadingSpeechModel(segments: roles.enumerated().map { seg($0.offset, $0.element) })
        XCTAssertEqual(model.bibliographies.map { [$0.first, $0.last, $0.count] }, [[0, 20, 16]])
        let spread = Array(repeating: "LETTERATURA", count: 7) + ["BODY", "BODY", "BODY"] + Array(repeating: "LETTERATURA", count: 9)
        XCTAssertEqual(ReadingSpeechModel(segments: spread.enumerated().map { seg($0.offset, $0.element) }).bibliographies.count, 2)
        let search = BookSearchCorpus(segments: model.segments).search("Testo 0")
        let value = model.value(forIndex: 0, search: search)
        XCTAssertTrue(value?.hasSuffix(", prima di 16 voci di bibliografia") == true && value?.contains("risultato") == true, value ?? "niente")
    }
}
