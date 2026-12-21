//
//  ReadingStyleTests.swift
//  ScaboCoreTests
//
//  Il sistema di accessibilità visiva della lettura: conformità WCAG dei colori
//  (SC 1.4.3 / 1.4.6 / 1.4.11), la precedenza del resolver (design § 2.2), e il
//  round-trip delle nuove preferenze. Tutto puro, senza UI.
//

import XCTest
@testable import ScaboCore

final class ReadingStyleTests: XCTestCase {

    // La conformità WCAG dei colori e la distanza fra gli accenti stanno in `AtmosphereTests`
    // (decisione 48): le palette della lettura sono quelle dell'atmosfera.

    func test_wcagContrast_knownValues() {
        // Nero/bianco ≈ 21:1; identici = 1:1.
        XCTAssertEqual(WCAGContrast.ratio("#000000", "#FFFFFF"), 21, accuracy: 0.1)
        XCTAssertEqual(WCAGContrast.ratio("#123456", "#123456"), 1, accuracy: 0.001)
    }

    // MARK: - Precedenza del resolver (design § 2.2)

    private let dark = SystemAppearanceTraits(isDark: true)
    private let light = SystemAppearanceTraits(isDark: false)

    func test_followSystem_darkPicksDarkPalette() {
        let s = resolveReadingStyle(source: .followSystem, preset: .standard, spacing: .standard,
                                    accent: .standard, readingGuide: false, traits: dark)
        XCTAssertEqual(s.colors, AtmospherePalettes.reading(.elettrico, .night, brightness: .balanced))
        XCTAssertTrue(s.isDark)
    }

    /// Il chiaro di sistema ha la sua famiglia; la crema resta di Comfort, che la promette nella sua descrizione.
    func test_followSystem_lightPicksMist() {
        let s = resolveReadingStyle(source: .followSystem, preset: .standard, spacing: .standard,
                                    accent: .standard, readingGuide: false, traits: light)
        XCTAssertEqual(s.colors, AtmospherePalettes.reading(.elettrico, .mist, brightness: .balanced))
        XCTAssertFalse(s.isDark)
    }

    /// Aumenta contrasto onorato in posizione A: scuro → rinforzato (nero).
    func test_followSystem_darkPlusIncreaseContrast_reinforces() {
        let t = SystemAppearanceTraits(isDark: true, increaseContrast: true)
        let s = resolveReadingStyle(source: .followSystem, preset: .standard, spacing: .standard,
                                    accent: .standard, readingGuide: false, traits: t)
        XCTAssertEqual(s.colors.background, "#000000")
    }

    /// Comfort → crema, chiaro.
    func test_appTheme_comfort_isCrema() {
        let s = resolveReadingStyle(source: .appTheme, preset: .comfort, spacing: .comfortable,
                                    accent: .standard, readingGuide: false, traits: dark)
        XCTAssertEqual(s.colors.background, "#F5F2EB")
        XCTAssertFalse(s.isDark)
        XCTAssertEqual(s.maxContentWidth, 640)  // riga cappata (design § 4.3)
        XCTAssertEqual(s.differentiation, .sober)
    }

    /// PUNTO FERMO (design § 2.3): Comfort + Aumenta contrasto = sfondo crema
    /// MANTENUTO, testo al massimo contrasto sulla crema.
    func test_appTheme_comfortPlusIncreaseContrast_keepsCremaMaxesText() {
        let t = SystemAppearanceTraits(isDark: false, increaseContrast: true)
        let s = resolveReadingStyle(source: .appTheme, preset: .comfort, spacing: .comfortable,
                                    accent: .standard, readingGuide: false, traits: t)
        XCTAssertEqual(s.colors.background, "#F5F2EB", "lo sfondo crema si mantiene")
        XCTAssertEqual(s.colors.textPrimary, "#000000", "il testo va al massimo contrasto")
    }

    func test_appTheme_ipovisione_isMaxContrast() {
        let s = resolveReadingStyle(source: .appTheme, preset: .ipovisione, spacing: .comfortable,
                                    accent: .standard, readingGuide: false, traits: light)
        XCTAssertEqual(s.colors.background, "#000000")
        XCTAssertEqual(s.differentiation, .strong)
    }

    func test_appTheme_calma_isCalmaPaletteMuted() {
        let s = resolveReadingStyle(source: .appTheme, preset: .calma, spacing: .standard,
                                    accent: .standard, readingGuide: false, traits: dark)
        XCTAssertEqual(s.colors, AtmospherePalettes.reading(.elettrico, .calm, brightness: .balanced))
        XCTAssertTrue(s.mutedAccents)
        XCTAssertEqual(s.differentiation, .sober)
    }

    /// Scala di grigi di sistema → accenti collassati sul testo (nessuna dipendenza
    /// dal colore).
    func test_grayscale_collapsesAccentsToText() {
        let t = SystemAppearanceTraits(isDark: true, grayscale: true)
        let s = resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .standard,
                                    accent: .standard, readingGuide: false, traits: t)
        XCTAssertEqual(s.colors.accentHeading, s.colors.textPrimary)
        XCTAssertEqual(s.colors.accentWarning, s.colors.textPrimary)
    }

    func test_monochromeAccent_collapsesToText() {
        let s = resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .standard,
                                    accent: .monochrome, readingGuide: false, traits: dark)
        XCTAssertEqual(s.colors.accentLink, s.colors.textPrimary)
    }

    /// Differentiate Without Color rafforza un preset sobrio.
    func test_differentiateWithoutColor_bumpsSoberToFull() {
        let t = SystemAppearanceTraits(isDark: false, differentiateWithoutColor: true)
        let s = resolveReadingStyle(source: .appTheme, preset: .comfort, spacing: .comfortable,
                                    accent: .standard, readingGuide: false, traits: t)
        XCTAssertEqual(s.differentiation, .full)
    }

    func test_spacingProfile_appliesValues() {
        let s = resolveReadingStyle(source: .appTheme, preset: .comfort, spacing: .comfortable,
                                    accent: .standard, readingGuide: false, traits: dark)
        XCTAssertEqual(s.lineHeightMultiple, 1.5, accuracy: 0.001)  // BDA
        XCTAssertGreaterThan(s.wordSpacingEm, s.letterSpacingEm * 3)  // BDA: parole ≥3,5× lettere
    }

    func test_showRoleBoxes_alwaysTrue() {
        // Il box è un segnale di correttezza «mai-solo-colore», mai spento.
        for preset in ReadingPreset.allCases {
            let s = resolveReadingStyle(source: .appTheme, preset: preset, spacing: .standard,
                                        accent: .standard, readingGuide: false, traits: dark)
            XCTAssertTrue(s.showRoleBoxes)
        }
    }

    // MARK: - Preferenze (round-trip + default + applyReadingPreset)

    func test_prefs_defaults() {
        let store = InMemoryKeyValueStore()
        XCTAssertEqual(getStoredAppearanceSource(store), .followSystem)
        XCTAssertEqual(getStoredReadingPreset(store), .standard)
        XCTAssertEqual(getStoredSpacingProfile(store), .standard)
        XCTAssertEqual(getStoredAccentMode(store), .standard)
        XCTAssertFalse(getStoredReadingGuide(store))
        XCTAssertFalse(getStoredFirstOpenCompleted(store))
    }

    func test_prefs_roundTrip() {
        let store = InMemoryKeyValueStore()
        setStoredAppearanceSource(store, .appTheme)
        setStoredReadingPreset(store, .ipovisione)
        setStoredSpacingProfile(store, .generous)
        setStoredAccentMode(store, .monochrome)
        setStoredReadingGuide(store, true)
        setStoredFirstOpenCompleted(store, true)
        XCTAssertEqual(getStoredAppearanceSource(store), .appTheme)
        XCTAssertEqual(getStoredReadingPreset(store), .ipovisione)
        XCTAssertEqual(getStoredSpacingProfile(store), .generous)
        XCTAssertEqual(getStoredAccentMode(store), .monochrome)
        XCTAssertTrue(getStoredReadingGuide(store))
        XCTAssertTrue(getStoredFirstOpenCompleted(store))
    }

    func test_prefs_invalidValueCollapsesToDefault() {
        let store = InMemoryKeyValueStore([PreferenceKeys.readingPreset: "bogus"])
        XCTAssertEqual(getStoredReadingPreset(store), .standard)
    }

    /// Applicare un preset scrive appTheme + preset + spaziatura di partenza; Calma
    /// accende la guida di lettura.
    func test_applyReadingPreset_writesBundle() {
        let store = InMemoryKeyValueStore()
        applyReadingPreset(store, .comfort)
        XCTAssertEqual(getStoredAppearanceSource(store), .appTheme)
        XCTAssertEqual(getStoredReadingPreset(store), .comfort)
        XCTAssertEqual(getStoredSpacingProfile(store), .comfortable)
        XCTAssertFalse(getStoredReadingGuide(store))

        applyReadingPreset(store, .calma)
        XCTAssertEqual(getStoredReadingPreset(store), .calma)
        XCTAssertTrue(getStoredReadingGuide(store), "Calma suggerisce la guida di lettura")
    }

    func test_resolvedReadingStyle_fromStore() {
        let store = InMemoryKeyValueStore()
        applyReadingPreset(store, .ipovisione)
        let s = resolvedReadingStyle(store, traits: SystemAppearanceTraits(isDark: false))
        XCTAssertEqual(s.colors.background, "#000000")
        XCTAssertEqual(s.differentiation, .strong)
    }
}

/// Le prove di questo file non parlano dell'atmosfera: usano quella di serie. Nell'app l'atmosfera va sempre detta (`resolveReadingStyle` non
/// ha un valore di serie, apposta).
private func resolveReadingStyle(source: AppearanceSource, preset: ReadingPreset, spacing: SpacingProfile, accent: AccentMode, readingGuide: Bool,
                                 traits: SystemAppearanceTraits) -> ResolvedReadingStyle {
    ScaboCore.resolveReadingStyle(source: source, preset: preset, spacing: spacing, accent: accent, readingGuide: readingGuide,
                                  atmosphere: DEFAULT_ATMOSPHERE, traits: traits)
}
