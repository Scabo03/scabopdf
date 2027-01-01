//
//  SymbolFontsExtractionTests.swift
//  ScaboChainTests
//
//  I segni dei caratteri di simboli, dal PDF alla lettura (cura 83): un PDF scritto qui a mano, com'è quello che fa Word, dove «α» è il disegno 61 di Symbol e il
//  file dice solo «U+F061». Testo inventato.
//

import PDFKit
import XCTest

@testable import ScaboChain
import ScaboCore

final class SymbolFontsExtractionTests: XCTestCase {

    /// Una pagina con le righe date: ogni pezzo ha il suo carattere (T testo, S Symbol, W Wingdings, X uno sconosciuto) e i suoi codici.
    private func pdf(_ lines: [[(font: String, codes: [UInt8])]]) throws -> URL {
        func cmap(_ codes: Set<UInt8>) -> String {
            "/CIDInit /ProcSet findresource begin 12 dict begin begincmap /CMapName /A def 1 begincodespacerange <00> <FF> endcodespacerange\n\(codes.count) beginbfchar\n"
                + codes.sorted().map { String(format: "<%02X> <F0%02X>", $0, $0) }.joined(separator: "\n") + "\nendbfchar endcmap end end"
        }
        var used: [String: Set<UInt8>] = ["S": [0x20], "W": [0x20], "X": [0x20]]
        var content = "BT\n"
        for (k, line) in lines.enumerated() {
            content += "1 0 0 1 72 \(700 - 30 * k) Tm\n"
            for (font, codes) in line {
                used[font]?.formUnion(codes)
                content += "/\(font) 12 Tf <\(codes.map { String(format: "%02X", $0) }.joined())> Tj\n"
            }
        }
        content += "ET"
        func stream(_ s: String) -> String { "<< /Length \(s.utf8.count) >>\nstream\n\(s)\nendstream" }
        var objects = [
            "<< /Type /Catalog /Pages 2 0 R >>", "<< /Type /Pages /Kids [3 0 R] /Count 1 >>",
            "<< /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 4 0 R /Resources << /Font << /T 5 0 R /S 6 0 R /W 7 0 R /X 8 0 R >> >> >>",
            stream(content), "<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >>",
        ]
        for (k, name) in ["ABCDEF+SymbolMT", "Wingdings-Regular", "Insegne"].enumerated() {
            objects.append("<< /Type /Font /Subtype /TrueType /BaseFont /\(name) /FirstChar 0 /LastChar 255 /Widths [\(Array(repeating: "600", count: 256).joined(separator: " "))] "
                + "/ToUnicode \(9 + k) 0 R /FontDescriptor \(12 + k) 0 R >>")
        }
        for f in ["S", "W", "X"] { objects.append(stream(cmap(used[f]!))) }
        // Come nei PDF veri: il carattere si dichiara «simbolico», coi codici suoi.
        for name in ["ABCDEF+SymbolMT", "Wingdings-Regular", "Insegne"] {
            objects.append("<< /Type /FontDescriptor /FontName /\(name) /Flags 4 /FontBBox [0 -220 1000 1000] /ItalicAngle 0 /Ascent 1000 /Descent -220 /CapHeight 700 /StemV 80 "
                + "/MissingWidth 600 >>")
        }
        var out = "%PDF-1.4\n", offsets: [Int] = []
        for (k, o) in objects.enumerated() { offsets.append(out.utf8.count); out += "\(k + 1) 0 obj\n\(o)\nendobj\n" }
        let start = out.utf8.count
        out += "xref\n0 \(objects.count + 1)\n0000000000 65535 f \n" + offsets.map { String(format: "%010d 00000 n \n", $0) }.joined()
        out += "trailer\n<< /Size \(objects.count + 1) /Root 1 0 R >>\nstartxref\n\(start)\n%%EOF\n"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("simboli-\(UUID().uuidString).pdf")
        try Data(out.utf8).write(to: url)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private func t(_ s: String) -> (font: String, codes: [UInt8]) { ("T", Array(s.utf8)) }

    private func lines(_ url: URL) throws -> [String] {
        try XCTUnwrap(PdfKitExtractor().extract(fromUri: url.absoluteString, onPageExtracted: { _, _ in }, isCancelled: { false })).pages[0].lines.map { $0.spans.map(\.text).joined() }
    }

    func test_symbolsBecomeTheirSigns() throws {
        let url = try pdf([[("S", [0x61]), t(") the old mill by the river")], [t("see "), ("S", [0xAE]), t(" the second chapter")], [("W", [0xFC]), t(" the wheel turns")]])
        let raw = try XCTUnwrap(PDFDocument(url: url)?.page(at: 0)?.string)
        XCTAssertTrue(raw.unicodeScalars.contains { $0.value == 0xF061 }, "PDFKit dà il codice: \(raw.unicodeScalars.map { String($0.value, radix: 16) })")
        let text = try lines(url).joined(separator: "\n")
        XCTAssertTrue(text.contains("α"), text)
        XCTAssertTrue(text.contains("→"), text)
        XCTAssertTrue(text.contains("✓"), text)
        XCTAssertFalse(text.unicodeScalars.contains { (0xF000...0xF0FF).contains($0.value) }, text)
        // Le parole di una tabella sono le stesse della lettura.
        let words = TableGridReader.printedWords(try XCTUnwrap(PDFDocument(url: url)?.page(at: 0))).map(\.text)
        XCTAssertTrue(words.contains { $0.contains("α") }, "\(words)")
        XCTAssertFalse(words.joined().unicodeScalars.contains { (0xF000...0xF0FF).contains($0.value) })
    }

    /// Lo stesso codice stampato con due caratteri, o con uno sconosciuto: il segno non è certo, e il codice resta.
    func test_anUncertainFont_leavesTheCode() throws {
        for other in ["W", "X"] {
            let text = try lines(pdf([[("S", [0xA2]), t(" the old mill by the river")], [(other, [0xA2]), t(" the wheel turns")], [("S", [0x62]), t(" the miller")]])).joined(separator: "\n")
            XCTAssertEqual(text.unicodeScalars.filter { $0.value == 0xF0A2 }.count, 2, text)
            XCTAssertTrue(text.contains("β"), "gli altri codici della pagina restano certi: \(text)")
        }
        let unknown = try lines(pdf([[("X", [0x61]), t(" the old mill by the river")]])).joined()
        XCTAssertTrue(unknown.unicodeScalars.contains { $0.value == 0xF061 }, unknown)
    }

    /// Un carattere di cui non si legge la codifica, sulla stessa pagina, toglie la certezza (revisione della parte 2): una CMap sua, i nomi «uniF061», o un pezzo di testo che
    /// si ferma a metà prima del codice.
    func test_aFontWhoseEncodingIsNotRead_takesTheCertaintyAway() throws {
        let old = "/Type /Font /Subtype /TrueType /BaseFont /Insegne /FirstChar 0 /LastChar 255"
        func text(_ change: (String) -> String) throws -> String {
            let url = try pdf([[("S", [0x61]), t(" the old mill by the river")], [("X", [0x62]), t(" the wheel turns")]])
            let changed = change(String(decoding: try Data(contentsOf: url), as: UTF8.self))
            try Data(changed.utf8).write(to: url)
            return try lines(url).joined(separator: "\n")
        }
        XCTAssertTrue(try text { $0 }.contains("α"), "senza conflitti il segno è certo")
        // I posti degli oggetti si spostano: PDFKit ricostruisce la tabella da sé.
        let named = try text { s in
            s.replacingOccurrences(of: old, with: old + " /Encoding << /Type /Encoding /Differences [98 /uniF061] >>").replacingOccurrences(of: "/ToUnicode 11 0 R", with: "")
        }
        XCTAssertFalse(named.contains("α"), named)
        XCTAssertTrue(named.contains("mill"), "il testo c'è: \(named)")
    }
}
