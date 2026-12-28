//
//  AddedText.swift
//  ScaboCore
//
//  QUAL È IL TESTO AGGIUNTO (LAYER2 § 12.16, decisione 58 del maintainer, 28 dicembre 2026). In un documento con le modifiche in vista il testo tolto è barrato, e
//  quello nuovo è stampato in un altro colore accanto a lui. Il colore da solo non dice niente: in quasi tutti i libri il rosso e il blu sono enfasi, titoli,
//  collegamenti. Dice «aggiunto» solo nei documenti che hanno del testo barrato, e solo il colore che gli sta accanto di regola.
//
//  Misura (v56, l'unico dei due banchi col testo barrato): 66.686 lettere rosse in grassetto fra gli avvisi, su 66.697 stampate; negli altri 82 documenti non
//  cambia niente. Come si dice, e dove, sta in RevisedText.swift.
//

import Foundation

/// Quanti tratti in quel colore devono toccare del testo barrato, prima o dopo.
let ADDED_TEXT_MIN_PLACES = 2
/// E che parte di tutti i tratti in quel colore, nelle pagine col testo barrato: un titolo rosso ci capita accanto per caso, le parole nuove di regola. Il blu è
/// anche il colore dei collegamenti, e deve starci accanto quasi sempre.
let ADDED_TEXT_MIN_TOUCHING = 0.1
let ADDED_TEXT_MIN_TOUCHING_BLUE = 0.5
/// Un'altra sfumatura dello stesso colore.
let ADDED_TEXT_SHADE_DISTANCE = 60.0
/// Le parole nuove hanno la taglia di qualche tratto barrato: nel testo o nelle note.
let ADDED_TEXT_SIZE_TOLERANCE = 0.6

private func pattern(_ p: String, _ options: NSRegularExpression.Options = []) -> NSRegularExpression { try! NSRegularExpression(pattern: p, options: options) }
private func matches(_ re: NSRegularExpression, _ s: String) -> Bool { re.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s)) != nil }

/// Un indirizzo o un richiamo fra parentesi: in blu è un collegamento.
private let linkRegex = pattern("^\\s*(?:https?://|www\\.|\\S+@\\S+\\.\\w)|^\\s*[(\\[]\\s*\\d{1,4}\\s*[)\\]]\\s*$", [.caseInsensitive])
/// Una riga che intitola un articolo o una parte della legge: «Art. 12-bis – Rubrica», «Art. 12», «Capo III – Nome». Non l'inizio di una frase («Articolo 5 del…»).
private let articleTitleRegex = pattern("^\\s*(?-i:A)rt(?:\\.|icolo)\\s*\\d+(?:[-\\s]?(?:bis|ter|quater|quinquies|sexies|septies|octies|novies|\\p{L}*decies))?(?:\\.\\d+)*\\s*(?:$|[–—-]\\s*\\S|\\.\\s*(?:$|(?-i:\\p{Lu})|\\()|\\()",
                                        [.caseInsensitive])
private let partTitleRegex = pattern("^\\s*(?:SEZIONE|Sezione|CAPO|Capo|TITOLO|Titolo|PARTE|Parte|LIBRO|Libro|ALLEGATO|Allegato)\\s+(?:[IVXLC]+|\\d+|[A-Z])(?:[.-]\\p{L}{2,14}|\\.\\d+)*\\s*(?:$|[–—-]\\s*\\S|\\.\\s*$)")
private let firstParagraphRegex = pattern("^\\s*1\\s*[.)]")
private let listMarkerRegex = pattern("^\\s*(?:\\d+|\\p{L}{1,2})(?:-\\p{L}+)?\\s*[.)]")

private func hasWords(_ s: String) -> Bool { s.contains { $0.isLetter || $0.isNumber } }
private func isBlue(_ color: String) -> Bool { let (r, g, b) = rgb(color); return b > 120 && b - max(r, g) > 40 }

/// Come si riconosce il testo aggiunto di un documento: i suoi colori, e le taglie del testo barrato.
private struct AddedStyle {
    var colors: Set<String> = []
    var sizes: [Double] = []

    func has(_ s: PdfSpan) -> Bool {
        s.struck != true && colors.contains(s.color) && sizes.contains { abs($0 - s.fontSize) <= ADDED_TEXT_SIZE_TOLERANCE } && !(isBlue(s.color) && matches(linkRegex, s.text))
    }

    init(_ pages: [PdfPageExtraction], bodyColor: String) {
        var struckSizes: Set<Double> = []
        for page in pages {
            for line in page.lines {
                for s in line.spans where s.struck == true && hasWords(s.text) { struckSizes.insert((s.fontSize * 10).rounded() / 10) }
            }
        }
        sizes = Array(struckSizes)
        func isColoured(_ s: PdfSpan) -> Bool { isSaturated(s.color) && colorDistance(s.color, bodyColor) > COLOR_DISTANCE_MIN && !(isBlue(s.color) && matches(linkRegex, s.text)) }
        var touching: [String: Int] = [:], all: [String: Int] = [:]
        for page in pages {
            // I tratti della pagina, uno dopo l'altro: barrato, colorato (il suo colore), o testo di sempre.
            var runs: [(struck: Bool, color: String?)] = []
            for s in page.lines.flatMap(\.spans) where hasWords(s.text) {
                let struck = s.struck == true
                let color = !struck && isColoured(s) && sizes.contains { abs($0 - s.fontSize) <= ADDED_TEXT_SIZE_TOLERANCE } ? s.color : nil
                if let last = runs.last, last.struck == struck, last.color == color { continue }
                runs.append((struck, color))
            }
            for (i, r) in runs.enumerated() {
                guard let color = r.color else { continue }
                all[color, default: 0] += 1
                if (i > 0 && runs[i - 1].struck) || (i + 1 < runs.count && runs[i + 1].struck) { touching[color, default: 0] += 1 }
            }
        }
        var own: Set<String> = []
        for (color, n) in touching {
            let share = isBlue(color) ? ADDED_TEXT_MIN_TOUCHING_BLUE : ADDED_TEXT_MIN_TOUCHING
            if n >= ADDED_TEXT_MIN_PLACES, Double(n) >= share * Double(all[color] ?? n) { own.insert(color) }
        }
        let shades = all.keys.filter { c in own.contains { colorDistance($0, c) <= ADDED_TEXT_SHADE_DISTANCE } }
        colors = own.union(shades)
    }
}

/// Segna il testo aggiunto (`PdfSpan.added`), nei documenti che hanno del testo barrato e solo in quelli, dentro le pagine del confronto: quelle coi tratti
/// barrati e le vicine che continuano nello stesso colore. In ogni altro documento il rosso e il grassetto restano enfasi, e qui non cambia niente. Il colore,
/// che adesso è detto a parole, non fa più di una riga un titolo: gli span segnati prendono il colore del testo, tranne nei titoli degli articoli e delle parti,
/// che titoli sono. In memoria: l'estrazione salvata resta quella del PDF.
public func markingAddedText(_ extraction: PdfExtraction) -> PdfExtraction {
    let struckPages = extraction.pages.indices.filter { extraction.pages[$0].lines.contains { $0.spans.contains { $0.struck == true } } }
    guard !struckPages.isEmpty else { return extraction }
    let bodyColor = estimateProfile(extraction).bodyColor
    let style = AddedStyle(struckPages.map { extraction.pages[$0] }, bodyColor: bodyColor)
    guard !style.colors.isEmpty else { return extraction }
    let coloured = Set(extraction.pages.indices.filter { extraction.pages[$0].lines.contains { $0.spans.contains { style.has($0) && $0.text.contains(where: \.isLetter) } } })
    var compared = Set(struckPages)
    for i in struckPages {
        for step in [1, -1] {
            var k = i + step
            while coloured.contains(k), compared.insert(k).inserted { k += step }
        }
    }
    var out = extraction
    for i in compared {
        let lines = out.pages[i].lines, texts = lines.map { $0.spans.map(\.text).joined() }
        var inTitle = false
        for l in lines.indices {
            let isNew = lines[l].spans.allSatisfy { style.has($0) || !hasWords($0.text) }
            if matches(articleTitleRegex, texts[l]) || matches(partTitleRegex, texts[l]) {
                inTitle = true
            } else if inTitle, isNew {
                // Il titolo va a capo in minuscolo; o la rubrica sta nella riga sotto, fra parentesi o da sola prima del comma 1.
                let first = texts[l].first { !$0.isWhitespace }
                inTitle = first?.isLowercase == true || (first == "(" && jsTrim(texts[l]).hasSuffix(")"))
                    || (l + 1 < lines.count && matches(firstParagraphRegex, texts[l + 1]) && !matches(listMarkerRegex, texts[l]) && texts[l].count <= HEADING_MAX_CHARS)
            } else {
                inTitle = false
            }
            let added = lines[l].spans.indices.filter { style.has(lines[l].spans[$0]) }
            for k in added {
                out.pages[i].lines[l].spans[k].added = true
                if !inTitle { out.pages[i].lines[l].spans[k].color = bodyColor }
            }
            // Un titolo cambiato a metà («Art. 9 – Turni della valle») è un titolo intero, e la riga in cui va a capo sta con lui.
            if inTitle, let first = added.first {
                for k in lines[l].spans.indices { out.pages[i].lines[l].spans[k].color = lines[l].spans[first].color }
            }
        }
    }
    return out
}
