//
//  ScaboAppearance.swift
//  ScaboApp — l'aspetto dell'app portato a TUTTE le viste (decisione 48).
//
//  Un tratto su misura (`ScaboAppearanceTrait`) sta sulla finestra e porta l'aspetto risolto di ScaboCore (tavolozza, decorazioni,
//  pulsanti). I colori dell'app (`UIColor.scaboPage`, `.scaboText`…) sono colori dinamici che leggono quel tratto: quando cambia una
//  scelta nelle Impostazioni o un'impostazione del sistema, si cambia il tratto e tutto si ridisegna da sé, senza ricaricare le altre
//  schermate. (Le Impostazioni, dove si sceglie, ricaricano la sezione della scelta per spostare la spunta, come prima.)
//
//  Dove il tratto non arriva (una vista non ancora montata, un colore risolto da fuori) vale l'ultimo aspetto messo sulla finestra; prima
//  di ogni finestra, quello di partenza, chiaro o scuro secondo il sistema.
//

import ScaboAtmosphere
import ScaboChain
import ScaboCore
import UIKit

struct ScaboAppearanceTrait: UITraitDefinition {
    static let defaultValue: ResolvedAppearance? = nil
    /// I colori dinamici dipendono da questo tratto: UIKit li ricalcola quando cambia.
    static let affectsColorAppearance = true
    static let name = "aspetto di ScaboPDF"
    static let identifier = "com.scabo.scabopdf.aspetto"
}

/// L'ultimo aspetto messo sulla finestra dell'app. Serve dove il tratto non arriva: chi risolve un colore con tratti suoi (l'audit di
/// accessibilità, una finestra di sistema sopra la nostra) vedrebbe altrimenti l'aspetto di partenza del sistema, non quello scelto.
enum LatestAppearance {
    private static let lock = NSLock()
    nonisolated(unsafe) private static var stored: ResolvedAppearance?
    static var value: ResolvedAppearance? {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

extension UITraitCollection {
    /// L'aspetto dell'app in questo punto dell'albero delle viste.
    var scaboAppearance: ResolvedAppearance {
        self[ScaboAppearanceTrait.self] ?? LatestAppearance.value ?? (userInterfaceStyle == .dark ? Self.startingDark : Self.startingLight)
    }

    private static let startingDark = resolvedAppearance(InMemoryKeyValueStore(), traits: SystemAppearanceTraits(isDark: true))
    private static let startingLight = resolvedAppearance(InMemoryKeyValueStore(), traits: SystemAppearanceTraits(isDark: false))
}

extension UIColor {
    private static func scabo(_ key: @escaping @Sendable (InterfacePalette) -> String) -> UIColor {
        UIColor { UIColor.fromHex(key($0.scaboAppearance.palette)) }
    }

    static let scaboPage = scabo { $0.page }
    static let scaboCard = scabo { $0.card }
    static let scaboRaised = scabo { $0.raised }
    static let scaboSeparator = scabo { $0.separator }
    static let scaboControlBorder = scabo { $0.controlBorder }
    static let scaboText = scabo { $0.text }
    static let scaboTextSecondary = scabo { $0.textSecondary }
    static let scaboAccent = scabo { $0.accent }
    static let scaboFill = scabo { $0.fill }
    static let scaboOnFill = scabo { $0.onFill }
    static let scaboFocus = scabo { $0.focus }
    static let scaboSwitchOn = scabo { $0.switchOn }
}

/// Tiene l'aspetto della finestra in pari con le scelte e col sistema. Vive nel delegato della scena, una per finestra.
@MainActor
final class AppearanceKeeper {
    private weak var window: UIWindow?
    private let prefs: KeyValueStore
    private var observers: [NSObjectProtocol] = []

    init(window: UIWindow, prefs: KeyValueStore) {
        self.window = window
        self.prefs = prefs
        // Le impostazioni del sistema che cambiano colori o forme.
        for name in readingAppearanceTraitNotifications + [
            UIAccessibility.reduceTransparencyStatusDidChangeNotification, UIAccessibility.buttonShapesEnabledStatusDidChangeNotification,
        ] {
            observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated { self?.apply() }
            })
        }
        // Il chiaro e lo scuro del sistema («Segui il sistema»).
        window.registerForTraitChanges([UITraitUserInterfaceStyle.self]) { [weak self] (_: UIWindow, _: UITraitCollection) in self?.apply() }
        apply()
    }

    deinit { observers.forEach(NotificationCenter.default.removeObserver(_:)) }

    func apply() { ReadingAppearance.applyToWindow(window, prefs: prefs) }
}
