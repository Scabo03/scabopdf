# Indice della cartella `docs/`

Come leggerlo: le voci di `docs/` sono raggruppate per area, in ogni area prima le **attive** (si consultano o si aggiornano oggi) e poi le **storiche** (fotografie di un momento passato, superate o di una fase conclusa), ciascuna col motivo dello stato, la data dell'ultimo commit e a che cosa serve. Nel giro del 12 dicembre 2026 nessuna voce si è spostata né cancellata, salvo il CARRYOVER, la cui storia è passata nell'archivio.

> **Note sul metodo.** Fotografia al commit `652d323` (12 dicembre 2026): 78 documenti `.md` e le cartelle `analysis/` e
> `salvage/` (80 voci), più le voci di questo giro (`INDICE.md` e la cartella `archivio/`). Le date sono quelle di
> `git log -1 --format=%cs` prima di questo giro (campo); il giro del 12 dicembre ha poi sostituito in molti documenti i nomi
> d'autore, i titoli e i nomi dei file d'origine con le sigle v01-v52 (decisione 42), senza toccarne il contenuto. Quattro commit
> del 18 e 19 ottobre 2026 (`0d111cd`, `57d4d53`, `73a8216`, `317d44f`) avevano solo tolto dai documenti il testo dei volumi e i
> nomi d'origine: dove l'ultimo commit è uno di questi, fra parentesi c'è la data dell'ultimo commit di contenuto. Le descrizioni
> vengono dall'inizio e dalle intestazioni di ogni documento (fonte). Lo stato è un giudizio (dedotto) dalle note in testa ai
> documenti, dalle citazioni nei documenti vivi e nel codice; dove è incerto, la voce lo dice.
>
> **Da leggere per primi:** `REGOLE_DEI_GIRI.md` (le regole di ogni giro), `CARRYOVER.md` (lo stato), `LAYER2_PRODUCT_DECISIONS.md`
> (il prodotto), `RELEASE_TESTFLIGHT.md` (il rilascio). **Si aggiorna** quando un documento nasce, cambia stato o cambia posto.

## 1. Stato e regole del progetto

- **`INDICE.md`** — attivo, nuovo il 12 dicembre 2026. Questo indice.
- **`REGOLE_DEI_GIRI.md`** — attivo — 2026-12-29. Le regole di ogni giro di lavoro (apertura e permessi, fermarsi e
  chiedere, Mac e simulatori, codice e lettura, git e pubblicazione, reti, TestFlight, chiusura e referto), con i rimandi a quelle che
  stanno altrove. I prompt dei giri le richiamano per nome.
- **`CARRYOVER.md`** — attivo, aggiornato a ogni giro — versione 3.19 del 2 gennaio 2027 (giro di studio «il motore di lettura e le piattaforme»). Lo stato vero di
  oggi, da avere davanti all'apertura di ogni giro: le app e le build, le decisioni che pesano (rimando a LAYER2 § 12.16), le domande aperte,
  la coda dei lavori, i laboratori, e una riga per ciascuno degli ultimi giri.
- **`archivio/`** (cartella, 1 file: `CARRYOVER_STORICO.md`) — storico per natura, dal 12 dicembre 2026. Il CARRYOVER fino alla
  versione 2.84 (9 dicembre 2026) com'era: la testata con le righe di versione, il contesto, le regole fisse di allora, gli STATI dei
  giri dal più recente a maggio, l'avanzamento del Layer 1, la cronologia delle sessioni, le note operative. Dal 27 dicembre in fondo
  stanno anche i blocchi dei giri dal 12 dicembre, le voci chiuse e le regole della 3.12, e il blocco di ogni giro nuovo. Un riferimento
  a «CARRYOVER 2.xx» o 3.xx, o a uno «STATO» di un giro, porta qui.

## 2. Prodotto e app dell'iPad (Layer 2)

### Attivi

- **`LAYER2_PRODUCT_DECISIONS.md`** — attivo, il documento di prodotto — 2027-01-01. Il comportamento dell'app e il
  perché: principi d'accessibilità inderogabili, architettura dell'interfaccia, i tre Layout, note, segnalibri e tag,
  sottolineature, split screen, libreria e importazione, ricerca, cornice legale, e le decisioni numerate del maintainer
  (§ 12.16, fino alla 58 del 28 dicembre: il testo aggiunto). Il dettaglio «React Native» del § 1.1 è superato dalla migrazione
  a Swift (fonte: `CLAUDE.md`).
- **`CURE_MIRATE.md`** — attivo, registro delle cure mirate — 2026-11-21. Il metodo e il registro delle cure mirate:
  regole accese solo su un documento preciso, riconosciuto dall'impronta del contenuto, per lo studio del maintainer;
  meccanismo, reti obbligatorie, come aggiungere o togliere una voce (decisione in LAYER2 § 0-ter).
- **`ANCORE_ANNOTAZIONI.md`** — attivo, riferimento di una capacità dell'app — 2027-01-01. Le ancore per contenuto che
  tengono al loro posto segnalibri, tag e sottolineature dopo una rielaborazione, la rete sulle annotazioni e l'offerta di
  rielaborazione; citato dal codice di ScaboCore, ScaboChain e dei test (campo).
- **`FRONT_MATTER.md`** — attivo, riferimento di una capacità — 2026-11-21. Come l'app riconosce e toglie dal flusso
  l'apparato iniziale dei volumi (frontespizio, indice, colophon, pagina legale) e protegge prefazioni e introduzioni:
  mappa del corpus, segnali, verifica con doppia rete. Ritoccato il 21 novembre (giro «modulo e sommario»).
- **`BACK_MATTER.md`** — attivo, riferimento di una capacità — 2026-11-21. Lo stesso per l'apparato finale (colophon,
  indici in coda, indici dei nomi e delle fonti), separato dal contenuto da proteggere; citato da ScaboCore (campo).
- **`RISORSE_VISIVE.md`** — attivo, riferimento tecnico — 2026-10-18. Tabelle e figure annunciate nella lettura come
  «risorse visive»: che cosa fa l'app, architettura, prefiltro, modello e guardia, prestazioni, reti, limiti dichiarati.
  Il comportamento per l'utente è in LAYER2 § 7.9.
- **`NOTES_BINDING.md`** — attivo, riferimento di una capacità (incerto: non aggiornato da luglio) — 2026-10-18 (contenuto
  2026-07-09). L'aggancio richiamo↔nota e il piazzamento delle note sull'iPad (ScaboCore `NoteBinding.swift`), con le
  estensioni successive: ricucitura delle note spezzate, Dottrina Inline, note per articolo, note normative Akoma Ntoso. Il
  capitolo note è chiuso dal 18 ottobre; alcuni percorsi sono di allora (`DocumentProcessor.swift` oggi sta in ScaboChain,
  campo).
- **`GLOSSE_LATERALI.md`** — attivo, riferimento di una capacità (incerto: non aggiornato da giugno) — 2026-10-18
  (contenuto 2026-06-21). Indagine e realizzazione del riconoscimento delle glosse a margine (categoria `MARGINAL_GLOSS`,
  riconoscimento geometrico, scarto dal flusso) con le sue reti; citato dal codice di ScaboCore (campo).
- **`ANALYSIS_ACCESSIBILITA_AREE_SCOPERTE.md`** — attivo, la mappa WCAG (ferma al 19 ottobre, salvo il movimento, aggiornato il 20
  dicembre 2026) — 2026-10-19. Le
  aree d'accessibilità ancora scoperte: ricognizione, mappatura di conformità WCAG 2.1 AA criterio per criterio, piano a
  fasi, registro dell'onestà (che cosa è provato e che cosa va validato sul campo), bivi per il maintainer.
- **`DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md`** — attivo, riferimento: realizzato l'11 luglio 2026, ampliato dal 20 al 22 dicembre 2026 col
  § 9 (le atmosfere, gli assi nuovi, le altre schermate: decisioni 48, 49 e 51). Il sistema d'accessibilità visiva della lettura e dell'app:
  preset e assi, temi interni contro impostazioni di sistema, guida di lettura, scelta del tema alla prima apertura, decorazioni, pulsanti,
  luminosità del testo; citato dal codice (`ReadingStyle.swift`, `Preferences.swift`, campo). Le note in testa dicono che cosa del disegno
  di luglio è superato, cambiato o rimasto sulla carta.

### Storici

- **`MAPPA_DIVISIONE_LAVORO.md`** — storico: la mappa è dell'agosto 2026 e l'officina è poi confluita nell'app per Mac —
  2026-10-08. Dove vive ogni capacità (app dell'iPad o officina sul Mac) e che cosa vede un utente senza Mac. Il principio
  del § 0 è permanente e vive in LAYER2 § 0-bis.

## 3. App per Mac e officina

### Attivi

- **`DISEGNO_LETTURA_MAC.md`** — attivo, riferimento di lungo periodo — 2026-11-21. Il disegno della lettura in ScaboPDF
  per Mac: vista AppKit con elementi d'accessibilità, parlato dal modulo condiviso, note e suoni, rotori e tastiera,
  provenienza dei libri, pacchetto e distribuzione, piano a tappe, prove d'orecchio. Rifatto l'8 novembre per l'app unica.
- **`DEPOSITO_XIAOMI.md`** — attivo, in attesa — 2026-11-29. Le istruzioni brevi per depositare la conversione del modello
  Xiaomi-OCR-0 per il catalogo del Mac (decisione 39): il passo si fa dopo la trasmissione, con l'accesso del maintainer;
  fino ad allora il modello resta provvisorio (fonte: CARRYOVER, giro del 28-29 novembre).
- **`ULTRAFOCUS_INBOX.md`** — attivo (incerto) — 2026-11-12. La casella delle voci rimandate all'officina del Mac, ciascuna
  col suo peso, il motivo e lo strato (strutturale o testuale); molte chiuse, alcune ancora aperte (le ultime del 6-7
  novembre, § H). Incerto perché nessuno STATO dei giri dal 26 novembre la cita (campo).

### Storici

- **`ANALYSIS_ULTRAFOCUS_MACOS.md`** — storico: studio e diario dell'arco «ultrafocus», poi confluito nell'app unica per
  Mac — 2026-11-08. L'officina macOS per i casi dubbi coi modelli locali: ricognizione, piano a fasi, pannello dei modelli,
  istruzioni per file, giri costruttivi da agosto a ottobre.
- **`ULTRAFOCUS_GATE_BENCH.md`** — storico: il banco dei giri di agosto — 2026-10-18 (contenuto 2026-08-12). L'elenco senza
  testo dei casi del banco del «gate» dell'ultrafocus e gli esiti dei sei giri di agosto.
- **`MAC_BASE.md`** — storico, lo dice la sua nota del 16 ottobre — 2026-11-12. La base dell'app Mac del primo giro (5-6
  ottobre): che cosa esisteva, inventario delle capacità, tre forme a confronto, prove sul campo; le decisioni successive lo
  superano in più punti.
- **`MAC_FACILITAZIONE_MODELLI.md`** — storico: studio del primo giro Mac, superato dalle decisioni di LAYER2 § 12.16 —
  2026-11-18. Le vie per far usare i modelli locali a un utente cieco poco pratico (cinque vie con schede, ruoli,
  inclinazione); le note in testa, fino al 18 novembre, dicono che cosa è cambiato.
- **`STUDIO_LETTURA_MAC.md`** — storico: lo studio che precede il disegno — 2026-11-12. Come VoiceOver del Mac legge un
  testo lungo e strutturato, Catalyst contro una vista nativa, il confronto automatico con l'iPad, la raccomandazione; con le
  decisioni del maintainer del 20 ottobre e le parti segnate «Superato».
- **`MISURA_STRUTTURA_NATIVA.md`** — storico: misura chiusa del 12 ottobre — 2026-10-12. Se strumenti nativi compatibili
  con lo store riconoscono la struttura delle pagine (note, didascalie, tabelle, titoli, ordine di lettura) quanto docling:
  verdetto sì, col modello Heron in Core ML.

## 4. Rilascio, ambiente e reti di prova

### Attivi

- **`RELEASE_TESTFLIGHT.md`** — attivo, aggiornato a ogni caricamento — 2026-12-27. La procedura di pubblicazione su
  TestFlight dell'iPad e del Mac (stesso record App Store): parte comune (chiavi, tester, note «Cosa testare», lezioni dei
  caricamenti), corsie `fastlane`, numeri di build (iPad ultima 79, Mac ultima 15), controlli prima e dopo, storia delle
  build; nella parte del Mac il contenitore in comune e il diario della diagnostica.
- **`STUDIO_PIATTAFORME.md`** — attivo — 2027-01-02. Lo studio su repo, App Store Connect e distribuzione: le ipotesi sul repo, l'app per iPhone e iPad verso lo store e che cosa le
  manca, il Mac nello store o fuori (certificati, notarizzazione, aggiornamenti, prima installazione con VoiceOver, licenze), la libreria del Mac, dispositivi e sistemi. Sono
  proposte: le decisioni restano in LAYER2.
- **`VALIDATION_LOOP.md`** — attivo, riferimento dello script dei test — 2026-12-23. Come si lancia
  `app/ios/scripts/validate.sh` (i test dei cinque pacchetti di `app/ios` e dell'app per iPhone e iPad, con un verdetto verde o
  rosso; quelli del Mac si lanciano a parte), che cosa significano l'uscita e i codici d'uscita, i prerequisiti.
- **`GENERAZIONI_LETTORE.md`** — attivo, riferimento della doppia rete — 2027-01-01. Il lettore PDF di sistema cambia fra
  iOS 26.5 e 27: la doppia rete (iOS 27 principale, 26.5 secondario) e come si rifà con un comando, il passo che confronta il
  letto con l'estratto (dal 23 dicembre), il giudizio delle differenze contro la pagina stampata, l'etichetta di generazione e la
  politica per la cache.

### Storici

- **`VERIFICA_AMBIENTE_XCODE27.md`** — storico: fotografia dell'ambiente al 5 ottobre — 2026-10-18 (contenuto 2026-10-05).
  La verifica dopo il salto a macOS 27, Xcode 27 e Swift 6.4: suite, avvisi del compilatore, catena di rilascio, confronto
  di rendering, il ponte MCP verso Xcode provato e spento.
- **`DEPLOY_RECON.md`** — storico: la prima build TestFlight, giugno 2026 — 2026-06-13. La ricognizione dello stato del
  rilascio prima della prima build TestFlight (passaggio da React Native a Swift, identificativo dell'app, configurazioni).
  Superato da `DEPLOY_READY.md` e poi da `RELEASE_TESTFLIGHT.md`.
- **`DEPLOY_READY.md`** — storico: la prima build TestFlight, giugno 2026 — 2026-06-13. La preparazione senza segreti
  della prima build TestFlight (sistema minimo di allora, lista d'esecuzione). Superato da `RELEASE_TESTFLIGHT.md`.

## 5. Banchi e misure

- **`BANCO_OCR.md`** — attivo, aggiornato a ogni giro di misura — 2026-12-09. Il report del banco OCR: banco puro contro
  modelli dentro le app, metodo, misure, controllo semantico, scansioni, tempi ed energia, giro per giro (§ 0-54, fino a
  Qwen 4 come arbitro, 8-9 dicembre). Dal suo § 50.4 viene la regola dei documenti scritti solo con gli strumenti per i
  file (fonte: `CLAUDE.md`).
- **`BANCO_FINANZA.md`** — attivo — 2027-01-02 (§ 12.1: i giri fatti, con le misure; § 13.2: come si rimisura oggi). Il banco di banca e finanza: come l'app, i suoi modelli e sette strumenti di laboratorio leggono
  trentuno documenti nuovi (v53-v83), contro una verità letta a occhio. Metodo e metriche, risultati per dimensione e per famiglia, lingua, tabelle e
  grafici, tempi, la riflessione sull'albero con le regole candidate, la proposta di giri futuri, come si rimisura.
- **`STUDIO_MOTORE.md`** — attivo — 2027-01-02. Lo studio del motore di lettura nuovo: la qualità vera sui 52 volumi (104 pagine lette a occhio), perché le pagine non sono buone,
  i modelli d'impaginazione a confronto, il prototipo con PP-DocLayoutV4 misurato sui documenti interi e su pagine di controllo, il giudizio coi criteri scritti prima, quanto costa,
  quanto manca al 98 per cento, e il primo giro di attuazione pronto da lanciare.
- **`STORICO_MISURE.md`** — attivo, registro obbligatorio — 2027-01-02. Il registro storico delle misure che contano per
  lo speciale radiofonico: una riga per ogni versione misurata, col commit, la correzione che ha causato il cambiamento e il
  paragrafo d'origine (regola «i dati di misura non si buttano», `CLAUDE.md`).
- **`BANCO_CORRETTORE.md`** — attivo — 2026-12-09. Il banco del correttore semantico: un modello locale usato come
  giudice, non come scrittore, porta verso zero gli errori di lettura senza inventarne? Metodo, candidati, risultati, frasi
  per la trasmissione; § 8 su Qwen 4 come arbitro (8-9 dicembre).
- **`FRASI_TRASMISSIONE.md`** — attivo fino alla trasmissione — 2026-12-09. L'elenco unico delle frasi da dire in onda
  nello speciale radiofonico sugli OCR, OCR ed embedding insieme, coi rimandi ai paragrafi dei banchi da cui vengono i
  numeri. Se la trasmissione sia già avvenuta: non verificato; dopo, il documento diventa storico.
- **`BANCO_EMBEDDING.md`** — attivo, fonte dei numeri sulla ricerca (incerto: il banco è concluso) — 2026-12-01. Cercare
  per significato nei libri letti coi modelli locali, al banco e dentro le app (Core ML e GGUF in Swift), contro la ricerca
  per parole; concluso nel giro del 23 novembre e rivisto il 24, con aggiunte e correzioni fino al 1° dicembre.

## 6. Pipeline Python (Layer 1) e schema

> La pipeline Python in `pipeline/` non riceve commit di contenuto dal 26 maggio 2026 (campo: dopo, solo la pulizia del 18
> ottobre e la sostituzione dei nomi del 12 dicembre). Lo schema JSON 0.7.0 resta però il contratto del modello di documento
> anche nell'app: ScaboCore ne tiene la copia (`SchemaTypes.swift`, `Taxonomy.swift`, `SUPPORTED_SCHEMA_VERSION = "0.7.0"`,
> campo).

### Attivi

- **`ARCHITECTURAL_NOTES.md`** — attivo, riferimento da leggere prima di toccare `pipeline/` o lo schema — 2026-12-27. Le note architetturali
  della pipeline (tier di classificazione, interfaccia dei plugin, i plugin dei corpora, backend XML ed EPUB, i pattern da (a) a (ffff)) e
  la decisione E rinviata, passate il 27 dicembre dal `CLAUDE.md`, identiche.
- **`SCHEMA_v0.7.0.md`** — attivo, riferimento del contratto in vigore (incerto) — 2026-05-25. La descrizione narrativa
  dello schema 0.7.0, il contratto fra il Layer 1 e l'app: riferimento campo per campo, le quattro categorie nuove per le
  modificazioni Akoma Ntoso, invarianti, compatibilità con la 0.6.0, disciplina dello schema.
- **`json-schema-versioning.md`** — attivo, riferimento (incerto) — 2026-05-25. La politica SemVer dello schema: stato
  corrente 0.7.0, quando si passa alla 1.0.0, procedura per cambiarlo.
- **`SCHEMA_CHANGELOG.md`** — attivo, riferimento (incerto) — 2026-05-25. Il registro delle versioni dello schema dalla
  0.1.0 alla 0.7.0, con motivi e campi cambiati.

### Storici

- **`ARCHITECTURE.md`** — storico: bozza di maggio, superata in più punti (lo dice la sua nota del 13 giugno) — 2026-10-18
  (contenuto 2026-06-13). La guida operativa a liste di controllo del Layer 1 (profilazione, estrazione, classificazione,
  ricostruzione, apparato, schema, emissione) e del vecchio Layer 2 React Native. `ARCHITECTURAL_NOTES.md` cita ancora il suo
  § 2.4 per l'interfaccia dei plugin.
- **`AUDIT_2026-05-13.md`** — storico: fotografia del 13 maggio — 2026-05-13. L'audit del Layer 1 generico prima della
  fase dei plugin di corpus: rilievi minori, otto rilievi sostanziali, raccomandazioni.
- **`DEVELOPMENT.md`** — storico: fase della pipeline Python, oggi dormiente — 2026-06-13. L'avvio locale della pipeline
  (ambiente virtuale, hook pre-commit, comandi, rigenerazione dello schema); per l'app rimanda a `validate.sh`. L'hook
  pre-commit che descrive non è installato su questo clone (campo).
- **`PLUGIN_DEVELOPMENT.md`** — storico: pipeline dormiente — 2026-05-21. La guida per scrivere un nuovo plugin di corpus
  in Python: il contratto a sette metodi, `matches()`, i tre agganci di rifinitura, avvisi, test, disciplina dello schema.
- **`XML_PARSING.md`** — storico: pipeline dormiente — 2026-05-26. La guida del backend Python per gli export Akoma Ntoso
  di Normattiva (rilevatore, parser, emettitore, baseline N-*). L'import Akoma Ntoso dell'app è un porto in Swift (ScaboCore
  `AknParser.swift`, campo).
- **`EPUB_PARSING.md`** — storico: pipeline dormiente — 2026-05-25. La guida del backend Python per gli EPUB di Normattiva
  prodotti dal Poligrafico dello Stato (rilevatore, parser delle due famiglie, baseline E-*).
- **`OCR_NORMALIZATION.md`** — storico: pipeline dormiente — 2026-05-20. La normalizzazione OCR del plugin Python per le
  voci d'enciclopedia acquisite da scansione: lessico, sostituzioni, registro reversibile delle correzioni.
- **`ANALYSIS_AKN_MODIFICATIONS.md`** — storico: pipeline dormiente — 2026-05-26. L'analisi del mapping delle modificazioni
  Akoma Ntoso (atti che modificano e atti modificati) nel backend Python, che ha portato lo schema alla 0.7.0.
- **`SCHEMA_v0.6.0.md`** — storico: versione superata — 2026-10-18 (contenuto 2026-05-20). Lo schema 0.6.0 (la classe di
  lunghezza delle note).
- **`SCHEMA_v0.5.0.md`** — storico: versione superata — 2026-05-19. Lo schema 0.5.0 (la reversibilità strutturale delle
  trasformazioni).
- **`SCHEMA_v0.4.0.md`** — storico: versione superata — 2026-10-18 (contenuto 2026-05-17). Lo schema 0.4.0 (le voci
  strutturate dell'indice generale). Il suo § 6 sulla disciplina dello schema è ancora citato dal `CLAUDE.md`.
- **`SCHEMA_v0.3.0.md`** — storico: versione superata — 2026-10-18 (contenuto 2026-05-14). Lo schema 0.3.0 (le voci
  strutturate del sommario di capitolo).
- **`SCHEMA_v0.2.0.md`** — storico, lo dice la sua testata — 2026-05-14. Lo schema 0.2.0 (il registro delle
  trasformazioni).
- **`SCHEMA_v0.1.0.md`** — storico, lo dice la sua testata — 2026-05-13. Il primo schema del contratto.
- **`analysis/`** (cartella, 13 file) — storico: fase della pipeline Python — 2026-10-18 (contenuto 2026-05-20). Le
  analisi tecniche dei corpus editoriali (manuali, codici, enciclopedia, banche dati giuridiche, materiali di studio) e una
  sintesi trasversale dei manuali, scritte fra il 9 e il 20 maggio 2026 per i plugin del Layer 1. Dal 20 dicembre 2026 le sei
  analisi dei manuali portano il nome del loro plugin (`ANALYSIS_MANUALE_GIAPPICHELLI`, `ANALYSIS_MANUALE_BIC`,
  `ANALYSIS_MANUALE_UTET_WOLTERSKLUWER`, `ANALYSIS_MANUALE_ZANICHELLI_GIURIDICA`, `ANALYSIS_COMPENDIO_UTET`,
  `ANALYSIS_MANUALE_GIUFFRE_DIRETTO`), non più un nome d'autore (decisione 42).

## 7. Analisi e diagnosi dei giri passati

Tutte storiche: ciascuna fotografa un giro chiuso, e il suo esito vive nel codice, in LAYER2 o in un documento attivo. In
ordine di data.

- **`PDFKIT_EXPLORATION.md`** — storico: fase esplorativa chiusa il 12 giugno — 2026-10-18 (contenuto 2026-06-12). I fatti
  grezzi dell'estrazione con PDFKit su tre documenti reali, senza giudizio; da qui la conferma di PDFKit come estrattore.
- **`ANALYSIS_READING_VIEW_PAGINATION.md`** — storico: decisione presa — 2026-06-13. La diagnosi «array piatto» contro
  «paginato ma continuo» per la vista di lettura, misurata sulla specifica di prodotto; la scelta vive in LAYER2 § 3.3 e §
  4.
- **`ANALYSIS_INDICE_TOC.md`** — storico: indagine chiusa — 2026-10-18 (contenuto 2026-06-13). Perché indici e sommari
  venivano letti come corpo dal plugin generico, e le opzioni d'intervento; il riconoscimento è poi arrivato con
  `FRONT_MATTER.md` (dedotto).
- **`ANALYSIS_INDICE_DUE_COLONNE_ORDINE.md`** — storico: referto di chiusura del 20 giugno — 2026-06-20. L'ordine di
  lettura degli indici a due colonne è già giusto con PDFKit; il riordino per colonna non è entrato nel codice.
- **`ANALYSIS_MEMORY_REFRESH_NOTE_DIFFERITE.md`** — storico: capitolo note chiuso il 18 ottobre — 2026-10-18 (contenuto
  2026-06-23). Esplorazione per calibrare il «rinfresco della memoria» delle note lunghe differite: distribuzioni, giudizio,
  proposta di regola coi numeri.
- **`PDFKIT_EXTRACTOR.md`** — storico: il registro della decisione di giugno — 2026-06-28. Perché l'estrattore PDFKit è
  stato trapiantato e non riscritto, che cosa è cambiato, come è stato verificato. I percorsi sono di giugno: l'estrattore
  oggi sta in ScaboChain, e il suo codice cita ancora questo documento per la motivazione (campo).
- **`ANALYSIS_IMPORT_NORMATTIVA.md`** — storico: piano eseguito nei giri di luglio — 2026-07-08. Ricognizione e piano per
  importare nell'app i testi normativi in Akoma Ntoso ed ePub; l'import Akoma Ntoso c'è (ScaboCore `AknParser.swift`,
  campo; `NOTES_BINDING.md` § 13, fonte).
- **`ANALYSIS_ACCESSIBILITA_VISIVA_LETTURA.md`** — storico: studio realizzato l'11 luglio — 2026-07-11. Ricerca fondata
  sugli standard per l'accessibilità visiva e cognitiva della lettura (dislessia, ipovisione, percezione dei colori,
  attenzione); il risultato è `DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md`.
- **`ANALYSIS_CLASSIFICATION_ARCHITECTURE.md`** — storico: fotografia del 14 luglio — 2026-07-14. Studio
  dell'architettura di classificazione sull'iPad: mappa verificata sul codice, limiti, un'unità d'attivazione migliore,
  piano a fasi.
- **`ANALYSIS_NOTA_VS_BIBLIOGRAFIA.md`** — storico: misura chiusa del 14 luglio — 2026-10-18 (contenuto 2026-07-14).
  Nessun discriminatore meccanico regge fra nota di contenuto e bibliografia; la voce è passata all'officina
  (`ULTRAFOCUS_INBOX.md`).
- **`INVENTARIO_CLASSIFICAZIONE_APERTI.md`** — storico: il verbale del giro del 14 luglio, con le aggiunte del 18 luglio
  e del 7 agosto — 2026-10-18 (contenuto 2026-08-07). I difetti aperti della classificazione con la decisione «risolvi ora
  o archivia» (archiviati con misura); dal 7 agosto le voci rimaste stanno in `ULTRAFOCUS_INBOX.md`, «la lista viva da
  spuntare» (fonte: la sua nota del 7 agosto).
- **`DIAGNOSI_CODICI_COLONNE.md`** — storico: realizzato e chiuso il 12 agosto — 2026-08-12. Diagnosi e progetto della
  separazione dell'apparato dei codici interfogliato a due colonne, con le quattro reti e il residuo dichiarato.
- **`DIAGNOSI_INTESTAZIONI.md`** — storico: curato il 5 ottobre — 2026-10-19 (contenuto 2026-10-05). Il riconoscimento dei
  titoli di paragrafo e di sezione: causa prima, censimento, giudizio sulle regole; la cura è `CURA_INTESTAZIONI.md`.
- **`PROPOSTA_CURA_INTESTAZIONI.md`** — storico: proposta del 5 ottobre, seguita dalle cure dei giorni dopo —
  2026-10-05. Le cure proposte in ordine di guadagno e rischio: titoli numerati, documenti monotipografici, salto
  nota↔richiamo, testatine, abbreviazioni, una decisione di prodotto sul differimento. Tre voci curate lo stesso giorno
  (`CURA_INTESTAZIONI.md`), monotipografici e testatine nei giri del 7-8 ottobre (`TITOLI_MONOTIPOGRAFICI.md`,
  `TESTATINE_MISURA_STRUTTURA.md`); l'esito della decisione sul differimento non è verificato qui.
- **`CURA_INTESTAZIONI.md`** — storico: giro chiuso del 5 ottobre — 2026-10-18 (contenuto 2026-10-05). La cura del canale
  dei titoli numerati, delle abbreviazioni e del salto nota↔testo, con le misure; il codice vive in ScaboCore
  (`NumberedTitles.swift`, `NoteJump.swift`, campo).
- **`RIELABORAZIONE_PROGETTO.md`** — storico: costruito, lo dice la sua nota del 7 ottobre — 2026-10-07. L'accertamento
  sulla sopravvivenza delle annotazioni e il progetto dell'offerta di rielaborazione; il riferimento attuale è
  `ANCORE_ANNOTAZIONI.md`.
- **`TESTATINE_MISURA_STRUTTURA.md`** — storico: giri del 7-8 ottobre — 2026-10-08. Testatine e piè di pagina: diagnosi,
  misura di struttura, cura nel tronco, reti sulle due generazioni.
- **`TITOLI_MONOTIPOGRAFICI.md`** — storico: giri dei titoli della fase mobile, chiusi l'8 ottobre (incerto) — 2026-10-08.
  La misura dei titoli (strumento `misura_titoli.py`) e il canale dei documenti monotipografici, con le cure dei giri dei
  titoli. Lo strumento non è stato toccato dall'8 ottobre (campo).
- **`CONTEGGIO_NOTE_SPEZZATE.md`** — storico: capitolo note chiuso il 18 ottobre — 2026-10-18. La misura delle note
  spezzate fra pagine che l'iPad lasciava aperte, prima e dopo le cure (build 55-58), con i 202 casi giudicati.

## 8. Storia: l'inizio del progetto, l'era React Native, i bilanci di fase

- **`SPECS.md`** — **attivo per il § A** (l'identità visiva: atmosfere, tavolozze, soglie di contrasto, decorazioni, pulsanti, movimento),
  riscritto il 20 dicembre 2026 e aggiornato il 21 e il 22 (decisioni 48, 49 e 51); storico per il resto, superato per il prodotto da
  `LAYER2_PRODUCT_DECISIONS.md`. Le specifiche di progetto v0.4 (identità, accessibilità, input, pipeline, Layout, interfaccia,
  tecnologie); la nota del 13 giugno segna i punti superati. Il § 5.4, del 14 e 15 dicembre 2026, riassume la guida con la voce e rimanda
  alla decisione 47 e al copione.
- **`LAYER2_NATIVE_READING_MODULE.md`** — storico: era React Native — 2026-05-29. La proposta del modulo nativo di lettura
  dentro l'app React Native.
- **`LAYER2_AUDIT_REPORT.md`** — storico: era React Native — 2026-05-30. L'audit strutturato dell'app React Native prima
  di TestFlight, su cinque assi.
- **`LAYER2_EDGE_CASES.md`** — storico: era React Native — 2026-05-30. Il registro dei casi limite visti consumando le
  baseline del Layer 1 nell'app React Native; un commento di ScaboCore (`Layouts.swift`) lo cita ancora (campo).
- **`LAYER2_CATEGORY_TAXONOMY.md`** — storico: era React Native — 2026-05-31. La tassonomia delle categorie del plugin
  generico, compagna di un file TypeScript che non esiste più (campo); il contratto vive, tradotto, in ScaboCore
  `Taxonomy.swift` (fonte: la sua testata).
- **`LAYER2_STRUCTURAL_VALIDATION.md`** — storico: era React Native — 2026-05-31. Il confronto strutturale fra il plugin
  generico e le baseline del Layer 1, in TypeScript; la traduzione vive in ScaboCore `StructuralComparison.swift` (fonte:
  la sua testata).
- **`LAYER2_TEST_FRAMEWORK.md`** — storico: era React Native — 2026-05-31. La piramide dei test e l'osservabilità dell'app
  React Native; un messaggio di ScaboCore (`StructuralComparison.swift`) rimanda ancora al suo § 3 (campo).
- **`SWIFT_MIGRATION_PLAN.md`** — storico: migrazione eseguita a giugno — 2026-10-18 (contenuto 2026-06-13). Il piano di
  migrazione da React Native a Swift puro (inventario, fasi, verifica, rischi); React Native è stato demolito il 13 giugno
  (campo, commit `d4c839c`).
- **`CHECKUP_SALUTE.md`** — storico: referto del 13 giugno — 2026-06-13. Il check-up di sola lettura del repository dopo la
  migrazione: rischi, debiti di test, residui della demolizione, documentazione disallineata.
- **`salvage/`** (cartella, 3 file) — storico: salvataggio del 13 giugno — 2026-06-13. Un README e due file Swift (la
  vecchia vista di lettura e il canale di log diagnostico) copiati prima della demolizione di React Native, non compilati; la
  scelta se riportarli nell'app o toglierli è lasciata al maintainer (`CHECKUP_SALUTE.md` § 3.2).
- **`BILANCIO_FASE_MOBILE.md`** — storico: fase mobile chiusa — 2026-11-12. Il bilancio della fase mobile prima di quella
  del Mac (titoli e testatine, voci aperte, prerequisiti del Mac), con le appendici dei giri fino al 18 ottobre; l'ultimo
  ritocco sono le note sulle decisioni del 12 novembre.

## Riepilogo

87 voci: le 80 di prima del 12 dicembre più `INDICE.md`, la cartella `archivio/`, `BANCO_FINANZA.md`, `REGOLE_DEI_GIRI.md`,
`ARCHITECTURAL_NOTES.md`, `STUDIO_MOTORE.md` e `STUDIO_PIATTAFORME.md`. Attive 31: 3 nello stato del progetto
(`INDICE.md`, `REGOLE_DEI_GIRI.md`, `CARRYOVER.md`), 10 nel prodotto, 3 nel Mac, 4 nel rilascio, 7 nei banchi, 4 nella pipeline e nello schema. Storiche 56: 1 nello
stato del progetto (`archivio/`), 1 nel prodotto, 6 nel Mac, 3 nel rilascio, 15 nella pipeline e nello schema, 19 fra analisi e
diagnosi, 11 nella storia.
