//
//  StruckText.swift
//  ScaboCore
//
//  IL TESTO BARRATO SI DICE (LAYER2 § 12.16, decisione 57 del maintainer, 27 dicembre 2026; giro 3 del banco di finanza). In un testo di legge con le
//  modifiche in vista le parole tolte sono stampate con una riga sopra: fino alla build 80 si leggevano come le altre, e chi ascoltava sentiva due
//  versioni della stessa norma senza sapere quale vale. Ora ogni tratto barrato è preceduto da «inizio testo barrato» e seguito da «fine testo
//  barrato», su iPhone, iPad e Mac; un tratto che è una frase o un capoverso intero sta in un blocco suo.
//
//  L'estrattore segna gli span barrati (`PdfSpan.struck`, ScaboChain `StruckTextMarks`). Qui il segno viaggia dentro il testo della riga con due
//  caratteri di uso privato, che si uniscono da una riga all'altra e da una pagina all'altra, e diventano le parole solo quando nascono i
//  segmenti: la classificazione vede il testo di sempre, e un tratto lungo dieci righe ha un avviso solo prima e uno solo dopo.
//

import Foundation

/// Le parole della decisione 57.
public let STRUCK_TEXT_OPENING = "inizio testo barrato"
public let STRUCK_TEXT_CLOSING = "fine testo barrato"

private let ON = "\u{E0F1}", OFF = "\u{E0F2}"

/// Il testo di una riga, coi segni attorno ai tratti barrati. Senza span barrati è il testo di sempre.
func lineTextMarkingStruck(_ spans: [PdfSpan]) -> String {
    guard spans.contains(where: { $0.struck == true }) else { return spans.map(\.text).joined() }
    var out = "", open = false
    for s in spans {
        let struck = s.struck == true
        // Uno spazio fra due tratti barrati non li divide, e uno spazio da solo non ne apre uno.
        if struck != open, !s.text.trimmingCharacters(in: .whitespaces).isEmpty { out += struck ? ON : OFF; open = struck }
        out += s.text
    }
    return open ? out + OFF : out
}

extension String {
    /// Il testo fino a `span` compreso, senza il segno di chiusura che `lineTextMarkingStruck` mette in fondo a una riga che finisce barrata.
    func droppingLastMark(_ span: PdfSpan) -> Substring { hasSuffix(span.text) ? self[...] : dropLast() }
}

private func replacing(_ s: String, _ pattern: String, _ with: String) -> String {
    s.replacingOccurrences(of: pattern, with: with, options: .regularExpression)
}

/// Vero se il testo porta i segni o le parole del barrato.
func carriesStruckText(_ text: String) -> Bool { text.contains(ON) || text.contains(OFF) || text.contains(STRUCK_TEXT_CLOSING) }

/// Il testo con le parole al posto dei segni. Due tratti di seguito (la fine di una riga e l'inizio della dopo) sono uno solo, e la parola spezzata in
/// mezzo torna intera; un tratto senza lettere né cifre non si annuncia.
func spokenStruckText(_ text: String) -> String {
    guard text.contains(ON) || text.contains(OFF) else { return text }
    var t = replacing(text, "(?<=\\p{L})[-\u{2010}]\(OFF)\\s*\(ON)\\s*(?=\\p{Ll})", "")
    t = replacing(t, "\(OFF)(\\s*)\(ON)", " ")
    var out = "", rest = Substring(t)
    while let start = rest.firstIndex(of: Character(ON)) {
        out += rest[..<start]
        rest = rest[rest.index(after: start)...]
        let end = rest.firstIndex(of: Character(OFF)) ?? rest.endIndex
        let struck = rest[..<end].trimmingCharacters(in: .whitespacesAndNewlines).replacingOccurrences(of: ON, with: "")
        rest = end < rest.endIndex ? rest[rest.index(after: end)...] : rest[rest.endIndex...]
        guard struck.contains(where: { $0.isLetter || $0.isNumber }) else { out += struck; continue }
        out = withPause(out)
        out += (out.isEmpty ? capitalized(STRUCK_TEXT_OPENING) : STRUCK_TEXT_OPENING) + ", " + withPause(struck).trimmingCharacters(in: .whitespaces) + " " + STRUCK_TEXT_CLOSING
        // Dopo: la punteggiatura che segue resta attaccata; una parola vuole la sua pausa.
        let after = rest.drop(while: \.isWhitespace)
        if let next = after.first { out += ",;:.!?)]»”".contains(next) ? "" : ", "; rest = after }
    }
    return replacing((out + rest).replacingOccurrences(of: OFF, with: ""), " {2,}", " ").trimmingCharacters(in: .whitespaces)
}

/// Il testo con una virgola in fondo, se non finisce già con un segno, e uno spazio: è la pausa prima dell'avviso.
private func withPause(_ s: String) -> String {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let last = t.last else { return "" }
    return t + (",;:.!?(«“[".contains(last) ? " " : ", ")
}

private func capitalized(_ s: String) -> String { s.prefix(1).uppercased() + s.dropFirst() }

/// Il documento con le parole al posto dei segni, in ogni suo testo.
public func speakingStruckText(_ document: ScabopdfDocument) -> ScabopdfDocument {
    guard document.structure.contains(where: { $0.text.map(carriesStruckText) ?? false }) else { return document }
    var out = document
    for i in out.structure.indices { out.structure[i].text = out.structure[i].text.map(spokenStruckText) }
    return out
}

/// Dove stanno gli avvisi in un testo già a parole.
func struckNoticeRanges(_ text: String) -> [Range<String.Index>] {
    guard text.range(of: "testo barrato", options: .caseInsensitive) != nil else { return [] }
    var out: [Range<String.Index>] = []
    for notice in [STRUCK_TEXT_OPENING, STRUCK_TEXT_CLOSING] {
        var from = text.startIndex
        while let r = text.range(of: notice, options: .caseInsensitive, range: from..<text.endIndex) { out.append(r); from = r.upperBound }
    }
    return out
}

func withoutStruckNotices(_ text: String) -> String {
    var out = text
    for r in struckNoticeRanges(text).sorted(by: { $0.lowerBound > $1.lowerBound }) { out.removeSubrange(r) }
    return out
}

// MARK: - I blocchi

/// I tratti barrati dentro un testo già a parole: gli intervalli da «inizio» a «fine» compresi.
private func struckRanges(_ text: String) -> [Range<String.Index>] {
    var out: [Range<String.Index>] = []
    var from = text.startIndex
    while let a = text.range(of: STRUCK_TEXT_OPENING, options: .caseInsensitive, range: from..<text.endIndex),
          let b = text.range(of: STRUCK_TEXT_CLOSING, range: a.upperBound..<text.endIndex) {
        out.append(a.lowerBound..<b.upperBound)
        from = b.upperBound
    }
    return out
}

/// Un tratto barrato lungo può finire diviso fra due elementi: ognuno ha i suoi due avvisi. Chi arriva sul secondo da solo (una ricerca, un segnalibro)
/// sente subito che è barrato.
private func balancingStruckText(_ segments: [ContentSegment]) -> [ContentSegment] {
    var out = segments
    balance(&out) { $0.role == SemanticCategory.BODY.rawValue }
    return out
}

/// Lo stesso per i pezzi di una nota lunga (`fractionLongNoteSegments`: `<id>#0`, `<id>#1`, …), che si divide dopo il corpo.
public func balancingStruckNotes(_ segments: [ContentSegment]) -> [ContentSegment] {
    guard segments.contains(where: { $0.id.contains("#") && $0.text.contains(STRUCK_TEXT_CLOSING) }) else { return segments }
    var out = segments
    let notes = [SemanticCategory.NOTE.rawValue, SemanticCategory.NOTE_CONTINUATION.rawValue, SemanticCategory.EDITORIAL_NOTE.rawValue]
    for (_, own) in Dictionary(grouping: out.indices.filter { notes.contains(out[$0].role) && out[$0].id.contains("#") }, by: { i in out[i].id[..<out[i].id.lastIndex(of: "#")!] }) {
        let ids = Set(own.map { out[$0].id })
        balance(&out) { ids.contains($0.id) }
    }
    return out
}

private func balance(_ out: inout [ContentSegment], _ mine: (ContentSegment) -> Bool) {
    var open = false
    for i in out.indices where mine(out[i]) {
        guard open || out[i].text.range(of: STRUCK_TEXT_OPENING, options: .caseInsensitive) != nil else { continue }
        var text = out[i].text
        if open { text = capitalized(STRUCK_TEXT_OPENING) + ", " + text }
        let lastOpening = text.range(of: STRUCK_TEXT_OPENING, options: [.caseInsensitive, .backwards]), lastClosing = text.range(of: STRUCK_TEXT_CLOSING, options: .backwards)
        open = lastOpening.map { a in lastClosing.map { $0.lowerBound < a.lowerBound } ?? true } ?? false
        // Un tratto diviso trova la sua fine prima di un altro inizio. Se no sono parole del libro, e il testo che segue non è barrato.
        if open, !closesLater(out[(i + 1)...].lazy.filter(mine).map(\.text)) { open = false; if text == out[i].text { continue } }
        // Diviso proprio dopo l'avviso: l'avviso va col pezzo dopo, qui resterebbe un tratto vuoto.
        if open, let a = lastOpening, !text[a.upperBound...].contains(where: { $0.isLetter || $0.isNumber }) {
            text = text[..<a.lowerBound].trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
        } else if open { text = withPause(text) + STRUCK_TEXT_CLOSING }
        out[i].text = text
    }
}

private func closesLater(_ texts: some Sequence<String>) -> Bool {
    for t in texts {
        let o = t.range(of: STRUCK_TEXT_OPENING, options: .caseInsensitive), c = t.range(of: STRUCK_TEXT_CLOSING)
        if let c { return o.map { c.lowerBound < $0.lowerBound } ?? true }
        if o != nil { return false }
    }
    return false
}

/// I tratti barrati che sono una frase intera, o un capoverso, in un blocco loro. Un tratto dentro una frase resta dov'è, fra i suoi due avvisi: staccarlo
/// spezzerebbe la frase che vale. Vale per il corpo del testo; titoli e note restano interi.
func separatingStruckText(_ segments: [ContentSegment]) -> [ContentSegment] {
    guard segments.contains(where: { $0.role == SemanticCategory.BODY.rawValue && $0.text.contains(STRUCK_TEXT_CLOSING) }) else { return segments }
    var out: [ContentSegment] = []
    for s in balancingStruckText(segments) {
        guard s.role == SemanticCategory.BODY.rawValue, s.text.contains(STRUCK_TEXT_CLOSING) else { out.append(s); continue }
        // Due tratti di seguito, dopo le ricuciture fra pagine, sono uno solo; e l'avviso che apriva la pagina ora sta in mezzo alla frase.
        var text = replacing(s.text, ",?\\s*\(STRUCK_TEXT_CLOSING),?\\s*(?i:\(STRUCK_TEXT_OPENING)),?\\s*", " ")
        text = replacing(text, "(?<=[\\p{L}\\p{N}]),?\\s+\(capitalized(STRUCK_TEXT_OPENING))", ", \(STRUCK_TEXT_OPENING)")
        var parts: [String] = [], prose = ""
        var at = text.startIndex
        for r in struckRanges(text) {
            prose += text[at..<r.lowerBound]
            at = r.upperBound
            let before = prose.trimmingCharacters(in: .whitespacesAndNewlines), after = text[at...].drop(while: { $0.isWhitespace || $0 == "," })
            let content = text[r].dropLast(STRUCK_TEXT_CLOSING.count).trimmingCharacters(in: CharacterSet(charactersIn: " ,"))
            let opens = before.isEmpty || ".;:!?»”)".contains(before.last!)
            let closes = after.isEmpty || (content.last.map { ".;:!?".contains($0) } ?? false) || (after.first!.isUppercase && ".;:!?".contains(content.last ?? " "))
            guard opens && closes else { prose += text[r]; continue }
            // Il numero del comma o la lettera, da soli prima del tratto («2.»), si leggono con lui: soli in un elemento non dicono niente.
            let label = before.range(of: "^\\W*(?:(?:\\d{1,3}(?:\\.\\d{1,3})*(?:[- ]?[a-z]{2,20})?|[a-z]{1,2}(?:-[a-z]{2,20}|\\.\\d{1,2})?)[.)]|[A-Z]\\))$", options: .regularExpression) != nil
            if !before.isEmpty, !label { parts.append(before) }
            prose = ""
            parts.append((label ? before + " " : "") + capitalized(String(text[r])) + ".")
            // Il segno che chiudeva il tratto, e la virgola della pausa, non aprono il blocco dopo.
            at = text[at...].firstIndex { !$0.isWhitespace && !",.;".contains($0) } ?? text.endIndex
        }
        prose += text[at...]
        let last = prose.trimmingCharacters(in: .whitespacesAndNewlines)
        if !last.isEmpty { parts.append(last) }
        for (k, p) in parts.enumerated() {
            var q = s
            q.text = p
            if k > 0 { q = ContentSegment(id: "\(s.id)_s\(k)", role: s.role, text: p, lengthCategory: s.lengthCategory, acousticIntro: "", sourcePage: s.sourcePage) }
            out.append(q)
        }
    }
    return out
}
