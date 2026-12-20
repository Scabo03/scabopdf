//
//  ScaboAppearance.swift
//  ScaboApp — l'aspetto dell'app portato a TUTTE le viste (decisione 48).
//
//  Un tratto su misura (`ScaboAppearanceTrait`) sta sulla finestra e porta l'aspetto risolto di ScaboCore (tavolozza, decorazioni,
//  pulsanti). I colori dell'app (`UIColor.scaboPage`, `.scaboText`…) sono colori dinamici che leggono quel tratto: quando cambia una
//  scelta nelle Impostazioni o un'impostazione del sistema, si cambia il tratto e tutto si ridisegna da sé, senza ricaricare niente e
//  quindi senza muovere il fuoco di VoiceOver.
//
//  Fuori da una finestra dell'app (le prove d'unità, una vista non ancora montata) vale l'aspetto di partenza, chiaro o scuro
//  secondo il sistema.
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

extension UITraitCollection {
    /// L'aspetto dell'app in questo punto dell'albero delle viste.
    var scaboAppearance: ResolvedAppearance {
        self[ScaboAppearanceTrait.self] ?? (userInterfaceStyle == .dark ? Self.startingDark : Self.startingLight)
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
    static let scaboDestructive = scabo { $0.destructive }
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
