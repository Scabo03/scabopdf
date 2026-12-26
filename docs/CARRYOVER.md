# ScaboPDF — CARRYOVER 3.12

> Versione **3.12**, 27 dicembre 2026: il giro «banco banking & finance», di sola misura (la 3.11, del 23, è il giro «correzioni, residui e
> pulizia»; la 3.10, dello stesso giorno, è il giro «manutenzione: i sei difetti e il nome»; la 3.9, anche lei del 23, è il giro «verifiche e
> rifiniture»; la 3.6, la 3.7 e la 3.8, del 21 e 22 dicembre, sono le tre tappe dell'overhaul grafico; la 3.5, del 20 dicembre, sono le
> decisioni sulle domande dei due giri del 19-20 dicembre e la regola «Chi decide che cosa»; la 3.4 è la manutenzione dello stesso giorno).
> Il documento dice **lo stato vero di oggi**: le app e le build, le decisioni del maintainer, le domande aperte, la coda dei lavori, i laboratori e le regole fisse. La storia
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

## 1. Le app e le build (23 dicembre 2026)

- Dal 23 dicembre il codice delle app non cambia: il giro del 26-27 dicembre ha pubblicato solo documenti.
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
- **Le reti** di ogni giro che tocca la catena, la lettura o il Mac: sezione 6 e `docs/RELEASE_TESTFLIGHT.md`.

## 2. Le decisioni del maintainer

Stanno tutte in `docs/LAYER2_PRODUCT_DECISIONS.md`: il prodotto nei §§ 0-12, le decisioni numerate della lettura e dei giri dal 20
ottobre 2026 nel **§ 12.16** (da 1 a **54**, l'ultima del 23 dicembre). Le più recenti, in una riga (il testo che vale è quello di LAYER2):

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
- 47 (14 dicembre, aggiornata il 15): una guida con la voce dentro l'app, su iPhone, iPad e Mac, dalla Home a un documento scritto
  apposta; la voce non si sovrappone mai a VoiceOver; ogni frase ha il suo testo; proposta, mai imposta; alla fine tutto torna com'era
  salvo ciò che si sceglie di tenere; audio incluso nell'app, nessuna rete. Con le due correzioni del maintainer allo stesso giro: lo
  scrub si nomina per intero solo la prima volta; ogni passo dice dove stanno le cose, con le posizioni misurate. Dal 15 dicembre, su
  iPhone e iPad, **le frasi della guida hanno la precedenza sulla coda di VoiceOver**: gli lasciano il nome dell'elemento o l'inizio del
  blocco (tutto il testo, dove il passo chiede di ascoltare), poi lo zittiscono; un gesto nuovo ridà la precedenza a VoiceOver. E quando
  viene il loro turno, le frasi che dipendono da dove si è si confrontano con lo stato vero dell'app: «questa è una nota» si dice sulla nota.
  Dal 19 dicembre la stessa regola vale sul Mac, coi turni di «Ascolta» che restano (la frase si decide quando la persona lo preme, e la
  finestra della guida mostra ciò che si sentirà); e su iPhone e iPad con VoiceOver le frasi che dicono dove si è hanno una forma registrata
  per chi è già fra i comandi e per chi ha già lasciato l'elemento.
- 48 (20 dicembre): l'aspetto dell'app da austero a ricco e rifinito, accademico e serio. Tre atmosfere (Elettrico, Ambra, Acido), ognuna con
  la sua tavolozza e le sue decorazioni; pulsanti pieni come strada principale, col solo contorno a scelta; conta la visibilità delle
  forme. Nel testo dei libri nessuna decorazione e nessuna animazione, mai. VoiceOver dice e fa le stesse cose di prima. Le tre tappe sono
  nella sezione 8.
- 49 (21 dicembre): la seconda tappa. L'Ambra è la prossima atmosfera; l'Elettrico è buono come partenza, coi blu un po' più saturi e più
  vari; i temi dell'iPad arrivano anche sul Mac, con la scelta al primo avvio per chi è nuovo, e chi ha già l'app tiene quello che ha;
  niente quarta scelta «Piene, ma ferme» fra le decorazioni: chi non vuole il movimento ha «Discrete», «Nessuna» e Riduci movimento.
- 50 (21 dicembre): su iPhone e iPad «Testo grande, contrasto massimo» fa partire più grande il testo dei libri, regolabile coi tasti A e senza
  toccare chi l'ha già scelto; sul Mac il testo dei libri va a capo invece di tagliarsi. Due giri futuri.
- 51 (21 dicembre): la terza tappa dell'overhaul nella stessa notte, l'Acido in ogni tema e le schermate non ancora toccate (sul Mac
  «Modelli e officina» e «Diagnostica»); fuori l'audio della guida e l'icona.
- 52 (22 dicembre): le spiegazioni delle Impostazioni dicono con esattezza che cosa fa oggi ogni scelta e per chi è, in italiano semplice, uguali
  su iPhone, iPad e Mac dove la voce è la stessa; chi cambia una voce cambia anche la sua spiegazione. Sul Mac una scritta si sente una volta sola.
- 53 (23 dicembre): una build di sola manutenzione coi sei difetti trovati nel giro prima; il nome «ScaboPDF» sotto l'icona su iPhone e iPad;
  all'avvio si parte dalla Home fino alla fine del test esterno.
- 54 (23 dicembre): le build del giro «correzioni, residui e pulizia» vanno anche ai tester esterni; l'offerta «Lettura migliore disponibile» c'è
  anche sul Mac; la frase della guida del Mac sulle Impostazioni si rifà, con un tetto di 1.000 crediti.

## 3. Domande aperte per il maintainer

Dal 20 dicembre qui restano solo le decisioni di prodotto e ciò che costa o può fare danni (sezione 6, «Chi decide che cosa»).

- **Come vuole sentire una tabella** quando l'app ne riconosce righe e colonne (dal 27 dicembre; oggi vale LAYER2 § 7.9: annunciata, non letta cella per
  cella). Nella prova la griglia era tutta giusta in 36-39 tabelle su 45: nelle altre un valore può finire sotto il nome della colonna accanto. Proposta:
  lasciare il flusso com'è e aggiungere l'azione «Leggi la tabella», riga per riga, ogni valore col nome della sua colonna; per le tabelle che nel file
  sono solo un'immagine, la stessa azione con un avviso in testa. Serve prima del giro 6 di `BANCO_FINANZA.md` § 12.
- **Come vuole sentire il testo barrato** (dal 27 dicembre): un avviso in testa al capoverso con le parole barrate dette più basse; un avviso prima e dopo
  ogni tratto, una trentina a pagina; oppure saltarle, e allora si sente il testo in vigore. Proposta: la prima, da provare all'orecchio, col salto a
  scelta. Serve prima del giro 3.
- **Se dichiarare a VoiceOver la lingua dei capoversi interi in un'altra lingua**, sull'iPad (dal 27 dicembre; finora rimandata all'ascolto, WCAG 3.1.2).
  Proposta: sì, solo per i capoversi del testo, non per le parole né per le note. Nel banco cambierebbero voce 1.136 capoversi, quasi tutti gli articoli
  spagnoli e inglesi di v28 e v29; nei 91 degli altri volumi, guardati uno per uno, non c'è nessun brano italiano o latino scambiato, che era la ragione del
  vecchio no (`BANCO_FINANZA.md` § 5). Può entrare nel giro 1.
- Quando fare il giro della regola generale della decisione 44 nei documenti normali, con le sue foglie e col contrasto al posto della
  classe di colore (dal 9 dicembre). Il giro 3 proposto da `BANCO_FINANZA.md` § 12 è questo.
- Se accendere la cura delle legature, dopo una prova d'ascolto delle parole con «ff» e «ffi» (dal 9 dicembre).
- Se il Mac debba leggere come scansioni le pagine il cui solo testo è d'arredo (domanda della revisione del 9 dicembre).
- Se all'avvio l'app debba riaprire l'ultimo libro: fino alla fine del test esterno si parte dalla Home (decisione 53), e se ne riparla se lo
  chiedono i tester. Per quel momento: la Home è dalla build 22 (1° luglio 2026, `e4069e3`), dopo due arresti all'apertura di un documento
  pesante; pochi giorni dopo la vista di lettura è diventata quella di oggi, che costruisce solo le celle in vista (`72c3a8a`); che basti a
  togliere quegli arresti non è provato.

Le domande chiuse fino al 23 dicembre stanno nella sezione 8 («Le voci chiuse della coda e delle domande»).

## 4. La coda dei lavori

Solo ciò che è aperto, dal più importante (stato al 27 dicembre 2026). Le voci chiuse fino al 23 dicembre stanno, com'erano, nella sezione 8
(«Le voci chiuse della coda e delle domande»).

- **I giri proposti dal banco di banca e finanza** (27 dicembre; `BANCO_FINANZA.md` § 12, col guadagno e il rischio di ciascuno; sono proposte). In ordine:
  1. tabelle e figure annunciate, con le loro scritte fuori da note e titoli; la lingua del documento per voto; la cura delle sottolineature qui sotto;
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
  `app/ios/scripts/rete_vista_mac.sh <etichetta>` (verde solo con tutti i libri, vista identica, nessun esito non misurato e, dal 22
  dicembre, le letture fatte dall'app del Mac identiche al byte a quelle congelate: prima le differenze dell'estrattore si elencavano e
  basta. Dopo un cambio voluto e giudicato della catena o dell'estrattore il riferimento si rifà con `--congela-app`);
  `confronto_letture_ipad_mac.sh` resta la prova a livello di catena.
- **Le reti non dicono verde senza aver controllato (2026-11-10).** Lo schema comune `app/ios/scripts/generazioni/esiti_passi.sh`: un
  passo è verde solo se esce con 0 e le sue uscite attese ci sono; un passo escluso è «non previsto», col motivo. Prova al contrario
  incorporata: `SCABO_RETE_GUASTO=ferma:<passo>` o `togli:<passo>` deve finire rossa con quel nome. La bash di macOS è la 3.2 (una
  variabile seguita da un carattere non ASCII va fra graffe); uno script bash che sta girando non si modifica.
- **Una rete, o una prova, vale se è stata vista rossa (2026-12-22).** Chi ne scrive o ne cambia una la prova anche con un guasto voluto, in un
  albero di lavoro a parte: prima si misura che il guasto cambi davvero qualcosa, poi la corsa sul codice sano dev'essere verde e quella col
  guasto rossa nel passo giusto, per la ragione giusta. Nel giro del 22 dicembre tre reti e una ventina di prove restavano verdi col guasto
  (sezione 8). I guasti non si pubblicano mai.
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
  nemmeno con ricerche che lo attraversano: contiene collegamenti verso cartelle personali protette. Anche le **preferenze di sistema
  dell'app sono in comune**, libreria di prova compresa: il 21 dicembre 2026 una prova d'interfaccia ha lasciato larga 97 punti la finestra
  principale di chi usa l'app (rimessa com'era). Da allora con la libreria di prova la finestra principale non ricorda la sua misura; una prova
  che cambia altro di condiviso lo rimette a posto da sé, come quella delle altezze di «Modelli e officina».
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
- **Chi decide che cosa (2026-12-20; dallo stesso giorno anche nel `CLAUDE.md` del repo, «Mandatory interaction rules»).** Al maintainer
  spettano due tipi di decisioni: le **decisioni macro di prodotto**, cioè le sue scelte discrezionali su come l'app è e funziona vista da
  fuori (quali funzioni ha, come si comporta, come si presenta), e **ciò che costa o può fare danni** (crediti oltre il tetto,
  cancellazioni di dati, invii agli esterni, eccezioni alle regole, tutto ciò che peggiorerebbe quello che l'app legge già bene). Tutto il
  resto lo decide chi lavora: le scelte tecniche, di progetto e d'architettura, quelle organizzative e logistiche, quelle di dettaglio e le
  decisioni minori in genere, non solo quelle minime. Ogni decisione presa si scrive col motivo nel referto e, secondo la prassi, nei
  documenti del repo. Il modo di chiedere, quando serve, resta: in prosa, senza menu, in fondo al messaggio, con le strade e una
  raccomandazione.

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

### Giro «tutorial guidato con voce» — 14-15 dicembre 2026

Ramo `feat/tutorial-guidato-voce` da main `e7769d5`, fuso in main (`8f6a4f3`) e cancellato. **Build interne caricate da `8f6a4f3`**:
iPad **71** e Mac **8**, tutte e due VALID e ai tester interni, col loro «Cosa testare» (dettagli in `docs/RELEASE_TESTFLIGHT.md`). Il
laboratorio del giro: `giro_tutorial_20261214_e7769d5` (diario, scheda d'ascolto, misure con le fotografie, tutte le registrazioni,
registri delle reti).

- **La guida con la voce** (decisione 47, LAYER2 § 12.16; SPECS § 5.4) su iPhone, iPad e Mac: dalla Home a un documento scritto
  apposta, che passa dalla catena vera, coi passi verificati sullo stato vero dell'app. La voce non si sovrappone mai a VoiceOver (a
  turni sul Mac). Ogni frase ha il suo testo: il riquadro della guida, e sul Mac la finestra «Guida di ScaboPDF». La guida si propone
  al primo avvio, si riapre dalle Impostazioni (e dal menu Aiuto sul Mac), e alla fine l'app torna com'era salvo ciò che si sceglie di
  tenere. Voce ElevenLabs Eleven v4 «Giulia»: 127 frasi, 1.387 secondi, 9,1 MB in AAC dentro l'app, nessuna rete. Il codice: il
  pacchetto `app/ios/ScaboGuide` (il copione, fonte unica del testo; il motore a passi; la voce; gli strumenti `scaboguide-audio` e
  `scaboguide-documento`), `app/ios/ScaboApp/Guida/` e `app/macos/ScaboMac/Sources/ScaboMacLettura/Guida/`.
- **Le due correzioni del maintainer al copione**: lo scrub si nomina per intero («lo strofinamento a due dita, detto anche scrub») solo
  la prima volta, con le versioni `.prima` delle frasi che possono essere le prime a nominarlo; ogni passo dice com'è fatto lo schermo e
  dove sta ogni cosa, con le posizioni misurate sull'interfaccia vera (prove a richiesta `testMeasureLayout_*` per iPhone e iPad e
  `test_guida_misureDellaDisposizione` per il Mac, con `TEST_RUNNER_SCABO_GUIDA_MISURE=1`).
- **Difetti trovati misurando, corretti**: nel lettore il riquadro della guida saliva della propria altezza; l'interruttore delle scelte
  finali si tagliava sull'iPhone; le frasi lunghe restavano tagliate nel riquadro (ora il testo scorre, e VoiceOver ne ha la cornice
  visibile).
- **Revisioni indipendenti**: nove passate in tutto, cinque nel primo tempo e quattro nel secondo. La sesta e la settima non erano
  pulite e le loro correzioni sono state fatte; l'ottava e la nona sono pulite. I residui minori sono nella sezione 4.
- **Crediti ElevenLabs**: 33.444 nel secondo tempo, in 178 richieste (la generazione intera, le correzioni delle revisioni e le riprese
  con un altro seme dei pezzi difettosi trovati dal controllo automatico), più 2.288 dei campioni del primo tempo.
- **Reti e suite** (numeri nel diario del giro): sul codice finale `5403cf4` vista del Mac `vmtg1214` verde; confronto iPad-Mac
  `cftg1214` verde (192 descrizioni su 192 al byte); swift test del pacchetto del Mac (150 e 90 prove, 0 errori); banco delle scansioni
  identico alla build 7 e al giro di manutenzione (234 letture su 234); `validate.sh` verde (1.235 prove); prova al contrario dello
  schema dei passi rossa come atteso. Suite dell'app senza errori sull'iPad e sull'iPhone con iOS 27 e sull'iPhone con iOS 26.5;
  sull'iPad con iOS 26.5 una prova rossa su 305, la ripresa della guida dopo il riavvio, poi verde cinque volte su cinque
  (intermittente; la causa, nella prova, trovata e curata nel giro dopo). Prove d'interfaccia del Mac: le 14 eseguite (7 saltate) verdi, 9 delle quali rifatte la mattina dopo
  che nella notte la finestra di sistema dell'accesso alla rete Wi-Fi le aveva coperte. Prima delle ultime correzioni, che toccano solo
  la guida: generazioni `tg1214a` (52 volumi su 52 identici alla base `mds2`, iOS 26.5 e 27), annotazioni (52 su 52) e cure mirate
  `cmtg1214` verdi su `ef5c8d3`; parlato con la vista `patg1214b` verde su `49cd002` (192 su 192 al byte; la prima corsa, rossa, aveva
  trovato VoiceOver acceso nel simulatore, lasciato così da una suite fermata a metà).
- **Fuori perimetro, annotato**: il testo del lettore sull'iPhone aperto in orizzontale (sezione 4).
- **Domande aperte**: le domande d'orecchio e la lunghezza di una frase (sezione 3); la scheda d'ascolto è nel laboratorio e nei
  Download.

### Giro «la guida ha la precedenza su VoiceOver» — 15-16 dicembre 2026

Ramo `feat/guida-precedenza-voiceover` da main `401e6cd`, fuso in main (`719ac5e`) e cancellato. **Build interna caricata da
`719ac5e`**: iPad **72**, VALID, ai tester interni (dettagli in `docs/RELEASE_TESTFLIGHT.md`). Il Mac non cambia: resta la build 8. Il laboratorio
del giro: `giro_guida_precedenza_20261215_401e6cd` (diario, tempi misurati, registri di VoiceOver, banco delle mutazioni, registri
delle reti, scheda d'ascolto).

- **Da dove nasce**: il maintainer ha fatto la guida sull'iPad con la build 71. La guida a volte veniva tagliata da VoiceOver e ripartiva
  dopo, le frasi entravano col volume abbassato, e dopo un blocco di testo si aspettavano anche le azioni e i suggerimenti.
- **Il meccanismo** (decisione 47 in LAYER2, SPECS § 5.4; la regola intera e le misure nella testata di
  `app/ios/ScaboApp/Guida/GuideVoiceOverGate.swift`): VoiceOver dice il nome dell'elemento o l'inizio del blocco, per il tempo misurato
  sintetizzando quel testo in memoria con la voce e la velocità della persona (`GuideSpeechMeter`); poi un annuncio muto ad alta
  priorità lo zittisce, si aspetta che la sua sessione audio si chiuda, e la guida parla a volume pieno. Chi ha la parola e che cosa si
  dice, frase per frase, stanno in `GuideFloor`: una frase che intanto non vale più si salta, o lascia il posto a quella giusta. Dove una
  durata o ciò che VoiceOver dice non si sanno, si aspetta che finisca.
- **I tempi, con VoiceOver vero nel simulatore** (dal gesto giusto all'inizio della frase, iPad iOS 27; la tabella intera in
  `docs/STORICO_MISURE.md` § 17): di solito fra 2 e 5 secondi, contro 4-13 della build 71 per sentire la frase intera; nessuna frase
  tagliata, a volume abbassato o sovrapposta (nella 71: 15 tagliate e 32 abbassate su 33). Dove si ascolta il testo si aspetta tutto il testo.
- **La tastiera dopo la ripresa**: il difetto era nella prova, non nell'app. XCTest collega una tastiera virtuale per ogni tasto, e il
  sistema consegna una combinazione a chi l'ha già registrata: UIKit registra i comandi dell'app qualche millesimo dopo, e la prima
  combinazione andava a SpringBoard (registro di sistema: registrati prima, arrivata 58 volte su 58; non registrati, persa 14 su 14). La
  vista di lettura non c'entra. Cura in `ScaboAppUITests/KeyTyping.swift`: 60 giri su 60 con iOS 26.5 e 60 su 60 con iOS 27 (su `f144e77`; il
  file da allora non è cambiato). Una tastiera vera, sempre collegata, non è stata provata.
- **Nella vista di lettura** un solo tocco: l'azione «Vai alla nota» e ⌘J avvisano la guida che il cursore sta per saltare sulla nota, come
  già facevano per il salto contrario (`GuideAppEvents.callToNoteJump`).
- **Revisioni indipendenti**: sei passate, nessuna pulita. L'ultima, su `a126c9c`, non ha trovato niente di bloccante e un rilievo importante, già
  nella build 71: l'errore fatto durante una spiegazione si commentava dopo quaranta secondi. Tutti i rilievi sono stati corretti, ma le
  correzioni di quella passata (`d896515`) **non hanno avuto una revisione indipendente**: il giro si è chiuso prima, per la quota.
- **Reti e suite**, solo quelle che riguardano i file cambiati (richiesta del maintainer, per la quota), sul codice `d896515`: il parlato con la
  vista vera dell'iPad (55 libri, 192 descrizioni su 192 identiche al byte, 630.124 elementi, nessuna anomalia); la suite dell'app verde su iPad
  iOS 27 (con VoiceOver vero), iPad iOS 26.5 e iPhone iOS 26.5; il pacchetto della guida 95 prove su 95. Sull'iPhone iOS 27 la suite aveva due
  prove rosse: le prove della guida ingrandivano il testo una dopo l'altra, fino al massimo. Corretto l'azzeramento, che c'è solo nelle build di
  prova (`719ac5e`), le due classi della guida sono verdi nello stesso ordine (21 prove, 8 saltate); il resto della suite non è stato rifatto su
  `719ac5e`. **Saltate**, perché i loro file non sono cambiati: generazioni, annotazioni, cure mirate, vista del Mac, confronto iPad-Mac,
  officina e scansioni del Mac, prove d'interfaccia del Mac, `validate.sh`, prova al contrario dello schema dei passi.
- **Le frasi registrate con la regola di prima, rifatte** (16 dicembre, dopo la build 72, col testo approvato dal maintainer):
  `benvenuto.comandi` con VoiceOver su iPhone e iPad, e `imprevisto.voiceover_acceso` su iOS. Tre file, stessa voce e stesse impostazioni, 840
  crediti, controllo automatico pulito. Entrano nella prossima build; la revisione indipendente è quella di sabato 19 dicembre.
- **Domande aperte**: quelle d'orecchio sui tempi (sezione 3).

### Giro «la guida, chiusura e test esterno» — 19-20 dicembre 2026

Ramo `feat/guida-chiusura-test-esterno` da main `27d39e9`, fuso in main in avanti veloce (`93e012e`) e cancellato. **Build caricate da
`93e012e`**: iPad **73** (VALID, tester interni, e agli esterni con la revisione beta di Apple approvata) e Mac **9** (VALID, tester
interni); dettagli nella sezione 1 e in `docs/RELEASE_TESTFLIGHT.md`. Il laboratorio del giro:
`giro_guida_chiusura_20261219_27d39e9` (diario, registri, banco delle cure, audio, le quattro revisioni coi loro banchi).

- **Da dove nasce**: il maintainer ha ascoltato la build 72: va abbastanza bene, e le frasi registrate restano come sono, compresa
  `lettore.zeta.conferma`. Il giro chiude i residui della guida e porta l'app al test esterno.
- **La lettura sull'iPhone** (difetti della vista di lettura di prima della guida; campo, VoiceOver vero del simulatore, senza la guida):
  col testo alla dimensione massima «avanti» restava sul primo paragrafo più alto dello schermo (la collezione crea solo le celle che toccano
  la zona visibile, e VoiceOver non chiede di scorrere); ora, quando il cursore si posa su un elemento più alto della zona, la vista scorre a
  mostrare l'inizio dell'elemento dopo, nel verso della lettura, e «avanti» e «indietro» arrivano dappertutto. Cambiando verso proprio su un
  paragrafo alto resta il suono di bordo (sezione 4: cinque strade provate, nessuna tenuta). In orizzontale il testo usciva dal bordo destro
  (celle 59 punti oltre, testo 39) anche ruotando, non solo aprendo: le larghezze erano quelle della collezione intera, mentre la zona
  sicura dell'iPhone sta ai lati; ora la colonna è la collezione meno i margini laterali. Due prove d'interfaccia nuove, rosse sul codice di
  prima.
- **La guida su iPhone e iPad**: la revisione rimasta indietro (`d896515`, `719ac5e`, `27d39e9`) con il banco dei guasti, e i casi rari della
  precedenza su VoiceOver: l'errore passa davanti a qualunque frase già cominciata dell'istruzione che ha interrotto (anche ai contenitori
  ridetti); chi è zittito a vuoto non lo è una seconda volta; la frase della finestra riaperta resta una risposta; il motore non conta una
  spiegazione che l'ospite non ha detto. Le frasi per il posto: le istruzioni della dimensione e dell'uscita hanno una forma per chi è già
  fra i comandi (senza «passa ai comandi con lo scrub»), e le conferme di «Importa» e del salto al richiamo una per chi è già altrove. Il
  momento in cui lo scrub conta come nominato viene da una tabella misurata sull'audio. Il benvenuto dice prima «Ripeti», poi «Esci dalla
  guida» (vale coi pulsanti affiancati o impilati); le scelte finali dicono che l'interruttore sta alla destra della sua frase; le due frasi
  `.prima` spiegano il gesto. Il cursore dopo Annulla nella finestra del segnalibro torna sull'elemento di prima (era difetto dell'app: il
  chiamante lo sapeva solo con Conferma), e con VoiceOver la finestra si chiude senza animazione (l'animazione faceva dire un attimo la
  maniglia «Ridimensiona»). Nella scelta dei file la guida non zittisce mai VoiceOver.
- **La guida del Mac**: la regola (`GuideFloor`), la voce con la traccia e la cortesia passano al pacchetto ScaboGuide; il Mac le usa con
  la guida a turni (`GuideTurnConversation`), e «Ascolta» resta: con VoiceOver la frase si decide quando viene il turno, il riquadro mostra
  ciò che si sentirà premendo «Ascolta», e la frase di un traguardo passato diventa l'istruzione.
- **L'audio**: 12 frasi (7 nuove, 5 cambiate), stessa voce e stesse impostazioni, **2.526 crediti** (tetto 3.000), controllo automatico: 10
  pulite, 2 da sentire (un falso allarme noto e il nome dell'app in `fine.riepilogo.prima`). Non le ha ancora sentite nessuno: il
  maintainer le sentirà provando la guida dalla build 73.
- **La persona a caso** (27.000 guide simulate; `docs/STORICO_MISURE.md` § 18): sulla base 11 casi, sul codice finale nessuno.
- **Revisioni indipendenti**: quattro passate. Prima, NON PULITA (un rilievo importante, I1: un errore fatto mentre la guida ridice i
  contenitori non si spiegava mai; tre minori). Seconda, NON PULITA: I-A, importante ma di prima del giro (il cambio di verso sul paragrafo
  alto, sezione 4), e tre minori (m1-bis curato; m2-bis resta, sezione 4; m3-bis curato dopo la terza). Terza, sul codice `57e0ff6`,
  PULITA, con quattro note minori applicate in `123fde3` (le attese previste rigorose dove si può, la diagnosi dei tre semi, le prove della
  guida a turni del Mac, il riquadro del Mac). Quarta, sulla sola differenza `57e0ff6..123fde3`: **PULITA**, con cinque note. Le sue
  quattro scene del riquadro del Mac (tenuto come lo tiene l'ospite, e confrontato con la voce) sono fra le prove del pacchetto
  (`GuideTurnCaptionTests`): prendono i guasti che sopravvivevano (il riquadro «come se si chiedesse» anche dentro il turno, nel collegamento
  e nel motore; la copia senza la richiesta; il turno non annotato nella regola). Tre frasi di queste note corrette; i due punti difensivi
  di X03 restano senza una prova; la domanda su «Ascolta», decisa il 20 dicembre, è nella sezione 4. Quattro passate, nel tetto di
  cinque.
- **Una prova rossa nella suite e verde da sola**: sull'iPad iOS 27 la prova delle risorse visive cadeva dopo quella del testo in orizzontale
  (un rilievo dell'audit sulla didascalia della tabella), perché il seme nuovo dei paragrafi lunghi lasciava il testo al massimo ai test
  dopo. Da sola passa, dopo quella cade, con la cura (ogni seme riparte dalla dimensione del testo di partenza, come già la granularità)
  passano tutte e tre (`a987126`). Il codice delle build di prova soltanto.
- **Reti e suite sul codice finale** (`09b3260`), tutte verdi, dalle 19:44 del 19 all'1 del 20 dicembre (la coda ha aspettato il
  caricatore e, due volte, il processore libero): generazioni (52 letture su 52 identiche sulle due generazioni, identità al byte 104 su
  104 per generazione, risorse visive identiche), annotazioni (52 su 52, nessuna riga rossa), cure mirate, parlato con la vista vera
  dell'iPad (192 descrizioni su 192 identiche al byte, 630.124 elementi, nessuna anomalia), vista del Mac, confronto iPad-Mac (192 su 192
  al byte), officina e banco delle scansioni (identità con la build 8 e con la 7: 234 letture su 234), pacchetto del Mac (150 prove) e
  della guida (111); suite dell'app sui quattro simulatori senza errori (iPad iOS 27: 409 passate; iPhone iOS 27: 407; iPad iOS 26.5:
  392; iPhone iOS 26.5: 390; con iOS 27 c'è la guida con VoiceOver vero); prove d'interfaccia del Mac (21, 7 saltate, nessun errore);
  `validate.sh` tutto verde (1248 test, nessun errore); la prova al contrario dello schema dei passi rossa, come deve (il guasto finto è
  visto). Le reti su `123fde3` e su `57e0ff6`, superate, restano come dati nel laboratorio.
- **Build e test esterno** (20 dicembre, dalle 00:58 alle 01:19; campo): iPad 73 caricata alle 01:02, VALID ai tester interni; aggiunta
  al gruppo esterno «ScaboPDF Prova esterna» con le note per la revisione riscritte (prima iPad e iPhone, poi Mac) e mandata alla
  revisione beta di Apple, approvata subito (BETA_APPROVED alle 01:18). Mac 9 caricata alle 01:09, VALID ai tester interni; ogni
  caricamento ha verificato che l'ultima build dell'altra piattaforma non cambiasse. Il «Cosa testare» degli esterni dice in italiano
  semplice che cos'è la guida con la voce e come si riapre dalle Impostazioni, con due limiti noti; la riga superata sulle due frasi
  registrate con la regola della 71 non c'è più.
- **Domande**: I-A e «Ascolta» sul Mac, decise il 20 dicembre (sezione 4).

### Manutenzione — 20 dicembre 2026

Ramo `manutenzione/residui-20261220` da main `35fced7` (dopo la chiusura del giro della guida), fuso in main in avanti veloce e
cancellato; le correzioni nate dalle revisioni durante la coda delle reti sono state fatte su un ramo a parte e portate nel ramo con
cherry-pick (solo prove e commenti). Manutenzione: niente funzioni nuove, e
niente di ciò che l'app legge cambia. Nessuna build: le modifiche entrano nella 74 dell'iPad e nella 10 del Mac. Il laboratorio:
`giro_manutenzione_20261220_35fced7` (diario, registri, prove, misure del disco, revisioni, referto).

- **I residui della decisione 42**, con le risposte approvate dal maintainer: i sei file di `docs/analysis/` col nome d'autore nel nome
  portano ora il nome del loro plugin (`ANALYSIS_MANUALE_GIAPPICHELLI`, `ANALYSIS_MANUALE_BIC`, `ANALYSIS_MANUALE_UTET_WOLTERSKLUWER`,
  `ANALYSIS_MANUALE_ZANICHELLI_GIURIDICA`, `ANALYSIS_COMPENDIO_UTET`, `ANALYSIS_MANUALE_GIUFFRE_DIRETTO`), coi riferimenti nelle docstring
  dei plugin e nei documenti; nell'archivio le forme brevi che nominano un volume sono sigle, guardate una per una; i soprannomi dei
  campioni DeJure v07-v10 sono sigle; «dei nomi d'autore fuori dai 52 volumi si tolgono anche quelli che identificano un volume che
  abbiamo usato; restano solo i nomi che non sono volumi» (parole del maintainer): tolti gli autori delle voci EdD e dei campioni DeJure;
  restano per esempio i manualisti citati per confronto e gli esempi illustrativi di LAYER2. **La corsa di controllo delle baseline della pipeline**: 11 su 11 identiche (P-014 v19 e v24;
  P-018 v17, v19, v24; P-019 v26, v19, v24, v30; P-021 v24, v30); 14 saltate perché le loro fixture private (DeJure NS e DT, EdD,
  codici) non sono su questo Mac. Le baseline non registrano l'impronta della fixture, quindi un volume del banco preso al suo posto
  non darebbe una prova certa. Pipeline: `ruff`, `ruff format`, `mypy --strict` e `pytest tests/unit` verdi.
- **Il rilievo di contrasto della finestra «Modelli e officina»**: l'ipotesi del 12 dicembre (testo tagliato dal bordo della zona che
  scorre) è smentita dalla fotografia: la scritta era tutta in vista, bianca su grigio scuro a 16,29:1. **La causa, misurata**: il
  puntatore del mouse, che su questo Mac è grande. L'audit misura ciò che lo schermo mostra, puntatore compreso (la fotografia d'un
  elemento invece non lo mostra: per questo era pulita). Col punto del puntatore dieci punti sopra la descrizione d'una voce, a metà
  larghezza, l'audit segnala quella descrizione con la stessa cornice del 12 dicembre, 3 volte su 3; negli altri punti provati, mai. Nella
  registrazione del 12 il puntatore stava sopra la scritta; un rilievo uguale del 20, a finestra ferma, è venuto dopo uno scorrimento
  della prova, che porta il puntatore al centro dell'area. (Un'ipotesi intermedia, la finestra che compare mentre l'audit misura, è
  smentita.) La cura sta nelle prove: prima di ogni audit il puntatore va fuori da tutte le finestre dell'app, lontano dai bordi e con
  un ripiego, anche dopo ogni scorrimento, e la
  finestra deve stare ferma (precauzione); il controllo resta. I controlli sono ora comuni alle due classi di prove d'interfaccia del Mac
  (prima la copia della Home e della lettura era rimasta indietro). Una prova sorella
  (`test_auditAccessibilita_pannello_altezzeDiverseERiaperture`: quattro altezze della finestra, verificate, due riaperture ciascuna) ha
  trovato tre difetti delle prove stesse, corretti: un elemento scorso tutto fuori dalla sua area era dato in vista; la verifica «nessun
  elemento senza misura» confrontava frasi ed etichette che cambiano o si ripetono (ora ogni elemento tagliato si porta in vista e si
  rimisura da solo); lo scorrimento per portarlo in vista tornava al punto di partenza. Limite che resta: gli elementi fuori dalla
  finestra l'audit non li vede, quindi non si rimisurano.
- **I tre `contentEdgeInsets`**: i pulsanti delle etichette, delle parole della sottolineatura e della barra della vista divisa sono
  rifatti con `UIButton.Configuration` (`UIButton+ScaboConfiguration.swift`), con l'aspetto di prima: fotografie prima e dopo in chiaro e
  in scuro, a testo normale e molto grande, misure identiche 16 su 16 e la stessa tabella dell'accessibilità (etichette, tratti,
  cornici); restano differenze di mezzo punto nella posizione del testo e di smussatura (nella barra, fra 192 e 240 pixel diversi al più
  di un livello su 255), un pulsante già schiacciato a testo molto grande mostra «S…» invece di «…», e premendo un'etichetta il titolo si
  attenua un attimo (prima no). La prima revisione chiedeva di far decidere queste differenze al maintainer, perché il brief voleva lo
  stesso aspetto: decise il 20 dicembre (sezione 4). Nel codice dell'app dell'iPad e dei suoi pacchetti non resta nessun avviso del
  compilatore (campo, compilazione della suite); ne restano 28, di prima, nelle sole prove (sezione 4): il brief voleva l'iPad senza
  avvisi, e per le prove il requisito non è soddisfatto.
- **Revisioni indipendenti**: tre passate sul codice (il tetto) e due sui documenti, **nessuna pulita**: il tetto è arrivato con rilievi
  minori ancora nuovi nel codice. Nessun rilievo importante resta aperto nel codice.
  Curati: la copia vecchia dei controlli nelle prove della Home e della lettura (ora comuni), il punto del parcheggio che guardava solo la
  finestra in primo piano (ora tutte le finestre dell'app, lontano dai bordi, con un ripiego), il ricontrollo del puntatore prima
  dell'audit, la prova a più altezze che mette apposta il puntatore nel punto che fa scattare il rilievo e verifica che il parcheggio lo
  tolga, le verifiche di ciò che VoiceOver leggerà nei pulsanti, la prova del testo cambiato a finestra aperta (ogni pulsante deve
  crescere). Nei documenti, le due passate hanno trovato residui della decisione 42 sfuggiti alla prima ricerca (fascicoli, titoli di
  v11, v14, v16, v21, v26, v37 e v03 nei documenti, nei commenti dell'app e nella pipeline), tutti curati; i tre importanti nuovi
  dell'ultima passata non sono più stati rivisti (il tetto). Residui minori e domande, decise il 20 dicembre, nella sezione 4.
- **Reti sul codice dell'app finale** (`4e01e68`; dopo, solo commenti e prove, rifatte sul codice finale): generazioni (52 letture su 52
  identiche su iOS 26.5 e 27, identità al byte 104 su 104 per generazione, risorse visive 52 su 52), annotazioni (52 su 52, nessuna riga
  rossa), cure mirate, parlato con la vista vera dell'iPad (192 su 192 al byte, 630.124 elementi), vista del Mac, confronto iPad-Mac (192
  flussi, 628.256 elementi, nessuna anomalia), officina e banco delle scansioni (234 letture su 234 identiche alle build 8 e 7), pacchetto
  del Mac (150 prove) e della guida (111), suite dell'app sui quattro simulatori (iPad e iPhone, iOS 27 e 26.5: 360 prove unitarie
  ciascuna, 19 saltate, nessun errore, e le prove d'interfaccia), prove d'interfaccia del Mac (23, 8 saltate, nessun errore): verdi.
  `validate.sh` (1248 prove, nessun errore); la prova al contrario dello schema dei passi rossa, come deve. Dopo la coda, sul codice
  finale (`7aec621`, con le prove e i commenti venuti dalle revisioni): le prove d'interfaccia del Mac rifatte con l'app ricompilata (23,
  8 saltate, nessun errore; 42 audit su 42 col puntatore fuori dalle finestre); le prove dei
  pulsanti sull'iPad (8 su 8); la prova al contrario del cambio di dimensione del testo: col gestore spento i pulsanti seguono lo stesso il
  testo (l'aggiornamento automatico della configurazione basta, il gestore è una seconda difesa), col gestore e l'aggiornamento spenti la
  prova è rossa (24 errori: nessun pulsante cresce). Prima, durante le suite, dal ramo delle correzioni con le stesse prove: la serie
  lunga delle due prove di contrasto, cinque giri a quattro altezze con le riaperture: 10 corse su 10 verdi, 165 audit, 95 elementi
  rimisurati.
- **Il disco** (campo, con lo strumento di capacità del giro della mappa del disco): spazio disponibile vero 163,07 GB all'inizio
  (01:25), 146,28 GB dopo le reti (le loro uscite restano), **159,13 GB dopo la pulizia: 12,85 GB liberati**, togliendo solo
  compilazioni intermedie dei giri di ScaboPDF fuori dai laboratori (17 cartelle di compilazione nello scratchpad della sessione e la
  DerivedData di ScaboPDF). Alla fine 159,43 GB, 3,64 GB meno dell'inizio: circa 2 GB sono il laboratorio della manutenzione con le
  uscite delle reti, il resto non è attribuito. Restano gli archivi delle build, i dati di misura, i laboratori, e ciò che è di altri
  progetti o condiviso (gli altri scratchpad non riconoscibili come di ScaboPDF, i simulatori coi nomi generici, le cache comuni di Xcode).
  Nessun simulatore tolto: quelli creati dai giri e non usati dalle reti non si riconoscono, e i quattro delle reti restano. Nei
  laboratori niente è stato tolto: in `INDICE_LABORATORI.md` le proposte di pulizia hanno le dimensioni di oggi (40,2 GB senza il kit
  dell'arbitro, 74,5 col kit; fra queste 12,8 GB di cartelle di compilazione nei laboratori che le reti non usano).
- **L'ordine dei documenti**: CARRYOVER 3.4, INDICE, README (era fermo al 12 dicembre: build 70 e 7), LAYER2 (la decisione 42 con le
  risposte), l'indice dei laboratori; RELEASE_TESTFLIGHT già vero dopo il giro della guida.

### Decisioni — 20 dicembre 2026

Dopo la manutenzione il maintainer ha affidato a chi lavora le nove domande dei due giri, decise come raccomandato (quella sulle dodici
frasi non serve: proverà la guida dalla build 73), e ha dato la regola «Chi decide che cosa» (sezione 6). Le decisioni stanno nella
sezione 4 e, col motivo, in fondo ai due referti (`giro_guida_chiusura_20261219_27d39e9/REFERTO.md`,
`giro_manutenzione_20261220_35fced7/REFERTO.md`). Il referto della manutenzione e il suo blocco qui sopra sono stati completati dove
dicevano meno del diario e delle revisioni: nessuna passata pulita, l'attenuazione fra le differenze dei pulsanti, gli avvisi rimasti
nelle prove, il bilancio del disco, il bordo delle etichette spente. Nessun codice cambiato e nessun lavoro nuovo avviato.

### Giro «overhaul grafico, prima tappa: l'atmosfera Elettrico» — 20-21 dicembre 2026

Ramo `feat/overhaul-elettrico` da main `df73100` (decisione 48 in LAYER2 § 12.16; SPECS § A riscritto; la tecnica in
`DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` § 9). Laboratorio: `giro_overhaul_20261220_df73100` (diario con le decisioni e i motivi, revisioni,
fotografie prima e dopo con un indice, video, misure, referto).

- **Che cosa c'è.** L'atmosfera Elettrico in ogni tema di iPhone, iPad e Mac: cinque tavolozze (notte, nero, bruma, crema, calma), una per
  famiglia di sfondo. La schermata iniziale decorata, con una luce lentissima al livello pieno. Pulsanti pieni o col solo contorno in tutta
  l'app di iPhone e iPad, barra della lettura e comandi in cima alle finestre compresi; sul Mac nella finestra principale, nelle Impostazioni
  e nella guida. Tre voci nuove nelle Impostazioni: «Decorazioni», «Pulsanti», «Luminosità del testo». I colori dei libri nella tavolozza;
  nel testo nessuna decorazione e nessun movimento. Entra anche la manutenzione del 20 dicembre.
- **Il codice nuovo.** `ScaboCore/Atmosphere.swift` (tavolozze, assi, ricetta dei pulsanti), il pacchetto `app/ios/ScaboAtmosphere` (la
  scena a seme fisso, la resa, il respiro), `app/ios/ScaboApp/Aspetto/`, `ScaboChain/Library/AppearanceWording.swift` (le parole delle voci),
  `ScaboMacLettura/Aspetto/AspettoMac.swift`. Tolti `Tokens.swift`, `ThemeResolution.swift` e la chiave `themeSelection`, mai usati dall'app.
- **Due spostamenti dichiarati** nella schermata iniziale di iPhone e iPad: otto punti in più sopra «Workspaces» con le decorazioni accese;
  «Nuovo workspace» sotto il titolo dove di fianco non ci sta. La barra del lettore sta sulle stesse righe di prima (1.080 combinazioni di
  larghezza, dimensione del testo e scena).
- **Prestazioni** (STORICO_MISURE § 19): apertura e scorrimento dei libri come prima; la memoria della prima apertura di un documento di
  30.000 elementi scende da circa 360 MB a meno di 50, perché la misura delle altezze ora lascia andare gli oggetti temporanei elemento per
  elemento (l'aspetto nuovo ne aggiungeva 18 MB: cercando quelli si sono trovati gli altri); le altezze sono identiche, elemento per elemento. La schermata iniziale ferma non usa il processore
  dell'app. Nessun lampo (WCAG 2.3.1), misurato sui video.
- **Sul Mac del maintainer** sono accesi Aumenta contrasto e Riduci trasparenza (campo, 20 dicembre): lì l'app ha il fondo nero, i pulsanti in
  tinta unita col bordo e le decorazioni senza aloni. È il comportamento voluto.
- **La guida con la voce**: una frase sola è rimasta indietro, `lettore.impostazioni` nella variante del Mac, che elenca la finestra delle
  Impostazioni dall'alto e salta «Aspetto». Da riregistrare nel prossimo giro che tocca l'audio.
- **Revisioni**: cinque passate indipendenti (il tetto), nessuna pulita; la gravità è scesa a ogni passata, fino a un solo rilievo minore
  nella quinta, curato con una prova e non più rivisto. I referti sono nel laboratorio, `revisioni/`.
- **Reti sul codice finale** (`66665d4`, notte del 20-21 dicembre, col via libera del maintainer alle 21:55): parlato con la vista vera
  dell'iPad 192 su 192 al byte (630.124 elementi); vista del Mac verde (le 36 differenze dell'estrattore sono le stesse della rete del 20
  dicembre, numero per numero); confronto iPad-Mac 192 su 192 (628.256 elementi); pacchetti ScaboCore 1171, ScaboAtmosphere 15, ScaboChain 38,
  ScaboGuide 111, Mac 104 + 150, senza errori; suite dell'app sui quattro simulatori: iPad 27 432 passate e una rossa, iPhone 27 431, iPad 26.5
  416, iPhone 26.5 414, le altre senza errori. La rossa (`KeyboardUITests.testReader_textSizeKeys_workOnTheSimulatorLayout`: Comando + e
  Comando − non arrivati al lettore) è passata sugli altri tre simulatori e tre volte su tre rifatta sull'iPad 27, da sola e con la sua classe:
  intermittenza dell'ambiente (dedotto). Le reti della catena (generazioni, annotazioni, cure mirate, banco delle scansioni) non sono girate:
  il giro non tocca la catena né le letture.
- **Le prove d'interfaccia del Mac e la barra del titolo** (notte del 21 dicembre). Sul codice `66665d4` quattro rosse, nessuna dell'app: tre
  erano l'audit del contrasto di macOS, ingannato dalla grana di un'unità che la fotografia dello schermo di questo Mac ha sui fondi scuri
  nuovi (le fotografie degli elementi misurano 21:1 e 18,9:1; l'app di prima passa, l'app nuova coi colori di sistema passa); la quarta una
  prova nuova scritta male. Da allora, quando l'audit di sistema dice «Contrast failed» su un elemento in vista, la prova rimisura sulla
  fotografia dell'elemento e accetta solo da 4,5:1, col numero nel registro (`AuditContrasto.misura` in `UITests/ScaboMacUITests.swift`).
  Confrontando gli alberi d'accessibilità prima e dopo è venuta fuori una perdita vera: la **barra del titolo trasparente** di Home e lettura
  toglieva dal menu «Finestra» le sei voci dei pannelli del sistema («Unisci tutte le finestre», «Mostra la barra dei pannelli»…). La barra
  è tornata quella di sistema (commit `e0e2c13`) e una prova controlla le voci. Sulla barra di sistema scura i pulsanti pieni misurano 10,5:1
  e il loro bordo 16,7:1 (campo, con Aumenta contrasto). Nell'albero della Home resta una differenza di forma: i pulsanti della barra danno il
  nome come descrizione invece che come titolo; VoiceOver li dice uguale (dedotto, da ascoltare in TestFlight). [Chiusa nella seconda
  tappa: dalla build 11 si presentano com'erano prima dell'overhaul.]
- **Reti sul codice finale del Mac** (`e0e2c13`; il commit pubblicato `7cea393` cambia solo una riga di commento in una prova): prove
  d'interfaccia del Mac 25, 9 saltate (7 a richiesta, 2 perché la navigazione da tastiera di sistema è spenta), zero rosse; pacchetti
  ScaboCore 1171, ScaboAtmosphere 15, ScaboChain 38, ScaboGuide 111, Mac 104 + 150, zero errori; vista del Mac verde, con le 36
  differenze dell'estrattore identiche riga per riga. Il codice di iPhone e iPad non è cambiato da `66665d4`: per loro valgono le reti sopra.
- **Build** (main `248bc27`, 21 dicembre, solo tester interni; `docs/RELEASE_TESTFLIGHT.md`): **iPad 74** caricata alle 03:03, VALID alle
  03:06, «Cosa testare» impostato, ultima del Mac invariata (9); **Mac 10** caricata alle 03:12, VALID alle 03:15, «Cosa testare» identico
  al file, ultima dell'iPad invariata (74). Agli esterni niente.

### Giro «overhaul grafico, seconda tappa: l'atmosfera Ambra e i temi sul Mac» — 21-22 dicembre 2026

Ramo `feat/overhaul-ambra` da main `3382c4b` (decisione 49 in LAYER2 § 12.16; SPECS § A; la tecnica in
`DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` §§ 9.6 e 9.7). Laboratorio: `giro_ambra_20261221_3382c4b` (diario, revisioni, fotografie con un indice,
video, misure, referto).

- **Che cosa c'è.** L'atmosfera **Ambra** in ogni tema di iPhone, iPad e Mac: blu profondi, oro e arancio; nella schermata iniziale nastri a righe
  che si intrecciano, un'elica a sinistra, veli come un'aurora, reticoli. La voce **«Atmosfera»** subito dopo il tema; l'Elettrico resta di serie,
  e cambiare tema non cambia l'atmosfera. L'**Elettrico** ha due scale di blu, più sature; il testo dei libri non cambia un colore. I **temi
  dell'iPad sul Mac**, con la voce nelle Impostazioni e la scelta al primo avvio solo per chi è nuovo.
- **Curato lungo la strada**: nelle Impostazioni del Mac i nomi delle scelte dell'aspetto si sentivano due volte (dalla prima tappa). Cambiando tema a
  finestra aperta la barra del Mac tagliava la scritta di «Importa un documento» (nato e curato in questo giro).
- **I due punti aperti della prima tappa.** La schermata iniziale del Mac si ferma sotto un foglio, accanto a un libro e con le Impostazioni davanti, e
  poi riprende (campo: i gesti delle prove d'interfaccia contro il diario dell'app). I due pulsanti in cima danno di nuovo il nome come titolo,
  identici a prima dell'overhaul (campo, da fuori); che suonino uguali con VoiceOver resta da confermare a orecchio.
- **Misure** (STORICO_MISURE § 20): apertura, scorrimento, memoria e altezze dei libri come prima; schermata iniziale ferma senza processore dell'app;
  zero lampi in cinque video. Contrasti dell'Ambra nel caso peggiore: testo 7,2, testo secondario 5,8, scritta sul tasto 4,5, bordo dei comandi 3,9.
- **Revisioni**: cinque passate (il tetto): 0 bloccanti in tutte; importanti 8, 2, 1, 0, 0; minori 24, 13, 6, 3, 1. Il minore della quinta, misurato, non
  si avvera. La cura della scritta tagliata (`47f9b23`) è venuta dopo e nessun revisore l'ha vista: la reggono due prove, una rossa prima e verde dopo.
- **Reti** (sul codice `47f9b23`, l'ultimo che cambia l'app; dopo cambiano solo una prova e i documenti): parlato con la vista 192 su 192 al byte
  (630.124 elementi), vista del Mac verde (differenze identiche alla prima tappa), confronto iPad-Mac 192 su 192 (628.256); pacchetti ScaboCore
  1176, ScaboAtmosphere 20, ScaboChain 42, ScaboGuide 111, Mac 122 + 150, zero errori; prove d'interfaccia del Mac 33, zero rosse. Suite dell'app:
  iPhone 26.5 416 passate, iPad 26.5 418, zero rosse; iPad 27 434 e iPhone 27 432, una rossa, la stessa: `AtmosphereUITests`, che riapriva l'app
  senza argomenti di prova e trovava la proposta di riprendere una guida lasciata a metà dalle prove della guida. Curata nella prova (`f7b41be`,
  `-uiTestSenzaSeme`); con la guida ancora a metà nei simulatori, la prova vecchia torna rossa sui due «27» e la classe nuova è verde sui
  quattro simulatori (5 prove su 5). Saltate le reti della catena e delle letture, che il giro non tocca.
- **Build** (main `6942453`, solo tester interni; `docs/RELEASE_TESTFLIGHT.md`): **iPad 75** caricata alle 23:51 del 21 dicembre, data ai
  tester interni alle 23:54 col «Cosa testare» del file, VALID, ultima del Mac invariata (10); **Mac 11** validata alle 23:56, caricata alle
  23:59, data ai tester interni alle 00:03 del 22, VALID, «Cosa testare» identico al file, ultima dell'iPad invariata (75). Agli esterni
  niente.

### Giro «overhaul grafico, terza tappa: l'Acido e le altre schermate» — 22 dicembre 2026

Ramo `feat/overhaul-acido` da main `6f284e4`, nella stessa notte della seconda tappa (decisione 51 in LAYER2 § 12.16; SPECS § A; la tecnica in
`DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` § 9.8). Laboratorio: `giro_acido_20261222_6f284e4` (diario, revisioni, fotografie prima e dopo, video,
misure, referto).

- **Che cosa c'è.** L'atmosfera **Acido** in ogni tema di iPhone, iPad e Mac: verde petrolio, giada, verde acqua, verde acido e lime; lame lucide
  a mezzaluna col riflesso che passa dall'una all'altra, una lama lunga che le attraversa, fasci di fili, raggi di sbieco, un fumo, archi agli
  angoli in basso, pochi segni (la luna e il segno dell'acqua). La voce «Atmosfera» ha tre scelte. Le **altre schermate** dell'iPhone e
  dell'iPad (Tag, workspace e cartelle, Ricerca, Impostazioni, segnalibri per tag, primo avvio) hanno un fondo sobrio, al più discreto e
  fermo; le finestre sopra il libro no. Sul Mac la **Diagnostica** è vestita con la tavolozza e i pulsanti dell'app, **«Modelli e officina»**
  ha i fondi della tavolozza.
- **Misure** (STORICO_MISURE § 21): schermata iniziale ferma senza processore dell'app, memoria come prima; zero lampi in quattro video
  dell'Acido; disegno pieno 19,6 MB, discreto 0,6 MB; il testo sotto aloni e veli dell'Acido almeno 5,70 a 1.
- **Revisioni**: cinque passate, il massimo, nessun bloccante; importanti 6, 2, 1, 0, 0; tutto curato, salvo la frase di «Decorazioni»
  (sezione 3). Le cure della quinta, tutte sulla barra del titolo grande del primo avvio, non hanno avuto una revisione: le provano
  `AtmosphereAppTests` e le reti. Il fondo sobrio sotto un titolo grande misura la barra solo con la lista in cima e, mentre la lista si tira
  giù, nasconde con una maschera la parte del disegno sopra il titolo spostato. Una tirata fatta da programma, all'impaginazione, UIKit la
  trasforma nella barra aperta con la lista in cima: le prove guardano il momento della tirata. Con la navigazione da tastiera spenta nessuna
  prova percorre il giro di Tab della Diagnostica; `PulsanteScabo` non cambia il modo di prendere il fuoco.
- **Reti** sul codice finale `169ef21` (laboratorio, `registri/reti_169ef21_1/`), tutte verdi: parlato con la vista vera dell'iPad (192
  descrizioni su 192 identiche al byte, 630.124 elementi), vista del Mac (identica; le 36 differenze dell'estrattore sono le stesse della
  seconda tappa), confronto iPad-Mac; prove d'interfaccia del Mac 35 (12 saltate: 10 a richiesta e 2 perché la navigazione da tastiera di
  sistema è spenta), attributi dei pulsanti, decorazioni col diario; i cinque pacchetti (ScaboCore 1176, ScaboAtmosphere 22, catena 43,
  guida 111, Mac 123 + 151); la suite dell'app su iPad 27 (438), iPad
  26.5 (421), iPhone 27 (436), iPhone 26.5 (419), nessuna rossa. Saltate le reti della catena (generazioni, annotazioni, cure mirate, banco
  delle scansioni, guasto di prova): il giro tocca solo l'aspetto.
- **Build** (main `83d6ab0`, solo tester interni; `docs/RELEASE_TESTFLIGHT.md`): **iPad 76** caricata alle 05:02 del 22 dicembre, data ai
  tester interni alle 05:05 col «Cosa testare» del file, VALID, ultima del Mac invariata (11); **Mac 12** validata alle 05:07, caricata alle
  05:10, data ai tester interni alle 05:13, VALID, «Cosa testare» identico al file, ultima dell'iPad invariata (76). Agli esterni niente.

### Giro «verifiche e rifiniture» — 22-23 dicembre 2026

Ramo `giro/verifiche-e-rifiniture` da main `2478644`, fuso in main (`97c6e6a`) in avanti veloce e cancellato. Un giro di consolidamento, senza
funzioni nuove (decisione 52 in LAYER2 § 12.16).
Laboratorio: `giro_verifiche_20261222_2478644` (brief, diario, revisioni, guasti, mappa del disco, referto).

- **Le spiegazioni delle Impostazioni** riscritte una per una contro il codice, su iPhone, iPad e Mac: che cosa fa la scelta e per chi è. **Le
  scritte mute del Mac**, ascoltate con VoiceOver vero mosso dalle prove: si sentiva due volte solo la domanda della schermata delle scansioni,
  curata; la riga del libro e le descrizioni dei lettori si sentivano già una volta sola.
- **Difetti veri curati**, tutti per chi non usa VoiceOver, salvo dove detto. *Il punto di lettura e il numero di pagina scorrendo col dito*
  (`4eedfb1`): il numero in alto restava indietro e il libro si riapriva all'inizio, perché UIKit tiene fra le celle visibili anche quelle già
  uscite dallo schermo. *Girando lo schermo e tornando nell'app* (`9de153a`) si resta sullo stesso passo. *Lo split* (`8384b4a`) apre le due metà
  al loro punto. *La ricerca nella libreria* (`2ee48a4`, anche con VoiceOver): una ricerca fatta in silenzio cancellava l'annuncio di quella
  chiesta. *La guida di lettura* (`147cc60`) attenuava tutto quando non c'era un elemento in lettura. *«Modelli e officina»* (`e980c9e`) non
  lascia più la sua misura con la libreria di prova. **Con VoiceOver restano quattro difetti, misurati e con la cura provata** (sezioni 3 e 4).
- **La regola della posizione, per chi tocca la lettura** (`da463c7`; dal giro dopo sta in LAYER2 § 2.5, che è il testo che vale). Senza
  VoiceOver il punto è ciò che si vede, con VoiceOver il suo cursore. Da qui le altre cure, venute dalla revisione indipendente: «Annulla»
  dopo «Cerca nel libro» e Comando G partono da ciò che si vede; un salto sposta anche il numero di pagina e il punto salvato; «Testo più
  grande» e i margini tengono il passo; due libri collegati seguono anche il dito; spento VoiceOver, due libri aperti mostrano ciascuno il suo
  punto (`084e13d`: quando VoiceOver scorre da sé per arrivare a un elemento, non conta come una scorsa di chi legge); la guida di lettura
  resta accesa girando lo schermo. Le celle che la collezione prepara prima che si vedano si rifanno quando compaiono (`cellVersion`): su iPad restavano attenuate, o senza il numero del risultato. Se VoiceOver è acceso
  lo dice un punto solo (`VoiceOver.isRunning`), e le prove d'unità possono dichiararlo (`assumeVoiceOverIsOn()`): prima quelle «con VoiceOver»
  giravano con VoiceOver spento. Chi cambia queste regole guarda tutti i chiamanti di `goToElement` e di `currentReadingElementIndex`.
- **Parola per parola con VoiceOver** (simulatori iPhone e iPad, iOS 27; build 76 e codice nuovo): 55 passi col tema «Calma» e 35 dopo una
  ricerca, le stesse frasi e gli stessi valori. Una differenza si vede soltanto: sull'iPhone in orizzontale, Spazio e Maiuscole Spazio non spostano
  più il testo di lato.
- **«Ascolta» sul Mac** (`2d9e7c1`): tutto il turno conta come chiesto. Su 8.000 guide simulate del Mac le frasi chieste e saltate passano da 1.113
  a zero; su iPhone e iPad 27.000 guide identiche. **La spiegazione di troppo** (`afe830c`): al più due volte nel passo, nello scrub e nel
  segnalibro; il motore avverte la regola di ogni errore fatto passato il riposo, e la regola conta le spiegazioni dette, non quelle in coda (la
  memoria indicata il 19 dicembre ne toglieva 40 dovute su 6.000 guide piene di errori). La scena con l'errore previsto è una prova normale.
- **Le reti e le prove, verificate con guasti voluti** (patch nel laboratorio, mai pubblicate). Ogni rete è stata vista rossa. *Deboli e
  rinforzate*: la vista del Mac, che elencava le letture diverse dell'app senza accendersi (`785cc9a`); le annotazioni, verdi con un'ancora sul
  passo gemello sbagliato (`8ed6a9a`); le generazioni, che confrontano due letture fra loro e non vedono un difetto che sta anche nella linea di
  base: il passo nuovo, *il letto contro l'estratto* (`b3b8be9`), controlla che tutto il testo estratto, salvo ciò che l'app salta per scelta, si legga
  una volta sola, e ha trovato quattro note che non si leggono mai (sezione 4); una ventina di prove dell'app, dei pacchetti e del Mac (elenco nel
  referto). Tre errori di metodo da non rifare: un guasto che non cambia niente fa sembrare debole una rete buona, quindi l'effetto si misura prima;
  le finestre delle prove nate fuori dalla scena dell'app nascondevano due dei difetti qui sopra (`TestWindows.swift`, `2171743`); un salto può
  nascondere un difetto (ora chi dichiara i prerequisiti, con `SCABO_FINESTRE_VERE=1`, vuole prove rosse al posto dei salti, e il salto dice che cosa
  è mancato). `validate.sh` lancia i cinque pacchetti e l'app, e un passo senza prove è rosso. *Due prove del Mac mai girate*. Quella della schermata
  iniziale con finestre vere non leggeva gli eventi con cui macOS avvisa il processo che sta davanti (`4488157`); e macOS lascia sempre dietro le prove
  lanciate staccate dal Terminale: lì, unica eccezione alla regola qui sopra, si salta e dice il motivo (`1a50d6a`). Per farla verificare si lancia da
  un Terminale che sta davanti. Ciò che VoiceOver trova in «Modelli e officina» si guardava solo dentro il processo delle prove, dove l'albero
  d'accessibilità non c'è: ora lo legge una prova d'interfaccia, dall'app vera (`398e7c3`).
- **Comando + e Comando − che ogni tanto cadevano**: sull'iPad con iOS 27 il sistema interpreta ogni battuta ora con la disposizione italiana, ora
  con l'americana, e il tasto premuto dalla prova diventa un altro carattere. Le prove riconoscono il carattere arrivato e contano le battute
  (60 volte su 60). Il difetto era dell'ambiente di prova, non dell'app.
- **Gli avvisi del compilatore** nelle prove dell'iPad: zero. Le quattro note del compilatore C venivano dall'ambiente del Python di sistema
  (`SDKROOT`, `CPATH`, `LIBRARY_PATH`), che le code passavano alla costruzione per il simulatore: gli script delle reti le tolgono.
- **La revisione fresca dell'overhaul** (tutto l'arco, 36 commit): nessun rilievo importante, cinque minori curati (`66c5e03`). Il fondo sobrio
  arriva alle quattro schermate che ne erano rimaste senza (Tastiera, impostazioni della ricerca, libri da rielaborare, letture arrivate dal Mac);
  nella barra d'avanzamento si vede dove finisce il tratto fatto; la scritta di un pulsante premuto tiene il suo colore; la schermata iniziale si
  ferma anche sotto un foglio che non la copre tutta; la parola cercata resta leggibile dentro un elemento attenuato. Misurate 2.880 combinazioni di
  contrasto. I documenti confrontati col codice e corretti (`83eec15` e seguenti).
- **Gli ultimi residui della decisione 42** (`4c942fb`, `1e34957`): documenti, archivio, commenti e dati di prova.
- **Revisioni**: cinque passate indipendenti, il massimo del giro. Nessuna pulita: cinque rilievi sull'overhaul, poi tredici, sei, due e due sulle
  cure. Quelli delle ultime due passate riguardano solo lo split quando si spegne VoiceOver. Le cure dell'ultima (`084e13d`) non hanno avuto una
  revisione propria: le provano quattro prove nuove, viste rosse, e tutte le reti. Senza revisione propria anche le prove del Mac e il passo di rete
  scritti dopo.
- **Reti** sul codice finale `084e13d` (laboratorio, `registri/reti_084e13d_1/`), tutte: la suite dell'app su iPhone 26.5 (467 prove passate), iPad
  27 (485), iPad 26.5 (468) e iPhone 27 (484), nessuna caduta; `validate.sh` (1.863); parlato con la vista vera dell'iPad (192 descrizioni su 192
  identiche al byte, 630.124 elementi); vista del Mac (55 libri su 55, con le solite 36 differenze dell'estrattore); confronto iPad-Mac (192 su 192);
  generazioni con la cattura vera (52 volumi su 52 identici al byte sui due sistemi, 111 figure e tabelle al loro posto); annotazioni (52 su 52); cure
  mirate; banco delle scansioni (234 letture su 234, contro le build 7 e 8); guasto di prova, rosso come deve; i pacchetti (ScaboCore 1.179,
  ScaboAtmosphere 23, catena 52, guida 118). Due corse rosse alla prima, per la prova e non per l'app: l'audit della guida del Mac chiamava
  «mai misurato» il libro coperto dalla sua finestra (`97f3ec5`), e la prova della schermata iniziale con le finestre vere (qui sopra). Corrette, e
  rifatte intere: le prove d'interfaccia del Mac su `398e7c3` (24 passate, 12 saltate), il pacchetto su `1a50d6a` (278 prove, 15 saltate). Il passo
  nuovo della rete delle generazioni è nato dopo ed è girato a parte sulle stesse letture: verde sui due sistemi.
- **Build** (main `97c6e6a`, solo tester interni; `docs/RELEASE_TESTFLIGHT.md`): **iPad 77** caricata alle 05:58 del 23 dicembre, data ai tester
  interni alle 06:01 col «Cosa testare» del file, VALID, ultima del Mac invariata (12); **Mac 13** validata alle 06:03, caricata alle 06:06, data ai
  tester interni alle 06:08, VALID, «Cosa testare» identico al file, ultima dell'iPad invariata (77). Agli esterni niente.

### Giro «manutenzione: i sei difetti e il nome» — 23 dicembre 2026

Ramo `giro/manutenzione-sei-difetti` da `e254e70`; laboratorio `giro_manutenzione_20261223_e254e70`. Decisione 53. Una build di sola manutenzione:
i sei difetti trovati nel giro prima, e il nome sotto l'icona.

- **Due libri affiancati con VoiceOver** (iPhone e iPad). VoiceOver si posa da sé sul primo elemento già mentre lo split compare, e quell'inizio si
  salvava al posto del punto vero. Le due metà ora cominciano dal loro punto prima di vedersi (`startReading`): un salto chiesto quando lo split
  compare si perde, perché la collezione ha ancora la larghezza dello schermo intero. **Il difetto c'è già nella build 73, quella degli esterni**
  (dedotto dalla storia: viene dal 2 luglio 2026); lì anche chi legge senza VoiceOver ripartiva dall'inizio (curato nella 77).
- **Lo schermo girato con VoiceOver**: l'elemento del cursore torna in cima e il cursore ci si rimette, ma solo se era nel testo.
- **Due libri collegati**: la metà che segue è dov'è stata portata, e finché non si muove da sé l'altra resta ferma.
- **«Risultato N di M»**: le celle preparate prima si rifanno quando compaiono, anche con VoiceOver.
- **Le note che non si leggevano mai** (cura 78, LAYER2 § 12.13): l'elemento alla stessa posizione vale solo se il testo è lo stesso, lettere e cifre.
  Misurato sui 52 volumi e sui tre documenti delle cure mirate, a quattro livelli e sulle due generazioni: cambiano solo v04 e v08.
- **«Modelli e officina»** (`3357aad`): gli strumenti di Apple si chiedono quando il pannello compare. **Il nome** (`6d991aa`): «ScaboPDF».
- **Due revisioni indipendenti**, curate (`0656ce3`, `7742275`). La prima: accendendo VoiceOver a libri aperti il cursore va al punto della metà
  attiva; un punto nell'ultima schermata resta il suo; un paragrafo che riempie lo schermo, girandolo, non nasconde l'elemento dopo;
  un'interruzione all'inizio del libro non riporta al punto di quella prima. La seconda: accendendo VoiceOver il cursore parte
  dall'ultimo elemento visto, in ogni Layout (una metà in Dottrina inline tornava all'inizio), e mai da ciò che si vede in quel momento: sui
  dispositivi VoiceOver può aver già riportato il testo all'inizio prima di dirlo all'app. Riviste anche le cure del giro prima mai passate da una
  revisione (`084e13d`, le prove del Mac, `letto_contro_estratto.py`): reggono. Quel controllo conta solo le lettere: una cifra persa non la vede.
- **Due trappole delle prove.** La collezione dà fra le celle visibili anche qualcuna solo preparata, fuori schermo: una prova sulle celle le
  filtri per cornice (quella della guida di lettura cadeva a caso, anche col codice della 77). E una cella può restare viva fuori schermo: per sapere
  se un punto si vede si guarda il testo, non se la cella c'è.
- **Una trappola delle reti.** Il banco sul simulatore prende la richiesta da un file in `/tmp`, uno solo per tutti i simulatori: una suite dell'app
  accostata a una cattura l'ha eseguita anche lei, e ha scritto le estrazioni di iOS 26.5 nella fotografia di iOS 27. La rete se n'è accorta (volume
  di controllo diverso) ed è stata rifatta da capo. Finché le reti non passano un percorso loro (le prove leggono già
  `SCABO_EXTRACTION_REQUEST` e `SCABO_REGIONS_REQUEST`), nessuna suite gira mentre una rete cattura.
- **La linea di base delle letture è nuova**: `mn1223_7742275_pulita` nel laboratorio delle generazioni, al posto di `mds2`, che non ha la cura 78.
  Rifatto anche il riferimento delle letture dell'app del Mac (`rete_vista_mac.sh --congela-app`): prima cambiavano solo i libri 4 e 8 dell'elenco,
  con gli stessi 41 elementi e gli stessi testi dell'iPad.
- **Reti**, sul codice finale `7742275` (la cattura di iOS 26.5 e le prove d'interfaccia del Mac sui commit appena prima, diversi solo nella vista di
  lettura di iPhone e iPad e nelle sue prove). Verdi: generazioni sui due sistemi (50 volumi su 52 identici alla linea di base, gli altri due sono la
  cura; 52 su 52 a posto nel letto contro l'estratto; 111 figure e tabelle su 111); parlato con la vista (192 su 192 al byte); confronto iPad-Mac
  (192 su 192); cure mirate; annotazioni (52 su 52 sui due sistemi); vista del Mac (55 su 55); `validate.sh` (1.870 prove, 61 saltate); suite
  dell'app su iPad 26.5 (472 passate), iPhone 27 (492) e iPad 27 (471), le ultime due con VoiceOver vero; prove d'interfaccia del Mac (36, 12 saltate).
  Saltate, perché il giro non le tocca: le finestre vere del Mac, il banco delle scansioni, il guasto di prova dello schema dei passi e, solo
  sull'iPad 27, le due classi della guida con la voce (verdi sugli altri simulatori).
- **Build** (main `9d5539e`, solo tester interni; `docs/RELEASE_TESTFLIGHT.md`): **iPad 78** caricata alle 14:36 del 23 dicembre, data ai tester
  interni alle 14:39, VALID, ultima del Mac invariata (13); **Mac 14** validata alle 14:41, caricata alle 14:44, data ai tester interni alle 14:47,
  VALID, «Cosa testare» identico al file, ultima dell'iPad invariata (78). Agli esterni niente.

### Giro «correzioni, residui e pulizia» — 23-24 dicembre 2026

Ramo `giro/correzioni-e-residui` da `df5733f`; laboratorio `giro_correzioni_20261223_df5733f`. Decisione 54. Correzioni e sistemazioni, con la build
anche ai tester esterni.

- **Le note nel posto sbagliato** (cura 79, `b7144ac`, coi rilievi della revisione in `75836d7`; LAYER2 § 12.13). I capoversi si accoppiavano alle
  righe della pagina per posizione: ora per testo. Nei codici, in più, una nota si sposta al richiamo solo se è intera e nello stesso articolo. In v04
  le note lette sotto un altro articolo passano da 315 a 0 e quelle staccate dal loro seguito da 568 a 0; in v05 da 356 a 0 e da 593 a 0. Nei codici,
  inoltre, solo un numero fra parentesi è un richiamo: un numerino senza è il comma di un articolo citato, e in v05 portava tre note alla frase
  sbagliata. La causa di fondo resta (sezione 4, la foglia per le note dei codici).
- **Le cifre perse** (cura 79, `2400cab`, `75836d7`, `24f53d1`, `50a93b9`). Il controllo «letto contro estratto» ora conta anche le cifre:
  sulle letture della build 78 è rosso in quattro volumi, con 42 cifre perse in v04, v05 e v26 e 2 lette due volte in v06. La ricucitura di una
  parola spezzata toglieva fino a tre cifre in fondo, anche quando erano del testo. Dopo la cura, 52 volumi su 52 a posto. Quando non si può sapere
  se il numero in fondo è del testo o di una nota si legge tutto com'è stampato: meglio un numero di nota in più che una cifra del testo in meno. Che
  cosa c'è prima del numero si guarda sulla parola ricomposta: «pubbli-» e «co.» fanno «pubblico.», non l'abbreviazione di comma; e a una parola
  intera un numero attaccato è un richiamo («legge14»), uno staccato è del testo («comma 3»).
- **Le scansioni del Mac** passano per la stessa catena: delle 234 letture del banco 230 sono identiche a quelle delle build 7 e 8 del Mac e quattro
  cambiano in meglio (due estratti dei codici, ciascuno in due qualità): la coda di una nota, letta due volte e la prima fuori posto, si legge una volta
  sola, e torna un numero d'articolo che si perdeva.
- **La posizione di lettura su iPhone e iPad** (`2fc55f8`, `c498abb`). Con VoiceOver scorrere a schermate dalla tastiera non sposta più il punto, che
  resta il cursore; con due libri collegati, tornando da un'altra app, conta solo dove si va dopo che il cursore è di nuovo al suo posto; chi torna
  all'inizio trascinando col dito e poi accende VoiceOver riparte dall'inizio. Per tutti, le ultime righe girando lo schermo e «Segui livello» fino
  all'ultimo titolo (e fermo, invece che all'inizio, nei libri senza titoli). Col VoiceOver vero del simulatore si sono visti cadere senza le cure lo
  scorrimento a schermate e «Segui livello»; i due libri collegati di lunghezza diversa, al ritorno da un'altra app, no: lì VoiceOver si riposa da sé
  al punto giusto, e la cura è provata solo con le prove unitarie. I casi rari rimasti sono nella sezione 4. Due trappole. Quando la vista si allunga
  vicino alla fine del libro, il sistema accorcia da sé lo scorrimento prima che l'app possa guardare dov'era; il punto si prende prima di
  `super.layoutSubviews()`. E portare la metà collegata dove va l'altra non è un gesto della persona su quella metà: `2fc55f8` lo contava come tale, e
  se VoiceOver, accendendosi, riportava il primo libro all'inizio, il secondo perdeva il suo punto. L'ha detto la suite, non le revisioni (`c498abb`).
- **Il Mac e i libri già in libreria** (`b036546`, `05f4299`, `9ee10c5`, `f12fc40`): «Lettura migliore disponibile» anche sul Mac, coi testi
  dell'iPad passati nel pacchetto comune (ScaboChain, `CureOffer`). Il segno sta nella riga del libro, la voce nel suo menu; le riletture girano in
  sottofondo, una alla volta, e la lettura di prima si può riprendere. Se alla fine manca una lettura da offrire, il perché si vede anche nella Home
  (prima lo diceva solo VoiceOver), e ci resta finché quel libro non si prepara di nuovo, si toglie o cambia lettura, o finché dalla Home se ne apre
  uno. Una rilettura riuscita senza tabelle e figure non si offre a un libro che le aveva. Le scansioni restano fuori: hanno già «Prepara una lettura
  migliore…». I livelli delle cure si leggono dal numero di build del Mac (`CureOffer.macCureLevels`): chi carica una build del Mac con cure nuove
  aggiunge la sua riga.
- **La guida del Mac** (`f43964f`): la frase sulle Impostazioni nomina anche la parte Aspetto. 381 crediti ElevenLabs su 1.000.
- **«Cosa testare»** riscritto per i tester esterni, in italiano semplice, su iPad e Mac.
- **Una trappola delle prove con VoiceOver.** Col VoiceOver del simulatore acceso i tasti col Comando non arrivano all'app: per ⌘↓ c'è un comando nel
  ponte delle prove (`GuideTestBridge`, solo nelle build di sviluppo). E un pulsante già scelto si dice con «Selezionato» davanti al nome.
- **Lasciato com'era, visto facendo le prove**: scegliendo «Parallele» dalla barra con VoiceOver, i due libri si allineano a quello che il cursore
  tocca per primo; lo strofinamento passa prima dal testo di destra, quindi è il libro di sinistra a spostarsi. È così da sempre, ed è scritto nel codice.
- **Revisioni**: tre passate, il massimo del giro. La prima diciotto rilievi; la seconda ha trovato un difetto introdotto dalle cure della prima (il
  numero di nota dopo una parola spezzata); la terza un caso piccolo dello stesso genere e un esito vecchio che restava nella Home del Mac. Tutto
  curato o scritto nella sezione 4.
- **Due trappole delle reti.** Le prove d'unità dell'app si fanno prima di una revisione, non solo nelle reti finali: il difetto della metà collegata
  (`2fc55f8`) è passato sotto la seconda revisione, che guardava lo split, e l'hanno detto solo loro. E una suite fermata a metà di una prova con
  VoiceOver vero lo lascia acceso nel simulatore: la corsa dopo ha dato 25 prove rosse che non erano dell'app. Prima di una suite si guarda che
  VoiceOver sia spento.
- **La linea di base delle letture è nuova**: `mn1223_4099eb6_1`, con la cura 79, al posto di `mn1223_7742275_pulita`. Rifatto anche il riferimento
  delle letture dell'app del Mac (`rete_vista_mac.sh --congela-app`): prima cambiavano solo i cinque volumi della cura, senza lettere perse.
- **Reti.** Sul codice `4099eb6`, uguale a quello finale tranne che nella vista di lettura di iPhone e iPad: generazioni sui due sistemi (47 volumi
  su 52 identici alla linea di base, gli altri cinque sono la cura; 52 su 52 a posto nel letto contro l'estratto; 111 figure e tabelle su 111);
  annotazioni (52 su 52 sui due sistemi); cure mirate; prove dei pacchetti; interfaccia del Mac (25 passate, 12 saltate); banco delle scansioni
  (230 su 234 identiche, le altre quattro dette sopra). Sul codice finale `4be1c62`: parlato con la vista (192 su 192 al byte); vista del Mac (55 su
  55); confronto iPad-Mac (192 su 192); `validate.sh` (1.905 prove, 61 saltate); suite dell'app su iPad 26.5 (486 passate), iPhone 27 (505) e iPad 27
  (510), le ultime due con VoiceOver vero. Saltate, perché il giro non le tocca: le finestre vere del Mac e il guasto di prova dello
  schema dei passi.
- **Build** (main `275d784`, tester interni ed esterni; `docs/RELEASE_TESTFLIGHT.md`): **iPad 79** caricata alle 21:10 del 23 dicembre, data ai tester
  interni alle 21:13, VALID, ultima del Mac invariata (14); **Mac 15** validata alle 21:16, caricata alle 21:19, data ai tester interni alle 21:22,
  VALID, «Cosa testare» identico al file, ultima dell'iPad invariata (79). **Agli esterni**: la revisione beta di Apple ha approvato la 79
  subito e la 15 fra le 21:33 e le 21:38. Il gruppo esterno non ha ancora tester.

### Giro «banco banking & finance» — 26-27 dicembre 2026

Main `09c5c73`, laboratorio `giro_banco_finanza_20261226_09c5c73`. Sola misura: nessuna modifica al codice, nessuna build. Il documento è `BANCO_FINANZA.md`.

- **Il banco.** Trentuno documenti di banca e finanza, 3.267 pagine, più di metà in inglese: v53-v83 (v65 è v14, di controllo). Verità: 177 pagine lette a
  occhio e sigillate prima di aprire qualunque uscita, più i segnalibri e gli indici stampati; altre sessanta di controllo. Metro unico per l'app e per sette
  strumenti, in undici configurazioni.
- **L'app oggi.** Testo e ordine a una colonna reggono (97,3 lettere su cento, 95,6 pagine su cento in ordine); titoli, note, tabelle e le due colonne no.
  Pagine buone 78,5, contro 83,5-93 degli altri, GROBID a parte; con titoli e note giusti 39,2 contro 70-87. I modelli dell'app, su PDF col testo, aggiungono
  solo gli annunci.
- **Trovato anche nei 52 volumi**: le note di v23 e v38 lette come testo; 13 tabelle vere di v04 e v05 non annunciate; titoli letti come testo, soprattutto
  in v38, v32, v25, v30 e v12; i commenti a margine di v21 non letti. La prosa invece c'è: 99,87 righe su cento, su tutte le pagine.
- **La lingua.** L'iPad dichiara italiani quattro documenti inglesi su diciotto, perché il riconoscitore di sistema guarda solo i primi cento caratteri del
  campione. Contare i voti dei pezzi li dà giusti tutti, e lascia italiani i 52 volumi.
- **La griglia delle tabelle c'è già nel sistema** (`RecognizeDocumentsRequest`), su ogni dispositivo col minimo 26: tutta giusta in 36-39 tabelle su 45,
  come i migliori modelli di laboratorio.
- **L'albero.** Nessun ramo nuovo: un tronco un po' più largo e due segnali, «articolo» e «rapporto», che accendono foglie a grappolo. Le regole candidate,
  tutte insieme, portano le pagine buone da 78,5 a 87,3 (da 75,9 a 84,5 sulle pagine di controllo); i primi due giri proposti lasciano identici 42 volumi del
  banco su 52, senza perdere una lettera.
- **Che cosa ha insegnato sul metodo.** Le cure si toccano: riconoscere più note, da sola, ne allontana 237 dal richiamo in v57; riconoscere i titoli le
  riavvicina. Un titolo nuovo sposta il livello di quelli dopo. Una riga di tabella che smette di essere nota dentro la catena si fonde con la vicina: il ruolo
  va cambiato dopo la divisione in elementi. Un metro va fatto controllare da chi cerca dove favorisce l'app, e un conto va rifatto da chi non l'ha scritto:
  l'ultima passata ha trovato sbagliato quello delle note lontane.
- **Revisioni**: tre passate, dodici revisori: cinque sul riferimento prima del sigillo, quattro sulle metriche, tre sui testi e sulle conclusioni.
- **Incidenti**: uno, senza danni. Un secondo modello avviato mentre un altro lavorava ha portato lo swap a 1,9 GB; la guardia ha fermato le corse.

### Le voci chiuse della coda e delle domande (dal 19 al 23 dicembre 2026)

Passate qui il 23 dicembre dalle sezioni 3 e 4, com'erano: lì resta solo ciò che è aperto. «Sezione 4» e «la voce sotto», in questi testi, vogliono
dire la coda di allora.

Dalla coda dei lavori:

- Chiusi il 19 dicembre (giro «la guida, chiusura e test esterno»): il testo in orizzontale che usciva dal bordo destro; VoiceOver fermo sul
  paragrafo più alto dello schermo (nei due versi); i casi rari della precedenza su VoiceOver e la revisione indipendente di `d896515` (con il banco
  dei guasti); i residui minori della guida (il momento dello scrub misurato, i pulsanti impilati, l'interruttore delle scelte finali, le due frasi
  `.prima`); la regola sul Mac, con le prove del collegamento a turni e il riquadro che dice ciò che si sentirà (terza revisione, m-C e m-D); le
  frasi che non sanno dove si è; il cursore dopo Annulla nella finestra del segnalibro; la spiegazione fermata da VoiceOver presa per una pausa
  (m3-bis, chiuso nella regola, X03; il giudice ritoccato, G3, toglie i falsi allarmi che la cura faceva scattare: conta come dovuta la spiegazione
  solo quando il motore la mette in coda davvero).
- Chiusi il 20 dicembre (manutenzione): il rilievo di contrasto occasionale della finestra «Modelli e officina» del Mac (il puntatore del mouse sopra
  il testo misurato; ora le prove lo spostano fuori da tutte le finestre dell'app prima di ogni audit, e c'è una prova sorella a quattro altezze con le
  riaperture); i tre `contentEdgeInsets`, coi pulsanti rifatti con `UIButton.Configuration` e lo stesso aspetto, salvo quattro piccole differenze; i
  residui della decisione 42 (gli ultimi, decisi il 20 dicembre, chiusi il 22).
- I pulsanti rifatti con `UIButton.Configuration` e il bordo delle etichette spente: chiusi dall'overhaul del 20 dicembre. I pulsanti hanno una forma
  nuova in ogni stato, premuto compreso; il ritaglio ai bordi vale solo per i pulsanti della barra della vista divisa; il bordo delle etichette segue
  i cambi di tema.
- L'overhaul grafico: l'arco è chiuso il 22 dicembre con la terza tappa (decisioni 48, 49 e 51). Le tre atmosfere ci sono; le schermate di iPhone e
  iPad e le finestre del Mac hanno tutte la tavolozza («Modelli e officina» nei soli fondi), e sul Mac restano di sistema i fogli dell'elaborazione e
  della scansione e gli avvisi. Per aggiungere un'atmosfera: la sua tavolozza nelle cinque famiglie (`ScaboCore`), la sua scena e i suoi tempi
  (`ScaboAtmosphere`), la sua descrizione (`AppearanceWording`); nelle prove d'interfaccia i nomi sono scritti a mano (`AtmosphereUITests` sull'iPad,
  `ScaboPDFUITests.test_temi_auditDellaHomeEDelLibro_*` sul Mac, una prova per atmosfera).
- Chiusi il 22 dicembre (giro «verifiche e rifiniture»): gli ultimi residui della decisione 42; «Ascolta» sul Mac (tutto il turno conta come chiesto);
  la spiegazione di troppo (m2-bis), nel passo dello scrub e in quello del segnalibro, dove il difetto era lo stesso; le scritte mute del Mac; gli
  avvisi del compilatore nelle prove dell'iPad; «Modelli e officina» con la libreria di prova; la frase di «Decorazioni»; l'intermittenza di Comando +
  e Comando − nelle prove dell'iPad.
- Chiusi il 23 dicembre (giro «manutenzione: i sei difetti e il nome»): i quattro difetti di VoiceOver nella lettura di iPhone e iPad, le quattro note
  che non si leggevano mai, la frase di «Modelli e officina», il nome sotto l'icona.

Dalle domande aperte per il maintainer:

- Chiuse il 20 dicembre. Il maintainer ha affidato a chi lavora le nove domande dei due giri del 19-20 dicembre, decise come raccomandato (col motivo
  in fondo ai due referti): il paragrafo più alto dello schermo, cambiando verso (un giro suo dopo il test esterno); «Ascolta» sul Mac (tutto il turno
  conta come chiesto); gli ultimi residui della decisione 42 (le coordinate bibliografiche, la sigla del massimatore, i titoli brevi delle voci EdD
  nell'archivio, la sentinella DPC, le forme brevi d'una parola nei commenti e nelle prove dell'app); le piccole differenze d'aspetto dei pulsanti
  rifatti. La domanda sulle dodici frasi registrate il 19 dicembre non serve: il maintainer le sentirà provando la guida dalla build 73. Chiuse prima:
  le domande del giro del 12 dicembre sui residui della decisione 42 (risposte applicate dalla manutenzione del 20 dicembre) e quelle d'orecchio del 15
  dicembre (dopo l'ascolto della build 72 le frasi registrate restano come sono, compresa `lettore.zeta.conferma`).
- Chiuse il 21 dicembre (decisione 50): «Testo grande» su iPhone e iPad farà partire più grande il testo dei libri; sul Mac il testo dei libri andrà a
  capo. Tutt'e due in giri futuri.
- Chiuse il 22 dicembre (giro «verifiche e rifiniture»): la frase della voce «Decorazioni» è cambiata con tutte le altre spiegazioni delle
  Impostazioni, che il maintainer ha chiesto di rivedere.
- Chiuse il 23 dicembre (decisione 53): sì alla cura dei quattro difetti di VoiceOver nella lettura di iPhone e iPad, delle note che non si leggevano
  mai e della frase sbagliata di «Modelli e officina», tutte nella build 78 dell'iPad e 14 del Mac; sì al nome «ScaboPDF» sotto l'icona su iPhone e
  iPad; all'avvio si parte dalla Home fino alla fine del test esterno, e se ne riparla se lo chiedono i tester.
