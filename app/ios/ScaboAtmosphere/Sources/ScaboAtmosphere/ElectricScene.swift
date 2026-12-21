//
//  ElectricScene.swift
//  ScaboAtmosphere — l'atmosfera ELETTRICO (decisione 48): tantissimi frammenti piccolissimi e intrecciati, come scintille
//  elettrostatiche, con piccole scariche e fulmini a catena.
//
//  ── Come nasce ───────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//   1. I NODI: poche cariche lungo i bordi e attraverso la parte bassa della schermata, in catene.
//   2. Il CAMPO: una griglia fitta di frammenti di pochi punti. Ogni frammento è orientato come una linea di forza fra le cariche
//      vicine (i nodi hanno segno alterno), e più di uno su tre taglia di traverso: ne viene un intreccio. Sono fitti vicino ai bordi
//      e alle cariche, radi altrove.
//   3. I FULMINI: da un nodo al seguente una linea spezzata (spostamento del punto medio) con qualche ramo, e su ogni nodo una
//      piccola scarica a raggi.
//
//  Il livello «discrete» ha meno nodi, il campo solo intorno ai nodi, fulmini più tesi e sottili, niente aloni.
//

import CoreGraphics
import Foundation
import ScaboCore

struct ElectricScene {
    let request: DecorationRequest
    private var full: Bool { request.level == .full }
    private var size: CGSize { request.size }

    init(request: DecorationRequest) { self.request = request }

    struct Node { var p: CGPoint; var charge: CGFloat }

    /// La tavolozza ha due scale di quattro toni, dal più profondo al più acceso: `violet` va dall'indaco al blu elettrico, `cyan` dal blu
    /// oltremare al ciano (decisione 49: blu più saturi e più vari). Dove prevale l'una e dove l'altra lo dicono due onde larghe: il colore
    /// cambia per zone, come in una scarica vera, e non a coriandoli.
    enum Ramp { static let violet = 0, cyan = 4 }
    private func ramp(at p: CGPoint, wander: CGFloat = 0) -> Int {
        let drift = sin(p.x * 0.0085 + p.y * 0.0052 + 0.9) + 0.6 * cos(p.y * 0.0113 - p.x * 0.0047)
        return drift + wander > 0.42 ? Ramp.violet : Ramp.cyan
    }

    func drawing() -> DecorationDrawing {
        let calm = request.calm.map { $0.insetBy(dx: -DecorationRequest.calmMargin, dy: -DecorationRequest.calmMargin) }
        switch request.place {
        case .divider: return divider(calm: calm)
        case .backdrop(let margin): return backdrop(sideMargin: margin, calm: calm)
        }
    }

    // MARK: - Il fondo della schermata

    private func backdrop(sideMargin: CGFloat, calm: [CGRect]) -> DecorationDrawing {
        var random = SeededRandom(0x5CAB_0E1E)
        let w = size.width, h = size.height
        let side = max(5, sideMargin / 2)
        // Le catene, in ordine: il respiro le percorre dall'alto a destra, giù per il lato, attraverso il basso, su per la sinistra.
        var chains: [[CGPoint]] = []
        let short = min(w, h)
        // Dove finisce la parte calma in cima (comandi e titolo, a tutta larghezza): la catena in alto comincia sotto.
        let top = calm.filter { $0.minY < h * 0.2 && $0.width > w * 0.5 }.map(\.maxY).max() ?? 0
        let corner = max(h * 0.16, top + h * 0.1)
        // In alto a destra, sotto il titolo.
        chains.append([CGPoint(x: w * 0.6, y: top + h * 0.058), CGPoint(x: w * 0.76, y: top + h * 0.036), CGPoint(x: w * 0.89, y: top + h * 0.068),
                       CGPoint(x: w - side, y: corner)])
        if full {
            // Giù per il lato destro, dentro il margine.
            chains.append((0...4).map { CGPoint(x: w - side, y: corner + (h * 0.62 - corner) * CGFloat($0) / 4) })
        }
        // Attraverso la parte bassa: l'arco grande, quello che si vede quando la libreria è corta.
        let crossing: [(CGFloat, CGFloat)] = full
            ? [(1.0, 0.62), (0.87, 0.70), (0.72, 0.745), (0.56, 0.715), (0.41, 0.77), (0.27, 0.835), (0.13, 0.80), (0.0, 0.88)]
            : [(0.96, 0.83), (0.80, 0.885), (0.62, 0.87), (0.45, 0.915)]
        chains.append(crossing.map { CGPoint(x: max(side, min(w - side, w * $0.0)), y: h * $0.1) })
        if full {
            chains.append(stride(from: 0.88, through: 0.36, by: -0.13).map { CGPoint(x: side, y: h * $0) })
            // Una seconda linea bassa, più corta.
            chains.append([CGPoint(x: w * 0.36, y: h * 0.955), CGPoint(x: w * 0.52, y: h * 0.91), CGPoint(x: w * 0.69, y: h * 0.945),
                           CGPoint(x: w * 0.85, y: h * 0.90)])
        }
        var nodes: [Node] = []
        var pieces: [DecorationPiece] = []
        var order = 0
        for (c, chain) in chains.enumerated() {
            // In un margine stretto il fulmine sta dritto; nello spazio aperto si muove.
            let inMargin = chain.allSatisfy { $0.x <= side + 1 } || chain.allSatisfy { $0.x >= w - side - 1 }
            let jitter: CGFloat = inMargin ? 1.5 : short * 0.016
            let points = chain.map { CGPoint(x: $0.x + random.range(-jitter, jitter), y: $0.y + random.range(-jitter, jitter)) }
            for (k, p) in points.enumerated() { nodes.append(Node(p: p, charge: (c + k).isMultiple(of: 2) ? 1 : -1)) }
            for k in 1..<points.count {
                // La catena in alto sta stretta fra il titolo e la prima sezione: si muove poco.
                if let piece = arc(from: points[k - 1], to: points[k], sway: inMargin ? side * 0.9 : (c == 0 ? max(8, h * 0.018) : nil), calm: calm, order: order,
                                   random: &random) {
                    pieces.append(piece)
                }
                order += 1
            }
        }
        if full {
            // Piccole scariche sparse, fuori dalle catene: una ciascuna, ognuna con la sua corona di scintille.
            for (fx, fy) in [(0.93, 0.36), (0.07, 0.24), (0.2, 0.66), (0.48, 0.62), (0.79, 0.6), (0.62, 0.85), (0.31, 0.93), (0.93, 0.79), (0.1, 0.95)] {
                let p = CGPoint(x: w * (fx + random.range(-0.02, 0.02)), y: h * (fy + random.range(-0.02, 0.02)))
                nodes.append(Node(p: p, charge: random.unit() < 0.5 ? 1 : -1))
                if let piece = discharge(at: p, reach: random.range(9, 17), calm: calm, order: order, random: &random) { pieces.append(piece) }
                order += 1
            }
        }
        pieces.insert(contentsOf: field(nodes: nodes, calm: calm, random: &random), at: 0)
        let auras: [DecorationAura] = full && request.glow ? [
            DecorationAura(center: CGPoint(x: w, y: h * 0.06), radius: short * 0.62, tone: Ramp.cyan + 1, alpha: request.isDark ? 0.34 : 0.2),
            DecorationAura(center: CGPoint(x: w * 0.04, y: h * 0.97), radius: short * 0.7, tone: Ramp.violet, alpha: request.isDark ? 0.5 : 0.34),
            DecorationAura(center: CGPoint(x: w * 0.6, y: h * 0.8), radius: short * 0.42, tone: Ramp.cyan + 2, alpha: request.isDark ? 0.15 : 0.1),
            DecorationAura(center: CGPoint(x: w * 0.02, y: h * 0.3), radius: short * 0.36, tone: Ramp.violet + 1, alpha: request.isDark ? 0.2 : 0.1),
        ] : []
        return DecorationDrawing(size: size, pieces: pieces, auras: auras, calm: calm)
    }

    // MARK: - La riga fra due sezioni

    private func divider(calm: [CGRect]) -> DecorationDrawing {
        var random = SeededRandom(0xE1E7_7A1C)
        let w = size.width, mid = size.height / 2
        let count = max(3, Int(w / (full ? 86 : 150)))
        let points = (0...count).map { k in
            CGPoint(x: w * CGFloat(k) / CGFloat(count) + (k == 0 || k == count ? 0 : random.range(-14, 14)),
                    y: mid + (k == 0 || k == count ? 0 : random.range(-mid * 0.34, mid * 0.34)))
        }
        var nodes: [Node] = []
        var pieces: [DecorationPiece] = []
        for (k, p) in points.enumerated() {
            nodes.append(Node(p: p, charge: k.isMultiple(of: 2) ? 1 : -1))
            if k > 0, let piece = arc(from: points[k - 1], to: p, sway: mid * 0.55, calm: calm, order: k - 1, random: &random) {
                pieces.append(piece)
            }
        }
        pieces.insert(contentsOf: field(nodes: nodes, calm: calm, random: &random), at: 0)
        return DecorationDrawing(size: size, pieces: pieces, auras: [], calm: calm, spills: true)
    }

    // MARK: - Il campo di frammenti

    /// Il lato delle tessere del campo: piccolo quanto basta perché le zone vuote non costino memoria.
    static let tile: CGFloat = 128

    private func field(nodes: [Node], calm: [CGRect], random: inout SeededRandom) -> [DecorationPiece] {
        let w = size.width, h = size.height
        let cell: CGFloat = full ? 4.4 : 5
        // Quanto lontano arriva una carica, con un tetto: su uno schermo grande le scintille restano raccolte intorno ai fulmini.
        let reach: CGFloat = isDivider ? 20 : min(full ? 84 : 58, min(w, h) * (full ? 0.15 : 0.11))
        let edge: CGFloat = min(46, min(w, h) * 0.07)
        var tiles: [Int: [Int: CGMutablePath]] = [:]   // tessera → stile (tono e spessore) → percorso
        let columns = Int(ceil(w / Self.tile))
        for row in 0..<Int(ceil(h / cell)) {
            for column in 0..<Int(ceil(w / cell)) {
                // I numeri a caso si consumano sempre, così una zona calma in più non sposta le scintille altrove.
                let x = (CGFloat(column) + random.unit()) * cell, y = (CGFloat(row) + random.unit()) * cell
                let chance = random.unit(), kind = random.unit(), stretch = random.unit(), bend = random.unit(), shade = random.unit()
                let p = CGPoint(x: x, y: y)
                var force = CGVector.zero
                var near: CGFloat = 0
                for n in nodes {
                    let dx = p.x - n.p.x, dy = p.y - n.p.y
                    let d2 = dx * dx + dy * dy
                    guard d2 < reach * reach * 9 else { continue }
                    let d = max(6, sqrt(d2))
                    force.dx += n.charge * dx / (d * d)
                    force.dy += n.charge * dy / (d * d)
                    near = max(near, exp(-d2 / (reach * reach * 0.5)))
                }
                var density = 0.62 * near
                if full, !isDivider {
                    let border = min(p.x, w - p.x, p.y, h - p.y)
                    density = max(density, 0.55 * exp(-border / edge))
                }
                guard density > 0.012, chance < density else { continue }
                guard !calm.contains(where: { $0.insetBy(dx: -5, dy: -5).contains(p) }) else { continue }
                // La linea di forza, piegata da due onde larghe: senza, intorno a ogni nodo verrebbe una raggiera regolare.
                var angle = atan2(force.dy, force.dx) + 0.95 * sin(p.x * 0.047 + p.y * 0.021) + 0.6 * cos(p.y * 0.058 - p.x * 0.017)
                if kind < 0.36 { angle += .pi * (0.34 + 0.32 * bend) }        // chi taglia di traverso
                let length = 1.6 + 5.4 * stretch * stretch + 2 * near
                let half = length / 2
                let kink = (bend - 0.5) * length * 0.34
                let dx = cos(angle), dy = sin(angle)
                // Ai confini fra le due zone i frammenti si mescolano.
                let tone = ramp(at: p, wander: (bend - 0.5) * 1.1) + min(3, Int(shade * 1.6 + near * 2.1 + (kind > 0.93 ? 1 : 0)))
                let thick = kind > 0.66 && kind <= 0.8 ? 1 : 0
                let key = tone * 2 + thick
                let t = Int(p.y / Self.tile) * columns + Int(p.x / Self.tile)
                let path = tiles[t]?[key] ?? {
                    let new = CGMutablePath()
                    tiles[t, default: [:]][key] = new
                    return new
                }()
                if full, kind > 0.8, near > 0.12 {
                    // Un filamento: pochi passi corti che serpeggiano fra i frammenti vicini e li legano.
                    var q = p, heading = angle
                    path.move(to: q)
                    for step in 0..<4 {
                        heading += (step.isMultiple(of: 2) ? 1 : -1) * (0.35 + 0.8 * bend)
                        q = CGPoint(x: q.x + cos(heading) * (2.4 + 2.6 * stretch), y: q.y + sin(heading) * (2.4 + 2.6 * stretch))
                        path.addLine(to: q)
                    }
                    continue
                }
                path.move(to: CGPoint(x: p.x - dx * half, y: p.y - dy * half))
                path.addLine(to: CGPoint(x: p.x - dy * kink, y: p.y + dx * kink))
                path.addLine(to: CGPoint(x: p.x + dx * half, y: p.y + dy * half))
            }
        }
        let presence: CGFloat = full ? 1 : 0.7
        return tiles.sorted { $0.key < $1.key }.map { index, styles in
            let origin = CGPoint(x: CGFloat(index % columns) * Self.tile, y: CGFloat(index / columns) * Self.tile)
            // La tessera si stringe intorno a ciò che contiene; i frammenti a cavallo del bordo restano interi.
            let content = styles.values.reduce(CGRect.null) { $0.union($1.boundingBoxOfPath) }.insetBy(dx: -1, dy: -1)
            let frame = CGRect(origin: origin, size: CGSize(width: Self.tile, height: Self.tile)).insetBy(dx: -24, dy: -24)
                .intersection(content).intersection(CGRect(origin: .zero, size: size)).integral
            let strokes = styles.sorted { $0.key < $1.key }.map { key, path in
                SparkStroke(path: path, width: key % 2 == 1 ? 1.15 : 0.7, tone: key / 2,
                            alpha: presence * [0.62, 0.7, 0.76, 0.86][key / 2 % 4])
            }
            return DecorationPiece(role: .field, frame: frame, rest: strokes, light: [], order: 0)
        }
    }

    private var isDivider: Bool { if case .divider = request.place { return true } else { return false } }

    // MARK: - Un fulmine fra due nodi

    private func arc(from a: CGPoint, to b: CGPoint, sway limit: CGFloat?, calm: [CGRect], order: Int,
                     random: inout SeededRandom) -> DecorationPiece? {
        let length = hypot(b.x - a.x, b.y - a.y)
        // Al livello discreto il fulmine è più teso e più sottile: un tratto, non un nastro che serpeggia.
        let sway = min(limit ?? .greatestFiniteMagnitude, length * (full ? 0.2 : 0.12))
        let line = bolt(from: a, to: b, sway: sway, random: &random)
        let trunk = CGMutablePath()
        trunk.addLines(between: line)
        let twigs = CGMutablePath()
        for k in line.indices.dropFirst().dropLast() where random.unit() < 0.11 {
            let heading = atan2(line[k + 1].y - line[k].y, line[k + 1].x - line[k].x) + (random.unit() < 0.5 ? -1 : 1) * random.range(0.5, 1.15)
            let reach = min(limit ?? 34, random.range(8, 34))
            let tip = CGPoint(x: line[k].x + cos(heading) * reach, y: line[k].y + sin(heading) * reach)
            twigs.addLines(between: bolt(from: line[k], to: tip, sway: reach * 0.22, random: &random))
        }
        let burst = CGMutablePath()
        let rays = 6 + Int(random.unit() * 4)
        let spin = random.unit() * .pi
        for k in 0..<rays {
            let angle = spin + 2 * .pi * CGFloat(k) / CGFloat(rays) + random.range(-0.25, 0.25)
            let reach = min(limit.map { $0 * 1.2 } ?? 20, random.range(6, full ? 20 : 12))
            burst.addLines(between: bolt(from: b, to: CGPoint(x: b.x + cos(angle) * reach, y: b.y + sin(angle) * reach), sway: reach * 0.3,
                                         random: &random))
        }
        let frame = [trunk, twigs, burst].map(\.boundingBoxOfPath).filter { !$0.isNull }.reduce(CGRect.null) { $0.union($1) }
            .insetBy(dx: -9, dy: -9).intersection(CGRect(origin: .zero, size: size)).integral
        // Un fulmine tutto dentro una zona calma non c'è.
        guard !frame.isNull, frame.width > 2, frame.height > 2, !calm.contains(where: { $0.contains(frame) }) else { return nil }
        let k: CGFloat = full ? 1 : 0.6
        // Il tronco nella scala della sua zona, i rami nell'altra: dallo stesso fulmine escono due blu.
        let main = ramp(at: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)), other = Ramp.violet + Ramp.cyan - main
        var rest = [SparkStroke(path: trunk, width: full ? 1.5 : 1, tone: main + 1, alpha: 0.8 * k),
                    SparkStroke(path: burst, width: 0.9, tone: other + 2, alpha: 0.7 * k),
                    SparkStroke(path: twigs, width: full ? 0.9 : 0.7, tone: other + 1, alpha: 0.75 * k)]
        var light = [SparkStroke(path: trunk, width: full ? 1.1 : 0.7, tone: main + 3, alpha: 0.95 * k),
                     SparkStroke(path: burst, width: 0.7, tone: other + 3, alpha: 0.85 * k),
                     SparkStroke(path: twigs, width: full ? 0.7 : 0.5, tone: other + 2, alpha: 0.8 * k)]
        if full, request.glow {
            rest.insert(SparkStroke(path: trunk, width: 6, tone: main + 1, alpha: 0.18), at: 0)
            light.insert(SparkStroke(path: trunk, width: 9, tone: main + 2, alpha: 0.11), at: 0)
            light.insert(SparkStroke(path: trunk, width: 4, tone: main + 2, alpha: 0.26), at: 1)
        }
        return DecorationPiece(role: .arc, frame: frame, rest: rest, light: light, order: order)
    }

    /// Una piccola scarica da sola: raggi corti e spezzati da un punto.
    private func discharge(at p: CGPoint, reach: CGFloat, calm: [CGRect], order: Int, random: inout SeededRandom) -> DecorationPiece? {
        let rays = CGMutablePath()
        let count = 7 + Int(random.unit() * 4)
        let spin = random.unit() * .pi
        for k in 0..<count {
            let angle = spin + 2 * .pi * CGFloat(k) / CGFloat(count) + random.range(-0.3, 0.3)
            let length = reach * random.range(0.55, 1.15)
            rays.addLines(between: bolt(from: p, to: CGPoint(x: p.x + cos(angle) * length, y: p.y + sin(angle) * length), sway: length * 0.26,
                                        random: &random))
        }
        let frame = rays.boundingBoxOfPath.insetBy(dx: -6, dy: -6).intersection(CGRect(origin: .zero, size: size)).integral
        guard !frame.isNull, frame.width > 2, frame.height > 2, !calm.contains(where: { $0.intersects(frame) }) else { return nil }
        let main = ramp(at: p)
        var light = [SparkStroke(path: rays, width: 0.7, tone: main + 3, alpha: 0.9)]
        if request.glow { light.insert(SparkStroke(path: rays, width: 3.4, tone: main + 2, alpha: 0.2), at: 0) }
        return DecorationPiece(role: .arc, frame: frame, rest: [SparkStroke(path: rays, width: 0.9, tone: main + 1, alpha: 0.75)], light: light, order: order)
    }

    /// Una linea spezzata fra due punti: il punto di mezzo si sposta di lato, poi lo stesso per le due metà.
    private func bolt(from a: CGPoint, to b: CGPoint, sway: CGFloat, random: inout SeededRandom) -> [CGPoint] {
        var points = [a, b]
        var amount = sway
        while points.count < 66, hypot(points[1].x - points[0].x, points[1].y - points[0].y) > 5 {
            var next: [CGPoint] = [points[0]]
            for k in 1..<points.count {
                let p = points[k - 1], q = points[k]
                let d = max(0.001, hypot(q.x - p.x, q.y - p.y))
                let shift = random.range(-amount, amount)
                next.append(CGPoint(x: (p.x + q.x) / 2 - (q.y - p.y) / d * shift, y: (p.y + q.y) / 2 + (q.x - p.x) / d * shift))
                next.append(q)
            }
            points = next
            amount *= 0.6   // ruvido: sopra 0,5 la linea resta spezzata anche da vicino, come una scarica vera
        }
        return points
    }
}
