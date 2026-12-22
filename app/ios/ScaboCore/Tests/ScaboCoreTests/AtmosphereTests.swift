//
//  AtmosphereTests.swift
//  ScaboCoreTests
//
//  Le tavolozze delle atmosfere misurate in OGNI combinazione di atmosfera, famiglia di sfondo, luminosità del testo, «Aumenta
//  contrasto» e «Senza colore» (decisione 48; WCAG 1.4.3, 1.4.6, 1.4.11, 1.4.1), la lastra dei tasti nel caso peggiore, i punti di
//  partenza dei temi, le preferenze, e quando le decorazioni si muovono.
//  Con `SCABO_TABELLA_CONTRASTI=<percorso>` la prova scrive anche la tabella dei numeri, per i documenti e il referto.
//

import Foundation
import XCTest
@testable import ScaboCore

final class AtmosphereTests: XCTestCase {

    private struct Combination {
        let atmosphere: Atmosphere
        let family: PaletteFamily
        let brightness: TextBrightness
        let reinforced: Bool
        let monochrome: Bool
        var name: String {
            "\(atmosphere.rawValue)/\(family.rawValue)/\(brightness.rawValue)\(reinforced ? "/contrasto" : "")\(monochrome ? "/senza colore" : "")"
        }
        var palette: InterfacePalette {
            let p = AtmospherePalettes.interface(atmosphere, family, brightness: brightness, reinforced: reinforced)
            return monochrome ? p.monochromed(reinforced: reinforced) : p
        }
        var reading: ReadingColors {
            let c = AtmospherePalettes.reading(atmosphere, family, brightness: brightness, reinforced: reinforced)
            return monochrome ? c.monochromed(reinforced: reinforced) : c
        }
        var traits: SystemAppearanceTraits { SystemAppearanceTraits(isDark: family.isDark, increaseContrast: reinforced) }
    }

    private var combinations: [Combination] {
        Atmosphere.allCases.flatMap { a in
            PaletteFamily.allCases.flatMap { f in
                TextBrightness.allCases.flatMap { b in
                    [false, true].flatMap { r in
                        [false, true].map { m in Combination(atmosphere: a, family: f, brightness: b, reinforced: r, monochrome: m) }
                    }
                }
            }
        }
    }

    /// La soglia del testo: 4,5 a 1; nella famiglia nera (Ipovisione) e con «Aumenta contrasto» 7 a 1.
    private func textFloor(_ c: Combination) -> Double { c.family == .black || c.reinforced ? 7 : 4.5 }

    // MARK: - Testo

    func test_testo_suOgniSuperficie_inOgniCombinazione() {
        for c in combinations {
            let p = c.palette
            for (where_, surface) in [("pagina", p.page), ("riquadro", p.card), ("rilievo", p.raised)] {
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(p.text, surface), textFloor(c), "\(c.name): testo su \(where_)")
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(p.textSecondary, surface), textFloor(c), "\(c.name): testo secondario su \(where_)")
                // Nella famiglia nera 7 a 1 vale per tutto (SPECS § A.2).
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(p.accent, surface), c.family == .black ? 7 : 4.5, "\(c.name): accento su \(where_)")
            }
        }
    }

    /// SPECS § A.2: nessuna superficie è di bianco puro, e il nero puro è solo la pagina della famiglia nera. Il testo è bianco o nero puro solo
    /// quando lo vuole la persona: luminosità massima, Ipovisione, Aumenta contrasto.
    func test_biancoENeroPuri_soloDoveSonoUnaScelta() {
        for c in combinations {
            let p = c.palette, r = c.reading
            for surface in [p.page, p.card, p.raised, r.background, r.backgroundSecondary] {
                XCTAssertNotEqual(surface.uppercased(), "#FFFFFF", "\(c.name): una superficie")
            }
            guard c.family != .black else { continue }
            for page in [p.page, r.background] { XCTAssertNotEqual(page.uppercased(), "#000000", "\(c.name): la pagina") }
            guard c.brightness != .maximum, !c.reinforced else { continue }
            for ink in [p.text, r.textPrimary] {
                XCTAssertFalse(["#FFFFFF", "#000000"].contains(ink.uppercased()), "\(c.name): il testo è \(ink)")
            }
        }
    }

    /// I ruoli del contenuto nella lettura: sul fondo e nel riquadro dei box.
    func test_accentiDellaLettura_inOgniCombinazione() {
        for c in combinations {
            let r = c.reading
            for surface in [r.background, r.backgroundSecondary] {
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(r.textPrimary, surface), textFloor(c), "\(c.name): corpo")
                for (role, hex) in [("titoli", r.accentHeading), ("collegamenti", r.accentLink), ("avvisi", r.accentWarning),
                                    ("procedura", r.accentProcedural), ("note", r.accentNote)] {
                    let least = c.family == .black ? 7 : (c.reinforced ? 5 : 4.5)
                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(hex, surface), least, "\(c.name): \(role)")
                }
            }
        }
    }

    /// Il testo attenuato dalla guida di lettura resta leggibile, anche con la luminosità «Attenuata».
    func test_guidaDiLettura_ilTestoAttenuatoTieneIlMinimo() {
        // Gli scuri con «Aumenta contrasto» passano alla famiglia nera: notte e calma rinforzate nell'app non esistono.
        for c in combinations where !(c.reinforced && c.family.isDark && c.family != .black) {
            let r = c.reading
            let a = dimmedTextOpacity(r, floor: textFloor(c))
            XCTAssertGreaterThanOrEqual(a, 0.5)
            XCTAssertLessThan(a, 0.92, "\(c.name): attenuato, ma si vede che lo è")
            for surface in [r.background, r.backgroundSecondary] {
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(WCAGContrast.mix(surface, r.textPrimary, a), surface), textFloor(c), "\(c.name): corpo")
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(WCAGContrast.mix(surface, r.accentHeading, a), surface), c.family == .black ? 7 : 4.5, "\(c.name): titoli")
                // La parola trovata dalla ricerca: il colore della pagina sul colore del testo, attenuati tutti e due.
                let found = WCAGContrast.mix(surface, r.background, a)
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(found, WCAGContrast.mix(surface, r.textPrimary, a)), textFloor(c), "\(c.name): parola trovata")
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(found, WCAGContrast.mix(surface, r.accentHeading, a)), c.family == .black ? 7 : 4.5,
                                            "\(c.name): parola trovata in un titolo")
            }
        }
    }

    /// Le tre luminosità si distinguono davvero, nell'ordine giusto.
    func test_luminosita_treGradiniInOrdine() {
        for a in Atmosphere.allCases {
            for f in PaletteFamily.allCases {
                let r = TextBrightness.allCases.map { b -> Double in
                    let p = AtmospherePalettes.interface(a, f, brightness: b)
                    return WCAGContrast.ratio(p.text, p.page)
                }
                XCTAssertLessThan(r[0] * 1.2, r[1], "\(a)/\(f): attenuata e equilibrata")
                XCTAssertLessThan(r[1] * 1.05, r[2], "\(a)/\(f): equilibrata e massima")
            }
        }
    }

    /// Lo stile che la lettura riceve davvero, non la formula: fuori dal fuoco il corpo del libro tiene 7 a 1 nel nero di Ipovisione e con
    /// «Aumenta contrasto», altrimenti 4,5 a 1.
    func test_guidaDiLettura_nelloStileRisolto_ilCorpoTieneIlMinimo() {
        let choices: [(AppearanceSource, ReadingPreset)] = [(.followSystem, .standard)] + ReadingPreset.allCases.map { (.appTheme, $0) }
        for atmosphere in Atmosphere.allCases {
            for (source, preset) in choices {
                for brightness in TextBrightness.allCases {
                    for (dark, contrast) in [(false, false), (true, false), (false, true), (true, true)] {
                        let t = SystemAppearanceTraits(isDark: dark, increaseContrast: contrast)
                        let s = resolveReadingStyle(source: source, preset: preset, spacing: .standard, accent: .standard, readingGuide: true,
                                                    atmosphere: atmosphere, brightness: brightness, traits: t)
                        let floor = contrast || PaletteFamily.resolve(source: source, preset: preset, traits: t) == .black ? 7 : 4.5
                        for surface in [s.colors.background, s.colors.backgroundSecondary] {
                            let seen = WCAGContrast.mix(surface, s.colors.textPrimary, s.guideDimming)
                            XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(seen, surface), floor, "\(atmosphere)/\(source)/\(preset)/\(brightness), scuro \(dark), contrasto \(contrast)")
                        }
                    }
                }
            }
        }
    }

    // MARK: - Senza abbaglio (decisione 49)

    /// Oro e arancio dell'Ambra, verde acido e lime dell'Acido sono i toni più a rischio di abbagliare. Sulle pagine scure un tasto di queste
    /// atmosfere non è mai più luminoso di quello dell'Elettrico, né nel colore pieno (sotto la metà della luminanza del bianco) né nell'angolo
    /// chiaro; e il testo attenuato, per chi viene abbagliato, non stacca più di quello dell'Elettrico.
    func test_ambraEAcido_nonAbbagliano() {
        for atmosphere in [Atmosphere.ambra, .acido] {
            for f in PaletteFamily.allCases where f.isDark {
                let warm = AtmospherePalettes.interface(atmosphere, f, brightness: .soft)
                let electric = AtmospherePalettes.interface(.elettrico, f, brightness: .soft)
                func light(_ hex: String) -> Double { WCAGContrast.relativeLuminance(hex) }
                XCTAssertLessThanOrEqual(light(warm.fill), light(electric.fill), "\(atmosphere)/\(f): il tasto")
                XCTAssertLessThan(light(warm.fill), 0.5, "\(atmosphere)/\(f): il tasto")
                XCTAssertLessThanOrEqual(light(warm.fillHighlight), light(electric.fillHighlight), "\(atmosphere)/\(f): l'angolo chiaro del tasto")
                XCTAssertLessThanOrEqual(WCAGContrast.ratio(warm.text, warm.page), WCAGContrast.ratio(electric.text, electric.page),
                                         "\(atmosphere)/\(f): il testo attenuato")
                // L'Acido anche nell'accento (simboli, contorni, scritte che agiscono): il verde acido abbaglia più dell'oro. (L'Ambra della
                // seconda tappa ha l'accento un poco più luminoso dell'Elettrico, e resta com'è: è già nelle mani dei tester.)
                if atmosphere == .acido {
                    XCTAssertLessThanOrEqual(light(warm.accent), light(electric.accent), "\(f): l'accento dell'Acido")
                }
            }
            // Sulle pagine chiare niente oro chiaro né lime nei comandi e negli accenti: sparirebbero. Ambra bruciata e verde bosco, almeno 5,5
            // a 1 sulla pagina.
            for f in PaletteFamily.allCases where !f.isDark {
                let p = AtmospherePalettes.interface(atmosphere, f, brightness: .balanced)
                for hex in [p.accent, p.fill] { XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(hex, p.page), 5.5, "\(atmosphere)/\(f)") }
            }
        }
    }

    /// Con l'Elettrico il testo dei libri ha i colori della prima tappa (build 74 dell'iPad e 10 del Mac), scritti qui per esteso, anche con
    /// Aumenta contrasto: i blu nuovi stanno solo nei comandi e nelle decorazioni.
    func test_elettrico_iColoriDeiLibri_sonoQuelliDellaPrimaTappa() {
        let first: [(PaletteFamily, [String], reinforced: [String])] = [
            (.night, ["#070B21", "#10173B", "#2C3874", "#E3E8FA", "#A9B5E2", "#77F6FE", "#73B2FF", "#FF5B34", "#EFD76D", "#D175B5"], ["#7387E0", "#FFFFFF", "#D5DDF8"]),
            (.black, ["#000000", "#0A0F28", "#4C5AA0", "#F1F4FF", "#C6D0F5", "#7DF7F7", "#99C9FF", "#FF8E4F", "#F8E39B", "#DB94C8"], ["#9DAEFF", "#FFFFFF", "#DCE3FA"]),
            (.mist, ["#F1F5FF", "#FCFDFF", "#C2CDF0", "#0D1233", "#434D7E", "#0448E1", "#063238", "#B04100", "#452C08", "#813675"], ["#5C6DB8", "#000000", "#252C52"]),
            (.cream, ["#F5F2EB", "#FBF9F4", "#D3CCBC", "#191C2B", "#4A4C5E", "#0345E1", "#063737", "#AA4004", "#452C08", "#7F1D74"], ["#66688A", "#000000", "#2A2C3A"]),
            (.calm, ["#10131D", "#191E2C", "#333C55", "#D6DAE6", "#A0A9C2", "#75BDBD", "#98A2E5", "#CB8665", "#CEB84A", "#F2CEF3"], ["#7C8AB0", "#F4F6FC", "#D6DAE6"]),
        ]
        XCTAssertEqual(first.count, PaletteFamily.allCases.count)
        for (family, plain, reinforced) in first {
            func all(_ c: ReadingColors) -> [String] {
                [c.background, c.backgroundSecondary, c.border, c.textPrimary, c.textSecondary, c.accentHeading, c.accentLink, c.accentWarning, c.accentProcedural, c.accentNote]
            }
            XCTAssertEqual(all(AtmospherePalettes.reading(.elettrico, family, brightness: .balanced)), plain, "\(family)")
            // Aumenta contrasto cambia il separatore e i due testi, e basta.
            XCTAssertEqual(all(AtmospherePalettes.reading(.elettrico, family, brightness: .balanced, reinforced: true)),
                           plain.prefix(2) + reinforced + plain.suffix(5), "\(family), Aumenta contrasto")
        }
    }

    /// Ogni atmosfera dà alle decorazioni i toni che chi le disegna si aspetta, tutti diversi, e tre toni al filo della barra.
    func test_toniDelleDecorazioni() {
        for a in Atmosphere.allCases {
            for f in PaletteFamily.allCases {
                let p = AtmospherePalettes.interface(a, f, brightness: .balanced)
                XCTAssertEqual(p.sparks.count, a == .elettrico ? 8 : 6, "\(a)/\(f)")
                XCTAssertEqual(Set(p.sparks).count, p.sparks.count, "\(a)/\(f)")
                XCTAssertEqual(p.thread.count, 3, "\(a)/\(f)")
            }
        }
    }

    // MARK: - Forme

    /// Il bordo e il fondo dei comandi, e l'indicatore del fuoco, sullo sfondo intorno (WCAG 1.4.11).
    func test_formeDeiComandi_almenoTreAUno() {
        for c in combinations {
            let p = c.palette
            for (where_, surface) in [("pagina", p.page), ("riquadro", p.card), ("rilievo", p.raised)] {
                for (shape, hex) in [("bordo", p.controlBorder), ("contorno", p.accent), ("pieno", p.fill), ("fuoco", p.focus)] {
                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(hex, surface), 3, "\(c.name): \(shape) su \(where_)")
                }
            }
        }
    }

    /// Il tasto pieno nel CASO PEGGIORE: il vetro al massimo della trasparenza è come se non ci fosse, e dietro la lastra può esserci
    /// qualunque colore. La scritta tiene 4,5 a 1 (7 a 1 nella famiglia nera e con «Aumenta contrasto») e la forma 3 a 1 con ogni tono di
    /// decorazione, col nero e col bianco: nel colore pieno, nell'angolo più chiaro e mentre il tasto è premuto. I toni si compongono
    /// come li compone lo schermo: prima la sfumatura, poi la lastra sopra ciò che c'è dietro.
    func test_tastoPieno_nelCasoPeggiore() {
        for c in combinations {
            let p = c.palette
            let plate = ButtonPlate.resolve(buttons: .filled, palette: p, traits: c.traits)
            XCTAssertGreaterThanOrEqual(plate.opacity, 0.88, c.name)
            for (where_, tone) in plateTones(p, plate) {
                for behind in ["#000000", "#FFFFFF", p.page, p.card] + p.sparks {
                    let seen = WCAGContrast.mix(behind, tone, plate.opacity)
                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(p.onFill, seen), textFloor(c), "\(c.name): scritta, \(where_), con dietro \(behind)")
                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(seen, p.page), 3, "\(c.name): forma, \(where_), con dietro \(behind)")
                }
            }
        }
    }

    private func plateTones(_ p: InterfacePalette, _ plate: ButtonPlate) -> [(String, String)] {
        [("colore pieno", p.fill), ("angolo chiaro", WCAGContrast.mix(p.fill, p.fillHighlight, plate.highlight)), ("premuto", p.fillPressed)]
    }

    /// L'interruttore acceso: il pomello bianco sul suo fondo, e il fondo sul riquadro della riga.
    func test_interruttore_pomelloEFondo() {
        for c in combinations {
            XCTAssertGreaterThanOrEqual(WCAGContrast.ratio("#FFFFFF", c.palette.switchOn), 3, "\(c.name): pomello")
            XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(c.palette.switchOn, c.palette.card), 3, "\(c.name): fondo")
        }
    }

    /// Premuto si vede che è premuto, in ogni combinazione, anche senza colore.
    func test_tastoPremuto_siDistingue() {
        for c in combinations {
            XCTAssertGreaterThan(WCAGContrast.ratio(c.palette.fillPressed, c.palette.fill), 1.12, c.name)
        }
    }

    /// Riduci trasparenza e Aumenta contrasto: niente vetro, lastra piena. Forme pulsanti e Aumenta contrasto: bordo più spesso.
    func test_lastra_ascoltaIlSistema() {
        let p = AtmospherePalettes.interface(.elettrico, .night, brightness: .balanced)
        let plain = ButtonPlate.resolve(buttons: .filled, palette: p, traits: SystemAppearanceTraits(isDark: true))
        XCTAssertTrue(plain.usesGlass)
        XCTAssertGreaterThan(plain.highlight, 0)
        let opaque = ButtonPlate.resolve(buttons: .filled, palette: p, traits: SystemAppearanceTraits(isDark: true, reduceTransparency: true))
        XCTAssertEqual(opaque, ButtonPlate(opacity: 1, highlight: 0, usesGlass: false, borderWidth: 0))
        let strong = ButtonPlate.resolve(buttons: .outlined, palette: p, traits: SystemAppearanceTraits(isDark: true, buttonShapes: true))
        let outline = ButtonPlate.resolve(buttons: .outlined, palette: p, traits: SystemAppearanceTraits(isDark: true))
        XCTAssertGreaterThan(strong.borderWidth, outline.borderWidth)
        XCTAssertEqual(outline.opacity, 0)
        // Aumenta contrasto da solo fa tutte e due le cose, in ogni forma: la lastra si riempie, il vetro sparisce e il bordo cresce.
        let contrast = SystemAppearanceTraits(isDark: true, increaseContrast: true)
        XCTAssertEqual(ButtonPlate.resolve(buttons: .filled, palette: p, traits: contrast), ButtonPlate(opacity: 1, highlight: 0, usesGlass: false, borderWidth: 2))
        XCTAssertEqual(ButtonPlate.resolve(buttons: .outlined, palette: p, traits: contrast), ButtonPlate(opacity: 0, highlight: 0, usesGlass: false, borderWidth: 3))
        // «Forme pulsanti» da sola dà il bordo al tasto pieno, che ne è senza, e gli lascia il suo vetro.
        XCTAssertEqual(plain.borderWidth, 0)
        let shapes = ButtonPlate.resolve(buttons: .filled, palette: p, traits: SystemAppearanceTraits(isDark: true, buttonShapes: true))
        XCTAssertEqual(shapes, ButtonPlate(opacity: plain.opacity, highlight: plain.highlight, usesGlass: true, borderWidth: 2))
    }

    // MARK: - Gli accenti dei ruoli con la vista normale e con le dicromie

    /// La più piccola distanza (CIEDE2000) fra due accenti di ruolo, con la vista normale e con le tre dicromie simulate. Prima di
    /// questa tavolozza i minimi erano 8,0 sullo scuro, 6,1 sul nero e 2,9 sulla crema (banco del giro, 20 dicembre 2026).
    func test_accentiDeiRuoli_siDistinguonoAncheConLeDicromie() {
        for a in Atmosphere.allCases {
            for f in PaletteFamily.allCases {
                let r = AtmospherePalettes.reading(a, f, brightness: .balanced)
                let roles = [r.accentHeading, r.accentLink, r.accentWarning, r.accentProcedural, r.accentNote]
                for vision in ColorVision.allCases {
                    let seen = roles.map { vision.lab($0) }
                    for i in seen.indices {
                        for j in seen.indices where j > i {
                            let d = ColorVision.difference(seen[i], seen[j])
                            XCTAssertGreaterThanOrEqual(d, vision == .normal ? 18 : 10, "\(a)/\(f) \(vision): \(roles[i]) e \(roles[j])")
                        }
                    }
                }
            }
        }
    }

    /// «Senza colore»: nessuna tinta, né negli accenti né nei tasti né nelle decorazioni, oltre quella del testo.
    func test_senzaColore_tuttoNeiToniDelTesto() {
        for a in Atmosphere.allCases {
            for f in PaletteFamily.allCases {
                let coloured = AtmospherePalettes.interface(a, f, brightness: .balanced), p = coloured.monochromed(reinforced: false)
                XCTAssertEqual(p.fill, p.text)
                XCTAssertEqual(p.accent, p.text)
                XCTAssertEqual(p.onFill, p.page)
                XCTAssertEqual(p.sparks.count, coloured.sparks.count)
                XCTAssertEqual(p.thread.count, coloured.thread.count)
                XCTAssertTrue(p.sparks.contains(p.text), "il tono che stacca di più è quello del testo")
                // Ogni tono sta fra la pagina e il testo: nessuna tinta sua.
                let steps = Set((0...8000).map { WCAGContrast.mix(p.page, p.text, Double($0) / 8000) })
                XCTAssertTrue((p.sparks + p.thread).allSatisfy(steps.contains), "\(a)/\(f)")
            }
            // Con Aumenta contrasto il separatore è marcato, e porterebbe il blu o l'oro anche dentro i libri: prende il tono del testo.
            for source in AppearanceSource.allCases {
                for preset in ReadingPreset.allCases {
                    for dark in [false, true] {
                        let t = SystemAppearanceTraits(isDark: dark, increaseContrast: true)
                        let p = resolveAppearance(atmosphere: a, source: source, preset: preset, accent: .monochrome,
                                                  axes: AppearanceAxes(decorations: .full, buttons: .filled, brightness: .balanced), traits: t).palette
                        let s = resolveReadingStyle(source: source, preset: preset, spacing: .standard, accent: .monochrome, readingGuide: false, atmosphere: a, traits: t)
                        XCTAssertEqual(p.separator, p.textSecondary, "\(a) \(preset)")
                        XCTAssertEqual(s.colors.border, s.colors.textSecondary, "\(a) \(preset)")
                    }
                }
            }
        }
    }

    // MARK: - Temi, assi e preferenze

    func test_famiglie_seguonoTemaESistema() {
        let dark = SystemAppearanceTraits(isDark: true), light = SystemAppearanceTraits(isDark: false)
        let darkPlus = SystemAppearanceTraits(isDark: true, increaseContrast: true)
        let lightPlus = SystemAppearanceTraits(isDark: false, increaseContrast: true)
        func family(_ s: AppearanceSource, _ p: ReadingPreset, _ t: SystemAppearanceTraits) -> PaletteFamily { .resolve(source: s, preset: p, traits: t) }
        XCTAssertEqual(family(.followSystem, .calma, dark), .night, "«Segui il sistema» non guarda il preset")
        XCTAssertEqual(family(.followSystem, .calma, light), .mist)
        XCTAssertEqual(family(.followSystem, .standard, darkPlus), .black, "la promozione di sempre")
        XCTAssertEqual(family(.followSystem, .standard, lightPlus), .mist)
        XCTAssertEqual(family(.appTheme, .standard, light), .night)
        XCTAssertEqual(family(.appTheme, .comfort, dark), .cream)
        XCTAssertEqual(family(.appTheme, .comfort, darkPlus), .cream, "la crema si mantiene")
        XCTAssertEqual(family(.appTheme, .ipovisione, light), .black)
        XCTAssertEqual(family(.appTheme, .calma, light), .calm)
        XCTAssertEqual(family(.appTheme, .calma, darkPlus), .black)
    }

    /// Lettura e interfaccia hanno sempre la stessa tavolozza.
    func test_letturaEInterfaccia_stessaTavolozza() {
        for atmosphere in Atmosphere.allCases {
            for source in AppearanceSource.allCases {
                for preset in ReadingPreset.allCases {
                    for dark in [false, true] {
                        for contrast in [false, true] {
                            let t = SystemAppearanceTraits(isDark: dark, increaseContrast: contrast)
                            let store = InMemoryKeyValueStore()
                            setStoredAppearanceSource(store, source)
                            setStoredReadingPreset(store, preset)
                            setStoredAtmosphere(store, atmosphere)
                            let a = resolvedAppearance(store, traits: t), s = resolvedReadingStyle(store, traits: t)
                            XCTAssertEqual(a.atmosphere, atmosphere)
                            XCTAssertEqual(a.palette.page, s.colors.background)
                            XCTAssertEqual(a.palette.card, s.colors.backgroundSecondary)
                            XCTAssertEqual(a.palette.text, s.colors.textPrimary)
                            XCTAssertEqual(a.isDark, s.isDark)
                            XCTAssertEqual(s.colors, AtmospherePalettes.reading(atmosphere, a.family, brightness: getStoredAppearanceAxes(store).brightness, reinforced: contrast))
                        }
                    }
                }
            }
        }
    }

    /// L'atmosfera: di serie l'Elettrico, resta quella scelta quando si cambia tema, e un valore sconosciuto torna alla prima.
    func test_preferenze_latmosfera_nonLaToccaIlTema() {
        let store = InMemoryKeyValueStore()
        XCTAssertEqual(getStoredAtmosphere(store), .elettrico)
        setStoredAtmosphere(store, .ambra)
        for preset in ReadingPreset.allCases {
            applyReadingPreset(store, preset)
            XCTAssertEqual(getStoredAtmosphere(store), .ambra, "\(preset)")
        }
        applyFollowSystem(store)
        XCTAssertEqual(getStoredAtmosphere(store), .ambra)
        resetAppearanceAxes(store)
        XCTAssertEqual(getStoredAtmosphere(store), .ambra)
        store.setItem(PreferenceKeys.atmosphere, "acido?")
        XCTAssertEqual(getStoredAtmosphere(store), .elettrico)
    }

    /// I temi restano riconoscibili da un'atmosfera all'altra: chiari chiari, scuri scuri, il nero nero, e pagine vicine fra loro.
    func test_temi_riconoscibiliInOgniAtmosfera() {
        for f in PaletteFamily.allCases {
            let pages = Atmosphere.allCases.map { AtmospherePalettes.interface($0, f, brightness: .balanced).page }
            for page in pages {
                XCTAssertEqual(WCAGContrast.relativeLuminance(page) < 0.2, f.isDark, "\(f)")
                XCTAssertLessThan(WCAGContrast.ratio(page, pages[0]), 1.12, "\(f): pagine della stessa luminosità")
            }
        }
        XCTAssertEqual(AtmospherePalettes.interface(.ambra, .black, brightness: .balanced).page, "#000000")
    }

    func test_preferenze_unAsseMaiToccatoSegueIlTema() {
        let store = InMemoryKeyValueStore()
        XCTAssertEqual(getStoredAppearanceAxes(store), AppearanceAxes(decorations: .full, buttons: .filled, brightness: .balanced))
        // Chi usava già Calma, senza le chiavi nuove, riceve il suo punto di partenza.
        setStoredAppearanceSource(store, .appTheme)
        setStoredReadingPreset(store, .calma)
        XCTAssertEqual(getStoredAppearanceAxes(store), AppearanceAxes(decorations: .none, buttons: .outlined, brightness: .soft))
        // Una scelta tiene; gli altri due assi continuano a seguire il tema.
        setStoredDecorationLevel(store, .discrete)
        XCTAssertEqual(getStoredAppearanceAxes(store), AppearanceAxes(decorations: .discrete, buttons: .outlined, brightness: .soft))
    }

    func test_preferenze_scegliereUnTemaRiportaGliAssiAlSuoInizio() {
        let store = InMemoryKeyValueStore()
        setStoredDecorationLevel(store, .none)
        setStoredButtonFill(store, .outlined)
        setStoredTextBrightness(store, .soft)
        applyReadingPreset(store, .ipovisione)
        XCTAssertEqual(getStoredAppearanceAxes(store), AppearanceAxes(decorations: .discrete, buttons: .filled, brightness: .maximum))
        setStoredButtonFill(store, .outlined)
        applyFollowSystem(store)
        XCTAssertEqual(getStoredAppearanceSource(store), .followSystem)
        XCTAssertEqual(getStoredAppearanceAxes(store), AppearanceAxes(decorations: .full, buttons: .filled, brightness: .balanced))
    }

    func test_preferenze_valoreSconosciuto_tornaAlTema() {
        let store = InMemoryKeyValueStore([PreferenceKeys.decorationLevel: "boh", PreferenceKeys.buttonFill: "", PreferenceKeys.textBrightness: "12"])
        XCTAssertEqual(getStoredAppearanceAxes(store), AppearanceAxes(decorations: .full, buttons: .filled, brightness: .balanced))
    }

    /// La luminosità arriva alla lettura dal punto unico che unisce preferenze e sistema.
    func test_luminosita_arrivaAllaLettura() {
        let store = InMemoryKeyValueStore()
        setStoredTextBrightness(store, .maximum)
        let t = SystemAppearanceTraits(isDark: true)
        XCTAssertEqual(resolvedReadingStyle(store, traits: t).colors.textPrimary, "#FFFFFF")
        XCTAssertEqual(resolvedAppearance(store, traits: t).palette.text, "#FFFFFF")
        // «Aumenta contrasto» vince sulla luminosità scelta.
        setStoredTextBrightness(store, .soft)
        let plus = SystemAppearanceTraits(isDark: true, increaseContrast: true)
        XCTAssertEqual(resolvedReadingStyle(store, traits: plus).colors.textPrimary, "#FFFFFF")
    }

    // MARK: - Il movimento

    func test_movimento_unaCondizioneContrariaBastaAFermarlo() {
        let go = DecorationMotionState(level: .full, reduceMotion: false, dimFlashingLights: false, lowPower: false, overheated: false,
                                       appActive: true, screenVisible: true)
        XCTAssertTrue(go.moves)
        let stops: [WritableKeyPath<DecorationMotionState, Bool>: Bool] = [
            \.reduceMotion: true, \.dimFlashingLights: true, \.lowPower: true, \.overheated: true, \.appActive: false, \.screenVisible: false,
        ]
        for (path, value) in stops {
            var s = go
            s[keyPath: path] = value
            XCTAssertFalse(s.moves)
        }
        for level in [DecorationLevel.discrete, .none] {
            var s = go
            s.level = level
            XCTAssertFalse(s.moves, "si anima solo il livello pieno")
        }
    }

    func test_mix_componeComeLoSchermo() {
        XCTAssertEqual(WCAGContrast.mix("#000000", "#FFFFFF", 0.5), "#808080")
        XCTAssertEqual(WCAGContrast.mix("#102030", "#FFFFFF", 0), "#102030")
        XCTAssertEqual(WCAGContrast.mix("#102030", "#A0B0C0", 1), "#A0B0C0")
    }

    // MARK: - La tabella dei numeri

    func test_tabellaDeiContrasti_aRichiesta() throws {
        guard let path = ProcessInfo.processInfo.environment["SCABO_TABELLA_CONTRASTI"] else {
            throw XCTSkip("la tabella si scrive solo con SCABO_TABELLA_CONTRASTI=<percorso>")
        }
        func n(_ x: Double) -> String { String(format: "%.1f", x).replacingOccurrences(of: ".", with: ",") }
        var lines = ["combinazione\ttesto min\tsecondario min\taccento min\truoli min\tbordo min\tpieno min\tfuoco min\tscritta sul tasto, peggiore\tforma del tasto, peggiore\tlastra"]
        for c in combinations {
            let p = c.palette, r = c.reading
            let surfaces = [p.page, p.card, p.raised]
            func lowest(_ hexes: [String], _ on: [String]) -> Double {
                hexes.flatMap { h in on.map { WCAGContrast.ratio(h, $0) } }.min() ?? 0
            }
            let plate = ButtonPlate.resolve(buttons: .filled, palette: p, traits: c.traits)
            var label = 99.0, shape = 99.0
            for behind in ["#000000", "#FFFFFF", p.page, p.card] + p.sparks {
                for (_, tone) in plateTones(p, plate) {
                    let seen = WCAGContrast.mix(behind, tone, plate.opacity)
                    label = min(label, WCAGContrast.ratio(p.onFill, seen))
                    shape = min(shape, WCAGContrast.ratio(seen, p.page))
                }
            }
            lines.append([c.name, n(lowest([p.text], surfaces)), n(lowest([p.textSecondary], surfaces)), n(lowest([p.accent], surfaces)),
                          n(lowest([r.accentHeading, r.accentLink, r.accentWarning, r.accentProcedural, r.accentNote], [r.background, r.backgroundSecondary])),
                          n(lowest([p.controlBorder], surfaces)), n(lowest([p.fill], surfaces)), n(lowest([p.focus], surfaces)),
                          n(label), n(shape), n(plate.opacity * 100) + " %"].joined(separator: "\t"))
        }
        try lines.joined(separator: "\n").write(toFile: path, atomically: true, encoding: .utf8)
    }
}

// MARK: - Le dicromie e quanto distano due colori

/// La vista normale e le tre dicromie (matrici di Machado, Oliveira e Fernandes, 2009, gravità 1, sui valori lineari), e la distanza
/// CIEDE2000 fra due colori visti.
private enum ColorVision: CaseIterable {
    case normal, protan, deutan, tritan

    typealias Lab = (l: Double, a: Double, b: Double)

    private var matrix: [[Double]] {
        switch self {
        case .normal: return [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
        case .protan: return [[0.152286, 1.052583, -0.204868], [0.114503, 0.786281, 0.099216], [-0.003882, -0.048116, 1.051998]]
        case .deutan: return [[0.367322, 0.860646, -0.227968], [0.280085, 0.672501, 0.047413], [-0.011820, 0.042940, 0.968881]]
        case .tritan: return [[1.255528, -0.076749, -0.178779], [-0.078411, 0.930809, 0.147602], [0.004733, 0.691367, 0.303900]]
        }
    }

    func lab(_ hex: String) -> Lab {
        let c = WCAGContrast.linearChannels(hex)
        let v = matrix.map { min(1, max(0, $0[0] * c.r + $0[1] * c.g + $0[2] * c.b)) }
        let x = (0.4124 * v[0] + 0.3576 * v[1] + 0.1805 * v[2]) / 0.95047
        let y = 0.2126 * v[0] + 0.7152 * v[1] + 0.0722 * v[2]
        let z = (0.0193 * v[0] + 0.1192 * v[1] + 0.9505 * v[2]) / 1.08883
        func f(_ t: Double) -> Double { t > 0.008856 ? cbrt(t) : 7.787 * t + 16.0 / 116 }
        return (116 * f(y) - 16, 500 * (f(x) - f(y)), 200 * (f(y) - f(z)))
    }

    static func difference(_ p: Lab, _ q: Lab) -> Double {
        func rad(_ d: Double) -> Double { d * .pi / 180 }
        let cm = (hypot(p.a, p.b) + hypot(q.a, q.b)) / 2
        let g = 0.5 * (1 - sqrt(pow(cm, 7) / (pow(cm, 7) + pow(25, 7))))
        let a1 = p.a * (1 + g), a2 = q.a * (1 + g)
        let c1 = hypot(a1, p.b), c2 = hypot(a2, q.b)
        func hue(_ b: Double, _ a: Double) -> Double { let h = atan2(b, a) * 180 / .pi; return h < 0 ? h + 360 : h }
        let h1 = hue(p.b, a1), h2 = hue(q.b, a2)
        var dh = c1 * c2 == 0 ? 0 : h2 - h1
        if dh > 180 { dh -= 360 } else if dh < -180 { dh += 360 }
        let dl = q.l - p.l, dc = c2 - c1, dH = 2 * sqrt(c1 * c2) * sin(rad(dh / 2))
        let lm = (p.l + q.l) / 2, cmp = (c1 + c2) / 2
        var hm = h1 + h2
        if c1 * c2 != 0 { hm = abs(h1 - h2) <= 180 ? hm / 2 : (hm < 360 ? (hm + 360) / 2 : (hm - 360) / 2) }
        let t = 1 - 0.17 * cos(rad(hm - 30)) + 0.24 * cos(rad(2 * hm)) + 0.32 * cos(rad(3 * hm + 6)) - 0.2 * cos(rad(4 * hm - 63))
        let sl = 1 + 0.015 * pow(lm - 50, 2) / sqrt(20 + pow(lm - 50, 2)), sc = 1 + 0.045 * cmp, sh = 1 + 0.015 * cmp * t
        let rt = -2 * sqrt(pow(cmp, 7) / (pow(cmp, 7) + pow(25, 7))) * sin(rad(60 * exp(-pow((hm - 275) / 25, 2))))
        return sqrt(pow(dl / sl, 2) + pow(dc / sc, 2) + pow(dH / sh, 2) + rt * dc / sc * dH / sh)
    }
}
