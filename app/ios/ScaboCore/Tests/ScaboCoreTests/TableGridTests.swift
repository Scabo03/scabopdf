//
//  TableGridTests.swift
//  ScaboCoreTests
//
//  La tabella cella per cella (`TableGrid.swift`, giro 6 del banco di finanza): dalle celle viste dal sistema e dalle parole del PDF alla tabella da
//  percorrere. Tabelle inventate.
//

import XCTest
@testable import ScaboCore

final class TableGridTests: XCTestCase {

    /// Righe alte 14 punti da `top`, colonne larghe 100 da 50; le parole larghe 6 punti a carattere, alte 10.
    private let top = 100.0
    private func x(_ c: Int) -> Double { 50 + Double(c) * 100 }
    private func y(_ r: Int) -> Double { top + Double(r) * 14 }
    private func words(_ text: String, r: Int, c: Int, dy: Double = 0) -> [PrintedWord] {
        var at = x(c), out: [PrintedWord] = []
        for w in text.split(separator: " ") {
            out.append(PrintedWord(text: String(w), box: [at, y(r) + dy, at + Double(w.count) * 6, y(r) + dy + 10]))
            at += Double(w.count) * 6 + 3
        }
        return out
    }
    private func seen(_ r: Int, _ c: Int, rows: Int = 1, columns: Int = 1) -> SeenCell {
        SeenCell(row: r, rowCount: rows, column: c, columnCount: columns, box: [x(c), y(r), x(c + columns) - 10, y(r + rows) - 4])
    }
    private func table(_ rows: Int, _ columns: Int, cells: [SeenCell]? = nil) -> SeenTable {
        SeenTable(rows: rows, columns: columns, box: [x(0), y(0), x(columns), y(rows)], cells: cells ?? (0..<rows).flatMap { r in (0..<columns).map { seen(r, $0) } })
    }
    private let harvest = [["Paese", "Grano", "Orzo"], ["Valle alta", "12,5", "8,1"], ["Lago", "3,0", "11,4"], ["Pianura", "20,2", "9,9"]]
    private func printed(_ rows: [[String]]) -> [PrintedWord] { rows.enumerated().flatMap { r, row in row.enumerated().flatMap { c, t in words(t, r: r, c: c) } } }

    func test_ogniParolaNellaSuaCella_eLeIntestazioni() throws {
        let g = try XCTUnwrap(tableGrid(seen: [table(4, 3)], words: printed(harvest)))
        XCTAssertEqual((0..<4).map { r in (0..<3).map { g.cell(row: r, column: $0)?.text ?? "" } }, harvest)
        XCTAssertEqual(g.headerRows, 1)
        XCTAssertTrue(g.namesRows)
        XCTAssertEqual(g.columnName(2), "Orzo")
        XCTAssertTrue(g.isCertain)
    }

    /// Una riga di titolo sopra e la fonte sotto si leggono prima e dopo, non dentro una cella.
    func test_leScritteSopraESotto() throws {
        let g = try XCTUnwrap(tableGrid(seen: [table(4, 3)], words: words("Raccolto del 1950", r: -2, c: 0) + printed(harvest) + words("Fonte: il mugnaio", r: 5, c: 0)))
        XCTAssertEqual(g.above, ["Raccolto del 1950"])
        XCTAssertEqual(g.below, ["Fonte: il mugnaio"])
        XCTAssertTrue(g.isCertain)
    }

    /// Il sistema ha fuso una riga di valori in una cella sola: le fasce delle colonne la dividono.
    func test_laRigaFusa_siDivideSulleColonne() throws {
        var cells = (0..<4).filter { $0 != 2 }.flatMap { r in (0..<3).map { seen(r, $0) } }
        cells.append(seen(2, 0, columns: 3))
        let g = try XCTUnwrap(tableGrid(seen: [table(4, 3, cells: cells)], words: printed(harvest)))
        XCTAssertEqual((0..<3).map { g.cell(row: 2, column: $0)?.text }, ["Lago", "3,0", "11,4"])
        XCTAssertTrue(g.isCertain)
    }

    /// Due paesi, uno sotto l'altro, in una cella alta: si divide allo stacco. Un nome che va a capo resta uno.
    func test_laCellaAlta_siDivideAlloStacco() throws {
        let cells = [seen(0, 0), seen(0, 1), seen(1, 0, rows: 3)] + (1..<4).map { seen($0, 1) }
        func grid(_ names: [PrintedWord]) throws -> TableGrid {
            try XCTUnwrap(tableGrid(seen: [table(4, 2, cells: cells)], words: words("Paese", r: 0, c: 0) + words("Grano", r: 0, c: 1) + names + (1..<4).flatMap { words("\($0),5", r: $0, c: 1) }))
        }
        let two = try grid(words("Lago", r: 1, c: 0) + words("Valle", r: 3, c: 0))
        XCTAssertEqual((1..<4).map { two.cell(row: $0, column: 0)?.text }, ["Lago", "Lago", "Valle"])
        let one = try grid(words("Valle alta", r: 1, c: 0) + words("del lago", r: 2, c: 0, dy: -2))
        XCTAssertEqual(one.cell(row: 3, column: 0)?.text, "Valle alta del lago")
    }

    /// Un gruppo sopra più colonne entra nel loro nome; una riga di intestazione vale solo dove la prima colonna è vuota.
    func test_leIntestazioniSuPiuRighe() throws {
        let cells = [seen(0, 0), seen(0, 1, columns: 2)] + (1..<4).flatMap { r in (0..<3).map { seen(r, $0) } }
        let text = words("Raccolto", r: 0, c: 1) + words("1950", r: 1, c: 1) + words("1951", r: 1, c: 2) + words("Lago", r: 2, c: 0) + words("3,0", r: 2, c: 1) + words("4,0", r: 2, c: 2)
            + words("Valle", r: 3, c: 0) + words("5,0", r: 3, c: 1) + words("6,0", r: 3, c: 2)
        let g = try XCTUnwrap(tableGrid(seen: [table(4, 3, cells: cells)], words: text))
        XCTAssertEqual(g.headerRows, 2)
        XCTAssertEqual([g.columnName(1), g.columnName(2)], ["Raccolto, 1950", "Raccolto, 1951"])
        let parole = [["Paese", "Mestiere"], ["Lago", "barcaiolo"], ["Valle", "pastore"]]
        XCTAssertEqual(tableGrid(seen: [table(3, 2)], words: printed(parole))?.headerRows, 1, "una tabella di parole ha una riga d'intestazione sola")
    }

    /// I segni di un errore: una parola fuori dalle celle, due valori nella stessa, due colonne con lo stesso nome.
    func test_iDubbi() throws {
        func doubts(_ t: SeenTable, _ w: [PrintedWord]) -> Set<TableGridDoubt>? { tableGrid(seen: [t], words: w)?.doubts }
        XCTAssertEqual(doubts(table(4, 3, cells: table(4, 3).cells.filter { !($0.row == 2 && $0.column == 1) } + [SeenCell(row: 2, rowCount: 1, column: 1, columnCount: 1, box: [x(1) + 60, y(2), x(2) - 10, y(3) - 4])]),
                              printed(harvest)), [.looseWord, .straddling])
        var two = printed(harvest)
        two.append(PrintedWord(text: "7,7", box: [x(1) + 60, y(3), x(1) + 78, y(3) + 10]))
        XCTAssertEqual(doubts(table(4, 3), two), [.twoValues])
        XCTAssertEqual(doubts(table(4, 3), printed([["Paese", "Grano", "Grano"]] + harvest.dropFirst())), [.sameNames])
    }

    /// Una parola che non si sa dove mettere, o nessuna tabella: niente griglia, si leggono le righe.
    func test_senzaGriglia() {
        XCTAssertNil(tableGrid(seen: [], words: printed(harvest)))
        let sparse = SeenTable(rows: 4, columns: 3, box: [x(0), y(0), x(3), y(4)], cells: [seen(0, 0), seen(3, 2)])
        XCTAssertNil(tableGrid(seen: [sparse], words: printed(harvest)))
    }

    /// Le righe e le colonne senza nessuna scritta non si percorrono.
    func test_leRigheVuoteNonCiSono() throws {
        let g = try XCTUnwrap(tableGrid(seen: [table(5, 4)], words: printed(harvest)))
        XCTAssertEqual([g.rows, g.columns], [4, 3])
    }

    func test_leParoleDellAffidabilita() throws {
        let sure = try XCTUnwrap(tableGrid(seen: [table(4, 3)], words: printed(harvest)))
        XCTAssertEqual(VisualResourceReading.cellsSummary(sure).prefix(21), "4 righe e 3 colonne. ")
        XCTAssertFalse(VisualResourceReading.cellsReliability(sure).contains("Attenzione"))
        XCTAssertTrue(VisualResourceReading.cellsReliability(sure).contains("può sbagliare lo stesso"))
        var two = printed(harvest)
        two.append(PrintedWord(text: "7,7", box: [x(1) + 60, y(3), x(1) + 78, y(3) + 10]))
        XCTAssertTrue(VisualResourceReading.cellsReliability(try XCTUnwrap(tableGrid(seen: [table(4, 3)], words: two))).hasPrefix("Attenzione"))
    }

    // ── Dalla revisione del 28 dicembre 2026: cento tabelle confrontate con la pagina ──

    /// Tre tracce di una griglia sbagliata che prima passavano mute.
    func test_leTracceDiUnaGrigliaSbagliata() throws {
        func doubts(_ t: SeenTable, _ w: [PrintedWord]) throws -> Set<TableGridDoubt> { try XCTUnwrap(tableGrid(seen: [t], words: w)).doubts }
        // Una frase stampata di seguito, divisa fra due colonne.
        let phrase = [PrintedWord(text: "barca", box: [x(1) + 60, y(2), x(1) + 90, y(2) + 10]), PrintedWord(text: "legata", box: [x(1) + 93, y(2), x(1) + 129, y(2) + 10])]
        let text = [["Paese", "Mestiere", "Luogo"], ["Lago", "barcaiolo", "molo"], ["Valle", "", ""], ["Monte", "pastore", "stalla"]]
        XCTAssertEqual(try doubts(table(4, 3), printed(text) + phrase), [.brokenPhrase])
        // Un valore a cavallo di due colonne.
        let wide = printed([["Paese", "Grano", "Orzo"], ["Valle", "12,5", "8,1"], ["Lago", "3,0", ""], ["Monte", "20,2", "9,9"]])
        XCTAssertEqual(try doubts(table(4, 3), wide + [PrintedWord(text: "11.400,25", box: [x(2) - 24, y(2), x(2) + 30, y(2) + 10])]), [.straddling])
        // Due colonne in una: lo stesso stacco in tutte le righe della cella.
        let fused = (0..<4).flatMap { r in words(text[r][0].isEmpty ? "Lago" : text[r][0], r: r, c: 0) + words(["Nome", "Anna", "Ugo", "Pia"][r], r: r, c: 1)
            + [PrintedWord(text: ["Via", "Mare", "Colle", "Riva"][r], box: [x(1) + 60, y(r), x(1) + 84, y(r) + 10])] }
        XCTAssertEqual(try doubts(table(4, 2), fused), [.fusedColumns])
    }

    /// Un valore con sotto il suo errore fra parentesi è una cella giusta; due valori uno sotto l'altro no.
    func test_lErroreStandardNonEUnaRigaFusa() throws {
        func doubts(_ second: String) throws -> Set<TableGridDoubt> {
            let cells = (0..<3).flatMap { r in (0..<2).map { c in SeenCell(row: r, rowCount: 1, column: c, columnCount: 1, box: [x(c), y(2 * r), x(c + 1) - 10, y(2 * r + 2) - 4]) } }
            let seen = SeenTable(rows: 3, columns: 2, box: [x(0), y(0), x(2), y(6)], cells: cells)
            let w = words("Paese", r: 0, c: 0) + words("Grano", r: 0, c: 1) + words("Lago", r: 2, c: 0) + words("0,45", r: 2, c: 1) + words(second, r: 3, c: 1) + words("Valle", r: 4, c: 0) + words("0,51", r: 4, c: 1)
            return try XCTUnwrap(tableGrid(seen: [seen], words: w)).doubts
        }
        XCTAssertEqual(try doubts("(0,12)"), [])
        XCTAssertEqual(try doubts("0,12"), [.mergedRows])
    }

    /// Righe più fitte dell'altezza delle parole: nella cella vale l'ordine del PDF, non quello da sinistra a destra.
    func test_leRigheFitteDiUnaCella() throws {
        func tight(_ text: String, _ dy: Double) -> [PrintedWord] {
            words(text, r: 1, c: 1, dy: dy).map { PrintedWord(text: $0.text, box: [$0.box[0], $0.box[1] - 3, $0.box[2], $0.box[3] + 3]) }
        }
        let cells = [seen(0, 0), seen(0, 1), seen(1, 0), SeenCell(row: 1, rowCount: 1, column: 1, columnCount: 1, box: [x(1), y(1) - 2, x(2) - 10, y(4)])]
        let w = words("Paese", r: 0, c: 0) + words("Società", r: 0, c: 1) + words("Lago", r: 1, c: 0) + tight("Molini del lago", 0) + tight("e reti riunite", 7) + tight("di Anna", 14)
        XCTAssertEqual(try XCTUnwrap(tableGrid(seen: [SeenTable(rows: 2, columns: 2, box: [x(0), y(0), x(2), y(4)], cells: cells)], words: w)).cell(row: 1, column: 1)?.text,
                       "Molini del lago e reti riunite di Anna")
        // Una parola spezzata si ricuce; un trattino davanti a una maiuscola o a una parentesi resta.
        func one(_ lines: [String]) throws -> String? {
            let w = words("Paese", r: 0, c: 0) + words("Nome", r: 0, c: 1) + words("Lago", r: 1, c: 0) + lines.enumerated().flatMap { words($1, r: 1 + $0, c: 1) }
            return try XCTUnwrap(tableGrid(seen: [SeenTable(rows: 2, columns: 2, box: [x(0), y(0), x(2), y(4)], cells: cells)], words: w)).cell(row: 1, column: 1)?.text
        }
        XCTAssertEqual(try one(["il pesca-", "tore"]), "il pescatore")
        XCTAssertEqual(try one(["Molo-", "Lago"]), "Molo-Lago")
        XCTAssertEqual(try one(["lume-", "(alto)"]), "lume-(alto)")
        XCTAssertEqual(try one(["VALLE LU-", "NATA"]), "VALLE LUNATA")
        XCTAssertEqual(try one(["AIM-", "MAC"]), "AIM-MAC")
        // Se il PDF scrive le righe alla rinfusa, vale la geometria.
        XCTAssertEqual(readingLines(words("seconda", r: 1, c: 0) + words("prima", r: 0, c: 0)).flatMap { $0.map(\.text) }, ["prima", "seconda"])
    }

    /// Una seconda riga che distingue i nomi ripetuti è intestazione anche se è fatta di «N», «%» o intervalli; una riga di dati no.
    func test_laSecondaRigaDIntestazione() throws {
        let cells = [seen(0, 0), seen(0, 1, columns: 2)] + (1..<4).flatMap { r in (0..<3).map { seen(r, $0) } }
        func names(_ second: [String]) throws -> [String] {
            let g = try XCTUnwrap(tableGrid(seen: [table(4, 3, cells: cells)], words: words("Raccolto", r: 0, c: 1) + second.enumerated().flatMap { words($1, r: 1, c: $0) }
                + words("Lago", r: 2, c: 0) + words("3,0", r: 2, c: 1) + words("4,0", r: 2, c: 2) + words("Valle", r: 3, c: 0) + words("5,0", r: 3, c: 1) + words("6,0", r: 3, c: 2)))
            return [g.columnName(1), g.columnName(2)]
        }
        XCTAssertEqual(try names(["", "N", "%"]), ["Raccolto, N", "Raccolto, %"])
        XCTAssertEqual(try names(["", "1950-1959", "1960-1969"]), ["Raccolto, 1950-1959", "Raccolto, 1960-1969"])
        XCTAssertEqual(try names(["12", "reti", "barche"]), ["Raccolto", "Raccolto"], "un numero d'ordine comincia una riga")
        XCTAssertEqual(try names(["Paese", "< 7%", "> 7%"]), ["Raccolto", "Raccolto"], "la prima colonna comincia una riga, e accanto ci sono dei valori")
    }

    /// Una tabella che continua dalla pagina prima comincia con un testo lungo: non è il nome della colonna.
    func test_ilTestoLungoNonEUnIntestazione() throws {
        let long = String(repeating: "la barca torna al molo ", count: 9)
        let tall = SeenCell(row: 0, rowCount: 1, column: 1, columnCount: 1, box: [x(1), y(-20), x(2) + 900, y(0) + 10])
        let w = words("Lago", r: 0, c: 0) + words(long, r: 0, c: 1) + words("Valle", r: 1, c: 0) + words("il pastore", r: 1, c: 1) + words("Monte", r: 2, c: 0) + words("la stalla", r: 2, c: 1)
        let g = try XCTUnwrap(tableGrid(seen: [SeenTable(rows: 3, columns: 2, box: [x(0), y(-20), x(2) + 900, y(3)], cells: [seen(0, 0), tall] + (1..<3).flatMap { r in (0..<2).map { seen(r, $0) } })], words: w))
        XCTAssertEqual(g.headerRows, 0)
    }

    /// «Totale» stampato in fondo a una cella alta è di quella riga; e dove la prima colonna non basta a distinguere, il nome della riga ha anche la seconda.
    func test_iNomiDelleRighe() throws {
        let cells = [seen(0, 0), seen(0, 1), seen(0, 2), seen(1, 0, rows: 3)] + (1..<4).flatMap { r in (1..<3).map { seen(r, $0) } }
        func grid(_ first: [PrintedWord]) throws -> TableGrid {
            try XCTUnwrap(tableGrid(seen: [table(4, 3, cells: cells)], words: words("Zona", r: 0, c: 0) + words("Paese", r: 0, c: 1) + words("Grano", r: 0, c: 2) + first
                + (1..<4).flatMap { words(["", "Lago", "Valle", "Monte"][$0], r: $0, c: 1) + words("\($0),5", r: $0, c: 2) }))
        }
        let total = try grid(words("Totale", r: 3, c: 0))
        XCTAssertEqual((1..<4).map { total.cell(row: $0, column: 0)?.text }, ["", "", "Totale"])
        let zone = try XCTUnwrap(tableGrid(seen: [table(5, 3, cells: cells + (0..<3).map { seen(4, $0) })], words: words("Zona", r: 0, c: 0) + words("Paese", r: 0, c: 1) + words("Grano", r: 0, c: 2)
            + words("Nord", r: 1, c: 0) + (1..<5).flatMap { words(["", "Lago", "Valle", "Monte", "Molo"][$0], r: $0, c: 1) + words("\($0),5", r: $0, c: 2) } + words("Sud", r: 4, c: 0)))
        XCTAssertEqual(zone.rowNames(2).map(\.text), ["Nord", "Valle"])
        XCTAssertEqual(zone.rowNames(4).map(\.text), ["Sud"])
        XCTAssertEqual(zone.rowNames(0), [])
        let years = [["Anni", "Grano"], ["1950–1959", "12,5"], ["1960–1969", "13,1"]]
        XCTAssertEqual(tableGrid(seen: [table(3, 2)], words: printed(years))?.namesRows, true, "gli intervalli sono nomi di riga")
        XCTAssertEqual(tableGrid(seen: [table(3, 2)], words: printed([["Alto", "Basso"], ["12,5", "3,0"], ["13,1", "4,0"]]))?.namesRows, false)
    }

    /// Una cella che dice di stare fuori dalla griglia non fa chiudere l'app: la sua parola va nel posto più vicino, col dubbio.
    func test_laCellaFuoriDallaGriglia() throws {
        let cells = table(4, 3).cells.map { $0.row == 3 && $0.column == 2 ? SeenCell(row: 9, rowCount: 1, column: 2, columnCount: 1, box: $0.box) : $0 }
        XCTAssertNil(tableGrid(seen: [table(4, 3, cells: cells)], words: printed(harvest)), "lì non c'è un posto dove metterla: si leggono le righe")
        XCTAssertNotNil(tableGrid(seen: [table(4, 3, cells: table(4, 3).cells + [SeenCell(row: 7, rowCount: 1, column: 0, columnCount: 1, box: [])])], words: printed(harvest)))
    }

    func test_iValori() {
        for s in ["12,5", "(3.400)", "45%", "-7", "1950"] { XCTAssertTrue(isTableValue(s), s) }
        for s in ["p50", "n.d.", "Lago", "", "a1"] { XCTAssertFalse(isTableValue(s), s) }
    }
}
