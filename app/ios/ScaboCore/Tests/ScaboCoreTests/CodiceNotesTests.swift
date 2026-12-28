//
//  CodiceNotesTests.swift
//  ScaboCoreTests
//
//  Le note dei codici (23 dicembre 2026): stampate subito dopo il loro articolo, ricominciano da 1 a ogni articolo, e spesso solo una riga è un
//  nodo NOTE, col seguito nel BODY che viene dopo. Una nota va al richiamo solo se è intera e se il richiamo la precede nello stesso articolo;
//  altrimenti resta dov'è stampata. E l'accoppiamento fra i nodi e gli elementi della pagina quando una foglia ha unito, diviso o aggiunto dei
//  nodi (`itemIndices`). Testi inventati, fatti passare per la catena vera.
//

import XCTest
@testable import ScaboCore

final class CodiceNotesTests: XCTestCase {

    // MARK: - Un codice finto (geometria, produttore e taglie dei due codici del banco)

    private var y = 520.0

    private func row(_ spans: [(String, Double)]) -> PdfTextLine {
        y -= 9
        var x = 40.0
        let made = spans.map { text, size -> PdfSpan in
            let box = BBox(x: x, y: y, width: Double(text.count) * size * 0.45, height: size)
            x += box.width
            return PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: "#000000", bbox: box)
        }
        return PdfTextLine(spans: made, bbox: BBox(x: 40, y: y, width: x - 40, height: 9))
    }
    private func text(_ t: String) -> PdfTextLine { row([(t, 7.48)]) }
    private func article(_ number: String, _ rest: String) -> PdfTextLine { row([(number, 8.98), (rest, 7.48)]) }
    /// Una riga di nota che il classificatore riconosce: ha un apice, e la sua taglia media scende sotto la soglia.
    private func noteWithSuperscript(_ before: String, _ after: String) -> PdfTextLine { row([(before, 6.49), ("14b)", 4.52), (after, 6.49)]) }
    /// Una riga di nota senza apice: resta appena sopra la soglia e diventa corpo.
    private func noteWithout(_ t: String) -> PdfTextLine { row([(t, 6.49)]) }

    private func read(_ lines: [PdfTextLine], file: StaticString = #filePath, at: UInt = #line) -> (raw: [NodeDict], read: [String]) {
        let page = PdfPageExtraction(pageIndex: 0, width: 357.17, height: 547.09, lines: lines)
        // pagine di solo testo, perché la taglia del corpo sia quella del testo e la prima pagina non sia un frontespizio
        let filler = (1...30).map { p in
            PdfPageExtraction(pageIndex: p, width: 357.17, height: 547.09,
                              lines: (0..<8).map { _ in text("Riga di riempimento del codice di prova, senza richiami.") })
        }
        var ex = PdfExtraction(version: 2, pageCount: 31, pages: [page] + filler)
        ex.producer = "PDFsharp 1.31"
        let document = buildDocumentFromPdf(ex, sourceName: "t.pdf")
        XCTAssertEqual(document.profile.profile_id, "codici", "la prova deve passare per la foglia dei codici", file: file, line: at)
        let placed = bindAndPlaceNotes(document, ex).document
        return (document.structure.filter { $0.page_index == 0 }, placed.structure.filter { $0.page_index == 0 }.map { $0.text ?? "" })
    }

    private func types(_ nodes: [NodeDict]) -> [SemanticCategory] { nodes.map { $0.type } }

    // MARK: - Che cosa si sposta

    func test_wholeNoteOfTheSameArticle_goesToItsCall() {
        let (raw, read) = read([
            article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma."),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 7 sere."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        XCTAssertTrue(types(raw).contains(.NOTE), "la nota è riconosciuta")
        let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertTrue(read[note - 1].hasSuffix("gira (1)."), "la nota segue la frase del suo richiamo")
        XCTAssertEqual(read[note + 1], "La sera si ferma.")
    }

    /// La prima riga da sola al richiamo e il resto dopo l'articolo: la nota si leggeva in due posti.
    func test_noteWhoseRestIsInTheNextParagraph_staysWhole() {
        let (_, read) = read([
            article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma."),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 10 sere"),
            noteWithout("2018, pietra 101, con le ruote del ponte."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertTrue(read[note - 1].hasSuffix("La sera si ferma."), "la nota resta dopo il suo articolo")
        XCTAssertTrue(read[note + 1].hasPrefix("2018, pietra 101"), "e davanti al suo seguito")
    }

    /// Il seguito può cominciare con un numero: nei codici una nota apre solo fra parentesi.
    func test_aRestThatStartsWithANumber_isNotANewNote() {
        for rest in ["27 sacchi 2017, pietra 205.", "422.", "4 ruote e 2 pale, pietra 104."] {
            let (_, read) = read([
                article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma."),
                noteWithSuperscript("(1) Macina rifatta dal mugnaio", " con"),
                noteWithout(rest),
                article("11", ". Il ponte. – Il ponte è chiuso."),
            ])
            let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
            XCTAssertTrue(read[note + 1].hasPrefix(rest), rest)
        }
    }

    /// Il seguito nello stesso nodo, diviso perché comincia con un numero; il seguito in minuscolo alla taglia del testo; la parola spezzata.
    func test_aNoteCutInOtherWays_staysInItsPlace() {
        for rest in [noteWithSuperscript("10 sacchi 2018, pietra 101", " vecchia."), text("e lucidata prima della piena.")] {
            let (_, read) = read([
                article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma."),
                noteWithSuperscript("(1) Macina rifatta dal mugnaio", " con"),
                rest,
                article("11", ". Il ponte. – Il ponte è chiuso."),
            ])
            let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
            XCTAssertTrue(read[note - 1].hasSuffix("La sera si ferma."))
        }
        let (_, broken) = read([
            article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma."),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 10 se-"),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        let note = broken.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertTrue(broken[note - 1].hasSuffix("La sera si ferma."))
    }

    /// Oltre il salto pagina il seguito può essere un altro nodo di nota, se la sua riga ha anche lei un numerino: la nota non è intera.
    func test_noteWhoseRestIsAnotherNoteNode_isNotWhole() {
        let nodes = [node(.BODY, "Il mulino gira (1). La sera si ferma."), node(.NOTE, "(1) Macina rifatta dal mugnaio con"),
                     node(.NOTE, "10 sacchi di farina.")]
        func places(_ rest: String) -> CodiceNotePlaces {
            CodiceNotePlaces(nodes, footnotesInNoteOrder: [nodes[1].id: ["a"], nodes[2].id: ["b"]],
                             footnoteNodeById: ["a": nodes[1], "b": node(.NOTE, rest)], noteLinesById: [:], firstBodyLineById: [:])
        }
        XCTAssertFalse(places("10 sacchi di farina.").mayMove("a", toCallIn: nodes[0].id))
        XCTAssertTrue(places("(2) Lanterna aggiunta dal guardiano.").mayMove("a", toCallIn: nodes[0].id), "una nota nuova: la prima è intera")
    }

    /// Un numerino senza parentesi è il comma di un articolo citato: la nota con quel numero non ci va.
    func test_theSmallNumberOfAParagraph_isNotACall() {
        let (_, read) = read([
            row([(". Il mulino gira, vedi l'art. 22", 7.48), ("1", 4.52), (" del ponte. La sera si ferma.", 7.48)]),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 7 sere."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertTrue(read[note - 1].hasSuffix("La sera si ferma."), read[note - 1])
    }

    /// Quando il testo comincia sulla riga della rubrica, il posto del richiamo si conta da lì.
    func test_theCallOnTheFirstRowOfAnArticle_isWhereItIsPrinted() {
        let (_, read) = read([
            article("10", ". La ruota del mulino. – Gira (1). Si ferma. Riparte. La sera la macina tace e il mugnaio riposa."),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 7 sere."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertEqual(read[note - 1], "Gira (1).")
    }

    /// Una nota intera seguita da un'altra nota (rimasta corpo) è intera lo stesso.
    func test_noteFollowedByAnotherNote_isWhole() {
        let (_, read) = read([
            article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma (2)."),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 7 sere."),
            noteWithout("(2) Lanterna aggiunta dal guardiano del ponte."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertTrue(read[note - 1].hasSuffix("gira (1)."))
    }

    /// Lo stesso numero in un altro articolo, prima o dopo: la nota è di quello dopo cui è stampata.
    func test_noteNeverGoesToAnotherArticle() {
        let (_, before) = read([
            article("10", ". Il mulino. – Il mulino gira (3). La sera si ferma."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
            noteWithSuperscript("(3) Macina rifatta dal mugnaio", " in 7 sere."),
            article("12", ". Il faro. – Il faro si accende."),
        ])
        var note = before.firstIndex { $0.hasPrefix("(3) Macina") }!
        XCTAssertTrue(before[note - 1].hasSuffix("Il ponte è chiuso."), "non risale all'articolo di prima")

        let (_, after) = read([
            article("11", ". Il ponte. – Il ponte è chiuso."),
            noteWithSuperscript("(3) Macina rifatta dal mugnaio", " in 7 sere."),
            article("12", ". Il faro. – Il faro si accende (3). La luce gira."),
        ])
        note = after.firstIndex { $0.hasPrefix("(3) Macina") }!
        XCTAssertTrue(after[note - 1].hasSuffix("Il ponte è chiuso."), "non scende all'articolo dopo")
    }

    /// Il titolo unito al suo sottotitolo toglie un nodo: da lì in avanti i capoversi della pagina prendevano i richiami di un altro, o nessuno.
    /// Il numero del titolo, più piccolo, sta in un elemento suo, e l'unione si fa solo sui nodi.
    func test_afterAFusedTitle_theParagraphsKeepTheirCalls() {
        let (raw, read) = read([
            row([("TITOLO II", 6)]),
            text("Delle macine"),
            article("10", ". Il mulino. – Il mulino gira (1). La sera si ferma."),
            noteWithSuperscript("(1) Macina rifatta dal mugnaio", " in 7 sere."),
            article("11", ". Il ponte. – Il ponte è chiuso."),
        ])
        XCTAssertEqual(raw.first?.text, "TITOLO II - Delle macine", "la foglia ha unito il titolo e il sottotitolo")
        let note = read.firstIndex { $0.hasPrefix("(1) Macina") }!
        XCTAssertTrue(read[note - 1].hasSuffix("gira (1)."))
        XCTAssertEqual(read[note + 1], "La sera si ferma.")
    }

    // MARK: - L'accoppiamento dei nodi con gli elementi

    private func item(_ role: RunRole, _ t: String) -> GenItem { .run(role, [summarizeLine(text(t))]) }
    private func node(_ type: SemanticCategory, _ t: String) -> NodeDict { NodeDict(id: "node_\(t.hashValue)", type: type, page_index: 0, text: t) }

    func test_itemIndices_samePositionsWhenNothingChanged() {
        XCTAssertEqual(itemIndices(ofNodes: [node(.BODY, "uno"), node(.NOTE, "due")], in: [item(.body, "uno"), item(.note, "due")]), [0, 1])
        XCTAssertEqual(itemIndices(ofNodes: [], in: [item(.body, "uno")]), [])
        XCTAssertEqual(itemIndices(ofNodes: [node(.BODY, "uno")], in: []), [nil])
    }

    /// Un nodo che unisce più note di una pagina, o ne porta solo una parte, ritrova le sue righe fra quelle rimaste senza nodo (28 dicembre 2026).
    func test_noteLines_ofANodeThatJoinsSeveralNotes() {
        func note(_ texts: String...) -> GenItem {
            let b = BBox(x: 0, y: 0, width: 100, height: 8)
            return .run(.note, texts.map { summarizeLine(PdfTextLine(spans: [PdfSpan(text: $0, fontSize: 8, bold: false, italic: false, color: "#000000", bbox: b)], bbox: b)) })
        }
        let items = [note("1 La ruota del muli-", "no vecchio."), item(.body, "il ponte"), note("2 Il ponte di pietra."), note("3 La chiusa.")]
        let joined = noteLines(ofNode: node(.NOTE, "1 La ruota del mulino vecchio. 2 Il ponte di pietra."), in: items, taken: [1, 3])
        XCTAssertEqual(joined?.count, 3)
        XCTAssertEqual(joined.map { splitFootnotes($0, page: 0).map(\.openingNumber) }, [1, 2])
        XCTAssertEqual(noteLines(ofNode: node(.NOTE, "2 Il ponte di pietra."), in: items, taken: [])?.count, 1)
        XCTAssertNil(noteLines(ofNode: node(.NOTE, "2 Il ponte di pietra."), in: items, taken: [2]), "quelle righe hanno già il loro nodo")
        XCTAssertNil(noteLines(ofNode: node(.NOTE, "2 Il ponte di legno."), in: items, taken: []))
    }

    func test_itemIndices_afterFusedAddedAndDividedNodes() {
        // due elementi uniti in un nodo
        XCTAssertEqual(itemIndices(ofNodes: [node(.HEADING_2, "TITOLO II - Delle macine"), node(.BODY, "il mulino"), node(.NOTE, "la nota")],
                                   in: [item(.body, "TITOLO II"), item(.body, "Delle macine"), item(.body, "il mulino"), item(.note, "la nota")]),
                       [nil, 2, 3])
        // un capoverso diviso: vale la parte che comincia l'elemento, e il nodo aggiunto non ne ha uno
        XCTAssertEqual(itemIndices(ofNodes: [node(.BODY, "il mulino gira"), node(.HEADING_1, "LIBRO SECONDO"), node(.BODY, "il ponte")],
                                   in: [item(.body, "il mulino gira LIBRO SECONDO"), item(.body, "il ponte")]),
                       [0, nil, 1])
        // due testi uguali: ognuno il suo, in ordine
        XCTAssertEqual(itemIndices(ofNodes: [node(.BODY, "omissis"), node(.BODY, "il ponte"), node(.BODY, "omissis")],
                                   in: [item(.body, "titolo"), item(.body, "omissis"), item(.body, "il ponte"), item(.body, "omissis")]),
                       [1, 2, 3])
    }
}
