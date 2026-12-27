//
//  FoglioRisorsa.swift
//  ScaboMacLettura — la risorsa aperta (giro «banco finanza», 28 dicembre 2026; LAYER2 § 12.16, decisione 56): il foglio di «Leggi la
//  tabella» e «Leggi le scritte», e l'«Estrai come immagine» del Mac. Nella lettura una tabella o un grafico è un elemento solo; qui se ne
//  leggono le scritte, riga per riga, con le parole del PDF. «Chiudi» o Esc riportano alla lettura, sull'elemento da cui si è partiti.
//  Le parole sono quelle dell'iPad (ScaboCore `VisualResourceReading`).
//
import AppKit
import ScaboChain
import ScaboCore

@MainActor
public final class FoglioRisorsa: NSWindowController, NSTableViewDataSource, NSTableViewDelegate {
    public let righe: [String]
    let elenco = NSTableView()
    private let intestazione: NSTextField
    private let pagina: NSTextField
    private let chiudi = NSButton(title: "Chiudi", target: nil, action: nil)
    private let prefs: KeyValueStore
    private var quandoSiChiude: (() -> Void)?

    /// `testo`: il testo dell'elemento nella lettura (il tipo e la didascalia).
    public init(risorsa: VisualResourcePayload, testo: String, prefs: KeyValueStore) {
        righe = risorsa.content.map(VisualResourceReading.spokenRows) ?? []
        intestazione = NSTextField(wrappingLabelWithString: testo)
        pagina = NSTextField(labelWithString: VisualResourceReading.page(of: risorsa))
        self.prefs = prefs
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 720, height: 520), styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        w.title = VisualResourceReading.title(for: risorsa)
        w.setAccessibilityIdentifier("risorsa.foglio")
        w.isReleasedWhenClosed = false
        w.contentMinSize = NSSize(width: 420, height: 300)
        super.init(window: w)

        intestazione.font = .boldSystemFont(ofSize: 15)
        intestazione.setAccessibilityIdentifier("risorsa.intestazione")
        pagina.setAccessibilityIdentifier("risorsa.pagina")
        chiudi.target = self
        chiudi.action = #selector(chiudi(_:))
        chiudi.keyEquivalent = "\u{1b}"
        chiudi.setAccessibilityIdentifier("risorsa.chiudi")

        let colonna = NSTableColumn(identifier: NSUserInterfaceItemIdentifier("riga"))
        colonna.resizingMask = .autoresizingMask
        elenco.addTableColumn(colonna)
        elenco.headerView = nil
        elenco.usesAutomaticRowHeights = true
        elenco.style = .fullWidth
        elenco.intercellSpacing = NSSize(width: 8, height: 6)
        elenco.dataSource = self
        elenco.delegate = self
        elenco.setAccessibilityLabel(VisualResourceReading.title(for: risorsa))
        elenco.setAccessibilityIdentifier("risorsa.elenco")
        let scorrimento = NSScrollView()
        scorrimento.documentView = elenco
        scorrimento.hasVerticalScroller = true
        scorrimento.borderType = .noBorder

        let contenuto = NSView()
        for v in [intestazione, pagina, scorrimento, chiudi] as [NSView] {
            v.translatesAutoresizingMaskIntoConstraints = false
            contenuto.addSubview(v)
        }
        NSLayoutConstraint.activate([
            intestazione.topAnchor.constraint(equalTo: contenuto.topAnchor, constant: 18),
            intestazione.leadingAnchor.constraint(equalTo: contenuto.leadingAnchor, constant: 20),
            intestazione.trailingAnchor.constraint(equalTo: contenuto.trailingAnchor, constant: -20),
            pagina.topAnchor.constraint(equalTo: intestazione.bottomAnchor, constant: 4),
            pagina.leadingAnchor.constraint(equalTo: intestazione.leadingAnchor),
            scorrimento.topAnchor.constraint(equalTo: pagina.bottomAnchor, constant: 12),
            scorrimento.leadingAnchor.constraint(equalTo: contenuto.leadingAnchor, constant: 12),
            scorrimento.trailingAnchor.constraint(equalTo: contenuto.trailingAnchor, constant: -12),
            chiudi.topAnchor.constraint(equalTo: scorrimento.bottomAnchor, constant: 12),
            chiudi.trailingAnchor.constraint(equalTo: contenuto.trailingAnchor, constant: -20),
            chiudi.bottomAnchor.constraint(equalTo: contenuto.bottomAnchor, constant: -16),
        ])
        intestazione.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        w.contentView = contenuto
        w.initialFirstResponder = elenco
        AspettoMac.vesti(w, prefs, minori: [pagina])
        elenco.backgroundColor = w.backgroundColor
    }

    required init?(coder: NSCoder) { fatalError("non si usa") }

    /// Apre il foglio sopra la finestra della lettura; `poi` si chiama alla chiusura.
    public func mostra(sopra genitore: NSWindow, poi: @escaping () -> Void) {
        quandoSiChiude = poi
        guard let w = window else { return }
        genitore.beginSheet(w) { [weak self] _ in
            // Il foglio vive finché è aperto: chi lo mostra può lasciarlo andare.
            self?.quandoSiChiude?()
            self?.quandoSiChiude = nil
        }
        if !righe.isEmpty { elenco.selectRowIndexes([0], byExtendingSelection: false) }
        w.makeFirstResponder(elenco)
    }

    @objc func chiudi(_ sender: Any?) {
        guard let w = window else { return }
        if let genitore = w.sheetParent { genitore.endSheet(w) } else { w.close(); quandoSiChiude?(); quandoSiChiude = nil }
    }

    public func numberOfRows(in tableView: NSTableView) -> Int { righe.count }

    public func tableView(_ tableView: NSTableView, viewFor tableColumn: NSTableColumn?, row: Int) -> NSView? {
        let id = NSUserInterfaceItemIdentifier("cella")
        let cella = (tableView.makeView(withIdentifier: id, owner: self) as? NSTableCellView) ?? {
            let c = NSTableCellView()
            c.identifier = id
            let t = NSTextField(wrappingLabelWithString: "")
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
        cella.textField?.stringValue = righe[row]
        cella.textField?.font = .systemFont(ofSize: AspettoMac.misure(prefs).corpoLibro)
        cella.textField?.textColor = AspettoMac.lettura(prefs, per: tableView.effectiveAppearance).testo
        return cella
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
