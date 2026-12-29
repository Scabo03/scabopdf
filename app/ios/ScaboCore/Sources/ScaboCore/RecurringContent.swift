//
//  RecurringContent.swift
//  ScaboCore
//
//  LE RIGHE CHE RICORRONO IN MEZZO AL TESTO SONO TESTO (giro «arretrati», 28 dicembre 2026). I canali che riconoscono testatine e piè di pagina a poche
//  pagine (`detectFurniture`: tre pagine, stessa quota) prendevano anche delle righe del libro uguali fra loro che cadono per caso alla stessa altezza: la
//  rubrica di un articolo, «§ 1. Premessa» in testa a tre capitoli, la formula con cui comincia ogni legge di ratifica, le voci di un elenco stampato in ogni
//  tomo, i nomi delle colonne di una tabella che continua.
//
//  Che cosa le distingue: una testatina ha il testo solo da una parte. Una riga che ha testo sopra E sotto, nella sua colonna, sta dentro la pagina.
//

import Foundation

/// Oltre queste pagine (o oltre questa parte del libro, se è di più) una riga che ricorre è arredo anche in mezzo al testo: la filigrana, la scritta a margine.
let RECURRING_CONTENT_MAX_PAGES = 8
let RECURRING_CONTENT_MAX_FRACTION = 0.05
/// E in un documento breve al più una pagina ogni tre: la filigrana di otto pagine su otto, il piè di due diapositive per foglio.
let RECURRING_CONTENT_MIN_PAGES_PER_PLACE = 3
/// Con almeno tante righe sopra e tante sotto la riga è dentro il testo. Con meno potrebbe essere la seconda riga di una testatina: deve stare attaccata al testo.
let RECURRING_CONTENT_MIN_ROWS = 3
/// Attaccata: a non più di tante volte la sua taglia, e più vicina che dall'altra parte.
let RECURRING_CONTENT_MAX_GAP = 1.6

/// La testa della colonna dei numeri in una pagina d'indice.
private let pageColumnRegex = try! NSRegularExpression(pattern: "^\\s*pagg?\\.?\\s*$", options: [.caseInsensitive])

/// Le righe che i canali di ricorrenza hanno preso per arredo e che invece sono testo, fra `candidates` (la chiave «pagina:riga», la norma, l'indice della
/// pagina e della riga nell'estrazione). `pagesOfNorm`: su quante pagine ricorre ogni norma.
func contentAmidRecurringLines(
    _ extraction: PdfExtraction, _ furniture: Set<String>, candidates: [(key: String, norm: String, page: Int, line: Int)], pagesOfNorm: (String) -> Int
) -> Set<String> {
    let limit = max(RECURRING_CONTENT_MAX_PAGES, Int(Double(extraction.pageCount) * RECURRING_CONTENT_MAX_FRACTION))
    var byPage: [Int: [(key: String, line: Int)]] = [:]
    for c in candidates where furniture.contains(c.key) {
        let text = extraction.pages[c.page].lines[c.line].spans.map(\.text).joined()
        let pages = pagesOfNorm(c.norm)
        guard pages <= limit, pages * RECURRING_CONTENT_MIN_PAGES_PER_PLACE <= extraction.pageCount, !matches(pageColumnRegex, text) else { continue }
        byPage[c.page, default: []].append((c.key, c.line))
    }
    var out: Set<String> = []
    for (index, mine) in byPage {
        let page = extraction.pages[index]
        // Su una pagina letta da una scansione no: le altezze sono stimate, le righe di due colonne si accavallano, e una testatina sembra dentro il testo.
        guard page.recognized != true else { continue }
        let lines = page.lines.map(summarizeLine)
        // Il frontespizio e la pagina dell'editore, ristampati in ogni tomo, restano arredo.
        guard !isFrontMatterColophon(lines) else { continue }
        let text = lines.indices.filter { !furniture.contains("\(page.pageIndex):\($0)") && isSubstantial(lines[$0].text) }.map { lines[$0] }
        for (key, i) in mine where isSubstantial(lines[i].text) {
            let own = lines[i]
            let column = text.filter { min($0.x1, own.x1) - max($0.x0, own.x0) > 0.3 * min($0.width, own.width) }
            let above = column.filter { $0.yBottom >= own.yTop - 1.5 }, below = column.filter { $0.yTop <= own.yBottom + 1.5 }
            guard let up = above.map(\.yBottom).min().map({ $0 - own.yTop }), let down = below.map(\.yTop).max().map({ own.yBottom - $0 }) else { continue }
            let near = RECURRING_CONTENT_MAX_GAP * max(own.fontSize, 1)
            let holdsAbove = above.count >= RECURRING_CONTENT_MIN_ROWS || (down <= near && down <= up)
            let holdsBelow = below.count >= RECURRING_CONTENT_MIN_ROWS || (up <= near && up <= down)
            if holdsAbove && holdsBelow { out.insert(key) }
        }
    }
    return out
}

private func matches(_ re: NSRegularExpression, _ t: String) -> Bool { re.firstMatch(in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil }
