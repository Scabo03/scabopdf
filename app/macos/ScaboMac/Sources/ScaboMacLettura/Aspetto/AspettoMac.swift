//
//  AspettoMac.swift
//  ScaboMacLettura — l'aspetto di ScaboPDF sul Mac (decisione 48, giro «overhaul grafico, prima tappa», 20 dicembre 2026).
//
//  La tavolozza, la ricetta dei pulsanti e le decorazioni sono quelle dell'iPad (ScaboCore `Atmosphere`, ScaboAtmosphere); qui stanno
//  i modi del Mac di leggerle: le impostazioni di accessibilità di macOS, i colori di AppKit, il pulsante dell'app. Le impostazioni del
//  sistema valgono sempre (Aumenta contrasto, Riduci trasparenza; con Differenzia senza colore non cambia niente, perché sul Mac nessuna
//  informazione sta nel solo colore).
//
//  ── I temi dell'iPad sul Mac (decisione 49, 21 dicembre 2026) ────────────────────────────────────────────────────────────
//
//  Gli stessi cinque, con le stesse parole. Il tema decide il chiaro e lo scuro di TUTTA l'app (`NSApp.appearance`): così lo seguono
//  anche le finestre che non hanno ancora la tavolozza, i menu, i fogli e i pannelli di sistema. Ciò che un tema promette, sul Mac è:
//   - «Testo grande, contrasto massimo»: caratteri più grandi nel libro, nell'elenco dei libri e nei pulsanti, e una riga sottile fra un
//     elemento e l'altro del libro («elementi ben distinti»);
//   - «Chiaro e caldo»: fondo crema e più spazio fra le righe;
//   - «Calma»: accenti spenti, e nel libro gli elementi fuori dal fuoco attenuati («un elemento alla volta»), sempre sopra i contrasti.
//  Cambiano solo il disegno e le misure: ciò che VoiceOver dice e l'ordine sono gli stessi in ogni tema.
//
import AppKit
import ScaboAtmosphere
import ScaboChain
import ScaboCore

@MainActor
public enum AspettoMac {

    /// Mandato quando cambia una delle scelte dell'aspetto: ogni finestra rilegge la sua.
    public static let cambiato = Notification.Name("scabo.aspetto.cambiato")

    /// I tratti di macOS che contano per l'aspetto, letti adesso, per un aspetto chiaro o scuro.
    public static func tratti(_ aspetto: NSAppearance) -> SystemAppearanceTraits {
        if let trattiPerLeProve { return trattiPerLeProve(aspetto) }
        let s = NSWorkspace.shared
        return SystemAppearanceTraits(
            isDark: aspetto.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua,
            increaseContrast: s.accessibilityDisplayShouldIncreaseContrast,
            differentiateWithoutColor: s.accessibilityDisplayShouldDifferentiateWithoutColor,
            grayscale: false,   // macOS non dice se lo schermo è in scala di grigi
            reduceTransparency: s.accessibilityDisplayShouldReduceTransparency,
            buttonShapes: false)   // su macOS la scelta non c'è: i pulsanti hanno sempre la loro forma
    }

    /// Solo per le prove: i tratti al posto di quelli del Mac che le fa girare (che può avere Aumenta contrasto acceso, e allora il
    /// resto non si proverebbe mai).
    static var trattiPerLeProve: ((NSAppearance) -> SystemAppearanceTraits)?

    public static func risolto(_ prefs: KeyValueStore, per aspetto: NSAppearance) -> ResolvedAppearance {
        resolvedAppearance(prefs, traits: tratti(aspetto))
    }

    // MARK: Il tema

    /// Il tema dell'app, o `nil` con «Segui il sistema».
    public static func tema(_ prefs: KeyValueStore) -> ReadingPreset? {
        getStoredAppearanceSource(prefs) == .followSystem ? nil : getStoredReadingPreset(prefs)
    }

    /// Porta il chiaro e lo scuro di tutta l'app in pari col tema: `nil` restituisce la scelta al sistema.
    public static func applicaTema(_ prefs: KeyValueStore, a app: NSApplication) {
        let nome: NSAppearance.Name? = tema(prefs) == nil ? nil
            : (PaletteFamily.resolve(source: .appTheme, preset: getStoredReadingPreset(prefs), traits: SystemAppearanceTraits(isDark: true)).isDark ? .darkAqua : .aqua)
        guard app.appearance?.name != nome else { return }
        app.appearance = nome.flatMap(NSAppearance.init(named:))
    }

    /// Le misure dell'app nel tema scelto. Senza un tema, o con «Scuro ad alto contrasto», sono quelle di sempre.
    public static func misure(_ prefs: KeyValueStore) -> MisureMac {
        switch tema(prefs) {
        case .ipovisione:
            return MisureMac(corpoLibro: 26, rigaLibro: 46, separatori: true, corpoElenco: 23, rigaElenco: 74, corpoPulsante: 17)
        case .comfort: return MisureMac(rigaLibro: 38)
        case .calma, .standard, nil: return MisureMac()
        }
    }

    /// I colori della lettura, con la luminosità del testo scelta: fondo, testo, titoli, segno del fuoco, e le misure del tema.
    public static func lettura(_ prefs: KeyValueStore, per aspetto: NSAppearance) -> ColoriLettura {
        let stile = resolvedReadingStyle(prefs, traits: tratti(aspetto))
        return ColoriLettura(
            fondo: colore(stile.colors.background), testo: colore(stile.colors.textPrimary),
            titoli: colore(stile.mutedAccents ? stile.colors.textPrimary : stile.colors.accentHeading),
            fuoco: colore(risolto(prefs, per: aspetto).palette.focus), separatore: colore(stile.colors.border),
            // Sul Mac «un elemento alla volta» è del tema Calma: una voce a sé, come sull'iPad, non c'è.
            fuoriDalFuoco: tema(prefs) == .calma ? CGFloat(stile.guideDimming) : 1, misure: misure(prefs))
    }

    /// Veste una finestra fatta di scritte e comandi di sistema (Impostazioni, guida, primo avvio): il fondo della pagina e le scritte nei
    /// colori della tavolozza. I comandi di sistema tengono i loro (con Aumenta contrasto AppKit li contorna): le pagine della tavolozza hanno
    /// luminanze vicine a quelle delle finestre di sistema, chiare e scure, quindi si staccano quanto in una finestra qualunque. `minori`: le
    /// scritte che spiegano, nel tono secondario.
    static func vesti(_ finestra: NSWindow, _ prefs: KeyValueStore, minori: [NSTextField] = []) {
        guard let v = finestra.contentView else { return }
        let p = risolto(prefs, per: finestra.effectiveAppearance).palette
        finestra.backgroundColor = colore(p.page)
        func tutte(_ v: NSView) -> [NSView] { v.subviews.flatMap { [$0] + tutte($0) } }
        for vista in tutte(v) {
            if let t = vista as? NSTextField, !t.isEditable {
                t.textColor = colore(minori.contains(t) ? p.textSecondary : p.text)
            } else if let b = vista as? NSButton, !(b is PulsanteScabo), !(b is NSPopUpButton), !b.title.isEmpty {
                // Pulsanti d'opzione e caselle: il segno è quello di sistema, la scritta accanto è nella tavolozza. Il nome non cambia.
                b.attributedTitle = NSAttributedString(string: b.title, attributes: [.font: b.font ?? .systemFont(ofSize: 13), .foregroundColor: colore(p.text)])
            }
        }
    }

    /// Un colore della tavolozza.
    public static func colore(_ hex: String) -> NSColor {
        let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return .textColor }
        return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
}

extension NSTextField {
    /// Una scritta che VoiceOver non deve incontrare, perché la dice già il comando accanto. In AppKit l'elemento d'accessibilità di
    /// un'etichetta è la sua CELLA: spegnere solo la vista non basta, e la parola si sentirebbe due volte (misurato il 21 dicembre 2026).
    func muta() {
        setAccessibilityElement(false)
        cell?.setAccessibilityElement(false)
    }
}

/// Le misure dell'app sul Mac, in punti. I valori di serie sono quelli di sempre.
public struct MisureMac: Equatable, Sendable {
    /// Il testo del libro e l'altezza della riga di un elemento.
    public var corpoLibro: CGFloat = 16
    public var rigaLibro: CGFloat = 28
    /// Una riga sottile fra un elemento e l'altro del libro.
    public var separatori = false
    /// L'elenco dei libri nella finestra principale.
    public var corpoElenco: CGFloat = 15
    public var rigaElenco: CGFloat = 52
    public var corpoPulsante: CGFloat = 13
}

/// I colori e le misure con cui si disegna un libro.
public struct ColoriLettura: Equatable {
    public var fondo, testo, titoli, fuoco: NSColor
    public var separatore: NSColor = .separatorColor
    /// L'opacità del testo degli elementi che non hanno il fuoco (1 = nessuna attenuazione).
    public var fuoriDalFuoco: CGFloat = 1
    public var misure = MisureMac()
    /// Senza una finestra dell'app intorno (le prove): i colori di sistema, come prima della decisione 48.
    static let diSistema = ColoriLettura(fondo: .textBackgroundColor, testo: .textColor, titoli: .textColor, fuoco: .labelColor)
}

/// Chiama `quandoCambia` ogni volta che l'aspetto può essere diverso: una scelta nelle Impostazioni o un'impostazione di
/// accessibilità di macOS. Il chiaro e lo scuro arrivano alle viste da `viewDidChangeEffectiveAppearance`; a chi tiene una finestra e
/// non una vista, da `finestra`.
@MainActor
public final class OsservatoreAspetto {
    private var osservatori: [(NotificationCenter, NSObjectProtocol)] = []
    private var chiaroScuro: NSKeyValueObservation?

    public init(finestra: NSWindow? = nil, quandoCambia: @escaping @MainActor () -> Void) {
        chiaroScuro = finestra?.observe(\.effectiveAppearance) { _, _ in MainActor.assumeIsolated { quandoCambia() } }
        for (centro, nome) in [(NotificationCenter.default, AspettoMac.cambiato),
                               (NSWorkspace.shared.notificationCenter, NSWorkspace.accessibilityDisplayOptionsDidChangeNotification)] {
            osservatori.append((centro, centro.addObserver(forName: nome, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { quandoCambia() }
            }))
        }
    }

    deinit { for (centro, o) in osservatori { centro.removeObserver(o) } }
}

/// Il pulsante dell'app sul Mac: pieno, o col solo contorno. Resta un `NSButton` (nome, ruolo, tastiera, anello del fuoco sono quelli
/// di AppKit): cambia solo il disegno. Il fondo dietro è un colore uniforme, quindi la lastra copre del tutto; l'angolo chiaro c'è
/// finché Riduci trasparenza e Aumenta contrasto sono spenti.
public final class PulsanteScabo: NSButton {
    /// Un'azione secondaria accanto a una principale: fondo suo e bordo, senza la tinta piena.
    public var secondario = false { didSet { ridisegna() } }
    var prefs: KeyValueStore? { didSet { ridisegna() } }
    private var osservatore: OsservatoreAspetto?
    private static let margini = NSSize(width: 16, height: 8)
    private static let raggio: CGFloat = 9

    public convenience init(titolo: String, prefs: KeyValueStore?, secondario: Bool = false) {
        self.init(frame: .zero)
        title = titolo
        self.prefs = prefs
        self.secondario = secondario
        ridisegna()
    }

    public override init(frame: NSRect) {
        super.init(frame: frame)
        isBordered = false
        setButtonType(.momentaryPushIn)
        font = .systemFont(ofSize: 13, weight: .semibold)
        focusRingType = .exterior
        osservatore = OsservatoreAspetto { [weak self] in self?.ridisegna() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("non si usa") }

    /// Il tasto premuto lo disegna la lastra. Durante il clic cambia la cella, non il pulsante: è lei a chiedere il disegno nuovo.
    private final class Cella: NSButtonCell {
        override var highlightsBy: NSCell.StyleMask { get { [] } set {} }
        override var isHighlighted: Bool { didSet { controlView?.needsDisplay = true } }
        override func highlight(_ acceso: Bool, withFrame cornice: NSRect, in vista: NSView) {
            super.highlight(acceso, withFrame: cornice, in: vista)
            isHighlighted = acceso
        }
    }

    public override class var cellClass: AnyClass? { get { Cella.self } set {} }

    public override var title: String { didSet { ridisegna() } }
    public override var isEnabled: Bool { didSet { ridisegna() } }

    public override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        ridisegna()
    }

    private var aspetto: ResolvedAppearance {
        AspettoMac.risolto(prefs ?? InMemoryKeyValueStore(), per: effectiveAppearance)
    }

    private enum Forma { case pieno, contorno, secondario, spento }

    private func forma(_ a: ResolvedAppearance) -> Forma {
        if !isEnabled { return .spento }
        if a.buttons == .outlined { return .contorno }
        return secondario ? .secondario : .pieno
    }

    private func ridisegna() {
        let a = aspetto, p = a.palette
        let inchiostro: String
        switch forma(a) {
        case .pieno: inchiostro = p.onFill
        case .contorno, .secondario: inchiostro = p.text
        case .spento: inchiostro = p.textSecondary
        }
        let carattere = NSFont.systemFont(ofSize: (prefs.map(AspettoMac.misure) ?? MisureMac()).corpoPulsante, weight: .semibold)
        if font != carattere {
            font = carattere
            invalidateIntrinsicContentSize()
        }
        let centrato = NSMutableParagraphStyle()
        centrato.alignment = .center
        let scritto = NSAttributedString(string: title, attributes: [
            .font: carattere, .foregroundColor: AspettoMac.colore(inchiostro), .paragraphStyle: centrato,
        ])
        if attributedTitle != scritto { attributedTitle = scritto }
        needsDisplay = true
    }

    public override var intrinsicContentSize: NSSize {
        let s = super.intrinsicContentSize
        return NSSize(width: s.width + Self.margini.width * 2, height: max(30, s.height + Self.margini.height * 2))
    }

    private func contorno(_ spessore: CGFloat) -> NSBezierPath {
        NSBezierPath(roundedRect: bounds.insetBy(dx: spessore / 2, dy: spessore / 2), xRadius: Self.raggio, yRadius: Self.raggio)
    }

    public override func draw(_ dirtyRect: NSRect) {
        let a = aspetto, p = a.palette, premuto = isHighlighted
        func tratteggia(_ hex: String, _ spessore: CGFloat) {
            AspettoMac.colore(hex).setStroke()
            let linea = contorno(spessore)
            linea.lineWidth = spessore
            linea.stroke()
        }
        let fondo = contorno(0)
        switch forma(a) {
        case .pieno:
            let pieno = premuto ? p.fillPressed : p.fill, chiaro = premuto ? p.fillPressed : p.fillHighlight
            let angolo = WCAGContrast.mix(pieno, chiaro, a.plate.highlight)
            let mezzo = WCAGContrast.mix(pieno, chiaro, a.plate.highlight * 0.45)
            let colori = [angolo, mezzo, pieno, pieno].map(AspettoMac.colore)
            NSGraphicsContext.saveGraphicsState()
            fondo.addClip()
            // Dall'angolo in alto all'inizio verso quello in basso alla fine, come sull'iPad.
            let su = NSPoint(x: bounds.minX, y: isFlipped ? bounds.minY : bounds.maxY)
            let giu = NSPoint(x: bounds.maxX, y: isFlipped ? bounds.maxY : bounds.minY)
            NSGradient(colors: colori, atLocations: [0, 0.22, 0.6, 1], colorSpace: .sRGB)?
                .draw(from: su, to: giu, options: [.drawsBeforeStartingLocation, .drawsAfterEndingLocation])
            NSGraphicsContext.restoreGraphicsState()
            if a.plate.borderWidth > 0 { tratteggia(p.text, CGFloat(a.plate.borderWidth)) }
        case .contorno:
            AspettoMac.colore(premuto ? p.raised : p.page).setFill()
            fondo.fill()
            // Il principale, quello che risponde a Invio, ha il bordo della tinta e più spesso; il secondario quello dei comandi.
            if secondario { tratteggia(p.controlBorder, a.isReinforced ? 2 : 1.5) } else { tratteggia(p.accent, a.isReinforced ? 3.5 : 3) }
        case .secondario:
            AspettoMac.colore(premuto ? p.card : p.raised).setFill()
            fondo.fill()
            tratteggia(p.controlBorder, a.isReinforced ? 2 : 1.5)
        case .spento:
            AspettoMac.colore(p.raised).setFill()
            fondo.fill()
            tratteggia(p.separator, 1)
        }
        super.draw(dirtyRect)   // solo la scritta: il tasto non ha bordo di sistema
    }

    public override var focusRingMaskBounds: NSRect { bounds }
    public override func drawFocusRingMask() { contorno(0).fill() }
}
