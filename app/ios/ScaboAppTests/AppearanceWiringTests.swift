//
//  AppearanceWiringTests.swift
//  ScaboAppTests
//
//  Il ponte UI del sistema di accessibilità visiva: opzioni di aspetto (prima apertura
//  + Impostazioni), parsing hex→UIColor, flag di prima apertura.
//

import XCTest
import UIKit
@testable import ScaboApp
import ScaboChain
import ScaboCore

final class AppearanceWiringTests: XCTestCase {

    func test_appearanceOptions_coverFollowSystemPlusFourPresets() {
        let opts = AppearanceOptions.all
        XCTAssertEqual(opts.count, 5)
        XCTAssertNil(opts.first?.preset, "la prima opzione è «Segui il sistema»")
        let presets = opts.compactMap { $0.preset }
        XCTAssertEqual(Set(presets), Set([.standard, .comfort, .ipovisione, .calma]))
        for o in opts {
            XCTAssertFalse(o.title.isEmpty)
            XCTAssertFalse(o.subtitle.isEmpty, "ogni opzione ha una descrizione parlata")
        }
    }

    /// «Segui il sistema» nomina l'apparecchio in uso: prima diceva «del tuo iPhone» anche sull'iPad.
    func test_followSystemOption_namesTheDeviceInUse() {
        let expected = UIDevice.current.userInterfaceIdiom == .pad ? "iPad" : "iPhone"
        let other = expected == "iPad" ? "iPhone" : "iPad"
        XCTAssertEqual(SystemGeneration.deviceName, expected)
        let followSystem = AppearanceOptions.all.first { $0.preset == nil }!
        XCTAssertTrue(followSystem.subtitle.contains("come il tuo \(expected)"), followSystem.subtitle)
        XCTAssertFalse(followSystem.subtitle.contains(other), followSystem.subtitle)
    }

    func test_apply_followSystemOption() {
        let store = InMemoryKeyValueStore()
        let followSystem = AppearanceOptions.all.first { $0.preset == nil }!
        AppearanceOptions.apply(followSystem, to: store)
        XCTAssertEqual(getStoredAppearanceSource(store), .followSystem)
        XCTAssertTrue(AppearanceOptions.isSelected(followSystem, prefs: store))
    }

    func test_apply_presetOption_setsAppThemeAndPreset() {
        let store = InMemoryKeyValueStore()
        let comfort = AppearanceOptions.all.first { $0.preset == .comfort }!
        AppearanceOptions.apply(comfort, to: store)
        XCTAssertEqual(getStoredAppearanceSource(store), .appTheme)
        XCTAssertEqual(getStoredReadingPreset(store), .comfort)
        XCTAssertEqual(getStoredSpacingProfile(store), .comfortable, "il preset porta la spaziatura di partenza")
        XCTAssertTrue(AppearanceOptions.isSelected(comfort, prefs: store))
        // Non è selezionato «Segui il sistema».
        XCTAssertFalse(AppearanceOptions.isSelected(AppearanceOptions.all[0], prefs: store))
    }

    /// «Testo grande» (decisione 50): scelto dalla lista dei temi, il libro che si apre parte alla prima taglia di accessibilità, e il tasto A
    /// lo cambia in su e in giù. Chi aveva il tema da prima apre alla dimensione che aveva.
    @MainActor func test_largeTextTheme_theBookStartsLarger_andTheKeysStillWork() throws {
        let large = try XCTUnwrap(AppearanceOptions.all.first { $0.preset == .ipovisione })
        let store = InMemoryKeyValueStore()
        AppearanceOptions.apply(large, to: store, systemTextSize: .large)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 4)
        XCTAssertEqual(ContinuousReadingView.textSizeStep(of: .accessibilityMedium).step, LARGE_TEXT_START_STEP)
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        view.setTextSizeCategoryForTesting(.large)
        view.setInitialTextSizeOffset(getStoredReadingTextSizeOffset(store))
        XCTAssertEqual(view.changeTextSize(by: 1), 5)
        XCTAssertEqual(view.changeTextSize(by: -1), 4)

        AppearanceOptions.apply(large, to: store, systemTextSize: .accessibilityExtraExtraExtraLarge)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 4, "già in cima: la dimensione non scende")

        let old = InMemoryKeyValueStore()
        applyReadingPreset(old, .ipovisione)
        XCTAssertEqual(getStoredReadingTextSizeOffset(old), 0, "chi aveva già il tema non cambia")
    }

    func test_uiColorFromHex() {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        let c = UIColor(hex: "#0A0A0A")
        XCTAssertNotNil(c)
        XCTAssertTrue(c!.getRed(&r, green: &g, blue: &b, alpha: &a))
        XCTAssertEqual(Double(r), 10.0 / 255.0, accuracy: 0.001)
        XCTAssertEqual(Double(a), 1.0, accuracy: 0.001)
        XCTAssertNil(UIColor(hex: "nope"))
        XCTAssertNil(UIColor(hex: "#12345"), "lunghezza errata → nil")
    }

    func test_firstOpenFlag_defaultFalse_setTrue() {
        let store = InMemoryKeyValueStore()
        XCTAssertFalse(getStoredFirstOpenCompleted(store))
        setStoredFirstOpenCompleted(store, true)
        XCTAssertTrue(getStoredFirstOpenCompleted(store))
    }
}

/// I tre pulsanti rifatti con `UIButton.Configuration` (manutenzione del 20 dicembre 2026, al posto dei `contentEdgeInsets` superati da
/// iOS 15): i box dei tag, le parole della finestra di sottolineatura, i pulsanti di testo della barra dello split. La prova li mette in
/// una finestra, in chiaro e in scuro, col testo di serie e grande, e controlla ciò che VoiceOver ne dice (etichetta, tratti). Con
/// `SCABO_FOTO_PULSANTI=<cartella>` scrive anche le fotografie e le proprietà, per confrontare prima e dopo. Parole di prova soltanto.
@MainActor
final class ButtonConfigurationAppearanceTests: XCTestCase {

    private struct Shot {
        let name: String
        let view: UIView
        let buttons: [UIButton]
    }

    private func subjects() -> [Shot] {
        let off = TagChipButton(tag: Tag(id: "t1", name: "Etichetta di prova"))
        let on = TagChipButton(tag: Tag(id: "t2", name: "Altra etichetta"))
        on.applySelected(true)
        for chip in [off, on] { chip.translatesAutoresizingMaskIntoConstraints = true }
        let words = WordChipsView(frame: CGRect(x: 0, y: 0, width: 360, height: 10))
        words.configure(words: ["Una", "frase", "di", "prova", "qui"], blocked: [1], startWord: 2, endWord: 3)
        // La larghezza dell'iPad da 11 pollici in verticale, a schermo intero. In Split View la barra può essere più stretta, e i
        // pulsanti schiacciati troncano con «S…» invece di «…» (rilievo della seconda revisione della manutenzione, limite noto).
        let bar = SplitBar(frame: CGRect(x: 0, y: 0, width: 834, height: 64))
        bar.configure(regime: .partial, subRegime: .followPage)
        let barButtons = (bar.accessibilityElements ?? []).compactMap { $0 as? UIButton }.filter { Self.title(of: $0) != nil }
        return [
            Shot(name: "tag_spento", view: off, buttons: [off]),
            Shot(name: "tag_acceso", view: on, buttons: [on]),
            Shot(name: "parole", view: words, buttons: words.subviews.compactMap { $0 as? UIButton }),
            Shot(name: "barra", view: bar, buttons: barButtons),
        ]
    }

    func testTheThreeButtons_inLightDarkAndLargeText_keepWhatVoiceOverSays() throws {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            throw XCTSkip("nessuna scena dell'app")
        }
        let dir = ProcessInfo.processInfo.environment["SCABO_FOTO_PULSANTI"].map { URL(fileURLWithPath: $0) }
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 900, height: 1000)
        window.rootViewController = UIViewController()
        window.isHidden = false
        defer { window.isHidden = true }
        var lines: [String] = []
        for style in [UIUserInterfaceStyle.light, .dark] {
            for size in [UIContentSizeCategory.large, .accessibilityExtraExtraLarge] {
                window.overrideUserInterfaceStyle = style
                window.traitOverrides.preferredContentSizeCategory = size
                settle(window)
                let variant = "\(style == .dark ? "scuro" : "chiaro")_\(size == .large ? "serie" : "grande")"
                for shot in subjects() {
                    window.rootViewController?.view.addSubview(shot.view)
                    // I tratti della finestra arrivano al soggetto al giro dopo: prima di misurarlo e fotografarlo si lascia girare.
                    settle(window)
                    if shot.view is TagChipButton {
                        let fit = shot.view.systemLayoutSizeFitting(UIView.layoutFittingCompressedSize)
                        shot.view.frame = CGRect(origin: CGPoint(x: 20, y: 20), size: fit)
                    } else {
                        shot.view.frame.origin = CGPoint(x: 20, y: 20)
                    }
                    shot.view.layoutIfNeeded()
                    if shot.view is WordChipsView {
                        shot.view.frame.size.height = shot.view.intrinsicContentSize.height
                        shot.view.layoutIfNeeded()
                    }
                    settle(window)
                    XCTAssertFalse(shot.buttons.isEmpty, "\(variant) \(shot.name): nessun pulsante")
                    for b in shot.buttons {
                        let label = b.accessibilityLabel ?? Self.title(of: b) ?? ""
                        XCTAssertFalse(label.isEmpty, "\(variant) \(shot.name): un pulsante senza etichetta")
                        // I tratti si registrano e si confrontano prima e dopo: senza il motore dell'accessibilità (nelle prove d'unità)
                        // un pulsante di sistema legge 0, e il tratto «pulsante» lo aggiunge VoiceOver.
                        let f = b.convert(b.bounds, to: shot.view)
                        lines.append([variant, shot.name, label, "\(b.accessibilityTraits.rawValue)", "\(b.isEnabled)",
                                      String(format: "%.1f,%.1f,%.1f,%.1f", f.minX, f.minY, f.width, f.height)].joined(separator: "\t"))
                    }
                    if let dir {
                        let format = UIGraphicsImageRendererFormat()
                        format.scale = 2
                        format.opaque = false
                        let png = UIGraphicsImageRenderer(bounds: shot.view.bounds, format: format).pngData { _ in
                            _ = shot.view.drawHierarchy(in: shot.view.bounds, afterScreenUpdates: true)
                        }
                        try png.write(to: dir.appendingPathComponent("\(variant)_\(shot.name).png"))
                    }
                    shot.view.removeFromSuperview()
                }
            }
        }
        if let dir {
            try lines.joined(separator: "\n").write(to: dir.appendingPathComponent("accessibilita.tsv"), atomically: true, encoding: .utf8)
        }
        let tags = lines.filter { $0.contains("\ttag_acceso\t") }
        XCTAssertEqual(tags.count, 4)
        XCTAssertTrue(tags.allSatisfy { line in
            UInt64(line.split(separator: "\t")[3]).map { UIAccessibilityTraits(rawValue: $0).contains(.selected) } == true
        }, "il tag acceso dice «selezionato»: \(tags)")

        // Ciò che VoiceOver leggerà, per quanto una prova d'unità lo vede (revisione della manutenzione, rilievo A2): l'etichetta di
        // ogni pulsante, l'abilitazione e il tratto «selezionato», uguali nelle quattro varianti e come li dava il codice di prima.
        struct Row { let label: String; let traits: UIAccessibilityTraits; let enabled: Bool }
        func rows(_ shot: String) -> [String: [Row]] {
            var byVariant: [String: [Row]] = [:]
            for line in lines {
                let fields: [String] = line.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
                guard fields.count >= 5, fields[1] == shot else { continue }
                let traits = UIAccessibilityTraits(rawValue: UInt64(fields[3]) ?? 0)
                byVariant[fields[0], default: []].append(Row(label: fields[2], traits: traits, enabled: fields[4] == "true"))
            }
            return byVariant
        }
        for (variant, r) in rows("tag_spento") {
            XCTAssertEqual(r.map(\.label), ["Etichetta di prova"], variant)
            XCTAssertEqual(r.map(\.traits), [UIAccessibilityTraits.button], "\(variant): il tag spento è un pulsante, non selezionato")
        }
        for (variant, r) in rows("tag_acceso") {
            XCTAssertEqual(r.map(\.label), ["Altra etichetta"], variant)
            let acceso: UIAccessibilityTraits = [.button, .selected]
            XCTAssertEqual(r.map(\.traits), [acceso], variant)
        }
        for (variant, r) in rows("parole") {
            XCTAssertEqual(r.map(\.label), ["Una", "frase, già sottolineata", "di", "prova", "qui"], variant)
            XCTAssertEqual(r.map(\.enabled), [true, false, true, true, true], "\(variant): solo la parola già sottolineata è spenta")
        }
        for (variant, r) in rows("barra") {
            XCTAssertEqual(Set(r.map(\.label)), ["Autonome", "Collegate", "Parallele", "Segui pagina", "Segui livello"], variant)
            XCTAssertEqual(Set(r.filter { $0.traits.contains(.selected) }.map(\.label)), ["Collegate", "Segui pagina"],
                           "\(variant): selezionati il regime e il sotto-regime della barra")
        }
        XCTAssertEqual(Set(lines.map { $0.split(separator: "\t")[0] }).count, 4, "le quattro varianti")

        // Il box d'un tag dal nome lungo, in poco spazio, resta su una riga, troncato in coda, come prima (`numberOfLines = 1`).
        window.overrideUserInterfaceStyle = .light
        window.traitOverrides.preferredContentSizeCategory = .large
        let short = TagChipButton(tag: Tag(id: "t4", name: "Breve"))
        let long = TagChipButton(tag: Tag(id: "t5", name: "Un'etichetta di prova molto lunga che non entra nel box"))
        for chip in [short, long] { window.rootViewController?.view.addSubview(chip) }
        defer { short.removeFromSuperview(); long.removeFromSuperview() }
        settle(window)
        let narrow = CGSize(width: 140, height: UIView.layoutFittingCompressedSize.height)
        let h = { (chip: TagChipButton) in
            chip.systemLayoutSizeFitting(narrow, withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
        }
        XCTAssertEqual(h(long), h(short), accuracy: 0.5, "il nome lungo va a capo invece di restare su una riga")
    }

    /// Il carattere segue la dimensione del testo cambiata a finestra aperta (rilievo A3 della seconda revisione della manutenzione: il
    /// gestore scritto a mano in `setScaboTextConfiguration` non era provato, perché la prova di sopra ricrea i pulsanti a ogni
    /// variante). Pulsanti già in finestra; la dimensione cambia; le loro misure diventano quelle di pulsanti nuovi.
    func testTheThreeButtons_followTheTextSizeChangedWhileShown() throws {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            throw XCTSkip("nessuna scena dell'app")
        }
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 900, height: 1000)
        window.rootViewController = UIViewController()
        window.isHidden = false
        defer { window.isHidden = true }
        window.traitOverrides.preferredContentSizeCategory = .large
        settle(window)
        func misure(_ shots: [Shot]) -> [CGSize] { shots.flatMap(\.buttons).map(\.intrinsicContentSize) }
        let giaInFinestra = subjects()
        for shot in giaInFinestra { window.rootViewController?.view.addSubview(shot.view) }
        settle(window)
        let prima = misure(giaInFinestra)
        window.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraLarge
        settle(window)
        let dopo = misure(giaInFinestra)
        let nuovi = subjects()
        for shot in nuovi { window.rootViewController?.view.addSubview(shot.view) }
        settle(window)
        XCTAssertEqual(dopo, misure(nuovi), "i pulsanti già in finestra prendono le misure di quelli creati col testo nuovo")
        // Ogni pulsante cresce, in altezza e in larghezza, non solo qualcuno (rilievo della terza revisione: UIKit fa crescere da sé
        // una parte dei pulsanti; i due tag e la parola spenta crescono solo col gestore).
        XCTAssertEqual(prima.count, dopo.count)
        for (k, (p, d)) in zip(prima, dopo).enumerated() {
            XCTAssertGreaterThan(d.height, p.height, "il pulsante \(k) cresce in altezza col testo più grande")
            XCTAssertGreaterThan(d.width, p.width, "il pulsante \(k) cresce in larghezza col testo più grande")
        }
        for shot in giaInFinestra + nuovi { shot.view.removeFromSuperview() }
    }

    /// Il titolo del pulsante: dalla configurazione, o com'era prima.
    private static func title(of button: UIButton) -> String? {
        button.configuration?.title ?? button.title(for: .normal)
    }

    /// Un giro dell'impaginazione e del ciclo dell'app: i tratti cambiati arrivano alle viste, e i caratteri si aggiornano.
    private func settle(_ window: UIWindow) {
        window.layoutIfNeeded()
        RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        window.layoutIfNeeded()
    }
}
