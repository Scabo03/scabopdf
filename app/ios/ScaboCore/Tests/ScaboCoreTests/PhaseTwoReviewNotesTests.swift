//
//  PhaseTwoReviewNotesTests.swift
//  ScaboCoreTests
//
//  La seconda passata di revisione della fase 2 (giro «arretrati», 29 dicembre 2026): le aperture di nota quando nel blocco c'è un apice che non è una nota, un
//  numero perso, una numerazione che ricomincia. Sul codice revisionato erano quasi tutte rosse. Righe inventate.
//

import XCTest
@testable import ScaboCore

final class PhaseTwoReviewNotesTests: XCTestCase {

    private func line(_ text: String, raised: String? = nil, raisedSize: Double = 5.5, size: Double = 9, x: Double = 60, y: Double = 100, w: Double = 300) -> LineSummary {
        let b = BBox(x: x, y: y, width: w, height: size)
        func span(_ t: String, _ s: Double) -> PdfSpan { PdfSpan(text: t, fontSize: s, bold: false, italic: false, color: "#000000", bbox: b) }
        return summarizeLine(PdfTextLine(spans: (raised.map { [span($0 + " ", raisedSize)] } ?? []) + [span(text, size)], bbox: b))
    }
    /// Le righe una sotto l'altra, a 11 punti.
    private func column(_ lines: [(String, String?)]) -> [LineSummary] {
        lines.enumerated().map { line($0.element.0, raised: $0.element.1, y: 300 - 11 * Double($0.offset)) }
    }
    private func numbers(_ lines: [LineSummary]) -> [Int] { splitFootnotes(lines, page: 0).compactMap(\.openingNumber) }

    // MARK: apice finto

    /// Come D della prima passata, ma l'esponente è nell'ULTIMA nota della pagina.
    func test_1a_apiceFinto_nellUltimaNota() {
        let n = numbers(column([("45. Il registro dei mulini, 1931.", nil), ("46. La ruota nuova, 1962.", nil), ("47. Il quaderno della chiusa e del ponte,", nil), (", 1950, 12 ss.", "2")]))
        XCTAssertEqual(n.filter { $0 > 40 }, [45, 46, 47])
    }
    /// L'esponente è nella coda della nota della pagina prima: prima riga del blocco.
    func test_1b_apiceFinto_inTestaAllaPagina() {
        let n = numbers(column([(", 1950, 12 ss.", "2"), ("45. Il registro dei mulini, 1931.", nil), ("46. La ruota nuova, 1962.", nil), ("47. Il forno della valle, 1970.", nil)]))
        XCTAssertEqual(n.filter { $0 > 40 }, [45, 46, 47])
    }
    /// Una pagina con due note sole, e l'esponente nella prima.
    func test_1c_apiceFinto_dueNoteSole() {
        let n = numbers(column([("45. Il quaderno della chiusa e del ponte,", nil), (", 1950, 12 ss.", "2"), ("46. La ruota nuova, 1962.", nil)]))
        XCTAssertEqual(n.filter { $0 > 40 }, [45, 46])
    }
    /// Due esponenti a inizio riga nella stessa pagina.
    func test_1d_dueApiciFinti() {
        let n = numbers(column([("45. Il quaderno della chiusa,", nil), (", 1950, 12 ss.", "2"), ("46. La ruota nuova, 1962.", nil), ("47. Il forno della valle,", nil), (", 1970, 30.", "3"), ("48. Il ponte.", nil)]))
        XCTAssertEqual(n.filter { $0 > 40 }, [45, 46, 47, 48])
    }
    /// Le taglie ballerine di D2 (v11 p. 6), ma la riga andata a capo su «32 ss.» è nell'ultima nota.
    func test_1e_taglieBallerine_nellUltimaNota() {
        func parts(_ i: Int, _ p: [(String, Double)]) -> LineSummary {
            let b = BBox(x: 60, y: 300 - 11 * Double(i), width: 300, height: 9)
            return summarizeLine(PdfTextLine(spans: p.map { PdfSpan(text: $0.0, fontSize: $0.1, bold: false, italic: false, color: "#000000", bbox: b) }, bbox: b))
        }
        let n = numbers([parts(0, [("12. Il registro dei mulini, 1931.", 7.3)]), parts(1, [("13. La ruota nuova, 1962.", 7.3)]), parts(2, [("14. Il quaderno della chiusa, 1950, p.", 7.3)]),
                         parts(3, [("32 ", 7.27), ("ss.; ", 7.3), ("Verdi, ", 7.22), ("Il ", 9.16), ("ponte della valle.", 7.3)])])
        XCTAssertEqual(n.filter { $0 < 20 }, [12, 13, 14])
    }

    /// Capitolo appena cominciato: note 1-4 a taglia piena, e l'esponente «² , 1950» a inizio riga ha lo stesso numero di una nota della pagina. La nota 2 vera finisce in coda alla 1, e
    /// quella che si apre come 2 è la coda della citazione.
    func test_1f_apiceFinto_colNumeroDiUnaNotaVera() {
        let notes = splitFootnotes(column([("1. Il registro dei mulini, 1931.", nil), ("2. Il quaderno della chiusa e del ponte,", nil), (", 1950, 12 ss.", "2"), ("3. La ruota nuova, 1962.", nil), ("4. Il forno, 1970.", nil)]), page: 0)
        XCTAssertTrue(notes.contains { $0.openingNumber == 2 && $0.text.contains("Il quaderno della chiusa") }, notes.map { "\($0.openingNumber ?? -1): \($0.text)" }.joined(separator: " | "))
        XCTAssertFalse(notes.contains { $0.openingNumber == 1 && $0.text.contains("Il quaderno") })
    }
    /// La stessa cosa con l'esponente nella nota 1: la 2 vera, dopo, non si apre.
    func test_1g_apiceFinto_primaDellaNotaConLoStessoNumero() {
        let notes = splitFootnotes(column([("1. Il quaderno della chiusa e del ponte,", nil), (", 1950, 12 ss.", "2"), ("2. Il registro dei mulini, 1931.", nil), ("3. La ruota nuova, 1962.", nil)]), page: 0)
        XCTAssertTrue(notes.contains { $0.openingNumber == 2 && $0.text.hasPrefix("2. Il registro") }, notes.map { "\($0.openingNumber ?? -1): \($0.text)" }.joined(separator: " | "))
    }

    // MARK: buchi agli estremi

    /// Un numero a taglia piena vicino alla fila ma non nella fila, in testa o in coda al blocco, NON apre una nota. Può essere una nota vera a cui il PDF ha perso
    /// il vicino; ma nei 52 volumi i numeri così sono undici, guardati uno per uno, e sono tutti date, pagine e articoli andati a capo.
    func test_2_unNumeroVicinoAllaFila_agliEstremi_nonLaApre() {
        XCTAssertEqual(numbers(column([("10 Il registro dei mulini, 1931.", nil), ("La ruota nuova.", "12"), ("Il ponte.", "13")])), [12, 13])
        XCTAssertEqual(numbers(column([("La ruota nuova.", "11"), ("Il ponte.", "12"), ("14 Il registro dei mulini, 1931.", nil)])), [11, 12])
    }

    // MARK: numerazione che ricomincia

    /// Le note di fine capitolo di due capitoli sulla stessa pagina: le ultime del primo in apice, quelle del secondo a taglia piena.
    func test_3a_ricomincia_aTagliaPiena() {
        XCTAssertEqual(numbers(column([("La ruota.", "31"), ("Il ponte.", "32"), ("1 Il registro dei mulini.", nil), ("2 Il quaderno.", nil), ("3 La chiusa.", nil)])), [31, 32, 1, 2, 3])
    }
    /// La stessa cifra due volte: in apice nella prima serie e a taglia piena nella seconda.
    func test_3b_stessaCifraDueVolte() {
        XCTAssertEqual(numbers(column([("La ruota.", "1"), ("Il ponte.", "2"), ("1 Il registro dei mulini.", nil), ("2 Il quaderno.", nil)])), [1, 2, 1, 2])
    }

    // MARK: parentesi e apici

    func test_4_parentesiMisteAdApici() {
        XCTAssertEqual(numbers(column([("(12) La ruota.", nil), ("Il ponte.", "13"), ("(14) Il registro dei mulini.", nil), ("15 Il quaderno.", nil)])), [12, 13, 14, 15])
    }

    // MARK: tre cifre

    func test_5_treCifre() {
        XCTAssertEqual(numbers(column([("99 La ruota.", nil), ("Il ponte.", "100"), ("101 Il registro dei mulini.", nil), ("Il quaderno.", "102")])), [99, 100, 101, 102])
    }

    // MARK: due colonne

    func test_6_dueColonne() {
        let l = [line("La ruota.", raised: "12", x: 50, y: 120, w: 200), line("Il ponte.", raised: "13", x: 50, y: 109, w: 200),
                 line("14 La chiusa.", x: 300, y: 120, w: 200), line("Il forno.", raised: "15", x: 300, y: 109, w: 200)]
        XCTAssertEqual(numbers(l), [12, 13, 14, 15])
    }
    /// Un elenco dentro una nota, in un blocco con apici: resta nella nota (era un difetto prima).
    func test_7_elencoDentroUnaNota() {
        XCTAssertEqual(numbers(column([("Vedi:", "12"), ("1. la ruota;", nil), ("2. il ponte;", nil), ("3. la chiusa.", nil), ("Il forno.", "13")])), [12, 13])
    }
}
