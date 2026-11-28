# Frasi per la trasmissione

> Aperto il 28 novembre 2026 (giro «chiusura, misure e correttore»), per lo speciale radiofonico sugli OCR. È **l'elenco unico** delle frasi
> da dire in onda, OCR ed embedding insieme, sull'app di oggi: **build 68 dell'iPad e build 5 del Mac** (commit `5ef516d`). Sostituisce, per la
> radio, gli elenchi sparsi nei report (`docs/BANCO_OCR.md` § 23.7, § 40, § 47, § 48; `docs/BANCO_EMBEDDING.md` § 8); i numeri restano lì, con il
> metodo. La storia dei numeri per versione sta in `docs/STORICO_MISURE.md`.
>
> **Come si legge una voce.** Ogni frase ha un titolo breve, poi: **Frase** (da dire così, senza sigle né metri tecnici); **Numero** (con
> l'intervallo, e fra parentesi il metro tecnico e il materiale); **Prova** (campo = misurato nel giro indicato; fonte = un documento, col
> paragrafo e la data; dedotto; non verificato); **Esito** rispetto all'ultima versione della frase (confermata, corretta, nuova, smentita,
> ritirata); dove serve, **Storia** del numero dal registro; **Rif.**, il paragrafo. Le frasi «smentita» e «ritirata» restano nell'elenco
> perché non si dicano più. **Da aggiornare** vuol dire che il numero arriva dalle misure di questo stesso giro (parti 3 e 4); la voce
> viene riscritta quando arrivano.
>
> **Parole che tornano.** *Il banco*: 185 pagine di 52 documenti, rifatte come scansioni pulite (300 punti per pollice) e rovinate (200, con
> rumore). *Il livello B con l'estensione*: 485 pagine nuove, scelte fra le 23.566 del corpus. *Pesato sul corpus*: ogni tipo di pagina pesa
> quanto pesa nel corpus intero (un quarto sono pagine dei due codici). *Le scansioni vere*: 75 pagine di bandi di concorso pubblici, fotocopie
> e moduli, 32 ruotate; il testo si misura sulle 14 con la verità. *Parole perse*: parole della pagina che chi ascolta non sente.
> *La via di Apple*, *la via GLM*: la lettura delle scansioni dell'app del Mac col lettore di Apple (Vision) o con GLM-OCR scaricato.
> Nessuna frase riporta testo dei volumi: si descrivono pagine e domande per le loro caratteristiche.

## 1. Restare nativi

### 1.1 GLM compresso legge come a piena precisione
- **Frase**: «Il modello GLM-OCR, compresso per stare nell'app, legge come la sua versione a piena precisione: la differenza è di due centesimi di punto.»
- **Numero**: +0,02 punti di parole perse [−0,02; +0,09] sulle 293 pagine nuove del livello B; +0,02 [−0,01; +0,05] pesato sul corpus (metro per pagina, scansione pulita).
- **Prova**: fonte (BANCO_OCR § 40, frase 5, tabella T27; 20 novembre). Riguarda il modello, che dalla build 2 non è cambiato: non rifatta (dedotto invariato).
- **Esito**: confermata (pari).
- **Storia**: nel giro 2, alla cieca su 6 pagine, le stesse parole (§ 22).
- **Rif.**: BANCO_OCR § 40 frase 5, § 22.

### 1.2 Il lettore migliore non entra nello store
- **Frase**: «Il miglior lettore di testo che abbiamo provato, Surya, non può entrare nell'App Store per la licenza dei suoi pesi: perde quattro parole ogni mille.»
- **Numero**: 0,40 parole perse su cento [0,31; 0,51] pesato sul corpus (livello B con l'estensione, metro per pagina); 0,3 sulle 463 pagine nuove con la verità.
- **Prova**: fonte (BANCO_OCR § 40 frase 8, § 35.1; § 47, frase 19; 20 e 25 novembre).
- **Esito**: confermata.
- **Storia**: sul banco del giro 2 era 0,30 (T12); sul corpus 0,40.
- **Rif.**: BANCO_OCR § 35.1, § 40 frase 8.

### 1.3 Un lettore libero che gira nel motore dell'app
- **Frase**: «Xiaomi-OCR-0 ha una licenza libera e gira nel motore dell'app: sul banco perde poco più di una parola su cento, meno di GLM e del lettore di Apple.»
- **Numero**: 1,13 contro 1,33 (GLM) e 1,57 (Apple) parole perse su cento (banco, scansione pulita, metro per documento). Xiaomi solo in laboratorio: nell'app è una voce provvisoria, non offerta.
- **Prova**: fonte (BANCO_OCR § 48; 28 novembre; GLM e Apple sul codice `5ef516d`, Xiaomi su `d07eb23`, identico sulla pulita).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48.

### 1.4 Pagine pulite e scansioni vere: il lettore di Apple e i modelli
- **Frase**: «Sulle pagine scansionate pulite il lettore di Apple dentro l'app perde meno di due parole su cento, come i modelli da scaricare; sulle scansioni vere, fotocopie e moduli, ne perde più di cinque, i modelli meno di tre.»
- **Numero**: pesato sul corpus (metro per pagina, pulita): via di Apple 1,84 [1,43; 2,37], via GLM 3,07 [2,43; 3,87]; scansioni vere: Apple 5,29, GLM 2,80, Xiaomi 2,29 (laboratorio).
- **Prova**: fonte (BANCO_OCR § 48); la stima pesata della build 5 è campo del doppio controllo del registro (STORICO_MISURE § 10).
- **Esito**: nuova. **Da aggiornare** (parte 3: quale lettore per quale tipo di documento, con gli intervalli).
- **Rif.**: BANCO_OCR § 48.

### 1.5 Il costo vero era la catena, e la build 5 lo toglie quasi tutto
- **Frase**: «Il costo di restare con gli strumenti di Apple non stava nel lettore, ma nella catena che mette in ordine la pagina: sui codici a due colonne chiamava "glosse a margine" le righe della seconda colonna e non le leggeva. Dalla build 5 del Mac le legge: pesate sul corpus, le parole perse scendono da sette su cento a meno di due.»
- **Numero**: via di Apple 7,08 → 1,84 (differenza −5,2 punti [−7,0; −3,6]); via GLM 8,14 → 3,07 (−5,1 [−6,8; −3,4]) (pesato sul corpus, metro per pagina, scansione pulita).
- **Prova**: fonte (BANCO_OCR § 48, sul codice `fdbf30e`); per la build 5 campo del doppio controllo del registro (identica al centesimo).
- **Esito**: nuova; supera la frase 3 del § 40, che misurava il difetto (glosse fittizie: 5,3 punti [3,7; 7,1] sul corpus).
- **Storia** (serie omogenea, STORICO_MISURE § 2): via di Apple 7,08 con la fotografia e con le build 3 e 4, 1,84 con la build 5; via GLM 6,74, poi 8,14 (la guardia stretta tolta), poi 3,07. Il § 35.1 dava 7,13 col metodo di allora.
- **Rif.**: BANCO_OCR § 35.1, § 48; STORICO_MISURE § 2.

### 1.6 Quanto pesava la catena prima
- **Frase**: «Fino alla build 4 la catena faceva più di tre quarti della perdita: il lettore di Apple perdeva meno di due parole su cento, all'orecchio ne mancavano più di sette.»
- **Numero**: lettore 1,7, all'orecchio 7,6, quota della catena 77 per cento (attribuzione esatta, pesata sul corpus col livello B e l'estensione; codice della build 2).
- **Prova**: fonte (BANCO_OCR § 35.1, § 40 frase 1; 20 novembre).
- **Esito**: corretta come storia: al presente non vale più. **Da aggiornare** (parte 3: la quota della catena sul codice di oggi).
- **Rif.**: BANCO_OCR § 35.1, § 40 frase 1.

### 1.7 Il riquadro spostato
- **Frase**: «Un difetto nel disegnare le pagine col riquadro di ritaglio spostato costava al modello d'impaginazione dell'app quasi tutti i titoli dei quattro volumi che ce l'hanno: ne trovava 17 su 1.086. Corretto nel modulo comune di iPad e Mac, ne trova 837.»
- **Numero**: 17 → 837 titoli trovati su 1.086 (struttura del modulo d'impaginazione contro la lettura dell'iPad del libro intero, quattro volumi).
- **Prova**: fonte (BANCO_OCR § 30 per il prima; § 44 per il dopo, volume per volume: 292, 167, 217 e 161, sommati qui; la correzione è entrata con la build 67 dell'iPad e 4 del Mac, § 45).
- **Esito**: corretta (il § 40 diceva solo il difetto: 17 contro 843 con la resa di docling).
- **Rif.**: BANCO_OCR § 30, § 44, § 45.

## 2. Che cosa arriva all'orecchio

### 2.1 I titoli raggiungibili con VoiceOver
- **Frase**: «Sulle scansioni, degli 80 titoli veri del banco, con la navigazione per titoli di VoiceOver se ne raggiungono una trentina; e se ne sentono un centinaio che titoli non sono.»
- **Numero**: titoli trovati su 80: via di Apple 31 (101 in più), via GLM 28 (108 in più) (banco, pulita).
- **Prova**: fonte (BANCO_OCR § 44.2, § 48; build 3, 4 e 5 identiche).
- **Esito**: corretta (la frase 20 del § 23.7 diceva 31; con GLM sulle regioni del modello d'impaginazione, al banco, sarebbero 47).
- **Storia**: via GLM 31 con la guardia stretta (build 2), 28 senza (dalla build 3).
- **Rif.**: BANCO_OCR § 23.7 frase 20, § 44.2, § 48.

### 2.2 Le note legate al loro richiamo
- **Frase**: «Delle 267 note del banco, la lettura delle scansioni ne trova circa duecento; ma solo fra 35 e 69 sono legate al numero che le chiama nel testo, cioè quelle a cui si salta.»
- **Numero**: note trovate / agganciate al richiamo: via di Apple 186 / 35, via GLM 205 / 65, Xiaomi 203 / 69 (laboratorio) (banco, pulita).
- **Prova**: fonte (BANCO_OCR § 44.2, § 48).
- **Esito**: corretta (frase 21 del § 23.7: 35 su 267).
- **Storia**: via GLM 186 / 35 con la build 2, 205 / 65 dalla build 3; via di Apple invariata.
- **Rif.**: BANCO_OCR § 44.2, § 48; STORICO_MISURE § 4.

### 2.3 Il rumore che si sente
- **Frase**: «Ogni mille parole lette da una scansione, la via di Apple fa sentire circa due segni che sulla pagina non ci sono, GLM uno e mezzo, Xiaomi mezzo.»
- **Numero**: rumore udibile per mille parole: Apple 2,17, GLM 1,48, Xiaomi 0,59 (banco, pulita; classi R1-R4, segni detti da VoiceOver che la pagina non ha).
- **Prova**: fonte (BANCO_OCR § 44.2, § 48).
- **Esito**: nuova.
- **Storia**: GLM 2,55 per mille con la build 2, 1,48 dalla build 3 (filtro della notazione e protezione dalle righe ripetute); Xiaomi 2,40 senza la protezione dai blocchi ripetuti, 0,59 con.
- **Rif.**: BANCO_OCR § 44.2, § 48; STORICO_MISURE § 3.

### 2.4 Il segno di paragrafo
- **Frase**: «Il lettore di Apple legge il segno di paragrafo come un dollaro, e VoiceOver lì tace. Dalla build 3 del Mac l'app rimette il segno quando il dollaro sta staccato dal numero o è doppio.»
- **Numero**: «§» letti su 24 veri: 19 → 21 (via di Apple, banco); sul livello B 96 → 358 su 418, nessuno in più; prima della correzione quattro volte su cinque.
- **Prova**: fonte (BANCO_OCR § 32, § 44.2, § 44.3).
- **Esito**: corretta (la frase nuova del § 40 diceva solo il difetto).
- **Rif.**: BANCO_OCR § 32, § 44.2-44.3.

### 2.5 L'asterisco al posto del numero di nota
- **Frase**: «Quando non capisce il numero di una nota, la lettura delle scansioni comincia la nota con un asterisco, e VoiceOver dice "asterisco".»
- **Numero**: nessun numero nuovo; la correzione provata nella build 3 è stata ritirata (4 numeri messi, 4 sbagliati, e le note si fondevano).
- **Prova**: fonte (BANCO_OCR § 32, § 44).
- **Esito**: confermata (il difetto c'è ancora).
- **Rif.**: BANCO_OCR § 32, § 44; LAYER2 § 12.16, esito della decisione 23.

### 2.6 I dollari di GLM: non si sentono
- **Frase (da non dire)**: «Il lettore di schermo pronuncerebbe i dollari che GLM scrive.»
- **Numero**: le tabelle di punteggiatura di VoiceOver: il dollaro tace ai livelli «Nessuno» e «Alcuni», si sente solo a «Tutti».
- **Prova**: fonte (BANCO_OCR § 32, § 40 frase 24).
- **Esito**: smentita.
- **Rif.**: BANCO_OCR § 40 frase 24.

### 2.7 Il metro dei blocchi: che cosa si sente male
- **Frase**: «Per chi ascolta non contano solo le parole: conta che una nota arrivi col suo numero e che un pezzo di frase non sia detto come un titolo. Contati così, sul banco, la via di Apple ha 810 pezzi detti male, GLM 730, Xiaomi 801.»
- **Numero**: difetti del metro dei blocchi sul banco (pulita): Apple 810, GLM 730, Xiaomi 801; false note 86, 57, 112 (52 delle 112 di Xiaomi su due pagine d'indice).
- **Prova**: fonte (BANCO_OCR § 48).
- **Esito**: nuova. **Da aggiornare** (parte 3: vecchio contro nuovo col metro dei blocchi e un giudice alla cieca su un campione).
- **Rif.**: BANCO_OCR § 48.

### 2.8 Le tabelle annunciate, anche dove l'annuncio si impila
- **Frase**: «Quando una tabella continua da una pagina all'altra, a volte l'annuncio arriva una pagina prima, o due annunci arrivano di fila: è un difetto d'ascolto nuovo, su tabelle che prima non si annunciavano affatto.»
- **Numero**: contate dove l'annuncio si sente, 53, 47 e 49 tabelle su 69 (invece di 55, 51, 51); annunci impilati da 1, 1 e 3 punti a 7, 6 e 8 (Apple pulita, Apple degradata, GLM pulita; 13 estratti).
- **Prova**: fonte (BANCO_OCR § 48).
- **Esito**: nuova. Per la decisione 33 non conta come peggioramento (stava su ciò che prima non si sentiva), ed è elencato per un giro futuro.
- **Rif.**: BANCO_OCR § 48; LAYER2 § 12.16, decisione 33.

## 3. Le scansioni

### 3.1 Le scansioni vere sono quelle cambiate di più
- **Frase**: «Le scansioni vere sono quelle che il software ha cambiato di più: con GLM le parole perse sono scese da ventisette a meno di tre su cento con la build 3 del Mac; con il lettore di Apple da ventisette a venti con la build 3 e a cinque con la build 4.»
- **Numero**: via GLM 27,02 → 2,80 (build 2 → 3: le pagine ruotate corrette e la guardia stretta tolta, due cambiamenti insieme); via di Apple 27,25 → 20,20 (build 3, le pagine ruotate) → 5,29 (build 4, il sommario fittizio corretto); parole inventate con GLM 8 → 1 (75 pagine, testo sulle 14 con la verità, 7 delle quali ruotate).
- **Prova**: fonte (BANCO_OCR § 34, § 44.2, § 45.2); le inventate della build 2 sono campo del doppio controllo del registro (dati grezzi del giro globale).
- **Esito**: nuova (dal registro). Corretta dal doppio controllo prima della pubblicazione: la prima stesura diceva «da venti», il valore di uno stato del laboratorio mai caricato (la build 2 con la sola correzione delle ruotate).
- **Rif.**: BANCO_OCR § 34, § 44.2, § 45.2; STORICO_MISURE § 2 e § 10.

### 3.2 La seconda colonna dei codici, sulle scansioni
- **Frase**: «Dalla build 5 del Mac, sulle scansioni di un libro a due colonne la seconda colonna si legge: sul banco le parole perse con il lettore di Apple scendono da più di cinque a meno di due su cento.»
- **Numero**: via di Apple 5,58 → 1,57 (pulita) e 4,71 → 1,46 (degradata); via GLM 5,34 → 1,33 e 4,93 → 1,38 (banco, metro per documento); circa 2.000-2.500 parole vere in più per configurazione.
- **Prova**: fonte (BANCO_OCR § 48; codice `fdbf30e`, e il codice di main `5ef516d` identico nelle parole perse, campo del 28 novembre).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48.

### 3.3 Sulle scansioni vere la regola delle colonne non cambia nulla
- **Frase**: «Sulle scansioni vere, fotocopie e moduli, la correzione delle colonne non sposta nulla, perché lì non ci sono pagine a due colonne con il testo piccolo.»
- **Numero**: parole perse identiche prima e dopo: Apple 5,29, GLM 2,80 (75 pagine).
- **Prova**: fonte per i numeri (BANCO_OCR § 48); il perché è **da aggiornare** (parte 3: spiegazione per caratteristiche della pagina).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48.

### 3.4 Le pagine ruotate
- **Frase**: «Sul Mac una pagina ruotata si legge come diritta: fino alla build 2 se ne perdeva il terzo alto, e con esso quasi una parola su cinque; oggi circa una su cento.»
- **Numero**: 72 pagine ruotate, pulita, metro per pagina: via di Apple 18,06 (build 2) → 1,82 (correzione delle ruotate) → 1,03 (build 5); via GLM 17,77 → 1,47 → 2,75 (build 3, la guardia stretta tolta) → 1,94 (build 5); sulle sole pagine a 90 e 270 gradi la build 2 perdeva 26,18 e 25,91.
- **Prova**: fonte (BANCO_OCR § 34, § 44.2, § 48); i valori della build 2 sulle 72 pagine sono campo del doppio controllo del registro (`globale/misure/numeri_R.json`).
- **Esito**: corretta (la frase nuova del § 40 diceva 26 → 1,8, sulle sole pagine a 90 e 270 gradi).
- **Rif.**: BANCO_OCR § 34, § 40, § 48; STORICO_MISURE § 2.

### 3.5 La pagina di quiz
- **Frase**: «Una pagina di quiz ruotata perdeva 110 parole su 313, intestazione e prime domande comprese; corretta la rotazione, ne perde 6.»
- **Numero**: 110 → 6 parole perse su 313 (una pagina vera).
- **Prova**: fonte (BANCO_OCR § 34, § 40 frase 34).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 34.

### 3.6 La pagina di domande che la catena chiamava sommario
- **Frase**: «Una pagina intera di domande, più di cinquecento parole, la catena la chiamava sommario e non la leggeva; dalla build 4 del Mac la legge.»
- **Numero**: 541 parole; pagine intere non lette sulle scansioni vere con la via di Apple 2 → 0; nessuna delle 109 pagine-sommario vere del corpus cambia.
- **Prova**: fonte (BANCO_OCR § 34, § 45).
- **Esito**: corretta (il § 40 diceva solo il difetto).
- **Rif.**: BANCO_OCR § 34, § 45.

### 3.7 Le griglie delle risposte
- **Frase**: «Sulle griglie delle risposte dei quiz, con GLM la lettura dell'app ricompone tutte le coppie numero-risposta; prima della build 3 ne ricomponeva sette.»
- **Numero**: coppie numero-risposta su 85: via GLM 7 → 85 (build 3); via di Apple 5 (build 3; poi non rimisurate per coppia); i lettori al banco Surya, GLM e Xiaomi 85, docling 55.
- **Prova**: fonte (BANCO_OCR § 34, § 40 frase 35, § 44.2).
- **Esito**: corretta.
- **Rif.**: BANCO_OCR § 40 frase 35, § 44.2.

### 3.8 Le tabelle sulle scansioni
- **Frase**: «Sulle scansioni l'app annuncia ormai quasi quattro tabelle su cinque, quanto l'iPad sul PDF col testo; fino alla build 4 ne annunciava una su tre, perché scartava come note le righe che cominciano con un numero.»
- **Numero**: tabelle annunciate su 69 (13 estratti contigui): via di Apple 24 → 55 (pulita) e 16 → 51 (degradata), via GLM 22 → 51, Xiaomi 52 (laboratorio); l'iPad sul PDF col testo 58; nessuna in più sulle pagine con tabelle.
- **Prova**: fonte (BANCO_OCR § 47 frase 7 per il prima, § 48 per il dopo).
- **Esito**: corretta (frase 7: «17-18 su 19» del § 44, corretta nel § 47 in 24 su 69; ora 55).
- **Rif.**: BANCO_OCR § 47, § 48; STORICO_MISURE § 4.

### 3.9 Quante pagine vere sono ruotate
- **Frase**: «Fra le 75 pagine di concorsi pubblici scansionate, 32 sono ruotate; le pagine costruite dai PDF, mai.»
- **Numero**: 32 su 75 (21 delle 56 nuove).
- **Prova**: fonte (BANCO_OCR § 27, § 40 frase 32).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 27.

### 3.10 Xiaomi sulle scansioni rovinate
- **Frase**: «Anche sulle scansioni rovinate Xiaomi perde poco più di una parola su cento.»
- **Numero**: banco degradato 1,23 (GLM 1,38, Apple 1,46); livello B con l'estensione, degradata: **da aggiornare** (parte 3, corsa in coda dalle 22:02 del 28 novembre).
- **Prova**: fonte per il banco (BANCO_OCR § 48); campo per il livello B quando arriva.
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48.

## 4. I modelli a confronto

### 4.1 Surya perde meno parole di tutti
- **Frase**: «Fra i lettori provati, Surya perde meno parole di tutti in ogni situazione di pagina misurata.»
- **Numero**: primo in 16 situazioni su 16 con almeno 20 pagine sul livello B intero, in 18 su 18 con l'estensione (dove girano 7 lettori).
- **Prova**: fonte (BANCO_OCR § 40 frase 9, T30).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 40 frase 9.

### 4.2 Xiaomi sbaglia meno lettere di tutti: no
- **Frase (da non dire)**: «Xiaomi-OCR-0 sbaglia meno lettere di tutti nella maggior parte delle situazioni.»
- **Numero**: sul livello B intero il primo per lettere è Surya in 9 situazioni su 16, Xiaomi in 7.
- **Prova**: fonte (BANCO_OCR § 40 frase 10, T30).
- **Esito**: smentita.
- **Rif.**: BANCO_OCR § 40 frase 10.

### 4.3 Xiaomi contro GLM
- **Frase**: «Rispetto a GLM, Xiaomi sbaglia meno lettere e perde meno parole: scarti piccoli, ma sicuri.»
- **Numero**: lettere −0,03 punti [−0,04; −0,02], parole perse −0,40 [−1,06; −0,01] sulle pagine nuove e −0,94 [−1,71; −0,29] pesato sul corpus (lettori al banco); nella via dell'app: banco 1,13 contro 1,33, livello B con l'estensione 1,92 contro 2,52, scansioni vere 2,29 contro 2,80.
- **Prova**: fonte (BANCO_OCR § 40 frase 11, T27; § 48).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 40 frase 11, § 48.

### 4.4 Il difetto di Xiaomi sulle pagine d'indice
- **Frase**: «Xiaomi ha un difetto che lo tiene ancora fuori dall'app: sulle pagine d'indice legge come note molte righe brevi.»
- **Numero**: 112 false note contro 57 di GLM; 52 delle 112 su due pagine d'indice; sul resto del banco 60 contro 57.
- **Prova**: fonte (BANCO_OCR § 48).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48; LAYER2 § 12.16, decisioni 32 e 39.

### 4.5 Surya contro Xiaomi, alla cieca
- **Frase**: «Messi a confronto alla cieca, pagina per pagina, Surya vince cinque volte su sei contro Xiaomi: le parole sono quasi le stesse, ma Xiaomi scrive i numeri delle note come formule.»
- **Numero**: 5 su 6 (3 nette, 2 lievi); la pagina vinta da Xiaomi è un indice stampato.
- **Prova**: fonte (BANCO_OCR § 47, frase 25; 25 novembre).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 22, § 47.

### 4.6 MiniCPM sulle pagine dense
- **Frase**: «MiniCPM-OCR, nello stesso motore di GLM, salta blocchi interi delle pagine con molte note: perde tre volte più parole.»
- **Numero**: 8,1 contro 2,6 parole perse su cento (+5,5 punti [+3,7; +7,5]); pesato sul corpus 6,7 contro 3,0, cioè circa due volte; sulle pagine con molte note 26,0 contro 1,6.
- **Prova**: fonte (BANCO_OCR § 47, frase 12).
- **Esito**: corretta (prima «cinque volte»).
- **Storia**: «cinque volte» nel giro 2 (5,6 contro 1,1 sul banco).
- **Rif.**: BANCO_OCR § 47; STORICO_MISURE § 7.

### 4.7 Marker non è l'ultimo
- **Frase**: «Marker sembrava l'ultimo dei lettori; sulle pagine nuove è terzo: il suo difetto vero è che su un documento intero non ha dato nulla, in silenzio.»
- **Numero**: 2,3 parole perse su cento, terzo su sette (pesato 2,7 [2,5; 2,9]); un documento di 19 pagine senza uscita faceva l'81 per cento della sua perdita sul banco.
- **Prova**: fonte (BANCO_OCR § 47, frase 19).
- **Esito**: smentita (la frase 19: «ultimo in classifica»).
- **Rif.**: BANCO_OCR § 47.

### 4.8 Granite Docling
- **Frase**: «Granite Docling mette le pagine in buon ordine, ma storpia una parola ogni cinquantacinque.»
- **Numero**: 18 parole storpiate per mille sul campione semantico; 3,8 parole perse su cento sulle pagine nuove.
- **Prova**: fonte (BANCO_OCR § 40 frase 18).
- **Esito**: corretta (prima «una ogni quaranta»; l'ordine non è stato rifatto).
- **Rif.**: BANCO_OCR § 40 frase 18.

### 4.9 Il modello d'impaginazione migliore non rende dentro la catena
- **Frase**: «Il modello d'impaginazione più bravo sulla struttura, egret, dentro la lettura dell'app non rende di più di quello che c'è: con GLM trova anzi una decina di note in meno.»
- **Numero**: parole perse egret meno Heron fra −0,12 e +0,17 punti in otto configurazioni (ogni intervallo contiene lo zero); note trovate con GLM 205 → 195 (pulita), 210 → 201 (degradata); sul corpus egret non trova più titoli (−0,6 [−1,9; +0,5]) ma molte più note (+25).
- **Prova**: fonte (BANCO_OCR § 40 frase 15, § 47 frase 40).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 40, § 47.

### 4.10 Le glosse a margine
- **Frase**: «Un solo modello d'impaginazione riconosce le glosse a margine: PP-DocLayoutV3, quasi una su due; gli altri nessuna.»
- **Numero**: 5.517 su 11.757 sul corpus intero (47 per cento); tutti gli altri zero.
- **Prova**: fonte (BANCO_OCR § 40 frase 16, T28).
- **Esito**: corretta (nel giro 2: 11 su 11 su poche pagine).
- **Rif.**: BANCO_OCR § 40 frase 16.

### 4.11 Convertito per il Mac, lo stesso modello
- **Frase**: «Convertito per il motore neurale del Mac, il modello d'impaginazione egret dà le stesse regioni dell'originale 1.051 volte su 1.054, e lavora in un trentesimo di secondo a pagina.»
- **Numero**: 1.051 su 1.054; 32 millesimi di secondo a pagina; pesa 120 megabyte contro i 164 del modello dell'app.
- **Prova**: fonte (BANCO_OCR § 40 frase 17, § 47 frase 27, T29).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 40, § 47.

### 4.12 Banco contro corpus
- **Frase**: «Le classifiche dei lettori fatte su un banco di 185 pagine reggono su quasi cinquecento pagine nuove scelte dal corpus: cambiano solo tre classi del rumore, che dipendono da che cosa c'è sulla pagina.»
- **Numero**: concordanza delle classifiche (tau) 0,78-1,00 per le parole, 0,79 per il rumore in tutto.
- **Prova**: fonte (BANCO_OCR § 35, § 40).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 35.

### 4.13 Il giudice alla cieca e il metro
- **Frase**: «Quando un giudice alla cieca, guardando la pagina, non era d'accordo con i numeri del banco, aveva ragione lui: contava anche i blocchi, non solo le parole.»
- **Numero**: 24 fascicoli: accordo pieno 8, con i pari 19; riletti i disaccordi, ragione al giudice in tutti.
- **Prova**: fonte (BANCO_OCR § 36, § 40 frase 26).
- **Esito**: corretta.
- **Rif.**: BANCO_OCR § 36.

### 4.14 Lettori che sul Mac non si possono provare
- **Frase**: «Due lettori nuovi non si possono neppure provare su un Mac: uno chiede componenti che esistono solo per le schede NVIDIA, l'altro un tipo di attenzione che il convertitore ufficiale non conosce ancora.»
- **Numero**: Falcon-OCR (triton, solo NVIDIA); Unlimited-OCR-2 (attenzione non supportata dal convertitore).
- **Prova**: fonte (BANCO_OCR § 19, § 23.7 frasi 38-39).
- **Esito**: confermata (invariata dal giro 2).
- **Rif.**: BANCO_OCR § 19.

### 4.15 La taglia del modello di ricerca non decide da sola
- **Frase**: «Per cercare per significato, un modello più grande non trova per forza di più: Qwen3 da 600 milioni di parametri trova quanto un modello di un'altra famiglia grande meno della metà.»
- **Numero**: differenze fra −0,02 e +0,02 sulle famiglie di testo, intervalli che contengono lo zero; dentro la stessa famiglia il più grande trova di più (+0,08 [+0,03; +0,13]).
- **Prova**: fonte (BANCO_EMBEDDING § 2.2 bis, § 8 frase 2).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 8 frase 2.

### 4.16 Con le vie dell'app si trova quello che si trova al banco
- **Frase**: «Portati nell'app, sul motore neurale del Mac, i modelli di ricerca trovano quello che trovano al banco: la differenza sta entro due punti su mille.»
- **Numero**: sei modelli su sette entro −0,0009 e +0,0019 (62.401 unità, 2.141 domande); il settimo −5-6 punti su mille, intervallo che contiene lo zero.
- **Prova**: fonte (BANCO_EMBEDDING § 11.1, § 8 frase 6).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 11.1.

### 4.17 Un modello che corregge gli errori di lettura
- **Frase**: **da aggiornare** (parte 4 di questo giro: un modello locale usato come giudice, solo dove c'è un dubbio, porta verso zero gli errori senza inventarne?).
- **Rif.**: `docs/BANCO_CORRETTORE.md` (in scrittura).

## 5. I costi

### 5.1 Quanto tempo a pagina, e per un libro
- **Frase**: «A Mac fermo, il lettore di Apple legge una pagina scansionata in un terzo di secondo, Xiaomi in otto secondi, GLM in dodici: un libro di 300 pagine sono meno di due minuti, circa quaranta minuti, circa un'ora.»
- **Numero**: 0,36, 7,95 e 11,78 secondi a pagina (via dell'app, 41 pagine pulite di tre estratti, lettori dal vivo, codice `5ef516d`); 300 pagine: 1,8 minuti, 40 minuti, 59 minuti (dedotto dai tempi a pagina).
- **Prova**: fonte (BANCO_OCR § 48, in fondo; 28 novembre).
- **Esito**: corretta (la frase sui costi del § 40: un minuto e mezzo, un'ora, 37 minuti). **Da aggiornare** (parte 3: tempi ed energia sul codice di oggi con gli accumulatori, a pagina e per 300 pagine).
- **Storia**: nella T29 (300 pagine di fila di un volume denso, codice della fotografia) la mediana era 0,28 e 11,7 secondi, la media 0,31 e 11,79: altro materiale e altro metro, non un rallentamento (STORICO_MISURE § 10); il confronto omogeneo, sullo stesso libro, arriva dalla parte 3.
- **Rif.**: BANCO_OCR § 37, § 48.

### 5.2 Quanta energia
- **Frase**: «Leggere un libro di 300 pagine con GLM sul Mac costa circa 54 wattora sopra il consumo a riposo.»
- **Numero**: 650 joule a pagina, 54 wattora per 300 pagine (via GLM, codice della build 2, telemetria di prima della correzione del § 47).
- **Prova**: fonte (BANCO_OCR § 37, T29).
- **Esito**: **da aggiornare** (parte 3: rifatta sul codice di oggi con gli accumulatori; il § 47 ha mostrato che la telemetria letta ogni secondo si aggiorna una volta al minuto).
- **Rif.**: BANCO_OCR § 37, § 47.

### 5.3 Memoria
- **Frase**: «Per leggere una scansione, GLM e Xiaomi occupano poco meno di tre gigabyte di memoria; il lettore di Apple mezzo.»
- **Numero**: picco di memoria 2,7 GB (GLM), 2,2 (Xiaomi), 0,6 (Apple).
- **Prova**: fonte (BANCO_OCR § 48).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48.

### 5.4 Qualità contro tempo
- **Frase**: **da aggiornare** (parte 3: quanto recupera ogni secondo in più, per tipo di documento, sul codice di oggi). Al banco, fra i lettori del laboratorio: ogni secondo in più rispetto al lettore di Apple recupera 0,78 punti di parole perse con Surya e 0,15 con GLM a piena precisione.
- **Prova**: fonte (BANCO_OCR § 47, frase 30).
- **Esito**: corretta per Surya (prima 0,69), confermata per GLM.
- **Rif.**: BANCO_OCR § 47.

### 5.5 L'energia dei lettori del laboratorio
- **Frase**: «Al banco, sopra il consumo a riposo, Granite consuma circa 170 joule a pagina, Surya 210, GLM a piena precisione 500.»
- **Numero**: 167-168, 210-211, 493-496 joule a pagina (60 pagine, due passate entro l'1 per cento).
- **Prova**: fonte (BANCO_OCR § 47, frase 29).
- **Esito**: corretta (prima 131-143, 190-195, 330-372: la telemetria letta ferma).
- **Rif.**: BANCO_OCR § 47; STORICO_MISURE § 7.

### 5.6 Quanto pesa scaricare un lettore
- **Frase**: «Per leggere le scansioni con un modello sul Mac si scarica circa un gigabyte: un po' meno per Xiaomi, un po' di più per GLM.»
- **Numero**: Xiaomi 1,04 GB (conversione per il motore dell'app), GLM 1,43 GB.
- **Prova**: fonte (BANCO_OCR § 48; referto del giro del 28 novembre).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48.

### 5.7 L'indice per significato
- **Frase**: «L'indice per cercare per significato in un libro di 300 pagine pesa mezzo megabyte, e un modello piccolo lo costruisce sul Mac in pochi secondi.»
- **Numero**: 545-654 kB (640-768 dimensioni in int8, senza perdita misurabile); Granite 97M 3,3 secondi con llama.cpp, Harrier 270M 10 secondi col motore neurale; una domanda in 3 millesimi.
- **Prova**: fonte (BANCO_EMBEDDING § 2.7, § 3.4, § 8 frasi 7 e 13).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 8.

### 5.8 Il motore neurale consuma meno
- **Frase**: «Per costruire lo stesso indice il motore neurale del Mac consuma da una volta e mezza a quasi quattro volte meno della scheda grafica, anche quando è più lento.»
- **Numero**: circa 0,7 kJ per 300 pagine contro 1,3 e 1,6 per i modelli da 0,6 miliardi; parità solo per BGE-M3 contro PyTorch.
- **Prova**: fonte (BANCO_EMBEDDING § 11.5, § 8 frase 14).
- **Esito**: corretta (la seconda parte della frase di prima è smentita).
- **Rif.**: BANCO_EMBEDDING § 11.5.

### 5.9 Sull'iPad del 2020
- **Frase**: «Sull'iPad del 2020 indicizzare un libro di 300 pagine col motore neurale chiederebbe da un quarto di minuto a un minuto.»
- **Numero**: almeno 13-26 secondi con Granite 97M, da 18 secondi a un minuto coi modelli da 270-311 milioni di parametri.
- **Prova**: dedotto (BANCO_EMBEDDING § 3.5, § 8 frase 16).
- **Esito**: confermata (resta dedotta: nessun iPad collegato).
- **Rif.**: BANCO_EMBEDDING § 3.5.

## 6. La ricerca

### 6.1 Cercare un concetto con parole proprie, nella libreria
- **Frase**: «Fino alla build 67, chi cercava nella libreria un concetto con parole sue non trovava nessun libro; dalla build 68 trova il libro giusto otto volte su dieci, e lo trova al primo posto una volta su cinque.»
- **Numero**: domande a parole proprie (352): libro giusto trovato 0,00 → 0,81, al primo posto 0,00 → 0,22 [0,18; 0,27], fra i primi tre 0,50.
- **Prova**: fonte (BANCO_EMBEDDING § 2.1, § 12.5, § 13.2).
- **Esito**: corretta (la frase 1 del § 8: «352 su 352 senza nessun libro» vale per la build 67).
- **Rif.**: BANCO_EMBEDDING § 8 frase 1, § 12.5.

### 6.2 La libreria, tutte le domande
- **Frase**: «Su più di duemila domande, la ricerca nella libreria trova il libro giusto nove volte su dieci, contro due su dieci prima della build 68.»
- **Numero**: libro giusto trovato 0,23 → 0,91; al primo posto 0,15 → 0,355; fra i primi tre 0,20 → 0,63 (2.402 domande del banco).
- **Prova**: fonte (BANCO_EMBEDDING § 12.5, § 13.2).
- **Esito**: nuova.
- **Storia**: con «prima la frase esatta» al primo posto 0,393; dalla build 69 è il predefinito (decisione 34).
- **Rif.**: BANCO_EMBEDDING § 12.5, § 13.2; STORICO_MISURE § 5.

### 6.3 Dentro il libro
- **Frase**: «Dentro un libro, cercando una voce dell'indice, il passo giusto sta fra i primi dieci risultati quasi otto volte su dieci; prima della build 68 una volta su quattro.»
- **Numero**: voci d'indice (1.250): fra i primi dieci 0,26 → 0,78 (limite superiore, contato per segmenti; per righe 0,76-0,78); primo risultato 0,17 → 0,33; domande a parole proprie 0,00 → 0,40.
- **Prova**: fonte (BANCO_EMBEDDING § 12.1, § 13.1 con la cautela).
- **Esito**: nuova.
- **Rif.**: BANCO_EMBEDDING § 12.1, § 13.1.

### 6.4 L'articolo chiesto per numero
- **Frase**: «Chiesto un articolo con il nome del codice, la ricerca lo mette sempre al primo posto; senza il nome del codice, sei volte su dieci, e sempre fra i primi dieci.»
- **Numero**: articolo col codice 1,00; senza il codice 0,575 al primo posto e 1,00 fra i primi dieci (200 domande ciascuno); prima della build 68 0,00.
- **Prova**: fonte (BANCO_EMBEDDING § 12.1, § 13.1). Cautela: il salto usa la stessa regola con cui è fatta la verità (§ 11.4).
- **Esito**: nuova.
- **Rif.**: BANCO_EMBEDDING § 11.4, § 12.1, § 13.1.

### 6.5 Il significato contro le parole
- **Frase**: «Con le domande a parole proprie, i modelli di significato migliori trovano il passo giusto fra i primi dieci sei volte su dieci, la ricerca per parole quattro.»
- **Numero**: Harrier 0.6B 0,61 [0,55; 0,66], BGE-M3 0,60 [0,55; 0,65], parole 0,39 [0,34; 0,45] (al banco, nel libro).
- **Prova**: fonte (BANCO_EMBEDDING § 2.1, § 8 frase 3).
- **Esito**: confermata. L'app oggi cerca per parole pesate: 0,40 (§ 13.1).
- **Rif.**: BANCO_EMBEDDING § 8 frase 3.

### 6.6 Mescolare significato e parole
- **Frase**: «Mescolare il significato con le parole aiuta dove il modello cade, per esempio sugli articoli chiesti per numero; sulle domande a parole proprie invece il modello da solo trova di più.»
- **Numero**: articoli per numero da 43 a 69 su 100 (+0,27 [+0,20; +0,33]); parole proprie 0,53 contro 0,60 del modello da solo.
- **Prova**: fonte (BANCO_EMBEDDING § 4.1, § 8 frase 4).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 8 frase 4.

### 6.7 I modelli di significato e i numeri degli articoli
- **Frase**: «Chiesto un articolo per numero, sei modelli di significato su otto stanno sotto la semplice ricerca per parole.»
- **Numero**: Harrier 270M 7 su 100 [4; 10], Qwen3 2, parole 43 [36; 50]; eccezioni BGE-M3 59 e EmbeddingGemma 2 col titolo della sezione 51.
- **Prova**: fonte (BANCO_EMBEDDING § 2.1, § 11.2, § 8 frase 5).
- **Esito**: confermata (corretta il 25 novembre: «sei su otto», non «sette su otto»).
- **Rif.**: BANCO_EMBEDDING § 8 frase 5.

### 6.8 Le righe cortissime
- **Frase**: «Senza una regola, un modello di significato mette in cima una riga cortissima, un titolo o un rimando, in quattro domande su dieci; la regola dell'app, che fa contare la riga corta insieme al blocco che la segue, la toglie quasi sempre.»
- **Numero**: EmbeddingGemma 2 41 per cento senza il titolo, 17 col titolo; nella ricerca per parole dell'app un primo passo corto in 2 domande su 2.402, contro 257 senza la regola.
- **Prova**: fonte (BANCO_EMBEDDING § 11.3, § 12.3, § 8 frase 11).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 11.3, § 12.3.

### 6.9 La pagina dell'indice stampato
- **Frase**: «La ricerca per parole mette in cima la pagina dell'indice stampato in una domanda d'indice su quattro.»
- **Numero**: 24 per cento; i modelli di significato fra il 2 e l'11.
- **Prova**: fonte (BANCO_EMBEDDING § 2.3, § 8 frase 12).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 8 frase 12.

### 6.10 Le scansioni lette male e la ricerca
- **Frase**: «Finché la lettura di una scansione perde meno di una parola su sette, la ricerca quasi non se ne accorge; oltre, una domanda su dieci, o quasi una su quattro, non ritrova più la sua pagina.»
- **Numero**: soglia circa 15 per cento di parole perse; oltre, da 0,10 a quasi 0,25 delle domande a parole proprie fuori dai primi dieci (numeri indicativi, banco piccolo).
- **Prova**: fonte (BANCO_EMBEDDING § 5.2, § 8 frase 8).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 5.2.

### 6.11 Confrontare due letture non dice quale è sbagliata
- **Frase**: «Le due letture del Mac sbagliano per lo più sulle stesse pagine: confrontarle per significato non dice quale pagina è stata letta male.»
- **Numero**: delle pagine lette male da almeno una, due su tre lo sono da tutte e due; area 0,48-0,57, il caso.
- **Prova**: fonte (BANCO_EMBEDDING § 5.3, § 8 frase 9).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 5.3.

### 6.12 La verità è incompleta
- **Frase**: «Le risposte giuste costruite dagli indici e dalle citazioni sono precise ma incomplete: un giudice alla cieca ha trovato fuori dalla verità due blocchi giusti su tre.»
- **Numero**: 82 su 121 (60 domande); bocciati 2 dei 53 blocchi della verità.
- **Prova**: fonte (BANCO_EMBEDDING § 2.5, § 8 frase 10).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 2.5.

### 6.13 Cercare sull'immagine della pagina
- **Frase**: «Cercare sull'immagine della pagina, senza leggerla, con il modello che l'app potrebbe usare, trova la pagina giusta un terzo meno spesso che cercare sul testo letto.»
- **Numero**: 0,63 contro 0,96 fra le prime dieci (domande a parole proprie del banco); un modello solo da banco 0,94.
- **Prova**: fonte (BANCO_EMBEDDING § 5.5, § 8 frase 15).
- **Esito**: confermata.
- **Rif.**: BANCO_EMBEDDING § 5.5.

### 6.14 Quanto è veloce la ricerca
- **Frase**: «Sul Mac una ricerca nella libreria di 55 libri risponde in un quinto di secondo; sull'iPad del 2020 dovrebbe stare sotto il mezzo secondo nella metà dei casi.»
- **Numero**: Mac mediana 0,20 s, 90° percentile 0,85 s (campo del 26 novembre); iPad A14 almeno 0,44 s e 1,9 s (dedotto).
- **Prova**: fonte (BANCO_EMBEDDING § 12.5, § 13.3).
- **Esito**: nuova. **Da aggiornare** (parte 2: il conteggio di tutte le parole in una passata, decisione 37, con i tempi rimisurati).
- **Rif.**: BANCO_EMBEDDING § 12.5, § 13.3.

## 7. Le esperienze operative

### 7.1 L'alimentatore
- **Frase**: «Durante una notte di misure l'alimentatore del Mac è stato staccato tre volte: le corse si sono fermate da sole a metà batteria, e le misure d'energia hanno aspettato la corrente.»
- **Numero**: tre distacchi (19 novembre); guardie fra una corsa e l'altra e dentro le corse.
- **Prova**: fonte (BANCO_OCR § 41).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 41.

### 7.2 La telemetria che si aggiorna una volta al minuto
- **Frase**: «Le prime misure d'energia leggevano un valore che il Mac aggiorna una volta al minuto: leggevano un numero fermo. Rifatte con i contatori che si accumulano, i lettori consumano da una volta e tre a una volta e mezza di più.»
- **Numero**: Granite 131-143 → 167-168 J, Surya 190-195 → 210-211, GLM a piena precisione 330-372 → 493-496 J a pagina.
- **Prova**: fonte (BANCO_OCR § 47).
- **Esito**: nuova (dal registro).
- **Rif.**: BANCO_OCR § 47; STORICO_MISURE § 7.

### 7.3 Un apostrofo
- **Frase**: «Un apostrofo ha cambiato una classifica: il metro contava come errore l'apostrofo curvo contro quello diritto; corretto, gli errori di lettere del lettore di Apple sono scesi di un quarto.»
- **Numero**: 0,73 → 0,55 per cento di lettere sbagliate.
- **Prova**: fonte (BANCO_OCR § 10, § 23.7 frase 36).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 10.

### 7.4 Un documento perso in silenzio
- **Frase**: «Il difetto più grave di un lettore non sempre è leggere male: Marker, su un documento intero di diciannove pagine, non ha restituito nulla senza dire niente.»
- **Numero**: 19 pagine; l'81 per cento della sua perdita sul banco.
- **Prova**: fonte (BANCO_OCR § 47, frase 19).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 47.

### 7.5 Guardare documento per documento
- **Frase**: «I totali del corpus nascondevano che una differenza fra due modelli veniva tutta da quattro volumi su cinquantacinque, quelli con un difetto di resa.»
- **Numero**: 4 volumi col riquadro di ritaglio spostato (17 titoli su 1.086, poi 837 dopo la correzione).
- **Prova**: fonte (BANCO_OCR § 30, § 41, § 44).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 41.

### 7.6 Una lettura di Vision che non torna
- **Frase**: «In migliaia di pagine, una volta il lettore di Apple non ha mai risposto: il programma è rimasto un'ora e mezza ad aspettare. Nella build 6 del Mac ogni pagina ha un tempo massimo, un nuovo tentativo, e poi è annunciata come non letta.»
- **Numero**: 88 minuti d'attesa senza lavoro; rifatta, la stessa pagina in 5 secondi.
- **Prova**: fonte (BANCO_OCR § 48). La build 6: **da aggiornare** (parte 2, decisione 38).
- **Esito**: nuova.
- **Rif.**: BANCO_OCR § 48; LAYER2 § 12.16, decisione 38.

### 7.7 Il controllo del testo dei volumi
- **Frase**: «Ogni pubblicazione del progetto passa un controllo che cerca, in tutto ciò che si pubblica, sequenze di cinque parole dei libri del corpus: ha fermato righe innocue, come l'indirizzo del sito dei bandi, e una volta ha mostrato che l'avevamo lanciato sul ramo sbagliato.»
- **Numero**: nessun numero; il secondo caso è del 28 novembre (8 righe e 2 righe di locuzioni comuni, nessun brano, trovate da una revisione indipendente).
- **Prova**: fonte (BANCO_OCR § 41; referto del giro del 28 novembre).
- **Esito**: confermata e ampliata.
- **Rif.**: BANCO_OCR § 41; CARRYOVER 2.75.

### 7.8 Nessun byte fuori dal Mac
- **Frase**: «Tutte le prove dei lettori sono girate in un recinto senza rete: nessun byte delle pagine è uscito dal Mac.»
- **Numero**: zero byte verso l'esterno in ogni corsa controllata (sonda di rete per corsa).
- **Prova**: fonte (BANCO_OCR § 11, giro 1: le 72 corse; § 16; § 19, giro 2: ogni corsa con la sonda di rete).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 11, § 19.

### 7.9 Le priorità dei processi
- **Frase**: «Un dettaglio della shell del Mac lanciava i lavori in sottofondo con una priorità più bassa del previsto: trovato guardando i processi prima delle misure.»
- **Numero**: nice +5 sui lavori in sottofondo di zsh.
- **Prova**: fonte (BANCO_OCR § 41).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 41.

### 7.10 Un campione fatto di pagine sole
- **Frase**: «Un campione fatto di pagine sole va bene per i lettori, non per l'app: l'app riconosce le testatine perché si ripetono fra le pagine, e su una pagina sola non può.»
- **Numero**: testatine nel flusso 67-69 per cento sul livello B contro 20 sul banco.
- **Prova**: fonte (BANCO_OCR § 41).
- **Esito**: confermata.
- **Rif.**: BANCO_OCR § 41.
