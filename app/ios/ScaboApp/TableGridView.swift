//
//  TableGridView.swift
//  ScaboApp
//
//  LA TABELLA CELLA PER CELLA su iPhone e iPad (giro 6 del banco di finanza, 28 dicembre 2026; LAYER2 § 12.16, decisione 56). È una tabella di dati
//  del sistema (`UIAccessibilityContainerDataTable`): VoiceOver dice da sé riga, colonna e intestazioni, e i suoi gesti restano quelli di sempre. Si
//  scorre in orizzontale per chi guarda; in verticale scorre la finestra che la contiene.
//

import UIKit
import ScaboCore

final class TableGridView: UIScrollView {

    private let board: TableBoard

    init(grid: TableGrid, language: String, name: String) {
        board = TableBoard(grid: grid, language: language)
        super.init(frame: .zero)
        board.accessibilityLabel = name
        alwaysBounceHorizontal = false
        addSubview(board)
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: TableGridView, _: UITraitCollection) in view.rebuild() }
        // I colori e la nitidezza dello schermo: il disegno è una copia, e va rifatta.
        registerForTraitChanges([ScaboAppearanceTrait.self, UITraitUserInterfaceStyle.self, UITraitAccessibilityContrast.self, UITraitDisplayScale.self]) {
            (view: TableGridView, _: UITraitCollection) in
            view.board.paint(view.traitCollection)
        }
        rebuild()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    private func rebuild() {
        // Coi caratteri di adesso: al cambio le celle non li hanno ancora ricevuti.
        board.layOut(traits: traitCollection)
        contentSize = board.bounds.size
        invalidateIntrinsicContentSize()
    }

    override var intrinsicContentSize: CGSize { CGSize(width: UIView.noIntrinsicMetric, height: board.bounds.height) }

    /// Le celle, per le prove.
    var cellsForTesting: [TableCellView] { board.labels }
    var boardForTesting: UIView & UIAccessibilityContainerDataTable { board }
}

/// Una cella: sa in che righe e colonne sta, e occupa tutto il suo posto nella tabella. Il suo testo, staccato dai bordi e col carattere scelto
/// dall'utente, lo disegna il piano (`TableTiles`); quando il carattere cambia la tabella si ricalcola (`TableBoard.layOut`), quindi il testo ingrandito
/// ci sta sempre.
final class TableCellView: UIView, UIAccessibilityContainerDataTableCell {

    static let padding: CGFloat = 8
    let cell: TableGrid.Cell
    private let style: UIFont.TextStyle

    init(cell: TableGrid.Cell, header: Bool, language: String) {
        self.cell = cell
        style = header ? .headline : .body
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false
        isAccessibilityElement = true
        // «vuota» è una parola dell'app: si dice in italiano anche in un libro inglese, come la riga e la colonna, che le dice VoiceOver.
        SpokenLanguage.set([cell.text.isEmpty ? SpokenPiece(VisualResourceReading.emptyCell, isBook: false) : SpokenPiece(cell.text, isBook: true)],
                           bookLanguage: language, on: self)
        accessibilityTraits = .staticText
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    func text(_ traits: UITraitCollection) -> NSAttributedString {
        NSAttributedString(string: cell.text, attributes: [.font: UIFont.preferredFont(forTextStyle: style, compatibleWith: traits),
                                                           .foregroundColor: UIColor.scaboText.resolvedColor(with: traits)])
    }

    /// Quanto spazio vuole la cella, bordi compresi, se è larga al più `width`.
    func size(within width: CGFloat, traits: UITraitCollection) -> CGSize {
        let box = text(traits).boundingRect(with: CGSize(width: max(1, width - 2 * Self.padding), height: .greatestFiniteMagnitude),
                                            options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        return CGSize(width: box.width.rounded(.up) + 2 * Self.padding + 1, height: box.height.rounded(.up) + 2 * Self.padding + 1)
    }

    func accessibilityRowRange() -> NSRange { NSRange(location: cell.row, length: cell.rowCount) }
    func accessibilityColumnRange() -> NSRange { NSRange(location: cell.column, length: cell.columnCount) }

    /// Il cursore di VoiceOver porta in vista la cella, anche se è fuori dallo schermo di lato.
    override func accessibilityElementDidBecomeFocused() {
        super.accessibilityElementDidBecomeFocused()
        var view = superview
        while let v = view {
            if let scroll = v as? UIScrollView { scroll.scrollRectToVisible(scroll.convert(bounds.insetBy(dx: -8, dy: -8), from: self), animated: false) }
            view = v.superview
        }
    }
}

/// Quello che si vede della tabella, disegnato a mattonelle: il sistema tiene in memoria solo quelle in vista. Un piano unico, più ogni cella per conto
/// suo, col testo molto ingrandito arriverebbe a centinaia di megabyte per una tabella di quaranta righe. Le mattonelle si disegnano fuori dal filo
/// principale, quindi il disegno è una copia ferma: cambia solo tutta insieme.
private nonisolated final class TableTiles: CATiledLayer, @unchecked Sendable {

    struct Picture: @unchecked Sendable {
        var cells: [(frame: CGRect, text: NSAttributedString)] = []
        var line: CGColor?
    }

    private let lock = NSLock()
    private var current = Picture()
    var picture: Picture {
        get { lock.withLock { current } }
        set { lock.withLock { current = newValue } }
    }

    override class func fadeDuration() -> CFTimeInterval { 0 }

    override func draw(in context: CGContext) {
        let picture = self.picture, tile = context.boundingBoxOfClipPath, padding: CGFloat = 8
        UIGraphicsPushContext(context)
        defer { UIGraphicsPopContext() }
        for c in picture.cells where c.frame.intersects(tile) {
            if let line = picture.line {
                context.setStrokeColor(line)
                context.setLineWidth(1)
                context.stroke(c.frame.insetBy(dx: 0.5, dy: 0.5))
            }
            c.text.draw(with: c.frame.insetBy(dx: padding, dy: padding), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
        }
    }
}

/// Il piano della tabella, col contenitore di accessibilità.
private final class TableBoard: UIView, UIAccessibilityContainerDataTable {

    override class var layerClass: AnyClass { TableTiles.self }

    let labels: [TableCellView]
    private let grid: TableGrid

    init(grid: TableGrid, language: String) {
        self.grid = grid
        labels = grid.cells.map { TableCellView(cell: $0, header: $0.row < grid.headerRows || ($0.column == 0 && grid.namesRows), language: language) }
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false
        labels.forEach(addSubview)
        accessibilityContainerType = .dataTable
        accessibilityElements = labels
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// Le colonne larghe quanto il loro testo, fino a un massimo che cresce col carattere; le righe alte quanto serve.
    func layOut(traits: UITraitCollection) {
        let widest = UIFontMetrics(forTextStyle: .body).scaledValue(for: 240, compatibleWith: traits)
        var widths = Array(repeating: CGFloat(44), count: grid.columns), heights = Array(repeating: CGFloat(44), count: grid.rows)
        for l in labels where l.cell.columnCount == 1 {
            widths[l.cell.column] = max(widths[l.cell.column], l.size(within: widest, traits: traits).width)
        }
        func width(_ c: TableGrid.Cell) -> CGFloat { widths[c.column..<c.column + c.columnCount].reduce(0, +) }
        func height(_ l: TableCellView) -> CGFloat {
            l.size(within: width(l.cell), traits: traits).height
        }
        for l in labels where l.cell.rowCount == 1 { heights[l.cell.row] = max(heights[l.cell.row], height(l)) }
        for l in labels where l.cell.rowCount > 1 {
            // Una cella alta più righe: se non ci sta, si allarga l'ultima.
            let have = heights[l.cell.row..<l.cell.row + l.cell.rowCount].reduce(0, +)
            heights[l.cell.row + l.cell.rowCount - 1] += max(0, height(l) - have)
        }
        let xs = widths.reduce(into: [CGFloat(0)]) { $0.append($0.last! + $1) }, ys = heights.reduce(into: [CGFloat(0)]) { $0.append($0.last! + $1) }
        for l in labels {
            let c = l.cell
            l.frame = CGRect(x: xs[c.column], y: ys[c.row], width: xs[c.column + c.columnCount] - xs[c.column], height: ys[c.row + c.rowCount] - ys[c.row])
        }
        bounds = CGRect(x: 0, y: 0, width: xs.last!, height: ys.last!)
        frame.origin = .zero
        paint(traits)
    }

    /// Prepara il disegno coi colori e i caratteri di adesso.
    func paint(_ traits: UITraitCollection) {
        guard let tiles = layer as? TableTiles else { return }
        let scale = traits.displayScale > 0 ? traits.displayScale : 2
        tiles.contentsScale = scale
        tiles.tileSize = CGSize(width: 512 * scale, height: 512 * scale)
        tiles.picture = TableTiles.Picture(cells: labels.map { ($0.frame, $0.text(traits)) }, line: UIColor.scaboSeparator.resolvedColor(with: traits).cgColor)
        tiles.setNeedsDisplay()
    }

    // MARK: La tabella di dati

    private func label(row: Int, column: Int) -> TableCellView? {
        labels.first { l in
            l.cell.row <= row && row < l.cell.row + l.cell.rowCount && l.cell.column <= column && column < l.cell.column + l.cell.columnCount
        }
    }

    func accessibilityDataTableCellElement(forRow row: Int, column: Int) -> (any UIAccessibilityContainerDataTableCell)? { label(row: row, column: column) }
    func accessibilityRowCount() -> Int { grid.rows }
    func accessibilityColumnCount() -> Int { grid.columns }

    func accessibilityHeaderElements(forColumn column: Int) -> [any UIAccessibilityContainerDataTableCell]? {
        var out: [TableCellView] = []
        for r in 0..<grid.headerRows {
            if let l = label(row: r, column: column), !l.cell.text.isEmpty, !out.contains(where: { $0 === l }) { out.append(l) }
        }
        return out.isEmpty ? nil : out
    }

    func accessibilityHeaderElements(forRow row: Int) -> [any UIAccessibilityContainerDataTableCell]? {
        // La prima colonna, e la seconda dove la prima da sola non distingue la riga (`TableGrid.rowNames`).
        let names = grid.rowNames(row).compactMap { label(row: $0.row, column: $0.column) }
        return names.isEmpty ? nil : names
    }
}
