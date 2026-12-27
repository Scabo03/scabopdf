//
//  EstrattoreScansioni.swift
//  ScaboMacKit — l'estrattore del Mac per i PDF con pagine scansionate (giro «modelli e scansioni», 2026-11-18). Avvolge
//  quello di PDFKit (ScaboChain `PdfKitExtractor`, lo stesso dell'iPad): le pagine con testo restano IDENTICHE; solo le pagine
//  senza testo si leggono col lettore scelto (`LetturaScansioni`). Un PDF misto si legge per intero.
//
//  Se GLM-OCR non c'è, non si carica o la memoria non basta, l'estrattore lo dice in prosa (l'errore arriva alla catena come
//  ogni errore d'estrazione) e lascia il motivo in `problema`, così l'importazione non si chiude e propone l'altro lettore.
//  Se GLM-OCR non riesce su una pagina sola, quella pagina tiene la lettura di Apple (contata nel rapporto).
//

import CoreGraphics
import Darwin
import Foundation
import PDFKit
import ScaboChain
import ScaboCore
import ScaboMacOCR
import ScaboPageStructure

public final class EstrattoreScansioni: BackgroundCheckReportingPdfExtractor, FonteRisorseScansioni {

    /// Perché la lettura delle scansioni non è partita (il testo è quello che l'importazione mostra).
    public enum Problema: Error, LocalizedError, Equatable, Sendable {
        case memoriaInsufficiente(disponibileGB: Int)
        case modelloNonInstallato
        case modelloNonCaricato
        case pdfNonLeggibile
        /// Gli stessi tre problemi per un lettore generativo diverso da GLM (giro «scansioni, ricerca e build», 2026-11-28): le
        /// parole col suo nome. I casi di GLM restano quelli di prima, con le loro parole.
        case altroLettoreNonInstallato(LettoreScansioni)
        case altroLettoreNonCaricato(LettoreScansioni)
        case altroLettoreSenzaMemoria(LettoreScansioni, disponibileGB: Int)
        /// La lettura di Apple non risponde su più pagine di fila, anche dopo il nuovo tentativo (decisione 38): l'importazione si
        /// ferma invece di aspettare a lungo su ogni pagina che resta.
        case appleNonRisponde(pagineDiFila: Int)
        /// La lettura di Apple non ha restituito nessuna pagina di una scansione intera (una o due pagine, sotto la soglia delle
        /// pagine di fila): niente da aprire, e il motivo vero invece di «non contiene testo leggibile» (revisione del 29 novembre).
        case nessunaPaginaLetta(pagine: Int)

        /// La frase comune del perché e del rimedio (revisione indipendente del 29 novembre: un caso solo osservato, con un altro
        /// processo di lettura pesante in corso; il 28 novembre è servito un processo nuovo).
        static let rimedioAppleFermo = "Può succedere quando il Mac è molto occupato: chiudi gli altri programmi pesanti, oppure chiudi e "
            + "riapri ScaboPDF, poi riprova."

        public var errorDescription: String? {
            switch self {
            case .appleNonRisponde(let n):
                return "La lettura del testo di Apple non ha risposto su \(n) pagine di fila, nemmeno al secondo tentativo, e "
                    + "la lettura si è fermata. " + Self.rimedioAppleFermo
            case .nessunaPaginaLetta(let n):
                return (n == 1 ? "La lettura del testo di Apple non ha restituito la pagina di questa scansione"
                                : "La lettura del testo di Apple non ha restituito nessuna delle \(n) pagine di questa scansione")
                    + ", nemmeno al secondo tentativo, e la lettura si è fermata. " + Self.rimedioAppleFermo
            case .altroLettoreNonInstallato(let l):
                return "\(l.nome.prefix(1).uppercased() + l.nome.dropFirst()) non è installato su questo Mac. Puoi leggere le scansioni "
                    + "con la lettura del testo di Apple."
            case .altroLettoreNonCaricato(let l):
                return "\(l.nome.prefix(1).uppercased() + l.nome.dropFirst()) non si è caricato, forse per la memoria o per un file del "
                    + "modello danneggiato. Puoi leggere le scansioni con la lettura del testo di Apple."
            case .altroLettoreSenzaMemoria(let l, let gb):
                return "Per leggere le scansioni con \(l.nome) servono circa \(EstrattoreScansioni.memoriaGB(per: l)) gigabyte di memoria "
                    + "libera, e adesso il Mac ne ha circa \(gb). Puoi chiudere altre app e riprovare, oppure leggere le scansioni con la "
                    + "lettura del testo di Apple, che chiede molta meno memoria."
            case .memoriaInsufficiente(let gb):
                return "Per leggere le scansioni con GLM lettura pagine servono circa \(EstrattoreScansioni.memoriaGlmGB) gigabyte di memoria libera, "
                    + "e adesso il Mac ne ha circa \(gb). Puoi chiudere altre app e riprovare, oppure leggere le scansioni con la "
                    + "lettura del testo di Apple, che chiede molta meno memoria."
            case .modelloNonInstallato:
                return "GLM lettura pagine non è installato su questo Mac. Puoi scaricarlo dal pannello dei modelli, oppure leggere le "
                    + "scansioni con la lettura del testo di Apple."
            case .modelloNonCaricato:
                return "GLM lettura pagine non si è caricato, forse per la memoria o per un file del modello danneggiato. Puoi leggere le "
                    + "scansioni con la lettura del testo di Apple, oppure verificare il modello nel pannello dei modelli."
            case .pdfNonLeggibile:
                return "Le pagine scansionate di questo PDF non si riescono ad aprire per leggerle."
            }
        }

        /// Vero se l'altro lettore può risolvere (i problemi di GLM-OCR). Non quando è la lettura di Apple a non rispondere: anche le
        /// vie degli altri lettori usano le sue righe.
        public var propostaAltroLettore: Bool {
            switch self {
            case .pdfNonLeggibile, .appleNonRisponde, .nessunaPaginaLetta: return false
            default: return true
            }
        }
    }

    /// Ciò che la lettura ha fatto, senza testo (registro, riga della libreria, referto del banco).
    public struct Rapporto: Codable, Sendable, Equatable {
        public var lettore: LettoreScansioni
        public var via: ViaScansioni
        public var pagine: Int
        public var pagineLette: Int
        /// Pagine in cui GLM-OCR non è riuscito e resta la lettura di Apple.
        public var pagineSoloApple: Int
        /// Le pagine (da 0) che la lettura di Apple non ha restituito nemmeno al nuovo tentativo e che restano non lette (decisione
        /// 38 del maintainer, 28 novembre 2026); `nil` nei rapporti di prima.
        public var pagineNonLette: [Int]? = nil
        public var secondi: Double
        public var secondiPrimaPagina: Double?
        public var guardia: [String: Int]
    }

    /// Quante pagine di fila non restituite dalla lettura di Apple fermano l'importazione (decisione 38: su una pagina sola la pagina
    /// resta non letta e la lettura va avanti; se il lettore non risponde più, si dice subito invece di aspettare su ogni pagina).
    public static let nonLetteDiFilaMassime = 3

    /// Ogni quante pagine (tentate: lette o no) si riapre il documento PDF, per liberare ciò che il documento tiene in memoria delle
    /// pagine già disegnate (BANCO_OCR § 49.2 e § 49.7).
    public static let paginePerDocumento = 16
    /// Il periodo della riapertura per questa lettura: lo cambiano solo le prove (parità della resa, file sostituito a metà).
    var paginePerDocumentoInUso = EstrattoreScansioni.paginePerDocumento

    /// La memoria libera che serve a GLM-OCR (misurata al banco: circa 7,5 GB al massimo, referto del giro § 2).
    public static let memoriaGlmGB = 8

    /// La memoria libera che serve a Xiaomi-OCR-0, rivista sui picchi misurati nel motore dell'app (decisione 40 del maintainer, 28
    /// novembre 2026): a Mac fermo, su 41 pagine, al più 2,24 GB residenti e 1,35 GB d'impronta (BANCO_OCR § 48, «da 2,09 a 2,24 GB»;
    /// l'impronta dalle uscite di `/usr/bin/time -l` del laboratorio del giro «scansioni, ricerca e build»); su 60 pagine di un libro,
    /// 2,47 GB residenti e 1,59 d'impronta (serie d'energia del giro «chiusura, misure e correttore», 29 novembre). La soglia è circa il
    /// doppio del picco residente. Il picco cresceva con le pagine del libro (circa 6-7 MB a pagina, la stessa crescita degli altri
    /// lettori: BANCO_OCR § 49.2); con la riapertura del documento ogni `paginePerDocumento` pagine, sul libro di 300 pagine col lettore
    /// di Apple, il picco residente scende da 2,57 a circa 1,2 GB (§ 49.7); con Xiaomi su un libro lungo non è misurato. Xiaomi resta una voce provvisoria (decisione 39):
    /// la soglia vale quando l'app lo offrirà.
    public static let memoriaXiaomiGB = 4

    /// La memoria libera che serve a un lettore generativo (GLM resta alla soglia di prima).
    public static func memoriaGB(per lettore: LettoreScansioni) -> Int {
        switch lettore {
        case .apple: return 0
        case .glm: return memoriaGlmGB
        case .xiaomi: return memoriaXiaomiGB
        }
    }

    public let lettore: LettoreScansioni
    public let via: ViaScansioni
    public private(set) var problema: Problema?
    public private(set) var rapporto: Rapporto?
    /// Solo banco: cartella del laboratorio dove scrivere le pagine lette (con il loro testo: mai nel repo).
    public var cartellaBanco: URL?
    /// Solo banco: cartella del laboratorio col testo di GLM-OCR già letto (si riusa se c'è, si scrive se manca).
    public var cacheGlm: URL?
    /// Le migliorie del giro «migliorie del banco nelle app» (2026-11-21), tutte accese di serie (`MiglioriScansioni`); le spegne solo
    /// la riga di comando del laboratorio.
    public var migliorie = MiglioriScansioni()
    /// Le tabelle e le figure viste dal modello d'impaginazione sulle pagine lette e messe nell'estrazione, come candidate delle risorse
    /// visive della catena (miglioria `tabelle`; vuoto se spenta o se non ne ha viste). Si leggono dopo `extract`.
    public private(set) var candidateRisorse: [VisualRegionCandidate] = []
    /// Le pagine (0-based) lette dal lettore e messe nell'estrazione, dopo `extract`.
    public private(set) var pagineLette: [Int] = []
    /// Le candidate di ogni pagina letta (anche di quelle poi lasciate com'erano in un PDF misto), prima della scelta delle pagine.
    private var candidatePerPagina: [Int: [VisualRegionCandidate]] = [:]
    /// Per ogni pagina letta e messa nell'estrazione, la regione di Heron di ogni sua riga, nell'ordine delle righe (giro «scansioni,
    /// ricerca e build», 2026-11-28): la usa l'innesto delle regioni (`InnestoScansioni`). Si legge dopo `extract`.
    public private(set) var righePerRegione: [Int: [RegioneRiga]] = [:]
    /// Le regioni delle righe di ogni pagina letta, prima della scelta delle pagine.
    private var regioniPerPagina: [Int: [RegioneRiga]] = [:]
    /// I conti dell'ultimo innesto delle regioni (solo laboratorio: nessun testo).
    public private(set) var ultimoInnesto: InnestoScansioni?

    /// L'innesto delle regioni di Heron sulle pagine lette, davanti a `poi`; nil se nessuna regola è accesa o nessuna pagina ha le regioni.
    public func innesto(poi: ChainGraft?) -> ChainGraft? {
        guard migliorie.colonne || migliorie.righeDiTabella, !righePerRegione.isEmpty else { ultimoInnesto = nil; return nil }
        let i = InnestoScansioni(righe: righePerRegione, colonne: migliorie.colonne, righeDiTabella: migliorie.righeDiTabella, poi: poi)
        ultimoInnesto = i
        return i
    }

    // MARK: Solo laboratorio (giro 2 del banco OCR, 2026-11-19): osservazione e varianti, spente di serie

    /// SOLO LABORATORIO: le varianti sperimentali (`VariantiScansioni`), tutte spente di serie; l'app non le tocca mai.
    public var varianti = VariantiScansioni()
    /// SOLO LABORATORIO: la cartella dove l'estrattore scrive, per ogni pagina letta, ciò che vede a ogni passo (righe grezze di
    /// Apple, tabelle della richiesta di Apple, regioni di Heron, righe ordinate, testo di GLM, righe dopo la guardia). Mai impostata
    /// dall'app; contiene il testo delle pagine: solo nel laboratorio.
    public var cartellaOsservazione: URL?
    /// SOLO LABORATORIO (variante D): raccogliere le regioni di tabella e di figura viste sulle pagine lette, per passarle alla catena
    /// come candidate delle risorse visive. Spento di serie.
    public var raccogliTabelle = false
    /// SOLO LABORATORIO: il modello d'impaginazione da usare al posto di Heron (un `.mlmodelc` con le stesse etichette e la stessa
    /// forma d'uscita, per esempio docling-layout-egret convertito con la via di Heron), per misurarlo al banco dentro la via dell'app.
    /// Mai impostato dall'app: di serie il modello incluso, Heron.
    public var modelloImpaginazione: URL?
    /// Le regioni raccolte con `raccogliTabelle`: quelle di Heron (tabella, figura) e le tabelle della richiesta di Apple.
    public private(set) var tabelleHeron: [VisualRegionCandidate] = []
    public private(set) var tabelleApple: [VisualRegionCandidate] = []

    /// Ciò che l'estrattore osserva su una pagina letta (solo laboratorio).
    public struct OsservazionePagina: Codable, Sendable {
        public struct Regione: Codable, Sendable { public var tipo: String; public var bbox: BBox }
        public var pagina: Int
        public var larghezza: Double
        public var altezza: Double
        public var varianti: [String]
        /// P1: le righe della lettura di Apple, nell'ordine della richiesta (prima di ogni ordine di Heron).
        public var righeGrezze: [RigaLetta]
        /// P1: le tabelle che la richiesta dei documenti di Apple vede (vuoto con la richiesta classica).
        public var tabelleApple: [BBox]
        /// P3: le regioni di Heron sull'immagine della pagina, nel loro ordine di lettura.
        public var regioniHeron: [Regione]
        /// P3: le righe con regione e tipo, nell'ordine della pagina (dopo la variante F, se accesa).
        public var righeOrdinate: [RigaLetta]
        /// P1 di GLM: il suo testo grezzo; P2: le righe dopo la guardia (uguali a `righeOrdinate` senza GLM).
        public var testoGlm: String?
        public var righeFinali: [RigaLetta]
        public var guardia: [String: Int]?
        public var sillabateUnite: Int?
    }

    private let pesiGlm: (pesi: URL, proiettore: URL)?

    public init(lettore: LettoreScansioni, via: ViaScansioni? = nil, pesiGlm: (pesi: URL, proiettore: URL)? = nil) {
        self.lettore = lettore
        self.via = via ?? ViaScansioni.predefinita(per: lettore)
        self.pesiGlm = pesiGlm
    }

    /// QUANDO SI LEGGE (regola unica, la usano l'importazione, la lettura migliore e l'officina). Un PDF ha scansioni da leggere
    /// se è quasi tutto senza testo (80 per cento), o se almeno un quinto delle pagine (e almeno 3) è senza testo, o se ce ne
    /// sono almeno 10 di seguito. Al banco (campo, 2026-11-18) i 55 PDF
    /// con testo (52 volumi e 3 documenti di studio) hanno al più il 5,7 per cento di pagine senza testo e al più 8 di seguito:
    /// copertine, pagine bianche, figure; su di loro la regola non scatta, e l'importazione resta quella dell'iPad, al byte.
    public static func serveLettura(senzaTesto: [Int], totale: Int) -> Bool {
        guard totale > 0, !senzaTesto.isEmpty else { return false }
        // Un PDF breve con una figura a tutta pagina non è una scansione: un quinto vale solo con almeno 3 pagine senza testo;
        // un PDF quasi tutto senza testo (80 per cento) lo è sempre, anche di una pagina (rilievo della revisione del giro).
        if scansioneIntera(senzaTesto: senzaTesto.count, totale: totale) { return true }
        if senzaTesto.count >= 3, Double(senzaTesto.count) >= 0.2 * Double(totale) { return true }
        var serie = 0, massima = 0, prec = -2
        for i in senzaTesto.sorted() { serie = i == prec + 1 ? serie + 1 : 1; massima = max(massima, serie); prec = i }
        return massima >= 10
    }

    /// Un PDF tutto (o quasi tutto: 80 per cento) scansionato si legge per intero; in un PDF misto una pagina letta entra solo
    /// se è una pagina di testo (almeno 10 righe e 300 caratteri), non una copertina o una figura (guardia sulla lettura).
    public static func scansioneIntera(senzaTesto: Int, totale: Int) -> Bool {
        totale > 0 && Double(senzaTesto) >= 0.8 * Double(totale)
    }

    static func paginaDiTesto(_ righe: [RigaLetta]) -> Bool {
        righe.count >= 10 && righe.reduce(0) { $0 + $1.testo.count } >= 300
    }

    /// Una pagina è «senza testo» se l'estrazione di PDFKit non vi trova nemmeno un carattere visibile.
    public static func senzaTesto(_ p: PdfPageExtraction) -> Bool {
        !p.lines.contains { l in l.spans.contains { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty } }
    }

    /// La memoria che il Mac può dare adesso (libera, inattiva, eliminabile), in byte.
    public static func memoriaDisponibile() -> UInt64? {
        var stats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let r = withUnsafeMutablePointer(to: &stats) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &count) }
        }
        guard r == KERN_SUCCESS else { return nil }
        let pagine = UInt64(stats.free_count) + UInt64(stats.inactive_count) + UInt64(stats.purgeable_count) + UInt64(stats.speculative_count)
        return pagine * UInt64(vm_kernel_page_size)
    }

    /// Solo prove: la memoria disponibile simulata (byte).
    nonisolated(unsafe) public static var memoriaSimulata: UInt64?

    /// GLM lettura pagine una pagina alla volta in tutta l'app (importazione, lettura migliore e officina possono partire
    /// insieme; il motore ha uno stato globale e la memoria basta per una lettura sola).
    static let filaGlm = NSLock()

    /// Vero dopo che GLM non si è caricato a libro iniziato: le pagine che restano le legge Apple, invece di ricominciare.
    private var glmFermo = false
    /// Vero dopo la prima pagina letta in questa estrazione.
    private var primaPaginaLetta = false

    public func extract(fromUri uri: String, onPageExtracted: (Int, Int) -> Void, isCancelled: () -> Bool) throws -> PdfExtraction? {
        try extract(fromUri: uri, onPageExtracted: onPageExtracted, onBackgroundPage: { _, _ in }, isCancelled: isCancelled)
    }

    /// Come sopra, passando avanti l'avanzamento del controllo dello sfondo del testo chiaro di PDFKit (giro «manutenzione, ordine e
    /// doppi controlli», 12 dicembre 2026): prima l'indicatore restava fermo mentre le pagine col testo chiaro si disegnavano.
    public func extract(fromUri uri: String, onPageExtracted: (Int, Int) -> Void, onBackgroundPage: (Int, Int) -> Void,
                        isCancelled: () -> Bool) throws -> PdfExtraction? {
        problema = nil
        rapporto = nil
        glmFermo = false
        primaPaginaLetta = false
        tabelleHeron = []
        tabelleApple = []
        candidateRisorse = []
        pagineLette = []
        candidatePerPagina = [:]
        righePerRegione = [:]
        regioniPerPagina = [:]
        ultimoInnesto = nil
        let t0 = Date()
        guard var ex = try PdfKitExtractor().extract(fromUri: uri, onPageExtracted: { _, _ in }, onBackgroundPage: onBackgroundPage,
                                                     isCancelled: isCancelled) else {
            return nil
        }
        let vuote = ex.pages.filter(Self.senzaTesto).map { $0.pageIndex }
        let totale = ex.pageCount
        var fatte = totale - vuote.count
        onPageExtracted(fatte, totale)
        var conti: [String: Int] = [:]
        var soloApple = 0
        var primaPagina: Double?
        var lette: [PaginaLetta] = []
        var nonLette: [Int] = []
        var nonLetteDiFila = 0
        defer {
            rapporto = Rapporto(lettore: lettore, via: via, pagine: totale, pagineLette: lette.count, pagineSoloApple: soloApple,
                                pagineNonLette: nonLette.isEmpty ? nil : nonLette,
                                secondi: Date().timeIntervalSince(t0), secondiPrimaPagina: primaPagina, guardia: conti)
        }
        // Un PDF con testo (anche con copertine, pagine bianche o figure) resta quello dell'iPad, al byte.
        guard Self.serveLettura(senzaTesto: vuote, totale: totale) else { onPageExtracted(totale, totale); return ex }
        let intera = Self.scansioneIntera(senzaTesto: vuote.count, totale: totale)
        if lettore.profilo != nil {
            guard let pesiGlm, FileManager.default.fileExists(atPath: pesiGlm.pesi.path),
                  FileManager.default.fileExists(atPath: pesiGlm.proiettore.path) else {
                let p: Problema = lettore == .glm ? .modelloNonInstallato : .altroLettoreNonInstallato(lettore)
                problema = p; throw p
            }
            if cacheGlm == nil, let libera = Self.memoriaSimulata ?? Self.memoriaDisponibile(),
               libera < UInt64(Self.memoriaGB(per: lettore)) << 30 {
                let gb = Int(libera >> 30)
                let p: Problema = lettore == .glm ? .memoriaInsufficiente(disponibileGB: gb) : .altroLettoreSenzaMemoria(lettore, disponibileGB: gb)
                problema = p; throw p
            }
        }
        let url = uri.hasPrefix("file:") ? (URL(string: uri) ?? URL(fileURLWithPath: uri)) : URL(fileURLWithPath: uri)
        guard var doc = PDFDocument(url: url) else { problema = .pdfNonLeggibile; throw Problema.pdfNonLeggibile }
        // La riapertura del documento (BANCO_OCR § 49.7) vale solo finché il file è lo stesso dell'apertura. Si guarda il file vero, non
        // il collegamento simbolico che ci porta (l'identità di un collegamento è la sua, non quella del file a cui punta): identità e
        // riapertura usano il percorso risolto una volta qui. Senza l'identità del file non si riapre mai (e il rapporto non conta nulla):
        // si resta col documento di adesso, come prima della cura.
        let reale = url.resolvingSymlinksInPath()
        let identita = IdentitaFile.di(reale)
        var riapertura = identita != nil
        var pagineDaQuestoDocumento = 0
        let heron: HeronLayoutModel?
        if via == .v1 { heron = nil }
        else if let altro = modelloImpaginazione { heron = try? HeronLayoutModel(modelURL: altro) }   // solo laboratorio
        else { heron = try? HeronLayoutModel.bundled() }
        for indice in vuote {
            if isCancelled() { return nil }
            // La memoria (giro «chiusura, misure e correttore», BANCO_OCR § 49.2 e § 49.7): finché resta aperto, il documento PDF tiene in
            // memoria ciò che ha disegnato delle pagine (che siano le immagini decodificate è dedotto), e il picco cresceva di circa 7 MB a
            // pagina (2,57 GB per un libro di 300 pagine col lettore di Apple). Ogni `paginePerDocumentoInUso` pagine tentate (lette o no) si
            // riapre il documento dallo stesso percorso, e quello di prima si libera: la resa delle pagine non cambia. Si riapre solo se il
            // file è ancora lo stesso (identità del file system, data di modifica e dimensione, prima e dopo l'apertura), non è bloccato e
            // ha le stesse pagine; se no (il file sostituito, riscritto o sparito durante la lettura) si resta fino alla fine col documento
            // in uso, che legge lo stesso file dell'inizio, come prima della cura, e il rapporto conta la rinuncia.
            if riapertura, pagineDaQuestoDocumento >= paginePerDocumentoInUso {
                if let nuovo = Self.riapri(reale, come: doc, identita: identita) {
                    doc = nuovo
                    pagineDaQuestoDocumento = 0
                } else {
                    riapertura = false
                    conti["riapertura_rinunciata", default: 0] += 1
                }
            }
            pagineDaQuestoDocumento += 1
            let tp = Date()
            var errore: Error?
            let letta: PaginaLetta? = autoreleasepool {
                do { return try leggi(doc: doc, indice: indice, heron: heron, isCancelled: isCancelled, soloApple: &soloApple) }
                catch { errore = error; return nil }
            }
            if let errore {
                if case GlmOcr.Problema.annullata = errore { return nil }
                // Decisione 38 (28 novembre 2026): la pagina che la lettura di Apple non restituisce, nemmeno al nuovo tentativo,
                // resta non letta (senza testo, nessuna parola inventata) e lo si dice; la lettura va avanti. Su più pagine di fila
                // l'importazione si ferma col motivo, invece di aspettare a lungo su ogni pagina che resta.
                if errore is LetturaScansioni.AppleNonRisponde {
                    nonLette.append(indice)
                    nonLetteDiFila += 1
                    if nonLetteDiFila >= Self.nonLetteDiFilaMassime {
                        let p = Problema.appleNonRisponde(pagineDiFila: nonLetteDiFila)
                        problema = p
                        throw p
                    }
                    fatte += 1
                    onPageExtracted(fatte, totale)
                    continue
                }
                if let p = errore as? Problema { problema = p }
                throw errore
            }
            nonLetteDiFila = 0
            if let letta {
                if intera || Self.paginaDiTesto(letta.righe) {
                    lette.append(letta)
                    for (k, v) in letta.guardia ?? [:] { conti[k, default: 0] += v }
                } else {
                    conti["pagine_non_di_testo", default: 0] += 1   // copertina o figura in un PDF misto: resta com'è
                }
            }
            if primaPagina == nil { primaPagina = Date().timeIntervalSince(tp) }
            primaPaginaLetta = true
            fatte += 1
            onPageExtracted(fatte, totale)
        }
        // Una scansione intera di cui la lettura di Apple non ha restituito nessuna pagina (una o due pagine, sotto la soglia di fila):
        // si ferma col motivo vero, invece di arrivare alla catena come un PDF «senza testo leggibile».
        if intera, lette.isEmpty, !nonLette.isEmpty {
            let p = Problema.nessunaPaginaLetta(pagine: nonLette.count)
            problema = p
            throw p
        }
        for (indice, pagina) in LetturaScansioni.pagineEstratte(lette, migliorie: migliorie) where indice < ex.pages.count {
            ex.pages[indice] = pagina
        }
        pagineLette = lette.map { $0.pagina }.filter { $0 < ex.pages.count }
        candidateRisorse = pagineLette.flatMap { candidatePerPagina[$0] ?? [] }
        for p in pagineLette where regioniPerPagina[p]?.contains(where: { $0.tipo != nil }) == true { righePerRegione[p] = regioniPerPagina[p] }
        // Variante E (solo laboratorio, spenta nell'app): la porta dei rami dei codici (formato tascabile 357 × 547 punti con 12 di
        // tolleranza, produttore PDFsharp, corpo fra 6,5 e 8,5: ScaboCore `GenericPlugin`) su una scansione non scatta, perché il file
        // non porta il produttore; la variante lo dichiara quando la geometria della prima pagina è quella dei codici.
        if varianti.ramiCodici { ex = Self.portaCodiciAperta(ex) }
        return ex
    }

    /// La riapertura del documento (BANCO_OCR § 49.7): il documento nuovo dallo stesso percorso, solo se il file è ancora quello
    /// dell'apertura (identità prima e dopo l'apertura), non è bloccato e ha lo stesso numero di pagine del documento in uso; se no `nil`.
    static func riapri(_ url: URL, come doc: PDFDocument, identita: IdentitaFile?) -> PDFDocument? {
        guard let identita, identita.uguale(IdentitaFile.di(url)), let nuovo = PDFDocument(url: url), !nuovo.isLocked,
              nuovo.pageCount == doc.pageCount, identita.uguale(IdentitaFile.di(url)) else { return nil }
        return nuovo
    }

    /// L'identità del file letto, per la riapertura del documento (BANCO_OCR § 49.7): lo stesso file, non solo lo stesso percorso.
    /// L'identificativo del file system cambia se il file viene sostituito; la data di modifica e la dimensione se viene riscritto.
    struct IdentitaFile {
        let identificativo: any NSCopying & NSSecureCoding & NSObjectProtocol
        let modifica: Date?
        let dimensione: Int?

        static func di(_ url: URL) -> IdentitaFile? {
            var u = url
            u.removeAllCachedResourceValues()   // i valori si rileggono dal disco, non dalla copia tenuta dall'URL
            guard let v = try? u.resourceValues(forKeys: [.fileResourceIdentifierKey, .contentModificationDateKey, .fileSizeKey]),
                  let id = v.fileResourceIdentifier else { return nil }
            return IdentitaFile(identificativo: id, modifica: v.contentModificationDate, dimensione: v.fileSize)
        }

        func uguale(_ altra: IdentitaFile?) -> Bool {
            guard let altra else { return false }
            return identificativo.isEqual(altra.identificativo) && modifica == altra.modifica && dimensione == altra.dimensione
        }
    }

    /// Variante E (solo laboratorio): l'estrazione con il produttore dei codici dichiarato, se la prima pagina ha la geometria dei
    /// codici; altrimenti identica.
    static func portaCodiciAperta(_ ex: PdfExtraction) -> PdfExtraction {
        guard let p = ex.pages.first, abs(p.width - 357) <= 12, abs(p.height - 547) <= 12 else { return ex }
        var e = ex
        e.producer = (ex.producer.map { $0 + " " } ?? "") + "PDFsharp"
        return e
    }

    /// Un filetto è una fila di pixel scuri lunga almeno questa frazione del lato della regione (misurato sugli estratti delle tabelle del
    /// giro di chiusura, docs/BANCO_OCR.md § 48: le righe di testo hanno spazi fra le parole, i filetti no).
    static let filettoFrazioneMinima = 0.30
    /// Pixel chiari ammessi dentro un filetto (la scansione lo interrompe a tratti).
    static let filettoBuchiMassimi = 2
    /// Sotto questo valore (scala di grigi 0-255) un pixel è scuro. 200 e non 128: sulla scansione degradata i filetti sottili diventano
    /// grigi chiari (misurato sugli estratti delle tabelle: con 128 la degradata ne vede 0 su 40 tabelle scartate, con 200 ne vede almeno
    /// 6 su 33; la pulita non cambia, perché le righe di testo restano spezzate dagli spazi).
    static let filettoSogliaScuro: UInt8 = 200

    /// I FILETTI DISEGNATI dentro una regione della pagina letta: quante file orizzontali di pixel scuri lunghe almeno
    /// `filettoFrazioneMinima` della larghezza (file contigue = un filetto), più quante colonne verticali lunghe almeno quella frazione
    /// dell'altezza. È, per una scansione, la misura dei disegni (filetti, riquadri) che la sonda grafica dà sul PDF col testo.
    /// `img` è l'immagine della pagina come si mostra (`LetturaScansioni.immagine`), `regione` in punti con l'origine in basso a sinistra.
    static func filettiDisegnati(_ img: CGImage, regione b: BBox, larghezza W: Double, altezza H: Double) -> Int {
        guard W > 0, H > 0, img.width > 0, img.height > 0 else { return 0 }
        let sx = Double(img.width) / W, sy = Double(img.height) / H
        let x0 = max(0, Int((b.x * sx).rounded(.down))), x1 = min(img.width, Int(((b.x + b.width) * sx).rounded(.up)))
        let y0 = max(0, Int(((H - (b.y + b.height)) * sy).rounded(.down))), y1 = min(img.height, Int(((H - b.y) * sy).rounded(.up)))
        let w = x1 - x0, h = y1 - y0
        guard w > 2, h > 2, let ritaglio = img.cropping(to: CGRect(x: x0, y: y0, width: w, height: h)) else { return 0 }
        var pixel = [UInt8](repeating: 255, count: w * h)
        let disegnato: Bool = pixel.withUnsafeMutableBytes { buf in
            guard let ctx = CGContext(data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
                                      space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            ctx.draw(ritaglio, in: CGRect(x: 0, y: 0, width: w, height: h))
            return true
        }
        guard disegnato else { return 0 }
        func filetti(passi: Int, lunghezza: Int, scuro: (Int, Int) -> Bool) -> Int {
            var n = 0, prec = false
            let minimo = filettoFrazioneMinima * Double(lunghezza)
            for i in 0..<passi {
                var migliore = 0, corsa = 0, buco = 0
                for j in 0..<lunghezza {
                    // La corsa comincia dal primo pixel scuro; i buchi chiari contano solo dentro la corsa (revisione indipendente: prima
                    // contava anche i pixel chiari prima del primo scuro, fino a due).
                    if scuro(i, j) { corsa = corsa > 0 ? corsa + 1 + buco : 1; buco = 0; migliore = max(migliore, corsa) }
                    else { buco += 1; if buco > filettoBuchiMassimi { corsa = 0; buco = 0 } }
                }
                let ok = Double(migliore) >= minimo
                if ok && !prec { n += 1 }
                prec = ok
            }
            return n
        }
        let soglia = filettoSogliaScuro
        let orizzontali = filetti(passi: h, lunghezza: w) { r, c in pixel[r * w + c] < soglia }
        let verticali = filetti(passi: w, lunghezza: h) { c, r in pixel[r * w + c] < soglia }
        return orizzontali + verticali
    }

    /// Una regione «tabella» delle scansioni va alla catena solo se è larga almeno un quarto della pagina e contiene almeno due righe.
    static func tabellaAmmessa(_ b: BBox, _ righe: [RigaLetta], larghezza W: Double) -> Bool {
        b.width >= 0.25 * W && righeDentro(b, righe) >= 2
    }

    /// Quante righe lette hanno il centro dentro la regione (stesso spazio: origine in basso a sinistra).
    static func righeDentro(_ b: BBox, _ righe: [RigaLetta]) -> Int {
        righe.filter { r in
            let cx = r.bbox.x + r.bbox.width / 2, cy = r.bbox.y + r.bbox.height / 2
            return cx >= b.x && cx <= b.x + b.width && cy >= b.y && cy <= b.y + b.height
        }.count
    }

    /// Una regione (riquadro con origine in basso a sinistra) come candidata delle risorse visive della catena (origine in alto a
    /// sinistra, `[l, t, r, b]`). Il punteggio del modello non arriva fin qui, e si dice (`confidenceUnmeasured`): la tabella di una scansione si
    /// annuncia, ma il suo testo resta nel flusso (decisione 56: esce solo quando l'app è sicura, e sulle scansioni non è misurato).
    static func candidata(_ b: BBox, etichetta: String, pagina: Int, W: Double, H: Double) -> VisualRegionCandidate {
        VisualRegionCandidate(pageIndex: pagina, label: etichetta, bbox: [b.x, H - (b.y + b.height), b.x + b.width, H - b.y],
                              confidence: 1, pageWidth: W, pageHeight: H, confidenceUnmeasured: true)
    }

    private func leggi(doc: PDFDocument, indice: Int, heron: HeronLayoutModel?, isCancelled: () -> Bool,
                       soloApple: inout Int) throws -> PaginaLetta? {
        guard let page = doc.page(at: indice), let img = LetturaScansioni.immagine(della: page) else { return nil }
        // La pagina come si mostra (ruotata, sul suo riquadro di ritaglio): lo spazio dell'immagine letta, quindi delle righe, delle
        // regioni e della pagina dell'estrazione (giro globale del banco OCR, 2026-11-19; uguale a prima sulle pagine diritte).
        let mostrata = LetturaScansioni.misuraMostrata(della: page)
        let W = Double(mostrata.width), H = Double(mostrata.height)
        let ta = Date()
        let letturaApple = try LetturaScansioni.letturaApple(img, larghezza: W, altezza: H, classica: varianti.richiestaClassica,
                                                             annullata: isCancelled)
        let apple = letturaApple.righe
        let secondiApple = Date().timeIntervalSince(ta)
        let th = Date()
        var righe = apple
        var regioniViste: [(tipo: String, bbox: BBox)] = []
        if let heron, let regioni = try? LetturaScansioni.regioni(pagina: page, modello: heron) {
            regioniViste = regioni
            righe = LetturaScansioni.ordina(apple, regioni: regioni)
        } else {
            righe = LetturaScansioni.ordinaDallAlto(apple)
        }
        // Variante F (solo laboratorio, spenta nell'app): le sillabate a fine riga ricomposte prima della catena.
        var sillabateUnite: Int?
        if varianti.sillabateRicomposte {
            let r = LetturaScansioni.ricomponiSillabate(righe)
            righe = r.righe
            sillabateUnite = r.unite
        }
        // Variante D (solo laboratorio, spenta nell'app): le regioni di tabella e di figura raccolte per la catena.
        if raccogliTabelle {
            for r in regioniViste where r.tipo == "table" || r.tipo == "picture" {
                tabelleHeron.append(Self.candidata(r.bbox, etichetta: r.tipo, pagina: indice, W: W, H: H))
            }
            for t in letturaApple.tabelle { tabelleApple.append(Self.candidata(t, etichetta: "table", pagina: indice, W: W, H: H)) }
        }
        // Miglioria `tabelle` (giro «migliorie del banco nelle app»): le stesse regioni della variante D, per la catena dell'app; una
        // regione «tabella» solo se è larga almeno un quarto della pagina e contiene almeno due righe lette (misurato sul banco: il
        // modello chiama tabella anche un'intestazione incorniciata di una riga sola e una colonna stretta di numeri di un indice, e la
        // lettura le annunciava come tabelle; le tabelle vere del banco sono larghe dal 57 per cento della pagina in su).
        if migliorie.tabelle {
            candidatePerPagina[indice] = regioniViste.filter { $0.tipo == "picture" || ($0.tipo == "table" && Self.tabellaAmmessa($0.bbox, righe, larghezza: W)) }
                .map { r in
                    var c = Self.candidata(r.bbox, etichetta: r.tipo, pagina: indice, W: W, H: H)
                    // Miglioria `griglia` (giro «scansioni, ricerca e build»): i filetti dell'immagine dentro la regione «tabella», come i
                    // disegni che la sonda grafica conta sul PDF col testo; lo zero non si dice (vedi `MiglioriScansioni.griglia`).
                    if migliorie.griglia, r.tipo == "table" {
                        let n = Self.filettiDisegnati(img, regione: r.bbox, larghezza: W, altezza: H)
                        c.graphicsInside = n > 0 ? n : nil
                    }
                    return c
                }
        }
        let righeOrdinate = righe
        let secondiImpaginazione = Date().timeIntervalSince(th)
        var letta = PaginaLetta(pagina: indice, larghezza: W, altezza: H, righe: righe, testoGlm: nil,
                                secondiApple: secondiApple, secondiGlm: 0, secondiImpaginazione: secondiImpaginazione, guardia: nil)
        // I lettori generativi (GLM, Xiaomi): lo stesso percorso, col profilo del lettore (giro «scansioni, ricerca e build»).
        if let profilo = lettore.profilo, let pesiGlm, !glmFermo {
            let fileGlm = cacheGlm?.appendingPathComponent("p\(indice).json")
            let salvata = fileGlm.flatMap { try? JSONDecoder().decode(PaginaLetta.self, from: Data(contentsOf: $0)) }
            var testo = salvata?.testoGlm
            letta.secondiGlm = salvata?.secondiGlm ?? 0
            // La memoria si guarda a ogni pagina: se a libro iniziato non basta più, questa pagina la legge Apple.
            let pocaMemoria = cacheGlm == nil && (Self.memoriaSimulata ?? Self.memoriaDisponibile()).map { $0 < UInt64(Self.memoriaGB(per: lettore)) << 30 } == true
            if testo == nil, pocaMemoria, primaPaginaLetta { soloApple += 1 }
            if testo == nil, !(pocaMemoria && primaPaginaLetta) {
                guard let png = LetturaScansioni.png(img) else { return letta }
                do {
                    Self.filaGlm.lock()
                    defer { Self.filaGlm.unlock() }
                    let l = try GlmOcr.leggi(png: png, pesi: pesiGlm.pesi, proiettore: pesiGlm.proiettore, profilo: profilo, annullata: isCancelled)
                    testo = l.testo
                    letta.secondiGlm = l.secondiCaricamento + l.secondiLettura
                    if let fileGlm {
                        try? FileManager.default.createDirectory(at: fileGlm.deletingLastPathComponent(), withIntermediateDirectories: true)
                        var c = letta; c.testoGlm = l.testo
                        try? JSONEncoder().encode(c).write(to: fileGlm)
                    }
                } catch GlmOcr.Problema.annullata {
                    throw GlmOcr.Problema.annullata
                } catch GlmOcr.Problema.pesiNonCaricati, GlmOcr.Problema.proiettoreNonCaricato, GlmOcr.Problema.contestoNonCreato {
                    // Alla prima pagina: l'importazione lo dice e propone Apple. A libro iniziato: Apple per le pagine che restano.
                    guard primaPaginaLetta else {
                        let p: Problema = lettore == .glm ? .modelloNonCaricato : .altroLettoreNonCaricato(lettore)
                        problema = p; throw p
                    }
                    glmFermo = true
                    soloApple += 1
                } catch {
                    soloApple += 1   // questa pagina tiene la lettura di Apple
                }
            }
            if let testo {
                letta.testoGlm = testo
                // Variante B o C (solo laboratorio, spente nell'app); di serie (miglioria `glm`, giro «migliorie del banco nelle app») il
                // testo di GLM filtrato dalla notazione, senza la guardia stretta; con la miglioria spenta la guardia stretta di prima.
                var g: (righe: [RigaLetta], conti: [String: Int])
                if varianti.glmSenzaGuardia || varianti.guardiaLarga || !migliorie.glm {
                    g = varianti.glmSenzaGuardia ? LetturaScansioni.senzaGuardia(righe: righe, testoGlm: testo)
                        : LetturaScansioni.guardia(righe: righe, testoGlm: testo, larga: varianti.guardiaLarga)
                } else if LetturaScansioni.glmFermatoPresto(righe: righe, testoGlm: testo) {
                    // GLM si è fermato presto: la pagina tiene la guardia di prima, che conserva le righe di Apple, invece di perderle
                    // in silenzio (revisione indipendente del giro: su una pagina del banco 428 parole su 476).
                    g = LetturaScansioni.guardia(righe: righe, testoGlm: testo)
                    var c = g.conti
                    c["glm_fermato_presto"] = 1
                    g = (g.righe, c)
                } else {
                    var filtrato = LetturaScansioni.senzaRipetizioni(LetturaScansioni.filtraNotazione(testo, lettore: lettore), righeApple: righe)
                    if lettore == .xiaomi {
                        // Xiaomi riscrive di fila blocchi interi: la protezione dei blocchi, sua sola (GLM resta identico).
                        let b = LetturaScansioni.senzaBlocchiRipetuti(filtrato.testo, righeApple: righe)
                        filtrato = (b.testo, filtrato.tolte + b.tolte)
                    }
                    g = LetturaScansioni.senzaGuardia(righe: righe, testoGlm: filtrato.testo)
                    var c = g.conti
                    c["righe_ripetute_tolte"] = filtrato.tolte
                    g = (g.righe, c)
                }
                letta.righe = g.righe
                letta.guardia = g.conti
            }
        }
        // Le regioni di Heron delle righe finali (per l'innesto delle regioni): una riga ha la regione solo se la pagina ha l'ordine delle
        // regioni (le righe hanno il tipo); la riga è «dentro» se il suo centro sta nel riquadro della regione.
        let ammesse = Set(regioniViste.indices.filter { regioniViste[$0].tipo == "table" && Self.tabellaAmmessa(regioniViste[$0].bbox, righeOrdinate, larghezza: W) })
        regioniPerPagina[indice] = letta.righe.map { r in
            guard r.tipo != nil, regioniViste.indices.contains(r.regione) else { return .senzaRegione }
            let b = regioniViste[r.regione].bbox
            let cx = r.bbox.x + r.bbox.width / 2, cy = r.bbox.y + r.bbox.height / 2
            return RegioneRiga(tipo: r.tipo, dentro: cx >= b.x && cx <= b.x + b.width && cy >= b.y && cy <= b.y + b.height,
                               frazioneLarghezza: W > 0 ? b.width / W : 0, tabellaAmmessa: ammesse.contains(r.regione))
        }
        if let dir = cartellaBanco {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? JSONEncoder().encode(letta).write(to: dir.appendingPathComponent("p\(indice).json"))
        }
        if let dir = cartellaOsservazione {
            let o = OsservazionePagina(pagina: indice, larghezza: W, altezza: H, varianti: varianti.accese, righeGrezze: apple,
                                       tabelleApple: letturaApple.tabelle,
                                       regioniHeron: regioniViste.map { .init(tipo: $0.tipo, bbox: $0.bbox) },
                                       righeOrdinate: righeOrdinate, testoGlm: letta.testoGlm, righeFinali: letta.righe,
                                       guardia: letta.guardia, sillabateUnite: sillabateUnite)
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            try? JSONEncoder().encode(o).write(to: dir.appendingPathComponent("o\(indice).json"))
        }
        return letta
    }
}
