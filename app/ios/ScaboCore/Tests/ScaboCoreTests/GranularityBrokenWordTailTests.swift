//
//  GranularityBrokenWordTailTests.swift
//  ScaboCoreTests
//
//  Mattone 3 — la CODA di una parola spezzata col trattino di fine riga, finita
//  incollata al numero di richiamo e classificata NOTE dal classificatore size-only
//  ("…più ecce-" / NOTE "zionali.14" / "Si parla…"). Il run de-sillaba la coda nella
//  parola e rimuove il SOLO numero di richiamo (la nota vera resta letta a fondo
//  pagina); il frammento-NOTE spurio sparisce. Con le guardie del PALETTO: la regola
//  scatta solo sul pattern coda-spezzata-+-numero e non tocca nessun altro richiamo.
//

import XCTest
@testable import ScaboCore

final class GranularityBrokenWordTailTests: XCTestCase {

    private func seg(_ role: String, _ text: String, _ id: String) -> ContentSegment {
        ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "")
    }
    private let BODY = SemanticCategory.BODY.rawValue
    private let NOTE = SemanticCategory.NOTE.rawValue

    private func joinedBody(_ out: [ContentSegment]) -> String {
        out.filter { $0.role == BODY }.map { $0.text }.joined(separator: " ")
    }

    // MARK: - Caso canonico (riproduce gli 8 casi reali di v34)

    func test_brokenWordTail_fusedAndMarkerRemoved() {
        let out = granularizeBody([
            seg(BODY, "I mercanti tendono a lodare le merci più rare, più ecce-", "a"),
            seg(NOTE, "zionali.14", "n"),
            seg(BODY, "Si parla di “merce povera” riferendosi a una certa merce di paese.", "b"),
        ])
        let body = joinedBody(out)
        XCTAssertTrue(body.contains("più eccezionali."), "parola ricucita: \(body)")
        XCTAssertFalse(body.contains("ecce-"), "trattino assorbito")
        XCTAssertFalse(body.contains("zionali.14"), "frammento NON resta nel corpo")
        XCTAssertFalse(body.contains("14"), "numero di richiamo rimosso dalla coda")
        XCTAssertFalse(out.contains { $0.role == NOTE }, "il frammento-NOTE spurio è sparito")
        XCTAssertTrue(body.contains("eccezionali. Si parla"), "la frase prosegue nello stesso flusso")
    }

    func test_brokenWordTail_multiWordTail() {
        // "confronta-" + "no nel processo" → "confrontano nel processo"; marker 65 rimosso.
        let out = granularizeBody([
            seg(BODY, "Il racconto della fiera dà voce ai mugnai del borgo, che si confronta-", "a"),
            seg(NOTE, "no nel processo.65", "n"),
            seg(BODY, "In una gara fra mercanti le offerte si rincorrono ogni giorno.", "b"),
        ])
        let body = joinedBody(out)
        XCTAssertTrue(body.contains("si confrontano nel processo."), "coda multi-parola ricucita: \(body)")
        XCTAssertFalse(body.contains("65"), "numero di richiamo rimosso")
        XCTAssertFalse(out.contains { $0.role == NOTE })
    }

    // MARK: - PALETTO: nessun altro richiamo toccato

    func test_paletto_inlineMarkerInBodyUntouched() {
        // Un richiamo "(14)" dentro una FRASE NORMALE (nodo BODY) NON è un frammento
        // trattenuto: resta intatto e leggibile. La regola non lo raggiunge mai.
        let out = granularizeBody([
            seg(BODY, "La dottrina prevalente (14) ritiene che la regola si applichi sempre nei processi.", "a"),
        ])
        let body = joinedBody(out)
        XCTAssertTrue(body.contains("(14)"), "il richiamo in frase normale resta: \(body)")
    }

    func test_paletto_realFootnoteStartingWithNumber_notFused() {
        // Nota VERA (inizia col proprio numero "14. …"): mai ricucita, mai privata del
        // numero — è apparato, non coda di parola. Resta letta (ri-emessa dopo, mattone 2).
        let out = granularizeBody([
            seg(BODY, "Il racconto d’appendice narra vicende di paese in forma popola-", "a"),
            seg(NOTE, "14. D. Rovereti, “Più lungo che bello questo raccolto”, in Gazzetta, 1951.", "n"),
            seg(BODY, "Pratiche come la fiera del grano danno risalto alla piazza del paese.", "b"),
        ])
        XCTAssertTrue(out.contains { $0.role == NOTE && ($0.text).hasPrefix("14.") },
                      "la nota vera resta, col suo numero")
        XCTAssertTrue(joinedBody(out).contains("popola-") == false
                      || joinedBody(out).contains("14.") == false,
                      "il numero della nota vera non finisce nel corpo")
    }

    func test_paletto_longNoteWithLowercaseStart_isBrick2NotFragment() {
        // Forma del caso reale #414 (testo inventato): "comu-" / nota lunga che inizia minuscola ("logia dei mulini…") /
        // "nicazione…" (continuazione minuscola). La parola si completa nel BODY DOPO la
        // nota (mattone 2), NON nella nota: niente ricucitura-frammento, nota preservata.
        let longNote = "logia dei mulini è il mestiere del mugnaio che macina il grano "
            + "davanti alla piazza del paese. 21. Archivio comunale, 2019, p. 59."
        let out = granularizeBody([
            seg(BODY, "I mugnai del paese hanno curato le relazioni con i mezzi di comu-", "a"),
            seg(NOTE, longNote, "n"),
            seg(BODY, "nicazione e soprattutto di dialogo con i clienti.", "b"),
        ])
        let body = joinedBody(out)
        XCTAssertTrue(body.contains("mezzi di comunicazione"), "parola completata dal BODY dopo la nota: \(body)")
        XCTAssertTrue(out.contains { $0.role == NOTE && $0.text == longNote }, "la nota lunga è preservata")
    }

    // MARK: - Nota lunga PIAZZATA fra corpo-trattino e frammento (multi-trattenuto)

    func test_placedNoteBetween_fragmentStillFused_realNoteKept() {
        // bindAndPlaceNotes può inserire una nota lunga piazzata FRA "preoccu-" e la coda
        // "pazione.19". L'apparato trattenuto ha 2 elementi: si fonde SOLO il frammento, la
        // nota vera resta (ri-emessa dopo). È il caso che falliva con la guardia count==1.
        let placed = "211. A. Tizio, Un titolo lungo di nota differita, Editore, Città 2009, p. 211."
        let out = granularizeBody([
            seg(BODY, "Il mugnaio lavorerebbe meglio, a suo dire, se non avesse alcuna preoccu-", "a"),
            seg(NOTE, placed, "p"),
            seg(NOTE, "pazione.19", "n"),
            seg(BODY, "Pratiche come la fiera del grano danno risalto alla festa del paese.", "b"),
        ])
        let body = joinedBody(out)
        XCTAssertTrue(body.contains("alcuna preoccupazione."), "frammento fuso anche con nota in mezzo: \(body)")
        XCTAssertFalse(body.contains("pazione.19"))
        XCTAssertTrue(out.contains { $0.role == NOTE && $0.text == placed }, "la nota vera piazzata NON è persa")
        XCTAssertFalse(out.contains { $0.role == NOTE && $0.text.contains("pazione") }, "il frammento spurio è sparito")
    }

    // MARK: - Guardie del frammento (helper diretti)

    func test_guard_tooLongTail_notFragment() {
        let seg1 = seg(NOTE, "zione una lunghissima coda che è chiaramente prosa vera e non un troncone.14", "n")
        XCTAssertNil(brokenWordTailCompletion(seg1))
    }

    func test_guard_noTrailingMarker_notFragment() {
        // coda senza numero di richiamo finale → non è il pattern (la prende il mattone 2).
        XCTAssertNil(brokenWordTailCompletion(seg(NOTE, "zionali", "n")))
    }

    func test_guard_openDoesNotEndWithHyphen_notFragment() {
        let held = [seg(NOTE, "zionali.14", "n")]
        XCTAssertNil(wordTailFragmentInHeld(held, openRunLast: "una frase che finisce con virgola,")?.completion)
    }

    func test_guard_uppercaseStart_notFragment() {
        // inizia maiuscola → non completa una parola (è una nota/frase) → nil.
        XCTAssertNil(brokenWordTailCompletion(seg(NOTE, "Zionali.14", "n")))
    }

    func test_inHeld_findsFragmentAmongRealNotes_keepsContext() {
        // [nota vera, frammento]: trova il frammento (indice 1), la nota vera resta.
        let held = [seg(NOTE, "12. A. Autore, Opera, 2010, p. 12.", "r"), seg(NOTE, "zionali.14", "f")]
        let r = wordTailFragmentInHeld(held, openRunLast: "più ecce-")
        XCTAssertEqual(r?.index, 1)
        XCTAssertEqual(r?.completion, "zionali.")
    }

    func test_completion_keepsSentencePeriodDropsOnlyNumber() {
        let c = brokenWordTailCompletion(seg(NOTE, "na coscienza.30", "n"))
        XCTAssertEqual(c, "na coscienza.", "tiene il punto di frase, toglie il solo numero")
    }

    /// Se il numero in fondo può essere del testo, la coda si ricuce con tutte le sue cifre (23 dicembre 2026).
    func test_completion_keepsNumbersThatMayBelongToTheText() {
        for tail in ["na del 199147", "ruota, 3506", "cino, 318", "cini, 2424n. 5", "sacchi 313-4", "tivo art. 102", "no a p. 31",
                     "vile, comma 3", "vile, articolo 12", "vile, § 5", "to della legge 24", "vile, co. 2", "to, tit. 4", "to alla nota 5"] {
            XCTAssertEqual(brokenWordTailCompletion(seg(NOTE, tail, "n")), tail, tail)
        }
        XCTAssertEqual(brokenWordTailCompletion(seg(NOTE, "cini e ruote”.31", "n")), "cini e ruote”.")
        let out = granularizeBody([
            seg(BODY, "Il mugnaio ricorda ancora la grande piena che portò via la maci-", "a"),
            seg(NOTE, "na del 199147", "n"),
            seg(BODY, "La ruota nuova fu montata dopo la mietitura.", "b"),
        ])
        XCTAssertTrue(joinedBody(out).contains("la macina del 199147 La ruota"), joinedBody(out))
        XCTAssertFalse(out.contains { $0.role == NOTE })
    }

    /// Che cosa c'è prima del numero si decide sulla parola intera; una sigla come «c.c.» non è un'abbreviazione che aspetta un numero, e a una
    /// parola intera («legge», «comma») il numero attaccato o fra parentesi è un richiamo (23 dicembre 2026).
    func test_completion_theWordBeforeTheNumberIsTheWholeOne() {
        for (open, tail, attesa) in [("lo dice il pubbli-", "co.14", "co."), ("il mulino stori-", "co. 14", "co."),
                                     ("secondo la disposi-", "zione del c.c.14", "zione del c.c."), ("per la viola-", "zione del c.p.14", "zione del c.p."),
                                     ("secondo la disposi-", "zione del c. p. c.14", "zione del c. p. c."), ("nel se-", "colo a. C.14", "colo a. C."),
                                     ("la socie-", "tà s.n.c.14", "tà s.n.c."), ("nel secolo secon-", "do a.C.14", "do a.C."),
                                     ("è ciò che de-", "nota14", "nota"), ("come dispone la leg-", "ge14", "ge"), ("il quarto com-", "ma14", "ma"),
                                     ("la regola è già no-", "ta (14)", "ta"), ("secondo la disposi-", "zione della legge14", "zione della legge"),
                                     ("secondo la disposi-", "zione della l.n. 241", "zione della l.n. 241"), ("la rego-", "la dell'art.12", "la dell'art.12"),
                                     ("secondo l'opi-", "nione, cit.p.31", "nione, cit.p.31"), ("come vuole la leg-", "ge n. 241", "ge n. 241"),
                                     ("si veda al para-", "grafo 5", "grafo 5"), ("si veda al para-", "grafo5", "grafo"),
                                     ("come vuole l'arti-", "colo 12", "colo 12"), ("e il quarto com-", "ma 3", "ma 3"),
                                     ("secondo la rego-", "la dell'art. 12", "la dell'art. 12"), ("la rego-", "la (art. 12", "la (art. 12")] {
            XCTAssertEqual(wordTailFragmentInHeld([seg(NOTE, tail, "n")], openRunLast: open)?.completion, attesa, "\(open) \(tail)")
        }
        let out = granularizeBody([
            seg(BODY, "Il mugnaio ricorda ancora la grande piena che portò via il forno pubbli-", "a"),
            seg(NOTE, "co.14", "n"),
            seg(BODY, "La ruota nuova fu montata dopo la mietitura.", "b"),
        ])
        XCTAssertTrue(joinedBody(out).contains("il forno pubblico. La ruota"), joinedBody(out))
    }

    /// La coda col richiamo e poi un capoverso in minuscolo: la parola la completa la coda, se il libro altrove dice così (28 dicembre 2026).
    func test_codaTrattenuta_eCapoversoInMinuscolo() {
        let open = seg(BODY, "Il mugnaio ricorda ancora la grande piena che portò via il forno pubbli-", "a"), tail = seg(NOTE, "co della valle.14", "n")
        let next = seg(BODY, "e nessuno lo ha più ricostruito, benché la valle lo chieda ogni anno.", "b")
        let elsewhere = seg(SemanticCategory.HEADING_2.rawValue, "Il forno pubblico", "t")
        let out = granularizeBody([elsewhere, open, tail, next])
        XCTAssertTrue(joinedBody(out).contains("il forno pubblico della valle. e nessuno"), joinedBody(out))
        XCTAssertFalse(out.contains { $0.role == NOTE })
        // Senza la prova del libro vale la regola di sempre, e la coda resta una nota: nessuna lettera persa.
        let unproven = granularizeBody([open, tail, next])
        XCTAssertTrue(joinedBody(unproven).contains("forno pubblie nessuno"), joinedBody(unproven))
        XCTAssertTrue(unproven.contains { $0.role == NOTE && $0.text == "co della valle.14" })
        // E se è il capoverso a completarla, la nota in mezzo non c'entra.
        let real = granularizeBody([elsewhere, seg(BODY, "Il mugnaio ricorda ancora la grande piena che portò via il forno pubbli-", "a"), seg(NOTE, "ivi, p. 23", "n"),
                                    seg(BODY, "co, e nessuno lo ha più ricostruito in quel punto della riva.", "b")])
        XCTAssertTrue(joinedBody(real).contains("il forno pubblico, e nessuno"), joinedBody(real))
        XCTAssertTrue(real.contains { $0.role == NOTE && $0.text == "ivi, p. 23" })
    }

    /// «ex-» a fine riga non è mezza parola: il trattino resta, e il numero dell'articolo anche (28 dicembre 2026).
    func test_exColSuoTrattino() {
        XCTAssertEqual(joinLines(["lo disse l'ex-", "ministro dei mulini, nel com-", "plesso"]), "lo disse l'ex-ministro dei mulini, nel complesso")
        XCTAssertEqual(joinLines(["la chiusa del compl-", "ex-", "novo"]), "la chiusa del complexnovo", "«ex» dentro una parola non conta")
        XCTAssertEqual(joinLines(["le leggi ex-", "trapenali e l'ex-", "pediente"]), "le leggi extrapenali e l'expediente", "di solito è mezza parola")
        let out = granularizeBody([seg(BODY, "La domanda si presenta al comitato della valle, entro sessanta giorni, ex-", "a"), seg(NOTE, "art. 12", "n"),
                                   seg(BODY, "Il comitato risponde prima della mietitura.", "b")])
        XCTAssertTrue(joinedBody(out).contains("ex-art. 12 Il comitato"), joinedBody(out))
        let call = granularizeBody([seg(BODY, "La domanda la presentò al comitato della valle il vecchio mugnaio, ex-", "a"), seg(NOTE, "presidente.14", "n"),
                                    seg(BODY, "Il comitato rispose prima della mietitura.", "b")])
        XCTAssertTrue(joinedBody(call).contains("ex-presidente. Il comitato"), joinedBody(call))
        // Le posizioni dei richiami seguono lo stesso testo.
        func line(_ t: String) -> LineSummary {
            let b = BBox(x: 0, y: 0, width: 100, height: 10)
            return summarizeLine(PdfTextLine(spans: [PdfSpan(text: t, fontSize: 10, bold: false, italic: false, color: "#000000", bbox: b)], bbox: b))
        }
        XCTAssertEqual(joinedLineStarts([line("lo disse l'ex-"), line("ministro, nel com-"), line("plesso")]), [0, 14, 31])
    }

    func test_firstAlphaIsLower() {
        XCTAssertTrue(firstAlphaIsLower("zionali.14"))
        XCTAssertTrue(firstAlphaIsLower("  no nel processo.65"))
        XCTAssertFalse(firstAlphaIsLower("14. Autore"))
        XCTAssertFalse(firstAlphaIsLower("Zionali"))
        XCTAssertFalse(firstAlphaIsLower("123"))
    }
}
