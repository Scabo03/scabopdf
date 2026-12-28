//
//  PageDrawing.swift
//  ScaboChain
//
//  QUELLO CHE DICE IL DISEGNO DELLA PAGINA (giro 3 del banco di finanza, 28 dicembre 2026; LAYER2 § 12.16, decisioni 44, 45 e 57). Due cose che il testo
//  del PDF non dice da solo:
//
//   • IL TESTO CHIARO CHE SI VEDE. Il bianco su un fondo scuro o colorato si vede: il titolo di una copertina, la testata di un riquadro. Fino alla build 80 si
//     scartava come testo invisibile, tranne nei documenti tutti a testo chiaro. Si disegna la pagina e si guarda il fondo sotto le lettere
//     (`TextBackground`); se è scuro lo span porta il suo sfondo, e `isInvisibleText` lo legge. Le scritte chiare che ricorrono (le linguette dei codici, le
//     ancore di pagina) restano fuori: non si disegna nemmeno la pagina, che nei volumi grandi costerebbe minuti.
//   • IL TESTO BARRATO. Una riga sottile che attraversa le lettere a metà altezza. La sonda della grafica dà i filetti orizzontali; le parole attraversate
//     per almeno sei decimi si segnano (`PdfSpan.struck`). Vale anche il barrato messo come annotazione del PDF («StrikeOut»), che non ha bisogno di prove.
//
//  Una pagina senza scritte chiare da guardare e senza filetti che attraversano righe resta identica al byte.
//

import CoreGraphics
import Foundation
import PDFKit
import ScaboCore
import ScaboPageStructure

public enum PageDrawing {

    /// Una scritta chiara che ricorre in più pagine di così è arredo: non si guarda.
    static let recurringLightPages = 3
    /// Sotto questa taglia è un'ancora, non una scritta.
    static let minimumLightSize = 4.0
    /// Dove passa il filetto che barra, in frazione dell'altezza della PAROLA dall'alto. Sotto è una sottolineatura, sopra un bordo. Non della riga: in una
    /// tabella PDFKit può fondere due righe, e il bordo che le divide sembrerebbe attraversarle.
    static let strikeBand = 0.42...0.60
    /// Quanto della parola dev'essere attraversato.
    static let strikeCover = 0.6

    /// Un documento ha del testo barrato se quasi tutti i filetti che attraversano una parola cominciano e finiscono con le parole che coprono, anche una sola. Il
    /// filetto di una tabella va oltre le sue parole, un segno di servizio della pagina ne taglia una a caso. Dove il barrato c'è davvero valgono poi tutte
    /// le parole attraversate. Misurato sugli 83 documenti: v56 combacia 85 volte su 100, gli altri mai più di 50.
    static let minimumFittingStrikes = 3
    static let fittingStrikeLetters = 3
    static let fittingStrikeShare = 0.7

    /// I filetti che attraversano delle parole: quanti sono, e quanti combaciano con le parole che coprono.
    public struct Strikes: Equatable, Sendable {
        public var crossing = 0, fitting = 0
        public init() {}
        public static func += (a: inout Strikes, b: Strikes) { a.crossing += b.crossing; a.fitting += b.fitting }
        /// Vero se il testo barrato c'è davvero: allora valgono tutte le parole attraversate. Se no le righe restano identiche.
        public var areReal: Bool { fitting >= minimumFittingStrikes && Double(fitting) >= fittingStrikeShare * Double(crossing) }
    }

    /// In un volume di almeno tante pagine le ultime due sono la quarta di copertina e la pubblicità dell'editore: lì le scritte chiare restano fuori.
    static let backCoverMinimumPages = 50

    /// Le righe chiare da guardare, pagina per pagina: quelle con delle parole che non ricorrono.
    public static func lightLinesToCheck(_ pages: [[PdfTextLine]]) -> [Set<Int>] {
        func light(_ l: PdfTextLine) -> Bool {
            // Almeno due lettere: un numero bianco in un cerchietto è un rimando, non una scritta.
            l.spans.filter { isNearWhite($0.color) && $0.fontSize >= minimumLightSize }.reduce(0) { $0 + $1.text.filter(\.isLetter).count } >= 2
        }
        // Le cifre non contano: «12», «13», «14» sono la stessa ancora di pagina.
        func key(_ l: PdfTextLine) -> String { String(l.spans.map(\.text).joined().lowercased().filter { !$0.isWhitespace }.map { $0.isNumber ? "0" : $0 }) }
        // Nello stesso posto contano, invece: «Capitolo 1», «Capitolo 2» sono titoli, non la stessa linguetta.
        func exact(_ l: PdfTextLine) -> String { l.spans.map(\.text).joined().lowercased().filter { !$0.isWhitespace } }
        var seen: [String: Set<Int>] = [:], places: [String: [(page: Int, box: BBox)]] = [:]
        for (p, lines) in pages.enumerated() { for l in lines where light(l) { seen[key(l), default: []].insert(p); places[exact(l), default: []].append((p, l.bbox)) } }
        // Arredo è ciò che ricorre NELLO STESSO POSTO, o in tante pagine: «Letture consigliate» in quattro capitoli, ad altezze diverse, è un titolo.
        func furniture(_ l: PdfTextLine) -> Bool {
            let on = seen[key(l)]!.count
            guard on > recurringLightPages else { return false }
            if on > max(recurringLightPages, min(12, pages.count / 5)) { return true }
            return Set(places[exact(l)]!.filter { abs($0.box.y - l.bbox.y) < 3 && abs($0.box.x - l.bbox.x) < 3 }.map(\.page)).count > recurringLightPages
        }
        let last = pages.count >= backCoverMinimumPages ? pages.count - 2 : pages.count
        return pages.enumerated().map { p, lines in
            guard p < last else { return [] }
            let read = Set(lines.indices.filter { light(lines[$0]) && !furniture(lines[$0]) })
            guard !read.isEmpty else { return [] }
            // Le cifre accanto a una scritta che si legge sono sue: «Numero» «49», «2-3» «persons». Un numero solo in un cerchietto non ha vicini.
            func digits(_ l: PdfTextLine) -> Bool { !light(l) && l.spans.contains { isNearWhite($0.color) && $0.fontSize >= minimumLightSize && $0.text.contains(where: \.isNumber) } }
            return read.union(lines.indices.filter { i in
                guard digits(lines[i]) else { return false }
                let a = lines[i].bbox
                return read.contains { r in
                    let b = lines[r].bbox, reach = max(a.height, b.height)
                    return max(a.x, b.x) - min(a.x + a.width, b.x + b.width) < reach && max(a.y, b.y) - min(a.y + a.height, b.y + b.height) < reach
                }
            })
        }
    }

    /// Quello che il disegno dice di una pagina.
    public struct Seen {
        /// Le righe, con lo sfondo sotto le scritte chiare che si vedono.
        public var lines: [PdfTextLine]
        /// Le righe con delle parole attraversate da un filetto: i loro span, divisi e segnati (`PdfSpan.struck`). Si usano solo se il barrato del
        /// documento è vero (`Strikes.areReal`).
        public var struck: [Int: [PdfSpan]] = [:]
        /// Lo stesso, coi soli tratti barrati da un'annotazione del PDF: valgono sempre.
        public var annotated: [Int: [PdfSpan]] = [:]
        public var strikes = Strikes()
    }

    /// Guarda la pagina: le scritte chiare di `light`, e i filetti che attraversano le parole.
    public static func annotating(_ lines: [PdfTextLine], light: Set<Int>, page: PDFPage) -> Seen {
        guard let drawing = page.pageRef else { return Seen(lines: lines) }
        let crop = page.bounds(for: .cropBox)
        var out = lines
        if !light.isEmpty {
            let seen = TextBackground.annotating(lines, page: drawing, cropBox: crop)
            for i in light {
                for s in out[i].spans.indices {
                    // Solo lo sfondo che fa vedere il testo: il bianco sul bianco resta senza, com'era.
                    if let b = seen[i].spans[s].background, !isNearWhite(b) { out[i].spans[s].background = b }
                }
            }
        }
        var seen = Seen(lines: out)
        let drawn = PageGraphicsProbe.horizontalRules(of: drawing), notes = strikeOutAnnotations(page)
        if !drawn.inked.isEmpty || !drawn.white.isEmpty { lookForStrikes(&seen, rules: drawn.inked + notes, white: drawn.white, page: page, crop: crop) }
        if !notes.isEmpty {
            var own = Seen(lines: out)
            lookForStrikes(&own, rules: notes, white: [], page: page, crop: crop)
            seen.annotated = own.struck
        }
        return seen
    }

    /// I riquadri dei tratti barrati con un'annotazione: uno per ogni riga che l'annotazione copre.
    private static func strikeOutAnnotations(_ page: PDFPage) -> [CGRect] {
        page.annotations.filter { $0.type == "StrikeOut" }.flatMap { note -> [CGRect] in
            let points = (note.quadrilateralPoints ?? []).map { v -> CGPoint in
                #if os(macOS)
                let p = v.pointValue
                #else
                let p = v.cgPointValue
                #endif
                return CGPoint(x: p.x + note.bounds.minX, y: p.y + note.bounds.minY)
            }
            let boxes = stride(from: 0, to: points.count - 3, by: 4).map { k -> CGRect in
                let q = points[k..<k + 4]
                return CGRect(x: q.map(\.x).min()!, y: q.map(\.y).min()!, width: q.map(\.x).max()! - q.map(\.x).min()!, height: q.map(\.y).max()! - q.map(\.y).min()!)
            }
            return boxes.isEmpty ? [note.bounds] : boxes
        }
    }

    /// Il filetto passa a mezza altezza di ciò che va da `top` in giù per `height` (in punti dalla testa della pagina). Un riquadro alto è quello di
    /// un'annotazione: vale se lo copre a metà altezza.
    private static func strikes(_ r: CGRect, top: Double, height: Double, page h: Double, crop: CGRect) -> Bool {
        if r.height >= 2 { let y = h - (top + height / 2); return y > Double(r.minY - crop.minY) && y < Double(r.maxY - crop.minY) }
        return strikeBand.contains((h - Double(r.midY - crop.minY) - top) / max(1, height))
    }

    /// `rules`: nelle coordinate della pagina, come i riquadri delle righe più l'origine. I filetti bianchi (`white`) barrano solo le righe scritte in bianco su
    /// un fondo scuro, dove si vedono; sulla carta no.
    private static func lookForStrikes(_ seen: inout Seen, rules: [CGRect], white: [CGRect], page: PDFPage, crop: CGRect) {
        let lines = seen.lines
        var crossing: [Int: [CGRect]] = [:]
        let h = Double(crop.height)
        for (i, l) in lines.enumerated() where l.bbox.height > 0 {
            let own = (rules + (l.spans.contains { $0.background != nil } ? white : [])).filter { r in
                let x0 = Double(r.minX - crop.minX), x1 = Double(r.maxX - crop.minX)
                guard min(x1, l.bbox.x + l.bbox.width) - max(x0, l.bbox.x) > 2 else { return false }
                // Il riquadro di un'annotazione può coprire più righe di PDFKit (il numero sporgente e il suo testo): decide la parola.
                if r.height >= 2 { return Double(r.maxY - crop.minY) > l.bbox.y && Double(r.minY - crop.minY) < l.bbox.y + l.bbox.height }
                return strikes(r, top: h - (l.bbox.y + l.bbox.height), height: l.bbox.height, page: h, crop: crop)
                    && x1 - x0 <= l.bbox.width + 12   // un filetto più lungo della riga è di una tabella, o divide la pagina
            }
            if !own.isEmpty { crossing[i] = own }
        }
        guard !crossing.isEmpty else { return }
        let words = TableGridReader.printedWords(page)
        for (i, own) in crossing {
            let l = lines[i]
            let top = h - (l.bbox.y + l.bbox.height), bottom = h - l.bbox.y
            let mine = words.filter { w in
                let y = (w.box[1] + w.box[3]) / 2, x = (w.box[0] + w.box[2]) / 2
                return y > top && y < bottom && x >= l.bbox.x - 1 && x <= l.bbox.x + l.bbox.width + 1
            }.sorted { $0.box[0] < $1.box[0] }
            func crosses(_ r: CGRect, _ w: PrintedWord) -> Bool { strikes(r, top: w.box[1], height: w.box[3] - w.box[1], page: h, crop: crop) }
            let struck = mine.map { w -> [Bool] in
                // I filetti possono essere tanti pezzi di fila: conta quanto coprono insieme.
                let through = own.filter { crosses($0, w) }.map { (Double($0.minX - crop.minX), Double($0.maxX - crop.minX)) }, width = w.box[2] - w.box[0]
                // Un tratto disegnato due volte (andata e ritorno di un tracciato chiuso) copre una volta sola.
                var covered = 0.0, reached = w.box[0]
                for (a, b) in through.sorted(by: { $0.0 < $1.0 }) { let to = min(b, w.box[2]); covered += max(0, to - max(a, reached)); reached = max(reached, to) }
                let whole = Array(repeating: covered >= strikeCover * width, count: w.text.count)
                // Il testo vecchio e il nuovo stampati attaccati («CONSOBConsob», «23.»): si guarda lettera per lettera. Una parola barrata quasi tutta, o un filetto
                // che la tocca appena, resta com'è.
                guard let from = w.location, covered > 0.1 * width, covered < 0.9 * width, w.text.utf16.count == w.text.count, w.text.count > 1 else { return whole }
                let letters = (0..<w.text.count).map { k -> Bool? in
                    guard let b = page.selection(for: NSRange(location: from + k, length: 1))?.bounds(for: page), b.width > 0 else { return nil }
                    let x = Double(b.midX - crop.minX)
                    return through.contains { $0 - 0.3 <= x && x <= $1 + 0.3 }
                }
                let marks = letters.compactMap { $0 }
                // Solo se ci sono lettere o cifre da tutt'e due le parti: un filetto che lascia fuori la virgola non divide la parola.
                func says(_ on: Bool) -> Bool { zip(w.text, marks).contains { $0.1 == on && ($0.0.isLetter || $0.0.isNumber) } }
                return marks.count == letters.count && says(true) && says(false) ? marks : whole
            }
            // Il richiamo di nota attaccato all'ultima parola barrata («mulino1», «mulino(3)») resta fuori dal filetto, ed è giusto così.
            func stopsAtCall(_ w: PrintedWord) -> Bool {
                guard let k = mine.firstIndex(of: w) else { return false }
                let tail = zip(w.text, struck[k]).reversed().prefix { !$0.1 }.map(\.0)
                return !tail.isEmpty && tail.count < w.text.count && tail.allSatisfy { $0.isNumber || "()[]*".contains($0) }
            }
            for r in joined(own.filter { $0.height < 2 }) {   // le annotazioni non fanno prova per i filetti disegnati
                let x0 = Double(r.minX - crop.minX), x1 = Double(r.maxX - crop.minX), slack = 0.2 * l.bbox.height
                let under = mine.filter { crosses(r, $0) && min(x1, $0.box[2]) - max(x0, $0.box[0]) >= strikeCover * ($0.box[2] - $0.box[0]) }
                guard let first = under.first, let last = under.last else { continue }
                // Una frazione: il numeratore sta sopra il denominatore, e i riquadri si coprono. Le parole di una riga barrata stanno una dopo l'altra.
                let stacked = zip(under, under.dropFirst()).contains { a, b in a.box[2] - b.box[0] > 0.5 * min(a.box[2] - a.box[0], b.box[2] - b.box[0]) }
                seen.strikes.crossing += 1
                let letters = under.reduce(0) { $0 + $1.text.filter(\.isLetter).count }
                if !stacked, letters >= fittingStrikeLetters, abs(first.box[0] - x0) <= slack, abs(last.box[2] - x1) <= slack || stopsAtCall(last) { seen.strikes.fitting += 1 }
            }
            if struck.contains(where: { $0.contains(true) }) { seen.struck[i] = marking(l.spans, words: zip(mine, struck).map { (text: $0.text, box: $0.box, struck: $1) }, pageHeight: h) }
        }
    }

    /// I pezzi di filetto di fila, alla stessa altezza (uno per parola, uno per cambio di carattere) sono uno solo.
    private static func joined(_ rules: [CGRect]) -> [CGRect] {
        var out: [CGRect] = []
        for r in rules.sorted(by: { $0.minX < $1.minX }) {
            if let k = out.lastIndex(where: { abs($0.midY - r.midY) < 1 && r.minX - $0.maxX < 3 }) { out[k] = out[k].union(r) } else { out.append(r) }
        }
        return out
    }

    /// Gli span divisi dove comincia e finisce il barrato. Le parole si ritrovano nel testo della riga nell'ordine; una che non si ritrova si salta.
    static func marking(_ spans: [PdfSpan], words: [(text: String, box: [Double], struck: [Bool])], pageHeight: Double) -> [PdfSpan] {
        let text = Array(spans.map(\.text).joined())
        var flags = Array(repeating: false, count: text.count), boxes = Array<[Double]?>(repeating: nil, count: text.count)
        var from = 0
        for w in words {
            let letters = Array(w.text)
            guard !letters.isEmpty, text.count >= letters.count, from <= text.count - letters.count,
                  let at = (from...(text.count - letters.count)).first(where: { k in
                      // Una parola intera: «i» di un'altra riga non sta dentro «vecchia».
                      text[k] == letters[0] && (k == 0 || text[k - 1].isWhitespace) && (k + letters.count == text.count || text[k + letters.count].isWhitespace)
                          && Array(text[k..<(k + letters.count)]) == letters
                  }) else { continue }
            for k in at..<(at + letters.count) { flags[k] = w.struck[k - at]; boxes[k] = w.box }
            from = at + letters.count
        }
        // Lo spazio fra due parole barrate è barrato con loro.
        for k in flags.indices where text[k].isWhitespace {
            let before = flags[..<k].indices.last { !text[$0].isWhitespace }, after = flags[k...].indices.first { !text[$0].isWhitespace }
            flags[k] = (before.map { flags[$0] } ?? false) && (after.map { flags[$0] } ?? false)
        }
        guard flags.contains(true) else { return spans }
        var out: [PdfSpan] = [], start = 0
        for s in spans {
            let n = s.text.count, own = start..<(start + n)
            start += n
            var a = own.lowerBound
            while a < own.upperBound {
                var b = a
                while b < own.upperBound, flags[b] == flags[a] { b += 1 }
                var piece = s
                piece.text = String(text[a..<b])
                piece.struck = flags[a] ? true : nil
                let bb = boxes[a..<b].compactMap { $0 }
                if b - a < n, let l = bb.map({ $0[0] }).min(), let r = bb.map({ $0[2] }).max() {
                    piece.bbox = BBox(x: l, y: s.bbox.y, width: r - l, height: s.bbox.height)
                }
                out.append(piece)
                a = b
            }
        }
        return out
    }
}
