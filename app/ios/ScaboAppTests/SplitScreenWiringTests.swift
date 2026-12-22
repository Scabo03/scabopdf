//
//  SplitScreenWiringTests.swift
//  ScaboAppTests
//
//  Smoke test STRUTTURALE dello split screen (§ 11): che il view controller si costruisca, impagini
//  le due metà + barra + linea senza crash, esponga i SEI container, che lo scrub cicli fra loro, e
//  che i comandi di regime (§ 11.4) e di spostamento linea (§ 11.7) aggiornino lo stato.
//
//  Onestà: il Simulator NON certifica il comportamento VoiceOver reale (sigillo dei container, fuoco
//  unico, scrub sotto le dita), i gesti, né la memoria dei due volumi vivi sul device — tutto ciò
//  resta collaudo device. Qui si verifica solo la struttura e il cablaggio dei comandi.
//

import UIKit
import XCTest

@testable import ScaboApp
import ScaboChain
import ScaboCore

final class SplitScreenWiringTests: XCTestCase {

    private func makeHalf() -> ContinuousReadingViewController {
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: [
            ContentSegment(id: "s0", role: "HEADING_1", text: "Capo I", lengthCategory: "", acousticIntro: ""),
            ContentSegment(id: "s1", role: "BODY", text: "Primo comma del testo.", lengthCategory: "", acousticIntro: ""),
            ContentSegment(id: "s2", role: "BODY", text: "Secondo comma del testo.", lengthCategory: "", acousticIntro: ""),
        ])], totalSegments: 3)
        // documentId vuoto → nessuna interazione con lo store (metà "di prova").
        return ContinuousReadingViewController(content: content, embedded: true)
    }

    private func makeSplit() -> SplitScreenViewController {
        let vc = SplitScreenViewController.makeForTesting(
            left: makeHalf(), right: makeHalf(),
            split: SplitState(leftDocumentId: "a", rightDocumentId: "b"))
        vc.view.frame = CGRect(x: 0, y: 0, width: 1194, height: 834)
        vc.loadViewIfNeeded()
        vc.view.layoutIfNeeded()
        return vc
    }

    override func tearDown() {
        // Lo split VC scrive lo stato nello store al viewDidLoad; ripulisci per non lasciare residui.
        LibraryService.shared.store.setSplitState(nil)
        super.tearDown()
    }

    func test_splitScreen_composesSixContainers_withoutCrash() {
        let vc = makeSplit()
        XCTAssertEqual(vc.orderedContainerCountForTesting, 6, "testo A, barra A, split, barra B, testo B, linea")
        XCTAssertEqual(vc.activeContainerIndexForTesting, 0, "all'ingresso comanda la metà sinistra (testo A)")
    }

    func test_scrub_cyclesThroughAllContainers_andWraps() {
        let vc = makeSplit()
        var seen: [Int] = [vc.activeContainerIndexForTesting]
        for _ in 0..<6 { vc.advanceActiveForTesting(); seen.append(vc.activeContainerIndexForTesting) }
        XCTAssertEqual(seen, [0, 1, 2, 3, 4, 5, 0], "lo scrub cicla i sei container e torna all'inizio")
    }

    func test_selectRegime_updatesState() {
        let vc = makeSplit()
        vc.selectRegimeForTesting(.absolute)
        XCTAssertEqual(vc.splitStateForTesting.regime, .absolute)
        vc.selectRegimeForTesting(.partial)
        XCTAssertEqual(vc.splitStateForTesting.regime, .partial)
    }

    // MARK: Chi legge con gli occhi (giro «verifiche e rifiniture», 22 dicembre 2026)

    /// Due metà di ottanta paragrafi, aperte ai punti dati, in una finestra dell'app e già comparse.
    private func showSplit(at places: [Int]) -> [ContinuousReadingViewController] {
        let segments = (0..<80).map {
            ContentSegment(id: "s\($0)", role: "BODY", text: "Paragrafo \($0): la barca risale il fiume fino al mulino, scarica la farina "
                               + "e torna al porto; poi riparte, e la sera è di nuovo al mulino.", lengthCategory: "", acousticIntro: "")
        }
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count)
        let halves = places.map {
            ContinuousReadingViewController(content: content, initialReadingPosition: $0, doctrineContent: content, embedded: true)
        }
        let window = sceneWindow(width: 1194, height: 834)
        window.rootViewController = SplitScreenViewController.makeForTesting(
            left: halves[0], right: halves[1], split: SplitState(leftDocumentId: "a", rightDocumentId: "b"))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))   // le comparse arrivano nel giro seguente
        return halves
    }

    /// Lo split si apre con ogni libro al suo punto (§ 11.9). Prima si vedeva l'inizio, e la prima scorsa l'avrebbe salvato al posto del
    /// punto vero. Lo stesso tornando alla Lettura continua da un altro Layout.
    func test_bothHalvesAreAtTheirPlace_withoutVoiceOver() {
        let halves = showSplit(at: [30, 45])
        XCTAssertEqual(halves.map(\.textContainer.topVisibleElementIndexForTesting), [30, 45], "all'apertura")
        halves[1].switchLayoutForTesting(to: .doctrine)
        XCTAssertEqual(halves[1].textContainer.topVisibleElementIndexForTesting, 0, "la Dottrina inline comincia dall'inizio")
        halves[1].switchLayoutForTesting(to: .continuous)
        XCTAssertEqual(halves.map(\.textContainer.topVisibleElementIndexForTesting), [30, 45], "di nuovo in Lettura continua")
    }

    /// Usciti dall'app e tornati, le due metà sono com'erano. Prima tornavano all'ultimo fuoco, cioè al punto in cui lo split si era aperto.
    func test_interruption_leavesBothHalvesAsTheyWere_withoutVoiceOver() {
        let texts = showSplit(at: [5, 5]).map(\.textContainer)
        let collections = texts.map { text in text.subviews.compactMap { $0 as? UICollectionView }[0] }
        for (i, y) in [1234.0, 777.0].enumerated() {
            collections[i].setContentOffset(CGPoint(x: 0, y: y), animated: false)
            texts[i].layoutIfNeeded()
        }
        XCTAssertEqual(collections.map(\.contentOffset.y), [1234, 777])
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))   // la ripresa richiama il contenitore attivo dopo 0,4 secondi
        XCTAssertEqual(collections.map(\.contentOffset.y), [1234, 777], "le due metà sono dov'erano")
    }

    func test_moveDivider_updatesFraction() {
        let vc = makeSplit()
        let before = vc.splitStateForTesting.dividerFraction
        vc.moveDividerForTesting(towards: .right)
        XCTAssertEqual(vc.splitStateForTesting.dividerFraction, before + SplitState.fractionStep, accuracy: 0.0001)
    }
}
