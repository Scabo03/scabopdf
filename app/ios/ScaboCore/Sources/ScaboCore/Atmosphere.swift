//
//  Atmosphere.swift
//  ScaboCore
//
//  L'ASPETTO DELL'APP per atmosfere (decisione 48 del maintainer, 20 dicembre 2026; SPECS § A; DESIGN_ACCESSIBILITA_VISIVA_LETTURA
//  § 9). Un'atmosfera è una tavolozza più un linguaggio decorativo. La prima è l'ELETTRICO.
//
//  Qui sta la parte pura, comune a iPhone, iPad e Mac: le scelte della persona (decorazioni, pulsanti, luminosità del testo), le
//  tavolozze di ogni famiglia di sfondo, e la funzione che da scelte e stato del sistema ricava l'aspetto risolto. Solo Foundation:
//  nessun UIKit, nessun AppKit. Il disegno delle decorazioni sta nel pacchetto ScaboAtmosphere, l'applicazione alle viste nelle app.
//
//  ── Come si innesta nel sistema che c'era ────────────────────────────────────────────────────────────────────────────────
//
//  La Fonte dell'aspetto, i quattro preset, gli assi (dimensione, spaziatura, accenti, guida di lettura) e la precedenza dei tratti
//  di sistema restano quelli di `ReadingStyle.swift`. Le scelte nuove sono tre assi in più. Un asse mai toccato non si scrive nelle
//  preferenze: valgono i valori con cui parte il preset (`AppearanceAxes.startingPoint`), che così arriva anche a chi usava l'app già
//  prima. Scegliere un tema riporta i tre assi al suo punto di partenza, come già succede alla spaziatura.
//
//  ── I numeri ─────────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  Ogni coppia è misurata dalle prove (`AtmosphereTests`): il testo ha almeno 4,5 a 1 su ogni superficie su cui può stare (7 a 1
//  nella famiglia nera di Ipovisione), la forma e il bordo dei comandi almeno 3 a 1 (WCAG 1.4.11), gli accenti dei ruoli si
//  distinguono con la vista normale e con le tre dicromie più di quelli di prima (distanza CIEDE2000, simulazione di Machado).
//

import Foundation

// MARK: - Le scelte della persona

/// L'atmosfera dell'app: la sua tavolozza e il suo linguaggio decorativo. Finché è unica non si può scegliere, e le
/// Impostazioni non la mostrano (App Store Review Guidelines 2.5.19: nessuna funzione nascosta o dormiente).
public enum Atmosphere: String, CaseIterable, Hashable, Sendable {
    /// Scintille elettrostatiche piccolissime e intrecciate, piccole scariche, fulmini a catena.
    case elettrico
}

/// Quante decorazioni si vedono (asse nuovo, decisione 48). Solo al livello pieno si animano.
public enum DecorationLevel: String, CaseIterable, Hashable, Sendable {
    case full
    case discrete
    case none
}

/// Come sono fatti i pulsanti (asse nuovo, decisione 48).
public enum ButtonFill: String, CaseIterable, Hashable, Sendable {
    /// Fondo pieno e colorato: la strada principale, perché la forma si trova prima della scritta.
    case filled
    /// Solo il contorno, nel colore dell'atmosfera.
    case outlined
}

/// Quanto stacca il testo dallo sfondo (asse nuovo, decisione 48).
public enum TextBrightness: String, CaseIterable, Hashable, Sendable {
    /// Per chi viene abbagliato.
    case soft
    case balanced
    /// Per chi vuole il massimo stacco.
    case maximum
}

/// I tre assi nuovi insieme.
public struct AppearanceAxes: Hashable, Sendable {
    public var decorations: DecorationLevel
    public var buttons: ButtonFill
    public var brightness: TextBrightness

    public init(decorations: DecorationLevel, buttons: ButtonFill, brightness: TextBrightness) {
        self.decorations = decorations
        self.buttons = buttons
        self.brightness = brightness
    }

    /// I valori con cui parte ogni tema, finché la persona non tocca un asse.
    ///  - «Segui il sistema» e Standard: tutto pieno, luminosità equilibrata. È il carattere dell'app.
    ///  - Comfort: decorazioni discrete (il preset promette una lettura riposante), pulsanti pieni.
    ///  - Ipovisione: decorazioni discrete, perché col testo grande lo spazio serve alle forme dei comandi; pulsanti pieni e testo
    ///    alla massima luminosità, perché il preset promette il contrasto massimo.
    ///  - Calma: nessuna decorazione, pulsanti col solo contorno (meno masse colorate), testo attenuato.
    public static func startingPoint(source: AppearanceSource, preset: ReadingPreset) -> AppearanceAxes {
        guard source == .appTheme else {
            return AppearanceAxes(decorations: .full, buttons: .filled, brightness: .balanced)
        }
        switch preset {
        case .standard: return AppearanceAxes(decorations: .full, buttons: .filled, brightness: .balanced)
        case .comfort: return AppearanceAxes(decorations: .discrete, buttons: .filled, brightness: .balanced)
        case .ipovisione: return AppearanceAxes(decorations: .discrete, buttons: .filled, brightness: .maximum)
        case .calma: return AppearanceAxes(decorations: .none, buttons: .outlined, brightness: .soft)
        }
    }
}

// MARK: - Le famiglie di sfondo

/// Le cinque famiglie di sfondo, una per tema. Ogni atmosfera ha una tavolozza per famiglia: i temi restano riconoscibili da
/// un'atmosfera all'altra (la crema di Comfort resta crema, il nero di Ipovisione resta nero).
public enum PaletteFamily: String, CaseIterable, Hashable, Sendable {
    /// Scuro: preset Standard, e «Segui il sistema» col sistema scuro.
    case night
    /// Nero, contrasto massimo: Ipovisione, e il rinforzo di «Aumenta contrasto» sugli scuri.
    case black
    /// Chiaro: «Segui il sistema» col sistema chiaro.
    case mist
    /// Crema: preset Comfort.
    case cream
    /// Scuro smorzato: preset Calma.
    case calm

    public var isDark: Bool { self != .mist && self != .cream }

    /// La famiglia scelta dalla Fonte dell'aspetto, dal preset e da «Aumenta contrasto» (la promozione di sempre: sugli scuri si va
    /// al nero; sui chiari lo sfondo resta e si rinforzano testo e bordi, DESIGN § 2.3).
    public static func resolve(source: AppearanceSource, preset: ReadingPreset, traits: SystemAppearanceTraits) -> PaletteFamily {
        switch source {
        case .followSystem:
            guard traits.isDark else { return .mist }
            return traits.increaseContrast ? .black : .night
        case .appTheme:
            switch preset {
            case .standard: return traits.increaseContrast ? .black : .night
            case .comfort: return .cream
            case .ipovisione: return .black
            case .calma: return traits.increaseContrast ? .black : .calm
            }
        }
    }
}

// MARK: - La tavolozza dell'interfaccia

/// I colori di un'atmosfera su una famiglia di sfondo (hex `#RRGGBB`).
public struct InterfacePalette: Hashable, Sendable {
    /// Il fondo della schermata.
    public var page: String
    /// Il fondo delle righe, dei riquadri e delle finestre.
    public var card: String
    /// Una superficie sopra il riquadro: un comando spento, una casella.
    public var raised: String
    /// Una riga di separazione: decorativa, mai il bordo di un comando.
    public var separator: String
    /// Il bordo che dice dove comincia un comando (almeno 3 a 1 su ogni superficie).
    public var controlBorder: String
    public var text: String
    public var textSecondary: String
    /// L'accento dei simboli, delle spunte, dei contorni e delle scritte che agiscono.
    public var accent: String
    /// Il fondo dei tasti pieni, il suo tono più chiaro (l'angolo che sfuma) e la scritta che ci sta sopra.
    public var fill: String
    public var fillHighlight: String
    public var onFill: String
    /// L'indicatore del fuoco della tastiera.
    public var focus: String
    /// I toni delle decorazioni, dal più profondo al più acceso. Non portano mai un'informazione.
    public var sparks: [String]

    public init(page: String, card: String, raised: String, separator: String, controlBorder: String, text: String,
                textSecondary: String, accent: String, fill: String, fillHighlight: String, onFill: String, focus: String,
                sparks: [String]) {
        self.page = page
        self.card = card
        self.raised = raised
        self.separator = separator
        self.controlBorder = controlBorder
        self.text = text
        self.textSecondary = textSecondary
        self.accent = accent
        self.fill = fill
        self.fillHighlight = fillHighlight
        self.onFill = onFill
        self.focus = focus
        self.sparks = sparks
    }

    /// Il fondo di un tasto pieno mentre lo si preme. Va dalla parte che AUMENTA lo stacco della scritta: più scuro sotto una scritta
    /// chiara, il tono più chiaro sotto una scritta scura. Senza colore, dove i due toni coincidono, si avvicina alla pagina.
    public var fillPressed: String {
        let darkInk = WCAGContrast.ratio(onFill, "#FFFFFF") > WCAGContrast.ratio(onFill, "#000000")
        let pressed = darkInk ? fillHighlight : WCAGContrast.mix(fill, "#000000", 0.24)
        return WCAGContrast.ratio(pressed, fill) > 1.12 ? pressed : WCAGContrast.mix(fill, page, 0.16)
    }

    /// Il fondo di un interruttore acceso: il pomello di sistema è bianco, e sui pieni chiari dei temi scuri sparirebbe. Allora il pieno
    /// scurisce verso la pagina quanto basta al pomello, e non di più: resta così anche ben staccato dalla riga.
    public var switchOn: String {
        stride(from: 1.0, through: 0.3, by: -0.02).map { WCAGContrast.mix(page, fill, $0) }
            .first { WCAGContrast.ratio($0, "#FFFFFF") >= 3.1 } ?? fill
    }

    /// Senza colore (scelta «Senza colore», o Scala di grigi di sistema): accenti, tasti e decorazioni nei toni del testo. La forma
    /// dei comandi resta la stessa, e resta il contrasto.
    func monochromed() -> InterfacePalette {
        var p = self
        p.accent = text
        p.fill = text
        p.fillHighlight = text
        p.onFill = page
        p.controlBorder = textSecondary
        p.focus = text
        p.sparks = [0.22, 0.42, 0.66, 1.0].map { WCAGContrast.mix(page, text, $0) }
        return p
    }
}

/// Le tavolozze delle atmosfere, per famiglia di sfondo.
public enum AtmospherePalettes {

    /// La tavolozza dell'interfaccia, col testo alla luminosità scelta. `reinforced` («Aumenta contrasto») porta sempre il testo
    /// alla massima e marca i bordi.
    public static func interface(_ atmosphere: Atmosphere, _ family: PaletteFamily, brightness: TextBrightness,
                                 reinforced: Bool = false) -> InterfacePalette {
        var palette: InterfacePalette
        switch atmosphere {
        case .elettrico: palette = elettrico(family)
        }
        let ink = inks(atmosphere, family)
        switch reinforced ? .maximum : brightness {
        case .soft: palette.text = ink.soft
        case .balanced: palette.text = ink.balanced
        case .maximum: palette.text = ink.maximum
        }
        if reinforced {
            palette.separator = palette.controlBorder
            palette.controlBorder = palette.text
            palette.textSecondary = ink.reinforcedSecondary
        }
        return palette
    }

    /// I colori dei ruoli del contenuto nella lettura, sulla stessa tavolozza.
    public static func reading(_ atmosphere: Atmosphere, _ family: PaletteFamily, brightness: TextBrightness,
                               reinforced: Bool = false) -> ReadingColors {
        let p = interface(atmosphere, family, brightness: brightness, reinforced: reinforced)
        let a = roles(atmosphere, family)
        return ReadingColors(
            background: p.page, backgroundSecondary: p.card, border: p.separator,
            textPrimary: p.text, textSecondary: p.textSecondary,
            accentHeading: a.heading, accentLink: a.link, accentWarning: a.warning, accentProcedural: a.procedural, accentNote: a.note)
    }

    struct Inks { let soft: String; let balanced: String; let maximum: String; let reinforcedSecondary: String }
    struct Roles { let heading: String; let link: String; let warning: String; let procedural: String; let note: String }

    // MARK: Elettrico

    private static func elettrico(_ family: PaletteFamily) -> InterfacePalette {
        switch family {
        case .night:
            return InterfacePalette(
                page: "#070B21", card: "#10173B", raised: "#1A2352", separator: "#2C3874", controlBorder: "#7387E0",
                text: "#E3E8FA", textSecondary: "#A9B5E2", accent: "#6FE7F7",
                fill: "#1FD2F0", fillHighlight: "#8AEFFF", onFill: "#03101F", focus: "#FFFFFF",
                sparks: ["#1B2FA0", "#2E63FF", "#19C8F0", "#D9FBFF"])
        case .black:
            return InterfacePalette(
                page: "#000000", card: "#0A0F28", raised: "#141B40", separator: "#4C5AA0", controlBorder: "#9DAEFF",
                text: "#F1F4FF", textSecondary: "#C6D0F5", accent: "#8BEFFC",
                fill: "#37E0FB", fillHighlight: "#A9F5FF", onFill: "#000A14", focus: "#FFFFFF",
                sparks: ["#16277F", "#2B5CF0", "#1CC4EC", "#E2FCFF"])
        case .mist:
            return InterfacePalette(
                page: "#F1F5FF", card: "#FCFDFF", raised: "#E2E9FC", separator: "#C2CDF0", controlBorder: "#5C6DB8",
                text: "#0D1233", textSecondary: "#434D7E", accent: "#0B46C4",
                fill: "#0C4AD6", fillHighlight: "#2C66E8", onFill: "#FFFFFF", focus: "#0D1233",
                sparks: ["#A9BEF7", "#5B86F5", "#0E9FC4", "#0A3FD0"])
        case .cream:
            return InterfacePalette(
                page: "#F5F2EB", card: "#FBF9F4", raised: "#E9E4D8", separator: "#D3CCBC", controlBorder: "#66688A",
                text: "#191C2B", textSecondary: "#4A4C5E", accent: "#1845AE",
                fill: "#1B4BBB", fillHighlight: "#3A66CE", onFill: "#FFFFFF", focus: "#191C2B",
                sparks: ["#C3C8E2", "#7D95DC", "#2E93AE", "#1B4BBB"])
        case .calm:
            return InterfacePalette(
                page: "#10131D", card: "#191E2C", raised: "#232A3C", separator: "#333C55", controlBorder: "#7C8AB0",
                text: "#D6DAE6", textSecondary: "#A0A9C2", accent: "#9CCEDC",
                fill: "#8FC6D6", fillHighlight: "#B5DCE7", onFill: "#0B121C", focus: "#F4F6FC",
                sparks: ["#25304F", "#3D5688", "#5C97AC", "#B9DDE7"])
        }
    }

    private static func inks(_ atmosphere: Atmosphere, _ family: PaletteFamily) -> Inks {
        switch (atmosphere, family) {
        case (.elettrico, .night): return Inks(soft: "#BAC4E6", balanced: "#E3E8FA", maximum: "#FFFFFF", reinforcedSecondary: "#D5DDF8")
        case (.elettrico, .black): return Inks(soft: "#CCD4F0", balanced: "#F1F4FF", maximum: "#FFFFFF", reinforcedSecondary: "#DCE3FA")
        case (.elettrico, .mist): return Inks(soft: "#333C66", balanced: "#0D1233", maximum: "#000000", reinforcedSecondary: "#252C52")
        case (.elettrico, .cream): return Inks(soft: "#3A3C4C", balanced: "#191C2B", maximum: "#000000", reinforcedSecondary: "#2A2C3A")
        case (.elettrico, .calm): return Inks(soft: "#B4BBCC", balanced: "#D6DAE6", maximum: "#F4F6FC", reinforcedSecondary: "#D6DAE6")
        }
    }

    private static func roles(_ atmosphere: Atmosphere, _ family: PaletteFamily) -> Roles {
        switch (atmosphere, family) {
        case (.elettrico, .night):
            return Roles(heading: "#77F6FE", link: "#73B2FF", warning: "#FF5B34", procedural: "#EFD76D", note: "#D175B5")
        case (.elettrico, .black):
            return Roles(heading: "#7DF7F7", link: "#99C9FF", warning: "#FF8E4F", procedural: "#F8E39B", note: "#DB94C8")
        case (.elettrico, .mist):
            return Roles(heading: "#0448E1", link: "#063238", warning: "#B04100", procedural: "#452C08", note: "#813675")
        case (.elettrico, .cream):
            return Roles(heading: "#0345E1", link: "#063737", warning: "#AA4004", procedural: "#452C08", note: "#7F1D74")
        case (.elettrico, .calm):
            return Roles(heading: "#75BDBD", link: "#98A2E5", warning: "#CB8665", procedural: "#CEB84A", note: "#F2CEF3")
        }
    }
}

// MARK: - La lastra dei pulsanti

/// La ricetta di un tasto: quanto è coperto il fondo, quanto si vede l'angolo più chiaro, se dietro c'è il vetro di sistema, e il
/// bordo. Il vetro lo governa il sistema (il cursore del Liquid Glass, Riduci trasparenza, Aumenta contrasto); la lastra colorata
/// davanti al vetro garantisce la leggibilità con qualunque cosa ci stia dietro.
public struct ButtonPlate: Hashable, Sendable {
    /// Opacità della lastra colorata (0 = solo contorno, 1 = piena).
    public var opacity: Double
    /// Quanto l'angolo in alto all'inizio sfuma verso il tono più chiaro (0 = niente).
    public var highlight: Double
    /// Il vetro di sistema dietro la lastra.
    public var usesGlass: Bool
    /// Lo spessore del bordo, in punti (0 = niente bordo).
    public var borderWidth: Double

    public init(opacity: Double, highlight: Double, usesGlass: Bool, borderWidth: Double) {
        self.opacity = opacity
        self.highlight = highlight
        self.usesGlass = usesGlass
        self.borderWidth = borderWidth
    }

    /// Quanta variabilità si vuole, quando la leggibilità la permette: «poca» (decisione 48).
    static let desiredOpacity = 0.88
    static let desiredHighlight = 0.75

    /// La lastra più trasparente che regge con QUALUNQUE sfondo dietro: si provano i due estremi, il nero e il bianco, e il fondo
    /// della schermata, con ogni tono che la lastra può avere (il colore pieno, l'angolo chiaro, il tasto premuto). Dove la scritta o la
    /// forma non reggono, il tasto prende più colore, fino a coprire del tutto.
    static func minimumOpacity(_ p: InterfacePalette, text: Double = 4.5, shape: Double = 3) -> Double {
        let tones = [p.fill, WCAGContrast.mix(p.fill, p.fillHighlight, desiredHighlight), p.fillPressed]
        for step in stride(from: Int(desiredOpacity * 100), through: 100, by: 1) {
            let a = Double(step) / 100
            let holds = ["#000000", "#FFFFFF", p.page].allSatisfy { behind in
                tones.allSatisfy { tone in
                    let seen = WCAGContrast.mix(behind, tone, a)
                    return WCAGContrast.ratio(seen, p.onFill) >= text && WCAGContrast.ratio(seen, p.page) >= shape
                }
            }
            if holds { return a }
        }
        return 1
    }

    static func resolve(buttons: ButtonFill, palette: InterfacePalette, traits: SystemAppearanceTraits) -> ButtonPlate {
        // Riduci trasparenza e Aumenta contrasto: lastra piena e uniforme, niente vetro.
        let solid = traits.reduceTransparency || traits.increaseContrast
        let strong = traits.increaseContrast || traits.buttonShapes
        switch buttons {
        case .filled:
            return ButtonPlate(
                opacity: solid ? 1 : minimumOpacity(palette),
                highlight: solid ? 0 : desiredHighlight, usesGlass: !solid, borderWidth: strong ? 2 : 0)
        case .outlined:
            return ButtonPlate(opacity: 0, highlight: 0, usesGlass: false, borderWidth: strong ? 3 : 2)
        }
    }
}

// MARK: - L'aspetto risolto

/// L'aspetto dell'app in questo momento: ciò che le viste leggono. Un valore solo, confrontabile, che l'app mette nei tratti della
/// finestra: quando cambia, colori e forme si aggiornano da soli.
public struct ResolvedAppearance: Hashable, Sendable {
    public var atmosphere: Atmosphere
    public var family: PaletteFamily
    public var isDark: Bool
    public var palette: InterfacePalette
    public var decorations: DecorationLevel
    /// Vero se gli aloni delle decorazioni si disegnano: con Riduci trasparenza restano i tratti pieni, senza veli.
    public var decorationGlow: Bool
    public var buttons: ButtonFill
    public var plate: ButtonPlate
    /// Vero con «Aumenta contrasto» acceso.
    public var isReinforced: Bool

    public init(atmosphere: Atmosphere, family: PaletteFamily, isDark: Bool, palette: InterfacePalette, decorations: DecorationLevel,
                decorationGlow: Bool, buttons: ButtonFill, plate: ButtonPlate, isReinforced: Bool) {
        self.atmosphere = atmosphere
        self.family = family
        self.isDark = isDark
        self.palette = palette
        self.decorations = decorations
        self.decorationGlow = decorationGlow
        self.buttons = buttons
        self.plate = plate
        self.isReinforced = isReinforced
    }
}

/// Ricava l'aspetto risolto da scelte e tratti del sistema. Pura, come `resolveReadingStyle`, di cui condivide famiglia e precedenza.
public func resolveAppearance(
    atmosphere: Atmosphere = .elettrico,
    source: AppearanceSource,
    preset: ReadingPreset,
    accent: AccentMode,
    axes: AppearanceAxes,
    traits: SystemAppearanceTraits
) -> ResolvedAppearance {
    let family = PaletteFamily.resolve(source: source, preset: preset, traits: traits)
    var palette = AtmospherePalettes.interface(atmosphere, family, brightness: axes.brightness, reinforced: traits.increaseContrast)
    if accent == .monochrome || traits.grayscale { palette = palette.monochromed() }
    return ResolvedAppearance(
        atmosphere: atmosphere, family: family, isDark: family.isDark, palette: palette,
        decorations: axes.decorations, decorationGlow: !traits.reduceTransparency,
        buttons: axes.buttons, plate: ButtonPlate.resolve(buttons: axes.buttons, palette: palette, traits: traits),
        isReinforced: traits.increaseContrast)
}

// MARK: - Quando le decorazioni si muovono

/// Ciò che decide se le decorazioni si animano. Una condizione sola contraria basta a fermarle.
public struct DecorationMotionState: Equatable, Sendable {
    public var level: DecorationLevel
    public var reduceMotion: Bool
    /// «Attenua luci lampeggianti» del sistema.
    public var dimFlashingLights: Bool
    public var lowPower: Bool
    /// Stato termico serio o critico.
    public var overheated: Bool
    public var appActive: Bool
    public var screenVisible: Bool

    public init(level: DecorationLevel, reduceMotion: Bool, dimFlashingLights: Bool, lowPower: Bool, overheated: Bool,
                appActive: Bool, screenVisible: Bool) {
        self.level = level
        self.reduceMotion = reduceMotion
        self.dimFlashingLights = dimFlashingLights
        self.lowPower = lowPower
        self.overheated = overheated
        self.appActive = appActive
        self.screenVisible = screenVisible
    }

    public var moves: Bool {
        level == .full && !reduceMotion && !dimFlashingLights && !lowPower && !overheated && appActive && screenVisible
    }
}
