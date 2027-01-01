//
//  SymbolFontsTests.swift
//  ScaboCoreTests
//
//  I segni dei caratteri di simboli (SymbolFonts.swift, cura 83). Testi inventati.
//

import XCTest

@testable import ScaboCore

final class SymbolFontsTests: XCTestCase {

    func test_theFontIsKnownByItsName_withOrWithoutTheSubsetPrefix() {
        XCTAssertEqual(SymbolFont(baseFont: "Symbol"), .symbol)
        XCTAssertEqual(SymbolFont(baseFont: "ABCDEF+SymbolMT"), .symbol)
        XCTAssertEqual(SymbolFont(baseFont: "ABCDEF+Wingdings-Regular"), .wingdings)
        XCTAssertEqual(SymbolFont(baseFont: "Wingdings2"), .wingdings2)
        for other in ["Wingdings3", "SymbolNeu", "TimesNewRoman", "Webdings", "", "MySymbolFont"] { XCTAssertNil(SymbolFont(baseFont: other), other) }
    }

    func test_signs_areThoseOfThePublicTables() {
        func sign(_ f: SymbolFont, _ c: UInt32) -> Character? { f.sign(c) }
        // Symbol: le lettere nell'ordine della tastiera latina, non di quella greca.
        XCTAssertEqual("abgdezhqiklmnxoprstufcyw".unicodeScalars.map { sign(.symbol, $0.value) }, Array("αβγδεζηθικλμνξοπρστυφχψω"))
        XCTAssertEqual("DSWF".unicodeScalars.map { sign(.symbol, $0.value) }, Array("ΔΣΩΦ"))
        XCTAssertEqual([0xAE, 0xA3, 0xB3, 0xB7, 0xB4, 0xA2, 0x5B, 0x34].map { sign(.symbol, $0) }, Array("→≤≥•×′[4"))
        XCTAssertEqual([0xFC, 0xE0, 0xA2].map { sign(.wingdings, $0) }, Array("✓→○"))
        XCTAssertEqual([0x50, 0x98, 0x9A].map { sign(.wingdings2, $0) }, Array("✓●○"))
        XCTAssertNil(sign(.symbol, 0x24), "in un documento del banco lì c'è un altro disegno")
        XCTAssertNil(sign(.wingdings, 0x41))
    }

    private func line(_ texts: String...) -> PdfTextLine {
        let box = BBox(x: 1, y: 2, width: 3, height: 4)
        return PdfTextLine(spans: texts.map { PdfSpan(text: $0, fontSize: 10, bold: false, italic: false, color: "#000000", bbox: box) }, bbox: box)
    }

    func test_codesBecomeSigns_andNothingElseMoves() {
        let lines = [line("\u{F061}", ") il mulino"), line("vedi \u{F0AE} § 4 \u{F0FC}"), line("la riva")]
        let out = replacingSymbolCodes(lines, fonts: [0xF061: .symbol, 0xF0AE: .symbol, 0xF0FC: .wingdings])
        XCTAssertEqual(out.map { $0.spans.map(\.text) }, [["α", ") il mulino"], ["vedi → § 4 ✓"], ["la riva"]])
        XCTAssertEqual(out.map(\.bbox), lines.map(\.bbox))
        XCTAssertEqual(out.map { $0.spans.map { ($0.text as NSString).length } }, lines.map { $0.spans.map { ($0.text as NSString).length } })
    }

    /// Una lettera greca col suo segno è minuscola come il seguito di una frase: «γ)» è una voce d'elenco, e non si attacca al capoverso di prima.
    func test_aGreekListMark_opensItsOwnItem() {
        for mark in ["a) la riva", "γ) la riva", " ω) la riva", "1) la riva"] { XCTAssertFalse(bodyContinues(mark), mark) }
        for rest in ["γ è la terza lettera", "αβγ) la riva", "la riva"] { XCTAssertTrue(bodyContinues(rest), rest) }
    }

    /// Lo stesso codice è un segno diverso in un altro carattere: se il carattere non è certo, resta il codice.
    func test_aCodeWithoutACertainFont_staysAsItIs() {
        XCTAssertEqual(replacingSymbolCodes("\u{F0A2}", fonts: [0xF0A2: .symbol]), "′")
        XCTAssertEqual(replacingSymbolCodes("\u{F0A2}", fonts: [0xF0A2: .wingdings]), "○")
        XCTAssertEqual(replacingSymbolCodes("\u{F0A2} e \u{F061}", fonts: [0xF061: .symbol]), "\u{F0A2} e α")
        XCTAssertEqual(replacingSymbolCodes("\u{F024}", fonts: [0xF024: .symbol]), "\u{F024}", "fuori dalla tabella")
        XCTAssertEqual(replacingSymbolCodes("\u{F061}", fonts: [:]), "\u{F061}")
    }

    /// «Parola intera» trova ancora ciò che trovava quando la lettera greca era un segno senza nome, nel libro e nella libreria.
    func test_wholeWord_findsAWordNextToAGreekLetter() throws {
        func count(_ query: String, _ text: String) throws -> Int {
            let s = [ContentSegment(id: "n", role: "BODY", text: text, lengthCategory: "", acousticIntro: "")]
            let inBook = BookSearchCorpus(segments: s).search(query, options: BookSearchOptions(wholeWord: true)).totalCount
            let data = LibrarySearchText.encode(segments: s, stamp: .init(size: 1, modifiedNanoseconds: 1))
            let inLibrary = try XCTUnwrap(LibrarySearchText.wholeWordCounts([PreparedBookSearch(query, options: BookSearchOptions(wholeWord: true))], in: data)?.first)
            XCTAssertEqual(inBook, inLibrary, "«\(query)» in «\(text)»")
            return inBook
        }
        for text in ["il \u{F044}AR del mulino", "il ΔAR del mulino", "il ARβ del mulino"] { XCTAssertEqual(try count("AR", text), 1, text) }
        XCTAssertEqual(try count("ΔAR", "il ΔAR del mulino"), 1)
        XCTAssertEqual(try count("AR", "il MAR del mulino"), 0)
        XCTAssertEqual(try count("g", "5 µg di sale"), 0, "il segno micro non divide la parola")
        XCTAssertEqual(try count("µg", "5 µg di sale"), 1)
        XCTAssertEqual(try count("πόλις", "η πόλις και πόλιςα"), 1, "una parola greca resta una parola sola")
    }
}
