//
//  SignsAtTheEdgesTests.swift
//  ScaboCoreTests
//
//  Le sottolineature che cominciano o finiscono con una parola di soli segni (una virgoletta o una lineetta staccata), o che passano su un
//  elemento di soli segni: si ritrovano a ogni rilettura, con i loro segni (cura del 28 dicembre 2026). Prima si perdevano di vista anche col
//  testo identico. Le prove passano dal conio e dal riancoraggio, come l'app. Testi sintetici e neutri.
//

import XCTest
@testable import ScaboCore

final class SignsAtTheEdgesTests: XCTestCase {

    private func seg(_ id: String, _ text: String, role: String = "BODY") -> ContentSegment {
        ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: 1)
    }

    private let heading = "Capitolo primo del libro sul lago e sulle sue barche"
    private let quoted = "Il guardiano disse: « il faro si accende al tramonto » e poi tornò sulla scogliera — come ogni sera — a contare le barche."
    private let closing = "La mattina dopo il lago era fermo e i pescatori stesero le reti sul molo, una accanto all'altra, fino al vecchio mulino."

    private func flow() -> [ContentSegment] { [seg("a0", heading, role: "HEADING_1"), seg("a1", quoted), seg("a2", "* * *"), seg("a3", closing)] }

    /// Conia le ancore sulla lettura di prima e riancora in quella nuova, come fa l'app; le parole coperte da ogni tratto.
    private func moved(_ spans: [(String, Int, Int)], to new: [ContentSegment]) -> (words: [String], underline: Underline, report: ReanchorReport) {
        let u = Underline(id: "u", spans: spans.map { UnderlineSpan(segmentId: $0.0, startWord: $0.1, endWord: $0.2) }, preview: "", createdAt: Date())
        let minted = AnnotationReanchoring.mintMissingAnchors(bookmarks: [], underlines: [u], readingPosition: 0, readingAnchor: nil,
                                                              in: ContentAnchorIndex(segments: flow()))
        let out = AnnotationReanchoring.reanchor(bookmarks: [], underlines: minted.underlines, readingPosition: 0, readingAnchor: nil,
                                                 in: ContentAnchorIndex(segments: new))
        let words = out.underlines[0].spans.map { s -> String in
            let w = WordTokenizer.words(new.first { $0.id == s.segmentId }?.text ?? "")
            return w.isEmpty ? "" : w[s.startWord...s.endWord].joined(separator: " ")
        }
        return (words, out.underlines[0], out.report)
    }

    private func wordIndex(_ word: String, after: Int = 0) -> Int {
        WordTokenizer.words(quoted).enumerated().first { $0.offset >= after && $0.element == word }!.offset
    }

    /// Il flusso nuovo: gli stessi testi, con altri id e senza il titolo (tutto scala).
    private func renumbered(_ f: [ContentSegment]) -> [ContentSegment] {
        f.enumerated().dropFirst().map { i, s in var c = s; c.id = "b\(i)"; return c }
    }

    func test_beginsWithASign_isFoundWithTheSign() {
        let r = moved([("a1", wordIndex("«"), wordIndex("tramonto"))], to: renumbered(flow()))
        XCTAssertEqual(r.report.underlinesRelocated, 1, "\(r.report.details)")
        XCTAssertNil(r.underline.isOrphan)
        XCTAssertEqual(r.words, ["« il faro si accende al tramonto"])
    }

    func test_endsWithASign_isFoundWithTheSign() {
        let r = moved([("a1", wordIndex("il"), wordIndex("»"))], to: renumbered(flow()))
        XCTAssertEqual(r.report.underlinesRelocated, 1, "\(r.report.details)")
        XCTAssertEqual(r.words, ["il faro si accende al tramonto »"])
        // Da un segno all'altro, e una seconda rilettura: l'ancora nuova porta ancora i segni.
        let both = moved([("a1", wordIndex("—"), wordIndex("—", after: wordIndex("—") + 1))], to: renumbered(flow()))
        XCTAssertEqual(both.words, ["— come ogni sera —"])
        let again = AnnotationReanchoring.reanchor(bookmarks: [], underlines: [both.underline], readingPosition: 0, readingAnchor: nil,
                                                   in: ContentAnchorIndex(segments: flow()))
        XCTAssertEqual(again.underlines[0].spans.map { [$0.startWord, $0.endWord] }, [[wordIndex("—"), wordIndex("—", after: wordIndex("—") + 1)]])
    }

    /// Nella lettura nuova il segno non c'è più, o al suo posto c'è una parola: si riprendono le parole, mai una di più.
    func test_signGone_wordsOnly_neverAnExtraWord() {
        var new = renumbered(flow())
        new[0].text = quoted.replacingOccurrences(of: "« il", with: "il").replacingOccurrences(of: "tramonto »", with: "tramonto")
        XCTAssertEqual(moved([("a1", wordIndex("«"), wordIndex("»"))], to: new).words, ["il faro si accende al tramonto"])
        // Due segni di fila nella lettura nuova dove prima ce n'era uno: se ne rimette uno.
        new[0].text = quoted.replacingOccurrences(of: "disse: «", with: "disse: — «")
        XCTAssertEqual(moved([("a1", wordIndex("«"), wordIndex("tramonto"))], to: new).words, ["« il faro si accende al tramonto"])
    }

    /// Una sottolineatura su più elementi che passa su un fregio: i tratti con le lettere si ritrovano, e il fregio torna se c'è ancora.
    func test_acrossAnElementOfSignsOnly_theOthersAreKept() {
        let last = WordTokenizer.words(quoted).count - 1
        let spans = [("a1", wordIndex("—"), last), ("a2", 0, 2), ("a3", 0, 5)]
        let r = moved(spans, to: renumbered(flow()))
        XCTAssertEqual(r.report.underlinesRelocated, 1, "\(r.report.details)")
        XCTAssertEqual(r.words, ["— come ogni sera — a contare le barche.", "* * *", "La mattina dopo il lago era"])
        // Il fregio non c'è più: restano gli altri due.
        XCTAssertEqual(moved(spans, to: renumbered(flow()).filter { $0.text != "* * *" }).words,
                       ["— come ogni sera — a contare le barche.", "La mattina dopo il lago era"])
        // Il fregio al principio della sottolineatura, e alla fine.
        XCTAssertEqual(moved([("a2", 1, 2), ("a3", 0, 2)], to: renumbered(flow())).words, ["* *", "La mattina dopo"])
        XCTAssertEqual(moved([("a1", last - 1, last), ("a2", 0, 1)], to: renumbered(flow())).words, ["le barche.", "* *"])
    }

    /// Una sottolineatura di soli segni non ha niente da cui ritrovarsi: si dichiara, non si indovina. E un testo sparito resta sparito.
    func test_onlySigns_orTextGone_isDeclaredLost() {
        let only = moved([("a2", 0, 2)], to: renumbered(flow()))
        XCTAssertEqual(only.report.underlinesWithoutAnchor, 1)
        XCTAssertEqual(only.underline.isOrphan, true)
        var new = renumbered(flow()); new.removeFirst()
        let gone = moved([("a1", wordIndex("«"), wordIndex("»")), ("a2", 0, 2), ("a3", 0, 5)], to: new)
        XCTAssertEqual(gone.report.underlinesOrphaned, 1)
        XCTAssertEqual(gone.underline.isOrphan, true)
    }

    /// Il conio non si ripete a ogni apertura per un tratto di soli segni, e una libreria scritta prima si legge com'è.
    func test_mintingSettles_andOldDataDecodes() throws {
        let u = Underline(id: "u", spans: [UnderlineSpan(segmentId: "a2", startWord: 0, endWord: 2), UnderlineSpan(segmentId: "a3", startWord: 0, endWord: 1)],
                          preview: "", createdAt: Date())
        let index = ContentAnchorIndex(segments: flow())
        let first = AnnotationReanchoring.mintMissingAnchors(bookmarks: [], underlines: [u], readingPosition: 0, readingAnchor: nil, in: index)
        let second = AnnotationReanchoring.mintMissingAnchors(bookmarks: [], underlines: first.underlines, readingPosition: 0,
                                                              readingAnchor: first.readingAnchor, in: index)
        XCTAssertEqual(second.minted, 0, "la seconda apertura non riscrive la libreria")
        let old = #"{"segmentId":"a3","startWord":0,"endWord":1}"#
        XCTAssertEqual(try JSONDecoder().decode(UnderlineSpan.self, from: Data(old.utf8)), UnderlineSpan(segmentId: "a3", startWord: 0, endWord: 1))
    }
}
