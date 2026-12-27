# ScaboPDF — CARRYOVER 3.13

> Versione **3.13**, 27 dicembre 2026: il giro «riordino dei documenti», di soli documenti. Il documento dice **lo stato vero di oggi**: le app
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

## 1. Le app e le build (23 dicembre 2026)

- Dal 23 dicembre il codice delle app non cambia: i giri del 26 e 27 dicembre hanno pubblicato solo documenti.
- **iPad e iPhone** (app ScaboPDF, `com.scabo.scabopdf`): ultima build **79** (main `275d784`, 23 dicembre 2026, correzioni e residui: le note
  dei codici, la posizione di lettura, i libri collegati), prossima **80**. Su App Store Connect (campo, 23 dicembre alle 21:33): VALID, tester
  interni IN_BETA_TESTING (il gruppo interno «ScaboPDF Sperimentazione» riceve tutte le build); **anche agli esterni**, gruppo «ScaboPDF Prova
  esterna» (decisione 54): revisione beta approvata subito, BETA_APPROVED. Scade verso il 23 marzo 2027 (novanta giorni, dedotto).
- **Mac** (ScaboPDF per Mac, stesso record): ultima build **15** (main `275d784`, 23 dicembre 2026), prossima **16**; VALID, tester interni
  IN_BETA_TESTING; **anche agli esterni**, stesso gruppo: revisione beta approvata il 23 dicembre fra le 21:33 e le 21:38 (campo), BETA_APPROVED.
  Scade verso il 23 marzo 2027 (dedotto). Prima agli esterni c'era la build **2**, che scade il 16 febbraio 2027.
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
2026 nel **§ 12.16** (da 1 a **55**, l'ultima del 27 dicembre). Quelle che pesano sui lavori ancora aperti, in una riga (vale il testo di
LAYER2):

- 43: sistema minimo 26.
- 44-46: la regola del testo chiaro su sfondo scuro vale per ora solo nei documenti a testo chiaro; la cura delle legature resta spenta.
- 47: la guida con la voce. 48-52: l'aspetto (atmosfere, temi) e le spiegazioni delle Impostazioni, che cambiano insieme alle voci.
- 50: il testo grande nei libri, due giri da fare.
- 53: all'avvio si parte dalla Home fino alla fine del test esterno.
- 55: sull'iPad la voce cambia lingua per i capoversi interi in un'altra lingua, non per le parole né per le note. Si attua nel giro 1.

## 3. Domande aperte per il maintainer

Dal 20 dicembre qui restano solo le decisioni di prodotto e ciò che costa o può fare danni (`CLAUDE.md`, «Mandatory interaction rules»).

- **Come vuole sentire una tabella** quando l'app ne riconosce righe e colonne (dal 27 dicembre; oggi vale LAYER2 § 7.9: annunciata, non letta cella per
  cella). Nella prova la griglia era tutta giusta in 36-39 tabelle su 45: nelle altre un valore può finire sotto il nome della colonna accanto. Proposta:
  lasciare il flusso com'è e aggiungere l'azione «Leggi la tabella», riga per riga, ogni valore col nome della sua colonna; per le tabelle che nel file
  sono solo un'immagine, la stessa azione con un avviso in testa. Serve prima del giro 6 di `BANCO_FINANZA.md` § 12.
- **Come vuole sentire il testo barrato** (dal 27 dicembre): un avviso in testa al capoverso con le parole barrate dette più basse; un avviso prima e dopo
  ogni tratto, una trentina a pagina; oppure saltarle, e allora si sente il testo in vigore. Proposta: la prima, da provare all'orecchio, col salto a
  scelta. Serve prima del giro 3.
- Quando fare il giro della regola generale della decisione 44 nei documenti normali, con le sue foglie e col contrasto al posto della
  classe di colore (dal 9 dicembre). Il giro 3 proposto da `BANCO_FINANZA.md` § 12 è questo.
- Se accendere la cura delle legature, dopo una prova d'ascolto delle parole con «ff» e «ffi» (dal 9 dicembre).
- Se il Mac debba leggere come scansioni le pagine il cui solo testo è d'arredo (domanda della revisione del 9 dicembre).
- Se all'avvio l'app debba riaprire l'ultimo libro: fino alla fine del test esterno si parte dalla Home (decisione 53), e se ne riparla se lo
  chiedono i tester. Per quel momento: la Home è dalla build 22 (1° luglio 2026, `e4069e3`), dopo due arresti all'apertura di un documento
  pesante; pochi giorni dopo la vista di lettura è diventata quella di oggi, che costruisce solo le celle in vista (`72c3a8a`); che basti a
  togliere quegli arresti non è provato.

Le domande chiuse stanno nell'archivio (sezione 7).

## 4. La coda dei lavori

Solo ciò che è aperto, dal più importante (stato al 27 dicembre 2026). Le voci chiuse stanno nell'archivio (sezione 7).

- **I giri proposti dal banco di banca e finanza** (27 dicembre; `BANCO_FINANZA.md` § 12, col guadagno e il rischio di ciascuno; sono proposte). In ordine:
  1. tabelle e figure annunciate, con le loro scritte fuori da note e titoli; la lingua del documento per voto e quella dei capoversi interi
     (decisione 55); la cura delle sottolineature qui sotto;
  2. le note grandi quasi come il testo, insieme ai titoli numerati; poi, a parte, le note dei codici (voce qui sotto);
  3. quello che dice il disegno della pagina: testo chiaro che si vede, seconda colonna, pagine dell'editore, righe che ricorrono, testo barrato;
  4. gli altri titoli di questi documenti: copertine su più righe, titoli in linea e falsi, segnalibri e indice stampato, livelli;
  5. i titoli isolati, che servono ai manuali: prima si annota qualche pagina di v12, v32 e v38;
  6. le tabelle cella per cella, con la griglia che dà il sistema;
  7. il grappolo «articolo»: bibliografia voce per voce col suo salto in blocco, sommario iniziale, citazioni;
  8. Heron come testimone per titoli e note, dopo averne misurato il costo su un iPad vero;
  9. i valori dei grafici letti da un modello, solo se servono.

  Ogni giro che tocca titoli, note o tabelle guarda anche quattro cose che le reti di oggi non guardano: le lettere perse, i livelli dei titoli che c'erano
  già, la distanza delle note dal loro richiamo e la lunghezza degli elementi. Prima di cominciare servono documenti nuovi di questa specie, mai usati, per
  annotarne una trentina di pagine: li può dare solo il maintainer.
- **Una foglia per le note dei codici** (dal 23 dicembre; v04 e v05). Nei codici le note sono stampate a 6,49 punti contro i 7,48 del corpo: il
  rapporto, 0,87, sta sopra la soglia con cui l'estrattore riconosce una nota (0,85), e diventano nota solo le righe che cominciano col loro
  numero. La cura 79 rimette quei pezzi al loro posto dopo; la causa resta. Una foglia che riconosca le note dalla loro misura darebbe note intere
  dall'inizio e titoli più puliti: cambia la lettura dei codici in migliaia di punti, quindi vuole un giro suo, con le sue misure e un ascolto.
  **Dal 27 dicembre**: la stessa causa fa leggere come testo le note di v23 (102 pagine su 206, 66 volte in mezzo a una frase), di v38 (16 pagine) e di cinque
  documenti di finanza. In v23 il rapporto è 0,86. La regola provata in laboratorio (riga che comincia col numero, in fondo alla pagina o di seguito alla nota di
  prima, più piccola del corpo) non tocca i codici: `BANCO_FINANZA.md` §§ 9.1 e 12.
- **Una sottolineatura che comincia o finisce con soli segni si perde di vista a ogni rilettura** (trovato il 24 dicembre guardando la prova del Mac su
  v04; difetto di prima, dal 7 ottobre, `d8230db`; c'è ancora nelle build 79 e 15). **Deciso dal maintainer il 24 dicembre**: si cura nel primo giro
  dopo il rinnovo della quota di sabato 26 dicembre, e comunque prima della prossima build che porta cure ai tester (sono le cure a proporre la
  rilettura dei libri, ed è la rilettura che perde le sottolineature). Il giro del 26-27 dicembre vietava le modifiche al codice, quindi non l'ha fatta: è
  la prima cosa del prossimo giro che lo tocca.
  - *La causa* (campo, su v04). Per ritrovare una sottolineatura dopo una rilettura l'app conserva l'impronta delle parole scelte, fatta di sole lettere
    e cifre (`ContentAnchorIndex.quoteAnchor`, in `ContentAnchor.swift`). Se la prima o l'ultima parola è di soli segni (una virgoletta o una lineetta
    staccata) la funzione non trova dove cominciare o finire e l'impronta non nasce; `AnnotationReanchoring.reanchor` dà allora per persa la
    sottolineatura, anche se il testo è identico. Vale per ogni suo tratto: in una sottolineatura su più elementi (paragrafi, note) contano anche la fine
    del primo, l'inizio dell'ultimo e gli estremi di quelli in mezzo, e basta un tratto senza impronta per perderla tutta (letto nel codice, non provato).
  - *Che cosa vede chi legge*. La sottolineatura resta salvata ma dopo la rilettura non si vede; tornando alla lettura precedente riappare (campo: 20 su
    20). Con «Tieni la nuova lettura» quella di prima si cancella e il ritorno è chiuso. I segnalibri non c'entrano: 20 su 20 al loro posto.
  - *Il messaggio del Mac* (letto nel codice, non provato). `ParoleLetturaMigliore.esito`, in `LetturaMigliore.swift`, conta solo `underlinesOrphaned` e
    non `underlinesWithoutAnchor`: di una sottolineatura persa così dice che sono tutte al loro posto. Per i segnalibri fa lo stesso conto. iPhone e iPad
    contano tutte e due le voci (`ReprocessOffer.resultText`, `ReadingFromMac`). Oggi l'app del Mac non crea sottolineature e non le mostra nella lettura:
    quelle della prova le ha messe il programma, quindi il difetto si sente su iPhone e iPad.
  - *Le misure* (campo, 24 dicembre, `5ce40a0`). v04: 19 sottolineature su 20; la ventesima, su una nota di pagina 9 del file, cominciava da una
    virgoletta staccata, e la nota è identica nella lettura nuova. Nei 52 volumi (linea di base `mn1223_4099eb6_1`, iOS 27, le due letture di ogni volume
    insieme: 450.013 elementi, 19,7 milioni di parole) è di soli segni l'1,14 per cento delle parole; comincia così l'1,51 per cento degli elementi e finisce
    così il 2,64. Dicono quanto è comune il testo fatto così, non quante sottolineature vere si perdono, che non è misurato. Strumenti nel laboratorio del
    giro: `strumenti/campo_mac/quale.py` e `strumenti/parole_di_soli_segni.py`.
  - *Come evitarlo intanto*. Cominciare e finire la sottolineatura su una parola con lettere o cifre, e tenerla dentro un paragrafo solo. Dopo una
    rilettura, se ne manca una, tornare alla lettura precedente invece di tenere la nuova.
  - *La cura proposta*. L'impronta si prende dalla prima e dall'ultima parola del tratto che hanno una lettera o una cifra, e i segni agli estremi si
    rimettono quando la sottolineatura si ritrova; un tratto di soli segni, fra altri che si ritrovano, non fa perdere gli altri. Il Mac conta come l'iPad.
    Prima una prova rossa per ciascun caso: inizio, fine, più elementi, messaggio del Mac. Le impronte che mancano si coniano già all'apertura del libro e
    prima di una rilettura, quindi la cura salva anche le sottolineature già fatte e ancora visibili; quelle già nascoste, con la lettura di prima
    cancellata, no (dedotto).
- **Il testo grande nei libri** (decisione 50, 21 dicembre), due giri distinti. *Su iPhone e iPad*: scegliendo «Testo grande, contrasto
  massimo» il testo dei libri parte più grande (`DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` § 4.2: il tema dà un punto di partenza alla
  dimensione), sempre regolabile coi tasti A; chi l'ha già scelto non cambia. *Sul Mac*: il testo dei libri va a capo invece di tagliarsi; un
  giro dedicato, perché cambia l'altezza delle righe e con lei le cornici che VoiceOver usa, con tutte le reti della lettura e della vista del Mac.
  Con la prima parte cambia anche la spiegazione di «Testo grande» nelle Impostazioni di iPhone e iPad (`AppearanceWording`): oggi dice che
  quanto è grande il testo si sceglie mentre si legge. Con la seconda si rivede la posizione di lettura del Mac per chi non usa VoiceOver: oggi è
  quella del fuoco, una riga per elemento, e scorrere col mouse o col trackpad non la cambia (guardato il 22 dicembre e lasciato così).

- **La regola generale della decisione 44** nei documenti normali, con le foglie: le linguette dei codici (patch pronta nel laboratorio,
  `giro_build7_build70_20261209_5db10b2/elenchi/foglia_linguette_codici_20261209.patch`), le copertine, le cifre bianche nei cerchietti,
  le pagine promozionali, la riga bianca di una tabella della famiglia DPC; il contrasto al posto della classe di colore; lo sfondo per
  gruppi di caratteri. Misurata il 26 dicembre: nei documenti di finanza il testo chiaro che si vede si perde in tredici su trentuno. Una guardia sola,
  la riga che ricorre non si tocca, lascia com'è il banco: cambia solo l'ultima pagina di v06 e v26, che è pubblicità dell'editore (`BANCO_FINANZA.md`
  § 9.1; giro 3 della proposta).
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
- **Una spiegazione della guida contata e mai sentita** (misurata il 22 dicembre; difetto di prima, su iPhone e iPad, nei passi dello scrub e del
  segnalibro): il motore conta una spiegazione quando la mette in coda, e la tiene nel conto anche se la sua voce non si sente, perché un altro
  errore ne prende il posto prima del suo turno o perché «Ripeti» svuota la coda. Così la persona ne sente una sola invece di due, o nessuna. Per
  esempio, in una guida ripresa allo scrub: il cursore che si posa da sé sul testo è contato e non si spiega; il primo errore, fatto mentre la
  guida spiega lo scrub, si spiega; il secondo, trenta secondi dopo, no (sei corse su sei). Nella persona a caso, 82 guide su 27.000 hanno almeno
  un errore rimasto senza la spiegazione dovuta (il giudice non lo vede: non ha una regola per questo); in una persona che sbaglia di continuo,
  9.176 su 10.000 allo scrub (fra queste il seme 5334) e 4.770 su 10.000 al segnalibro. Cura da provare: il motore conti le spiegazioni quando si
  dicono, e non quando le mette in coda; la regola le conta già (`timesSaid`). Fa sentire spiegazioni in più: vuole la persona a caso prima e
  dopo, e una regola del giudice. Vicino a questo, un caso visto una volta (seme 1391): chi esce dall'app mentre risente l'istruzione al turno di
  una spiegazione già detta, al ritorno sente «Riprendiamo» e poi niente fino al promemoria.
- **Residui rari della posizione di lettura su iPhone e iPad** (revisione del 23 dicembre, letti nel codice e non misurati; tutti di prima,
  nessuno perde niente):
  - Chi a metà libro torna all'inizio toccando la cima dello schermo, e poi accende VoiceOver, riparte dal vecchio punto (col dito che trascina e coi
    tasti no: `ContinuousReadingView`, dove si riconosce lo scorrimento della persona).
  - A schermo intero, con VoiceOver, un'interruzione arrivata sul primo elemento del libro non si fotografa, e se ce n'era già stata una più avanti il
    ritorno porta là (`ContinuousReadingViewController.positionBeforeInterruption`; lo split è già a posto). La condizione protegge dal ritorno
    all'inizio che VoiceOver fa da sé, quindi non basta toglierla.
  - Alle ultime righe: girare in verticale, cambiare la dimensione del testo e tornare in orizzontale riporta fino a una schermata indietro; e lasciare
    l'app in verticale senza scorrere salva l'elemento in cima, un po' prima.
  - Con due libri collegati, chi riporta il primo all'inizio col dito e poi accende VoiceOver trova il secondo al suo punto di prima, non all'inizio
    con l'altro.
  - Con due libri collegati, se al ritorno da un'altra app VoiceOver si posa dopo circa 1,4 secondi, o se si accende VoiceOver mentre si è fuori
    dall'app, la metà senza cursore può ancora spostarsi.
- **Due resti delle note**, che nel banco non succedono. Una nota che non combacia con nessuna riga della pagina resta intera com'è nel documento: se una
  foglia ci aveva unito più note, i richiami dopo il primo non vi si agganciano (dal 23 dicembre le righe si trovano per testo, e capita meno). E una
  parola spezzata, seguita dalla sua coda col richiamo e poi da un capoverso in minuscolo, si unisce al capoverso invece che alla coda
  (`Granularity.swift`, la continuazione in minuscolo si prova prima).
- **La coda di una parola spezzata, gli ultimi casi** (terza revisione del 23 dicembre, provati su frasi inventate; nel banco non succedono). Se il
  richiamo è staccato dalla parola con uno spazio («legge 14», «comma 14») si legge, perché non si distingue da un numero del testo. «ex-» a fine riga
  seguito da «art. 12» diventa «exart.» e perde il 12, come nella build 78.
- **La Home del Mac, due casi rari dell'offerta** (di prima, visti dalla terza revisione): con due letture pronte, guardare dal menu quella di un libro
  toglie «Apri ora» dell'altro (l'offerta resta, e la riga del libro la dice); e se il file di un'offerta si rovina e il libro non ha niente da
  rileggere, la riga dice ancora «lettura migliore disponibile», ma premendo non succede niente (`LetturaMigliore.swift`, `apriOfferta`).
- **VoiceOver al ritorno nell'app, sull'iPad** (visto il 15 e il 19 dicembre nel simulatore, iPadOS 27): tornando da un'altra app si posa sulla
  maniglia di sistema «Ridimensiona» invece che sull'elemento di prima. Scelta del sistema, non toccata.
- **Ciò che VoiceOver dice senza avvisare l'app** (dal 15 dicembre, limite di iOS): i nomi delle azioni sfogliate col rotore; una frase della
  guida può cominciare sopra quelle parole, o zittirle. Nella scelta dei file, che è di un altro processo, dal 19 dicembre la guida non
  zittisce mai VoiceOver; resta che un gesto fatto proprio mentre la guida comincia non le arriva.
- **Le risposte dei tester** sulle build 74-79 dell'iPad e 10-15 del Mac; dalla 79 e dalla 15 anche quelle degli esterni.
- **Un'icona nella tavolozza delle atmosfere**: è una funzione nuova, da proporre al maintainer.
- **Piccole cose viste il 22 e il 23 dicembre, e lasciate**:
  - `ReadingStyle.differentiation` lo leggono solo le prove, nessuna vista: si toglie, o si usa, quando si tocca lo stile di lettura.
  - L'app del Mac dichiara di essere fatta con l'SDK 26.0 benché lo sia col 27, perché SwiftPM scrive il minimo del pacchetto. Era così anche
    la build 12 e non si è visto nessun effetto: da ricontrollare se macOS cambia aspetto alle app fatte col 27.
  - Il giro di Tab nella finestra «Modelli e officina», che è SwiftUI, non si può provare con la navigazione da tastiera del sistema spenta.
    Quello della Diagnostica sì, da dentro il processo.
  - Con una tastiera esterna, sull'iPhone con iOS 27 il primo A capo battuto dopo l'accensione a volte non arriva al campo della ricerca (visto nel
    simulatore, due volte in una decina di suite; sul dispositivo non provato).
  - Le reti chiedono le catture ai simulatori attraverso un file solo (`/tmp/scabo_extraction_request.json`): finché una rete cattura non si può
    lanciare una suite dell'app, che lo riscriverebbe (`RealPdfBenchTests`). Un file per richiesta toglierebbe il vincolo.
- **Il disco del Mac di sviluppo**: la mappa del 22 dicembre, in sola lettura, coi circa 120 GB del 12-20 dicembre ritrovati e le proposte di
  pulizia, è nel laboratorio (`giro_verifiche_20261222_2478644/disco/MAPPA_20261222.md`). Niente è stato cancellato.
- **Misure sull'iPad A14**: tempo e memoria del disegno delle pagine col testo chiaro.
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

- 27 dicembre — «riordino dei documenti»: soli documenti; decisione 55.
- 26-27 dicembre — «banco banking & finance»: sola misura, `BANCO_FINANZA.md`.
- 23-24 dicembre — «correzioni, residui e pulizia»: build 79 e 15, anche agli esterni.
- 23 dicembre — «manutenzione: i sei difetti e il nome»: build 78 e 14.
- 22-23 dicembre — «verifiche e rifiniture»: build 77 e 13.
- 20-22 dicembre — l'overhaul grafico in tre tappe (Elettrico, Ambra, Acido): build 74-76 e 10-12.
- 19-20 dicembre — «la guida, chiusura e test esterno», poi manutenzione e decisioni del 20: build 73 e 9.
- 12-16 dicembre — manutenzione e ordine; la guida con la voce e la sua precedenza su VoiceOver: build 71, 72 e 8.
