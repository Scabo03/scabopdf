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
import ScaboAtmosphere
import ScaboChain
import ScaboCore

final class HomeViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, DecoratedScreen {

    private let tableView: UITableView = ScaboTableView(frame: .zero, style: .insetGrouped)
    private var service: LibraryService { .shared }
    /// Il fondo decorato (decisione 48): dietro a tutto, invisibile a VoiceOver e ai tocchi.
    private(set) var backdrop: ScreenBackdrop!
    /// Lo spazio per la scritta di un'intestazione: la riga è larga quanto la tabella meno i suoi margini, e la scritta rientra di 16 punti
    /// nelle righe strette, di 20 nelle altre (misurati su iPhone e iPad, iOS 26.5 e 27; una prova li confronta con la riga vera).
    static func workspacesRoom(tableWidth: CGFloat, tableMargin: CGFloat) -> CGFloat {
        let row = tableWidth - 2 * tableMargin
        return row - 2 * (row >= 400 ? 20 : 16)
    }

    /// La decorazione fra i Recenti e i Workspaces. La tabella ricrea l'intestazione a ogni aggiornamento; la decorazione passa dall'una
    /// all'altra, così la sua luce continua.
    let sectionDivider = DecorationView(frame: .zero)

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
        view.backgroundColor = .scaboPage
        navigationController?.navigationBar.prefersLargeTitles = true

        // L'identificatore serve alla guida (decisione 47); VoiceOver non lo dice.
        navigationItem.rightBarButtonItem = .scabo(
            symbol: "plus", label: LibraryWording.importDocument, hint: "Apre la scelta di un file PDF dal dispositivo",
            identifier: "home.importa", target: self, action: #selector(importTapped))

        // Ingresso alla schermata Tag globali (§ 5.6): gestione dei tag e vista globale dei
        // segnalibri per tag su tutta la libreria.
        let tagsItem = UIBarButtonItem.scabo(
            symbol: "tag", label: "Tag", hint: "Gestisci i tag e trova i segnalibri per tag", target: self, action: #selector(tagsTapped))

        // Split screen (§ 11.1): attivabile dalla Home, SOLO su iPad. Su iPhone non si offre.
        if UIDevice.current.userInterfaceIdiom == .pad {
            let splitItem = UIBarButtonItem.scabo(
                symbol: "rectangle.split.2x1", label: "Affianca due documenti", hint: "Apre due documenti in split screen",
                target: self, action: #selector(splitTapped))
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
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "empty")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        backdrop = ScreenBackdrop(owner: self, behind: tableView)
        backdrop.companions = [sectionDivider]
    }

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
        let header = WorkspacesHeaderView(divided: !recents.isEmpty || offerCount > 0 || fromMacCount > 0, divider: sectionDivider)
        header.onNewWorkspace = { [weak self] in self?.newWorkspaceTapped() }
        header.room = { [weak tableView] in
            guard let tableView else { return (0, .current) }
            return (HomeViewController.workspacesRoom(tableWidth: tableView.bounds.width, tableMargin: tableView.layoutMargins.left), tableView.traitCollection)
        }
        return header
    }

    /// L'intestazione «Recenti» la crea il sistema: riceve solo la sua zona calma.
    func tableView(_ tableView: UITableView, willDisplayHeaderView view: UIView, forSection section: Int) {
        guard Section(rawValue: section) == .recents, let header = view as? UITableViewHeaderFooterView else { return }
        let calm = CalmBandView()
        var background = UIBackgroundConfiguration.clear()
        background.customView = calm
        header.backgroundConfiguration = background
        header.layoutIfNeeded()
        func labels(_ v: UIView) -> [UILabel] { v.subviews.flatMap { ($0 as? UILabel).map { [$0] } ?? labels($0) } }
        calm.around = labels(header).filter { !($0.text ?? "").isEmpty }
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
    private let button = UIButton(configuration: .plain())
    /// La decorazione fra la sezione di sopra e questa (decisione 48), sopra la scritta.
    private let divider: DecorationView
    private let calm = CalmBandView()
    private let divided: Bool
    /// I due elementi che VoiceOver legge, nell'ordine (§ 12.1): il testo «Workspaces», poi il tasto. Sono elementi
    /// d'accessibilità nostri, con la cornice delle viste vere; le viste vere sono nascoste all'accessibilità. Con le viste
    /// vere esposte la tabella le elencava DUE volte, al loro posto e di nuovo in fondo alla lista (misura del giro
    /// «accessibilità e completamento», 2026-10-18: con o senza elenco esplicito, intestazione di tabella o vista semplice).
    private var titleElement: ViewBackedElement!
    private var buttonElement: ViewBackedElement!

    /// `divided`: sopra c'è un'altra sezione, e fra le due ci sta la decorazione.
    init(divided: Bool, divider: DecorationView) {
        self.divided = divided
        self.divider = divider
        super.init(reuseIdentifier: nil)
        titleLabel.text = "Workspaces"
        titleLabel.textColor = .scaboText
        titleLabel.font = UIFont.preferredFont(forTextStyle: .headline)
        titleLabel.adjustsFontForContentSizeCategory = true
        titleLabel.numberOfLines = 0
        // Non comprimere mai il testo sotto la sua altezza intrinseca: evita il clip verticale
        // dell'intestazione (rilevato dall'audit di accessibilità come «Text clipped»).
        titleLabel.setContentCompressionResistancePriority(.required, for: .vertical)
        titleLabel.translatesAutoresizingMaskIntoConstraints = false
        titleLabel.isAccessibilityElement = false

        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: "plus")
        config.title = "Nuovo workspace"
        config.titleLineBreakMode = .byWordWrapping
        config.imagePadding = 6
        config.contentInsets = NSDirectionalEdgeInsets(top: 9, leading: 14, bottom: 9, trailing: 14)
        button.configuration = config
        button.applyScaboLook(ScaboButtonLook(
            radius: 12, backgroundInsets: NSDirectionalEdgeInsets(top: Self.inset, leading: 0, bottom: Self.inset, trailing: 0), overDecorations: true))
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.translatesAutoresizingMaskIntoConstraints = false
        button.isAccessibilityElement = false
        button.accessibilityElementsHidden = true   // anche l'etichetta interna del tasto: la tabella la elencherebbe a sé
        button.addAction(UIAction { [weak self] _ in self?.onNewWorkspace?() }, for: .touchUpInside)

        calm.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(calm)
        contentView.addSubview(divider)   // la sua cornice si calcola in `layoutSubviews`: occupa lo spazio che c'è già
        contentView.addSubview(titleLabel)
        contentView.addSubview(button)
        calm.around = [titleLabel, button]
        titleTop = titleLabel.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 8)
        NSLayoutConstraint.activate([
            calm.topAnchor.constraint(equalTo: contentView.topAnchor),
            calm.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            calm.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            calm.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            titleLabel.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            titleTop,
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
        // Di fianco al titolo, com'era: l'altezza dell'intestazione è quella del titolo, e l'area del tasto ne esce di poco.
        besideTitle = [
            titleLabel.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -8),
            button.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            button.centerYAnchor.constraint(equalTo: titleLabel.centerYAnchor),
            button.leadingAnchor.constraint(greaterThanOrEqualTo: titleLabel.trailingAnchor, constant: 8),
        ]
        // Sotto il titolo, sempre a destra, quando di fianco non ci sta: col testo più grande, su un iPhone, la parola «Workspaces» si
        // spezzava a metà.
        belowTitle = [
            titleLabel.trailingAnchor.constraint(lessThanOrEqualTo: contentView.layoutMarginsGuide.trailingAnchor),
            button.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 4),
            button.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            button.leadingAnchor.constraint(greaterThanOrEqualTo: contentView.layoutMarginsGuide.leadingAnchor),
            button.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -6),
        ]
        registerForTraitChanges([ScaboAppearanceTrait.self, UITraitPreferredContentSizeCategory.self]) { (header: WorkspacesHeaderView, _: UITraitCollection) in
            header.arrange()
        }
        arrange()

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

    private static let inset: CGFloat = 4
    private var titleTop: NSLayoutConstraint!
    private var besideTitle: [NSLayoutConstraint] = []
    private var belowTitle: [NSLayoutConstraint] = []

    private var isDecorated: Bool { divided && traitCollection.scaboAppearance.decorations != .none }

    /// La decorazione sta nello spazio che c'era già fra l'ultima riga e questa intestazione; le servono solo otto punti in più, perché
    /// dal tasto resti la distanza di una zona calma. Senza decorazioni ogni cosa è dov'era; fa eccezione, con e senza, il testo
    /// grande su uno schermo stretto, dove il tasto scende sotto il titolo (prima spezzava la parola).
    private func arrange() {
        titleTop.constant = 8 + (isDecorated ? 8 : 0)
        let beside = fitsBeside
        let (wanted, other) = beside ? (besideTitle, belowTitle) : (belowTitle, besideTitle)
        if !wanted[0].isActive {
            NSLayoutConstraint.deactivate(other)
            NSLayoutConstraint.activate(wanted)
        }
        setNeedsLayout()
    }

    /// Lo spazio per il titolo e il tasto, e i tratti con cui misurarli: li dice la tabella. La vista stessa non lo sa quando le si chiede
    /// l'altezza (la larghezza chiesta è quella della tabella, i margini sono provvisori): misurare in un modo e disporsi in un altro
    /// lascerebbe un vuoto.
    var room: (() -> (width: CGFloat, traits: UITraitCollection))?

    override func systemLayoutSizeFitting(_ targetSize: CGSize, withHorizontalFittingPriority h: UILayoutPriority, verticalFittingPriority v: UILayoutPriority) -> CGSize {
        arrange()
        return super.systemLayoutSizeFitting(targetSize, withHorizontalFittingPriority: h, verticalFittingPriority: v)
    }

    /// Il titolo e il tasto, ciascuno su una riga sola, stanno affiancati? Su un iPhone, alla dimensione di serie sì; due taglie più in su no.
    private var fitsBeside: Bool {
        guard let (width, traits) = room?(), width > 0 else { return true }
        func font(_ style: UIFont.TextStyle) -> UIFont { .preferredFont(forTextStyle: style, compatibleWith: traits) }
        func wide(_ text: String, _ style: UIFont.TextStyle) -> CGFloat { ceil((text as NSString).size(withAttributes: [.font: font(style)]).width) }
        // Il tasto: la scritta, i margini (14 per lato), l'icona (1,3 volte il carattere, misurata) e lo spazio fra le due. Più quattro punti
        // d'avanzo per gli arrotondamenti: al limite il titolo andrebbe a capo a metà parola. Con l'avanzo, alla dimensione di serie anche
        // gli iPhone più stretti tengono titolo e tasto affiancati, come prima.
        return wide("Workspaces", .headline) + 8 + wide("Nuovo workspace", .body) + 28 + font(.body).pointSize * 1.3 + 6 + 4 <= width
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        arrange()   // il tratto dell'aspetto arriva con la finestra
    }

    /// Lo spazio vuoto fra la riga di sopra e questa intestazione.
    private var spaceAbove: CGFloat {
        let bottoms = (superview as? UITableView)?.visibleCells.map(\.frame.maxY).filter { $0 <= frame.minY + 1 } ?? []
        guard let bottom = bottoms.max(), frame.minY - bottom < 40 else { return 18 }
        return max(0, frame.minY - bottom)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if divider.superview !== contentView {
            // è già passata all'intestazione nuova: questa sta per sparire
        } else if isDecorated {
            contentView.layoutIfNeeded()   // il titolo e il tasto prendono posto qui: prima, le loro cornici sono ancora quelle vecchie
            // Fino a dodici punti dalla forma del tasto e dal titolo: la stessa distanza di ogni zona calma.
            let end = min(button.frame.minY + Self.inset, titleLabel.frame.minY) - DecorationRequest.calmMargin
            let above = spaceAbove
            divider.frame = CGRect(x: 0, y: -above, width: contentView.bounds.width, height: max(12, above + end)).integral
            divider.show(DecorationRequest(place: .divider, size: divider.bounds.size, calm: [], appearance: traitCollection.scaboAppearance,
                                           scale: traitCollection.displayScale))
        } else {
            divider.show(nil)
        }
        calm.setNeedsLayout()   // la scritta e il tasto possono essersi spostati
        // L'etichetta interna del tasto (creata dal tasto stesso) resta fuori dall'accessibilità: la tabella elenca a parte
        // le etichette accessibili delle intestazioni, anche dentro un tasto nascosto.
        func mute(_ v: UIView) { for sub in v.subviews { sub.isAccessibilityElement = false; mute(sub) } }
        mute(button)
    }

    // L'area del tasto è di 44 punti ed esce di poco dall'intestazione: si tocca anche lì.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool {
        super.point(inside: point, with: event) || button.point(inside: button.convert(point, from: self), with: event)
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        let local = button.convert(point, from: self)
        return button.point(inside: local, with: event) ? button.hitTest(local, with: event) : super.hitTest(point, with: event)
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
