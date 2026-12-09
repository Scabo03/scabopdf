//
//  TextBackground.swift
//  ScaboChain
//
//  LO SFONDO CHE IL TESTO HA DAVVERO SOTTO (giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026; decisione 44 del maintainer,
//  LAYER2 § 12.16: un testo è invisibile solo se ha il colore dello sfondo sotto di lui).
//
//  ── Il difetto ────────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  Il tronco scartava ogni riga di testo quasi bianco come «ancora invisibile» (`isNearWhite`, nata per le ancore di pagina di un
//  punto, bianco su carta bianca), guardando solo il colore del testo. Un PDF esportato da Pages con ogni pagina dipinta di nero e il
//  testo bianco perdeva così tutte le righe, e l'app diceva che il PDF «non contiene testo leggibile». La causa non è nel colore del
//  testo: è nello sfondo, che la regola non guardava.
//
//  ── La cura (solo qui sappiamo che cosa c'è sulla pagina) ───────────────────────────────────────────────────────────────────
//
//  Per le sole pagine con testo chiaro, l'estrattore disegna la pagina (CoreGraphics, spazio della pagina non ruotato, riquadro di
//  ritaglio, carta bianca sotto, scala 1: una pagina A4 è 595 × 842 pixel, 2 MB, con un tetto di 2000 pixel per lato) e per ogni
//  span chiaro guarda i pixel del suo riquadro e di un anello di `ringPoints` intorno, ESCLUSI i riquadri degli altri span della
//  pagina: il colore di un'altra riga, o della lettera nera accanto a un'ancora di un punto, non è sfondo. Fra i pixel guardati, quelli
//  chiari (canali sopra 230, la soglia del testo chiaro) sono le lettere stesse o la carta: se i pixel non chiari sono meno di
//  `darkShareMin` dei pixel guardati, sotto il testo c'è chiaro; altrimenti lo sfondo è il gruppo più frequente dei pixel non chiari
//  (canali a 4 bit, poi la media del gruppo). Il risultato va in `PdfSpan.background`; la regola che decide se il testo è invisibile
//  sta in ScaboCore (`isInvisibleText`), una sola per tutti i punti che scartano il testo invisibile.
//
//  Le pagine senza testo chiaro non si disegnano. L'estrattore (`PdfKitExtractor`, passo 4) disegna solo nei documenti in cui il testo
//  chiaro per colore arriva a un decimo dei caratteri, e tiene gli sfondi solo se il documento risulta a testo chiaro su sfondo scuro:
//  negli altri le righe tornano quelle di prima e l'estrazione resta identica al byte (il campo `background` vuoto non si scrive).
//  Nessun UIKit né AppKit: lo stesso file compila per iOS e per macOS.
//
//  Limite dichiarato (rilievo 4 della revisione indipendente del giro): lo sfondo si guarda per span e la regola decide per riga
//  (`isInvisibleLine`: il colore dominante della riga e lo sfondo dominante sotto gli span di quel colore), come la regola di prima,
//  che era per riga anch'essa. Uno span di PDFKit che copre zone diverse (una colonna scura e una parola chiara sulla carta) ha uno
//  sfondo solo; una riga con più caratteri chiari su chiaro che chiari su scuro si toglie intera. Lo sfondo per gruppi di caratteri, o
//  la decisione per span, spettano al giro della regola generale.
//

import CoreGraphics
import Foundation
import ScaboCore

public enum TextBackground {
    /// Lato massimo del disegno della pagina, in pixel (tetto della memoria sull'iPad A14: al più 2000 × 2000 × 4 = 16 MB per una pagina
    /// enorme; una A4 a scala 1 ne usa 2).
    static let maxSidePixels = 2000.0
    /// Anello intorno al riquadro dello span dove si guarda anche il fondo, in punti.
    static let ringPoints = 2.0
    /// Sotto questa quota di pixel non chiari, fra quelli guardati, sotto il testo c'è chiaro.
    static let darkShareMin = 0.25

    /// Le righe con lo sfondo scritto su ogni span di testo chiaro (`isNearWhite`) che ha un riquadro. Se la pagina non ha testo chiaro,
    /// o non si può disegnare, le righe tornano come sono.
    public static func annotating(_ lines: [PdfTextLine], page: CGPDFPage, cropBox: CGRect) -> [PdfTextLine] {
        guard lines.contains(where: { $0.spans.contains(where: isCandidate) }) else { return lines }
        guard let bitmap = PageBitmap(page: page, cropBox: cropBox) else { return lines }
        // I riquadri di tutti gli span della pagina, con l'indice (riga, span) per riconoscere lo span stesso.
        var boxes: [(line: Int, span: Int, box: BBox)] = []
        for (li, line) in lines.enumerated() {
            for (si, span) in line.spans.enumerated() where hasArea(span.bbox) { boxes.append((li, si, span.bbox)) }
        }
        var out = lines
        for (li, line) in lines.enumerated() {
            for (si, span) in line.spans.enumerated() where isCandidate(span) {
                // Solo gli altri riquadri che toccano la zona guardata (riquadro e anello): gli altri non cambiano niente.
                let w = window(span.bbox)
                let others = boxes.filter {
                    !($0.line == li && $0.span == si) && $0.box.x < w.x1 && $0.box.x + $0.box.width > w.x0
                        && $0.box.y < w.y1 && $0.box.y + $0.box.height > w.y0
                }.map { $0.box }
                out[li].spans[si].background = bitmap.background(under: span.bbox, excluding: others)
            }
        }
        return out
    }

    static func isCandidate(_ span: PdfSpan) -> Bool { isNearWhite(span.color) && hasArea(span.bbox) }

    /// Un riquadro con un'area vera e coordinate finite (un PDF guasto non deve fermare l'app).
    static func hasArea(_ b: BBox) -> Bool {
        b.x.isFinite && b.y.isFinite && b.width.isFinite && b.height.isFinite && b.width > 0 && b.height > 0
    }

    /// La zona guardata intorno a un riquadro: il riquadro e l'anello di `ringPoints`.
    static func window(_ box: BBox) -> (x0: Double, x1: Double, y0: Double, y1: Double) {
        (box.x - ringPoints, box.x + box.width + ringPoints, box.y - ringPoints, box.y + box.height + ringPoints)
    }

    /// Un indice di pixel da una coordinata già in pixel, senza fermare l'app su valori non finiti o enormi.
    static func pixelIndex(_ v: Double) -> Int {
        guard v.isFinite else { return 0 }
        return Int(max(-1_000_000_000, min(1_000_000_000, v)))
    }

    /// La pagina disegnata in memoria, con i pixel in sRGB a 8 bit.
    struct PageBitmap {
        let width: Int
        let height: Int
        let scale: Double
        let pixels: [UInt8]

        init?(page: CGPDFPage, cropBox: CGRect) {
            let w = Double(cropBox.width), h = Double(cropBox.height)
            guard w.isFinite, h.isFinite, cropBox.minX.isFinite, cropBox.minY.isFinite, w > 0, h > 0,
                  let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
            let s = min(1.0, TextBackground.maxSidePixels / max(w, h))
            let pw = max(1, Int((w * s).rounded(.up))), ph = max(1, Int((h * s).rounded(.up)))
            var buffer = [UInt8](repeating: 255, count: pw * ph * 4)
            let drawn: Bool = buffer.withUnsafeMutableBytes { raw -> Bool in
                guard let ctx = CGContext(data: raw.baseAddress, width: pw, height: ph, bitsPerComponent: 8, bytesPerRow: pw * 4,
                                          space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                ctx.setFillColor(CGColor(colorSpace: space, components: [1, 1, 1, 1]) ?? CGColor(gray: 1, alpha: 1))
                ctx.fill(CGRect(x: 0, y: 0, width: pw, height: ph))
                ctx.scaleBy(x: CGFloat(s), y: CGFloat(s))
                ctx.translateBy(x: -cropBox.minX, y: -cropBox.minY)
                ctx.drawPDFPage(page)
                return true
            }
            guard drawn else { return nil }
            width = pw; height = ph; scale = s; pixels = buffer
        }

        /// Il colore che sta sotto il riquadro `box` (punti della pagina relativi al riquadro di ritaglio, origine in basso a sinistra),
        /// guardato nel riquadro e nell'anello intorno, esclusi i riquadri `excluding` degli altri testi della pagina.
        func background(under box: BBox, excluding: [BBox]) -> String {
            let (wx0, wx1, wy0, wy1) = TextBackground.window(box)
            let near = excluding.filter { $0.x < wx1 && $0.x + $0.width > wx0 && $0.y < wy1 && $0.y + $0.height > wy0 }
            func pixelRange(_ a: Double, _ b: Double, _ limit: Int) -> Range<Int> {
                let lo = max(0, min(limit - 1, TextBackground.pixelIndex((a * scale).rounded(.down))))
                let hi = max(lo + 1, min(limit, TextBackground.pixelIndex((b * scale).rounded(.up))))
                return lo..<hi
            }
            let xs = pixelRange(wx0, wx1, width), ys = pixelRange(wy0, wy1, height)
            var light = 0, lr = 0, lg = 0, lb = 0
            var dark = 0
            var groups: [Int: (n: Int, r: Int, g: Int, b: Int)] = [:]
            func visit(skipOthers: Bool) {
                for py in ys {
                    let cy = (Double(py) + 0.5) / scale
                    let row = height - 1 - py   // la prima riga del buffer è quella in alto
                    for px in xs {
                        let cx = (Double(px) + 0.5) / scale
                        if skipOthers, near.contains(where: { cx >= $0.x && cx < $0.x + $0.width && cy >= $0.y && cy < $0.y + $0.height }) {
                            continue
                        }
                        let i = (row * width + px) * 4
                        let r = Int(pixels[i]), g = Int(pixels[i + 1]), b = Int(pixels[i + 2])
                        if r > 230 && g > 230 && b > 230 {
                            light += 1; lr += r; lg += g; lb += b
                        } else {
                            dark += 1
                            let k = (r >> 4) << 8 | (g >> 4) << 4 | (b >> 4)
                            var e = groups[k] ?? (0, 0, 0, 0)
                            e.n += 1; e.r += r; e.g += g; e.b += b
                            groups[k] = e
                        }
                    }
                }
            }
            visit(skipOthers: true)
            if light + dark == 0 { visit(skipOthers: false) }   // tutto coperto da altri testi: si guarda senza escluderli
            let total = light + dark
            if total == 0 { return "#FFFFFF" }
            if Double(dark) < TextBackground.darkShareMin * Double(total) {
                return light > 0 ? hex(lr / light, lg / light, lb / light) : "#FFFFFF"
            }
            guard let top = groups.max(by: { $0.value.n != $1.value.n ? $0.value.n < $1.value.n : $0.key > $1.key })?.value else {
                return "#FFFFFF"
            }
            return hex(top.r / top.n, top.g / top.n, top.b / top.n)
        }

        private func hex(_ r: Int, _ g: Int, _ b: Int) -> String {
            String(format: "#%02X%02X%02X", max(0, min(255, r)), max(0, min(255, g)), max(0, min(255, b)))
        }
    }
}
