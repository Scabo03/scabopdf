//
//  LigatureExpansion.swift
//  ScaboCore
//
//  LE LEGATURE SCRITTE CON LE LORO LETTERE (giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026). CURA SPENTA: decide il maintainer.
//
//  Il lettore di sistema (PDFKit di iOS e macOS 27) scrive «fi» e «fl» con le due lettere, ma lascia «ff», «ffi» e «ffl» come un segno
//  solo, il carattere di legatura (U+FB00, U+FB03, U+FB04): «diﬀerenza», «diﬃcile». Sono parole intere, e la ricerca le trova già (la sua
//  normalizzazione scompone i caratteri di compatibilità, `BookSearch.mapNonASCII`); la pronuncia di VoiceOver su quei segni non è
//  verificata. Misura del giro: nel PDF di appunti esportato da Pages 80 segni in 59 parole; nel banco 5 volumi su 52 li hanno (347 segni,
//  uguali su iOS 26.5 e 27, solo «ff», «ffi», «ffl»): scriverli con le lettere cambierebbe la loro lettura, e le annotazioni ancorate a
//  quelle parole. Per il brief la cura entra spenta (`LIGATURE_EXPANSION_ENABLED = false`) e decide il maintainer; accesa, l'estrattore
//  (`PdfKitExtractor`) la applica alle righe dopo le altre cure, senza toccare riquadri, taglie e colori.
//

import Foundation

/// L'interruttore della cura delle legature: spento (giro «build 7 del Mac e 70 dell'iPad», decide il maintainer).
public let LIGATURE_EXPANSION_ENABLED = false

/// Le lettere di ogni carattere di legatura dell'alfabeto latino (U+FB00-U+FB06, la loro decomposizione di compatibilità).
let LIGATURE_LETTERS: [Unicode.Scalar: String] = [
    "\u{FB00}": "ff", "\u{FB01}": "fi", "\u{FB02}": "fl", "\u{FB03}": "ffi", "\u{FB04}": "ffl", "\u{FB05}": "st", "\u{FB06}": "st",
]

/// Il testo con i caratteri di legatura scritti con le loro lettere; identico se non ne ha.
public func expandingLigatureCharacters(_ text: String) -> String {
    guard text.unicodeScalars.contains(where: { LIGATURE_LETTERS[$0] != nil }) else { return text }
    var out = ""
    out.reserveCapacity(text.utf16.count + 8)
    for s in text.unicodeScalars {
        if let letters = LIGATURE_LETTERS[s] { out += letters } else { out.unicodeScalars.append(s) }
    }
    return out
}

/// Le righe con i caratteri di legatura degli span scritti con le loro lettere (riquadri, taglie, colori e sfondi invariati).
public func expandingLigatureCharacters(_ lines: [PdfTextLine]) -> [PdfTextLine] {
    lines.map { line in
        var l = line
        l.spans = line.spans.map { span in
            var s = span
            s.text = expandingLigatureCharacters(span.text)
            return s
        }
        return l
    }
}
