# ScaboPDF — CARRYOVER 3.19

> Versione **3.19**, 2 gennaio 2027: finito il giro di studio «il motore di lettura e le piattaforme», soli documenti (`STUDIO_MOTORE.md`, `STUDIO_PIATTAFORME.md`), nessuna build. Il documento dice **lo stato vero di oggi**: le app
> e le build, le decisioni che pesano, le domande aperte, la coda dei lavori e i laboratori. I giri passati, le voci chiuse e le testate di
> prima stanno, com'erano, in [`docs/archivio/CARRYOVER_STORICO.md`](archivio/CARRYOVER_STORICO.md) (sezione 7).
>
> **All'apertura di un giro** si leggono [`docs/REGOLE_DEI_GIRI.md`](REGOLE_DEI_GIRI.md) (le regole di ogni giro) e questo
> documento. Prima di ogni scelta di prodotto, d'interfaccia o della vista di lettura si legge **`docs/LAYER2_PRODUCT_DECISIONS.md`** (il
> dettaglio «React Native» del suo § 1.1 è superato); i rilasci stanno in `docs/RELEASE_TESTFLIGHT.md`, la mappa dei documenti in
> `docs/INDICE.md`.
>
> **Come si aggiorna.** Ogni giro rinnova le sezioni 1-5 (sempre la riga delle build: iPad e Mac, build più recente e build successiva),
> aggiunge una riga alla sezione 8 e scrive il blocco del suo esito **in fondo all'archivio**. Questo documento resta sotto le 400 righe.

---

## 1. Le app e le build (1 gennaio 2027)

- **iPad e iPhone** (app ScaboPDF, `com.scabo.scabopdf`): ultima build **83** (main `aaf2be38`, 1 gennaio 2027: le parole dell'app con la loro voce, i nomi dei segni, le
  note personali), prossima **84**. Su App Store Connect (campo, 1 gennaio alle 23:47): VALID, tester interni IN_BETA_TESTING (il gruppo interno «ScaboPDF
  Sperimentazione» riceve tutte le build). Scade verso il 1° aprile 2027 (novanta giorni, dedotto). La **82** (main `98aeac0f`, 29 dicembre 2026) porta il testo che
  si saltava, il testo aggiunto e il testo grande nei libri.
- **Mac** (ScaboPDF per Mac, stesso record): ultima build **19** (main `aaf2be38`, 1 gennaio 2027: i nomi dei segni e la cura 83), prossima **20**; VALID, tester
  interni IN_BETA_TESTING (campo, 1 gennaio alle 23:47). Scade verso il 1° aprile 2027 (dedotto). La **18** corrisponde alla 82 dell'iPad, ed è la prima che dichiara
  l'SDK con cui è fatta, 27.3.
- **Agli esterni**, gruppo «ScaboPDF Prova esterna» (decisione 54), le ultime sono la **79** dell'iPad e la **15** del Mac (main `275d784`, 23 dicembre 2026:
  le note dei codici, la posizione di lettura, i libri collegati): BETA_APPROVED tutt'e due la sera del 23 dicembre (campo). Scadono verso il 23
  marzo 2027 (dedotto). Prima, per il Mac, c'era la build **2**, che scade il 16 febbraio 2027.
- **Il gruppo esterno oggi non ha tester** (campo, 23 dicembre alle 21:33), e il suo link pubblico è acceso. Le corsie caricano con l'avviso automatico
  ai tester spento, e allora una build approvata va anche distribuita a mano: per la 79 si è fatto; per la 15 si è acceso l'avviso mentre era in
  revisione (`docs/RELEASE_TESTFLIGHT.md`, «La prova esterna»). Per la 73 quel passo non si era fatto.
- **Sistema minimo 26** per iPhone, iPad e Mac (decisione 43); Xcode 27.3 (27C47, installato il 18 dicembre; il primo avvio chiede la
  password dell'amministratore, che dà il maintainer) sul Mac di sviluppo.
- **Il codice.** App dell'iPad `app/ios/ScaboApp`; pacchetti ScaboCore (modello, lettura, plugin, parlato, e dal 20 dicembre le tavolozze
  delle atmosfere), ScaboChain (la catena di elaborazione comune a iPad e Mac, l'estrattore PDFKit), ScaboPageStructure (il modello
  d'impaginazione in Core ML, pesi in Git LFS), ScaboGuide (la guida con la voce), ScaboAtmosphere (dal 20 dicembre: il disegno e il
  respiro delle decorazioni, comune a iPhone, iPad e Mac; le sue prove si lanciano con `swift test` nella sua cartella, senza simulatore);
  il pacchetto del Mac `app/macos/ScaboMac` (ScaboMacKit con l'officina e il pannello «Modelli e officina», ScaboMacLettura, ScaboMacOCR
  con llama.cpp b11429 per GLM lettura pagine). La pipeline Python `pipeline/` (Layer 1, schema JSON 0.7.0) è in gran parte dormiente:
  l'app legge i PDF da sé con la catena.
- **Le reti** di ogni giro che tocca la catena, la lettura o il Mac: `docs/REGOLE_DEI_GIRI.md` § 6.

## 2. Le decisioni del maintainer

Stanno tutte in `docs/LAYER2_PRODUCT_DECISIONS.md`: il prodotto nei §§ 0-12, le decisioni numerate della lettura e dei giri dal 20 ottobre
2026 nel **§ 12.16** (da 1 a **61**, le ultime tre del 1° gennaio 2027). Quelle che pesano sui lavori ancora aperti, in una riga (vale il testo di
LAYER2):

- 43: sistema minimo 26.
- 44-46: il testo chiaro che si vede si legge, dal 28 dicembre in ogni documento; la cura delle legature resta spenta.
- 47: la guida con la voce. 48-52: l'aspetto (atmosfere, temi) e le spiegazioni delle Impostazioni, che cambiano insieme alle voci.
- 50: il testo grande nei libri. Su iPhone e iPad è fatto dal 29 dicembre; resta il testo che va a capo sul Mac.
- 53: all'avvio si parte dalla Home fino alla fine del test esterno.
- 55: su iPhone e iPad la voce cambia lingua per i capoversi interi in un'altra lingua, non per le parole né per le note. Attuata il 28 dicembre.
- 56: tabelle, figure e grafici sono un elemento solo, che si annuncia e si apre; il testo esce dal flusso solo quando l'app è sicura. Attuata il 28
  dicembre, riga per riga e cella per cella.
- 57 e 58: il testo barrato, e nei documenti che ne hanno anche quello aggiunto, si leggono ciascuno fra i suoi due avvisi, che si dicono sempre. Attuate
  il 28 e il 29 dicembre.

- 59: in un libro in un'altra lingua le parole dell'app si sentono in italiano e il testo con la voce della sua lingua. 60: ogni segno si sente col suo nome, anche sul Mac;
  dove il file lo dava senza nome lo rimette la cura 83. 61: una nota personale su ogni file, su iPhone e iPad. Attuate il 1° gennaio 2027.

## 3. Domande aperte per il maintainer

Dal 20 dicembre qui restano solo le decisioni di prodotto e ciò che costa o può fare danni (`CLAUDE.md`, «Mandatory interaction rules»).

- **Dallo studio del 2 gennaio 2027**, nell'ordine in cui servono:
  - se far partire il primo giro del **motore nuovo** (`STUDIO_MOTORE.md` § 9.2) e registrare la decisione che lo dice (proposta 63, § 9.3). Consiglio: sì;
  - una decina di **libri che il progetto non ha mai visto**, di diritto e di finanza: sono l'unica prova che manca, e li può dare solo lui. Meglio prima che il giro parta;
  - **dove si pubblicano le due app** (proposta 62, `STUDIO_PIATTAFORME.md` § 9). Consiglio: prima iPhone e iPad sull'App Store; il Mac resta su TestFlight, e poi lo store anche per lui. L'ultimo passo
    non si annulla, e prima di farlo si richiede;
  - i **riquadri dei manuali**: LAYER2 § 7.10 li vuole spostati a fine paragrafo con un'etichetta, ma l'app non l'ha mai fatto; li legge dove sono stampati, e solo in un libro li annuncia
    «Riquadro.». Consiglio: lasciarli dove sono, col loro titolo fra i titoli, e riscrivere il § 7.10 (`STUDIO_MOTORE.md` § 9.3); se annunciarli tutti, deciderlo dopo averli ascoltati.

- Se accendere la cura delle legature nel testo (dal 9 dicembre). Per l'ascolto non serve più: le voci spezzavano la parola («eﬃcace» si sentiva «e cace», campo, sei
  voci), e dal 1° gennaio si dice intera in tutti i libri (decisione 60). La cura cambierebbe solo il testo scritto. Consiglio: lasciarla spenta, perché cambia l'impronta
  delle annotazioni senza dare niente a chi ascolta.
- Se il Mac debba leggere come scansioni le pagine il cui solo testo è d'arredo (domanda della revisione del 9 dicembre).
- Se all'avvio l'app debba riaprire l'ultimo libro: fino alla fine del test esterno si parte dalla Home (decisione 53), e se ne riparla se lo
  chiedono i tester. Per quel momento: la Home è dalla build 22 (1° luglio 2026, `e4069e3`), dopo due arresti all'apertura di un documento
  pesante; pochi giorni dopo la vista di lettura è diventata quella di oggi, che costruisce solo le celle in vista (`72c3a8a`); che basti a
  togliere quegli arresti non è provato.
- Quale **tappa del Mac** per prima, fra quelle del `DISEGNO_LETTURA_MAC.md` § 9: segnalibri, tag e sottolineature; ricerca; recenti, cartelle e
  spazi di lavoro; Consultazione Rapida, Dottrina Inline e split. **Rimandata dal maintainer il 29 dicembre 2026: per ora non si comincia niente.**
  Il consiglio, per quando se ne riparlerà: i segnalibri e la ricerca, che servono a chi studia.
- Dalle questioni che il censimento del 29 dicembre ha trovato aperte in altri documenti, quando se ne vorrà parlare: gli articoli dei codici
  annunciati sul Mac senza la parola «Articolo» (LAYER2 § 12.16); «Lo stesso articolo di sopra» quando i salti sono due o più; il deposito del
  modello Xiaomi e il lettore predefinito delle scansioni (`BANCO_OCR.md` § 49.6); le scansioni lette dall'iPad; il gesto «ricolloca qui» per i
  segnalibri e le sottolineature perse; un segno che si veda della metà che comanda nello split; la sincronia con iCloud (LAYER2 § 12.12); i
  modelli sul dispositivo per la ricerca per significato e per il correttore; i commenti a margine di Word (voce della coda, qui sotto).

Le domande chiuse stanno nell'archivio (sezione 7).

## 4. La coda dei lavori

Solo ciò che è aperto, dal più importante (stato al 2 gennaio 2027). Le voci chiuse stanno nell'archivio (sezione 7).

- **La sequenza proposta dallo studio del 2 gennaio** (`STUDIO_MOTORE.md` § 9, `STUDIO_PIATTAFORME.md`), da confermare dal maintainer:
  1. *il motore nuovo dentro le app*, pronto da lanciare: perimetro, file, sei passi, verifiche, rischi, ritorno indietro. Prima di tutto, da sola, la cura di `library.json`: oggi, se quel file
     non si riesce a leggere, l'app parte vuota e al primo gesto lo sovrascrive senza tenerne una copia (campo, su una libreria finta; vale per tutte e due le app);
  2. *i difetti che restano*: le prime pagine; la riga della sentenza nelle stampe da banca dati; le note di v24, tutte lette come testo perché stampate grandi come il testo (le apre la
     scritta «Note», su 182 pagine); 36 righe cortissime in dieci volumi, l'ultima parola di un capoverso col richiamo, che oggi non si sentono (il motore nuovo le legge, ma basta una
     regola); i tre codici con un campione loro; il passo da due modelli d'impaginazione a uno;
  3. *il riordino del repo*: i cinque pacchetti comuni in `app/comune`, e la parte sullo schema di `CLAUDE.md` dentro `pipeline/`;
  4. *l'app per iPhone e iPad sull'App Store*; 5. *il Mac*.

- **Ciò che resta dal giro delle voci e dei segni** (1 gennaio 2027):
  - *Le formule intere* non si leggono come formule: ogni segno ha il suo nome, uno dopo l'altro. Gli esponenti e gli indici che il PDF stampa piccoli arrivano in fila col resto.
  - *La lingua fuori dalla lettura*: i titoli dei libri, la ricerca nella libreria e i segnalibri per tag hanno la voce italiana, perché l'app non conserva la lingua di un libro
    chiuso (un campo in più nel modello basterebbe). Nella ricerca, nella Consultazione Rapida e nell'elenco dei segnalibri un capoverso in un'altra lingua ha la voce del libro.
  - *I segni senza un carattere certo* (v54 e v81) restano senza nome. *Sul Mac* i nomi non valgono per le intestazioni di colonna di una tabella.
  - *Le note personali sul Mac*: modello, frasi e regole sono in comune; servono la voce nel menu del libro, la finestra di scrittura, la nota nella riga e un segno. La Ricerca
    non cerca nelle note.
  - *La riga di un file senza nota* dice due volte le pagine («3 pagine»): una nell'etichetta, una come valore che il sistema prende dal sottotitolo. C'era già, e non si è toccata.
  - *«Togli la nota personale» con VoiceOver vero*: il ritorno del cursore sul file non è provato, perché gli avvisi di sistema non rispondono alle attivazioni delle prove.

- **I giri proposti dal banco di banca e finanza** (27 dicembre; `BANCO_FINANZA.md` § 12, col guadagno e il rischio di ciascuno). Il 28 dicembre sono stati
  fatti i giri 1, 2, 7, 6 e 3. In ordine di numero:
  1. *fatto il 28 dicembre*: tabelle, figure e grafici come un elemento solo (decisione 56), la lingua per voto e quella dei capoversi interi
     (decisione 55), le sottolineature coi soli segni agli estremi;
  2. *fatto il 28 e il 29 dicembre*: le note grandi quasi come il testo, insieme ai titoli numerati, anche su due o tre righe; a parte restano le note dei codici
     (voce qui sotto);
  3. *fatto il 28 e il 29 dicembre*: il testo chiaro che si vede, la seconda colonna, il testo barrato e quello aggiunto (decisioni 44, 57 e 58), le pagine
     dell'editore, le righe che ricorrono; restano il barrato sulle pagine ruotate, le testatine «Tab. N.N» di v76 (7) e «Chart N» di v55 (24, che la risorsa
     annuncia già), la nota del trascrittore di v24 (pp. 3, 110, 537) e «Aggiornato a…» in bianco sulla copertina di v04 e v05;
  4. gli altri titoli di questi documenti: copertine su più righe, titoli in linea e falsi, segnalibri e indice stampato, livelli;
  5. i titoli isolati, che servono ai manuali: prima si annota qualche pagina di v12, v32 e v38;
  6. *fatto il 28 dicembre*: le tabelle cella per cella, con la griglia che dà il sistema (`RISORSE_VISIVE.md` § 9); restano le tabelle che nel file sono
     un'immagine, e una prova con VoiceOver vero e coi tempi su un iPhone e un iPad;
  7. *fatto il 28 dicembre* per la bibliografia, voce per voce e col suo salto; restano il sommario iniziale, le affiliazioni e il salto dalla citazione alla
     voce;
  8. *superato dallo studio del 2 gennaio*: il testimone c'è, non è Heron, ed è il primo giro della sequenza qui sopra;
  9. i valori dei grafici letti da un modello, solo se servono.

  Ogni giro che tocca titoli, note o tabelle guarda anche quattro cose che le reti di oggi non guardano: le lettere perse, i livelli dei titoli che c'erano
  già, la distanza delle note dal loro richiamo e la lunghezza degli elementi. Prima di cominciare servono documenti nuovi di questa specie, mai usati, per
  annotarne una trentina di pagine: li può dare solo il maintainer.
- **Una foglia per le note dei codici** (dal 23 dicembre; v04 e v05). Nei codici le note sono stampate a 6,49 punti contro i 7,48 del corpo: il
  rapporto, 0,87, sta sopra la soglia con cui l'estrattore riconosce una nota (0,85), e diventano nota solo le righe che cominciano col loro
  numero. La cura 79 rimette quei pezzi al loro posto dopo; la causa resta. Una foglia che riconosca le note dalla loro misura darebbe note intere
  dall'inizio e titoli più puliti: cambia la lettura dei codici in migliaia di punti, quindi vuole un giro suo, con le sue misure e un ascolto.
  La stessa causa in v23, v38 e in cinque documenti di finanza è curata dal 28 dicembre (cura 80, giro 2): quella regola, apposta, non tocca i codici.
- **Il testo dei libri che va a capo sul Mac** (decisione 50, seconda parte; la prima, su iPhone e iPad, è fatta il 29 dicembre): oggi col testo grande si
  taglia. Un giro dedicato, perché cambia l'altezza delle righe e con lei le cornici che VoiceOver usa, con tutte le reti della lettura e della vista del
  Mac. Insieme si rivede la posizione di lettura del Mac per chi non usa VoiceOver: oggi è quella del fuoco, una riga per elemento, e scorrere col mouse o
  col trackpad non la cambia (guardato il 22 dicembre e lasciato così).
- **Quel che resta della decisione 44** (la regola generale è attuata dal 28 dicembre, con quattro esclusioni al posto delle foglie: LAYER2 § 12.16): il
  contrasto al posto della classe di colore, e lo sfondo guardato per gruppi di caratteri. Solo se un documento vero ne mostra il bisogno.
- **Un arresto dentro Core ML, da tenere d'occhio** (28 dicembre, campo, una volta): l'officina del laboratorio si è fermata in MPSGraph alla prima chiamata
  del modello d'impaginazione, con due processi partiti nello stesso istante. Lo stesso documento, riletto diciotto volte, è sempre andato a posto.
- **Le scansioni: la catena perde quello che GLM-OCR legge bene** (27 dicembre, campo). Sulle 158 pagine del banco di finanza date come immagini il testo di
  GLM-OCR ne ha buone 139, dentro l'app 79: frasi spezzate, note incollate, testo tolto. Sui documenti interi è lo stesso (82 e 56 su cento). Vuole un giro suo.
- **I commenti a margine di Word non si leggono** (27 dicembre, campo): in v21 diciotto commenti, 52 righe su 11 pagine, passano per glosse e spariscono
  dalla lettura. Da decidere con le glosse.
- **Il paragrafo più alto dello schermo, cambiando verso** (dal 19 dicembre; violazione residua del § 2.2 di LAYER2, rilievo importante della
  seconda revisione, preesistente): col testo molto grande (misurato; sull'iPhone in orizzontale, dove la zona visibile è bassa, dedotto),
  «avanti» e «indietro» ora passano da un paragrafo all'altro fino in fondo (prima del 19 dicembre «avanti» restava fermo sul primo, anche
  senza la guida); ma
  cambiando verso proprio su un paragrafo più alto della zona visibile VoiceOver dà il suono di bordo, e si esce con un passo nel verso di
  prima e due nell'altro. Cinque strade provate col VoiceOver vero e nessuna tenuta (sono scritte nel commento di
  `ContinuousReadingView.revealTheNextElementBeyondATallOne`); la prova d'interfaccia scrive l'attesa del § 2.2 come errore previsto.
  **Deciso il 20 dicembre**: un giro suo, dopo il test esterno, che metta un elenco stabile degli elementi della collezione al posto delle
  celle che nascono e muoiono, misurato col VoiceOver vero; fino ad allora resta il limite documentato, scritto anche nel «Cosa testare»
  degli esterni col modo di uscirne.
- **I libri incompleti non si annunciano, e il referto parla in codice** (censimento del 29 dicembre, campo). Se di un libro manca una parte l'app non lo dice
  (LAYER2 § 12.11), e il referto dell'importazione mostra i nomi interni dei plugin e «N avvisi di elaborazione» (§ 12.10; `ReportViewController`). Di una
  scansione con pagine non lette il pacchetto per l'iPad non dice niente.
- **Aprire un PDF dalle altre app** (censimento, campo): su iPhone e iPad ScaboPDF non compare in «Apri con» né nel foglio di condivisione (`Info.plist`).
- **Il Mac, le tappe che mancano** (`DISEGNO_LETTURA_MAC.md` § 9): segnalibri, tag e sottolineature; ricerca; recenti, cartelle, spazi di lavoro e
  `.scabolettura`; Consultazione Rapida, Dottrina Inline e split. L'ordine è una domanda del § 3.
- **Suoni e parole di struttura che mancano** (censimento, campo): il suono di fine nota, di passaggio di struttura e di sottolineatura; «Fine del
  documento», «Torna all'inizio», «fine del capitolo»; il salto in blocco per l'indice analitico, il glossario e le appendici.
- **Note e parole, ciò che resta** (29 dicembre). Il numero di un comma in fondo all'elemento di prima: 11.601 elementi del banco finiscono così, quasi tutti nei
  codici. Un richiamo staccato dalla parola con uno spazio («legge 14») si legge, perché non si distingue da un numero del testo. Un numero di nota vicino alla
  fila ma non nella fila, in testa o in coda al blocco, non apre una nota (undici casi nel banco, tutti falsi). La divisione di una nota che non combacia con
  nessuna riga (`noteLines`) nei documenti del banco non scatta mai. Più indietro: 151 note lontane senza ritorno, le note di v57 e v71 da ricontrollare, la
  parola «Bibliografia» in v26 e v51 e dodici etichette in v26.
- **Due libri collegati, VoiceOver che arriva tardi** (dal 23 dicembre): se al ritorno da un'altra app VoiceOver si posa dopo circa 1,4 secondi, la metà senza
  cursore potrebbe spostarsi. Non riprodotto il 29 dicembre (nel simulatore il cursore torna prima): resta scritto, senza un lavoro.
- **La dimensione dei libri col tema «Testo grande»** si fissa quando lo si sceglie: chi dopo cambia la dimensione di sistema cambia anche quella dei libri, e può
  scendere sotto la taglia promessa (dichiarato il 29 dicembre; si regola coi tasti A).
- **VoiceOver al ritorno nell'app, sull'iPad** (visto il 15 e il 19 dicembre nel simulatore, iPadOS 27): tornando da un'altra app si posa sulla
  maniglia di sistema «Ridimensiona» invece che sull'elemento di prima. Scelta del sistema, non toccata.
- **Ciò che VoiceOver dice senza avvisare l'app** (dal 15 dicembre, limite di iOS): i nomi delle azioni sfogliate col rotore; una frase della
  guida può cominciare sopra quelle parole, o zittirle. Nella scelta dei file, che è di un altro processo, dal 19 dicembre la guida non
  zittisce mai VoiceOver; resta che un gesto fatto proprio mentre la guida comincia non le arriva.
- **Le risposte dei tester** sulle build 74-79 dell'iPad e 10-15 del Mac; dalla 79 e dalla 15 anche quelle degli esterni.
- **Un'icona nella tavolozza delle atmosfere**: è una funzione nuova, da proporre al maintainer.
- **Piccole cose viste il 22 e il 23 dicembre, e lasciate**:
  - Il giro di Tab nella finestra «Modelli e officina», che è SwiftUI, non si può provare con la navigazione da tastiera del sistema spenta.
    Quello della Diagnostica sì, da dentro il processo.
  - Con una tastiera esterna, sull'iPhone con iOS 27 il primo A capo battuto dopo l'accensione a volte non arriva al campo della ricerca (visto nel
    simulatore, due volte in una decina di suite; sul dispositivo non provato).
- **Cose più piccole trovate dal censimento del 29 dicembre** (l'elenco intero, coi punti del codice, è nel laboratorio: `registri/censimento.md`):
  - *Scansioni*: niente tabelle né figure sulle pagine girate; annunci di tabella fuori posto; righe di tabella tolte come arredo; GLM perde testo sulle pagine
    molto fitte (si ferma a 3.000 token); nessun tetto complessivo alle pagine non lette; la richiesta «classica» ad Apple (decisione 28) è spenta.
  - *Codici*: il numero di comma «– 1.» e una pagina fuori ordine.
  - *Ricerca nella libreria*: l'ordine per passo migliore, i filtri della scheda, la soglia sotto le sette parole.
  - *Mac*: le offerte si leggono sul filo principale, e riaprendo un libro letto con GLM si rilegge tutto; lo scaricamento di un modello interrotto riparte
    da capo (dedotto).
  - *Verifiche*: lo split sta fuori dall'esame automatico di accessibilità; alcune prove a orecchio e sul dispositivo non si sono mai fatte.
  - *Pulizia*: la porta di sviluppo `UltrafocusDevImport.swift` è da togliere.
- **Il disco del Mac di sviluppo** (29 dicembre, campo): liberi 292 GB veri, da 50 della mattina. Tolti, col sì del maintainer: i pesi di Qwen 4 (37 GB); gli originali delle letture e delle
  uscite dei giri passati, che ora stanno in un archivio solo, con tutte le impronte ricontrollate (§ 5); i modelli dei banchi degli **embedding** e del **correttore**, originali e convertiti
  (44 GB); il simulatore iPad Air 11 con iOS 27.0, che nessuna rete usava. Script di conversione, impronte, fonti con la revisione e misure restano: chi rifà una di quelle misure riscarica
  prima i modelli, dall'elenco in `~/Developer/scabopdf-mac-lab/pulizia_disco_20261229/MODELLI.md`. I modelli del banco OCR restano per la trasmissione. Il giro della finanza e le reti fanno da
  soli decine di GB: a fine giro si archivia (`REGOLE_DEI_GIRI.md` § 8).
- **Misure sull'iPad A14**: tempo e memoria del disegno delle pagine col testo chiaro.
- **Gli attrezzi del laboratorio** con un sistema minimo più basso, da portare a 26 quando servono; le catture di prima del 9 dicembre
  senza sfondi (solo per gli strumenti che le riusano).
- **La cura 70** arriva con l'offerta anche ai libri non misurati che non cambiano (limite dichiarato in LAYER2 § 12.13).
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
- `~/Developer/scabopdf-mac-lab/archivio_giri`: **le letture e le uscite dei giri passati**, dal 29 dicembre 2026. Se una cartella citata da un referto o da un documento non è più al suo
  posto, è qui, intera, con lo stesso percorso: come si trova e come si riapre sta nel suo `LEGGIMI.md`.
- `~/Developer/scabopdf-triple-take`: i file d'origine dei volumi del banco (protetti: non entrano mai nel repo) e il runner del banco.
- `~/Developer/scabopdf-tools-venv`: l'ambiente Python degli strumenti delle reti.
- L'indice dei tre laboratori, con dimensioni, stato e proposte di pulizia: `~/Developer/scabopdf-mac-lab/INDICE_LABORATORI.md`.
- **L'audio della guida** (dal 15 dicembre): gli strumenti stanno nel laboratorio del giro `giro_tutorial_20261214_e7769d5/strumenti/`
  (`elevenlabs.py` genera le frasi del copione con Eleven v4 e la voce Giulia, a seme fisso, leggendo la chiave dal suo file nella
  cartella delle chiavi di `~/Developer`; `controlla_audio.py` controlla durate, silenzi, tagli e trascrizione locale con Apple), con
  tutte le registrazioni fatte; nel repo lo strumento `scaboguide-audio` del pacchetto ScaboGuide (righe da registrare, importazione
  in AAC col manifesto, verifica delle impronte contro il copione).
- **Misurare VoiceOver vero nel simulatore** (dal 15 dicembre): nel laboratorio `giro_guida_precedenza_20261215_401e6cd/strumenti/`, gli
  strumenti che mettono sullo stesso orologio la traccia dell'app, la prova d'interfaccia e il registro di sistema di VoiceOver (processo
  `vot`: quando parla, quando tace, quando chiude la sessione audio), e in `mutazioni/` il banco che prova i guasti della guida sul Mac,
  senza simulatori.
- **Il banco della guida aggiornato al 19 dicembre**: nel laboratorio `giro_guida_chiusura_20261219_27d39e9/`, `cure/banco` (il pacchetto col
  UIKit finto, allineato al repo con `cure/aggiorna_banco.py`, che dal 19 dicembre copia anche la cartella dell'audio: senza, le durate e i
  momenti dello scrub erano quelli vecchi), `strumenti/momento_scrub.swift` (misura col riconoscimento locale di Apple la fine della parola
  «scrub» nei file con la forma completa), e i banchi delle tre revisioni (`revisione1`, `revisione2`, `revisione3`) con gli script dei
  guasti, le scene e i referti. La copia allineata al 22 dicembre è nel laboratorio qui sotto, in `materiali/banco_guida/`.
- **I guasti voluti delle reti e delle prove** (dal 22 dicembre): nel laboratorio `giro_verifiche_20261222_2478644/`, `guasti/` (ogni guasto è
  una patch, col suo effetto e l'esito in `registri/guasti_indice.log`) e `strumenti/` (`guasto_rete.sh` e `guasti_app.sh` lo applicano in un
  albero di lavoro a parte e lanciano la rete o le prove in un laboratorio isolato, coi dati veri solo collegati; `effetto_di_un_guasto.py`
  misura prima se il guasto cambia davvero qualcosa; `costruisci_e_prova.sh` costruisce una volta e prova su più simulatori insieme).
- **Il banco di banca e finanza** (dal 26 dicembre): nel laboratorio `giro_banco_finanza_20261226_09c5c73/`. `riferimento/` (177 pagine annotate a occhio e
  sigillate, sola lettura), `controllo/` (altre sessanta, di controllo), `strumenti/rimisura.sh <nome> [officina]` (rilegge i 31 documenti con un'officina
  del Mac, li misura e dice quali pagine cambiano; due minuti), `uscite/` (tutte le letture, dell'app e degli altri strumenti), `misure/m14/` (il metro da
  usare), `strumenti/simula.sh` (prova una regola nella catena vera, su copie dell'estrazione), `strumenti/prosa_intera.py` (la prosa persa su tutte le
  pagine, anche dei 52 volumi) e `strumenti/controllo_testo_nuovi.py`, da lanciare prima di ogni push che parli di questi documenti: il controllo di sempre
  conosce solo i 52 volumi.
- **I cinque giri del banco di finanza** (28 dicembre): nel laboratorio `giro_finanza_cinque_20261227_4dfd4e9/`. `strumenti/prova_cura.sh` (costruisce la catena da un albero del
  repo e rilegge in meno di un minuto gli 86 documenti già catturati, a tutti i livelli), `prova_giudice_risorse.sh` (il giudice delle risorse coi suoi guasti), `coda_reti.sh` (tutte le
  reti in fila, staccate), `celle6*` (le celle delle tabelle, col giudizio a occhio su cento), `scansioni.sh` (il banco delle scansioni contro la build 79 e 15).
- **Il giro «arretrati»** (28-29 dicembre): nel laboratorio `giro_arretrati_20261228_8f247bd/`, dove stanno le copie più nuove degli strumenti. `che_cambia.py` (che cosa cambia fra due
  letture, volume per volume, con le lettere perse), `foglio.py` (le pagine da guardare, disegnate), `scansioni_82.sh` (il banco delle scansioni contro la build 17), `impronte_modelli.py` (le
  impronte dei modelli), `comprimi_uscite.sh` (le letture vecchie in archivi con le impronte ricontrollate, un quinto dello spazio), `registri/censimento.md` (gli arretrati di tutti i documenti).

- **Il giro delle voci e dei segni** (1 gennaio 2027): nel laboratorio `giro_voce_note_20270101_b4aae51/`. `sonda_vo.sh` (VoiceOver vero, col registro di che cosa dice e con quale voce),
  `voci_segni.swift` (che cosa dice una voce di un segno, in silenzio), `censimento_segni.py`, `segni_diff.sh` e `segni_diff.py` (che cosa cambia in ciò che si dice fra due alberi del repo, su
  tutti i libri), `catture_curate.py` (le catture come le darebbe una cura dell'estrazione, senza rifare le catture).
- **Lo studio del motore** (2 gennaio 2027): nel laboratorio `giro_motore_piattaforme_20270102_6513ff9/`; da leggere per primo `prototipo/LEGGIMI.md`. `volumi/riferimento/` (104 pagine dei 52
  volumi lette a occhio e sigillate), il prototipo sul ramo locale `prototipo/testimone-impaginazione` (non si pubblica), `uscite/testimoni/` (le regioni delle pagine secondo cinque modelli), `coreml/`
  (il modello convertito e la ricetta), `strumenti/tutto.sh` (una versione della catena, tutte le misure e i conti sui documenti interi), `strumenti/coppie_cieche.py` e `titoli_a_caso.py` (i giudizi
  alla cieca), `prova_ipad/LEGGIMI.md` (la misura sull'iPad vero, da fare).

## 6. Regole fisse del lavoro

Dal 27 dicembre stanno in [`docs/REGOLE_DEI_GIRI.md`](REGOLE_DEI_GIRI.md) (le regole di ogni giro) e nel `CLAUDE.md` del repo: qui non si
ripetono. Il testo che stava in questa sezione è, com'era, in fondo all'archivio.

---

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

**In fondo allo stesso file**, dal 27 dicembre, stanno anche i blocchi dei giri dal 12 dicembre, le voci chiuse della coda e delle domande,
le decisioni riassunte e le regole della 3.12, e da allora il blocco di ogni giro nuovo.

Un riferimento di un altro documento a «CARRYOVER 2.xx» o 3.xx, a uno «STATO» di un giro, a un blocco della vecchia sezione 8 o a una
sezione del vecchio CARRYOVER porta lì: si cerca nell'archivio il numero di versione o il nome del giro.

## 8. Gli ultimi giri

Una riga per giro, dal più recente; il blocco intero di ciascuno sta in fondo all'archivio.

- 2 gennaio 2027 — «il motore di lettura e le piattaforme»: solo studio, nessuna build. Il motore nuovo si fa: pagine buone di finanza da 49 a 55 su 58 nel controllo, sui volumi un quarto di
  titoli in più; un repo solo; prima l'app mobile sullo store.
- 1 gennaio 2027 — «la voce nei documenti inglesi e le note personali»: decisioni 59, 60 e 61, cura 83; build 83 e 19, solo ai tester interni.
- 28-29 dicembre — «arretrati»: pagine e righe che si saltavano, testo aggiunto (decisione 58), note e titoli spezzati, cura 82; il testo grande nei libri, la
  posizione di lettura e la guida; il censimento; build 82 e 18, solo ai tester interni.
- 28 dicembre — «banco finanza, giri 7, 6 e 3»: bibliografia voce per voce, tabelle cella per cella, scritte chiare, seconda colonna, testo barrato, cura 81;
  build 81 e 17, solo ai tester interni.
- 28 dicembre — «banco finanza, giro 2»: note e titoli stampati alla taglia del testo, cura 80; build 80 e 16, solo ai tester interni.
- 28 dicembre — «banco finanza, giro 1»: tabelle e figure un elemento solo, lingua a voti e per capoverso, sottolineature; decisioni 56 e 57.
- 27 dicembre — «riordino dei documenti»: soli documenti; decisione 55.
- 26-27 dicembre — «banco banking & finance»: sola misura, `BANCO_FINANZA.md`.
- 23-24 dicembre — «correzioni, residui e pulizia»: build 79 e 15, anche agli esterni.
- 23 dicembre — «manutenzione: i sei difetti e il nome»: build 78 e 14.
- 22-23 dicembre — «verifiche e rifiniture»: build 77 e 13.
- 20-22 dicembre — l'overhaul grafico in tre tappe (Elettrico, Ambra, Acido): build 74-76 e 10-12.
- 19-20 dicembre — «la guida, chiusura e test esterno», poi manutenzione e decisioni del 20: build 73 e 9.
- 12-16 dicembre — manutenzione e ordine; la guida con la voce e la sua precedenza su VoiceOver: build 71, 72 e 8.
