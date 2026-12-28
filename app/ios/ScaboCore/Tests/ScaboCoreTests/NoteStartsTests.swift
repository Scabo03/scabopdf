//
//  NoteStartsTests.swift
//  ScaboCoreTests
//
//  Dove comincia una nota (`noteStarts`, giro «arretrati», 28 dicembre 2026): in un blocco dove le note si aprono col numero in apice, una riga andata a capo su
//  un numero a taglia piena ne è il seguito. Righe inventate.
//

import XCTest
@testable import ScaboCore

final class NoteStartsTests: XCTestCase {

    /// Una riga di nota a 9 punti; `raised`: il numero in testa, in apice.
    private func line(_ text: String, raised: String? = nil, raisedSize: Double = 5.5) -> LineSummary {
        let b = BBox(x: 60, y: 100, width: 300, height: 9)
        func span(_ t: String, _ size: Double) -> PdfSpan { PdfSpan(text: t, fontSize: size, bold: false, italic: false, color: "#000000", bbox: b) }
        return summarizeLine(PdfTextLine(spans: (raised.map { [span($0 + " ", raisedSize)] } ?? []) + [span(text, 9)], bbox: b))
    }
    private func numbers(_ lines: [LineSummary]) -> [Int?] { splitFootnotes(lines, page: 0).map(\.openingNumber) }

    func test_laRigaSuUnNumeroDiPagina_continuaLaNota() {
        let lines = [line("Si veda il registro dei mulini, cit., p.", raised: "12"), line("210. Nello stesso senso il quaderno della chiusa, 1931,"), line("44 ss."),
                     line("Il ponte fu rifatto dopo la piena.", raised: "13")]
        XCTAssertEqual(numbers(lines), [12, 13])
        XCTAssertEqual(splitFootnotes(lines, page: 0).first?.text, "12 Si veda il registro dei mulini, cit., p. 210. Nello stesso senso il quaderno della chiusa, 1931, 44 ss.")
        XCTAssertEqual(footnoteLineRanges(lines), [0..<3, 3..<4], "la stessa regola")
        // Il blocco che comincia col seguito della nota della pagina prima.
        XCTAssertEqual(numbers([line("210. Nello stesso senso il quaderno."), line("Il ponte fu rifatto.", raised: "13")]), [nil, 13])
    }

    /// Il numero che tocca apre la sua nota anche se il PDF non lo dà in apice; e fra parentesi la apre sempre.
    func test_ilNumeroCheTocca_apreLaNota() {
        XCTAssertEqual(numbers([line("La ruota.", raised: "12"), line("13 Il ponte."), line("La chiusa.", raised: "14")]), [12, 13, 14])
        XCTAssertEqual(numbers([line("13 Il ponte."), line("La chiusa.", raised: "14")]), [13, 14])
        XCTAssertEqual(numbers([line("La ruota.", raised: "12"), line("(29) Il ponte.")]), [12, 29])
    }

    /// Senza la nota finta che li divideva, due capoversi numerati sono un tratto solo: il numero a più livelli sta col capoverso che apre, non in coda a
    /// quello prima. Il numero di una fonte dopo la sua sigla resta con lei.
    func test_ilNumeroDelCapoverso_apreIlSuoTesto() {
        XCTAssertEqual(joiningParagraphNumbers(["La ruota gira.", "3.4.3.", "Il ponte regge.", "La chiusa è bassa."]), ["La ruota gira.", "3.4.3. Il ponte regge.", "La chiusa è bassa."])
        XCTAssertEqual(joiningParagraphNumbers(["La ruota “gira piano” 77 3.4.3.", "Il ponte regge."]), ["La ruota “gira piano” 77", "3.4.3. Il ponte regge."])
        XCTAssertEqual(joiningParagraphNumbers(["1.1.", "La ruota gira.", "1.2.", "Il ponte regge."]), ["1.1. La ruota gira.", "1.2. Il ponte regge."])
        for same in [["Cfr. Ulp.", "6.10.", "Il ponte regge."], ["La ruota gira.", "4.", "Il ponte regge."], ["La ruota gira.", "3.4."]] { XCTAssertEqual(joiningParagraphNumbers(same), same) }
    }

    /// Dove i numeri delle note sono a taglia piena non cambia niente, e nemmeno dove il primo tratto è solo di poco più piccolo.
    func test_senzaApici_laRegolaDiSempre() {
        XCTAssertEqual(numbers([line("12 La ruota, p."), line("210 e seguenti."), line("13 Il ponte.")]), [12, 210, 13])
        XCTAssertEqual(numbers([line("La ruota.", raised: "12", raisedSize: 8), line("40 Il ponte.")]), [12, 40])
    }
}
