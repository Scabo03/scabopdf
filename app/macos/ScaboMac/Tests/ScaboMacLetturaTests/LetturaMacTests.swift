//
//  LetturaMacTests.swift
//  ScaboMacLetturaTests — la libreria e la lettura dell'app Mac (giro «app unica per Mac, tappa A», 2026-11-08): l'importazione
//  del libro sintetico col percorso vero (impronta, elaborazione con la catena condivisa, registrazione) in una libreria
//  temporanea, «Libro già presente», l'apertura dalla cache e la rielaborazione quando la granularità cambia, l'identità della
//  vista col modulo, le azioni della tappa A, i rotori, il menu, le parole. Contenuti sintetici: nessun testo dei volumi.
//
import AppKit
import ScaboChain
import ScaboCore
import XCTest
@testable import ScaboMacLettura

/// Un presentatore che sceglie da sé e annota (nessuna finestra).
@MainActor
final class PresentatoreDiProva: PresentatoreImportazione {
    var sceltaDoppione: SceltaDoppione = .apriQuelloCheHai
    var doppioniChiesti = 0
    var errori: [String] = []
    var aperte: [(ArchivedDocument, LibraryReading)] = []
    var elaborazioni: [(nome: String, granularita: Int)] = []
    var fasi: [String] = []
    var quandoApre: (() -> Void)?
    /// Trattiene l'elaborazione finché non si chiama `rilascia()`: l'app resta occupata (prove della coda).
    var trattieni = false
    private var trattenuta: (() -> Void)?

    /// Le scansioni (giro «modelli e scansioni», 2026-11-18): le domande ricevute e le risposte da dare.
    var sceltePerScansioni: [(senzaTesto: Int, totale: Int, predefinito: String)] = []
    var sceltaLettore: String??
    var altriProposti: [String] = []
    var accettaAltro = true
    var elaborazioniDiScansioni = 0

    func elabora(fileURL: URL, nome: String, granularita: Int, dottrina: Bool, processore: DocumentProcessing, scansione: Bool,
                 esito: @escaping (DocumentProcessor.Outcome, String?) -> Void) {
        elaborazioni.append((nome, granularita))
        if scansione { elaborazioniDiScansioni += 1 }
        let esegui = { [weak self] in
            processore.process(fileURL: fileURL, sourceName: nome, granularityTarget: granularita, buildDoctrine: dottrina,
                               onProgress: { p in if self?.fasi.last != p.phaseLabel { self?.fasi.append(p.phaseLabel) } },
                               completion: { o in esito(o, (processore as? DocumentProcessor)?.visualResourcesMissingReason) })
        }
        if trattieni { trattenuta = esegui } else { esegui() }
    }
    func rilascia() { let t = trattenuta; trattenuta = nil; t?() }
    func scegliLettoreScansioni(nome: String, senzaTesto: Int, totale: Int, lettori: [LettoreDisponibile], predefinito: String,
                                apriPannello: @escaping () -> Void, scelta: @escaping (String?) -> Void) {
        sceltePerScansioni.append((senzaTesto, totale, predefinito))
        scelta(sceltaLettore ?? predefinito)
        if case .some(.none) = sceltaLettore { quandoApre?() }
    }
    func proponiAltroLettore(messaggio: String, altro: LettoreDisponibile, risposta: @escaping (Bool) -> Void) {
        altriProposti.append(altro.id)
        risposta(accettaAltro)
        if !accettaAltro { quandoApre?() }
    }
    func chiediLibroGiaPresente(esistente: ArchivedDocument, copie: Int, scelta: @escaping (SceltaDoppione) -> Void) {
        doppioniChiesti += 1
        scelta(sceltaDoppione)
    }
    func mostraErrore(_ messaggio: String) { errori.append(messaggio); quandoApre?() }
    var avvisiPagineNonLette: [(titolo: String, testo: String)] = []
    func avvisaPagineNonLette(titolo: String, testo: String, poi: @escaping () -> Void) {
        avvisiPagineNonLette.append((titolo, testo))
        poi()
    }
    func apriLettura(documento: ArchivedDocument, lettura: LibraryReading) { aperte.append((documento, lettura)); quandoApre?() }
}

/// Un trascinamento finto: solo la tavola degli appunti conta per la Home.
final class TrascinamentoDiProva: NSObject, NSDraggingInfo {
    let tavola: NSPasteboard
    init(_ tavola: NSPasteboard) { self.tavola = tavola }
    var draggingDestinationWindow: NSWindow? { nil }
    var draggingSourceOperationMask: NSDragOperation { .copy }
    var draggingLocation: NSPoint { .zero }
    var draggedImageLocation: NSPoint { .zero }
    var draggedImage: NSImage? { nil }
    var draggingPasteboard: NSPasteboard { tavola }
    var draggingSource: Any? { nil }
    var draggingSequenceNumber: Int { 1 }
    func slideDraggedImage(to screenPoint: NSPoint) {}
    var draggingFormation: NSDraggingFormation = .default
    var animatesToDestination = false
    var numberOfValidItemsForDrop = 0
    func enumerateDraggingItems(options enumOpts: NSDraggingItemEnumerationOptions = [], for view: NSView?, classes classArray: [AnyClass],
                                searchOptions: [NSPasteboard.ReadingOptionKey: Any] = [:],
                                using block: (NSDraggingItem, Int, UnsafeMutablePointer<ObjCBool>) -> Void) {}
    var springLoadingHighlight: NSSpringLoadingHighlight { .none }
    func resetSpringLoading() {}
}

@MainActor
final class LetturaMacTests: XCTestCase {
    private var radice: URL!
    private var libreria: LibreriaMac!
    private var importazione: ImportazioneMac!
    private var presentatore: PresentatoreDiProva!
    private var pdf: URL!

    override func setUp() async throws {
        radice = FileManager.default.temporaryDirectory.appendingPathComponent("libreria-mac-\(UUID().uuidString)", isDirectory: true)
        libreria = LibreriaMac(service: LibraryService(rootDirectory: radice, prefs: InMemoryKeyValueStore()))
        importazione = ImportazioneMac(libreria: libreria)
        presentatore = PresentatoreDiProva()
        importazione.presentatore = presentatore
        pdf = try LibroSintetico.scrivi(in: radice.deletingLastPathComponent().appendingPathComponent("Libro di prova \(UUID().uuidString).pdf"))
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: radice)
        try? FileManager.default.removeItem(at: pdf)
    }

    /// Importa (o apre) e aspetta la lettura o l'errore.
    private func aspetta(_ azione: () -> Void) async {
        let e = expectation(description: "lettura aperta")
        presentatore.quandoApre = { e.fulfill() }
        azione()
        await fulfillment(of: [e], timeout: 120)
        presentatore.quandoApre = nil
    }

    func test_importazione_percorsoVero_registrazioneECache() async throws {
        await aspetta { importazione.importa(pdf) }
        XCTAssertEqual(presentatore.errori, [])
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        XCTAssertTrue(doc.title.hasPrefix("Libro di prova"))
        XCTAssertEqual(presentatore.elaborazioni.first?.granularita, 400)
        XCTAssertEqual(presentatore.fasi.first, ProcessingWording.openingPhaseLabel)
        XCTAssertTrue(presentatore.fasi.contains("Estrazione del testo"))
        let segmenti = lettura.content.pages.flatMap { $0.segments }
        XCTAssertGreaterThanOrEqual(segmenti.count, 12, "titoli, capoversi e note del libro sintetico")
        XCTAssertTrue(segmenti.contains { $0.role == "HEADING_1" })
        let s = libreria.service
        XCTAssertTrue(s.hasArchivedSource(forDocumentId: doc.id, kind: nil))
        XCTAssertNotNil(s.store.document(id: doc.id)?.sourceSha256)
        XCTAssertNotNil(s.loadCache(forDocumentId: doc.id), "la cache nella forma dell'iPad")
        XCTAssertEqual(s.store.document(id: doc.id)?.processedSystemVersion?.hasPrefix("macOS"), true)
        XCTAssertFalse(importazione.occupato)
    }

    func test_libroGiaPresente_apreQuelloCheCe() async throws {
        await aspetta { importazione.importa(pdf) }
        let primo = try XCTUnwrap(presentatore.aperte.first?.0)
        presentatore.sceltaDoppione = .apriQuelloCheHai
        await aspetta { importazione.importa(pdf) }
        XCTAssertEqual(presentatore.doppioniChiesti, 1)
        XCTAssertEqual(presentatore.aperte.last?.0.id, primo.id, "si apre il libro che c'è già")
        XCTAssertEqual(presentatore.elaborazioni.count, 1, "nessuna seconda elaborazione")
        XCTAssertEqual(libreria.libri().count, 1)
        // «Importa come copia a parte»: un secondo libro, stessa impronta.
        presentatore.sceltaDoppione = .importaComeCopia
        await aspetta { importazione.importa(pdf) }
        XCTAssertEqual(libreria.libri().count, 2)
        XCTAssertEqual(Set(libreria.libri().compactMap(\.sourceSha256)).count, 1)
    }

    func test_apertura_dallaCache_eRielaborazioneSeCambiaLaGranularita() async throws {
        await aspetta { importazione.importa(pdf) }
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        await aspetta { importazione.apri(doc.id) }
        XCTAssertEqual(presentatore.elaborazioni.count, 1, "riaperto dalla cache, senza elaborare")
        setStoredGranularityLevel(libreria.prefs, .coarse)
        await aspetta { importazione.apri(doc.id) }
        XCTAssertEqual(presentatore.elaborazioni.count, 2, "un'altra granularità: si prepara di nuovo")
        XCTAssertEqual(presentatore.elaborazioni.last?.granularita, 900)
        XCTAssertEqual(libreria.service.loadCache(forDocumentId: doc.id)?.contentTarget, 900)
        await aspetta { importazione.apri(doc.id) }
        XCTAssertEqual(presentatore.elaborazioni.count, 2, "alla granularità nuova si riapre dalla cache")
    }

    /// Un atto AKN col percorso vero: granularità predefinita anche se le Impostazioni dicono altro (DISEGNO § 6.7), sorgente
    /// archiviata come atto, impronta, riapertura dalla cache, «Libro già presente» al secondo arrivo.
    func test_importazione_attoAkn_granularitaPredefinita_libroGiaPresente() async throws {
        // Un atto pubblico già nel repo (le fixture Normattiva della pipeline): nessun testo dei volumi.
        var repo = URL(fileURLWithPath: #filePath)
        for _ in 0..<6 { repo.deleteLastPathComponent() }
        let atto = repo.appendingPathComponent("pipeline/tests/fixtures/normattiva_calibration/legge_56_2007/legge_56_2007.xml")
        guard FileManager.default.fileExists(atPath: atto.path) else { throw XCTSkip("atto di prova assente: \(atto.path)") }
        setStoredGranularityLevel(libreria.prefs, .coarse)
        await aspetta { importazione.importa(atto) }
        XCTAssertEqual(presentatore.errori, [])
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        XCTAssertEqual(doc.sourceKind, "akn")
        XCTAssertEqual(presentatore.elaborazioni.first?.granularita, DEFAULT_GRANULARITY_TARGET, "gli atti seguono la loro struttura")
        XCTAssertFalse(lettura.content.pages.flatMap { $0.segments }.isEmpty)
        let s = libreria.service
        XCTAssertTrue(s.hasArchivedSource(forDocumentId: doc.id, kind: "akn"))
        XCTAssertNotNil(s.store.document(id: doc.id)?.sourceSha256)
        XCTAssertEqual(s.loadCache(forDocumentId: doc.id)?.contentTarget ?? DEFAULT_GRANULARITY_TARGET, DEFAULT_GRANULARITY_TARGET)
        await aspetta { importazione.apri(doc.id) }
        XCTAssertEqual(presentatore.elaborazioni.count, 1, "riaperto dalla cache, senza elaborare")
        presentatore.sceltaDoppione = .apriQuelloCheHai
        await aspetta { importazione.importa(atto) }
        XCTAssertEqual(presentatore.doppioniChiesti, 1, "lo stesso atto: «Libro già presente»")
        XCTAssertEqual(libreria.libri().count, 1)
    }

    /// «Annuncia le note a voce» cambiato nelle Impostazioni vale subito nella finestra di lettura aperta. Dal 12 novembre 2026
    /// (LAYER2 § 12.16, decisione 13) senza una scelta le note hanno il segnale, come sull'iPad: la casella è spenta, la parola
    /// d'apertura della nota non c'è e la finestra suona i segnali; accesa, la parola torna.
    func test_impostazioni_noteAVoce_valgonoSubitoNellaFinestraAperta() async throws {
        await aspetta { importazione.importa(pdf) }
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        XCTAssertNil(libreria.prefs.getItem(PreferenceKeys.noteSpokenLabels), "precondizione: nessuna scelta fatta")
        let f = FinestraLettura(documento: doc, lettura: lettura, libreria: libreria, voiceOver: false)
        let v = f.vista
        let nota = try XCTUnwrap((0..<v.conteggio).first { v.segmento($0).role == "NOTE" })
        XCTAssertFalse(v.impostazioni.noteSpokenLabels, "senza scelta i segnali delle note, come sull'iPad")
        XCTAssertNotNil(v.suonatore, "la finestra collega sempre i segnali (prima solo con l'interruttore di prova)")
        XCTAssertEqual(v.testoPronunciato(nota),
                       ReadingSpeech.intendedAccessibilityLabel(for: v.segmento(nota), restoreNoteIntro: false))
        // Il cursore arriva sulla nota: il suonatore della finestra riceve il segnale del suo regime.
        let segnaleNota = try XCTUnwrap(ReadingSpeech.noteSignal(for: v.segmento(nota)), "precondizione: una nota col regime")
        var suonati: [[AudioSignal]] = []
        let suonatoreDellaFinestra = v.suonatore
        v.suonatore = { suonati.append($0); suonatoreDellaFinestra?($0) }
        v.elemento(nota).setAccessibilityFocused(true)
        XCTAssertEqual(suonati.last?.first, segnaleNota, "sulla nota il suo segnale")
        let conSegnale = v.testoPronunciato(nota)
        let impostazioni = FinestraImpostazioni(prefs: libreria.prefs)
        XCTAssertNil(libreria.prefs.getItem(PreferenceKeys.noteSpokenLabels), "aprire le Impostazioni non scrive la scelta")
        XCTAssertEqual(impostazioni.note.state, .off, "la casella spenta")
        impostazioni.quandoCambianoLeNote = { f.aggiornaImpostazioni(voiceOver: false) }
        impostazioni.note.state = .on
        impostazioni.cambiaNote(impostazioni.note)
        XCTAssertTrue(PreferenzeLettura.noteAVoce(libreria.prefs))
        XCTAssertTrue(v.impostazioni.noteSpokenLabels)
        XCTAssertEqual(v.testoPronunciato(nota),
                       ReadingSpeech.intendedAccessibilityLabel(for: v.segmento(nota), restoreNoteIntro: true))
        XCTAssertNotEqual(v.testoPronunciato(nota), conSegnale, "con la parola d'apertura della nota")
        f.close()
    }

    /// Chi aveva già scelto non se la vede cambiare (decisione 13): la scelta sta nella chiave dell'iPad e resta com'è, accesa o
    /// spenta; solo l'assenza di una scelta vale ora «spenta».
    func test_noteAVoce_predefinitoSpento_laSceltaFattaResta() {
        let prefs = libreria.prefs
        XCTAssertNil(prefs.getItem(PreferenceKeys.noteSpokenLabels), "precondizione: nessuna scelta fatta")
        XCTAssertFalse(PreferenzeLettura.noteAVoce(prefs), "nessuna scelta: spenta, come sull'iPad")
        PreferenzeLettura.impostaNoteAVoce(prefs, true)
        XCTAssertEqual(prefs.getItem(PreferenceKeys.noteSpokenLabels), "1")
        XCTAssertTrue(PreferenzeLettura.noteAVoce(prefs), "accesa da chi l'aveva scelta: resta accesa")
        PreferenzeLettura.impostaNoteAVoce(prefs, false)
        XCTAssertFalse(PreferenzeLettura.noteAVoce(prefs), "spenta da chi l'aveva scelta: resta spenta")
        XCTAssertEqual(PreferenzeLettura.noteAVoce(prefs), getStoredNoteSpokenLabels(prefs), "la stessa lettura dell'iPad")
    }

    /// Il trascinamento nella Home: accetta solo PDF e atti, e li passa tutti (la coda li importa uno dopo l'altro).
    func test_trascinamento_soloFileImportabili_tutti() throws {
        let tavola = NSPasteboard(name: NSPasteboard.Name("scabo-prova-\(UUID().uuidString)"))
        defer { tavola.releaseGlobally() }
        let cartella = radice.deletingLastPathComponent()
        let a = cartella.appendingPathComponent("a.pdf"), b = cartella.appendingPathComponent("b.xml"), c = cartella.appendingPathComponent("c.txt")
        tavola.clearContents()
        XCTAssertTrue(tavola.writeObjects([a as NSURL, b as NSURL, c as NSURL]))
        let pila = PilaConArrivo()
        var arrivati: [URL] = []
        pila.quandoArrivano = { arrivati = $0 }
        XCTAssertEqual(pila.draggingEntered(TrascinamentoDiProva(tavola)), .copy)
        XCTAssertTrue(pila.performDragOperation(TrascinamentoDiProva(tavola)))
        XCTAssertEqual(arrivati.map(\.lastPathComponent), ["a.pdf", "b.xml"])
        tavola.clearContents()
        XCTAssertTrue(tavola.writeObjects([c as NSURL]))
        XCTAssertEqual(pila.draggingEntered(TrascinamentoDiProva(tavola)), [])
        XCTAssertFalse(pila.performDragOperation(TrascinamentoDiProva(tavola)))
    }

    /// La riapertura all'avvio: dalla cache com'è, anche a un'altra granularità, senza mai rielaborare (regola dell'iPad);
    /// senza una lettura in cache resta sulla Home.
    func test_riaperturaAllAvvio_soloDallaCache_maiRielaborare() async throws {
        await aspetta { importazione.importa(pdf) }
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        setStoredGranularityLevel(libreria.prefs, .coarse)
        XCTAssertTrue(importazione.riapriAllAvvio(doc.id))
        XCTAssertEqual(presentatore.aperte.count, 2)
        XCTAssertEqual(presentatore.elaborazioni.count, 1, "nessuna rielaborazione all'avvio")
        try FileManager.default.removeItem(at: libreria.service.cacheURLForTesting(forDocumentId: doc.id))
        XCTAssertFalse(importazione.riapriAllAvvio(doc.id))
        XCTAssertFalse(importazione.riapriAllAvvio("libro-che-non-esiste"))
        XCTAssertEqual(presentatore.elaborazioni.count, 1)
    }

    /// Senza la sorgente d'archivio, una lettura in cache a un'altra granularità si apre (come l'iPad), invece dell'errore.
    func test_senzaSorgente_cacheDiUnAltraGranularita_siApre() async throws {
        await aspetta { importazione.importa(pdf) }
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        try FileManager.default.removeItem(at: libreria.service.archivedSourceURL(forDocumentId: doc.id, kind: doc.sourceKind))
        setStoredGranularityLevel(libreria.prefs, .coarse)
        await aspetta { importazione.apri(doc.id) }
        XCTAssertEqual(presentatore.errori, [])
        XCTAssertEqual(presentatore.elaborazioni.count, 1, "senza sorgente non si rielabora")
        XCTAssertEqual(presentatore.aperte.count, 2)
        // Senza sorgente e senza cache: la frase dell'iPad.
        try FileManager.default.removeItem(at: libreria.service.cacheURLForTesting(forDocumentId: doc.id))
        await aspetta { importazione.apri(doc.id) }
        XCTAssertEqual(presentatore.errori, [LibraryWording.sourceMissing])
        await aspetta { importazione.apri("libro-che-non-esiste") }
        XCTAssertEqual(presentatore.errori.last, LibraryWording.documentNoLongerAvailable)
    }

    /// Chiudere una finestra non cancella la riapertura all'avvio di un altro libro; la finestra sostituita dallo stesso
    /// libro riaperto non la tocca; la finestra in primo piano è il libro da riaprire.
    func test_chiusura_riaperturaAllAvvio_soloDelLibroChiuso() async throws {
        await aspetta { importazione.importa(pdf) }
        let (docA, letturaA) = try XCTUnwrap(presentatore.aperte.first)
        presentatore.sceltaDoppione = .importaComeCopia
        await aspetta { importazione.importa(pdf) }
        let (docB, letturaB) = try XCTUnwrap(presentatore.aperte.last)
        XCTAssertNotEqual(docA.id, docB.id)
        let store = libreria.service.store
        let fA = FinestraLettura(documento: docA, lettura: letturaA, libreria: libreria, voiceOver: false)
        let fB = FinestraLettura(documento: docB, lettura: letturaB, libreria: libreria, voiceOver: false)
        let chiude = { (f: FinestraLettura) in f.windowWillClose(Notification(name: NSWindow.willCloseNotification, object: f.window)) }
        fA.windowDidBecomeKey(Notification(name: NSWindow.didBecomeKeyNotification, object: fA.window))
        XCTAssertEqual(store.lastOpenDocumentId, docA.id)
        fB.windowDidBecomeKey(Notification(name: NSWindow.didBecomeKeyNotification, object: fB.window))
        XCTAssertEqual(store.lastOpenDocumentId, docB.id)
        chiude(fA)
        XCTAssertEqual(store.lastOpenDocumentId, docB.id, "chiudere A non tocca B")
        fB.chiusaPerSostituzione = true
        chiude(fB)
        XCTAssertEqual(store.lastOpenDocumentId, docB.id, "la finestra sostituita non cancella la riapertura")
        let fB2 = FinestraLettura(documento: docB, lettura: letturaB, libreria: libreria, voiceOver: false)
        chiude(fB2)
        XCTAssertNil(store.lastOpenDocumentId, "chiudere il libro da riaprire torna alla Home")
    }

    /// Eliminare un libro avvisa prima chi tiene la sua finestra di lettura (l'app la chiude), poi lo toglie.
    func test_eliminazione_avvisaPrimaDiTogliere() async throws {
        await aspetta { importazione.importa(pdf) }
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        var avvisati: [String] = []
        var cerano: [Bool] = []
        libreria.quandoElimina.append { [unowned self] id in
            avvisati.append(id)
            cerano.append(self.libreria.service.store.document(id: id) != nil)
        }
        libreria.eliminaDefinitivamente(doc.id)
        XCTAssertEqual(avvisati, [doc.id])
        XCTAssertEqual(cerano, [true], "l'avviso arriva prima che il libro sparisca")
        XCTAssertNil(libreria.service.store.document(id: doc.id))
    }

    /// Mentre un'elaborazione è in corso: un altro file entra in coda e un libro da rielaborare si apre dopo, invece di
    /// cadere nel vuoto.
    func test_occupato_aperturaEImportazioneInCoda() async throws {
        await aspetta { importazione.importa(pdf) }
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        setStoredGranularityLevel(libreria.prefs, .coarse)   // la prossima apertura di `doc` rielabora
        presentatore.sceltaDoppione = .importaComeCopia
        presentatore.trattieni = true
        importazione.importa(pdf)                              // una copia a parte, trattenuta: l'app è occupata
        let attesaImpronta = expectation(description: "elaborazione trattenuta")
        for _ in 0..<200 where presentatore.elaborazioni.count < 2 { try await Task.sleep(nanoseconds: 50_000_000) }
        if presentatore.elaborazioni.count == 2 { attesaImpronta.fulfill() }
        await fulfillment(of: [attesaImpronta], timeout: 1)
        XCTAssertTrue(importazione.occupato)
        importazione.apri(doc.id)                              // da rielaborare: aspetta
        importazione.importa(pdf)                              // un altro file: in coda
        XCTAssertEqual(presentatore.elaborazioni.count, 2, "niente parte finché l'elaborazione in corso non finisce")
        let e = expectation(description: "le tre letture")
        e.expectedFulfillmentCount = 3
        presentatore.quandoApre = { e.fulfill() }
        presentatore.trattieni = false
        presentatore.rilascia()
        await fulfillment(of: [e], timeout: 180)
        presentatore.quandoApre = nil
        XCTAssertEqual(presentatore.errori, [])
        XCTAssertEqual(presentatore.elaborazioni.count, 4, "la copia, il libro riaperto a 900, l'altro file")
        XCTAssertTrue(presentatore.aperte.contains { $0.0.id == doc.id && $0.1.content.pages.count > 0 })
        XCTAssertTrue(presentatore.elaborazioni.contains { $0.granularita == 900 })
    }

    /// Il diario delle richieste è spento finché non lo si accende (solo per le prove: `--diario`, i banchi).
    func test_diario_spentoSenzaRichiesta() {
        let v = VistaLettura(segmenti: [], impostazioni: ReadingSpeechSettings())
        XCTAssertFalse(v.diario.attivo)
        v.diario.registra(0, "prova")
        XCTAssertTrue(v.diario.voci.isEmpty)
    }

    /// Dopo una rielaborazione con la posizione ritrovata solo per pagina la finestra lo dice, con le parole dell'iPad.
    func test_posizioneApprossimata_annuncioConLeParoleDelliPad() async throws {
        await aspetta { importazione.importa(pdf) }
        var (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        XCTAssertNil(FinestraLettura(documento: doc, lettura: lettura, libreria: libreria, voiceOver: false).annuncioPosizione)
        doc.readingPositionIsApproximate = true
        let f = FinestraLettura(documento: doc, lettura: lettura, libreria: libreria, voiceOver: false)
        XCTAssertEqual(f.annuncioPosizione, LibraryWording.approximatePositionAnnouncement(isAkn: false))
    }

    func test_fileNonImportabile_prosa() async {
        let altro = radice.deletingLastPathComponent().appendingPathComponent("nota-\(UUID().uuidString).txt")
        try? Data("prova".utf8).write(to: altro)
        defer { try? FileManager.default.removeItem(at: altro) }
        await aspetta { importazione.importa(altro) }
        XCTAssertEqual(presentatore.errori, [LibraryWording.unreadablePickedFile])
    }

    func test_eliminazioneDefinitiva() async throws {
        await aspetta { importazione.importa(pdf) }
        let doc = try XCTUnwrap(presentatore.aperte.first?.0)
        libreria.eliminaDefinitivamente(doc.id)
        XCTAssertTrue(libreria.libri().isEmpty)
        XCTAssertFalse(libreria.service.hasCache(forDocumentId: doc.id))
        XCTAssertFalse(libreria.service.hasArchivedSource(forDocumentId: doc.id, kind: nil))
    }

    func test_finestraDiLettura_vistaUgualeAlModulo_azioniDellaTappaA_posizione() async throws {
        await aspetta { importazione.importa(pdf) }
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        let f = FinestraLettura(documento: doc, lettura: lettura, libreria: libreria, voiceOver: false)
        let v = f.vista
        // Dal 12 novembre 2026 (decisione 13) i segnali delle note per impostazione predefinita, come sull'iPad (DISEGNO § 4.2).
        XCTAssertFalse(v.impostazioni.noteSpokenLabels)
        XCTAssertFalse(v.impostazioni.elementToolsAvailable)
        // Dal 12 novembre 2026 (giro «ScaboPDF per Mac su TestFlight») i titoli hanno il ruolo d'intestazione (`ElementoLettura`;
        // una forma sola dal 18 novembre): la vista è uguale al modulo con l'eccezione dichiarata dei titoli, e solo con quella.
        let grezza = v.descrizioneDallaVista(libro: "prova", layout: .continuousReading)
        let (dallaVista, eccezione) = EccezioneTitoli.applica(grezza, segmenti: v.modello.segments)
        let delModulo = v.descrizioneDelModulo(libro: "prova", layout: .continuousReading)
        XCTAssertTrue(eccezione.tuttiESoliITitoli, "\(eccezione)")
        XCTAssertEqual(eccezione.riportati, 6, "i sei titoli del libro sintetico")
        XCTAssertFalse(ReadingDescriptionComparison.compare(delModulo, grezza).identical, "senza l'eccezione i titoli differiscono")
        XCTAssertTrue(ReadingDescriptionComparison.compare(delModulo, dallaVista).identical)
        XCTAssertEqual(try dallaVista.encoded(), try delModulo.encoded(), "stessi byte con l'eccezione dei titoli")
        // E con «Annuncia le note a voce» accesa (prima del 12 novembre era il predefinito): la vista resta uguale al modulo.
        PreferenzeLettura.impostaNoteAVoce(libreria.prefs, true)
        f.aggiornaImpostazioni(voiceOver: false)
        XCTAssertTrue(v.impostazioni.noteSpokenLabels)
        let (dallaVistaVoce, eccezioneVoce) = EccezioneTitoli.applica(v.descrizioneDallaVista(libro: "prova", layout: .continuousReading),
                                                                     segmenti: v.modello.segments)
        let delModuloVoce = v.descrizioneDelModulo(libro: "prova", layout: .continuousReading)
        XCTAssertTrue(eccezioneVoce.tuttiESoliITitoli)
        XCTAssertEqual(try dallaVistaVoce.encoded(), try delModuloVoce.encoded(), "stessi byte anche con le note a voce")
        XCTAssertNotEqual(try dallaVistaVoce.encoded(), try dallaVista.encoded(), "le due impostazioni sono due letture diverse")
        PreferenzeLettura.impostaNoteAVoce(libreria.prefs, false)
        f.aggiornaImpostazioni(voiceOver: false)
        // Nessuna azione delle tappe successive («Estrai come immagine» c'è dalla build 16, e solo sulle risorse visive: qui non ce ne sono).
        let nomi = Set(dallaVista.elements.flatMap(\.actions))
        XCTAssertTrue(nomi.isDisjoint(with: ["Strumenti elemento", "Aggiungi segnalibro", "Estrai come immagine", "Leggi la tabella"]), "\(nomi)")
        // La posizione: il fuoco su un elemento si registra con la sua ancora.
        v.riceviFuoco(3, origine: .tastiera)
        XCTAssertEqual(libreria.service.store.document(id: doc.id)?.readingPosition, 3)
        XCTAssertNotNil(libreria.service.store.document(id: doc.id)?.readingAnchor)
        // Riaperta, la finestra parte da lì.
        let g = FinestraLettura(documento: try XCTUnwrap(libreria.service.store.document(id: doc.id)), lettura: lettura,
                                libreria: libreria, voiceOver: false)
        XCTAssertEqual(g.vista.fuoco, 3)
        // Descrivendosi, la vista non sposta la posizione.
        _ = g.vista.descrizioneDallaVista(libro: "prova", layout: .continuousReading)
        XCTAssertEqual(libreria.service.store.document(id: doc.id)?.readingPosition, 3)
        XCTAssertEqual(g.vista.fuoco, 3)
    }

    func test_comandi_saltoNotaTitoliRotori() async throws {
        await aspetta { importazione.importa(pdf) }
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        let v = FinestraLettura(documento: doc, lettura: lettura, libreria: libreria, voiceOver: false).vista
        let rotori = v.rotori().compactMap { v.rotoreDelModulo($0)?.code }
        XCTAssertEqual(rotori, v.modello.installedRotors(searchActive: false).map(\.code))
        XCTAssertTrue(rotori.contains("titoli"))
        v.impostaFuocoIniziale(0)
        XCTAssertTrue(v.titolo(avanti: true))
        let t = try XCTUnwrap(v.fuoco)
        XCTAssertTrue(ReadingSpeech.isHeadingRole(v.segmento(t).role))
        // ⌘J sul titolo, dove non c'è nulla da raggiungere: la frase del modulo, e la lettura non si muove.
        XCTAssertNil(v.modello.noteCallJumpTarget(from: t))
        XCTAssertFalse(v.saltaNotaRichiamo())
        XCTAssertEqual(v.annunci.last, ReadingSpeech.noNoteOrCallToReach)
        XCTAssertEqual(v.fuoco, t)
        // Il capoverso che richiama una nota (il libro sintetico ha un apice vero): ⌘J va alla nota e torna al richiamo.
        let richiamo = try XCTUnwrap((0..<v.conteggio).first { i in v.azioni(i).contains { if case .goToNote = $0 { return true }; return false } })
        v.impostaFuocoIniziale(richiamo)
        XCTAssertTrue(v.saltaNotaRichiamo())
        let nota = try XCTUnwrap(v.fuoco)
        XCTAssertEqual(v.segmento(nota).role, "NOTE")
        XCTAssertTrue(v.azioni(nota).contains(.goToCall(target: richiamo)))
        XCTAssertTrue(v.saltaNotaRichiamo())
        XCTAssertEqual(v.fuoco, richiamo)
    }

    /// Le scorciatoie del menu «Lettura» nello stato di VoiceOver acceso (giro «comandi da tastiera e VoiceOver sul Mac»,
    /// 2026-11-11): la voce non ha bersaglio fisso e va al controllore della finestra in primo piano qualunque sia il primo
    /// risponditore (la vista, la vista a scorrimento, la finestra: VoiceOver sposta il fuoco della tastiera col suo cursore), è
    /// sempre attiva, e agisce sull'elemento dove il cursore di VoiceOver è arrivato (VoiceOver gli dà il fuoco a ogni passo,
    /// diario T2). Smentisce l'ipotesi «con VoiceOver la vista non è il primo risponditore e la validazione spegne i comandi».
    func test_menuLettura_qualunquePrimoRisponditore_agisceSullElementoDelCursore() async throws {
        await aspetta { importazione.importa(pdf) }
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        let f = FinestraLettura(documento: doc, lettura: lettura, libreria: libreria, voiceOver: true)
        let v = f.vista, w = try XCTUnwrap(f.window)
        let barra = MenuPrincipale.barra(comandi: ComandiFinti())
        let menu = try XCTUnwrap(barra.items.first { $0.submenu?.title == Parole.menuLettura }?.submenu)
        let conScorciatoia = menu.items.filter { !$0.isSeparatorItem && !$0.keyEquivalent.isEmpty }
        XCTAssertEqual(conScorciatoia.count, 3, "⌘J, ⌥⌘↓, ⌥⌘↑")
        for primo in [v as NSResponder, f.scorrimento as NSResponder, nil] {
            w.makeFirstResponder(primo)
            var catena: [NSResponder] = []
            var r: NSResponder? = w.firstResponder
            while let x = r { catena.append(x); r = x.nextResponder }
            XCTAssertTrue(catena.contains(w), "la finestra è nella catena d'azione")
            XCTAssertTrue(w.delegate === f, "dopo la finestra, il suo delegato: il controllore che esegue i comandi")
            for voce in conScorciatoia { XCTAssertNil(voce.target); XCTAssertTrue(f.validateMenuItem(voce), "\(voce.title) attiva") }
        }
        // Il cursore di VoiceOver arriva sul capoverso che richiama una nota e gli dà il fuoco: ⌘J va alla sua nota.
        let richiamo = try XCTUnwrap((0..<v.conteggio).first { v.segmento($0).role != "NOTE" && !v.indiciCollegati($0).isEmpty })
        v.elemento(richiamo).setAccessibilityFocused(true)
        f.saltaNotaRichiamo(nil)
        XCTAssertEqual(v.fuoco, v.indiciCollegati(richiamo).first)
        // Sul primo titolo: ⌥⌘↓ va al titolo seguente di quello dove sta il cursore.
        let titolo = try XCTUnwrap(v.modello.nextHeadingIndex(from: -1, level: nil, forward: true))
        v.elemento(titolo).setAccessibilityFocused(true)
        f.titoloSuccessivo(nil)
        XCTAssertEqual(v.fuoco, v.modello.nextHeadingIndex(from: titolo, level: nil, forward: true))
    }

    /// Le risorse visive sul Mac (decisione 56): la tabella è un elemento solo, il menu e le azioni la aprono, il foglio dice le sue righe e
    /// alla chiusura si torna sull'elemento; le voci del menu sono attive solo dove servono.
    func test_risorsaVisiva_siLeggeDalMenuEDallAzione_eSiTornaLi() async throws {
        await aspetta { importazione.importa(pdf) }
        let (doc, lettura) = try XCTUnwrap(presentatore.aperte.first)
        var segmenti = lettura.content.pages.flatMap(\.segments)
        func risorsa(_ id: String, _ tipo: VisualResourceKind, _ testo: String, _ righe: [[String]]?) -> ContentSegment {
            ContentSegment(id: id, role: VISUAL_RESOURCE_ROLE, text: testo, lengthCategory: "", acousticIntro: "", memoryRefresh: "", sourcePage: 1,
                           visualResource: VisualResourcePayload(kind: tipo, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 0,
                                                                 content: righe.map { VisualResourceContent(rows: $0) }))
        }
        segmenti.insert(risorsa("vr_p0_0", .table, "Tabella: Il raccolto per stagione", [["Stagione", "Raccolto"], ["Primavera", "Grano"]]), at: 2)
        segmenti.insert(risorsa("vr_p0_1", .figure, "Figura", nil), at: 4)
        let conRisorse = LibraryReading(content: PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segmenti)], totalSegments: segmenti.count),
                                        pageMap: lettura.pageMap, doctrineContent: nil, quickConsultTree: nil)
        let f = FinestraLettura(documento: doc, lettura: conRisorse, libreria: libreria, voiceOver: false)
        let v = f.vista, w = try XCTUnwrap(f.window)
        w.makeKeyAndOrderFront(nil)
        defer { w.orderOut(nil) }
        XCTAssertEqual(v.elemento(2).accessibilityValue() as? String, "Tabella: Il raccolto per stagione")
        XCTAssertEqual(v.elemento(2).accessibilityLabel(), "pagina 1 del file originale, 1 di 2")
        XCTAssertEqual(v.azioni(2).map(\.name).prefix(2), ["Leggi la tabella", "Estrai come immagine"])
        XCTAssertEqual(v.azioni(4).map(\.name).first, "Estrai come immagine")
        func voce(_ s: Selector) -> NSMenuItem { NSMenuItem(title: "", action: s, keyEquivalent: "") }
        let leggi = voce(#selector(FinestraLettura.leggiRisorsa(_:))), estrai = voce(#selector(FinestraLettura.estraiRisorsa(_:)))
        v.impostaFuocoIniziale(1)
        XCTAssertFalse(f.validateMenuItem(leggi)); XCTAssertFalse(f.validateMenuItem(estrai))
        XCTAssertFalse(v.eseguiInLettura(v.letturaRisorsa), "su un paragrafo non fa niente")
        v.impostaFuocoIniziale(4)
        XCTAssertFalse(f.validateMenuItem(leggi), "una figura senza scritte non ha niente da leggere"); XCTAssertTrue(f.validateMenuItem(estrai))
        v.impostaFuocoIniziale(2)
        XCTAssertTrue(f.validateMenuItem(leggi)); XCTAssertTrue(f.validateMenuItem(estrai))
        XCTAssertEqual(leggi.title, "Leggi la tabella")

        f.leggiRisorsa(nil)
        let foglio = try XCTUnwrap(f.foglioRisorsa)
        XCTAssertEqual(foglio.righe, ["Stagione, Raccolto", "Primavera, Grano"])
        XCTAssertEqual(foglio.window?.title, "Tabella")
        XCTAssertTrue(w.attachedSheet === foglio.window)
        // La pagina di prova non ha una tabella da dividere: dopo l'attesa si leggono le righe.
        for _ in 0..<1500 where foglio.modo == .preparo { try await Task.sleep(for: .milliseconds(20)) }
        XCTAssertEqual(foglio.elenco.numberOfRows, 2)
        let cella = foglio.tableView(foglio.elenco, viewFor: nil, row: 1) as? NSTableCellView
        XCTAssertEqual(cella?.textField?.stringValue, "Primavera, Grano")
        XCTAssertEqual(foglio.elenco.accessibilityLabel(), "Tabella")
        f.leggiRisorsa(nil)
        XCTAssertTrue(f.foglioRisorsa === foglio, "col foglio aperto non se ne apre un altro")
        foglio.chiudi(nil)
        let chiuso = expectation(description: "foglio chiuso")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { chiuso.fulfill() }
        await fulfillment(of: [chiuso], timeout: 10)
        XCTAssertNil(f.foglioRisorsa)
        XCTAssertNil(w.attachedSheet)
        XCTAssertEqual(v.fuoco, 2)
    }

    /// La tabella cella per cella (giro 6): una tabella del sistema col nome delle colonne; prima si dice quanto fidarsi; con «Riga per riga» si torna
    /// alle righe, e senza celle si resta lì.
    func test_foglioRisorsa_cellaPerCella() async throws {
        let righe = [["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", ""]]
        let risorsa = VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 0,
                                            content: VisualResourceContent(rows: righe.map { $0.filter { !$0.isEmpty } }))
        let celle = righe.enumerated().flatMap { r, riga in riga.enumerated().map { TableGrid.Cell(row: r, rowCount: 1, column: $0.offset, columnCount: 1, text: $0.element) } }
        func foglio(_ esito: TableGridReader.Outcome) async throws -> FoglioRisorsa {
            let f = FoglioRisorsa(risorsa: risorsa, testo: "Tabella: Il raccolto", prefs: libreria.prefs, celle: { esito })
            XCTAssertEqual(f.modo, .preparo)
            XCTAssertEqual(f.avviso.stringValue, VisualResourceReading.preparingCells)
            f.prepara()
            for _ in 0..<100 where f.modo == .preparo { try await Task.sleep(for: .milliseconds(20)) }
            return f
        }
        func griglia(_ dubbi: Set<TableGridDoubt>) -> TableGrid { TableGrid(rows: 3, columns: 2, cells: celle, headerRows: 1, namesRows: true, above: [], below: [], doubts: dubbi) }
        let f = try await foglio(.grid(griglia([])))
        XCTAssertEqual(f.modo, .celle)
        XCTAssertEqual(f.tabella.tableColumns.map(\.title), ["Stagione", "Raccolto"])
        XCTAssertEqual(f.tabella.numberOfRows, 2, "la riga delle intestazioni sta nei nomi delle colonne")
        func cella(_ r: Int, _ c: Int) -> NSTextField? { (f.tableView(f.tabella, viewFor: f.tabella.tableColumns[c], row: r) as? NSTableCellView)?.textField }
        XCTAssertEqual([cella(0, 0)?.stringValue, cella(0, 1)?.stringValue, cella(1, 1)?.stringValue], ["Primavera", "Grano", ""])
        XCTAssertEqual(cella(1, 1)?.accessibilityLabel(), "vuota")
        XCTAssertTrue(f.avviso.stringValue.contains("può sbagliare lo stesso"))
        XCTAssertEqual(f.cambia.title, "Riga per riga")
        f.cambiaModo(nil)
        XCTAssertEqual(f.modo, .righe)
        XCTAssertEqual(f.elenco.numberOfRows, 3)
        XCTAssertEqual(f.cambia.title, "Cella per cella")
        let incerto = try await foglio(.grid(griglia([.looseWord])))
        XCTAssertTrue(incerto.avviso.stringValue.contains("Attenzione"))
        let senza = try await foglio(.noGrid)
        XCTAssertEqual(senza.modo, .righe)
        XCTAssertEqual(senza.avviso.stringValue, VisualResourceReading.noCells)
        XCTAssertTrue(senza.cambia.isHidden)
        // Chi ha già scelto le righe ci resta quando arriva la risposta: cambiano solo l'avviso e il comando.
        for (esito, avviso, nascosto) in [(TableGridReader.Outcome.grid(griglia([])), "", false), (.late, VisualResourceReading.lateCells, true)] {
            let g = FoglioRisorsa(risorsa: risorsa, testo: "Tabella: Il raccolto", prefs: libreria.prefs, celle: { try? await Task.sleep(for: .milliseconds(200)); return esito })
            g.prepara()
            g.cambiaModo(nil)
            XCTAssertEqual(g.modo, .righe)
            g.elenco.selectRowIndexes([1], byExtendingSelection: false)
            try await Task.sleep(for: .milliseconds(600))
            XCTAssertEqual(g.modo, .righe)
            XCTAssertEqual(g.elenco.selectedRow, 1, "il punto di chi legge non si sposta")
            XCTAssertEqual(g.avviso.stringValue, avviso)
            XCTAssertEqual(g.cambia.isHidden, nascosto)
        }
    }

    /// I segni che una voce non sa dire (decisione 60): a vista restano segni, a voce hanno un nome, e un filtro li trova in tutte e due le forme.
    func test_segni_siVedonoStampati_eSiSentonoPerNome() throws {
        func seg(_ id: String, _ ruolo: String, _ testo: String) -> ContentSegment { ContentSegment(id: id, role: ruolo, text: testo, lengthCategory: "", acousticIntro: "") }
        let v = VistaLettura(segmenti: [seg("a", "HEADING_1", "Il valore di β"), seg("b", "BODY", "Il mulino rende −5% se β ≤ 1."), seg("c", "BODY", "Il mulino è chiuso.")],
                             impostazioni: ReadingSpeechSettings(elementToolsAvailable: false))
        XCTAssertEqual(v.elemento(1).accessibilityValue() as? String, "Il mulino rende meno 5% se beta minore o uguale a 1.")
        XCTAssertEqual(v.testoScritto(1), "Il mulino rende −5% se β ≤ 1.", "ciò che si disegna")
        XCTAssertEqual(v.elemento(0).accessibilityLabel(), "Il valore di beta")
        XCTAssertEqual(v.testoPronunciato(2), v.testoScritto(2))
        for filtro in ["beta", "β"] { XCTAssertEqual(v.prossimo(nel: .headings, da: nil, avanti: true, filtro: filtro), 0, filtro) }
        XCTAssertEqual(v.ricercaGenerica(["AXSearchKey": "AXHeadingSearchKey", "AXSearchText": "β", "AXResultsLimit": 5], da: -1)?.map(\.indice), [0])
        XCTAssertNil(v.prossimo(nel: .headings, da: nil, avanti: true, filtro: "gamma"))
        XCTAssertEqual(try v.descrizioneDelModulo(libro: "p", layout: .continuousReading).encoded(),
                       try EccezioneTitoli.applica(v.descrizioneDallaVista(libro: "p", layout: .continuousReading), segmenti: v.modello.segments).0.encoded())
    }

    func test_foglioRisorsa_iSegniSiSentonoPerNome() {
        let risorsa = VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [0, 0, 1, 1], containedElements: 0,
                                            content: VisualResourceContent(rows: [["Argentina", "●"], ["Belgio", "sì"]]))
        func campo(_ f: FoglioRisorsa, _ r: Int) -> NSTextField? { (f.tableView(f.elenco, viewFor: nil, row: r) as? NSTableCellView)?.textField }
        let f = FoglioRisorsa(risorsa: risorsa, testo: "Tabella: Il valore di β", prefs: libreria.prefs, lingua: "en")
        XCTAssertEqual(campo(f, 0)?.stringValue, "Argentina, ●")
        XCTAssertEqual(campo(f, 0)?.accessibilityValue() as? String, "Argentina, filled circle")
        XCTAssertEqual(campo(f, 0)?.cell?.accessibilityValue() as? String, "Argentina, filled circle", "VoiceOver interroga la cella")
        XCTAssertEqual(campo(f, 1)?.accessibilityValue() as? String, "Belgio, sì")
    }

    /// Il messaggio dopo il cambio di lettura conta anche le annotazioni senza ancora: prima diceva che erano tutte al loro posto.
    func test_esitoDellaLetturaMigliore_contaAncheQuelleSenzaAncora() {
        var r = ReanchorReport()
        r.bookmarksRelocated = 2; r.bookmarksWithoutAnchor = 1
        r.underlinesRelocated = 3; r.underlinesOrphaned = 1; r.underlinesWithoutAnchor = 1
        let t = ParoleLetturaMigliore.esito(r, segnalibri: 3, sottolineature: 5)
        XCTAssertTrue(t.contains("Segnalibri al loro posto: 2 su 3."), t)
        XCTAssertTrue(t.contains("Sottolineature al loro posto: 3 su 5. 2 non sono state ritrovate"), t)
        r = ReanchorReport(); r.bookmarksRelocated = 1; r.underlinesRelocated = 1
        let tutte = ParoleLetturaMigliore.esito(r, segnalibri: 1, sottolineature: 1)
        XCTAssertTrue(tutte.contains("Tutti i segnalibri sono al loro posto (1)."), tutte)
        XCTAssertTrue(tutte.contains("Tutte le sottolineature sono al loro posto (1)."), tutte)
    }

    func test_menu_vociEScorciatoie_senzaTastoVO() {
        let barra = MenuPrincipale.barra(comandi: ComandiFinti())
        let titoli = barra.items.compactMap { $0.submenu?.title }
        // Dal giro «tutorial guidato con voce» (decisione 47) anche il menu «Aiuto», con la guida.
        XCTAssertEqual(titoli, [Parole.nomeApp, Parole.menuArchivio, Parole.menuLibro, Parole.menuLettura, Parole.menuFinestra,
                                Parole.menuAiuto])
        let lettura = try! XCTUnwrap(barra.items.first { $0.submenu?.title == Parole.menuLettura }?.submenu)
        let voci = lettura.items.filter { !$0.isSeparatorItem }
        XCTAssertEqual(voci.map(\.title), MenuPrincipale.vociLettura.map(\.titolo))
        XCTAssertFalse(lettura.items.contains(where: \.isAlternate), "nessuna voce alternativa: da fuori sarebbe una voce in più")
        XCTAssertEqual(voci.first?.keyEquivalent, "j")
        // I nomi dei comandi dell'iPad e dell'azione del modulo: le stesse parole sui due prodotti.
        XCTAssertEqual(voci.map(\.title), [ReadingCommandsWording.noteJump, ReadingCommandsWording.nextHeading,
                                            ReadingCommandsWording.previousHeading, ReadingAction.readVisualResource(.table).name,
                                            ReadingAction.extractVisualResource.name, ReadingAction.skipVisualResource(target: 0).name,
                                            ReadingAction.skipBibliography(target: 0).name])
        for m in barra.items.compactMap(\.submenu) {
            for i in m.items where !i.isSeparatorItem {
                XCTAssertFalse(i.keyEquivalentModifierMask.contains([.control, .option]), "nessun tasto VO: \(i.title)")
            }
        }
    }

    func test_parole_senzaGergo() {
        let gergo = ["xpc", "json", "cache", "sandbox", "token", "debug", "pipeline", "plugin", "rotor", "segment"]
        for f in Parole.tutteLeFrasiFisse + ReadingSettingsWording.granularityLevels.map(\.1) {
            for g in gergo { XCTAssertFalse(f.lowercased().contains(g), "«\(f)» contiene «\(g)»") }
        }
    }
}

final class ComandiFinti: NSObject, ComandiApp {
    func importaDocumento(_ sender: Any?) {}
    func mostraHome(_ sender: Any?) {}
    func mostraModelliEOfficina(_ sender: Any?) {}
    func mostraImpostazioni(_ sender: Any?) {}
    func mostraDiagnostica(_ sender: Any?) {}
}
