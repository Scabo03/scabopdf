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
        for s in ["το δίκαιο και η πόλις", "ὁ νόμος τῆς πόλεως"] { XCTAssertEqual(it(s), s, "le parole di una o due lettere in un testo greco") }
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
        XCTAssertEqual(en("r(t) − r(t−1)"), "r(t) minus r(t minus 1)")
        XCTAssertEqual(en("price = value − cost"), "price = value minus cost")
        XCTAssertEqual(it("120−35 = 85"), "120 meno 35 = 85")
        XCTAssertEqual(en("a − b"), "a minus b")
        XCTAssertEqual(it("31 −12 −4 −2,5"), "31 meno 12 meno 4 meno 2,5", "i numeri negativi di una riga di tabella")
        XCTAssertEqual(en("R ≔ − AB of C"), "R is defined as minus AB of C")
        XCTAssertEqual(it("rende ABC − 0,4%, e P0 − 1"), "rende ABC meno 0,4%, e P0 meno 1")
        XCTAssertEqual(it("La lana − Max(AB − C; 2)"), "La lana meno Max(AB meno C; 2)")
        XCTAssertEqual(it("quella con «− 1»"), "quella con «meno 1»")
        XCTAssertEqual(it("sacchi 3.000 − 400, e 50 (−)"), "sacchi 3.000 meno 400, e 50 (meno)")
        XCTAssertEqual(it("max(Rt − 7, 2)"), "max(Rt meno 7, 2)")
        XCTAssertEqual(it("Nessun vento −C, −C"), "Nessun vento meno C, meno C")
        XCTAssertEqual(it("− 5,2"), "meno 5,2", "in una casella")
        // Dalla seconda revisione: le grandezze con un indice, gli importi, i giudizi.
        for (s, said) in [("β(Rm − Rf)", "beta(Rm minus Rf)"), ("D1/(Ke − g)", "D1/(Ke minus g)"), ("(WACC − g)", "(WACC minus g)"), ("(1 − Tc)", "(1 minus Tc)"),
                          ("net income of − 5 million", "net income of minus 5 million"), ("BBB− or higher", "BBB minus or higher"), ("P1 − P0", "P1 minus P0"), ("max(S − K, 0)", "max(S minus K, 0)")] {
            XCTAssertEqual(en(s), said)
        }
        for (s, said) in [("100 € − 20 €", "100 € meno 20 €"), ("un saldo di − 15 milioni", "un saldo di meno 15 milioni"), ("rating BBB−", "rating BBB meno"), ("rating A−, poi", "rating A meno, poi"),
                          ("−3,5%", "meno 3,5%"), ("la variazione − 5%", "la variazione meno 5%"), ("Δ−AB", "delta meno AB")] { XCTAssertEqual(it(s), said) }
    }

    func test_minus_printedAsADash_staysADash() {
        for s in ["prima voce; − r. d. del molo", "prima voce; − seconda voce", "le parti: − il locatore", "casa − bottega", "fine −",
                  // Dalla revisione: intervalli, estremi di legge, parole di una lettera, un «=» lontano.
                  "pp. 120−135", "artt. 1341−1342", "(1990−1995)", "n. 241−1990", "dal 1990 − 1995", "− i beni", "il danno − è pacifico − va risarcito",
                  "Riv. mol. = Ann. fium. 1990 − Rass. riva", "Covid−19", "il G−8", "CONSOB − BANCA", "TITOLO I − DEL MOLO", "il mugnaio − e la barca", "− 5 casi",
                  "sez. I − 12 marzo 2010", "sez. VI − 4 maggio", "pp. 345 − 7", "1998 − 99", "Art. 12 − 1. Il molo", "lett. a − b", "lettere a) − c)", "art. 2−bis",
                  "il tasso − 2,5% annuo − si applica", "10 € − 20 €", "Il − La"] { XCTAssertEqual(it(s), s) }
        for s in ["Form 10−K", "10−Q", "Rule 10b−5", "US−EU", "US − EU", "pp. 120 − 35", "the keeper (see p. 3 − 5)"] { XCTAssertEqual(en(s), s) }
        for s in ["the keeper − a friend − came", "the keeper − I think − came"] { XCTAssertEqual(en(s), s) }
        for (s, l) in [("le gardien − y compris − vint", "fr"), ("el faro − y la barca", "es")] { XCTAssertEqual(SpokenSigns.naming(s, language: l), s) }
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
        XCTAssertEqual(en("y = b ∗ Control"), "y = b times Control")
        XCTAssertEqual(en("Rossi∗"), "Rossi asterisk")
        XCTAssertEqual(it("∗ ∗ ∗").trimmingCharacters(in: .whitespaces), "asterisco", "un fregio si dice una volta")
        XCTAssertEqual(it("Fine. ∗ Il mulino"), "Fine. asterisco Il mulino")
        XCTAssertEqual(en("0.05∗∗"), "0.05 asterisk asterisk", "nelle tabelle quanti sono conta")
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
        XCTAssertEqual(it("lett. b² dice"), "lett. b² dice")
        XCTAssertEqual(it("80 m² e 3 km³"), "80 metri quadrati e 3 chilometri cubi")
        XCTAssertEqual(en("80 cm²"), "80 square centimeters")
        XCTAssertEqual(SpokenSigns.naming("80 m²", language: "de"), "80 Quadratmeter")
        XCTAssertEqual(en("the R² of the model"), "the R squared of the model")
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
        XCTAssertEqual(it("■ sì □ no"), "quadrato pieno sì quadrato vuoto no", "due caselle: si nominano tutte e due")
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
        for s in ["Москва", "НАТО", "СССР"] { XCTAssertEqual(it(s), s, "una parola cirillica resta com'è") }
        XCTAssertEqual(it("МTК"), "MTK", "in mezzo a lettere latine no")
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
