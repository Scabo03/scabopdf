//
//  SkippedPagesTests.swift
//  ScaboCoreTests
//
//  LE PAGINE CHE SI SALTANO INTERE (SkippedPages.swift, giro «arretrati», 28 dicembre 2026): una pagina di contenuto che cita un ISBN, un copyright o ha i
//  puntini di un modulo si legge; la vera pagina dell'editore e il vero indice no; in una pagina mista si salta solo l'indice. Righe inventate.
//

import XCTest
@testable import ScaboCore

final class SkippedPagesTests: XCTestCase {

    private func line(_ text: String, _ size: Double = 10, y: Double = 0) -> PdfTextLine {
        let bbox = BBox(x: 100, y: y, width: Double(max(1, text.count)) * 4, height: size)
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: "#000000", bbox: bbox)], bbox: bbox)
    }
    private func page(_ i: Int, _ texts: [String]) -> PdfPageExtraction {
        PdfPageExtraction(pageIndex: i, width: 595, height: 842, lines: texts.enumerated().map { line($1, y: 700 - Double($0) * 14) })
    }
    private let prose = ["Il mugnaio della valle apre la chiusa prima dell'alba e ascolta il rumore della ruota,",
                         "poi conta i sacchi arrivati la sera e li dispone lungo il muro secondo il colore del nastro.",
                         "Quando il carro del fornaio si ferma davanti al ponte la farina deve essere già pesata,",
                         "e chi arriva tardi aspetta il giro dopo seduto sulla panca di pietra vicino alla fontana.",
                         "La regola è vecchia quanto il mulino e nessuno ha mai pensato di scriverla da qualche parte."]
    private func document(_ special: [String], at place: Int = 1, pages n: Int = 4) -> ScabopdfDocument {
        let pages = (0..<n).map { i in page(i, i == place ? special : prose.map { $0 + " Pagina \(i)." }) }
        return buildDocumentFromPdf(PdfExtraction(version: 2, pageCount: n, pages: pages), sourceName: "prova.pdf")
    }
    private func read(_ d: ScabopdfDocument) -> String { buildBaseSegments(d).map(\.text).joined(separator: " ") }
    private func summaries(_ texts: [String]) -> [LineSummary] { page(0, texts).lines.map(summarizeLine) }

    // MARK: la pagina dell'editore

    /// Una scheda che consiglia un libro, con editore, anno e ISBN: poche righe, ma è contenuto.
    func test_schedaDiUnLibro_siLegge() {
        let card = ["Aldina Roveri", "La ruota e il mulino. Storia di una valle", "Tre Ponti, 2023, ISBN 9780000000002 · insegna Storia dei mestieri nella scuola di Borgoverde",
                    "Racconta la valle con le voci di chi ci ha lavorato, senza tecnicismi e senza nostalgia.",
                    "Utile a chi comincia: i capitoli sono brevi e ognuno si legge da solo, in qualunque ordine.",
                    "Livello: medio. A pagamento, in libreria e nel catalogo dell'editore."]
        XCTAssertTrue(isFrontMatterColophon(summaries(card)), "il segno dell'editore c'è: da solo non deve bastare")
        XCTAssertFalse(isPublisherPage(summaries(card)))
        XCTAssertTrue(read(document(card)).contains("Racconta la valle"))
        // Anche in coda al libro, dove le righe sono poche.
        XCTAssertTrue(read(document(card, at: 38, pages: 40)).contains("Racconta la valle"))
    }

    func test_figuraConLaSuaFonte_eArticoloColCopyright_siLeggono() {
        XCTAssertTrue(read(document(prose + ["Nella figura: «Copyright 2003 - Mulini riuniti».", "La curva sale finché la chiusa resta aperta."])).contains("La curva sale"))
        let article = ["Rassegna annuale dei mulini", "Regolare la portata dei canali", "Tomaso Ferri e Carla Bassi", "Scuola dei mestieri di Borgoverde; email: ferri@example.org",
                       "Copyright © 2025 by the authors, under the licence Creative Commons BY.", "Sommario"] + prose
        XCTAssertGreaterThanOrEqual(publisherShare(summaries(article)).kinds, 3, "di cose d'editoria ne ha tante, ma sono poche righe")
        XCTAssertTrue(read(document(article)).contains("Regolare la portata"))
    }

    /// Le due forme vere, breve e lunga: si saltano ancora. La lunga ha ventiquattro righe: contare le righe non le distinguerebbe.
    func test_verePagineDellEditore_siSaltano() {
        let short = ["© Copyright 2025 – Edizioni della Valle – BORGOVERDE", "Via del Ponte, 21 – Tel. 000-00.00.000", "http://www.example.org", "ISBN 978-00-000-0000-2",
                     "Stampa: Officina Grafica s.r.l.", "Chi legge può farsi fotocopie di poche pagine, fino al 15% del libro,",
                     "se la copisteria versa alla SIAE quanto deve."]
        XCTAssertFalse(read(document(short)).contains("Officina Grafica"))
        let long = short + ["I diritti sono riservati per tutti i Paesi."] + (0..<8).flatMap { ["Le riproduzioni effettuate per finalità diverse dal punto \($0) chiedono", "una richiesta scritta all'editore."] }
        XCTAssertEqual(long.count, 24)
        XCTAssertFalse(read(document(long)).contains("Officina Grafica"))
        // In coda: la tipografia, e la quarta di copertina col solo codice.
        for tail in [["Finito di stampare: aprile 2031", "Officina Grafica, tipografia", "Via del Ponte, 220"], ["ISBN 978-00-000-0000-2", "000220224 9 000000 000002"]] {
            XCTAssertFalse(read(document(tail, at: 39, pages: 40)).contains(tail[0]), tail[0])
        }
    }

    // MARK: l'indice

    /// I puntini di un modulo in bianco, e le lacune di un'iscrizione, non sono le guide di un indice.
    func test_moduloELacune_siLeggono() {
        let form = ["Il sottoscritto ........................ nato a ........................ il ............", "residente in ............................................", "chiede l'uso del mulino per giorni ............ a partire dal",
                    "Data ........................ Firma ........................"]
        XCTAssertEqual(form.filter(hasIndexLeader).count, 4)
        XCTAssertFalse(isFrontMatterIndex(summaries(form)))
        XCTAssertTrue(read(document(form)).contains("Il sottoscritto"))
        XCTAssertFalse(isFrontMatterIndex(summaries(["1. [....] la ruota ...... del vecchio", "2. ...... e la chiusa ...... di pietra", "3. il ponte ...... crollato", "4. ...... la valle"])))
    }

    /// Il PDF può staccare i numeri di pagina in righe loro, o attaccare alla voce l'inizio di quella dopo: è ancora un indice.
    func test_indiceColNumeriStaccati_siSalta() {
        XCTAssertTrue(isFrontMatterIndex(summaries(["La chiusa ....................", "La ruota .....................", "Il ponte .....................", "3", "12", "45"])))
        XCTAssertTrue(isFrontMatterIndex(summaries(["(artt. 1-3) .................... L. 4 maggio 2031", "(art. 9) ..................... D.m. 5 maggio 2031", "(art. 12) ................ L. 6 maggio 2031", "2078", "2081", "2093"])))
        XCTAssertTrue(isFrontMatterIndex(summaries(["Premessa ............ » VII", "Capitolo I ............ pag. 3", "Indice dei nomi ............ 45, 47-49"])))
    }

    // MARK: la pagina mista

    private let entries = ["1. Il fiume ............................ 5", "2. La chiusa ............................ 9", "3. La ruota ............................ 14"]

    func test_paginaMista_sopraLIndice_siLeggeESiSaltaLIndice() {
        let d = document(["Regolare la portata dei canali"] + prose + ["Contents"] + entries + ["* Scuola dei mestieri di Borgoverde."])
        let text = read(d)
        XCTAssertTrue(text.contains("Regolare la portata") && text.contains("Quando il carro") && text.contains("Scuola dei mestieri"))
        XCTAssertFalse(text.contains("La chiusa ....") || text.contains("Contents"))
        XCTAssertEqual(d.structure.filter { $0.type == .TOC_GENERAL }.count, 1, "l'indice resta nel documento, fuori dalla lettura")
    }

    func test_paginaMista_sottoLIndice_siLegge() {
        let text = read(document(["Indice"] + entries + ["Introduzione"] + prose))
        XCTAssertTrue(text.contains("Il mugnaio della valle") && text.contains("Introduzione"))
        XCTAssertFalse(text.contains("La chiusa ...."))
    }

    /// Nel dubbio la pagina d'indice resta tutta indice: poche righe sopra, una voce lunga interrotta dal cambio di pagina, le note sotto l'indice.
    func test_paginaDiSoloIndice_restaIntera() {
        XCTAssertNil(indexLines(in: summaries(["Comitato dei mulini riuniti", "Indice"] + entries), textBelow: true))
        XCTAssertNil(indexLines(in: summaries(Array(prose.prefix(3)) + entries), textBelow: true), "senza il titolo dell'indice le righe di sopra possono essere una voce lunga")
        XCTAssertNil(indexLines(in: summaries(["Indice"] + entries + Array(prose.prefix(3))), textBelow: true))
        XCTAssertNil(indexLines(in: summaries(["Indice"] + entries + prose), textBelow: false), "in coda al libro")
    }
}

/// Le righe del libro uguali fra loro, alla stessa altezza su qualche pagina (RecurringContent.swift): sono testo, non testatine.
final class RecurringContentTests: XCTestCase {

    private func line(_ text: String, y: Double, size: Double = 10, x: Double = 60) -> PdfTextLine {
        let b = BBox(x: x, y: y, width: Double(text.count) * size * 0.45, height: size)
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: "#000000", bbox: b)], bbox: b)
    }
    private let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo"]
    /// Una parola diversa per ogni riga: le cifre non basterebbero, perché per i canali di ricorrenza «riga 3» e «riga 7» sono la stessa.
    private func word(_ n: Int) -> String { String(String(n + 1000).map { Character(UnicodeScalar(UInt8(97 + $0.wholeNumberValue! * 2))) }) }
    /// `special`: che cosa mettere, a quale quota, su quali pagine. Il resto sono righe tutte diverse.
    private func read(pages n: Int, _ special: [(text: String, y: Double, pages: Set<Int>)], recognized: Bool? = nil) -> String {
        let pages = (0..<n).map { p -> PdfPageExtraction in
            // Le ultime sei righe sono note, più piccole: con una taglia sola il documento sarebbe una dispensa, dove quei canali non valgono.
            var lines = (0..<45).map { k in line("\(who[(p * 7 + k) % 5]) ripara la ruota \(word(p * 45 + k)) prima dell'alba e poi riposa.", y: 770 - Double(k) * 14, size: k < 39 ? 10 : 7.5) }
            for s in special where s.pages.contains(p) {
                lines.removeAll { abs($0.bbox.y - s.y) < 8 }
                lines.insert(line(s.text, y: s.y), at: lines.firstIndex { $0.bbox.y < s.y } ?? lines.count)
            }
            return PdfPageExtraction(pageIndex: p, width: 595, height: 842, lines: lines, recognized: recognized)
        }
        let text = buildBaseSegments(buildDocumentFromPdf(PdfExtraction(version: 2, pageCount: n, pages: pages), sourceName: "prova.pdf")).map(\.text).joined(separator: " ")
        XCTAssertGreaterThan(times("prima dell'alba", text), n * 40, "le righe di sempre si leggono")
        return text
    }
    private func times(_ s: String, _ t: String) -> Int { t.components(separatedBy: s).count - 1 }

    func test_unaRigaDelLibro_ricorreAllaStessaQuota_siLegge() {
        let formula = "Il consiglio dei mulini autorizza la chiusa come segue"
        XCTAssertEqual(times(formula, read(pages: 20, [(formula, 700, [3, 9, 15])])), 3)
        // Alla prima riga sotto il titolo della pagina: attaccata al testo di sotto, staccata da quello di sopra.
        let intro = read(pages: 20, [(formula, 716, [3, 9, 15]), ("Capitolo della ruota", 760, [3, 9, 15])])
        XCTAssertEqual(times(formula, intro), 3)
    }

    /// Letta da una scansione, la stessa riga resta arredo, com'era: lì le altezze sono stimate, e fra due colonne storte la testatina di un codice
    /// entrava in mezzo a una nota (banco delle scansioni, 29 dicembre 2026).
    func test_suUnaScansione_laRigaCheRicorre_restaArredo() {
        let formula = "Il consiglio dei mulini autorizza la chiusa come segue"
        XCTAssertEqual(times(formula, read(pages: 20, [(formula, 700, [3, 9, 15])], recognized: true)), 0)
    }

    func test_testatinePiediEFiligrane_restanoArredo() {
        let header = "Quaderni della valle dei mulini"
        // In cima e in fondo: il testo sta solo da una parte.
        XCTAssertEqual(times(header, read(pages: 20, [(header, 800, [3, 9, 15])])), 0)
        XCTAssertEqual(times(header, read(pages: 20, [(header, 60, [3, 9, 15])])), 0)
        // In mezzo al testo ma su metà delle pagine: è una scritta della pagina.
        XCTAssertEqual(times(header, read(pages: 20, [(header, 700, Set(0..<12))])), 0)
    }

    /// Il frontespizio coi dati dell'editore, ristampato in ogni tomo, resta com'era.
    func test_ilFrontespizioRistampato_restaFuori() {
        let own: Set<Int> = [2, 8, 14]
        XCTAssertEqual(times("Tre Ponti editore in Borgoverde", read(pages: 20, [("Tre Ponti editore in Borgoverde", 700, own), ("ISBN 9780000000002", 672, own)])), 0)
    }
}
