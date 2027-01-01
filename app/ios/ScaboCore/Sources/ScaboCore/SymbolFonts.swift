//
//  SymbolFonts.swift
//  ScaboCore
//
//  I SEGNI DEI CARATTERI DI SIMBOLI (giro «la voce nei documenti inglesi e le note personali», 1 gennaio 2027; cura 83). In un PDF fatto con Word una «α»,
//  una freccia o un segno di spunta spesso vengono da Symbol o da Wingdings, e il file non dice quale lettera sono: dà solo il numero del disegno nel suo
//  carattere. PDFKit lo consegna come carattere di uso privato (U+F061), che nessuna voce sa dire, che non si cerca e che a schermo è un quadratino. Ma quei
//  caratteri hanno una tabella pubblica: il disegno 61 di Symbol è sempre una alfa.
//
//  Il segno si corregge solo se è certo: sulla pagina quel codice dev'essere stampato con UN solo carattere tipografico, che dev'essere uno di questi (lo dice il
//  flusso di contenuto, ScaboChain `PdfContentGlyphRuns`), e il codice dev'essere nella tabella. Altrimenti resta com'è. Un segno al posto di un segno: nessun
//  carattere si aggiunge né si toglie, e i riquadri non cambiano.
//

import Foundation

/// I caratteri tipografici di simboli di cui si conosce la tabella.
public enum SymbolFont: String, Sendable {
    case symbol, wingdings, wingdings2

    /// Dal nome nel PDF («ABCDEF+SymbolMT», «Wingdings-Regular», «Wingdings2»); `nil` per ogni altro carattere.
    public init?(baseFont: String) {
        var name = Substring(baseFont)
        if let plus = name.firstIndex(of: "+"), name.distance(from: name.startIndex, to: plus) == 6 { name = name[name.index(after: plus)...] }
        let plain = name.lowercased().filter { $0.isLetter || $0.isNumber }
        switch plain {
        case "symbol", "symbolmt", "symbolbold", "symbolitalic", "symbolbolditalic", "symbolmtbold", "symbolmtitalic": self = .symbol
        case "wingdings", "wingdingsregular", "wingdingsbold": self = .wingdings
        case "wingdings2", "wingdings2regular": self = .wingdings2
        default: return nil
        }
    }

    /// Il segno disegnato al codice dato (0x20…0xFF), se è nella tabella.
    func sign(_ code: UInt32) -> Character? {
        switch self {
        case .symbol: return Self.symbolTable[code]
        case .wingdings: return Self.wingdingsTable[code]
        case .wingdings2: return Self.wingdings2Table[code]
        }
    }

    /// La codifica pubblica di Symbol (Adobe), meno i pezzi di parentesi e i segni di composizione. Il codice 24 resta fuori: in un documento del banco quel posto
    /// è occupato da un altro disegno.
    private static let symbolTable: [UInt32: Character] = {
        var t: [UInt32: Character] = [
            0x20: " ", 0x21: "!", 0x22: "∀", 0x23: "#", 0x25: "%", 0x26: "&", 0x28: "(", 0x29: ")", 0x2A: "∗", 0x2B: "+", 0x2C: ",", 0x2D: "−", 0x2E: ".", 0x2F: "/",
            0x3A: ":", 0x3B: ";", 0x3C: "<", 0x3D: "=", 0x3E: ">", 0x3F: "?", 0x5B: "[", 0x5D: "]", 0x5F: "_", 0x7B: "{", 0x7C: "|", 0x7D: "}", 0x7E: "∼",
            0xA2: "′", 0xA3: "≤", 0xA4: "⁄", 0xA5: "∞", 0xAB: "↔", 0xAC: "←", 0xAD: "↑", 0xAE: "→", 0xAF: "↓", 0xB0: "°", 0xB1: "±", 0xB2: "″", 0xB3: "≥", 0xB4: "×",
            0xB5: "∝", 0xB6: "∂", 0xB7: "•", 0xB8: "÷", 0xB9: "≠", 0xBA: "≡", 0xBB: "≈", 0xBC: "…", 0xC7: "∩", 0xC8: "∪", 0xCC: "⊂", 0xCD: "⊆", 0xCE: "∈", 0xCF: "∉",
            0xD1: "∇", 0xD5: "∏", 0xD6: "√", 0xD7: "⋅", 0xD8: "¬", 0xD9: "∧", 0xDA: "∨", 0xDB: "⇔", 0xDC: "⇐", 0xDD: "⇑", 0xDE: "⇒", 0xDF: "⇓", 0xE5: "∑", 0xF2: "∫",
        ]
        for d in 0...9 { t[0x30 + UInt32(d)] = Character(String(d)) }
        for (from, letters) in [(UInt32(0x41), "ΑΒΧΔΕΦΓΗΙϑΚΛΜΝΟΠΘΡΣΤΥςΩΞΨΖ"), (UInt32(0x61), "αβχδεφγηιϕκλμνοπθρστυϖωξψζ")] {
            for (k, c) in letters.enumerated() { t[from + UInt32(k)] = c }
        }
        return t
    }()

    /// Il segno di un codice di uso privato, se con Symbol è una lettera o una cifra: entra nell'impronta di un elemento (`ContentAnchor`), e prima della cura 83
    /// non c'era. Gli altri due caratteri non hanno lettere: con `sparingWingdings` un codice che è anche loro resta com'è.
    fileprivate static func hiddenLetter(_ u: Unicode.Scalar, sparingWingdings: Bool = false) -> Unicode.Scalar? {
        guard (0xF030...0xF07A).contains(u.value), case let code = u.value - 0xF000, let c = symbolTable[code], c.isLetter || c.isNumber,
              !sparingWingdings || (wingdingsTable[code] == nil && wingdings2Table[code] == nil) else { return nil }
        return c.unicodeScalars.first
    }

    private static let wingdingsTable: [UInt32: Character] = [
        0x20: " ", 0x6C: "●", 0x6E: "■", 0x6F: "□", 0x71: "❑", 0x75: "◆", 0x76: "❖", 0x9F: "•", 0xA0: "▪", 0xA1: "○", 0xA2: "○", 0xA7: "▪", 0xA8: "◻",
        0xD8: "➢", 0xDF: "←", 0xE0: "→", 0xE1: "↑", 0xE2: "↓", 0xE8: "➔", 0xFB: "✗", 0xFC: "✓", 0xFD: "☒", 0xFE: "☑",
    ]

    private static let wingdings2Table: [UInt32: Character] = [0x20: " ", 0x4F: "✗", 0x50: "✓", 0x51: "☒", 0x52: "☑", 0x98: "●", 0x9A: "○", 0xBB: "◗"]
}

/// Le righe coi segni veri al posto dei codici di uso privato. `fonts`: per ogni codice stampato sulla pagina, l'unico carattere tipografico che lo stampa.
public func replacingSymbolCodes(_ lines: [PdfTextLine], fonts: [UInt32: SymbolFont]) -> [PdfTextLine] {
    guard !fonts.isEmpty else { return lines }
    var out = lines
    for l in out.indices { for s in out[l].spans.indices { out[l].spans[s].text = replacingSymbolCodes(out[l].spans[s].text, fonts: fonts) } }
    return out
}

/// Lo stesso per un testo. Un'unità UTF-16 al posto di un'altra: i posti nel testo restano quelli.
public func replacingSymbolCodes(_ text: String, fonts: [UInt32: SymbolFont]) -> String {
    guard text.unicodeScalars.contains(where: { fonts[$0.value] != nil }) else { return text }
    var out = String.UnicodeScalarView()
    for u in text.unicodeScalars { out.append(fonts[u.value]?.sign(u.value &- 0xF000)?.unicodeScalars.first ?? u) }
    return String(out)
}

/// Vero se nel testo c'è un codice di uso privato che con Symbol sarebbe una lettera o una cifra.
func hidesLetters(_ text: String) -> Bool { text.unicodeScalars.contains { SymbolFont.hiddenLetter($0) != nil } }

/// Il testo con quelle lettere e quelle cifre al loro posto. Gli altri codici restano, e le parole stanno agli stessi posti.
func readingSymbolCodes(_ text: String, sparingWingdings: Bool) -> String {
    guard hidesLetters(text) else { return text }
    return String(String.UnicodeScalarView(text.unicodeScalars.map { SymbolFont.hiddenLetter($0, sparingWingdings: sparingWingdings) ?? $0 }))
}
