//
//  FinestraHome.swift
//  ScaboMacLettura — la HOME dell'app Mac (giro «app unica per Mac, tappa A», 2026-11-08; LAYER2 § 12.1, DISEGNO_LETTURA_MAC
//  § 6.2), nella forma più vicina all'iPad che la tappa permette. L'ordine di lettura è quello della Home dell'iPad per quanto
//  vale sul Mac: il titolo della finestra («ScaboPDF», come la schermata dell'iPad), i comandi della barra («Importa un
//  documento», e la finestra in più, «Modelli e officina»), poi il contenuto: l'elenco dei libri dal più recentemente aperto,
//  ogni riga detta con le parole delle righe dell'iPad (ScaboChain `LibraryFormatting`). Un libro si apre con Invio, col
//  doppio clic o dal menu «Libro»; si elimina dal menu «Libro» o dal menu contestuale della riga, con la conferma in prosa
//  dell'iPad. Un PDF o un atto XML trascinato sulla finestra si importa. Workspace, cartelle, Recenti a sé e Ricerca arrivano
//  con le tappe (DISEGNO § 9).
//
//  Dal 20 dicembre 2026 (decisione 48) la Home ha l'aspetto dell'atmosfera: il fondo decorato dietro a tutto, i libri su riquadri
//  opachi, i comandi come pulsanti pieni o col contorno. La decorazione non è un elemento d'accessibilità e lascia passare i clic.
//
import AppKit
import ScaboAtmosphere
import ScaboChain
import ScaboCore

/// La riga di un libro: un elemento solo per VoiceOver, che dice ciò che dice la riga dell'iPad.
final class CellaLibro: NSTableCellView {
    var documento: ArchivedDocument? { didSet { aggiorna() } }
    /// Il testo della riga (le parole della riga dell'iPad, più provenienza della scansione e segno dell'offerta).
    var riga: String = "" { didSet { aggiorna() } }
    private let testo = NSTextField(labelWithString: "")

    override init(frame: NSRect) {
        super.init(frame: frame)
        testo.translatesAutoresizingMaskIntoConstraints = false
        // Due righe, e i puntini se non bastano: un'etichetta di serie non va a capo e taglia di netto.
        testo.lineBreakMode = .byWordWrapping
        testo.cell?.wraps = true
        testo.cell?.truncatesLastVisibleLine = true
        testo.maximumNumberOfLines = 2
        testo.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        testo.font = .systemFont(ofSize: 15, weight: .medium)
        testo.textColor = .textColor
        testo.setAccessibilityElement(false)
        addSubview(testo)
        textField = testo
        NSLayoutConstraint.activate([
            testo.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            testo.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -8),
            testo.centerYAnchor.constraint(equalTo: centerYAnchor),
        ])
    }
    required init?(coder: NSCoder) { fatalError("non si usa") }

    /// Il colore della scritta, dalla tavolozza, e la sua misura, dal tema.
    var inchiostro: NSColor = .textColor { didSet { testo.textColor = inchiostro } }
    var corpo: CGFloat = MisureMac().corpoElenco {
        didSet { if corpo != oldValue { testo.font = .systemFont(ofSize: corpo, weight: .medium) } }
    }

    private func aggiorna() {
        guard documento != nil else { testo.stringValue = ""; return }
        // Si vede ciò che VoiceOver dice della riga (le parole della riga dell'iPad): una resa sola per chi guarda e chi ascolta.
        testo.stringValue = riga
    }

    override func isAccessibilityElement() -> Bool { true }
    override func accessibilityRole() -> NSAccessibility.Role? { .staticText }
    override func accessibilityValue() -> Any? { documento == nil ? nil : riga }
    override func accessibilityIdentifier() -> String { "home.libro.\(documento?.id ?? "")" }
}

/// Il contenuto della Home: accetta i file trascinati in qualunque punto della finestra (la tabella vuota è piccola).
final class PilaConArrivo: NSStackView {
    /// I file importabili trascinati, tutti: entrano in coda uno dopo l'altro, come con «Apri con».
    var quandoArrivano: (([URL]) -> Void)?
    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        FinestraHome.fileImportabili(sender).isEmpty ? [] : .copy
    }
    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        let urls = FinestraHome.fileImportabili(sender)
        guard !urls.isEmpty else { return false }
        quandoArrivano?(urls)
        return true
    }

    // Il fondo decorato (decisione 48): dietro a tutto, fuori dalla pila e dall'accessibilità.
    let decorazione = DecorationView(frame: .zero)
    /// Chiamata quando cambia qualcosa che il disegno deve sapere: la misura, le scritte, il chiaro o lo scuro.
    var quandoSiDispone: (() -> Void)?

    func mettiDecorazione() {
        decorazione.translatesAutoresizingMaskIntoConstraints = false
        addSubview(decorazione, positioned: .below, relativeTo: nil)
        NSLayoutConstraint.activate([
            decorazione.topAnchor.constraint(equalTo: topAnchor), decorazione.bottomAnchor.constraint(equalTo: bottomAnchor),
            decorazione.leadingAnchor.constraint(equalTo: leadingAnchor), decorazione.trailingAnchor.constraint(equalTo: trailingAnchor),
        ])
    }

    override func layout() {
        super.layout()
        quandoSiDispone?()
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        quandoSiDispone?()
    }
}

/// La finestra della Home: i comandi della barra prima del contenuto nell'ordine di lettura, come la Home dell'iPad (titolo,
/// comandi, contenuto, LAYER2 § 12.1). AppKit mette la barra dopo il contenuto: qui la si porta davanti, senza togliere né
/// aggiungere elementi.
final class FinestraBarraPrima: NSWindow {
    override func accessibilityChildren() -> [Any]? {
        guard let figli = super.accessibilityChildren() else { return nil }
        func eBarra(_ e: Any) -> Bool { (e as? NSAccessibilityProtocol)?.accessibilityRole() == .toolbar }
        return figli.filter(eBarra) + figli.filter { !eBarra($0) }
    }
}

/// La riga di un libro: un riquadro opaco dell'atmosfera, così la scritta ha sempre il suo fondo anche sopra le decorazioni. La
/// scelta si vede come un bordo e una barra, mai come uno sfondo colorato con il testo chiaro (bianco su azzurro, o su grigio quando
/// la finestra non è in primo piano, sotto il contrasto minimo).
final class RigaLibro: NSTableRowView {
    var tavolozza: InterfacePalette? { didSet { needsDisplay = true } }
    override var interiorBackgroundStyle: NSView.BackgroundStyle { .normal }

    private func riquadro(_ dentro: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: bounds.insetBy(dx: dentro, dy: 2 + dentro), xRadius: 10, yRadius: 10)
    }

    override func drawBackground(in dirtyRect: NSRect) {
        guard let t = tavolozza else { return }
        AspettoMac.colore(t.card).setFill()
        riquadro(0).fill()
    }

    override func drawSelection(in dirtyRect: NSRect) {
        guard let t = tavolozza else { return }
        // Un bordo intorno e una barra all'inizio della riga, fuori dal testo: intorno alla scritta resta il suo fondo.
        AspettoMac.colore(t.focus).set()
        let bordo = riquadro(1)
        bordo.lineWidth = 2
        bordo.stroke()
        NSBezierPath(roundedRect: NSRect(x: 4, y: 9, width: 5, height: bounds.height - 18), xRadius: 2, yRadius: 2).fill()
    }

    override func drawSeparator(in dirtyRect: NSRect) {}   // i riquadri si staccano da soli
}

/// La tabella dei libri: Invio apre il libro scelto.
final class TabellaLibri: NSTableView {
    var quandoInvio: (() -> Void)?
    override func keyDown(with event: NSEvent) {
        if event.keyCode == 36 || event.keyCode == 76 { quandoInvio?(); return }   // Invio, Invio del tastierino
        super.keyDown(with: event)
    }
}

@MainActor
public final class FinestraHome: NSWindowController, NSTableViewDataSource, NSTableViewDelegate, NSToolbarDelegate,
                                 NSMenuItemValidation, NSWindowDelegate {
    private let libreria: LibreriaMac
    private let importazione: ImportazioneMac
    private weak var comandi: ComandiApp?
    private let tabella = TabellaLibri()
    private let scorrimento = NSScrollView()
    private let vuota = NSTextField(wrappingLabelWithString: Parole.libreriaVuota)
    private var libri: [ArchivedDocument] = []
    /// L'offerta della lettura migliore (la dà l'app); nil = le voci del menu del libro non compaiono.
    public var offerta: OffertaMac? {
        didSet {
            tabella.menu = menuDelLibro()
            offerta?.quandoArriva = { [weak self] id in self?.mostraArrivo(id) }
            offerta?.quandoSiGuarda = { [weak self] id in if self?.libroArrivato == id { self?.mostraArrivo(nil) } }
            offerta?.quandoNienteDaOffrire = { [weak self] id, testo, subito in self?.mostraEsito(testo, di: id, subito: subito) }
        }
    }
    /// L'avviso «È pronta una lettura migliore…» con «Apri ora», sopra l'elenco (non ruba il fuoco).
    private let avviso = NSTextField(wrappingLabelWithString: "")
    private let apriOra = PulsanteScabo(titolo: ParoleLetturaMigliore.apriOra, prefs: nil)
    private lazy var rigaAvviso: NSStackView = {
        let r = NSStackView(views: [avviso, apriOra])
        r.orientation = .horizontal
        r.spacing = 12
        r.isHidden = true
        return r
    }()
    private var libroArrivato: String?
    /// Le preparazioni finite senza una lettura da offrire, dalla più vecchia: si vedono quando non c'è «Apri ora».
    private var esiti: [(libro: String, testo: String)] = []
    static let importa = NSToolbarItem.Identifier("home.importa")
    static let modelli = NSToolbarItem.Identifier("home.modelli")
    private var osservatoreAspetto: OsservatoreAspetto?
    /// Il contenuto, col fondo decorato (per le prove).
    private(set) var pila: PilaConArrivo!

    public init(libreria: LibreriaMac, importazione: ImportazioneMac, comandi: ComandiApp) {
        self.libreria = libreria
        self.importazione = importazione
        self.comandi = comandi
        let w = FinestraBarraPrima(contentRect: NSRect(x: 120, y: 160, width: 720, height: 520),
                         styleMask: [.titled, .closable, .resizable, .miniaturizable], backing: .buffered, defer: false)
        w.title = LibraryWording.homeTitle
        w.setAccessibilityIdentifier("home.finestra")
        w.isReleasedWhenClosed = false
        w.setFrameAutosaveName("home")
        super.init(window: w)
        w.delegate = self

        let colonna = NSTableColumn(identifier: .init("libro"))
        colonna.title = Parole.elencoLibri
        tabella.addTableColumn(colonna)
        tabella.headerView = nil
        tabella.rowHeight = 52
        tabella.dataSource = self
        tabella.delegate = self
        tabella.target = self
        tabella.doubleAction = #selector(apriLibroSelezionato(_:))
        tabella.quandoInvio = { [weak self] in self?.apriLibroSelezionato(nil) }
        tabella.setAccessibilityLabel(Parole.elencoLibri)
        tabella.setAccessibilityIdentifier("home.libri")
        tabella.registerForDraggedTypes([.fileURL])
        tabella.setDraggingSourceOperationMask(.copy, forLocal: false)
        tabella.menu = menuDelLibro()
        // Le righe hanno il loro riquadro; intorno e sotto si vede il fondo della finestra.
        tabella.backgroundColor = .clear
        tabella.intercellSpacing = NSSize(width: 0, height: 4)
        scorrimento.drawsBackground = false
        scorrimento.documentView = tabella
        scorrimento.hasVerticalScroller = true
        vuota.setAccessibilityIdentifier("home.vuota")
        vuota.font = .systemFont(ofSize: 15, weight: .medium)
        avviso.setAccessibilityIdentifier("home.avviso")
        avviso.font = .systemFont(ofSize: 15, weight: .medium)
        apriOra.target = self
        apriOra.action = #selector(apriOraPremuto)
        apriOra.setAccessibilityIdentifier("home.apriOra")
        apriOra.prefs = libreria.prefs
        let pila = PilaConArrivo(views: [rigaAvviso, vuota, scorrimento])
        self.pila = pila
        pila.quandoArrivano = { [weak importazione] urls in importazione?.importa(urls) }
        pila.registerForDraggedTypes([.fileURL])
        pila.orientation = .vertical
        pila.alignment = .leading
        pila.edgeInsets = NSEdgeInsets(top: 12, left: 16, bottom: 12, right: 16)
        scorrimento.widthAnchor.constraint(equalTo: pila.widthAnchor, constant: -32).isActive = true
        w.contentView = pila
        let barra = NSToolbar(identifier: "home.barra")
        barra.delegate = self
        // «Icona e scritta», con la scritta vuota (vedi sotto). Nel modo «solo icona» macOS dà ai comandi il nome come descrizione invece che
        // come titolo (misurato da fuori il 21 dicembre 2026): VoiceOver deve incontrarli come sempre.
        barra.displayMode = .iconAndLabel
        w.toolbar = barra
        pila.mettiDecorazione()
        pila.decorazione.onMotionChange = { [weak self] si in self?.quandoSiMuovono?(si) }
        pila.quandoSiDispone = { [weak self] in self?.aggiornaAspetto() }
        osservatoreAspetto = OsservatoreAspetto { [weak self] in self?.aggiornaAspetto() }
        libreria.quandoCambia.append { [weak self] in self?.ricarica() }
        // Un libro che ha cambiato lettura non ha più un esito da dire.
        libreria.quandoCambiaLettura.append { [weak self] id in
            guard let self else { return }
            self.esiti.removeAll { $0.libro == id }
            if self.libroArrivato == nil { self.mostraArrivo(nil) }
        }
        ricarica()
        aggiornaAspetto()
    }

    // MARK: L'aspetto (decisione 48)

    private var tavolozza: InterfacePalette?
    private var misure = MisureMac()
    /// Chiamata quando le decorazioni cominciano a muoversi o si fermano: l'app lo annota nel diario della diagnostica.
    public var quandoSiMuovono: ((Bool) -> Void)?

    /// Porta colori e fondo decorato in pari con le scelte, col sistema e con la disposizione della finestra. Si può chiamare spesso:
    /// rifà solo ciò che è cambiato. Non tocca il fuoco né i dati della tabella.
    func aggiornaAspetto() {
        guard let w = window else { return }
        let a = AspettoMac.risolto(libreria.prefs, per: pila.effectiveAppearance)
        if tavolozza != a.palette {
            tavolozza = a.palette
            w.backgroundColor = AspettoMac.colore(a.palette.page)
            vuota.textColor = AspettoMac.colore(a.palette.text)
            avviso.textColor = AspettoMac.colore(a.palette.text)
            tabella.enumerateAvailableRowViews { [weak self] riga, _ in
                (riga as? RigaLibro)?.tavolozza = a.palette
                (riga.view(atColumn: 0) as? CellaLibro).map { self?.colora($0) }
            }
        }
        // Un tema col testo grande ingrandisce anche l'elenco: cambiano solo le misure delle righe, non i dati né la riga scelta.
        let m = AspettoMac.misure(libreria.prefs)
        if misure != m {
            misure = m
            tabella.rowHeight = m.rigaElenco
            for scritta in [vuota, avviso] { scritta.font = .systemFont(ofSize: m.corpoElenco, weight: .medium) }
            tabella.enumerateAvailableRowViews { [weak self] riga, _ in (riga.view(atColumn: 0) as? CellaLibro).map { self?.colora($0) } }
        }
        // Si muove solo quando la Home è la finestra principale: accanto a un libro aperto sta ferma, e mentre si legge non si muove niente.
        // Ferma anche sotto un foglio, per esempio quello di un'elaborazione.
        pila.decorazione.isScreenVisible = w.isVisible && w.isMainWindow && w.attachedSheet == nil
        // Il disegno aspetta la fine di questo giro: le viste dentro la riga dell'avviso prendono posto dopo la pila che le contiene.
        guard !disegnoInAttesa else { return }
        disegnoInAttesa = true
        DispatchQueue.main.async { [weak self] in self?.disegnaDecorazione() }
    }

    private var disegnoInAttesa = false
    /// Vero da quando la Home è stata chiusa (cioè nascosta): il disegno ha lasciato la sua memoria.
    private var nascosta = false

    private func disegnaDecorazione() {
        disegnoInAttesa = false
        guard let w = window, pila.bounds.width > 0, pila.bounds.height > 0 else { return }
        if nascosta {
            guard w.isVisible else { return }
            nascosta = false
        }
        guard !w.inLiveResize else { return }   // trascinando il bordo il disegno cambierebbe a ogni passo: si rifà alla fine
        pila.layoutSubtreeIfNeeded()
        // Le scritte fuori dai riquadri (la frase della libreria vuota, l'avviso) ritagliano la loro zona calma; e una striscia in cima,
        // sotto i comandi della barra, abbastanza alta perché anche gli aloni si spengano prima del bordo e non finiscano di netto.
        let calme = [vuota, avviso, apriOra].filter { !$0.isHiddenOrHasHiddenAncestor }.map { pila.decorazione.convert($0.bounds, from: $0) }
        pila.decorazione.show(DecorationRequest(
            place: .backdrop(sideMargin: 14), size: pila.bounds.size, calm: calme + [CGRect(x: 0, y: 0, width: pila.bounds.width, height: 10)],
            appearance: AspettoMac.risolto(libreria.prefs, per: pila.effectiveAppearance), scale: w.backingScaleFactor))
    }

    private func colora(_ cella: CellaLibro) {
        if let t = tavolozza { cella.inchiostro = AspettoMac.colore(t.text) }
        cella.corpo = misure.corpoElenco
    }

    /// La finestra è comparsa, o lo schermo ha cambiato nitidezza: le decorazioni possono muoversi, o rifarsi alla scala giusta.
    public func windowDidBecomeKey(_ notification: Notification) { aggiornaAspetto() }
    public func windowDidBecomeMain(_ notification: Notification) { aggiornaAspetto() }
    public func windowDidResignMain(_ notification: Notification) { aggiornaAspetto() }
    public func windowWillBeginSheet(_ notification: Notification) { pila.decorazione.isScreenVisible = false }
    public func windowDidEndSheet(_ notification: Notification) { aggiornaAspetto() }
    public func windowDidEndLiveResize(_ notification: Notification) { aggiornaAspetto() }
    public func windowDidChangeBackingProperties(_ notification: Notification) { aggiornaAspetto() }
    public func windowDidChangeOcclusionState(_ notification: Notification) { aggiornaAspetto() }

    required init?(coder: NSCoder) { fatalError("non si usa") }

    public func ricarica() {
        let scelto = tabella.selectedRow >= 0 && tabella.selectedRow < libri.count ? libri[tabella.selectedRow].id : nil
        libri = libreria.libri()
        tabella.reloadData()
        // Il perché di una lettura che non si offre vale finché il libro c'è e non si prepara di nuovo (o finché dalla Home se ne apre uno).
        let prima = esiti.count
        esiti.removeAll { e in libreria.inPreparazione.contains(e.libro) || !libri.contains { $0.id == e.libro } }
        // «Apri ora» vale finché il libro c'è e la sua offerta è in attesa.
        if let id = libroArrivato, !libreria.offerte.libri.contains(id) || !libri.contains(where: { $0.id == id }) { mostraArrivo(nil) }
        if libroArrivato == nil, esiti.count != prima { mostraArrivo(nil) }
        vuota.isHidden = !libri.isEmpty
        if let scelto, let k = libri.firstIndex(where: { $0.id == scelto }) {
            tabella.selectRowIndexes([k], byExtendingSelection: false)
        } else if !libri.isEmpty {
            tabella.selectRowIndexes([0], byExtendingSelection: false)
        }
    }

    // MARK: Tabella

    public func numberOfRows(in tableView: NSTableView) -> Int { libri.count }

    public func tableView(_ tableView: NSTableView, rowViewForRow row: Int) -> NSTableRowView? {
        let r = RigaLibro()
        r.tavolozza = tavolozza
        return r
    }

    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("cella.libro")
        let cella = (tableView.makeView(withIdentifier: id, owner: self) as? CellaLibro) ?? {
            let c = CellaLibro(frame: .zero); c.identifier = id; return c
        }()
        cella.documento = libri[row]
        cella.riga = libreria.rigaDelLibro(libri[row])
        colora(cella)
        return cella
    }

    public func tableView(_ tableView: NSTableView, validateDrop info: NSDraggingInfo, proposedRow row: Int,
                          proposedDropOperation dropOperation: NSTableView.DropOperation) -> NSDragOperation {
        tableView.setDropRow(-1, dropOperation: .on)
        return Self.fileImportabili(info).isEmpty ? [] : .copy
    }

    public func tableView(_ tableView: NSTableView, acceptDrop info: NSDraggingInfo, row: Int,
                          dropOperation: NSTableView.DropOperation) -> Bool {
        guard let primo = Self.fileImportabili(info).first else { return false }
        importazione.importa(primo)
        return true
    }

    static func fileImportabili(_ info: NSDraggingInfo) -> [URL] {
        let urls = info.draggingPasteboard.readObjects(forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]) as? [URL] ?? []
        return urls.filter(ImportazioneMac.importabile)
    }

    // MARK: Il menu del libro (il tasto «Opzioni» dell'iPad, § 12.4)

    private func menuDelLibro() -> NSMenu {
        let m = NSMenu()
        m.addItem(withTitle: Parole.apri, action: #selector(apriLibroSelezionato(_:)), keyEquivalent: "").target = self
        if offerta != nil {
            m.addItem(withTitle: ParoleLetturaMigliore.voceMenuInformazioni, action: #selector(informazioniLibro(_:)), keyEquivalent: "").target = self
            m.addItem(withTitle: ParoleLetturaMigliore.voceMenuOfferta, action: #selector(offertaLibro(_:)), keyEquivalent: "").target = self
            m.addItem(withTitle: ParoleLetturaMigliore.voceMenuPrepara, action: #selector(preparaLetturaMigliore(_:)), keyEquivalent: "").target = self
            m.addItem(withTitle: ParoleLetturaMigliore.voceMenuTieni, action: #selector(tieniNuovaLettura(_:)), keyEquivalent: "").target = self
            m.addItem(withTitle: ParoleLetturaMigliore.voceMenuTorna, action: #selector(tornaLetturaPrecedente(_:)), keyEquivalent: "").target = self
        }
        m.addItem(withTitle: Parole.eliminaConPuntini, action: #selector(eliminaLibroSelezionato(_:)), keyEquivalent: "").target = self
        return m
    }

    // MARK: La lettura migliore (LAYER2 § 12.16, decisione 20)

    @objc public func informazioniLibro(_ sender: Any?) { if let d = libroScelto { offerta?.informazioni(d) } }
    @objc public func offertaLibro(_ sender: Any?) { if let d = libroScelto { offerta?.apriOfferta(d.id) } }
    @objc public func preparaLetturaMigliore(_ sender: Any?) { if let d = libroScelto { offerta?.chiediPreparazione(d) } }
    @objc public func tieniNuovaLettura(_ sender: Any?) { if let d = libroScelto { offerta?.chiediTieni(d.id) } }
    @objc public func tornaLetturaPrecedente(_ sender: Any?) { if let d = libroScelto { offerta?.torna(d.id) } }

    /// Una lettura migliore è arrivata (id), o il suo avviso si toglie (nil) e restano gli esiti delle altre preparazioni, se ce ne sono.
    func mostraArrivo(_ id: String?) {
        libroArrivato = id
        defer { aggiornaAspetto() }   // la zona calma intorno all'avviso
        guard let id, let d = libreria.service.store.document(id: id) else {
            avviso.stringValue = esiti.map(\.testo).joined(separator: "\n")
            apriOra.isHidden = true
            rigaAvviso.isHidden = esiti.isEmpty
            return
        }
        esiti.removeAll { $0.libro == id }
        avviso.stringValue = ParoleLetturaMigliore.arrivata(d.title)
        apriOra.setAccessibilityLabel("\(ParoleLetturaMigliore.apriOra): \(ParoleLetturaMigliore.titoloOfferta(d.title))")
        apriOra.isHidden = false
        rigaAvviso.isHidden = false
    }

    /// Una preparazione è finita senza una lettura da offrire: la frase dell'annuncio anche per chi guarda, una per libro, le ultime tre. Un
    /// «Apri ora» già in vista resta, e la frase viene dopo di lui; se però è la risposta a un gesto (`subito`), si vede sotto la sua: prima chi
    /// premeva la voce di un altro libro la sentiva e basta (29 dicembre 2026).
    func mostraEsito(_ testo: String, di id: String, subito: Bool = false) {
        esiti = (esiti.filter { $0.libro != id } + [(id, testo)]).suffix(3)
        if subito || libroArrivato == nil { mostraArrivo(libroArrivato) }
        if subito, libroArrivato != nil { avviso.stringValue += "\n" + testo }
    }

    @objc private func apriOraPremuto() {
        guard let id = libroArrivato else { return }
        offerta?.apriOfferta(id)
    }

    private var libroScelto: ArchivedDocument? {
        let r = tabella.clickedRow >= 0 ? tabella.clickedRow : tabella.selectedRow
        return r >= 0 && r < libri.count ? libri[r] : nil
    }

    @objc public func apriLibroSelezionato(_ sender: Any?) {
        guard let d = libroScelto else { return }
        if !esiti.isEmpty {
            esiti = []
            if libroArrivato == nil { mostraArrivo(nil) }
        }
        importazione.apri(d.id)
    }

    @objc public func eliminaLibroSelezionato(_ sender: Any?) {
        guard let d = libroScelto, let w = window else { return }
        let a = NSAlert()
        a.alertStyle = .warning
        a.messageText = LibraryWording.definitiveDeleteTitle
        a.informativeText = LibraryWording.definitiveDeleteMessage(title: d.title)
        // Il pulsante sicuro è il predefinito (Invio ed Esc annullano); l'eliminazione si sceglie apposta.
        let annulla = a.addButton(withTitle: DuplicateImport.cancelTitle)
        annulla.keyEquivalent = "\r"
        let elimina = a.addButton(withTitle: LibraryWording.definitiveDeleteAction)
        elimina.hasDestructiveAction = true
        elimina.keyEquivalent = ""
        a.window.setAccessibilityIdentifier("elimina.finestra")
        a.beginSheetModal(for: w) { [weak self] r in
            guard r == .alertSecondButtonReturn else { return }
            self?.libreria.eliminaDefinitivamente(d.id)
        }
    }

    public func validateMenuItem(_ menuItem: NSMenuItem) -> Bool {
        if menuItem.action == #selector(apriLibroSelezionato(_:)) || menuItem.action == #selector(eliminaLibroSelezionato(_:)) {
            return libroScelto != nil && !importazione.occupato
        }
        if let d = libroScelto {
            let s = libreria.service
            switch menuItem.action {
            case #selector(informazioniLibro(_:)): return true
            case #selector(offertaLibro(_:)): return libreria.offertaAperta(d)
            case #selector(preparaLetturaMigliore(_:)):
                return d.sourceKind != "akn" && s.hasArchivedPDF(forDocumentId: d.id) && !libreria.inPreparazione.contains(d.id)
            case #selector(tieniNuovaLettura(_:)), #selector(tornaLetturaPrecedente(_:)): return s.hasPreviousReading(forDocumentId: d.id)
            default: break
            }
        } else if [#selector(informazioniLibro(_:)), #selector(offertaLibro(_:)), #selector(preparaLetturaMigliore(_:)),
                   #selector(tieniNuovaLettura(_:)), #selector(tornaLetturaPrecedente(_:))].contains(menuItem.action) {
            return false
        }
        return true
    }

    // MARK: La barra: i comandi della Home

    public func toolbarDefaultItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.importa, Self.modelli] }
    public func toolbarAllowedItemIdentifiers(_ toolbar: NSToolbar) -> [NSToolbarItem.Identifier] { [Self.importa, Self.modelli] }

    public func toolbar(_ toolbar: NSToolbar, itemForItemIdentifier id: NSToolbarItem.Identifier,
                        willBeInsertedIntoToolbar flag: Bool) -> NSToolbarItem? {
        let item = NSToolbarItem(itemIdentifier: id)
        let (titolo, azione, ident): (String, Selector, String) = id == Self.importa
            ? (LibraryWording.importDocument, #selector(premutoImporta), "home.barra.importa")
            : (Parole.modelliEOfficina, #selector(premutoModelli), "home.barra.modelli")
        let b = PulsanteScabo(titolo: titolo, prefs: libreria.prefs)
        b.target = self
        b.action = azione
        b.setAccessibilityIdentifier(ident)
        // La barra non stringe la scritta: cambiando tema con la finestra aperta la tagliava («Importa un»). Se non c'è posto, il comando va
        // intero nel menu in fondo alla barra.
        b.setContentCompressionResistancePriority(.required, for: .horizontal)
        item.view = b
        item.isBordered = false   // il pulsante ha già la sua forma: il sistema non gliene mette un'altra dietro
        item.label = ""   // il nome è già scritto nel pulsante: sotto si ripeterebbe, in grigio tenue
        item.paletteLabel = titolo
        // Se la finestra è troppo stretta il comando va nel menu in fondo alla barra, che prende il nome da qui.
        let voce = NSMenuItem(title: titolo, action: azione, keyEquivalent: "")
        voce.target = self
        item.menuFormRepresentation = voce
        return item
    }

    @objc private func premutoImporta() { comandi?.importaDocumento(nil) }
    @objc private func premutoModelli() { comandi?.mostraModelliEOfficina(nil) }

    // MARK: Chiusura

    public func windowShouldClose(_ sender: NSWindow) -> Bool {
        // La Home si nasconde e torna con il menu «Finestra»: chiudendola non si chiude l'app.
        sender.orderOut(nil)
        pila.decorazione.isScreenVisible = false
        nascosta = true
        pila.decorazione.show(nil)
        return false
    }
}
