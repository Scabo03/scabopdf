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
            let rest = image(of: piece.rest, in: piece.frame, calm: drawing.calm, strip: strip, tones: tones, scale: request.scale)
            let light = image(of: piece.light, in: piece.frame, calm: drawing.calm, strip: strip, tones: tones, scale: request.scale)
            guard rest != nil || light != nil else { return nil }
            return Piece(role: piece.role, frame: piece.frame, rest: rest, light: light, order: piece.order)
        }
        return DecorationArtwork(request: request, pieces: pieces, auras: drawing.auras)
    }

    static func color(_ hex: String) -> CGColor {
        let v = UInt32(hex.replacingOccurrences(of: "#", with: ""), radix: 16) ?? 0
        return CGColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    /// La larghezza del bordo sfumato intorno a una zona calma.
    static let feather: CGFloat = 14

    /// Un'immagine con l'origine in alto a sinistra, o `nil` se la scena è vuota.
    /// `strip`: la misura della scena, se è una striscia coi bordi che sfumano.
    private static func image(of strokes: [SparkStroke], in frame: CGRect, calm: [CGRect], strip: CGSize?, tones: [CGColor], scale: CGFloat) -> CGImage? {
        guard !strokes.isEmpty, frame.width >= 1, frame.height >= 1 else { return nil }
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
        for s in strokes {
            context.addPath(s.path)
            context.setStrokeColor(tones[min(s.tone, tones.count - 1)].copy(alpha: s.alpha) ?? tones[0])
            context.setLineWidth(s.width)
            context.strokePath()
        }
        carve(calm, frame: frame, from: context)
        if let strip {
            context.saveGState()
            context.setBlendMode(.destinationOut)
            context.setFillColor(gray: 0, alpha: 0.5)
            for deep in [CGFloat(0.8), 1.6, 2.4, 3.2] {
                context.fill(CGRect(x: frame.minX, y: 0, width: frame.width, height: deep))
                context.fill(CGRect(x: frame.minX, y: strip.height - deep, width: frame.width, height: deep))
            }
            context.setFillColor(gray: 0, alpha: 0.16)
            for step in 1...14 {
                let deep = CGFloat(step) * 2
                context.fill(CGRect(x: 0, y: 0, width: deep, height: strip.height))
                context.fill(CGRect(x: strip.width - deep, y: 0, width: deep, height: strip.height))
            }
            context.restoreGState()
        }
        return context.makeImage()
    }

    /// Toglie le zone calme: il rettangolo intero, e fuori dal rettangolo una sfumatura a gradini che si spegne in `feather` punti.
    private static func carve(_ calm: [CGRect], frame: CGRect, from context: CGContext) {
        let near = calm.filter { $0.insetBy(dx: -feather, dy: -feather).intersects(frame) }
        guard !near.isEmpty else { return }
        context.saveGState()
        context.setBlendMode(.destinationOut)
        let steps = 7
        for r in near {
            for k in stride(from: steps, through: 1, by: -1) {
                let grow = feather * CGFloat(k) / CGFloat(steps)
                let ring = r.insetBy(dx: -grow, dy: -grow)
                context.setFillColor(gray: 0, alpha: 0.3)
                context.addPath(CGPath(roundedRect: ring, cornerWidth: grow, cornerHeight: grow, transform: nil))
                context.fillPath()
            }
            context.setFillColor(gray: 0, alpha: 1)
            context.fill(r)
        }
        context.restoreGState()
    }
}
