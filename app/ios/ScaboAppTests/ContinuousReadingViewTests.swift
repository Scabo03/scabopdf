//
//  ContinuousReadingViewTests.swift
//  ScaboAppTests
//
//  Rete di verifica della reading view "Lettura Continua" nel modello VERTICALE NATIVO
//  RICICLANTE (Fase 1 finestra scorrevole). Gira ON-SIMULATOR (iPhone 16 / iOS 26.5).
//
//  ── Cosa è verificabile QUI (e cosa NO) ─────────────────────────────────────────
//
//  Il Simulator NON riproduce l'esperienza VoiceOver reale, e — punto nuovo del modello
//  finestrato — SENZA una finestra visibile la collection non materializza celle, quindi
//  `exposedAccessibilityElements` (le celle VISIBILI) è un SOTTOINSIEME, non tutto il
//  documento. Il "tutto il documento in ordine" si verifica sul MODELLO (`currentSegments`,
//  `renderedSegmentCount`), la RESA per-segmento su una cella configurata a mano
//  (`makeConfiguredCellForTesting`), e gli earcon simulando il fuoco (`cellDidBecomeFocused`).
//  Resta da certificare SUL DISPOSITIVO (TestFlight, con VoiceOver): che lo swipe scorra
//  fluido e la memoria crolli. Questi test NON lo dimostrano.
//

import PDFKit
import UIKit
import XCTest

@testable import ScaboApp
import ScaboChain
import ScaboCore

final class ContinuousReadingViewTests: XCTestCase {

    // MARK: - Helpers

    private func makeView(width: CGFloat = 393, height: CGFloat = 852) -> ContinuousReadingView {
        ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: width, height: height))
    }

    private func bodySegment(_ id: String, _ text: String, role: String = "BODY") -> ContentSegment {
        ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "")
    }

    private func manyBodySegments(_ count: Int) -> [ContentSegment] {
        (0..<count).map { i in
            bodySegment("n\(i)", "Paragrafo numero \(i), con testo sufficiente a occupare alcune righe.")
        }
    }

    private func multiPageBody() -> (content: PaginatedContent, orderedTexts: [String], ids: [String]) {
        let all = [
            bodySegment("n0", "Capitolo Primo", role: "HEADING_1"),
            bodySegment("n1", "Primo paragrafo del corpo."),
            bodySegment("n2", "Secondo paragrafo del corpo."),
            bodySegment("n3", "Terzo paragrafo."),
            bodySegment("n4", "Quarto paragrafo del corpo."),
            bodySegment("n5", "Quinto paragrafo."),
            bodySegment("n6", "Sezione Seconda", role: "HEADING_2"),
            bodySegment("n7", "Sesto paragrafo del corpo."),
            bodySegment("n8", "Settimo e ultimo paragrafo."),
        ]
        let content = PaginatedContent(
            pages: [ContentPage(pageNumber: 1, segments: all)], totalSegments: all.count)
        return (content, all.map { ReadingSpeech.intendedAccessibilityLabel(for: $0) }, all.map { $0.id })
    }

    /// La cella riciclante configurata per l'indice dato: riflette la resa (testo, parlato, tratto).
    private func cell(_ view: ContinuousReadingView, _ index: Int) -> SegmentCell {
        guard let c = view.makeConfiguredCellForTesting(at: index) else {
            fatalError("nessuna cella configurabile all'indice \(index)")
        }
        return c
    }

    // MARK: - 1. Il MODELLO porta tutti i segmenti in ordine di lettura

    func test_render_modelHoldsAllSegmentsInReadingOrder() {
        let view = makeView()
        let (content, _, ids) = multiPageBody()
        view.render(content)
        view.layoutIfNeeded()

        XCTAssertEqual(view.renderedSegmentCount, content.totalSegments, "9 segmenti → 9 nel modello")
        XCTAssertEqual(view.currentSegments.map { $0.id }, ids, "ordine di lettura preservato nel modello")
    }

    // MARK: - 2. Finestra: gli elementi ESPOSTI sono celle in ordine, sottoinsieme del modello

    func test_exposedElementsAreSegmentCells_inReadingOrder_subsetOfModel() {
        let view = makeView(width: 320, height: 480)
        let segs = manyBodySegments(60)
        view.render(segs)
        // Serve una finestra reale perché la collection materializzi celle.
        let window = sceneWindow(width: 320, height: 480)
        window.addSubview(view)
        window.makeKeyAndVisible()
        view.layoutIfNeeded()

        let exposed = view.exposedAccessibilityElements
        XCTAssertFalse(exposed.isEmpty, "con una finestra visibile alcune celle sono materializzate")
        XCTAssertLessThan(exposed.count, segs.count,
                          "la FINESTRA espone solo un sottoinsieme (celle visibili), non tutto il documento")
        // Ogni elemento esposto è una cella-segmento foglia (nessun sotto-container per-pagina).
        for element in exposed {
            let c = element as? SegmentCell
            XCTAssertNotNil(c, "ogni elemento è una cella-segmento")
            XCTAssertTrue(c?.isAccessibilityElement ?? false)
        }
        // Le celle esposte sono un PREFISSO in ordine di lettura (partiamo da cima).
        let exposedIds = exposed.compactMap { ($0 as? SegmentCell)?.segment?.id }
        XCTAssertEqual(exposedIds, Array(segs.prefix(exposedIds.count)).map { $0.id },
                       "le celle visibili seguono l'ordine di lettura dall'inizio")
    }

    // MARK: - 2bis. Le celle sono a PIENA LARGHEZZA, impilate verticalmente (mai affiancate)

    func test_cellsAreFullWidth_stackedVertically_notSideBySide() {
        // Mix di segmenti CORTI (note) e LUNGHI (corpo): è il caso che, senza il vincolo di larghezza,
        // faceva dimensionare le celle corte al loro contenuto e affiancarle — scombinando resa E
        // ordine di lettura di VoiceOver (che segue la disposizione visiva).
        let view = makeView(width: 320, height: 600)
        let segs = [
            bodySegment("b0", "Un paragrafo di corpo abbastanza lungo da occupare più di una riga nella colonna stretta."),
            bodySegment("n1", "12.", role: "NOTE"),
            bodySegment("n2", "3.", role: "NOTE"),
            bodySegment("b1", "Altro corpo lungo, con testo sufficiente a occupare più righe di seguito nella colonna."),
            bodySegment("n3", "cfr.", role: "NOTE"),
        ]
        let window = sceneWindow(width: 320, height: 600)
        window.addSubview(view)
        window.makeKeyAndVisible()
        view.render(segs)
        view.layoutIfNeeded()

        let cells = view.exposedAccessibilityElements.compactMap { $0 as? SegmentCell }
        XCTAssertGreaterThanOrEqual(cells.count, 3, "con la finestra alcune celle sono materializzate")
        for c in cells {
            XCTAssertEqual(c.frame.width, 320, accuracy: 1, "ogni cella è a piena larghezza — niente affiancamento")
            XCTAssertEqual(c.frame.minX, 0, accuracy: 1, "allineata a sinistra, una per riga")
        }
        // Impilate verticalmente in ordine di lettura: nessuna coppia sulla STESSA riga.
        let sorted = cells.sorted { $0.readingIndex < $1.readingIndex }
        for i in 1..<sorted.count {
            XCTAssertGreaterThanOrEqual(sorted[i].frame.minY, sorted[i - 1].frame.maxY - 0.5,
                                        "la cella \(sorted[i].readingIndex) sta SOTTO la precedente, non affiancata")
        }
    }

    // MARK: - 3. Ogni segmento ha resa accessibile non vuota

    func test_everySegmentHasNonEmptyAccessibilityLabel() {
        let view = makeView()
        let (content, _, _) = multiPageBody()
        view.render(content)
        for i in view.currentSegments.indices {
            XCTAssertFalse((cell(view, i).accessibilityLabel ?? "").isEmpty,
                           "un segmento senza resa accessibile è bug critico")
        }
    }

    // MARK: - 4. La resa parlata per-segmento = testo inteso (rete A)

    func test_perSegmentSpokenLabelMatchesIntended() {
        let view = makeView()
        let (content, texts, _) = multiPageBody()
        view.render(content)
        for (i, expected) in texts.enumerated() {
            XCTAssertEqual(cell(view, i).accessibilityLabel, expected)
        }
    }

    // MARK: - 5. Niente tratto .header sulle celle-titolo; la qualifica è nel parlato (per livello)

    func test_headings_haveNoHeaderTrait_butAreQualifiedInSpokenLabel() {
        let view = makeView()
        view.render([
            bodySegment("h1", "Titolo", role: "HEADING_1"),
            bodySegment("b1", "Corpo del testo."),
            bodySegment("a1", "Art. 415", role: "ARTICLE_HEADER"),
        ])
        // Nessuna cella espone `.header`: la navigazione titoli passa al rotore su misura, non al
        // rotore Intestazioni incorporato (che vedrebbe solo la finestra).
        XCTAssertFalse(cell(view, 0).accessibilityTraits.contains(.header), "il titolo NON espone .header")
        XCTAssertFalse(cell(view, 1).accessibilityTraits.contains(.header))
        XCTAssertFalse(cell(view, 2).accessibilityTraits.contains(.header), "l'articolo NON espone .header")
        // La qualifica di intestazione è reintrodotta nel parlato, per livello.
        XCTAssertEqual(cell(view, 0).accessibilityLabel, "Intestazione di livello 1. Titolo")
        XCTAssertEqual(cell(view, 1).accessibilityLabel, "Corpo del testo.", "il corpo non è qualificato")
        XCTAssertEqual(cell(view, 2).accessibilityLabel, "Articolo. Art. 415")
    }

    // MARK: - Cache delle altezze: l'altezza misurata combacia con la resa reale (niente clip/gap)

    func test_measuredHeight_matchesRealCellHeight_noClipOrGap() {
        let width: CGFloat = 393
        let view = makeView(width: width)
        let segs = [
            bodySegment("h", "Un titolo di capitolo", role: "HEADING_1"),
            bodySegment("short", "Breve."),
            bodySegment("long", String(repeating: "Frase di corpo che occupa parecchie righe nella colonna stretta. ", count: 8)),
            bodySegment("art", "Art. 415 — Della cosa comune", role: "ARTICLE_HEADER"),
        ]
        view.render(segs)
        window(view, width: width, height: 900)  // finestra + layout, così la larghezza è valida
        view.layoutIfNeeded()

        for i in segs.indices {
            let measured = view.measuredHeightForTesting(at: i)
            // Altezza REALE che la cella richiede per il suo contenuto, alla stessa larghezza.
            let real = realCellHeight(view, at: i, width: width)
            XCTAssertEqual(measured, real, accuracy: 2,
                           "l'altezza misurata (\(measured)) combacia con la resa reale (\(real)) → niente clip né gap")
        }
    }

    private func window(_ view: UIView, width: CGFloat, height: CGFloat) {
        let w = sceneWindow(width: width, height: height)
        w.addSubview(view)
        view.frame = w.bounds
        w.makeKeyAndVisible()
    }

    /// Altezza naturale della cella configurata per l'elemento, alla larghezza data.
    private func realCellHeight(_ view: ContinuousReadingView, at index: Int, width: CGFloat) -> CGFloat {
        let c = cell(view, index)
        c.frame = CGRect(x: 0, y: 0, width: width, height: 1)
        c.layoutIfNeeded()
        return c.contentView.systemLayoutSizeFitting(
            CGSize(width: width, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
    }

    // MARK: - Leva "dimensione del testo" (Fase 0 accessibilità visiva)

    /// Il gate architetturale: alla dimensione più grande la cella è più ALTA e — cruciale — l'altezza
    /// MISURATA (in cache) combacia ancora con la RESA reale (nessun clip, nessun gap).
    func test_textSize_largerCategory_increasesHeight_andStillMatchesRender() {
        let width: CGFloat = 393
        let view = makeView(width: width)
        view.render([bodySegment("long",
            String(repeating: "Frase di corpo che occupa parecchie righe nella colonna. ", count: 8))])
        window(view, width: width, height: 900)
        view.layoutIfNeeded()

        view.setTextSizeCategoryForTesting(.large)
        view.layoutIfNeeded()
        let small = view.measuredHeightForTesting(at: 0)
        XCTAssertEqual(small, realCellHeight(view, at: 0, width: width), accuracy: 2,
                       "alla dimensione base l'altezza misurata combacia con la resa")

        view.setTextSizeCategoryForTesting(.accessibilityExtraLarge)
        view.layoutIfNeeded()
        let large = view.measuredHeightForTesting(at: 0)
        XCTAssertGreaterThan(large, small, "il testo più grande produce una cella più alta")
        XCTAssertEqual(large, realCellHeight(view, at: 0, width: width), accuracy: 2,
                       "anche alla nuova dimensione misurato == reso (niente clip né gap)")
    }

    /// Il cambio di dimensione DAL VIVO conserva la posizione di lettura (l'utente resta sull'elemento).
    func test_textSize_changeLive_preservesReadingPosition() {
        let view = makeView()
        view.render(manyBodySegments(40))
        window(view, width: 393, height: 852)
        view.layoutIfNeeded()
        view.presetReadingPosition(toIndex: 12)
        XCTAssertEqual(view.currentReadingElementIndex, 12)
        view.changeTextSize(by: +2)
        XCTAssertEqual(view.currentReadingElementIndex, 12,
                       "il cambio di dimensione dal vivo NON sbalza la posizione altrove né a inizio file")
    }

    // MARK: Chi legge scorrendo col dito non perde il passo (giro «verifiche e rifiniture», 22 dicembre 2026)

    /// Una vista scorsa fin dentro l'elemento 30, con quattro decimi già passati sopra il bordo; la lettura era rimasta al 5.
    private func scrolledView() throws -> (view: ContinuousReadingView, collection: UICollectionView, host: UIViewController) {
        let view = makeView(), host = UIViewController(), window = sceneWindow(width: 393, height: 852)
        window.rootViewController = host
        host.view.addSubview(view)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        view.frame = host.view.bounds.inset(by: host.view.safeAreaInsets)   // come nell'app: sotto la barra, senza margini di sopra
        view.render(manyBodySegments(80))
        view.layoutIfNeeded()
        view.goToElement(atIndex: 5, focus: false)
        let collection = view.subviews.compactMap { $0 as? UICollectionView }[0]
        let frame = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: 30, section: 0))).frame
        let y = frame.minY + 0.4 * frame.height - collection.adjustedContentInset.top
        collection.setContentOffset(CGPoint(x: 0, y: y), animated: false)
        view.layoutIfNeeded()
        return (view, collection, host)
    }

    /// L'elemento che sta sul bordo di sopra, e quanta parte della sua altezza è già passata.
    private func place(_ collection: UICollectionView) throws -> (index: Int, passed: CGFloat) {
        let edge = collection.bounds.minY + collection.adjustedContentInset.top
        let frames = (0..<collection.numberOfItems(inSection: 0)).compactMap {
            collection.layoutAttributesForItem(at: IndexPath(item: $0, section: 0))?.frame
        }
        let i = try XCTUnwrap(frames.firstIndex { $0.maxY > edge + 1 })
        return (i, (edge - frames[i].minY) / frames[i].height)
    }

    /// Lo schermo si gira, o la finestra si stringe: le righe cambiano lunghezza, il passo in cima no.
    func test_widthChange_keepsThePlace() throws {
        let (view, collection, _) = try scrolledView()
        let start = collection.contentOffset.y
        for size in [CGSize(width: 734, height: 305), CGSize(width: 393, height: 852)] {
            view.frame.size = size
            view.layoutIfNeeded()
            let now = try place(collection)
            XCTAssertEqual(now.index, 30, "larghezza \(size.width)")
            XCTAssertEqual(now.passed, 0.4, accuracy: 0.02, "larghezza \(size.width)")
        }
        XCTAssertEqual(collection.contentOffset.y, start, accuracy: 1, "tornata la larghezza di prima, torna anche il punto")
    }

    /// Alle ultime righe del libro, girando l'iPhone in verticale il testo finisce prima, e il passo non può stare in cima. Rigirandolo torna
    /// lì; se intanto si è scorso, vale ciò che si vede.
    func test_widthChange_atTheLastLines_andBack_keepsThePlace() throws {
        for scrolls in [false, true] {
            let (view, collection, _) = try scrolledView()
            view.frame.size = CGSize(width: 734, height: 305)
            view.layoutIfNeeded()
            collection.delegate?.scrollViewWillBeginDragging?(collection)
            collection.contentOffset.y = collection.contentSize.height + collection.adjustedContentInset.bottom - collection.bounds.height
            view.layoutIfNeeded()
            let start = try place(collection)
            view.frame.size = CGSize(width: 393, height: 852)
            view.layoutIfNeeded()
            XCTAssertLessThan(try place(collection).index, start.index, "in verticale si vede anche ciò che sta prima")
            if scrolls { collection.delegate?.scrollViewWillBeginDragging?(collection) }
            let inPortrait = try place(collection)
            view.frame.size = CGSize(width: 734, height: 305)
            view.layoutIfNeeded()
            let now = try place(collection), expected = scrolls ? inPortrait : start
            XCTAssertEqual(now.index, expected.index, "dopo una scorsa: \(scrolls)")
            XCTAssertEqual(now.passed, expected.passed, accuracy: 0.02, "dopo una scorsa: \(scrolls)")
        }
    }

    /// Alle ultime righe, in verticale, il passo aspetta di tornare in cima anche se intanto si cambia la dimensione del testo; e lasciando l'app
    /// senza scorrere è lui il punto da ricordare, non l'elemento in cima, che sta prima (28 dicembre 2026).
    func test_atTheLastLines_theTextSizeAndLeavingTheApp_keepThePlace() throws {
        let (view, collection, _) = try scrolledView()
        var reached: [Int] = []
        view.onReadingPointReached = { index, _ in reached.append(index) }
        view.frame.size = CGSize(width: 734, height: 305)
        view.layoutIfNeeded()
        collection.delegate?.scrollViewWillBeginDragging?(collection)
        collection.contentOffset.y = collection.contentSize.height + collection.adjustedContentInset.bottom - collection.bounds.height
        view.layoutIfNeeded()
        collection.delegate?.scrollViewDidEndDecelerating?(collection)
        let start = try place(collection)
        view.frame.size = CGSize(width: 393, height: 852)
        view.layoutIfNeeded()
        XCTAssertLessThan(try place(collection).index, start.index, "in verticale si vede anche ciò che sta prima")
        view.settleReadingPoint()
        XCTAssertEqual(reached.last, start.index, "lasciata l'app")
        XCTAssertEqual(view.elementToReturnTo, start.index)
        view.changeTextSize(by: 1)
        view.changeTextSize(by: -1)
        XCTAssertEqual(view.elementToReturnTo, start.index, "cambiata la dimensione del testo")
        view.frame.size = CGSize(width: 734, height: 305)
        view.layoutIfNeeded()
        let now = try place(collection)
        XCTAssertEqual(now.index, start.index)
        XCTAssertEqual(now.passed, start.passed, accuracy: 0.02)
        // Da una scorsa in poi il punto è di nuovo ciò che si vede.
        view.frame.size = CGSize(width: 393, height: 852)
        view.layoutIfNeeded()
        collection.delegate?.scrollViewWillBeginDragging?(collection)
        XCTAssertEqual(view.elementToReturnTo, try place(collection).index)
    }

    /// Con VoiceOver scorrere a schermate dalla tastiera muove ciò che si vede, non il cursore: il punto resta lui, e girando lo schermo subito
    /// dopo è il suo elemento a tornare in cima. Senza VoiceOver il punto è ciò che si vede.
    func test_keyboardScroll_leavesThePlaceToTheCursor_withVoiceOver() throws {
        for voiceOver in [true, false] {
            VoiceOver.assumedByTests = voiceOver
            addTeardownBlock { VoiceOver.assumedByTests = nil }
            let (view, collection, _) = try scrolledView()
            view.cellDidBecomeFocused(index: 33, segment: view.currentSegments[33])   // il primo sullo schermo è il 30
            view.scrollByViewport(forward: true)
            let top = try place(collection).index
            XCTAssertGreaterThan(top, 33, "la schermata è scorsa")
            let expected = voiceOver ? 33 : top
            XCTAssertEqual(view.currentReadingElementIndex, expected, "VoiceOver: \(voiceOver)")
            view.frame.size = CGSize(width: 734, height: 305)
            view.layoutIfNeeded()
            XCTAssertEqual(try place(collection).index, expected, "girando lo schermo, VoiceOver: \(voiceOver)")
            XCTAssertEqual(view.currentReadingElementIndex, expected, "VoiceOver: \(voiceOver)")
        }
    }

    /// Con VoiceOver il punto è il suo cursore: girando lo schermo il suo elemento va in cima, o resta dov'era se era già il primo. Prima il
    /// testo scivolava, e VoiceOver si ritrovava su un altro paragrafo (23 dicembre 2026).
    func test_widthChange_keepsTheCursorOnTheScreen_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        for (cursor, passed) in [(33, 0), (30, 0.4)] {
            let (view, collection, _) = try scrolledView()
            view.cellDidBecomeFocused(index: cursor, segment: view.currentSegments[cursor])
            for size in [CGSize(width: 734, height: 305), CGSize(width: 393, height: 852)] {
                view.frame.size = size
                view.layoutIfNeeded()
                let now = try place(collection)
                XCTAssertEqual(now.index, cursor, "larghezza \(size.width)")
                XCTAssertEqual(now.passed, passed, accuracy: 0.02, "larghezza \(size.width), cursore \(cursor)")
                XCTAssertNotNil(view.element(atIndex: cursor), "la cella su cui rimettere il cursore c'è")
            }
            XCTAssertEqual(view.currentReadingElementIndex, cursor)
        }
    }

    /// Girando lo schermo un paragrafo lungo può riempirlo da solo. VoiceOver si sposta solo fra le celle che ci sono: quella dopo ci dev'essere
    /// anche se lui, che era già su questo paragrafo, non lo riannuncia (§ 2.2).
    func test_widthChange_onATallParagraph_theNextElementIsThere_withVoiceOver() throws {
        assumeVoiceOverIsOn()
        let view = makeView(), long = String(repeating: "La barca risale il fiume fino al mulino, scarica la farina e torna al porto. ", count: 12)
        view.render((0..<20).map { bodySegment("n\($0)", $0 == 10 ? long : "Paragrafo \($0): la barca risale il fiume.") })
        window(view, width: 393, height: 852)
        view.layoutIfNeeded()
        view.accessibilityViewIsModal = true
        view.goToElement(atIndex: 10, focus: false)
        view.cellDidBecomeFocused(index: 10, segment: view.currentSegments[10])
        RunLoop.main.run(until: Date().addingTimeInterval(0.5))
        XCTAssertNotNil(view.element(atIndex: 11), "in verticale")
        view.frame.size = CGSize(width: 734, height: 200)
        view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.8))
        let collection = try XCTUnwrap(view.subviews.compactMap { $0 as? UICollectionView }.first)
        let frame = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: 11, section: 0))).frame
        XCTAssertGreaterThan(try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: 10, section: 0))).frame.height, 200)
        XCTAssertTrue(collection.bounds.intersects(frame), "in orizzontale l'elemento dopo si vede")
        XCTAssertNotNil(view.element(atIndex: 11))
    }

    /// I margini laterali dell'iPhone in orizzontale arrivano senza che cambi la misura della vista. Un salto fatto intanto vince.
    func test_sideMargins_keepThePlace_andAJumpWins() throws {
        let (view, collection, host) = try scrolledView()
        host.additionalSafeAreaInsets = UIEdgeInsets(top: 0, left: 80, bottom: 0, right: 80)
        host.view.layoutIfNeeded()
        XCTAssertEqual(collection.adjustedContentInset.left, 80, "i margini sono arrivati")
        XCTAssertEqual(try place(collection).index, 30)
        XCTAssertEqual(try place(collection).passed, 0.4, accuracy: 0.02)
        view.scrollByViewport(forward: true)
        XCTAssertEqual(collection.contentOffset.x, -80, "scorrendo con la barra spaziatrice il testo resta fra i margini")

        collection.contentInset.left += 20   // un margine è appena cambiato e la vista non si è ancora disposta: è lì che si salta
        view.goToElement(atIndex: 50, focus: false)
        host.view.layoutIfNeeded()
        XCTAssertEqual(try place(collection).index, 50, "il salto vince sul passo di prima")
    }

    /// Cambiando la dimensione del testo si resta su ciò che si vede: non si torna all'elemento rimasto indietro, e nemmeno all'inizio del
    /// paragrafo che si stava leggendo (in uno più alto dello schermo erano schermate intere).
    func test_textSize_changeLive_afterScrollingAway_keepsWhatIsOnScreen() throws {
        let (view, collection, _) = try scrolledView()
        let start = collection.contentOffset.y
        view.changeTextSize(by: +2)
        XCTAssertEqual(try place(collection).index, 30)
        XCTAssertEqual(try place(collection).passed, 0.4, accuracy: 0.02)
        view.changeTextSize(by: -2)
        XCTAssertEqual(collection.contentOffset.y, start, accuracy: 1, "tornata la dimensione di prima, torna anche il punto")
    }

    /// Dopo un salto il punto è l'elemento del salto, anche se non arriva in cima (le ultime righe del libro). Dalla prima scorsa è quello
    /// che si vede: prima l'elemento del salto comandava finché se ne vedeva una riga.
    func test_afterAJump_theFirstScrollHandsOverToWhatIsOnScreen() throws {
        let (view, collection, _) = try scrolledView()
        view.goToElement(atIndex: 79, focus: false)
        let top = try place(collection).index
        XCTAssertLessThan(top, 79, "l'ultimo elemento non arriva in cima")
        XCTAssertEqual(view.currentOrTopIndex, 79)
        let frame = try XCTUnwrap(collection.layoutAttributesForItem(at: IndexPath(item: top, section: 0))).frame
        collection.delegate?.scrollViewWillBeginDragging?(collection)
        collection.contentOffset.y = frame.minY + 0.4 * frame.height
        view.layoutIfNeeded()
        XCTAssertTrue(collection.indexPathsForVisibleItems.contains(IndexPath(item: 79, section: 0)), "l'ultimo elemento si vede ancora")
        XCTAssertEqual(view.currentOrTopIndex, top)
    }

    /// La leva si ferma agli estremi della scala Dynamic Type (min standard `.extraSmall`, max AX5).
    func test_textSize_clampsAtLadderEnds() {
        let view = makeView()
        view.render(manyBodySegments(4))
        window(view, width: 393, height: 852)
        view.layoutIfNeeded()

        view.setTextSizeCategoryForTesting(.extraSmall)   // fondo scala
        XCTAssertFalse(view.canDecreaseTextSize)
        XCTAssertTrue(view.canIncreaseTextSize)
        let smallest = view.textSizeOffset
        XCTAssertEqual(view.changeTextSize(by: -1), smallest, "al minimo un ulteriore -1 non cambia nulla")
        XCTAssertFalse(view.canDecreaseTextSize)

        view.setTextSizeCategoryForTesting(.accessibilityExtraExtraExtraLarge)  // AX5, cima scala
        XCTAssertFalse(view.canIncreaseTextSize)
        XCTAssertTrue(view.canDecreaseTextSize)
        let largest = view.textSizeOffset
        XCTAssertEqual(view.changeTextSize(by: +1), largest, "al massimo un ulteriore +1 non cambia nulla")
        XCTAssertFalse(view.canIncreaseTextSize)
    }

    /// Criterio del gate: a OGNI dimensione (piccolissima → AX5) e per OGNI ruolo, l'altezza misurata
    /// (servita da `sizeForItemAt`) combacia con la resa reale della cella — niente clip, niente gap.
    func test_textSize_measuredMatchesRender_acrossCategories_andRoles() {
        let width: CGFloat = 393
        let view = makeView(width: width)
        let segs = [
            bodySegment("h", "Un titolo di capitolo", role: "HEADING_1"),
            bodySegment("short", "Breve."),
            bodySegment("long", String(repeating: "Frase di corpo che occupa parecchie righe. ", count: 8)),
            bodySegment("art", "Art. 415 — Della cosa comune", role: "ARTICLE_HEADER"),
        ]
        view.render(segs)
        window(view, width: width, height: 900)
        view.layoutIfNeeded()

        let categories: [UIContentSizeCategory] = [
            .extraSmall, .large, .extraExtraLarge, .accessibilityLarge, .accessibilityExtraExtraExtraLarge,
        ]
        for category in categories {
            view.setTextSizeCategoryForTesting(category)
            view.layoutIfNeeded()
            for i in segs.indices {
                let measured = view.measuredHeightForTesting(at: i)
                let real = realCellHeight(view, at: i, width: width)
                XCTAssertEqual(measured, real, accuracy: 2,
                               "cat \(category.rawValue), seg \(i): misurato \(measured) == reso \(real)")
            }
        }
    }

    /// Sanamento Dynamic Type: il percorso condiviso (cambio dimensione E cambio Dynamic Type di
    /// sistema) fa una ri-misura COMPLETA — la cache non conserva altezze stantie (era il bug: solo
    /// reconfigureVisibleCells, senza reset cache → clip/gap fuori schermo).
    func test_dynamicTypePath_fullRemeasure_noStaleCachedHeights() {
        let width: CGFloat = 393
        let view = makeView(width: width)
        view.render([bodySegment("long", String(repeating: "Frase di corpo lunga a sufficienza. ", count: 10))])
        window(view, width: width, height: 900)
        view.layoutIfNeeded()

        view.setTextSizeCategoryForTesting(.small)
        view.layoutIfNeeded()
        let hSmall = view.measuredHeightForTesting(at: 0)

        // Stesso percorso `remeasurePreservingPosition` che usa l'osservatore Dynamic Type di sistema:
        // l'altezza in cache deve riflettere la NUOVA dimensione, non restare quella vecchia.
        view.setTextSizeCategoryForTesting(.accessibilityLarge)
        view.layoutIfNeeded()
        let hBig = view.measuredHeightForTesting(at: 0)

        XCTAssertGreaterThan(hBig, hSmall, "ri-misura reale sul percorso Dynamic Type (cache resettata)")
        XCTAssertEqual(hBig, realCellHeight(view, at: 0, width: width), accuracy: 2,
                       "altezza ricalcolata combaciante con la resa (niente altezza stantia in cache)")
    }

    func test_headingQualifier_perLevel() {
        XCTAssertEqual(ReadingSpeech.headingQualifier(for: "HEADING_1"), "Intestazione di livello 1.")
        XCTAssertEqual(ReadingSpeech.headingQualifier(for: "HEADING_4"), "Intestazione di livello 4.")
        XCTAssertEqual(ReadingSpeech.headingQualifier(for: "ARTICLE_HEADER"), "Articolo.")
        XCTAssertEqual(ReadingSpeech.headingQualifier(for: "BODY"), "")
        XCTAssertEqual(ReadingSpeech.headingQualifier(for: SECTION_DIVIDER_ROLE), "", "il divisore ha già il suo intro 'Sezione.'")
    }

    // MARK: - 6. Re-render sostituisce il modello (nessun residuo)

    func test_renderReplacesPreviousContentWithoutLeftovers() {
        let view = makeView()
        view.render([bodySegment("a", "Vecchio uno."), bodySegment("b", "Vecchio due.")])
        XCTAssertEqual(view.renderedSegmentCount, 2)
        view.render([bodySegment("x", "Nuovo uno."), bodySegment("y", "Nuovo due."), bodySegment("z", "Nuovo tre.")])
        XCTAssertEqual(view.renderedSegmentCount, 3, "il re-render sostituisce, non accumula")
        XCTAssertEqual(view.currentSegments.map { $0.id }, ["x", "y", "z"], "nessun residuo del precedente")
    }

    // MARK: - 7. Documento vuoto: zero elementi, nessun crash

    func test_emptyDocumentExposesZeroElements() {
        let view = makeView()
        view.render(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: [])], totalSegments: 0))
        view.layoutIfNeeded()
        XCTAssertEqual(view.renderedSegmentCount, 0)
        XCTAssertTrue(view.exposedAccessibilityElements.isEmpty)
    }

    // MARK: - 8. Non è un container-foglia; nessun sotto-container per-pagina

    func test_containerIsNotALeaf_noPerPageContainer() {
        let view = makeView()
        view.render(manyBodySegments(12))
        view.layoutIfNeeded()
        XCTAssertFalse(view.isDocumentContainerAnAccessibilityElement, "la view del testo non è una foglia")
        for element in view.exposedAccessibilityElements {
            XCTAssertNil((element as? SegmentCell)?.accessibilityElements, "una cella foglia non espone sotto-elementi")
        }
    }

    // MARK: - 8bis. Stile di lettura (accessibilità visiva): palette + spaziatura cablate

    private func comfortGenerousStyle() -> ResolvedReadingStyle {
        resolveReadingStyle(source: .appTheme, preset: .comfort, spacing: .generous,
                            accent: .standard, readingGuide: false,
                            traits: SystemAppearanceTraits(isDark: true))
    }

    /// misurato == reso ANCHE con spaziatura applicata (stesso builder in misura e resa).
    func test_readingStyle_measuredMatchesRender_withSpacing() {
        let width: CGFloat = 393
        let view = makeView(width: width)
        let segs = [
            bodySegment("h", "Un titolo", role: "HEADING_1"),
            bodySegment("long", String(repeating: "Frase di corpo su più righe nella colonna. ", count: 8)),
        ]
        view.render(segs)
        window(view, width: width, height: 900)
        view.applyReadingStyle(comfortGenerousStyle())
        view.layoutIfNeeded()
        for i in segs.indices {
            let measured = view.measuredHeightForTesting(at: i)
            let real = realCellHeight(view, at: i, width: width)
            XCTAssertEqual(measured, real, accuracy: 2,
                           "misurato (\(measured)) == reso (\(real)) con spaziatura")
        }
    }

    /// Un cambio di spaziatura (geometria) alza la cella e resta misurato == reso.
    func test_readingStyle_geometryChange_increasesHeight_andStillMatches() {
        let width: CGFloat = 393
        let view = makeView(width: width)
        view.render([bodySegment("p", String(repeating: "Frase di corpo su più righe. ", count: 8))])
        window(view, width: width, height: 900)
        let compact = resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .compact,
                                          accent: .standard, readingGuide: false,
                                          traits: SystemAppearanceTraits(isDark: true))
        view.applyReadingStyle(compact)
        view.layoutIfNeeded()
        let hCompact = view.measuredHeightForTesting(at: 0)
        view.applyReadingStyle(comfortGenerousStyle())  // interlinea 1,8 > 1,15
        view.layoutIfNeeded()
        let hGenerous = view.measuredHeightForTesting(at: 0)
        XCTAssertGreaterThan(hGenerous, hCompact, "più interlinea → cella più alta")
        XCTAssertEqual(hGenerous, realCellHeight(view, at: 0, width: width), accuracy: 2)
    }

    /// La palette è davvero cablata: lo sfondo della reading view diventa quello risolto dall'atmosfera.
    func test_readingStyle_paletteApplied_backgroundColor() {
        let view = makeView()
        view.render([bodySegment("a", "Testo")])
        let dark = resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .standard,
                                       accent: .standard, readingGuide: false,
                                       traits: SystemAppearanceTraits(isDark: true))
        view.applyReadingStyle(dark)
        XCTAssertEqual(view.backgroundColor, UIColor.fromHex(dark.colors.background))
        XCTAssertEqual(dark.colors.background, AtmospherePalettes.interface(.elettrico, .night, brightness: .balanced).page)
    }

    // MARK: - 8ter. Guida di lettura: l'elemento in lettura in evidenza, gli altri attenuati

    private func calmStyle(guide: Bool = true) -> ResolvedReadingStyle {
        resolveReadingStyle(source: .appTheme, preset: .calma, spacing: .standard, accent: .standard, readingGuide: guide,
                            traits: SystemAppearanceTraits(isDark: true))
    }

    /// Una vista in una finestra vera, con la guida accesa e abbastanza testo da scorrere.
    private func guidedView(_ style: ResolvedReadingStyle) -> (view: ContinuousReadingView, collection: UICollectionView) {
        let view = makeView()
        view.setInitialReadingStyle(style)
        view.render(manyBodySegments(80))
        window(view, width: 393, height: 852)
        view.layoutIfNeeded()
        return (view, view.subviews.compactMap { $0 as? UICollectionView }[0])
    }

    /// Le celle in vista: l'opacità del testo e se il fondo è quello dell'evidenza, per indice. Solo quelle sullo schermo: UIKit dà fra le
    /// visibili anche qualcuna appena preparata, che si rifà quando compare, e la prova cadeva a caso sull'iPad (23 dicembre 2026).
    private func look(_ view: ContinuousReadingView) -> [Int: (alpha: CGFloat, lit: Bool)] {
        view.layoutIfNeeded()
        let cells = view.exposedAccessibilityElements.compactMap { $0 as? SegmentCell }.filter { cell in
            (cell.superview as? UICollectionView).map { $0.bounds.intersects(cell.frame) } ?? false
        }
        return Dictionary(uniqueKeysWithValues: cells.map { ($0.readingIndex, ($0.textLabel.alpha, $0.contentView.backgroundColor != nil)) })
    }

    /// Chi apre un libro dall'inizio e legge con gli occhi non ha ancora un elemento in lettura: niente si attenua. Prima si attenuava tutto.
    func test_readingGuide_withoutAnElementBeingRead_dimsNothing() {
        let (view, _) = guidedView(calmStyle())
        let cells = look(view)
        XCTAssertGreaterThan(cells.count, 3)
        for (i, c) in cells {
            XCTAssertEqual(c.alpha, 1, "l'elemento \(i) è pieno: nessuno è in lettura")
            XCTAssertFalse(c.lit)
        }
    }

    /// L'evidenza segue il fuoco e i salti; chi scorre lontano trova il testo pieno, e tornando ritrova l'evidenza.
    func test_readingGuide_followsTheElementBeingRead_whileItIsInView() {
        let style = calmStyle()
        let (view, collection) = guidedView(style)
        let dim = CGFloat(style.guideDimming)
        XCTAssertLessThan(dim, 0.95, "gli altri si vedono attenuati")

        func check(_ current: Int, _ message: String, line: UInt = #line) {
            let cells = look(view)
            XCTAssertGreaterThan(cells.count, 3, line: line)
            XCTAssertNotNil(cells[current], message, line: line)
            for (i, c) in cells {
                XCTAssertEqual(c.alpha, i == current ? 1 : dim, accuracy: 0.001, "\(message): elemento \(i)", line: line)
                XCTAssertEqual(c.lit, i == current, "\(message): elemento \(i)", line: line)
            }
        }
        view.cellDidBecomeFocused(index: 1, segment: view.currentSegments[1])
        check(1, "il fuoco")
        view.cellDidBecomeFocused(index: 2, segment: view.currentSegments[2])
        check(2, "il fuoco dopo")
        view.goToElement(atIndex: 40, focus: false)
        check(40, "un salto")

        collection.setContentOffset(CGPoint(x: 0, y: -collection.adjustedContentInset.top), animated: false)
        for (i, c) in look(view) { XCTAssertEqual(c.alpha, 1, "chi scorre lontano legge altrove: elemento \(i) pieno") }
        view.goToElement(atIndex: 40, focus: false)
        check(40, "tornando")
    }

    /// Scorrendo piano, ciò che compare quando l'elemento in lettura è già passato è pieno, anche se la collezione l'aveva preparato prima.
    /// Quante celle prepara lo decide il sistema: senza la cura la prova è rossa sugli iPad, mentre sugli iPhone resta verde.
    func test_readingGuide_cellsPreparedAhead_areNotLeftDimmed() {
        let (view, collection) = guidedView(calmStyle())
        view.goToElement(atIndex: 20, focus: false)
        XCTAssertEqual(view.guidedIndex, 20)
        var seen = 0
        for _ in 0..<150 {
            collection.contentOffset.y += 9
            RunLoop.main.run(until: Date().addingTimeInterval(0.01))   // qui la collezione prepara le celle che verranno
            guard view.guidedIndex == nil else { continue }
            for (i, c) in look(view) { XCTAssertEqual(c.alpha, 1, "l'elemento \(i)"); seen += 1 }
        }
        XCTAssertGreaterThan(seen, 500, "l'elemento in lettura è passato, e se ne sono visti altri")
    }

    /// Girando l'iPhone, e rigirandolo, l'elemento in lettura resta in evidenza e il passo resta in cima. Mentre la larghezza cambia la
    /// disposizione dà cornici vuote, e la guida guarda se dell'elemento si vede il testo. La rotazione è vera: una larghezza cambiata a mano
    /// non passa da lì.
    func test_readingGuide_survivesTurningTheScreen() throws {
        guard UIDevice.current.userInterfaceIdiom == .phone else { throw XCTSkip("sull'iPad la finestra di prova non segue lo schermo") }
        let view = makeView(), host = UIViewController(), window = sceneWindow()
        window.rootViewController = host
        view.frame = host.view.bounds
        view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        host.view.addSubview(view)
        window.makeKeyAndVisible()
        view.setInitialReadingStyle(calmStyle())
        view.render(manyBodySegments(80))
        window.layoutIfNeeded()
        view.goToElement(atIndex: 40, focus: false)
        XCTAssertEqual(view.guidedIndex, 40)
        let collection = view.subviews.compactMap { $0 as? UICollectionView }[0]
        func turn(_ orientation: UIInterfaceOrientationMask) {
            window.windowScene?.requestGeometryUpdate(.iOS(interfaceOrientations: orientation)) { XCTFail("lo schermo non si gira: \($0)") }
            let deadline = Date().addingTimeInterval(5)
            while (view.bounds.width > view.bounds.height) != (orientation == .landscapeRight), Date() < deadline {
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            }
            RunLoop.main.run(until: Date().addingTimeInterval(0.8))   // la rotazione finisce
        }
        addTeardownBlock { turn(.portrait) }
        for (name, orientation) in [("girato", UIInterfaceOrientationMask.landscapeRight), ("rigirato", .portrait)] {
            turn(orientation)
            XCTAssertEqual(view.bounds.width > view.bounds.height, orientation == .landscapeRight, name)
            XCTAssertEqual(try place(collection).index, 40, name)
            XCTAssertEqual(view.guidedIndex, 40, name)
            XCTAssertEqual(look(view).filter(\.value.lit).keys.sorted(), [40], name)
        }
    }

    /// Accendere e spegnere la guida dalle Impostazioni, con un elemento già in lettura.
    func test_readingGuide_turningItOnAndOff_updatesTheVisibleCells() {
        let off = calmStyle(guide: false), on = calmStyle()
        let (view, _) = guidedView(off)
        view.cellDidBecomeFocused(index: 1, segment: view.currentSegments[1])
        XCTAssertTrue(look(view).values.allSatisfy { $0.alpha == 1 && !$0.lit }, "guida spenta")
        view.applyReadingStyle(on)
        let lit = look(view)
        XCTAssertEqual(lit.filter(\.value.lit).keys.sorted(), [1], "guida accesa")
        XCTAssertEqual(lit.filter { $0.value.alpha < 1 }.count, lit.count - 1)
        view.applyReadingStyle(off)
        XCTAssertTrue(look(view).values.allSatisfy { $0.alpha == 1 && !$0.lit }, "di nuovo spenta")
    }

    // MARK: - 9. End-to-end da PDF sintetico: corpo E note (lette), in ordine

    func test_endToEnd_syntheticPdf_rendersBodyIncludingNotesInOrder() throws {
        let pdfURL = Self.makeSyntheticSamplePDF()
        addTeardownBlock { try? FileManager.default.removeItem(at: pdfURL) }

        let extraction = try PdfKitExtractor().extract(fromUri: pdfURL.absoluteString)
        let raw = buildDocumentFromPdf(extraction, sourceName: "campione_sintetico.pdf")
        XCTAssertFalse(raw.structure.isEmpty, "la catena deve produrre struttura")
        let document = bindAndPlaceNotes(raw, extraction).document

        let content = try ContinuousBodyBuilder.bodyPaginatedContent(from: document)
        let view = makeView()
        view.render(content)
        view.layoutIfNeeded()

        let segs = view.currentSegments
        XCTAssertFalse(segs.isEmpty, "il corpo deve produrre elementi")
        let texts = segs.map { $0.text }

        // Il titolo emerge come heading (tratto header) tra i segmenti.
        let headingIdx = segs.firstIndex { ReadingSpeech.isHeadingRole($0.role) && $0.text.contains("Capitolo Primo") }
        XCTAssertNotNil(headingIdx, "il titolo grande è reso come intestazione")
        XCTAssertTrue(texts.contains { $0.contains("creditore") }, "il corpo è reso")
        XCTAssertTrue(texts.contains { $0.contains("1218") }, "le note sono lette (non più escluse)")
        XCTAssertTrue(segs.contains { $0.role == "NOTE" || $0.role == "EDITORIAL_NOTE" }, "esiste una nota letta")

        if let titleIdx = texts.firstIndex(where: { $0.contains("Capitolo Primo") }),
           let bodyIdx = texts.firstIndex(where: { $0.contains("creditore") }) {
            XCTAssertLessThan(titleIdx, bodyIdx, "il titolo precede il corpo nell'ordine")
        } else {
            XCTFail("titolo e corpo attesi tra gli elementi resi")
        }
    }

    // MARK: - 10. Fixture reale v27 (skip se assente)

    func test_realFixture_v27_rendersBodyInReadingOrder() throws {
        let fixture = Self.privateFixtureURL("v27")
        try XCTSkipUnless(
            FileManager.default.fileExists(atPath: fixture.path),
            "Fixture privato assente: \(fixture.path) — vedi pipeline/tests/fixtures/README.md")
        let sample = try XCTUnwrap(Self.sampledPDF(at: fixture, from: 40, count: 6), "campionamento fallito")
        addTeardownBlock { try? FileManager.default.removeItem(at: sample) }

        let extraction = try PdfKitExtractor().extract(fromUri: sample.absoluteString)
        let document = buildDocumentFromPdf(extraction, sourceName: "v27.pdf")
        let bodySegments = ContinuousBodyBuilder.bodySegments(from: document)
        let content = try ContinuousBodyBuilder.bodyPaginatedContent(from: document)

        let view = makeView()
        view.render(content)
        view.layoutIfNeeded()

        XCTAssertGreaterThan(view.renderedSegmentCount, 0, "v27 (monocolonna) deve produrre corpo")
        XCTAssertEqual(view.currentSegments.map { $0.id }, bodySegments.map { $0.id },
                       "ordine di lettura preservato dal modello alla view")
        for i in view.currentSegments.indices {
            XCTAssertFalse((cell(view, i).accessibilityLabel ?? "").isEmpty)
        }
    }

    // MARK: - 11. Granularità del corpo → alimenta il modello continuo

    func test_discursiveBodyIsGranularized_feedsModel() throws {
        let longBody = (1...30).map { "Questa e la frase numero \($0) del corpo discorsivo di prova." }
            .joined(separator: " ")
        let doc = discursiveDoc(longBody: longBody)
        let segs = ContinuousBodyBuilder.bodySegments(from: doc)  // target default 400
        let headings = segs.filter { $0.role == "HEADING_1" }
        let bodies = segs.filter { $0.role == "BODY" }
        XCTAssertEqual(headings.count, 1, "il titolo resta un'unica intestazione")
        XCTAssertGreaterThan(bodies.count, 1, "il corpo lungo è granularizzato in più blocchi")

        let content = try ContinuousBodyBuilder.bodyPaginatedContent(from: doc)
        let view = makeView(width: 320, height: 240)
        view.render(content)
        view.layoutIfNeeded()
        XCTAssertEqual(view.renderedSegmentCount, segs.count, "un elemento per blocco granularizzato")
        XCTAssertEqual(view.currentSegments.map { $0.id }, segs.map { $0.id }, "ordine preservato")
    }

    private func discursiveDoc(longBody: String) -> ScabopdfDocument {
        ScabopdfDocument(
            schema_version: "0.7.0",
            document_id: "discorsivo",
            metadata: DocumentMetadata(pages_pdf: 1, page_size_pt: [595, 842], source_pdf_filename: "x.pdf"),
            profile: DocumentProfileDict(
                profile_id: "generic", editorial_family: "generic", genre: "unknown", confidence: 0.05),
            structure: [
                NodeDict(id: "node_0", type: .HEADING_1, page_index: 0, text: "Capitolo Primo", level: 1),
                NodeDict(id: "node_1", type: .BODY, page_index: 0, text: longBody),
            ])
    }

    // ════════════════════════════════════════════════════════════════════════════
    // SEGNALI ACUSTICI DELLE NOTE (§ 10.4/§ 10.5) — MAPPATURA + FUOCO
    // ════════════════════════════════════════════════════════════════════════════

    private func noteSegment(_ id: String, _ text: String, length: String, intro: String = "Nota.") -> ContentSegment {
        ContentSegment(id: id, role: "NOTE", text: text, lengthCategory: length, acousticIntro: intro)
    }

    func test_noteSignal_mapsSixRegimesInOrder() {
        XCTAssertEqual(AudioSignal.noteSignal(forLengthCategory: "MICRO"), .noteMicro)
        XCTAssertEqual(AudioSignal.noteSignal(forLengthCategory: "SHORT"), .noteShort)
        XCTAssertEqual(AudioSignal.noteSignal(forLengthCategory: "MEDIUM"), .noteMedium)
        XCTAssertEqual(AudioSignal.noteSignal(forLengthCategory: "LONG"), .noteLong)
        XCTAssertEqual(AudioSignal.noteSignal(forLengthCategory: "VERY_LONG"), .noteVeryLong)
        XCTAssertEqual(AudioSignal.noteSignal(forLengthCategory: "MEGA"), .noteMega)
        XCTAssertNil(AudioSignal.noteSignal(forLengthCategory: ""))
        XCTAssertNil(AudioSignal.noteSignal(forLengthCategory: "BOGUS"))
    }

    func test_everyAudioSignalAssetIsBundled() {
        let bundle = Bundle(for: SignalPlayer.self)
        for signal in AudioSignal.allCases {
            XCTAssertNotNil(bundle.url(forResource: signal.resourceName, withExtension: "mp3"),
                            "asset mancante dal bundle: \(signal.resourceName).mp3")
        }
    }

    func test_realNoteWithRegime_playsRegimeSignalOnFocus_replacesVerbalIntro() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([noteSegment("nt", "12. Cfr. art. 1218 c.c.", length: "MEDIUM")])
        // Il segnale SOSTITUISCE "Nota.": l'etichetta parlata è il solo testo.
        XCTAssertEqual(cell(view, 0).accessibilityLabel, "12. Cfr. art. 1218 c.c.")
        XCTAssertFalse((cell(view, 0).accessibilityLabel ?? "").hasPrefix("Nota"))
        XCTAssertTrue((cell(view, 0).accessibilityLabel ?? "").contains("1218"))

        XCTAssertTrue(spy.played.isEmpty, "nessun segnale prima del fuoco")
        view.cellDidBecomeFocused(index: 0, segment: view.currentSegments[0])
        XCTAssertEqual(spy.played, [.noteMedium], "all'ingresso suona il segnale del regime MEDIUM")
    }

    func test_realNotes_eachRegimeMapsToItsSignal() {
        for (regime, expected): (String, AudioSignal) in [("MICRO", .noteMicro), ("SHORT", .noteShort), ("MEGA", .noteMega)] {
            let view = makeView()
            let spy = SignalPlayerSpy()
            view.signalPlayer = spy
            view.render([noteSegment("n", "Testo nota.", length: regime)])
            view.cellDidBecomeFocused(index: 0, segment: view.currentSegments[0])
            XCTAssertEqual(spy.played, [expected], "regime \(regime) → \(expected)")
        }
    }

    func test_collapsedHeadingNote_emptyIntro_playsNoSignal_keepsText() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([noteSegment("ch", "TITOLO DI SEZIONE", length: "SHORT", intro: "")])
        view.cellDidBecomeFocused(index: 0, segment: view.currentSegments[0])
        XCTAssertTrue(spy.played.isEmpty, "una falsa nota (testatina collassata) non ha segnale")
        XCTAssertEqual(cell(view, 0).accessibilityLabel, "TITOLO DI SEZIONE")
    }

    func test_bodyAndHeading_playNoSignalOnFocus() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([bodySegment("h", "Titolo", role: "HEADING_1"), bodySegment("b", "Corpo del testo.")])
        for i in view.currentSegments.indices { view.cellDidBecomeFocused(index: i, segment: view.currentSegments[i]) }
        XCTAssertTrue(spy.played.isEmpty, "corpo e intestazioni non hanno segnale-nota")
    }

    func test_editorialNote_keepsVerbalIntro_noSignal() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([ContentSegment(id: "e", role: "EDITORIAL_NOTE", text: "Avvertenza redazionale.",
                                    lengthCategory: "", acousticIntro: "Nota editoriale.")])
        view.cellDidBecomeFocused(index: 0, segment: view.currentSegments[0])
        XCTAssertTrue(spy.played.isEmpty, "la nota editoriale non ha segnale di regime")
        XCTAssertEqual(cell(view, 0).accessibilityLabel, "Nota editoriale. Avvertenza redazionale.")
    }

    // MARK: - Earcon di blocco bibliografico (ruolo LETTERATURA)

    private func letteratura(_ id: String, _ text: String) -> ContentSegment {
        ContentSegment(id: id, role: SemanticCategory.LETTERATURA.rawValue, text: text, lengthCategory: "", acousticIntro: "")
    }

    private func focusAll(_ view: ContinuousReadingView) {
        for i in view.currentSegments.indices { view.cellDidBecomeFocused(index: i, segment: view.currentSegments[i]) }
    }

    func test_bibliography_earconAtBlockEntry_notPerVoice() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([
            bodySegment("b0", "Corpo prima della bibliografia."),
            letteratura("l1", "UNOVICI, Pesca nei laghi inventati, 1970."),
            letteratura("l2", "DUEROLI, Reti da prova, 1993."),
            letteratura("l3", "TRESPIGHE, Barche di carta, 1985."),
            bodySegment("b1", "Corpo dopo la bibliografia."),
            letteratura("l4", "QUATTRINI, Reti, cit., 59."),
        ])
        focusAll(view)
        XCTAssertEqual(spy.played, [.bibliography, .bibliography], "un earcon per blocco (ingresso), non per voce")
    }

    func test_bibliography_noEarconWithinBlock_reentryReplays() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([letteratura("l1", "UNOVICI, 1970."), letteratura("l2", "DUEROLI, 1993."), bodySegment("b", "Corpo.")])
        let segs = view.currentSegments
        view.cellDidBecomeFocused(index: 0, segment: segs[0])   // ingresso → suona
        view.cellDidBecomeFocused(index: 1, segment: segs[1])   // voce adiacente → NO
        XCTAssertEqual(spy.played, [.bibliography])
        view.cellDidBecomeFocused(index: 2, segment: segs[2])   // esce
        view.cellDidBecomeFocused(index: 1, segment: segs[1])   // rientra → risuona
        XCTAssertEqual(spy.played, [.bibliography, .bibliography], "rientro nel blocco → earcon di nuovo")
    }

    func test_bibliography_spokenIsTextOnly_noVerbalAnnounce() {
        let view = makeView()
        view.render([letteratura("l1", "UNOVICI, Pesca nei laghi inventati, 1970.")])
        XCTAssertEqual(cell(view, 0).accessibilityLabel, "UNOVICI, Pesca nei laghi inventati, 1970.")
    }

    func test_bibliography_bodyAndNoteDoNotPlayBibliographyEarcon() {
        let view = makeView()
        let spy = SignalPlayerSpy()
        view.signalPlayer = spy
        view.render([bodySegment("b", "Corpo."), noteSegment("n", "12. Cfr. art. 1.", length: "SHORT")])
        focusAll(view)
        XCTAssertFalse(spy.played.contains(.bibliography), "corpo e note non innescano l'earcon bibliografia")
    }

    // MARK: - Memory refresh (§ 7.4/§ 7.5): rinfresco anteposto, contenuto integro

    func test_spokenComposition_includesMemoryRefresh() {
        let seg = ContentSegment(id: "n", role: "NOTE", text: "contenuto della nota.", lengthCategory: "LONG",
                                 acousticIntro: "Nota lunga.", memoryRefresh: "il contesto del richiamo")
        XCTAssertEqual(ReadingSpeech.spokenText(for: seg),
                       "Nota lunga. il contesto del richiamo contenuto della nota.")
        XCTAssertEqual(ReadingSpeech.spoken(intro: "", segment: seg),
                       "il contesto del richiamo contenuto della nota.")
    }

    func test_deferredNote_label_prependsRefresh_keepsContent_replacesVerbalIntro() {
        let view = makeView()
        view.render([ContentSegment(id: "nt", role: "NOTE", text: "Cfr. art. 1218 c.c. sulla responsabilità del debitore.",
                                    lengthCategory: "LONG", acousticIntro: "Nota lunga.",
                                    memoryRefresh: "la maturazione del grano nel podere")])
        let label = cell(view, 0).accessibilityLabel ?? ""
        XCTAssertTrue(label.hasPrefix("la maturazione del grano nel podere"), "il rinfresco è anteposto: \(label)")
        XCTAssertTrue(label.contains("Cfr. art. 1218 c.c. sulla responsabilità del debitore."), "contenuto integro: \(label)")
        XCTAssertFalse(label.contains("Nota lunga."), "il segnale-nota sostituisce l'intro verbale")
    }

    func test_bodySegment_withoutRefresh_spokenUnchanged() {
        let body = bodySegment("b", "Un paragrafo qualunque del corpo.")
        XCTAssertEqual(ReadingSpeech.spokenText(for: body), "Un paragrafo qualunque del corpo.")
    }

    // MARK: - Navigazione per intestazioni: mappa dei livelli, indice, sequenza, per-livello

    func test_headingLevel_mapsRolesToLevels() {
        XCTAssertEqual(ReadingSpeech.headingLevel(for: "HEADING_1"), 1)
        XCTAssertEqual(ReadingSpeech.headingLevel(for: "HEADING_2"), 2)
        XCTAssertEqual(ReadingSpeech.headingLevel(for: "HEADING_3"), 3)
        XCTAssertEqual(ReadingSpeech.headingLevel(for: "HEADING_4"), 4)
        XCTAssertEqual(ReadingSpeech.headingLevel(for: "ARTICLE_HEADER"), 5, "l'articolo dei codici è il livello 5")
        XCTAssertNil(ReadingSpeech.headingLevel(for: "BODY"))
        XCTAssertNil(ReadingSpeech.headingLevel(for: "NOTE"))
        XCTAssertNil(ReadingSpeech.headingLevel(for: SECTION_DIVIDER_ROLE), "il divisore sintetico è fuori dal rotore")
    }

    func test_headingIndex_capturesAllHeadingsWithLevels_inOrder() {
        let view = makeView()
        view.render([
            bodySegment("h1", "Libro", role: "HEADING_1"),
            bodySegment("b0", "corpo"),
            bodySegment("h2", "Titolo", role: "HEADING_2"),
            bodySegment("a1", "Art. 1", role: "ARTICLE_HEADER"),
            bodySegment("b1", "corpo"),
            bodySegment("a2", "Art. 2", role: "ARTICLE_HEADER"),
            bodySegment("h4", "Sezione", role: "HEADING_4"),
        ])
        XCTAssertEqual(view.headingIndex.map { $0.index }, [0, 2, 3, 5, 6])
        XCTAssertEqual(view.headingIndex.map { $0.level }, [1, 2, 5, 5, 4])
        XCTAssertEqual(view.headingLevelsPresent, [1, 2, 4, 5])
    }

    func test_nextHeadingIndex_sequence_anyLevel_forwardAndBackward() {
        let view = makeView()
        view.render([
            bodySegment("h1", "Libro", role: "HEADING_1"),        // 0
            bodySegment("b0", "corpo"),                            // 1
            bodySegment("a1", "Art. 1", role: "ARTICLE_HEADER"),   // 2
            bodySegment("b1", "corpo"),                            // 3
            bodySegment("a2", "Art. 2", role: "ARTICLE_HEADER"),   // 4
        ])
        XCTAssertEqual(view.nextHeadingIndex(from: -1, level: nil, forward: true), 0)
        XCTAssertEqual(view.nextHeadingIndex(from: 0, level: nil, forward: true), 2)
        XCTAssertEqual(view.nextHeadingIndex(from: 2, level: nil, forward: true), 4)
        XCTAssertNil(view.nextHeadingIndex(from: 4, level: nil, forward: true), "oltre l'ultimo titolo → nil")
        XCTAssertEqual(view.nextHeadingIndex(from: 4, level: nil, forward: false), 2)
        XCTAssertEqual(view.nextHeadingIndex(from: 2, level: nil, forward: false), 0)
        XCTAssertNil(view.nextHeadingIndex(from: 0, level: nil, forward: false), "prima del primo → nil")
    }

    func test_nextHeadingIndex_perLevel_reachesOnlyThatLevel() {
        let view = makeView()
        view.render([
            bodySegment("h1a", "Libro I", role: "HEADING_1"),     // 0  L1
            bodySegment("a1", "Art. 1", role: "ARTICLE_HEADER"),   // 1  L5
            bodySegment("a2", "Art. 2", role: "ARTICLE_HEADER"),   // 2  L5
            bodySegment("h1b", "Libro II", role: "HEADING_1"),    // 3  L1
            bodySegment("a3", "Art. 3", role: "ARTICLE_HEADER"),   // 4  L5
        ])
        // Livello 1: solo i due LIBRO.
        XCTAssertEqual(view.nextHeadingIndex(from: -1, level: 1, forward: true), 0)
        XCTAssertEqual(view.nextHeadingIndex(from: 0, level: 1, forward: true), 3)
        XCTAssertNil(view.nextHeadingIndex(from: 3, level: 1, forward: true))
        // Livello 5: solo gli articoli, saltando i LIBRO in mezzo.
        XCTAssertEqual(view.nextHeadingIndex(from: 0, level: 5, forward: true), 1)
        XCTAssertEqual(view.nextHeadingIndex(from: 2, level: 5, forward: true), 4, "salta il Libro II, va al prossimo articolo")
        XCTAssertEqual(view.nextHeadingIndex(from: 4, level: 5, forward: false), 2)
    }

    // MARK: - Helper PDF sintetici

    static func makeSyntheticSamplePDF() -> URL {
        let pageRect = CGRect(x: 0, y: 0, width: 595, height: 842)
        let blocks: [(text: String, size: CGFloat, bold: Bool)] = [
            ("Capitolo Primo — Le obbligazioni", 24, true),
            ("Il rapporto obbligatorio lega due soggetti determinati: il creditore e il debitore.", 11, false),
            ("Il mugnaio consegna la farina pattuita, che deve avere un prezzo stimabile in denaro.", 11, false),
            ("Il ritardo obbliga chi doveva consegnare a rimborsare il prezzo secondo le regole generali.", 11, false),
            ("Sezione I — La prestazione", 18, true),
            ("La consegna può riguardare grano, farina o crusca a seconda del contratto stipulato.", 11, false),
            ("Cfr. art. 1218 c.c. sulla responsabilità del debitore.", 8, false),
        ]
        let renderer = UIGraphicsPDFRenderer(bounds: pageRect)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("scabo_demo_synthetic_\(UUID().uuidString).pdf")
        try? renderer.writePDF(to: url) { ctx in
            ctx.beginPage()
            var y: CGFloat = 60
            for b in blocks {
                let font: UIFont = b.bold ? UIFont.boldSystemFont(ofSize: b.size) : UIFont.systemFont(ofSize: b.size)
                (b.text as NSString).draw(at: CGPoint(x: 72, y: y),
                                          withAttributes: [.font: font, .foregroundColor: UIColor.black])
                y += b.size + 14
            }
        }
        return url
    }

    static func sampledPDF(at source: URL, from startPage: Int = 0, count: Int) -> URL? {
        guard let document = PDFDocument(url: source), document.pageCount > 0 else { return nil }
        let sample = PDFDocument()
        let start = max(0, min(startPage, document.pageCount - 1))
        let end = min(start + count, document.pageCount)
        for index in start..<end {
            guard let page = document.page(at: index)?.copy() as? PDFPage else { continue }
            sample.insert(page, at: sample.pageCount)
        }
        guard sample.pageCount > 0 else { return nil }
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("scabo_demo_sample_\(UUID().uuidString).pdf")
        return sample.write(to: url) ? url : nil
    }

    private static func privateFixtureURL(_ slug: String) -> URL {
        URL(fileURLWithPath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent()
            .deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("pipeline/tests/fixtures/private/\(slug).pdf")
    }
}

/// Le prove della vista di lettura non parlano dell'atmosfera: usano quella di serie. Nell'app l'atmosfera va sempre detta
/// (`resolveReadingStyle` non ha un valore di serie, apposta).
func resolveReadingStyle(source: AppearanceSource, preset: ReadingPreset, spacing: SpacingProfile, accent: AccentMode, readingGuide: Bool,
                         noteSpokenLabels: Bool = false, noteVisualBox: Bool = false, traits: SystemAppearanceTraits) -> ResolvedReadingStyle {
    ScaboCore.resolveReadingStyle(source: source, preset: preset, spacing: spacing, accent: accent, readingGuide: readingGuide,
                                  noteSpokenLabels: noteSpokenLabels, noteVisualBox: noteVisualBox, atmosphere: DEFAULT_ATMOSPHERE, traits: traits)
}
