//
//  AspettoMac.swift
//  ScaboMacLettura — l'aspetto di ScaboPDF sul Mac (decisione 48, giro «overhaul grafico, prima tappa», 20 dicembre 2026).
//
//  La tavolozza, la ricetta dei pulsanti e le decorazioni sono quelle dell'iPad (ScaboCore `Atmosphere`, ScaboAtmosphere); qui stanno
//  i modi del Mac di leggerle: le impostazioni di accessibilità di macOS, i colori di AppKit, il pulsante dell'app. Il Mac segue il
//  sistema (chiaro, scuro, Aumenta contrasto, Riduci trasparenza; con Differenzia senza colore non cambia niente, perché sul Mac nessuna
//  informazione sta nel solo colore) e ha le tre scelte nuove delle Impostazioni; i temi dell'iPad (Comfort, Ipovisione, Calma) sul Mac non ci sono ancora.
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

    /// I colori della lettura, con la luminosità del testo scelta: fondo, testo, titoli, segno del fuoco.
    public static func lettura(_ prefs: KeyValueStore, per aspetto: NSAppearance) -> ColoriLettura {
        let stile = resolvedReadingStyle(prefs, traits: tratti(aspetto))
        return ColoriLettura(
            fondo: colore(stile.colors.background), testo: colore(stile.colors.textPrimary),
            titoli: colore(stile.mutedAccents ? stile.colors.textPrimary : stile.colors.accentHeading),
            fuoco: colore(risolto(prefs, per: aspetto).palette.focus))
    }

    /// Un colore della tavolozza.
    public static func colore(_ hex: String) -> NSColor {
        let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        guard s.count == 6, let v = UInt32(s, radix: 16) else { return .textColor }
        return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }
}

/// I colori con cui si disegna un libro.
public struct ColoriLettura: Equatable {
    public var fondo, testo, titoli, fuoco: NSColor
    /// Senza una finestra dell'app intorno (le prove): i colori di sistema, come prima della decisione 48.
    static let diSistema = ColoriLettura(fondo: .textBackgroundColor, testo: .textColor, titoli: .textColor, fuoco: .labelColor)
}

/// Chiama `quandoCambia` ogni volta che l'aspetto può essere diverso: una scelta nelle Impostazioni o un'impostazione di
/// accessibilità di macOS. Il chiaro e lo scuro arrivano alle viste da `viewDidChangeEffectiveAppearance`.
@MainActor
final class OsservatoreAspetto {
    private var osservatori: [(NotificationCenter, NSObjectProtocol)] = []

    init(quandoCambia: @escaping @MainActor () -> Void) {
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
        let centrato = NSMutableParagraphStyle()
        centrato.alignment = .center
        let scritto = NSAttributedString(string: title, attributes: [
            .font: font ?? .systemFont(ofSize: 13, weight: .semibold), .foregroundColor: AspettoMac.colore(inchiostro), .paragraphStyle: centrato,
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
