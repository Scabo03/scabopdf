//
//  ScansioniEOffertaTests.swift
//  ScaboMacLetturaTests — le scansioni nell'importazione del Mac e la lettura migliore che arriva da sola (giro «modelli e
//  scansioni», 2026-11-18; LAYER2 § 12.16, decisioni 20 e 21). Il lettore è finto (dà l'estrazione del libro sintetico): qui si
//  prova la logica dell'importazione e dell'offerta, non la lettura delle immagini (che provano i test di ScaboMacKit).
//  Contenuti sintetici: nessun testo dei volumi.
//
import AppKit
import ScaboChain
import ScaboCore
import XCTest
@testable import ScaboMacLettura

/// Un estrattore finto: per qualunque file dà l'estrazione del libro sintetico, o fallisce come un lettore che non parte.
final class EstrattoreFinto: ProgressReportingPdfExtractor {
    let lettore: String
    let testo: URL
    let fallisce: Bool
    private(set) var fallito = false
    init(lettore: String, testo: URL, fallisce: Bool) { self.lettore = lettore; self.testo = testo; self.fallisce = fallisce }
    func extract(fromUri uri: String, onPageExtracted: (Int, Int) -> Void, isCancelled: () -> Bool) throws -> PdfExtraction? {
        if fallisce {
            fallito = true
            throw NSError(domain: "prova", code: 1, userInfo: [NSLocalizedDescriptionKey: "Il lettore di prova non è partito."])
        }
        return try PdfKitExtractor().extract(fromUri: testo.path, onPageExtracted: onPageExtracted, isCancelled: isCancelled)
    }
}

@MainActor
final class ScansioniDiProva: FornitoreScansioni {
    let testo: URL
    var falliscePer: Set<String> = []
    /// Le pagine che il lettore di prova dice di non aver letto (decisione 38).
    var nonLette: [Int]?
    var richiesti: [String] = []
    var pannelloAperto = 0
    init(testo: URL) { self.testo = testo }
    var lettori: [LettoreDisponibile] {
        [LettoreDisponibile(id: "apple", nome: "lettura del testo di Apple", descrizione: "veloce", installato: true),
         LettoreDisponibile(id: "glm", nome: "GLM lettura pagine", descrizione: "più preciso", installato: true)]
    }
    var predefinito: String { "apple" }
    func estrattore(lettore: String) -> ProgressReportingPdfExtractor {
        richiesti.append(lettore)
        return EstrattoreFinto(lettore: lettore, testo: testo, fallisce: falliscePer.contains(lettore))
    }
    func problema(di estrattore: ProgressReportingPdfExtractor) -> (messaggio: String, altroLettore: String?)? {
        guard let e = estrattore as? EstrattoreFinto, e.fallito else { return nil }
        return ("Il lettore di prova non è partito.", e.lettore == "glm" ? "apple" : nil)
    }
    func provenienza(di estrattore: ProgressReportingPdfExtractor) -> ProvenienzaScansione? {
        guard let e = estrattore as? EstrattoreFinto else { return nil }
        return ProvenienzaScansione(lettore: e.lettore == "glm" ? "GLM lettura pagine" : "lettura del testo di Apple",
                                    idLettore: e.lettore, pagineLette: 1, pagine: 1, pagineNonLette: nonLette)
    }
    func apriPannelloModelli() { pannelloAperto += 1 }
    /// La regola di prova: scansione se almeno metà delle pagine è senza testo (quella vera sta col lettore, in ScaboMacKit).
    func scansione(_ url: URL) -> (senzaTesto: Int, totale: Int)? {
        let r = RilevaScansione.pagineSenzaTesto(url)
        return r.totale > 0 && r.senzaTesto * 2 >= r.totale ? r : nil
    }
}

/// Chi prepara la lettura migliore, finto: tiene le richieste, e finisce quando lo dice la prova.
@MainActor
final class PreparatoreFinto: FornitoreLetturaMigliore {
    typealias Esito = Result<(lettura: PackagedReading, righe: [String], provenienza: ProvenienzaScansione?), Error>
    private(set) var richieste: [(scelte: [String: String], fine: (Esito) -> Void)] = []
    func ruoli(pdf: URL) -> [RuoloModello] {
        [RuoloModello(ruolo: "Struttura della pagina", scelte: [("uno", "Modello uno"), ("due", "Modello due")], predefinito: "due")]
    }
    func prepara(pdf: URL, scelte: [String: String], granularita: Int, completion: @escaping (Esito) -> Void) {
        richieste.append((scelte, completion))
    }
}

/// L'elaborazione vera, che comincia quando lo dice la prova.
final class ProcessoreTrattenuto: DocumentProcessing {
    private let vero = DocumentProcessor()
    private var inizio: (() -> Void)?
    private var annullato: (() -> Void)?

    func process(fileURL: URL, sourceName: String, granularityTarget: Int, buildDoctrine: Bool,
                 onProgress: @escaping (DocumentProcessor.Progress) -> Void, completion: @escaping (DocumentProcessor.Outcome) -> Void) {
        annullato = { completion(.cancelled) }
        inizio = { [vero] in
            vero.process(fileURL: fileURL, sourceName: sourceName, granularityTarget: granularityTarget, buildDoctrine: buildDoctrine,
                         onProgress: onProgress, completion: completion)
        }
    }
    func comincia() { annullato = nil; inizio?() }
    func cancel() { if let annullato { annullato() } else { vero.cancel() } }
}

@MainActor
final class ScansioniEOffertaTests: XCTestCase {
    private var radice: URL!
    private var libreria: LibreriaMac!
    private var importazione: ImportazioneMac!
    private var presentatore: PresentatoreDiProva!
    private var scansioni: ScansioniDiProva!
    private var pdf: URL!
    private var scansione: URL!

    override func setUp() async throws {
        radice = FileManager.default.temporaryDirectory.appendingPathComponent("libreria-scan-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: radice, withIntermediateDirectories: true)
        libreria = LibreriaMac(service: LibraryService(rootDirectory: radice.appendingPathComponent("lib"), prefs: InMemoryKeyValueStore()))
        importazione = ImportazioneMac(libreria: libreria)
        presentatore = PresentatoreDiProva()
        importazione.presentatore = presentatore
        pdf = try LibroSintetico.scrivi(in: radice.appendingPathComponent("Libro di prova.pdf"))
        scansione = try Self.scansioneSintetica(in: radice.appendingPathComponent("Scansione di prova.pdf"))
        scansioni = ScansioniDiProva(testo: pdf)
        importazione.scansioni = scansioni
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: radice)
    }

    /// Un PDF di una pagina con una sola immagine (nessun font): una scansione.
    static func scansioneSintetica(in url: URL) throws -> URL {
        var box = CGRect(x: 0, y: 0, width: 300, height: 400)
        guard let ctx = CGContext(url as CFURL, mediaBox: &box, nil),
              let bmp = CGContext(data: nil, width: 60, height: 80, bitsPerComponent: 8, bytesPerRow: 0,
                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
            throw NSError(domain: "prova", code: 2)
        }
        bmp.setFillColor(gray: 0.9, alpha: 1); bmp.fill(CGRect(x: 0, y: 0, width: 60, height: 80))
        bmp.setFillColor(gray: 0.1, alpha: 1); bmp.fill(CGRect(x: 10, y: 40, width: 40, height: 4))
        let img = bmp.makeImage()!
        ctx.beginPDFPage(nil)
        ctx.draw(img, in: box)
        ctx.endPDFPage()
        ctx.closePDF()
        return url
    }

    private func aspetta(_ azione: () -> Void) async {
        let e = expectation(description: "fine")
        presentatore.quandoApre = { e.fulfill() }
        azione()
        await fulfillment(of: [e], timeout: 120)
        presentatore.quandoApre = nil
    }

    // MARK: Scansioni (decisione 21)

    func test_rilevaScansione_immagineSenzaFont_eTestoConFont() {
        XCTAssertEqual(RilevaScansione.pagineSenzaTesto(scansione).senzaTesto, 1)
        XCTAssertEqual(RilevaScansione.pagineSenzaTesto(scansione).totale, 1)
        XCTAssertEqual(RilevaScansione.pagineSenzaTesto(pdf).senzaTesto, 0, "il libro sintetico ha testo su ogni pagina")
    }

    func test_scansione_laSchermataChiedeIlLettore_poiLeggeERegistraLaProvenienza() async throws {
        await aspetta { importazione.importa(scansione) }
        XCTAssertEqual(presentatore.errori, [])
        XCTAssertEqual(presentatore.sceltePerScansioni.count, 1)
        XCTAssertEqual(presentatore.sceltePerScansioni.first?.senzaTesto, 1)
        XCTAssertEqual(presentatore.sceltePerScansioni.first?.predefinito, "apple", "il predefinito del banco")
        XCTAssertEqual(scansioni.richiesti, ["apple"])
        XCTAssertEqual(presentatore.elaborazioniDiScansioni, 1, "la fase d'estrazione si chiama «Lettura delle scansioni»")
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        XCTAssertEqual(libreria.provenienze.provenienza(doc.id)?.idLettore, "apple")
        XCTAssertTrue(libreria.rigaDelLibro(doc).hasSuffix("testo da una scansione, letto con la lettura del testo di Apple"))
        XCTAssertFalse(importazione.occupato)
        // La provenienza resta dopo un nuovo avvio (file della libreria del Mac) e se ne va con il libro.
        XCTAssertNotNil(ProvenienzeScansioni(service: libreria.service).provenienza(doc.id))
        libreria.eliminaDefinitivamente(doc.id)
        XCTAssertNil(ProvenienzeScansioni(service: libreria.service).provenienza(doc.id))
    }

    /// Decisione 38 (28 novembre 2026): una scansione con una pagina non letta si importa, l'avviso dice quale e perché prima che il
    /// libro si apra, e la riga della libreria lo ricorda.
    func test_scansione_conUnaPaginaNonLetta_lAvvisoPrimaDiAprire_eLaRigaLaDice() async throws {
        scansioni.nonLette = [0]
        await aspetta { importazione.importa(scansione) }
        XCTAssertEqual(presentatore.errori, [])
        XCTAssertEqual(presentatore.avvisiPagineNonLette.count, 1)
        XCTAssertEqual(presentatore.avvisiPagineNonLette.first?.titolo, "Una pagina non è stata letta")
        XCTAssertTrue(presentatore.avvisiPagineNonLette.first?.testo.hasPrefix("La pagina 1 di «") ?? false)
        let doc = try XCTUnwrap(presentatore.aperte.first?.0, "dopo l'avviso il libro si apre")
        XCTAssertTrue(libreria.rigaDelLibro(doc).hasSuffix("letto con la lettura del testo di Apple; la pagina 1 non è stata letta"),
                      libreria.rigaDelLibro(doc))
        XCTAssertFalse(importazione.occupato)
    }

    /// Decisione 40: la stima del libro intero con ogni lettore, arrotondata, e la provenienza di prima che si legge ancora.
    func test_parole_stimaDelLibro_pagineNonLette_eProvenienzaDiPrima() throws {
        XCTAssertEqual(ParoleScansioni.stimaLibro(pagine: 300, secondiAPagina: 0.36), "Per le 300 pagine da leggere: circa 2 minuti.")
        XCTAssertEqual(ParoleScansioni.stimaLibro(pagine: 300, secondiAPagina: 11.78), "Per le 300 pagine da leggere: circa un'ora.")
        XCTAssertEqual(ParoleScansioni.stimaLibro(pagine: 300, secondiAPagina: 7.95), "Per le 300 pagine da leggere: circa 40 minuti.")
        XCTAssertEqual(ParoleScansioni.stimaLibro(pagine: 1, secondiAPagina: 11.78), "Per la pagina da leggere: meno di un minuto.")
        XCTAssertEqual(ParoleScansioni.stimaLibro(pagine: 40, secondiAPagina: 11.78), "Per le 40 pagine da leggere: circa 8 minuti.")
        XCTAssertEqual(ParoleScansioni.durata(secondi: 5400), "circa un'ora e mezza")
        XCTAssertEqual(ParoleScansioni.durata(secondi: 1000 * 11.78), "circa 3 ore e mezza")
        XCTAssertEqual(ParoleScansioni.durata(secondi: 75), "circa un minuto")
        let a = ParoleScansioni.avvisoPagineNonLette(nome: "Prova", pagine: [2, 6, 9])
        XCTAssertEqual(a.titolo, "3 pagine non sono state lette")
        XCTAssertTrue(a.testo.hasPrefix("Le pagine 3, 7 e 10 di «Prova» non sono state lette: "), a.testo)
        let molte = ParoleScansioni.avvisoPagineNonLette(nome: "Prova", pagine: [1, 4, 9, 15, 22, 30, 41])
        XCTAssertTrue(molte.testo.hasPrefix("Le pagine 2, 5, 10, 16 e altre 3 di «Prova» non sono state lette: "), molte.testo)
        let p = ProvenienzaScansione(lettore: "GLM lettura pagine", pagineLette: 10, pagine: 12, pagineNonLette: [3, 4])
        XCTAssertEqual(ParoleScansioni.riga(p), "10 pagine da una scansione, lette con GLM lettura pagine; 2 pagine non sono state lette")
        let vecchia = try JSONDecoder().decode(ProvenienzaScansione.self,
                                               from: Data(#"{"lettore":"GLM lettura pagine","pagineLette":3,"pagine":3}"#.utf8))
        XCTAssertNil(vecchia.pagineNonLette, "le provenienze scritte prima si leggono ancora")
        XCTAssertEqual(ParoleScansioni.riga(vecchia), "testo da una scansione, letto con GLM lettura pagine")
    }

    func test_scansione_ilLettoreNonParte_lImportazioneNonSiChiudeEProponeLAltro() async throws {
        scansioni.falliscePer = ["glm"]
        presentatore.sceltaLettore = "glm"
        await aspetta { importazione.importa(scansione) }
        XCTAssertEqual(presentatore.altriProposti, ["apple"], "dice perché e propone la lettura di Apple")
        XCTAssertEqual(scansioni.richiesti, ["glm", "apple"])
        XCTAssertEqual(presentatore.errori, [], "nessun errore che chiude l'importazione")
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        XCTAssertEqual(libreria.provenienze.provenienza(doc.id)?.idLettore, "apple")
        XCTAssertFalse(importazione.occupato)
    }

    func test_scansione_rifiutoDellAltroLettore_nienteSiApreENienteResta() async throws {
        scansioni.falliscePer = ["glm"]
        presentatore.sceltaLettore = "glm"
        presentatore.accettaAltro = false
        await aspetta { importazione.importa(scansione) }
        XCTAssertTrue(presentatore.aperte.isEmpty)
        XCTAssertEqual(libreria.libri().count, 0)
        XCTAssertFalse(importazione.occupato)
    }

    func test_scansione_annullataNellaSchermata_nienteSiApre() async throws {
        presentatore.sceltaLettore = .some(nil)
        await aspetta { importazione.importa(scansione) }
        XCTAssertTrue(presentatore.aperte.isEmpty)
        XCTAssertEqual(scansioni.richiesti, [])
        XCTAssertFalse(importazione.occupato)
    }

    func test_pdfConTesto_nessunaDomanda_comeSulliPad() async throws {
        await aspetta { importazione.importa(pdf) }
        XCTAssertTrue(presentatore.sceltePerScansioni.isEmpty)
        XCTAssertEqual(presentatore.elaborazioniDiScansioni, 0)
        XCTAssertEqual(scansioni.richiesti, [])
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        XCTAssertNil(libreria.provenienze.provenienza(doc.id))
        XCTAssertEqual(libreria.rigaDelLibro(doc), LibraryFormatting.fileAccessibility(doc), "la riga dell'iPad, identica")
    }

    func test_senzaLettore_laScansioneSegueLaStradaDelliPad() async throws {
        importazione.scansioni = nil
        await aspetta { importazione.importa(scansione) }
        XCTAssertEqual(presentatore.errori.count, 1)
        XCTAssertTrue(presentatore.errori.first?.contains("non contiene testo leggibile") == true, "il controllo e le parole dell'iPad")
    }

    // MARK: La lettura migliore (decisione 20)

    private func libroImportato() async throws -> ArchivedDocument {
        await aspetta { importazione.importa(pdf) }
        return try XCTUnwrap(presentatore.aperte.first?.0)
    }

    private func letturaInUso(_ id: String) throws -> PackagedReading {
        let c = try XCTUnwrap(libreria.service.loadCache(forDocumentId: id))
        return PackagedReading(content: c.content, pageMap: c.pageMap, doctrineContent: c.doctrineContent,
                               quickConsultTree: c.quickConsultTree, contentTarget: c.contentTarget ?? 400)
    }

    func test_offerta_letturaUguale_nessunaOffertaELoDice() async throws {
        let doc = try await libroImportato()
        let offerta = OffertaMac(libreria: libreria)
        var annunci: [String] = [], arrivi: [String?] = []
        offerta.annunciPerProva = { annunci.append($0) }
        offerta.quandoArriva = { arrivi.append($0) }
        XCTAssertFalse(offerta.arriva(try letturaInUso(doc.id), righe: [], per: doc.id))
        XCTAssertNil(libreria.offerte.inAttesa(doc.id))
        XCTAssertEqual(arrivi.count, 0)
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.nienteDaCambiare(doc.title)], "niente arriva in silenzio")
        XCTAssertFalse(libreria.rigaDelLibro(doc).contains(ParoleLetturaMigliore.segnoRiga))
    }

    func test_offerta_letturaDiversa_arrivaDaSolaConAnnuncioPulsanteESegno_poiUsaETorna() async throws {
        let doc = try await libroImportato()
        let prima = try letturaInUso(doc.id)
        // Un segnalibro sul primo blocco: si riancora per contenuto, mai spostato in silenzio.
        let primo = try XCTUnwrap(prima.content.pages.first?.segments.first)
        XCTAssertNotNil(libreria.service.store.addBookmark(documentId: doc.id, anchorSegmentId: primo.id, orderIndexHint: 0,
                                                           preview: String(primo.text.prefix(20))))
        var nuova = prima
        var pagine = nuova.content.pages
        pagine[pagine.count - 1].segments[pagine[pagine.count - 1].segments.count - 1].role = "INDEX_ENTRY"
        nuova.content.pages = pagine
        let offerta = OffertaMac(libreria: libreria)
        var annunci: [String] = [], arrivi: [String?] = []
        offerta.annunciPerProva = { annunci.append($0) }
        offerta.quandoArriva = { arrivi.append($0) }
        XCTAssertTrue(offerta.arriva(nuova, righe: ["legge come testo dell'indice una voce che prima era letta come nota"], per: doc.id))
        XCTAssertEqual(arrivi, [doc.id], "il pulsante «Apri ora» per quel libro")
        XCTAssertEqual(annunci.last, ParoleLetturaMigliore.arrivata(doc.title))
        XCTAssertTrue(libreria.rigaDelLibro(libreria.service.store.document(id: doc.id)!).hasSuffix(ParoleLetturaMigliore.segnoRiga))
        // L'offerta resta finché non si sceglie (anche dopo un nuovo avvio).
        XCTAssertNotNil(OfferteMigliori(service: libreria.service).inAttesa(doc.id))
        // Due gesti: «Usa la lettura migliore…» e poi la conferma (qui le scelte di prova).
        offerta.scelteDiProva = { id in id == "offerta.conferma" ? 1 : (id == "offerta" ? 0 : 2) }
        offerta.apriOfferta(doc.id)
        XCTAssertEqual(try letturaInUso(doc.id).content, nuova.content, "la lettura migliore in uso")
        XCTAssertTrue(libreria.service.hasPreviousReading(forDocumentId: doc.id), "la lettura di prima resta finché non si conferma")
        XCTAssertNil(libreria.offerte.inAttesa(doc.id))
        let segnalibro = try XCTUnwrap(libreria.service.store.document(id: doc.id)?.bookmarks?.first)
        XCTAssertEqual(segnalibro.anchorSegmentId, primo.id, "ritrovato per contenuto, al suo posto")
        // «Torna alla lettura precedente».
        offerta.torna(doc.id)
        XCTAssertEqual(try letturaInUso(doc.id).content, prima.content)
        XCTAssertFalse(libreria.service.hasPreviousReading(forDocumentId: doc.id))
        XCTAssertEqual(annunci.last, ParoleLetturaMigliore.tornato)
    }

    /// Una lettura migliore con pagine che la lettura di Apple non ha restituito non si offre (revisione del 29 novembre, rilievo M1:
    /// § 12.13, l'offerta dice il vero; nel dubbio non si tocca): il libro resta com'è e lo si dice.
    func test_offerta_conPagineNonLette_nonSiOffre_eIlLibroRestaComE() async throws {
        let doc = try await libroImportato()
        var nuova = try letturaInUso(doc.id)
        nuova.content.pages[0].segments[0].role = "INDEX_ENTRY"
        let offerta = OffertaMac(libreria: libreria)
        var annunci: [String] = []
        offerta.annunciPerProva = { annunci.append($0) }
        let p = ProvenienzaScansione(lettore: "lettura del testo di Apple", pagineLette: 2, pagine: 3, pagineNonLette: [1])
        XCTAssertFalse(offerta.arriva(nuova, righe: [], per: doc.id, provenienza: p))
        XCTAssertNil(libreria.offerte.inAttesa(doc.id))
        XCTAssertEqual(annunci.last, ParoleLetturaMigliore.nonOffertaPagineNonLette(doc.title, pagine: [1]))
        XCTAssertNotEqual(try letturaInUso(doc.id).content, nuova.content)
    }

    /// Dal foglio coi modelli alla fine. «Annulla» non comincia niente; «Prepara» comincia una volta sola, col modello predefinito di ogni
    /// ruolo; finché lavora la riga del libro lo dice, e alla fine il segno se ne va e l'esito si sente, anche quando va male. Da fuori
    /// quel momento non si vede: sul libro di prova dura meno di tre decimi di secondo (giro «verifiche e rifiniture», 22 dicembre 2026).
    func test_prepara_laRigaLoDiceFinoAllaFine_eLEsitoSiSente() async throws {
        let doc = try await libroImportato()
        let preparatore = PreparatoreFinto(), offerta = OffertaMac(libreria: libreria)
        offerta.fornitore = preparatore
        var annunci: [String] = [], scelta = 1
        offerta.annunciPerProva = { annunci.append($0) }
        offerta.scelteDiProva = { id in XCTAssertEqual(id, "prepara"); return scelta }
        // La riga si riscrive solo quando la libreria avvisa: quello che vale è ciò che diceva all'ultimo avviso.
        var riga = libreria.rigaDelLibro(doc)
        libreria.quandoCambia.append { [libreria = libreria!] in riga = libreria.rigaDelLibro(doc) }
        let segno = ParoleLetturaMigliore.segnoPreparazione

        offerta.chiediPreparazione(doc)   // «Annulla»
        XCTAssertTrue(preparatore.richieste.isEmpty, "«Annulla» non comincia niente")
        XCTAssertFalse(riga.contains(segno), riga)

        scelta = 0
        offerta.chiediPreparazione(doc)   // «Prepara»
        XCTAssertTrue(riga.hasSuffix(segno), riga)
        offerta.chiediPreparazione(doc)   // e di nuovo, mentre lavora
        XCTAssertEqual(preparatore.richieste.count, 1, "una preparazione sola per libro")
        XCTAssertEqual(preparatore.richieste.first?.scelte, ["Struttura della pagina": "due"])
        XCTAssertEqual(annunci, [])
        preparatore.richieste[0].fine(.success((try letturaInUso(doc.id), [], nil)))
        XCTAssertFalse(riga.contains(segno), riga)
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.nienteDaCambiare(doc.title)])

        offerta.chiediPreparazione(doc)
        XCTAssertTrue(riga.hasSuffix(segno), "finita la prima si può rifare: \(riga)")
        struct NonParte: LocalizedError { var errorDescription: String? { "Il modello non è partito." } }
        preparatore.richieste[1].fine(.failure(NonParte()))
        XCTAssertFalse(riga.contains(segno), riga)
        XCTAssertEqual(annunci.last, ParoleLetturaMigliore.nonRiuscita(doc.title, "Il modello non è partito."))
    }

    func test_offerta_confermaConAnnullaPreferito_nienteCambia() async throws {
        let doc = try await libroImportato()
        var nuova = try letturaInUso(doc.id)
        nuova.content.pages[0].segments[0].role = "INDEX_ENTRY"
        let offerta = OffertaMac(libreria: libreria)
        offerta.annunciPerProva = { _ in }
        XCTAssertTrue(offerta.arriva(nuova, righe: [], per: doc.id))
        offerta.scelteDiProva = { id in id == "offerta" ? 0 : 0 }   // «Usa…», poi Annulla (il preferito)
        offerta.apriOfferta(doc.id)
        XCTAssertNotEqual(try letturaInUso(doc.id).content, nuova.content, "un gesto solo non basta")
        XCTAssertNotNil(libreria.offerte.inAttesa(doc.id), "l'offerta resta")
    }

    // MARK: Le cure ai libri già importati (decisione 54)

    /// Il libro come se l'avesse letto la build 13 del Mac, prima delle ultime cure.
    private func lettoDallaBuild13(_ id: String) throws -> ArchivedDocument {
        libreria.service.store.recordProcessed(id: id, systemVersion: SystemGeneration.current, appBuild: "13")
        return try XCTUnwrap(libreria.service.store.document(id: id))
    }

    /// Accetta la preparazione dal foglio «Lettura migliore disponibile» e aspetta che finisca (l'ultimo annuncio).
    private func rileggi(_ id: String, _ offerta: OffertaMac) async -> [String] {
        let e = expectation(description: "rilettura finita")
        var annunci: [String] = []
        offerta.annunciPerProva = { annunci.append($0); e.fulfill() }
        offerta.scelteDiProva = { _ in 0 }
        offerta.apriOfferta(id)
        XCTAssertTrue(libreria.inPreparazione.contains(id))
        let riga = libreria.service.store.document(id: id).map(libreria.rigaDelLibro) ?? ""
        XCTAssertTrue(riga.hasSuffix(ParoleLetturaMigliore.segnoPreparazione), riga)
        await fulfillment(of: [e], timeout: 120)
        offerta.annunciPerProva = { annunci.append($0) }
        return annunci
    }

    func test_cure_unLibroAppenaImportatoNonRiceveNiente_unoLettoPrimaSi() async throws {
        let doc = try await libroImportato()
        let adesso = try XCTUnwrap(libreria.service.store.document(id: doc.id))
        XCTAssertNil(libreria.motivoRilettura(adesso))
        XCTAssertFalse(libreria.rigaDelLibro(adesso).contains(ParoleLetturaMigliore.segnoRiga))
        let prima = try lettoDallaBuild13(doc.id)
        XCTAssertEqual(libreria.motivoRilettura(prima), .cure)
        XCTAssertTrue(libreria.rigaDelLibro(prima).hasSuffix(", " + ParoleLetturaMigliore.segnoRiga))
        // Le parole: ciò che cambia da quella build in poi, il tempo, e che dire di sì non cambia ancora il libro.
        let testo = ParoleLetturaMigliore.cosaCambia(prima, motivo: .cure)
        for livello in [78, 79] { XCTAssertTrue(testo.contains(try XCTUnwrap(CureOffer.cures.first { $0.build == livello }?.text))) }
        XCTAssertFalse(testo.contains(try XCTUnwrap(CureOffer.cures.first { $0.build == 70 }?.text)))
        XCTAssertTrue(testo.contains("Di solito serve meno di un minuto.") && testo.contains("il libro resta com'è"))
        // «Non ora»: niente comincia.
        let offerta = OffertaMac(libreria: libreria)
        offerta.annunciPerProva = { XCTFail($0) }
        offerta.scelteDiProva = { id in XCTAssertEqual(id, "rilettura"); return 1 }
        offerta.apriOfferta(doc.id)
        XCTAssertTrue(libreria.inPreparazione.isEmpty)
        XCTAssertEqual(libreria.motivoRilettura(prima), .cure, "l'offerta resta")
    }

    func test_cure_riletturaUguale_ilLibroRestaComE_eNonSiProponePiu() async throws {
        let doc = try await libroImportato()
        _ = try lettoDallaBuild13(doc.id)
        let lettura = try letturaInUso(doc.id)
        let offerta = OffertaMac(libreria: libreria)
        let annunci = await rileggi(doc.id, offerta)
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.nienteDaCambiare(doc.title)])
        XCTAssertEqual(try letturaInUso(doc.id), lettura)
        XCTAssertNil(libreria.offerte.inAttesa(doc.id))
        XCTAssertFalse(libreria.service.hasPreviousReading(forDocumentId: doc.id))
        let dopo = try XCTUnwrap(libreria.service.store.document(id: doc.id))
        XCTAssertNil(libreria.motivoRilettura(dopo), "ha già tutte le cure: la riga smette di proporlo")
        XCTAssertNil(dopo.readingOrigin)
    }

    func test_cure_riletturaDiversa_passaDallOfferta_eIlLibroSegueAncoraLaGranularita() async throws {
        let doc = try await libroImportato()
        // Prima della cura il libro si leggeva in un altro modo: un capoverso di meno in fondo.
        let nuova = try letturaInUso(doc.id)
        var vecchia = nuova.content
        let tolto = vecchia.pages[vecchia.pages.count - 1].segments.removeLast()
        XCTAssertTrue(libreria.service.writeCache(vecchia, pageMap: nuova.pageMap, doctrineContent: nuova.doctrineContent,
                                                  quickConsultTree: nuova.quickConsultTree, contentTarget: 400, forDocumentId: doc.id))
        let primo = try XCTUnwrap(vecchia.pages.first?.segments.first)
        XCTAssertNotNil(libreria.service.store.addBookmark(documentId: doc.id, anchorSegmentId: primo.id, orderIndexHint: 0,
                                                           preview: String(primo.text.prefix(20))))
        _ = try lettoDallaBuild13(doc.id)
        let offerta = OffertaMac(libreria: libreria)
        let annunci = await rileggi(doc.id, offerta)
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.arrivata(doc.title)])
        XCTAssertEqual(try letturaInUso(doc.id).content, vecchia, "niente cambia finché non si sceglie")
        let attesa = try XCTUnwrap(libreria.offerte.inAttesa(doc.id))
        XCTAssertEqual(attesa.etichetta, .adesso(senzaModelli: true))
        XCTAssertFalse(ParoleLetturaMigliore.cosaArriva(doc.title, data: attesa.creata, righe: [], senzaModelli: true).contains("modelli"))
        // I due gesti, poi «Decidi più tardi».
        offerta.scelteDiProva = { id in id == "offerta.conferma" ? 1 : (id == "offerta" ? 0 : 2) }
        offerta.apriOfferta(doc.id)
        XCTAssertEqual(try letturaInUso(doc.id).content, nuova.content)
        XCTAssertTrue(try letturaInUso(doc.id).content.pages.flatMap { $0.segments }.contains(tolto))
        let dopo = try XCTUnwrap(libreria.service.store.document(id: doc.id))
        XCTAssertEqual(dopo.bookmarks?.first?.anchorSegmentId, primo.id)
        XCTAssertNotEqual(dopo.bookmarks?.first?.isOrphan, true)
        XCTAssertNil(dopo.readingOrigin, "resta un libro letto qui: cambiando la granularità si rilegge")
        XCTAssertEqual(libreria.service.requiredCacheGranularity(for: dopo), 400)
        XCTAssertNil(libreria.motivoRilettura(dopo), "prima si sceglie se tenere la lettura nuova")
        offerta.torna(doc.id)
        XCTAssertEqual(try letturaInUso(doc.id).content, vecchia)
        XCTAssertEqual(libreria.motivoRilettura(try XCTUnwrap(libreria.service.store.document(id: doc.id))), .cure,
                       "tornando alla lettura di prima torna anche l'offerta")
    }

    /// Un libro letto coi modelli si rilegge coi modelli, e resta una lettura dei modelli.
    func test_cure_unaLetturaDeiModelliSiRileggeCoiModelli() async throws {
        let doc = try await libroImportato()
        libreria.service.store.recordReceivedReading(id: doc.id, systemVersion: SystemGeneration.current, cureLevel: 78, at: Date())
        let prima = try XCTUnwrap(libreria.service.store.document(id: doc.id))
        XCTAssertEqual(libreria.motivoRilettura(prima), .cure)
        let preparatore = PreparatoreFinto(), offerta = OffertaMac(libreria: libreria)
        offerta.fornitore = preparatore
        var annunci: [String] = []
        offerta.annunciPerProva = { annunci.append($0) }
        offerta.scelteDiProva = { _ in 0 }
        offerta.apriOfferta(doc.id)
        XCTAssertEqual(preparatore.richieste.map(\.scelte), [["Struttura della pagina": "due"]])
        preparatore.richieste[0].fine(.success((try letturaInUso(doc.id), [], nil)))
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.nienteDaCambiare(doc.title)])
        let dopo = try XCTUnwrap(libreria.service.store.document(id: doc.id))
        XCTAssertEqual(dopo.readingOrigin, ReadingOrigin.mac)
        XCTAssertNil(libreria.motivoRilettura(dopo))
    }

    /// Le scansioni non la ricevono (rileggerle dura molto e dipende dal lettore); un libro tolto mentre si rilegge non torna fuori.
    func test_cure_nonAlleScansioni_eNienteDopoCheIlLibroNonCe() async throws {
        await aspetta { importazione.importa(scansione) }
        let letta = try lettoDallaBuild13(try XCTUnwrap(presentatore.aperte.first?.0).id)
        XCTAssertNotNil(libreria.provenienze.provenienza(letta.id))
        XCTAssertNil(libreria.motivoRilettura(letta))
        XCTAssertFalse(libreria.rigaDelLibro(letta).contains(ParoleLetturaMigliore.segnoRiga))

        presentatore.aperte = []
        let doc = try await libroImportato()
        _ = try lettoDallaBuild13(doc.id)
        let offerta = OffertaMac(libreria: libreria)
        offerta.annunciPerProva = { XCTFail($0) }
        offerta.scelteDiProva = { _ in 0 }
        let finita = expectation(description: "preparazione finita")
        libreria.quandoCambia.append { [libreria = libreria!] in if !libreria.inPreparazione.contains(doc.id) { finita.fulfill() } }
        finita.assertForOverFulfill = false
        offerta.apriOfferta(doc.id)
        XCTAssertTrue(libreria.inPreparazione.contains(doc.id))
        libreria.eliminaDefinitivamente(doc.id)
        await fulfillment(of: [finita], timeout: 120)
        XCTAssertFalse(libreria.offerte.libri.contains(doc.id))
    }

    /// Le riletture si fanno una alla volta. Una lettura coi modelli arrivata intanto resta: la rilettura, che ha meno, non prende il suo posto.
    func test_cure_unaRiletturaAllaVolta_eLaLetturaDeiModelliArrivataIntantoResta() async throws {
        let primo = try await libroImportato()
        let altri = try ["Secondo", "Terzo"].map { titolo in
            let d = libreria.service.store.addDocument(title: titolo, sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
            try libreria.service.storePDF(from: pdf, forDocumentId: d.id)
            return d
        }
        var partiti: [ProcessoreTrattenuto] = []
        let offerta = OffertaMac(libreria: libreria)
        offerta.nuovoProcessore = { _ in partiti.append(ProcessoreTrattenuto()); return partiti[partiti.count - 1] }
        offerta.annunciPerProva = { _ in }
        for d in [primo] + altri { offerta.rileggi(d) }
        XCTAssertEqual(partiti.count, 1, "una alla volta")
        XCTAssertEqual(libreria.inPreparazione, Set(([primo] + altri).map(\.id)), "e gli altri aspettano, con la riga che lo dice")
        libreria.eliminaDefinitivamente(altri[1].id)
        XCTAssertFalse(libreria.inPreparazione.contains(altri[1].id), "tolto mentre aspettava")

        var coiModelli = try letturaInUso(primo.id)
        coiModelli.content.pages[0].segments[0].role = "INDEX_ENTRY"
        XCTAssertTrue(offerta.arriva(coiModelli, righe: [], per: primo.id))
        let finita = expectation(description: "la prima rilettura è finita")
        finita.assertForOverFulfill = false
        libreria.quandoCambia.append { [libreria = libreria!] in if !libreria.inPreparazione.contains(primo.id) { finita.fulfill() } }
        partiti[0].comincia()
        await fulfillment(of: [finita], timeout: 120)
        XCTAssertEqual(libreria.offerte.inAttesa(primo.id)?.lettura, coiModelli)
        XCTAssertEqual(partiti.count, 2, "poi il seguente")
        libreria.eliminaDefinitivamente(altri[0].id)
        XCTAssertEqual(libreria.inPreparazione, [])
        XCTAssertEqual(partiti.count, 2)
    }

    /// Una rilettura in cui tabelle e figure non sono state riconosciute non si offre a un libro che le aveva.
    func test_cure_riletturaSenzaTabelleEFigure_nonSiOffre() async throws {
        let doc = try await libroImportato()
        var nuova = try letturaInUso(doc.id)
        nuova.content.pages[0].segments[0].role = "INDEX_ENTRY"
        let offerta = OffertaMac(libreria: libreria)
        var annunci: [String] = []
        offerta.annunciPerProva = { annunci.append($0) }
        let saltate = EtichettaLettura.adesso(senzaModelli: true, risorseSaltate: "memoria")
        XCTAssertFalse(offerta.arriva(nuova, righe: [], per: doc.id, etichetta: saltate))
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.nonRiuscita(doc.title, ParoleLetturaMigliore.senzaTabelleEFigure)])
        XCTAssertFalse(libreria.offerte.libri.contains(doc.id))
        // Un libro che era già senza non perde niente.
        libreria.service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: "13",
                                               visualResourcesSkipped: "memoria")
        XCTAssertTrue(offerta.arriva(nuova, righe: [], per: doc.id, etichetta: saltate))
    }

    /// Il libro si è rielaborato da sé aprendosi (è cambiata la granularità): la rilettura pronta da prima non si offre più, quella dei modelli
    /// sì.
    func test_cure_ilLibroSiRielaboraAprendosi_laRiletturaProntaNonSiOffrePiu() async throws {
        let doc = try await libroImportato()
        let inUso = try letturaInUso(doc.id)
        var nuova = inUso
        nuova.content.pages[0].segments[0].role = "INDEX_ENTRY"
        for senzaModelli in [true, false] {
            XCTAssertTrue(libreria.service.writeCache(inUso.content, pageMap: inUso.pageMap, doctrineContent: inUso.doctrineContent,
                                                      quickConsultTree: inUso.quickConsultTree, contentTarget: 800, forDocumentId: doc.id))
            XCTAssertTrue(libreria.offerte.salva(LetturaMiglioreInAttesa(creata: Date(), righe: [], lettura: nuova,
                                                                          etichetta: .adesso(senzaModelli: senzaModelli)), per: doc.id))
            await aspetta { importazione.apri(doc.id) }
            XCTAssertEqual(try letturaInUso(doc.id).contentTarget, 400, "si è rielaborato")
            XCTAssertEqual(libreria.offerte.libri.contains(doc.id), !senzaModelli)
        }
    }

    /// Il libro si è rielaborato da sé mentre lo si rileggeva: ha già tutte le cure, e la rilettura (con la granularità di prima) non si offre.
    func test_cure_ilLibroSiRielaboraDuranteLaRilettura_nonSiOffre() async throws {
        let doc = try await libroImportato()
        let nuova = try letturaInUso(doc.id)
        var diversa = nuova.content
        diversa.pages[diversa.pages.count - 1].segments.removeLast()
        XCTAssertTrue(libreria.service.writeCache(diversa, pageMap: nuova.pageMap, doctrineContent: nuova.doctrineContent,
                                                  quickConsultTree: nuova.quickConsultTree, contentTarget: 400, forDocumentId: doc.id))
        for rielaborato in [true, false] {
            let trattenuto = ProcessoreTrattenuto(), offerta = OffertaMac(libreria: libreria)
            offerta.nuovoProcessore = { _ in trattenuto }
            let finita = expectation(description: "la rilettura è finita")
            var annunci: [String] = []
            offerta.annunciPerProva = { annunci.append($0); finita.fulfill() }
            offerta.rileggi(try lettoDallaBuild13(doc.id))
            if rielaborato {
                libreria.service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
            }
            trattenuto.comincia()
            await fulfillment(of: [finita], timeout: 120)
            XCTAssertEqual(annunci, [rielaborato ? ParoleLetturaMigliore.nienteDaCambiare(doc.title) : ParoleLetturaMigliore.arrivata(doc.title)])
            XCTAssertEqual(libreria.offerte.libri.contains(doc.id), !rielaborato)
        }
    }

    /// Un'offerta rovinata sul disco non ferma la rilettura, che la riscrive; e se la lettura pronta non si può salvare, si dice.
    func test_cure_offertaRovinata_eLetturaCheNonSiSalva() async throws {
        let doc = try await libroImportato()
        var nuova = try letturaInUso(doc.id)
        nuova.content.pages[0].segments[0].role = "INDEX_ENTRY"
        XCTAssertTrue(libreria.service.writeCache(nuova.content, pageMap: nuova.pageMap, doctrineContent: nuova.doctrineContent,
                                                  quickConsultTree: nuova.quickConsultTree, contentTarget: 400, forDocumentId: doc.id))
        XCTAssertTrue(libreria.offerte.salva(LetturaMiglioreInAttesa(creata: Date(), righe: [], lettura: nuova), per: doc.id))
        let cartella = libreria.service.archivedPDFURL(forDocumentId: "_").deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("ScaboMac/Migliori")
        try Data("rovinata".utf8).write(to: cartella.appendingPathComponent(doc.id + ".json"))
        XCTAssertNil(libreria.offerte.inAttesa(doc.id))
        _ = try lettoDallaBuild13(doc.id)
        let offerta = OffertaMac(libreria: libreria)
        let annunci = await rileggi(doc.id, offerta)
        XCTAssertEqual(annunci, [ParoleLetturaMigliore.arrivata(doc.title)])
        XCTAssertNotNil(libreria.offerte.inAttesa(doc.id))

        libreria.offerte.togli(doc.id)
        try FileManager.default.removeItem(at: cartella)
        try Data().write(to: cartella)   // al posto della cartella un file: come un disco su cui non si scrive
        var detti: [String] = []
        offerta.annunciPerProva = { detti.append($0) }
        var diversa = nuova
        diversa.content.pages[0].segments[0].role = "BODY"
        diversa.content.pages[0].segments.removeLast()
        XCTAssertFalse(offerta.arriva(diversa, righe: [], per: doc.id))
        XCTAssertEqual(detti, [ParoleLetturaMigliore.nonRiuscita(doc.title, ParoleLetturaMigliore.nonSalvata)])
    }

    /// Una lettura pronta preparata da una build che non scriveva con quali cure: usandola non si dà per aggiornata.
    func test_cure_offertaDiUnaBuildDiPrima_senzaEtichetta() async throws {
        let doc = try await libroImportato()
        var nuova = try letturaInUso(doc.id)
        nuova.content.pages[0].segments[0].role = "INDEX_ENTRY"
        XCTAssertTrue(libreria.offerte.salva(LetturaMiglioreInAttesa(creata: Date(), righe: [], lettura: nuova), per: doc.id))
        let offerta = OffertaMac(libreria: libreria)
        offerta.annunciPerProva = { _ in }
        XCTAssertNotNil(offerta.usa(doc.id, mostraEsito: false))
        libreria.service.discardPreviousReading(forDocumentId: doc.id)
        XCTAssertEqual(libreria.motivoRilettura(try XCTUnwrap(libreria.service.store.document(id: doc.id))), .cure)
    }
}
