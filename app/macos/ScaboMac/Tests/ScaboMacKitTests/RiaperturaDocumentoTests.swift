//
//  RiaperturaDocumentoTests.swift
//  ScaboMacKitTests — la riapertura del documento nella lettura delle scansioni (giro «chiusura, misure e correttore», 29 novembre
//  2026, BANCO_OCR § 49.7): con la riapertura a ogni pagina la lettura è identica a quella con un documento solo, e ogni segno resta
//  sulla sua pagina; se il file viene sostituito a metà lettura da un altro con le stesse pagine, anche attraverso un collegamento
//  simbolico, si resta col documento in uso (lo stesso file dell'inizio), nessuna pagina viene dal file nuovo e il rapporto conta la
//  rinuncia. Il periodo della riapertura lo cambia solo la prova. Contenuti sintetici.
//
import AppKit
import CoreText
import PDFKit
import ScaboChain
import ScaboCore
import XCTest
@testable import ScaboMacKit

final class RiaperturaDocumentoTests: XCTestCase {

    private static let segni = ["alfa", "beta", "gamma", "delta", "sigma", "omega"]
    /// I segni del file che prende il posto di quello in lettura: le stesse pagine, così lo rifiuta solo il controllo dell'identità.
    private static let altriSegni = ["kappa", "lambda", "theta", "iota", "omicron", "rho"]

    /// Una scansione sintetica di più pagine: ogni pagina è un'immagine con due righe, la seconda col segno della pagina.
    static func scansione(segni: [String], in url: URL) throws -> URL {
        var box = CGRect(x: 0, y: 0, width: 420, height: 595)
        let font = CTFontCreateWithName("Helvetica" as CFString, 18, nil)
        guard let ctx = CGContext(url as CFURL, mediaBox: &box, nil) else { throw NSError(domain: "prova", code: 1) }
        let s: CGFloat = 200.0 / 72.0
        for segno in segni {
            ctx.beginPDFPage(nil)
            guard let bmp = CGContext(data: nil, width: Int(420 * s), height: Int(595 * s), bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
                throw NSError(domain: "prova", code: 2)
            }
            bmp.setFillColor(gray: 1, alpha: 1)
            bmp.fill(CGRect(x: 0, y: 0, width: 420 * s, height: 595 * s))
            bmp.saveGState()
            bmp.scaleBy(x: s, y: s)
            for (k, frase) in ["Una pagina di prova della lettura", "con il segno \(segno) in fondo"].enumerated() {
                let a = NSAttributedString(string: frase, attributes: [.font: font, .foregroundColor: NSColor.black])
                bmp.textPosition = CGPoint(x: 40, y: 520 - CGFloat(k) * 30)
                CTLineDraw(CTLineCreateWithAttributedString(a), bmp)
            }
            bmp.restoreGState()
            ctx.draw(try XCTUnwrap(bmp.makeImage()), in: box)
            ctx.endPDFPage()
        }
        ctx.closePDF()
        return url
    }

    private func nuovoPercorso() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("riapertura-\(UUID().uuidString).pdf")
    }

    private func testi(_ ex: PdfExtraction) -> [String] {
        ex.pages.map { $0.lines.flatMap { $0.spans.map(\.text) }.joined(separator: " ").lowercased() }
    }

    private func leggi(_ url: URL, periodo: Int, dopoPagina: (Int) -> Void = { _ in }) throws -> (PdfExtraction, EstrattoreScansioni) {
        let e = EstrattoreScansioni(lettore: .apple, via: .v1)
        e.paginePerDocumentoInUso = periodo
        let ex = try XCTUnwrap(try e.extract(fromUri: url.path, onPageExtracted: { fatte, _ in dopoPagina(fatte) }, isCancelled: { false }))
        return (ex, e)
    }

    func test_riaperturaAOgniPagina_laLetturaEIdenticaAQuellaConUnDocumentoSolo() throws {
        let url = try Self.scansione(segni: Self.segni, in: nuovoPercorso())
        defer { try? FileManager.default.removeItem(at: url) }
        let (unSolo, _) = try leggi(url, periodo: 1_000)
        let (riaperto, e) = try leggi(url, periodo: 1)
        XCTAssertEqual(testi(riaperto), testi(unSolo), "la resa e la lettura non cambiano con la riapertura")
        let t = testi(riaperto)
        XCTAssertEqual(t.count, Self.segni.count)
        for (k, segno) in Self.segni.enumerated() { XCTAssertTrue(t[k].contains(segno), "il segno della pagina \(k + 1) resta al suo posto") }
        XCTAssertEqual(e.rapporto?.pagineLette, Self.segni.count)
        XCTAssertNil(e.rapporto?.guardia["riapertura_rinunciata"], "nessuna rinuncia quando il file non cambia")
    }

    /// La lettura di `percorsoLetto` (il file o un collegamento al file) mentre a metà `file` viene sostituito da uno con le stesse pagine.
    private func leggiSostituendo(_ percorsoLetto: URL, file: URL) throws -> (PdfExtraction, EstrattoreScansioni) {
        let altro = try Self.scansione(segni: Self.altriSegni, in: nuovoPercorso())
        defer { try? FileManager.default.removeItem(at: altro) }
        var sostituito = false
        let esito = try leggi(percorsoLetto, periodo: 1) { fatte in
            guard fatte == 2, !sostituito else { return }
            // un altro file prende il posto di quello in lettura (un nuovo scaricamento, un salvataggio sopra)
            sostituito = (try? FileManager.default.replaceItemAt(file, withItemAt: altro)) != nil
        }
        XCTAssertTrue(sostituito, "la prova deve sostituire davvero il file a metà lettura")
        return esito
    }

    private func controllaColDocumentoDiPrima(_ ex: PdfExtraction, _ e: EstrattoreScansioni) {
        let t = testi(ex)
        XCTAssertEqual(t.count, Self.segni.count, "le pagine restano quelle del file aperto all'inizio")
        for (k, segno) in Self.segni.enumerated() { XCTAssertTrue(t[k].contains(segno), "pagina \(k + 1): il testo del file di prima") }
        for segno in Self.altriSegni { XCTAssertFalse(t.joined(separator: " ").contains(segno), "nessuna pagina dal file nuovo (\(segno))") }
        XCTAssertEqual(e.rapporto?.pagineLette, Self.segni.count, "nessuna pagina persa")
        XCTAssertEqual(e.rapporto?.guardia["riapertura_rinunciata"], 1, "la rinuncia alla riapertura è contata, una volta")
    }

    func test_fileSostituitoAMetaLettura_conLeStessePagine_siRestaColDocumentoDiPrima() throws {
        let url = try Self.scansione(segni: Self.segni, in: nuovoPercorso())
        defer { try? FileManager.default.removeItem(at: url) }
        let (ex, e) = try leggiSostituendo(url, file: url)
        controllaColDocumentoDiPrima(ex, e)
    }

    func test_fileSostituitoAttraversoUnCollegamento_siRestaColDocumentoDiPrima() throws {
        let url = try Self.scansione(segni: Self.segni, in: nuovoPercorso())
        let collegamento = nuovoPercorso()
        try FileManager.default.createSymbolicLink(at: collegamento, withDestinationURL: url)
        defer {
            try? FileManager.default.removeItem(at: collegamento)
            try? FileManager.default.removeItem(at: url)
        }
        let (ex, e) = try leggiSostituendo(collegamento, file: url)
        controllaColDocumentoDiPrima(ex, e)
    }

    func test_riapri_rifiutaUnFileDiversoEAccettaLoStesso() throws {
        let url = try Self.scansione(segni: ["alfa", "beta"], in: nuovoPercorso())
        let altro = try Self.scansione(segni: ["alfa", "beta"], in: nuovoPercorso())
        defer {
            try? FileManager.default.removeItem(at: url)
            try? FileManager.default.removeItem(at: altro)
        }
        let doc = try XCTUnwrap(PDFDocument(url: url))
        let identita = EstrattoreScansioni.IdentitaFile.di(url)
        XCTAssertNotNil(identita)
        XCTAssertNotNil(EstrattoreScansioni.riapri(url, come: doc, identita: identita), "lo stesso file si riapre")
        XCTAssertNil(EstrattoreScansioni.riapri(url, come: doc, identita: nil), "senza identità non si riapre")
        _ = try FileManager.default.replaceItemAt(url, withItemAt: altro)
        XCTAssertNil(EstrattoreScansioni.riapri(url, come: doc, identita: identita), "un file uguale ma diverso non si riapre")
        try FileManager.default.removeItem(at: url)
        XCTAssertNil(EstrattoreScansioni.riapri(url, come: doc, identita: identita), "un file sparito non si riapre")
    }
}
