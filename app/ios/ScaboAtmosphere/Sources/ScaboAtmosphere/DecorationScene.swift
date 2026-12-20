//
//  DecorationScene.swift
//  ScaboAtmosphere — la scena di una decorazione: tratti, aloni e pezzi, descritti e non ancora disegnati. Ogni atmosfera ha la sua
//  (`ElectricScene`); la resa e il respiro sono comuni.
//

import CoreGraphics
import Foundation
import ScaboCore

/// Un numero a caso, sempre lo stesso a parità di seme (SplitMix64): la stessa schermata ha la stessa decorazione ogni volta.
struct SeededRandom: RandomNumberGenerator {
    private var state: UInt64
    init(_ seed: UInt64) { state = seed }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func unit() -> CGFloat { CGFloat(Double(next() >> 11) / Double(1 << 53)) }
    mutating func range(_ lo: CGFloat, _ hi: CGFloat) -> CGFloat { lo + (hi - lo) * unit() }
}

/// Un tratto: un percorso, uno spessore, il tono (indice nella scala delle decorazioni) e quanto si vede.
struct SparkStroke {
    var path: CGPath
    var width: CGFloat
    var tone: Int
    var alpha: CGFloat
}

/// Un pezzo della scena, che diventa un livello a sé. `rest` si vede sempre; `light` è la parte che respira.
struct DecorationPiece {
    enum Role { case field, arc }
    var role: Role
    var frame: CGRect
    var rest: [SparkStroke]
    var light: [SparkStroke]
    /// L'ordine lungo la catena: il respiro passa da un pezzo al seguente.
    var order: Int
}

/// Un alone d'angolo: una sfumatura radiale larga e tenue.
struct DecorationAura {
    var center: CGPoint
    var radius: CGFloat
    var tone: Int
    var alpha: CGFloat
}

/// La scena intera.
struct DecorationDrawing {
    var size: CGSize
    var pieces: [DecorationPiece]
    var auras: [DecorationAura]
    /// Le zone senza decorazioni, già allargate del margine: lì non resta nemmeno un punto disegnato.
    var calm: [CGRect]
}

/// Dove sta la decorazione.
public enum DecorationPlace: Hashable, Sendable {
    /// Il fondo di una schermata. `sideMargin` è lo spazio libero ai lati del contenuto.
    case backdrop(sideMargin: CGFloat)
    /// Una riga fra due sezioni.
    case divider
}

/// I dati con cui si calcola e si disegna una decorazione. Un valore confrontabile: se non cambia, non si ridisegna.
public struct DecorationRequest: Hashable, Sendable {
    public var place: DecorationPlace
    public var size: CGSize
    /// Le cornici delle scritte e dei comandi, nelle coordinate della vista: la decorazione le evita con un margine.
    public var calm: [CGRect]
    public var atmosphere: Atmosphere
    public var level: DecorationLevel
    public var glow: Bool
    public var sparks: [String]
    /// Il fondo della schermata: con lui si coprono gli aloni nelle zone calme.
    public var page: String
    public var isDark: Bool
    /// Pixel per punto. Si ferma a 2: oltre, le scintille non guadagnano niente e la memoria più che raddoppia.
    public var scale: CGFloat

    public init(place: DecorationPlace, size: CGSize, calm: [CGRect], appearance: ResolvedAppearance, scale: CGFloat) {
        self.place = place
        self.size = CGSize(width: size.width.rounded(), height: size.height.rounded())
        self.calm = calm.map(\.integral)
        atmosphere = appearance.atmosphere
        level = appearance.decorations
        glow = appearance.decorationGlow
        sparks = appearance.palette.sparks
        page = appearance.palette.page
        isDark = appearance.isDark
        self.scale = min(2, max(1, scale))
    }

    /// Il margine calmo intorno a ogni scritta e a ogni comando, in punti.
    public static let calmMargin: CGFloat = 12

    /// Le zone calme come si stendono sopra gli aloni: ciascuna col suo margine, e quelle larghe che si toccano (i comandi in alto e la
    /// riga del titolo) in una sola, larga quanto la schermata: altrimenti l'alone affiorerebbe in mezzo.
    var veils: [CGRect] {
        var wide: CGRect?
        var rest: [CGRect] = []
        for zone in calm.map({ $0.insetBy(dx: -Self.calmMargin, dy: -Self.calmMargin) }).sorted(by: { $0.minY < $1.minY }) {
            guard zone.width > size.width * 0.8 else { rest.append(zone); continue }
            let full = CGRect(x: -Self.calmMargin, y: zone.minY, width: size.width + 2 * Self.calmMargin, height: zone.height)
            if let open = wide, full.minY <= open.maxY { wide = open.union(full) } else {
                if let open = wide { rest.append(open) }
                wide = full
            }
        }
        if let wide { rest.append(wide) }
        return rest
    }

    func drawing() -> DecorationDrawing {
        guard level != .none, size.width > 40, size.height > 8 else {
            return DecorationDrawing(size: size, pieces: [], auras: [], calm: [])
        }
        switch atmosphere {
        case .elettrico: return ElectricScene(request: self).drawing()
        }
    }
}
