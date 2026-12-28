//
//  RevisedTextTests.swift
//  ScaboCoreTests
//
//  Il testo barrato fra i suoi due avvisi (`RevisedText.swift`, decisione 57), il testo chiaro che si vede, e le note della seconda colonna: giro 3 del banco
//  di finanza. Testi inventati.
//

import XCTest
@testable import ScaboCore

final class RevisedTextTests: XCTestCase {

    private func span(_ text: String, struck: Bool = false, size: Double = 11, color: String = "#000000", background: String? = nil, x: Double = 50, y: Double = 600) -> PdfSpan {
        PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: color, bbox: BBox(x: x, y: y, width: Double(text.count) * size * 0.45, height: size),
                background: background, struck: struck ? true : nil)
    }
    private func line(_ spans: [PdfSpan]) -> PdfTextLine {
        let x0 = spans.map(\.bbox.x).min()!, x1 = spans.map { $0.bbox.x + $0.bbox.width }.max()!
        return PdfTextLine(spans: spans, bbox: BBox(x: x0, y: spans[0].bbox.y, width: x1 - x0, height: spans[0].bbox.height))
    }
    private func spoken(_ lines: [[PdfSpan]]) -> String { spokenRevisions(joinLines(lines.map { summarizeLine(line($0)).text })) }

    func test_dentroUnaFrase_fraIDueAvvisi() {
        XCTAssertEqual(spoken([[span("Il mulino "), span("vecchio ", struck: true), span("nuovo macina il grano.")]]),
                       "Il mulino, inizio testo barrato, vecchio, fine testo barrato, nuovo macina il grano.")
        // La punteggiatura dopo resta attaccata; quella prima basta come pausa.
        XCTAssertEqual(spoken([[span("Il grano, "), span("l'orzo", struck: true), span(".")]]), "Il grano, inizio testo barrato, l'orzo, fine testo barrato.")
        XCTAssertEqual(spoken([[span("Il mulino.")]]), "Il mulino.")
    }

    /// Un tratto su più righe ha un avviso solo prima e uno solo dopo, e la parola spezzata torna intera.
    func test_suPiuRighe_unAvvisoSolo() {
        XCTAssertEqual(spoken([[span("Il mulino "), span("che stava sul fiu-", struck: true)], [span("me grande", struck: true), span(" macina.")]]),
                       "Il mulino, inizio testo barrato, che stava sul fiume grande, fine testo barrato, macina.")
        XCTAssertEqual(spoken([[span("Una riga intera", struck: true)], [span("e la seconda", struck: true)]]), "Inizio testo barrato, Una riga intera e la seconda, fine testo barrato")
        // Lo spazio fra due tratti non li divide; un segno da solo non si annuncia.
        XCTAssertEqual(spoken([[span("uno", struck: true), span(" "), span("due", struck: true)]]), "Inizio testo barrato, uno due, fine testo barrato")
        XCTAssertEqual(spoken([[span("Il mulino "), span("–", struck: true), span(" macina.")]]), "Il mulino – macina.")
    }

    private func body(_ id: String, _ text: String) -> ContentSegment { ContentSegment(id: id, role: "BODY", text: text, lengthCategory: "", acousticIntro: "", sourcePage: 3) }

    /// Una frase intera barrata sta in un blocco suo; un tratto dentro una frase resta dov'è.
    func test_iBlocchi() {
        let out = separatingRevisions([body("a", "Il mulino macina. Inizio testo barrato, La ruota gira. fine testo barrato, La farina è pronta."),
                                        body("b", "Il mulino, inizio testo barrato, vecchio, fine testo barrato, nuovo macina."), body("c", "Le reti asciugano.")])
        XCTAssertEqual(out.map(\.text), ["Il mulino macina.", "Inizio testo barrato, La ruota gira. fine testo barrato.", "La farina è pronta.",
                                         "Il mulino, inizio testo barrato, vecchio, fine testo barrato, nuovo macina.", "Le reti asciugano."])
        XCTAssertEqual(Set(out.map(\.id)).count, out.count)
        XCTAssertEqual(out.first?.id, "a")
        XCTAssertTrue(out.allSatisfy { $0.sourcePage == 3 && $0.role == "BODY" })
    }

    /// Un tratto diviso fra due elementi: ognuno ha i suoi avvisi. Senza barrato non cambia niente.
    func test_ilTrattoDivisoFraDueElementi() {
        let out = separatingRevisions([body("a", "La ruota, inizio testo barrato, gira piano lungo il fiume"), body("b", "e la farina scende, fine testo barrato, ogni giorno.")])
        XCTAssertEqual(out.map(\.text), ["La ruota, inizio testo barrato, gira piano lungo il fiume, fine testo barrato",
                                         "Inizio testo barrato, e la farina scende, fine testo barrato, ogni giorno."])
        // Se le parole dell'avviso sono del libro, senza la fine, il testo dopo non diventa barrato.
        let quoted = [body("a", "Il manuale scrive inizio testo barrato per dirlo."), body("b", "Il mulino macina."), body("c", "La ruota, inizio testo barrato, gira, fine testo barrato, piano.")]
        XCTAssertEqual(separatingRevisions(quoted).map(\.text), quoted.map(\.text))
        let plain = [body("a", "Le reti."), body("b", "Il pozzo.")]
        XCTAssertEqual(separatingRevisions(plain), plain)
    }

    // ── Dalla revisione del 28 dicembre 2026 ──

    /// Il numero del comma da solo prima del tratto si legge con lui; e un avviso ricucito in mezzo a una frase non ha la maiuscola.
    func test_ilNumeroDelComma_eLAvvisoInMezzoAllaFrase() {
        XCTAssertEqual(separatingRevisions([body("a", "2. Inizio testo barrato, La ruota gira. fine testo barrato. La farina è pronta.")]).map(\.text),
                       ["2. Inizio testo barrato, La ruota gira. fine testo barrato.", "La farina è pronta."])
        for label in ["b-bis)", "c.1)", "1.1.", "A)", "2-quinquiesdecies.", "3 ter."] {
            XCTAssertEqual(separatingRevisions([body("a", "\(label) Inizio testo barrato, La ruota gira. fine testo barrato.")]).map(\.text),
                           ["\(label) Inizio testo barrato, La ruota gira. fine testo barrato."], label)
        }
        XCTAssertEqual(separatingRevisions([body("a", "Il mulino della valle Inizio testo barrato, vecchio, fine testo barrato, macina.")]).map(\.text),
                       ["Il mulino della valle, inizio testo barrato, vecchio, fine testo barrato, macina."])
    }

    /// Una nota lunga divisa in pezzi: ogni pezzo barrato ha i suoi avvisi, anche quelli in mezzo; le altre note non cambiano.
    func test_iPezziDiUnaNotaLunga() {
        func note(_ id: String, _ text: String, _ role: String = "NOTE_CONTINUATION") -> ContentSegment { ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: 3) }
        let out = balancingRevisionNotes([note("n1#0", "La nota dice, inizio testo barrato, che la ruota gira.", "NOTE"), note("n1#1", "La farina scende."), note("n1#2", "Il forno è caldo, fine testo barrato, e basta."),
                                        note("n2", "Un'altra nota.", "NOTE")])
        XCTAssertEqual(out.map(\.text), ["La nota dice, inizio testo barrato, che la ruota gira. fine testo barrato", "Inizio testo barrato, La farina scende. fine testo barrato",
                                         "Inizio testo barrato, Il forno è caldo, fine testo barrato, e basta.", "Un'altra nota."])
    }

    /// Gli avvisi non sono parole del libro: l'impronta di un segnalibro è la stessa con e senza.
    func test_lImprontaNonContaGliAvvisi() {
        let plain = "Il mulino vecchio nuovo macina.", marked = "Il mulino, inizio testo barrato, vecchio, fine testo barrato, nuovo macina."
        XCTAssertEqual(TextFingerprint.normalize(marked), TextFingerprint.normalize(plain))
        XCTAssertEqual(String(TextFingerprint.normalizeWithWordMap(marked).chars), String(TextFingerprint.normalizeWithWordMap(plain).chars))
        XCTAssertEqual(withoutRevisionNotices("Il mulino."), "Il mulino.")
        let capital = "Fine testo barrato, disse il mugnaio."
        XCTAssertEqual(TextFingerprint.normalize(capital), String(TextFingerprint.normalizeWithWordMap(capital).chars), "le due impronte vanno insieme")
    }

    /// Il documento intero: gli avvisi arrivano nella lettura, e nessuna lettera del libro si perde.
    func test_nellaLettura() {
        let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo"]
        func page(_ p: Int, struck: Bool) -> PdfPageExtraction {
            let lines = (0..<20).map { k -> PdfTextLine in
                let y = 700 - Double(k) * 14, a = "\(who[(p * 20 + k) % 5]) ripara la ruota numero \(p * 20 + k) "
                return line([span(a, y: y), span("vecchia e stanca ", struck: struck && k == 5, x: 300, y: y), span("prima dell'alba.", x: 400, y: y)])
            }
            return PdfPageExtraction(pageIndex: p, width: 600, height: 800, lines: lines)
        }
        let ex = PdfExtraction(version: 2, pageCount: 2, pages: [page(0, struck: true), page(1, struck: false)])
        let segs = granularizeBody(buildLayout(bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: "prova.pdf"), ex).document, .continuous))
        let all = segs.map(\.text).joined(separator: " ")
        XCTAssertEqual(all.components(separatedBy: "inizio testo barrato, vecchia e stanca, fine testo barrato").count, 2)
        XCTAssertFalse(all.contains("\u{E0F1}") || all.contains("\u{E0F2}"))
        XCTAssertTrue(all.contains("numero 39"))
    }

    // MARK: Il testo chiaro

    /// Bianco su un fondo scuro si legge; senza sapere il fondo, o su un fondo chiaro, no.
    func test_ilTestoChiaro_siLeggeSeIlFondoLoFaVedere() {
        func read(_ background: String?) -> Bool { !isInvisibleLine(summarizeLine(line([span("Il titolo in alto", color: "#FFFFFF", background: background)])), lightTextOnDarkDocument: false) }
        XCTAssertTrue(read("#003366"))
        XCTAssertFalse(read(nil))
        XCTAssertFalse(read("#FAFAFA"))
    }

    // MARK: La seconda colonna

    /// Una riga sotto una colonna di testo non è una glossa, anche se la colonna stimata è l'altra; una scritta a margine sì.
    func test_leNoteDellAltraColonna_nonSonoGlosse() {
        let left = Array(repeating: 40.0, count: 20), right = Array(repeating: 260.0, count: 20)
        let note = summarizeLine(line([span("Una nota sotto la colonna di sinistra", size: 7, x: 40)]))
        XCTAssertTrue(standsInTextColumn(note, left, right))
        let margin = summarizeLine(line([span("a margine", size: 7, x: 2)]))
        XCTAssertFalse(standsInTextColumn(margin, left, right))
        XCTAssertFalse(standsInTextColumn(note, Array(left.prefix(4)), Array(right.prefix(4))))
    }

    /// Due colonne, e nella destra una riga corta che sembra più piccola: nel testo di un PDF è una nota; in una pagina letta da una scansione resta com'era,
    /// perché lì di solito è la fine di un capoverso.
    func test_laRigaPiccolaDellAltraColonna_nelleScansioni() {
        func roles(_ recognized: Bool?) -> [SemanticCategory] {
            var lines: [PdfTextLine] = []
            for k in 0..<30 {
                lines.append(line([span("Il mugnaio ripara la ruota numero \(k) del mulino vecchio", x: 40, y: 740 - Double(k) * 14)]))
                if k < 14 || k > 16 { lines.append(line([span("Il pastore conta le reti numero \(k) stese sul molo lungo", x: 340, y: 740 - Double(k) * 14)])) }
            }
            lines.append(line([span("della valle.", size: 8, x: 340, y: 740 - 15 * 14)]))
            let ex = PdfExtraction(version: 2, pageCount: 1, pages: [PdfPageExtraction(pageIndex: 0, width: 640, height: 800, lines: lines, recognized: recognized)])
            return buildDocumentFromPdf(ex, sourceName: "prova.pdf").structure.filter { $0.text?.contains("della valle.") == true }.map(\.type)
        }
        XCTAssertEqual(roles(nil), [.NOTE])
        XCTAssertEqual(roles(true), [.MARGINAL_GLOSS])
    }
}

/// Il testo aggiunto (decisione 58): si riconosce solo accanto a del testo barrato, e si dice come quello.
final class AddedTextTests: XCTestCase {

    private func span(_ text: String, struck: Bool = false, color: String = "#000000", size: Double = 10, y: Double = 600) -> PdfSpan {
        PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: color, bbox: BBox(x: 50, y: y, width: Double(text.count) * size * 0.45, height: size), struck: struck ? true : nil)
    }
    private let red = "#C00000"
    private func page(_ i: Int, _ lines: [[(String, Bool, String)]]) -> PdfPageExtraction {
        PdfPageExtraction(pageIndex: i, width: 600, height: 800, lines: lines.enumerated().map { k, spans in
            let y = 700 - Double(k) * 12
            return PdfTextLine(spans: spans.map { span($0.0, struck: $0.1, color: $0.2, y: y) }, bbox: BBox(x: 50, y: y, width: 400, height: 10))
        })
    }
    private func extraction(_ pages: [PdfPageExtraction]) -> PdfExtraction { PdfExtraction(version: 2, pageCount: pages.count, pages: pages) }
    private let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo"]
    private func plain(_ n: Int, from k: Int = 0) -> [[(String, Bool, String)]] {
        (k..<(k + n)).map { [("\(who[$0 % 5]) ripara la ruota numero \($0) prima dell'alba.", false, "#000000")] }
    }
    /// Una pagina di confronto: due posti dove il nuovo segue il tolto, un articolo tutto nuovo col suo titolo.
    private var compared: PdfPageExtraction {
        page(1, plain(8) + [[("Il mulino ", false, "#000000"), ("vecchio ", true, "#000000"), ("nuovo ", false, red), ("macina il grano.", false, "#000000")],
                            [("La chiusa ", false, "#000000"), ("resta aperta", true, "#000000"), (" si chiude al tramonto", false, red), (".", false, "#000000")],
                            [("Art. 12-bis – La ruota", false, red)], [("della valle", false, red)], [("1. La ruota gira piano.", false, red)]] + plain(6, from: 20))
    }
    private func read(_ e: PdfExtraction) -> [ContentSegment] {
        let marked = markingAddedText(e)
        return granularizeBody(buildLayout(bindAndPlaceNotes(buildDocumentFromPdf(marked, sourceName: "prova.pdf"), marked).document, .continuous))
    }

    func test_ilNuovoAccantoAlTolto_siDice() {
        let e = extraction([page(0, plain(20)), compared, page(2, plain(20, from: 40))])
        let all = read(e).map(\.text).joined(separator: " | ")
        XCTAssertTrue(all.contains("Il mulino, inizio testo barrato, vecchio, fine testo barrato, inizio testo aggiunto, nuovo, fine testo aggiunto, macina il grano."), all)
        XCTAssertTrue(all.contains("inizio testo aggiunto, si chiude al tramonto, fine testo aggiunto."), all)
        XCTAssertFalse(all.contains { "\u{E0F1}\u{E0F2}\u{E0F3}\u{E0F4}".contains($0) })
        XCTAssertEqual(all.components(separatedBy: "numero 45 ").count, 2, "le altre pagine non cambiano")
    }

    /// Un blocco tutto nuovo porta i due avvisi, in un elemento suo; «Art. N» tutto rosso resta un titolo, le altre righe rosse no.
    func test_unBloccoIntero_eIlTitoloDiUnArticoloNuovo() {
        let segs = read(extraction([page(0, plain(20)), compared]))
        let titles = segs.filter { $0.role.hasPrefix("HEADING") }.map(\.text)
        XCTAssertEqual(titles, ["Inizio testo aggiunto, Art. 12-bis – La ruota della valle, fine testo aggiunto"])
        XCTAssertTrue(segs.contains { $0.role == "BODY" && $0.text == "Inizio testo aggiunto, 1. La ruota gira piano. fine testo aggiunto." }, segs.map(\.text).joined(separator: " | "))
    }

    /// Senza testo barrato il rosso resta enfasi; col barrato, un colore che gli sta accanto per caso non dice «aggiunto».
    func test_negliAltriDocumenti_ilRossoRestaEnfasi() {
        let onlyRed = extraction([page(0, plain(12) + [[("Il mulino ", false, "#000000"), ("nuovo ", false, red), ("macina.", false, "#000000")]])])
        XCTAssertEqual(markingAddedText(onlyRed), onlyRed)
        // Sette collegamenti blu, due dei quali capitano dopo un tratto barrato.
        let struckThenPlain: [[(String, Bool, String)]] = (0..<8).map { [("La riva \($0) ", false, "#000000"), ("alta ", true, "#000000"), ("bassa", false, $0 < 2 ? "#0000FF" : "#000000")] }
        let elsewhere: [[(String, Bool, String)]] = (0..<5).map { [("Il ponte \($0) è nel ", false, "#000000"), ("registro della valle", false, "#0000FF"), (" coi mulini.", false, "#000000")] }
        let links = extraction([page(0, plain(8) + struckThenPlain + elsewhere)])
        XCTAssertEqual(markingAddedText(links), links)
    }

    /// Le pagine del confronto: quella dopo che continua nello stesso colore sì, una lontana con lo stesso rosso no.
    func test_soloLePagineDelConfronto() {
        let next = page(2, [[("La ruota della riva gira anche di notte.", false, red)]] + plain(12, from: 60)), far = page(4, [[("Capitolo della farina", false, red)]] + plain(12, from: 80))
        let marked = markingAddedText(extraction([page(0, plain(20)), compared, next, page(3, plain(20, from: 40)), far]))
        XCTAssertEqual(marked.pages[2].lines[0].spans[0].added, true)
        XCTAssertNil(marked.pages[4].lines[0].spans[0].added)
        XCTAssertEqual(marked.pages[4].lines[0].spans[0].color, red)
    }

    /// Un tratto aggiunto diviso fra due elementi ha i suoi avvisi in tutti e due; l'impronta di segnalibri e sottolineature non li conta.
    func test_trattoDiviso_eImpronta() {
        func body(_ id: String, _ text: String) -> ContentSegment { ContentSegment(id: id, role: "BODY", text: text, lengthCategory: "", acousticIntro: "", sourcePage: 3) }
        let out = separatingRevisions([body("a", "La ruota, inizio testo aggiunto, gira piano lungo il fiume"), body("b", "e la farina scende, fine testo aggiunto, ogni giorno.")])
        XCTAssertEqual(out.map(\.text), ["La ruota, inizio testo aggiunto, gira piano lungo il fiume, fine testo aggiunto", "Inizio testo aggiunto, e la farina scende, fine testo aggiunto, ogni giorno."])
        let whole = separatingRevisions([body("a", "Il mulino macina. Inizio testo barrato, La ruota gira. fine testo barrato, inizio testo aggiunto, La ruota è ferma. fine testo aggiunto. La farina è pronta.")])
        XCTAssertEqual(whole.map(\.text), ["Il mulino macina.", "Inizio testo barrato, La ruota gira. fine testo barrato.", "Inizio testo aggiunto, La ruota è ferma. fine testo aggiunto.", "La farina è pronta."])
        XCTAssertEqual(Set(whole.map(\.id)).count, whole.count)
        let marked = "Il mulino, inizio testo aggiunto, nuovo, fine testo aggiunto, macina."
        XCTAssertEqual(TextFingerprint.normalize(marked), TextFingerprint.normalize("Il mulino nuovo macina."))
        XCTAssertEqual(String(TextFingerprint.normalizeWithWordMap(marked).chars), TextFingerprint.normalize("Il mulino nuovo macina."))
    }
}
