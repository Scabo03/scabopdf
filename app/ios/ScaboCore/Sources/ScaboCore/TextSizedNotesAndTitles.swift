//
//  TextSizedNotesAndTitles.swift
//  ScaboCore
//
//  NOTE E TITOLI ALLA TAGLIA DEL TESTO (giro 2 del banco di finanza, 28 dicembre 2026; `docs/BANCO_FINANZA.md` §§ 9.1 e 12).
//
//  Il classificatore del tronco guarda la taglia: una nota è piccola (≤ 0,85 del corpo), un titolo è grande. In molti articoli, rapporti e
//  manuali le note sono stampate appena più piccole del testo (0,86-0,96) e i titoli dei paragrafi alla taglia del testo, col solo numero o il
//  grassetto a distinguerli. Lì le note si leggevano come testo, spesso in mezzo a una frase, e i titoli non si trovavano.
//
//  Le due cure stanno insieme perché da sole si danneggiano: una nota lunga si legge alla fine della sua sezione, e se il titolo dopo non è
//  riconosciuto la sezione non finisce, e la nota arriva decine di pagine più in là (misurato: note a dieci o più pagine dal richiamo da 250 a 489
//  con le sole note, 138 con le due cure).
//
//  ── Le note ──
//  Pagina per pagina: righe in fondo alla colonna (sotto non c'è nessuna riga alla taglia del testo), fra 0,60 e 0,965 della taglia del testo della
//  pagina, con almeno una riga che comincia col suo numero in apice. Il numero dev'essere richiamato in apice nella pagina, o continuare la
//  numerazione della pagina prima, o essere un asterisco. Le righe hanno la taglia di quella col numero: restano fuori bibliografie e citazioni in
//  corpo piccolo che stanno sopra le note. Le righe prima del primo numero sono la coda della nota della pagina prima, se questa ne aveva una.
//
//  ── I titoli ──
//  Tre segnali, sempre con la riga staccata sopra e corta, mai una didascalia, una voce d'indice o una riga che ricorre:
//   • A  numerazione a più livelli col punto finale facoltativo («2.1 Il raccolto»);
//   • B  un numero solo, romano o lettera, col suo segno («1.», «II)», «A.»), IN PROGRESSIONE nel documento: stessa forma, stesso margine, stesso
//        stile, e la serie comincia da uno;
//   • C  riga tutta in grassetto dove il grassetto a riga intera è raro, e la riga sotto non lo è.
//  Dove le righe così sono più di un terzo della pagina è un indice o un elenco, e non se ne prende nessuna. Un titolo va a capo solo se la riga
//  sotto gli sta attaccata e continua (minuscola, o a capo col trattino), e finisce entro tre righe.
//
//  Fuori dai codici, dalla rivista DPC e dai DeJure, che hanno le loro regole. Le righe dentro una risorsa visiva uscita dal flusso non contano. Il
//  testo non cambia mai: cambia il ruolo della riga. I suggerimenti stanno nel profilo (`Profile.lineHints`), perché la classificazione e l'aggancio
//  delle note vedano la stessa scomposizione.
//

import Foundation

/// Che cos'è una riga che per la sola taglia sarebbe testo.
enum LineHint: Equatable, Sendable {
    /// Riga di una nota stampata quasi alla taglia del testo.
    case note
    /// Riga di un titolo alla taglia del testo. `depth`: la profondità della numerazione, `nil` per i titoli con lettera, romano o solo grassetto.
    /// `group`: le righe dello stesso titolo; `first`: quella con cui comincia.
    case title(depth: Int?, group: Int, first: Bool)
    /// Riga di una voce di bibliografia (`bibliographyHints`). `group`: la voce; `order`: il posto della riga nella voce.
    case reference(group: Int, order: Int)
}

/// Il profilo coi suggerimenti di riga di questo documento. Si calcola una volta, dopo l'arredo, in ogni punto che poi scompone le pagine.
func withLineHints(_ profile: Profile, _ extraction: PdfExtraction, _ furniture: Set<String>) -> Profile {
    guard profile.bodySize > 0, !profile.isCodici, !profile.isRivistaDpc, !profile.isDejure else { return profile }
    let doc = HintDocument(extraction, furniture: furniture, lightOnDark: profile.lightTextOnDarkDocument)
    guard doc.body > 0 else { return profile }
    var out = profile
    for key in textSizedNotes(doc) { out.lineHints[key] = .note }
    for (key, hint) in textSizedTitles(doc) where out.lineHints[key] == nil { out.lineHints[key] = hint }
    out.lineHints.merge(bibliographyHints(doc)) { $1 }
    return out
}

// MARK: - Le righe con le loro misure

struct HintSpan {
    let text: String
    let size: Double
    let bold: Bool
}

struct HintLine {
    let key: String
    /// Indice (da zero) della pagina.
    let page: Int
    let text: String
    let norm: String
    let spans: [HintSpan]
    /// Caratteri (senza gli spazi ai bordi dei tratti).
    let count: Int
    let x0: Double, x1: Double, y0: Double, y1: Double
    /// La taglia che porta più caratteri.
    let size: Double
    let boldShare: Double
    /// Dentro la pagina, da 0 (in fondo) a 1 (in testa), il bordo superiore.
    let height01: Double
    /// Si legge: non è arredo né testo invisibile.
    let read: Bool
    var above: Int?
    var below: Int?
    /// Distanza dalla riga sopra e da quella sotto, in passi di riga; `nil` se non ce n'è.
    var gapAbove: Double?
    var gapBelow: Double?
    var colX0: Double?
    var short = false
}

struct HintPage {
    let width: Double
    var lines: [HintLine]
}

struct HintDocument {
    var pages: [HintPage] = []
    /// La taglia che porta più caratteri nel documento.
    var body = 0.0
    var step = 0.0
    var boldShare = 0.0

    init(_ extraction: PdfExtraction, furniture: Set<String>, lightOnDark: Bool) {
        var sizes: [Double: Int] = [:]
        var boldChars = 0, chars = 0
        for page in extraction.pages {
            var lines: [HintLine] = []
            for (i, line) in page.lines.enumerated() where line.insideVisualResource != true {
                let spans = line.spans.filter { !jsTrim($0.text).isEmpty }
                guard !spans.isEmpty else { continue }
                let counts = spans.map { jsTrim($0.text).unicodeScalars.count }
                let total = counts.reduce(0, +)
                var bySize: [(size: Double, count: Int)] = []
                var bold = 0
                for (s, n) in zip(spans, counts) {
                    let k = (s.fontSize * 100).rounded() / 100
                    if let j = bySize.firstIndex(where: { $0.size == k }) { bySize[j].count += n } else { bySize.append((k, n)) }
                    if s.bold { bold += n }
                }
                for (s, n) in bySize { sizes[(s * 10).rounded() / 10, default: 0] += n }
                boldChars += bold; chars += total
                let text = jsTrim(line.spans.map(\.text).joined())
                let sm = summarizeLine(line)
                let key = "\(page.pageIndex):\(i)"
                let y1 = spans.map { $0.bbox.y + $0.bbox.height }.max()!
                lines.append(HintLine(
                    key: key, page: page.pageIndex, text: text, norm: TextFingerprint.normalize(text),
                    spans: spans.map { HintSpan(text: $0.text, size: $0.fontSize, bold: $0.bold) }, count: total,
                    x0: spans.map { $0.bbox.x }.min()!, x1: spans.map { $0.bbox.x + $0.bbox.width }.max()!,
                    y0: spans.map { $0.bbox.y }.min()!, y1: y1,
                    size: bySize.reduce(bySize[0]) { $1.count > $0.count ? $1 : $0 }.size, boldShare: Double(bold) / Double(max(1, total)),
                    height01: page.height > 0 ? y1 / page.height : 0.5,
                    read: !furniture.contains(key) && !isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark)))
            }
            pages.append(HintPage(width: page.width, lines: lines))
        }
        guard let top = sizes.max(by: { ($0.value, $1.key) < ($1.value, $0.key) }) else { return }
        body = top.key
        boldShare = Double(boldChars) / Double(max(1, chars))
        measure()
    }

    func isBody(_ l: HintLine) -> Bool { abs(l.size - body) <= 0.45 }

    /// Il passo di riga del documento, poi per ogni riga le vicine, gli stacchi, la colonna.
    private mutating func measure() {
        var steps: [Double: Int] = [:]
        for p in pages {
            let full = p.lines.filter { isBody($0) && $0.x1 - $0.x0 > 0.25 * p.width }
            for (a, b) in zip(full, full.dropFirst()) {
                let d = a.y0 - b.y0
                if d > 0, d < 3.2 * body { steps[(d * 2).rounded() / 2, default: 0] += 1 }
            }
        }
        step = steps.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key ?? 1.2 * body
        if step <= 0 { step = 1.2 * body }
        for pi in pages.indices {
            let lines = pages[pi].lines
            let column = lines.filter { isBody($0) && $0.count >= 25 }
            for i in lines.indices {
                let r = lines[i], h = r.y1 - r.y0
                var above: Int?, below: Int?
                for (j, q) in lines.enumerated() where j != i && q.x0 < r.x1 && q.x1 > r.x0 {
                    if q.y0 >= r.y1 - 0.35 * h, above == nil || q.y0 < lines[above!].y0 { above = j }
                    if q.y1 <= r.y0 + 0.35 * h, below == nil || q.y1 > lines[below!].y1 { below = j }
                }
                pages[pi].lines[i].above = above
                pages[pi].lines[i].below = below
                pages[pi].lines[i].gapAbove = above.map { (lines[$0].y0 - r.y0) / step }
                pages[pi].lines[i].gapBelow = below.map { (r.y0 - lines[$0].y0) / step }
                let over = column.filter { $0.x0 < r.x1 && $0.x1 > r.x0 }
                if over.count >= 3 {
                    let left = over.map(\.x0).sorted()[over.count / 10]
                    let right = over.map(\.x1).sorted()[over.count - 1 - over.count / 10]
                    pages[pi].lines[i].colX0 = left
                    pages[pi].lines[i].short = right - r.x1 > 0.15 * (right - left)
                }
            }
        }
    }
}

private func matches(_ re: NSRegularExpression, _ s: String) -> NSTextCheckingResult? {
    re.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s))
}

private func group(_ m: NSTextCheckingResult, _ i: Int, _ s: String) -> String? {
    guard let r = Range(m.range(at: i), in: s), !r.isEmpty else { return nil }
    return String(s[r])
}

// MARK: - Le note

let TEXT_SIZED_NOTE_MIN = 0.60
let TEXT_SIZED_NOTE_MAX = 0.965
/// Quanto può scostarsi una riga dalla taglia della riga col numero.
let TEXT_SIZED_NOTE_SIZE_TOLERANCE = 0.35

private let NOTE_SENTENCE_END_RE = try! NSRegularExpression(pattern: "[.!?][»”\"’')\\]]*\\s*$")
private let NOTE_SIGN_RE = try! NSRegularExpression(pattern: "^\\(?(\\d{1,4}|\\*{1,4}|[†‡§¹²³⁴-⁹⁰]+)[).]?$")

/// Il numero (o il segno) di nota in testa alla riga, se il primo tratto è un apice.
func noteSign(_ l: HintLine) -> String? {
    guard l.spans.count >= 2, let m = matches(NOTE_SIGN_RE, jsTrim(l.spans[0].text)) else { return nil }
    let rest = l.spans.dropFirst().map(\.size).max() ?? 0
    return rest > 0 && l.spans[0].size <= 0.93 * rest ? group(m, 1, jsTrim(l.spans[0].text)) : nil
}

/// Il segno (numero, asterisco) con cui la riga comincia, se è un tratto più piccolo del resto: l'apice che apre una nota.
func raisedSign(_ line: LineSummary, atMost ratio: Double = 0.93) -> String? {
    let spans = line.spans.filter { !jsTrim($0.text).isEmpty }
    guard spans.count >= 2, let m = matches(NOTE_SIGN_RE, jsTrim(spans[0].text)) else { return nil }
    return spans[0].fontSize <= ratio * (spans.dropFirst().map(\.fontSize).max() ?? 0) ? group(m, 1, jsTrim(spans[0].text)) : nil
}

private func number(_ sign: String) -> Int? { sign.allSatisfy { $0.isASCII && $0.isNumber } ? Int(sign) : nil }

/// I numeri in apice dentro le righe di testo della pagina, non in testa alla riga.
private func calls(_ lines: [HintLine], body: Double) -> Set<Int> {
    var out = Set<Int>()
    for l in lines where l.size >= 0.93 * body {
        for s in l.spans.dropFirst() where s.size <= 0.8 * l.size {
            if let n = number(s.text.trimmingCharacters(in: CharacterSet(charactersIn: "().,;: \u{00A0}\t\n"))) { out.insert(n) }
        }
    }
    return out
}

/// La taglia del testo di questa pagina: la più grande fra quelle vicine al corpo del documento che ne portano almeno un ottavo.
private func pageBody(_ lines: [HintLine], _ doc: HintDocument) -> Double {
    var chars: [Double: Int] = [:], full: [Double: Int] = [:]
    for l in lines {
        let k = (l.size * 10).rounded() / 10
        chars[k, default: 0] += l.count
        if l.count >= 25 { full[k, default: 0] += 1 }
    }
    let total = Double(max(1, chars.values.reduce(0, +)))
    return chars.filter {
        Double($0.value) >= 0.12 * total && full[$0.key, default: 0] >= 3 && $0.key >= 0.95 * doc.body && $0.key <= 1.15 * doc.body
    }.keys.max() ?? doc.body
}

/// Le righe di nota alla taglia (quasi) del testo.
private func textSizedNotes(_ doc: HintDocument) -> [String] {
    var out: [String] = []
    var last: Int?            // l'ultimo numero di nota accettato
    var open = false          // la pagina prima finiva con una nota
    var midSentence = false   // e la sua ultima riga non chiudeva la frase
    var openSize: Double?
    for page in doc.pages {
        // Anche le righe di soli segni (puntini fra parentesi, una virgola): lasciate fuori resterebbero nel testo, e la nota si dividerebbe lì.
        let lines = page.lines.filter { $0.read }
        let body = pageBody(lines, doc)
        let big = lines.filter { $0.size >= 0.97 * body && $0.count >= 4 }
        var foot = lines.filter { r in
            r.size >= TEXT_SIZED_NOTE_MIN * body && r.size <= TEXT_SIZED_NOTE_MAX * body
                && !big.contains { $0.y1 < r.y0 + 1 && $0.x0 < r.x1 && $0.x1 > r.x0 }
        }
        let twoColumns = page.width > 0 && foot.contains { $0.x0 > 0.5 * page.width } && foot.contains { $0.x1 < 0.52 * page.width }
        func column(_ l: HintLine) -> Int { twoColumns ? Int((l.x0 / (0.45 * page.width)).rounded()) : 0 }
        foot.sort { a, b in
            let ca = column(a), cb = column(b)
            return ca != cb ? ca < cb : a.y0 != b.y0 ? a.y0 > b.y0 : a.x0 < b.x0
        }
        // Il segno vale solo su una riga più piccola anche del testo del documento: in una pagina aperta da un riquadro più grande, un richiamo a
        // inizio riga farebbe nota tutta la colonna sotto.
        let signs = foot.enumerated().compactMap { i, l in
            l.norm.isEmpty || l.size > TEXT_SIZED_NOTE_MAX * doc.body ? nil : noteSign(l).map { (index: i, sign: $0) }
        }
        var accepted: [HintLine] = []
        if let first = signs.first {
            let numbers = signs.compactMap { number($0.sign) }
            let called = !Set(numbers).isDisjoint(with: calls(lines, body: body))
            let follows = numbers.first.map { n in last.map { n == $0 + 1 } ?? false } ?? false
            if called || follows || numbers.isEmpty {
                let size = foot[first.index].size
                var tail: [HintLine] = []
                if open {
                    for l in foot[..<first.index].reversed() {
                        if abs(l.size - size) > TEXT_SIZED_NOTE_SIZE_TOLERANCE { break }
                        tail.append(l)
                    }
                }
                accepted = tail + foot[first.index...].filter { abs($0.size - size) <= TEXT_SIZED_NOTE_SIZE_TOLERANCE || noteSign($0) != nil }
                if let n = numbers.last { last = n }
            }
        } else if open, midSentence, let l = foot.first, let size = openSize, abs(l.size - size) < 0.3 {
            // Una pagina senza numeri di nota: è il seguito solo se la nota era rimasta a metà frase. Una bibliografia in corpo piccolo no.
            accepted = foot.filter { abs($0.size - size) < 0.3 }
        }
        if !accepted.isEmpty {
            var bySize: [Double: Int] = [:]
            for l in accepted { bySize[(l.size * 10).rounded() / 10, default: 0] += 1 }
            openSize = bySize.max { ($0.value, $1.key) < ($1.value, $0.key) }?.key
            out += accepted.map(\.key)
        }
        open = !accepted.isEmpty
        midSentence = accepted.last.map { matches(NOTE_SENTENCE_END_RE, $0.text) == nil } ?? false
    }
    return out
}

// MARK: - I titoli

private let TITLE_LEVELS_RE = try! NSRegularExpression(pattern: "^\\s*(\\d{1,2}(?:\\.\\d{1,2}){1,4})(\\.?)\\s+[A-ZÀ-Ý«“\"‘'(]")
private let TITLE_ONE_RE = try! NSRegularExpression(pattern: "^\\s*(?:(\\d{1,2})|([IVXL]{1,6})|([A-Z]))([.)])\\s+[A-ZÀ-Ý«“\"‘'(]")
private let TITLE_CAPTION_RE = try! NSRegularExpression(
    pattern: "^\\s*(?:grafico|grafici|figura|figure|fig\\.|tabella|tabelle|table|tab\\.|tavola|chart|exhibit|panel|box|riquadro|fonte|source|nota|notes?)(?![\\p{L}\\p{N}])",
    options: [.caseInsensitive])
private let TITLE_INDEX_PAGE_RE = try! NSRegularExpression(
    pattern: "^\\W*(?:indice|sommario|contents|table of contents|index|(?:indice|elenco) delle (?:tavole|figure|tabelle)|list of (?:tables|figures))\\b[\\W\\divxlc]*$",
    options: [.caseInsensitive])
private let TITLE_DOTS_RE = try! NSRegularExpression(pattern: "(?:[.\u{2026}\u{00B7}_]\\s?){4,}")
private let TITLE_PAGE_NUMBER_RE = try! NSRegularExpression(pattern: "\\s\\d{1,4}\\s*$")
private let TITLE_BLOCK_END_RE = try! NSRegularExpression(pattern: "[.!?:;»”)\\]]\\s*$")

private func roman(_ s: String) -> Int {
    let v = s.map { c in ["I": 1, "V": 5, "X": 10, "L": 50][String(c)] ?? 0 }
    return v.indices.reduce(0) { $0 + (($1 + 1 < v.count && v[$1] < v[$1 + 1]) ? -v[$1] : v[$1]) }
}

/// Il numero in coda è quello di una pagina (voce d'indice): sta alla taglia della riga, non in apice.
private func endsWithPageNumber(_ l: HintLine) -> Bool {
    guard matches(TITLE_PAGE_NUMBER_RE, l.text) != nil, let tail = l.spans.last, tail.size >= 0.9 * l.size else { return false }
    let word = jsTrim(tail.text).split(whereSeparator: { $0.isWhitespace }).last.map(String.init) ?? ""
    return word.count <= 4 && word.last?.isNumber == true
}

/// Le righe di titolo alla taglia del testo, coi loro gruppi.
private func textSizedTitles(_ doc: HintDocument) -> [String: LineHint] {
    var repeats: [String: Int] = [:]
    var bodyLines = 0, boldLines = 0
    for p in doc.pages {
        for l in p.lines {
            if l.norm.count >= 3 { repeats[l.norm, default: 0] += 1 }
            if doc.isBody(l) {
                bodyLines += 1
                if l.boldShare > 0.95, l.text.filter(\.isLetter).count >= 2 { boldLines += 1 }
            }
        }
    }
    let boldIsRare = Double(boldLines) <= 0.12 * Double(max(1, bodyLines)) && doc.boldShare < 0.35

    struct Series: Hashable { let form: Character; let sign: String; let margin: Int; let size: Int; let bold: Bool }
    struct Found { let page: Int; let line: Int; var depth: Int? }
    /// I numeri a più livelli in testa a una riga staccata, e quelli che chiedono di trovare il numero prima di loro.
    var levelNumbers = Set<String>(), wanting: [(found: Found, previous: String)] = []
    var a: [Found] = [], b: [(found: Found, series: Series, value: Int)] = [], c: [Found] = []
    /// I titoli a più livelli di una riga sola, e quanti finiscono col punto; e quelli di due o tre righe che finiscono col punto.
    var shortTitles = (all: 0, stopped: 0), stopped: [(found: Found, number: String)] = []

    for (pi, p) in doc.pages.enumerated() {
        // Una pagina che in testa dice «Indice» elenca i titoli, non li apre (anche quando le voci non portano il numero di pagina).
        if p.lines.contains(where: { $0.count <= 25 && $0.height01 > 0.85 && matches(TITLE_INDEX_PAGE_RE, $0.text) != nil }) { continue }
        for (i, l) in p.lines.enumerated() {
            guard l.norm.count >= 3, l.count <= HEADING_MAX_CHARS, l.text.filter(\.isLetter).count >= 2, l.height01 > 0.03, l.height01 < 0.97,
                  l.size >= 0.95 * doc.body, repeats[l.norm, default: 0] < 4, matches(TITLE_DOTS_RE, l.text) == nil, !endsWithPageNumber(l),
                  matches(TITLE_CAPTION_RE, l.text) == nil else { continue }
            // Un titolo numerato lungo riempie la prima riga e finisce nella seconda o nella terza: vale l'ultima.
            let wrapped = l.short ? nil : wrappedTitle(p.lines, from: i)
            guard let end = (wrapped.map { p.lines[$0.last!] } ?? l).text.last else { continue }
            func detached(_ gap: Double) -> Bool { l.gapAbove.map { $0 >= gap } ?? true }
            if let m = matches(TITLE_LEVELS_RE, l.text), let n = group(m, 1, l.text) {
                let dotted = group(m, 2, l.text) != nil
                // Senza il punto finale lo stacco è d'obbligo, e dopo il numero una lettera: «40.7.9.2 (…)» è una citazione. Col punto basta che la
                // riga sopra abbia chiuso il suo blocco.
                let opens = dotted ? detached(1.3) || matches(TITLE_BLOCK_END_RE, p.lines[l.above!].text) != nil
                    : detached(1.3) && l.text.first { !$0.isNumber && $0 != "." && !$0.isWhitespace } != "("
                if opens, l.spans[0].size >= 1.03 * doc.body || ((l.short || wrapped != nil) && !",;:".contains(end)) {
                    let found = Found(page: pi, line: i, depth: n.split(separator: ".").count), parts = n.split(separator: ".")
                    // Una riga corta può essere un titolo anche col punto in fondo. Due o tre righe col punto in fondo sono una frase, a meno che i titoli
                    // corti di questo libro finiscano così anche loro.
                    if l.short { shortTitles.all += 1; shortTitles.stopped += end == "." ? 1 : 0 }
                    if wrapped != nil, end == ".", l.spans[0].size < 1.03 * doc.body { stopped.append((found, n)); continue }
                    levelNumbers.insert(n)
                    // «10.30 Apertura» è un orario: un numero alto dopo il punto vale solo se nel documento c'è quello prima («2.10» dopo «2.9»).
                    if let last = parts.last, !dotted, last.count == 2, let v = Int(last) {
                        if v >= 10 { wanting.append((found, (parts.dropLast().map(String.init) + [String(v - 1)]).joined(separator: "."))) }
                    } else { a.append(found) }
                    continue
                }
            }
            if l.short || wrapped != nil, detached(1.35), !",;:.".contains(end), l.count >= 5, let m = matches(TITLE_ONE_RE, l.text), let sign = group(m, 4, l.text) {
                func add(_ form: Character, _ value: Int, depth: Int?) {
                    b.append((Found(page: pi, line: i, depth: depth),
                              Series(form: form, sign: sign, margin: Int(((l.x0 - (l.colX0 ?? 0)) / 4).rounded()), size: Int((l.size * 2).rounded()),
                                     bold: l.boldShare > 0.5), value))
                }
                func letter(_ s: String) -> Int { Int(s.unicodeScalars.first!.value) - 64 }
                if let n = group(m, 1, l.text), let v = Int(n) { add("n", v, depth: 1) }
                if let r = group(m, 2, l.text) {
                    add("r", roman(r), depth: nil)
                    if r.count == 1 { add("l", letter(r), depth: nil) }   // I, V, X, L possono essere anche lettere di un elenco
                }
                if let s = group(m, 3, l.text) { add("l", letter(s), depth: nil) }
            }
            if boldIsRare, l.boldShare > 0.95, doc.isBody(l), l.short, detached(1.35), !",;:".contains(end), l.count >= 4 {
                let under = l.below.map { p.lines[$0] }
                if under == nil || under!.boldShare < 0.5 || (l.gapBelow ?? 0) >= 1.35 { c.append(Found(page: pi, line: i, depth: nil)) }
            }
        }
    }

    if shortTitles.stopped >= 3, 2 * shortTitles.stopped >= shortTitles.all {
        a += stopped.map(\.found)
        levelNumbers.formUnion(stopped.map(\.number))
    }
    a += wanting.filter { levelNumbers.contains($0.previous) }.map(\.found)

    // La progressione: la serie comincia da uno, e si accetta fino al numero dopo l'ultimo della fila (uno può mancare all'appello).
    var bySeries: [Series: [Int]] = [:]
    for (k, x) in b.enumerated() { bySeries[x.series, default: []].append(k) }
    var good: [Found] = []
    var taken = Set<Int>()
    for key in b.indices {
        let x = b[key]
        let values = Set(bySeries[x.series]!.map { b[$0].value })
        var run = 0
        while values.contains(run + 1) { run += 1 }
        guard x.value >= 1, (run >= 3 && x.value <= run + 1) || (run >= 2 && x.value <= run) else { continue }
        if taken.insert(x.found.page << 20 | x.found.line).inserted { good.append(x.found) }
    }

    // Una pagina dove i candidati sono più di un terzo delle righe è un indice o un elenco, non una pagina coi suoi titoli.
    var perPage: [Int: Int] = [:]
    for f in a + good + c { perPage[f.page, default: 0] += 1 }
    let crowded = Set(perPage.filter { n in
        n.value >= 4 && Double(n.value) > 0.3 * Double(doc.pages[n.key].lines.filter { $0.norm.count >= 3 }.count)
    }.keys)

    var out: [String: LineHint] = [:]
    var groups = 0
    for f in a + good + c where !crowded.contains(f.page) {
        let lines = doc.pages[f.page].lines
        guard out[lines[f.line].key] == nil, let block = titleBlock(lines, from: f.line) else { continue }
        groups += 1
        for i in block where out[lines[i].key] == nil { out[lines[i].key] = .title(depth: f.depth, group: groups, first: i == f.line) }
    }
    return out
}

/// Quante lettere può avere un titolo lungo più righe: di più è una voce d'elenco che non ha il punto in fondo.
let WRAPPED_TITLE_MAX_CHARS = 180
private let TITLE_INNER_NUMBER_RE = try! NSRegularExpression(pattern: "[–—-]\\s*\\d{1,2}(?:\\.\\d{1,2})*\\.\\s")

/// Le righe di un titolo lungo che comincia in `i` con una riga piena (giro «arretrati», 28 dicembre 2026): la seconda, o la terza, gli stanno attaccate, hanno la
/// stessa taglia e lo stesso peso, non tornano più a sinistra della prima (è il rientro di un capoverso numerato, v39), e l'ultima è corta, col suo stacco
/// sotto. `nil` se non è così. Il numero, e la progressione, li guarda chi chiama. Un sommario tutto di fila («4.3. … – 4.4. …») non è un titolo, e nemmeno la
/// voce di un elenco (`isAnItemOfAList`).
private func wrappedTitle(_ lines: [HintLine], from i: Int) -> [Int]? {
    wrappedLines(lines, from: i).flatMap { isAnItemOfAList(lines, $0) ? nil : $0 }
}

/// Lo stesso, a guardare solo la forma.
private func wrappedLines(_ lines: [HintLine], from i: Int) -> [Int]? {
    var block = [i], chars = lines[i].count
    guard matches(TITLE_INNER_NUMBER_RE, lines[i].text) == nil else { return nil }
    while let b = lines[block.last!].below, (lines[block.last!].gapBelow ?? 9) <= 1.3, block.count < 3, !block.contains(b) {
        let l = lines[b]
        guard abs(l.size - lines[i].size) <= 0.3, (l.boldShare > 0.5) == (lines[i].boldShare > 0.5), l.x0 < lines[i].x1, l.x0 >= lines[i].x0 - 3, l.colX0 != nil,
              matches(TITLE_INNER_NUMBER_RE, l.text) == nil,
              matches(TITLE_LEVELS_RE, l.text) == nil, matches(TITLE_ONE_RE, l.text) == nil else { return nil }
        block.append(b)
        chars += l.count
        if l.short { return (l.gapBelow ?? 9) >= 1.3 && chars <= WRAPPED_TITLE_MAX_CHARS ? block : nil }
    }
    return nil
}

private let LEADING_NUMBER_RE = try! NSRegularExpression(pattern: "^\\s*(\\d{1,2}(?:\\.\\d{1,2})*)([.)]?)\\s")

/// Le righe di `block` sono la voce di un elenco, non un titolo: subito sotto comincia quella col numero dopo, o subito sopra (tre righe al più) quella col numero
/// prima; oppure, più lontano nella pagina, il numero vicino apre un capoverso, e allora qui i numeri contano i capoversi (una sentenza, le clausole di un
/// contratto, le raccomandazioni di un rapporto). Un titolo ha il suo testo sotto, e i suoi vicini sono titoli anche loro.
private func isAnItemOfAList(_ lines: [HintLine], _ block: [Int]) -> Bool {
    func number(_ i: Int) -> (levels: [Int], sign: String)? {
        guard let m = matches(LEADING_NUMBER_RE, lines[i].text), let n = group(m, 1, lines[i].text) else { return nil }
        return (n.split(separator: ".").compactMap { Int($0) }, group(m, 2, lines[i].text) ?? "")
    }
    guard let own = number(block[0]), let last = own.levels.last else { return false }
    func isNeighbour(_ i: Int, _ step: Int) -> Bool { number(i).map { $0.sign == own.sign && $0.levels == own.levels.dropLast() + [last + step] } ?? false }
    // In grassetto, o col rientro sporgente (le righe dopo più a destra della prima), è un titolo anche se è più lungo di tre righe (v25, dove il grassetto il PDF
    // non lo dice).
    func opensAParagraph(_ i: Int) -> Bool {
        !lines[i].short && lines[i].boldShare <= 0.5 && lines[i].below.map { lines[$0].x0 <= lines[i].x0 + 3 } ?? true && wrappedLines(lines, from: i) == nil
    }
    if let below = lines[block.last!].below, isNeighbour(below, 1) { return true }
    var up = lines[block[0]].above, down = lines[block.last!].below
    for distance in 0..<lines.count {
        guard let i = up else { break }
        if isNeighbour(i, -1) { return distance < 3 || opensAParagraph(i) }
        up = lines[i].above
    }
    for _ in 0..<lines.count {
        guard let i = down else { break }
        if isNeighbour(i, 1) { return opensAParagraph(i) }
        down = lines[i].below
    }
    return false
}

/// Le righe del titolo che comincia in `i`: se quella sotto gli sta attaccata e continua, il titolo va a capo; vale al più per tre righe, e solo se poi
/// c'è uno stacco. Se lo stacco non arriva non è un titolo, è l'inizio di un capoverso: `nil`.
private func titleBlock(_ lines: [HintLine], from i: Int) -> [Int]? {
    if !lines[i].short, let wrapped = wrappedTitle(lines, from: i) { return wrapped }
    var block = [i]
    while true {
        let l = lines[block.last!]
        guard let b = l.below, (l.gapBelow ?? 9) <= 1.3, abs(lines[b].size - lines[i].size) <= 0.3 else { return block }
        // Un titolo in maiuscolo centrato va a capo in maiuscolo: la riga sotto, centrata come lui, è il suo seguito.
        func caps(_ s: String) -> Bool { let k = s.filter(\.isLetter); return k.count >= 3 && k.allSatisfy(\.isUppercase) }
        let centred = caps(lines[i].text) && caps(lines[b].text) && abs((lines[b].x0 + lines[b].x1) - (l.x0 + l.x1)) <= 12
        let next = centred || lines[b].text.first?.isLowercase == true || "-\u{2010}\u{00AD}".contains(l.text.last ?? " ")
        if !next { return block }
        if block.count == 3 || block.contains(b) { return nil }
        block.append(b)
    }
}

// MARK: - Dentro la pagina

/// Un tratto a sé di due o tre righe corte sullo stesso asse, che comincia con un titolo, è un titolo solo: «TITOLO II» e sotto il suo nome. Capita nelle
/// scansioni, dove il carattere della seconda riga è un altro. Righe allineate a sinistra non lo sono: lì sotto un titolo comincia il testo.
private func isCentredTitle(_ lines: [LineSummary]) -> Bool {
    guard (2...3).contains(lines.count), let first = lines.first, let last = lines.last?.text.last, !".,;:".contains(last) else { return false }
    let axis = first.x0 + first.x1
    return lines.allSatisfy { abs($0.x0 + $0.x1 - axis) <= 8 && $0.text.count <= 60 } && lines.dropFirst().allSatisfy { abs($0.x0 - first.x0) > 3 }
}

/// I titoli alla taglia del testo rimasti nei tratti di corpo, dopo gli altri canali: il titolo spezza il tratto. Se la sua prima riga l'ha già presa un
/// altro canale, il seguito resta com'è: da solo non è un titolo.
func recognizeTextSizedTitles(_ items: [GenItem], _ profile: Profile) -> [GenItem] {
    guard !profile.lineHints.isEmpty else { return items }
    var out: [GenItem] = []
    for item in items {
        guard case let .run(.body, lines) = item, lines.contains(where: { $0.opensHintedTitle }) else { out.append(item); continue }
        var buf: [LineSummary] = []
        var i = 0
        while i < lines.count {
            guard case let .title(depth, group, true)? = lines[i].hint else { buf.append(lines[i]); i += 1; continue }
            var parts = [lines[i]]
            while i + parts.count < lines.count, case let .title(_, g, _)? = lines[i + parts.count].hint, g == group { parts.append(lines[i + parts.count]) }
            if i == 0, isCentredTitle(lines) { parts = lines }
            if !buf.isEmpty { out.append(.run(.body, buf)); buf = [] }
            var line = parts.count == 1 ? parts[0] : mergedLine(parts)
            line.textSizedTitle = depth == nil
            out.append(depth.map { .numberedTitle(line, depth: $0) } ?? .heading(line, level: 4))
            i += parts.count
        }
        if !buf.isEmpty { out.append(.run(.body, buf)) }
    }
    return out
}
