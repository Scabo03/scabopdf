//
//  AcidScene.swift
//  ScaboAtmosphere — l'atmosfera ACIDO (decisione 48; terza tappa, 22 dicembre 2026): linee, curve, sagome gassose e fumose, filamenti e segni
//  alchemici. I colori sono il verde petrolio, la giada, il verde acqua, il verde acido e il lime.
//
//  ── Come nasce ───────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//   1. I VAPORI: aloni larghi e tenui, verde acido da una parte e verde acqua dall'altra, e un fumo che sale dal fondo a sinistra.
//   2. I RAGGI: veli di colonne inclinate che salgono da destra verso sinistra, come la luce che entra di sbieco.
//   3. Le LAME: mezzelune lucide lungo una linea che ondeggia, verde acqua col dorso lime; una lama lunga e sottile passa sotto e le attraversa.
//      Su ogni lama un riflesso, e la luce passa da una lama all'altra, piano.
//   4. I FASCI: due o tre fili sottili e paralleli che attraversano la parte alta, ora più vicini ora più lontani.
//   5. Gli ARCHI di cornice, ai due angoli in basso: mai un rettangolo intorno a qualcosa, e a destra niente guida verticale, perché lì il
//      sistema disegna l'indicatore di scorrimento.
//   6. I SEGNI alchemici, piccoli e tenui, nelle parti vuote: la luna e il segno dell'acqua, fatti solo di curve. Mai croci, mai cerchi col
//      punto, mai triangoli: un «+» è un comando, un cerchio col punto sembra un pulsante d'opzione, un triangolo un indicatore d'apertura.
//
//  Il respiro è quasi solo di luminosità, più lento di quello dell'Ambra. Il livello «discrete» ha un fascio di fili e il profilo di una lama,
//  senza vapori, senza raggi, senza segni e fermo.
//

import CoreGraphics
import Foundation
import ScaboCore

struct AcidScene {
    let request: DecorationRequest
    private var full: Bool { request.level == .full }
    private var size: CGSize { request.size }
    private typealias Sample = AmberScene.Sample

    /// I toni della tavolozza, nell'ordine di `AcidPalette`.
    enum Tone { static let deep = 0, jade = 1, aqua = 2, acid = 3, lime = 4, light = 5 }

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
        // Dove finisce la parte calma in cima (comandi e titolo, a tutta larghezza) e dove comincia quella in fondo (la barra delle schede).
        let top = calm.filter { $0.minY < h * 0.2 && $0.width > w * 0.5 }.map(\.maxY).max() ?? 0
        // Il pavimento è solo una zona che tocca il bordo in basso (la barra delle schede): la scritta di una lista vuota, larga e in basso, non
        // deve far salire il disegno quando compare (terza passata di revisione).
        let floor = calm.filter { $0.minY > h * 0.6 && $0.width > w * 0.5 && $0.maxY >= h - 1 }.map(\.minY).min() ?? h
        let inner = min(w * 0.2, sideMargin + 6)
        var pieces: [DecorationPiece] = []
        var order = 0

        guard full else {
            // Discreto: un fascio di tre fili e il profilo di una lama, fermi.
            pieces += bundle(along: [CGPoint(x: w * 0.3, y: floor * 0.93), CGPoint(x: w * 0.62, y: floor * 0.885), CGPoint(x: w + 20, y: floor * 0.905)],
                             gap: max(3, min(5, short * 0.006)), calm: calm, fadeIn: true)
            let spine = AmberScene.smooth([CGPoint(x: w * 0.5, y: floor * 0.965), CGPoint(x: w * 0.72, y: floor * 0.945), CGPoint(x: w * 0.94, y: floor * 0.955)], step: 2)
            pieces += outlineBlade(spine, belly: max(6, min(12, short * 0.014)), side: -1, calm: calm)
            return DecorationDrawing(size: size, pieces: pieces, auras: [], calm: calm)
        }

        if request.glow { pieces += curtains(top: top, floor: floor, calm: calm) }
        // I fasci in alto, sotto il titolo: uno lungo che scende verso destra, uno più corto che lo segue.
        let gap = max(3.2, min(6, short * 0.0068))
        pieces += bundle(along: [CGPoint(x: -20, y: top + h * 0.07), CGPoint(x: w * 0.28, y: top + h * 0.1), CGPoint(x: w * 0.55, y: top + h * 0.2),
                                 CGPoint(x: w * 0.8, y: top + h * 0.24), CGPoint(x: w + 20, y: top + h * 0.34)], gap: gap, calm: calm)
        pieces += bundle(along: [CGPoint(x: w * 0.36, y: top + h * 0.05), CGPoint(x: w * 0.62, y: top + h * 0.13), CGPoint(x: w + 20, y: top + h * 0.16)],
                         gap: gap * 0.8, calm: calm, threads: 2, fadeIn: true)
        // La lama lunga e sottile: passa sotto le altre, da in basso a sinistra a metà altezza a destra.
        let belly = max(9, min(28, short * 0.034))
        let long = AmberScene.smooth([CGPoint(x: inner, y: floor * 0.9), CGPoint(x: w * 0.3, y: floor * 0.86), CGPoint(x: w * 0.58, y: floor * 0.71),
                                      CGPoint(x: w - inner, y: floor * 0.5)], step: 3)
        pieces += blade(long, belly: belly * 0.42, hollow: 0.5, side: 1, calm: calm, order: &order, role: .under)
        // Tre lame lungo una linea che ondeggia: si toccano di punta, e il dorso di ciascuna sta sul lato opposto a quello della vicina.
        let spine = AmberScene.smooth([CGPoint(x: inner, y: floor * 0.58), CGPoint(x: w * 0.24, y: floor * 0.6), CGPoint(x: w * 0.46, y: floor * 0.69),
                                       CGPoint(x: w * 0.72, y: floor * 0.66), CGPoint(x: w - inner, y: floor * 0.79)], step: 3)
        var meeting: CGPoint?
        if let length = spine.last?.s, length > 120 {
            let spans: [(CGFloat, CGFloat, CGFloat)] = [(0.02, 0.33, 1), (0.36, 0.66, -1), (0.69, 0.98, 1)]
            for (from, to, side) in spans {
                let part = spine.filter { $0.s >= length * from && $0.s <= length * to }
                pieces += blade(part, belly: belly, hollow: 0.34, side: side, calm: calm, order: &order)
            }
            meeting = spine.first { $0.s >= length * 0.675 }?.p
        }
        pieces += cornerArcs(side: side, floor: floor, calm: calm)
        pieces += signs(short: short, calm: calm, avoid: pieces.filter { $0.role == .arc || $0.role == .under }.map(\.frame))
        let dark = request.isDark
        var auras: [DecorationAura] = []
        if request.glow {
            auras = [
                DecorationAura(center: CGPoint(x: w * 0.02, y: h * 0.88), radius: short * 0.62, tone: Tone.acid, alpha: dark ? 0.17 : 0.13, stretch: 1.3),
                DecorationAura(center: CGPoint(x: w * 0.98, y: h * 0.1), radius: short * 0.56, tone: Tone.aqua, alpha: dark ? 0.2 : 0.14, stretch: 1.4),
                // Il petrolio al centro scurisce gli scuri; sui chiari farebbe una macchia grigia, e lì è appena un velo.
                DecorationAura(center: CGPoint(x: w * 0.45, y: h * 0.5), radius: short * 0.5, tone: Tone.deep, alpha: dark ? 0.4 : 0.05, stretch: 1.7),
            ]
            // Un bagliore piccolo dove due lame si toccano di punta: solo sugli scuri, dove la luce si vede.
            if dark, let meeting { auras.append(DecorationAura(center: meeting, radius: short * 0.09, tone: Tone.light, alpha: 0.1, stretch: 1.2)) }
        }
        return DecorationDrawing(size: size, pieces: pieces, auras: auras, calm: calm)
    }

    // MARK: - La riga fra due sezioni

    private func divider(calm: [CGRect]) -> DecorationDrawing {
        let w = size.width, mid = size.height / 2
        var pieces: [DecorationPiece] = [], order = 0
        let line = AmberScene.smooth([CGPoint(x: -4, y: mid), CGPoint(x: w + 4, y: mid)], step: 1.5)
        guard let length = line.last?.s, length > 40 else { return DecorationDrawing(size: size, pieces: [], auras: [], calm: calm) }
        if full {
            // Lame sottili, ora sopra ora sotto la linea, che si toccano di punta; e due fili che le accompagnano. Tutto dentro la riga, che
            // nell'app è alta 13-15 punti: sopra e sotto non sfuma.
            let count = max(2, Int((length / 170).rounded()))
            for k in 0..<count {
                let from = length * CGFloat(k) / CGFloat(count), to = length * CGFloat(k + 1) / CGFloat(count)
                let part = line.filter { $0.s >= from + 3 && $0.s <= to - 3 }
                pieces += blade(part, belly: min(4.2, mid * 0.6), hollow: 0.3, side: k.isMultiple(of: 2) ? 1 : -1, calm: calm, order: &order, room: mid * 0.3)
            }
            pieces += bundle(along: [CGPoint(x: -4, y: mid), CGPoint(x: w + 4, y: mid)], gap: min(2.6, mid * 0.36), calm: calm, threads: 2, lens: true)
        } else {
            pieces += bundle(along: [CGPoint(x: -4, y: mid), CGPoint(x: w + 4, y: mid)], gap: min(2.4, mid * 0.34), calm: calm, threads: 2, lens: true)
        }
        return DecorationDrawing(size: size, pieces: pieces, auras: [], calm: calm)
    }

    // MARK: - Attrezzi

    private func framed(_ paths: [CGPath], margin: CGFloat) -> CGRect {
        paths.map(\.boundingBoxOfPath).filter { !$0.isNull }.reduce(CGRect.null) { $0.union($1) }
            .insetBy(dx: -margin, dy: -margin).intersection(CGRect(origin: .zero, size: size)).integral
    }

    private func worthDrawing(_ frame: CGRect, _ calm: [CGRect]) -> Bool {
        !frame.isNull && frame.width > 2 && frame.height > 2 && !calm.contains { $0.contains(frame) }
    }

    private static func off(_ s: Sample, _ offset: CGFloat) -> CGPoint { CGPoint(x: s.p.x + s.n.dx * offset, y: s.p.y + s.n.dy * offset) }

    // MARK: - Le lame

    /// Quanto si gonfia una lama a metà della sua lunghezza `t` (da 0 a 1): zero alle punte, che sono affilate.
    private static func swell(_ t: CGFloat) -> CGFloat { pow(max(0, sin(CGFloat.pi * min(1, max(0, t)))), 1.25) }

    /// I colori di una lama dal taglio (0) al dorso (1): il petrolio, la giada, il verde acqua, il verde acido e, sul dorso, il lime.
    private static let bands: [(at: CGFloat, tone: Int)] = [
        (0, Tone.deep), (0.14, Tone.jade), (0.42, Tone.aqua), (0.66, Tone.aqua), (0.86, Tone.acid), (1, Tone.lime),
    ]

    private static func band(at u: CGFloat) -> (tone: Int, towards: Int, blend: CGFloat) {
        for k in 1..<bands.count where u <= bands[k].at {
            let a = bands[k - 1], b = bands[k]
            return (a.tone, b.tone, (u - a.at) / max(0.001, b.at - a.at))
        }
        return (Tone.lime, Tone.lime, 0)
    }

    /// Una lama a mezzaluna lungo `line`: il dorso si gonfia di `belly` dalla parte di `side`, il taglio di `belly * hollow`; fra i due la lama
    /// è dipinta a fasce, dal petrolio del taglio al lime del dorso. Il riflesso corre vicino al dorso e respira.
    /// `room`: quanto spazio c'è intorno per il chiarore.
    private func blade(_ line: [Sample], belly: CGFloat, hollow: CGFloat, side: CGFloat, calm: [CGRect], order: inout Int,
                       role: DecorationPiece.Role = .arc, room: CGFloat = .infinity) -> [DecorationPiece] {
        guard line.count > 3, let first = line.first?.s, let last = line.last?.s, last - first > 12 else { return [] }
        let length = last - first
        let swell = line.map { Self.swell(($0.s - first) / length) }
        /// Il punto alla quota `u` fra il taglio (0) e il dorso (1); oltre 1 o sotto 0 si esce dalla lama.
        func at(_ k: Int, _ u: CGFloat) -> CGPoint {
            let edge = hollow * belly * swell[k], back = belly * swell[k]
            return Self.off(line[k], side * (edge + (back - edge) * u))
        }
        func track(_ u: CGFloat) -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: line.indices.map { at($0, u) })
            return path
        }
        var rest: [SparkStroke] = []
        if request.glow, room > 0 {
            // Un chiarore di giada intorno, che si spegne in tre passi.
            let halo = min(belly * 0.5, room)
            for reach: CGFloat in [1, 0.62, 0.3] {
                let path = CGMutablePath()
                path.addLines(between: line.indices.map { Self.off(line[$0], side * (belly * swell[$0] + halo * reach * swell[$0])) }
                                + line.indices.reversed().map { Self.off(line[$0], side * (hollow * belly * swell[$0] - halo * reach * swell[$0])) })
                path.closeSubpath()
                rest.append(SparkStroke(path: path, width: 0, tone: Tone.jade, alpha: request.isDark ? 0.07 : 0.05, veil: true))
            }
        }
        // Le fasce: ognuna arriva fin sotto le due seguenti, così fra una e l'altra non resta mai una fessura.
        let count = belly > 10 ? 14 : (belly > 5 ? 9 : 6)
        for k in 0..<count {
            let from = CGFloat(k) / CGFloat(count), to = min(1, from + 3 / CGFloat(count))
            let path = CGMutablePath()
            path.addLines(between: line.indices.map { at($0, from) } + line.indices.reversed().map { at($0, to) })
            path.closeSubpath()
            let c = Self.band(at: from + 0.5 / CGFloat(count))
            rest.append(SparkStroke(path: path, width: 0, tone: c.tone, alpha: 1, towards: c.towards, blend: c.blend))
        }
        // Il filo del dorso e l'ombra sottile del taglio.
        rest.append(SparkStroke(path: track(1), width: max(0.7, min(1.3, belly * 0.06)), tone: Tone.lime, alpha: 0.95))
        rest.append(SparkStroke(path: track(-0.05), width: max(0.6, min(1, belly * 0.04)), tone: Tone.deep, alpha: request.glow ? 0.7 : 1))
        // Il riflesso: una riga chiara vicino al dorso, e intorno un chiarore verde acido. Alle punte si spegne.
        var light = [SparkStroke(path: track(0.8), width: max(0.6, min(1.6, belly * 0.09)), tone: Tone.light, alpha: request.isDark ? 0.9 : 0.75)]
        if request.glow { light.insert(SparkStroke(path: track(0.72), width: max(1.5, belly * 0.4), tone: Tone.acid, alpha: 0.22), at: 0) }
        let fades = [Self.fade(line, from: 0, by: length * 0.32), Self.fade(line, from: line.count - 1, by: -length * 0.32)]
        let frame = framed(rest.map(\.path) + light.map(\.path), margin: 3)
        defer { order += 1 }
        guard worthDrawing(frame, calm) else { return [] }
        return [DecorationPiece(role: role, frame: frame, rest: rest, light: light, order: order, fades: fades)]
    }

    /// Il profilo di una lama, a filo: il dorso e il taglio, sottili e fermi (il livello discreto).
    private func outlineBlade(_ line: [Sample], belly: CGFloat, side: CGFloat, calm: [CGRect]) -> [DecorationPiece] {
        guard line.count > 3, let first = line.first?.s, let last = line.last?.s, last - first > 12 else { return [] }
        let length = last - first
        func edge(_ amount: CGFloat) -> CGPath {
            let path = CGMutablePath()
            path.addLines(between: line.map { Self.off($0, side * belly * amount * Self.swell(($0.s - first) / length)) })
            return path
        }
        let rest = [SparkStroke(path: edge(1), width: 1, tone: Tone.acid, alpha: 0.8), SparkStroke(path: edge(0.4), width: 0.8, tone: Tone.aqua, alpha: 0.7)]
        let frame = framed(rest.map(\.path), margin: 2)
        return worthDrawing(frame, calm) ? [DecorationPiece(role: .field, frame: frame, rest: rest, light: [], order: 0)] : []
    }

    /// La dissolvenza che accende (o spegne, con `by` negativo) una luce a partire da un punto della linea, nella direzione della linea.
    private static func fade(_ line: [Sample], from index: Int, by distance: CGFloat) -> DecorationPiece.Fade {
        let s = line[index]
        return DecorationPiece.Fade(from: s.p, to: CGPoint(x: s.p.x + s.n.dy * distance, y: s.p.y - s.n.dx * distance))
    }

    // MARK: - I fasci di fili

    /// Due o tre fili paralleli lungo una curva, che si avvicinano e si allontanano piano. Con `lens` si toccano ai due capi, come il profilo di
    /// una lente. Il capo di destra sta sempre fuori dalla schermata; quello di sinistra anche, oppure, con `fadeIn`, i fili si accendono nei
    /// primi 140 punti: un filo che comincia di colpo a metà schermata sembra spezzato.
    private func bundle(along points: [CGPoint], gap: CGFloat, calm: [CGRect], threads: Int = 3, lens: Bool = false, fadeIn: Bool = false) -> [DecorationPiece] {
        let line = AmberScene.smooth(points, step: 3)
        guard let length = line.last?.s, length > 40 else { return [] }
        let strength: CGFloat = full ? 1 : 0.8
        let specs: [(offset: CGFloat, width: CGFloat, tone: Int, towards: Int, alpha: CGFloat)] = threads == 2
            ? [(-0.5, 0.7, Tone.aqua, Tone.lime, 0.7), (0.5, 0.6, Tone.lime, Tone.aqua, 0.6)]
            : [(-1, 0.8, Tone.aqua, Tone.acid, 0.75), (0, 0.6, Tone.lime, Tone.light, 0.6), (1, 0.7, Tone.jade, Tone.aqua, 0.7)]
        func spread(_ s: CGFloat) -> CGFloat {
            lens ? sin(.pi * min(1, max(0, s / length))) : (0.62 + 0.38 * sin(2 * .pi * s / max(260, length * 0.7) + 0.8))
        }
        // In pezzi di circa trecento punti: un pezzo solo, lungo tutta la schermata, sarebbe un'immagine grande e quasi vuota.
        let span: CGFloat = 300, parts = max(1, Int((length / span).rounded(.up)))
        let cuts = (0...parts).map { k in line.firstIndex { $0.s >= CGFloat(k) * length / CGFloat(parts) } ?? line.count - 1 }
        return (0..<parts).compactMap { k in
            guard cuts[k + 1] > cuts[k] + 1 else { return nil }
            let part = line[cuts[k]...cuts[k + 1]]
            let start = line[0].p, end = line[line.count - 1].p
            // Con `fadeIn` la sfumatura va dal capo, spento, a 140 punti più in là lungo la linea, acceso; senza, dal tono del filo al suo
            // compagno, lungo tutta la strada.
            let lit = line.first { $0.s >= 140 }?.p ?? end
            let rest = specs.map { t -> SparkStroke in
                let path = CGMutablePath()
                path.addLines(between: part.map { Self.off($0, t.offset * gap * spread($0.s)) })
                return fadeIn
                    ? SparkStroke(path: path, width: t.width, tone: t.tone, alpha: 0, towards: t.tone, sweep: .init(from: start, to: lit, endAlpha: t.alpha * strength))
                    : SparkStroke(path: path, width: t.width, tone: t.tone, alpha: t.alpha * strength, towards: t.towards,
                                  sweep: .init(from: start, to: end, endAlpha: t.alpha * strength))
            }
            let frame = framed(rest.map(\.path), margin: 2)
            guard worthDrawing(frame, calm) else { return nil }
            return DecorationPiece(role: .field, frame: frame, rest: rest, light: [], order: 0)
        }
    }

    // MARK: - Gli archi di cornice

    /// Agli angoli in basso, due archi a filo: a sinistra sale nel margine e gira verso il centro, lime; a destra gira appena, verde acqua, perché
    /// lì il sistema disegna l'indicatore di scorrimento. Sfumano verso i capi.
    private func cornerArcs(side: CGFloat, floor: CGFloat, calm: [CGRect]) -> [DecorationPiece] {
        let w = size.width, h = size.height
        let bottom = floor - max(8, side * 1.4), r = max(18, min(42, min(w, h) * 0.05))
        guard bottom - r > h * 0.4 else { return [] }
        var pieces: [DecorationPiece] = []
        // A sinistra: dal basso sale nel margine fino a metà schermata, e dall'angolo corre in basso verso il centro. Due tratti che si toccano
        // all'uscita della curva, ciascuno con la sua sfumatura: uno solo, con due sfumature sopra, raddoppierebbe.
        let rising = CGMutablePath()
        rising.move(to: CGPoint(x: side, y: h * 0.48))
        rising.addLine(to: CGPoint(x: side, y: bottom - r))
        rising.addQuadCurve(to: CGPoint(x: side + r, y: bottom), control: CGPoint(x: side, y: bottom))
        let running = CGMutablePath()
        running.move(to: CGPoint(x: side + r, y: bottom))
        running.addLine(to: CGPoint(x: w * 0.28, y: bottom))
        var left = [SparkStroke(path: rising, width: 1.1, tone: Tone.lime, alpha: 0, towards: Tone.lime,
                                sweep: .init(from: CGPoint(x: side, y: h * 0.48), to: CGPoint(x: side, y: bottom - r), endAlpha: 0.85)),
                    SparkStroke(path: running, width: 1.1, tone: Tone.lime, alpha: 0.85, towards: Tone.aqua,
                                sweep: .init(from: CGPoint(x: side + r, y: bottom), to: CGPoint(x: w * 0.28, y: bottom), endAlpha: 0))]
        if request.glow {
            left.insert(SparkStroke(path: rising, width: 5, tone: Tone.acid, alpha: 0, towards: Tone.acid,
                                    sweep: .init(from: CGPoint(x: side, y: h * 0.48), to: CGPoint(x: side, y: bottom - r), endAlpha: request.isDark ? 0.1 : 0.08)), at: 0)
        }
        let leftFrame = framed([rising, running], margin: 4)
        if worthDrawing(leftFrame, calm) { pieces.append(DecorationPiece(role: .field, frame: leftFrame, rest: left, light: [], order: 0)) }
        // A destra: un arco basso, che sale di poco.
        let rise = min(40, r * 1.2)
        let hook = CGMutablePath()
        hook.move(to: CGPoint(x: w * 0.76, y: bottom))
        hook.addLine(to: CGPoint(x: w - side - r, y: bottom))
        hook.addQuadCurve(to: CGPoint(x: w - side, y: bottom - rise), control: CGPoint(x: w - side, y: bottom))
        var right = [SparkStroke(path: hook, width: 1.1, tone: Tone.aqua, alpha: 0, towards: Tone.aqua,
                                 sweep: .init(from: CGPoint(x: w * 0.76, y: bottom), to: CGPoint(x: w - side - r, y: bottom), endAlpha: 0.85))]
        if request.glow {
            right.insert(SparkStroke(path: hook, width: 5, tone: Tone.aqua, alpha: 0, towards: Tone.aqua,
                                     sweep: .init(from: CGPoint(x: w * 0.76, y: bottom), to: CGPoint(x: w - side - r, y: bottom), endAlpha: request.isDark ? 0.1 : 0.08)), at: 0)
        }
        let rightFrame = framed([hook], margin: 4)
        if worthDrawing(rightFrame, calm) { pieces.append(DecorationPiece(role: .field, frame: rightFrame, rest: right, light: [], order: 0)) }
        return pieces
    }

    // MARK: - I segni

    /// Tre o quattro segni piccoli nelle parti vuote, lontani dalle zone calme e dalle lame: la luna e il segno dell'acqua (due onde corte
    /// parallele). A filo, tenui, fatti solo di curve. Niente che abbia una direzione: un triangolo in giù sembra un indicatore d'apertura, uno
    /// in su una freccia d'ordinamento (prima passata di revisione); niente croci né cerchi col punto.
    private func signs(short: CGFloat, calm: [CGRect], avoid: [CGRect]) -> [DecorationPiece] {
        let w = size.width, h = size.height
        let r = max(6, min(10, short * 0.012))
        let spots: [(CGFloat, CGFloat)] = [(0.16, 0.34), (0.84, 0.44), (0.58, 0.47), (0.32, 0.5), (0.9, 0.64), (0.12, 0.7), (0.68, 0.3)]
        let tone = request.isDark ? Tone.lime : Tone.jade
        var placed: [DecorationPiece] = []
        for (k, spot) in spots.enumerated() where placed.count < 4 {
            let c = CGPoint(x: w * spot.0, y: h * spot.1)
            let room = CGRect(x: c.x - r * 2.2, y: c.y - r * 2.2, width: r * 4.4, height: r * 4.4)
            guard CGRect(origin: .zero, size: size).contains(room), !calm.contains(where: { $0.intersects(room) }),
                  !avoid.contains(where: { $0.intersects(room) }), !placed.contains(where: { $0.frame.intersects(room) }) else { continue }
            let path = CGMutablePath()
            if k.isMultiple(of: 2) {
                // La luna: due archi che si toccano alle punte, senza niente dentro.
                path.addArc(center: c, radius: r, startAngle: .pi * 0.3, endAngle: .pi * 1.7, clockwise: false)
                path.addQuadCurve(to: CGPoint(x: c.x + r * cos(.pi * 0.3), y: c.y + r * sin(.pi * 0.3)), control: CGPoint(x: c.x - r * 0.15, y: c.y))
            } else {
                // L'acqua: due onde corte, una sopra l'altra, ciascuna di due mezze curve.
                for dy in [-r * 0.32, r * 0.32] {
                    path.move(to: CGPoint(x: c.x - r, y: c.y + dy))
                    path.addQuadCurve(to: CGPoint(x: c.x, y: c.y + dy), control: CGPoint(x: c.x - r * 0.5, y: c.y + dy - r * 0.42))
                    path.addQuadCurve(to: CGPoint(x: c.x + r, y: c.y + dy), control: CGPoint(x: c.x + r * 0.5, y: c.y + dy + r * 0.42))
                }
            }
            let rest = [SparkStroke(path: path, width: 0.9, tone: tone, alpha: request.isDark ? 0.42 : 0.5)]
            let frame = framed([path], margin: 2)
            if worthDrawing(frame, calm) { placed.append(DecorationPiece(role: .field, frame: frame, rest: rest, light: [], order: 0)) }
        }
        return placed
    }

    // MARK: - Raggi e fumi

    /// I raggi: colonne inclinate che salgono da in basso a destra verso sinistra e si spengono salendo; e un fumo dritto, basso, a sinistra.
    private func curtains(top: CGFloat, floor: CGFloat, calm: [CGRect]) -> [DecorationPiece] {
        let w = size.width, h = size.height, dark = request.isDark
        func veil(x: ClosedRange<CGFloat>, foot: CGFloat, height: CGFloat, lean: CGFloat, seed: CGFloat, strength: CGFloat, order: Int,
                  sharp: CGFloat, tint: (CGFloat) -> (Int, Int, CGFloat)) -> DecorationPiece? {
            let step: CGFloat = 3
            var columns: [AuroraColumn] = []
            var at = x.lowerBound
            while at < x.upperBound {
                let t = (at - x.lowerBound) / (x.upperBound - x.lowerBound)
                // Fasci di luce separati: un'onda lenta alzata a potenza, così fra un raggio e l'altro resta il buio.
                let wave = 0.5 + 0.5 * sin(at * 0.019 + seed) * (0.8 + 0.2 * sin(at * 0.07 + seed * 1.7))
                let streak = pow(max(0, wave), sharp)
                let edge = AmberScene.ease(t / 0.18) * AmberScene.ease((1 - t) / 0.18)
                let tall = height * (0.82 + 0.18 * sin(t * 6.1 + seed))
                let c = tint(t)
                columns.append(AuroraColumn(rect: CGRect(x: at, y: foot - tall, width: step, height: tall), tone: c.0, towards: c.1, blend: c.2,
                                            alpha: max(0, strength * streak * edge), lean: lean))
                at += step
            }
            let frame = columns.map(\.bounds).reduce(CGRect.null) { $0.union($1) }.intersection(CGRect(origin: .zero, size: size)).integral
            guard worthDrawing(frame, calm) else { return nil }
            return DecorationPiece(role: .curtain, frame: frame, rest: [], light: [], order: order, columns: columns)
        }
        let rise = max(h * 0.5, 240)
        return [
            veil(x: (w * 0.42)...(w * 1.25), foot: floor * 0.995, height: rise, lean: -0.55, seed: 0.7, strength: dark ? 0.24 : 0.2, order: 0, sharp: 3) {
                (Tone.aqua, Tone.light, 0.2 + 0.4 * $0)
            },
            // Il fumo si appoggia sopra la barra delle schede, come i raggi: sotto, la zona calma della barra lo taglierebbe quasi tutto.
            veil(x: 0...(w * 0.46), foot: floor * 0.995, height: max(h * 0.26, 110), lean: 0, seed: 2.3, strength: dark ? 0.3 : 0.24, order: 1, sharp: 1.4) {
                (Tone.jade, Tone.acid, 0.2 + 0.5 * $0)
            },
        ].compactMap { $0 }
    }
}
