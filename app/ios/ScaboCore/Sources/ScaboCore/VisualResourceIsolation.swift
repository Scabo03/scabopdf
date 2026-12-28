//
//  VisualResourceIsolation.swift
//  ScaboCore
//
//  LE RISORSE VISIVE SICURE ESCONO DAL FLUSSO (LAYER2 § 12.16, decisione 56 del maintainer, 28 dicembre 2026; `docs/RISORSE_VISIVE.md` § 8).
//
//  Una tabella, una figura o un grafico è UN elemento solo nella lettura: lo swipe avanti porta al testo dopo. Le sue scritte si leggono
//  entrando nella risorsa («Leggi la tabella», «Leggi le scritte»), non più nel flusso. La salvaguardia: il testo esce dal flusso solo
//  quando l'app è SICURA che la regione sia una risorsa; nel dubbio resta dov'è, con l'annuncio in più di prima (`insertingVisualResources`).
//
//  PRIMA della classificazione, non dopo. Fino alla build 79 le scritte di una tabella passavano dalla catena come testo: le celle piccole
//  diventavano note, le righe di testa titoli, e una tabella alla taglia del corpo un capoverso solo di migliaia di caratteri. Qui le righe
//  della risorsa si segnano nell'estrazione (`PdfTextLine.insideVisualResource`), `pageItems` le salta, e il loro testo va, com'è stampato,
//  dentro l'elemento. Profilo, arredo e apparato si calcolano sull'estrazione intera, quindi il resto del libro non si muove.
//
//  QUANDO È SICURA. La sicurezza che il modello d'impaginazione dà alla regione è almeno `VISUAL_SURE_CONFIDENCE`, la regione passa le
//  guardie di geometria (le stesse di prima: pagina intera, arredo che ricorre, fregi, copertina, colonne di testo senza un disegno, righe
//  che la attraversano), la pagina non è di quelle che l'app non legge (indici, colophon) e il contenuto non è quasi solo prosa. Misura
//  del 28 dicembre 2026 sulle 237 pagine lette a occhio del banco di finanza: sopra 0,90 le regioni grandi sono 49 tabelle vere su 49 e 27
//  figure vere su 27; le false (una bibliografia, un indice, un frontespizio) stanno sotto. La tavola di una legge con le modifiche in
//  vista, che è testo vero disposto in due colonne, sta sotto 0,78.
//

import Foundation

/// La sicurezza minima del modello perché il testo di una regione esca dal flusso, e perché la risorsa si annunci col suo tipo.
public let VISUAL_SURE_CONFIDENCE = 0.90
/// Una regione fatta quasi solo di prosa resta nel flusso: almeno tante lettere in righe di prosa (circa mezza pagina) e almeno questa quota
/// delle lettere della regione. È la guardia della tavola di legge a fronte, che un giorno il modello potrebbe dare per sicura.
let VISUAL_PROSE_MIN_LETTERS = 1_500
let VISUAL_PROSE_MIN_SHARE = 0.70
/// Una riga di prosa: almeno tante parole, tante lettere e al più tante cifre.
let VISUAL_PROSE_LINE_WORDS = 6
let VISUAL_PROSE_LINE_LETTERS = 40
let VISUAL_PROSE_LINE_DIGITS = 6
/// Una riga che esce dal riquadro di più di tanti punti, a destra o a sinistra, non è della risorsa: resta nel flusso (il titolo di una
/// sezione stampato appena sopra un grafico).
public let VISUAL_LINE_MAX_OVERHANG = 20.0
/// La didascalia esce dal flusso solo se l'annuncio la dice per intero e se sta a ridosso della risorsa.
let VISUAL_CAPTION_MAX_CHARS = 400
let VISUAL_CAPTION_MAX_DISTANCE = 60.0
/// Una didascalia di fianco dev'essere attaccata: fra due colonne lo spazio è di solito maggiore.
let VISUAL_SIDE_CAPTION_MAX_DISTANCE = 12.0
/// Quanti valori a passo costante fanno la scala di un asse, e quindi di una figura un grafico (`hasAxisScale`).
let VISUAL_AXIS_MIN_MARKS = 4

/// Il testo di una risorsa uscita dal flusso: le righe stampate, dall'alto in basso; ogni riga coi suoi pezzi, da sinistra a destra. Le parole
/// sono quelle del PDF, senza cambiarle.
public struct VisualResourceContent: Codable, Equatable, Sendable {
    public var rows: [[String]]
    /// La didascalia uscita dal flusso con la risorsa (l'annuncio la dice intera); `nil` se è rimasta nel flusso o non c'è.
    public var caption: String?
    public init(rows: [[String]], caption: String? = nil) { self.rows = rows; self.caption = caption }

    /// Tutto ciò che è uscito dal flusso, una riga stampata per riga: per la ricerca e per le reti.
    public var plainText: String { ((caption.map { [$0] } ?? []) + rows.map { $0.joined(separator: " ") }).joined(separator: "\n") }
}

extension ContentSegment {
    /// Il testo in cui la ricerca cerca: quello del segmento o, per una risorsa il cui testo è uscito dal flusso, quel testo (non la parola con
    /// cui si annuncia: cercando «tabella» non si fermerebbe su ogni tabella). Un risultato lì porta all'elemento della risorsa.
    public var searchableText: String { visualResource?.content?.plainText ?? text }
}

/// Perché una regione NON è sicura (per il referto e per le reti; nessun testo).
public enum VisualDoubt: String, Codable, Sendable {
    case notVisual, lowConfidence, recurring, wholePage, ornament, cover, overlap, plainText, crossedByText, noText, unreadPage, prose
}

/// Una risorsa sicura, con ciò che esce dal flusso.
public struct IsolatedVisualResource: Equatable, Sendable {
    public var content: VisualResourceContent
    /// Il riquadro della didascalia, corretto dalla geometria (`captionBoxesBySide`); `nil` se non ce n'è una sua.
    public var captionBox: [Double]?
    /// Le righe della pagina (indici nell'estrazione) uscite dal flusso, didascalia compresa.
    public var lineIndices: Set<Int>
}

/// L'esito: l'estrazione con le righe segnate, le risorse sicure per indice del candidato, e il perché delle altre.
public struct VisualIsolation {
    public var extraction: PdfExtraction
    public var resources: [Int: IsolatedVisualResource]
    public var doubts: [Int: VisualDoubt]
    /// Le righe che il flusso non legge (arredo di pagina, `pagina:riga`), se c'è almeno una risorsa sicura: non dicono dove sta la risorsa. Una
    /// testatina che ripete le parole del testo la portava pagine prima.
    var furniture: Set<String> = []
}

/// L'etichetta vale con maiuscole o minuscole («TABELLA A», «Fig. 2»); il suo numero o la sua lettera no, se no «Figure di campi» ne avrebbe una.
private let CAPTION_LABEL_RE = try! NSRegularExpression(
    pattern: "^\\s*(?i:(?:segue|cont\\.?|continua|annex|appendix|allegato|appendice)\\s+)?"
        + "(?i:tabella|tab\\.?|table|tavola|tav\\.?|figura|fig\\.?|figure|grafico|graf\\.?|chart|graph|schema|scheme|diagramma|diagram"
        + "|prospetto|box|riquadro|exhibit|panel|pannello)\\s*(?i:n\\.?\\s*)?(?:[A-Z]?[0-9]+|[IVXLC]+|[A-Z])(?:[.\\-\u{2013}][0-9A-Za-z]+)*"
        + "\\s*(?:[.:\u{2013}\u{2014}\\-|)]|$|\\s*[\"\u{201C}\u{00AB}]?\\p{Lu}|\\s*\\()")
private let CHART_WORD_RE = try! NSRegularExpression(
    pattern: "^\\s*(?:grafico|graf\\.|chart|graph)\\b", options: [.caseInsensitive])

/// Vero se il testo comincia come l'etichetta di una tabella o di una figura («Tabella 3 – …», «Chart B …», «Segue Tab. 8»).
func opensWithResourceLabel(_ text: String) -> Bool {
    CAPTION_LABEL_RE.firstMatch(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text)) != nil
}

/// Una riga di prosa (vedi `VISUAL_PROSE_LINE_WORDS`): le lettere che porta, o zero se non lo è.
func proseLetters(_ text: String) -> Int {
    var letters = 0, digits = 0, words = 0, run = 0
    for ch in text {
        if ch.isLetter { letters += 1; run += 1; if run == 2 { words += 1 } } else { run = 0; if ch.isNumber { digits += 1 } }
    }
    return words >= VISUAL_PROSE_LINE_WORDS && letters >= VISUAL_PROSE_LINE_LETTERS && digits <= VISUAL_PROSE_LINE_DIGITS ? letters : 0
}

/// Le righe stampate di una regione: i pezzi alla stessa altezza stanno insieme, da sinistra a destra. `boxes` in alto-sinistra.
func printedRows(_ pieces: [(text: String, box: [Double])]) -> [[String]] {
    let sorted = pieces.enumerated().sorted { a, b in
        let ca = (a.element.box[1] + a.element.box[3]) / 2, cb = (b.element.box[1] + b.element.box[3]) / 2
        return ca != cb ? ca < cb : a.offset < b.offset
    }.map { $0.element }
    var rows: [(top: Double, bottom: Double, pieces: [(text: String, box: [Double])])] = []
    for p in sorted {
        let top = p.box[1], bottom = p.box[3], center = (top + bottom) / 2
        // Sta nella riga aperta se il suo centro cade nella fascia di quella riga e viceversa: una cella alta non si prende le righe sotto.
        if let last = rows.last, center <= last.bottom, (last.top + last.bottom) / 2 >= top {
            rows[rows.count - 1].pieces.append(p)
        } else {
            rows.append((top, bottom, [p]))
        }
    }
    var cells = rows.map { row in
        row.pieces.enumerated().sorted { a, b in
            a.element.box[0] != b.element.box[0] ? a.element.box[0] < b.element.box[0] : a.offset < b.offset
        }.map { $0.element }
    }
    // Una parola spezzata a capo dentro la sua colonna torna intera, com'è nel flusso (`joinLines`): se no si sentirebbe «raccol-», poi «to», e
    // la ricerca non la troverebbe. Il seguito è il pezzo che comincia in minuscolo nella riga sotto, nella stessa colonna: quello che le sta più
    // sotto, e per almeno metà. Se non è lui, la parola resta spezzata.
    for r in cells.indices.dropLast() {
        for p in cells[r].indices {
            let piece = cells[r][p]
            func under(_ x: (text: String, box: [Double])) -> Double { min(x.box[2], piece.box[2]) - max(x.box[0], piece.box[0]) }
            guard endsWithLetterHyphen(piece.text), let q = cells[r + 1].indices.max(by: { under(cells[r + 1][$0]) < under(cells[r + 1][$1]) }),
                  case let next = cells[r + 1][q], next.text.first?.isLowercase ?? false,
                  under(next) > 0.5 * min(next.box[2] - next.box[0], piece.box[2] - piece.box[0]) else { continue }
            let words = cells[r + 1][q].text.split(maxSplits: 1, whereSeparator: { $0.isWhitespace })
            guard let head = words.first else { continue }
            cells[r][p].text = joinLines([piece.text, String(head)])
            cells[r + 1][q].text = words.count > 1 ? String(words[1]) : ""
        }
    }
    return cells.map { $0.map(\.text).filter { !$0.isEmpty } }.filter { !$0.isEmpty }
}

/// Decide quali regioni sono risorse SICURE e segna le loro righe nell'estrazione. Puro: stesso ingresso, stessa uscita; non guarda il
/// flusso, perché gira prima che ci sia. Le regioni non sicure restano a `insertingVisualResources`, con le sue guardie di sempre.
public func isolatingSureVisualResources(_ candidates: [VisualRegionCandidate], extraction: PdfExtraction) -> VisualIsolation {
    var out = VisualIsolation(extraction: extraction, resources: [:], doubts: [:])
    guard !candidates.isEmpty else { return out }
    var arrayIndex: [Int: Int] = [:]
    for (i, p) in extraction.pages.enumerated() { arrayIndex[p.pageIndex] = i }
    let recurring = recurringCandidateIndices(candidates) { i in
        arrayIndex[candidates[i].pageIndex].map { visualRegionLetters(candidates[i], extraction.pages[$0]) }
    }
    let unread = UnreadPages(extraction)
    let captions = captionBoxesBySide(candidates)
    var taken: [Int: [[Double]]] = [:]   // riquadri delle risorse sicure già accettate, per pagina

    for ci in orderedCandidateIndices(candidates) {
        let c = candidates[ci]
        func doubt(_ d: VisualDoubt) { out.doubts[ci] = d }
        guard c.bbox.count == 4, c.label == "table" || c.label == "picture" else { doubt(.notVisual); continue }
        guard c.confidence >= VISUAL_SURE_CONFIDENCE, c.confidenceUnmeasured != true else { doubt(.lowConfidence); continue }
        let isTable = c.label == "table"
        if recurring.contains(ci) { doubt(.recurring); continue }
        let pageArea = c.pageWidth * c.pageHeight
        guard pageArea > 0, area(c.bbox) < VISUAL_MAX_PAGE_FRACTION * pageArea else { doubt(.wholePage); continue }
        if !isTable {
            if area(c.bbox) < VISUAL_MIN_FIGURE_FRACTION * pageArea { doubt(.ornament); continue }
            let n = extraction.pageCount
            if n >= VISUAL_COVER_MIN_PAGES && (c.pageIndex == 0 || c.pageIndex >= n - 2) { doubt(.cover); continue }
        }
        if let prev = taken[c.pageIndex], prev.contains(where: { intersection($0, c.bbox) > 0.5 * min(area($0), area(c.bbox)) }) {
            doubt(.overlap); continue
        }
        guard let pi = arrayIndex[c.pageIndex] else { doubt(.noText); continue }
        let page = out.extraction.pages[pi]
        let boxes = page.lines.map { topLeftBox($0.bbox, pageHeight: page.height) }
        if !isTable, boxes.contains(where: { lineCrossesRegion($0, c.bbox) }) { doubt(.crossedByText); continue }

        // Le righe della risorsa: il centro nel riquadro, senza sporgere oltre `VISUAL_LINE_MAX_OVERHANG`, con del testo, e non già prese da
        // un'altra risorsa.
        let lightOnDark = extraction.lightTextOnDarkDocument == true
        var own: [Int] = []
        // Le scritte chiare (l'intestazione bianca su fondo scuro, il valore dentro una barra): il flusso le scarta, perché non sa se si vedono; dentro la
        // risorsa si leggono, se no la finestra le tacerebbe. Non contano per decidere se la regione è sicura.
        var light: [Int] = []
        for (i, line) in page.lines.enumerated()
        where line.insideVisualResource != true && lineCenterInside(boxes[i], c.bbox)
            && boxes[i][0] >= c.bbox[0] - VISUAL_LINE_MAX_OVERHANG && boxes[i][2] <= c.bbox[2] + VISUAL_LINE_MAX_OVERHANG {
            let sm = summarizeLine(line)
            if sm.text.isEmpty { continue }
            if isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark) { light.append(i) } else { own.append(i) }
        }
        guard !own.isEmpty else { doubt(.noText); continue }
        if isTable, own.count >= 2, c.graphicsInside == 0 { doubt(.plainText); continue }
        if unread.contains(c.pageIndex) { doubt(.unreadPage); continue }
        // Solo arredo di pagina (il marchio dell'editore con la sua riga ricorrente): l'app non lo legge, e una risorsa lì sarebbe un passo in più.
        if own.allSatisfy({ unread.isFurniture(page: c.pageIndex, line: $0) }) { doubt(.noText); continue }
        // Un testo di legge con le modifiche in vista: gli avvisi del testo tolto e di quello aggiunto si dicono solo nel flusso (`RevisedText.swift`), e il testo resta lì.
        if own.contains(where: { page.lines[$0].spans.contains { $0.revision != nil } }) { doubt(.prose); continue }
        let texts = own.map { summarizeLine(page.lines[$0]).text }
        let letters = texts.reduce(0) { $0 + $1.reduce(0) { $0 + ($1.isLetter ? 1 : 0) } }
        let prose = texts.reduce(0) { $0 + proseLetters($1) }
        if prose >= VISUAL_PROSE_MIN_LETTERS, Double(prose) >= VISUAL_PROSE_MIN_SHARE * Double(letters) { doubt(.prose); continue }

        let inside = (own + light.filter { !TextFingerprint.normalize(summarizeLine(page.lines[$0]).text).isEmpty }).sorted()
        var lines = Set(inside)
        let caption = captions[ci].flatMap { sureCaption(c, $0, page: page, boxes: boxes, excluding: lines, lightOnDark: lightOnDark) }
        if let caption { lines.formUnion(caption.lines) }
        var rows = printedRows(inside.map { (text: summarizeLine(page.lines[$0]).text, box: boxes[$0]) })
        // Quella che il modello ha trovato fuori vale solo se è una didascalia: a volte è la riga della fonte.
        let labelledOutside = caption != nil || opensWithResourceLabel(captionText(captions[ci], page))
        let printedInside = labelledOutside ? nil : takeInnerCaption(&rows)
        out.resources[ci] = IsolatedVisualResource(
            content: VisualResourceContent(rows: rows, caption: caption?.text ?? printedInside), captionBox: captions[ci], lineIndices: lines)
        taken[c.pageIndex, default: []].append(c.bbox)
        for i in lines { out.extraction.pages[pi].lines[i].insideVisualResource = true }
    }
    if !out.resources.isEmpty { out.furniture = unread.furniture }
    return out
}

/// Vero se la didascalia sta a ridosso della regione: sopra o sotto, nella stessa colonna, oppure di fianco, alla sua altezza.
private func captionTouches(_ cap: [Double], _ region: [Double]) -> Bool {
    let across = min(cap[2], region[2]) - max(cap[0], region[0]), along = min(cap[3], region[3]) - max(cap[1], region[1])
    if across > 0 { return -along <= VISUAL_CAPTION_MAX_DISTANCE }
    return along > 0 && -across <= VISUAL_SIDE_CAPTION_MAX_DISTANCE
}

/// La didascalia di ogni candidato, corretta dalla geometria. Il modello a volte lega la didascalia alla regione sbagliata della pagina (la
/// seconda metà di una tabella, in cima all'altra colonna): una didascalia che non tocca la sua regione passa a quella che tocca, se ne è
/// priva; se non tocca nessuna non è di nessuna.
private func captionBoxesBySide(_ candidates: [VisualRegionCandidate]) -> [Int: [Double]] {
    var out: [Int: [Double]] = [:]
    var orphans: [(page: Int, box: [Double])] = []
    for (i, c) in candidates.enumerated() where c.bbox.count == 4 {
        guard let cap = c.captionBBox, cap.count == 4 else { continue }
        if captionTouches(cap, c.bbox) { out[i] = cap } else { orphans.append((c.pageIndex, cap)) }
    }
    for o in orphans {
        let near = candidates.indices.filter {
            candidates[$0].pageIndex == o.page && candidates[$0].bbox.count == 4 && out[$0] == nil && captionTouches(o.box, candidates[$0].bbox)
        }
        if near.count == 1 { out[near[0]] = o.box }
    }
    return out
}

/// La didascalia che può uscire dal flusso con la sua risorsa: comincia con un'etichetta («Tabella 3») e l'annuncio la dice intera. Se no
/// resta nel flusso, e l'annuncio la ripete come prima.
private func sureCaption(
    _ c: VisualRegionCandidate, _ cap: [Double], page: PdfPageExtraction, boxes: [[Double]], excluding own: Set<Int>, lightOnDark: Bool
) -> (text: String, lines: Set<Int>)? {
    var found: [Int] = []
    var parts: [String] = []
    for (i, line) in page.lines.enumerated() where !own.contains(i) && lineCenterInside(boxes[i], cap) {
        let sm = summarizeLine(line)
        if sm.text.isEmpty { continue }
        // Una riga già di un'altra risorsa, invisibile o che sporge dal riquadro della didascalia: non è certo che sia sua.
        guard line.insideVisualResource != true, !isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark),
              boxes[i][0] >= cap[0] - VISUAL_LINE_MAX_OVERHANG, boxes[i][2] <= cap[2] + VISUAL_LINE_MAX_OVERHANG else { return nil }
        found.append(i)
        parts.append(sm.text)
    }
    let text = joinLines(parts)
    guard !found.isEmpty, text.count <= VISUAL_CAPTION_MAX_CHARS, opensWithResourceLabel(text) else { return nil }
    return (text, Set(found))
}

/// La didascalia stampata dentro il riquadro, quando il modello non ne ha trovata una fuori: la prima riga, o l'ultima, se comincia con la sua
/// etichetta («Figura 4 – …»). Passa dalle righe all'annuncio: se no si sentirebbe solo «Figura», e il resto soltanto aprendola.
private func takeInnerCaption(_ rows: inout [[String]]) -> String? {
    guard rows.count >= 2 else { return nil }
    func label(_ i: Int) -> String? {
        let text = rows[i].joined(separator: " ")
        return text.count <= VISUAL_CAPTION_MAX_CHARS && opensWithResourceLabel(text) ? text : nil
    }
    if let first = label(0) {
        // A capo: la riga dopo continua in minuscolo.
        if rows.count >= 3, rows[1].count == 1, rows[1][0].first?.isLowercase == true, first.count + rows[1][0].count < VISUAL_CAPTION_MAX_CHARS {
            let text = joinLines([first, rows[1][0]])
            rows.removeFirst(2)
            return text
        }
        rows.removeFirst()
        return first
    }
    guard let last = label(rows.count - 1) else { return nil }
    rows.removeLast()
    return last
}

/// Le pagine che l'app non legge per scelta (indici, sommari, colophon): lì una regione non diventa una risorsa. Si calcolano una volta sola, e
/// solo se una regione è arrivata fin lì.
private final class UnreadPages {
    private let extraction: PdfExtraction
    private var ready: (profile: Profile, furniture: Set<String>, limit: Int, apparatus: [Int: SemanticCategory])?
    private var known: [Int: Bool] = [:]

    init(_ extraction: PdfExtraction) { self.extraction = extraction }

    private func prepare() {
        guard ready == nil else { return }
        let furniture = detectFurniture(extraction)
        ready = (estimateProfile(extraction), furniture, frontMatterRegionLimit(extraction.pageCount), detectApparatus(extraction, furniture))
    }

    /// L'arredo di pagina (testatine, piè di pagina, timbri), per `pagina:riga`: il flusso lo salta.
    var furniture: Set<String> {
        prepare()
        return ready?.furniture ?? []
    }

    func isFurniture(page: Int, line: Int) -> Bool { furniture.contains("\(page):\(line)") }

    func contains(_ pageIndex: Int) -> Bool {
        if let k = known[pageIndex] { return k }
        prepare()
        var unread = false
        if let r = ready, let page = extraction.pages.first(where: { $0.pageIndex == pageIndex }) {
            let items = pageItems(page, r.profile, r.furniture, r.limit, r.apparatus)
            if items.count == 1, case .apparatus = items[0] { unread = true }
        }
        known[pageIndex] = unread
        return unread
    }
}

// MARK: - Come si annuncia

/// La parola con cui la risorsa si annuncia: il suo tipo se il modello è sicuro, altrimenti la dizione generica. «Grafico» solo se lo dice la
/// didascalia o se dentro c'è la scala di un asse (`hasAxisScale`); le altre figure (schemi, carte, fotografie, grafici che sono soltanto
/// un'immagine) sono «Figura», che è vero di tutte.
func visualResourceWord(_ c: VisualRegionCandidate, caption: String, lines: [String]) -> String {
    guard c.confidence >= VISUAL_SURE_CONFIDENCE else { return VISUAL_GENERIC_WORD }
    if c.label == "table" { return VisualResourceKind.table.word }
    if CHART_WORD_RE.firstMatch(in: caption, range: NSRange(caption.startIndex..<caption.endIndex, in: caption)) != nil { return VISUAL_CHART_WORD }
    return hasAxisScale(lines) ? VISUAL_CHART_WORD : VisualResourceKind.figure.word
}

/// Vero se fra i numeri scritti c'è la scala di un asse: almeno `VISUAL_AXIS_MIN_MARKS` valori a passo costante (0, 10, 20, 30; 2015, 2016,
/// 2017, 2018). I numeri di una legenda o di un elenco (da uno in su) e le cifre sparse su una carta o in uno schema non lo sono: contandole
/// soltanto, una carta con le consistenze degli eserciti si annunciava «Grafico».
func hasAxisScale(_ lines: [String]) -> Bool {
    var values = Set<Int>()   // in millesimi, per confrontare senza errori di virgola
    for l in lines {
        for token in l.split(whereSeparator: { $0.isWhitespace }) {
            if let v = plainNumber(token) { values.insert(v) }
        }
    }
    guard values.count >= VISUAL_AXIS_MIN_MARKS else { return false }
    let legend = values.contains(1000) && values.contains(2000) && values.contains(3000)
    let sorted = values.sorted()
    for (i, a) in sorted.enumerated() {
        for b in sorted[(i + 1)...] {
            let step = b - a
            guard (2..<VISUAL_AXIS_MIN_MARKS).allSatisfy({ values.contains(a + $0 * step) }) else { continue }
            if (0..<VISUAL_AXIS_MIN_MARKS).contains(where: { a + $0 * step == 0 }) { return true }
            if step == 1000 ? a >= 100_000 : !legend { return true }
        }
    }
    return false
}

/// Il valore, in millesimi, di una scritta che è soltanto un numero, con la virgola o il punto, il segno, «%» o «€»; `nil` per ogni altra
/// («3.» di un elenco, «(15.000)», una data). Tre cifre dopo un separatore sono migliaia.
private func plainNumber(_ token: Substring) -> Int? {
    var t = token
    var negative = false
    if let f = t.first, "-–−+".contains(f) { negative = f != "+"; t = t.dropFirst() }
    if let f = t.first, "€$£".contains(f) { t = t.dropFirst() }
    while let l = t.last, "%€".contains(l) { t = t.dropLast() }
    guard !t.isEmpty, t.count <= 12, t.allSatisfy({ ($0.isASCII && $0.isNumber) || $0 == "." || $0 == "," }),
          t.first!.isNumber, t.last!.isNumber else { return nil }
    let parts = t.split(omittingEmptySubsequences: false) { $0 == "." || $0 == "," }.map(String.init)
    guard parts.allSatisfy({ !$0.isEmpty }) else { return nil }
    let value: Int?
    if parts.count == 1 {
        value = Int(parts[0]).map { $0 * 1000 }
    } else if parts.dropFirst().allSatisfy({ $0.count == 3 }), parts[0] != "0" {
        value = Int(parts.joined()).map { $0 * 1000 }
    } else if parts.count == 2, parts[1].count <= 3 {
        value = Int(parts[0] + parts[1] + String(repeating: "0", count: 3 - parts[1].count))
    } else { value = nil }
    return value.map { negative ? -$0 : $0 }
}

/// La dizione generica, quando il tipo non è sicuro.
let VISUAL_GENERIC_WORD = "Risorsa visiva"
let VISUAL_CHART_WORD = "Grafico"

/// Il testo dell'elemento: «Tabella: <didascalia>». Se la didascalia comincia già con la stessa parola la parola non si ripete («Tabella 3. …»).
func visualResourceText(word: String, caption: String) -> String {
    if caption.isEmpty { return word }
    if caption.lowercased().hasPrefix(word.lowercased()) { return caption }
    return "\(word): \(caption)"
}
