//
//  GenericPlugin.swift
//  ScaboCore
//
//  The corpus-agnostic Generic extraction plugin. Faithful translation of
//  `app/src/plugins/generic.ts` (the multi-signal size+colour+geometry rewrite,
//  commit 3a811f8).
//
//  FIDELITY, NOT IMPROVEMENT. Translating the Generic does not fix it. By
//  construction it over-detects headings from generic signals and cannot tell a
//  corpus's specific notes apart — it collapses on several corpora, and that is
//  the documented behaviour the future corpus plugins (out of this phase) will
//  correct. The success criterion here is that the Swift Generic behaves
//  IDENTICALLY to the TS Generic, collapse included. No classification is
//  "fixed" in this translation.
//
//  The closed set it emits — HEADING_1..4, BODY, NOTE — plus the per-category
//  signal and the suppressed/reserved buckets are pinned in `Taxonomy.swift`.
//

import Foundation

// MARK: - Calibrated constants (verbatim from generic.ts)

/// A heading is only accepted on a reasonably short line.
let HEADING_MAX_CHARS = 120
/// Size ratios (line size / body size) that promote a short line to a heading.
let HEADING_1_RATIO = 1.5
let HEADING_2_RATIO = 1.25
let HEADING_3_RATIO = 1.12
/// A short, bold line a touch larger than body reads as a minor heading.
let HEADING_4_BOLD_RATIO = 1.04
/// Below this ratio a line reads as a note (smaller than body).
let NOTE_RATIO = 0.85

// ── Glossa laterale (riconoscimento geometrico bidimensionale) ───────────────────
// Una glossa è una riga PICCOLA (banda nota) che sta FUORI dalla colonna del corpo
// (margine sx/dx), alfabetica, non folio/romano. La colonna è stimata PER-PAGINA
// (i margini si alternano recto/verso). Vedi docs/GLOSSE_LATERALI.md.
/// Tolleranza dimensione per dire "questa riga è alla taglia del corpo".
let BODY_SIZE_TOLERANCE = 0.6
/// Una riga conta come "riga della colonna del corpo" solo se è larga almeno così.
let BODY_COLUMN_MIN_WIDTH_FRACTION = 0.40
/// Servono almeno N righe-corpo per stimare la colonna; sotto, ci si ASTIENE.
let MIN_BODY_LINES_FOR_COLUMN = 3
/// Margine (pt) oltre il bordo colonna perché una riga sia "fuori colonna": più
/// stretto di così → ambigua → si resta in NOTE (astensione, mai scarto nel dubbio).
let GLOSS_MARGIN_TOLERANCE = 5.0

// ── Ramo Riviste — porta DPC (Diritto Penale Contemporaneo) ──────────────────────
// Fascicolo a colonna singola in cui l'APPARATO DI NOTE a piè sporge nel MARGINE
// SINISTRO (indent-nota x0 ≈ 77 < bordo-corpo x0 ≈ 154): le note CORTE (x1 < bordo
// corpo) cadono interamente a sinistra del corpo e il test-glossa size-only le scambia
// per glosse laterali → escluse dalla lettura (perdita di contenuto, ~130 nodi su
// v28, ~90 su v29 — verifica pagina-per-pagina). La radice NON è "due colonne"
// (il corpo È a colonna singola): è il RIENTRO-NOTA a sinistra. Il recupero riconosce
// la zona-piè per GEOMETRIA — una riga taglia-nota SOTTO il blocco-corpo è apparato
// note (→ NOTE), non glossa — gated su questa firma di volume (geometria unica nel
// corpus + corpo ≈10pt). Le glosse genuine (etichetta "Sommario" verticale in alto,
// titoli di sezione bilingui) stanno ALTE → non toccate. Vedi RivistaDpcPlugin.swift.
/// Formato della Rivista DPC (pt). Univoco nel corpus di calibrazione (nessun altro
/// volume è 567×814; gli altri InDesign sono a geometrie distinte).
let RIVISTA_DPC_TRIM_WIDTH = 567.0
let RIVISTA_DPC_TRIM_HEIGHT = 814.0
/// Tolleranza sul formato (pt): generosa per la deriva dell'estrattore, stretta
/// abbastanza da non collidere con nessun'altra geometria del corpus.
let RIVISTA_DPC_TRIM_TOLERANCE = 12.0

/// Firma della famiglia Giappichelli/Photoshop (foglia-pacchetto gated
/// `isGiappichelliPhotoshop`). Il producer è la chiave portante: "Adobe Photoshop …
/// Image Conversion" è unico nel corpus a questa filiera e separa la famiglia dai
/// volumi che condividono la sola geometria 482×680 (v30/v12 = PDFsharp,
/// v27 = producer vuoto, v01-v02 = itext) e da v13 (Acrobat). Il
/// frammento "Adobe Photoshop" copre sia la variante "for Windows" sia "for Macintosh".
let GIAPPICHELLI_PS_PRODUCER_FRAGMENT = "Adobe Photoshop"
/// Geometria della famiglia (pt): corroborazione della firma producer.
let GIAPPICHELLI_PS_TRIM_WIDTH = 482.0
let GIAPPICHELLI_PS_TRIM_HEIGHT = 680.0
/// Tolleranza sul formato (pt): assorbe la deriva dell'estrattore restando lontana da
/// ogni altra geometria del corpus.
let GIAPPICHELLI_PS_TRIM_TOLERANCE = 8.0
/// `editorial_family` propagato sul documento quando `isGiappichelliPhotoshop` è vero.
/// È il canale con cui il flag di famiglia (interno al `Profile`) raggiunge lo strato
/// dei segmenti di lettura, dove `bodySegments` lo consuma per abilitare — solo sulla
/// famiglia — il trattenimento della bibliografia di sezione. Additivo: nessun consumatore
/// esistente lo legge (il cerotto è su `profile_id`), quindi cambiarlo è inerte sul parlato.
public let GIAPPICHELLI_PHOTOSHOP_FAMILY = "giappichelli_photoshop"

/// RGB distance beyond which a colour counts as "distinct from body".
let COLOR_DISTANCE_MIN = 100.0
/// Min RGB saturation (max−min channel) for a colour to read as structural.
let COLOR_SATURATION_MIN = 40
/// A colour-distinct line must be at least this fraction of the body size.
let COLOR_HEADING_MIN_RATIO = 0.95
/// Page bands (fraction of height) where running furniture lives. `TOP_BAND` è
/// 0.85 (non 0.9) perché molte testatine correnti siedono appena sotto il decile
/// più alto: su v34 il titolo-libro corre a yFrac≈0.883 e su
/// v26 la testatina col titolo del libro e il numero di pagina è analoga; col 0.9
/// sfuggivano alla banda e finivano lette (annuncio "Nota." + intrusione del titolo
/// in mezzo al primo paragrafo — collaudo d'orecchio, bug 1/2). La discriminazione
/// resta per NORMA RICORRENTE (stesso testo normalizzato su ≥ 15% delle pagine): una
/// riga di corpo, sempre di testo diverso, non ricorre mai per norma e non è toccata
/// — è ciò che rende sicuro abbassare la banda invece di togliere per posizione.
let TOP_BAND = 0.85
let BOTTOM_BAND = 0.1
/// A furniture candidate is short.
let FURNITURE_MAX_CHARS = 60
/// The digit-normalised form of a line whose entire text is one bare number
/// (`normalizeDigits` collapses the single digit run to this). Such lines are
/// routed to folio-by-progression detection instead of the recurring-norm
/// channels — see `detectFurniture`.
let BARE_NUMBER_NORM = "#"

// ── Testatina corrente di CAPITOLO (running header) ──────────────────────────────
// La testatina che ripete il titolo del capitolo (recto) o del libro (verso) ricorre
// solo DENTRO il suo capitolo (9–21 pagine su un volume tipico), quindi resta sotto il
// pavimento globale del 15% (`minPages`) e finisce LETTA — su molti libri accademici è
// la fetta più grossa del rumore (v34: 9 testatine, 136 occorrenze). Il canale
// generale per-norma non la prende perché è per-capitolo, non globale.
//
// Il segnale che la distingue da una riga di corpo che si ripete (coda di tabella, voce
// bibliografica, sotto-titolo numerato collassato dalla normalizzazione cifre) è
// GEOMETRICO e verificato sul banco PDFKit reale su 10 volumi: la testatina è (1) la riga
// PIÙ IN ALTO della pagina (sopra di lei non c'è contenuto — i sotto-titoli di sezione
// come "3.4.1 Definizioni" stanno SOTTO la testatina, le note a piè stanno in fondo),
// (2) nella banda superiore, (3) ANCORATA alla stessa y su tutte le sue occorrenze
// (σ ≈ 0; una riga di corpo non si blocca mai a una y fissa). Le tre guardie insieme
// danno ZERO falsi positivi sul corpo nel banco (footnote e sotto-titoli esclusi per
// costruzione). Il titolo di capitolo VERO resta: è un nodo HEADING separato, di norma
// diversa (porta il numero "1." / dimensione maggiore) e occorre una volta sola.
//
/// Una testatina corrente è riconosciuta se la riga-candidata ricorre su almeno così
/// tante pagine (sotto il pavimento globale del 15%, che resta per il canale generale).
let RUNNING_HEADER_MIN_PAGES = 3
/// Deviazione standard massima della frazione-y fra le occorrenze perché valga
/// "ancorata alla stessa posizione" (≈ 4pt su una pagina di 700pt). Una riga di corpo
/// che si ripete non è mai ancorata; la testatina sì.
let RUNNING_HEADER_POSITION_LOCK = 0.006

// ── Furniture front-matter / running-header / folii romani (generalizza il mattone 1) ──
// Il mattone 1 prende SOLO la riga PIÙ IN ALTO della pagina: restano fuori, e finiscono
// letti, i running-header NON-topmost (recto/verso, testatine col § o col titolo-volume),
// i footer ricorrenti (© editore), e i folii ROMANI di front-matter ("PREMESSA VII").
// Questo canale generalizza: QUALUNQUE riga corta sostanziale, in banda alta o bassa,
// RIPETUTA su ≥ pagine e ANCORATA alla stessa y, è furniture — anche sotto il 15% globale
// e anche se non è la più in alto. Due differenze dal mattone 1, entrambe per recall:
//  (a) si normalizzano anche i NUMERI ROMANI (oltre alle cifre) così "PREMESSA VII" e
//      "PREMESSA VIII" diventano una sola norma ricorrente (il folio romano varia);
//  (b) si considera OGNI riga (non solo la più in alto), in banda alta o bassa (footer
//      inclusi).
// Precisione prima del recall: l'ancoraggio σ < LOCK su TUTTE le occorrenze è la guardia che
// il corpo non supera mai (una nota a piè o una riga di corpo hanno y variabile da pagina a
// pagina → σ alta; testatine/folii/footer no). "Mobilia vs contenuto" si scioglie così: se
// un'intestazione vera dello stesso testo comparisse a y diversa (stessa norma), il suo
// outlier alza σ oltre LOCK e l'intera norma NON è rimossa (conservativo, mai si tocca il
// contenuto). In più si richiede la banda alta/bassa (esclude un lock di corpo a metà pagina)
// e si esclude chi APRE una regione d'apparato (come il mattone 1, per non rompere gli indici).
let FURNITURE_RECUR_MIN_PAGES = 3
/// Bande (frazione-dall'alto, convenzione yTop/height) entro cui vive la furniture: testa
/// alta o piè basso. Esclude un lock di corpo nel mezzo della pagina (0.28–0.72).
let FURNITURE_TOP_BAND = 0.72
let FURNITURE_BOTTOM_BAND = 0.28

// ── Riga del folio + testatine lunghe (giro «testatine», 2026-10-07, docs/TESTATINE_MISURA_STRUTTURA.md) ──
// La misura di struttura (verità PyMuPDF indipendente) ha censito 1.853 righe-mobilia lette come
// contenuto sui 52 volumi (iOS 27; 1.977 su 26.5): v52 90 testatine di capitolo lette «Nota.», v24
// 154 piè di pagina «Pag. N-M» letti come intestazioni di primo livello (148), v19 197 testatine
// di paragrafo lette NOTE/HEADING_4. Tre cause, tutte nel tronco: (a) il tetto di 60 caratteri è un `continue` che
// precede ANCHE i canali ancorati (σ≈0 su ≥3 pagine), così una testatina di capitolo lunga 66-70
// caratteri non è mai candidata; (b) la testatina che porta il TITOLO DEL PARAGRAFO cambia ogni 1-2
// pagine e nessun canale di ricorrenza può prenderla; (c) il piè di pagina più grande del corpo
// (v24, 16 pt blu) frammentato in quattro norme da PDFKit (con/senza folio fuso, con/senza
// intervallo) resta sotto il pavimento del 15 % e il canale ancorato lo rifiuta per taglia.
// Il segnale che le unisce è il FOLIO: la testatina sta sulla stessa riga del numero di pagina (fuso
// come primo/ultimo token — v52, v17-v20, v24 su iOS 27 — oppure come riga a parte alla stessa
// quota — v24 su iOS 26.5, v27, v39, v12). Il folio è riconosciuto per
// PROGRESSIONE (v = pagina + scarto stabile su ≥ `FOLIO_ROW_MIN_PAGES`) e la sua quota è ANCORATA
// (σ < LOCK fra le pagine): una riga di corpo non condivide mai la quota ancorata del folio (censito
// sul corpus: zero righe lunghe di corpo sulla riga del folio; le sole righe > 90 caratteri sono fusioni
// di PDFKit di testatina + prima riga, lasciate stare dal tetto). Un titolo vero non porta il numero
// della propria pagina come primo o ultimo token alla quota del folio. Attenzione speciale della rete:
// un titolo vero ripetuto scambiato per testatina; un numero di pagina vero nel corpo (rinvio) tolto —
// la quota ancorata in banda alta/bassa esclude il corpo, e il rinvio non sta sulla riga del folio.
/// Lunghezza massima di una riga sulla riga del folio perché sia mobilia (la testatina più lunga del
/// corpus è 73 caratteri; sopra 90 è una fusione di PDFKit con il corpo e non si tocca).
let FOLIO_ROW_MAX_CHARS = 90
/// Pagine distinte minime su cui una quota di folio deve ricorrere ancorata perché sia uno «slot».
let FOLIO_ROW_MIN_PAGES = 5
/// Frazione minima di pagine per lo slot (si usa il massimo fra questa e `FOLIO_ROW_MIN_PAGES`).
let FOLIO_ROW_MIN_FRACTION = 0.05
/// Tetto di lunghezza per i canali ANCORATI TOPMOST o col folio (testatina topmost, riga del
/// folio): lì la guardia σ≈0 su ≥3 pagine PIÙ la posizione (riga più in alto, o quota del folio)
/// rende superfluo il tetto stretto di 60, che resta per i canali di banda e colore E per la
/// ricorrenza generalizzata non-topmost (dove una riga lunga ancorata è il titolo di un atto
/// ristampato in testa a più pagine, non una testatina).
let ANCHORED_FURNITURE_MAX_CHARS = 120

// ── Testatina corrente "separata per posizione" — ramo Riviste (porta DPC) ──────
// La Rivista DPC ha testatine correnti (il titolo dell'articolo, ripetuto in cima a
// ogni pagina della sezione) che SFUGGONO al position-lock σ qui sopra per un motivo
// preciso: il TITOLO omonimo (la prima comparsa, a metà pagina = contenuto) cade nella
// stessa norma delle testatine e, a y diversa, alza σ ben oltre LOCK → il canale,
// all-or-nothing per norma, RINUNCIA a rimuoverle (per non rischiare il titolo). È la
// conservatività voluta del tronco. Qui la si raffina SEPARANDO PER POSIZIONE: di un
// testo che ricorre identico ed è in banda-ALTA nella grande maggioranza delle sue
// occorrenze (≥ RATIO), si rimuovono SOLO le occorrenze in banda alta (le testatine);
// la rara occorrenza fuori-banda (il titolo vero) resta LETTA. Net-A sicuro per
// costruzione: il contenuto unico (titolo) è preservato, la furniture ricorrente tolta.
// GATED su isRivistaDpc → altrove no-op (v13 e i manuali non la sfiorano).
/// Pagine distinte in banda-alta su cui una testatina corrente deve ricorrere.
let RIVISTA_HEADER_MIN_PAGES = 3
/// Frazione minima di occorrenze in banda-alta (TOP_BAND) perché un testo ricorrente
/// sia una testatina corrente (e non un heading che capita in cima una volta sola).
let RIVISTA_HEADER_TOPBAND_RATIO = 0.8

/// NOTE length → acoustic regime thresholds (mirrors Layer 1).
let LENGTH_THRESHOLDS: [(Int, LengthCategory)] = [
    (50, .MICRO),
    (100, .SHORT),
    (500, .MEDIUM),
    (1000, .LONG),
    (3000, .VERY_LONG),
]

/// The classification verdict for a line.
enum Kind: Equatable {
    case body
    case note
    case heading(level: Int)
}

/// The estimated body profile.
struct Profile {
    let bodySize: Double
    let bodyColor: String
    /// Gate della foglia titoli di v13 (taglia+struttura): vero SOLO sui volumi che
    /// presentano la firma di v13 — un "CAPITOLO N" seguito da un titolo TUTTO
    /// MAIUSCOLO a taglia DISTINTAMENTE > corpo (≈ corpo×1.04). Confina la foglia a quel
    /// volume/famiglia: dove è falso, `recognizeEstrattoTitles` è un no-op (byte-identico).
    var isEstrattoChrome: Bool = false
    /// Gate del ramo Riviste — porta DPC: vero SOLO sui fascicoli con la firma della
    /// Rivista DPC (geometria 567×814 + corpo ≈10pt). Quando vero, `pageItems` recupera
    /// l'apparato di note che sporge nel margine sinistro (riga taglia-nota SOTTO il
    /// corpo → NOTE, non glossa). Dove è falso → no-op, byte-identico ovunque.
    var isRivistaDpc: Bool = false
    /// Gate del ramo Codici (codici legali tascabili PDFsharp 357×547): vero SOLO sui
    /// due codici. Quando vero, `pageItems` riconosce i trigger d'articolo allo span e
    /// li promuove a HEADING_4 navigabili. Dove è falso → no-op, byte-identico ovunque.
    var isCodici: Bool = false
    /// Gate della foglia-pacchetto famiglia Giappichelli/Photoshop: vero SOLO sui volumi
    /// prodotti dalla filiera "Adobe Photoshop -- Image Conversion" a geometria ~482×680
    /// (v16, v17-v20, v14/v25,
    /// v35/v36, v38, v39). La firma producer
    /// esclude per costruzione v13 (Acrobat) e i volumi PDFsharp/itext/empty che
    /// condividono la sola geometria 482×680 (v30, v12, v27, v01-v02).
    /// Quando vero, `pageItems` promuove i titoli di paragrafo "§ N. Titolo" a HEADING_4 e
    /// `assembleDocument` toglie dal parlato le testatine correnti "§ N. Titolo <pagina>".
    /// Le regole sono keyed sul marcatore § (presente solo su v16 nella famiglia) →
    /// gli altri volumi della filiera restano byte-identici per assenza di occorrenze.
    /// Dove è falso → no-op, byte-identico ovunque.
    var isGiappichelliPhotoshop: Bool = false
    /// Firma di formato «documento monotipografico» (una sola taglia e un solo stile sulla quasi totalità
    /// delle righe: dispense Pages/Word/Google Docs) con la calibrazione degli stacchi del documento.
    /// Quando c'è, `pageItems` riconosce titoli e paragrafi dalla geometria (MonoTitles.swift). Dove è
    /// nil (tutti i volumi editoriali) → no-op, byte-identico per costruzione.
    var mono: MonoCalibration? = nil
    /// Export DeJure (firma di `extractionIsDejure`, la stessa della porta del ramo): accende al livello delle righe la
    /// foglia dei titoli in grassetto (DejureTitles.swift) e la guardia del timbro nel colophon di front-matter.
    var isDejure: Bool = false
    /// Le CURE MIRATE accese su questo documento (TargetedCures.swift, LAYER2 § 0-ter): l'insieme delle regole che il
    /// registro associa all'impronta del file (`PdfExtraction.sourceSha256`). Vuoto per ogni documento non registrato —
    /// cioè per tutti tranne i documenti di studio dichiarati nel registro — e allora nessuna regola mirata viene
    /// eseguita (`pageItems` e `assembleDocument` non chiamano nemmeno gli smistatori delle regole).
    var targeted: Set<TargetedRule> = []
    /// Solo per le regole mirate che lo usano (sezioni, titoli di paragrafo sotto la taglia del corpo): il bordo sinistro
    /// della colonna del corpo stimato su TUTTO il documento (modo dei bordi sinistri delle righe di corpo larghe), più
    /// stabile della stima per pagina sulle pagine con poco corpo. 0 altrimenti (e allora non si calcola).
    var targetedLeftEdge: Double = 0
    /// Solo per le regole mirate che lo usano (riquadri): il bordo DESTRO della colonna del corpo stimato su tutto il
    /// documento, come `targetedLeftEdge`. 0 altrimenti (e allora non si calcola).
    var targetedRightEdge: Double = 0
    /// Solo per la regola mirata dei capoversi rientrati: il rientro di prima riga del documento (pt dal bordo sinistro
    /// della colonna), il più frequente fra 8 e 24 pt sulle righe di corpo. 0 altrimenti.
    var targetedParagraphIndent: Double = 0
    /// Firma delle dispense scritte con Word con i titoli in grassetto alla taglia del corpo (WordBoldTitles.swift, giro
    /// «rifiniture e cure per capacità», voce 2.2): quando c'è, `pageItems` riconosce quei titoli e `assembleDocument` ne
    /// fissa i livelli. Falsa su ogni volume del banco (misurato): no-op, byte-identico.
    var wordBoldTitles: Bool = false
    /// Calibrazione del canale dei titoli di sezione isolati (IsolatedSectionTitles.swift, voce 2.3): passo di riga,
    /// bordi della colonna e rientro di capoverso del corpo, misurati sul documento. `nil` dove il canale non si applica.
    var isolatedTitles: IsolatedTitleCalibration? = nil
    /// Il documento a testo chiaro su sfondo scuro (`PdfExtraction.lightTextOnDarkDocument`, decisione 44, terza strada): solo dove è vero il
    /// testo invisibile si giudica con lo sfondo che il testo ha sotto (`isInvisibleText`). Falso su ogni volume del banco (misurato).
    var lightTextOnDarkDocument: Bool = false
    /// Le righe che sono note o titoli benché stampate alla taglia del testo, per `pagina:riga` (`withLineHints`,
    /// TextSizedNotesAndTitles.swift). Vuoto nei codici, nella rivista DPC, nei DeJure e dove non ce ne sono.
    var lineHints: [String: LineHint] = [:]
}

// MARK: - The plugin

/// The universal fallback: always eligible, always loses to a corpus-specific
/// plugin that recognises the document. A `final class` so the dispatcher's
/// identity check works (`selectPlugin(...) === genericPlugin`).
public final class GenericPlugin: ExtractionPlugin {
    public let id = "generic"
    public let label = "Generico"

    public func matches(_ extraction: PdfExtraction) -> Double { 0.05 }

    public func build(_ extraction: PdfExtraction, sourceName: String) -> ScabopdfDocument {
        let furniture = detectFurniture(extraction)
        let profile = withLineHints(estimateProfile(extraction), extraction, furniture)
        let fmMax = frontMatterRegionLimit(extraction.pageCount)
        let apparatus = detectApparatus(extraction, furniture)
        var nodes: [NodeDict] = []
        var counter = 0
        func nextId() -> String {
            defer { counter += 1 }
            return "node_\(counter)"
        }

        for page in extraction.pages {
            appendPageNodes(page, profile, furniture, fmMax, apparatus, &nodes, nextId)
        }

        return assembleDocument(
            extraction, sourceName: sourceName, nodes: nodes, profile: profile,
            furnitureCount: furniture.count)
    }

    /// Progress- and cancellation-aware build (ADDITIVO, sessione import). Riproduce
    /// `build(_:sourceName:)` ESATTAMENTE — stessa stima di profilo, stessa rilevazione di
    /// furniture, stesso `nextId` sequenziale, stesso assemblaggio via `assembleDocument` — ma
    /// riporta il progresso reale per pagina e onora la cancellazione cooperativa a ogni tappa
    /// naturale (prima delle due passate globali e prima di ciascuna pagina). Ritorna `nil` se
    /// cancellato, senza emettere un documento parziale. Le pagine sono l'unità di avanzamento
    /// reale: `onPageClassified(i+1, total)` dopo l'emissione dei nodi della pagina i.
    public func build(
        _ extraction: PdfExtraction,
        sourceName: String,
        onPageClassified: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool
    ) -> ScabopdfDocument? {
        if isCancelled() { return nil }
        let estimated = estimateProfile(extraction)
        if isCancelled() { return nil }
        let furniture = detectFurniture(extraction)
        if isCancelled() { return nil }
        let profile = withLineHints(estimated, extraction, furniture)
        if isCancelled() { return nil }
        let apparatus = detectApparatus(extraction, furniture)
        if isCancelled() { return nil }

        let fmMax = frontMatterRegionLimit(extraction.pageCount)
        var nodes: [NodeDict] = []
        var counter = 0
        func nextId() -> String {
            defer { counter += 1 }
            return "node_\(counter)"
        }

        let total = extraction.pages.count
        for (index, page) in extraction.pages.enumerated() {
            if isCancelled() { return nil }
            appendPageNodes(page, profile, furniture, fmMax, apparatus, &nodes, nextId)
            onPageClassified(index + 1, total)
        }
        if isCancelled() { return nil }

        return assembleDocument(
            extraction, sourceName: sourceName, nodes: nodes, profile: profile,
            furnitureCount: furniture.count)
    }

    /// Assembla il `ScabopdfDocument` finale dai nodi emessi. Punto unico di verità per le
    /// warning e i metadati, condiviso dai due `build` (sincrono e progress-aware) così non
    /// possono divergere.
    private func assembleDocument(
        _ extraction: PdfExtraction,
        sourceName: String,
        nodes: [NodeDict],
        profile: Profile,
        furnitureCount: Int
    ) -> ScabopdfDocument {
        // Riclassificazione a monte delle famiglie pulite (SOMMARIO → CHAPTER_SUMMARY,
        // intestazioni di struttura → HEADING_n): così non diventano mai NOTA e non
        // serve zittirle a valle. In posizione (conteggio/ordine invariati).
        var nodes = nodes
        let reclass = reclassifyCleanFamilies(&nodes)
        // Sezioni in maiuscoletto («Sezione prima – TITOLO», «SEZ. I: TITOLO») rimaste corpo o nota → HEADING_3.
        // Non nei documenti monotipografici (il loro canale ha già le sue parole-chiave).
        let sections = profile.mono == nil ? promoteSectionLabels(&nodes) : 0
        // Livelli dei manuali (D.10): classi d'unità, livello relativo dei titoli numerati, compattazione, tetto a 4.
        // Non nei monotipografici, in v13 (struttura blindata) né nei DeJure (costruiti col Generic).
        let manualLevels = profile.mono == nil && !profile.isEstrattoChrome && !profile.isDejure
            ? normalizeManualLevels(&nodes) : 0
        // CURE MIRATE (TargetedCures.swift, LAYER2 § 0-ter), in posizione (nessun nodo aggiunto o tolto): solo sui documenti
        // del registro; per ogni altro documento questa riga non esegue nulla.
        // Livelli dei titoli in grassetto delle dispense Word (WordBoldTitles.swift): solo dove la firma regge.
        if profile.wordBoldTitles { flatNumberedParagraphLevels(&nodes) }
        if !profile.targeted.isEmpty { applyTargetedDocumentRules(&nodes, profile) }
        // Testatina corrente ricorrente (titolo capitolo recto, lunga, ripetuta) sfuggita al
        // cap-caratteri della furniture e finita come NOTE → ARTIFACT_RUNNING_HEADER (non-letta).
        // GATED v13: no-op (e nodi invariati) sugli altri volumi.
        let runningHeaders = reclassifyEstrattoRunningHeaders(&nodes, profile)
        // Testatina corrente "§ N. Titolo <pagina>" della famiglia Giappichelli/Photoshop
        // (ripetuta in cima a ogni pagina, size-only la colloca in NOTE → falso-"Nota.").
        // → ARTIFACT_RUNNING_HEADER (non-letta). GATED famiglia: no-op altrove; keyed sul
        // numero di pagina in coda (le intestazioni di sezione VERE non lo portano).
        let giappichelliHeaders = reclassifyGiappichelliRunningHeaders(&nodes, profile)
        var warnings = [
            "plugin:generic:heuristic_extraction_pages_\(extraction.pageCount)_nodes_\(nodes.count)",
        ]
        if reclass.summary + reclass.heading > 0 {
            warnings.append(
                "plugin:generic:reclassified_chapter_summary_\(reclass.summary)_structure_heading_\(reclass.heading)")
        }
        if sections > 0 {
            warnings.append("plugin:generic:section_labels_\(sections)")
        }
        if manualLevels > 0 {
            warnings.append("plugin:generic:manual_levels_\(manualLevels)")
        }
        if runningHeaders > 0 {
            warnings.append("plugin:generic:estratto_running_headers_reclassified_\(runningHeaders)")
        }
        if giappichelliHeaders > 0 {
            warnings.append(
                "plugin:generic:giappichelli_running_headers_reclassified_\(giappichelliHeaders)")
        }
        if profile.bodySize == 0 {
            warnings.append("plugin:generic:no_font_information_all_body")
        }
        if profile.mono != nil {
            warnings.append("plugin:generic:monotypographic_format")
        }
        if furnitureCount > 0 {
            warnings.append("plugin:generic:furniture_lines_removed_\(furnitureCount)")
        }
        let glossCount = nodes.reduce(0) { $0 + ($1.type == .MARGINAL_GLOSS ? 1 : 0) }
        if glossCount > 0 {
            warnings.append("plugin:generic:lateral_glosses_\(glossCount)")
        }
        // Apparato di front- e back-matter emesso come nodi ma escluso dal flusso
        // letto (NON_READ_ROLES): colophon (STAMP), indice/sommario a leader (TOC),
        // indice nomi/fonti/sentenze di coda (INDEX_ENTRY). L'indice analitico
        // recintato NON è contato qui (resta letto, non è INDEX_ENTRY).
        let stampCount = nodes.reduce(0) { $0 + ($1.type == .ARTIFACT_STAMP ? 1 : 0) }
        let tocCount = nodes.reduce(0) { $0 + ($1.type == .TOC_GENERAL ? 1 : 0) }
        let indexCount = nodes.reduce(0) { $0 + ($1.type == .INDEX_ENTRY ? 1 : 0) }
        if stampCount + tocCount + indexCount > 0 {
            warnings.append(
                "plugin:generic:apparatus_stamp_\(stampCount)_toc_\(tocCount)_index_\(indexCount)")
        }

        return ScabopdfDocument(
            schema_version: SUPPORTED_SCHEMA_VERSION,
            document_id: slug(sourceName),
            metadata: DocumentMetadata(
                pages_pdf: extraction.pageCount,
                page_size_pt: [0, 0],
                source_pdf_filename: sourceName
            ),
            profile: DocumentProfileDict(
                profile_id: "generic",
                // `profile_id` resta "generic" (il cerotto anti-"Nota." dipende da questo);
                // `editorial_family` porta la firma di famiglia allo strato dei segmenti.
                // `monotipografico`: la granularità rispetta i paragrafi dell'editor (buildBaseSegments).
                editorial_family: profile.isGiappichelliPhotoshop ? GIAPPICHELLI_PHOTOSHOP_FAMILY
                    : (profile.mono != nil ? MONOTYPOGRAPHIC_FAMILY
                        // cura mirata dei capoversi rientrati (TargetedRules.swift): la granularità rispetta i capoversi
                        : (profile.targeted.contains(.indentedParagraphs) ? TARGETED_PARAGRAPHS_FAMILY : "generic")),
                genre: "unknown",
                confidence: matches(extraction)
            ),
            warnings: warnings,
            transformations: [],
            structure: nodes
        )
    }
}

/// The Generic plugin singleton (identity matters for the dispatcher).
public let genericPlugin = GenericPlugin()

// MARK: - Profile estimation

/// Body size = the LARGEST size bucket that is at least half as frequent (by
/// line count) as the most frequent bucket — robust to note-heavy documents.
/// Body colour = the colour covering the most characters (ties → first-seen).
func estimateProfile(_ extraction: PdfExtraction) -> Profile {
    var linesBySize: [Double: Int] = [:]
    var colorCounts: [String: Int] = [:]
    var colorOrder: [String] = []
    var styleCensus = MonoStyleCensus(lightTextOnDarkDocument: extraction.lightTextOnDarkDocument == true)

    for page in extraction.pages {
        for line in page.lines {
            let sm = summarizeLine(line)
            styleCensus.add(sm, page: page.pageIndex)
            if sm.fontSize > 0 {
                let key = (sm.fontSize * 2).rounded(.toNearestOrAwayFromZero) / 2 // 0.5pt buckets
                linesBySize[key, default: 0] += 1
            }
            if colorCounts[sm.color] == nil { colorOrder.append(sm.color) }
            colorCounts[sm.color, default: 0] += sm.text.utf16.count
        }
    }

    var topCount = 0
    for count in linesBySize.values { topCount = max(topCount, count) }

    var bodySize = 0.0
    for (size, count) in linesBySize {
        if Double(count) >= Double(topCount) * 0.5 && size > bodySize {
            bodySize = size
        }
    }

    var bodyColor = "#000000"
    var bestChars = -1
    for c in colorOrder {
        let chars = colorCounts[c]!
        if chars > bestChars {
            bestChars = chars
            bodyColor = c
        }
    }

    // Gate foglia titoli di v13: firma "CAPITOLO N" seguito (entro poche righe) da un
    // titolo TUTTO MAIUSCOLO a taglia distintamente > corpo (≈ corpo×1.04). È la co-occorrenza
    // specifica di v13: v17-v20 ha CAPITOLO N ma il titolo è a corpo×1.0 (e già
    // HEADING_3); gli altri non hanno il titolo-maiuscolo-più-grande. Co-occorrenza, non la
    // sola taglia: confina la foglia a quel volume/famiglia.
    var isEstratto = false
    if bodySize > 0 {
        outer: for page in extraction.pages {
            var sinceCapitolo = 99
            for line in page.lines {
                let sm = summarizeLine(line)
                let t = jsTrim(sm.text)
                if t.isEmpty { continue }
                if ESTRATTO_CAPITOLO_RE.firstMatch(
                    in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil {
                    sinceCapitolo = 0
                } else {
                    if sinceCapitolo <= 3,
                       sm.fontSize >= bodySize * ESTRATTO_CHAPTER_RATIO_LO,
                       sm.fontSize <= bodySize * ESTRATTO_CHAPTER_RATIO_HI,
                       isSubstantial(t), capsRatioCortina(t) >= ESTRATTO_TITLE_CAPS_MIN {
                        isEstratto = true
                        break outer
                    }
                    sinceCapitolo += 1
                }
            }
        }
    }

    // Gate del ramo Riviste — porta DPC: la geometria 567×814 è univoca nel corpus
    // (necessaria) e il corpo ≈10pt la corrobora. Fail-safe: dove è falso il recupero
    // zona-piè in `pageItems` è un no-op (byte-identico ovunque). `matches()` del plugin
    // legge QUESTO stesso flag → porta e recupero hanno un'unica sorgente di verità.
    let (pageW, pageH) = dominantPageSize(extraction)
    let isRivistaDpc =
        abs(pageW - RIVISTA_DPC_TRIM_WIDTH) <= RIVISTA_DPC_TRIM_TOLERANCE
            && abs(pageH - RIVISTA_DPC_TRIM_HEIGHT) <= RIVISTA_DPC_TRIM_TOLERANCE
            && bodySize >= 9.0 && bodySize <= 11.0

    // Gate del ramo Codici: geometria tascabile 357×547 + producer PDFsharp + corpo
    // ≈7.5pt — firma univoca nel corpus, lontanissima da v13 (Acrobat/Times).
    let isCodici =
        abs(pageW - CODICI_TRIM_WIDTH) <= CODICI_TRIM_TOLERANCE
            && abs(pageH - CODICI_TRIM_HEIGHT) <= CODICI_TRIM_TOLERANCE
            && (extraction.producer ?? "").contains(CODICI_PRODUCER_FRAGMENT)
            && bodySize >= 6.5 && bodySize <= 8.5

    // Gate della foglia-pacchetto famiglia Giappichelli/Photoshop: producer
    // "Adobe Photoshop … Image Conversion" (unico nel corpus a questa filiera) +
    // geometria ~482×680. Il producer è portante: da solo separa la famiglia dai
    // volumi che condividono la sola geometria (v30/v12 = PDFsharp,
    // v27 = empty, v01-v02 = itext) e da v13 (Acrobat). La geometria è
    // corroborazione. Il font (SimonciniGaramondStd) NON è usabile: on-device PDFKit
    // ripiega su "Helvetica" per ogni span (vedi debt-lowlevel-font-extraction).
    let isGiappichelliPhotoshop =
        (extraction.producer ?? "").contains(GIAPPICHELLI_PS_PRODUCER_FRAGMENT)
            && abs(pageW - GIAPPICHELLI_PS_TRIM_WIDTH) <= GIAPPICHELLI_PS_TRIM_TOLERANCE
            && abs(pageH - GIAPPICHELLI_PS_TRIM_HEIGHT) <= GIAPPICHELLI_PS_TRIM_TOLERANCE
            && bodySize > 0

    // Firma di formato del documento monotipografico (MonoTitles.swift): la calibrazione degli stacchi si
    // calcola SOLO se la firma regge — sui volumi editoriali la firma cade al primo controllo, senza costo.
    let mono = bodySize > 0 && isMonotypographic(styleCensus, pageCount: extraction.pages.count)
        ? monotypographicCalibration(extraction) : nil

    // Cure mirate: le regole del registro per l'impronta del file (vuoto per ogni documento non registrato).
    let targeted = TargetedCures.rules(forFingerprint: extraction.sourceSha256)

    return Profile(
        bodySize: bodySize, bodyColor: bodyColor,
        isEstrattoChrome: isEstratto, isRivistaDpc: isRivistaDpc, isCodici: isCodici,
        isGiappichelliPhotoshop: isGiappichelliPhotoshop, mono: mono, isDejure: extractionIsDejure(extraction),
        // Il cancello delle cure mirate: l'impronta del file nel registro, o l'insieme vuoto (LAYER2 § 0-ter).
        targeted: targeted,
        targetedLeftEdge: targeted.isDisjoint(with: TargetedRule.usingBodyLeftEdge)
            ? 0 : targetedBodyLeftEdge(extraction, body: bodySize),
        targetedRightEdge: targeted.isDisjoint(with: TargetedRule.usingBodyRightEdge)
            ? 0 : targetedBodyRightEdge(extraction, body: bodySize),
        targetedParagraphIndent: targeted.contains(.indentedParagraphs)
            ? targetedBodyParagraphIndent(extraction, body: bodySize, left: targetedBodyLeftEdge(extraction, body: bodySize)) : 0,
        // Titoli in grassetto delle dispense Word (WordBoldTitles.swift): la firma si misura solo fuori dai rami che hanno
        // le loro regole e fuori dai documenti monotipografici.
        wordBoldTitles: mono == nil && !isRivistaDpc && !isCodici && !isEstratto && !isGiappichelliPhotoshop
            && !extractionIsDejure(extraction) && wordBoldTitlesSignature(extraction, body: bodySize),
        // Titoli di sezione isolati da stacchi (IsolatedSectionTitles.swift): fuori dai monotipografici (hanno il loro
        // canale) e dai rami con regole proprie.
        isolatedTitles: mono == nil && !isRivistaDpc && !isCodici && !isEstratto && !extractionIsDejure(extraction)
            ? isolatedTitleCalibration(extraction, body: bodySize) : nil,
        // Il documento a testo chiaro su sfondo scuro (decisione 44, terza strada): lo decide l'estrattore, che ha disegnato le pagine.
        lightTextOnDarkDocument: extraction.lightTextOnDarkDocument == true)
}

/// Il formato di pagina più frequente del documento (pt), arrotondato per il conteggio.
/// Helper libero usato dal gate Riviste (in `estimateProfile`) e dal plugin omonimo.
func dominantPageSize(_ extraction: PdfExtraction) -> (Double, Double) {
    var counts: [String: (count: Int, w: Double, h: Double)] = [:]
    for page in extraction.pages {
        let key = "\(Int(page.width.rounded()))x\(Int(page.height.rounded()))"
        let cur = counts[key] ?? (0, page.width, page.height)
        counts[key] = (cur.count + 1, page.width, page.height)
    }
    var best = (count: 0, w: 0.0, h: 0.0)
    for (_, v) in counts where v.count > best.count { best = v }
    return (best.w, best.h)
}

// MARK: - Furniture detection

/// Running headers/footers + per-page colour markers + majority watermarks:
/// short lines (or any-length watermarks) recurring across many pages; plus the
/// page-number folio, removed by PROGRESSION rather than by recurrence (see
/// below). Returns "pageIndex:lineIndex" keys to skip.
///
/// Folio vs content-number (Mattone A). A line whose entire text is one bare
/// number normalises — like every page-number — to the single norm "#". Routing
/// it through the recurring-norm channels collapses every isolated number to
/// that one norm, and because the folio makes "#" recur on most pages it then
/// sweeps away every *content* number that happens to sit on its own line: an
/// index page reference, an article number, a bibliography entry number, a
/// marginal paragraph number. So bare-number lines bypass the recurrence
/// channels entirely and are removed only when they form a folio PROGRESSION —
/// a value tracking v = pageIndex + offset for an offset that recurs across the
/// volume. A number that does not progress (notes restarting from 1, an index
/// reference, a marginal §-number) never matches and is preserved.
/// Vero se la riga APRE una regione d'apparato ESCLUSA dal flusso letto (indice dei nomi/
/// fonti/sentenze → INDEX_ENTRY; sommario/indice generale → TOC_GENERAL): il rilevatore
/// d'apparato (`detectBackMatterApparatus` / `detectFrontMatterNoLeaderIndex`) usa questa
/// riga-testatina per aprire la regione, e le sue pagine sono comunque escluse dalla
/// lettura — quindi NON va rimossa come testatina corrente (la rimozione spezzerebbe il
/// rilevamento e farebbe LEGGERE l'indice). Le regioni LETTE (bibliografia, indice
/// analitico recintato) non sono qui: lì la testatina corrente va rimossa come ovunque.
private func opensExcludedApparatusRegion(_ text: String) -> Bool {
    regexHits(backMatterNameIndexHeadingRegex, text) || regexHits(frontMatterTocHeadingRegex, text)
}

/// La riga di PDFKit unisce due righe FISICHE: gli span con testo stanno su fasce verticali disgiunte (nessuna
/// sovrapposizione oltre mezzo punto). Succede quando PDFKit fonde la testatina o il piè con una riga di contenuto
/// (v24 su iOS 26.5: l'ultima riga di corpo + «Pag.» + folio; v38: la testatina + un titolo vero).
/// Un richiamo in apice o un capolettera si sovrappongono alla fascia della riga e non contano.
func lineJoinsDisjointRows(_ line: PdfTextLine) -> Bool {
    let bands = line.spans.filter { !jsTrim($0.text).isEmpty }
        .map { (low: $0.bbox.y, high: $0.bbox.y + $0.bbox.height) }
        .sorted { $0.low < $1.low }
    guard bands.count >= 2 else { return false }
    var high = bands[0].high
    for band in bands.dropFirst() {
        if band.low >= high - 0.5 { return true }
        high = max(high, band.high)
    }
    return false
}

func detectFurniture(_ extraction: PdfExtraction) -> Set<String> {
    // Dimensione del corpo, per la guardia anti-falso-positivo del canale generalizzato:
    // testatine/folii/footer sono ≤ corpo; le INTESTAZIONI (capitolo/sezione) sono PIÙ GRANDI.
    // Senza questa guardia la norma roman/ordinale collasserebbe "Capitolo II/III/…" in
    // "capitolo #", e quelle intestazioni — tutte alla y d'inizio-capitolo (ancorate) — verrebbero
    // rimosse come mobilia (regressione: si mangia un'intestazione vera).
    let profileForFurniture = estimateProfile(extraction)
    let bodySizeForFurniture = profileForFurniture.bodySize
    struct Candidate { let key: String; let norm: String; var page = 0; var line = 0 }
    struct FolioCandidate { let key: String; let page: Int; let value: Int }
    var bandCandidates: [Candidate] = []
    var colorCandidates: [Candidate] = []
    var generalCandidates: [Candidate] = []
    var bandPages: [String: Set<Int>] = [:]
    var colorPages: [String: Set<Int>] = [:]
    var generalPages: [String: Set<Int>] = [:]
    // Folio detection runs on bare-number lines only, off to the side.
    var folioCandidates: [FolioCandidate] = []
    var offsetPages: [Int: Set<Int>] = [:]
    // Testatina corrente di capitolo: per ogni pagina UNA sola candidata (la riga più in
    // alto, sostanziale, corta, in banda superiore), raggruppata per norma e risolta dopo
    // il ciclo con la guardia di ANCORAGGIO posizionale (vedi RUNNING_HEADER_*).
    struct HeaderCandidate { let key: String; let yFrac: Double }
    var headerCandidatesByNorm: [String: [HeaderCandidate]] = [:]
    // Furniture ricorrente generalizzata (qualunque riga corta sostanziale in banda
    // alta/bassa, non solo la topmost): chiave + pagina + frazione-y, per norma
    // roman-aware. Risolta dopo il ciclo col cluster di posizione (vedi FURNITURE_*).
    struct RecurLine { let key: String; let page: Int; let yFrac: Double }
    var recurCandidatesByNorm: [String: [RecurLine]] = [:]
    // Riga del folio: folii nudi e folii fusi (primo/ultimo token) con la loro quota; righe di banda
    // con la loro quota, per trovare chi condivide la riga del folio.
    struct FusedFolioLine { let key: String; let page: Int; let yFrac: Double; let value: Int; var joinsRows = false }
    var fusedFolioLines: [FusedFolioLine] = []
    struct BandRow { let key: String; let page: Int; let yFrac: Double; let substantial: Bool; let excluded: Bool
        var joinsRows = false }
    var bandRows: [BandRow] = []
    var bareFolioRows: [FusedFolioLine] = []

    func track(_ map: inout [String: Set<Int>], _ norm: String, _ pageIndex: Int) {
        map[norm, default: []].insert(pageIndex)
    }

    for (pageArrayIndex, page) in extraction.pages.enumerated() {
        let height = page.height
        // Candidata-testatina della pagina: la riga PIÙ IN ALTO fra le sostanziali corte
        // in banda superiore (i bare-number/folii sono saltati: non sostanziali).
        var topHeaderKey: String?
        var topHeaderNorm = ""
        var topHeaderYFrac = 0.0
        var topHeaderYTop = -Double.greatestFiniteMagnitude
        for (lineIndex, line) in page.lines.enumerated() {
            let sm = summarizeLine(line)
            if sm.text.utf16.count == 0 { continue }
            let norm = jsTrim(normalizeDigits(sm.text).lowercased())
            let key = "\(page.pageIndex):\(lineIndex)"
            // Bare-number line: a folio candidate, NOT a recurring-norm candidate.
            // It never enters the band/colour/general channels (which would key it
            // under the lumped norm "#"); it is judged solely by the progression
            // pass after the loop. An unparseable bare number (overflows Int) is
            // simply preserved — it is not a page-number folio.
            if norm == BARE_NUMBER_NORM {
                if let value = Int(jsTrim(sm.text)) {
                    folioCandidates.append(FolioCandidate(key: key, page: page.pageIndex, value: value))
                    offsetPages[value - page.pageIndex, default: []].insert(page.pageIndex)
                    let yFracBare = height > 0 ? sm.yTop / height : 0.5
                    if yFracBare >= TOP_BAND || yFracBare <= BOTTOM_BAND {
                        bareFolioRows.append(FusedFolioLine(key: key, page: page.pageIndex, yFrac: yFracBare, value: value))
                    }
                }
                continue
            }
            // CURA MIRATA (TargetedRules.swift): l'interpunzione staccata dopo un richiamo in apice è testo, non mobilia
            // ricorrente. Solo sui documenti del registro; altrove questa riga non esegue nulla.
            if profileForFurniture.targeted.contains(.detachedCallPunctuation),
               targetedIsDetachedCallPunctuation(lineIndex, in: page.lines) {
                continue
            }
            // General majority-recurrence applies at any length.
            generalCandidates.append(Candidate(key: key, norm: norm, page: pageArrayIndex, line: lineIndex))
            track(&generalPages, norm, page.pageIndex)
            let yFrac = height > 0 ? sm.yTop / height : 0.5
            // Riga del folio: una riga in banda alta/bassa il cui PRIMO o ULTIMO token è un intero
            // (folio fuso alla testatina). Giudicata dopo il ciclo per progressione + quota ancorata.
            if yFrac >= TOP_BAND || yFrac <= BOTTOM_BAND, sm.text.utf16.count <= FOLIO_ROW_MAX_CHARS {
                let toks = sm.text.split(separator: " ", omittingEmptySubsequences: true)
                if let first = toks.first, let last = toks.last {
                    for tok in Set([String(first), String(last)]) where tok.utf16.count <= 4 && tok.allSatisfy({ $0.isASCII && $0.isNumber }) {
                        if let value = Int(tok) {
                            fusedFolioLines.append(FusedFolioLine(key: key, page: page.pageIndex, yFrac: yFrac, value: value,
                                                                  joinsRows: lineJoinsDisjointRows(line)))
                            offsetPages[value - page.pageIndex, default: []].insert(page.pageIndex)
                        }
                    }
                }
                // Regola d'oro: una riga di banda che porta CONTENUTO in più — qui le lettere di un elenco del
                // corpo che PDFKit ha fuso con la testatina (v39) — resta, anche se è sulla riga del folio:
                // meglio una testatina letta che una lettera d'elenco persa.
                bandRows.append(BandRow(key: key, page: page.pageIndex, yFrac: yFrac, substantial: isSubstantial(sm.text),
                                        excluded: opensExcludedApparatusRegion(sm.text)
                                            || carriesBodyListMarkers(line, bodySize: bodySizeForFurniture),
                                        joinsRows: lineJoinsDisjointRows(line)))
            }
            // I canali ancorati accettano righe fino a ANCHORED_FURNITURE_MAX_CHARS; sopra, nulla.
            if sm.text.utf16.count > ANCHORED_FURNITURE_MAX_CHARS { continue }
            // Band / colour furniture are short headers/footers/markers only.
            let shortEnough = sm.text.utf16.count <= FURNITURE_MAX_CHARS
            if shortEnough, yFrac >= TOP_BAND || yFrac <= BOTTOM_BAND {
                bandCandidates.append(Candidate(key: key, norm: norm))
                track(&bandPages, norm, page.pageIndex)
            }
            // Sulla DPC i grandi numeri di paragrafo verdi («1.», «2.», a tre volte il corpo) ricorrono su molte
            // pagine con la stessa norma: non sono marcatori di pagina ma l'inizio del titolo di paragrafo
            // (foglia struttura DPC). Altrove invariato.
            let dpcParagraphNumber = profileForFurniture.isRivistaDpc && bodySizeForFurniture > 0
                && sm.fontSize >= DPC_PARAGRAPH_NUMBER_MIN_RATIO * bodySizeForFurniture
            if shortEnough, isSaturated(sm.color), !dpcParagraphNumber {
                colorCandidates.append(Candidate(key: key, norm: norm))
                track(&colorPages, norm, page.pageIndex)
            }
            // Candidata-testatina: riga sostanziale, banda superiore, più in alto vista
            // finora su questa pagina (la testatina sta SOPRA il contenuto: i sotto-titoli
            // di sezione e le note a piè non sono mai la riga più in alto). ESCLUSIONE: una
            // riga che APRE una regione d'apparato esclusa dal flusso (indice nomi/fonti/
            // sentenze, sommario/indice generale) NON è candidata — il rilevatore d'apparato
            // la usa per aprire la regione (le cui pagine sono comunque escluse dalla
            // lettura). Toglierla qui spezzerebbe quel rilevamento (regressione: l'indice
            // verrebbe letto). Le regioni LETTE (bibliografia, indice analitico) non sono qui.
            if isSubstantial(sm.text), yFrac >= TOP_BAND, sm.yTop > topHeaderYTop,
               !opensExcludedApparatusRegion(sm.text) {
                topHeaderYTop = sm.yTop
                topHeaderKey = key
                topHeaderNorm = norm
                topHeaderYFrac = yFrac
            }
            // Furniture ricorrente generalizzata: ogni riga corta sostanziale, ≤ corpo
            // (le intestazioni vere sono PIÙ GRANDI → escluse), in banda ALTA o BASSA (non
            // solo topmost), per norma roman-aware. Esclusa chi apre una regione d'apparato
            // (come il mattone 1). Risolta dopo il ciclo con l'ancoraggio σ.
            // Questo canale NON è topmost e resta al tetto corto FURNITURE_MAX_CHARS: una riga lunga
            // non-topmost ancorata a σ≈0 su 3 pagine è il TITOLO di un atto stampato più volte in testa
            // alla pagina (Codice penale: una legge in stralcio in tre sezioni, titolo di tre righe),
            // non una testatina — col tetto a 120 ne perdeva le righe 2 e 3 (visto in rete, 2026-10-07).
            if shortEnough, isSubstantial(sm.text),
               bodySizeForFurniture <= 0 || sm.fontSize <= bodySizeForFurniture + 0.3,
               yFrac >= FURNITURE_TOP_BAND || yFrac <= FURNITURE_BOTTOM_BAND,
               !opensExcludedApparatusRegion(sm.text),
               !looksLikeStructureHeading(sm.text) {
                recurCandidatesByNorm[furnitureNorm(sm.text), default: []].append(
                    RecurLine(key: key, page: page.pageIndex, yFrac: yFrac))
            }
        }
        if let key = topHeaderKey {
            headerCandidatesByNorm[topHeaderNorm, default: []].append(
                HeaderCandidate(key: key, yFrac: topHeaderYFrac))
        }
    }

    let minPages = max(5, Int((Double(extraction.pageCount) * 0.15).rounded(.up)))
    let majorityPages = max(5, Int((Double(extraction.pageCount) * 0.5).rounded(.up)))
    var furniture: Set<String> = []
    for c in bandCandidates where (bandPages[c.norm]?.count ?? 0) >= minPages {
        furniture.insert(c.key)
    }
    for c in colorCandidates where (colorPages[c.norm]?.count ?? 0) >= minPages {
        furniture.insert(c.key)
    }
    for c in generalCandidates where (generalPages[c.norm]?.count ?? 0) >= majorityPages {
        furniture.insert(c.key)
    }
    // Folio progression. An offset is a folio slot when a bare number equal to
    // pageIndex + offset recurs on at least `minPages` DISTINCT pages — the same
    // 15 % recurrence floor the band/colour channels use. The global counter does
    // not reset and tolerates blank divider pages (they simply miss the slot; the
    // surrounding folios still satisfy v = p + offset). Several offsets can
    // qualify when unnumbered inserts shift the printed-page/PDF-page delta along
    // the volume — each stable run keeps its own offset.
    let folioOffsets = Set(offsetPages.compactMap { $0.value.count >= minPages ? $0.key : nil })
    for c in folioCandidates where folioOffsets.contains(c.value - c.page) {
        furniture.insert(c.key)
    }
    // Riga del folio (vedi FOLIO_ROW_*). Primo passo: le righe-folio per progressione (nude o fuse) con
    // la loro quota. Uno SLOT è una quota a cui i folii ricorrono ancorati (σ < LOCK) su ≥ pagine minime.
    // Secondo passo: ogni riga-folio in uno slot è mobilia (fusa: la testatina intera), e con lei ogni
    // altra riga di banda della stessa pagina sulla stessa quota (|Δ| < LOCK), sostanziale, corta, che
    // non apre una regione d'apparato.
    // Lo scarto folio−pagina della riga del folio ha il pavimento dello SLOT (5 %), non quello del canale
    // folio (15 %): la quota ancorata è già la guardia. Serve quando il folio stampato riparte più volte nel
    // volume (v24: ristampa in cinque tomi, cinque scarti da ~45-77 pagine, sotto il 15 % su iOS 26.5).
    let slotMinPages = max(FOLIO_ROW_MIN_PAGES, Int((Double(extraction.pageCount) * FOLIO_ROW_MIN_FRACTION).rounded(.up)))
    let rowOffsets = Set(offsetPages.compactMap { $0.value.count >= slotMinPages ? $0.key : nil })
    let folioRows = (bareFolioRows + fusedFolioLines).filter { rowOffsets.contains($0.value - $0.page) }
    var slotRows: [FusedFolioLine] = []
    for row in folioRows {
        let near = folioRows.filter { abs($0.yFrac - row.yFrac) < RUNNING_HEADER_POSITION_LOCK }
        if Set(near.map { $0.page }).count >= slotMinPages { slotRows.append(row) }
    }
    if !slotRows.isEmpty {
        var rowsByPage: [Int: [BandRow]] = [:]
        var excludedKeys: Set<String> = []
        for r in bandRows {
            rowsByPage[r.page, default: []].append(r)
            if r.excluded { excludedKeys.insert(r.key) }
        }
        for folio in slotRows {
            // La riga-folio che APRE una regione d'apparato esclusa («Indice della giurisprudenza 587») resta: il
            // rilevatore d'apparato la usa per aprire la regione (le cui pagine sono escluse dalla lettura); toglierla
            // qui farebbe LEGGERE l'indice (regressione vista su v26: +325 segmenti di indice).
            // Regola d'oro (giro «titoli e testatine»): una riga che PDFKit ha fuso con una riga di CONTENUTO (fasce
            // verticali disgiunte, `lineJoinsDisjointRows`) non si toglie mai — toglierla intera cancellava il
            // contenuto (v24 su iOS 26.5: 64 righe di corpo col «Pag.» in coda; v38: cinque titoli
            // veri sotto la testatina; v12: un numero di paragrafo). Meglio la testatina letta.
            if !excludedKeys.contains(folio.key), !folio.joinsRows { furniture.insert(folio.key) }
            for r in rowsByPage[folio.page] ?? [] where r.key != folio.key && r.substantial && !r.excluded && !r.joinsRows
                && abs(r.yFrac - folio.yFrac) < RUNNING_HEADER_POSITION_LOCK {
                furniture.insert(r.key)
            }
        }
    }
    // Testatine correnti di capitolo (NUOVO canale, indipendente dal pavimento del 15%).
    // Una candidata-testatina ricorrente su >= RUNNING_HEADER_MIN_PAGES pagine e ANCORATA
    // alla stessa frazione-y (σ < RUNNING_HEADER_POSITION_LOCK) è una testatina corrente:
    // additivo (unione col resto). La doppia guardia — riga PIÙ IN ALTO della pagina +
    // posizione ancorata — esclude per costruzione note a piè (in basso) e sotto-titoli di
    // sezione collassati dalla normalizzazione cifre (mai la riga più in alto). Verificato
    // a ZERO falsi positivi su corpo/note su 10 volumi reali (banco PDFKit).
    // Documento MONOTIPOGRAFICO (dispense, MonoTitles.swift): i due canali di ricorrenza a poche pagine
    // (testatina in cima, ricorrenza generalizzata) NON si applicano. A taglie grandi (40-47 pt) una parola
    // sola occupa la prima riga della pagina: se la stessa parola apre la pagina su tre pagine alla stessa
    // quota, il canale la scambiava per testatina e la TOGLIEVA dal corpo (nove parole di corpo su due
    // dispense), e toglieva l'etichetta «CAP. N» dei capitoli (riga a sé per PDFKit). Sui 10 documenti
    // monotipografici del corpus tutte le rimozioni di questi due canali erano falsi; le testatine vere di un
    // documento monotipografico sarebbero comunque nello stesso stile del corpo e restano ai canali a soglia
    // alta (banda/colore ≥ 15 %, maggioranza ≥ 50 %) e ai folii. Nel dubbio non si toglie testo.
    let monotypographic = profileForFurniture.mono != nil
    for (_, candidates) in headerCandidatesByNorm where !monotypographic && candidates.count >= RUNNING_HEADER_MIN_PAGES {
        let ys = candidates.map { $0.yFrac }
        let mean = ys.reduce(0, +) / Double(ys.count)
        let variance = ys.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(ys.count)
        if variance.squareRoot() < RUNNING_HEADER_POSITION_LOCK {
            for c in candidates { furniture.insert(c.key) }
        }
    }
    // Furniture ricorrente generalizzata (additivo, unione col resto). Stessa logica del
    // mattone 1 — ricorrenza ≥ FURNITURE_RECUR_MIN_PAGES pagine + ANCORAGGIO σ <
    // RUNNING_HEADER_POSITION_LOCK su TUTTE le occorrenze — ma applicata a QUALUNQUE riga
    // corta sostanziale in banda alta/bassa (non solo la topmost), con norma roman-aware.
    // Il σ su tutte le occorrenze è la guardia di precisione: una riga di corpo o una nota
    // a piè (y variabile da pagina a pagina) non si ancora mai a σ≈0; solo testatine/folii/
    // footer lo fanno. Se un'INTESTAZIONE vera dello stesso testo comparisse a una y diversa
    // (raggruppata nella stessa norma), il suo outlier alza σ oltre LOCK e l'intera norma NON
    // è rimossa (conservativo: si manca la mobilia ma non si tocca mai il contenuto). Sul
    // campione reale i running-header sono a σ=0.0000 (nessun outlier) → presi senza perdita.
    for (_, lines) in recurCandidatesByNorm where !monotypographic {
        let pages = Set(lines.map { $0.page })
        guard pages.count >= FURNITURE_RECUR_MIN_PAGES else { continue }
        let ys = lines.map { $0.yFrac }
        let mean = ys.reduce(0, +) / Double(ys.count)
        let variance = ys.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(ys.count)
        if variance.squareRoot() < RUNNING_HEADER_POSITION_LOCK {
            for c in lines { furniture.insert(c.key) }
        }
    }
    // IL TITOLO CHE LA TESTATINA RIPETE NON È MOBILIA (giro «rifiniture e cure per capacità», voce 2.1). In molti libri la
    // testatina corrente di ogni pagina di un capitolo ripete il titolo del capitolo: stesso testo, quindi stessa norma, e
    // i canali per ricorrenza (banda, testatina in cima) toglievano anche il titolo VERO della pagina d'apertura — testo
    // perso in silenzio. La forma che li distingue è la taglia: la testatina ricorre piccola su molte pagine, il titolo
    // compare una volta, molto più grande. In una norma con almeno tre righe, le righe composte almeno 1,25 volte la taglia
    // più frequente della norma e almeno 1,5 pt sopra il corpo, se sono al più un terzo della norma, non sono mobilia
    // (una sezione breve può avere la pagina divisoria e la pagina d'apertura col titolo grande, e poche testatine).
    // Una testatina che cambia taglia fra recto e verso (metà e metà) resta mobilia: non è rara.
    if bodySizeForFurniture > 0 {
        // Solo le norme che hanno righe di mobilia, con le loro righe di testo (almeno due lettere) e la loro taglia: si
        // riassumono di nuovo solo quelle righe (poche: testatine e simili), non tutto il libro.
        let furnitureNorms = Set(generalCandidates.lazy.filter { furniture.contains($0.key) }.map { $0.norm })
        var sizesByNorm: [String: [(key: String, size: Double)]] = [:]
        for c in generalCandidates where furnitureNorms.contains(c.norm) {
            let sm = summarizeLine(extraction.pages[c.page].lines[c.line])
            if sm.fontSize > 0, isSubstantial(sm.text) { sizesByNorm[c.norm, default: []].append((c.key, sm.fontSize)) }
        }
        for (_, members) in sizesByNorm where members.count >= 3 && members.contains(where: { furniture.contains($0.key) }) {
            var modal: [Double: Int] = [:]
            for m in members { modal[(m.size * 2).rounded() / 2, default: 0] += 1 }
            guard let mode = modal.max(by: { $0.value < $1.value || ($0.value == $1.value && $0.key > $1.key) })?.key
            else { continue }
            let big = members.filter { $0.size >= max(bodySizeForFurniture + 1.5, mode * 1.25) }
            guard !big.isEmpty, big.count * 3 <= members.count else { continue }
            for b in big { furniture.remove(b.key) }
        }
    }
    // LE RIGHE CHE RICORRONO IN MEZZO AL TESTO SONO TESTO (RecurringContent.swift): prima dei rami, che le loro testatine le riconoscono per altra via.
    furniture.subtract(contentAmidRecurringLines(
        extraction, furniture, candidates: generalCandidates.map { ($0.key, $0.norm, $0.page, $0.line) }, pagesOfNorm: { generalPages[$0]?.count ?? 0 }))
    // Ramo Riviste (porta DPC): testatine correnti separate per posizione (additivo).
    // Gated → no-op altrove, byte-identico (v13/manuali non sfiorati).
    if profileForFurniture.isRivistaDpc {
        furniture.formUnion(rivistaRunningHeaderFurniture(extraction))
    }
    // Ramo Codici (porta isCodici): testatine-range «ARTT. N-M», banner «CODICE …»,
    // testatine TITOLO col trattino in cima (additivo). Gated → no-op altrove. Poi ESENTA
    // la prima occorrenza di ogni LIBRO (tolto dal recur del tronco) così diventa la
    // radice-intestazione dell'albero (le successive restano testatine rimosse).
    if profileForFurniture.isCodici {
        furniture.formUnion(codiciFurnitureLines(extraction))
    }
    return furniture
}

private let LIST_MARKER_TOKEN_RE = try! NSRegularExpression(pattern: "^(?:[a-z]|[ivx]{1,4})\\)$")

/// Vero se la riga ha uno span alla TAGLIA DEL CORPO (±0,3) fatto solo di marcatori d'elenco («a)», «b)»,
/// «iv)»): è la firma di una fusione di PDFKit fra la testatina (più piccola) e le lettere di un elenco
/// del corpo che stanno alla stessa quota (giro «ancore», v39 pp. 62-63). Guardia la più stretta
/// possibile: serve lo span a taglia di corpo E che contenga soltanto marcatori.
func carriesBodyListMarkers(_ line: PdfTextLine, bodySize: Double) -> Bool {
    guard bodySize > 0 else { return false }
    for span in line.spans where abs(span.fontSize - bodySize) <= 0.3 {
        let toks = span.text.split(separator: " ", omittingEmptySubsequences: true).map(String.init)
        guard !toks.isEmpty else { continue }
        if toks.allSatisfy({ LIST_MARKER_TOKEN_RE.firstMatch(in: $0, range: NSRange($0.startIndex..<$0.endIndex, in: $0)) != nil }) {
            return true
        }
    }
    return false
}

/// Testatine correnti della Rivista DPC che sfuggono al position-lock perché il TITOLO
/// omonimo (la prima comparsa, a metà pagina = contenuto) sta nella stessa norma e alza
/// σ oltre LOCK. Le si riconosce SEPARANDO PER POSIZIONE: di un testo che ricorre identico
/// (norma furniture, cifre/romani normalizzati) ed è in banda-ALTA su ≥ `RIVISTA_HEADER_MIN_PAGES`
/// pagine distinte, con ≥ `RIVISTA_HEADER_TOPBAND_RATIO` delle occorrenze in banda alta, si
/// rimuovono SOLO le occorrenze in banda alta. La rara occorrenza fuori-banda (il titolo)
/// resta letta → net-A sicuro per costruzione. Solo testa (≥ TOP_BAND): i footer restano ai
/// canali esistenti. Ritorna le chiavi "page:lineIndex" da scartare.
func rivistaRunningHeaderFurniture(_ extraction: PdfExtraction) -> Set<String> {
    struct Occ { let key: String; let page: Int; let yFrac: Double; let top: Bool }
    var byNorm: [String: [Occ]] = [:]
    for page in extraction.pages {
        let height = page.height
        for (lineIndex, line) in page.lines.enumerated() {
            let sm = summarizeLine(line)
            guard isSubstantial(sm.text) else { continue }   // ≥2 lettere: esclude folii nudi
            let yFrac = height > 0 ? sm.yTop / height : 0.5
            let norm = furnitureNorm(sm.text)
            byNorm[norm, default: []].append(
                Occ(key: "\(page.pageIndex):\(lineIndex)", page: page.pageIndex,
                    yFrac: yFrac, top: yFrac >= TOP_BAND))
        }
    }
    var furniture: Set<String> = []
    for (_, occ) in byNorm {
        let topOcc = occ.filter { $0.top }
        let topPages = Set(topOcc.map { $0.page })
        guard topPages.count >= RIVISTA_HEADER_MIN_PAGES,
              Double(topOcc.count) >= RIVISTA_HEADER_TOPBAND_RATIO * Double(occ.count) else { continue }
        for o in topOcc { furniture.insert(o.key) }
    }
    return furniture
}

// MARK: - Classification

/// Candidata del canale a colore (D4): riga corta, sostanziale, di colore saturo e lontano da quello del
/// corpo, a taglia almeno ≈ corpo.
func isColorHeadingCandidate(_ line: LineSummary, _ profile: Profile) -> Bool {
    let ratio = (profile.bodySize > 0 && line.fontSize > 0) ? line.fontSize / profile.bodySize : 0.0
    return line.text.utf16.count <= HEADING_MAX_CHARS
        && isSubstantial(line.text)
        && isSaturated(line.color)
        && colorDistance(line.color, profile.bodyColor) > COLOR_DISTANCE_MIN
        && (ratio == 0 || ratio >= COLOR_HEADING_MIN_RATIO)
}

// ── Guardia «paragrafo colorato» del canale a colore (giro «titoli e testatine», 2026-10-07) ──
//
// Il canale a colore promuove a titolo ogni riga candidata, perché la soglia «corta» (120 caratteri) la
// supera anche una riga piena di paragrafo. Un PARAGRAFO tutto colorato a taglia di corpo — gli abstract
// tradotti della Rivista DPC, un elenco di autori in link blu — diventava una pila di titoli di livello 3,
// uno per riga (misura dei titoli: 252 + 173 inventati nelle due Riviste). Una sequenza di ≥ 3 righe
// consecutive candidate, dello stesso colore e della stessa taglia, a passo di riga normale (≤ 1,6 × la
// taglia), a taglia di corpo (< 1,12 × corpo) e con ≥ 2 righe che arrivano al margine destro della colonna,
// è un paragrafo: resta corpo, letta. Il vincolo di taglia salva i titoli colorati su tre righe a taglia
// maggiore del corpo; quello delle righe piene, i titoli colorati che vanno a capo corti.
let COLORED_PARAGRAPH_MIN_LINES = 3
let COLORED_PARAGRAPH_MIN_FULL_LINES = 2
let COLORED_PARAGRAPH_MAX_PITCH_RATIO = 1.6
let COLORED_PARAGRAPH_MAX_SIZE_RATIO = 1.12

/// Indici (in `lines`, già senza mobilia) delle righe candidate al canale a colore che formano un paragrafo
/// colorato (vedi sopra): restano corpo.
func coloredParagraphLineIndices(_ lines: [LineSummary], _ profile: Profile, pageWidth: Double) -> Set<Int> {
    let body = profile.bodySize
    guard body > 0, lines.count >= COLORED_PARAGRAPH_MIN_LINES else { return [] }
    let flags = lines.map { isColorHeadingCandidate($0, profile) }
    guard flags.filter({ $0 }).count >= COLORED_PARAGRAPH_MIN_LINES else { return [] }
    // colonna della pagina: bordo destro al 90° percentile e bordo sinistro minimo delle righe a taglia di
    // corpo (con meno di tre, l'estensione di tutte le righe)
    let bodyLines = lines.filter { abs($0.fontSize - body) < 0.6 }
    let colX0: Double, colX1: Double
    if bodyLines.count >= 3 {
        let x1s = bodyLines.map { $0.x1 }.sorted()
        colX1 = x1s[Int(0.9 * Double(x1s.count - 1))]
        colX0 = bodyLines.map { $0.x0 }.min() ?? 0
    } else {
        colX1 = lines.map { $0.x1 }.max() ?? pageWidth
        colX0 = lines.map { $0.x0 }.min() ?? 0
    }
    var out: Set<Int> = []
    var i = 0
    while i < lines.count {
        guard flags[i] else { i += 1; continue }
        var j = i + 1
        while j < lines.count, flags[j], lines[j].color == lines[i].color,
              abs(lines[j].fontSize - lines[i].fontSize) < 0.5,
              lines[j - 1].yBottom - lines[j].yBottom > 0,
              lines[j - 1].yBottom - lines[j].yBottom <= COLORED_PARAGRAPH_MAX_PITCH_RATIO * lines[i].fontSize {
            j += 1
        }
        let group = Array(i..<j)
        let full = group.filter { lines[$0].x1 >= colX1 - 0.10 * (colX1 - colX0) }.count
        let bodySized = group.allSatisfy { lines[$0].fontSize / body < COLORED_PARAGRAPH_MAX_SIZE_RATIO }
        if group.count >= COLORED_PARAGRAPH_MIN_LINES, full >= COLORED_PARAGRAPH_MIN_FULL_LINES, bodySized {
            out.formUnion(group)
        }
        i = j
    }
    return out
}

/// Riga che è SOLO un indirizzo web o di posta (colophon, retro di copertina): mai un titolo, anche se grande o
/// colorata (giro «titoli e testatine»: cinque titoli falsi così su v19-v20, due Riviste, v38).
private let URL_OR_MAIL_LINE_RE = try! NSRegularExpression(
    pattern: "^\\s*(?:(?:https?://|www\\.)\\S+|[\\w.+-]+@[\\w-]+(?:\\.[\\w-]+)+)\\s*$", options: [.caseInsensitive])

/// Riga che è soltanto un indirizzo web o di posta.
func isUrlOrMailLine(_ text: String) -> Bool {
    URL_OR_MAIL_LINE_RE.firstMatch(in: text, range: NSRange(text.startIndex..<text.endIndex, in: text)) != nil
}

func classify(_ line: LineSummary, _ profile: Profile) -> Kind {
    let kind = classifyByTypography(line, profile)
    // Un indirizzo da solo non è mai un titolo; resta corpo (le note che lo portano a capo restano note).
    if case .heading = kind, isUrlOrMailLine(line.text) {
        return .body
    }
    return kind
}

private func classifyByTypography(_ line: LineSummary, _ profile: Profile) -> Kind {
    let bodySize = profile.bodySize
    let short = line.text.utf16.count <= HEADING_MAX_CHARS
    let ratio = (bodySize > 0 && line.fontSize > 0) ? line.fontSize / bodySize : 0.0

    // Colour-distinct, substantial, at-least-body-size short lines are heading
    // candidates regardless of size (D4).
    let colorHeading = isColorHeadingCandidate(line, profile)

    if colorHeading {
        if ratio >= HEADING_2_RATIO { return .heading(level: 1) }
        if ratio >= HEADING_3_RATIO { return .heading(level: 2) }
        return .heading(level: 3)
    }

    if ratio == 0 { return .body }

    if short {
        if ratio >= HEADING_1_RATIO { return .heading(level: 1) }
        if ratio >= HEADING_2_RATIO { return .heading(level: 2) }
        if ratio >= HEADING_3_RATIO { return .heading(level: 3) }
        if line.bold && ratio >= HEADING_4_BOLD_RATIO { return .heading(level: 4) }
    }
    if ratio <= NOTE_RATIO { return .note }
    return .body
}

// MARK: - Glossa laterale: discriminazione geometrica (posizione, non sola dimensione)

/// Vero se `sm` (già di taglia-nota: piccola) è una GLOSSA LATERALE: sta tutta
/// FUORI dalla colonna del corpo (a sinistra o a destra), è testo alfabetico vero
/// e non è un numero romano di capitolo. `columnKnown` falso → ASTENSIONE (resta
/// nota): nel dubbio non si scarta. La colonna `[colX0, colX1]` è stimata
/// PER-PAGINA dal chiamante (i margini si alternano recto/verso).
func isLateralGloss(_ sm: LineSummary, colX0: Double, colX1: Double, columnKnown: Bool) -> Bool {
    guard columnKnown else { return false }
    let outside = sm.x1 < colX0 - GLOSS_MARGIN_TOLERANCE || sm.x0 > colX1 + GLOSS_MARGIN_TOLERANCE
    guard outside else { return false }
    guard isSubstantial(sm.text) else { return false }   // ≥2 lettere → esclude folii numerici
    if isRomanNumeralOnly(sm.text) { return false }       // romano di capitolo = furniture, non glossa
    return true
}

/// Vero se la riga sta sopra o sotto almeno cinque righe di testo, per almeno metà della sua larghezza: è dentro una colonna, quindi non è una glossa.
func standsInTextColumn(_ sm: LineSummary, _ bodyX0s: [Double], _ bodyX1s: [Double]) -> Bool {
    zip(bodyX0s, bodyX1s).filter { min($1, sm.x1) - max($0, sm.x0) >= 0.5 * max(1, sm.x1 - sm.x0) }.count >= 5
}

/// Mediana di un vettore (robusta agli outlier). 0 su vettore vuoto. Per pari
/// restituisce l'elemento superiore-mediano (sufficiente per la stima di colonna).
func median(_ xs: [Double]) -> Double {
    guard !xs.isEmpty else { return 0 }
    return xs.sorted()[xs.count / 2]
}

/// Vero se il testo (a meno di un punto finale) è composto SOLO da lettere romane
/// `[IVXLCDM]` (numero romano di capitolo/sezione a margine, da non scambiare per
/// glossa). Cap di lunghezza per evitare falsi su parole maiuscole lunghe.
func isRomanNumeralOnly(_ text: String) -> Bool {
    var t = jsTrim(text)
    if t.hasSuffix(".") { t.removeLast() }
    t = jsTrim(t)
    guard !t.isEmpty, t.utf16.count <= 8 else { return false }
    let roman: Set<Character> = ["I", "V", "X", "L", "C", "D", "M"]
    return t.allSatisfy { roman.contains($0) }
}

// MARK: - Front-matter: apparato (scartabile) vs contenuto (protetto)

// L'apparato iniziale del volume — frontespizio/colophon e indice/sommario — è
// navigazione visiva e dati editoriali: tedio per chi ascolta. Si riconosce SOLO
// nella regione iniziale (per non toccare il back-matter, cantiere a parte) e con
// segnali AUTO-IDENTIFICANTI che NON compaiono nella prosa: così la PREFAZIONE /
// INTRODUZIONE / PREMESSA (contenuto vero, prosa) non li matcha mai e resta letta —
// protezione assoluta del contenuto. Nel dubbio: NON apparato (letto).
let FRONT_MATTER_REGION_FRACTION = 0.25
let FRONT_MATTER_REGION_FLOOR = 30
/// Una pagina è indice/sommario se ha almeno così tante righe con leader puntinato.
let INDEX_MIN_LEADER_LINES = 3

/// Pagine [0, limite) in cui si cerca l'apparato di front-matter. Generoso quanto
/// basta a coprire indici lunghi (codici), ma sempre lontano dal back-matter.
func frontMatterRegionLimit(_ pageCount: Int) -> Int {
    max(FRONT_MATTER_REGION_FLOOR, Int(Double(pageCount) * FRONT_MATTER_REGION_FRACTION))
}

/// Pattern di COLOPHON/pagina legale, auto-identificanti (mai in prosa di
/// prefazione): ISBN, "tutti i diritti riservati", "finito di stampare",
/// "© copyright"/"copyright <anno>", SIAE. NON si usano parole legali generiche
/// (copyright/diritti/legge) perché una prefazione può citarle.
private let frontMatterColophonRegex = try! NSRegularExpression(
    pattern: "\\bISBN[\\s:]*\\d|tutti i diritti(\\s+sono)?\\s+riservati|finito di stampare"
        + "|©\\s*copyright|copyright\\s*©|copyright\\s*\\d{4}|©\\s*\\d{4}|\\bS\\.I\\.A\\.E",
    options: [.caseInsensitive])
/// Voce d'indice: leader puntinato (≥4 caratteri-punto, anche spaziati di un
/// soffio). La prosa non ha leader; richiedere ≥3 righe per pagina è la guardia.
private let frontMatterLeaderRegex =
    try! NSRegularExpression(pattern: "[.\u{2026}\u{00B7}](\\s?[.\u{2026}\u{00B7}]){3,}")

private func regexHits(_ re: NSRegularExpression, _ s: String) -> Bool {
    re.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s)) != nil
}
/// Vero se la pagina (sue righe di contenuto) porta almeno un segno dell'editore. Per saltarla ne serve di più: `isPublisherPage` (SkippedPages.swift).
func isFrontMatterColophon(_ content: [LineSummary]) -> Bool {
    content.contains { regexHits(frontMatterColophonRegex, $0.text) }
}
/// Vero se la pagina è un indice/sommario (≥ `INDEX_MIN_LEADER_LINES` voci a leader col loro numero di pagina, SkippedPages.swift).
func isFrontMatterIndex(_ content: [LineSummary]) -> Bool {
    indexEntryCount(content) >= INDEX_MIN_LEADER_LINES
}
/// Ciò che la riga ha dopo il suo ultimo leader puntinato (le lacune fra parentesi non contano, vedi `hasIndexLeader`); `nil` se non ne ha.
func textAfterLastIndexLeader(_ s: String) -> String? {
    let ns = s as NSString
    return frontMatterLeaderRegex.matches(in: s, range: NSRange(location: 0, length: ns.length))
        .last { !isBracketedGap(ns, $0.range) }.map { ns.substring(from: $0.range.location + $0.range.length) }
}
/// Vero se la riga finisce in un riferimento di pagina, come la voce di un indice senza puntini.
func endsWithPageReference(_ s: String) -> Bool { regexHits(indexEntryPageRefRegex, s) }

/// Vero se la riga ha almeno un leader puntinato che NON è una lacuna fra parentesi. I puntini chiusi fra parentesi quadre o
/// tonde dello stesso tipo, anche con spazi dentro («[.....]», «( .... )»), sono gli spazi da completare delle pagine di
/// quesiti, non la guida che porta al numero di pagina di un indice: contati come leader facevano di una pagina intera di quesiti
/// un sommario, escluso dalla lettura (giro «modulo e sommario», 2026-11-21, decisione del maintainer; diagnosi e misura nel
/// § 44.4 di docs/BANCO_OCR.md). Un leader vero fuori dalle parentesi, sulla stessa riga, conta come prima.
func hasIndexLeader(_ s: String) -> Bool { textAfterLastIndexLeader(s) != nil }

/// Vero se il tratto `r` di `ns` sta subito fra due parentesi dello stesso tipo, quadre o tonde, al più con spazi in mezzo.
private func isBracketedGap(_ ns: NSString, _ r: NSRange) -> Bool {
    func isBlank(_ c: unichar) -> Bool { c == 0x20 || c == 0x09 || c == 0xA0 }
    var i = r.location - 1
    while i >= 0, isBlank(ns.character(at: i)) { i -= 1 }
    var j = r.location + r.length
    while j < ns.length, isBlank(ns.character(at: j)) { j += 1 }
    guard i >= 0, j < ns.length else { return false }
    let open = ns.character(at: i), close = ns.character(at: j)
    return (open == 0x5B && close == 0x5D) || (open == 0x28 && close == 0x29)   // [ … ]  ( … )
}

// MARK: - Back-matter: apparato finale (scartabile) vs contenuto (protetto)

// Simmetrico al front-matter (§ docs/BACK_MATTER.md). L'apparato di coda — colophon
// finale, indice/sommario generale ripetuto, indice dei nomi/fonti/sentenze citate —
// è navigazione/dati editoriali: tedio per chi ascolta. Si riconosce SOLO nella
// regione FINALE e con segnali AUTO-IDENTIFICANTI (gli stessi del front-matter: regex
// colophon, leader puntinato) più, per l'indice dei nomi, il TITOLO di sezione.
//
// L'INDICE ANALITICO (per argomento/alfabetico) è RECINTATO: il suo titolo è in
// deny-list, resta LETTO (cantiere INDICE, non toccato — vedi
// docs/ANALYSIS_INDICE_DUE_COLONNE_ORDINE.md). Empiricamente l'analitico è SENZA
// leader (voci con riferimenti inline), quindi il segnale-leader non lo prende mai.
//
// La doppia natura vale anche qui: una APPENDICE/POSTFAZIONE è prosa → non matcha
// nessun segnale → resta LETTA (protezione per costruzione, come la prefazione nel
// front-matter). Nel dubbio: NON apparato (letto).
let BACK_MATTER_REGION_FRACTION = 0.25
let BACK_MATTER_REGION_FLOOR = 30
/// Una pagina di colophon è SPARSA: poche righe di contenuto. La guardia evita di
/// scartare un'intera pagina di corpo (densa) che citasse un marcatore di colophon.
let COLOPHON_MAX_CONTENT_LINES = 20
/// Frazione minima di righe-voce (che finiscono in un riferimento di pagina) perché
/// una pagina conti come "FORTEMENTE strutturata a indice": indice fonti v23
/// ~0.5, corpo v23 ≤0.28. È la soglia per la continuazione di regione senza
/// testatina (le pagine successive dell'indice fonti, senza titolo).
let INDEX_PAGE_MIN_ENTRY_FRACTION = 0.35
/// "DEBOLMENTE strutturata a indice": frazione bassa MA con un numero assoluto alto
/// di righe-voce — le voci multi-riga (v26 sentenze: frac ~0.27, ma ~30 righe-voce
/// per pagina). Distingue una pagina d'indice da una pagina di corpo con un titolo
/// ambiguo ("Le fonti" di un capitolo: frac 0.04, 2 righe-voce). Serve a CONFERMARE
/// la testatina/titolo prima di aprire la regione o scartare: un titolo da solo non basta.
let INDEX_PAGE_WEAK_ENTRY_FRACTION = 0.20
let INDEX_PAGE_WEAK_MIN_ENTRIES = 10
/// Servono almeno così tante righe di contenuto perché valga la pena valutare la
/// struttura a indice (sotto: troppo sparsa → astensione, letta).
let INDEX_PAGE_MIN_LINES = 6

/// Pagine [inizio, fine) in cui si cerca l'apparato di coda. Sempre OLTRE la regione
/// di front-matter (niente sovrapposizione) e generosa quanto basta a coprire il
/// colophon dopo un indice analitico lungo. I segnali auto-identificanti danno la
/// precisione; lo scope dà solo il confine.
func backMatterRegionStart(_ pageCount: Int) -> Int {
    let span = max(BACK_MATTER_REGION_FLOOR, Int(Double(pageCount) * BACK_MATTER_REGION_FRACTION))
    return max(frontMatterRegionLimit(pageCount), pageCount - span)
}

/// Natura della regione indice di coda propagata in avanti.
enum BackMatterIndexKind { case nameIndex, analytical }
/// Natura del titolo di sezione riconosciuto su una pagina.
enum BackMatterHeading { case nameIndex, analytical, bibliography }

// `(?:\d{1,4}\s+)?` tollera il FOLIO incollato a inizio testatina ("554 Indice
// cronologico delle sentenze citate"): la testatina RIPETUTA sulle pagine d'indice è
// il segnale più robusto quando le voci sono multi-riga (v26 sentenze: ogni voce
// si avvolge su 3-6 righe, solo l'ultima finisce nel riferimento → frazione di
// righe-voce bassa, ~0.27, sotto la soglia di struttura; la testatina la riconosce).
/// Titolo di un indice DEI NOMI / DELLE FONTI / DELLE SENTENZE (apparato, scartabile).
/// Auto-identificante: queste frasi non compaiono come prosa di contenuto. `LE FONTI`
/// è ancorato a fine riga per non matchare "le fonti del diritto" (prosa/heading).
private let backMatterNameIndexHeadingRegex = try! NSRegularExpression(
    pattern: "^\\s*(?:\\d{1,4}\\s+)?("
        + "indice\\s+(dei\\s+nomi|onomastico|degli\\s+autori|delle\\s+fonti"
        + "|(cronologico\\s+)?delle\\s+sentenze|della\\s+giurisprudenza|delle\\s+opere)"
        + "|le\\s+fonti\\s*$|fonti\\s+di\\s+tradizione|giurisprudenza\\s+citata"
        + ")",
    options: [.caseInsensitive])
/// Titolo dell'indice ANALITICO/alfabetico per argomento — RECINTATO: resta letto
/// (sentiero INDICE, non toccato). La deny-list protegge il fence per costruzione.
private let backMatterAnalyticalHeadingRegex = try! NSRegularExpression(
    pattern: "^\\s*(?:\\d{1,4}\\s+)?indice\\s+(analitico|alfabetico)",
    options: [.caseInsensitive])
/// Titolo di BIBLIOGRAFIA / LETTERATURA / RIFERIMENTI: per decisione di prodotto la
/// bibliografia resta LETTA (è prevalentemente per-capitolo, contenuto curato — vedi
/// docs/BACK_MATTER.md). Un titolo di bibliografia CHIUDE ogni regione indice aperta,
/// così una bibliografia che segue un indice nomi non viene mai scartata.
private let backMatterBibliographyHeadingRegex = try! NSRegularExpression(
    pattern: "^\\s*(?:\\d{1,4}\\s+)?(bibliografia|letteratura|riferimenti\\s+bibliografici"
        + "|opere\\s+citate|fonti(\\s|,|\\.|$))",
    options: [.caseInsensitive])
/// Una riga-voce d'indice finisce in un riferimento di pagina: una cifra (con
/// eventuale `s./ss./nt./n.` e punteggiatura di chiusura) a fine riga.
private let indexEntryPageRefRegex = try! NSRegularExpression(
    pattern: "[0-9]\\s*(s{1,2}\\.|n(t)?\\.)?\\s*[.)\\]]?\\s*$")

/// Il titolo di sezione (se presente) tra le righe di contenuto: una riga BREVE che
/// matcha il vocabolario analitico (→ recinto), nomi (→ apre regione scartabile) o
/// bibliografia (→ chiude la regione, resta letta). L'ordine conta: `nomi` PRIMA di
/// `bibliografia` così "LE FONTI"/"FONTI DI TRADIZIONE" (indice fonti) vincono su un
/// titolo generico di bibliografia, mentre "FONTI." isolato (EdD) resta bibliografia.
func backMatterHeadingKind(_ content: [LineSummary]) -> BackMatterHeading? {
    for sm in content {
        let t = jsTrim(sm.text)
        guard t.utf16.count <= 50 else { continue }   // un titolo è corto, non prosa
        if regexHits(backMatterAnalyticalHeadingRegex, t) { return .analytical }
        if regexHits(backMatterNameIndexHeadingRegex, t) { return .nameIndex }
        if regexHits(backMatterBibliographyHeadingRegex, t) { return .bibliography }
    }
    return nil
}

/// Vero se la pagina è strutturata a indice: abbastanza righe, e una frazione
/// significativa finisce in un riferimento di pagina (voce → numero/locus). Distingue
/// una pagina d'indice da una pagina di prosa (appendice) che NON la matcha.
func isBackMatterIndexStructured(_ content: [LineSummary]) -> Bool {
    guard content.count >= INDEX_PAGE_MIN_LINES else { return false }
    let entries = content.reduce(0) { regexHits(indexEntryPageRefRegex, $1.text) ? $0 + 1 : $0 }
    return Double(entries) / Double(content.count) >= INDEX_PAGE_MIN_ENTRY_FRACTION
}

/// DEBOLE: frazione bassa ma molte righe-voce in assoluto (voci multi-riga, v26
/// sentenze). CONFERMA che una pagina col titolo/testatina di indice è davvero un
/// indice, non un capitolo che si apre con un titolo ambiguo ("Le fonti": frac 0.04,
/// 2 righe-voce → fallisce → NON è apparato, resta letto).
func isWeaklyBackMatterIndexStructured(_ content: [LineSummary]) -> Bool {
    guard content.count >= INDEX_PAGE_MIN_LINES else { return false }
    let entries = content.reduce(0) { regexHits(indexEntryPageRefRegex, $1.text) ? $0 + 1 : $0 }
    return entries >= INDEX_PAGE_WEAK_MIN_ENTRIES
        && Double(entries) / Double(content.count) >= INDEX_PAGE_WEAK_ENTRY_FRACTION
}

/// Mappa pagina → categoria d'apparato di coda da scartare: ARTIFACT_STAMP (colophon
/// finale), TOC_GENERAL (indice/sommario a leader), INDEX_ENTRY (indice nomi/fonti/
/// sentenze, ancorato al titolo). Le pagine NON in mappa restano processate
/// normalmente (LETTE): l'indice analitico recintato, ogni prosa (appendice/
/// postfazione), e ogni pagina indice-like senza titolo riconosciuto (astensione).
/// Calcolata una volta come `detectFurniture` e passata a `pageItems` (così il build
/// e `NoteBinding` vedono lo STESSO item per pagina — zip 1:1 invariato).
func detectBackMatterApparatus(
    _ extraction: PdfExtraction, _ furniture: Set<String>
) -> [Int: SemanticCategory] {
    let n = extraction.pageCount
    let start = backMatterRegionStart(n)
    guard start < n else { return [:] }
    var result: [Int: SemanticCategory] = [:]
    // Stato di regione: il titolo dell'indice (nomi vs analitico) è solo sulla prima
    // pagina della sezione; lo si propaga in avanti finché una pagina di prosa
    // (non-indice) chiude la regione, così non si entra mai in una appendice/corpo.
    var region: BackMatterIndexKind?
    let lightOnDark = extraction.lightTextOnDarkDocument == true
    for pageIndex in start..<n {
        let page = extraction.pages[pageIndex]
        var content: [LineSummary] = []
        for (lineIndex, line) in page.lines.enumerated() {
            if furniture.contains("\(page.pageIndex):\(lineIndex)") { continue }
            let sm = summarizeLine(line)
            if isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark) { continue }   // testo invisibile (decisione 44)
            content.append(sm)
        }
        if content.isEmpty { continue }   // pagina vuota: nessun nodo, regione invariata

        let headingThisPage = backMatterHeadingKind(content)
        let weak = isWeaklyBackMatterIndexStructured(content)
        let strong = isBackMatterIndexStructured(content)
        // Aggiorna la regione dal titolo/testatina di sezione. CRUCIALE: la regione
        // indice-nomi si apre SOLO se la pagina del titolo è ANCHE debolmente strutturata
        // a indice — un titolo ambiguo ("Le fonti" che apre un capitolo, prosa) NON apre
        // la regione e non scarta nulla. L'analitico (recinto) non scarta mai → nessuna
        // guardia; la bibliografia chiude la regione (letta, per decisione).
        switch headingThisPage {
        case .nameIndex where weak: region = .nameIndex
        case .analytical: region = .analytical
        case .bibliography: region = nil
        default: break
        }

        // 1) Colophon finale (sparso) → ARTIFACT_STAMP.
        if isPublisherPage(content, inTail: true) {
            result[pageIndex] = .ARTIFACT_STAMP
            continue
        }
        // 2) Regione indice-nomi → INDEX_ENTRY se la pagina è CONFERMATA indice: titolo/
        //    testatina + debolmente strutturata (voci multi-riga, v26 sentenze ~0.27
        //    ma ~30 righe-voce), OPPURE fortemente strutturata (indice fonti v23 ~0.5,
        //    pagine di continuazione senza testatina). La struttura da sola NON distingue
        //    l'indice dal corpo fitto di note (v26 corpo ~0.45 > indice ~0.27): è la
        //    regione (titolo esplicito + conferma per-pagina) il discriminatore.
        if region == .nameIndex, (headingThisPage == .nameIndex && weak) || strong {
            result[pageIndex] = .INDEX_ENTRY
            continue
        }
        // 3) Indice/sommario a leader puntinato → TOC_GENERAL. Prima del fence: gli
        //    indici analitici sono SENZA leader, quindi non passano mai di qui (è
        //    invece l'indice cronologico delle leggi a leader → giustamente scartato).
        if isFrontMatterIndex(content) {
            result[pageIndex] = .TOC_GENERAL
            continue
        }
        // 4) Indice analitico RECINTATO → LETTO (mai in mappa). La regione resta aperta.
        if region == .analytical, strong {
            continue
        }
        // 5) Pagina di prosa / non-indice: chiude ogni regione indice aperta, così una
        //    appendice/postfazione che segue un indice NON viene mai scartata.
        if !strong {
            region = nil
        }
    }
    return result
}

// MARK: - Il segnale dell'officina Mac per l'indice analitico

/// Titolo o testatina dell'indice ANALITICO per l'officina Mac: come `backMatterAnalyticalHeadingRegex`, ma tollera il
/// richiamo di una nota in testa al titolo («(*) INDICE ANALITICO-ALFABETICO (*)», Codice penale).
private let officinaAnalyticalHeadingRegex = try! NSRegularExpression(
    pattern: "^\\s*(?:\\(\\*+\\)\\s*|\\*+\\s*)?(?:\\d{1,4}\\s+)?indice\\s+(analitico|alfabetico)",
    options: [.caseInsensitive])

/// IL SEGNALE DELL'OFFICINA MAC per l'indice analitico (giro «costruzione della linea Mac», 2026-10-16): le pagine
/// (indici 0-based delle pagine del PDF) della regione di coda strutturate a indice (forte o debole) che portano, fra
/// TUTTE le loro righe visibili, il titolo «Indice analitico/alfabetico» — testatina compresa, che il back-matter dell'iPad
/// scarta come mobilia prima di cercare il titolo, e anche con il richiamo di una nota in testa. È un segnale solo
/// dell'officina, fatto con gli stessi strumenti del back-matter (`detectBackMatterApparatus` non cambia): sceglie le
/// pagine su cui chiedere al modello d'impaginazione se ci sono note; la rietichettatura avviene solo dove il modello
/// non ne vede (fusore, `sectorRelabelNoFootnote`).
public func officinaAnalyticalIndexPages(_ extraction: PdfExtraction) -> [Int] {
    let n = extraction.pageCount
    let start = backMatterRegionStart(n)
    guard start < n else { return [] }
    let furniture = detectFurniture(extraction)
    let lightOnDark = extraction.lightTextOnDarkDocument == true
    var out: [Int] = []
    for i in start..<n {
        let page = extraction.pages[i]
        var content: [LineSummary] = []
        var heading = false
        for (lineIndex, line) in page.lines.enumerated() {
            let sm = summarizeLine(line)
            if isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark) { continue }   // testo invisibile (decisione 44)
            let t = jsTrim(sm.text)
            if t.utf16.count <= 60, regexHits(officinaAnalyticalHeadingRegex, t) { heading = true }
            if furniture.contains("\(page.pageIndex):\(lineIndex)") { continue }
            content.append(sm)
        }
        // Con il titolo o la testatina sulla pagina basta anche la struttura DEBOLE (voci multi-riga: la stessa
        // conferma che il back-matter chiede a una testatina d'indice dei nomi).
        if heading, isBackMatterIndexStructured(content) || isWeaklyBackMatterIndexStructured(content) {
            out.append(page.pageIndex)
        }
    }
    return out
}

// MARK: - Front-matter: recupero degli indici INIZIALI senza leader

// Rifinitura trasversale (riusa il riconoscitore-indici del back-matter sullo scope
// iniziale). Il front-matter già scarta gli indici a leader puntinato (TOC_GENERAL) e
// il colophon; restavano LETTI per astensione gli indici/sommari iniziali SENZA leader
// ("Titolo … pag. NN": v17-v20, v23). Li si recupera con lo STESSO principio del
// back-matter: ancoraggio al TITOLO di sezione (INDICE/SOMMARIO) + guardia di struttura
// (≥ righe-voce: `isWeaklyBackMatterIndexStructured`). Un titolo da solo NON apre la
// regione (lezione "Le fonti"): la PREFAZIONE/INTRODUZIONE/PREMESSA è prosa piena,
// struttura debole fallisce → resta LETTA, protetta per costruzione.

/// Titolo del SOMMARIO/INDICE generale iniziale. `(?:\d{1,4}\s+)?` tollera il folio
/// incollato; ancorato a fine riga così non matcha una frase di prosa che cita "indice".
private let frontMatterTocHeadingRegex = try! NSRegularExpression(
    pattern: "^\\s*(?:\\d{1,4}\\s+)?(indice([\\s-]+(generale|sommario|del\\s+volume))?|sommario)\\s*$",
    options: [.caseInsensitive])

/// Vero se tra le righe di contenuto c'è un titolo BREVE di sommario/indice generale.
func frontMatterTocHeadingPresent(_ content: [LineSummary]) -> Bool {
    content.contains { sm in
        let t = jsTrim(sm.text)
        return t.utf16.count <= 50 && regexHits(frontMatterTocHeadingRegex, t)
    }
}

/// Voce di sommario col NUMERO DI PAGINA IN TESTA («14 Capitolo II», «XIX Prefazione»): numero nudo (arabo fino a 4
/// cifre o romano) seguito da spazio e da un testo che non comincia con un punto («1. Titolo» non è questa forma).
private let leadingPageNumberEntryRegex = try! NSRegularExpression(
    pattern: "^\\s*([0-9]{1,4}|[IVXLCDM]{1,7}|[ivxlcdm]{1,7})\\s+(?=\\S)(?!\\.)")

/// Seconda forma di pagina-sommario (giro finale 2026-10-08, decisione 3 del manutentore): il sommario iniziale di un
/// manuale che stampa il numero di pagina IN TESTA alla voce, senza puntini, che il rilevatore a «voce + numero in
/// coda» non conosceva (le voci diventavano 85 titoli falsi). Tutte insieme: ≥ 6 righe; ≥ 10 righe, e ≥ 20 %, che
/// aprono con un numero nudo; ≥ 5 numeri arabi in testa, NON decrescenti nell'ordine di lettura; nessun blocco di prosa
/// (due righe piene consecutive senza numero in testa, staccate dalla riga sopra di almeno due passi): una pagina con
/// un blocco di prosa resta letta (astensione).
func isLeadingPageNumberTocStructured(_ content: [LineSummary]) -> Bool {
    guard content.count >= INDEX_PAGE_MIN_LINES else { return false }
    var leads = 0
    var arabic: [Int] = []
    var hasLead: [Bool] = []
    for sm in content {
        let t = sm.text
        if let m = leadingPageNumberEntryRegex.firstMatch(in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) {
            leads += 1
            hasLead.append(true)
            if let r = Range(m.range(at: 1), in: t), let v = Int(t[r]) { arabic.append(v) }
        } else {
            hasLead.append(false)
        }
    }
    guard leads >= INDEX_PAGE_WEAK_MIN_ENTRIES,
          Double(leads) / Double(content.count) >= INDEX_PAGE_WEAK_ENTRY_FRACTION,
          arabic.count >= 5,
          zip(arabic, arabic.dropFirst()).allSatisfy({ $1 >= $0 }) else { return false }
    let right = content.map { $0.x1 }.max() ?? 0
    let left = content.map { $0.x0 }.min() ?? 0
    var gaps: [Double] = []
    for i in 0..<(content.count - 1) {
        let d = abs(content[i].yBottom - content[i + 1].yBottom)
        if d > 1 { gaps.append(d) }
    }
    gaps.sort()
    let pitch = gaps.isEmpty ? 12 : gaps[gaps.count / 2]
    func full(_ k: Int) -> Bool { content[k].x1 >= right - 0.1 * (right - left) && !hasLead[k] }
    for i in 1..<(content.count - 1) where full(i) && full(i + 1)
        && (content[i - 1].yBottom - content[i].yBottom) >= 2 * pitch {
        return false
    }
    return true
}

/// Pagine [0, fmMax) che sono un indice/sommario iniziale SENZA leader (il segnale a
/// leader le manca). Regione aperta da un TITOLO di sommario CONFERMATO dalla struttura
/// (≥ 10 righe-voce, riusa `isWeaklyBackMatterIndexStructured`), propagata finché la
/// struttura tiene. Una pagina di prosa (prefazione/introduzione: struttura debole
/// fallisce) NON apre né continua la regione → resta LETTA. Astensione su tutto il resto.
func detectFrontMatterNoLeaderIndex(
    _ extraction: PdfExtraction, _ furniture: Set<String>, _ fmMax: Int
) -> Set<Int> {
    var result: Set<Int> = []
    var inRegion = false
    let lightOnDark = extraction.lightTextOnDarkDocument == true
    for pageIndex in 0..<min(fmMax, extraction.pageCount) {
        let page = extraction.pages[pageIndex]
        var content: [LineSummary] = []
        for (lineIndex, line) in page.lines.enumerated() {
            if furniture.contains("\(page.pageIndex):\(lineIndex)") { continue }
            let sm = summarizeLine(line)
            if isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark) { continue }   // testo invisibile (decisione 44)
            content.append(sm)
        }
        if content.isEmpty { continue }   // pagina vuota: regione invariata
        // Struttura d'indice: voce + numero in coda, oppure numero di pagina in testa alla voce.
        let weak = isWeaklyBackMatterIndexStructured(content) || isLeadingPageNumberTocStructured(content)
        // Apre su titolo+struttura; continua su struttura; chiude su prosa (non-struttura).
        if (frontMatterTocHeadingPresent(content) && weak) || (inRegion && weak) {
            inRegion = true
            result.insert(pageIndex)
        } else if !weak {
            inRegion = false
        }
    }
    return result
}

/// Mappa pagina → categoria d'apparato escluso dal flusso: back-matter (colophon/TOC/
/// indice nomi) UNITO al recupero degli indici iniziali senza leader (→ TOC_GENERAL).
/// Calcolata una volta e passata a `pageItems` (build e NoteBinding vedono lo stesso
/// item per pagina). Il colophon/indice-a-leader iniziali restano gestiti per-pagina in
/// `pageItems` (auto-identificanti); qui si aggiunge solo ciò che richiede la regione.
func detectApparatus(_ extraction: PdfExtraction, _ furniture: Set<String>) -> [Int: SemanticCategory] {
    var apparatus = detectBackMatterApparatus(extraction, furniture)
    let fmMax = frontMatterRegionLimit(extraction.pageCount)
    for pageIndex in detectFrontMatterNoLeaderIndex(extraction, furniture, fmMax) {
        apparatus[pageIndex] = .TOC_GENERAL
    }
    return apparatus
}

// MARK: - Node emission

/// Ruolo di un run di righe consecutive. `.gloss` = glossa laterale, categoria
/// propria `MARGINAL_GLOSS` (≠ NOTE): separarla ripulisce l'apparato note dalla
/// conflazione size-only del classificatore.
enum RunRole { case body, note, gloss }

/// One emitted unit of a page, carrying its SOURCE line summaries so a consumer
/// (the note binder) can re-derive span-level signal (marker sizes, note opening
/// numbers) that `summarizeLine` collapses. A `.heading` carries its single line;
/// a `.run` carries the consecutive BODY (or NOTE) lines merged into one node.
/// `pageItems` is the single point of truth for "which lines become which node",
/// shared verbatim by `appendPageNodes` (the build path) and `NoteBinding`.
enum GenItem {
    case heading(LineSummary, level: Int)
    /// Titolo NUMERATO riconosciuto dal canale del tronco (`recognizeNumberedTitles`): il livello
    /// di navigazione si risolve all'emissione sui nodi precedenti (`numberedTitleLevel`).
    case numberedTitle(LineSummary, depth: Int)
    /// Titolo di un documento MONOTIPOGRAFICO riconosciuto dalla geometria (`recognizeMonoTitles`): il
    /// livello si risolve all'emissione (`monoTitleLevel`), da una parola-chiave di struttura o dai nodi
    /// precedenti.
    case monoTitle(LineSummary, keywordLevel: Int?)
    case run(RunRole, [LineSummary])
    /// Apparato di front-matter (colophon → ARTIFACT_STAMP, indice → TOC_GENERAL):
    /// una pagina intera, scartata dal flusso letto ma conservata nell'albero.
    case apparatus(SemanticCategory, [LineSummary])
}

// ── Foglia titoli di v13: taglia + struttura, GATED su isEstrattoChrome ───────────
//
// Sui PDF dove PDFKit non risolve i font (v13: tutto "Helvetica", niente bold/italic —
// vedi [[debt-lowlevel-font-extraction]]), il discriminatore dei titoli NON può essere il
// font. Resta taglia+struttura, e SOLO in combinazione (la taglia da sola è vicina al corpo).
// Due livelli, robustezza diversa:
//  • CAPITOLO (solido, struttura): un run di corpo TUTTO MAIUSCOLO a taglia distintamente
//    > corpo (≈ corpo×1.04) è il titolo di capitolo → heading di capitolo (le righe del run,
//    già consecutive, sono unite). NON dipende dal numero esatto, è la combinazione caps+taglia.
//  • PARAGRAFO (più debole, taglia+struttura): una riga a taglia-paragrafo (≈ corpo×0.96,
//    banda STRETTA: il corpo-con-richiamo varia 11.4–11.8, il titolo è esattamente ~11.52) che
//    INIZIA con numero-sequenziale + Maiuscola (o "Segue") è il titolo di paragrafo → heading;
//    le righe-continuazione (stessa taglia-stretta, senza nuovo numero) si uniscono. La banda
//    stretta + il prefisso-numero+Maiuscola è il discriminatore (taglia sola NON basta).
// GATED: opera solo se `profile.isEstrattoChrome` (firma CAPITOLO+titolo-maiuscolo->corpo).
// Dove falso → no-op → volumi non-v13 byte-identici. Gira in `pageItems` (sorgente
// condivisa con NoteBinding e build) così la struttura è coerente per entrambi.

// Banda capitolo STRETTA attorno alla firma esatta di v13 (12.48/12.0 = 1.040). Stretta
// per ESCLUDERE i Giappichelli con CAPITOLO N ma titolo ad altra taglia: v17-v20 ha i titoli a
// 13.02/10.98 = 1.186 e sotto-titoli a 1.093 — entrambi fuori da [1.03, 1.06]. La co-occorrenza
// CAPITOLO + titolo-maiuscolo-IN-QUESTA-BANDA è la firma confinante (gate isEstrattoChrome).
let ESTRATTO_CHAPTER_RATIO_LO = 1.03
let ESTRATTO_CHAPTER_RATIO_HI = 1.06
let ESTRATTO_PARA_RATIO_LO = 0.957
let ESTRATTO_PARA_RATIO_HI = 0.963
let ESTRATTO_TITLE_CAPS_MIN = 0.9
private let ESTRATTO_CAPITOLO_RE = try! NSRegularExpression(pattern: "^CAPITOLO\\s+[IVXLCDM]+$")
/// Titolo di paragrafo: numero sequenziale (1–2 cifre) + spazio + MAIUSCOLA (titolo, o
/// "Segue"). Esclude i numeri-citazione lunghi (3 cifre) e gli inizi minuscoli (date "1 gennaio").
private let ESTRATTO_PARA_NUM_RE = try! NSRegularExpression(pattern: "^\\s*\\d{1,2}\\s+[A-ZÀ-Ý]")

func estrattoIsChapterTitleLine(_ sm: LineSummary, _ body: Double) -> Bool {
    body > 0 && sm.fontSize >= body * ESTRATTO_CHAPTER_RATIO_LO
        && sm.fontSize <= body * ESTRATTO_CHAPTER_RATIO_HI
        && isSubstantial(sm.text) && capsRatioCortina(jsTrim(sm.text)) >= ESTRATTO_TITLE_CAPS_MIN
}
func estrattoIsParaSizeLine(_ sm: LineSummary, _ body: Double) -> Bool {
    body > 0 && sm.fontSize >= body * ESTRATTO_PARA_RATIO_LO
        && sm.fontSize <= body * ESTRATTO_PARA_RATIO_HI
}
func estrattoParaTitleStarts(_ text: String) -> Bool {
    let t = jsTrim(text)
    guard t.utf16.count <= HEADING_MAX_CHARS else { return false }
    return ESTRATTO_PARA_NUM_RE.firstMatch(
        in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil
}
/// Fonde più righe in una LineSummary sintetica (testo unito, attributi della prima):
/// per emettere un titolo multi-riga come UN heading.
func mergedLine(_ lines: [LineSummary]) -> LineSummary {
    let f = lines[0]
    return LineSummary(
        text: joinLines(lines.map { $0.text }), fontSize: f.fontSize, bold: f.bold,
        italic: f.italic, color: f.color, x0: f.x0, x1: f.x1, yTop: f.yTop, yBottom: f.yBottom,
        width: f.width, height: f.height, spans: f.spans)
}

/// Testo unito di un GenItem (per riconoscere il marcatore "CAPITOLO N").
func estrattoItemText(_ item: GenItem) -> String {
    switch item {
    case .heading(let sm, _): return sm.text
    case .numberedTitle(let sm, _): return sm.text
    case .monoTitle(let sm, _): return sm.text
    case .run(_, let lines): return joinLines(lines.map { $0.text })
    case .apparatus(_, let lines): return apparatusText(lines)
    }
}
func estrattoIsCapitoloMarker(_ text: String) -> Bool {
    let t = jsTrim(text)
    return ESTRATTO_CAPITOLO_RE.firstMatch(
        in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil
}

/// Pre-passo GATED (foglia titoli di v13): converte i titoli di capitolo/paragrafo
/// nascosti nei run di corpo in `.heading`. No-op se il volume non ha la firma di v13.
/// Il titolo di capitolo è promosso SOLO se il blocco precedente è "CAPITOLO N" (spec:
/// "il blocco MAIUSCOLO subito dopo il nodo CAPITOLO N"): esclude mezzotitoli/occhielli di
/// front-matter (es. il titolo del libro in copertina) che non seguono un CAPITOLO.
/// Le righe costituenti di un GenItem (per fondere il marcatore CAPITOLO col titolo di capitolo).
func genItemLines(_ item: GenItem) -> [LineSummary] {
    switch item {
    case .heading(let sm, _): return [sm]
    case .numberedTitle(let sm, _): return [sm]
    case .monoTitle(let sm, _): return [sm]
    case .run(_, let lines): return lines
    case .apparatus(_, let lines): return lines
    }
}

func recognizeEstrattoTitles(_ items: [GenItem], _ profile: Profile) -> [GenItem] {
    guard profile.isEstrattoChrome, profile.bodySize > 0 else { return items }
    let body = profile.bodySize
    var out: [GenItem] = []
    // Il marcatore "CAPITOLO N" viene TRATTENUTO (non emesso subito): se il blocco che segue
    // promuove il titolo di capitolo (HEADING_2), i due si FONDONO in un unico heading
    // "CAPITOLO N <titolo>" — così la navigazione per intestazioni mostra UNA voce per capitolo,
    // non due tronconi dello stesso livello. Se non segue un titolo, il CAPITOLO trattenuto esce
    // invariato. La fusione avviene DENTRO `pageItems` (via questo pre-passo): `appendPageNodes` e
    // `bindAndPlaceNotes` la vedono entrambi → lo zip item↔nodo resta 1:1 e allineato (rete B note).
    var pendingCapitolo: GenItem? = nil
    for item in items {
        if estrattoIsCapitoloMarker(estrattoItemText(item)) {   // "CAPITOLO N" → trattieni
            if let p = pendingCapitolo { out.append(p) }         // CAPITOLO consecutivo senza titolo
            pendingCapitolo = item
            continue
        }
        if case let .run(.body, lines) = item {
            let split = splitEstrattoBodyRun(lines, body, afterCapitolo: pendingCapitolo != nil)
            if let cap = pendingCapitolo, let first = split.first,
               case let .heading(titleSm, level) = first, level == 2 {
                // FUSIONE: CAPITOLO N + titolo di capitolo → un solo HEADING_2 (testo unito;
                // rete A: nessuna lettera persa, solo concatenazione con spazio).
                out.append(.heading(mergedLine(genItemLines(cap) + [titleSm]), level: 2))
                out.append(contentsOf: split.dropFirst())
            } else {
                if let cap = pendingCapitolo { out.append(cap) }
                out.append(contentsOf: split)
            }
            pendingCapitolo = nil
        } else {
            if let cap = pendingCapitolo { out.append(cap); pendingCapitolo = nil }
            out.append(item)
        }
    }
    if let cap = pendingCapitolo { out.append(cap) }
    return out
}

/// Spezza un run di corpo di v13 nei suoi titoli (capitolo / paragrafo) + corpo.
/// La promozione a titolo di CAPITOLO richiede `afterCapitolo` (blocco precedente = "CAPITOLO N");
/// i titoli di PARAGRAFO (taglia-stretta + prefisso-numero) non hanno tale vincolo.
func splitEstrattoBodyRun(_ lines: [LineSummary], _ body: Double, afterCapitolo: Bool) -> [GenItem] {
    var out: [GenItem] = []
    var buf: [LineSummary] = []
    func flush() { if !buf.isEmpty { out.append(.run(.body, buf)); buf = [] } }
    var canChapter = afterCapitolo
    var i = 0
    while i < lines.count {
        let sm = lines[i]
        if canChapter, estrattoIsChapterTitleLine(sm, body) {  // titolo capitolo (caps + >corpo, dopo CAPITOLO)
            flush()
            var j = i
            var title: [LineSummary] = []
            while j < lines.count, estrattoIsChapterTitleLine(lines[j], body) {
                title.append(lines[j]); j += 1
            }
            out.append(.heading(mergedLine(title), level: 2))
            canChapter = false
            i = j; continue
        }
        if estrattoIsParaSizeLine(sm, body), estrattoParaTitleStarts(sm.text) {  // titolo paragrafo
            flush()
            var j = i + 1
            var title: [LineSummary] = [sm]
            // righe-continuazione del titolo: stessa taglia-stretta, senza un NUOVO numero,
            // e non una riga-corpo che finisce con un marcatore di richiamo.
            while j < lines.count, estrattoIsParaSizeLine(lines[j], body),
                  !estrattoParaTitleStarts(lines[j].text),
                  !lineEndsWithCallMarker(lines[j].text) {
                title.append(lines[j]); j += 1
            }
            out.append(.heading(mergedLine(title), level: 3))
            i = j; continue
        }
        buf.append(sm); i += 1
    }
    flush()
    return out
}

private let ESTRATTO_CALL_MARKER_END = try! NSRegularExpression(pattern: "\\s\\d{1,3}$")
/// Vero se la riga finisce con un numero di richiamo isolato (corpo-con-richiamo): NON è
/// continuazione di titolo (i titoli non finiscono con un marcatore di nota).
func lineEndsWithCallMarker(_ text: String) -> Bool {
    let t = jsTrim(text)
    return ESTRATTO_CALL_MARKER_END.firstMatch(
        in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil
}

/// Derives the ordered emit-items for one page: furniture + invisible-anchor
/// lines skipped, headings standalone, runs of consecutive BODY (or NOTE) lines
/// grouped. One item ⇄ one emitted node, in order — so a per-page zip of items
/// with `document.structure` (filtered by page_index) is exact.
func pageItems(
    _ page: PdfPageExtraction,
    _ profile: Profile,
    _ furniture: Set<String>,
    _ frontMatterMaxPage: Int,
    _ apparatus: [Int: SemanticCategory] = [:]
) -> [GenItem] {
    // Righe di CONTENUTO della pagina: furniture e anchor invisibili tolti subito.
    var content: [LineSummary] = []
    // Le righe dentro una risorsa visiva sicura non sono testo del flusso: si leggono entrando nella risorsa (decisione 56,
    // `isolatingSureVisualResources`). Profilo, arredo e apparato si calcolano comunque su tutte le righe.
    var afterResource = false
    for (lineIndex, line) in page.lines.enumerated() {
        if line.insideVisualResource == true { afterResource = true; continue }
        if furniture.contains("\(page.pageIndex):\(lineIndex)") { continue }
        var sm = summarizeLine(line)
        // Testo invisibile (decisione 44, `isInvisibleText`). Nei documenti a testo chiaro su sfondo scuro si toglie solo il testo chiaro
        // su uno sfondo chiaro come lui; il testo chiaro su un fondo scuro o colorato si legge. Negli altri documenti la regola di prima:
        // il testo bianco (ancore invisibili, bianco su bianco) si toglie; nella DPC il bianco è il testo della fascia verde (titoli, autori,
        // gerenza) e si legge (foglia struttura DPC, RivistaDpcStructure.swift).
        if isInvisibleLine(sm, lightTextOnDarkDocument: profile.lightTextOnDarkDocument),
           !(profile.isRivistaDpc && sm.fontSize >= DPC_WHITE_MIN_SIZE) { continue }
        if afterResource { sm.followsVisualResource = true; afterResource = false }
        if !profile.lineHints.isEmpty { sm.hint = profile.lineHints["\(page.pageIndex):\(lineIndex)"] }
        content.append(sm)
    }
    // CURE MIRATE sulle righe, prima della classificazione (TargetedRules.swift): solo sui documenti del registro. Dove il
    // profilo non porta regole mirate (ogni altro documento) le righe restano invariate e il codice delle regole non gira.
    if !profile.targeted.isEmpty { content = applyTargetedLineRules(content, profile) }

    // FRONT-MATTER APPARATO (solo regione iniziale): una pagina di colophon/legale
    // → ARTIFACT_STAMP; una pagina d'indice/sommario → TOC_GENERAL. Entrambe
    // scartate dal flusso (vedi BuildSegments) ma conservate. La prefazione è prosa:
    // non è colophon (nessun ISBN/©) né indice (niente leader) → resta letta. E una pagina di
    // contenuto che cita un ISBN o ha i puntini di un modulo si legge (SkippedPages.swift).
    var category = apparatus[page.pageIndex]
    let inFront = page.pageIndex < frontMatterMaxPage
    if inFront, !content.isEmpty {
        // DeJure: il timbro «… © Copyright Giuffrè …» è mobilia che il ramo stacca da sé; da solo non fa della pagina un
        // colophon (negli export brevi l'ultima pagina, che lo porta, spariva intera dalla lettura).
        let colophonProbe = profile.isDejure ? content.filter { !isDejureStampLine($0.text) } : content
        if isPublisherPage(colophonProbe) { category = .ARTIFACT_STAMP }
        else if isFrontMatterIndex(content), !isProseWithAFewLeaders(content) || indexLines(in: content, textBelow: true) != nil { category = .TOC_GENERAL }
    }

    // BACK-MATTER APPARATO (regione finale): la disposizione di pagina è precalcolata
    // in detectBackMatterApparatus (colophon → ARTIFACT_STAMP, indice/sommario a leader
    // → TOC_GENERAL, indice nomi/fonti/sentenze → INDEX_ENTRY). Scartata dal flusso ma
    // conservata. L'indice analitico recintato e ogni prosa NON sono in mappa → lette.
    if let category, !content.isEmpty {
        // In una pagina mista si salta l'indice e si legge il resto.
        guard category == .TOC_GENERAL, let index = indexLines(in: content, textBelow: inFront) else { return [.apparatus(category, content)] }
        return flowItems(Array(content[..<index.lowerBound]), page, profile) + [.apparatus(.TOC_GENERAL, Array(content[index]))]
            + flowItems(Array(content[index.upperBound...]), page, profile)
    }
    return flowItems(content, page, profile)
}

/// Gli elementi del testo di una pagina, dalle sue righe di contenuto (`pageItems`).
private func flowItems(_ summaries: [LineSummary], _ page: PdfPageExtraction, _ profile: Profile) -> [GenItem] {
    guard !summaries.isEmpty else { return [] }

    // Stima della colonna del corpo PER-PAGINA (i margini si alternano recto/verso):
    // bordi sx/dx delle righe alla taglia del corpo e abbastanza larghe. Sotto
    // `MIN_BODY_LINES_FOR_COLUMN` la colonna è incerta → ci si astiene dal glossare.
    //
    // I bordi si stimano per MEDIANA, non per min/max: PDFKit emette su alcune
    // pagine una riga corpo-larga con x0 anomalo (≈9pt, bordo pagina) che, presa col
    // `min`, collassava il bordo-colonna sinistro e faceva SFUGGIRE le glosse vere
    // (es. "Eguaglianza", "Servitù" — colonna stimata a 9 invece di ~85). La mediana
    // ignora l'outlier. È sicuro per costruzione: il bordo destro di una riga di
    // corpo è sempre ≥ colX0, quindi il test glossa `x1 < colX0` non scatta MAI su
    // una riga di corpo, qualunque sia il valore stimato di colX0.
    let body = profile.bodySize
    var bodyX0s: [Double] = []
    var bodyX1s: [Double] = []
    var bodyYBottoms: [Double] = []
    if body > 0 {
        for sm in summaries
        where abs(sm.fontSize - body) <= BODY_SIZE_TOLERANCE
            && sm.width > BODY_COLUMN_MIN_WIDTH_FRACTION * page.width {
            bodyX0s.append(sm.x0)
            bodyX1s.append(sm.x1)
            bodyYBottoms.append(sm.yBottom)
        }
    }
    let columnKnown = bodyX0s.count >= MIN_BODY_LINES_FOR_COLUMN
    let colX0 = median(bodyX0s)
    let colX1 = median(bodyX1s)
    // Ramo Riviste (porta DPC): bordo inferiore del blocco-corpo (origine in basso-
    // sinistra → "più in basso in pagina" = y MINORE). Una riga taglia-nota il cui
    // bordo superiore sta SOTTO l'ultima riga di corpo è APPARATO DI NOTE (sporge a
    // sinistra ma è una nota), non glossa: si recupera a `.note`. Gated su isRivistaDpc
    // e su colonna nota → altrove e nel dubbio: nessun cambiamento (decisione storica).
    let bodyBottomY = bodyYBottoms.min()

    var items: [GenItem] = []
    var runRole: RunRole?
    var runLines: [LineSummary] = []
    // Chiave di blocco del run (solo la foglia struttura DPC ne usa più d'una: due blocchi diversi non si
    // fondono nello stesso nodo). Altrove è sempre 0 → comportamento invariato.
    var runBlock = 0
    var runKeepsHyphens = false

    func flushRun() {
        if let role = runRole, !runLines.isEmpty {
            // Blocco DPC che conserva i trattini a fine riga (traduzioni dei titoli): una riga unica già unita.
            items.append(.run(role, runKeepsHyphens && runLines.count > 1 ? [dpcMergedLine(runLines)] : runLines))
        }
        runRole = nil
        runLines = []
        runBlock = 0
        runKeepsHyphens = false
    }
    func appendToRun(_ role: RunRole, _ sm: LineSummary, block: Int = 0, keepHyphens: Bool = false) {
        if let r = runRole, r != role || runBlock != block || sm.followsVisualResource { flushRun() }
        runRole = role
        runBlock = block
        runKeepsHyphens = keepHyphens
        runLines.append(sm)
    }

    // Foglia struttura DPC (gated isRivistaDpc): titoli della fascia, traduzioni, paragrafi numerati.
    // Vuota altrove → nessun effetto.
    let dpcDecisions = dpcStructureDecisions(summaries, profile, pageHeight: page.height)
    // Le righe di un paragrafo colorato restano corpo (guardia del canale a colore, vedi sopra).
    let coloredParagraph = coloredParagraphLineIndices(summaries, profile, pageWidth: page.width)
    for (lineIndex, sm) in summaries.enumerated() {  // già filtrate: niente furniture, niente anchor invisibili
        if let decision = dpcDecisions[lineIndex] {
            switch decision {
            case .heading(let level, let group):
                flushRun()
                items.append(.heading(dpcMergedLine(group.map { summaries[$0] }), level: level))
            case .absorbed:
                break
            case .body(let block, let keepHyphens):
                appendToRun(.body, sm, block: block, keepHyphens: keepHyphens)
            }
            continue
        }
        // Una voce di bibliografia è un elemento suo, qualunque taglia o colore abbiano le sue righe (BibliographyEntries.swift). Un numero
        // stampato a margine arriva dopo: torna alla sua voce.
        if let group = sm.referenceGroup {
            flushRun()
            if let k = items.lastIndex(where: { if case .apparatus(.LETTERATURA, let own) = $0 { return own.first?.referenceGroup == group } else { return false } }),
               case .apparatus(let category, let own) = items[k] {
                items[k] = .apparatus(category, own + [sm])
            } else {
                items.append(.apparatus(.LETTERATURA, [sm]))
            }
            continue
        }
        switch coloredParagraph.contains(lineIndex) ? .body : classify(sm, profile) {
        case .heading(let level):
            flushRun()
            items.append(.heading(sm, level: level))
        case .body:
            // Una nota stampata quasi alla taglia del testo (`textSizedNotes`): il posto e il numero la dicono, la taglia no.
            appendToRun(sm.hint == .note ? .note : .body, sm)
        case .note:
            // Una riga di taglia-nota fuori dalla colonna del corpo è una GLOSSA
            // laterale (categoria propria), non una nota; le note vere (in colonna)
            // restano `.note`. Nel dubbio (colonna incerta o riga al confine) →
            // resta `.note` (astensione).
            //
            // RAMO RIVISTE (porta DPC): l'apparato di note sporge nel margine sinistro
            // e le note corte cadrebbero in glossa. Se la riga sta SOTTO il blocco-corpo
            // (zona-piè) la si RECUPERA a nota — radice geometrica, non patch testuale:
            // la zona-piè è l'apparato per costruzione (le glosse genuine stanno in alto).
            let role: RunRole
            if profile.isRivistaDpc, columnKnown, let bottom = bodyBottomY,
               sm.yTop < bottom {
                role = .note
            } else {
                // In una pagina a due colonne la colonna del testo è stimata su una sola: le note dell'altra stanno sotto il suo testo, non a margine. Non nelle
                // scansioni: lì le taglie sono stimate, le righe piccole in mezzo al testo sono quasi tutte testo, e a rimetterle nel corpo pensa l'innesto del Mac.
                role = isLateralGloss(sm, colX0: colX0, colX1: colX1, columnKnown: columnKnown) 
                    && (page.recognized == true || !standsInTextColumn(sm, bodyX0s, bodyX1s))
                    ? .gloss : .note
            }
            // Già nota per la sua taglia: il suggerimento non serve, e le regole di prima restano le sue (`splitFootnotes`).
            var small = sm
            small.hint = nil
            appendToRun(role, small)
        }
    }
    flushRun()
    // Foglia titoli di v13 (gated): converte i titoli capitolo/paragrafo nascosti nei run
    // di corpo in heading. No-op (byte-identico) sui volumi non-v13.
    let withEstratto = recognizeEstrattoTitles(items, profile)
    // Foglia paragrafi-Giappichelli (gated famiglia Photoshop): promuove i titoli di
    // paragrafo "§ N. Titolo" nascosti nei run di corpo a HEADING_4 navigabili. No-op
    // (byte-identico) dove il gate è falso e sui volumi della famiglia senza marcatore §.
    let withGiappichelli = recognizeGiappichelliParaTitles(withEstratto, profile)
    // Foglia 1 dei Codici (gated): promuove i trigger d'articolo a HEADING_4 navigabili.
    // No-op (byte-identico) sui volumi non-codice.
    let withCodici = profile.isCodici
        ? recognizeCodiciArticles(withGiappichelli, profile) : withGiappichelli
    // Canale dei TITOLI NUMERATI (tronco, universale salvo codici e Rivista DPC): promuove i
    // titoli «N.»/«N.M.»/… nascosti nei run di corpo, spezzando il run (vedi NumberedTitles.swift).
    let withNumbered = recognizeNumberedTitles(
        withCodici, profile, colWidth: columnKnown ? max(0, colX1 - colX0) : 0, colX1: colX1)
    // Canale dei documenti MONOTIPOGRAFICI (dispense Pages/Word/Google Docs): titoli e paragrafi dagli
    // stacchi verticali dell'editor. No-op (byte-identico) dove la firma di formato non c'è.
    // Titoli alla taglia del testo, numerati o in grassetto, che i canali di sopra non hanno preso (TextSizedNotesAndTitles.swift).
    let withMono = recognizeMonoTitles(recognizeTextSizedTitles(withNumbered, profile), page: page, profile)
    // Fusione posizionale dei titoli spezzati su più righe (universale, esclusa la Rivista DPC):
    // due heading adiacenti dello stesso livello si fondono in un unico titolo SOLO se geometria
    // e stile dicono che sono la stessa riga andata a capo. Precisione > recupero: nel dubbio non
    // fonde (un titolo distinto inghiottito = punto di navigazione perso, danno peggiore del
    // difetto). Sta DENTRO pageItems → `appendPageNodes` e `bindAndPlaceNotes` la vedono → zip 1:1.
    // Unità «etichetta + titolo» dei manuali (D.10): un titolo solo, livello fissato poi da `normalizeManualLevels`.
    // No-op nei codici, nella DPC, nei monotipografici, in v13 e nei DeJure.
    // Titoli in grassetto a taglia di corpo degli export DeJure (DejureTitles.swift); no-op fuori da DeJure.
    let withDejure = recognizeIsolatedSectionTitles(recognizeDejureBoldTitles(withMono, profile), profile)
    let fused = fuseStructureUnits(consolidateAdjacentHeadings(withDejure, profile), pageWidth: page.width, profile)
    // CURE MIRATE (TargetedCures.swift, LAYER2 § 0-ter): solo sui documenti del registro, in coda a tutto il resto. Dove il
    // profilo non porta regole mirate (ogni altro documento) gli item tornano invariati e il codice delle regole non gira.
    // Note col numero emesso prima del testo (giro «rifiniture e cure per capacità», voce 2.4): la colonna dei richiami
    // rimessa in ordine di posizione accanto ai suoi testi. No-op dove le note sono già in ordine; sul banco cambia due
    // volumi (v26, v06), con le note giuste contro il PDF.
    let withNoteOrder = reorderMarkerColumnNoteRuns(fused)
    // Titoli in grassetto alla taglia del corpo delle dispense Word (WordBoldTitles.swift): solo dove la firma regge.
    let withWordBold = profile.wordBoldTitles ? recognizeWordBoldTitles(withNoteOrder, profile) : withNoteOrder
    guard !profile.targeted.isEmpty else { return withWordBold }
    return applyTargetedPageRules(withWordBold, profile)
}

// ── Fusione dei titoli spezzati su più righe (capacità posizionale, § navigazione) ──────────
//
// Il difetto: un titolo di capitolo/sezione andato a capo diventa DUE nodi heading adiacenti
// dello stesso livello (es. inventato: "LE RADICI DEL NOSTRO SISTEMA" + "DI BONIFICA IDRAULICA") → in
// navigazione per intestazioni compaiono due voci-troncone. Qui si fondono, ma il segnale NON è
// il testo (che sovraconta e mescola titolo+autore+abstract): è la POSIZIONE e lo STILE. Misurato
// sul corpus (40 volumi, dump geometria): con queste guardie zero titoli distinti fusi sui volumi
// coperti; la Rivista DPC è ESCLUSA (le sue righe di abstract sono heading dal size-only e non se
// ne può provare zero-falsi-positivi). Vedi docs/ e il referto del giro.

/// Interlinea singola: baseline-delta ≈ una riga (una riga andata a capo, non un salto).
let HEADING_FUSE_BASELINE_RATIO_LO = 0.55
let HEADING_FUSE_BASELINE_RATIO_HI = 1.35
/// La stessa, dove l'a capo era obbligato (`headingsShouldFuse`, giro «arretrati», 28 dicembre 2026).
let HEADING_FUSE_BASELINE_RATIO_FORCED = 1.5
let HEADING_FUSE_SIZE_TOLERANCE = 0.6
let HEADING_FUSE_X0_TOLERANCE = 3.0
let HEADING_FUSE_CENTER_TOLERANCE = 8.0
let HEADING_FUSE_MAX_LEN = 220
/// Rientro sporgente: la riga di continuazione rientra a DESTRA di un filo costante, perché il
/// numero del paragrafo sporge a sinistra (un titoletto numerato, e sotto la seconda metà d'una
/// parola spezzata). È una convenzione tipografica reale (misurata: rientro costante di 14,2pt su
/// v14), che l'allineamento a sinistra e quello al centro non riconoscono — il centro
/// non torna perché la seconda riga è molto più corta della prima. Tetto stretto: oltre questo
/// non è più un rientro di continuazione ma un'altra colonna o un altro livello.
let HEADING_FUSE_HANGING_INDENT_MAX = 20.0

/// Riga-1 chiude una frase/titolo (punto forte finale) → non è una riga andata a capo.
private let HEADING_TERMINAL_PUNCT = try! NSRegularExpression(pattern: "[.!?:;»”)]\\s*$")
/// Riga-2 apre un NUOVO item (numero, "PAG ITEM.", romano, lettera-paren, bullet, §, keyword di
/// struttura) → non è la continuazione di un titolo, è un titolo distinto: MAI fondere.
private let HEADING_LINE2_MARKER = try! NSRegularExpression(
    pattern: "^\\s*(\\(?\\d{1,3}[.)]|\\d{1,4}\\s+\\d{1,3}[.)]|[IVXLCDM]{1,5}[.)]|[A-Z]\\)"
        + "|[-–—•∙·]\\s|§\\s*\\d|CAPITOLO\\b|SEZIONE\\b|TITOLO\\b|CAPO\\b|PARTE\\b"
        + "|Capitolo\\b|Sezione\\b|Parte\\b)")
/// Riga-2 inizia con una CIFRA (numero di pagina di una voce d'indice / nuovo item): mai una
/// continuazione di titolo (che inizia sempre con una lettera). Chiude i falsi-positivi del TOC.
private let HEADING_LINE2_STARTS_DIGIT = try! NSRegularExpression(pattern: "^\\s*[0-9]")
/// Leader puntinato = voce d'indice (table of contents): mai un titolo di corpo.
private let HEADING_DOTTED_LEADER = try! NSRegularExpression(
    pattern: "[.\u{2026}\u{00B7}](\\s?[.\u{2026}\u{00B7}]){3,}")

/// Vero se `a` (riga sopra) e `b` (riga sotto) sono la STESSA riga di titolo andata a capo, per
/// geometria e stile. Conservativo: ogni dubbio → falso (non fondere).
///
/// `columnRight`: il bordo destro del testo della pagina. Un'interlinea appena più larga del solito (v63) si accetta solo se a capo si doveva andare per forza:
/// la prima parola della riga 2, sulla riga 1, avrebbe passato il bordo. Un titolo che il bordo l'ha già passato non dice niente (il testo della pagina è stretto:
/// versi, un'epigrafe), e una riga tutta in maiuscolo non continua in una che non lo è. `step`: il passo fra le righe del titolo che finisce con `a`, se ne ha già
/// più di una: una riga più staccata di così è un altro titolo.
func headingsShouldFuse(_ a: LineSummary, _ b: LineSummary, columnRight: Double? = nil, step: Double? = nil) -> Bool {
    // stile IDENTICO (corpo, grassetto, corsivo, colore)
    guard abs(a.fontSize - b.fontSize) <= HEADING_FUSE_SIZE_TOLERANCE,
          a.bold == b.bold, a.italic == b.italic, a.color == b.color else { return false }
    // interlinea SINGOLA: baseline-delta ≈ una riga (non un salto di titolo/paragrafo)
    let lineHeight = max(a.yTop - a.yBottom, 0.001)
    let baselineRatio = (a.yTop - b.yTop) / lineHeight
    let firstWord = b.text.split(whereSeparator: \.isWhitespace).first?.count ?? 0
    func isInCapitals(_ s: LineSummary) -> Bool { s.text.contains(where: \.isLetter) && !s.text.contains(where: \.isLowercase) }
    let forced = columnRight.map {
        a.x1 <= $0 + lineHeight && isInCapitals(a) == isInCapitals(b)
            && a.x1 + b.width * Double(firstWord + 1) / Double(max(1, b.text.count)) > $0
            && abs(a.x0 - b.x0) <= HEADING_FUSE_X0_TOLERANCE && (step.map { a.yTop - b.yTop <= 1.15 * $0 } ?? true)
    } ?? false
    guard baselineRatio >= HEADING_FUSE_BASELINE_RATIO_LO,
          baselineRatio <= (forced ? HEADING_FUSE_BASELINE_RATIO_FORCED : HEADING_FUSE_BASELINE_RATIO_HI) else { return false }
    // Allineamento — quattro modi, tutti soggetti a ogni altra guardia:
    //  • stesso margine sinistro (titolo a bandiera);
    //  • stesso centro (titolo centrato);
    //  • RIENTRO SPORGENTE: la riga 2 rientra a destra di un filo, perché il numero del paragrafo
    //    sporge a sinistra. Né il margine né il centro tornano, ma è la stessa riga andata a capo;
    //  • PAROLA SPEZZATA dal trattino di fine riga con la riga 2 che riprende in minuscolo. Questo
    //    modo prescinde dall'allineamento perché il segnale è più forte di qualunque geometria:
    //    una parola tagliata a metà NON può essere l'inizio di un titolo distinto.
    let centerA = (a.x0 + a.x1) / 2, centerB = (b.x0 + b.x1) / 2
    let aTrimmed = a.text.trimmingCharacters(in: .whitespacesAndNewlines)
    let indent = b.x0 - a.x0
    let splitWord = endsWithLetterHyphenG(aTrimmed)
        && (b.text.trimmingCharacters(in: .whitespacesAndNewlines).first?.isLowercase ?? false)
    guard abs(a.x0 - b.x0) <= HEADING_FUSE_X0_TOLERANCE
        || abs(centerA - centerB) <= HEADING_FUSE_CENTER_TOLERANCE
        || (indent > 0 && indent <= HEADING_FUSE_HANGING_INDENT_MAX)
        || splitWord else { return false }
    // riga-1 non chiude; riga-2 non apre un nuovo item né inizia con cifra
    guard !regexHits(HEADING_TERMINAL_PUNCT, aTrimmed) else { return false }
    guard !regexHits(HEADING_LINE2_MARKER, b.text),
          !regexHits(HEADING_LINE2_STARTS_DIGIT, b.text) else { return false }
    // nessuna voce d'indice (leader puntinato) su nessuna delle due
    guard !regexHits(HEADING_DOTTED_LEADER, a.text),
          !regexHits(HEADING_DOTTED_LEADER, b.text) else { return false }
    // lunghezza combinata di UN titolo, non di due
    guard a.text.utf16.count + b.text.utf16.count <= HEADING_FUSE_MAX_LEN else { return false }
    return true
}

/// Fonde le catene di heading adiacenti dello stesso livello che sono un unico titolo andato a
/// capo (anche a ≥3 righe: si re-àncora all'ultima riga fisica per il controllo d'interlinea).
/// Esclude la Rivista DPC. Rete A: `mergedLine` unisce i testi con lo spazio giusto (o de-sillaba
/// il trattino di fine riga), nessuna lettera persa. Zip note intatto (gira dentro `pageItems`).
func consolidateAdjacentHeadings(_ items: [GenItem], _ profile: Profile) -> [GenItem] {
    guard !profile.isRivistaDpc else { return items }
    // Il bordo viene dalle righe di testo: dove ci sono solo titoli (la pagina che apre una parte) manca.
    let text = items.flatMap { item -> [Double] in if case .run(_, let lines) = item { return lines.map(\.x1) } else { return [] } }
    let right = text.count >= 3 ? text.max() : nil
    var out: [GenItem] = []
    var lastLine: LineSummary?   // ultima riga FISICA dell'heading in coda a `out`
    var step: Double?            // il passo fra le sue ultime due righe
    for item in items {
        guard case let .heading(sm, level) = item else {
            out.append(item); lastLine = nil; step = nil; continue
        }
        if case let .heading(prev, prevLevel)? = out.last,
           let prevLast = lastLine, prevLevel == level,
           headingsShouldFuse(prevLast, sm, columnRight: right, step: step) {
            out[out.count - 1] = .heading(mergedLine([prev, sm]), level: prevLevel)
            step = prevLast.yTop - sm.yTop
            lastLine = sm
        } else {
            out.append(item); lastLine = sm; step = nil
        }
    }
    return out
}

/// Emits the nodes for one page from `pageItems`: headings as standalone nodes,
/// runs of consecutive BODY (or NOTE) lines merged into one paragraph node.
func appendPageNodes(
    _ page: PdfPageExtraction,
    _ profile: Profile,
    _ furniture: Set<String>,
    _ frontMatterMaxPage: Int,
    _ apparatus: [Int: SemanticCategory],
    _ out: inout [NodeDict],
    _ nextId: () -> String
) {
    for item in pageItems(page, profile, furniture, frontMatterMaxPage, apparatus) {
        switch item {
        case .heading(let sm, let level):
            out.append(NodeDict(
                id: nextId(),
                type: headingCategory(level),
                page_index: page.pageIndex,
                text: sm.text,
                level: level
            ))
            out[out.count - 1].textSizedTitle = sm.textSizedTitle
        case .numberedTitle(let sm, let depth):
            out.append(numberedTitleNode(
                sm, depth: depth, page: page.pageIndex, preceding: out, id: nextId()))
        case .monoTitle(let sm, let keywordLevel):
            out.append(monoTitleNode(
                sm, keywordLevel: keywordLevel, page: page.pageIndex, preceding: out, id: nextId()))
        case .run(let role, let lines):
            let text = joinLines(lines.map { $0.text })
            let category: SemanticCategory
            switch role {
            case .body: category = .BODY
            case .note: category = .NOTE
            case .gloss: category = .MARGINAL_GLOSS
            }
            var node = NodeDict(
                id: nextId(),
                type: category,
                page_index: page.pageIndex,
                text: text
            )
            if role == .note { node.length_category = lengthCategoryFor(text) }
            node.followsVisualResource = lines.first?.followsVisualResource == true
            out.append(node)
        case .apparatus(let category, let lines):
            out.append(NodeDict(
                id: nextId(),
                type: category,
                page_index: page.pageIndex,
                text: apparatusText(lines)
            ))
            out[out.count - 1].referenceGroup = lines.first?.referenceGroup
        }
    }
}

private func headingCategory(_ level: Int) -> SemanticCategory {
    switch level {
    case 1: return .HEADING_1
    case 2: return .HEADING_2
    case 3: return .HEADING_3
    default: return .HEADING_4
    }
}

// MARK: - Riclassificazione delle famiglie pulite (mai più NOTA: si riclassifica)

// Il classificatore size-only collassa in NOTE alcune unità che DICHIARANO
// meccanicamente il proprio ruolo (maiuscoletto/taglia sotto il corpo). Qui ricevono
// il ruolo giusto a monte, così non producono MAI un "Nota." da zittire a valle —
// è riclassificazione, NON soppressione (≠ `suppressCollapsedHeadingNoteIntros`, il
// cerotto che resta acceso per il nucleo ambiguo). Due famiglie a segnale inequivocabile,
// verificate a ZERO falsi positivi su 26 volumi reali (banco PdfKit, ispezione di OGNI match):
//  • SOMMARIO di capitolo ("SOMMARIO: 1. … – 2. …") → CHAPTER_SUMMARY (letto, senza intro);
//  • intestazione di struttura ("CAPITOLO TERZO", "SEZIONE PRIMA", "CAPITOLO I") → HEADING_n
//    (bonus: navigabile da rotore).
// Il retag è IN POSIZIONE: stesso id/pagina/testo, nessun nodo aggiunto o tolto (così
// l'allineamento per-pagina che `NoteBinding` ricostruisce resta esatto, e il binding
// delle note vere non regredisce — un SOMMARIO/heading non era una nota), testo invariato
// (rete A). I volumi senza queste famiglie restano identici al byte.

// SOMMARIO di capitolo, tre forme della stessa autodichiarazione:
//  • col due punti  → "SOMMARIO:" (eventualmente + elenco inline) — rischio quasi nullo;
//  • secco isolato  → il nodo è ESATTAMENTE "SOMMARIO" (apre l'elenco in nodi fratelli);
//  • elenco inline SENZA due punti → "SOMMARIO 1. Premessa. – 2. …" (è il caso di v13:
//    l'etichetta e l'elenco numerato stanno nello stesso nodo, separati da spazio, non da ":").
// La variante senza colon alza il rischio (la parola potrebbe comparire in corpo/riferimenti),
// perciò la guardia è strutturale: dopo "SOMMARIO" deve esserci due punti, fine-stringa, o uno
// SPAZIO seguito da una CIFRA (l'apertura dell'elenco numerato). Così "SOMMARIO VII" (testatina
// d'indice, romano), "Sommario." (etichetta col punto), "a un sommario esame…" (corpo) e
// "sommario delle decisioni" NON matchano. Il ramo `:` resta identico a prima (no regressione).
private let SOMMARIO_HEADING_RE = try! NSRegularExpression(
    pattern: "^\\s*sommario(?:\\s*:|\\s*$|\\s+\\d)", options: [.caseInsensitive])
/// Keyword in MAIUSCOLO (le intestazioni sono "TITOLO"; il corpo dice "titolo") seguita
/// da un ordinale (romano, cifra, o parola maiuscola tipo "TERZO"/"PRIMA"). La guardia di
/// lunghezza tiene fuori la prosa di corpo che cita, per esempio, "titolo quinto della parte nona…".
private let STRUCT_HEADING_RE = try! NSRegularExpression(
    pattern: "^(CAPITOLO|CAPO|SEZIONE|PARTE|TITOLO|LIBRO)\\s+([IVXLCDM]+|\\d+|[A-ZÀ-Ý][A-ZÀ-Ý]+)\\b")
let STRUCT_HEADING_MAX_LEN = 70

/// Vero se la riga DICHIARA di essere un'intestazione di struttura (keyword MAIUSCOLA +
/// ordinale, ≤ STRUCT_HEADING_MAX_LEN): è la stessa firma della foglia famiglie-pulite. Usata
/// dal canale furniture come ESCLUSIONE: un'intestazione che si auto-dichiara (es. "CAPITOLO
/// QUINTO", "SEZIONE SECONDA") NON è mai mobilia, anche se ricorre identica in più parti del
/// volume ed è ancorata. Un running-header col folio ("76 Capitolo Secondo") NON inizia con la
/// keyword → non è escluso → resta mobilia.
func looksLikeStructureHeading(_ text: String) -> Bool {
    let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard t.utf16.count <= STRUCT_HEADING_MAX_LEN else { return false }
    return STRUCT_HEADING_RE.firstMatch(in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil
}

private func structHeadingLevel(_ keyword: String) -> Int {
    switch keyword {
    case "LIBRO", "PARTE", "TITOLO": return 1
    case "SEZIONE": return 3
    default: return 2  // CAPITOLO, CAPO
    }
}

// ── Sezioni in maiuscoletto (giro «titoli e testatine», 2026-10-07) ──
//
// «Sezione prima – I PROCEDIMENTI …» (v17-v20, 12 pt su corpo 11: sotto la soglia di taglia dei titoli) e
// «SEZ. I: …» (v51, a volte letta come nota) restavano corpo: `STRUCT_HEADING_RE` vuole la parola-chiave
// tutta maiuscola e non conosce «SEZ.». Un nodo di corpo o di nota che apre con «Sezione»/«Sez.» (maiuscole o
// minuscole) + un ordinale (romano, cifra, ordinale in lettere) + il titolo, lungo al più 140 caratteri e col
// titolo almeno al 60 % in maiuscolo, è l'intestazione della sezione: HEADING_3. Il titolo in maiuscolo esclude
// le citazioni («sez. V, 12 marzo …») e le righe di testo a lettere miste.
private let SECTION_LABEL_RE = try! NSRegularExpression(
    pattern: "^(?:sezione|sez\\.)\\s+(?:[ivxlcdm]+(?:-bis|-ter)?|\\d+|primo|prima|secondo|seconda|terzo|terza|quarto|quarta|"
        + "quinto|quinta|sesto|sesta|settimo|settima|ottavo|ottava|nono|nona|decimo|decima|unico|unica)\\b"
        + "\\s*[.:\u{2013}\u{2014}-]?\\s*(\\S.*)$",
    options: [.caseInsensitive])
let SECTION_LABEL_MAX_LEN = 140
let SECTION_LABEL_MIN_CAPS = 0.6

/// Promuove a HEADING_3 le sezioni in maiuscoletto rimaste corpo o nota (vedi sopra). Ritorna quante.
func promoteSectionLabels(_ nodes: inout [NodeDict]) -> Int {
    var count = 0
    for i in nodes.indices where nodes[i].type == .BODY || nodes[i].type == .NOTE {
        let t = (nodes[i].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard t.utf16.count <= SECTION_LABEL_MAX_LEN,
              let m = SECTION_LABEL_RE.firstMatch(in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)),
              let r = Range(m.range(at: 1), in: t) else { continue }
        let letters = t[r].filter { $0.isLetter }
        guard !letters.isEmpty,
              Double(letters.filter { $0.isUppercase }.count) / Double(letters.count) >= SECTION_LABEL_MIN_CAPS
        else { continue }
        nodes[i].type = .HEADING_3
        nodes[i].level = 3
        nodes[i].length_category = nil
        count += 1
    }
    return count
}

/// Riclassifica in posizione i nodi NOTE che il classificatore size-only ha collassato
/// ma che dichiarano il proprio ruolo: SOMMARIO → CHAPTER_SUMMARY, intestazione di
/// struttura → HEADING_n. Conta i retag per le warning. Deterministica, additiva.
///
/// Dal giro «testatine» (2026-10-07) il ramo dell'intestazione di struttura vale anche per i nodi
/// BODY: l'etichetta di capitolo in maiuscoletto («CAPITOLO II», «PARTE PRIMA», taglia 13-14 pt ma
/// spezzata in tre span) finiva BODY e, una volta tolta la testatina corrente che la precedeva, la
/// granularità la accodava senza punto alla frase precedente (v17 e v19). Come intestazione
/// resta un elemento proprio e navigabile. Stessa firma e stessa guardia di lunghezza del ramo NOTE.
func reclassifyCleanFamilies(_ nodes: inout [NodeDict]) -> (summary: Int, heading: Int) {
    var summaryCount = 0
    var headingCount = 0
    for i in nodes.indices where nodes[i].type == .NOTE || nodes[i].type == .BODY {
        let t = (nodes[i].text ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let range = NSRange(t.startIndex..<t.endIndex, in: t)
        if nodes[i].type == .NOTE, SOMMARIO_HEADING_RE.firstMatch(in: t, range: range) != nil {
            nodes[i].type = .CHAPTER_SUMMARY
            nodes[i].length_category = nil  // non è una nota: niente regime acustico
            summaryCount += 1
            continue
        }
        if t.utf16.count <= STRUCT_HEADING_MAX_LEN,
           let m = STRUCT_HEADING_RE.firstMatch(in: t, range: range) {
            let keyword = (t as NSString).substring(with: m.range(at: 1))
            let level = structHeadingLevel(keyword)
            nodes[i].type = headingCategory(level)
            nodes[i].level = level
            nodes[i].length_category = nil
            headingCount += 1
        }
    }
    return (summaryCount, headingCount)
}

/// Numero minimo di ricorrenze (testo normalizzato) perché una NOTE lunga sia una testatina
/// corrente. In v13 la testatina cap. II ricorre 83 volte, niente fra 2 e 82, e nessuna
/// nota vera ricorre identica → la soglia 5 isola le testatine con ampio margine.
let ESTRATTO_RUNNING_HEADER_MIN_RECUR = 5
/// Numero di pagina del libro in coda alla testatina ("… di prova 55") da ignorare nel
/// confronto di ricorrenza (cambia pagina per pagina; il resto della testatina è identico).
private let ESTRATTO_TRAILING_PAGENO_RE = try! NSRegularExpression(pattern: "\\s+\\d+$")
func estrattoHeaderNormalize(_ text: String) -> String {
    let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
    return ESTRATTO_TRAILING_PAGENO_RE.stringByReplacingMatches(
        in: t, range: NSRange(t.startIndex..<t.endIndex, in: t), withTemplate: "")
}

/// Reclassifica le testatine correnti ricorrenti (titolo di capitolo recto, lungo, ripetuto su
/// molte pagine) che il cap-caratteri della furniture (`FURNITURE_MAX_CHARS`) lascia passare e
/// che il classificatore size-only colloca in NOTE → falso-"Nota.". Le porta a
/// `ARTIFACT_RUNNING_HEADER` (non-letto, vedi `NON_READ_ROLES`). GATED v13: altrove no-op,
/// nodi invariati. Conserva il nodo (cambia solo il TIPO → conteggio invariato → zip
/// `NoteBinding`↔`pageItems` intatto). Guardia anti-perdita-contenuto: solo NOTE LUNGHE (oltre il
/// cap furniture) che ricorrono IDENTICHE (numero pagina a parte) ≥ soglia; una nota vera non
/// ricorre mai identica, quindi nessun contenuto reale è rimosso.
func reclassifyEstrattoRunningHeaders(_ nodes: inout [NodeDict], _ profile: Profile) -> Int {
    guard profile.isEstrattoChrome else { return 0 }
    var counts: [String: Int] = [:]
    for n in nodes where n.type == .NOTE {
        let t = estrattoHeaderNormalize(n.text ?? "")
        if t.utf16.count > FURNITURE_MAX_CHARS { counts[t, default: 0] += 1 }
    }
    let headers = Set(counts.filter { $0.value >= ESTRATTO_RUNNING_HEADER_MIN_RECUR }.map { $0.key })
    guard !headers.isEmpty else { return 0 }
    var reclassified = 0
    for i in nodes.indices where nodes[i].type == .NOTE {
        if headers.contains(estrattoHeaderNormalize(nodes[i].text ?? "")) {
            nodes[i].type = .ARTIFACT_RUNNING_HEADER
            nodes[i].length_category = nil
            reclassified += 1
        }
    }
    return reclassified
}

// MARK: - Foglia-pacchetto famiglia Giappichelli/Photoshop (GATED isGiappichelliPhotoshop)
//
// Filiera "Adobe Photoshop -- Image Conversion" a geometria ~482×680 (v16, v17-v20, v14/v25,
// v35/v36, v38, v39). Due foglie indipendenti, entrambe keyed sul marcatore § (che nel
// corpus della famiglia compare SOLO su v16 → gli altri volumi restano byte-identici per
// assenza di occorrenze, verificato al banco):
//   • furniture: la testatina corrente "§ N. Titolo … <pagina>" (ripetuta in cima a ogni pagina,
//     più piccola del corpo → il size-only la mette in NOTE → falso-"Nota.") → ARTIFACT_RUNNING_HEADER.
//     Discriminatore vs intestazione VERA: il numero di pagina in coda (l'intestazione non lo porta).
//     Opera SOLO su nodi NOTE (mai sul corpo). Conserva il conteggio nodi (solo il tipo cambia →
//     zip pageItems↔NoteBinding intatto), come reclassifyEstrattoRunningHeaders.
//   • heading: il titolo di paragrafo "§ N. Titolo" (a taglia-corpo → il size-only lo lascia in
//     BODY, non navigabile) → HEADING_4. Opera sulle righe dei run di corpo in pageItems (stessa
//     sorgente di NoteBinding), come recognizeEstrattoTitles.
// GATED su isGiappichelliPhotoshop: dove è falso, entrambe sono no-op (byte-identico).

/// Testatina corrente di sezione: "§ N. Titolo … <numero di pagina>". Il numero in coda
/// (1-4 cifre, isolato) è il discriminatore vs il titolo di sezione VERO, che non lo porta.
private let GIAPPICHELLI_SECTION_HEADER_RE = try! NSRegularExpression(
    pattern: "^§\\s*\\d+\\.\\s+\\S.*\\s\\d{1,4}$")
/// Titolo di paragrafo: "§ N." + una MAIUSCOLA/apice/parentesi d'apertura (l'incipit del titolo).
private let GIAPPICHELLI_SECTION_TITLE_RE = try! NSRegularExpression(
    pattern: "^§\\s*\\d+\\.\\s+[A-ZÀ-Ý«“\"'(]")

/// Vero se la riga è una testatina corrente di sezione "§ N. Titolo … <pagina>".
func giappichelliIsSectionHeader(_ text: String) -> Bool {
    let t = jsTrim(text)
    return GIAPPICHELLI_SECTION_HEADER_RE.firstMatch(
        in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil
}

/// Vero se la riga è un titolo di paragrafo "§ N. Titolo" (da promuovere a heading).
/// Guardie di precisione: NON una testatina (niente numero di pagina in coda), un SOLO
/// marcatore § (esclude la testatina raddoppiata nel corpo "§ N. … § N. …"), NIENTE
/// virgolette caporali «…» (una frase di corpo che CITA un "§ N" di legge apre una
/// citazione tra caporali — es. v17-v20 "§ 8. In accoglimento…, «il giudice…» —; un
/// titolo di sezione non cita mai), lunghezza da titolo (≤ HEADING_MAX_CHARS), incipit
/// MAIUSCOLO/apice.
func giappichelliIsSectionTitle(_ text: String) -> Bool {
    let t = jsTrim(text)
    guard t.utf16.count <= HEADING_MAX_CHARS else { return false }
    guard t.filter({ $0 == "§" }).count == 1 else { return false }
    guard !t.contains("«"), !t.contains("»") else { return false }
    let range = NSRange(t.startIndex..<t.endIndex, in: t)
    guard GIAPPICHELLI_SECTION_HEADER_RE.firstMatch(in: t, range: range) == nil else { return false }
    return GIAPPICHELLI_SECTION_TITLE_RE.firstMatch(in: t, range: range) != nil
}

/// Pre-passo GATED (foglia heading-Giappichelli): promuove i titoli di paragrafo "§ N. Titolo"
/// nascosti nei run di corpo a HEADING_4. No-op se il gate è falso o non ci sono marcatori §.
func recognizeGiappichelliParaTitles(_ items: [GenItem], _ profile: Profile) -> [GenItem] {
    guard profile.isGiappichelliPhotoshop else { return items }
    var out: [GenItem] = []
    for item in items {
        if case let .run(.body, lines) = item {
            out.append(contentsOf: splitGiappichelliBodyRun(lines))
        } else {
            out.append(item)
        }
    }
    return out
}

/// Spezza un run di corpo nei titoli di paragrafo "§ N. Titolo" (→ HEADING_4) + corpo.
/// Ogni riga-titolo è promossa singolarmente (precision-first: mai assorbire corpo in un
/// titolo — il titolo di sezione è a taglia-corpo, quindi il confine non è deducibile
/// dalla taglia; una rara continuazione su seconda riga resta corpo).
func splitGiappichelliBodyRun(_ lines: [LineSummary]) -> [GenItem] {
    var out: [GenItem] = []
    var buf: [LineSummary] = []
    func flush() { if !buf.isEmpty { out.append(.run(.body, buf)); buf = [] } }
    for sm in lines {
        if giappichelliIsSectionTitle(sm.text) {
            flush()
            out.append(.heading(sm, level: 4))
        } else {
            buf.append(sm)
        }
    }
    flush()
    return out
}

/// Testatina corrente VERSO "<folio> <romano-capitolo>. <titolo di capitolo>" (es.
/// inventato "14 II. Le radici del nostro sistema di bonifica idraulica"): il numero di pagina
/// del libro in testa + il numero di capitolo in romano + il titolo del capitolo. È l'altra
/// faccia della testatina §N (recto): il recto porta il § della sezione, il verso il capitolo.
/// Anch'essa più piccola del corpo → il size-only la mette in NOTE → falso-"Nota.".
private let GIAPPICHELLI_VERSO_HEADER_RE = try! NSRegularExpression(
    pattern: "^\\d{1,4}\\s+[IVXLCDM]+\\.\\s+\\S")
/// Folio in testa alla testatina verso, da togliere per la NORMA di ricorrenza (cambia
/// pagina per pagina; il resto — "romano. titolo" — è identico su ogni pagina verso del capitolo).
private let GIAPPICHELLI_VERSO_FOLIO_RE = try! NSRegularExpression(pattern: "^\\d{1,4}\\s+")

/// Norma di una testatina verso (folio tolto), o nil se non è una testatina verso.
func giappichelliVersoHeaderNorm(_ text: String) -> String? {
    let t = jsTrim(text)
    let r = NSRange(t.startIndex..<t.endIndex, in: t)
    guard GIAPPICHELLI_VERSO_HEADER_RE.firstMatch(in: t, range: r) != nil else { return nil }
    return GIAPPICHELLI_VERSO_FOLIO_RE.stringByReplacingMatches(in: t, range: r, withTemplate: "")
}

/// Reclassifica le testatine correnti a ARTIFACT_RUNNING_HEADER (non-letto, vedi NON_READ_ROLES).
/// GATED famiglia: altrove no-op, nodi invariati. Solo NOTE (mai corpo). Conserva il nodo (cambia
/// solo il TIPO → conteggio invariato → zip NoteBinding↔pageItems intatto). Due formati:
///  • RECTO "§ N. Titolo … <pagina>": firma-furniture = il numero di pagina in coda (un titolo di
///    sezione vero non lo porta, una nota vera non apre con "§ N."). Riconoscimento per pattern.
///  • VERSO "<folio> <romano-capitolo>. <titolo>": firma-furniture = la NORMA (folio tolto)
///    RICORRE su ≥2 pagine verso del capitolo (una nota vera non ricorre mai identica). La
///    ricorrenza è la guardia che distingue la testatina di capitolo da una rara riga "N romano."
///    di contenuto.
func reclassifyGiappichelliRunningHeaders(_ nodes: inout [NodeDict], _ profile: Profile) -> Int {
    guard profile.isGiappichelliPhotoshop else { return 0 }
    // Passo 1: conta la ricorrenza delle norme verso fra i nodi NOTE.
    var versoNormCounts: [String: Int] = [:]
    for n in nodes where n.type == .NOTE {
        if let norm = giappichelliVersoHeaderNorm(n.text ?? "") { versoNormCounts[norm, default: 0] += 1 }
    }
    let versoHeaders = Set(versoNormCounts.filter { $0.value >= 2 }.map { $0.key })
    // Passo 2: reclassifica recto (pattern) + verso (norma ricorrente).
    var reclassified = 0
    for i in nodes.indices where nodes[i].type == .NOTE {
        let text = nodes[i].text ?? ""
        let isRecto = giappichelliIsSectionHeader(text)
        let isVerso = giappichelliVersoHeaderNorm(text).map { versoHeaders.contains($0) } ?? false
        if isRecto || isVerso {
            nodes[i].type = .ARTIFACT_RUNNING_HEADER
            nodes[i].length_category = nil
            reclassified += 1
        }
    }
    return reclassified
}

// MARK: - Text helpers

/// Joins lines into one paragraph, de-hyphenating a word broken at line end.
func joinLines(_ lines: [String]) -> String {
    var out = ""
    for raw in lines {
        let line = jsTrim(raw)
        if line.isEmpty { continue }
        if out.isEmpty {
            out = line
            continue
        }
        if endsWithLetterHyphen(out) {
            out = joiningBrokenWord(out, stripLeadingWhitespace(line))
        } else {
            out = "\(out) \(line)"
        }
    }
    return out
}

/// True when `s` ends with a `[A-Za-zÀ-ÿ]` letter immediately followed by `-`
/// (the TS regex `/[A-Za-zÀ-ÿ]-$/`).
func endsWithLetterHyphen(_ s: String) -> Bool {
    let scalars = Array(s.unicodeScalars)
    guard scalars.count >= 2, scalars[scalars.count - 1] == "-" else { return false }
    return isLetterScalar(scalars[scalars.count - 2])
}

/// Removes leading whitespace (the TS `replace(/^\s+/, '')`). `line` is already
/// trimmed here, so this is a no-op kept for fidelity.
private func stripLeadingWhitespace(_ s: String) -> String {
    var view = Substring(s)
    while let first = view.first, first.isWhitespace { view = view.dropFirst() }
    return String(view)
}

/// A heading must carry actual letters, not be a bare marker (≥ 2 letters in the
/// literal range `[A-Za-zÀ-ÿ]`, the TS regex including U+00C0…U+00FF verbatim).
func isSubstantial(_ text: String) -> Bool {
    var count = 0
    for scalar in text.unicodeScalars where isLetterScalar(scalar) {
        count += 1
        if count >= 2 { return true }
    }
    return false
}

/// Matches the literal regex class `[A-Za-zÀ-ÿ]` (ASCII letters plus the
/// Latin-1 supplement range U+00C0…U+00FF, which includes × and ÷ exactly as the
/// TS regex does).
private func isLetterScalar(_ scalar: Unicode.Scalar) -> Bool {
    let v = scalar.value
    return (v >= 0x41 && v <= 0x5A) || (v >= 0x61 && v <= 0x7A) || (v >= 0xC0 && v <= 0xFF)
}

/// Replaces each maximal run of ASCII digits `[0-9]+` with a single `#`
/// (the TS `replace(/\d+/g, '#')`).
func normalizeDigits(_ s: String) -> String {
    var out = ""
    var inDigits = false
    for ch in s {
        if ch.isASCII, ch.isNumber {
            if !inDigits {
                out.append("#")
                inDigits = true
            }
        } else {
            out.append(ch)
            inDigits = false
        }
    }
    return out
}

/// Vero se `t` è un token di numero romano (eventuale punto finale): II, III, IV, XIII…
/// e i singoli V/X/L/C/D/M. Il singolo "I" è ESCLUSO: è una parola italiana comune
/// (articolo) e normalizzarlo confonderebbe norme di corpo. Per la sola furniture-norm.
func isRomanNumeralToken(_ t: String) -> Bool {
    var s = t
    if s.hasSuffix(".") { s.removeLast() }
    guard !s.isEmpty else { return false }
    let roman: Set<Character> = ["I", "V", "X", "L", "C", "D", "M"]
    guard s.allSatisfy({ roman.contains($0) }) else { return false }
    return s.count >= 2 || s != "I"
}

/// Norma per il riconoscimento della furniture ricorrente (testatine/folii): come
/// `normalizeDigits` (cifre → "#") ma normalizza ANCHE i token-numero romani → "#", così
/// "PREMESSA VII"/"PREMESSA VIII" e i folii romani collassano in una norma ricorrente.
/// Locale a questo canale: NON tocca `normalizeDigits` (usato dagli altri canali, invariati).
func furnitureNorm(_ s: String) -> String {
    let withDigits = normalizeDigits(s)
    let tokens = withDigits.split(separator: " ", omittingEmptySubsequences: true).map {
        isRomanNumeralToken(String($0)) ? "#" : String($0)
    }
    return jsTrim(tokens.joined(separator: " ")).lowercased()
}

// MARK: - Colour helpers

/// Colore chiaro: tutti e tre i canali sopra 230. È la soglia del testo che PUÒ confondersi con la carta: l'estrattore guarda lo sfondo
/// solo sotto questo testo (`TextBackground`, ScaboChain), e la regola del testo invisibile parte da qui (`isInvisibleText`). Come classe
/// di colore la usano anche la DPC (testo bianco della fascia) e le sue traduzioni grigie.
public func isNearWhite(_ color: String) -> Bool {
    let (r, g, b) = rgb(color)
    return r > 230 && g > 230 && b > 230
}

/// La quota dei caratteri (non spazio) di un documento da cui comincia il «documento a testo chiaro su sfondo scuro» (giro «build 7 del
/// Mac e 70 dell'iPad», 9 dicembre 2026, scelta del maintainer). Misura del giro sulle catture vere dei 52 volumi del banco (iOS 26.5 e 27):
/// il testo chiaro su sfondo non chiaro vi è al massimo lo 0,49 per cento dei caratteri (copertine, linguette, fasce, cerchietti); in un
/// PDF esportato da Pages con le pagine dipinte di nero e il testo bianco è quasi il 100. La stessa soglia decide anche quando l'estrattore
/// disegna le pagine: solo se il testo chiaro, per colore, è almeno questa quota.
public let LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE = 0.10

/// IL TESTO INVISIBILE (decisione 44 del maintainer, LAYER2 § 12.16: un testo si considera invisibile solo quando il suo colore è vicino a quello dello
/// sfondo che ha davvero sotto). Dal 28 dicembre 2026 vale in ogni documento: il testo chiaro (`isNearWhite`) si legge se l'estrattore gli ha trovato sotto
/// uno sfondo che chiaro non è (`PdfSpan.background`: TextBackground.swift nei documenti a testo chiaro, PageDrawing.swift negli altri, che non guarda le
/// scritte che ricorrono, le cifre sole e la quarta di copertina); senza sfondo vale la carta bianca, ed è invisibile come prima. Il testo che non è chiaro
/// non è mai invisibile. È la regola unica di tutti i punti che scartano il testo invisibile: righe di contenuto della pagina, ricerca delle pagine
/// d'indice e di sommario, censimento e calibrazione dei monotipografici, separazione delle righe fuse. `lightTextOnDarkDocument` resta per chi chiama: la
/// decisione è già nello sfondo.
public func isInvisibleText(color: String, background: String?, lightTextOnDarkDocument: Bool) -> Bool {
    guard isNearWhite(color) else { return false }
    return isNearWhite(background ?? "#FFFFFF")
}

/// La regola di `isInvisibleText` per una riga: il suo colore dominante, e lo sfondo dominante sotto i suoi caratteri di quel colore.
func isInvisibleLine(_ sm: LineSummary, lightTextOnDarkDocument: Bool) -> Bool {
    guard isNearWhite(sm.color) else { return false }
    return isInvisibleText(color: sm.color, background: dominantBackground(sm.spans, color: sm.color),
                           lightTextOnDarkDocument: lightTextOnDarkDocument)
}

/// Caratteri non spazio delle righe di un documento (pagina per pagina): in tutto, chiari per colore, e chiari su uno sfondo che chiaro
/// non è (lo sfondo c'è solo dove l'estrattore l'ha guardato). Servono all'estrattore per le due decisioni della soglia
/// (`LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE`): se disegnare le pagine, e se il documento è a testo chiaro su sfondo scuro.
public func lightTextCounts(_ pages: [[PdfTextLine]]) -> (total: Int, light: Int, lightOnDark: Int) {
    var total = 0, light = 0, lightOnDark = 0
    for lines in pages {
        for line in lines {
            for span in line.spans {
                var n = 0
                for u in span.text.unicodeScalars where !CharacterSet.whitespacesAndNewlines.contains(u) { n += 1 }
                if n == 0 { continue }
                total += n
                guard isNearWhite(span.color) else { continue }
                light += n
                if let bg = span.background, !isNearWhite(bg) { lightOnDark += n }
            }
        }
    }
    return (total, light, lightOnDark)
}

/// Lo sfondo più frequente (per caratteri UTF-16; a parità il primo visto, come il colore di `summarizeLine`) sotto gli span del colore
/// dato; `nil` se nessuno di quegli span porta lo sfondo.
func dominantBackground(_ spans: [PdfSpan], color: String) -> String? {
    var counts: [String: Int] = [:]
    var order: [String] = []
    for span in spans where span.color == color {
        guard let b = span.background else { continue }
        if counts[b] == nil { order.append(b) }
        counts[b, default: 0] += span.text.utf16.count
    }
    var best: String?
    var bestCount = -1
    for b in order where counts[b]! > bestCount {
        best = b
        bestCount = counts[b]!
    }
    return best
}

/// A saturated colour (clearly not a grey/near-grey) reads as structural.
func isSaturated(_ color: String) -> Bool {
    let (r, g, b) = rgb(color)
    return max(r, g, b) - min(r, g, b) > COLOR_SATURATION_MIN
}

func colorDistance(_ a: String, _ b: String) -> Double {
    let (ar, ag, ab) = rgb(a)
    let (br, bg, bb) = rgb(b)
    let dr = Double(ar - br), dg = Double(ag - bg), db = Double(ab - bb)
    return (dr * dr + dg * dg + db * db).squareRoot()
}

/// Parses `#rrggbb` strictly (exactly `#` + 6 ASCII hex); anything else → (0,0,0).
func rgb(_ color: String) -> (Int, Int, Int) {
    guard color.count == 7 else { return (0, 0, 0) }
    let chars = Array(color)
    guard chars[0] == "#" else { return (0, 0, 0) }
    let hex = chars[1...6]
    guard hex.allSatisfy(isAsciiHex) else { return (0, 0, 0) }
    let h = Array(hex)
    let r = Int(String(h[0...1]), radix: 16)!
    let g = Int(String(h[2...3]), radix: 16)!
    let b = Int(String(h[4...5]), radix: 16)!
    return (r, g, b)
}

private func isAsciiHex(_ c: Character) -> Bool {
    ("0"..."9").contains(c) || ("a"..."f").contains(c) || ("A"..."F").contains(c)
}

// MARK: - NOTE acoustic regime + slug

/// Pubblica dal giro «scansioni, ricerca e build» (2026-11-28): l'innesto delle scansioni del Mac (`InnestoScansioni`) la usa quando
/// rietichetta una riga come nota. Nessun cambiamento di comportamento.
public func lengthCategoryFor(_ text: String) -> LengthCategory {
    let length = jsTrim(text).utf16.count
    for (threshold, category) in LENGTH_THRESHOLDS where length < threshold {
        return category
    }
    return .MEGA
}

/// A stable, filesystem-ish id derived from the source file name. Faithful to
/// the TS `slug`: strip the last extension, lowercase, collapse runs of
/// non-`[a-z0-9]` into `_`, strip leading/trailing `_`, fall back to `documento`.
func slug(_ name: String) -> String {
    let base = stripLastExtension(name)
    var out = ""
    var lastWasUnderscore = false
    for ch in base.lowercased() {
        if isAsciiAlphanumeric(ch) {
            out.append(ch)
            lastWasUnderscore = false
        } else if !out.isEmpty, !lastWasUnderscore {
            out.append("_")
            lastWasUnderscore = true
        }
    }
    while out.hasSuffix("_") { out.removeLast() }
    return out.isEmpty ? "documento" : out
}

/// Removes a trailing `.<ext>` (the TS regex `\.[^.]+$`): the last `.` plus the
/// non-dot run to the end, only when that run is non-empty.
private func stripLastExtension(_ name: String) -> String {
    guard let dot = name.lastIndex(of: "."), dot != name.index(before: name.endIndex) else {
        return name
    }
    return String(name[name.startIndex..<dot])
}

private func isAsciiAlphanumeric(_ c: Character) -> Bool {
    ("a"..."z").contains(c) || ("0"..."9").contains(c)
}

// ── Note col numero emesso prima del testo (giro «rifiniture e cure per capacità», voce 2.4) ─────────────────────────────
//
// In alcuni PDF il lettore di sistema emette la colonna dei richiami di un blocco di note (i numeri in apice, ciascuno una
// «riga» a sé) PRIMA dei testi delle note: nel flusso il blocco diventava note vuote (solo il numero) e una nota che fondeva
// i testi di più note. La forma: nello stesso blocco di righe a taglia di nota ci sono almeno due righe fatte solo di un
// numero composto più piccolo (i richiami in apice), le righe non sono in ordine dall'alto in basso, e stanno tutte nella
// stessa colonna (bordi sinistri entro 40 pt). Allora il blocco si rimette in ordine di posizione (dall'alto in basso, a
// parità da sinistra): ogni numero torna davanti al suo testo. Nessun testo scritto, nessuna riga tolta.

/// Vero se la riga è solo un richiamo in apice: da una a tre cifre, composte più piccole (≤ 0,8) della taglia `text`.
private func isBareMarkerLine(_ sm: LineSummary, textSize: Double) -> Bool {
    let t = jsTrim(sm.text)
    return !t.isEmpty && t.count <= 3 && t.allSatisfy({ $0.isASCII && $0.isNumber }) && sm.fontSize <= textSize * 0.8
}

func reorderMarkerColumnNoteRuns(_ items: [GenItem]) -> [GenItem] {
    items.map { item in
        guard case .run(.note, let lines) = item, lines.count >= 3 else { return item }
        let textSize = lines.map { $0.fontSize }.max() ?? 0
        guard textSize > 0, lines.filter({ isBareMarkerLine($0, textSize: textSize) }).count >= 2 else { return item }
        let x0s = lines.map { $0.x0 }
        guard let lo = x0s.min(), let hi = x0s.max(), hi - lo <= 40 else { return item }
        // fuori ordine: una riga che sta sopra una riga emessa prima di lei (più di 2 pt)
        var outOfOrder = false
        var lowest = Double.greatestFiniteMagnitude
        for sm in lines {
            if sm.yBottom > lowest + 2 { outOfOrder = true; break }
            lowest = min(lowest, sm.yBottom)
        }
        guard outOfOrder else { return item }
        let sorted = lines.enumerated().sorted {
            abs($0.element.yBottom - $1.element.yBottom) > 2 ? $0.element.yBottom > $1.element.yBottom
                : ($0.element.x0 != $1.element.x0 ? $0.element.x0 < $1.element.x0 : $0.offset < $1.offset)
        }.map { $0.element }
        return .run(.note, sorted)
    }
}
