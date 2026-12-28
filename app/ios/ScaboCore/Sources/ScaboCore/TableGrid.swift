//
//  TableGrid.swift
//  ScaboCore
//
//  LE TABELLE CELLA PER CELLA (giro 6 del banco di finanza, 28 dicembre 2026; LAYER2 § 12.16, decisione 56; `docs/BANCO_FINANZA.md` § 6.2).
//
//  La griglia (quali celle, in che riga e colonna) la riconosce il lettore dei documenti del sistema, guardando il ritaglio della tabella; le
//  parole restano quelle del PDF, con la loro posizione: ogni parola va nella cella che la contiene. Di quello che il sistema legge
//  dall'immagine non si usa niente. Qui sta la parte pura: dalle celle viste e dalle parole stampate alla tabella da percorrere, con i suoi dubbi.
//
//  ── Quanto è affidabile ──
//  Il sistema può sbagliare la griglia, e chi ascolta non può accorgersene: un valore finisce sotto il nome della colonna accanto. I dubbi
//  (`TableGridDoubt`) sono le tracce che un errore così lascia sulla pagina: una parola fuori da ogni cella, una frase divisa fra due celle, un
//  valore a cavallo di due colonne, gli stessi stacchi ripetuti dentro una cella. Una tabella con un dubbio si percorre lo stesso, ma lo si dice prima.
//
//  Nessuna parola si perde: quelle che stanno sopra o sotto la griglia (una riga di titolo, la fonte) si leggono prima e dopo di lei; se una parola non
//  si sa dove metterla, la griglia non c'è e la tabella si legge riga per riga.
//

import Foundation

/// Una parola stampata, col suo riquadro in punti, contati dalla testa della pagina: `[l, t, r, b]`.
public struct PrintedWord: Hashable, Sendable {
    public let text: String
    public let box: [Double]
    /// Dove comincia nel testo della pagina (`PDFPage.string`), se viene da lì.
    public let location: Int?
    public init(text: String, box: [Double], location: Int? = nil) { self.text = text; self.box = box; self.location = location }
    var midX: Double { (box[0] + box[2]) / 2 }
    var midY: Double { (box[1] + box[3]) / 2 }
    var height: Double { box[3] - box[1] }
}

/// Una cella come la vede il sistema: righe e colonne che occupa (da zero), e il riquadro del suo contenuto, nello spazio di `PrintedWord`.
public struct SeenCell: Equatable, Sendable {
    public let row: Int, rowCount: Int, column: Int, columnCount: Int
    public let box: [Double]
    public init(row: Int, rowCount: Int, column: Int, columnCount: Int, box: [Double]) {
        self.row = row; self.rowCount = rowCount; self.column = column; self.columnCount = columnCount; self.box = box
    }
}

public struct SeenTable: Equatable, Sendable {
    public let rows: Int, columns: Int
    public let box: [Double]
    public let cells: [SeenCell]
    public init(rows: Int, columns: Int, box: [Double], cells: [SeenCell]) { self.rows = rows; self.columns = columns; self.box = box; self.cells = cells }
}

/// Perché la divisione in celle può essere sbagliata.
public enum TableGridDoubt: String, Codable, Sendable, CaseIterable {
    /// Una parola stava fuori da ogni cella, ed è andata nella più vicina.
    case looseWord
    /// Due valori, ben staccati, nella stessa cella.
    case twoValues
    /// Un valore sta fuori dalla fascia della sua colonna.
    case outOfColumn
    /// Una cella prende parole di due righe stampate, e accanto le righe sono due.
    case mergedRows
    /// Il sistema ha visto più di una tabella nel ritaglio.
    case moreTables
    /// Due colonne hanno lo stesso nome: a orecchio non si distinguono.
    case sameNames
    /// Due parole stampate di seguito, sulla stessa riga, finiscono in due colonne.
    case brokenPhrase
    /// Un valore sporge dalla sua cella verso la colonna accanto.
    case straddling
    /// Due colonne in una: dentro la cella c'è lo stesso stacco, allineato, in almeno tre righe.
    case fusedColumns
}

/// La tabella da percorrere.
public struct TableGrid: Equatable, Sendable {
    public struct Cell: Equatable, Sendable {
        public let row: Int, rowCount: Int, column: Int, columnCount: Int
        public let text: String
        public init(row: Int, rowCount: Int, column: Int, columnCount: Int, text: String) {
            self.row = row; self.rowCount = rowCount; self.column = column; self.columnCount = columnCount; self.text = text
        }
    }
    public let rows: Int, columns: Int
    /// Le celle, riga per riga, nell'ordine delle colonne; ogni posto della griglia è coperto da una cella sola, anche vuota.
    public let cells: [Cell]
    /// Quante righe in testa sono intestazioni (0 se non si capisce).
    public let headerRows: Int
    /// La prima colonna dà il nome alle righe.
    public let namesRows: Bool
    /// Le righe stampate nel ritaglio sopra e sotto la griglia.
    public let above: [String], below: [String]
    public let doubts: Set<TableGridDoubt>
    public var isCertain: Bool { doubts.isEmpty }

    public init(rows: Int, columns: Int, cells: [Cell], headerRows: Int, namesRows: Bool, above: [String], below: [String], doubts: Set<TableGridDoubt>) {
        self.rows = rows; self.columns = columns; self.cells = cells; self.headerRows = headerRows; self.namesRows = namesRows
        self.above = above; self.below = below; self.doubts = doubts
    }

    public func cell(row: Int, column: Int) -> Cell? {
        cells.first { $0.row <= row && row < $0.row + $0.rowCount && $0.column <= column && column < $0.column + $0.columnCount }
    }

    /// Le celle che danno il nome alla riga: la prima colonna, e anche la seconda dove la prima da sola non basta a distinguerla (un gruppo che copre
    /// più righe, o lo stesso nome ripetuto).
    public func rowNames(_ row: Int) -> [Cell] {
        guard namesRows, row >= headerRows, let first = cell(row: row, column: 0) else { return [] }
        var out = first.text.isEmpty ? [] : [first]
        let again = cells.contains { $0.column == 0 && $0.row != first.row && $0.row >= headerRows && $0.text == first.text }
        if columns > 2, first.columnCount == 1, first.rowCount > 1 || first.text.isEmpty || again, let second = cell(row: row, column: 1), second.columnCount == 1,
           !second.text.isEmpty, !second.text.split(separator: " ").allSatisfy({ isTableValue(String($0)) }) { out.append(second) }
        return out
    }

    /// Il nome della colonna: le sue intestazioni dall'alto in basso, senza ripeterne una uguale («Vendite, 2023»).
    public func columnName(_ column: Int) -> String {
        var names: [String] = []
        for r in 0..<headerRows {
            guard let t = cell(row: r, column: column)?.text, !t.isEmpty, names.last != t else { continue }
            names.append(t)
        }
        return names.joined(separator: ", ")
    }
}

private func overlap(_ a0: Double, _ a1: Double, _ b0: Double, _ b1: Double) -> Double { min(a1, b1) - max(a0, b0) }

/// Vero se la parola è un valore: non comincia con una lettera, e ha più cifre che lettere («12,5», «(3.400)», «45%»; «p50» e «n.d.» no).
func isTableValue(_ s: String) -> Bool {
    let digits = s.reduce(0) { $0 + ($1.isNumber ? 1 : 0) }, letters = s.reduce(0) { $0 + ($1.isLetter ? 1 : 0) }
    return digits > 0 && digits > letters && s.first?.isLetter != true
}

/// La griglia della tabella nel riquadro, o `nil` se non c'è o se qualche parola non si sa dove metterla.
public func tableGrid(seen tables: [SeenTable], words: [PrintedWord]) -> TableGrid? {
    guard !words.isEmpty else { return nil }
    func inside(_ w: PrintedWord, _ b: [Double], _ slack: Double) -> Bool {
        w.midX >= b[0] - slack && w.midX <= b[2] + slack && w.midY >= b[1] - slack && w.midY <= b[3] + slack
    }
    // La tabella che tiene più parole; se una seconda ne tiene, è un dubbio.
    let held = tables.filter { $0.rows >= 2 && $0.columns >= 2 && !$0.cells.isEmpty }.map { t in (table: t, words: words.filter { inside($0, t.box, 2) }.count) }
    guard let best = held.max(by: { $0.words < $1.words }), best.words > 0 else { return nil }
    // Una cella che dice di stare fuori dalla griglia non si usa: le sue parole vanno nel posto più vicino, col dubbio.
    let t = SeenTable(rows: best.table.rows, columns: best.table.columns, box: best.table.box,
                      cells: best.table.cells.filter { $0.row >= 0 && $0.column >= 0 && $0.row < best.table.rows && $0.column < best.table.columns && $0.box.count == 4 })
    var doubts = Set<TableGridDoubt>()
    if held.contains(where: { $0.table != best.table && $0.words > 0 }) { doubts.insert(.moreTables) }

    // Le fasce delle righe e delle colonne, dalle celle che ne occupano una sola.
    var rowBand = [Int: (Double, Double)](), columnBand = [Int: (Double, Double)]()
    for c in t.cells where c.box[2] > c.box[0] && c.box[3] > c.box[1] {
        if c.rowCount == 1 { let b = rowBand[c.row] ?? (c.box[1], c.box[3]); rowBand[c.row] = (min(b.0, c.box[1]), max(b.1, c.box[3])) }
        if c.columnCount == 1 { let b = columnBand[c.column] ?? (c.box[0], c.box[2]); columnBand[c.column] = (min(b.0, c.box[0]), max(b.1, c.box[2])) }
    }
    guard let top = rowBand.values.map({ $0.0 }).min(), let bottom = rowBand.values.map({ $0.1 }).max() else { return nil }

    // Ogni parola nella sua cella: quella che ne contiene il centro; se più d'una, la più piccola.
    func area(_ b: [Double]) -> Double { (b[2] - b[0]) * (b[3] - b[1]) }
    var place = [Int?](repeating: nil, count: words.count)   // la cella di ogni parola
    var loose: [Int] = [], above: [PrintedWord] = [], below: [PrintedWord] = []
    for (i, w) in words.enumerated() {
        if let k = t.cells.indices.filter({ inside(w, t.cells[$0].box, 1) }).min(by: { area(t.cells[$0].box) < area(t.cells[$1].box) }) { place[i] = k }
        else if w.box[3] <= top + 0.3 * w.height { above.append(w) } else if w.box[1] >= bottom - 0.3 * w.height { below.append(w) }
        else { loose.append(i) }
    }
    // Una parola fuori da ogni cella va nel posto della griglia che le sta più vicino: nella fascia della sua riga, e nella colonna più vicina.
    for i in loose {
        let w = words[i]
        guard let r = rowBand.min(by: { distance(w.midY, $0.value) < distance(w.midY, $1.value) }), distance(w.midY, r.value) <= w.height,
              let c = columnBand.min(by: { distance(w.midX, $0.value) < distance(w.midX, $1.value) }) else { return nil }
        guard let k = t.cells.indices.first(where: {
            let x = t.cells[$0]
            return x.row <= r.key && r.key < x.row + x.rowCount && x.column <= c.key && c.key < x.column + x.columnCount
        }) else { return nil }
        place[i] = k
        doubts.insert(.looseWord)
    }

    var owned = [Int: [PrintedWord]]()   // nell'ordine del PDF
    for (i, k) in place.enumerated() { if let k { owned[k, default: []].append(words[i]) } }
    doubts.formUnion(tracesOfWrongCells(t, words, place, owned))
    var order = [PrintedWord: Int]()
    for (i, w) in words.enumerated() where order[w] == nil { order[w] = i }

    // Le celle con le loro parole, dopo aver diviso quelle che il sistema ha fuso.
    var pieces: [(cell: SeenCell, words: [PrintedWord])] = []
    for (k, c) in t.cells.enumerated() {
        let ws = owned[k] ?? []
        for q in splitByColumns(c, ws, columnBand) { pieces += splitByRows(q.cell, q.words, rowBand) }
    }

    // I dubbi dentro le celle.
    for (c, ws) in pieces where !ws.isEmpty {
        let lines = printedLines(ws)
        for l in lines {
            for (a, b) in zip(l, l.dropFirst()) where isTableValue(a.text) && isTableValue(b.text) && b.box[0] - a.box[2] > 0.9 * max(a.height, b.height) {
                doubts.insert(.twoValues)
            }
        }
        if c.columnCount == 1 {
            // La fascia senza questa cella: se non la tocca, il valore è di un'altra colonna.
            let others = t.cells.filter { $0.column == c.column && $0.columnCount == 1 && $0 != c && $0.box.count == 4 && $0.box[2] > $0.box[0] }
            if let l = others.map({ $0.box[0] }).min(), let r = others.map({ $0.box[2] }).max(), others.count >= 3,
               let x0 = ws.map({ $0.box[0] }).min(), let x1 = ws.map({ $0.box[2] }).max(), overlap(x0, x1, l, r) <= 0 { doubts.insert(.outOfColumn) }
        }
        // Due righe stampate in una cella di valori. Un valore con sotto il suo errore fra parentesi, «0,45» e «(0,12)», è una cella sola.
        func aside(_ l: [PrintedWord]) -> Bool { "([".contains(l[0].text.first ?? " ") && ")]*".contains(l.last!.text.last ?? " ") }
        if c.rowCount == 1, lines.count >= 2, !(lines.count == 2 && !aside(lines[0]) && aside(lines[1])), lines.allSatisfy({ $0.contains { isTableValue($0.text) } && $0.allSatisfy { isTableValue($0.text) || $0.text.count <= 2 } }) {
            doubts.insert(.mergedRows)
        }
    }

    // Le celle, una per ogni posto: dove il sistema non ne ha vista nessuna, una vuota.
    var covered = Set<Int>()
    var cells: [TableGrid.Cell] = []
    for (c, unsorted) in pieces {
        let ws = unsorted.sorted { order[$0]! < order[$1]! }
        let places = (c.row..<min(t.rows, c.row + max(1, c.rowCount))).flatMap { r in (c.column..<min(t.columns, c.column + max(1, c.columnCount))).map { r * t.columns + $0 } }
        guard !places.isEmpty, covered.isDisjoint(with: places) else {
            if !ws.isEmpty { return nil }   // due celle sullo stesso posto: il testo di una si perderebbe
            continue
        }
        covered.formUnion(places)
        let text = cellText(readingLines(ws).map { $0.map(\.text).joined(separator: " ") })
        cells.append(TableGrid.Cell(row: c.row, rowCount: max(1, c.rowCount), column: c.column, columnCount: max(1, c.columnCount), text: text))
    }
    for place in 0..<(t.rows * t.columns) where !covered.contains(place) {
        cells.append(TableGrid.Cell(row: place / t.columns, rowCount: 1, column: place % t.columns, columnCount: 1, text: ""))
    }
    let (kept, rows, columns) = withoutEmptyLines(cells, rows: t.rows, columns: t.columns)
    guard rows >= 2, columns >= 2 else { return nil }
    let (headers, names) = tableHeaders(kept, rows: rows, columns: columns)
    func lines(_ ws: [PrintedWord]) -> [String] { printedLines(ws).map { $0.map(\.text).joined(separator: " ") } }
    func grid(_ doubts: Set<TableGridDoubt>) -> TableGrid {
        TableGrid(rows: rows, columns: columns, cells: kept, headerRows: headers, namesRows: names, above: lines(above), below: lines(below), doubts: doubts)
    }
    let named = grid(doubts), columnNames = (0..<columns).map(named.columnName).filter { !$0.isEmpty }
    if Set(columnNames).count < columnNames.count { doubts.insert(.sameNames) }
    return grid(doubts)
}

/// Le tracce che una griglia sbagliata lascia sulla pagina, guardando le parole come sono stampate (le ha contate la revisione del 28 dicembre 2026, su
/// cento tabelle confrontate a occhio: `docs/BANCO_FINANZA.md` § 12.1).
private func tracesOfWrongCells(_ t: SeenTable, _ words: [PrintedWord], _ place: [Int?], _ owned: [Int: [PrintedWord]]) -> Set<TableGridDoubt> {
    var doubts = Set<TableGridDoubt>()
    // Due parole di seguito, a distanza di uno spazio, in due colonne diverse. Fra due valori non conta: certe tabelle fitte li stampano così vicini.
    for i in words.indices.dropLast() {
        let a = words[i], b = words[i + 1], h = max(a.height, b.height), gap = b.box[0] - a.box[2]
        guard let p = place[i], let q = place[i + 1], p != q, t.cells[p].column != t.cells[q].column, gap > -0.3 * h, gap < 0.42 * h,
              abs(a.box[3] - b.box[3]) < 0.3 * h, !(isTableValue(a.text) && isTableValue(b.text)) else { continue }
        doubts.insert(.brokenPhrase)
    }
    // Un valore che sporge dalla sua cella per più di un quarto, dalla parte dove c'è un'altra colonna.
    for (k, ws) in owned where t.cells[k].columnCount == 1 {
        let c = t.cells[k]
        for w in ws where isTableValue(w.text) {
            let out = 0.25 * (w.box[2] - w.box[0])
            if (c.column > 0 && c.box[0] - w.box[0] > out) || (c.column + 1 < t.columns && w.box[2] - c.box[2] > out) { doubts.insert(.straddling) }
        }
    }
    // Lo stesso stacco largo in almeno tre righe della stessa colonna, col corridoio libero in tutte le celle che ce l'hanno (il testo giustificato lo
    // attraversa): sono due colonne in una.
    typealias Gap = (cell: Int, end: Double, start: Double, stop: Double)
    var gaps = [Int: [Gap]]()
    for (k, ws) in owned {
        for l in linesByBase(ws) {
            for (a, b) in zip(l, l.dropFirst()) where b.box[0] - a.box[2] > 1.2 * max(a.height, b.height) && a.text.contains(where: { $0.isLetter || $0.isNumber }) {
                gaps[t.cells[k].column, default: []].append((k, a.box[2], b.box[0], b.box[2]))
            }
        }
    }
    for column in gaps.values {
        for x in column {
            for same in [column.filter { abs($0.start - x.start) < 2 }, column.filter { abs($0.stop - x.stop) < 2 }] where same.count >= 3 {
                let l = same.map(\.end).max()!, r = same.map(\.start).min()!, middle = (l + r) / 2
                let free = !Set(same.map(\.cell)).contains { k in owned[k]!.contains { $0.box[0] < middle && middle < $0.box[2] } }
                if r - l > 4 && free { doubts.insert(.fusedColumns) }
            }
        }
    }
    return doubts
}

/// Le righe stampate, dal piede delle parole: regge le righe fitte, dove i riquadri si toccano.
private func linesByBase(_ words: [PrintedWord]) -> [[PrintedWord]] {
    var out: [[PrintedWord]] = []
    for w in words.sorted(by: { $0.box[3] < $1.box[3] }) {
        if let last = out.last?.first, w.box[3] - last.box[3] < 0.3 * max(last.height, w.height) { out[out.count - 1].append(w) } else { out.append([w]) }
    }
    return out.map { $0.sorted { $0.box[0] < $1.box[0] } }
}

/// Una cella larga più colonne con dentro più valori staccati («1995 19 52 49»): ogni parola va nella colonna della sua fascia.
private func splitByColumns(_ c: SeenCell, _ words: [PrintedWord], _ bands: [Int: (Double, Double)]) -> [(cell: SeenCell, words: [PrintedWord])] {
    let own = (c.column..<c.column + max(1, c.columnCount)).compactMap { k in bands[k].map { (column: k, band: $0) } }
    guard c.columnCount > 1, own.count >= 2, words.filter({ isTableValue($0.text) }).count >= 2,
          printedLines(words).contains(where: { l in zip(l, l.dropFirst()).contains { $1.box[0] - $0.box[2] > 0.9 * max($0.height, $1.height) } }) else { return [(c, words)] }
    var parts: [Int: [PrintedWord]] = [:]
    for w in words {
        guard let k = own.min(by: { distance(w.midX, $0.band) < distance(w.midX, $1.band) }) else { return [(c, words)] }
        parts[k.column, default: []].append(w)
    }
    guard parts.count >= 2 else { return [(c, words)] }
    return (c.column..<c.column + c.columnCount).map { k in
        (SeenCell(row: c.row, rowCount: c.rowCount, column: k, columnCount: 1, box: box(of: parts[k] ?? []) ?? []), parts[k] ?? [])
    }
}

/// Una cella alta più righe con dentro scritte staccate, ognuna all'altezza della sua riga (due paesi, uno sotto l'altro): si divide allo stacco.
private func splitByRows(_ c: SeenCell, _ words: [PrintedWord], _ bands: [Int: (Double, Double)]) -> [(cell: SeenCell, words: [PrintedWord])] {
    let own = (c.row..<c.row + max(1, c.rowCount)).compactMap { k in bands[k].map { (row: k, band: $0) } }
    let lines = printedLines(words)
    // Il testo sta tutto all'altezza dell'ultima riga di molte («Totale» in fondo a una colonna vuota): è di quella riga, non di quelle sopra.
    let last = c.row + c.rowCount - 1
    if c.rowCount >= 3, c.columnCount == 1, own.count == c.rowCount, !words.isEmpty,
       words.allSatisfy({ w in own.min { distance(w.midY, $0.band) < distance(w.midY, $1.band) }!.row == last }) {
        return [(SeenCell(row: c.row, rowCount: c.rowCount - 1, column: c.column, columnCount: 1, box: []), []),
                (SeenCell(row: last, rowCount: 1, column: c.column, columnCount: 1, box: c.box), words)]
    }
    guard c.rowCount > 1, own.count >= 2, lines.count >= 2 else { return [(c, words)] }
    var groups: [(row: Int, words: [PrintedWord])] = []
    var before: [PrintedWord]?
    for l in lines {
        let y = l.map(\.midY).reduce(0, +) / Double(l.count), h = l.map(\.height).max()!
        let row = own.min { distance(y, $0.band) < distance(y, $1.band) }!.row
        let gap = before.map { l.map { $0.box[1] }.min()! - $0.map { $0.box[3] }.max()! } ?? 0
        if let last = groups.last, gap <= 0.6 * h || row <= last.row { groups[groups.count - 1].words += l } else { groups.append((groups.isEmpty ? c.row : row, l)) }
        before = l
    }
    guard groups.count >= 2 else { return [(c, words)] }
    return groups.enumerated().map { i, g in
        let end = i + 1 < groups.count ? groups[i + 1].row : c.row + c.rowCount
        return (SeenCell(row: g.row, rowCount: end - g.row, column: c.column, columnCount: c.columnCount, box: box(of: g.words) ?? []), g.words)
    }
}

private func box(of words: [PrintedWord]) -> [Double]? {
    guard !words.isEmpty else { return nil }
    return [words.map { $0.box[0] }.min()!, words.map { $0.box[1] }.min()!, words.map { $0.box[2] }.max()!, words.map { $0.box[3] }.max()!]
}

/// Senza le righe e le colonne in cui nessuna cella ha del testo: chi le percorre sentirebbe solo «vuota».
private func withoutEmptyLines(_ cells: [TableGrid.Cell], rows: Int, columns: Int) -> (cells: [TableGrid.Cell], rows: Int, columns: Int) {
    func starts(_ n: Int, _ used: Set<Int>) -> [Int] { var k = -1; return (0..<n).map { if used.contains($0) { k += 1 }; return k } }
    let usedRows = Set(cells.filter { !$0.text.isEmpty }.map(\.row)), usedColumns = Set(cells.filter { !$0.text.isEmpty }.map(\.column))
    let r = starts(rows, usedRows), c = starts(columns, usedColumns)
    var out: [TableGrid.Cell] = []
    for x in cells {
        let rr = Set((x.row..<x.row + x.rowCount).filter(usedRows.contains).map { r[$0] }), cc = Set((x.column..<x.column + x.columnCount).filter(usedColumns.contains).map { c[$0] })
        guard let r0 = rr.min(), let c0 = cc.min() else { continue }
        out.append(TableGrid.Cell(row: r0, rowCount: rr.count, column: c0, columnCount: cc.count, text: x.text))
    }
    return (out.sorted { ($0.row, $0.column) < ($1.row, $1.column) }, usedRows.count, usedColumns.count)
}

private func distance(_ x: Double, _ band: (Double, Double)) -> Double { max(0, band.0 - x, x - band.1) }

/// Le parole riunite in righe stampate.
func printedLines(_ words: [PrintedWord]) -> [[PrintedWord]] {
    var out: [(top: Double, bottom: Double, words: [PrintedWord])] = []
    for w in words.sorted(by: { $0.midY < $1.midY }) {
        if let last = out.last, w.midY <= last.bottom, (last.top + last.bottom) / 2 >= w.box[1] { out[out.count - 1].words.append(w) }
        else { out.append((w.box[1], w.box[3], [w])) }
    }
    return out.map { $0.words.sorted { $0.box[0] < $1.box[0] } }
}

/// Le righe di una cella nell'ordine del PDF: ne comincia una quando si torna indietro. I riquadri di PDFKit sono più alti dell'interlinea, e in una cella
/// fitta la geometria da sola (`printedLines`) mescolerebbe due righe. Se l'ordine del PDF non scende, valgono le righe della geometria. Una scritta
/// verticale (parole più alte che larghe) resta com'è nel PDF.
func readingLines(_ words: [PrintedWord]) -> [[PrintedWord]] {
    let long = words.filter { $0.text.count >= 3 }
    if !long.isEmpty, 2 * long.filter({ $0.height > 1.3 * ($0.box[2] - $0.box[0]) }).count > long.count { return [words] }
    var lines: [[PrintedWord]] = []
    var right = -Double.infinity
    for w in words {
        guard let line = lines.last, let before = line.last else { lines = [[w]]; right = w.box[2]; continue }
        let bottom = line.map { $0.box[3] }.max()!
        if w.box[0] >= before.box[0], abs(w.box[3] - bottom) <= 0.6 * max(w.height, before.height) {
            lines[lines.count - 1].append(w)
        } else {
            if w.box[3] < bottom - 1 {   // si risale: vale solo se si passa a una colonna a fianco
                guard w.box[0] >= right - 1 else { return printedLines(words) }
                right = w.box[2]
            }
            lines.append([w])
        }
        right = max(right, w.box[2])
    }
    return lines
}

/// Le righe di una cella in un testo solo. Una parola spezzata si ricuce come nel flusso (`joinLines`); ma davanti a una cifra, a una parentesi o a una
/// maiuscola il trattino resta, perché lì di solito è suo: «Hi-Mtf», «N-(fenil…)». Tranne in una parola tutta maiuscola, spezzata dopo una vocale.
private func cellText(_ lines: [String]) -> String {
    func capitals(_ s: Substring) -> Bool { s.count >= 2 && s.allSatisfy { $0.isUppercase } }
    return lines.filter { !$0.isEmpty }.reduce("") { out, line in
        guard endsWithLetterHyphen(out), line.first?.isLowercase != true else { return joinLines([out, line]) }
        let before = out.dropLast().split(whereSeparator: { !$0.isLetter }).last ?? "", after = line.prefix(while: \.isLetter)
        let broken = capitals(before) && capitals(after) && "AEIOU".contains(before.last ?? " ")
        return broken ? joinLines([out, line]) : out + line
    }
}

/// Le righe d'intestazione: quelle in testa senza valori, prima della prima riga che ne ha; anni e numeri d'ordine («2023», «(1)») non sono valori lì, e
/// nemmeno «N» o «%». E se la prima colonna dà il nome alle righe: è quasi tutta testo, anni o intervalli («2000–2012»).
func tableHeaders(_ cells: [TableGrid.Cell], rows: Int, columns: Int) -> (rows: Int, names: Bool) {
    func year(_ s: String) -> Bool {
        let d = s.filter(\.isNumber)
        return (d.count == 4 && (d.hasPrefix("19") || d.hasPrefix("20"))) || (s.count <= 4 && s.hasPrefix("(") && s.hasSuffix(")"))
    }
    func value(_ s: String) -> Bool {
        !year(s) && s.split(separator: " ").allSatisfy { w in isTableValue(String(w)) || (w.count <= 1 && !w.allSatisfy { $0.isLetter || "%€$£#".contains($0) }) }
    }
    var header = 0
    for r in 0..<rows {
        let own = cells.filter { $0.row <= r && r < $0.row + $0.rowCount && !$0.text.isEmpty }
        // I valori della riga, senza la prima colonna, che può portare un numero d'ordine.
        if own.contains(where: { $0.column > 0 && value($0.text) }) { break }
        // Dalla seconda in poi, solo se lì la prima colonna non comincia una riga sua: è vuota, o continua la cella di sopra.
        if r > 0, own.contains(where: { $0.column == 0 && $0.row == r }) { break }
        header = r + 1
    }
    // Nessuna riga di valori: una tabella di parole. L'intestazione è la prima riga.
    if header == rows { header = 1 }
    if header > 4 { header = 1 }
    // I nomi si ripetono e la riga dopo li distingue tutti: è ancora intestazione («Vendite» su tre colonne, e sotto «N», «< 7%», «1973-1979»).
    func names(_ h: Int) -> [String] {
        (0..<columns).map { c in
            var out: [String] = []
            for r in 0..<h {
                guard let x = cells.first(where: { $0.row <= r && r < $0.row + $0.rowCount && $0.column <= c && c < $0.column + $0.columnCount })?.text, !x.isEmpty, out.last != x else { continue }
                out.append(x)
            }
            return out.joined(separator: ", ")
        }.filter { !$0.isEmpty }
    }
    while header > 0, header < min(4, rows - 1), Set(names(header)).count < names(header).count, Set(names(header + 1)).count == names(header + 1).count {
        let own = cells.filter { $0.row == header && !$0.text.isEmpty }
        let wide = cells.contains { $0.row <= header && $0.columnCount >= columns }
        // Comincia una riga sua se nella prima colonna ha un numero d'ordine, o un nome con accanto dei valori.
        let label = own.first { $0.column == 0 }?.text
        let startsRow = label.map { isTableValue($0) && !year($0) } ?? false || label != nil && own.contains { $0.column > 0 && isTableValue($0.text) && !year($0.text) }
        guard own.count >= 2, !wide, !startsRow else { break }
        header += 1
    }
    // Una tabella che continua dalla pagina prima comincia con del testo, non con un'intestazione: un nome di colonna non è lungo due righe.
    if cells.contains(where: { $0.row < header && $0.text.count > 160 }) { header = 0 }
    func range(_ s: String) -> Bool { s.split(whereSeparator: { "-–—".contains($0) }).count == 2 && isTableValue(s) && !s.hasPrefix("-") && !s.hasPrefix("–") && !s.hasPrefix("—") }
    let first = cells.filter { $0.column == 0 && $0.row >= header && !$0.text.isEmpty }
    let named = first.filter { !isTableValue($0.text) || year($0.text) || range($0.text) }
    return (header, first.count >= 2 && Double(named.count) >= 0.7 * Double(first.count))
}
