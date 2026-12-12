# ScaboPDF — CARRYOVER 3.0

> Versione **3.0**, 12 dicembre 2026, giro «manutenzione, ordine e doppi controlli». Il documento dice **lo stato vero di oggi**:
> le app e le build, le decisioni del maintainer, le domande aperte, la coda dei lavori, i laboratori e le regole fisse. La storia
> (gli stati dalla versione 2.84 del 9 dicembre 2026 fino a maggio, la cronologia delle sessioni, i tipi di documento analizzati, le
> note operative) è passata **com'era** in [`docs/archivio/CARRYOVER_STORICO.md`](archivio/CARRYOVER_STORICO.md): vedi la sezione 7.
>
> Prima di ogni scelta di prodotto, d'interfaccia o della vista di lettura si legge **`docs/LAYER2_PRODUCT_DECISIONS.md`**, il
> documento di prodotto (il dettaglio «React Native» del suo § 1.1 è superato dalla migrazione a Swift e UIKit, conclusa; la specifica
> di comportamento resta vincolante). Le regole d'interazione e di prudenza stanno nel `CLAUDE.md` del repo; i rilasci in
> `docs/RELEASE_TESTFLIGHT.md`; la mappa dei documenti in `docs/INDICE.md`.
>
> **Come si aggiorna.** Ogni giro rinnova le sezioni 1-6 (sempre la riga delle build: iPad e Mac, build più recente e build
> successiva) e mette in fondo alla sezione 8 un blocco breve con il suo esito. Quando i blocchi della sezione 8 superano il mese,
> passano com'erano in fondo all'archivio.

---

## 1. Le app e le build (12 dicembre 2026)

- **iPad e iPhone** (app ScaboPDF, `com.scabo.scabopdf`): ultima build **70** (main `1d046fa`, 9 dicembre 2026), prossima **71**. Su App
  Store Connect (lettura del 12 dicembre, sola lettura): VALID, dettagli beta presenti, tester interni IN_BETA_TESTING (il gruppo interno
  «ScaboPDF Sperimentazione» riceve tutte le build), esterni non inviata; scade il 9 marzo 2027. Ai tester esterni («ScaboPDF Prova
  esterna») resta la build **65** (IN_BETA_TESTING per gli esterni), che scade l'8 febbraio 2027.
- **Mac** (ScaboPDF per Mac, stesso record): ultima build **7** (9 dicembre 2026), prossima **8**; VALID, tester interni IN_BETA_TESTING;
  scade il 9 marzo 2027. Agli esterni la build **2** (BETA_APPROVED), che scade il 16 febbraio 2027.
- **Sistema minimo 26** per iPhone, iPad e Mac (decisione 43); Xcode 27.2 sul Mac di sviluppo.
- **Il codice.** App dell'iPad `app/ios/ScaboApp`; pacchetti ScaboCore (modello, lettura, plugin, parlato), ScaboChain (la catena di
  elaborazione comune a iPad e Mac, l'estrattore PDFKit), ScaboPageStructure (il modello d'impaginazione in Core ML, pesi in Git LFS);
  il pacchetto del Mac `app/macos/ScaboMac` (ScaboMacKit con l'officina e il pannello «Modelli e officina», ScaboMacLettura, ScaboMacOCR
  con llama.cpp b11429 per GLM lettura pagine). La pipeline Python `pipeline/` (Layer 1, schema JSON 0.7.0) è in gran parte dormiente:
  l'app legge i PDF da sé con la catena.
- **Le reti** di ogni giro che tocca la catena, la lettura o il Mac: sezione 6 e `docs/RELEASE_TESTFLIGHT.md`.

## 2. Le decisioni del maintainer

Stanno tutte in `docs/LAYER2_PRODUCT_DECISIONS.md`: il prodotto nei §§ 0-12, le decisioni numerate della lettura e dei giri dal 20
ottobre 2026 nel **§ 12.16** (da 1 a **46**, l'ultima del 9 dicembre). Le più recenti, in una riga (il testo che vale è quello di LAYER2):

- 33-41 (28 novembre): un difetto nuovo solo su testo che prima non si sentiva non è un peggioramento, ma va elencato per un giro
  futuro; nella ricerca nella libreria
  prima la frase esatta; nelle ricerche per numero «lo stesso articolo di sopra»; un segnale solo sulla prima riga dei passi pertinenti;
  la ricerca sull'iPad conta tutte le parole in una passata; tempo massimo per pagina nella lettura di Vision sul Mac; Xiaomi-OCR-0
  resta provvisorio; la stima del tempo prima di leggere una scansione; il lettore preimpostato non cambia.
- 42 (28 novembre): i nomi d'autore e il titolo di volume rimasti nel `CLAUDE.md` e in tre righe del CARRYOVER si tolgono dai file di
  oggi, senza riscrivere la storia. Il giro del 12 dicembre, per il suo brief, l'ha estesa a tutto il repo e anche ai nomi dei file
  d'origine, con le sigle v01-v52 al posto dei nomi (sezione 8; annotato in LAYER2 sotto la decisione).
- 43: sistema minimo 26.
- 44-46: un testo è invisibile solo se ha il colore dello sfondo sotto di lui; per ora la regola vale solo nei documenti a testo
  chiaro su sfondo scuro (soglia: un decimo dei caratteri); il testo chiaro entra come cura 70 con l'offerta di rielaborazione, la cura
  delle legature «ff» e «ffi» resta spenta.

## 3. Domande aperte per il maintainer

- Quando fare il giro della regola generale della decisione 44 nei documenti normali, con le sue foglie e col contrasto al posto della
  classe di colore (dal 9 dicembre).
- Se accendere la cura delle legature, dopo una prova d'ascolto delle parole con «ff» e «ffi» (dal 9 dicembre).
- Se il Mac debba leggere come scansioni le pagine il cui solo testo è d'arredo (domanda della revisione del 9 dicembre).
- Le domande del giro del 12 dicembre (i residui della decisione 42) sono in fondo al suo blocco, sezione 8.

## 4. La coda dei lavori

Dal più importante, con lo stato al 12 dicembre:

- **La regola generale della decisione 44** nei documenti normali, con le foglie: le linguette dei codici (patch pronta nel laboratorio,
  `giro_build7_build70_20261209_5db10b2/elenchi/foglia_linguette_codici_20261209.patch`), le copertine, le cifre bianche nei cerchietti,
  le pagine promozionali, la riga bianca di una tabella della famiglia DPC; il contrasto al posto della classe di colore; lo sfondo per
  gruppi di caratteri.
- **Il rilievo di contrasto occasionale** dell'audit d'accessibilità sulla finestra «Modelli e officina» del Mac: dal 12 dicembre il
  test registra contesto e fotografia del rilievo. La sera del 12 è fallito una volta, in una corsa intera: il rilievo cade su un
  elemento di testo in basso nella finestra (la descrizione di un modello), con la cornice ferma dopo 0,3 secondi e colpibile, quindi
  non è un'animazione. Ipotesi da verificare sulla fotografia: il testo tagliato dal bordo della zona che scorre, che cambia con
  l'altezza della finestra restaurata (dedotto). Il risultato della prova è nel laboratorio del giro (sezione 8).
- **Misure sull'iPad A14**: tempo e memoria del disegno delle pagine col testo chiaro.
- **Gli avvisi del compilatore rimasti**: tre `contentEdgeInsets` (superati da iOS 15) nei pulsanti di tre viste; si tolgono solo
  rifacendo i pulsanti con `UIButton.Configuration`, con una verifica visiva.
- **Gli attrezzi del laboratorio** con un sistema minimo più basso, da portare a 26 quando servono; le catture di prima del 9 dicembre
  senza sfondi (solo per gli strumenti che le riusano).
- **La cura 70** arriva con l'offerta anche ai libri non misurati che non cambiano (limite dichiarato in LAYER2 § 12.13).
- **La pronuncia** di VoiceOver dei segni «ff» e «ffi», da verificare (lega la decisione sulle legature).
- **Le dipendenze**: llama.cpp è fermo alla b11429 (5 ottobre 2026); un avviso di sicurezza pubblicato il 28 ottobre (non ancora
  rivisto da GitHub) riguarda il trasporto RDMA del server RPC fino alla b11864, che l'app non usa; l'aggiornamento va in un giro suo,
  col banco delle scansioni.

## 5. I laboratori (fuori dal repo)

- `~/Developer/scabopdf-gen-lab`: il **banco** delle reti (`banco/corrispondenza_volumi.json`, la corrispondenza fra le sigle v01-v52
  e i file, che nel repo non entra), le letture e le estrazioni di riferimento, le reti, lo studio mirato col controllo del testo dei
  volumi che si lancia prima di ogni push (`studio_mirato/strumenti/controllo_testo_studio.py`).
- `~/Developer/scabopdf-mac-lab`: gli strumenti del rilascio (`lettura_mac/mac_testflight/strumenti`: letture in sola lettura di App
  Store Connect, `controllo_segreti.sh` prima di ogni push), le cartelle dei giri (`giro_<tema>_<data>_<commit>`, con diario, registri,
  uscite e referto), il banco OCR, il file di segnale `MAC_IN_USO`.
- `~/Developer/scabopdf-triple-take`: i file d'origine dei volumi del banco (protetti: non entrano mai nel repo) e il runner del banco.
- `~/Developer/scabopdf-tools-venv`: l'ambiente Python degli strumenti delle reti.
- L'indice dei tre laboratori, con dimensioni, stato e proposte di pulizia: `~/Developer/scabopdf-mac-lab/INDICE_LABORATORI.md`.

## 6. Regole fisse del lavoro (valgono per ogni giro)

Le regole del `CLAUDE.md` del repo (interazione, prudenza, convivenza col maintainer sul Mac, dati di misura che non si buttano,
disciplina dello schema) e del `CLAUDE.md` generale dell'utente (cartelle personali protette) valgono sempre e non si ripetono qui.
Queste sono le regole di lavoro venute dai giri, com'erano nel CARRYOVER 2.84 (le date dicono da quando valgono).

- **Raccolta dei permessi all'inizio del giro (2026-10-19).** Prima di ogni altro lavoro si ripercorre tutto il giro e si elenca ogni
  operazione che può chiedere un'autorizzazione o un intervento del maintainer (regole «ask» delle cartelle personali, accessi fuori dal
  repo e dai laboratori, scaricamenti, simulatori, firma e portachiavi, deposito dei certificati, push, App Store Connect, caricamento su
  TestFlight, dialoghi di sistema o password); poi si provocano subito, con operazioni innocue e reali, mentre il maintainer è presente
  (per esempio `git push --dry-run`, una firma di prova per impronta, una lettura in sola lettura di App Store Connect,
  `xcodebuild -checkFirstLaunchStatus`). Quello che il maintainer nega non si aggira. Raccolto tutto, un messaggio breve che comincia con
  **«HO TUTTO, VADO A LAVORARE»**. Una richiesta imprevista a giro avviato si annota, si prosegue con il resto e si dichiara nel referto.
  Le regole «ask» sui comandi confrontano il testo e non scattano sui comandi su più righe: quel varco non si usa mai.
- **Rete delle cure mirate in ogni giro che tocca la catena (2026-11-06)**: `app/ios/scripts/rete_cure_mirate.sh <etichetta>`, finché il
  registro delle cure mirate (`ScaboCore/TargetedCures.swift`, `docs/CURE_MIRATE.md`) ha voci.
- **Rete sul parlato in ogni giro che tocca la lettura (2026-11-07)**: `app/ios/scripts/rete_parlato.sh <etichetta>`, con `--vista` se
  tocca la vista dell'iPad; ciò che VoiceOver dice viene da una fonte sola, ScaboCore `ReadingSpeech`.
- **Rete della vista del Mac in ogni giro che tocca la lettura del Mac, il parlato o la catena (2026-11-08)**:
  `app/ios/scripts/rete_vista_mac.sh <etichetta>` (verde solo con tutti i libri, vista identica e nessun esito non misurato);
  `confronto_letture_ipad_mac.sh` resta la prova a livello di catena.
- **Le reti non dicono verde senza aver controllato (2026-11-10).** Lo schema comune `app/ios/scripts/generazioni/esiti_passi.sh`: un
  passo è verde solo se esce con 0 e le sue uscite attese ci sono; un passo escluso è «non previsto», col motivo. Prova al contrario
  incorporata: `SCABO_RETE_GUASTO=ferma:<passo>` o `togli:<passo>` deve finire rossa con quel nome. La bash di macOS è la 3.2 (una
  variabile seguita da un carattere non ASCII va fra graffe); uno script bash che sta girando non si modifica.
- **Il banco delle reti fuori dal repo (2026-11-10).** Nel repo i 52 volumi sono solo sigle e impronte
  (`app/ios/scripts/generazioni/banco_volumi.json`); la corrispondenza coi file sta nel laboratorio e la risolve `generazioni/banco.py`,
  che si ferma col codice 2 se manca o se un'impronta non torna.
- **Niente testo dei volumi** nel repo, nei commit, nei test, nei referti e nella memoria; niente nomi d'autore, titoli o nomi dei file
  d'origine (decisione 42). Prima di ogni push: `controllo_testo_studio.py <base>..HEAD` e `controllo_segreti.sh <base>..HEAD`, letti per
  intero (i riscontri stanno sopra il riassunto); il push solo con tutti e due a zero, in un comando a parte (dal 1° dicembre 2026:
  fino alla 2.84 il CARRYOVER diceva ancora che il push poteva partire nello stesso comando del controllo, se il riassunto diceva zero).
- **Binari scaricati (2026-10-05).** Nessun binario scaricato si esegue senza fonte ufficiale e impronta pubblicata (o compilazione dal
  tag), con la firma dove esiste (STATO «Linea Mac aperta» nell'archivio). Vale anche per l'aggiornamento di llama.cpp (sezione 4).
- **Commit e push a fine voce** (`CLAUDE.md`); caricamento su TestFlight **solo se il maintainer lo chiede** (`docs/RELEASE_TESTFLIGHT.md`).
- **ScaboPDF per Mac: un contenitore per due build (2026-11-12).** La build di sviluppo e quella di TestFlight hanno lo stesso
  identificativo e lo stesso contenitore: le build di sviluppo si aprono **solo** con `--libreria-di-prova`; la prova di laboratorio del
  pannello dei modelli non si lancia senza chiedere. Il diario della «Diagnostica» si legge solo nella sua cartella
  (`…/Containers/com.scabo.scabopdf/Data/Library/Application Support/ScaboPDF per Mac/Diagnostica/`), mai altrove nel contenitore,
  nemmeno con ricerche che lo attraversano: contiene collegamenti verso cartelle personali protette.
- **Due piattaforme nello stesso record (2026-11-14).** Ogni caricamento dichiara la piattaforma all'inizio; prima dell'invio si
  verificano sull'archivio piattaforma, identificativo, versione, numero di build e commit d'origine; dopo l'invio, con l'API filtrata per
  piattaforma, che la build sia sulla piattaforma giusta e che l'ultima dell'altra non sia cambiata.
- **Gli sfondi dei simulatori si puliscono dopo lo spegnimento (2026-12-07)**: `app/ios/scripts/pulisci_sfondi_simulatore.sh <UDID>`
  dopo ogni spegnimento di un simulatore proprio (le reti lo fanno da sé); `--spenti` per gli altri, a simulatori spenti. Si spengono
  solo i propri simulatori, per UDID; mai quelli degli altri progetti.
- **Convivenza e misure (2026-11-28)**: nel `CLAUDE.md` del repo (lavoro silenzioso sempre, lavoro che disturba col via libera o di
  notte salvo `MAC_IN_USO`; misure nuove in cartelle nuove, una riga per versione in `docs/STORICO_MISURE.md`).
- **Il carico del Mac prima delle parti pesanti (2026-12-12)**: si giudica dal processore libero e dalla pressione della memoria, non
  dal carico medio (che su macOS conta anche i thread in coda e sale a ondate quando altri avviano simulatori); nel giro del 12
  dicembre le parti pesanti partivano dopo due misure consecutive, distanti dieci minuti, ciascuna con 40 % o più di processore
  libero e la memoria normale (strumento del laboratorio `giro_manutenzione_20261212_652d323/strumenti/misura_carico.sh`).

## 7. La storia: dove sta

[`docs/archivio/CARRYOVER_STORICO.md`](archivio/CARRYOVER_STORICO.md) è il CARRYOVER fino alla versione **2.84** compresa, passato com'era
il 12 dicembre 2026 (rinomina pura, `git log --follow` ne segue la storia), con i soli cambiamenti che la sua testata dichiara: i nomi
d'autore, i titoli e i nomi dei file d'origine sostituiti dalle sigle (decisione 42), anche dentro i nomi di file e d'identificatori
citati, che ora si leggono come nel codice di oggi; qualche citazione di legge e qualche frase comune riformulate di poco, perché il
controllo del testo dei volumi non le scambiasse per testo di un volume. Contiene, nell'ordine: la testata con le righe di versione dalla 2.84 alle
precedenti; il contesto del progetto e i file allegati delle prime sessioni; le regole fisse com'erano; gli **STATI** dei giri dal più
recente (9 dicembre 2026) al più vecchio (maggio 2026), ciascuno con un titolo che comincia con «▶ STATO — Giro «…» — data»; lo stato
dell'avanzamento del Layer 1; i tipi di documento analizzati; la cronologia delle sessioni dalla 2.35 alla 0.x; lo stato decisionale del
Layout 4; le limitazioni note; le note operative.

Un riferimento di un altro documento a «CARRYOVER 2.xx», a uno «STATO» di un giro o a una sezione del vecchio CARRYOVER porta lì: si cerca
nell'archivio il numero di versione o il nome del giro.

## 8. I giri dopo la 3.0

### Giro «manutenzione, ordine e doppi controlli» — 12 dicembre 2026

Ramo `feat/manutenzione-ordine-controlli` da main `652d323`. Nessuna build caricata: le modifiche entrano nelle prossime (iPad 71,
Mac 8). Il referto intero è nel laboratorio, `giro_manutenzione_20261212_652d323/referto/`.

- Il catalogo dei modelli del Mac dichiara macOS 26 per tutte le voci (decisione 43).
- Gli avvisi del compilatore nati col minimo 26 tolti senza cambiare il comportamento; restano i tre `contentEdgeInsets` (sezione 4).
- Il controllo dello sfondo del testo chiaro ha un avanzamento suo: la fase «Controllo dello sfondo del testo chiaro», annunciata
  come ogni cambio di fase, con la barra ferma alla fine dell'estrazione.
- Il test del contrasto della finestra «Modelli e officina» registra il contesto e la fotografia del rilievo; 36 corse della sola prova,
  tutte verdi: la causa non è ancora trovata.
- Decisione 42 applicata al codice, ai test, alle baseline della pipeline e ai documenti, compresi gli ISBN dei volumi e l'ISSN della
  rivista di v01-v02; i file di `docs/analysis/` con un nome d'autore nel nome del file non si sono rinominati (il brief vietava di
  spostare documenti). Il prefisso degli avvisi del compendio della pipeline è ora `plugin:utet:` (si confronta sempre coi due punti:
  `plugin:utet_wolterskluwer:` è un altro plugin). La fixture privata della raccolta DeJure NS si chiama ora `dejure_ns_raccolta.pdf`:
  chi la tiene col nome di prima la rinomini, altrimenti i tre test di non promozione che la usano si saltano.
- Il CARRYOVER diventa la 3.0 e la storia passa nell'archivio; nuovo `docs/INDICE.md`.
- **Reti e suite**, sul codice del ramo (numeri nel referto): generazioni `mo1212a` verde (52 volumi su 52 identici su iOS 26.5 e 27,
  risorse visive comprese); annotazioni verde (52 su 52); cure mirate `cm1212a` verde; parlato con la vista `pa1212` verde (192
  descrizioni su 192 identiche al byte); confronto iPad-Mac `cf1212` verde (192 su 192 al byte); vista del Mac `vm1212` verde; banco
  delle scansioni identico alle build 6 e 7 (234 letture su 234); swift test del pacchetto del Mac 150 prove, 0 errori; suite dell'app
  senza errori sui quattro simulatori (iPad e iPhone, iOS 27 e 26.5). Prove d'interfaccia del Mac: 19, un errore, il rilievo di
  contrasto intermittente (sezione 4). Non lanciati `validate.sh` (i suoi test sono già nelle suite) e la prova al contrario dello
  schema dei passi (gli script delle reti non sono cambiati). Il laboratorio del giro: `giro_manutenzione_20261212_652d323`.
- **Domande aperte (residui della decisione 42)**, con l'elenco preciso nel laboratorio (`elenchi/decisione42_docs.md` § 6,
  `elenchi/decisione42_archivio.md`, `elenchi/decisione42_pipeline.md` § 7):
  - se rinominare i sei file di `docs/analysis/` col nome d'autore nel nome, con i riferimenti nelle docstring di cinque plugin e in
    quattro documenti (propendo per sì, in un giro che può spostare file);
  - se le forme brevi usate come nomi di volume nell'archivio («Estratto», «Lezioni», «Compendio», «Appunti») diventano sigle: negli
    altri documenti di oggi le prime tre sono già v13, v16 e v06; nell'archivio sono ambigue (per esempio «Estratto» può essere v13 o
    v48, «Appunti» uno di quattro volumi) e vanno guardate una per una (propendo per sì);
  - se i soprannomi dei campioni DeJure del banco (v07-v10) diventano sigle;
  - se togliere anche i nomi d'autore che non sono fra i 52 volumi (autori delle voci EdD, autori citati in LAYER2 e nelle analisi
    DeJure, manualisti fuori dal corpus): la decisione 42 non li tocca;
  - la corsa di controllo delle baseline P-014, P-018, P-019 e P-021 della pipeline (`capture_p0NN_baseline.py --mode check`, circa
    undici corse intere sui volumi locali) non è stata fatta: le baseline sono state solo rinominate, e la pipeline è dormiente.
