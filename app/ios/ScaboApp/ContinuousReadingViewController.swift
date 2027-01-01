//
//  ContinuousReadingViewController.swift
//  ScaboApp
//
//  Ospita il Layout "Lettura Continua" su DUE container di accessibilità separati e CHIUSI
//  (§ 2.3, § 3.1): il container del TESTO (`ContinuousReadingView`, dove vive solo il documento)
//  e il container dell'INTERFACCIA (`ReadingInterfaceBar`, per ora titolo + Indietro, struttura
//  permanente per la futura toolbar). Riceve dall'esterno il contenuto già elaborato dal flusso
//  di import/elaborazione: nessun caricamento autonomo nel percorso utente.
//
//  ── Sigillatura con array-di-radice attivo + modalità + scrub (§ 2.2/§ 2.3) ──────────────────
//
//  La prova su dispositivo (TestFlight build 3) della versione APERTA ha confermato il difetto
//  predetto: senza modalità lo swipe lineare ATTRAVERSA il confine fra i container (swipe indietro
//  dal primissimo elemento del testo scivolava nell'interfaccia; swipe avanti dall'interfaccia
//  saltava nel testo). Il § 2.2 (il primo/ultimo elemento ASSOLUTO del testo è il limite dello
//  swipe) impone che ciò non accada.
//
//  Build 4 (correzione precedente, INSUFFICIENTE — diagnosi sotto): si era usato il SOLO
//  `accessibilityViewIsModal` sul container attivo, lasciando però la radice con ENTRAMBI i
//  container sempre presenti (`view.accessibilityElements = [interfaceBar, readingView]`). La prova
//  su dispositivo ha rivelato che la blindatura tiene nelle pagine INTERNE ma SI ROMPE ai DUE
//  ESTREMI ASSOLUTI: dal primissimo elemento del testo lo swipe indietro raggiungeva ancora la
//  barra; dall'interfaccia lo swipe avanti rientrava nel testo forzandolo al primissimo elemento.
//
//  Causa radice: il pruning dei FRATELLI di `accessibilityViewIsModal` è applicato da UIKit durante
//  la visita AUTOMATICA della gerarchia di viste; quando il padre espone un `accessibilityElements`
//  ESPLICITO, VoiceOver consuma quell'array e l'esclusione modale del sibling NON è applicata in
//  modo affidabile. Nelle pagine interne i due array dei container non si incontrano mai (ci si
//  muove dentro l'unico array piatto dei segmenti), quindi il buco è invisibile; l'UNICA giunzione
//  reale è [ultimo elemento dell'interfaccia ↔ primo segmento] e, simmetricamente, [ultimo segmento
//  ↔ fine]. È esattamente lì, e solo lì, che il modale-da-solo lasciava concatenati i due container
//  nello swipe lineare ("come l'elemento prima o dopo normalmente", oss. dello sviluppatore). Il
//  "funziona nelle pagine interne" non era prova di sigillo: era solo l'array dei segmenti
//  contiguo, lontano dalla giunzione. La modalità-da-sola, di fatto, non sigillava nulla.
//
//  Meccanismo adottato (build 5): il sigillo è STRUTTURALE. La radice espone nel suo
//  `accessibilityElements` SOLO il container ATTIVO ( `[readingView]` quando il testo è attivo,
//  `[interfaceBar]` quando l'interfaccia è attiva). Sparita dall'array la controparte, sparisce la
//  giunzione: lo swipe indietro dal primo segmento e avanti dall'ultimo cadono sul bordo dell'array
//  del PROPRIO container → scatta il segnale standard iOS "fine raggiunta" (§ 2.2, unica eccezione
//  ammessa al non-blocco). Nessun elemento dell'altro container è più raggiungibile né via swipe né
//  via tocco. Il flag `accessibilityViewIsModal` resta impostato sul container attivo come RINFORZO
//  semantico (modalità), ma il portante del sigillo è la selezione dell'array di radice. Il
//  passaggio fra i due container avviene SOLO col gesto di scrub a due dita (escape), che commuta
//  quale container è esposto+modale, in entrambe le direzioni. Nessun gesto VoiceOver è ridefinito
//  (§ 2.4): si definisce solo la risposta all'azione di escape.
//
//  La navigazione DENTRO il testo (intra-pagina e inter-pagina logica) è INVARIATA: `Continuous
//  ReadingView` non è toccata; il suo unico array piatto e continuo dei segmenti resta intatto, e
//  la radice ne espone l'intero container. Il § 2.2 di continuità del testo, che già funziona, non
//  è toccato in alcun modo da questa correzione (che vive interamente nel view controller).
//
//  ── Ripristino della posizione di lettura (difetto a sé, corretto qui) ───────────────────────
//
//  Il rientro nel testo dall'interfaccia NON deve resettare la posizione: si torna all'elemento
//  DOVE l'utente era, non al primissimo. La reading view ricorda l'ultimo segmento messo a fuoco
//  (`lastFocusedTextElement`), e la riattivazione del container del testo riporta il fuoco LÌ, non
//  sul primo elemento.
//
//  Onestà sulla verifica: i test (Simulator) certificano la STRUTTURA — i due container sono
//  oggetti distinti con `accessibilityElements` DISGIUNTI; la radice espone SOLO il container
//  attivo (perciò la controparte è assente dall'array piatto di swipe, estremi assoluti compresi);
//  l'escape commuta quale container è esposto+modale; la POSIZIONE ricordata sopravvive al ciclo
//  interfaccia→testo via scrub. Il confinamento effettivo dello swipe all'orecchio (incluso il
//  segnale "fine raggiunta" ai due estremi) e lo spostamento reale del fuoco sono comportamento
//  VoiceOver RUNTIME non riproducibile dal Simulator: li certifica lo sviluppatore su dispositivo
//  (TestFlight); per raggiungere la barra deve usare lo SCRUB a due dita.
//

import UIKit
import os
import ScaboChain
import ScaboCore

final class ContinuousReadingViewController: UIViewController {

    /// Logging TEMPORANEO e disattivabile per tracciare sul DEVICE la sequenza reale del toggle di
    /// VoiceOver (il Simulator non esegue VoiceOver). Metti a `true`, riproduci il bug, e leggi in
    /// Console (subsystem `com.scabo.scabopdf`, categoria `focus`): all'evento di riaccensione stampa
    /// la pagina scrollata LETTA ORA (che sul device può essere già 0 per il reset) contro la
    /// posizione REALE tracciata (`sticky`), e ogni ri-affermazione. Lasciare `false` in produzione.
    private static let focusDebugLogging = false
    private static let focusLog = Logger(subsystem: "com.scabo.scabopdf", category: "focus")
    private func flog(_ message: @autoclosure () -> String) {
        guard Self.focusDebugLogging else { return }
        let text = message()
        Self.focusLog.debug("\(text, privacy: .public)")
    }

    // MARK: - Container del testo e dell'interfaccia

    private let readingView = ContinuousReadingView()
    private let interfaceBar = ReadingInterfaceBar()

    /// Store delle preferenze globali (dimensione del testo di lettura, Fase 0 accessibilità visiva).
    /// `UserDefaults`-backed via ScaboCore; stesso confine di persistenza di tema/granularità.
    private let prefsStore: KeyValueStore = UserDefaultsKeyValueStore()

    /// Contenuto di corpo da rendere (iniettato dal flusso di elaborazione).
    private let content: PaginatedContent

    /// Azione del tasto Indietro: torna alla Home. Impostata dal presentatore.
    var onBack: (() -> Void)?

    /// Richiesta di split screen da dentro il file (§ 11.1), impostata dal presentatore. Attiva solo
    /// full-screen su iPad (mai in una metà già embedded).
    var onSplitRequested: (() -> Void)?

    /// Notifica del cambio di posizione di lettura per lo split embedded (§ 11): il padre
    /// `SplitScreenViewController` la imposta per SINCRONIZZARE la metà che segue (§ 11.4/§ 11.5).
    /// È chiamata DOPO la logica interna della metà (persistenza § 2.5/§ 11.9, ancora, indicatore),
    /// così comporre il lettore dentro lo split non disattiva più il tracciamento della metà — il
    /// vecchio cablaggio sovrascriveva `readingView.onReadingPositionChanged` e la posizione di
    /// ciascuna metà non veniva più salvata. `nil` a schermo intero → nessun effetto (rete B). `byThePerson`: come in
    /// `ContinuousReadingView.onReadingPointReached`.
    var onEmbeddedReadingPositionChanged: ((_ index: Int, _ byThePerson: Bool) -> Void)?

    /// Id del documento (per la persistenza della posizione di lettura). Vuoto se non pertinente
    /// (es. test che istanziano il lettore senza libreria).
    private let documentId: String
    /// L'etichetta del livello delle cure della lettura che questa vista MOSTRA, presa quando la vista la carica: i riquadri delle
    /// sue risorse visive si ritagliano nel suo spazio anche se, dall'altra metà dello split, il libro viene rielaborato o torna
    /// alla lettura precedente mentre questa resta a schermo (giro «modulo e sommario», 2026-11-21, rilievo della revisione).
    private var shownReadingProcessedAppBuild: String?

    /// Posizione di lettura da ripristinare all'apertura (§ 2.5): indice 0-based nel flusso. 0 =
    /// inizio (nessun ripristino, VoiceOver si posa sul primo elemento).
    private let initialReadingPosition: Int

    /// Notifica del cambio di posizione di lettura, inoltrata alla persistenza dal presentatore.
    private let onPositionChanged: ((Int) -> Void)?
    /// ANCORE PER CONTENUTO (ContentAnchor.swift): l'indice del flusso continuo, costruito in coda al
    /// primo passaggio (fuori dal thread principale: sui codici costa centinaia di millisecondi) e poi
    /// usato per coniare l'ancora di ogni segnalibro, sottolineatura e salvataggio di posizione. Finché
    /// non è pronto, la posizione si salva senza ancora (la prossima la porterà) e il conio esplicito
    /// (segnalibro/sottolineatura) lo costruisce al volo. Il `box` condiviso lo espone a chi ha
    /// costruito il VC (DocumentOpener) per i salvataggi di posizione.
    private var anchorIndex: ContentAnchorIndex?
    private let anchorBox: ReaderAnchorBox?
    /// Chiamato una volta, sul thread principale, quando l'indice è pronto: il chiamante conia le
    /// ancore mancanti delle annotazioni esistenti a contenuto fermo (migrazione gratuita).
    var onAnchorIndexReady: ((ContentAnchorIndex) -> Void)?

    /// Numero di pagine del PDF di origine, per l'indicatore doppio (§ 4.3). 0 = non pertinente.
    private let sourcePageCount: Int

    /// Se mostrare anche la pagina del file originale nell'indicatore (toggle globale, § 4.2).
    private let showOriginalPages: Bool

    /// Mappa id-segmento → pagina del file originale (1-based), o `nil` se non disponibile per quel
    /// segmento. Iniettata dal presentatore (costruita dalla mappa nodo→pagina del documento).
    private let sourcePage: ((String) -> Int?)?

    /// Flusso Dottrina Inline (§ 10), `nil` se il documento non ha note → il selettore mostra il
    /// layout disabilitato (§ 10.3). Si apre SEMPRE in `.continuous` (default, § 3.4).
    private let doctrineContent: PaginatedContent?

    /// Albero della Consultazione Rapida (§ 8), `nil` se il documento non ha gerarchia → il
    /// selettore mostra il Layout disabilitato (§ 8.8). Si apre SEMPRE in `.continuous`.
    private let quickConsultTree: [QuickConsultNode]?

    /// Titolo del documento (per la catena gerarchica estesa, § 7).
    private let documentTitle: String

    /// La vista ad albero della Consultazione Rapida, creata pigramente al primo ingresso nel
    /// Layout (è il TERZO container di accessibilità, alternativo al testo).
    private var quickConsultView: QuickConsultView?
    /// Per i test: se impostato, riceve il foglio di condivisione di «Estrai come immagine» (e il file del ritaglio) AL
    /// POSTO della presentazione, così nessuna interfaccia di sistema compare durante le prove.
    var shareSheetInterceptorForTesting: ((UIActivityViewController, URL) -> Void)?

    /// Stato dell'albero (tendine espanse) persistito per documento (§ 2.5 / § 8.2).
    private lazy var quickExpandedState: Set<String> = loadQuickExpandedState()

    /// Mappa id-nodo → testo per il contenuto delle foglie (costruita dal flusso Lettura Continua).
    private lazy var quickNodeText: [String: String] = buildQuickNodeText()

    /// Layout attualmente reso. Default `.continuous` per ogni documento (v13 e tutti gli
    /// altri partono identici a prima); Dottrina Inline è una scelta esplicita dal selettore.
    private var currentLayout: LayoutId = .continuous

    /// Ultima posizione di lettura nota IN LETTURA CONTINUA (l'unica persistita, § 2.5). In Dottrina
    /// Inline gli indici sono di un altro flusso e NON sovrascrivono questa: così la riapertura al
    /// punto giusto in Lettura Continua resta intatta e v13 è al sicuro.
    private var continuousPosition: Int

    /// Osservatore del cambio di stato di VoiceOver (riaggancio in lettura). Rimosso in deinit.
    private var voiceOverObserver: NSObjectProtocol?

    /// Osservatori di sospensione/ripresa dell'app, per il RIPRISTINO dopo interruzione di sistema
    /// (bug 1: un pop-up AirPods/alert, chiudendosi, fa rispedire il fuoco VoiceOver al primo
    /// elemento = inizio file). Rimossi in deinit. Solo full-screen (nello split ripristina il padre).
    private var willResignObserver: NSObjectProtocol?
    private var didBecomeActiveObserver: NSObjectProtocol?

    /// Osservatori dei trait di accessibilità visiva (Aumenta contrasto, Scala di grigi):
    /// ri-risolvono lo stile di lettura dal vivo. Rimossi in deinit.
    private var appearanceObservers: [NSObjectProtocol] = []

    /// La posizione di lettura fotografata PRIMA di un'interruzione, per riproporla al ritorno. La si
    /// cattura su `willResignActive` perché quando l'interruzione si chiude VoiceOver ha già azzerato
    /// il fuoco (e la posizione ricordata) a inizio file.
    private var positionBeforeInterruption: Int?

    /// Protezione della posizione durante una transizione di stato di VoiceOver / interruzione (vedi
    /// `beginReadingPositionProtection`): finestra attiva, posizione da difendere, se il reset è già
    /// stato visto, e un contatore di generazione per invalidare timer di chiusura scaduti.
    private var isProtectingReadingPosition = false
    private var voiceOverRestoreTarget = 0
    private var protectionSawReset = false
    private var protectionGeneration = 0

    /// La posizione di lettura REALE dell'utente, mantenuta di CONTINUO (paging visivo via
    /// `onUserScroll`, navigazione VoiceOver via `onReadingPositionChanged`), aggiornata solo per
    /// indici > 0 e solo fuori protezione. È l'ANCORA immune al reset: alla riaccensione di VoiceOver
    /// si ripristina QUESTA, non la pagina letta in quell'istante (che sul device può essere già stata
    /// azzerata dal reset → 0). È la differenza chiave dai tentativi delle build 27/28.
    private var stickyReadingPosition = 0
    /// Dove il cursore di VoiceOver si è posato l'ultima volta, da quando è acceso; `nil` se si è appena acceso o spento.
    private var voiceOverCursor: Int?
    /// Un comando ha appena portato all'inizio, e il cursore ci sta arrivando.
    private var jumpedToTheBeginning = false

    /// Nello split, con VoiceOver acceso, l'altra metà ha portato questa a `index` (§ 11.4): è il suo punto da adesso, e chi spegne e
    /// riaccende VoiceOver lo ritrova. L'inizio solo se ce l'ha portata la persona.
    func followed(to index: Int, byThePerson: Bool) {
        guard index > 0 || byThePerson, !isProtectingReadingPosition else { return }
        if currentLayout == .continuous { stickyReadingPosition = index } else { stickyDoctrinePosition = index }
    }

    /// L'ancora della Dottrina inline, dove il punto non si salva: l'ultimo elemento visto da chi legge con gli occhi. Serve nello split, quando
    /// VoiceOver si accende (`showReadingPlace`).
    private var stickyDoctrinePosition = 0

    /// Il ripristino della posizione avviene una sola volta, alla prima comparsa.
    private var didRestorePosition = false

    /// Player dei segnali acustici (seam per i test). Cablato: `mode1`, riprodotto
    /// all'attivazione del Layout Lettura Continua (l'unico Layout reso oggi).
    private let signalPlayer: SignalPlaying

    /// Il segnale di attivazione del Layout suona una sola volta alla comparsa.
    private var didPlayModeSignal = false

    private static let interfaceBarHeight: CGFloat = 44

    // MARK: - Init

    /// Costruisce la reading view sul contenuto già elaborato. `sourceName` è conservato per usi
    /// futuri (referto, persistenza); il titolo del container d'interfaccia è fisso
    /// "Lettura Continua".
    init(
        content: PaginatedContent,
        sourceName: String = "",
        documentId: String = "",
        initialReadingPosition: Int = 0,
        onPositionChanged: ((Int) -> Void)? = nil,
        sourcePageCount: Int = 0,
        showOriginalPages: Bool = false,
        sourcePage: ((String) -> Int?)? = nil,
        doctrineContent: PaginatedContent? = nil,
        quickConsultTree: [QuickConsultNode]? = nil,
        embedded: Bool = false,
        signalPlayer: SignalPlaying = SignalPlayer.shared,
        anchorBox: ReaderAnchorBox? = nil
    ) {
        self.anchorBox = anchorBox
        self.content = content
        self.quickConsultTree = quickConsultTree
        self.documentTitle = sourceName
        self.documentId = documentId
        self.initialReadingPosition = initialReadingPosition
        self.continuousPosition = max(0, initialReadingPosition)
        self.onPositionChanged = onPositionChanged
        self.sourcePageCount = sourcePageCount
        self.showOriginalPages = showOriginalPages
        self.sourcePage = sourcePage
        self.doctrineContent = doctrineContent
        self.embedded = embedded
        self.signalPlayer = signalPlayer
        super.init(nibName: nil, bundle: nil)
        // La lettura che questa vista mostra è quella data qui: la sua etichetta si fissa ora (spazio dei riquadri da ritagliare).
        shownReadingProcessedAppBuild = libraryStore.document(id: documentId)?.processedAppBuild
    }

    /// Modalità EMBEDDED (§ 11): quando `true`, il VC è una METÀ dello split e NON gestisce da sé il
    /// sigillo del container radice, la modalità, il fuoco né il riaggancio VoiceOver — tutto ciò lo
    /// coordina il `SplitScreenViewController` padre sui 5-6 container globali. Rende, impagina,
    /// cambia layout, persiste posizione e coordina segnalibri/sottolineature come sempre. A `false`
    /// (default) il comportamento full-screen è INVARIATO byte-per-byte (rete B).
    private let embedded: Bool

    deinit {
        for token in [voiceOverObserver, willResignObserver, didBecomeActiveObserver] {
            if let token { NotificationCenter.default.removeObserver(token) }
        }
        for token in appearanceObservers { NotificationCenter.default.removeObserver(token) }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato: ContinuousReadingViewController è costruito in codice.")
    }

    // MARK: - Ciclo di vita

    override func viewDidLoad() {
        super.viewDidLoad()
        // Cambio chiaro/scuro di sistema (posizione «Segui il sistema»): ri-risolve la palette. Al posto di
        // `traitCollectionDidChange`, superato in iOS 17 (giro «manutenzione», 12 dicembre 2026): stesso tratto osservato,
        // stessa reazione.
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (controller: ContinuousReadingViewController, _: UITraitCollection) in
            controller.applyReadingAppearance(live: true)
        }
        buildAnchorIndexAsync()
        view.backgroundColor = .scaboPage
        embedContainers()
        wireContainers()
        // Dimensione del testo (Fase 0 accessibilità visiva): applica l'offset globale salvato PRIMA
        // del primo render, così la prima misura usa già la dimensione scelta (nessuno scatto d'avvio).
        readingView.setInitialTextSizeOffset(getStoredReadingTextSizeOffset(prefsStore))
        // Stile di lettura (accessibilità visiva): applica palette e spaziatura salvate PRIMA del
        // primo render (nessuna ri-misura d'avvio) e registra gli osservatori dei trait di sistema
        // per ri-risolverlo dal vivo (Aumenta contrasto / Scala di grigi).
        applyReadingAppearance(live: false)
        for name in readingAppearanceTraitNotifications {
            let token = NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) {
                [weak self] _ in self?.applyReadingAppearance(live: true)
            }
            appearanceObservers.append(token)
        }
        // Cure mirate (LAYER2 § 0-ter): i legami nota↔richiamo con le opzioni del registro, solo se l'impronta del libro c'è.
        readingView.noteJumpOptions = NoteJumpOptions.forFingerprint(libraryStore.document(id: documentId)?.sourceSha256)
        readingView.render(content)
        // I legami fra note e richiami del flusso di Lettura Continua, già calcolati dalla vista: la ricerca nel libro li
        // riusa per i confini dei richiami (calcolarli di nuovo costava fino a quasi mezzo secondo sul Mac, campo).
        continuousNoteLinks = readingView.noteLinks
        // Persistenza della posizione di lettura (§ 2.5): ogni cambio di fuoco aggiorna lo store e
        // l'indicatore di pagina in toolbar (§ 4.3, silenzioso: nessun annuncio, § 4.5).
        readingView.onReadingPositionChanged = { [weak self] index in
            guard let self else { return }
            // Durante una transizione di stato di VoiceOver, ogni cambio di fuoco è SOSPETTO: è il
            // reset automatico che rispedirebbe il fuoco a inizio file, e il suo salvataggio a 0
            // sovrascriverebbe la posizione reale (radice del bug). Lo si intercetta e contrasta,
            // senza mai persistere lo 0 spurio.
            if self.isProtectingReadingPosition {
                self.handleProtectedPositionUpdate(index)
                self.voiceOverCursor = index
                return
            }
            var isTheRealBeginning = false
            // La posizione si PERSISTE solo in Lettura Continua (l'indice di Dottrina Inline è di
            // un altro flusso e non deve corrompere il punto di lettura salvato, § 2.5).
            if self.currentLayout == .continuous {
                self.continuousPosition = index
                self.onPositionChanged?(index)
                // Ancora reale immune al reset: lo zero può essere VoiceOver che torna all'inizio da sé. È della persona quando il suo cursore
                // era sul secondo elemento, un passo indietro (28 dicembre 2026), o con un comando (`onJumpToTheBeginning`): prima non contava
                // mai, e un'interruzione arrivata sul primo elemento riportava al punto di quella prima. Il cursore, non il punto di lettura:
                // chi col dito era già lontano, o accende VoiceOver adesso, un cursore sul secondo elemento non l'aveva.
                let anchor = self.stickyReadingPosition
                isTheRealBeginning = index == 0 && ((self.jumpedToTheBeginning && anchor == 0) || (self.voiceOverCursor == 1 && anchor == 1))
                if index > 0 || isTheRealBeginning { self.stickyReadingPosition = index }
            }
            if index > 0 { self.jumpedToTheBeginning = false }
            self.voiceOverCursor = index
            self.updatePageIndicator()
            // Split embedded (§ 11): notifica il padre PER SINCRONIZZARE la metà che segue, DOPO che
            // questa metà ha aggiornato la propria posizione/ancora/persistenza. Comporre il lettore
            // dentro lo split non disattiva più il tracciamento della metà (§ 11.9: la posizione di
            // ciascun documento è persistente). `nil` a schermo intero → nessun effetto.
            self.onEmbeddedReadingPositionChanged?(index, isTheRealBeginning)
            // La guida (decisione 47) conta i passi nel testo; quando la guida non è in corso nessuno ascolta.
            NotificationCenter.default.post(name: GuideAppEvents.readerFocusMoved, object: self, userInfo: ["indice": index])
        }
        readingView.onJumpToTheBeginning = { [weak self] in
            guard let self, self.currentLayout == .continuous, !self.isProtectingReadingPosition else { return }
            self.stickyReadingPosition = 0
            self.jumpedToTheBeginning = true
        }
        // Paging guidato dall'utente (anche a VoiceOver spento): tiene aggiornata l'ancora reale.
        readingView.onUserScroll = { [weak self] index in
            guard let self else { return }
            // L'indicatore segue anche lo SCORRIMENTO, non solo il fuoco di VoiceOver: a VoiceOver
            // spento non c'è alcun cambio di fuoco, e il contatore restava congelato sulla pagina
            // d'apertura per tutta la lettura.
            self.updatePageIndicator()
            NotificationCenter.default.post(name: GuideAppEvents.readerUserScrolled, object: self)
            guard !self.isProtectingReadingPosition, index > 0 else { return }
            if self.currentLayout == .continuous { self.stickyReadingPosition = index } else { self.stickyDoctrinePosition = index }
        }
        // Chi legge con gli occhi non ha un fuoco: la posizione da ricordare (§ 2.5) è dove si ferma, o dove salta. Prima si ricordava
        // solo il fuoco, e il suo libro si riapriva all'inizio (giro «verifiche e rifiniture», 22 dicembre 2026). Con VoiceOver acceso
        // la posizione è quella del suo cursore, e questo avviso non arriva.
        readingView.onReadingPointReached = { [weak self] index, byThePerson in
            guard let self else { return }
            self.updatePageIndicator()
            guard !self.isProtectingReadingPosition else { return }
            if self.currentLayout == .continuous {
                self.continuousPosition = index
                // Lo zero solo se ci è arrivata la persona: può essere VoiceOver che, riaccendendosi, riporta il testo all'inizio prima di
                // dirlo all'app. Prima non contava mai, e chi tornava all'inizio col dito e poi accendeva VoiceOver ripartiva da lontano.
                if index > 0 || byThePerson { self.stickyReadingPosition = index }
                self.onPositionChanged?(index)
            } else if index > 0 || byThePerson {
                self.stickyDoctrinePosition = index
            }
            self.onEmbeddedReadingPositionChanged?(index, byThePerson)   // nello split, la metà collegata segue (§ 11.4)
        }
        // Ricalcolo dell'impaginazione visiva (rotazione, Dynamic Type) → aggiorna il totale pagine.
        readingView.onPaginationChanged = { [weak self] in self?.updatePageIndicator() }
        // Selettore di Layout (§ 3.4): Dottrina Inline disponibile solo se il documento ha note
        // (§ 10.3). Default Lettura Continua.
        configureLayoutSelector()
        // Segnalibri e tag (§ 5): azioni personalizzate sugli elementi + pulsante Segnalibri in
        // toolbar. Attivi solo per un documento reale (id non vuoto).
        setUpBookmarks()
        // Pulsanti dimensione del testo (Fase 0): sempre disponibili in lettura (indipendenti dalla
        // libreria), cablati alla leva live della reading view.
        setUpTextSize()
        // Ricerca nel libro (§ 13.3): pulsante in barra, da ogni Layout; rotore e tasti dopo una ricerca.
        setUpSearch()
        // Posizione di lettura ricordata: la si preimposta come ultima posizione (senza spostare
        // ancora il fuoco) così il rientro nel testo e il ripristino alla comparsa vi puntano.
        // Una metà dello split comincia già da lì: VoiceOver si posa da sé sul primo elemento che trova, già mentre lo split compare. Prima
        // trovava l'inizio del libro, che si salvava al posto del punto vero (giro «manutenzione: i sei difetti e il nome», 23 dicembre 2026).
        if embedded { readingView.startReading(atIndex: initialReadingPosition) }
        else { readingView.presetReadingPosition(toIndex: initialReadingPosition) }
        stickyReadingPosition = max(0, initialReadingPosition)
        // Riaggancio di VoiceOver in lettura (§ 2.5, caso distinto dalla riapertura del documento):
        // quando VoiceOver si riattiva mentre questa schermata è in primo piano, il fuoco non deve
        // cadere sul primo elemento del file. Si osserva il cambio di stato e si riporta il fuoco
        // dove l'utente era (ritorno diretto al segmento). Vedi `voiceOverStatusChanged`.
        // Embedded (§ 11): il riaggancio VoiceOver lo coordina il padre split (l'ancora al tasto
        // Indietro della singola metà ruberebbe il fuoco all'altra); non osservare qui.
        if !embedded {
            voiceOverObserver = NotificationCenter.default.addObserver(
                forName: UIAccessibility.voiceOverStatusDidChangeNotification,
                object: nil, queue: .main
            ) { [weak self] _ in self?.voiceOverStatusChanged() }
            // Bug 1: ripristino dopo interruzione di sistema. Fotografa la posizione alla sospensione
            // e la ripropone alla ripresa (il reset di VoiceOver avviene nel mezzo). Solo full-screen.
            willResignObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.willResignActiveNotification, object: nil, queue: .main
            ) { [weak self] _ in self?.snapshotPositionForInterruption() }
            didBecomeActiveObserver = NotificationCenter.default.addObserver(
                forName: UIApplication.didBecomeActiveNotification, object: nil, queue: .main
            ) { [weak self] _ in self?.restoreAfterInterruption() }
        }
        // Si entra leggendo: il testo è il container attivo (modale). Nessun fuoco forzato qui:
        // alla comparsa VoiceOver si posa sul primo elemento (o sulla posizione ripristinata).
        activateTextContainer(restoreFocus: false)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Ricerca nel libro: una ricerca fatta mentre la finestra copriva il lettore entra ora nella lettura.
        if searchApplyPending {
            searchApplyPending = false
            applySearchToReadingView()
        }
        // Alla comparsa, la prima e quelle dopo una schermata che copriva tutto, ri-risolve e riapplica
        // lo stile di lettura dal vivo (posizione conservata; ri-misura solo se la geometria è cambiata,
        // altrimenti solo colore). Di diverso può esserci solo lo stato del sistema: dal libro non si
        // arriva alle Impostazioni dell'app.
        applyReadingAppearance(live: true)
        // Comandi da tastiera (WCAG 2.1.1): il controller diventa first responder così i suoi
        // `keyCommands` sono attivi (anche al rientro da un push). Full-screen soltanto: nello split
        // il first responder unico lo coordina il padre. Non ridefinisce nessun gesto VoiceOver.
        if !embedded { becomeFirstResponder() }
    }

    /// Risolve lo stile di lettura dai valori memorizzati + i trait correnti e lo applica alla reading
    /// view (e ai colori di cornice), instradandolo sul percorso giusto. `live`: dopo l'apertura
    /// (ri-misura con posizione conservata se serve); iniziale: senza ri-misura (il primo render misura).
    private func applyReadingAppearance(live: Bool) {
        let style = ReadingAppearance.style(prefs: prefsStore, traitCollection: traitCollection)
        if live {
            readingView.applyReadingStyle(style)
        } else {
            readingView.setInitialReadingStyle(style)
        }
        let bg = UIColor.fromHex(style.colors.background, fallback: .systemBackground)
        view.backgroundColor = bg
        interfaceBar.backgroundColor = bg
    }

    // MARK: - Comandi da tastiera (WCAG 2.1.1) — alternative NON-gestuali, si AGGIUNGONO allo swipe

    override var canBecomeFirstResponder: Bool { true }

    override var keyCommands: [UIKeyCommand]? {
        // Con la finestra «Strumenti elemento» aperta da tastiera il lettore tiene solo Esc, che la chiude come «Annulla».
        // Subito dopo ⌘E la finestra non ha ancora i tasti: un Esc dato in quel momento arrivava al lettore come «Indietro»
        // e chiudeva la lettura (campo, iPad iOS 26.5, 2 corse su 3; giro «accessibilità e completamento», dopo la
        // revisione). Quando la finestra ha i tasti, Esc lo prende lei: l'esito è lo stesso.
        if let tools = keyboardTools, presentedViewController === tools {
            let cancel = UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(kbCancelTools))
            cancel.wantsPriorityOverSystemBehavior = true
            return [cancel]
        }
        // Con la finestra «Cerca nel libro» aperta il lettore tiene solo Esc, che la chiude come «Annulla». Dopo «Cerca» il
        // campo lascia la tastiera e il destinatario dei tasti torna il lettore, sotto la finestra: Esc vi arrivava come
        // «Indietro» e chiudeva la lettura (campo: test d'interfaccia e registro dell'app, iPad iOS 27; giro «ricerca nel
        // libro», 2026-10-19).
        if let search = searchWindow, presentedViewController != nil, presentedViewController === search.navigationController {
            let cancel = UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(kbCancelSearch))
            cancel.wantsPriorityOverSystemBehavior = true
            return [cancel]
        }
        // Con un'altra schermata sopra (Segnalibri, sottolineature, …) nessun comando del lettore, come nello split: Esc non
        // chiude più la lettura nascosta sotto una finestra (stesso difetto, trovato nello stesso giro).
        guard presentedViewController == nil else { return [] }
        // Il nome di ogni comando è mostrato nell'HUD tenendo premuto ⌘; i tasti alternativi vi sono nascosti.
        return KeyboardCommandsCatalog.reading.flatMap { spec in
            Self.selector(forCommandId: spec.id).map { spec.makeKeyCommands(action: $0) } ?? []
        }
    }

    /// La finestra «Strumenti elemento» aperta da tastiera (⌘E), finché è aperta.
    private weak var keyboardTools: UIAlertController?

    /// La finestra «Cerca nel libro», finché è aperta.
    private weak var searchWindow: BookSearchViewController?

    /// Esc con la finestra della ricerca aperta (quando il destinatario dei tasti è rimasto il lettore): come «Annulla».
    @objc private func kbCancelSearch() {
        searchWindow?.cancelFromKeyboard()
    }

    /// Esc con la finestra degli strumenti aperta da tastiera: la chiude, come «Annulla».
    @objc private func kbCancelTools() {
        guard let tools = keyboardTools, presentedViewController === tools else { return }
        tools.dismiss(animated: Motion.animated())
    }

    /// L'azione di ogni comando del catalogo: UNA tabella sola, per i tasti del lettore e per i comandi che lo split inoltra
    /// alla metà che comanda (`performKeyboardCommand`). Un id senza azione non dà nessun tasto (prima ricadeva su
    /// «Indietro»); `KeyboardAndLanguageTests` controlla che ogni id del catalogo ne abbia una.
    private static func selector(forCommandId id: String) -> Selector? {
        switch id {
        case "scrollForward": return #selector(kbScrollForward)
        case "scrollBack": return #selector(kbScrollBack)
        case "nextHeading": return #selector(kbNextHeading)
        case "prevHeading": return #selector(kbPrevHeading)
        case "textLarger": return #selector(kbTextLarger)
        case "textSmaller": return #selector(kbTextSmaller)
        case "bookmark": return #selector(kbToggleBookmark)
        case "elementTools": return #selector(kbElementTools)
        case "noteJump": return #selector(kbNoteJump)
        case "search": return #selector(kbSearch)
        case "nextResult": return #selector(kbNextResult)
        case "prevResult": return #selector(kbPrevResult)
        case "back": return #selector(kbBack)
        default: return nil
        }
    }

    /// Vero se il comando `id` del catalogo ha un'azione nel lettore (per i test).
    static func hasKeyboardAction(forCommandId id: String) -> Bool { selector(forCommandId: id) != nil }

    /// Esegue il comando da tastiera `id` del catalogo, con la stessa tabella dei tasti. Lo split screen (§ 11) lo inoltra
    /// alla metà che comanda: nello split il primo destinatario dei tasti è lo split, non la metà (giro «accessibilità e
    /// completamento», 2026-10-18).
    func performKeyboardCommand(id: String) {
        guard let action = Self.selector(forCommandId: id) else { return }
        perform(action)
    }

    /// Salto fra nota e richiamo da tastiera (⌘J): lo stesso delle azioni VoiceOver sull'elemento in lettura. Dove non
    /// c'è nulla da raggiungere lo dice (a voce, con VoiceOver), senza muovere la lettura.
    @objc private func kbNoteJump() {
        guard currentLayout != .quick, readingView.jumpBetweenNoteAndCall() else {
            UIAccessibility.post(notification: .announcement, argument: ReadingSpeech.noNoteOrCallToReach)
            return
        }
    }

    @objc private func kbSearch() { openSearch() }
    @objc private func kbNextResult() { goToAdjacentSearchResult(forward: true) }
    @objc private func kbPrevResult() { goToAdjacentSearchResult(forward: false) }

    @objc private func kbScrollForward() { readingView.scrollByViewport(forward: true) }
    @objc private func kbScrollBack() { readingView.scrollByViewport(forward: false) }
    @objc private func kbNextHeading() { readingView.goToAdjacentHeading(forward: true) }
    @objc private func kbPrevHeading() { readingView.goToAdjacentHeading(forward: false) }
    @objc private func kbTextLarger() { stepTextSize(by: +1) }
    @objc private func kbTextSmaller() { stepTextSize(by: -1) }
    @objc private func kbBack() { onBack?() }

    /// Segnalibro sull'elemento in lettura da tastiera (equivalente dell'azione VoiceOver/long-press).
    @objc private func kbToggleBookmark() {
        let index = readingView.currentOrTopIndex
        guard let id = readingView.segmentId(atIndex: index),
              let text = readingView.segmentText(atIndex: index) else { return }
        if let existing = existingBookmark(forSegmentId: id) {
            removeBookmark(existing)
        } else {
            addBookmark(segmentId: id, orderIndex: index, segmentText: text)
        }
    }

    /// Menu strumenti (segnalibro + sottolineatura) sull'elemento in lettura, da tastiera. È una finestra di dialogo e non
    /// un menù a comparsa: sull'iPad il menù a comparsa (popover) non si chiudeva con Esc e chi usa solo la tastiera restava
    /// chiuso dentro (WCAG 2.1.2; giro «accessibilità e completamento», 2026-10-18, tastiera del simulatore); nella
    /// finestra di dialogo Esc è «Annulla». Dal tocco lungo il menù resta quello di prima.
    @objc private func kbElementTools() {
        let index = readingView.currentOrTopIndex
        guard let id = readingView.segmentId(atIndex: index), let text = readingView.segmentText(atIndex: index) else { return }
        presentElementMenu(segmentId: id, orderIndex: index, segmentText: text, sourcePoint: view.center, fromKeyboard: true)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        if !embedded { DecorationsCover.readingDidAppear() }   // la memoria dei disegni delle altre schermate torna alla lettura
        // Attivazione del Layout Lettura Continua: suona il segnale `mode1` una volta sola,
        // alla comparsa effettiva (dopo l'apertura automatica dal flusso di import). Si
        // mischia col parlato VoiceOver d'ingresso senza sopprimerlo (sessione `.mixWithOthers`).
        guard !didPlayModeSignal else { return }
        didPlayModeSignal = true
        // Embedded (§ 11): niente segnale di Layout per metà (due metà = doppio suono) né fuoco (lo posa il padre split, sulla metà attiva);
        // al suo punto la metà c'è già (`startReading`). L'indicatore di pagina sì.
        if !embedded {
            signalPlayer.play(.mode1)
            restoreReadingPositionIfNeeded()
            openPendingLibrarySearchIfAny()
        }
        updatePageIndicator()
    }

    /// Il libro si chiude, o una schermata lo copre, e il testo può correre ancora.
    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        readingView.settleReadingPoint()
    }

    // MARK: - Selettore di Layout (§ 3.4 / § 10)

    /// (Ri)configura il selettore della toolbar con il layout corrente e la disponibilità di
    /// Dottrina Inline, instradando la scelta a `switchLayout`.
    private func configureLayoutSelector() {
        interfaceBar.configureLayoutSelector(
            current: currentLayout,
            doctrineAvailable: doctrineContent != nil,
            quickAvailable: quickConsultTree != nil
        ) { [weak self] layout in self?.switchLayout(to: layout) }
    }

    /// Cambia il layout reso. Lettura Continua ⇄ Dottrina Inline: ridisegna il flusso scelto,
    /// riconfigura il selettore, suona il segnale di attivazione del Layout (asset esistenti
    /// `mode-1`/`mode-3`, § AudioSignals — nessun audio nuovo), e posiziona il fuoco. La POSIZIONE
    /// di lettura ricordata in Lettura Continua è preservata e ripristinata al ritorno; entrando in
    /// Dottrina Inline il fuoco parte dal primo elemento (mappatura cross-layout = rinvio).
    private func switchLayout(to layout: LayoutId) {
        guard layout != currentLayout else { return }
        // Consultazione Rapida (§ 8): è una VISTA AD ALBERO distinta, non un flusso piatto. Mostra
        // il container-albero al posto del testo; gli altri due Layout restano sul flusso continuo.
        if layout == .quick {
            guard let roots = quickConsultTree else { return }  // disabilitato: nessuna gerarchia
            currentLayout = .quick
            showQuickConsult(roots)
            configureLayoutSelector()
            signalPlayer.play(.mode1)
            return
        }
        let target: PaginatedContent
        switch layout {
        case .doctrine:
            guard let doctrine = doctrineContent else { return }  // disabilitato: nessuna nota
            target = doctrine
        case .continuous, .quick:
            target = content
        }
        let comingFromQuick = currentLayout == .quick
        currentLayout = layout
        stickyDoctrinePosition = 0   // la Dottrina inline comincia sempre dall'inizio
        if comingFromQuick { hideQuickConsult() }
        readingView.render(target)
        view.layoutIfNeeded()
        configureLayoutSelector()
        interfaceBar.setQuickControls(visible: false, canNavigate: false)
        signalPlayer.play(layout == .doctrine ? .mode3 : .mode1)
        // Messaggio di stato (WCAG 4.1.3): il cambio di Layout era confermato dal solo earcon; ora è
        // annunciato anche a voce (per chi non sente / display braille), senza rubare il fuoco.
        let layoutName = (layout == .doctrine) ? "Dottrina inline" : "Lettura continua"
        UIAccessibility.post(notification: .announcement, argument: "Layout: \(layoutName)")
        let focusIndex = (layout == .continuous) ? continuousPosition : 0
        if layout == .continuous {
            readingView.presetReadingPosition(toIndex: continuousPosition)
        }
        // Ricerca nel libro (§ 13.3): le fermate sono indici di Lettura Continua; in Dottrina Inline la vista non le ha.
        applySearchToReadingView()
        activateTextContainer(restoreFocus: false)
        // Embedded (§ 11): il fuoco lo governa il padre split (fuoco unico sui 6 container); non
        // rubarlo qui al cambio Layout della singola metà. Ripristino per INDICE (celle riciclanti):
        // `goToElement` scrolla e materializza la cella prima di posarvi il fuoco. Senza VoiceOver non c'è fuoco: si scorre soltanto,
        // anche nella metà, e il numero di pagina (che con VoiceOver aggiorna il fuoco) si aggiorna qui.
        if !embedded || !VoiceOver.isRunning {
            readingView.goToElement(atIndex: focusIndex, focus: true, moved: false)
        }
        if !VoiceOver.isRunning { updatePageIndicator() }
    }

    // MARK: - Consultazione Rapida (§ 8): vista ad albero collassabile

    /// Mostra il container-albero: lo crea pigramente, lo rende attivo (sigillo strutturale →
    /// lo swipe resta nell'albero), mostra i controlli §8.5 in toolbar, posa il fuoco sulla prima
    /// voce. § 8.7: da Lettura Continua a Rapida si ripristina l'ultimo stato dell'albero.
    private func showQuickConsult(_ roots: [QuickConsultNode]) {
        let tree = quickConsultView ?? makeQuickConsultView(roots)
        readingView.isHidden = true
        tree.isHidden = false
        view.layoutIfNeeded()
        view.accessibilityElements = [tree] + guideExtraRootElements
        readingView.accessibilityViewIsModal = false
        tree.accessibilityViewIsModal = true
        interfaceBar.setQuickControls(visible: true, canNavigate: tree.canNavigateExpandedLeaves)
        UIAccessibility.post(notification: .screenChanged, argument: tree.firstRowElement ?? tree)
        setGuideActiveContainer("other")
    }

    /// Nasconde il container-albero e torna al container del testo (al passaggio a un altro Layout).
    private func hideQuickConsult() {
        quickConsultView?.isHidden = true
        quickConsultView?.accessibilityViewIsModal = false
        readingView.isHidden = false
    }

    /// Crea la vista ad albero, la inserisce nella gerarchia (sovrapposta al testo), e ne cabla
    /// la persistenza dello stato e l'escape verso l'interfaccia.
    private func makeQuickConsultView(_ roots: [QuickConsultNode]) -> QuickConsultView {
        let tree = QuickConsultView(roots: roots, nodeText: quickNodeText,
                                    documentTitle: documentTitle, expanded: quickExpandedState,
                                    visual: buildQuickVisualItems())
        tree.bookLanguage = readingView.contentLanguage
        tree.onExtractVisual = { [weak self, weak tree] item, rect in
            guard let self, let tree else { return }
            self.extractVisualResource(item.payload, sourceView: tree, sourceRect: rect)
        }
        tree.onReadVisual = { [weak self] item, restore in
            guard let self else { return }
            VisualResourceReaderViewController.present(from: self, payload: item.payload, heading: item.label,
                                                       language: self.readingView.contentLanguage, cells: self.cellsProvider(for: item.payload),
                                                       onClose: restore)
        }
        tree.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tree)
        NSLayoutConstraint.activate([
            tree.topAnchor.constraint(equalTo: interfaceBar.bottomAnchor),
            tree.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tree.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tree.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        tree.onEscape = { [weak self] in self?.activateInterfaceContainer() }
        tree.onExpansionChanged = { [weak self] expanded in
            guard let self else { return }
            self.quickExpandedState = expanded
            self.saveQuickExpandedState(expanded)
            // Le frecce §8.5 sono attive solo con ≥ 2 foglie espanse.
            self.interfaceBar.setQuickControls(
                visible: true, canNavigate: self.quickConsultView?.canNavigateExpandedLeaves ?? false)
        }
        quickConsultView = tree
        return tree
    }

    /// Dove la Consultazione Rapida mostra le risorse visive del flusso di Lettura Continua (`QuickVisualPlacement`):
    /// nella stessa unità e nello stesso punto del flusso.
    private func buildQuickVisualItems() -> QuickVisualPlacement {
        QuickVisualPlacement.build(segments: content.pages.flatMap { $0.segments }, tree: quickConsultTree ?? [])
    }

    /// Costruisce la mappa id-nodo → testo dal flusso di Lettura Continua (i segmenti portano l'id
    /// del nodo, eventualmente granularizzato `id#k`): per il contenuto delle foglie nell'albero. Gli elementi
    /// «risorsa visiva» non ci entrano: la Consultazione Rapida li mostra come righe a sé (`buildQuickVisualItems`).
    private func buildQuickNodeText() -> [String: String] {
        var map: [String: String] = [:]
        for page in content.pages {
            for seg in page.segments where seg.visualResource == nil {
                let base = seg.id.split(separator: "#", maxSplits: 1,
                                        omittingEmptySubsequences: false).first.map(String.init) ?? seg.id
                if let existing = map[base] { map[base] = existing + " " + seg.text }
                else { map[base] = seg.text }
            }
        }
        return map
    }

    private func quickExpandedDefaultsKey() -> String { "scabo.quickExpanded.\(documentId)" }

    private func loadQuickExpandedState() -> Set<String> {
        guard !documentId.isEmpty,
              let saved = UserDefaults.standard.array(forKey: quickExpandedDefaultsKey()) as? [String]
        else { return [] }
        return Set(saved)
    }

    private func saveQuickExpandedState(_ expanded: Set<String>) {
        guard !documentId.isEmpty else { return }
        UserDefaults.standard.set(Array(expanded), forKey: quickExpandedDefaultsKey())
    }

    // MARK: - Riaggancio di VoiceOver in lettura (ANCORA al tasto Indietro, definitiva)

    /// VoiceOver è stato attivato/disattivato. Alla RIATTIVAZIONE, mentre la reading view è in primo
    /// piano, VoiceOver — ricostruendo l'albero di accessibilità — atterrerebbe sul PRIMO elemento
    /// del container del testo (il primo segmento del file), facendo perdere il segno.
    ///
    /// Alla RIACCENSIONE di VoiceOver (interruttore o triplo click), VoiceOver ricostruisce l'albero
    /// e sposta il fuoco al PRIMO elemento del testo. Quel fuoco emette `onReadingPositionChanged(0)`
    /// che, se non intercettato, SOVRASCRIVE la posizione reale con 0 (in memoria e nello store):
    /// poi ogni ripristino leggerebbe 0. La correzione è la PROTEZIONE della posizione durante la
    /// transizione (vedi `beginReadingPositionProtection`): si congela la posizione reale, si sopprime
    /// il salvataggio dello 0 spurio e si contrasta il reset in modo EVENT-HOOKED (non a cronometro).
    @objc private func voiceOverStatusChanged() {
        voiceOverCursor = nil
        jumpedToTheBeginning = false
        guard isViewLoaded, view.window != nil, VoiceOver.isRunning else { return }
        // DIAGNOSI: sul device la pagina letta ORA può essere già 0 (reset avvenuto prima della
        // notifica); l'ancora reale `sticky` invece regge. Si ripristina QUEST'ULTIMA.
        flog("VO reactivation | live currentVisualPage=\(self.readingView.currentVisualPage) "
             + "liveIndex=\(self.readingView.currentReadingElementIndex.map(String.init) ?? "nil") "
             + "STICKY=\(self.stickyReadingPosition)")
        beginReadingPositionProtection(target: stickyReadingPosition)
    }

    // MARK: - Protezione/ripristino della posizione durante transizioni (bug VoiceOver on/off + interruzioni)

    /// Apre una finestra di PROTEZIONE della posizione `target` (§ 2.5). Durante la finestra ogni
    /// `onReadingPositionChanged` con indice ≠ target è il reset automatico di VoiceOver: non viene
    /// mai persistito e viene contrastato ri-portando alla `target`. La difesa è EVENT-HOOKED — agisce
    /// a ogni evento sbagliato per tutta la durata — quindi robusta alla corsa: non dipende dal
    /// beccare un singolo istante come il vecchio ritardo fisso 0,4/0,5 s. Il timer di chiusura è solo
    /// un TETTO di sicurezza, ampio rispetto alla latenza del reset (che è di poche centinaia di ms);
    /// la finestra si chiude comunque prima non appena il reset è stato visto e contrastato.
    private static let voiceOverProtectionWindow: TimeInterval = 1.5
    private func beginReadingPositionProtection(target: Int) {
        guard currentLayout == .continuous, target > 0 else {
            flog("protection SKIPPED (target=\(target) layout=\(String(describing: self.currentLayout)))")
            return
        }
        flog("protection BEGIN target=\(target)")
        voiceOverRestoreTarget = target
        protectionSawReset = false
        isProtectingReadingPosition = true
        protectionGeneration &+= 1
        let generation = protectionGeneration
        // Ripristino immediato (scroll VoiceOver-indipendente + fuoco); la difesa vera è quella
        // event-hooked in `handleProtectedPositionUpdate`.
        readingView.goToElement(atIndex: target, focus: true)
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.voiceOverProtectionWindow) { [weak self] in
            guard let self, self.protectionGeneration == generation else { return }
            self.endReadingPositionProtection()
        }
    }

    /// Un cambio di fuoco durante la finestra di protezione: se è la `target` (la nostra
    /// ri-affermazione è atterrata) si persiste la posizione REALE; altrimenti è il reset di
    /// VoiceOver → NON si persiste lo 0 spurio e si ri-porta il fuoco alla `target`.
    private func handleProtectedPositionUpdate(_ index: Int) {
        flog("protected update index=\(index) target=\(self.voiceOverRestoreTarget)")
        updatePageIndicator()
        if index == voiceOverRestoreTarget {
            if currentLayout == .continuous {
                continuousPosition = index
                onPositionChanged?(index)
            }
            if protectionSawReset { endReadingPositionProtection() }
        } else {
            protectionSawReset = true
            readingView.goToElement(atIndex: voiceOverRestoreTarget, focus: true)
        }
    }

    private func endReadingPositionProtection() {
        guard isProtectingReadingPosition else { return }
        isProtectingReadingPosition = false
        // Alla chiusura, garantisci che la posizione reale sia quella persistita (se il reset l'aveva
        // soppressa nel mezzo, qui si riscrive quella giusta).
        if currentLayout == .continuous, let idx = readingView.currentReadingElementIndex,
           idx == voiceOverRestoreTarget {
            continuousPosition = idx
            onPositionChanged?(idx)
        }
    }

    // MARK: - Ripristino dopo interruzione di sistema

    /// Fotografa la posizione di lettura corrente PRIMA di un'interruzione (`willResignActive`): quando
    /// l'interruzione si chiude, VoiceOver ha già rispedito il fuoco a inizio file. Solo in Lettura
    /// Continua (l'unica posizione persistita, § 2.5).
    private func snapshotPositionForInterruption() {
        guard currentLayout == .continuous, view.window != nil else { return }
        // Senza VoiceOver il punto è quello che si vede, anche all'inizio del libro e anche se il testo corre ancora: si salva subito,
        // perché il sistema può chiudere l'app mentre non la si usa.
        guard VoiceOver.isRunning else {
            readingView.settleReadingPoint()
            positionBeforeInterruption = readingView.elementToReturnTo
            return
        }
        // L'ancora reale (immune ai reset) è la fonte più affidabile; ripiega sull'indice a fuoco. Si fotografa anche l'inizio: altrimenti restava
        // il punto dell'interruzione prima, e il ritorno portava là.
        positionBeforeInterruption = stickyReadingPosition > 0 ? stickyReadingPosition : (readingView.currentReadingElementIndex ?? 0)
    }

    /// Al ritorno in primo piano (`didBecomeActive`) ripristina la posizione fotografata, con la
    /// STESSA protezione event-hooked della riaccensione di VoiceOver (così un reset tardivo del fuoco
    /// non ri-sovrascrive 0 dopo il ripristino).
    private func restoreAfterInterruption() {
        guard isViewLoaded, view.window != nil, currentLayout == .continuous else { return }
        guard let index = positionBeforeInterruption, index > 0, readingView.mustReturn(toElement: index) else { return }
        // La protezione serve contro il fuoco di VoiceOver: senza, terrebbe fermi per un secondo e mezzo i salvataggi di chi scorre.
        guard VoiceOver.isRunning else { return readingView.goToElement(atIndex: index, focus: false) }
        beginReadingPositionProtection(target: index)
    }

    // MARK: - Indicatore di pagina (§ 4.3)

    /// Ricalcola e applica l'indicatore di pagina nella barra: la pagina del file originale, quando
    /// l'interruttore è acceso e il dato c'è (§ 4.2/§ 4.3). Silenzioso: aggiorna solo il valore,
    /// nessun annuncio (§ 4.5).
    private func updatePageIndicator() {
        // Opzione A (verticale): niente più "pagina di visualizzazione" sintetica orizzontale; il
        // senso di pagina è la pagina REALE del PDF (indicatore singolo + stacchi visivi nel flusso).
        // L'elemento di riferimento è quello che ORIENTA ora: il segmento a fuoco con VoiceOver, il
        // primo visibile senza. Mai una stima proporzionale sullo scroll.
        let index = readingView.orientationElementIndex ?? max(0, initialReadingPosition)
        var originalCurrent: Int? = nil
        if showOriginalPages, sourcePageCount > 0,
           let segId = readingView.segmentId(atIndex: index),
           let page = sourcePage?(segId) {
            originalCurrent = page
        }
        interfaceBar.setPageIndicator(
            visualizationCurrent: 0,
            visualizationTotal: 0,
            originalCurrent: originalCurrent,
            originalTotal: sourcePageCount,
            showOriginal: originalCurrent != nil)
    }

    /// Ripristina il fuoco VoiceOver all'elemento della posizione di lettura ricordata (§ 2.5),
    /// una sola volta alla prima comparsa. Solo se la posizione non è l'inizio (per l'inizio si
    /// lascia il comportamento naturale: VoiceOver si posa sul primo elemento). Il layout è già
    /// avvenuto (viewDidAppear), quindi lo scroll porta la pagina in vista.
    /// Nello split (§ 11) senza fuoco: lo posa il padre, che lo chiede un attimo prima.
    func restoreReadingPositionIfNeeded() {
        guard !didRestorePosition else { return }
        didRestorePosition = true
        guard initialReadingPosition > 0 else { return }
        // Meccanismo sano: SCROLL visivo (onora la posizione ANCHE a VoiceOver spento — prima con il
        // solo `screenChanged` la riapertura senza VoiceOver restava a inizio file) + fuoco VoiceOver.
        readingView.goToElement(atIndex: initialReadingPosition, focus: !embedded, moved: false)
    }

    /// Porta sullo schermo il punto di lettura, se non c'è già, col suo numero di pagina: lo chiede lo split quando VoiceOver si accende o si
    /// spegne. Il punto è l'ultimo salto; se da lì si è scorso, quando si spegne è quello salvato, perché con VoiceOver acceso la metà può
    /// essere scivolata. Quando si accende è l'ultimo elemento visto, in ogni Layout e anche se il testo corre ancora, e il cursore parte da
    /// lì. Lo zero sullo schermo non conta: accendendosi, VoiceOver può aver già riportato all'inizio il testo e il fuoco, prima di dirlo
    /// all'app. Quello di chi è tornato all'inizio col dito sì, ed è nell'ancora.
    func showReadingPlace() {
        var place = readingView.placeOfLastJump
        if VoiceOver.isRunning {
            if (place ?? 0) == 0 { place = currentLayout == .continuous ? stickyReadingPosition : stickyDoctrinePosition }
        } else if place == nil, currentLayout == .continuous {
            place = continuousPosition
        }
        if let place, readingView.mustReturn(toElement: place) {
            readingView.goToElement(atIndex: place, focus: false, moved: false)
        }
        updatePageIndicator()
    }

    private func embedContainers() {
        interfaceBar.translatesAutoresizingMaskIntoConstraints = false
        readingView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(interfaceBar)
        view.addSubview(readingView)

        NSLayoutConstraint.activate([
            interfaceBar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            interfaceBar.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            interfaceBar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            // Un minimo, non un'altezza fissa: la barra va su due righe quando non ci sta in una (giro del 2026-10-16).
            interfaceBar.heightAnchor.constraint(greaterThanOrEqualToConstant: Self.interfaceBarHeight),

            readingView.topAnchor.constraint(equalTo: interfaceBar.bottomAnchor),
            readingView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            readingView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            readingView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])

        // La radice espone nel suo `accessibilityElements` SOLO il container ATTIVO: è il sigillo
        // strutturale (vedi nota di testata). Quale dei due sia esposto lo decidono le `activate…`,
        // chiamate da `viewDidLoad` (testo attivo all'ingresso). Qui NON si fissa l'array: lo fissa
        // `activateTextContainer(restoreFocus:)` subito dopo, evitando uno stato in cui entrambi i
        // container sarebbero transitoriamente concatenati.
    }

    private func wireContainers() {
        interfaceBar.onBack = { [weak self] in self?.onBack?() }
        // Scrub a due dita (escape): UNICA via di passaggio fra container nello scenario blindato.
        // Commuta quale container è modale, in entrambe le direzioni.
        readingView.onEscape = { [weak self] in self?.activateInterfaceContainer() }
        // Stacchi visivi di pagina (Opzione A): la view pesca la pagina del file originale per
        // id-segmento dalla stessa `sourcePage` dell'indicatore. `nil` → nessuno stacco.
        readingView.pageProvider = sourcePage
        // Dall'interfaccia si rientra nel container ATTIVO: testo, oppure albero in Rapida.
        interfaceBar.onEscape = { [weak self] in
            guard let self else { return }
            if self.currentLayout == .quick, let tree = self.quickConsultView {
                self.view.accessibilityElements = [tree] + self.guideExtraRootElements
                self.interfaceBar.accessibilityViewIsModal = false
                tree.accessibilityViewIsModal = true
                self.setGuideActiveContainer("other")
                UIAccessibility.post(notification: .screenChanged, argument: tree.firstRowElement ?? tree)
            } else {
                self.activateTextContainer(restoreFocus: true)
            }
        }
        // Controlli §8.5 della Consultazione Rapida.
        interfaceBar.onResetStructure = { [weak self] in self?.confirmResetStructure() }
        interfaceBar.onPrevExpanded = { [weak self] in self?.quickConsultView?.navigateExpandedLeaf(forward: false) }
        interfaceBar.onNextExpanded = { [weak self] in self?.quickConsultView?.navigateExpandedLeaf(forward: true) }
    }

    /// "Reset struttura" (§ 8.5): pop-up di conferma (testo visivo esplicito per l'utente vedente;
    /// l'utente VoiceOver lo capisce dall'etichetta estesa) e, su conferma, comprime tutto l'albero.
    private func confirmResetStructure() {
        let alert = UIAlertController(
            title: "Reset struttura",
            message: "Comprimi tutte le tendine dell'albero e torna alla struttura di base "
                   + "(solo le voci del livello più alto).",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Annulla", style: .cancel))
        alert.addAction(UIAlertAction(title: "Conferma", style: .destructive) { [weak self] _ in
            self?.quickConsultView?.collapseAll()
            self?.interfaceBar.setQuickControls(visible: true, canNavigate: false)
        })
        present(alert, animated: true)
    }

    // MARK: - Commutazione fra i due container (modalità sul container attivo)

    /// Rende ATTIVO il container del testo: la radice espone SOLO il testo (sigillo strutturale →
    /// lo swipe non può raggiungere l'interfaccia a nessun elemento, estremi assoluti compresi), col
    /// flag modale sul testo come rinforzo. Se `restoreFocus`, riporta il fuoco all'ULTIMO elemento
    /// di lettura (non al primo): è la correzione del reset di posizione, che vale ANCHE qui perché
    /// ora l'unica via di rientro nel testo è lo scrub (la giunzione di swipe è stata rimossa).
    private func activateTextContainer(restoreFocus: Bool) {
        // Embedded (§ 11): il sigillo del radice e la modalità li governa il padre split sui 6
        // container globali. La singola metà NON deve dichiararsi modale (renderebbe irraggiungibili
        // l'altra metà e la barra di split). No-op qui.
        guard !embedded else { return }
        view.accessibilityElements = [readingView] + guideExtraRootElements
        interfaceBar.accessibilityViewIsModal = false
        readingView.accessibilityViewIsModal = true
        setGuideActiveContainer("text")
        if restoreFocus {
            // Ripristino per INDICE (le celle si riciclano: un riferimento a cella sarebbe stale):
            // `goToElement` scrolla alla posizione ricordata e vi materializza+posa il fuoco. Se nessuna
            // posizione è nota, si ripiega sul container del testo (→ primo elemento).
            if let idx = readingView.elementToReturnTo {
                if readingView.mustReturn(toElement: idx) { readingView.goToElement(atIndex: idx, focus: true, byThePerson: false) }
            } else {
                UIAccessibility.post(notification: .screenChanged, argument: readingView)
            }
        }
    }

    /// Rende ATTIVO il container dell'interfaccia: la radice espone SOLO l'interfaccia (sigillo
    /// strutturale → lo swipe resta confinato fra [Indietro, titolo] e non rientra nel testo), col
    /// flag modale sull'interfaccia come rinforzo. Porta il fuoco sul tasto Indietro.
    private func activateInterfaceContainer() {
        guard !embedded else { return }  // § 11: la modalità la governa il padre split.
        view.accessibilityElements = [interfaceBar] + guideExtraRootElements
        readingView.accessibilityViewIsModal = false
        interfaceBar.accessibilityViewIsModal = true
        setGuideActiveContainer("interface")
        UIAccessibility.post(notification: .screenChanged, argument: interfaceBar.backButton)
    }

    // MARK: - Segnalibri e tag (§ 5)

    /// Lo store della libreria (segnalibri per-documento + tag globali). Confine di persistenza già
    /// predisposto per iCloud/Mac; nessuno store parallelo.
    private var libraryStore: LibraryStore { LibraryService.shared.store }

    /// Aggancia il coordinatore degli strumenti sull'elemento (segnalibri § 5 + sottolineature § 6),
    /// mostra il pulsante Segnalibri in toolbar e applica la resa grafica delle sottolineature
    /// esistenti. Solo per un documento reale (id non vuoto): nei test senza libreria tutto resta
    /// invariato (nessuna azione, pulsante nascosto, nessun underline).
    private func setUpBookmarks() {
        guard !documentId.isEmpty else { return }
        readingView.elementCoordinator = self
        interfaceBar.setBookmarksAvailable(true)
        interfaceBar.onBookmarks = { [weak self] in self?.openBookmarksWindow() }
        refreshUnderlines()
        // Split screen da dentro il file (§ 11.1): solo full-screen su iPad, mai in una metà embedded.
        if !embedded, UIDevice.current.userInterfaceIdiom == .pad {
            interfaceBar.setSplitAvailable(true)
            interfaceBar.onSplit = { [weak self] in self?.onSplitRequested?() }
        }
    }

    // MARK: - Dimensione del testo (Fase 0 accessibilità visiva)

    /// Cabla i pulsanti "dimensione del testo" (Fase 0): applicano il cambio DAL VIVO alla reading view
    /// (ri-misura conservando la posizione), persistono l'offset globale, e aggiornano lo stato
    /// abilitato dei pulsanti ai limiti della scala.
    private func setUpTextSize() {
        interfaceBar.setTextSizeControls(
            available: true,
            canDecrease: readingView.canDecreaseTextSize,
            canIncrease: readingView.canIncreaseTextSize)
        interfaceBar.onIncreaseTextSize = { [weak self] in self?.stepTextSize(by: +1) }
        interfaceBar.onDecreaseTextSize = { [weak self] in self?.stepTextSize(by: -1) }
    }

    private func stepTextSize(by delta: Int) {
        let before = readingView.textSizeOffset
        let newOffset = readingView.changeTextSize(by: delta)
        setStoredReadingTextSizeOffset(prefsStore, newOffset)
        interfaceBar.setTextSizeButtonsEnabled(
            canDecrease: readingView.canDecreaseTextSize,
            canIncrease: readingView.canIncreaseTextSize)
        // La ri-misura è sincrona: tornata `changeTextSize`, le altezze sono rifatte e la vista è riportata sull'elemento.
        // L'avviso alla guida (decisione 47) parte al giro successivo del ciclo principale, a disegno consegnato: è la fine
        // VERA della reimpaginazione. Nessun avviso se il testo era già al limite (nessun cambio).
        guard newOffset != before else { return }
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: GuideAppEvents.textSizeApplied, object: self, userInfo: ["passi": newOffset, "prima": before])
        }
    }

    // MARK: - La guida (decisione 47): ciò che la guida legge del lettore

    /// L'identità del documento letto.
    var guideDocumentId: String { documentId }
    /// Il contenitore attivo: «text», «interface» o «other» (l'albero della Consultazione Rapida).
    private(set) var guideActiveContainer = "text"
    /// L'elemento col fuoco (o l'ultimo che l'ha avuto).
    var guideFocusIndex: Int? { readingView.currentReadingElementIndex }
    /// Il ruolo del segmento col fuoco («NOTE», «HEADING_2»…).
    var guideFocusRole: String? {
        guard let i = readingView.currentReadingElementIndex else { return nil }
        let segments = readingView.currentSegments
        return i >= 0 && i < segments.count ? segments[i].role : nil
    }
    /// Il testo si può ancora ingrandire.
    var guideCanIncreaseTextSize: Bool { readingView.canIncreaseTextSize }
    /// Il contenitore dei comandi, dove la guida mette i suoi tre elementi.
    var guideInterfaceContainer: UIView { interfaceBar }
    /// Gli elementi della guida in fondo al contenitore dei comandi (vuoto = nessuno).
    func guideSetAccessory(_ elements: [UIAccessibilityElement]) {
        interfaceBar.guideAccessoryElements = elements
    }
    /// Rimette una dimensione del testo (alla fine della guida, se la persona non tiene quella nuova).
    func guideApplyTextSizeOffset(_ steps: Int) {
        let delta = steps - readingView.textSizeOffset
        guard delta != 0 else { return }
        _ = readingView.changeTextSize(by: delta)
        interfaceBar.setTextSizeButtonsEnabled(
            canDecrease: readingView.canDecreaseTextSize,
            canIncrease: readingView.canIncreaseTextSize)
    }

    /// Senza VoiceOver, gli elementi della guida accanto al contenitore attivo (vuoto = la radice di sempre).
    var guideExtraRootElements: [UIView] = [] {
        didSet {
            guard !embedded, oldValue != guideExtraRootElements else { return }
            switch guideActiveContainer {
            case "interface": view.accessibilityElements = [interfaceBar] + guideExtraRootElements
            case "other": if let tree = quickConsultView { view.accessibilityElements = [tree] + guideExtraRootElements }
            default: view.accessibilityElements = [readingView] + guideExtraRootElements
            }
        }
    }

    private func setGuideActiveContainer(_ name: String) {
        guard name != guideActiveContainer else { return }
        guideActiveContainer = name
        NotificationCenter.default.post(name: GuideAppEvents.readerContainerChanged, object: self)
    }

    /// (Ri)costruisce la mappa id-segmento → intervalli di parole dalle `Underline` dello store e la
    /// passa alla reading view per la resa grafica (§ 6.5). Chiamata all'avvio e dopo ogni mutazione.
    private func refreshUnderlines() {
        var map: [String: [ClosedRange<Int>]] = [:]
        for underline in libraryStore.underlines(documentId: documentId) where underline.isOrphan != true {
            for span in underline.spans {
                map[span.segmentId, default: []].append(span.startWord...span.endWord)
            }
        }
        readingView.setUnderlineRanges(map)
    }

    /// Apre la finestra dei Segnalibri del documento (§ 5.4). È un container modale (§ 2.3); alla
    /// scelta di una voce si chiude e si salta al punto.
    private func openBookmarksWindow() {
        BookmarksWindowViewController.present(
            from: self, store: libraryStore, documentId: documentId, bookLanguage: readingView.contentLanguage
        ) { [weak self] bookmark in
            self?.jumpToBookmark(bookmark)
        }
    }

    /// Salta all'elemento di un segnalibro (§ 5.4). Se si è in un Layout che non rende il flusso
    /// continuo (Consultazione Rapida) o in Dottrina Inline (indici di un altro flusso), si torna
    /// prima a Lettura Continua, così il segnalibro atterra su un elemento reso e coerente con l'id
    /// con cui è stato creato.
    private func jumpToBookmark(_ bookmark: Bookmark) {
        if bookmark.isOrphan == true {
            jumpToOrphanBookmark(bookmark)
            return
        }
        jumpToBookmark(anchorSegmentId: bookmark.anchorSegmentId, hint: bookmark.orderIndexHint)
    }

    /// Un segnalibro ORFANO (§ 12.14: il passo non è stato ritrovato dopo una rielaborazione) non si
    /// risolve per id — sarebbe il salto silenzioso che si vuole escludere. Si porta l'utente
    /// all'inizio della pagina d'origine e lo si dice.
    private func jumpToOrphanBookmark(_ bookmark: Bookmark) {
        if currentLayout != .continuous { switchLayout(to: .continuous) }
        let segments = readingView.currentSegments
        let index: Int
        if let page = bookmark.originalPage, let i = segments.firstIndex(where: { sourcePage?($0.id) == page }) {
            index = i
        } else {
            index = min(max(0, bookmark.orderIndexHint), max(0, segments.count - 1))
        }
        activateTextContainer(restoreFocus: false)
        restoreReadingFocus(toIndex: index, raceRobust: true)
        let where_ = bookmark.originalPage.map { "all'inizio della pagina \($0)" } ?? "vicino al punto di prima"
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            UIAccessibility.post(notification: .announcement,
                                 argument: "Segnalibro da ricollocare: il passo non è stato ritrovato dopo la rielaborazione. Ti porto \(where_).")
        }
    }

    private func jumpToBookmark(anchorSegmentId: String, hint: Int) {
        if currentLayout != .continuous { switchLayout(to: .continuous) }
        let index = readingView.indexOfSegment(anchorId: anchorSegmentId, hint: hint)
        activateTextContainer(restoreFocus: false)
        // Salto ROBUSTO (§ 5.4): SCROLL visivo (onorato anche a VoiceOver spento — era il difetto:
        // prima solo `screenChanged`, no-op senza VoiceOver → si restava a inizio file) + fuoco,
        // ri-affermato dopo un istante per vincere la corsa col reset del fuoco alla chiusura del
        // modale della finestra Segnalibri.
        restoreReadingFocus(toIndex: index, raceRobust: true)
    }

    /// Ripristino/salto ROBUSTO a una posizione di lettura (§ 2.5 / § 5.4), col meccanismo sano dello
    /// scrub: SCROLL visivo (VoiceOver-indipendente) + fuoco. `raceRobust` ripete il fuoco dopo un
    /// istante per vincere il ripristino automatico di VoiceOver dopo la chiusura di un modale o di
    /// un'interfaccia di sistema, che altrimenti rispedisce il fuoco al primo elemento (inizio file).
    /// `byThePerson`: ci va la persona, con un comando; falso quando si torna dov'era il cursore, che può esserci caduto da sé.
    private func restoreReadingFocus(toIndex index: Int, raceRobust: Bool, byThePerson: Bool = true) {
        readingView.goToElement(atIndex: index, focus: true, byThePerson: byThePerson)
        guard raceRobust, VoiceOver.isRunning else { return }
        // Nello stesso Layout di partenza (Lettura Continua o Dottrina Inline: la stessa vista): se nel frattempo il
        // Layout è cambiato, l'indice non vale più.
        let layout = currentLayout
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
            guard let self, self.view.window != nil, self.currentLayout == layout, layout != .quick else { return }
            self.readingView.goToElement(atIndex: index, focus: true, byThePerson: byThePerson)
        }
    }

    // MARK: - Ricerca nel libro (§ 13.3; BookSearchViewController.swift, ScaboCore BookSearch.swift)

    /// La ricerca di questo libro aperto: il testo da cercare è il flusso di Lettura Continua (lo stesso della vista).
    private lazy var searchSession = BookSearchSession(segments: content.pages.flatMap { $0.segments }, noteLinks: continuousNoteLinks)
    /// I legami fra note e richiami calcolati dalla vista sul flusso di Lettura Continua (lo stesso della ricerca).
    private var continuousNoteLinks: NoteCallLinks?

    /// Per i test e il banco.
    var searchSessionForTesting: BookSearchSession { searchSession }
    /// Per i test: gli stessi percorsi della finestra, dei tasti e della barra.
    func applySearchForTesting() { applySearchToReadingView() }
    func jumpToSearchHitForTesting(_ hit: BookSearchHit) { jumpToSearchHit(hit) }
    func goToAdjacentSearchResultForTesting(forward: Bool) { goToAdjacentSearchResult(forward: forward) }
    func returnToPositionBeforeSearchForTesting() {
        if let p = searchSession.positionBeforeSearch { returnToPositionBeforeSearch(p) }
    }
    func endSearchForTesting() { endSearch() }

    /// Vero se il libro ha testo da cercare (il pulsante in barra c'è).
    private var searchAvailable = false

    private func setUpSearch() {
        searchAvailable = content.pages.contains { page in
            page.segments.contains { $0.role == VISUAL_RESOURCE_ROLE ? $0.visualResource?.content != nil : !$0.text.isEmpty }
        }
        interfaceBar.setSearchControls(available: searchAvailable, activeSummary: nil)
        interfaceBar.onSearch = { [weak self] in self?.openSearch() }
        interfaceBar.onPrevResult = { [weak self] in self?.goToAdjacentSearchResult(forward: false) }
        interfaceBar.onNextResult = { [weak self] in self?.goToAdjacentSearchResult(forward: true) }
        readingView.onSearchStop = { [weak self] in self?.rememberPositionBeforeSearch() }
    }

    /// Una ricerca da aprire appena il lettore compare (dal tab Ricerca della Home, `DocumentOpener.open(librarySearch:)`):
    /// la finestra «Cerca nel libro» si apre con quella ricerca già fatta.
    var pendingLibrarySearch: (query: String, wholeWord: Bool)?

    /// Apre la ricerca proposta dal tab Ricerca, se c'è (alla prima comparsa, dopo il ripristino della posizione).
    private func openPendingLibrarySearchIfAny() {
        guard let pending = pendingLibrarySearch else { return }
        pendingLibrarySearch = nil
        searchSession.prefill(query: pending.query, wholeWord: pending.wholeWord)
        // Dopo un istante: la posizione ripristinata e l'annuncio d'ingresso vanno prima; la finestra poi prende il fuoco. Se
        // c'è già un'altra finestra sopra il lettore, si riprova quando se ne va (al più per dieci secondi), invece di perdere
        // la lista in silenzio.
        openPendingSearchWindow(attempt: 0)
    }

    private func openPendingSearchWindow(attempt: Int) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, self.view.window != nil else { return }
            if self.presentedViewController != nil {
                if attempt < 16 { self.openPendingSearchWindow(attempt: attempt + 1) }
                return
            }
            self.openSearch(runImmediately: true)
        }
    }

    /// Apre la finestra «Cerca nel libro» (pulsante in barra, ⌘F). Da ogni Layout: i risultati si leggono in Lettura Continua.
    /// `runImmediately`: la ricerca proposta (dal tab Ricerca) si esegue appena la finestra compare.
    func openSearch(runImmediately: Bool = false) {
        guard presentedViewController == nil else { return }
        let readingIndex = readingView.elementToReturnTo
        // In Consultazione Rapida: la riga dell'albero che ha il fuoco, per riportarlo lì dopo «Annulla».
        let quickRow = currentLayout == .quick ? quickConsultView?.focusedRowForRestore : nil
        searchSession.bookLanguage = readingView.contentLanguage
        searchWindow = BookSearchViewController.present(
            from: self, session: searchSession, pageProvider: showOriginalPages ? sourcePage : nil,
            onChoose: { [weak self] hit in self?.jumpToSearchHit(hit) },
            onReturnToStart: { [weak self] position in self?.returnToPositionBeforeSearch(position) },
            onEnd: { [weak self] in self?.endSearch() },
            onCancel: { [weak self] in self?.restoreFocusAfterSearchWindow(readingIndex, quickRow: quickRow) },
            onResultsChanged: { [weak self] in self?.searchResultsChangedWhileTheWindowIsOpen() },
            runImmediately: runImmediately)
    }

    /// La finestra copre il lettore (schermo intero): la vista di lettura è fuori dalla finestra, e riconfigurarne le celle
    /// lì lascerebbe un'animazione che non finisce mai (campo: i test d'interfaccia aspettavano un minuto che l'app si
    /// fermasse). Rotore, valori ed evidenze si applicano quando il lettore ricompare.
    private var searchApplyPending = false

    private func searchResultsChangedWhileTheWindowIsOpen() {
        if view.window == nil {
            searchApplyPending = true
        } else {
            applySearchToReadingView()
        }
    }

    /// La ricerca attiva nella vista (rotore, valori, evidenze) e nella barra (frecce, riassunto).
    private func applySearchToReadingView() {
        interfaceBar.setSearchControls(available: searchAvailable, activeSummary: searchSession.activeSummary)
        guard currentLayout == .continuous, searchSession.isActive, let r = searchSession.result,
              let corpus = searchSession.corpus else {
            readingView.setSearchResult(nil, highlighter: nil)
            return
        }
        readingView.setSearchResult(r) { index, text in
            corpus.highlightRanges(forSegment: index, text: text, hits: r.hits(touching: index))
        }
    }

    /// Dove si leggeva prima del PRIMO salto a un risultato (una volta per ricerca): l'elemento che orienta la
    /// lettura in quel momento (a fuoco se in vista, altrimenti il primo visibile: vale anche senza VoiceOver), in Lettura
    /// Continua.
    private func rememberPositionBeforeSearch() {
        guard searchSession.positionBeforeSearch == nil else { return }
        let here = currentLayout == .continuous ? readingView.orientationElementIndex : nil
        searchSession.positionBeforeSearch = here ?? continuousPosition
    }

    /// Scelta di un risultato: Lettura Continua, l'elemento che contiene il risultato, il fuoco di VoiceOver lì.
    private func jumpToSearchHit(_ hit: BookSearchHit) {
        reclaimKeyboardAfterSearchWindow()
        if currentLayout != .continuous { switchLayout(to: .continuous) }
        rememberPositionBeforeSearch()
        activateTextContainer(restoreFocus: false)
        restoreReadingFocus(toIndex: hit.segmentIndex, raceRobust: true)
    }

    /// ⌘G / Maiuscole ⌘G e le frecce della barra: il risultato successivo o precedente, come il rotore.
    private func goToAdjacentSearchResult(forward: Bool) {
        guard searchSession.isActive else {
            UIAccessibility.post(notification: .announcement,
                                 argument: "Nessuna ricerca in corso. Per cercare nel libro: Comando F, o il pulsante «Cerca nel libro».")
            return
        }
        if currentLayout != .continuous { switchLayout(to: .continuous) }
        activateTextContainer(restoreFocus: false)
        if readingView.goToAdjacentSearchResult(forward: forward) == nil, let r = searchSession.result {
            UIAccessibility.post(notification: .announcement, argument: BookSearchWording.noMoreResults(forward: forward, result: r))
        }
    }

    /// «Torna dove leggevi»: la lettura torna al punto di prima della ricerca, che poi si dimentica (la ricerca resta).
    private func returnToPositionBeforeSearch(_ position: Int) {
        reclaimKeyboardAfterSearchWindow()
        if currentLayout != .continuous { switchLayout(to: .continuous) }
        searchSession.positionBeforeSearch = nil
        activateTextContainer(restoreFocus: false)
        restoreReadingFocus(toIndex: position, raceRobust: true)
    }

    /// «Chiudi la ricerca»: via rotore, valori, evidenze e frecce; la lettura resta dov'è.
    private func endSearch() {
        searchSession.end()
        applySearchToReadingView()
        restoreFocusAfterSearchWindow(readingView.elementToReturnTo)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            UIAccessibility.post(notification: .announcement, argument: "Ricerca chiusa.")
        }
    }

    /// Dopo la finestra della ricerca il destinatario dei tasti torna il lettore (o lo split che lo contiene), così ⌘G e
    /// gli altri comandi funzionano subito.
    private func reclaimKeyboardAfterSearchWindow() {
        if embedded { parent?.becomeFirstResponder() } else { becomeFirstResponder() }
    }

    /// Chiusa la finestra senza scegliere: il fuoco torna all'elemento di prima (§ 2.3), la lettura non si muove; in
    /// Consultazione Rapida alla riga dell'albero di prima (`quickRow`), ripetuto dopo un istante come nella lettura.
    private func restoreFocusAfterSearchWindow(_ index: Int?, quickRow: Int? = nil) {
        reclaimKeyboardAfterSearchWindow()
        // Nello split (§ 11) `activateTextContainer` non fa nulla (la modalità la governa il padre); il fuoco torna
        // comunque nella metà che ha aperto la finestra.
        activateTextContainer(restoreFocus: false)
        if currentLayout == .quick {
            guard let tree = quickConsultView else { return }
            let target: () -> NSObject = { quickRow.flatMap { tree.rowElement($0) } ?? tree.firstRowElement ?? tree }
            UIAccessibility.post(notification: .screenChanged, argument: target())
            guard VoiceOver.isRunning else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { [weak self] in
                guard let self, self.view.window != nil, self.currentLayout == .quick else { return }
                UIAccessibility.post(notification: .screenChanged, argument: target())
            }
            return
        }
        if let index {
            if readingView.mustReturn(toElement: index) { restoreReadingFocus(toIndex: index, raceRobust: true, byThePerson: false) }
        } else {
            UIAccessibility.post(notification: .screenChanged, argument: readingView)
        }
    }

    override func didReceiveMemoryWarning() {
        super.didReceiveMemoryWarning()
        searchSession.releaseCorpusIfIdle()
    }

    /// Anteprima (prime parole) dell'elemento marcato, per la lista dei segnalibri (§ 5.4).
    // MARK: - Ancore per contenuto (ContentAnchor.swift)

    private func buildAnchorIndexAsync() {
        guard anchorIndex == nil else { return }
        let segments = content.pages.flatMap { $0.segments }
        DispatchQueue.global(qos: .utility).async { [weak self] in
            let index = ContentAnchorIndex(segments: segments)
            DispatchQueue.main.async {
                guard let self, self.anchorIndex == nil else { return }
                self.anchorIndex = index
                self.anchorBox?.index = index
                self.onAnchorIndexReady?(index)
            }
        }
    }

    /// L'indice, costruito al volo se la coda asincrona non ha ancora finito (un conio esplicito non
    /// deve mai uscire senza ancora).
    private func ensureAnchorIndex() -> ContentAnchorIndex {
        if let anchorIndex { return anchorIndex }
        let index = ContentAnchorIndex(segments: content.pages.flatMap { $0.segments })
        anchorIndex = index
        anchorBox?.index = index
        return index
    }

    private func contentAnchor(forSegmentId id: String, hint: Int) -> ContentAnchor? {
        let index = ensureAnchorIndex()
        if index.segments.indices.contains(hint), index.segments[hint].id == id { return index.anchor(forIndex: hint) }
        guard let i = index.segments.firstIndex(where: { $0.id == id }) else { return nil }
        return index.anchor(forIndex: i)
    }

    private func spansWithAnchors(_ spans: [UnderlineSpan]) -> [UnderlineSpan] {
        let index = ensureAnchorIndex()
        var idToIndex: [String: Int] = [:]
        for (i, s) in index.segments.enumerated() where idToIndex[s.id] == nil { idToIndex[s.id] = i }
        return spans.map { span in
            guard let i = idToIndex[span.segmentId] else { return span }
            return index.underlineSpan(forIndex: i, startWord: span.startWord, endWord: span.endWord)
        }
    }

    private static func previewText(_ text: String, wordLimit: Int = 12) -> String {
        let words = text.split(whereSeparator: { $0.isWhitespace })
        let head = words.prefix(wordLimit).map(String.init).joined(separator: " ")
        return words.count > wordLimit ? head + "…" : head
    }

    /// Riporta il fuoco all'elemento d'origine dopo un'operazione sui segnalibri (§ 2.3) e posta un
    /// breve annuncio di conferma. L'annuncio è leggermente ritardato per non essere sovrascritto dal
    /// cambio di schermo (calibratura all'orecchio sul dispositivo).
    private func announceAndReturnFocus(_ message: String, toSegmentId id: String, hint: Int) {
        returnFocus(toSegmentId: id, hint: hint)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            UIAccessibility.post(notification: .announcement, argument: message)
        }
    }

    /// Il cursore torna sull'elemento del segnalibro, nel testo: alla chiusura della finestra del segnalibro con Conferma (con l'annuncio)
    /// e con Annulla (senza: giro «la guida, chiusura e test esterno», 19 dicembre 2026; prima, sull'iPad, finiva su «Ridimensiona»).
    private func returnFocus(toSegmentId id: String, hint: Int) {
        let index = readingView.indexOfSegment(anchorId: id, hint: hint)
        activateTextContainer(restoreFocus: false)
        if let element = readingView.element(atIndex: index) {
            UIAccessibility.post(notification: .screenChanged, argument: element)
        }
    }

    // MARK: - API per lo split screen (§ 11): il padre compone e coordina i 6 container

    /// Il container del TESTO di questa metà (per l'arrangiamento globale dei container e il fuoco).
    var textContainer: ContinuousReadingView { readingView }
    /// Il container della BARRA di questa metà (limitata alla metà, § 11.2).
    var barContainer: ReadingInterfaceBar { interfaceBar }
    /// Indice di lettura corrente in questa metà (per il rilevamento guida/segue, § 11.6).
    var currentReadingIndex: Int? { readingView.currentReadingElementIndex }

    // MARK: - Introspezione per i test (struttura dei due container + posizione)

    /// Il container del testo (sola lettura).
    var textContainerForTesting: ContinuousReadingView { readingView }
    /// Il container dell'interfaccia (sola lettura).
    var interfaceContainerForTesting: ReadingInterfaceBar { interfaceBar }
    /// Gli elementi esposti dalla radice: nello scenario blindato è il SOLO container attivo
    /// (sigillo strutturale). La controparte inattiva NON compare qui, perciò non è raggiungibile
    /// via swipe a nessun elemento, estremi assoluti compresi.
    var rootAccessibilityContainersForTesting: [NSObject] {
        (view.accessibilityElements as? [NSObject]) ?? []
    }
    /// Vero se il container del testo è il modale attivo (swipe confinato al testo, § 2.2).
    var textContainerIsModalForTesting: Bool { readingView.accessibilityViewIsModal }
    /// Vero se il container dell'interfaccia è il modale attivo.
    var interfaceContainerIsModalForTesting: Bool { interfaceBar.accessibilityViewIsModal }
    /// L'elemento di testo su cui il rientro riporterebbe il fuoco (posizione ricordata), per
    /// verificare che il ciclo interfaccia→testo NON resetti la posizione.
    var textFocusRestoreTargetForTesting: NSObject? { readingView.lastFocusedTextElement }
    /// L'elemento bersaglio del ripristino della posizione di lettura iniziale (§ 2.5), per i test.
    var restoredPositionTargetForTesting: NSObject? { readingView.element(atIndex: initialReadingPosition) }
    /// L'indice di posizione di lettura corrente esposto dalla view, per i test.
    var currentReadingPositionForTesting: Int? { readingView.currentReadingElementIndex }
    /// Simula la riaccensione di VoiceOver aprendo la finestra di protezione della posizione (nel
    /// Simulator VoiceOver è spento, quindi il gestore reale non scatterebbe). Per i test.
    func beginVoiceOverProtectionForTesting() {
        beginReadingPositionProtection(target: stickyReadingPosition)
    }
    /// L'ancora reale tracciata (per i test): dev'essere la posizione vera, non l'eventuale 0 del reset.
    var stickyReadingPositionForTesting: Int { stickyReadingPosition }
    /// Vero se la protezione della posizione è attiva (per i test).
    var isProtectingReadingPositionForTesting: Bool { isProtectingReadingPosition }
    /// Forza l'aggiornamento dell'indicatore di pagina (per i test, senza ciclo di vita reale).
    func updatePageIndicatorForTesting() { updatePageIndicator() }
    /// Il layout attualmente reso (per i test del selettore).
    var currentLayoutForTesting: LayoutId { currentLayout }
    /// Vero se Dottrina Inline è disponibile (il documento ha note, § 10.3), per i test.
    var doctrineAvailableForTesting: Bool { doctrineContent != nil }
    /// Vero se Consultazione Rapida è disponibile (il documento ha gerarchia, § 8.8), per i test.
    var quickAvailableForTesting: Bool { quickConsultTree != nil }
    /// La vista ad albero (se creata), per i test.
    var quickConsultViewForTesting: QuickConsultView? { quickConsultView }
    /// Dove la Consultazione Rapida mostra le risorse visive (per i test).
    var quickVisualItemsForTesting: QuickVisualPlacement { buildQuickVisualItems() }
    /// Numero di segmenti correntemente resi (per verificare che lo switch cambi davvero il flusso).
    var renderedSegmentCountForTesting: Int { readingView.renderedSegmentCount }
    /// Cambia layout come farebbe il selettore (per i test, senza UIMenu).
    func switchLayoutForTesting(to layout: LayoutId) { switchLayout(to: layout) }
}

// MARK: - ReadingElementCoordinator (§ 5 segnalibri / § 6 sottolineature)

extension ContinuousReadingViewController: ReadingElementCoordinator {

    func existingBookmark(forSegmentId id: String) -> Bookmark? {
        libraryStore.bookmarks(documentId: documentId).first { $0.anchorSegmentId == id }
    }

    func addBookmark(segmentId: String, orderIndex: Int, segmentText: String) {
        let preview = Self.previewText(segmentText)
        let page = sourcePage?(segmentId)
        BookmarkEditorViewController.present(
            from: self, title: "Nuovo segnalibro", preview: preview, previewLanguage: readingView.language(ofElementAt: orderIndex),
            tags: libraryStore.tags(), initialName: nil, initialTagIds: [],
            onCancel: { [weak self] in self?.returnFocus(toSegmentId: segmentId, hint: orderIndex) }
        ) { [weak self] name, tagIds in
            guard let self else { return }
            self.libraryStore.addBookmark(
                documentId: self.documentId, anchorSegmentId: segmentId, orderIndexHint: orderIndex,
                name: name, preview: preview, originalPage: page, tagIds: tagIds,
                anchor: self.contentAnchor(forSegmentId: segmentId, hint: orderIndex))
            self.announceAndReturnFocus("Segnalibro aggiunto.", toSegmentId: segmentId, hint: orderIndex)
        }
    }

    func editBookmark(_ bookmark: Bookmark) {
        BookmarkEditorViewController.present(
            from: self, title: "Modifica segnalibro", preview: bookmark.preview,
            previewLanguage: readingView.language(ofElementAt: readingView.indexOfSegment(anchorId: bookmark.anchorSegmentId, hint: bookmark.orderIndexHint)),
            tags: libraryStore.tags(), initialName: bookmark.name, initialTagIds: Set(bookmark.tagIds),
            onCancel: { [weak self] in
                self?.returnFocus(toSegmentId: bookmark.anchorSegmentId, hint: bookmark.orderIndexHint)
            }
        ) { [weak self] name, tagIds in
            guard let self else { return }
            self.libraryStore.updateBookmark(
                documentId: self.documentId, bookmarkId: bookmark.id, name: name, tagIds: tagIds)
            self.announceAndReturnFocus(
                "Segnalibro aggiornato.", toSegmentId: bookmark.anchorSegmentId, hint: bookmark.orderIndexHint)
        }
    }

    func removeBookmark(_ bookmark: Bookmark) {
        libraryStore.deleteBookmark(documentId: documentId, bookmarkId: bookmark.id)
        announceAndReturnFocus(
            "Segnalibro rimosso.", toSegmentId: bookmark.anchorSegmentId, hint: bookmark.orderIndexHint)
    }

    // MARK: Menù d'azione dei vedenti (long press, § 5 + § 6)

    /// Costruisce e presenta il menù unico sull'elemento: voci di segnalibro (§ 5) e di
    /// sottolineatura (§ 6) secondo lo stato. Il menù assorbe il pop-up di conflitto § 6.3 (è esso
    /// stesso la disambiguazione fra aggiungi/modifica/elimina). Su iPad il popover si ancora al dito.
    func presentElementMenu(segmentId: String, orderIndex: Int, segmentText: String, sourcePoint: CGPoint) {
        presentElementMenu(segmentId: segmentId, orderIndex: orderIndex, segmentText: segmentText, sourcePoint: sourcePoint,
                           fromKeyboard: false)
    }

    /// `fromKeyboard`: aperto con ⌘E, il menù è una finestra di dialogo (Esc = Annulla), con il titolo che dice che cosa è.
    private func presentElementMenu(segmentId: String, orderIndex: Int, segmentText: String, sourcePoint: CGPoint,
                                    fromKeyboard: Bool) {
        let sheet = UIAlertController(title: fromKeyboard ? "Strumenti elemento" : nil, message: nil,
                                      preferredStyle: fromKeyboard ? .alert : .actionSheet)
        // Il nome per la guida (decisione 47), che riconosce questo menu fra le finestre attese; VoiceOver non lo dice.
        sheet.view.accessibilityIdentifier = "lettore.menuElemento"
        if fromKeyboard { keyboardTools = sheet }

        // Risorsa visiva (§ 7.9): la lettura della risorsa e l'estrazione come immagine anche per chi non usa VoiceOver.
        let segments = readingView.currentSegments
        if orderIndex >= 0, orderIndex < segments.count, let payload = segments[orderIndex].visualResource {
            if let content = payload.content, !content.rows.isEmpty {
                sheet.addAction(UIAlertAction(title: ReadingAction.readVisualResource(payload.kind).name, style: .default) { [weak self] _ in
                    self?.readVisualResource(payload, segmentId: segmentId, orderIndex: orderIndex, label: segmentText)
                })
            }
            sheet.addAction(UIAlertAction(title: "Estrai come immagine", style: .default) { [weak self] _ in
                self?.extractVisualResource(payload, label: segmentText, sourceRect: CGRect(origin: sourcePoint, size: CGSize(width: 1, height: 1)))
            })
        }

        // Segnalibro (§ 5).
        if let bookmark = existingBookmark(forSegmentId: segmentId) {
            sheet.addAction(UIAlertAction(title: "Modifica segnalibro", style: .default) { [weak self] _ in
                self?.editBookmark(bookmark)
            })
            sheet.addAction(UIAlertAction(title: "Rimuovi segnalibro", style: .destructive) { [weak self] _ in
                self?.removeBookmark(bookmark)
            })
        } else {
            sheet.addAction(UIAlertAction(title: "Aggiungi segnalibro", style: .default) { [weak self] _ in
                self?.addBookmark(segmentId: segmentId, orderIndex: orderIndex, segmentText: segmentText)
            })
        }

        // Sottolineatura (§ 6): solo-vedenti, nessuna azione VoiceOver.
        let touching = libraryStore.underlinesTouching(documentId: documentId, segmentId: segmentId)
        sheet.addAction(UIAlertAction(title: "Aggiungi sottolineatura", style: .default) { [weak self] _ in
            self?.startUnderlineCreation(atSegmentIndex: orderIndex)
        })
        if !touching.isEmpty {
            sheet.addAction(UIAlertAction(title: "Modifica sottolineatura", style: .default) { [weak self] _ in
                self?.startUnderlineModify(touching)
            })
            sheet.addAction(UIAlertAction(title: "Elimina sottolineatura", style: .destructive) { [weak self] _ in
                self?.startUnderlineDelete(touching)
            })
        }

        sheet.addAction(UIAlertAction(title: "Annulla", style: .cancel))

        // iPad: l'action sheet è un popover, va ancorato. Lo puntiamo al dito nella reading view.
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = readingView
            popover.sourceRect = CGRect(origin: sourcePoint, size: CGSize(width: 1, height: 1))
        }
        present(sheet, animated: true)
    }

    // MARK: Risorse visive — «Leggi la tabella», «Leggi le scritte» (decisione 56 del § 12.16)

    /// Apre la risorsa sopra la lettura; alla chiusura il cursore torna sul suo elemento.
    func readVisualResource(_ payload: VisualResourcePayload, segmentId: String, orderIndex: Int, label: String) {
        VisualResourceReaderViewController.present(from: self, payload: payload, heading: label, language: readingView.contentLanguage,
                                                   cells: cellsProvider(for: payload)) { [weak self] in
            self?.returnFocus(toSegmentId: segmentId, hint: orderIndex)
        }
    }

    /// Chi divide la tabella in celle, dal PDF d'archivio di questo libro (ScaboChain `TableGridReader`), nello spazio dei riquadri della lettura.
    private func cellsProvider(for payload: VisualResourcePayload) -> VisualResourceReaderViewController.CellsProvider {
        let source = LibraryService.shared.archivedPDFURL(forDocumentId: documentId)
        let space = VisualResourceExport.regionSpace(processedAppBuild: shownReadingProcessedAppBuild)
        return { await TableGridReader.read(sourcePDF: source, payload: payload, space: space) }
    }

    // MARK: Risorse visive — «Estrai come immagine» (§ 7.9)

    /// Ritaglia la regione della risorsa dal PDF d'archivio (fuori dal thread principale) e offre il PNG al foglio di
    /// condivisione di sistema. Un problema si dice in prosa, annunciato (§ 12.10).
    func extractVisualResource(_ payload: VisualResourcePayload, label: String, sourceRect: CGRect) {
        extractVisualResource(payload, sourceView: readingView, sourceRect: sourceRect)
    }

    /// Come sopra, con la vista a cui ancorare il popover (la reading view o l'albero della Consultazione Rapida).
    func extractVisualResource(_ payload: VisualResourcePayload, sourceView: UIView, sourceRect: CGRect) {
        let source = LibraryService.shared.archivedPDFURL(forDocumentId: documentId)
        // I riquadri si ritagliano nello spazio in cui la lettura mostrata li ha salvati (cura 67, giro «modulo e sommario»).
        let space = VisualResourceExport.regionSpace(processedAppBuild: shownReadingProcessedAppBuild)
        UIAccessibility.post(notification: .announcement, argument: "Preparo l'immagine.")
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let result = VisualResourceExport.makePNG(sourcePDF: source, payload: payload, space: space)
            DispatchQueue.main.async {
                guard let self else { return }
                switch result {
                case .failure(let failure):
                    UIAccessibility.post(notification: .announcement, argument: failure.prose)
                case .success(let file):
                    self.presentShareSheet(for: file, sourceView: sourceView, sourceRect: sourceRect)
                }
            }
        }
    }

    /// Il foglio di condivisione di sistema con il solo ritaglio (comprende «Salva su File»). Su iPad è un popover
    /// ancorato all'elemento. Alla chiusura il file temporaneo si toglie.
    private func presentShareSheet(for file: URL, sourceView: UIView, sourceRect: CGRect) {
        let share = UIActivityViewController(activityItems: [file], applicationActivities: nil)
        share.completionWithItemsHandler = { _, _, _, _ in VisualResourceExport.cleanUp(file) }
        if let popover = share.popoverPresentationController {
            popover.sourceView = sourceView
            popover.sourceRect = sourceRect == .zero ? CGRect(x: sourceView.bounds.midX, y: sourceView.bounds.midY, width: 1, height: 1) : sourceRect
        }
        if let intercept = shareSheetInterceptorForTesting { intercept(share, file); return }
        present(share, animated: true)
    }

    // MARK: Sottolineature — creazione / modifica / eliminazione (§ 6.2 / § 6.3 / § 6.4)

    /// Apre la finestra di selezione a due fasi per creare una nuova sottolineatura (§ 6.2), con le
    /// parole già coperte da altre sottolineature bloccate (§ 6.3). Al termine `addUnderline` la
    /// registra (rete di sicurezza sulla non-sovrapposizione) e la resa grafica si aggiorna.
    private func startUnderlineCreation(atSegmentIndex startIndex: Int) {
        let segments = readingView.currentSegments
        guard startIndex >= 0, startIndex < segments.count else { return }
        UnderlineSelectionViewController.present(
            from: self, segments: segments, startIndex: startIndex,
            language: { [weak self] in self?.readingView.language(ofElementAt: $0) ?? DocumentLanguage.defaultCode },
            blockedIntervals: blockedIntervalsProvider(excluding: nil)
        ) { [weak self] spans, preview in
            guard let self else { return false }
            let created = self.libraryStore.addUnderline(
                documentId: self.documentId, spans: self.spansWithAnchors(spans), preview: preview) != nil
            if created { self.refreshUnderlines(); self.announceUnderline("Sottolineatura aggiunta.") }
            return created
        }
    }

    /// § 6.3 "Modifica": se l'elemento ha una sola sottolineatura la modifica direttamente (la nuova
    /// selezione sostituisce la precedente); se ne ha più d'una, prima una lista di scelta.
    private func startUnderlineModify(_ candidates: [Underline]) {
        chooseUnderline(candidates, title: "Quale sottolineatura modificare?") { [weak self] chosen in
            guard let self else { return }
            let segments = self.readingView.currentSegments
            let startIndex = segments.firstIndex { $0.id == chosen.spans.first?.segmentId }
                ?? self.readingView.indexOfSegment(anchorId: chosen.spans.first?.segmentId ?? "", hint: 0)
            UnderlineSelectionViewController.present(
                from: self, segments: segments, startIndex: startIndex,
                language: { [weak self] in self?.readingView.language(ofElementAt: $0) ?? DocumentLanguage.defaultCode },
                blockedIntervals: self.blockedIntervalsProvider(excluding: chosen.id)
            ) { spans, preview in
                let ok = self.libraryStore.replaceUnderline(
                    documentId: self.documentId, underlineId: chosen.id, spans: self.spansWithAnchors(spans))
                _ = preview  // la preview di una modifica resta quella originale (§ 6.4 lista invariata)
                if ok { self.refreshUnderlines(); self.announceUnderline("Sottolineatura modificata.") }
                return ok
            }
        }
    }

    /// § 6.4 eliminazione: se l'elemento ha una sola sottolineatura chiede conferma diretta; se più
    /// d'una, prima la lista di scelta, poi la conferma.
    private func startUnderlineDelete(_ candidates: [Underline]) {
        chooseUnderline(candidates, title: "Quale sottolineatura eliminare?") { [weak self] chosen in
            self?.confirmDeleteUnderline(chosen)
        }
    }

    private func confirmDeleteUnderline(_ underline: Underline) {
        let alert = UIAlertController(
            title: "Elimina sottolineatura",
            message: "La sottolineatura «\(underline.preview)» sarà eliminata.",
            preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Annulla", style: .cancel))
        alert.addAction(UIAlertAction(title: "Elimina", style: .destructive) { [weak self] _ in
            guard let self else { return }
            self.libraryStore.deleteUnderline(documentId: self.documentId, underlineId: underline.id)
            self.refreshUnderlines()
            self.announceUnderline("Sottolineatura eliminata.")
        })
        present(alert, animated: true)
    }

    /// Se una sola sottolineatura, passa direttamente; se più d'una, presenta la lista di scelta
    /// (§ 6.3 / § 6.4), identificata dall'anteprima.
    private func chooseUnderline(
        _ candidates: [Underline], title: String, then handle: @escaping (Underline) -> Void
    ) {
        guard candidates.count > 1 else {
            if let only = candidates.first { handle(only) }
            return
        }
        let sheet = UIAlertController(title: title, message: nil, preferredStyle: .actionSheet)
        for underline in candidates {
            sheet.addAction(UIAlertAction(title: underline.preview, style: .default) { _ in handle(underline) })
        }
        sheet.addAction(UIAlertAction(title: "Annulla", style: .cancel))
        if let popover = sheet.popoverPresentationController {
            popover.sourceView = view
            popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
        }
        present(sheet, animated: true)
    }

    /// Fornisce, per ogni id-segmento, gli intervalli di parole già coperti da sottolineature
    /// esistenti (da bloccare nella finestra di selezione, § 6.3), escludendo quella in modifica.
    private func blockedIntervalsProvider(excluding excludedId: String?) -> (String) -> [ClosedRange<Int>] {
        let underlines = libraryStore.underlines(documentId: documentId).filter { $0.id != excludedId && $0.isOrphan != true }
        return { segmentId in
            underlines.flatMap { $0.spans }
                .filter { $0.segmentId == segmentId }
                .map { $0.startWord...$0.endWord }
        }
    }

    /// Annuncio VoiceOver additivo di conferma per le operazioni di sottolineatura. Nota: la
    /// sottolineatura è solo-vedenti, ma un breve annuncio non fa male se VoiceOver è attivo; il
    /// contenuto di lettura non è toccato (additivo, fuori dallo stream).
    private func announceUnderline(_ message: String) {
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}
