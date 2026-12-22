//
//  DecorationScene.swift
//  ScaboAtmosphere — la scena di una decorazione: tratti, veli, aloni e pezzi, descritti e non ancora disegnati. Ogni atmosfera ha la sua
//  (`ElectricScene`, `AmberScene`, `AcidScene`); la resa e il motore del respiro sono comuni.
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

/// Un tratto: un percorso, uno spessore, il tono (indice nella scala delle decorazioni) e quanto si vede. Con `width` a zero il percorso
/// si riempie invece di tracciarsi.
struct SparkStroke {
    var path: CGPath
    var width: CGFloat
    var tone: Int
    var alpha: CGFloat
    /// Un secondo tono verso cui sfumare, e quanto (0 = solo `tone`). I nastri dell'Ambra passano così da un colore all'altro.
    var towards: Int?
    var blend: CGFloat = 0
    /// Il colore che cambia lungo la strada, senza gradini.
    var sweep: Sweep?
    /// Un chiarore trasparente: nei pezzi col ritaglio finisce sul taglio esatto. Sta prima dei tratti pieni.
    var veil = false

    /// Dal tono `tone`, con l'opacità `alpha`, in `from`, a `towards`, con `endAlpha`, in `to`. Un tratto così si dipinge tutto insieme: dove
    /// torna su sé stesso non raddoppia, e ha i capi dritti, così il pezzo che segue comincia dove finisce lui.
    struct Sweep { var from: CGPoint; var to: CGPoint; var endAlpha: CGFloat }
}

/// Una colonna di luce di un velo d'aurora: un rettangolo stretto che sfuma in alto e si spegne in basso.
struct AuroraColumn {
    var rect: CGRect
    var tone: Int
    var towards: Int
    var blend: CGFloat
    /// L'opacità nel punto più acceso della colonna.
    var alpha: CGFloat
    /// Quanto si sposta di lato la colonna salendo, per ogni punto d'altezza: zero è dritta (l'aurora dell'Ambra), meno di zero pende verso
    /// sinistra (i raggi dell'Acido). `rect` è la colonna dritta: il piede resta lì, la cima si sposta di `lean * rect.height`.
    var lean: CGFloat = 0

    /// La zona che la colonna occupa davvero.
    var bounds: CGRect { lean == 0 ? rect : rect.union(rect.offsetBy(dx: lean * rect.height, dy: 0)) }

    /// Il contorno: il rettangolo, o un parallelogramma se pende.
    var outline: CGPath {
        guard lean != 0 else { return CGPath(rect: rect, transform: nil) }
        let shift = lean * rect.height, path = CGMutablePath()
        path.addLines(between: [CGPoint(x: rect.minX + shift, y: rect.minY), CGPoint(x: rect.maxX + shift, y: rect.minY),
                                CGPoint(x: rect.maxX, y: rect.maxY), CGPoint(x: rect.minX, y: rect.maxY)])
        path.closeSubpath()
        return path
    }

    /// Dove sta un punto nella colonna, da 0 in cima a 1 al piede; `nil` se ne è fuori. Come `CGRect.contains`, il bordo di destra e quello
    /// in basso sono fuori: un punto sul confine fra due colonne vicine sta in una sola.
    func depth(of p: CGPoint) -> CGFloat? {
        guard rect.height > 0, p.y >= rect.minY, p.y < rect.maxY else { return nil }
        let shift = lean * (rect.maxY - p.y)
        guard p.x >= rect.minX + shift, p.x < rect.maxX + shift else { return nil }
        return (p.y - rect.minY) / rect.height
    }

    /// Il punto sull'asse della colonna a `depth` (0 in cima, 1 al piede).
    func point(atDepth depth: CGFloat) -> CGPoint {
        let y = rect.minY + rect.height * depth
        return CGPoint(x: rect.midX + lean * (rect.maxY - y), y: y)
    }
}

/// Un pezzo della scena, che diventa un livello a sé. `rest` si vede sempre; `light` è la parte che respira.
struct DecorationPiece {
    /// `curtain` è un velo d'aurora: sta sotto a tutto il resto, respira per conto suo e si disegna a un pixel per punto, perché è
    /// tutto sfumature. `under` è come `arc`, ma passa sotto agli altri, col suo riflesso.
    enum Role { case field, arc, under, curtain }
    /// Dove la parte che respira si spegne: quello che precede `from` sparisce, e torna intero in `to`. Così due pezzi vicini, che
    /// respirano uno dopo l'altro, si passano la luce senza un gradino.
    struct Fade { var from: CGPoint; var to: CGPoint }
    var role: Role
    var frame: CGRect
    var rest: [SparkStroke]
    var light: [SparkStroke]
    /// L'ordine lungo la catena: il respiro passa da un pezzo al seguente.
    var order: Int
    /// Solo per i veli d'aurora.
    var columns: [AuroraColumn] = []
    var fades: [Fade] = []
    var cut: Cut?

    /// Dove comincia e finisce `rest`: i tratti escono di poco dalla zona del pezzo, e il ritaglio è a pixel interi. Ciò che è pieno e ciò che è
    /// trasparente (`SparkStroke.veil`) si tagliano in due modi diversi.
    struct Cut {
        /// Ciò che è pieno: due pezzi vicini si sovrappongono di un pixel o due, perché non resti un filo in mezzo, soprattutto dove lo schermo
        /// ha tre pixel per punto e l'immagine, che ne ha due, si ingrandisce.
        var solid: CGPath
        /// Il chiarore: sovrapposto raddoppierebbe, e si vedrebbe una riga. Finisce sul taglio esatto, e i pixel che la sua zona e quella del
        /// pezzo seguente (`next`) toccano insieme restano a quello.
        var veil: CGPath
        var next: CGPath?
    }
}

/// Un alone d'angolo: una sfumatura radiale larga e tenue. `stretch` lo allarga in orizzontale: una nebbia invece di un cerchio.
struct DecorationAura {
    var center: CGPoint
    var radius: CGFloat
    var tone: Int
    var alpha: CGFloat
    var stretch: CGFloat = 1
}

/// La scena intera.
struct DecorationDrawing {
    var size: CGSize
    var pieces: [DecorationPiece]
    var auras: [DecorationAura]
    /// Le zone senza decorazioni, già allargate del margine: lì non resta nemmeno un punto disegnato.
    var calm: [CGRect]
    /// Nella riga fra due sezioni i tratti escono sopra e sotto, e lì devono sfumare (le scintille). Falso se ci stanno dentro.
    var spills = false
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
        case .ambra: return AmberScene(request: self).drawing()
        case .acido: return AcidScene(request: self).drawing()
        }
    }
}
