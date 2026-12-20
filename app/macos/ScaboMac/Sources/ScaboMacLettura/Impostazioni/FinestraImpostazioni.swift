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
//  chiavi dell'iPad. Le voci di prima restano dove erano, nello stesso ordine.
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
    /// Le tre scelte dell'aspetto (decisione 48), nell'ordine di `AppearanceWording.questions`.
    private(set) var aspetto: [NSPopUpButton] = []

    public init(prefs: KeyValueStore) {
        self.prefs = prefs
        guida = PulsanteScabo(titolo: Parole.impostazioniGuidaApri, prefs: prefs)
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 520, height: 360), styleMask: [.titled, .closable],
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
        let spiegazione = NSTextField(wrappingLabelWithString: ReadingSettingsWording.granularityFooter + " " + Parole.granularitaQuandoVale)
        spiegazione.preferredMaxLayoutWidth = 470
        viste.append(spiegazione)
        note.target = self
        note.action = #selector(cambiaNote(_:))
        note.state = PreferenzeLettura.noteAVoce(prefs) ? .on : .off
        note.setAccessibilityIdentifier("impostazioni.noteAVoce")
        let spiegazioneNote = NSTextField(wrappingLabelWithString: Parole.noteAVoceSpiegazione)
        spiegazioneNote.preferredMaxLayoutWidth = 470
        viste += [note, spiegazioneNote]
        // L'aspetto (decisione 48): tre menu, così la finestra resta entro lo schermo di un portatile. Ogni voce del menu ha sotto la
        // sua spiegazione, che VoiceOver dice; il nome della domanda sta sul menu, e la scritta accanto non si ripete.
        let titoloAspetto = NSTextField(labelWithString: Parole.impostazioniAspetto)
        titoloAspetto.font = .boldSystemFont(ofSize: 13)
        titoloAspetto.setAccessibilityRole(.staticText)
        let righe = AppearanceWording.questions.map { domanda -> [NSView] in
            let scritta = NSTextField(labelWithString: domanda.title)
            scritta.setAccessibilityElement(false)
            let menu = NSPopUpButton(frame: .zero, pullsDown: false)
            for scelta in domanda.options {
                menu.addItem(withTitle: scelta.name)
                menu.lastItem?.subtitle = scelta.explanation
            }
            menu.selectItem(at: domanda.selectedIndex(in: prefs))
            menu.target = self
            menu.action = #selector(cambiaAspetto(_:))
            menu.setAccessibilityLabel(domanda.title)
            menu.setAccessibilityIdentifier("impostazioni.aspetto.\(domanda.axis.rawValue)")
            aspetto.append(menu)
            return [scritta, menu]
        }
        let griglia = NSGridView(views: righe)
        griglia.rowSpacing = 8
        griglia.columnSpacing = 12
        griglia.column(at: 1).xPlacement = .fill
        griglia.rowAlignment = .firstBaseline
        let spiegazioneAspetto = NSTextField(wrappingLabelWithString: Parole.impostazioniAspettoSpiegazione)
        spiegazioneAspetto.preferredMaxLayoutWidth = 470
        viste += [titoloAspetto, griglia, spiegazioneAspetto]
        // La guida con la voce (decisione 47): si riapre da qui o dal menu «Aiuto».
        let titoloGuida = NSTextField(labelWithString: Parole.impostazioniGuida)
        titoloGuida.font = .boldSystemFont(ofSize: 13)
        titoloGuida.setAccessibilityRole(.staticText)
        guida.target = self
        guida.action = #selector(apriGuida(_:))
        guida.setAccessibilityIdentifier("impostazioni.guida")
        let spiegazioneGuida = NSTextField(wrappingLabelWithString: Parole.impostazioniGuidaSpiegazione)
        spiegazioneGuida.preferredMaxLayoutWidth = 470
        viste += [titoloGuida, guida, spiegazioneGuida]
        let titoloSviluppo = NSTextField(labelWithString: Parole.impostazioniSviluppo)
        titoloSviluppo.font = .boldSystemFont(ofSize: 13)
        titoloSviluppo.setAccessibilityRole(.staticText)
        diagnostica.target = self
        diagnostica.action = #selector(cambiaDiagnostica(_:))
        diagnostica.state = PreferenzeDiagnostica.mostrata(prefs) ? .on : .off
        diagnostica.setAccessibilityIdentifier("impostazioni.diagnostica")
        let spiegazioneDiagnostica = NSTextField(wrappingLabelWithString: Parole.impostazioniMostraDiagnosticaSpiegazione)
        spiegazioneDiagnostica.preferredMaxLayoutWidth = 470
        viste += [titoloSviluppo, diagnostica, spiegazioneDiagnostica]
        let pila = NSStackView(views: viste)
        pila.orientation = .vertical
        pila.alignment = .leading
        pila.spacing = 8
        pila.setCustomSpacing(16, after: spiegazione)
        pila.setCustomSpacing(16, after: spiegazioneNote)
        pila.setCustomSpacing(16, after: spiegazioneAspetto)
        pila.setCustomSpacing(16, after: spiegazioneGuida)
        pila.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 18, right: 20)
        w.contentView = pila
        // Con la sezione della guida il contenuto è più alto: la finestra prende l'altezza che serve.
        w.setContentSize(NSSize(width: 520, height: max(360, pila.fittingSize.height)))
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
        AppearanceWording.questions[k].choose(sender.indexOfSelectedItem, in: prefs)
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
