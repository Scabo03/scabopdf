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
- Fra parentesi quadre i tag di ElevenLabs: cambiano il tono della voce, non si leggono e non compaiono nel testo che si
  vede. Uno solo, [warmly], al saluto e alla chiusura.
- Le righe senza trattino (come questa) sono note per chi legge: l'app e lo strumento le ignorano.

Le scelte di scrittura (dal maintainer, 14 dicembre 2026):

- Tono neutro, professionale e paziente, anche davanti agli errori; niente frasi che rassicurano dall'alto («va tutto
  bene», «nessun problema») né complimenti. Frasi brevi, il «tu», forme che valgono per chiunque.
- Chi usa VoiceOver i suoi comandi li conosce: la prima istruzione nomina l'azione («passa all'elemento successivo», «apri le
  azioni», «attiva») senza spiegare gesti o tasti. Gesti e combinazioni di tasti di VoiceOver si dicono solo nei promemoria e
  negli aiuti, cioè dopo un errore, un silenzio o un'incertezza. Lo strofinamento a due dita, invece, si spiega per intero
  dalla prima volta. I tasti dell'app (Comando J, Comando W, Controllo Comando freccia giù…) si dicono sempre: non si
  possono indovinare.
- Stabilità della voce (lo strumento di generazione la sceglie dal nome della frase): 0,25 per il saluto e la chiusura
  (`benvenuto.saluto`, `fine.riepilogo`, `fine.saluto`), 0,35 per le conferme (i nomi che finiscono con `.conferma`, e
  `importa.aperto`), 0,5 per tutto il resto (istruzioni, promemoria, aiuti, imprevisti).

## Passo «benvenuto»

All'avvio della guida, dalla Home. Nessuna azione attesa.

### `benvenuto.saluto`
- tutti: [warmly] Ti do il benvenuto in ScaboPDF. Sono la guida: in pochi minuti ti mostro com'è fatta l'app e ti faccio provare le cose più importanti, su un documento scritto apposta.

### `benvenuto.comandi`
- iOS con VoiceOver: Parlo solo quando VoiceOver ha finito, e prima di andare avanti aspetto il tuo passo. Un doppio tocco con due dita mi fa tacere, o ripetere l'ultima istruzione. Il testo di quello che dico è anche in fondo allo schermo, con i pulsanti Ripeti ed Esci dalla guida.
- iOS senza VoiceOver: Prima di andare avanti aspetto il tuo passo. In fondo allo schermo trovi il testo di quello che dico, con i pulsanti Ripeti ed Esci dalla guida.
- Mac con VoiceOver: Sul Mac la guida sta in una piccola finestra a parte, «Guida di ScaboPDF». Con VoiceOver parlo quando premi Ascolta in quella finestra; quando fai una prova in un'altra finestra, VoiceOver ti avvisa a fatto compiuto. Alla guida torni con Comando Opzione G.
- Mac senza VoiceOver: Sul Mac la guida sta in una piccola finestra a parte, «Guida di ScaboPDF», con il testo di quello che dico e i pulsanti Ascolta ed Esci dalla guida. Alla guida torni quando vuoi con Comando Opzione G.

## Passo «home»

La Home, descritta dall'alto in basso.

### `home.panoramica`
- iPhone con VoiceOver: Siamo nella Home. VoiceOver la legge dall'alto: prima il titolo, poi le tre schede, Home, Ricerca e Impostazioni, poi i comandi, Tag e Importa un documento, infine il contenuto: i Recenti, cioè i libri aperti da poco, e i Workspaces, le raccolte dove ordini i tuoi libri. Dopo ogni libro e ogni workspace c'è il suo pulsante Opzioni.
- iPad con VoiceOver: Siamo nella Home. VoiceOver la legge dall'alto: prima il titolo, poi le tre schede, Home, Ricerca e Impostazioni, poi i comandi, Tag, Affianca due documenti e Importa un documento, infine il contenuto: i Recenti, cioè i libri aperti da poco, e i Workspaces, le raccolte dove ordini i tuoi libri. Dopo ogni libro e ogni workspace c'è il suo pulsante Opzioni.
- iPhone senza VoiceOver: Siamo nella Home. In basso ci sono le tre schede: Home, Ricerca e Impostazioni. In alto, il pulsante Tag e il pulsante più, che importa un documento. Al centro, i Recenti, cioè i libri aperti da poco, e i Workspaces, le raccolte dove ordini i tuoi libri. Il pulsante con i tre puntini, accanto a ogni voce, apre le sue opzioni.
- iPad senza VoiceOver: Siamo nella Home. In alto al centro ci sono le tre schede: Home, Ricerca e Impostazioni. In alto a sinistra, i pulsanti Tag e Affianca due documenti; a destra, il pulsante più, che importa un documento. Al centro, i Recenti, cioè i libri aperti da poco, e i Workspaces, le raccolte dove ordini i tuoi libri. Il pulsante con i tre puntini, accanto a ogni voce, apre le sue opzioni.
- Mac: La finestra principale si chiama ScaboPDF. In alto ci sono i pulsanti Importa un documento e Modelli e officina, poi l'elenco dei tuoi libri, dal più recente. Un libro si apre con Invio. Gli stessi comandi stanno nei menu Archivio, Libro, Lettura e Finestra.

### `home.importa.istruzione`
Solo con VoiceOver su iPhone e iPad: si aspetta che il cursore di VoiceOver arrivi su «Importa un documento».
- iOS con VoiceOver: Proviamo a trovare un comando. Muoviti fra gli elementi finché VoiceOver dice «Importa un documento», e fermati lì, senza attivarlo.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `home.importa.promemoria`
- iOS con VoiceOver: Cerca «Importa un documento» scorrendo a destra con un dito, un elemento alla volta. Se l'hai superato, torna indietro scorrendo a sinistra.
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

### `home.importa.aperto`
Se la scelta dei file si apre durante la guida.
- iOS: Si è aperta la scelta dei file, che per la guida non serve. Chiudila con Annulla, e riprendiamo.
- Mac: (niente)

### `home.modelli`
Solo sul Mac: il cenno alla finestra in più.
- iOS: (niente)
- Mac: Nel menu Finestra c'è anche Modelli e officina, con Comando Maiuscole M: lì si scaricano i modelli che leggono le scansioni e si preparano letture migliori da mandare all'iPad. Per la guida non serve aprirla.

## Passo «importazione»

La guida importa il suo documento con la catena vera, come ogni PDF.

### `importa.annuncio`
- iOS con VoiceOver: Ora importo il documento della guida. Passa dalla stessa elaborazione di ogni PDF: senti l'avanzamento, poi il documento si apre da solo. Tu non devi fare nulla.
- iOS senza VoiceOver: Ora importo il documento della guida. Passa dalla stessa elaborazione di ogni PDF: vedi l'avanzamento, poi il documento si apre da solo.
- Mac: Ora importo il documento della guida. Passa dalla stessa elaborazione di ogni PDF, poi si apre in una finestra sua.

### `importa.aperto`
- iOS con VoiceOver: Il documento è aperto, e sei dentro il testo.
- iOS senza VoiceOver: Il documento è aperto.
- Mac: Il documento è aperto, nella sua finestra.

### `importa.errore`
- tutti: Il documento della guida non si è potuto preparare. La guida si chiude: puoi riaprirla più tardi dalle Impostazioni.

## Passo «lettura»

Dentro il documento della guida.

### `lettore.scorri.istruzione`
- iOS con VoiceOver: Qui passi da un elemento all'altro del testo: titoli, paragrafi, note. Prova ad avanzare di due o tre elementi, e ascolta.
- iOS senza VoiceOver: Per leggere, scorri il testo verso l'alto con un dito. Prova adesso.
- Mac con VoiceOver: Il documento ha una finestra sua, e dentro un gruppo solo: «Testo del documento». Interagisci col gruppo e prova a muoverti di qualche elemento; poi torna alla guida.
- Mac senza VoiceOver: Nella finestra del documento ogni riga è un elemento: con le frecce su e giù passi da uno all'altro. Prova adesso.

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
Solo con VoiceOver su iPhone e iPad: la spiegazione dei contenitori separati.
- iOS con VoiceOver: Ora la cosa più importante. Nel testo non incontri mai un pulsante: i comandi stanno in un altro contenitore, separato dal testo, e da qui non si raggiungono. Non è una dimenticanza: così puoi leggere un libro intero senza inciampare nei comandi.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.istruzione`
Lo strofinamento si spiega per intero già dalla prima volta.
- iOS con VoiceOver: Per passare ai comandi si usa lo strofinamento a due dita: appoggia due dita sullo schermo e muovile avanti e indietro, veloci, come a disegnare una zeta. È il gesto che in altre app torna indietro.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.promemoria`
- iOS con VoiceOver: Lo strofinamento: due dita sullo schermo, mosse avanti e indietro come una zeta.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.aiuto`
- iOS con VoiceOver: Il gesto nel dettaglio: due dita appoggiate, tre movimenti rapidi, destra, sinistra, destra, senza staccarle dallo schermo. Se VoiceOver dice il nome di un elemento, le dita si sono staccate: riprova da capo.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.scorrimento`
Se, invece dello strofinamento, la persona scorre nel testo.
- iOS con VoiceOver: Quello era uno scorrimento: il cursore si è spostato nel testo, ma il contenitore è sempre lo stesso. Per i comandi serve lo strofinamento: due dita, avanti e indietro come una zeta.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.zeta.conferma`
- iPhone con VoiceOver: Ora sei nella barra dei comandi: Indietro, il selettore del layout, Cerca nel libro, Segnalibri e i due tasti della dimensione del testo. Da qui, avanzando, non torni nel testo.
- iPad con VoiceOver: Ora sei nella barra dei comandi: Indietro, il selettore del layout, Cerca nel libro, Affianca, Segnalibri e i due tasti della dimensione del testo. Da qui, avanzando, non torni nel testo.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.istruzione`
- iOS con VoiceOver: Per tornare al testo si usa lo stesso gesto, lo strofinamento a due dita. Ritroverai il punto esatto dove eri.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.promemoria`
- iOS con VoiceOver: Per tornare al testo, di nuovo lo strofinamento: due dita, avanti e indietro come una zeta.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.ritorno.conferma`
- iOS con VoiceOver: Sei di nuovo nel testo, nel punto di prima. Due contenitori, il testo e i comandi, e lo strofinamento per passare dall'uno all'altro.
- iOS senza VoiceOver: (niente)
- Mac: (niente)

### `lettore.dimensione.istruzione`
- iOS con VoiceOver: Ora la dimensione del testo. Passa ai comandi con lo strofinamento e attiva «Testo più grande». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento, e su un libro lungo ci vuole qualche secondo. Ti avviso io quando ha finito.
- iOS senza VoiceOver: Ora la dimensione del testo. In alto ci sono due tasti con la lettera A: tocca quello con la A grande. Dopo il tocco aspetta un momento: l'app rielabora e reimpagina il documento, e su un libro lungo ci vuole qualche secondo. Ti avviso io quando ha finito.
- Mac: (niente)

### `lettore.dimensione.istruzione_piu_piccolo`
Quando il testo è già alla dimensione più grande: si prova il tasto opposto.
- iOS con VoiceOver: Ora la dimensione del testo. Il tuo testo è già alla dimensione più grande, quindi si prova l'altro tasto: passa ai comandi con lo strofinamento e attiva «Testo più piccolo». Dopo, aspetta un momento: l'app rielabora e reimpagina il documento. Ti avviso io quando ha finito.
- iOS senza VoiceOver: Ora la dimensione del testo. Il tuo testo è già alla dimensione più grande, quindi si prova l'altro tasto: in alto, tocca quello con la A piccola. Dopo il tocco aspetta un momento: l'app rielabora e reimpagina il documento. Ti avviso io quando ha finito.
- Mac: (niente)

### `lettore.dimensione.promemoria`
- iOS con VoiceOver: Fai lo strofinamento a due dita per passare ai comandi, poi scorri a destra fino a «Testo più grande» e tocca due volte.
- iOS senza VoiceOver: In alto, tocca uno dei due tasti con la lettera A.
- Mac: (niente)

### `lettore.dimensione.conferma`
- iOS: La dimensione è cambiata e il documento è reimpaginato. Alla fine della guida potrai tenerla, o tornare a quella di prima.
- Mac: (niente)

### `lettore.segnalibro.istruzione`
- iOS con VoiceOver: Ora le azioni degli elementi. Torna al testo con lo strofinamento, poi, su un elemento qualsiasi, apri le azioni e scegli «Aggiungi segnalibro».
- iOS senza VoiceOver: Ora i segnalibri. Tieni premuto il dito su un paragrafo: si apre un menu. Scegli «Aggiungi segnalibro».
- Mac: (niente)

### `lettore.segnalibro.promemoria`
- iOS con VoiceOver: Sul testo, scorri in su o in giù con un dito finché senti «Aggiungi segnalibro», poi tocca due volte. Se senti i nomi dei comandi, sei ancora nella barra: torna al testo con lo strofinamento.
- iOS senza VoiceOver: Tieni premuto un paragrafo e scegli «Aggiungi segnalibro».
- Mac: (niente)

### `lettore.segnalibro.finestra`
Quando si apre la finestra del segnalibro.
- iOS con VoiceOver: Questa è la finestra del segnalibro: puoi dargli un nome e scegliere dei tag, ma non è obbligatorio. Per salvarlo, attiva Conferma.
- iOS senza VoiceOver: Puoi dare un nome al segnalibro e scegliere dei tag, ma non è obbligatorio. Tocca Conferma, in alto a destra.
- Mac: (niente)

### `lettore.segnalibro.annullato`
- iOS: La finestra si è chiusa senza salvare il segnalibro. Per riprovare: «Aggiungi segnalibro», poi Conferma.
- Mac: (niente)

### `lettore.segnalibro.conferma`
- iOS con VoiceOver: Il segnalibro è salvato. Li ritrovi tutti col pulsante Segnalibri, nella barra dei comandi. Le sottolineature, invece, per ora sono pensate per chi vede: con VoiceOver i passi importanti si segnano coi segnalibri.
- iOS senza VoiceOver: Il segnalibro è salvato: li ritrovi tutti col pulsante Segnalibri, in alto.
- Mac: (niente)

### `lettore.sottolineatura.istruzione`
Solo senza VoiceOver: con VoiceOver la sottolineatura non è fra le azioni (LAYER2 § 6).
- iOS con VoiceOver: (niente)
- iOS senza VoiceOver: Dallo stesso menu puoi sottolineare: tieni premuto un paragrafo, scegli «Aggiungi sottolineatura», tocca la prima parola e poi l'ultima, e infine Conferma.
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
- iOS con VoiceOver: Ora le note. Muoviti fino a una nota del documento: al posto della parola «Nota» senti un breve suono, che cambia secondo la lunghezza della nota. Ce n'è una per sezione.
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
Solo sul Mac: le Impostazioni di lettura.
- iOS: (niente)
- Mac: Le Impostazioni, con Comando virgola, scelgono la granularità di lettura, cioè quanto testo sta in ogni elemento, e se le note si annunciano con la voce invece che col suono.

### `lettore.uscita.istruzione`
- iOS con VoiceOver: Abbiamo visto il necessario. Per tornare alla Home, passa ai comandi con lo strofinamento e attiva Indietro.
- iOS senza VoiceOver: Abbiamo visto il necessario. Per tornare alla Home, tocca Indietro, in alto a sinistra.
- Mac: Abbiamo visto il necessario. Chiudi la finestra del documento con Comando W: torni alla finestra principale.

### `lettore.uscita.promemoria`
- iOS con VoiceOver: Lo strofinamento a due dita per passare ai comandi; poi, sul primo comando, Indietro, tocca due volte.
- iOS senza VoiceOver: Tocca Indietro, in alto a sinistra.
- Mac: Nella finestra del documento, premi Comando W.

### `lettore.uscita.conferma`
- iOS: Ora sei di nuovo nella Home.
- Mac: Ora sei di nuovo nella finestra principale.

## Passo «fine»

### `fine.riepilogo`
- iOS con VoiceOver: [warmly] Abbiamo finito. Tre cose da ricordare: nel testo si avanza senza ostacoli; i comandi sono in un contenitore a parte, e ci arrivi con lo strofinamento a due dita; ogni elemento ha le sue azioni. La guida si riapre quando vuoi dalle Impostazioni.
- iOS senza VoiceOver: [warmly] Abbiamo finito. La guida si riapre quando vuoi dalle Impostazioni.
- Mac: [warmly] Abbiamo finito. La guida si riapre quando vuoi dal menu Aiuto, o dalle Impostazioni.

### `fine.scelte`
- tutti: Prima di chiudere, scegli che cosa tenere: il documento della guida e, se l'hai cambiata, la dimensione del testo. Se non scegli nulla, rimetto tutto com'era.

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
Se, durante i passi della Home, si passa a un'altra scheda.
- iOS: Ora sei in un'altra scheda. Torna alla Home per continuare la guida.
- Mac: (niente)

### `imprevisto.voiceover_spento`
- iOS: VoiceOver si è spento: la guida continua senza. Da qui ti dico dove toccare.
- Mac: VoiceOver si è spento: la guida continua senza.

### `imprevisto.voiceover_acceso`
- iOS: VoiceOver è acceso: da qui parlo solo quando VoiceOver ha finito.
- Mac: VoiceOver è acceso: da qui parlo quando premi Ascolta nella finestra della guida.

### `imprevisto.uscita`
Quando la persona esce dalla guida a metà.
- iOS: La guida si chiude. Puoi riaprirla quando vuoi dalle Impostazioni.
- Mac: La guida si chiude. Puoi riaprirla quando vuoi dal menu Aiuto.
