//
//  AtmosphereAppTests.swift
//  ScaboAppTests
//
//  L'aspetto nuovo dentro l'app (decisione 48): i colori seguono le scelte, i pulsanti hanno una forma, la Home è decorata senza che
//  VoiceOver se ne accorga, la lettura non ha decorazioni né movimento, le voci nuove delle Impostazioni dicono ciò che fanno. I
//  contrasti in ogni combinazione li misura ScaboCore (`AtmosphereTests`), il disegno ScaboAtmosphere (`DecorationTests`).
//

import ScaboAtmosphere
import ScaboChain
import ScaboCore
import UIKit
import XCTest
@testable import ScaboApp

@MainActor
final class AtmosphereAppTests: XCTestCase {

    private var windows: [UIWindow] = []

    override func tearDown() async throws {
        windows.forEach { $0.isHidden = true; $0.rootViewController = nil }
        windows = []
        try await super.tearDown()
    }

    private func window(_ size: CGSize = CGSize(width: 834, height: 1194), prefs: KeyValueStore, root: UIViewController? = nil) -> UIWindow {
        let w = UIWindow(frame: CGRect(origin: .zero, size: size))
        ReadingAppearance.applyToWindow(w, prefs: prefs)
        w.rootViewController = root ?? UIViewController()
        w.isHidden = false
        w.layoutIfNeeded()
        windows.append(w)
        return w
    }

    private func store(_ preset: ReadingPreset? = nil, _ decorations: DecorationLevel? = nil, _ buttons: ButtonFill? = nil) -> KeyValueStore {
        let s = InMemoryKeyValueStore()
        if let preset { applyReadingPreset(s, preset) }
        if let decorations { setStoredDecorationLevel(s, decorations) }
        if let buttons { setStoredButtonFill(s, buttons) }
        return s
    }

    private func descendants(of view: UIView) -> [UIView] { view.subviews.flatMap { [$0] + descendants(of: $0) } }

    private func layers(of layer: CALayer) -> [CALayer] { (layer.sublayers ?? []).flatMap { [$0] + layers(of: $0) } }

    private func wait(_ seconds: TimeInterval = 8, until done: () -> Bool) {
        let deadline = Date().addingTimeInterval(seconds)
        while !done(), Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.02)) }
    }

    // MARK: - I colori

    /// I colori dell'app si ricalcolano quando cambia una scelta, senza ricaricare niente.
    func test_colors_followTheChoice() {
        let s = store(.standard)
        let w = window(prefs: s)
        func page() -> UIColor { UIColor.scaboPage.resolvedColor(with: w.rootViewController!.view.traitCollection) }
        XCTAssertEqual(page(), UIColor.fromHex(resolvedAppearance(s, traits: SystemAppearanceTraits(isDark: true)).palette.page))
        XCTAssertEqual(w.rootViewController!.view.traitCollection.userInterfaceStyle, .dark)
        let before = page()
        applyReadingPreset(s, .comfort)
        ReadingAppearance.applyToWindow(w, prefs: s)
        w.layoutIfNeeded()
        XCTAssertNotEqual(page(), before)
        XCTAssertEqual(w.rootViewController!.view.traitCollection.userInterfaceStyle, .light)
    }

    // MARK: - I pulsanti

    /// In ogni tema un pulsante ha una forma: pieno, un fondo colorato; col contorno, un bordo di almeno due punti.
    func test_buttons_haveAShape_inEveryTheme() throws {
        for preset in [ReadingPreset.standard, .comfort, .ipovisione, .calma] {
            for fill in ButtonFill.allCases {
                let s = store(preset, nil, fill)
                let w = window(prefs: s)
                let button = UIButton(configuration: .plain())
                button.configuration?.title = "Prova"
                button.applyScaboLook(ScaboButtonLook(overDecorations: true))
                button.frame = CGRect(x: 20, y: 60, width: 120, height: 44)
                w.rootViewController!.view.addSubview(button)
                /// UIKit riunisce gli aggiornamenti e li fa alla disposizione seguente.
                func settle() { button.setNeedsUpdateConfiguration(); button.layoutIfNeeded(); wait(0.05) { false } }
                settle()
                let c = try XCTUnwrap(button.configuration), a = w.rootViewController!.view.traitCollection.scaboAppearance
                let label = "\(preset) \(fill)"
                switch fill {
                case .filled:
                    XCTAssertTrue(c.background.customView is ScaboPlateView, label)
                    XCTAssertEqual(c.baseForegroundColor, UIColor.fromHex(a.palette.onFill), label)
                case .outlined:
                    XCTAssertNil(c.background.customView, label)
                    XCTAssertGreaterThanOrEqual(c.background.strokeWidth, 2, label)
                    XCTAssertEqual(c.baseForegroundColor, UIColor.fromHex(a.palette.text), label)
                }
                // Spento si vede ancora dov'è.
                button.isEnabled = false
                settle()
                XCTAssertEqual(button.configuration?.background.strokeWidth, 1, label)
                XCTAssertEqual(button.configuration?.background.strokeColor, UIColor.fromHex(a.palette.separator), label)
            }
        }
    }

    /// L'aspetto non tocca ciò che VoiceOver dice di un pulsante.
    func test_buttonLook_leavesSpeechAlone() {
        let w = window(prefs: store(.standard))
        let button = UIButton(configuration: .plain())
        button.accessibilityLabel = "Nome"
        button.accessibilityHint = "Suggerimento"
        button.accessibilityTraits = [.button, .selected]
        w.rootViewController!.view.addSubview(button)
        button.applyScaboLook(ScaboButtonLook(selectable: true))
        button.updateConfiguration()
        XCTAssertEqual(button.accessibilityLabel, "Nome")
        XCTAssertEqual(button.accessibilityHint, "Suggerimento")
        XCTAssertEqual(button.accessibilityTraits, [.button, .selected])
    }

    // MARK: - La Home

    private func home(_ s: KeyValueStore, size: CGSize) throws -> (UIWindow, HomeViewController) {
        let tabs = RootTabBarController()
        let w = window(size, prefs: s, root: tabs)
        let nav = try XCTUnwrap(tabs.viewControllers?.first as? TabStackNavigationController)
        return (w, try XCTUnwrap(nav.viewControllers.first as? HomeViewController))
    }

    /// La decorazione arriva, sta dietro alla lista, e intorno al titolo e ai comandi non disegna niente.
    func test_home_isDecorated_andCalmAroundWords() throws {
        for size in [CGSize(width: 393, height: 852), CGSize(width: 834, height: 1194), CGSize(width: 1180, height: 820)] {
            let (w, vc) = try home(store(.standard), size: size)
            wait { vc.backdrop.view.decoration.artwork != nil }
            XCTAssertNotNil(vc.backdrop.view.decoration.artwork, "\(size)")
            XCTAssertTrue(vc.view.subviews.first === vc.backdrop.view, "dietro a tutto")
            XCTAssertFalse(vc.backdrop.view.isUserInteractionEnabled)
            let band = try XCTUnwrap((vc.navigationController as? TabStackNavigationController)?.titleBand)
            let title = band.convert(band.textFrame, to: vc.view)
            XCTAssertTrue(vc.backdrop.calmZones().contains { $0.insetBy(dx: -0.5, dy: -0.5).contains(title) }, "la scritta del titolo è in una zona calma: \(size)")
            let bar = try XCTUnwrap(vc.navigationController?.navigationBar)
            let commands = bar.convert(bar.bounds, to: vc.view)
            XCTAssertTrue(vc.backdrop.calmZones().contains { $0.maxY >= commands.maxY - 0.5 && $0.minY <= commands.minY }, "i comandi in alto sono in una zona calma: \(size)")
            w.isHidden = true
        }
    }

    /// Le intestazioni che scorrono si portano dietro la loro zona calma, intorno alla scritta e al tasto.
    func test_home_headersCarryTheirCalm() throws {
        let service = LibraryService.shared
        let doc = service.store.addDocument(title: "Libro di prova dell'aspetto", sourceFileName: "prova.pdf", sourcePageCount: 3)
        service.store.recordOpened(id: doc.id)
        defer { service.store.deleteDocumentFromArchive(id: doc.id) }
        for size in [CGSize(width: 393, height: 852), CGSize(width: 1180, height: 820)] {
            let (w, _) = try home(store(.standard), size: size)
            wait(0.4) { false }
            let bands = descendants(of: w).compactMap { $0 as? CalmBandView }
            XCTAssertEqual(bands.count, 2, "Recenti e Workspaces: \(size)")
            for band in bands {
                XCTAssertFalse(band.around.isEmpty)
                for (view, calm) in zip(band.around, band.layer.sublayers ?? []) {
                    let used = (view as? UILabel).map { $0.textRect(forBounds: $0.bounds, limitedToNumberOfLines: 0) } ?? view.bounds
                    XCTAssertTrue(calm.frame.contains(band.convert(used, from: view)), "\(size)")
                }
            }
            w.isHidden = true
        }
    }

    /// Ciò che VoiceOver trova nella Home è identico con le decorazioni piene e senza.
    func test_home_soundsTheSame_withAndWithoutDecorations() throws {
        func spoken(_ level: DecorationLevel) throws -> [String] {
            let (w, vc) = try home(store(.standard, level), size: CGSize(width: 834, height: 1194))
            if level != .none { wait { vc.backdrop.view.decoration.artwork != nil } } else { wait(0.4) { false } }
            var found: [String] = []
            func walk(_ element: NSObject) {
                if let view = element as? UIView, view.isHidden || view.accessibilityElementsHidden { return }
                if element.isAccessibilityElement {
                    found.append("\(element.accessibilityLabel ?? "")|\(element.accessibilityHint ?? "")|\(element.accessibilityTraits.rawValue)")
                    return
                }
                if let listed = element.accessibilityElements as? [NSObject] { listed.forEach(walk); return }
                (element as? UIView)?.subviews.forEach(walk)
            }
            walk(w)
            return found
        }
        let full = try spoken(.full)
        XCTAssertFalse(full.isEmpty)
        XCTAssertEqual(full, try spoken(.none))
        XCTAssertEqual(full, try spoken(.discrete))
    }

    /// Un libro aperto sopra la Home fa liberare il disegno; quando la Home ricompare, torna.
    func test_home_givesItsMemoryBack_whileReading() throws {
        let (_, vc) = try home(store(.standard), size: CGSize(width: 834, height: 1194))
        wait { vc.backdrop.view.decoration.artwork != nil }
        vc.backdrop.screenIsVisible(false, coveredByReading: true)
        XCTAssertNil(vc.backdrop.view.decoration.artwork)
        vc.backdrop.update()   // una disposizione della vista coperta non lo rifà
        wait(0.5) { vc.backdrop.view.decoration.artwork != nil }
        XCTAssertNil(vc.backdrop.view.decoration.artwork)
        vc.backdrop.screenIsVisible(true)
        wait { vc.backdrop.view.decoration.artwork != nil }
        XCTAssertNotNil(vc.backdrop.view.decoration.artwork)
    }

    // MARK: - La lettura

    /// Nel lettore non ci sono decorazioni e non si muove niente, nemmeno al livello pieno.
    func test_reading_hasNoDecorations_andNothingMoves() {
        let segments = (0..<12).map {
            ContentSegment(id: "node_\($0)", role: $0 == 0 ? "HEADING_1" : "BODY", text: "Paragrafo di prova \($0).", lengthCategory: "", acousticIntro: "")
        }
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count)
        let vc = ContinuousReadingViewController(content: content, documentId: "")
        let w = window(prefs: store(.standard, .full), root: vc)
        wait(0.5) { false }
        XCTAssertTrue(descendants(of: w).allSatisfy { !($0 is DecorationView) })
        let moving = layers(of: w.layer).filter { layer in
            (layer.animationKeys() ?? []).contains { (layer.animation(forKey: $0)?.repeatCount ?? 0) > 1 || (layer.animation(forKey: $0)?.repeatDuration ?? 0) > 0 }
        }
        XCTAssertTrue(moving.isEmpty, "\(moving)")
    }

    /// La barra del lettore resta alta quanto prima: il testo non perde una riga.
    func test_readingBar_keepsItsHeight() {
        for fill in ButtonFill.allCases {
            let w = window(prefs: store(.standard, .full, fill))
            let bar = ReadingInterfaceBar()
            bar.translatesAutoresizingMaskIntoConstraints = false
            let host = w.rootViewController!.view!
            host.addSubview(bar)
            NSLayoutConstraint.activate([
                bar.topAnchor.constraint(equalTo: host.topAnchor), bar.leadingAnchor.constraint(equalTo: host.leadingAnchor),
                bar.trailingAnchor.constraint(equalTo: host.trailingAnchor), bar.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
            ])
            bar.setTextSizeControls(available: true)
            bar.setBookmarksAvailable(true)
            for _ in 0..<3 { host.setNeedsLayout(); host.layoutIfNeeded() }
            XCTAssertEqual(bar.bounds.height, 44, accuracy: 0.5, "\(fill)")
        }
    }

    // MARK: - Le Impostazioni

    private func withRestoredPreferences(_ body: (KeyValueStore) throws -> Void) rethrows {
        let prefs = LibraryService.shared.prefs
        let keys = ["@scabopdf/appearance/decorations", "@scabopdf/appearance/buttons", "@scabopdf/appearance/textBrightness",
                    "@scabopdf/reading/appearanceSource", "@scabopdf/reading/preset", "@scabopdf/reading/spacing", "@scabopdf/reading/readingGuide"]
        let before = keys.map { prefs.getItem($0) }
        defer { for (key, value) in zip(keys, before) { prefs.setItem(key, value ?? "") } }
        try body(prefs)
    }

    /// Le tre domande nuove stanno subito dopo il tema; ogni riga dice il nome e che cosa fa, e porta «selezionato» una sola volta.
    func test_settings_newQuestions_sayWhatTheyDo() throws {
        try withRestoredPreferences { prefs in
            applyReadingPreset(prefs, .calma)
            let vc = SettingsViewController()
            let w = window(prefs: prefs, root: vc)
            let table = try XCTUnwrap(descendants(of: vc.view).compactMap { $0 as? UITableView }.first)
            XCTAssertEqual(vc.tableView(table, titleForHeaderInSection: 0), "Aspetto della lettura")
            for (n, question) in AppearanceWording.questions.enumerated() {
                let section = n + 1
                XCTAssertEqual(vc.tableView(table, titleForHeaderInSection: section), question.title)
                XCTAssertEqual(vc.tableView(table, titleForFooterInSection: section), question.footer)
                XCTAssertEqual(vc.tableView(table, numberOfRowsInSection: section), question.options.count)
                var chosen: [Int] = []
                for row in question.options.indices {
                    let cell = vc.tableView(table, cellForRowAt: IndexPath(row: row, section: section))
                    XCTAssertEqual(cell.accessibilityLabel, question.options[row].spoken)
                    XCTAssertTrue(cell.accessibilityTraits.contains(.button))
                    if cell.accessibilityTraits.contains(.selected) { chosen.append(row) }
                }
                XCTAssertEqual(chosen, [question.selectedIndex(in: prefs)], question.title)
            }
            // Il tema «Calma» parte senza decorazioni, col contorno e col testo attenuato.
            XCTAssertEqual(AppearanceWording.questions.map { $0.selectedIndex(in: prefs) }, [2, 1, 0])
            // Una scelta vale subito, sulla finestra, e non tocca le altre.
            vc.tableView(table, didSelectRowAt: IndexPath(row: 0, section: 1))
            XCTAssertEqual(AppearanceWording.questions.map { $0.selectedIndex(in: prefs) }, [0, 1, 0])
            XCTAssertEqual(w.traitCollection.scaboAppearance.decorations, .full)
            // Scegliere un tema riporta al suo punto di partenza.
            let standard = try XCTUnwrap(AppearanceOptions.all.firstIndex { $0.preset == .standard })
            vc.tableView(table, didSelectRowAt: IndexPath(row: standard, section: 0))
            XCTAssertEqual(AppearanceWording.questions.map { $0.selectedIndex(in: prefs) }, [0, 0, 1])
        }
    }

    /// Le parole delle opzioni stanno nell'ordine dei casi di ScaboCore.
    func test_wording_matchesTheCases() {
        XCTAssertEqual(AppearanceWording.question(.decorations).options.map(\.name), ["Piene", "Discrete", "Nessuna"])
        XCTAssertEqual(DecorationLevel.allCases, [.full, .discrete, .none])
        XCTAssertEqual(AppearanceWording.question(.buttons).options.map(\.name), ["Pieni", "Solo contorno"])
        XCTAssertEqual(ButtonFill.allCases, [.filled, .outlined])
        XCTAssertEqual(AppearanceWording.question(.brightness).options.map(\.name), ["Attenuata", "Equilibrata", "Massima"])
        XCTAssertEqual(TextBrightness.allCases, [.soft, .balanced, .maximum])
    }
}
