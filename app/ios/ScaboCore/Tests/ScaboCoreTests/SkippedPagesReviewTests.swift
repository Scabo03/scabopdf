//
//  SkippedPagesReviewTests.swift
//  ScaboCoreTests
//
//  I casi trovati dalla revisione indipendente del 28 dicembre 2026 sulle pagine saltate e sulle righe che ricorrono (SkippedPages.swift,
//  RecurringContent.swift). Righe inventate.
//

import XCTest
@testable import ScaboCore

final class SkippedPagesReviewTests: XCTestCase {
    private func line(_ text: String, _ size: Double = 10, x: Double = 70, y: Double = 0, color: String = "#000000") -> PdfTextLine {
        let b = BBox(x: x, y: y, width: Double(max(1, text.count)) * size * 0.45, height: size)
        return PdfTextLine(spans: [PdfSpan(text: text, fontSize: size, bold: false, italic: false, color: color, bbox: b)], bbox: b)
    }
    private func page(_ i: Int, _ texts: [String], size: Double = 10) -> PdfPageExtraction {
        PdfPageExtraction(pageIndex: i, width: 595, height: 842, lines: texts.enumerated().map { line($1, size, y: 760 - Double($0) * 14) })
    }
    private let prose = ["Il mugnaio della valle apre la chiusa prima dell'alba e ascolta il rumore della ruota,",
                         "poi conta i sacchi arrivati la sera e li dispone lungo il muro secondo il colore del nastro.",
                         "Quando il carro del fornaio si ferma davanti al ponte la farina deve essere già pesata,",
                         "e chi arriva tardi aspetta il giro dopo seduto sulla panca di pietra vicino alla fontana.",
                         "La regola è vecchia quanto il mulino e nessuno ha mai pensato di scriverla da qualche parte."]
    /// Prosa che sta solo nella pagina in prova.
    private let proper = ["Di notte il barcaiolo lega la corda al palo più alto e lascia la lanterna accesa sul molo,",
                          "perché chi scende dal monte possa trovare la riva anche quando la nebbia copre il canale.",
                          "La mattina dopo conta le barche tornate e segna sul quaderno quelle che mancano ancora,",
                          "poi scalda il pane sulla stufa e aspetta che la prima famiglia venga a chiedere il passaggio.",
                          "Nessuno paga in moneta: chi ha legna porta legna, chi ha uova porta uova, e gli altri aiutano."]
    private func document(_ special: [String], at place: Int = 1, pages n: Int = 4) -> ScabopdfDocument {
        let pages = (0..<n).map { i in page(i, i == place ? special : (prose + prose + prose).enumerated().map { "\($1) \(Self.word(i * 40 + $0))" }) }
        return buildDocumentFromPdf(PdfExtraction(version: 2, pageCount: n, pages: pages), sourceName: "prova.pdf")
    }
    private static func word(_ n: Int) -> String { String(String(n + 1000).map { Character(UnicodeScalar(UInt8(97 + $0.wholeNumberValue! * 2))) }) }
    private func read(_ d: ScabopdfDocument) -> String { buildBaseSegments(d).map(\.text).joined(separator: " ") }

    // MARK: pagine di contenuto che si saltano ancora

    /// Una pagina di un manuale sul diritto d'autore: parla di fotocopie, editori, SIAE; non è la pagina dell'editore.
    func test_paginaSulDirittoDAutore() {
        let p = ["Le fotocopie dello studente",
                 "Fotocopiare poche pagine di un manuale si può, fino a una pagina ogni sette. La copisteria",
                 "versa all'editore e all'autore un compenso, che la S.I.A.E. riscuote e ripartisce ogni anno.",
                 "I giudici di Borgoverde hanno aggiunto che le parole «tutti i diritti riservati», in seconda pagina,",
                 "non allarga la tutela: l'editore non può vietare ciò che la legge permette al lettore.",
                 "La riproduzione totale di un'opera fuori dai cataloghi degli editori resta invece possibile,",
                 "se il volume è raro e la fotocopia serve alla biblioteca per i suoi servizi interni.",
                 "Discussa è la sorte delle fotocopie fatte in copisteria su commissione dello studente: per una",
                 "parte della dottrina il compenso alla SIAE copre anche questo caso, per altri serve il consenso",
                 "dell'editore. La Corte ha seguito la prima strada, con una motivazione molto breve."]
        XCTAssertTrue(read(document(p)).contains("I giudici di Borgoverde hanno aggiunto"))
    }

    /// Una bibliografia con editori, ISBN e indirizzi: in un documento breve ogni pagina è «in testa».
    func test_bibliografiaConISBN() {
        let p = ["Letture consigliate",
                 "Ferri T., La ruota e il mulino, Edizioni della Valle, Borgoverde 2019, ISBN 978-88-000-0000-1",
                 "Bassi C., Storia dei canali, Tre Ponti editore, Borgoverde 2021, ISBN 978-88-000-0000-2",
                 "Roveri A., I mestieri dell'acqua, Edizioni del Molo, Portoluna 2018, ISBN 978-88-000-0000-3",
                 "Neri P., Il grano e la pietra, ristampa a cura di C. Bassi, Portoluna 2015, www.example.org/grano",
                 "Conti L., La chiusa di sera, Tre Ponti editore, Borgoverde 2020, ISBN 978-88-000-0000-4"]
        XCTAssertTrue(read(document(p, at: 11, pages: 12)).contains("Storia dei canali"))
    }

    /// Un contratto di edizione: «editore» a ogni riga.
    func test_contrattoDiEdizione() {
        let p = ["Contratto di edizione",
                 "1. Per dieci anni l'editore pubblica il romanzo di Aldina Roveri, in italiano e in nessun'altra lingua.",
                 "2. Della prima edizione l'editore tira mille esemplari, sei mesi dopo aver ricevuto il manoscritto.",
                 "3. A ogni ristampa l'editore paga all'autore un decimo di quanto incassa, copertina compresa.",
                 "4. Ogni copia porta la dicitura «© 2031 Aldina Roveri. Tutti i diritti riservati».",
                 "5. L'autore corregge le bozze entro venti giorni; dopo, l'editore può procedere senza di lui.",
                 "6. Se l'opera resta fuori commercio per un anno l'autore può recedere con una lettera."]
        XCTAssertTrue(read(document(p)).contains("L'autore corregge le bozze"))
    }

    /// I conti di una casa editrice: «nel corso del 2023» passa per un indirizzo («corso … 2023»), «editrice» ed «edizioni» per la pagina dell'editore.
    func test_contiDiUnaCasaEditrice() {
        let p = ["I ricavi della casa editrice sono cresciuti nel corso del 2023, grazie alla scuola e ai quaderni.",
                 "Il margine è salito di due punti, mentre il debito verso le banche è sceso di un quarto.",
                 "Nel corso del 2024 il gruppo ha venduto il ramo delle riviste, e ha chiuso due sedi minori.",
                 "La causa con i soci usciti si è chiusa in via transattiva nel mese di giugno 2024.",
                 "Le azioni valgono oggi quattro volte gli utili attesi, meno della media del settore.",
                 "Grafico: © 2024 Osservatorio dei mulini, su dati di bilancio."]
        XCTAssertTrue(read(document(p)).contains("Il margine è salito"))
    }

    /// La figura con la sua fonte, da sola nella pagina, in coda al libro (e fino a quattro righe basta il segno dell'editore).
    func test_figuraConLaFonte_inCoda() {
        let p = ["Figura 12 – La portata del canale nei mesi di piena", "Fonte: © 2024 Osservatorio dei mulini."]
        XCTAssertTrue(read(document(p, at: 38, pages: 40)).contains("La portata del canale"))
    }

    /// Una diapositiva in coda: titolo, due righe, e il copyright.
    func test_diapositivaBreve_inCoda() {
        let p = ["La chiusa di sera", "Chiudere al tramonto dimezza le perdite", "© 2024 Scuola dei mestieri di Borgoverde, corso di idraulica"]
        XCTAssertTrue(read(document(p, at: 38, pages: 40)).contains("dimezza le perdite"))
    }

    /// La prima pagina di un articolo ad accesso aperto, con molto testo di licenza a margine e un riassunto breve.
    func test_primaPaginaDiArticolo_conLaLicenzaLunga() {
        let p = ["Opening the sluice at dawn", "Tomaso Ferri and Carla Bassi", "School of Crafts, Borgoverde",
                 "OPEN ACCESS", "Published by the Valley Press", "Correspondence: ferri@example.org",
                 "Citation: Ferri T and Bassi C (2025) Opening the sluice. https://doi.org/10.0000/0000",
                 "Copyright © 2025 Ferri and Bassi. This is an open-access article distributed under the terms",
                 "of the Creative Commons licence. The use, distribution or reproduction in other forums is",
                 "permitted if the two millers and the publisher are both named.",
                 "Abstract", "We measure the flow of a small canal over two years. Opening the sluice at dawn",
                 "raises the yield of the mill by a fifth, and the effect is stronger in dry months.",
                 "Keywords: mills, canals, flow"]
        XCTAssertTrue(read(document(p, at: 0, pages: 14)).contains("raises the yield"))
    }

    // MARK: l'indice

    /// Prosa e tre righe di tariffe coi puntini: la pagina intera non è un indice.
    func test_prosaConTreTariffe() {
        let p = proper + ["Le tariffe per il trasporto sono queste:", "Un sacco .............................. 12", "Due sacchi ............................ 20", "Un carro intero ....................... 45",
                         "Chi paga in anticipo ha uno sconto."]
        XCTAssertTrue(read(document(p)).contains("il barcaiolo lega la corda"))
    }

    /// Una tabella di bilancio coi puntini, in inglese: «1,250» è un importo, non due pagine.
    func test_bilancioInglese() {
        let p = ["Consolidated balance sheet", "The table shows what the mill owned when winter came, in thousands.", "Cash and cash equivalents .................... $ 1,250", "Trade receivables ............................ 3,410",
                 "Inventories .................................. 2,980", "Property and equipment ....................... 14,300", "Total assets ................................. 21,940"]
        XCTAssertTrue(read(document(p)).contains("Trade receivables"))
    }

    /// Un modulo: dopo i puntini «il», «di», «li» non sono numeri romani.
    func test_moduloConParoleDiLettereRomane() {
        let p = ["Domanda di accesso agli atti", "Il sottoscritto ..................................... nato a ........................ il", "................ e residente nel comune di ................................ di",
                 "chiede di leggere il registro dei mugnai tenuto a ............................ il", "................ perché la sua ruota risulta ferma da due inverni.", "Borgoverde, .................... Firma ........................"]
        XCTAssertTrue(read(document(p)).contains("chiede di leggere il registro"))
    }

    /// La stessa pagina mista che si divide con «Contents», col titolo «Index» o «Indice degli argomenti».
    func test_paginaMista_altriTitoli() {
        for title in ["Index", "Outline", "Indice degli argomenti", "Contenuti"] {
            let p = ["Regolare la portata dei canali"] + proper + [title, "1. Il fiume ............................ 5", "2. La chiusa ............................ 9", "3. La ruota ............................ 14"]
            XCTAssertTrue(read(document(p)).contains("il barcaiolo lega la corda"), title)
        }
    }

    /// In un articolo italiano «Sommario» è il riassunto: le voci che seguono non hanno un titolo loro. Il riassunto non è l'indice.
    func test_sommarioCheEUnRiassunto() {
        let p = ["Regolare la portata dei canali", "Tomaso Ferri, Scuola dei mestieri di Borgoverde", "Carla Bassi, Osservatorio dei mulini di Portoluna, gruppo di studio sulle acque della valle alta",
                 "Il lavoro è stato presentato al convegno di primavera e tiene conto delle osservazioni ricevute.", "Sommario"] + proper + ["1. Il fiume ............................ 5", "2. La chiusa ............................ 9", "3. La ruota ............................ 14"]
        XCTAssertTrue(read(document(p)).contains("il barcaiolo lega la corda"))
    }

    /// Sotto l'indice comincia il testo, e due righe su cinque finiscono con una cifra (un anno, un articolo).
    func test_testoSottoLIndice_conRigheCheFinisconoInCifra() {
        let below = ["Introduzione", "La valle ha tre mulini, e il più vecchio è stato costruito dai frati nel 1754",
                     "sulla riva sinistra del fiume, dove l'acqua scende più ripida. Una legge del 1865",
                     "ne vietò l'uso per la macina del grano, e per molti anni la ruota restò ferma sotto la neve.",
                     "Il consiglio la rimise in moto soltanto dopo la grande piena, con un decreto del 1912",
                     "che ancora oggi regola i turni delle famiglie e il prezzo della farina venduta al ponte."]
        let p = ["Indice", "1. Il fiume ............................ 5", "2. La chiusa ............................ 9", "3. La ruota ............................ 14"] + below
        XCTAssertTrue(read(document(p)).contains("la ruota restò ferma"))
    }

    /// Quattro righe di testo vero sotto l'indice (una nota del trascrittore, un'avvertenza).
    func test_avvertenzaBreveSottoLIndice() {
        let p = ["Indice", "1. Il fiume ............................ 5", "2. La chiusa ............................ 9", "3. La ruota ............................ 14",
                 "Nota del trascrittore", "Il numero in fondo a ogni pagina, al centro, è quello della pagina corrispondente", "nell'edizione a stampa."]
        XCTAssertTrue(read(document(p)).contains("edizione a stampa"))
    }

    // MARK: indici veri che adesso si leggono

    /// Il PDF mette tutti i numeri di pagina in una riga sola, in fondo o in cima.
    func test_indiceConINumeriInUnaRiga() {
        let p = ["Indice", "Il fiume ............................", "La chiusa ............................", "La ruota ............................", "Il ponte ............................", "3 12 45 60"]
        XCTAssertFalse(read(document(p)).contains("La chiusa ...."))
    }
    /// Numeri di pagina con la lettera dell'appendice o la sigla del capitolo.
    func test_indiceConNumeriComposti() {
        let p = ["Contents", "Mills and canals ............................ A-3", "Sluices ............................ A-12", "Wheels ............................ B-4", "Bridges ............................ B-19"]
        XCTAssertFalse(read(document(p)).contains("Sluices ...."))
    }

    // MARK: vere pagine dell'editore che adesso si leggono

    func test_paginaDellEditore_dueCose() {
        for p in [["© 2019 Aldina Roveri", "Tutti i diritti riservati"], ["Copyright © 2021 Tomaso Ferri", "All rights reserved."], ["ISBN 978-88-000-0000-1"], ["© 2016 Carla Bassi", "Prima edizione: maggio 2016"]] {
            XCTAssertFalse(read(document(p, at: 1, pages: 40)).contains(p[0]), p[0])
        }
    }

    // MARK: righe che ricorrono

    private let who = ["Il mugnaio", "La lavandaia", "Il pastore", "La maestra", "Il barcaiolo"]
    private func times(_ s: String, _ t: String) -> Int { t.components(separatedBy: s).count - 1 }
    private func body(pages n: Int, _ special: [(text: String, y: Double, x: Double, size: Double)]) -> String {
        let pages = (0..<n).map { p -> PdfPageExtraction in
            var lines = (0..<45).map { k in line("\(who[(p * 7 + k) % 5]) ripara la ruota \(Self.word(p * 45 + k)) prima dell'alba e poi riposa.", k < 39 ? 10 : 7.5, x: 60, y: 770 - Double(k) * 14) }
            for s in special { lines.append(line(s.text, s.size, x: s.x, y: s.y, color: "#AAAAAA")) }
            return PdfPageExtraction(pageIndex: p, width: 595, height: 842, lines: lines)
        }
        return buildBaseSegments(buildDocumentFromPdf(PdfExtraction(version: 2, pageCount: n, pages: pages), sourceName: "prova.pdf")).map(\.text).joined(separator: " ")
    }
    /// La filigrana di un documento breve, su tutte le sue pagine: prima era arredo.
    func test_filigranaInUnDocumentoBreve() {
        for n in [5, 6, 8, 9] {
            let t = body(pages: n, [("COPIA PER USO PERSONALE DI ALDINA ROVERI", 420, 120, 18)])
            XCTAssertEqual(times("COPIA PER USO PERSONALE", t), 0, "\(n) pagine")
        }
    }
    /// Una presentazione stampata a coppie, coi due riquadri uno sull'altro: il piè della prima sta in mezzo alla pagina.
    func test_pieDellaDiapositivaInMezzo() {
        let n = 7
        let pages = (0..<n).map { p -> PdfPageExtraction in
            var lines: [PdfTextLine] = []
            for h in 0..<2 {
                let top = 800 - Double(h) * 400
                lines.append(line("\(who[(p + h) % 5]) e la ruota \(Self.word(p * 2 + h))", 20, y: top))
                for k in 0..<7 { lines.append(line("La chiusa \(Self.word(p * 40 + h * 20 + k)) resta aperta fino a sera", 12, y: top - 40 - Double(k) * 30)) }
                lines.append(line("Corso di idraulica dei canali – Scuola dei mestieri", 8, y: top - 300))
            }
            return PdfPageExtraction(pageIndex: p, width: 595, height: 842, lines: lines)
        }
        let t = buildBaseSegments(buildDocumentFromPdf(PdfExtraction(version: 2, pageCount: n, pages: pages), sourceName: "prova.pdf")).map(\.text).joined(separator: " ")
        XCTAssertEqual(times("Corso di idraulica", t), 0)
    }
}
