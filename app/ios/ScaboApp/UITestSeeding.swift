//
//  UITestSeeding.swift
//  ScaboApp
//
//  Semi per gli UI-test, SOLO in DEBUG (assenti da Release/TestFlight). `-uiTestSeedReprocess` crea un
//  libro sintetico (PDF generato qui, testo neutro, nessun volume) etichettato come elaborato da una
//  build vecchia, con un segnalibro creato prima delle ancore: è il caso che l'offerta di
//  rielaborazione deve trattare (il segnalibro senza ancora diventa «da ricollocare», dichiarato).
//  `-uiTestSeedDuplicateImport` crea lo stesso libro sintetico già in libreria (con impronta, cache e
//  un segnalibro) e lascia in `tmp` una copia identica del suo PDF: la Home la «importa» al primo
//  apparire, così il test UI percorre la schermata «Libro già presente» (DuplicateImport.swift).
//  `-uiTestSeedVisualResource` crea un libro con una tabella già riconosciuta come risorsa visiva (giro 2026-10-12);
//  `-uiTestSeedVisualResourceInside` crea lo stesso libro col testo della tabella dentro la risorsa (decisione 56);
//  `-uiTestSeedVisualResourceControl` crea lo stesso libro SENZA l'elemento «risorsa visiva» (stesso titolo, stessi
//  paragrafi): il termine di paragone dell'audit di accessibilità.
//  Letture dal Mac (giro «costruzione della linea Mac», 2026-10-16): `-uiTestSeedMacReading` crea il libro sintetico in
//  libreria (impronta, cache, un segnalibro con tag, una sottolineatura) e nella cartella delle letture arrivate un
//  pacchetto per lui (un paragrafo in più, un segnalibro con un tag nuovo e una sottolineatura sovrapposta in arrivo);
//  `-uiTestSeedMacReadingTwoCopies` due copie dello stesso libro; `-uiTestSeedMacReadingMissingBook` un pacchetto di un
//  libro che non c'è; `-uiTestSeedMacReadingDamaged` un file danneggiato; `-uiTestSeedMacReadingNewer` una forma del
//  file più recente. Pacchetti costruiti qui con testo neutro: nessun volume.
//  I tre tipi di libro davanti all'offerta (giro «pulizia e rifinitura finale del capitolo note», 2026-10-17):
//  `-uiTestSeedReprocessKinds` crea un PDF elaborato dall'iPad con una build vecchia (riceve l'offerta), una lettura
//  arrivata dal Mac al livello di cure di questa catena (non la riceve: la rifà il Mac aggiornato) e un testo normativo
//  AKN sintetico importato prima dei pezzi nuovi delle note (la riceve e si rielabora con la catena dei testi normativi).
//  L'ordine di lettura delle schermate con le schede (giro «accessibilità e completamento», 2026-10-18):
//  `-uiTestSeedHomeOrder` crea tre libri fra i recenti e due workspace (il primo con una cartella), nomi inventati.
//  La tastiera (stesso giro): `-uiTestSeedKeyboardBooks` crea due libri già elaborati (cache) con titoli, un richiamo e la
//  sua nota lunga letta a fine sezione col richiamo alla memoria, lontana dal richiamo; il primo si riapre sulla nota.
//  Testo inventato.
//  Chi legge scorrendo col dito (giro «verifiche e rifiniture», 22 dicembre 2026): `-uiTestSeedPagedBook` crea un libro già elaborato di
//  120 pagine; ogni paragrafo comincia dicendo la sua pagina, così si vede se il numero in alto e il punto di lettura seguono lo
//  scorrimento, la chiusura e la rotazione dello schermo. Testo inventato e meccanico.
//  Le due voci (giro «la voce nei documenti inglesi e le note personali», 1 gennaio 2027): `-uiTestSeedEnglishBook` crea un libro in inglese già
//  elaborato, con due titoli, una tabella e una nota: le parole dell'app in mezzo a quelle del libro. Testo inventato.
//

#if DEBUG
import UIKit
import ScaboChain
import ScaboCore

enum UITestSeeding {
    /// Il file che la Home «importa» nel seme del libro già presente.
    static let duplicateImportFileURL = FileManager.default.temporaryDirectory
        .appendingPathComponent("Libro di prova.pdf")   // stesso nome del libro: la copia prende lo stesso titolo

    /// Gli argomenti dei semi delle letture dal Mac (anche per SceneDelegate).
    static let macReadingSeeds = ["-uiTestSeedMacReading", "-uiTestSeedMacReadingTwoCopies", "-uiTestSeedMacReadingMissingBook",
                                  "-uiTestSeedMacReadingDamaged", "-uiTestSeedMacReadingNewer", "-uiTestSeedMacReadingOutside"]
    /// Dove il seme «fuori» lascia il pacchetto: fuori dall'app, perché il test lo consegni attraverso il sistema
    /// (`XCUIApplication.open`, lo stesso percorso di «Apri con» e di AirDrop: `scene(_:openURLContexts:)`).
    static let outsidePackagePath = "/tmp/ScaboPDF-prova-dal-Mac.scabolettura"

    static func applyIfRequested() {
        let args = CommandLine.arguments
        // Con qualunque seme, la granularità predefinita: un GranularityUITests interrotto a metà non la lascia cambiata ai test
        // che seguono, che rielaborerebbero le loro cache a 400 (rilievo minore della revisione del giro «prove rifatte e
        // granularità», 2026-11-10; prima solo il seme della tastiera la riportava).
        if args.contains(where: { $0.hasPrefix("-uiTestSeed") }) {
            setStoredGranularityLevel(LibraryService.shared.prefs, DEFAULT_GRANULARITY_LEVEL)
            // E la dimensione del testo di partenza: il seme dei paragrafi lunghi la porta al massimo, e la preferenza restava ai test
            // che seguono nella stessa suite (giro del 19 dicembre 2026: la prova delle risorse visive, dopo quella del testo in
            // orizzontale, trovava col testo al massimo un rilievo dell'audit sulla didascalia; da sola passava). Il seme che vuole
            // un'altra dimensione la imposta dopo.
            setStoredReadingTextSizeOffset(LibraryService.shared.prefs, 0)
        }
        if args.contains("-uiTestSeedMacReadingTwoCopies") { seedMacReading(.twoCopies); return }
        if args.contains("-uiTestSeedMacReadingMissingBook") { seedMacReading(.missingBook); return }
        if args.contains("-uiTestSeedMacReadingDamaged") { seedMacReading(.damaged); return }
        if args.contains("-uiTestSeedMacReadingNewer") { seedMacReading(.newer); return }
        if args.contains("-uiTestSeedMacReadingOutside") { seedMacReading(.outside); return }
        if args.contains("-uiTestSeedMacReading") { seedMacReading(.one); return }
        if args.contains("-uiTestSeedDuplicateImport") { seedDuplicateImport(); return }
        if args.contains("-uiTestSeedVisualResourceControl") { seedVisualResource(withResource: false); return }
        if args.contains("-uiTestSeedVisualResourceInside") { seedVisualResource(withResource: true, inside: true); return }
        if args.contains("-uiTestSeedVisualResource") { seedVisualResource(withResource: true); return }
        if args.contains("-uiTestSeedReprocessKinds") { seedReprocessKinds(); return }
        if args.contains("-uiTestSeedHomeOrder") { seedHomeOrder(); return }
        if args.contains("-uiTestSeedKeyboardBooks") { seedKeyboardBooks(); return }
        if args.contains("-uiTestSeedLongParagraphs") { seedLongParagraphs(); return }
        if args.contains("-uiTestSeedPagedBook") { seedPagedBook(); return }
        if args.contains("-uiTestSeedEnglishBook") { seedEnglishBook(); return }
        guard args.contains("-uiTestSeedReprocess") else { return }
        let service = LibraryService.shared
        // Libreria pulita per un test deterministico.
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let doc = service.store.addDocument(title: "Libro di prova", sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdf().write(to: url)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: "40")
        let tag = service.store.tags().first { $0.name == "Importante" } ?? service.store.createTag(name: "Importante")
        service.store.addBookmark(documentId: doc.id, anchorSegmentId: "node_3", orderIndexHint: 3,
                                  name: "Segnalibro di prova", preview: "Segnalibro di prova", originalPage: 2,
                                  tagIds: tag.map { [$0.id] } ?? [])
        service.store.recordOpened(id: doc.id)
    }

    /// L'ordine di lettura delle schermate con le schede (giro «accessibilità e completamento», 2026-10-18): una libreria
    /// con tre libri fra i recenti (elaborati da QUESTA build: nessuna riga d'offerta) e due workspace, il primo con una
    /// cartella e un libro collocato. Titoli e nomi inventati, nessun volume.
    private static func seedHomeOrder() {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        for ws in service.store.state.workspaces { service.store.deleteWorkspace(id: ws.id) }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdf().write(to: url)
        var docs: [ArchivedDocument] = []
        for name in ["Libro di prova uno", "Libro di prova due", "Libro di prova tre"] {
            let doc = service.store.addDocument(title: name, sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
            try? service.storePDF(from: url, forDocumentId: doc.id)
            service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
            service.store.recordOpened(id: doc.id)
            docs.append(doc)
        }
        // Con `-uiTestPersonalNote` il primo libro, quello collocato nella cartella, ha una nota personale.
        if CommandLine.arguments.contains("-uiTestPersonalNote") { service.store.setPersonalNote(id: docs[0].id, "Da rileggere prima dell'estate") }
        let tag = service.store.tags().first { $0.name == "Importante" } ?? service.store.createTag(name: "Importante")
        service.store.addBookmark(documentId: docs[0].id, anchorSegmentId: "node_1", orderIndexHint: 1,
                                  name: "Segnalibro di prova", preview: "Segnalibro di prova", originalPage: 1,
                                  tagIds: tag.map { [$0.id] } ?? [])
        let first = service.store.createWorkspace(name: "Workspace di prova A")
        if let folder = service.store.createFolder(inWorkspace: first.id, name: "Cartella di prova") {
            service.store.addCollocation(documentId: docs[0].id, to: .folder(workspace: first.id, folder: folder.id))
        }
        service.store.createWorkspace(name: "Workspace di prova B")
    }

    /// Due libri per i test di tastiera e dello split: titoli di due livelli, un richiamo («ponte 1») e la sua nota lunga
    /// differita a fine sezione col richiamo alla memoria, così il salto fra nota e richiamo c'è. Testo inventato. In archivio
    /// un PDF dal testo diverso, con un paragrafo lungo: se il libro si rielabora (GranularityUITests) la lettura lo dice.
    private static func seedKeyboardBooks() {
        let service = LibraryService.shared
        setStoredReadingTextSizeOffset(service.prefs, 0)   // la dimensione del testo di partenza, ogni volta
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdfWithLongParagraph().write(to: url)
        // Il richiamo alla memoria è la coda della frase che richiama la nota; il paragrafo comincia con altre parole, così
        // anche nei primi caratteri di ciò che VoiceOver dice (il servizio dei test ne restituisce una sessantina) la nota,
        // che si legge a fine sezione preceduta dal richiamo alla memoria, si distingue dal testo che la richiama.
        let refresh = "il mugnaio apre le chiuse quando la piena del fiume arriva al ponte"
        let linked = CommandLine.arguments.contains("-uiTestSecondBookShorter")
        for (n, name) in ["Libro tastiera uno", "Libro tastiera due"].enumerated() {
            let doc = service.store.addDocument(title: name, sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
            try? service.storePDF(from: url, forDocumentId: doc.id)
            let mark = n == 0 ? "uno" : "due"
            func seg(_ id: String, _ role: String, _ text: String, _ page: Int, refresh: String = "", length: String = "")
                -> ContentSegment {
                ContentSegment(id: id, role: role, text: text, lengthCategory: length, acousticIntro: "",
                               memoryRefresh: refresh, sourcePage: page)
            }
            // Fra il richiamo e la sua nota trenta paragrafi: la nota si legge lontano, fuori dalla schermata del richiamo,
            // così il salto si vede anche senza VoiceOver (compare l'uno, sparisce l'altra).
            let fillers = (1...30).map { k in
                seg("node_f\(k)", "BODY", "Paragrafo \(k) del libro \(mark): il mulino, la strada lungo la riva e i campi.", 1)
            }
            let segments = [
                seg("node_0", "HEADING_1", "Capitolo primo del libro \(mark)", 1),
                seg("node_1", "BODY", "Nel libro \(mark) si racconta che \(refresh) 1, e la ruota gira fino a sera.", 1),
            ] + fillers + [
                seg("node_3_n0", "NOTE", "1 Una nota di prova lunga sul mulino e sulla piena del fiume, letta alla fine della "
                    + "sezione del libro \(mark).", 1, refresh: refresh, length: "LONG"),
                seg("node_4", "HEADING_2", "Sezione seconda del libro \(mark)", 2),
                seg("node_5", "BODY", "Il faro si accende sulla scogliera quando scende la sera nel libro \(mark).", 2),
                seg("node_6", "HEADING_2", "Sezione terza del libro \(mark)", 3),
                seg("node_7", "BODY", "La neve copre i tetti della valle fino al disgelo nel libro \(mark).", 3),
            ] + (n == 1 && linked ? [] : Array(1...30)).map { k in
                // altro testo in fondo: la lettura può portare la nota (e ogni titolo) in cima alla schermata. Il secondo libro, a richiesta,
                // finisce prima: due libri collegati di lunghezza diversa
                seg("node_g\(k)", "BODY", "Riga \(k) in fondo al libro \(mark): la valle, il ponte e le case.", 3)
            }
            // Con le pagine, a richiesta, funziona anche «Segui pagina»: senza, il libro è tutto una pagina sola.
            let pages = linked ? Dictionary(uniqueKeysWithValues: segments.map { ($0.id, $0.sourcePage ?? 1) }) : [:]
            service.writeCache(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)],
                                                totalSegments: segments.count),
                               pageMap: pages, doctrineContent: nil, quickConsultTree: nil,
                               contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
            service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
            // Il primo libro si riapre sulla nota (la lettura vi si posa), il secondo dall'inizio.
            if n == 0, let note = segments.firstIndex(where: { $0.role == "NOTE" }) {
                service.store.updateReadingPosition(id: doc.id, position: note)
            }
            service.store.recordOpened(id: doc.id)
        }
    }

    /// Un libro di paragrafi molto lunghi, col testo del lettore alla dimensione massima (giro «la guida, chiusura e test esterno», 19
    /// dicembre 2026): ogni paragrafo è più alto dello schermo dell'iPhone, il caso in cui VoiceOver restava fermo sullo stesso paragrafo.
    /// Testo inventato e meccanico (frasi numerate), nessun volume.
    private static func seedLongParagraphs() {
        let service = LibraryService.shared
        setStoredReadingTextSizeOffset(service.prefs, READING_TEXT_SIZE_OFFSET_MAX)
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdfWithLongParagraph().write(to: url)
        let doc = service.store.addDocument(title: "Libro dei paragrafi lunghi", sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        func seg(_ id: String, _ role: String, _ text: String) -> ContentSegment {
            ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", memoryRefresh: "", sourcePage: 1)
        }
        let paragraphs = (1...8).map { k in
            seg("node_p\(k)", "BODY", "Paragrafo lungo numero \(k). " + (1...12).map { r in
                "Riga \(r) del paragrafo \(k): il faro della scogliera resta acceso finché la nebbia non si alza dal porto."
            }.joined(separator: " "))
        }
        let segments = [seg("node_0", "HEADING_1", "Capitolo dei paragrafi lunghi")] + paragraphs
            + [seg("node_end", "BODY", "Ultimo paragrafo, breve: fine del libro di prova.")]
        service.writeCache(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count),
                           pageMap: [:], doctrineContent: nil, quickConsultTree: nil,
                           contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
        service.store.recordOpened(id: doc.id)
    }

    /// Il libro di molte pagine (vedi l'intestazione del file): 120 pagine di un paragrafo, lungo più righe, così in verticale e in
    /// orizzontale ha altezze diverse.
    private static func seedPagedBook() {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdf().write(to: url)
        let doc = service.store.addDocument(title: "Libro di molte pagine", sourceFileName: "libro-di-prova.pdf", sourcePageCount: 120)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        let trips = Array(repeating: "la barca risale il fiume fino al mulino, scarica la farina e torna al porto", count: 4)
            .joined(separator: "; poi ")
        let segments = (1...120).map { (page: Int) in
            ContentSegment(id: "node_\(page)", role: "BODY", text: "Pagina \(page): \(trips).",
                           lengthCategory: "", acousticIntro: "", memoryRefresh: "", sourcePage: page)
        }
        service.writeCache(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count),
                           pageMap: Dictionary(uniqueKeysWithValues: segments.map { ($0.id, $0.sourcePage ?? 1) }),
                           doctrineContent: nil, quickConsultTree: nil, contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
        service.store.recordOpened(id: doc.id)
    }

    /// Il libro inglese (vedi l'intestazione del file): abbastanza testo perché la sua lingua sia certa, e all'inizio gli elementi da sentire, brevi perché il
    /// servizio delle prove dà solo le prime parole di ciò che VoiceOver dice.
    private static func seedEnglishBook() {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdf().write(to: url)
        let doc = service.store.addDocument(title: "Libro inglese di prova", sourceFileName: "libro-di-prova.pdf", sourcePageCount: 1)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        func seg(_ id: String, _ role: String, _ text: String, intro: String = "", length: String = "", resource: VisualResourcePayload? = nil) -> ContentSegment {
            ContentSegment(id: id, role: role, text: text, lengthCategory: length, acousticIntro: intro, memoryRefresh: "", sourcePage: 1, visualResource: resource)
        }
        let table = VisualResourcePayload(kind: .table, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: 0,
                                          content: VisualResourceContent(rows: [["Season", "Sacks"], ["Spring", "40"], ["Summer", "55"]]))
        let segments = [
            seg("node_0", "HEADING_1", "The old mill"), seg("node_1", "HEADING_2", "The wheel"),
            seg("vr_p0_0", VISUAL_RESOURCE_ROLE, "Tabella: Flour", resource: table),
            seg("node_2", "NOTE", "1 See the diary of the miller.", intro: "Nota.", length: "SHORT"),
            seg("node_3", "BODY", "The miller, inizio testo barrato, rests, fine testo barrato, works."),
        ] + (1...12).map { k in
            seg("node_b\(k)", "BODY", "On day \(k) the miller opened the gates before sunrise, walked along the river with his dog and wrote the weight of every sack in a "
                + "large book. The children of the village came to watch the wheel, and in the evening the carts went back to the farms on the hill.")
        }
        service.writeCache(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count),
                           pageMap: [:], doctrineContent: nil, quickConsultTree: nil, contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
        service.store.recordOpened(id: doc.id)
    }

    /// I tre tipi di libro davanti all'offerta (vedi l'intestazione del file).
    private static func seedReprocessKinds() {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let pdfURL = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? syntheticPdf().write(to: pdfURL)
        let pdf = service.store.addDocument(title: "Libro di prova", sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
        try? service.storePDF(from: pdfURL, forDocumentId: pdf.id)
        service.store.recordProcessed(id: pdf.id, systemVersion: SystemGeneration.current, appBuild: "40")
        let mac = service.store.addDocument(title: "Lettura dal Mac di prova", sourceFileName: "lettura-dal-mac.pdf",
                                            sourcePageCount: 3)
        try? service.storePDF(from: pdfURL, forDocumentId: mac.id)
        service.store.recordReceivedReading(id: mac.id, systemVersion: "macOS 27.0.1", cureLevel: ProcessingChain.cureLevel,
                                            at: Date())
        let xmlURL = FileManager.default.temporaryDirectory.appendingPathComponent("testo-normativo-di-prova.xml")
        try? Data(syntheticAknAct().utf8).write(to: xmlURL)
        let akn = service.store.addDocument(title: "Testo normativo di prova", sourceFileName: "testo-normativo-di-prova.xml",
                                            sourcePageCount: 0, sourceKind: "akn")
        try? service.storeSource(from: xmlURL, forDocumentId: akn.id, kind: "akn")
        service.store.recordProcessed(id: akn.id, systemVersion: SystemGeneration.current, appBuild: "55")
        for d in [mac, pdf, akn] { service.store.recordOpened(id: d.id) }
    }

    /// Un testo normativo AKN sintetico: cinque articoli e una nota lunga, che la catena dei testi normativi legge a pezzi.
    /// Testo neutro, inventato.
    static func syntheticAknAct() -> String {
        let note = "(1) La nota di prova racconta del mulino sul fiume, che di notte apre le chiuse per il grano. "
            + "Il mugnaio scende al lago quando la brezza della sera piega gli ulivi sulla collina e il faro si accende sulla scogliera. "
            + "Nei mesi freddi la neve copre i tetti della valle e le strade restano bianche fino al disgelo di primavera. "
            + "Allora i carri tornano a portare il grano al mulino, e le ruote girano dall'alba al tramonto senza fermarsi mai. "
            + "La gente del borgo conta i sacchi nel cortile e annota ogni carico su un registro di carta che nessuno ha mai perso. "
            + "Alla fine della stagione il registro passa al figlio del mugnaio, che lo custodisce nella cassa accanto al camino. "
            + "Questa nota serve soltanto a provare la lettura a pezzi delle note lunghe dei testi normativi e non ha altro scopo."
        var articles = ""
        for n in 1...5 {
            articles += "<article eId=\"art_\(n)\"><num>Art. \(n)</num><heading>Articolo di prova \(n)</heading>"
                + "<paragraph eId=\"art_\(n)__para_1\"><num>1.</num><content><p>Il comma di prova numero \(n) parla del vento "
                + "sulla collina.</p></content></paragraph></article>"
        }
        return "<?xml version=\"1.0\" encoding=\"UTF-8\"?><akomaNtoso xmlns=\"http://docs.oasis-open.org/legaldocml/ns/akn/3.0\">"
            + "<act name=\"prova\"><body>" + articles
            + "<section eId=\"note\"><content><p><authorialNote eId=\"nota_1\">" + note + "</authorialNote></p></content></section>"
            + "</body></act></akomaNtoso>"
    }

    /// Un libro già in libreria (impronta calcolata, cache scritta, un segnalibro, elaborato da QUESTA
    /// build: nessuna offerta di rielaborazione), più una copia identica del PDF da importare.
    private static func seedDuplicateImport() {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let pdf = syntheticPdf()
        let doc = service.store.addDocument(title: "Libro di prova", sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? pdf.write(to: url)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        if let sha = DocumentIdentity.fingerprintOfArchivedSource(doc, service: service) {
            service.store.setSourceSha256(id: doc.id, sha)
        }
        // Una cache minima: aprire «il libro che hai già» non passa dall'elaborazione.
        let segments = (0..<3).map { i in
            ContentSegment(id: "node_\(i)", role: "BODY", text: "Paragrafo \(i + 1) del libro di prova, già in libreria.",
                           lengthCategory: "", acousticIntro: "", sourcePage: i + 1)
        }
        service.writeCache(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: 3),
                           pageMap: [:], doctrineContent: nil, quickConsultTree: nil,
                           contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
        let tag = service.store.tags().first { $0.name == "Importante" } ?? service.store.createTag(name: "Importante")
        service.store.addBookmark(documentId: doc.id, anchorSegmentId: "node_1", orderIndexHint: 1,
                                  name: "Segnalibro di prova", preview: "Segnalibro di prova", originalPage: 2,
                                  tagIds: tag.map { [$0.id] } ?? [])
        service.store.recordOpened(id: doc.id)
        try? FileManager.default.removeItem(at: duplicateImportFileURL)
        try? pdf.write(to: duplicateImportFileURL)
    }

    /// Un libro con una TABELLA già riconosciuta (giro risorse visive, 2026-10-12): PDF sintetico con una tabella
    /// disegnata (filetti e parole neutre) e una cache il cui flusso porta l'elemento «risorsa visiva» seguito dal testo
    /// della tabella, come lo produce l'elaborazione. Elaborato da QUESTA build: nessuna offerta di rielaborazione.
    /// Con `withResource == false` il flusso è lo stesso senza l'elemento «risorsa visiva» (controllo dell'audit). Con `inside` il testo della
    /// tabella sta dentro la risorsa, fuori dal flusso, come nelle letture dalla cura 80 (decisione 56 del § 12.16).
    private static func seedVisualResource(withResource: Bool, inside: Bool = false) {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        let doc = service.store.addDocument(title: "Libro con tabella", sourceFileName: "libro-con-tabella.pdf", sourcePageCount: 1)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-con-tabella.pdf")
        try? syntheticPdfWithTable().write(to: url)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        let page = 1
        func seg(_ id: String, _ role: String, _ text: String) -> ContentSegment {
            ContentSegment(id: id, role: role, text: text, lengthCategory: "", acousticIntro: "", sourcePage: page)
        }
        let table = ContentSegment(
            id: "vr_p0_0", role: VISUAL_RESOURCE_ROLE, text: "Tabella: Il raccolto per stagione", lengthCategory: "",
            acousticIntro: inside ? "" : acousticIntroFor(VISUAL_RESOURCE_ROLE, ""), memoryRefresh: "", sourcePage: page,
            visualResource: VisualResourcePayload(
                kind: .table, pageIndex: 0, bbox: [60, 200, 360, 320], containedElements: inside ? 0 : 2,
                content: inside ? VisualResourceContent(rows: [["Stagione", "Raccolto"], ["Primavera", "Grano"], ["Estate", "Orzo"]]) : nil))
        let cells = inside ? [] : [
            seg("node_2", "BODY", "Stagione Raccolto Primavera Grano"),
            seg("node_3", "BODY", "Estate Orzo Autunno Uva"),
        ]
        let segments = [
            seg("node_0", "HEADING_1", "Capitolo primo"),
            seg("node_1", "BODY", "Il paragrafo che precede la tabella del raccolto."),
        ] + (withResource ? [table] : []) + cells + [seg("node_4", "BODY", "Il paragrafo che segue la tabella.")]
        service.writeCache(PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segments)], totalSegments: segments.count),
                           pageMap: [:], doctrineContent: nil, quickConsultTree: nil,
                           contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
        service.store.recordOpened(id: doc.id)
    }

    // MARK: Letture dal Mac

    enum MacReadingVariant { case one, twoCopies, missingBook, damaged, newer, outside }

    static let macParagraphs = [
        "Il primo paragrafo di prova parla della brezza che scende dalla collina verso il lago al tramonto.",
        "Il secondo paragrafo di prova descrive il faro acceso sulla scogliera e il vento che piega gli ulivi.",
        "Il terzo paragrafo di prova racconta del mulino sul fiume e delle chiuse aperte di notte per il grano.",
        "Il quarto paragrafo di prova chiude con la neve sui tetti e il silenzio della valle sotto la luna.",
    ]

    private static func macSegments(_ texts: [String], roles: [String]? = nil) -> PaginatedContent {
        let segs = texts.enumerated().map { i, t in
            ContentSegment(id: "node_\(i)", role: roles?[i] ?? "BODY", text: t, lengthCategory: "", acousticIntro: "", sourcePage: min(i + 1, 3))
        }
        return PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segs)], totalSegments: segs.count)
    }

    /// Un libro sintetico in libreria (PDF neutro, impronta, cache dei quattro paragrafi, etichetta di questa build).
    /// (Lo stesso `pdf` per le due copie: il PDF generato porta la data di creazione, due generazioni avrebbero due impronte.)
    @discardableResult
    private static func addMacBook(title: String, pdf: Data) -> ArchivedDocument? {
        let service = LibraryService.shared
        let doc = service.store.addDocument(title: title, sourceFileName: "libro-di-prova.pdf", sourcePageCount: 3)
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("libro-di-prova.pdf")
        try? pdf.write(to: url)
        try? service.storePDF(from: url, forDocumentId: doc.id)
        if let sha = DocumentIdentity.fingerprintOfArchivedSource(doc, service: service) {
            service.store.setSourceSha256(id: doc.id, sha)
        }
        service.writeCache(macSegments(macParagraphs), pageMap: [:], doctrineContent: nil, quickConsultTree: nil,
                           contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: doc.id)
        service.store.recordProcessed(id: doc.id, systemVersion: SystemGeneration.current, appBuild: SystemGeneration.appBuild)
        service.store.recordOpened(id: doc.id)
        return service.store.document(id: doc.id)
    }

    private static func seedMacReading(_ variant: MacReadingVariant) {
        let service = LibraryService.shared
        for d in service.store.allDocuments() {
            service.store.deleteDocumentFromArchive(id: d.id)
            service.deleteFiles(forDocumentId: d.id)
        }
        for url in ReceivedReadings.pending() { ReceivedReadings.remove(url) }
        try? FileManager.default.createDirectory(at: ReceivedReadings.folder, withIntermediateDirectories: true)
        let dest = variant == .outside ? URL(fileURLWithPath: outsidePackagePath)
            : ReceivedReadings.folder.appendingPathComponent("Libro di prova." + ReadingPackageFormat.fileExtension)
        try? FileManager.default.removeItem(at: dest)

        switch variant {
        case .damaged:
            // Il riconoscimento c'è, l'intestazione si interrompe: danneggiato.
            var d = Data(ReadingPackageFormat.magic)
            d.append(contentsOf: [0, 0, 0, 200])
            d.append(Data("{\"kind\":\"scabopdf-lettura\"".utf8))
            try? d.write(to: dest)
            return
        case .newer:
            let header = #"{"kind":"scabopdf-lettura","formatVersion":2,"producer":{"app":"ScaboPDF per Mac","version":"9.0"}}"#
            var d = Data(ReadingPackageFormat.magic)
            var n = UInt32(header.utf8.count).bigEndian
            withUnsafeBytes(of: &n) { d.append(contentsOf: $0) }
            d.append(Data(header.utf8))
            try? d.write(to: dest)
            return
        default:
            break
        }

        let now = Date()
        // Con due copie, quella aperta per ultima (la prima proposta) è `book`: l'altra si apre prima.
        let pdf = syntheticPdf()
        if variant == .twoCopies { addMacBook(title: "Libro di prova", pdf: pdf) }
        guard let book = addMacBook(title: "Libro di prova", pdf: pdf) else { return }
        // Le annotazioni dell'iPad: un segnalibro con il tag «Importante» e una sottolineatura (parole 2…5 del terzo paragrafo).
        let local = ContentAnchorIndex(segments: macSegments(macParagraphs).pages[0].segments)
        let tag = service.store.tags().first { $0.name == "Importante" } ?? service.store.createTag(name: "Importante")
        service.store.addBookmark(documentId: book.id, anchorSegmentId: "node_1", orderIndexHint: 1,
                                  name: "Segnalibro di prova", preview: "Segnalibro di prova", originalPage: 2,
                                  tagIds: tag.map { [$0.id] } ?? [], anchor: local.anchor(forIndex: 1))
        service.store.addUnderline(documentId: book.id, spans: [UnderlineSpan(
            segmentId: "node_2", startWord: 2, endWord: 5, anchor: local.quoteAnchor(forIndex: 2, startWord: 2, endWord: 5))],
            preview: "paragrafo di prova racconta")

        // La lettura del Mac: gli stessi paragrafi più una nota ricucita; un segnalibro e una sottolineatura sovrapposta in arrivo.
        let texts = macParagraphs + ["1 Una nota di prova che il Mac ha ricucito fra due pagine e che chiude il capitolo."]
        let roles = ["BODY", "BODY", "BODY", "BODY", "NOTE"]
        let content = macSegments(texts, roles: roles)
        let incomingIndex = ContentAnchorIndex(segments: content.pages[0].segments)
        let macTag = Tag(id: "tag-mac", name: "Dal Mac")
        let bm = Bookmark(id: "mac-bookmark", anchorSegmentId: "node_3", orderIndexHint: 3, name: "Segnato sul Mac",
                          preview: "Il quarto paragrafo", tagIds: [macTag.id], createdAt: now, anchor: incomingIndex.anchor(forIndex: 3))
        let ul = Underline(id: "mac-underline", spans: [UnderlineSpan(
            segmentId: "node_2", startWord: 4, endWord: 8, anchor: incomingIndex.quoteAnchor(forIndex: 2, startWord: 4, endWord: 8))],
            preview: "di prova racconta del mulino", createdAt: now)
        let reading = PackagedReading(content: content, pageMap: [:], doctrineContent: nil, quickConsultTree: nil,
                                      contentTarget: DEFAULT_GRANULARITY_TARGET)
        let sha = variant == .missingBook ? String(repeating: "0", count: 64) : (book.sourceSha256 ?? "")
        let data = try? ReadingPackage.write(
            producer: .init(app: "ScaboPDF per Mac", version: "0.2", build: "2", system: "macOS 27.0.1",
                            cureLevel: ProcessingChain.cureLevel),
            source: .init(sha256: sha, fileName: "libro-di-prova.pdf", title: "Libro di prova", pageCount: 3),
            reading: reading, cacheFormat: ReadingAssembly.cacheFormatVersion,
            workshop: ["note ricucite fra due pagine: 1"], stitchedNotes: 1, relabeledIndexLines: 0,
            annotations: PackagedAnnotations(bookmarks: [bm], underlines: [ul], tags: [macTag], readingAnchor: nil))
        try? data?.write(to: dest)
    }

    private static func syntheticPdfWithTable() -> Data {
        UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: 420, height: 595)).pdfData { ctx in
            ctx.beginPage()
            let font = UIFont.systemFont(ofSize: 12)
            ("Capitolo primo" as NSString).draw(at: CGPoint(x: 60, y: 70), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 16)])
            ("Il paragrafo che precede la tabella del raccolto." as NSString).draw(at: CGPoint(x: 60, y: 120), withAttributes: [.font: font])
            let cg = ctx.cgContext
            cg.setStrokeColor(UIColor.black.cgColor); cg.setLineWidth(1)
            for r in 0...3 { cg.move(to: CGPoint(x: 60, y: 200 + r * 40)); cg.addLine(to: CGPoint(x: 360, y: 200 + r * 40)) }
            for c in 0...2 { cg.move(to: CGPoint(x: 60 + c * 150, y: 200)); cg.addLine(to: CGPoint(x: 60 + c * 150, y: 320)) }
            cg.strokePath()
            for (i, w) in ["Stagione", "Raccolto", "Primavera", "Grano", "Estate", "Orzo"].enumerated() {
                (w as NSString).draw(at: CGPoint(x: 70 + (i % 2) * 150, y: 212 + (i / 2) * 40), withAttributes: [.font: font])
            }
            ("Il paragrafo che segue la tabella." as NSString).draw(at: CGPoint(x: 60, y: 360), withAttributes: [.font: font])
        }
    }

    /// Un capitolo con un paragrafo lungo (dodici frasi, circa 1.100 caratteri): la granularità delle Impostazioni decide in
    /// quanti blocchi si taglia (a 400 il primo blocco tiene tre o quattro frasi, a 900 quasi tutte). Testo inventato.
    private static func syntheticPdfWithLongParagraph() -> Data {
        let page = CGRect(x: 0, y: 0, width: 420, height: 595)
        let sentences = [
            "Il primo capitolo racconta della brezza che scende dalla collina verso il lago al tramonto.",
            "Il secondo pensiero va al faro acceso sulla scogliera e al vento che piega gli ulivi.",
            "Poi si parla del mulino sul fiume e delle chiuse aperte di notte per il grano.",
            "La neve copre i tetti della valle e il silenzio scende sulle case fino al mattino.",
            "Al disgelo i ruscelli tornano a correre e i pastori riportano le greggi ai pascoli alti.",
            "Nei giorni di mercato la piazza si riempie di voci, di ceste di frutta e di carretti.",
            "La sera i vecchi raccontano ai bambini le storie della piena che portò via il ponte.",
            "Il ponte nuovo fu costruito in pietra, con tre archi larghi e un parapetto basso.",
            "Da allora il fiume passa sotto i suoi archi senza fare danni, anche nelle annate peggiori.",
            "Il capitolo si chiude con il suono delle campane che arriva dal paese oltre la collina.",
            "Chi ascolta da lontano sa che è ora di tornare a casa prima che faccia buio.",
            "E la strada lungo la riva, sotto la luna, porta tutti fino all'ultima casa del borgo.",
        ]
        return UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in
            ctx.beginPage()
            ("Capitolo primo" as NSString).draw(at: CGPoint(x: 50, y: 50), withAttributes: [.font: UIFont.boldSystemFont(ofSize: 16)])
            (sentences.joined(separator: " ") as NSString).draw(in: CGRect(x: 50, y: 90, width: 320, height: 460),
                                                                 withAttributes: [.font: UIFont.systemFont(ofSize: 11)])
        }
    }

    private static func syntheticPdf() -> Data {
        let page = CGRect(x: 0, y: 0, width: 420, height: 595)
        let paragraphs = [
            "Il primo capitolo racconta della brezza che scende dalla collina verso il lago al tramonto.",
            "Il secondo paragrafo parla del faro acceso sulla scogliera e del vento che piega gli ulivi.",
            "Il terzo paragrafo descrive il mulino sul fiume e le chiuse aperte di notte per il grano.",
            "Il quarto paragrafo chiude la pagina con la neve sui tetti e il silenzio della valle.",
        ]
        return UIGraphicsPDFRenderer(bounds: page).pdfData { ctx in
            for p in 0..<3 {
                ctx.beginPage()
                var y: CGFloat = 60
                for text in paragraphs {
                    let s = "\(text) Pagina \(p + 1)."
                    (s as NSString).draw(in: CGRect(x: 40, y: y, width: 340, height: 80),
                                         withAttributes: [.font: UIFont.systemFont(ofSize: 12)])
                    y += 90
                }
            }
        }
    }
}
#endif
