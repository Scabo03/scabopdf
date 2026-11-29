//
//  scabomac-officina — riga di comando dell'officina Mac per le reti e il banco (giro «costruzione della linea
//  Mac», 2026-10-16). NON entra nell'app: l'app collega solo la libreria ScaboMacKit. Le uscite vanno nel laboratorio
//  fuori repo (contengono il testo dei volumi quando lo contengono gli artefatti del banco).
//
//    scabomac-officina fusore-caso --casi FILE.json --base DIR --out DIR [--caso ID]
//        Esegue i casi del banco (`casi.json`, formato del fusore Python) con il fusore SWIFT di ScaboCore: legge
//        `<base>/artifacts/<stem>.scabopdf.json|.extraction.json` e i verdetti delle cartelle del caso, scrive
//        `<out>/<id>/document_fuso.json|extraction_fusa.json`, `operazioni.json` e `referto_fusione.txt`.
//    scabomac-officina confronta-fusi --tipo documento|estrazione --a FILE --b FILE
//        Decodifica due artefatti fusi (per esempio Python e Swift) e dice se sono identici come dati; se no, dove
//        (id dei nodi o pagine e righe), mai il testo.
//    scabomac-officina catena --lista LISTA.json --corpus DIR --out DIR [--politica giro|spenta|banco] [--granularita N]
//                             [--estrazioni DIR] [--regioni DIR] [--solo STEM] [--salva-catture DIR] [--lettura]
//                             [--scansioni apple|glm|xiaomi [--via v1|v5|v2] [--pesi-glm DIR] [--pesi-xiaomi DIR] [--banco-pagine DIR] [--cache-glm DIR]]
//        La catena DEL MAC (quella dell'app: MacProcessor) sui volumi della lista: dal vivo (estrazione PDFKit di macOS,
//        modello d'impaginazione sul Mac) oppure, con `--estrazioni`/`--regioni`, dalle catture di un simulatore (stesso
//        formato del banco). Scrive per volume `<stem>.rv.reading.json` (lettura completa, risorse visive comprese) e
//        `<stem>.reading.json` (senza gli elementi «risorsa visiva»), nel formato del runner della rete, più
//        `<stem>.officina.json` (referto dell'innesto, privo di testo) e una riga di riepilogo per volume. Con
//        `--salva-catture` scrive anche l'estrazione di PDFKit di macOS (`<stem>.extraction.json`) e le regioni del
//        modello sul Mac (`<stem>.regions.json`), nel formato delle catture del simulatore (confronto canonico). Con
//        `--lettura` scrive anche `<stem>.lettura.json`: la lettura INTERA nella forma della cache dell'iPad (i due flussi,
//        la mappa delle pagine, l'albero, la granularità; chiavi ordinate), per il confronto byte per byte con la lettura
//        che l'iPad prepara da sé (giro «uniformità della lettura», 2026-10-16).
//        Solo laboratorio (giro 2 del banco OCR, 2026-11-19, docs/BANCO_OCR.md § 17.1), con `--scansioni`: `--osserva DIR` scrive i
//        punti d'osservazione della cascata (per pagina letta `<DIR>/<stem>/o<N>.json`: righe grezze, tabelle di Apple, regioni di
//        Heron, righe ordinate, testo di GLM, righe dopo la guardia; per libro `<stem>.extraction.json`, `<stem>.grezzo.json`,
//        `<stem>.note.json`, dal 2026-11-28 anche `<stem>.guardia.json`, l'esito della guardia delle risorse visive per regione, e
//        `<stem>.candidate.json`, le candidate delle pagine lette); `--variante classica,senza-guardia,guardia-larga,codici,sillabate` accende le varianti sperimentali;
//        `--tabelle heron|apple|tutte` passa alla catena come tabelle le regioni viste da Heron o dalla richiesta di Apple (due
//        passate); `--modello-impaginazione FILE.mlmodelc` usa un altro modello d'impaginazione della famiglia di Heron (per esempio
//        docling-layout-egret convertito). Tutto spento di serie: senza questi argomenti la catena è quella dell'app.
//        Giro «migliorie del banco nelle app» (2026-11-21): `--senza tutte|tabelle,...` spegne le migliorie della via delle scansioni
//        (`MiglioriScansioni`, accese di serie come nell'app): con `--senza tutte` la via è quella di prima del giro, al byte.
//    scabomac-officina pacchetto --pdf FILE.pdf --out FILE.scabolettura [--politica giro|spenta|banco]
//        Prepara e scrive il pacchetto della lettura come l'app (senza annotazioni).
//    scabomac-officina verdetti-confronta --pdf VOLUME.pdf --dir CARTELLA --prefisso P
//        Confronta i verdetti DAL VIVO del modulo (`analyzeWithRegionTexts` sulla pagina del volume intero, sul Mac) con i
//        verdetti su file del laboratorio (`<P>NNN.pdf.json`): etichette, ordini, riquadri e testo normalizzato per pagina.
//    scabomac-officina descrivi --libri LIBRI.json --out DIR [--voiceover]
//        La DESCRIZIONE di ogni elemento con la fonte unica del parlato (ScaboCore `ReadingSpeech`, giro «fondamenta della
//        lettura per Mac», 2026-11-07) per ogni lettura della lista (`{"letture": [{"libro", "lettura", "impronta"}]}`, la
//        lettura nella forma della cache, `<stem>.lettura.json`): `<out>/<libro>.<lc|di>.<n0|n1>.jsonl`, Lettura Continua e
//        Dottrina Inline, «note annunciate a voce» spenta e accesa. È la rete sul parlato (`rete_parlato.sh`).
//    Con `catena … --descrizioni DIR` la catena del Mac scrive anche le descrizioni della sua lettura (impronta presa
//        dall'estrazione): la parte del Mac nel confronto automatico con la vista dell'iPad.
//    scabomac-officina confronta-descrizioni --a FILE|CARTELLA --b FILE|CARTELLA [--nomi PRIMA,SECONDA] [--testo] [--al-byte]
//                                            [--dettagli N]
//        IL CONFRONTO AUTOMATICO di due letture dello stesso libro (ScaboCore `ReadingDescriptionComparison`): per ogni
//        descrizione (`.jsonl`; due cartelle si confrontano file per file, per percorso), coincidono o no, e se no la prima
//        divergenza col suo tipo (elemento mancante o in più, testo pronunciato, valore, ruolo, livello, segnale, rotore,
//        azione, contenitore, testata) e i conteggi per tipo. Senza `--testo` i testi si dicono per lunghezza e impronta,
//        mai col loro testo. Con `--al-byte` anche due file uguali nel contenuto ma diversi nei byte sono rossi. Uscita 0
//        se tutte coincidono, 1 se no.
//

import Foundation
import PDFKit
import ScaboChain
import ScaboCore
import ScaboMacKit
import ScaboPageStructure

func arg(_ name: String) -> String? {
    let a = CommandLine.arguments
    guard let i = a.firstIndex(of: "--" + name), i + 1 < a.count else { return nil }
    return a[i + 1]
}
func fail(_ msg: String, code: Int32 = 2) -> Never {
    FileHandle.standardError.write((msg + "\n").data(using: .utf8)!)
    exit(code)
}
func say(_ msg: String) { print(msg); fflush(stdout) }   // riga per riga anche se l'uscita va in un file

let encoder: JSONEncoder = { let e = JSONEncoder(); e.outputFormatting = [.sortedKeys]; return e }()

func describe(_ op: FusoreOperation) -> [String: Any] {
    switch op {
    case .relabel(let node, let from, let to, let reason): return ["op": "relabel", "node": node, "from": from, "to": to, "reason": reason]
    case .merge(let head, let tail, let reason): return ["op": "merge", "head": head, "tail": tail, "reason": reason]
    case .split(let node, let at, let h, let t, let minted, let reason):
        return ["op": "split", "node": node, "at_char": at, "head_type": h, "tail_type": t, "minted": minted, "reason": reason]
    case .stitchMultipage(let a, let b, let n, let from):
        return ["op": "stitch_multipage", "page_a": a, "page_b": b, "lines_moved": n, "from_index": from]
    case .reorderPage(let page, let lines, let moved): return ["op": "reorder_page", "page": page, "lines": lines, "moved": moved]
    }
}

func writeOps(_ ops: [FusoreOperation], _ referto: [String], to dir: URL) throws {
    let data = try JSONSerialization.data(withJSONObject: ops.map(describe), options: [.sortedKeys])
    try data.write(to: dir.appendingPathComponent("operazioni.json"))
    try (referto.joined(separator: "\n") + "\n").write(to: dir.appendingPathComponent("referto_fusione.txt"), atomically: true, encoding: .utf8)
}

let mode = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : ""

switch mode {
case "fusore-caso":
    guard let casiPath = arg("casi"), let basePath = arg("base"), let outPath = arg("out") else {
        fail("uso: fusore-caso --casi FILE.json --base DIR --out DIR [--caso ID]")
    }
    let specs: [BenchCase]
    do { specs = try JSONDecoder().decode([BenchCase].self, from: Data(contentsOf: URL(fileURLWithPath: casiPath))) }
    catch { fail("casi illeggibili: \(error)") }
    let wanted = arg("caso")
    let base = URL(fileURLWithPath: basePath), out = URL(fileURLWithPath: outPath)
    var rc: Int32 = 0
    for spec in specs where wanted == nil || spec.id == wanted {
        let dir = out.appendingPathComponent(spec.id)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let t0 = Date()
        do {
            switch try BenchCaseRunner.run(spec, base: base) {
            case .document(let o):
                try encoder.encode(o.value).write(to: dir.appendingPathComponent("document_fuso.json"))
                try writeOps(o.operations, ["== caso \(spec.id) (fusore Swift) =="] + o.referto, to: dir)
                say("\(spec.id): documento, \(o.operations.count) operazioni, \(o.words) parole, \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
            case .extraction(let o):
                try encoder.encode(o.value).write(to: dir.appendingPathComponent("extraction_fusa.json"))
                try writeOps(o.operations, ["== caso \(spec.id) (fusore Swift) =="] + o.referto, to: dir)
                say("\(spec.id): estrazione, \(o.operations.count) operazioni, \(o.words) parole, \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
            }
        } catch {
            say("\(spec.id): FALLITO — \(error)")
            rc = 1
        }
    }
    exit(rc)

case "confronta-fusi":
    guard let tipo = arg("tipo"), let a = arg("a"), let b = arg("b") else { fail("uso: confronta-fusi --tipo documento|estrazione --a FILE --b FILE") }
    do {
        let da = try Data(contentsOf: URL(fileURLWithPath: a)), db = try Data(contentsOf: URL(fileURLWithPath: b))
        if tipo == "documento" {
            let x = try JSONDecoder().decode(ScabopdfDocument.self, from: da), y = try JSONDecoder().decode(ScabopdfDocument.self, from: db)
            if x == y { say("IDENTICI (documento, \(x.structure.count) nodi di primo livello)"); exit(0) }
            func flat(_ n: [NodeDict]) -> [NodeDict] { n.flatMap { [$0] + flat($0.children) } }
            let fx = flat(x.structure), fy = flat(y.structure)
            say("DIVERSI: nodi \(fx.count) contro \(fy.count)")
            var shown = 0
            for (p, q) in zip(fx, fy) where p != q && shown < 10 {
                say("  \(p.id)/\(q.id): tipo \(p.type.rawValue)/\(q.type.rawValue), pagina \(p.page_index)/\(q.page_index), testo uguale: \(p.text == q.text), regime \(p.length_category?.rawValue ?? "-")/\(q.length_category?.rawValue ?? "-")")
                shown += 1
            }
            exit(1)
        } else {
            let x = try JSONDecoder().decode(PdfExtraction.self, from: da), y = try JSONDecoder().decode(PdfExtraction.self, from: db)
            if x == y { say("IDENTICHE (estrazione, \(x.pages.count) pagine)"); exit(0) }
            say("DIVERSE")
            for (p, q) in zip(x.pages, y.pages) where p != q {
                say("  pagina \(p.pageIndex + 1): righe \(p.lines.count)/\(q.lines.count)")
            }
            exit(1)
        }
    } catch { fail("confronto impossibile: \(error)") }

case "verdetti-confronta":
    guard let pdfPath = arg("pdf"), let dir = arg("dir"), let prefix = arg("prefisso") else {
        fail("uso: verdetti-confronta --pdf VOLUME.pdf --dir CARTELLA --prefisso P")
    }
    guard #available(macOS 14.0, *) else { fail("serve macOS 14") }
    guard let pdf = PDFDocument(url: URL(fileURLWithPath: pdfPath)) else { fail("PDF illeggibile") }
    let model: HeronLayoutModel
    do { model = try HeronLayoutModel.bundled(computeUnits: .all) } catch { fail("modello non caricato: \(error)") }
    let analyzer = PageStructureAnalyzer(model: model)
    struct Rec: Decodable { let items: [LayoutVerdictItem] }
    let names = ((try? FileManager.default.contentsOfDirectory(atPath: dir)) ?? []).filter { $0.hasPrefix(prefix) && $0.hasSuffix(".pdf.json") }.sorted()
    var same = 0, differ = 0
    for name in names {
        let digits = name.dropFirst(prefix.count).prefix { $0.isNumber }
        guard let page = Int(digits), let lab = try? JSONDecoder().decode(Rec.self, from: Data(contentsOf: URL(fileURLWithPath: dir).appendingPathComponent(name))),
              let p = pdf.page(at: page - 1), let (layout, texts, _) = try? analyzer.analyzeWithRegionTexts(page: p, pageIndex: page - 1) else {
            say("\(name): non confrontabile"); differ += 1; continue
        }
        let live = zip(layout.regions, texts).map { LayoutVerdictItem(label: $0.label, order: $0.order, bbox: $0.bbox, text: $1) }
        let labelsOK = live.map { "\($0.order):\($0.label)" } == lab.items.map { "\($0.order):\($0.label)" }
        // Testo identico carattere per carattere (più severo dell'ancoraggio del fusore, che normalizza).
        let textsOK = live.map { $0.text ?? "" } == lab.items.map { $0.text ?? "" }
        let bboxOK = live.count == lab.items.count && zip(live, lab.items).allSatisfy { a, b in
            guard let x = a.bbox, let y = b.bbox, x.count == 4, y.count == 4 else { return a.bbox == b.bbox }
            return zip(x, y).allSatisfy { abs($0 - $1) <= 0.11 }
        }
        if labelsOK && textsOK && bboxOK { same += 1 } else {
            differ += 1
            say("\(name): etichette \(labelsOK ? "uguali" : "DIVERSE") (\(live.count) contro \(lab.items.count)), testi \(textsOK ? "uguali" : "DIVERSI"), riquadri \(bboxOK ? "uguali" : "DIVERSI")")
        }
    }
    say("pagine con verdetti identici: \(same) su \(names.count); diverse: \(differ)")
    exit(differ == 0 ? 0 : 1)

case "catena":
    guard let lista = arg("lista"), let corpus = arg("corpus"), let outDir = arg("out") else {
        fail("uso: catena --lista LISTA.json --corpus DIR --out DIR [--politica giro|spenta|banco] [--granularita N] [--estrazioni DIR] [--regioni DIR]")
    }
    let policy: OfficinaPolicy = arg("politica") == "spenta" ? .spenta : (arg("politica") == "banco" ? .banco : .giro)
    let target = arg("granularita").flatMap(Int.init)
    let vols: [String]
    do { vols = try JSONDecoder().decode([String].self, from: Data(contentsOf: URL(fileURLWithPath: lista))) }
    catch { fail("lista illeggibile: \(error)") }
    let only = arg("solo")
    var rc: Int32 = 0
    var nonLetteViste = false
    for v in vols {
        let stem = String(v.dropLast(4))
        if let only, !stem.hasSuffix(only) { continue }
        let pdf = URL(fileURLWithPath: corpus).appendingPathComponent(v)
        var extractor: ProgressReportingPdfExtractor = PdfKitExtractor()
        var candidates: [VisualRegionCandidate]? = nil
        if let e = arg("estrazioni") {
            let path = URL(fileURLWithPath: e).appendingPathComponent(stem + ".extraction.json")
            guard let ex = try? JSONDecoder().decode(PdfExtraction.self, from: Data(contentsOf: path)) else {
                say("\(stem): estrazione catturata illeggibile"); rc = 1; continue
            }
            extractor = CapturedExtractor(extraction: ex)
        }
        if let r = arg("regioni") {
            let path = URL(fileURLWithPath: r).appendingPathComponent(stem + ".regions.json")
            guard let c = try? JSONDecoder().decode([VisualRegionCandidate].self, from: Data(contentsOf: path)) else {
                say("\(stem): regioni catturate illeggibili"); rc = 1; continue
            }
            candidates = c
        }
        // Banco delle scansioni (giro «modelli e scansioni», 2026-11-18): le pagine senza testo le legge il lettore scelto.
        var scansioni: EstrattoreScansioni? = nil
        if let l = arg("scansioni").flatMap(LettoreScansioni.init(rawValue:)) {
            // I pesi del lettore generativo: `--pesi-glm DIR` per GLM, `--pesi-xiaomi DIR` per Xiaomi-OCR-0 (giro «scansioni, ricerca e
            // build», 2026-11-28: i file convertiti dal banco), coi nomi dei file del lettore (`LettoreScansioni.fileDeiPesi`).
            let pesi = (l == .xiaomi ? arg("pesi-xiaomi") : arg("pesi-glm")).flatMap { d -> (pesi: URL, proiettore: URL)? in
                guard let f = l.fileDeiPesi else { return nil }
                return (URL(fileURLWithPath: d).appendingPathComponent(f.pesi), URL(fileURLWithPath: d).appendingPathComponent(f.proiettore))
            }
            let e = EstrattoreScansioni(lettore: l, via: arg("via").flatMap(ViaScansioni.init(rawValue:)), pesiGlm: pesi)
            e.cartellaBanco = arg("banco-pagine").map { URL(fileURLWithPath: $0).appendingPathComponent(stem) }
            e.cacheGlm = arg("cache-glm").map { URL(fileURLWithPath: $0).appendingPathComponent(stem) }
            // Solo laboratorio (giro 2 del banco OCR, 2026-11-19): varianti sperimentali e punti d'osservazione, spenti di serie.
            if let v = arg("variante") {
                guard let varianti = VariantiScansioni(elenco: v) else {
                    fail("variante sconosciuta: \(v) (note: \(VariantiScansioni.nomi.joined(separator: ", ")))")
                }
                e.varianti = varianti
            }
            // Solo laboratorio (giro «migliorie del banco nelle app», 2026-11-21): le migliorie dell'app, accese di serie, spente per la
            // rete del banco (`--senza tutte` = la via di prima del giro, al byte).
            if let v = arg("senza") {
                guard let m = MiglioriScansioni(spente: v) else {
                    fail("miglioria sconosciuta: \(v) (note: tutte, \(MiglioriScansioni.nomi.joined(separator: ", ")))")
                }
                e.migliorie = m
            }
            e.cartellaOsservazione = arg("osserva").map { URL(fileURLWithPath: $0).appendingPathComponent(stem) }
            e.modelloImpaginazione = arg("modello-impaginazione").map { URL(fileURLWithPath: $0) }
            scansioni = e
            extractor = e
        }
        let t0 = Date()
        // Variante D (solo laboratorio): le tabelle viste dal lettore o da Heron passate alla catena come tabelle. Due passate:
        // prima l'estrazione con le regioni raccolte, poi la catena con l'estrazione registrata e le regioni come candidate.
        if let modo = arg("tabelle") {
            guard let e = scansioni, ["heron", "apple", "tutte"].contains(modo) else { fail("--tabelle heron|apple|tutte vuole --scansioni") }
            e.raccogliTabelle = true
            let ex1: PdfExtraction?
            do { ex1 = try e.extract(fromUri: pdf.absoluteString, onPageExtracted: { _, _ in }, isCancelled: { false }) }
            catch { say("\(stem): estrazione fallita: \(error.localizedDescription)"); rc = 1; continue }
            guard let ex1 else { say("\(stem): estrazione annullata"); rc = 1; continue }
            candidates = modo == "heron" ? e.tabelleHeron : modo == "apple" ? e.tabelleApple : e.tabelleHeron + e.tabelleApple
            extractor = CapturedExtractor(extraction: ex1)
        }
        let recorder = RecordingExtractor(extractor)
        var detected: [VisualRegionCandidate]? = nil
        let osserva = arg("osserva").map { URL(fileURLWithPath: $0) }
        let outcome = autoreleasepool {
            MacProcessor.process(pdfURL: pdf, policy: policy, granularityTarget: target, extractor: recorder, risorseScansioni: scansioni,
                                 visualCandidates: candidates, onVisualDetection: { detected = $0.candidates },
                                 onChainResult: { r in
                                     // P5 e P6 della cascata (solo laboratorio): il documento grezzo e quello con le note.
                                     guard let osserva else { return }
                                     let enc = JSONEncoder()
                                     enc.outputFormatting = [.sortedKeys]
                                     try? FileManager.default.createDirectory(at: osserva, withIntermediateDirectories: true)
                                     try? enc.encode(r.rawDocument).write(to: osserva.appendingPathComponent(stem + ".grezzo.json"))
                                     try? enc.encode(r.document).write(to: osserva.appendingPathComponent(stem + ".note.json"))
                                     // Giro «scansioni, ricerca e build» (2026-11-28): l'ESITO DELLA GUARDIA DELLE RISORSE VISIVE PER REGIONE
                                     // (candidata, esito, righe contenute e ritrovate, ruoli dei segmenti che portano il testo; nessun testo).
                                     if let g = r.visualReport {
                                         try? enc.encode(g).write(to: osserva.appendingPathComponent(stem + ".guardia.json"))
                                     }
                                 })
        }
        if let osserva, let e = recorder.recorded {
            // P4 della cascata: l'estrazione che entra nella catena.
            try? JSONEncoder().encode(e).write(to: osserva.appendingPathComponent(stem + ".extraction.json"))
            if let c = candidates { try? JSONEncoder().encode(c).write(to: osserva.appendingPathComponent(stem + ".candidate.json")) }
            else if let s = scansioni, !s.candidateRisorse.isEmpty {
                try? JSONEncoder().encode(s.candidateRisorse).write(to: osserva.appendingPathComponent(stem + ".candidate.json"))
            }
        }
        // L'impronta del file letto (cure mirate, LAYER2 § 0-ter): serve alle descrizioni, come al lettore dell'iPad.
        let impronta = recorder.recorded?.sourceSha256
        if let dir = arg("salva-catture") {
            let base = URL(fileURLWithPath: dir).appendingPathComponent(stem)
            try? FileManager.default.createDirectory(at: base.deletingLastPathComponent(), withIntermediateDirectories: true)
            let sorted = JSONEncoder()
            sorted.outputFormatting = [.sortedKeys]
            if let e = recorder.recorded { try? JSONEncoder().encode(e).write(to: URL(fileURLWithPath: base.path + ".extraction.json")) }
            if let c = detected ?? candidates { try? sorted.encode(c).write(to: URL(fileURLWithPath: base.path + ".regions.json")) }
            recorder.recorded = nil
        }
        if let scansioni {
            let base = URL(fileURLWithPath: outDir).appendingPathComponent(stem)
            try? FileManager.default.createDirectory(at: base.deletingLastPathComponent(), withIntermediateDirectories: true)
            if let rap = scansioni.rapporto { try? encoder.encode(rap).write(to: URL(fileURLWithPath: base.path + ".scansioni.json")) }
            // I conti dell'innesto delle regioni di Heron (giro «scansioni, ricerca e build», 2026-11-28; nessun testo).
            if let i = scansioni.ultimoInnesto { try? encoder.encode(i.conti).write(to: URL(fileURLWithPath: base.path + ".innesto.json")) }
            if let p = scansioni.problema { say("\(stem): lettura delle scansioni non partita: \(p.localizedDescription)") }
            // Le pagine che la lettura di Apple non ha restituito (decisione 38): una riga e, alla fine, il codice d'uscita 3, perché
            // una corsa del banco non le misuri in silenzio come pagine lette male (revisione indipendente del 29 novembre).
            if let n = scansioni.rapporto?.pagineNonLette, !n.isEmpty {
                say("\(stem): PAGINE NON LETTE dalla lettura di Apple: \(n.map { String($0 + 1) }.joined(separator: ", "))")
                nonLetteViste = true
            }
        }
        guard case .ready(let r) = outcome else { say("\(stem): FALLITA"); rc = 1; continue }
        let base = URL(fileURLWithPath: outDir).appendingPathComponent(stem)
        try? FileManager.default.createDirectory(at: base.deletingLastPathComponent(), withIntermediateDirectories: true)
        let segs = r.reading.content.pages.flatMap { $0.segments }
        do {
            try RunnerReading.encode(label: r.fileName, categories: r.rawCategories, segments: segs)
                .write(to: URL(fileURLWithPath: base.path + ".rv.reading.json"))
            try RunnerReading.encode(label: r.fileName, categories: r.rawCategories, segments: segs.filter { $0.visualResource == nil })
                .write(to: URL(fileURLWithPath: base.path + ".reading.json"))
            try encoder.encode(r.report).write(to: URL(fileURLWithPath: base.path + ".officina.json"))
            if CommandLine.arguments.contains("--lettura") {
                try encoder.encode(r.reading).write(to: URL(fileURLWithPath: base.path + ".lettura.json"))
            }
            if let dir = arg("descrizioni") {
                try DescrizioneLettura.scrivi(
                    DescrizioneLettura.flussi(lettura: r.reading, libro: stem, impronta: impronta,
                                              voiceOverAcceso: CommandLine.arguments.contains("--voiceover")),
                    libro: stem, in: URL(fileURLWithPath: dir))
            }
        } catch { say("\(stem): scrittura fallita"); rc = 1; continue }
        say("\(stem): \(segs.count) segmenti, \(r.visualResources) risorse, modello su \(r.report.modelPages.count) pagine, "
            + "ricuciture \(r.report.stitches.count), rietichettature \(r.report.relabels), \(String(format: "%.1f", Date().timeIntervalSince(t0))) s")
    }
    if rc == 0, nonLetteViste { rc = 3 }
    exit(rc)

case "descrivi":
    guard let libri = arg("libri"), let outDir = arg("out") else { fail("uso: descrivi --libri LIBRI.json --out DIR [--voiceover]") }
    struct Libri: Decodable {
        struct Libro: Decodable { let libro: String; let lettura: String; let impronta: String? }
        let letture: [Libro]
    }
    let elenco: Libri
    do { elenco = try JSONDecoder().decode(Libri.self, from: Data(contentsOf: URL(fileURLWithPath: libri))) }
    catch { fail("elenco dei libri illeggibile: \(error)") }
    var rcd: Int32 = 0
    for b in elenco.letture {
        let t0 = Date()
        do {
            let lettura = try JSONDecoder().decode(PackagedReading.self, from: Data(contentsOf: URL(fileURLWithPath: b.lettura)))
            let flussi = DescrizioneLettura.flussi(lettura: lettura, libro: b.libro, impronta: b.impronta,
                                                   voiceOverAcceso: CommandLine.arguments.contains("--voiceover"))
            try DescrizioneLettura.scrivi(flussi, libro: b.libro, in: URL(fileURLWithPath: outDir))
            say("\(b.libro): \(flussi.count) flussi, \(flussi.map { $0.descrizione.elements.count }.reduce(0, +)) elementi, "
                + String(format: "%.1f s", Date().timeIntervalSince(t0)))
        } catch { say("\(b.libro): FALLITO (\(error))"); rcd = 1 }
    }
    exit(rcd)

case "confronta-descrizioni":
    guard let pa = arg("a"), let pb = arg("b") else {
        fail("uso: confronta-descrizioni --a FILE|CARTELLA --b FILE|CARTELLA [--nomi PRIMA,SECONDA] [--testo] [--al-byte] [--dettagli N]")
    }
    let nomi = (arg("nomi") ?? "prima,seconda").split(separator: ",").map(String.init)
    let (nomeA, nomeB) = (nomi.first ?? "prima", nomi.count > 1 ? nomi[1] : "seconda")
    let conTesto = CommandLine.arguments.contains("--testo"), alByte = CommandLine.arguments.contains("--al-byte")
    let dettagli = arg("dettagli").flatMap(Int.init) ?? 20
    func descrizioni(_ radice: String) -> [String] {
        var cartella: ObjCBool = false
        guard FileManager.default.fileExists(atPath: radice, isDirectory: &cartella) else { return [] }
        guard cartella.boolValue else { return [""] }
        let base = URL(fileURLWithPath: radice).standardizedFileURL.path
        var out: [String] = []
        if let e = FileManager.default.enumerator(atPath: base) {
            while let rel = e.nextObject() as? String { if rel.hasSuffix(".jsonl") { out.append(rel) } }
        }
        return out.sorted()
    }
    let fa = descrizioni(pa), fb = descrizioni(pb)
    guard !fa.isEmpty || !fb.isEmpty else { fail("nessuna descrizione in \(pa) né in \(pb)") }
    func percorso(_ radice: String, _ rel: String) -> String { rel.isEmpty ? radice : radice + "/" + rel }
    var uguali = 0, ugualiAlByte = 0, diverse = 0, soloA = 0, soloB = 0, elementi = 0, mostrati = 0
    var perTipo: [ReadingDivergenceKind: Int] = [:]
    let insiemeB = Set(fb)
    for rel in fa where !insiemeB.contains(rel) { soloA += 1; say("SOLO NELLA \(nomeA.uppercased()): \(rel)") }
    for rel in fb where !Set(fa).contains(rel) { soloB += 1; say("SOLO NELLA \(nomeB.uppercased()): \(rel)") }
    for rel in fa where insiemeB.contains(rel) {
        do {
            let da = try Data(contentsOf: URL(fileURLWithPath: percorso(pa, rel)))
            let db = try Data(contentsOf: URL(fileURLWithPath: percorso(pb, rel)))
            let r = ReadingDescriptionComparison.compare(try ReadingDescription.decode(da), try ReadingDescription.decode(db))
            elementi += r.alignedElements
            for (k, c) in r.counts { perTipo[k, default: 0] += c }
            let byteUguali = da == db
            if r.identical && (byteUguali || !alByte) {
                uguali += 1; if byteUguali { ugualiAlByte += 1 }
                continue
            }
            diverse += 1
            if mostrati < dettagli {
                mostrati += 1
                if r.identical { say("\(rel.isEmpty ? pa : rel): uguali nel contenuto ma DIVERSE al byte") }
                else { say("\(rel.isEmpty ? pa : rel)\n" + ReadingDescriptionComparison.report(r, nameA: nomeA, nameB: nomeB, showText: conTesto)) }
            }
        } catch { diverse += 1; say("\(rel): ILLEGGIBILE (\(error))") }
    }
    say("descrizioni confrontate \(fa.count - soloA): coincidono \(uguali) (al byte \(ugualiAlByte)), diverse \(diverse); "
        + "solo nella \(nomeA) \(soloA), solo nella \(nomeB) \(soloB); elementi confrontati campo per campo \(elementi)")
    if !perTipo.isEmpty {
        say("divergenze per tipo: " + ReadingDivergenceKind.allCases.compactMap { k in perTipo[k].map { "\(k.rawValue) \($0)" } }
            .joined(separator: ", "))
    }
    exit(diverse == 0 && soloA == 0 && soloB == 0 ? 0 : 1)

case "pacchetto":
    guard let pdfPath = arg("pdf"), let out = arg("out") else { fail("uso: pacchetto --pdf FILE.pdf --out FILE.scabolettura") }
    let policy: OfficinaPolicy = arg("politica") == "spenta" ? .spenta : (arg("politica") == "banco" ? .banco : .giro)
    guard case .ready(let r) = MacProcessor.process(pdfURL: URL(fileURLWithPath: pdfPath), policy: policy) else { fail("elaborazione fallita", code: 1) }
    do {
        let data = try MacProcessor.package(r, producer: .init(app: Testi.nomeApp, version: "officina", build: "0",
                                                               system: MacProcessor.producer().system, cureLevel: ProcessingChain.cureLevel))
        try data.write(to: URL(fileURLWithPath: out))
        let segs = r.reading.content.pages.flatMap { $0.segments }
        try RunnerReading.encode(label: r.fileName, categories: r.rawCategories, segments: segs)
            .write(to: URL(fileURLWithPath: out + ".reading.json"))
        // La lettura intera nella forma della cache (flussi, mappa, albero, granularità), per il confronto d'andata e
        // ritorno con ciò che l'iPad scrive nella sua cache dopo averla adottata.
        let sorted = JSONEncoder()
        sorted.outputFormatting = [.sortedKeys]
        try sorted.encode(r.reading).write(to: URL(fileURLWithPath: out + ".lettura.json"))
        say("pacchetto: \(data.count) byte, \(segs.count) segmenti, \(r.visualResources) risorse, granularità \(r.reading.contentTarget), "
            + "Dottrina \(r.reading.doctrineContent != nil ? "sì" : "no"), Consultazione \(r.reading.quickConsultTree != nil ? "sì" : "no"); "
            + "controlli in \(out).reading.json e \(out).lettura.json")
    } catch { fail("pacchetto non scritto: \(error)", code: 1) }

default:
    fail("uso: scabomac-officina <fusore-caso|confronta-fusi|verdetti-confronta|catena|pacchetto|descrivi|confronta-descrizioni> …")
}

/// Un estrattore che conserva l'estrazione restituita (per salvarla accanto alla lettura: reti).
final class RecordingExtractor: ProgressReportingPdfExtractor {
    let inner: ProgressReportingPdfExtractor
    var recorded: PdfExtraction?
    init(_ inner: ProgressReportingPdfExtractor) { self.inner = inner }
    func extract(fromUri uri: String, onPageExtracted: (Int, Int) -> Void, isCancelled: () -> Bool) throws -> PdfExtraction? {
        let e = try inner.extract(fromUri: uri, onPageExtracted: onPageExtracted, isCancelled: isCancelled)
        recorded = e
        return e
    }
}

/// Un estrattore che restituisce un'estrazione già catturata (reti: la catena del Mac sugli stessi dati del simulatore).
struct CapturedExtractor: ProgressReportingPdfExtractor {
    let extraction: PdfExtraction
    func extract(fromUri uri: String, onPageExtracted: (Int, Int) -> Void, isCancelled: () -> Bool) throws -> PdfExtraction? {
        for p in 0..<extraction.pageCount { onPageExtracted(p + 1, extraction.pageCount) }
        return extraction
    }
}

/// La lettura nel formato del runner della rete (stessi campi e stessa codifica: pretty + chiavi ordinate).
enum RunnerReading {
    struct SegmentDump: Codable {
        let role: String
        let lengthCategory: String
        let acousticIntro: String
        let text: String
        let page: Int?
        var visual: VisualResourcePayload? = nil
    }
    struct ReadingOut: Codable {
        let label: String
        let categories: [String: Int]
        let segments: [SegmentDump]
    }
    static func encode(label: String, categories: [String: Int], segments: [ContentSegment]) throws -> Data {
        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try enc.encode(ReadingOut(label: label, categories: categories, segments: segments.map {
            SegmentDump(role: $0.role, lengthCategory: $0.lengthCategory, acousticIntro: $0.acousticIntro, text: $0.text,
                        page: $0.sourcePage, visual: $0.visualResource)
        }))
    }
}
