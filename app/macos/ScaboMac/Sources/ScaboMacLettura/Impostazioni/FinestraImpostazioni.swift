//
//  FinestraImpostazioni.swift
//  ScaboMacLettura — le Impostazioni di lettura dell'app Mac (⌘,; giro «app unica per Mac, tappa A», 2026-11-08): la
//  granularità di lettura con i quattro livelli dell'iPad e le note annunciate a voce, con le parole dell'iPad (ScaboChain
//  `ReadingSettingsWording`). Sul Mac la granularità si applica (DISEGNO_LETTURA_MAC § 6.7): vale dai libri aperti dopo la
//  scelta. Le note a voce valgono subito, anche nei libri già aperti (sul Mac le Impostazioni si aprono mentre si legge). Le
//  scelte si salvano subito, sulle stesse chiavi dell'iPad.
//  Dal giro «ScaboPDF per Mac su TestFlight» (2026-11-12), in fondo, «Per chi sviluppa ScaboPDF»: la scelta che mostra il menu
//  «Diagnostica» (spenta se nessuno l'ha accesa; su una chiave del Mac, `PreferenzeDiagnostica`).
//  Dal 20 dicembre 2026 (decisione 48), dopo le note, «Aspetto»: decorazioni, pulsanti e luminosità del testo, con le parole e le
//  chiavi dell'iPad; dal 21 dicembre (decisione 49), sopra di loro, il tema e l'atmosfera, nell'ordine dell'iPad. Le voci di prima restano
//  dove erano, nello stesso ordine.
//
import AppKit
import ScaboChain
import ScaboCore

@MainActor
public final class FinestraImpostazioni: NSWindowController {
    private let prefs: KeyValueStore
    private var livelli: [NSButton] = []
    let note = NSButton(checkboxWithTitle: ReadingSettingsWording.noteSpokenSwitch, target: nil, action: nil)
    let diagnostica = NSButton(checkboxWithTitle: Parole.impostazioniMostraDiagnostica, target: nil, action: nil)
    /// Chiamata quando cambia «Annuncia le note a voce»: chi tiene le finestre di lettura le aggiorna subito.
    public var quandoCambianoLeNote: (() -> Void)?
    /// Chiamata quando cambia «Mostra la diagnostica nel menu Finestra»: l'app mostra o nasconde la voce del menu «Finestra».
    public var quandoCambiaLaDiagnostica: ((Bool) -> Void)?
    /// «Apri la guida di ScaboPDF» (decisione 47): l'app avvia la guida.
    public var quandoApreLaGuida: (() -> Void)?
    let guida: PulsanteScabo
    /// Il tema (decisione 49), coi nomi e le descrizioni dell'iPad.
    let tema = NSPopUpButton(frame: .zero, pullsDown: false)
    private let temi = AppearanceThemes.all(device: "Mac")
    /// Le scelte dell'aspetto (decisioni 48 e 49), nell'ordine di `AppearanceWording.questions`: atmosfera, decorazioni, pulsanti, luminosità.
    private(set) var aspetto: [NSPopUpButton] = []
    private var osservatore: OsservatoreAspetto?

    /// La finestra è larga quanto basta perché, con le voci nuove, tutto stia sullo schermo di un portatile senza scorrere.
    private static let larghezza: CGFloat = 760, larghezzaTesti: CGFloat = 716

    /// `altezzaMassima`: quanto può essere alto il contenuto (le prove); di serie lo dice lo schermo.
    public init(prefs: KeyValueStore, altezzaMassima: CGFloat? = nil) {
        self.prefs = prefs
        guida = PulsanteScabo(titolo: Parole.impostazioniGuidaApri, prefs: prefs)
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: Self.larghezza, height: 360), styleMask: [.titled, .closable],
                         backing: .buffered, defer: false)
        w.title = Parole.impostazioni
        w.setAccessibilityIdentifier("impostazioni.finestra")
        w.isReleasedWhenClosed = false
        super.init(window: w)

        let titoloGranularita = NSTextField(labelWithString: ReadingSettingsWording.granularityTitle)
        titoloGranularita.font = .boldSystemFont(ofSize: 13)
        titoloGranularita.setAccessibilityRole(.staticText)
        var viste: [NSView] = [titoloGranularita]
        let scelto = getStoredGranularityLevel(prefs)
        for (livello, nome) in ReadingSettingsWording.granularityLevels {
            let b = NSButton(radioButtonWithTitle: nome, target: self, action: #selector(sceltaLivello(_:)))
            b.state = livello == scelto ? .on : .off
            b.identifier = NSUserInterfaceItemIdentifier(livello.rawValue)
            b.setAccessibilityIdentifier("impostazioni.granularita.\(livello.rawValue)")
            livelli.append(b)
            viste.append(b)
        }
        func nota(_ parole: String) -> NSTextField {
            let t = NSTextField(wrappingLabelWithString: parole)
            t.preferredMaxLayoutWidth = Self.larghezzaTesti
            return t
        }
        let spiegazione = nota(Parole.granularitaSpiegazione)
        viste.append(spiegazione)
        note.target = self
        note.action = #selector(cambiaNote(_:))
        note.state = PreferenzeLettura.noteAVoce(prefs) ? .on : .off
        note.setAccessibilityIdentifier("impostazioni.noteAVoce")
        let spiegazioneNote = nota(Parole.noteAVoceSpiegazione)
        viste += [note, spiegazioneNote]
        // L'aspetto (decisioni 48 e 49): menu, così la finestra resta entro lo schermo di un portatile. Ogni voce del menu ha sotto la
        // sua spiegazione, che VoiceOver dice; il nome della domanda sta sul menu, e la scritta accanto non si ripete. La nota del tema sta
        // sotto il tema, quella delle altre scelte sotto le altre.
        let titoloAspetto = NSTextField(labelWithString: Parole.impostazioniAspetto)
        titoloAspetto.font = .boldSystemFont(ofSize: 13)
        titoloAspetto.setAccessibilityRole(.staticText)
        var scritte: [NSTextField] = []
        func riga(_ nome: String, _ menu: NSPopUpButton, _ azione: Selector, _ identificatore: String) -> [NSView] {
            let scritta = NSTextField(labelWithString: nome)
            scritta.muta()
            scritte.append(scritta)
            menu.target = self
            menu.action = azione
            menu.setAccessibilityLabel(nome)
            menu.setAccessibilityIdentifier("impostazioni.\(identificatore)")
            return [scritta, menu]
        }
        func griglia(_ righe: [[NSView]]) -> NSGridView {
            let g = NSGridView(views: righe)
            g.rowSpacing = 8
            g.columnSpacing = 12
            g.column(at: 1).xPlacement = .fill
            g.rowAlignment = .firstBaseline
            // Larga quanto serve: con lo spazio della finestra fra il nome e il suo menu, chi ingrandisce lo schermo non li vedrebbe insieme.
            g.setContentHuggingPriority(.required, for: .horizontal)
            return g
        }
        for t in temi {
            tema.addItem(withTitle: t.title)
            tema.lastItem?.subtitle = t.subtitle
        }
        let grigliaTema = griglia([riga(Parole.impostazioniTema, tema, #selector(cambiaTema(_:)), "tema")])
        let grigliaAspetto = griglia(AppearanceWording.questions(in: prefs).map { domanda in
            let menu = NSPopUpButton(frame: .zero, pullsDown: false)
            for scelta in domanda.options { menu.addItem(withTitle: scelta.name) }
            aspetto.append(menu)
            return riga(domanda.title, menu, #selector(cambiaAspetto(_:)), "aspetto.\(domanda.axis.rawValue)")
        })
        let spiegazioneTema = nota(Parole.impostazioniTemaSpiegazione), spiegazioneAspetto = nota(Parole.impostazioniAspettoSpiegazione)
        viste += [titoloAspetto, grigliaTema, spiegazioneTema, grigliaAspetto, spiegazioneAspetto]
        // La guida con la voce (decisione 47): si riapre da qui o dal menu «Aiuto».
        let titoloGuida = NSTextField(labelWithString: Parole.impostazioniGuida)
        titoloGuida.font = .boldSystemFont(ofSize: 13)
        titoloGuida.setAccessibilityRole(.staticText)
        guida.target = self
        guida.action = #selector(apriGuida(_:))
        guida.setAccessibilityIdentifier("impostazioni.guida")
        let spiegazioneGuida = nota(Parole.impostazioniGuidaSpiegazione)
        viste += [titoloGuida, guida, spiegazioneGuida]
        let titoloSviluppo = NSTextField(labelWithString: Parole.impostazioniSviluppo)
        titoloSviluppo.font = .boldSystemFont(ofSize: 13)
        titoloSviluppo.setAccessibilityRole(.staticText)
        diagnostica.target = self
        diagnostica.action = #selector(cambiaDiagnostica(_:))
        diagnostica.state = PreferenzeDiagnostica.mostrata(prefs) ? .on : .off
        diagnostica.setAccessibilityIdentifier("impostazioni.diagnostica")
        viste += [titoloSviluppo, diagnostica, nota(Parole.impostazioniMostraDiagnosticaSpiegazione)]
        let pila = NSStackView(views: viste)
        pila.orientation = .vertical
        pila.alignment = .leading
        pila.spacing = 7
        for fine in [spiegazione, spiegazioneNote, spiegazioneAspetto, spiegazioneGuida] { pila.setCustomSpacing(12, after: fine) }
        pila.edgeInsets = NSEdgeInsets(top: 12, left: 22, bottom: 12, right: 22)
        // I menu in colonna, larghi uguali, anche se sono in due parti con una nota in mezzo.
        NSLayoutConstraint.activate(scritte.dropFirst().map { $0.widthAnchor.constraint(equalTo: scritte[0].widthAnchor) }
            + aspetto.map { $0.widthAnchor.constraint(equalTo: tema.widthAnchor) })
        misura = FinestraCheCiSta(finestra: w, pila: pila, larghezza: Self.larghezza, minima: 360, massima: altezzaMassima)
        rileggiAspetto()
        osservatore = OsservatoreAspetto(finestra: w) { [weak self] in self?.rileggiAspetto() }
    }

    /// Porta i menu dell'aspetto in pari con le preferenze: un tema muove le scelte che dipendono da lui, e l'atmosfera cambia ciò che si
    /// dice delle decorazioni piene.
    private func rileggiAspetto() {
        tema.selectItem(at: temi.firstIndex { AppearanceThemes.isSelected($0, in: prefs) } ?? 0)
        for (menu, domanda) in zip(aspetto, AppearanceWording.questions(in: prefs)) {
            for (voce, scelta) in zip(menu.itemArray, domanda.options) where voce.subtitle != scelta.explanation { voce.subtitle = scelta.explanation }
            let k = domanda.selectedIndex(in: prefs)
            if menu.indexOfSelectedItem != k { menu.selectItem(at: k) }
        }
        window.map { AspettoMac.vesti($0, prefs) }
    }

    private(set) var misura: FinestraCheCiSta?

    /// Ogni volta che si mostra: lo schermo può essere un altro, o la finestra aver cambiato posto.
    public override func showWindow(_ sender: Any?) {
        misura?.disponi()
        super.showWindow(sender)
    }

    @objc func apriGuida(_ sender: Any?) {
        window?.close()
        quandoApreLaGuida?()
    }

    required init?(coder: NSCoder) { fatalError("non si usa") }

    @objc private func sceltaLivello(_ sender: NSButton) {
        guard let raw = sender.identifier?.rawValue, let livello = GranularityLevel(rawValue: raw) else { return }
        setStoredGranularityLevel(prefs, livello)
        for b in livelli { b.state = b === sender ? .on : .off }
    }

    /// Una scelta dell'aspetto vale subito, in tutte le finestre aperte.
    @objc func cambiaAspetto(_ sender: NSPopUpButton) {
        guard let k = aspetto.firstIndex(where: { $0 === sender }) else { return }
        AppearanceWording.questions(in: prefs)[k].choose(sender.indexOfSelectedItem, in: prefs)
        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
    }

    /// Un tema vale subito in tutta l'app. Richiudere il menu con Invio sulla voce che c'era già non è una scelta: AppKit manda l'azione lo
    /// stesso, e riapplicare il tema azzererebbe in silenzio decorazioni, pulsanti e luminosità.
    @objc func cambiaTema(_ sender: NSPopUpButton) {
        guard temi.indices.contains(sender.indexOfSelectedItem) else { return }
        let scelto = temi[sender.indexOfSelectedItem]
        guard !AppearanceThemes.isSelected(scelto, in: prefs) else { return }
        AppearanceThemes.apply(scelto, to: prefs)
        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
    }

    @objc func cambiaNote(_ sender: NSButton) {
        PreferenzeLettura.impostaNoteAVoce(prefs, sender.state == .on)
        quandoCambianoLeNote?()
    }

    @objc func cambiaDiagnostica(_ sender: NSButton) {
        PreferenzeDiagnostica.impostaMostrata(prefs, sender.state == .on)
        quandoCambiaLaDiagnostica?(sender.state == .on)
    }
}
