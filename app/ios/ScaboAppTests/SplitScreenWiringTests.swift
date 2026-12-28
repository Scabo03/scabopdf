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
    /// comparse. `saved` riceve il punto che ciascuna metà ricorda; `appearing` si chiama quando sono disposte ma non ancora comparse.
    private func showSplit(at places: [Int], regime: ParallelizationRegime = .autonomous, subRegime: LinkSubRegime = .followPage,
                           counts: [Int] = [80, 80], appearing: ([ContinuousReadingViewController]) -> Void = { _ in },
                           saved: @escaping (_ half: Int, _ index: Int) -> Void = { _, _ in }) -> [ContinuousReadingViewController] {
        let halves = places.enumerated().map { half, place in
            let segments = (0..<counts[half]).map {
                ContentSegment(id: "s\($0)", role: $0 % 10 == 0 ? "HEADING_1" : "BODY",
                               text: "Paragrafo \($0): la barca risale il fiume fino al mulino, scarica la farina "
                                   + "e torna al porto; poi riparte, e la sera è di nuovo al mulino.", lengthCategory: "", acousticIntro: "")
            }
            let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count)
            return ContinuousReadingViewController(
                content: content, initialReadingPosition: place, onPositionChanged: { saved(half, $0) }, sourcePageCount: 8,
                showOriginalPages: true, sourcePage: { Int($0.dropFirst()).map { $0 / 10 + 1 } }, doctrineContent: content,
                embedded: true)
        }
        let window = sceneWindow(width: 1194, height: 834)
        window.rootViewController = SplitScreenViewController.makeForTesting(
            left: halves[0], right: halves[1],
            split: SplitState(leftDocumentId: "a", rightDocumentId: "b", regime: regime, subRegime: subRegime))
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        appearing(halves)
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))   // le comparse arrivano nel giro seguente
        return halves
    }

    /// Una scorsa col dito, finché l'elemento dato è in cima. Con `stopping` falso il testo corre ancora: la vista ha detto dov'è, e non che si
    /// è fermata.
    private func scroll(_ half: ContinuousReadingViewController, to index: Int, stopping: Bool = true) throws {
        let text = half.textContainer, collection = text.subviews.compactMap { $0 as? UICollectionView }[0]
        let frame = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: index, section: 0))).frame
        collection.delegate?.scrollViewWillBeginDragging?(collection)
        collection.contentOffset.y = frame.minY - collection.adjustedContentInset.top
        text.layoutIfNeeded()
        if stopping { collection.delegate?.scrollViewDidEndDecelerating?(collection) } else { text.onUserScroll?(index) }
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
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [25, 5])
        XCTAssertEqual(saved, [:])
        texts[0].cellDidBecomeFocused(index: 40, segment: texts[0].currentSegments[40])
        texts[1].layoutIfNeeded()
        XCTAssertEqual(texts[1].topVisibleElementIndexForTesting, 40)
        XCTAssertEqual(saved, [0: 40])
    }

    /// Con VoiceOver lo split si apre con ogni libro al suo punto, e lì c'è la cella su cui posare il cursore. Prima le celle erano quelle
    /// dell'inizio: il cursore si posava sulla prima, e l'inizio si salvava al posto del punto vero (23 dicembre 2026).
    func test_bothHalvesAreAtTheirPlace_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        var saved = [Int: Int]()
        let halves = showSplit(at: [30, 45], appearing: {
            // VoiceOver si posa da sé già qui, prima di `viewDidAppear`.
            XCTAssertEqual($0.map(\.textContainer.topVisibleElementIndexForTesting), [30, 45], "già mentre lo split compare")
        }, saved: { saved[$0] = $1 }), texts = halves.map(\.textContainer)
        let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [30, 45])
        XCTAssertTrue(split.focusTargetForTesting(texts[0]) as? NSObject === texts[0].element(atIndex: 30), "il cursore va al punto")
        XCTAssertEqual(saved, [:], "aprire non salva niente")
        // Una metà scivolata via dal suo punto: entrandoci ci si ritorna.
        texts[1].subviews.compactMap { $0 as? UICollectionView }[0].contentOffset.y = 0
        texts[1].layoutIfNeeded()
        XCTAssertEqual(texts[1].topVisibleElementIndexForTesting, 0)
        let target = split.focusTargetForTesting(texts[1]) as? NSObject
        XCTAssertNotNil(target)
        XCTAssertEqual(texts[1].topVisibleElementIndexForTesting, 45, "il punto torna sullo schermo")
        XCTAssertTrue(target === texts[1].element(atIndex: 45), "il cursore va al punto, non all'inizio")
    }

    /// Un punto nell'ultima schermata del libro non può stare in cima, e VoiceOver, che si posa da sé mentre lo split compare, ne prende uno
    /// prima: il punto resta il suo, e la metà collegata non si muove.
    func test_aPlaceInTheLastScreen_staysTheSame_whenVoiceOverLandsBeforeIt() throws {
        assumeVoiceOverIsOn()
        var landed = -1
        let halves = showSplit(at: [71, 5], regime: .partial, subRegime: .followLevel, counts: [72, 80], appearing: { halves in
            let text = halves[0].textContainer
            landed = text.topVisibleElementIndexForTesting ?? -1
            text.cellDidBecomeFocused(index: landed, segment: text.currentSegments[landed])
        }), texts = halves.map(\.textContainer)
        // Prima del titolo 70: se fosse dopo, sarebbe nella parte del punto, e l'altra metà starebbe ferma comunque.
        XCTAssertTrue((50..<70).contains(landed), "in cima all'ultima schermata c'è un elemento di prima: \(landed)")
        let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
        XCTAssertNotNil(texts[0].element(atIndex: 71))
        XCTAssertTrue(split.focusTargetForTesting(texts[0]) as? NSObject === texts[0].element(atIndex: 71), "il cursore va al punto")
        texts[0].cellDidBecomeFocused(index: 71, segment: texts[0].currentSegments[71])   // e VoiceOver ci si posa
        XCTAssertEqual(texts[1].currentReadingElementIndex, 5, "l'altra metà non si è mossa")
    }

    /// VoiceOver si accende con lo split aperto, e una metà è stata scorsa col dito: il cursore, entrandoci, va dov'è arrivata. Andava
    /// all'elemento a cui il libro si era aperto, che si salvava al posto del punto vero.
    func test_voiceOverTurnedOn_theCursorStartsWhereTheFingerLeftTheHalf() throws {
        var saved = [Int: Int]()
        let halves = showSplit(at: [30, 45]) { saved[$0] = $1 }, text = halves[1].textContainer
        try scroll(halves[1], to: 60)
        turnVoiceOver(on: true)
        let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
        XCTAssertNotNil(text.element(atIndex: 60))
        XCTAssertTrue(split.focusTargetForTesting(text) as? NSObject === text.element(atIndex: 60))
        XCTAssertEqual(halves.map(\.textContainer.currentReadingElementIndex), [30, 60])
        XCTAssertEqual(saved, [1: 60])
    }

    /// Lo stesso in Dottrina inline, dove il punto non si salva, e in Lettura continua se il testo corre ancora quando VoiceOver si accende. Sui
    /// dispositivi, accendendosi, VoiceOver può riportare all'inizio il testo e il suo cursore prima di dirlo all'app: il punto resta quello.
    func test_voiceOverTurnedOn_theCursorStartsFromTheLastElementSeen() throws {
        for resetFirst in [false, true] {
            let halves = showSplit(at: [30, 45]), texts = halves.map(\.textContainer)
            halves[0].switchLayoutForTesting(to: .doctrine)
            try scroll(halves[0], to: 50)
            try scroll(halves[1], to: 60, stopping: false)
            if resetFirst {
                assumeVoiceOverIsOn()
                for text in texts {
                    let collection = text.subviews.compactMap { $0 as? UICollectionView }[0]
                    collection.contentOffset.y = -collection.adjustedContentInset.top
                    text.layoutIfNeeded()
                }
                texts[0].cellDidBecomeFocused(index: 0, segment: texts[0].currentSegments[0])
                XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [0, 0], "il testo è tornato all'inizio")
            }
            turnVoiceOver(on: true)
            let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
            for (text, place) in zip(texts, [50, 60]) {
                XCTAssertNotNil(text.element(atIndex: place))
                XCTAssertTrue(split.focusTargetForTesting(text) as? NSObject === text.element(atIndex: place), "il cursore parte da \(place)")
            }
            XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [50, 60], "all'inizio prima dell'avviso: \(resetFirst)")
            turnVoiceOver(on: false)
        }
    }

    /// Tornati all'inizio, un'interruzione non riporta la metà dove l'aveva trovata l'interruzione prima.
    func test_interruption_atTheBeginning_forgetsTheOneBefore_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        let halves = showSplit(at: [30, 45]), text = halves[0].textContainer
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        try voiceOver(reaches: 0, in: halves[0], top: 0)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        XCTAssertEqual(text.currentReadingElementIndex, 0)
        XCTAssertEqual(text.topVisibleElementIndexForTesting, 0)
    }

    /// Con due metà collegate, passare col cursore a quella che segue non sposta quella che si lascia. Prima, allo stesso livello, andava avanti
    /// di altrettanti titoli a ogni passaggio, e il suo punto si salvava lì; con la stessa pagina tornava all'inizio della pagina.
    func test_linkedHalves_movingTheCursorToTheOther_leavesTheFirstWhereItWas_withVoiceOver() throws {
        for link in [LinkSubRegime.followLevel, .followPage] {
            var saved = [Int: Int]()
            let halves = showSplit(at: [5, 5], subRegime: link) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
            turnVoiceOver(on: true)
            try voiceOver(reaches: 5, in: halves[1], top: 0)
            try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.partial)
            try voiceOver(reaches: 5, in: halves[0], top: 0)
            try voiceOver(reaches: 23, in: halves[0], top: 21)
            let followed = try XCTUnwrap(texts[1].currentReadingElementIndex)
            XCTAssertGreaterThan(followed, 5, "la destra ha seguito: \(link)")
            try voiceOver(reaches: followed, in: halves[1], top: followed)   // si passa a destra, dov'è arrivata
            XCTAssertEqual(texts[0].currentReadingElementIndex, 23, "la sinistra resta dov'è: \(link)")
            try voiceOver(reaches: 23, in: halves[0], top: 21)   // e si torna a sinistra
            XCTAssertEqual(texts[1].currentReadingElementIndex, followed, "e la destra dov'era: \(link)")
            XCTAssertEqual(saved[0], 23, "\(link)")
            // Tornando all'inizio la destra ci torna anche lei, e passandoci la sinistra non si muove.
            try voiceOver(reaches: 0, in: halves[0], top: 0)
            XCTAssertEqual(texts[1].currentReadingElementIndex, 0, "\(link)")
            try voiceOver(reaches: 0, in: halves[1], top: 0)
            XCTAssertEqual(texts[0].currentReadingElementIndex, 0, "\(link)")
            // Da lì la destra si muove davvero, e la sinistra la segue.
            try voiceOver(reaches: 32, in: halves[1], top: 31)
            XCTAssertGreaterThan(try XCTUnwrap(texts[0].currentReadingElementIndex), 20, "\(link)")
            turnVoiceOver(on: false)
        }
    }

    /// Lo stesso col collegamento assoluto e due libri di lunghezza diversa: il più corto si ferma alla sua fine, e passandoci il più lungo
    /// tornava indietro fin lì.
    func test_absoluteLink_movingTheCursorToTheShorterBook_leavesTheLongerWhereItWas_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        var saved = [Int: Int]()
        let halves = showSplit(at: [5, 5], counts: [80, 50]) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
        try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
        try voiceOver(reaches: 70, in: halves[0], top: 69)
        XCTAssertEqual(texts[1].currentReadingElementIndex, 49, "il più corto è alla sua fine")
        try voiceOver(reaches: 49, in: halves[1], top: 46)
        XCTAssertEqual(texts[0].currentReadingElementIndex, 70)
        XCTAssertEqual(saved[0], 70)
        try voiceOver(reaches: 48, in: halves[1], top: 45)
        XCTAssertEqual(texts[0].currentReadingElementIndex, 48, "se il cursore si muove, l'altra segue")
    }

    /// Due libri collegati di lunghezza diversa, col cursore alla fine del più corto. Tornando da un'altra app VoiceOver si posa da sé su un
    /// elemento vicino (la fine non può stare in cima allo schermo): l'altra metà resta dov'è, e il cursore torna al suo punto. Prima il più
    /// lungo tornava indietro fin lì, e il suo punto si salvava lì.
    func test_absoluteLink_comingBackToTheApp_nobodyMoves_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        for lands in [46, 49] {   // si posa vicino, o subito al punto
            var saved = [Int: Int]()
            let halves = showSplit(at: [5, 5], counts: [80, 50]) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
            let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
            split.selectRegimeForTesting(.absolute)
            try voiceOver(reaches: 70, in: halves[0], top: 69)
            try voiceOver(reaches: 49, in: halves[1], top: 46)
            split.selectCommandingSide(.right)
            NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            texts[1].cellDidBecomeFocused(index: lands, segment: texts[1].currentSegments[lands])
            XCTAssertEqual(texts[0].currentReadingElementIndex, 70, "nessuno si è mosso")
            RunLoop.main.run(until: Date().addingTimeInterval(0.6))
            XCTAssertEqual(texts.map(\.currentReadingElementIndex), [70, 49])
            XCTAssertTrue(split.focusTargetForTesting(texts[1]) as? NSObject === texts[1].element(atIndex: 49), "il cursore torna al suo punto")
            if lands != 49 { texts[1].cellDidBecomeFocused(index: 49, segment: texts[1].currentSegments[49]) }   // e ci si posa
            XCTAssertEqual(saved[0], 70)
            XCTAssertEqual(saved[1], 49)
            // Da qui gli spostamenti contano di nuovo.
            try voiceOver(reaches: 48, in: halves[1], top: 45)
            XCTAssertEqual(texts[0].currentReadingElementIndex, 48, "se il cursore si muove, l'altra segue (\(lands))")
        }
    }

    /// Usciti di nuovo appena tornati, il punto è ancora quello di prima, non l'elemento dove VoiceOver si era posato da sé.
    func test_leavingAgainRightAfterComingBack_keepsThePlace_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        let halves = showSplit(at: [5, 5], counts: [80, 50]), texts = halves.map(\.textContainer)
        try voiceOver(reaches: 49, in: halves[1], top: 46)
        for _ in 0..<2 {
            NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            texts[1].cellDidBecomeFocused(index: 46, segment: texts[1].currentSegments[46])
        }
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        XCTAssertEqual(texts[1].currentReadingElementIndex, 49)
        // Finito il ritorno, si fotografa di nuovo il punto di adesso.
        try voiceOver(reaches: 30, in: halves[1], top: 30)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(0.6))
        XCTAssertEqual(texts[1].currentReadingElementIndex, 30)
    }

    /// Se il cursore, tornando, non è nel testo (è fra i comandi), l'attesa finisce da sé.
    func test_link_comingBackToTheControls_followsAgainAfterAMoment_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        let halves = showSplit(at: [5, 5]), texts = halves.map(\.textContainer)
        try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
        try voiceOver(reaches: 30, in: halves[0], top: 30)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        RunLoop.main.run(until: Date().addingTimeInterval(1.6))
        try voiceOver(reaches: 31, in: halves[0], top: 31)
        XCTAssertEqual(texts[1].currentReadingElementIndex, 31)
    }

    /// «Segui livello» arriva fino all'ultimo titolo del libro che segue; prima si fermava al penultimo.
    func test_followLevel_reachesTheLastHeading() throws {
        assumeVoiceOverIsOn()
        let halves = showSplit(at: [5, 5], regime: .partial, subRegime: .followLevel, counts: [80, 20]), texts = halves.map(\.textContainer)
        try voiceOver(reaches: 6, in: halves[0], top: 5)
        try voiceOver(reaches: 15, in: halves[0], top: 14)
        XCTAssertEqual(texts[1].currentReadingElementIndex, 10, "il secondo titolo, che è l'ultimo")
        try voiceOver(reaches: 25, in: halves[0], top: 24)
        XCTAssertEqual(texts[1].currentReadingElementIndex, 10, "oltre non ce n'è")
        // Chi è più avanti nell'ultima parte ci resta: tornava al titolo, e in un libro senza titoli all'inizio.
        try voiceOver(reaches: 17, in: halves[1], top: 15)
        try voiceOver(reaches: 35, in: halves[0], top: 34)
        XCTAssertEqual(texts[1].currentReadingElementIndex, 17, "il suo punto")
        let oneHeading = makeHalf()
        oneHeading.loadViewIfNeeded()
        XCTAssertEqual(oneHeading.textContainer.structuralUnitCount, 2, "ciò che sta prima del titolo, e il titolo")
    }

    /// Chi torna all'inizio col dito e poi accende VoiceOver riparte dall'inizio, in ogni Layout. Prima l'ancora ignorava lo zero, e il cursore
    /// tornava all'ultimo punto lontano dall'inizio.
    func test_voiceOverTurnedOn_afterTheFingerWentBackToTheBeginning() throws {
        let halves = showSplit(at: [30, 45]), texts = halves.map(\.textContainer)
        halves[0].switchLayoutForTesting(to: .doctrine)
        for half in halves {
            try scroll(half, to: 50)
            try scroll(half, to: 0)
        }
        turnVoiceOver(on: true)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [0, 0])
        XCTAssertEqual(texts.map(\.currentReadingElementIndex), [0, 0])
        turnVoiceOver(on: false)
    }

    /// Lo stesso con due libri collegati: chi riporta il primo all'inizio, col dito o toccando la cima dello schermo, ci porta anche il secondo.
    /// Prima, acceso VoiceOver, il secondo tornava al suo vecchio punto (28 dicembre 2026).
    func test_voiceOverTurnedOn_afterTheFingerWentBackToTheBeginning_bothLinkedHalvesAreThere() throws {
        for isATap in [false, true] {
            let halves = showSplit(at: [5, 5]), texts = halves.map(\.textContainer)
            try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
            try scroll(halves[0], to: 30)
            XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [30, 30])
            if isATap {
                let leader = texts[0].subviews.compactMap { $0 as? UICollectionView }[0]
                _ = leader.delegate?.scrollViewShouldScrollToTop?(leader)
                leader.contentOffset.y = -leader.adjustedContentInset.top
                texts[0].layoutIfNeeded()
                leader.delegate?.scrollViewDidScrollToTop?(leader)
            } else {
                try scroll(halves[0], to: 0)
            }
            turnVoiceOver(on: true)
            XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [0, 0], "col tocco: \(isATap)")
            XCTAssertEqual(texts.map(\.currentReadingElementIndex), [0, 0], "col tocco: \(isATap)")
            turnVoiceOver(on: false)
        }
    }

    /// VoiceOver acceso mentre si è fuori dall'app: al ritorno si posa da sé vicino al punto, prima o dopo che l'app sia di nuovo attiva, e la
    /// metà collegata resta dov'è (28 dicembre 2026).
    func test_absoluteLink_voiceOverTurnedOnOutsideTheApp_nobodyMoves() throws {
        for landsBefore in [false, true] {
            var saved = [Int: Int]()
            let halves = showSplit(at: [5, 5], counts: [80, 50]) { saved[$0] = $1 }, texts = halves.map(\.textContainer)
            let split = try XCTUnwrap(halves[0].parent as? SplitScreenViewController)
            try scroll(halves[1], to: 30)
            try scroll(halves[0], to: 60)
            split.selectRegimeForTesting(.absolute)
            split.selectCommandingSide(.right)
            NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
            assumeVoiceOverIsOn()
            NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
            func land(on index: Int) { texts[1].cellDidBecomeFocused(index: index, segment: texts[1].currentSegments[index]) }
            if landsBefore { land(on: 28) }
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            if !landsBefore { land(on: 28) }
            XCTAssertEqual(texts[0].currentReadingElementIndex, 60, "nessuno si è mosso, prima: \(landsBefore)")
            RunLoop.main.run(until: Date().addingTimeInterval(0.6))
            XCTAssertEqual(texts.map(\.currentReadingElementIndex), [60, 30], "prima: \(landsBefore)")
            land(on: 30)
            XCTAssertEqual(saved[0], 60)
            try voiceOver(reaches: 29, in: halves[1], top: 29)
            XCTAssertEqual(texts[0].currentReadingElementIndex, 29, "se il cursore si muove, l'altra segue, prima: \(landsBefore)")
            VoiceOver.assumedByTests = nil
        }
    }

    /// Due libri collegati, e la persona riporta il primo indietro un passo alla volta, col cursore di VoiceOver: il secondo la segue, e quello è
    /// il suo punto. Spento e riacceso VoiceOver, o usciti dall'app e tornati, sono ancora lì tutti e due, all'inizio o più avanti.
    func test_linkedHalves_steppingBackWithTheCursor_bothKeepTheirPlace() throws {
        for (way, last) in [("spento e riacceso", 0), ("spento e riacceso", 2), ("uscita e ritorno", 0)] {
            assumeVoiceOverIsOn()
            let halves = showSplit(at: [5, 5]), texts = halves.map(\.textContainer)
            try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
            for i in stride(from: 3, through: last, by: -1) { try voiceOver(reaches: i, in: halves[0], top: i) }
            XCTAssertEqual(texts.map(\.currentReadingElementIndex), [last, last], way)
            if way == "uscita e ritorno" {
                NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
                NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
                RunLoop.main.run(until: Date().addingTimeInterval(0.6))
            } else {
                turnVoiceOver(on: false)
                turnVoiceOver(on: true)
            }
            XCTAssertEqual(texts.map(\.currentReadingElementIndex), [last, last], way)
            turnVoiceOver(on: false)
        }
    }

    /// Come a schermo intero: si parte dal secondo elemento, si scorre lontano, e mentre il testo corre ancora VoiceOver si accende e cade
    /// all'inizio prima di dirlo.
    func test_voiceOverWhileTheTextStillRuns_fromTheSecondElement() throws {
        for start in [2, 1] {
            let halves = showSplit(at: [start, 5]), text = halves[0].textContainer
            try scroll(halves[0], to: 40, stopping: false)
            assumeVoiceOverIsOn()
            text.cellDidBecomeFocused(index: 0, segment: text.currentSegments[0])
            NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
            XCTAssertEqual(text.currentReadingElementIndex, 40, "partiti da \(start)")
            VoiceOver.assumedByTests = nil
        }
    }

    /// VoiceOver, accendendosi, può riportare all'inizio una metà prima di dirlo all'app, e la metà collegata la segue: ritrovano tutte e due il
    /// loro punto. Quello zero alla metà che segue non l'ha chiesto la persona.
    func test_voiceOverTurnedOn_afterTheLeaderWentBackByItself_bothLinkedHalvesAreAtTheirPlace() throws {
        let halves = showSplit(at: [5, 5]), texts = halves.map(\.textContainer)
        try scroll(halves[0], to: 30)
        try scroll(halves[1], to: 45)
        try XCTUnwrap(halves[0].parent as? SplitScreenViewController).selectRegimeForTesting(.absolute)
        let leader = texts[0].subviews.compactMap { $0 as? UICollectionView }[0]
        leader.contentOffset.y = -leader.adjustedContentInset.top
        texts[0].layoutIfNeeded()
        leader.delegate?.scrollViewDidScrollToTop?(leader)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [0, 0], "la destra ha seguito")
        turnVoiceOver(on: true)
        XCTAssertEqual(texts.map(\.topVisibleElementIndexForTesting), [30, 45])
        XCTAssertEqual(texts.map(\.currentReadingElementIndex), [30, 45])
        turnVoiceOver(on: false)
    }

    /// Spento VoiceOver, ogni metà mostra il suo punto di lettura anche se con VoiceOver acceso era scivolata via: altrimenti la prima scorsa
    /// avrebbe salvato dov'era scivolata.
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
