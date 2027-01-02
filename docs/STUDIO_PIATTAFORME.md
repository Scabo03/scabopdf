# Studio: repo, piattaforme e distribuzione

> Seconda parte del giro di studio «il motore di lettura e le piattaforme» (2 gennaio 2027, da main `6513ff9d`; build 83 per iPhone e iPad, 19 per il Mac). La prima parte è [`STUDIO_MOTORE.md`](STUDIO_MOTORE.md).
> Sono **proposte**: nel giro non si è toccato niente, né nel codice, né su GitHub, né su App Store Connect, né nel portale Apple Developer.
> Ogni affermazione porta la sua prova: **fonte** (una pagina ufficiale, con l'indirizzo al § 11, letta il 2 gennaio 2027), **campo** (misurato nel giro o letto nel codice), **dedotto**, **non verificato**.

## 1. In breve

**Una raccomandazione sola, in tre passi.** *Un repo solo*, con il codice comune in una cartella sua (l'ipotesi 2, nella forma più piccola: si spostano cinque cartelle). *Un record solo*, quello di oggi, e **per prima si pubblica sull'App Store l'app per iPhone e
iPad**. *Il Mac resta su TestFlight finché il motore nuovo non è provato, e poi si pubblica sull'App Store anche lui.* Un secondo repo, piccolo e pubblico, nasce solo quando serve una pagina per chi usa l'app: la privacy e l'assistenza, che lo store pretende comunque.

L'orientamento del maintainer («rilasciare su App store la versione mobile, e tenere notarizzata e su GH la versione Mac coi modelli dentro») regge per la metà mobile. Per il Mac il consiglio è un altro, e le ragioni sono due fatti:

- **al motore nuovo non serve stare fuori dallo store.** Il modello scelto nella prima parte, convertito per i dispositivi Apple, pesa 65 MB: si aggiunge a quello di oggi, che ne pesa 164, e più avanti può prenderne il posto (campo);
- **«coi modelli dentro» si può fare anche nello store**: un'app per macOS può pesare fino a 200 GB, e Apple ospita fino a 200 GB di file separati, compresi nella quota annua (fonte).

**Ma il terzo passo è una scelta del maintainer, non una conseguenza dei fatti, perché è l'unico che non si annulla.** Quando la revisione approva la seconda piattaforma, l'app diventa un acquisto universale per sempre, e da lì una piattaforma sola non si
toglie più: si può solo togliere dalla vendita tutta l'app (fonte). La strada di GitHub invece si può lasciare quando si vuole: GitHub prima e store dopo non perde niente, il contrario sì. E ha vantaggi veri: nessuna revisione a ogni versione, la libertà di
usare motori che lo store non ammette, le versioni vecchie sempre scaricabili, e un'app che continua a funzionare anche se un giorno l'iscrizione ad Apple scade, mentre quelle dello store spariscono dalla vendita (fonte). Si paga con due certificati, un
programma d'aggiornamento, una pagina e una prima installazione di otto passi con VoiceOver invece di cinque, da costruire e poi da tenere. Il consiglio resta lo store **perché chi non vede ci installa e aggiorna le app da solo, con gesti che conosce già**;
chi dà più peso alla libertà e al poter tornare indietro ha ragioni altrettanto buone per GitHub.

**Non c'è fretta di scegliere.** I primi due passi sono gli stessi comunque, e fino all'invio del Mac non si chiude nessuna porta. Le cose che farebbero cambiare il consiglio si sapranno strada facendo: se l'app del Mac vorrà motori pesanti in
Python (Surya, docling), che oggi la decisione 16 di LAYER2 esclude; se servirà dare le cure agli utenti lo stesso giorno; se la revisione farà difficoltà sulla sostanza dell'app.

## 2. Com'è oggi (campo)

Cinque pacchetti comuni stanno sotto `app/ios` (ScaboCore 51.897 righe, ScaboChain 6.906, ScaboPageStructure 2.417, ScaboGuide 6.147, ScaboAtmosphere 2.912: in tutto 70.279); l'app per iPhone e iPad ne ha 40.970 con le prove, quella per il Mac 23.255.
Il Mac prende i cinque pacchetti con percorsi del tipo `../../ios/…`. La pipeline in Python è dormiente. Il repo è pubblico, 1.235 commit, 222 MB di storia e modello.

**Quanto lavoro attraversa i confini.** Dal 16 ottobre al 1° gennaio, su 444 commit che toccano le app, **197 toccano il codice comune (44 per cento), e 120 toccano insieme il codice comune e almeno un'app** (72 con l'iPad, 9 col Mac, 39 con tutti e due). Con
repo separati ognuno di quei 120 sarebbe diventato due o tre commit in posti diversi, più un cambio di versione: una decina alla settimana.

## 3. Il codice e il repo

### 3.1 Che cosa resta comune per forza, e che cosa può divergere

Deve restare comune **tutto ciò che decide che cosa si legge**: l'estrazione, la catena, i plugin, le note, le risorse visive, il modello d'impaginazione con la sua decodifica, il formato della cache, delle annotazioni e del pacchetto `.scabolettura`.
Altrimenti lo stesso libro si legge in due modi, e una lettura fatta sul Mac non si adotta più sull'iPad. Può divergere ciò che sta intorno: le viste (UIKit e AppKit), i moduli di VoiceOver, le corsie di pubblicazione, l'officina del Mac.

**Se il Mac avrà motori più pesanti**, la divergenza deve passare dai dati e non dal codice. Il prototipo della prima parte lo mostra: il modello consegna alla catena un elenco di regioni, e le regole che le usano sono le stesse. Un motore del Mac può
consegnare regioni migliori, o il testo di una scansione, attraverso le stesse due porte che ci sono già (l'innesto dell'officina e l'estrattore delle scansioni), senza una seconda catena. La guida con la voce e le atmosfere sono comuni per scelta, non
per forza.

### 3.2 Le ipotesi a confronto

| | 1. Com'è oggi | 2. Un repo, riordinato | 3. Come la 2, più un repo per la pagina | 4. Tre repo, col comune a versioni | 5. Due repo separati |
| --- | --- | --- | --- | --- | --- |
| Che cosa si rompe | niente | poco: 17 righe in 8 file fuori dai documenti (cinque nel progetto di Xcode, cinque nel manifesto del Mac, sette fra reti, prove e file di git, compresa quella del modello in LFS), 18 righe in 12 documenti vivi, tre strumenti di laboratorio | come la 2; il secondo repo non tocca il primo | le corsie, le undici reti, le prove d'identità, i laboratori, le regole di apertura e chiusura dei giri | come la 4, e in più 70.279 righe da tenere in due copie |
| iPad e Mac leggono uguale | sì: stesso commit | sì: stesso commit | sì | solo se le due app puntano alla stessa versione del comune: una regola in più da controllare, e le reti che confrontano i due devono prendere tre repo | no, se non a mano |
| Una cura della lettura | un commit | un commit | un commit | un commit nel comune, una versione nuova, due aggiornamenti, due prove | due cure, e la seconda non è mai identica |
| Il contesto delle sessioni | il nome inganna: il comune sta sotto «ios» | ogni cartella dice che cos'è | come la 2 | tre cartelle da aprire e tre `CLAUDE.md` da tenere allineati | due, che divergono |
| Storia e versioni | intera | intera: gli spostamenti sono nello stesso repo, `git log --follow` e `git blame` li seguono | intera; il secondo repo nasce vuoto | la storia di tre cartelle si può estrarre (fonte: GitHub, «Splitting a subfolder»), ma gli indirizzi dei commit citati in una quarantina di documenti non valgono più | come la 4 |
| Si torna indietro | | con un `git revert` | cancellando il secondo repo | con fatica: la storia va ricucita | no |

**Un'ipotesi in più, scartata**: il comune in un sottomodulo di git. Tiene le app allineate a un commit preciso, ma ogni cura chiede comunque due commit in due repo, e una copia scaricata senza i sottomoduli non si costruisce.

**L'ipotesi dell'interlocutore regge, con due correzioni.** La 2 va bene, ma più piccola di come si pensa di solito: l'app mobile e quella del Mac restano dove sono (`app/ios`, `app/macos`), e **si spostano soltanto i cinque pacchetti comuni** in `app/comune`,
con le reti che confrontano i due. Fuori dai documenti cambiano 17 righe in 8 file, nei documenti vivi altre 18 (campo, contate con `git grep`). La 3 va bene, ma il secondo repo **non serve per scaricare l'app**, che sta
nello store: serve per la pagina con la privacy e l'assistenza, e nasce quando serve quella pagina.

### 3.3 Quando farlo

**Dopo il motore.** Il riordino non si sente e non si vede: il maintainer chiede pagine lette meglio, e il primo giro deve dare quelle. Prima però delle novità nella distribuzione, perché quelle aggiungono file e corsie, ed è meglio metterli subito al loro
posto. Un giro breve, di sole rinominazioni, in un commit che si può annullare, quando nessun ramo è aperto. Verifica: le app che ne escono sono le stesse (impronta dei sorgenti dei pacchetti prima e dopo, reti di lettura identiche al byte, le due corsie
in modalità di sola prova).

### 3.4 La pipeline, i documenti, le regole

- **La pipeline** resta dov'è: è dormiente, spostarla costa e non dà niente, e lo schema che condivide con le app sta già in `shared/`.
- **I documenti** restano nel repo del codice: 82 file che le sessioni leggono insieme al codice, allo stesso commit.
- **Le regole**: un terzo di `CLAUDE.md` (6.769 byte su 19.490, campo) parla della disciplina dello schema, che serve solo a chi tocca la pipeline. Andrebbe in un `CLAUDE.md` dentro `pipeline/`, che si carica solo lavorando lì: meno testo in ogni
  sessione, e nessuna regola persa. Lo stesso può fare il Mac con le sue. È un lavoro da fare nel giro del riordino.

## 4. Apple Developer e App Store Connect

**La piattaforma macOS, se il Mac non va nello store.** Non si può più togliere: una piattaforma si cancella solo se non ci è mai stata caricata una build (fonte: Add platforms). Può restare ferma. Ogni piattaforma ha la sua versione e si manda in
revisione scegliendo quella versione (fonte: Submit an app); nessuna pagina dice che una piattaforma senza una versione pronta blocchi l'altra. Che l'app mobile si possa pubblicare da sola senza intoppi è dunque **dedotto**, e si vedrà al primo invio. C'è invece
un passo che non si ritira: **quando la revisione approva due piattaforme, l'app diventa un acquisto universale per sempre** (fonte). Oggi non è ancora avvenuto, perché le revisioni passate erano solo quelle di TestFlight.

**L'identificativo dell'app del Mac.** Conviene tenerlo, in tutti gli scenari. È il nome del contenitore in cui stanno la libreria, le preferenze, i modelli scaricati e i diari: un identificativo nuovo vuol dire una libreria vuota e un trasloco da scrivere.
Nel record non si può comunque cambiare dopo il primo caricamento (fonte: App information). Il prezzo di tenerlo è che l'app presa da TestFlight e quella presa da un'altra parte non convivono: sono la stessa app, e l'ultima installata sostituisce l'altra.

**L'app per iPad sul Mac App Store.** Compare da sola sui Mac con chip Apple, se non si dice di no; si spegne in «Pricing and Availability», vale per tutte le versioni, e l'opzione non c'è se lo stesso record ha già una versione per macOS nello store
(fonte: Manage availability of iPhone and iPad apps on Macs with Apple silicon). Se sullo store c'è anche l'app vera per il Mac, la questione non nasce. Nell'intervallo in cui è pubblica solo l'app mobile **conviene spegnerla**: due app con lo stesso
nome sullo stesso Mac, una delle quali mai provata lì con VoiceOver, confondono chi le cerca.

**Il certificato e la notarizzazione** servono solo se l'app del Mac si distribuisce fuori dallo store. Serve un certificato Developer ID, e **lo può creare solo il titolare dell'account** (fonte: Create Developer ID certificates). La notarizzazione è un controllo automatico, non una
revisione: finisce quasi sempre entro cinque minuti, e nel 98 per cento dei casi entro quindici (fonte: Customizing the notarization workflow). Chiede l'esecuzione protetta, che la nostra app ha già, e una marca temporale, che oggi la costruzione non
mette. Al maintainer toccano: creare il certificato, conservarne la chiave con una copia, dare le credenziali allo strumento di Apple.

**Un record nuovo** non ha senso. Un record distinto vuole un identificativo distinto: su iPhone e iPad vorrebbe dire ricominciare con una libreria vuota, perdere i tester, i gruppi e il collegamento pubblico; sul Mac, perdere l'acquisto unico. I record
separati non si fondono più (fonte: Add platforms).

## 5. L'app del Mac fuori dallo store

### 5.1 Che cosa si guadagna davvero

Poco per il motore, qualcosa per la libertà.

- **Il motore nuovo no**: è un modello di 65 MB in Core ML, sta nell'app sul Mac come sull'iPad.
- **Il lettore delle scansioni (GLM, 1,43 GB) quasi no.** Oggi l'app lo scarica da Hugging Face con un servizio suo. Le regole del Mac App Store dicono che un'app non scarica codice o risorse «to add functionality or significantly change the app from what we see
  during the review process» (2.4.5, punto iv; fonte). Le build 2 e 15 del Mac, che quel servizio l'hanno già, hanno passato la revisione di TestFlight (campo, `RELEASE_TESTFLIGHT.md`): è un buon segno, non una garanzia, perché la revisione dello store è
  un'altra. Se non passasse, le strade sono due: metterlo dentro l'app, oppure affidarlo ad Apple come pacchetto di risorse separato, che si scarica a richiesta e si prova con TestFlight, da macOS 26 in poi, cioè dal nostro minimo (fonte). La seconda
  toglie il permesso di rete e il nostro servizio di scaricamento, ma **non è gratis in lavoro**: vuole un'estensione, un gruppo condiviso e l'avanzamento da mostrare, in un'app che oggi si monta con uno script, e il pacchetto passa anche lui dalla revisione.
- **I motori in Python (Surya, docling, Marker) sì**: nello store non entrano. La decisione 16 li ha messi fuori dal prodotto. Nel banco di finanza il loro vantaggio sui PDF col testo sta nell'ordine delle colonne, che il motore nuovo cura poco (le pagine a due
  colonne buone passano da 4 a 8 su 11, ma una sola di quelle quattro aveva l'ordine sbagliato; con MinerU sono 11), e nei ruoli, dove oggi sono avanti e dove il motore nuovo accorcia la distanza (`STUDIO_MOTORE.md` §§ 3 e 4).
- **La libertà dalla revisione sì**: una cura si dà agli utenti in un'ora. Nello store metà degli invii ha risposta in un giorno e nove su dieci in due (fonte: App Review); per i tester interni di TestFlight non c'è attesa in nessun caso.
- **La durata sì**: un'app firmata Developer ID si scarica e funziona anche se l'iscrizione ad Apple scade; quelle dello store diventano «unavailable in all storefronts» (fonte: Resolving access issues).

### 5.2 Con o senza la sandbox

Fuori dallo store la sandbox è una scelta (fonte). Conviene tenerla. L'app apre libri arrivati da chiunque e fa girare modelli scaricati: se un PDF fatto apposta la rompe, la sandbox è ciò che resta fra lui e i documenti dell'utente. La libreria resta nel
suo contenitore, dove è già, protetta dalle altre app. Toglierla servirebbe solo a lanciare programmi esterni, cioè i motori in Python. Un aggiornatore dentro la sandbox funziona, con un servizio d'installazione a parte e un'eccezione temporanea nei
permessi (fonte: Sparkle, Sandboxing).

### 5.3 «Coi modelli dentro»

| che cosa | peso | dove gira |
| --- | --- | --- |
| modello d'impaginazione di oggi (Heron) | 164 MB | iPhone, iPad, Mac; già dentro l'app |
| modello d'impaginazione nuovo (PP-DocLayoutV4, Core ML a precisione mista) | 65 MB | iPhone, iPad, Mac; accanto a Heron, e più avanti forse al suo posto |
| GLM, lettore delle scansioni | 1,43 GB | solo Mac, si scarica a richiesta |
| voci provvisorie del catalogo (Xiaomi, Surya, docling, Granite, Qwen, Phi) | da 282 MB a 2,28 GB l'una | non si scaricano né si eseguono (decisione 22) |
| il pacchetto del Mac di oggi | 180 MB | |

- **Tutto dentro l'app.** Un solo scaricamento, niente da scegliere, niente rete. Ma 1,6 GB a ogni utente, scansioni o no, e per intero a ogni aggiornamento, se l'aggiornatore non fa le differenze. Su GitHub ci sta: il limite è sotto i
  2 GiB per file, senza limite di banda per le release (fonte); un secondo modello grande non ci starebbe più.
- **File separati.** L'app resta leggera, ma chi installa deve prendere due cose e metterle al posto giusto: con VoiceOver è la strada peggiore.
- **Scaricati a richiesta, come oggi.** È la via migliore per chi usa l'app: la scelta si fa quando serve, con il peso detto prima. Nello store resta così se la revisione l'accetta, oppure diventa il pacchetto ospitato da Apple (§ 5.1).

### 5.4 Licenze

Per ogni pezzo: se si può ridistribuire, e con quali obblighi. Le licenze dei modelli sono quelle dichiarate nelle schede ufficiali, lette il 2 gennaio 2027.

| pezzo | licenza | si ridistribuisce | obblighi |
| --- | --- | --- | --- |
| PP-DocLayoutV4, V3, V2 (PaddlePaddle) | Apache 2.0 | sì | testo della licenza, e la nota che il modello è stato convertito |
| Heron, egret-large (docling-project) | Apache 2.0 | sì | gli stessi; l'app li rispetta già per Heron |
| GLM-OCR (zai-org) | MIT | sì | l'avviso di copyright. La conversione GGUF che l'app scarica non dichiara una licenza sua: **non verificato**, ma è la conversione di un modello MIT fatta da chi mantiene llama.cpp |
| llama.cpp | MIT | sì | l'avviso |
| Xiaomi OCR 0, Granite Docling, Qwen3 | Apache 2.0 | sì | testo della licenza |
| Phi-4 mini, docling (il programma) | MIT | sì | l'avviso |
| Surya 2 | OpenRAIL-M modificata | solo entro certi usi e sotto un certo fatturato | le stesse condizioni passano a chi la riceve: resta fuori |
| Sparkle, se servisse | tipo MIT, con altri avvisi dentro | sì | tutti gli avvisi |
| voce della guida (ElevenLabs) | condizioni del servizio | sì, se generata con un piano a pagamento; il piano gratuito vale solo per usi non commerciali (fonte) | nessuno noto: la decisione 47 registra che la licenza commerciale del piano vale |
| icona | disegnata nel progetto (una lettera su fondo colorato, giugno 2026) | sì | nessuno noto; è provvisoria |
| documento della guida | scritto nel progetto | sì | nessuno |

**MinerU** usa lo stesso modello V4, ma la sua licenza è Apache 2.0 con condizioni aggiunte: dal suo codice non si prende niente. I pesi vengono da PaddlePaddle e le regole intorno sono nostre.

### 5.5 Gli aggiornamenti

Nello store li fa il sistema. Fuori serve Sparkle, che è lo strumento abituale: firma propria oltre a quella di Apple, differenze fra versioni, note di versione (fonte). Il costo: un servizio d'installazione nell'app, un'eccezione nei permessi, un
indirizzo da cui leggere l'elenco delle versioni, **una chiave privata da conservare** (se si perde si può ancora cambiare, perché l'app porta anche la firma di Apple; se la rubano, serve cambiarla subito) e la cura di seguirne le correzioni di sicurezza:
tre nelle ultime diciannove versioni, nessuna nelle ultime cinque (fonte).
La sua finestra è fatta di controlli normali di macOS; come si legge con VoiceOver è **non verificato**, e sarebbe la prima cosa da provare.

### 5.6 La prima installazione, con VoiceOver

Il testo dei passi viene dalle pagine di Apple; l'ordine preciso degli annunci è **non verificato**, perché in questo giro non si costruisce né si firma niente.

**Dallo store**: si apre App Store, si cerca ScaboPDF, «Ottieni», conferma con l'impronta o la password, «Apri». Cinque gesti, in un'app che chi usa VoiceOver conosce.

**Da GitHub**, con un pacchetto d'installazione firmato, che è la forma più guidata:

1. la pagina della versione, in Safari: fra i titoli si trova «Assets», e lì il collegamento al pacchetto;
2. Safari chiede se permettere gli scaricamenti da quel sito, e annuncia quando ha finito;
3. nella cartella degli scaricamenti si apre il pacchetto; il sistema controlla che sia firmato e notarizzato;
4. l'Installer guida a passi: «Continua», destinazione, «Installa»;
5. chiede la password di un amministratore;
6. «Chiudi», e la domanda se cestinare il pacchetto;
7. in Applicazioni si apre ScaboPDF; il sistema chiede conferma, perché l'app viene da Internet;
8. su un Mac che aveva già l'app di TestFlight, il sistema può chiedere un permesso in più (§ 6).

Il pacchetto d'installazione vuole un secondo certificato, «Developer ID Installer», oltre a quello dell'app. Con un archivio zip i passi sono meno, ma l'app resta fra gli scaricamenti, e finché non si sposta macOS può aprirla da un posto provvisorio, dove
l'aggiornatore non può lavorare. Un'immagine disco di solito chiede di trascinare, che con VoiceOver è il gesto più scomodo; si può copiare anche con i comandi del Finder, ma va spiegato.
**Un'app non notarizzata** passerebbe invece dalle Impostazioni di sistema, «Privacy e sicurezza», «Apri comunque», entro un'ora (fonte): da escludere.

### 5.7 Prove e segnalazioni senza TestFlight

TestFlight dà oggi, senza codice nostro: inviti, gruppi, 90 giorni per build, commenti e fotografie dello schermo, fino a 10.000 esterni (fonte). Fuori dallo store si rifà così: versioni di prova come «pre-release» su GitHub, o un secondo elenco
dell'aggiornatore per chi lo sceglie; commenti per posta, non nelle segnalazioni pubbliche di GitHub, dove un tester metterebbe in piazza il titolo del libro che legge; la diagnostica com'è adesso, un file che l'utente esporta e manda lui: **non esce mai da
sola**, e questo non deve cambiare in nessuno scenario.

## 6. La libreria del Mac

**Il passaggio più sicuro è quello che non c'è.** La libreria sta nel contenitore che il sistema lega all'identificativo dell'app. Se identificativo e squadra restano gli stessi, che l'app venga da TestFlight, dal Mac App Store o da GitHub, **libri,
segnalibri, punto di lettura, modelli e preferenze restano dove sono**.

**Un permesso che il sistema può chiedere, in tutte e due le strade.** Da macOS 14 il sistema lega il contenitore anche alla firma: se una versione della stessa app ha un requisito d'identità diverso, chiede il permesso a chi usa il Mac, e se la risposta è no
l'app non parte (fonte: Accessing files from the macOS App Sandbox). L'app di TestFlight installata oggi si identifica con un segno del certificato beta che né una firma Developer ID né le app del Mac App Store hanno (campo: quattro app dello store provate con
`codesign`). La domanda può quindi arrivare anche passando da TestFlight allo store, non solo passando a GitHub (**non verificato**, come quante volte arrivi). Apple spiega come dare alle versioni requisiti compatibili: si copia quello che scrive Xcode, non si
scrive a mano (fonte: TN3127). È la prima cosa da provare prima di far uscire il Mac, in un posto qualunque.

**Se un giorno servisse davvero un trasloco**, è stato provato con una **libreria finta**: tre PDF scritti apposta, uno spazio, una cartella, un'etichetta, un segnalibro, una sottolineatura, una nota personale, il punto di lettura (campo, lo stesso codice
dell'app, `strumenti` del laboratorio). La copia in un altro contenitore si riapre uguale in tutto; ogni libro si apre senza rielaborare; il segnalibro cade sullo stesso testo; la libreria di partenza non cambia di un byte. Tornando indietro con la
copia si tiene anche ciò che si è aggiunto dopo; senza riportarla, si perde. La ricetta: copiare in una cartella provvisoria accanto, controllare le impronte di tutti i file, e solo allora darle il nome giusto; l'originale resta finché l'utente non lo toglie.

**La prova ha trovato un rischio che c'è già oggi, su tutte e due le app, e non dipende da nessun trasloco.** Se il file `library.json` non si riesce a leggere (troncato, o scritto in una forma che quella versione non capisce), l'app parte con la libreria
**vuota**, e al primo gesto qualunque **scrive il vuoto sopra il file di prima**, senza tenerne una copia (campo). I PDF restano sul disco, ma titoli, cartelle, segnalibri, sottolineature, note e punto di lettura sono persi. Non risulta che sia mai
successo. La cura è piccola: prima di scrivere, mettere da parte il file che non si è riusciti a leggere, e dirlo. Apre il primo giro di attuazione, da sola (`STUDIO_MOTORE.md` § 9.2).

**Altri due fatti utili per tornare indietro.** Una versione più vecchia dell'app apre la libreria di una più recente, ma al primo gesto perde i campi che non conosce. Una copia interrotta a metà lascia nell'elenco libri che non si aprono e non si possono
rifare: per questo la ricetta controlla prima di cambiare nome.

## 7. Dispositivi e sistemi

Chi resta a iPadOS 26: iPad mini di quinta generazione, iPad di ottava, iPad Air di terza, iPad Pro da 11 pollici di prima e da 12,9 di terza (chip A12 e A12X). Tutti gli altri iPad che hanno il 26 hanno anche il 27. Gli iPhone sono gli stessi nei due
sistemi, da iPhone 11 in poi. macOS 27 gira solo sui Mac con chip Apple; il 26 anche su quattro Mac con Intel, che però la nostra app non serve, perché è costruita solo per i chip Apple (fonte per i sistemi, campo per la costruzione). La memoria Apple
la pubblica solo per alcuni iPad recenti: per gli altri i valori che circolano sono un indizio.

| funzione | iPhone e iPad datati (A12-A14) | iPhone e iPad recenti | Mac con chip Apple | dove non gira, che cosa succede |
| --- | --- | --- | --- | --- |
| lettura dei PDF col testo, note, titoli, ricerca, annotazioni | sì | sì | sì | |
| modello d'impaginazione (oggi Heron, domani anche V4) | sì, se il sistema concede memoria in quel momento | sì | sì | il libro si legge lo stesso, con le regole di oggi; l'app segna il motivo e propone di rifare più avanti. Il tempo sull'A14 è **da misurare** (`STUDIO_MOTORE.md` § 7) |
| griglia delle tabelle (Vision, dal sistema 26) | sì | sì | sì | la tabella si legge riga per riga |
| scansioni senza testo | no | no | sì, con Apple o con GLM | l'app lo dice. Sul Mac si legge e si manda la lettura all'iPad |
| GLM, 1,43 GB | no | no | sì, se scaricato | resta la lettura di Apple |
| guida con la voce, atmosfere, tre Layout | sì | sì | sì | |
| schermo diviso | solo iPad | solo iPad | no | |
| lettura preparata dal Mac (`.scabolettura`) | si riceve | si riceve | si produce | l'iPad legge il libro da sé |

**Fra 26 e 27 cambia il lettore di PDF del sistema**, non una nostra funzione: lo stesso libro può avere righe estratte in modo un po' diverso. L'app segna su ogni libro con quale sistema l'ha letto, e le reti provano tutti e due. Nel codice non c'è nessuna
funzione accesa solo dal 27 (campo).

**Il minimo 26 regge** (decisione 43). Da aprile 2027 bisogna costruire con l'SDK 27, ma il sistema minimo può restare molto più basso (fonte: Submitting). Passare al 27 escluderebbe cinque iPad e non darebbe niente.

**Chi ha solo l'iPad** (principio dell'utente senza Mac, LAYER2 § 0-bis) riceve il motore nuovo per intero: è la ragione più forte per preferire un modello piccolo, dentro l'app, a un motore da Mac. Gli restano fuori soltanto le scansioni.

**Le letture fatte sul Mac arrivano sull'iPad come oggi**, pure se le due app si scaricano da posti diversi: il pacchetto è un file, passa da AirDrop o dal cavo, e tutte e due le app ne dichiarano il tipo. Conta che la versione del formato sia conosciuta
dall'iPad; con due canali la distanza fra le versioni cresce, e il messaggio che l'app dà già in quel caso si sentirà più spesso.

## 8. L'app mobile verso lo store: che cosa manca

Solo l'elenco; niente di questo è stato fatto.

- **Il manifesto della privacy** nell'app per iPhone e iPad: il Mac ce l'ha, l'app mobile no (campo).
- **Una pagina pubblica con l'informativa sulla privacy e una con l'assistenza**, che porti un contatto vero: obbligatorie (fonte).
- **Le risposte sulla privacy** in App Store Connect: l'app non raccoglie niente, e va dichiarato.
- **Lo stato di «trader»** per l'Unione Europea: il maintainer deve dire se pubblica come professionista; in quel caso indirizzo, telefono e posta compaiono nella scheda (fonte: DSA). È una scelta sua, con una conseguenza personale.
- **Il questionario dell'età**, la categoria, il prezzo, i diritti sui contenuti.
- **I testi della scheda**: nome, sottotitolo, descrizione, parole chiave, novità.
- **Le immagini**: almeno una per iPhone con Dynamic Island, schermo medio, e una per iPad da 13 pollici; da aprile 2027, per chi costruisce con l'SDK 27.1 o successivo, anche per iPhone Duo (fonte). Farle bene senza vederle è un lavoro a sé.
- **Le etichette di accessibilità**: oggi volontarie, col tempo obbligatorie (fonte). Per un'app nata per VoiceOver sono la prima cosa che il pubblico cercherà. Si possono dichiarare solo le funzioni provate su ogni dispositivo.
- **Le note per chi rivede**: un PDF libero da allegare e due righe su come si prova l'app con VoiceOver.
- **L'icona definitiva**: oggi è quella provvisoria di giugno.

**Quando toccherà al Mac**, in più: le sue immagini e la sua scheda; il catalogo dei modelli senza le voci provvisorie (decisione 22); una risposta pronta se la revisione chiede dello scaricamento di GLM, o il pacchetto ospitato da Apple già fatto; la prova della
libreria passando da TestFlight allo store (§ 6).

## 9. Le decisioni di LAYER2 da riscrivere (proposte, non registrate)

Se la raccomandazione è accolta, la decisione 15 del § 12.16 resta valida. Ne serve una nuova, e una riga nella 22:

> **62. Dove si pubblicano le due app.** ScaboPDF si pubblica sull'App Store, con un record solo e un identificativo solo. Per prima l'app per iPhone e iPad. Quella per il Mac resta su TestFlight finché il motore nuovo non è provato, e poi si pubblica sull'App Store
> anche lei; prima di mandarla in revisione il maintainer lo conferma, perché da lì non si torna indietro. TestFlight resta il canale delle prove per tutte e due. Finché l'app per il Mac non è sullo store, quella per iPad non si offre sui Mac con chip Apple. La strada fuori dallo store, con la
> notarizzazione, resta descritta in `STUDIO_PIATTAFORME.md`.

> **22, aggiunta.** Le voci provvisorie si tolgono dal catalogo prima di mandare in revisione l'app del Mac.

La 16 dice «rete solo nel servizio di scaricamento»: cambia solo se un giorno GLM diventa un pacchetto di risorse ospitato da Apple, perché allora la rete non serve più a nessuno. Il § 14.1 mette già l'informativa sulla privacy in un repo pubblico del maintainer, e
la raccomandazione lo conferma.

Se invece il maintainer sceglie GitHub per il Mac, vanno riscritte la 15 (il Mac esce dal record e la sua piattaforma resta ferma) e la 16 («la strada è quella dello store» diventa «la strada è la notarizzazione, con la sandbox»); la 43 non cambia.

## 10. Che cosa non è verificato

- Che la versione per iOS passi la revisione e si pubblichi con la piattaforma macOS ferma.
- La domanda di permesso alla prima apertura, su un Mac che ha l'app di TestFlight, di un'app che arriva dallo store o da GitHub: il ragionamento poggia su due pagine di Apple e sulle firme guardate, non su una prova.
- Come si legge con VoiceOver la finestra di Sparkle, e l'ordine degli annunci nella prima installazione.
- Che la revisione dello store accetti lo scaricamento di un modello da un altro sito, come ha fatto quella di TestFlight, e che accetti il pacchetto ospitato da Apple per quest'uso.
- La licenza della conversione GGUF di GLM.
- La memoria dei singoli modelli di iPad e di iPhone.

## 11. Fonti

Tutte lette il 2 gennaio 2027 nel testo originale; il testo salvato, con l'ora, resta nel laboratorio. Nessuna di queste pagine porta una data d'aggiornamento leggibile.

| tema | pagina |
| --- | --- |
| piattaforme e acquisto universale | developer.apple.com/help/app-store-connect/create-an-app-record/add-platforms/ |
| invio in revisione | developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/ |
| identificativo | developer.apple.com/help/app-store-connect/reference/app-information/app-information/ |
| app per iPad sui Mac | developer.apple.com/help/app-store-connect/manage-your-apps-availability/manage-availability-of-iphone-and-ipad-apps-on-macs-with-apple-silicon/ |
| linee guida della revisione (2.4.5, 2.5.2, 5.2.1) | developer.apple.com/app-store/review/guidelines/ |
| requisiti d'invio, SDK 27 | developer.apple.com/app-store/submitting/ |
| peso massimo delle app | developer.apple.com/help/app-store-connect/reference/maximum-build-file-sizes/ |
| risorse ospitate da Apple | developer.apple.com/help/app-store-connect/manage-asset-packs/overview-of-apple-hosted-asset-packs/, …/reference/app-uploads/apple-hosted-asset-pack-size-limits/ e developer.apple.com/documentation/backgroundassets/downloading-apple-hosted-asset-packs; compresi nella quota: developer.apple.com/programs/whats-included/ |
| tempi della revisione, togliere un'app dalla vendita, iscrizione scaduta | developer.apple.com/distribute/app-review/, developer.apple.com/help/app-store-connect/manage-your-apps-availability/ e developer.apple.com/help/account/access/resolving-access-issues/ |
| certificato Developer ID | developer.apple.com/help/account/certificates/create-developer-id-certificates/ |
| notarizzazione | developer.apple.com/documentation/security/notarizing-macos-software-before-distribution e …/customizing-the-notarization-workflow |
| confezioni | developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution |
| sandbox e contenitori | developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox e …/xcode/protecting-local-app-data-using-containers |
| requisiti d'identità | developer.apple.com/documentation/technotes/tn3127-inside-code-signing-requirements |
| Gatekeeper, app da sviluppatori non registrati | support.apple.com/guide/security/sec5599b66df/web e support.apple.com/guide/mac-help/mh40616/mac |
| privacy, DSA, immagini, etichette di accessibilità | developer.apple.com/help/app-store-connect/ (manage-app-privacy, manage-european-union-digital-services-act-trader-requirements, screenshot-specifications, accessibility nutrition labels) |
| TestFlight | developer.apple.com/testflight/ e la guida di App Store Connect |
| sistemi e dispositivi | support.apple.com/guide/ipad/ipad213a25b2 (26 e 27), support.apple.com/guide/iphone/iphe3fa5df43 (26 e 27), support.apple.com/en-us/127255 (macOS 27), support.apple.com/en-us/122867 (macOS 26) |
| GitHub: release, LFS, Pages, divisione di una cartella | docs.github.com/en/repositories/releasing-projects-on-github/about-releases, …/billing/concepts/product-billing/git-lfs, …/pages/getting-started-with-github-pages/github-pages-limits, …/get-started/using-git/splitting-a-subfolder-out-into-a-new-repository |
| Sparkle | sparkle-project.org/documentation/sandboxing/, la licenza e il registro delle versioni nel suo repo |
| licenze dei modelli | le schede su huggingface.co dei depositi nominati al § 5.4, e i file LICENSE su GitHub |
| ElevenLabs | elevenlabs.io/terms-of-use |
