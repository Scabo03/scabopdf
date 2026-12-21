//
//  TavolozzaVista.swift
//  ScaboMacKit — la tavolozza dell'atmosfera nelle viste SwiftUI del Mac, «Modelli e officina» (terza tappa dell'overhaul grafico, 22 dicembre
//  2026; decisione 48).
//
//  Chi ospita le viste mette nell'ambiente la tavolozza risolta (tema, atmosfera, impostazioni di macOS); le viste ne prendono il fondo dei
//  riquadri. Le scritte restano coi colori di sistema, che seguono già il chiaro e lo scuro del tema: le pagine della tavolozza hanno
//  luminanze vicine a quelle delle finestre di sistema, quindi le scritte si staccano quanto in una finestra qualunque (lo stesso principio di
//  `AspettoMac.vesti`). Senza tavolozza (le prove delle viste da sole) tutto resta com'era: i colori di sistema.
//

import ScaboCore
import SwiftUI

/// La tavolozza dell'atmosfera nell'ambiente di SwiftUI; `nil` = i colori di sistema.
public struct TavolozzaScaboKey: EnvironmentKey {
    public static let defaultValue: InterfacePalette? = nil
}

public extension EnvironmentValues {
    var tavolozzaScabo: InterfacePalette? {
        get { self[TavolozzaScaboKey.self] }
        set { self[TavolozzaScaboKey.self] = newValue }
    }
}

public extension Color {
    /// Un colore della tavolozza (`#RRGGBB`, sRGB).
    init(scaboHex hex: String) {
        let s = hex.hasPrefix("#") ? String(hex.dropFirst()) : hex
        let v = UInt32(s, radix: 16) ?? 0
        self.init(.sRGB, red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255, opacity: 1)
    }
}

/// Il fondo di un riquadro: quello della tavolozza, o quello di sistema dei controlli.
struct SfondoRiquadro: ViewModifier {
    @Environment(\.tavolozzaScabo) private var tavolozza

    func body(content: Content) -> some View {
        content.background(tavolozza.map { Color(scaboHex: $0.card) } ?? Color(nsColor: .controlBackgroundColor))
    }
}

extension View {
    /// Il fondo di un riquadro, nella tavolozza dell'atmosfera se c'è.
    func sfondoRiquadro() -> some View { modifier(SfondoRiquadro()) }
}
