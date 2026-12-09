//
//  TestoInvisibileTests.swift
//  ScaboCoreTests
//
//  IL TESTO INVISIBILE (decisione 44 del maintainer, 9 dicembre 2026: un testo è invisibile solo se ha il colore dello sfondo sotto di
//  lui), la frase della guardia di contenuto quando un PDF col testo non lascia niente da leggere, e la cura spenta delle legature. Righe
//  sintetiche con parole di prova: nessun testo dei volumi.
//

import XCTest
@testable import ScaboCore

final class TestoInvisibileTests: XCTestCase {

    private func span(_ text: String, color: String = "#000000", background: String? = nil, size: Double = 11,
                      x: Double = 72, y: Double = 700) -> PdfSpan {
        PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: color,
                bbox: BBox(x: x, y: y, width: Double(text.count) * size * 0.5, height: size * 1.2), background: background)
    }
    private func line(_ spans: [PdfSpan]) -> PdfTextLine {
        PdfTextLine(spans: spans, bbox: spans.first?.bbox ?? BBox(x: 0, y: 0, width: 0, height: 0))
    }

    // ── La regola ─────────────────────────────────────────────────────────────────────────────────────────────────────────

    func test_regola_nelDocumentoAChiaroSuScuro_testoChiaroSuChiaroEInvisibile_suScuroOColoratoNo() {
        XCTAssertTrue(isInvisibleText(color: "#FFFFFF", background: "#FFFFFF", lightTextOnDarkDocument: true), "bianco su carta bianca")
        XCTAssertTrue(isInvisibleText(color: "#FFFFFF", background: "#F2F2F2", lightTextOnDarkDocument: true), "su un fondo chiaro come lui")
        XCTAssertTrue(isInvisibleText(color: "#EEEEEE", background: "#FFFFFF", lightTextOnDarkDocument: true), "quasi bianco su bianco")
        XCTAssertFalse(isInvisibleText(color: "#FFFFFF", background: "#000000", lightTextOnDarkDocument: true), "bianco su nero: si vede")
        XCTAssertFalse(isInvisibleText(color: "#FFFFFF", background: "#577E33", lightTextOnDarkDocument: true), "su una fascia verde")
        XCTAssertFalse(isInvisibleText(color: "#FFFFFF", background: "#6D6E6D", lightTextOnDarkDocument: true), "su grigio scuro")
        XCTAssertTrue(isInvisibleText(color: "#FFFFFF", background: nil, lightTextOnDarkDocument: true), "senza sfondo vale la carta")
    }

    func test_regola_negliAltriDocumenti_comePrima() {
        // La terza strada scelta dal maintainer: fuori dai documenti a testo chiaro su sfondo scuro, la regola di prima.
        XCTAssertTrue(isInvisibleText(color: "#FFFFFF", background: "#000000", lightTextOnDarkDocument: false),
                      "in un documento normale il bianco resta invisibile anche su nero, come prima (banco identico)")
        XCTAssertTrue(isInvisibleText(color: "#FFFFFF", background: nil, lightTextOnDarkDocument: false))
        XCTAssertFalse(isInvisibleText(color: "#000000", background: nil, lightTextOnDarkDocument: false))
    }

    func test_regola_ilTestoCheNonEChiaroNonEMaiInvisibile() {
        for doc in [true, false] {
            XCTAssertFalse(isInvisibleText(color: "#000000", background: "#000000", lightTextOnDarkDocument: doc), "solo il testo chiaro")
            XCTAssertFalse(isInvisibleText(color: "#05A89D", background: "#000000", lightTextOnDarkDocument: doc), "l'azzurro su nero")
        }
    }

    func test_riga_coloreDominanteESfondoDominanteSottoQuelColore() {
        // riga bianca su nero: si vede nel documento a testo chiaro su sfondo scuro; negli altri no, come prima
        let suNero = summarizeLine(line([span("Riga bianca di prova", color: "#FFFFFF", background: "#000000")]))
        XCTAssertFalse(isInvisibleLine(suNero, lightTextOnDarkDocument: true))
        XCTAssertTrue(isInvisibleLine(suNero, lightTextOnDarkDocument: false))
        // riga bianca su bianco: invisibile sempre
        XCTAssertTrue(isInvisibleLine(summarizeLine(line([span("Riga bianca di prova", color: "#FFFFFF", background: "#FFFFFF")])),
                                      lightTextOnDarkDocument: true))
        // lo sfondo che decide è quello sotto la maggior parte dei caratteri bianchi
        let mista = line([span("Parte lunga su nero della riga", color: "#FFFFFF", background: "#000000"),
                          span("corta", color: "#FFFFFF", background: "#FFFFFF", x: 300)])
        XCTAssertEqual(dominantBackground(mista.spans, color: "#FFFFFF"), "#000000")
        XCTAssertFalse(isInvisibleLine(summarizeLine(mista), lightTextOnDarkDocument: true))
        // una riga nera con dentro un'ancora bianca: la riga si legge, come prima (la regola guarda la riga)
        let nera = line([span("7", color: "#FFFFFF", background: "#FFFFFF", size: 1), span("Riga nera di prova del corpo")])
        XCTAssertFalse(isInvisibleLine(summarizeLine(nera), lightTextOnDarkDocument: true))
        XCTAssertFalse(isInvisibleLine(summarizeLine(nera), lightTextOnDarkDocument: false))
    }

    func test_contiDelTestoChiaro_perLeDueDecisioniDellaSoglia() {
        let pagina = [line([span("Nero di prova")]),
                      line([span("Bianco su nero", color: "#FFFFFF", background: "#000000")]),
                      line([span("Bianco su carta", color: "#FFFFFF", background: "#FFFFFF")]),
                      line([span("Bianco senza sfondo", color: "#FFFFFF")])]
        let c = lightTextCounts([pagina])
        XCTAssertEqual(c.total, "Nerodiprova".count + "Biancosunero".count + "Biancosucarta".count + "Biancosenzasfondo".count)
        XCTAssertEqual(c.light, "Biancosunero".count + "Biancosucarta".count + "Biancosenzasfondo".count)
        XCTAssertEqual(c.lightOnDark, "Biancosunero".count, "solo il bianco su uno sfondo che chiaro non è")
        XCTAssertEqual(LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE, 0.10, "la soglia scelta dal maintainer il 9 dicembre 2026")
    }

    func test_ilDocumentoAChiaroSuScuroNelJSON_soloSeVero() throws {
        let p = [PdfPageExtraction(pageIndex: 0, width: 595, height: 842, lines: [line([span("prova")])])]
        let normale = try String(decoding: JSONEncoder().encode(PdfExtraction(version: 2, pageCount: 1, pages: p)), as: UTF8.self)
        XCTAssertFalse(normale.contains("lightTextOnDarkDocument"), "un nil non si scrive: estrazioni dei documenti normali identiche")
        let scuro = PdfExtraction(version: 2, pageCount: 1, pages: p, lightTextOnDarkDocument: true)
        XCTAssertTrue(try String(decoding: JSONEncoder().encode(scuro), as: UTF8.self).contains("\"lightTextOnDarkDocument\":true"))
        XCTAssertTrue(estimateProfile(scuro).lightTextOnDarkDocument)
        XCTAssertFalse(estimateProfile(PdfExtraction(version: 2, pageCount: 1, pages: p)).lightTextOnDarkDocument)
    }

    // ── Il campo dello sfondo nell'estrazione ─────────────────────────────────────────────────────────────────────────────────

    func test_sfondoNelJSON_soloSeCe_eLeCatturePrimaSiLeggonoAncora() throws {
        let senza = try String(decoding: JSONEncoder().encode(span("prova")), as: UTF8.self)
        XCTAssertFalse(senza.contains("background"), "un nil non si scrive: estrazioni senza testo chiaro identiche al byte")
        let con = try String(decoding: JSONEncoder().encode(span("prova", color: "#FFFFFF", background: "#000000")), as: UTF8.self)
        XCTAssertTrue(con.contains("\"background\":\"#000000\""))
        let vecchio = ##"{"text":"prova","fontSize":11,"bold":false,"italic":false,"color":"#FFFFFF","bbox":[72,700,10,13]}"##
        let s = try JSONDecoder().decode(PdfSpan.self, from: Data(vecchio.utf8))
        XCTAssertNil(s.background, "una cattura di prima del 9 dicembre 2026 si legge, senza sfondo")
    }

    // ── La guardia di contenuto: che cosa è successo ──────────────────────────────────────────────────────────────────────

    private func extraction(_ pages: [[PdfTextLine]]) -> PdfExtraction {
        PdfExtraction(version: 2, pageCount: pages.count,
                      pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: 595, height: 842, lines: $0.element) })
    }

    func test_frase_senzaTesto_eLaScansioneDiSempre() {
        let cause = EmptyReadingCause.of(extraction([[], []]))
        XCTAssertEqual(cause.textLines, 0)
        XCTAssertTrue(cause.message.contains("scansione di immagini"))
    }

    func test_frase_tuttoInvisibile_diceIlColore_nonParlaDiScansioni() {
        let p = (0..<3).map { k in line([span("Riga bianca di prova \(k)", color: "#FFFFFF", background: "#FFFFFF", y: 700 - Double(k) * 20)]) }
        let cause = EmptyReadingCause.of(extraction([p, p]))
        XCTAssertEqual(cause, EmptyReadingCause(textLines: 6, invisibleLines: 6, furnitureLines: 0))
        XCTAssertTrue(cause.message.hasPrefix("Il PDF contiene del testo, ma nessuna delle sue 6 righe è rimasta nella lettura."))
        XCTAssertTrue(cause.message.contains("ScaboPDF lo considera invisibile, come un testo bianco su una pagina bianca"), cause.message)
        XCTAssertTrue(cause.message.hasSuffix("Se sulla pagina il testo si vede, è un difetto di ScaboPDF."), cause.message)
        XCTAssertFalse(cause.message.contains("scansione"), "il motivo è il colore: niente scansioni, né per dire che lo è né che non lo è")
        XCTAssertFalse(cause.message.contains("OCR"))
    }

    /// Rilievo N1 della revisione indipendente: righe invisibili insieme a righe d'arredo (per esempio una scansione con un timbro e una riga
    /// bianca nascosta). L'indicazione dell'OCR c'è ogni volta che c'è almeno una riga d'arredo o non riconosciuta.
    func test_frase_causeMiste_conIConti_eLIndicazioneDellOCR() {
        let m = EmptyReadingCause(textLines: 10, invisibleLines: 4, furnitureLines: 5).message
        XCTAssertTrue(m.contains("nessuna delle sue 10 righe"))
        XCTAssertTrue(m.contains("Di queste, 4 righe sono bianche o quasi bianche, e ScaboPDF le considera invisibili; "), m)
        XCTAssertTrue(m.contains("5 righe sono elementi di contorno della pagina, come testatine, numeri di pagina o timbri; "), m)
        XCTAssertTrue(m.contains("e una riga non è stata riconosciuta come testo da leggere."), m)
        XCTAssertTrue(m.contains("serve un passaggio di OCR prima dell'importazione."), m)
        XCTAssertTrue(m.hasSuffix("Se sulla pagina si vede altro testo, selezionabile, è un difetto di ScaboPDF."), m)
        XCTAssertFalse(m.contains("Non è una scansione"), m)
        let stamp = EmptyReadingCause(textLines: 7, invisibleLines: 1, furnitureLines: 6).message
        XCTAssertTrue(stamp.contains("una riga è bianca o quasi bianca, e ScaboPDF la considera invisibile; e 6 righe sono elementi di contorno"), stamp)
        XCTAssertTrue(stamp.contains("serve un passaggio di OCR"), stamp)
    }

    /// Rilievo 1 della revisione indipendente: una scansione con un timbro o un numero di pagina aggiunti al computer ha righe di testo,
    /// tutte d'arredo. La frase non dice che non è una scansione: dice che, se le pagine sono immagini, serve l'OCR.
    func test_frase_soloContorno_lIndicazioneDellOCR_maiNonEUnaScansione() {
        let m = EmptyReadingCause(textLines: 6, invisibleLines: 0, furnitureLines: 6).message
        XCTAssertTrue(m.contains("Di queste, 6 righe sono elementi di contorno della pagina"), m)
        XCTAssertTrue(m.contains("Se le pagine sono immagini, per esempio una scansione con un timbro o un numero di pagina aggiunti al computer, "
            + "serve un passaggio di OCR prima dell'importazione."), m)
        XCTAssertTrue(m.hasSuffix("Se sulla pagina si vede altro testo, selezionabile, è un difetto di ScaboPDF."), m)
        XCTAssertFalse(m.contains("Non è una scansione"), m)
        let mixed = EmptyReadingCause(textLines: 4, invisibleLines: 0, furnitureLines: 3).message
        XCTAssertTrue(mixed.contains("3 righe sono elementi di contorno") && mixed.contains("e una riga non è stata riconosciuta"), mixed)
        XCTAssertTrue(mixed.contains("serve un passaggio di OCR"), mixed)
    }

    func test_frase_unaRigaSola() {
        let m = EmptyReadingCause(textLines: 1, invisibleLines: 0, furnitureLines: 1).message
        XCTAssertTrue(m.hasPrefix("Il PDF contiene del testo, ma la sua unica riga non è rimasta nella lettura."), m)
        XCTAssertTrue(m.contains("La riga è un elemento di contorno della pagina"), m)
        XCTAssertTrue(m.contains("serve un passaggio di OCR"), m)
        let w = EmptyReadingCause(textLines: 1, invisibleLines: 1, furnitureLines: 0).message
        XCTAssertTrue(w.contains("La riga è bianca o quasi bianca, e ScaboPDF la considera invisibile"), w)
        XCTAssertFalse(w.contains("scansione"), w)
        let u = EmptyReadingCause(textLines: 1, invisibleLines: 0, furnitureLines: 0).message
        XCTAssertTrue(u.contains("La riga non è stata riconosciuta come testo da leggere."), u)
    }

    // ── La cura delle legature (spenta) ───────────────────────────────────────────────────────────────────────────────────

    func test_legature_spente_eLaCuraScriveLeLettere() {
        XCTAssertFalse(LIGATURE_EXPANSION_ENABLED, "la cura delle legature entra spenta: decide il maintainer")
        XCTAssertEqual(expandingLigatureCharacters("di\u{FB00}erenza di\u{FB03}cile a\u{FB04}uire scienti\u{FB01}co"),
                       "differenza difficile affluire scientifico")
        XCTAssertEqual(expandingLigatureCharacters("nessuna legatura qui"), "nessuna legatura qui")
        let r = expandingLigatureCharacters([line([span("e\u{FB00}etto", color: "#FFFFFF", background: "#000000")])])
        XCTAssertEqual(r[0].spans[0].text, "effetto")
        XCTAssertEqual(r[0].spans[0].background, "#000000", "riquadri, colori e sfondi restano")
    }
}
