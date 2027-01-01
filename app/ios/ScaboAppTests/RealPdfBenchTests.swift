//
//  RealPdfBenchTests.swift
//  ScaboAppTests
//
//  BANCO CON PDF VERO (sentiero INDICE, primo blocco app — base del banco iPad).
//
//  Obiettivo: caricare un PDF VERO attraverso la PIPELINE REALE di elaborazione
//  on-device dell'app — `PdfKitExtractor.extract` → `buildDocumentFromPdf`
//  (classificazione + rimozione furniture) → `ContinuousBodyBuilder` (granularità
//  §7.6 + paginazione) — ed esaminare la STRUTTURA esposta alla reading view. Non
//  testa la resa vocale di VoiceOver (la certifica il maintainer su dispositivo):
//  testa che la struttura del documento corrisponda al PDF.
//
//  ── Perché questa via, e cosa copre/non copre ───────────────────────────────────
//
//  L'import reale dell'app passa per la finestra di sistema (UIDocumentPicker), che
//  è UI fuori-processo (l'app Files) e NON è automatizzabile in modo affidabile sul
//  Simulator: serve un Mac fisico con UI-automation attiva (axremoted), come
//  annotato in `scripts/seed_fixtures.sh`. Questo banco prende la VIA SOTTO IL
//  PICKER: inietta l'URL del file direttamente nella pipeline che il picker
//  alimenta a valle (`HomeViewController` con `asCopy:true` copia il file e passa
//  l'URL a `ProcessingViewController` → `DocumentProcessor(extractor:
//  PdfKitExtractor())`). Copre: estrazione PDFKit reale, classificazione Generic,
//  rimozione furniture, layout continuo, granularità, paginazione — l'intera
//  pipeline di ELABORAZIONE. NON copre: il tocco sulla finestra di sistema, la
//  copia `asCopy` e la gestione della security-scoped resource del delegate (glue
//  UI/OS sottile), che restano da automatizzare via XCUITest su Mac vero.
//
//  ── File copyright FUORI dal repo ───────────────────────────────────────────────
//
//  I PDF veri (v23, v30, …) sono materiali protetti e NON entrano mai in
//  git (`.gitignore` esclude `*.pdf` globalmente). Il banco li legge da una cartella
//  LOCALE FUORI dal repo, configurabile via env `SCABO_CORPUS_DIR` (default: il
//  workspace dev-time `scabopdf-triple-take/originals`). Su un checkout pulito senza
//  corpus il test fa `XCTSkip` (verde), come la convenzione fixture della pipeline.
//  Sul Simulator il processo di test gira sull'host e legge il path host
//  direttamente; nessun PDF è mai copiato dentro il repo.
//

import XCTest
import Darwin
@testable import ScaboApp
import ScaboChain
@testable import ScaboCore

/// Impronta di memoria fisica del processo (MB) — la metrica `phys_footprint` che iOS usa
/// per il jetsam. Nel Simulator è la memoria del processo host: i valori assoluti non sono
/// quelli del device, ma i DELTA per fase (chi consuma di più) sono informativi.
func physFootprintMB() -> Double {
    var info = task_vm_info_data_t()
    var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<natural_t>.size)
    let kr = withUnsafeMutablePointer(to: &info) { p in
        p.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
            task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
        }
    }
    return kr == KERN_SUCCESS ? Double(info.phys_footprint) / 1024 / 1024 : -1
}

/// Il massimo di una grandezza campionata da un'altra coda (picco di memoria nei banchi).
final class PeakBox: @unchecked Sendable {
    private let lock = NSLock()
    private var current: Double
    init(_ initial: Double) { current = initial }
    func update(_ v: Double) { lock.lock(); current = max(current, v); lock.unlock() }
    var value: Double { lock.lock(); defer { lock.unlock() }; return current }
}

final class RealPdfBenchTests: XCTestCase {

    /// Cartella-corpus locale (fuori repo). Override via env `SCABO_CORPUS_DIR`.
    private var corpusDir: String {
        ProcessInfo.processInfo.environment["SCABO_CORPUS_DIR"]
            ?? "/Users/lucascabini/Developer/scabopdf-triple-take/originals"
    }

    /// Il nome del file d'origine di un volume del banco, dalla sua sigla (decisione 42 del maintainer: nel repo le sigle
    /// v01-v52, i nomi dei file solo nella corrispondenza del laboratorio, fuori dal repo; override via env
    /// `SCABO_CORRISPONDENZA_VOLUMI`, che con `xcodebuild` arriva al processo dei test solo col prefisso `TEST_RUNNER_`, come
    /// `SCABO_CORPUS_DIR`). `XCTSkip` se la corrispondenza non c'è (checkout senza laboratorio), come per il corpus assente: dove c'è
    /// il corpus ma non la corrispondenza, questi test ora saltano.
    private func fileDelBanco(_ sigla: String) throws -> String {
        let percorso = ProcessInfo.processInfo.environment["SCABO_CORRISPONDENZA_VOLUMI"]
            ?? "/Users/lucascabini/Developer/scabopdf-gen-lab/banco/corrispondenza_volumi.json"
        guard let dati = FileManager.default.contents(atPath: percorso),
              let radice = try? JSONSerialization.jsonObject(with: dati) as? [String: Any],
              let volumi = radice["volumi"] as? [String: String], let relativo = volumi[sigla] else {
            throw XCTSkip("corrispondenza delle sigle del banco assente o senza \(sigla): \(percorso)")
        }
        return URL(fileURLWithPath: relativo).lastPathComponent
    }

    /// Esegue la pipeline REALE su un PDF del corpus e ritorna documento + corpo
    /// paginato. `XCTSkip` se il file non c'è (checkout senza corpus).
    private func runRealPipeline(_ fileName: String) throws
        -> (document: ScabopdfDocument, content: PaginatedContent)
    {
        let path = corpusDir + "/" + fileName
        guard FileManager.default.fileExists(atPath: path) else {
            throw XCTSkip("""
                PDF di prova assente: \(path). Il banco con PDF vero richiede il \
                corpus locale fuori repo (imposta SCABO_CORPUS_DIR). Convenzione \
                fixture: skip su checkout pulito.
                """)
        }
        let url = URL(fileURLWithPath: path)
        let extractor = PdfKitExtractor()
        let extraction = try extractor.extract(fromUri: url.absoluteString)
        let document = buildDocumentFromPdf(extraction, sourceName: fileName)
        let content = try ContinuousBodyBuilder.bodyPaginatedContent(
            from: document, granularity: .fine)
        return (document, content)
    }

    /// Conta i nodi per categoria nel documento prodotto dalla pipeline reale.
    private func counts(_ doc: ScabopdfDocument) -> [SemanticCategory: Int] {
        var c: [SemanticCategory: Int] = [:]
        for node in doc.structure { c[node.type, default: 0] += 1 }
        return c
    }

    // MARK: - v23 (folio fuori-banda + indice due-colonne) — il minimo richiesto

    func test_v23_realPipeline_loadsAndExposesStructure() throws {
        let (doc, content) = try runRealPipeline(try fileDelBanco("v23"))
        let cat = counts(doc)
        let bodySegments = content.pages.flatMap { $0.segments }.count
        let furnitureWarning = doc.warnings.first { $0.hasPrefix("plugin:generic:furniture_lines_removed_") } ?? "—"

        // Reperto a terminale: i numeri reali che la pipeline produce su v23.
        print("""
            [BANCO v23 — pipeline reale su simulatore iPad]
              pagine PDF: \(doc.metadata.pages_pdf)
              nodi totali: \(doc.structure.count)  per categoria: \
            \(cat.map { "\($0.key.rawValue)=\($0.value)" }.sorted().joined(separator: " "))
              segmenti di corpo (reading view, granularità fine 400): \(bodySegments)
              furniture: \(furnitureWarning)
            """)

        // Base del banco: la pipeline reale carica il PDF e produce una struttura
        // non banale. Le verifiche specifiche di folio/indice arrivano coi mattoni
        // A e B; qui si pinna che il banco SAPPIA caricare un PDF vero e leggere la
        // reading view risultante.
        XCTAssertEqual(doc.metadata.pages_pdf, 206, "v23 ha 206 pagine")
        XCTAssertGreaterThan(doc.structure.count, 0, "la classificazione produce nodi")
        XCTAssertGreaterThan(bodySegments, 0, "la reading view espone segmenti di corpo")
    }

    // MARK: - Secondo volume denso (indice analitico) — se presente nel corpus

    func test_v30_realPipeline_loadsIfPresent() throws {
        let (doc, content) = try runRealPipeline(try fileDelBanco("v30"))
        let bodySegments = content.pages.flatMap { $0.segments }.count
        print("""
            [BANCO v30 — pipeline reale su simulatore iPad]
              pagine PDF: \(doc.metadata.pages_pdf)  nodi: \(doc.structure.count)  \
            segmenti di corpo: \(bodySegments)
            """)
        XCTAssertGreaterThan(doc.metadata.pages_pdf, 0)
        XCTAssertGreaterThan(bodySegments, 0)
    }

    // MARK: - Comando di verifica-fedeltà: dump JSON dell'output (lato Swift)

    /// Richiesta di dump scritta dal driver `scripts/fidelity.sh` a un path host FISSO
    /// (il processo-test sul Simulator NON eredita l'env della shell, ma legge il
    /// filesystem host: il file-richiesta è il canale robusto). Tutti i path sono
    /// FUORI dal repo.
    private struct DumpRequest: Codable {
        let corpusDir: String
        let outDir: String
        let pdfs: [String]
        /// Solo per `test_visualAppChainDump_fromRequest`: se presente, una fotografia della vista di lettura su ogni
        /// elemento «risorsa visiva» (per il confronto a vista con la pagina stampata; fuori dal repo).
        var snapshotDir: String? = nil
        /// Solo per `test_visualAppChainDump_fromRequest`: salta l'elaborazione SENZA riconoscimento (niente tempi di
        /// confronto né verifica d'identità: solo le fotografie e gli elementi).
        var skipWithout: Bool? = nil
        /// Solo per `test_visualAppChainDump_fromRequest`: la granularità del flusso (l'app elabora i volumi oltre
        /// `DocumentOpener.LARGE_DOCUMENT_PAGE_THRESHOLD` pagine a `LARGE_DOCUMENT_GRANULARITY`, dalla seconda apertura).
        var granularity: Int? = nil
    }

    /// Path fisso della richiesta (concordato col driver). Override via env se mai
    /// servisse, ma il default è il contratto.
    private static let requestPath =
        ProcessInfo.processInfo.environment["SCABO_BENCH_REQUEST"] ?? "/tmp/scabo_bench_request.json"

    // MARK: - Dump diagnostico delle righe reali (Mattone A)

    private struct LineDumpLine: Codable {
        let i: Int; let text: String; let yTop: Double; let color: String
        let x0: Double; let x1: Double  // bordi orizzontali (page-local): per il riconoscitore due-colonne (Mattone B)
    }
    private struct LineDumpPage: Codable {
        let pageIndex: Int; let height: Double; let width: Double; let lines: [LineDumpLine]
    }
    private struct LineDump: Codable { let pageCount: Int; let pages: [LineDumpPage] }

    /// Riduce l'estrazione reale al vettore-segnale che `detectFurniture` e il
    /// riconoscitore due-colonne consumano, pagina per pagina: per ogni riga il
    /// `summarizeLine` (testo, yTop, colore, x0/x1) + altezza e larghezza pagina.
    /// Solo ciò che serve a replicare furniture (Mattone A) e gutter/colonne
    /// (Mattone B) fuori-processo.
    private func lineDump(_ extraction: PdfExtraction) -> LineDump {
        var pages: [LineDumpPage] = []
        pages.reserveCapacity(extraction.pages.count)
        for page in extraction.pages {
            var dumped: [LineDumpLine] = []
            dumped.reserveCapacity(page.lines.count)
            for (i, line) in page.lines.enumerated() {
                let sm = summarizeLine(line)
                dumped.append(LineDumpLine(
                    i: i, text: sm.text, yTop: sm.yTop, color: sm.color, x0: sm.x0, x1: sm.x1))
            }
            pages.append(LineDumpPage(
                pageIndex: page.pageIndex, height: page.height, width: page.width, lines: dumped))
        }
        return LineDump(pageCount: extraction.pageCount, pages: pages)
    }

    /// La richiesta di una cattura. Il file lo dà la rete che la lancia, uno per cattura (`TEST_RUNNER_<variable>=<file>`), e un percorso fisso non c'è:
    /// fino al 28 dicembre 2026 era uno solo per tutti, e una suite dell'app lanciata mentre una rete catturava faceva anche lei la cattura, e ne
    /// riscriveva le uscite.
    private func captureRequest(_ variable: String) throws -> DumpRequest {
        guard let path = ProcessInfo.processInfo.environment[variable] else { throw XCTSkip("nessuna richiesta di cattura (\(variable))") }
        let data = try XCTUnwrap(FileManager.default.contents(atPath: path), "la richiesta c'è, e il suo file no: \(path)")
        return try JSONDecoder().decode(DumpRequest.self, from: data)
    }

    /// Dump dell'ESTRAZIONE PIENA (`PdfExtraction` Codable, non il vettore-segnale
    /// ridotto di `lineDump`): serve all'officina ultrafocus, che impacchetta la
    /// busta della porta d'import di sviluppo con la STESSA estrazione che l'app
    /// ha prodotto (l'aggancio note della catena a valle la richiede). Additivo,
    /// stesso meccanismo a file-richiesta; `XCTSkip` senza richiesta.
    func test_extractionDump_fromRequest() throws {
        let req = try captureRequest("SCABO_EXTRACTION_REQUEST")
        try? FileManager.default.createDirectory(
            atPath: req.outDir, withIntermediateDirectories: true)
        let extractor = PdfKitExtractor()
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[extraction-dump] assente, salto: \(path)"); continue
            }
            let extraction = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let stem = (name as NSString).deletingPathExtension
            try JSONEncoder().encode(extraction)
                .write(to: URL(fileURLWithPath: req.outDir + "/\(stem).extraction.json"))
            print("[extraction-dump] \(name): \(extraction.pageCount) pagine → \(stem).extraction.json")
        }
    }

    // MARK: - Risorse visive (giro 2026-10-12)

    /// Pagine e tempi del riconoscimento, per volume (nessun testo).
    private struct RegionsMeta: Codable {
        let pageCount: Int
        let modelPages: [Int]
        let analyzedPages: Int
        let candidates: Int
        let probeSeconds: Double
        let modelLoadSeconds: Double
        let modelSeconds: Double
        let skippedReason: String?
    }

    /// Le REGIONI del modello d'impaginazione per ogni PDF della richiesta, con la stessa catena dell'app
    /// (`VisualRegionDetector`: sonda di tutte le pagine, prefiltro, modello sulle pagine scelte). Scrive accanto
    /// all'estrazione `<stem>.regions.json` (i candidati, senza testo) e `<stem>.regions_meta.json` (pagine e tempi).
    /// Il rendering del lettore di sistema cambia fra generazioni: le regioni si catturano nel simulatore di ciascuna.
    /// Stesso meccanismo a file-richiesta; `XCTSkip` senza richiesta.
    func test_visualRegionsDump_fromRequest() throws {
        let req = try captureRequest("SCABO_REGIONS_REQUEST")
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[regions-dump] assente, salto: \(path)"); continue
            }
            let r = VisualRegionDetector.detect(pdfURL: URL(fileURLWithPath: path))
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(r.candidates).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).regions.json"))
            let meta = RegionsMeta(pageCount: r.pageCount, modelPages: r.modelPages, analyzedPages: r.analyzedPages,
                                   candidates: r.candidates.count, probeSeconds: r.probeSeconds,
                                   modelLoadSeconds: r.modelLoadSeconds, modelSeconds: r.modelSeconds,
                                   skippedReason: r.skippedReason)
            try enc.encode(meta).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).regions_meta.json"))
            print(String(format: "[regions-dump] %@: %d pagine, al modello %d, candidati %d, sonda %.2f s, carico %.2f s, modello %.2f s%@",
                         name, r.pageCount, r.modelPages.count, r.candidates.count, r.probeSeconds, r.modelLoadSeconds,
                         r.modelSeconds, r.skippedReason.map { " (\($0))" } ?? ""))
        }
    }

    /// Un elemento «risorsa visiva» del flusso dell'app, senza testo: posizione, tipo, pagina, riquadro e l'impronta
    /// del primo segmento che lo segue (per confrontarlo con la lettura del runner).
    private struct AppVisualElement: Codable {
        let index: Int
        let kind: String
        let pageIndex: Int
        let bbox: [Double]
        let containedElements: Int
        let nextSegmentDigest: String?
    }
    private struct AppVisualDump: Codable {
        let pdf: String
        let segments: Int
        let visualElements: [AppVisualElement]
        let doctrineSegments: Int?
        let doctrineVisualElements: Int?
        /// Elaborazione completa con il riconoscimento e senza (stesso volume, stesso simulatore, una dopo l'altra).
        let seconds: Double
        let secondsWithout: Double
        let segmentsWithout: Int
        /// Picco della memoria fisica del processo durante l'elaborazione (MB; nel simulatore è il processo del Mac:
        /// valgono i delta fra le due elaborazioni, non i valori assoluti).
        let peakMB: Double
        let peakMBWithout: Double
        let detection: RegionsMeta?
        /// Consultazione Rapida (se il volume la ha, come la apre l'app): risorse mostrate e risorse fuori dall'albero.
        var quickConsultPlaced: Int? = nil
        var quickConsultOutside: Int? = nil
        var granularity: Int? = nil
    }

    /// LA CATENA DELL'APP sulle risorse visive: per ogni PDF della richiesta, l'elaborazione completa
    /// (`DocumentProcessor`, la stessa dell'importazione) e il dump senza testo degli elementi «risorsa visiva» del flusso
    /// di Lettura Continua (e del loro numero in Dottrina Inline). Serve a provare che l'app inserisce le stesse risorse
    /// che la rete calcola con il runner. `XCTSkip` senza richiesta.
    func test_visualAppChainDump_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_VISUAL_APP_REQUEST"]
            ?? "/tmp/scabo_visual_app_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta di catena dell'app in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys, .prettyPrinted]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[visual-app] assente, salto: \(path)"); continue
            }
            func run(_ visual: Bool) -> (DocumentProcessor, DocumentProcessor.Outcome?, Double, Double) {
                let processor = DocumentProcessor(detectVisualResources: visual)
                let done = expectation(description: "elaborazione \(name) \(visual)")
                var outcome: DocumentProcessor.Outcome?
                // Campionatore del picco di memoria, ogni 50 ms, su una coda propria.
                let sampler = DispatchSource.makeTimerSource(queue: DispatchQueue(label: "scabo.bench.memoria"))
                let peak = PeakBox(physFootprintMB())
                sampler.schedule(deadline: .now(), repeating: .milliseconds(50))
                sampler.setEventHandler { peak.update(physFootprintMB()) }
                sampler.resume()
                let t0 = Date()
                processor.process(fileURL: URL(fileURLWithPath: path), sourceName: (name as NSString).lastPathComponent,
                                  granularityTarget: req.granularity ?? DEFAULT_GRANULARITY_TARGET,
                                  onProgress: { _ in }, completion: { outcome = $0; done.fulfill() })
                wait(for: [done], timeout: 3600)
                let elapsed = Date().timeIntervalSince(t0)
                sampler.cancel()
                return (processor, outcome, elapsed, peak.value)
            }
            let skip = req.skipWithout ?? false
            let (_, plain, secondsWithout, peakWithout) = skip ? (DocumentProcessor(), nil, 0, 0) : run(false)
            let (processor, outcome, seconds, peakWith) = run(true)
            guard case .success(let document, let content, let doctrine)? = outcome else {
                XCTFail("[visual-app] \(name): elaborazione non riuscita"); continue
            }
            var plainContent = content
            if !skip {
                guard case .success(_, let pc, _)? = plain else { XCTFail("[visual-app] \(name): elaborazione senza riconoscimento non riuscita"); continue }
                plainContent = PaginatedContent(pages: pc.pages, totalSegments: pc.totalSegments)
            }
            let segs = content.pages.flatMap { $0.segments }
            var elements: [AppVisualElement] = []
            for (i, s) in segs.enumerated() {
                guard let v = s.visualResource else { continue }
                let next = segs[(i + 1)...].first { $0.visualResource == nil }
                elements.append(AppVisualElement(
                    index: i, kind: v.kind.rawValue, pageIndex: v.pageIndex, bbox: v.bbox,
                    containedElements: v.containedElements,
                    nextSegmentDigest: next.map { TextFingerprint.digest(TextFingerprint.normalize($0.text).prefix(64)) }))
            }
            let d = processor.lastVisualDetection
            let meta = d.map { RegionsMeta(pageCount: $0.pageCount, modelPages: $0.modelPages, analyzedPages: $0.analyzedPages,
                                           candidates: $0.candidates.count, probeSeconds: $0.probeSeconds,
                                           modelLoadSeconds: $0.modelLoadSeconds, modelSeconds: $0.modelSeconds,
                                           skippedReason: $0.skippedReason) }
            let docSegs = doctrine.map { $0.pages.flatMap { $0.segments } }
            let plainSegs = skip ? segs.filter { $0.visualResource == nil } : plainContent.pages.flatMap { $0.segments }
            // Il vincolo del giro sulla catena dell'app: tolti gli elementi «risorsa visiva», il flusso è quello di prima.
            let stripped = segs.filter { $0.visualResource == nil }
            XCTAssertEqual(stripped.map { $0.id }, plainSegs.map { $0.id }, "[visual-app] \(name): ordine degli elementi di testo cambiato")
            XCTAssertEqual(stripped.map { $0.text }, plainSegs.map { $0.text }, "[visual-app] \(name): testo cambiato")
            var dump = AppVisualDump(pdf: name, segments: segs.count, visualElements: elements,
                                     doctrineSegments: docSegs?.count,
                                     doctrineVisualElements: docSegs?.filter { $0.visualResource != nil }.count,
                                     seconds: seconds, secondsWithout: secondsWithout, segmentsWithout: plainSegs.count,
                                     peakMB: peakWith, peakMBWithout: peakWithout, detection: meta)
            dump.granularity = req.granularity
            if let tree = DocumentOpener.quickConsultTreeIfAvailable(document) {
                let placement = QuickVisualPlacement.build(segments: segs, tree: tree)
                dump.quickConsultPlaced = placement.placedCount
                dump.quickConsultOutside = placement.outside
            }
            let stem = (name as NSString).deletingPathExtension
            let dir = (req.outDir + "/" + stem as NSString).deletingLastPathComponent
            try? FileManager.default.createDirectory(atPath: dir, withIntermediateDirectories: true)
            try enc.encode(dump).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).visual_app.json"))
            print(String(format: "[visual-app] %@: segmenti %d (senza %d), risorse visive %d, %.1f s (senza %.1f s), picco %.0f MB (senza %.0f MB)",
                         name, segs.count, plainSegs.count, elements.count, seconds, secondsWithout, peakWith, peakWithout))
            if let snapDir = req.snapshotDir, !elements.isEmpty {
                snapshotVisualElements(content, elements: elements.map { $0.index }, stem: stem, dir: snapDir)
            }
        }
    }

    /// LA LETTURA DELL'APP, completa (giro «uniformità della lettura», 2026-10-16): per ogni PDF della richiesta,
    /// l'elaborazione VERA dell'iPad (`DocumentProcessor`, riconoscimento di tabelle e figure compreso, opzioni
    /// predefinite della catena) e la lettura nella forma della cache (`PackagedReading`: Lettura Continua, Dottrina
    /// Inline, mappa delle pagine, albero della Consultazione Rapida, granularità) con chiavi ordinate — la stessa forma
    /// che il Mac mette nel pacchetto. Granularità e Dottrina come le prepara l'app: 400 con Dottrina e albero per i volumi
    /// normali (importazione), 1.200 senza Dottrina né albero per i volumi enormi (riapertura alleggerita); la richiesta
    /// può fissare `granularity`. Serve a confrontare la lettura dell'iPad con quella del Mac e del runner della rete a
    /// parità di ingressi. Le uscite CONTENGONO TESTO dei volumi: solo nel laboratorio, mai nel repo. `XCTSkip` senza
    /// richiesta (`/tmp/scabo_app_reading_request.json`, stesso formato delle altre).
    func test_appReadingDump_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_APP_READING_REQUEST"]
            ?? "/tmp/scabo_app_reading_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta di lettura dell'app in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let enc = JSONEncoder()
        enc.outputFormatting = [.sortedKeys]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[app-reading] assente, salto: \(path)"); continue
            }
            let url = URL(fileURLWithPath: path)
            let pageCount = CGPDFDocument(url as CFURL)?.numberOfPages ?? 0
            let large = ReadingAssembly.isLarge(pageCount: pageCount)
            let target = req.granularity ?? (large ? ReadingAssembly.largeDocumentGranularity : DEFAULT_GRANULARITY_TARGET)
            let processor = DocumentProcessor()
            let done = expectation(description: "elaborazione \(name)")
            var outcome: DocumentProcessor.Outcome?
            let t0 = Date()
            processor.process(fileURL: url, sourceName: url.lastPathComponent, granularityTarget: target,
                              buildDoctrine: !large, onProgress: { _ in }, completion: { outcome = $0; done.fulfill() })
            wait(for: [done], timeout: 3600)
            guard case .success(let document, let content, let doctrine)? = outcome else {
                XCTFail("[app-reading] \(name): elaborazione non riuscita"); continue
            }
            let reading = PackagedReading(
                content: content,
                pageMap: ReadingAssembly.buildPageMap(document, content: content, doctrineContent: doctrine),
                doctrineContent: large ? nil : doctrine,
                quickConsultTree: large ? nil : ReadingAssembly.quickConsultTreeIfAvailable(document),
                contentTarget: target)
            let stem = (name as NSString).deletingPathExtension
            let file = req.outDir + "/\(stem).app_lettura.json"
            try? FileManager.default.createDirectory(atPath: (file as NSString).deletingLastPathComponent,
                                                     withIntermediateDirectories: true)
            try enc.encode(reading).write(to: URL(fileURLWithPath: file))
            let segs = content.pages.flatMap { $0.segments }
            print(String(format: "[app-reading] %@: %d segmenti (%d pezzi di nota di seguito), Dottrina %@, granularità %d, %.1f s",
                         name, segs.count, segs.filter { $0.role == SemanticCategory.NOTE_CONTINUATION.rawValue }.count,
                         doctrine == nil ? "no" : "sì", target, Date().timeIntervalSince(t0)))
        }
    }

    /// Richiesta del banco della vista di lettura sulle note frazionate (giro «uniformità della lettura», 2026-10-16).
    private struct FractionViewRequest: Codable {
        let corpusDir: String
        let outDir: String
        let pdfs: [String]
        /// Quante note frazionate guardare per volume (equispaziate nel flusso), se `noteIds` non le indica.
        var perVolume: Int? = nil
        /// Le note da guardare, per PDF della lista: id del nodo della nota (senza `#k`).
        var noteIds: [String: [String]]? = nil
    }

    /// LA VISTA DI LETTURA SULLE NOTE FRAZIONATE (giro «uniformità della lettura», 2026-10-16): per ogni PDF della richiesta,
    /// l'elaborazione vera dell'iPad e, per le note frazionate scelte, la Lettura Continua su uno schermo da iPad Air 11"
    /// verticale col primo pezzo in cima: fotografie con lo stile predefinito e con il «Riquadro visivo per le note»
    /// (sul primo e sull'ultimo pezzo), e per ogni elemento dal pezzo prima della nota al pezzo dopo l'ultimo, più il
    /// segmento del richiamo, ciò che VoiceOver legge (etichetta senza e con «Annuncia le note a voce»), se suona il segnale
    /// della nota, le azioni di salto nota-testo e la pagina. Per il giudizio a vista contro la pagina stampata. Le uscite
    /// CONTENGONO TESTO dei volumi: solo nel laboratorio. `XCTSkip` senza richiesta (`/tmp/scabo_fraz_view_request.json`).
    func test_fractionedNotesReadingView_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_FRAZ_VIEW_REQUEST"] ?? "/tmp/scabo_fraz_view_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(FractionViewRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta della vista sulle note frazionate in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let noteRole = SemanticCategory.NOTE.rawValue, contRole = SemanticCategory.NOTE_CONTINUATION.rawValue
        let traits = SystemAppearanceTraits(isDark: false)
        let plainStyle = resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .standard, accent: .standard,
                                             readingGuide: false, noteVisualBox: false, traits: traits)
        let boxStyle = resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .standard, accent: .standard,
                                           readingGuide: false, noteVisualBox: true, traits: traits)
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else { print("[fraz-view] assente, salto: \(path)"); continue }
            let url = URL(fileURLWithPath: path)
            let large = ReadingAssembly.isLarge(pageCount: CGPDFDocument(url as CFURL)?.numberOfPages ?? 0)
            let target = large ? ReadingAssembly.largeDocumentGranularity : DEFAULT_GRANULARITY_TARGET
            let processor = DocumentProcessor()
            let done = expectation(description: "elaborazione \(name)")
            var outcome: DocumentProcessor.Outcome?
            processor.process(fileURL: url, sourceName: url.lastPathComponent, granularityTarget: target,
                              buildDoctrine: !large, onProgress: { _ in }, completion: { outcome = $0; done.fulfill() })
            wait(for: [done], timeout: 3600)
            guard case .success(let document, let content, let doctrine)? = outcome else {
                XCTFail("[fraz-view] \(name): elaborazione non riuscita"); continue
            }
            let pageMap = ReadingAssembly.buildPageMap(document, content: content, doctrineContent: doctrine)
            let segs = content.pages.flatMap { $0.segments }
            let heads = segs.indices.filter { i in
                segs[i].role == noteRole && segs[i].id.hasSuffix("#0") && i + 1 < segs.count && segs[i + 1].role == contRole
            }
            func base(_ id: String) -> String { id.lastIndex(of: "#").map { String(id[..<$0]) } ?? id }
            var chosen: [Int]
            if let wanted = req.noteIds?[name] {
                // Le note indicate: il primo pezzo di una nota frazionata, o una nota intera (giro «pulizia e rifinitura
                // finale del capitolo note», 2026-10-17: si guardano anche le note ricucite o separate che restano intere).
                let headSet = Set(heads)
                chosen = segs.indices.filter { i in
                    (segs[i].role == noteRole || segs[i].role == SemanticCategory.EDITORIAL_NOTE.rawValue)
                        && (headSet.contains(i) || !segs[i].id.contains("#")) && wanted.contains(base(segs[i].id))
                }
            } else {
                let k = min(req.perVolume ?? 3, heads.count)
                chosen = k == 0 ? [] : (0..<k).map { heads[(heads.count - 1) * $0 / max(1, k - 1)] }
                chosen = Array(Set(chosen)).sorted()
            }
            let links = noteCallLinks(segs)
            let size = CGSize(width: 820, height: 1180)
            let window = sceneWindow(CGRect(origin: .zero, size: size))
            let view = ContinuousReadingView(frame: window.bounds)
            window.addSubview(view)
            window.makeKeyAndVisible()
            view.setInitialReadingStyle(plainStyle)
            view.pageProvider = { pageMap[$0] }
            view.render(content)
            view.layoutIfNeeded()
            let stem = (name as NSString).deletingPathExtension
            let baseOut = (req.outDir as NSString).appendingPathComponent(stem)
            try? FileManager.default.createDirectory(atPath: (baseOut as NSString).deletingLastPathComponent,
                                                     withIntermediateDirectories: true)
            func snapshot(_ file: String) {
                view.layoutIfNeeded()
                RunLoop.main.run(until: Date().addingTimeInterval(0.05))
                let image = UIGraphicsImageRenderer(bounds: window.bounds, format: {
                    let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { ctx in
                    UIColor.white.setFill(); ctx.fill(window.bounds)
                    view.layer.render(in: ctx.cgContext)
                }
                try? image.pngData()?.write(to: URL(fileURLWithPath: file))
            }
            var report: [[String: Any]] = []
            for (k, h) in chosen.enumerated() {
                var last = h
                while last + 1 < segs.count, segs[last + 1].role == contRole
                    || (segs[last + 1].role == VISUAL_RESOURCE_ROLE && last + 2 < segs.count && segs[last + 2].role == contRole) {
                    last += 1
                }
                let window0 = max(0, h - 1), window1 = min(segs.count - 1, last + 1)
                var indices = Array(window0...window1)
                if let c = links.callOfNote[h], !indices.contains(c) { indices.insert(c, at: 0) }
                let elements: [[String: Any]] = indices.map { i in
                    [
                        "index": i, "role": segs[i].role, "id": segs[i].id, "page": pageMap[segs[i].id] ?? -1,
                        "label": ReadingSpeech.intendedAccessibilityLabel(for: segs[i], restoreNoteIntro: false),
                        "labelAVoce": ReadingSpeech.intendedAccessibilityLabel(for: segs[i], restoreNoteIntro: true),
                        "segnale": ReadingSpeech.noteSignal(for: segs[i]) != nil,
                        "salti": view.noteJumpActions(forIndex: i).map { $0.name },
                        "chiamata": links.callOfNote[i] ?? -1,
                    ]
                }
                view.applyReadingStyle(plainStyle)
                view.goToElement(atIndex: h, focus: false)
                snapshot(baseOut + "_n\(k)_primo.png")
                view.applyReadingStyle(boxStyle)
                view.goToElement(atIndex: h, focus: false)
                snapshot(baseOut + "_n\(k)_primo_riquadro.png")
                view.goToElement(atIndex: last, focus: false)
                snapshot(baseOut + "_n\(k)_ultimo_riquadro.png")
                report.append(["k": k, "nota": base(segs[h].id), "primo": h, "ultimo": last, "pezzi": last - h + 1,
                               "paginaNota": pageMap[segs[h].id] ?? -1, "richiamo": links.callOfNote[h] ?? -1,
                               "elementi": elements])
            }
            window.isHidden = true
            if let json = try? JSONSerialization.data(withJSONObject: ["pdf": name, "noteFrazionate": heads.count,
                                                                      "guardate": report],
                                                      options: [.prettyPrinted, .sortedKeys]) {
                try? json.write(to: URL(fileURLWithPath: baseOut + "_fraz_vista.json"))
            }
            print("[fraz-view] \(name): \(heads.count) note frazionate, \(chosen.count) guardate")
        }
    }

    /// Fotografie della vista di lettura (iPad 11", verticale) con l'elemento «risorsa visiva» in cima: l'elemento
    /// riquadrato e il testo che lo segue, come li vede chi legge. Più un indice JSON con le etichette lette
    /// (elemento e i tre seguenti): CONTIENE TESTO del volume, quindi solo nel laboratorio, mai nel repo.
    private func snapshotVisualElements(_ content: PaginatedContent, elements: [Int], stem: String, dir: String) {
        let size = CGSize(width: 834, height: 1194)
        let window = sceneWindow(CGRect(origin: .zero, size: size))
        let view = ContinuousReadingView(frame: window.bounds)
        window.addSubview(view)
        window.makeKeyAndVisible()
        view.render(content)
        view.layoutIfNeeded()
        let segs = view.currentSegments
        var index: [[String: Any]] = []
        let base = (dir as NSString).appendingPathComponent(stem)
        try? FileManager.default.createDirectory(atPath: (base as NSString).deletingLastPathComponent, withIntermediateDirectories: true)
        for (k, i) in elements.enumerated() {
            view.goToElement(atIndex: i, focus: false)
            view.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.05))
            // `layer.render`: nel processo di test la finestra non va a schermo e `drawHierarchy` darebbe un'immagine nera.
            let image = UIGraphicsImageRenderer(bounds: window.bounds, format: {
                let f = UIGraphicsImageRendererFormat(); f.scale = 1; return f }()).image { ctx in
                UIColor.systemBackground.setFill(); ctx.fill(window.bounds)
                view.layer.render(in: ctx.cgContext)
            }
            let file = base + "_vr\(k).png"
            try? image.pngData()?.write(to: URL(fileURLWithPath: file))
            let labels = (i..<min(segs.count, i + 4)).map { ReadingSpeech.intendedAccessibilityLabel(for: segs[$0]) }
            index.append(["k": k, "index": i, "page": (segs[i].visualResource?.pageIndex ?? -1) + 1,
                          "kind": segs[i].visualResource?.kind.rawValue ?? "", "labels": labels])
        }
        if let data = try? JSONSerialization.data(withJSONObject: index, options: [.prettyPrinted, .sortedKeys]) {
            try? data.write(to: URL(fileURLWithPath: base + "_vr_indice.json"))
        }
        window.isHidden = true
    }

    /// Pezzo Swift del comando di verifica-fedeltà: per ogni PDF della richiesta,
    /// esegue la pipeline REALE e scrive il `ScabopdfDocument` come JSON (Codable →
    /// testo + struttura) in `outDir` (fuori repo). `XCTSkip` se non c'è richiesta
    /// (così le run di test normali non fanno nulla). L'analisi (PyMuPDF/docling) e
    /// il referto sono il pezzo Python, invocato dal driver dopo questo dump.
    func test_fidelityDump_fromRequest() throws {
        guard let data = FileManager.default.contents(atPath: Self.requestPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta di dump in \(Self.requestPath): comando fidelity non invocato.")
        }
        try? FileManager.default.createDirectory(
            atPath: req.outDir, withIntermediateDirectories: true)
        let extractor = PdfKitExtractor()
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[fidelity-dump] assente, salto: \(path)"); continue
            }
            let extraction = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let doc = buildDocumentFromPdf(extraction, sourceName: name)
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(doc).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).scabopdf.json"))
            // DIAGNOSTICA Mattone A (additiva, solo banco): dump delle righe REALI
            // come le vede `detectFurniture` — il vettore-segnale `summarizeLine`
            // (testo trimmato, yTop in convenzione PDFKit origin-basso, colore
            // dominante) + altezza pagina. Permette di replicare i tre canali della
            // furniture su estrazione PDFKit VERA e decomporre il "perso numerico"
            // in folio vs contenuto-numero, fuori dal processo del Simulator.
            let lines = try enc.encode(lineDump(extraction))
            try lines.write(to: URL(fileURLWithPath: req.outDir + "/\(stem).lines.json"))
            print("[fidelity-dump] \(name): \(doc.structure.count) nodi, \(doc.metadata.pages_pdf) pagine → \(stem).scabopdf.json (+ .lines.json)")
        }
    }

    // MARK: - Dump GEOMETRIA heading (diagnostico, per progettare la fusione posizionale)

    private struct HeadingGeom: Codable {
        let page: Int; let seq: Int   // seq = indice dell'item nella pagina (per l'adiacenza)
        let level: Int; let size: Double; let bold: Bool; let italic: Bool; let color: String
        let x0: Double; let x1: Double; let yTop: Double; let yBottom: Double; let text: String
    }
    private struct HeadingGeomDump: Codable { let pdf: String; let headings: [HeadingGeom] }

    /// Diagnostico (solo banco): per ogni PDF, esegue la STESSA `pageItems` della pipeline reale
    /// (stesso `estimateProfile`/`detectFurniture`/`frontMatterRegionLimit`/`detectApparatus`) e
    /// dumpa, in ordine di lettura, ogni `.heading` con la sua GEOMETRIA (pagina, indice-item,
    /// livello, corpo, stile, x0/x1/yTop/yBottom, testo). Serve a misurare fuori-processo il
    /// predicato di fusione posizionale PRIMA di toccare la produzione. `XCTSkip` senza richiesta.
    func test_headingGeomDump_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_HGEOM_REQUEST"]
            ?? "/tmp/scabo_hgeom_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta hgeom in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let extractor = PdfKitExtractor()
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[hgeom] assente, salto: \(path)"); continue
            }
            let ex = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let profile = estimateProfile(ex)
            let furniture = detectFurniture(ex)
            let fmMax = frontMatterRegionLimit(ex.pageCount)
            let apparatus = detectApparatus(ex, furniture)
            var out: [HeadingGeom] = []
            for page in ex.pages {
                let items = pageItems(page, profile, furniture, fmMax, apparatus)
                for (i, item) in items.enumerated() {
                    if case let .heading(sm, level) = item {
                        out.append(HeadingGeom(
                            page: page.pageIndex, seq: i, level: level, size: sm.fontSize,
                            bold: sm.bold, italic: sm.italic, color: sm.color,
                            x0: sm.x0, x1: sm.x1, yTop: sm.yTop, yBottom: sm.yBottom, text: sm.text))
                    }
                }
            }
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(HeadingGeomDump(pdf: name, headings: out))
                .write(to: URL(fileURLWithPath: req.outDir + "/\(stem).hgeom.json"))
            print("[hgeom] \(name): \(out.count) heading → \(stem).hgeom.json")
        }
    }

    // MARK: - Cache: round-trip del formato corrente, degrado sicuro di quelli superati

    /// Round-trip pieno del formato corrente (albero + mappa pagine PER SEGMENTO, il dato che
    /// alimenta l'indicatore di pagina), e degrado SICURO di una cache superata o corrotta: si
    /// legge `nil` → il documento viene rielaborato, mai un decode forzato o un crash. È ciò che
    /// resta valido della lezione della build 20, ora che la tolleranza al formato 3 è stata
    /// ritirata di proposito (vedi `minReadableCacheFormatVersion`).
    func test_cache_obsoleteFormat_degradesToReprocess_neverCrashes() throws {
        let path = corpusDir + "/" + (try fileDelBanco("v23"))
        guard FileManager.default.fileExists(atPath: path) else { throw XCTSkip("corpus assente") }
        let ex = try PdfKitExtractor().extract(fromUri: URL(fileURLWithPath: path).absoluteString)
        let document = bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: "v23.pdf"), ex).document
        let content = try ContinuousBodyBuilder.bodyPaginatedContent(from: document)
        let tree = buildQuickConsultTree(document)
        let svc = LibraryService.shared
        let id = "test_cache_fmt_\(UUID().uuidString)"
        let url = svc.cacheURLForTesting(forDocumentId: id)
        defer { try? FileManager.default.removeItem(at: url) }

        // 1. Formato CORRENTE: round-trip pieno, con l'albero e con la mappa pagine per SEGMENTO.
        let pageMap = DocumentOpener.buildPageMap(document, content: content)
        svc.writeCache(content, pageMap: pageMap, doctrineContent: nil, quickConsultTree: tree,
                       contentTarget: DEFAULT_GRANULARITY_TARGET, forDocumentId: id)
        let loaded = svc.loadCache(forDocumentId: id)
        XCTAssertNotNil(loaded, "cache del formato corrente leggibile")
        XCTAssertNotNil(loaded?.quickConsultTree, "il formato corrente porta l'albero")
        XCTAssertEqual(loaded?.content.totalSegments, content.totalSegments)
        // La mappa riletta porta lo strato per SEGMENTO (fette `#k` con la loro pagina esatta):
        // è il dato che l'indicatore di pagina consuma, e deve sopravvivere al round-trip.
        let sliceKeys = (loaded?.pageMap.keys.filter { $0.contains("#") }) ?? []
        XCTAssertFalse(sliceKeys.isEmpty, "la mappa in cache porta la pagina per fetta di paragrafo")

        // 2. Declassa il file a un formato SUPERATO (come lo scriveva la build 19).
        var json = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as! [String: Any]
        json["formatVersion"] = 3
        json.removeValue(forKey: "quickConsultTree")
        try JSONSerialization.data(withJSONObject: json).write(to: url)

        // 3. Un formato superato NON è più accettato: si degrada a `nil` → il documento viene
        //    rielaborato UNA volta alla sua prima apertura. La tolleranza storica al formato 3
        //    (installata dopo il crash della build 20) è stata RITIRATA di proposito: la mappa
        //    pagine per segmento non è ricostruibile a cache ferma, e il muro di memoria che
        //    motivava la tolleranza — il render di ~47k etichette vive — non esiste più (reading
        //    view a finestra, estrazione a flusso, modalità leggera per i volumi enormi).
        //    Ciò che questo test continua a garantire è il PUNTO CRITICO di allora: un formato
        //    non leggibile non deve MAI far crashare, deve solo far rielaborare.
        XCTAssertNil(svc.loadCache(forDocumentId: id),
                     "un formato superato si degrada a rielaborazione, non a un decode forzato")

        // 4. E una cache CORROTTA si degrada allo stesso modo, senza eccezioni.
        try Data("{ non è json valido".utf8).write(to: url)
        XCTAssertNil(svc.loadCache(forDocumentId: id), "cache corrotta → nil, mai crash")
    }

    // MARK: - Aggancio note sulla pipeline reale: precisione + non-distruttività

    /// Su v23 (regime SMALLER): l'aggancio produce legami same-page, le note
    /// restano LETTE (presenti) e il piazzamento non perde né duplica testo.
    func test_v23_noteBinding_boundAndNonDestructive() throws {
        let path = corpusDir + "/" + (try fileDelBanco("v23"))
        guard FileManager.default.fileExists(atPath: path) else {
            throw XCTSkip("corpus assente: \(path) (vedi convenzione fixture).")
        }
        let ex = try PdfKitExtractor().extract(fromUri: URL(fileURLWithPath: path).absoluteString)
        let raw = buildDocumentFromPdf(ex, sourceName: "v23.pdf")
        let (placed, stats) = bindAndPlaceNotes(raw, ex)

        // Aggancio: qualche legame nella stessa pagina, nessun cross-page sospetto in eccesso.
        XCTAssertGreaterThan(stats.boundSamePage, 0, "su v23 alcuni richiami si agganciano alla nota della pagina")
        XCTAssertGreaterThan(stats.footnotes, 0, "le note vengono spezzate in voci individuali")
        // Contabilità: ogni nota o è piazzata (breve/lunga), o resta in posizione, o è la coda di un'altra a cui è stata ricucita (dal 28 dicembre 2026
        // qui le note a cavallo di pagina si riconoscono come note, e si ricuciono).
        XCTAssertEqual(stats.placedShort + stats.placedLong + stats.unboundNotes + stats.stitchedAdjacentPage + stats.stitchedCrossPage, stats.footnotes,
                       "ogni nota è contabilizzata: piazzata, in-loco o ricucita alla sua testa")
        // Le note restano LETTE (presenti nella struttura piazzata).
        XCTAssertTrue(placed.structure.contains { $0.type == .NOTE || $0.type == .EDITORIAL_NOTE },
                      "le note sono lette (presenti), non escluse")
        // Non-distruttività: il testo totale non si perde né si duplica (entro tolleranza
        // di separatori/trim del piazzamento).
        func chars(_ d: ScabopdfDocument) -> Int { d.structure.reduce(0) { $0 + ($1.text?.count ?? 0) } }
        let r = Double(chars(raw)), p = Double(chars(placed))
        XCTAssertGreaterThan(p, r * 0.97, "nessuna perdita rilevante di testo nel piazzamento")
        XCTAssertLessThan(p, r * 1.05, "nessuna duplicazione rilevante di testo nel piazzamento")
    }

    // MARK: - Recon marcatore di richiamo sulla pipeline PDFKit REALE (Fase 1b note)

    // Verdetto make-or-break del capitolo NOTE: con cosa PDFKit espone DAVVERO
    // (dimensione span, bbox, testo), il marcatore di richiamo in-corpo è
    // distinguibile? Quattro regimi misurati sulla sorgente (PyMuPDF) e qui
    // VERIFICATI su PDFKit, perché gli strumenti dev-time spezzano/ordinano
    // diversamente (cautela di metodo, Mattone A/B): SMALLER (dim minore),
    // RAISED (stessa dim, apice solo geometria), PAREN (testo "(N)" a dim body),
    // FLAT (cifra incollata stessa dim, indistinguibile = PDFKit cieco).
    // Tutto FUORI repo; il JSON dumpato porta SOLO il marcatore corto + geometria,
    // nessun testo di corpo.

    private struct MarkerSample: Codable {
        let page: Int; let marker: String; let kind: String
        let size: Double; let bodySize: Double; let yDelta: Double
    }
    private struct MarkerRecon: Codable {
        let pdf: String; let pages: Int; let bodySize: Double
        let sizeHistogram: [String: Int]
        let smaller: Int; let raisedSameSize: Int; let flatSameSize: Int; let parenInline: Int
        let noteLines: Int; let adjSame: Int; let adjNext: Int; let adjNone: Int
        let samples: [MarkerSample]
    }

    private static let reNum = try! NSRegularExpression(pattern: "^[0-9]{1,3}$")
    private static let reParNum = try! NSRegularExpression(pattern: "^[\\(\\[]\\s?[0-9]{1,3}\\s?[\\)\\]]$")
    private static let reParInline = try! NSRegularExpression(pattern: "\\(([0-9]{1,3})\\)")
    private static let symMarkers: Set<String> = ["*", "†", "‡", "§", "¶"]

    private func matches(_ re: NSRegularExpression, _ s: String) -> Bool {
        re.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s)) != nil
    }
    /// (kind, numeric-or-symbol value) for a marker-shaped trimmed token, else nil.
    private func markerKind(_ raw: String) -> (String, String)? {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty || t.utf16.count > 5 { return nil }
        if matches(Self.reNum, t) { return ("num", t) }
        if matches(Self.reParNum, t) { return ("paren", t.filter { $0.isNumber }) }
        if Self.symMarkers.contains(t) { return ("sym", t) }
        return nil
    }

    /// Body font size by the Generic's rule (largest 0.5pt bucket with line-count
    /// ≥ half the most frequent — robust to note-heavy volumes).
    private func bodySize(_ ex: PdfExtraction) -> Double {
        var cnt: [Double: Int] = [:]
        for page in ex.pages {
            for line in page.lines {
                let sm = summarizeLine(line)
                if sm.fontSize > 0 {
                    let k = (sm.fontSize * 2).rounded() / 2
                    cnt[k, default: 0] += 1
                }
            }
        }
        let top = cnt.values.max() ?? 0
        var body = 0.0
        for (s, c) in cnt where Double(c) >= Double(top) * 0.5 && s > body { body = s }
        return body
    }

    private func markerRecon(_ ex: PdfExtraction, name: String, pageCap: Int = 400) -> MarkerRecon {
        let body = bodySize(ex)
        let smallTh = 0.80 * body
        var sizeHist: [String: Int] = [:]
        var smaller = 0, raised = 0, flat = 0, paren = 0, noteLines = 0
        var inbodyByPage: [Int: [Int]] = [:]
        var openByPage: [Int: [Int]] = [:]
        var samples: [MarkerSample] = []
        let pages = min(ex.pages.count, pageCap)
        for pi in 0..<pages {
            let page = ex.pages[pi]
            let h = page.height
            for line in page.lines {
                let spans = line.spans.filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
                if spans.isEmpty { continue }
                for s in spans where s.fontSize > 0 {
                    let k = (s.fontSize * 2).rounded() / 2
                    sizeHist[String(format: "%.1f", k), default: 0] += 1
                }
                let bodySpans = spans.filter { abs($0.fontSize - body) <= 0.6 }
                let hasBody = !bodySpans.isEmpty
                // bottom edge (origin bottom-left) of body spans = baseline reference
                let bodyBottom = bodySpans.map { $0.bbox.y }.min() ?? 0
                // ---- in-body markers (line carries body text) ----
                if hasBody {
                    for s in spans {
                        // regime 3: parenthesised (N) inside a body-size span's text
                        if abs(s.fontSize - body) <= 0.6 {
                            let t = s.text
                            let ns = t as NSString
                            for m in Self.reParInline.matches(in: t, range: NSRange(location: 0, length: ns.length)) {
                                paren += 1
                                if let v = Int(ns.substring(with: m.range(at: 1))) {
                                    inbodyByPage[pi, default: []].append(v)
                                }
                            }
                        }
                        guard let mk = markerKind(s.text) else { continue }
                        let yDelta = s.bbox.y - bodyBottom
                        let kind: String
                        if s.fontSize > 0 && s.fontSize <= smallTh {
                            kind = "smaller"; smaller += 1
                        } else if yDelta > 1.0 {
                            kind = "raised"; raised += 1
                        } else {
                            kind = "flat"; flat += 1
                        }
                        if (kind == "smaller" || kind == "raised"), let v = Int(mk.1) {
                            inbodyByPage[pi, default: []].append(v)
                        }
                        if samples.count < 40 {
                            samples.append(MarkerSample(
                                page: pi, marker: mk.1, kind: kind,
                                size: s.fontSize, bodySize: body, yDelta: (yDelta * 100).rounded() / 100))
                        }
                    }
                }
                // ---- note-open markers: small line in the bottom band ----
                let sm = summarizeLine(line)
                if sm.fontSize > 0 && sm.fontSize <= 0.85 * body && sm.yTop < 0.40 * h {
                    noteLines += 1
                    let lead = sm.text.trimmingCharacters(in: .whitespacesAndNewlines)
                    let digits = lead.prefix { $0.isNumber }
                    if let v = Int(digits) { openByPage[pi, default: []].append(v) }
                }
            }
        }
        var adjSame = 0, adjNext = 0, adjNone = 0
        for (pi, vals) in inbodyByPage {
            let here = Set(openByPage[pi] ?? [])
            let next = Set(openByPage[pi + 1] ?? [])
            for v in vals {
                if here.contains(v) { adjSame += 1 }
                else if next.contains(v) { adjNext += 1 }
                else { adjNone += 1 }
            }
        }
        return MarkerRecon(
            pdf: name, pages: pages, bodySize: body, sizeHistogram: sizeHist,
            smaller: smaller, raisedSameSize: raised, flatSameSize: flat, parenInline: paren,
            noteLines: noteLines, adjSame: adjSame, adjNext: adjNext, adjNone: adjNone,
            samples: samples)
    }

    // MARK: - Fedeltà-lettura DOPO il piazzamento note + meccanica dell'aggancio (Fase 3)

    private struct ReadingSegmentDump: Codable {
        let role: String; let lengthCategory: String; let acousticIntro: String; let text: String
    }
    private struct ReadingDump: Codable {
        let pdf: String
        let stats: NotePlacementStats
        let categories: [String: Int]   // istogramma categorie del documento grezzo (rete B)
        let segments: [ReadingSegmentDump]
    }

    /// Esegue la pipeline REALE + aggancio/piazzamento note e dumpa i segmenti di
    /// lettura effettivi (CORPO + note piazzate) + la diagnostica di aggancio, per
    /// misurare la fedeltà-lettura prima/dopo e ispezionare i piazzamenti. Path di
    /// richiesta dedicato; tutto fuori repo. `XCTSkip` senza richiesta.
    func test_readingFidelityDump_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_READING_REQUEST"]
            ?? "/tmp/scabo_reading_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta reading in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let extractor = PdfKitExtractor()
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[reading] assente, salto: \(path)"); continue
            }
            let ex = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let raw = buildDocumentFromPdf(ex, sourceName: name)
            var cats: [String: Int] = [:]
            for n in raw.structure { cats[n.type.rawValue, default: 0] += 1 }
            let placedResult = bindAndPlaceNotes(raw, ex)
            let segments = ContinuousBodyBuilder.bodySegments(from: placedResult.document, granularity: .fine)
            let dump = ReadingDump(
                pdf: name, stats: placedResult.stats, categories: cats,
                segments: segments.map {
                    ReadingSegmentDump(role: $0.role, lengthCategory: $0.lengthCategory,
                                       acousticIntro: $0.acousticIntro, text: $0.text)
                })
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(dump).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).reading.json"))
            let s = placedResult.stats
            let nNote = cats["NOTE", default: 0], nGloss = cats["MARGINAL_GLOSS", default: 0]
            let nBody = cats["BODY", default: 0]
            print("""
                [reading] \(name): segmenti=\(segments.count)  NOTE=\(nNote) MARGINAL_GLOSS=\(nGloss) BODY=\(nBody)
                  aggancio: same-page=\(s.boundSamePage) cross-page=\(s.boundCrossPage) non-agganciati(marker)=\(s.unboundMarkers)
                  piazzate: brevi=\(s.placedShort) lunghe=\(s.placedLong) non-agganciate(in-loco)=\(s.unboundNotes)
                """)
        }
    }

    // MARK: - RETE C — il testo LETTO è un sottoinsieme (a lettere) del testo ESTRATTO
    //
    // Chiude il buco storico della rete A: la rete A confrontava il PRIMA/DOPO di un intervento
    // sulla pipeline, ma non ha mai confrontato il testo LETTO dall'app col testo GREZZO ESTRATTO
    // a basso livello (PDFKit). Questa rete lo fa, per ogni volume della richiesta, in modo
    // deterministico e ON-DEVICE (nessun oracolo esterno): riduce entrambe le parti al MULTISET
    // di LETTERE (ordine, spazi, trattini e cifre-marcatore irrilevanti) e verifica l'invariante
    //
    //     lettere(LETTO) ⊆ lettere(ESTRATTO)
    //
    // cioè l'app NON FABBRICA né DUPLICA mai contenuto: ogni lettera letta viene dall'estrazione.
    // Il verso opposto (ESTRATTO ∖ LETTO) è la FURNITURE rimossa di proposito (testatine, folii,
    // colophon, cifre di richiamo) e NON è un errore: lo si riporta solo per visibilità.
    //
    // NB: questa rete non può — e non deve — cogliere un ERRATA DELLA FONTE (una parola che il PDF
    // stesso non contiene, come "danni" a p. 424 di v16): quella parola non è nell'estrazione
    // perché non è nel PDF, e riprodurre fedelmente la fonte è il principio fondativo del progetto.
    // La fedeltà dell'ESTRAZIONE rispetto al PDF vero (PDFKit vs ground-truth) è un CONTROLLO
    // OFFLINE separato (parità-lettere vs PyMuPDF), verificato letter-perfect su 8 volumi.
    private func letterMultiset(_ text: String) -> [Character: Int] {
        let ligatures: [Character: String] = [
            "ﬁ": "fi", "ﬂ": "fl", "ﬀ": "ff", "ﬃ": "ffi", "ﬄ": "ffl", "ﬅ": "st", "ﬆ": "st"]
        var counts: [Character: Int] = [:]
        for scalarSource in text.precomposedStringWithCanonicalMapping {
            let expanded = ligatures[scalarSource].map(Array.init) ?? [scalarSource]
            for ch in expanded where ch.isLetter {
                for low in String(ch).lowercased() { counts[low, default: 0] += 1 }
            }
        }
        return counts
    }

    /// Rete C: per ogni PDF della richiesta, esegue la pipeline REALE fino ai segmenti di lettura
    /// e verifica che il multiset di lettere del testo LETTO sia un sottoinsieme di quello del
    /// testo ESTRATTO (nessuna lettera fabbricata/duplicata). `XCTSkip` senza richiesta.
    func test_readingSubsetOfExtraction_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_SUBSET_REQUEST"]
            ?? "/tmp/scabo_subset_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta subset in \(reqPath): rete C non invocata.")
        }
        let extractor = PdfKitExtractor()
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[rete-C] assente, salto: \(path)"); continue
            }
            let ex = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let extractedText = ex.pages.flatMap { $0.lines.map { summarizeLine($0).text } }
                .joined(separator: "\n")
            let placed = bindAndPlaceNotes(buildDocumentFromPdf(ex, sourceName: name), ex)
            let readText = ContinuousBodyBuilder.bodySegments(from: placed.document, granularity: .fine)
                .map { $0.text }.joined(separator: " ")
            let extracted = letterMultiset(extractedText)
            let read = letterMultiset(readText)
            var fabricated = 0, furniture = 0
            for (ch, c) in read { fabricated += max(0, c - (extracted[ch] ?? 0)) }
            for (ch, c) in extracted { furniture += max(0, c - (read[ch] ?? 0)) }
            print("[rete-C] \(name): fabbricate(LETTO∖ESTRATTO)=\(fabricated)  furniture(ESTRATTO∖LETTO)=\(furniture)")
            XCTAssertEqual(fabricated, 0,
                "\(name): l'app ha letto \(fabricated) lettere NON presenti nell'estrazione (fabbricazione/duplicazione)")
        }
    }

    /// Esegue il recon marcatore sulla pipeline PDFKit reale per i PDF della
    /// richiesta (path fisso, fuori repo) e scrive un JSON compatto per volume.
    /// `XCTSkip` se non c'è richiesta (le run normali non fanno nulla).
    func test_markerReconDump_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_MARKER_REQUEST"]
            ?? "/tmp/scabo_marker_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta marker in \(reqPath): recon non invocato.")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let extractor = PdfKitExtractor()
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[marker] assente, salto: \(path)"); continue
            }
            let ex = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let recon = markerRecon(ex, name: name)
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(recon).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).markers.json"))
            let total = recon.smaller + recon.raisedSameSize + recon.flatSameSize + recon.parenInline
            print("""
                [marker] \(name): body≈\(recon.bodySize)pt pagine=\(recon.pages)
                  in-corpo: SMALLER=\(recon.smaller) RAISED=\(recon.raisedSameSize) FLAT=\(recon.flatSameSize) PAREN=\(recon.parenInline) (tot \(total))
                  note-lines(settore)=\(recon.noteLines)  ADIACENZA same=\(recon.adjSame) next=\(recon.adjNext) none=\(recon.adjNone)
                """)
        }
    }

    // MARK: - Audit del cerotto anti-"Nota." (falsi "Nota." residui sullo stream finale)

    private struct FalseNotaRecord: Codable {
        let page: Int; let lengthCategory: String; let text: String
    }
    private struct FalseNotaAudit: Codable {
        let pdf: String; let pageCount: Int; let frontMatterLimit: Int
        let profileId: String
        let totalNoteSegs: Int; let falseCount: Int
        let records: [FalseNotaRecord]
    }

    func test_falseNotaAudit_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_AUDIT_REQUEST"]
            ?? "/tmp/scabo_audit_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta audit in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let extractor = PdfKitExtractor()
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else {
                print("[audit] assente, salto: \(path)"); continue
            }
            let ex = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let raw = buildDocumentFromPdf(ex, sourceName: name)
            let placed = bindAndPlaceNotes(raw, ex).document
            var pageById: [String: Int] = [:]
            for n in placed.structure { pageById[n.id] = n.page_index }
            let segments = ContinuousBodyBuilder.bodySegments(from: placed, granularity: .fine)
            var records: [FalseNotaRecord] = []
            var totalNote = 0
            for seg in segments where seg.role == SemanticCategory.NOTE.rawValue {
                totalNote += 1
                if !textOpensWithNoteMarker(seg.text) {
                    records.append(FalseNotaRecord(
                        page: pageById[seg.id] ?? -1,
                        lengthCategory: seg.lengthCategory,
                        text: seg.text))
                }
            }
            let audit = FalseNotaAudit(
                pdf: name, pageCount: ex.pageCount,
                frontMatterLimit: frontMatterRegionLimit(ex.pageCount),
                profileId: placed.profile.profile_id,
                totalNoteSegs: totalNote, falseCount: records.count, records: records)
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(audit).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).falsenota.json"))
            print("[audit] \(name): note-seg=\(totalNote) falsi-Nota=\(records.count)")
        }
    }

    // MARK: - Probe diagnostica: segnale trigger-articolo dei codici (span-level reale)

    private struct ArtProbeSample: Codable {
        let page: Int; let firstSpanSize: Double; let firstSpanBold: Bool
        let lineMean: Double; let firstSpanText: String; let text: String
    }
    private struct ArtProbe: Codable {
        let pdf: String; let bodySize: Double
        let regexMatchLines: Int; let caughtAtThreshold: Int
        let firstSpanSizeHistogram: [String: Int]   // among regex-matching lines
        let samples: [ArtProbeSample]
        let distinctNumbersCaught: Int
    }

    func test_codiciArticleProbe_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_ARTPROBE_REQUEST"]
            ?? "/tmp/scabo_artprobe_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(DumpRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta artprobe in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let artRe = try! NSRegularExpression(
            pattern: "^\\d{1,4}([ -](bis|ter|quater|quinquies|sexies|septies|octies|novies|decies))*([.]\\d+)?[.]\\s*(\\(\\d+\\)\\s*)?[–-]?\\s*[«\"“A-ZÀ-Ù\\[]")
        let numRe = try! NSRegularExpression(pattern: "^\\d{1,4}([ -](bis|ter|quater|quinquies|sexies|septies|octies|novies|decies))*$")
        let extractor = PdfKitExtractor()
        let enc = JSONEncoder(); enc.outputFormatting = [.prettyPrinted]
        for name in req.pdfs {
            let path = req.corpusDir + "/" + name
            guard FileManager.default.fileExists(atPath: path) else { continue }
            let ex = try extractor.extract(fromUri: URL(fileURLWithPath: path).absoluteString)
            let body = estimateProfile(ex).bodySize
            let thr = body * 1.13
            var matchLines = 0, caught = 0
            var hist: [String: Int] = [:]
            var allCaught: [ArtProbeSample] = []
            var nums = Set<String>()
            for page in ex.pages {
                for line in page.lines {
                    let sm = summarizeLine(line)
                    let t = jsTrim(sm.text)
                    let r = NSRange(t.startIndex..<t.endIndex, in: t)
                    guard artRe.firstMatch(in: t, range: r) != nil else { continue }
                    matchLines += 1
                    guard let first = line.spans.first(where: { !$0.text.trimmingCharacters(in: .whitespaces).isEmpty }) else { continue }
                    let key = String(format: "%.1f", first.fontSize)
                    hist[key, default: 0] += 1
                    let ft = jsTrim(first.text)
                    let fr = NSRange(ft.startIndex..<ft.endIndex, in: ft)
                    let firstIsNumber = numRe.firstMatch(in: ft, range: fr) != nil
                    // SEGNALE FINALE on-device: size≥soglia + primo-span numero puro (NO bold: perso col font)
                    if first.fontSize >= thr && firstIsNumber {
                        caught += 1
                        if let m = ft.split(separator: ".").first { nums.insert(String(m)) }
                        allCaught.append(ArtProbeSample(
                            page: page.pageIndex, firstSpanSize: first.fontSize, firstSpanBold: first.bold,
                            lineMean: sm.fontSize, firstSpanText: String(ft.prefix(16)), text: String(t.prefix(50))))
                    }
                }
            }
            // campione SPARSO su tutto il documento (precisione nel corpo profondo, non solo il fronte)
            let stepN = max(1, allCaught.count / 40)
            var samples: [ArtProbeSample] = []
            var k = 0
            while k < allCaught.count { samples.append(allCaught[k]); k += stepN }
            let probe = ArtProbe(
                pdf: name, bodySize: body, regexMatchLines: matchLines, caughtAtThreshold: caught,
                firstSpanSizeHistogram: hist, samples: samples, distinctNumbersCaught: nums.count)
            let stem = (name as NSString).deletingPathExtension
            try enc.encode(probe).write(to: URL(fileURLWithPath: req.outDir + "/\(stem).artprobe.json"))
            print("[artprobe] \(name): body=\(body) regexLines=\(matchLines) caught=\(caught) distinctNums=\(nums.count)")
        }
    }
}

// MARK: - Il pacchetto dal Mac: andata e ritorno (giro «costruzione della linea Mac», 2026-10-16)

extension RealPdfBenchTests {

    private struct PackageRequest: Codable {
        let packages: [String]
        let outDir: String
    }

    private struct PackageRoundTrip: Codable {
        let package: String
        let bytes: Int
        let pageCount: Int
        let segments: Int
        let contentTarget: Int
        let hasDoctrine: Bool
        let hasQuickConsult: Bool
        let headerSeconds: Double
        let bodySeconds: Double
        let adoptSeconds: Double
        let memoryBeforeMB: Double
        let memoryPeakMB: Double
        /// La lettura che l'iPad scrive in cache e riapre è identica a quella del pacchetto (stessi valori).
        let identicalToPackage: Bool
    }

    /// ANDATA E RITORNO DEL PACCHETTO: per ogni pacchetto prodotto dal Mac (`scabomac-officina pacchetto`, fuori dal
    /// repo), la catena di ricezione dell'app — intestazione, controlli di compatibilità, carico, adozione su un libro di
    /// prova con la stessa impronta, cache — e poi la lettura che il lettore riceverebbe aprendo il libro (per i volumi
    /// enormi senza Dottrina né Consultazione, come `DocumentOpener`). Scrive `<nome>.ipad.lettura.json` (stessa codifica
    /// del controllo del Mac, chiavi ordinate) e un referto per pacchetto senza testo, con tempi e picco di memoria.
    /// Stesso meccanismo a file-richiesta: `/tmp/scabo_package_request.json` = {packages, outDir}; `XCTSkip` senza richiesta.
    func test_readingPackageRoundTrip_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_PACKAGE_REQUEST"] ?? "/tmp/scabo_package_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(PackageRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta d'andata e ritorno dei pacchetti in \(reqPath).")
        }
        try? FileManager.default.createDirectory(atPath: req.outDir, withIntermediateDirectories: true)
        let service = LibraryService.shared
        let sorted = JSONEncoder()
        sorted.outputFormatting = [.sortedKeys]
        var reports: [PackageRoundTrip] = []
        for path in req.packages {
            let url = URL(fileURLWithPath: path)
            let name = url.deletingPathExtension().lastPathComponent
            let t0 = Date()
            let (header, _) = try ReadingPackage.readHeader(at: url)
            try ReadingPackage.checkCompatibility(header, readableCacheFormats: ReadingFromMac.readableCacheFormats)
            try ReadingFromMac.checkLargeVolumeGranularity(header)
            let headerSeconds = Date().timeIntervalSince(t0)

            let mem0 = physFootprintMB()
            let peak = PeakBox(mem0)
            let done = DispatchSemaphore(value: 0)
            let stop = PeakBox(0)
            DispatchQueue.global(qos: .utility).async {
                while stop.value == 0 { peak.update(physFootprintMB()); usleep(20_000) }
                done.signal()
            }
            let t1 = Date()
            let bytes = try Data(contentsOf: url)
            let (h2, offset) = try ReadingPackage.readHeader(bytes)
            let body = try ReadingPackage.readBody(bytes, header: h2, payloadOffset: offset)
            let bodySeconds = Date().timeIntervalSince(t1)

            // Il libro che la riceve: stessa impronta, stesse pagine (il PDF non serve: la lettura si adotta così com'è).
            let doc = service.store.addDocument(title: header.source.title, sourceFileName: header.source.fileName,
                                                sourcePageCount: header.source.pageCount)
            defer {
                service.deleteFiles(forDocumentId: doc.id)
                service.store.deleteDocumentFromArchive(id: doc.id)
            }
            service.store.setSourceSha256(id: doc.id, header.source.sha256)
            let t2 = Date()
            XCTAssertNil(ReadingFromMac.adopt(reading: body.reading, header: header, documentId: doc.id), name)
            let cached = try XCTUnwrap(service.loadCache(forDocumentId: doc.id), name)
            let adoptSeconds = Date().timeIntervalSince(t2)
            stop.update(1); done.wait()

            // Ciò che il lettore riceve aprendo il libro (DocumentOpener.open, percorso della cache).
            let large = doc.sourcePageCount > DocumentOpener.LARGE_DOCUMENT_PAGE_THRESHOLD
            XCTAssertTrue(!large || cached.contentTarget == DocumentOpener.LARGE_DOCUMENT_GRANULARITY,
                          "\(name): un volume enorme si apre dalla cache solo a granularità 1.200")
            let opened = PackagedReading(content: cached.content, pageMap: cached.pageMap,
                                         doctrineContent: large ? nil : cached.doctrineContent,
                                         quickConsultTree: large ? nil : cached.quickConsultTree,
                                         contentTarget: cached.contentTarget ?? 0)
            try sorted.encode(opened).write(to: URL(fileURLWithPath: req.outDir + "/\(name).ipad.lettura.json"))
            let identical = opened == body.reading
            XCTAssertTrue(identical, "\(name): la lettura riaperta sull'iPad è quella del pacchetto")
            let segs = cached.content.pages.reduce(0) { $0 + $1.segments.count }
            let r = PackageRoundTrip(package: name, bytes: bytes.count, pageCount: header.source.pageCount, segments: segs,
                                     contentTarget: cached.contentTarget ?? 0, hasDoctrine: opened.doctrineContent != nil,
                                     hasQuickConsult: opened.quickConsultTree != nil, headerSeconds: headerSeconds,
                                     bodySeconds: bodySeconds, adoptSeconds: adoptSeconds, memoryBeforeMB: mem0,
                                     memoryPeakMB: peak.value, identicalToPackage: identical)
            reports.append(r)
            print(String(format: "[pacchetto] %@: %d byte, %d segmenti, intestazione %.3f s, carico %.2f s, adozione %.2f s, memoria %.0f → picco %.0f MB, identica %@",
                         name, bytes.count, segs, headerSeconds, bodySeconds, adoptSeconds, mem0, peak.value, identical ? "sì" : "NO"))
        }
        try sorted.encode(reports).write(to: URL(fileURLWithPath: req.outDir + "/andata_ritorno.json"))
    }
}

// MARK: - La vista di lettura vera, descritta da ciò che espone (giro «fondamenta della lettura per Mac», 2026-11-07)

/// Richiesta del percorso della vista (`/tmp/scabo_descrizioni_request.json`; oppure SCABO_DESCRIZIONI_REQUEST passata come
/// TEST_RUNNER_SCABO_DESCRIZIONI_REQUEST): `{"letture": [{"libro", "lettura", "impronta"}], "outDir", "flussi": ["lc", "di"],
/// "noteAVoce": [false, true]}` (gli ultimi due facoltativi, predefiniti entrambi). `lettura` è la lettura nella forma della
/// cache (`<stem>.lettura.json`), `impronta` lo SHA-256 del PDF d'origine (le cure mirate dei legami nota ↔ richiamo).
private struct ViewDescriptionWalkRequest: Codable {
    struct Book: Codable { let libro: String; let lettura: String; let impronta: String? }
    let letture: [Book]
    let outDir: String
    var flussi: [String]? = nil
    var noteAVoce: [Bool]? = nil
}

/// Registra i segnali che la vista chiede di suonare: nessun suono nei test (un earcon vero fa scattare in Xcode 27 la
/// diagnosi lunga del simulatore).
private final class RecordingSignalPlayer: SignalPlaying {
    var played: [AudioSignal] = []
    func play(_ signal: AudioSignal) { played.append(signal) }
    func playLooping(_ signal: AudioSignal) {}
    func stop(_ signal: AudioSignal) {}
}

extension RealPdfBenchTests {

    /// LA VISTA DI LETTURA VERA, DESCRITTA DA CIÒ CHE ESPONE (giro «fondamenta della lettura per Mac», 2026-11-07): per ogni
    /// lettura della richiesta, il lettore come lo apre l'app (`ContinuousReadingViewController` con il documento in libreria,
    /// la sua impronta e l'impostazione «note annunciate a voce» nelle preferenze), in una finestra della scena dell'app, poi
    /// il libro INTERO percorso senza tasti né VoiceOver: (1) i contenitori, dall'array di accessibilità della radice e dalla
    /// gerarchia delle viste; (2) i rotori che VoiceOver troverebbe risalendo dalla cella, percorsi ciascuno dal primo
    /// all'ultimo con il loro blocco di ricerca (lo stesso che chiama VoiceOver: scorre e materializza la cella bersaglio);
    /// (3) ogni elemento, in ordine, materializzato dalla collezione che ricicla scorrendo una schermata alla volta, letto
    /// dalle sue proprietà di accessibilità (etichetta, valore, tratti, azioni) e messo a fuoco col gancio di VoiceOver
    /// (`accessibilityElementDidBecomeFocused`) in lettura lineare, per sentire quale segnale la vista chiede; (4) dove portano
    /// le azioni di navigazione (salti nota ↔ richiamo, «Salta la risorsa»), eseguendone il gestore vero. Ne esce la
    /// descrizione nella forma del modulo del parlato, da confrontare con quella del Mac (`scabomac-officina
    /// confronta-descrizioni`), più un referto del percorso senza testo (copertura, sigillo, ordine, rotori percorsi e attesi,
    /// lingua di ogni elemento, suggerimenti). Un'anomalia (elementi non descritti, percorso bloccato, contenitori non
    /// sigillati, ordine, rotori interrotti, layout diverso da quello chiesto) fa FALLIRE il banco. NON copre: VoiceOver vero
    /// (né il suo percorso, né le sue pause), gli annunci, la tastiera, la barra, lo split, la Consultazione Rapida, le azioni
    /// che aprono finestre (segnalibro, strumenti, estrazione: solo il nome). Le uscite CONTENGONO TESTO dei volumi: solo nel
    /// laboratorio. `XCTSkip` senza richiesta.
    @objc func test_readingViewDescriptionWalk_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_DESCRIZIONI_REQUEST"] ?? "/tmp/scabo_descrizioni_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(ViewDescriptionWalkRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta di descrizione della vista in \(reqPath).")
        }
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            throw XCTSkip("nessuna scena dell'app: il lettore non andrebbe a schermo")
        }
        let prefs = UserDefaultsKeyValueStore()
        let savedSpoken = getStoredNoteSpokenLabels(prefs)
        defer { setStoredNoteSpokenLabels(prefs, savedSpoken) }
        UIView.setAnimationsEnabled(false)
        defer { UIView.setAnimationsEnabled(true) }
        let store = LibraryService.shared.store
        for book in req.letture {
            let reading = try JSONDecoder().decode(PackagedReading.self, from: Data(contentsOf: URL(fileURLWithPath: book.lettura)))
            let pages = reading.pageMap.values.max() ?? 0
            let doc = store.addDocument(title: "Descrizione della vista", sourceFileName: "descrizione.pdf",
                                        sourcePageCount: pages, sourceSha256: book.impronta)
            defer { store.deleteDocumentFromArchive(id: doc.id) }
            for spoken in req.noteAVoce ?? [false, true] {
                setStoredNoteSpokenLabels(prefs, spoken)
                for flow in req.flussi ?? ["lc", "di"] where flow == "lc" || reading.doctrineContent != nil {
                    try autoreleasepool {
                        let t0 = Date()
                        let (description, walk) = try walkReadingView(
                            reading: reading, documentId: doc.id, pages: pages, flow: flow, book: book.libro, scene: scene)
                        let base = req.outDir + "/\(book.libro).\(flow).n\(spoken ? 1 : 0)"
                        try FileManager.default.createDirectory(atPath: (base as NSString).deletingLastPathComponent,
                                                                withIntermediateDirectories: true)
                        try description.encoded().write(to: URL(fileURLWithPath: base + ".jsonl"))
                        var report = walk
                        report["secondi"] = (Date().timeIntervalSince(t0) * 10).rounded() / 10
                        try JSONSerialization.data(withJSONObject: report, options: [.sortedKeys, .prettyPrinted])
                            .write(to: URL(fileURLWithPath: base + ".percorso.json"))
                        print(String(format: "[vista] %@ %@ n%d: %d elementi, %.1f s", book.libro, flow, spoken ? 1 : 0,
                                     description.elements.count, Date().timeIntervalSince(t0)))
                    }
                }
            }
        }
    }

    /// Il codice neutro di un rotore di UIKit (il vocabolario di `ReadingRotor.code`, ricostruito qui dal lato UIKit).
    private func neutralRotorCode(_ rotor: UIAccessibilityCustomRotor) -> String {
        switch rotor.systemRotorType {
        case .heading: return "titoli"
        case .headingLevel1: return "titoli-1"
        case .headingLevel2: return "titoli-2"
        case .headingLevel3: return "titoli-3"
        case .headingLevel4: return "titoli-4"
        case .headingLevel5: return "titoli-5"
        case .headingLevel6: return "titoli-6"
        case .table: return "tabelle"
        case .image: return "immagini"
        case .none: return rotor.name == "Risultati della ricerca" ? "risultati-ricerca" : "rotore «\(rotor.name)»"
        default: return "rotore di sistema \(rotor.systemRotorType.rawValue)"
        }
    }

    /// Il ruolo neutro dai tratti UIKit (il vocabolario di `ReadingElementRole`, ricostruito qui dal lato UIKit).
    private func neutralRole(_ traits: UIAccessibilityTraits) -> String {
        traits == .staticText ? "testo statico" : "tratti \(String(traits.rawValue, radix: 16))"
    }

    /// Un flusso del lettore vero, percorso per intero (vedi `test_readingViewDescriptionWalk_fromRequest`).
    private func walkReadingView(
        reading: PackagedReading, documentId: String, pages: Int, flow: String, book: String, scene: UIWindowScene
    ) throws -> (ReadingDescription, [String: Any]) {
        let quiet = RecordingSignalPlayer()
        let pageMap = reading.pageMap
        let vc = ContinuousReadingViewController(
            content: reading.content, sourceName: "Descrizione della vista", documentId: documentId,
            initialReadingPosition: 0, sourcePageCount: pages, showOriginalPages: false,
            sourcePage: { id in pageMap[id] ?? pageMap[ContinuousReadingView.baseNodeId(id)] },
            doctrineContent: reading.doctrineContent, quickConsultTree: reading.quickConsultTree, signalPlayer: quiet)
        let window = UIWindow(windowScene: scene)
        window.rootViewController = vc
        window.makeKeyAndVisible()
        defer { window.isHidden = true; window.rootViewController = nil }
        vc.view.layoutIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.15))
        if flow == "di" {
            vc.switchLayoutForTesting(to: .doctrine)
            vc.view.layoutIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.1))
        }
        // Il flusso che la vista ha davvero (non quello chiesto): un cambio di Layout fallito non passa per buono.
        let activeLayout = vc.currentLayoutForTesting
        let layoutCode: String = activeLayout == .doctrine ? ReadingLayoutCode.doctrineInline.rawValue
            : (activeLayout == .continuous ? ReadingLayoutCode.continuousReading.rawValue : "layout \(activeLayout.rawValue)")
        let text = vc.textContainerForTesting
        let spy = RecordingSignalPlayer()
        text.signalPlayer = spy
        guard let cv = text.subviews.compactMap({ $0 as? UICollectionView }).first else {
            XCTFail("[vista] \(book): nessuna collezione nel contenitore del testo")
            throw XCTSkip("contenitore del testo senza collezione")
        }
        // (1) I contenitori: la radice espone SOLO il contenitore del testo (il sigillo, LAYER2 § 2.3), che è un contenitore
        // e non un elemento; la barra è un oggetto distinto, fuori dall'array della radice.
        let rootElements = (vc.view.accessibilityElements ?? []).map { $0 as AnyObject }
        let bar = vc.interfaceContainerForTesting
        let rootIsTextOnly = rootElements.count == 1 && rootElements[0] === text
        let containersOK = rootIsTextOnly && !text.isAccessibilityElement && !cv.isAccessibilityElement
            && !rootElements.contains { $0 === bar } && cv.isDescendant(of: text) && !text.isDescendant(of: bar)
        let n = cv.numberOfItems(inSection: 0)
        func materialize(_ i: Int) -> SegmentCell? {
            let ip = IndexPath(item: i, section: 0)
            cv.scrollToItem(at: ip, at: .top, animated: false)
            cv.layoutIfNeeded()
            return cv.cellForItem(at: ip) as? SegmentCell
        }
        // (2) I rotori che VoiceOver trova risalendo dalla prima cella, ognuno percorso con il suo blocco di ricerca.
        var installed: [UIAccessibilityCustomRotor] = []
        if n > 0, let first = materialize(0) {
            var v: UIView? = first
            while let cur = v { installed += cur.accessibilityCustomRotors ?? []; v = cur.superview }
        }
        let codes = installed.map(neutralRotorCode)
        var membership: [Int: [String]] = [:]
        var rotorCounts: [String: Int] = [:]
        var rotorIncomplete: [String] = []
        for (rotor, code) in zip(installed, codes) {
            var members: [Int] = []
            if n > 1, let second = materialize(1) {
                let p = UIAccessibilityCustomRotorSearchPredicate()
                p.searchDirection = .previous
                p.currentItem = UIAccessibilityCustomRotorItemResult(targetElement: second, targetRange: nil)
                if let cell = rotor.itemSearchBlock(p)?.targetElement as? SegmentCell, cell.readingIndex == 0 { members.append(0) }
            }
            if n > 0, var current = materialize(0) {
                while members.count <= n {
                    let p = UIAccessibilityCustomRotorSearchPredicate()
                    p.searchDirection = .next
                    p.currentItem = UIAccessibilityCustomRotorItemResult(targetElement: current, targetRange: nil)
                    guard let result = rotor.itemSearchBlock(p) else { break }
                    guard let cell = result.targetElement as? SegmentCell, cell.readingIndex > (members.last ?? -1) else {
                        rotorIncomplete.append(code); break
                    }
                    members.append(cell.readingIndex)
                    current = cell
                }
            }
            rotorCounts[code] = members.count
            for m in members { membership[m, default: []].append(code) }
        }
        // Quanti elementi ogni rotore dovrebbe raggiungere secondo il modello della vista: un rotore che si ferma prima della
        // fine (una cella che non si materializza) è un rotore interrotto, non un libro con meno titoli.
        var expected: [String: Int] = ["titoli": text.headingIndex.count]
        for h in text.headingIndex { expected["titoli-\(h.level)", default: 0] += 1 }
        for v in text.visualIndex { expected[v.kind == .table ? "tabelle" : "immagini", default: 0] += 1 }
        for code in codes where (rotorCounts[code] ?? 0) != (expected[code] ?? 0) && !rotorIncomplete.contains(code) {
            rotorIncomplete.append(code)
        }
        // (3) Ogni elemento, in ordine, dalla cella materializzata; il fuoco in lettura lineare dal primo all'ultimo.
        _ = materialize(0)
        struct Seen { var segmentId: String; var label: String; var value: String?; var role: String; var signal: String?
                      var actions: [String]; var inText: Bool }
        var seen: [Seen] = []
        seen.reserveCapacity(n)
        var next = 0, screens = 0, orderOK = true, lastMaxY = -CGFloat.infinity, stuck = false
        var otherLanguage = 0, foreignParagraphs = 0, withHint = 0, attributedDiffers = 0
        while next < n {
            screens += 1
            if screens > 4 * n + 100 { stuck = true; break }
            let visible = Set(cv.indexPathsForVisibleItems.map(\.item))
            guard visible.contains(next) else {
                if materialize(next) == nil { stuck = true; break }
                continue
            }
            while next < n, visible.contains(next), let cell = cv.cellForItem(at: IndexPath(item: next, section: 0)) as? SegmentCell {
                if cell.frame.minY < lastMaxY - 0.5 { orderOK = false }
                lastMaxY = cell.frame.maxY
                spy.played.removeAll()
                cell.accessibilityElementDidBecomeFocused()
                // La lingua attesa delle parole del libro: la sua, o quella di un capoverso intero in un'altra lingua (decisione 55); l'elemento e le
                // parole dell'app restano in italiano (decisione 59).
                let expectedLanguage = text.language(ofElementAt: next)
                let foreign = Set(spokenRuns(of: cell).map(\.language)).subtracting(["it"])
                let hasBookWords = cell.segment.map { ReadingSpeech.pieces(for: $0).contains(where: \.isBook) } ?? false
                if cell.accessibilityLanguage != "it" || foreign != (expectedLanguage != "it" && hasBookWords ? [expectedLanguage] : []) { otherLanguage += 1 }
                if expectedLanguage != text.contentLanguage { foreignParagraphs += 1 }
                if cell.accessibilityHint != nil { withHint += 1 }
                if let attributed = cell.accessibilityAttributedLabel, attributed.string != (cell.accessibilityLabel ?? "") {
                    attributedDiffers += 1
                }
                seen.append(Seen(
                    segmentId: cell.segment?.id ?? "", label: cell.accessibilityLabel ?? "", value: cell.accessibilityValue,
                    role: neutralRole(cell.accessibilityTraits), signal: ReadingElementDescription.signalCode(spy.played),
                    actions: (cell.accessibilityCustomActions ?? []).map(\.name),
                    inText: containersOK && cell.isAccessibilityElement && cell.isDescendant(of: cv) && !cell.isDescendant(of: bar)))
                next += 1
            }
            if next < n, materialize(next) == nil { stuck = true; break }
        }
        // (4) Dove portano le azioni di navigazione (salti nota ↔ richiamo, «Salta la risorsa»): si ESEGUE il gestore vero
        // dell'azione, partendo dall'elemento stesso, e si legge dove la vista ha portato la lettura. Le altre azioni (che
        // aprono finestre) non si eseguono: nessun bersaglio.
        var targets: [[Int?]] = seen.map { Array(repeating: nil, count: $0.actions.count) }
        var executed = 0
        for i in seen.indices where seen[i].actions.contains(where: { $0.hasPrefix("Vai ") || $0.hasPrefix("Salta ") }) {
            guard let cell = materialize(i) else { stuck = true; break }
            let actions = cell.accessibilityCustomActions ?? []
            for (k, action) in actions.enumerated() where action.name.hasPrefix("Vai ") || action.name.hasPrefix("Salta ") {
                text.goToElement(atIndex: i, focus: false)
                _ = action.actionHandler?(action)
                if k < targets[i].count { targets[i][k] = text.currentReadingElementIndex }
                executed += 1
            }
        }
        let elements = seen.enumerated().map { i, s in
            ReadingElementDescription(
                index: i, segmentId: s.segmentId, spokenText: s.label, value: s.value, role: s.role,
                headingLevel: (membership[i] ?? []).compactMap { $0.hasPrefix("titoli-") ? Int($0.dropFirst("titoli-".count)) : nil }.first,
                signal: s.signal, rotors: membership[i] ?? [], actions: s.actions, actionTargets: targets[i],
                container: s.inText ? "testo" : "fuori dal contenitore del testo")
        }
        let header = ReadingDescriptionHeader(
            book: book, layout: layoutCode, noteSpokenLabels: text.currentReadingStyle?.noteSpokenLabels ?? false,
            voiceOverRunning: UIAccessibility.isVoiceOverRunning, elementCount: n, rotors: codes)
        let wanted = flow == "di" ? LayoutId.doctrine : LayoutId.continuous
        // Le anomalie del percorso fanno fallire il banco: una corsa con un'anomalia non è una corsa verde.
        XCTAssertEqual(elements.count, n, "[vista] \(book) \(flow): elementi descritti")
        XCTAssertFalse(stuck, "[vista] \(book) \(flow): percorso bloccato")
        XCTAssertTrue(containersOK, "[vista] \(book) \(flow): contenitori non sigillati")
        XCTAssertTrue(orderOK, "[vista] \(book) \(flow): ordine verticale")
        XCTAssertTrue(rotorIncomplete.isEmpty, "[vista] \(book) \(flow): rotori interrotti \(rotorIncomplete)")
        XCTAssertEqual(activeLayout, wanted, "[vista] \(book) \(flow): layout attivo")
        let walk: [String: Any] = [
            "libro": book, "flusso": flow, "elementi": n, "descritti": elements.count, "schermate": screens,
            "bloccato": stuck, "ordineVerticale": orderOK, "contenitoriSigillati": containersOK,
            "rotoriPercorsi": rotorCounts, "rotoriAttesi": expected, "rotoriInterrotti": rotorIncomplete,
            "linguaDellaVista": text.contentLanguage, "elementiInAltraLingua": otherLanguage, "capoversiInAltraLingua": foreignParagraphs,
            "elementiConSuggerimento": withHint, "etichetteAttribuiteDiverse": attributedDiffers,
            "azioniDiNavigazioneEseguite": executed, "layoutAttivo": activeLayout.rawValue, "layoutChiesto": wanted.rawValue,
        ]
        return (ReadingDescription(header: header, elements: elements), walk)
    }
}

// MARK: - I fermi della libreria sul filo principale (giro «prove rifatte e granularità», 2026-11-10)

/// I tre lavori della libreria condivisa che il giro «prove della tappa A» ha misurato sul filo principale (la registrazione
/// dopo l'importazione, la scrittura della cache alla prima riapertura di un volume enorme, il riancoraggio di un libro già
/// letto), sull'iPad simulato: la versione sincrona di prima contro quella fuori dal filo principale, sulla lettura vera del
/// volume più grande (richiesta con i percorsi del laboratorio: `SCABO_FERMI_REQUEST`, o `TEST_RUNNER_SCABO_FERMI_REQUEST`
/// da xcodebuild). Una sentinella su un filo a parte manda un blocco al filo principale ogni 10 ms e annota quanto aspetta:
/// il fermo più lungo è la misura. Nessun testo: tempi. `XCTSkip` senza richiesta.
extension RealPdfBenchTests {
    private struct FermiRequest: Codable { let lettura: String; let documento: String; let pdf: String; let out: String }

    /// La sentinella del filo principale: il fermo più lungo visto mentre è accesa.
    private final class Sentinella: @unchecked Sendable {
        private let lock = NSLock()
        private var massimo: TimeInterval = 0
        private var accesa = true
        func avvia() {
            Thread {
                while self.isAccesa {
                    let t0 = Date(); let s = DispatchSemaphore(value: 0)
                    DispatchQueue.main.async { s.signal() }
                    s.wait()
                    let attesa = Date().timeIntervalSince(t0)
                    self.lock.lock(); self.massimo = max(self.massimo, attesa); self.lock.unlock()
                    Thread.sleep(forTimeInterval: 0.01)
                }
            }.start()
        }
        var isAccesa: Bool { lock.lock(); defer { lock.unlock() }; return accesa }
        func ferma() -> TimeInterval { lock.lock(); accesa = false; let m = massimo; lock.unlock(); return m }
    }

    func test_libraryMainThreadStalls_fromRequest() throws {
        let reqPath = ProcessInfo.processInfo.environment["SCABO_FERMI_REQUEST"] ?? "/tmp/scabo_fermi_request.json"
        guard let data = FileManager.default.contents(atPath: reqPath),
              let req = try? JSONDecoder().decode(FermiRequest.self, from: data) else {
            throw XCTSkip("nessuna richiesta dei fermi della libreria in \(reqPath).")
        }
        let lettura = try JSONDecoder().decode(PackagedReading.self, from: Data(contentsOf: URL(fileURLWithPath: req.lettura)))
        let documento = try JSONDecoder().decode(ScabopdfDocument.self, from: Data(contentsOf: URL(fileURLWithPath: req.documento)))
        let pdf = URL(fileURLWithPath: req.pdf)
        let sha = try DocumentFingerprint.sha256Hex(ofFileAt: pdf)
        let segmenti = lettura.content.pages.flatMap { $0.segments }
        let ultimo = segmenti.count - 1
        var esiti: [String: Double] = ["elementi": Double(segmenti.count)]

        func libreria() -> (LibraryService, URL) {
            let r = FileManager.default.temporaryDirectory.appendingPathComponent("fermi-\(UUID().uuidString)", isDirectory: true)
            return (LibraryService(rootDirectory: r, prefs: InMemoryKeyValueStore()), r)
        }
        func copia() throws -> URL {
            let u = FileManager.default.temporaryDirectory.appendingPathComponent("fermi-\(UUID().uuidString).pdf")
            try FileManager.default.copyItem(at: pdf, to: u); return u
        }
        func posizione(_ s: LibraryService, _ id: String) {
            let idx = ContentAnchorIndex(segments: segmenti)
            s.store.updateReadingPosition(id: id, position: ultimo, anchor: idx.anchor(forIndex: ultimo))
        }

        // PRIMA: le versioni sincrone, sul filo principale (il fermo è la durata della chiamata).
        let (a, ra) = libreria(); defer { try? FileManager.default.removeItem(at: ra) }
        let ca = try copia(); defer { try? FileManager.default.removeItem(at: ca) }
        var t0 = Date()
        let regA = a.registerImported(document: documento, content: lettura.content, doctrineContent: lettura.doctrineContent,
                                      sourceName: "volume.pdf", localCopy: ca, isAkn: false, sha256: sha,
                                      visualResourcesSkipped: nil, destination: nil)
        esiti["prima_registrazione_s"] = Date().timeIntervalSince(t0)
        posizione(a, regA.document.id)
        t0 = Date()
        a.storeProcessedReading(documentId: regA.document.id, document: documento, content: lettura.content,
                                doctrineContent: nil, large: true, target: ReadingAssembly.largeDocumentGranularity,
                                visualResourcesSkipped: nil)
        esiti["prima_cache_s"] = Date().timeIntervalSince(t0)
        t0 = Date()
        _ = a.reanchorAfterProcessing(documentId: regA.document.id, content: lettura.content)
        esiti["prima_riancoraggio_s"] = Date().timeIntervalSince(t0)

        // DOPO: le versioni fuori dal filo principale; il fermo è quello che la sentinella vede.
        let (b, rb) = libreria(); defer { try? FileManager.default.removeItem(at: rb) }
        let cb = try copia(); defer { try? FileManager.default.removeItem(at: cb) }
        func misura(_ nome: String, _ corpo: (@escaping () -> Void) -> Void) {
            let s = Sentinella(); s.avvia()
            let e = expectation(description: nome)
            let t = Date()
            corpo { e.fulfill() }
            wait(for: [e], timeout: 300)
            esiti["dopo_\(nome)_durata_s"] = Date().timeIntervalSince(t)
            esiti["dopo_\(nome)_fermo_massimo_s"] = s.ferma()
        }
        var idB = ""
        misura("registrazione") { fatto in
            b.registerImportedOffMain(document: documento, content: lettura.content, doctrineContent: lettura.doctrineContent,
                                      sourceName: "volume.pdf", localCopy: cb, isAkn: false, sha256: sha,
                                      visualResourcesSkipped: nil, destination: nil) { r in idB = r.document.id; fatto() }
        }
        posizione(b, idB)
        misura("cache") { fatto in
            b.storeProcessedReadingOffMain(documentId: idB, document: documento, content: lettura.content, doctrineContent: nil,
                                           large: true, target: ReadingAssembly.largeDocumentGranularity,
                                           visualResourcesSkipped: nil) { _ in fatto() }
        }
        misura("riancoraggio") { fatto in
            b.reanchorAfterProcessingOffMain(documentId: idB, content: lettura.content) { _ in fatto() }
        }
        // Lo stesso esito: la posizione ritrovata è la stessa, e la cache è la stessa.
        XCTAssertEqual(a.store.document(id: regA.document.id)?.readingPosition, b.store.document(id: idB)?.readingPosition)
        XCTAssertEqual(a.loadCache(forDocumentId: regA.document.id)?.content, b.loadCache(forDocumentId: idB)?.content)
        let json = try JSONSerialization.data(withJSONObject: esiti, options: [.sortedKeys])
        try json.write(to: URL(fileURLWithPath: req.out))
        print("RISULTATO fermi_libreria \(String(decoding: json, as: UTF8.self))")
    }
}
