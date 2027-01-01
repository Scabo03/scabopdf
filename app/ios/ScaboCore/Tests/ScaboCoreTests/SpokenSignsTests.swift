//
//  SpokenSignsTests.swift
//  ScaboCoreTests
//
//  I segni che le voci non sanno dire (SpokenSigns.swift, decisione 60). Testi inventati.
//

import XCTest

@testable import ScaboCore

final class SpokenSignsTests: XCTestCase {

    private let orEqual = "or equal to"

    private func it(_ s: String) -> String { SpokenSigns.naming(s, language: "it") }
    private func en(_ s: String) -> String { SpokenSigns.naming(s, language: "en") }

    // MARK: Lettere greche

    func test_aGreekLetterAlone_hasItsName_inTheLanguageOfTheElement() {
        XCTAssertEqual(it("α) in primo luogo"), "alfa) in primo luogo")
        XCTAssertEqual(en("the value of β is low"), "the value of beta is low")
        XCTAssertEqual(SpokenSigns.naming("la valeur de β", language: "fr-FR"), "la valeur de bêta")
        XCTAssertEqual(it("§ 4.γ1"), "§ 4. gamma 1")
        XCTAssertEqual(it("σ2 e π"), "sigma 2 e pi greco")
    }

    func test_capitals_areDistinguished_butDeltaIsJustDelta() {
        XCTAssertEqual(it("ΔAR cresce"), "delta AR cresce")
        XCTAssertEqual(en("∆B > 0"), "delta B > 0")
        XCTAssertEqual(en("Φ(z)"), "capital phi(z)")
        XCTAssertEqual(it("Ω"), "omega maiuscola")
    }

    func test_mathematicalAlphabets_becomeLettersAndNames() {
        XCTAssertEqual(it("𝜎² = 𝑤₁"), "sigma al quadrato = w₁")
        XCTAssertEqual(en("𝑃 + 𝛽𝑟"), "P + beta r")
        XCTAssertEqual(en("𝛼𝛽𝛾"), "alpha beta gamma")
        XCTAssertEqual(en("ℎ and ℝ"), "h and R")
        XCTAssertEqual(en("𝟏𝟎"), "10")
    }

    func test_aGreekWord_staysAWord() {
        for s in ["il λόγος antico", "ὁ θεός", "κατὰ φύσιν"] { XCTAssertEqual(it(s), s) }
        XCTAssertEqual(en("αβ = 1"), "alpha beta = 1", "due lettere di fila sono un prodotto")
    }

    func test_micro_isAUnitOnlyBeforeAUnit() {
        XCTAssertEqual(en("5 µm"), "5 micro m")
        XCTAssertEqual(it("µ = 3"), "mu = 3")
        XCTAssertEqual(it("μ e σ"), "mu e sigma")
    }

    // MARK: Il meno

    func test_minus_beforeANumberOrASymbol_isSpoken() {
        XCTAssertEqual(it("rende −5%"), "rende meno 5%")
        XCTAssertEqual(en("10 − 4"), "10 minus 4")
        XCTAssertEqual(en("(−3)"), "(minus 3)")
        XCTAssertEqual(it("attivo − passivo = capitale"), "attivo meno passivo = capitale")
        XCTAssertEqual(en("x − y"), "x minus y")
        XCTAssertEqual(it("−€ 20"), "meno € 20")
    }

    func test_minus_printedAsADash_staysADash() {
        for s in ["prima voce; − r. d. del molo", "prima voce; − seconda voce", "le parti: − il locatore", "casa − bottega", "fine −"] { XCTAssertEqual(it(s), s) }
    }

    // MARK: Operatori, frecce, esponenti

    func test_operators_haveNames() {
        XCTAssertEqual(en("x ≤ 3"), "x less than \(orEqual) 3")
        XCTAssertEqual(it("x≥3"), "x maggiore o uguale a 3")
        XCTAssertEqual(it("10 × 4"), "10 per 4")
        XCTAssertEqual(en("r ⋅ t"), "r times t")
        XCTAssertEqual(it("√2 ≈ 1,41"), "radice quadrata di 2 circa uguale a 1,41")
        XCTAssertEqual(en("∑ over t"), "sum over t")
        XCTAssertEqual(it("(±)"), "(più o meno)")
        XCTAssertEqual(en("y ∶= 3"), "y is defined as 3")
    }

    func test_asterisk_isAProductOnlyBetweenSpaces() {
        XCTAssertEqual(en("m ∗ L"), "m times L")
        XCTAssertEqual(en("Rossi∗"), "Rossi asterisk")
    }

    func test_arrowsAndChecks_haveNames() {
        XCTAssertEqual(it("(→ § VIII.7)"), "(freccia § VIII.7)")
        XCTAssertEqual(en("A → B"), "A arrow B")
        XCTAssertEqual(it("sì ✓"), "sì segno di spunta")
    }

    func test_powers_afterAVariable_notWhereTheyMayBeANoteCall() {
        XCTAssertEqual(it("σ² = 4"), "sigma al quadrato = 4")
        XCTAssertEqual(en("(a + b)³ = c"), "(a + b) cubed = c")
        XCTAssertEqual(it("del 2014² e oltre"), "del 2014² e oltre")
        XCTAssertEqual(it("la legge² dice"), "la legge² dice")
    }

    // MARK: Pallini, legature, sostituti

    func test_bullets_openingAnItem_areNotNamed_inACellTheyAre() {
        XCTAssertEqual(it("● prima voce"), "● prima voce")
        XCTAssertEqual(it("• prima voce"), "• prima voce")
        XCTAssertEqual(it("●"), "cerchio pieno")
        XCTAssertEqual(en("Italy, ●, ○"), "Italy, filled circle, empty circle")
        XCTAssertEqual(en("Norway ● - ● Required"), "Norway filled circle - filled circle Required")
        for s in ["le regole: ▪ la prima; ▪ la seconda", "le regole: ● la prima; ● la seconda", "la prima ▪ la seconda"] { XCTAssertEqual(it(s), s) }
        XCTAssertEqual(it("▪"), "quadrato pieno")
    }

    func test_aBarOverTheEqual_isNotEqual() {
        XCTAssertEqual(en("T \u{338}= 1"), "T not equal to 1")
        XCTAssertEqual(it("T =\u{338} 1"), "T diverso da 1")
    }

    func test_aGreekLetterInsideALatinWord_isLeftAlone() {
        for s in ["il registro imµateriale", "il trasferhµ.ento", "iµrium"] { XCTAssertEqual(it(s), s) }
        XCTAssertEqual(en("xα and βLeverage"), "x alpha and beta Leverage")
    }

    func test_ligatures_becomeLetters_soTheWordIsNotBroken() {
        XCTAssertEqual(it("eﬃcace, eﬀetto, aﬄitto, ﬁne"), "efficace, effetto, afflitto, fine")
    }

    func test_lookalikesAndDetachedAccents() {
        XCTAssertEqual(en("L, СЕ"), "L, CE", "С ed Е sono cirilliche, disegnate come le latine")
        XCTAssertEqual(it("Ф è la misura"), "fi maiuscola è la misura")
        XCTAssertEqual(it("Москва"), "Москва", "una parola cirillica resta com'è")
        XCTAssertEqual(it("Damaˇska"), "Damaska")
    }

    // MARK: Dentro il parlato

    /// Nel parlato di un flusso i nomi sono nella lingua del documento; le parole dell'app e il testo del libro non cambiano.
    func test_theModelNamesTheSigns_inTheLanguageOfTheBook() {
        func seg(_ id: String, _ role: String, _ text: String) -> ContentSegment { ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "") }
        let english = (0..<20).map { seg("e\($0)", "BODY", "On day \($0) the miller opened the gates before sunrise, walked along the river with his dog and wrote the weight of "
            + "every sack in a large book that his grandfather had started.") }
        let italian = (0..<20).map { seg("i\($0)", "BODY", "Il giorno \($0) il mugnaio aprì le chiuse prima dell'alba, camminò lungo il fiume col suo cane e scrisse il peso di ogni "
            + "sacco nel grande registro del nonno.") }
        let signs = [seg("h", "HEADING_2", "The weight β"), seg("b", "BODY", "β ≤ 1")]
        let en = ReadingSpeechModel(segments: signs + english), it = ReadingSpeechModel(segments: signs + italian)
        XCTAssertEqual([en.language, it.language], ["en", "it"])
        XCTAssertEqual(en.label(ofElementAt: 0), "Intestazione di livello 2. The weight beta")
        XCTAssertEqual(en.label(ofElementAt: 1), "beta less than \(orEqual) 1")
        XCTAssertEqual(it.label(ofElementAt: 1), "beta minore o uguale a 1")
        XCTAssertEqual(en.segments[1].text, "β ≤ 1")
        XCTAssertEqual(en.describe(book: "p", layout: .continuousReading, settings: ReadingSpeechSettings()).elements[1].spokenText, "beta less than \(orEqual) 1")
        for i in 2..<22 { XCTAssertEqual(en.label(ofElementAt: i), en.segments[i].text) }
    }

    // MARK: Dove non cambia niente

    func test_ordinaryText_isReturnedIdentical() {
        for s in ["Un testo «normale», con l'apostrofo – e il trattino.", "art. 12, 3º comma; 50% di € 1.000", "• voce", "½ e ¼", "", "a * b"] { XCTAssertEqual(it(s), s) }
    }

    func test_anUnknownLanguage_changesNothing() {
        XCTAssertEqual(SpokenSigns.naming("σ ≤ 3", language: "pl"), "σ ≤ 3")
        XCTAssertEqual(SpokenSigns.naming("σ ≤ 3", language: ""), "σ ≤ 3")
    }
}
