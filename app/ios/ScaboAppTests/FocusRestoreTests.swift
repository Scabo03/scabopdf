//
//  FocusRestoreTests.swift
//  ScaboAppTests
//
//  Regressione dei due bug di navigazione/focus (build 25/26), che condividevano UNA radice: la
//  reading view raggiungeva una posizione non-iniziale SOLO via `UIAccessibility.post(.screenChanged)`
//  — che a VoiceOver spento non fa nulla ed è scavalcato dal reset automatico di VoiceOver. Il fix
//  instrada tutti i percorsi sul meccanismo SANO (scroll visivo indipendente da VoiceOver + fuoco).
//
//  MODELLO VERTICALE NATIVO (Fase 1 finestra scorrevole): non esistono più "pagine di visualizzazione"
//  orizzontali. La verifica "il ripristino ha scrollato al bersaglio, non a 0" usa due grandezze:
//  `topVisibleElementIndexForTesting` (proxy dello SCROLL: 0 = inizio, N = scrollato) e
//  `currentReadingElementIndex` (la posizione di lettura TRACCIATA). Il comportamento del FUOCO
//  VoiceOver resta collaudo device (il Simulator non riproduce VoiceOver).
//

import UIKit
import XCTest

@testable import ScaboApp
import ScaboCore

private final class SilentSignals: SignalPlaying {
    func play(_ signal: AudioSignal) {}
    func playLooping(_ signal: AudioSignal) {}
    func stop(_ signal: AudioSignal) {}
}

final class FocusRestoreTests: XCTestCase {

    private func manySegments(_ n: Int) -> [ContentSegment] {
        (0..<n).map {
            ContentSegment(id: "n\($0)", role: "BODY",
                           text: "Paragrafo \($0) con testo sufficiente a occupare più righe nella "
                               + "colonna stretta della pagina di prova.",
                           lengthCategory: "", acousticIntro: "")
        }
    }

    /// Una view resa in una FINESTRA (necessaria perché la collection materializzi celle, quindi
    /// perché `topVisibleElementIndexForTesting` sia significativo) con contenuto multi-schermata.
    private func multiPageView() -> (ContinuousReadingView, UIWindow) {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 320, height: 200))
        let window = sceneWindow(width: 320, height: 200)
        window.addSubview(view)
        window.makeKeyAndVisible()
        view.render(manySegments(40))
        view.layoutIfNeeded()
        return (view, window)
    }

    // MARK: - Bug 2: il salto al segnalibro SCROLLA al bersaglio (VoiceOver spento)

    func test_goToElement_scrollsToTargetPage_notToStart_withoutVoiceOver() {
        let (view, _) = multiPageView()
        XCTAssertTrue(view.contentSpansMultiplePages, "il banco deve estendersi oltre una schermata")
        XCTAssertEqual(view.topVisibleElementIndexForTesting, 0, "si parte dall'inizio")

        let target = view.elementCount - 1  // ultimo elemento: lontano dall'inizio
        view.goToElement(atIndex: target, focus: true)  // VoiceOver spento nel Simulator → solo scroll
        view.layoutIfNeeded()

        XCTAssertGreaterThan(view.topVisibleElementIndexForTesting ?? 0, 0, "NON è tornato a inizio file (bug 2)")
        XCTAssertEqual(view.currentReadingElementIndex, target, "posizione ricordata = bersaglio")
    }

    // MARK: - Ripristino della posizione iniziale alla riapertura (VoiceOver spento)

    private func makeReader(initial: Int) -> (ContinuousReadingViewController, UIWindow) {
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: manySegments(40))],
                                       totalSegments: 40)
        let vc = ContinuousReadingViewController(
            content: content, documentId: "", initialReadingPosition: initial, signalPlayer: SilentSignals())
        let window = sceneWindow(width: 320, height: 300)
        window.rootViewController = vc
        window.makeKeyAndVisible()
        vc.loadViewIfNeeded()
        vc.view.layoutIfNeeded()
        vc.viewDidAppear(false)  // scatena il ripristino della posizione iniziale
        return (vc, window)
    }

    func test_reopen_restoresSavedPosition_notStart_withoutVoiceOver() {
        let (vc, _) = makeReader(initial: 30)
        let rv = vc.textContainerForTesting
        rv.layoutIfNeeded()
        XCTAssertEqual(rv.currentReadingElementIndex, 30, "riapertura: posizione tracciata = salvata")
        XCTAssertGreaterThan(rv.topVisibleElementIndexForTesting ?? 0, 0, "scroll alla posizione, NON a inizio file")
    }

    // MARK: - Bug 1: dopo interruzione simulata, la posizione resta salvata (non torna a 0)

    func test_interruption_restoresSnapshot_notStart() {
        let (vc, _) = makeReader(initial: 30)
        let rv = vc.textContainerForTesting
        rv.layoutIfNeeded()
        XCTAssertEqual(rv.currentReadingElementIndex, 30)

        // Sospensione: si fotografa la posizione corrente (30).
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        spinMainLoop()

        // Interruzione: VoiceOver rispedisce a inizio file → simuliamo lo scroll a inizio.
        rv.revealElement(atIndex: 0)
        rv.layoutIfNeeded()
        XCTAssertEqual(rv.topVisibleElementIndexForTesting, 0, "reset simulato a inizio file")

        // Ripresa: il ripristino deve riportare alla posizione fotografata, NON a 0.
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        spinMainLoop()
        rv.layoutIfNeeded()

        XCTAssertEqual(rv.currentReadingElementIndex, 30, "ripristinato alla posizione salvata, non a 0 (bug 1)")
        XCTAssertGreaterThan(rv.topVisibleElementIndexForTesting ?? 0, 0)
    }

    /// Chi legge con gli occhi, tornando nell'app, ritrova lo schermo com'era: a metà di un paragrafo, e all'inizio del libro raggiunto col
    /// tocco in cima allo schermo. Prima il testo si spostava fino all'inizio del paragrafo (giro «verifiche e rifiniture», 22 dicembre 2026).
    func test_interruption_leavesTheScreenAsItWas_withoutVoiceOver() throws {
        let (vc, window) = makeReader(initial: 30)
        window.layoutIfNeeded()
        let rv = vc.textContainerForTesting
        let collection = rv.subviews.compactMap { $0 as? UICollectionView }[0]
        func leaveAndReturn() {
            NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
            spinMainLoop()
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            spinMainLoop()
            rv.layoutIfNeeded()
        }
        let twelfth = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: 12, section: 0))).frame
        collection.setContentOffset(CGPoint(x: 0, y: twelfth.minY + 30), animated: false)
        rv.layoutIfNeeded()
        rv.scrollViewDidEndDecelerating(collection)
        leaveAndReturn()
        XCTAssertEqual(collection.contentOffset.y, twelfth.minY + 30, accuracy: 1, "a metà del paragrafo 12")

        collection.setContentOffset(.zero, animated: false)
        rv.layoutIfNeeded()
        rv.scrollViewDidScrollToTop(collection)
        leaveAndReturn()
        XCTAssertEqual(collection.contentOffset.y, 0, accuracy: 1, "all'inizio del libro")
    }

    // MARK: - Chi legge con gli occhi: il punto è quello che vede (revisione delle cure del giro «verifiche e rifiniture», 22 dicembre 2026)

    /// Un libro di quattro pagine da dieci paragrafi, aperto al punto dato, e chi lo legge scorrendo col dito.
    private struct SightedReader {
        let vc: ContinuousReadingViewController
        let saved: () -> [Int]
        var text: ContinuousReadingView { vc.textContainerForTesting }
        var collection: UICollectionView { text.subviews.compactMap { $0 as? UICollectionView }[0] }
        var page: String? { vc.interfaceContainerForTesting.originalPageLabel.text }

        /// Una scorsa fino a trenta punti dentro l'elemento dato, che finisce come dice `stop` (di solito la spinta che si esaurisce).
        func scroll(into index: Int, stop: (UIScrollViewDelegate, UIScrollView) -> Void = { $0.scrollViewDidEndDecelerating?($1) }) {
            guard let delegate = collection.delegate,
                  let frame = collection.layoutAttributesForItem(at: IndexPath(item: index, section: 0))?.frame
            else { return XCTFail("l'elemento \(index) non c'è") }
            delegate.scrollViewWillBeginDragging?(collection)
            collection.setContentOffset(CGPoint(x: 0, y: frame.minY + 30), animated: false)
            text.layoutIfNeeded()
            stop(delegate, collection)
        }
    }

    private func sightedReader(initial: Int) -> SightedReader {
        var saved: [Int] = []
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: manySegments(40))], totalSegments: 40)
        let vc = ContinuousReadingViewController(
            content: content, initialReadingPosition: initial, onPositionChanged: { saved.append($0) }, sourcePageCount: 4,
            showOriginalPages: true, sourcePage: { Int($0.dropFirst()).map { $0 / 10 + 1 } }, doctrineContent: content,
            signalPlayer: SilentSignals())
        let window = sceneWindow(width: 320, height: 300)
        window.rootViewController = vc
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))   // la comparsa arriva nel giro seguente
        return SightedReader(vc: vc, saved: { saved })
    }

    /// «Chiudi la ricerca» e «Annulla» lasciano la lettura dov'è. Prima riportavano al punto in cui il libro si era aperto, e la scorsa dopo
    /// salvava quello.
    func test_leavingTheSearch_leavesTheScreenAsItWas_withoutVoiceOver() throws {
        let reader = sightedReader(initial: 30)
        reader.scroll(into: 12)
        let here = reader.collection.contentOffset.y
        reader.vc.endSearchForTesting()
        XCTAssertEqual(reader.collection.contentOffset.y, here, accuracy: 1, "«Chiudi la ricerca»")

        reader.scroll(into: 12)
        reader.vc.openSearch()
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        let search = try XCTUnwrap((reader.vc.presentedViewController as? UINavigationController)?.topViewController as? BookSearchViewController)
        search.cancelFromKeyboard()
        RunLoop.main.run(until: Date().addingTimeInterval(1))
        XCTAssertNil(reader.vc.presentedViewController, "la finestra è chiusa")
        XCTAssertEqual(reader.collection.contentOffset.y, here, accuracy: 1, "«Annulla»")
    }

    /// Un salto (qui a un risultato della ricerca) porta con sé il numero di pagina e il punto da ricordare. Prima restavano quelli di
    /// partenza fino alla prima scorsa. Riaprire il libro al suo punto, invece, non salva niente: nessuno si è ancora mosso.
    func test_aJump_movesThePageNumberAndTheSavedPlace_withoutVoiceOver() throws {
        let reader = sightedReader(initial: 30)
        XCTAssertEqual(reader.page, "4 di 4")
        XCTAssertEqual(reader.saved(), [], "riaprire non salva")
        let hit = try XCTUnwrap(reader.vc.searchSessionForTesting.searchNow("Paragrafo 7", wholeWord: true).hits.first)
        reader.vc.jumpToSearchHitForTesting(hit)
        XCTAssertEqual(reader.page, "1 di 4")
        XCTAssertEqual(reader.saved().last, 7)
    }

    /// Cambiando Layout il numero di pagina è quello di ciò che si vede, e il punto da ricordare resta.
    func test_changingLayout_movesThePageNumber_notTheSavedPlace_withoutVoiceOver() {
        let reader = sightedReader(initial: 30)
        reader.vc.switchLayoutForTesting(to: .doctrine)
        XCTAssertEqual(reader.page, "1 di 4", "la Dottrina inline comincia dall'inizio")
        reader.vc.switchLayoutForTesting(to: .continuous)
        XCTAssertEqual(reader.page, "4 di 4", "la Lettura continua riprende dov'era")
        XCTAssertEqual(reader.saved(), [])
    }

    /// Tornati nell'app si può scorrere subito, e il punto nuovo si salva. Prima, quando il testo era finito altrove, per un secondo e mezzo i
    /// salvataggi erano sospesi.
    func test_returningToTheApp_doesNotHoldTheSavedPlace_withoutVoiceOver() {
        let reader = sightedReader(initial: 30)
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        spinMainLoop()
        reader.collection.contentOffset = .zero
        reader.text.layoutIfNeeded()
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        spinMainLoop()
        XCTAssertEqual(reader.text.topVisibleElementIndexForTesting, 30, "il testo torna dov'era")
        reader.scroll(into: 12)
        XCTAssertEqual(reader.saved().last, 12)
    }

    /// Comunque finisca una scorsa, il punto è dove ci si ferma. Chiudere un libro senza averlo scorso non salva niente.
    func test_howeverAScrollEnds_thePlaceIsWhereItStops_withoutVoiceOver() {
        let reader = sightedReader(initial: 30), vc = reader.vc
        vc.viewWillDisappear(false)
        XCTAssertEqual(reader.saved(), [], "chiuso senza scorrere")
        let ends: [(name: String, stop: (UIScrollViewDelegate, UIScrollView) -> Void)] = [
            ("il dito si stacca da fermo", { $0.scrollViewDidEndDragging?($1, willDecelerate: false) }),
            ("la spinta si esaurisce", { $0.scrollViewDidEndDecelerating?($1) }),
            ("il tocco in cima allo schermo", { $0.scrollViewDidScrollToTop?($1) }),
            ("lo scorrimento animato degli altri aiuti di sistema", { $0.scrollViewDidEndScrollingAnimation?($1) }),
            ("il libro chiuso mentre la spinta corre ancora", { _, _ in vc.viewWillDisappear(false) }),
            ("l'app lasciata mentre la spinta corre ancora", { [self] _, _ in
                NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
                spinMainLoop()
            }),
        ]
        for (i, end) in ends.enumerated() {
            let index = 5 + 6 * i   // 5, 11, 17, 23, 29, 35
            reader.scroll(into: index, stop: end.stop)
            XCTAssertEqual(reader.saved().last, index, end.name)
            XCTAssertEqual(reader.page, "\(index / 10 + 1) di 4", end.name)
        }
        reader.scroll(into: 0)
        XCTAssertEqual(reader.saved().last, 0, "anche l'inizio è un punto")
        XCTAssertEqual(reader.page, "1 di 4")
    }

    /// Con VoiceOver acceso niente di tutto questo: il punto è il suo cursore, com'è sempre stato. Una scorsa con tre dita e un salto non
    /// salvano (salva il fuoco, quando arriva), e si torna al cursore anche se sullo schermo c'è altro.
    func test_thePlaceIsTheCursor_withVoiceOver() {
        assumeVoiceOverIsOn()
        let reader = sightedReader(initial: 30), vc = reader.vc, text = reader.text
        text.goToElement(atIndex: 7, focus: false)
        XCTAssertEqual(reader.saved(), [], "un salto aspetta il fuoco")
        text.cellDidBecomeFocused(index: 20, segment: text.currentSegments[20])
        let returns: [(name: String, act: () -> Void)] = [
            ("«Chiudi la ricerca»", { vc.endSearchForTesting() }),
            ("dal testo alla barra e ritorno", {
                _ = text.accessibilityPerformEscape()
                _ = vc.interfaceContainerForTesting.accessibilityPerformEscape()
            }),
            ("testo più grande", { text.changeTextSize(by: 1) }),
            ("lasciata l'app e tornati", { [self] in
                NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
                spinMainLoop()
                NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
                spinMainLoop()
            }),
        ]
        for back in returns {
            reader.scroll(into: 5)
            XCTAssertEqual(text.currentOrTopIndex, 20, "da qui partono i comandi, prima di: \(back.name)")
            back.act()
            text.layoutIfNeeded()
            XCTAssertEqual(text.topVisibleElementIndexForTesting, 20, back.name)
        }
        XCTAssertEqual(reader.saved(), [20])
    }

    // MARK: - L'inizio del libro è un punto, quando ci è tornata la persona (28 dicembre 2026)

    /// Chi torna all'inizio toccando la cima dello schermo, e poi accende VoiceOver, riparte dall'inizio; prima ripartiva dal vecchio punto. Il
    /// sistema, a quel tocco, chiede prima se si può. Senza la domanda può essere VoiceOver che si accende, e il punto resta quello di prima.
    func test_theTapAtTheTop_thenVoiceOver_startsFromTheBeginning() {
        for isATap in [true, false] {
            let reader = sightedReader(initial: 30)
            reader.scroll(into: 12)
            if isATap { XCTAssertEqual(reader.collection.delegate?.scrollViewShouldScrollToTop?(reader.collection), true) }
            reader.collection.contentOffset = .zero
            reader.text.layoutIfNeeded()
            reader.collection.delegate?.scrollViewDidScrollToTop?(reader.collection)
            XCTAssertEqual(reader.saved().last, 0)
            assumeVoiceOverIsOn()
            NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
            spinMainLoop()
            reader.text.layoutIfNeeded()
            XCTAssertEqual(reader.text.topVisibleElementIndexForTesting, isATap ? 0 : 12, "col tocco: \(isATap)")
            VoiceOver.assumedByTests = nil
        }
    }

    /// Con VoiceOver, un'interruzione arrivata sul primo elemento del libro lascia lì: ci si arriva un passo indietro alla volta, o con un
    /// comando. Prima riportava al punto dell'interruzione di prima. Ma se il cursore cade all'inizio da lontano, senza un comando, può essere
    /// VoiceOver che ci torna da sé: vale ancora il punto di prima.
    func test_interruption_onTheFirstElement_staysThere_withVoiceOver() {
        assumeVoiceOverIsOn()
        let reader = sightedReader(initial: 30), text = reader.text
        func land(on index: Int) { text.cellDidBecomeFocused(index: index, segment: text.currentSegments[index]) }
        func leaveAndReturn() -> Int? {
            NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
            spinMainLoop()
            NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
            spinMainLoop()
            text.layoutIfNeeded()
            if reader.vc.isProtectingReadingPositionForTesting, let here = text.currentReadingElementIndex { land(on: here) }
            RunLoop.main.run(until: Date().addingTimeInterval(1.6))     // finisce la protezione del punto
            return text.currentReadingElementIndex
        }
        let ways: [(name: String, act: () -> Void, expected: Int)] = [
            ("un passo indietro alla volta", { [2, 1, 0, 0].forEach(land) }, 0),
            ("un comando", { text.goToElement(atIndex: 0, focus: true); land(on: 0) }, 0),
            ("il cursore che cade all'inizio da sé", { land(on: 0) }, 20),
        ]
        for way in ways {
            land(on: 20)
            XCTAssertEqual(leaveAndReturn(), 20, "prima, da lontano")
            way.act()
            XCTAssertEqual(leaveAndReturn(), way.expected, way.name)
        }
    }

    // MARK: - Bug aperto: spegnere/riaccendere VoiceOver a metà lettura non torna a inizio file

    func test_voiceOverReactivation_protectsPosition_notPersistZero_andRestoresScroll() {
        var persisted: [Int] = []
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: manySegments(40))],
                                       totalSegments: 40)
        let vc = ContinuousReadingViewController(
            content: content, documentId: "", initialReadingPosition: 30,
            onPositionChanged: { persisted.append($0) }, signalPlayer: SilentSignals())
        let window = sceneWindow(width: 320, height: 300)
        window.rootViewController = vc
        window.makeKeyAndVisible()
        vc.loadViewIfNeeded()
        vc.view.layoutIfNeeded()
        vc.viewDidAppear(false)

        let rv = vc.textContainerForTesting
        rv.layoutIfNeeded()
        XCTAssertEqual(rv.currentReadingElementIndex, 30, "si legge a metà file")
        persisted.removeAll()

        // Riaccensione di VoiceOver: si apre la protezione sulla posizione reale (~30).
        vc.beginVoiceOverProtectionForTesting()
        XCTAssertTrue(vc.isProtectingReadingPositionForTesting)

        // VoiceOver rispedisce il fuoco a inizio file: emette onReadingPositionChanged(0).
        rv.cellDidBecomeFocused(index: 0, segment: rv.currentSegments[0])

        XCTAssertFalse(persisted.contains(0), "lo 0 spurio del reset NON viene mai persistito")
        XCTAssertEqual(rv.currentReadingElementIndex, 30, "posizione reale protetta, non inizio file")
        rv.layoutIfNeeded()
        XCTAssertGreaterThan(rv.topVisibleElementIndexForTesting ?? 0, 0, "scroll ri-portato alla posizione, non a 0")
    }

    // MARK: - Ordine del DEVICE: il reset azzera lo scroll PRIMA della notifica → l'ancora regge

    func test_deviceOrder_resetBeforeNotification_stickyAnchorSurvives_restoresToN() {
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: manySegments(40))],
                                       totalSegments: 40)
        let vc = ContinuousReadingViewController(
            content: content, documentId: "", initialReadingPosition: 30, signalPlayer: SilentSignals())
        let window = sceneWindow(width: 320, height: 300)
        window.rootViewController = vc
        window.makeKeyAndVisible()
        vc.loadViewIfNeeded()
        vc.view.layoutIfNeeded()
        vc.viewDidAppear(false)
        let rv = vc.textContainerForTesting
        rv.layoutIfNeeded()
        XCTAssertEqual(rv.currentReadingElementIndex, 30)

        // (1) IL RESET del device, PRIMA della notifica: VoiceOver porta scroll E fuoco a inizio file.
        rv.revealElement(atIndex: 0)                                 // scroll programmatico a inizio
        rv.cellDidBecomeFocused(index: 0, segment: rv.currentSegments[0])  // fuoco a 0 (non protetto ancora)
        rv.layoutIfNeeded()

        // Una lettura "dal vivo" ora darebbe 0 — MA l'ancora reale ha retto a 30 (è la differenza).
        XCTAssertEqual(rv.topVisibleElementIndexForTesting, 0, "lo scroll è a inizio file (reset simulato)")
        XCTAssertEqual(rv.currentReadingElementIndex, 0, "il fuoco è a inizio file")
        XCTAssertEqual(vc.stickyReadingPositionForTesting, 30,
                       "l'ancora reale NON è stata azzerata dal reset (indici 0 e scroll programmatico ignorati)")

        // (2) Ora arriva la notifica di riaccensione: si protegge/ripristina la posizione ANCORA (30).
        vc.beginVoiceOverProtectionForTesting()
        XCTAssertTrue(vc.isProtectingReadingPositionForTesting, "target=sticky>0 → protezione attiva")
        rv.layoutIfNeeded()

        XCTAssertEqual(rv.currentReadingElementIndex, 30, "ripristinato alla posizione reale, non a 0")
        XCTAssertGreaterThan(rv.topVisibleElementIndexForTesting ?? 0, 0)
    }

    // MARK: - Lo zero della persona e quello di VoiceOver (revisione del 29 dicembre 2026)

    /// Il libro si riapre sul secondo elemento, si scorre col dito fino al 20, e mentre il testo corre ancora si accende VoiceOver, che posa il
    /// cursore all'inizio PRIMA della notifica: vale il 20. Il secondo elemento non era del cursore, e lo zero non è un passo indietro.
    func test_voiceOverWhileTheTextStillRuns_fromTheSecondElement() {
        for start in [2, 1] {
            let reader = sightedReader(initial: start), text = reader.text
            reader.scroll(into: 20, stop: { _, _ in text.onUserScroll?(20) })
            XCTAssertEqual(reader.vc.stickyReadingPositionForTesting, 20)
            assumeVoiceOverIsOn()
            text.cellDidBecomeFocused(index: 0, segment: text.currentSegments[0])
            NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
            spinMainLoop()
            text.layoutIfNeeded()
            XCTAssertEqual(text.topVisibleElementIndexForTesting, 20, "partiti da \(start)")
            XCTAssertEqual(text.currentReadingElementIndex, 20, "partiti da \(start)")
            VoiceOver.assumedByTests = nil
        }
    }

    /// Chi è sul secondo elemento e accende VoiceOver ci resta, che il cursore cada all'inizio prima o dopo la notifica.
    func test_voiceOverTurnedOn_onTheSecondElement_staysThere() {
        for cursorFirst in [false, true] {
            let reader = sightedReader(initial: 1), text = reader.text
            assumeVoiceOverIsOn()
            func land() { text.cellDidBecomeFocused(index: 0, segment: text.currentSegments[0]) }
            if cursorFirst { land() }
            NotificationCenter.default.post(name: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil)
            if !cursorFirst { land() }
            spinMainLoop()
            text.layoutIfNeeded()
            XCTAssertEqual(text.currentReadingElementIndex, 1, "cursore prima: \(cursorFirst); salvati \(reader.saved())")
            VoiceOver.assumedByTests = nil
        }
    }

    /// Il cursore cade all'inizio da sé, da lontano; la persona passa ai comandi e torna al testo, o chiude la ricerca: non è andata all'inizio
    /// lei, e il suo punto resta quello di prima.
    func test_theCursorFellByItself_thenToTheControlsAndBack_theAnchorStays() {
        assumeVoiceOverIsOn()
        for way in ["niente", "scrub", "ricerca chiusa"] {
            let reader = sightedReader(initial: 30), text = reader.text, vc = reader.vc
            func land(on index: Int) { text.cellDidBecomeFocused(index: index, segment: text.currentSegments[index]) }
            land(on: 20)
            land(on: 0)
            if way == "scrub" {
                _ = text.accessibilityPerformEscape()
                _ = vc.interfaceContainerForTesting.accessibilityPerformEscape()
            } else if way == "ricerca chiusa" { vc.endSearchForTesting() }
            XCTAssertEqual(vc.stickyReadingPositionForTesting, 20, way)
        }
    }

    /// Il rotore Intestazioni è un comando: chi con lui va al titolo del libro, dopo un'interruzione è ancora lì.
    func test_theHeadingRotorToTheBookTitle_thenAnInterruption_staysThere() throws {
        assumeVoiceOverIsOn()
        var segments = manySegments(40)
        segments[0] = ContentSegment(id: "n0", role: "HEADING_1", text: "Il mulino", lengthCategory: "", acousticIntro: "")
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: 40)
        let vc = ContinuousReadingViewController(content: content, documentId: "", initialReadingPosition: 20, signalPlayer: SilentSignals())
        let window = sceneWindow(width: 320, height: 300)
        window.rootViewController = vc
        window.makeKeyAndVisible()
        RunLoop.main.run(until: Date().addingTimeInterval(0.3))
        let text = vc.textContainerForTesting, collection = text.subviews.compactMap { $0 as? UICollectionView }[0]
        text.cellDidBecomeFocused(index: 20, segment: text.currentSegments[20])
        let rotor = try XCTUnwrap((collection.accessibilityCustomRotors ?? []).first { $0.systemRotorType == .heading })
        let predicate = UIAccessibilityCustomRotorSearchPredicate()
        predicate.searchDirection = .previous
        predicate.currentItem = UIAccessibilityCustomRotorItemResult(targetElement: try XCTUnwrap(text.element(atIndex: 20)), targetRange: nil)
        let cell = try XCTUnwrap(rotor.itemSearchBlock(predicate)?.targetElement as? SegmentCell)
        XCTAssertEqual(cell.readingIndex, 0)
        text.cellDidBecomeFocused(index: 0, segment: text.currentSegments[0])
        NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
        spinMainLoop()
        NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
        spinMainLoop()
        text.layoutIfNeeded()
        XCTAssertEqual(text.currentReadingElementIndex, 0)
        // Da lì scorre lontano con tre dita, e il cursore ricade all'inizio da sé: il comando di prima non vale più.
        text.onUserScroll?(25)
        text.cellDidBecomeFocused(index: 0, segment: text.currentSegments[0])
        XCTAssertEqual(vc.stickyReadingPositionForTesting, 25)
    }

    private func spinMainLoop() {
        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
    }
}
