//
//  RevisedText.swift
//  ScaboCore
//
//  IL TESTO TOLTO E IL TESTO AGGIUNTO SI DICONO (LAYER2 § 12.16, decisioni 57 e 58 del maintainer, 27 e 28 dicembre 2026). In un testo di legge con le
//  modifiche in vista le parole tolte sono stampate con una riga sopra e quelle nuove in un altro colore: fino alla build 80 si leggevano come le altre, e chi
//  ascoltava sentiva due versioni della stessa norma senza sapere quale vale. Ora ogni tratto barrato sta fra «inizio testo barrato» e «fine testo barrato»,
//  e ogni tratto aggiunto fra «inizio testo aggiunto» e «fine testo aggiunto», su iPhone, iPad e Mac; un tratto che è una frase o un capoverso intero sta in un
//  blocco suo, coi suoi due avvisi.
//
//  L'estrattore segna gli span barrati (`PdfSpan.struck`, ScaboChain `PageDrawing`); quelli aggiunti li riconosce `markingAddedText` (AddedText.swift), solo nei
//  documenti che ne hanno di barrati. Il segno viaggia dentro il testo della riga con caratteri di uso privato, che si uniscono da una riga all'altra e da una pagina
//  all'altra, e diventano le parole solo quando nascono i segmenti: la classificazione vede il testo di sempre, e un tratto lungo dieci righe ha un avviso
//  solo prima e uno solo dopo.
//

import Foundation

/// Le parole della decisione 57 e della 58.
public let STRUCK_TEXT_OPENING = "inizio testo barrato"
public let STRUCK_TEXT_CLOSING = "fine testo barrato"
public let ADDED_TEXT_OPENING = "inizio testo aggiunto"
public let ADDED_TEXT_CLOSING = "fine testo aggiunto"

/// Che cosa la modifica fa a un tratto di testo.
enum Revision: CaseIterable {
    case struck, added

    var opening: String { self == .struck ? STRUCK_TEXT_OPENING : ADDED_TEXT_OPENING }
    var closing: String { self == .struck ? STRUCK_TEXT_CLOSING : ADDED_TEXT_CLOSING }
    /// I segni nel testo della riga.
    var on: Character { self == .struck ? "\u{E0F1}" : "\u{E0F3}" }
    var off: Character { self == .struck ? "\u{E0F2}" : "\u{E0F4}" }
    /// Con che cosa comincia la sigla dei blocchi staccati.
    var blockMark: String { self == .struck ? "s" : "a" }
}

extension PdfSpan {
    var revision: Revision? { struck == true ? .struck : added == true ? .added : nil }
}

/// Il testo di una riga, coi segni attorno ai tratti barrati e a quelli aggiunti. Senza, è il testo di sempre.
func lineTextMarkingRevisions(_ spans: [PdfSpan]) -> String {
    // I quattro segni sono di uso privato: se il carattere tipografico del libro ne usa uno per un disegno suo, non deve sembrare un avviso.
    func clean(_ s: String) -> String { s.utf16.contains { (0xE0F1...0xE0F4).contains($0) } ? s.filter { c in !Revision.allCases.contains { $0.on == c || $0.off == c } } : s }
    guard spans.contains(where: { $0.revision != nil }) else { return clean(spans.map(\.text).joined()) }
    var out = "", open: Revision?
    for s in spans.map({ s in var t = s; t.text = clean(s.text); return t }) {
        // Uno spazio fra due tratti uguali non li divide, e uno spazio da solo non ne apre uno.
        if s.revision != open, !s.text.trimmingCharacters(in: .whitespaces).isEmpty {
            if let open { out.append(open.off) }
            if let next = s.revision { out.append(next.on) }
            open = s.revision
        }
        out += s.text
    }
    if let open { out.append(open.off) }
    return out
}

extension String {
    /// Il testo fino a `span` compreso, senza il segno di chiusura che `lineTextMarkingRevisions` mette in fondo a una riga che finisce con un tratto.
    func droppingLastMark(_ span: PdfSpan) -> Substring { hasSuffix(span.text) ? self[...] : dropLast() }
}

private func replacing(_ s: String, _ pattern: String, _ with: String) -> String {
    s.replacingOccurrences(of: pattern, with: with, options: .regularExpression)
}

private func carriesMarks(_ text: String) -> Bool { text.contains { c in Revision.allCases.contains { $0.on == c || $0.off == c } } }

/// Vero se il testo porta i segni o le parole di una modifica.
func carriesRevisions(_ text: String) -> Bool { carriesMarks(text) || Revision.allCases.contains { text.contains($0.closing) } }

/// Il testo con le parole al posto dei segni. Due tratti uguali di seguito (la fine di una riga e l'inizio della dopo) sono uno solo, e la parola spezzata
/// in mezzo torna intera; un tratto senza lettere né cifre non si annuncia.
func spokenRevisions(_ text: String) -> String {
    guard carriesMarks(text) else { return text }
    var t = text
    for r in Revision.allCases {
        t = replacing(t, "(?<=\\p{L})[-\u{2010}]\(r.off)\\s*\(r.on)\\s*(?=\\p{Ll})", "")
        t = replacing(t, "\(r.off)(\\s*)\(r.on)", " ")
    }
    var out = "", rest = Substring(t)
    while let start = rest.firstIndex(where: { c in Revision.allCases.contains { $0.on == c } }), let r = Revision.allCases.first(where: { $0.on == rest[start] }) {
        out += rest[..<start]
        rest = rest[rest.index(after: start)...]
        let end = rest.firstIndex(of: r.off) ?? rest.endIndex
        let printed = rest[..<end].filter { c in !Revision.allCases.contains { $0.on == c } }, own = printed.trimmingCharacters(in: .whitespacesAndNewlines)
        rest = end < rest.endIndex ? rest[rest.index(after: end)...] : rest[rest.endIndex...]
        // Un segno da solo resta com'è, coi suoi spazi.
        guard own.contains(where: { $0.isLetter || $0.isNumber }) else {
            if let first = own.first, ",;:.!?)]»”".contains(first) { out = replacing(out, "\\s+$", "") + String(printed.drop(while: \.isWhitespace)) } else { out += printed }
            continue
        }
        out = withPause(out)
        out += (out.isEmpty ? capitalized(r.opening) : r.opening) + ", " + withPause(own).trimmingCharacters(in: .whitespaces) + " " + r.closing
        // Dopo: la punteggiatura che segue resta attaccata; una parola vuole la sua pausa.
        let after = rest.drop(while: \.isWhitespace)
        if let next = after.first { out += ",;:.!?)]»”".contains(next) ? "" : ", "; rest = after }
    }
    return replacing((out + rest).filter { c in !Revision.allCases.contains { $0.off == c } }, " {2,}", " ").trimmingCharacters(in: .whitespaces)
}

/// Il testo con una virgola in fondo, se non finisce già con un segno, e uno spazio: è la pausa prima dell'avviso.
private func withPause(_ s: String) -> String {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let last = t.last else { return "" }
    return t + (",;:.!?(«“[".contains(last) ? " " : ", ")
}

private func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

/// Il documento con le parole al posto dei segni, in ogni suo testo.
public func speakingRevisions(_ document: ScabopdfDocument) -> ScabopdfDocument {
    guard document.structure.contains(where: { $0.text.map(carriesRevisions) ?? false }) else { return document }
    var out = document
    for i in out.structure.indices { out.structure[i].text = out.structure[i].text.map(spokenRevisions) }
    return out
}

/// Dove stanno gli avvisi in un testo già a parole.
func revisionNoticeRanges(_ text: String) -> [Range<String.Index>] {
    guard text.range(of: "testo barrato", options: .caseInsensitive) != nil || text.range(of: "testo aggiunto", options: .caseInsensitive) != nil else { return [] }
    var out: [Range<String.Index>] = []
    for notice in Revision.allCases.flatMap({ [$0.opening, $0.closing] }) {
        var from = text.startIndex
        while let r = text.range(of: notice, options: .caseInsensitive, range: from..<text.endIndex) { out.append(r); from = r.upperBound }
    }
    return out
}

func withoutRevisionNotices(_ text: String) -> String {
    var out = text
    for r in revisionNoticeRanges(text).sorted(by: { $0.lowerBound > $1.lowerBound }) { out.removeSubrange(r) }
    return out
}

// MARK: - Un testo diviso

/// I pezzi di un testo coi segni, diviso prima che diventino parole (le note brevi dentro un capoverso): ogni tratto a cavallo di due pezzi ha i suoi segni in
/// tutti e due. Senza, il secondo pezzo di una frase barrata si leggeva come testo che vale.
func balancingMarks(_ pieces: [String]) -> [String] {
    guard pieces.contains(where: carriesMarks) else { return pieces }
    var open: Revision?
    return pieces.map { piece in
        var out = open.map { String($0.on) + piece } ?? piece
        for c in piece {
            if let r = Revision.allCases.first(where: { $0.on == c }) { open = r } else if open?.off == c { open = nil }
        }
        if let open { out.append(open.off) }
        return out
    }
}

/// Il testo di un elemento come lo guarda la ricucitura fra le pagine: senza l'avviso che lo chiude, o che lo apre, si vede se la frase continua.
func withoutClosingNotice(_ text: String) -> String {
    Revision.allCases.contains { text.hasSuffix($0.closing) } ? replacing(text, ",?\\s*fine testo (?:barrato|aggiunto)$", "") : text
}
func withoutOpeningNotice(_ text: String) -> String {
    text.hasPrefix("Inizio testo ") || text.hasPrefix("inizio testo ") ? replacing(text, "^[Ii]nizio testo (?:barrato|aggiunto),\\s*", "") : text
}
/// Vero per il segno che chiude un tratto, o per quello che lo apre.
func isRevisionMark(_ c: Character, closing: Bool) -> Bool { closing ? c == "\u{E0F2}" || c == "\u{E0F4}" : c == "\u{E0F1}" || c == "\u{E0F3}" }

/// Due metà dello stesso tratto, l'una con la sua fine e l'altra col suo inizio: tornano un tratto solo, e la parola spezzata in mezzo torna intera. `nil` se non
/// sono dello stesso tratto. `offset`: dove comincia la seconda.
func joiningRevisedHalves(_ a: String, _ b: String) -> (text: String, offset: Int)? {
    guard let r = Revision.allCases.first(where: { a.hasSuffix($0.closing) }), b.range(of: r.opening + ",", options: [.anchored, .caseInsensitive]) != nil else { return nil }
    let head = withoutClosingNotice(a), tail = withoutOpeningNotice(b)
    let kept = endsWithLetterHyphenG(head) && tail.first?.isLowercase == true ? String(head.dropLast()) : head + " "
    return (kept + tail, kept.count)
}

// MARK: - I blocchi

/// I tratti dentro un testo già a parole: gli intervalli da «inizio» a «fine» compresi.
private func ranges(_ r: Revision, _ text: String) -> [Range<String.Index>] {
    var out: [Range<String.Index>] = []
    var from = text.startIndex
    while let a = text.range(of: r.opening, options: .caseInsensitive, range: from..<text.endIndex), let b = text.range(of: r.closing, range: a.upperBound..<text.endIndex) {
        out.append(a.lowerBound..<b.upperBound)
        from = b.upperBound
    }
    return out
}

/// Un tratto lungo può finire diviso fra due elementi: ognuno ha i suoi due avvisi. Chi arriva sul secondo da solo (una ricerca, un segnalibro) sente subito
/// che cos'è. Vale anche per i pezzi di una nota lunga (`fractionLongNoteSegments`: `<id>#0`, `<id>#1`, …), che si divide dopo il corpo.
public func balancingRevisionNotes(_ segments: [ContentSegment]) -> [ContentSegment] {
    let kinds = Revision.allCases.filter { r in segments.contains { $0.id.contains("#") && $0.text.contains(r.closing) } }
    guard !kinds.isEmpty else { return segments }
    var out = segments
    let notes = [SemanticCategory.NOTE.rawValue, SemanticCategory.NOTE_CONTINUATION.rawValue, SemanticCategory.EDITORIAL_NOTE.rawValue]
    for (_, own) in Dictionary(grouping: out.indices.filter { notes.contains(out[$0].role) && out[$0].id.contains("#") }, by: { i in out[i].id[..<out[i].id.lastIndex(of: "#")!] }) {
        let ids = Set(own.map { out[$0].id })
        for r in kinds { balance(r, &out) { ids.contains($0.id) } }
    }
    return out
}

private func balance(_ r: Revision, _ out: inout [ContentSegment], _ mine: (ContentSegment) -> Bool) {
    var open = false
    for i in out.indices where mine(out[i]) {
        guard open || out[i].text.range(of: r.opening, options: .caseInsensitive) != nil else { continue }
        var text = out[i].text
        if open { text = capitalized(r.opening) + ", " + text }
        let lastOpening = text.range(of: r.opening, options: [.caseInsensitive, .backwards]), lastClosing = text.range(of: r.closing, options: .backwards)
        open = lastOpening.map { a in lastClosing.map { $0.lowerBound < a.lowerBound } ?? true } ?? false
        // Un tratto diviso trova la sua fine prima di un altro inizio. Se no sono parole del libro, e il testo che segue non è un tratto.
        if open, !closesLater(r, out[(i + 1)...].lazy.filter(mine).map(\.text)) { open = false; if text == out[i].text { continue } }
        // Diviso proprio dopo l'avviso: l'avviso va col pezzo dopo, qui resterebbe un tratto vuoto.
        if open, let a = lastOpening, !text[a.upperBound...].contains(where: { $0.isLetter || $0.isNumber }) {
            text = text[..<a.lowerBound].trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
        } else if open { text = withPause(text) + r.closing }
        out[i].text = text
    }
}

private func closesLater(_ r: Revision, _ texts: some Sequence<String>) -> Bool {
    for t in texts {
        let o = t.range(of: r.opening, options: .caseInsensitive), c = t.range(of: r.closing)
        if let c { return o.map { c.lowerBound < $0.lowerBound } ?? true }
        if o != nil { return false }
    }
    return false
}

/// I tratti che sono una frase intera, o un capoverso, in un blocco loro. Un tratto dentro una frase resta dov'è, fra i suoi due avvisi: staccarlo spezzerebbe
/// la frase che vale. Vale per il corpo del testo; titoli e note restano interi.
func separatingRevisions(_ segments: [ContentSegment]) -> [ContentSegment] { Revision.allCases.reduce(segments) { separating($1, $0) } }

private func separating(_ r: Revision, _ segments: [ContentSegment]) -> [ContentSegment] {
    guard segments.contains(where: { $0.role == SemanticCategory.BODY.rawValue && $0.text.contains(r.closing) }) else { return segments }
    var balanced = segments
    balance(r, &balanced) { $0.role == SemanticCategory.BODY.rawValue }
    var out: [ContentSegment] = []
    for s in balanced {
        guard s.role == SemanticCategory.BODY.rawValue, s.text.contains(r.closing) else { out.append(s); continue }
        // Due tratti di seguito, dopo le ricuciture fra pagine, sono uno solo; e l'avviso che apriva la pagina ora sta in mezzo alla frase.
        var text = replacing(s.text, ",?\\s*\(r.closing),?\\s*(?i:\(r.opening)),?\\s*", " ")
        text = replacing(text, "(?<=[\\p{L}\\p{N}]),?\\s+\(capitalized(r.opening))", ", \(r.opening)")
        var parts: [String] = [], prose = ""
        var at = text.startIndex
        for own in ranges(r, text) {
            prose += text[at..<own.lowerBound]
            at = own.upperBound
            let before = prose.trimmingCharacters(in: .whitespacesAndNewlines), after = text[at...].drop(while: { $0.isWhitespace || $0 == "," })
            let content = text[own].dropLast(r.closing.count).trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
            let opens = before.isEmpty || ".;:!?»”)".contains(before.last!)
            let closes = after.isEmpty || (content.last.map { ".;:!?".contains($0) } ?? false) || (after.first!.isUppercase && ".;:!?".contains(content.last ?? " "))
            guard opens && closes else { prose += text[own]; continue }
            // Il numero del comma o la lettera, da soli prima del tratto («2.»), si leggono con lui: soli in un elemento non dicono niente.
            let label = before.range(of: "^\\W*(?:(?:\\d{1,3}(?:\\.\\d{1,3})*(?:[- ]?[a-z]{2,20})?|[a-z]{1,2}(?:-[a-z]{2,20}|\\.\\d{1,2})?)[.)]|[A-Z]\\))$", options: .regularExpression) != nil
            if !before.isEmpty, !label { parts.append(before) }
            prose = ""
            parts.append((label ? before + " " : "") + capitalized(String(text[own])) + ".")
            // Il segno che chiudeva il tratto, e la virgola della pausa, non aprono il blocco dopo.
            at = text[at...].firstIndex { !$0.isWhitespace && !",.;".contains($0) } ?? text.endIndex
        }
        prose += text[at...]
        let last = prose.trimmingCharacters(in: .whitespacesAndNewlines)
        if !last.isEmpty { parts.append(last) }
        for (k, p) in parts.enumerated() {
            var q = s
            q.text = p
            if k > 0 { q = ContentSegment(id: "\(s.id)_\(r.blockMark)\(k)", role: s.role, text: p, lengthCategory: s.lengthCategory, acousticIntro: "", sourcePage: s.sourcePage) }
            out.append(q)
        }
    }
    return out
}
