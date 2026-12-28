//
//  PageDrawingTests.swift
//  ScaboChainTests
//
//  Quello che dice il disegno della pagina (`PageDrawing.swift`, giro 3 del banco di finanza, decisioni 44 e 57): il testo barrato e il testo chiaro che si
//  vede, dall'estrattore vero su PDF sintetici.
//

import CoreGraphics
import CoreText
import Foundation
import PDFKit
import ScaboCore
import XCTest
@testable import ScaboChain

final class PageDrawingTests: XCTestCase {

    private func extract(pages: Int = 1, _ draw: (CGContext, Int) -> Void) throws -> PdfExtraction {
        let url = SyntheticPDF.make(pages: pages, draw)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return try PdfKitExtractor().extract(fromUri: url.absoluteString)
    }
    private func width(_ s: String, _ size: CGFloat = 11) -> CGFloat {
        let font = CTFontCreateWithName("Helvetica" as CFString, size, nil)
        return CTLineGetTypographicBounds(CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font])), nil, nil, nil)
    }
    /// Una riga con la parte in mezzo barrata: il filetto va da dove comincia a dove finisce.
    private func struckLine(_ ctx: CGContext, _ before: String, _ struck: String, _ after: String, y: CGFloat, rise: CGFloat = 3.5) {
        SyntheticPDF.text(ctx, before + struck + after, x: 72, y: y)
        let x0 = 72 + width(before)
        ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
        ctx.fill(CGRect(x: x0, y: y + rise, width: width(struck), height: 0.6))
    }
    private func struckTexts(_ ex: PdfExtraction) -> [String] {
        ex.pages.flatMap(\.lines).map { $0.spans.filter { $0.struck == true }.map(\.text).joined().trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
    }
    private let parts = ["la ruota vecchia del mulino", "le reti stese sul molo", "il lume della torre alta", "la farina scesa al forno", "i ragazzi della scuola grande", "la barca legata al palo"]

    func test_ilBarrato_siSegnaParolaPerParola() throws {
        let ex = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() { self.struckLine(ctx, "Il mugnaio ripara ", p, " prima dell'alba.", y: 700 - CGFloat(k) * 20) }
            // Dove il barrato c'è davvero vale anche una parola sola.
            self.struckLine(ctx, "Il pastore ", "chiama", " i ragazzi.", y: 500)
            SyntheticPDF.text(ctx, "La maestra apre la chiusa del canale.", x: 72, y: 480)
        }
        XCTAssertEqual(struckTexts(ex), parts + ["chiama"])
        // Le lettere sono quelle di prima, e la riga non barrata resta com'era.
        XCTAssertTrue(ex.pages[0].lines[0].spans.map(\.text).joined().hasPrefix("Il mugnaio ripara la ruota vecchia del mulino prima dell'alba."))
        XCTAssertTrue(ex.pages[0].lines.last!.spans.allSatisfy { $0.struck == nil })
    }

    /// Una sottolineatura, il bordo di una tabella e pochi filetti che attraversano una parola per caso non sono barrato, e la pagina resta identica.
    func test_iFilettiCheNonBarrano() throws {
        func page(_ marks: Bool) throws -> PdfExtraction {
            try extract { ctx, _ in
                for (k, p) in self.parts.enumerated() {
                    SyntheticPDF.text(ctx, "Il mugnaio ripara \(p) prima dell'alba.", x: 72, y: 700 - CGFloat(k) * 20)
                    guard marks else { continue }
                    ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
                    ctx.fill(CGRect(x: 72 + self.width("Il mugnaio ripara "), y: 698 - CGFloat(k) * 20, width: self.width(p), height: 0.6))   // sottolineato
                    ctx.fill(CGRect(x: 20, y: 703.5 - CGFloat(k) * 20, width: 540, height: 0.6))                                           // attraversa tutta la pagina
                    ctx.fill(CGRect(x: 90, y: 703.5 - CGFloat(k) * 20, width: 14, height: 0.6))                                            // un segno di servizio
                }
            }
        }
        let marked = try page(true), plain = try page(false)
        XCTAssertEqual(struckTexts(marked), [])
        XCTAssertEqual(marked.pages[0].lines, plain.pages[0].lines)
    }

    // ── Dalla revisione del 28 dicembre 2026 ──

    /// Pochi tratti, o di una parola sola: il barrato c'è lo stesso, e chi ascolta deve sentirlo.
    func test_pochiTratti_oUnaParolaSola() throws {
        let few = try extract(pages: 2) { ctx, p in
            for k in 0..<2 { self.struckLine(ctx, "Il mugnaio ripara ", self.parts[p * 2 + k], " prima dell'alba.", y: 700 - CGFloat(k) * 20) }
            SyntheticPDF.text(ctx, "La maestra apre la chiusa \(p).", x: 72, y: 600)
        }
        XCTAssertEqual(struckTexts(few), Array(parts.prefix(4)))
        let single = try extract { ctx, _ in
            for k in 0..<6 { self.struckLine(ctx, "Il pastore \(k) ", ["chiama", "saluta", "aspetta"][k % 3], " i ragazzi.", y: 700 - CGFloat(k) * 20) }
        }
        XCTAssertEqual(struckTexts(single), ["chiama", "saluta", "aspetta", "chiama", "saluta", "aspetta"])
    }

    /// La riga sotto un collegamento, che passa bassa fra le lettere, e la linea di una frazione non sono barrato.
    func test_ilCollegamentoELaFrazione() throws {
        let links = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() { self.struckLine(ctx, "Il mugnaio ripara ", p, " prima dell'alba.", y: 700 - CGFloat(k) * 20, rise: 1.2) }
        }
        XCTAssertEqual(struckTexts(links), [])
        let fractions = try extract { ctx, _ in
            for k in 0..<8 {
                let y = 700 - CGFloat(k) * 60
                SyntheticPDF.text(ctx, "raccolto grano", x: 200, y: y + 4)
                SyntheticPDF.text(ctx, "raccolto orzo", x: 202, y: y - 6)
                ctx.setFillColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1))
                ctx.fill(CGRect(x: 200, y: y + 1.5, width: self.width("raccolto grano"), height: 0.6))
            }
        }
        XCTAssertEqual(struckTexts(fractions), [])
    }

    /// Un filetto bianco sopra le lettere non si vede: non barra niente.
    func test_ilFilettoBianco() throws {
        let ex = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() {
                let y = 700 - CGFloat(k) * 20
                SyntheticPDF.text(ctx, "Il mugnaio ripara \(p) prima dell'alba.", x: 72, y: y)
                ctx.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
                ctx.fill(CGRect(x: 72 + self.width("Il mugnaio ripara "), y: y + 3.5, width: self.width(p), height: 0.6))
            }
        }
        XCTAssertEqual(struckTexts(ex), [])
        // Su una fascia scura il titolo è bianco, il suo filetto anche, e il barrato si vede.
        let bands = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() {
                let y = 700 - CGFloat(k) * 40
                ctx.setFillColor(CGColor(red: 0.1, green: 0.2, blue: 0.4, alpha: 1)); ctx.fill(CGRect(x: 40, y: y - 8, width: 500, height: 28))
                SyntheticPDF.text(ctx, p, x: 72, y: y, color: self.white)
                ctx.setFillColor(self.white); ctx.fill(CGRect(x: 72, y: y + 3.5, width: self.width(p), height: 0.6))
            }
            for k in 0..<30 { SyntheticPDF.text(ctx, "La riga \(k) racconta del mulino, delle reti e della barca legata al molo.", x: 72, y: 440 - CGFloat(k) * 13) }
        }
        XCTAssertNil(bands.lightTextOnDarkDocument)
        XCTAssertEqual(struckTexts(bands), parts)
    }

    /// Parola vecchia e nuova stampate attaccate: si barra solo il vecchio. Una virgola in fondo che il filetto non copre resta col suo tratto.
    func test_ilVecchioEIlNuovoAttaccati() throws {
        let ex = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() { self.struckLine(ctx, "Il mugnaio ripara ", p, " prima dell'alba.", y: 700 - CGFloat(k) * 20) }
            self.struckLine(ctx, "Il pastore va al ", "MULINO", "Mulino della valle.", y: 500)
        }
        XCTAssertEqual(struckTexts(ex), parts + ["MULINO"])
        XCTAssertTrue(ex.pages[0].lines.contains { $0.spans.map(\.text).joined().contains("MULINOMulino della valle.") })
    }

    /// Un tratto chiuso, disegnato in andata e ritorno, copre una volta sola; e il richiamo di nota attaccato alla parola barrata non fa dubitare del tratto.
    func test_ilTrattoChiuso_eIlRichiamoAttaccato() throws {
        let closed = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() { self.struckLine(ctx, "Il mugnaio ripara ", p, " prima dell'alba.", y: 700 - CGFloat(k) * 20) }
            SyntheticPDF.text(ctx, "Il pastore va al MULINOMulino della valle.", x: 72, y: 500)
            let x0 = 72 + self.width("Il pastore va al "), x1 = x0 + self.width("MULINO")
            ctx.setStrokeColor(CGColor(red: 0, green: 0, blue: 0, alpha: 1)); ctx.setLineWidth(0.6)
            ctx.move(to: CGPoint(x: x0, y: 503.5)); ctx.addLine(to: CGPoint(x: x1, y: 503.5)); ctx.closePath(); ctx.strokePath()
        }
        XCTAssertEqual(struckTexts(closed), parts + ["MULINO"])
        let calls = try extract { ctx, _ in
            for (k, p) in self.parts.enumerated() { self.struckLine(ctx, "Il mugnaio ripara ", p, "(\(k + 1)) prima dell'alba.", y: 700 - CGFloat(k) * 20) }
        }
        XCTAssertEqual(struckTexts(calls), parts)
    }

    /// Il barrato messo come annotazione del PDF vale sempre, anche uno solo.
    func test_lAnnotazioneBarrata() throws {
        let url = SyntheticPDF.make { ctx, _ in
            for k in 0..<4 { SyntheticPDF.text(ctx, "Il mugnaio \(k) ripara la ruota vecchia prima dell'alba.", x: 72, y: 700 - CGFloat(k) * 20) }
        }
        let marked = url.deletingLastPathComponent().appendingPathComponent("annotato-\(UUID().uuidString).pdf")
        addTeardownBlock { for u in [url, marked] { try? FileManager.default.removeItem(at: u) } }
        let doc = try XCTUnwrap(PDFDocument(url: url)), page = try XCTUnwrap(doc.page(at: 0))
        let x = 72 + width("Il mugnaio 1 ripara "), w = width("la ruota vecchia")
        page.addAnnotation(PDFAnnotation(bounds: CGRect(x: x, y: 678, width: w, height: 11), forType: .strikeOut, withProperties: nil))
        // Un riquadro che sporge oltre la riga: decide la parola.
        page.addAnnotation(PDFAnnotation(bounds: CGRect(x: 40, y: 638, width: 480, height: 11), forType: .strikeOut, withProperties: nil))
        XCTAssertTrue(doc.write(to: marked))
        XCTAssertEqual(struckTexts(try PdfKitExtractor().extract(fromUri: marked.absoluteString)), ["la ruota vecchia", "Il mugnaio 3 ripara la ruota vecchia prima dell'alba."])
        XCTAssertEqual(struckTexts(try PdfKitExtractor().extract(fromUri: url.absoluteString)), [])
    }

    private let white = CGColor(red: 1, green: 1, blue: 1, alpha: 1)

    /// Il titolo bianco su una fascia scura si legge; il bianco sul bianco, il numero in un cerchietto e la linguetta che ricorre no.
    func test_ilTestoChiaro_siLeggeSoloDoveSiVede() throws {
        let ex = try extract(pages: 6) { ctx, p in
            ctx.setFillColor(CGColor(red: 0.1, green: 0.2, blue: 0.4, alpha: 1))
            if p == 0 {
                ctx.fill(CGRect(x: 0, y: 740, width: 595, height: 60))
                SyntheticPDF.text(ctx, "Le acque della valle", x: 72, y: 760, size: 20, color: self.white)
                SyntheticPDF.text(ctx, "ancora nascosta", x: 72, y: 60, size: 11, color: self.white)
                ctx.fill(CGRect(x: 500, y: 400, width: 24, height: 24))
                SyntheticPDF.text(ctx, "12", x: 506, y: 408, size: 9, color: self.white)
            }
            ctx.fill(CGRect(x: 560, y: 300, width: 35, height: 80))
            SyntheticPDF.text(ctx, "LEGGI", x: 562, y: 340, size: 8, color: self.white)
            for k in 0..<30 { SyntheticPDF.text(ctx, "La riga \(p * 30 + k) racconta del mulino, delle reti e della barca legata al molo.", x: 72, y: 700 - CGFloat(k) * 18) }
        }
        XCTAssertNil(ex.lightTextOnDarkDocument)
        let shown = ex.pages.flatMap(\.lines).filter { $0.spans.contains { $0.background != nil } }.map { $0.spans.map(\.text).joined().trimmingCharacters(in: .whitespaces) }
        XCTAssertEqual(shown, ["Le acque della valle"])
        let texts = buildDocumentFromPdf(ex, sourceName: "prova.pdf").structure.compactMap(\.text).joined(separator: "|")
        XCTAssertTrue(texts.contains("Le acque della valle"))
        for hidden in ["ancora nascosta", "LEGGI"] { XCTAssertFalse(texts.contains(hidden), hidden) }
    }

    /// Le ultime due pagine di un volume lungo sono la quarta di copertina: lì le scritte chiare restano fuori.
    func test_laQuartaDiCopertina_restaFuori() {
        func line(_ s: String) -> PdfTextLine {
            let b = BBox(x: 72, y: 700, width: 200, height: 11)
            return PdfTextLine(spans: [PdfSpan(text: s, fontSize: 11, bold: false, italic: false, color: "#FFFFFF", bbox: b)], bbox: b)
        }
        let names = ["Lago", "Monte", "Fiume", "Valle", "Molo", "Torre", "Campo"]
        func pages(_ n: Int) -> [[PdfTextLine]] { (0..<n).map { [line("Titolo \(names[$0 % 7]) \(names[($0 / 7) % 7]) \(names[($0 / 49) % 7])")] } }
        XCTAssertEqual(PageDrawing.lightLinesToCheck(pages(60)).filter { !$0.isEmpty }.count, 58)
        XCTAssertEqual(PageDrawing.lightLinesToCheck(pages(20)).filter { !$0.isEmpty }.count, 20)
    }

    /// Un titolo chiaro che torna in quattro capitoli, ad altezze diverse, non è arredo; una linguetta sempre nello stesso posto sì. E il numero accanto
    /// a una scritta che si legge va con lei, mentre un numero solo no.
    func test_ilTitoloCheTorna_eIlNumeroAccanto() {
        func line(_ s: String, x: Double = 72, y: Double, w: Double = 120) -> PdfTextLine {
            let b = BBox(x: x, y: y, width: w, height: 11)
            return PdfTextLine(spans: [PdfSpan(text: s, fontSize: 11, bold: false, italic: false, color: "#FFFFFF", bbox: b)], bbox: b)
        }
        let pages = (0..<20).map { p -> [PdfTextLine] in
            var out = [line("Linguetta", x: 560, y: 400)]
            if p % 5 == 0 { out.append(line("Letture del mulino", y: 300 + Double(p) * 17)) }
            if (6..<11).contains(p) { out.append(line("Capitolo \(p)", y: 720)) }
            if p == 1 { out += [line("Quaderno", y: 700), line("49", x: 196, y: 700, w: 14), line("12", x: 400, y: 200, w: 14)] }
            return out
        }
        let read = PageDrawing.lightLinesToCheck(pages)
        XCTAssertEqual((0..<20).filter { read[$0].contains(1) && $0 % 5 == 0 }, [0, 5, 10, 15])
        XCTAssertFalse(read.contains { $0.contains(0) }, "la linguetta è arredo")
        for p in 6..<10 { XCTAssertTrue(read[p].contains(1), "«Capitolo \(p)», bianco sempre allo stesso posto, è un titolo") }
        XCTAssertEqual(read[1], [1, 2], "il quaderno col suo numero, non il numero solo")
    }
}
