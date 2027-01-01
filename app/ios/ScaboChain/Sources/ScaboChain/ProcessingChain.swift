//
//  ProcessingChain.swift
//  ScaboChain
//
//  LA CATENA DI ELABORAZIONE di un PDF, una sola per l'iPad e per il Mac (giro «costruzione della linea Mac»,
//  2026-10-16). È il corpo che fino a oggi stava dentro `DocumentProcessor.process` (bersaglio ScaboApp),
//  spostato qui SENZA cambiarne l'ordine, i controlli d'annullamento, i valori d'avanzamento né i messaggi:
//
//    estrazione (per pagina) → risorse visive (sonda, prefiltro, modello sulle pagine scelte) →
//    classificazione (per pagina) → [innesto, solo Mac] → aggancio e piazzamento delle note →
//    corpo della Lettura Continua (con il frazionamento delle note lunghe) + risorse visive →
//    flusso Dottrina Inline (se ci sono note) → guardia di contenuto minima.
//
//  `DocumentProcessor` dell'app è ora solo l'involucro: coda di lavoro, avanzamento e esito consegnati sul main,
//  bandiera d'annullamento. L'app Mac usa la stessa funzione con un'opzione in più, spenta per l'iPad: `graft`
//  (l'innesto dei verdetti del modello d'impaginazione: il fusore, ScaboCore `Fusore.swift`). Il frazionamento delle
//  note lunghe (`fractionLongNotes`, § 10.6, il meccanismo degli atti AKN) è acceso per entrambi dal 2026-10-16
//  (decisione del maintainer: la lettura è la stessa chiunque l'abbia preparata); fino alla build 54 era solo del Mac.
//  Con le opzioni predefinite la sequenza delle chiamate è quella dell'iPad: lo provano le reti dell'iPad
//  (estrazioni e letture identiche sui 52 volumi, catena dell'app = catena della rete = catena del Mac senza innesto).
//
//  ── Percentuale REALE, mai finta (§ 12.9) ─────────────────────────────────────────────────────────────────────
//  L'unità è la PAGINA: estrazione [1…M], classificazione [M+1…2M], impaginazione (2M+1); la frazione è
//  `done / (2M+1)`, monotòna per costruzione. Il controllo dello sfondo del testo chiaro (dal 12 dicembre 2026), le risorse
//  visive e l'innesto non spostano la barra (restano «parcheggiati» alla fine dell'estrazione o della classificazione): il loro
//  avanzamento si legge nelle unità della loro fase.
//

import Foundation
import ScaboCore

/// Seam d'iniezione per l'estrazione con avanzamento e annullamento: i test sostituiscono PDFKit con un estrattore
/// deterministico. `PdfKitExtractor` vi si conforma con il metodo già definito.
public protocol ProgressReportingPdfExtractor {
    func extract(
        fromUri uri: String,
        onPageExtracted: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool
    ) throws -> PdfExtraction?
}

extension PdfKitExtractor: ProgressReportingPdfExtractor {}

/// L'estrattore che dice anche l'avanzamento del controllo dello sfondo del testo chiaro (giro «manutenzione, ordine e doppi
/// controlli», 12 dicembre 2026): `PdfKitExtractor` lo disegna dopo aver contato le pagine (passo 4), e prima l'indicatore restava
/// fermo. Protocollo a parte, così gli estrattori di prova e quelli che non disegnano restano come sono: la catena lo usa se c'è.
public protocol BackgroundCheckReportingPdfExtractor: ProgressReportingPdfExtractor {
    func extract(
        fromUri uri: String,
        onPageExtracted: (_ done: Int, _ total: Int) -> Void,
        onBackgroundPage: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool
    ) throws -> PdfExtraction?
}

extension PdfKitExtractor: BackgroundCheckReportingPdfExtractor {}

/// La fase della catena (per l'etichetta annunciabile dell'involucro).
public enum ChainPhase: Equatable, Sendable {
    case opening
    case extraction
    /// Controllo dello sfondo sotto il testo chiaro (le pagine con testo chiaro disegnate, decisione 44): solo nei documenti in cui il
    /// testo chiaro arriva a un decimo dei caratteri. La barra resta alla fine dell'estrazione; l'unità è la pagina disegnata.
    /// Eccezione: sulla via delle scansioni del Mac l'avanzamento per pagina di PDFKit è muto, quindi la fase viene subito dopo
    /// l'apertura, con la barra a 0, prima della lettura delle pagine (la monotonia resta).
    case textBackground
    /// Riconoscimento di tabelle e figure (risorse visive).
    case visualResources
    case classification
    /// Innesto dei verdetti del modello d'impaginazione (solo Mac): le pagine mandate al modello per il fusore.
    case graft
    case pagination
}

/// Avanzamento reale della catena.
public struct ChainProgress: Equatable, Sendable {
    public let phase: ChainPhase
    /// Pagine elaborate nella fase corrente (0 in apertura/impaginazione).
    public let unitsDone: Int
    /// Pagine totali della fase (0 finché non note).
    public let unitsTotal: Int
    /// Frazione complessiva 0…1.
    public let fraction: Double

    public init(phase: ChainPhase, unitsDone: Int, unitsTotal: Int, fraction: Double) {
        self.phase = phase
        self.unitsDone = unitsDone
        self.unitsTotal = unitsTotal
        self.fraction = fraction
    }
}

/// L'esito di un innesto: l'estrazione e il documento grezzo dopo le operazioni (righe spostate, nodi
/// rietichettati), e un referto PRIVO DI TESTO (conteggi, pagine, operazioni) per il registro e il pannello.
public struct ChainGraftOutput {
    public var extraction: PdfExtraction
    public var rawDocument: ScabopdfDocument
    public var report: [String]

    public init(extraction: PdfExtraction, rawDocument: ScabopdfDocument, report: [String]) {
        self.extraction = extraction
        self.rawDocument = rawDocument
        self.report = report
    }
}

/// L'innesto (solo Mac): dopo la classificazione, prima dell'aggancio delle note. Non scrive mai testo: sposta righe
/// nell'estrazione (e allora ricostruisce il documento con la stessa classificazione) o rietichetta nodi.
public protocol ChainGraft {
    func graft(
        extraction: PdfExtraction,
        rawDocument: ScabopdfDocument,
        pdfURL: URL,
        sourceName: String,
        onPage: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool
    ) -> ChainGraftOutput?
}

/// Le opzioni della catena. Le predefinite sono quelle dell'iPad.
public struct ChainOptions {
    /// Granularità del corpo (§ 7.6): 400 di norma, 1.200 per i volumi enormi.
    public var granularityTarget: Int
    /// Costruire il flusso Dottrina Inline (se ci sono note). Spento per i volumi enormi.
    public var buildDoctrine: Bool
    /// Riconoscere tabelle e figure (risorse visive). Spento solo nei test che non lo riguardano.
    public var detectVisualResources: Bool
    /// Frazionamento delle note lunghe (§ 10.6, `fractionLongNoteSegments`: il meccanismo degli atti AKN, soglia = la
    /// granularità del corpo). Acceso per l'iPad e per il Mac dal 2026-10-16 (decisione del maintainer: la lettura è la
    /// stessa chiunque l'abbia preparata); spento solo dalle reti e dai banchi che riproducono la lettura dell'iPad fino
    /// alla build 54.
    public var fractionLongNotes: Bool
    /// Solo Mac: l'innesto dei verdetti del modello d'impaginazione (il fusore).
    public var graft: ChainGraft?
    /// Solo reti: i candidati delle risorse visive già catturati (per esempio nel simulatore di una generazione) al
    /// posto del riconoscimento dal vivo. `nil` = riconoscimento dal vivo (se `detectVisualResources`).
    public var visualCandidatesOverride: [VisualRegionCandidate]?
    /// Il testo delle risorse visive sicure esce dal flusso ed entra nella risorsa (decisione 56). Acceso per iPad e Mac; spento solo dalle
    /// reti, che confrontano la lettura con e senza.
    public var isolateSureResources: Bool

    public init(granularityTarget: Int = DEFAULT_GRANULARITY_TARGET, buildDoctrine: Bool = true,
                detectVisualResources: Bool = true, fractionLongNotes: Bool = true, graft: ChainGraft? = nil,
                visualCandidatesOverride: [VisualRegionCandidate]? = nil, isolateSureResources: Bool = true) {
        self.granularityTarget = granularityTarget
        self.buildDoctrine = buildDoctrine
        self.detectVisualResources = detectVisualResources
        self.fractionLongNotes = fractionLongNotes
        self.graft = graft
        self.visualCandidatesOverride = visualCandidatesOverride
        self.isolateSureResources = isolateSureResources
    }
}

/// Il risultato di un'elaborazione riuscita.
public struct ChainResult {
    /// Il documento con le note agganciate e piazzate per la Lettura Continua.
    public let document: ScabopdfDocument
    /// Il documento grezzo (classificato, dopo l'eventuale innesto, prima dell'aggancio delle note): per le reti e i
    /// conteggi delle categorie, come il runner del banco.
    public let rawDocument: ScabopdfDocument
    /// Il flusso della Lettura Continua.
    public let content: PaginatedContent
    /// Il flusso della Dottrina Inline (§ 10), solo se il documento ha note e se richiesto.
    public let doctrineContent: PaginatedContent?
    /// Le decisioni della guardia delle risorse visive sul flusso della Lettura Continua.
    public let visualReport: VisualResourcesReport?
    /// Il referto dell'innesto (solo Mac), privo di testo.
    public let graftReport: [String]?
}

public enum ChainOutcome {
    case success(ChainResult)
    case cancelled
    /// Spiegazione in prosa italiana comprensibile (§ 12.10), mai il solo «errore».
    case failure(message: String)
}

public enum ProcessingChain {

    /// Il LIVELLO DI CURE della catena: l'ultima build dell'app per iPad che ha portato una cura della lettura da offrire
    /// ai libri già elaborati (§ 12.13). L'offerta «Lettura migliore disponibile» dell'iPad lo usa come `latestCureBuild`
    /// (sui dispositivi che possono riconoscere tabelle e figure), e il pacchetto del Mac lo porta: la lettura del Mac
    /// contiene le cure fino a qui. Si aggiorna nel giro che porta una cura nuova, una volta sola, qui.
    /// 55: le note lunghe frazionate anche quando l'iPad elabora da sé un PDF (giro del 2026-10-16).
    /// 56: le note spezzate fra pagine contigue ricucite sull'iPad, e i pezzi delle note lunghe chiusi a fine frase
    /// (giro «cura delle note», 2026-10-16 sera). Le letture del Mac la ricevono dal Mac (`curesFromTheMacOnly`).
    /// 57: altre note spezzate fra pagine contigue ricucite (successione confermata), fusioni sbagliate nel flusso
    /// separate, teste-frammento ricomposte, rinfresco a inizio parola, etichetta fra parentesi delle note-elenco col suo
    /// primo elemento (giro «pulizia e rifinitura finale del capitolo note», 2026-10-17). Come la 56: dal Mac per le sue
    /// letture, offerta ai testi normativi per la parte che li riguarda (decisione 1 del maintainer).
    /// 58: le note spezzate fra pagine contigue vicino a una glossa a margine ricucite, con la glossa al suo posto nel
    /// flusso (giro «chiusura del capitolo note», 2026-10-18, decisione 2 del maintainer: 13 note dei manuali v17-v20).
    /// Come la 56 e la 57: dal Mac per le sue letture. Non tocca i testi normativi (la loro catena non ricuce note fra
    /// pagine: 14 atti su 14 identici), quindi non entra in `curesForAknActs`.
    /// 64: le cure per capacità del giro «rifiniture e cure per capacità» (2026-11-07): titoli di capitolo che si
    /// scartavano come testatine, titoli in grassetto delle dispense Word, titoli di sezione isolati da stacchi, note coi
    /// numeri in colonna rimesse in ordine, figure diverse impaginate allo stesso modo non più prese per arredo, parole col
    /// trattino morbido riunite con iOS 26.5. Si offre a TUTTI E SOLI i libri la cui lettura cambia, per quanto si sa
    /// senza rielaborarli (`booksUnchangedByCure`, CureInvariance.swift). Come la 56-58: dal Mac per le sue letture. Non
    /// tocca i testi normativi.
    /// 66: le frasi non si spezzano più dopo le abbreviazioni delle citazioni, dopo le iniziali di un nome seguite dal cognome
    /// e davanti a una parentesi o a una citazione che continua la frase (giro «prova 4, segnalibri e sigle», 2026-11-11,
    /// voce 2.2): cambiano i confini dei blocchi, i pezzi delle note lunghe e la collocazione di alcune note brevi nel flusso,
    /// mai il testo. Si offre a TUTTI E SOLI i libri la cui lettura cambia (`booksUnchangedByCure`); come la 56-64: dal Mac
    /// per le sue letture. Tocca anche i testi normativi (i pezzi delle note lunghe): `curesForAknActs`, con gli atti
    /// misurati identici (`aknActsUnchangedByCure`).
    /// 67: la resa della pagina come si mostra nel modulo condiviso dell'impaginazione (giro «modulo e sommario», 2026-11-21,
    /// decisione del maintainer): sulle pagine col riquadro di ritaglio spostato le tabelle e le figure si riconoscono sulla
    /// pagina vera e si ritagliano nel punto giusto. Le risorse visive salvate prima su quelle pagine restano nello spazio della
    /// resa di prima, e il ritaglio le prende in quello spazio (`displayedPageRegionsCure`); la rielaborazione rifà il
    /// riconoscimento sulla pagina vera (figure prima non trovate, regioni giuste). Per la resa, le letture senza le risorse
    /// visive non cambiano; sul banco cambia un volume solo (una figura nuova). Nella stessa build, la cura del sommario fittizio
    /// nel tronco comune (decisione 27): le lacune a puntini fra parentesi delle pagine di quesiti non fanno più di una pagina un
    /// sommario escluso dalla lettura (`hasIndexLeader`); cambia la lettura dei libri con quelle pagine, nessuna del banco. Si
    /// offre a TUTTI E SOLI i libri la cui lettura cambia (`booksUnchangedByCure`, misurati ai quattro livelli); come la 56-66:
    /// dal Mac per le sue letture. Non tocca i testi normativi (nessuna pagina, nessuna risorsa visiva).
    /// 70: il testo chiaro su sfondo scuro (giro «build 7 del Mac e 70 dell'iPad», 2026-12-09, decisioni 44-46 del maintainer, LAYER2
    /// § 12.16): nei documenti in cui almeno un decimo dei caratteri è testo chiaro su uno sfondo che chiaro non è
    /// (`PdfExtraction.lightTextOnDarkDocument`), quel testo si legge; prima si scartava come ancora invisibile guardando solo il suo
    /// colore. Negli altri documenti l'estrazione e la lettura restano identiche al byte (le pagine si disegnano solo se il testo chiaro
    /// per colore arriva al decimo, e gli sfondi restano solo nei documenti segnati): sul banco non cambia nessun libro. Si offre a TUTTI E SOLI i libri la cui lettura può cambiare (`booksUnchangedByCure`, misurati ai quattro
    /// livelli); come la 56-67: dal Mac per le sue letture. Non tocca i testi normativi (nessuna pagina).
    /// 78: le note che non si leggevano mai (giro «manutenzione: i sei difetti e il nome», 2026-12-23, LAYER2 § 12.13): dove una foglia
    /// ha unito, diviso o spostato dei nodi, la nota si agganciava all'elemento sbagliato, letto così due volte, e restava muta
    /// (`bindAndPlaceNotes`). Sul banco cambiano due volumi. Si offre a TUTTI E SOLI i libri la cui lettura può cambiare
    /// (`booksUnchangedByCure`, misurati ai quattro livelli); come la 56-70: dal Mac per le sue letture. Non tocca i testi normativi (le
    /// loro note non si agganciano per pagina).
    /// 79: le note nel posto sbagliato (giro «correzioni, residui e pulizia», 2026-12-23, LAYER2 § 12.13): i capoversi ritrovano le loro
    /// righe dal testo e non dal posto nella pagina, e nei codici una nota va al suo richiamo solo se è intera e dello stesso articolo
    /// (`itemIndices` e `CodiceNotePlaces`, ScaboCore). Con lei: ricucendo una parola spezzata non si tolgono più cifre del testo
    /// scambiate per un richiamo (`brokenWordTailCompletion`), e il numero di una nota già unita a un'altra non si legge due volte.
    /// Sul banco cambiano cinque volumi. Stessa regola della 78, per tutto.
    /// 80: le risorse visive riconosciute con sicurezza sono un elemento solo, col loro testo dentro e non nel flusso (decisione 56), e le note e
    /// i titoli stampati alla taglia del testo si riconoscono (giri 1 e 2 del banco di finanza, 2026-12-28, `docs/BANCO_FINANZA.md` § 12). Stessa
    /// regola della 78, per tutto.
    /// 81: le bibliografie si leggono voce per voce, e il disegno della pagina dice le scritte chiare che si vedono, la seconda colonna e il testo barrato
    /// (giri 7 e 3 dello stesso banco, 2026-12-28; il giro 6, le celle delle tabelle, si fa all'apertura e non vuole riletture). Stessa regola della 78,
    /// per tutto.
    /// 82: le pagine di contenuto che si saltavano perché scambiate per pagine dell'editore o per indici, le righe del libro che sparivano perché uguali su
    /// poche pagine alla stessa altezza, e il testo aggiunto fra i suoi avvisi (decisione 58; giro «arretrati», 2026-12-28). Stessa regola della 78, per tutto.
    /// 83: i segni stampati con un carattere di simboli (Symbol, Wingdings), che il PDF dà come codici senza nome, tornano le lettere greche, le frecce e i
    /// segni di spunta che si vedono, dove il carattere è certo (`SymbolFonts`, ScaboCore; decisione 60; giro «la voce e le note personali», 1 gennaio 2027).
    /// Con loro, «α)» è una voce d'elenco come «a)». Stessa regola della 78, per tutto.
    public static let cureLevel = 83

    /// Il livello delle cure da cui i riquadri delle risorse visive di una lettura stanno sulla pagina COME SI MOSTRA (la resa
    /// corretta del modulo dell'impaginazione, cura 67). Una lettura preparata prima ha i riquadri nello spazio della resa di prima,
    /// e il ritaglio di «Estrai come immagine» li prende in quello spazio finché la lettura non è rifatta
    /// (`RegionCropper.RegionSpace`, giro «modulo e sommario», 2026-11-21).
    public static let displayedPageRegionsCure = 67

    /// Le cure che OGNI lettura preparata dal Mac contiene già, qualunque livello porti il suo pacchetto: il Mac fraziona
    /// le note lunghe dalla sua prima lettura (build 54, livello 53), quindi la cura 55 non manca a nessuna lettura arrivata
    /// dal Mac e l'offerta non la propone a quei libri (rielaborarli sull'iPad toglierebbe anzi l'innesto del Mac).
    public static let curesAlwaysInMacReadings: Set<Int> = [55]

    /// Le cure che una lettura arrivata dal Mac riceve SOLO dal Mac, con una lettura nuova preparata da una catena del Mac
    /// che le contiene, e non dalla rielaborazione sull'iPad: rielaborando sull'iPad la lettura del Mac perderebbe il suo
    /// innesto (la rietichettatura dell'indice analitico, nella politica predefinita del Mac) senza che l'offerta lo dica.
    /// 56: la ricucitura fra pagine contigue e i pezzi a fine frase (giro «cura delle note», 2026-10-16 sera, rilievo della
    /// revisione indipendente): la catena del Mac le contiene dalla sua versione con questo livello di cure. Confermato dal
    /// maintainer il 2026-10-17 (decisione 1 del giro «pulizia e rifinitura finale del capitolo note»): le letture del Mac
    /// si rifanno dal Mac aggiornato. 57: la cura delle note di quel giro, con la stessa regola. 58: la ricucitura vicino
    /// alle glosse a margine (giro «chiusura del capitolo note», 2026-10-18), con la stessa regola. 64: le cure per
    /// capacità del giro «rifiniture e cure per capacità» (2026-11-07), con la stessa regola (la catena del Mac le contiene
    /// dalla sua versione con questo livello di cure). 66: le frasi dopo le sigle (giro «prova 4, segnalibri e sigle»,
    /// 2026-11-11), con la stessa regola. 67: la resa del modulo dell'impaginazione (giro «modulo e sommario», 2026-11-21), con
    /// la stessa regola (il Mac usa lo stesso modulo e la stessa catena: la sua lettura nuova la contiene). 70: il testo chiaro su
    /// sfondo scuro (giro «build 7 del Mac e 70 dell'iPad», 2026-12-09), con la stessa regola (stessa catena: la lettura nuova del
    /// Mac la contiene). 78: le note che non si leggevano mai (2026-12-23), con la stessa regola. 79: le note nel posto sbagliato
    /// (2026-12-23), con la stessa regola. 80: risorse visive, note e titoli alla taglia del testo (2026-12-28), con la stessa regola.
    /// 81: bibliografie voce per voce e disegno della pagina (2026-12-28), con la stessa regola. 82: pagine e righe che si perdevano, e testo aggiunto
    /// (2026-12-28), con la stessa regola. 83: i segni dei caratteri di simboli (2027-01-01), con la stessa regola.
    public static let curesFromTheMacOnly: Set<Int> = Set([56, 57, 58, 64, 66, 67, 70]).union(78...83)

    /// Le cure che cambiano anche la lettura dei TESTI NORMATIVI (AKN): solo queste si offrono a un testo normativo già
    /// importato (decisione 1 del maintainer, 2026-10-17). La catena AKN non passa dall'estrazione dei PDF; la tocca solo
    /// ciò che è condiviso con le note dei PDF.
    /// 56: i pezzi delle note lunghe chiusi a fine frase (lo spezzatore è uno, `notePieces`).
    /// 57: nelle note-elenco l'etichetta fra parentesi resta col primo elemento del suo elenco (stesso spezzatore).
    /// La 58 (ricucitura vicino alle glosse a margine) e la 64 non li toccano e restano fuori.
    /// 66: i pezzi delle note lunghe non si spezzano più dopo un'abbreviazione di una citazione né fra il numero di un comma
    /// e la sua indicazione fra parentesi (giro «prova 4, segnalibri e sigle», 2026-11-11: 2 atti su 14 misurati cambiano).
    /// Va a tutti e soli gli atti la cui lettura cambia: gli atti misurati identici non la ricevono (`aknActsUnchangedByCure`).
    public static let curesForAknActs: Set<Int> = [56, 57, 66]

    /// Elabora il PDF `fileURL` (una copia locale) sul thread chiamante. `onProgress` è chiamato sul thread chiamante;
    /// `isCancelled` è consultato alle tappe naturali (per pagina e ai confini di fase). `onVisualDetection` riceve
    /// l'esito del riconoscimento delle risorse visive appena c'è (registro, test), anche se poi si annulla.
    public static func run(
        fileURL: URL,
        sourceName: String,
        extractor: ProgressReportingPdfExtractor,
        options: ChainOptions = ChainOptions(),
        onProgress: (ChainProgress) -> Void,
        onVisualDetection: (VisualRegionDetector.Result) -> Void = { _ in },
        isCancelled: () -> Bool
    ) -> ChainOutcome {
        let uri = fileURL.absoluteString

        if isCancelled() { return .cancelled }
        onProgress(ChainProgress(phase: .opening, unitsDone: 0, unitsTotal: 0, fraction: 0))

        // ── Fase 1: estrazione (per pagina) ────────────────────────────────────────────────────────────────────
        // Con un estrattore che lo sa dire, anche il controllo dello sfondo del testo chiaro (fase `textBackground`): la barra resta
        // dov'è arrivata l'estrazione, l'avanzamento si legge nelle pagine disegnate.
        var extraction: PdfExtraction
        var extractionFraction = 0.0
        func pageExtracted(_ done: Int, _ total: Int) {
            let denom = Double(2 * total + 1)
            extractionFraction = denom > 0 ? Double(done) / denom : 0
            onProgress(ChainProgress(phase: .extraction, unitsDone: done, unitsTotal: total, fraction: extractionFraction))
        }
        do {
            let extracted: PdfExtraction?
            if let reporting = extractor as? BackgroundCheckReportingPdfExtractor {
                extracted = try reporting.extract(
                    fromUri: uri,
                    onPageExtracted: pageExtracted,
                    onBackgroundPage: { done, total in
                        onProgress(ChainProgress(phase: .textBackground, unitsDone: done, unitsTotal: total, fraction: extractionFraction))
                    },
                    isCancelled: isCancelled)
            } else {
                extracted = try extractor.extract(fromUri: uri, onPageExtracted: pageExtracted, isCancelled: isCancelled)
            }
            guard let extracted else { return .cancelled }
            extraction = extracted
        } catch {
            return .failure(message: proseMessage(from: error))
        }
        let pageCount = extraction.pageCount

        // ── Fase 1-bis: risorse visive (tabelle e figure) ─────────────────────────────────────────────────────────
        // Sonda di tutte le pagine (millisecondi), modello sulle sole pagine scelte dal prefiltro. La barra resta dov'è
        // (fine dell'estrazione): l'avanzamento reale si legge nelle pagine del modello (unità della fase). La fase si
        // annuncia solo se il modello gira davvero. Il modello si rilascia qui, prima della classificazione, per non
        // sommare la sua memoria a quella del documento in costruzione.
        var visualCandidates: [VisualRegionCandidate] = []
        if let given = options.visualCandidatesOverride {
            visualCandidates = given
        } else if options.detectVisualResources {
            let parked = pageCount > 0 ? Double(pageCount) / Double(2 * pageCount + 1) : 0
            let detection = VisualRegionDetector.detect(
                pdfURL: fileURL,
                onModelPage: { done, total in
                    onProgress(ChainProgress(phase: .visualResources, unitsDone: done, unitsTotal: total, fraction: parked))
                },
                isCancelled: isCancelled)
            onVisualDetection(detection)
            visualCandidates = detection.candidates
        }
        if isCancelled() { return .cancelled }

        // Nei documenti con le modifiche in vista si riconosce anche il testo aggiunto (decisione 58, ScaboCore `RevisedText.swift`). Negli altri non cambia niente.
        extraction = markingAddedText(extraction)

        // Le risorse SICURE escono dal flusso (decisione 56, ScaboCore `VisualResourceIsolation.swift`): le loro righe si segnano qui, prima
        // della classificazione, che le salta; il loro testo sta dentro l'elemento della risorsa. Senza candidati non cambia niente.
        let isolation = options.isolateSureResources && !visualCandidates.isEmpty
            ? isolatingSureVisualResources(visualCandidates, extraction: extraction) : nil
        if let isolation { extraction = isolation.extraction }

        // ── Fase 2: classificazione (per pagina) ─────────────────────────────────────────────────────────────────
        guard var rawDocument = buildDocumentFromPdf(
            extraction,
            sourceName: sourceName,
            onPageClassified: { done, total in
                let denom = Double(2 * total + 1)
                onProgress(ChainProgress(
                    phase: .classification, unitsDone: done, unitsTotal: total,
                    fraction: denom > 0 ? Double(total + done) / denom : 1))
            },
            isCancelled: isCancelled
        ) else { return .cancelled }

        // ── Fase 2-bis (solo Mac): innesto dei verdetti del modello d'impaginazione ───────────────────────────────
        // Prima dell'aggancio delle note: lo spostamento di righe vale a livello d'estrazione (il documento si
        // ricostruisce con la stessa classificazione), le rietichettature a livello di nodo. Mai testo nuovo.
        var graftReport: [String]?
        if let graft = options.graft {
            let parked = pageCount > 0 ? Double(2 * pageCount) / Double(2 * pageCount + 1) : 0.5
            guard let out = graft.graft(
                extraction: extraction, rawDocument: rawDocument, pdfURL: fileURL, sourceName: sourceName,
                onPage: { done, total in
                    onProgress(ChainProgress(phase: .graft, unitsDone: done, unitsTotal: total, fraction: parked))
                },
                isCancelled: isCancelled) else { return .cancelled }
            extraction = out.extraction
            rawDocument = out.rawDocument
            graftReport = out.report
            if isCancelled() { return .cancelled }
        }

        // ── Aggancio e piazzamento delle note (capitolo NOTE) ────────────────────────────────────────────────────
        // Tra classificazione e impaginazione: aggancia ogni richiamo alla sua nota e riposiziona le note nell'albero
        // (brevi a fine frase, lunghe a fine sezione, § 7.3). Le non agganciate restano in posizione (lette, mai perse).
        // Richiede l'estrazione (i segnali di dimensione/parentesi degli span che la classificazione collassa).
        // Cure mirate (LAYER2 § 0-ter): le regole dell'impronta del file (vuote per ogni documento non registrato). Le regole
        // di frase (abbreviazioni delle citazioni, date spezzate) valgono durante l'aggancio delle note e l'impaginazione.
        let targeted = TargetedCures.rules(forFingerprint: extraction.sourceSha256)
        let document = speakingRevisions(TargetedSentenceRules.with(targeted) { bindAndPlaceNotes(rawDocument, extraction).document })
        // Il documento ha note? (decide se Dottrina Inline è disponibile, § 10.3.)
        let hasNotes = rawDocument.structure.contains {
            $0.type == .NOTE || $0.type == .EDITORIAL_NOTE
        }

        // ── Fase 3: impaginazione del corpo (passo finale unico) ──────────────────────────────────────────────────
        if isCancelled() { return .cancelled }
        onProgress(ChainProgress(
            phase: .pagination, unitsDone: 0, unitsTotal: pageCount,
            fraction: pageCount > 0 ? Double(2 * pageCount) / Double(2 * pageCount + 1) : 0.5))

        let content: PaginatedContent
        var doctrineContent: PaginatedContent?
        let visualReport: VisualResourcesReport?
        do {
            let visual = visualCandidates.isEmpty ? nil
                : VisualInput(candidates: visualCandidates, extraction: extraction, isolation: isolation)
            let (built, report) = try TargetedSentenceRules.with(targeted) {
                try ContinuousBodyBuilder.bodyPaginatedContentWithVisual(
                    from: document, target: options.granularityTarget, visual: visual,
                    fractionLongNotes: options.fractionLongNotes, targeted: targeted)
            }
            content = built
            visualReport = report
            // Dottrina Inline (§ 10): SOLO se ci sono note E se `buildDoctrine` (per i volumi enormi lo si salta: è un
            // secondo flusso da decine di migliaia di segmenti). Stesso aggancio, piazzamento tutto-inline a fine frase
            // del richiamo (§ 10.2).
            if hasNotes && options.buildDoctrine {
                doctrineContent = try TargetedSentenceRules.with(targeted) {
                    let doctrineDoc = bindAndPlaceNotes(
                        rawDocument, extraction, placement: .doctrineInline).document
                    return try ContinuousBodyBuilder.bodyPaginatedContentWithVisual(
                        from: doctrineDoc, target: options.granularityTarget, visual: visual,
                        fractionLongNotes: options.fractionLongNotes, targeted: targeted).content
                }
            }
        } catch {
            return .failure(message: proseMessage(from: error))
        }

        // Guardia di contenuto minima (§ 12.10/12.11): se il PDF ha pagine ma non se ne è ricavato ALCUN testo, aprire un lettore
        // vuoto ingannerebbe l'utente. La frase dice che cosa è successo (giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026):
        // la scansione solo se il PDF non ha testo; se il testo c'era ed è stato scartato tutto, quante righe e perché
        // (`EmptyReadingCause`, ScaboCore).
        // Un documento fatto di sole tabelle ha la struttura vuota, ma le sue risorse si leggono (decisione 56).
        if pageCount > 0 && document.structure.isEmpty && !content.pages.contains(where: { !$0.segments.isEmpty }) {
            return .failure(message: EmptyReadingCause.of(extraction).message)
        }

        if isCancelled() { return .cancelled }
        onProgress(ChainProgress(phase: .pagination, unitsDone: pageCount, unitsTotal: pageCount, fraction: 1.0))
        return .success(ChainResult(document: document, rawDocument: rawDocument, content: content,
                                    doctrineContent: doctrineContent, visualReport: visualReport, graftReport: graftReport))
    }

    /// Riduce un errore a una spiegazione in prosa italiana. Gli errori dell'estrattore portano già un
    /// `localizedDescription` leggibile; il ripiego copre il caso generico.
    static func proseMessage(from error: Error) -> String {
        let described = (error as NSError).localizedDescription
        if !described.isEmpty {
            return described
        }
        return "Si è verificato un problema durante l'elaborazione del documento e non è stato "
            + "possibile completarla."
    }
}
