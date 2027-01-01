//
//  TableGridReader.swift
//  ScaboChain
//
//  Le celle di una tabella, quando si apre (giro 6 del banco di finanza, 28 dicembre 2026; ScaboCore `TableGrid.swift`). Condiviso da iPhone,
//  iPad e Mac. Il sistema (`RecognizeDocumentsRequest`, Vision, dalla 26 su ogni apparecchio) guarda il ritaglio della tabella e dà la griglia; le
//  parole e le loro posizioni le dà PDFKit dal file del libro. Si fa all'apertura e non all'importazione: la lettura salvata non cambia, i libri
//  già importati ce l'hanno subito, e chi non apre le tabelle non aspetta niente.
//

import CoreGraphics
import Foundation
import PDFKit
import ScaboCore
import ScaboPageStructure
import Vision

nonisolated public enum TableGridReader {

    /// Perché le celle non ci sono. Le parole per chi ascolta stanno in `VisualResourceReading`.
    public enum Outcome: Equatable, Sendable {
        case grid(TableGrid)
        /// Il file del libro non c'è più, la pagina non si legge o è ruotata.
        case noPage
        /// Il sistema non vede una tabella, o qualche parola non si sa dove metterla.
        case noGrid
        /// Le parole della griglia non sono tutte quelle della risorsa.
        case otherWords
        /// Il sistema non ha risposto in tempo.
        case late
    }

    /// Quanto si aspetta il sistema: la prima volta in assoluto prepara il suo modello, e può metterci di più.
    public static let patience: TimeInterval = 20

    /// Le celle della tabella `payload` del PDF `url`. `space`: lo spazio dei riquadri della lettura (`VisualResourceExport.regionSpace`).
    public static func read(sourcePDF url: URL, payload: VisualResourcePayload, space: RegionCropper.RegionSpace = .displayedPage,
                            patience: TimeInterval = patience) async -> Outcome {
        guard let doc = PDFDocument(url: url), let page = doc.page(at: payload.pageIndex), (page.rotation % 360 + 360) % 360 == 0,
              let crop = RegionCropper.image(page: page, region: payload.bbox, dpi: 300, maxPixels: 3000, margin: 6, space: space) else { return .noPage }
        let all = printedWords(page)
        guard let seen = await tables(in: crop.image, rect: crop.rect, pageHeight: Double(crop.pageHeight), patience: patience) else { return .late }
        // Le parole della risorsa: quelle nel riquadro; se non tornano tutte, anche quelle delle righe che ne sporgono un po' (`VISUAL_LINE_MAX_OVERHANG`).
        // E se la didascalia è stampata dentro il riquadro la dice già l'annuncio (`takeInnerCaption`): le parole senza di lei.
        var outcome = Outcome.noGrid
        for slack in [1, VISUAL_LINE_MAX_OVERHANG] {
            let own = inside(all, payload.bbox, slack)
            for words in [own, without(payload.content?.caption, own)].compactMap({ $0 }) {
                guard let grid = tableGrid(seen: seen, words: words) else { continue }
                // Ogni lettera e cifra della risorsa dev'esserci, e nessuna di più: se no si legge riga per riga, che le ha tutte.
                guard let content = payload.content, letters(grid.cells.map(\.text) + grid.above + grid.below) != letters(content.rows.flatMap { $0 }) else { return .grid(grid) }
                outcome = .otherWords
            }
        }
        return outcome
    }

    /// Le parole senza la didascalia, che il PDF scrive di seguito; `nil` se lì dentro non c'è.
    static func without(_ caption: String?, _ words: [PrintedWord]) -> [PrintedWord]? {
        func bare(_ s: String) -> String { String(s.filter { $0.isLetter || $0.isNumber }) }
        guard let caption, case let wanted = bare(caption), !wanted.isEmpty else { return nil }
        for start in words.indices where !bare(words[start].text).isEmpty {
            var read = ""
            for end in start..<words.count {
                read += bare(words[end].text)
                guard wanted.hasPrefix(read) else { break }
                if read == wanted { return Array(words[..<start] + words[(end + 1)...]) }
            }
        }
        return nil
    }

    private static func inside(_ words: [PrintedWord], _ region: [Double], _ slack: Double) -> [PrintedWord] {
        words.filter { w in
            let x = (w.box[0] + w.box[2]) / 2, y = (w.box[1] + w.box[3]) / 2
            return x >= region[0] - slack && x <= region[2] + slack && y >= region[1] - 1 && y <= region[3] + 1
        }
    }

    /// Le lettere greche non contano: in una lettura di prima della cura 83 quelle dei caratteri di simboli sono ancora codici.
    private static func letters(_ texts: [String]) -> [Character: Int] {
        var out: [Character: Int] = [:]
        for t in texts { for ch in t where ch.isLetter || ch.isNumber {
            if let u = ch.unicodeScalars.first?.value, (0x370...0x3FF).contains(u) { continue }
            out[ch, default: 0] += 1
        } }
        return out
    }

    /// Le parole stampate nella pagina. Il riquadro di una parola è quello della sua selezione: `characterBounds(at:)` conta i caratteri in un altro
    /// modo dal testo della pagina (gli a capo), e i riquadri scivolerebbero.
    static func printedWords(_ page: PDFPage) -> [PrintedWord] {
        guard var string = page.string else { return [] }
        // I segni dei caratteri di simboli, come li ha la lettura (cura 83). Un segno al posto di un codice: i posti nel testo della pagina restano quelli.
        if string.unicodeScalars.contains(where: { (0xF020...0xF0FF).contains($0.value) }), let ref = page.pageRef {
            string = replacingSymbolCodes(string, fonts: PdfContentGlyphRuns.symbolFonts(for: ref))
        }
        let text = string as NSString
        let crop = page.bounds(for: .cropBox)
        var out: [PrintedWord] = []
        var start: Int? = nil
        func flush(_ end: Int) {
            defer { start = nil }
            guard let from = start, end > from, let selection = page.selection(for: NSRange(location: from, length: end - from)) else { return }
            let r = selection.bounds(for: page)
            guard r.width > 0, r.height > 0 else { return }
            let b = [Double(r.minX - crop.minX), Double(crop.maxY - r.maxY), Double(r.maxX - crop.minX), Double(crop.maxY - r.minY)]
            out.append(PrintedWord(text: text.substring(with: NSRange(location: from, length: end - from)), box: b, location: from))
        }
        var i = 0
        while i < text.length {
            let r = text.rangeOfComposedCharacterSequence(at: i)
            let ch = text.substring(with: r)
            if ch.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || ch == "\u{FFFC}" { flush(i) } else if start == nil { start = i }
            i = r.location + r.length
        }
        flush(text.length)
        return out
    }

    /// Le tabelle che il sistema vede nel ritaglio, nello spazio della pagina. `nil` se non ha risposto entro `patience`.
    private static func tables(in image: CGImage, rect: CGRect, pageHeight: Double, patience: TimeInterval) async -> [SeenTable]? {
        func box(_ r: CGRect) -> [Double] {   // da frazioni del ritaglio, origine in basso, a punti della pagina, origine in alto
            let l = Double(rect.minX + r.minX * rect.width), ri = Double(rect.minX + r.maxX * rect.width)
            return [l, pageHeight - Double(rect.minY + r.maxY * rect.height), ri, pageHeight - Double(rect.minY + r.minY * rect.height)]
        }
        // Il primo che arriva: la richiesta o l'orologio. La richiesta non si può interrompere: se arriva tardi, la sua risposta si butta.
        return await withCheckedContinuation { continuation in
            let once = Once(continuation)
            Task.detached(priority: .userInitiated) {
                guard let seen = try? await RecognizeDocumentsRequest().perform(on: image) else { once.resume([]); return }
                once.resume(seen.flatMap(\.document.tables).map { t in
                    let cells = t.rows.flatMap { $0 }.map { c in
                        SeenCell(row: c.rowRange.lowerBound, rowCount: c.rowRange.count, column: c.columnRange.lowerBound, columnCount: c.columnRange.count,
                                 box: box(c.content.boundingRegion.boundingBox.cgRect))
                    }
                    return SeenTable(rows: t.rows.count, columns: t.columns.count, box: box(t.boundingRegion.boundingBox.cgRect), cells: cells)
                })
            }
            Task.detached {
                try? await Task.sleep(for: .seconds(patience))
                once.resume(nil)
            }
        }
    }

    /// Riprende una continuazione una volta sola.
    private final class Once: @unchecked Sendable {
        private let lock = NSLock()
        private var continuation: CheckedContinuation<[SeenTable]?, Never>?
        init(_ c: CheckedContinuation<[SeenTable]?, Never>) { continuation = c }
        func resume(_ value: [SeenTable]?) {
            lock.lock()
            let c = continuation
            continuation = nil
            lock.unlock()
            c?.resume(returning: value)
        }
    }
}
