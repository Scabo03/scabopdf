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
import ScaboGuide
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

    /// `contrast`: come se nel sistema fosse acceso Aumenta contrasto. L'app lo chiede al sistema, che nelle prove non si può cambiare: qui si
    /// mette sulla finestra l'aspetto che ne risulta, coi tratti che il sistema darebbe.
    private func window(_ size: CGSize = CGSize(width: 834, height: 1194), prefs: KeyValueStore, contrast: Bool = false,
                        root: UIViewController? = nil) -> UIWindow {
        let w = sceneWindow(CGRect(origin: .zero, size: size))
        w.traitOverrides.preferredContentSizeCategory = .large   // qualunque cosa abbia il simulatore
        ReadingAppearance.applyToWindow(w, prefs: prefs)
        if contrast {
            w.traitOverrides.accessibilityContrast = .high
            w.traitOverrides[ScaboAppearanceTrait.self] = resolvedAppearance(
                prefs, traits: SystemAppearanceTraits(isDark: w.traitCollection.userInterfaceStyle == .dark, increaseContrast: true))
        }
        w.rootViewController = root ?? UIViewController()
        w.isHidden = false
        w.layoutIfNeeded()
        windows.append(w)
        return w
    }

    private func store(_ preset: ReadingPreset? = nil, _ decorations: DecorationLevel? = nil, _ buttons: ButtonFill? = nil,
                       atmosphere: Atmosphere = .elettrico) -> KeyValueStore {
        let s = InMemoryKeyValueStore()
        setStoredAtmosphere(s, atmosphere)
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
        // L'atmosfera cambia i colori e lascia il chiaro e lo scuro del tema.
        func fill() -> UIColor { UIColor.scaboFill.resolvedColor(with: w.rootViewController!.view.traitCollection) }
        let blue = fill()
        setStoredAtmosphere(s, .ambra)
        ReadingAppearance.applyToWindow(w, prefs: s)
        w.layoutIfNeeded()
        XCTAssertNotEqual(fill(), blue)
        XCTAssertEqual(w.rootViewController!.view.traitCollection.userInterfaceStyle, .light)
    }

    // MARK: - I pulsanti

    /// Le scelte dell'aspetto, una per una: «Segui il sistema» e i quattro temi, in ogni atmosfera e coi due stili dei pulsanti, senza e con
    /// Aumenta contrasto. Col contrasto i toni sono altri: il difetto della barra d'avanzamento, curato il 22 dicembre 2026, c'era solo lì.
    private func everyLook() -> [(name: String, prefs: KeyValueStore, contrast: Bool)] {
        Atmosphere.allCases.flatMap { atmosphere in
            ([nil] + ReadingPreset.allCases.map(Optional.some)).flatMap { preset in
                ButtonFill.allCases.flatMap { fill in
                    [false, true].map { contrast in
                        (name: "\(atmosphere) \(preset.map { "\($0)" } ?? "sistema") \(fill)\(contrast ? ", contrasto" : "")",
                         prefs: store(preset, nil, fill, atmosphere: atmosphere), contrast: contrast)
                    }
                }
            }
        }
    }

    /// Il colore che un pulsante prende davvero per la sua scritta, dopo che UIKit ci ha messo del suo (premuto, spento).
    private func inkOnScreen(_ button: UIButton) throws -> UIColor {
        let label = try XCTUnwrap(button.titleLabel)
        let written = label.attributedText.flatMap { $0.length > 0 ? $0.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? UIColor : nil }
        return try XCTUnwrap(written ?? label.textColor).resolvedColor(with: button.traitCollection)
    }

    /// I due colori con cui è dipinta la lastra di un pulsante pieno: l'angolo chiaro e il colore pieno.
    private func plateColors(_ button: UIButton) throws -> (corner: UIColor, fill: UIColor) {
        let plate = try XCTUnwrap(button.configuration?.background.customView as? ScaboPlateView)
        let gradient = try XCTUnwrap(layers(of: plate.layer).compactMap { $0 as? PlateLayer }.first)
        let colors = try XCTUnwrap(gradient.colors as? [CGColor])
        return (UIColor(cgColor: try XCTUnwrap(colors.first)), UIColor(cgColor: try XCTUnwrap(colors.last)))
    }

    private func hex(_ color: UIColor) -> String {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0
        color.getRed(&r, green: &g, blue: &b, alpha: nil)
        return String(format: "#%02X%02X%02X", Int((r * 255).rounded()), Int((g * 255).rounded()), Int((b * 255).rounded()))
    }

    /// In ogni aspetto un pulsante ha una forma: pieno, un fondo dipinto del colore dei tasti; col contorno, un bordo di almeno due punti nel
    /// colore dell'atmosfera. La scritta è quella chiesta anche mentre si preme e da spento, quando UIKit la cambierebbe, e chi preme vede
    /// cambiare il fondo.
    func test_buttons_haveAShape_inEveryTheme() throws {
        for (label, prefs, contrast) in everyLook() {
            let w = window(prefs: prefs, contrast: contrast)
            let a = w.rootViewController!.view.traitCollection.scaboAppearance, p = a.palette
            XCTAssertEqual(a.isReinforced, contrast, label)
            for quiet in [false, true] {
                let button = UIButton(configuration: .plain())
                button.configuration?.title = "Prova"
                button.applyScaboLook(ScaboButtonLook(overDecorations: true, quiet: quiet))
                button.frame = CGRect(x: 20, y: 60, width: 120, height: 44)
                w.rootViewController!.view.addSubview(button)
                /// UIKit riunisce gli aggiornamenti e li fa alla disposizione seguente.
                func settle() { button.setNeedsUpdateConfiguration(); button.layoutIfNeeded(); wait(0.02) { false } }
                func ground() throws -> String {
                    if button.configuration?.background.customView != nil { return hex(try plateColors(button).fill) }
                    return hex(try XCTUnwrap(button.configuration?.background.backgroundColor))
                }
                let name = "\(label)\(quiet ? ", secondario" : "")", filled = a.buttons == .filled && !quiet
                settle()
                let c = try XCTUnwrap(button.configuration)
                XCTAssertEqual(c.background.customView is ScaboPlateView, filled, name)
                if filled {
                    XCTAssertEqual(try ground(), p.fill.uppercased(), "\(name): la lastra è dipinta")
                } else {
                    let stroke = quiet ? p.controlBorder : p.accent
                    XCTAssertEqual(c.background.strokeColor, UIColor.fromHex(stroke), "\(name): il bordo")
                    XCTAssertGreaterThanOrEqual(c.background.strokeWidth, quiet ? 1.5 : 2, name)
                }
                let ink = filled ? p.onFill : p.text, atRest = try ground()
                XCTAssertEqual(hex(try inkOnScreen(button)), ink.uppercased(), "\(name): la scritta")
                // Premuto: la scritta è la stessa, il fondo no, e la scritta ci si legge.
                button.isHighlighted = true
                settle()
                XCTAssertEqual(hex(try inkOnScreen(button)), ink.uppercased(), "\(name): la scritta mentre si preme")
                let pressed = try ground()
                XCTAssertNotEqual(pressed, atRest, "\(name): premuto, il fondo cambia")
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(ink, pressed), 4.5, "\(name): la scritta sul fondo premuto")
                button.isHighlighted = false
                // Spento si vede ancora dov'è, coi toni della tavolozza e non con quelli del sistema.
                button.isEnabled = false
                settle()
                XCTAssertEqual(button.configuration?.background.strokeWidth, 1, name)
                XCTAssertEqual(button.configuration?.background.strokeColor, UIColor.fromHex(p.separator), name)
                XCTAssertEqual(hex(try inkOnScreen(button)), p.textSecondary.uppercased(), "\(name): la scritta da spento")
                button.removeFromSuperview()
            }
            w.isHidden = true
        }
    }

    /// Una riga dei libri, mentre la si preme, cambia fondo come le altre righe: il suo pulsante, che prende il tocco, da solo non mostra niente.
    func test_libraryRow_showsThePress() throws {
        for (label, prefs, contrast) in everyLook() {
            let w = window(prefs: prefs, contrast: contrast)
            let cell = LibraryRowCell(style: .default, reuseIdentifier: nil)
            cell.configure(title: "Libro", detail: "Dettaglio", accessibilityText: "Libro", openHint: "Apre", symbolName: "doc", optionsHint: "Opzioni")
            cell.frame = CGRect(x: 0, y: 60, width: 400, height: 80)
            w.rootViewController!.view.addSubview(cell)
            let p = w.rootViewController!.view.traitCollection.scaboAppearance.palette
            let open = try XCTUnwrap(cell.accessibilityElements?.first as? UIButton)
            func ground() throws -> String {
                cell.setNeedsUpdateConfiguration()
                cell.layoutIfNeeded()
                return hex(try XCTUnwrap(cell.backgroundConfiguration?.backgroundColor).resolvedColor(with: cell.traitCollection))
            }
            XCTAssertEqual(try ground(), p.card.uppercased(), label)
            open.isHighlighted = true
            open.updateConfiguration()   // ciò che UIKit fa al tocco
            XCTAssertEqual(try ground(), p.raised.uppercased(), "\(label): premuta")
            open.isHighlighted = false
            open.updateConfiguration()
            XCTAssertEqual(try ground(), p.card.uppercased(), "\(label): lasciata")
            w.isHidden = true
        }
    }

    /// Lasciata, la riga si ferma. Il suo pulsante fa rifare la cella, e la cella rimette la tinta che il pulsante eredita: se i due si
    /// chiamassero a vicenda non si vedrebbe niente, ma il processore non avrebbe più pace.
    func test_libraryRow_atRest_isStill() throws {
        let w = window(prefs: store(.standard))
        let cell = LibraryRowCell(style: .default, reuseIdentifier: nil)
        cell.configure(title: "Libro", detail: "Dettaglio", accessibilityText: "Libro", openHint: "Apre", symbolName: "doc", optionsHint: "Opzioni")
        cell.frame = CGRect(x: 0, y: 60, width: 400, height: 80)
        let open = try XCTUnwrap(cell.accessibilityElements?.first as? UIButton), update = try XCTUnwrap(open.configurationUpdateHandler)
        var updates = 0
        open.configurationUpdateHandler = { updates += 1; update($0) }
        w.rootViewController!.view.addSubview(cell)
        open.isHighlighted = true
        wait(0.3) { false }
        open.isHighlighted = false
        wait(0.3) { false }
        XCTAssertGreaterThan(updates, 0, "la pressione è arrivata")
        updates = 0
        wait(1) { false }
        XCTAssertEqual(updates, 0, "in un secondo di riga ferma")
    }

    /// La barra d'avanzamento: il fatto stacca dal da fare, e la fine della barra si vede, in ogni aspetto (il rapporto minimo delle forme).
    func test_progressBar_showsHowFarItGot() throws {
        for (label, prefs, contrast) in everyLook() {
            let w = window(prefs: prefs, contrast: contrast)
            let bar = ScaboProgressView(frame: CGRect(x: 20, y: 60, width: 200, height: 8))
            w.rootViewController!.view.addSubview(bar)
            bar.layoutIfNeeded()
            let t = bar.traitCollection, p = t.scaboAppearance.palette
            let done = hex(try XCTUnwrap(bar.progressTintColor).resolvedColor(with: t)), toDo = hex(try XCTUnwrap(bar.trackTintColor).resolvedColor(with: t))
            XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(done, toDo), 3, "\(label): il fatto contro il da fare")
            let border = hex(UIColor(cgColor: try XCTUnwrap(bar.layer.borderColor)))
            XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(border, p.card), 3, "\(label): il contorno sul riquadro")
            XCTAssertGreaterThan(bar.layer.borderWidth, 0, label)
            w.isHidden = true
        }
    }

    /// Coi pulsanti pieni e col solo contorno, la voce scelta ha una forma diversa dalle altre, e l'azione secondaria dalla principale.
    func test_chosenAndSecondary_standOut_inBothStyles() throws {
        for preset in [ReadingPreset.standard, .comfort, .ipovisione, .calma] {
            for (fill, contrast) in ButtonFill.allCases.flatMap({ [($0, false), ($0, true)] }) {
                let w = window(prefs: store(preset, nil, fill), contrast: contrast)
                let p = w.rootViewController!.view.traitCollection.scaboAppearance.palette
                func background(_ look: ScaboButtonLook, selected: Bool = false) throws -> (filled: Bool, stroke: UIColor?, width: CGFloat, ink: UIColor?) {
                    let button = UIButton(configuration: .plain())
                    button.configuration?.title = "Prova"
                    if selected { button.accessibilityTraits.insert(.selected) }
                    button.applyScaboLook(look)
                    button.frame = CGRect(x: 20, y: 60, width: 120, height: 44)
                    w.rootViewController!.view.addSubview(button)
                    button.setNeedsUpdateConfiguration(); button.layoutIfNeeded(); wait(0.03) { false }
                    let c = try XCTUnwrap(button.configuration)
                    return (c.background.customView is ScaboPlateView, c.background.strokeColor, c.background.strokeWidth, c.baseForegroundColor)
                }
                let label = "\(preset) \(fill)\(contrast ? ", contrasto" : "")"
                for chosen in [try background(ScaboButtonLook(selectable: true), selected: true), try background(ScaboButtonLook(selectable: true, chosen: true))] {
                    XCTAssertTrue(chosen.filled, "\(label): lo scelto è pieno")
                    XCTAssertEqual(chosen.ink, UIColor.fromHex(p.onFill), label)
                }
                let other = try background(ScaboButtonLook(selectable: true))
                XCTAssertFalse(other.filled, "\(label): gli altri no")
                XCTAssertGreaterThanOrEqual(other.width, 1.5, label)
                let main = try background(ScaboButtonLook()), secondary = try background(ScaboButtonLook(quiet: true))
                XCTAssertTrue(main.filled != secondary.filled || (main.stroke != secondary.stroke && main.width > secondary.width), "\(label): principale e secondaria")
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
            XCTAssertGreaterThan(title.width, 40, "\(size)")
            // Si guarda il disegno che c'è davvero sullo schermo, non le zone calcolate: potrebbero non arrivargli.
            func titleIsCalm() -> Bool {
                vc.backdrop.view.decoration.artwork?.request.calm.contains { $0.insetBy(dx: -0.5, dy: -0.5).contains(title) } ?? false
            }
            wait { titleIsCalm() }   // il primo disegno può precedere l'ultima disposizione
            XCTAssertTrue(titleIsCalm(), "la scritta del titolo è in una zona calma: \(size)")
            let request = try XCTUnwrap(vc.backdrop.view.decoration.artwork?.request)
            XCTAssertEqual(request.size, vc.view.bounds.size, "\(size)")
            let bar = try XCTUnwrap(vc.navigationController?.navigationBar)
            let commands = bar.convert(bar.bounds, to: vc.view)
            XCTAssertTrue(request.calm.contains { $0.maxY >= commands.maxY - 0.5 && $0.minY <= commands.minY }, "i comandi in alto sono in una zona calma: \(size)")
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
                // Si ferma al bordo basso dell'intestazione: sotto c'è la prima riga, e la tabella disegna le intestazioni sopra le righe.
                XCTAssertEqual(try XCTUnwrap(band.layer.mask).frame.maxY, band.bounds.height, accuracy: 0.5)
                for (view, calm) in zip(band.around, band.layer.sublayers ?? []) {
                    let used = (view as? UILabel).map { $0.textRect(forBounds: $0.bounds, limitedToNumberOfLines: 0) } ?? view.bounds
                    XCTAssertTrue(calm.frame.contains(band.convert(used, from: view)), "\(size)")
                    // La sfumatura si spegne nel margine, dove l'Ambra ha la sua elica (i primi 13-17 punti): a due raggi dal bordo dell'ombra
                    // ne resta il 2 per cento.
                    let shade = try XCTUnwrap(calm.shadowPath).boundingBoxOfPath.insetBy(dx: -2 * calm.shadowRadius, dy: 0)
                    XCTAssertGreaterThan(calm.convert(shade, to: w.layer).minX, 10, "\(size)")
                    // E sopra non arriva all'ultima riga della sezione che precede: la tabella disegna le intestazioni sopra le righe.
                    let table = try XCTUnwrap(descendants(of: w).compactMap { $0 as? UITableView }.first)
                    let top = calm.convert(shade.insetBy(dx: 0, dy: -2 * calm.shadowRadius), to: table.layer).minY
                    let before = table.visibleCells.map(\.frame.maxY).filter { $0 <= band.convert(band.bounds, to: table).maxY }.max()
                    if let before { XCTAssertGreaterThanOrEqual(top, before, "\(size)") }
                }
            }
            w.isHidden = true
        }
    }

    /// Ciò che VoiceOver trova nella Home è identico con le decorazioni piene e senza, e in ogni atmosfera.
    func test_home_soundsTheSame_withAndWithoutDecorations() throws {
        func spoken(_ level: DecorationLevel, _ atmosphere: Atmosphere = .elettrico) throws -> [String] {
            let (w, vc) = try home(store(.standard, level, atmosphere: atmosphere), size: CGSize(width: 834, height: 1194))
            if level != .none { wait { vc.backdrop.view.decoration.artwork != nil } } else { wait(0.4) { false } }
            // La vista delle decorazioni c'è anche con «Nessuna»: il confronto fra i livelli non la vedrebbe, se diventasse un elemento.
            for drawn in [vc.backdrop.view, vc.sectionDivider] {
                XCTAssertFalse(drawn.isAccessibilityElement, "\(level)")
                XCTAssertTrue(drawn.accessibilityElementsHidden, "\(level)")
            }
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
        for atmosphere in Atmosphere.allCases { XCTAssertEqual(full, try spoken(.full, atmosphere), "\(atmosphere)") }
    }

    /// Cambiare atmosfera nelle Impostazioni ridisegna la Home coi colori e col disegno nuovi, senza ricaricarla.
    func test_home_followsTheAtmosphere() throws {
        // Un libro fra i recenti: la riga decorata sta fra le due sezioni, quando ci sono tutte e due.
        let service = LibraryService.shared
        let doc = service.store.addDocument(title: "Libro di prova dell'atmosfera", sourceFileName: "prova.pdf", sourcePageCount: 3)
        service.store.recordOpened(id: doc.id)
        defer { service.store.deleteDocumentFromArchive(id: doc.id) }
        let prefs = store(.standard)
        let (w, vc) = try home(prefs, size: CGSize(width: 834, height: 1194))
        wait { vc.backdrop.view.decoration.artwork != nil }
        XCTAssertEqual(vc.backdrop.view.decoration.artwork?.request.atmosphere, .elettrico)
        setStoredAtmosphere(prefs, .ambra)
        ReadingAppearance.applyToWindow(w, prefs: prefs)
        w.layoutIfNeeded()   // questa finestra non sta in una scena: i tratti nuovi arrivano alle viste con la disposizione
        wait { vc.backdrop.view.decoration.artwork?.request.atmosphere == .ambra }
        XCTAssertEqual(vc.backdrop.view.decoration.artwork?.request.atmosphere, .ambra)
        XCTAssertFalse(try XCTUnwrap(vc.backdrop.view.decoration.artwork).isEmpty)
        wait { vc.sectionDivider.decoration.artwork?.request.atmosphere == .ambra }
        XCTAssertEqual(vc.sectionDivider.decoration.artwork?.request.atmosphere, .ambra, "anche la riga fra le sezioni")
    }

    /// Un libro aperto sopra la Home fa liberare il disegno; quando la Home ricompare, torna.
    func test_home_givesItsMemoryBack_whileReading() throws {
        let (_, vc) = try home(store(.standard), size: CGSize(width: 834, height: 1194))
        wait { vc.backdrop.view.decoration.artwork != nil }
        // Il libro compare prima che la Home sappia di essere coperta: finché si vede non le si toglie niente, appena sparisce sì.
        DecorationsCover.readingDidAppear()
        XCTAssertNotNil(vc.backdrop.view.decoration.artwork)
        vc.backdrop.screenIsVisible(false)
        XCTAssertNil(vc.backdrop.view.decoration.artwork)
        vc.backdrop.screenIsVisible(true)
        wait { vc.backdrop.view.decoration.artwork != nil }
        // La Home è già nascosta (da un'altra scheda, o da un workspace), e poi si apre il libro.
        vc.backdrop.screenIsVisible(false)
        XCTAssertNotNil(vc.backdrop.view.decoration.artwork, "un cambio di scheda non rifà il disegno ogni volta")
        DecorationsCover.readingDidAppear()
        XCTAssertNil(vc.backdrop.view.decoration.artwork)
        vc.backdrop.update()   // una disposizione della vista coperta non lo rifà
        wait(0.5) { vc.backdrop.view.decoration.artwork != nil }
        XCTAssertNil(vc.backdrop.view.decoration.artwork)
        vc.backdrop.screenIsVisible(true)
        wait { vc.backdrop.view.decoration.artwork != nil }
        XCTAssertNotNil(vc.backdrop.view.decoration.artwork)
    }

    private func reader(embedded: Bool = false) -> ContinuousReadingViewController {
        let segments = (0..<12).map {
            ContentSegment(id: "node_\($0)", role: $0 == 0 ? "HEADING_1" : "BODY", text: "Paragrafo di prova \($0).", lengthCategory: "", acousticIntro: "")
        }
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count)
        return ContinuousReadingViewController(content: content, documentId: "", embedded: embedded, signalPlayer: SignalPlayerSpy())
    }

    /// Lo stesso con una presentazione vera, dalla Home, di un libro vero e di due libri affiancati: in quale ordine il sistema avvisi chi
    /// arriva e la Home che sparisce non conta. Alla chiusura il disegno torna.
    func test_home_givesItsMemoryBack_whenABookCoversItForReal() throws {
        let (w, vc) = try home(store(.standard), size: CGSize(width: 834, height: 1194))
        let books: [(String, UIViewController)] = [
            ("un libro", reader()),
            ("due libri affiancati", SplitScreenViewController.makeForTesting(
                left: reader(embedded: true), right: reader(embedded: true), split: SplitState(leftDocumentId: "a", rightDocumentId: "b"))),
        ]
        for (name, book) in books {
            wait { vc.backdrop.view.decoration.artwork != nil }
            XCTAssertNotNil(vc.backdrop.view.decoration.artwork, name)
            book.modalPresentationStyle = .fullScreen
            w.rootViewController?.present(book, animated: false)
            wait { vc.backdrop.view.decoration.artwork == nil }
            XCTAssertNil(vc.backdrop.view.decoration.artwork, "\(name): la memoria torna alla lettura")
            book.dismiss(animated: false)
            wait { vc.backdrop.view.decoration.artwork != nil }
            XCTAssertNotNil(vc.backdrop.view.decoration.artwork, name)
            XCTAssertTrue(vc.sectionDivider.isScreenVisible, name)
        }
    }

    /// Sotto un foglio che la lascia vedere intorno (un modulo, una pagina, un avviso) la Home resta disegnata e sta ferma; alla chiusura
    /// riparte. Il sistema non dice alla Home che è coperta: la decorazione lo capisce dalla tinta, che UIKit spegne sotto i fogli.
    func test_home_staysStill_underASheet() throws {
        let service = LibraryService.shared
        let doc = service.store.addDocument(title: "Libro di prova dei fogli", sourceFileName: "prova.pdf", sourcePageCount: 3)
        service.store.recordOpened(id: doc.id)   // con un libro fra i recenti c'è anche la riga fra le due sezioni
        defer { service.store.deleteDocumentFromArchive(id: doc.id) }
        let (w, vc) = try home(store(.standard), size: UIDevice.current.userInterfaceIdiom == .pad ? CGSize(width: 834, height: 1194) : CGSize(width: 393, height: 852))
        wait { vc.backdrop.view.decoration.artwork != nil && vc.sectionDivider.window != nil }
        let form = UIViewController(), page = UIViewController()
        form.modalPresentationStyle = .formSheet
        page.modalPresentationStyle = .pageSheet
        func visible() -> [Bool] { [vc.backdrop.view, vc.sectionDivider].map(\.motionState.screenVisible) }
        for (name, sheet) in [("modulo", form), ("pagina", page), ("avviso", UIAlertController(title: "Prova", message: nil, preferredStyle: .alert))] {
            wait { visible() == [true, true] }
            XCTAssertEqual(visible(), [true, true], "\(name): prima si muove")
            w.rootViewController?.present(sheet, animated: false)
            wait { visible() == [false, false] }
            XCTAssertEqual(visible(), [false, false], "\(name): sotto sta ferma")
            XCTAssertFalse(vc.backdrop.view.decoration.isBreathing, name)
            XCTAssertNotNil(vc.backdrop.view.decoration.artwork, "\(name): il disegno resta")
            sheet.dismiss(animated: false)
        }
        wait { visible() == [true, true] }
        XCTAssertEqual(visible(), [true, true], "chiuso l'ultimo foglio riparte")
    }

    /// I comandi in alto si toccano in un'area di almeno 44 punti, dentro una barra vera.
    func test_topCommands_areLargeEnoughToTouch() throws {
        let (w, vc) = try home(store(.standard), size: UIDevice.current.userInterfaceIdiom == .pad ? CGSize(width: 834, height: 1194) : CGSize(width: 393, height: 852))
        let buttons = ((vc.navigationItem.leftBarButtonItems ?? []) + (vc.navigationItem.rightBarButtonItems ?? [])).compactMap(\.scaboButton)
        XCTAssertGreaterThanOrEqual(buttons.count, 2)
        wait { buttons.allSatisfy { $0.window != nil && $0.bounds.width > 0 } }
        for b in buttons {
            XCTAssertGreaterThanOrEqual(min(b.bounds.width, b.bounds.height), 44, b.accessibilityLabel ?? "")
            let center = b.convert(CGPoint(x: b.bounds.midX, y: b.bounds.midY), to: w)
            for (dx, dy) in [(CGFloat(0), CGFloat(-21)), (0, 21), (-21, 0), (21, 0)] {
                let hit = w.hitTest(CGPoint(x: center.x + dx, y: center.y + dy), with: nil)
                XCTAssertTrue(hit === b || hit?.isDescendant(of: b) == true,
                              "\(b.accessibilityLabel ?? "") \(b.bounds.size) a \(dx), \(dy): tocca \(hit.map { "\(type(of: $0)) \($0.frame)" } ?? "niente")")
            }
        }
    }

    /// «Nuovo workspace» sta di fianco al titolo, a destra; scende sotto solo col testo grande dove di fianco non ci sta, e nessuna delle
    /// due scritte si spezza a metà parola. Vale anche quando la finestra cambia larghezza.
    func test_home_newWorkspaceButton_staysBesideWhenItFits() throws {
        for (size, category, beside) in [(CGSize(width: 393, height: 852), UIContentSizeCategory.large, true), (CGSize(width: 375, height: 812), .large, true), (CGSize(width: 393, height: 852), .extraLarge, false),
                                         (CGSize(width: 440, height: 956), .large, true), (CGSize(width: 393, height: 852), .extraExtraLarge, false),
                                         (CGSize(width: 393, height: 852), .accessibilityLarge, false), (CGSize(width: 834, height: 1194), .accessibilityLarge, true)]
            // Sull'iPad una finestra di prova stretta ha la classe larga e i margini di 20 punti, che un iPhone non ha mai: lì ci sono
            // dodici punti in meno, e i casi stretti col tasto di fianco non sono quelli dell'iPhone.
            where UIDevice.current.userInterfaceIdiom != .pad || size.width > 500 || !beside {
            let (w, vc) = try home(store(.standard), size: size)
            w.traitOverrides.preferredContentSizeCategory = category
            var title: UILabel?, button: UIButton?
            wait(3) {
                w.layoutIfNeeded()
                title = descendants(of: w).compactMap { $0 as? UILabel }.first { $0.text == "Workspaces" && $0.window != nil }
                button = descendants(of: w).compactMap { $0 as? UIButton }.first { $0.configuration?.title == "Nuovo workspace" && $0.window != nil }
                guard let title, let button else { return false }
                return (abs(title.frame.midY - button.frame.midY) < 2) == beside && button.frame.width > 0
            }
            let name = "\(Int(size.width)) \(category.rawValue)"
            let t = try XCTUnwrap(title, name), b = try XCTUnwrap(button, name)
            XCTAssertEqual(abs(t.frame.midY - b.frame.midY) < 2, beside, "\(name): titolo \(t.frame), tasto \(b.frame), riga \(b.superview?.bounds ?? .zero)")
            XCTAssertGreaterThanOrEqual(t.bounds.width + 1, t.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)).width, "\(name): il titolo intero")
            let row = try XCTUnwrap(b.superview)
            XCTAssertEqual(b.frame.maxX, row.layoutMarginsGuide.layoutFrame.maxX, accuracy: 1, "\(name): a destra")
            // Lo spazio che la Home stima per titolo e tasto è quello vero della riga (la sezione dentro la tabella, la scritta dentro la sezione).
            let table = try XCTUnwrap(descendants(of: w).compactMap { $0 as? UITableView }.first)
            XCTAssertEqual(row.layoutMarginsGuide.layoutFrame.width,
                           HomeViewController.workspacesRoom(tableWidth: table.bounds.width, tableMargin: table.layoutMargins.left), accuracy: 0.5,
                           "\(name): riga \(row.bounds.width), margini \(row.layoutMargins.left), tabella \(table.layoutMargins.left)")
            if beside { XCTAssertGreaterThanOrEqual(b.frame.minX - t.frame.maxX, 8, "\(name): fra titolo e tasto") }
            // L'altezza è quella della disposizione che si vede, senza vuoti: subito, dopo un aggiornamento della lista e dopo un altro
            // passaggio in primo piano.
            func height(_ when: String) throws {
                w.layoutIfNeeded()
                let title = try XCTUnwrap(descendants(of: w).compactMap { $0 as? UILabel }.first { $0.text == "Workspaces" && $0.window != nil })
                let button = try XCTUnwrap(descendants(of: w).compactMap { $0 as? UIButton }.first { $0.configuration?.title == "Nuovo workspace" && $0.window != nil })
                let wanted = beside ? title.frame.maxY + 8 : button.frame.maxY + 6
                XCTAssertEqual(try XCTUnwrap(title.superview).bounds.height, wanted, accuracy: 1, "\(name), \(when): titolo \(title.frame), tasto \(button.frame)")
                XCTAssertLessThan(title.frame.height, title.font.lineHeight * 1.5, "\(name), \(when): il titolo su una riga")
            }
            try height("subito")
            vc.viewWillAppear(false)   // rilegge la libreria e ricrea l'intestazione
            wait(0.2) { false }
            try height("dopo un aggiornamento")
            // Ruotando un iPad col testo grande (o stringendo la finestra) la disposizione si rifà.
            guard size.width == 834 else { continue }
            w.frame.size.width = 393
            func stacked() -> Bool {
                w.layoutIfNeeded()
                let title = descendants(of: w).compactMap { $0 as? UILabel }.first { $0.text == "Workspaces" && $0.window != nil }
                let button = descendants(of: w).compactMap { $0 as? UIButton }.first { $0.configuration?.title == "Nuovo workspace" && $0.window != nil }
                return (button?.frame.minY ?? 0) >= (title?.frame.maxY ?? 1)
            }
            wait(3) { stacked() }
            XCTAssertTrue(stacked(), "stretta a 393")
        }
    }

    /// Col testo più grande del sistema i comandi in alto restano dentro la barra, e quelli delle righe restano toccabili e interi.
    func test_home_atTheLargestText_buttonsStayWhole() throws {
        // Su iPad, più stretto di così il sistema raccoglie i comandi nel suo menu (la prova qui sotto).
        let (w, vc) = try home(store(.standard), size: UIDevice.current.userInterfaceIdiom == .pad ? CGSize(width: 834, height: 1194) : CGSize(width: 393, height: 852))
        w.traitOverrides.preferredContentSizeCategory = .accessibilityExtraExtraExtraLarge
        wait(0.6) { false }
        func topCommands() -> [UIButton] {
            descendants(of: w).compactMap { $0 as? UIButton }.filter { ["Tag", LibraryWording.importDocument].contains($0.accessibilityLabel) }
        }
        wait { topCommands().count == 2 }   // la barra di sistema mette dentro i comandi quando si dispone
        let commands = topCommands()
        XCTAssertEqual(commands.count, 2, "Tag e Importa")
        // Nel menu delle finestre strette ogni comando ha il suo nome, e la voce fa la stessa cosa del pulsante.
        let items = (vc.navigationItem.leftBarButtonItems ?? []) + (vc.navigationItem.rightBarButtonItems ?? [])
        XCTAssertGreaterThanOrEqual(items.count, 2)
        XCTAssertEqual(items.map { ($0.menuRepresentation as? UIAction)?.title }, items.map { $0.scaboButton?.accessibilityLabel })
        for button in commands {
            XCTAssertLessThanOrEqual(button.bounds.height, 60, button.accessibilityLabel ?? "")
            let image = try XCTUnwrap(button.imageView)
            XCTAssertTrue(button.bounds.insetBy(dx: 3, dy: 3).contains(image.convert(image.bounds, to: button)), "l'icona sta nella forma: \(button.accessibilityLabel ?? "")")
            XCTAssertTrue(button.showsLargeContentViewer)
            XCTAssertEqual(button.largeContentTitle, button.accessibilityLabel)
        }
    }

    /// Durante un'elaborazione la Home sta sotto un velo: il disegno resta, ma niente si muove. Il velo lo stende e lo toglie la schermata
    /// vera dell'elaborazione.
    func test_home_staysStill_underTheProcessingVeil() throws {
        final class Idle: DocumentProcessing {
            func process(fileURL: URL, sourceName: String, granularityTarget: Int, buildDoctrine: Bool,
                         onProgress: @escaping (DocumentProcessor.Progress) -> Void, completion: @escaping (DocumentProcessor.Outcome) -> Void) {}
            func cancel() {}
        }
        let (w, vc) = try home(store(.standard), size: CGSize(width: 834, height: 1194))
        wait { vc.backdrop.view.decoration.artwork != nil }
        XCTAssertTrue(vc.backdrop.view.isScreenVisible)
        let processing = ProcessingViewController(fileURL: URL(fileURLWithPath: "/prova.pdf"), sourceName: "prova.pdf", processor: Idle(), signalPlayer: SignalPlayerSpy())
        w.rootViewController?.present(processing, animated: false)
        wait { !vc.backdrop.view.isScreenVisible }
        XCTAssertFalse(vc.backdrop.view.isScreenVisible)
        XCTAssertFalse(vc.sectionDivider.isScreenVisible, "anche la decorazione fra le sezioni")
        XCTAssertFalse(vc.backdrop.view.decoration.isBreathing)
        XCTAssertNotNil(vc.backdrop.view.decoration.artwork)
        processing.dismiss(animated: false)
        wait { vc.backdrop.view.isScreenVisible }
        XCTAssertTrue(vc.backdrop.view.isScreenVisible)
        XCTAssertTrue(vc.sectionDivider.isScreenVisible)
    }

    // MARK: - La lettura

    /// Nel lettore non ci sono decorazioni e non si muove niente, nemmeno al livello pieno.
    func test_reading_hasNoDecorations_andNothingMoves() {
        let w = window(prefs: store(.standard, .full), root: reader())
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

    /// Le misure dei tasti della barra sono quelle di prima dell'overhaul, a ogni taglia del testo: da queste dipende su quante righe sta
    /// la barra, e quindi quanto spazio resta al testo. «Indietro» è largo quanto la sua scritta, le icone quanto l'immagine, il selettore
    /// ha otto punti per lato. (Il confronto con la build di prima, a 30 larghezze e 12 taglie, è nel laboratorio del giro.)
    func test_readingBar_buttonsMeasureAsBefore() throws {
        for category in [UIContentSizeCategory.small, .large, .extraExtraExtraLarge, .accessibilityLarge, .accessibilityExtraExtraExtraLarge] {
            let w = window(CGSize(width: 1366, height: 1024), prefs: store(.standard))
            w.traitOverrides.preferredContentSizeCategory = category
            let host = w.rootViewController!.view!
            let bar = ReadingInterfaceBar()
            bar.translatesAutoresizingMaskIntoConstraints = false
            host.addSubview(bar)
            NSLayoutConstraint.activate([bar.topAnchor.constraint(equalTo: host.topAnchor), bar.leadingAnchor.constraint(equalTo: host.leadingAnchor),
                                         bar.trailingAnchor.constraint(equalTo: host.trailingAnchor)])
            for _ in 0..<3 { host.setNeedsLayout(); host.layoutIfNeeded() }
            func wide(_ b: UIButton) -> CGFloat { b.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: .greatestFiniteMagnitude)).width }
            let back = try XCTUnwrap(bar.backButton.titleLabel), selector = try XCTUnwrap(bar.layoutSelectorButton.titleLabel)
            let label = category.rawValue
            XCTAssertEqual(wide(bar.backButton), back.intrinsicContentSize.width, accuracy: 1, label)
            XCTAssertEqual(wide(bar.layoutSelectorButton), selector.intrinsicContentSize.width + 16, accuracy: 1, label)
            // Com'era fatto prima: un pulsante di sistema con la sola immagine, senza margini.
            let plain = UIButton(type: .system)
            plain.setImage(UIImage(systemName: "bookmark"), for: .normal)
            host.addSubview(plain)
            plain.layoutIfNeeded()
            XCTAssertEqual(wide(bar.bookmarksButton), wide(plain), accuracy: 1, label)
        }
    }

    // MARK: - Le Impostazioni

    private func withRestoredPreferences(_ body: (KeyValueStore) throws -> Void) rethrows {
        let prefs = LibraryService.shared.prefs
        let keys = ["@scabopdf/appearance/atmosphere", "@scabopdf/appearance/decorations", "@scabopdf/appearance/buttons", "@scabopdf/appearance/textBrightness",
                    "@scabopdf/reading/appearanceSource", "@scabopdf/reading/preset", "@scabopdf/reading/spacing", "@scabopdf/reading/readingGuide"]
        let before = keys.map { prefs.getItem($0) }
        defer { for (key, value) in zip(keys, before) { prefs.setItem(key, value ?? "") } }
        try body(prefs)
    }

    /// Le domande dell'aspetto stanno subito dopo il tema; ogni riga dice il nome e che cosa fa, e porta «selezionato» una sola volta.
    func test_settings_newQuestions_sayWhatTheyDo() throws {
        try withRestoredPreferences { prefs in
            setStoredAtmosphere(prefs, DEFAULT_ATMOSPHERE)
            applyReadingPreset(prefs, .calma)
            func chosenNow() -> [Int] { AppearanceWording.questions(in: prefs).map { $0.selectedIndex(in: prefs) } }
            let vc = SettingsViewController()
            let w = window(prefs: prefs, root: vc)
            let table = try XCTUnwrap(descendants(of: vc.view).compactMap { $0 as? UITableView }.first)
            XCTAssertEqual(vc.tableView(table, titleForHeaderInSection: 0), "Tema")
            for (n, question) in AppearanceWording.questions(in: prefs).enumerated() {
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
            XCTAssertEqual(chosenNow(), [0, 2, 1, 0])
            // Una scelta vale subito, sulla finestra, e non tocca le altre.
            vc.tableView(table, didSelectRowAt: IndexPath(row: 0, section: 2))
            XCTAssertEqual(chosenNow(), [0, 0, 1, 0])
            XCTAssertEqual(w.traitCollection.scaboAppearance.decorations, .full)
            // L'atmosfera cambia i colori e il disegno, e ciò che si dice delle decorazioni piene; non tocca le altre scelte.
            let electricFull = vc.tableView(table, cellForRowAt: IndexPath(row: 0, section: 2)).accessibilityLabel
            vc.tableView(table, didSelectRowAt: IndexPath(row: 1, section: 1))
            XCTAssertEqual(chosenNow(), [1, 0, 1, 0])
            XCTAssertEqual(w.traitCollection.scaboAppearance.atmosphere, .ambra)
            XCTAssertNotEqual(vc.tableView(table, cellForRowAt: IndexPath(row: 0, section: 2)).accessibilityLabel, electricFull)
            // Scegliere un tema riporta al suo punto di partenza le altre tre, e lascia l'atmosfera.
            let standard = try XCTUnwrap(AppearanceOptions.all.firstIndex { $0.preset == .standard })
            vc.tableView(table, didSelectRowAt: IndexPath(row: standard, section: 0))
            XCTAssertEqual(chosenNow(), [1, 0, 0, 1])
        }
    }

    /// Ogni parte delle Impostazioni ha la sua nota, e le scelte con una spiegazione la mostrano per intero e la dicono: le frasi sono quelle
    /// di ScaboChain (`AppearanceWordingTests` le fissa), qui si guarda che ciascuna stia sotto la sua voce. Anche dopo che le righe si sono
    /// riusate.
    func test_settings_everyExplanation_isUnderItsOwnItem() throws {
        typealias W = ReadingSettingsWording
        try withRestoredPreferences { prefs in
            applyReadingPreset(prefs, .comfort)
            setStoredAccentMode(prefs, .monochrome)
            defer { setStoredAccentMode(prefs, .standard) }
            let vc = SettingsViewController()
            let w = window(prefs: prefs, root: vc)
            let table = try XCTUnwrap(descendants(of: vc.view).compactMap { $0 as? UITableView }.first)
            let themes = AppearanceThemes.all(device: SystemGeneration.deviceName)
            var expected: [(title: String, footer: String, rows: [String: String]?)] = [
                ("Tema", AppearanceThemes.footer, Dictionary(uniqueKeysWithValues: themes.map { ($0.title, $0.subtitle) })),
            ]
            for q in AppearanceWording.questions(in: prefs) {
                expected.append((q.title, q.footer, Dictionary(uniqueKeysWithValues: q.options.map { ($0.name, $0.explanation) })))
            }
            func rows(_ options: [W.Option]) -> [String: String] { Dictionary(uniqueKeysWithValues: options.map { ($0.name, $0.explanation) }) }
            expected += [
                ("Spaziatura del testo", W.spacingFooter, rows(W.spacingOptions.map(\.1))),
                ("Colore e segnali", W.accentFooter, rows(W.accentOptions.map(\.1))),
                ("Guida di lettura", W.readingGuideFooter, nil),
                ("Note (per chi non sente)", W.noteSpokenFooter + " " + W.noteBoxFooter, nil),
                ("Filtri colore di sistema", W.systemFiltersFooter, nil),
                ("Tastiera", W.keyboardFooter, nil),
                (SearchSettingsWording.title, W.searchFooter, nil),
                (W.granularityTitle, W.granularityFooter + " " + W.granularityWhenItApplies + " " + W.granularityFromTheMac, nil),
                ("Pagine del file originale", W.pagesFooter, nil),
                (GuideWording.settingsSection, GuideWording.settingsFooter, nil),
            ]
            let titles = (0..<vc.numberOfSections(in: table)).map { vc.tableView(table, titleForHeaderInSection: $0) ?? "" }
            XCTAssertEqual(Set(titles), Set(expected.map(\.title)))
            XCTAssertEqual(titles.count, expected.count)
            for pass in ["righe nuove", "righe riusate"] {
                for (section, title) in titles.enumerated() {
                    let (_, footer, rows) = try XCTUnwrap(expected.first { $0.title == title })
                    XCTAssertEqual(vc.tableView(table, titleForFooterInSection: section), footer, title)
                    let paths = (0..<vc.tableView(table, numberOfRowsInSection: section)).map { IndexPath(row: $0, section: section) }
                    var chosen = 0
                    for path in paths {
                        table.scrollToRow(at: path, at: .middle, animated: false)
                        table.layoutIfNeeded()
                        let cell = try XCTUnwrap(table.cellForRow(at: path)), config = try XCTUnwrap(cell.contentConfiguration as? UIListContentConfiguration)
                        let name = try XCTUnwrap(config.text)
                        guard let rows else { XCTAssertNil(config.secondaryText, "\(pass), \(title), \(name)"); continue }
                        XCTAssertEqual(config.secondaryText, rows[name], "\(pass), \(title), \(name)")
                        XCTAssertEqual(config.secondaryTextProperties.numberOfLines, 0, "intera, senza puntini")
                        XCTAssertEqual(cell.accessibilityLabel, "\(name). \(rows[name] ?? "?")", "\(pass), \(title)")
                        XCTAssertTrue(cell.accessibilityTraits.contains(.button))
                        XCTAssertNil(cell.accessoryView, "nessun interruttore")
                        XCTAssertEqual(cell.accessoryType == .checkmark, cell.accessibilityTraits.contains(.selected), "\(pass), \(title), \(name)")
                        chosen += cell.accessibilityTraits.contains(.selected) ? 1 : 0
                    }
                    if rows != nil { XCTAssertEqual(chosen, 1, "\(pass), \(title): una scelta sola") }
                }
            }
            // Le due voci che adesso hanno la spiegazione si scelgono come prima.
            let spacing = try XCTUnwrap(titles.firstIndex(of: "Spaziatura del testo")), colour = try XCTUnwrap(titles.firstIndex(of: "Colore e segnali"))
            vc.tableView(table, didSelectRowAt: IndexPath(row: 3, section: spacing))
            XCTAssertEqual(getStoredSpacingProfile(prefs), .generous)
            vc.tableView(table, didSelectRowAt: IndexPath(row: 0, section: colour))
            XCTAssertEqual(getStoredAccentMode(prefs), .standard)
            w.isHidden = true
        }
    }

    // MARK: - Le altre schermate (terza tappa)

    /// Le schermate che non sono la Home hanno un fondo sobrio: al più discreto, quindi fermo, anche con le decorazioni piene; niente con
    /// «Nessuna». Sta dietro a tutto, non si tocca, e le scritte delle intestazioni e dei piè di sezione hanno la loro zona calma.
    func test_otherScreens_haveASoberBackdrop() throws {
        for (decorations, expected) in [(DecorationLevel.full, DecorationLevel.discrete), (.discrete, .discrete), (.none, .none)] {
            let vc = SettingsViewController()
            let w = window(prefs: store(.standard, decorations, atmosphere: .acido), root: vc)
            if expected == .none {
                // Con «Nessuna» il disegno non c'è proprio (`DecorationView.show` lo toglie). Il disegno arriva da un'altra coda: si aspetta
                // più di quanto ci metterebbe, perché un fondo disegnato per sbaglio abbia il tempo di comparire.
                w.layoutIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(1.5))
                XCTAssertTrue(vc.backdrop.view.decoration.artwork?.isEmpty ?? true)
            } else {
                wait { vc.backdrop.view.decoration.artwork != nil }
                let artwork = try XCTUnwrap(vc.backdrop.view.decoration.artwork, "\(decorations)")
                XCTAssertEqual(artwork.request.level, expected, "\(decorations)")
                XCTAssertEqual(artwork.request.atmosphere, .acido)
                XCTAssertFalse(artwork.isEmpty, "\(decorations)")
            }
            XCTAssertFalse(vc.backdrop.view.motionState.moves, "il fondo sobrio non si muove")
            XCTAssertTrue(vc.view.subviews.first === vc.backdrop.view, "dietro a tutto")
            XCTAssertFalse(vc.backdrop.view.isUserInteractionEnabled)
            let table = try XCTUnwrap(descendants(of: vc.view).compactMap { $0 as? ScaboTableView }.first)
            XCTAssertTrue(table.calmsSectionTexts)
            w.layoutIfNeeded()
            let headers = table.subviews.compactMap { $0 as? UITableViewHeaderFooterView }
            XCTAssertFalse(headers.isEmpty)
            XCTAssertTrue(headers.allSatisfy { $0.backgroundConfiguration?.customView is CalmBandView }, "\(decorations)")
            // Dove stanno le zone: intorno a ogni scritta, e sfumano dalla parte delle righe (sotto per le intestazioni, sopra per i piè).
            func checkZones(_ note: String) {
                var looked = 0
                for section in 0..<table.numberOfSections {
                    for (view, isFooter) in [(table.headerView(forSection: section), false), (table.footerView(forSection: section), true)] {
                        guard let h = view, let band = h.backgroundConfiguration?.customView as? CalmBandView else { continue }
                        band.layoutIfNeeded()
                        XCTAssertEqual(band.rowsAbove, isFooter, "\(note): sezione \(section)")
                        XCTAssertEqual(band.zones.count, band.around.count)
                        for (zone, part) in zip(band.zones, band.around) {
                            looked += 1
                            let text = (part as? UILabel).map { $0.textRect(forBounds: $0.bounds, limitedToNumberOfLines: 0) } ?? part.bounds
                            XCTAssertTrue(zone.insetBy(dx: -0.5, dy: -0.5).contains(band.convert(text, from: part)), "\(note): sezione \(section)")
                        }
                    }
                }
                XCTAssertGreaterThanOrEqual(looked, 3, "\(note): intestazioni e piè guardati")
            }
            checkZones("\(decorations)")
            // Un'intestazione riusata con un titolo più lungo: la zona si rifà della misura nuova.
            let header = try XCTUnwrap(table.headerView(forSection: 1))
            let label = try XCTUnwrap(descendants(of: header).compactMap { $0 as? UILabel }.first { !($0.text ?? "").isEmpty })
            label.text = (label.text ?? "") + " con un titolo molto più lungo di prima"
            header.setNeedsLayout()
            table.setNeedsLayout()
            table.layoutIfNeeded()
            checkZones("\(decorations), titolo cambiato")
            w.isHidden = true
        }
    }

    /// Tutte le schermate col fondo sobrio, una per una e dentro una barra di navigazione, come nell'app: il fondo c'è, sta fermo, e ogni
    /// scritta o comando che sta sulla pagina, fuori dalle righe, è in una zona calma (delle intestazioni, dei piè o della schermata).
    func test_everySoberScreen_hasTheBackdrop_andCalmAroundWhatIsOnThePage() throws {
        let service = LibraryService.shared, prefs = store(.standard, .full, atmosphere: .acido)
        let workspace = service.store.createWorkspace(name: "Prova delle schermate")
        defer { service.store.deleteWorkspace(id: workspace.id) }
        let tagged = LibraryStore(persistence: InMemoryLibraryPersistence()), empty = LibraryStore(persistence: InMemoryLibraryPersistence())
        let tag = try XCTUnwrap(tagged.createTag(name: "Prova delle schermate"))
        for t in empty.tags() { empty.deleteTag(id: t.id) }   // una libreria nuova nasce coi tag predefiniti
        let screens: [(name: String, make: () -> UIViewController)] = [
            ("Impostazioni", { SettingsViewController() }),
            ("Ricerca", { SearchViewController() }),
            ("Segnalibri per tag", { GlobalBookmarksViewController(store: tagged, initialTagIds: [tag.id]) }),
            ("Tag, senza tag", { TagsScreenViewController(store: empty) }),   // la scritta in mezzo alla pagina; coi tag ci sono solo righe
            ("Contenitore", { ContainerViewController(ref: .workspace(workspace.id)) }),
            ("Primo avvio", { FirstOpenThemeChooserViewController(prefs: prefs, onComplete: {}) }),
            ("Comandi da tastiera", { KeyboardCommandsViewController() }),
            ("Ricerca nel libro", { SearchSettingsViewController(store: prefs) }),
            ("Lettura migliore", { ReprocessListViewController() }),
            ("Letture dal Mac", { ReceivedListViewController() }),
        ]
        for (name, make) in screens {
            let screen = make()
            let navigation = UINavigationController(rootViewController: screen)
            let w = window(prefs: prefs, root: navigation)
            let backdrop = try XCTUnwrap(screen.view.subviews.first as? DecorationView, "\(name): il fondo, dietro a tutto")
            let table = try XCTUnwrap(descendants(of: screen.view).compactMap { $0 as? ScaboTableView }.first, name)
            XCTAssertTrue(table.calmsSectionTexts, name)
            if ["Lettura migliore", "Letture dal Mac"].contains(name) {
                XCTAssertEqual(table.layoutMargins.left, screen.view.layoutMargins.left, "\(name): i margini di sempre, quelli della pagina")
            }
            func onThePage(_ view: UIView) -> [UIView] {
                if view is UITableViewCell || view is DecorationView || view.isHidden || view.alpha == 0 { return [] }
                if let label = view as? UILabel { return (label.text ?? "").isEmpty ? [] : [label] }
                return view is UIControl ? [view] : view.subviews.flatMap(onThePage)
            }
            /// Quanto c'è da guardare, e che cosa sta sulla pagina senza zona calma.
            func look() -> (words: Int, uncalm: [String]) {
                w.layoutIfNeeded()
                let calm = backdrop.decoration.artwork?.request.calm ?? []
                var words = 0, uncalm: [String] = []
                for word in onThePage(screen.view) {
                    let used = (word as? UILabel).map { $0.textRect(forBounds: $0.bounds, limitedToNumberOfLines: 0) } ?? word.bounds
                    let place = word.convert(used, to: screen.view)
                    guard screen.view.bounds.intersects(place) else { continue }
                    words += 1
                    var section = word.superview
                    while let s = section, !(s is UITableViewHeaderFooterView) { section = s.superview }
                    let isCalm: Bool
                    if let band = (section as? UITableViewHeaderFooterView)?.backgroundConfiguration?.customView as? CalmBandView {
                        isCalm = band.zones.contains { $0.insetBy(dx: -0.5, dy: -0.5).contains(band.convert(used, from: word)) }
                    } else {
                        isCalm = calm.contains { $0.insetBy(dx: -0.5, dy: -0.5).contains(place) }
                    }
                    if !isCalm { uncalm.append("\((word as? UILabel)?.text ?? word.accessibilityLabel ?? "\(type(of: word))") \(place)") }
                }
                return (words, uncalm)
            }
            wait { backdrop.decoration.artwork != nil && look().uncalm.isEmpty }
            let artwork = try XCTUnwrap(backdrop.decoration.artwork, "\(name): il disegno")
            XCTAssertEqual(artwork.request.level, .discrete, name)
            XCTAssertEqual(artwork.request.atmosphere, .acido, name)
            XCTAssertFalse(artwork.isEmpty, name)
            let (words, uncalm) = look()
            XCTAssertGreaterThan(words, 0, "\(name): qualcosa sulla pagina c'è")
            XCTAssertEqual(uncalm, [], name)
            let bar = navigation.navigationBar.convert(navigation.navigationBar.bounds, to: screen.view)
            XCTAssertTrue(artwork.request.calm.contains { $0.minY <= max(0, bar.minY) && $0.maxY >= bar.maxY - 0.5 && $0.width >= bar.width - 0.5 }, "\(name): sotto la barra")
            XCTAssertTrue(backdrop.isScreenVisible, "\(name): sa di vedersi")
            XCTAssertFalse(backdrop.motionState.moves, "\(name): sta fermo")
            XCTAssertFalse(backdrop.isUserInteractionEnabled, name)
            XCTAssertFalse(backdrop.isAccessibilityElement, name)
            XCTAssertTrue(backdrop.accessibilityElementsHidden, name)
            w.isHidden = true
        }
    }

    /// Il fondo sobrio sotto un titolo grande (come al primo avvio) sta fermo: la zona calma in cima resta quella della barra a riposo, col
    /// titolo aperto, quando la lista scorre e il titolo si richiude, e quando la lista si tira giù oltre la cima e la barra si stira (terza e
    /// quarta passata di revisione). A ogni rotazione si rimisura.
    func test_soberBackdrop_underALargeTitle_staysStill() throws {
        final class Screen: UIViewController, UITableViewDataSource {
            let table = ScaboTableView(frame: .zero, style: .insetGrouped)
            var backdrop: ScreenBackdrop!
            override func viewDidLoad() {
                super.viewDidLoad()
                title = "Scegli il tema"
                table.dataSource = self
                table.register(UITableViewCell.self, forCellReuseIdentifier: "riga")
                table.translatesAutoresizingMaskIntoConstraints = false
                view.addSubview(table)
                NSLayoutConstraint.activate([
                    table.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
                    table.leadingAnchor.constraint(equalTo: view.leadingAnchor),
                    table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
                    table.bottomAnchor.constraint(equalTo: view.bottomAnchor),
                ])
                backdrop = ScreenBackdrop(owner: self, behind: table, sober: true)
            }
            func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { 60 }
            func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
                let cell = tableView.dequeueReusableCell(withIdentifier: "riga", for: indexPath)
                cell.textLabel?.text = "Riga \(indexPath.row)"
                return cell
            }
        }
        let screen = Screen()
        let navigation = UINavigationController(rootViewController: screen)
        navigation.navigationBar.prefersLargeTitles = true
        let w = window(prefs: store(.standard, .full, atmosphere: .acido), root: navigation)
        w.layoutIfNeeded()
        func top() -> CGFloat { screen.backdrop.calmZones().first?.maxY ?? -1 }
        func barBottom() -> CGFloat { navigation.navigationBar.convert(navigation.navigationBar.bounds, to: screen.view).maxY }
        let atRest = top()
        XCTAssertEqual(atRest, barBottom(), accuracy: 0.5, "a riposo la zona è la barra")
        let rest = screen.table.contentOffset
        // Sposta la lista e impagina. Restituisce dove comincia il disegno subito dopo lo spostamento, prima dell'impaginazione: una tirata
        // oltre la cima fatta da programma, all'impaginazione, UIKit la trasforma nella barra aperta e rimette la lista in cima (misurato).
        @discardableResult func move(to y: CGFloat) -> CGFloat {
            screen.table.setContentOffset(CGPoint(x: 0, y: y), animated: false)
            let first = (screen.table.contentOffset.y, screen.table.adjustedContentInset.top, screen.backdrop.visibleFromY)
            defer {
                let table = screen.table
                XCTContext.runActivity(named: "verso \(y): subito \(first), dopo (\(table.contentOffset.y), \(table.adjustedContentInset.top), \(screen.backdrop.visibleFromY)), barra \(barBottom())") { _ in }
            }
            navigation.view.setNeedsLayout()
            w.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.2))
            return first.2
        }
        move(to: rest.y + 600)
        XCTContext.runActivity(named: "barra dopo lo scorrimento: \(barBottom()), a riposo: \(atRest)") { _ in }
        XCTAssertLessThan(barBottom(), atRest - 20, "la prova vale: il titolo grande si è richiuso")
        XCTAssertEqual(top(), atRest, accuracy: 0.5, "la lista scorre, il titolo si richiude: la zona resta")
        XCTAssertEqual(screen.backdrop.visibleFromY, 0, "nessuna maschera scorrendo")
        // La lista tirata giù oltre la cima: il titolo scende, la zona misurata resta, e il disegno, fermo, si nasconde fin sotto il titolo
        // spostato (la barra stirata non si riproduce spostando la lista da programma: si prova la maschera, che segue lo spostamento).
        let pulled = move(to: rest.y - 200)
        XCTAssertEqual(pulled, atRest + 200 + DecorationRequest.calmMargin, accuracy: 1, "il disegno comincia sotto il titolo spostato")
        XCTAssertEqual(top(), atRest, accuracy: 0.5, "dopo la tirata: la zona di prima")
        XCTAssertEqual(screen.backdrop.visibleFromY, 0, "la lista torna in cima: la maschera se ne va")
        move(to: rest.y)
        XCTAssertEqual(top(), atRest, accuracy: 0.5, "di nuovo a riposo: la zona di prima")
        // Una rotazione con la lista scorsa: finché la lista non torna in cima resta la misura di prima, non quella della barra richiusa.
        move(to: rest.y + 600)
        w.frame = CGRect(x: 0, y: 0, width: 1194, height: 834)
        w.layoutIfNeeded()
        move(to: screen.table.contentOffset.y)
        XCTAssertLessThan(barBottom(), atRest - 20, "la barra è ancora richiusa")
        XCTAssertEqual(top(), atRest, accuracy: 0.5, "dopo la rotazione, con la lista scorsa, la zona non salta")
        // Di nuovo in cima col titolo aperto (da programma lo apre solo una tirata: vedi sopra), nella misura nuova.
        move(to: -screen.table.adjustedContentInset.top - 200)
        XCTAssertGreaterThan(barBottom(), atRest - 20, "il titolo è di nuovo aperto")
        XCTAssertEqual(top(), barBottom(), accuracy: 0.5, "in cima si rimisura")
        w.isHidden = true
    }

    /// I nomi delle opzioni stanno nell'ordine dei casi di ScaboCore. (Le frasi intere, uguali a quelle di prima: `AppearanceWordingTests`.)
    func test_wording_matchesTheCases() {
        let prefs = InMemoryKeyValueStore()
        func names(_ axis: AppearanceWording.Axis) -> [String] { AppearanceWording.question(axis, in: prefs).options.map(\.name) }
        XCTAssertEqual(names(.atmosphere), ["Elettrico", "Ambra", "Acido"])
        XCTAssertEqual(Atmosphere.allCases, [.elettrico, .ambra, .acido])
        XCTAssertEqual(names(.decorations), ["Piene", "Discrete", "Nessuna"])
        XCTAssertEqual(DecorationLevel.allCases, [.full, .discrete, .none])
        XCTAssertEqual(names(.buttons), ["Pieni", "Solo contorno"])
        XCTAssertEqual(ButtonFill.allCases, [.filled, .outlined])
        XCTAssertEqual(names(.brightness), ["Attenuata", "Equilibrata", "Massima"])
        XCTAssertEqual(TextBrightness.allCases, [.soft, .balanced, .maximum])
    }
}
