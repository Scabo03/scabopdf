//
//  HomeViewController.swift
//  ScaboApp
//
//  La Home (§ 12.1): dall'alto verso il basso, i RECENTI (i documenti aperti più di recente,
//  indipendentemente dal contenitore) e i WORKSPACES (i contenitori di primo livello), con il tasto
//  per creare un nuovo workspace allineato all'intestazione "Workspaces". In barra di navigazione,
//  il tasto + di importazione (§ 12.8). Toccando un recente si riapre il documento AL PUNTO DI
//  LETTURA (§ 2.5); toccando un workspace si entra nel contenitore.
//
//  ── Accessibilità (criterio sovrano) ────────────────────────────────────────────────────────
//
//  Lista a sezioni con intestazioni marcate come header (navigabili dal rotore). Ogni riga espone
//  due elementi consecutivi — riquadro + Opzioni (§ 12.4, vedi `LibraryRowCell`). L'intestazione
//  "Workspaces" espone, subito dopo il testo, il tasto "Nuovo workspace" (§ 12.1). Ordine di lettura
//  logico dall'alto in basso; nessun elemento muto.
//

import UIKit
import ScaboChain
import ScaboCore

final class HomeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private let tableView = UITableView(frame: .zero, style: .insetGrouped)
    private var service: LibraryService { .shared }

    private var recents: [ArchivedDocument] = []
    private var workspaces: [Workspace] = []

    private enum Section: Int, CaseIterable { case fromMac, offer, recents, workspaces }
    /// Letture preparate sul Mac arrivate e in attesa di decisione (§ 12.12, giro del 2026-10-16).
    private var fromMacCount = 0
    private var observingArrivals = false
    /// Libri che possono ricevere la lettura migliore (+ quelli in attesa di conferma): § 12.13.
    private var offerCount = 0
    private var offerEligible = 0
    private var offerPending = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        // Il titolo della SCHERMATA, non quello della scheda: `title` lo copierebbe anche sulla scheda, che si chiama
        // «Home» (§ 12.1; prima si leggeva «ScaboPDF» due volte, titolo e scheda).
        navigationItem.title = LibraryWording.homeTitle
        view.backgroundColor = .systemBackground
        navigationController?.navigationBar.prefersLargeTitles = true

        let importItem = UIBarButtonItem(
            barButtonSystemItem: .add, target: self, action: #selector(importTapped))
        importItem.accessibilityLabel = LibraryWording.importDocument
        importItem.accessibilityHint = "Apre la scelta di un file PDF dal dispositivo"
        importItem.accessibilityIdentifier = "home.importa"   // per la guida (decisione 47); VoiceOver non lo dice
        navigationItem.rightBarButtonItem = importItem

        // Ingresso alla schermata Tag globali (§ 5.6): gestione dei tag e vista globale dei
        // segnalibri per tag su tutta la libreria.
        let tagsItem = UIBarButtonItem(
            image: UIImage(systemName: "tag"), style: .plain, target: self, action: #selector(tagsTapped))
        tagsItem.accessibilityLabel = "Tag"
        tagsItem.accessibilityHint = "Gestisci i tag e trova i segnalibri per tag"

        // Split screen (§ 11.1): attivabile dalla Home, SOLO su iPad. Su iPhone non si offre.
        if UIDevice.current.userInterfaceIdiom == .pad {
            let splitItem = UIBarButtonItem(
                image: UIImage(systemName: "rectangle.split.2x1"), style: .plain,
                target: self, action: #selector(splitTapped))
            splitItem.accessibilityLabel = "Affianca due documenti"
            splitItem.accessibilityHint = "Apre due documenti in split screen"
            navigationItem.leftBarButtonItems = [tagsItem, splitItem]
        } else {
            navigationItem.leftBarButtonItem = tagsItem
        }

        #if DEBUG
        // Porta d'import di sviluppo dell'arco ultrafocus (debito temporaneo, vedi
        // UltrafocusDevImport.swift): assente per costruzione dalle build Release.
        let ultrafocusItem = UIBarButtonItem(
            image: UIImage(systemName: "wrench.and.screwdriver"), style: .plain,
            target: self, action: #selector(ultrafocusTapped))
        ultrafocusItem.accessibilityLabel = "Ultrafocus, porta di sviluppo"
        ultrafocusItem.accessibilityHint = "Apre un frammento rielaborato dall'officina Mac"
        navigationItem.leftBarButtonItems =
            (navigationItem.leftBarButtonItems ?? []) + [ultrafocusItem]
        #endif

        tableView.dataSource = self
        tableView.delegate = self
        // Intestazioni di sezione auto-dimensionanti (l'intestazione "Workspaces" cresce col Dynamic
        // Type senza clip del testo): serve una stima > 0 perché `automaticDimension` funzioni.
        tableView.estimatedSectionHeaderHeight = 44
        tableView.register(LibraryRowCell.self, forCellReuseIdentifier: LibraryRowCell.reuseId)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "empty")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if !observingArrivals {
            observingArrivals = true
            NotificationCenter.default.addObserver(forName: ReceivedReadings.didChange, object: nil, queue: .main) { [weak self] _ in
                self?.reload()
            }
        }
        reload()
    }

    #if DEBUG
    /// Seme del test UI «libro già presente» (UITestSeeding.swift): la Home importa il file identico al
    /// primo apparire, senza il picker di sistema. Assente in Release.
    private var didRunDuplicateImportSeed = false
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard CommandLine.arguments.contains("-uiTestSeedDuplicateImport"), !didRunDuplicateImportSeed else { return }
        didRunDuplicateImportSeed = true
        DocumentOpener.importFileForUITest(at: UITestSeeding.duplicateImportFileURL, from: self) { [weak self] in self?.reload() }
    }
    #endif

    private func reload() {
        ReceivedReadings.collectArrivals()   // le letture trascinate col cavo o lasciate da «Apri con» in Inbox
        fromMacCount = ReceivedReadings.pending().count
        offerPending = ReprocessOffer.pendingConfirmation().count   // pulisce anche le copie di elaborazioni interrotte
        offerEligible = ReprocessOffer.eligibleDocuments().filter { !service.hasPreviousReading(forDocumentId: $0.id) }.count
        offerCount = offerEligible + offerPending
        recents = service.store.recents(limit: 5)
        workspaces = service.store.state.workspaces
        tableView.reloadData()
    }

    // MARK: - Azioni

    #if DEBUG
    @objc private func ultrafocusTapped() {
        let nav = UINavigationController(
            rootViewController: UltrafocusDevImportViewController(style: .insetGrouped))
        present(nav, animated: true)
    }
    #endif

    @objc private func importTapped() {
        DocumentOpener.startImport(from: self, into: nil) { [weak self] in self?.reload() }
    }

    @objc private func tagsTapped() {
        navigationController?.pushViewController(
            TagsScreenViewController(store: service.store), animated: true)
    }

    /// Attivazione split dalla Home (§ 11.1): si scelgono i due documenti (sinistra, poi destra),
    /// poi si presenta lo split. All'uscita (chiusura di una metà) il documento che resta si apre a
    /// schermo intero.
    @objc private func splitTapped() {
        DocumentChooserViewController.present(from: self) { [weak self] leftId in
            guard let self else { return }
            DocumentChooserViewController.present(from: self) { [weak self] rightId in
                guard let self else { return }
                SplitScreenViewController.present(
                    leftDocumentId: leftId, rightDocumentId: rightId, restoring: nil, from: self
                ) { [weak self] survivorId in
                    self?.dismiss(animated: true) {
                        guard let self else { return }
                        DocumentOpener.open(documentId: survivorId, from: self) { [weak self] in self?.reload() }
                    }
                }
            }
        }
    }

    @objc private func newWorkspaceTapped() {
        LibraryDialogs.prompt(
            title: "Nuovo workspace", message: "Un workspace raggruppa e organizza i tuoi documenti.",
            placeholder: "Nome del workspace", confirmTitle: "Crea", from: self) { [weak self] name in
                self?.service.store.createWorkspace(name: name)
                self?.reload()
            }
    }

    private func openWorkspace(_ ws: Workspace) {
        let vc = ContainerViewController(ref: .workspace(ws.id))
        navigationController?.pushViewController(vc, animated: true)
    }

    private func workspaceOptions(_ ws: Workspace) {
        let sheet = UIAlertController(title: ws.name, message: nil, preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Rinomina", style: .default) { [weak self] _ in
            guard let self else { return }
            LibraryDialogs.prompt(
                title: "Rinomina workspace", message: nil, initialText: ws.name,
                placeholder: "Nome del workspace", from: self) { name in
                    self.service.store.renameWorkspace(id: ws.id, to: name)
                    self.reload()
                }
        })
        sheet.addAction(UIAlertAction(title: "Crea nuova cartella", style: .default) { [weak self] _ in
            guard let self else { return }
            LibraryDialogs.prompt(
                title: "Nuova cartella", message: nil, placeholder: "Nome della cartella",
                confirmTitle: "Crea", from: self) { name in
                    self.service.store.createFolder(inWorkspace: ws.id, name: name)
                    self.reload()
                }
        })
        sheet.addAction(UIAlertAction(title: "Elimina", style: .destructive) { [weak self] _ in
            guard let self else { return }
            LibraryDialogs.confirm(
                title: "Eliminare il workspace?",
                message: "Il workspace «\(ws.name)» e la sua organizzazione vengono rimossi. I file "
                    + "contenuti restano nell'archivio e trovabili dalla Ricerca.",
                confirmTitle: "Elimina", from: self) {
                    self.service.store.deleteWorkspace(id: ws.id)
                    self.reload()
                }
        })
        sheet.addAction(UIAlertAction(title: "Annulla", style: .cancel))
        FileOptions.configurePopover(sheet, in: self)
        present(sheet, animated: true)
    }

    // MARK: - Table data

    func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section)! {
        case .fromMac: return fromMacCount > 0 ? 1 : 0            // solo se è arrivata una lettura dal Mac
        case .offer: return offerCount > 0 ? 1 : 0                // riga discreta, solo se c'è qualcosa
        case .recents: return recents.count                       // sezione assente se vuota (header nil)
        case .workspaces: return max(workspaces.count, 1)         // almeno la riga "nessun workspace"
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section)! {
        case .fromMac, .offer: return nil
        case .recents: return recents.isEmpty ? nil : "Recenti"
        case .workspaces: return nil   // header custom (con il tasto Nuovo workspace)
        }
    }

    func tableView(_ tableView: UITableView, viewForHeaderInSection section: Int) -> UIView? {
        guard Section(rawValue: section) == .workspaces else { return nil }
        let header = WorkspacesHeaderView()
        header.onNewWorkspace = { [weak self] in self?.newWorkspaceTapped() }
        return header
    }

    func tableView(_ tableView: UITableView, heightForHeaderInSection section: Int) -> CGFloat {
        Section(rawValue: section) == .workspaces ? UITableView.automaticDimension : UITableView.automaticDimension
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch Section(rawValue: indexPath.section)! {
        case .fromMac:
            return fromMacCell(at: indexPath)
        case .offer:
            return offerCell(at: indexPath)
        case .recents:
            return fileCell(recents[indexPath.row], at: indexPath)
        case .workspaces:
            if workspaces.isEmpty {
                let cell = tableView.dequeueReusableCell(withIdentifier: "empty", for: indexPath)
                var config = cell.defaultContentConfiguration()
                cell.accessoryType = .none
                cell.accessibilityTraits = .none
                cell.accessibilityIdentifier = nil
                config.text = "Nessun workspace"
                config.secondaryText = "Crea un workspace per organizzare i tuoi documenti."
                config.textProperties.numberOfLines = 0
                config.secondaryTextProperties.numberOfLines = 0
                cell.contentConfiguration = config
                cell.selectionStyle = .none
                return cell
            }
            return workspaceCell(workspaces[indexPath.row], at: indexPath)
        }
    }

    /// La riga dell'offerta di rielaborazione (§ 12.13): apre l'elenco, non rielabora nulla da sé.
    /// Cella standard a più righe (niente testo tagliato), selezionabile con un doppio tap.
    private func offerCell(at indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "empty", for: indexPath)
        var config = cell.defaultContentConfiguration()
        var parts: [String] = []
        if offerEligible > 0 {
            parts.append(offerEligible == 1 ? "Lettura migliore disponibile per un libro" : "Lettura migliore disponibile per \(offerEligible) libri")
        }
        if offerPending > 0 {
            parts.append(offerPending == 1 ? "un libro rielaborato da confermare" : "\(offerPending) libri rielaborati da confermare")
        }
        config.text = parts.joined(separator: "; ")
        config.secondaryText = "Apre l'elenco: ogni libro si rielabora solo se lo scegli tu."
        config.textProperties.numberOfLines = 0
        config.secondaryTextProperties.numberOfLines = 0
        config.image = UIImage(systemName: "arrow.triangle.2.circlepath")
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        cell.selectionStyle = .default
        cell.accessibilityTraits = .button
        cell.accessibilityIdentifier = "home.offer"
        return cell
    }

    /// La riga delle letture arrivate dal Mac (§ 12.12): apre l'elenco, non applica nulla da sé.
    private func fromMacCell(at indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "empty", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.text = fromMacCount == 1 ? "Una lettura arrivata dal Mac" : "\(fromMacCount) letture arrivate dal Mac"
        config.secondaryText = "Apre l'elenco: ogni lettura si applica al suo libro solo se lo confermi tu."
        config.textProperties.numberOfLines = 0
        config.secondaryTextProperties.numberOfLines = 0
        config.image = UIImage(systemName: "laptopcomputer.and.arrow.down")
        cell.contentConfiguration = config
        cell.accessoryType = .disclosureIndicator
        cell.selectionStyle = .default
        cell.accessibilityTraits = .button
        cell.accessibilityIdentifier = "home.fromMac"
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        switch Section(rawValue: indexPath.section) {
        case .fromMac:
            navigationController?.pushViewController(ReceivedListViewController(style: .insetGrouped), animated: true)
        case .offer:
            navigationController?.pushViewController(ReprocessListViewController(style: .insetGrouped), animated: true)
        default:
            return
        }
    }

    private func fileCell(_ doc: ArchivedDocument, at indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LibraryRowCell.reuseId, for: indexPath) as! LibraryRowCell
        cell.configure(
            title: doc.title,
            detail: LibraryFormatting.fileDetail(doc),
            accessibilityText: LibraryFormatting.fileAccessibility(doc),
            openHint: LibraryFormatting.fileOpenHint,
            symbolName: "doc.text",
            optionsHint: LibraryFormatting.fileOptionsHint)
        cell.onOpen = { [weak self] in
            guard let self else { return }
            DocumentOpener.open(documentId: doc.id, from: self, onClosed: { self.reload() })
        }
        cell.onOptions = { [weak self] in
            guard let self else { return }
            FileOptions.present(document: doc, context: .recents, from: self) { self.reload() }
        }
        return cell
    }

    private func workspaceCell(_ ws: Workspace, at indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: LibraryRowCell.reuseId, for: indexPath) as! LibraryRowCell
        cell.configure(
            title: ws.name,
            detail: LibraryFormatting.workspaceDetail(ws),
            accessibilityText: "\(ws.name), workspace, \(LibraryFormatting.workspaceDetail(ws))",
            openHint: LibraryFormatting.workspaceOpenHint,
            symbolName: "square.stack.3d.up",
            optionsHint: "Rinomina, crea cartella, o elimina il workspace")
        cell.onOpen = { [weak self] in self?.openWorkspace(ws) }
        cell.onOptions = { [weak self] in self?.workspaceOptions(ws) }
        return cell
    }
}

// MARK: - Intestazione "Workspaces" con il tasto Nuovo workspace (§ 12.1)

private final class WorkspacesHeaderView: UITableViewHeaderFooterView {
    /// L'azione del tasto «Nuovo workspace».
    var onNewWorkspace: (() -> Void)?
    private let titleLabel = UILabel()
    private let button = UIButton(type: .system)
    /// I due elementi che VoiceOver legge, nell'ordine (§ 12.1): il testo «Workspaces», poi il tasto. Sono elementi
    /// d'accessibilità nostri, con la cornice delle viste vere; le viste vere sono nascoste all'accessibilità. Con le viste
    /// vere esposte la tabella le elencava DUE volte, al loro posto e di nuovo in fondo alla lista (misura del giro
    /// «accessibilità e completamento», 2026-10-18: con o senza elenco esplicito, intestazione di tabella o vista semplice).
    private var titleElement: ViewBackedElement!
    private var buttonElement: ViewBackedElement!

    init() {
        super.init(reuseIdentifier: nil)
        titleLabel.text = "Workspaces"
        titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        // Non comprimere mai il testo sotto la sua altezza intrinseca: evita il clip verticale
        // dell'intestazione (rilevato dall'audit di accessibilità come «Text clipped»).
        titleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.isAccessibilityElement = false

        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "plus.circle")
        config.title = "Nuovo workspace"
        config.imagePadding = 6
        button.configuration = config
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isAccessibilityElement = false
        button.accessibilityElementsHidden = true   // anche l'etichetta interna del tasto: la tabella la elencherebbe a sé
        button.addAction(UIAction { [weak self] _ in self?.onNewWorkspace?() }, for: .touchUpInside)

        contentView.addSubview(titleLabel)
        contentView.addSubview(button)
        NSLayoutConstraint.activate([
            titleLabel.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8),
            titleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            button.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            button.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            button.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 8),
        ])

        titleElement = ViewBackedElement(accessibilityContainer: self, view: titleLabel)
        buttonElement = ViewBackedElement(accessibilityContainer: self, view: button)
        titleElement.accessibilityLabel = "Workspaces"
        titleElement.accessibilityTraits = .header
        titleElement.accessibilityLanguage = "en"  // «Workspaces» è un termine inglese (WCAG 3.1.2 Language of Parts)
        buttonElement.accessibilityLabel = "Nuovo workspace"
        buttonElement.accessibilityHint = "Crea un nuovo workspace"
        buttonElement.accessibilityTraits = .button
        buttonElement.onActivate = { [weak self] in self?.onNewWorkspace?() }
        // `as Any` esplicito: è la stessa conversione di prima (il valore resta com'è), detta apertamente (avviso del compilatore).
        accessibilityElements = [titleElement as Any, buttonElement as Any]
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        // L'etichetta interna del tasto (creata dal tasto stesso) resta fuori dall'accessibilità: la tabella elenca a parte
        // le etichette accessibili delle intestazioni, anche dentro un tasto nascosto.
        func mute(_ v: UIView) { for sub in v.subviews { sub.isAccessibilityElement = false; mute(sub) } }
        mute(button)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }
}

/// Un elemento d'accessibilità con la cornice (sempre attuale) di una vista vera; se ha un'azione, la esegue come il tasto
/// vero (VoiceOver, Controllo vocale, Controllo interruttori, Accesso completo da tastiera passano da `accessibilityActivate`).
private final class ViewBackedElement: UIAccessibilityElement {
    private weak var view: UIView?
    var onActivate: (() -> Void)?

    init(accessibilityContainer container: Any, view: UIView) {
        self.view = view
        super.init(accessibilityContainer: container)
    }

    override var accessibilityFrame: CGRect {
        get { view.map { UIAccessibility.convertToScreenCoordinates($0.bounds, in: $0) } ?? .zero }
        set {}
    }

    override func accessibilityActivate() -> Bool {
        guard let onActivate else { return false }
        onActivate()
        return true
    }
}
