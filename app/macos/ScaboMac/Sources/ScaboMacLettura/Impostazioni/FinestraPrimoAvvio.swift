//
//  FinestraPrimoAvvio.swift
//  ScaboMacLettura — la scelta del tema al PRIMO avvio sul Mac (decisione 49 del maintainer, 21 dicembre 2026): la stessa domanda della
//  prima apertura su iPhone e iPad, con le stesse parole (ScaboChain `AppearanceThemes`), nella forma del Mac.
//
//  La compie una persona cieca o ipovedente prima di aver configurato qualsiasi cosa: ogni tema è descritto a parole, e VoiceOver dice nome e
//  descrizione insieme. Sull'iPad il tocco su un tema lo sceglie e chiude; sul Mac sono pulsanti d'opzione, perché con la tastiera si passa
//  dall'uno all'altro con le frecce, e passando si deve poter ascoltare e guardare senza decidere. Il tema prende subito, in questa finestra
//  e in tutta l'app: chi vede lo prova, e «Continua» (Invio) lo conferma. Si parte da «Segui il sistema», che è la scelta di chi non vuole
//  decidere: premere Invio subito va bene.
//
//  Compare solo a chi è nuovo: chi ha già l'app non la vede e tiene quello che ha (`eNuovo`). Chi esce dall'app prima di «Continua» la
//  ritrova al prossimo avvio.
//
import AppKit
import ScaboChain
import ScaboCore

@MainActor
public final class FinestraPrimoAvvio: NSWindowController {
    private let prefs: KeyValueStore
    private let temi = AppearanceThemes.all(device: "Mac")
    /// Chiamata una volta, quando la scelta è confermata.
    private let quandoFinisce: () -> Void
    private(set) var scelte: [NSButton] = []
    private var descrizioni: [NSTextField] = []
    private let introduzione = NSTextField(wrappingLabelWithString: AppearanceThemes.chooserIntro)
    private let dopo = NSTextField(wrappingLabelWithString: Parole.primoAvvioDopo)
    let continua: PulsanteScabo
    private var osservatore: OsservatoreAspetto?

    /// Vale «1» da quando la domanda compare a quando si conferma.
    static let chiaveInCorso = "scabo.primoAvvio.inCorso"

    /// Vero se l'app non è mai stata usata su questo Mac: nessuna scelta di tema, nessun libro, e nessun segno lasciato da una versione di
    /// prima. `segno` dice se una chiave delle preferenze del sistema c'è: ogni versione dell'app salva la posizione della finestra
    /// principale, quindi basta averla aperta una volta.
    public static func eNuovo(_ prefs: KeyValueStore, libri: Int, segno: (String) -> Bool = { UserDefaults.standard.object(forKey: $0) != nil }) -> Bool {
        guard !getStoredFirstOpenCompleted(prefs) else { return false }
        if prefs.getItem(chiaveInCorso) == "1" { return true }   // era uscito a metà: si ricomincia da qui
        guard libri == 0, !segno("NSWindow Frame home") else { return false }
        let chiavi = [PreferenceKeys.appearanceSource, PreferenceKeys.readingPreset, PreferenceKeys.decorationLevel, PreferenceKeys.buttonFill,
                      PreferenceKeys.textBrightness, PreferenceKeys.granularityLevel, PreferenceKeys.noteSpokenLabels,
                      GuidaMac.Chiavi.proposta, GuidaMac.Chiavi.progresso, GuidaMac.Chiavi.completata]
        return chiavi.allSatisfy { (prefs.getItem($0) ?? "").isEmpty }
    }

    /// Su uno schermo basso il contenuto scorre: «Continua» si raggiunge sempre.
    private var misura: FinestraCheCiSta?

    /// `altezzaMassima`: quanto può essere alto il contenuto (le prove); di serie lo dice lo schermo.
    public init(prefs: KeyValueStore, altezzaMassima: CGFloat? = nil, quandoFinisce: @escaping () -> Void) {
        self.prefs = prefs
        self.quandoFinisce = quandoFinisce
        continua = PulsanteScabo(titolo: Parole.primoAvvioContinua, prefs: prefs)
        // Senza il pulsante di chiusura, come sull'iPad: una scelta qualunque va bene, ma si fa.
        let w = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 560, height: 480), styleMask: [.titled], backing: .buffered, defer: false)
        w.title = AppearanceThemes.chooserTitle
        w.setAccessibilityIdentifier("primoAvvio.finestra")
        w.isReleasedWhenClosed = false
        super.init(window: w)

        let titolo = NSTextField(wrappingLabelWithString: AppearanceThemes.chooserTitle)
        titolo.font = .boldSystemFont(ofSize: 22)
        titolo.muta()   // è già il titolo della finestra, che VoiceOver dice entrando
        introduzione.setAccessibilityIdentifier("primoAvvio.introduzione")
        dopo.setAccessibilityIdentifier("primoAvvio.dopo")
        var viste: [NSView] = [titolo, introduzione]
        for (k, tema) in temi.enumerated() {
            let b = NSButton(radioButtonWithTitle: tema.title, target: self, action: #selector(scegli(_:)))
            b.font = .systemFont(ofSize: 15, weight: .semibold)
            b.tag = k
            b.state = AppearanceThemes.isSelected(tema, in: prefs) ? .on : .off
            b.setAccessibilityLabel(tema.spoken)
            b.setAccessibilityIdentifier("primoAvvio.tema.\(k)")
            let d = NSTextField(wrappingLabelWithString: tema.subtitle)
            d.muta()   // la dice già il pulsante d'opzione
            scelte.append(b)
            descrizioni.append(d)
            viste += [b, d]
        }
        viste += [dopo, continua]
        for case let testo as NSTextField in viste { testo.preferredMaxLayoutWidth = 500 }
        continua.target = self
        continua.action = #selector(conferma(_:))
        continua.keyEquivalent = "\r"
        continua.setAccessibilityIdentifier("primoAvvio.continua")
        let pila = NSStackView(views: viste)
        pila.orientation = .vertical
        pila.alignment = .leading
        pila.spacing = 4
        pila.setCustomSpacing(8, after: titolo)
        for v in [introduzione] + descrizioni { pila.setCustomSpacing(14, after: v) }
        pila.setCustomSpacing(16, after: dopo)
        pila.edgeInsets = NSEdgeInsets(top: 24, left: 28, bottom: 24, right: 28)
        misura = FinestraCheCiSta(finestra: w, pila: pila, larghezza: 560, massima: altezzaMassima)
        w.initialFirstResponder = scelte.first { $0.state == .on } ?? scelte.first
        osservatore = OsservatoreAspetto(finestra: w) { [weak self] in self?.aggiornaAspetto() }
        aggiornaAspetto()
    }

    required init?(coder: NSCoder) { fatalError("non si usa") }

    public func mostra() {
        prefs.setItem(Self.chiaveInCorso, "1")
        misura?.disponi()
        window?.center()
        showWindow(nil)
        window?.makeKeyAndOrderFront(nil)
        if let primo = window?.initialFirstResponder { window?.makeFirstResponder(primo) }
    }

    /// Il fondo e le scritte nel tema scelto. Le misure restano ferme, tranne quella del pulsante: la finestra non si muove sotto chi sceglie.
    func aggiornaAspetto() {
        window.map { AspettoMac.vesti($0, prefs, minori: descrizioni + [dopo]) }
    }

    /// Le frecce passano da un tema all'altro, come in un gruppo di opzioni: AppKit non lo fa fra pulsanti sciolti, e con «Navigazione da
    /// tastiera» spenta (com'è di serie) nemmeno Tab li raggiunge. Il pulsante a fuoco manda `moveDown:` lungo la catena dei risponditori,
    /// dove la finestra trova questo controllore; se il fuoco non è su un pulsante arriva il tasto. Ai due capi ci si ferma.
    public override func moveDown(_ sender: Any?) { spostaScelta(di: 1) }
    public override func moveUp(_ sender: Any?) { spostaScelta(di: -1) }
    public override func keyDown(with event: NSEvent) {
        guard event.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty, event.keyCode == 125 || event.keyCode == 126 else {
            super.keyDown(with: event)
            return
        }
        spostaScelta(di: event.keyCode == 125 ? 1 : -1)
    }

    /// Si parte dal tema a fuoco (con Tab o con VoiceOver può non essere quello scelto), o da quello scelto. Su «Continua» le frecce non fanno
    /// niente: la scelta è già fatta.
    private func spostaScelta(di passo: Int) {
        let fuoco = window?.firstResponder
        guard fuoco !== continua else { return }
        let k = (scelte.firstIndex { $0 === fuoco } ?? scelte.firstIndex { $0.state == .on } ?? 0) + passo
        guard scelte.indices.contains(k) else { return }
        scegli(scelte[k])
    }

    @objc func scegli(_ sender: NSButton) {
        guard temi.indices.contains(sender.tag) else { return }
        window?.makeFirstResponder(sender)   // il fuoco sta sul tema scelto, anche col mouse; con VoiceOver il cursore segue
        AppearanceThemes.apply(temi[sender.tag], to: prefs)
        for b in scelte { b.state = b === sender ? .on : .off }
        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
    }

    @objc func conferma(_ sender: Any?) {
        guard !finita else { return }
        finita = true
        setStoredFirstOpenCompleted(prefs, true)
        prefs.setItem(Self.chiaveInCorso, "")
        window?.close()
        quandoFinisce()
    }
    private var finita = false
}
