//
//  TextSizedNotesAndTitlesTests.swift
//  ScaboCoreTests
//
//  Note e titoli stampati alla taglia del testo (`TextSizedNotesAndTitles.swift`, giro 2 del banco di finanza). Testi sintetici e neutri.
//

import XCTest
@testable import ScaboCore

final class TextSizedNotesAndTitlesTests: XCTestCase {

    private let W = 600.0, H = 800.0
    private static let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo", "La fornaia", "Il campanaro"]
    private static let what = ["ripara la ruota del vecchio mulino", "conta le reti stese sul molo", "apre la chiusa del canale", "raccoglie le noci nel cortile",
                               "accende il lume della torre", "scende al molo con le ceste", "pulisce il pozzo della piazza", "porta la farina al forno",
                               "chiama i ragazzi della scuola", "guarda le nuvole sopra il lago", "lega la barca al palo"]
    private static let when = ["prima dell'alba", "dopo la pioggia", "alla fine di marzo", "ogni domenica", "quando soffia il vento", "nelle sere d'estate",
                               "appena suona la campana", "col primo gelo", "durante la fiera", "a metà mattina", "verso il tramonto", "al mercato", "d'inverno"]

    private func span(_ text: String, _ size: Double, x: Double, y: Double, bold: Bool = false) -> PdfSpan {
        PdfSpan(text: text, fontSize: size, bold: bold, italic: false, color: "#000000", bbox: BBox(x: x, y: H - y, width: Double(text.count) * size * 0.45, height: size))
    }
    /// Una riga di tratti (testo, taglia), a partire da `x`; `t` è la distanza dalla testa della pagina, a cui sta la base della riga.
    private func line(_ parts: [(String, Double)], x: Double = 50, t: Double, bold: Bool = false) -> PdfTextLine {
        var spans: [PdfSpan] = []
        var at = x
        for (text, size) in parts { spans.append(span(text, size, x: at, y: t, bold: bold)); at += Double(text.count) * size * 0.45 }
        let top = parts.map(\.1).max()!
        return PdfTextLine(spans: spans, bbox: BBox(x: x, y: H - t, width: at - x, height: top))
    }
    /// Il corpo: righe piene a 12 punti, una ogni 15; nessuna ricorre. `call`: il richiamo in apice in coda alla riga `k`.
    private func body(_ page: Int, from t: Double = 100, count: Int = 24, calls: [Int: String] = [:]) -> [PdfTextLine] {
        (0..<count).map { k in
            let n = page * 31 + k
            let text = "\(Self.who[n % 7]) \(Self.what[n % 11]) \(Self.when[n % 13]) e poi riposa a lungo"
            var l = line([(text, 12)] + (calls[k].map { [($0, 7)] } ?? []) + [(".", 12)], t: t + Double(k) * 15)
            // Una riga ogni tanto in corsivo: un documento con uno stile solo ha il suo canale (`MonoTitles.swift`).
            if k % 5 == 4 { for i in l.spans.indices { l.spans[i].italic = true } }
            return l
        }
    }
    private func note(_ number: String?, _ text: String, t: Double, size: Double = 10.8) -> PdfTextLine {
        line((number.map { [($0, 6.5)] } ?? []) + [(text, size)], t: t)
    }
    private func extraction(_ pages: [[PdfTextLine]]) -> PdfExtraction {
        PdfExtraction(version: 2, pageCount: pages.count, pages: pages.enumerated().map { PdfPageExtraction(pageIndex: $0.offset, width: W, height: H, lines: $0.element) })
    }
    private func document(_ pages: [[PdfTextLine]]) -> ScabopdfDocument {
        let ex = extraction(pages)
        return bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: "prova.pdf"), ex).document
    }
    private func texts(_ d: ScabopdfDocument, _ types: Set<SemanticCategory>) -> [String] { d.structure.filter { types.contains($0.type) }.compactMap(\.text) }
    private func letters(_ s: String) -> [Character: Int] { Dictionary(s.filter { $0.isLetter || $0.isNumber }.map { ($0, 1) }, uniquingKeysWith: +) }
    private let headings: Set<SemanticCategory> = [.HEADING_1, .HEADING_2, .HEADING_3, .HEADING_4]

    // MARK: Le note

    /// Note a nove decimi del testo, in fondo alla pagina, coi numeri richiamati: erano corpo, ora sono note, e nessuna lettera si perde.
    func test_noteQuasiAllaTagliaDelTesto_sonoNote() {
        let pages = [body(0, calls: [3: "1", 9: "2"]) + [note("1", "Così racconta il diario del mugnaio.", t: 640), note("2", "Vedi il registro della chiusa,", t: 654),
                                                        note(nil, "che la maestra tenne per anni.", t: 668)],
                     body(1), body(2)]
        let d = document(pages)
        XCTAssertEqual(texts(d, [.NOTE]), ["1Così racconta il diario del mugnaio.", "2Vedi il registro della chiusa, che la maestra tenne per anni."])
        XCTAssertFalse(texts(d, [.BODY]).contains { $0.contains("registro della chiusa") })
        let printed = letters(pages.flatMap { $0 }.flatMap(\.spans).map(\.text).joined())
        XCTAssertEqual(letters(d.structure.compactMap(\.text).joined()), printed)
    }

    /// Senza un numero in apice richiamato non è una nota: una bibliografia in corpo piccolo resta testo.
    func test_senzaNumeroRichiamato_restaTesto() {
        let small = [note(nil, "Bianchi, I campi della valle, 1950.", t: 640), note(nil, "Verdi, Il mulino e la ruota, 1962.", t: 654)]
        XCTAssertTrue(texts(document([body(0) + small, body(1), body(2)]), [.NOTE]).isEmpty)
        // Un numero in apice che nessuno richiama e che non continua nessuna fila.
        XCTAssertTrue(texts(document([body(0) + [note("7", "Una riga col suo numero, senza richiamo.", t: 640)], body(1), body(2)]), [.NOTE]).isEmpty)
        // Righe piccole in mezzo alla pagina, col testo sotto: una citazione, non una nota.
        let quote = [note("1", "Una citazione più piccola del testo.", t: 300)]
        XCTAssertTrue(texts(document([body(0, count: 10, calls: [2: "1"]) + quote + body(3, from: 330, count: 10), body(1), body(2)]), [.NOTE]).isEmpty)
    }

    /// La fila dei numeri continua sulla pagina dopo anche se il richiamo non si legge.
    func test_laFilaDeiNumeri_continua() {
        let d = document([body(0, calls: [3: "1"]) + [note("1", "La prima nota del libro.", t: 640)], body(1) + [note("2", "La seconda, col richiamo perduto.", t: 640)], body(2)])
        XCTAssertEqual(texts(d, [.NOTE]).count, 2)
    }

    /// Una riga di seguito che comincia per caso con un numero non apre un'altra nota.
    func test_ilNumeroATagliaPiena_nonDivideLaNota() {
        let d = document([body(0, calls: [3: "1"]) + [note("1", "Lo dice il registro della chiusa, pagina", t: 640), note(nil, "202. Il mugnaio lo teneva in casa.", t: 654)],
                          body(1), body(2)])
        XCTAssertEqual(texts(d, [.NOTE]), ["1Lo dice il registro della chiusa, pagina 202. Il mugnaio lo teneva in casa."])
    }

    /// Una riga di soli segni dentro la nota resta nella nota, e non la divide.
    func test_laRigaDiSoliSegni_restaNellaNota() {
        let d = document([body(0, calls: [3: "1"]) + [note("1", "Così comincia il diario della chiusa", t: 640), note(nil, "(…)", t: 654), note(nil, "e così finisce, molti anni dopo.", t: 668)],
                          body(1), body(2)])
        XCTAssertEqual(texts(d, [.NOTE]), ["1Così comincia il diario della chiusa (…) e così finisce, molti anni dopo."])
    }

    /// Una pagina aperta da un riquadro più grande del testo, con un richiamo a inizio riga: la colonna resta testo.
    func test_ilRiquadroPiuGrande_nonFaDellaColonnaUnaNota() {
        let box = (0..<4).map { line([("Un riquadro sul lavoro dei mugnai della valle numero \($0)", 13)], t: 60 + Double($0) * 17) }
        var column = body(4, from: 140, count: 20, calls: [2: "1"])
        column[8] = line([("1", 7), (" Il mugnaio del paese ripara la ruota del vecchio mulino", 12)], t: 260)
        XCTAssertTrue(texts(document([box + column, body(1), body(2)]), [.NOTE]).isEmpty)
    }

    /// La coda di una nota sulla pagina dopo: solo se era rimasta a metà frase. Se era finita, le righe piccole della pagina dopo sono testo.
    func test_laCodaSullaPaginaDopo_soloAMetàFrase() {
        func pages(_ end: String) -> [[PdfTextLine]] {
            [body(0, calls: [3: "1"]) + [note("1", "Il registro della chiusa racconta che" + end, t: 640)],
             body(1) + [note(nil, "la ruota si fermò per tre giorni interi.", t: 640)], body(2)]
        }
        XCTAssertFalse(texts(document(pages("")), [.BODY]).contains { $0.contains("tre giorni interi") })
        XCTAssertTrue(texts(document(pages(" la piena arrivò.")), [.BODY]).contains { $0.contains("tre giorni interi") })
    }

    // MARK: I titoli

    /// Il corpo di una pagina coi titoli dentro, ciascuno staccato di una riga dal testo sopra.
    private func page(_ p: Int, titles: [(String, Bool)]) -> [PdfTextLine] {
        var out: [PdfTextLine] = [], t = 100.0
        for (k, title) in titles.enumerated() {
            out += body(p * 5 + k, from: t, count: 6)
            t += 6 * 15 + 15
            out.append(line([(title.0, 12)], t: t, bold: title.1))
            t += 22
        }
        return out + body(p * 5 + 4, from: t, count: 6)
    }
    /// I titoli che questa regola riconosce (gli altri canali hanno le loro prove): le prime righe coi suggerimenti di titolo.
    private func hinted(_ pages: [[PdfTextLine]]) -> [String] {
        let ex = extraction(pages), hints = withLineHints(estimateProfile(ex), ex, detectFurniture(ex)).lineHints
        return pages.enumerated().flatMap { p, lines in
            lines.enumerated().compactMap { i, l in
                guard case .title(_, _, true)? = hints["\(p):\(i)"] else { return nil }
                return l.spans.map(\.text).joined()
            }
        }
    }
    private func titles(_ pages: [[PdfTextLine]]) -> [String] { texts(document(pages), headings) }

    /// «2.1 Il raccolto», senza il punto dopo il numero.
    func test_numeroAPiuLivelliSenzaPunto_eUnTitolo() {
        XCTAssertEqual(titles([page(0, titles: [("2.1 Il raccolto", false), ("2.1.1 Le annate buone", false)]), body(20), body(21)]), ["2.1 Il raccolto", "2.1.1 Le annate buone"])
        // Gli orari di un programma non sono paragrafi; «2.10» dopo «2.9» sì.
        XCTAssertEqual(hinted([page(0, titles: [("10.30 Apertura dei lavori", false), ("11.05 La visita al mulino", false)]), body(20), body(21)]), [])
        XCTAssertEqual(hinted([page(0, titles: [("2.9 Le reti", false), ("2.10 Le barche", false)]), body(20), body(21)]), ["2.9 Le reti", "2.10 Le barche"])
        // La citazione di un frammento non è un paragrafo.
        XCTAssertEqual(hinted([page(0, titles: [("40.7.9.2 (Dal registro) 16", false)]), body(20), body(21)]), [])
    }

    /// Un livello solo vuole la progressione: 1, 2, 3 sì; un «4.» da solo, o una lettera isolata, no.
    func test_unLivelloSolo_soloInProgressione() {
        XCTAssertEqual(titles([page(0, titles: [("A) La semina", false), ("B) Il raccolto", false)]), page(1, titles: [("C) La macina", false)]), body(20)]),
                       ["A) La semina", "B) Il raccolto", "C) La macina"])
        XCTAssertEqual(hinted([page(0, titles: [("4. Una frase corta", false)]), page(1, titles: [("D) Una riga corta", false)]), body(20)]), [])
        XCTAssertEqual(titles([page(0, titles: [("I. Le acque", false), ("II. I mulini", false)]), body(20), body(21)]), ["I. Le acque", "II. I mulini"])
    }

    /// Il grassetto a riga intera, dove è raro.
    func test_grassettoRaro_eUnTitolo() {
        XCTAssertEqual(titles([page(0, titles: [("Le barche del lago", true)]), body(20), body(21)]), ["Le barche del lago"])
        // Una didascalia, una riga che chiude con due punti, una riga attaccata al testo sopra: no.
        XCTAssertEqual(hinted([page(0, titles: [("Tabella 3 Il raccolto", true), ("Le barche sono tre:", true)]), body(20), body(21)]), [])
        XCTAssertEqual(hinted([body(0, count: 10) + [line([("Le barche del lago", 12)], t: 250, bold: true)] + body(9, from: 265, count: 8), body(20), body(21)]), [])
    }

    /// Una pagina che elenca i titoli, o fitta di candidati, non ne apre nessuno.
    func test_indiciEdElenchi_nonSonoTitoli() {
        let index = [line([("Indice", 12)], t: 60)] + page(0, titles: [("A) La semina", false), ("B) Il raccolto", false)])
        XCTAssertEqual(hinted([index, body(20), body(21)]), [])
        let list = (0..<12).map { line([("\($0 + 1). Una voce breve", 12)], t: 100 + Double($0) * 30) }
        XCTAssertEqual(hinted([list, body(20), body(21)]), [])
    }

    /// Un titolo a capo è un titolo solo; se dopo tre righe non c'è uno stacco è l'inizio di un capoverso.
    func test_titoloACapo_eUnoSolo() {
        func pages(_ lines: [String], gap: Double) -> [[PdfTextLine]] {
            let title = lines.enumerated().map { line([($0.element, 12)], t: 215 + Double($0.offset) * 15) }
            return [body(0, count: 7) + title + body(9, from: 215 + Double(lines.count) * 15 + gap, count: 8), body(20), body(21)]
        }
        XCTAssertEqual(titles(pages(["2.1 Il raccolto del grano nella", "valle del mulino"], gap: 10)), ["2.1 Il raccolto del grano nella valle del mulino"])
        XCTAssertEqual(hinted(pages(["2.1 Il raccolto del grano nella", "valle del mulino, che dura", "molte settimane e chiede", "tutte le braccia"], gap: 10)), [])
    }

    /// Un titolo numerato lungo riempie la prima riga e finisce nella seconda, anche con una maiuscola (28 dicembre 2026). Un capoverso numerato torna al
    /// margine, a sinistra del suo rientro; una voce finisce col punto; un sommario di fila ha altri numeri dentro: non sono titoli.
    func test_titoloNumeratoLungo_suDueRighe() {
        let full = "Il raccolto del grano nella valle del mulino vecchio, quello che i pescatori di Borgoverde chiamano"
        func pages(_ first: String, _ second: String, x: Double = 50, gap: Double = 10) -> [[PdfTextLine]] {
            [body(0, count: 7) + [line([(first, 12)], x: x, t: 215), line([(second, 12)], t: 230)] + body(9, from: 245 + gap, count: 8), body(20), body(21)]
        }
        let first = String(("2.1. " + full).prefix(body(0)[0].spans[0].text.count))
        XCTAssertEqual(titles(pages(first, "Mulino del Tasso")), [first.trimmingCharacters(in: .whitespaces) + " Mulino del Tasso"])
        XCTAssertEqual(hinted(pages(first, "Mulino del Tasso", x: 64)), [], "il rientro di un capoverso numerato")
        XCTAssertEqual(hinted(pages(first, "Mulino del Tasso;")), [])
        XCTAssertEqual(hinted(pages(String("2.1. Le barche. – 2.2. \(full)".prefix(first.count)), "Mulino del Tasso")), [], "un sommario di fila")
        XCTAssertEqual(hinted(pages(first, "Mulino del Tasso", gap: 0)), [], "senza lo stacco sotto è l'inizio di un capoverso")
        // Con un numero solo serve la progressione, come per i titoli corti.
        XCTAssertEqual(hinted(pages(String(("4. " + full).prefix(first.count)), "Mulino del Tasso")), [])
    }

    /// Un titolo in maiuscolo centrato va a capo in maiuscolo: è un titolo solo, non mezzo titolo e mezzo testo.
    func test_titoloMaiuscoloCentrato_suDueRighe() {
        func centred(_ text: String, t: Double) -> PdfTextLine { line([(text, 12)], x: 300 - Double(text.count) * 2.7, t: t) }
        let p = body(0, count: 6) + [centred("2.1 LE BARCHE DEL LAGO E IL LAVORO", t: 215), centred("DEI PESCATORI", t: 230)] + body(9, from: 260, count: 10)
        XCTAssertEqual(titles([p, body(20), body(21)]), ["2.1 LE BARCHE DEL LAGO E IL LAVORO DEI PESCATORI"])
    }

    /// Un blocco a sé di due righe corte sullo stesso asse è un titolo solo, anche se la seconda ha un altro carattere (le scansioni). Un titolo col testo
    /// sotto, allineato a sinistra, resta la prima riga.
    func test_ilBloccoCentrato_eUnTitoloSolo() {
        func items(_ second: PdfTextLine) -> [String] {
            var head = summarizeLine(line([("TITOLO II", 12)], x: 270, t: 200, bold: true))
            head.hint = .title(depth: nil, group: 1, first: true)
            var profile = estimateProfile(extraction([body(0)]))
            profile.lineHints = ["0:0": .title(depth: nil, group: 1, first: true)]
            return recognizeTextSizedTitles([.run(.body, [head, summarizeLine(second)])], profile).map {
                switch $0 {
                case let .heading(sm, _): return "titolo: " + sm.text
                case let .run(_, lines): return "testo: " + joinLines(lines.map(\.text))
                default: return "altro"
                }
            }
        }
        let axis = 270.0 + Double("TITOLO II".count) * 12 * 0.45 / 2
        func centred(_ t: String) -> PdfTextLine { line([(t, 11)], x: axis - Double(t.count) * 11 * 0.45 / 2, t: 214) }
        XCTAssertEqual(items(centred("Dei mugnai della valle")), ["titolo: TITOLO II Dei mugnai della valle"])
        XCTAssertEqual(items(centred("I mugnai della valle.")), ["titolo: TITOLO II", "testo: I mugnai della valle."])
        XCTAssertEqual(items(line([("Il mugnaio ripara la ruota", 11)], x: 270, t: 214)), ["titolo: TITOLO II", "testo: Il mugnaio ripara la ruota"])
    }

    /// L'elenco delle tavole è un indice come gli altri.
    func test_lElencoDelleTavole_nonApreTitoli() {
        XCTAssertEqual(hinted([[line([("Elenco delle tavole", 12)], t: 60)] + page(0, titles: [("1.1 Il lago", false), ("1.2 Il fiume", false)]), body(20), body(21)]), [])
    }

    // MARK: I livelli

    /// I paragrafi senza il punto finale stanno tutti allo stesso livello, e i loro figli uno sotto.
    func test_livelli_iFratelliSenzaPunto() {
        let doc = document([page(0, titles: [("2.1 Il lago", false), ("2.2 Il fiume", false)]), page(1, titles: [("2.2.1 Le sponde", false), ("2.3 Il canale", false)]), body(20), body(21)])
        let l = Dictionary(doc.structure.compactMap { n in n.level.map { (n.text ?? "", $0) } }, uniquingKeysWith: { a, _ in a })
        XCTAssertEqual(Set([l["2.1 Il lago"], l["2.2 Il fiume"], l["2.3 Il canale"]]).count, 1, "\(l)")
        XCTAssertEqual(l["2.2.1 Le sponde"], l["2.2 Il fiume"].map { $0 + 1 })
    }

    /// «2.1» sta sotto «2.», e un titolo con la lettera non sposta il livello dei titoli numerati che c'erano già.
    func test_livelli_ilFiglioSottoIlPadre_laLetteraNonSposta() {
        func levels(_ pages: [[PdfTextLine]]) -> [String: Int] {
            Dictionary(document(pages).structure.compactMap { n in n.level.map { (n.text ?? "", $0) } }, uniquingKeysWith: { a, _ in a })
        }
        func big(_ text: String, p: Int) -> [PdfTextLine] { [line([(text, 16)], t: 60)] + page(p, titles: []) }
        let l = levels([big("1. Le acque", p: 0), page(1, titles: [("1.1 Il lago", false), ("1.2 Il fiume", false)]), big("2. I mulini", p: 2)])
        XCTAssertEqual(l["1.1 Il lago"], l["1. Le acque"].map { $0 + 1 })
        XCTAssertEqual(l["1.2 Il fiume"], l["1.1 Il lago"])
        XCTAssertEqual(l["2. I mulini"], l["1. Le acque"])
        let numbered = ["CAPITOLO PRIMO", "§ 1. Le acque", "§ 2. I mulini", "§ 3. Le barche"]
        func chapter(_ lettered: Bool) -> [[PdfTextLine]] {
            [[line([(numbered[0], 18)], t: 60)] + page(0, titles: [(numbered[1], true)] + (lettered ? [("A) La valle", false)] : [])),
             page(1, titles: [(numbered[2], true)] + (lettered ? [("B) Il lago", false)] : [])), page(2, titles: [(numbered[3], true)]), body(20), body(21)]
        }
        let without = levels(chapter(false)), with = levels(chapter(true))
        XCTAssertEqual(with["A) La valle"], with["§ 1. Le acque"])
        for t in numbered { XCTAssertEqual(with[t], without[t], t) }
        XCTAssertNotNil(without["§ 2. I mulini"])
    }

    // MARK: Dove non si applica

    /// Dove una riga di seguito resta sola, perché la prima l'ha presa un altro canale, non diventa un titolo.
    func test_ilSeguitoDaSolo_nonEUnTitolo() {
        var a = summarizeLine(line([("valle del mulino", 12)], t: 200)); a.hint = .title(depth: 2, group: 1, first: false)
        let b = summarizeLine(line([("Il mugnaio apre la chiusa.", 12)], t: 215))
        let profile = withLineHints(Profile(bodySize: 12, bodyColor: "#000000", lineHints: ["0:0": .title(depth: 2, group: 1, first: false)]), extraction([]), [])
        guard case let .run(role, lines)? = recognizeTextSizedTitles([.run(.body, [a, b])], profile).first else { return XCTFail("il tratto resta un tratto") }
        XCTAssertEqual(role, .body)
        XCTAssertEqual(lines.count, 2)
    }

    /// Codici, rivista DPC e DeJure hanno le loro regole: nessun suggerimento.
    func test_iRamiConLeLoroRegole_nonCambiano() {
        let ex = extraction([page(0, titles: [("2.1 Il raccolto", false)]), body(20), body(21)])
        XCTAssertFalse(withLineHints(Profile(bodySize: 12, bodyColor: "#000000"), ex, []).lineHints.isEmpty)
        for p in [Profile(bodySize: 12, bodyColor: "#000000", isRivistaDpc: true), Profile(bodySize: 12, bodyColor: "#000000", isCodici: true),
                  Profile(bodySize: 12, bodyColor: "#000000", isDejure: true)] {
            XCTAssertTrue(withLineHints(p, ex, []).lineHints.isEmpty)
        }
    }
}
