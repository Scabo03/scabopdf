//
//  TestoChiaroTests.swift
//  ScaboChainTests
//
//  IL TESTO CHIARO E LO SFONDO CHE HA SOTTO (giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026; decisione 44 del maintainer:
//  un testo è invisibile solo se ha il colore dello sfondo sotto di lui). PDF sintetici disegnati qui, con parole di prova: nessun
//  testo dei volumi. L'estrattore scrive lo sfondo sotto ogni span chiaro (`TextBackground`), la catena legge il testo chiaro su un
//  fondo scuro e scarta quello su carta bianca; se un PDF col testo perde tutte le righe, la frase dice che cosa è successo e non parla
//  di scansione.
//

import CoreGraphics
import CoreText
import Foundation
import PDFKit
import ScaboCore
import XCTest
@testable import ScaboChain

final class TestoChiaroTests: XCTestCase {

    private let bianco = CGColor(red: 1, green: 1, blue: 1, alpha: 1)
    private let nero = CGColor(red: 0, green: 0, blue: 0, alpha: 1)

    private func run(_ url: URL) -> ChainOutcome {
        ProcessingChain.run(fileURL: url, sourceName: "prova.pdf", extractor: PdfKitExtractor(),
                            options: ChainOptions(detectVisualResources: false), onProgress: { _ in }, isCancelled: { false })
    }

    private func letti(_ outcome: ChainOutcome) -> String? {
        guard case .success(let r) = outcome else { return nil }
        return r.content.pages.flatMap { $0.segments }.map { $0.text }.joined(separator: " ")
    }

    /// Gli span dell'estrazione che contengono `parola`.
    private func spans(_ ex: PdfExtraction, _ parola: String) -> [PdfSpan] {
        ex.pages.flatMap { $0.lines.flatMap { $0.spans } }.filter { $0.text.contains(parola) }
    }

    private func scuro(_ hex: String?) -> Bool {
        guard let hex else { return false }
        return WCAGContrast.relativeLuminance(hex) < 0.05
    }

    // ── 1. Testo bianco su pagina nera (il caso del PDF di appunti esportato da Pages) ─────────────────────────────────────

    /// I titoli delle tre pagine: diversi fra loro (uguali salvo un numero sarebbero una testatina per la mobilia).
    private let titoli = ["Quarzo blu della prova", "Vertice verde del banco", "Brindabella di prova finale"]

    /// Ogni pagina dipinta di nero da un riquadro grande quanto il foglio, il testo bianco: si legge tutto.
    private func paginaNera(pagine: Int = 3) -> URL {
        SyntheticPDF.make(pages: pagine) { ctx, p in
            ctx.setFillColor(self.nero)
            ctx.fill(CGRect(x: 0, y: 0, width: 595, height: 842))
            SyntheticPDF.text(ctx, self.titoli[p % self.titoli.count], x: 72, y: 760, font: "Helvetica-Bold", size: 20,
                              color: self.bianco)
            var y: CGFloat = 720
            for k in 0..<10 {
                SyntheticPDF.text(ctx, "Riga bianca \(k + 1) della pagina \(p + 1), quarzo e brindabella per il banco di prova.",
                                  x: 72, y: y, size: 14, color: self.bianco)
                y -= 22
            }
        }
    }

    func test_testoBiancoSuPaginaNera_loSfondoENero_eSiLeggeTutto() throws {
        let url = paginaNera()
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        let bianchi = ex.pages.flatMap { $0.lines.flatMap { $0.spans } }.filter { isNearWhite($0.color) && !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }
        XCTAssertFalse(bianchi.isEmpty, "il testo bianco c'è nell'estrazione")
        XCTAssertTrue(bianchi.allSatisfy { scuro($0.background) }, "sotto il testo bianco c'è il nero della pagina: \(Set(bianchi.map { $0.background ?? "nil" }))")
        XCTAssertEqual(ex.lightTextOnDarkDocument, true, "quasi tutto il testo è chiaro su sfondo scuro: oltre la soglia di un decimo")
        let testo = try XCTUnwrap(letti(run(url)), "la catena legge il documento")
        for p in 1...3 {
            XCTAssertTrue(testo.contains(titoli[p - 1]), "il titolo della pagina \(p) si legge")
            XCTAssertTrue(testo.contains("Riga bianca 10 della pagina \(p)"), "l'ultima riga della pagina \(p) si legge")
        }
    }

    // ── 2. Un'ancora bianca su pagina bianca (le ancore invisibili di un punto) ─────────────────────────────────────────────

    func test_ancoraBiancaSuPaginaBianca_resteInvisibile_eIlCorpoSiLegge() throws {
        // L'ancora bianca di un punto, su una riga sua, nel margine sinistro sopra il corpo (come le ancore censite nel banco, che
        // sono righe a sé). Una sola pagina con l'ancora: ripetuta su tutte, la mobilia la toglierebbe prima (filigrana).
        let url = SyntheticPDF.make(pages: 3) { ctx, p in
            if p == 0 { SyntheticPDF.text(ctx, "117", x: 60, y: 790, size: 1, color: self.bianco) }
            var y: CGFloat = 740
            for k in 0..<12 {
                SyntheticPDF.text(ctx, "Riga nera \(k + 1) del corpo della pagina \(p + 1), scritta per il banco di prova.", x: 72, y: y)
                y -= 16
            }
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        let ancore = spans(ex, "117")
        XCTAssertEqual(ancore.count, 1, "l'ancora c'è nell'estrazione")
        // Il testo chiaro è sotto un decimo dei caratteri: nessuna pagina si disegna, nessuno sfondo, documento normale, la regola di prima.
        XCTAssertNil(ex.lightTextOnDarkDocument)
        XCTAssertTrue(ancore.allSatisfy { $0.background == nil }, "senza testo chiaro abbondante l'estrattore non disegna le pagine")
        XCTAssertTrue(ancore.allSatisfy { isInvisibleText(color: $0.color, background: $0.background, lightTextOnDarkDocument: false) })
        XCTAssertEqual(EmptyReadingCause.of(ex).invisibleLines, 1, "la riga dell'ancora è l'unica invisibile")
        let testo = try XCTUnwrap(letti(run(url)))
        XCTAssertTrue(testo.contains("Riga nera 1 del corpo della pagina 1"))
        XCTAssertFalse(testo.contains("117"), "l'ancora invisibile non si legge")
    }

    /// L'ancora bianca accanto alla riga nera, sulla stessa linea di base: PDFKit la mette nella riga del corpo, e la regola guarda la
    /// riga intera (colore dominante), oggi come prima del 9 dicembre 2026: la cifra si legge con la riga. Prova che la regola nuova
    /// non cambia questo caso.
    func test_ancoraBiancaNellaRigaNera_restaComePrima() throws {
        let url = SyntheticPDF.make(pages: 1) { ctx, _ in
            SyntheticPDF.text(ctx, "209", x: 66, y: 740, size: 1, color: self.bianco)
            SyntheticPDF.text(ctx, "Riga nera di prova con l'ancora accanto, scritta per il banco.", x: 72, y: 740)
            SyntheticPDF.text(ctx, "Seconda riga nera di prova, scritta per il banco.", x: 72, y: 724)
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        let riga = try XCTUnwrap(ex.pages[0].lines.first { line in line.spans.contains { $0.text.contains("209") } })
        XCTAssertFalse(isNearWhite(summarizeLine(riga).color), "la riga è nera: l'ancora ci sta dentro")
        XCTAssertEqual(EmptyReadingCause.of(ex).invisibleLines, 0)
    }

    // ── 3. Testo bianco su una fascia colorata ─────────────────────────────────────────────────────────────────────────────

    /// In un documento NORMALE (il testo chiaro sotto un decimo dei caratteri), il titolo bianco su una fascia colorata resta non letto, come
    /// prima: è il prezzo dichiarato della terza strada scelta dal maintainer (la regola generale arriverà in un giro dedicato).
    func test_testoBiancoSuFasciaColorata_inUnDocumentoNormale_restaComePrima() throws {
        let url = SyntheticPDF.make(pages: 2) { ctx, p in
            ctx.setFillColor(CGColor(red: 0.34, green: 0.49, blue: 0.2, alpha: 1))   // una fascia verde in alto
            ctx.fill(CGRect(x: 40, y: 700, width: 515, height: 80))
            SyntheticPDF.text(ctx, p == 0 ? "Quarzo della fascia verde" : "Vertice della fascia verde", x: 60, y: 730,
                              font: "Helvetica-Bold", size: 18, color: self.bianco)
            var y: CGFloat = 660
            for k in 0..<10 {
                SyntheticPDF.text(ctx, "Riga nera \(k + 1) sotto la fascia della pagina \(p + 1), per il banco di prova.", x: 72, y: y)
                y -= 16
            }
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        XCTAssertNil(ex.lightTextOnDarkDocument, "il testo chiaro è sotto un decimo dei caratteri: documento normale")
        XCTAssertTrue(spans(ex, "della fascia verde").allSatisfy { $0.background == nil }, "nessuna pagina disegnata")
        let testo = try XCTUnwrap(letti(run(url)))
        XCTAssertFalse(testo.contains("della fascia verde"), "in un documento normale il bianco sulla fascia resta non letto, come prima")
        XCTAssertTrue(testo.contains("Riga nera 10 sotto la fascia della pagina 2"))
    }

    /// In un documento il cui testo sta per lo più in bianco su fasce colorate (oltre un decimo dei caratteri), il bianco sulla fascia si legge.
    func test_testoBiancoSuFasceColorate_inUnDocumentoAChiaroSuScuro_siLegge() throws {
        let url = SyntheticPDF.make(pages: 2) { ctx, p in
            ctx.setFillColor(CGColor(red: 0.34, green: 0.49, blue: 0.2, alpha: 1))   // una fascia verde grande
            ctx.fill(CGRect(x: 40, y: 420, width: 515, height: 360))
            var y: CGFloat = 740
            for k in 0..<8 {
                SyntheticPDF.text(ctx, "Bianco \(k + 1) della fascia verde della pagina \(p + 1), quarzo di prova.", x: 60, y: y,
                                  size: 14, color: self.bianco)
                y -= 36
            }
            SyntheticPDF.text(ctx, "Riga nera sotto la fascia della pagina \(p + 1).", x: 72, y: 380)
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        XCTAssertEqual(ex.lightTextOnDarkDocument, true)
        let fascia = spans(ex, "della fascia verde").filter { isNearWhite($0.color) }
        XCTAssertEqual(fascia.count, 16)
        XCTAssertTrue(fascia.allSatisfy { !isNearWhite($0.background ?? "#FFFFFF") },
                      "sotto il bianco c'è il verde della fascia: \(Set(fascia.map { $0.background ?? "nil" }))")
        let testo = try XCTUnwrap(letti(run(url)))
        XCTAssertTrue(testo.contains("Bianco 8 della fascia verde della pagina 2"), "il bianco sulla fascia si legge")
        XCTAssertTrue(testo.contains("Riga nera sotto la fascia della pagina 2."))
    }

    // ── 4. Misto: sulla stessa pagina il testo che si vede si legge, quello che non si vede no ─────────────────────────────

    /// Un documento misto oltre la soglia (il bianco su scuro supera un decimo dei caratteri): il testo che si vede si legge, quello che
    /// non si vede no, sulla stessa pagina.
    func test_misto_siLeggeSoloIlTestoCheSiVede() throws {
        let url = SyntheticPDF.make(pages: 3) { ctx, p in
            // pagina 1: un riquadro nero con dentro sei righe bianche, un bianco su carta bianca, un'ancora bianca da un punto, corpo nero
            // pagina 2: un titolo bianco su una fascia blu, corpo nero; pagina 3: corpo nero
            if p == 0 {
                ctx.setFillColor(self.nero)
                ctx.fill(CGRect(x: 60, y: 420, width: 470, height: 140))
                var yb: CGFloat = 535
                for k in 0..<6 {
                    SyntheticPDF.text(ctx, "Bianco \(k + 1) nel riquadro nero di prova, quarzo.", x: 80, y: yb, size: 14, color: self.bianco)
                    yb -= 20
                }
                SyntheticPDF.text(ctx, "Bianco nascosto sulla carta di prova", x: 80, y: 380, size: 14, color: self.bianco)
                SyntheticPDF.text(ctx, "4711", x: 60, y: 795, size: 1, color: self.bianco)
            }
            if p == 1 {
                ctx.setFillColor(CGColor(red: 0.0, green: 0.14, blue: 0.24, alpha: 1))
                ctx.fill(CGRect(x: 40, y: 700, width: 515, height: 70))
                SyntheticPDF.text(ctx, "Titolo bianco sulla fascia blu", x: 60, y: 725, font: "Helvetica-Bold", size: 18, color: self.bianco)
            }
            var y: CGFloat = p == 0 ? 760 : 660
            for k in 0..<6 {
                SyntheticPDF.text(ctx, "Riga nera \(k + 1) del corpo misto della pagina \(p + 1).", x: 72, y: y)
                y -= 16
            }
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        XCTAssertEqual(ex.lightTextOnDarkDocument, true, "il bianco su scuro supera un decimo dei caratteri")
        XCTAssertTrue(spans(ex, "riquadro nero").allSatisfy { scuro($0.background) })
        XCTAssertTrue(spans(ex, "nascosto sulla carta").allSatisfy { isNearWhite($0.background ?? "#000000") })
        let testo = try XCTUnwrap(letti(run(url)))
        XCTAssertTrue(testo.contains("Bianco 6 nel riquadro nero di prova"), "il bianco su nero si legge")
        XCTAssertTrue(testo.contains("Titolo bianco sulla fascia blu"), "il bianco sulla fascia blu si legge")
        XCTAssertFalse(testo.contains("Bianco nascosto sulla carta"), "il bianco su carta bianca non si legge")
        XCTAssertFalse(testo.contains("4711"), "l'ancora invisibile non si legge")
        XCTAssertTrue(testo.contains("Riga nera 6 del corpo misto della pagina 3"))
        XCTAssertEqual(EmptyReadingCause.of(ex).invisibleLines, 2, "due righe invisibili: il bianco nascosto e l'ancora")
    }

    // ── 5. Il testo c'è ma è tutto invisibile: la frase non parla di scansione ─────────────────────────────────────────────

    func test_soloTestoBiancoSuCartaBianca_laFraseDiceCheCosaESuccesso() throws {
        let url = SyntheticPDF.make(pages: 2) { ctx, p in
            SyntheticPDF.text(ctx, "Testo bianco su carta bianca della pagina \(p + 1)", x: 72, y: 700, size: 14, color: self.bianco)
            SyntheticPDF.text(ctx, "Seconda riga bianca della pagina \(p + 1)", x: 72, y: 680, size: 14, color: self.bianco)
        }
        defer { try? FileManager.default.removeItem(at: url) }
        guard case .failure(let message) = run(url) else { return XCTFail("atteso fallimento: nessuna riga visibile") }
        XCTAssertFalse(message.contains("scansione"), "il motivo è il colore: la frase non parla di scansioni")
        XCTAssertTrue(message.contains("Il PDF contiene del testo"), message)
        XCTAssertTrue(message.contains("ScaboPDF lo considera invisibile, come un testo bianco su una pagina bianca"), message)
        XCTAssertTrue(message.contains("4 righe"), message)
    }

    /// Rilievo 1 della revisione indipendente: pagine fatte di sole immagini (qui riquadri disegnati) con una riga di testo aggiunta
    /// uguale su ogni pagina, come il timbro di una banca dati su una scansione. Le righe sono tutte d'arredo: la frase dice che, se le
    /// pagine sono immagini, serve l'OCR, e non dice mai che il PDF non è una scansione.
    func test_scansioneConUnTimbroDiTesto_laFraseIndicaLOCR() throws {
        let url = SyntheticPDF.make(pages: 6) { ctx, _ in
            ctx.setFillColor(CGColor(red: 0.82, green: 0.80, blue: 0.76, alpha: 1))
            ctx.fill(CGRect(x: 40, y: 60, width: 515, height: 740))
            SyntheticPDF.text(ctx, "Documento di prova scaricato dal banco", x: 72, y: 24, size: 7)
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        XCTAssertEqual(EmptyReadingCause.of(ex), EmptyReadingCause(textLines: 6, invisibleLines: 0, furnitureLines: 6))
        guard case .failure(let message) = run(url) else { return XCTFail("atteso fallimento: il solo testo è il timbro, d'arredo") }
        XCTAssertTrue(message.contains("6 righe sono elementi di contorno della pagina"), message)
        XCTAssertTrue(message.contains("serve un passaggio di OCR prima dell'importazione"), message)
        XCTAssertFalse(message.contains("Non è una scansione"), message)
    }

    /// Rilievo 2 della revisione indipendente: il testo chiaro per colore oltre un decimo, ma su carta chiara. Le pagine si disegnano, il
    /// documento non risulta a testo chiaro su sfondo scuro, e l'estrazione torna quella di prima: niente sfondi, niente segno.
    func test_chiaroSuCartaOltreUnDecimo_lEstrazioneRestaQuellaDiPrima() throws {
        let url = SyntheticPDF.make(pages: 2) { ctx, p in
            var y: CGFloat = 740
            for k in 0..<6 {
                SyntheticPDF.text(ctx, "Riga nera \(k + 1) della pagina \(p + 1), quarzo di prova.", x: 72, y: y, size: 12)
                y -= 20
            }
            for k in 0..<4 {
                SyntheticPDF.text(ctx, "Riga bianca \(k + 1) nascosta sulla carta della pagina \(p + 1).", x: 72, y: y, size: 12,
                                  color: self.bianco)
                y -= 20
            }
        }
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        let counts = lightTextCounts(ex.pages.map { $0.lines })
        XCTAssertGreaterThanOrEqual(Double(counts.light), LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE * Double(counts.total),
                                    "il testo chiaro per colore supera il decimo: le pagine si disegnano")
        XCTAssertNil(ex.lightTextOnDarkDocument)
        let json = String(decoding: try JSONEncoder().encode(ex), as: UTF8.self)
        XCTAssertFalse(json.contains("\"background\""), "nessuno sfondo nell'estrazione di un documento non segnato")
        let testo = try XCTUnwrap(letti(run(url)))
        XCTAssertTrue(testo.contains("Riga nera 6 della pagina 2"))
        XCTAssertFalse(testo.contains("nascosta sulla carta"), "il bianco su carta bianca non si legge")
    }

    /// Rilievo 6 della revisione indipendente: il riquadro di ritaglio spostato. I riquadri degli span e il disegno stanno tutti e due
    /// nello spazio relativo al riquadro di ritaglio: il bianco sulla colonna nera ha sotto il nero, quello sulla carta la carta.
    func test_riquadroDiRitaglioSpostato_loSfondoSiGuardaNelloSpazioGiusto() throws {
        let src = SyntheticPDF.make(pages: 1) { ctx, _ in
            ctx.setFillColor(self.nero)
            ctx.fill(CGRect(x: 150, y: 300, width: 160, height: 420))   // la colonna nera, dentro il ritaglio
            var y: CGFloat = 690
            for k in 0..<8 {
                SyntheticPDF.text(ctx, "Bianco \(k + 1) in colonna", x: 160, y: y, size: 12, color: self.bianco)
                y -= 30
            }
            SyntheticPDF.text(ctx, "Bianco su carta", x: 350, y: 440, size: 12, color: self.bianco)   // su una riga sua, fuori colonna
            SyntheticPDF.text(ctx, "Riga nera fuori dalla colonna", x: 120, y: 200, size: 12)
        }
        defer { try? FileManager.default.removeItem(at: src) }
        let doc = try XCTUnwrap(PDFDocument(url: src))
        doc.page(at: 0)?.setBounds(CGRect(x: 100, y: 100, width: 395, height: 642), for: .cropBox)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("sintetico-ritaglio-\(UUID().uuidString).pdf")
        XCTAssertTrue(doc.write(to: url))
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertEqual(PDFDocument(url: url)?.page(at: 0)?.bounds(for: .cropBox).minX, 100, "il ritaglio di prova è spostato")
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        XCTAssertEqual(ex.lightTextOnDarkDocument, true)
        let colonna = spans(ex, "in colonna").filter { isNearWhite($0.color) }
        let carta = spans(ex, "su carta").filter { isNearWhite($0.color) }
        XCTAssertEqual(colonna.count, 8); XCTAssertFalse(carta.isEmpty)
        XCTAssertTrue(colonna.allSatisfy { scuro($0.background) }, "sotto il bianco della colonna c'è il nero: \(Set(colonna.map { $0.background ?? "nil" }))")
        XCTAssertTrue(carta.allSatisfy { isNearWhite($0.background ?? "#000000") }, "sotto l'altro c'è la carta: \(carta.map { $0.background ?? "nil" })")
        let testo = try XCTUnwrap(letti(run(url)))
        XCTAssertTrue(testo.contains("Bianco 8 in colonna"))
        XCTAssertFalse(testo.contains("Bianco su carta"))
        XCTAssertTrue(testo.contains("Riga nera fuori dalla colonna"))
    }

    func test_pdfSenzaTesto_restaLaFraseDellaScansione() throws {
        let url = SyntheticPDF.make(pages: 2) { ctx, _ in
            ctx.setFillColor(CGColor(red: 0.2, green: 0.4, blue: 0.6, alpha: 1))
            ctx.fill(CGRect(x: 100, y: 300, width: 300, height: 200))
        }
        defer { try? FileManager.default.removeItem(at: url) }
        guard case .failure(let message) = run(url) else { return XCTFail("atteso fallimento: nessun testo") }
        XCTAssertTrue(message.contains("scansione di immagini"), message)
    }

    // ── Una pagina ruotata (/Rotate): il disegno e i riquadri degli span stanno nello stesso spazio, quello non ruotato ────────

    func test_paginaRuotata_loSfondoSiGuardaNelloSpazioDeiRiquadri() throws {
        let src = SyntheticPDF.make(pages: 1) { ctx, _ in
            ctx.setFillColor(self.nero)
            ctx.fill(CGRect(x: 0, y: 600, width: 595, height: 120))   // fascia nera in alto (nello spazio non ruotato)
            SyntheticPDF.text(ctx, "Bianco sulla fascia nera ruotata", x: 72, y: 650, size: 16, color: self.bianco)
            SyntheticPDF.text(ctx, "Bianco su carta bianca ruotata", x: 72, y: 300, size: 16, color: self.bianco)
            SyntheticPDF.text(ctx, "Riga nera di prova della pagina ruotata", x: 72, y: 200)
        }
        defer { try? FileManager.default.removeItem(at: src) }
        let doc = try XCTUnwrap(PDFDocument(url: src))
        doc.page(at: 0)?.rotation = 90
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("sintetico-ruotato-\(UUID().uuidString).pdf")
        XCTAssertTrue(doc.write(to: url))
        defer { try? FileManager.default.removeItem(at: url) }
        XCTAssertEqual(PDFDocument(url: url)?.page(at: 0)?.rotation, 90, "la pagina di prova è ruotata")
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        let fascia = spans(ex, "fascia nera").filter { isNearWhite($0.color) }
        let carta = spans(ex, "carta bianca").filter { isNearWhite($0.color) }
        XCTAssertFalse(fascia.isEmpty); XCTAssertFalse(carta.isEmpty)
        XCTAssertTrue(fascia.allSatisfy { scuro($0.background) }, "sotto il bianco della fascia c'è il nero: \(fascia.map { $0.background ?? "nil" })")
        XCTAssertTrue(carta.allSatisfy { isNearWhite($0.background ?? "#000000") }, "sotto l'altro c'è la carta: \(carta.map { $0.background ?? "nil" })")
    }

    // ── Le pagine senza testo chiaro non si disegnano e restano come prima ──────────────────────────────────────────────────

    func test_senzaTestoChiaro_nessunoSfondo_nellEstrazione() throws {
        let url = SyntheticPDF.smallBook(pages: 2)
        defer { try? FileManager.default.removeItem(at: url) }
        let ex = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        XCTAssertTrue(ex.pages.allSatisfy { $0.lines.allSatisfy { $0.spans.allSatisfy { $0.background == nil } } })
        // e il JSON dell'estrazione non porta la chiave: le estrazioni senza testo chiaro restano identiche al byte
        let json = String(decoding: try JSONEncoder().encode(ex), as: UTF8.self)
        XCTAssertFalse(json.contains("\"background\""))
    }

    // ── L'avanzamento del controllo dello sfondo (giro «manutenzione, ordine e doppi controlli», 12 dicembre 2026) ─────────

    /// Mentre si disegnano le pagine col testo chiaro, la catena dice una fase sua, con le pagine disegnate come unità e la barra ferma
    /// dov'è arrivata l'estrazione; prima l'indicatore restava fermo senza dire niente. L'estrazione è la stessa al byte.
    func test_testoChiaro_ilControlloDelloSfondoHaUnAvanzamentoSuo() throws {
        let url = paginaNera()
        defer { try? FileManager.default.removeItem(at: url) }
        var sfondo: [(Int, Int)] = []
        let conAvanzamento = try XCTUnwrap(PdfKitExtractor().extract(
            fromUri: url.absoluteString, onPageExtracted: { _, _ in }, onBackgroundPage: { sfondo.append(($0, $1)) }, isCancelled: { false }))
        XCTAssertEqual(sfondo.map { $0.0 }, [0, 1, 2, 3], "una volta all'inizio del disegno, poi una per pagina disegnata")
        XCTAssertTrue(sfondo.allSatisfy { $0.1 == 3 }, "tre pagine da disegnare")
        let senza = try PdfKitExtractor().extract(fromUri: url.absoluteString)
        let codifica = JSONEncoder()
        codifica.outputFormatting = [.sortedKeys]
        XCTAssertEqual(try codifica.encode(conAvanzamento), try codifica.encode(senza), "l'avanzamento non cambia l'estrazione")
        // La catena: la fase viene dopo l'ultima pagina estratta e prima della struttura, con la barra ferma alla fine dell'estrazione.
        var passi: [ChainProgress] = []
        _ = ProcessingChain.run(fileURL: url, sourceName: "prova.pdf", extractor: PdfKitExtractor(),
                                options: ChainOptions(detectVisualResources: false), onProgress: { passi.append($0) }, isCancelled: { false })
        let fasi = passi.map { $0.phase }
        let primo = try XCTUnwrap(fasi.firstIndex(of: .textBackground))
        let ultimo = try XCTUnwrap(fasi.lastIndex(of: .textBackground))
        XCTAssertEqual(fasi[primo - 1], .extraction)
        XCTAssertEqual(passi[primo - 1].unitsDone, 3, "il controllo comincia dopo l'ultima pagina estratta")
        XCTAssertTrue(fasi[(ultimo + 1)...].allSatisfy { $0 != .extraction && $0 != .textBackground })
        XCTAssertEqual(passi[primo...ultimo].map { $0.unitsDone }, [0, 1, 2, 3])
        XCTAssertTrue(passi[primo...ultimo].allSatisfy { $0.fraction == passi[primo - 1].fraction }, "la barra resta dov'è arrivata l'estrazione")
        XCTAssertEqual(passi.map { $0.fraction }, passi.map { $0.fraction }.sorted(), "l'avanzamento non torna mai indietro")
        XCTAssertEqual(DocumentProcessor.Progress(passi[primo]).phaseLabel, "Controllo dello sfondo del testo chiaro")
    }

    /// Nei documenti senza testo chiaro le pagine non si disegnano: nessuna fase in più, l'avanzamento è quello di prima.
    func test_senzaTestoChiaro_nessunaFaseDelloSfondo() throws {
        let url = SyntheticPDF.smallBook(pages: 2)
        defer { try? FileManager.default.removeItem(at: url) }
        var sfondo = 0
        _ = try PdfKitExtractor().extract(fromUri: url.absoluteString, onPageExtracted: { _, _ in }, onBackgroundPage: { _, _ in sfondo += 1 },
                                          isCancelled: { false })
        XCTAssertEqual(sfondo, 0, "nessuna pagina disegnata")
        var fasi: [ChainPhase] = []
        _ = ProcessingChain.run(fileURL: url, sourceName: "prova.pdf", extractor: PdfKitExtractor(),
                                options: ChainOptions(detectVisualResources: false), onProgress: { fasi.append($0.phase) }, isCancelled: { false })
        XCTAssertFalse(fasi.contains(.textBackground))
        XCTAssertTrue(fasi.contains(.extraction))
    }
}
