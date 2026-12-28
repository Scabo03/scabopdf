//
//  AddedTextReviewTests.swift
//  ScaboCoreTests
//
//  I casi trovati dalla revisione indipendente del 28 dicembre 2026 sul testo aggiunto e barrato (AddedText.swift, RevisedText.swift). Righe inventate.
//

import XCTest
@testable import ScaboCore

final class AddedTextReviewTests: XCTestCase {
    typealias T = (String, Character, String)   // testo, «n» normale / «s» barrato, colore
    private let red = "#C00000", nero = "#000000", blu = "#0000FF", verde = "#007000"
    private func span(_ t: T, size: Double, x: Double, y: Double) -> PdfSpan {
        PdfSpan(text: t.0, fontSize: size, bold: false, italic: false, color: t.2, bbox: BBox(x: x, y: y, width: Double(t.0.count) * size * 0.45, height: size), struck: t.1 == "s" ? true : nil)
    }
    private func line(_ parts: [T], size: Double = 10, y: Double) -> PdfTextLine {
        var x = 60.0, spans: [PdfSpan] = []
        for p in parts { let s = span(p, size: size, x: x, y: y); spans.append(s); x += s.bbox.width }
        return PdfTextLine(spans: spans, bbox: BBox(x: 60, y: y, width: x - 60, height: size))
    }
    private let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo"]
    private func word(_ n: Int) -> String { String(String(n + 1000).map { Character(UnicodeScalar(UInt8(97 + $0.wholeNumberValue! * 2))) }) }
    private func plain(_ n: Int, from k: Int) -> [[T]] { (k..<(k + n)).map { [("\(who[$0 % 5]) ripara la ruota \(word($0)) prima dell'alba, e poi riposa sotto il portico.", "n", nero)] } }
    /// Le due modifiche che fanno riconoscere il rosso.
    private var seeds: [[T]] { [[("Il mulino ", "n", nero), ("vecchio ", "s", nero), ("nuovo ", "n", red), ("macina il grano.", "n", nero)], [("La chiusa ", "n", nero), ("aperta ", "s", nero), ("chiusa ", "n", red), ("ferma la piena.", "n", nero)]] }
    private func page(_ i: Int, _ body: [[T]], notes: [[T]] = [], noteSize: Double = 8) -> PdfPageExtraction {
        let lines = body.enumerated().map { line($1, y: 760 - Double($0) * 13) } + notes.enumerated().map { line($1, size: noteSize, y: 60 + Double(notes.count - $0) * 11) }
        return PdfPageExtraction(pageIndex: i, width: 595, height: 842, lines: lines)
    }
    private func extraction(_ p: [PdfPageExtraction]) -> PdfExtraction { PdfExtraction(version: 2, pageCount: p.count, pages: p) }
    private func read(_ e: PdfExtraction, mark: Bool = true) -> [ContentSegment] {
        let m = mark ? markingAddedText(e) : e
        return granularizeBody(buildLayout(speakingRevisions(bindAndPlaceNotes(buildDocumentFromPdf(m, sourceName: "prova.pdf"), m).document), .continuous))
    }
    /// Lo stesso documento stampato tutto in nero, senza modifiche in vista: come deve suonare la prosa.
    private func plainInk(_ e: PdfExtraction) -> PdfExtraction {
        var o = e
        for i in o.pages.indices { for l in o.pages[i].lines.indices { for k in o.pages[i].lines[l].spans.indices { o.pages[i].lines[l].spans[k].color = nero; o.pages[i].lines[l].spans[k].struck = nil } } }
        return o
    }
    private func text(_ e: PdfExtraction, mark: Bool = true) -> String { read(e, mark: mark).map(\.text).joined(separator: " | ") }

    // MARK: a cavallo di pagina

    /// Una parola nuova spezzata a fine pagina, in righe quasi tutte nere: senza avvisi (come nella 81) tornava intera.
    func test_parolaSpezzataFraDuePagine() {
        let e = extraction([page(0, plain(20, from: 0) + seeds + [[("Alla riunione della valle, che si tiene al mulino, partecipano anche ", "n", nero), ("i sog-", "n", red)]]),
                            page(1, [[("getti nuovi ", "n", red), ("della riva sinistra, se hanno chiesto la parola prima della festa.", "n", nero)]] + plain(20, from: 40))])
        XCTAssertTrue(text(e, mark: false).contains("soggetti nuovi"), "senza avvisi")
        let t = text(e)
        XCTAssertTrue(t.contains("soggetti nuovi"), t.components(separatedBy: "Alla riunione").last.map { String($0.prefix(260)) } ?? "?")
    }

    /// Parole nuove a cavallo di due pagine, dentro una frase sola, e una nota a piè: la nota non spezza la frase.
    func test_fraseFraDuePagine_conUnaNota() {
        let notes: [[T]] = [[("1 Così il regolamento della valle, nella parte sui turni di notte e di festa.", "n", nero)]]
        let e = extraction([page(0, plain(20, from: 0) + seeds + [[("Alla riunione della valle, che si tiene al mulino, partecipano ", "n", nero), ("anche le famiglie", "n", red)]], notes: notes),
                            page(1, [[("della riva ", "n", red), ("sinistra che hanno chiesto la parola prima della festa di maggio.", "n", nero)]] + plain(20, from: 40)), page(2, plain(30, from: 80))])
        func between(_ segs: [ContentSegment]) -> [String]? {
            guard let a = segs.lastIndex(where: { $0.text.contains("anche le famiglie") }), let b = segs.firstIndex(where: { $0.text.contains("sinistra che hanno") }), a <= b else { return nil }
            return a == b ? [] : segs[(a + 1)..<b].map(\.role)
        }
        XCTAssertEqual(between(read(e, mark: false)), [], "senza avvisi")
        XCTAssertEqual(between(read(e)), [], "con gli avvisi: " + read(e).filter { $0.text.contains("famiglie") || $0.text.contains("sinistra") || $0.role == "NOTE" }.map { "\($0.role): \($0.text.suffix(120))" }.joined(separator: " | "))
    }

    // MARK: note

    /// Una modifica dentro una nota: il tolto si dice, il nuovo deve dirsi.
    func test_ilNuovoDentroUnaNota() {
        let notes: [[T]] = [[("1 Il regolamento della valle fissa ", "n", nero), ("tre ", "s", nero), ("quattro ", "n", red), ("turni di notte.", "n", nero)]]
        let t = text(extraction([page(0, plain(20, from: 0) + seeds, notes: notes), page(1, plain(30, from: 40))]))
        XCTAssertTrue(t.contains("inizio testo barrato, tre, fine testo barrato"), "il tolto si dice")
        XCTAssertTrue(t.contains("inizio testo aggiunto, quattro, fine testo aggiunto"), t.components(separatedBy: "Il regolamento della valle fissa").last.map { String($0.prefix(120)) } ?? "?")
    }

    // MARK: un tratto diviso fra più elementi

    /// La frase nuova dopo il richiamo di una nota breve finisce in un elemento suo: deve avere i suoi avvisi.
    private func trattoDiviso(_ kind: Character) -> [ContentSegment] {
        let c = kind == "s" ? nero : red
        var p0 = page(0, plain(20, from: 0) + seeds + [[("Il consiglio decide", kind, c)]], notes: [[("1 Così il regolamento della valle sui turni.", "n", nero)]])
        let last = p0.lines.count - 2, y = p0.lines[last].bbox.y
        p0.lines[last].spans.append(PdfSpan(text: "1", fontSize: 6, bold: false, italic: false, color: nero, bbox: BBox(x: 150, y: y + 4, width: 4, height: 6)))
        p0.lines[last].spans.append(span((" entro sera. Il pastore apre la diga.", kind, c), size: 10, x: 156, y: y))
        p0.lines[last].bbox = BBox(x: 60, y: y, width: 300, height: 10)
        return read(extraction([p0, page(1, plain(30, from: 40))]))
    }
    func test_trattoDivisoDaUnaNota_aggiunto() {
        let s = trattoDiviso("n").filter { $0.text.contains("apre la diga") }
        XCTAssertTrue(s.allSatisfy { $0.text.contains("nizio testo aggiunto") && $0.text.contains("fine testo aggiunto") }, s.map(\.text).joined(separator: " | "))
    }
    func test_trattoDivisoDaUnaNota_barrato() {
        let s = trattoDiviso("s").filter { $0.text.contains("apre la diga") }
        XCTAssertTrue(s.allSatisfy { $0.text.contains("nizio testo barrato") && $0.text.contains("fine testo barrato") }, s.map(\.text).joined(separator: " | "))
    }

    // MARK: colori

    /// Tre autori, tre colori, un terzo delle modifiche per uno: nessuno arriva al 40 per cento.
    func test_treAutori() {
        let c = [red, blu, verde]
        let rows: [[T]] = (0..<12).map { [("La riva \(word($0)) ", "n", nero), ("alta ", "s", c[$0 % 3]), ("bassa ", "n", c[$0 % 3]), ("resta aperta.", "n", nero)] }
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertEqual(t.components(separatedBy: "inizio testo barrato").count - 1, 12)
        XCTAssertEqual(t.components(separatedBy: "inizio testo aggiunto").count - 1, 12)
    }
    /// Due autori, uno fa sette modifiche e l'altro tre: chi ascolta sente «aggiunto» solo per il primo.
    func test_dueAutori_settanta_trenta() {
        let rows: [[T]] = (0..<10).map { let c = $0 < 7 ? red : blu; return [("La riva \(word($0)) ", "n", nero), ("alta ", "s", c), ("bassa ", "n", c), ("resta aperta.", "n", nero)] }
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertEqual(t.components(separatedBy: "inizio testo aggiunto").count - 1, 10)
    }
    /// Una legge che toglie più di quanto aggiunge: sette parole solo tolte, tre sostituite.
    func test_moltoToltoPocoAggiunto() {
        let rows: [[T]] = (0..<10).map { [("La riva \(word($0)) ", "n", nero), ("alta ", "s", nero)] + ($0 < 3 ? [("bassa ", "n", red)] : []) + [("resta aperta.", "n", nero)] }
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertEqual(t.components(separatedBy: "inizio testo aggiunto").count - 1, 3)
    }
    /// Il nuovo stampato prima del tolto.
    func test_ilNuovoPrimaDelTolto() {
        let rows: [[T]] = (0..<8).map { [("La riva \(word($0)) ", "n", nero), ("bassa ", "n", red), ("alta ", "s", nero), ("resta aperta.", "n", nero)] }
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertEqual(t.components(separatedBy: "inizio testo aggiunto").count - 1, 8)
    }
    /// Il richiamo blu fra parentesi, alla taglia del testo, dopo una parola barrata: è un collegamento, non testo nuovo.
    func test_richiamiBluDopoIlBarrato() {
        let rows: [[T]] = [[("La riva alta ", "n", nero), ("e quella bassa ", "s", nero), ("(12)", "n", blu), (" resta aperta.", "n", nero)], [("Il ponte ", "n", nero), ("di legno ", "s", nero), ("(13)", "n", blu), (" regge il carro.", "n", nero)],
                           [("La diga ", "n", nero), ("(14)", "n", blu), (" è di pietra, vedi ", "n", nero), ("articolo 5 del regolamento", "n", blu), (".", "n", nero)]]
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertFalse(t.contains("testo aggiunto"), t.components(separatedBy: "La riva alta").last.map { String($0.prefix(420)) } ?? "?")
    }
    /// Pochissime modifiche, e i collegamenti blu capitano due volte dopo un tratto barrato: tutti i collegamenti della pagina diventano «aggiunto».
    func test_collegamentiBlu_pocheModifiche() {
        let rows: [[T]] = [[("Si applica ", "n", nero), ("l'articolo 4 ", "s", nero), ("l'articolo 5", "n", blu), (" del regolamento.", "n", nero)], [("Vedi anche ", "n", nero), ("il decreto vecchio ", "s", nero), ("www.example.org/decreto", "n", blu), (" per i turni.", "n", nero)],
                           [("Altre notizie sono in ", "n", nero), ("www.example.org/valle", "n", blu), (" e nel quaderno.", "n", nero)]]
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertFalse(t.contains("inizio testo aggiunto, www.example.org/valle"), t.components(separatedBy: "Si applica").last.map { String($0.prefix(420)) } ?? "?")
    }

    // MARK: titoli

    private func titles(_ rows: [[T]]) -> (prima: [String], dopo: [String]) {
        let e = extraction([page(0, plain(20, from: 0) + seeds + rows + plain(6, from: 24)), page(1, plain(30, from: 40))])
        func t(_ m: Bool) -> [String] { read(e, mark: m).filter { $0.role.hasPrefix("HEADING") || $0.role == "ARTICLE_HEADER" }.map { withoutRevisionNotices($0.text) } }
        return (t(false), t(true))
    }
    /// Un articolo vecchio con la rubrica cambiata: il suo titolo era già un titolo.
    func test_titoloConLaRubricaCambiata() {
        let (a, b) = titles([[("Art. 14 – Turni ", "n", nero), ("delle famiglie della valle di sopra", "n", red)], [("1. Il turno dura una notte.", "n", nero)]])
        XCTAssertTrue(a.contains { $0.contains("Art. 14") }, "prima: \(a)")
        XCTAssertTrue(b.contains { $0.contains("Art. 14") }, "dopo: \(b)")
    }
    /// Una sezione tutta nuova, l'articolo col numero solo e la rubrica sotto, e l'articolo in maiuscole: erano titoli.
    func test_titoliNuoviDiAltraForma() {
        for (row, key) in [([[("SEZIONE II-bis – Mulini di riva", "n", red)]], "SEZIONE II-bis"), ([[("Art. 12-bis", "n", red)], [("(Turni di festa)", "n", red)]], "Art. 12-bis"), ([[("ART. 12-BIS – Turni di festa", "n", red)]], "ART. 12-BIS"),
                           ([[("Art. 12-bis. Turni di festa", "n", red)]], "Art. 12-bis"), ([[("Capo III – I turni", "n", red)]], "Capo III"), ([[("Articolo 12 bis – Turni di festa", "n", red)]], "Articolo 12 bis")] as [([[T]], String)] {
            let (a, b) = titles(row + [[("1. Il turno dura una notte.", "n", red)]])
            XCTAssertTrue(a.contains { $0.contains(key) }, "\(key) prima: \(a)")
            XCTAssertTrue(b.contains { $0.contains(key) }, "\(key) dopo: \(b)")
        }
    }

    // MARK: gli avvisi

    private func spoken(_ parts: [PdfSpan]) -> String { spokenRevisions(lineTextMarkingRevisions(parts)) }
    private func s(_ t: String, _ r: Character = "n") -> PdfSpan {
        var p = PdfSpan(text: t, fontSize: 10, bold: false, italic: false, color: nero, bbox: BBox(x: 0, y: 0, width: 1, height: 1), struck: r == "s" ? true : nil)
        if r == "a" { p.added = true }
        return p
    }
    /// Un segno da solo, coi suoi spazi: le parole vicine non si devono attaccare.
    func test_ilTrattinoAggiuntoTieneISuoiSpazi() {
        XCTAssertEqual(spoken([s("Il mulino"), s(" – ", "a"), s("quello vecchio")]), "Il mulino – quello vecchio")
        XCTAssertEqual(spoken([s("Il mulino"), s(", ", "a"), s("quello vecchio")]), "Il mulino, quello vecchio")
        XCTAssertEqual(spoken([s("Il mulino"), s("; ", "s"), s(", ", "a"), s("quello vecchio")]), "Il mulino;, quello vecchio")
    }
    /// Un pezzo di parola cambiato: «lLa», «articoloi».
    func test_unaLetteraCambiata() {
        XCTAssertEqual(spoken([s("contenuto. "), s("e l", "s"), s("L", "a"), s("a ruota gira")]), "contenuto. inizio testo barrato, e l, fine testo barrato, inizio testo aggiunto, L, fine testo aggiunto, a ruota gira")
    }
    /// Un carattere d'uso privato del carattere tipografico del libro (qui U+E0F3) in un documento senza barrato: niente avvisi.
    func test_carattereDUsoPrivatoDelLibro() {
        let e = extraction([page(0, plain(20, from: 0) + [[("Premi il tasto \u{E0F3} per aprire la chiusa, e aspetta il segnale del guardiano.", "n", nero)]]), page(1, plain(30, from: 40))])
        XCTAssertFalse(text(e).contains("testo aggiunto"), String(text(e).suffix(2600).prefix(400)))
    }

    /// Un'altra sfumatura dello stesso rosso (come in v56, #EE0000 accanto a #C00000), sotto il 40 per cento.
    func test_altraSfumaturaDelloStessoRosso() {
        let rows: [[T]] = (0..<10).map { [("La riva \(word($0)) ", "n", nero), ("alta ", "s", nero), ("bassa ", "n", $0 < 8 ? "#C00000" : "#EE0000"), ("resta aperta.", "n", nero)] }
        let t = text(extraction([page(0, plain(20, from: 0) + rows), page(1, plain(30, from: 40))]))
        XCTAssertEqual(t.components(separatedBy: "inizio testo aggiunto").count - 1, 10)
    }

    // MARK: nessuna lettera persa, impronte

    func test_leLettere_ELeImpronte() {
        let e = extraction([page(0, plain(20, from: 0) + seeds + [[("Alla riunione, ", "n", red), ("ogni sera, ", "s", nero), ("partecipano: a) i pastori; ", "n", red), ("b) ", "s", nero), ("c) i barcaioli.", "n", red)], [("2. ", "n", red), ("Il pastore apre la diga.", "n", red)], [("3. ", "n", nero), ("La chiusa è di pietra. ", "s", nero), ("La chiusa è di legno.", "n", red)]]),
                            page(1, [[("La seduta è pubblica, e chi arriva tardi aspetta fuori.", "n", red)]] + plain(30, from: 40))])
        func flat(_ m: Bool) -> String { read(e, mark: m).map { TextFingerprint.normalize($0.text) }.joined() }
        XCTAssertEqual(flat(true), flat(false))
        for seg in read(e) { XCTAssertEqual(TextFingerprint.normalize(seg.text), String(TextFingerprint.normalizeWithWordMap(seg.text).chars), seg.text) }
        for seg in read(e) { for r in ["barrato", "aggiunto"] {
            XCTAssertEqual(seg.text.lowercased().components(separatedBy: "inizio testo \(r)").count, seg.text.lowercased().components(separatedBy: "fine testo \(r)").count, seg.text)
        } }
    }

    // MARK: prova a caso: ogni parola detta col suo stato, una volta sola

    private struct Dado { var s: UInt64; mutating func n(_ k: Int) -> Int { s ^= s << 13; s ^= s >> 7; s ^= s << 17; return Int(s % UInt64(k)) } }
    /// `calls`: ci sono richiami di nota e note a piè.
    private func aCaso(seed: UInt64, calls: Bool) -> [String] {
        var d = Dado(s: seed &* 0x9E3779B97F4A7C15 | 1), n = 0
        var state: [String: Character] = [:]
        func parola() -> String { n += 1; return "p" + word(n) }
        var pages: [PdfPageExtraction] = []
        var kind: Character = "n", left = 5, newSentence = true
        for p in 0..<3 {
            var lines: [PdfTextLine] = [], note = 0, notes: [[T]] = []
            for r in 0..<34 {
                let y = 760 - Double(r) * 13
                var spans: [PdfSpan] = [], x = 60.0
                for _ in 0..<9 {
                    if left == 0 { kind = ["n", "n", "s", "a"][d.n(4)]; left = 1 + d.n(14) }
                    left -= 1
                    var w = parola(); state[w] = kind
                    if newSentence { let k = state.removeValue(forKey: w)!; w = String(w.uppercased().prefix(1) + w.dropFirst()); state[w.lowercased()] = k; newSentence = false }
                    if d.n(11) == 0 { w += "."; newSentence = true } else if d.n(9) == 0 { w += "," }
                    let sp = span((w + " ", kind == "s" ? "s" : "n", kind == "a" ? red : nero), size: 10, x: x, y: y); spans.append(sp); x += sp.bbox.width
                    if calls, note < 3, d.n(70) == 0 {
                        note += 1
                        spans.append(PdfSpan(text: "\(note)", fontSize: 6, bold: false, italic: false, color: nero, bbox: BBox(x: x - 5, y: y + 4, width: 4, height: 6)))
                        notes.append([("\(note) Nota della pagina \(word(p)) sul mulino della valle e sui suoi turni.", "n", nero)])
                    }
                }
                lines.append(PdfTextLine(spans: spans, bbox: BBox(x: 60, y: y, width: x - 60, height: 10)))
            }
            for (k, t) in notes.enumerated() { lines.append(line(t, size: 7, y: 90 - Double(k) * 10)) }
            pages.append(PdfPageExtraction(pageIndex: p, width: 595, height: 842, lines: lines))
        }
        let m = markingAddedText(extraction(pages))
        guard m.pages.contains(where: { $0.lines.contains { $0.spans.contains { $0.added == true } } }) else { return [] }
        var seen: [String: Int] = [:], wrong: [String] = []
        for seg in read(extraction(pages)) {
            var now: Character = "n"
            var t = seg.text.lowercased()
            for (a, b) in [("inizio testo barrato", "§S"), ("inizio testo aggiunto", "§A"), ("fine testo barrato", "§N"), ("fine testo aggiunto", "§N")] { t = t.replacingOccurrences(of: a, with: " \(b) ") }
            // Un richiamo di nota può stare attaccato alla parola che lo segue: qui conta la parola.
            for tok in t.split(whereSeparator: { !($0.isLetter || $0.isNumber || $0 == "§") }).map({ String($0.drop(while: \.isNumber)) }) {
                if tok == "§S" { now = "s" } else if tok == "§A" { now = "a" } else if tok == "§N" { now = "n" }
                else if let want = state[tok] { seen[tok, default: 0] += 1; if want != now { wrong.append("\(tok) \(want)≠\(now) in \(seg.role) \(seg.id)") } }
            }
            if now != "n" { wrong.append("avviso aperto in \(seg.id)") }
        }
        for (w, _) in state where seen[w] != 1 { wrong.append("\(w) detta \(seen[w] ?? 0) volte") }
        return wrong
    }
    /// Quaranta documenti a caso per volta, per non rallentare le prove; la revisione ne ha provati trecento e trecento.
    func test_aCaso_senzaNote() {
        let bad = (1...40).map { ($0, aCaso(seed: UInt64($0), calls: false)) }.filter { !$0.1.isEmpty }
        XCTAssertTrue(bad.isEmpty, "\(bad.count): " + bad.prefix(3).map { "\($0.0): \($0.1.prefix(4))" }.joined(separator: " | "))
    }
    func test_aCaso_conLeNote() {
        let bad = (1...40).map { ($0, aCaso(seed: UInt64($0), calls: true)) }.filter { !$0.1.isEmpty }
        XCTAssertTrue(bad.isEmpty, "\(bad.count): " + bad.prefix(3).map { "\($0.0): \($0.1.prefix(4))" }.joined(separator: " | "))
    }
}
