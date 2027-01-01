//
//  KeyboardAndLanguageTests.swift
//  ScaboAppTests
//
//  Le due lacune WCAG di livello A chiuse nel giro «accessibilità e completamento» (2026-10-18): la TASTIERA (2.1.1
//  Keyboard, 2.1.2 No Keyboard Trap) e la LINGUA DEL DOCUMENTO (3.1.1 Language of Page). Qui la parte verificabile senza
//  tastiera vera: il catalogo dei tasti, i comandi dello split e la metà che comanda, il salto fra nota e richiamo da
//  tastiera, la lingua ricavata dal testo. La tastiera vera del simulatore la provano i test d'interfaccia
//  (`KeyboardUITests`). Testi inventati.
//

import UIKit
import XCTest

@testable import ScaboApp
import ScaboChain
import ScaboCore

final class KeyboardAndLanguageTests: XCTestCase {

    override func tearDown() {
        LibraryService.shared.store.setSplitState(nil)   // lo split scrive lo stato nello store al caricamento
        super.tearDown()
    }

    // MARK: - Catalogo dei tasti

    func test_catalog_noteJumpKey_isCommandJ_andDescribed() {
        let jump = KeyboardCommandsCatalog.reading.first { $0.id == "noteJump" }
        XCTAssertEqual(jump?.input, "j")
        XCTAssertEqual(jump?.modifiers, .command)
        XCTAssertEqual(jump?.displayKeys, "⌘ J")
        XCTAssertEqual(jump?.spokenKeys, "Comando più tasto J")
        XCTAssertTrue(jump?.description.contains("Vai al testo del richiamo") ?? false, "lo stesso delle azioni VoiceOver")
    }

    func test_catalog_splitCommands_chooseTheHalf_withOptionCommandArrows() {
        let split = KeyboardCommandsCatalog.split
        XCTAssertEqual(split.map(\.id), ["splitLeft", "splitRight"])
        XCTAssertEqual(split.map(\.input), [UIKeyCommand.inputLeftArrow, UIKeyCommand.inputRightArrow])
        for c in split {
            XCTAssertEqual(c.modifiers, [.command, .alternate], "modificati: niente collisioni coi tasti nudi di Accesso completo da tastiera")
            XCTAssertFalse(c.title.isEmpty)
            XCTAssertFalse(c.description.isEmpty)
        }
        XCTAssertEqual(split.first?.displayKeys, "⌘ ⌥ ←")
        XCTAssertEqual(split.first?.spokenKeys, "Comando più Opzione più freccia sinistra")
    }

    /// Una tabella sola dagli id del catalogo alle azioni del lettore: ogni comando di lettura ne ha una (un id nuovo senza
    /// azione non darebbe nessun tasto, né nel lettore né nello split).
    func test_catalog_everyReadingCommand_hasAnActionInTheReader() {
        for spec in KeyboardCommandsCatalog.reading {
            XCTAssertTrue(ContinuousReadingViewController.hasKeyboardAction(forCommandId: spec.id), "azione per «\(spec.id)»")
        }
        XCTAssertFalse(ContinuousReadingViewController.hasKeyboardAction(forCommandId: "nessuno"))
    }

    func test_catalog_noKeyCombinationOrIdTwice_acrossReadingAndSplit() {
        let all = KeyboardCommandsCatalog.reading + KeyboardCommandsCatalog.split
        let keys = all.flatMap { spec in ([spec.input] + spec.alternateInputs).map { "\($0)|\(spec.modifiers.rawValue)" } }
        XCTAssertEqual(Set(keys).count, keys.count, "ogni combinazione una volta sola, alternative comprese")
        XCTAssertEqual(Set(all.map(\.id)).count, all.count, "ogni id una volta sola")
    }

    /// Sulla tastiera italiana l'«=» è Maiuscole+0 e il sistema non lo riconosce come ⌘=: il testo più grande ha anche ⌘+
    /// (misura del giro con la tastiera del simulatore in italiano: ⌘⇧0 e ⌘+ non facevano nulla, ⌘- sì).
    func test_catalog_textLarger_hasCommandPlus_forTheItalianKeyboard() {
        let larger = KeyboardCommandsCatalog.reading.first { $0.id == "textLarger" }
        XCTAssertEqual(larger?.input, "=")
        XCTAssertEqual(larger?.alternateInputs, ["+"])
        let commands = larger?.makeKeyCommands(action: #selector(NSObject.copy)) ?? []
        XCTAssertEqual(commands.map(\.input), ["=", "+"])
        XCTAssertEqual(commands.map { $0.modifierFlags }, [.command, .command])
        XCTAssertFalse(commands[0].attributes.contains(.hidden), "il tasto principale si mostra tenendo premuto ⌘")
        XCTAssertTrue(commands[1].attributes.contains(.hidden), "l'alternativa non compare due volte nell'elenco di sistema")
    }

    // MARK: - Split: i tasti alla metà che comanda

    private func makeHalf(_ mark: String) -> ContinuousReadingViewController {
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: [
            ContentSegment(id: "s0", role: "HEADING_1", text: "Capitolo \(mark)", lengthCategory: "", acousticIntro: ""),
            ContentSegment(id: "s1", role: "BODY", text: "Il mulino \(mark) gira.", lengthCategory: "", acousticIntro: ""),
        ])], totalSegments: 2)
        return ContinuousReadingViewController(content: content, embedded: true)
    }

    private func makeSplit() -> SplitScreenViewController {
        let vc = SplitScreenViewController.makeForTesting(
            left: makeHalf("sinistro"), right: makeHalf("destro"),
            split: SplitState(leftDocumentId: "a", rightDocumentId: "b"))
        vc.view.frame = CGRect(x: 0, y: 0, width: 1194, height: 834)
        vc.loadViewIfNeeded()
        vc.view.layoutIfNeeded()
        return vc
    }

    func test_split_takesTheKeys_withEveryReadingCommandAndTheTwoHalfCommands() {
        let vc = makeSplit()
        XCTAssertTrue(vc.canBecomeFirstResponder, "nello split il primo destinatario dei tasti è lo split")
        let ids = (vc.keyCommands ?? []).compactMap { $0.propertyList as? String }
        let specs = KeyboardCommandsCatalog.reading + KeyboardCommandsCatalog.split
        XCTAssertEqual(Set(ids), Set(specs.map(\.id)))
        XCTAssertEqual(ids.count, specs.reduce(0) { $0 + 1 + $1.alternateInputs.count }, "anche i tasti alternativi")
        for cmd in vc.keyCommands ?? [] {
            XCTAssertFalse(cmd.discoverabilityTitle?.isEmpty ?? true, "ogni comando ha un nome nel pannello dei tasti di sistema")
        }
    }

    func test_split_commandingHalf_followsTheActiveContainer_andRemembersTheLastHalf() {
        let vc = makeSplit()
        // ciclo dello scrub (§ 11.8): testo A, barra A, barra di split, barra B, testo B, linea
        var sides: [SplitSide] = [vc.commandingSideForTesting]
        for _ in 0..<6 { vc.advanceActiveForTesting(); sides.append(vc.commandingSideForTesting) }
        XCTAssertEqual(sides, [.left, .left, .left, .right, .right, .right, .left],
                       "barra di split e linea: comanda l'ultima metà che ha comandato")
        vc.selectCommandingSide(.right)
        XCTAssertEqual(vc.activeContainerIndexForTesting, 4, "⌥⌘→: il testo della metà destra")
        XCTAssertEqual(vc.commandingSideForTesting, .right)
        vc.selectCommandingSide(.left)
        XCTAssertEqual(vc.activeContainerIndexForTesting, 0, "⌥⌘←: il testo della metà sinistra")
        XCTAssertEqual(vc.commandingSideForTesting, .left)
    }

    func test_split_sideOfEveryContainer() {
        XCTAssertEqual((0..<6).map { SplitScreenViewController.side(ofContainerAt: $0) },
                       [.left, .left, nil, .right, .right, nil])
    }

    // MARK: - Salto fra nota e richiamo da tastiera (⌘J)

    private func noteBook() -> [ContentSegment] {
        let refresh = "Il mugnaio apre le chiuse quando la piena del fiume arriva al ponte"
        return [
            ContentSegment(id: "n0", role: "HEADING_1", text: "Capitolo primo", lengthCategory: "", acousticIntro: ""),
            ContentSegment(id: "n1", role: "BODY", text: "\(refresh) 1, e la ruota gira fino a sera.",
                           lengthCategory: "", acousticIntro: ""),
            ContentSegment(id: "n2", role: "BODY", text: "Un paragrafo che separa il richiamo dalla nota.",
                           lengthCategory: "", acousticIntro: ""),
            ContentSegment(id: "n3_n0", role: "NOTE", text: "1 Una nota lunga sul mulino e sulla piena del fiume.",
                           lengthCategory: "LONG", acousticIntro: "", memoryRefresh: refresh),
            ContentSegment(id: "n4", role: "BODY", text: "Il faro si accende quando scende la sera.",
                           lengthCategory: "", acousticIntro: ""),
        ]
    }

    func test_commandJ_fromTheNote_goesToTheCall_andBack() {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        let segs = noteBook()
        view.render(segs)
        view.layoutIfNeeded()
        view.cellDidBecomeFocused(index: 3, segment: segs[3])     // in lettura: la nota
        XCTAssertTrue(view.jumpBetweenNoteAndCall(), "dalla nota c'è il testo del richiamo")
        XCTAssertEqual(view.currentOrTopIndex, 1, "il testo del richiamo")
        XCTAssertTrue(view.jumpBetweenNoteAndCall(), "dal richiamo c'è la nota")
        XCTAssertEqual(view.currentOrTopIndex, 3, "di nuovo la nota")
    }

    func test_commandJ_whereThereIsNothingToReach_doesNotMove() {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        let segs = noteBook()
        view.render(segs)
        view.layoutIfNeeded()
        view.cellDidBecomeFocused(index: 4, segment: segs[4])     // un paragrafo senza note
        XCTAssertFalse(view.jumpBetweenNoteAndCall())
        XCTAssertEqual(view.currentOrTopIndex, 4, "la lettura resta dov'era")
    }

    // MARK: - Lingua del documento (WCAG 3.1.1)

    private static let italianText = """
        Il mulino sorgeva sulla riva del fiume, all'ombra di tre grandi pioppi che d'estate davano fresco ai carrettieri. \
        Ogni mattina il mugnaio apriva le chiuse, controllava la ruota e annotava sul registro il peso dei sacchi arrivati \
        dalle cascine della pianura. Quando la piena di primavera saliva fino al ponte, la ruota girava più veloce e il \
        rumore delle macine si sentiva fino alla piazza del paese, dove i ragazzi aspettavano il carro della farina. \
        D'inverno, invece, il ghiaccio fermava ogni cosa e il mugnaio passava le giornate a riparare le pale consumate.
        """

    private static let englishText = """
        The lighthouse stood at the end of a narrow road that crossed the dunes, and the keeper walked it twice a day in \
        every season. In the morning he cleaned the great lens, trimmed the wicks and wrote the weather in a heavy book \
        that his grandfather had started many years before. In the evening he climbed the spiral stairs again, lit the \
        lamp and watched the fishing boats come back to the harbour one after another, counting them until the last one \
        was safely inside. On stormy nights he did not sleep at all, and his wife brought him tea and bread at midnight.
        """

    private func segments(_ text: String, times: Int) -> [ContentSegment] {
        (0..<times).map { ContentSegment(id: "s\($0)", role: "BODY", text: text, lengthCategory: "", acousticIntro: "") }
    }

    func test_language_italianBook_isItalian() {
        XCTAssertEqual(DocumentLanguage.code(for: segments(Self.italianText, times: 12)), "it")
    }

    func test_language_bookClearlyInAnotherLanguage_isThatLanguage() {
        XCTAssertEqual(DocumentLanguage.code(for: segments(Self.englishText, times: 12)), "en")
    }

    func test_language_shortSample_staysItalian() {
        // meno di `minimumSample` caratteri: troppo poco per cambiare lingua
        XCTAssertLessThan(Self.englishText.count, DocumentLanguage.minimumSample)
        XCTAssertEqual(DocumentLanguage.code(for: segments(Self.englishText, times: 1)), "it")
    }

    /// La prima riga stampata non decide più per tutto il libro: una riga italiana di copertina davanti a un libro inglese, e il contrario.
    /// Fino alla build 79 il riconoscitore, davanti al campione intero, ne guardava solo i primi cento caratteri.
    func test_language_theFirstLineDoesNotDecide() {
        func book(_ opening: String, _ text: String) -> [ContentSegment] {
            [ContentSegment(id: "c", role: "HEADING_1", text: opening, lengthCategory: "", acousticIntro: "")] + segments(text, times: 12)
        }
        let italian = "Quaderni della scuola del mulino, collana di studi sulla vita della pianura e dei suoi fiumi, numero quattordici, dicembre"
        let english = "Notes of the lighthouse school, a series of studies on the life of the coast and of its harbours, number fourteen, December"
        XCTAssertEqual(DocumentLanguage.code(for: book(italian, Self.englishText)), "en")
        XCTAssertEqual(DocumentLanguage.code(for: book(english, Self.italianText)), "it")
        // Una copertina di soli nomi, che non dice nessuna lingua.
        XCTAssertEqual(DocumentLanguage.code(for: book("A. Brambilla, C. Dubois, E. Fischer, G. Hansen, I. Jansen, K. Larsen, M. Novak, O. Petrov, R. Silva", Self.englishText)), "en")
    }

    /// Sigle, numeri e formule somigliano a lingue qualunque: i pezzi incerti non danno la voce al libro. E un documento di sole tabelle prende la
    /// lingua delle sue scritte, mai quella della parola con cui l'app le annuncia.
    func test_language_codesAndFormulasStayItalian_tablesOnlySpeakTheirLanguage() {
        let codes = "QX 14-B, DKR 7/2, SUP 33 — KLM/88 TR.4, IND 5-07; PAK 19, RAN 2-C, MEN 61/4, KAL 8, DAR 13-D, SIN 40, BUK 6/9, LAN 77-E, TUR 3."
        XCTAssertEqual(DocumentLanguage.code(for: segments(codes, times: 40)), "it")
        let formulas = "x² + y² = z²; ∫ f(x) dx = F(b) − F(a); σ = √(p(1−p)/n); w·K(t) ≤ λ·max(0, S−K); dz/dt = μ·z + σ·W; Σ a_i·b_i = c; k_w = 1/n"
        XCTAssertEqual(DocumentLanguage.code(for: segments(formulas, times: 40)), "it")
        for (text, words) in [(codes, false), (formulas, false), (Self.englishText, true), (Self.italianText, true), ("灯台の番人は毎日二回狭い道を歩きます。", true), ("", false)] {
            XCTAssertEqual(DocumentLanguage.isMadeOfWords(text), words, text)
        }
        func table(_ text: String) -> ContentSegment {
            ContentSegment(id: "vr", role: VISUAL_RESOURCE_ROLE, text: "Tabella", lengthCategory: "", acousticIntro: "",
                           visualResource: VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [0, 0, 100, 100], containedElements: 0,
                                                                 content: VisualResourceContent(rows: [[text]])))
        }
        XCTAssertEqual(DocumentLanguage.code(for: (0..<12).map { _ in table(Self.englishText) }), "en")
        XCTAssertEqual(DocumentLanguage.code(for: (0..<12).map { _ in table(Self.italianText) }), "it")
        // Con un titolo solo il testo non basta ancora a dirlo: contano le tabelle.
        let title = ContentSegment(id: "t", role: "HEADING_1", text: "The keeper of the lighthouse", lengthCategory: "", acousticIntro: "")
        XCTAssertEqual(DocumentLanguage.code(for: [title] + (0..<12).map { _ in table(Self.englishText) }), "en")
    }

    // MARK: - I capoversi interi in un'altra lingua (WCAG 3.1.2, decisione 55)

    private func paragraph(_ text: String, role: String = "BODY") -> ContentSegment {
        ContentSegment(id: "p", role: role, text: text, lengthCategory: "", acousticIntro: "")
    }

    func test_paragraphLanguage_wholeParagraphOnly() {
        XCTAssertEqual(DocumentLanguage.paragraphCode(for: paragraph(Self.englishText), in: "it"), "en")
        XCTAssertEqual(DocumentLanguage.paragraphCode(for: paragraph(Self.italianText), in: "en"), "it", "vale anche al contrario")
        XCTAssertNil(DocumentLanguage.paragraphCode(for: paragraph(Self.italianText), in: "it"))
        // Una frase italiana con dentro una frase inglese: la voce non cambia.
        XCTAssertNil(DocumentLanguage.paragraphCode(for: paragraph(Self.italianText + " " + Self.englishText), in: "it"))
        XCTAssertNil(DocumentLanguage.paragraphCode(for: paragraph("Il mugnaio lesse ad alta voce la vecchia insegna del faro, che diceva così: "
            + "«the keeper of the lighthouse walks the narrow road twice a day in every season», e poi tornò alla sua ruota."), in: "it"))
        // Poche parole: non c'è abbastanza testo per decidere.
        XCTAssertNil(DocumentLanguage.paragraphCode(for: paragraph("The lighthouse stood near our little harbour."), in: "it"))
    }

    func test_paragraphLanguage_neverForNotesHeadingsAndResources() {
        for role in ["NOTE", "NOTE_CONTINUATION", "EDITORIAL_NOTE", "HEADING_2", VISUAL_RESOURCE_ROLE] {
            XCTAssertNil(DocumentLanguage.paragraphCode(for: paragraph(Self.englishText, role: role), in: "it"), role)
        }
    }

    func test_paragraphLanguage_theCellDeclaresIt_theNeighboursKeepTheBookLanguage() {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        var segs = segments(Self.italianText, times: 12)
        segs.insert(paragraph(Self.englishText), at: 1)
        segs.insert(ContentSegment(id: "n", role: "NOTE", text: "1 " + Self.englishText, lengthCategory: "LONG", acousticIntro: "Nota lunga."), at: 2)
        view.render(segs)
        view.layoutIfNeeded()
        func voices() throws -> [[String]] { try (0..<4).map { spokenRuns(of: try XCTUnwrap(view.makeConfiguredCellForTesting(at: $0))).map(\.language) } }
        XCTAssertEqual(try voices(), [["it"], ["en"], ["it"], ["it"]])
        // Un flusso nuovo non eredita le lingue di quello di prima.
        view.render(segments(Self.italianText, times: 12))
        XCTAssertEqual(try voices(), [["it"], ["it"], ["it"], ["it"]])
    }

    func test_language_uncertainMix_staysItalian() {
        // metà e metà: nessuna lingua ha più della metà delle lettere, resta l'italiano
        let mixed = (0..<12).map { i in
            ContentSegment(id: "m\(i)", role: "BODY", text: i % 2 == 0 ? Self.italianText : Self.englishText,
                           lengthCategory: "", acousticIntro: "")
        }
        XCTAssertEqual(DocumentLanguage.code(for: mixed), "it")
    }

    func test_language_sample_skipsVisualResources_andIsBounded() {
        var segs = segments(Self.italianText, times: 400)
        segs.insert(ContentSegment(id: "vr", role: VISUAL_RESOURCE_ROLE, text: "Risorsa visiva: tabella",
                                   lengthCategory: "", acousticIntro: ""), at: 0)
        let sample = DocumentLanguage.sample(segs)
        XCTAssertFalse(sample.contains("Risorsa visiva"), "l'annuncio della risorsa visiva non è testo del documento")
        XCTAssertLessThanOrEqual(sample.count, DocumentLanguage.maximumSample + Self.italianText.count + 1)
    }

    func test_language_onAHugeBook_isQuick() {
        // un codice ha decine di migliaia di segmenti e la lingua si ricava all'apertura, sul thread principale
        let segs = segments(Self.italianText, times: 50_000)
        let start = Date()
        XCTAssertEqual(DocumentLanguage.code(for: segs), "it")
        let seconds = Date().timeIntervalSince(start)
        print("LINGUA_TEMPO|50000 segmenti|\(String(format: "%.3f", seconds)) s")
        XCTAssertLessThan(seconds, 2.0, "la lingua di un libro enorme si ricava in poco tempo")
    }

    func test_language_readingCell_declaresTheDocumentLanguage() {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        view.render(segments(Self.englishText, times: 12))
        view.layoutIfNeeded()
        XCTAssertEqual(view.contentLanguage, "en")
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 0).map { spokenRuns(of: $0).map(\.language) }, ["en"])
        view.render(segments(Self.italianText, times: 12))
        view.layoutIfNeeded()
        XCTAssertEqual(view.makeConfiguredCellForTesting(at: 0).map { spokenRuns(of: $0).map(\.language) }, ["it"])
    }

    // MARK: - Ogni parola con la sua voce (decisione 59)

    /// Il flusso inglese con ogni specie di parola dell'app: qualifica, introduzione, risorsa visiva, avvisi, valore.
    private func englishFlow() -> [ContentSegment] {
        func seg(_ id: String, _ role: String, _ text: String, intro: String = "", length: String = "", resource: VisualResourcePayload? = nil) -> ContentSegment {
            ContentSegment(id: id, role: role, text: text, lengthCategory: length, acousticIntro: intro, memoryRefresh: "", sourcePage: 1, visualResource: resource)
        }
        return [
            seg("h", "HEADING_2", "The keeper"),
            seg("r", "BODY", "The keeper shall, inizio testo barrato, not sleep, fine testo barrato, keep the lamp lit."),
            seg("v", VISUAL_RESOURCE_ROLE, "Tabella: Boats by month", resource: VisualResourcePayload(kind: .table, pageIndex: 2, bbox: [0, 0, 1, 1], containedElements: 0)),
            seg("b", "EXAMPLE_BOX", "A short story of the harbour.", intro: "Riquadro."),
        ] + segments(Self.englishText, times: 12)
    }

    func test_englishBook_theAppWordsAreItalian_theBookWordsEnglish() throws {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        view.render(englishFlow())
        view.layoutIfNeeded()
        func cell(_ i: Int) throws -> SegmentCell { try XCTUnwrap(view.makeConfiguredCellForTesting(at: i)) }
        XCTAssertEqual(spokenRuns(of: try cell(0)), [.init("it", "Intestazione di livello 2. "), .init("en", "The keeper")])
        XCTAssertEqual(spokenRuns(of: try cell(1)), [
            .init("en", "The keeper shall, "), .init("it", "inizio testo barrato, "), .init("en", "not sleep, "), .init("it", "fine testo barrato, "), .init("en", "keep the lamp lit.")])
        XCTAssertEqual(spokenRuns(of: try cell(2)), [.init("it", "Tabella: "), .init("en", "Boats by month")])
        XCTAssertEqual(try cell(2).accessibilityValue, "pagina 3 del file originale")
        XCTAssertEqual(spokenRuns(of: try cell(3)), [.init("it", "Riquadro. "), .init("en", "A short story of the harbour.")])
        for i in 0..<4 {
            let c = try cell(i)
            XCTAssertEqual(c.accessibilityLanguage, "it", "ciò che VoiceOver aggiunge di suo si dice in italiano")
            XCTAssertEqual(c.accessibilityLabel, ReadingSpeech.intendedAccessibilityLabel(for: try XCTUnwrap(c.segment)), "le parole sono quelle di sempre")
        }
    }

    /// In un libro italiano l'etichetta è la stringa semplice di sempre, senza attributi; una cella riusata non tiene quelli di prima.
    func test_italianBook_keepsThePlainLabel_alsoInAReusedCell() throws {
        let view = ContinuousReadingView(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        view.render(englishFlow())
        let cell = try XCTUnwrap(view.makeConfiguredCellForTesting(at: 0))
        XCTAssertEqual(spokenRuns(of: cell).count, 2)
        let heading = ContentSegment(id: "h", role: "HEADING_1", text: "Il mulino", lengthCategory: "", acousticIntro: "")
        SpokenLanguage.set(ReadingSpeech.pieces(for: heading), bookLanguage: "it", on: cell)
        XCTAssertEqual(cell.accessibilityLabel, "Intestazione di livello 1. Il mulino")
        XCTAssertEqual(spokenRuns(of: cell), [.init("it", "Intestazione di livello 1. Il mulino")])
    }

    /// Le righe della ricerca: il contesto e il titolo della sezione col capitolo che si chiama «1», che non si confonde col numero della nota né con la pagina.
    func test_search_theContextAndTheSectionSpeakTheBookLanguage() throws {
        func seg(_ id: String, _ role: String, _ text: String, intro: String = "", length: String = "") -> ContentSegment {
            ContentSegment(id: id, role: role, text: text, lengthCategory: length, acousticIntro: intro)
        }
        let session = BookSearchSession(segments: [seg("h", "HEADING_1", "1"), seg("b", "BODY", "The lantern burned all night."),
                                                   seg("n", "NOTE", "12 The lantern was made of brass.", intro: "Nota.", length: "SHORT")], settingsProvider: { .standard })
        session.bookLanguage = "en"
        let r = session.searchNow("lantern", wholeWord: false)
        XCTAssertEqual(r.hits.count, 2)
        let window = BookSearchViewController.makeForTesting(session: session, pageProvider: { _ in 1 })
        window.loadViewIfNeeded()
        let table = try XCTUnwrap(window.view.subviews.compactMap { $0 as? UITableView }.first), section = table.numberOfSections - 1
        let rows = (1...2).map { window.tableView(table, cellForRowAt: IndexPath(row: $0, section: section)) }
        XCTAssertEqual(spokenRuns(of: rows[0]), [.init("en", "The lantern burned all night. 1"), .init("it", ", pagina 1.")])
        XCTAssertEqual(spokenRuns(of: rows[1]).map(\.text).joined(), rows[1].accessibilityLabel)
        XCTAssertEqual(spokenRuns(of: rows[1]).filter { $0.language == "it" }.map(\.text), [" Nella nota 12, ", ", pagina 1."])
    }

    func test_bookmarkPreviews_sayTheKindInItalian() {
        let label = UILabel()
        SpokenLanguage.set(book: "Tabella: Boats by month", language: "en", on: label)
        XCTAssertEqual(spokenRuns(of: label), [.init("it", "Tabella: "), .init("en", "Boats by month")])
        // Un punto da solo non diventa un pezzo a sé: VoiceOver ne direbbe il nome.
        SpokenLanguage.set(book: "Inizio testo barrato, old road, fine testo barrato.", language: "en", on: label)
        XCTAssertEqual(spokenRuns(of: label), [.init("it", "Inizio testo barrato, "), .init("en", "old road, "), .init("it", "fine testo barrato.")])
    }

    func test_quickConsult_theTitlesSpeakTheBookLanguage_theRestItalian() throws {
        let nodes = [QuickConsultNode(role: "HEADING_1", depth: 1, title: "The lighthouse", headingId: "h1", firstPage: 0, lastPage: 1, children: [], contentIds: ["c1"])]
        let view = QuickConsultView(roots: nodes, nodeText: ["c1": "The lamp is lit."], documentTitle: "Prova", expanded: ["h1"])
        view.bookLanguage = "en"
        view.frame = CGRect(x: 0, y: 0, width: 393, height: 600)
        view.layoutIfNeeded()
        let table = try XCTUnwrap(view.subviews.compactMap { $0 as? UITableView }.first)
        let title = view.tableView(table, cellForRowAt: IndexPath(row: 0, section: 0)), content = view.tableView(table, cellForRowAt: IndexPath(row: 1, section: 0))
        XCTAssertEqual(spokenRuns(of: title), [.init("en", "The lighthouse"), .init("it", ", pagine da 1 a 2")])
        XCTAssertEqual([title.accessibilityValue, title.accessibilityLanguage], ["espanso", "it"])
        XCTAssertEqual(spokenRuns(of: content), [.init("en", "The lamp is lit.")])
    }
}

/// Un pezzo di ciò che VoiceOver riceve da un elemento: la lingua con cui lo dice, e le parole.
struct SpokenRun: Equatable {
    var language: String
    var text: String
    init(_ language: String, _ text: String) { self.language = language; self.text = text }
}

/// L'etichetta di un elemento divisa per lingua: quella degli attributi, e dove non c'è quella dell'elemento.
func spokenRuns(of element: NSObject) -> [SpokenRun] {
    let label = element.accessibilityAttributedLabel ?? NSAttributedString(string: element.accessibilityLabel ?? "")
    var out: [SpokenRun] = []
    label.enumerateAttribute(.accessibilitySpeechLanguage, in: NSRange(location: 0, length: label.length)) { value, range, _ in
        let language = value as? String ?? element.accessibilityLanguage ?? "nessuna", text = (label.string as NSString).substring(with: range)
        if out.last?.language == language { out[out.count - 1].text += text } else { out.append(SpokenRun(language, text)) }
    }
    return out
}
