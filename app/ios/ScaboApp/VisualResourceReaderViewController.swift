//
//  VisualResourceReaderViewController.swift
//  ScaboApp
//
//  LA RISORSA APERTA (LAYER2 § 12.16, decisione 56): la finestra di «Leggi la tabella» e «Leggi le scritte». Nella lettura una tabella o un
//  grafico è un elemento solo, e lo swipe porta al testo dopo; chi vuole le sue scritte entra qui, e con «Chiudi» (o Esc, o lo scrub a due dita)
//  torna sull'elemento da cui è partito. Le parole sono sempre quelle del PDF.
//
//  Una tabella si percorre CELLA PER CELLA, con la navigazione delle tabelle del sistema (`TableGridView`), se si divide in celle
//  (`TableGridReader`: si fa all'apertura, di solito in meno di un secondo). Prima della tabella si dice quanto fidarsi. Con «Riga per riga» si torna
//  alle righe com'è stampata, che è anche il modo delle tabelle che non si dividono e delle scritte di grafici e figure.
//

import UIKit
import ScaboChain
import ScaboCore

final class VisualResourceReaderViewController: UIViewController, UITableViewDataSource {

    /// Chi divide la tabella in celle; `nil` dove non c'è da dividere (grafici, figure, prove).
    typealias CellsProvider = @Sendable () async -> TableGridReader.Outcome

    private enum Mode { case preparing, cells, rows }

    private let payload: VisualResourcePayload
    /// Il testo dell'elemento nella lettura: il tipo e la didascalia.
    private let heading: String
    private let rows: [String]
    /// La lingua del libro (WCAG 3.1.1), la stessa del testo della lettura: vale per le sue parole, non per quelle dell'app (`SpokenLanguage`).
    private let language: String
    /// Alla chiusura: il cursore torna sull'elemento della lettura.
    private let onClose: () -> Void
    private let cells: CellsProvider?
    private var grid: TableGrid?
    /// Perché la tabella si legge riga per riga, se non è una scelta di chi legge.
    private var note: String?
    private var mode: Mode
    private var work: Task<Void, Never>?
    private let tableView: UITableView = ScaboTableView(frame: .zero, style: .insetGrouped)
    private let cellsScroll = UIScrollView()
    private let cellsStack = UIStackView()
    private var closed = false
    private var appeared = false

    init(payload: VisualResourcePayload, heading: String, language: String, cells: CellsProvider? = nil, onClose: @escaping () -> Void) {
        self.payload = payload
        self.heading = heading
        if let content = payload.content { rows = VisualResourceReading.spokenRows(content) } else { rows = [] }
        self.language = language
        if payload.kind == .table, let cells {
            self.cells = cells
            mode = .preparing
        } else {
            self.cells = nil
            mode = .rows
        }
        self.onClose = onClose
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// Presenta la risorsa sopra la lettura.
    static func present(from presenter: UIViewController, payload: VisualResourcePayload, heading: String, language: String,
                        cells: CellsProvider? = nil, onClose: @escaping () -> Void) {
        let reader = VisualResourceReaderViewController(payload: payload, heading: heading, language: language, cells: cells, onClose: onClose)
        let nav = UINavigationController(rootViewController: reader)
        nav.modalPresentationStyle = .formSheet
        presenter.present(nav, animated: Motion.animated())
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = VisualResourceReading.title(for: payload)
        view.backgroundColor = .scaboPage
        view.accessibilityIdentifier = "risorsa.lettore"
        navigationItem.rightBarButtonItem = .scabo(title: "Chiudi", identifier: "risorsa.chiudi", main: true) { [weak self] in self?.close() }
        tableView.dataSource = self
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "cell")
        cellsStack.axis = .vertical
        cellsStack.spacing = 12
        cellsStack.translatesAutoresizingMaskIntoConstraints = false
        cellsScroll.addSubview(cellsStack)
        for v in [tableView, cellsScroll] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
            NSLayoutConstraint.activate([
                v.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), v.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                v.trailingAnchor.constraint(equalTo: view.trailingAnchor), v.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            ])
        }
        let content = cellsScroll.contentLayoutGuide, frame = cellsScroll.frameLayoutGuide
        NSLayoutConstraint.activate([
            cellsStack.topAnchor.constraint(equalTo: content.topAnchor, constant: 16), cellsStack.bottomAnchor.constraint(equalTo: content.bottomAnchor, constant: -24),
            cellsStack.leadingAnchor.constraint(equalTo: content.leadingAnchor, constant: 20), cellsStack.trailingAnchor.constraint(equalTo: content.trailingAnchor, constant: -20),
            cellsStack.widthAnchor.constraint(equalTo: frame.widthAnchor, constant: -40),
        ])
        show(mode, moveCursor: false)
        guard let cells else { return }
        work = Task { [weak self] in
            let outcome = await cells()
            guard !Task.isCancelled else { return }
            self?.receive(outcome)
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        appeared = true
        moveCursorToTheTop()
    }

    /// Chiusa anche trascinando il foglio verso il basso: il cursore torna lo stesso alla lettura.
    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        if navigationController?.isBeingDismissed ?? isBeingDismissed { finish() }
    }

    private func close() {
        dismiss(animated: Motion.animated()) { [weak self] in self?.finish() }
    }

    private func finish() {
        guard !closed else { return }
        closed = true
        work?.cancel()
        onClose()
    }

    override func accessibilityPerformEscape() -> Bool {
        close()
        return true
    }

    // MARK: - I due modi

    private func receive(_ outcome: TableGridReader.Outcome) {
        // Chi nel frattempo ha scelto le righe ci resta: le celle si aggiungono al comando, senza spostargli il cursore.
        let waiting = mode == .preparing
        switch outcome {
        case .grid(let g):
            grid = g
            fillCells(g)
            if waiting { show(.cells, moveCursor: true) } else {
                updateToggle()
                UIAccessibility.post(notification: .announcement, argument: VisualResourceReading.cellsReady)
            }
        case .late, .noGrid, .otherWords, .noPage:
            note = switch outcome {
            case .late: VisualResourceReading.lateCells
            case .noPage: VisualResourceReading.noPage
            default: VisualResourceReading.noCells
            }
            // Chi sta già leggendo le righe lo sente, senza che l'elenco si rifaccia sotto il cursore.
            if waiting { show(.rows, moveCursor: true) } else { UIAccessibility.post(notification: .announcement, argument: note) }
        }
    }

    private func show(_ mode: Mode, moveCursor: Bool) {
        self.mode = mode
        cellsScroll.isHidden = mode != .cells
        tableView.isHidden = mode == .cells
        if mode != .cells { tableView.reloadData() }
        updateToggle()
        if moveCursor && appeared { moveCursorToTheTop() }
    }

    /// Il comando che passa dall'uno all'altro modo; mentre le celle si preparano si può già scegliere di leggere le righe.
    private func updateToggle() {
        let other: (title: String, mode: Mode)? = switch mode {
        case .preparing, .cells: (VisualResourceReading.byRows, .rows)
        case .rows: grid == nil ? nil : (VisualResourceReading.byCells, .cells)
        }
        guard let other else {
            navigationItem.leftBarButtonItem = nil
            return
        }
        let target = other.mode
        navigationItem.leftBarButtonItem = .scabo(title: other.title, identifier: "risorsa.modo", main: false) { [weak self] in
            self?.show(target, moveCursor: true)
        }
    }

    private func moveCursorToTheTop() {
        view.layoutIfNeeded()
        let first: Any? = mode == .cells ? cellsStack.arrangedSubviews.first : tableView.cellForRow(at: IndexPath(row: 0, section: 0))
        UIAccessibility.post(notification: .screenChanged, argument: first ?? view)
    }

    private func fillCells(_ g: TableGrid) {
        cellsStack.arrangedSubviews.forEach { $0.removeFromSuperview() }
        func add(_ pieces: [SpokenPiece], _ style: UIFont.TextStyle, identifier: String? = nil, color: UIColor = .scaboText) -> UILabel {
            let l = UILabel()
            l.text = pieces.map(\.text).joined()
            l.numberOfLines = 0
            l.font = .preferredFont(forTextStyle: style)
            l.adjustsFontForContentSizeCategory = true
            l.textColor = color
            SpokenLanguage.set(pieces, bookLanguage: language, on: l)
            l.accessibilityIdentifier = identifier
            cellsStack.addArrangedSubview(l)
            return l
        }
        func app(_ text: String) -> [SpokenPiece] { [SpokenPiece(text, isBook: false)] }
        func book(_ text: String) -> [SpokenPiece] { [SpokenPiece(text, isBook: true)] }
        let head = add(ReadingSpeech.resourcePieces(heading), .headline, identifier: "risorsa.testata")
        head.accessibilityTraits = .header
        head.accessibilityValue = VisualResourceReading.page(of: payload)
        _ = add(app(VisualResourceReading.cellsSummary(g)), .subheadline, color: .scaboTextSecondary)
        _ = add(app(VisualResourceReading.cellsReliability(g)), .subheadline, identifier: "risorsa.affidabilita", color: .scaboTextSecondary)
        for t in g.above { _ = add(book(t), .body) }
        let table = TableGridView(grid: g, language: language, name: VisualResourceReading.title(for: payload))
        table.accessibilityIdentifier = "risorsa.celle"
        cellsStack.addArrangedSubview(table)
        for t in g.below { _ = add(book(t), .body) }
    }

    // MARK: - Righe: la testata (tipo, didascalia, pagina), un avviso se serve, poi le righe stampate

    private var notice: String? { mode == .preparing ? VisualResourceReading.preparingCells : note }

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? (notice == nil ? 1 : 2) : (mode == .preparing ? 0 : rows.count)
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.textProperties.numberOfLines = 0
        config.secondaryTextProperties.numberOfLines = 0
        cell.accessibilityValue = nil
        cell.accessibilityTraits = .staticText
        let pieces: [SpokenPiece]
        switch (indexPath.section, indexPath.row) {
        case (0, 0):
            pieces = ReadingSpeech.resourcePieces(heading)
            config.secondaryText = VisualResourceReading.page(of: payload)
            cell.accessibilityValue = VisualResourceReading.page(of: payload)
            cell.accessibilityTraits = .header
        case (0, _):
            pieces = [SpokenPiece(notice ?? "", isBook: false)]
        default:
            pieces = [SpokenPiece(rows[indexPath.row], isBook: true)]
        }
        config.text = pieces.map(\.text).joined()
        SpokenLanguage.set(pieces, bookLanguage: language, on: cell)
        cell.isAccessibilityElement = true
        cell.contentConfiguration = config
        cell.selectionStyle = .none
        return cell
    }

    /// Le righe a voce, per le prove.
    var rowsForTesting: [String] { rows }
    var gridViewForTesting: TableGridView? { cellsScroll.isHidden ? nil : cellsStack.arrangedSubviews.compactMap { $0 as? TableGridView }.first }
    var otherModeForTesting: String? { navigationItem.leftBarButtonItem == nil ? nil : mode == .rows ? VisualResourceReading.byCells : VisualResourceReading.byRows }
    var textsForTesting: [String] { cellsStack.arrangedSubviews.compactMap { ($0 as? UILabel)?.text } }
}

// Esc = «Chiudi» (EscapeKey.swift).
extension VisualResourceReaderViewController: EscapeClosable {
    func performEscapeAction() { close() }
}
