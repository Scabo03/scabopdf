//
//  SpokenPiecesTests.swift
//  ScaboCoreTests
//
//  Di chi sono le parole di un elemento (SpokenPieces.swift, decisione 59). Testi inventati.
//

import XCTest

@testable import ScaboCore

final class SpokenPiecesTests: XCTestCase {

    private func segment(_ role: String, _ text: String, intro: String = "", length: String = "", refresh: String = "") -> ContentSegment {
        ContentSegment(id: "s", role: role, text: text, lengthCategory: length, acousticIntro: intro, memoryRefresh: refresh, sourcePage: 1)
    }

    private func app(_ s: String) -> SpokenPiece { SpokenPiece(s, isBook: false) }
    private func book(_ s: String) -> SpokenPiece { SpokenPiece(s, isBook: true) }

    func test_heading_theQualifierIsOfTheApp() {
        XCTAssertEqual(ReadingSpeech.pieces(for: segment("HEADING_2", "The mill by the river")), [app("Intestazione di livello 2. "), book("The mill by the river")])
        XCTAssertEqual(ReadingSpeech.pieces(for: segment("ARTICLE_HEADER", "Art. 900")), [app("Articolo. "), book("Art. 900")])
    }

    func test_note_theIntroIsOfTheApp_andOnlyWhenItIsSpoken() {
        let note = segment("NOTE", "3 See the miller's diary.", intro: "Nota lunga.", length: "LONG", refresh: "the old road")
        XCTAssertEqual(ReadingSpeech.pieces(for: note), [book("the old road 3 See the miller's diary.")])
        XCTAssertEqual(ReadingSpeech.pieces(for: note, restoreNoteIntro: true), [app("Nota lunga. "), book("the old road 3 See the miller's diary.")])
    }

    func test_visualResource_theKindIsOfTheApp_theCaptionOfTheBook() {
        XCTAssertEqual(ReadingSpeech.pieces(for: segment(VISUAL_RESOURCE_ROLE, "Tabella: Table 3. Harvest by season")), [app("Tabella: "), book("Table 3. Harvest by season")])
        XCTAssertEqual(ReadingSpeech.pieces(for: segment(VISUAL_RESOURCE_ROLE, "Grafico")), [app("Grafico")])
        XCTAssertEqual(ReadingSpeech.pieces(for: segment(VISUAL_RESOURCE_ROLE, "Tabella 3. Il raccolto")), [book("Tabella 3. Il raccolto")], "è la didascalia stampata")
        XCTAssertEqual(ReadingSpeech.pieces(for: segment("BODY", "Tabella: una parola del libro")), [book("Tabella: una parola del libro")])
    }

    func test_revisedText_theNoticesAreOfTheApp() {
        let text = "The miller shall, inizio testo barrato, not rest, fine testo barrato, rest. Inizio testo aggiunto, twice fine testo aggiunto."
        XCTAssertEqual(ReadingSpeech.pieces(for: segment("BODY", text)), [
            book("The miller shall, "), app("inizio testo barrato, "), book("not rest, "), app("fine testo barrato, "), book("rest. "),
            app("Inizio testo aggiunto, "), book("twice "), app("fine testo aggiunto"), book("."),
        ])
    }

    /// Le righe della ricerca: del libro sono il contesto e il titolo, anche con titoli brevissimi, che compaiono pure nelle parole dell'app.
    func test_searchRow_theTitleIsFoundByItsPlace() {
        for title in ["The harbour", "1", "I", "A", "a", "nota", "Pagina"] {
            for (inNote, number) in [(false, nil), (true, "12"), (true, nil)] as [(Bool, String?)] {
                for page in [nil, 1, 1234] as [Int?] {
                    for place in [nil, "nella tabella"] as [String?] {
                        let section = [place, title].compactMap { $0 }.joined(separator: ", ")
                        let label = "Passo pertinente: " + BookSearchWording.rowLabel(snippet: "the lamp was lit", inNote: inNote, noteNumber: number, section: section, page: page)
                        let pieces = BookSearchWording.rowPieces(label, snippet: "the lamp was lit", title: title, page: page)
                        XCTAssertEqual(pieces.map(\.text).joined(), label)
                        let book = pieces.filter(\.isBook).map(\.text)
                        XCTAssertEqual(book.count, 2, label)
                        XCTAssertEqual(book.last?.lowercased(), title.lowercased(), label)
                        XCTAssertFalse(pieces.filter { !$0.isBook }.contains { $0.text.contains("Nella not") && !$0.text.contains("Nella nota") }, label)
                    }
                }
            }
        }
        XCTAssertEqual(BookSearchWording.rowPieces("Lo stesso paragrafo di sopra.", snippet: "", title: "I", page: 3), [app("Lo stesso paragrafo di sopra.")])
        XCTAssertEqual(BookSearchWording.rowPieces("the lamp. Nel titolo, pagina 2.", snippet: "the lamp", title: nil, page: 2), [book("the lamp"), app(". Nel titolo, pagina 2.")])
    }

    func test_aFullStopAlone_goesWithThePieceBefore() {
        XCTAssertEqual([book("old road"), app("fine testo barrato"), book("."), book(" ")].joiningPunctuation(), [book("old road"), app("fine testo barrato. ")])
        XCTAssertEqual([book("…"), app("Nota.")].joiningPunctuation(), [book("…"), app("Nota.")], "in testa resta dov'è")
    }

    /// Uniti, i pezzi sono l'etichetta di sempre: la stessa composizione di prima della divisione, riscritta qui.
    func test_joined_thePiecesAreTheLabelAsItWas() {
        func before(_ s: ContentSegment, _ restore: Bool) -> String {
            let intro = ReadingSpeech.noteSignal(for: s) == nil || restore ? s.acousticIntro : ""
            let base = ReadingSpeech.spoken(intro: intro, segment: s), q = ReadingSpeech.headingQualifier(for: s.role)
            return q.isEmpty ? base : "\(q) \(base)"
        }
        let texts = ["", " spazi attorno ", "Tabella", "Tabella: il raccolto", "inizio testo barrato, via fine testo barrato", "prima, inizio testo aggiunto, dopo fine testo aggiunto, poi.",
                     "fine testo barrato", "riga\na capo"]
        let roles = ["BODY", "HEADING_1", "HEADING_4", "ARTICLE_HEADER", "NOTE", "EDITORIAL_NOTE", "EXAMPLE_BOX", SECTION_DIVIDER_ROLE, VISUAL_RESOURCE_ROLE, "LETTERATURA"]
        for role in roles {
            for text in texts {
                for length in ["", "LONG"] {
                    for refresh in ["", " il richiamo "] {
                        for restore in [false, true] {
                            let s = segment(role, text, intro: acousticIntroFor(role, length), length: length, refresh: refresh)
                            XCTAssertEqual(ReadingSpeech.intendedAccessibilityLabel(for: s, restoreNoteIntro: restore), before(s, restore), "\(role) «\(text)»")
                        }
                    }
                }
            }
        }
    }
}
