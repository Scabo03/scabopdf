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
