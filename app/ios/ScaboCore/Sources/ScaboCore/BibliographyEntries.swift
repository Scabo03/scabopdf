//
//  BibliographyEntries.swift
//  ScaboCore
//
//  LA BIBLIOGRAFIA VOCE PER VOCE (giro 7 del banco di finanza, 28 dicembre 2026; `docs/BANCO_FINANZA.md` §§ 4.7, 9.2 e 12).
//
//  Una bibliografia arrivava come capoversi lunghi: per trovare un'opera bisognava ascoltarle in fila. Qui ogni voce diventa un elemento suo
//  (`LETTERATURA`, il ruolo che l'app ha già per le bibliografie, col suo segnale), e tutte insieme si saltano con un'azione (LAYER2 § 7.11).
//
//  ── Il segnale ──
//  Una sezione comincia da una riga corta che dice «Bibliografia», «Riferimenti bibliografici», «References»… e finisce al titolo dopo. Dentro,
//  una voce comincia dove la riga torna al margine sinistro della sua colonna, se le righe di seguito rientrano (rientro sporgente); se no dove
//  c'è uno stacco, o dopo una riga corta che chiude la voce; sempre dove c'è un numero fra parentesi quadre.
//
//  ── Le guardie ──
//  La sezione vale solo se le sue voci sono voci: almeno cinque, quasi tutte con un anno o un indirizzo e con una maiuscola in testa, di lunghezza da
//  voce, un'opera per una. Una bibliografia scritta come un discorso («…, Torino 1993; D. …»), o come un capoverso solo, resta com'è. Nessuna lettera cambia: cambia dove si divide.
//
//  Come per note e titoli alla taglia del testo, i suggerimenti stanno nel profilo (`Profile.lineHints`). Una voce che continua alla pagina
//  dopo si riunisce quando nascono i segmenti (`mergedReferences`).
//

import Foundation

let REFERENCES_MIN_ENTRIES = 5
/// Quota minima di voci con un anno o un indirizzo, e di voci che cominciano come una voce.
let REFERENCES_MIN_DATED = 0.7
let REFERENCES_MIN_OPENING = 0.85
/// Quota massima di voci con dentro più opere separate da un punto e virgola: di più è una bibliografia scritta come un discorso.
let REFERENCES_MAX_SHARED = 0.15
/// Lunghezza mediana di una voce, in caratteri.
let REFERENCES_MEDIAN_LENGTH = 30...450
/// Oltre questa lunghezza non è una voce ma il testo che viene dopo: la più lunga vera, negli 83 documenti misurati, ha 496 caratteri.
let REFERENCES_MAX_LENGTH = 1200

private let SECTION_TITLE_RE = try! NSRegularExpression(
    pattern: "^\\s*(?:[\\dIVX]{1,4}[.)]?\\s+)?(?:bibliografia(?: di orientamento| essenziale| generale| citata)?|riferimenti(?: bibliografici)?"
        + "|references(?: cited)?|bibliography|bibliographical references|letteratura citata|works cited|opere citate|lista dei riferimenti)\\s*[.:]?\\s*$",
    options: [.caseInsensitive])
private let NUMBERING_RE = try! NSRegularExpression(pattern: "^\\s*(?:[\\dIVX]{1,4}[.)]?\\s+)?")
/// La riga fa da titolo a una bibliografia. Comincia con una maiuscola: «riferimenti.» da sola è l'ultima riga di un capoverso. «Letteratura» da sola non
/// basta: è anche il titolo di un capitolo che discute gli studi.
private func isSectionTitle(_ s: String) -> Bool {
    guard hits(SECTION_TITLE_RE, s) else { return false }
    let whole = NSRange(s.startIndex..<s.endIndex, in: s)
    let bare = NUMBERING_RE.stringByReplacingMatches(in: s, range: whole, withTemplate: "")
    return bare.first?.isUppercase == true
}
/// Il titolo della sezione con un numero di pagina accanto: è la testatina, che qualche libro lascia nel testo.
private let SECTION_HEADER_RE = try! NSRegularExpression(
    pattern: "^\\s*(?:\\d{1,4}\\s+)?(?:bibliografia(?: generale)?|riferimenti bibliografici|references|bibliography)\\s+(?:\\d{1,4}|[ivxlc]{1,7})\\s*$",
    options: [.caseInsensitive])
private let DATED_RE = try! NSRegularExpression(
    pattern: "(?<!\\d)(?:1[789]|20)\\d{2}(?!\\d)|https?://|www\\.|\\bdoi\\b|forthcoming|in corso di|mimeo|\\bs\\.\\s?d\\.|\\bn\\.\\s?d\\.", options: [.caseInsensitive])
private let ONLY_NUMBER_RE = try! NSRegularExpression(pattern: "^\\W*\\d{1,4}\\W*$")
private let BRACKET_NUMBER_RE = try! NSRegularExpression(pattern: "^\\s*\\[\\d{1,3}\\]\\s*\\S")
private let OPENING_RE = try! NSRegularExpression(pattern: "^\\s*(?:\\[?\\d{1,3}[\\].)]\\s*)?(?:[-–—_]{2,}|[«“\"‘'(]*(?=\\p{L})\\P{Ll})")
/// Comincia in minuscolo, e non è la particella di un cognome né «id.»: è il seguito di una riga.
private let LOWERCASE_START_RE = try! NSRegularExpression(pattern: "^\\s*(?!(?:d[’']|de |del |della |di |da |von |van |zu |id\\.))\\p{Ll}")
/// Dopo un anno o una parentesi, un punto e virgola e un altro autore: «… (Torino 1993); D. …».
private let ANOTHER_WORK_RE = try! NSRegularExpression(pattern: "[\\d)]\\s*;\\s+\\p{Lu}")
private let ENTRY_END_RE = try! NSRegularExpression(pattern: "[.)\\]/\\d»”]\\s*$")

private func entryText(_ rows: [ReferenceRow]) -> String { rows.map(\.text).joined(separator: " ") }
private func hits(_ re: NSRegularExpression, _ s: String) -> Bool { re.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s)) != nil }

/// Una riga stampata: di solito un pezzo solo, ma dove cambia il carattere il PDF può tenerne separati i pezzi (il titolo in corsivo, una virgola).
private struct ReferenceRow {
    var pieces: [HintLine]
    /// I numeri stampati a margine, a destra della riga: si leggono in fondo alla voce.
    var margin: [HintLine] = []
    var page: Int { pieces[0].page }
    var x0: Double { pieces[0].x0 }
    var x1: Double { pieces.map(\.x1).max()! }
    var y0: Double { pieces[0].y0 }
    var text: String { pieces.map(\.text).joined(separator: " ") }
    /// La taglia più grande che c'è nella riga: in un nome in maiuscoletto le lettere piccole sono di più.
    var largest: Double { pieces.flatMap(\.spans).map(\.size).max() ?? 0 }
}

/// Una colonna di una pagina della sezione, con le righe in ordine.
private struct ReferenceColumn {
    let page: Int, column: Int
    var lines: [ReferenceRow]
    var width: Double { (lines.map(\.x1).max() ?? 0) - (lines.map(\.x0).min() ?? 0) }
}

/// I pezzi alla stessa altezza stanno nella stessa riga, da sinistra a destra.
private func rows(of lines: [HintLine]) -> [ReferenceRow] {
    var out: [(y0: Double, y1: Double, pieces: [HintLine])] = []
    for l in lines.sorted(by: { $0.y1 + $0.y0 > $1.y1 + $1.y0 }) {
        let middle = (l.y0 + l.y1) / 2
        if let last = out.last, middle > last.y0, (last.y0 + last.y1) / 2 < l.y1 { out[out.count - 1].pieces.append(l) } else { out.append((l.y0, l.y1, [l])) }
    }
    return out.map { row in
        let pieces = row.pieces.sorted { $0.x0 < $1.x0 }
        let numbers = pieces.filter { hits(ONLY_NUMBER_RE, $0.text) }
        // Un numero da solo dopo la riga sta a margine. Prima della riga è il numero della voce («[3]», «3.»), e si legge lì; in mezzo, o da solo sulla
        // sua riga («…, Milano,» «1993.»), è testo.
        let margin = pieces.count > 1 && numbers.count == 1 && numbers[0].key == pieces.last!.key && isApart(numbers[0], pieces) ? numbers : []
        return ReferenceRow(pieces: pieces.filter { p in !margin.contains { $0.key == p.key } }, margin: margin)
    }
}

/// Staccato dal resto della riga più di due altezze: uno spazio fra parole non lo è.
private func isApart(_ n: HintLine, _ pieces: [HintLine]) -> Bool {
    let others = pieces.filter { $0.key != n.key }
    let gap = others.map { max($0.x0 - n.x1, n.x0 - $0.x1) }.min() ?? 0
    return gap > 0.8 * (n.y1 - n.y0)
}

/// Il nome di una parte della bibliografia («1. Manuali», «Materiali»): poche parole staccate sopra e sotto, senza anno né punteggiatura.
private func isPartLabel(_ r: ReferenceRow) -> Bool {
    let l = r.pieces[0]
    return r.pieces.count == 1 && l.count <= 60 && (l.gapAbove ?? 9) >= 1.2 && (l.gapBelow ?? 9) >= 1.2 && !hits(DATED_RE, l.text) && !",;:.»)".contains(l.text.last ?? ".")
        && !l.text.contains(where: { $0 == ":" || $0 == ";" })
}

/// Un nome di parte in maiuscoletto, staccato e chiuso dai due punti («Monografie:»): la taglia piccola lo tiene fuori dalle voci.
private func isSmallCapsLabel(_ r: ReferenceRow) -> Bool { r.text.count <= 60 && (r.pieces[0].gapAbove ?? 9) >= 1.2 && r.text.last == ":" }

/// Le righe delle voci di bibliografia: a quale voce appartengono, e quali ne cominciano una.
func bibliographyHints(_ doc: HintDocument) -> [String: LineHint] {
    var out: [String: LineHint] = [:]
    var section: [ReferenceColumn] = []
    var active = false
    var entrySize = 0.0, titleSize = 0.0
    var twoColumns = false
    var groups = 0

    func close() {
        defer { section = []; active = false; entrySize = 0 }
        // Dopo le voci possono venire tavole e appendici senza un titolo che si riconosca: la sezione finisce alla prima pagina che non ne ha più.
        let pages = Dictionary(grouping: entriesOf(section)) { $0[0].page }
        let last = pages.keys.sorted().first { p in
            let texts = pages[p]!.map(entryText)
            return Double(texts.filter { hits(DATED_RE, $0) }.count) < 0.25 * Double(texts.count)
        }
        var entries = withoutTail(entriesOf(section.filter { c in last.map { c.page < $0 } ?? true }))
        if let prose = entries.firstIndex(where: { entryText($0).count > REFERENCES_MAX_LENGTH }) { entries = Array(entries[..<prose]) }
        guard isBibliography(entries) else { return }
        for e in entries {
            groups += 1
            for (k, l) in (e.flatMap(\.pieces) + e.flatMap(\.margin)).enumerated() { out[l.key] = .reference(group: groups, order: k) }
        }
    }

    for (pi, p) in doc.pages.enumerated() {
        let lines = p.lines.filter { !$0.norm.isEmpty }
        // Il titolo della sezione; quando è anche la testatina delle pagine dopo, non ne apre un'altra.
        let titles = lines.filter { $0.count < 45 && isSectionTitle($0.text) }
        if let t = titles.first(where: { $0.read }) { close(); open(t); take(p, pi, below: t) }
        else if !active, let t = titles.first { open(t); take(p, pi, below: t) }
        // Una pagina bianca dopo le voci chiude la sezione: poi vengono la nota di stampa, gli altri titoli dell'editore.
        else if active, !section.isEmpty, !p.lines.contains(where: \.read) { close() }
        else if active { take(p, pi, below: nil) }
    }
    close()
    return out

    func open(_ title: HintLine) { active = true; titleSize = title.size; twoColumns = false }

    /// Prende le righe della sezione in questa pagina; se incontra un altro titolo la sezione finisce lì.
    func take(_ p: HintPage, _ pi: Int, below title: HintLine?) {
        var v = p.lines.filter { $0.read && !isSectionTitle($0.text) && !hits(SECTION_HEADER_RE, $0.text) }
        let half = p.width / 2, n = Double(v.count)
        // Due colonne se tutt'e due hanno abbastanza righe. Nell'ultima pagina la destra può essere corta: se la sezione era a due colonne lo resta, finché
        // quasi nessuna riga attraversa il centro.
        let two = Double(v.filter { $0.x0 > half - 5 }.count) > 0.3 * n && Double(v.filter { $0.x1 < half + 5 }.count) > 0.3 * n
            || twoColumns && v.contains { $0.x0 > half - 5 } && Double(v.filter { $0.x0 < half - 5 && $0.x1 > half + 5 }.count) <= 0.1 * n
        twoColumns = twoColumns || two
        // Sotto il titolo; e, se il titolo sta nella prima colonna, tutta la seconda.
        if let t = title {
            v = v.filter { l in
                let right = two && l.x0 > half - 5, titleRight = two && t.x0 > half - 5
                return right == titleRight ? l.y1 <= t.y0 + 2 : right
            }
        }
        guard !v.isEmpty else { return }
        if entrySize == 0 {
            // La taglia delle voci: quella delle prime righe sotto il titolo. Contando tutta la pagina vincerebbe una nota lunga al piede.
            var chars: [Double: Int] = [:]
            for l in v.sorted(by: { $0.y1 > $1.y1 }).prefix(6) { chars[(l.size * 2).rounded() / 2, default: 0] += l.count }
            entrySize = chars.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key ?? 0
        }
        for c in 0..<(two ? 2 : 1) {
            var mine = rows(of: v.filter { !two || ($0.x0 > half - 5) == (c == 1) })
            while let foot = mine.last, foot.largest < 0.95 * entrySize { mine.removeLast() }   // in fondo alla colonna, più piccole: le note della pagina
            var column = ReferenceColumn(page: pi, column: c, lines: [])
            var ended = false
            for r in mine {
                let l = r.pieces.max { $0.count < $1.count }!
                if noteSign(r.pieces[0]) != nil, !column.lines.isEmpty { break }   // da qui in giù sono le note della pagina
                let bigger = l.size >= 1.1 * entrySize, bold = r.pieces.allSatisfy { $0.boldShare > 0.95 } && l.count >= 3
                if bigger || bold, r.text.count <= HEADING_MAX_CHARS, l.gapAbove.map({ $0 >= 1.2 }) ?? true, !hits(DATED_RE, r.text) {
                    guard !bigger, l.size < titleSize - 0.3 else { ended = true; break }
                    // Un'etichetta in grassetto più piccola del titolo («Manuali»): le voci sopra si giudicano da sole, e sotto ne comincia un altro gruppo.
                    let size = entrySize, title = titleSize
                    if !column.lines.isEmpty { section.append(column); column.lines = [] }
                    close()
                    active = true; entrySize = size; titleSize = title
                    continue
                }
                // Le note al piede restano note: sono tutte piccole. Un autore in maiuscoletto ha le iniziali alla taglia delle voci, ed è una testa.
                let small = l.size < 0.85 * entrySize && (r.largest < 0.95 * entrySize || isSmallCapsLabel(r))
                if small || isPartLabel(r) { continue }   // «Manuali», «Fonti» restano com'erano
                column.lines.append(r)
            }
            if !column.lines.isEmpty { section.append(column) }
            if ended { close(); return }
        }
    }
}

/// Le voci della sezione, nell'ordine di lettura: ognuna le sue righe, anche a cavallo di due colonne o di due pagine.
private func entriesOf(_ section: [ReferenceColumn]) -> [[ReferenceRow]] {
    guard !section.isEmpty else { return [] }
    // Il margine sinistro di ogni colonna: la x più a sinistra che ricorre. Una colonna con tutte le righe allineate, più a destra del margine
    // solito delle sue pari (stessa colonna, pagina pari o dispari), è fatta solo di seguiti: il seguito di una voce, da solo in cima all'ultima
    // pagina, non è una voce nuova.
    func recurringLeft(_ lines: [ReferenceRow]) -> Double {
        guard lines.count >= 8 else { return lines.map(\.x0).min()! }   // poche righe: una voce sola, che comincia una volta sola
        var n: [Double: Int] = [:]
        for l in lines { n[l.x0.rounded(), default: 0] += 1 }
        return n.filter { $0.value >= 2 }.keys.min() ?? lines.map(\.x0).min()!
    }
    let owns = section.map { recurringLeft($0.lines) }
    var bySide: [Int: [Double: Int]] = [:]
    for (c, own) in zip(section, owns) { bySide[(c.page % 2) * 2 + c.column, default: [:]][own.rounded(), default: 0] += 1 }
    let lefts = zip(section, owns).map { c, own -> Double in
        // Righe che si chiudono e ricominciano come voci sono voci di una riga, anche se il margine è un altro (le pagine pari e dispari).
        let begins = zip(c.lines, c.lines.dropFirst()).filter { hits(ENTRY_END_RE, $0.text) && hits(OPENING_RE, $1.text) }.count
        if c.lines.count > 1, 2 * begins >= c.lines.count - 1 { return own }
        let same = bySide[(c.page % 2) * 2 + c.column] ?? [:], other = bySide[((c.page + 1) % 2) * 2 + c.column] ?? [:]
        guard let side = (same.values.reduce(0, +) > 1 ? same : other).max(by: { ($0.value, $1.key) < ($1.value, $0.key) })?.key,
              own > side + 5, own < side + 60, !c.lines.contains(where: { $0.x0 > own + 5 }) else { return own }
        return side
    }
    let all = zip(section, lefts).flatMap { c, left in c.lines.map { $0.x0 > left + 5 } }
    let hanging = Double(all.filter { $0 }.count) >= 0.2 * Double(all.count)
    // Il passo di riga dentro le voci: il più piccolo che ricorre davvero. Il più frequente, con molte voci di una riga, è lo stacco fra due voci.
    var steps: [Double: Int] = [:]
    for c in section { for (a, b) in zip(c.lines, c.lines.dropFirst()) where a.y0 > b.y0 { steps[((a.y0 - b.y0) * 2).rounded() / 2, default: 0] += 1 } }
    let count = Double(steps.values.reduce(0, +))
    let step = steps.filter { Double($0.value) >= max(2, 0.15 * count) }.keys.min() ?? steps.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key ?? 0
    // Dove le voci sono staccate, una riga corta non ne chiude una: può essere un titolo che va a capo.
    let gapped = Double(steps.filter { $0.key > 1.2 * step }.values.reduce(0, +)) >= 0.2 * count

    var out: [[ReferenceRow]] = []
    for (c, left) in zip(section, lefts) {
        let right = c.lines.map(\.x1).max()!
        for (i, l) in c.lines.enumerated() {
            func closed(_ q: ReferenceRow, _ edge: Double) -> Bool { q.x1 < edge - 0.12 * c.width && hits(ENTRY_END_RE, q.text) }
            let before = i > 0 ? c.lines[i - 1] : out.last?.last
            let opens: Bool
            if out.isEmpty || hits(BRACKET_NUMBER_RE, l.text) { opens = true }
            // Il seguito di una riga rimasta aperta: un anno da solo, o una parola in minuscolo.
            else if hits(ONLY_NUMBER_RE, l.text) || hits(LOWERCASE_START_RE, l.text) && !hits(ENTRY_END_RE, before?.text ?? "") { opens = false }
            else if hanging { opens = l.x0 <= left + 3 }
            else if hits(LOWERCASE_START_RE, l.text) { opens = false }
            else if i > 0 { opens = c.lines[i - 1].y0 - l.y0 > 1.2 * step || !gapped && closed(c.lines[i - 1], right) }
            else { opens = before.map { hits(ENTRY_END_RE, $0.text) } ?? true }
            if opens { out.append([l]) } else { out[out.count - 1].append(l) }
        }
    }
    return out
}

/// Senza quello che viene dopo le voci nella stessa pagina (un elenco di riviste, una tavola): si ferma alla prima voce senza data seguita da altre quasi
/// tutte senza. Una voce sola senza data in mezzo alle altre resta.
private func withoutTail(_ entries: [[ReferenceRow]]) -> [[ReferenceRow]] {
    let dated = entries.map { hits(DATED_RE, entryText($0)) }
    let cut = entries.indices.first { i in
        guard !dated[i] else { return false }
        let next = dated[i..<min(i + 6, dated.count)]
        // In fondo restano una o due voci: sono altro solo se stanno in una pagina nuova.
        return next.count >= 3 ? 3 * next.filter { $0 }.count <= next.count : i > 0 && !next.contains(true) && entries[i][0].page > entries[i - 1][0].page
    }
    return cut.map { Array(entries[..<$0]) } ?? entries
}

/// Le voci sono voci: abbastanza, quasi tutte con un anno o un indirizzo, con una testa da voce (una maiuscola, o la riga che sta per l'autore di
/// prima: «———. 1999»), né troppo corte né lunghe come un discorso.
private func isBibliography(_ entries: [[ReferenceRow]]) -> Bool {
    guard entries.count >= REFERENCES_MIN_ENTRIES else { return false }
    let texts = entries.map(entryText)
    let n = Double(texts.count)
    let lengths = texts.map(\.count).sorted()
    return Double(texts.filter { hits(DATED_RE, $0) }.count) >= REFERENCES_MIN_DATED * n
        && Double(texts.filter { hits(OPENING_RE, $0) }.count) >= REFERENCES_MIN_OPENING * n
        && REFERENCES_MEDIAN_LENGTH.contains(lengths[lengths.count / 2])
        && Double(texts.filter { hits(ANOTHER_WORK_RE, $0) }.count) <= REFERENCES_MAX_SHARED * n
}

/// Il testo di un blocco d'apparato. Per una voce di bibliografia: le sue righe nell'ordine, senza lo spazio che un pezzo di sola
/// punteggiatura lascerebbe davanti a sé.
func apparatusText(_ lines: [LineSummary]) -> String {
    guard lines.first?.referenceGroup != nil else { return joinLines(lines.map(\.text)) }
    func order(_ l: LineSummary) -> Int { if case .reference(_, let k)? = l.hint { return k } else { return .max } }
    let text = joinLines(lines.sorted { order($0) < order($1) }.map(\.text))
    return text.replacingOccurrences(of: "\\s+([,;:.)\\]])(?=\\s|$)", with: "$1", options: .regularExpression)
}

// MARK: - Le voci a cavallo di due pagine

/// Una voce che comincia in una pagina e finisce in un'altra nasce in due nodi: qui torna intera, dove comincia.
func mergedReferences(_ segments: [ContentSegment]) -> [ContentSegment] {
    guard segments.contains(where: { $0.referenceGroup != nil }) else { return segments }
    var out: [ContentSegment] = []
    var at: [Int: Int] = [:]
    for s in segments {
        if let g = s.referenceGroup, let i = at[g] {
            out[i].text = joinLines([out[i].text, s.text])
            continue
        }
        if let g = s.referenceGroup { at[g] = out.count }
        out.append(s)
    }
    return out
}
