//
//  GlobalBookmarksViewController.swift
//  ScaboApp
//
//  La vista GLOBALE dei segnalibri per tag su tutta la libreria (§ 5.6): si raggiunge dalla
//  schermata Tag globali cliccando un tag. In alto la griglia di tag (§ 5.5) preselezionata col tag
//  scelto, con la stessa logica additiva "o": selezionarne altri allarga la lista. In basso la lista
//  dei segnalibri che portano almeno uno dei tag selezionati, ciascuno con il documento di
//  provenienza e la posizione. Doppio tap su una voce apre il documento al punto del segnalibro.
//

import UIKit
import ScaboCore

final class GlobalBookmarksViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let store: LibraryStore
    private let initialTagIds: Set<String>

    private let tagGrid = TagGridView()
    private let tableView: UITableView = ScaboTableView(frame: .zero, style: .plain)
    private let emptyLabel = UILabel()

    private var items: [LibraryStore.GlobalBookmark] = []

    init(store: LibraryStore, initialTagIds: Set<String>) {
        self.store = store
        self.initialTagIds = initialTagIds
        super.init(nibName: nil, bundle: nil)
        self.title = "Segnalibri per tag"
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .scaboPage

        tagGrid.translatesAutoresizingMaskIntoConstraints = false
        tagGrid.configure(tags: store.tags(), selected: initialTagIds)
        tagGrid.onSelectionChanged = { [weak self] _ in self?.reloadList() }

        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "gbm")

        emptyLabel.translatesAutoresizingMaskIntoConstraints = false
        emptyLabel.font = .preferredFont(forTextStyle: .body)
        emptyLabel.adjustsFontForContentSizeCategory = true
        emptyLabel.textColor = .scaboTextSecondary
        emptyLabel.textAlignment = .center
        emptyLabel.numberOfLines = 0
        emptyLabel.text = "Nessun segnalibro per i tag selezionati."

        let gridHeader = UILabel()
        gridHeader.font = .preferredFont(forTextStyle: .headline)
        gridHeader.adjustsFontForContentSizeCategory = true
        gridHeader.textColor = .scaboText
        gridHeader.text = "Filtra per tag"
        gridHeader.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(gridHeader)
        view.addSubview(tagGrid)
        view.addSubview(tableView)
        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            gridHeader.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            gridHeader.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            gridHeader.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tagGrid.topAnchor.constraint(equalTo: gridHeader.bottomAnchor, constant: 8),
            tagGrid.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            tagGrid.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),

            tableView.topAnchor.constraint(equalTo: tagGrid.bottomAnchor, constant: 12),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: tableView.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: tableView.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            emptyLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
        ])
        // Il fondo sobrio dell'atmosfera (terza tappa dell'overhaul). Il titolo del filtro, la griglia dei tag e la scritta della lista vuota
        // stanno sul fondo, senza riquadro: hanno la loro zona calma.
        backdrop = ScreenBackdrop(owner: self, behind: tableView, sober: true)
        // Il titolo del filtro e la griglia come una zona sola: la cima del disegno si ferma sotto tutti e due, non in mezzo alla griglia.
        backdrop.extraCalm = { [weak self, weak gridHeader] in
            guard let self else { return [] }
            let filtro = gridHeader.map { $0.frame.union(self.tagGrid.frame) } ?? self.tagGrid.frame
            return [filtro, self.emptyLabel.isHidden ? nil : self.emptyLabel.frame].compactMap { $0 }
        }

        reloadList()
    }

    private var backdrop: ScreenBackdrop!

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        backdrop.update()
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        backdrop.screenIsVisible(true)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        backdrop.screenIsVisible(false)   // se a coprirla è un libro, il disegno si libera (`DecorationsCover`)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadList()  // riflette eventuali eliminazioni fatte altrove
    }

    private func reloadList() {
        items = store.bookmarksAcrossLibrary(withAnyTag: tagGrid.selectedTagIds)
        emptyLabel.isHidden = !items.isEmpty
        // La scritta della lista vuota compare o sparisce: la sua zona calma con lei.
        backdrop?.update()
        tableView.reloadData()
    }

    // MARK: - Table

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { items.count }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "gbm", for: indexPath)
        let item = items[indexPath.row]
        var config = cell.defaultContentConfiguration()
        config.text = item.bookmark.displayTitle
        var sub = item.document.title
        if let page = item.bookmark.originalPage { sub += " · pagina \(page)" }
        let orphan = item.bookmark.isOrphan == true
        if orphan { sub = "Da ricollocare · " + sub }
        config.secondaryText = sub
        config.secondaryTextProperties.numberOfLines = 0
        config.textProperties.numberOfLines = 0
        cell.contentConfiguration = config
        cell.accessibilityTraits = .button
        var label = "\(item.bookmark.displayTitle), in \(item.document.title)"
        if let page = item.bookmark.originalPage { label += ", pagina \(page)" }
        if orphan {
            label += ", da ricollocare: il passo non è stato ritrovato dopo la rielaborazione, il salto porta all'inizio della pagina d'origine"
        }
        cell.accessibilityLabel = label
        cell.accessibilityHint = "Doppio tap per aprire il documento al segnalibro"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        let item = items[indexPath.row]
        DocumentOpener.open(
            documentId: item.document.id, from: self,
            focusAnchor: .init(anchorSegmentId: item.bookmark.anchorSegmentId,
                               orderIndexHint: item.bookmark.orderIndexHint,
                               isOrphan: item.bookmark.isOrphan == true,
                               originalPage: item.bookmark.originalPage))
    }
}
