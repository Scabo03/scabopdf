//
//  PhaseTwoReviewTests.swift
//  ScaboCoreTests
//
//  Le prove della revisione indipendente della fase 2 (giro «arretrati», 28 dicembre 2026): note, parole spezzate, titoli su più righe, numeri di
//  capoverso. Sul codice revisionato erano tutte rosse. Righe inventate, colle misure delle pagine vere dove contano.
//

import XCTest
@testable import ScaboCore

final class PhaseTwoReviewTests: XCTestCase {

    // MARK: attrezzi

    /// Riga di nota: `raised` è il numero in apice; `y` la base della riga; `size` la taglia.
    private func line(_ text: String, raised: String? = nil, raisedSize: Double = 5.5, size: Double = 9, x: Double = 60, y: Double = 100) -> LineSummary {
        let b = BBox(x: x, y: y, width: 300, height: size)
        func span(_ t: String, _ s: Double) -> PdfSpan { PdfSpan(text: t, fontSize: s, bold: false, italic: false, color: "#000000", bbox: b) }
        return summarizeLine(PdfTextLine(spans: (raised.map { [span($0 + " ", raisedSize)] } ?? []) + [span(text, size)], bbox: b))
    }
    private func numbers(_ lines: [LineSummary]) -> [Int?] { splitFootnotes(lines, page: 0).map(\.openingNumber) }
    private let BODY = SemanticCategory.BODY.rawValue, NOTE = SemanticCategory.NOTE.rawValue
    private func seg(_ role: String, _ text: String, _ id: String, page: Int? = nil) -> ContentSegment {
        ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: page)
    }
    private func joinedBody(_ out: [ContentSegment]) -> String { out.filter { $0.role == BODY }.map(\.text).joined(separator: " ") }

    // MARK: A. parole del libro: arresto

    /// «×» (U+00D7) e «÷» (U+00F7) stanno fra U+00C0 e U+00FF: per `endsWithLetterHyphenG` sono lettere, per `isLetter` no.
    func test_A_wholeWords_segnoPerColTrattino_siFerma() {
        XCTAssertEqual(wholeWords([seg(BODY, "3 ×-", "a")]), [])
    }
    func test_A2_daCima_unaCellaColPer_fermaLaLettura() {
        let out = granularizeBody([seg("HEADING_2", "12 ×-", "t"),
                                   seg(BODY, "Il mugnaio ricorda ancora la grande piena che portò via il forno pubbli-", "a"), seg(NOTE, "co della valle.14", "n"),
                                   seg(BODY, "e nessuno lo ha più ricostruito, benché la valle lo chieda ogni anno.", "b")])
        XCTAssertFalse(out.isEmpty)
    }

    // MARK: B. la coda che non è una coda

    /// Una nota corta che comincia con «n.» o «l.» dopo una parola spezzata in «co-», «da-», «ne-»: «co» + «n» fa «con», che c'è in ogni libro.
    func test_B_notaCheComincia_conUnaSigla_nonCompletaLaParola() {
        let elsewhere = seg(BODY, "Il mugnaio parla con la lavandaia del ponte.", "z")
        let head = seg("HEADING_2", "La valle", "t")
        let out = granularizeBody([elsewhere, head, seg(BODY, "Il registro della chiusa grande, scritto ogni anno prima della mietitura, è tenuto dai co-", "a"),
                                   seg(NOTE, "n. 124/2017", "n"), seg(BODY, "adiutori del mugnaio, che lo portano in piazza la domenica.", "b")])
        XCTAssertTrue(joinedBody(out).contains("dai coadiutori del mugnaio"), joinedBody(out))
        XCTAssertTrue(out.contains { $0.role == NOTE && $0.text == "n. 124/2017" }, "la nota è finita nel testo")
    }

    // MARK: C. il numero di una fonte portato via

    func test_C_sigleMinuscole_ilNumeroRestaConLaFonte() {
        for same in [["Lo racconta anche ad famil.", "7.22.", "Il ponte regge."], ["Il custode cita orat.", "31.7.", "Il ponte regge."],
                     ["The miller says more in para.", "4.2.", "Now the bridge holds."]] {
            XCTAssertEqual(joiningParagraphNumbers(same), same)
        }
    }
    /// Da cima: il blocco si chiude su «de orat.» e quello dopo comincia con «3.28.».
    func test_C2_daCima_laCitazioneSpezzataFraDueBlocchi() {
        let start = String(repeating: "Il mugnaio ripara la ruota del vecchio mulino prima dell'alba. ", count: 5)
        let out = granularizeBody([seg(BODY, start + "Lo racconta anche Cic. ad famil. 3.28. " + String(repeating: "Il ponte regge la piena e la chiusa tiene ancora l'acqua. ", count: 3), "a")], target: 400)
        XCTAssertFalse(out.contains { $0.text.hasPrefix("3.28.") }, out.map(\.text).joined(separator: "\n"))
    }

    // MARK: D. un apice finto spegne le note vere

    /// Numeri di nota a taglia piena; una riga comincia per caso con un esponente d'edizione («Il mulino² , 1950» andato a capo).
    func test_D_unEsponenteAInizioRiga_nonSpegneLeNoteVere() {
        let lines = [line("45. Il registro dei mulini, 1931."), line("46. Il quaderno della chiusa e del ponte,"), line(", 1950, 12 ss.", raised: "2"),
                     line("47. La ruota nuova, 1962."), line("48. Il forno della valle, 1970.")]
        XCTAssertEqual(numbers(lines).compactMap { $0 }.filter { $0 > 40 }, [45, 46, 47, 48])
    }

    /// Lo stesso con le taglie vere di una pagina letta da una scansione (v11 p. 6: 7,27 il numero, 7,30 e 7,22 il testo, 9,16 una parola): il rapporto è 0,793, sotto
    /// la soglia di 0,8, e una riga andata a capo su «32 ss.» passa per l'apice che apre le note.
    func test_D2_leTaglieBallerineDiUnaScansione() {
        let b = BBox(x: 60, y: 100, width: 300, height: 9)
        func parts(_ p: [(String, Double)]) -> LineSummary {
            summarizeLine(PdfTextLine(spans: p.map { PdfSpan(text: $0.0, fontSize: $0.1, bold: false, italic: false, color: "#000000", bbox: b) }, bbox: b))
        }
        let lines = [parts([("12. Il registro dei mulini, 1931.", 7.3)]), parts([("13. Il quaderno della chiusa, 1950, p.", 7.3)]),
                     parts([("32 ", 7.27), ("ss.; ", 7.3), ("Verdi, ", 7.22), ("Il ", 9.16), ("ponte della valle.", 7.3)]), parts([("14. La ruota nuova, 1962.", 7.3)])]
        XCTAssertEqual(numbers(lines).compactMap { $0 }.filter { $0 < 20 }, [12, 13, 14])
    }

    // MARK: E. le prime note della pagina

    /// Due note di fila il cui numero il PDF non dà più piccolo, e poi una sì: la prima della pagina non si apre, e si attacca alla nota della pagina prima.
    func test_E_laPrimaNotaDellaPagina_siApre() {
        XCTAssertEqual(numbers([line("45 Il registro dei mulini, 1931."), line("46 Il quaderno della chiusa."), line("La ruota nuova.", raised: "47")]), [45, 46, 47])
    }
    /// Tutti i numeri sono apici a 7,5 su 9 (0,83: sopra la soglia); una sola riga ha un titolo a 9,6 (0,78: sotto). Bastano a far perdere le prime due.
    func test_E3_unaRigaSolaSottoLaSoglia() {
        let b = BBox(x: 60, y: 100, width: 300, height: 9)
        func parts(_ n: String, _ size: Double) -> LineSummary {
            summarizeLine(PdfTextLine(spans: [("\(n) ", 7.5), ("Il quaderno della chiusa, 1950.", size)].map { PdfSpan(text: $0.0, fontSize: $0.1, bold: false, italic: false, color: "#000000", bbox: b) }, bbox: b))
        }
        XCTAssertEqual(numbers([parts("12", 9), parts("13", 9), parts("14", 9), parts("15", 9.6), parts("16", 9)]), Array(12...16))
    }
    /// Un buco nella fila (il numero 13 il PDF l'ha perso): la 14 a taglia piena sparisce dentro la 12.
    func test_E2_unBucoNellaFila() {
        XCTAssertEqual(numbers([line("La ruota.", raised: "12"), line("14 Il ponte fu rifatto dopo la piena."), line("La chiusa.", raised: "16")]), [12, 14, 16])
    }

    // MARK: F. la riga che non sta sotto a quella prima

    /// v39 p. 38: PDFKit dà il seguito della nota 99 prima della nota 99. Sta più in basso di lei, e invece va alla 98.
    func test_F_ilSeguitoFuoriPosto_nonVaAllaNotaSbagliata() {
        let lines = [line("Il quaderno della chiusa, 1997, p. 85.", raised: "97", x: 71, y: 115.5), line("Ibidem.", raised: "98", x: 71, y: 101.3),
                     line("91 e p. 115.", x: 57, y: 76), line("Cfr. Il registro dei mulini della valle, 1975, p.", raised: "99", x: 71, y: 87.1)]
        XCTAssertFalse(splitFootnotes(lines, page: 0).contains { $0.text.contains("Ibidem. 91 e p. 115.") }, splitFootnotes(lines, page: 0).map(\.text).joined(separator: " | "))
    }
    /// v23 p. 65: la segnatura del foglio di stampa («3.», 7 punti, sotto il numero di pagina) diventa la fine della citazione dell'ultima nota.
    func test_F2_laSegnaturaDelFoglio_nonEntraNellaNota() {
        let lines = [line("Il quaderno della chiusa 1.29 e Reg. mul. 3.3.", raised: "107", y: 151.8), line("3.", size: 7, y: 104)]
        XCTAssertFalse(splitFootnotes(lines, page: 0).contains { $0.text.hasSuffix("3.3. 3.") }, splitFootnotes(lines, page: 0).map(\.text).joined(separator: " | "))
    }

    // MARK: G. titoli finti e titoli fusi

    private let W = 600.0, H = 800.0
    private func tl(_ text: String, x: Double = 50, t: Double, size: Double = 12) -> PdfTextLine {
        let w = Double(text.count) * size * 0.45
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: "#000000", bbox: BBox(x: x, y: H - t, width: w, height: size))],
                           bbox: BBox(x: x, y: H - t, width: w, height: size))
    }
    private func filler(_ page: Int, from t: Double = 100, count: Int = 24) -> [PdfTextLine] {
        (0..<count).map { k in
            var l = tl("Il mugnaio \(["ripara", "guarda", "pulisce", "chiude", "apre"][(k + page) % 5]) la ruota numero \(page * 100 + k) del vecchio mulino prima dell'alba, poi riposa a lungo", t: t + Double(k) * 15)
            if k % 5 == 4 { for i in l.spans.indices { l.spans[i].italic = true } }
            return l
        }
    }
    private func headings(_ pages: [[PdfTextLine]]) -> [String] {
        let ex = PdfExtraction(version: 2, pageCount: pages.count, pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: W, height: H, lines: $0.element) })
        let d = bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: "prova.pdf"), ex).document
        return d.structure.filter { [.HEADING_1, .HEADING_2, .HEADING_3, .HEADING_4].contains($0.type) }.compactMap(\.text)
    }

    /// Clausole di contratto, o le regole di un mulino: due righe ciascuna, numero a due livelli, punto in fondo, staccate fra loro.
    func test_G_clausoleNumerateDiDueRighe_nonSonoTitoli() {
        let clauses = [("4.1. Il mugnaio consegna la farina entro trenta giorni dalla mietitura, salvo che la piena abbia", "portato via il ponte della valle."),
                       ("4.2. Chi ritira la farina paga al mugnaio il prezzo del registro, ma può chiedere uno sconto se la", "ruota è rimasta ferma."),
                       ("4.3. La chiusa resta aperta di notte, e nessuno può chiuderla senza il permesso scritto lasciato dal", "custode del canale.")]
        var t = 215.0
        var lines = filler(0, count: 7)
        for (a, b) in clauses { lines += [tl(a, t: t), tl(b, t: t + 15)]; t += 40 }
        lines += filler(9, from: t, count: 12)
        XCTAssertEqual(headings([lines, filler(20), filler(21)]), [])
    }

    /// Un elenco numerato di frasi di due righe senza il punto in fondo (le raccomandazioni di un rapporto).
    func test_G2_vociDiElencoDiDueRighe_nonSonoTitoli() {
        let items = [("1. Rifare la ruota del vecchio mulino prima che la piena di primavera la porti via insieme al ponte", "e alla chiusa piccola"),
                     ("2. Contare ogni domenica i sacchi di farina lasciati nel cortile dalla lavandaia e dal custode del", "canale vecchio"),
                     ("3. Tenere aperta la strada della valle anche d'inverno, quando la neve arriva fino alle finestre del", "forno di sotto")]
        var t = 215.0
        var lines = filler(0, count: 7)
        for (a, b) in items { lines += [tl(a, t: t), tl(b, t: t + 15)]; t += 40 }
        lines += filler(9, from: t, count: 12)
        XCTAssertEqual(headings([lines, filler(20), filler(21)]), [])
    }

    private func hl(_ text: String, x0: Double, x1: Double, yTop: Double) -> LineSummary {
        LineSummary(text: text, fontSize: 13.6, bold: true, italic: false, color: "#000000", x0: x0, x1: x1, yTop: yTop, yBottom: yTop - 18, width: x1 - x0, height: 18, spans: [])
    }
    /// Il bordo lo dice la riga più lunga del testo: su una pagina con tre righe corte (versi, una firma, un'epigrafe) ogni titolo «riempie» la riga.
    func test_H_dueTitoliDiversi_conPocoTestoStretto_restanoDue() {
        let a = hl("IL MULINO DELLA VALLE", x0: 60, x1: 260, yTop: 700), b = hl("Una storia di acqua e di farina", x0: 60, x1: 300, yTop: 674)   // 26/18 = 1,44
        let verse = (0..<3).map { k in LineSummary(text: "Gira la ruota piano", fontSize: 11, bold: false, italic: false, color: "#000000", x0: 60, x1: 180, yTop: 400 - Double(k) * 14,
                                                   yBottom: 389 - Double(k) * 14, width: 120, height: 11, spans: []) }
        let prof = Profile(bodySize: 11, bodyColor: "#000000", isRivistaDpc: false)
        let out = consolidateAdjacentHeadings([.heading(a, level: 2), .heading(b, level: 2), .run(.body, verse)], prof)
        XCTAssertEqual(out.filter { if case .heading = $0 { return true } else { return false } }.count, 2)
    }

    /// Le misure vere di v27 p. 295: un titolo di capitolo di tre righe (passo 22,8, righe alte 21) e, a 31,4 punti, un altro titolo con lo stesso carattere e lo stesso
    /// margine. Là l'altro titolo è «Sezione A», e lo salva solo la parola chiave: con un titolo qualunque i due si fondono.
    func test_H2_ilTitoloSottoIlTitoloDelCapitolo_restaSuo() {
        func t(_ s: String, _ y: Double, _ w: Double) -> LineSummary {
            LineSummary(text: s, fontSize: 19, bold: true, italic: false, color: "#000000", x0: 34, x1: 34 + w, yTop: y + 21, yBottom: y, width: w, height: 21, spans: [])
        }
        let text = (0..<3).map { k in LineSummary(text: "Il mugnaio ripara la ruota del vecchio mulino prima dell'alba e poi riposa a lungo", fontSize: 9, bold: false, italic: false, color: "#000000",
                                                  x0: 34, x1: 416.7, yTop: 385 - Double(k) * 10, yBottom: 374.8 - Double(k) * 10, width: 382.7, height: 10.5, spans: []) }
        let prof = Profile(bodySize: 9, bodyColor: "#000000", isRivistaDpc: false)
        let out = consolidateAdjacentHeadings([.heading(t("I MULINI NUOVI E LE FATICHE", 515.3, 343), level: 1), .heading(t("DELLA VALLE: DALLE CHIUSE DI LEGNO", 492.5, 379.7), level: 1),
                                               .heading(t("AL LAVORO DELLA MACINA ELETTRICA", 469.7, 379.2), level: 1), .heading(t("Profili generali", 438.3, 120), level: 1), .run(.body, text)], prof)
        XCTAssertEqual(out.compactMap { if case let .heading(sm, _) = $0 { return sm.text } else { return nil } },
                       ["I MULINI NUOVI E LE FATICHE DELLA VALLE: DALLE CHIUSE DI LEGNO AL LAVORO DELLA MACINA ELETTRICA", "Profili generali"])
    }

    // MARK: I. la pagina del capoverso

    /// Il numero e il testo divisi da due spazi: la frase composta non si ritrova nel testo e il blocco prende la pagina di prima.
    func test_I_dueSpaziDopoIlNumero_laPaginaRestaGiusta() {
        let first = String(repeating: "Il mugnaio ripara la ruota del vecchio mulino prima dell'alba. ", count: 6)
        let out = granularizeBody([seg(BODY, first, "a", page: 10), seg(BODY, "3.4.  La chiusa regge la piena, e la valle resta asciutta fino a primavera.", "b", page: 11)], target: 400)
        XCTAssertEqual(out.first { $0.text.contains("La chiusa regge") }?.sourcePage, 11, out.map { "\($0.sourcePage ?? -1) \($0.text.prefix(30))" }.joined(separator: " | "))
    }
}
