//
//  ReadingStyle.swift
//  ScaboCore
//
//  Il "seam" puro del sistema di accessibilità visiva della lettura (design in
//  docs/DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md). Deriva, da preferenze + trait di
//  sistema, uno `ResolvedReadingStyle` che la reading view legge SIA in misura SIA
//  in resa — così `misurato == reso` per costruzione, esattamente come la leva
//  dimensione della Fase 0 (che resta dov'è: qui non si tocca la dimensione, si
//  aggiungono spaziatura/palette/differenziazione/guida).
//
//  CONFINE LOGICA / UI. Foundation-only, nessun UIKit. Le metriche sono `Double`;
//  l'app le converte in `CGFloat` e gli hex in `UIColor`. La derivazione è una
//  funzione PURA (`resolveReadingStyle`), testabile senza UI con input sintetici. I
//  colori vengono dalle atmosfere (`Atmosphere.swift`, decisione 48).
//
//  La doppia via "Fonte dell'aspetto" (design § 2): l'interruttore decide solo CHI
//  sceglie la palette — il sistema (A, `.followSystem`) o la scelta esplicita
//  dell'utente (B, `.appTheme`). I trait di accessibilità di sistema (Aumenta
//  contrasto, Differentiate Without Color, Scala di grigi) sono onorati SEMPRE,
//  sopra qualunque palette (design § 2.2). L'unica cosa che B scavalca è il
//  chiaro-scuro. La promozione dark→highContrast della Fase 0 è generalizzata a una
//  variante "a contrasto rinforzato" di OGNI tema (design § 2.3).
//

import Foundation

// MARK: - WCAG relative luminance / contrast (porting della matematica pura)

/// Utilità di contrasto WCAG 2.1 (SC 1.4.3 / 1.4.6 / 1.4.11): luminanza relativa e
/// rapporto di contrasto da stringhe hex `#RRGGBB`. Sorgente: WCAG 2.1 «relative
/// luminance» + «contrast ratio». Usata dal resolver (per scegliere la coppia di
/// massimo contrasto quando serve) e dai test di conformità.
public enum WCAGContrast {
    /// Canali lineari (0…1) da un hex `#RRGGBB` (o `RRGGBB`).
    static func linearChannels(_ hex: String) -> (r: Double, g: Double, b: Double) {
        let c = Array(hex.replacingOccurrences(of: "#", with: ""))
        func channel(_ i: Int) -> Double {
            guard i + 1 < c.count else { return 0 }
            let pair = String(c[i]) + String(c[i + 1])
            let v = Double(UInt8(pair, radix: 16) ?? 0) / 255.0
            return v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4)
        }
        return (channel(0), channel(2), channel(4))
    }

    /// Luminanza relativa WCAG (0 = nero, 1 = bianco).
    public static func relativeLuminance(_ hex: String) -> Double {
        let ch = linearChannels(hex)
        return 0.2126 * ch.r + 0.7152 * ch.g + 0.0722 * ch.b
    }

    /// Rapporto di contrasto WCAG tra due colori (1…21).
    public static func ratio(_ a: String, _ b: String) -> Double {
        let la = relativeLuminance(a)
        let lb = relativeLuminance(b)
        let hi = Swift.max(la, lb)
        let lo = Swift.min(la, lb)
        return (hi + 0.05) / (lo + 0.05)
    }

    /// Il colore che si vede quando `front`, con opacità `alpha`, copre `back`: la composizione dello schermo, canale per canale
    /// sui valori sRGB. Serve a misurare un tasto semitrasparente con qualunque cosa dietro (decisione 48).
    public static func mix(_ back: String, _ front: String, _ alpha: Double) -> String {
        func bytes(_ hex: String) -> [Double] {
            let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
            return [Double((v >> 16) & 0xFF), Double((v >> 8) & 0xFF), Double(v & 0xFF)]
        }
        let a = Swift.min(1, Swift.max(0, alpha))
        let seen = zip(bytes(back), bytes(front)).map { Int(($0 * (1 - a) + $1 * a).rounded()) }
        return String(format: "#%02X%02X%02X", seen[0], seen[1], seen[2])
    }
}

// MARK: - Le scelte dell'utente (persistite dalle Preferenze)

/// La "Fonte dell'aspetto" (design § 2): l'unico interruttore che decide chi sceglie
/// la palette. Non tocca i trait di accessibilità di sistema, che restano onorati.
public enum AppearanceSource: String, CaseIterable, Equatable, Sendable {
    /// A — l'app rispecchia il sistema (chiaro/scuro, Aumenta contrasto → rinforzato).
    case followSystem
    /// B — un tema ScaboPDF scelto tiene a prescindere dal chiaro/scuro di sistema.
    case appTheme
}

/// I quattro preset esclusivi (design § 4.1). Ognuno fissa la famiglia sfondo/
/// contrasto, il profilo di spaziatura di partenza e la ricchezza di differenziazione.
public enum ReadingPreset: String, CaseIterable, Equatable, Sendable {
    case standard    // scuro alto contrasto (equilibrio predefinito)
    case comfort     // crema, spaziato, riga cappata, contrasto sufficiente
    case ipovisione  // grande, contrasto massimo, differenziazione forte
    case calma       // distrazioni minime, accenti spenti, sobria
}

/// L'asse spaziatura (design § 4.2), come profili nominati anziché quattro cursori
/// continui: più accessibile a VoiceOver di sliders, e ogni profilo documenta il suo
/// rapporto con i pavimenti WCAG 1.4.12 (interlinea ≥1,5 / paragrafo ≥2× / lettere
/// ≥0,12× / parole ≥0,16× sono i MASSIMI che l'utente può imporre senza rottura; i
/// nostri default stanno sotto, con `comfortable` che centra i valori BDA 2023).
public enum SpacingProfile: String, CaseIterable, Equatable, Sendable {
    case compact
    case standard
    case comfortable  // BDA: interlinea 1,5; parole ≈3,5× lettere
    case generous
}

/// L'asse cromatico (design § 4.2). `standard` = gli accenti dell'atmosfera, scelti
/// sicuri per la visione dei colori (distinti con la vista normale e con le tre
/// dicromie, `AtmosphereTests`). `monochrome` = nessuna dipendenza dal
/// colore: gli accenti collassano sul colore del testo e la differenziazione è al
/// 100% non-cromatica (bordi/barre/parlato). Attivato anche automaticamente se il
/// sistema ha la Scala di grigi (`isGrayscaleEnabled`).
public enum AccentMode: String, CaseIterable, Equatable, Sendable {
    case standard
    case monochrome
}

/// La ricchezza della differenziazione visiva dei ruoli (derivata dal preset). Oggi nessuna vista la legge: titoli, barre e
/// riquadri hanno la stessa forma in ogni tema.
public enum DifferentiationLevel: String, Equatable, Sendable {
    case sober   // comfort / calma: box sobri, accenti misurati
    case full    // standard: differenziazione piena
    case strong  // ipovisione: box marcati, barre spesse, titoli grandi
}

// MARK: - Trait di sistema (input puri, letti dall'app da UIAccessibility)

/// Ciò che l'app PUÒ percepire del sistema (design § 3). Nota onesta: NON esiste API
/// per i filtri daltonismo (protan/deutan/tritan) né per la Tinta colore; l'unico
/// filtro rilevabile è la Scala di grigi (`isGrayscaleEnabled`). Questi campi sono
/// esattamente le proprietà `UIAccessibility` che l'app legge e passa qui.
public struct SystemAppearanceTraits: Equatable, Sendable {
    public var isDark: Bool                     // userInterfaceStyle == .dark
    public var increaseContrast: Bool           // isDarkerSystemColorsEnabled
    public var differentiateWithoutColor: Bool  // shouldDifferentiateWithoutColor
    public var grayscale: Bool                  // isGrayscaleEnabled (unico filtro leggibile)
    public var reduceTransparency: Bool         // isReduceTransparencyEnabled (pulsanti e decorazioni, decisione 48)
    public var buttonShapes: Bool               // «Forme pulsanti» (buttonShapesEnabled)

    public init(
        isDark: Bool,
        increaseContrast: Bool = false,
        differentiateWithoutColor: Bool = false,
        grayscale: Bool = false,
        reduceTransparency: Bool = false,
        buttonShapes: Bool = false
    ) {
        self.isDark = isDark
        self.increaseContrast = increaseContrast
        self.differentiateWithoutColor = differentiateWithoutColor
        self.grayscale = grayscale
        self.reduceTransparency = reduceTransparency
        self.buttonShapes = buttonShapes
    }
}

// MARK: - Le tinte risolte (hex) e lo stile risolto

/// I colori risolti della superficie di lettura (hex `#RRGGBB`). Gli accenti sono i
/// cinque ruoli di SPECS § A.2 (heading/link/warning/procedural/note), nella tavolozza
/// dell'atmosfera (`AtmospherePalettes`) e per sfondo: chiari sullo scuro, profondi sui
/// chiari.
public struct ReadingColors: Equatable, Sendable {
    public var background: String
    public var backgroundSecondary: String  // tinta dei box-ruolo, fondo barra
    public var border: String
    public var textPrimary: String
    public var textSecondary: String
    public var accentHeading: String
    public var accentLink: String
    public var accentWarning: String
    public var accentProcedural: String
    public var accentNote: String

    public init(
        background: String, backgroundSecondary: String, border: String,
        textPrimary: String, textSecondary: String,
        accentHeading: String, accentLink: String, accentWarning: String,
        accentProcedural: String, accentNote: String
    ) {
        self.background = background
        self.backgroundSecondary = backgroundSecondary
        self.border = border
        self.textPrimary = textPrimary
        self.textSecondary = textSecondary
        self.accentHeading = accentHeading
        self.accentLink = accentLink
        self.accentWarning = accentWarning
        self.accentProcedural = accentProcedural
        self.accentNote = accentNote
    }

    /// Tutti gli accenti collassati sul testo primario: modalità monocroma / Scala di
    /// grigi (nessuna dipendenza dal colore; la differenziazione è non-cromatica).
    /// Con Aumenta contrasto anche il separatore, che lì è marcato, perde la tinta.
    func monochromed(reinforced: Bool) -> ReadingColors {
        var c = self
        if reinforced { c.border = textSecondary }
        c.accentHeading = textPrimary
        c.accentLink = textPrimary
        c.accentWarning = textPrimary
        c.accentProcedural = textPrimary
        c.accentNote = textPrimary
        return c
    }
}

/// Lo stile di lettura risolto: l'unico valore che la reading view legge in MISURA e
/// in RESA. La dimensione del testo NON è qui (resta la leva Fase 0, sulla scala
/// Dynamic Type); qui vivono spaziatura, palette, larghezza-misura, differenziazione,
/// guida di lettura.
public struct ResolvedReadingStyle: Equatable, Sendable {
    public var colors: ReadingColors
    /// Base chiaro/scuro per `overrideUserInterfaceStyle` in posizione B.
    public var isDark: Bool
    /// Interlinea come moltiplicatore dell'altezza-riga naturale del font.
    public var lineHeightMultiple: Double
    /// Spaziatura fra paragrafi in em (× dimensione del font).
    public var paragraphSpacingEm: Double
    /// Crenatura (spaziatura fra lettere) in em.
    public var letterSpacingEm: Double
    /// Spaziatura fra parole aggiuntiva in em.
    public var wordSpacingEm: Double
    /// Larghezza massima della colonna di testo in punti (cappa la misura, design
    /// § 4.3: testo grande aggiunge righe invece di accorciare troppo la riga). `nil`
    /// = piena larghezza.
    public var maxContentWidth: Double?
    /// Ricchezza della differenziazione dei ruoli (box, barre, tinte). Calcolata e provata, ma oggi nessuna vista la legge.
    public var differentiation: DifferentiationLevel
    /// Accenti "spenti" (preset Calma): i titoli hanno il colore del testo e i riquadri
    /// niente fondo; la barra di lato resta com'è.
    public var mutedAccents: Bool
    /// Guida di lettura (comfort opt-in, design § 4.2): elemento a fuoco evidenziato,
    /// altri attenuati. Solo-visiva, inerte a VoiceOver.
    public var readingGuide: Bool
    /// Se rendere i box visivi dei ruoli apparato (AMENDMENT/QUOTED_TEXT_*/UPDATE_BLOCK
    /// /SECTION_DIVIDER). SEMPRE `true`: il box è un segnale di correttezza
    /// «mai-solo-colore» (design § 3.1), non decorazione. La sua forma è la stessa in
    /// ogni tema: `differentiation` oggi non la legge nessuna vista, e solo Calma
    /// (`mutedAccents`) toglie il fondo al riquadro.
    public var showRoleBoxes: Bool
    /// Se annunciare a voce l'identità delle NOTE (ripristina l'intro «Nota.»/«Nota lunga.» nel
    /// `accessibilityLabel`, al posto del solo earcon): opzione per chi non sente / display braille.
    /// Mai-solo-suono (gemello del mai-solo-colore). Opt-in: chi preferisce gli earcon resta com'è.
    public var noteSpokenLabels: Bool
    /// Se rendere le NOTE con un box visivo (come i ruoli-modifica): opzione per i sordi vedenti. Opt-in.
    public var showNoteBox: Bool
    /// L'opacità del testo fuori dal fuoco quando la guida di lettura è accesa (`dimmedTextOpacity`).
    public var guideDimming: Double

    public init(
        colors: ReadingColors, isDark: Bool, lineHeightMultiple: Double,
        paragraphSpacingEm: Double, letterSpacingEm: Double, wordSpacingEm: Double,
        maxContentWidth: Double?, differentiation: DifferentiationLevel,
        mutedAccents: Bool, readingGuide: Bool, showRoleBoxes: Bool,
        noteSpokenLabels: Bool = false, showNoteBox: Bool = false, guideDimming: Double = 0.5
    ) {
        self.guideDimming = guideDimming
        self.colors = colors
        self.isDark = isDark
        self.lineHeightMultiple = lineHeightMultiple
        self.paragraphSpacingEm = paragraphSpacingEm
        self.letterSpacingEm = letterSpacingEm
        self.wordSpacingEm = wordSpacingEm
        self.maxContentWidth = maxContentWidth
        self.differentiation = differentiation
        self.mutedAccents = mutedAccents
        self.readingGuide = readingGuide
        self.showRoleBoxes = showRoleBoxes
        self.noteSpokenLabels = noteSpokenLabels
        self.showNoteBox = showNoteBox
    }
}

// Le palette della lettura stanno in `Atmosphere.swift` (decisione 48): una tavolozza per
// atmosfera e per famiglia di sfondo, comune alla lettura e al resto dell'app.

// MARK: - Profili di spaziatura (valori)

extension SpacingProfile {
    /// (interlinea×, paragrafo em, lettere em, parole em). I default BDA 2023 stanno
    /// in `comfortable`; `generous` sale verso (ma sotto) i massimi WCAG 1.4.12.
    var values: (line: Double, paragraph: Double, letter: Double, word: Double) {
        switch self {
        case .compact: return (1.15, 0.35, 0.0, 0.0)
        case .standard: return (1.28, 0.65, 0.0, 0.0)
        case .comfortable: return (1.50, 1.00, 0.02, 0.07)  // BDA: 1,5 / parole ≈3,5× lettere
        case .generous: return (1.80, 1.50, 0.05, 0.18)
        }
    }
}

extension ReadingPreset {
    /// Il profilo di spaziatura di PARTENZA del preset (design § 4.1). È solo un punto
    /// di partenza: l'asse spaziatura resta poi regolabile.
    var startingSpacing: SpacingProfile {
        switch self {
        case .standard: return .standard
        case .comfort: return .comfortable
        case .ipovisione: return .comfortable
        case .calma: return .standard
        }
    }

    var differentiation: DifferentiationLevel {
        switch self {
        case .standard: return .full
        case .comfort: return .sober
        case .ipovisione: return .strong
        case .calma: return .sober
        }
    }
}

// MARK: - Il resolver puro

/// Deriva lo stile di lettura risolto da: la Fonte dell'aspetto, il preset, gli assi
/// (spaziatura, accento, guida) e i trait di sistema. PURO e testabile.
///
/// Precedenza (design § 2.2), applicata esattamente:
///  1. La Fonte dell'aspetto sceglie la FAMIGLIA di palette (sistema vs preset).
///  2. `increaseContrast` di sistema è onorato SEMPRE → variante rinforzata della
///     palette scelta (generalizzazione di dark→highContrast). Per la crema mantiene
///     lo sfondo e spinge il testo (design § 2.3).
///  3. `grayscale` / `AccentMode.monochrome` → accenti collassati sul testo.
///  4. `differentiateWithoutColor` → il grado di differenziazione sale da `.sober` a
///     `.full`. Oggi non cambia niente di ciò che si vede, perché nessuna vista legge
///     quel grado: i segnali che non sono colore (barra, riquadro, misura dei titoli)
///     ci sono sempre.
public func resolveReadingStyle(
    source: AppearanceSource,
    preset: ReadingPreset,
    spacing: SpacingProfile,
    accent: AccentMode,
    readingGuide: Bool,
    noteSpokenLabels: Bool = false,
    noteVisualBox: Bool = false,
    atmosphere: Atmosphere,
    brightness: TextBrightness = .balanced,
    traits: SystemAppearanceTraits
) -> ResolvedReadingStyle {

    // 1–2. Famiglia di palette + rinforzo contrasto, la stessa scelta di `resolveAppearance`:
    // la lettura e il resto dell'app hanno sempre la stessa tavolozza.
    let reinforce = traits.increaseContrast
    let family = PaletteFamily.resolve(source: source, preset: preset, traits: traits)
    let isDark = family.isDark
    var colors = AtmospherePalettes.reading(atmosphere, family, brightness: brightness, reinforced: reinforce)

    // 3. Monocromia (scelta o Scala di grigi di sistema): accenti sul testo.
    if accent == .monochrome || traits.grayscale {
        colors = colors.monochromed(reinforced: reinforce)
    }

    // 4. Differenziazione: dal preset, alzata se «Differentiate Without Color» (nessuna vista la legge, vedi sopra).
    var differentiation = (source == .followSystem) ? DifferentiationLevel.full : preset.differentiation
    if traits.differentiateWithoutColor, differentiation == .sober {
        differentiation = .full  // il grado da usare quando il sistema lo chiede
    }

    let s = spacing.values
    // Cappa la misura solo dove serve (Comfort), design § 4.3.
    let maxWidth: Double? = (source == .appTheme && preset == .comfort) ? 640 : nil
    // Accenti "spenti" solo in Calma e solo se non stiamo già rinforzando il contrasto.
    let muted = (source == .appTheme && preset == .calma) && !reinforce

    return ResolvedReadingStyle(
        colors: colors, isDark: isDark,
        lineHeightMultiple: s.line, paragraphSpacingEm: s.paragraph,
        letterSpacingEm: s.letter, wordSpacingEm: s.word,
        maxContentWidth: maxWidth, differentiation: differentiation,
        mutedAccents: muted, readingGuide: readingGuide, showRoleBoxes: true,
        noteSpokenLabels: noteSpokenLabels, showNoteBox: noteVisualBox,
        guideDimming: dimmedTextOpacity(colors, floor: family == .black || reinforce ? 7 : 4.5))
}

/// L'opacità del testo fuori dal fuoco con la guida di lettura: la metà, come sempre, oppure quanto basta perché il testo
/// attenuato (corpo e titoli) tenga il minimo sul fondo della pagina e su quello dei riquadri: 4,5 a 1, e 7 a 1 dove il contrasto è
/// quello massimo (Ipovisione, Aumenta contrasto). Con la luminosità «Attenuata» la metà non bastava. Un titolo colorato che intero non
/// arriva a 7 (sui fondi chiari) tiene 4,5. Vale anche per la parola trovata dalla ricerca, che è a colori invertiti: lì si attenuano la
/// scritta e il suo fondo, e in un riquadro la metà non bastava per poco (revisione fresca dell'overhaul, 22 dicembre 2026).
func dimmedTextOpacity(_ colors: ReadingColors, floor: Double = 4.5) -> Double {
    let surfaces = [colors.background, colors.backgroundSecondary]
    for step in 50...100 {
        let a = Double(step) / 100
        let holds = [colors.textPrimary, colors.accentHeading].allSatisfy { ink in
            surfaces.allSatisfy { surface in
                func least(_ whole: String) -> Double { WCAGContrast.ratio(ink, whole) >= floor ? floor : 4.5 }
                let seen = WCAGContrast.mix(surface, ink, a)
                return WCAGContrast.ratio(seen, surface) >= least(surface)
                    && WCAGContrast.ratio(WCAGContrast.mix(surface, colors.background, a), seen) >= least(colors.background)
            }
        }
        if holds { return a }
    }
    return 1
}
