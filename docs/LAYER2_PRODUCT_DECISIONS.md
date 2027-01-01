# ScaboPDF Layer 2 — Decisioni di prodotto

> **Nota del 12 dicembre 2026.** La testata qui sotto è quella della versione 0.4 di maggio 2026 e resta per storia. Da allora il
> documento è il documento di prodotto in uso, aggiornato giro per giro: le decisioni numerate del maintainer arrivano alla 52 (22
> dicembre 2026, § 12.16); l'app è in Swift e UIKit, per iPad e per Mac; `ARCHITECTURE.md` e `SPECS.md` sono storici (salvo `SPECS.md` § A, l'identità visiva, riscritto il 20 dicembre) e lo stato del
> progetto sta in `CARRYOVER.md` (la mappa dei documenti è `INDICE.md`).
>
> Versione 0.4 (sessione fulcro 10, maggio 2026 — aggiunta sezione Libreria, organizzazione e importazione)
> Stato: documento di lavoro in evoluzione, da riversare a Code quando le decisioni di prodotto saranno mature per la prima sessione di sviluppo Layer 2.
> Sostituisce nulla: affianca SPECS.md, ARCHITECTURE.md, CARRYOVER.md, CLAUDE.md, handout della chat fulcro corrente.
>
> Cambiamenti rispetto alla v0.3:
> - Nuova sezione 12 (**Libreria, organizzazione e importazione**): navigazione a tab in basso (Home, Ricerca, Impostazioni); struttura della Home con Recenti e Workspaces; contenitori a tre livelli (workspace → cartella → sottocartella → file); meccanismo delle opzioni sempre via tasto a tre puntini; assenza della funzione Condividi per ragioni di copyright; modello dei dati con archivio e collocazioni distinte ("Aggiungi file" duplica la collocazione, "Sposta" no, file unico con dati personali unici); eliminazione su due livelli (collocazione vs archivio, eliminazione definitiva solo dal tab Ricerca); importazione con tasto +, schermata bloccante con avanzamento e stima del tempo; comunicazione chiara dei problemi e referto di elaborazione permanente per file; correzione assistita e soglia di fallibilità basata sul divario di contenuto; sincronizzazione iCloud.
> - Sezione 13 (Ricerca testuale) ampliata con il dettaglio del tab Ricerca a contenuto pieno e le deleghe a Code.
> - Sezione 15.2 aggiornata: chiusura del workflow di importazione, elenco delle questioni esplicitamente rinviate a Code (filtri Ricerca, meccanica iCloud — quest'ultima alla fase Code su Mac, modalità tecniche di importazione, correzione assistita e soglia, collocazione della pipeline Layer 1).
> - Rinumerazione: Ricerca testuale 12→13, Cornice legale 13→14, Punti aperti 14→15, Riferimenti 15→16.
>
> Storia versioni precedenti: v0.3 split screen e principio di riapertura; v0.2 scarto Apparato Critico, Layout Audiolibro come estensione futura, specifica completa Dottrina Inline, correzione da "quattro regimi acustici A/B/C/D" a sei regimi; v0.1 prima stesura (principi, architettura interfaccia, numerazione pagine, segnalibri e tag, sottolineature, Lettura Continua, Consultazione Rapida).

---

## 0-bis. Principio di collocazione app-vs-officina (l'utente senza Mac)

> Decisione di prodotto permanente introdotta il 2026-08-11 (quarto giro
> ultrafocus). Vale da qui in avanti su tutto il progetto e per chiunque ci
> lavorerà dopo. Il quadro d'insieme operativo è in
> `docs/MAPPA_DIVISIONE_LAVORO.md`.

Una parte degli utenti di ScaboPDF non avrà mai un Mac, quindi non avrà mai
l'ultrafocus (la rielaborazione Mac-side con modello locale). Ne segue che
**mandare un difetto all'officina macOS non è una scelta neutra**: è una cura che
esiste solo per una parte dell'utenza. Il criterio di collocazione di un difetto
cambia di conseguenza: non si sceglie più soltanto *dove il difetto si risolve
meglio*, ma si pesa anche *quanti utenti restano scoperti* da quella scelta.

Le regole, in ordine di precedenza:

1. **La regola d'oro resta intatta.** Nel dubbio non si tocca. Una pezza che
   rovina materiali genuini è inaccettabile **anche se servirebbe molti utenti**.
2. **A parità di sicurezza, la via on-device batte l'officina.** Una cura
   parziale ma prudente che gira su ogni telefono può valere più di una cura
   completa che richiede una macchina che l'utente non possiede.
3. **All'officina si va per necessità, non per comodità.** Ciò che resta
   Mac-side deve restarci perché non esiste alternativa sicura on-device (per
   esempio: il frutto è testo nuovo protetto da copyright, o il giudizio è
   irriducibilmente semantico e misurato tale), non perché l'officina è comoda
   per chi sviluppa.

Conseguenza operativa: ogni volta che una sessione valuta se un difetto sia
«materia dell'officina», deve chiedersi esplicitamente se esista una via
on-device parziale ma sicura, e — se esiste — preferirla. Diverse voci date per
acquisite all'officina si sono rivelate, alla prova, collocate lì per prudenza e
non per irriducibilità (il salvataggio same-page delle false note, la ricucitura
delle citazioni datate, la soppressione dei falsi «Nota.», e — come progetto —
l'interfoliazione a due colonne dei codici): sono tornate, o torneranno,
on-device. Il conto onesto «quanto è irriducibile vs quanto è prudenza» va tenuto
aggiornato nella mappa.

## 0-ter. Cure per capacità e cure mirate dichiarate (decisione del 2026-11-06)

> Decisione di prodotto del maintainer, all'apertura del giro «cure mirate per lo
> studio» (2026-11-06). Il registro e il metodo sono in `docs/CURE_MIRATE.md`.

La classificazione di ScaboPDF è fondata per **capacità**: una regola si accende
per un segnale che il documento porta (tipografia, geometria, struttura), mai per
il nome di un libro, e vale per ogni documento che porta quel segnale. Questo resta
il principio. Accanto ad esso il maintainer ammette un'eccezione stretta, per lo
studio quotidiano:

1. **Sono ammesse cure temporanee mirate su singoli documenti di studio del
   maintainer**, accese solo dall'**impronta del contenuto** del documento (lo
   SHA-256 dei byte del file, la stessa `sourceSha256` dell'identità del libro).
   Dove l'impronta non coincide, la regola non viene nemmeno eseguita: la lettura
   di **ogni altro file resta identica al byte**.
2. **Ogni cura mirata è dichiarata in un registro unico**, nella catena condivisa
   (uguale per iPad, iPhone e Mac), con il motivo, i documenti a cui si applica per
   etichetta neutra (mai il nome del file d'origine, mai parole del libro) e la
   **condizione per toglierla**: quando una cura per capacità la copre, oppure
   quando la lettura preparata dal Mac la rende superflua.
3. **La cura per capacità resta il principio; la cura mirata è un'eccezione
   dichiarata**, per lo studio quotidiano. Una cura mirata che si riveli sicura e
   generale non si allarga al corpus nel giro che la scopre: si propone fra le
   decisioni per il maintainer, e diventa cura per capacità solo con le sue reti.

Conseguenze. Le regole mirate si scrivono con geometria, tipografia, posizioni e
forme generali, mai con parole, titoli o frasi del libro: dove serve un dato del
libro, sta nel laboratorio, non nel repo. La lettura dei documenti curati cambia,
quindi l'offerta «Lettura migliore disponibile» (§ 12.13) si propone **solo a
loro**, e le loro annotazioni restano al loro posto o diventano «da ricollocare»
(§ 12.14), mai spostate in silenzio.

**Decisioni del maintainer sulle tre proposte del giro «cure mirate per lo studio»**
(registrate il 2026-11-06 sera, all'apertura del giro «rifiniture e cure per
capacità», livello di verifica pieno):

1. **Sì alla cura per capacità dei titoli in grassetto alla taglia del corpo delle
   dispense scritte con Word**, con una **firma di documento** che dichiari quando
   si accende e la rete sull'intero corpus. Se sulla dispensa di studio la cura per
   capacità dà la stessa lettura della regola mirata, la regola mirata si toglie dal
   registro (`docs/CURE_MIRATE.md`), e lo si dichiara; se dà una lettura diversa, la
   regola mirata resta e se ne spiega il perché.
2. **Sì alla cura per capacità sull'iPad dei difetti del volume «ignoto C»** (la
   prova alla cieca del giro precedente), in questo stesso giro, a partire dai
   titoli di capitolo scartati come testatine (testo perso). Le cure devono reggere
   per la **forma del difetto**, non per il libro: una cura che funzionasse solo su
   quel volume sarebbe una cura mirata, e andrebbe nel registro o non si farebbe.
3. **No, per ora, all'estensione dell'innesto del Mac**: prima le cure sull'iPad
   (§ 0-bis).

Nello stesso giro, prima delle cure per capacità, le due cure mirate esistenti si
**rifiniscono** (diagnosi completata contro la pagina, regole mirate nuove sempre
accese solo dall'impronta): la rielaborazione si offre di nuovo ai due documenti di
studio, e solo a loro, e la lettura di ogni altro volume resta identica al byte.

**Le cure per capacità del giro (build 64, livello di cure 64).** Ognuna è descritta
per forma, senza parole dei libri, e regge sul banco dei 52 volumi e sui tre volumi di
studio, con iOS 26.5 e 27 (ogni differenza giudicata contro la pagina, nessuna
regressione):

1. **Il titolo che la testatina ripete non è mobilia** (testo perso). Un titolo di
   capitolo stampato in grande in cima alla pagina d'apertura e ripetuto in piccolo
   come testatina sulle pagine seguenti cadeva col canale delle righe ricorrenti.
   Ora un'occorrenza molto più grande della taglia tipica delle altre (almeno una
   volta e un quarto, e almeno il corpo più un punto e mezzo), rara fra le occorrenze
   (al più una su tre), resta testo; le testatine restano mobilia. Si contano solo le
   righe con lettere vere.
2. **I titoli in grassetto alla taglia del corpo delle dispense Word** (decisione 1):
   capacità con la sua firma (`WordBoldTitles.swift`: produttore o creatore Word,
   grassetto solo su righe intere, righe in grassetto poche). Sulla dispensa di studio
   dà la stessa lettura della regola mirata, al byte, su entrambe le generazioni: la
   regola mirata si è tolta dal registro. Sul banco la firma non si accende su nessun
   volume.
3. **Il titolo di sezione isolato da stacchi** (`IsolatedSectionTitles.swift`): una
   riga alla taglia del corpo, corta, al bordo sinistro della colonna, staccata da
   almeno 2,2 passi di riga sopra e 1,6 sotto, seguita da un capoverso rientrato,
   diventa un titolo; la calibrazione (passo, colonna, rientro) si misura sul libro.
   Fuori dai monotipografici e dai rami con regole proprie.
4. **Le note di chiusura col salto al richiamo**: un blocco di note numerate 1…k
   (almeno 3) senza alcun legame riceve il salto solo dove il richiamo attaccato è
   unico nel tratto di testo che lo precede, in ordine (§ 7.12: nessun legame
   inventato). E **le note coi numeri in una colonna a parte**, che il lettore di
   sistema emette prima dei loro testi, si rimettono nell'ordine della pagina. Per la
   nota letta in linea il richiamo si cerca anche oltre gli ultimi 400 caratteri del
   pezzo di corpo che la precede (il richiamo nella prima frase di un pezzo lungo, o
   attaccato a un anno), solo se è **unico** nel pezzo e se la nota è **in sequenza**
   con la nota vicina (la precedente è la n−1 o la seguente la n+1): sul banco 406
   legami nuovi, tutti veri contro il PDF (386 col verificatore, 20 a vista), nessun
   legame perso; un pezzo di nota che comincia con una data non si lega.
5. **Le figure ricorrenti per contenuto**: due figure nella stessa posizione su più
   pagine non contano più come arredo ripetuto se sono diverse in tutto quello che se
   ne misura (le lettere che contengono e gli oggetti dipinti); un logo, una testata o
   una filigrana disegnata sopra il testo restano arredo. Nel dubbio resta arredo.
6. **Il trattino morbido seguito da uno spazio** (solo iOS 26.5): il lettore di sistema
   aggiungeva uno spazio dopo il trattino morbido, e la parola si leggeva spezzata in
   due; lo spazio si toglie quando segue una lettera. Nessuna lettera cambia.

L'offerta «Lettura migliore disponibile» della cura 64 va a **tutti e soli** i libri la
cui lettura cambia, per quanto si sa senza rielaborarli (§ 12.13).

## 1. Identità del progetto e scopo del documento

### 1.1 Identità del progetto

ScaboPDF è un'app iOS e iPadOS di lettura accessibile VoiceOver di documenti giuridici e accademici italiani, sviluppata da Luca "Scabo" Scabini, studente di giurisprudenza cieco totale. La sua ragione costitutiva è risolvere il problema dell'inaccessibilità sostanziale dei PDF giuridici italiani, problema che si manifesta in due forme convergenti: assenza di struttura accessibile nei file (PDF non taggati), e comportamento difettoso delle app di lettura PDF esistenti (Adobe Acrobat, PDF Expert) con VoiceOver, in particolare nel cambio pagina dove VoiceOver aggancia elementi di interfaccia accessoria invece del contenuto.

ScaboPDF non è un visualizzatore PDF con accessibilità migliorata. È un convertitore PDF che produce un'esperienza di lettura nativa, indipendente dal layout originale del file di partenza. Il PDF è il formato di ingresso, non il formato di visualizzazione.

L'architettura del progetto si articola in tre Layer.

Il Layer 1 è la pipeline Python di estrazione e classificazione del contenuto del documento. Estrae il testo da PDF (tramite tredici plugin specializzati per editori e tipi di documento diversi), da XML Akoma Ntoso di Normattiva, e da EPUB IPZS dell'Istituto Poligrafico e Zecca dello Stato. Produce in uscita un documento JSON normalizzato che rappresenta semanticamente il contenuto, indipendentemente dal layout grafico originale. Il Layer 1 è sostanzialmente completo come da CARRYOVER versione 2.35: schema JSON stabile alla versione 0.7.0, sessantasei baseline di regressione byte-per-byte verdi, un solo debt formale residuo strategicamente rinviato.

Il Layer 2 è l'applicazione mobile iOS e iPadOS che consuma il JSON 0.7.0 prodotto dal Layer 1 e lo rende esperienza accessibile VoiceOver. È implementata in React Native con moduli Swift nativi per le funzionalità di accessibilità più specifiche (in particolare `UIAccessibilityReadingContent` per il rendering del contenuto lungo paginato). Lo sviluppo del Layer 2 non è ancora iniziato: questa apertura coincide con l'inizio del lavoro di prodotto necessario per arrivare alla prima sessione di sviluppo Layer 2 con un pacchetto di decisioni sufficientemente solido.

> **Nota di allineamento (2026-06-13).** Il riferimento a «React Native con moduli Swift nativi» di questo § 1.1 è **storicamente superato**: il Layer 2 è ora un'app **Swift/UIKit puro** (target `ScaboApp` + libreria `ScaboCore`), come governato da `docs/SWIFT_MIGRATION_PLAN.md`; lo sviluppo è iniziato (reading view "Lettura Continua" costruita, build 5 su TestFlight). La specifica di **comportamento** di questo documento — principi di accessibilità, Layout, sistema note, vincoli VoiceOver — **resta interamente vincolante**: cambia solo la tecnologia con cui la si realizza (lo stesso caveat è in `CLAUDE.md`). L'approccio acustico del Layout 4 segue i **sei regimi di lunghezza** del § 10.4, non i quattro regimi A/B/C/D di `SPECS.md`.

Il Layer 3 sarà la differenziazione acustica dei contenuti tramite voci sintetiche specifiche e segnali acustici discreti (integrazioni ElevenLabs e StableAudio già disponibili come abbonamenti utente), come upgrade della versione base dell'app. È rinviato al post-MVP.

### 1.2 Scopo di questo documento

Questo documento raccoglie le decisioni di prodotto consolidate nella chat fulcro 10, dedicata all'apertura del lavoro di prodotto Layer 2. Si concentra sulle scelte strutturali che governeranno il comportamento dell'app dal punto di vista dell'utente — accessibilità VoiceOver, navigazione, organizzazione dei Layout di output, gestione di segnalibri e sottolineature, integrazione con servizi esterni.

Non è un documento tecnico di architettura informatica (per quello esiste ARCHITECTURE.md), non sostituisce le specifiche di prodotto generali (per quelle esiste SPECS.md), e non è una guida implementativa per Code (per quella Code troverà il suo modo migliore di sedimentare le decisioni nel repository, quando il momento arriverà). È invece il punto di riferimento per i ragionamenti di prodotto del Layer 2, e funge da memoria della sessione fulcro corrente in caso di passaggio a una chat successiva.

Il documento è scritto in prosa piena, senza abbreviazioni e senza assumere conoscenze tecniche o informatiche. Pensato per essere riletto a distanza di tempo dal maintainer (utente cieco totale, non sviluppatore) e per essere consegnato a Code quando il momento dell'implementazione arriverà.

---

## 2. Principi generali e vincoli inderogabili

### 2.1 Accessibilità totale come scelta architetturale

L'accessibilità VoiceOver di ScaboPDF non è un livello aggiunto sopra un'applicazione concepita per utenti vedenti, ma è la struttura stessa dell'applicazione. Questo principio si manifesta in due conseguenze pratiche.

Prima conseguenza: ogni elemento dell'interfaccia, qualunque sia la sua importanza percepita, deve esporre una resa VoiceOver completa. Un pulsante senza etichetta accessibile, un'icona senza descrizione, un controllo senza valore esposto, costituiscono bug critici di pari severità rispetto a un crash dell'applicazione. Questo vincolo deriva direttamente dalla sezione 0 di SPECS.md, ed è inderogabile.

Seconda conseguenza: il design dell'applicazione segue un principio bi-modale di compatibilità. Ogni elemento ha una resa accessibile (etichetta VoiceOver, descrizione estesa, hint) e una resa visiva (testo leggibile, icona, layout), e nessuna delle due viene sacrificata per l'altra. L'app sarà usata anche da utenti vedenti — colleghi, professori, persone con cui il maintainer condivide documenti — e da utenti con disabilità diverse dalla cecità. Ogni controllo deve essere ugualmente chiaro nelle due modalità di fruizione.

Una manifestazione concreta del principio bi-modale: quando il nome breve di un pulsante è ambiguo per un utente vedente che non sente l'annuncio VoiceOver esteso, l'azione del pulsante apre un pop-up di conferma che ne esplicita visivamente l'effetto. L'esempio canonico è il pulsante "Reset struttura" del Layout Consultazione Rapida, che apre un pop-up dove è scritto visivamente cosa sta per accadere; l'utente VoiceOver lo capisce dall'etichetta accessibile estesa ("Reset struttura — comprimi tutto"), l'utente vedente lo capisce dal testo del pop-up.

### 2.2 Principio inderogabile dello swipe orizzontale nel container del testo

Lo swipe orizzontale dentro al container del testo non deve mai, in nessun caso e per nessuna ragione, essere ostacolato, impedito, rallentato, ridirezionato, ostruito, interrotto, o bloccato dalla presenza di confini interni al documento — siano essi confini di pagina (di visualizzazione o del file originale), di capitolo, di articolo, di voce, di sezione, di paragrafo numerato, di unità strutturale di qualunque genere, o di qualunque elemento di apparato (note, blocchi procedurali, schede operative, sottolineature, segnalibri). Lo swipe scorre fluidamente da un elemento accessibile al successivo per tutta l'estensione del documento, attraversando ogni transizione interna senza alcun blocco né di tipo acustico né di tipo gestuale.

L'unica eccezione ammessa, e ammessa esclusivamente per ragione strutturale assoluta, è il raggiungimento dell'ultimo elemento dell'intero documento, oltre il quale non esiste alcun elemento ulteriore. In quel solo punto, e solo in quel punto, può scattare il segnale acustico standard di iOS "fine raggiunta", accompagnato dall'annuncio vocale *"fine del documento"* e dall'azione personalizzata di ritorno all'inizio. Lo stesso vale, simmetricamente, per lo swipe a sinistra: nessun blocco né impedimento se non al primissimo elemento del documento, oltre il quale non esiste alcun elemento precedente.

Il principio governa l'intera architettura di accessibilità del container del testo, e prevale su qualunque altra considerazione di design, presentazione, organizzazione gerarchica o ottimizzazione interna. È la ragione costitutiva del progetto: la sua violazione, anche minima, rappresenterebbe un fallimento del prodotto.

### 2.3 Containers di accessibilità separati e chiusi

Lo schermo dell'app è suddiviso in containers di accessibilità distinti, ciascuno chiuso al proprio interno. Lo swipe orizzontale dentro un container scorre esclusivamente fra gli elementi di quel container, senza mai poter raggiungere — né in avanti né indietro — elementi appartenenti a containers diversi. L'utente passa da un container all'altro esclusivamente con atti deliberati: il gesto di scrub a due dita di iOS, l'esplorazione manuale toccando con il dito una zona dello schermo non attualmente focalizzata, o il gesto di sistema specifico per le aree di sistema operativo (centro notifiche, control center).

ScaboPDF ha almeno due containers principali: il container del testo (dove vivono solo gli elementi testuali del documento, regolato dal principio della sezione 2.2) e il container della barra strumenti dell'app (dove vivono pulsanti, selettori, indicatori, controlli generali). Lo swipe orizzontale dentro al container del testo non raggiunge mai gli elementi della barra strumenti, e viceversa.

Altri containers compaiono in modo modale durante l'uso dell'app, e mentre sono aperti diventano il container modale corrente: la finestra di creazione segnalibro, la finestra di selezione delle parole iniziale e finale per la sottolineatura, la finestra di eliminazione di una sottolineatura quando ne esistono più di una nel blocco, la finestra dei segnalibri di un documento, la finestra dei tag globali. Mentre una di queste finestre è aperta, il container del testo dietro non è raggiungibile via swipe; quando l'utente chiude la finestra con il pulsante Conferma o Annulla, il focus torna esattamente al punto del container del testo dove era prima.

Nessun elemento dell'interfaccia di sistema iOS (barra di stato in alto, home indicator in basso negli iPhone senza tasto fisico, Dynamic Island, banner di notifica, indicatori di caricamento dell'app, eccetera) è mai raggiungibile via swipe dal container del testo o dagli altri containers funzionali dell'app. Tali elementi appartengono ai containers di sistema operativo, e l'utente li raggiunge solo con i gesti di sistema dedicati (scorrimento dall'alto per il centro notifiche, scorrimento dal basso per il control center, eccetera).

### 2.4 Gesti standard di VoiceOver, mai ridefiniti

ScaboPDF non ridefinisce mai gesti standard di VoiceOver. Lo swipe orizzontale per scorrere fra elementi accessibili, lo swipe verticale per scorrere fra azioni personalizzate sull'elemento corrente, il doppio tap per attivare l'azione di default, il tap a tre dita per annunciare la posizione corrente, il rotor a due dita per selezionare il modo di navigazione, il magic tap a due dita per pausa/riprendi, lo scrub a due dita per uscire dal contenitore corrente, il tap a due dita per pausa/riprendi della lettura: sono tutti gesti del sistema iOS, l'utente li conosce e li ha personalizzati come vuole nelle impostazioni di VoiceOver, ScaboPDF non li tocca.

L'app definisce esclusivamente il comportamento dei propri elementi accessibili in risposta a questi gesti: cosa l'app fa quando l'utente swipa a destra (quale elemento riceve il focus successivo), quali azioni personalizzate sono disponibili sullo swipe verticale per ciascun tipo di elemento, cosa accade al doppio tap quando l'elemento non è un pulsante standard. Questa è la zona di responsabilità del design, e copre un repertorio ricco.

### 2.5 Persistenza dello stato come regola generale

Ogni stato di interazione dell'utente con un documento è persistente fra sessioni. Quando l'utente chiude un documento e lo riapre, lo trova esattamente come lo aveva lasciato: stesso Layout attivo, stessa posizione del focus, stesse tendine espanse o collassate in Consultazione Rapida, stessa granularità di lettura, stessi segnalibri, stesse sottolineature, ogni impostazione locale al documento. L'utente non riconfigura mai la sessione corrente a ogni apertura.

La persistenza è garantita per documento. Le impostazioni globali dell'app (tema, dimensione del testo, toggle dei numeri di pagina, granularità di lettura predefinita, eccetera) vivono in un livello separato e sono comuni a tutta la libreria di documenti.

**Principio di riapertura nello stato di chiusura.** Più in generale, l'app tende sempre a riaprirsi nello stesso stato in cui è stata chiusa. Questo vale non solo per il singolo documento, ma per l'intero stato dell'app: se l'utente chiude l'app mentre è in split screen con due documenti, alla riapertura ritrova lo split screen con gli stessi documenti e le stesse impostazioni; se la chiude mentre legge un certo documento in un certo punto, alla riapertura ritrova quel documento aperto in quel punto. È un principio importante e orientativo per il design di tutta l'esperienza, ma — a differenza dei vincoli della sezione 2.1, 2.2, 2.3, 2.4 — non è un vincolo inderogabile assoluto: possono esistere situazioni limite (per esempio un documento nel frattempo rimosso, un aggiornamento dell'app, un cambiamento di dispositivo) in cui il ripristino integrale non è possibile o non è desiderabile, e in tali casi l'app degrada con buon senso verso uno stato ragionevole.

*[22 dicembre 2026: oggi vale per il singolo documento, non per l'app intera. Dalla build 22 (1° luglio 2026) l'app parte sempre dalla Home, scelta fatta dopo due arresti all'apertura (`RELEASE_TESTFLIGHT.md`, build 21-23): aprendo di nuovo un libro lo si ritrova al suo punto, ma all'avvio non si riaprono da soli né l'ultimo libro né lo split. Il 23 dicembre 2026 il maintainer ha deciso che resta così fino alla fine del test esterno; se ne riparla se lo chiedono i tester (decisione 53, § 12.16).]*

**Che cos'è il punto di lettura (dal 23 dicembre 2026: senza VoiceOver dalla build 77, con VoiceOver nello split e girando lo schermo dalla 78).** Il punto che si salva, che si ritrova riaprendo il libro e da cui partono la ricerca, i salti e il numero di pagina, su iPhone e iPad è:

- **con VoiceOver, il suo cursore**: l'ultimo elemento del testo su cui si è posato. Scorrere il testo senza spostare il cursore non lo cambia;
- **senza VoiceOver, ciò che si vede**: dopo un salto (un titolo, un segnalibro, un risultato, la riapertura) l'elemento dove si è saltati, finché non si scorre; poi il primo elemento sullo schermo.

Girare lo schermo, cambiare la dimensione del testo o i margini, aprire e chiudere lo split non spostano il punto. Con due libri collegati lo sposta solo chi si muove nella propria metà: la metà che segue è dov'è stata portata, e passare dall'una all'altra non muove niente. Con VoiceOver il punto della metà che segue si salva solo quando il cursore ci arriva: chiudendo lo split senza esserci passati, quel libro si riapre dove il cursore era l'ultima volta. Accendendo VoiceOver, il cursore parte da ciò che si vedeva. Sul Mac il punto è l'elemento col fuoco, con VoiceOver e senza.

**L'inizio del libro è un punto come gli altri, se ci è andata la persona (dal 29 dicembre 2026, build 82).** VoiceOver, accendendosi o tornando da un'altra app, può posarsi da sé sul primo elemento: quello zero non conta, e si ritorna dov'era la persona. Conta invece quando ci arriva lei: col dito, toccando la cima dello schermo, con un tasto o un salto, col rotore Intestazioni, o un passo alla volta dal secondo elemento. Con due libri collegati, la metà che segue tiene per suo il punto dove l'altra l'ha portata.

### 2.6 Tre Layer in collaborazione, mai duplicazione

Il Layer 2 consuma il JSON 0.7.0 prodotto dal Layer 1 senza modificarlo né riprocessarlo. Tutte le scelte di estrazione, classificazione semantica, ricostruzione della gerarchia, identificazione di note e cross-reference, sono compiute a monte dal Layer 1 attraverso i tredici plugin PDF, i due backend XML AKN ed EPUB IPZS, lo schema 0.7.0 e tutto il framework di warnings e baselines.

Eventuali estensioni richieste dal Layer 2 al contratto JSON sono additive (nuovi campi opzionali, nuove categorie semantiche additive), mai breaking. La disciplina additiva dello schema è inderogabile e si applicherà anche all'eventuale futuro bump 0.8.0 per il debt residuo (xiii) URN binding strutturato.

---

## 3. Architettura dell'interfaccia

### 3.1 Containers principali

L'interfaccia di ScaboPDF si organizza su due containers principali (con i moduli modali che si aggiungono temporaneamente durante operazioni specifiche).

Il **container del testo** occupa la grande parte dello schermo ed è la zona dove l'utente vive durante la lettura. Ospita esclusivamente gli elementi testuali del documento corrente: titoli di intestazione di vari livelli, articoli, commi, paragrafi numerati, sotto-paragrafi, corpo del testo, note, blocchi procedurali, schede operative, sottolineature, eventuali marker di segnalibro. Il principio inderogabile della sezione 2.2 governa il comportamento dello swipe in questo container.

Il **container della barra strumenti** ospita i pulsanti e i controlli funzionali dell'app: il selettore di Layout, il pulsante di apertura della finestra Segnalibri, gli indicatori di pagina, i pulsanti specifici del Layout attivo (per esempio il Reset struttura e le frecce di navigazione per la Consultazione Rapida), eventuali altri controlli che emergeranno strada facendo. La posizione visiva della barra strumenti sullo schermo (in alto, in basso, lateralmente) è una decisione di dettaglio che lasciamo a Code in fase di implementazione, con l'orientamento generale che la barra deve essere visivamente compatta e non oscurare il container del testo.

### 3.2 Containers modali temporanei

Si aprono durante operazioni specifiche e diventano l'unico container raggiungibile via swipe finché sono attivi. Tutte le finestre modali dell'app portano sempre due pulsanti dedicati: **Conferma** e **Annulla**. È un principio generale dell'app.

I containers modali principali sono:

- **finestra di creazione segnalibro** (campo nome del segnalibro più griglia di tag selezionabili)
- **finestra di prima fase della sottolineatura** (selezione della parola iniziale via swipe parola per parola)
- **finestra di seconda fase della sottolineatura** (selezione della parola finale via swipe parola per parola, con frecce di scorrimento fra blocchi di testo)
- **finestra di eliminazione sottolineatura** (compare solo se nel blocco esistono più sottolineature: lista delle sottolineature presenti, selezione di quella da eliminare)
- **finestra di gestione conflitto** (compare quando l'utente tenta di aggiungere una sottolineatura in un blocco che ne contiene già una o più, con tre opzioni Annulla, Modifica, Aggiungi)
- **finestra dei Segnalibri** del documento corrente (griglia di tag in alto, lista dei segnalibri del documento in basso)
- **schermata dei Tag** globali dell'utente (gestione dei tag, vista globale dei segnalibri per tag)
- **pop-up di conferma** per azioni distruttive (eliminazione tag, reset struttura, eccetera)

Ogni finestra modale ha la sua geometria visiva (laterale, centrale, fullscreen) che decideremo strada facendo o lasceremo a Code.

### 3.3 Paginazione del container del testo

Il container del testo è organizzato in **pagine logiche di visualizzazione** — blocchi finiti che riempiono lo schermo, con stacco netto fra una pagina e la successiva. Non è uno scroll continuo verticale. Il gesto standard di iOS per cambiare pagina (swipe a tre dita verso destra o verso sinistra) funziona nativamente. Il protocollo `UIAccessibilityReadingContent` di iOS è progettato proprio per questo schema e permette al flusso di lettura continua di attraversare pagine senza che l'utente debba intervenire.

Importante: la paginazione del container del testo è esclusivamente un dispositivo di **presentazione e orientamento**. Il container di accessibilità sottostante resta unitario e continuo per tutto il documento. Lo swipe orizzontale standard di VoiceOver attraversa pagine senza interruzioni, perché tutti gli elementi del testo appartengono allo stesso container chiuso (vedi sezione 2.2 e 2.3). La paginazione è visivamente percepibile, ma non costituisce un ostacolo navigazionale.

Le pagine logiche di visualizzazione non corrispondono necessariamente alle pagine fisiche del PDF originale. Anzi tipicamente non corrispondono: la pagina logica si dimensiona in base alla dimensione tipografica scelta dall'utente, all'orientamento del dispositivo, allo schermo iPhone o iPad. La pagina del file originale è un'informazione separata, esposta a richiesta come si descrive in sezione 4.

*[22 dicembre 2026: dal 5 luglio 2026 non è più così. Il testo scorre in verticale in un flusso solo, senza pagine dell'app, perché con le pagine orizzontali VoiceOver si fermava sulla prima. Il senso di pagina, su iPhone e iPad, è quello del file originale: uno stacco discreto in testa a ogni pagina, muto per VoiceOver; sul Mac non c'è. Resta intero ciò che il secondo capoverso chiede al container di accessibilità: uno solo, continuo per tutto il documento.]*

### 3.4 Selettore di Layout in barra strumenti

ScaboPDF prevede quattro Layout di output per uno stesso documento: Lettura Continua, Consultazione Rapida, Apparato Critico, Dottrina Inline. L'utente sceglie quale Layout è attivo in qualunque momento attraverso un **selettore di Layout** posto in barra strumenti.

Il selettore è uno strumento principale dell'interfaccia. Accanto a esso, in barra strumenti, compaiono i **pulsanti specifici del Layout attivo**. Quando il Layout cambia, i pulsanti specifici si aggiornano di conseguenza.

Esempio: quando il Layout attivo è Consultazione Rapida, in barra strumenti accanto al selettore appaiono il pulsante "Reset struttura" e le due frecce di navigazione fra unità espanse. Quando si passa a Lettura Continua, questi pulsanti scompaiono e ne compaiono altri (se previsti per Lettura Continua) oppure nessuno.

Il cambio di Layout mantiene il focus VoiceOver dell'utente sull'elemento corrente, con i comportamenti specifici di transizione descritti in sezione 8.

### 3.5 Disponibilità per documento dei Layout

Non tutti i Layout sono applicabili a tutti i documenti. Alcuni richiedono che il documento abbia certe caratteristiche strutturali (per esempio Dottrina Inline richiede la presenza di note inline). Il Layer 1, attraverso il sistema dei plugin, dichiara quali Layout sono applicabili al documento corrente e quali no. Il selettore di Layout in barra strumenti riflette questa dichiarazione: i Layout non applicabili sono mostrati come disabilitati, con annuncio VoiceOver esplicito della ragione di disabilitazione.

Questo è un meccanismo già previsto a livello di Layer 1 (campo `layouts_disabled` con motivazione) ed è citato esplicitamente in ARCHITECTURE.md e in SPECS.md. Il Layer 2 si limita a rispettare la dichiarazione.

---

## 4. Numerazione delle pagine

### 4.1 Due tipi di pagina

Ogni documento aperto in ScaboPDF ha due tipi di pagina, concettualmente distinti.

La **pagina di visualizzazione** è la pagina logica dell'app: il blocco di contenuto che riempie lo schermo nel rendering corrente. Il suo numero cambia in base alla dimensione del testo scelta, all'orientamento del dispositivo, al Layout attivo. È sempre definita ed esiste per ogni documento, qualunque sia il suo formato di origine.

La **pagina del file originale** è la pagina fisica del PDF di partenza, quando il documento di origine è un PDF impaginato. Resta fissa indipendentemente dalle impostazioni dell'utente. È informazione di **citazione e riferimento esterno** (per esempio per citare "articolo 1218, codice civile, edizione Giuffrè 2024, pagina 287"). Non esiste per documenti di origine non impaginata, cioè per atti normativi XML AKN di Normattiva e per EPUB IPZS, dove il concetto di pagina è assente alla sorgente.

### 4.2 Toggle generale "Mostra numero pagine file originale"

Nelle impostazioni generali dell'app esiste un **toggle globale** che attiva o disattiva la visualizzazione della pagina del file originale. È una scelta dell'utente, ricordata globalmente. Quando attivo, ogni indicatore di pagina nell'app mostra entrambi i tipi di pagina. Quando disattivo, mostra solo la pagina di visualizzazione.

Il toggle è generico e si applica a tutti i documenti. Quando il documento aperto non ha il concetto di pagina del file originale (perché di origine non impaginata), l'indicatore mostra in ogni caso solo la pagina di visualizzazione. Non è prevista una gestione per documento individuale: il toggle è globale e basta.

*[22 dicembre 2026: la pagina di visualizzazione non c'è più (nota al § 3.3), né qui né nell'indicatore del § 4.3. Su iPhone e iPad l'indicatore mostra solo la pagina del file originale; l'interruttore è acceso di serie, e spento toglie l'indicatore. Nei documenti senza pagine, e sul Mac, l'indicatore non c'è.]*

### 4.3 Indicatore di pagina in barra strumenti

Nella barra strumenti, durante la lettura di un documento, è presente un **indicatore di pagina**. Quando il toggle è disattivato (o quando il documento non ha pagine del file originale), l'indicatore è singolo e mostra qualcosa come *"100 di 1985"*. Quando il toggle è attivato e il documento ha entrambi i tipi di pagina, l'indicatore è doppio e mostra entrambi affiancati, per esempio *"30 di 1472 — 100 di 1985"*.

L'etichetta VoiceOver dell'indicatore è esplicita e parla in forma estesa: *"pagina trenta di millequattrocentosettantadue del file originale, pagina cento di millenovecentoottantacinque di visualizzazione"*. Quando l'indicatore è singolo, l'etichetta si riduce coerentemente.

### 4.4 Pagina del file originale nelle voci della Consultazione Rapida

Nel Layout Consultazione Rapida, ogni voce della struttura ad albero porta nell'etichetta l'intervallo di pagine del file originale che essa copre. Esempio: *"Libro IV, delle obbligazioni, titoli da I a IX, pagine da 245 a 560"*. Vedi sezione 8 per i dettagli.

Importante: nella Consultazione Rapida compare **solo** la pagina del file originale, mai quella di visualizzazione, indipendentemente dal toggle. La ragione è che la Consultazione Rapida ha come scopo l'orientamento strutturale e la citazione, dove la pagina di visualizzazione non aggiunge informazione utile.

### 4.5 Nessun annuncio vocale del cambio pagina durante la lettura

Né la pagina di visualizzazione né la pagina del file originale vengono annunciate vocalmente da VoiceOver durante il flusso di lettura quando il documento attraversa un confine di pagina. Entrambi gli annunci creerebbero rumore inutile sul flusso. Chi desidera monitorare la pagina corrente consulta l'indicatore in barra strumenti, oppure usa il gesto standard di sistema iOS *"leggi posizione corrente"* (tap a tre dita), che annuncia la pagina e l'unità strutturale corrente su richiesta esplicita.

---

## 5. Sistema dei segnalibri e dei tag

### 5.1 Funzione dei segnalibri

I segnalibri permettono all'utente di marcare punti significativi del documento per ritrovarli rapidamente in seguito. Ogni segnalibro è associato a un elemento specifico del documento (un comma di un articolo, un paragrafo numerato di un manuale, una nota, qualunque altro elemento), può portare un nome scelto dall'utente, e può portare uno o più tag.

L'azione personalizzata *"aggiungi segnalibro"* è disponibile su qualsiasi elemento del documento accessibile via swipe, accessibile attraverso lo swipe verticale standard di VoiceOver che scorre fra le azioni personalizzate dell'elemento corrente.

### 5.2 Sistema dei tag

I tag sono uno spazio globale dell'utente, validi attraverso l'intera libreria di documenti. Quando l'utente crea il tag *"responsabilità precontrattuale"* mentre legge un saggio, quel tag diventa parte della sua griglia di tag e sarà disponibile anche quando aprirà un altro documento.

Esistono sei **tag predefiniti** che l'app fornisce all'utente nuovo: *Da rileggere*, *Dubbio*, *Importante*, *Citazione*, *Per tesi*, *Da verificare*. Sono pensati per uno studente di giurisprudenza ma sono pertinenti per qualsiasi uso accademico.

L'utente può **creare propri tag personali**, modificarne il nome, eliminarli. Può anche **eliminare tag predefiniti** che ritiene inutili. Tutti i tag sono uguali strutturalmente: un tag è semplicemente un'etichetta nominale, senza funzioni o meccanismi particolari ulteriori. Quelli predefiniti sono solo un punto di partenza ragionevole.

### 5.3 Eliminazione di un tag

L'eliminazione di un tag (sia predefinito che personale) passa sempre per un pop-up di conferma con suono di avviso VoiceOver standard e testo esplicito che descrive l'effetto. Una volta confermata l'eliminazione, il tag scompare definitivamente, senza possibilità di ripristino. I segnalibri che portavano quel tag **restano in vita** e perdono solo l'associazione con il tag eliminato; se non hanno altri tag, restano nella loro lista come segnalibri senza tag.

### 5.4 Finestra Segnalibri del documento corrente

Si raggiunge da un pulsante in barra strumenti. È una finestra contenuta lateralmente, non a schermo intero. Strutturata in due zone verticali.

Nella zona alta, una **griglia di tag** (l'intera griglia globale dell'utente, due o tre per riga), disposti come box cliccabili distinti, ciascuno selezionabile e deselezionabile. La griglia mostra tutti i tag globali dell'utente, sia che siano effettivamente usati nel documento corrente sia che non lo siano (perché un utente potrebbe voler applicare un tag non ancora usato in questo documento, e per coerenza con la natura globale del sistema).

Nella zona bassa, una **lista dei segnalibri del documento corrente**, in ordine di occorrenza nel documento. Ogni voce mostra il nome del segnalibro (se l'utente glielo ha dato) oppure un'anteprima delle prime parole dell'elemento marcato, più la posizione (pagina del file originale se rilevante).

### 5.5 Selezione multipla di tag e logica di filtraggio

Quando l'utente seleziona uno o più tag nella griglia, la lista sottostante si filtra mostrando solo i segnalibri che portano **almeno uno** dei tag selezionati. È la logica additiva ("o" logico): l'utente sceglie tutti i tag che gli interessano e vede tutti i segnalibri pertinenti. Deselezionare tutti i tag riporta alla lista completa.

A ogni tap su un tag (sia di selezione che di deselezione), VoiceOver annuncia esplicitamente lo stato del tag toccato e l'**elenco completo dei tag attualmente selezionati con nome**. L'annuncio è sempre dettagliato; la verbosità non costituisce un problema perché l'utente può sempre continuare a swipare interrompendo l'annuncio in qualunque momento — è la modalità normale di interazione di VoiceOver e il fatto che VoiceOver dica tutta una lista non lo costringe ad ascoltarla per intero.

### 5.6 Schermata Tag globali

Si raggiunge dalla schermata principale dell'app. Permette la gestione completa dei tag dell'utente: creazione di nuovi tag, modifica del nome di tag esistenti, eliminazione di tag (sia predefiniti che personali).

Inoltre, **cliccare su un tag in questa schermata apre la vista globale dei segnalibri** marcati con quel tag attraverso tutti i documenti della libreria. Ogni voce mostra il segnalibro più il documento di provenienza e la posizione. Doppio tap su una voce apre il documento al punto del segnalibro.

Anche in questa schermata si possono selezionare più tag contemporaneamente con la stessa logica additiva e lo stesso annuncio VoiceOver descritti in sezione 5.5.

### 5.7 Creazione di un segnalibro

L'azione personalizzata *"aggiungi segnalibro"* apre una **finestra contenuta** che permette all'utente di nominare il segnalibro (campo di testo libero) e di assegnargli uno o più tag (griglia di tag globali con selezione multipla). La finestra porta i due pulsanti standard Conferma e Annulla.


---

## 6. Sistema delle sottolineature

### 6.1 Funzione e distinzione dai segnalibri

Le sottolineature permettono all'utente di marcare **porzioni di testo** (estensioni più o meno lunghe) come significative. Sono uno strumento parallelo ma strutturalmente distinto rispetto ai segnalibri: il segnalibro marca un punto, la sottolineatura marca un'estensione di testo. Non hanno tag, non hanno una lista o vista parallela, non hanno un sistema di organizzazione globale come i segnalibri.

La presenza di una sottolineatura si manifesta acusticamente: quando VoiceOver, durante il flusso di lettura, attraversa una porzione di testo sottolineata, emette un breve **segnale acustico distintivo di apertura** prima della prima parola sottolineata, legge il testo, e chiude con un **segnale acustico distintivo di chiusura** dopo l'ultima parola sottolineata. La segnalazione acustica è l'unica forma di "presenza" della sottolineatura nel flusso uditivo.

Se l'utente vuole anche ritrovare la sottolineatura come riferimento navigabile (lista, salto rapido), deve apporre un segnalibro al punto rilevante. Sottolineatura e segnalibro sono strumenti coordinati ma separati nelle loro funzioni.

### 6.2 Creazione di una sottolineatura — meccanica in due fasi

L'azione personalizzata *"aggiungi sottolineatura"*, disponibile sugli elementi di testo del flusso, apre una finestra di selezione in due fasi.

**Prima fase — selezione della parola di inizio.**

Nella parte alta della finestra è mostrato l'**elemento di testo corrente**, rappresentato dalle sue prime dieci parole come ancoraggio visivo. Nella parte bassa, un'**area di testo navigabile parola per parola via swipe orizzontale**: ogni swipe sposta il focus VoiceOver alla parola precedente o successiva del blocco, con il consueto riquadro visivo di evidenziazione che marca la parola corrente. **Doppio tap su una parola la conferma come parola di inizio** della sottolineatura.

**Seconda fase — selezione della parola di fine.**

La finestra si aggiorna mantenendo la struttura. In alto resta l'elemento di testo (sempre rappresentato dalle prime dieci parole), affiancato da **due pulsanti freccia, `<` e `>`**, che permettono di spostarsi al blocco di testo precedente o successivo nel documento. Questo permette di estendere la sottolineatura oltre il blocco di partenza, attraverso più blocchi consecutivi.

Sotto, sempre l'area di testo swipabile parola per parola, ora applicata al blocco mostrato in alto (che può essere quello di partenza o uno raggiunto con i pulsanti freccia). **Doppio tap sulla parola di fine** chiude la sottolineatura.

La finestra porta i due pulsanti standard Conferma e Annulla. L'operazione può anche **chiudersi a metà**: dopo aver confermato la parola di inizio nella prima fase, l'utente può uscire con Conferma anche senza passare alla seconda fase. L'effetto è una sottolineatura di una sola parola, quella scelta come inizio.

### 6.3 Regola di non-sovrapposizione

Le sottolineature **non possono sovrapporsi**, neanche parzialmente: nessuna parola del documento può appartenere a due sottolineature simultaneamente. Più sottolineature distinte possono però convivere all'interno dello stesso blocco di testo, purché non condividano alcuna parola.

Quando l'utente attiva l'azione *"aggiungi sottolineatura"* in un blocco che contiene già una o più sottolineature, l'app apre un **pop-up di gestione conflitto** con tre opzioni: *Annulla*, *Modifica sottolineatura esistente*, *Aggiungi nuova sottolineatura*.

Se l'utente sceglie **Annulla**, l'operazione si chiude senza effetti.

Se l'utente sceglie **Modifica**, quando nel blocco c'è una sola sottolineatura, l'app apre direttamente la finestra di selezione in due fasi (come se non ci fosse nulla pregresso), e al termine la sottolineatura nuova **sostituisce** quella precedente. Quando nel blocco ci sono più sottolineature, l'app apre prima una finestra di scelta (analoga a quella dell'eliminazione, vedi sezione 6.4) dove sono elencate tutte le sottolineature presenti e l'utente sceglie quale modificare; selezionata quella da modificare, parte la finestra di selezione in due fasi.

Se l'utente sceglie **Aggiungi**, l'app apre la finestra di selezione standard, ma con un comportamento aggiuntivo: durante lo swipe parola per parola, ogni parola che ricade dentro una sottolineatura esistente è **non selezionabile**. Il doppio tap su una parola bloccata è impossibile, accompagnato dal suono VoiceOver standard per controlli oscurati. VoiceOver, focalizzandosi sopra una parola bloccata, annuncia *"già sottolineata, parola tre di dodici"*, dove i due numeri identificano la posizione della parola corrente all'interno della sottolineatura esistente. Questo permette all'utente di percepire chiaramente l'estensione delle aree già coperte e di scegliere la parola di inizio in un'area libera. Il vincolo si applica simmetricamente al secondo passaggio della selezione (parola di fine).

### 6.4 Eliminazione di una sottolineatura

L'azione personalizzata *"elimina sottolineatura"* è disponibile sugli elementi di testo che contengono almeno una sottolineatura.

Quando nel blocco esiste **una sola** sottolineatura, l'azione apre direttamente il **pop-up di conferma eliminazione** (con Conferma e Annulla), e confermando l'eliminazione la sottolineatura viene rimossa.

Quando nel blocco esistono **più sottolineature**, l'azione apre prima una finestra di scelta dove sono elencate tutte le sottolineature presenti, ciascuna identificata dal suo testo (le prime parole, ed eventualmente le posizioni). Selezionata quella da eliminare con doppio tap, parte il pop-up di conferma.

### 6.5 Compatibilità con il resto del sistema

Le sottolineature non interagiscono con le tendine della Consultazione Rapida (sono al livello del singolo elemento di testo, non della struttura). Sopravvivono alle modifiche di Layout. Sono persistenti per documento (vedi principio generale 2.5). Non hanno un'icona di indicazione visiva nel testo (oltre alla resa grafica standard di sottolineatura per gli utenti vedenti che vediamo decidere a Code): la loro "presenza" è esclusivamente la resa acustica durante la lettura.

---

## 7. Layout Lettura Continua

### 7.1 Caso d'uso e filosofia

La Lettura Continua è il Layout per ascoltare un documento in modo immersivo, con il testo che scorre come un audiolibro. È pensato per studio sistematico, ascolto integrale, sessioni lunghe.

Importante: il maintainer ha precisato che la **lettura continua automatica** (cioè l'avvio del rendering vocale automatico senza intervento manuale, attivabile col gesto di sistema iOS) **non è la modalità d'uso primaria** del Layout. La distrazione provocata da una notifica anche di pochi secondi rovina la comprensione di testi specialistici, e per i fruitori VoiceOver lo strumento principale di navigazione è lo **swipe orizzontale**, controllato manualmente, che permette di processare il testo in porzioni gestibili. La lettura continua automatica resta disponibile come strumento secondario o tattico (su uno specifico tratto di documento) ma il Layout è progettato pensando primariamente all'uso via swipe.

Questa precisazione ha conseguenze importanti sul design della granularità degli elementi (vedi sezione 7.3).

### 7.2 Comportamento delle note nei testi normativi a struttura articolata

Per i documenti a struttura "articolo, comma, periodo" (codici, leggi, atti normativi in genere), il trattamento delle note segue la struttura stessa.

Le note **brevi (categoria MICRO e SHORT, sotto i cento caratteri)** vengono lette **a fine frase**, immediatamente dopo la frase che le richiama. Sono precedute solo da un segnale acustico discreto di apertura e seguite da un segnale di chiusura; non c'è alcun preambolo verbale. Esempio: stai ascoltando un comma dell'articolo 2043, finisce la frase, senti un piccolo segnale acustico, VoiceOver dice "vedi articolo 2058", chiusura, si riprende.

Le note **medie (categoria MEDIUM)** vengono lette a **fine comma** se la struttura del documento lo prevede.

Le note **lunghe (LONG)**, **molto lunghe (VERY_LONG)** e **mini-saggio (MEGA)** vengono lette **a fine articolo**, raggruppate, con un annuncio esplicito ed una possibilità di salto sempre disponibile.

### 7.3 Comportamento delle note nei testi discorsivi (manuali, saggi, voci enciclopediche)

Per i testi che non hanno la struttura articolata dei testi normativi (manuali universitari, saggi di dottrina, voci enciclopediche, articoli di rivista, materiali di studio personali), la regola è stata semplificata in modo conservativo, perché le unità intermedie (lemmi, sotto-paragrafi) sono troppo poco affidabili nel riconoscimento da parte del Layer 1 per costituire un punto di sosta strutturale.

Le note **MICRO e SHORT** vengono lette **a fine frase**, immediatamente dopo la frase che le richiama, con il consueto segnale acustico di apertura e chiusura. Identico al caso normativo.

Le note **MEDIUM, LONG, VERY_LONG e MEGA** vengono lette **a fine paragrafo numerato**, raggruppate e annunciate. Il "paragrafo numerato" è l'unità sotto al capitolo (esempio: il "§ 12. La responsabilità precontrattuale" di un manuale). È un'unità abbastanza vicina alla nota da preservare il contesto, ma sufficientemente larga da permettere un ascolto fluido del corpo.

**Il capitolo come luogo di piazzamento è escluso esplicitamente**: un capitolo di manuale può essere lungo decine di pagine e a quel punto la nota perderebbe ogni connessione con il contesto in cui era stata richiamata.

**Nessun tetto alla distanza (decisione del maintainer, 2026-10-18).** Una nota lunga si legge alla fine della sua sezione
(il punto di sosta strutturale più vicino che segue il richiamo), quanto lontano sia: se la sezione è lunga, il libro è fatto
così, e l'app non sposta la nota in un punto che il libro non ha. Il rinfresco di contesto (§ 7.4) riaggancia la nota alla
frase del richiamo; chi vuole raggiungere prima la nota, o tornare al richiamo, usa il salto fra nota e richiamo (§ 7.12).
*Misura del 2026-10-18 (`ULTRAFOCUS_INBOX.md` D.16): oggi il salto manca a 1.224 delle 9.030 note lette lontano dal
richiamo nei 52 volumi di prova, concentrate in pochi volumi; la decisione poggia sul salto, che va completato lì.*

### 7.4 Memory refresh — rinfresco di contesto prima delle note differite

Quando una nota viene letta lontana dal punto in cui era stata richiamata (cioè quando non è una MICRO o SHORT che si legge subito a fine frase), VoiceOver premette un breve **rinfresco verbale del contesto** prima della nota stessa. La regola dipende dalla lunghezza della nota.

Per **MICRO e SHORT** non c'è rinfresco: il contesto è ancora caldissimo nella memoria dell'utente.

Per **MEDIUM e LONG** il rinfresco consiste nella **frase del richiamo**, calibrata sulla regola descritta in sezione 7.5.

Per **VERY_LONG e MEGA** al rinfresco della frase si aggiunge il **para-titolo della nota**, cioè le sue prime parole — circa quindici-venti parole. Esempio: *"nota 17, richiamata dalla frase ... [frase del richiamo] ... La nota inizia con: secondo Bianca e Castronovo l'esclusione si giustifica sul piano sistematico... vuoi continuare o saltare?"*. Il para-titolo serve all'utente per decidere se ascoltare la nota lunga oppure saltarla.

### 7.5 Calibratura del segmento di "frase del richiamo"

L'app cerca all'indietro dal richiamo il primo **segno di punteggiatura forte** e parte da subito dopo, mantenendo tutto il testo che segue al segno fino al richiamo, **congiunzioni iniziali comprese** (per esempio "e", "ma", "tuttavia", "però", "quindi", eccetera). Queste piccole parole iniziali sono il segnale logico che lega il pezzo riletto a ciò che lo precede e non vanno eliminate.

I **segni forti** considerati per il taglio sono: punto fermo, punto e virgola, due punti, parentesi aperta, lineetta lunga. La virgola **non è considerata forte** (in italiano giuridico le virgole stanno ovunque, taglierebbero troppo corto e produrrebbero rinfreschi senza senso).

Quando il richiamo cade dentro un **inciso fra parentesi o fra lineette**, l'app prende l'inciso come unità di rinfresco a partire dal segno che lo apre. Esempio: "la dottrina prevalente — secondo Bianca, Castronovo e altri (17) — esclude però...". Il segmento riletto sarebbe *"secondo Bianca, Castronovo e altri"*.

Se il segmento risultante supera **200 caratteri**, oppure se nessun segno forte si trova entro 200 caratteri all'indietro, l'app prende invece **gli ultimi 200 caratteri prima del richiamo**, con un piccolo aggiustamento di confine: lo scivolamento in avanti fino al primo confine di parola, così da non iniziare mai a metà di una parola. La soglia di 200 caratteri è la calibratura attuale, da rivedere all'uso reale se sarà il caso.

### 7.6 Granularità degli elementi per i testi discorsivi

Nei testi discorsivi (manuali, saggi, voci enciclopediche, articoli di dottrina, materiali di studio personali) la struttura tipografica è meno granulare di quella dei testi normativi: non ci sono commi, le frasi sono lunghe, i paragrafi possono andare avanti per molte righe. Lo swipe orizzontale lavora dunque su unità più sostanziose, e il numero di caratteri per elemento diventa lui stesso una variabile di prodotto.

ScaboPDF permette all'utente di scegliere la **granularità di lettura** per i testi discorsivi, attraverso quattro valori predefiniti di target caratteri per elemento:

- 400 caratteri (granularità fine)
- 600 caratteri (granularità media)
- 900 caratteri (granularità ampia)
- 1200 caratteri (granularità piena)

L'app assembla automaticamente porzioni di testo intorno al target scelto, rispettando però **vincoli inderogabili**.

**Vincoli inderogabili sul raggruppamento:**

- non si attraversa mai un confine di unità strutturale (cambio di livello di intestazione, cambio di paragrafo numerato, cambio di sezione, eccetera);
- non si spezza mai una frase al suo interno, neppure se la frase è più lunga del target: si arriva fino al suo punto fermo finale costi quel che costi;
- ogni elemento inizia all'inizio di una frase e finisce a un punto fermo (a meno che inizi all'inizio assoluto di un'unità strutturale e finisca alla chiusura di un'unità strutturale).

**Gestione delle apparati:**

Le note, i blocchi procedurali (categoria normativa), le schede operative (vedi sezione 7.7) sono **già unità a sé per la loro natura** e non rientrano nel raggruppamento per caratteri. Quel raggruppamento si applica al corpo del testo principale, alle frasi e ai paragrafi del flusso ordinario.

**Che cosa chiude una frase (giro «prova 4, segnalibri e sigle», 2026-11-11, build 66).** Il secondo vincolo regge solo se
l'app riconosce bene dove una frase finisce. Fino alla build 65 il riconoscimento delle frasi trattava come fine di frase
anche il punto di un'abbreviazione delle citazioni («disp. trans.», «d. lgs.», «et al.»), quello delle iniziali di un nome
seguite dal cognome, e il punto seguito da una parentesi o da una citazione che continuano la frase: un blocco o un pezzo di
nota cominciava a metà di una citazione, e una nota breve si leggeva prima della fine vera della sua frase. Dalla build 66 il
riconoscimento, uno solo per l'iPad, il Mac e i testi normativi, non taglia più in tre forme, scelte sui conteggi del banco (52
volumi e tre documenti di studio, con le due generazioni del lettore di sistema) e nessuna presa dalle parole di un libro:
1. dopo un punto, una parentesi aperta seguita da una minuscola non comincia una frase (un riferimento, una fonte, un esempio),
   salvo la lettera o il numero di una voce d'elenco fra parentesi e salvo la parentesi che, chiusa, è seguita da una
   maiuscola o da una cifra: lì può essere l'etichetta della frase dopo, e resta un inizio. Le virgolette seguite da una
   minuscola continuano la frase solo dopo il punto di una sigla, di un numero o dei puntini;
2. le iniziali di un nome seguite da un cognome in maiuscolo e da una virgola sono il nome di un autore citato;
3. le abbreviazioni delle citazioni di atti e di bibliografia dopo le quali il banco non mostra mai l'inizio di una frase.
Restano confini, perché il banco mostra che lì la frase spesso finisce davvero, le sigle dei codici e delle autorità («t.u.f.»,
«c.p.a.», «p.a.»), «a.C.» e le cifre dopo le iniziali. Nel dubbio il confine resta. Il testo non cambia mai: cambiano dove
cominciano i blocchi, i pezzi delle note lunghe e la collocazione di alcune note brevi (alla fine vera della frase).
Misurato contro la build 65 a ogni granularità: nessuna regressione, ogni caso incerto giudicato contro la pagina. La cura si
offre con «Lettura migliore disponibile» ai soli libri la cui lettura cambia (§ 12.13; i libri misurati che restano identici non
la ricevono); le annotazioni seguono il testo (§ 12.14). Allo stesso giro, al cambio di granularità, un segnalibro, una posizione
o una sottolineatura su un pezzo di mezzo di un blocco si ritrovano nel blocco che lo contiene e tornano esatti al livello di
prima; quando il punto non è certo restano «da ricollocare», mai spostati in silenzio (per esempio una sottolineatura su un testo
che compare due volte nel blocco nuovo; `docs/ANCORE_ANNOTAZIONI.md` § 2-bis).

### 7.7 Gestione della granularità: predefinito globale e ricordo per documento

La granularità di lettura per i testi discorsivi è gestita su due livelli.

Esiste un **default globale** nelle impostazioni dell'app, che l'utente imposta una volta sola con i quattro valori sopra. È il suo gusto generale.

Per ogni singolo documento, l'utente può **modificare la granularità al volo** attraverso un controllo rapido in barra strumenti (un selettore o un piccolo menu), e la scelta è **ricordata per documento**: la prossima volta che l'utente riapre quel documento, lo trova con la granularità che aveva impostato l'ultima volta. Questo è coerente con il principio generale di persistenza dello stato (vedi sezione 2.5).

I documenti normativi (codici, leggi, atti) **non usano questa modulazione**: la loro granularità è dettata dalla struttura nativa del documento (intestazioni di livello, articoli, commi, schede operative, eccetera). Lo swipe orizzontale aggancia direttamente queste unità senza accorpamento per caratteri. Il selettore di granularità in barra strumenti, su un documento normativo, è semplicemente disabilitato.

**Stato (10 novembre 2026, build 65).** Il predefinito globale **si applica su iPad e Mac**, con una regola sola nel modulo
condiviso (ScaboChain `ReadingAssembly.processingGranularity`; fino alla build 64 l'iPad salvava la scelta ma elaborava ogni
libro a 400 caratteri): i testi discorsivi si elaborano alla granularità scelta, i testi normativi in AKN alla granularità
della loro struttura, i volumi enormi alla granularità leggera di sempre. Un libro letto a un'altra granularità si rielabora
**una volta, alla prossima apertura**, dalla sorgente in archivio e nella schermata d'elaborazione; la posizione e le
annotazioni si ritrovano per ancora di contenuto (§ 12.14). Senza la sorgente in archivio si legge la cache com'è, e una
lettura arrivata dal Mac si adotta così com'è (§ 12.12). Al predefinito non cambia nulla e nessuna rielaborazione è proposta.
Le annotazioni seguono il testo (§ 12.14): quando i blocchi si fondono, un segnalibro resta ancorato al suo testo d'origine, così
tornando alla granularità di prima ritrova il suo pezzo; uno che finisce a metà di un blocco nuovo diventa «da ricollocare», mai
spostato in silenzio (misurato sui 52 volumi del banco, andata e ritorno a ogni livello: nessuno spostamento silenzioso).
**Il controllo per documento in barra resta una voce aperta**: non esiste ancora, né sull'iPad né sul Mac.

### 7.8 Blocchi procedurali e schede operative dei codici annotati

I codici annotati italiani (in particolare l'edizione Giuffrè dei Codici d'udienza) contengono, dopo molti articoli, un piccolo riquadro tipografico che riassume gli aspetti operativi dell'articolo: competenza, procedibilità, arresto, fermo, misure cautelari, eccetera. Sono informazioni di servizio sintetiche, organizzate in voci brevi (esempio: "competenza: tribunale monocratico. Procedibilità: a querela. Arresto: facoltativo in flagranza.").

Nel Layout Lettura Continua, queste "schede operative" sono trattate così:

- **lette sempre per default**, perché sono informazione utile e breve;
- **posizionate prima dei commi dell'articolo**, non dopo, perché logicamente sono inquadramento operativo dell'articolo che precede la lettura del testo;
- **annunciate con etichetta e segnale acustico distintivi** dalle note: *"Scheda operativa. Doppio tap per saltare."* Hanno il loro proprio suono di apertura;
- **skippabili al volo** con la stessa logica delle note: lo swipe verticale espone l'azione *"salta"* sull'elemento del blocco, doppio tap esegue il salto; lo swipe orizzontale dopo l'annuncio porta naturalmente al primo elemento dopo la scheda operativa.

### 7.9 Trattamento delle risorse visive complesse: tabelle, flowchart, schemi sinottici

Le tabelle complesse, i flowchart vettoriali, gli schemi sinottici (e in generale qualunque elemento del documento la cui informazione sia veicolata principalmente dalla struttura visiva e non dal testo lineare) sono trattati dal Layout come **risorse visive esterne**: non vengono letti in sequenza, perché farlo produrrebbe testo privo di significato.

Quando il Layer 1 riconosce uno di questi elementi, l'app lo annuncia con un'etichetta che lo identifica (titolo se presente nel documento, tipo della risorsa altrimenti, per esempio *"Schema sinottico: 'Struttura della sentenza della Corte'. Risorsa visiva, non leggibile in audio."*).

L'utente, navigando le azioni personalizzate via swipe verticale sull'elemento, trova le seguenti opzioni:

- **scarica**: salva la risorsa visiva (la zona del PDF corrispondente, ritagliata come immagine PNG o PDF singola) negli appunti, in un file, o tramite il foglio condivisione standard di iOS verso un'app di destinazione (un chatbot multimodale tipo ChatGPT o Claude, un servizio di accessibilità visiva tipo Be My AI, un assistente specializzato, e così via);
- **ignora**: prosegue il flusso senza fare nulla;
- **copia titolo**: mette negli appunti solo l'etichetta o l'intestazione della risorsa, se l'utente vuole almeno tenere traccia testualmente di cosa c'era senza il contenuto.

La decisione di non leggere è onesta: ScaboPDF non capisce le immagini, non struttura le tabelle, non legge i flowchart. Offre allo utente lo strumento per portare quei contenuti dove possono essere elaborati con vera competenza. Una possibile evoluzione futura è l'integrazione diretta con servizi multimodali (l'app invia automaticamente la risorsa a un endpoint e legge la descrizione testuale ricevuta), ma è espressamente fuori scope della prima versione.

**Decisione resa concreta (2026-10-12, giro «risorse visive», build 53; riferimento tecnico `docs/RISORSE_VISIVE.md`).**
Il riconoscimento è sul dispositivo, anche sull'iPad (principio dell'utente senza Mac, § 0-bis): un modello
d'impaginazione (Heron di docling, in Core ML, incorporato nell'app) gira durante l'elaborazione sulle sole pagine che
hanno grafica fuori dall'ordinario, e una guardia deterministica decide quali regioni diventano risorse visive. Sono
risorse visive le **tabelle** e le **figure** (schemi, diagrammi, flowchart, grafici, illustrazioni); le tabelle non
sono lette cella per cella. Quattro vincoli del maintainer, tutti applicati:

1. **Nessun testo può diventare irraggiungibile.** Un modello può sbagliare: la risorsa è annunciata come tale, ma il
   testo che contiene resta raggiungibile. Forma scelta: **l'elemento è additivo**. Il flusso porta un elemento in più,
   «Risorsa visiva. Tabella» (o «Figura»), con la didascalia se c'è, subito prima del testo della regione; quel testo
   resta nel flusso esattamente dov'era, elemento per elemento, e si legge con lo swipe come prima. È la forma più
   coerente con lo swipe integrale (§ 2.2): nulla esce dal container del testo, nulla si nasconde dietro un'azione, e
   un errore del modello costa un annuncio in più, mai una parola. Per questo la frase iniziale di questa sezione («non
   vengono letti in sequenza») è precisata: il testo della regione si legge in sequenza come prima (spesso è un elenco
   in colonne che si capisce bene), e chi vuole la struttura visiva estrae l'immagine.
2. **Il ritaglio contiene solo la regione della risorsa, mai pagine intere** (una regione oltre l'85 % della pagina
   non si ritaglia).
3. **L'estrazione passa dal foglio di condivisione di sistema** (che comprende «Salva su File»: il salvataggio chiesto
   passa da lì, perché l'archivio dell'app conserva i libri, non le immagini): la responsabilità dell'uso è dell'utente
   (§ 14.3).
4. Le funzioni che già funzionano non cambiano: salto nota↔testo, segnalibri, sottolineature, Consultazione Rapida
   (dove la risorsa compare fra il contenuto dell'articolo), posizione di lettura; l'elemento è trasparente per tutte.

Le azioni dell'elemento diventano: **«Estrai come immagine»** (lo «scarica» di sopra: PNG a 300 punti per pollice
verso il foglio di condivisione) e **«Salta la risorsa»** (l'«ignora» di sopra, solo quando la regione contiene testo;
una figura senza testo è un elemento solo e lo swipe la supera; il salto non scavalca testo estraneo alla risorsa: si
ferma prima di un segmento che ne contiene più di una decina di parole di fila).
L'elemento dice anche, come valore, la pagina del file originale e, se la pagina ha più risorse, quale («2 di 5»). «Copia titolo» non è implementato: la didascalia si
legge nell'annuncio e nel flusso. I rotori di sistema «Tabelle» e «Immagini» saltano da una risorsa all'altra. I libri
già aperti ricevono la novità con l'offerta «Lettura migliore disponibile» (§ 12.13). Su iOS anteriore al 17 il modello
non girava (nessuna risorsa visiva, la lettura restava quella di prima); col sistema minimo 26 (decisione 43 del § 12.16, attuata il
9 dicembre 2026) il controllo di versione e quel ramo sono tolti; resta il caso del modello che non si carica o della memoria che non basta,
che l'app dice e per cui propone di riprovare (§ 12.13).

**Precisata il 27 dicembre 2026 (decisione 56 del § 12.16), dalla cura 80.** Una tabella, una figura o un grafico è **un elemento solo**: lo
swipe porta al testo dopo, e le sue scritte non si leggono più in fila. L'elemento dice che cos'è se l'app ne è sicura («Tabella», «Grafico»,
«Figura»), altrimenti «Risorsa visiva». Chi vuole le scritte entra con **«Leggi la tabella»** o **«Leggi le scritte»**: una finestra le dice riga per
riga, con le parole del PDF. È il ritorno alla prima frase di questa sezione, col punto 1 dei quattro vincoli tenuto in un altro modo: il testo esce dal flusso
**solo quando l'app è sicura** che sia una risorsa, e allora sta dentro l'elemento che la annuncia; nel dubbio resta nel flusso, con l'annuncio
in più di prima. Lì, e lì soltanto, c'è «Salta la risorsa».

### 7.10 Casi pratici e box di approfondimento

A distinzione delle risorse visive complesse trattate in sezione 7.9, i **box di approfondimento** (categoria EXAMPLE_BOX del manuale v26) sono testuali, in prosa continua, e funzionalmente sono note molto lunghe che il tipografo ha promosso a blocchi autonomi. Vanno letti come note lunghe: differiti a fine paragrafo numerato, annunciati con etichetta propria (per esempio *"Box di approfondimento: 864 caratteri, swipe per saltare"*), con memory refresh se rilevante.

I **casi pratici** (esempi narrativi annunciati in maiuscolo da *"IL CASO:"* e un titolo, come nel manuale v38; esempio inventato: *"IL CASO: LA LITE SUL CONFINE"*) sono ugualmente testuali e narrativi. Vanno letti nel flusso normalmente, annunciati con un'etichetta leggera (*"Caso pratico"*), e non sono saltabili in blocco per default — sono parte essenziale dello studio. L'utente che vuole saltarli può farlo manualmente con i gesti, ma l'annuncio non suggerisce il salto attivo.


### 7.11 Categorie semantiche secondarie: trattamento per famiglia

Oltre a corpo, note, blocchi procedurali e risorse visive, il Layer 1 produce altre categorie semantiche che il Layout deve trattare. La regola generale per le categorie consultabili-non-sequenziali è: **annuncio dell'elemento + offerta di salto in blocco**, con la formula *"Qui c'è un blocco X, fai doppio tap se vuoi saltarlo, ascoltalo se ti interessa"*. La regola si applica uniformemente alle categorie sotto elencate.

**Front-matter del documento:**

- **Indice / TOC**: annunciato come *"Indice del documento, centocinquanta voci, doppio tap per saltare"*, con possibilità di entrarci se l'utente vuole.
- **Dediche, prefazioni, introduzioni, epigrafi, ringraziamenti**: tutti letti per default, ciascuno con il proprio annuncio di transizione strutturale.

**Formule normative:**

- **Preambolo dell'atto** (le formule "Visto l'articolo X della Costituzione...", "Considerato che..." degli atti normativi italiani): letto per default, annunciato come *"Preambolo dell'atto"*, saltabile in blocco con la stessa logica delle note lunghe.
- **Formula di chiusura** dell'atto (la formula di promulgazione, le sottoscrizioni): stesso trattamento.

**Apparato di servizio dentro al testo:**

- **Citazioni bibliografiche estese inline**: lette nel flusso normalmente, senza trattamento speciale (sono rare e tipicamente brevi).
- **Abbreviazioni e sigle**: lette letteralmente come l'autore le ha scritte; l'utente che conosce il dominio le riconosce naturalmente.
- **Glosse marginali**: trattate come sotto-categoria delle note, secondo le regole della sezione 7.3.
- **Riquadri di esempio**: trattati come box di approfondimento (sezione 7.10).
- **Riquadri di domande di ripasso** dei manuali didattici: trattati come casi pratici (sezione 7.10), letti nel flusso.

**Back-matter del documento:**

- **Bibliografia generale, indice analitico, glossario, appendici**: tutti elementi consultabili-non-sequenziali. Annunciati come unità saltabili in blocco (per esempio *"Bibliografia generale, doppio tap per saltare"*). L'utente che vuole consultarli vi accede attraverso la Consultazione Rapida.

  *[Attuata per la bibliografia il 28 dicembre 2026 (ScaboCore `BibliographyEntries.swift`, `ReadingSpeech.swift`), su iPhone, iPad e Mac. Ogni voce è un elemento suo; sulla prima si sente quante sono («prima di 40 voci di bibliografia»), e su ogni voce
  c'è l'azione «Salta la bibliografia», che porta all'elemento dopo l'ultima. Il salto è un'azione e non il doppio tocco, come per tabelle e note. Vale dove c'è un titolo che lo dice («Bibliografia», «Riferimenti bibliografici», «References»…) e almeno
  cinque voci riconoscibili; una bibliografia scritta come un discorso resta com'è. «Letteratura» da sola non basta, perché è anche il titolo di un capitolo. Indice analitico, glossario e appendici restano da fare.]*

Per i documenti normativi, gli **apparati bibliografici staccati** delle voci EdD (FONTI, LETTERATURA) sono posizionati a **fine voce** (o equivalente terminale del documento). Per i manuali, le **bibliografie a fine capitolo** sono posizionate **a fine capitolo**, secondo il principio della loro natura editoriale.

### 7.12 Gesti e azioni personalizzate

I gesti di interazione con il Layout Lettura Continua sono interamente mutuati dal sistema iOS / VoiceOver (vedi principio generale 2.4). ScaboPDF non ridefinisce nulla.

L'app definisce invece le **azioni personalizzate** che VoiceOver espone sullo swipe verticale dell'elemento corrente. Lo schema generale è: ogni tipo di elemento ha un piccolo numero (due o tre, raramente di più) di azioni personalizzate utili specifiche, e l'utente vi accede scrolando con lo swipe verticale fino a quella che gli serve e poi facendo doppio tap per eseguirla.

**Azioni personalizzate definite:**

Sull'**elemento di testo discorsivo o normativo** (un comma, un paragrafo, un gruppo di frasi):
- *"leggi da qui in poi"*, che avvia la lettura continua automatica dal punto corrente fino a quando l'utente la ferma con i gesti di sistema;
- *"aggiungi segnalibro"*;
- *"aggiungi sottolineatura"*;
- *"elimina sottolineatura"* (quando presente almeno una nel blocco).

Sull'**apparato di note annunciato a fine articolo o paragrafo numerato**:
- *"salta tutto"* (l'apparato intero, doppio tap esegue);
- *"salta la singola"* (saltare la nota corrente, lasciare le altre).

Sulla **nota letta inline o nel suo punto di lettura**:
- *"vai al testo del richiamo"* (salto al punto del corpo dove la nota è richiamata, con il focus che si posiziona sull'elemento del corpo che contiene il richiamo).

Sul **richiamo a una nota inline** nel corpo del testo (quando esposto come elemento separato):
- *"vai al testo della nota"* (salto immediato al punto del flusso dove la nota sarà letta).

Con una tastiera esterna lo stesso salto ha un tasto (giro «accessibilità e completamento», 2026-10-18): **Comando J** —
sulla nota va al testo del richiamo, sul testo che richiama una nota va alla nota; dove non c'è nulla da raggiungere
VoiceOver lo dice e la lettura non si muove (senza VoiceOver non c'è ancora un segnale: lo schermo resta fermo); se lo
stesso testo richiama più note, Comando J va alla prima. Da tastiera gli strumenti dell'elemento (Comando E) si aprono come finestra di
dialogo, dove Esc è «Annulla» (sull'iPad il menu a comparsa non si chiudeva con Esc); il testo più grande è Comando = e,
sulle tastiere dove il più è un tasto a sé come quella italiana, Comando +. Dallo stesso giro il salto c'è per 8.879 delle 9.030 note lette lontano dal
richiamo nei 52 volumi di prova (erano 7.806): il numero della nota si cerca anche subito dopo la frase del richiamo alla
memoria (INBOX D.16).

Sulla **scheda operativa** annunciata:
- *"salta"*.

Sull'**elemento di apertura di risorsa visiva** (tabella, flowchart, schema sinottico):
- *"scarica"*, *"ignora"*, *"copia titolo"* (vedi sezione 7.9). Dal 2026-10-12 (build 53): *"Estrai come immagine"* e,
  quando la regione contiene testo, *"Salta la risorsa"*; il testo della regione resta nel flusso subito dopo. Dalla cura 80 (decisione 56 del
  § 12.16), se il testo è uscito dal flusso: *"Leggi la tabella"* o *"Leggi le scritte"* per prima, poi *"Estrai come immagine"*; su iPhone, iPad e
  Mac, dove le stesse voci stanno anche nel menu «Lettura».

Sull'**elemento "fine del documento"** quando raggiunto:
- *"torna all'inizio del documento"*.

Queste azioni sono il set iniziale ragionevole. L'esperienza d'uso reale potrà suggerire aggiunte o riduzioni.

### 7.13 Annuncio della struttura: tre regimi

Quando il flusso di lettura entra in una nuova unità strutturale (per uno qualsiasi dei modi possibili: swipe sequenziale, salto via Consultazione Rapida, attivazione dell'azione *"leggi da qui in poi"*, navigazione tramite rotor su intestazioni, salto da segnalibro, eccetera), VoiceOver pronuncia un annuncio della transizione e fa precedere un **breve segnale acustico distintivo di transizione strutturale** (identico per ogni livello di intestazione e per ogni regime di annuncio).

L'annuncio vocale ha **tre regimi** dipendenti dal contesto di ingresso.

**Regime breve** — per la navigazione sequenziale tramite swipe orizzontale fra elementi consecutivi. Annuncia solo l'elemento corrente con il suo nome o numero o titolo. Esempio: *"Articolo 1218, Responsabilità del debitore"*.

**Regime intermedio** — per casi intermedi (per esempio l'azione *"leggi da qui in poi"* che attiva una lettura prolungata, oppure la navigazione tramite rotor su intestazioni). Annuncia l'elemento corrente più il livello immediatamente superiore. Esempio: *"Capo terzo, Adempimento delle obbligazioni, Articolo 1218, Responsabilità del debitore"*.

**Regime esteso** — per i salti veri e propri: dalla Consultazione Rapida, dai segnalibri, da link interni, dall'apertura del documento in un punto specifico. Annuncia l'intera catena gerarchica fino al titolo del documento. Esempio: *"Codice civile, libro quarto, titolo primo, capo terzo, Articolo 1218, Responsabilità del debitore"*.

Il regime utilizzato è scelto automaticamente dall'app in base al contesto di ingresso. Il segnale acustico di transizione precede l'annuncio in ogni regime e si applica anche alle unità anonime (cioè senza titolo proprio): in quel caso il segnale acustico è l'unico marcatore della transizione, e l'annuncio vocale o si riduce al numero/identificatore strutturale o si limita al segnale acustico.

### 7.14 Fine del documento e fine di unità intermedia

Quando il flusso di lettura — sia in lettura continua automatica sia in navigazione manuale via swipe — raggiunge la fine di un'**unità intermedia** (capitolo, articolo, voce enciclopedica, paragrafo numerato), VoiceOver emette un **breve annuncio neutro** che identifica l'unità appena chiusa. Esempi: *"fine del capitolo terzo"*, *"fine dell'articolo 1218"*, *"fine della voce Responsabilità precontrattuale"*. L'annuncio è breve, non enfatico, e funge da marcatore senza interrompere realmente il flusso. Il flusso prosegue immediatamente nell'unità successiva in lettura continua, oppure resta in attesa di un nuovo swipe in navigazione manuale.

Quando il flusso raggiunge la **fine del documento intero**, l'annuncio è più esplicito: *"fine del documento"*, ed è seguito da un'**azione personalizzata sull'elemento finale** (accessibile via swipe verticale): *"torna all'inizio del documento"*. L'utente la esegue con doppio tap, e il focus si riposiziona sul primo elemento del documento.

A entrambi gli annunci si accompagna il segnale acustico standard di sistema iOS "fine raggiunta" — il piccolo "tonk" che VoiceOver emette automaticamente quando l'utente raggiunge il termine di un container navigabile. Il "tonk" si applica però solo alla fine del documento, **mai** alla fine delle unità intermedie, perché il principio inderogabile della sezione 2.2 impone che lo swipe orizzontale non si blocchi se non al termine assoluto del container del testo.

---

## 8. Layout Consultazione Rapida

### 8.1 Caso d'uso

La Consultazione Rapida è il Layout per **trovare un punto specifico** del documento, non per leggerlo dall'inizio. È pensato per uso in udienza, ricerca veloce di un articolo specifico, sessioni di studio dove l'utente lavora su più articoli o paragrafi sparsi attraverso il documento.

Esempio canonico: sto preparando un capitolo della tesi sulla responsabilità aquiliana, e voglio consultare cinque articoli specifici del codice civile (1223, 1226, 1227, 2043, 2058). In Consultazione Rapida apro le tendine dei rispettivi rami dell'albero gerarchico (Libro IV → Titolo I → Capo III per i primi tre, Libro IV → Titolo IX per gli ultimi due), espando i cinque articoli, e li leggo o consulto in qualsiasi ordine senza dover scorrere tutto il resto.

### 8.2 Presentazione strutturale: albero gerarchico collassabile

La Consultazione Rapida si presenta come una **schermata interna al documento** (non come finestra separata), in cui inizialmente sono esposte solo le voci del **livello gerarchico più alto** del documento.

Ogni voce è un **pulsante a tendina collassabile**. Al doppio tap, la tendina si espande mostrando sotto di sé le voci del livello immediatamente inferiore. Si scende così livello per livello (Libro → Titolo → Capo → Sezione → Articolo nei codici; Parte → Capitolo → Sezione → Paragrafo numerato nei manuali; voce → sotto-voce → paragrafo nelle voci EdD) fino al **livello-foglia** (articoli per i codici, paragrafi numerati per i manuali, eccetera).

Al doppio tap sul livello-foglia, il **contenuto testuale completo dell'unità** si espande sotto, identico a come si presenta in Lettura Continua per quella stessa unità. Tutti gli elementi (intestazione, commi, schede operative, note, apparato) sono presenti e accessibili via swipe.

Più unità possono essere espanse simultaneamente, **senza limite numerico**. L'utente può tenere aperti cinque, dieci, venti articoli contemporaneamente, e la struttura ad albero li mostra come rami espansi all'interno del documento collassato per il resto.

Ogni espansione e ogni compressione è un **toggle**: doppio tap su un articolo espanso lo richiude. VoiceOver annuncia *"espanso"* o *"nascosto"* dopo l'azione, come per le tendine standard di iOS.

Lo stato dell'albero è **persistente per documento** (vedi principio generale 2.5). Quando l'utente riapre il documento in Consultazione Rapida, lo trova esattamente come l'aveva lasciato.

### 8.3 Etichette delle voci dell'albero

Ogni voce dell'albero gerarchico porta nell'etichetta, oltre al proprio numero o titolo, due informazioni di summary che orientano l'utente prima di entrare:

- l'**intervallo degli elementi del livello immediatamente inferiore** che essa contiene;
- l'**intervallo di pagine del file originale** che essa copre.

La regola si applica uniformemente a tutti i livelli e a tutti i tipi di documento, dando luogo a etichette del genere:

- *"Libro IV, delle obbligazioni, titoli da I a IX, pagine da 245 a 560"* (codice civile, livello alto);
- *"Capo III, dell'inadempimento delle obbligazioni, articoli da 1218 a 1229, pagine da 287 a 295"* (codice civile, livello prossimo agli articoli);
- *"Parte prima, le nozioni di base, capitoli da I a IV, pagine da 1 a 145"* (manuale, livello alto; titolo d'esempio);
- *"Sezione III, la rappresentanza processuale, paragrafi da 12 a 18, pagine da 60 a 75"* (manuale, livello prossimo ai paragrafi);
- *"Voce Responsabilità precontrattuale, autore Castronovo, sotto-voci da I a V, pagine da 1 a 87"* (voce EdD, livello alto);
- *"Capitolo 1, obbligazioni in generale, paragrafi da 1 a 8, pagine da 1 a 24"* (appunti personali con tre livelli).

Quando l'utente swipa attraverso l'albero, VoiceOver legge ciascuna etichetta per intero, e l'utente capisce immediatamente cosa contiene il ramo prima di decidere se aprirlo. La cascata informativa è naturale: scendendo di un livello, l'utente arriva a sapere via via di più sulla struttura specifica.

### 8.4 Pagina del file originale come unica indicazione di pagina

Nelle etichette delle voci dell'albero compare **solo l'intervallo di pagine del file originale**, indipendentemente dallo stato del toggle generale dell'app. La pagina di visualizzazione locale non viene esposta in questo Layout: la Consultazione Rapida ha come scopo l'orientamento strutturale e la citazione esterna, dove la pagina di visualizzazione non aggiunge informazione utile.

Per documenti privi del concetto di pagina del file originale (XML AKN di Normattiva, EPUB IPZS), le etichette delle voci non riportano alcun riferimento di pagina.

### 8.5 Controlli specifici in barra strumenti

Quando il Layout attivo è Consultazione Rapida, accanto al selettore di Layout in barra strumenti compaiono tre controlli specifici di questo Layout.

**Pulsante "Reset struttura"**: la cui etichetta VoiceOver estesa aggiunge *"comprimi tutto"*. Cliccandolo, si apre un **pop-up di conferma** (con Conferma e Annulla) che contiene anche un testo visivo esplicito che descrive l'effetto, utile per gli utenti vedenti che non sentono l'annuncio VoiceOver. Confermando, tutte le tendine espanse del documento si richiudono e l'albero torna alla struttura di base con solo le voci del livello più alto esposte.

**Due frecce di navigazione, `<` e `>`**: permettono di saltare rapidamente fra unità del livello-foglia espanse. Il comportamento è "vai al prossimo elemento espanso nel documento" e "vai al precedente elemento espanso nel documento": il focus si sposta sull'intestazione dell'articolo (o paragrafo numerato) successivo aperto, ignorando tutto quello che c'è in mezzo (livelli collassati, altri rami dell'albero). Quando un solo elemento del livello-foglia è espanso (o nessuno), entrambe le frecce sono **oscurate**: non cliccabili, annunciate da VoiceOver come "non disponibili".

Il pattern delle frecce ricalca quello standard di iOS per la navigazione fra risultati di ricerca testuale, quindi non c'è nulla di nuovo da imparare per l'utente.

### 8.6 Apertura e chiusura del livello-foglia

Quando l'utente fa doppio tap sul livello-foglia (per esempio sull'intestazione dell'articolo 2043), l'elemento si espande mostrando sotto di sé il contenuto testuale completo dell'unità: intestazione e rubrica dell'articolo, eventuale scheda operativa (per i codici penali), commi del testo, note dell'apparato, eccetera. Tutto come si presenterebbe in Lettura Continua per quella stessa unità.

Il **focus VoiceOver resta sul pulsante** dell'intestazione dell'articolo (il pulsante che è stato cliccato). VoiceOver pronuncia *"espanso"* dopo l'azione. Per **entrare nel contenuto** appena espanso, l'utente fa **uno swipe a destra** che lo porta al primo elemento del contenuto (la rubrica, oppure il primo comma, eccetera).

Per **richiudere** un articolo espanso, l'utente fa doppio tap sull'intestazione stessa, riposizionandosi sul pulsante se non era già lì. VoiceOver pronuncia *"nascosto"* dopo l'azione.

### 8.7 Transizione fra Consultazione Rapida e Lettura Continua

Il passaggio fra i due Layout principali avviene attraverso il selettore di Layout in barra strumenti, e ha due caratteristiche da memorizzare.

**Da Consultazione Rapida a Lettura Continua:**

Il **focus VoiceOver resta sull'elemento corrente** dell'utente. Se l'utente era sul comma 2 dell'articolo 2043 in Consultazione Rapida, è ancora sul comma 2 dell'articolo 2043 in Lettura Continua, ma adesso il documento si presenta come Lettura Continua e gli swipe successivi lo portano avanti nel flusso normale del documento (al comma 3 se c'è, all'articolo 2044, eccetera).

In Lettura Continua **gli elementi della struttura sono esposti ma non sono collassabili**. Tutto il contenuto è in sequenza, senza tendine. Questa è la differenza strutturale fra i due Layout.

**Da Lettura Continua a Consultazione Rapida:**

L'app **ripristina l'ultimo stato della Consultazione Rapida** del documento (quali tendine erano aperte, quali articoli erano espansi), così come l'utente l'aveva lasciata.

Il **focus si posiziona sull'elemento dove l'utente era in Lettura Continua**, anche se nello stato ripristinato dell'albero quell'elemento è collassato. In tal caso il focus è sul pulsante dell'intestazione dell'articolo (o paragrafo numerato) collassato; un doppio tap lo riespande immediatamente, e l'utente è di nuovo dentro al contenuto, esattamente dove aveva lasciato in Lettura Continua.

Questa scelta è coerente con il principio del "filo del pensiero": il focus segue la sequenza temporale di interazione dell'utente, indipendentemente dallo stato visivo dell'albero.

### 8.8 Comportamento uniforme indipendentemente dalla struttura del documento

La Consultazione Rapida funziona in modo uniforme per tutti i documenti, senza eccezioni di comportamento o ottimizzazioni speciali per casi particolari.

Quando un livello contiene molte voci (un libro del codice civile può contenere dieci o più titoli), l'utente swipa attraverso di esse normalmente. La velocità è gestibile perché ogni etichetta è breve e informativa; per salti più rapidi l'utente può comunque usare il rotor di VoiceOver su "intestazioni" che attraversa solo i titoli ignorando altri elementi.

Quando un documento ha una sola voce di intestazione del livello più alto (un saggio breve, una voce enciclopedica senza sotto-voci, un manuale piccolo), la Consultazione Rapida funziona ugualmente — magari con valore d'uso inferiore, ma senza ostacoli. In casi davvero estremi (documenti praticamente piatti), l'utente userà altri Layout.

### 8.9 Integrazione con la ricerca testuale

La ricerca testuale interna al documento (vedi sezione 13) funziona indipendentemente dal Layout attivo. Quando avviata in Consultazione Rapida, l'esito si presenta tipicamente in **Lettura Continua come fallback uniforme**: l'utente atterra direttamente sul risultato (o naviga fra più risultati con le solite frecce standard), e Lettura Continua è la vista naturale per leggere il risultato in contesto. La ricerca testuale non è quindi un elemento strutturale del Layout Consultazione Rapida. Dal 2026-10-19 (build 60) la
ricerca è quella del § 13.3: dalla Consultazione Rapida si apre la schermata «Cerca nel libro» (pulsante o Comando F), e il
risultato scelto si legge in Lettura Continua; fra i risultati si passa col rotore «Risultati della ricerca», con Comando
G e Maiuscole Comando G o con le frecce in barra.


---

## 9. Scarto del Layout Apparato Critico e nuova architettura a tre Layout

### 9.1 Decisione strutturale

La prima impostazione del progetto prevedeva quattro Layout di output per uno stesso documento: Lettura Continua, Consultazione Rapida, Apparato Critico, Dottrina Inline. Nel corso della sessione fulcro 10 è emerso che il Layout Apparato Critico, una volta esaminato a fondo, **si sovrappone funzionalmente** alle capacità già garantite dagli altri Layout e dalle azioni personalizzate trasversali dell'app.

In particolare, le esigenze d'uso che si pensava potessero giustificare l'Apparato Critico — leggere il documento privilegiando l'apparato critico rispetto al corpo, approfondire un istituto già conosciuto cercando spunti dottrinali e giurisprudenziali, scorrere selettivamente solo certe categorie di apparato — risultano in pratica già coperte:

- **Lettura Continua** già governa il trattamento delle note per lunghezza (sei livelli MICRO, SHORT, MEDIUM, LONG, VERY_LONG, MEGA), con regole di piazzamento, memory refresh, annunci e gesti di salto che permettono di valorizzare l'apparato critico in funzione delle esigenze dell'utente;
- **Dottrina Inline** copre esattamente il caso in cui le note siano parte integrante del ragionamento autoriale e vadano valorizzate inline nel flusso;
- **Consultazione Rapida** copre il caso in cui l'utente cerchi un punto specifico del documento per leggerne il commento;
- la funzione di **scarico delle risorse visive** (sezione 7.9) copre il caso delle informazioni dell'apparato che non possono essere lette in sequenza;
- i **sistemi di segnalibri e sottolineature** coprono il caso dello studio attivo e della costruzione di percorsi personali attraverso il materiale.

Inoltre la distinzione fra Apparato Critico e Dottrina Inline si è rivelata sfumata: entrambi presuppongono che corpo e apparato siano letti, ed entrambi valorizzano le note. Quattro Layout di cui due funzionalmente vicini erano fonte di confusione concettuale, non di valore aggiunto.

### 9.2 Architettura finale a tre Layout

ScaboPDF prevede dunque **tre Layout** di output:

- **Lettura Continua** (sezione 7);
- **Consultazione Rapida** (sezione 8);
- **Dottrina Inline** (sezione 10).

Il selettore di Layout in barra strumenti propone esclusivamente queste tre opzioni. Niente Apparato Critico.

### 9.3 Layout Audiolibro come possibile estensione futura

Nel corso della sessione fulcro 10 si è esplorata l'ipotesi di un Layout alternativo al posto dell'Apparato Critico. Fra le proposte considerate, una sola si è rivelata genuinamente non ridondante rispetto agli altri Layout: il **Layout Audiolibro**.

Caratteristiche di questo Layout, qualora venisse implementato in futuro:

- lettura puramente immersiva, **senza alcuna interazione** richiesta all'utente e senza alcuna struttura visibile o annunciata;
- soppressione di **tutti** i marker di transizione strutturale (segnale acustico di nuova unità, annunci tipo *"Articolo 1218, Responsabilità del debitore"*, annunci di fine capitolo, eccetera);
- soppressione degli annunci di apparato (note, schede operative);
- flusso vocale continuo come un audiolibro registrato, ideale per ascolto in macchina, mentre si cucina, prima di addormentarsi, in palestra, e in qualunque situazione dove non si può interagire con il telefono.

La differenza con la lettura continua automatica già esistente come modalità di Lettura Continua è chiara: nella Lettura Continua automatica gli annunci di transizione restano (perché l'utente potrebbe voler interagire da un momento all'altro), mentre nel Layout Audiolibro sono tutti soppressi (perché l'utente ha **scelto** di non interagire).

Questa estensione è esplicitamente **rinviata a edizione successiva post-pubblicazione** e non fa parte dell'MVP né delle prime release. È documentata qui come idea di sviluppo futura.

---

## 10. Layout Dottrina Inline

### 10.1 Caso d'uso e filosofia

La Dottrina Inline è il Layout pensato per i saggi, gli articoli di rivista, le monografie dottrinali — tutti i documenti in cui **la nota a piè di pagina è parte integrante del ragionamento autoriale**, e non una mera appendice di approfondimento opzionale. In questi testi, l'autore costruisce l'argomentazione anche e soprattutto nelle note: citando sentenze, discutendo posizioni avversarie, sviluppando digressioni che nel corpo del testo non starebbero. Saltare le note equivale a perdere metà dell'opera.

Caso d'uso paradigmatico: stai leggendo un articolo di Castronovo sulla responsabilità precontrattuale. L'autore nel corpo del testo richiama una sentenza della Cassazione, e in nota la commenta per quindici righe spiegando perché la motivazione della Corte è insufficiente sotto il profilo sistematico. Saltare la nota significa perdere il cuore dell'argomentazione critica dell'autore.

In questo Layout, il corpo del testo e le note **sono trattati come un unico discorso** che VoiceOver legge in sequenza al posto giusto, con segnali acustici discreti che marcano l'ingresso e l'uscita dalle note. Il flusso autoriale del documento si ricompone integralmente nell'ascolto.

### 10.2 Differenza marcata rispetto a Lettura Continua

Ciò che distingue strutturalmente la Dottrina Inline dalla Lettura Continua è una scelta sola, ma fondamentale: **in Dottrina Inline ogni nota viene letta a fine frase del richiamo, indipendentemente dalla sua lunghezza**.

Anche una nota MEGA di tremila caratteri, anche un mini-saggio di cinque minuti, viene letto inline al posto giusto, alla fine della frase che la richiama. Non c'è differimento a fine paragrafo, fine comma, fine articolo. Non c'è raggruppamento. Non c'è memory refresh contestuale (la nota è già subito dopo il richiamo). Non c'è annuncio di durata prima delle note lunghe.

Questa scelta è coerente con la filosofia del Layout: l'utente che sceglie Dottrina Inline ha **accettato** di ascoltare il documento così come è stato scritto, con tutte le sue digressioni nel posto giusto, e accetta che le note lunghe possano spezzare il ritmo del corpo. Chi non vuole questo comportamento usa Lettura Continua, che differisce le note lunghe a fine paragrafo numerato.

### 10.3 Disabilitazione automatica per documenti senza note

Quando il documento aperto non contiene alcuna nota a piè di pagina (per esempio: un manuale tipo v27, un compendio come v32, un atto normativo Normattiva puro), il Layout Dottrina Inline è **automaticamente disabilitato**. Il selettore di Layout in barra strumenti lo mostra come non selezionabile, con motivazione esplicita annunciata da VoiceOver (analogamente al meccanismo `layouts_disabled` già previsto a livello di Layer 1).

L'utente che apre uno di questi documenti vedrà solo Lettura Continua e Consultazione Rapida come Layout selezionabili.

### 10.4 Sei regimi acustici per le sei lunghezze di nota

Le note del Layout Dottrina Inline sono trattate secondo i **sei regimi acustici** corrispondenti ai sei livelli di lunghezza già definiti per il Layer 1: MICRO, SHORT, MEDIUM, LONG, VERY_LONG, MEGA.

A ciascun livello è associato un **segnale acustico di apertura** e un **segnale acustico di chiusura**, di **incisività progressivamente crescente** dal regime MICRO al regime MEGA. Sei suoni distinti, prodotti dal maintainer del progetto, che permettono all'utente di percepire immediatamente, all'apertura della nota, quanto sostanziosa sarà la nota in arrivo: un segnale discretissimo per le note MICRO, un segnale incisivo al massimo per le note MEGA che annunciano mini-saggi.

Importante: la conoscenza acustica del regime arriva all'utente **esclusivamente** dal segnale acustico, senza alcun annuncio verbale di durata o caratterizzazione. Niente *"nota lunga, due minuti"* prima della lettura. Niente *"approfondimento dottrinale"* prima di una MEGA. Il segnale acustico fa tutto il lavoro di comunicazione, e l'utente che riconosce il segnale del regime MEGA sa di stare per entrare in una nota sostanziosa.

La filosofia è coerente con il principio del flusso autoriale ininterrotto: l'app non si interpone con voci proprie fra il corpo e la nota.

### 10.5 Nessun memory refresh in Dottrina Inline

A differenza di quanto avviene in Lettura Continua per le note differite, in Dottrina Inline **non c'è memory refresh** in nessun regime di lunghezza. La nota è sempre letta a ridosso del richiamo, e l'utente è ancora nel pieno contesto sintattico e semantico della frase appena ascoltata. Riprodurre la frase del richiamo subito dopo averla detta sarebbe ridondante e fastidioso.

L'unica eccezione a questa regola è il caso di **note plurime nella stessa frase** (sezione 10.7), in cui un rapidissimo refresh testuale serve a riagganciare ogni singola nota al suo specifico punto di richiamo nel corpo.

### 10.6 Frazionamento delle note lunghe per granularità

Quando una nota è più lunga del **target di granularità di lettura** impostato dall'utente per i testi discorsivi (i quattro valori 400, 600, 900, 1200 caratteri), la nota viene **frazionata in elementi successivi** secondo le stesse regole della granularità applicata al corpo del testo:

- nessuna divisione interna a una frase;
- nessun attraversamento di unità strutturale (anche se nel caso della nota la "unità strutturale" è la nota stessa);
- ogni elemento inizia all'inizio di una frase e finisce a un punto fermo (a meno di iniziare all'inizio della nota e finire alla sua fine).

Una nota di 3000 caratteri con granularità 600 diventa cinque elementi swipabili in sequenza. L'utente può scorrerli uno per uno via swipe orizzontale, riascoltare il blocco precedente con swipe a sinistra, mettere in pausa fra un blocco e l'altro, eccetera.

Il **segnale acustico di apertura** del regime di lunghezza della nota scatta **una sola volta**, quando il focus VoiceOver entra nel primo elemento della nota. Il **segnale acustico di chiusura** scatta una sola volta, quando il focus lascia l'ultimo elemento della nota (cioè quando l'utente swipa dall'ultimo blocco della nota al primo elemento successivo, che sarà di nuovo nel corpo del testo).

Questa regola di frazionamento si applica coerentemente anche a Lettura Continua, dove però il punto di ingresso della nota è diverso (differito a fine paragrafo numerato per le lunghezze MEDIUM e oltre, anziché a fine frase del richiamo come in Dottrina Inline).

**Il meccanismo e la decisione del maintainer del 2026-10-16.** Il meccanismo è uno solo (`fractionLongNoteSegments`, nato per gli atti AKN e condiviso dal 2026-08-10, quando le note lunghe ricucite hanno preso il regime delle note normative lunghe): la soglia è la granularità del corpo (400 caratteri; 1.200 per i volumi oltre le 1.500 pagine), i pezzi si chiudono a confini di frase (a confini di parola solo dentro una frase più lunga della soglia), il primo pezzo porta il ruolo di nota, l'annuncio e il regime acustico della nota intera, i pezzi seguenti sono muti. Fino alla build 54 lo applicavano gli atti AKN, l'officina Mac, il runner delle reti e la porta d'importazione di sviluppo, ma non l'iPad quando elaborava da sé un PDF: lo stesso libro suonava diverso secondo chi l'aveva preparato. **Decisione:** le note lunghe si frazionano anche quando l'iPad elabora da sé un PDF, come già fanno il Mac, il runner e gli atti AKN; la lettura deve essere la stessa chiunque l'abbia preparata (vedi § 12.12, quattro decisioni del 2026-10-16).

**Realizzato nella build 55 (2026-10-16).** La catena condivisa (`ScaboChain`) fraziona per difetto: iPad, iPhone e Mac danno la stessa lettura a parità di ingressi, con l'innesto del Mac spento (verificato byte per byte su 52 volumi e due generazioni di iOS; con l'innesto acceso, la politica predefinita del Mac, cambiano solo i 5 volumi dell'indice analitico). Sui 52 volumi di prova cambiano 29 libri, circa 5.360 note in Lettura Continua; ogni nota frazionata si ricompone esattamente nella nota di prima (lettere e cifre identiche su tutti i volumi; in 11 note di un volume la ricomposizione differisce solo per spazi doppi ridotti a uno, dentro pezzi spezzati a parola). Sui pezzi di seguito valgono il salto «Vai al testo del richiamo» e il riquadro visivo della nota; il rinfresco di contesto resta sul solo primo pezzo. Ai libri già aperti la novità arriva con l'offerta «Lettura migliore disponibile» (cura 55); alle letture del Mac no, perché le frazionavano già. Due scarti dalla lettera di questa sezione, dichiarati e portati al maintainer: (a) il meccanismo condiviso divide a parola DENTRO una frase quando la frase supera la soglia (circa un confine su tre) e lo spezzatore di frasi non riconosce le iniziali doppie degli autori, sicché alcuni pezzi sono molto brevi; (b) il **segnale di chiusura** della nota non è mai stato costruito (non c'è il suono): oggi la fine di una nota frazionata si riconosce solo dal pezzo che segue, che non è più nota. Numeri e misure: `docs/CARRYOVER.md`, STATO del 2026-10-16 pomeriggio.

**I confini dei pezzi (build 56, giro «cura delle note» del 2026-10-16 sera; decisione 2 del maintainer, § 12.12).** Lo
scarto (a) è curato nel meccanismo condiviso (`notePieces`, ScaboCore: iPad, Mac e atti AKN restano identici). La regola:
1. le frasi sono quelle dello spezzatore del corpo, più due regole che valgono solo nelle note: una sigla di iniziali
   multiple non chiude la frase (il cognome resta con le iniziali), e nemmeno le abbreviazioni delle citazioni trovate nel
   corpus come false fini di frase (riviste, enciclopedie, uffici giudiziari, rinvii);
2. ogni pezzo è fatto di frasi intere fino alla soglia T; un pezzo ancora corto (sotto T/2) prende la frase seguente se ci
   sta entro 1,5 T: il pezzo si chiude a fine frase in una finestra attorno alla soglia;
3. solo una frase più lunga di 1,5 T si taglia dentro, nella finestra [T/2, 1,5 T]: dopo un punto e virgola o due punti,
   poi dopo una virgola, in ultima istanza fra due parole; mai subito dopo un'iniziale, una sigla o un'abbreviazione;
4. un pezzo sotto i 40 caratteri si unisce al vicino se l'unione resta entro 1,5 T; i pezzi sono tratti contigui del testo
   (gli spazi restano quelli della stampa) e la nota si ricompone esattamente.
**Perché 1,5 T (conciliazione della fine frase con la soglia della vista, misurata).** Il corpo già supera la soglia quando
una frase è lunga: la frase intera vince sulla soglia (alla granularità 400 il 5 % dei blocchi del corpo supera i 667
caratteri). Con 1,5 T i pezzi di nota restano sotto ciò che il corpo fa già (al più 600 caratteri alla granularità 400) e i
confini a fine frase passano dal 58 al 77 %; finestre più larghe (1,75 T, 2 T) danno più fini di frase ma celle più alte
del corpo. Misura sui 52 volumi: tagli fra parole 4.460 → 7, confini dopo le iniziali 709 → 0, dopo un'abbreviazione 616 →
0, pezzi sotto i 40 caratteri 1.140 → 8; negli atti AKN tagli fra parole 503 → 0. **Ambito: solo le note.** Il corpo resta
com'è: applicare le due regole in più anche al corpo sposterebbe 726 confini di blocco in 357 paragrafi di 38 volumi (con
le annotazioni ancorate a quei blocchi) e lo spezzatore di frasi è condiviso con il riconoscimento dei titoli. **Costo
dichiarato:** le annotazioni fatte con la build 55 su un pezzo di nota che ora sta a cavallo di due pezzi nuovi diventano
«da ricollocare» dopo la rielaborazione (mai spostate a caso, § 12.14); «Torna alla lettura precedente» le restituisce.
Lo scarto (b), il segnale di chiusura, resta per un giro dedicato ai suoni (decisione 3 del maintainer).

### 10.7 Note plurime nella stessa frase

Quando una frase del corpo contiene **più richiami a note** (esempio: *"secondo Bianca (12) e Castronovo (13), invece, la responsabilità non è contrattuale (14)"*), tutte le note vengono lette **in sequenza a fine frase**, nell'ordine in cui i richiami compaiono nel corpo.

Per **ciascuna nota**, indipendentemente dalla sua posizione nella sequenza — inclusa la prima — l'app premette due elementi:

primo, un **rapido refresh testuale** di 3-4 parole che include la parola del corpo a cui è apposto il numero di nota, più poche parole adiacenti per minimo contesto sintattico. Esempi: *"secondo Bianca"*, *"e Castronovo"*, *"non è contrattuale"*.

secondo, il **segnale acustico di apertura del regime di lunghezza** specifico di quella nota (uno dei sei suoni di incisività crescente).

Esempio della sequenza completa che l'utente ascolterebbe nella frase di cui sopra (immaginando nota 12 SHORT, nota 13 LONG, nota 14 MEGA):

- frase del corpo letta;
- *"secondo Bianca"* + segnale di apertura SHORT + lettura della nota 12 + segnale di chiusura SHORT;
- *"e Castronovo"* + segnale di apertura LONG + lettura della nota 13 (eventualmente frazionata) + segnale di chiusura LONG;
- *"non è contrattuale"* + segnale di apertura MEGA + lettura della nota 14 (eventualmente frazionata) + segnale di chiusura MEGA;
- prosecuzione del flusso con la frase successiva del corpo.

I segnali acustici di apertura e chiusura sono **diversi fra una nota e la successiva** se le note hanno regimi di lunghezza diversi, esattamente come si è descritto in sezione 10.4. L'utente percepisce non solo l'arrivo di ciascuna nota ma anche la sua entità rispetto alle altre della stessa frase.

Non c'è alcun **tetto massimo** al numero di note plurime in una frase: la regola scala uniformemente. Anche dieci note nella stessa frase vengono lette in sequenza con il loro refresh e il loro segnale acustico, senza interruzioni interattive o richieste all'utente. Le note dense sono parte della natura del documento, e Dottrina Inline rispetta quella densità.

### 10.8 Granularità del corpo del testo

In Dottrina Inline si applica la stessa **granularità di lettura per testi discorsivi** di Lettura Continua: i quattro target predefiniti (400, 600, 900, 1200 caratteri), il default globale nelle impostazioni dell'app, il controllo rapido in barra strumenti, la persistenza per documento. Vedi sezioni 7.6 e 7.7 per i dettagli.

Anche i vincoli inderogabili sul raggruppamento sono i medesimi: nessun attraversamento di unità strutturale, nessuna divisione interna a una frase. La granularità del corpo e quella delle note (sezione 10.6) sono governate dallo stesso parametro impostato dall'utente: scegliere granularità 600 significa che gli elementi del corpo e gli elementi delle note frazionate avranno entrambi target 600.

### 10.9 Gesti e azioni personalizzate

Non sono previste **azioni personalizzate specifiche** per il Layout Dottrina Inline. L'impianto generale dell'app copre completamente le esigenze:

- per **saltare una nota in corso di lettura**, l'utente swipa orizzontalmente avanti fino al primo elemento successivo alla nota (cioè la frase del corpo che la segue). Lo strumento è VoiceOver standard, niente azione personalizzata aggiuntiva;
- per **riascoltare una porzione della nota**, l'utente swipa indietro al blocco precedente con i gesti standard;
- per **aggiungere segnalibro** o **aggiungere sottolineatura** sugli elementi della nota o del corpo, valgono le stesse azioni personalizzate disponibili in tutto il documento (sezione 7.12);
- per **uscire dalla Dottrina Inline** e passare a Lettura Continua o Consultazione Rapida, il selettore di Layout in barra strumenti opera la transizione con le regole già definite in sezione 8.7 (focus mantenuto sull'elemento corrente).

L'unica peculiarità del Layout, dal punto di vista dell'interazione con l'utente, sta nei segnali acustici di apertura e chiusura delle note: tutto il resto è uniforme con il comportamento generale dell'app.

---

## 11. Split screen

### 11.1 Disponibilità e attivazione

Lo split screen è una funzione disponibile **solo su iPad**, per ragioni di semplicità e perché lo schermo dell'iPhone è troppo piccolo per ospitare due documenti affiancati in modo utile.

Si può attivare in due modi:

- dalla **pagina principale** dell'app;
- da **dentro un file** già aperto: in questo caso il documento corrente resta in una metà dello schermo, e la seconda metà che si affianca parte dalla Home, lasciando all'utente la scelta di quale documento aprirvi.

All'uscita dallo split screen, l'utente sceglie **quale delle due schermate chiudere**, e quella che resta torna a occupare lo schermo intero.

### 11.2 Struttura visiva e container di accessibilità

Lo schermo in split screen è organizzato, dall'alto verso il basso, così:

- in cima, a tutta larghezza, la **barra di split screen** (un container di accessibilità autonomo);
- subito sotto, affiancate, le **due barre strumenti delle singole schermate** (due container autonomi, una per metà), ciascuna identica alla barra strumenti che la schermata avrebbe a schermo intero ma limitata alla propria metà;
- sotto, affiancate, le **due aree di testo** dei due documenti (due container autonomi, una per metà);
- fra le due metà, la **linea verticale di divisione** (un container autonomo).

In totale, con split screen attivo, si hanno da cinque a sei container di accessibilità: testo A, barra A, testo B, barra B, barra di split, ed eventualmente la linea verticale di divisione. Ciascun container è chiuso al proprio interno secondo il principio generale della sezione 2.3: lo swipe orizzontale dentro un container non scavalca mai verso un altro.

### 11.3 La barra di split screen

La barra di split screen è una striscia orizzontale sottile, lunga tutto lo schermo, posta in cima. Contiene, da sinistra a destra:

- **tutto a sinistra**, la **X di chiusura del documento di sinistra**;
- **al centro**, la **tripletta di parallelizzazione** (tre tasti mutuamente esclusivi, vedi sezione 11.4) e, quando il regime intermedio è attivo, i **due tasti di sotto-regime** (segui-pagina contro segui-livello, vedi sezione 11.5); più le **due frecce di spostamento della linea centrale** (vedi sezione 11.6);
- **tutto a destra**, la **X di chiusura del documento di destra**.

Le due X di chiusura seguono la prassi consueta dell'app: click, pop-up di conferma/annulla con spiegazione testuale visibile (principio bi-modale, sezione 2.1).

### 11.4 I tre regimi di parallelizzazione

Lo scorrimento delle due schermate può essere collegato secondo tre regimi, governati da una **tripletta di tasti mutuamente esclusivi** (solo uno attivo per volta) nella barra di split. Il tasto attivo è evidenziato visivamente, e VoiceOver, passandovi sopra, annuncia "selezionato".

**Autonomia totale**: le due schermate sono completamente indipendenti. Scorrere o navigare in una non ha alcun effetto sull'altra.

**Collegamento parziale (regime intermedio)**: le due schermate sono collegate secondo un sotto-regime configurabile (sezione 11.5).

**Parallelismo assoluto**: sincronizzazione di ogni singolo swipe. Ogni avanzamento di un elemento nella schermata-guida produce un avanzamento di un elemento nell'altra, in lock-step totale a livello del singolo elemento. È il regime adatto quando i due documenti sono sostanzialmente identici nella struttura elemento per elemento (per esempio la stessa edizione in due copie, o un testo e una sua copia annotata dove ogni elemento corrisponde).

### 11.5 Sotto-regime del collegamento parziale: segui-pagina contro segui-livello

Quando l'utente attiva il regime intermedio (collegamento parziale), accanto alla tripletta di parallelizzazione compaiono **due tasti aggiuntivi**, anch'essi mutuamente esclusivi, evidenziati visivamente e annunciati da VoiceOver con "selezionato": *"segui pagina"* e *"segui livello"*. Questi due tasti compaiono solo quando il regime intermedio è attivo, e scompaiono quando l'utente seleziona autonomia totale o parallelismo assoluto.

Con **"segui pagina"** attivo, quando la schermata-guida cambia pagina, anche l'altra cambia pagina; ma all'interno della pagina lo scorrimento è indipendente.

Con **"segui livello"** attivo, quando la schermata-guida passa a una nuova unità strutturale (un nuovo articolo, un nuovo paragrafo numerato, eccetera), anche l'altra avanza di un'unità strutturale.

Questa distinzione risolve elegantemente il caso dei documenti con strutture diverse. Se le due schermate contengono documenti strutturalmente disomogenei (per esempio un manuale e un codice), l'utente sceglie *"segui pagina"*, che funziona sempre perché la pagina di visualizzazione esiste per qualsiasi documento. Se invece i due documenti hanno strutture allineate (lo stesso codice in due edizioni, un testo e il suo commento articolo per articolo), l'utente sceglie *"segui livello"* e ottiene l'allineamento strutturale. La scelta è in mano all'utente, e l'app non deve indovinare nulla né disabilitare alcun regime.

### 11.6 Comando dinamico della schermata attiva

Poiché VoiceOver è uno solo, l'utente agisce su una sola schermata per volta: quella in cui sta operando. Nei regimi di collegamento (parziale e assoluto), la schermata su cui l'utente sta agendo è quella che **comanda**, e l'altra **segue**. Se l'utente sposta il focus nell'altra schermata e comincia a operare lì, i ruoli si invertono naturalmente: la seconda diventa guida, la prima segue. Non serve designare una schermata fissa come guida, perché il focus VoiceOver unico risolve da sé ogni ambiguità.

*[23 dicembre 2026: dalla build 77 comanda anche chi scorre col dito, senza VoiceOver. Dalla 78 passare col cursore da una metà all'altra non vale più come uno spostamento: la metà appena lasciata resta dov'è, e i ruoli si invertono quando nell'altra ci si muove davvero. Dalla 79 non vale come uno spostamento nemmeno il posarsi di VoiceOver da sé, tornando da un'altra app, prima che il cursore sia di nuovo al suo punto.]*

### 11.7 Linea verticale di divisione e suo spostamento

La linea verticale di divisione fra le due metà è resa **percettibile a VoiceOver come elemento agganciabile**, così l'utente che trascina il dito verso il centro dello schermo sente dove cade il confine fra le due schermate. È un container autonomo e separato dai container di testo, per evitare il focus hijacking (coerentemente con la sezione 2.2 e 2.3).

All'attivazione dello split screen, la linea parte sempre dal **centro perfetto** dello schermo. Le **due frecce di spostamento** nella barra di split permettono di spostare il confine un po' verso destra o verso sinistra, per dare più spazio a una delle due schermate.

### 11.8 Passaggio del focus fra le schermate

Il passaggio del focus VoiceOver da una schermata all'altra avviene con i gesti di sistema standard: l'esplorazione manuale (il dito che tocca l'altra metà) e lo scrub a due dita. Non è previsto né necessario alcun gesto speciale definito dall'app. La percettibilità della linea centrale come container autonomo aiuta l'utente a orientarsi e a sapere sempre in quale metà si trova.

**Con una tastiera esterna (giro «accessibilità e completamento», 2026-10-18; WCAG 2.1.1 e 2.1.2).** I comandi di lettura
da tastiera (pannello «Comandi da tastiera» delle Impostazioni) valgono per la metà che comanda (§ 11.6): quella in cui si
sta operando, o, dalla barra di split e dalla linea, l'ultima che ha comandato. Due comandi scelgono la metà — Comando
Opzione freccia sinistra e Comando Opzione freccia destra — e portano lì anche il fuoco di VoiceOver (nel codice; con
VoiceOver non ancora verificato). Esc chiede se
chiudere la metà che comanda, come il suo «Indietro»; nella domanda Esc annulla e A capo chiude, quindi dallo split si esce
con la sola tastiera. Non sono gesti: i gesti di VoiceOver restano quelli di sistema (§ 2.4). Nello split la metà che
comanda non ha ancora un segno visivo per chi usa la tastiera senza VoiceOver (decisione aperta, WCAG 2.4.7).

### 11.9 Persistenza dello split screen

Coerentemente con il principio di riapertura nello stato di chiusura (sezione 2.5), lo split screen è persistente. Se l'utente chiude l'app mentre è in split screen, alla riapertura ritrova lo split screen attivo con gli stessi due documenti, lo stesso regime di parallelizzazione (e l'eventuale sotto-regime segui-pagina o segui-livello), la stessa posizione della linea centrale, e lo stato interno di ciascuno dei due documenti (Layout attivo, posizione del focus, granularità, eccetera).

*[22 dicembre 2026: non è così dalla build 22 (nota al § 2.5): l'app parte dalla Home, e lo split si riapre scegliendo di nuovo i due libri. Lo stato dello split si scrive ancora nella libreria, ma nessuno lo rilegge. Le due metà si aprono al loro punto: senza VoiceOver dalla build 77, con VoiceOver dalla 78 (prima partivano dall'inizio del libro, e quell'inizio si salvava al posto del punto vero).]*

---

## 12. Libreria, organizzazione e importazione

### 12.1 Navigazione a tab e struttura della Home

L'app ha una navigazione a **tab posti in basso**: la **Home** (tab di default, a sinistra), il tab **Ricerca**, il tab **Impostazioni**. La disposizione precisa e l'eventuale presenza di un ulteriore tab saranno affinate, ma l'impianto è questo.

Sull'iPad, da iPadOS 18, il sistema mostra le schede in una barra galleggiante in alto al centro; sull'iPhone restano in
basso. L'ordine di lettura è lo stesso sui due apparecchi (vedi il principio qui sotto).

La **Home** presenta, dall'alto verso il basso:

- l'intestazione **"Recenti"**, sotto cui compaiono i 4-5 file aperti più di recente, indipendentemente dal workspace di appartenenza;
- l'intestazione **"Workspaces"**, con allineato a destra (raggiunto dal primo swipe dopo il testo "Workspaces") il tasto per **creare un nuovo workspace**;
- l'elenco dei **workspace** dell'utente.

**Principio: l'ordine di lettura segue l'importanza (giro «accessibilità e completamento», 2026-10-18).** In ogni schermata
con le schede — la Home, la Ricerca, le Impostazioni e ogni schermata che vi si apre dentro — VoiceOver legge, nell'ordine:
1. il **titolo della schermata** (un'intestazione);
2. subito dopo le **tre schede** (Home, Ricerca, Impostazioni), con quella selezionata segnata;
3. poi gli **altri comandi** della barra in alto (Indietro, Tag, Affianca, Importa, Opzioni del contenitore, Nuovo tag…);
4. infine il **contenuto** (per la Home: le letture arrivate dal Mac e l'offerta se ci sono, i Recenti, i Workspaces).

Nessun elemento si legge due volte e nessuno si perde. Prima di questo giro, sull'iPad con iPadOS 27 e sull'iPhone, le
schede si leggevano per ultime, dopo tutta la libreria (sull'iPad la barra delle schede sta in alto al centro, ma il
sistema la legge dopo il contenuto; sull'iPad con iPadOS 26.5 il titolo della schermata mancava del tutto). Come si
realizza: l'ordine è dichiarato dall'app e non lasciato al sistema, che lo ha già cambiato fra due generazioni; il
titolo della schermata è un'intestazione dell'app sotto la barra in alto, nello stesso punto e con la stessa misura del
titolo grande di sistema, ma fisso (non si richiude scorrendo); la scheda della Home si chiama «Home» (prima prendeva il
nome «ScaboPDF» dal titolo); nella Ricerca il campo di ricerca sta sopra la lista, sotto il titolo; il pulsante
«indietro» porta il nome della schermata a cui torna, che VoiceOver dice (con iOS 27, nella frase di VoiceOver letta dai
test: «ScaboPDF», poi «Pulsante Indietro»): con iOS 26 è la sola freccia, come prima, con iOS 27 il nome si legge anche
accanto alla freccia (con la sola freccia iOS 27 lo chiamerebbe solo «Indietro»). Se un aggiornamento del sistema
cambiasse la barra delle schede al punto da non riconoscerla, l'app torna all'ordine del sistema (mai elementi persi o
doppi) e i test d'interfaccia diventano rossi. Verifica: su otto schermate (Home, Ricerca, Impostazioni, Comandi da
tastiera, Tag, Segnalibri per tag, un workspace, una cartella) con l'albero d'accessibilità su iPad e iPhone, iOS 26.5 e
27 (`ReadingOrderUITests`); con VoiceOver vero su Home, Ricerca, Impostazioni e un workspace, iOS 27, iPad e iPhone
(`VoiceOverOrderUITests`). Le altre schermate dentro le schede seguono lo stesso meccanismo, senza un test proprio.

### 12.2 Workspace, cartelle, sottocartelle: contenitori organizzativi

I workspace sono **puri contenitori organizzativi**, senza peso specifico e senza impostazioni proprie (non portano un Layout predefinito, una granularità predefinita, eccetera). Servono solo a raggruppare e organizzare i documenti.

La profondità di annidamento è **fissa e limitata a tre livelli di contenitori**:

- **Workspace** (primo livello): può contenere cartelle e/o file;
- **Cartella** (secondo livello, dentro il workspace): può contenere sottocartelle e/o file;
- **Sottocartella** (terzo livello, dentro la cartella): può contenere **solo file**, nessun ulteriore livello di annidamento.

Il percorso più profondo possibile è dunque Workspace → Cartella → Sottocartella → file. Per un utente VoiceOver questo significa al massimo tre passaggi "indietro" per risalire dalla posizione più profonda alla Home.

I **file possono stare a qualsiasi livello**: direttamente nel workspace, dentro una cartella, dentro una sottocartella. Non sono obbligati a stare nel livello più profondo.

### 12.3 Navigazione fra i contenitori

Cliccare su un workspace **cambia schermata**: si entra nel workspace, i Recenti non sono più visibili, in alto compare un tasto **"indietro"**, il titolo della schermata è il nome del workspace, e a destra del titolo c'è il **tasto a tre puntini "Opzioni"** (vedi sezione 12.4).

Cliccare su una cartella prosegue allo stesso modo: nuova schermata, titolo della cartella, tasto Opzioni a destra, tasto "indietro" per risalire al contenitore di livello superiore. Lo stesso per la sottocartella.

All'apertura di un workspace (e dei suoi contenitori interni) sono disponibili **due o tre tasti di ordinamento automatico** dei contenuti: alfabetico, cronologico per data di modifica, cronologico per data di importazione. Sono mutuamente esclusivi, con evidenziazione visiva del tasto attivo e annuncio VoiceOver "selezionato". Non esiste riordino manuale degli elementi.

Dentro i contenitori **non c'è funzione di ricerca**: l'organizzazione è affidata all'ordinamento automatico e ai livelli di annidamento, che bastano. Tutta la ricerca vive nel tab Ricerca (sezione 13).

### 12.4 Meccanismo delle opzioni: sempre il tasto a tre puntini

Ogni elemento gestibile dell'app — workspace, cartella, sottocartella, singolo file — espone **sempre** un proprio tasto a tre puntini "Opzioni", raggiungibile con lo swipe immediatamente successivo all'elemento stesso. Per un file, la sequenza di swipe è: prima il riquadro VoiceOver del file (con il suo nome), poi il suo tasto "Opzioni" annunciato da VoiceOver.

Questa scelta evita di ricorrere a gesti come il triplo tap o il doppio tap con tenuta per attivare i menu contestuali, gesti meno immediati e potenzialmente in conflitto con le personalizzazioni VoiceOver dell'utente. È coerente con il principio generale dell'app: ogni funzione è un elemento esplicito raggiungibile via swipe, mai un gesto nascosto.

Il contenuto del menu "Opzioni" per tipo di elemento:

- **file**: Sposta, Rinomina, Elimina (la collocazione), più l'opzione di visualizzazione del referto di elaborazione (sezione 12.10) e la nota personale: scriverla, modificarla, toglierla (decisione 61, § 12.16). Nessuna funzione "Condividi" (sezione 12.5);
- **sottocartella**: Rinomina, Elimina, Sposta (l'intera sottocartella con il suo contenuto). Nessun "crea sottocartella", perché si è al fondo dell'annidamento;
- **cartella**: Rinomina, Elimina, Sposta, Crea nuova sottocartella;
- **workspace**: Rinomina, Elimina, Crea nuova cartella.

L'eliminazione di un contenitore con contenuto, e di ogni elemento in genere, segue la prassi dell'app: pop-up di conferma/annulla con spiegazione testuale visibile.

### 12.5 Assenza della funzione Condividi

ScaboPDF **non prevede** una funzione di condivisione del documento (né del PDF originale né del documento processato). La scelta è motivata dall'elevata incidenza di materiali protetti da copyright fra quelli trattati dall'app, e dal fatto che l'app sarà pubblicata sull'App Store e disponibile a tutti.

L'eccezione dell'articolo 71-bis L. 633/1941 (sezione 14) copre l'uso personale dell'utente con disabilità, che fa per sé quanto necessario a rendere accessibili i contenuti; ma una funzione di condivisione del documento intero, su un'app pubblica e applicata a materiali a forte densità di copyright, rischierebbe di agevolare violazioni della normativa sulla proprietà intellettuale. L'unica esportazione prevista resta quella mirata delle risorse visive complesse (tabelle, schemi, flowchart) per l'elaborazione di accessibilità personale (sezione 7.9), che è proporzionata e finalizzata.

### 12.6 Modello dei dati: archivio e collocazioni

Il modello dei dati distingue nettamente fra il **file** e la sua **collocazione organizzativa**.

Esiste un **archivio** di tutti i file processati dall'app. Quando un file viene importato e processato correttamente, entra nell'archivio e vi resta in modo permanente. L'archivio vive su iCloud se la sincronizzazione è attiva (file disponibili su tutti i dispositivi), oppure in locale sul dispositivo se iCloud non è attivo; i meccanismi di funzionamento sono identici nei due casi, cambia solo dove risiede fisicamente l'archivio.

I **workspace, le cartelle e le sottocartelle** sono viste organizzative che contengono **collocazioni** di file, non i file stessi. Un file e la sua collocazione sono entità distinte.

La funzione **"Aggiungi file"**, disponibile dentro un workspace, una cartella o una sottocartella, attinge dall'archivio e colloca lì il file scelto. Se quel file è già collocato altrove, "Aggiungi file" ne crea **un'ulteriore collocazione** (una seconda presenza organizzativa dello stesso identico file). L'utente che vuole raggiungere lo stesso file da più punti dell'organizzazione usa "Aggiungi file" più volte; l'utente che vuole evitare duplicazioni lo usa una sola volta.

La funzione **"Sposta"**, fra le opzioni di un file già collocato, prende quella collocazione e la sposta altrove (anche in un altro workspace o in una sua cartella o sottocartella). "Sposta" **non** attinge dall'archivio: opera solo su collocazioni già esistenti, spostandole senza duplicarle.

Conseguenza pratica: la **prima volta** che un file (appena importato e presente nell'archivio ma non ancora collocato) viene messo in un contenitore, si usa "Aggiungi file"; da quel momento, per riposizionarlo si usa "Sposta".

**Il file è un'entità unica.** Segnalibri, sottolineature, la nota personale (decisione 61) e ogni altro dato personale legato al contenuto restano legati al file e sono **unici**: non si dividono né si duplicano fra le diverse collocazioni. Aprire lo stesso file da due collocazioni diverse mostra esattamente lo stesso documento con gli stessi identici segnalibri e sottolineature. Le collocazioni multiple servono a raggiungere comodamente lo stesso documento da più punti, non a tenerne versioni annotate diversamente.

### 12.7 Eliminazione su due livelli

L'eliminazione opera su due livelli distinti.

Eliminare una **collocazione** (un file da dentro un contenitore, o un intero contenitore con il suo contenuto) rimuove solo la presenza organizzativa. Il file resta nell'archivio e resta trovabile dal tab Ricerca. Se il file aveva più collocazioni, le altre restano intatte. In altre parole, eliminare un workspace o una cartella non distrugge i file che conteneva: li rende solo non più raggiungibili da quel punto della Home.

Eliminare un file **dall'archivio** — l'unica eliminazione definitiva — si fa esclusivamente dal **tab Ricerca**: si cerca il file, lo si seleziona o apre, e da lì lo si elimina del tutto da ScaboPDF. Con lui spariscono segnalibri, posizione di lettura e nota personale, e la conferma lo dice. Un file processato correttamente, finché esiste nell'archivio, resta sempre recuperabile dalla Ricerca anche se privo di qualunque collocazione.

### 12.8 Importazione: il tasto +, atterraggio e collocazione

Il tasto **+** avvia l'importazione di un file. Le modalità tecniche di importazione (file picker, share extension, importazione da cloud) e le eventuali differenze fra la piattaforma PDF e la piattaforma XML/EPUB saranno determinate da Code, che potrà introdurre diversi metodi e opzioni di importazione adatti alle due piattaforme.

Al momento dell'importazione, la collocazione del file è **facoltativa**: l'utente può scegliere già un workspace (o cartella o sottocartella) di destinazione — il che equivale a un "Aggiungi file" automatico — oppure non scegliere alcuna collocazione, e in tal caso il file atterra nell'archivio "non collocato", trovabile dal tab Ricerca e collocabile in seguito con "Aggiungi file".

Il riconoscimento del tipo di documento e dell'editore è automatico, affidato ai plugin del Layer 1: l'utente non deve compiere scelte tecniche di classificazione al momento dell'import.

**Libro già presente (decisione del maintainer, 2026-10-11; costruita nella build 52).** Ogni libro porta, oltre all'identità locale assegnata all'importazione, un'**impronta del contenuto**: lo SHA-256 dei byte del file archiviato (PDF o XML), uguale su ogni dispositivo per lo stesso file. All'importazione, se il contenuto del file scelto coincide con un libro già in libreria, l'app **lo dice in prosa piana**, annunciata a VoiceOver, e propone come **scelta predefinita di aprire il libro che c'è già**, con i suoi segnalibri, le sue sottolineature e la posizione di lettura raggiunta. Resta sempre possibile **importare il file come copia a parte** (un secondo libro, che parte senza annotazioni), e si può annullare: nessun vicolo cieco. Nessun messaggio tecnico, nessun codice: l'impronta non compare mai all'utente. I libri importati prima di questa decisione ricevono l'impronta in sottofondo alla prima apertura dell'app aggiornata, senza bloccare la lettura e senza rielaborare nulla; se il file d'archivio di un libro manca o non si legge, il libro resta usabile senza impronta. L'impronta **non sostituisce** l'identità locale: due copie volute dello stesso file hanno la stessa impronta e identità diverse, e le annotazioni restano legate alla loro copia (§ 12.6). È la stessa impronta con cui il Mac riconoscerà il libro a cui appartiene il frutto dell'officina (§ 12.12).

### 12.9 Schermata di importazione bloccante e avanzamento

All'avvio di un'importazione compare una **schermata dedicata che impedisce altre operazioni dentro l'app** durante il processing. L'app resta perfettamente funzionante in background del sistema operativo: l'utente può uscire dall'app e fare altro sul dispositivo, ma non può operare nell'app finché il processing non è concluso. Non è previsto processing in background dentro l'app: c'è sempre attesa nella schermata dedicata.

La schermata mostra il **livello di avanzamento**, con i valori numerici annunciabili da VoiceOver, e una **stima del tempo rimanente** espressa in modo semplice. Durante e al termine del processing, da questa schermata compaiono — con apposito suono di avviso — gli annunci relativi a errori, warning e risultati dell'elaborazione (per esempio il numero di elementi rimasti non classificati e gli elementi visivi trovati).

### 12.10 Comunicazione chiara dei problemi e referto di elaborazione

ScaboPDF rifiuta la prassi di comunicare un problema con il solo termine "errore". **Ogni errore, warning o anomalia va spiegato chiaramente e in prosa comprensibile**, in modo che l'utente capisca cosa è accaduto e a quale parte del documento si riferisce. È un principio generale dell'app, valido ovunque, non solo nell'importazione. Gli aspetti tecnici della formulazione li definirà Code, ma il principio di prodotto è fermo: niente messaggi criptici, sempre spiegazioni leggibili.

Il tasto Opzioni di ciascun file include un'opzione che apre una **schermata dedicata di referto di elaborazione**, dove sono raccolti in modo permanente tutti gli aspetti dell'elaborazione di quel documento: errori, warning, elementi non classificati, elementi visivi scaricabili. Serve a permettere all'utente di capire, anche a distanza di tempo dall'importazione, cosa è successo durante l'elaborazione e a quali parti del documento. È un referto consultabile sempre, non un messaggio fugace al momento dell'import.

### 12.11 Correzione assistita e soglia di fallibilità

Di fronte ai problemi spiegati in prosa, l'utente può, dove possibile, **intervenire con correzioni assistite**: per esempio accorpare elementi non classificati a una categoria classificata (corpo del testo, note), riclassificarli, o ignorarli. È una forma di controllo che trasforma un problema in una scelta dell'utente, coerente con lo spirito del progetto. Il repertorio concreto degli interventi possibili sarà definito da Code in base a ciò che è tecnicamente sensato.

Il criterio guida del "fallimento" di un'elaborazione **non è il numero di errori in sé**, ma il **divario di contenuto fra il file importato e il documento visualizzabile**. Finché ScaboPDF riesce a trasporre il contenuto sostanziale del documento in forma accessibile, il documento è utile anche se imperfetto. Quando invece una parte significativa del contenuto del file originale non è trasponibile — e quindi l'utente cieco si ritroverebbe con un documento monco rispetto a quello che un vedente leggerebbe — l'utilità dell'app viene meno, perché si tradirebbe la promessa fondamentale di dare accesso pieno al contenuto.

Da questo principio discendono due regole:

- anche in caso di risultato gravemente parziale, l'app può salvare il documento, ma con **avviso esplicito del suo carattere incompleto**: un documento monco creduto completo è più dannoso di uno dichiaratamente parziale, perché l'utente vi costruirebbe sopra il proprio studio senza sapere di avere materiale lacunoso;
- la **definizione operativa concreta della soglia** (quale entità di contenuto non trasposto, quali tipi di mancanza, con quali metriche) è demandata a Code, che conosce lo schema 0.7.0, il sistema di warning del Layer 1 e ciò che la pipeline è in grado di rilevare di sé.

### 12.12 Sincronizzazione iCloud

Una funzione collega l'app a iCloud per **sincronizzare i dati fra i dispositivi** dell'utente (iPhone e iPad). Quando iCloud è attivo, l'archivio dei file processati vive su iCloud e i documenti sono disponibili su tutti i dispositivi. Quando iCloud non è attivo, l'app funziona in locale sul dispositivo con gli stessi meccanismi.

**Delega a Code (fase Mac):** il dettaglio esatto di cosa viene sincronizzato oltre ai file processati (segnalibri, sottolineature, struttura dei workspace, impostazioni globali), e l'intera meccanica tecnica della sincronizzazione, sono **demandati alla fase di sviluppo con Code operativo, e in particolare con Code su Mac**, perché iCloud tocca configurazioni di sistema Apple che vanno impostate e verificate direttamente sull'ambiente di sviluppo. È una delle questioni esplicitamente rinviate (vedi sezione 15.2).

**Distribuzione del frutto dell'officina Mac (decisione del maintainer, 2026-10-11).** Il risultato dell'ultrafocus passa dal Mac ai dispositivi mobili **solo via AirDrop o cavo**, mai via iCloud né altri server. In cambio può essere il **documento elaborato completo**, non istruzioni posizionali: **la via delle «istruzioni per file» (Parte IV dell'analisi ultrafocus, `ANALYSIS_ULTRAFOCUS_MACOS.md`) è superata.** Il pacchetto porta sempre il frutto dell'ultrafocus e, con una casella da spuntare o no, anche le annotazioni; poiché il canale è locale, le anteprime dei segnalibri possono viaggiare come sono. Il libro di destinazione si riconosce per l'**impronta del contenuto** (§ 12.8), uguale sul Mac e sul dispositivo per lo stesso file. Sul diritto d'autore: nessun blocco tecnico contro l'uso improprio; la responsabilità è dell'utente e lo dicono le condizioni d'uso (§ 14.3). Il vincolo sullo sviluppo resta invariato: nessun testo dei volumi in repo, test, commit o referti. Il trasporto e la ricezione si costruiscono in un giro successivo: qui si registra la decisione. La sincronizzazione iCloud descritta sopra resta rinviata e non riguarda il frutto dell'officina.

**Ritorno del frutto sull'iPad: tre decisioni del maintainer (2026-10-12, registrate all'apertura del giro «struttura nativa»).**

1. **Il pacchetto è un file da aprire.** Ciò che il Mac produce per un libro viaggia come **un solo file** che l'utente apre
   sull'iPad (o sull'iPhone), in modo coerente con AirDrop e con il cavo: l'app lo riceve con «Apri con» o dal selettore di
   file. **Nessun canale vivo via rete**: niente app in ascolto, niente scoperta di dispositivi, niente server locale. Il
   riconoscimento del libro di destinazione resta quello dell'impronta del contenuto (§ 12.8).
2. **Più copie dello stesso libro in libreria.** Se, quando il pacchetto arriva, in libreria c'è **una copia sola** di quel libro,
   il frutto si applica a quella senza domande. Se le copie sono **più d'una** (copie volute, § 12.6 e § 12.8), l'app
   **chiede a quale** applicarlo, in prosa piana e annunciata, proponendo **per prima la copia aperta più di recente** e dicendo
   quante sono; le altre copie restano intatte.
3. **La lettura del Mac si accetta così com'è.** Il pacchetto porta la lettura prodotta dal Mac e l'iPad **la adotta senza
   rielaborarla** in locale: nessuna seconda elaborazione, nessuna fusione con la lettura dell'iPad. Se il pacchetto proviene
   da una **versione dell'app diversa** da quella installata, l'iPad **lo dice in prosa** (che cosa è arrivato, da quale
   versione, che cosa si può fare) invece di rompere o di scartare in silenzio. La **lettura precedente resta conservata**
   sul dispositivo finché l'utente non conferma di tenere quella nuova, con lo stesso meccanismo e le stesse parole
   dell'offerta «Lettura migliore disponibile» (§ 12.13): copia precedente, riancoraggio delle annotazioni per contenuto
   (§ 12.14), esito dichiarato, ritorno possibile.

**Il formato del pacchetto e la regola delle annotazioni (giro «costruzione della linea Mac», 2026-10-16; costruiti nella
build 54).** Le tre decisioni qui sopra, rese concrete.

- **Il file.** Un file solo, estensione `.scabolettura`, tipo `com.scabo.scabopdf.lettura` dichiarato dall'app per iPad e
  dall'app per Mac. Porta un'**intestazione leggibile senza aprire il resto** (che genere di file è e in quale versione del
  formato, quale app e quale sistema l'hanno prodotto e con quale livello di cure, l'impronta e il titolo del PDF d'origine,
  le pagine, la granularità, i conteggi della lettura e delle correzioni del Mac, le annotazioni se ci sono, l'impronta del
  contenuto) e poi il **contenuto compresso**: la lettura nella stessa forma in cui l'iPad la conserva (Lettura Continua,
  Dottrina Inline, albero della Consultazione Rapida, mappa delle pagine). **Non contiene il PDF.** Le annotazioni ci sono
  solo se chi esporta lo sceglie (casella; sul Mac oggi è spenta, perché il Mac non ha ancora una vista di lettura).
- **Versioni.** Il formato è versionato. Un pacchetto di una versione più recente di quella che l'app sa leggere, una
  lettura in un formato che l'app non conosce, un file danneggiato (impronta del contenuto che non torna) o un volume enorme
  preparato con una granularità che l'iPad scarterebbe: l'app **lo dice in prosa** e non cambia nulla.
- **Come arriva.** AirDrop, «Apri con» da un'altra app, l'app File, oppure il cavo (la cartella dei documenti dell'app è
  visibile nel Finder del Mac; i file lasciati lì si raccolgono quando l'app torna in primo piano). Sull'iPad non serve fare
  altro: se nessuna schermata è aperta sopra la Home la proposta si apre da sola; se l'utente sta leggendo o l'app sta
  elaborando un libro (o è aperta un'altra schermata), NON si interrompe nulla (un'elaborazione chiusa a metà andrebbe persa) e la lettura aspetta nella Home, alla riga «Una lettura
  arrivata dal Mac» (o «N letture…»), e l'app lo annuncia. Niente si applica senza conferma, e la conferma avviene nella
  stessa scheda dell'offerta. Una lettura che non si vuole si toglie («Togli questa lettura dall'iPad…», confermato):
  nessun vicolo cieco.
- **Tabelle e figure.** Se sul Mac il riconoscimento non è stato possibile, il pacchetto lo dice e l'iPad, adottandolo,
  propone di riprovarlo: le tabelle e le figure che c'erano non spariscono in silenzio.
- **La regola delle annotazioni.** Quando una lettura arriva, segnalibri e sottolineature si **riancorano per contenuto**
  sulla lettura nuova (mai per identificativo, § 12.14). Se il pacchetto porta annotazioni, si **uniscono** a quelle
  dell'iPad: un segnalibro che c'è già (stesso punto, nomi che non si contraddicono) resta **uno solo**, con l'unione dei
  tag; due nomi diversi sullo stesso punto restano due; sottolineature identiche si contano una volta, **sovrapposte
  diventano una sola** con l'unione delle estensioni (nessuna parola in due sottolineature, nessuna parola persa),
  disgiunte si aggiungono; ciò che non si ritrova con sicurezza entra **«da ricollocare», mai scartato**; la posizione di
  lettura resta quella dell'iPad. Il riancoraggio regge anche il **frazionamento** delle note lunghe che la lettura del Mac
  porta (e il ritorno a note intere): un testo diviso in pezzi consecutivi che lo ricompongono esattamente si ritrova, e
  una sottolineatura a cavallo di due pezzi diventa di due tratti. **Perché questa regola:** le annotazioni non hanno un orologio di modifica, e qualunque
  regola «vince il più recente» o «vince il Mac» butterebbe lavoro dell'utente; l'unione per contenuto è l'unica che non
  perde nulla e non raddoppia nulla, e usa le stesse ancore già provate dalla rete sulle annotazioni.

**Quattro decisioni del maintainer (2026-10-16, registrate all'apertura del giro «uniformità della lettura e misura»).**

1. **Note lunghe frazionate anche sull'iPad.** Quando l'iPad elabora da sé un PDF, le note lunghe si frazionano come già
   fanno il Mac, il runner delle reti e gli atti AKN (§ 10.6): la lettura deve essere la stessa chiunque l'abbia
   preparata. I libri già aperti ricevono la novità con l'offerta «Lettura migliore disponibile» (§ 12.13).
2. **La ricucitura fra pagine sul Mac resta spenta** finché il conteggio delle note spezzate fra pagine che l'iPad lascia
   aperte (giro del 2026-10-16, `docs/CONTEGGIO_NOTE_SPEZZATE.md`) non mostra casi che l'iPad non copre.
3. **Il record App Store del Mac** sarà un record nuovo, da aprire solo quando il Mac andrà distribuito.
   **Corretta il 12 novembre 2026** (§ 12.16, decisione 15): il Mac va nello stesso record dell'iPad, come acquisto
   universale, con lo stesso identificativo e build separate; la riga qui sopra è ciò che diceva prima.
4. **Sul Mac, due app separate:** l'officina e, se verrà, un'app di lettura, per non mescolare lavoro e lettura. La vista
   di lettura per Mac sarà oggetto di uno studio dedicato e approfondito su VoiceOver di macOS, che è molto diverso da
   quello dei dispositivi mobili, con documentazione e prove; non è materia del giro che registra queste decisioni. (Lo
   studio è del 2026-10-20, `docs/STUDIO_LETTURA_MAC.md`; le decisioni che ne seguono sono in § 12.16.)
   **Corretta l'8 novembre 2026: è un fraintendimento, e questa riga ne è l'origine.** Parlando di app diverse il
   maintainer intendeva i due prodotti per Apple, l'app mobile e l'app Mac, con record App Store distinti (la decisione 3
   qui sopra; dal 12 novembre 2026 lo stesso record, § 12.16 decisione 15), non due app sullo stesso Mac. Sul Mac c'è **un'app sola, ScaboPDF per Mac**: l'app dell'iPad più il pannello
   dei modelli, con l'officina fusa dentro (§ 12.16, decisioni 8-10 e la nota sul fraintendimento). Lo studio su VoiceOver
   di macOS resta valido.

**Esito del giro per le decisioni 1 e 2 (2026-10-16).** La decisione 1 è realizzata nella build 55 (§ 10.6). Per la
decisione 2, il conteggio (`docs/CONTEGGIO_NOTE_SPEZZATE.md`, giudicato contro la pagina stampata su un campione di 202
casi) mostra circa 930 note spezzate fra pagine che l'iPad lascia aperte, circa 710 fuori dai codici: la condizione della
decisione è quindi raggiunta. Il conteggio mostra però anche che circa tre quarti dei casi veri fuori dai codici sono coppie
di pagine contigue che il predicato dell'app già accetta (35 veri su 36 giudicati), e che la ricucitura per identità prima
del piazzamento esiste già sull'iPad, accesa solo su v13: la scelta fra riaccendere la ricucitura sul Mac e un
percorso sull'iPad (che serve anche chi non ha il Mac) torna al maintainer; la ricucitura del Mac intanto resta spenta.

**Tre decisioni del maintainer (2026-10-16 sera, registrate all'apertura del giro «cura delle note»).**

1. **Le note spezzate fra pagine contigue si ricuciono sull'iPad**, con la guardia di successione, esclusi i codici. La
   ricucitura del Mac resta spenta. Il principio è quello dell'utente senza Mac (§ 0-bis): la cura deve stare dove la
   ricevono tutti, cioè nel codice condiviso da iPad, iPhone e Mac, non nell'officina.
2. **Si curano i confini dei pezzi delle note lunghe** nel meccanismo condiviso (§ 10.6), partendo dalle iniziali separate
   dal cognome.
3. **Il segnale di chiusura della nota** (§ 10.6) si farà in un giro dedicato ai suoni, da certificare all'orecchio: non è
   materia del giro che registra queste decisioni.

**Esito del giro per le decisioni 1 e 2 (build 56).** (1) Ricucitura fra pagine contigue nel codice condiviso
(`stitchAdjacentPageFootnotes`, dopo l'aggancio, esclusi i codici, v13 sul suo percorso storico): 534 punti di
giunzione in 533 note di 16 volumi, tutti giudicati veri contro la pagina stampata (e 30 rigiudicati veri dalla revisione
indipendente); zero fusioni fra note diverse o con il corpo; guardie: predicato dell'app, successione dei numeri, coda e
testa sotto il corpo della loro pagina, stesso corpo tipografico, mai una testa senza numero. Il Mac la riceve identica
dal codice condiviso; la sua ricucitura propria resta spenta. Le note spezzate vere ancora aperte fuori dai codici
scendono da circa 710 a circa 182 (`docs/CONTEGGIO_NOTE_SPEZZATE.md` § 8). (2) Regola dei confini dei pezzi in § 10.6.
**Chi riceve la cura 56 fra i libri già aperti (scelta prudente del giro, da confermare):** i libri preparati dall'iPad
da un PDF, con l'offerta «Lettura migliore disponibile»; non le letture arrivate dal Mac (rielaborarle sull'iPad ne
toglierebbe l'innesto: la riceveranno con una lettura nuova del Mac) né i testi normativi già importati (l'offerta vale
per i PDF; i nuovi la hanno). Le annotazioni fatte con la build 55 su un pezzo di nota tagliato diversamente possono
restare «da ricollocare» (§ 12.14: mai spostate a caso).

**Tre decisioni del maintainer (2026-10-17, registrate all'apertura del giro «pulizia e rifinitura finale del capitolo
note», build 57).**

1. **A chi arriva la cura delle note fra i libri già aperti.** La cura delle note **non si offre alle letture arrivate dal
   Mac**: quelle si rifanno dal Mac aggiornato (rielaborarle sull'iPad ne toglierebbe l'innesto). **Si offre invece ai testi
   normativi già importati**, che oggi non ricevono i pezzi nuovi delle note: anche loro con l'offerta «Lettura migliore
   disponibile» (§ 12.13). Conferma, per le letture del Mac, la scelta prudente della build 56; la estende ai testi
   normativi.
2. **Le note spezzate fra pagine contigue che il predicato dell'app respinge si ricuciono**, con la successione dei numeri
   confermata e le guardie geometriche del giro precedente al posto del predicato, giudicando ogni caso contro la pagina
   stampata.
3. **Le fusioni sbagliate nel flusso e le teste-frammento si curano adesso**: una fusione sbagliata (due note diverse
   unite, o una nota unita al corpo) è peggio di una nota lasciata aperta.

**Fuori da questo giro, di proposito:** le note spezzate fra pagine non contigue e la variante MULTIPAGE, che restano
all'officina; la regola nuova dei confini nel corpo, lasciata com'è per non spostare le annotazioni; il tetto alla distanza
delle note lunghe, che è una decisione del maintainer ancora da prendere.

**Esito del giro (2026-10-17, build 57).** (1) Le letture arrivate dal Mac non ricevono la cura 57 (`curesFromTheMacOnly` =
56, 57); i testi normativi già importati ricevono l'offerta per le cure della loro catena (`curesForAknActs` = 56, 57), mai
per un aggiornamento del sistema, con un testo di «Cosa cambia» che parla solo di loro, e si rielaborano con la catena dei
testi normativi; un testo importato con la 56 riceve la 57, che cambia solo le note lunghe con un elenco fra parentesi,
e per un testo normativo l'esito dice «vicino al punto di prima» (non ha le pagine del file originale). (2) Le coppie
respinte dal predicato con la successione confermata sono ricucite: 534 → 659 ricuciture, le 125 nuove tutte giudicate
vere; fermate da due guardie nuove, e dichiarate, 25 coppie con una glossa a margine (13 note davvero spezzate, 12 note
complete dove la guardia evita una fusione nota-glossa) e una coppia col marcatore spostato. (3) Separate tutte le 42
fusioni fuori dall'ordine d'origine nel flusso (ora un pezzo si unisce solo a ciò che lo precede subito nell'origine; una,
nel manuale v38, aveva il contenuto giusto ma una parola fabbricata) e ricomposte 16 teste-frammento (12 delle 15 della
build 56, 3 dichiarate, e 4 nate con le ricuciture nuove). In più, rifiniture minori: salto
«Vai al testo del richiamo» anche per i richiami fra parentesi; richiamo alla memoria sempre a inizio parola; nelle
note-elenco l'etichetta fra parentesi resta col primo elemento del suo elenco; la guardia delle risorse visive misura le
distanze in posizioni logiche (i pezzi di una nota contano come una). Dettagli: `CONTEGGIO_NOTE_SPEZZATE.md` § 9,
`ULTRAFOCUS_INBOX.md` A.1, D.11-D.15, CARRYOVER (STATO del 2026-10-17).

**Quattro decisioni del maintainer (2026-10-18, registrate all'apertura del giro «chiusura del capitolo note e pulizia del
repo», build 58).**

1. **Nessun tetto alla distanza delle note lunghe.** Una nota lunga si legge alla fine della sezione, quanto lontano sia
   dal suo richiamo: se la sezione è lunga, il libro è fatto così. Per raggiungerla prima c'è il salto fra nota e richiamo
   (§ 7.12). La voce, aperta dal bilancio della fase mobile, si chiude (§ 7.3).
2. **Si curano le 13 note dei volumi v17-v20 spezzate fra pagine vicino a una glossa a margine** (le 13 delle 25 coppie fermate
   dalla guardia della glossa nella build 57 che sono note davvero spezzate). La glossa resta nel flusso come oggi; le 12
   note complete restano separate.
3. **Nei codici la ricucitura delle note aspetta una cura vera dell'ordine delle colonne**: prima l'estrazione, poi la
   ricucitura con le stesse guardie.
4. **La rete delle risorse visive giudica anche il posto nel flusso**, non solo l'identità della risorsa (pagina, tipo,
   riquadro).

**Esito del giro (2026-10-18, build 58).** (1) Registrata in § 7.3: nessun tetto; la voce è chiusa. (2) Le 13 note dei
volumi v17-v20 spezzate vicino a una glossa a margine si leggono intere: la glossa resta nel flusso, allo stesso posto, e il
seguito della nota si ricuce alla sua testa solo con la successione confermata e le guardie geometriche; le 12 note
complete restano separate; tutte e 25 le coppie giudicate contro la pagina stampata, su iOS 27 e 26.5 (ricuciture fra
pagine contigue 659 → 672). La cura vale per i PDF elaborati sull'iPad (offerta «Lettura migliore disponibile», cura 58);
le letture arrivate dal Mac la ricevono dal Mac (`curesFromTheMacOnly` 56, 57, 58); i testi normativi non cambiano e non
ricevono offerte nuove. (3) Nei codici nessuna ricucitura nuova: resta in attesa della cura dell'ordine delle colonne.
(4) La rete delle risorse visive giudica il posto di ognuna delle 110 risorse contro una verità registrata, e diventa
rossa esattamente sulla risorsa spostata di proposito. **Il capitolo delle note è chiuso**: ciò che resta aperto lo è per
scelta (pagine non contigue e MULTIPAGE, teste senza numero proprio, codici, difetti minori dell'estrazione; elenco nel
CARRYOVER, STATO del 2026-10-18). Dettagli: `CONTEGGIO_NOTE_SPEZZATE.md` § 10, `ULTRAFOCUS_INBOX.md` A.1, D.12-D.16
(D.16: il salto fra nota e richiamo manca a 1.224 note differite su 9.030), `RISORSE_VISIVE.md` § 6.

---

### 12.13 Rielaborazione dei libri dopo un aggiornamento di sistema o una cura (decisione del 2026-10-07)

Il lettore PDF di sistema cambia fra versioni di iOS e la cache dell'app non si rielabora da sola; una cura dell'estrazione
o della classificazione, allo stesso modo, non raggiunge i libri già in cache. **Decisione di prodotto approvata dal
maintainer:** l'app **offre** la rielaborazione dei libri, **non la impone mai**, e la offre in due casi: dopo un
aggiornamento di sistema, **solo quando la nuova versione è passata dalla doppia rete** del progetto (iOS 27 principale,
iOS 26.5 secondario: una versione nuova non è «giudicata» finché un giro non la promuove), e **dopo una cura
dell'estrazione o della classificazione**, perché un utente poco pratico non saprà mai di dover reimportare un libro.
L'offerta usa l'etichetta di generazione e di build che ogni documento porta dal 2026-10-06 (versione di sistema, build
dell'app, istante dell'elaborazione).

**Condizione inderogabile prima di costruirla:** deve essere **dimostrato** che segnalibri, tag, sottolineature e posizione
di lettura sopravvivono alla rielaborazione. L'accertamento del 2026-10-07 (`docs/RIELABORAZIONE_PROGETTO.md` § 1) ha mostrato
che oggi NON sopravvivono in modo sicuro: gli id dei nodi sono sequenziali e una sola riga in più o in meno a monte li fa
scalare tutti, così un segnalibro atterra su un altro passo in silenzio. Prima dell'offerta vanno costruite le ancore per
contenuto (§ 2 di quel documento) e la rete che le prova sui 52 volumi. Un'ancora che non si ritrova si **dichiara** all'utente
(«da ricollocare»), mai si salta altrove in silenzio e mai si cancella. Fino ad allora la reimportazione resta l'unica via, e
le note per i tester devono dire che crea una copia nuova senza le annotazioni della vecchia.

**Stato (2026-10-07, build 48):** la condizione è soddisfatta — ancore per contenuto e rete sulle annotazioni con zero
ricollocazioni sbagliate su entrambe le generazioni (`docs/ANCORE_ANNOTAZIONI.md`) — e l'offerta è costruita: riga in Home,
opzione del libro, stato nel referto; due gesti per accettare; la lettura precedente resta sul dispositivo finché l'utente
non sceglie quale tenere.

**Cure mirate (2026-11-06, § 0-ter):** una cura mirata su un documento di studio si offre **solo ai libri la cui impronta
è nel registro** delle cure mirate (`docs/CURE_MIRATE.md`); agli altri libri la rielaborazione non si propone.

**Tutti e soli i libri che la cura cambia (2026-11-07, cura 64, richiesta del maintainer):** una cura della catena non si
offre più a ogni libro elaborato prima di lei. Nel giro che la porta si misura al banco quali libri la cura lascia
**identici al byte** (catena dell'iPad, cinque file della lettura per volume, per generazione: iOS 26.5 e 27); le loro
impronte (`ProcessingChain.booksUnchangedByCure`, mai nomi né titoli) entrano nell'app, e un libro che manca solo di cure
che lo lasciano com'è non riceve l'offerta. Ogni altro libro la riceve: un libro sconosciuto, o una copia diversa dello
stesso libro, può cambiare, e senza rielaborarlo non si sa. La frase «cosa cambia» non promette una cura che lascia il
libro com'è. Limite dichiarato: sui libri fuori dal banco l'offerta può arrivare anche se la lettura resta uguale (la
frase lo dice: «Se questo libro non è fra quelli, la nuova lettura resta uguale»); toglierlo richiederebbe di rielaborare
in silenzio ogni libro per confrontare, una scelta di prodotto lasciata al maintainer.

**Sul Mac, la lettura migliore dei modelli (2026-11-18, § 12.16 decisione 20):** la stessa offerta, con le stesse regole e
le stesse funzioni condivise della libreria (lettura di prima conservata, due gesti, riancoraggio per contenuto, ritorno),
per la lettura che i modelli preparano su un libro della libreria. Lì il limite qui sopra non c'è: la lettura migliore si
prepara su richiesta (menu del libro o officina) e si confronta, blocco per blocco, con quella in uso; se coincide non c'è
offerta e l'annuncio lo dice. Quando è pronta arriva da sola: annuncio di VoiceOver, «Apri ora» nella Home, segno nella riga
del libro (`DISEGNO_LETTURA_MAC.md` § 6.6). L'offerta di rielaborazione per le cure, sull'iPad, non cambia.

**Sul Mac, le cure ai libri già importati (2026-12-23, § 12.16 decisione 54):** fino alla build 14 il Mac riapriva la lettura salvata e le
cure non arrivavano ai libri già in libreria. Ora l'offerta vale anche lì, con la stessa politica e le stesse parole dell'iPad (`CureOffer`, in
ScaboChain): il libro che può averne una lettura migliore ha nella riga il segno «lettura migliore disponibile», e nelle opzioni la voce «Lettura
migliore disponibile…», che dice che cosa cambia e quanto tempo serve. Con «Prepara» il libro si rilegge in sottofondo com'era stato letto (senza
modelli chi era senza, coi modelli chi li aveva); da lì tutto va come per la lettura dei modelli: annuncio, due gesti, annotazioni riancorate,
ritorno possibile. Se la lettura nuova è uguale il libro resta com'è e il segno sparisce. Tre cose sono diverse dall'iPad: non c'è una riga
nella Home che conta i libri, e niente si annuncia all'avvio; le **scansioni** non ricevono il segno, perché rileggerle dura molto e dipende dal
lettore (resta «Prepara una lettura migliore…», a mano); il livello delle cure di un libro si ricava dal numero della build del Mac che l'ha letto.
Misurato su tre volumi importati col codice della build 14, con venti segnalibri e venti sottolineature ciascuno: la lettura offerta è quella di
un'importazione di oggi, le annotazioni restano al loro posto (una sottolineatura su sessanta è da ricollocare, perché il suo testo è cambiato),
e tornando indietro c'è la lettura di prima.

**La cura 67 (2026-11-21, decisioni 26 e 27 del § 12.16):** la resa della pagina come si mostra nel modulo condiviso
dell'impaginazione e, nella stessa build, l'esclusione delle lacune a puntini fra parentesi dal riconoscimento dei sommari. Si
offre con la regola «tutti e soli»: i libri misurati che la cura lascia identici a tutti e quattro i livelli e sulle due
generazioni (51 volumi del banco su 52 e i tre documenti della rete delle cure mirate) non la ricevono; il volume che cambia e
ogni libro sconosciuto sì. L'app riconosce un libro misurato dalla sua impronta (`sourceSha256`), senza guardarne le pagine: una
copia identica al byte di un volume del banco è riconosciuta; una copia diversa o un altro libro ricevono l'offerta, compresi
quelli con le pagine spostate. Le risorse visive che una lettura di prima aveva salvato su quelle pagine non si spostano: «Estrai
come immagine» le ritaglia nello spazio in cui la lettura le ha salvate (livello delle cure della lettura), finché l'utente non
rielabora, e anche se torna alla lettura precedente. Le letture arrivate dal Mac la ricevono dal Mac; i testi normativi non la
ricevono. Limite dichiarato: una lettura preparata dal Mac con la cura 67, aperta su un iPad rimasto alla build 66, ha i riquadri
nello spazio nuovo e l'iPad vecchio li ritaglierebbe spostati sulle pagine spostate; per questo la build dell'iPad esce prima di
quella del Mac.

**La cura 70 (2026-12-09, decisioni 44-46 del § 12.16):** il testo chiaro su sfondo scuro. Nei documenti in cui almeno un decimo
dei caratteri è testo chiaro su uno sfondo che chiaro non è, quel testo si legge; prima si scartava come ancora invisibile,
guardando solo il suo colore. Negli altri documenti l'estrazione resta identica al byte: le pagine si disegnano solo se il testo chiaro
per colore arriva al decimo, e gli sfondi restano solo nei documenti a testo chiaro su sfondo scuro. Si offre
con la regola «tutti e soli»: i libri misurati che la cura lascia identici a tutti e quattro i livelli e sulle due generazioni (i
52 volumi del banco e i tre documenti della rete delle cure mirate) non la ricevono; ogni libro sconosciuto sì, con la frase che dice
che, se il libro non è fra quelli che la cura riguarda, la nuova lettura resta uguale. Un PDF che con le build di prima non si apriva
affatto (tutto il testo chiaro su pagine scure, come il PDF di appunti della decisione 44) non è nella libreria: si importa di nuovo. Le letture
arrivate dal Mac la ricevono dal Mac; i testi normativi non la ricevono.

**La cura 78 (2026-12-23, decisione 53 del § 12.16):** le note che non si leggevano mai. Dove una pagina aveva un paragrafo unito, diviso o
spostato, una nota poteva prendere le parole di un altro elemento: quello si leggeva due volte, lei mai. Nel banco succedeva a quattro note,
in due volumi su 52. Si offre con la stessa regola: la ricevono quei due volumi e ogni libro sconosciuto, con la frase che dice che cosa cambia;
non la ricevono gli altri cinquanta e i tre documenti della rete delle cure mirate, misurati identici ai quattro livelli e sulle due
generazioni. Le letture arrivate dal Mac la ricevono dal Mac; i testi normativi non la ricevono.

**La cura 79 (2026-12-23):** le note nel posto sbagliato. Nei due codici del banco l'estrazione spezza le note, e i pezzi si agganciavano a un
richiamo qualunque della pagina: 671 finivano sotto un altro articolo, 1.161 si leggevano staccati dal loro seguito. Ora nei codici una nota va
al suo richiamo solo se è intera e se il richiamo, sempre fra parentesi, la precede nello stesso articolo; altrimenti si legge dove è stampata (un
numerino senza parentesi è il comma di un articolo citato). In ogni libro i capoversi ritrovano le proprie righe dal testo e non dal posto nella
pagina. Con la stessa cura l'app, ricucendo una parola spezzata alla fine della riga, non toglie più cifre del testo scambiate per un richiamo (si
perdeva parte di un anno o di un numero d'articolo): dopo un'abbreviazione come «art.» il numero resta, dopo una parola come «comma» o «legge»
resta se ne è staccato, e quando non si può sapere si legge. Il numero di una nota già unita a un'altra non si legge due volte. Si offre con la
stessa regola: la ricevono i cinque volumi del banco che cambiano e ogni libro sconosciuto; non la ricevono gli altri quarantasette e i tre documenti della rete delle cure mirate, misurati identici ai quattro livelli e sulle due
generazioni. Le letture arrivate dal Mac la ricevono dal Mac; i testi normativi non la ricevono.

**La cura 80 (2026-12-28, decisione 56 del § 12.16 e giri 1 e 2 di `BANCO_FINANZA.md` § 12):** le tabelle, i grafici e le figure riconosciuti con
sicurezza sono un elemento solo, che si annuncia una volta e si apre, e il loro testo non sta più anche nel flusso; le note stampate appena più
piccole del testo si leggono come note, e non più in mezzo alle frasi; i titoli stampati alla taglia del testo si trovano nella navigazione per
intestazioni. Si offre con la stessa regola: la ricevono i tredici volumi del banco che cambiano, un documento
della rete delle cure mirate e ogni libro sconosciuto; non la ricevono gli altri trentanove volumi e gli altri due documenti, misurati identici ai
quattro livelli e sulle due generazioni. Un segnalibro o una sottolineatura messi su una
cella di una tabella, il cui testo è uscito dal flusso, sono da ricollocare, e l'app lo dice (§ 12.14). Le letture arrivate dal Mac la ricevono dal
Mac; i testi normativi non la ricevono.

**La cura 81 (2026-12-28, decisioni 44 e 57 del § 12.16, § 7.11, e giri 7 e 3 di `BANCO_FINANZA.md` § 12):** le bibliografie si leggono una voce alla volta e si
saltano con un'azione; le scritte bianche su un fondo colorato si leggono; in qualche pagina a due colonne torna quella che restava fuori; il testo barrato sta fra i
suoi due avvisi. Si offre con la stessa regola: la ricevono gli otto volumi del banco che cambiano e ogni libro sconosciuto; non la ricevono gli altri quarantaquattro
e i tre documenti della rete delle cure mirate, misurati identici ai quattro livelli e sulle due generazioni. In una bibliografia letta a voci un segnalibro di prima può
essere da ricollocare, perché l'elemento che lo portava si è diviso, e l'app lo dice. Le letture arrivate dal Mac la ricevono dal Mac; i testi normativi non la ricevono.
Le tabelle cella per cella (giro 6) non hanno bisogno di una cura: si preparano quando la tabella si apre, anche nei libri già importati.

**La cura 82 (2026-12-29, decisione 58 del § 12.16, giro «arretrati»):** si leggono pagine e righe che prima si saltavano, perché somigliavano a pagine
dell'editore, a indici o a testatine; nei documenti a confronto il testo aggiunto sta fra i suoi due avvisi; le note e le parole spezzate tornano intere; i titoli
numerati lunghi due o tre righe si trovano nella navigazione per intestazioni. Si offre con la stessa regola: la ricevono i ventidue volumi del banco che cambiano e
ogni libro sconosciuto; non la ricevono gli altri trenta e i tre documenti della rete delle cure mirate, misurati identici ai quattro livelli e sulle due generazioni.
Le letture arrivate dal Mac la ricevono dal Mac; i testi normativi non la ricevono.

**La cura 83 (2027-01-01, decisione 60 del § 12.16, giro «la voce e le note personali»):** le lettere greche, le frecce, i segni di spunta e i pallini che un PDF
stampa con un carattere di simboli, e che arrivavano come codici senza nome, tornano i segni che si vedono; «α)» è una voce d'elenco come «a)». Si corregge solo
dove il carattere stampato è certo, e non si perde nessuna lettera. Si offre con la stessa regola: la ricevono i cinque volumi del banco che cambiano e ogni libro
sconosciuto; non la ricevono gli altri quarantasette, i tre documenti della rete delle cure mirate e ventiquattro dei trentuno del banco di finanza, misurati
identici. Segnalibri, sottolineature e punto di lettura ritrovano il loro posto anche dove è tornata una lettera greca. Le letture arrivate dal Mac la ricevono
dal Mac; i testi normativi non la ricevono.

### 12.14 Un'annotazione non si sposta mai in silenzio (principio, 2026-10-07)

Segnalibri, sottolineature e posizione di lettura sono ancorati al **contenuto** (impronte del testo normalizzato, mai il
testo stesso), non alla posizione nella sequenza dei nodi. Dopo **qualunque** rielaborazione — offerta, cache mancante,
cura, altra generazione del lettore di sistema — ogni annotazione **o è al suo posto, verificato, oppure l'app lo dice**:
il segnalibro non ritrovato sta in fondo alla lista come «da ricollocare» (anche per VoiceOver) e il salto porta all'inizio
della pagina d'origine annunciandolo; la sottolineatura non ritrovata resta salvata ma non si mostra e non impedisce di
farne una nuova; la posizione non ritrovata riparte dall'inizio della stessa pagina e lo si annuncia alla riapertura.
Un'annotazione non si cancella mai per una rielaborazione, e non si ricolloca mai «quasi» sicura: la soglia è tarata sul
danno (meglio un'orfana dichiarata che un passo sbagliato dato per certo). È il fondamento della futura sincronizzazione
fra iPad e Mac: ciò che viaggia sono impronte, non testo dei volumi.


### 12.15 Struttura dei titoli: le quattro decisioni del giro finale mobile (2026-10-08)

Decisioni del maintainer per l'ultimo giro su titoli e testatine prima della fase Mac (realizzazione e misure in
`docs/TITOLI_MONOTIPOGRAFICI.md` § 7 e `docs/TESTATINE_MISURA_STRUTTURA.md` § 6).

1. **Livelli dei manuali.** L'etichetta di struttura («CAPITOLO II», «Sezione prima») e il titolo che la segue sono
   **un'unità sola**, al livello della sua classe (Parte sopra Capitolo sopra Sezione); un titolo numerato prende il
   livello **relativo** al titolo che lo contiene. Il **quinto livello** si adotta solo se la misura mostra un caso forte,
   e allora con tutte le conseguenze (schema, cache, ancore, reti). La misura ha trovato 22 voci d'indice vere al quinto
   livello, tutte in un volume (0,6 % delle voci): caso debole. **Lo schema resta a quattro livelli**, e con lui il formato
   della cache e le ancore; i numeri restano documentati per una scelta futura.
2. **Codici.** Il titolo d'apertura di ogni **legge complementare** sta al **primo livello**, come i Libri del codice: una
   legge complementare è un testo a sé, non un pezzo dell'ultimo Libro. La riga divisoria «LEGGI COMPLEMENTARI» della stampa
   **resta una riga letta**, non un titolo: al primo livello farebbe scendere gli atti al secondo e farebbe collidere le loro
   divisioni interne (Titolo, Capo, Sezione) col tetto dei quattro livelli. Una Parte o un Libro interni a un atto stanno
   sotto il loro atto.
3. **Sommari col numero di pagina in testa** (v27 e ogni manuale con la stessa forma): il sommario iniziale è un
   **sommario non letto**, come i sommari a puntini; le sue voci non sono titoli. Una pagina del sommario che porta anche
   contenuto vero (un riquadro di prosa) resta letta: nel dubbio non si toglie.
4. **v24 su iOS 26.5**: il piè «Pag. N-M» che PDFKit fonde con l'ultima riga di corpo è un **residuo accettato**, da
   documentare e non da inseguire con regole sul testo. (Esito del giro: vedi `TESTATINE_MISURA_STRUTTURA.md` § 6, la
   separazione delle righe fuse nell'estrattore lo tocca senza regole sul testo.)

### 12.16 La lettura sul Mac: le decisioni del maintainer (dal 2026-10-20)

Decisioni del maintainer del 20 ottobre 2026 sulla lettura per Mac, registrate all'apertura del giro «fondamenta della lettura
per Mac» (2026-11-07). Lo studio su VoiceOver di macOS chiesto dalla decisione 4 del 2026-10-16 (§ 12.12) è in
`docs/STUDIO_LETTURA_MAC.md`, che in testa riporta queste decisioni e indica le sue parti superate. Le decisioni 1 e 7 sono
riscritte l'8 novembre 2026 per correggere un fraintendimento (la nota dopo la decisione 10).

1. La lettura sul Mac è **nativa e costruita a tappe**, dentro l'app unica ScaboPDF per Mac (decisione 8); Catalyst resta
   solo uno strumento di laboratorio.
   *Fino all'8 novembre diceva:* «La lettura sul Mac è un'app nativa separata dall'officina, costruita a tappe». La parte
   «separata dall'officina» era il fraintendimento.
2. I **contenitori si tengono dove migliorano la funzionalità e l'efficienza dell'app**: navigarli è parte normale di VoiceOver
   sul Mac, anche nelle impostazioni di sistema, e non è un ostacolo in più; si evitano solo gli annidamenti che non servono a
   nulla.
3. **Nessuna lettura per frasi e righe**: gli elementi sono i blocchi dei quattro livelli di granularità attuali, 400, 600, 900 e
   1200 caratteri (§ 7.6, § 7.7), senza frammentazioni ulteriori; la tappa «righe e frasi come in Pages» esce dal piano.
4. Per le note si cercherà **una soluzione acustica vera**; l'annuncio a voce, che sull'iPad esiste già come opzione «note
   annunciate a voce», è il ripiego e il punto di partenza.
5. **Comandi e script personalizzati di VoiceOver non si perseguono**: via chiusa per un'app pubblicabile.

**Esito del giro (2026-11-07, nessuna build).** Il giro non costruisce ancora la lettura del Mac: ne posa le fondamenta. Ciò che
VoiceOver dice di ogni elemento della lettura ha ora **una fonte sola** nel codice condiviso da iPad e Mac (ScaboCore,
`ReadingSpeech`): la vista dell'iPad la usa e non ha più parole proprie, la lettura del Mac la userà per costruzione. E il
**confronto fra la lettura dell'iPad e quella del Mac lo fa Code**: uno strumento prende le due descrizioni complete di un libro e
dice se coincidono, o la prima divergenza e il suo tipo. Sui 52 volumi del banco e sui tre documenti di studio la vista vera
dell'iPad e la catena del Mac danno la stessa lettura, elemento per elemento, salti compresi. Dettagli: `docs/STUDIO_LETTURA_MAC.md`
(testa) e `docs/CARRYOVER.md`, STATO del 2026-11-07.

**Due decisioni del maintainer del 7 novembre 2026**, registrate all'apertura del giro «disegno della lettura per Mac»
(2026-11-08):

6. La **modalità automazione del Mac si attiva una volta sola**, dal maintainer con la sua password, prima della prima tappa
   dell'app di lettura (dall'8 novembre: della lettura dentro l'app unica, decisione 8): così la misura dei contenitori — l'albero d'accessibilità visto da fuori con i test d'interfaccia — entra
   nel confronto automatico di ogni giro invece di costare tempo d'orecchio. Attivata il 2026-11-08 con
   `automationmodetool enable-automationmode-without-authentication`; Code non chiede né tocca mai la password.
7. La **lettura nasce nello stesso pacchetto `ScaboMac` dell'officina**, con un manifesto solo e senza duplicazioni di
   codice: non come una seconda app, ma dentro l'app unica ScaboPDF per Mac (decisione 8).
   *Fino all'8 novembre diceva:* «L'app di lettura nasce nello stesso pacchetto `ScaboMac` dell'officina, con un manifesto
   solo e senza duplicazioni di codice; per gli utenti le due app restano separate (decisione 1).» L'ultima frase era il
   fraintendimento.

**Il disegno (2026-11-08, nessuna build).** Le otto domande di disegno dello scheletro dell'app di lettura hanno risposta in
`docs/DISEGNO_LETTURA_MAC.md`, con le prove dei prototipi di laboratorio: vista AppKit con un gruppo solo di elementi
d'accessibilità virtuali (tutto il libro in albero, 30.407 elementi in 5 millesimi di secondo e 35 megabyte), parlato tutto
da ScaboCore `ReadingSpeech` e descrizione della vista identica al byte a quella del modulo, gancio del fuoco per il segnale
delle note (da confermare all'orecchio), rotori e azioni del modulo duplicate nel menu «Lettura» con le scorciatoie
dell'iPad, pacchetto e piano a tappe (2–3 giri la lettura minima, 11–12 la parità con l'iPad, 12–13 con la distribuzione).
Resta da sentire, prima della tappa A, come VoiceOver si comporti davanti a un gruppo di trentamila figli: se male, il
ripiego disegnato sono i figli finestrati (un giro in più). Le due domande di prodotto che spettano
al maintainer — se l'app di lettura importi i PDF da sé o apra solo le letture dell'officina; se le due app condividano la
libreria sul Mac e come, sotto sandbox — sono poste al § 6 di quel documento, con pro, contro e costi, e non sono decise.
*Superate l'8 novembre:* le due domande nascevano dal fraintendimento qui sotto; la decisione 10 risponde alla prima (l'app
importa da sé) e l'app unica alla seconda (una libreria sola). Le parti del disegno che ne dipendevano sono rifatte, con le
stime nuove (`DISEGNO_LETTURA_MAC.md` § 9: la tappa A in un giro; la parità con l'iPad in 7–9, 8–10 con la distribuzione).

**Tre decisioni del maintainer dell'8 novembre 2026**, registrate all'apertura del giro «app unica per Mac, tappa A»
(2026-11-08):

8. **Sul Mac c'è un'app sola, ScaboPDF per Mac**: l'app dell'iPad con importazione, libreria, Home e lettura, più il
   pannello dei modelli; l'officina di oggi non è un'app a parte, ma si fonde in quest'app come pannello e come lettura
   migliore.
9. **«App diverse» significa due prodotti per Apple**, mobile e Mac, con build separate, non due app sullo stesso Mac; dal 12
   novembre 2026 i due prodotti stanno nello stesso record App Store, come acquisto universale (decisione 15).
   *Fino al 12 novembre diceva:* «… mobile e Mac, con record App Store distinti, non due app sullo stesso Mac». La parte «con
   record App Store distinti» è superata dalla decisione 15.
10. **L'app Mac importa i PDF e gli atti AKN da sé**, con la stessa catena condivisa dell'iPad, così la lettura è identica per
    costruzione.

**Nota sul fraintendimento, perché nessuno ci ricada.** Dalla decisione 4 del 16 ottobre (§ 12.12), registrata come «Sul
Mac, due app separate: l'officina e, se verrà, un'app di lettura, per non mescolare lavoro e lettura», i documenti hanno
detto che sul Mac ci sarebbero state due app. Era sbagliato: parlando di app diverse, il maintainer intendeva i due prodotti
per Apple, l'app mobile, senza pannello dei modelli, e l'app Mac, che il pannello lo ha (fino al 12 novembre qui si leggeva
anche «con il suo record App Store»: dal 12 novembre il record è lo stesso, decisione 15). Il
fraintendimento è passato nella decisione 1 del 20 ottobre («separata dall'officina»), nella 7 del 7 novembre («per gli
utenti le due app restano separate»), nello studio, in `docs/MAC_BASE.md`, nel disegno (un'app di lettura accanto
all'officina, con due domande di prodotto sui libri) e nel CARRYOVER; dall'8 novembre ciascuno porta la correzione. La
regola che ne resta: **sul Mac c'è un'app sola, ScaboPDF**, quasi identica a quella dell'iPad — Home, importazione,
libreria, lettura — più la finestra dei modelli, che è il senso della versione Mac. Chi conosce una delle due app conosce
l'altra: ciò che non è la finestra in più deve essere quasi identico, così che un utente poco pratico o ipovedente importi un
PDF e lo legga sul Mac esattamente come sull'iPad. «App diverse», in questo progetto, vuol dire iPad e iPhone da una parte,
Mac dall'altra.

**Esito della tappa A (giro «app unica per Mac, tappa A», 2026-11-08, nessuna build).** La prima versione di ScaboPDF per
Mac esiste: la Home con l'elenco dei libri, l'importazione di PDF e atti AKN con la catena condivisa dell'iPad («Libro già
presente», gli annunci dell'elaborazione, la cache nella forma dell'iPad, le cure mirate), la lettura con un gruppo solo di
elementi il cui parlato viene tutto dal modulo condiviso, e la finestra «Modelli e officina» con il pannello e l'officina di
prima. La vista del Mac dice ciò che dice la vista dell'iPad su tutti i 55 libri della rete sul parlato (misura automatica,
non più deduzione); quando è l'app Mac a preparare la lettura dal PDF, l'estrattore di macOS cambia ciò che si dice in 5
libri, su 6 pagine in tutto (fra iOS 26.5 e iOS 27 la differenza è in 37 libri): stessa natura, molto più piccola. L'iPad è
rimasto identico. Restano tre prove d'orecchio sull'app vera e tre domande per il maintainer: il rapporto fra importazione e
modelli, la granularità anche sull'iPad, un controllore condiviso per la sequenza d'importazione e apertura
(`docs/DISEGNO_LETTURA_MAC.md` § 9-11). *[Le tre domande sono chiuse; quella su importazione e modelli dalla decisione 20.]* Dettagli:
`docs/CARRYOVER.md`, STATO del 2026-11-08.

**Le prove d'orecchio rifatte (10 novembre 2026, giro «prove rifatte e granularità»).** Sull'app curata dopo le prove del 9
novembre il maintainer ha rifatto le prove 1 e 3. Il libro più grande ora si legge: VoiceOver non si è mai detto occupato, entra
in un terzo di secondo, i passi rispondono subito, la fine e l'inizio del libro si raggiungono, il rotore porta all'intestazione
scelta. Dei sette salti fra nota e richiamo arrivati all'app, quattro hanno portato il cursore e tre no; le due cause, lette nel
diario, sono curate (`DISEGNO_LETTURA_MAC.md` § 5.2) e restano da sentire in una prova breve (§ 10 di quel documento, prova 4).
**La decisione 1 del giro precedente** — i segnali delle note per impostazione predefinita sul Mac come sull'iPad, con «Annuncia
le note a voce» come scelta — si applica quando i diari confermano che i salti funzionano, e la prova 2 era già verde: la
seconda condizione c'è, la prima no (tre salti su sette persi). Sul Mac le note restano quindi **annunciate a voce per
impostazione predefinita**, finché la prova 4 non dirà che i salti arrivano tutti. *[Chiusa dalla decisione 13.]*

**Due decisioni applicate (10 novembre 2026, stesso giro, build 65).** Il maintainer ha deciso nel brief del giro la seconda
domanda della tappa A — la **granularità** scelta nelle Impostazioni vale anche sull'iPad, con la regola del Mac, ora una sola
nel modulo condiviso (§ 7.7) — e la seconda decisione del giro del 9 novembre: i **tre lavori della libreria condivisa** che
stavano sul filo principale — la registrazione dopo l'importazione, la scrittura della cache, il riancoraggio di un libro già
letto dopo una rielaborazione — girano fuori, per iPad e Mac insieme, con lo stesso risultato. La riapertura dopo una
rielaborazione è ora una sequenza sola della libreria condivisa, usata dai due; i controllori dell'interfaccia restano due. Le
altre due domande della tappa A (il rapporto fra importazione e modelli; un controllore condiviso per importazione e apertura)
restano aperte *[chiuse poi, la prima dalla decisione 20]*. Dettagli e misure: `DISEGNO_LETTURA_MAC.md` § 6.7 e § 11.

**La prova 4 (11 novembre 2026, giro «prova 4, segnalibri e sigle»).** Il maintainer l'ha fatta l'11 novembre sull'app curata il
giorno prima: «ora mi pare che i salti funzionino bene», e il diario lo conferma per i salti arrivati all'app — sei, e sei volte il
cursore di VoiceOver sul bersaglio, nessuno perso, anche quello allo stesso bersaglio del salto prima (due tentativi non sono
arrivati all'app e, riprovati, sono riusciti). **La condizione della decisione 1, precisata nel brief di questo giro:** i segnali
delle note diventano il predefinito sul Mac se il diario conferma che i salti funzionano **e** che la lettura continua attraversa
la svolta della finestra senza salti (la seconda parte è un'aggiunta del brief dell'11 novembre; il 10 novembre la decisione
chiedeva i soli salti, con la prova 2 già verde). **Non applicata**: la prima parte c'è, la seconda il diario non la mostra. Al
comando della lettura continua il cursore di VoiceOver si è riportato sul primo elemento del libro e poi non si è più spostato
(campo; che il comando fosse VO+A e che VoiceOver leggesse dall'alto, come la guida dice di VO+A quando non si interagisce col
documento, è dedotto), e dalla durata del parlato la lettura non poteva arrivare alla svolta (dedotto). Sul Mac le note restano
**annunciate a voce per impostazione predefinita** fino alla prova 5 (`DISEGNO_LETTURA_MAC.md` § 10), che fa sentire la lettura
continua oltre la svolta. Da sentire nella stessa prova, ma non condizione della decisione: ⌘J e ⌥⌘↓ con VoiceOver acceso, che
non sono arrivati all'app (o non sono stati premuti).

**Frasi e segnalibri (stesso giro, seconda parte, build 66).** Le due cure della seconda parte stanno nel modulo condiviso e valgono
per costruzione sull'iPad e sul Mac: il riconoscimento delle frasi dopo le sigle col punto (§ 7.6) e i segnalibri, le posizioni e
le sottolineature sui pezzi di mezzo dei blocchi, che al cambio di granularità si ritrovano nel blocco che li contiene e tornano
esatti (`docs/ANCORE_ANNOTAZIONI.md` § 2-bis). La vista dell'iPad e la catena del Mac danno ancora la stessa lettura, elemento per
elemento, sui 52 volumi del banco e sui tre documenti di studio. Una lettura preparata dal Mac riceve la cura dal Mac, con una
lettura nuova, come le cure 56-64.

**Una decisione del maintainer dell'11 novembre 2026**, registrata all'apertura del giro «comandi da tastiera e VoiceOver sul
Mac» (2026-11-11 sera):

11. **Il principio della lettura sul Mac è lo scorrimento per elementi senza dirottamento del fuoco.** ScaboPDF esiste perché
    nelle app PDF tradizionali, scorrendo fra gli elementi con VoiceOver, il fuoco viene dirottato; il cuore del prodotto è lo
    scorrimento elemento per elemento senza dirottamento: lo swipe integrale sull'iPad (§ 2.2), VO+Freccia sul Mac. **La
    lettura continua non è un requisito del prodotto e non è un criterio d'accettazione** di nessuna tappa (in linea con § 7.1,
    dove la lettura continua automatica è già uno strumento secondario). Che VO+A legga solo l'elemento sotto il cursore di
    VoiceOver è il comportamento normale di VoiceOver sul Mac e va bene così: il maintainer lo ha accertato con l'aiuto tastiera
    di VoiceOver (VO+K), che gli ha anche confermato VO+Comando+H «intestazione successiva» e VO+Comando+J «controllo
    successivo» come comandi di VoiceOver.

*Conseguenze, registrate lo stesso giorno.* (a) La condizione della decisione 1 (i segnali delle note predefiniti sul Mac), come
l'aveva precisata il brief del giro «prova 4», chiedeva i salti **e** la lettura continua oltre la svolta della finestra: la
seconda parte cade; la prima è confermata dal diario della prova 4 (sei salti arrivati all'app, sei riusciti). Accendere i
segnali resta una scelta del maintainer, nelle decisioni del referto del giro. (b) La prova 5, che faceva sentire la lettura
continua, è superata. (c) Il disegno diceva che sul Mac «Leggi da qui» è VO+A: era sbagliato, ed è tolto
(`DISEGNO_LETTURA_MAC.md` § 5.2).

**Esito del giro «comandi da tastiera e VoiceOver sul Mac» (11-12 novembre 2026, nessuna build).** Sul Mac l'app accoglie i comandi
standard di VoiceOver che l'utente esperto prova per abitudine, senza parole nuove e senza toccare le decisioni di questo paragrafo:
**VO+J**, il comando di VoiceOver per andare all'elemento collegato, salta ora fra la nota e il suo richiamo (gli stessi legami dei
salti del modulo, per costruzione uguali all'iPad; provato da fuori, da sentire); **VO+Comando+H** e la Navigazione rapida trovano i
titoli dal rotore delle intestazioni, su tutto il libro (provato da fuori il passaggio dal rotore; che VoiceOver lo scelga è
dedotto, da sentire); restano il rotore, il menu delle azioni, l'ingresso nel testo e i salti agli estremi del libro. Il censimento, con ciò che
c'era prima e ciò che c'è ora e le prove di ciascuno, è in `DISEGNO_LETTURA_MAC.md` § 5.4; resta senza risultato
il titolo dello stesso livello (VO+Comando+M), che vorrebbe un ruolo d'intestazione e cambierebbe ciò che VoiceOver dice. Le
scorciatoie dell'app (⌘J, ⌥⌘↓, ⌥⌘↑) restano un'aggiunta per chi usa la tastiera: non coprono alcun comando di VoiceOver né del
sistema; nelle prove 4 e 5 con VoiceOver acceso non sono arrivate all'app (dedotto dai diari: il quadro più coerente è il tasto VO
tenuto con la scorciatoia, che la trasforma in un comando di VoiceOver), e dentro l'app valgono dovunque sia il cursore e
sull'elemento dove sta (§ 5.5 dello stesso documento). Che VoiceOver usi davvero questi attributi lo dice la prova d'orecchio 6.

**Tre decisioni del maintainer del 12 novembre 2026**, prese dopo la prova 6 e registrate all'apertura del giro «titoli con il
comando di VoiceOver sul Mac» (2026-11-12). Il resoconto della prova: VO+Comando+H non trova le intestazioni; VO+Comando+M non
funziona, come previsto; ⌘J, la scorciatoia dell'app senza il tasto VO, funziona; nel menu delle azioni sul capoverso col richiamo
ci sono due azioni che fanno la stessa cosa, quella dell'app e una che VoiceOver aggiunge da sé per andare all'elemento collegato;
con l'aiuto tastiera di VoiceOver ⌘J (col Comando di sinistra e con quello di destra), ⌥⌘↓ e VO+Comando+H non hanno descrizione,
VO+J dice «vai all'elemento collegato».

12. **VO+Comando+H e VO+Comando+Maiuscole+H**, i comandi standard di VoiceOver per il titolo successivo e precedente, **devono
    funzionare in ScaboPDF per Mac su tutti i titoli del libro, anche lontani dal cursore.** Se per farlo serve dare ai titoli il
    ruolo d'intestazione, si fa: sul Mac la qualifica del titolo può essere detta da VoiceOver a modo suo invece che dall'etichetta
    dell'app, purché non sia detta due volte. La parità con l'iPad sta nella sostanza — stesso contenuto, stesso livello, stessi
    elementi e stesso ordine — non nell'identità di ogni parola della qualifica. Il confronto automatico con l'iPad si adatta a
    questa regola in modo dichiarato e stretto, solo per la qualifica dei titoli.
13. **Sul Mac i segnali delle note diventano l'impostazione predefinita**, come sull'iPad, con «Annuncia le note a voce» come
    scelta (è la decisione 1 del giro «prove della tappa A», ora applicata).
14. **Agli utenti di VoiceOver si indicano VO+J e VO+Comando+H**; ⌘J e ⌥⌘↓ / ⌥⌘↑ restano per chi usa la tastiera senza
    VoiceOver.

**Esito del giro «titoli con il comando di VoiceOver sul Mac» (12 novembre 2026, nessuna build).** Nella prova 6, a sei delle
sette pressioni chieste, VoiceOver ha chiesto i rotori dei titoli senza mai interrogarli, e nessun titolo è venuto. Da fuori quella
traccia si riproduce rivolgendo la ricerca dei titoli all'**elemento sotto il cursore**, mentre i rotori stavano solo sul loro
contenitore (il giro precedente aveva provato la ricerca sul contenitore, dove funziona): è una delle due spiegazioni compatibili col
diario, l'altra è che VoiceOver legga i rotori e decida da sé di non cercare. Ora ogni elemento offre gli stessi rotori del
contenitore: da fuori, le ricerche fatte come quelle della traccia arrivano al rotore dei titoli, che cerca su tutto il libro, e
trovano tutti i titoli avanti e indietro, anche fuori dagli elementi esposti (sulla versione di prima nessuno). Il ruolo
d'intestazione che la decisione 12 consente non è stato dato: la qualifica del titolo resta detta dall'app, una volta sola, e il
parlato del Mac resta identico a quello dell'iPad, senza eccezioni nel confronto; se la prova 7 (`DISEGNO_LETTURA_MAC.md` § 10)
dirà che non basta, il ruolo è il passo seguente (*superato la sera stessa*, decisione 18: i titoli hanno il ruolo d'intestazione, e il
confronto ha l'eccezione dichiarata dei titoli). VO+Comando+M (stesso livello) resta senza risultato. Nel menu delle azioni la voce
che VoiceOver aggiunge per l'elemento collegato resta accanto a quella dell'app: non c'è un modo documentato di toglierla tenendo VO+J
(decisione per il maintainer nel referto). La decisione 13 è applicata: sul Mac le note hanno il segnale per impostazione
predefinita, e chi aveva già scelto «Annuncia le note a voce» la ritrova com'era; il segnale della bibliografia, che il modulo dà
anche con le note a voce come sull'iPad, ora suona anche sul Mac (non ancora sentito), e le frecce senza VoiceOver suonano i segnali
come voleva il disegno del Mac. L'iPad non è cambiato.

**Tre decisioni del maintainer del 12 novembre 2026 (sera)**, registrate all'apertura del giro «ScaboPDF per Mac su
TestFlight» (2026-11-12):

15. **ScaboPDF per Mac va su TestFlight adesso, nello stesso record App Store dell'iPad, come acquisto universale**: lo
    stesso identificativo dell'app dell'iPad (`com.scabo.scabopdf`), lo stesso nome, una scheda sola nello store, build
    separate per l'iPad e per il Mac. Corregge quanto scritto finora sul record App Store distinto per il Mac: la decisione 3
    del 16 ottobre (§ 12.12), la decisione 9 qui sopra e gli altri documenti, ciascuno con la traccia di ciò che diceva.
16. **La strada è quella dello store**: sandbox, rete solo nel servizio di scaricamento, catalogo chiuso di modelli. Gli
    strumenti in Python fuori dallo store, come Surya o Marker, sono fuori da questo prodotto e si valuteranno a parte, se mai.
17. **Le prove d'orecchio con lo script del laboratorio sono sostituite da un pannello di diagnostica dentro l'app**: il
    maintainer usa l'app vera, sulla sua libreria vera, e Code legge il diario che l'app tiene sul Mac.
18. **Nel pannello si sceglie la variante dei titoli, fra le quattro del giro «titoli di VoiceOver: le varianti», applicata subito;
    la predefinita è la C**, che nelle misure da fuori è l'unica a rispondere dal punto del cursore anche quando la ricerca arriva
    dal gruppo; le altre restano selezionabili, e il codice delle quattro varianti entra in main dietro questa scelta, ciascuna
    dichiarata. Da qui i titoli del Mac hanno il ruolo d'intestazione e la qualifica la dice VoiceOver (decisione 12); il confronto
    con l'iPad, con la diagnostica spenta, resta identico salvo l'eccezione dichiarata dei titoli, che vale per la variante attiva.
    *Effetto da decidere:* in tutte le varianti l'articolo dei codici diventa un'intestazione di livello 5, e la parola «Articolo»
    del modulo esce con la qualifica (referto del giro delle varianti, § 9; decisione per il maintainer nel referto del giro
    «ScaboPDF per Mac su TestFlight»).
    *Superata il 18 novembre 2026* dalla decisione 19: la scelta non c'è più, resta la C per tutti.

**Una decisione del 18 novembre 2026**, registrata nel giro «titoli definitivi» dopo la prova del maintainer sull'app di
TestFlight (build 1 del Mac), col diario acceso:

19. **I titoli del Mac hanno una forma sola, quella della variante C: la scelta fra le quattro varianti è tolta dal codice e dal
    pannello «Diagnostica»**, che resta per il diario e la prova guidata. Il titolo è un'intestazione come nelle app del Mac (ruolo
    d'intestazione, testo senza la qualifica, livello nell'attributo del livello), e l'app risponde da sé, dal punto del cursore e su
    tutto il libro, alla ricerca dei titoli con cui VoiceOver serve VO+Comando+H, VO+Comando+Maiuscole+H e VO+Comando+M. *Perché*: nel
    diario della prova, con la C, ogni VO+Comando+H (23) è andato al titolo seguente, senza saltarne nessuno, e ogni VO+Comando+M (39)
    al titolo seguente dello stesso livello, anche lontano, partendo sempre dal punto del cursore e mai dall'inizio del libro; la B ha
    funzionato anche lei, ma con tutti i titoli del libro fra gli elementi esposti, il che costa all'ingresso sui libri grandi; con la
    D ogni spostamento fra titoli (70) è andato al titolo adiacente di qualunque livello, nessuno allo stesso livello: VO+Comando+M faceva, si deduce,
    la stessa cosa di VO+Comando+H, come il maintainer sospettava; la A non compare nel diario. La ricerca all'indietro con la C non
    compare nel diario (non è stata provata con la C): è provata da fuori sul libro di prova e resta da sentire. Il confronto con l'iPad
    resta identico salvo l'eccezione dichiarata dei titoli (decisione 12). L'iPad non cambia. Dettagli: `DISEGNO_LETTURA_MAC.md` § 5.4
    e § 11; referto del giro nel laboratorio.

**Tre decisioni del maintainer**, registrate all'apertura del giro «modelli e scansioni» (2026-11-18); la prima è dell'8 novembre
2026 e non era mai stata scritta qui:

20. **All'importazione il Mac dà la lettura identica a quella dell'iPad; i modelli offrono la loro come «Lettura migliore
    disponibile»**, con lo stesso meccanismo e le stesse parole dell'iPad (§ 12.13): è la via (A) di `DISEGNO_LETTURA_MAC.md`
    § 6.6. La condizione del maintainer: quando il pannello o l'officina preparano una lettura migliore per un libro della
    libreria, questa arriva da sola nell'offerta di quel libro, con l'annuncio, un pulsante per aprirla e un segno nella riga del
    libro nella libreria. *Decisa l'8 novembre 2026, registrata il 18 novembre.*
21. **Sul Mac una scansione senza testo non è più rifiutata**: la legge il lettore delle scansioni installato, scelto nella
    schermata dell'elaborazione. L'iPad per ora resta com'è, con il suo controllo e le sue parole. *18 novembre 2026.*
22. **Le voci provvisorie del catalogo dei modelli restano provvisorie, anche nelle build di TestFlight per i tester esterni,
    fino alla pubblicazione vera sull'App Store**: Surya, docling, Granite Docling, Qwen e Phi. Non si scaricano e non si
    eseguono; non si tolgono e non si nascondono. La decisione 16 resta valida per il prodotto pubblicato. *18 novembre 2026.*

**Tre decisioni del maintainer del 21 novembre 2026**, registrate all'apertura del giro «migliorie del banco nelle app»
(2026-11-21), dopo i tre giri del banco OCR (`docs/BANCO_OCR.md`):

23. **Prima di altri giri di raccolta dati si portano nelle app, Mac e iPad, i miglioramenti che il banco OCR ha già
    dimostrato**, così i giri successivi misurano l'app migliorata: nella via delle scansioni del Mac le tabelle annunciate
    (variante D del giro 2), la guardia di GLM sostituita da un filtro della notazione, il segno di paragrafo e i numeri di nota
    letti male dal lettore di Apple, il sommario fittizio; nel modulo condiviso dell'impaginazione la resa delle pagine col
    riquadro di ritaglio spostato, come già nella via delle scansioni del Mac. La richiesta classica di Apple si misura soltanto:
    non si accende. *21 novembre 2026.*
24. **Il banco delle scansioni è la rete di questi cambiamenti**: ogni correzione si misura lì prima e dopo, con le misure del
    banco (parole perse e inventate, rumore udibile, titoli, note, tabelle, didascalie, testatine nel flusso, segni di paragrafo,
    asterischi, pagine non lette); con le correzioni spente la via delle scansioni resta identica al byte a com'era. Una regola che
    produce anche una sola regressione per chi ascolta si restringe o si ritira. *21 novembre 2026.*
25. **Restano fuori da questo giro**, ciascuna per un giro suo: le glosse fittizie dei codici (la correzione non è ancora
    disegnata né misurata e tocca il tronco comune); egret-large al posto di Heron; Xiaomi-OCR-0 nel catalogo (ripete intere
    parti di pagina); le scansioni sull'iPad (una funzione nuova; resta valida la decisione 21). *21 novembre 2026.* *[Le glosse fittizie
    sono curate: `7f75e815`, `BANCO_OCR.md` § 49.8.]*

*Esito del giro (21 novembre 2026; misure in `docs/BANCO_OCR.md` § 44).* Entrate nell'app Mac, con la rete del banco e con le correzioni
spente identiche al byte alla via di prima: le tabelle delle scansioni annunciate come sull'iPad; GLM senza la guardia stretta, cioè la
variante B del banco col filtro della notazione e la protezione dagli anelli di righe ripetute (meglio della variante B sul rumore
udibile, uguale o migliore sul resto); il segno di paragrafo, solo staccato dal numero o raddoppiato. Ritirate per la decisione 24,
perché la rete o la revisione indipendente vi hanno trovato regressioni: i numeri di nota letti come asterisco (il numero ricavato era
sbagliato 4 volte su 4, e togliere l'asterisco fondeva le note) e quattro parti della via GLM. Il sommario fittizio ha la causa nel
tronco comune: proposta per il maintainer, non toccato. Il modulo condiviso dell'impaginazione con la resa della pagina come si mostra
è pronto e verificato (sull'iPad cambia una sola figura su 52 volumi, giudicata un miglioramento) ma non è unito: prima vanno decise le
risorse visive già salvate sulle pagine col riquadro spostato (livello delle cure e offerta) e la verità dei posti delle risorse visive
del repo. La richiesta classica di Apple è misurata e non accesa.

**Tre decisioni del maintainer del 21 novembre 2026 (sera)**, registrate all'apertura del giro «modulo e sommario» (2026-11-21),
sulle tre decisioni proposte dal giro «migliorie del banco nelle app» (`docs/BANCO_OCR.md` § 44):

26. **Il modulo condiviso dell'impaginazione si unisce con la cura delle risorse visive già salvate e con la verità aggiornata**
    (decisioni 1 e 2 di quel giro): il livello delle cure sale a 67 col meccanismo del § 12.13, così alla prossima apertura ricevono
    l'offerta di rielaborazione, con le parole di sempre, solo i libri le cui risorse visive o la cui lettura cambiano, e gli altri
    non ricevono nulla; le annotazioni seguono il § 12.14 (al loro posto, oppure «da ricollocare», mai spostate in silenzio); la
    verità dei posti delle risorse visive del repo riceve la figura nuova che la correzione trova, con le sole posizioni e i tipi.
    Poi la build dell'iPad e quella del Mac, che usa lo stesso modulo. *21 novembre 2026.*
27. **Il sommario fittizio si corregge nel tronco comune**: le lacune a puntini fra parentesi delle pagine di quesiti si escludono
    dal riconoscimento dei sommari, per capacità, con le reti dell'iPad; nessuna pagina-sommario vera del corpus deve cambiare.
    *21 novembre 2026.*
28. **La richiesta classica di Apple resta spenta**: avrà un giro suo, con una stretta sulle testatine nel flusso, prima di
    accenderla. *21 novembre 2026.*

*Esito del giro (21 novembre 2026, sera; misure in `docs/BANCO_OCR.md` § 45).* Il modulo condiviso dell'impaginazione è unito
con la cura 67: sul banco cambia un solo volume, per una figura vera prima non annunciata; i 51 volumi identici e i tre documenti
della rete delle cure mirate non ricevono l'offerta, gli altri libri sì (§ 12.13). Le risorse visive salvate prima non si
spostano: «Estrai come immagine» le ritaglia nello spazio della lettura che le ha salvate (rilievo della revisione indipendente,
corretto prima dell'unione). La verità dei posti ha la figura nuova, giudicata contro la pagina. Il sommario fittizio è corretto
nel tronco comune: nessuna delle 109 pagine-sommario del corpus cambia, nessuna lettura del banco cambia, e sulle scansioni vere
lette con Apple le pagine intere non lette passano da 2 a 0, con tutto il resto della rete del banco identico al byte. La richiesta
classica di Apple resta spenta.

**Una decisione del maintainer del 26 novembre 2026**, registrata all'apertura del giro «la ricerca» (2026-11-26), sulle misure del banco degli
embedding (`docs/BANCO_EMBEDDING.md` § 9 e § 11):

29. **Nelle app, iPad e Mac, entrano la ricerca per parole pesate (BM25), la regola del blocco corto e il salto diretto per numero**, senza modelli e
    senza schermate nuove, dentro l'interfaccia di ricerca che c'è già. Niente cambia in ciò che VoiceOver dice fuori dai risultati. *26 novembre 2026.*

*Esito del giro (26 novembre 2026, nessuna build; misure in `docs/BANCO_EMBEDDING.md` § 12).* Il motore sta in ScaboCore (`WordSearch.swift`),
quindi è uno solo per iPad e Mac. Sul Mac la finestra di ricerca arriva con la sua tappa e userà lo stesso motore.

*Nel libro.* Una ricerca di almeno due parole dà, prima delle occorrenze esatte, al più 50 **passi**: i blocchi della lettura ordinati per il peso
delle parole cercate.
- Un blocco di meno di 40 caratteri conta insieme al blocco lungo che lo segue, e il passo che si dà è quello lungo.
- Un passo deve contenere una parola che distingue, cioè presente al più in metà dei blocchi del libro.

Una ricerca di al più 12 parole che chiede un articolo o un paragrafo per numero («art. 2043 c.c.», «articolo 12», «§ 12») mette in testa il
**salto**: l'intestazione con quel numero, nel codice nominato.
- Il codice di una sequenza di articoli si riconosce dalla rubrica del suo primo articolo.
- Senza il nome del codice, o se il libro non ha quel codice, ci sono i candidati: per prima la sequenza più lunga, ognuno con il nome del suo codice.

La frase del conteggio dice le parti nell'ordine dell'elenco, per esempio «Primo risultato: l'articolo …» con il numero e il nome del codice, poi «Poi
50 passi con le parole di «…», i più pertinenti per primi.» e «Poi 3 risultati esatti, in ordine di lettura.». La riga di un passo comincia con «Passo:», quella di un
salto con il nome del codice. Il rotore «Risultati della ricerca», i valori «risultato N di M», le evidenze e ⌘G restano sulle sole occorrenze esatte.
Una ricerca di una parola sola resta com'era.

*Superato dalla decisione 31 (28 novembre 2026).* L'ordine dell'elenco, il tetto dei passi, le parole delle righe, la parola sola e le fermate del rotore
si scelgono ora nella sezione «Ricerca» delle Impostazioni. Con i predefiniti: prima le corrispondenze esatte, poi i passi, al più 20; la riga del passo
non comincia più con «Passo:»; rotore e ⌘G sulle sole occorrenze esatte, come qui.

*Nella libreria.* Per una ricerca di almeno due parole i libri si ordinano per il peso delle parole nel libro intero, dal testo di ricerca di oggi e
senza un formato nuovo. Contano le parole di almeno tre caratteri e i numeri. Ai libri con la frase intera si aggiungono al più dieci libri che hanno
solo le parole, i più pesanti. La riga di questi libri dice «nessun risultato esatto»; aperto il libro, la ricerca dà i suoi passi.

*Sul banco.* Nel libro, fra i primi dieci risultati:
- voci d'indice da 0,26 a 0,78;
- domande a parole proprie da 0 a 0,40;
- voci d'indice dei codici da 0,03 a 0,76;
- articoli e paragrafi per numero da 0 (paragrafi 0,49) a 1.

Nella libreria il libro giusto è trovato da 0,23 a 0,91 e sta al primo posto da 0,15 a 0,36. I numeri dell'app coincidono, blocco per blocco, con il BM25 del banco
portato con le stesse regole. Le differenze col banco stanno negli intervalli e hanno cause misurate. Le letture restano identiche al byte: 52 volumi
su 52, iOS 27.

**Da confermare dal maintainer.** Sono le scelte d'ascolto non ovvie; fra parentesi l'inclinazione del giro. *Chiusi dalla decisione 31 (28 novembre
2026): i punti sono diventati domande della sezione «Ricerca» delle Impostazioni, salvo la via di mezzo del punto b (i passi solo oltre dieci occorrenze),
che non è un'opzione, e il formato nuovo del punto f, che resta un giro a sé.*
- a) L'ordine dell'elenco nel libro, cioè salti, poi passi, poi occorrenze esatte, e il limite di 50 passi (sì: a 50 il passo giusto c'è per 0,62
  delle domande a parole proprie, a 10 per 0,40).
- b) Una parola sola resta con le sole occorrenze esatte (sì per ora). Con i passi il primo risultato sarebbe giusto 0,59 volte invece di 0,34, sulle
  voci d'indice di una parola. Però i passi ripeterebbero le stesse occorrenze in un altro ordine. All'orecchio si può provare una via di mezzo: i passi
  solo oltre dieci occorrenze.
- c) Le parole delle righe: «Passo:» in testa alla riga, il nome del codice in testa al salto, «nessun risultato esatto» nella riga del libro (sì).
- d) Rotore e ⌘G sulle sole occorrenze esatte (sì: è la regola «niente cambia fuori dai risultati»). Fare dei passi delle fermate del rotore, con il
  valore «passo N di M», sarebbe un'aggiunta da decidere.
- e) Senza il nome del codice, i candidati con il più lungo per primo e la frase che li elenca. Le sequenze senza codice riconosciuto si dicono
  «un'altra parte del libro» (sì).
- f) Nella libreria, l'ordine per peso delle parole nel libro intero e i dieci libri senza la frase (sì per ora). Il miglior passo con le statistiche
  di tutta la libreria porterebbe il libro giusto al primo posto 0,49 volte invece di 0,36. Chiede però un testo di ricerca con i confini dei
  blocchi, cioè un giro a sé.

**Una decisione del maintainer del 28 novembre 2026**, registrata all'apertura del giro «scansioni, ricerca e build» (2026-11-28), l'ultimo giro di
prodotto prima della trasmissione sull'OCR:

30. **Nell'app Mac entra la combinazione migliore del banco per le scansioni**: il testo del lettore montato sulle regioni e sull'ordine del modello
    d'impaginazione (Heron), senza perdere ciò che la catena fa bene, prima di tutto l'aggancio delle note ai richiami; e la guardia delle risorse visive
    corretta al livello più generale sicuro, dopo aver capito regione per regione perché scarta le tabelle che il modello vede. Il banco delle scansioni e il
    metro dei blocchi per l'ascolto sono la rete (decisione 24). *28 novembre 2026.*

*Esito del giro (28 novembre 2026; misure in `docs/BANCO_OCR.md` § 48).* Tre migliorie nella via delle scansioni del Mac, tutte nel punto d'innesto della catena
(dopo la classificazione, prima dell'aggancio delle note), senza scrivere testo, per tutti i lettori (Apple, GLM, e Xiaomi nel laboratorio). *La griglia*: i filetti
delle tabelle si contano sull'immagine della scansione e la guardia li usa come i disegni di un PDF col testo (sulle scansioni non li aveva, e scartava le tabelle
per «marcatori di nota»). *Le righe di tabella*: una «nota» dentro una tabella ammessa è una riga di tabella e diventa non classificata, letta al suo posto dopo
l'annuncio. *Le colonne*: una «glossa» dentro una regione di Heron larga almeno un terzo della pagina è testo della seconda colonna e diventa corpo (nota solo dove
Heron dice «nota a piè di pagina»); la catena faceva glossa, cioè non leggeva, le righe a corpo di nota fuori dalla colonna stimata, e sulle pagine a due colonne
la seconda colonna restava fuori. Heron decide solo questo; titoli, note, aggancio e continuità del corpo restano della catena. Con le migliorie spente la via è
identica a prima.

Sul banco le parole perse scendono di circa quattro punti (Apple pulita da 5,6 a 1,6 per cento), pesate sul corpus di circa cinque (da 7,1 a 1,8); le note trovate e agganciate
non cambiano, le tabelle annunciate sui 13 estratti passano da 24, 16 e 22 su 69 a 55, 51 e 51, senza annunci in più sulle pagine con tabelle. Il costo, misurato
col metro dei blocchi: qualche blocco spezzato o fuso in più (difetti sul banco da 802 a 810 con Apple pulita, da 735 a 751 con Apple degradata, 730 invariati con
GLM pulita, da 775 a 781 con GLM degradata), quasi tutti sul testo prima taciuto. L'unico peggioramento su qualcosa che prima si sentiva erano uno o due blocchi
corti per configurazione, nel codice a due colonne del banco, prima a sé e poi uniti al testo ritrovato: la restrizione `b978628` tiene a sé i titoli corti
che stanno in regioni di titolo di Heron (dedotto dal codice e dal suo test, e dallo specchio dell'innesto della revisione: 14 titoli su 18 e nessun pezzo
di frase; misurato poi sul banco: rispetto alla regola delle colonne senza la restrizione le fusioni di due unità in un blocco scendono di 2-4 per configurazione;
rispetto alla via della build 4 restano simili, 29, 34, 27 e 27 contro 30, 33, 26 e 25). Resta fuso un titolo dentro un nodo di corpo lungo (pagina 2, forma degradata), che nessuna regola sui
blocchi corti tocca. Sugli estratti, contate dove l'annuncio si sente, le tabelle sono 53, 47 e 49, e qualche annuncio cade una pagina prima o si impila con altri. Tre modi
di restringere la regola in tutto (tutte note; note solo col corpo delle note della pagina; non classificate) sono andati peggio. La regola va nella build 5 del
Mac solo se la misura sulle correzioni `d339b2b`, `0b7d62c` e `b978628` non trova peggioramenti (fatta col codice di main il 28 pomeriggio, sotto via
libera: nessun peggioramento; le 43 letture diverse su 2.379 cambiano il ruolo delle parti che le correzioni dovevano toccare, e 11 parole cambiano
posto o cadono (in 8 letture l'annuncio di una tabella e in 1 una parola del corpo cambiano posto; in 2 cade una tabella annunciata per errore),
con le misure identiche; `docs/BANCO_OCR.md`
§ 48, in fondo); il giro e la revisione indipendente delle
Parti 1 e 2 inclinano a tenerla, ma la decisione 24 va letta dal maintainer: **conta come regressione per chi ascolta anche un difetto che sta solo su testo
che prima non si sentiva affatto?** *(Risposta del 28 novembre sera, decisione 33: no, ma il difetto si elenca per un giro futuro.)* Se la risposta arriva prima del caricamento ed è sì, la build 5 parte con la miglioria `colonne` spenta; se arriva dopo,
si spegne nella build successiva; se è no, si tiene coi residui dichiarati (`docs/BANCO_OCR.md` § 48). Nessuna risposta è arrivata prima del
caricamento: la build 5 del Mac (28 novembre) ha la regola accesa. I libri già nella libreria restano letti come prima finché la loro lettura salvata vale: un libro scansionato
senza lettura salvata usabile (per esempio dopo un cambio di granularità) si rielabora all'apertura con la catena nuova, con le annotazioni riancorate per
contenuto (§ 12.14), come per ogni cambiamento della catena: la lettura nuova vale per le scansioni
importate da ora, o quando l'utente chiede la lettura migliore. Le glosse finte dei codici nel tronco comune (PDF col testo) restano fuori da questo giro: diagnosi
nel referto del giro. *[Curate poi: `7f75e815`, `BANCO_OCR.md` § 49.8.]*

**Una decisione del maintainer del 26 novembre 2026**, eseguita nel giro «scansioni, ricerca e build» (2026-11-28), sui sei punti da confermare della
decisione 29:

31. **Le scelte d'ascolto della ricerca si fanno nelle Impostazioni**: al posto dei sei punti da confermare, una sezione «Ricerca» con una domanda per
    ogni scelta, almeno due opzioni ciascuna, spiegate con frasi complete, così l'utente sceglie ciò che gli è più comodo e capisce da solo che cosa
    fa che cosa. I predefiniti sono quelli che cambiano meno le abitudini di chi usava la ricerca prima dei passi. I numeri delle misure stanno nei
    referti, non nell'app. *26 novembre 2026, registrata il 28.*

*Esito del giro (28 novembre 2026, build 68 dell'iPad; misure in `docs/BANCO_EMBEDDING.md` § 13).* Nelle Impostazioni dell'iPad, dopo «Comandi da tastiera», la sezione
«Ricerca» con la riga «Come cerca ScaboPDF». La schermata comincia con una frase che spiega le corrispondenze esatte e i passi pertinenti e dice che le
scelte valgono dalla prossima ricerca; poi otto domande. Ogni riga dice a VoiceOver il nome e la spiegazione insieme, con «selezionato» sulla scelta in
uso. Le parole e i valori stanno in ScaboCore (`SearchSettings.swift`): il Mac userà le stesse quando avrà la sua finestra di ricerca, e il suo rotore
usa già le stesse fermate. Le domande, col predefinito per primo:
- *Ordine dei risultati*: prima le corrispondenze esatte, poi i passi pertinenti; oppure prima i passi. Il salto diretto, se c'è, sta sempre in testa.
- *Quanti passi pertinenti*: fino a 10, fino a 20 (predefinito), fino a 50.
- *Salto ad articoli e paragrafi*: attivo; oppure spento, e il numero si cerca come una parola qualsiasi.
- *Libri con più codici*, quando la ricerca non dice quale: tutti gli articoli con quel numero, che la frase del conteggio elenca; oppure «vai al
  codice principale»: dopo «Cerca» il fuoco va sulla prima riga, l'articolo del codice più ampio, e gli altri restano subito sotto.
- *Una parola sola*: solo le corrispondenze esatte, come prima; oppure anche i passi.
- *Rotore e Comando G*: solo sulle corrispondenze esatte, in ordine di lettura, come prima; oppure anche sui passi, nell'ordine dell'elenco, col valore
  «risultato N di M» che li conta tutti. Chi lascia un risultato e va avanti nella lettura riparte dall'ultimo raggiunto.
- *Annuncio dei risultati*: breve, subito il testo (per un articolo prima il nome del suo codice); oppure completo, prima il tipo di risultato
  («Articolo del …:», «Paragrafo:», «Corrispondenza esatta:», «Passo pertinente:»).
- *Ricerca nella libreria*, per le ricerche di due o più parole: per pertinenza; oppure prima i libri con la frase esatta, poi gli altri.

Con i predefiniti, fuori dalla finestra dei risultati non cambia nulla: rotore, ⌘G, valori «risultato N di M» e descrizione del parlato identici al
byte a quelli della decisione 29 (sonda della revisione indipendente su `f20e66c`; le correzioni di `94f8889`, coi predefiniti, lasciano il percorso uguale:
le fermate restano le sole occorrenze esatte). Nella finestra cambiano l'ordine (prima le esatte), il tetto (20) e la riga del
passo. Sul banco «prima i passi» porta il primo risultato giusto, sulle voci d'indice, da 0,33 a 0,37; con 50 passi il passo giusto sta fra i passi
per 0,62 delle domande a parole proprie, con 20 per 0,52; il salto spento fa scendere al primo posto gli articoli chiesti col codice da 1,00 a 0,10, e
senza il codice da 0,575 a 0,135;
nella libreria «prima la frase esatta» porta il libro giusto al primo posto da 0,355 a 0,393 senza peggiorare nessuna famiglia. I tempi sull'iPad sono
dedotti (nessun iPad collegato).

**Da proporre al maintainer** (nel referto del giro): la libreria con «prima la frase esatta» come predefinito; nelle ricerche per numero con le esatte
prima, le stesse intestazioni si sentono due volte di fila, come salto e come corrispondenza esatta; con l'annuncio breve, a orecchio, nulla separa
l'ultima corrispondenza esatta dal primo passo (lo dice solo la frase del conteggio). *Decisi il 28 novembre sera: decisioni 34, 35 e 36, sotto.*

**Un'altra decisione del maintainer del 28 novembre 2026**, dallo stesso brief del giro:

32. **Xiaomi-OCR-0 nel catalogo dei modelli del Mac, se fonte e motore lo permettono**: GGUF ufficiale di Xiaomi o di ggml-org, o la via più pulita; se una via
    chiede un account, un token o una password ci si ferma e la si descrive, e Xiaomi resta provvisorio. Se il motore dell'app non lo carica, l'aggiornamento del
    motore tocca anche GLM, che va rimisurato prima e dopo. Le protezioni di GLM (filtro della notazione, righe ripetute) valgono anche per lui. Il lettore
    preimpostato non cambia. *28 novembre 2026* (la decisione 25 lo teneva fuori dal giro del 21 novembre perché ripete intere parti di pagina).

*Esito del giro (28 novembre 2026, build 5 del Mac; misure in `docs/BANCO_OCR.md` § 48).* Nessun GGUF ufficiale: né Xiaomi né ggml-org ne pubblicano; quelli della comunità non si
usano. La via più pulita è la conversione dai pesi ufficiali (revisione `bbd8cf8d` della scheda di Xiaomi, licenza apache-2.0) col convertitore ufficiale di
llama.cpp, allo stesso tag del motore dell'app (b11429), con le impronte di partenza e d'arrivo dichiarate. Così il motore dell'app lo carica senza aggiornamenti,
e GLM non cambia. Per offrirlo agli utenti bisognerebbe pubblicare la conversione in un deposito del progetto, che chiede un account e un token: il giro si è
fermato lì, e la voce del catalogo resta **provvisoria**, senza scaricamento, come le altre (decisione 22); l'app non lo offre fra i lettori. Nel motore
dell'app ha le protezioni di GLM e una sua, contro i blocchi di righe ripetuti di fila (si incantava riscrivendo la pagina intera). Sul banco perde meno parole di
GLM e fa molto meno rumore udibile, ma sulle pagine d'indice legge come note molte righe brevi (52 false note su due pagine; sul resto del banco 60
contro 57) e annuncia un poco meno di tabelle. Sulle scansioni rovinate perde 1,23 parole su cento (GLM 1,38); a Mac fermo legge circa 8 secondi a pagina
(GLM circa 12), con un picco di memoria di 2,2 GB (GLM 2,7). Il lettore preimpostato resta GLM. La proposta, coi numeri e col
tempo da mostrare prima della lettura, è nel referto del giro.

**Dieci decisioni del maintainer del 28 novembre 2026 (sera)**, registrate all'apertura del giro «chiusura, misure e correttore» (28-29
novembre), sulle proposte e sulle domande del giro «scansioni, ricerca e build» e sulla revisione dei suoi documenti di chiusura. *Il brief le
numerava dalla 31; la 31 (del 26 novembre, registrata il 28) e la 32 c'erano già: prendono i numeri dal 33 al 42, nell'ordine del brief.*

33. **Un difetto nuovo che sta solo su testo che prima non si sentiva per niente non conta come peggioramento** (è la risposta alla domanda
    della decisione 30 sulla decisione 24), **ma va elencato per un giro futuro**. La regola delle colonne resta accesa. *28 novembre 2026.*
34. **Nella ricerca nella libreria il predefinito diventa «prima la frase esatta».** *28 novembre 2026.*
35. **Nelle ricerche per numero, la riga esatta che ripete la stessa intestazione del salto dice «lo stesso articolo di sopra».** *28 novembre
    2026.*
36. **Con l'annuncio breve, un segnale solo sulla prima riga dei passi pertinenti separa le corrispondenze esatte dai passi.** *28 novembre 2026.*
37. **La ricerca sull'iPad conta tutte le parole in una passata sola.** *28 novembre 2026.*
38. **Nella lettura di Vision sul Mac c'è un tempo massimo per pagina, poi un nuovo tentativo, poi la pagina annunciata come non letta.**
    *28 novembre 2026.*
39. **Xiaomi-OCR-0 resta provvisorio.** Il deposito per scaricarlo si fa dopo la trasmissione, con l'accesso fatto dal maintainer, che tiene
    per sé la chiave; intanto il giro prepara, come lavoro silenzioso, le istruzioni brevi per farlo in pochi minuti. *28 novembre 2026.*
40. **Prima della lettura di una scansione il Mac mostra la stima del tempo per il libro intero con ogni lettore**; la frase di GLM dice
    «circa dodici secondi a pagina»; la soglia di memoria di Xiaomi si rivede sui picchi misurati. *28 novembre 2026.*
41. **Il lettore preimpostato non cambia**; con i numeri del giro «chiusura, misure e correttore» si scrive una proposta. *28 novembre 2026.*
42. **I nomi d'autore e il titolo di volume rimasti nel `CLAUDE.md` e in tre righe di ottobre del CARRYOVER si tolgono dai file di oggi**,
    senza riscrivere la storia del repo. *28 novembre 2026.* *[12 dicembre 2026: il brief del giro «manutenzione, ordine e doppi
    controlli» l'ha estesa a tutto il repo, anche ai nomi dei file d'origine e agli ISBN, con le sigle v01-v52 del banco al posto dei
    nomi; i residui da decidere sono nel CARRYOVER 3.0, sezione 8.]* *[20 dicembre 2026: il maintainer ha approvato le risposte ai
    residui: i sei file d'analisi col nome d'autore nel nome prendono il nome del loro plugin; le forme brevi usate come nomi di volume
    nell'archivio diventano sigle, guardate una per una, solo dove nominano un volume; i soprannomi dei campioni DeJure v07-v10
    diventano sigle; «dei nomi d'autore fuori dai 52 volumi si tolgono anche quelli che identificano un volume che abbiamo usato;
    restano solo i nomi che non sono volumi» (parole del maintainer; in pratica restano, per esempio, i manualisti citati per confronto e
    gli esempi di questo documento). Applicata dalla manutenzione del 20 dicembre (CARRYOVER 3.4, sezione 8).]*
43. **Il sistema minimo diventa il 26 per iPhone, iPad e Mac**, perché coincide con i sistemi che le reti provano e non esclude nessun Mac capace
    di far girare l'app. L'attuazione nel codice spetta al giro della build 7. *8 dicembre 2026.*
44. **Un testo è invisibile solo se ha il colore dello sfondo sotto di lui.** Un testo bianco su una pagina bianca si scarta ancora; un testo
    bianco su uno sfondo scuro si legge. Una regola sola vale in tutti i punti che prima scartavano il testo quasi bianco guardando solo il suo
    colore. Se un PDF ha del testo ma è stato scartato tutto, l'app non parla di scansione: dice in prosa che cosa è successo. *9 dicembre 2026*,
    dal brief del giro «build 7 del Mac e 70 dell'iPad», dopo un PDF di appunti esportato da Pages con ogni pagina dipinta di nero e il testo
    bianco, che l'iPad e il Mac dicevano «senza testo leggibile». *[Attuazione prudente della frase, nell'esito del giro qui sotto: quando fra le
    righe scartate c'è anche una sola riga d'arredo o non riconosciuta, la frase dice al condizionale che, se le pagine sono immagini, serve l'OCR.]*
45. **Per ora la regola della decisione 44 vale solo nei documenti a testo chiaro su sfondo scuro**: quelli in cui almeno un decimo dei caratteri
    è testo chiaro su uno sfondo che chiaro non è. Negli altri documenti resta la regola di prima (il testo quasi bianco si scarta guardando il
    suo colore), così il banco dei 52 volumi non cambia. La regola generale, con le foglie che le servono (le linguette laterali dei codici, le
    copertine, le cifre bianche nei cerchietti neri, le pagine promozionali), spetta a un giro dedicato. *9 dicembre 2026*, la «terza strada»
    proposta dal giro, dopo la misura: applicata alla lettera, la regola cambiava la lettura di 6 volumi su 52 nei segmenti e di 7 al byte (oltre
    1.300 segmenti in più in ciascuno dei due codici tascabili, dalle linguette).
    *[La regola generale è attuata dal 28 dicembre 2026, nel giro sul disegno della pagina (`PageDrawing.swift`), con quattro esclusioni al posto delle
    foglie: una scritta chiara che ricorre nello stesso posto in più di tre pagine, o in moltissime (linguette, ancore), una sotto i quattro punti, una con meno di
    due lettere e senza una scritta accanto (le cifre nei cerchietti), e le ultime due pagine di un volume di almeno cinquanta (la quarta di copertina e la pubblicità). Per il resto il bianco su un fondo che bianco non
    è si legge, in ogni documento. Nel banco dei 52 cambia un volume, v05, dove si legge il titolo della copertina; nella finanza tornano le scritte di dodici
    documenti, quasi tutte titoli.]*
46. **La cura del testo chiaro entra come cura 70, con l'offerta di rielaborazione; la cura che scrive con le lettere i segni di legatura «ff»,
    «ffi» e «ffl» entra spenta.** Accesa cambierebbe la lettura di 5 volumi del banco; «fi» esce già con le due lettere. *9 dicembre 2026.*
47. **Una guida con la voce, dentro l'app, su iPhone, iPad e Mac.** *14 dicembre 2026*, dal brief del giro «tutorial guidato con voce». Parte
    dalla Home (dove stanno le cose e che cosa fanno), apre un documento scritto apposta e fa lo stesso lì: i contenitori separati del lettore e
    il gesto d'uscita (lo strofinamento a due dita, spiegato fin dal primo tentativo: chi non lo conosce crede che manchino i tasti per tornare
    indietro, mentre è la separazione dei contenitori), le azioni personalizzate per segnalibri e sottolineature, i tasti della dimensione del
    testo (avvertendo che dopo il tocco l'app rielabora e reimpagina), e poco altro, con misura. Tono neutro, professionale, paziente; niente
    frasi che infantilizzano. Le regole:
    - **la voce della guida e VoiceOver non si sovrappongono mai**. La guida va a passi: parla, aspetta l'azione, verifica lo stato vero
      dell'app (per la dimensione del testo la fine vera della reimpaginazione) e conferma. Sull'iPhone e sull'iPad **le frasi della guida
      hanno la precedenza sulla coda di VoiceOver** (decisione del maintainer, 15 dicembre 2026, dopo la prova della build 71): quando la
      guida risponde a qualcosa di appena successo (un passo fatto, un errore riconosciuto, una finestra aperta) lascia a VoiceOver la
      parte essenziale di ciò che sta dicendo, cioè il nome dell'elemento appena raggiunto o l'inizio del blocco, misurata con la voce e
      la velocità della persona; poi lo zittisce con un annuncio muto ad alta priorità e parla, a volume pieno. Se una finestra, un
      contenitore o un salto stanno per spostare il cursore, prima lo aspetta, per non essere tagliata dal nuovo elemento. Dove il passo
      chiede di ascoltare (avanzare nel testo, la nota col suo suono) il testo si sente tutto, e si taglia solo la coda delle azioni e dei
      suggerimenti. Quando l'app non sa che cosa VoiceOver stia dicendo, o quanto dura (per esempio al ritorno nell'app, o dopo una
      rotazione), non taglia: aspetta che finisca. **Un gesto nuovo della persona ridà la precedenza a VoiceOver**: la guida si ferma, e
      un'istruzione interrotta si ridice una volta, quando VoiceOver ha finito tutto. Lo stesso per i promemoria e per il testo del riquadro
      letto con VoiceOver. Chi esplora mentre la guida aspetta di parlare si sente tagliare VoiceOver una volta sola: poi la guida parla
      quando la persona si ferma; e chiusa la guida, il saluto non insegue chi è già altrove. Mentre la persona scrive in un campo, la guida
      tace. **Quando viene il loro turno, le frasi che dipendono da dove si è si confrontano con lo stato vero dell'app** (sull'iPhone e
      sull'iPad dalle revisioni dello stesso giro; sul Mac dal giro «la guida, chiusura e test esterno», 19 dicembre 2026, con la stessa
      regola adattata ai turni: le frasi si decidono quando la persona preme «Ascolta», che le chiede tutte, con la lettura ferma dietro la
      finestra della guida, e il testo di quella finestra dice ciò che si sentirà premendolo e, durante il turno, ciò che si sente): la
      conferma di uno scrub nomina il contenitore dove la persona è davvero, anche se intanto ci ha ripensato; nella finestra del
      segnalibro non si sente «torna al testo con lo scrub», che lì vuol dire Annulla, ma la
      frase della finestra, e chi è già tornato nel testo sente al suo posto il promemoria, che parte dal testo; «questa è una nota» si dice
      sulla nota (fra i comandi solo a chi preme «Ripeti» con la lettura ferma lì), e chi l'ha superata e chiede di ripetere risente
      «muoviti fino a una nota»; questa istruzione, che spiega anche il suono delle note, torna a chi non l'ha sentita per intero. **Un errore
      fatto mentre la guida spiega si commenta subito**, al posto dell'istruzione che ha interrotto: la spiegazione dice già che cosa fare, e
      l'istruzione torna solo se si interrompe anche quella. **Le frasi che dicono dove si è** (dal 19 dicembre 2026, sull'iPhone e
      sull'iPad con VoiceOver) hanno una forma registrata per il posto: le istruzioni e i promemoria della dimensione del testo e
      dell'uscita non chiedono lo scrub a chi è già fra i comandi, e le conferme di «Importa un documento» e del salto al richiamo non
      chiamano «questo» un elemento che la persona ha già lasciato. I limiti: VoiceOver non avvisa l'app quando la persona sfoglia le azioni
      di un elemento col rotore, e una frase può cominciare sopra quelle parole, o zittirle; nella scelta dei file, che è di un altro
      processo, la guida non zittisce mai VoiceOver, ma un gesto fatto proprio mentre comincia a parlare non le arriva. Sul Mac, dove
      nessuna notifica dice quando VoiceOver ha finito, con VoiceOver la guida parla **a turni**: quando la persona preme «Ascolta» nella
      finestra della guida. **Tutto il turno conta come chiesto**, non solo la sua prima frase (deciso il 20 dicembre 2026, nell'app dal 22).
      Per esempio: la persona è arrivata su una nota, è passata alla finestra della libreria, è uscita dall'app e ci è tornata; preme
      «Ascolta» e sente «Riprendiamo da dove eravamo», poi «Questa è una nota», perché la lettura è ancora ferma lì (prima sentiva solo
      «Riprendiamo»). Su iPhone e iPad «Ripeti» chiede la prossima frase, com'era. A fatto compiuto in un'altra finestra l'avviso lo dice
      VoiceOver stesso, in coda; senza VoiceOver la guida parla da sé;
    - **ogni frase ha il suo testo**, leggibile con VoiceOver e col braille (il riquadro della guida sull'iPhone e sull'iPad, la finestra
      «Guida di ScaboPDF» sul Mac); l'ultima istruzione si ripete («Ripeti», il tocco magico; «Ascolta» sul Mac); la guida funziona anche
      senza VoiceOver, con le frasi della sua variante;
    - **le combinazioni di tasti e i gesti di VoiceOver si dicono solo dopo un errore, un'inazione o un'incertezza** (si presume che la
      persona li conosca); lo scrub si spiega subito; i tasti dell'app si dicono sempre;
    - **lo scrub si nomina per intero una volta sola** (correzione del maintainer, 14 dicembre 2026): la prima frase che lo nomina dice
      «lo strofinamento a due dita, detto anche scrub», tutte quelle dopo solo «scrub». Nel percorso normale è la prima spiegazione;
      dopo una ripresa della guida, con VoiceOver acceso a metà o con la prima spiegazione interrotta prima del nome, la prima frase
      che lo nomina è un'altra, e la guida ne dice la versione completa (le frasi `.prima` del copione; nelle istruzioni e nei
      promemoria anche col gesto spiegato); una frase già sentita in quella forma, ripetuta, si ridice uguale;
    - **ogni passo dice com'è fatto lo schermo e dove sta ogni cosa** (correzione del maintainer, 14 dicembre 2026): in alto, in basso, a
      sinistra, a destra e in che ordine, anche e soprattutto con VoiceOver (con l'ordine in cui VoiceOver legge): la Home, il lettore con
      la barra dei comandi e il testo, la finestra del segnalibro, il riquadro della guida, le Impostazioni e, sul Mac, le finestre e la
      loro disposizione. Le posizioni sono misurate sull'interfaccia vera, su iPhone e iPad in verticale e in orizzontale e sul Mac; dove
      cambiano col dispositivo la frase ha la sua variante, altrimenti le dice in un modo che vale sempre. Descrizioni chiare e brevi,
      non elenchi lunghi;
    - **proposta al primo avvio, mai imposta**: sull'iPad e sull'iPhone dopo la scelta del tema, sul Mac all'avvio; a chi ha già l'app una
      volta sola, al primo avvio dopo l'aggiornamento («Novità: una guida con la voce»). Si esce in ogni momento («Esci dalla guida», con la
      conferma); si riapre dalle Impostazioni e, sul Mac, dal menu «Aiuto» (con ⌥⌘G per tornare alla guida). Se l'app si chiude a metà, al
      riavvio la guida chiede se riprendere o chiudere; Esc rimanda la domanda (la guida resta sospesa, e dalle Impostazioni si
      riprende o si chiude, non si ricomincia sopra);
    - **il documento della guida** è un testo originale, scritto per la guida (nessun testo dei volumi, nessun nome d'autore o titolo): passa
      dalla catena vera come ogni PDF e non resta nella libreria, salvo che la persona scelga di tenerlo; alla fine la guida rimette tutto
      com'era (la dimensione del testo, i tag nati durante la guida, l'ultimo libro aperto) salvo quello che la persona sceglie di tenere,
      e rimette solo ciò che ha cambiato lei: un tag usato anche altrove, un libro aperto o una dimensione scelta mentre la guida era
      sospesa restano;
    - **la voce**: ElevenLabs, modello Eleven v4 (rilasciato a settembre 2026, non è un servizio in prova: la licenza commerciale del piano
      vale), voce «Giulia», pochi tag; l'audio si genera una volta sola e viaggia dentro l'app, in AAC mono; l'app non si collega mai a
      ElevenLabs né alla rete per la guida;
    - **gli imprevisti** (azione sbagliata, nessuna azione, gesti nel momento sbagliato, uscita a metà, app chiusa e riaperta, rotazione,
      dimensione cambiata mentre la guida parla, interruzioni dell'audio, VoiceOver spento o acceso a metà) ricevono una risposta calma e la
      guida riprende il filo: al più due richiami per chi non agisce, al più due spiegazioni per errore. Gli errori che la guida spiega sono
      due, sull'iPhone e sull'iPad: nel passo dello scrub muoversi nel testo invece di fare lo scrub, in quello del segnalibro chiudere la
      finestra senza salvare. Nel conto entra anche la spiegazione che la guida dice invece di un'altra frase (dal 22 dicembre 2026; prima, in
      casi rari, se ne sentiva una terza). Per esempio: chi chiude la finestra senza salvare per tre volte sente la spiegazione due volte.
    Il copione, con le varianti per piattaforma e con o senza VoiceOver, è la fonte unica del testo: `app/ios/ScaboGuide/Sources/ScaboGuide/
    Resources/COPIONE.md`. *[Attuazione: giro «tutorial guidato con voce», laboratorio `giro_tutorial_20261214_e7769d5`; il primo tempo con
    una voce di sistema segnaposto, il secondo con l'audio definitivo: 127 frasi, circa 23 minuti di voce, 9,1 MB in AAC mono a 48 kbit/s.
    Con VoiceOver la guida non propone la sottolineatura, perché con VoiceOver le sottolineature non si offrono (§ 6): il maintainer l'ha
    confermato il 14 dicembre (basta la frase della conferma del segnalibro); sul Mac i turni con «Ascolta» restano.]*
48. **L'aspetto dell'app si rinnova: tre atmosfere, decorazioni, pulsanti pieni.** *20 dicembre 2026*, dal brief del giro «overhaul
    grafico, prima tappa: l'atmosfera Elettrico». Da austero l'aspetto diventa ricco e rifinito; il carattere resta accademico e serio. Al
    livello pieno le decorazioni sono marcate e decise, a quello intermedio più sobrie e discrete. Niente di infantile, bizzarro,
    stroboscopico o pacchiano. Le regole:
    - **tre atmosfere**, ognuna con la sua tavolozza e il suo linguaggio decorativo. *Elettrico*: tantissimi frammenti piccolissimi e
      intrecciati, come scintille elettrostatiche, con piccole scariche e motivi a fulmine a catena. *Acido*: linee, curve, sagome gassose
      e fumose, filamenti e segni alchemici. *Ambra*: aurora e nebbie, intrecci di colori contrastanti in nastri, reticoli o eliche come il
      DNA;
    - **vale per tutti i temi e i preset, chiari compresi**: molti ipovedenti non soffrono il bagliore, anzi vogliono contrasti netti;
    - **nella schermata iniziale si può calcare la mano**: decorazioni ai bordi, fra le sezioni e anche al centro, sempre nascoste a
      VoiceOver;
    - **conta la visibilità delle forme, non solo il contrasto del testo**. Un pulsante pieno e colorato si trova meglio di una scritta su un
      fondo uguale alla pagina: i pulsanti pieni sono la strada principale, quelli col solo contorno una scelta;
    - **nella vista di lettura il contenitore del testo non ha nessuna decorazione**, e non ci sono animazioni, a nessun livello. La barra
      degli strumenti ha i tasti pieni o col solo contorno, nella tavolozza e nel carattere dell'atmosfera;
    - **le animazioni solo col livello pieno**: semplici, toccano quasi solo la luminosità delle decorazioni che ci sono già e aggiungono
      pochissimo di visivo; lente, graduali, delicate, eleganti. Ogni atmosfera ha la sua, o una manciata. Niente oggetti che compaiono e
      spariscono, niente di improvviso o intermittente;
    - **i tasti pieni hanno un po' di variabilità** alla maniera del Liquid Glass, poca, legata alle impostazioni di sistema del Liquid Glass
      e della trasparenza;
    - **nelle Impostazioni una parte per personalizzare l'aspetto**: l'atmosfera, la quantità di decorazioni (piene, discrete, nessuna), i
      pulsanti (pieni o col solo contorno), la luminosità del testo (per chi viene abbagliato e per chi vuole il massimo stacco). Il tema
      c'è già nei preset. Una voce compare solo quando ha una scelta vera;
    - i disegni preparati con Claude Design sono solo ispirazione: non si copiano e non si usano per intero.
    Le regole visive complete sono in `SPECS.md` § A (riscritto lo stesso giorno), gli assi e la tecnica in
    `DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` § 9. *[Attuazione, prima tappa (20-21 dicembre 2026), laboratorio
    `giro_overhaul_20261220_df73100`: l'atmosfera Elettrico in ogni tema, la schermata iniziale decorata e animata su iPhone, iPad e Mac, i
    pulsanti in tutta l'app dell'iPad e nelle finestre principali del Mac, la barra del lettore, le tre voci nuove delle Impostazioni
    (l'atmosfera non è ancora una voce, perché è unica). Scelte dell'attuazione: ogni tema dà i suoi valori di partenza alle tre voci, e
    scegliere un tema le riporta lì; il Mac segue il sistema e ha le tre voci, non i temi dell'iPad; su iPhone e iPad, mentre si legge un
    libro, la schermata iniziale libera la memoria del suo disegno; con le decorazioni accese la parte dei workspaces scende di otto punti. Ambra, Acido e le altre schermate nelle tappe successive (CARRYOVER).]*
49. **L'overhaul, seconda tappa: l'Ambra, i temi anche sul Mac, l'Elettrico coi blu più vivi.** *21 dicembre 2026*, dal brief del giro
    «overhaul grafico, seconda tappa», sulle proposte e sul giudizio della prima. Le decisioni del maintainer:
    - **i temi dell'iPad arrivano anche sul Mac**: «Segui il sistema», Scuro ad alto contrasto, Chiaro e caldo, Testo grande e contrasto
      massimo, Calma, con una voce nelle Impostazioni del Mac e la scelta al primo avvio come sull'iPad, per chi è nuovo; chi ha già l'app
      tiene quello che ha;
    - **la quarta quantità di decorazioni, «Piene, ma ferme», non si fa**. La regola: se la luce stanca si sceglie «Discrete»; se dà
      fastidio, «Nessuna»; se non è un problema si lascia tutto acceso al livello pieno;
    - **l'Elettrico va bene come partenza**, coi blu un po' più saturi e più vari;
    - **la prossima atmosfera è l'Ambra**, completa in ogni tema e preset, chiari compresi, su iPhone, iPad e Mac. Oro e arancio sono i toni
      più a rischio di abbagliare: contrasto e luminosità del testo si sorvegliano con cura. L'Acido resta per la terza tappa.
    *[Attuazione (21-22 dicembre 2026), laboratorio `giro_ambra_20261221_3382c4b`. Scelte dell'attuazione: l'atmosfera di serie resta
    l'Elettrico, perché nessuno si ritrovi l'app di un altro colore senza averlo chiesto e perché è già giudicato buono come partenza; la voce
    «Atmosfera» sta subito dopo il tema, e scegliere un tema non la cambia; con l'Elettrico il testo dei libri ha i colori di prima (fondo,
    testo, titoli e ruoli), cambiano solo i comandi intorno. Sul Mac il tema
    decide il chiaro e lo scuro di tutta l'app, menu e pannelli di sistema compresi; «Testo grande» ingrandisce il libro, l'elenco dei libri e i
    pulsanti e mette una riga fra gli elementi del libro, «Chiaro e caldo» allarga le righe, «Calma» attenua gli elementi fuori dal fuoco; ciò
    che VoiceOver dice è lo stesso in ogni tema. Resta il limite di sempre della lettura sul Mac: ogni elemento si vede su una riga sola, e se
    è lungo la fine è tagliata (con «Testo grande» prima), mentre VoiceOver lo legge intero. Al primo avvio il Mac usa pulsanti d'opzione e «Continua» (Invio), così si passa da un tema
    all'altro ascoltandoli prima di decidere. «Modelli e officina» e «Diagnostica» restano per la quarta tappa.]* *[Fatte nella terza:
    decisione 51.]*
50. **Il testo grande nei libri: su iPhone e iPad parte più grande, sul Mac va a capo.** *21 dicembre 2026*, sulle due domande della revisione
    della seconda tappa dell'overhaul. Le decisioni del maintainer:
    - **su iPhone e iPad, scegliendo «Testo grande, contrasto massimo», il testo dei libri parte più grande**, sempre regolabile coi tasti A, e
      senza toccare chi l'ha già scelto. È quanto prevede `DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` § 4.2: il tema dà un punto di partenza alla
      dimensione. Si fa in un giro futuro;
    - **sul Mac il testo dei libri va a capo invece di tagliarsi.** Si fa in un giro dedicato, perché tocca la lettura, con tutte le reti della
      lettura e della vista del Mac.
    Nessuna delle due entra nella seconda tappa né nella terza. *[La seconda è da attuare: CARRYOVER § 4.]*
    *[Attuazione, prima parte (29 dicembre 2026, build 82; laboratorio `giro_arretrati_20261228_8f247bd`). Scegliendo «Testo grande, contrasto massimo» il
    testo dei libri va alla prima delle taglie che il sistema chiama «di accessibilità»: dalla dimensione di serie, da 17 a 28 punti (1,65 volte; sul Mac lo
    stesso tema va da 16 a 26). Chi ha già il sistema a una taglia di accessibilità sale di un gradino, e chi coi tasti A è già più su resta dov'è. Lasciando il
    tema la dimensione torna com'era, se nessuno l'ha toccata; una dimensione scelta dalla persona resta. Chi aveva già il tema non cambia. *Limite*: il punto
    di partenza si calcola alla scelta; se dopo si cambia la dimensione di sistema, cambia con lei anche quella dei libri.]*
51. **L'overhaul, terza tappa, nella stessa notte: l'Acido e le schermate che restano.** *21 dicembre 2026*, messaggio del maintainer durante
    le suite della seconda tappa. Le decisioni:
    - **l'Acido**, completo in ogni tema e preset, chiari compresi, su iPhone, iPad e Mac, con la sua tavolozza e il linguaggio della
      decisione 48 (linee, curve, sagome gassose e fumose, filamenti e segni alchemici); al livello pieno animazioni quasi solo di luminosità,
      lente e delicate. Il verde acido e il lime sono molto luminosi: bagliore e contrasto si sorvegliano come per l'Ambra. La voce «Atmosfera»
      passa a tre scelte;
    - **le schermate dell'app non ancora toccate e, sul Mac, «Modelli e officina» e «Diagnostica»**, per chiudere l'arco (era la quarta tappa);
    - restano fuori l'audio della guida (crediti zero) e l'icona.
    *[Attuazione (22 dicembre 2026), laboratorio `giro_acido_20261222_6f284e4`. L'Acido segue le regole dell'Ambra contro l'abbaglio: sulle
    pagine scure il tasto è una giada piena, mai più luminosa del tasto dell'Elettrico, e il lime colora solo l'angolo che sfuma e le
    decorazioni; sulle chiare tasti e accenti sono un verde bosco scuro con la scritta bianca. La scena: lame lucide a mezzaluna col dorso lime,
    una lama lunga che le attraversa, fasci di fili, raggi che salgono di sbieco, un fumo, archi di cornice agli angoli in basso (mai un
    rettangolo intorno a qualcosa) e pochi segni alchemici tenui, solo la luna e il segno dell'acqua, fatti di curve: niente croci, cerchi col
    punto o triangoli, che sembrerebbero comandi. Il respiro è il più lento dei tre. Le altre schermate dell'iPhone e dell'iPad (Tag,
    workspace e cartelle, Ricerca, Impostazioni, segnalibri per tag, primo avvio) hanno un fondo sobrio: al più discreto, quindi fermo, anche
    con le decorazioni piene; le scritte delle intestazioni e dei piè di sezione hanno la loro zona calma. Le finestre sopra il libro
    (segnalibri, ricerca nel libro) restano senza decorazioni, come la lettura. Sul Mac la Diagnostica è vestita come le Impostazioni, coi
    pulsanti dell'app; «Modelli e officina» prende i fondi della tavolozza, mentre scritte e pulsanti restano di sistema. Ai tester interni
    con la build 76 dell'iPad e la 12 del Mac (main `83d6ab0`); l'arco dell'overhaul è chiuso.]*
52. **Le spiegazioni delle Impostazioni dicono che cosa fa ogni scelta, e per chi è.** *22 dicembre 2026*, dal brief del giro «verifiche e
    rifiniture». Le decisioni del maintainer:
    - i testi che accompagnano le voci delle Impostazioni, che VoiceOver legge, **dicono con esattezza che cosa fa oggi la scelta e per chi è
      pensata**, in italiano semplice, in frasi complete, senza gergo, abbastanza brevi da ascoltarsi bene;
    - dove la voce è la stessa, **iPhone, iPad e Mac dicono la stessa cosa**; i nomi delle voci restano, salvo un nome sbagliato;
    - sul Mac una scritta che si sente due volte si dice una volta sola.
    Sono due eccezioni alla regola dell'overhaul (VoiceOver dice le stesse cose di prima), valide solo per questi testi. Da qui in poi, chi
    cambia ciò che fa una voce cambia nello stesso lavoro anche la sua spiegazione.
    *[Attuazione (22 dicembre 2026), laboratorio `giro_verifiche_20261222_2478644`; ogni frase, com'era e com'è, sta nel suo referto. Le parole
    comuni alle due piattaforme vengono da una fonte sola (`AppearanceWording` e `ReadingSettingsWording`, in ScaboChain). Tre nomi portavano la
    spiegazione dentro il nome e sono diventati «Comoda», «Generosa» e «Senza colore». «Testo grande» ha due spiegazioni diverse, perché fa cose
    diverse: sul Mac ingrandisce tutte le scritte finché è scelto, su iPhone e iPad ancora no (dalla build 82 sì, nei libri e alla scelta, e la frase lo dice:
    «quando lo scegli, nei libri il testo cresce»). Sul Mac le voci e le
    loro spiegazioni sono le stesse, ma le note sotto sono due sole, perché la finestra stia intera sullo schermo di un portatile. Doppioni sul
    Mac, ascoltati con VoiceOver: la domanda della schermata delle scansioni, curata; la riga del libro e le descrizioni dei lettori si sentivano
    già una volta sola.]*
53. **Una build di sola manutenzione, e il nome dell'app.** *23 dicembre 2026*, dal brief del giro «manutenzione: i sei difetti e il nome». Le
    decisioni del maintainer:
    - i sei difetti misurati nel giro prima si curano, benché le cure cambino dove va il cursore di VoiceOver o che cosa si sente: i quattro della
      lettura con VoiceOver su iPhone e iPad (due libri affiancati, lo schermo girato, due libri collegati, il numero del risultato), le note che non
      si leggevano mai, «Modelli e officina» sul Mac. Per il resto VoiceOver dice e fa le stesse cose di prima;
    - su iPhone e iPad l'app si chiama **«ScaboPDF»** anche sotto l'icona, come sul Mac. Cambia solo il nome mostrato;
    - all'avvio l'app continua a partire **dalla Home** fino alla fine del test esterno (§ 2.5). Se ne riparla se lo chiedono i tester.
    La regola del punto di lettura, che finora stava solo nel codice e nel CARRYOVER, è scritta nel § 2.5.
54. **Le build anche agli esterni, le cure della lettura ai libri del Mac, la frase della guida.** *23 dicembre 2026*, dal brief del giro
    «correzioni, residui e pulizia». Le decisioni del maintainer:
    - le build di quel giro, la 79 dell'iPad e la 15 del Mac, vanno anche al gruppo «ScaboPDF Prova esterna», con le note riscritte per chi non è
      del mestiere;
    - l'offerta «Lettura migliore disponibile» arriva **anche sul Mac** ai libri già importati, come sull'iPad;
    - la frase della guida del Mac sulle Impostazioni si registra di nuovo, perché saltava la parte Aspetto. Tetto: 1.000 crediti.
    *[Attuazione (23 dicembre 2026), laboratorio `giro_correzioni_20261223_df5733f`. L'offerta sul Mac estende quella dei modelli (decisione 20):
    com'è fatta e dove è diversa dall'iPad sta nel § 12.13. Verificato prima, come chiesto: «Prepara una lettura migliore…» portava già le cure a un
    libro già importato, ma niente lo diceva; togliere il libro e importarlo di nuovo perde segnalibri, sottolineature e punto di lettura (restano
    i tag). La frase della guida è costata 381 crediti.]*
55. **La voce cambia lingua per i capoversi interi in un'altra lingua, sull'iPad.** *27 dicembre 2026*, dal brief del giro «riordino dei
    documenti», sulla proposta del banco di banca e finanza (`BANCO_FINANZA.md` § 5). La decisione del maintainer: **sull'iPad la voce cambia
    lingua quando un capoverso intero è in un'altra lingua, ma non per le singole parole né per le note.** Si attua nel prossimo giro, il primo
    dei nove proposti (`BANCO_FINANZA.md` § 12), con la regola prudente del § 5 per riconoscere quei capoversi. «iPad» è l'app di iPhone e
    iPad, che ha una vista di lettura sola (lettura di chi lavora); sul Mac l'app non dichiara nessuna lingua e resta com'è. Supera, per i
    capoversi interi, la non conformità dichiarata al criterio 3.1.2 delle WCAG (`ANALYSIS_ACCESSIBILITA_AREE_SCOPERTE.md`).
    *[Precisata dal maintainer il 27 dicembre 2026, nel brief dei cinque giri: vale per l'app di iPhone e iPad. Attuata il 28 dicembre 2026
    (`DocumentLanguage.swift`): un capoverso cambia voce se nessun suo pezzo è nella lingua del libro e almeno tre su quattro sono in una sola lingua
    fra inglese, francese, tedesco, spagnolo e italiano; vale anche al contrario, per un capoverso italiano in un libro inglese. Con la stessa cura
    la lingua del libro si sceglie a voti su tutto il testo, e non più dalla prima riga stampata: 83 documenti su 83 giusti fra il banco e la finanza.
    Nel banco cambiano voce 1.146 capoversi, quasi tutti in due riviste plurilingui; nella finanza 192.]*
56. **Tabelle, figure e grafici: un elemento solo, che si annuncia e si apre.** *27 dicembre 2026*, dal brief dei cinque giri del banco di finanza,
    sulla domanda di `BANCO_FINANZA.md` § 10. Le decisioni del maintainer:
    - nel flusso una tabella, una figura o un grafico è **un elemento solo**, e il suo contenuto non si legge più in fila; si annuncia col suo **tipo**
      se il tipo è affidabile, altrimenti con una dizione generica;
    - due azioni: **leggerla a mano** (le tabelle cella per cella, con i movimenti di tabella del sistema, su iPhone, iPad e Mac; per le scritte
      dentro le figure la forma la propone il giro) e **estrarla come immagine**, col suo pannello. Nessuna esportazione dei dati;
    - chi entra in una tabella deve sapere **quanto è affidabile** ciò che legge;
    - il testo esce dal flusso **solo quando l'app è sicura**: nel dubbio resta dov'è. Per la regola «nessuna lettera persa» conta il testo del flusso
      e quello dentro una risorsa annunciata, e nient'altro.
    Supera la forma additiva del 2026-10-12 (§ 7.9) quando l'app è sicura; negli altri casi quella forma resta.
    *[Attuazione, prima parte (28 dicembre 2026, laboratorio `giro_finanza_cinque_20261227_4dfd4e9`; tecnica in `RISORSE_VISIVE.md` § 8). Sicura vuol
    dire: almeno 0,90 di sicurezza del modello, le guardie di geometria, e un contenuto che non è quasi solo prosa. Sulle pagine annotate, sopra
    quella soglia, le tabelle vere sono 49 su 49 e le figure 27 su 27. La finestra di «Leggi la tabella» dice per ora le righe stampate, dall'alto in
    basso; le celle arrivano col sesto giro. «Grafico» si dice se lo dice la didascalia o se dentro c'è la scala di un asse, se no «Figura». Le
    scritte di una figura si leggono con «Leggi le scritte», nella stessa finestra. Sulle scansioni lette dal Mac la sicurezza non è misurata: la tabella si annuncia e il
    testo resta nel flusso.]*
    *[Seconda parte, le celle (28 dicembre 2026, giro 6; `RISORSE_VISIVE.md` § 9). «Leggi la tabella» apre la tabella divisa in celle, con la navigazione di tabella del
    sistema su iPhone, iPad e Mac; «Riga per riga» e «Cella per cella» passano dall'uno all'altro modo. Prima della tabella si dice **sempre** quanto fidarsi: «Attenzione»
    se sulla pagina c'è una traccia di errore, se no che la divisione può sbagliare lo stesso. Se le celle non si trovano, o le loro parole non sono tutte quelle della
    tabella, si legge riga per riga e si dice perché. Per le tabelle che nel file sono solo un'immagine non c'è ancora niente da leggere.]*
57. **Il testo barrato si legge a parte, fra due avvisi.** *27 dicembre 2026*, stesso brief, sulla domanda di `BANCO_FINANZA.md` § 10. Il testo che nel
    PDF è barrato sta, dove si può, in **blocchi suoi**, e comunque è sempre preceduto da **«inizio testo barrato»** e seguito da **«fine testo
    barrato»**, su iPhone, iPad e Mac.
    *[Attuata il 28 dicembre 2026 (ScaboChain `PageDrawing.swift`, ScaboCore `StruckText.swift`). Il segno viene dal disegno della pagina: un filetto
    orizzontale che attraversa la parola a metà altezza, per almeno sei decimi; o un'annotazione «barrato» messa sul PDF, che vale sempre. Se il documento
    ha davvero dei tratti barrati lo dicono i filetti che cominciano e finiscono con le parole che coprono: almeno tre, e almeno sette su dieci di
    quelli che attraversano una parola. Su 83 documenti si accende in uno solo, v56: riga per riga, 25.791 lettere barrate su 25.793 hanno il loro avviso, e delle
    290.589 che valgono nessuna. I filetti di tabelle, frazioni e collegamenti, che negli altri attraversano parole per caso, no. Dove parola vecchia e parola nuova sono
    stampate attaccate si guarda lettera per lettera. Una frase intera barrata sta in un blocco suo, col numero del comma se ce l'ha; un tratto dentro una frase resta
    al suo posto fra i due avvisi, perché staccarlo spezzerebbe la frase che vale; un tratto lungo diviso fra più elementi, anche di una nota, ha i suoi avvisi in
    tutti. Una tabella con righe barrate resta nel flusso, dove gli avvisi si dicono. Gli avvisi fanno parte del testo (si vedono, si cercano, arrivano al
    display braille), ma non dell'impronta di segnalibri e sottolineature, che così ritrovano il loro posto. *Limite*: sulle pagine ruotate il barrato non si vede.]*
58. **Il testo aggiunto si legge fra due avvisi, come il barrato.** *28 dicembre 2026*, dal brief del giro «arretrati», sulla domanda del CARRYOVER § 3. Nei
    documenti a confronto il testo nuovo sta fra **«inizio testo aggiunto»** e **«fine testo aggiunto»**, su iPhone, iPad e Mac. Vale solo nei documenti che hanno
    anche del testo barrato. I due avvisi si dicono sempre, tutti e due, anche per un blocco aggiunto intero: la proposta di un avviso solo in testa non è stata
    accolta.
    *[Attuata il 29 dicembre 2026, build 82 e 18 (ScaboCore `AddedText.swift`, sulla strada del barrato in `RevisedText.swift`). Il nuovo si riconosce dal colore che
    accompagna i tratti barrati, anche con più autori, nelle note e in sfumature vicine; i collegamenti blu non contano. Sugli 83 documenti si accende solo in v56:
    555 tratti, ognuno col suo inizio e la sua fine. Le righe nuove non passano più per titoli perché sono colorate (274 titoli finti in meno); restano titoli
    quelli degli articoli e delle parti. Come per il barrato, gli avvisi non entrano nell'impronta dei segnalibri.]*
59. **Ogni parola con la sua voce.** *1 gennaio 2027*, dal brief del giro «la voce nei documenti inglesi e le note personali». La decisione del maintainer: **le
    parole dell'app si sentono sempre con la voce italiana, il testo del libro con la voce della sua lingua, anche dentro lo stesso elemento.** Vale su iPhone e
    iPad; le parole non cambiano, cambia solo la voce.
    *[Attuata il 1° gennaio 2027 (ScaboCore `SpokenPieces.swift`, app `SpokenLanguage.swift`). La causa: la lingua del libro era dichiarata sull'elemento intero, e
    VoiceOver dice in quella lingua anche le parole che aggiunge lui. Ora l'elemento è sempre italiano e la lingua del libro sta solo sulle sue parole. Vale per la
    lettura (qualifica dei titoli, introduzioni, tipo della risorsa, avvisi del testo barrato e aggiunto, valori, azioni), per la finestra delle tabelle, riga e
    colonna comprese, e per i posti in cui era il testo del libro a sentirsi con la voce dell'app: la Consultazione Rapida, i risultati della ricerca nel libro, i
    segnalibri senza nome, la scelta delle parole da sottolineare. In un libro italiano l'etichetta resta la stringa semplice di prima. Restano fuori, con la voce
    italiana: i titoli dei libri, la ricerca nella libreria e i segnalibri per tag, perché l'app non conserva la lingua di un libro chiuso; e gli avvisi che citano
    qualche parola del libro. Un capoverso in un'altra lingua (decisione 55) cambia voce nella lettura; nella ricerca, nella Consultazione Rapida e nell'elenco dei
    segnalibri si sente con la voce del libro.]*
60. **Ogni segno si sente col suo nome.** *1 gennaio 2027*, dallo stesso brief. Le decisioni del maintainer: dove il segno nel testo è giusto **cambia solo ciò che
    si dice**, nella lingua dell'elemento, subito e per tutti i libri, anche sul Mac; dove il segno è registrato male si cura la causa, solo se quello stampato è
    certo, e la cura arriva con l'offerta del § 12.13 ai soli libri interessati. Segnalibri, sottolineature, punto di lettura e note personali restano al loro posto, e la
    ricerca trova ciò che trovava. Le formule intere restano fuori: basta che ogni segno abbia un nome.
    *[Attuata il 1° gennaio 2027. Il nome: ScaboCore `SpokenSigns.swift`, nella fonte unica del parlato, in italiano, inglese, francese, tedesco e spagnolo. Le voci
    di sistema saltano in silenzio le lettere greche con le voci italiane, quelle degli alfabeti matematici, il segno meno, le frecce e «minore o uguale», e spezzano le
    parole stampate con una legatura. Una parola greca resta una parola; un meno al posto di un trattino resta un trattino; il pallino in testa a una voce d'elenco non
    si nomina, in una casella di tabella sì. La causa: ScaboCore `SymbolFonts.swift`, la cura 83. Restano senza nome i codici il cui carattere non è certo. Sul Mac i
    nomi dei segni non valgono per le intestazioni di colonna di una tabella.]*
61. **Una nota personale su ogni file.** *1 gennaio 2027*, dallo stesso brief. Le decisioni del maintainer: l'utente attacca a un file una nota scritta da lui, nella
    Home, nei contenitori e nella Ricerca. Si scrive dai tre puntini: «Scrivi una nota personale», che diventa «Modifica la nota personale», più «Togli la nota
    personale», che chiede conferma. Con VoiceOver si legge da sola, intera, in fondo all'annuncio del file, dopo le parole «Nota personale», e non dipende dai
    suggerimenti. Chi vede trova un segno sulla riga, e la nota tenendo premuto sul file: è una scorciatoia. La nota è del file (§ 12.6). Per ora su iPhone e iPad.
    *[Attuata il 1° gennaio 2027, build 83 (app `PersonalNote.swift` e `LibraryRowCell`, campo additivo `personalNote` nel modello). È il valore della riga, che
    VoiceOver dice dopo l'etichetta e prima di «Pulsante», e arriva anche al display braille. Scelte di dettaglio: la finestra si apre già sul campo; col testo
    cambiato «Annulla», Esc e il gesto di chiusura chiedono prima di perderlo; se l'app si chiude mentre si scrive, il testo si riprende dalle Opzioni del file
    («Riprendi la nota personale non salvata»); svuotare il campo e salvare è togliere la nota, con la stessa conferma; alla chiusura il cursore torna sul file, che
    dice la nota, e con «Annulla» ai suoi tre puntini. Nella nota i segni hanno un nome (decisione 60), e una nota tutta in un'altra lingua ha la sua voce (decisione
    59). «Libro già presente» la nomina, e il documento della guida con una nota resta nella libreria. La Ricerca non cerca nelle note, e un libro trovato solo nel
    testo dei libri compare senza nota e senza tre puntini, com'era: lì si apre il passo. **Sul Mac servirebbero**: la voce nel menu del
    libro (`FinestraHome`), una finestra di scrittura in AppKit, la nota nel valore della riga e un segno nell'elenco. Modello, frasi e regole ci sono già, in comune.]*

*Esito del giro (29 novembre 2026, build 69 dell'iPad e 6 del Mac, da main `27fcecb`; misure in `docs/BANCO_EMBEDDING.md` § 14 e
`docs/BANCO_OCR.md` § 49).* **Decisione 34**: nella ricerca nella libreria il predefinito è «prima la frase esatta»; una scelta già salvata resta
(si conserva col valore, non con la posizione). **Decisione 35**: la riga esatta che ripete l'intestazione di un salto dice «Lo stesso articolo di
sopra.» (o «paragrafo»), e con Controllo vocale si chiama anche col testo che si vede. *Resta da decidere* il caso di due salti o più: le righe uguali
non dicono a quale salto rimandano (domanda per il maintainer, revisione indipendente del 29 novembre). **Decisione 36**: con l'annuncio breve,
«Passi pertinenti:» solo sulla prima riga dei passi (con l'ordine «prima i passi» il segnale viene dopo i salti). **Decisione 37**: nella libreria
tutte le parole in una passata sola, con gli stessi numeri parola per parola (2.402 domande del banco, prove a caso col seme fisso, parole ripetute,
libro vuoto); sul Mac la mediana sale da 0,21 a 0,26 s e la ricerca più lenta scende da 3,30 a 0,46 s. La passata perde fino a sei parole contate e
vince da otto: *proposta* una soglia (§ 14.2). **Decisione 38**: sul Mac, tempo massimo di 30 secondi per pagina, un nuovo tentativo, poi la pagina
resta senza testo e lo si dice all'importazione, alla rilettura all'apertura e nell'officina; una lettura migliore con pagine non lette non si offre;
tre pagine di fila, o una scansione breve senza nessuna pagina, fermano la lettura col motivo; vale anche per la richiesta classica di macOS 14 e 15.
Restano proposte per un giro: un tetto complessivo alle pagine non lette, e le pagine non lette nel pacchetto per l'iPad. **Decisione 39**: istruzioni
del deposito in `docs/DEPOSITO_XIAOMI.md`. **Decisione 40**: nella scelta del lettore la stima del tempo del libro intero con ogni lettore, la frase
di GLM «circa dodici secondi a pagina», la memoria chiesta per Xiaomi a 4 gigabyte (sui picchi misurati; il picco cresce con le pagine del libro,
BANCO_OCR § 49.2). **Decisione 41**: il preimpostato non cambia; la proposta è nel BANCO_OCR § 49.6. **Decisione 42**: fatta il 28 novembre (`6c459f1`).

*Esito del giro (9 dicembre 2026, build 70 dell'iPad e 7 del Mac, da main `5db10b2`; misure nel laboratorio
`~/Developer/scabopdf-mac-lab/giro_build7_build70_20261209_5db10b2/` e nello STATO 2.84 del CARRYOVER).* **Decisione 43**: sistema minimo 26 in
tutti i pacchetti, nei progetti e nel `LSMinimumSystemVersion` del Mac; tolti i controlli di versione diventati sempre veri e i loro rami morti (fra
cui il modello d'impaginazione «sotto iOS 17», con l'ultima cura per i dispositivi che non potevano riconoscere tabelle e figure, e la richiesta
classica di Vision per macOS 14 e 15); restano i controlli su iOS 27 e quelli che dipendono da altro (lingue di Vision, modello di sistema di Apple,
compatibilità dei modelli del catalogo). La lettura non cambia: i 52 volumi identici al byte sulle due generazioni. **Decisioni 44 e 45**: lo
sfondo si prende disegnando la pagina con CoreGraphics, solo nei documenti in cui il testo chiaro per colore arriva a un decimo dei caratteri e solo
sulle pagine che ne hanno (il riquadro dello span e un anello di 2 punti, esclusi i riquadri degli altri testi; una pagina A4 a scala 1, circa 2 MB,
una alla volta); il documento è a testo chiaro su sfondo scuro se anche il testo chiaro su sfondo non chiaro arriva al decimo, e solo allora la
regola guarda lo sfondo, la stessa in tutti i punti che scartavano il testo quasi bianco; negli altri documenti l'estrazione resta identica al byte.
Gli appunti col testo bianco, che la build 69 diceva «senza testo leggibile», si leggono tutti sull'iPad (iOS 26.5 e 27) e sul Mac: 416 segmenti,
identici a quelli della versione col testo azzurro, che si leggeva già con la build 69 e resta uguale; le parole con «fi» escono intere. La frase
quando un PDF col testo non lascia niente da leggere dice quante righe c'erano e perché: se tutto il testo è stato tolto per il colore, parla solo
del colore; se fra le righe ce n'è anche una sola d'arredo o non riconosciuta (per esempio il timbro che si aggiunge al computer a una scansione),
dice al condizionale che, se le pagine sono immagini, serve l'OCR; non afferma mai che il PDF non è una scansione. È un'attuazione prudente della
richiesta del brief («l'app non deve parlare di scansione»), decisa nel giro dopo la revisione indipendente: presa alla lettera, la frase avrebbe
detto il falso proprio su una scansione con un timbro di testo, dove la build 69 diceva giustamente di fare l'OCR; un giro futuro non tolga
l'indicazione dell'OCR senza una decisione del maintainer. Limiti dichiarati: lo sfondo si guarda per span e la regola decide per riga, come prima;
«vicino al colore dello sfondo» è una classe di colore (testo e sfondo chiari), non ancora il contrasto; durante il disegno l'indicatore
d'avanzamento resta fermo *[non più: `6d9b5bb2`]*; tempo e memoria sull'iPad A14 non sono misurati. Sull'host il disegno costa circa 12 ms a pagina e la memoria non cresce
con le pagine; sui simulatori dell'iPad la bianca ha richiesto 9,6 s con iOS 27 e 10,6 s con iOS 26.5, contro 0,6 e 0,7 dell'azzurra: la
differenza è soprattutto il disegno delle 111 pagine in configurazione Debug, senza ottimizzazioni (il modello d'impaginazione non si carica per
nessuna delle due); le build di TestFlight sono ottimizzate come il codice misurato sull'host. **Decisione 46**: la cura 70 si offre con la regola «tutti e soli» (§ 12.13): misurati identici a tutti e quattro i
livelli i 52 volumi e i tre documenti della rete delle cure mirate, sulle due generazioni; la cura delle legature «ff», «ffi», «ffl» resta spenta.
**La cura della memoria delle scansioni del Mac** (BANCO_OCR § 49.7) è nella build 7: il libro scansionato di 300 pagine col lettore di Apple in 94
s, picco residente 1,23 GB (2,57 con la build 6), letture identiche; il banco delle scansioni identico alla build 6 in 234 letture su 234, anche sul
codice finale della build.

---

## 13. Ricerca testuale

### 13.1 Sistema duplice

ScaboPDF prevede un sistema di ricerca testuale **duplice**, ortogonale ai Layout di lettura.

Una ricerca **fuori dai file** opera sulla libreria di documenti dell'utente e permette di trovare un documento. Vive nel tab **Ricerca**, raggiungibile dalla navigazione principale.

Una ricerca **interna al file** opera sul testo del documento aperto e permette di trovare una stringa testuale. Si raggiunge da un controllo in barra strumenti, indipendente dal Layout attivo.

*Dal 26 novembre 2026* (§ 12.16, decisione 29): per una ricerca di almeno due parole, oltre alle occorrenze esatte, i passi per parole pesate e, per un articolo o un paragrafo chiesto per numero, il salto diretto; nella libreria i libri in ordine di peso delle parole. Le regole, le frasi e ciò che resta da confermare stanno lì. *Dal 28 novembre 2026* (decisione 31) le scelte d'ascolto della ricerca si fanno nella sezione «Ricerca» delle Impostazioni.

### 13.2 Tab Ricerca

Il tab Ricerca cerca fra **tutti i file importati nell'app**, attingendo al **contenuto pieno** dei documenti (non solo a titoli e metadati): questo permette di trovare un documento anche cercando una parola o una frase contenuta al suo interno. È anche il punto da cui si effettua l'**eliminazione definitiva** di un file dall'archivio (sezione 12.7).

Il tab Ricerca offre dei **filtri** e un tasto per **resettare i filtri**.

**Delega a Code:** il dettaglio dei filtri specifici (per workspace, per tipo di documento, per data di importazione, per formato PDF/XML/EPUB, per presenza di segnalibri o tag, eccetera) e la meccanica tecnica della ricerca a contenuto pieno sono **demandati alla fase di sviluppo con Code operativo**, che potrà definire i filtri più utili e implementabili in base alla struttura reale dei dati. È una delle questioni esplicitamente rinviate (vedi sezione 15.2).

**Ricerca a contenuto pieno realizzata nel giro «ricerca nella libreria» (2026-10-20, build 61).** I filtri restano per un
giro futuro. Mentre si scrive, il tab trova i titoli e i nomi dei file, come prima. Con **«Cerca»** (A capo, o la riga
«Cerca … nel testo dei libri») cerca anche nel testo di tutti i libri, con le stesse regole della ricerca nel libro (§ 13.3),
«Parola intera» compresa. Ordine di lettura (principio del § 12.1):
1. il campo;
2. la sezione «Nel testo dei libri»: «Parola intera», poi la frase del riassunto, poi un libro per riga, in ordine
   alfabetico, con il titolo e il numero di risultati («Titolo, 12 risultati»);
3. la sezione «Titoli e nomi dei file».

Dopo «Cerca» il fuoco va sul riassunto, quindi VoiceOver dice subito quanti libri e quanti risultati in tutto
(«3 libri, 47 risultati in tutto per «x».»). Zero risultati si dicono con un suggerimento. Scelto un libro, il libro si apre
sulla sua lista: la schermata «Cerca nel libro» con la ricerca già fatta e il conteggio detto subito. Scelto un risultato, la
lettura va lì con il rotore «Risultati della ricerca» attivo. «Annulla» lascia la lettura dove era; «Indietro» dalla lettura
torna alla Ricerca con i risultati di prima.

**Come funziona.** Ogni libro ha un **testo di ricerca** accanto alla cache della lettura: gli stessi byte che la ricerca
nel libro prepara in memoria, timbrati con la cache da cui nascono.
- Si scrive a ogni scrittura della cache: elaborazione, rielaborazione, lettura ricevuta dal Mac.
- Si mette da parte e si rimette insieme alla lettura precedente, e si cancella insieme al libro.
- I libri già in libreria prima di questa versione si mettono in pari in sottofondo, uno alla volta, solo con la Home in
  vista. Un libro il cui testo di ricerca manca o non corrisponde alla cache di adesso non si cerca: il riassunto lo dice («Un
  libro non si è potuto cercare: il suo testo di ricerca non è ancora pronto»). Così nessun risultato viene da una lettura
  che non c'è più.
- La ricerca scorre i libri uno alla volta: il file si mappa in memoria, si legge e si lascia. In memoria c'è sempre un libro
  solo, mai tutti; misure nel referto `~/Developer/scabopdf-gen-lab/referto/REFERTO_RICERCA_LIBRERIA.md`.
- Il testo dei libri non lascia mai il dispositivo (§ 12.12).

Il codice sta in ScaboCore (`LibrarySearch.swift`, solo Foundation), in `LibrarySearchIndex.swift` e
`SearchViewController.swift`.

### 13.3 Ricerca interna al file

La ricerca interna al file funziona indipendentemente dal Layout attivo. Avviata da qualsiasi Layout, restituisce i risultati come elementi navigabili.

La ricerca interna è progettata come **infrastruttura trasversale** e non costituisce un elemento di design dei singoli Layout.

**Realizzata nel giro «ricerca nel libro» (2026-10-19, build 60), su indicazione del maintainer.** Dove questa sezione
diceva che con un solo risultato l'app salta subito al risultato e che con più risultati mostra il primo con due frecce,
vale ora lo schema che segue: prima una schermata con il conteggio e i risultati, poi, nella lettura, il rotore, i tasti e
le due frecce.

- **Che cosa si cerca.** Il testo della lettura, cioè ciò che VoiceOver legge: corpo, titoli, note (anche i pezzi delle
  note lunghe frazionate) e testi normativi, con le parole spezzate a fine riga già ricomposte. Non si cercano gli
  annunci delle tabelle e delle figure (il loro testo è comunque nel flusso, subito dopo), gli intro sonori o parlati e il
  richiamo alla memoria prima delle note lette lontano (è testo ripetuto). Una frase che attraversa due blocchi della
  lettura o due pezzi della stessa nota si trova; una nota letta in mezzo al corpo non spezza il corpo; una frase non passa
  mai dal corpo a una nota né da una nota all'altra.
- **Che cosa è uguale.** Maiuscole e minuscole; lettere accentate e non accentate; apostrofi e virgolette tipografiche e
  diritte; trattini e lineette; ogni genere di spazio. Opzione **«Parola intera»** (spenta di partenza): la parola non
  deve stare dentro una parola più lunga; apostrofo, trattino e parentesi sono confini («obbligazione» intera si trova in
  «l'obbligazione»). Dal giro «ricerca nella libreria» (2026-10-20) anche il **richiamo di nota attaccato** è un confine:
  «obbligazione» intera si trova in «obbligazione12», dove 12 è il richiamo. Vale solo dove la lettura sa che c'è un
  richiamo, cioè nel blocco a cui il salto fra nota e richiamo (§ 7.12) lega la nota 12. Le cifre sono al più tre, senza zero
  in testa. Se nello stesso blocco quelle cifre compaiono attaccate due volte, non c'è confine (nel dubbio non si tocca). Un
  pezzo di parola resta un pezzo: «obbligazion» intera non si trova. Il richiamo diventa una parola a sé: «12» intera trova
  anche il richiamo 12 attaccato alla parola (scelta voluta: è il numero scritto nel testo).
- **La schermata «Cerca nel libro».** Si apre col pulsante «Cerca nel libro» nella barra della lettura, da ogni Layout,
  o con **Comando F**. È a schermo intero, anche sull'iPad (attorno a un foglio il testo del libro resterebbe visibile e
  fuori da VoiceOver). Ordine di lettura (principio del § 12.1): il titolo, «Annulla», il campo, «Parola intera», i
  comandi della ricerca in corso («Torna dove leggevi», «Chiudi la ricerca»), la frase del conteggio, i risultati. Dopo
  «Cerca» (A capo) VoiceOver dice subito il conteggio («12 risultati per «x».»); lo swipe dopo è il primo risultato.
  Ogni risultato dice un breve contesto preso dal testo, se sta in una nota («nella nota 12»), la sezione o il titolo in
  cui sta («nel titolo» se è il titolo stesso) e la pagina del file originale (se l'opzione delle pagine è attiva; gli
  atti AKN non hanno pagine). Scelto un risultato, la schermata si chiude e la lettura va lì, **in Lettura Continua**
  (anche da Dottrina Inline e da Consultazione Rapida), con il fuoco di VoiceOver sull'elemento che contiene il
  risultato. **Zero risultati** si dicono in prosa, con un suggerimento (togliere «Parola intera», usare meno parole o
  una parte della parola).
- **Nella lettura, dopo una ricerca.** Il rotore **«Risultati della ricerca»** e i tasti **Comando G** (successivo) e
  **Maiuscole Comando G** (precedente) passano da un elemento con risultati al successivo, in ordine di lettura, senza
  tornare alla schermata; per chi guarda o usa i comandi a sfioramento ci sono le due frecce in barra («Risultato
  precedente», «Risultato successivo»). L'elemento dice, dopo il suo testo, quali risultati porta («risultato 4 di 12»); a
  vista i risultati sono evidenziati a colori invertiti (stesso contrasto della palette, mai solo una tinta). Oltre l'ultimo
  e prima del primo la lettura non si muove e i tasti lo dicono; con più di 50.000 risultati (l'elenco ne mostra i primi
  50.000, il conteggio resta esatto) dopo l'ultima fermata lo dicono e suggeriscono di restringere la ricerca. Il rotore c'è
  in Lettura Continua; i tasti e le frecce, da un altro Layout, vi portano. **Nessun vicolo cieco, nessuna posizione
  persa**: «Annulla» (o Esc, o lo scrub) lascia la lettura dov'era, col fuoco sull'elemento di prima (in Consultazione
  Rapida sulla riga di prima); la schermata si riapre sull'ultima ricerca e riceve subito i tasti (Esc, Comando F);
  «Torna dove leggevi» c'è dopo un salto a un risultato e riporta in Lettura Continua al punto in cui si leggeva prima del
  PRIMO salto di quella ricerca (una ricerca diversa, con altre parole o l'altra «Parola intera», riparte da dove si legge
  al suo primo salto); «Chiudi la ricerca» toglie rotore, frecce ed evidenze. La ricerca vive finché il libro è aperto.
  Nello split vale per la metà che comanda.
- **Memoria.** Il testo da cercare si prepara alla prima ricerca dai segmenti che la lettura tiene già in memoria (nessun
  indice su disco, nessun costo all'importazione, nulla da riallineare dopo una rielaborazione) e resta finché il libro è
  aperto; misure del giro in `~/Developer/scabopdf-gen-lab/referto/REFERTO_RICERCA.md` § 5.
- **Dove sta il codice.** La logica (testo, uguaglianze, risultati, frasi) in ScaboCore, `BookSearch.swift`, solo
  Foundation: la riuserà la lettura sul Mac. La presentazione nell'app (`BookSearchViewController.swift`, rotore e tasti nel
  lettore).
- **Esc in tutte le finestre (giro «ricerca nella libreria», 2026-10-20).** In ogni finestra dell'app aperta sopra il
  lettore o sopra la Home che ha un pulsante «Annulla» o «Chiudi», Esc fa la stessa cosa di quel pulsante. Mai fa qualcosa
  di nascosto sotto la finestra, cioè né il lettore né una finestra più sotto. Lo stesso vale per lo scrub di VoiceOver,
  quando nessun elemento lo prende prima. Le finestre coperte: Segnalibri, nuovo segnalibro, sottolineatura, Cerca nel
  libro, Referto, Aggiungi un file, scelta del contenitore (al primo livello), elaborazione, libro già presente, Lettura
  migliore e la sua conferma, letture arrivate dal Mac (offerta, libro assente, quale copia, lettura non usabile). Gli
  avvisi di sistema con «Annulla» gestiscono Esc da sé. Le finestre senza «Annulla» né «Chiudi» non hanno Esc: gli esiti
  con «Decidi più tardi» e l'attesa della ricezione. Come si realizza: la finestra della scena (`EscapeKey.swift`) passa Esc
  alla finestra più in alto.

---

## 14. Cornice legale e di responsabilità

### 14.1 Privacy e dati raccolti

Le applicazioni del maintainer non raccolgono dati degli utenti. ScaboPDF condivide questa caratteristica e non ha un'infrastruttura di raccolta dati di alcun tipo. L'informativa privacy dell'app sarà ospitata sul repository pubblico GitHub del maintainer, che funge da link canonico per le policy delle sue applicazioni.

### 14.2 Eccezione per disabilità sensoriali — articolo 71-bis L. 633/1941

La funzione di scarico delle risorse visive complesse (sezione 7.9) rientra nell'eccezione al diritto d'autore per disabilità sensoriali prevista dall'articolo 71-bis della Legge sul Diritto d'Autore italiana. L'utente che estrae un riquadro di una tabella, una pagina di flowchart, uno schema sinottico, da un manuale legittimamente acquistato, per ottenerne una descrizione testuale fruibile in audio attraverso un servizio multimodale, agisce nei termini consentiti e attesi dall'eccezione, in quanto:

- la cecità totale è una disabilità sensoriale che impedisce la fruizione delle risorse visive nella loro forma originale;
- l'uso è personale, finalizzato esclusivamente a superare la disabilità;
- l'estrazione è proporzionata (un singolo riquadro alla volta, non l'opera intera).

### 14.3 Responsabilità d'uso

ScaboPDF mette a disposizione strumenti di accessibilità neutri. Eventuali usi distorti delle funzioni (estrazione massiva, condivisione non personale, eccetera) sono responsabilità dell'utente individuale e non del fornitore della funzionalità. Una clausola standard di responsabilità d'uso è inclusa nei termini di servizio dell'app.

### 14.4 Servizi terzi raggiunti tramite condivisione iOS

Quando l'utente esporta una risorsa visiva tramite il foglio condivisione standard di iOS verso servizi multimodali (chatbot, assistenti di accessibilità, eccetera), il dato esportato è governato dai termini e dalle policy di quei servizi, indipendenti da ScaboPDF. ScaboPDF non vede, non conserva, non trasmette autonomamente quel dato.

Una best practice raccomandabile (ma non obbligatoria, e non veicolata da avvisi runtime nell'app per non appesantire l'uso) è preferire servizi multimodali che dichiarano esplicitamente di non usare i dati degli utenti per addestramento dei modelli. Questa raccomandazione può essere accennata nei termini di servizio o nell'informativa.

### 14.5 Nessun avviso runtime nell'app

ScaboPDF non interrompe il flusso d'uso con avvisi legali a runtime. Le clausole di responsabilità, l'informativa privacy, le note sui servizi terzi vivono nei documenti legali linkati dal repository GitHub del maintainer. L'utente li consulta una volta all'installazione e non viene importunato nell'uso quotidiano.

---

## 15. Punti aperti e prossimi passi

### 15.1 Stato dei Layout

Tutti e tre i Layout previsti dall'architettura finale dell'app sono definiti nelle loro strutture portanti:

- **Lettura Continua** (sezione 7): chiuso.
- **Consultazione Rapida** (sezione 8): chiuso.
- **Dottrina Inline** (sezione 10): chiuso.

Il **Layout Apparato Critico** è stato scartato come strutturalmente ridondante (sezione 9). Un **Layout Audiolibro** è documentato come possibile estensione futura post-pubblicazione (sezione 9.3).

Restano per ciascun Layout alcuni dettagli di rifinitura minori, raccolti in sezione 15.3.

### 15.2 Aree di lavoro Layer 2 ancora da affrontare

Dall'Handout della sessione fulcro corrente, sezione 12.2, sono state affrontate e chiuse in lavoro di prodotto la **meccanica dello split screen** (sezione 11) e il **workflow di caricamento e organizzazione dei documenti** (sezione 12: Libreria, importazione, modello dei dati, gestione errori). Con queste, il grosso del lavoro di prodotto realizzabile proficuamente in chat fulcro — senza Code e senza accesso al repository — è completato.

Restano da affrontare le aree a prevalente natura **tecnica**, che si definiscono meglio con Code operativo che conosce il repository reale:

- **Mapping JSON 0.7.0 → rendering Layout**: tabella di dettaglio per ogni categoria semantica del Layer 1, quale Layout la include, in quale ordine, con quale segnale acustico, con quale annuncio VoiceOver. È in gran parte lavoro tecnico: i principi di prodotto sono già definiti nelle sezioni sui Layout, il dettaglio cella per cella richiede di incrociare lo schema 0.7.0 reale.

- **Edge case iPhone vs iPad**: schermo piccolo vs grande, gesti, densità informativa, Apple Pencil, tastiera Bluetooth. Già parzialmente toccati (lo split screen è funzione solo iPad, sezione 11.1).

- **Modulo Swift VoiceOver**: specifica dell'integrazione tecnica con `UIAccessibilityReadingContent`, mapping fra `Node` del JSON e accessibility element del modulo, gestione gerarchia, annuncio di transizioni. È anche la sede naturale per consolidare la tassonomia complessiva dei segnali acustici (sezione 15.3).

**Questioni esplicitamente rinviate alla fase Code (alcune alla fase Code su Mac):**

- **Filtri del tab Ricerca e meccanica della ricerca a contenuto pieno** (sezione 13.2): rinviati a Code operativo. *[La ricerca nel testo c'è dalla build 61; restano i filtri.]*
- **Dettaglio della sincronizzazione iCloud** — cosa esattamente viene sincronizzato oltre ai file (segnalibri, sottolineature, workspace, impostazioni) e l'intera meccanica tecnica (sezione 12.12): rinviati alla fase **Code su Mac**, perché iCloud tocca configurazioni di sistema Apple che vanno impostate e verificate direttamente sull'ambiente di sviluppo.
- **Modalità tecniche di importazione** (file picker, share extension, cloud) e loro varianti per le due piattaforme PDF e XML/EPUB (sezione 12.8): rinviate a Code.
- **Repertorio concreto degli interventi di correzione assistita** e **definizione operativa della soglia di fallibilità** dell'elaborazione (sezione 12.11): rinviati a Code, che conosce lo schema 0.7.0 e il sistema di warning del Layer 1.
- **Dove gira la pipeline Layer 1** (server-side, on-device, ibrido): decisione architetturale grossa con impatti su UX, costi e deployment, rinviata a Code. *[Chiusa: la catena gira sul dispositivo (ScaboChain).]*

### 15.3 Dettagli aperti dentro Layout già definiti

**Layout Lettura Continua:**

- Formulazione esatta dell'annuncio per le note lunghe (parole esatte, segnale acustico associato): definite in sezione 7.13 la regola generale; eventuali rifiniture lessicali si decideranno all'uso reale.
- Soglia di 200 caratteri per il memory refresh: calibratura attuale, da rivedere all'uso se necessario.
- Set iniziale delle azioni personalizzate: ragionevole all'uso ma può essere esteso o ridotto.

**Layout Consultazione Rapida:**

- Geometria visiva precisa della barra strumenti del Layout: lasciata a Code.
- Comportamento granulare in casi di documenti con strutture molto particolari (per esempio gerarchie superficiali con un solo livello, o gerarchie profondissime): la regola generale è uniforme, ma all'uso potranno emergere dettagli.

**Sistema dei segnalibri e dei tag:**

- Layout visivo della finestra Segnalibri (grandezza, posizione laterale, eccetera): lasciato a Code.
- Caratteri ammessi nei nomi dei tag personali e nei nomi dei segnalibri: probabilmente nessuna restrizione speciale, ma in fase implementativa Code potrà definire eventuali normalizzazioni.

**Sistema delle sottolineature:**

- Resa visiva delle sottolineature per gli utenti vedenti: lasciata a Code.
- Comportamento esatto della finestra di selezione in due fasi (geometria, animazioni): lasciato a Code.

**Layout Dottrina Inline:**

- Produzione concreta dei sei segnali acustici di incisività crescente per i sei regimi di lunghezza (MICRO, SHORT, MEDIUM, LONG, VERY_LONG, MEGA): il maintainer del progetto ha confermato di poterli produrre direttamente; la consegna concreta dei file audio e la loro integrazione sono attività di sessione futura. *[I segnali d'inizio ci sono; mancano quelli di fine nota.]*
- Calibratura esatta del rapido refresh testuale per note plurime nella stessa frase (3-4 parole): la regola è definita, le rifiniture lessicali specifiche per casi limite (per esempio richiami a inizio frase, richiami a parole molto brevi come articoli o congiunzioni) potranno emergere all'uso reale.

**Tassonomia complessiva dei segnali acustici dell'app:**

L'app prevederà numerosi segnali acustici distintivi, prodotti dal maintainer del progetto. Vanno consolidati in una tassonomia unitaria al momento opportuno (probabilmente quando si affronterà il modulo Swift VoiceOver). I segnali noti finora sono:

- segnale di transizione strutturale (unico per tutti i livelli, sezione 7.13);
- segnale di apertura e chiusura per le sottolineature (sezione 6.1);
- segnale di apertura distintivo per scheda operativa (sezione 7.8);
- sei segnali di apertura e sei di chiusura di crescente incisività per i sei regimi di lunghezza delle note (sezione 10.4), validi sia per Dottrina Inline sia per Lettura Continua;
- segnale standard di sistema iOS "fine raggiunta" alla fine assoluta del documento (sezione 7.14).

### 15.4 Decisioni di principio già scolpite e inderogabili

Riepilogo dei principi che non vanno rivisitati:

- Accessibilità VoiceOver come architettura, non add-on (sezione 2.1)
- Principio bi-modale di compatibilità (sezione 2.1)
- Principio inderogabile dello swipe orizzontale non ostacolato nel container del testo (sezione 2.2)
- Containers di accessibilità separati e chiusi (sezione 2.3)
- Gesti standard di VoiceOver mai ridefiniti (sezione 2.4)
- Persistenza dello stato come regola generale (sezione 2.5)
- Principio di riapertura nello stato di chiusura (sezione 2.5) — importante e orientativo, non inderogabile in senso assoluto
- Disciplina additiva sullo schema JSON (sezione 2.6)
- Architettura finale a tre Layout (sezione 9.2)
- Split screen come funzione solo iPad con i suoi regimi di parallelizzazione (sezione 11)
- Modello dei dati con archivio e collocazioni distinte, file unico con dati personali unici (sezione 12.6)
- Eliminazione definitiva di un file solo dal tab Ricerca; eliminare contenitori non distrugge i file (sezione 12.7)
- Assenza della funzione Condividi del documento, per ragioni di copyright (sezione 12.5)
- Comunicazione chiara e in prosa di errori e problemi, mai il solo "errore" (sezione 12.10)
- Criterio di fallibilità basato sul divario di contenuto fra file originale e documento visualizzabile (sezione 12.11)
- Long-termismo strutturale come orientamento (Handout v3.3, sezione 12.4)

---

## 16. Riferimenti

- `SPECS.md` — specifiche di prodotto generali, palette, tipografia, principio fondamentale di accessibilità totale. **Nota:** la nomenclatura "quattro regimi acustici A/B/C/D" originariamente presente in SPECS.md sezione 4.5 è ormai **superata** dalla classificazione a sei livelli di lunghezza delle note (MICRO, SHORT, MEDIUM, LONG, VERY_LONG, MEGA) consolidata in queste decisioni di prodotto. Il documento SPECS.md andrà aggiornato di conseguenza in sessione Code futura, per evitare incoerenze fra documenti canonici.
- `ARCHITECTURE.md` — architettura tecnica del progetto, Layer 1 e Layer 2.
- `CARRYOVER.md` — stato delle sessioni passate, debt residui, cronologia.
- `CLAUDE.md` — pattern strutturali consolidati del Layer 1 (rilevante per capire cosa il Layer 1 produce).
- Handout della chat fulcro corrente — guida operativa per la sessione di prodotto Layer 2.
- Documenti di analisi del corpus: `ANALYSIS_GIUFFRE_CODICI.md`, `ANALYSIS_MANUALI_OVERVIEW.md`, e i sei file singoli sui manuali, oltre ai file DeJure ed EdD.

