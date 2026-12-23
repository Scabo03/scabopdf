# Copione della guida di ScaboPDF

Questo file è il copione della guida con la voce (decisione 47, LAYER2 § 12.16). È la fonte unica: l'app legge da qui il
testo di ogni frase, che mostra nel riquadro della guida e che VoiceOver e il display braille leggono; lo strumento di
generazione legge da qui il testo da mandare a ElevenLabs. Ogni riga che comincia con un trattino è una frase registrata.

Come si legge:

- Ogni frase ha un nome fra apici inversi, per esempio `benvenuto.saluto`, che il codice usa per chiamarla. Il nome non si
  cambia; il testo sì.
- Sotto il nome, una riga per variante: prima dei due punti la variante, dopo il testo. Le varianti sono «tutti», «iOS»
  (iPhone e iPad), «iPhone», «iPad» e «Mac», ciascuna eventualmente seguita da «con VoiceOver» o «senza VoiceOver». Vale la
  più precisa: per un iPad con VoiceOver si cerca «iPad con VoiceOver», poi «iPad», poi «iOS con VoiceOver», poi «iOS», poi
  «tutti con VoiceOver», poi «tutti».
- «(niente)» vuol dire che in quella variante la frase non si dice.
- Un nome che finisce in `.prima` indica la stessa frase nella forma da dire quando lo scrub non è ancora stato nominato per
  intero (vedi sotto): la guida la dice al posto della frase col nome senza `.prima`. Dove manca una variante, vale la frase
  di sempre.
- Un nome che finisce in `.fra_i_comandi` indica la stessa frase per chi, quando viene il suo turno, è già fra i comandi del
  lettore (la barra in cima, o il riquadro della guida, che sta in fondo allo stesso contenitore): su iPhone e iPad con VoiceOver
  la guida la dice al posto della frase senza `.fra_i_comandi`, che chiederebbe di passarci con lo scrub. Un nome che finisce in
  `.altrove` indica la stessa frase per chi, quando viene il suo turno, ha già lasciato l'elemento che la frase chiamerebbe
  «questo» (giro del 19 dicembre 2026).
- Fra parentesi quadre i tag di ElevenLabs: cambiano il tono della voce, non si leggono e non compaiono nel testo che si
  vede. Uno solo, [warmly], al saluto e alla chiusura.
- Le righe senza trattino (come questa) sono note per chi legge: l'app e lo strumento le ignorano.

Le scelte di scrittura (dal maintainer, 14 dicembre 2026):

- Tono neutro, professionale e paziente, anche davanti agli errori; niente frasi che rassicurano dall'alto («va tutto
  bene», «nessun problema») né complimenti. Frasi brevi, il «tu», forme che valgono per chiunque.
- Chi usa VoiceOver i suoi comandi li conosce: la prima istruzione nomina l'azione («passa all'elemento successivo», «apri le
  azioni», «attiva») senza spiegare gesti o tasti. Gesti e combinazioni di tasti di VoiceOver si dicono solo nei promemoria e
  negli aiuti, cioè dopo un errore, un silenzio o un'incertezza. Lo scrub, invece, si spiega per intero dalla prima volta. I
  tasti dell'app (Comando J, Comando W, Controllo Comando freccia giù…) si dicono sempre: non si possono indovinare.
- Lo scrub ha la forma completa solo la prima volta che la guida lo nomina, in `lettore.zeta.istruzione`: «lo strofinamento
  a due dita, detto anche scrub». Da lì in poi è solo «scrub», in tutte le frasi che vengono dopo. Le frasi che possono essere
  le prime a nominarlo (dopo una ripresa della guida, con VoiceOver acceso a metà, o quando la prima spiegazione è stata
  interrotta prima del nome) hanno la loro versione `.prima` con la forma completa; le istruzioni e i promemoria anche col gesto
  spiegato (correzione del maintainer, 14 dicembre 2026). Una frase sentita nella versione `.prima`, ripetuta, si ridice uguale.
- Dove stanno le cose: ogni passo dice com'è fatto lo schermo e dove sta ogni cosa, in alto, in basso, a sinistra, a destra e
  in che ordine; con VoiceOver anche l'ordine in cui VoiceOver le legge (correzione del maintainer, 14 dicembre 2026). Le
  posizioni sono misurate sull'interfaccia vera, senza VoiceOver, su iPhone e iPad in verticale e in orizzontale e sul Mac
  (giro del 14 dicembre, prove `testMeasureLayout_*` e `test_guida_misureDellaDisposizione`, con le fotografie; la barra del
  lettore dalle fotografie); l'ordine di VoiceOver viene dal codice che lo fissa (`ScreenReadingOrder` per le schermate con le
  schede, `ReadingInterfaceBar` per i comandi del lettore). Dove le posizioni cambiano col dispositivo la frase ha la sua
  variante, altrimenti le dice in un modo che vale sempre. Col testo molto grande i due pulsanti del riquadro vanno uno sotto
  l'altro, salvo sull'iPhone in orizzontale: le frasi li dicono nel loro ordine («prima Ripeti, poi Esci dalla guida»), che vale
  nei due casi; il testo della frase, se non ci sta, scorre.
- Quando la guida prende la parola, su iPhone e iPad con VoiceOver (decisione del maintainer, 15 dicembre 2026): le frasi che
  rispondono a un gesto (conferme, errori spiegati, finestre, traguardi) hanno la precedenza. VoiceOver dice il nome dell'elemento
  raggiunto, o l'inizio del blocco di testo; poi la guida lo zittisce e parla, senza aspettare le azioni e i suggerimenti. Dove il
  passo chiede di ascoltare (`lettore.scorri.conferma`, `lettore.nota.trovata`) VoiceOver legge prima tutto il testo. Un'istruzione
  interrotta da un gesto torna una volta, quando VoiceOver ha finito tutto; i promemoria aspettano allo stesso modo. Sul Mac, con
  VoiceOver acceso, la guida parla quando si preme Ascolta. Le frasi si scrivono tenendone conto: chi ascolta ha appena sentito il
  nome dell'elemento, e la guida può chiamarlo «questo».
- Quando una frase non vale più, su iPhone e iPad: viene il suo turno, e la guida guarda dove sta la persona. Nella finestra del
  segnalibro e nella scelta dei file le frasi del passo (istruzione, promemoria, aiuto) lasciano il posto a quella della finestra; la
  frase della nota (`lettore.nota.trovata`) si dice solo sulla nota, e altrove, a chi chiede di ripetere, si dice l'istruzione.
  `lettore.nota.istruzione` si dice anche sulla nota, finché non la si è sentita per intero: spiega il suono che annuncia le note. Le
  conferme dello scrub nominano il contenitore dove la persona è davvero. Una frase nuova di un passo con un traguardo a metà strada si
  scrive sapendo da che parte del traguardo sta (`GuideFloor`).
- Un errore fatto mentre la guida dà l'istruzione, su iPhone e iPad: la sua spiegazione (`lettore.zeta.scorrimento`,
  `lettore.segnalibro.annullato`) prende il posto dell'istruzione interrotta, quindi deve dire anche che cosa fare.
- Stabilità della voce (lo strumento di generazione la sceglie dal nome della frase): 0,25 per il saluto e la chiusura
  (`benvenuto.saluto`, `fine.riepilogo`, `fine.saluto`), 0,35 per le conferme (i nomi che finiscono con `.conferma`, e
  `importa.aperto`), 0,5 per tutto il resto (istruzioni, promemoria, aiuti, imprevisti). Una versione `.prima`, e una forma
  per il posto (`.fra_i_comandi`, `.altrove`), hanno la stabilità della loro frase.

## Passo «benvenuto»

All'avvio della guida, dalla Home. Nessuna azione attesa.

### `benvenuto.saluto`
- tutti: [warmly] Ti do il benvenuto in ScaboPDF. Sono la guida: in pochi minuti ti mostro com'è fatta l'app e ti faccio provare le cose più importanti, su un documento scritto apposta.

### `benvenuto.comandi`
Il riquadro della guida: sull'iPhone sta subito sopra le schede, sull'iPad in fondo allo schermo; nella Home VoiceOver lo
legge per ultimo. Sul Mac la guida è una finestra a parte, in alto a destra dello schermo.
- iPhone con VoiceOver: Non parlo mai sopra VoiceOver: quando tocca a me, lo fermo dopo l'essenziale. Prima di andare avanti aspetto il tuo passo. Un doppio tocco con due dita mi fa tacere, o ripetere l'ultima istruzione. Quello che dico è scritto anche nel riquadro della guida, in basso, subito sopra le schede; sotto il testo ci sono, uno dopo l'altro, Ripeti ed Esci dalla guida. VoiceOver legge il riquadro per ultimo.
- iPad con VoiceOver: Non parlo mai sopra VoiceOver: quando tocca a me, lo fermo dopo l'essenziale. Prima di andare avanti aspetto il tuo passo. Un doppio tocco con due dita mi fa tacere, o ripetere l'ultima istruzione. Quello che dico è scritto anche nel riquadro della guida, in fondo allo schermo; sotto il testo ci sono, uno dopo l'altro, Ripeti ed Esci dalla guida. VoiceOver legge il riquadro per ultimo.
- iPhone senza VoiceOver: Prima di andare avanti aspetto il tuo passo. Quello che dico è scritto anche nel riquadro della guida, in basso, subito sopra le schede; sotto il testo ci sono due pulsanti: prima Ripeti, poi Esci dalla guida.
- iPad senza VoiceOver: Prima di andare avanti aspetto il tuo passo. Quello che dico è scritto anche nel riquadro della guida, in fondo allo schermo; sotto il testo ci sono due pulsanti: prima Ripeti, poi Esci dalla guida.
- Mac con VoiceOver: Sul Mac la guida sta in una piccola finestra a parte, «Guida di ScaboPDF», in alto a destra dello schermo e davanti alle altre: il testo di quello che dico e, sotto, i pulsanti Ascolta ed Esci dalla guida. Parlo quando premi Ascolta; quando fai una prova in un'altra finestra, VoiceOver ti avvisa a fatto compiuto. Alla guida torni con Comando Opzione G.
- Mac senza VoiceOver: Sul Mac la guida sta in una piccola finestra a parte, «Guida di ScaboPDF», in alto a destra dello schermo e davanti alle altre: il testo di quello che dico e, sotto, a sinistra, i pulsanti Ascolta ed Esci dalla guida, uno accanto all'altro. Alla guida torni quando vuoi con Comando Opzione G.

## Passo «home»

La Home. Con VoiceOver nell'ordine in cui VoiceOver la legge (titolo, schede, comandi, contenuto: § 12.1), con le posizioni
sullo schermo; senza VoiceOver dall'alto in basso. Vale anche con la libreria vuota, com'è al primo avvio: allora i Recenti non
ci sono, e al posto dei Workspaces c'è la riga «Nessun workspace» (sul Mac, al posto dell'elenco, una riga che dice che la
libreria è vuota).

### `home.panoramica`
- iPhone con VoiceOver: Siamo nella Home. VoiceOver legge prima il titolo, poi le tre schede, Home, Ricerca e Impostazioni, che sullo schermo stanno in basso; poi i comandi in alto, Tag a sinistra e Importa un documento a destra; infine, al centro, i Recenti, quando ci sono, e i Workspaces, le raccolte dei tuoi libri. Ogni libro e ogni workspace ha a destra il suo pulsante Opzioni.
- iPad con VoiceOver: Siamo nella Home. VoiceOver legge prima il titolo, poi le tre schede, Home, Ricerca e Impostazioni, che stanno in alto al centro; poi i comandi, Tag e Affianca due documenti in alto a sinistra, Importa un documento in alto a destra; infine, al centro, i Recenti, quando ci sono, e i Workspaces, le raccolte dei tuoi libri. Ogni libro e ogni workspace ha a destra il suo pulsante Opzioni.
- iPhone senza VoiceOver: Siamo nella Home. In basso ci sono le tre schede, da sinistra: Home, Ricerca e Impostazioni. In alto a sinistra c'è il pulsante Tag, in alto a destra il pulsante col segno più, che importa un documento. Al centro i Recenti, quando ci sono, e i Workspaces, le raccolte dei tuoi libri. Il pulsante coi tre puntini, a destra di ogni libro e di ogni workspace, apre le sue opzioni.
- iPad senza VoiceOver: Siamo nella Home. In alto al centro ci sono le tre schede, da sinistra: Home, Ricerca e Impostazioni. In alto a sinistra i pulsanti Tag e Affianca due documenti, in alto a destra il pulsante col segno più, che importa un documento. Al centro i Recenti, quando ci sono, e i Workspaces, le raccolte dei tuoi libri. Il pulsante coi tre puntini, a destra di ogni libro e di ogni workspace, apre le sue opzioni.
- Mac: La finestra principale si chiama ScaboPDF. In cima alla finestra ci sono i pulsanti Importa un documento e, a destra, Modelli e officina; sotto, l'elenco dei tuoi libri, dal più recente, o una riga che dice che la libreria è vuota. Un libro si apre con Invio. Gli stessi comandi stanno nei menu Archivio, Libro, Lettura e Finestra, nella barra in cima allo schermo.

### `home.importa.istruzione`
Solo con VoiceOver su iPhone e iPad: si aspetta che il cursore di VoiceOver arrivi su «Importa un documento».
- iOS con VoiceOver: Proviamo a trovare un comando. Muoviti fra gli elementi finché VoiceOver dice «Importa un documento», e fermati lì, senza attivarlo.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `home.importa.promemoria`
- iOS con VoiceOver: Cerca «Importa un documento» scorrendo a destra con un dito, un elemento alla volta: è l'ultimo dei comandi, subito prima della libreria. Se l'hai superato, torna indietro scorrendo a sinistra.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `home.importa.aiuto`
- iOS con VoiceOver: «Importa un documento» è in alto a destra: puoi anche toccare con un dito l'angolo in alto a destra dello schermo, e ascoltare quello che VoiceOver dice.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `home.importa.conferma`
- iOS con VoiceOver: Con questo pulsante importi i tuoi PDF e gli atti di Normattiva. Il documento della guida, invece, lo importo io.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `home.importa.conferma.altrove`
Quando il cursore ha già lasciato «Importa un documento».
- iOS con VoiceOver: Il pulsante Importa un documento importa i tuoi PDF e gli atti di Normattiva. Il documento della guida, invece, lo importo io.

### `home.importa.aperto`
Se la scelta dei file si apre durante la guida. Sull'iPhone «Annulla» è in alto a destra; sull'iPad la scelta dei file è una
finestra col pulsante di chiusura, una X, in alto a sinistra (misure del giro).
- iPhone: Si è aperta la scelta dei file, che per la guida non serve. Chiudila con Annulla, in alto a destra, e riprendiamo.
- iPad: Si è aperta la scelta dei file, che per la guida non serve. Chiudila col pulsante in alto a sinistra della finestra, quello con la X, e riprendiamo.
- Mac: (niente)

### `home.modelli`
Solo sul Mac: il cenno alla finestra in più.
- iOS: (niente)
- Mac: A destra, in cima alla finestra principale, il pulsante Modelli e officina apre la finestra dove si scaricano i modelli che leggono le scansioni e si preparano letture migliori da mandare all'iPad; la stessa finestra sta nel menu Finestra, con Comando Maiuscole M. Per la guida non serve aprirla.

## Passo «importazione»

La guida importa il suo documento con la catena vera, come ogni PDF. Su iPhone e iPad l'avanzamento è in un riquadro al
centro dello schermo.

### `importa.annuncio`
- iOS con VoiceOver: Ora importo il documento della guida. Passa dalla stessa elaborazione di ogni PDF: senti l'avanzamento, che sullo schermo sta al centro, poi il documento si apre da solo. Tu non devi fare nulla.
- iOS senza VoiceOver: Ora importo il documento della guida. Passa dalla stessa elaborazione di ogni PDF: al centro dello schermo vedi l'avanzamento, poi il documento si apre da solo.
- Mac: Ora importo il documento della guida. Passa dalla stessa elaborazione di ogni PDF, poi si apre in una finestra sua.

### `importa.aperto`
Com'è fatto il lettore: in alto la barra dei comandi (Indietro a sinistra, poi il nome del layout; gli altri comandi a destra,
sull'iPhone in verticale su una seconda riga), sotto il testo, in fondo il riquadro della guida. Sul Mac la finestra del
documento si apre grande, davanti alla finestra principale.
- iOS con VoiceOver: Il documento è aperto, e sei dentro il testo. Sullo schermo il testo sta al centro, fra la barra dei comandi, in alto, e il riquadro della guida, in fondo.
- iOS senza VoiceOver: Il documento è aperto. In alto c'è la barra dei comandi: Indietro a sinistra, poi il nome del layout, Lettura Continua, e gli altri comandi a destra. Sotto c'è il testo, e in fondo allo schermo il riquadro della guida.
- Mac: Il documento è aperto in una finestra sua, grande, davanti alla finestra principale; la finestra della guida resta in alto a destra.

### `importa.errore`
- iOS: Il documento della guida non si è potuto preparare. La guida si chiude: puoi riaprirla più tardi dalle Impostazioni, nell'ultima sezione.
- Mac: Il documento della guida non si è potuto preparare. La guida si chiude: puoi riaprirla più tardi dal menu Aiuto.

## Passo «lettura»

Dentro il documento della guida.

### `lettore.scorri.istruzione`
- iOS con VoiceOver: Qui passi da un elemento all'altro del testo: titoli, paragrafi, note. Prova ad avanzare di due o tre elementi, e ascolta.
- iOS senza VoiceOver: Per leggere, scorri il testo verso l'alto con un dito. Prova adesso.
- Mac con VoiceOver: Il documento ha una finestra sua, e dentro un gruppo solo: «Testo del documento». Interagisci col gruppo e prova a muoverti di qualche elemento; poi torna alla guida.
- Mac senza VoiceOver: Nella finestra del documento ogni riga è un elemento, dall'alto in basso: con le frecce su e giù passi da uno all'altro. Prova adesso.

### `lettore.scorri.promemoria`
- iOS con VoiceOver: Per passare all'elemento successivo, scorri a destra con un dito.
- iOS senza VoiceOver: Scorri il testo verso l'alto con un dito.
- Mac con VoiceOver: Entra nel gruppo «Testo del documento» con Controllo Opzione Maiuscole freccia giù, poi avanza con Controllo Opzione freccia destra.
- Mac senza VoiceOver: Nella finestra del documento, premi la freccia giù.

### `lettore.scorri.conferma`
- iOS con VoiceOver: Il testo scorre di seguito: cambi di pagina e note non interrompono la lettura, che si arresta solo al primo elemento e all'ultimo.
- iOS senza VoiceOver: Così si legge: il testo scorre senza interruzioni da una pagina all'altra.
- Mac con VoiceOver: Dentro il gruppo VoiceOver incontra solo il testo, dal primo all'ultimo elemento. Quando smetti di interagire col gruppo, torni alla finestra.
- Mac senza VoiceOver: Così si legge: un elemento dopo l'altro, senza interruzioni da una pagina all'altra.

### `lettore.contenitori`
Solo con VoiceOver su iPhone e iPad: la spiegazione dei contenitori separati. Lo scrub qui non si nomina ancora.
- iOS con VoiceOver: Ora la cosa più importante. Nel testo non incontri mai un pulsante: i comandi stanno in un altro contenitore, la barra in alto, separata dal testo, e da qui non si raggiungono. Non è una dimenticanza: così puoi leggere un libro intero senza inciampare nei comandi.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.istruzione`
La prima volta che la guida nomina lo scrub: la forma completa, e il gesto spiegato per intero.
- iOS con VoiceOver: Per passare ai comandi si usa lo strofinamento a due dita, detto anche scrub: appoggia due dita sullo schermo e muovile avanti e indietro, veloci, come a disegnare una zeta. È il gesto che in altre app torna indietro.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.promemoria`
- iOS con VoiceOver: Lo scrub: due dita sullo schermo, mosse avanti e indietro come una zeta.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.promemoria.prima`
- iOS con VoiceOver: Lo strofinamento a due dita, detto anche scrub: le dita appoggiate sullo schermo, mosse avanti e indietro come una zeta.

### `lettore.zeta.aiuto`
- iOS con VoiceOver: Il gesto nel dettaglio: due dita appoggiate, tre movimenti rapidi, destra, sinistra, destra, senza staccarle dallo schermo. Se VoiceOver dice il nome di un elemento, le dita si sono staccate: riprova da capo.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.scorrimento`
Se, invece dello scrub, la persona scorre nel testo.
- iOS con VoiceOver: Quello era uno scorrimento: il cursore si è spostato nel testo, ma il contenitore è sempre lo stesso. Per i comandi serve lo scrub: due dita, avanti e indietro come una zeta.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.scorrimento.prima`
- iOS con VoiceOver: Quello era uno scorrimento: il cursore si è spostato nel testo, ma il contenitore è sempre lo stesso. Per i comandi serve lo strofinamento a due dita, detto anche scrub: avanti e indietro, come una zeta.

### `lettore.zeta.conferma`
L'ordine dei comandi è quello di VoiceOver, ed è anche quello sullo schermo, da sinistra a destra (sull'iPhone in verticale gli
ultimi stanno su una seconda riga, a destra); in fondo al contenitore, gli elementi del riquadro della guida.
- iPhone con VoiceOver: Ora sei nella barra dei comandi, in cima allo schermo: Indietro a sinistra, poi il selettore del layout, e a destra Cerca nel libro, Segnalibri, i due tasti della dimensione del testo e l'indicatore della pagina. In fondo ci sono anche la frase della guida e i suoi pulsanti, Ripeti ed Esci. Da qui, avanzando, non torni nel testo.
- iPad con VoiceOver: Ora sei nella barra dei comandi, in cima allo schermo: Indietro a sinistra, poi il selettore del layout, e a destra Cerca nel libro, Affianca, Segnalibri, i due tasti della dimensione del testo e l'indicatore della pagina. In fondo ci sono anche la frase della guida e i suoi pulsanti, Ripeti ed Esci. Da qui, avanzando, non torni nel testo.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.istruzione`
- iOS con VoiceOver: Per tornare al testo si usa lo stesso gesto, lo scrub. Ritroverai il punto esatto dove eri.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.istruzione.prima`
- iOS con VoiceOver: Per tornare al testo si usa lo strofinamento a due dita, detto anche scrub: le dita appoggiate sullo schermo, mosse avanti e indietro come una zeta. Ritroverai il punto esatto dove eri.

### `lettore.ritorno.promemoria`
- iOS con VoiceOver: Per tornare al testo, di nuovo lo scrub: due dita, avanti e indietro come una zeta.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.promemoria.prima`
- iOS con VoiceOver: Per tornare al testo, lo strofinamento a due dita, detto anche scrub: avanti e indietro, come una zeta.

### `lettore.ritorno.conferma`
- iOS con VoiceOver: Sei di nuovo nel testo, nel punto di prima. Due contenitori, il testo e i comandi, e lo scrub per passare dall'uno all'altro.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.conferma.prima`
- iOS con VoiceOver: Sei di nuovo nel testo, nel punto di prima. Due contenitori, il testo e i comandi, e per passare dall'uno all'altro lo strofinamento a due dita, detto anche scrub: due dita sullo schermo, mosse avanti e indietro come una zeta.

### `lettore.dimensione.istruzione`
I due tasti della dimensione stanno a destra nella barra, prima la A piccola, poi la A grande, poi l'indicatore della pagina.
- iOS con VoiceOver: Ora la dimensione del testo. Passa ai comandi con lo scrub e attiva «Testo più grande», a destra nella barra, subito dopo «Testo più piccolo». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento, e su un libro lungo ci vuole qualche secondo. Ti avviso io quando ha finito.
- iOS senza VoiceOver: Ora la dimensione del testo. In alto a destra ci sono due tasti con la lettera A, prima la piccola e poi la grande: tocca la A grande. Dopo il tocco aspetta un momento: l'app rielabora e reimpagina il documento, e su un libro lungo ci vuole qualche secondo. Ti avviso io quando ha finito.
- Mac: (niente)

### `lettore.dimensione.istruzione.prima`
- iOS con VoiceOver: Ora la dimensione del testo. Passa ai comandi con lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta, e attiva «Testo più grande», a destra nella barra, subito dopo «Testo più piccolo». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento, e su un libro lungo ci vuole qualche secondo. Ti avviso io quando ha finito.

### `lettore.dimensione.istruzione.fra_i_comandi`
- iOS con VoiceOver: Ora la dimensione del testo. Sei già fra i comandi: attiva «Testo più grande», a destra nella barra, subito dopo «Testo più piccolo». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento, e su un libro lungo ci vuole qualche secondo. Ti avviso io quando ha finito.

### `lettore.dimensione.istruzione_piu_piccolo`
Quando il testo è già alla dimensione più grande: si prova il tasto opposto.
- iOS con VoiceOver: Ora la dimensione del testo. Il tuo testo è già alla dimensione più grande, quindi si prova l'altro tasto: passa ai comandi con lo scrub e attiva «Testo più piccolo», a destra nella barra, subito prima di «Testo più grande». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento. Ti avviso io quando ha finito.
- iOS senza VoiceOver: Ora la dimensione del testo. Il tuo testo è già alla dimensione più grande, quindi si prova l'altro tasto: dei due tasti con la lettera A, in alto a destra, tocca il primo, la A piccola. Dopo il tocco aspetta un momento: l'app rielabora e reimpagina il documento. Ti avviso io quando ha finito.
- Mac: (niente)

### `lettore.dimensione.istruzione_piu_piccolo.prima`
- iOS con VoiceOver: Ora la dimensione del testo. Il tuo testo è già alla dimensione più grande, quindi si prova l'altro tasto: passa ai comandi con lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta, e attiva «Testo più piccolo», a destra nella barra, subito prima di «Testo più grande». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento. Ti avviso io quando ha finito.

### `lettore.dimensione.istruzione_piu_piccolo.fra_i_comandi`
- iOS con VoiceOver: Ora la dimensione del testo. Il tuo testo è già alla dimensione più grande, quindi si prova l'altro tasto. Sei già fra i comandi: attiva «Testo più piccolo», a destra nella barra, subito prima di «Testo più grande». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento. Ti avviso io quando ha finito.

### `lettore.dimensione.promemoria`
Vale per tutti e due i tasti: il promemoria è lo stesso, qualunque tasto abbia chiesto l'istruzione.
- iOS con VoiceOver: Fai lo scrub per passare ai comandi, poi scorri a destra fino ai due tasti della dimensione del testo, e attiva quello che ti ho indicato.
- iOS senza VoiceOver: In alto a destra, tocca uno dei due tasti con la lettera A.
- Mac: (niente)

### `lettore.dimensione.promemoria.prima`
- iOS con VoiceOver: Fai lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta, per passare ai comandi; poi scorri a destra fino ai due tasti della dimensione del testo, e attiva quello che ti ho indicato.

### `lettore.dimensione.promemoria.fra_i_comandi`
- iOS con VoiceOver: Sei fra i comandi: scorri con un dito fino ai due tasti della dimensione del testo, a destra nella barra, e attiva quello che ti ho indicato.

### `lettore.dimensione.conferma`
- iOS: La dimensione è cambiata e il documento è reimpaginato. Alla fine della guida potrai tenerla, o tornare a quella di prima.
- Mac: (niente)

### `lettore.segnalibro.istruzione`
- iOS con VoiceOver: Ora le azioni degli elementi. Torna al testo con lo scrub, poi, su un elemento qualsiasi, apri le azioni e scegli «Aggiungi segnalibro».
- iOS senza VoiceOver: Ora i segnalibri. Tieni premuto il dito su un paragrafo: si apre un menu. Scegli «Aggiungi segnalibro».
- Mac: (niente)

### `lettore.segnalibro.istruzione.prima`
- iOS con VoiceOver: Ora le azioni degli elementi. Torna al testo con lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta; poi, su un elemento qualsiasi, apri le azioni e scegli «Aggiungi segnalibro».

### `lettore.segnalibro.promemoria`
- iOS con VoiceOver: Sul testo, scorri in su o in giù con un dito finché senti «Aggiungi segnalibro», poi tocca due volte. Se senti i nomi dei comandi, sei ancora nella barra: torna al testo con lo scrub.
- iOS senza VoiceOver: Tieni premuto un paragrafo e scegli «Aggiungi segnalibro».
- Mac: (niente)

### `lettore.segnalibro.promemoria.prima`
- iOS con VoiceOver: Sul testo, scorri in su o in giù con un dito finché senti «Aggiungi segnalibro», poi tocca due volte. Se senti i nomi dei comandi, sei ancora nella barra: torna al testo con lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta.

### `lettore.segnalibro.finestra`
Quando si apre la finestra del segnalibro: in cima Annulla a sinistra e Conferma a destra (anche nell'ordine di VoiceOver),
sotto il campo del nome e i tag.
- iOS con VoiceOver: Questa è la finestra del segnalibro. In cima ci sono Annulla, a sinistra, e Conferma, a destra; sotto, il campo del nome e i tag. Nome e tag non sono obbligatori: per salvare il segnalibro, attiva Conferma.
- iOS senza VoiceOver: Questa è la finestra del segnalibro. In cima ci sono Annulla, a sinistra, e Conferma, a destra; sotto, il campo del nome e i tag. Nome e tag non sono obbligatori: tocca Conferma.
- Mac: (niente)

### `lettore.segnalibro.annullato`
- iOS: La finestra si è chiusa senza salvare il segnalibro. Per riprovare: «Aggiungi segnalibro», poi Conferma.
- Mac: (niente)

### `lettore.segnalibro.conferma`
- iOS con VoiceOver: Il segnalibro è salvato. Li ritrovi tutti col pulsante Segnalibri, nella barra dei comandi, prima dei tasti della dimensione del testo. Le sottolineature, invece, per ora sono pensate per chi vede: con VoiceOver i passi importanti si segnano coi segnalibri.
- iOS senza VoiceOver: Il segnalibro è salvato: li ritrovi tutti col pulsante Segnalibri, in alto a destra, subito prima delle due A.
- Mac: (niente)

### `lettore.sottolineatura.istruzione`
Solo senza VoiceOver: con VoiceOver la sottolineatura non è fra le azioni (LAYER2 § 6). La finestra della sottolineatura ha
in cima Annulla a sinistra e Conferma a destra; sotto, le parole del paragrafo da toccare.
- iOS con VoiceOver: (niente)
- iOS senza VoiceOver: Dallo stesso menu puoi sottolineare: tieni premuto un paragrafo e scegli «Aggiungi sottolineatura». Nella finestra che si apre tocca la prima parola e poi l'ultima, e infine Conferma, in cima alla finestra, a destra.
- Mac: (niente)

### `lettore.sottolineatura.promemoria`
- iOS con VoiceOver: (niente)
- iOS senza VoiceOver: Tieni premuto un paragrafo e scegli «Aggiungi sottolineatura».
- Mac: (niente)

### `lettore.sottolineatura.conferma`
- iOS con VoiceOver: (niente)
- iOS senza VoiceOver: La sottolineatura resta sul testo, anche quando riapri il documento.
- Mac: (niente)

### `lettore.nota.istruzione`
- iOS con VoiceOver: Ora le note. Muoviti fino a una nota del documento: al posto della parola «Nota» senti un breve suono, che cambia secondo la lunghezza della nota. Ce n'è una per sezione, dopo il paragrafo che la richiama.
- iOS senza VoiceOver: (niente)
- Mac con VoiceOver: Ora le note. Nel testo, muoviti fino a una nota del documento: al posto della parola «Nota» senti un breve suono, che cambia secondo la lunghezza della nota. Poi torna alla guida.
- Mac senza VoiceOver: (niente)

### `lettore.nota.promemoria`
- iOS con VoiceOver: Scorri a destra o a sinistra con un dito finché senti il suono di una nota.
- iOS senza VoiceOver: (niente)
- Mac con VoiceOver: Nel testo del documento, avanza con Controllo Opzione freccia destra finché senti il suono di una nota.
- Mac senza VoiceOver: (niente)

### `lettore.nota.trovata`
- iOS con VoiceOver: Questa è una nota. Ora, fra le sue azioni, scegli «Vai al testo del richiamo».
- iOS senza VoiceOver: (niente)
- Mac con VoiceOver: Questa è una nota. Ora, fra le sue azioni, scegli «Vai al testo del richiamo»; con la tastiera, lo stesso salto è Comando J.
- Mac senza VoiceOver: (niente)

### `lettore.nota.promemoria_azione`
- iOS con VoiceOver: Sulla nota, scorri in su o in giù con un dito finché senti «Vai al testo del richiamo», poi tocca due volte.
- iOS senza VoiceOver: (niente)
- Mac con VoiceOver: Sulla nota, premi Comando J, oppure apri le azioni con Controllo Opzione Comando Spazio e scegli «Vai al testo del richiamo».
- Mac senza VoiceOver: (niente)

### `lettore.nota.conferma`
- iOS con VoiceOver: Ora sei sulla frase che richiama la nota. Da qui, l'azione «Vai alla nota» riporta alla nota. Con una tastiera, lo stesso salto è Comando J.
- iOS senza VoiceOver: (niente)
- Mac con VoiceOver: Ora sei sulla frase che richiama la nota. Da qui, Comando J riporta alla nota.
- Mac senza VoiceOver: (niente)

### `lettore.nota.conferma.altrove`
Quando la persona ha già lasciato la frase che richiama la nota.
- iOS con VoiceOver: Il salto ti ha portato sulla frase che richiama la nota. Da lì, l'azione «Vai alla nota» riporta alla nota. Con una tastiera, lo stesso salto è Comando J.

### `lettore.titoli`
Solo sul Mac: come si salta fra i titoli. Controllo Comando freccia giù è un tasto dell'app: si dice subito.
- iOS: (niente)
- Mac con VoiceOver: Per saltare da un titolo all'altro c'è la navigazione per titoli di VoiceOver, oppure Controllo Comando freccia giù. Raggiungi un titolo, poi torna alla guida.
- Mac senza VoiceOver: Per saltare da un titolo all'altro usa Controllo Comando freccia giù, o la voce Titolo successivo del menu Lettura. Prova adesso.

### `lettore.titoli.promemoria`
- iOS: (niente)
- Mac con VoiceOver: Nel testo del documento, premi Controllo Opzione Comando H per il titolo successivo, oppure Controllo Comando freccia giù.
- Mac senza VoiceOver: Nella finestra del documento, premi Controllo Comando freccia giù per arrivare al titolo successivo.

### `lettore.titoli.conferma`
- iOS: (niente)
- Mac: Questo è un titolo. Con freccia su, al posto di freccia giù, si va al titolo precedente.

### `lettore.impostazioni`
Solo sul Mac: le Impostazioni. La finestra si apre al centro dello schermo; dall'alto, la granularità, la casella delle note a
voce, la parte Aspetto coi suoi cinque menu (tema, atmosfera, decorazioni, pulsanti, luminosità del testo), il pulsante della
guida, e in fondo la diagnostica per chi sviluppa.
- iOS: (niente)
- Mac: Le Impostazioni si aprono con Comando virgola, in una finestra al centro dello schermo. Dall'alto: la granularità di lettura, cioè quanto testo sta in ogni elemento; la casella che fa annunciare le note con la voce, invece che col suono; la parte Aspetto, dove scegli il tema, l'atmosfera, le decorazioni, i pulsanti e la luminosità del testo; il pulsante che riapre questa guida.

### `lettore.uscita.istruzione`
- iOS con VoiceOver: Abbiamo visto il necessario. Per tornare alla Home, passa ai comandi con lo scrub e attiva Indietro, il primo comando, in alto a sinistra.
- iOS senza VoiceOver: Abbiamo visto il necessario. Per tornare alla Home, tocca Indietro, in alto a sinistra.
- Mac: Abbiamo visto il necessario. Chiudi la finestra del documento con Comando W: torni alla finestra principale.

### `lettore.uscita.istruzione.prima`
- iOS con VoiceOver: Abbiamo visto il necessario. Per tornare alla Home, passa ai comandi con lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta, e attiva Indietro, il primo comando, in alto a sinistra.

### `lettore.uscita.istruzione.fra_i_comandi`
- iOS con VoiceOver: Abbiamo visto il necessario. Sei già fra i comandi: per tornare alla Home attiva Indietro, il primo comando, in alto a sinistra.

### `lettore.uscita.promemoria`
- iOS con VoiceOver: Lo scrub per passare ai comandi; poi, sul primo comando, Indietro, tocca due volte.
- iOS senza VoiceOver: Tocca Indietro, in alto a sinistra.
- Mac: Nella finestra del documento, premi Comando W.

### `lettore.uscita.promemoria.prima`
- iOS con VoiceOver: Lo strofinamento a due dita, detto anche scrub, avanti e indietro come una zeta, per passare ai comandi; poi, sul primo comando, Indietro, tocca due volte.

### `lettore.uscita.promemoria.fra_i_comandi`
- iOS con VoiceOver: Sei fra i comandi: scorri a sinistra con un dito fino al primo, Indietro, e tocca due volte.

### `lettore.uscita.conferma`
- iOS: Ora sei di nuovo nella Home.
- Mac: Ora sei di nuovo nella finestra principale.

## Passo «fine»

### `fine.riepilogo`
Nelle Impostazioni di iPhone e iPad, «Apri la guida di ScaboPDF» è nell'ultima sezione, in fondo.
- iOS con VoiceOver: [warmly] Abbiamo finito. Tre cose da ricordare: nel testo si avanza senza ostacoli; i comandi sono in un contenitore a parte, e ci arrivi con lo scrub; ogni elemento ha le sue azioni. La guida si riapre quando vuoi dalle Impostazioni, in fondo, con «Apri la guida di ScaboPDF».
- iOS senza VoiceOver: [warmly] Abbiamo finito. La guida si riapre quando vuoi dalle Impostazioni, in fondo, con «Apri la guida di ScaboPDF».
- Mac: [warmly] Abbiamo finito. La guida si riapre quando vuoi dal menu Aiuto, o dalle Impostazioni.

### `fine.riepilogo.prima`
- iOS con VoiceOver: [warmly] Abbiamo finito. Tre cose da ricordare: nel testo si avanza senza ostacoli; i comandi sono in un contenitore a parte, e ci arrivi con lo strofinamento a due dita, detto anche scrub, due dita mosse avanti e indietro come una zeta; ogni elemento ha le sue azioni. La guida si riapre quando vuoi dalle Impostazioni, in fondo, con «Apri la guida di ScaboPDF».

### `fine.scelte`
Le scelte finali. Su iPhone e iPad: dall'alto il titolo, la spiegazione, un interruttore per scelta (l'interruttore a destra
della sua frase), in fondo il pulsante «Chiudi la guida». Sul Mac un avviso con la casella e il pulsante. Se il documento della
guida era già nella libreria prima della guida, il suo interruttore (sul Mac la casella) non c'è: al suo posto una frase lo dice;
la frase qui sotto vale nei due casi.
- iOS: Prima di chiudere, scegli che cosa tenere. Sotto la spiegazione, per ogni cosa che puoi tenere, come il documento della guida o la nuova dimensione del testo, c'è una frase con l'interruttore alla sua destra; in fondo, il pulsante Chiudi la guida. Se non scegli nulla, rimetto tutto com'era.
- Mac: Prima di chiudere, scegli che cosa tenere: nella finestra delle scelte, sotto la spiegazione, c'è la casella per tenere il documento della guida, se non era già nella libreria, e in fondo il pulsante Chiudi la guida. Se non scegli nulla, rimetto tutto com'era.

### `fine.saluto`
- tutti: Fatto. Buona lettura.

## Imprevisti

Frasi che la guida dice quando succede qualcosa fuori dal passo: un errore, un'interruzione, l'app riaperta.

### `imprevisto.ripresa`
Dopo un'interruzione (una chiamata, un avviso, l'app in secondo piano).
- tutti: Riprendiamo da dove eravamo.

### `imprevisto.riaperta`
Quando l'app si riapre con la guida a metà e la persona sceglie di riprendere.
- tutti: Riprendiamo la guida da qui.

### `imprevisto.documento_chiuso`
Se il documento della guida si chiude prima del tempo.
- iOS: Il documento della guida si è chiuso. Lo riapro, e riprendiamo da lì.
- Mac: La finestra del documento si è chiusa. La riapro, e riprendiamo da lì.

### `imprevisto.finestra_aperta`
Se si apre una schermata che il passo non chiede (Segnalibri, Cerca nel libro, il selettore del layout, un altro libro).
- iOS: Si è aperta un'altra schermata. Chiudila con Annulla, Chiudi o Indietro, e riprendiamo.
- Mac: (niente)

### `imprevisto.importazione_attesa`
Sul Mac, se al momento di importare il documento della guida la finestra principale ha un foglio aperto o sta già importando un altro file.
- iOS: (niente)
- Mac: Prima di importare il documento della guida aspetto che la finestra principale sia libera: chiudi il foglio che vi è aperto, o lascia finire l'importazione in corso.

### `imprevisto.altra_scheda`
Se, durante i passi della Home, si passa a un'altra scheda. La Home è la prima delle tre schede: sull'iPhone in basso,
sull'iPad in alto; per VoiceOver subito dopo il titolo.
- iPhone con VoiceOver: Ora sei in un'altra scheda. Per continuare la guida torna alla Home: è la prima delle tre schede, subito dopo il titolo, e sullo schermo sta in basso.
- iPad con VoiceOver: Ora sei in un'altra scheda. Per continuare la guida torna alla Home: è la prima delle tre schede, subito dopo il titolo, e sullo schermo sta in alto.
- iPhone senza VoiceOver: Ora sei in un'altra scheda. Per continuare la guida torna alla Home: è la prima delle tre schede, in basso.
- iPad senza VoiceOver: Ora sei in un'altra scheda. Per continuare la guida torna alla Home: è la prima delle tre schede, in alto.
- Mac: (niente)

### `imprevisto.voiceover_spento`
- iOS: VoiceOver si è spento: la guida continua senza. Da qui ti dico dove toccare.
- Mac: VoiceOver si è spento: la guida continua senza.

### `imprevisto.voiceover_acceso`
- iOS: VoiceOver è acceso: da qui non gli parlo mai sopra.
- Mac: VoiceOver è acceso: da qui parlo quando premi Ascolta nella finestra della guida.

### `imprevisto.uscita`
Quando la persona esce dalla guida a metà.
- iOS: La guida si chiude. Puoi riaprirla quando vuoi dalle Impostazioni, nell'ultima sezione.
- Mac: La guida si chiude. Puoi riaprirla quando vuoi dal menu Aiuto.
