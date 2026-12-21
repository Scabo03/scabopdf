//
//  TavolozzaVista.swift
//  ScaboMacKit — la tavolozza dell'atmosfera nelle viste SwiftUI del Mac, «Modelli e officina» (terza tappa dell'overhaul grafico, 22 dicembre
//  2026; decisione 51).
//
//  Chi ospita le viste mette nell'ambiente le due tavolozze risolte (tema, atmosfera, impostazioni di macOS), quella per il chiaro e quella per
//  lo scuro; le viste ne prendono il fondo della pagina e dei riquadri, e scelgono quale col `colorScheme` che SwiftUI dà loro. Così il fondo
//  cambia insieme alle scritte, che restano coi colori di sistema e seguono da sole il chiaro e lo scuro: nessun avviso può arrivare tardi e
//  lasciare una scritta scura su un fondo scuro (prima passata di revisione). Le pagine della tavolozza hanno luminanze vicine a quelle delle
//  finestre di sistema, quindi le scritte si staccano quanto in una finestra qualunque (lo stesso principio di `AspettoMac.vesti`). Senza
//  tavolozze (le prove delle viste da sole) tutto resta com'era: i colori di sistema.
//

import ScaboCore
import SwiftUI

/// Le due tavolozze dell'aspetto di adesso: quella che vale col chiaro e quella che vale con lo scuro. Con un tema dell'app sono la stessa.
public struct TavolozzeScabo: Equatable, Sendable {
    public var chiara: InterfacePalette
    public var scura: InterfacePalette

    public init(chiara: InterfacePalette, scura: InterfacePalette) {
        self.chiara = chiara
        self.scura = scura
    }

    public func per(_ schema: ColorScheme) -> InterfacePalette { schema == .dark ? scura : chiara }
}

/// Le tavolozze dell'atmosfera nell'ambiente di SwiftUI; `nil` = i colori di sistema.
public struct TavolozzeScaboKey: EnvironmentKey {
    public static let defaultValue: TavolozzeScabo? = nil
}

public extension EnvironmentValues {
    var tavolozzeScabo: TavolozzeScabo? {
        get { self[TavolozzeScaboKey.self] }
        set { self[TavolozzeScaboKey.self] = newValue }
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

/// Il fondo di un riquadro, o della pagina: quello della tavolozza che vale adesso, o quello di sistema.
struct SfondoScabo: ViewModifier {
    let pagina: Bool
    @Environment(\.tavolozzeScabo) private var tavolozze
    @Environment(\.colorScheme) private var schema

    func body(content: Content) -> some View {
        let sistema = pagina ? Color.clear : Color(nsColor: .controlBackgroundColor)
        return content.background(tavolozze.map { t in Color(scaboHex: pagina ? t.per(schema).page : t.per(schema).card) } ?? sistema)
    }
}

public extension View {
    /// Il fondo di un riquadro, nella tavolozza dell'atmosfera se c'è.
    func sfondoRiquadro() -> some View { modifier(SfondoScabo(pagina: false)) }
    /// Il fondo della pagina, nella tavolozza dell'atmosfera se c'è; senza, trasparente (resta quello della finestra).
    func sfondoPagina() -> some View { modifier(SfondoScabo(pagina: true)) }
}
