//
//  DecorationArtwork.swift
//  ScaboAtmosphere — la resa: la scena diventa poche immagini piccole, una volta sola, fuori dal filo principale.
//
//  Solo i pezzi con qualcosa dentro diventano immagini, ciascuna grande quanto il suo contenuto, al più a 2 pixel per punto: così la
//  schermata intera di un iPad costa una ventina di megabyte, quella di un iPhone molto meno. Le zone calme si tagliano DOPO il
//  disegno, con un bordo sfumato: dentro la zona non resta nemmeno un punto, e la decorazione non finisce di netto.
//

import CoreGraphics
import Foundation
import ScaboCore

/// Le immagini di una decorazione, pronte per i livelli.
public struct DecorationArtwork: @unchecked Sendable {
    struct Piece {
        var role: DecorationPiece.Role
        var frame: CGRect
        var rest: CGImage?
        var light: CGImage?
        var order: Int
    }
    public let request: DecorationRequest
    var pieces: [Piece]
    var auras: [DecorationAura]

    /// Quanta memoria tengono le immagini, in byte.
    public var byteCount: Int {
        pieces.reduce(0) { $0 + ($1.rest.map { $0.bytesPerRow * $0.height } ?? 0) + ($1.light.map { $0.bytesPerRow * $0.height } ?? 0) }
    }

    public var isEmpty: Bool { pieces.isEmpty && auras.isEmpty }

    /// Calcola e disegna. Si può chiamare da qualunque filo.
    public static func make(_ request: DecorationRequest) -> DecorationArtwork {
        let drawing = request.drawing()
        let tones = request.sparks.map(Self.color(_:))
        // Le scintille di una striscia bassa uscirebbero dai suoi bordi: lì sfumano, così non si vede un taglio dritto. Ai due capi, dove
        // sta una scarica intera, sfumano su un tratto più lungo.
        var strip: CGSize?
        if case .divider = request.place { strip = drawing.size }
        let pieces = drawing.pieces.compactMap { piece -> Piece? in
            if piece.role == .curtain {
                guard let veil = curtain(piece.columns, in: piece.frame, calm: drawing.calm, tones: tones) else { return nil }
                return Piece(role: .curtain, frame: piece.frame, rest: nil, light: veil, order: piece.order)
            }
            let rest = image(of: piece.rest, in: piece.frame, calm: drawing.calm, strip: strip, spills: drawing.spills, tones: tones, scale: request.scale, cut: piece.cut)
            let light = image(of: piece.light, in: piece.frame, calm: drawing.calm, strip: strip, spills: drawing.spills, tones: tones, scale: request.scale, fades: piece.fades)
            guard rest != nil || light != nil else { return nil }
            return Piece(role: piece.role, frame: piece.frame, rest: rest, light: light, order: piece.order)
        }
        return DecorationArtwork(request: request, pieces: pieces, auras: drawing.auras)
    }

    static func color(_ hex: String) -> CGColor {
        let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
        return CGColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    /// La larghezza del bordo sfumato intorno a una zona calma: per i tratti, e per i veli, che senza un bordo largo mostrerebbero il taglio.
    static let feather: CGFloat = 14
    static let wideFeather: CGFloat = 34

    /// Il colore fra due toni.
    private static func tint(_ tones: [CGColor], _ tone: Int, _ towards: Int?, _ blend: CGFloat, alpha: CGFloat) -> CGColor {
        let a = tones[min(tone, tones.count - 1)]
        guard let towards, blend > 0, let x = a.components, let y = tones[min(towards, tones.count - 1)].components, x.count >= 3, y.count >= 3 else {
            return a.copy(alpha: alpha) ?? a
        }
        func mixed(_ k: Int) -> CGFloat { x[k] + (y[k] - x[k]) * min(1, blend) }
        return CGColor(srgbRed: mixed(0), green: mixed(1), blue: mixed(2), alpha: alpha)
    }

    /// Un foglio da disegno con l'origine in alto a sinistra, nelle coordinate della vista.
    private static func canvas(_ frame: CGRect, scale: CGFloat) -> CGContext? {
        guard frame.width >= 1, frame.height >= 1 else { return nil }
        let w = Int((frame.width * scale).rounded(.up)), h = Int((frame.height * scale).rounded(.up))
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
        else { return nil }
        // Dalle coordinate della vista (y in giù) a quelle del contesto.
        context.translateBy(x: 0, y: CGFloat(h))
        context.scaleBy(x: scale, y: -scale)
        context.translateBy(x: -frame.minX, y: -frame.minY)
        context.setLineCap(.round)
        context.setLineJoin(.round)
        return context
    }

    /// La luce di una colonna d'aurora dall'alto in basso: (posizione, quanta della sua opacità).
    static let curtainStops: [(CGFloat, CGFloat)] = [(0, 0), (0.3, 0.16), (0.58, 0.5), (0.8, 0.92), (0.88, 1), (0.95, 0.5), (1, 0)]

    /// Un velo d'aurora: ogni colonna sfuma dall'alto, si accende verso il fondo e lì si spegne in fretta, come le aurore vere. Un pixel per
    /// punto: è fatto di sole sfumature, e più nitido costerebbe quattro volte la memoria senza vedersi.
    static func curtain(_ columns: [AuroraColumn], in frame: CGRect, calm: [CGRect], tones: [CGColor]) -> CGImage? {
        guard !columns.isEmpty, let context = canvas(frame, scale: 1), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        for c in columns {
            let stops = curtainStops
            let colors = stops.map { tint(tones, c.tone, c.towards, c.blend, alpha: c.alpha * $0.1) } as CFArray
            guard let gradient = CGGradient(colorsSpace: space, colors: colors, locations: stops.map(\.0)) else { continue }
            context.saveGState()
            if c.lean == 0 {
                context.clip(to: c.rect)
            } else {
                // Una colonna che pende (i raggi dell'Acido): il contorno è un parallelogramma, coi bordi ammorbiditi come quelli delle colonne
                // dritte. Tagliati netti farebbero una scala a ogni pixel, e i raggi sembrerebbero tratteggiati (fotografia della prima scena);
                // dove due colonne ammorbidite si toccano manca al più un centesimo di luce, perché i veli sono tenui. La sfumatura va dall'alto
                // in basso come per le altre: il taglio obliquo non cambia l'altezza dei punti.
                context.addPath(c.outline)
                context.clip()
            }
            context.drawLinearGradient(gradient, start: CGPoint(x: c.rect.midX, y: c.rect.minY), end: CGPoint(x: c.rect.midX, y: c.rect.maxY), options: [])
            context.restoreGState()
        }
        carve(calm, frame: frame, from: context, feather: wideFeather)
        return context.makeImage()
    }

    /// Un'immagine con l'origine in alto a sinistra, o `nil` se la scena è vuota.
    /// `strip`: la misura della scena, se è una striscia coi capi che sfumano; con `spills` sfumano anche i bordi sopra e sotto.
    private static func image(of strokes: [SparkStroke], in frame: CGRect, calm: [CGRect], strip: CGSize?, spills: Bool, tones: [CGColor], scale: CGFloat,
                              fades: [DecorationPiece.Fade] = [], cut: DecorationPiece.Cut? = nil) -> CGImage? {
        guard !strokes.isEmpty, let context = canvas(frame, scale: scale) else { return nil }
        if let cut {
            /// Un ritaglio a pixel interi, senza il bordo ammorbidito.
            func clipHard(to zone: CGPath) {
                context.setShouldAntialias(false)
                context.addPath(zone)
                context.clip()
                context.setShouldAntialias(true)
            }
            context.saveGState()
            clipHard(to: cut.veil)
            paint(strokes.filter(\.veil), tones: tones, in: context)
            if let next = cut.next {
                clipHard(to: next)
                context.clear(frame)
            }
            context.restoreGState()
            context.saveGState()
            clipHard(to: cut.solid)
            paint(strokes.filter { !$0.veil }, tones: tones, in: context)
            context.restoreGState()
        } else {
            paint(strokes, tones: tones, in: context)
        }
        if !fades.isEmpty, let mask = CGGradient(colorsSpace: CGColorSpaceCreateDeviceGray(), colors: [CGColor(gray: 0, alpha: 1), CGColor(gray: 0, alpha: 0)] as CFArray,
                                                 locations: [0, 1]) {
            context.saveGState()
            context.setBlendMode(.destinationOut)
            for f in fades { context.drawLinearGradient(mask, start: f.from, end: f.to, options: .drawsBeforeStartLocation) }
            context.restoreGState()
        }
        carve(calm, frame: frame, from: context, feather: feather)
        if let strip { fadeEdges(of: strip, spills: spills, frame: frame, in: context) }
        return context.makeImage()
    }

    /// I tratti, uno sopra l'altro.
    private static func paint(_ strokes: [SparkStroke], tones: [CGColor], in context: CGContext) {
        for s in strokes {
            if let sweep = s.sweep {
                let ends = [tint(tones, s.tone, nil, 0, alpha: s.alpha), tint(tones, s.towards ?? s.tone, nil, 0, alpha: sweep.endAlpha)] as CFArray
                guard let gradient = CGGradient(colorsSpace: CGColorSpace(name: CGColorSpace.sRGB), colors: ends, locations: [0, 1]) else { continue }
                context.saveGState()
                context.setLineCap(.butt)
                context.setLineWidth(s.width)
                context.addPath(s.path)
                context.replacePathWithStrokedPath()
                context.clip()
                context.drawLinearGradient(gradient, start: sweep.from, end: sweep.to, options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
                context.restoreGState()
                continue
            }
            let color = tint(tones, s.tone, s.towards, s.blend, alpha: s.alpha)
            context.addPath(s.path)
            if s.width == 0 {
                context.setFillColor(color)
                context.fillPath()
            } else {
                context.setStrokeColor(color)
                context.setLineWidth(s.width)
                context.strokePath()
            }
        }
    }

    /// I bordi di una striscia: i due capi sfumano sempre, i lati lunghi solo se i tratti ne escono.
    private static func fadeEdges(of strip: CGSize, spills: Bool, frame: CGRect, in context: CGContext) {
        context.saveGState()
        context.setBlendMode(.destinationOut)
        context.setFillColor(gray: 0, alpha: 0.5)
        for deep in spills ? [CGFloat(0.8), 1.6, 2.4, 3.2] : [] {
            context.fill(CGRect(x: frame.minX, y: 0, width: frame.width, height: deep))
            context.fill(CGRect(x: frame.minX, y: strip.height - deep, width: frame.width, height: deep))
        }
        // Ai due capi una sfumatura continua di 28 punti: a gradini, su un nastro pieno, si vedrebbero delle righe verticali.
        let stops = (0...7).map { CGFloat($0) / 7 }
        let fade = stops.map { CGColor(gray: 0, alpha: 1 - pow(0.84, 14 * (1 - $0))) } as CFArray
        if let mask = CGGradient(colorsSpace: CGColorSpaceCreateDeviceGray(), colors: fade, locations: stops) {
            context.drawLinearGradient(mask, start: .zero, end: CGPoint(x: 28, y: 0), options: .drawsBeforeStartLocation)
            context.drawLinearGradient(mask, start: CGPoint(x: strip.width, y: 0), end: CGPoint(x: strip.width - 28, y: 0), options: .drawsBeforeStartLocation)
        }
        context.restoreGState()
    }

    /// Toglie le zone calme: il rettangolo intero, e fuori dal rettangolo una sfumatura a gradini che si spegne in `feather` punti.
    private static func carve(_ calm: [CGRect], frame: CGRect, from context: CGContext, feather: CGFloat) {
        let near = calm.filter { $0.insetBy(dx: -feather, dy: -feather).intersects(frame) }
        guard !near.isEmpty else { return }
        context.saveGState()
        context.setBlendMode(.destinationOut)
        // Un gradino ogni due punti; tutti insieme tolgono sempre la stessa parte, il 92 per cento, prima del rettangolo.
        let steps = Int(feather / 2)
        let bite = 1 - pow(0.082, 1 / CGFloat(steps))
        for r in near {
            for k in stride(from: steps, through: 1, by: -1) {
                let grow = feather * CGFloat(k) / CGFloat(steps)
                let ring = r.insetBy(dx: -grow, dy: -grow)
                context.setFillColor(gray: 0, alpha: bite)
                context.addPath(CGPath(roundedRect: ring, cornerWidth: grow, cornerHeight: grow, transform: nil))
                context.fillPath()
            }
            context.setFillColor(gray: 0, alpha: 1)
            context.fill(r)
        }
        context.restoreGState()
    }
}
