//
//  AmberScene.swift
//  ScaboAtmosphere — l'atmosfera AMBRA (decisioni 48 e 49): aurora e nebbie, intrecci di colori contrastanti in nastri, reticoli sottili,
//  eliche come il DNA. I colori sono il blu, l'oro e l'arancio.
//
//  ── Come nasce ───────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//   1. Le NEBBIE: aloni larghi, blu da una parte e oro dall'altra.
//   2. L'AURORA: veli di luce fatti di colonne strette che sfumano in alto e si spengono in basso, col fondo che ondeggia.
//   3. I NASTRI: due nastri a righe di colore, sfasati di mezzo giro intorno alla stessa linea: a ogni incrocio passa davanti ora l'uno
//      ora l'altro, come in una treccia. Un terzo, più sottile, li attraversa.
//   4. Le ELICHE: nel margine e fra le sezioni due fili, uno blu e uno oro, coi pioli che li legano.
//   5. I RETICOLI: fasci di onde sottili e sfasate che si incrociano, come gli arabeschi di una carta valori.
//
//  Il livello «discrete» ha solo un'elica a filo e un reticolo accennato, senza nastri, senza veli e senza nebbie.
//

import CoreGraphics
import Foundation
import ScaboCore

struct AmberScene {
    let request: DecorationRequest
    private var full: Bool { request.level == .full }
    private var size: CGSize { request.size }

    /// I toni della tavolozza, nell'ordine di `AmberPalette`.
    enum Tone { static let deep = 0, royal = 1, sky = 2, orange = 3, gold = 4, light = 5 }

    init(request: DecorationRequest) { self.request = request }

    func drawing() -> DecorationDrawing {
        let calm = request.calm.map { $0.insetBy(dx: -DecorationRequest.calmMargin, dy: -DecorationRequest.calmMargin) }
        switch request.place {
        case .divider: return divider(calm: calm)
        case .backdrop(let margin): return backdrop(sideMargin: margin, calm: calm)
        }
    }

    // MARK: - Il fondo della schermata

    private func backdrop(sideMargin: CGFloat, calm: [CGRect]) -> DecorationDrawing {
        let w = size.width, h = size.height, short = min(w, h)
        let side = max(5, sideMargin / 2)
        // Dove finisce la parte calma in cima (comandi e titolo, a tutta larghezza).
        let top = calm.filter { $0.minY < h * 0.2 && $0.width > w * 0.5 }.map(\.maxY).max() ?? 0
        // Dove comincia quella in fondo (la barra delle schede dell'iPhone): i nastri stanno sopra.
        let floor = calm.filter { $0.minY > h * 0.6 && $0.width > w * 0.5 }.map(\.minY).min() ?? h
        var pieces: [DecorationPiece] = []
        var order = 0

        if full, request.glow {
            pieces += curtains(top: top, calm: calm)
        }
        // Nastri e reticoli cominciano e finiscono dentro i margini, dove stanno le righe: così dietro un riquadro spariscono interi, e non ne
        // spunta un pezzo di lato, sopra l'elica del margine.
        let inner = min(w * 0.2, sideMargin + 6)
        // Il reticolo in alto, sotto il titolo, e quello in basso.
        let band = max(9, min(26, h * 0.022))
        pieces.append(contentsOf: lattice(from: CGPoint(x: w * (full ? 0.42 : 0.6), y: top + h * 0.05), to: CGPoint(x: w - inner, y: top + h * 0.045),
                                          half: band, calm: calm))
        if full {
            pieces.append(contentsOf: lattice(from: CGPoint(x: inner, y: floor * 0.962), to: CGPoint(x: w * 0.52, y: floor * 0.972), half: band * 0.9, calm: calm))
        }
        // La linea dei nastri: attraversa la parte bassa, quella che si vede quando la libreria è corta.
        let spine = full
            ? [CGPoint(x: inner, y: floor * 0.745), CGPoint(x: w * 0.22, y: floor * 0.785), CGPoint(x: w * 0.47, y: floor * 0.862), CGPoint(x: w * 0.74, y: floor * 0.846),
               CGPoint(x: w - inner, y: floor * 0.895)]
            : [CGPoint(x: w * 0.36, y: floor * 0.93), CGPoint(x: w * 0.6, y: floor * 0.9), CGPoint(x: w * 0.8, y: floor * 0.918), CGPoint(x: w * 0.975, y: floor * 0.88)]
        if full {
            let wide = max(11, min(26, short * 0.033)), lobe = max(96, min(230, short * 0.27))
            // Il nastro da solo passa sotto la treccia e la attraversa.
            pieces += ribbon(along: [CGPoint(x: inner, y: floor * 0.945), CGPoint(x: w * 0.3, y: floor * 0.91), CGPoint(x: w * 0.6, y: floor * 0.79), CGPoint(x: w - inner, y: floor * 0.72)],
                             half: wide * 0.42, calm: calm, order: &order)
            // Mai più alti di un quinto della loro lunghezza: più stretti farebbero dei gomiti.
            let amplitude = min(58, h * 0.052, lobe * 0.23)
            pieces += filaments(along: spine, reach: amplitude * 1.35, calm: calm)
            pieces += braid(along: spine, amplitude: amplitude, half: wide / 2, lobe: lobe, calm: calm, order: &order)
            // L'elica nel margine: stretta quanto il margine, ma mai più di sette punti per parte, perché su un iPhone in orizzontale il margine è
            // largo e lei diventerebbe una molla. Solo a sinistra: a destra il sistema disegna l'indicatore di scorrimento, che ci si perderebbe.
            pieces += helix(along: [CGPoint(x: side, y: floor * 0.93), CGPoint(x: side, y: max(h * 0.2, top + h * 0.08))], amplitude: min(7, side * 0.62), pitch: 30, rung: 5,
                            calm: calm, order: &order)
        } else {
            pieces += helix(along: spine, amplitude: max(7, min(15, h * 0.014)), pitch: max(64, short * 0.12), rung: 9, calm: calm, order: &order)
        }
        let dark = request.isDark
        let auras: [DecorationAura] = full && request.glow ? [
            DecorationAura(center: CGPoint(x: w * 0.02, y: h * 0.1), radius: short * 0.6, tone: Tone.royal, alpha: dark ? 0.27 : 0.15, stretch: 1.3),
            DecorationAura(center: CGPoint(x: w * 0.98, y: h * 0.96), radius: short * 0.62, tone: Tone.orange, alpha: dark ? 0.19 : 0.17, stretch: 1.25),
            DecorationAura(center: CGPoint(x: w * 0.93, y: h * 0.1), radius: short * 0.42, tone: Tone.gold, alpha: dark ? 0.15 : 0.2, stretch: 1.5),
            DecorationAura(center: CGPoint(x: w * 0.12, y: h * 0.95), radius: short * 0.5, tone: Tone.deep, alpha: dark ? 0.5 : 0.14, stretch: 1.6),
        ] : []
        return DecorationDrawing(size: size, pieces: pieces, auras: auras, calm: calm)
    }

    // MARK: - La riga fra due sezioni

    private func divider(calm: [CGRect]) -> DecorationDrawing {
        let w = size.width, mid = size.height / 2
        var pieces: [DecorationPiece] = [], order = 0
        let line = [CGPoint(x: 0, y: mid), CGPoint(x: w, y: mid)]
        if full {
            // Un'elica schiacciata: due nastri sottili che si passano davanti. Sta tutta dentro la riga, che nell'app è alta 13-15 punti, chiarore
            // compreso: sopra e sotto non sfuma.
            let half = min(2.3, mid * 0.32), amplitude = mid * 0.5
            pieces += braid(along: line, amplitude: amplitude, half: half, lobe: 46, calm: calm, order: &order, rungs: true, room: mid - amplitude - half - 0.5)
        } else {
            pieces += helix(along: line, amplitude: mid * 0.32, pitch: 92, rung: 0, calm: calm, order: &order)
        }
        return DecorationDrawing(size: size, pieces: pieces, auras: [], calm: calm)
    }

    // MARK: - Una linea dolce, con le sue normali

    struct Sample { var p: CGPoint; var n: CGVector; var s: CGFloat }

    /// Una curva morbida che passa per i punti (Catmull-Rom), campionata ogni `step` punti circa.
    static func smooth(_ points: [CGPoint], step: CGFloat) -> [Sample] {
        guard points.count > 1 else { return [] }
        var line: [CGPoint] = []
        for k in 1..<points.count {
            let p0 = points[max(0, k - 2)], p1 = points[k - 1], p2 = points[k], p3 = points[min(points.count - 1, k + 1)]
            let count = max(2, Int(hypot(p2.x - p1.x, p2.y - p1.y) / step))
            for j in 0..<count {
                let t = CGFloat(j) / CGFloat(count), t2 = t * t, t3 = t2 * t
                func axis(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> CGFloat {
                    0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t2 + (3 * b - a - 3 * c + d) * t3)
                }
                line.append(CGPoint(x: axis(p0.x, p1.x, p2.x, p3.x), y: axis(p0.y, p1.y, p2.y, p3.y)))
            }
        }
        line.append(points[points.count - 1])
        var out: [Sample] = [], travelled: CGFloat = 0
        for k in line.indices {
            let a = line[max(0, k - 1)], b = line[min(line.count - 1, k + 1)]
            let d = max(0.001, hypot(b.x - a.x, b.y - a.y))
            if k > 0 { travelled += hypot(line[k].x - line[k - 1].x, line[k].y - line[k - 1].y) }
            out.append(Sample(p: line[k], n: CGVector(dx: -(b.y - a.y) / d, dy: (b.x - a.x) / d), s: travelled))
        }
        return out
    }

    /// Da 0 a 1 senza scatti ai capi. La usa anche l'Acido, come `smooth` e `Sample`.
    static func ease(_ x: CGFloat) -> CGFloat { let t = max(0, min(1, x)); return t * t * (3 - 2 * t) }

    /// Il punto a `offset` dalla linea.
    private static func off(_ s: Sample, _ offset: CGFloat) -> CGPoint { CGPoint(x: s.p.x + s.n.dx * offset, y: s.p.y + s.n.dy * offset) }

    private func framed(_ paths: [CGPath], margin: CGFloat) -> CGRect {
        paths.map(\.boundingBoxOfPath).filter { !$0.isNull }.reduce(CGRect.null) { $0.union($1) }
            .insetBy(dx: -margin, dy: -margin).intersection(CGRect(origin: .zero, size: size)).integral
    }

    private func worthDrawing(_ frame: CGRect, _ calm: [CGRect]) -> Bool {
        !frame.isNull && frame.width > 2 && frame.height > 2 && !calm.contains { $0.contains(frame) }
    }

    // MARK: - I nastri

    /// Le righe di un nastro da un bordo all'altro: posizione (da −1 a 1) e colore. I colori sono contrastanti apposta: il blu contro
    /// l'arancio, l'oro contro il blu profondo, con una riga di luce che fa da spigolo.
    private static let stripes: [(at: CGFloat, tone: Int)] = [
        (-1, Tone.deep), (-0.86, Tone.deep), (-0.7, Tone.orange), (-0.52, Tone.orange), (-0.4, Tone.light), (-0.26, Tone.sky), (-0.06, Tone.royal),
        (0.1, Tone.deep), (0.24, Tone.orange), (0.48, Tone.gold), (0.62, Tone.gold), (0.76, Tone.orange), (0.9, Tone.deep), (1, Tone.deep),
    ]

    /// Il colore del nastro in un punto della sua larghezza.
    private static func stripe(at x: CGFloat) -> (tone: Int, towards: Int, blend: CGFloat) {
        for k in 1..<stripes.count where x <= stripes[k].at {
            let a = stripes[k - 1], b = stripes[k]
            return (a.tone, b.tone, (x - a.at) / max(0.001, b.at - a.at))
        }
        return (Tone.deep, Tone.deep, 0)
    }

    /// Un tratto di nastro: `line` è il suo asse, `half` la mezza larghezza in ogni punto. Si dipinge a strati, dal bordo verso l'altro,
    /// così fra una riga e l'altra non resta mai una fessura. `mirrored` scambia i bordi.
    private func painted(_ line: [Sample], center: [CGFloat], half: [CGFloat], mirrored: Bool) -> [SparkStroke] {
        let widest = half.max() ?? 0
        guard widest > 0.4, line.count > 1 else { return [] }
        let count = widest > 7 ? 22 : (widest > 3.5 ? 14 : 8)
        let sign: CGFloat = mirrored ? -1 : 1
        return (0..<count).map { k in
            // Ogni riga arriva fin sotto le due seguenti, non fino al bordo: i colori di mezzo non affiorano sul bordo del nastro.
            let from = -1 + 2 * CGFloat(k) / CGFloat(count), to = min(1, from + 6 / CGFloat(count))
            let path = CGMutablePath()
            path.addLines(between: line.indices.map { Self.off(line[$0], center[$0] + sign * from * half[$0]) }
                            + line.indices.reversed().map { Self.off(line[$0], center[$0] + sign * to * half[$0]) })
            path.closeSubpath()
            let c = Self.stripe(at: from + 1 / CGFloat(count))
            return SparkStroke(path: path, width: 0, tone: c.tone, alpha: 1, towards: c.towards, blend: c.blend)
        }
    }

    /// Il riflesso che percorre un nastro: la sua riga di luce, e intorno un chiarore.
    private func sheen(_ line: [Sample], center: [CGFloat], half: [CGFloat], mirrored: Bool) -> [SparkStroke] {
        let widest = half.max() ?? 0
        let sign: CGFloat = mirrored ? -1 : 1
        func track(_ at: CGFloat) -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: line.indices.map { Self.off(line[$0], center[$0] + sign * at * half[$0]) })
            return path
        }
        let edge = track(-0.4), warm = track(0.55)
        var out = [SparkStroke(path: edge, width: max(0.8, widest * 0.16), tone: Tone.light, alpha: 0.95),
                   SparkStroke(path: warm, width: max(0.7, widest * 0.2), tone: Tone.gold, alpha: 0.8, towards: Tone.light, blend: 0.45)]
        if request.glow {
            out.insert(SparkStroke(path: edge, width: widest * 0.62, tone: Tone.sky, alpha: 0.3), at: 0)
            out.insert(SparkStroke(path: warm, width: widest * 0.7, tone: Tone.gold, alpha: 0.26), at: 0)
        }
        return out
    }

    /// Due nastri intorno alla stessa linea, sfasati di mezzo giro. Ogni pezzo va da un ventre al seguente, con l'incrocio nel mezzo: lì il
    /// nastro che passa davanti si alterna.
    /// `room`: quanto spazio c'è fuori dai nastri per il chiarore; senza, quanto ne vuole.
    private func braid(along points: [CGPoint], amplitude: CGFloat, half: CGFloat, lobe: CGFloat, calm: [CGRect], order: inout Int,
                       rungs: Bool = false, room: CGFloat = .infinity) -> [DecorationPiece] {
        let line = Self.smooth(points, step: half < 4 ? 1.5 : 4)
        guard let length = line.last?.s, length > lobe else { return [] }
        let turns = max(2, (length / lobe).rounded()), pitch = length / turns   // un numero intero di ventri: i capi si chiudono
        let taper = min(lobe * 0.9, length * 0.2)
        func envelope(_ s: CGFloat) -> CGFloat { Self.ease(s / taper) * Self.ease((length - s) / taper) }
        func swing(_ s: CGFloat) -> CGFloat { sin(.pi * s / pitch) }
        // Visto di taglio all'incrocio e di faccia nel ventre: il nastro si stringe e si allarga.
        func breadth(_ s: CGFloat) -> CGFloat { half * (0.42 + 0.58 * abs(swing(s))) * (0.16 + 0.84 * envelope(s)) }
        let first = line.map { amplitude * envelope($0.s) * swing($0.s) }, second = first.map { -$0 }, wide = line.map { breadth($0.s) }
        /// Il contorno di un nastro allargato di `grow` per lato, che può cambiare lungo la strada.
        func outline(_ range: ClosedRange<Int>, _ center: [CGFloat], _ grow: (CGFloat) -> CGFloat) -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: range.map { Self.off(line[$0], center[$0] + wide[$0] + grow(line[$0].s)) }
                            + range.reversed().map { Self.off(line[$0], center[$0] - wide[$0] - grow(line[$0].s)) })
            path.closeSubpath()
            return path
        }
        // Le giunture stanno nei ventri, dove i due nastri sono lontani.
        let cuts = [0] + (1...Int(turns)).map { turn in line.firstIndex { $0.s >= (CGFloat(turn) - 0.5) * pitch } ?? line.count - 1 } + [line.count - 1]
        var pieces: [DecorationPiece] = []
        for turn in 0...Int(turns) {
            let exact = cuts[turn]...cuts[turn + 1]
            guard exact.count > 2 else { continue }
            let firstOnTop = turn.isMultiple(of: 2)
            let below = firstOnTop ? second : first, above = firstOnTop ? first : second
            // Un campione in più per parte: ciò che si dipinge esce dal pezzo, e il ritaglio (`cut`) lo ferma alla giuntura.
            let covered = max(0, exact.lowerBound - 1)...min(line.count - 1, exact.upperBound + 1)
            var rest: [SparkStroke] = []
            if request.glow, room > 0 {
                // Un chiarore che si spegne in cinque passi verso l'esterno: uno solo sembrerebbe un bordo di cartone. Ogni nastro ha il suo
                // colore, sopra o sotto che passi: così alla giuntura non cambia.
                let halo = min(half, room / 1.7)
                for reach: CGFloat in [1.7, 1.25, 0.86, 0.52, 0.24] {
                    let grow = { (s: CGFloat) -> CGFloat in halo * reach * envelope(s) }
                    rest.append(SparkStroke(path: outline(covered, first, grow), width: 0, tone: Tone.royal, alpha: request.isDark ? 0.055 : 0.03, veil: true))
                    rest.append(SparkStroke(path: outline(covered, second, grow), width: 0, tone: Tone.gold, alpha: request.isDark ? 0.035 : 0.045, veil: true))
                }
            }
            if rungs {
                // I pioli, a passo uguale contato dall'incrocio: ogni ventre ne ha gli stessi, negli stessi posti.
                let ladder = CGMutablePath(), step = pitch / 8
                for k in exact.dropLast() where Int((line[k].s + step / 2) / step) != Int((line[k + 1].s + step / 2) / step) && abs(first[k]) > amplitude * 0.5 {
                    ladder.move(to: Self.off(line[k], first[k]))
                    ladder.addLine(to: Self.off(line[k], second[k]))
                }
                rest.append(SparkStroke(path: ladder, width: 0.8, tone: Tone.orange, alpha: 0.75))
            }
            func strip(_ range: ClosedRange<Int>, _ values: [CGFloat]) -> [CGFloat] { Array(values[range]) }
            rest += painted(Array(line[covered]), center: strip(covered, below), half: strip(covered, wide), mirrored: firstOnTop)
            // Un'ombra sottile intorno a quello che passa davanti, che si spegne lontano dall'incrocio: si legge chi sta sopra. Con Riduci
            // trasparenza è un bordo pieno. Si assottiglia col nastro: ai due capi, dove lui finisce in punta, resterebbe un mozzicone.
            let cross = CGFloat(turn) * pitch
            rest.append(SparkStroke(path: outline(covered, above) { s in min(2.4, half * 0.24) * envelope(s) * Self.ease(1 - abs(s - cross) / (pitch * 0.5)) },
                                    width: 0, tone: Tone.deep, alpha: request.glow ? 0.6 : 1))
            rest += painted(Array(line[covered]), center: strip(covered, above), half: strip(covered, wide), mirrored: !firstOnTop)
            // Il riflesso sta sul nastro di sopra, e ai capi si spegne: la luce passa da un incrocio all'altro senza un gradino.
            var light = sheen(Array(line[exact]), center: strip(exact, above), half: strip(exact, wide), mirrored: !firstOnTop)
            if half > 5, envelope(cross) > 0.6, let s = line[exact].min(by: { abs($0.s - cross) < abs($1.s - cross) }) {
                light.append(SparkStroke(path: glint(at: s, reach: min(9, half * 0.8)), width: 0, tone: Tone.light, alpha: 0.95))
            }
            let fades = [Self.fade(line, from: exact.lowerBound, by: pitch * 0.3), Self.fade(line, from: exact.upperBound, by: -pitch * 0.3)]
            let frame = framed(rest.map(\.path) + light.map(\.path), margin: half * 0.4 + 2)
            if worthDrawing(frame, calm) {
                pieces.append(DecorationPiece(role: .arc, frame: frame, rest: rest, light: light, order: order, fades: fades,
                                              cut: Self.cut(line, exact, turn < Int(turns) ? cuts[turn + 1]...cuts[turn + 2] : nil, reach: amplitude + half * 3)))
            }
            order += 1
        }
        return pieces
    }

    /// Il ritaglio di un pezzo: ciò che è pieno entra di mezzo punto in quello che segue, il chiarore no.
    private static func cut(_ line: [Sample], _ own: ClosedRange<Int>, _ next: ClosedRange<Int>?, reach: CGFloat) -> DecorationPiece.Cut {
        DecorationPiece.Cut(solid: region(of: line, own, reach: reach, beyondEnd: 0.5), veil: region(of: line, own, reach: reach, beyondEnd: 0),
                            next: next.map { region(of: line, $0, reach: reach, beyondEnd: 0) })
    }

    /// La zona di un pezzo: la linea allargata di `reach` per parte, tagliata di netto alle giunture, `beyondEnd` punti dopo l'ultima; ai due
    /// capi della linea esce.
    private static func region(of line: [Sample], _ range: ClosedRange<Int>, reach: CGFloat, beyondEnd: CGFloat) -> CGPath {
        func beyond(_ s: Sample, _ along: CGFloat) -> Sample {
            Sample(p: CGPoint(x: s.p.x + s.n.dy * along, y: s.p.y - s.n.dx * along), n: s.n, s: s.s)
        }
        var part = Array(line[range])
        if range.lowerBound == 0, let first = part.first { part.insert(beyond(first, -reach), at: 0) }
        if let last = part.last { part.append(beyond(last, range.upperBound == line.count - 1 ? reach : beyondEnd)) }
        let path = CGMutablePath()
        path.addLines(between: part.map { off($0, reach) } + part.reversed().map { off($0, -reach) })
        path.closeSubpath()
        return path
    }

    /// La sfumatura che accende (o spegne, con `by` negativo) una luce a partire da un punto della linea, nella direzione della linea.
    private static func fade(_ line: [Sample], from index: Int, by distance: CGFloat) -> DecorationPiece.Fade {
        let s = line[index]   // la normale è girata di un quarto rispetto alla direzione
        return DecorationPiece.Fade(from: s.p, to: CGPoint(x: s.p.x + s.n.dy * distance, y: s.p.y - s.n.dx * distance))
    }

    /// I pezzi di una linea lunga circa `span` l'uno. `exact` è il pezzo, `lit` il tratto della sua luce, che esce di `reach` per parte dentro i
    /// vicini, e `fades` le due dissolvenze: dove finisce la luce di uno è già accesa quella dell'altro.
    private static func parts(of line: [Sample], span: CGFloat, reach: CGFloat) -> [(exact: ClosedRange<Int>, lit: ClosedRange<Int>, fades: [DecorationPiece.Fade])] {
        guard let length = line.last?.s, length > 1 else { return [] }
        let count = max(1, Int((length / span).rounded()))
        func index(_ s: CGFloat) -> Int { line.firstIndex { $0.s >= s } ?? line.count - 1 }
        return (0..<count).compactMap { k in
            let lo = length * CGFloat(k) / CGFloat(count), hi = length * CGFloat(k + 1) / CGFloat(count)
            let exact = index(lo)...index(hi), lit = index(max(0, lo - reach))...index(min(length, hi + reach))
            guard exact.count > 2 else { return nil }
            // Ai due capi della linea la luce si accende e si spegne piano: un chiarore largo in punta sembrerebbe una pastiglia.
            return (exact, lit, [fade(line, from: lit.lowerBound, by: reach * (k > 0 ? 2 : 1.2)), fade(line, from: lit.upperBound, by: -reach * (k < count - 1 ? 2 : 1.2))])
        }
    }

    /// Un nastro da solo, che si assottiglia ai capi e respira di larghezza lungo la strada.
    private func ribbon(along points: [CGPoint], half: CGFloat, calm: [CGRect], order: inout Int) -> [DecorationPiece] {
        let line = Self.smooth(points, step: 5)
        guard let length = line.last?.s, length > 40 else { return [] }
        let wide = line.map { half * (0.72 + 0.28 * sin(.pi * $0.s / 250)) * (0.1 + 0.9 * Self.ease($0.s / 150) * Self.ease((length - $0.s) / 150)) }
        var pieces: [DecorationPiece] = []
        for part in Self.parts(of: line, span: 190, reach: 36) {
            let covered = max(0, part.exact.lowerBound - 1)...min(line.count - 1, part.exact.upperBound + 1)
            let rest = painted(Array(line[covered]), center: covered.map { _ in 0 }, half: Array(wide[covered]), mirrored: true)
            let light = sheen(Array(line[part.lit]), center: part.lit.map { _ in 0 }, half: Array(wide[part.lit]), mirrored: true)
            let frame = framed(rest.map(\.path) + light.map(\.path), margin: half * 0.5 + 2)
            if worthDrawing(frame, calm) {
                pieces.append(DecorationPiece(role: .under, frame: frame, rest: rest, light: light, order: order, fades: part.fades,
                                              cut: Self.cut(line, part.exact, nil, reach: half * 3)))
            }
            order += 1
        }
        return pieces
    }

    /// Un lampo di luce sull'incrocio: una scaglia sottile, a punta, stesa lungo il nastro. Mai due tratti in croce: sarebbero un «+», che
    /// nella stessa schermata è il segno di due comandi.
    private func glint(at s: Sample, reach: CGFloat) -> CGPath {
        let along = CGVector(dx: s.n.dy, dy: -s.n.dx), half = reach * 0.16
        func point(_ a: CGFloat, _ b: CGFloat) -> CGPoint { CGPoint(x: s.p.x + along.dx * a + s.n.dx * b, y: s.p.y + along.dy * a + s.n.dy * b) }
        let path = CGMutablePath()
        path.move(to: point(-reach, 0))
        path.addQuadCurve(to: point(reach, 0), control: point(0, half * 2))
        path.addQuadCurve(to: point(-reach, 0), control: point(0, -half * 2))
        path.closeSubpath()
        return path
    }

    // MARK: - Le eliche a filo

    /// Un'elica come il DNA: due fili, uno blu e uno oro, e i pioli che li legano. `rung`: un piolo ogni tanti punti (0 = nessuno).
    private func helix(along points: [CGPoint], amplitude: CGFloat, pitch: CGFloat, rung: CGFloat, calm: [CGRect], order: inout Int) -> [DecorationPiece] {
        let line = Self.smooth(points, step: 2)
        guard let length = line.last?.s, length > pitch else { return [] }
        let strength: CGFloat = full ? 1 : 0.78
        let swing = line.map { amplitude * sin(2 * .pi * $0.s / pitch) * Self.ease($0.s / 40) * Self.ease((length - $0.s) / 40) }
        var pieces: [DecorationPiece] = []
        for part in Self.parts(of: line, span: max(120, pitch), reach: 24) {
            func strand(_ sign: CGFloat, _ range: ClosedRange<Int>) -> CGPath {
                let path = CGMutablePath()
                path.addLines(between: range.map { Self.off(line[$0], sign * swing[$0]) })
                return path
            }
            let blue = strand(1, part.exact), gold = strand(-1, part.exact)
            var rest = [SparkStroke(path: blue, width: full ? 1.7 : 1.1, tone: Tone.royal, alpha: 0.95 * strength),
                        SparkStroke(path: gold, width: full ? 1.7 : 1.1, tone: Tone.gold, alpha: 0.95 * strength)]
            if rung > 0 {
                let ladder = CGMutablePath()
                // Un piolo ogni `rung` punti contati dall'inizio della linea: da un pezzo all'altro il passo non cambia.
                for j in part.exact.dropLast() where Int(line[j].s / rung) != Int(line[j + 1].s / rung) && abs(swing[j]) > amplitude * 0.3 {
                    ladder.move(to: Self.off(line[j], swing[j]))
                    ladder.addLine(to: Self.off(line[j], -swing[j]))
                }
                rest.insert(SparkStroke(path: ladder, width: 0.8, tone: Tone.orange, alpha: 0.6 * strength, towards: Tone.sky, blend: 0.3), at: 0)
            }
            var light: [SparkStroke] = []
            if full {
                let cool = strand(1, part.lit), warm = strand(-1, part.lit)
                light = [SparkStroke(path: cool, width: 1, tone: Tone.sky, alpha: 0.95), SparkStroke(path: warm, width: 1, tone: Tone.light, alpha: request.isDark ? 0.95 : 0.6)]
                if request.glow {
                    light.insert(SparkStroke(path: cool, width: 5, tone: Tone.royal, alpha: 0.2), at: 0)
                    light.insert(SparkStroke(path: warm, width: 5, tone: Tone.gold, alpha: 0.2), at: 0)
                }
            }
            let frame = framed(rest.map(\.path) + light.map(\.path), margin: 4)
            if worthDrawing(frame, calm) {
                pieces.append(DecorationPiece(role: full ? .arc : .field, frame: frame, rest: rest, light: light, order: order, fades: part.fades))
            }
            order += 1
        }
        return pieces
    }

    // MARK: - I reticoli e i fili

    /// Un reticolo: onde sottili tutte uguali e sfasate, che incrociandosi fanno una rete. Sfuma ai capi, dal blu all'oro.
    private func lattice(from a: CGPoint, to b: CGPoint, half: CGFloat, calm: [CGRect]) -> [DecorationPiece] {
        let line = Self.smooth([a, b], step: 3)
        guard let length = line.last?.s, length > 60 else { return [] }
        let waves = full ? 9 : 5, wavelength = max(58, half * 5.2), alpha: CGFloat = full ? 0.72 : 0.5
        // Un pezzo solo: è una striscia bassa e dritta, e in pezzi si vedrebbero le giunture.
        let rest = (0..<waves).map { j -> SparkStroke in
            let phase = 2 * .pi * CGFloat(j) / CGFloat(waves)
            let path = CGMutablePath()
            path.addLines(between: line.map { s in
                // Un fuso: largo nel mezzo, chiuso ai capi; e respira piano, così la rete non è un nastro dritto.
                let open = Self.ease(s.s / (length * 0.45)) * Self.ease((length - s.s) / (length * 0.3))
                return Self.off(s, half * open * (0.72 + 0.28 * sin(s.s / wavelength * 1.3)) * sin(2 * .pi * s.s / wavelength + phase))
            })
            let warm = j.isMultiple(of: 2)
            return SparkStroke(path: path, width: full ? 0.8 : 0.65, tone: warm ? Tone.gold : Tone.royal, alpha: alpha, towards: warm ? Tone.orange : Tone.sky,
                               sweep: .init(from: a, to: b, endAlpha: alpha))
        }
        let frame = framed(rest.map(\.path), margin: 2)
        return worthDrawing(frame, calm) ? [DecorationPiece(role: .field, frame: frame, rest: rest, light: [], order: 0)] : []
    }

    /// I fili che girano larghi intorno ai nastri, ognuno col suo passo: celesti all'inizio, d'oro alla fine.
    private func filaments(along points: [CGPoint], reach: CGFloat, calm: [CGRect]) -> [DecorationPiece] {
        let line = Self.smooth(points, step: 2.5)
        guard let length = line.last?.s else { return [] }
        // Quanti giri lungo tutta la strada: su uno schermo stretto meno, così le curve restano larghe.
        let ease = min(1, length / 900)
        let threads: [(turns: CGFloat, phase: CGFloat, size: CGFloat, width: CGFloat)] = [
            (3.0, 0.3, 1.0, 0.9), (3.7, 1.7, 0.86, 0.75), (4.6, 2.9, 1.14, 0.7), (2.3, 4.2, 1.25, 0.8), (5.4, 5.3, 0.7, 0.6), (6.1, 0.9, 1.05, 0.55),
        ].map { ($0.0 * (0.35 + 0.65 * ease), $0.1, $0.2, $0.3) }
        // Il celeste si spegne entro la metà della strada, e da lì si accende l'oro: insieme, mescolati o uno sull'altro, darebbero un grigio
        // verde. Ogni pezzo finisce sul campione da cui comincia il seguente.
        let start = line[0].p, end = line[line.count - 1].p
        func along(_ t: CGFloat) -> CGPoint { CGPoint(x: start.x + (end.x - start.x) * t, y: start.y + (end.y - start.y) * t) }
        func fading(_ path: CGPath, _ width: CGFloat, _ alpha: CGFloat) -> [SparkStroke] {
            [SparkStroke(path: path, width: width, tone: Tone.sky, alpha: alpha, sweep: .init(from: along(0.24), to: along(0.51), endAlpha: 0)),
             SparkStroke(path: path, width: width, tone: Tone.gold, alpha: 0, sweep: .init(from: along(0.49), to: along(0.76), endAlpha: alpha))]
        }
        let span: CGFloat = 200, parts = max(1, Int((length / span).rounded(.up)))
        let cuts = (0...parts).map { k in line.firstIndex { $0.s >= CGFloat(k) * span } ?? line.count - 1 }
        return (0..<parts).compactMap { k in
            guard cuts[k + 1] > cuts[k] + 1 else { return nil }
            let part = line[cuts[k]...cuts[k + 1]]
            var rest: [SparkStroke] = []
            for t in threads {
                let path = CGMutablePath()
                path.addLines(between: part.map { s in
                    let open = Self.ease(s.s / 130) * Self.ease((length - s.s) / 130)
                    let turn = 2 * .pi * t.turns * s.s / length + t.phase
                    return Self.off(s, reach * t.size * open * (sin(turn) + 0.35 * sin(turn * 1.9 + t.phase)))
                })
                rest += fading(path, t.width, 0.66)
            }
            if request.glow { rest.insert(contentsOf: fading(rest[0].path, 4, 0.12), at: 0) }
            let frame = framed(rest.map(\.path), margin: 3)
            guard worthDrawing(frame, calm) else { return nil }
            return DecorationPiece(role: .field, frame: frame, rest: rest, light: [], order: 0)
        }
    }

    // MARK: - L'aurora

    /// Tre veli: uno alto e azzurro all'inizio, uno alto e dorato alla fine, uno largo nella parte bassa che passa dal blu all'oro.
    private func curtains(top: CGFloat, calm: [CGRect]) -> [DecorationPiece] {
        let w = size.width, h = size.height
        let dark = request.isDark
        // `gap`: dove il velo si apre e lascia vedere il buio (o il chiaro) della pagina.
        func veil(x: ClosedRange<CGFloat>, foot: CGFloat, height: CGFloat, sway: CGFloat, seed: CGFloat, strength: CGFloat, order: Int,
                  gap: CGFloat? = nil, tint: (CGFloat) -> (Int, Int, CGFloat)) -> DecorationPiece? {
            let step: CGFloat = 3
            var columns: [AuroraColumn] = []
            var at = x.lowerBound
            while at < x.upperBound {
                let t = (at - x.lowerBound) / (x.upperBound - x.lowerBound)
                // Righe di luce di larghezze diverse, da onde che non tornano mai insieme; ai lati il velo si spegne.
                let streak = 0.5 + 0.2 * sin(at * 0.071 + seed) + 0.17 * sin(at * 0.173 + seed * 2.1) + 0.13 * sin(at * 0.411 + seed * 3.7)
                let open = gap.map { 1 - 0.94 * exp(-pow((t - $0) / 0.1, 2)) } ?? 1
                let edge = Self.ease(t / 0.22) * Self.ease((1 - t) / 0.22) * open
                let base = foot + sway * sin(t * 5.1 + seed) + sway * 0.4 * sin(t * 12.7 + seed * 1.6)
                let tall = height * (0.7 + 0.3 * sin(t * 7.3 + seed * 0.7))
                let c = tint(t)
                columns.append(AuroraColumn(rect: CGRect(x: at, y: base - tall, width: step, height: tall), tone: c.0, towards: c.1, blend: c.2,
                                            alpha: max(0, strength * streak * edge)))
                at += step
            }
            let frame = columns.map(\.rect).reduce(CGRect.null) { $0.union($1) }.intersection(CGRect(origin: .zero, size: size)).integral
            guard worthDrawing(frame, calm) else { return nil }
            return DecorationPiece(role: .curtain, frame: frame, rest: [], light: [], order: order, columns: columns)
        }
        let sky = max(h * 0.2, 120)
        return [
            veil(x: 0...(w * 0.5), foot: top + sky * 0.92, height: sky * 0.9, sway: h * 0.018, seed: 1.3, strength: dark ? 0.41 : 0.3, order: 0) {
                (Tone.royal, Tone.sky, 0.25 + 0.6 * $0)
            },
            veil(x: (w * 0.52)...w, foot: top + sky * 1.02, height: sky * 0.95, sway: h * 0.02, seed: 4.1, strength: dark ? 0.32 : 0.34, order: 1) {
                (Tone.gold, Tone.orange, 0.15 + 0.5 * $0)
            },
            // Il blu diventa oro a metà strada, dove il velo si apre: mescolati direttamente darebbero un grigio.
            veil(x: 0...w, foot: h * 0.99, height: h * 0.33, sway: h * 0.026, seed: 2.6, strength: dark ? 0.37 : 0.3, order: 2, gap: 0.46) { t in
                t < 0.46 ? (Tone.royal, Tone.sky, t / 0.46 * 0.75) : (Tone.gold, Tone.orange, (t - 0.46) / 0.54 * 0.7)
            },
        ].compactMap { $0 }
    }
}
