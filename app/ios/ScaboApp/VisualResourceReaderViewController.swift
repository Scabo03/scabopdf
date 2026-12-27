//
//  VisualResourceReaderViewController.swift
//  ScaboApp
//
//  LA RISORSA APERTA (LAYER2 § 12.16, decisione 56): la finestra di «Leggi la tabella» e «Leggi le scritte». Nella lettura una tabella o un
//  grafico è un elemento solo, e lo swipe porta al testo dopo; chi vuole le sue scritte entra qui, le ascolta riga per riga e con «Chiudi»
//  (o Esc, o lo scrub a due dita) torna sull'elemento da cui è partito. Le parole sono quelle del PDF, nell'ordine in cui sono stampate.
//

import UIKit
import ScaboCore

final class VisualResourceReaderViewController: UIViewController, UITableViewDataSource {

    private let payload: VisualResourcePayload
    /// Il testo dell'elemento nella lettura: il tipo e la didascalia.
    private let heading: String
    private let rows: [String]
    /// La lingua del libro (WCAG 3.1.1), la stessa del testo della lettura.
    private let language: String
    /// Alla chiusura: il cursore torna sull'elemento della lettura.
    private let onClose: () -> Void
    private let tableView: UITableView = ScaboTableView(frame: .zero, style: .insetGrouped)
    private var closed = false

    init(payload: VisualResourcePayload, heading: String, language: String, onClose: @escaping () -> Void) {
        self.payload = payload
        self.heading = heading
        self.rows = payload.content.map(VisualResourceReading.spokenRows) ?? []
        self.language = language
        self.onClose = onClose
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// Presenta la risorsa sopra la lettura.
    static func present(from presenter: UIViewController, payload: VisualResourcePayload, heading: String, language: String,
                        onClose: @escaping () -> Void) {
        let reader = VisualResourceReaderViewController(payload: payload, heading: heading, language: language, onClose: onClose)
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
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "cell")
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        tableView.layoutIfNeeded()
        UIAccessibility.post(notification: .screenChanged, argument: tableView.cellForRow(at: IndexPath(row: 0, section: 0)) ?? tableView)
    }

    /// Chiusa trascinando il foglio verso il basso: il cursore torna lo stesso alla lettura.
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
        onClose()
    }

    override func accessibilityPerformEscape() -> Bool {
        close()
        return true
    }

    // MARK: - Righe: la testata (tipo, didascalia, pagina), poi le righe stampate

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { section == 0 ? 1 : rows.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.textProperties.numberOfLines = 0
        config.secondaryTextProperties.numberOfLines = 0
        if indexPath.section == 0 {
            config.text = heading
            config.secondaryText = VisualResourceReading.page(of: payload)
            cell.accessibilityLabel = heading
            cell.accessibilityValue = VisualResourceReading.page(of: payload)
            cell.accessibilityTraits = .header
        } else {
            config.text = rows[indexPath.row]
            cell.accessibilityLabel = rows[indexPath.row]
            cell.accessibilityValue = nil
            cell.accessibilityTraits = .staticText
        }
        cell.isAccessibilityElement = true
        cell.accessibilityLanguage = language
        cell.contentConfiguration = config
        cell.selectionStyle = .none
        return cell
    }

    /// Le righe a voce, per le prove.
    var rowsForTesting: [String] { rows }
}

// Esc = «Chiudi» (EscapeKey.swift).
extension VisualResourceReaderViewController: EscapeClosable {
    func performEscapeAction() { close() }
}
