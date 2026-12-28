//
//  HeadingFusionTests.swift
//  ScaboCoreTests
//
//  Fusione posizionale dei titoli spezzati su più righe (`consolidateAdjacentHeadings`).
//  Il segnale è POSIZIONE + STILE, non il testo. Regola d'oro: mai fondere due titoli distinti
//  (perderebbe un punto di navigazione) → precisione > recupero, nel dubbio non fondere.
//

import XCTest
@testable import ScaboCore

final class HeadingFusionTests: XCTestCase {

    /// Riga di heading con geometria esplicita (yTop; altezza riga 18; centrata su x0..x1).
    private func hl(_ text: String, size: Double = 13.6, bold: Bool = true, italic: Bool = false,
                    color: String = "#000000", x0: Double = 120, x1: Double = 360,
                    yTop: Double, lineH: Double = 18) -> LineSummary {
        LineSummary(text: text, fontSize: size, bold: bold, italic: italic, color: color,
                    x0: x0, x1: x1, yTop: yTop, yBottom: yTop - lineH,
                    width: x1 - x0, height: lineH, spans: [])
    }
    private func prof(rivista: Bool = false) -> Profile {
        Profile(bodySize: 11, bodyColor: "#000000", isRivistaDpc: rivista)
    }
    private func fuse(_ items: [GenItem], rivista: Bool = false) -> [GenItem] {
        consolidateAdjacentHeadings(items, prof(rivista: rivista))
    }
    private func headingTexts(_ items: [GenItem]) -> [String] {
        items.compactMap { if case let .heading(sm, _) = $0 { return sm.text } else { return nil } }
    }

    // MARK: - predicato geometrico (positivi/negativi)

    // MARK: - rientro sporgente e parola spezzata (i due modi aggiunti per v14)

    /// Rientro sporgente: il numero del paragrafo sporge a sinistra, la continuazione rientra di un
    /// filo. Né il margine sinistro né il centro tornano (la riga 2 è molto più corta), ma è la
    /// stessa riga andata a capo. Geometria misurata sul volume: rientro costante di 14,2pt.
    func test_shouldFuse_hangingIndentContinuation() {
        let a = hl("2. Doveri informativi del mugnaio, regole di macinazione e regole",
                   x0: 65, x1: 400, yTop: 300)
        let b = hl("di validità", x0: 79.2, x1: 140, yTop: 285)
        XCTAssertTrue(headingsShouldFuse(a, b), "rientro di 14,2pt = continuazione")
    }

    /// Il tetto del rientro è stretto: oltre, non è più una continuazione.
    func test_shouldNotFuse_indentTooLarge() {
        let a = hl("2. Doveri informativi del mugnaio, regole di macinazione e regole",
                   x0: 65, x1: 400, yTop: 300)
        let b = hl("di validità", x0: 130, x1: 190, yTop: 285)
        XCTAssertFalse(headingsShouldFuse(a, b), "rientro di 65pt: altro livello, non continuazione")
    }

    /// Rientro a SINISTRA (la riga 2 sporge oltre la riga 1): non è il rientro di continuazione.
    func test_shouldNotFuse_outdentToTheLeft() {
        let a = hl("Un titolo qualsiasi che prosegue", x0: 120, x1: 400, yTop: 300)
        let b = hl("una riga sotto ma sporgente", x0: 100, x1: 260, yTop: 285)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }

    /// Parola spezzata dal trattino di fine riga: segnale più forte di qualunque geometria — una
    /// parola tagliata a metà non può aprire un titolo distinto. Vale anche fuori allineamento.
    func test_shouldFuse_wordSplitByHyphen_evenWhenMisaligned() {
        let a = hl("5. Lacune informative e nullità delle de-", x0: 51, x1: 400, yTop: 300)
        let b = hl("libere assembleari", x0: 107.7, x1: 200, yTop: 285)
        XCTAssertTrue(headingsShouldFuse(a, b))
    }

    /// …ma solo se la riga 2 riprende in MINUSCOLO: un trattino seguito da maiuscola è un trattino
    /// vero (composto, incidentale), non una sillabazione.
    func test_shouldNotFuse_hyphenFollowedByUppercase() {
        let a = hl("Il diritto pubblico-", x0: 51, x1: 400, yTop: 300)
        let b = hl("Introduzione al corso", x0: 107.7, x1: 250, yTop: 285)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }

    /// Le altre guardie restano sovrane anche per i due modi nuovi: una riga 2 che apre un nuovo
    /// item non si fonde nemmeno se rientrata.
    func test_shouldNotFuse_hangingIndentButLine2OpensNewItem() {
        let a = hl("1. L’offerta dei servizi di macinazione", x0: 65, x1: 400, yTop: 300)
        let b = hl("2. Doveri informativi del mugnaio", x0: 79.2, x1: 380, yTop: 285)
        XCTAssertFalse(headingsShouldFuse(a, b), "la riga 2 è un titolo distinto numerato")
    }

    /// E la riga 1 che chiude con punto forte non si fonde nemmeno col rientro: è la guardia che
    /// tiene separati due titoli distinti, e resta intatta (caso archiviato del volume v14).
    func test_shouldNotFuse_hangingIndentButLine1Terminates() {
        let a = hl("5. La crisi del modello della razionalità del mugnaio informato.",
                   x0: 65, x1: 400, yTop: 300)
        let b = hl("Dissonanze stagionali e attività quotidiana del mugnaio",
                   x0: 79.2, x1: 380, yTop: 285)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }

    /// Il testo fuso è de-sillabato: nessuna parola resta spezzata nella navigazione.
    func test_fusedText_isDehyphenated() {
        let items: [GenItem] = [
            .heading(hl("2. Informazione al consorzio. Chiarezza infor-", x0: 65, x1: 400, yTop: 300),
                     level: 3),
            .heading(hl("mativa e chiarezza contabile", x0: 79.2, x1: 250, yTop: 285), level: 3),
        ]
        XCTAssertEqual(headingTexts(fuse(items)),
                       ["2. Informazione al consorzio. Chiarezza informativa e chiarezza contabile"])
    }


    /// Interlinea un poco più larga: è lo stesso titolo solo se a capo si doveva andare per forza, cioè se la parola dopo sarebbe uscita dal testo (28 dicembre 2026).
    func test_interlineaLarga_soloSeLACapoEraObbligato() {
        let a = hl("Il registro delle chiuse e dei mulini della valle: il rapporto", x0: 62, x1: 520, yTop: 300), b = hl("finale", x0: 62, x1: 95, yTop: 275)
        XCTAssertEqual((a.yTop - b.yTop) / (a.yTop - a.yBottom), 25.0 / 18.0, accuracy: 0.01)
        XCTAssertFalse(headingsShouldFuse(a, b), "senza il bordo del testo vale la misura di sempre")
        XCTAssertTrue(headingsShouldFuse(a, b, columnRight: 531))
        XCTAssertFalse(headingsShouldFuse(a, b, columnRight: 700), "la parola ci stava: è un altro titolo")
        XCTAssertFalse(headingsShouldFuse(a, hl("finale", x0: 62, x1: 95, yTop: 268), columnRight: 531), "troppo lontana")
        // Una pagina di soli titoli, uno sotto l'altro, non ha un bordo: restano divisi.
        XCTAssertEqual(headingTexts(fuse([.heading(a, level: 4), .heading(b, level: 4)])).count, 2)
        let body = (0..<3).map { hl("Il mugnaio ripara la ruota numero \($0) prima dell'alba e poi riposa", x0: 62, x1: 531, yTop: 200 - Double($0) * 18) }
        XCTAssertEqual(headingTexts(fuse([.heading(a, level: 4), .heading(b, level: 4), .run(.body, body)])), ["Il registro delle chiuse e dei mulini della valle: il rapporto finale"])
    }

    func test_shouldFuse_genuineWrap_centered() {
        // due righe di UN titolo centrato, interlinea singola (baseline-delta ≈ una riga)
        let a = hl("LE RADICI DEL NOSTRO SISTEMA", yTop: 501)
        let b = hl("DI BONIFICA IDRAULICA", yTop: 486)   // baseline-delta 15 / lineH 18 = 0.83
        XCTAssertTrue(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_line2StartsWithDigit_tocPageNumber() {
        // riga-2 inizia con un numero di pagina (voce d'indice) → mai una continuazione
        let a = hl("Le riunioni separate e le riunioni speciali", yTop: 501)
        let b = hl("463 15. Il custode delle chiuse", yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_line2StartsWithItemMarker() {
        let a = hl("La prima sezione del capitolo", yTop: 501)
        let b = hl("2. La seconda sezione", yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_line1EndsWithTerminalPunct() {
        let a = hl("Un titolo che finisce con un punto.", yTop: 501)
        let b = hl("Un altro titolo distinto", yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_verticalGapTooLarge() {
        // salto di paragrafo/titolo (baseline-delta ≈ 2 righe) → non è un andare a capo
        let a = hl("PRIMO TITOLO DISTINTO", yTop: 501)
        let b = hl("SECONDO TITOLO DISTINTO", yTop: 465)   // delta 36 / 18 = 2.0
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_differentSize() {
        let a = hl("Titolo grande", size: 16, yTop: 501)
        let b = hl("continuazione piccola", size: 11, yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_differentStyle() {
        let a = hl("Titolo in tondo", bold: true, yTop: 501)
        let b = hl("continuazione in corsivo", bold: false, italic: true, yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_dottedLeader_indexEntry() {
        let a = hl("Voce d’indice con leader . . . . . . . 42", yTop: 501)
        let b = hl("Un’altra voce d’indice", yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }
    func test_shouldNotFuse_combinedTooLong() {
        let long = String(repeating: "parola ", count: 30)
        XCTAssertFalse(headingsShouldFuse(hl(long, yTop: 501), hl(long, yTop: 486)))
    }
    func test_shouldNotFuse_misalignedNotCentered() {
        // stesso corpo/stile/interlinea ma né stesso x0 né stesso centro → non è un titolo unico
        let a = hl("Testo a sinistra", x0: 60, x1: 200, yTop: 501)
        let b = hl("Testo molto spostato a destra", x0: 300, x1: 460, yTop: 486)
        XCTAssertFalse(headingsShouldFuse(a, b))
    }

    // MARK: - consolidamento sul flusso di item

    func test_consolidate_twoLineTitle_fusedWithSpace() {
        let out = fuse([
            .heading(hl("LE RADICI DEL NOSTRO SISTEMA", yTop: 501), level: 3),
            .heading(hl("DI BONIFICA IDRAULICA", yTop: 486), level: 3)])
        XCTAssertEqual(headingTexts(out), ["LE RADICI DEL NOSTRO SISTEMA DI BONIFICA IDRAULICA"])
    }
    func test_consolidate_threeLineTitle_chains_viaReanchor() {
        // titolo a 3 righe: si re-àncora all'ultima riga fisica per il controllo d'interlinea
        let out = fuse([
            .heading(hl("I RACCOLTI", yTop: 501), level: 1),
            .heading(hl("CONTRO LA SICCITÀ DELLA PIANURA", yTop: 486), level: 1),
            .heading(hl("E CONTRO L’ARSURA ESTIVA", yTop: 471), level: 1)])
        XCTAssertEqual(headingTexts(out),
                       ["I RACCOLTI CONTRO LA SICCITÀ DELLA PIANURA E CONTRO L’ARSURA ESTIVA"])
    }
    func test_consolidate_differentLevel_notFused() {
        let out = fuse([
            .heading(hl("Titolo di livello 2", yTop: 501), level: 2),
            .heading(hl("Sottotitolo di livello 3", yTop: 486), level: 3)])
        XCTAssertEqual(headingTexts(out).count, 2)
    }
    func test_consolidate_bodyBetween_notFused() {
        let out = fuse([
            .heading(hl("Un titolo", yTop: 501), level: 2),
            .run(.body, [hl("del corpo in mezzo", yTop: 480)]),
            .heading(hl("Un altro titolo", yTop: 450), level: 2)])
        XCTAssertEqual(headingTexts(out).count, 2)   // il corpo interrompe l'adiacenza
    }
    func test_consolidate_rivistaGatedOff_identity() {
        let items: [GenItem] = [
            .heading(hl("La regulación de los molinos de agua", yTop: 501), level: 3),
            .heading(hl("del sistema italiano de riego", yTop: 486), level: 3)]
        XCTAssertEqual(headingTexts(fuse(items, rivista: true)).count, 2)   // Rivista esclusa
        XCTAssertEqual(headingTexts(fuse(items, rivista: false)).count, 1)  // altrove fusa
    }
    func test_consolidate_distinctTitles_notFused_goldenRule() {
        // due titoli DISTINTI a salto di interlinea → mai fusi (regola d'oro: no perdita di nav.)
        let out = fuse([
            .heading(hl("PRIMO CAPITOLO", yTop: 501), level: 2),
            .heading(hl("SECONDO CAPITOLO", yTop: 465), level: 2)])   // gap = 2 righe
        XCTAssertEqual(headingTexts(out).count, 2)
    }
}
