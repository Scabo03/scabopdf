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

    /// Due metà di ottanta elementi (pagine da dieci, ciascuna con un titolo in testa), aperte ai punti dati, in una finestra dell'app e già
    /// comparse. `saved` riceve il punto che ciascuna metà ricorda.
    private func showSplit(at places: [Int], subRegime: LinkSubRegime = .followPage,
                           saved: @escaping (_ half: Int, _ index: Int) -> Void = { _, _ in }) -> [ContinuousReadingViewController] {
        let segments = (0..<80).map {
            ContentSegment(id: "s\($0)", role: $0 % 10 == 0 ? "HEADING_1" : "BODY",
                           text: "Paragrafo \($0): la barca risale il fiume fino al mulino, scarica la farina "
                               + "e torna al porto; poi riparte, e la sera è di nuovo al mulino.", lengthCategory: "", acousticIntro: "")
        }
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count)
        let halves = places.enumerated().map { half, place in
            ContinuousReadingViewController(
                content: content, initialReadingPosition: place, onPositionChanged: { saved(half, $0) }, sourcePageCount: 8,
                showOriginalPages: true, sourcePage: { Int($0.dropFirst()).map { $0 / 10 + 1 } }, doctrineContent: content,
                embedded: true)
        }
        let window = sceneWindow(width: 1194, height: 834)
        window.rootViewController = SplitScreenViewController.makeForTesting(
            left: halves[0], right: halves[1], split: SplitState(leftDocumentId: "a", rightDocumentId: "b", subRegime: subRegime))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))   // le comparse arrivano nel giro seguente
        return halves
    }

    /// Una scorsa col dito, finché l'elemento dato è in cima.
    private func scroll(_ half: ContinuousReadingViewController, to index: Int) throws {
        let text = half.textContainer, collection = text.subviews.compactMap { $0 as? UICollectionView }[0]
        let frame = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: index, section: 0))).frame
        collection.delegate?.scrollViewWillBeginDragging?(collection)
        collection.contentOffset.y = frame.minY - collection.adjustedContentInset.top
        text.layoutIfNeeded()
        collection.delegate?.scrollViewDidEndDecelerating?(collection)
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

    /// Con le metà collegate l'altra segue anche chi scorre col dito (§§ 11.4 e 11.5), e ricorda dove è arrivata (§ 11.9). Prima seguiva solo
    /// il cursore di VoiceOver.
    func test_linkedHalf_followsTheFinger_withoutVoiceOver() throws {
        let links: [(regime: ParallelizationRegime, sub: LinkSubRegime, follower: Int)] = [
            (.absolute, .followPage, 40),   // lo stesso elemento
            (.partial, .followPage, 40),    // la stessa pagina, la quinta
            (.partial, .followLevel, 60),   // quattro titoli più avanti, da dove si trovava: dal terzo al settimo
        ]
        for link in links {
            var saved = [Int: Int]()
            let halves = showSplit(at: [5, 5], subRegime: link.sub) { saved[$0] = $1 }
            try scroll(halves[1], to: 25)
            let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
            split.selectRegimeForTesting(link.regime)
            try scroll(halves[0], to: 40)
            XCTAssertEqual(halves.map(\.textContainer.topVisibleElementIndexForTesting), [40, link.follower], "\(link)")
            XCTAssertEqual(saved, [0: 40, 1: link.follower], "\(link)")
        }
    }

    /// Scelto il collegamento, le due metà restano dove sono finché una non si muove: lasciare l'app non è muoversi. Prima la destra saltava
    /// all'elemento della sinistra, e il suo punto si perdeva.
    func test_linkedHalves_stayUntilOneMoves_withoutVoiceOver() throws {
        var saved = [Int: Int]()
        let halves = showSplit(at: [5, 5]) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
        try scroll(halves[0], to: 40)
        try scroll(halves[1], to: 25)
        try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [40, 25])
        XCTAssertEqual(saved, [0: 40, 1: 25])
        try scroll(halves[1], to: 50)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [50, 50], "ora la destra si è mossa")
        XCTAssertEqual(saved, [0: 50, 1: 50])
    }

    /// Con VoiceOver comanda il suo cursore, com'è sempre stato: una scorsa con tre dita non porta con sé l'altra metà e non salva.
    func test_linkedHalf_followsTheCursor_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        var saved = [Int: Int]()
        let halves = showSplit(at: [5, 5]) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
        try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
        try scroll(halves[0], to: 25)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [25, 0])
        XCTAssertEqual(saved, [:])
        texts[0].cellDidBecomeFocused(index: 40, segment: texts[0].currentSegments[40])
        texts[1].layoutIfNeeded()
        XCTAssertEqual(texts[1].topVisibleElementIndexForTesting, 40)
        XCTAssertEqual(saved, [0: 40])
    }

    /// Spento VoiceOver, ogni metà mostra il suo punto di lettura. Con VoiceOver lo split non scorre fino al punto salvato della metà
    /// ancora mai toccata: chi passava alla lettura con gli occhi l'avrebbe trovata all'inizio, e la prima scorsa l'avrebbe salvato.
    func test_voiceOverTurnedOff_bothHalvesShowTheirPlace() {
        let halves = showSplit(at: [30, 45]), texts = halves.map(\.textContainer)
        for (half, text) in zip(halves, texts) {
            text.subviews.compactMap { $0 as? UICollectionView }[0].contentOffset.y = 0   // com'è con VoiceOver acceso
            text.layoutIfNeeded()
            half.updatePageIndicatorForTesting()
        }
        let pages = { halves.map { $0.interfaceContainerForTesting.originalPageLabel.text } }
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [0, 0])
        XCTAssertEqual(pages(), ["1 di 8", "1 di 8"])
        NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [30, 45])
        XCTAssertEqual(pages(), ["4 di 8", "5 di 8"])
    }

    private func turnVoiceOver(on: Bool) {
        if on { assumeVoiceOverIsOn() } else { VoiceOver.assumedByTests = nil }
        NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
    }

    /// Il cursore di VoiceOver arriva a un elemento, e il testo scorre da sé finché in cima c'è `top`.
    private func voiceOver(reaches index: Int, in half: ContinuousReadingViewController, top: Int) throws {
        let text = half.textContainer, collection = text.subviews.compactMap { $0 as? UICollectionView }[0]
        let frame = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: top, section: 0))).frame
        text.cellDidBecomeFocused(index: index, segment: text.currentSegments[index])
        collection.contentOffset.y = frame.minY - collection.adjustedContentInset.top
        text.window?.layoutIfNeeded()   // anche l'altra metà, che può aver seguito
        collection.delegate?.scrollViewDidEndScrollingAnimation?(collection)
    }

    /// Una metà lasciata col dito, e non toccata mentre VoiceOver era acceso, resta dov'è. Prima, spento VoiceOver, tornava all'elemento a cui
    /// si era aperta, e la scorsa dopo salvava lì.
    func test_voiceOverTurnedOff_leavesAHalfWhereTheFingerLeftIt() throws {
        var saved = [Int: Int]()
        let halves = showSplit(at: [30, 45]) { saved[$0] = $1 }
        try scroll(halves[1], to: 60)
        turnVoiceOver(on: true)
        try voiceOver(reaches: 31, in: halves[0], top: 30)
        turnVoiceOver(on: false)
        XCTAssertEqual(halves.map(\.textContainer.topVisibleElementIndexForTesting), [30, 60])
        XCTAssertEqual(halves.map { $0.interfaceContainerForTesting.originalPageLabel.text }, ["4 di 8", "7 di 8"])
        XCTAssertEqual(saved, [0: 31, 1: 60])
    }

    /// VoiceOver che scorre da sé per arrivare a un elemento non sposta il punto: spento, resta quello del suo cursore. Prima, lasciando l'app,
    /// diventava il primo elemento sullo schermo.
    func test_voiceOverTurnedOff_thePlaceIsWhereItsCursorWas() throws {
        var saved = [Int: Int]()
        let halves = showSplit(at: [5, 5]) { saved[$0] = $1 }
        turnVoiceOver(on: true)
        try voiceOver(reaches: 20, in: halves[0], top: 18)
        turnVoiceOver(on: false)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertEqual(saved, [0: 20])
        XCTAssertEqual(halves[0].interfaceContainerForTesting.originalPageLabel.text, "3 di 8")
    }

    /// Con VoiceOver acceso il testo scivola quando si gira lo schermo. Spento, ogni metà mostra di nuovo il suo punto: dov'era il cursore, o
    /// dove l'aveva lasciata il dito. Prima la seconda restava dov'era scivolata, e lasciando l'app si salvava lì.
    func test_voiceOverTurnedOff_afterTheTextSlid_bothHalvesShowTheirPlace() throws {
        var saved = [Int: Int]()
        let halves = showSplit(at: [5, 5]) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
        try scroll(halves[1], to: 60)
        turnVoiceOver(on: true)
        try voiceOver(reaches: 40, in: halves[0], top: 38)
        for text in texts {
            text.subviews.compactMap { $0 as? UICollectionView }[0].contentOffset.y = 0
            text.layoutIfNeeded()
        }
        turnVoiceOver(on: false)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [40, 60])
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        XCTAssertEqual(saved, [0: 40, 1: 60])
    }

    /// Spegnere e riaccendere VoiceOver non sposta la metà che segue: gli spostamenti si contano ancora dall'ultimo elemento del cursore.
    func test_linkedHalf_staysWhereItWas_whenVoiceOverGoesOffAndOn() throws {
        let halves = showSplit(at: [5, 5], subRegime: .followLevel), right = halves[1].textContainer
        try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.partial)
        turnVoiceOver(on: true)
        try voiceOver(reaches: 20, in: halves[0], top: 14)
        XCTAssertEqual(right.topVisibleElementIndexForTesting, 20, "due titoli più avanti, come la sinistra")
        turnVoiceOver(on: false)
        turnVoiceOver(on: true)
        try voiceOver(reaches: 21, in: halves[0], top: 14)
        XCTAssertEqual(right.topVisibleElementIndexForTesting, 20)
    }

    func test_moveDivider_updatesFraction() {
        let vc = makeSplit()
        let before = vc.splitStateForTesting.dividerFraction
        vc.moveDividerForTesting(towards: .right)
        XCTAssertEqual(vc.splitStateForTesting.dividerFraction, before + SplitState.fractionStep, accuracy: 0.0001)
    }
}
