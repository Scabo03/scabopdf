//
//  FoglioRisorsa.swift
//  ScaboMacLettura — la risorsa aperta (giro «banco finanza», 28 dicembre 2026; LAYER2 § 12.16, decisione 56): il foglio di «Leggi la
//  tabella» e «Leggi le scritte», e l'«Estrai come immagine» del Mac. Nella lettura una tabella o un grafico è un elemento solo; qui se ne
//  leggono le scritte, con le parole del PDF. «Chiudi» o Esc riportano alla lettura, sull'elemento da cui si è partiti.
//  Una tabella che si divide in celle (ScaboChain `TableGridReader`, all'apertura) è una tabella del sistema: VoiceOver la percorre cella per cella coi
//  suoi comandi e dice il nome della colonna. Con «Riga per riga» si torna alle righe com'è stampata.
//  Le parole sono quelle dell'iPad (ScaboCore `VisualResourceReading`).
//
import AppKit
import ScaboChain
import ScaboCore

@MainActor
public final class FoglioRisorsa: NSWindowController, NSTableViewDataSource, NSTableViewDelegate {
    /// Chi divide la tabella in celle; `nil` dove non c'è da dividere (grafici, figure, prove).
    public typealias Celle = @Sendable () async -> TableGridReader.Outcome
    enum Modo { case preparo, celle, righe }

    public let righe: [String]
    /// Le righe com'è stampata, e la tabella cella per cella.
    let elenco = NSTableView(), tabella = NSTableView()
    private(set) var griglia: TableGrid?
    private(set) var modo: Modo
    private let intestazione: NSTextField, pagina: NSTextField
    /// Che cos'è la tabella e quanto fidarsi delle sue celle, o perché si legge riga per riga.
    let avviso = NSTextField(wrappingLabelWithString: "")
    private let chiudi = NSButton(title: "Chiudi", target: nil, action: nil)
    let cambia = NSButton(title: "", target: nil, action: nil)
    private let scorriRighe = NSScrollView(), scorriCelle = NSScrollView()
    private let prefs: KeyValueStore
    private let celle: Celle?
    private var perche: String?
    private var lavoro: Task<Void, Never>?
    private var quandoSiChiude: (() -> Void)?

    /// In che lingua si chiamano i segni che una voce non sa dire (ScaboCore `SpokenSigns`): quella del libro.
    private let lingua: String

    /// `testo`: il testo dell'elemento nella lettura (il tipo e la didascalia).
    public init(risorsa: VisualResourcePayload, testo: String, prefs: KeyValueStore, lingua: String = DocumentLanguage.defaultCode, celle: Celle? = nil) {
        self.lingua = lingua
        righe = risorsa.content.map(VisualResourceReading.spokenRows) ?? []
        intestazione = CampoDetto(wrappingLabelWithString: testo)
        pagina = NSTextField(labelWithString: VisualResourceReading.page(of: risorsa))
        self.prefs = prefs
        self.celle = risorsa.kind == .table ? celle : nil
        modo = self.celle == nil ? .righe : .preparo
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 780, height: 560), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        w.title = VisualResourceReading.title(for: risorsa)
        w.setAccessibilityIdentifier("risorsa.foglio")
        w.isReleasedWhenClosed = false
        w.contentMinSize = NSSize(width: 420, height: 320)
        super.init(window: w)

        intestazione.font = .boldSystemFont(ofSize: 15)
        intestazione.setAccessibilityIdentifier("risorsa.intestazione")
        dici(testo, in: intestazione)
        pagina.setAccessibilityIdentifier("risorsa.pagina")
        avviso.setAccessibilityIdentifier("risorsa.affidabilita")
        chiudi.target = self
        chiudi.action = #selector(chiudi(_:))
        chiudi.keyEquivalent = "\u{1b}"
        chiudi.setAccessibilityIdentifier("risorsa.chiudi")
        cambia.target = self
        cambia.action = #selector(cambiaModo(_:))
        cambia.setAccessibilityIdentifier("risorsa.modo")

        let colonna = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("riga"))
        colonna.resizingMask = .autoresizingMask
        elenco.addTableColumn(colonna)
        elenco.headerView = nil
        elenco.setAccessibilityIdentifier("risorsa.elenco")
        tabella.setAccessibilityIdentifier("risorsa.celle")
        tabella.columnAutoresizingStyle = .noColumnAutoresizing
        tabella.gridStyleMask = [.solidHorizontalGridLineMask, .solidVerticalGridLineMask]
        for (t, s) in [(elenco, scorriRighe), (tabella, scorriCelle)] {
            t.usesAutomaticRowHeights = true
            t.style = .fullWidth
            t.intercellSpacing = NSSize(width: 8, height: 6)
            t.dataSource = self
            t.delegate = self
            t.setAccessibilityLabel(VisualResourceReading.title(for: risorsa))
            s.documentView = t
            s.hasVerticalScroller = true
            s.borderType = .noBorder
        }
        scorriCelle.hasHorizontalScroller = true

        let testata = NSStackView(views: [intestazione, pagina, avviso])
        testata.orientation = .vertical
        testata.alignment = .leading
        testata.spacing = 4
        let contenuto = NSView()
        for v in [testata, scorriRighe, scorriCelle, cambia, chiudi] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            contenuto.addSubview(v)
        }
        NSLayoutConstraint.activate([
            testata.topAnchor.constraint(equalTo: contenuto.topAnchor, constant: 18),
            testata.leadingAnchor.constraint(equalTo: contenuto.leadingAnchor, constant: 20),
            testata.trailingAnchor.constraint(equalTo: contenuto.trailingAnchor, constant: -20),
            chiudi.trailingAnchor.constraint(equalTo: contenuto.trailingAnchor, constant: -20),
            chiudi.bottomAnchor.constraint(equalTo: contenuto.bottomAnchor, constant: -16),
            cambia.leadingAnchor.constraint(equalTo: contenuto.leadingAnchor, constant: 20),
            cambia.centerYAnchor.constraint(equalTo: chiudi.centerYAnchor),
        ])
        for s in [scorriRighe, scorriCelle] {
            NSLayoutConstraint.activate([
                s.topAnchor.constraint(equalTo: testata.bottomAnchor, constant: 12),
                s.leadingAnchor.constraint(equalTo: contenuto.leadingAnchor, constant: 12),
                s.trailingAnchor.constraint(equalTo: contenuto.trailingAnchor, constant: -12),
                s.bottomAnchor.constraint(equalTo: chiudi.topAnchor, constant: -12),
            ])
        }
        for t in [intestazione, avviso] { t.setContentCompressionResistancePriority(.defaultLow, for: .horizontal) }
        w.contentView = contenuto
        AspettoMac.vesti(w, prefs, minori: [pagina, avviso])
        for t in [elenco, tabella] { t.backgroundColor = w.backgroundColor }
        scorriCelle.drawsBackground = false
        passa(a: modo)
    }

    required init?(coder: NSCoder) { fatalError("non si usa") }

    /// VoiceOver dice i segni per nome; a vista resta il testo del PDF. Senza segni da nominare il campo non cambia.
    private func dici(_ testo: String, in campo: NSTextField) {
        (campo as? CampoDetto)?.detto = SpokenSigns.mayName(testo) ? SpokenSigns.naming(testo, language: lingua) : nil
    }

    /// Apre il foglio sopra la finestra della lettura; `poi` si chiama alla chiusura.
    public func mostra(sopra genitore: NSWindow, poi: @escaping () -> Void) {
        quandoSiChiude = poi
        guard let w = window else { return }
        genitore.beginSheet(w) { [weak self] _ in
            // Il foglio vive finché è aperto: chi lo mostra può lasciarlo andare.
            self?.lavoro?.cancel()
            self?.quandoSiChiude?()
            self?.quandoSiChiude = nil
        }
        mettiIlFuoco()
        prepara()
    }

    /// Chiede le celle, se c'è chi le sa dare.
    func prepara() {
        guard let celle, lavoro == nil else { return }
        lavoro = Task { [weak self] in
            let esito = await celle()
            guard !Task.isCancelled else { return }
            self?.ricevi(esito)
        }
    }

    @objc func chiudi(_ sender: Any?) {
        guard let w = window else { return }
        if let genitore = w.sheetParent { genitore.endSheet(w) } else { w.close(); lavoro?.cancel(); quandoSiChiude?(); quandoSiChiude = nil }
    }

    // MARK: I due modi

    private func ricevi(_ esito: TableGridReader.Outcome) {
        // Chi nel frattempo ha scelto le righe ci resta: il comando gli offre le celle, senza spostargli il cursore.
        let aspettava = modo == .preparo
        if case .grid(let g) = esito {
            griglia = g
            riempi(g)
        } else {
            perche = switch esito {
            case .late: VisualResourceReading.lateCells
            case .noPage: VisualResourceReading.noPage
            default: VisualResourceReading.noCells
            }
        }
        // A chi legge già le righe l'elenco non si rifà sotto il cursore: cambiano solo l'avviso e il comando.
        if aspettava { passa(a: griglia == nil ? .righe : .celle) } else { aggiornaAvvisi() }
        guard let w = window else { return }
        if aspettava { mettiIlFuoco() }
        // Il foglio si era aperto dicendo che la tabella si stava dividendo: adesso si dice com'è andata, anche a chi intanto legge le righe.
        NSAccessibility.post(element: w, notification: .announcementRequested, userInfo: [
            .announcement: aspettava ? avviso.stringValue : perche ?? VisualResourceReading.cellsReady,
            .priority: (aspettava ? NSAccessibilityPriorityLevel.high : .medium).rawValue,
        ])
    }

    func passa(a nuovo: Modo) {
        modo = nuovo
        scorriCelle.isHidden = nuovo != .celle
        scorriRighe.isHidden = nuovo == .celle
        elenco.reloadData()
        aggiornaAvvisi()
    }

    private func aggiornaAvvisi() {
        avviso.stringValue = switch modo {
        case .preparo: VisualResourceReading.preparingCells
        case .celle: griglia.map { g in ([VisualResourceReading.cellsSummary(g), VisualResourceReading.cellsReliability(g)] + g.above + g.below).joined(separator: "\n") } ?? ""
        case .righe: perche ?? ""
        }
        avviso.isHidden = avviso.stringValue.isEmpty
        cambia.title = modo == .righe ? VisualResourceReading.byCells : VisualResourceReading.byRows
        cambia.isHidden = modo == .righe && griglia == nil
    }

    @objc func cambiaModo(_ sender: Any?) {
        passa(a: modo == .righe ? .celle : .righe)
        mettiIlFuoco()
    }

    private func mettiIlFuoco() {
        let t = modo == .celle ? tabella : elenco
        if t.numberOfRows > 0 { t.selectRowIndexes([0], byExtendingSelection: false) }
        window?.makeFirstResponder(t)
    }

    // MARK: La tabella

    private func riempi(_ g: TableGrid) {
        tabella.tableColumns.forEach(tabella.removeTableColumn)
        let carattere = NSFont.systemFont(ofSize: AspettoMac.misure(prefs).corpoLibro)
        func largo(_ s: String) -> CGFloat { (s as NSString).size(withAttributes: [.font: carattere]).width.rounded(.up) + 16 }
        for c in 0..<g.columns {
            let colonna = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("\(c)"))
            let nome = g.columnName(c)
            colonna.title = nome.isEmpty ? "colonna \(c + 1)" : nome
            colonna.headerToolTip = nome
            let testi = g.cells.filter { $0.column == c && $0.columnCount == 1 }.map(\.text)
            colonna.width = min(280, max(64, testi.map(largo).max() ?? 64))
            tabella.addTableColumn(colonna)
        }
        tabella.reloadData()
    }

    /// Il testo del posto (riga dopo le intestazioni, colonna). Una cella larga o alta più posti si ripete in ognuno: la tabella del sistema non ha celle
    /// unite, e il nome di un gruppo serve su ogni sua riga.
    func testo(riga: Int, colonna: Int) -> String {
        griglia.flatMap { $0.cell(row: riga + $0.headerRows, column: colonna)?.text } ?? ""
    }

    public func numberOfRows(in tableView: NSTableView) -> Int {
        tableView === tabella ? griglia.map { $0.rows - $0.headerRows } ?? 0 : modo == .preparo ? 0 : righe.count
    }

    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("cella")
        let cella = (tableView.makeView(withIdentifier: id, owner: self) as? NSTableCellView) ?? {
            let c = NSTableCellView()
            c.identifier = id
            let t = CampoDetto(wrappingLabelWithString: "")
            t.translatesAutoresizingMaskIntoConstraints = false
            t.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
            c.addSubview(t)
            c.textField = t
            NSLayoutConstraint.activate([
                t.topAnchor.constraint(equalTo: c.topAnchor, constant: 3), t.bottomAnchor.constraint(equalTo: c.bottomAnchor, constant: -3),
                t.leadingAnchor.constraint(equalTo: c.leadingAnchor, constant: 6), t.trailingAnchor.constraint(equalTo: c.trailingAnchor, constant: -6),
            ])
            return c
        }()
        let testo = tableView === tabella ? testo(riga: row, colonna: tableColumn.flatMap { Int($0.identifier.rawValue) } ?? 0) : righe[row]
        cella.textField?.stringValue = testo
        cella.textField?.setAccessibilityLabel(testo.isEmpty ? VisualResourceReading.emptyCell : nil)
        if let campo = cella.textField { dici(testo, in: campo) }
        cella.textField?.font = .systemFont(ofSize: AspettoMac.misure(prefs).corpoLibro)
        cella.textField?.textColor = AspettoMac.lettura(prefs, per: tableView.effectiveAppearance).testo
        return cella
    }
}

/// Un testo che a VoiceOver dà parole un po' diverse da quelle a vista: i segni del libro chiamati per nome (decisione 60). `nil`: quelle a vista.
final class CampoDetto: NSTextField {
    var detto: String?
    override class var cellClass: AnyClass? { get { Cella.self } set {} }
    override func accessibilityValue() -> String? { detto ?? super.accessibilityValue() }

    private final class Cella: NSTextFieldCell {
        override func accessibilityValue() -> Any? { (controlView as? CampoDetto)?.detto ?? super.accessibilityValue() }
    }
}

/// «Estrai come immagine» sul Mac: lo stesso ritaglio dell'iPad (ScaboChain `VisualResourceExport`), nel file che si sceglie dal pannello di
/// salvataggio. Un problema si dice in prosa.
@MainActor
enum EstrazioneRisorsa {

    /// Vero se i riquadri della lettura di questo libro stanno nello spazio della resa di prima (cura 67): l'etichetta del libro sul Mac è il
    /// numero della build del Mac, e si traduce nel livello delle cure (`CureOffer.asOnTheIPad`).
    static func riquadriDiPrima(_ doc: ArchivedDocument) -> Bool {
        VisualResourceExport.savedByTheEarlierRender(processedAppBuild: CureOffer.asOnTheIPad(doc).processedAppBuild,
                                                     currentAppBuild: CureOffer.currentBuildOnTheMac)
    }

    static func estrai(_ risorsa: VisualResourcePayload, documento doc: ArchivedDocument, service: LibraryService, sopra finestra: NSWindow,
                       poi: @escaping () -> Void) {
        let sorgente = service.archivedPDFURL(forDocumentId: doc.id)
        let prima = riquadriDiPrima(doc)
        Task { @MainActor in
            let esito = await Task.detached(priority: .userInitiated) {
                VisualResourceExport.makePNG(sourcePDF: sorgente, payload: risorsa, space: prima ? .cropBoxOfTheEarlierRender : .displayedPage)
            }.value
            switch esito {
            case .failure(let f):
                avviso(f.prose, sopra: finestra, poi: poi)
            case .success(let png):
                let pannello = NSSavePanel()
                pannello.nameFieldStringValue = VisualResourceExport.fileName(for: risorsa)
                pannello.allowedContentTypes = [.png]
                pannello.canCreateDirectories = true
                pannello.beginSheetModal(for: finestra) { r in
                    defer { VisualResourceExport.cleanUp(png) }
                    guard r == .OK, let dove = pannello.url else { poi(); return }
                    do {
                        try Data(contentsOf: png).write(to: dove, options: .atomic)
                        poi()
                    } catch {
                        avviso("Non è stato possibile salvare l'immagine lì. Scegli un'altra cartella e riprova.", sopra: finestra, poi: poi)
                    }
                }
            }
        }
    }

    private static func avviso(_ testo: String, sopra finestra: NSWindow, poi: @escaping () -> Void) {
        let a = NSAlert()
        a.messageText = testo
        a.addButton(withTitle: "OK")
        a.beginSheetModal(for: finestra) { _ in poi() }
    }
}
