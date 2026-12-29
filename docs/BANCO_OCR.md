# Banco OCR — confronto fra banco puro e modelli dentro l'app (giri 1, 2 e globale)

> Documento privo di testo dei volumi: solo tipi, conteggi, misure, tempi, versioni e impronte. I volumi si chiamano v01-v52, i
> documenti di studio con le loro etichette neutre; le pagine, le immagini, le uscite dei modelli e le tabelle pagina per
> pagina stanno solo nel laboratorio `~/Developer/scabopdf-mac-lab/banco_ocr/`. Etichette di prova su ogni affermazione:
> **campo** (misurato in questo giro), **fonte** (documento o scheda, con indirizzo e data), **dedotto**, **non verificato**.
>
> Stato: **giro «migliorie del banco nelle app» concluso il 2026-11-21** (§ 44: le migliorie del banco nella via delle scansioni del Mac,
> la rete del banco prima e dopo, il modulo condiviso dell'impaginazione non unito, la richiesta classica di Apple misurata).
> **Giro globale concluso il 2026-11-20 (dalle 15:51 del 19 alle 07:00 del 20)**: metodo nel § 25, correzione delle pagine ruotate
> nell'app Mac nel § 26, materiale in tre livelli e l'estensione nei § 27 e 35.1, corse nel § 28, rendimento, struttura sul corpus, cascata,
> rumore udibile, varianti e scansioni vere nei § 29-34, campione contro corpus nel § 35, controllo semantico nel § 36, tempi ed energia nel
> § 37, classifica, ipotesi e frasi per la radio riviste nei § 38-40, esperienze, residui, verifiche e revisione nei § 41-43, scelte nel § 10.
> Giro 2: **concluso il 2026-11-19 (10:32-15:45)**: metodo nel § 17, cascata delle perdite e varianti nel § 18, modelli nuovi nel
> § 19, combinazioni nel § 20, scansioni vere nel § 21, controllo semantico nel § 22, report completo con le frasi per la radio nel § 23,
> verifiche e revisione nel § 24. Giro 1: **REPORT PARZIALE, giro 1 di 2 (concluso il 2026-11-19).** Il metodo (§ 0-10) è stato scritto e committato prima di
> qualunque corsa (commit `e547665`, ore 00:25); da lì metodo, misure e campione non si sono cambiati per adattarli ai risultati, e
> ogni correzione è dichiarata nel § 10 col motivo e l'ora, rifacendo la misura su tutti i modelli. Fatti in questo giro: check-up
> degli strumenti (§ 11), banco comune congelato (§ 12), 72 corse (§ 13), misure (§ 14), controllo semantico sulle tre coppie del
> fulcro (§ 15), report ridotto (§ 16). Restano per il giro 2 le parti elencate nel § 16.8; da dove riprendere nel § 16.7.

## 0. Scopo

Raccogliere, per uno speciale radiofonico sugli OCR, dati che chi non ha tempo né quota non può raccogliere: statistiche,
confronti, misure ed esperienze operative sui modelli locali di lettura delle scansioni e di riconoscimento della struttura,
su un Mac con Apple Silicon. Il fulcro è il confronto fra **banco puro** (i modelli nella loro forma di riferimento, Python e
precisione piena dove esistono) e **modelli dentro l'app** (le forme native e compatibili con lo store che ScaboPDF per Mac usa
davvero: llama.cpp, Core ML, strumenti di Apple, con la catena di lettura condivisa con l'iPad). La radio non mostra esempi: le
situazioni si descrivono per caratteristiche di pagina, mai citando frasi.

## 1. Domande di ricerca, nell'ordine

1. Quanto costa, in qualità, restare nativi e compatibili con lo store, e quanto si guadagna in tempo, memoria e semplicità
   (confronto banco contro app)?
2. Quale modello per quale compito e per quale situazione di pagina, e dove ciascuno cede?
3. Che cosa arriva davvero all'orecchio di chi usa VoiceOver?
4. Quanto costano i modelli in tempo, memoria e carico su un Mac?
5. Quanto cambiano i risultati fra una versione e l'altra di un modello, e fra due corse dello stesso modello?

## 2. Ipotesi da verificare (mai da presumere)

- **H1.** Heron in Core ML con il porto Swift riconosce la struttura quasi come docling (fase 20, 34 pagine).
- **H2.** docling è il migliore nell'ordine di lettura; Surya perde sulle pagine dense (3 su 30 contro 30 su 30).
- **H3.** GLM-OCR è più preciso del lettore di Apple, soprattutto sulle cifre (scansioni costruite, giro del 2026-11-18).
- **H4.** Il lettore di Apple perde parole a fine riga nelle note e non vede le tabelle.

Per ciascuna il report dirà: regge, regge in parte, non regge, o non misurabile in questo giro, con i numeri e le pagine.

## 3. Requisiti del maintainer (vincolanti)

- Ogni modello gira su **tutte** le pagine del banco comune, le stesse per tutti, e su ogni compito per cui è pensato.
- Nessun modello si scarta dopo un primo risultato cattivo.
- Dove un modello non sa fare un compito la casella dice **«non applicabile»**; dove poteva ma non è stato misurato,
  **«non misurato»**, col motivo.
- Ogni giudizio è comparativo: stesso materiale, tutti i modelli, stessi criteri.
- Classifica e valutazione qualitativa vengono dopo i numeri e li riassumono, senza sostituirli.
- Tempi, efficienza e carico valgono quanto la qualità.
- Il controllo semantico è di Code e continuo: pagine e uscite lette, errori riconosciuti e classificati, causa spiegata nella
  pagina.
- Le **parole inventate** si contano a parte: per chi ascolta sono l'errore peggiore, perché non si vedono.

## 4. Il banco comune

### 4.1 Composizione e congelamento

- Il banco si sceglie **prima** di far girare qualunque modello e si congela con un manifesto (`banco/MANIFESTO.json` nel
  laboratorio: per ogni pagina volume, pagina d'origine, impronte sha256 delle tre forme) e con l'impronta del manifesto, scritta
  qui al momento del congelamento.
- Si pesca dai 52 volumi del banco e dai tre documenti di studio. Comprende per intero le **119 pagine del banco delle
  scansioni costruite** del giro precedente (sei campioni) e le **34 pagine della fase 20** (struttura nativa), che hanno la
  verità di struttura per blocchi scritta da Code contro la pagina stampata. Si aggiungono pagine nuove solo per le situazioni
  che restano sotto le 5 pagine, nei limiti del carico (§ 4.4).
- Ogni pagina esiste in **tre forme**: il PDF col livello di testo (una pagina estratta, o il campione contiguo), la
  **scansione costruita pulita** (300 dpi, scala di grigi, JPEG qualità 90) e la **degradata** (200 dpi, rotazione fra 0,4 e 1
  grado, sfocatura gaussiana 0,6, rumore gaussiano di deviazione 10, JPEG qualità 60), costruite con la stessa ricetta e lo
  stesso seme del giro precedente (`scansioni_costruite/strumenti/costruisci_banco.py`); le scansioni hanno zero caratteri di
  testo (controllato).
- **Sottoinsieme fisso** per la ripetibilità e i tempi: 12 pagine scelte col banco (2 in ogni
  campione contiguo), più i due campioni contigui interi più breve e più lungo per la crescita del tempo col numero di pagine.

### 4.2 Le caratteristiche di pagina (situazioni)

Ogni pagina si descrive, in modo automatico dalla forma col testo (PyMuPDF) e col controllo di Code dove non basta:
margini (area del testo sulla pagina); testatine e piè (righe ricorrenti e ancorate in banda alta e bassa, folio); una o due
colonne (distribuzione orizzontale delle righe); glosse a margine (blocchi stretti fuori dalla colonna); densità delle note e
loro corpo (righe a corpo minore del corpo prevalente in fondo alla pagina, quota di caratteri); richiami in apice (span in
apice o cifre rialzate e rimpicciolite); tabelle; figure e didascalie; elenchi; maiuscoletto e corsivi; titoli e loro livelli;
sommari e indici (righe con puntini di guida o numero di pagina a fine riga); pagine dei codici; e per le forme scansionate
risoluzione, rotazione e rumore. Una situazione con meno di 20 pagine dà numeri **indicativi**.

### 4.3 La verità

- **Testo**: la lettura della catena dell'iPad sul PDF col testo (`scabomac-officina catena --politica spenta`, la catena
  condivisa senza innesti), sulle stesse pagine (per campione per i campioni contigui, per pagina per le pagine singole).
  Ogni segmento porta la pagina d'origine: il confronto per pagina ammette una finestra di una pagina (le note che la catena
  avvicina al richiamo).
- **Struttura**: (a) per le 34 pagine della fase 20, la verità per blocchi di Code (tipi, rettangoli, ordine), invariata;
  (b) per le altre, titoli coi livelli e note dalla lettura dell'iPad, con l'**affidabilità per volume** misurata contro le
  verità indipendenti già usate nel progetto: segnalibri e albero di struttura del PDF, indice o sommario stampato,
  ricorrenza ancorata e progressione del folio per testatine e piè (come `misura_titoli.py` e `misura_struttura.py`); dove la
  verità non regge la casella dice «non misurato»; (c) tabelle, figure e didascalie: dalla verità della fase 20 e dalle
  risorse visive della lettura dell'iPad.
- **Quando sbaglia la verità**: se il controllo semantico trova che a sbagliare è la verità e non il modello, si registra, si
  corregge la verità di quella pagina con una nota e si ricalcola per tutti i modelli; il report dice quante volte è
  successo.

### 4.4 Dimensione e carico

Il banco si dimensiona perché il calcolo di tutti i modelli stia entro **circa cinque ore**, con le stime di tempo della Parte
1 (misure già note più una prova breve per i modelli mai misurati). La stima e la scelta si dichiarano nel § 6.

## 5. Modelli, compiti e forme

- **Lettori di scansioni** (compito: testo): girano sulle due scansioni. Lettura del testo di Apple; GLM-OCR nella forma
  dell'app (Q8_0 + proiettore via llama.cpp incorporato, con la guardia e l'impaginazione) e grezzo; GLM-OCR a piena precisione
  con l'implementazione ufficiale, se gira sul Mac; Surya 2; Marker; Granite Docling; docling con il suo motore di lettura per
  macOS (Apple Vision) come catena completa del banco.
- **Ricostruttori di struttura** (compito: tipi delle regioni, titoli, note, tabelle, didascalie, ordine, testatine, glosse):
  girano sulle tre forme dove possono. Heron nell'app (modulo condiviso, Core ML, righe di PDFKit sul PDF col testo; regioni
  sull'immagine sulle scansioni); docling; struttura dei documenti di Apple; Surya 2 (impaginazione); Marker; Granite Docling.
  GLM-OCR non dà struttura: casella «non applicabile» salvo ciò che il suo testo porta (titoli in markdown).
- **Lettura che arriva all'orecchio**: le letture della catena per le forme dell'app (PDF col testo: lettura dell'iPad e del
  Mac; scansioni: Apple con l'impaginazione e GLM con la guardia), prodotte con le stesse funzioni dell'app chiamate dalla riga
  di comando nel laboratorio, senza aprire l'app e senza toccarne il codice.
- **Versioni**: per ogni modello si registrano la versione installata e l'ultima pubblicata; se l'installata è vecchia si misura
  con la nuova in un ambiente nuovo del laboratorio, e la vecchia (Triple Take) gira sul sottoinsieme fisso come riferimento.
  La revisione di GLM-OCR fissata nel catalogo dell'app non si cambia.
- **Parametri**: dove il modello lo consente si fissa la ripetibilità (temperatura 0, campionamento greedy, semi fissi) e lo si
  dichiara nel registro di ogni corsa.
- **Rete**: ogni corsa gira sotto `sandbox-exec` con il profilo che nega la rete non locale e con una sonda passiva (nettop per
  processo, prese aperte); i modelli che tentano di uscire si dichiarano.

## 6. Le misure, con le loro definizioni

### 6.1 Qualità di lettura (testo)

Normalizzazione NFC, sillabazione morbida tolta; parole = sequenze di lettere e cifre, con l'apostrofo interno; confronto senza
maiuscole e accenti. Due unità: **campione** (insieme di parole dell'intero campione, senza ordine, come il giro del 2026-11-18,
per la continuità dei numeri) e **pagina** (insieme di parole della pagina, con le parole non accoppiate rimesse in gioco contro
le pagine vicine), per i confronti appaiati.

- **Lettere sbagliate** = distanza di modifica sulle sole lettere delle parole lette male (accoppiate per somiglianza di almeno
  0,6) diviso le lettere della verità.
- **Cifre sbagliate**, a parte = la stessa distanza sulle sole cifre, diviso le cifre della verità.
- **Parole perse** = parole della verità senza corrispondenza, diviso le parole della verità.
- **Parole in più**, per mille parole della verità, divise col classificatore corretto del giro precedente: *testo vero della
  pagina* (sta sul livello di testo ma non nella lettura della verità: testatine, folii, celle; non inventato), *lettere
  storpiate* (somiglianza almeno 0,75 con una parola vera, anche con l'iniziale diversa: errore di lettere), *numero*,
  *ripetizione*, *non parola*, *parola plausibile*. Le **parole inventate** sono le ultime quattro; le *parole plausibili*
  («inesplicabili») sono le invenzioni vere possibili e si riportano a parte. Il classificatore si verifica a mano su un campione.

### 6.2 Struttura

- **Titoli**: trovati allo stesso livello, ad altro livello, non titolo, non trovati, inventati (accoppiamento per testo, somiglianza
  almeno 0,8, pagina entro una).
- **Note**: trovate (somiglianza rapida almeno 0,7 sui primi 200 caratteri) e **legate al richiamo** come nella verità (stesso
  testo prima della nota); **richiami in apice letti** (il numero del richiamo compare accanto alla parola che lo precede, in
  qualunque notazione: cifra, apice, notazione matematica, html).
- **Didascalie** e **tabelle**: trovate per tipo; per le tabelle si distingue riconosciuta come tabella (regione o struttura) da
  letta come testo.
- **Ordine di lettura**: per i modelli a regioni sulle pagine con verità per blocchi, tau di concordanza a coppie fra l'ordine del
  candidato e quello della verità (1 identico, 0 casuale, −1 rovesciato); per le uscite di testo, sottosequenza crescente più
  lunga delle posizioni di un pezzo di tre parole di ogni blocco della verità, diviso i blocchi ritrovati; a parte sulle pagine a
  due colonne.
- **Testatine e piè**: tolti o letti nel flusso; **glosse a margine**: trovate come glossa, fuse nel corpo, perse.
- Per i modelli a regioni sulle 34 pagine della fase 20 vale il metro di allora: trovato se le regioni con etichetta ammessa
  coprono almeno metà dell'area del blocco di verità; confuso se domina un'etichetta non ammessa; perso altrimenti; inventate le
  regioni che per meno del 30 % cadono dove la loro etichetta è ammessa.

### 6.3 Che cosa riceve chi ascolta

- **Forme dell'app**: titoli raggiungibili con VO Comando H (segmenti titolo della lettura, che la vista del Mac espone tutti
  come titoli); note col salto al richiamo (note legate al loro richiamo); testatine rimaste nel flusso; parole inventate che
  arrivano all'orecchio (inventate presenti nella lettura).
- **Modelli del banco** (testo o markdown), corrispondenza dichiarata: un titolo markdown è un titolo raggiungibile; una nota col
  salto è una nota a piè in sintassi di nota legata al suo richiamo; tutto il testo d'uscita arriva all'orecchio, quindi testatine
  e inventate presenti nell'uscita contano.

### 6.4 Robustezza

Pagine in errore, in timeout (oltre 10 volte la mediana del modello e comunque oltre 300 s) o con uscita vuota; differenza fra le
due corse del sottoinsieme fisso (quota di pagine identiche al byte; per le altre, 1 meno il rapporto di somiglianza dei caratteri).

### 6.5 Tempi, efficienza, carico

- Caricamento del modello **a freddo** (processo nuovo; la cache dei file del sistema non si svuota, perché svuotarla richiede
  sudo: dichiarato) e **a caldo**; per Core ML a freddo vuol dire anche modello compilato tolto dalla cache.
- Tempo per pagina a freddo (prima pagina) e a caldo (le altre): mediana, quartili, minimo e massimo, per tipo di pagina; pagine
  al minuto; tempo totale per il libro breve e per il campione più lungo, per vedere se cresce in proporzione.
- Memoria di picco (`/usr/bin/time -l`, impronta di picco del processo, che comprende la memoria della scheda grafica attribuita al
  processo) e stabile (mediana dei campioni durante le pagine); per i motori a server si misura il server.
- Dove gira il lavoro: processore (CPU del processo), scheda grafica (utilizzo del dispositivo da `ioreg`), motore neurale (non
  misurabile senza sudo: dedotto dalla configurazione delle unità di calcolo e dai tempi).
- Tenuta nel tempo: andamento del tempo per pagina lungo la corsa e avvisi termici (`pmset -g therm`).
- Peso su disco dei pesi e spazio usato durante l'elaborazione.
- Energia: potenza di sistema dalla telemetria della batteria (`ioreg`, senza sudo), meno la linea di base a riposo; per
  modello è **dedotta**. Mac con 8 o 16 GB: dedotto dalla memoria di picco.
- **Priorità e carico**: le corse di qualità girano con `nice -n 10`; le misure di tempo girano a priorità normale sul
  sottoinsieme fisso (seconda corsa), a Mac libero, di notte; ogni misura annota il carico del sistema (media del carico, processi
  pesanti) e si rifà se fatta col Mac occupato.

### 6.6 Come si riportano i numeri

Per ogni casella: numero di pagine, mediana e dispersione (quartili), non solo la media. I confronti fra modelli sono **appaiati
sulle stesse pagine**, con l'intervallo al 95 % della differenza per ricampionamento delle pagine (10.000 ricampionamenti, seme
fisso). Una casella con meno di 20 pagine è **indicativa**. Ogni numero si ricalcola dai dati grezzi del laboratorio con uno script
che sta nel laboratorio (`banco_ocr/strumenti/numeri.py`).

## 7. Tassonomia degli errori (controllo semantico)

perso; inventato; storpiato; fuso (due unità diventano una); spezzato (un'unità diventa due); fuori ordine; tipo sbagliato;
livello sbagliato; nota staccata dal richiamo; testatina nel testo. Per ogni errore si annota la **causa nella pagina**: corpo
piccolo, apice, colonna stretta o doppia, glossa, tabella, figura, maiuscoletto o corsivo, sillabazione, rotazione o rumore della
scansione, margine stretto, testatina in maiuscoletto, altro (descritto).

## 8. Il campione del controllo semantico

Si legge ogni pagina che le misure segnalano come anomala (errore, timeout, uscita vuota, parole inventate, o differenza fra i due
modelli di una coppia nel 5 % più alto della coppia) più un campione di **al più cinque pagine per situazione**, scelto col banco e
uguale per tutti i modelli: fra le pagine che hanno quella caratteristica, le prime cinque nell'ordine dell'impronta sha256 del loro
identificativo. Per ogni pagina letta: l'immagine della pagina, la verità e le uscite. Prova contro l'autoinganno su una coppia: un
sotto-agente nuovo riceve uscite anonime e pagina, senza sapere quale modello le ha prodotte, giudica con la stessa tassonomia, e si
riporta quanto il suo giudizio coincide col mio; dove non coincide si rilegge e si decide dichiarandolo.

## 9. I livelli del report

1. Dati grezzi pagina per pagina (solo laboratorio).
2. Riassunti per modello, compito e forma, con conteggi, mediane, dispersioni e caselle indicative (qui).
3. Confronti appaiati banco contro app, coppia per coppia, con l'intervallo della differenza (qui).
4. Diagnosi semantica: errori classificati e loro cause, per situazione (qui, senza testo).
5. Classifica e valutazione qualitativa, dopo i numeri (giro successivo).

## 10. Correzioni dichiarate del metodo e scelte minori

- **Le pagine del banco delle scansioni costruite sono 139, non 119** (campo: conteggio dei PDF del laboratorio, 20 + 20 + 40 + 20 +
  20 + 19). Il numero 119 del referto del giro precedente, della nota d'integrazione di `MAC_FACILITAZIONE_MODELLI.md` e delle schede
  del catalogo dell'app è un errore di somma (il campione della dispensa ha 40 pagine, non 20); 238 «pagine scansionate» sono in realtà
  278. Il banco comune comprende tutte le 139. Nessuna misura cambia per questo; cambia la frase del metodo.
- Scelte minori (scritte nel commit `d59f174` delle 01:02, dopo l'avvio della coda alle 00:53 e dopo le prime corse di docling e della
  struttura di Apple, che già le seguivano nei loro programmi di corsa; per docling non è più controllabile, perché il programma è stato
  corretto alle 01:58 e le uscite non registrano le opzioni): i modelli che leggono solo immagini (GLM-OCR, Surya, Granite Docling, struttura dei
  documenti di Apple sulle scansioni) non girano sulla forma col testo come lettori: per loro quella forma è «non applicabile» (non
  leggono il livello di testo; la resa senza perdita della pagina coincide in pratica con la scansione pulita), salvo la struttura di
  Apple, che gira anche sulla resa della forma col testo; docling sulle scansioni usa il suo motore di lettura per macOS (ocrmac, cioè
  la lettura del testo di Apple) con la lingua italiana; GLM-OCR a piena precisione riceve la stessa immagine dell'app (lato lungo 2000
  pixel), lo stesso prompt e gli stessi parametri di decodifica; Marker gira nel suo modo predefinito («auto»), che sulle scansioni
  sceglie la lettura leggera Indra (ONNX) e non il modello grande di Surya: il modo «accurate» si misura a parte sul sottoinsieme;
  la crescita del tempo col numero di pagine si legge dai tempi per pagina dei campioni contigui (19 e 40 pagine).
- **Verità di struttura delle pagine singole (correzione dichiarata alle 01:20, prima di leggere le uscite dei modelli pesanti).** Le
  46 pagine singole (gruppi B e C), lette da sole dalla catena dell'iPad, perdono i segnali del libro (testatine ricorrenti, corpo
  prevalente): il controllo semantico ha trovato la pagina letta da sola che chiama «nota» l'autore e il sottotitolo di un frontespizio
  e «titolo» una filigrana editoriale. Correzione: per **titoli e note** delle pagine singole la verità è la lettura dell'iPad del
  **volume intero** (17 volumi letti dalla stessa catena), coi soli segmenti che stanno sulla pagina per almeno il 60 % delle parole;
  per il **testo** resta la lettura della pagina, come scritto nel § 4.3 (la lettura del volume ristretta per segmenti porta dentro
  anche i capoversi che continuano sulla pagina dopo: provato, scartato per il testo). Le misure si rifanno su tutti i modelli; la
  verità per blocchi delle 34 pagine della fase 20 non cambia. Il report dirà anche i numeri con la verità a pagina singola.
- Strumento corretto, non metodo: la struttura dei documenti di Apple ha restituito per circa un quarto d'ora testo parziale (circa il
  40 % delle righe) dallo stesso eseguibile, poi completo (campo, pagina libera, prove ripetute); la causa non è il colore né la
  risoluzione dell'immagine (provati); l'ipotesi è uno stato della cache dei modelli compilati per il motore neurale, che macOS tiene
  per eseguibile (non verificato). La corsa delle 185 pagine fatta in quel quarto d'ora si rifà, con un controllo di copertura pagina
  per pagina (numero di parole) contro le righe di Apple della stessa immagine.
- **Decodifica di GLM-OCR a piena precisione (correzione dichiarata alle 01:43, commit `52842af`, 44 secondi dopo l'avvio della corsa
  sulla degradata, che usava già lo strumento corretto alle 01:42).** La prima corsa usava in transformers la penalità di
  ripetizione 1,05 «come l'app»; ma transformers la applica a tutti i token già presenti, prompt compreso, mentre l'app (llama.cpp) la
  applica solo agli ultimi 64 token generati. Il controllo semantico l'ha scoperto su una pagina densa del codice: parole incollate senza
  spazi per mezza pagina e qualche carattere cinese al posto di una lettera, dove la forma compressa dell'app è pulita. Corsa fermata;
  rifatta con la decodifica equivalente a quella dell'app (stessa penalità sugli ultimi 64 token generati, greedy) su entrambe le
  scansioni; la decodifica ufficiale della scheda (greedy, nessuna penalità) gira sul sottoinsieme fisso. Le uscite difettose restano nel
  laboratorio come prova della trappola.
- **Parole: lettere e cifre separate (correzione decisa alle 01:30, scritta nel commit `52842af` delle 01:43, prima del ricalcolo).** Nella lettura di riferimento il numero del richiamo in apice
  resta attaccato alla parola che lo precede (53 parole nei 139 campioni, con il 2,5 % delle cifre): chi non legge il richiamo, o lo legge
  staccato, prendeva errori di cifre su quella parola. Ora una parola con lettere e cifre attaccate si divide in lettere e cifre, nella
  verità e nei candidati allo stesso modo; la misura vecchia resta come controllo di continuità col giro precedente, e la riproduce al
  decimale.
- **Verità del testo sbagliata su un volume (02:05).** v11 (6 pagine del gruppo B) è una scansione con il livello di testo di un vecchio
  OCR dell'editore: la lettura dell'iPad ne eredita gli errori. Su una pagina, delle 25 differenze guardate fra la verità e GLM circa 18
  erano errori della verità (cifre e lettere scambiate, segni spuri), 4 di GLM, 3 di stile (maiuscolo e maiuscoletto). Correggere la verità
  a mano su 6 pagine non stava nel tempo: il volume è **escluso dalla misura del testo per tutti i modelli** (resta nella struttura, che
  ha la verità per blocchi). È l'unico caso di verità sbagliata trovato per il testo in questo giro; per la struttura, uno (la pagina letta
  da sola, sopra).
- Strumento corretto (01:58): su 5 pagine con un indice o un sommario stampato docling mette il testo dentro la tabella dell'indice, che il
  programma di corsa non salvava; quelle pagine si rifanno nelle tre forme col testo delle celle (le uscite di prima restano nel laboratorio).
- Per la ripetibilità delle forme dell'app con GLM i 139 campioni contigui riusano il testo di GLM salvato dal giro precedente (stessi
  pesi verificati per impronta, stesso codice di lettura: dal 2026-11-18 sera il file del modello è cambiato solo nei commenti); la
  lettura di Apple, l'impaginazione, la guardia e la catena girano dal vivo. La seconda corsa del sottoinsieme fisso rifà GLM dal vivo
  e dice se il testo salvato è identico.
- **Correzione di una descrizione e misura diagnostica aggiunta (02:50, prima delle corse della misura).** Leggendo il codice dell'app a
  `738342d` (solo lettura): sul macOS 26 e successivi la lettura di Apple dell'app sulle scansioni non usa `RecognizeTextRequest`, come
  diceva il § 11.1, ma le righe e i paragrafi di **`RecognizeDocumentsRequest`** con le opzioni predefinite (lingua predefinita
  `en-US` con il riconoscimento automatico della lingua, correzione linguistica accesa: campo, stampate dall'API), su un'immagine in
  scala di grigi col lato lungo di 2000 pixel; `VNRecognizeTextRequest` (accurato, italiano e inglese, correzione) resta solo come
  ripiego per i sistemi precedenti. docling legge invece con `VNRecognizeTextRequest` tramite ocrmac, a 3 pixel per punto. Le misure
  dell'app non cambiano (vengono dalla catena vera); cambia il nome dell'API. Siccome sulla scansione pulita docling con lo stesso
  motore sbaglia lo 0,12 per cento delle lettere e le righe di Apple dell'app lo 0,73 (per documento), si aggiunge una **misura diagnostica**, fuori dalle
  tabelle principali e dalle ipotesi: uno strumento del laboratorio (`visiontesto`) legge le 185 pagine delle due scansioni con
  l'immagine identica a quella dell'app in quattro varianti (la richiesta dei documenti con le opzioni predefinite, che deve riprodurre
  l'app e su una pagina di prova la riproduce parola per parola; la stessa con italiano e inglese e senza riconoscimento automatico;
  `VNRecognizeTextRequest` come nel ripiego dell'app; lo stesso a 3 pixel per punto come docling), con lo stesso metro di tutti. Serve
  a separare l'effetto dell'API, delle opzioni e della risoluzione, per la domanda 1 e per le decisioni del maintainer.
- **Varianti diagnostiche 5 e 6 (04:35 e 04:41, dopo aver visto le prime quattro).** Per spiegare lo scarto rimasto con docling si sono
  aggiunte la richiesta classica col solo italiano (righe identiche alla variante con italiano e inglese su 370 pagine su 370) e la
  stessa a 3 pixel per punto con l'immagine a colori: sei varianti, dodici corse. Lo strumento è stato ricompilato per ciascuna; le uscite
  registrano le opzioni usate.
- **Dopo la revisione indipendente (05:45-05:55).** (a) *Lavoro in parallelo durante alcune corse di qualità*: in 21 corse a priorità
  bassa girava per qualche secondo altro lavoro del laboratorio (le analisi, e durante la via GLM dell'app la lettura dei volumi interi);
  pesa nella via GLM dell'app sulla degradata (76 per cento del tempo della corsa), in Marker sul PDF col testo (78), nella struttura di
  Apple sul PDF col testo (30), in Surya sulla pulita (28), nella via GLM sulla pulita (21), in Marker sulla pulita (12), altrove sotto il
  5. Nessuna delle seconde corse a priorità normale né delle corse diagnostiche ne ha avuto. Lo strumento dei tempi contava come «motore»
  ogni processo con certe parole nel comando, comprese quelle analisi: ora conta solo i processi della corsa (il comando porta la sua
  cartella d'uscita, oppure è llama-server), e la T7 e la tabella delle corse dicono per quale parte del tempo c'era altro lavoro; per le
  righe dove è alta tempi, potenza, energia e memoria grafica di sistema sono indicativi. Le misure di tempo di riferimento restano quelle
  a priorità normale della T5. (b) *Verità del testo vuota su 35 delle 179 pagine*: la lettura dell'iPad non ha parole su 26 pagine quasi
  vuote della dispensa, sulle tre pagine d'indice del gruppo C (C_v30_p28, C_v30_p29, C_v30_p32), su A_libro_breve#0 e su A_c5_tabelle#12
  (il 3,8 per cento dei caratteri dello strato di testo delle 179 pagine): lì nessun modello è misurato per il testo, e la situazione
  «sommari e indici» perde metà della sua verità del testo. (c) *I numeri con la verità a pagina singola*, promessi sopra, non sono stati
  calcolati: restano per il giro 2 (§ 16.8). (d) *Le due letture dei volumi interi* che danno la verità di titoli e note delle 46 pagine
  singole (`uscite/volumi_ipad`, 01:15-01:18, e `uscite/volumi_mac`, 01:20-01:24) sono state fatte fuori dalla coda, senza sonda: che
  girassero nel recinto senza rete non è verificato; sono la catena dell'app, la stessa della verità. (e) *Strumenti riscritti durante le
  corse* (`corsa_glm_hf.py` alle 01:42, `corsa_docling.py` alle 01:58, `visiontesto` alle 04:35 e 04:40): il laboratorio non è sotto
  controllo di versione, e per docling e per le prime varianti diagnostiche le uscite non conservano l'impronta dello strumento; nel giro
  2 ogni corsa la scriverà nel suo registro.

- **Giro 2, cascata delle perdite: i tipi che arrivano alla lettura (11:00, prima di leggere i risultati delle varianti).** Il metodo del
  § 17.1 diceva «un tipo arriva alla lettura se almeno metà delle sue parole si ritrova nei segmenti finali»: sulla prima corsa di controllo
  la regola ha dato per letti anche le glosse a margine e i colophon, perché le loro parole comuni si ritrovano altrove nella pagina. Si usa
  invece l'elenco del codice della catena (ScaboCore `BuildSegments`, `NON_READ_ROLES`: glosse a margine, sommario o indice del volume,
  colophon, indice dei nomi, testatina corrente); la quota empirica resta nei dati come controllo. Nello stesso momento: l'attribuzione
  delle parole perse al loro passo si fa in avanti, parola per parola, con i recuperi che annullano le perdite più recenti (la prima
  stesura cercava all'indietro la sola presenza e contava due volte le parole ripetute); i blocchi fusi e spezzati si misurano sui pezzi di
  tre parole consecutive, contro i nodi della classificazione della forma col testo (la prima stesura, sulle parole sole e contro i
  segmenti di lettura, contava come spezzati i tagli della granularità).
- **Apostrofi unificati nel metro del testo (11:10, giro 2).** Il controllo semantico dello scarto fra la richiesta classica di Apple e
  docling sul codice a due colonne (§ 16.5) ha trovato un difetto del metro: la verità scrive l'apostrofo tipografico (’), che la
  normalizzazione cancellava (tiene solo i caratteri ASCII), mentre i lettori che scrivono l'apostrofo diritto (') lo vedevano tenuto; le
  parole con l'elisione non coincidevano mai, finivano fra le «lette male» e, dove mancavano parole, l'accoppiamento per somiglianza
  appaiava parole diverse e contava errori di lettere fittizi. Correzione: i due apostrofi sono uguali nel confronto (`APOSTROFO=unifica`
  in `numeri.py`; `APOSTROFO=separa` riproduce il giro 1 al decimale). Si ricalcolano con l'apostrofo unificato tutte le misure del testo,
  del giro 1 e del giro 2, per tutti i modelli; i numeri del giro 1 restano come continuità. Il controllo semantico è nel § 18.
- **Pagine rade nel metro per pagina (12:10, giro 2).** Le tabelle per situazione di pagina usano il metro per pagina della T4 (parole della
  pagina, con le non accoppiate rimesse in gioco contro le pagine vicine). Sulle 58 pagine rade (quasi tutte della dispensa a corpo grande) la
  verità attribuisce ogni capoverso alla pagina in cui comincia, e un capoverso attraversa tre o quattro pagine: il metro conta come perse, per
  tutti i lettori, parole che i lettori hanno letto (campo: su una pagina guardata, le 8 parole «perse» da tutti stanno sulla pagina dopo). Le
  pagine rade restano nelle misure per documento (T1, T12), dove il problema non c'è, ed escono da tutte le righe delle tabelle per
  situazione (T10, T16, T17) e dalla tassonomia sul campione (T21, 27 pagine delle 37); fatto in parte alle 12:10 e completato alle 15:45
  dopo la revisione, che ha trovato le pagine rade ancora dentro la riga «tutte» e le altre situazioni.
- **Scansioni vere: la lettura finale dell'app si riporta pagina per pagina con l'estrazione (12:20, giro 2).** La catena compone
  capoversi che passano da una pagina all'altra, e il metro per pagina contava come perse e inventate parole spostate di pagina; ogni
  parola letta prende ora la pagina della parola dell'estrazione (P4) a cui si allinea. Provata prima una finestra di pagine vicine,
  scartata perché accoppiava le parole frequenti con le pagine accanto.
- **Crocette delle scansioni vere: la domanda si cerca intera (13:00, giro 2).** La misura dell'ordine delle domande cercava ogni domanda
  nella lettura con le sue prime cinque parole; nella verità quattro domande su sedici cominciano a due a due con le stesse parole, e la
  ricerca le confondeva (tutti i lettori a 10-12 in ordine). Ora la domanda si cerca con la sua prima riga e la continuazione fino alle
  opzioni (al più 25 parole). Ricalcolato per tutti i lettori; la misura delle opzioni non cambia.
- **Perimetro del controllo semantico ridotto (dichiarato alle 15:45, dopo la revisione).** Il § 17.5 prometteva il giudizio semantico
  sulle 37 pagine più le anomalie, per tutti i modelli e per le varianti. È stato fatto: la prova alla cieca su 31 fascicoli (le coppie del
  fulcro, egret-large contro Heron, Xiaomi contro Surya; 18 pagine distinte più 6), la tassonomia contata dalle misure per pagina su tutte le
  configurazioni (T21) e la lettura delle pagine anomale per categoria. Non è stato fatto il giudizio a mano pagina per pagina di ogni modello
  sulle 37 pagine, né per PP-DocLayoutV3 né per le varianti: il tempo è andato alla cascata (Parte 2), ai modelli nuovi e alle scansioni
  vere, nell'ordine di valore chiesto. Le pagine dei fascicoli sono state fissate prima di leggere le uscite (regola in
  `strumenti/giro2/fascicoli_cieca.py`).
- **Prove fuori dalla coda e sovrapposizioni delle corse (dichiarate alle 15:45, dopo la revisione).** Le prove di velocità di una pagina
  di MiniCPM (11:40) e di dots.ocr (12:09-12:10) sono girate fuori dalla coda e senza sonda, e quella di dots.ocr mentre girava Xiaomi a
  piena precisione: due modelli pesanti insieme per 35 secondi, contro la regola. Il tempo di dots.ocr usato per escluderlo dal banco (35,5
  secondi a pagina) è confermato dalla corsa nella coda sulle scansioni vere, da solo (568 secondi per 19 pagine, 30 a pagina). La corsa di
  Xiaomi a piena precisione sulla pulita ha condiviso il Mac con le quattro corse di controllo dell'officina finale, coi test e con
  l'officina della rete sul parlato (11:52-11:57) e con lo scaricamento e le conversioni di Unlimited-OCR-2 (12:06-12:08); quella Q8 col
  Mac meno carico: il rapporto dei tempi fra le due forme (6,1 contro 10,2 secondi a pagina) è falsato a favore del Q8 per una quota non
  misurata. Tutti i tempi dei modelli nuovi sono indicativi; quelli a Mac libero sono in coda per la finestra notturna.

<!-- G3S10:inizio -->
- **Giro globale (2026-11-19/20): scelte e correzioni, con l'ora e il motivo** (dal registro del laboratorio `globale/registri/scelte.md`, riportato com'è; le ore sono quelle delle date dei file dove il registro le corregge):
  - 16:05 check-up: docling 2.151.0 pubblicato oggi; si misura con 2.150.1 (comparabilità col banco), la nuova solo se avanza calcolo.
  - 16:22 livello B: le pagine dense a due colonne il corpus le ha in due soli volumi (i codici v04, v05): lo strato «due colonne dense» resta a 28 pagine da 2 volumi.
  - 16:24 livello B: 293 pagine nuove da 52 documenti (v11 escluso per OCR del livello di testo; v02 e v10 senza pagine con almeno 200 caratteri oltre al banco); 478 pagine con il banco.
  - 16:34 livello C: regola delle 3 pagine per documento (impronta più piccola) più tutte le pagine a 90 e 180 gradi; 56 pagine nuove da 19 documenti, 75 con quelle del giro 2; c05 e c20 esclusi perché hanno un livello di testo (OCR).
  - 16:38 Parte 1: lo strumento della lettura di Apple del laboratorio (visiontesto) aveva la resa di prima dell'app; per le pagine ruotate e le vere si usa una copia con la resa corretta (globale/strumenti/visiontesto_g), identica sulle pagine diritte.
  - 16:40 Parte 1: scoperta durante la misura dell'iPad: quattro volumi del corpus (v06, v26, v32, v39, 2.979 pagine) hanno il CropBox spostato dall'origine su tutte le pagine; il modulo condiviso (iPad e lettura migliore del Mac) li rende spostati.
  - 16:55 rumore udibile (§ 25.3): il contatore toglie i segni delle classi R1, R2 e R5 che stanno nel livello di testo della pagina (asterischi dei richiami, barre): sono testo vero. Trovato al primo controllo sul banco, prima di leggere i risultati del livello B. rumore.py sha256 3e2f2e5a… (prima d22bb0e6…).
  - 16:56 rumore udibile: per i modelli il conteggio è sull'uscita così com'è (markdown, HTML, DocTags, righe); i segni di formattazione (R2) sparirebbero se l'uscita si rendesse come markdown o HTML, la notazione matematica (R1, R5) no: le due cose si dicono separate.
  - 17:06 livello C: verità di 8 pagine nuove verificata alla cieca da un sotto-agente nuovo: 1.736 parole, zero discrepanze (100 %); segnalate tre incoerenze di somma nei prospetti originali, trascritti come stampati.
  - 17:04 affidabilità per volume (livello A): segnalibri e indice stampato; la regola dell'indice stampato raccoglie anche le voci degli indici analitici (codici, manuali): le quote basse lì non dicono che la lettura sbagli i titoli.
  - 17:10 Parte 7: alimentatore staccato fra le 16:47 e le 17:09 (campo, registri delle corse): la sonda della notte (sonda3.sh) registra anche il consumo del sistema dalla telemetria della batteria (SystemLoad), valido anche a batteria; i tempi della notte si calcolano su quello, e si dice.
  - 17:25 fila H riordinata (alimentatore staccato, la batteria fermerà le corse al 25 %): prima la pulita del livello B (lettori), poi le scansioni vere e le ruotate, poi GLM a piena precisione, la lettura di Apple e le varianti sulla pulita, infine la degradata e dots.ocr; la corsa della via GLM sulla pulita in corso è stata lasciata finire e chiusa a mano nel registro.
  - 17:27 Parte 5, aggiunta al metodo: oltre al confronto «come campionato» (ogni documento pesa uguale nello strato generale), una stima pesata sulle pagine del corpus (peso di ogni pagina nuova = pagine con testo del suo documento / pagine nuove scelte da quel documento): a peso di pagina il corpus è dominato dai due codici (22,9 % delle pagine con testo; due colonne 16,4 %), che nel campione sono il 4,8 %. Dichiarata prima di calcolare i confronti.
  - 17:31 errore mio, corretto: coda_globale2.sh modificato per un minuto mentre la nuova fila H lo eseguiva; riportato al contenuto di prima (stessa posizione dei byte dopo il ciclo dei passi, che bash aveva già letto per intero); i passi nuovi in coda_globale3.sh.
  - 17:36 controllo semantico: il segno automatico «tabelle» (find_tables di PyMuPDF, definizione del giro 1) prende soprattutto sommari, indici e colophon: delle 25 pagine nuove segnate, 16 nella lettura dell'iPad del libro sono pagine non lette, 3 risorse visive, 6 testo. Le tabelle vere si misurano sul livello A (86 tabelle annunciate dalla lettura dell'iPad nel corpus). Le 15 letture vuote della via di Apple sulle pagine nuove sono pagine di sommario o di colophon: in 10 anche la verità è vuota.
  - 17:36 rumore udibile, correzione del metodo (verifica a mano del contatore, prima di leggere i risultati del livello B): Xiaomi-OCR-0 scrive i richiami come \( ^{12} \); la classe R5 ora comprende quella forma intera, e R1 conta anche la barra rovesciata seguita da un segno (\( \) \[ \] \% \&), non solo da lettere; il filtro dei richiami riconosce la stessa forma (prima avrebbe lasciato \(12 \)). rumore.py 54bf855a…, filtro_richiami.py c35cad94…; ricalcolato tutto il rumore.
  - 17:41 indicazione del maintainer a giro avviato, ricevuta fra le 17:40 e le 17:43 (margine fino al tetto, priorità di notte, estensione del livello B). Stima scritta alle 17:45 circa:
    fino alle 23 a priorità bassa la pulita del livello B, le vere e le ruotate (circa 4,6 ore, GLM nell'app a 17,6 s a pagina misurati oggi);
    dalle 23 la Parte 7 (circa 2,5 ore); poi la degradata e dots sulle vere (2,7 ore a priorità normale se dà i 9,5 s del giro 1, 4,3 se no);
    margine circa 2,5 ore o circa 1 ora. Correzione dell'ora detta nelle tre righe: a batteria dalle 17:07:16 alle 17:43:03 (campo: potenza in ingresso
    nella sonda della corsa b/app_glm/pulita_300), non «più o meno dalle 17 alle 17:50». Le ore «17:50», «17:55», «17:58» scritte nei commenti di
    scegli_estensione_b.py, SCELTA_EST.json (regole), coda_globale4.sh e verifica_priorita.sh sono sbagliate allo stesso modo; valgono quelle di qui,
    prese dalle date dei file (i file congelati non si toccano).
  - 17:46 ESTENSIONE del livello B scelta e congelata prima di ogni corsa (strumenti/scegli_estensione_b.py 7795d724…, bancoE/SCELTA_EST.json
    45b7cb8f…, ora_scelta nel file): solo caratteristiche delle pagine e la verità di riferimento (la lettura dell'iPad del libro dice se la
    pagina ha parole lette: senza, la pagina non entra nelle misure del testo); il campione congelato non cambia. Motivo dei due strati: (1) le
    tre situazioni con meno di 20 pagine misurate nel livello B (tabelle 17, sommari e indici 18, figure e didascalie 13), portate a 24 col
    giro a turno fra i volumi nell'ordine dell'impronta, come il livello B (24 pagine); nessun volume manca nel livello B (55 su 55); (2) il
    resto fino a 192 pagine in proporzione alle pagine dei documenti nell'universo (168 pagine, 45 documenti; v04 21, v05 20, v30 12, v06 11),
    per stringere le stime pesate sul corpus, dove le 293 pagine erano 5 per documento qualunque fosse la grandezza. Blocchi di 24; l'estensione
    riportata è il prefisso di blocchi passati da tutte le vie del fulcro (GLM nell'app, Xiaomi-OCR-0 Q8, Surya, Apple con le due richieste,
    la via dell'app corretta con Apple; pulita e degradata); nessun blocco parte dopo le 6:15; gli altri modelli (Granite, varianti) solo dopo
    dots, se resta tempo. Costruita alle 17:47 (bancoE/MANIFESTO_EST.json 386a9507…, ricetta e seme del giro 1).
  - 17:49 nuova fila H da strumenti/coda_globale4.sh: la priorità si sceglie a ogni corsa (nice 0 dalle 23 alle 10 a Mac libero, cioè nessun
    uso da almeno 5 minuti, e senza PAUSA_MISURE; altrimenti nice 10); nessuna corsa parte dopo le 6:51 (le ultime tre ore al controllo
    semantico, alla revisione e al report); l'estensione prima di dots. Le misure della Parte 7 restano le prime della notte
    (misura_notte_globale.sh, invariato). La verifica «priorità bassa contro normale» si fa alle 23 con una pagina nei due modi.
  - 17:51 verifica della priorità (indicazione delle 17:41) armata: strumenti/verifica_priorita.sh parte alla fine dell'orchestratore della notte (dopo le misure della Parte 7), ricrea ATTESA_CODE, aspetta Mac libero; una pagina (G_v26_p453, la prima del sottoinsieme di GLM a piena precisione nella SCELTA, regola fissata prima di guardare) con la via GLM dell'app, cache vuota, quattro giri alternati nice 10, 0, 10, 0; poi toglie ATTESA_CODE. Senza powermetrics (servirebbe sudo) i core usati non si vedono: la conclusione sui core di efficienza resta dedotta dai tempi.
  - 17:49 verità dell'estensione (lettura dell'iPad di ognuna delle 192 pagine col testo): fila X, 8 secondi, uscita 0.
  - 18:08 PP-DocLayoutV3 sul livello A («se è veloce»: 0,16-0,44 s a pagina nel giro 2, T18/§ 23.6): coda_globale5.sh a_ppdl3_libri, libro per libro, in fila L dopo la fila di oggi (attesa dello script 99948).
  - 18:16 rumore udibile, seconda correzione dalla verifica a mano (20 pagine × 4 configurazioni del § 25.3, campo): in 4 configurazioni-pagina (via GLM dell'app) 7 asterischi a inizio riga usati come punto elenco, che la pagina non ha e che VoiceOver pronuncia già a «Nessuno», non stavano in nessuna classe (R2 dichiarava solo l'enfasi; R3 esclude la punteggiatura comune): R2 ora comprende i punti elenco «*» e «+» a inizio riga (il trattino tace a «Alcuni»). rumore.py c8bb2d90…; ricalcolato il banco; il livello B si calcola dopo.
  - 18:43 confronto_g.py: ricampionamento riscritto con numpy (stesso metodo: 10.000 ricampionamenti delle pagine, 2.000 per la stima pesata, seme fisso 20261119; generatore di numpy invece di random di Python): 8 secondi invece di 7 minuti, stessi valori puntuali; intervalli dello stesso ordine. Motivo: col calcolo in puro Python le corse finali dell'analisi si sarebbero sovrapposte alle misure della notte (che chiedono il Mac libero).
  - 18:46 fila H da coda_globale6.sh (script 4 fermato durante Xiaomi sulla pulita, che continua come orfana): ordine nuovo: Granite pulita, GLM a piena precisione pulita (per la prova alla cieca prima delle 23), vere, ruotate, Apple e varianti pulita, GLM piena e Apple degradata (corte), attesa delle 23; dopo le misure della notte, a priorità normale: GLM nell'app degradata, lettori degradata, varianti degradata, estensione a blocchi, dots sulle vere solo se parte prima delle 6:00, altri modelli dell'estensione.
  - 18:49 campione semantico delle ruotate fissato prima delle corse sulle ruotate: 4 per angolo nell'ordine dell'impronta (semantica/SEMANTICO_RUOTATE.json); più le 14 pagine vere con la verità.
  - 18:46 errore mio, corretto prima di ogni misura: combinazioni_g.py scriveva combinazioni anche con un ingresso mancante (il caricatore delle righe dà [None], non None; la struttura vuota non è None): 293 file di GLM su Heron per la degradata (GLM degradata non ancora corsa) e 77 di Xiaomi su egret-large (egret sulle scansioni non ancora corso), tolti con percorso letterale; ora l'osservazione mancante, [None] e la struttura mancante saltano la pagina. Le 293 combinazioni della pulita erano valide (ingressi tutti presenti) e restano.
  - 19:19 rumore udibile: R1 riportata anche senza i dollari soli, che a «Alcuni» tacciono (R1_dollari_muti in rumore_g.py, stesso ordine dei passi del contatore; il contatore rumore.py non cambia). Motivo: sulle pagine nuove la R1 della via di Apple (1,64 per mille) è quasi tutta dollari (1,61): il lettore di Apple legge «§» come «$».
  - 19:48 fila H di nuovo da coda_globale6.sh (script fermato durante GLM a piena precisione sulla pulita, che continua come orfana): Apple con le due richieste e varianti della pulita anticipate prima delle vere, per avere tutta la pulita del livello B prima delle 23 (le corse dei lettori vanno più piano del previsto per la contesa con la fila L: Surya 6,3 s a pagina, Xiaomi 8,6, Granite 5,5).
  - 19:57 confronto_g.py: le pagine in errore escono dal metro del testo (come nei giri 1 e 2, gli errori si dicono a parte); serve per GLM a piena precisione, che sul livello B gira sul sottoinsieme dichiarato di 60 pagine (le altre 233 risultano «in errore» perché senza uscita).
  - 19:57 prova alla cieca lanciata: 24 fascicoli (4 coppie × 6 pagine, COPPIE_CIECA.json 362056a2…, fissate alle 17:10), nomi neutri F01-F24 in ordine casuale col seme fisso, in una cartella isolata (banco_ocr/cieca_globale/fascicoli) lontana dalle chiavi (globale/semantica/chiavi/mappa_fascicoli.json 5f0b8ac3…); sotto-agente nuovo con le regole delle cartelle protette e la regola che i testi dei volumi restano nel laboratorio; giudica anche ciò che si sente.
  - 20:01 numeri_g.py: docling + egret-large sulle scansioni si misura anche nel testo (era solo struttura per una mia svista: sul banco del giro 2 il suo testo c'è, 2,82 per cento di parole perse).
  - 20:47 alimentatore di nuovo staccato alle 20:24 (campo: colonna «su_rete» della sonda, da Yes a No fra le 20:23:58 e le 20:24:24; batteria 80 % → 55 % alle 20:46, circa un punto al minuto sotto carico); avviso al maintainer nella conversazione (la notifica sul telefono non parte col terminale attivo). Le guardie restano: file ferme sotto il 25 % fra una corsa e l'altra, corse sospese sotto il 20 %, misure della notte rimandate a batteria sotto il 60 %.
  - 20:49 a batteria (52 %): sospesa con SIGSTOP la corsa della fila L (struttura dei documenti di Apple, livello A, libro v19; processi 19206 19207 , in registri/L_SOSPESA.pids) per lasciare la batteria ai lettori delle pagine vere in fila H; si riprende con SIGCONT al ritorno dell'alimentatore (la guardia della batteria non la conosce).
  - 20:49 armato strumenti/riprendi_L.sh: riprende la corsa sospesa della fila L appena torna l'alimentatore (anche perché l'orchestratore della notte aspetta che nessuna corsa sia in corso).
  - 20:50 a batteria: la via di Apple sulle 72 pagine ruotate, prima e dopo la correzione, in fila X (coda_globale7.sh r_app_apple; leggera), perché le ruotate in fila H rischiano di non partire se l'alimentatore non torna.
  - 20:55 a batteria (45 %): sospesa con SIGSTOP anche la corsa in volo della fila H (Granite sulle vere; registri/H_SOSPESA.pids): se la batteria si scarica il Mac va a dormire e si perde la notte (Parte 7, degradata, estensione), che vale più dei 20 minuti di calcolo rimasti. strumenti/riprendi_tutto.sh (al posto di riprendi_L.sh) riprende H e L appena torna l'alimentatore.
  - 20:55 correzione di una mia frase prima di scriverla nel repo: il banco ha 4 pagine col riquadro di ritaglio spostato (v26, origine 31,2 punti; 3 fra le 34 con verità per blocchi), non zero.
  - 20:57 alimentatore di nuovo attaccato (vedi la sonda della corsa c/granite); riprese da sole alle 20:55:37 le corse sospese di H (Granite sulle vere) e di L (struttura dei documenti di Apple, v19), riprendi_tutto.sh finito. Pausa: L dalle 20:49, H dalle 20:53.
  - 20:57 LIMITE del livello B, dichiarato dopo averlo visto nei numeri (campo): sulle pagine nuove le vie dell'app portano nel flusso il 67-69 % delle testatine (banco 20-21 %), i lettori da soli il 15-17 % come sul banco; ogni pagina nuova è un documento di una pagina e la catena riconosce testatine e piè dalla ripetizione fra le pagine (dedotto: senza ripetizione non le toglie; GLM senza la guardia stretta, che toglie testatine per conto suo, 15 %). La misura delle testatine nel flusso delle vie dell'app sul livello B non si confronta col banco; ne risentono anche le parole plausibili inventate delle vie dell'app (testatine lette che la verità non conta). Le parole perse no.
  - 22:24 TROVATO e dichiarato: zsh abbassa di 5 la priorità dei lavori lanciati in sottofondo (opzione BG_NICE): le mie code e l'orchestratore girano a nice 5, quindi le corse di qualità di questo giro sono girate a nice 15 (non 10), e le misure dell'orchestratore della notte sarebbero girate a nice 5 (non 0). Effetto solo sui tempi delle corse di qualità (indicativi), non sulle misure di qualità. Da qui l'orchestratore e la fila H si lanciano da bash, che non aggiunge niente: misure a nice 0, corse di qualità a nice 0 nella finestra libera.
  - 22:1x indicazione del maintainer: Mac libero da subito fino alle 10, misure della Parte 7 appena finito il lavoro in corso, corse di qualità a priorità normale, stesse condizioni della notte (un solo modello pesante alla volta, carico basso verificato prima di ogni misura, file di pausa, carico annotato). Orchestratore misura_notte_globale2.sh (finestra da subito, verifica della priorità dopo il riposo), fila H da coda_globale8.sh (nice 0 nella finestra a Mac libero, nessuna attesa delle 23).
  - 22:28 misure della Parte 7 lanciate alle 22:28 (orchestratore 2 a nice 0, ATTESA_CODE creato alle 22:28:19) ma il Mac è di nuovo a batteria (54 % alle 22:28): per la regola della notte le misure si rimandano finché si è a batteria sotto il 60 % (riprova ogni 5 minuti); detto al maintainer.
  - 22:29 ora esatta del terzo distacco: 22:03:42 (campo: sonda della corsa r/granite, «su_rete» da Yes a No); l'indicazione del maintainer è arrivata dopo (22:1x). A batteria le misure della notte (circa 2,5 ore a pieno carico) non arriverebbero in fondo: si aspetta l'alimentatore.
  - 23:17 verifica della priorità fatta (22:52-22:54): nessuna differenza fra nice 10 e nice 0 a Mac libero (8,0-8,3 s di GLM a pagina); vedi appunti_parte4.
  - 23:48 ERRORE MIO, corretto: dalle 23:38 le misure erano bloccate (la fila T delle corse lunghe aspettava ATTESA_CODE, che crea l'orchestratore stesso; nel giro 2 le misure passavano da script senza quell'attesa). Fermati la fila T in attesa (68569, nessuna corsa partita) e l'orchestratore 2 (11604); ATTESA_CODE resta (file H e L ferme); orchestratore 3 (misura_notte_globale3.sh) con la fila T da coda_globale9.sh, che non aspetta ATTESA_CODE; corse lunghe a nice 0 fisso. Persi 20 minuti di finestra. Il riposo vero è il consumo del sistema (SystemLoad) 4.624 mW di media; i 56.847 mW scritti dalla coda erano la potenza in ingresso con la batteria in carica (67 → 71 %).
  - 04:20 revisione indipendente lanciata (sotto-agente nuovo, sola lettura, con le regole delle cartelle protette e dei testi dei volumi) sul ramo a e6a721a e sui dati grezzi, con la lista del brief; l'estensione dopo, sullo stesso filo.
  - 04:59 CORREZIONI DOPO LA REVISIONE INDIPENDENTE (25 rilievi: 1 grave, 7 medi, 17 minori; § 43). (1) Stime pesate sul corpus: dove una
    pagina pesa oltre un quinto del numeratore pesato, la T23 lo dice e dà la stima senza quella pagina (GLM grezzo pulita 3,23, senza la
    pagina del codice 2,05; docling ed egret 1,84 e 1,76, senza una pagina di v27 1,25 e 1,17); le conclusioni sul corpus si rifanno col
    livello B e l'estensione insieme. (2) Il metodo del § 25.1 diceva 4 pagine per documento; la scelta del livello B (16:25) è stata fatta con 5
    (valore di serie dello strumento): cambio non dichiarato, dichiarato ora; e la riga delle 16:24 sbagliava i documenti senza pagine nuove:
    sono v01, v03 e v11 (v02 ne ha 3, v10 2). (3) La riga sull'alimentatore staccato «fra le 16:47 e le 17:09» va letta 17:07:16-17:43:03
    (sonda). (4) La divisione di R3 in udibile e muto (18:25, rumore_g.py) non aveva una riga: eccola. (5) Riposo della notte: 4,9 W di mediana,
    4,6 di media (sono la stessa misura). (6) La verità delle pagine vere è stata trascritta con l'aiuto della bozza di un solo lettore (Apple),
    non di più modelli come diceva il metodo: possibile vantaggio per Apple, attenuato dalla verifica alla cieca. (7) Righe di Apple e
    «struttura dei documenti» usano la stessa richiesta sulla stessa immagine ma divergono su 9 pagine nuove (2,91 contro 2,75 per cento):
    corsa di visiontesto fatta alle 19:55 con l'altra fila occupata; non rifatta. (8) L'officina delle misure «dopo» (129639cf…) è stata
    compilata alle 16:24:32 dai sorgenti di c670d34 più le modifiche non ancora salvate: i quattro file della correzione hanno l'ultima modifica
    alle 16:21-16:22 e sono identici a cbb1eb3 (campo: git diff cbb1eb3 vuoto per quei file). (9) I pesi usano le pagine dell'universo fuori dal
    banco (non «le pagine con testo»); la stima pesata di GLM a piena precisione sul suo sottoinsieme di 60 pagine non è una stima del corpus.
    (10) I passi della notte presi dal giro 2 hanno scritto in banco_ocr/uscite/notte e in banco_ocr/registri, fuori da globale/ (cartelle
    nuove, nulla sovrascritto). (11) La regola del verdetto del banco per la prova alla cieca è stata scritta dopo la fine del giudice e prima
    delle chiavi. (12) Nei PDF misti le pagine col testo restano nello spazio non ruotato e quelle lette nello spazio mostrato: due convenzioni
    nella stessa estrazione (nel corpus non capita; residuo). (13) PP-DocLayoutV3 a Mac libero: 5 secondi per le 12 pagine del sottoinsieme
    fisso, avvio compreso (non era nella T29).
  - 06:43 estensione completata (8 blocchi, 96 corse con uscita 0, 03:50-06:33); analizzata separata (E) e insieme al livello B (BE): § 35.1.
  - 06:5x SECONDA PASSATA DELLA REVISIONE (18 chiusi, 7 in parte, nessuno aperto): ritocchi fatti (T23 rigenerata col segno della pagina più
    pesante e la base del banco a 179 pagine; frasi 1, 8, 9; 44 pagine dei codici nell'estensione; contesa sulla scheda grafica «dedotta»). Il
    margine «pari entro un decimo di punto» per le differenze vicine a zero (frase 5) è un'aggiunta fatta DOPO aver visto i numeri: dichiarata
    qui. Le 20 pagine nuove del livello B con la verità vuota (sommari e colophon non letti dall'iPad) restano nel campione ma non entrano nelle
    misure del testo.
<!-- G3S10:fine -->

## 11. Parte 1 — Il check-up degli strumenti (campo, 2026-11-19)

### 11.1 Versioni: installata contro ultima pubblicata

| modello | dove | installata | ultima pubblicata (fonte, consultata il 2026-11-19) | misurata con |
|---|---|---|---|---|
| Lettura del testo di Apple (nell'app su macOS 26 e successivi: righe di `RecognizeDocumentsRequest`, revisione 1, opzioni predefinite; `VNRecognizeTextRequest` solo come ripiego; in docling: `VNRecognizeTextRequest` via ocrmac; § 10) | sistema, app | macOS 27.0.1 (26A434) | nessun aggiornamento di macOS offerto (`softwareupdate --list`) | macOS 27.0.1 |
| Struttura dei documenti di Apple (`RecognizeDocumentsRequest`, revisione 1) | sistema, app | macOS 27.0.1 | idem | macOS 27.0.1 |
| Heron in Core ML fp32 + porto Swift | app (modulo condiviso) | pesi `docling-layout-heron`, sha256 `00333a43…` | stesso file alla revisione corrente `8f39ad3c` (ultima modifica 2026-02-09, API di Hugging Face) | modulo dell'app a `738342d` |
| Ordine di lettura di docling (porto Swift) | app | porto di docling-ibm-models 3.13.3 | docling 2.150.1 ha spostato il predittore dentro docling e lo ha riscritto in larga parte (746 → 1.360 righe, campo: diff dei sorgenti) | porto a `738342d` |
| docling | banco (Triple Take) | 2.103.0 (il catalogo dell'app dice 2.133.0) | 2.150.1 del 2026-11-14 (PyPI) | **2.150.1** in un ambiente nuovo; 2.103.0 sul sottoinsieme |
| Surya | banco (Triple Take) | surya-ocr 0.20.0 con i pesi Surya 2 (2026-05-27; il catalogo dice 0.22.1) | surya-ocr 0.24.0 del 2026-11-13 con i pesi **Surya 2.5** (`datalab-to/surya-ocr-2.5-gguf`, revisione `eb78671a` del 2026-10-29) | **0.24.0 / Surya 2.5**; 0.20.0 / Surya 2 sul sottoinsieme |
| GLM-OCR nella forma dell'app | app | `ggml-org/GLM-OCR-GGUF` revisione `65a42de1` (2026-03-10), Q8_0 + proiettore, llama.cpp b11429 (2026-10-05) | stessa revisione: è anche l'ultima pubblicata; llama.cpp: b12527 (2026-11-18), release «Latest» v1.0.0 = b12359 (2026-11-13) | revisione del catalogo, invariata; Q8_0 anche con llama.cpp v1.0.0 sul sottoinsieme |
| GLM-OCR a piena precisione | banco | mai installato | `zai-org/GLM-OCR` revisione `2e85a628` (2026-09-11): pesi invariati da maggio (stesso sha256 `a16eb0de…`), cambiati solo configurazione e tokenizzatore dopo la conversione GGUF | **transformers 5.23.0 + torch 2.15.0, bf16 su MPS: gira sul Mac** |
| Granite Docling 258M | laboratorio OCR Lab | GGUF f16 `ggml-org/granite-docling-258M-GGUF` (2025-10-05), llama.cpp brew 9620 (2026-06-13) | stessi pesi (ultimi); originale `ibm-granite/granite-docling-258M` del 2025-09-23 | stessi pesi con **llama.cpp v1.0.0** compilato dai sorgenti al tag |
| Marker | mai provato | — | marker-pdf 2.2.0 del 2026-11-12 (PyPI), con surya-ocr 0.23.0 (pesi Surya 2.5) e indra-ocr 1.1.2 (pesi `datalab-to/indra-ocr` v1.1.0) | **2.2.0** in un ambiente nuovo |

Installazioni (campo): uv 0.13.9, cmake 4.4.5 e ninja 1.13.2 da PyPI con impronte verificate; quattro ambienti nuovi con uv (che
verifica gli sha256 dell'indice); llama.cpp v1.0.0 compilato dai sorgenti al tag (commit `b1b770d`) senza l'interfaccia web (la
compilazione predefinita scarica dal web un pacchetto dell'interfaccia e fallisce se l'elenco dei file non torna: spenta con
`LLAMA_USE_PREBUILT_UI=OFF`). Pesi scaricati a revisione fissata e verificati contro lo sha256 pubblicato da Hugging Face: GLM-OCR
ufficiale (2,65 GB), Surya 2.5 GGUF (1,18 GB + Q8_0 0,63 GB + proiettore 0,21 GB), Indra (circa 0,1 GB), Heron e TableFormer di docling
(alla revisione `v2.3.0` che docling 2.150.1 chiede). Il font di Marker (14,7 MB) viene dal suo indirizzo ufficiale, senza impronta
pubblicata: sha256 registrato nel laboratorio.

### 11.2 Rete durante le prove (campo)

Ogni motore gira sotto `sandbox-exec` con la rete esterna negata, con la sonda passiva per processo. **Marker all'avvio tenta di
scaricare un font da `models.datalab.to`** (il recinto lo blocca; senza il font in locale Marker si ferma con un errore di
connessione); docling 2.150.1 installa i client di servizi remoti (Anthropic, Google GenAI) fra le dipendenze, senza usarli nelle corse
(zero connessioni). Nelle prove sulla pagina libera e in tutte le 72 corse: zero byte verso l'esterno per tutti i motori (per la prima corsa della
misura diagnostica il verdetto è stato ricalcolato sui dati grezzi della sonda, perché il criterio che riconosce i processi del motore
non conosceva ancora il nome dello strumento nuovo: 2 processi, zero byte).

### 11.3 Licenze (fonte: schede e file di licenza originali, consultati il 2026-11-19)

| modello | codice | pesi | uso commerciale e clausole |
|---|---|---|---|
| Lettura del testo e struttura dei documenti di Apple | sistema | sistema | inclusi in macOS, alle condizioni di Apple |
| Heron (docling-layout-heron) | — | Apache-2.0 (scheda Hugging Face) | libero, con attribuzione e testo di licenza (l'app li porta accanto al modello) |
| docling | MIT (PyPI) | Heron Apache-2.0; TableFormer (`docling-models`) Apache-2.0 e CDLA-Permissive-2.0 | libero |
| GLM-OCR | MIT | MIT (scheda `zai-org/GLM-OCR`) | libero; la scheda avverte che la catena completa del suo SDK usa PP-DocLayoutV3 (Apache-2.0) |
| Granite Docling | Apache-2.0 | Apache-2.0 | libero |
| Surya | Apache-2.0 (surya-ocr 0.24.0, PyPI) | **OpenRAIL-M modificata** (file LICENSE dei pesi Surya 2.5) | vietato l'uso commerciale a chi ha avuto oltre 5 milioni di dollari di ricavi o di finanziamenti, salvo uso personale o di ricerca, e a chi offre prodotti concorrenti dell'editore; **condivisione allo stesso modo anche sulle uscite** (art. 8) |
| Marker | Apache-2.0 (marker-pdf 2.2.0, PyPI) | eredita i pesi di Surya 2.5 e di Indra, entrambi con la stessa OpenRAIL-M modificata (file LICENSE confrontati: identici salvo spazi) | il codice è libero, ma Marker non funziona senza quei pesi: ne eredita i limiti commerciali, la clausola di concorrenza e la condivisione delle uscite |
| llama.cpp | MIT | — | libero |
| transformers, torch | Apache-2.0, BSD-3 | — | liberi |

### 11.4 Modelli nuovi da provare nel giro 2 (fonte: API di Hugging Face, elenchi per tendenza e per scaricamenti, 2026-11-19; non installati)

Ordinati per promessa per questo progetto (italiano giuridico, locale sul Mac, licenza compatibile con lo store, peso):

1. **docling-layout-egret** (medium, large, xlarge; Apache-2.0; il large ha 31 milioni di parametri): i modelli d'impaginazione nuovi
   di docling, già selezionabili in docling 2.150.1; stessa famiglia di Heron, quindi presumibilmente convertibili in Core ML con la
   stessa via (dedotto). Candidato diretto per il ruolo della struttura.
2. **Xiaomi-OCR-0** (0,87 miliardi di parametri, Apache-2.0, su base Qwen3.5-0.8B; esiste un GGUF della comunità): stessa taglia di
   GLM-OCR, licenza libera; candidato per la lettura delle scansioni via llama.cpp.
3. **MiniCPM-OCR-1.0** (1,3 miliardi, Apache-2.0, GGUF ufficiale dell'editore): dichiara inglese e cinese.
4. **Unlimited-OCR-2** di Baidu (3,3 miliardi, MIT; GGUF della comunità; il modello OCR più scaricato del mese): più pesante.
5. **PP-DocLayoutV3** (Apache-2.0): il modello d'impaginazione che l'SDK di GLM-OCR usa; confronto naturale con Heron.
6. **Falcon-OCR** (0,27 miliardi, Apache-2.0): piccolissimo; supporto dei motori da verificare.
7. **DeepSeek-OCR-2** (3,4 miliardi, Apache-2.0) e **Qianfan-OCR** di Baidu (4,7 miliardi, Apache-2.0): grandi.
8. **dots.ocr** (3 miliardi, MIT): impaginazione e testo insieme.
9. **chandra-ocr-2** di Datalab (5,3 miliardi): stessa OpenRAIL modificata di Surya, quindi meno adatto.
10. **jina-ocr-v1** (3,4 miliardi): CC-BY-NC-4.0, uso non commerciale: escluso dal prodotto, al più riferimento.

### 11.5 Carico stimato e dimensione del banco (dedotto dalle prove brevi, campo)

Tempi per pagina a caldo misurati sulla pagina libera e nelle misure note: lettura di Apple nell'app 0,3 s; GLM nell'app 10,6-10,9 s
(il modello si carica a ogni pagina); GLM a piena precisione 6-10 s (bf16, MPS); Surya 2.5 circa 6 s a pagina con 8 richieste in
parallelo (Surya 2 era 12-51 s); Granite Docling 4,1-4,3 s; Marker «auto» circa 0,5 s; docling 0,3-0,5 s (la prima pagina con la
lettura di Apple paga 23 s di avvio); struttura di Apple 0,2-0,4 s; Heron nell'app 0,04 s. Con 185 pagine, due scansioni ciascuna, e
la cache di GLM sui 139 campioni contigui, il calcolo stimato è di circa 3,5-4 ore in tutto, comprese seconde corse e versioni vecchie:
entro le cinque ore, quindi il banco tiene tutte le 185 pagine. Calcolo effettivo (campo): la coda è andata dalle 00:53:38 alle
04:42:02, 3 ore e 48 minuti con le seconde corse, le versioni, la misura diagnostica e i controlli, più 4 minuti di misura a riposo.

## 12. Parte 2 — Il banco comune (campo)

Congelato il 2026-11-19 alle 00:46 (ora del file), prima di qualunque corsa sulle pagine del banco: `banco/MANIFESTO.json` del laboratorio,
**sha256 `0e7feec28a4458b4a89e0e9b423963b686631a060f8fc147e8351296100d1f82`**. 52 documenti, **185 pagine**, ognuna in tre forme:

| gruppo | documenti | pagine | da dove | verità di struttura |
|---|---|---|---|---|
| A | 6 campioni contigui | 139 | il banco delle scansioni costruite del giro precedente, al byte (impronte riverificate): v26 (20, manuale con molte note), v04 (20, codice a due colonne), v03 (40, dispensa monotipografica), documento di studio «ignoto_c» (20), v28 (20, rivista con tabelle), v01 (19, libro breve intero) | titoli e note della lettura dell'iPad; risorse visive dell'iPad per le tabelle |
| B | 34 pagine singole | 34 | le pagine della fase 20, legate al volume d'origine per testo identico: v04, v05, v07, v11, v19, v22, v24, v26, v28, v30, v34, v36, v38, v44, v45 | **verità per blocchi** della fase 20 (Code contro la pagina stampata) |
| C | 12 pagine singole | 12 | situazioni scarse, scelte nell'ordine dell'impronta sha256 fra le candidate trovate in automatico: figure e didascalie (v29, 3), sommari e indici (v30, 3), glosse a margine (v26, 3; v30, 1), DeJure (v09, 2) | lettura dell'iPad |

Situazioni (automatiche dalla forma col testo, definizioni nel file `strumenti/caratteristiche.py` del laboratorio; congelate con
sha256 `cfccd719…` prima di leggere qualunque uscita): margini stretti 86 pagine; testatine o piè 109 (in maiuscoletto 14, indicativa);
due colonne 20; glosse a margine 26; note dense 20, note presenti 66; richiami in apice 50; tabelle riconosciute dal livello di testo 4
(indicativa; le tabelle della verità dell'iPad sono di più, si contano a parte); figure o didascalie 17 (indicativa); elenchi 15
(indicativa); maiuscoletto 19 (indicativa); corsivi 116; titoli 129, su più livelli 36; sommari e indici 6 (indicativa); codici 26;
pagine dense (oltre 3.500 caratteri) 54; pagine rade (sotto 1.200) 58. Caratteristiche delle scansioni: pulita 300 dpi JPEG 90,
degradata 200 dpi con rotazione 0,4-1 grado, sfocatura e rumore (la rotazione di ogni pagina non è registrata).

**Campione del controllo semantico** (congelato con sha256 `c77e87cf…`): al più 5 pagine per situazione nell'ordine dell'impronta
dell'identificativo, 37 pagine distinte; si aggiungono le pagine anomale che le misure segnaleranno.

**Sottoinsieme fisso** (ripetibilità e tempi): 12 pagine, la prima e quella di mezzo di ciascun campione contiguo.

**Affidabilità della verità dei titoli per volume** (campo; segnalibri del PDF d'origine che cadono sulle pagine del banco, ritrovati fra
i titoli della lettura dell'iPad): v19 3 su 3, v24 4 su 8, v30 1 su 1, v04 0 su 1, v29 0 su 2; gli altri volumi non hanno segnalibri su
quelle pagine: **non misurato** con questa verità. Per le 34 pagine del gruppo B vale la verità per blocchi della fase 20, indipendente
dall'app. Testatine e piè: verità geometrica (righe di almeno due parole nelle fasce alta e bassa), non confrontata con la progressione
del folio in questo giro (non misurato).

## 13. Parte 3 — Le corse (campo)

<!-- CORSE:inizio -->
Matrice delle corse (compito per forma): **fatto**; **n.a.** = non applicabile (il modello non sa fare quel compito o non legge quella
forma); **non misurato** = poteva, ma non è stato misurato in questo giro (col motivo).

| modello (versione misurata) | lettura del testo, scansione pulita | lettura del testo, degradata | struttura, PDF col testo | struttura, pulita | struttura, degradata | seconda corsa (sottoinsieme) |
|---|---|---|---|---|---|---|
| App: lettura dell'iPad e del Mac (catena a `738342d`) | — (sul PDF col testo è la verità) | — | fatto (pagina e volume intero) | — | — | non serve (deterministica) |
| App: Apple + Heron (scansioni) | fatto | fatto | — | fatto | fatto | fatto |
| App: GLM Q8 + guardia + Heron (scansioni) | fatto (GLM dal vivo sulle 46 pagine singole, dalla cache del giro precedente sui 139 campioni) | fatto | — | fatto | fatto | fatto (GLM dal vivo); GLM Q8 anche con llama-server v1.0.0 come riferimento della versione di llama.cpp |
| Heron nell'app (modulo condiviso) | n.a. | n.a. | fatto | fatto (dentro la via Apple) | fatto | fatto |
| GLM-OCR a piena precisione (transformers, bf16, decodifica dell'app) | fatto (rifatto dopo la correzione del § 10) | fatto | n.a. (solo immagini; nessuna struttura) | n.a. salvo i titoli in markdown | idem | fatto, e decodifica ufficiale (nessuna penalità) |
| Surya 2.5 (surya-ocr 0.24.0) | fatto | fatto | n.a. (solo immagini) | fatto | fatto | fatto; Surya 2 (0.20.0) come riferimento |
| Marker 2.2.0 (modo «auto») | fatto | fatto | fatto | fatto | fatto | fatto; modo «accurate» a parte |
| Granite Docling (llama.cpp v1.0.0) | fatto | fatto | n.a. (solo immagini) | fatto | fatto | fatto |
| docling 2.150.1 (lettore di Apple per le scansioni; 5 pagine rifatte dopo la correzione dello strumento, § 10) | fatto | fatto | fatto | fatto | fatto | fatto; 2.103.0 come riferimento solo sulla forma col testo (l'ambiente di Triple Take non ha il lettore di Apple per le scansioni, e non si modifica) |
| Struttura dei documenti di Apple | fatto (corsa rifatta, § 10) | fatto | fatto (resa del PDF) | fatto | fatto | fatto |
| Lettore di Apple sull'immagine dell'app, sei varianti (misura diagnostica aggiunta, § 10; fuori dalle tabelle principali) | fatto | fatto | n.a. | n.a. | n.a. | non serve |
| Controllo di determinismo di docling (due corse sui documenti interi, PDF col testo) | n.a. | n.a. | fatto | n.a. | n.a. | — |

| corsa | inizio | fine | secondi | uscita | priorità (nice) | carico all'avvio | byte esterni in / out | impronta di picco (GB) | RSS di picco dei processi del motore (GB) | scheda grafica, mediana % | altro lavoro del laboratorio in parallelo (secondi con almeno il 20 % di processore) | nota |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| verita__ipad_738342d | 00:53:38 | 00:53:46 | 5 | 0 | 10 | 1,52 | 0 / 0 | 0,49 | 0,42 | 27 | 0 |  |
| app_mac__738342d | 00:53:47 | 00:53:54 | 4 | 0 | 10 | 1,44 | 0 / 0 | 0,49 | 0,18 | 0 | 0 |  |
| heron_app__738342d | 00:53:55 | 00:54:17 | 19 | 0 | 10 | 1,61 | 0 / 0 | 0,00 | 0,37 | 77 | 0 |  |
| docling__2.150.1/testo | 00:54:18 | 00:55:11 | 50 | 0 | 10 | 2,65 | 0 / 0 | 4,44 | 2,61 | 0 | 0 |  |
| docling__2.150.1/pulita_300 | 00:55:12 | 00:56:25 | 70 | 0 | 10 | 2,26 | 0 / 0 | 4,28 | 2,09 | 2 | 0 |  |
| docling__2.150.1/degradata_200 | 00:56:26 | 00:57:59 | 90 | 0 | 10 | 2,30 | 0 / 0 | 4,11 | 2,01 | 0 | 0 |  |
| apple_doc__macos27.0.1/testo | 00:58:00 | 00:59:28 | 85 | 0 | 10 | 2,13 | 0 / 0 | 0,32 | 0,38 | 0 | 0 | testo parziale per circa un quarto d'ora (§ 10): sostituita da apple_doc_bis |
| apple_doc__macos27.0.1/pulita_300 | 00:59:29 | 01:00:11 | 39 | 0 | 10 | 2,09 | 0 / 0 | 0,31 | 0,42 | 0 | 3 | testo parziale per circa un quarto d'ora (§ 10): sostituita da apple_doc_bis |
| apple_doc__macos27.0.1/degradata_200 | 01:00:12 | 01:00:55 | 40 | 0 | 10 | 1,94 | 0 / 0 | 0,26 | 0,41 | 0 | 0 | testo parziale per circa un quarto d'ora (§ 10): sostituita da apple_doc_bis |
| app_apple_v5__738342d/pulita_300 | 01:00:56 | 01:02:01 | 62 | 0 | 10 | 1,58 | 0 / 0 | 0,71 | 0,75 | 77 | 1 |  |
| app_apple_v5__738342d/degradata_200 | 01:02:02 | 01:03:04 | 59 | 0 | 10 | 1,45 | 0 / 0 | 0,66 | 0,76 | 77 | 1 |  |
| marker__2.2.0/testo | 01:03:05 | 01:03:37 | 29 | 0 | 10 | 2,47 | 0 / 0 | 1,87 | 2,07 | 0 | 22 |  |
| marker__2.2.0/pulita_300 | 01:03:38 | 01:04:23 | 42 | 0 | 10 | 3,29 | 0 / 0 | 2,42 | 2,35 | 0 | 5 |  |
| marker__2.2.0/degradata_200 | 01:04:24 | 01:05:08 | 41 | 0 | 10 | 4,00 | 0 / 0 | 2,57 | 2,43 | 0 | 0 |  |
| app_glm_v2__738342d/pulita_300 | 01:05:09 | 01:14:21 | 549 | 0 | 10 | 3,37 | 0 / 0 | 1,98 | 2,94 | 98 | 114 |  |
| app_glm_v2__738342d/degradata_200 | 01:14:22 | 01:23:47 | 562 | 0 | 10 | 1,37 | 0 / 0 | 1,96 | 2,89 | 98 | 427 |  |
| glm_hf__2e85a628/pulita_300 | 01:23:48 | 01:42:36 | 1125 | 143 | 10 | 3,15 | 0 / 0 | — | — | — | — | interrotta a mano: penalità di ripetizione su tutto il contesto (§ 10); uscite tenute a parte, rifatta nella seconda coda |
| glm_hf__2e85a628/degradata_200 | 01:42:37 | 02:17:28 | 2088 | 0 | 10 | 1,41 | 0 / 0 | 5,34 | 1,44 | 82 | 81 |  |
| surya__0.24.0/pulita_300 | 02:17:29 | 02:29:07 | 695 | 0 | 10 | 1,22 | 0 / 0 | 3,16 | 9,98 | 92 | 192 |  |
| surya__0.24.0/degradata_200 | 02:29:08 | 02:40:39 | 687 | 0 | 10 | 2,13 | 0 / 0 | 3,29 | 12,56 | 92 | 17 |  |
| granite__llama1.0.0/pulita_300 | 02:40:40 | 02:51:41 | 657 | 0 | 10 | 1,64 | 0 / 0 | 0,65 | 9,43 | 63 | 23 |  |
| granite__llama1.0.0/degradata_200 | 02:51:42 | 03:03:24 | 699 | 0 | 10 | 3,54 | 0 / 0 | 0,52 | 9,42 | 63 | 8 |  |
| apple_doc_bis__macos27.0.1/testo | 03:03:34 | 03:04:42 | 65 | 0 | 10 | 3,38 | 0 / 0 | 0,33 | 0,46 | 0 | 19 |  |
| apple_doc_bis__macos27.0.1/pulita_300 | 03:04:43 | 03:05:29 | 43 | 0 | 10 | 3,11 | 0 / 0 | 0,29 | 0,71 | 0 | 0 |  |
| apple_doc_bis__macos27.0.1/degradata_200 | 03:05:31 | 03:06:17 | 44 | 0 | 10 | 2,42 | 0 / 0 | 0,27 | 0,65 | 0 | 0 |  |
| docling_fix__2.150.1/testo | 03:06:18 | 03:06:40 | 19 | 0 | 10 | 2,48 | 0 / 0 | 3,72 | — | 0 | 16 | 5 pagine con indice o sommario rifatte dopo la correzione dello strumento (§ 10) |
| docling_fix__2.150.1/pulita_300 | 03:06:41 | 03:06:53 | 8 | 0 | 10 | 2,32 | 0 / 0 | 2,39 | — | 0 | 7 | 5 pagine con indice o sommario rifatte dopo la correzione dello strumento (§ 10) |
| docling_fix__2.150.1/degradata_200 | 03:06:54 | 03:07:06 | 8 | 0 | 10 | 2,19 | 0 / 0 | 2,39 | — | 3 | 7 | 5 pagine con indice o sommario rifatte dopo la correzione dello strumento (§ 10) |
| glm_hf__2e85a628/pulita_300 | 03:07:07 | 03:42:01 | 2091 | 0 | 10 | 2,15 | 0 / 0 | 5,46 | 1,58 | 82 | 53 |  |
| rip2/app_apple_v5/pulita_300 | 03:42:02 | 03:42:11 | 6 | 0 | 0 | 0,66 | 0 / 0 | 0,49 | 0,46 | 71 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/app_apple_v5/degradata_200 | 03:42:12 | 03:42:20 | 5 | 0 | 0 | 1,00 | 0 / 0 | 0,51 | 0,49 | 75 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/app_glm_v2/pulita_300 | 03:42:21 | 03:44:24 | 120 | 0 | 0 | 1,08 | 0 / 0 | 1,90 | 2,72 | 98 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/app_glm_v2/degradata_200 | 03:44:26 | 03:46:29 | 119 | 0 | 0 | 0,92 | 0 / 0 | 1,90 | 2,71 | 98 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/glm_hf/pulita_300 | 03:46:30 | 03:48:56 | 143 | 0 | 0 | 0,89 | 0 / 0 | 4,85 | 0,97 | 83 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/glm_hf/degradata_200 | 03:48:57 | 03:51:24 | 144 | 0 | 0 | 0,75 | 0 / 0 | 4,86 | 0,97 | 83 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/surya/pulita_300 | 03:51:25 | 03:52:30 | 62 | 0 | 0 | 1,17 | 0 / 0 | 0,48 | 4,69 | 88 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/surya/degradata_200 | 03:52:31 | 03:53:46 | 72 | 0 | 0 | 1,81 | 0 / 0 | 0,61 | 4,96 | 90 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/granite/pulita_300 | 03:53:47 | 03:54:39 | 49 | 0 | 0 | 1,91 | 0 / 0 | 0,18 | 1,92 | 60 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/granite/degradata_200 | 03:54:40 | 03:55:34 | 51 | 0 | 0 | 2,30 | 0 / 0 | 0,18 | 1,95 | 70 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/docling/testo | 03:55:35 | 03:55:43 | 5 | 0 | 0 | 2,76 | 0 / 0 | 2,13 | 1,01 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/docling/pulita_300 | 03:55:44 | 03:55:55 | 8 | 0 | 0 | 2,86 | 0 / 0 | 2,41 | 1,29 | 40 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/docling/degradata_200 | 03:55:56 | 03:56:08 | 9 | 0 | 0 | 2,65 | 0 / 0 | 2,38 | 1,26 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/marker/testo | 03:56:09 | 03:56:18 | 6 | 0 | 0 | 2,42 | 0 / 0 | 1,06 | 1,17 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/marker/pulita_300 | 03:56:19 | 03:56:28 | 5 | 0 | 0 | 2,12 | 0 / 0 | 1,30 | 1,42 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/marker/degradata_200 | 03:56:29 | 03:56:37 | 5 | 0 | 0 | 2,17 | 0 / 0 | 1,43 | 1,54 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/apple_doc/testo | 03:56:38 | 03:56:44 | 3 | 0 | 0 | 2,31 | 0 / 0 | 0,28 | 0,20 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/apple_doc/pulita_300 | 03:56:45 | 03:56:51 | 3 | 0 | 0 | 2,04 | 0 / 0 | 0,21 | 0,30 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/apple_doc/degradata_200 | 03:56:52 | 03:56:58 | 3 | 0 | 0 | 1,95 | 0 / 0 | 0,21 | 0,28 | 0 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| rip2/heron | 03:56:59 | 03:57:06 | 4 | 0 | 0 | 1,81 | 0 / 0 | 0,00 | 0,34 | 38 | 0 | seconda corsa del sottoinsieme fisso, priorità normale |
| ver/glm_hf_decodifica_ufficiale/pulita_300 | 03:57:07 | 03:59:04 | 114 | 0 | 10 | 1,82 | 0 / 0 | 4,85 | 0,96 | 100 | 0 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/glm_hf_decodifica_ufficiale/degradata_200 | 03:59:05 | 04:01:13 | 125 | 0 | 10 | 1,50 | 0 / 0 | 4,86 | 0,97 | 100 | 10 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/docling_2.103.0/testo | 04:01:14 | 04:01:25 | 8 | 0 | 10 | 1,57 | 0 / 0 | 2,01 | 0,92 | 0 | 0 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/glm_q8_llama1.0.0/pulita_300 | 04:01:26 | 04:03:43 | 134 | 0 | 10 | 1,44 | 0 / 0 | 0,20 | 5,89 | 99 | 0 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/glm_q8_llama1.0.0/degradata_200 | 04:03:44 | 04:05:57 | 130 | 0 | 10 | 1,43 | 0 / 0 | 0,14 | 5,88 | 99 | 0 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/marker_2.2.0_accurate/pulita_300 | 04:05:58 | 04:08:20 | 139 | 0 | 10 | 1,61 | 0 / 0 | 0,63 | 5,30 | 89 | 2 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/marker_2.2.0_accurate/degradata_200 | 04:08:21 | 04:10:39 | 135 | 0 | 10 | 2,50 | 0 / 0 | 0,61 | 5,30 | 93 | 0 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/surya_0.20.0/pulita_300 | 04:10:40 | 04:20:37 | 594 | 0 | 10 | 2,50 | 0 / 0 | 1,14 | 8,04 | 70 | 0 | versione o decodifica di riferimento, sottoinsieme fisso |
| ver/surya_0.20.0/degradata_200 | 04:20:38 | 04:27:33 | 412 | 0 | 10 | 1,22 | 0 / 0 | 1,04 | 7,00 | 70 | 3 | versione o decodifica di riferimento, sottoinsieme fisso |
| diag/apple_predefinito/pulita_300 | 04:28:02 | 04:29:13 | 68 | 0 | 10 | 1,18 | 0 / 0 | 0,30 | 0,44 | 0 | 0 |  |
| diag/apple_predefinito/degradata_200 | 04:29:14 | 04:30:01 | 43 | 0 | 10 | 2,07 | 0 / 0 | 0,31 | 0,41 | 0 | 0 |  |
| diag/apple_italiano/pulita_300 | 04:30:02 | 04:30:42 | 37 | 0 | 10 | 1,99 | 0 / 0 | 0,28 | 0,36 | 0 | 0 |  |
| diag/apple_italiano/degradata_200 | 04:30:43 | 04:31:22 | 36 | 0 | 10 | 2,54 | 0 / 0 | 0,39 | 0,36 | 0 | 0 |  |
| diag/apple_classico/pulita_300 | 04:31:23 | 04:31:53 | 27 | 0 | 10 | 2,01 | 0 / 0 | 1,30 | 1,32 | 0 | 0 |  |
| diag/apple_classico/degradata_200 | 04:31:54 | 04:32:23 | 26 | 0 | 10 | 1,72 | 0 / 0 | 1,31 | 1,34 | 0 | 0 |  |
| diag/apple_classico216/pulita_300 | 04:32:24 | 04:32:54 | 27 | 0 | 10 | 1,61 | 0 / 0 | 1,20 | 1,28 | 0 | 0 |  |
| diag/apple_classico216/degradata_200 | 04:32:55 | 04:33:24 | 26 | 0 | 10 | 1,85 | 0 / 0 | 1,19 | 1,21 | 0 | 0 |  |
| ctrl/docling_doc_intero_1/testo | 04:33:27 | 04:34:02 | 32 | 0 | 10 | 2,04 | 0 / 0 | 3,72 | 1,75 | 0 | 0 |  |
| ctrl/docling_doc_intero_2/testo | 04:34:03 | 04:34:36 | 30 | 0 | 10 | 2,36 | 0 / 0 | 3,72 | 1,76 | 0 | 0 |  |
| diag/apple_classico_it/pulita_300 | 04:35:58 | 04:36:29 | 28 | 0 | 10 | 1,33 | 0 / 0 | 1,30 | 1,35 | 0 | 0 |  |
| diag/apple_classico_it/degradata_200 | 04:36:30 | 04:36:59 | 25 | 0 | 10 | 1,96 | 0 / 0 | 1,31 | 1,33 | 0 | 0 |  |
| diag/apple_classico216rgb/pulita_300 | 04:41:00 | 04:41:32 | 29 | 0 | 10 | 1,38 | 0 / 0 | 2,99 | 3,38 | 0 | 0 |  |
| diag/apple_classico216rgb/degradata_200 | 04:41:33 | 04:42:02 | 26 | 0 | 10 | 1,31 | 0 / 0 | 2,97 | 3,20 | 0 | 0 |  |

72 corse, byte esterni totali in 0 / out 0, uscite diverse da 0: 1
<!-- CORSE:fine -->

## 14. Parte 4 — Le misure

Due avvertenze per leggere le tabelle. **Due metri del testo**: la T1 conta le parole per documento (l'insieme di parole del documento
intero), la T4 e i §§ 16.4-16.5 per pagina, appaiate; per le righe grezze di Apple, per esempio, le lettere sbagliate sono 0,73 per cento
nel primo e 0,45 nel secondo. **Caselle indicative** (meno di 20 pagine, § 6.6): nella T2 i tipi rari (glosse 11 blocchi su 3 pagine,
voci d'indice su 2, figure su 3, tutte di v34, sommari su 2, tabelle e didascalie su 2); nella T3 le tabelle (6 pagine) e le didascalie (3);
tutta la T5 e i confronti di versione del § 16.5 (12 pagine, circa 4.800 parole); le 10 pagine dense di H2 (tre volumi, 6 pagine di v11).

<!-- TABELLE:inizio -->
### Tabella T1 — Lettura del testo: 179 pagine (le 185 meno le 6 di v11, verità non affidabile), insieme di parole per documento (§ 6.1; plausibili «senza figure» = senza le pagine con figure, tabelle o didascalie, § 15.4)

| configurazione | pagine (in errore / vuote) | lettere sbagliate % | cifre sbagliate % | parole perse % | parole inventate ‰ | di cui plausibili (n; ‰) | plausibili senza figure (n; ‰) | mediana per pagina: lettere % / perse % |
|---|---|---|---|---|---|---|---|---|
| App, lettura dell'iPad (PDF col testo), testo | 185 (0 / 35) | 0,00 | 0,00 | 0,00 | 0,0 | 0; 0,00 | 0; 0,00 | 0,000 / 0,00 |
| docling 2.150.1 (banco), testo | 185 (0 / 6) | 0,03 | 0,37 | 0,36 | 0,7 | 18; 0,31 | 10; 0,18 | 0,000 / 0,00 |
| Marker 2.2 (banco), testo | 185 (19 / 19) | 0,09 | 0,70 | 11,67 | 12,8 | 67; 1,15 | 49; 0,88 | 0,000 / 1,35 |
| App: Apple + Heron (scansione), pulita | 185 (0 / 11) | 0,37 | 0,83 | 5,57 | 6,6 | 165; 2,82 | 116; 2,08 | 0,076 / 1,52 |
| App: Apple + Heron (scansione), degradata | 185 (0 / 10) | 0,38 | 0,91 | 4,71 | 6,1 | 158; 2,70 | 103; 1,84 | 0,077 / 1,38 |
| App: GLM + guardia + Heron (scansione), pulita | 185 (0 / 11) | 0,20 | 0,49 | 5,19 | 5,4 | 121; 2,07 | 77; 1,38 | 0,048 / 0,83 |
| App: GLM + guardia + Heron (scansione), degradata | 185 (0 / 9) | 0,24 | 0,60 | 4,35 | 5,2 | 119; 2,03 | 69; 1,24 | 0,061 / 0,78 |
| Apple, righe grezze (dell'app), pulita | 185 (0 / 1) | 0,73 | 1,05 | 2,66 | 8,5 | 219; 3,74 | 164; 2,94 | 0,231 / 3,27 |
| Apple, righe grezze (dell'app), degradata | 185 (0 / 1) | 0,71 | 1,03 | 2,60 | 7,7 | 213; 3,64 | 143; 2,56 | 0,239 / 3,28 |
| GLM Q8 grezzo (motore dell'app), pulita | 185 (0 / 0) | 0,09 | 0,45 | 1,09 | 2,5 | 32; 0,55 | 27; 0,48 | 0,041 / 1,01 |
| GLM Q8 grezzo (motore dell'app), degradata | 185 (0 / 0) | 0,10 | 0,35 | 1,01 | 2,7 | 39; 0,67 | 30; 0,54 | 0,045 / 1,11 |
| GLM piena precisione (banco), pulita | 185 (0 / 0) | 0,09 | 0,40 | 1,07 | 2,3 | 20; 0,34 | 13; 0,23 | 0,047 / 1,00 |
| GLM piena precisione (banco), degradata | 185 (0 / 0) | 0,09 | 0,36 | 1,11 | 2,8 | 44; 0,75 | 31; 0,56 | 0,047 / 1,00 |
| Surya 2.5 (banco), pulita | 185 (0 / 0) | 0,06 | 0,40 | 0,29 | 3,8 | 69; 1,18 | 39; 0,70 | 0,000 / 0,18 |
| Surya 2.5 (banco), degradata | 185 (0 / 0) | 0,06 | 0,43 | 0,28 | 3,7 | 67; 1,15 | 37; 0,66 | 0,000 / 0,19 |
| Marker 2.2 (banco), pulita | 185 (19 / 19) | 0,11 | 1,91 | 11,85 | 14,4 | 112; 1,91 | 85; 1,52 | 0,034 / 1,86 |
| Marker 2.2 (banco), degradata | 185 (19 / 19) | 0,15 | 1,92 | 11,90 | 17,2 | 117; 2,00 | 89; 1,59 | 0,041 / 1,71 |
| Granite Docling (llama.cpp), pulita | 185 (0 / 0) | 0,85 | 0,62 | 3,27 | 6,0 | 149; 2,55 | 110; 1,97 | 0,479 / 1,35 |
| Granite Docling (llama.cpp), degradata | 185 (0 / 0) | 1,44 | 1,09 | 4,93 | 10,9 | 271; 4,63 | 230; 4,12 | 0,721 / 3,71 |
| docling 2.150.1 (banco), pulita | 185 (0 / 6) | 0,12 | 0,84 | 1,92 | 5,1 | 116; 1,98 | 85; 1,52 | 0,045 / 0,91 |
| docling 2.150.1 (banco), degradata | 185 (0 / 13) | 0,17 | 1,25 | 1,16 | 5,4 | 126; 2,15 | 100; 1,79 | 0,073 / 1,17 |
| Struttura dei documenti di Apple, pulita | 185 (0 / 1) | 0,77 | 1,08 | 2,65 | 8,3 | 228; 3,90 | 175; 3,13 | 0,235 / 3,34 |
| Struttura dei documenti di Apple, degradata | 185 (0 / 1) | 0,73 | 1,05 | 2,67 | 7,6 | 202; 3,45 | 142; 2,54 | 0,238 / 3,30 |

Continuità col giro del 2026-11-18 (stessi 139 campioni, parole di `confronta.py` senza la correzione del § 10):

| configurazione | lettere % | cifre % | perse % | inventate ‰ | plausibili |
|---|---|---|---|---|---|
| App: Apple + Heron (scansione), pulita | 0,45 | 1,78 | 6,59 | 5,7 | 97 |
| App: Apple + Heron (scansione), degradata | 0,45 | 2,13 | 5,48 | 5,6 | 87 |
| App: GLM + guardia + Heron (scansione), pulita | 0,21 | 0,59 | 6,15 | 4,3 | 58 |
| App: GLM + guardia + Heron (scansione), degradata | 0,26 | 0,86 | 5,12 | 4,5 | 54 |
| GLM Q8 grezzo (motore dell'app), pulita | 0,07 | 0,49 | 0,38 | 3,0 | 24 |
| GLM Q8 grezzo (motore dell'app), degradata | 0,08 | 0,38 | 0,39 | 3,1 | 27 |

### Tabella T2 — Struttura sulle 34 pagine con verità per blocchi (metro della fase 20): trovati / blocchi del tipo

| configurazione | corpo | titolo | nota | didascalia | tabella | figura | testatina | piè | glossa | voce d'indice | sommario | ordine (tau medio) | inventati |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Heron nell'app (PDF col testo), testo | 126/134 | 22/47 | 41/76 | 2/2 | 2/2 | 4/4 | 18/24 | 25/38 | 0/11 | 4/7 | 3/3 | 0,968 | 67 |
| docling 2.150.1 (banco), testo | 126/134 | 23/47 | 41/76 | 2/2 | 2/2 | 4/4 | 15/24 | 25/38 | 0/11 | 4/7 | 3/3 | 0,978 | 73 |
| docling 2.103.0 (fase 20), testo | 124/134 | 23/47 | 43/76 | 2/2 | 2/2 | 4/4 | 15/24 | 21/38 | 0/11 | 4/7 | 3/3 | 0,993 | 66 |
| Marker 2.2 (banco), testo | 128/134 | 26/47 | 42/76 | 2/2 | 2/2 | 0/4 | 12/24 | 25/38 | 0/11 | 7/7 | 3/3 | 0,942 | 43 |
| Struttura dei documenti di Apple, testo | 132/134 | 0/47 | 0/76 | 0/2 | 1/2 | 0/4 | 0/24 | 0/38 | 0/11 | 7/7 | 2/3 | 0,969 | 222 |
| Heron nell'app (immagine), pulita | 132/134 | 22/47 | 42/76 | 2/2 | 2/2 | 2/4 | 13/24 | 29/38 | 0/11 | 5/7 | 3/3 | 0,950 | 65 |
| docling 2.150.1 (banco), pulita | 127/134 | 23/47 | 41/76 | 2/2 | 2/2 | 4/4 | 13/24 | 27/38 | 0/11 | 6/7 | 3/3 | 0,959 | 60 |
| Surya 2.5 (banco), pulita | 134/134 | 30/47 | 21/76 | 2/2 | 2/2 | 3/4 | 17/24 | 32/38 | 0/11 | 7/7 | 3/3 | 0,938 | 56 |
| Marker 2.2 (banco), pulita | 127/134 | 27/47 | 42/76 | 1/2 | 2/2 | 0/4 | 13/24 | 21/38 | 0/11 | 7/7 | 3/3 | 0,945 | 42 |
| Granite Docling (llama.cpp), pulita | 133/134 | 24/47 | 21/76 | 0/2 | 2/2 | 4/4 | 13/24 | 21/38 | 0/11 | 2/7 | 2/3 | 0,989 | 77 |
| Struttura dei documenti di Apple, pulita | 129/134 | 0/47 | 0/76 | 0/2 | 1/2 | 0/4 | 0/24 | 0/38 | 0/11 | 7/7 | 3/3 | 0,972 | 230 |
| Heron nell'app (immagine), degradata | 134/134 | 20/47 | 37/76 | 2/2 | 1/2 | 0/4 | 14/24 | 26/38 | 0/11 | 6/7 | 3/3 | 0,927 | 68 |
| docling 2.150.1 (banco), degradata | 126/134 | 22/47 | 39/76 | 2/2 | 1/2 | 4/4 | 14/24 | 29/38 | 0/11 | 6/7 | 3/3 | 0,981 | 86 |
| Surya 2.5 (banco), degradata | 134/134 | 29/47 | 32/76 | 2/2 | 2/2 | 3/4 | 17/24 | 31/38 | 0/11 | 7/7 | 3/3 | 0,948 | 53 |
| Marker 2.2 (banco), degradata | 130/134 | 25/47 | 42/76 | 1/2 | 2/2 | 0/4 | 14/24 | 19/38 | 0/11 | 7/7 | 2/3 | 0,947 | 40 |
| Granite Docling (llama.cpp), degradata | 131/134 | 24/47 | 16/76 | 0/2 | 2/2 | 4/4 | 14/24 | 18/38 | 0/11 | 3/7 | 3/3 | 0,979 | 72 |
| Struttura dei documenti di Apple, degradata | 133/134 | 0/47 | 0/76 | 0/2 | 1/2 | 0/4 | 0/24 | 0/38 | 0/11 | 7/7 | 3/3 | 0,971 | 225 |
| App: Apple + Heron (scansione), pulita | 96/134 | 14/47 | 26/76 | 0/2 | 0/2 | 0/4 | 4/24 | 13/38 | 8/11 | 7/7 | 2/3 | 0,884 | 89 |
| App: GLM + guardia + Heron (scansione), pulita | 96/134 | 15/47 | 27/76 | 0/2 | 0/2 | 0/4 | 4/24 | 13/38 | 7/11 | 6/7 | 2/3 | 0,862 | 87 |
| app_ipad_vol, testo | 97/134 | 22/47 | 39/76 | 0/2 | 1/2 | 1/4 | 10/24 | 21/38 | 10/11 | 5/7 | 3/3 | 0,809 | 35 |

### Tabella T3 — Che cosa arriva all'orecchio, 185 pagine (titoli e note contro la lettura dell'iPad del libro; § 6.3)

| configurazione | titoli raggiungibili trovati / veri (in più) | note trovate / vere | note agganciate al richiamo | tabelle riconosciute / vere | didascalie riconosciute / righe di didascalia | testatine e piè nel flusso / righe | richiami in apice letti / veri | ordine sulle due colonne (in ordine / ritrovati) |
|---|---|---|---|---|---|---|---|---|
| app_ipad_vol, testo | 80/80 (0) | 267/267 | 210 | 19/19 | 0/5 | 39/333 | 158/211 | 241/260 |
| App, lettura dell'iPad (PDF col testo), testo | 59/80 (32) | 201/267 | 175 | 19/19 | 0/5 | 75/333 | 161/211 | 240/260 |
| docling 2.150.1 (banco), testo | 53/80 (90) | 198/267 | 25 | 19/19 | 5/5 | 39/333 | 188/211 | 205/231 |
| Marker 2.2 (banco), testo | 36/80 (73) | 194/267 | 14 | 19/19 | 0/5 | 43/333 | 166/211 | 232/260 |
| Heron nell'app (PDF col testo), testo | 40/80 (100) | 196/267 | 9 | 19/19 | 5/5 | 135/333 | 181/211 | 0/0 |
| App: Apple + Heron (scansione), pulita | 31/80 (101) | 186/267 | 35 | 0/19 | 0/5 | 58/333 | 9/211 | 185/210 |
| App: Apple + Heron (scansione), degradata | 31/80 (91) | 199/267 | 23 | 0/19 | 0/5 | 70/333 | 15/211 | 179/212 |
| App: GLM + guardia + Heron (scansione), pulita | 31/80 (99) | 186/267 | 35 | 0/19 | 0/5 | 62/333 | 112/211 | 185/212 |
| App: GLM + guardia + Heron (scansione), degradata | 31/80 (94) | 200/267 | 25 | 0/19 | 0/5 | 75/333 | 123/211 | 200/234 |
| Heron nell'app (immagine), pulita | 49/80 (91) | 200/267 | 16 | 19/19 | 5/5 | 41/333 | 9/211 | 228/252 |
| GLM Q8 grezzo (motore dell'app), pulita | 0/80 (0) | 0/267 | 0 | 19/19 | 0/5 | 56/333 | 132/211 | 234/260 |
| GLM piena precisione (banco), pulita | 0/80 (0) | 0/267 | 0 | 19/19 | 0/5 | 54/333 | 134/211 | 233/259 |
| GLM piena precisione (banco), degradata | 0/80 (0) | 0/267 | 0 | 19/19 | 0/5 | 55/333 | 119/211 | 236/260 |
| Surya 2.5 (banco), pulita | 51/80 (115) | 180/267 | 15 | 19/19 | 5/5 | 46/333 | 196/211 | 232/256 |
| Surya 2.5 (banco), degradata | 58/80 (89) | 190/267 | 15 | 19/19 | 5/5 | 46/333 | 195/211 | 232/257 |
| Marker 2.2 (banco), pulita | 36/80 (60) | 197/267 | 12 | 19/19 | 0/5 | 40/333 | 92/211 | 231/258 |
| Marker 2.2 (banco), degradata | 35/80 (64) | 196/267 | 11 | 19/19 | 0/5 | 42/333 | 83/211 | 231/259 |
| Granite Docling (llama.cpp), pulita | 52/80 (66) | 171/267 | 10 | 16/19 | 0/5 | 54/333 | 178/211 | 224/252 |
| Granite Docling (llama.cpp), degradata | 52/80 (56) | 138/267 | 5 | 19/19 | 0/5 | 46/333 | 133/211 | 220/247 |
| docling 2.150.1 (banco), pulita | 48/80 (84) | 197/267 | 23 | 19/19 | 5/5 | 42/333 | 51/211 | 202/229 |
| docling 2.150.1 (banco), degradata | 44/80 (84) | 198/267 | 16 | 19/19 | 5/5 | 40/333 | 38/211 | 211/235 |
| Struttura dei documenti di Apple, pulita | 0/80 (0) | 0/267 | 0 | 17/19 | 0/5 | 195/333 | 13/211 | 230/257 |

### Tabella T4 — Confronti appaiati sulle stesse pagine (differenza A − B, intervallo al 95 % per ricampionamento delle pagine)

| confronto | pagine | lettere % (A; B; diff [IC]) | cifre % | parole perse % | plausibili ‰ |
|---|---|---|---|---|---|
| GLM a piena precisione (banco) contro GLM nell'app (forma dell'app) | 179 | 0,10; 0,13; -0,02 [-0,06, 0,01] | 0,21; 0,30; -0,09 [-0,22, 0,03] | 2,22; 6,02; -3,80 [-6,52, -1,40] | 0,34; 2,05; -1,71 [-2,32, -1,17] |
| idem, scansione degradata | 179 | 0,10; 0,18; -0,07 [-0,12, -0,03] | 0,19; 0,34; -0,15 [-0,32, 0,04] | 2,25; 5,30; -3,05 [-5,65, -0,84] | 0,75; 1,98; -1,23 [-2,04, -0,33] |
| GLM piena precisione contro GLM Q8 dell'app, grezzi (solo compressione e motore) | 179 | 0,10; 0,10; 0,01 [-0,00, 0,02] | 0,21; 0,21; 0,00 [-0,10, 0,09] | 2,22; 2,25; -0,02 [-0,17, 0,10] | 0,34; 0,56; -0,22 [-0,68, 0,03] |
| idem, degradata | 179 | 0,10; 0,10; 0,00 [-0,01, 0,01] | 0,19; 0,19; 0,00 [-0,05, 0,05] | 2,25; 2,15; 0,10 [-0,02, 0,28] | 0,75; 0,67; 0,09 [-0,06, 0,30] |
| docling (banco, lettore di Apple dentro docling) contro Apple con Heron nell'app | 179 | 0,12; 0,26; -0,14 [-0,21, -0,08] | 0,57; 0,73; -0,15 [-0,38, 0,07] | 3,37; 6,44; -3,07 [-5,76, -0,14] | 1,98; 2,80; -0,82 [-1,41, -0,23] |
| idem, degradata | 179 | 0,14; 0,28; -0,14 [-0,20, -0,08] | 0,90; 0,66; 0,25 [0,00, 0,50] | 2,44; 5,66; -3,23 [-5,20, -1,47] | 2,22; 2,63; -0,41 [-1,11, 0,25] |
| Surya 2.5 (banco) contro GLM + Heron nell'app | 179 | 0,07; 0,13; -0,05 [-0,09, -0,02] | 0,40; 0,30; 0,09 [-0,23, 0,44] | 1,31; 6,02; -4,71 [-7,36, -2,38] | 1,18; 2,05; -0,87 [-1,40, -0,37] |
| idem, degradata | 179 | 0,07; 0,18; -0,10 [-0,15, -0,06] | 0,43; 0,34; 0,09 [-0,20, 0,41] | 1,30; 5,30; -4,00 [-6,52, -1,83] | 1,15; 1,98; -0,84 [-1,38, -0,32] |
| Marker (banco) contro GLM + Heron nell'app | 160 | 0,15; 0,14; 0,01 [-0,04, 0,06] | 1,74; 0,33; 1,42 [0,85, 1,99] | 2,72; 6,70; -3,98 [-6,94, -1,29] | 2,12; 2,23; -0,11 [-0,76, 0,52] |
| idem, degradata | 160 | 0,17; 0,19; -0,03 [-0,09, 0,03] | 1,92; 0,34; 1,58 [1,00, 2,21] | 2,80; 5,88; -3,08 [-5,94, -0,61] | 2,20; 2,18; 0,02 [-0,69, 0,73] |
| H3: lettore di Apple contro GLM, grezzi | 179 | 0,45; 0,10; 0,36 [0,27, 0,45] | 0,94; 0,21; 0,73 [0,43, 1,03] | 4,14; 2,25; 1,90 [1,41, 2,35] | 3,80; 0,56; 3,23 [2,38, 4,08] |
| H3, degradata | 179 | 0,47; 0,10; 0,37 [0,28, 0,46] | 0,77; 0,19; 0,59 [0,26, 0,93] | 3,99; 2,15; 1,84 [1,40, 2,27] | 3,54; 0,67; 2,87 [1,89, 3,84] |
| H3 nell'app: Apple con Heron contro GLM con la guardia | 179 | 0,26; 0,13; 0,13 [0,08, 0,19] | 0,73; 0,30; 0,42 [0,19, 0,65] | 6,44; 6,02; 0,42 [0,26, 0,58] | 2,80; 2,05; 0,75 [0,43, 1,09] |
| H3 nell'app, degradata | 179 | 0,28; 0,18; 0,11 [0,06, 0,15] | 0,66; 0,34; 0,32 [0,11, 0,54] | 5,66; 5,30; 0,37 [-0,57, 1,34] | 2,63; 1,98; 0,65 [0,32, 1,02] |

| confronto di struttura (34 pagine, quota trovata %) | corpo | titoli | note | testatine | piè |
|---|---|---|---|---|---|
| H1: Heron nell'app contro docling 2.150.1, PDF col testo | 94,0 contro 94,0 [0,0, 0,0] | 46,8 contro 48,9 [-10,9, 8,3] | 53,9 contro 53,9 [-6,6, 7,1] | 75,0 contro 62,5 [0,0, 25,9] | 65,8 contro 65,8 [-7,7, 7,7] |
| H1 sulle scansioni pulite | 98,5 contro 94,8 [0,0, 7,4] | 46,8 contro 48,9 [-13,2, 6,7] | 55,3 contro 53,9 [-3,9, 8,1] | 54,2 contro 54,2 [0,0, 0,0] | 76,3 contro 71,1 [-8,9, 20,6] |
| H1 sulle scansioni degradate | 100,0 contro 94,0 [2,4, 10,0] | 42,6 contro 46,8 [-12,0, 0,0] | 48,7 contro 51,3 [-5,8, 0,0] | 58,3 contro 58,3 [0,0, 0,0] | 68,4 contro 76,3 [-22,0, 4,7] |
| versioni: docling 2.150.1 contro 2.103.0 | 94,0 contro 92,5 [0,0, 5,1] | 48,9 contro 48,9 [-6,2, 6,1] | 53,9 contro 56,6 [-15,9, 6,5] | 62,5 contro 62,5 [0,0, 0,0] | 65,8 contro 55,3 [2,4, 21,4] |

### Tabella T5 — Ripetibilità: seconda corsa sul sottoinsieme fisso (12 pagine), contro la prima

| modello, forma | pagine confrontabili | uscite identiche al carattere | sequenza delle etichette identica | somiglianza minima | secondi a pagina, mediana: prima corsa (priorità bassa) / seconda (normale) | seconda corsa: durata intera in s (12 pagine, avvio compreso), ora, carico a 1 minuto all'avvio |
|---|---|---|---|---|---|---|
| glm_hf, pulita_300 | 12/12 | 12 | 12 | 1,0000 | 12,27 / 12,26 | 142,9, 03:46:30, 0,89 (nice 0) |
| glm_hf, degradata_200 | 12/12 | 12 | 12 | 1,0000 | 11,89 / 11,84 | 144,1, 03:48:57, 0,75 (nice 0) |
| granite, pulita_300 | 12/12 | 12 | 12 | 1,0000 | 4,47 / 4,53 | 48,9, 03:53:47, 1,91 (nice 0) |
| granite, degradata_200 | 12/12 | 12 | 12 | 1,0000 | 4,47 / 4,46 | 50,9, 03:54:40, 2,30 (nice 0) |
| surya, pulita_300 | 12/12 | 12 | 12 | 1,0000 | — / — | 62,1, 03:51:25, 1,17 (nice 0) |
| surya, degradata_200 | 12/12 | 12 | 12 | 1,0000 | — / — | 71,9, 03:52:31, 1,81 (nice 0) |
| marker, testo | 10/12 | 10 | 10 | 1,0000 | — / — | 6,1, 03:56:09, 2,42 (nice 0) |
| marker, pulita_300 | 10/12 | 10 | 10 | 1,0000 | — / — | 5,4, 03:56:19, 2,12 (nice 0) |
| marker, degradata_200 | 10/12 | 10 | 10 | 1,0000 | — / — | 5,3, 03:56:29, 2,17 (nice 0) |
| docling, testo | 12/12 | 6 | 9 | 0,7081 | 0,11 / 0,06 | 4,8, 03:55:35, 2,76 (nice 0) |
| docling, pulita_300 | 12/12 | 6 | 9 | 0,7098 | 0,28 / 0,29 | 7,6, 03:55:44, 2,86 (nice 0) |
| docling, degradata_200 | 12/12 | 7 | 10 | 0,6999 | 0,36 / 0,40 | 8,4, 03:55:56, 2,65 (nice 0) |
| apple_doc, testo | 12/12 | 12 | 12 | 1,0000 | 0,26 / 0,25 | 2,8, 03:56:38, 2,31 (nice 0) |
| apple_doc, pulita_300 | 12/12 | 12 | 12 | 1,0000 | 0,22 / 0,24 | 3,0, 03:56:45, 2,04 (nice 0) |
| apple_doc, degradata_200 | 12/12 | 12 | 12 | 1,0000 | 0,21 / 0,23 | 3,0, 03:56:52, 1,95 (nice 0) |
| heron, testo | 12/12 | 12 | 12 | 1,0000 | 0,16 / 0,17 | 3,4, 03:56:59, 1,81 (nice 0) |
| app_glm_grezzo, pulita_300 | 12/12 | 12 | 12 | 1,0000 | 10,89 / 8,51 | 120,0, 03:42:21, 1,08 (nice 0) |
| app_glm_grezzo, degradata_200 | 12/12 | 12 | 12 | 1,0000 | 9,28 / 8,32 | 119,9, 03:44:26, 0,92 (nice 0) |
| app_apple_righe, pulita_300 | 12/12 | 12 | 12 | 1,0000 | 0,26 / 0,35 | 5,6, 03:42:02, 0,66 (nice 0) |
| app_apple_righe, degradata_200 | 12/12 | 12 | 12 | 1,0000 | 0,29 / 0,34 | 5,3, 03:42:12, 1,00 (nice 0) |

Note: le 12 pagine sono la prima e quella di mezzo dei 6 campioni contigui, quindi per la via GLM dell'app la prima corsa usa il testo e i tempi di GLM salvati dal giro precedente (§ 10): i suoi secondi a pagina non sono una misura di stanotte, la seconda corsa sì. Per docling le differenze fra le due corse vengono dalla pagina letta da sola contro il documento intero: due corse di docling sugli stessi documenti interi coincidono al carattere (§ 16.5). Surya e Marker non danno i tempi per pagina: conta la durata della corsa. Il carico a un minuto all'avvio porta ancora il motore precedente della coda; nessun altro lavoro pesante girava (15 nuclei).

### Tabella T6 — Ipotesi H4: parole perse per zona e posizione nella riga (%, arrotondate all'intero; i decimali nel § 16.4)

| lettore, forma | nota: fine riga | nota: sillabata a fine riga | nota: inizio riga | nota: interne | corpo: fine riga | corpo: sillabata | corpo: inizio | corpo: interne |
|---|---|---|---|---|---|---|---|---|
| apple_grezzo, pulita_300 | 9 | 96 | 34 | 8 | 8 | 75 | 8 | 5 |
| apple_grezzo, degradata_200 | 11 | 96 | 37 | 7 | 7 | 75 | 8 | 5 |
| glm_q8_grezzo, pulita_300 | 15 | 8 | 16 | 1 | 6 | 8 | 4 | 1 |
| glm_q8_grezzo, degradata_200 | 15 | 10 | 15 | 2 | 6 | 10 | 5 | 1 |
| glm_hf, pulita_300 | 15 | 10 | 16 | 1 | 6 | 8 | 4 | 1 |
| glm_hf, degradata_200 | 15 | 12 | 20 | 2 | 7 | 11 | 5 | 2 |
| app_apple, pulita_300 | 17 | 35 | 44 | 17 | 21 | 25 | 21 | 14 |
| app_glm, pulita_300 | 15 | 35 | 37 | 12 | 18 | 24 | 18 | 11 |
| docling, pulita_300 | 11 | 24 | 32 | 10 | 14 | 23 | 16 | 12 |
| marker, pulita_300 | 11 | 12 | 24 | 3 | 5 | 7 | 5 | 2 |
| surya, pulita_300 | 2 | 15 | 3 | 2 | 5 | 12 | 6 | 3 |
| granite, pulita_300 | 8 | 43 | 10 | 6 | 10 | 30 | 11 | 7 |

### Tabella T7 — Costi: tempo, memoria, carico (corse di qualità sul banco intero, priorità bassa, carico all'avvio nel § 13; le misure di tempo a priorità normale, sul sottoinsieme, sono nella T5)

| modello, forma | secondi a pagina (mediana; quartili) | pagine al minuto (corsa intera) | impronta di picco del processo (GB) | RSS di picco dei processi del motore (GB) | memoria grafica in uso, picco di sistema (GB) | processore, mediana % (100 = un nucleo) | scheda grafica, mediana % | potenza di sistema, mediana (W; solo corse di almeno 5 minuti) | energia sopra il riposo (J a pagina; riposo 4,3 W; idem) | altro lavoro del laboratorio in parallelo (% del tempo della corsa) | peso su disco |
|---|---|---|---|---|---|---|---|---|---|---|---|
| Heron nell'app (PDF col testo), testo | 0,04 (0,03–0,16) | 598,4 | 0,00 | 0,37 | 1,21 | 38 | 77 | non misurato | non misurato | 0 | 164 MB (Core ML fp32, incluso nell'app) |
| App: Apple + Heron (scansione), pulita | 0,28 (0,20–0,36) | 178,6 | 0,71 | 0,75 | 1,23 | 86 | 77 | non misurato | non misurato | 2 | 0 (sistema) + Heron 164 MB incluso nell'app |
| App: Apple + Heron (scansione), degradata | 0,27 (0,19–0,34) | 188,4 | 0,66 | 0,76 | 1,21 | 87 | 77 | non misurato | non misurato | 2 | 0 (sistema) + Heron 164 MB incluso nell'app |
| App: GLM + guardia + Heron (scansione), pulita | 9,47 (8,12–12,12) (nota) | non confrontabile (nota) | 1,98 | 2,94 | 3,94 | 6 | 98 | non confrontabile (nota) | non confrontabile (nota) | 21 | 1,43 GB (Q8_0 + proiettore) + Heron 164 MB |
| App: GLM + guardia + Heron (scansione), degradata | 9,51 (8,11–11,90) (nota) | non confrontabile (nota) | 1,96 | 2,89 | 4,44 | 4 | 98 | non confrontabile (nota) | non confrontabile (nota) | 76 | 1,43 GB (Q8_0 + proiettore) + Heron 164 MB |
| GLM piena precisione (banco), pulita | 11,01 (3,82–15,75) | 5,3 | 5,46 | 1,58 | 4,57 | 19 | 82 | 35 | 329,9 | 3 | 2,65 GB (bf16) + ambiente Python 1,0 GB |
| GLM piena precisione (banco), degradata | 11,06 (3,79–15,58) | 5,3 | 5,34 | 1,44 | 4,60 | 19 | 82 | 36 | 372,0 | 4 | 2,65 GB (bf16) + ambiente Python 1,0 GB |
| Surya 2.5 (banco), pulita | — (—–—) | 16,0 | 3,16 | 9,98 | 4,11 | 98 | 92 | 64 | 194,5 | 28 | 1,18 GB (Surya 2.5) + 0,21 GB proiettore + ambiente 0,1 GB + llama.cpp |
| Surya 2.5 (banco), degradata | — (—–—) | 16,2 | 3,29 | 12,56 | 4,09 | 90 | 92 | 64 | 189,9 | 2 | 1,18 GB (Surya 2.5) + 0,21 GB proiettore + ambiente 0,1 GB + llama.cpp |
| Marker 2.2 (banco), testo | — (—–—) | 391,4 | 1,87 | 2,07 | 0,65 | 271 | 0 | non misurato | non misurato | 78 | 0,1 GB (Indra) + font 15 MB + ambiente 1,2 GB |
| Marker 2.2 (banco), pulita | — (—–—) | 261,5 | 2,42 | 2,35 | 0,64 | 332 | 0 | non misurato | non misurato | 12 | 0,1 GB (Indra) + font 15 MB + ambiente 1,2 GB |
| Marker 2.2 (banco), degradata | — (—–—) | 273,6 | 2,57 | 2,43 | 0,65 | 386 | 0 | non misurato | non misurato | 0 | 0,1 GB (Indra) + font 15 MB + ambiente 1,2 GB |
| Granite Docling (llama.cpp), pulita | 3,29 (1,36–5,03) | 16,9 | 0,65 | 9,43 | 1,52 | 223 | 63 | 49 | 142,5 | 3 | 0,50 GB (f16 + proiettore) + llama.cpp |
| Granite Docling (llama.cpp), degradata | 3,41 (1,08–4,91) | 15,9 | 0,52 | 9,42 | 1,51 | 222 | 63 | 47 | 131,4 | 1 | 0,50 GB (f16 + proiettore) + llama.cpp |
| docling 2.150.1 (banco), testo | 0,06 (0,00–0,19) | 223,6 | 4,44 | 2,61 | 3,15 | 119 | 0 | non misurato | non misurato | 0 | 0,17 GB (Heron) + 0,21 GB (TableFormer) + ambiente 1,2 GB |
| docling 2.150.1 (banco), pulita | 0,26 (0,18–0,41) | 157,1 | 4,28 | 2,09 | 3,14 | 121 | 2 | non misurato | non misurato | 0 | 0,17 GB (Heron) + 0,21 GB (TableFormer) + ambiente 1,2 GB |
| docling 2.150.1 (banco), degradata | 0,33 (0,29–0,47) | 124,2 | 4,11 | 2,01 | 3,15 | 120 | 0 | non misurato | non misurato | 0 | 0,17 GB (Heron) + 0,21 GB (TableFormer) + ambiente 1,2 GB |
| Struttura dei documenti di Apple, testo | 0,20 (0,13–0,26) | 172,7 | 0,33 | 0,46 | 0,71 | 80 | 0 | non misurato | non misurato | 30 | 0 (sistema) |
| Struttura dei documenti di Apple, pulita | 0,22 (0,15–0,29) | 255,1 | 0,29 | 0,71 | 0,72 | 91 | 0 | non misurato | non misurato | 0 | 0 (sistema) |
| Struttura dei documenti di Apple, degradata | 0,22 (0,15–0,27) | 258,0 | 0,27 | 0,65 | 0,72 | 93 | 0 | non misurato | non misurato | 0 | 0 (sistema) |

Note: per la via GLM dell'app i secondi a pagina sono quelli registrati da GLM, dal vivo sulle 46 pagine singole e dal giro precedente sui 139 campioni contigui (§ 10); la corsa di stanotte ha fatto girare GLM solo su quelle 46 pagine, quindi la sua durata, le pagine al minuto, la potenza e l'energia non si confrontano con le altre righe: la misura di tempo pulita, con GLM dal vivo, è nella T5 (120 secondi per 12 pagine con tutta la catena). La memoria resta valida (picco), salvo la memoria grafica, che è di sistema. Durante alcune corse di qualità girava altro lavoro del laboratorio (le analisi e, durante la via GLM dell'app, la lettura dei volumi interi: § 10): la colonna «altro lavoro» dice per quale parte del tempo; dove è alta, tempi, potenza, energia e memoria grafica di quella riga sono da prendere con riserva (processore e memoria residente contano solo i processi della corsa). L'impronta di picco è quella del processo lanciato dalla coda: per Heron è la shell che lo lancia un documento alla volta (0,00), per Surya e Granite è il cliente Python, mentre il motore è llama-server, che conta nella colonna RSS e nella memoria grafica. La potenza è quella di sistema dalla telemetria della batteria, aggiornata circa una volta al minuto: per questo vale solo sulle corse di almeno 5 minuti; il riposo (4,3 W, mediana di 4 minuti con la sola sonda, alle 04:45) è sottratto nell'energia.
<!-- TABELLE:fine -->

## 15. Parte 5 — Il controllo semantico sulle coppie del fulcro (perimetro ridotto)

<!-- SEMANTICA:inizio -->
Pagine lette (immagine della pagina, verità, uscite), scelte con la regola del § 8: le pagine anomale segnalate dalle misure e un
campione delle situazioni pertinenti a ciascuna coppia. Giudizi pagina per pagina nel laboratorio (`semantica/giudizi_coppia*.jsonl`);
qui solo tipi, conteggi e cause.

### 15.1 Coppia 1 — docling al banco contro Heron nell'app (struttura)

8 pagine, 13 combinazioni pagina-forma per Heron e 11 per docling (indice a due colonne, glosse a margine in due trattati, frontespizio
con filigrana, apertura d'articolo di rivista, apertura di capitolo con sommario, pagina con grafico e didascalia, codice a due colonne).
Errori classificati da Code (somma sulle pagine lette): **Heron nell'app** fuori ordine 14, tipo sbagliato 19, storpiato 11, perso 10,
fuso 4, spezzato 4, testatina nel testo 5; **docling** tipo sbagliato 15, storpiato 10, fuori ordine 6, fuso 5, spezzato 4, testatina nel
testo 4, perso 3 (campo; conteggi di prima della prova alla cieca: dopo, per docling perso 4 e livello sbagliato 32 su una pagina
d'indice, come detto sotto).

Cause, nella pagina (campo):
- **Glosse a margine**: entrambi le chiamano «corpo» (lo stesso modello Heron, quindi lo stesso limite, già noto dalla fase 20) e le
  leggono tutte in testa alla pagina, staccate dal capoverso; sulla scansione docling in più fonde una riga di glossa col capoverso
  accanto, mentre l'app perde parole delle glosse in corpo piccolo (le legge Apple).
- **Ordine**: l'app sulla scansione mette il titolo e la nota d'apertura a tutta larghezza dopo la prima colonna, su una pagina d'indice
  a due colonne (l'ordine dell'app sulle scansioni lavora sulle sole rilevazioni del modello, senza le righe del PDF); sulla forma col
  testo il porto Swift dell'ordine inverte due capoversi su un'apertura di rivista con titolo su fascia scura e due voci di un elenco
  numerato, che docling 2.150.1 legge in ordine. È coerente con il fatto misurato nel § 11.1: il predittore dell'ordine di docling è
  stato riscritto dopo la versione portata in Swift.
- **Scansione rovinata**: sul frontespizio l'app fonde titolo e sottotitolo, legge due frammenti della filigrana diagonale e perde il logo
  come figura; docling fonde titolo e sottotitolo e legge la filigrana una volta.
- **Lettura dei segni**: sui numeri romani dei commi in maiuscoletto fra parentesi (codice a due colonne) sbagliano entrambi allo stesso
  modo, perché docling sulle scansioni usa lo stesso lettore di Apple: sulle scansioni ciò che li distingue è la colla (impaginazione,
  celle, ordine), non la lettura.
- **Testo invisibile del PDF**: su un'apertura di capitolo entrambi leggono una testatina che sta nel livello di testo ma non si vede sulla
  pagina (la scansione non ce l'ha).

**Prova contro l'autoinganno** (campo): un sotto-agente nuovo ha ricevuto 6 fascicoli anonimi (immagine della pagina e le due uscite
senza nome) e ha giudicato con la stessa tassonomia. **Sull'uscita migliore delle due l'accordo è di 6 su 6.** Sui tipi d'errore la
direzione coincide per fuori ordine (Heron peggio), tipo sbagliato (pari), fuso e spezzato (docling peggio) e storpiato (Heron peggio; il
revisore conta più fine, 58 contro 11). Due disaccordi, riletti e decisi: (1) **perso** in direzione opposta: il revisore conta come
perso il testo di un logo letto come figura e un asterisco di richiamo; deciso: per docling il testo del logo è davvero perso (la figura
non porta testo), +1; l'asterisco resta «storpiato»; (2) **livello sbagliato**, 32 per docling e 0 nei miei conteggi: sulla pagina
d'indice docling mette lemmi, sigle dei codici e voci tutti al livello 1, una gerarchia piatta; ha ragione il revisore, accolto (Heron
nell'app non dichiara livelli: non applicabile). Un terzo punto (3 «inventati» per Heron) riletto: sono numeri di nota in apice letti
come segni grafici, storpiati e non inventati.

### 15.2 Coppia 2 — GLM-OCR a piena precisione contro GLM-OCR nell'app (lettura del testo)

Pagine lette: cinque in tutto (§ 16.7), fra cui due del manuale con le glosse a margine destro (pulita) e una pagina densa del codice a
due colonne; le uscite
grezze di GLM a piena precisione e di GLM nell'app (Q8_0, stesso motore dell'app, prima della guardia) e la lettura finale dell'app.
- **Le due forme del modello leggono quasi allo stesso modo** (campo): sulle pagine guardate differiscono di una o due parole a
  pagina, in entrambe le direzioni (la piena precisione toglie un accento o aggiunge una sillaba; la forma compressa raddoppia una
  lettera o sbaglia un numero romano in maiuscoletto). Entrambe **non leggono le glosse a margine** (perso).
- **La trappola della decodifica** (campo): con la penalità di ripetizione applicata a tutto il contesto (com'è in transformers), la
  piena precisione su una pagina densa del codice ha scritto mezza pagina con le parole incollate e due caratteri cinesi al posto di una
  lettera; la forma dell'app (penalità sugli ultimi 64 token) è pulita. Corretta e rifatta (§ 10).
- **Nella lettura finale dell'app** le glosse tornano, perché la guardia tiene le righe di Apple dove GLM non ha nulla: ma Apple legge la
  riga del corpo e la riga della glossa accanto come una riga sola, così le parole della glossa finiscono in mezzo alla frase del corpo
  (fuso, con lettere storpiate). Causa nella pagina: glossa stretta allineata alle righe del corpo.

### 15.3 Coppia 3 — Surya e Marker contro la coppia GLM + Heron dell'app (testo e struttura)

Pagine lette per Marker (pulita), su sei della coppia: una pagina di rivista con note numerate a tre cifre e nomi con segni diacritici, un'appendice
con due tabelle, una pagina di manuale con glosse e titolo di paragrafo.
- **Note e diacritici**: Marker scrive i numeri di nota in apice e alcune lettere con diacritici in notazione matematica (graffe, apici,
  comandi): chi ascolta sente segni e parole tecniche al posto del numero della nota o del nome. L'app fonde le nove note della pagina in
  due blocchi e rende i richiami come segni all'inizio della frase dopo.
- **Tabelle**: Marker e docling riconoscono le due tabelle con le celle; l'app sulla scansione le legge cella per cella in una sessantina
  di frammenti, molti chiamati «nota» (sul PDF col testo invece le annuncia come risorse visive).
- **Glosse e testatine**: Marker trova il titolo di paragrafo, toglie testatine e piè, fonde un frammento di glossa all'inizio di un
  capoverso; l'app, su una pagina letta da sola, legge il folio e il nome del capitolo della testatina (senza ricorrenza non li riconosce),
  raduna le glosse in un blocco «nota» in testa e non riconosce il titolo numerato; tiene però i richiami in apice accanto alla parola.

Surya 2.5 sulle stesse pagine (pulita), più una pagina densa d'enciclopedia scansionata a due colonne:
- **Note, diacritici, tabelle, didascalie**: le note una per blocco coi numeri giusti, i nomi coi segni diacritici giusti, le tabelle come
  tabelle e le didascalie come didascalie, i titoli trovati; testatine e piè etichettati (quindi si possono togliere dal flusso). È la lettura più pulita delle
  tre sulle pagine guardate.
- **Glosse**: chiamate corpo, ma messe ciascuna subito prima del suo capoverso (Marker e l'app le spostano o le fondono).
- **Codice a due colonne**: nessuna parola persa, articoli e commi nell'ordine giusto, note dopo il loro articolo (l'app su questa pagina
  perde la colonna stretta); ma i numeri romani dei commi in maiuscoletto diventano lettere (quattro su nove illeggibili all'orecchio, gli
  altri resi in minuscolo) e una lettera dell'elenco è letta male.
- **Apertura di capitolo**: titolo di capitolo giusto; il titolo di sezione spezzato in due, la prima metà come testo; il titolo di
  paragrafo numerato non annunciato; la nota lunga in un blocco solo.
- **Un limite della verità, trovato qui** (campo): su questa pagina la nota vera è più lunga di 70 parole su 409 rispetto a quella di
  Surya e di Marker, che si fermano nello stesso punto; lo strato di testo della pagina dice che quelle parole sono il seguito della nota
  sulla pagina dopo, che la verità costruita sul volume (§ 10) porta con sé. Non è un errore dei modelli; sulle note che continuano a
  pagina nuova la verità è un po' più lunga del dovuto, per tutti allo stesso modo.
- **Ordine sulle pagine dense a due colonne**: Surya e Marker leggono prima tutto il corpo delle due colonne e poi tutte le note; docling
  e la verità leggono colonna per colonna, note comprese. Per l'orecchio la scelta di Surya non spezza il corpo, ma la metrica la conta
  come inversione: una parte, non quantificata, della «perdita d'ordine» di Surya sulle pagine dense viene da questa convenzione (vedi H2).
- **L'app** sulla stessa pagina d'enciclopedia stacca le parole di fine riga in blocchi minimi chiamati «nota» e mescola righe delle due
  colonne: è il punto più debole della via dell'app sulle scansioni vecchie.

### 15.4 Verifica a mano del classificatore delle parole in più (campo)

Campione di 20 parole per classe (seme fisso) sulla lettura dell'app con GLM, scansione pulita, preso con la stessa funzione delle misure.
Delle 20 «parole plausibili» (la classe delle invenzioni possibili): 6 sono testo vero della pagina che il livello di testo non ha (scritte
dentro figure e tabelle stampate come immagine, il logo dell'editore, il nome della rivista nel piè), 5 frammenti di parole spezzate o
parole incollate, 7 storpiature pesanti senza senso, 1 è un errore della verità (il livello di testo d'origine, un vecchio OCR, legge male
quella parola; è di v11, esclusa dal testo dopo, alle 02:05), e l'ultima è un caso dubbio, che con un'altra delle storpiature fa al più 2
invenzioni scorrevoli e credibili. Fra le «lettere storpiate» molte sono parole giuste lette da
tabelle-immagine, che il classificatore accosta alla stessa parola altrove nel documento. **Conclusione:** le parole plausibili sono un
tetto superiore delle invenzioni vere, non il loro numero; le invenzioni scorrevoli, quelle che all'orecchio non si riconoscono, sono rare in
tutti i lettori misurati. Per questo il report dà anche il conteggio senza le pagine con figure, tabelle o didascalie.
<!-- SEMANTICA:fine -->

## 16. Parte 6 — Il report ridotto

<!-- REPORT:inizio -->
### 16.1 Rendimento generale (campo; tabelle T1, T2, T3, T7 del § 14)

<!-- R161:inizio -->
- **Qualità.** Fra i lettori di scansioni, sul testo, Surya 2.5 è il più preciso e il più completo, GLM (in entrambe le forme) subito dopo,
  poi Marker e docling (che legge col lettore di Apple), poi le letture dell'app e, in fondo, le righe grezze di Apple e Granite
  Docling. Nella struttura, docling e Heron (lo stesso modello) si equivalgono, Surya trova più titoli ma meno note come note, Marker
  sta in mezzo, Granite tiene l'ordine migliore; la lettura
  dell'app sulle scansioni è la più debole nella struttura (titoli, tabelle, ordine sulle due colonne), sul PDF col testo è la lettura di
  riferimento. Tabelle T1, T2, T3.
- **Robustezza.** Pagine in errore: Marker 19 (un documento non convertito, nelle tre forme), tutti gli altri 0 (docling 0 dopo la
  correzione dello strumento, § 10); uscite vuote: solo dove la pagina è vuota o dove il modello ha fallito; GLM a piena precisione: 0
  pagine al tetto dei 3.000 token con la decodifica corretta, Granite una sulla degradata. Ripetibilità fra due corse: tabella T5.
- **Costi.** I più veloci: Heron nell'app 0,04 secondi a pagina, struttura di Apple 0,2, lettura dell'app con Apple 0,3 (Apple 0,2 più
  Heron 0,05), Marker 0,2, docling 0,25-0,33 sulle scansioni; poi Granite 3,3-3,4, Surya 3,7-3,8 (corsa intera divisa per le pagine,
  con 8 richieste in parallelo), GLM 8,3-8,5 nell'app (a priorità normale, tabella T5) e 11-12 a piena precisione. Energia sopra il
  riposo, a pagina (corse di almeno 5 minuti): Granite 131-143 joule, Surya 190-195, GLM a piena precisione 330-372. Memoria: l'app con GLM usa 3,7-3,8 GB di memoria grafica di sistema (seconde corse, a Mac libero;
  la corsa della T7 sulla degradata ne dà 4,4 perché in parallelo girava la lettura dei volumi) e circa 2 GB d'impronta del processo; GLM a piena precisione 5,3-5,5 GB d'impronta; docling 4,1-4,4 GB; Marker 1,9-2,6 GB tutto sul processore (3-4 nuclei); Apple
  e Heron sotto 1 GB. Tabella T7.
- **Granite Docling 258M**, il più piccolo dei modelli che leggono e impaginano insieme (3,3-3,4 secondi a pagina, meno di 1 GB):
  l'ordine di lettura migliore del banco (alla pari con docling entro l'intervallo) e, sulla degradata, i meno titoli fuori dalla verità
  (56; sulla pulita 66, come Marker), ma le lettere peggiori fra i modelli (0,85 per cento sulla pulita,
  1,44 sulla degradata) e una pagina al tetto dei 3.000 token sulla degradata. È il solo lettore che la degradazione del banco peggiora
  molto; Surya non ne risente affatto.
- **Struttura dei documenti di Apple** (la stessa richiesta con cui l'app legge le scansioni, § 10; corsa rifatta, copertura totale 1,00
  nelle tre forme, contata come parole per pagina; sotto 0,8 restano due pagine di v11, dove anche il riferimento è debole): 0,2 secondi a pagina, meno di 0,4 GB; legge il testo come le righe di Apple dell'app (lettere 0,73-0,77 per cento),
  riconosce le tabelle (17-18 su 19) e tiene un buon ordine (0,97 sulle 34 pagine), ma non conosce titoli né note e lascia nel flusso
  testatine e piè (163-195 righe su 333).
<!-- R161:fine -->

### 16.2 Rendimento per compito (campo)

<!-- R162:inizio -->
Numeri delle due scansioni (un intervallo è pulita-degradata), salvo dove detto; tabelle T1-T3 per tutte le forme.
- **Lettura del testo** (lettere sbagliate, 179 pagine): Surya 2.5 0,06 per cento (identico sulla degradata: la degradazione del banco non
  lo tocca); GLM 0,09-0,10 nelle due forme del modello; Marker 0,11-0,15; docling (lettore di Apple) 0,12-0,17; lettura dell'app con
  GLM 0,20-0,24, con Apple 0,37-0,38; righe grezze di Apple 0,71-0,73; Granite 0,85-1,44. Parole perse: Surya 0,3, GLM 1,0-1,1, docling
  1,2-1,9, righe di Apple 2,6-2,7, Granite 3,3-4,9, app 4,4-5,6 (codice a due colonne), Marker 11,9 (2,7-2,8 sulle pagine dove ha
  un'uscita).
- **Cifre**: GLM 0,35-0,45 per cento, Surya 0,40-0,43, app con GLM 0,49-0,60, Granite 0,62-1,09, app con Apple 0,83-0,91, docling
  0,84-1,25, Apple grezzo 1,03-1,05, Marker 1,9 (numeri di nota in notazione matematica).
- **Titoli e livelli**: sulle 34 pagine con verità per blocchi Surya 29-30 su 47, Marker 25-27, Granite 24, docling 22-23, Heron 20-22,
  app sulle scansioni 14-15 (misura per allineamento di parole, meno favorevole); contro i titoli del libro letto dall'iPad (185 pagine)
  Surya 51-58 su 80, docling sul PDF 53, Granite 52, Heron sull'immagine 47-49, docling sulle scansioni 44-48, Marker 35-36, app 31;
  tutti con molti titoli in più (56-115).
  I livelli: l'app li dà coerenti fra capitolo, sezione e paragrafo; docling su un indice mette tutto al livello 1 (§ 15.1).
- **Note e richiami**: note trovate come note 180-200 su 267 per i modelli a regioni e per l'app (Granite 138-171); agganciate al
  richiamo (dove l'app fa il salto) 23-35 l'app, 5-25 gli altri; richiami in apice letti: Surya 195-196 su 211, Granite 133-178, GLM
  119-145, app con GLM 112-123, Marker 83-92, docling 38-51 sulle scansioni (188 sul PDF col testo), Apple 9-16.
- **Tabelle**: 19 su 19 per docling, Marker (che ne trova anche 20 in più sulla pulita), Surya, GLM (in HTML) e Heron sull'immagine;
  l'app sulle scansioni non ne annuncia nessuna (le tabelle vere stanno su 6 pagine, le didascalie su 3: caselle indicative).
  **Didascalie**: 5 su 5 per docling, Heron e Surya; 0 per Marker (le chiama testo), l'app e GLM.
- **Ordine** (tau sulle 34 pagine; due colonne a parte): Granite 0,98-0,99, docling 0,96-0,98, struttura di Apple 0,97, Heron 0,93-0,97,
  Marker 0,94-0,95, Surya 0,94-0,95, app sulle scansioni 0,82-0,88; sulle due colonne (in ordine sui ritrovati) GLM 233-236 su 259-260,
  Surya 232 su 256-257, Marker 231 su 258-259, struttura di Apple 228-231 su 253-257, Granite 220-224 su 247-252, Heron 221-228 su
  252-255, docling 202-211 su 229-235, app 179-200 su 210-234.
- **Testatine e piè** rimasti nel flusso (righe su 333): docling 40-42 (39 sul PDF col testo), Marker 40-43, Heron 41-49, Surya 46, Granite 46-54, GLM 54-56
  (legge tutto), app 58-75 sulle scansioni (pagine singole: la catena non vede la ricorrenza), struttura di Apple 163-195; il libro letto
  dall'iPad 39.
- **Glosse a margine**: nessun modello le etichetta come glosse (0 su 11 sulle pagine con verità per blocchi); l'app sul PDF col testo le
  lascia fuori dalla lettura (ammesso dal metro) e sulle scansioni le fonde nelle righe del corpo.
- **Granite Docling**: titoli 52 su 80 con 56-66 in più (il rapporto migliore), note 138-171, tabelle 16-19 (con 5-10 in più),
  didascalie 0, richiami in apice 133-178, ordine sulle 34 pagine 0,98-0,99 (sulle dense 0,98), lettere 0,85-1,44 per cento.
- **Struttura dei documenti di Apple**: tabelle 17-18 su 19, didascalie 0, titoli e note nessuno (non ha questi tipi: solo paragrafi,
  tabelle ed elenchi), richiami in apice 10-15 su 211, ordine 0,97, sulle due colonne 228-231 su 253-257 in ordine.
<!-- R162:fine -->

### 16.3 Il banco contro l'app, coppia per coppia (campo; tabella T4)

<!-- R163:inizio -->
**Coppia 1 — docling al banco contro Heron nell'app (struttura).** *Quanto costa restare nativi:* sulla forma col testo quasi nulla: stessi
blocchi trovati per corpo, titoli, note, didascalie, tabelle e figure, ordine 0,968 contro 0,978 (34 pagine); il costo è nell'ordine su
alcune pagine particolari (apertura di rivista su fascia scura, elenco numerato) dove il porto Swift, fermo alla versione vecchia del
predittore, inverte capoversi. Sulle scansioni la via dell'app (Heron sull'immagine, ordine sulle sole rilevazioni) è alla pari sulla
pulita e un po' sotto sulla degradata (figure 0 su 4 contro 4, ordine 0,927 contro 0,981), e sbaglia l'ordine dei titoli a tutta larghezza
sopra due colonne. *Quanto si guadagna:* 0,04-0,05 secondi a pagina contro 0,06-0,4 (con la lettura di Apple dentro docling sulle
scansioni, più 23 secondi di avvio alla prima pagina), circa 0,4 GB di memoria contro 2-4,4 GB (impronta di picco del processo Python),
164 MB di pesi dentro l'app contro un ambiente Python di 1,2 GB più 0,4 GB di modelli, nessuna installazione. Sulle scansioni docling legge
il testo con lo stesso motore di Apple dell'app ma con un'altra richiesta (§ 10), e sbaglia meno lettere (0,12 contro 0,26 per cento a
pagina, differenza appaiata −0,14 [−0,21; −0,08], 179 pagine) e perde meno parole (3,4 contro 6,4 per cento): la differenza viene dalla
richiesta e dalle sue opzioni (docling: richiesta classica del testo, italiano, 3 pixel per punto; app: struttura dei documenti, opzioni
predefinite, lato lungo di 2000 pixel) e da ciò che la catena dell'app fa dopo; quanto pesa ciascuna parte lo dice la misura
diagnostica (§ 16.5).

**Coppia 2 — GLM-OCR a piena precisione contro GLM-OCR nell'app (lettura del testo).** *Quanto costa restare nativi:* nel modello, niente.
Sulle 139 pagine contigue, scansione degradata, GLM a piena precisione (transformers, bf16, con la decodifica dell'app) e GLM compresso
dell'app (Q8_0, llama.cpp, prima della guardia) sbagliano lo stesso: lettere 0,078 contro 0,080 per cento, cifre 0,42 contro 0,40, parole
perse 0,40 contro 0,35, parole plausibili 28 contro 27 (campo, insiemi di parole per documento; la tabella T4 dà le 179 pagine con gli
intervalli); sulla pulita lo stesso (lettere 0,076 contro 0,072, cifre 0,46 contro 0,47, perse 0,32 contro 0,34; plausibili 11 contro
24, l'unica differenza visibile). Il costo sta dopo il
modello: la lettura finale dell'app perde più parole (5,1 per cento sulle stesse pagine) e sbaglia più lettere (0,26), per due cause viste
nel controllo semantico: la catena sulle scansioni dei codici a due colonne mette fuori lettura parti della colonna stretta (17 per cento
di parole perse sul codice, 2,3 sugli altri campioni, appaiate a pagina; 16,6 e 0,75 per documento: come il modello puro), e la guardia tiene le righe di Apple dove GLM non ha nulla (le
glosse tornano, ma fuse nelle righe del corpo). *Quanto si guadagna:* il modello compresso pesa 1,43 GB contro 2,65 GB di pesi più un
ambiente Python di 1 GB; gira dentro l'app, senza Python e senza rete; a priorità normale e a Mac libero (tabella T5) GLM nell'app
impiega 8,3-8,5 secondi a pagina (modello ricaricato a ogni pagina, prima della guardia; 10 con tutta la catena dell'app) contro 11,8-12,3
della piena precisione con la stessa decodifica (MPS), che consuma 330-372 joule a pagina sopra il riposo (T7); impronta di memoria di
picco circa 2 GB per il processo dell'app contro 5,3-5,5 GB per quello Python.

**Coppia 3 — Surya e Marker al banco contro la coppia GLM + Heron dell'app (testo e struttura).** Sulla scansione pulita, 179 pagine:
**Surya 2.5** è il lettore migliore del banco in quasi tutto: lettere sbagliate 0,06 per cento, parole perse 0,3, richiami in apice letti
196 su 211, titoli trovati 51 su 80 (ma 115 in più), tabelle e didascalie riconosciute tutte; sulle pagine con verità per blocchi trova 30
titoli su 47 (il massimo) ma solo 21 note su 76 come note. **Marker** (modo «auto», lettura Indra) legge le lettere quasi come GLM (0,11-0,15
per cento) ma sbaglia molte cifre (1,9 per cento, per la notazione matematica dei numeri di nota) e si ferma su un documento. **La coppia
dell'app** legge le lettere a metà strada (0,20 per cento) e perde più parole (5,2 per cento, quasi tutte sul codice a due colonne), non
annuncia le tabelle sulle scansioni, legge i richiami in apice 112 volte su 211. *Quanto costa restare nativi:* contro Surya, molto nella
struttura delle scansioni e meno nel testo: appaiati a pagina (179 pagine) lettere 0,07 contro 0,13 per cento (differenza −0,05
[−0,09; −0,02]; −0,10 [−0,15; −0,06] sulla degradata), parole perse 1,3 contro 6,0 (−4,7 [−7,4; −2,4]), cifre non distinguibili;
contro Marker, la differenza appaiata sulle lettere non è
distinguibile da zero, Marker sbaglia più cifre (1,74 contro 0,33 per cento; differenza +1,42 [0,85; 1,99]) e l'app perde più parole
(6,7 contro 2,7 per cento, sulle 160 pagine dove Marker ha un'uscita). *Quanto si guadagna:* Surya non entra in un'app
dello store (pesi con licenza OpenRAIL modificata: limiti commerciali, clausola di concorrenza, condivisione allo stesso modo anche delle
uscite; § 11.3), e Marker ne eredita i pesi; Surya chiede llama-server con 8 richieste in parallelo e un contesto di 98.304 token (3,8
secondi a pagina sul banco, memoria della scheda grafica in tabella T7), Marker tre o quattro nuclei del processore. L'app non chiede nulla
di tutto questo.
<!-- R163:fine -->

### 16.4 Prime risposte alle domande di ricerca ed esito delle ipotesi

<!-- R164:inizio -->
**Ipotesi** (campo, numeri ricalcolati da `numeri.py` e `confronti.py`; intervalli al 95 % per ricampionamento delle pagine):

- **H1 — Heron in Core ML con il porto Swift riconosce la struttura quasi come docling: REGGE.** Sulle 34 pagine con verità per blocchi,
  PDF col testo: titoli 22 su 47 contro 23 (docling 2.150.1), note 41 su 76 contro 41, didascalie 2 su 2, tabelle 2 su 2, figure 4 su 4
  per entrambi, ordine 0,968 contro 0,978 (differenza appaiata −0,01 [−0,04; 0,02]); nessuna differenza appaiata esce dall'intervallo
  dello zero (le testatine, +12,5 punti per Heron [0; 25,9], lo toccano). Sulle scansioni (Heron sull'immagine, nella via dell'app): pulita alla pari (titoli 22 contro 23, note 42 contro
  41, ordine 0,950 contro 0,959); degradata un po' sotto nell'ordine (0,927 contro 0,981, differenza appaiata −0,05 [−0,12; −0,01]) e
  sopra nel corpo (+6,0 punti [2,4; 10,0]); titoli 20 contro 22, note 37 contro 39 (non distinguibili); figure 0 su 4 contro 4, su 3
  pagine (indicativo; e Heron sull'immagine si misura dal registro delle righe dell'app, dove una figura senza testo non arriva). Il dato di fase 20 si riproduce identico per Heron (22, 41, 0,968).
- **H2 — docling è il migliore nell'ordine di lettura; Surya perde sulle pagine dense: REGGE IN PARTE.** Sulle 34 pagine con verità
  per blocchi l'ordine medio (tau) di docling è 0,96-0,98 nelle tre forme, di Heron nell'app 0,93-0,97, di Surya 2.5 0,94-0,95, di
  Marker 0,94-0,95, di Granite Docling 0,98-0,99. Appaiate sulle stesse pagine (33-34, intervalli al 95 %), le differenze da docling non
  si distinguono da zero per Surya, Marker, Heron sul PDF e sulla pulita, e per Granite (+0,03 [−0,00; 0,08] sulla pulita, pari sulla
  degradata); si distinguono solo Heron sulla degradata (−0,05 [−0,12; −0,01]) e la via GLM dell'app sulla pulita (−0,10 [−0,19;
  −0,005]). Quindi docling è fra i migliori nell'ordine, non il migliore da solo. Sulle 10 pagine dense (oltre 3.500 caratteri): docling 0,97-0,98 e Granite 0,98 (una pagina sotto 0,9), Surya 0,79 sulla pulita
  e 0,83 sulla degradata (sei sotto 0,9), Marker 0,81-0,82 (sette sotto 0,9), la via dell'app 0,74 con entrambi i lettori (sei sotto 0,9);
  indicativo: le 10 pagine dense vengono da tre volumi, 6 da v11, e 5 delle 6 pagine di Surya sotto 0,9 sono di v11. Le pagine dove Surya cede sono quasi tutte quelle dell'enciclopedia scansionata a due colonne, come nella
  fase 20 con Surya 2: la versione nuova non cambia questo comportamento. La precisazione, dal controllo semantico: Surya e Marker leggono
  tutto il corpo delle due colonne e poi le note, la verità colonna per colonna con le note; una parte dell'inversione è questa
  convenzione, non un corpo spezzato. Le parole, sulle pagine dense, Surya le legge benissimo (perse 0,9 per cento, lettere 0,10).
- **H3 — GLM-OCR è più preciso del lettore di Apple, soprattutto sulle cifre: REGGE per la precisione; «soprattutto sulle cifre» solo in
  punti assoluti** (GLM sbaglia 4-5 volte meno sia lettere sia cifre), con la misura corretta delle cifre (§ 10). Letture
  grezze, 179 pagine, pulita, appaiate a pagina: lettere sbagliate 0,45 contro 0,10 per cento (differenza 0,36 [0,27; 0,45]), cifre 0,94
  contro 0,21 (0,73 [0,43; 1,03]), parole plausibili inventate 3,8 contro 0,6 per mille; degradata uguale (lettere 0,47 contro 0,10,
  cifre 0,77 contro 0,19); nell'app (Apple con l'impaginazione contro GLM con la guardia): lettere 0,26 contro 0,13 (0,13 [0,08; 0,19]),
  cifre 0,73 contro 0,30 (0,42 [0,19; 0,65]). Il «lettore di Apple» qui è quello dell'app: la struttura dei documenti con le opzioni
  predefinite (§ 10). Sulle cifre il vantaggio di GLM è minore di quanto sembrava: metà
  degli «errori di cifre» di Apple del giro precedente erano richiami in apice non letti (§ 10), che restano un limite di Apple (letti 9
  su 211 nella via dell'app, contro 112 con GLM).
- **H4 — Il lettore di Apple perde parole a fine riga nelle note e non vede le tabelle: REGGE IN PARTE.** Righe grezze di Apple, pulita
  (tabella T6): nelle note le parole intere a fine riga si perdono quanto le interne (8,6 contro 8,4 per cento); ciò che succede davvero
  è che **le parole sillabate a fine riga restano spezzate** (95,8 per cento delle sillabate nelle note non ricomposte, 75 nel corpo) e
  che **l'inizio delle righe di nota si perde spesso** (34 per cento, in buona parte i numeri delle note in apice); GLM grezzo ricompone
  le sillabate (8,3 per cento non ricomposte nelle note, 7,6 nel corpo), Surya anche (15,3 nelle note). Tabelle: **la richiesta che l'app usa per leggere le vede**: la struttura dei documenti di Apple ne riconosce 17-18 su 19
  (corsa rifatta, § 10); ma la catena dell'app ne prende solo righe e paragrafi, e sulle scansioni **nessuna tabella è annunciata** (0 su
  19), mentre anche il modello d'impaginazione le trova sull'immagine (19 su 19). Non è il lettore a non vedere le tabelle: è la catena
  a non usarle.

**Domande di ricerca** (prime risposte):

1. **Quanto costa restare nativi e compatibili con lo store?** Nei modelli quasi niente: GLM compresso dentro l'app legge come GLM a
   piena precisione in Python (§ 16.3, coppia 2), Heron in Core ML riconosce le regioni come docling (coppia 1). Il costo vero oggi sta
   nella catena dell'app sulle scansioni, non nei modelli: colonne strette dei codici fuori lettura, glosse fuse nelle righe del corpo,
   tabelle non annunciate, titoli a tutta larghezza fuori ordine sopra due colonne; e nella richiesta con cui l'app legge le scansioni
   con Apple: la richiesta classica del testo, già nel codice dell'app come ripiego, sbaglia un quarto di lettere in meno sulla stessa
   immagine e in meno tempo (§ 16.5, misura diagnostica). Si guadagna in semplicità (niente Python, niente
   rete, un solo scaricamento verificato), in memoria (circa 2 GB contro 4-5,5 GB dei processi Python) e, per la struttura, in tempo
   (0,05 secondi a pagina contro 0,3-0,4 di docling sulle scansioni).
2. **Quale modello per quale compito, e dove cede?** *Testo delle scansioni:* il più preciso è Surya 2.5 (lettere sbagliate 0,06 per
   cento, parole perse 0,3, richiami in apice 196 su 211, uguale sulla degradata), ma i suoi pesi non entrano in un'app dello store; fra
   i compatibili, GLM-OCR (0,09-0,10 per cento, perse 1,0-1,1), uguale nelle due forme. Cedono le righe di Apple (0,73 per cento,
   richiami in apice 9-16 su 211, sillabate non ricomposte), Granite Docling (0,85-1,44, il solo che la degradazione peggiora molto),
   Marker sulle cifre (1,9 per cento) e su un documento che non converte. *Struttura sul PDF col testo:* docling e Heron nell'app (lo
   stesso modello) si equivalgono. *Struttura sulle scansioni:* Surya trova più titoli (30 su 47) ma chiama nota meno note; Heron
   sull'immagine e docling si equivalgono sulla pulita; Granite ha l'ordine migliore e i titoli più puliti ma nessuna didascalia; le
   tabelle le trovano tutti, la struttura di Apple compresa, salvo la catena dell'app. *Pagine dense:* docling e Granite tengono
   l'ordine (0,98); Surya e Marker cedono (0,79-0,83, in parte per convenzione: corpo prima, note dopo), la via dell'app di più (0,74).
   *Glosse a margine:* nessun modello le riconosce come tali. *Dove cede l'app sulle scansioni:* colonne strette dei codici fuori dalla
   lettura, parole di fine riga staccate come note sulle enciclopedie a due colonne, tabelle non annunciate, glosse fuse nel corpo.
3. **Che cosa arriva all'orecchio di chi usa VoiceOver?** Sulle scansioni pulite, con GLM nell'app: dei titoli raggiungibili con VO
   Comando H 31 coincidono con i titoli della lettura dell'iPad e 99 no, su 185 pagine (quei 99 sono assenti dalla verità, non per forza
   falsi: la verità dei titoli è validata dai segnalibri solo su una parte dei volumi, § 4.3; per la radio meglio la T2, con verità per
   blocchi indipendente), le note trovate sono 186 su 267 e 35 hanno il salto
   al loro richiamo; restano nel flusso 62 righe di testatina o piè su 333; le parole plausibili inventate sono 121 su circa 58.500
   (77 fuori dalle pagine con figure, tabelle o didascalie), e la verifica a mano dice che quasi nessuna è un'invenzione scorrevole
   (§ 15.4). Sul PDF col testo l'app dà la lettura di riferimento.
4. **Quanto costano i modelli in tempo, memoria e carico?** *Tempo*, a priorità normale e a Mac libero (tabella T5, 12 pagine): GLM
   nell'app 8,3-8,5 secondi a pagina (10 a pagina con tutta la catena dell'app), GLM a piena precisione 11,8-12,3, Granite 4,5, Surya 2.5
   62-72 secondi per le 12 pagine avvio del server compreso (Surya 2: 594), Marker «auto» 5-6 secondi per le 12 pagine e «accurate»
   135-139, docling 0,3-0,4 a pagina sulle scansioni, struttura di Apple 0,2-0,25, via Apple dell'app 0,34-0,35, Heron 0,16-0,17 con l'avvio
   per documento (0,04 a caldo). *Memoria* (tabella T7): i processi Python 2-5,5 GB d'impronta (GLM a piena precisione 5,3-5,5, docling
   4,1-4,4, Marker 1,9-2,6); per Surya e Granite i processi del motore (cliente Python più llama-server) 9,4-12,6 GB di memoria residente al
   picco, di cui llama-server da solo 7,8-8,7 (per Granite, che pesa mezzo GB, la causa non è verificata), con 1,5-4,1 GB di memoria
   grafica di sistema in uso; l'app con GLM circa 2 GB d'impronta più 3,7-3,8 GB di memoria grafica di sistema (seconde corse, a Mac
   libero); Apple e Heron sotto 1 GB. *Carico*: Marker e docling lavorano sul processore (Marker tre nuclei, la scheda grafica a zero),
   GLM e Surya sulla scheda grafica (82-98 per cento d'uso mediano), Granite su entrambi; nessun avviso termico in nessuna corsa.
   *Crescita col numero di pagine* (campioni contigui di 19-40 pagine, retta sui tempi per documento): lineare, con pochi secondi fissi e
   nessun rallentamento sui documenti lunghi (GLM a piena precisione 9 secondi fissi più 8,6-8,7 a pagina, Granite 3 più 2,6-2,9, via
   Apple dell'app 0,27 più 0,24-0,26, docling 0,2-0,3 più 0,16-0,42; misura grezza, da `misure/crescita.log`).
   *Energia* (corse di almeno 5 minuti, potenza di sistema dalla telemetria, riposo di 4,3 W sottratto): Granite 131-143 joule a pagina,
   Surya 190-195, GLM a piena precisione 330-372 (potenza mediana 35-36 W, più bassa di Surya e Granite, 47-64 W, ma per più tempo); per
   la via GLM dell'app la misura di questo giro non è confrontabile (tabella T7, nota).
5. **Quanto cambiano i risultati fra versioni e fra due corse?** *Fra due corse:* quasi niente. Sulle 12 pagine del sottoinsieme fisso,
   rifatte a priorità normale a Mac libero (tabella T5), GLM nell'app e a piena precisione, Surya, Granite, la struttura di Apple, le
   righe di Apple e Heron danno uscite identiche al carattere su 12 pagine su 12, Marker su 10 su 10 (le altre due sono del documento che
   non converte); il GLM dell'app rifatto dal vivo coincide col testo salvato dal giro precedente, che quindi si poteva riusare. docling
   ne dà identiche 6-7 su 12, ma le differenze cadono sulle stesse pagine nelle tre forme, anche senza lettura OCR: vengono dalla pagina
   letta da sola contro il documento intero (controllo, campo: due corse di docling sugli stessi cinque documenti interi, 119 pagine,
   coincidono al carattere fra loro e con la corsa principale). *Fra versioni:* § 16.5.
<!-- R164:fine -->

### 16.5 Versioni: dove una versione nuova cambia i risultati

<!-- R165:inizio -->
- **docling 2.150.1 contro 2.103.0** (campo, 34 pagine con verità per blocchi, PDF col testo): titoli 23 contro 23, note 41 contro 43, piè
  25 contro 21, corpo 126 contro 124, ordine 0,978 contro 0,993. La versione nuova cambia poco: due note in meno, quattro piè in più,
  ordine leggermente peggiore; il predittore dell'ordine è stato riscritto (§ 11.1). Il porto Swift dell'app viene dalla versione vecchia
  e sta in mezzo (0,968).
- **GLM-OCR**: i pesi ufficiali non cambiano da maggio (stesso sha256); la conversione GGUF dell'app (marzo) viene dagli stessi pesi; a
  settembre sono cambiati solo configurazione e tokenizzatore per transformers 5 (fonte: API di Hugging Face, 2026-11-19). A piena
  precisione, con la stessa decodifica dell'app, il testo è lo stesso della forma compressa salvo lo stile dell'apostrofo (§ 15.2).
- **La decodifica conta più della precisione** (campo): la stessa penalità di ripetizione, applicata a tutto il contesto invece che agli
  ultimi 64 token, ha fatto incollare le parole a GLM a piena precisione su una pagina densa (§ 10).
- **Sul sottoinsieme fisso** (12 pagine, campo, indicativo; ogni pagina valutata da sola con lo stesso metro per le due uscite, quindi
  valori assoluti più alti che nelle tabelle principali, dove le pagine vicine recuperano le note spostate; i tempi delle versioni vecchie
  e di Marker «accurate» vengono da corse a priorità bassa, quelli delle versioni nuove dalle seconde corse a priorità normale: con
  rapporti di 10 e 27 volte la conclusione regge, ma i valori esatti no):
  - **GLM-OCR compresso: llama.cpp b11429 dell'app contro llama-server v1.0.0**: 10 pagine identiche al carattere su 12 sulla pulita, 8
    sulla degradata, somiglianza mediana 1,00, stessa qualità (lettere 0,04 contro 0,04 e 0,04 contro 0,02 per cento, parole perse
    uguali). La versione di llama.cpp non conta.
  - **GLM-OCR a piena precisione, decodifica dell'app contro decodifica ufficiale** (nessuna penalità di ripetizione): 8 e 9 pagine
    identiche su 12, stessa qualità (perse 7,7 contro 7,7 e 8,0 contro 8,2 per cento). La penalità dell'app, applicata agli ultimi 64
    token, non costa niente; quella applicata a tutto il contesto incollava le parole (§ 10).
  - **docling 2.150.1 contro 2.103.0**, PDF col testo, tutte e due a pagina singola: 3 pagine identiche su 12 ma somiglianza mediana
    0,998 e lo stesso testo (lettere 0,10 contro 0,13 per cento, perse uguali, plausibili 2 contro 8): la versione nuova cambia la
    struttura (sopra), non il testo.
  - **Marker «auto» (lettura Indra) contro «accurate» (Surya 2.5)**: 10 pagine confrontabili (le altre due sono del documento che Marker
    non converte); le cifre sbagliate scendono da 1,2-1,6 a 0,33 per cento (sparisce la notazione matematica dei numeri di nota),
    lettere e parole perse restano simili; il tempo sale di circa 27 volte (135-139 secondi contro 5 per le 12 pagine).
  - **Surya 2.5 (surya-ocr 0.24.0) contro Surya 2 (0.20.0 di Triple Take)**: sulla pulita 5 pagine identiche su 12, somiglianza mediana
    0,999; la versione nuova sbaglia meno cifre (0,32 contro 1,62 per cento) e meno lettere (0,09 contro 0,13) ed è circa dieci volte
    più veloce (62 secondi contro 594 per le 12 pagine, avvio compreso). Sulla degradata la versione vecchia cede di più (lettere 0,21
    contro 0,09 per cento, parole perse 9,9 contro 7,9; 412 secondi contro 72): Surya 2.5 regge la degradazione meglio di Surya 2.
- **Misura diagnostica del lettore di Apple** (campo, § 10; fuori dalle tabelle principali e dalle ipotesi; 179 pagine appaiate,
  ricampionamento del metodo). Tutte le varianti leggono l'immagine identica a quella che l'app dà ai lettori (scala di grigi, lato lungo
  di 2000 pixel), salvo dove detto:
  - **La richiesta dei documenti con le opzioni predefinite riproduce l'app parola per parola** su 370 pagine su 370 (circa 138.000
    parole, zero differenze): lo strumento misura ciò che l'app legge.
  - **Lingue e riconoscimento automatico non contano**: con italiano e inglese e senza riconoscimento automatico le lettere sbagliate
    restano 0,46 per cento sulla pulita (differenza +0,002 [−0,001; 0,007]) e 0,47 sulla degradata.
  - **La richiesta classica del testo** (`VNRecognizeTextRequest`, accurata, correzione linguistica, italiano e inglese: il ripiego che
    l'app ha già nel codice) **sbaglia un quarto di lettere in meno**: 0,34 contro 0,45 per cento sulla pulita (−0,11 [−0,18; −0,05]),
    0,36 contro 0,47 sulla degradata (−0,11 [−0,17; −0,06]); cifre 0,61 contro 0,94 sulla pulita (−0,33 [−0,53; −0,13]), non
    distinguibili sulla degradata; parole perse 3,6 contro 4,1 sulla pulita (−0,58 [−0,78; −0,39]) e contro 4,0 sulla degradata (−0,43
    [−0,57; −0,30]); e in meno tempo
    (0,14-0,15 secondi a pagina contro 0,22-0,23). Il guadagno più grande è sulle tabelle (sul campione con le tabelle 135 lettere
    sbagliate contro 426).
  - **Né la risoluzione, né la sola lingua italiana, né i colori cambiano qualcosa**: a 3 pixel per punto (216 punti per pollice, come
    docling), col solo italiano (come docling) o con l'immagine a colori (come docling) le lettere sbagliate restano 0,34 per cento. Le
    ultime due varianti sono state aggiunte dopo aver visto le prime quattro, solo per spiegare lo scarto con docling (§ 10).
  - **Resta uno scarto con docling che non si spiega così**: 0,34 contro 0,12 per cento (+0,22 [0,15; 0,29]), per il 63 per cento su un
    solo campione, il codice a due colonne (529 lettere sbagliate contro 93; le righe di Apple dell'app 531, la lettura finale dell'app 234). Le ipotesi rimaste, non verificate: il
    motore che rende la pagina (docling usa pdfium, lo strumento e l'app PDFKit) o il trattamento che docling fa delle righe lette prima
    di comporre il testo. Pista per il giro 2.
  - Rete: zero byte verso l'esterno in tutte e dodici le corse (per la prima il verdetto è stato ricalcolato, § 11.2).
<!-- R165:fine -->

### 16.6 Esperienze operative del giro (campo)

- **Installazioni.** Con uv (verificato da PyPI per impronta) quattro ambienti nuovi si fanno in meno di un minuto; il grosso del tempo
  sono i pesi. docling 2.150.1 porta fra le dipendenze i client di servizi remoti (Anthropic, Google GenAI) anche quando gira solo in
  locale. llama.cpp al tag v1.0.0 si compila in meno di un minuto, ma la compilazione predefinita scarica dal web un pacchetto
  dell'interfaccia e fallisce se l'elenco dei suoi file non torna: va spenta (`LLAMA_USE_PREBUILT_UI=OFF`) e ripulito ciò che ha già
  scaricato. Le versioni di llama.cpp hanno due serie: la release segnata «Latest» (v1.0.0, che corrisponde alla b12359) e le build
  numerate che continuano (b12527 il 2026-11-18).
- **Fuori linea.** docling chiede la tabella delle celle (TableFormer) a una revisione etichettata (`v2.3.0`) diversa da quella principale:
  con la rete chiusa si ferma finché quella revisione non è nella cache. Marker all'avvio scarica un font dal sito dell'editore: con la
  rete chiusa si ferma con un errore di connessione; serve il font in locale. Surya 0.24 lancia da sé llama-server con 8 richieste in
  parallelo e un contesto di 98.304 token, e alla fine lo uccide dopo 10 secondi di attesa; lo lancia con il registro a verbosità piena,
  nella cache dell'utente: 467 MB e 4,2 milioni di righe per due pagine (campo). Con `--log-verbosity 1` passato da una variabile
  d'ambiente il registro resta a zero byte (l'effetto sul tempo non è misurato).
- **Che cosa usa davvero l'app.** Il nome del lettore non basta: sul macOS di oggi la «lettura del testo di Apple» dell'app è la
  richiesta della struttura dei documenti, con le opzioni predefinite (inglese e riconoscimento automatico della lingua), e non la
  richiesta classica del testo che usa docling (§ 10). L'ha detto il codice, non la documentazione del progetto.
- **Rete.** Zero byte verso l'esterno durante l'elaborazione per tutti i motori, sotto il recinto che nega la rete; l'unico tentativo di
  uscita visto è il font di Marker (bloccato).
- **Robustezza.** Marker 2.2.0 si ferma con un errore interno su un documento (il libro breve di 19 pagine, nelle tre forme): 19 pagine
  senza uscita. Il suo modo predefinito («auto») sulle scansioni sceglie la lettura leggera Indra (ONNX), non il modello grande di
  Surya: è per questo che è veloce.
- **Un framework di sistema non deterministico.** La struttura dei documenti di Apple ha dato per circa un quarto d'ora testo parziale
  (circa il 40 % delle righe) dallo stesso eseguibile, poi completo; macOS tiene una cache dei modelli compilati per il motore neurale per
  ogni eseguibile: la lezione è controllare la copertura pagina per pagina prima di fidarsi.
- **La verità va costruita con la stessa unità dell'uso.** Una pagina letta da sola non è la pagina dentro il libro: la catena dell'iPad,
  senza le altre pagine, sbaglia ruoli che nel libro azzecca (§ 10). E un dettaglio di rappresentazione della verità (il richiamo in apice
  incollato alla parola) può contare come errore di cifre ciò che è solo un richiamo non letto: corretto, la quota di cifre sbagliate di
  Apple sul banco delle scansioni scende da 1,78 a 0,82 per cento (§ 10).
- **Conti dei documenti.** Il banco delle scansioni costruite ha 139 pagine, non 119 come scritto nei documenti del giro precedente.

### 16.7 Stato del giro 1 e da dove riprendere

<!-- R167:inizio -->
**Stato alla fine del giro 1** (campo, 2026-11-19, ore 05:00): fatte le parti 0-4 per intero (metodo, check-up, banco comune, 72 corse
di nove motori più le seconde corse, le versioni vecchie, la misura diagnostica e il controllo di docling, tutte le misure con le
tabelle T1-T7) e le parti 5 e 6 nel perimetro ridotto (controllo semantico sulle tre coppie del fulcro, 18 pagine distinte (8, 5 e 6
per coppia, una in comune), con una prova alla
cieca su una coppia; questo report ridotto). Nessuna corsa da rifare: le misure di tempo a priorità normale (T5) sono state fatte a Mac
libero (nota della T5); durante alcune corse di qualità della T7 girava altro lavoro del laboratorio (colonna «altro lavoro», § 10), e per
quelle righe tempi, potenza ed energia sono indicativi; la sola corsa uscita male (GLM a piena precisione con la decodifica sbagliata) è stata rifatta. Codice delle app non toccato.

**Da dove riprendere.** I dati restano nel laboratorio `~/Developer/scabopdf-mac-lab/banco_ocr/`: uscite di tutte le corse in
`uscite/`, misure in `misure/` (ricalcolo completo con `strumenti/finale.sh 4282`, la base a riposo in milliwatt), giudizi del
controllo semantico in `semantica/`, referto `REFERTO_BANCO_OCR_1.md`. Il giro 2 parte da qui senza rifare corse: un modello nuovo
entra con un passo nella coda, un adattatore e una riga nel calcolo dei numeri; il metodo e le correzioni del § 10 restano validi.
<!-- R167:fine -->

### 16.8 Che cosa resta per il giro 2 (punto da cui riprendere)

Il rendimento per situazione e gli incroci; le combinazioni di modelli; il rapporto fra qualità e costo; il controllo semantico completo
su tutti i modelli e col campione pieno (37 pagine distinte già scelte); la classifica e la valutazione qualitativa; le frasi pronte per la
radio; i modelli nuovi del § 11.4 (per primi docling-layout-egret e Xiaomi-OCR-0); il materiale pubblico; dal giro 1 restano anche i numeri con la verità a pagina singola (§ 10), lo scarto fra la richiesta classica di
Apple e docling sul codice a due colonne (§ 16.5), le misure d'ordine con intervalli per tutte le coppie, l'energia della via GLM dell'app
dal vivo, l'impronta di ogni strumento nel registro della sua corsa. Dettaglio e stato nel § 16.7.
<!-- REPORT:fine -->

## 17. Giro 2 — Il metodo (Parte 0, scritto prima di ogni corsa nuova)

<!-- METODO2:inizio -->
Giro 2 del 2026-11-19, partito alle 10:32 da `db614e8` (ramo `chore/banco-ocr-giro2`). Riparte dai dati del giro 1 senza rifare corse: il
banco comune (manifesto `0e7feec2…`), le uscite, le verità e il metodo dei § 0-10 restano quelli; ciò che segue si aggiunge. Ordine di
valore deciso dal maintainer: Parte 2 (dove la catena delle scansioni dell'app perde le parole), poi Parte 1 (modelli nuovi), poi Parti 5 e
6 (controllo semantico completo e report), poi Parti 3 e 4 (combinazioni e scansioni vere). Il calcolo dei modelli sta in cinque-sei ore;
il giro si ferma alle 19:32 al più tardi. **Consultazioni delle fonti** (tetto del maintainer: dieci per i modelli nuovi, dieci per il
materiale pubblico, cinque per ogni altra domanda): una consultazione è una fonte interrogata per una domanda, anche con più richieste
alla stessa fonte nello stesso momento (per esempio le schede di più pacchetti su PyPI); il referto le conta.

### 17.1 Parte 2 — La cascata delle perdite della catena delle scansioni

**Che cosa si misura.** La via dell'app sulle scansioni (`EstrattoreScansioni` e `LetturaScansioni` del Mac, poi la catena condivisa
`ProcessingChain`) si osserva **passo per passo**, sulle 185 pagine delle due scansioni (179 per il testo: v11 resta esclusa, § 10), con
i due lettori dell'app (Apple e GLM con la guardia), contro la stessa verità della T1 (testo) e della T3 (titoli, note, tabelle,
didascalie). I passi, nell'ordine della catena:

| passo | che cosa si guarda | da dove (campo) |
|---|---|---|
| P1 righe grezze del lettore | le righe di Apple come le dà la richiesta, prima di ogni ordine; per GLM il suo testo grezzo | punto d'osservazione nuovo dell'estrattore; per GLM la cache del giro 1 |
| P2 guardia di GLM | le righe dopo la guardia (solo via GLM) | idem |
| P3 regioni, tipi e ordine di Heron | le righe con la regione e il tipo di Heron, nell'ordine finale della pagina | idem, con le regioni di Heron (tipo, riquadro, ordine) |
| P4 costruzione del corpo | l'estrazione della pagina che entra nella catena: span, corpi stimati, grassetti, richiami | estrazione registrata dalla riga di comando |
| P5 classificazione | i nodi del documento grezzo coi loro tipi (corpo, note, titoli, glosse, testatine…), coi rami dei codici dove scattano | documento grezzo della catena (`ChainResult.rawDocument`) |
| P6 note e richiami | il documento con le note agganciate e piazzate | `ChainResult.document` |
| P7 granularità e lettura finale | i segmenti della Lettura Continua, cioè ciò che arriva all'orecchio | `ChainResult.content` (la lettura `.rv.reading.json` del giro 1) |

**Le parole, passo per passo.** Per ogni passo si calcolano le parole perse con il metro della T1 (insieme di parole per documento,
`confronta_insiemi`, stessa verità e stessa divisione di lettere e cifre): così il primo passo coincide con la riga «righe grezze» della
T1 e l'ultimo con la riga della lettura dell'app, e **la perdita di ogni passo è la differenza fra due passi vicini**: le perdite sommano
per costruzione alla perdita totale (un passo può anche recuperare parole: la differenza allora è negativa e si dice). Ai passi P5-P6
contano le parole dei nodi di tutti i tipi e, a parte, quelle dei soli tipi che arrivano alla lettura (un tipo «arriva alla lettura» se
almeno metà delle sue parole si ritrova nei segmenti finali, sull'insieme del banco: regola fissata ora, misura sui dati). **Dove finiscono
le parole perse**: per ogni parola della verità assente al passo finale (confronto esatto, dopo la normalizzazione del § 6.1) si cerca
all'indietro il primo passo in cui c'era: «non letta dal lettore» (assente già in P1), «tolta dalla guardia» (P1→P2), «persa nella
costruzione del corpo» (P3→P4), «tolta dalla classificazione» (P4→P5: righe tolte come arredo), «fuori dalla lettura col tipo X» (presente
in P6 in un nodo di tipo X che non arriva alla lettura: glossa, testatina, piè, altro), «persa nell'impaginazione» (P6→P7, in un tipo che
arriva alla lettura). Per le parole che arrivano ma nel ruolo sbagliato: matrice dei ruoli (corpo, nota, titolo, glossa, altro) fra la
verità e la lettura finale, sulle parole uguali, e blocchi della verità **fusi** (le parole di due blocchi veri in un blocco solo, almeno
metà di ciascuno) o **spezzati** (un blocco vero diviso in più blocchi con almeno un quarto ciascuno).

**Titoli, note, tabelle, didascalie, passo per passo** (stesse verità e stessi accoppiamenti della T3): quanti titoli veri sono ancora
riconoscibili a ogni passo (P3 regione di Heron di tipo titolo; P4 riga in grassetto o di corpo maggiore; P5-P7 nodo o segmento titolo) e
quanti titoli in più; note vere (P3 regione di Heron di tipo nota; P4 numero di nota riconosciuto e corpo minore; P5 nodo nota; P6
agganciata al richiamo; P7 segmento nota col salto); tabelle vere (P1 tabelle della richiesta di Apple, che l'app oggi scarta; P3 regioni di
Heron di tipo tabella; P7 annunciate come risorsa visiva); didascalie (P3 regioni di tipo didascalia; P7 segmenti didascalia). Ne esce la
**cascata delle perdite**, per lettore, per forma e per tipo di pagina (le situazioni del § 12, con le caselle sotto venti pagine segnate
come indicative).

**Punti d'osservazione nell'app** (decisione del maintainer: solo codice sotto `app/macos`, spenti di serie, non raggiungibili
dall'interfaccia, attivabili solo dalla riga di comando del laboratorio `scabomac-officina`): l'estrattore delle scansioni scrive, se e solo
se la riga di comando gli dà una cartella, le righe grezze, le regioni di Heron, le righe ordinate, il testo di GLM, le righe dopo la guardia
e le tabelle della richiesta di Apple; la riga di comando scrive il documento grezzo e il documento con le note. Con tutto spento il codice
dell'app fa esattamente ciò che faceva: lo provano (a) la rete sul parlato, (b) la vista del Mac contro l'iPad su 55 libri, (c) i test
d'unità del Mac, (d) la via delle scansioni rifatta con la riga di comando nuova e le varianti spente, che deve dare letture identiche al
byte a quelle del giro 1 sulle 185 pagine, nelle due scansioni e con i due lettori.

**Le varianti sperimentali** (stesso codice, spente di serie, accese una alla volta solo dalla riga di comando; nessuna si propone
all'utente: si propongono come decisioni, coi numeri):
- **A — richiesta classica di Apple**: `VNRecognizeTextRequest` (accurata, correzione linguistica, italiano e inglese: il ripiego che l'app
  ha già) al posto della struttura dei documenti con le opzioni predefinite; il resto identico; con i due lettori.
- **B — GLM senza la guardia stretta, col suo testo sulle regioni di Heron**: il testo di GLM è l'autorità; le righe di Apple servono solo
  da ancore di posizione: ogni parola di GLM prende la riga (quindi la regione e l'ordine di Heron) della parola di Apple a cui si allinea,
  le parole che GLM aggiunge prendono la riga della parola allineata precedente, le parole che solo Apple ha visto si tolgono.
- **C — guardia di GLM più larga**: come la guardia di oggi, più due aperture: le parole che GLM aggiunge in mezzo a una riga di Apple
  (fra due parole allineate della stessa riga) entrano; le corse di lunghezza diversa entrano anche fra righe diverse se si somigliano
  almeno 0,6 (oggi: stessa riga e 0,75). Si misurano anche i titoli in più (la guardia larga del giro del 2026-11-18 ne dava di più).
- **D — tabelle passate come tabelle**: le regioni di Heron di tipo tabella (e figura) sulle pagine lette diventano candidate delle risorse
  visive della catena, attraverso l'ingresso già pubblico della catena (`visualCandidatesOverride`), con la stessa guardia dell'iPad; due
  passate della riga di comando (prima l'estrazione, poi la catena con l'estrazione registrata e le candidate); con i due lettori.
- **E — rami dei codici sulle scansioni dei codici**: la porta dei codici (formato tascabile, produttore, corpo, § GenericPlugin) sulle
  scansioni non scatta perché il file non porta il produttore; la variante dichiara il produttore quando la geometria della pagina è quella
  dei codici; conta quante parole tornano dalle glosse e che cosa succede al resto; tocca solo v04 (campione contiguo e pagine singole).
- **F — sillabate ricomposte prima della catena** (via Apple): una riga che finisce con un trattino dopo una lettera, seguita nella stessa
  regione da una riga che comincia con una minuscola, si unisce alla prima parola della riga dopo, senza il trattino.
- **Z — combinazione** delle varianti che migliorano senza peggiorare (scelta dopo aver visto le singole, quindi dichiarata come
  stima del potenziale, non come misura indipendente).
Per ciascuna: lettere, cifre, parole perse e inventate (metro della T1), titoli (T2 sulle 34 pagine e T3), note trovate e agganciate,
tabelle annunciate, ordine (tau sulle 34 pagine, due colonne), tempo a pagina, e dove una variante migliora un aspetto peggiorandone un
altro. Confronti appaiati con la via di oggi sulle stesse pagine, intervallo al 95 % per ricampionamento delle pagine (§ 6.6).

**Lo scarto fra la richiesta classica di Apple e docling sul codice a due colonne** (residuo del giro 1, § 16.5): controllo semantico sulle
pagine del campione del codice, uscita per uscita (righe classiche dello strumento contro il testo di docling, che usa la stessa API), con la
tassonomia del § 7, finché la causa si vede nella pagina o nel codice di docling; tetto di quaranta minuti senza progresso misurabile.

### 17.2 Parte 1 — I modelli nuovi

Stesso banco (185 pagine, tre forme), stesse regole del giro 1 (§§ 3, 5, 6): ogni modello su tutte le pagine per i suoi compiti, senza
scarti dopo un primo risultato cattivo; temperatura 0, decodifica greedy, semi fissi dove si può; recinto senza rete e sonda per ogni
corsa; corse di qualità a priorità bassa (`nice -n 10`), un modello pesante alla volta; tempi ed energia a priorità normale solo a Mac
libero (carico annotato; se no, in coda per la notte). Per ogni modello: licenza (file di licenza e scheda), motore, versione, impronta dei
pesi (sha256 contro quella pubblicata), parametri, tutte le misure del giro 1 (T1-T7, robustezza, ripetibilità sul sottoinsieme fisso dove
il tempo lo consente). **Sicurezza:** pesi solo dalla fonte ufficiale con impronta pubblicata; un GGUF della comunità senza impronta
ufficiale non si usa (se l'editore pubblica i pesi originali e llama.cpp sa convertirli, si convertono qui con llama.cpp al tag ufficiale e
lo si dichiara). **Banco contro nativo:** docling-layout-egret si prova anche in Core ML con la via di Heron (conversione, porto Swift),
da riga di comando nel laboratorio, contro la forma Python; un lettore che gira con llama.cpp si misura con lo stesso motore dell'app.
Ordine (§ 11.4): docling-layout-egret (nelle taglie di docling 2.150.1), Xiaomi-OCR-0, PP-DocLayoutV3, MiniCPM-OCR-1.0, Falcon-OCR,
Unlimited-OCR-2, dots.ocr, DeepSeek-OCR-2, Qianfan-OCR; ci si ferma quando il calcolo esce dal perimetro e il resto va nell'elenco;
chandra-ocr-2 e jina-ocr-v1 fuori per licenza (solo le schede). I modelli che danno solo regioni (egret, PP-DocLayoutV3) si misurano nella
struttura come docling e come Heron: dentro docling sulle tre forme, e sulle scansioni anche con le righe grezze di Apple dentro le loro
regioni (come Heron nell'app).

### 17.3 Parte 3 — Le combinazioni

Collante nel laboratorio (Python), sulle uscite già fatte, senza corse nuove dei modelli: il testo di uno sulle regioni e nell'ordine di un
altro. Allineamento: le parole del lettore si allineano (sequenza delle parole normalizzate) a quelle del modello di struttura, che hanno
il riquadro; ogni parola prende la regione della parola a cui si allinea, le parole non allineate quella della precedente; poi le regioni
nell'ordine e coi tipi del modello di struttura. Combinazioni: testo di Surya sulle regioni di Heron (l'immagine, come nell'app); testo di
GLM sulle regioni e nell'ordine di docling e di docling-layout-egret; testo di GLM nell'ordine di Granite; il migliore dei lettori nuovi
sulle regioni di Heron. Si misurano con le stesse tabelle; una combinazione «batte» un modello da solo se la differenza appaiata esce
dall'intervallo dello zero. Per ciascuna: se sarebbe possibile in un'app dello store (licenza dei pesi e del codice, motore nativo).

### 17.4 Parte 4 — Le scansioni vere, dal materiale pubblico

Fonte: il sito ufficiale della Banca d'Italia (tracce delle prove dei concorsi, in particolare le batterie di domande a risposta multipla
delle preselezioni), con indirizzo e data; si controlla che siano scansioni (nessun livello di testo). Un insieme dichiarato di pagine,
descritte con le caratteristiche del § 4.2 più quelle delle scansioni vere (grana, pagina storta, ombre, timbri, segni a mano) e delle
crocette (domande numerate, opzioni, griglie). **Verità** su un campione dichiarato: trascrizione di Code dalla pagina a forte
ingrandimento, aiutata dal confronto delle uscite di più modelli; poi verifica alla cieca di un sotto-agente nuovo sulle stesse pagine e
dichiarazione dell'affidabilità (accordo parola per parola). Si misurano tutti i lettori e i modelli di struttura del banco su quelle
pagine, con le misure delle crocette: ordine delle domande, legame fra domanda e opzioni, opzioni perse o fuse; e si confronta il
comportamento con quello sulle scansioni costruite. Nel repo solo numeri e descrizioni.

### 17.5 Parte 5 — Il controllo semantico completo

Campione pieno: le 37 pagine distinte già congelate (`banco/CAMPIONE_SEMANTICO.json`, sha256 `c77e87cf…`) più tutte le pagine che le misure
segnalano come anomale (regola del § 8), per tutti i modelli, nuovi compresi, e per le varianti della Parte 2 dove cambiano la pagina.
Stessa tassonomia (§ 7) con la causa nella pagina. Prova alla cieca con un sotto-agente nuovo, che non sa quale modello ha prodotto quale
uscita, su tutte le coppie del fulcro (docling contro Heron nell'app; GLM a piena precisione contro GLM nell'app; Surya e Marker contro la
via GLM dell'app) e sul confronto fra il migliore dei nuovi e il migliore dei vecchi; si riporta l'accordo col mio giudizio. Quando sbaglia
la verità si corregge con una nota e si ricalcola per tutti (§ 4.3).

### 17.6 Parte 6 — I livelli del report scritti in questo giro

Dopo il report del giro 1 e senza testo dei volumi: rendimento per situazione di pagina incrociato con compito e modello; incroci in cui
un modello cambia comportamento; per ogni casella il migliore, lo scarto dagli altri e il numero di pagine (indicative sotto venti);
diagnostica per modello; la cascata delle perdite e le varianti; le combinazioni; qualità contro costo (qualità guadagnata per secondo,
gigabyte e joule in più); classifica e valutazione qualitativa per compito, situazione e generale, dopo i numeri; le scansioni vere contro
le costruite; i residui del giro 1 (numeri con la verità a pagina singola, ordine con intervalli per tutte le coppie, energia della via GLM
dell'app dal vivo se il Mac è libero, impronta di ogni strumento nel registro della sua corsa: da questo giro ogni corsa la scrive); le
risposte aggiornate alle cinque domande e alle ipotesi; trenta-quaranta frasi pronte per la radio, ciascuna col numero che la regge e il
rimando alla tabella, raggruppate per tema (banco contro app; quale modello per quale compito; che cosa arriva a chi ascolta; costi;
scansioni vere contro costruite; sorprese). Livelli del § 9: questo giro scrive i livelli 4 (diagnosi semantica completa) e 5 (classifica).

### 17.7 Check-up (campo, 10:41-10:44; tre consultazioni: PyPI, GitHub, API di Hugging Face)

Nessuna versione nuova rispetto al giro 1 per i modelli e i motori misurati: docling 2.150.1 (2026-11-14), surya-ocr 0.24.0
(2026-11-13), marker-pdf 2.2.0 (2026-11-12), transformers 5.23.0, torch 2.15.0, coremltools 9.0; GLM-OCR GGUF dell'app `65a42de1`,
GLM-OCR ufficiale `2e85a628`, Surya 2.5 GGUF `eb78671a`, Granite Docling GGUF `684c1800`, Heron `8f39ad3c`, tutti alla stessa revisione.
Unica novità: le build numerate di llama.cpp vanno avanti (b12532 del 2026-11-19 alle 04:45; la release segnata «Latest» resta v1.0.0).
Licenze di docling-layout-egret medium, large e xlarge (revisioni `77ede7cc`, `fff417c7`, `23857d16`, 2026-07-31): Apache-2.0 (tag della
scheda; il file di licenza si verifica all'installazione).
<!-- METODO2:fine -->

<!-- G2:inizio -->

## 18. Giro 2, Parte 2 — Dove la catena delle scansioni dell'app perde le parole (campo)

<!-- PARTE2:inizio -->
**Come si è misurato.** Punti d'osservazione e varianti sperimentali nel solo codice del Mac (`89924eb`, `9b588fd`), spenti di serie e
raggiungibili solo da `scabomac-officina` (§ 17.1): l'estrattore scrive i passi P1-P3 per pagina, la riga di comando il documento grezzo
(P5) e quello con le note (P6), l'estrazione (P4) e la lettura (P7). **Prova d'identità** (campo): con le varianti spente e l'osservazione
accesa, la via delle scansioni rifatta dà letture identiche al byte a quelle del giro 1 per tutti i 52 documenti in ciascuna delle quattro
configurazioni (due scansioni, due lettori: 208 letture distinte) e righe delle pagine lette identiche su 4 × 185; la verità rifatta con la riga di comando nuova è identica al byte (208 file); con l'officina finale
del ramo (`9b588fd`) lo stesso controllo dà ancora letture e pagine identiche (§ 24). La cascata usa l'apostrofo unificato (§ 10): con la verità e il metro della T1 il primo passo
coincide con le righe grezze della T1 e l'ultimo con la lettura dell'app.

**La risposta in una riga.** Il lettore perde poco; la catena perde soprattutto in un punto: **le righe che classifica come glosse a margine
e poi non legge**. Sulla via di Apple il lettore perde il 2,7 per cento delle parole, la classificazione ne recupera 1,3 punti (ricompone le
parole sillabate a fine riga), i tipi che la catena non legge ne tolgono 4,1 e la lettura finale perde il 5,6; sulla via di GLM il lettore
perde l'1,1; al passo della guardia il metro sale al 2,3, ma di netto la guardia toglie e rimette quasi le stesse parole (0,82 e 0,81 per
cento delle parole vere, attribuzione esatta): il salto viene dalle sillabate di Apple, che tornano spezzate e che la classificazione
ricompone (recupera 1,3 punti); i tipi non letti tolgono 4,2 e la lettura finale perde il 5,2 (tabelle T8-T10).

### Tabella T8 — La cascata delle parole lungo la via delle scansioni dell'app (179 pagine; parole perse %, metro della T1 con l'apostrofo unificato, § 10)

| via, forma | P1 lettore | P2 guardia | P3 Heron | P4 corpo | P5 classificazione | P6 note | P6r tipi letti | P7 lettura finale | perse in più dopo il lettore (punti) |
|---|---|---|---|---|---|---|---|---|---|
| Apple + Heron (via di oggi), pulita | 2,69 | — | 2,69 | 2,69 | 1,44 | 1,44 | 5,58 | 5,58 | 2,88 |
| Apple + Heron (via di oggi), degradata | 2,64 | — | 2,64 | 2,64 | 1,32 | 1,32 | 4,71 | 4,71 | 2,07 |
| GLM + guardia + Heron (via di oggi), pulita | 1,08 | 2,30 | — | 2,30 | 1,02 | 1,02 | 5,19 | 5,18 | 4,10 |
| GLM + guardia + Heron (via di oggi), degradata | 1,01 | 2,28 | — | 2,28 | 0,93 | 0,93 | 4,35 | 4,35 | 3,34 |

Attribuzione esatta (ogni parola della verità al passo in cui si perde, in avanti, con i recuperi; % delle parole vere; § 17.1):

| via, forma | parole vere | non lette dal lettore | guardia: perse / recuperate | Heron o variante | costruzione del corpo | classificazione: perse / recuperate | fuori dalla lettura per tipo (di cui glosse) | impaginazione | perse in tutto |
|---|---|---|---|---|---|---|---|---|---|
| Apple + Heron, pulita | 58486 | 2,13 | n.a. | 0,00 | 0,00 | 0,16 / 2,00 | 4,14 (4,13) | 0,01 | 6,44 |
| Apple + Heron, degradata | 58486 | 2,08 | n.a. | 0,00 | 0,00 | 0,13 / 1,98 | 3,44 (3,43) | 0,01 | 5,65 |
| GLM + guardia + Heron, pulita | 58486 | 0,48 | 0,82 / 0,81 | — | 0,00 | 0,12 / 1,97 | 4,21 (4,20) | 0,01 | 5,64 |
| GLM + guardia + Heron, degradata | 58486 | 0,47 | 0,84 / 0,72 | — | 0,01 | 0,10 / 1,96 | 3,49 (3,48) | 0,01 | 4,91 |

Nota: le colonne dell'attribuzione esatta sommano a «perse in tutto» (i recuperi sono parole perse a un passo prima e ritrovate, già tolte dalle colonne delle perdite; oltre a quelli della guardia e della classificazione ci sono recuperi minimi al passo P7, 5-7 parole con Apple, e al P4 con GLM, 0,01 per cento). Con GLM la guardia toglie e rimette quasi le stesse parole: di netto quasi nulla; il salto della prima tabella al passo P2 viene dalle sillabate di Apple, che la guardia riporta spezzate (lettere sbagliate da 0,08 a 0,44 per cento) e la classificazione ricompone. Il totale è più alto della perdita della prima tabella perché qui il conteggio è esatto, parola per parola: una parola letta con una lettera sbagliata conta come persa, mentre il metro della T1 la accoppia per somiglianza e la conta fra le lette male.

### Tabella T9 — Titoli, note, tabelle e didascalie passo per passo (185 pagine; verità della T3)

| via, forma | titoli: P3 Heron / P4 grassetto / P5 classificazione / P7 lettura (su 80; in più alla lettura) | note trovate: P3 / P5 / P6 / P7 (su 267) | note agganciate al richiamo, P7 | tabelle: P1 Apple / P3 Heron / P7 annunciate (su 19) | didascalie: P3 / P5 / P7 (su 5) |
|---|---|---|---|---|---|
| Apple + Heron, pulita | 49 / 44 / 31 / 31 (101) | 200 / 158 / 186 / 186 | 35 | 18 / 19 / 0 | 5 / 0 / 0 |
| Apple + Heron, degradata | 47 / 43 / 31 / 31 (91) | 194 / 132 / 193 / 199 | 23 | 17 / 19 / 0 | 5 / 0 / 0 |
| GLM + guardia + Heron, pulita | 49 / 45 / 31 / 31 (99) | 200 / 153 / 186 / 186 | 35 | 18 / 19 / 0 | 5 / 0 / 0 |
| GLM + guardia + Heron, degradata | 47 / 43 / 31 / 31 (94) | 194 / 119 / 193 / 199 | 25 | 17 / 19 / 0 | 5 / 0 / 0 |

### Tabella T10 — Dove si perdono le parole, per situazione di pagina, scansione pulita (attribuzione esatta pagina per pagina, % delle parole vere; pagine rade escluse da tutte le righe; caselle con meno di 20 pagine indicative)

| situazione | pagine | via | non lette dal lettore | tolte dalla guardia | fuori dalla lettura per tipo | note spostate di pagina (non perse) | altro | perse in tutto |
|---|---|---|---|---|---|---|---|---|
| tutte | 117 | Apple | 3,22 | n.a. | 3,67 | 1,77 | 0,31 | 7,20 |
| maiuscoletto (indicativa) | 14 | Apple | 2,93 | n.a. | 18,35 | 0,00 | 0,42 | 21,70 |
| testatina_maiuscoletto (indicativa) | 13 | Apple | 2,64 | n.a. | 16,54 | 11,00 | 0,56 | 19,74 |
| due_colonne (indicativa) | 19 | Apple | 2,78 | n.a. | 15,79 | 7,57 | 0,59 | 19,16 |
| codici | 23 | Apple | 2,77 | n.a. | 13,43 | 6,44 | 0,64 | 16,84 |
| elenchi (indicativa) | 12 | Apple | 1,75 | n.a. | 10,75 | 0,00 | 0,56 | 13,06 |
| titoli_piu_livelli | 27 | Apple | 5,00 | n.a. | 9,67 | 0,04 | 0,70 | 15,36 |
| pagina_densa | 47 | Apple | 4,69 | n.a. | 6,69 | 3,23 | 0,47 | 11,85 |
| margini_stretti | 70 | Apple | 3,94 | n.a. | 5,29 | 2,54 | 0,35 | 9,58 |
| titoli | 71 | Apple | 3,34 | n.a. | 5,19 | 0,02 | 0,41 | 8,94 |
| testatine_e_pie | 87 | Apple | 3,53 | n.a. | 4,39 | 2,12 | 0,34 | 8,26 |
| corsivi | 96 | Apple | 3,56 | n.a. | 4,18 | 2,01 | 0,34 | 8,08 |
| richiami_in_apice | 50 | Apple | 4,81 | n.a. | 3,97 | 0,02 | 0,43 | 9,22 |
| note_dense (indicativa) | 16 | Apple | 4,58 | n.a. | 3,30 | 0,00 | 0,22 | 8,11 |
| glosse_a_margine | 25 | Apple | 2,16 | n.a. | 1,89 | 0,00 | 0,07 | 4,12 |
| note_presenti | 58 | Apple | 4,29 | n.a. | 1,81 | 0,02 | 0,36 | 6,47 |
| sommari_e_indici (indicativa) | 3 | Apple | 2,14 | n.a. | 0,09 | 0,00 | 0,00 | 2,23 |
| tabelle (indicativa) | 2 | Apple | 2,13 | n.a. | 0,00 | 0,00 | 0,00 | 2,13 |
| figure_e_didascalie (indicativa) | 3 | Apple | 1,96 | n.a. | 0,00 | 0,00 | 0,00 | 1,96 |
| tutte | 117 | GLM | 1,62 | 0,87 | 3,73 | 1,76 | 0,24 | 6,46 |
| maiuscoletto (indicativa) | 14 | GLM | 1,92 | 0,91 | 18,43 | 0,00 | 0,38 | 21,65 |
| testatina_maiuscoletto (indicativa) | 13 | GLM | 1,58 | 0,85 | 16,84 | 10,98 | 0,52 | 19,78 |
| due_colonne (indicativa) | 19 | GLM | 1,75 | 0,87 | 15,91 | 7,56 | 0,54 | 19,07 |
| codici | 23 | GLM | 1,60 | 0,87 | 13,66 | 6,43 | 0,60 | 16,74 |
| elenchi (indicativa) | 12 | GLM | 0,57 | 0,86 | 10,93 | 0,00 | 0,50 | 12,86 |
| titoli_piu_livelli | 27 | GLM | 2,73 | 1,24 | 9,85 | 0,02 | 0,50 | 14,32 |
| pagina_densa | 47 | GLM | 2,49 | 1,28 | 6,73 | 3,21 | 0,38 | 10,89 |
| margini_stretti | 70 | GLM | 1,97 | 1,08 | 5,32 | 2,53 | 0,26 | 8,63 |
| titoli | 71 | GLM | 1,70 | 0,93 | 5,29 | 0,01 | 0,31 | 8,23 |
| testatine_e_pie | 87 | GLM | 1,76 | 0,96 | 4,46 | 2,10 | 0,26 | 7,44 |
| corsivi | 96 | GLM | 1,81 | 0,96 | 4,25 | 2,00 | 0,27 | 7,29 |
| richiami_in_apice | 50 | GLM | 2,46 | 1,26 | 4,08 | 0,01 | 0,36 | 8,16 |
| note_dense (indicativa) | 16 | GLM | 2,87 | 1,25 | 3,34 | 0,00 | 0,26 | 7,71 |
| sommari_e_indici (indicativa) | 3 | GLM | 0,17 | 0,86 | 1,88 | 0,00 | 0,00 | 2,91 |
| glosse_a_margine | 25 | GLM | 0,93 | 0,71 | 1,87 | 0,00 | 0,16 | 3,67 |
| note_presenti | 58 | GLM | 2,13 | 1,21 | 1,84 | 0,01 | 0,27 | 5,45 |
| tabelle (indicativa) | 2 | GLM | 0,09 | 0,94 | 0,00 | 0,00 | 0,00 | 1,02 |
| figure_e_didascalie (indicativa) | 3 | GLM | 0,65 | 0,73 | 0,00 | 0,00 | 0,00 | 1,39 |

Nota: attribuzione pagina per pagina, approssimata dove la verità colloca le note su un'altra pagina (colonna «note spostate di pagina») e dove un capoverso attraversa più pagine: per questo le pagine rade sono escluse da tutte le righe (§ 10); «tutte» qui vale più della perdita per documento della T8.

### Tabella T11 — Le varianti della via delle scansioni contro la via di oggi (stesse pagine; valore della variante, poi differenza; * = intervallo al 95 % che esclude lo zero; «perse %» col metro per pagina della T4, non della T8; il tau sulle pagine appaiate fra le 34, 29-33 secondo la riga, per cui il valore di partenza cambia da riga a riga)

| variante, via, forma | lettere % | cifre % | perse % | plausibili ‰ | titoli trovati % | titoli in più per documento | note agganciate % | tabelle annunciate % | testatine nel flusso % | richiami letti % | ordine 2 colonne % | tau (34 pagine) |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| A richiesta classica di Apple, Apple, pulita | 0,10 (-0,11*) | 0,45 (-0,28*) | 5,70 (-0,74) | 1,71 (-0,96*) | 38,75 (+0,00) | 1,79 (-0,15) | 18,35 (+5,24) | 0,00 (+0,00) | 24,32 (+5,41*) | 24,17 (+19,91*) | 88,46 (+1,61) | 0,864 (-0,016) |
| A richiesta classica di Apple, Apple, degradata | 0,14 (-0,09*) | 0,62 (-0,04) | 5,19 (-0,48) | 1,93 (-0,63*) | 38,75 (+0,00) | 2,25 (+0,50) | 10,86 (+2,25) | 0,00 (+0,00) | 24,32 (+2,10) | 16,59 (+9,48*) | 85,59 (+1,48) | 0,869 (+0,028) |
| F sillabate ricomposte, Apple, pulita | 0,20 (-0,01) | 0,73 (+0,00) | 6,34 (-0,10) | 2,68 (+0,02) | 38,75 (+0,00) | 2,35 (+0,40*) | 10,49 (-2,62) | 0,00 (+0,00) | 19,82 (+0,90) | 4,27 (+0,00) | 88,79 (+1,94*) | 0,887 (+0,003) |
| F sillabate ricomposte, Apple, degradata | 0,23 (-0,01) | 0,67 (+0,01) | 5,78 (+0,11) | 2,56 (+0,00) | 37,50 (-1,25) | 2,65 (+0,90*) | 6,74 (-1,87) | 0,00 (+0,00) | 23,12 (+0,90) | 7,11 (+0,00) | 84,32 (+0,21) | 0,848 (+0,007) |
| E porta dei codici aperta, Apple, pulita | 0,21 (+0,00) | 0,73 (+0,00) | 6,46 (+0,02) | 2,67 (+0,00) | 42,50 (+3,75) | 1,83 (-0,12*) | 13,11 (+0,00) | 0,00 (+0,00) | 19,52 (+0,60) | 4,27 (+0,00) | 87,98 (+1,13) | 0,907 (+0,023) |
| E porta dei codici aperta, Apple, degradata | 0,23 (-0,00) | 0,63 (-0,02) | 5,69 (+0,03*) | 2,56 (+0,00) | 41,25 (+2,50) | 1,69 (-0,06) | 8,61 (+0,00) | 0,00 (+0,00) | 21,92 (-0,30) | 7,11 (+0,00) | 84,58 (+0,47) | 0,850 (+0,009) |
| D tabelle di Heron passate come tabelle, Apple, pulita | 0,21 (+0,00) | 0,73 (+0,00) | 6,44 (+0,00) | 2,67 (+0,00) | 38,75 (+0,00) | 1,94 (+0,00) | 13,11 (+0,00) | 94,74 (+94,74*) | 18,92 (+0,00) | 4,27 (+0,00) | 86,85 (+0,00) | 0,872 (+0,000) |
| D tabelle di Heron passate come tabelle, Apple, degradata | 0,23 (+0,00) | 0,66 (+0,00) | 5,67 (+0,00) | 2,56 (+0,00) | 38,75 (+0,00) | 1,75 (+0,00) | 8,61 (+0,00) | 89,47 (+89,47*) | 22,22 (+0,00) | 7,11 (+0,00) | 84,11 (+0,00) | 0,825 (+0,000) |
| D' tabelle di Apple passate come tabelle, Apple, pulita | 0,21 (+0,00) | 0,73 (+0,00) | 6,44 (+0,00) | 2,67 (+0,00) | 38,75 (+0,00) | 1,94 (+0,00) | 13,11 (+0,00) | 89,47 (+89,47*) | 18,92 (+0,00) | 4,27 (+0,00) | 86,85 (+0,00) | 0,880 (+0,000) |
| D' tabelle di Apple passate come tabelle, Apple, degradata | 0,23 (+0,00) | 0,66 (+0,00) | 5,67 (+0,00) | 2,56 (+0,00) | 38,75 (+0,00) | 1,75 (+0,00) | 8,61 (+0,00) | 84,21 (+84,21*) | 22,22 (+0,00) | 7,11 (+0,00) | 84,11 (+0,00) | 0,836 (+0,000) |
| Z combinazione (A + D + E; per GLM anche B), Apple, pulita | 0,10 (-0,11*) | 0,45 (-0,28*) | 5,71 (-0,73) | 1,71 (-0,96*) | 42,50 (+3,75) | 1,67 (-0,27) | 18,35 (+5,24) | 84,21 (+84,21*) | 24,32 (+5,41*) | 24,17 (+19,91*) | 88,46 (+1,61) | 0,875 (+0,007) |
| Z combinazione (A + D + E; per GLM anche B), Apple, degradata | 0,14 (-0,09*) | 0,57 (-0,08) | 5,21 (-0,45) | 1,93 (-0,63*) | 42,50 (+3,75) | 2,17 (+0,42) | 10,86 (+2,25) | 94,74 (+94,74*) | 24,32 (+2,10) | 16,59 (+9,48*) | 85,59 (+1,48) | 0,872 (+0,047) |
| egret-medium al posto di Heron, Apple, pulita | 0,21 (+0,00) | 0,73 (+0,00) | 6,44 (+0,00) | 2,67 (+0,00) | 38,75 (+0,00) | 1,54 (-0,40) | 12,73 (-0,37) | 0,00 (+0,00) | 19,22 (+0,30) | 4,27 (+0,00) | 84,04 (-2,82*) | 0,891 (+0,007) |
| egret-medium al posto di Heron, Apple, degradata | 0,23 (+0,00) | 0,66 (+0,00) | 5,64 (-0,03) | 2,58 (+0,02) | 38,75 (+0,00) | 1,71 (-0,04) | 8,99 (+0,37) | 0,00 (+0,00) | 22,52 (+0,30) | 7,58 (+0,47) | 85,51 (+1,40) | 0,825 (-0,016) |
| egret-large al posto di Heron, Apple, pulita | 0,21 (-0,00) | 0,73 (+0,00) | 6,48 (+0,04) | 2,67 (+0,00) | 40,00 (+1,25) | 1,87 (-0,08) | 10,11 (-3,00) | 0,00 (+0,00) | 19,22 (+0,30) | 4,27 (+0,00) | 86,79 (-0,06) | 0,888 (+0,004) |
| egret-large al posto di Heron, Apple, degradata | 0,23 (+0,00) | 0,69 (+0,04) | 5,55 (-0,12) | 2,56 (+0,00) | 40,00 (+1,25) | 1,77 (+0,02) | 9,74 (+1,12) | 0,00 (+0,00) | 22,52 (+0,30) | 7,11 (+0,00) | 84,58 (+0,47) | 0,837 (-0,004) |
| egret-xlarge al posto di Heron, Apple, pulita | 0,21 (+0,00) | 0,73 (+0,00) | 6,49 (+0,05) | 2,67 (+0,00) | 41,25 (+2,50) | 1,15 (-0,79) | 10,86 (-2,25) | 0,00 (+0,00) | 19,22 (+0,30) | 4,27 (+0,00) | 83,96 (-2,89) | 0,891 (+0,007) |
| egret-xlarge al posto di Heron, Apple, degradata | 0,23 (+0,00) | 0,67 (+0,01) | 5,67 (+0,00) | 2,58 (+0,02) | 40,00 (+1,25) | 1,81 (+0,06) | 10,11 (+1,50) | 0,00 (+0,00) | 22,52 (+0,30) | 7,58 (+0,47) | 85,51 (+1,40) | 0,824 (-0,017) |
| A richiesta classica di Apple, GLM, pulita | 0,10 (-0,02) | 0,22 (-0,08) | 5,43 (-0,59) | 1,40 (-0,55*) | 38,75 (+0,00) | 1,77 (-0,13) | 29,59 (+16,48) | 0,00 (+0,00) | 24,62 (+4,80*) | 55,92 (+2,84) | 88,89 (+2,03) | 0,851 (-0,006) |
| A richiesta classica di Apple, GLM, degradata | 0,12 (-0,03) | 0,27 (-0,07) | 4,91 (-0,38) | 1,54 (-0,38) | 38,75 (+0,00) | 2,21 (+0,40) | 25,47 (+16,10*) | 0,00 (+0,00) | 24,02 (+0,60) | 60,19 (+1,90) | 86,02 (+0,91) | 0,851 (+0,026) |
| B GLM senza guardia stretta, GLM, pulita | 0,09 (-0,03*) | 0,22 (-0,08) | 6,16 (+0,14) | 0,27 (-1,68*) | 35,00 (-3,75) | 2,10 (+0,19) | 24,34 (+11,24) | 0,00 (+0,00) | 12,01 (-7,81*) | 55,45 (+2,37) | 88,31 (+1,46) | 0,929 (+0,062*) |
| B GLM senza guardia stretta, GLM, degradata | 0,10 (-0,06*) | 0,30 (-0,04) | 5,82 (+0,52) | 0,29 (-1,62*) | 35,00 (-3,75) | 2,52 (+0,71) | 20,22 (+10,86) | 0,00 (+0,00) | 12,31 (-11,11*) | 63,51 (+5,21*) | 89,22 (+4,12*) | 0,910 (+0,085*) |
| C guardia larga, GLM, pulita | 0,11 (-0,01) | 0,33 (+0,02) | 5,94 (-0,08) | 1,68 (-0,27*) | 38,75 (+0,00) | 2,21 (+0,31) | 13,11 (+0,00) | 0,00 (+0,00) | 20,42 (+0,60) | 54,98 (+1,90) | 88,74 (+1,89) | 0,873 (+0,011) |
| C guardia larga, GLM, degradata | 0,16 (+0,00) | 0,39 (+0,05) | 5,33 (+0,03) | 1,66 (-0,26*) | 38,75 (+0,00) | 2,25 (+0,44*) | 6,74 (-2,62) | 0,00 (+0,00) | 23,42 (+0,00) | 60,19 (+1,90*) | 85,04 (-0,06) | 0,835 (+0,010*) |
| E porta dei codici aperta, GLM, pulita | 0,12 (+0,00) | 0,30 (+0,00) | 6,04 (+0,02) | 1,95 (+0,00) | 42,50 (+3,75) | 1,81 (-0,10*) | 13,11 (+0,00) | 0,00 (+0,00) | 20,12 (+0,30) | 53,08 (+0,00) | 87,98 (+1,13) | 0,884 (+0,022) |
| E porta dei codici aperta, GLM, degradata | 0,15 (-0,00) | 0,32 (-0,02) | 5,32 (+0,02*) | 1,92 (+0,00) | 41,25 (+2,50) | 1,75 (-0,06) | 9,36 (+0,00) | 0,00 (+0,00) | 23,12 (-0,30) | 58,29 (+0,00) | 85,53 (+0,43) | 0,834 (+0,009) |
| D tabelle di Heron passate come tabelle, GLM, pulita | 0,12 (+0,00) | 0,30 (+0,00) | 6,02 (+0,00) | 1,95 (+0,00) | 38,75 (+0,00) | 1,90 (+0,00) | 13,11 (+0,00) | 89,47 (+89,47*) | 19,82 (+0,00) | 53,08 (+0,00) | 86,85 (+0,00) | 0,848 (+0,000) |
| D tabelle di Heron passate come tabelle, GLM, degradata | 0,15 (+0,00) | 0,34 (+0,00) | 5,30 (+0,00) | 1,92 (+0,00) | 38,75 (+0,00) | 1,81 (+0,00) | 9,36 (+0,00) | 89,47 (+89,47*) | 23,42 (+0,00) | 58,29 (+0,00) | 85,11 (+0,00) | 0,807 (+0,000) |
| Z combinazione (A + D + E; per GLM anche B), GLM, pulita | 0,09 (-0,02) | 0,22 (-0,08) | 5,89 (-0,13) | 0,27 (-1,68*) | 37,50 (-1,25) | 1,92 (+0,02) | 25,09 (+11,98) | 89,47 (+89,47*) | 11,71 (-8,11*) | 54,50 (+1,42) | 87,55 (+0,70) | 0,905 (+0,046*) |
| Z combinazione (A + D + E; per GLM anche B), GLM, degradata | 0,10 (-0,06*) | 0,28 (-0,06) | 5,36 (+0,06) | 0,29 (-1,62*) | 37,50 (-1,25) | 2,04 (+0,23) | 27,34 (+17,98) | 84,21 (+84,21*) | 12,31 (-11,11*) | 61,61 (+3,32) | 88,94 (+3,83*) | 0,908 (+0,095*) |
| egret-medium al posto di Heron, GLM, pulita | 0,12 (+0,01*) | 0,32 (+0,01) | 6,03 (+0,01) | 1,98 (+0,03) | 38,75 (+0,00) | 1,50 (-0,40) | 11,98 (-1,12) | 0,00 (+0,00) | 19,82 (+0,00) | 53,08 (+0,00) | 84,04 (-2,82*) | 0,871 (+0,009) |
| egret-medium al posto di Heron, GLM, degradata | 0,15 (-0,00) | 0,41 (+0,07) | 5,29 (-0,01) | 1,92 (+0,00) | 38,75 (+0,00) | 1,73 (-0,08) | 9,74 (+0,37) | 0,00 (+0,00) | 23,42 (+0,00) | 58,29 (+0,00) | 86,38 (+1,28) | 0,810 (-0,014) |

**Dove finiscono le parole perse** (campo, attribuzione esatta parola per parola):
- **Glosse fittizie dei codici.** L'attribuzione esatta manda fuori dalla lettura, in nodi «glossa», 2.416 parole vere sulla scansione pulita
  con Apple (4,13 per cento, T8). Delle parole che finiscono in nodi «glossa» (2.679, contando anche quelle che il lettore aveva già perso o
  storpiato; `misure/p2/glosse.json`) il 93 per cento viene dal campione del codice a due colonne (2.493) e quasi tutto il resto da altre pagine di codici (v04, v05).
  Nella pagina sono **le note in corpo minore e in corsivo dentro una delle due colonne** (corpo vero 6,5 punti, stimato 6), non testo a
  margine: la catena sulla scansione calcola una sola colonna del corpo per la pagina, giudica quelle righe «di corpo da nota fuori dalla
  colonna» e le fa glosse laterali (regola `isLateralGloss` del tronco comune, ScaboCore), che la lettura non legge. Aprire la porta dei rami
  dei codici sulla scansione (variante E) non cambia nulla qui: i 46 nodi restano glosse, perché la regola sta nel tronco comune a tutti i
  rami. Sulle pagine a due colonne e dei   codici le parole fuori dalla lettura sono il 13-16 per cento (T10).
- **Glosse vere dei manuali non riconosciute.** Sulle pagine con glosse a margine vere la scansione quasi non le riconosce: nel manuale
  A_c1_note 10 parole in nodi «glossa» contro 291 della stessa catena sulla forma col testo; sulle pagine di v26 e v30 da 0 a 3 contro 134
  (`misure/p2/glosse.json`): finiscono nel corpo, fuse nelle righe vicine (§ 15.2).
- **Titoli.** Dei 80 titoli veri, le regioni di Heron ne riconoscono 49 come titoli, l'estrazione ne porta 44-45 in grassetto, la
  classificazione ne tiene 31 (T9). Dei 45 titoli in grassetto la classificazione ne rende titoli 20 (`misure/p2/titoli_persi.txt`); gli altri 25 restano corpo (11), finiscono
  dentro un capoverso (12) o in una nota (2), benché 22 su 25 abbiano un corpo stimato più grande del testo della pagina (da 1,1 a 2,2 volte).
- **Note.** Le regioni di Heron trovano 194-200 delle 267 note; la classificazione ne riconosce 119-158, l'aggancio le riporta a 186-199 e ne
  lega al richiamo 23-35 (T9). Sulla degradata la lettura finale ne conta qualcuna più del passo P6 (199 contro 193): non spiegato in
  questo giro.
- **Tabelle e didascalie.** La richiesta dei documenti di Apple riconosce 17-18 tabelle su 19, Heron 19 su 19; la lettura ne annuncia 0. Le
  didascalie: Heron 5 su 5, la lettura 0.
- **Granularità** (campo; nodi della classificazione della scansione, P5, contro i nodi della stessa catena sul PDF col testo, sovrapposti
  per pezzi di tre parole consecutive; 325 blocchi veri di almeno otto parole): spezzati 66-71, fusi 65-72, senza blocco corrispondente
  4-5, uguale con Apple e con GLM sulle due scansioni: circa un blocco su cinque arriva spezzato e uno su cinque fuso col vicino.
- **La guardia di GLM** toglie lo 0,82 per cento delle parole vere (le parole che GLM legge dove Apple non vede nulla) e ne rimette lo
  0,81 (parole che Apple legge e GLM no): di netto quasi nulla sulla pulita (0,84 e 0,72 sulla degradata; attribuzione esatta, T8).
- **Per situazione** (T10): le pagine rade sono escluse, perché il metro per pagina non regge dove un capoverso attraversa più pagine (§ 10, 12:15).

### 18.2 Le varianti: che cosa danno e che cosa costano (campo, T11)

Confronti appaiati con la via di oggi sulle stesse pagine, intervallo al 95 % per ricampionamento delle pagine (10.000, seme fisso); «*»
quando l'intervallo esclude lo zero. Nessuna variante è stata accesa nell'app: sono proposte di decisione, coi numeri.

- **A — la richiesta classica del testo di Apple al posto della struttura dei documenti** (via di Apple, pulita): lettere sbagliate 0,10
  contro 0,21 per cento*, cifre 0,45 contro 0,73*, parole plausibili inventate 1,71 contro 2,67 per mille*, **richiami in apice letti 24 contro
  4 per cento***; parole perse e titoli pari. Costo: **più testatine e piè nel flusso** (24,3 contro 18,9 per cento*), perché le righe della
  richiesta classica arrivano alla catena senza i paragrafi che la struttura dei documenti dà. Sulla degradata lo stesso verso (lettere −0,09*,
  richiami +9,5 punti*). Nella via di GLM la richiesta classica dà le righe su cui GLM si appoggia: note agganciate al richiamo 29,6 contro
  13,1 per cento sulla pulita (non distinguibile) e 25,5 contro 9,4 sulla degradata*, testatine nel flusso +4,8 punti*.
- **B — il testo di GLM senza la guardia stretta, sulle righe di Apple** (via di GLM): parole plausibili inventate **0,27 contro 1,95 per
  mille***, lettere 0,09 contro 0,12*, **testatine nel flusso 12,0 contro 19,8 per cento***, ordine (tau sulle 32 pagine appaiate) 0,929 contro 0,868*;
  parole perse pari (6,16 contro 6,02). Costo: titoli trovati 35,0 contro 38,75 per cento (non distinguibile). Sulla degradata in più
  richiami letti +5,2 punti* e ordine delle due colonne +4,1*. Rischio misurato (campo): GLM scrive notazione matematica anche nella forma dell'app, **312 segni di dollaro e 146 apici del tipo
  `^{12}` sulle 185 pagine pulite** (a piena precisione 356 e 169; `misure/notazione.json`); oggi la guardia stretta li toglie perché Apple non li vede, la variante
  toglie solo le etichette HTML: senza un filtro arriverebbero all'orecchio (il controllo semantico l'ha sentito, § 22).
- **C — guardia larga** (entrano anche le parole di GLM in mezzo a una riga di Apple): sulla pulita solo le plausibili inventate scendono (1,68 contro
  1,95 per mille*); sulla degradata anche richiami letti +1,9 punti* e tau +0,010*, ma **più titoli falsi** (+0,44 per documento*, la misura
  che il § 17.1 chiedeva di guardare per questa variante). Guadagno piccolo, con un costo.
- **D — le tabelle viste passate come tabelle**: con le regioni di Heron la lettura annuncia **18 tabelle su 19 sulla pulita (94,7 per
  cento*) e 17 sulla degradata**, con quelle della struttura dei documenti di Apple 17 e 16 (D'); contro 0 di oggi. Nessun'altra misura
  cambia (testo identico): nessun costo misurato su queste misure.
- **E — la porta dei rami dei codici aperta sulle scansioni dei codici**: titoli 42,5 contro 38,75 per cento (non distinguibile), titoli in
  più per documento −0,12*, ordine +0,02 (non distinguibile); sulla degradata parole perse +0,02-0,03 punti* (minime); le glosse fittizie restano (la regola è nel
  tronco comune). Guadagno piccolo.
- **F — sillabate ricomposte prima della catena** (via di Apple): parole perse pari (la catena le ricompone già, T8); titoli in più per
  documento +0,40* (peggio), ordine delle due colonne +1,9 punti*. Nessun guadagno netto.
- **egret al posto di Heron dentro la via delle scansioni**: differenze minime nel testo (egret-medium nella via di GLM, pulita, lettere
  +0,01 punti*); egret-large titoli +1,25 punti (non
  distinguibile), egret-medium ordine delle due colonne −2,8*. Dentro questa catena il modello d'impaginazione migliore non si vede, perché
  la catena tiene poco delle regioni (P3 → P5 nella T9); fuori dalla catena sì (§ 19, § 20).
- **Z — la combinazione A + D + E** (per GLM anche B): somma la maggior parte dei guadagni, ma ne perde una parte (via di Apple, pulita: tabelle 16 su 19 invece delle 18 di D da sola; via
  di GLM, pulita: titoli −1,25 punti invece dei +3,75 di E da sola); via di GLM, pulita: plausibili 0,27 contro
  1,95 per mille*, tabelle 17 su 19*, testatine −8,1 punti*, ordine +0,046*; via di Apple: lettere −0,11*, cifre −0,28*, tabelle 16 su
  19*, richiami +19,9 punti*, con il costo delle testatine (+5,4*).

**Tempi** (corse di qualità a priorità bassa, carico annotato; il testo di GLM viene dalla cache, quindi i tempi sono di Apple, Heron e
catena): via di oggi 59-62 secondi per le 185 pagine; **richiesta classica 44-45, un quarto in meno**; le altre varianti come oggi (56-62);
Z 47-49 (registro della coda).

**Proposte di decisione** (il maintainer sceglie; nessuna variante è accesa): (1) **D** per prima: le tabelle annunciate passano da 0 a 17-18
su 19 senza costi misurati; (2) **B** per la via di GLM, con un filtro dei segni di notazione prima di accenderla; (3) **A** per la via di
Apple, dopo aver capito da dove vengono le testatine in più. La perdita più grande, le glosse fittizie dei codici (4,1 punti), **non ha una
variante dentro il perimetro**: la regola sta nel tronco comune sotto `app/ios` (ScaboCore), che questo giro non tocca; è la decisione
del referto. Il guadagno più grande è fuori da queste varianti: tenere le regioni di Heron e il testo di GLM insieme (§ 20).

**Lo scarto fra la richiesta classica di Apple e docling sul codice a due colonne (residuo del giro 1, § 16.5): spiegato** (campo, controllo
semantico parola per parola sul campione del codice, 12.101 parole vere). Le coppie «vera → letta» con errori di lettere della richiesta classica
erano per lo più **accoppiamenti sbagliati**, non letture sbagliate: due cause, entrambe estranee al lettore. (1) **L'apostrofo**: la verità
scrive quello tipografico, i lettori quello diritto, e il metro li separava (§ 10); con l'apostrofo unificato gli errori di lettere della
richiesta classica scendono da 929 a 640. (2) **Le sillabate a fine riga**: le righe di Apple le lasciano spezzate, mentre docling, quando
compone il testo, le ricompone; le metà restano senza compagna e l'accoppiamento per somiglianza le appaia a parole diverse. Con le due
correzioni insieme, sul codice: **richiesta classica 41 lettere sbagliate e 81 parole perse, docling 59 e 141, richiesta dei documenti
dell'app 45 e 93**. Il lettore di Apple, letto come lo legge docling, legge il codice come docling o meglio; docling usa la stessa richiesta
classica, col solo italiano, su ritagli resi da pdfium a 3 pixel per punto (codice di docling 2.150.1, `ocr_mac_model.py`).
<!-- PARTE2:fine -->


## 19. Giro 2, Parte 1 — I modelli nuovi, sullo stesso banco (campo)

<!-- PARTE1:inizio -->
Stesse regole del giro 1: banco comune (manifesto `0e7feec2…` invariato), recinto senza rete e sonda per ogni corsa (zero byte verso
l'esterno in tutte, § 24), corse di qualità a priorità bassa, un modello pesante alla volta, pesi a revisione fissata verificati per sha256
contro l'API di Hugging Face, impronta di ogni strumento nel registro della sua corsa. Consultazioni delle fonti per i modelli nuovi: sei
(elenchi e schede di Hugging Face, prompt ufficiali di dots.ocr e di MiniCPM-OCR, scheda di Unlimited-OCR-2). Dei file senza impronta LFS
(codice remoto, configurazioni) vale la revisione fissata, non un'impronta verificata.

| modello | licenza (fonte: scheda e file, 2026-11-19) | motore e versione | revisione dei pesi | parametri | esito |
|---|---|---|---|---|---|
| docling-layout-egret medium, large, xlarge | Apache-2.0 | docling 2.150.1 (D-FINE in transformers); Core ML fp32 con la via di Heron | `77ede7cc`, `fff417c7`, `23857d16` | 19,5, 31,1 e 62,5 milioni | **misurato** in docling sulle tre forme e in Core ML nel porto Swift dell'app; anche dentro la via delle scansioni dell'app |
| Xiaomi-OCR-0 | Apache-2.0 | transformers 5.23 fp16 su MPS, prompt ufficiale; llama.cpp v1.0.0 con conversione nostra al tag ufficiale (Q8_0 + proiettore f16) | `bbd8cf8d` | 0,87 miliardi | **misurato** nelle due scansioni, a piena precisione e Q8 nel motore dell'app |
| PP-DocLayoutV3 | Apache-2.0 | transformers 5.23 su MPS (pesi `_safetensors` ufficiali), regioni riempite con le righe di Apple dell'app (sulla forma col testo con le righe del PDF) | `e4f489dc` | 33,3 milioni | **misurato** nelle tre forme |
| MiniCPM-OCR-1.0 | Apache-2.0 | llama.cpp v1.0.0 (come motore dell'app: per GLM la versione dell'app, b11429, e la v1.0.0 danno le stesse uscite, § 16.5), GGUF Q8_0 dell'editore + proiettore f16, prompt «Text Recognition:» (lo stesso della guida e di GLM nell'app) | `0133ad8d` | 1,3 miliardi | **misurato** nelle due scansioni |
| Falcon-OCR | Apache-2.0 | — | `0bc28f89` | 0,27 miliardi | **non misurabile sul Mac**: il codice ufficiale (caricato con il permesso del codice remoto, letto prima) richiede triton e FlexAttention compilati, che esistono solo per le schede NVIDIA; le conversioni MLX della comunità non hanno impronte dell'editore |
| Unlimited-OCR-2 | MIT | codice ufficiale per CUDA (triton di serie); llama.cpp v1.0.0 non lo converte | `cb16b920` | 3,34 miliardi (6,7 GB) | **non misurato**: vedi sotto |
| dots.ocr | MIT | llama.cpp v1.0.0, GGUF Q8_0 di ggml-org (l'organizzazione di llama.cpp, non l'editore del modello: impronte LFS verificate, nessuna conversione nostra) + proiettore Q8_0, prompt ufficiale d'impaginazione | `2c093a32` | 3 miliardi | **solo sulle 19 pagine vere** (35,5 s a pagina) |
| DeepSeek-OCR-2, Qianfan-OCR | MIT; licenza non indicata nella scheda del GGUF di ggml-org (non verificata) | llama.cpp v1.0.0 (il convertitore conosce DeepSeek-OCR-2; GGUF di ggml-org per Qianfan) | — | 3-4,7 miliardi | **elencati**, non scaricati |
| chandra-ocr-2, jina-ocr-v1 | OpenRAIL modificata; CC-BY-NC-4.0 | — | — | — | fuori per licenza (solo scheda) |

**docling-layout-egret** (campo; T13 e T14). È un D-FINE con le stesse 17 etichette e la stessa forma d'ingresso di Heron. Sulle 34 pagine con
verità per blocchi, forma col testo: **egret-large trova 27 titoli su 47 (Heron 22, docling 23) e 44 note su 76 (41 e 41)**, con l'ordine di
docling (tau 0,977 contro 0,978) e 76 regioni inventate (73); egret-medium perde note (23 su 76); egret-xlarge tiene i titoli (27) ma perde
note (35) e ordine (0,938). Nella T14, sulla scansione pulita, egret-large trova 51 titoli su 80 con 52 in più, contro 48 con 84 in più di
docling. **Core ML** (banco contro nativo): convertito con la via di Heron (`converti.py`), con una sola riscrittura matematicamente identica
(l'integrale della distribuzione di D-FINE usa un prodotto con un vettore che Core ML non accetta), fp32: contro PyTorch sulle 34 pagine le
rilevazioni coincidono **1.059 su 1.059 (medium), 1.051 su 1.054 (large), 969 su 969 (xlarge)** con la stessa etichetta e sovrapposizione
almeno 0,9; 26-51 millisecondi a pagina contro 0,28-0,56 secondi di PyTorch sul processore (mediane fra le tre taglie, egret-large
32 millisecondi; la prima pagina fino a 2,3 secondi; presi alle 11:31-11:32 con altre corse del
laboratorio in parallelo, carico 2-3: indicativi; a Mac libero nella finestra notturna); 75, 120 e 240 MB contro i 164 di Heron. Nel porto
Swift dell'app (post-processing e ordine portati da docling), **egret-large in Core ML trova 27 titoli e 46 note**, come in Python; l'ordine
scende a 0,943 perché il porto dell'ordine è quello vecchio, lo stesso scarto di Heron (§ 16.3). Costo di portarlo nell'app: la sostituzione
del file del modello (stesse etichette, stessa immagine 640 × 640), 44 MB in meno di Heron, nessuna riga di codice nuova nel modulo salvo la
riscrittura nella conversione.

**Xiaomi-OCR-0** (campo; T12, T14, T15). Prompt ufficiale della scheda (markdown del solo corpo, testatine e piè esclusi, tabelle in OTSL,
formule in LaTeX). **Lettere sbagliate 0,05 per cento sulla pulita e 0,04 sulla degradata, cifre 0,29-0,33, parole perse 0,88-0,91,
plausibili inventate 13-14**: come Surya nelle lettere (differenza appaiata −0,01 [−0,02; 0,01]) e con meno invenzioni (−0,77 per mille
[−1,24; −0,36]), ma più parole perse (+0,59 punti [0,34; 0,86]), in parte per scelta del prompt (salta testatine, piè, numeri di pagina e
glosse a margine, che la verità del testo delle pagine singole a volte contiene); contro GLM a piena precisione sbaglia meno lettere
(−0,04 [−0,06; −0,02]) e perde meno parole (−0,32 [−0,57; −0,11]); la degradazione non lo tocca (perse +0,02 [−0,03; 0,08]). Legge quasi tutti
i richiami in apice (196 su 211, come Surya), **ma li scrive in notazione matematica** (307 apici del tipo `^{12}` sul banco pulito, `misure/notazione.json`),
non dà alcun tipo alle note (0 su 267: è markdown senza note) e sulle pagine a corpo grande fa un blocco per riga. Al banco 10 secondi a
pagina (corsa di qualità, 1.882 secondi per le 185 pagine pulite, carico annotato nel registro della coda; tempi a Mac libero in coda per
la notte). **Nel motore dell'app** (llama.cpp v1.0.0, Q8_0 convertito da noi dai pesi ufficiali con il convertitore del tag ufficiale, proiettore
f16; impronte sha256 `e0fab01e…` e `3461266a…`, registri `registri/converti_xiaomi_*.log`): uscite identiche al carattere
alla piena precisione su 147 pagine su 185, e stesse misure (lettere 0,05, cifre 0,30, perse 0,87 per cento sulla pulita; differenze
appaiate tutte entro un centesimo di punto); **6,1 secondi a pagina contro 10,2** (corse di qualità, 1.132 contro 1.882 secondi; la corsa a piena precisione ha condiviso il Mac
con altro lavoro, il rapporto è indicativo, § 10); contro GLM
Q8 nello stesso motore sbaglia meno lettere (−0,03 [−0,05; −0,02]) e perde meno parole (−0,35 [−0,62; −0,13]). Licenza Apache-2.0: è il
primo lettore misurato che legge come Surya nelle lettere e che può entrare nello store nella stessa forma e nello stesso motore di GLM.

**PP-DocLayoutV3** (campo; T13). È **il primo modello del progetto che riconosce le glosse a margine**: le etichetta «testo a lato»
(`aside_text`, 51 regioni sul PDF col testo, quasi tutte sulle pagine dei manuali con le glosse vere, v26 e v30, e su due documenti del
gruppo A) e sulle 34 pagine con verità per blocchi le trova tutte e 11, sulla pulita e sulla degradata; Heron, docling, egret e Surya le
chiamano testo (0 su 11). Per il resto sta fra Heron ed egret: titoli 25 su 47, note 43 su 76, piè 32 su 38 (come Surya, il massimo), ordine 0,932-0,941
(sotto docling ed egret-large, 0,959-0,983), figure 2-3 su 4. 0,16-0,44 secondi a pagina in Python sul processore grafico, avvio compreso
(corse di qualità). Avvertenza sul metro (campo, codice di `misura.py` della fase 20): per le glosse il metro accetta anche «non letta»,
perché è ciò che fa l'app; così Xiaomi, che per prompt legge il solo corpo e le salta, risulta 11 su 11 senza riconoscerle.

**MiniCPM-OCR-1.0** (campo; T12, T15). GGUF Q8_0 dell'editore nello stesso motore e con lo stesso prompt di GLM nell'app («Text
Recognition:»). Sulla pulita **lettere sbagliate 0,32 per cento, cifre 1,00, parole perse 5,63** (degradata 0,27, 1,07 e 3,42: il salto di blocchi
cambia da pagina a pagina), quattro volte
GLM nelle lettere e cinque nelle parole perse: sulle pagine dense salta blocchi interi (fino a metà di una pagina del codice a due colonne,
dove GLM perde 0,5 parole su cento; 15,6 per cento sul documento delle tabelle, 8 sul codice). Appaiato con GLM Q8 sulle stesse pagine: lettere +0,13 punti
[0,10; 0,17], parole perse +5,0 [2,7; 7,6]; mette nel flusso 158 righe di testatina e piè su 333 (GLM a piena precisione 54). 5,2
secondi a pagina (corsa di qualità). Nella forma misurata non è un candidato per l'app.

**I modelli non misurati sul banco** (campo). **Unlimited-OCR-2**: scaricato e verificato (sha256 delle due parti contro l'API), ma
llama.cpp al tag ufficiale non lo converte (il convertitore non sa mappare i tensori dell'instradatore della sua attenzione «dash»,
`dash_router.head_cls`) e il codice ufficiale è scritto per CUDA (due chiamate `.cuda()` nel modello, triton di serie; l'editore lo ha
provato solo su una scheda A800, fonte: scheda del modello, 2026-11-19): sul Mac servirebbe una copia del codice senza le chiamate CUDA,
con transformers 4.52.1. Chiuso con questa diagnosi (regola dei 40 minuti), punto di ripresa nel referto. **dots.ocr**: 35,5 secondi per
pagina con llama.cpp (prova su una pagina, uscita completa e ben divisa in blocchi); il banco intero nelle due forme avrebbe chiesto circa
cinque ore, fuori dal perimetro di calcolo: misurato solo sulle 19 pagine vere (§ 21). **DeepSeek-OCR-2** e **Qianfan-OCR**: elencati e non
scaricati, perché il tempo di calcolo del giro era finito. **Falcon-OCR**: non eseguibile sul Mac (sopra).

### Tabella T12 — Lettura del testo con l'apostrofo unificato (179 pagine, insieme di parole per documento): modelli nuovi accanto ai riferimenti del giro 1 ricalcolati

| configurazione | pagine (in errore / vuote) | lettere sbagliate % | cifre sbagliate % | parole perse % | parole inventate ‰ | plausibili (n) |
|---|---|---|---|---|---|---|
| Surya 2.5 (banco), pulita | 185 (0 / 0) | 0,05 | 0,40 | 0,30 | 3,6 | 58 |
| Surya 2.5 (banco), degradata | 185 (0 / 0) | 0,04 | 0,43 | 0,29 | 3,5 | 57 |
| Xiaomi-OCR-0 (transformers, fp16), pulita | 185 (0 / 1) | 0,05 | 0,29 | 0,88 | 2,2 | 13 |
| Xiaomi-OCR-0 (transformers, fp16), degradata | 185 (0 / 1) | 0,04 | 0,33 | 0,91 | 2,4 | 14 |
| Xiaomi-OCR-0 Q8_0 (llama.cpp, conversione nostra), pulita | 185 (0 / 0) | 0,05 | 0,30 | 0,87 | 2,1 | 9 |
| Xiaomi-OCR-0 Q8_0 (llama.cpp, conversione nostra), degradata | 185 (0 / 0) | 0,05 | 0,33 | 0,94 | 2,3 | 11 |
| GLM piena precisione (banco), pulita | 185 (0 / 0) | 0,09 | 0,40 | 1,07 | 2,3 | 20 |
| GLM piena precisione (banco), degradata | 185 (0 / 0) | 0,08 | 0,36 | 1,11 | 2,6 | 34 |
| GLM Q8 grezzo (motore dell'app), pulita | 185 (0 / 0) | 0,08 | 0,45 | 1,08 | 2,5 | 30 |
| GLM Q8 grezzo (motore dell'app), degradata | 185 (0 / 0) | 0,08 | 0,35 | 1,01 | 2,6 | 35 |
| MiniCPM-OCR-1.0 Q8_0 (llama.cpp, GGUF dell'editore), pulita | 185 (0 / 0) | 0,32 | 1,00 | 5,63 | 2,6 | 37 |
| MiniCPM-OCR-1.0 Q8_0 (llama.cpp, GGUF dell'editore), degradata | 185 (0 / 0) | 0,27 | 1,07 | 3,42 | 2,3 | 28 |
| Marker 2.2 (banco), pulita | 185 (19 / 19) | 0,10 | 1,91 | 11,85 | 14,4 | 113 |
| Marker 2.2 (banco), degradata | 185 (19 / 19) | 0,12 | 1,92 | 11,90 | 17,3 | 120 |
| docling 2.150.1 + Heron (banco), pulita | 185 (0 / 6) | 0,10 | 0,84 | 1,92 | 4,8 | 101 |
| docling 2.150.1 + Heron (banco), degradata | 185 (0 / 13) | 0,13 | 1,25 | 1,16 | 5,0 | 109 |
| docling + egret-large (banco), pulita | 185 (0 / 14) | 0,10 | 0,83 | 1,86 | 4,8 | 94 |
| docling + egret-large (banco), degradata | 185 (0 / 14) | 0,13 | 1,26 | 1,13 | 5,1 | 107 |
| Apple, righe grezze (dell'app), pulita | 185 (0 / 1) | 0,55 | 1,05 | 2,69 | 7,5 | 170 |
| Apple, righe grezze (dell'app), degradata | 185 (0 / 1) | 0,53 | 1,03 | 2,64 | 6,7 | 168 |
| Granite Docling (llama.cpp), pulita | 185 (0 / 0) | 0,69 | 0,62 | 3,29 | 5,7 | 135 |
| Granite Docling (llama.cpp), degradata | 185 (0 / 0) | 1,33 | 1,09 | 4,96 | 10,4 | 252 |
| App: GLM + guardia + Heron, pulita | 185 (0 / 11) | 0,14 | 0,49 | 5,18 | 5,3 | 116 |
| App: GLM + guardia + Heron, degradata | 185 (0 / 9) | 0,16 | 0,60 | 4,35 | 5,2 | 117 |
| App: Apple + Heron, pulita | 185 (0 / 11) | 0,23 | 0,83 | 5,58 | 6,5 | 160 |
| App: Apple + Heron, degradata | 185 (0 / 10) | 0,25 | 0,91 | 4,71 | 6,1 | 156 |

### Tabella T13 — Struttura sulle 34 pagine con verità per blocchi (metro della fase 20): modelli d'impaginazione nuovi e Core ML

| configurazione | corpo | titolo | nota | tabella | figura | testatina | piè | glossa | ordine (tau medio) | inventati |
|---|---|---|---|---|---|---|---|---|---|---|
| Heron nell'app (Core ML), testo | 126/134 | 22/47 | 41/76 | 2/2 | 4/4 | 18/24 | 25/38 | 0/11 | 0,968 | 67 |
| docling 2.150.1 + Heron (banco), testo | 126/134 | 23/47 | 41/76 | 2/2 | 4/4 | 15/24 | 25/38 | 0/11 | 0,978 | 73 |
| docling + egret-medium (banco), testo | 129/134 | 25/47 | 23/76 | 2/2 | 4/4 | 15/24 | 24/38 | 0/11 | 0,979 | 83 |
| docling + egret-large (banco), testo | 125/134 | 27/47 | 44/76 | 2/2 | 4/4 | 14/24 | 25/38 | 0/11 | 0,977 | 76 |
| docling + egret-xlarge (banco), testo | 127/134 | 27/47 | 35/76 | 2/2 | 4/4 | 14/24 | 23/38 | 0/11 | 0,938 | 55 |
| egret-medium in Core ML, porto Swift, testo | 130/134 | 24/47 | 28/76 | 2/2 | 4/4 | 18/24 | 24/38 | 0/11 | 0,967 | 73 |
| egret-large in Core ML, porto Swift, testo | 126/134 | 27/47 | 46/76 | 2/2 | 4/4 | 18/24 | 25/38 | 0/11 | 0,943 | 70 |
| egret-xlarge in Core ML, porto Swift, testo | 128/134 | 26/47 | 37/76 | 2/2 | 4/4 | 15/24 | 25/38 | 0/11 | 0,967 | 63 |
| Heron nell'app, immagine, pulita | 132/134 | 22/47 | 42/76 | 2/2 | 2/4 | 13/24 | 29/38 | 0/11 | 0,950 | 65 |
| docling 2.150.1 + Heron (banco), pulita | 127/134 | 23/47 | 41/76 | 2/2 | 4/4 | 13/24 | 27/38 | 0/11 | 0,959 | 60 |
| docling + egret-large (banco), pulita | 127/134 | 25/47 | 44/76 | 2/2 | 4/4 | 13/24 | 22/38 | 0/11 | 0,976 | 61 |
| docling + egret-xlarge (banco), pulita | 127/134 | 25/47 | 35/76 | 2/2 | 4/4 | 13/24 | 20/38 | 0/11 | 0,945 | 53 |
| PP-DocLayoutV3 + righe di Apple, pulita | 129/134 | 25/47 | 43/76 | 2/2 | 2/4 | 14/24 | 32/38 | 11/11 | 0,932 | 55 |
| Surya 2.5 (banco), pulita | 134/134 | 30/47 | 21/76 | 2/2 | 3/4 | 17/24 | 32/38 | 0/11 | 0,938 | 56 |
| Granite Docling (llama.cpp), pulita | 133/134 | 24/47 | 21/76 | 2/2 | 4/4 | 13/24 | 21/38 | 0/11 | 0,989 | 77 |
| docling 2.150.1 + Heron (banco), degradata | 126/134 | 22/47 | 39/76 | 1/2 | 4/4 | 14/24 | 29/38 | 0/11 | 0,981 | 86 |
| docling + egret-large (banco), degradata | 126/134 | 24/47 | 46/76 | 2/2 | 4/4 | 14/24 | 26/38 | 0/11 | 0,983 | 69 |
| PP-DocLayoutV3 + righe di Apple, degradata | 129/134 | 25/47 | 43/76 | 2/2 | 3/4 | 15/24 | 24/38 | 11/11 | 0,941 | 60 |
| Xiaomi-OCR-0 (transformers, fp16), pulita | 105/134 | 15/47 | 0/76 | 2/2 | 0/4 | 11/24 | 23/38 | 11/11 | 0,939 | 65 |

### Tabella T14 — Che cosa arriva all'orecchio (185 pagine; titoli e note contro la lettura dell'iPad del libro): modelli nuovi e combinazioni

| configurazione | titoli trovati / veri (in più) | note trovate / vere | note agganciate | tabelle riconosciute / vere | didascalie | testatine e piè nel flusso / righe | richiami in apice letti / veri | ordine sulle due colonne |
|---|---|---|---|---|---|---|---|---|
| Surya 2.5 (banco), pulita | 51/80 (115) | 180/267 | 15 | 19/19 | 5/5 | 51/333 | 199/211 | 231/258 |
| Surya 2.5 (banco), degradata | 58/80 (89) | 190/267 | 15 | 19/19 | 5/5 | 51/333 | 198/211 | 231/259 |
| docling 2.150.1 + Heron (banco), pulita | 48/80 (84) | 197/267 | 23 | 19/19 | 5/5 | 45/333 | 53/211 | 202/232 |
| docling 2.150.1 + Heron (banco), degradata | 45/80 (83) | 198/267 | 16 | 19/19 | 5/5 | 45/333 | 38/211 | 212/237 |
| docling + egret-large (banco), pulita | 51/80 (52) | 197/267 | 23 | 19/19 | 5/5 | 68/333 | 53/211 | 231/260 |
| docling + egret-large (banco), degradata | 53/80 (71) | 202/267 | 13 | 19/19 | 5/5 | 55/333 | 37/211 | 210/239 |
| docling + egret-xlarge (banco), pulita | 51/80 (42) | 192/267 | 21 | 19/19 | 5/5 | 42/333 | 53/211 | 218/247 |
| docling + egret-xlarge (banco), degradata | 47/80 (81) | 197/267 | 14 | 19/19 | 5/5 | 47/333 | 39/211 | 209/238 |
| Xiaomi-OCR-0 (transformers, fp16), pulita | 47/80 (102) | 0/267 | 0 | 19/19 | 0/5 | 50/333 | 196/211 | 232/259 |
| Xiaomi-OCR-0 (transformers, fp16), degradata | 47/80 (86) | 0/267 | 0 | 19/19 | 0/5 | 50/333 | 196/211 | 231/259 |
| Xiaomi-OCR-0 Q8_0 (llama.cpp, conversione nostra), pulita | 47/80 (101) | 0/267 | 0 | 19/19 | 0/5 | 50/333 | 195/211 | 232/259 |
| Xiaomi-OCR-0 Q8_0 (llama.cpp, conversione nostra), degradata | 47/80 (73) | 0/267 | 0 | 19/19 | 0/5 | 50/333 | 196/211 | 231/259 |
| MiniCPM-OCR-1.0 Q8_0 (llama.cpp, GGUF dell'editore), pulita | 0/80 (0) | 0/267 | 0 | 0/19 | 0/5 | 158/333 | 170/211 | 220/248 |
| MiniCPM-OCR-1.0 Q8_0 (llama.cpp, GGUF dell'editore), degradata | 0/80 (0) | 0/267 | 0 | 0/19 | 0/5 | 159/333 | 174/211 | 231/260 |
| GLM piena precisione (banco), pulita | 0/80 (0) | 0/267 | 0 | 19/19 | 0/5 | 54/333 | 134/211 | 232/259 |
| GLM piena precisione (banco), degradata | 0/80 (0) | 0/267 | 0 | 19/19 | 0/5 | 57/333 | 119/211 | 233/260 |
| PP-DocLayoutV3 + righe di Apple, pulita | 48/80 (59) | 199/267 | 16 | 19/19 | 4/5 | 49/333 | 9/211 | 231/258 |
| PP-DocLayoutV3 + righe di Apple, degradata | 45/80 (66) | 197/267 | 16 | 19/19 | 5/5 | 54/333 | 17/211 | 232/260 |
| Surya sulle regioni di Heron (combinazione), pulita | 46/80 (89) | 187/267 | 16 | 19/19 | 5/5 | 54/333 | 198/211 | 231/258 |
| Surya sulle regioni di Heron (combinazione), degradata | 44/80 (81) | 183/267 | 12 | 18/19 | 5/5 | 63/333 | 197/211 | 231/259 |
| GLM sulle regioni di docling (combinazione), pulita | 45/80 (83) | 183/267 | 14 | 19/19 | 5/5 | 49/333 | 128/211 | 232/259 |
| GLM sulle regioni di docling (combinazione), degradata | 42/80 (83) | 187/267 | 16 | 19/19 | 5/5 | 48/333 | 110/211 | 233/260 |
| GLM sulle regioni di egret-large (combinazione), pulita | 47/80 (45) | 184/267 | 14 | 19/19 | 5/5 | 47/333 | 125/211 | 232/259 |
| GLM sulle regioni di egret-large (combinazione), degradata | 49/80 (69) | 192/267 | 15 | 19/19 | 5/5 | 48/333 | 108/211 | 233/260 |
| GLM nell'ordine di Granite (combinazione), pulita | 47/80 (57) | 164/267 | 8 | 2/19 | 0/5 | 48/333 | 134/211 | 232/259 |
| GLM nell'ordine di Granite (combinazione), degradata | 44/80 (53) | 132/267 | 5 | 12/19 | 0/5 | 48/333 | 119/211 | 233/260 |
| GLM dell'app sulle regioni di Heron (combinazione), pulita | 47/80 (86) | 191/267 | 17 | 19/19 | 5/5 | 47/333 | 132/211 | 233/260 |
| GLM dell'app sulle regioni di Heron (combinazione), degradata | 45/80 (77) | 187/267 | 15 | 18/19 | 5/5 | 46/333 | 145/211 | 233/260 |
| Xiaomi sulle regioni di Heron (combinazione), pulita | 48/80 (76) | 187/267 | 16 | 19/19 | 5/5 | 49/333 | 196/211 | 232/259 |
| Xiaomi sulle regioni di Heron (combinazione), degradata | 46/80 (68) | 183/267 | 15 | 18/19 | 5/5 | 49/333 | 192/211 | 231/259 |
| App: GLM + guardia + Heron, pulita | 31/80 (99) | 186/267 | 35 | 0/19 | 0/5 | 66/333 | 112/211 | 185/213 |
| App: GLM + guardia + Heron, degradata | 31/80 (94) | 199/267 | 25 | 0/19 | 0/5 | 78/333 | 123/211 | 200/235 |
| App: Apple + Heron, pulita | 31/80 (101) | 186/267 | 35 | 0/19 | 0/5 | 63/333 | 9/211 | 185/213 |
| App: Apple + Heron, degradata | 31/80 (91) | 199/267 | 23 | 0/19 | 0/5 | 74/333 | 15/211 | 180/214 |

### Tabella T15 — Confronti appaiati (differenza A − B, intervallo al 95 %, testo per pagina): banco contro nativo per i modelli nuovi, nuovi contro vecchi

| confronto | pagine | lettere % | cifre % | perse % | plausibili ‰ |
|---|---|---|---|---|---|
| Xiaomi-OCR-0: transformers contro llama.cpp Q8 (motore dell'app) | 179 | 0,06; 0,06; 0,00 [-0,00, 0,01] | 0,25; 0,26; -0,01 [-0,04, 0,00] | 1,91; 1,89; 0,01 [0,00, 0,03] | 0,22; 0,15; 0,07 [0,00, 0,20] |
| idem, degradata | 179 | 0,06; 0,06; -0,00 [-0,00, 0,00] | 0,28; 0,28; 0,00 [0,00, 0,00] | 1,93; 1,96; -0,03 [-0,11, 0,01] | 0,24; 0,19; 0,05 [0,00, 0,17] |
| Xiaomi-OCR-0 contro Surya 2.5 | 179 | 0,06; 0,07; -0,01 [-0,02, 0,01] | 0,25; 0,40; -0,15 [-0,39, 0,00] | 1,91; 1,31; 0,59 [0,34, 0,86] | 0,22; 0,99; -0,77 [-1,24, -0,36] |
| idem, degradata | 179 | 0,06; 0,07; -0,01 [-0,02, 0,00] | 0,28; 0,43; -0,15 [-0,42, 0,02] | 1,93; 1,31; 0,62 [0,36, 0,90] | 0,24; 0,97; -0,74 [-1,17, -0,35] |
| Xiaomi-OCR-0 contro GLM a piena precisione | 179 | 0,06; 0,10; -0,04 [-0,06, -0,02] | 0,25; 0,21; 0,04 [-0,20, 0,29] | 1,91; 2,22; -0,32 [-0,57, -0,11] | 0,22; 0,34; -0,12 [-0,30, 0,05] |
| idem, degradata | 179 | 0,06; 0,10; -0,04 [-0,05, -0,02] | 0,28; 0,19; 0,09 [-0,15, 0,36] | 1,93; 2,25; -0,32 [-0,59, -0,10] | 0,24; 0,58; -0,34 [-1,10, 0,09] |
| Xiaomi-OCR-0: degradata contro pulita (robustezza) | 179 | 0,06; 0,06; -0,00 [-0,01, 0,00] | 0,28; 0,25; 0,04 [0,00, 0,08] | 1,93; 1,91; 0,02 [-0,03, 0,08] | 0,24; 0,22; 0,02 [0,00, 0,06] |
| Xiaomi Q8 contro GLM Q8, grezzi, stesso motore | 179 | 0,06; 0,10; -0,03 [-0,05, -0,02] | 0,26; 0,21; 0,05 [-0,22, 0,33] | 1,89; 2,24; -0,35 [-0,62, -0,13] | 0,15; 0,53; -0,38 [-0,90, -0,08] |
| idem, degradata | 179 | 0,06; 0,10; -0,04 [-0,05, -0,02] | 0,28; 0,19; 0,09 [-0,15, 0,37] | 1,96; 2,15; -0,19 [-0,41, 0,01] | 0,19; 0,60; -0,41 [-1,13, -0,02] |
| MiniCPM Q8 contro GLM Q8, stesso prompt e stesso motore | 179 | 0,23; 0,10; 0,13 [0,10, 0,17] | 0,39; 0,21; 0,18 [-0,04, 0,39] | 7,25; 2,24; 5,00 [2,65, 7,60] | 0,65; 0,53; 0,12 [-0,42, 0,53] |
| idem, degradata | 179 | 0,20; 0,10; 0,10 [0,07, 0,13] | 0,42; 0,19; 0,23 [0,03, 0,45] | 5,01; 2,15; 2,86 [1,23, 4,67] | 0,48; 0,60; -0,12 [-0,85, 0,36] |
| combinazione: GLM dell'app sulle regioni di Heron contro la lettura dell'app con GLM | 179 | 0,10; 0,12; -0,02 [-0,05, 0,01] | 0,21; 0,30; -0,09 [-0,21, 0,04] | 2,24; 6,02; -3,78 [-6,52, -1,37] | 0,53; 1,95; -1,42 [-2,11, -0,71] |
| idem, degradata | 179 | 0,10; 0,15; -0,05 [-0,10, -0,02] | 0,19; 0,34; -0,15 [-0,33, 0,04] | 2,15; 5,30; -3,15 [-5,78, -0,94] | 0,60; 1,91; -1,32 [-2,09, -0,46] |
| combinazione: GLM sulle regioni di egret-large contro docling con egret-large | 179 | 0,10; 0,10; 0,01 [-0,01, 0,03] | 0,21; 0,56; -0,35 [-0,59, -0,10] | 2,22; 2,82; -0,60 [-2,58, 0,59] | 0,34; 1,61; -1,27 [-1,70, -0,87] |
| combinazione: GLM sulle regioni di docling contro docling | 179 | 0,10; 0,10; -0,00 [-0,02, 0,02] | 0,21; 0,57; -0,36 [-0,61, -0,11] | 2,22; 3,37; -1,15 [-3,38, 0,36] | 0,34; 1,73; -1,38 [-1,86, -0,94] |
| combinazione: GLM nell'ordine di Granite contro Granite | 179 | 0,10; 0,60; -0,50 [-0,59, -0,42] | 0,21; 0,49; -0,28 [-0,57, -0,01] | 2,22; 4,62; -2,40 [-5,00, -0,50] | 0,34; 2,33; -1,98 [-2,63, -1,39] |
| combinazione: Surya sulle regioni di Heron contro Surya | 179 | 0,07; 0,07; 0,00 [0,00, 0,00] | 0,40; 0,40; 0,00 [0,00, 0,00] | 1,31; 1,31; 0,00 [0,00, 0,00] | 0,99; 0,99; 0,00 [0,00, 0,00] |
| combinazione: Xiaomi sulle regioni di Heron contro la lettura dell'app con GLM | 179 | 0,06; 0,12; -0,05 [-0,08, -0,03] | 0,25; 0,30; -0,06 [-0,33, 0,24] | 1,91; 6,02; -4,11 [-6,81, -1,73] | 0,22; 1,95; -1,73 [-2,36, -1,18] |
<!-- PARTE1:fine -->


## 20. Giro 2, Parte 3 — Le combinazioni, al banco (campo)

<!-- PARTE3:inizio -->
Collante nel laboratorio (`strumenti/giro2/combinazioni.py`), sulle uscite già fatte, senza corse nuove: le parole del lettore si allineano
alle parole del modello di struttura, che stanno nelle sue regioni; ogni parola prende la regione della parola a cui si allinea (le non allineate
quella della precedente); le regioni restano nell'ordine e coi tipi del modello di struttura; le regioni che non ricevono parole cadono. Stesse
tabelle e stessa verità di tutti (T12-T14, apostrofo unificato). Una combinazione «batte» un modello da solo se la differenza appaiata esce
dall'intervallo dello zero (T15).

| combinazione | che cosa guadagna sulla pulita (campo) | possibile in un'app dello store? |
|---|---|---|
| testo di GLM dell'app (Q8, llama.cpp) sulle regioni di Heron dell'app | parole perse 1,08 % contro 5,18 della lettura dell'app; titoli 47 su 80 (86 in più) contro 31 (99); note 191 contro 186; tabelle 19 su 19 e didascalie 5 su 5 contro 0 | **sì**: sono i due modelli che l'app ha già (MIT e Apache-2.0, llama.cpp e Core ML); manca il collante, cioè una catena delle scansioni che tenga le regioni e il testo di GLM |
| testo di GLM sulle regioni e nell'ordine di egret-large | perse 1,07 %; titoli 47 su 80 con 45 in più (fra i rapporti migliori del banco, con docling + egret-xlarge, 51 con 42 in più); tabelle 19, didascalie 5 | **sì** se egret-large entra in Core ML (misurato possibile, § 19) |
| testo di GLM sulle regioni e nell'ordine di docling | perse 1,07 contro 1,92 di docling; titoli 45 (83 in più) contro 48 (84) | in parte: le regioni sono Heron (già nell'app); l'ordine nuovo di docling è Python (il porto Swift è quello vecchio) |
| testo di GLM nell'ordine di Granite Docling | perse 1,07 contro 3,29 di Granite; titoli 47 (57 in più); ma tabelle 2 su 19, didascalie 0 | sì per licenza e motore (Apache-2.0, llama.cpp); due modelli generativi in fila costano tempo |
| testo di Surya sulle regioni di Heron | ordine sulle 34 pagine 0,993 contro 0,938 di Surya da solo; titoli 46 (89 in più) contro 51 (115) | **no**: i pesi di Surya hanno la licenza OpenRAIL modificata (§ 11.3) |
| il migliore dei lettori nuovi sulle regioni di Heron (Xiaomi-OCR-0 a piena precisione) | parole perse 0,88 % contro 5,18 della lettura dell'app (differenza appaiata −4,1 punti [−6,8; −1,7]), lettere 0,05 contro 0,14, plausibili inventate 1,73 per mille in meno; titoli 48 su 80 (76 in più); note 187, tabelle 19 su 19, didascalie 5 su 5 | sì per licenza (Apache-2.0); per il motore dipende dalla forma Q8 in llama.cpp (§ 19); i richiami vanno ripuliti dalla notazione matematica |

**Il costo comune delle combinazioni** (campo, T14): il collante non lega le note ai richiami: note agganciate 17 (GLM dell'app su
Heron) e 16 (Xiaomi su Heron) contro 35 della lettura dell'app, che le lega nella sua catena.

Avvertenza (campo, dal codice del collante): l'ordine delle combinazioni si misura sulle regioni che ricevono parole; quelle vuote cadono, e con
loro alcune regioni inventate dal modello di struttura da solo: una parte del guadagno nell'ordine viene da qui.
<!-- PARTE3:fine -->


## 21. Giro 2, Parte 4 — Le scansioni vere, dal materiale pubblico (campo)

<!-- PARTE4:inizio -->
**Fonte** (fonte: pagina ufficiale del concorso «105 assunzioni nell'Area operativa», bando del 25 gennaio 2021,
https://www.bancaditalia.it/chi-siamo/lavorare-bi/informazioni-concorsi/2021/bando-20210125/index.html, consultata e scaricata il
2026-11-19 fra le 11:25 e le 11:40; tre consultazioni per il materiale pubblico, compresa la ricerca). Sei allegati pubblicati apertamente:
due fascicoli della prova a risposta multipla con la griglia delle risposte (30 pagine ciascuno), due tracce della prova scritta, due estratti
di testi; **tutti scansioni vere** (campo: zero caratteri di testo, una sola immagine per pagina; uno dichiara «EPSON Scan» come produttore).
Nel repo solo numeri e descrizioni; pagine e uscite nel laboratorio.

**Insieme dichiarato** (fissato alle 11:45, prima di qualunque corsa; manifesto `scansioni_vere/banco/MANIFESTO.json`, sha256 `2f2e2f47…`):
19 pagine in 5 documenti: copertina, 7 pagine di domande e 2 pagine di griglia del primo fascicolo; 4 pagine di domande e la griglia del
secondo; 2 pagine di una traccia con uno stato patrimoniale in tabella; un estratto passato allo scanner EPSON; un estratto con formule.
**Caratteristiche** (campo: sei pagine viste a forte ingrandimento e le 19 sul foglio delle miniature): timbro della commissione con firme a mano
su tutte le 19 pagine, spesso sopra le ultime opzioni o accanto alla griglia; segni di spunta a mano accanto alle risposte delle griglie; una
scritta a mano in testa a un estratto; grana leggera della carta, fondo grigio e puntini nel secondo fascicolo (stampa più scura); nessuna pagina
visibilmente storta; crocette: domande numerate in grassetto, quattro opzioni A-D per domanda, cinque domande per pagina, griglie numero-risposta
con la colonna delle risposte su fondo grigio; tabelle: tre griglie e uno stato patrimoniale in corpo piccolo.

**Verità** su un campione dichiarato di 6 pagine (due di domande e la griglia del primo fascicolo, una di domande del secondo, la pagina
della traccia con lo stato patrimoniale, l'estratto EPSON), 1.675 parole contate per spazi (1.727 col metro della T1, che separa le parole unite dall'apostrofo e dai
segni; 1.660 per la regola del verificatore): trascrizione di Code dalla pagina a 1.700 pixel, aiutata da una bozza
della struttura dei documenti di Apple (`scansioni_vere/verita/NOTA_VERITA.md`); timbri, firme, spunte e logo esclusi. **Affidabilità**: verifica
alla cieca di un sotto-agente nuovo, parola per parola contro le immagini (risultato sotto).

**Affidabilità della verità** (campo): un sotto-agente nuovo, senza le bozze, ha confrontato le sei trascrizioni con le immagini in due
passate indipendenti (strisce ingrandite e ingrandimenti fino a 6 volte; poi una sua rilettura completa confrontata con uno script):
**1.660 parole secondo la sua regola di conteggio, zero discrepanze di lettere o cifre**. Differenze che le regole non contano: uno spazio in più, apostrofi e virgolette
diritti dove la pagina li ha tipografici, la tabella dello stato patrimoniale trascritta per colonne (prima l'attivo, poi il passivo; i
44 importi coincidono).

**La scoperta: le pagine ruotate** (campo). Le 10 pagine del primo fascicolo e la griglia del secondo sono scansioni salvate in orizzontale
con la rotazione di 270 gradi nella pagina (la stessa cosa che fanno molti scanner); tutte le 555 pagine del banco costruito hanno rotazione
0. La via delle scansioni del Mac dimensiona l'immagine sul riquadro della pagina **senza la rotazione**, mentre PDFKit la disegna
**ruotata**: la pagina verticale finisce in una tela orizzontale, **il terzo alto esce dalla tela e il terzo destro resta bianco**
(controllo a vista della stessa resa rifatta fuori dall'app con `strumenti/giro2/resa.swift`, immagini in `scansioni_vere/resa/` nel laboratorio; codice:
`LetturaScansioni.immagine(della:)`, `bounds(for: .cropBox)` con `draw(with: .cropBox, to:)`). Sulle due pagine di domande con la verità
la lettura dell'app perde così 60 e 110 parole su 300 e 313 (le righe grezze di Apple 58 e 108), intestazione e prime domande
comprese; docling, che rende la pagina con
pdfium, nessuna. Prova senza toccare l'app: le stesse pagine con la rotazione applicata al contenuto (`strumenti/giro2/raddrizza.py`: pagina
verticale con l'immagine ruotata dentro; la copia costruita con `show_pdf_page` di MuPDF macOS la disegna di nuovo male, scartata dopo il
controllo a vista) e la stessa officina: **parole perse dalla via di Apple dell'app da 12,9 a 4,3 per cento sulle sei pagine, dalla via di GLM da 12,5 a
3,8; sulle due
pagine di domande da 60 e 110 a 7 e 6; domande ritrovate 16 su 16, tutte in ordine, opzioni 59-60 su 60** (come docling; la via di oggi 12 domande e 51-52 opzioni). Il modulo condiviso
dell'impaginazione (`ScaboPageStructure`: `HeronLayoutModel`, `RegionCropper`) usa la stessa costruzione e l'esportazione delle risorse
visive dell'iPad rifiuta già le pagine ruotate (`VisualResourceExport`): l'iPad, sulle scansioni ruotate, potrebbe avere lo stesso limite
(dedotto dal codice, letto senza modificarlo; non misurato).

### Tabella T19 — Scansioni vere (materiale pubblico, § 21): le 6 pagine con la verità costruita (testo col metro della T1 per pagina; crocette)

| lettore | pagine | lettere sbagliate % | cifre sbagliate % | parole perse % | parole inventate | domande ritrovate / in ordine (su N) | opzioni ritrovate / con la lettera / dentro la domanda (su N) | griglia: coppie numero-risposta (su N) |
|---|---|---|---|---|---|---|---|---|
| Apple, righe grezze (struttura dei documenti, dell'app) | 6 | 0,05 | 1,82 | 12,51 | 4 | 12 / 12 (16) | 51 / 28 / 41 (60) | 17 (40) |
| App: Apple + Heron | 6 | 0,05 | 1,82 | 12,85 | 4 | 12 / 12 (16) | 51 / 28 / 41 (60) | 17 (40) |
| App: Apple, variante Z (classica + tabelle) | 6 | 0,00 | 0,00 | 11,93 | 1 | 12 / 12 (16) | 51 / 28 / 41 (60) | 23 (40) |
| App: Apple + Heron, pagine raddrizzate prima | 6 | 0,08 | 2,50 | 4,28 | 15 | 16 / 16 (16) | 59 / 29 / 57 (60) | 5 (40) |
| GLM Q8 grezzo (motore dell'app) | 6 | 0,01 | 0,00 | 13,09 | 0 | 12 / 12 (16) | 52 / 29 / 42 (60) | 31 (40) |
| App: GLM + guardia + Heron | 6 | 0,02 | 0,45 | 12,45 | 2 | 12 / 12 (16) | 52 / 29 / 42 (60) | 17 (40) |
| App: GLM, variante Z (senza guardia + classica + tabelle) | 6 | 0,01 | 0,00 | 13,09 | 0 | 12 / 12 (16) | 52 / 29 / 42 (60) | 31 (40) |
| App: GLM + guardia + Heron, pagine raddrizzate prima | 6 | 0,03 | 1,14 | 3,76 | 12 | 16 / 16 (16) | 60 / 30 / 58 (60) | 6 (40) |
| GLM piena precisione | 6 | 0,03 | 0,00 | 1,62 | 0 | 16 / 16 (16) | 60 / 30 / 58 (60) | 40 (40) |
| Surya 2.5 | 6 | 0,01 | 0,00 | 0,00 | 0 | 16 / 16 (16) | 60 / 30 / 58 (60) | 40 (40) |
| Marker 2.2 | 6 | 0,01 | 0,00 | 2,90 | 38 | 16 / 16 (16) | 59 / 29 / 57 (60) | 40 (40) |
| Granite Docling | 6 | 0,17 | 0,91 | 2,43 | 11 | 16 / 16 (16) | 57 / 27 / 55 (60) | 40 (40) |
| docling 2.150.1 | 6 | 0,01 | 0,00 | 1,45 | 2 | 16 / 16 (16) | 59 / 29 / 57 (60) | 26 (40) |
| docling + egret-large | 6 | 0,01 | 0,00 | 1,45 | 2 | 16 / 16 (16) | 59 / 29 / 57 (60) | 26 (40) |
| Struttura dei documenti di Apple | 6 | 0,03 | 1,59 | 12,68 | 4 | 12 / 12 (16) | 51 / 28 / 41 (60) | 2 (40) |
| Xiaomi-OCR-0 | 6 | 0,00 | 0,00 | 1,85 | 1 | 16 / 16 (16) | 60 / 30 / 58 (60) | 40 (40) |
| Xiaomi-OCR-0 Q8 (llama.cpp) | 6 | 0,00 | 0,00 | 1,62 | 1 | 16 / 16 (16) | 60 / 30 / 58 (60) | 40 (40) |
| MiniCPM-OCR-1.0 Q8 | 6 | 0,18 | 0,00 | 1,74 | 0 | 16 / 16 (16) | 60 / 30 / 58 (60) | 40 (40) |
| dots.ocr Q8 | 6 | 0,00 | 0,00 | 0,00 | 0 | 16 / 16 (16) | 60 / 30 / 58 (60) | 40 (40) |

Nota: le letture finali dell'app compongono capoversi che passano da una pagina all'altra; ogni loro parola si riporta alla sua pagina allineandola alle parole dell'estrazione per pagina (P4). Gli altri lettori pagina per pagina.

**Che cosa dicono** (campo; sei pagine, 1.727 parole vere col metro della T1: indicativo). **Tutti i lettori del banco leggono bene le scansioni vere**: Surya e
dots.ocr non perdono nessuna parola (dots.ocr in 30 secondi a pagina), Xiaomi (piena precisione e Q8), GLM a piena precisione e MiniCPM ne perdono l'1,6-1,9 per cento, Granite e Marker il
2,4-2,9, docling l'1,5; lettere sbagliate 0-0,18 per cento; ritrovano tutte le 16 domande nell'ordine giusto e 57-60 opzioni su 60, quasi
tutte dentro la loro domanda. **Le vie dell'app sul Mac perdono il 12,5-12,9 per cento** (12 domande su 16, 51-52 opzioni) per le pagine
ruotate tagliate, e **raddrizzate prima si avvicinano al banco** (3,8-4,3 per cento contro 0-2,9; 16 domande, 59-60 opzioni), con due costi: le griglie
peggiorano (da 17 a 5-6 coppie) e le parole inventate salgono (da 2-4 a 12-15, contro 0-2 della maggior parte dei lettori del banco). La lettera
dell'opzione resta attaccata al suo testo in metà dei casi per tutti (27-30 su 60: le lettere in grassetto staccate si leggono a parte o si
saltano; la misura non separa i lettori). Le griglie numero-risposta su fondo grigio, con le spunte a mano: i lettori che rendono la pagina con pdfium o MuPDF le ricompongono
tutte (40 coppie su 40: Surya, GLM a piena precisione, Marker, Granite; docling 26), mentre le vie dell'app ne danno 17 (GLM grezzo, sulla
pagina tagliata, 31) e sulle pagine raddrizzate 5-6: oltre al taglio, la catena rimescola le righe della griglia; la struttura dei
documenti di Apple ne dà 2, perché legge numeri e lettere ma non in coppia (sulla griglia del primo fascicolo 32 numeri e 16 lettere).
<!-- PARTE4:fine -->


## 22. Giro 2, Parte 5 — Il controllo semantico completo (campo)

<!-- PARTE5:inizio -->
**Prova alla cieca** (§ 17.5; `semantica/giro2/` nel laboratorio). 25 fascicoli sulle coppie del fulcro e su egret-large contro Heron
nell'app, sei pagine per coppia scelte prima di leggere le uscite (regola scritta in `strumenti/giro2/fascicoli_cieca.py`: pagine del campione
congelato, scelte per compito); un sotto-agente nuovo ha giudicato immagine e due uscite
anonime con la tassonomia del § 7 (ha visto il nome della cartella delle chiavi elencando la cartella superiore, senza aprirla: dichiarato).
**Accordo sull'uscita migliore: 12 su 25 pieno, 17 su 25 se vale come vicino anche un «pari» detto da un solo giudice** (per coppia, pieno
e coi pari: testo GLM banco contro app 4 e 6 su 6; lettura Surya contro app 4 e 5 su 6; Marker contro app 1 su 3; struttura docling
contro Heron 2 e 4 su 6; egret contro Heron 1 su 4). Direzione dei tipi d'errore: uguale per
«perso» 16 volte su 24, «tipo sbagliato» 11 su 18, «storpiato» 11 su 22; quasi mai per «fuso», «spezzato», «inventato». **Riletti i 13
disaccordi, accolgo il giudizio del revisore in tutti** (dopo la rilettura l'accordo è 25 su 25): lui giudicava anche ciò che si sente (segni di dollaro pronunciati, doppioni, sillabe
spezzate, numeri di nota tolti, voci d'elenco fuse), io sulle parole contro la verità e, per la struttura, sul metro delle regioni. Da qui tre
correzioni di lettura del report: sulla forma col testo **Heron nell'app si ascolta meglio di docling** anche dove il metro delle regioni
favorisce docling (il testo delle righe di PDFKit tiene gli asterischi dei richiami e non ripete celle); **GLM a piena precisione scrive a volte
segni di dollaro attorno ai rinvii**, che la forma dell'app non scrive su quella pagina; **la lettura dell'app sul codice fonde le voci
d'elenco e attacca i numeri dei commi al capoverso precedente**. La lezione di metodo: le misure di parole e di regioni non vedono i segni
che il lettore di schermo pronuncia; per chi ascolta servono anche quelli.

**Il migliore dei nuovi contro il migliore dei vecchi** (campo): 6 fascicoli Xiaomi-OCR-0 contro Surya 2.5, pagine fissate prima di leggere le uscite; un
secondo giudice nuovo, in una cartella isolata con i soli fascicoli. Surya migliore in 5 pagine su 6, Xiaomi sul codice a due colonne (legge
meglio i numeri dei commi in maiuscoletto). Difetti ricorrenti di Xiaomi secondo il giudice: richiami e numeri di nota scritti come formule
(30 parole storpiate), note senza tipo (30), testatine, piè, numeri di pagina, glosse e una figura omessi (23; testatine e piè per scelta del
prompt ufficiale), righe spezzate in blocchi sulla pagina a corpo grande (8). Accordo coi miei giudizi: 2 su 6 pieno, 6 su 6 coi pari (io
avevo detto «pari» dove le parole coincidono); riletti i 4 casi, accolto il giudice: le parole sono le stesse, ma quello che si sente no.
Verifica sul banco intero: 307 richiami in notazione matematica nelle uscite di Xiaomi sulla pulita.

**Le anomalie** (regola del § 8, `strumenti/giro2/anomalie.py`; campo): per ogni configurazione le pagine in errore, vuote con verità
non vuota, con almeno 3 parole plausibili inventate o nel 5 per cento più alto delle parole perse. Le pagine con più perdite sono, per
tutti i lettori, le stesse pagine rade della dispensa a corpo grande (il limite del metro per pagina, § 10) e, per le vie dell'app, le pagine
del codice a due colonne (le glosse fittizie, § 18); le pagine con 3 o più parole plausibili inventate sono quelle con figure, didascalie e
tabelle (v28, v34, il documento delle tabelle), dove i lettori leggono testo che la verità non conta: Granite 19-35 pagine, Surya ed
egret 13-16, GLM e Xiaomi 2-3; Marker ha in più i 19 errori e le 17 pagine vuote del documento che non converte. Nessuna anomalia nuova
rispetto alla tassonomia.

**La tassonomia contata su tutte le configurazioni** (campo, T21): sulle pagine distinte del campione congelato (27 delle 37: le 10 rade
escluse, come nel § 10), gli stessi tipi d'errore
del § 7 contati dalle misure per pagina, per ogni lettore e combinazione (le misure di «fuso», «spezzato», «fuori ordine», «tipo sbagliato»,
«nota staccata» e «livello» stanno nelle tabelle di struttura e nella prova alla cieca). Il campione pesa le pagine difficili più del banco:
i valori sono più alti della T1.

### Tabella T21 — La tassonomia degli errori contata sulle pagine del campione semantico, scansione pulita (27 delle 37: le 10 rade escluse come nel § 10) (per mille parole vere; tra parentesi le parole plausibili inventate; %)

| configurazione | pagine | perso ‰ | storpiato ‰ | inventato ‰ (plausibili) | testatine nel testo % | glosse riconosciute % | richiami in apice letti % | tabelle riconosciute | didascalie |
|---|---|---|---|---|---|---|---|---|---|
| App: Apple + Heron | 27 | 81,8 | 10,9 | 5,9 (38) | 29 | 0 | 6 | 0 / 0 | 0 / 3 |
| App: GLM + guardia + Heron | 27 | 77,5 | 4,3 | 5,0 (27) | 29 | 0 | 48 | 0 / 0 | 0 / 3 |
| Struttura dei documenti di Apple | 27 | 38,3 | 17,4 | 8,9 (55) | 61 | 0 | 9 | 0 / 0 | 0 / 3 |
| Apple, righe grezze | 27 | 38,0 | 16,3 | 9,3 (48) | 20 | 0 | 6 | 0 / 0 | 3 / 3 |
| docling 2.150.1 | 27 | 47,9 | 5,2 | 4,1 (29) | 18 | 0 | 29 | 0 / 0 | 3 / 3 |
| docling + egret-large | 27 | 48,4 | 5,2 | 3,9 (27) | 25 | 0 | 29 | 0 / 0 | 3 / 3 |
| Comb.: GLM dell'app su Heron | 27 | 16,9 | 3,4 | 0,1 (1) | 17 | 0 | 54 | 0 / 0 | 3 / 3 |
| GLM piena precisione | 27 | 18,1 | 3,1 | 0,1 (2) | 20 | 0 | 57 | 0 / 0 | 0 / 3 |
| GLM Q8 grezzo | 27 | 16,9 | 3,4 | 0,1 (1) | 18 | 0 | 54 | 0 / 0 | 0 / 3 |
| Comb.: GLM su egret-large | 27 | 18,1 | 3,1 | 0,1 (2) | 18 | 0 | 54 | 0 / 0 | 3 / 3 |
| Granite Docling | 27 | 95,0 | 24,6 | 6,2 (46) | 14 | 0 | 87 | 0 / 0 | 0 / 3 |
| Marker 2.2 | 27 | 25,2 | 8,9 | 22,5 (29) | 15 | 0 | 38 | 0 / 0 | 0 / 3 |
| MiniCPM-OCR-1.0 Q8 | 27 | 100,1 | 7,2 | 0,8 (6) | 42 | 0 | 64 | 0 / 0 | 0 / 3 |
| Comb.: Surya su Heron | 27 | 3,9 | 3,6 | 1,9 (13) | 20 | 0 | 96 | 0 / 0 | 3 / 3 |
| Surya 2.5 | 27 | 3,9 | 3,6 | 1,9 (13) | 20 | 0 | 96 | 0 / 0 | 3 / 3 |
| Xiaomi-OCR-0 | 27 | 13,1 | 2,6 | 0,1 (1) | 20 | 0 | 88 | 0 / 0 | 0 / 3 |
| Xiaomi-OCR-0 Q8 | 27 | 12,7 | 2,8 | 0,0 (0) | 20 | 0 | 88 | 0 / 0 | 0 / 3 |
| Comb.: Xiaomi su Heron | 27 | 13,1 | 2,6 | 0,1 (1) | 20 | 0 | 88 | 0 / 0 | 3 / 3 |

Nota: «storpiato» = parola vera letta con lettere o cifre sbagliate; «inventato» = parole in più che non sono testo vero della pagina né sue letture storpiate (numeri, ripetizioni, non-parole, plausibili). I tipi «fuso», «spezzato», «fuori ordine», «tipo sbagliato», «nota staccata» e «livello» hanno le loro misure nelle T2, T3, T9, T13 e nella prova alla cieca (§ 22).

**Diagnostica per modello** (campo dalle tabelle e dalla prova alla cieca; cause dedotte dove detto):
- **Surya 2.5**: il meno perso (3,9 per mille) e fra i meno storpiati (3,6; Xiaomi 2,6, GLM a piena precisione 3,1), quasi tutti i richiami in apice (96 per cento); cede nell'ordine
  delle pagine dense a due colonne (corpo prima, note dopo: in parte convenzione, § 16.4) e sui numeri romani dei commi del codice (prova
  alla cieca). Fuori dallo store per licenza.
- **Xiaomi-OCR-0**: il meno storpiato (2,6 per mille) e quasi nessuna invenzione (1 plausibile sulle 27 pagine), richiami letti 88 per
  cento; perde più di Surya (13,1 per mille) perché per prompt salta testatine, piè, numeri di pagina e glosse; scrive i richiami in
  notazione matematica e non dà tipi alle note (prova alla cieca qui sopra); sulla pagina a corpo grande un blocco per riga.
- **MiniCPM-OCR-1.0 Q8**: il più perso del banco sul campione (100 per mille: salta blocchi interi delle pagine dense), testatine e piè
  nel testo nel 42 per cento dei casi; storpia più di GLM (7,2 per mille). Xiaomi Q8 ha il profilo di Xiaomi a piena precisione (12,7
  perso, 2,8 storpiato).
- **PP-DocLayoutV3** (solo struttura, con le righe di Apple): il solo che riconosce le glosse a margine (11 su 11, § 19); ordine sotto
  docling ed egret.
- **GLM-OCR** (piena precisione e Q8 dell'app, uguali): perde e storpia poco (1,7-1,8 per cento, 3,1-3,4 per mille), legge metà dei richiami; è solo
  testo (nessuna tabella annunciata né didascalia da solo); scrive talvolta notazione matematica (segni di dollaro) attorno ai rinvii (prova alla
  cieca qui sopra: per il revisore la differenza fra le due forme sta tutta lì).
- **Le vie dell'app**: la perdita è della catena, non del lettore (§ 18): 78-82 per mille sul campione, contro 17-38 dei loro lettori da
  soli; con Apple anche le lettere (10,9 per mille) e quasi nessun richiamo (6 per cento); tabelle e didascalie 0 (le vede il modello, la
  catena non le annuncia).
- **Struttura dei documenti di Apple**: testatine e piè nel testo nel 61 per cento dei casi (li mette nei paragrafi), richiami 9 per cento.
- **docling 2.150.1** (lettore classico di Apple su ritagli): storpia poco (5,2 per mille) ma perde di più sul campione (4,8 per cento) e
  ripete celle e note dove le regioni si sovrappongono (prova alla cieca); toglie gli asterischi dei richiami.
- **Granite Docling**: il più storpiato (24,6 per mille) e, con MiniCPM, il più perso (9,5 per cento), ma molti richiami (87); nessuna
  didascalia.
- **Marker 2.2**: il più inventato (22,5 per mille: codice di formattazione al posto di lettere, ripetizioni) e un documento che non converte.
- **Combinazioni sulle regioni di Heron**: il testo del lettore con le didascalie di Heron (3 su 3) e, sul banco intero, le tabelle (19 su
  19, T14). Fra i compatibili
  con lo store Xiaomi su Heron ha il profilo migliore nelle parole (perso 13,1, storpiato 2,6, inventato 0,1 per mille), ma con la
  notazione matematica dei richiami e senza tipi delle note; GLM dell'app su Heron usa due modelli che l'app ha già.
**La verità** (campo): nessuna correzione in questo giro. Le tre stranezze notate restano per definizione (§ 4.3: la verità del testo è
la lettura di riferimento dell'iPad): la filigrana verticale del diritto d'autore su B_v05_p2517 è letta anche dalla lettura di
riferimento, e le pagine con verità vuota (A_c5_tabelle#12, C_v30_p28) hanno contenuto che la lettura di riferimento non legge; l'apostrofo
tipografico della verità è stato trattato nel metro (§ 10), non nella verità.
<!-- PARTE5:fine -->


## 23. Giro 2, Parte 6 — Il report completo (campo, salvo dove detto)

<!-- PARTE6:inizio -->
### 23.1 Per situazione di pagina, per compito e per modello; gli incroci

Testo delle scansioni (T16): migliore, scarto dal secondo e le due vie dell'app per ogni situazione del § 4.2, metro per pagina della T4 con
l'apostrofo unificato; caselle con meno di 20 pagine indicative; pagine rade escluse (§ 10, 12:15). Incroci (T17): dove un lettore cambia
almeno tre posti rispetto alla sua classifica generale. Struttura per situazione: le 34 pagine con verità per blocchi non bastano per
dividerle per situazione (al più 8-12 pagine per casella); la struttura resta per compito (T2, T13) e per coppia (T15, T22).

### Tabella T16 — Rendimento per situazione di pagina, testo (scansione pulita): il migliore, lo scarto dal secondo e le due vie dell'app (parole perse %; lettere sbagliate %; caselle con meno di 20 pagine indicative)

| situazione | pagine | parole perse: migliore (valore) | secondo | App GLM | App Apple | lettere sbagliate: migliore (valore) | secondo | App GLM | App Apple |
|---|---|---|---|---|---|---|---|---|---|
| corsivi | 97 | Surya 2.5 (0,73) | Xiaomi Q8 (1,29, +0,56) | 6,30 | 6,74 | Xiaomi Q8 (0,05) | Xiaomi-OCR-0 (0,05, +0,00) | 0,12 | 0,24 |
| testatine_e_pie | 90 | Surya 2.5 (0,71) | Xiaomi Q8 (1,27, +0,56) | 6,50 | 6,96 | Xiaomi Q8 (0,06) | Xiaomi-OCR-0 (0,06, +0,00) | 0,12 | 0,23 |
| titoli | 72 | Surya 2.5 (0,64) | Xiaomi Q8 (1,10, +0,46) | 6,71 | 7,07 | Xiaomi Q8 (0,06) | Xiaomi-OCR-0 (0,06, +0,00) | 0,15 | 0,20 |
| margini_stretti | 73 | Surya 2.5 (0,71) | Xiaomi Q8 (1,25, +0,54) | 7,61 | 8,14 | Xiaomi Q8 (0,06) | Xiaomi-OCR-0 (0,06, +0,00) | 0,13 | 0,26 |
| note_presenti | 59 | Surya 2.5 (0,77) | Xiaomi Q8 (1,37, +0,60) | 3,62 | 4,20 | Xiaomi Q8 (0,07) | Xiaomi-OCR-0 (0,07, +0,00) | 0,12 | 0,28 |
| pagina_densa | 48 | Surya 2.5 (0,90) | Xiaomi Q8 (1,19, +0,29) | 9,61 | 10,16 | Xiaomi-OCR-0 (0,07) | Xiaomi Q8 (0,07, +0,00) | 0,16 | 0,31 |
| richiami_in_apice | 50 | Surya 2.5 (0,93) | Xiaomi Q8 (1,61, +0,68) | 6,00 | 6,62 | Xiaomi Q8 (0,07) | Xiaomi-OCR-0 (0,07, +0,00) | 0,16 | 0,32 |
| titoli_piu_livelli | 27 | Surya 2.5 (0,80) | Xiaomi Q8 (1,29, +0,49) | 12,04 | 12,51 | Xiaomi-OCR-0 (0,10) | Xiaomi Q8 (0,10, +0,00) | 0,23 | 0,31 |
| glosse_a_margine | 25 | Surya 2.5 (0,47) | Xiaomi-OCR-0 (1,16, +0,69) | 2,60 | 3,08 | Surya 2.5 (0,03) | Xiaomi Q8 (0,03, +0,01) | 0,10 | 0,13 |
| codici | 23 | Surya 2.5 (0,93) | GLM banco (1,37, +0,44) | 17,20 | 17,18 | Xiaomi-OCR-0 (0,11) | Xiaomi Q8 (0,11, +0,00) | 0,19 | 0,20 |
| note_dense (indicativa) | 16 | Surya 2.5 (1,08) | Xiaomi Q8 (1,82, +0,73) | 5,39 | 5,96 | Xiaomi-OCR-0 (0,03) | Xiaomi Q8 (0,03, +0,00) | 0,09 | 0,34 |
| due_colonne (indicativa) | 19 | Surya 2.5 (0,79) | GLM banco (1,08, +0,30) | 19,66 | 19,72 | Xiaomi-OCR-0 (0,11) | Xiaomi Q8 (0,11, +0,00) | 0,21 | 0,20 |
| maiuscoletto (indicativa) | 14 | Surya 2.5 (0,68) | GLM banco (1,07, +0,40) | 20,33 | 20,45 | Xiaomi-OCR-0 (0,05) | Xiaomi Q8 (0,05, +0,00) | 0,19 | 0,16 |
| elenchi (indicativa) | 12 | Surya 2.5 (0,90) | GLM Q8 grezzo (1,43, +0,53) | 12,01 | 12,09 | Xiaomi-OCR-0 (0,16) | Xiaomi Q8 (0,16, +0,00) | 0,18 | 0,18 |
| testatina_maiuscoletto (indicativa) | 13 | Surya 2.5 (0,59) | Xiaomi Q8 (1,12, +0,53) | 21,12 | 21,05 | Xiaomi-OCR-0 (0,04) | Xiaomi Q8 (0,04, +0,00) | 0,18 | 0,15 |
| figure_e_didascalie (indicativa) | 3 | Surya 2.5 (0,08) | App GLM (1,06, +0,98) | 1,06 | 1,55 | Surya 2.5 (0,00) | Xiaomi-OCR-0 (0,03, +0,03) | 0,05 | 0,06 |
| sommari_e_indici (indicativa) | 6 | Surya 2.5 (0,00) | docling (1,80, +1,80) | 2,83 | 1,80 | GLM banco (0,00) | GLM Q8 grezzo (0,00, +0,00) | 0,02 | 0,06 |
| tabelle (indicativa) | 4 | docling (0,43) | docling+egret-L (0,43, +0,00) | 0,94 | 1,19 | Xiaomi-OCR-0 (0,00) | Xiaomi Q8 (0,00, +0,00) | 0,03 | 0,08 |

Nota: le pagine rade (58) sono escluse da tutte le righe di questa tabella e della seguente: la verità del testo attribuisce ogni capoverso alla pagina in cui comincia, e sulle pagine rade a corpo grande un capoverso attraversa tre o quattro pagine, quindi il metro per pagina conta come perse parole lette (§ 10). Al livello del documento (T1, T12) il problema non c'è.

### Tabella T17 — Incroci: dove un lettore cambia posto di almeno tre rispetto alla sua classifica generale (scansione pulita)

| situazione | criterio | lettore | posto in generale | posto nella situazione | pagine |
|---|---|---|---|---|---|
| glosse_a_margine | perse | Marker | 13 | 5 | 25 |
| pagina_densa | perse | Marker | 13 | 6 | 48 |
| richiami_in_apice | perse | Marker | 13 | 6 | 50 |
| note_presenti | perse | Marker | 13 | 7 | 59 |
| glosse_a_margine | perse | docling+egret-L | 6 | 12 | 25 |
| codici | perse | Marker | 13 | 7 | 23 |
| glosse_a_margine | perse | Granite | 9 | 4 | 25 |
| titoli_piu_livelli | perse | Marker | 13 | 9 | 27 |
| glosse_a_margine | perse | docling | 7 | 11 | 25 |
| codici | lettere | Marker | 9 | 5 | 23 |
| margini_stretti | perse | Granite | 9 | 6 | 73 |
| note_presenti | perse | Granite | 9 | 6 | 59 |
| note_presenti | perse | Apple grezzo | 8 | 11 | 59 |
| codici | perse | App GLM | 10 | 13 | 23 |
| codici | lettere | GLM Q8 grezzo | 4 | 7 | 23 |

Nota: solo le situazioni con almeno 20 pagine; gli incroci nelle situazioni indicative (63) stanno in `misure/tabelle_p6.md` del laboratorio solo come conteggio, perché su meno di 20 pagine un cambio di posto non dice niente.

### Tabella T18 — Qualità contro costo (scansione pulita; tempi e memoria dalle corse di qualità del banco, energia solo per corse di almeno 5 minuti; il guadagno è contro le righe grezze di Apple, il lettore più rapido)

| lettore | lettere sbagliate % | parole perse % | secondi a pagina (mediana) | impronta di picco GB | J a pagina sopra il riposo | punti di parole perse guadagnati per secondo in più |
|---|---|---|---|---|---|---|
| Surya 2.5 | 0,05 | 0,30 | 3,76 | 3,16 | 195 | 0,689 |
| Xiaomi-OCR-0 | 0,05 | 0,88 | 9,35 | 5,22 | — | 0,200 |
| Xiaomi Q8 | 0,05 | 0,87 | 5,91 | 0,66 | — | 0,324 |
| GLM banco | 0,09 | 1,07 | 11,01 | 5,46 | 330 | 0,151 |
| GLM Q8 grezzo | 0,08 | 1,08 | 9,18 | — | — | 0,181 |
| MiniCPM Q8 | 0,32 | 5,63 | 5,07 | — | — | -0,612 |
| Marker | 0,10 | 11,85 | 0,23 | 2,42 | — | — |
| docling | 0,10 | 1,92 | 0,26 | 4,28 | — | — |
| docling+egret-L | 0,10 | 1,86 | 0,26 | 4,31 | — | — |
| Apple grezzo | 0,55 | 2,69 | 0,28 | 0,71 | — | — |
| Granite | 0,69 | 3,29 | 3,29 | 0,65 | 142 | -0,199 |
| App GLM | 0,14 | 5,18 | 9,47 | 1,90 | — | -0,271 |
| App Apple | 0,23 | 5,58 | 0,28 | 0,71 | — | — |

Nota: lettere e parole perse col metro della T1 (per documento, apostrofo unificato). Tempi, memoria ed energia vengono dalle corse di qualità, a priorità bassa e col carico annotato nel registro della coda: indicativi; i tempi di riferimento a Mac libero restano quelli della T5 (giro 1) e, per i modelli nuovi, quelli della finestra notturna (in coda). Il guadagno per secondo è contro le righe grezze di Apple, il lettore più rapido; un valore negativo vuol dire che il lettore costa di più e perde anche di più. L'energia dei modelli nuovi non si riporta: le loro corse sono girate col Mac occupato anche da altro lavoro del laboratorio e su una di esse (Xiaomi Q8, degradata) la telemetria della potenza si è interrotta per tre quarti del tempo (267 campioni con potenza su 1.065); è in coda per la finestra notturna. Il guadagno per joule non si calcola: per le righe di Apple manca una corsa di almeno 5 minuti. Marker perde molto per un documento che non converte (§ 16). Per i lettori che girano su llama-server (Surya, Granite, GLM Q8, Xiaomi Q8, MiniCPM Q8) l'impronta è del processo cliente (0,56-0,66 GB in tutte le corse con llama.cpp); la memoria del server è nella T7 del giro 1 (per Xiaomi Q8 il server arrivava a circa 10 GB di memoria residente, campo, una lettura del registro dei processi).

**Che cosa dicono** (campo): Surya 2.5 perde meno parole di tutti in 17 situazioni su 18 (nell'ultima, le tabelle, 4 pagine, docling);
Xiaomi-OCR-0 è secondo quasi ovunque, a 0,3-0,7 punti, e **sbaglia meno lettere di tutti in 15 situazioni su 18** (a piena precisione in
9, compresso Q8 in 6; Surya in 2, GLM in 1), con scarti di centesimi. Le due vie dell'app stanno 2-16 punti sopra il migliore nelle parole
perse (situazioni con almeno 20 pagine), e lo scarto non dipende dal lettore (via di Apple e via di GLM distano fra loro meno di un punto in
ognuna di quelle situazioni) ma dalla catena: le situazioni peggiori sono quelle che la catena classifica come glosse o non legge (codici
17,2 per cento; due colonne 19,7 e maiuscoletto 20,3-20,5, indicative). **Incroci** (T17, 13 lettori, solo situazioni con almeno 20 pagine):
Marker sale dal tredicesimo al quinto-settimo posto sulle pagine con glosse, dense, coi richiami in apice, con note e dei codici (il suo
pregio è leggere tutto, il suo difetto un documento che non converte), e dal nono al quinto nelle lettere sui codici; Granite sale dal nono
al quarto sulle glosse e al sesto sui margini stretti e sulle note; docling, con o senza egret, scende all'undicesimo-dodicesimo posto sulle
glosse (ritaglia per regioni e lascia fuori righe di margine); le righe di Apple scendono dall'ottavo all'undicesimo sulle pagine con note
(perdono l'inizio delle righe di nota, H4); la via GLM dell'app scende all'ultimo posto sui codici; GLM Q8 scende dal quarto al settimo nelle
lettere sui codici.

### 23.2 Qualità contro costo

Dalla T18: per ogni secondo in più rispetto alle righe di Apple, Surya guadagna 0,69 punti di parole perse, Xiaomi 0,20 a piena precisione
e 0,32 compresso Q8 (stesse parole in 5,9 secondi a pagina, mediana, invece di 9,4), GLM 0,15-0,18; Granite e la via GLM dell'app costano di più e
perdono anche di più. In energia (giro 1, T7, corse di almeno 5 minuti): Granite 142, Surya 195, GLM a piena
precisione 330 joule a pagina sopra il riposo. In memoria: righe di Apple e via Apple dell'app 0,7 GB, via GLM dell'app 1,9 GB, i processi
Python 2,4-5,5 GB. **I modelli d'impaginazione costano poco in tutto**: egret-large in Core ML 32 millisecondi a pagina (mediana; 26-51 fra le tre taglie) e 120 MB
(§ 19). Per chi legge sul Mac la scelta di costo è fra il lettore (secondi a pagina) e la catena (zero secondi, ma 4 punti di parole).

### 23.3 Classifica e valutazione qualitativa (dopo i numeri)

**Testo delle scansioni**: 1. Surya 2.5 (licenza fuori dallo store); 2. Xiaomi-OCR-0 (Apache-2.0, anche compresso Q8 nel motore dell'app:
lettere come Surya, meno parole perse di GLM; ma apici in notazione matematica e note senza tipo, da ripulire prima dell'orecchio);
3. GLM-OCR, uguale a piena precisione e Q8 nell'app; 4. docling (il lettore classico di Apple su ritagli); 5. le righe di Apple; 6. Granite
Docling; 7. MiniCPM-OCR Q8 (salta blocchi interi delle pagine dense); Marker a parte (lettere buone, ma un documento che non converte). **Glosse a margine**: solo
PP-DocLayoutV3 le riconosce (11 su 11). **Struttura** (34 pagine): 1. docling con egret-large
(titoli 27 su 47, note 44 su 76, ordine 0,977); 2. docling e Heron, pari (H1); Granite per l'ordine (0,98-0,99) ma senza didascalie. **Che
cosa arriva all'orecchio** (via dell'app oggi): titoli 31 su 80, note agganciate 35 su 267, tabelle annunciate 0 su 19; la combinazione
GLM dell'app sulle regioni di Heron 47 titoli, 19 tabelle, 5 didascalie (§ 20). **Valutazione**: il banco dice che sui modelli lo store
costa poco (GLM compresso pari a GLM, Heron pari a docling, egret in Core ML pari a egret in PyTorch); il costo vero sta nella catena delle
scansioni dell'app, che butta via righe buone (glosse fittizie), non annuncia ciò che i modelli vedono (tabelle, didascalie) e, sulle
scansioni vere, taglia le pagine ruotate. Sono tutti difetti di montaggio, non di modello.

### 23.4 Scansioni vere contro costruite

Sulle 6 pagine vere con la verità (T19, § 21; indicativo, 1.660 parole) il testo è più facile che sulle costruite: pagine di quiz stampate
pulite, corpo normale, una colonna. Le lettere sbagliate scendono per tutti (righe di Apple 0,05 per cento contro 0,55 sulle costruite;
docling 0,01 contro 0,10), e le parole perse dai lettori del banco restano dello stesso ordine (Surya 0 contro 0,30 per cento, docling 1,45 contro 1,92, GLM a
piena precisione 1,62 contro 1,07, Xiaomi 1,6-1,9 contro 0,87-0,94). Il rischio delle scansioni vere sta altrove: **la
geometria della pagina** (11 pagine su 19 ruotate, zero nel banco costruito: la via del Mac ne perde un terzo, § 21), **le griglie** su
fondo grigio con le spunte a mano (40 coppie numero-risposta su 40 per i lettori al banco, 17 per la via di oggi, 5-6 sulle pagine
raddrizzate: la catena dell'app le rimescola) e, poco, i timbri
e le firme: producono poche parole in più nella maggior parte dei lettori (0-15 sulle sei pagine con la verità, Marker 38; per la via di Apple dell'app sulle pagine raddrizzate sono
storpiature e frammenti della griglia, non scritte del timbro, campo). Le crocette: domande e opzioni le ritrovano tutte i lettori che
vedono la pagina intera; la lettera dell'opzione resta attaccata al suo testo in metà dei casi per tutti.

### 23.5 I residui del giro 1

- **Verità a pagina singola** (T20): con la pagina letta da sola come verità di titoli e note, le vie dell'app trovano più titoli (43 su 91
  invece di 31 su 80) perché la verità e l'app leggono allo stesso modo la pagina sola; la classifica fra i modelli non cambia.
- **Ordine con gli intervalli per tutte le coppie** (T22).
- **Energia della via GLM dell'app dal vivo**: non misurata oggi (Mac mai libero durante le corse); strumento pronto
  (`strumenti/giro2/misura_energia_notte.sh`, che misura anche i tempi e l'energia dei modelli nuovi), in coda per una finestra notturna.
- **Impronta di ogni strumento nel registro della sua corsa**: fatto per tutte le corse del giro 2 (`impronte.txt` in ogni cartella
  d'uscita e riga «IMPRONTE» in `registri/coda.log`).

### Tabella T20 — Residuo del giro 1: titoli e note con la verità del volume (scelta del § 10) e con la verità a pagina singola, 185 pagine, scansione pulita (o PDF col testo)

| uscita | titoli trovati / veri / in più (volume) | (pagina singola) | note trovate / vere / agganciate (volume) | (pagina singola) |
|---|---|---|---|---|
| app_apple, pulita_300 | 31 / 80 / 101 | 43 / 91 / 89 | 186 / 267 / 35 | 163 / 227 / 38 |
| app_glm, pulita_300 | 31 / 80 / 99 | 43 / 91 / 87 | 186 / 267 / 35 | 162 / 227 / 36 |
| app_ipad_vol, testo | 80 / 80 / 0 | 59 / 91 / 21 | 267 / 267 / 210 | 202 / 227 / 128 |
| app_ipad, testo | 59 / 80 / 32 | 91 / 91 / 0 | 201 / 267 / 175 | 227 / 227 / 222 |
| app_mac_vol, testo | 80 / 80 / 0 | 59 / 91 / 21 | 260 / 267 / 203 | 202 / 227 / 128 |
| app_mac, testo | 59 / 80 / 32 | 91 / 91 / 0 | 201 / 267 / 175 | 227 / 227 / 222 |
| apple_grezzo, pulita_300 | 49 / 80 / 91 | 50 / 91 / 90 | 200 / 267 / 16 | 173 / 227 / 27 |
| docling_2103_f20, testo | 17 / 80 / 71 | 19 / 91 / 69 | 43 / 267 / 5 | 17 / 227 / 10 |
| docling, pulita_300 | 48 / 80 / 84 | 51 / 91 / 81 | 197 / 267 / 23 | 170 / 227 / 30 |
| docling, testo | 53 / 80 / 90 | 52 / 91 / 91 | 198 / 267 / 25 | 170 / 227 / 33 |
| granite, pulita_300 | 52 / 80 / 66 | 50 / 91 / 68 | 171 / 267 / 10 | 159 / 227 / 16 |
| heron_app_img, pulita_300 | 49 / 80 / 91 | 50 / 91 / 90 | 200 / 267 / 16 | 173 / 227 / 27 |
| heron_app, testo | 40 / 80 / 100 | 40 / 91 / 100 | 196 / 267 / 9 | 170 / 227 / 13 |
| marker, pulita_300 | 36 / 80 / 60 | 37 / 91 / 59 | 197 / 267 / 12 | 172 / 227 / 23 |
| marker, testo | 36 / 80 / 73 | 38 / 91 / 71 | 194 / 267 / 15 | 170 / 227 / 20 |
| surya, pulita_300 | 51 / 80 / 115 | 46 / 91 / 120 | 180 / 267 / 15 | 166 / 227 / 23 |

Nota: il testo non cambia (per il testo la verità era già la pagina, § 10); cambiano solo titoli e note delle 46 pagine singole dei gruppi B e C. Esclusi i lettori di solo testo (GLM grezzo e a piena precisione, struttura dei documenti di Apple come la usa il banco). Le righe «app_ipad» e «app_mac» sono la verità stessa, in entrambe le scelte.

### Tabella T22 — Residuo del giro 1: l'ordine di lettura con gli intervalli per tutte le coppie (tau medio sulle 34 pagine con verità per blocchi; appaiate; 10.000 ricampionamenti, seme fisso)

| configurazione | tau medio | pagine | distinguibile e migliore di | distinguibile e peggiore di |
|---|---|---|---|---|
| glm_su_docling, pulita_300 | 0,994 | 33 | 26 | 0 |
| glm_su_egret, pulita_300 | 0,994 | 33 | 26 | 0 |
| glm_su_granite, pulita_300 | 0,993 | 33 | 22 | 0 |
| docling_2103_f20, testo | 0,993 | 32 | 22 | 0 |
| surya_su_heron, pulita_300 | 0,993 | 33 | 21 | 0 |
| glm_app_su_heron, pulita_300 | 0,993 | 33 | 21 | 0 |
| xiaomi_su_heron, pulita_300 | 0,991 | 33 | 14 | 0 |
| granite, pulita_300 | 0,989 | 33 | 21 | 0 |
| egret_medium, testo | 0,979 | 32 | 7 | 0 |
| docling, testo | 0,978 | 33 | 7 | 0 |
| egret_large, testo | 0,977 | 33 | 5 | 2 |
| egret_large, pulita_300 | 0,976 | 33 | 5 | 5 |
| glm_q8_grezzo, pulita_300 | 0,975 | 31 | 8 | 0 |
| glm_hf, pulita_300 | 0,974 | 31 | 8 | 0 |
| apple_doc, pulita_300 | 0,972 | 33 | 4 | 6 |
| apple_doc, testo | 0,969 | 33 | 4 | 2 |
| egret_medium, pulita_300 | 0,968 | 33 | 4 | 2 |
| heron_app, testo | 0,968 | 33 | 4 | 7 |
| egret_medium_app, testo | 0,967 | 32 | 4 | 7 |
| egret_xlarge_app, testo | 0,967 | 32 | 4 | 7 |
| docling, pulita_300 | 0,959 | 33 | 3 | 0 |
| apple_grezzo, pulita_300 | 0,950 | 33 | 3 | 9 |
| heron_app_img, pulita_300 | 0,950 | 33 | 3 | 9 |
| app_ipad, testo | 0,945 | 30 | 3 | 8 |
| app_mac, testo | 0,945 | 30 | 3 | 8 |
| marker, pulita_300 | 0,945 | 33 | 3 | 8 |
| egret_xlarge, pulita_300 | 0,945 | 33 | 1 | 7 |
| egret_large_app, testo | 0,943 | 33 | 2 | 12 |
| marker, testo | 0,942 | 33 | 3 | 8 |
| xiaomi_hf, pulita_300 | 0,939 | 33 | 2 | 10 |
| xiaomi_q8, pulita_300 | 0,939 | 33 | 2 | 10 |
| egret_xlarge, testo | 0,938 | 33 | 1 | 2 |
| surya, pulita_300 | 0,938 | 33 | 0 | 8 |
| ppdl3_img, testo | 0,933 | 32 | 0 | 10 |
| ppdl3_img, pulita_300 | 0,932 | 33 | 0 | 10 |
| app_apple, pulita_300 | 0,884 | 33 | 0 | 22 |
| app_glm, pulita_300 | 0,862 | 33 | 0 | 28 |
| app_ipad_vol, testo | 0,809 | 30 | 0 | 27 |
| app_mac_vol, testo | 0,796 | 28 | 0 | 32 |

Coppie fra queste configurazioni: 741; distinguibili (intervallo al 95 % che esclude lo zero): 266. Ogni coppia con differenza, intervallo e pagine è in `misure/ordine_coppie.json` nel laboratorio; le righe «app_ipad» e «app_mac» sono la lettura dell'iPad e del Mac sul PDF col testo, quelle «_vol» la lettura del volume intero ristretta alla pagina.

Pagine a due colonne (quota di segmenti in ordine, punti percentuali): coppie 703, distinguibili 165; elenco completo in `misure/ordine_coppie.json` nel laboratorio.

### 23.6 Le domande di ricerca e le ipotesi, aggiornate

**Ipotesi** (esito del giro 1 nel § 16.4; qui che cosa cambia):

- **H1 — Heron in Core ML con il porto Swift riconosce la struttura quasi come docling: REGGE, confermata.** Ordine sulle 34 pagine, PDF col
  testo: docling meno Heron +0,010 [−0,017; 0,036], scansione pulita +0,009 [−0,055; 0,078] (T22). In più, la stessa via di Heron porta in
  Core ML un modello migliore: egret-large in Core ML dà le rilevazioni di PyTorch (1.051 su 1.054) e nel porto Swift trova 27 titoli e 46
  note su 34 pagine, contro 22 e 41 di Heron (§ 19).
- **H2 — docling il migliore nell'ordine; Surya cede sulle pagine dense: REGGE IN PARTE, confermata con gli intervalli per tutte le
  coppie** (T22): su 741 coppie 266 si distinguono. In cima stanno le combinazioni che mettono un testo buono sulle regioni di un modello
  d'impaginazione (tau 0,991-0,994) e Granite (0,989); docling ed egret seguono (0,976-0,979); docling contro Granite sulla pulita −0,031
  [−0,080; 0,000], contro Surya +0,021 [−0,053; 0,095]: non distinguibili; Granite contro Surya +0,052 [0,005; 0,112]: distinguibile. La via
  GLM dell'app contro la stessa GLM sulle regioni di Heron: −0,131 [−0,212; −0,062]. L'ordine lo perde la catena, non il modello.
- **H3 — GLM-OCR più preciso del lettore di Apple, soprattutto sulle cifre: REGGE**, anche col metro corretto dell'apostrofo: righe
  grezze, pulita, lettere 0,55 contro 0,08-0,09 per cento, cifre 1,05 contro 0,40-0,45 (T12). La richiesta classica di Apple dimezza lo
  scarto nell'app (lettere 0,10 contro 0,21, variante A, T11), e sui richiami in apice resta la differenza più grande (4 per cento letti
  con la richiesta di oggi, 24 con la classica, 53 con GLM).
- **H4 — il lettore di Apple perde parole a fine riga nelle note e non vede le tabelle: REGGE IN PARTE, e la cascata dice dove**: il
  lettore perde il 2,1 per cento delle parole (attribuzione esatta), la catena il resto (glosse fittizie 4,1, T8); le tabelle le vedono sia
  la richiesta di Apple (17-18 su 19) sia Heron (19 su 19), e passate come tabelle la lettura ne annuncia 16-18 (T11): è la catena a non
  usarle. Sulle scansioni vere la perdita grande è un'altra, la resa delle pagine ruotate (§ 21).

**Domande di ricerca** (aggiornate):

1. **Quanto costa restare nativi e compatibili con lo store?** Nei modelli ancora meno di quanto diceva il giro 1: GLM compresso pari a GLM
   a piena precisione (alla cieca li separa solo una sillaba e qualche segno, § 22), Heron pari a docling (H1), egret-large in Core ML pari a
   egret-large in PyTorch (1.051 rilevazioni su 1.054) e migliore di entrambi nella struttura; fra i lettori, Xiaomi-OCR-0 (Apache-2.0)
   sbaglia le lettere come Surya, che resta fuori dallo store per licenza, e lo fa anche compresso Q8 nello stesso motore di GLM (uscite
   identiche alla piena precisione su 147 pagine su 185). Il costo vero sta nella catena delle scansioni: 4,1 punti di
   parole perse nelle glosse fittizie dei codici, titoli 31 su 80, tabelle annunciate 0 su 19 (§ 18) e, sulle scansioni vere, un terzo di
   pagina tagliato su quelle ruotate (§ 21). Lo stesso GLM dell'app sulle regioni di Heron dell'app perde 1,08 parole su cento invece di 5,18
   (§ 20): la differenza è tutta di montaggio.
2. **Quale modello per quale compito e dove cede?** *Testo delle scansioni:* Surya 2.5 (meno parole perse in 17 situazioni su 18; fuori
   dallo store), poi Xiaomi-OCR-0 (meno lettere sbagliate in 15 su 18; scrive i richiami come formule e non dà tipi alle note), poi GLM-OCR.
   *Struttura:* egret-large (titoli e note sopra Heron e docling, stesso ordine); Granite per l'ordine (ma storpia e non vede le didascalie).
   *Dove cedono:* Surya sull'ordine delle pagine dense a due colonne; Xiaomi sulle note e sulle pagine a corpo grande; GLM sulle figure e
   sulle tabelle (legge come testo ciò che la verità non conta); Marker su un documento intero; docling sulle glosse; l'app sulle pagine che
   la sua catena chiama glosse (due colonne, codici, maiuscoletto) e sulle pagine ruotate.
3. **Che cosa arriva all'orecchio di chi usa VoiceOver?** Con la via GLM dell'app, sulla pulita: titoli raggiungibili 31 su 80, note trovate
   186 su 267 e agganciate al richiamo 35, tabelle annunciate 0 su 19, didascalie 0 su 5, testatine e piè nel flusso 66 righe su 333 (T9,
   T14). Che cosa cambierebbe: tabelle 17-18 annunciate con la variante D; testatine 12 per cento invece di 20 e sette volte meno invenzioni
   con la variante B; titoli 47-48 e didascalie 5 su 5 con un lettore buono sulle regioni di Heron (§ 20), ma con meno note agganciate (16-17
   contro 35: il collante non lega le note). E i segni: le misure delle parole non sentono segni di dollaro, apici in notazione matematica,
   doppioni e righe spezzate, che il lettore di schermo pronuncia (§ 22).
4. **Quanto costano i modelli in tempo, memoria e carico?** Tempi di riferimento a Mac libero del giro 1 (T5) invariati; dei modelli nuovi
   solo tempi di corse di qualità, indicativi: Xiaomi a piena precisione 10,2 secondi a pagina in media (5,2 GB d'impronta al picco), Q8 nel motore dell'app 6,1, MiniCPM Q8 5,2, egret in Core
   ML 26-51 millisecondi e 75-240 MB, PP-DocLayoutV3 0,16-0,44 secondi a pagina in Python (avvio compreso); dots.ocr 35,5 secondi. La finestra notturna misurerà
   a Mac libero Xiaomi (piena precisione e Q8), MiniCPM, egret-large in Core ML e, dal giro 1, l'energia della via GLM dell'app dal vivo
   (§ 23.5). Qualità per secondo (T18): Surya 0,69 punti di parole perse recuperati per secondo in più rispetto alle righe di Apple, GLM
   0,15-0,18.
5. **Quanto cambiano i risultati fra versioni e fra corse?** Fra corse: la via delle scansioni dell'app rifatta con l'osservazione accesa
   dà letture identiche al byte (52 documenti per ciascuna delle 4 configurazioni, 208 letture distinte), anche con l'officina
   finale; la verità rifatta pure (208 file). Fra forme dello stesso
   modello: egret in Core ML contro PyTorch 1.051-1.059 rilevazioni coincidenti; Xiaomi fp16 contro Q8 (T15, § 19). Fra metri: l'apostrofo
   unificato cambia i livelli (lettere di Apple da 0,73 a 0,55 per cento) ma non la classifica (§ 10).

### 23.7 Frasi per la radio

Ogni frase è detta in parole semplici; fra parentesi il numero che la regge e dove si trova (campo, salvo dove detto).

**Il banco contro l'app**
1. Sulle scansioni il lettore di Apple dentro l'app perde meno di tre parole su cento; all'orecchio ne arrivano quasi sei di meno: più di
   metà della perdita è della catena, non del lettore (2,69 e 5,58 per cento; T8).
2. Con GLM-OCR il lettore perde una parola su cento; dopo la catena, cinque (1,08 e 5,18 per cento; T8).
3. Quattro parole su cento si perdono in un solo passo: righe lette bene che la catena chiama glosse a margine e poi non legge (4,1-4,2
   per cento delle parole vere; T8, attribuzione esatta).
4. Il 93 per cento di quelle finte glosse viene da un solo tipo di pagina, il codice a due colonne, dove sono note in corpo piccolo (2.493
   parole su 2.679; § 18).
5. GLM-OCR compresso dentro l'app legge come GLM-OCR a piena precisione: alla cieca il revisore trova le stesse parole e li
   separa solo per pochi segni (su una pagina la piena precisione scrive segni di dollaro che la forma dell'app lì non scrive; 6
   pagine; § 22).
6. Lo stesso GLM-OCR, appoggiato alle regioni del modello d'impaginazione invece che alla catena dell'app, perde una parola su cento invece di
   cinque (1,08 contro 5,18 per cento; differenza appaiata −3,8 punti, intervallo da −6,5 a −1,4; T15, § 20).
7. Il modello d'impaginazione dell'app vede tutte le 19 tabelle; la lettura dell'app ne annuncia zero; passarle come tabelle le porta a 18
   (T9, T11 variante D).

**Quale modello per quale compito**
8. Il miglior lettore di testo sulle scansioni resta Surya: tre parole perse ogni mille; ma la licenza dei suoi pesi lo tiene fuori
   dall'App Store (0,30 per cento; T12; § 11.3).
9. Surya perde meno parole di tutti in 17 situazioni di pagina su 18 (T16).
10. Il nuovo Xiaomi-OCR-0, con licenza libera, sbaglia meno lettere di tutti in 15 situazioni di pagina su 18, con scarti di
    centesimi (T16).
11. Rispetto a GLM-OCR, Xiaomi-OCR-0 sbaglia meno lettere e perde meno parole: differenze piccole ma sicure (−0,04 e −0,32 punti, con
    intervalli che escludono lo zero; T15).
12. MiniCPM-OCR, nello stesso motore e con lo stesso comando di GLM-OCR, salta blocchi interi delle pagine dense: perde cinque volte
    più parole (5,6 contro 1,1 per cento; T12, T15).
13. Compresso nel motore dell'app, Xiaomi-OCR-0 legge come a piena precisione (uscite identiche al carattere su 147 pagine su 185) e
    più in fretta, circa sei secondi a pagina invece di dieci (tempi indicativi; § 19, T15).
14. Xiaomi-OCR-0 legge quasi tutti i richiami in apice, 196 su 211, ma li scrive come formule matematiche: 307 volte sul banco (T14,
    § 19).
15. Per la struttura il migliore è un modello nuovo, docling-layout-egret large: 27 titoli su 47 contro i 22 del modello dell'app (T13,
    § 19).
16. In due giri di prove, PP-DocLayoutV3 è il primo modello che riconosce le glosse a margine: tutte e 11 sulle pagine con la verità
    per blocchi; Heron, docling, egret e Surya le chiamano testo, Xiaomi le salta (T13, § 19).
17. Convertito per il Mac, egret large dà le stesse regioni dell'originale 1.051 volte su 1.054, in un ventesimo di secondo a pagina
    (§ 19).
18. Granite Docling mette le pagine nell'ordine migliore fra i lettori, ma storpia una parola ogni quaranta sulle pagine difficili (tau
    0,989, T22; 24,6 per mille, T21).
19. Marker, ultimo in classifica fra i tredici lettori, sale al quinto posto sulle pagine con le glosse: il suo pregio è leggere tutto (T17).

**Che cosa arriva a chi ascolta**
20. Dei 80 titoli veri, con la navigazione per titoli di VoiceOver se ne raggiungono 31; col testo di GLM-OCR sulle regioni del modello
    d'impaginazione sarebbero 47 (T9, § 20).
21. Delle 267 note, solo 35 sono legate al loro richiamo (T9).
22. La richiesta classica di Apple legge i numeri dei richiami in apice sei volte di più di quella che l'app usa: 24 per cento contro 4
    (T11, variante A).
23. Senza la guardia stretta, il testo di GLM-OCR porta nel flusso una testatina su otto invece di una su cinque, e sette volte meno
    parole inventate (12,0 contro 19,8 per cento; 0,27 contro 1,95 per mille; T11, variante B).
24. Le misure delle parole non sentono i segni: GLM-OCR scrive 312 segni di dollaro sulle 185 pagine del banco; oggi la guardia dell'app
    li toglie, senza la guardia il lettore di schermo li pronuncerebbe (§ 18, § 22).
25. Alla cieca Surya batte Xiaomi-OCR-0 in cinque pagine su sei: le parole sono quasi le stesse, ma Xiaomi scrive i numeri di nota come
    formule e non dice quali sono note (§ 22).
26. Su 25 fascicoli giudicati alla cieca (18 pagine diverse) il revisore e il banco hanno scelto la stessa uscita 12 volte; riletto tutto, nelle altre 13 aveva
    ragione il revisore (§ 22).

**Costi**
27. Il modello d'impaginazione nuovo pesa 120 megabyte, meno dei 164 di quello dell'app, e lavora in meno di un ventesimo di secondo a
    pagina (§ 19).
28. Dentro l'app GLM-OCR legge una pagina in circa nove secondi e mezzo; Surya, al banco, in meno di quattro (9,47 e 3,76 secondi,
    corse di qualità; T18).
29. In energia, sopra il consumo a riposo: Granite 142 joule a pagina, Surya 195, GLM-OCR a piena precisione 330 (T7, T18).
30. Ogni secondo in più che Surya spende rispetto al lettore di Apple recupera sette decimi di punto di parole perse; GLM-OCR un sesto
    (0,69 e 0,15-0,18; T18).
31. dots.ocr legge una pagina in 30-35 secondi: il banco intero avrebbe chiesto cinque ore; sulle pagine vere non perde una parola (§ 19,
    T19).

**Scansioni vere contro costruite**
32. Le 555 pagine costruite del banco avevano tutte rotazione zero; fra le 19 pagine vere del concorso, 11 sono ruotate (§ 21).
33. Su quelle pagine l'app sul Mac taglia il terzo alto: su una pagina di quiz perde 110 parole su 313, intestazione e prime domande
    comprese (§ 21).
34. Raddrizzate prima, la stessa pagina ne perde 6 (§ 21).
35. Le griglie delle risposte su fondo grigio: i lettori al banco che leggono la pagina intera (Surya, GLM, Xiaomi, MiniCPM, Marker,
    Granite, dots.ocr) ricompongono tutte le 40 coppie numero-risposta, docling 26; la lettura dell'app sul Mac 17, e con le pagine
    raddrizzate 6, perché la catena rimescola le righe (T19).

**Sorprese**
36. Un apostrofo: il metro contava come errore l'apostrofo curvo della verità contro quello diritto dei lettori; corretto, gli errori di
    lettere del lettore di Apple scendono di un quarto (0,73 → 0,55 per cento; § 10).
37. Lo scarto sul codice fra la richiesta classica di Apple e docling non era del lettore: erano l'apostrofo e le sillabe spezzate (41 e
    59 lettere sbagliate dopo le due correzioni; § 18).
38. Falcon-OCR non gira su un Mac: il suo codice chiede componenti che esistono solo per le schede NVIDIA (§ 19).
39. Unlimited-OCR-2 non si converte per il Mac: usa un'attenzione nuova che il convertitore ufficiale non conosce ancora (§ 19).
40. Dentro la catena dell'app il modello d'impaginazione migliore non si vede: la catena tiene troppo poco delle sue regioni (§ 18.2).
<!-- PARTE6:fine -->


## 24. Giro 2 — Verifiche e revisione (campo)

<!-- VERIFICHE2:inizio -->
- **L'app con tutto spento resta identica.** Punti d'osservazione e varianti solo in quattro file del Mac (`LetturaScansioni.swift`,
  `EstrattoreScansioni.swift`, `MacProcessor.swift`, `scabomac-officina/main.swift`) più un file di test; spenti di serie, raggiungibili
  solo dalle opzioni di `scabomac-officina` (`--variante`, `--osserva`, `--tabelle`, `--modello-impaginazione`); nessuna interfaccia
  dell'app li tocca. Il codice dell'app non cambia dopo `9b588fd` (i commit successivi sono solo documenti): le prove valgono per lo stato
  finale. (1) Via delle scansioni con l'osservazione accesa e le varianti spente identica al byte al giro 1 (tutti i 52 documenti in ciascuna delle
  quattro configurazioni, 208 letture distinte; 4 × 185 pagine), con l'officina di `89924eb` e di nuovo con quella finale `9b588fd`. (2) Rete sul parlato verde (exit 0): officina compilata a
  `9b588fd`, 55 libri, 192 descrizioni su 192 identiche al byte al riferimento, sia del modulo sia per VoiceOver. (3) Rete della vista del
  Mac verde, a `9b588fd`: vista del Mac sulla lettura dell'iPad 55 libri su 55 identici; app Mac che importa da sé 19 su 55 identici, con le
  36 differenze dell'estrattore **identiche al byte** a quelle della corsa prima del giro (`d4d4d60`, antenato del punto di partenza),
  eccezione dei titoli dichiarata come nel giro precedente (confronto al byte salvato in `reti/confronto_estrattore.txt`, col registro di
  riferimento copiato in `reti/rete_vista_mac_riferimento_d4d4d60.log`). (4) Test d'unità del Mac: 173, zero falliti, 14 saltati (lettura
  80 con 10 saltati, kit 93 con 4 saltati), compresi i 7 nuovi di `OsservazioneScansioniTests`; rifatti alle 15:37 a `51e8947` (codice
  dell'app uguale a `9b588fd`) col registro in `reti/test_unita_mac.log`, `swift test` uscita 0.
- **Nessun file sotto `app/ios`** cambiato (`git diff --name-only db614e8..HEAD -- app/ios` vuoto). Il codice dell'iPad è stato solo letto
  (la resa delle pagine ruotate, § 21).
- **Banco comune** con la stessa impronta del giro 1 (manifesto `0e7feec2…`); verità ricostruita con l'officina nuova identica al byte
  (208 file).
- **Numeri ricalcolabili**: ogni tabella viene da uno script del laboratorio sui dati grezzi (`strumenti/numeri.py` e
  `strumenti/giro2/`: `numeri2.py`, `cascata.py`, `varianti.py`, `situazioni.py`, `tabelle_p2.py`, `tabelle_p6.py`, `tassonomia.py`,
  `verita_pagina.py`, `ordine_coppie.py` e `tabella_ordine.py`, `vere.py`, `accordo.py`; `ricalcola_p2.sh` rifà tutta la Parte 2 in
  sequenza); `inserisci2.py` porta le tabelle nel documento senza ritocchi a mano.
- **Testo dei volumi e segreti**: controlli a zero su tutti i commit del ramo prima di ogni pubblicazione (`strumenti/giro2/pubblica.sh`
  pubblica solo con i due controlli a zero; una pubblicazione di sole correzioni d'orario è partita prima dei controlli, fatti subito dopo,
  zero).
- **Rete**: 81 corse del giro 2 (10:44-14:29), tutte con uscita 0, zero byte verso l'esterno e nessuna connessione non locale (sonda
  passiva per corsa, sotto il recinto senza rete; registro della coda).
- **Revisione indipendente**: sotto-agente nuovo, con le sole istruzioni (`strumenti/giro2/ISTRUZIONI_REVISIONE.md`), 13:11-15:36 in due fasi, sul diff, sui dati grezzi e
  su un campione dei risultati: **0 gravi, 8 medi, 14 minori** (`REVISIONE_GIRO2.md` nel laboratorio). Checklist: varianti spente e
  irraggiungibili dall'app sì (identità rifatta da lui: 8 configurazioni su 8); `app/ios` intatto sì; la cascata somma al totale sì; stesse
  regole e stesso banco in parte (prove fuori coda); verità delle scansioni vere dichiarata sì; frasi rette dai numeri in parte (29 su 37,
  3 contraddette, 5 imprecise); tempi ed energia in parte. Tutti i rilievi affrontati: corretti nel documento e negli strumenti (pagine rade
  fuori da tutte le righe per situazione e dalla T21; colonna della guardia nella T8; varianti C, E, Z ed egret; costi delle combinazioni;
  frasi contraddette o imprecise; conteggi delle parole delle scansioni vere; conti della prosa salvati in `misure/`; strumento della notte
  coi codici d'uscita e con dots.ocr e PP-DocLayoutV3; registri dei test e del confronto dell'estrattore), dichiarati nel § 10 (perimetro
  del controllo semantico ridotto; prove fuori coda e sovrapposizioni delle corse); uno lasciato come residuo: se il modello
  d'impaginazione alternativo dell'officina non si carica, la via usa l'ordine dall'alto senza dirlo (solo laboratorio; per egret il
  revisore ha verificato che è stato caricato davvero).
<!-- VERIFICHE2:fine -->
<!-- G2:fine -->

<!-- G3:inizio -->

## 25. Giro globale — Il metodo (Parte 0, scritto prima di ogni corsa)

<!-- METODO3:inizio -->
Giro globale del 2026-11-19, partito alle 15:51 da `214a07f` (ramo `chore/banco-ocr-globale`). La domanda: le conclusioni dei giri 1 e 2,
misurate su 185 pagine di una ventina di documenti, reggono sul corpus intero (55 documenti, 23.566 pagine: campo, conteggio di PyMuPDF
sui file del laboratorio)? Tetto: 18 ore dall'inizio (09:51 di venerdì 20) o le 10:30, quello che viene prima; calcolo dei modelli entro
13-14 ore. Restano le regole dei giri 1 e 2 (§§ 3, 5, 6, 10, 17): ogni modello su tutto il materiale del suo livello e per i suoi compiti,
senza scarti dopo un primo risultato cattivo; recinto senza rete e sonda passiva per ogni corsa; corse di qualità a priorità bassa
(`nice -n 10`); impronta di ogni strumento nel registro della sua corsa; pesi alle revisioni fissate del giro 2. Laboratorio:
`banco_ocr/globale/` (uscite, registri, campioni, misure); il banco del giro 1 resta dov'è, con la sua impronta.

**Due file di corse** (dichiarate ora): la fila H dei lettori pesanti (GLM a piena precisione, la via GLM dell'app, Surya, Xiaomi-OCR-0,
Granite, dots.ocr), uno alla volta, e la fila L dei modelli veloci del livello A (Heron ed egret-large in Core ML, docling, struttura dei
documenti di Apple, PP-DocLayoutV3, Marker, la lettura dell'iPad dei libri interi), uno alla volta. Le due file possono girare insieme,
mai due modelli pesanti insieme, ognuna con la sua cartella temporanea. Per questo i tempi delle corse di qualità sono indicativi, come
nel giro 2; i tempi e l'energia di riferimento vengono solo dalla Parte 7: a priorità normale, fra le 23 e le 10, a carico basso, con le
due file ferme, e solo se non esiste il file di pausa `globale/PAUSA_MISURE` (controllato prima di ogni misura: se c'è, la misura si
rimanda al controllo successivo); ogni misura annota il carico. Guardia della batteria: a batteria e sotto il 25 per cento di carica le
file si fermano fra una corsa e l'altra.

### 25.1 I tre livelli del materiale

**Livello A — il corpus intero, coi modelli veloci.** Tutti i 55 documenti per intero, sul PDF col testo. Modelli e vie: Heron nell'app
(modulo condiviso, Core ML, righe di PDFKit), egret-large in Core ML nello stesso porto Swift, docling 2.150.1 con Heron e con egret-large,
la struttura dei documenti di Apple sulla resa del PDF; PP-DocLayoutV3 (righe del PDF nelle sue regioni) e Marker se il calcolo resta.
Si misura la struttura: titoli e livelli, note (trovate e, dove il modello le lega, legate al richiamo), tabelle, didascalie, glosse a
margine, testatine e piè, con le definizioni del § 6.2 e del § 6.3. **Verità**: la lettura dell'iPad del libro intero, fatta qui dalla
catena dell'app a `214a07f` (`scabomac-officina catena --politica spenta`, la stessa via della verità del giro 1; la catena condivisa non è
cambiata da `738342d`: campo, `git diff`). Si misura quindi **l'accordo con la lettura dell'iPad**, e lo si dice sempre. **Affidabilità per
volume**, come nel giro 1 ma sul libro intero: (a) segnalibri del PDF ritrovati fra i titoli della lettura (stessa pagina o vicina,
somiglianza almeno 0,8); (b) voci dell'indice stampato (righe delle pagine di sommario o indice che finiscono con un numero di pagina, tolto
il numero e i puntini) ritrovate fra i titoli. Dove ci sono, l'accordo è «validato» per quel volume con le due quote; dove mancano, «non
validato». Le pagine senza testo e i volumi con un livello di testo da OCR (immagine a tutta pagina sotto il testo su almeno metà delle
pagine) si dichiarano.

**Livello B — il campione largo, coi modelli lenti.** Scelto e congelato con impronta prima di ogni corsa sulle sue pagine nuove; regole:
- *Universo*: le pagine dei 55 documenti con almeno 200 caratteri di testo, salvo quelle dei volumi col livello di testo da OCR (per il
  testo la verità non regge, come per v11 nel § 10). Le **185 pagine del banco del giro 1 entrano tutte**, marcate «banco»: per loro valgono
  le uscite dei giri 1 e 2 (stesse versioni e stesse revisioni, verificato nel check-up qui sotto), così il confronto della Parte 5 è anche
  appaiato.
- *Strato generale*: per ognuno dei 55 documenti le prime 4 pagine dell'universo nell'ordine dell'impronta sha256 dell'identificativo
  («etichetta#pagina»), fuori dal banco.
- *Strati per situazione* (le situazioni del § 4.2, con le stesse definizioni automatiche, e uno strato nuovo «due colonne dense», due
  colonne e oltre 3.500 caratteri): ogni situazione si porta ad almeno **24 pagine** (banco più nuove) dove l'universo le ha, prendendo a
  turno da volumi diversi (dentro ogni volume nell'ordine dell'impronta sha256), nell'ordine: tabelle, sommari e indici, maiuscoletto, due
  colonne dense, figure e didascalie, elenchi, testatina in maiuscoletto, note dense, due colonne, glosse a margine, poi tutte le altre. Una
  pagina presa conta per tutte le sue situazioni. Le situazioni che l'universo ha in meno di 24 pagine si prendono tutte e si dichiarano.
- *Forme*: il PDF della pagina (testo), la scansione costruita pulita (300 dpi) e la degradata (200 dpi), con la ricetta del giro 1 e il
  seme per documento (sha256 dell'identificativo, `costruisci_banco_ocr.py`); zero caratteri di testo nelle scansioni (controllato).
- *Pagine ruotate*: un sottoinsieme fisso, le prime 24 pagine dello strato generale nell'ordine dell'impronta (documenti diversi),
  costruite dalla scansione pulita con l'immagine salvata ruotata e la rotazione dichiarata nella pagina (`/Rotate` 90, 180 e 270), come
  fanno gli scanner: 72 documenti; MuPDF, che applica la rotazione, deve mostrarle uguali alla scansione pulita (controllato).
- *GLM a piena precisione*: le prime 60 pagine nuove dello strato generale nell'ordine dell'impronta, più le 185 del banco già misurate
  (nei giri 1 e 2 la forma compressa dell'app coincide con la piena precisione: T4, T15).
- *Verità*: come nel giro 1 per le pagine singole (§ 4.3 e § 10, ore 01:20): il testo è la lettura dell'iPad della pagina; titoli e note
  sono la lettura dell'iPad del volume intero (quella del livello A), coi segmenti che stanno sulla pagina per almeno il 60 per cento delle
  parole; l'affidabilità per volume è quella del livello A. Le pagine rade restano fuori dalle tabelle per situazione (§ 10, 12:10).

**Livello C — le scansioni vere.** Le 19 pagine della prova del 2021 pubblicata dalla Banca d'Italia (§ 21) più altre prove pubblicate apertamente sul
sito ufficiale dell'istituto, di anni o concorsi diversi, fino a circa 80 pagine, con indirizzo e data di consultazione; si
controlla che siano scansioni (nessun carattere di testo). L'insieme si fissa con un manifesto prima di ogni corsa. **Verità** su un
campione dichiarato: le 6 pagine del giro 2 più almeno 6 pagine nuove (almeno 2 per documento nuovo), trascritte da Code a forte
ingrandimento con l'aiuto delle uscite di più modelli, poi verificate alla cieca da un sotto-agente nuovo, parola per parola; si dichiara
l'accordo. Misure: tutte quelle del livello B, più le crocette come nel § 21 (domande ritrovate e in ordine, opzioni, griglie).

### 25.2 Modelli e vie per livello

| livello | modelli e vie |
|---|---|
| A | Heron nell'app; egret-large in Core ML (porto Swift); docling 2.150.1 + Heron; docling + egret-large; struttura dei documenti di Apple; PP-DocLayoutV3 e Marker se il calcolo resta; verità: la lettura dell'iPad dei libri interi |
| B | via dell'app con Apple e con GLM (compresso, Q8), **prima e dopo la correzione della Parte 1**; GLM Q8 grezzo (il testo che la via dell'app riceve); GLM a piena precisione sul sottoinsieme dichiarato; Surya 2.5; Xiaomi-OCR-0 Q8 nel motore dell'app (llama.cpp v1.0.0, come nel giro 2), senza filtro e col filtro dei richiami (§ 25.3); Granite Docling; la lettura di Apple con la richiesta classica e con la struttura dei documenti (sull'immagine dell'app, `visiontesto`); le varianti A, B, D (giro 2); le combinazioni testo di GLM sulle regioni di Heron e testo di Xiaomi sulle regioni di egret-large; dots.ocr solo se avanza calcolo, su un sottoinsieme dichiarato |
| C | tutti i modelli e le vie del livello B, compresa la via dell'app prima e dopo la correzione, sulle pagine vere |

Sulle pagine non ruotate la via dell'app prima e dopo la correzione deve dare letture identiche al byte (Parte 1): lì basta una corsa;
la differenza si misura sulle pagine ruotate (livello B) e sulle pagine vere (livello C).

### 25.3 La misura nuova: il rumore udibile

Il **rumore udibile** è ciò che VoiceOver leggerebbe ad alta voce senza che sia testo della pagina. Si conta sull'uscita che arriva
all'orecchio: per le vie dell'app la lettura finale (i segmenti della Lettura Continua); per i modelli del banco l'uscita intera, perché
tutto il testo d'uscita arriva all'orecchio (§ 6.3). Classi (espressioni esatte in `globale/strumenti/rumore.py`, fissate ora):
- **R1 notazione matematica**: il segno del dollaro; la barra rovesciata seguita da lettere (comandi come `\frac`, `\mathrm`, `\text`,
  `\cdot`, `\S`); le parentesi graffe; l'accento circonflesso e il trattino basso usati come apice e pedice (`^{…}`, `^1`, `_{…}`).
- **R2 segni di formattazione**: cancelletti a inizio riga (titoli markdown); asterischi e trattini bassi doppi dell'enfasi; barre verticali
  delle tabelle; righe di trattini delle tabelle markdown; marcatori HTML o XML (`<…>`, compresi quelli OTSL di Granite e di Xiaomi);
  entità HTML (`&amp;`, `&nbsp;`…).
- **R3 simboli che sulla pagina non ci sono**: i caratteri di simbolo (categorie Unicode dei simboli e la punteggiatura non comune) che
  compaiono nell'uscita della pagina più volte che nel livello di testo della pagina: si conta l'eccesso; esclusi i segni già contati in
  R1, R2 e R5 e la punteggiatura comune.
- **R4 parti ripetute**: righe dell'uscita di almeno quattro parole uguali (normalizzate) a una riga precedente della stessa pagina, oltre
  le ripetizioni della verità; e **cicli**, una sequenza di 3-20 parole ripetuta di fila almeno tre volte (si contano le parole delle
  ripetizioni oltre la prima).
- **R5 richiami scritti come formule**: il numero di un richiamo scritto come `$^{12}$`, `^{12}`, `^12` attaccato a una parola,
  `<sup>12</sup>` o `\textsuperscript{12}` (contati qui e non in R1 o R2).

Unità: segni o marcatori (R1, R2, R3, R5) e parole ripetute (R4) **per mille parole della verità**, per pagina e per configurazione, con
numero di pagine, mediana e dispersione. **Che cosa si sentirebbe**: il nome di ogni segno e se VoiceOver lo pronuncia al livello di
punteggiatura predefinito («Alcuni»), dalle tabelle della punteggiatura di VoiceOver del sistema (`ScreenReaderCore.framework`,
`SCRCPunctuationLevel_*.scrconfig`, macOS 27.0.1: fonte, file di sistema letti il 2026-11-19); i nomi italiani pronunciati non stanno in
quei file e VoiceOver non si può accendere da qui senza controllare un'altra app: **dedotti** e dichiarati come tali. **Verifica a mano**
del conteggio: su un campione fisso di 20 pagine per 4 configurazioni Code riconta leggendo le uscite e riporta l'accordo. **Il filtro di
Xiaomi-OCR-0** (laboratorio, `filtro_richiami.py`, fissato ora): riscrive solo i richiami della classe R5 come il numero, attaccato alla
parola che lo precede come nella verità; null'altro. Si misurano il rumore prima e dopo per classe, e le parole prima e dopo (un filtro che
toglie testo vero si vede come parole perse in più). Impronte dei due strumenti al momento del metodo (sha256, 16:14): `rumore.py`
`d22bb0e6…`, `filtro_richiami.py` `13606427…`; ogni ritocco successivo va nel § 10 con l'ora e il motivo.

### 25.4 Il campione contro il corpus (Parte 5)

- **Unità**: «banco» = le 185 pagine coi dati dei giri 1 e 2; «nuove» = le pagine nuove del livello B, disgiunte dal banco (il confronto
  indipendente); «B» = banco più nuove (i numeri finali del giro). Per la struttura, le 34 pagine con verità per blocchi contro il livello A
  (accordo con la lettura dell'iPad su tutto il corpus).
- **Classifiche**: per ogni misura (lettere, cifre, parole perse, inventate, plausibili, rumore, titoli, note, richiami) i modelli si
  ordinano sul banco e sulle nuove; la somiglianza è la **tau-b di Kendall** fra le due classifiche, con l'intervallo al 95 per cento per
  ricampionamento delle pagine nuove (10.000, seme fisso 20261119).
- **Scarti**: ogni confronto appaiato dei giri 1 e 2 (T4, T11, T15) si rifà sulle nuove con l'intervallo; «regge» se il valore del giro sta
  dentro l'intervallo delle nuove con lo stesso segno, «cambia» se ne esce (si dice di quanto), «indicativa a ragione» o «a torto» per le
  caselle che nei giri 1 e 2 avevano meno di 20 pagine.
- Si rifanno le verifiche di H1-H4 e le risposte alle cinque domande col materiale nuovo; ognuna delle 40 frasi per la radio del § 23.7 si
  segna **confermata** (stesso senso e numero dentro l'intervallo), **corretta** (stesso senso, numero nuovo) o **smentita** (senso
  opposto), col numero nuovo.

### 25.5 Il controllo semantico (Parte 6)

Sulle pagine che le misure segnalano come anomale (regola del § 8) e su un campione fisso di al più 5 pagine per situazione, scelte fra le
pagine nuove del livello B nell'ordine dell'impronta e uguali per tutti i modelli, più 12 pagine ruotate (4 per angolo) e le pagine vere
con la verità. Stessa tassonomia del § 7 più le classi del rumore udibile. **Prova alla cieca** con un sotto-agente nuovo, che non sa quale
modello ha prodotto quale uscita, sulle coppie del fulcro (GLM a piena precisione contro la via GLM dell'app; Surya contro la via GLM
dell'app; docling contro Heron nell'app per la struttura) e su Xiaomi-OCR-0 contro GLM; il sotto-agente giudica anche ciò che si sente. Si
riporta l'accordo; dove non coincide si rilegge e si decide dichiarandolo; quando sbaglia la verità la si corregge con una nota e si
ricalcola per tutti.

### 25.6 I livelli del report e i numeri

I livelli del § 9 (dati grezzi solo nel laboratorio; riassunti; confronti appaiati; diagnosi semantica; classifica). Come nei giri
precedenti: numero di pagine, mediana e dispersione; confronti appaiati con l'intervallo della differenza (10.000 ricampionamenti, seme
fisso); caselle con meno di 20 pagine indicative; ogni numero ricalcolabile dagli script di `globale/strumenti/` sui dati grezzi. Il metro
del testo è quello del giro 2 (apostrofo unificato, lettere e cifre separate). Le tabelle nuove continuano la numerazione (T23 in poi).

**Parte 1, le reti** (dal brief): la correzione delle pagine ruotate si prova sulle 19 pagine vere e su pagine ruotate costruite apposta, con
la prova al contrario (correzione tolta: il terzo alto torna a mancare); con le pagine non ruotate la via delle scansioni deve dare letture
identiche al byte a quelle del giro 1 su tutto il banco (quattro configurazioni); rete sul parlato verde; vista del Mac contro l'iPad 55 su
55, con l'eccezione dichiarata dei titoli; test d'unità e d'interfaccia del Mac verdi, compresi quelli nuovi.

### 25.7 Check-up (campo, 16:05-16:07; due consultazioni: PyPI, API di Hugging Face e di GitHub)

Stesse versioni e revisioni dei giri 1 e 2 per tutti i modelli e i motori misurati: surya-ocr 0.24.0, marker-pdf 2.2.0, transformers
5.23.0, torch 2.15.0, coremltools 9.0; GLM-OCR GGUF `65a42de1`, GLM-OCR ufficiale `2e85a628`, Surya 2.5 GGUF `eb78671a`, Granite Docling GGUF
`684c1800`, Heron `8f39ad3c`, egret medium, large e xlarge `77ede7cc`, `fff417c7`, `23857d16`, Xiaomi-OCR-0 `bbd8cf8d`, PP-DocLayoutV3
`e4f489dc`, MiniCPM-OCR GGUF `0133ad8d`, dots.ocr GGUF `2c093a32`; llama.cpp: la release segnata «Latest» resta v1.0.0, le build numerate
vanno avanti (b12541 del 2026-11-19). **Una novità: docling 2.151.0, pubblicato oggi (2026-11-19, PyPI).** Scelta: il giro misura con
2.150.1, la versione del banco, perché il confronto fra banco e corpus chiede le stesse versioni; la 2.151.0 si prova sul sottoinsieme fisso
del giro 1 solo se avanza calcolo, come riferimento di versione.
<!-- METODO3:fine -->

## 26. Giro globale, Parte 1 — La correzione delle pagine ruotate, nell'app Mac (campo)

<!-- G3P1:inizio -->
**Il difetto, misurato prima di correggere** (campo, 16:12, pagine sintetiche costruite con contrassegni noti: un quadrato nero in alto a
sinistra, righe di prova; rotazione 0, 90, 180 e 270, ciascuna con il riquadro di ritaglio all'origine e spostato di 30 punti; strumento
`globale/strumenti/rotazione/prova_rese.swift` nel laboratorio). `PDFPage.draw(with:to:)` disegna già la pagina ruotata e riportata all'origine
del suo riquadro di ritaglio (applica da sé `transform(for:)`). La resa dell'app (`LetturaScansioni.immagine(della:)`) dava alla tela la misura
del riquadro **non ruotato** e traslava di nuovo sul riquadro: giusta solo a 0 e a 180 gradi col riquadro all'origine; a 90 e a 270 gradi la
pagina verticale finiva in una tela orizzontale; con il riquadro spostato la pagina scivolava di quanto è spostato. Una tela sulla misura
**mostrata** (lati scambiati a 90 e 270 gradi) senza traslazione nostra dà la pagina giusta in tutti gli otto casi; la traslazione aggiunta a
`transform(for:)` no.

**La correzione** (commit `cbb1eb3`, solo codice del Mac): in `LetturaScansioni` la misura della pagina come si mostra (`misuraMostrata`), la
resa sulla tela di quella misura senza traslazione nostra, e la resa per il modello d'impaginazione (`resaPerImpaginazione`) fatta nel codice
del Mac sulle sole pagine ruotate o col riquadro spostato, con gli stessi passi del modulo condiviso (sulle altre resta la resa del modulo, al
byte); in `EstrattoreScansioni` righe, regioni e pagina dell'estrazione nello spazio della pagina come si mostra. Il modulo condiviso sotto
`app/ios` non si tocca. Per il test d'interfaccia, un generatore della scansione sintetica salvata in orizzontale con `/Rotate 270`
(`--scansione-ruotata-di-prova`, come la scansione di prova che l'app già scrive).

**Le prove e la prova al contrario** (campo):
- 7 test d'unità nuovi (`PagineRuotateScansioniTests`, `ResaPagineRuotateTests`): la stessa pagina sintetica a 90, 180 e 270 gradi e col riquadro
  spostato dà l'immagine della pagina diritta (differenza media dei pixel sotto 2 su 255), la lettura di Apple attraverso l'estrattore legge la
  riga in alto e quella in fondo e le mette in alto e in fondo nella pagina dell'estrazione, le regioni di Heron sono quelle della pagina diritta;
  sulle pagine diritte la resa nuova è identica al byte alla vecchia, e quella per l'impaginazione a quella del modulo. **Al contrario**: i tre test
  che usano l'interfaccia di prima, fatti girare sul codice di prima, falliscono con 29 asserzioni.
- Test d'interfaccia nuovo (l'app vera, la scansione sintetica ruotata, la lettura di Apple): con l'app corretta la lettura ha 25 elementi e
  porta il titolo in testa alla prima pagina e la nota in fondo; con l'app di prima, su un file del laboratorio fatto con lo stesso generatore, 2 elementi: il test fallisce sul numero degli elementi,
  prima di arrivare al titolo.
- **Identità con tutto spento**: la via delle scansioni corretta sulle 185 pagine del banco del giro 1 (tutte diritte, riquadro all'origine), nelle
  quattro configurazioni (due scansioni, due lettori): letture identiche al byte 260 file su 260 e righe delle pagine lette 185 su 185 in ciascuna.
- Test d'unità del Mac: 180, zero falliti, 5 saltati (lettura 80 con 1, kit 100 con 4). Test d'interfaccia: 19, 13 passati, 6 saltati (a richiesta
  o per la navigazione da tastiera spenta, come nei giri precedenti), zero falliti. Rete sul parlato verde (officina a `cbb1eb3`, 192 descrizioni
  su 192 identiche al byte, del modulo e per VoiceOver). Rete della vista del Mac verde: vista del Mac sulla lettura dell'iPad 55 libri su 55;
  l'app che importa da sé 19 su 55 identici, con le 36 differenze dell'estrattore identiche al byte a quelle della corsa di riferimento (`d4d4d60`),
  eccezione dei titoli dichiarata come nei giri precedenti.

**L'iPad: solo una misura, senza cambiare niente** (campo; strumento `globale/ipad_misura`, che usa il modulo condiviso `ScaboPageStructure` per
percorso, compilato nel laboratorio; `app/ios` invariato prima e dopo). Il modulo ha la stessa costruzione della resa di prima
(`HeronPageRenderer.renderPage`; anche `RegionCropper.pngData`, letto senza modificarlo). Regioni del modello sulla resa del modulo ritrovate
(stessa etichetta, sovrapposizione almeno 0,5) fra quelle della resa della pagina come si mostra:

| pagine | regioni ritrovate |
|---|---|
| costruite diritte (controllo), 24 | 367 su 367 |
| costruite a 90 gradi, 24 | 6 su 370 |
| costruite a 180 gradi, 24 | 370 su 370 |
| costruite a 270 gradi, 24 | 6 su 370 |
| vere diritte, 43 | 1.324 su 1.324 |
| vere a 90 gradi, 2 | 2 su 9 |
| vere a 180 gradi, 1 | 26 su 26 |
| vere a 270 gradi, 29 | 13 su 722 |
| pagine col testo dei quattro volumi col riquadro spostato, 24 | 47 su 444 |

**Stesso difetto, con un caso in più che pesa sull'iPad oggi.** Sull'iPad il modulo serve al riconoscimento delle risorse visive dei PDF col
testo (`VisualRegionDetector`) e al loro ritaglio per l'esportazione (`VisualResourceExport`, `RegionCropper`): le pagine ruotate sono già
escluse da entrambi (su di esse l'iPad non ha risorse visive, invece di averne di sbagliate: dedotto dal codice), ma le pagine col **riquadro di
ritaglio spostato dall'origine** no. Nel corpus sono 3.035 pagine su 23.566 (12,9 per cento; campo): v06, v26 e v32 interi, v39 per 380 pagine su 384, e 60
pagine sparse in altri nove volumi; lì le regioni del modulo nascono da una pagina spostata (47 regioni su 444 ritrovate) e il ritaglio esce spostato (differenza
del ritaglio contro la resa giusta: mediana fra le pagine 53,5 su 255, media 48,8, contro 11-16 sulle pagine diritte: campo). Oggi la lettura dell'iPad non annuncia risorse
visive su quei quattro volumi (campo); la stessa resa del modulo serve anche alla lettura migliore del Mac sui PDF col testo (`OfficinaMac`,
dedotto dal codice) e a Heron nell'app sui PDF col testo, misurato nel livello A. È fra le decisioni per il maintainer, per dopo la trasmissione.

**Prima e dopo sulle pagine ruotate costruite e sulle scansioni vere**: § 34.
<!-- G3P1:fine -->

## 27. Giro globale, Parte 2 — Il materiale, in tre livelli (campo)

<!-- G3P2:inizio -->
**Livello A — il corpus intero.** 55 documenti (52 volumi e 3 documenti di studio), **23.566 pagine**; 217 senza testo, 1.144 con meno di 200
caratteri, nessuna ruotata; 3.035 col riquadro di ritaglio spostato (§ 26). Le caratteristiche di ogni pagina vengono dalla stessa funzione del
giro 1, verificata al byte: ricalcolate sulle pagine dei volumi d'origine, le 185 pagine del banco danno caratteristiche identiche (185 su 185). Un
solo volume ha il livello di testo da OCR (immagine a tutta pagina sotto il testo), v11, già escluso dal testo nel giro 1. **Verità**: la lettura
dell'iPad dei 55 libri interi, fatta dalla catena dell'app (416 secondi per tutto il corpus). **Affidabilità per volume** (`misure/affidabilita_A.json`
nel laboratorio): 27 volumi hanno segnalibri nel PDF (2.124 in tutto, 1.056 ritrovati fra i titoli della lettura); in 9 la lettura dell'iPad ne
ritrova almeno l'80 per cento (per esempio 44 su 47, 105 su 113, 118 su 121, 86 su 88), in 8 meno di un terzo (segnalibri che non sono titoli
stampati, come un segnalibro per articolo nei codici, o titoli che la lettura non riconosce: con questa verità non si distingue); 15 volumi hanno
pagine di sommario o d'indice, e l'indice stampato dà quote alte dove è un sommario dei capitoli (161 su 166, 69 su 85) e basse dove le pagine
d'indice sono indici analitici (le voci non sono titoli). Dove manca una verità indipendente l'accordo si dice «non validato».

**Livello B — il campione largo.** 478 pagine: le 185 del banco del giro 1 e **293 pagine nuove** da 52 documenti (manifesto `e08a5589…`, scelta
`50273006…`, congelati alle 16:25, prima di ogni corsa sulle pagine nuove): strato generale 255 (5 pagine per documento nell'ordine
dell'impronta), più 38 per riempire le situazioni scarse (tabelle 16, sommari e indici 15, figure e didascalie 7). Ogni situazione del § 4.2 ha ora
almeno 24 pagine (tabelle 29, sommari e indici 24, figure e didascalie 24, maiuscoletto 51, testatina in maiuscoletto 50, elenchi 36, note dense
51, due colonne 32, glosse 61), da più volumi; fa eccezione la forma: le pagine **dense a due colonne il corpus le ha quasi tutte in due volumi** (i
codici: 3.560 delle 3.582; 22 in v26); nel livello B sono 28 (19 del banco, 9 nuove). Tre forme per pagina con la ricetta e il seme del giro 1; zero caratteri di testo nelle scansioni. **72 pagine
ruotate**: 24 pagine, una per documento, a 90, 180 e 270 gradi, con l'immagine salvata ruotata e la rotazione dichiarata; MuPDF le mostra
identiche alla scansione pulita (differenza zero). Sottoinsieme di GLM a piena precisione: 60 pagine nuove. **Composizione**: a peso di pagina il
corpus è fatto per il 22,9 per cento dai due codici e per il 16,4 da pagine a due colonne; il banco del giro 1 ne aveva il 14,1 e il 10,8, le pagine
nuove (scelte per documento) il 4,8 e il 4,1. Per questo la Parte 5 dà anche una stima pesata sulle pagine del corpus.

**Livello C — le scansioni vere.** 75 pagine: le 19 del giro 2 e **56 pagine nuove da 19 documenti** pubblicati apertamente sul sito ufficiale della
Banca d'Italia (test a risposta multipla, tracce e testi delle prove dei concorsi del 2014, 2015, 2018, 2019, 2022, 2024 e 2025; fonte: pagine dei
bandi, https://www.bancaditalia.it/chi-siamo/lavorare-bi/informazioni-concorsi/, consultate e scaricate il 2026-11-19 fra le 16:31 e le 16:33;
cinque consultazioni per il materiale pubblico); 21 file scaricati, 2 esclusi perché hanno un livello di testo (OCR). Manifesto `28ffa58d…`,
fissato prima di ogni corsa; regola: 3 pagine per documento nell'ordine dell'impronta più ogni pagina a 90 o 180 gradi. Rotazioni delle pagine
nuove: 35 a 0 gradi, 18 a 270, 2 a 90, 1 a 180 (con quelle del giro 2, 32 pagine ruotate su 75). Produttori dichiarati: tre modelli di
scanner (6 file), due programmi di Adobe (2), nessuno (11). **Verità** su 14 pagine: le 6 del giro 2 e 8 nuove (2 per documento da 4 documenti, con le rotazioni 270, 90, 180 e 0;
campione fissato prima delle corse), trascritte da Code a forte ingrandimento con l'aiuto della bozza della lettura di Apple; **verificate alla
cieca** da un sotto-agente nuovo: 1.736 parole, zero discrepanze; segnalate tre incoerenze di somma nei prospetti originali, trascritti come
stampati.

**Estensione del livello B (indicazione del maintainer a giro avviato, 17:41).** Scelta alle 17:46, prima di ogni sua corsa e senza toccare il
campione congelato (`bancoE/SCELTA_EST.json` `45b7cb8f…`, regola in `strumenti/scegli_estensione_b.py` `7795d724…`): solo caratteristiche delle
pagine e la verità di riferimento, che dice soltanto se la pagina ha parole lette dall'iPad (senza, una pagina non entra nelle misure del
testo). **Strato 1**, 24 pagine: le tre situazioni che nel livello B avevano meno di 20 pagine misurate (tabelle 17, sommari e indici 18,
figure e didascalie 13), portate a 24 col giro a turno fra i volumi nell'ordine dell'impronta, come il livello B; nessun volume mancava nel
livello B (55 su 55). **Strato 2**, 168 pagine: ripartite fra 45 documenti in proporzione alle loro pagine nell'universo (v04 21, v05 20, v30 12,
v06 11…), per stringere le stime pesate sul corpus, dove le 293 pagine erano 5 per documento qualunque fosse la grandezza; dentro ogni
documento l'ordine dell'impronta, con l'elenco intrecciato perché ogni prefisso resti circa proporzionale. **192 pagine in 8 blocchi di 24**,
costruite alle 17:47 con la ricetta e il seme del giro 1 (`bancoE/MANIFESTO_EST.json` `386a9507…`), verità alle 17:49 (lettura dell'iPad di
ogni pagina col testo, 8 secondi). Le corse fanno i blocchi in ordine, ciascuno con tutte le vie del fulcro (GLM nell'app, Xiaomi-OCR-0 Q8,
Surya, la lettura di Apple con le due richieste, la via dell'app corretta con Apple; pulita e degradata); l'estensione riportata è il prefisso
di blocchi completati; nessun blocco parte dopo le 6:15, per lasciare le ultime tre ore prima del tetto al controllo semantico, alla
revisione e al report; gli altri modelli solo dopo dots e se resta tempo.
<!-- G3P2:fine -->

<!-- G3BOZZA:inizio -->
**Giro globale concluso: numeri finali (livello B nelle due forme, estensione separata e insieme, livelli A e C, notte), verifiche e due passate di revisione.**

## 28. Giro globale, Parte 3 — Le corse (campo)

<!-- G3P3:inizio -->
Ordine del brief: Parte 1, poi il livello B, poi il C, poi l'A; in pratica il livello A gira in una seconda fila, perché i suoi modelli sono
veloci e non pesano sul lettore pesante del momento. **Due file** (§ 25): **H**, i lettori pesanti, uno alla volta; **L**, i modelli veloci del
livello A (Heron ed egret in Core ML, docling con Heron ed egret-large, la struttura dei documenti di Apple, PP-DocLayoutV3), un libro per corsa.
Ogni corsa: `sandbox-exec` con la rete esterna negata, sonda passiva (carico, scheda grafica, potenza, calore, connessioni; dalle 17:10 anche il
consumo del sistema, valido a batteria), cartella temporanea propria, impronta sha256 di ogni strumento nel registro della corsa e della fila,
priorità bassa di giorno (`nice 10` nominale, 15 effettivo: zsh aggiunge 5 ai lavori in sottofondo, trovato prima delle misure della notte, § 41; le misure della notte e le corse di qualità dopo le misure a nice 0); registri in `globale/registri/coda_H.log` e `coda_L.log` del laboratorio. **Byte verso l'esterno: 0 in
tutte le corse** (tabella delle corse, colonna «byte esterni»).

**Che cosa è cambiato durante il giro, con l'ora e il motivo** (tutto nel § 10):
- 17:07-17:43 a batteria (alimentatore staccato a giro avviato): guardia delle file fra una corsa e l'altra (sotto il 25 per cento),
  guardia dentro le corse dalle 17:40 (sotto il 20 per cento le mie corse si sospendono e riprendono con l'alimentatore), la notte rimanda
  le misure a batteria sotto il 60 per cento; nessuna corsa sospesa (la batteria non è scesa sotto il 40 per cento).
- 17:25 e 17:31: file riordinate (prima la pulita del livello B, le vere e le ruotate; il livello A libro per libro), con le corse in volo
  chiuse come orfane; mai uno script di fila modificato mentre gira (copie numerate).
- 17:41 indicazione del maintainer: estensione del livello B (§ 27), priorità normale di notte a Mac libero, tetto del calcolo alle 6:51.
- 18:4x: GLM nell'app sulla degradata spostato dopo le misure della notte (a priorità normale); prima delle 23 solo corse corte.
<!-- G3P3:fine -->

## 29. Giro globale — Il rendimento generale sul campione largo e, per la struttura, sul corpus intero (campo)

<!-- G3S29:inizio -->
**Testo** (T23; metro per pagina del giro 2, apostrofo unificato, pagine in errore fuori; banco = 179 pagine del giro 1 senza v11; nuove = 293
pagine del livello B; «pesata» = stima sulle pagine del corpus, pesi pagine dell'universo del documento / pagine nuove scelte da lì). Sulla
scansione pulita, parole perse: Surya 0,23 per cento sulle nuove (0,32 pesato sul corpus; banco 1,31), docling + egret-large 1,42 (1,76),
docling 1,46 (1,84), Xiaomi-OCR-0 Q8 1,54 (2,05), GLM Q8 grezzo 1,94 (3,23), Apple con la richiesta classica 2,23 (2,88), Apple righe
grezze 2,91 (3,16), via GLM dell'app 2,94 (5,26), via di Apple dell'app 3,35 (5,49), Granite 3,83 (4,27). Lettere sbagliate: Surya 0,01,
Xiaomi 0,03, GLM grezzo 0,05, docling ed egret 0,05, via GLM 0,09, via di Apple 0,17, Apple classica 0,21, Apple righe 0,33, Granite 0,42.
**Le pagine nuove perdono meno parole del banco per quasi tutti** (non GLM a piena precisione, sul suo sottoinsieme di 60 pagine: 3,15
contro 2,22); il banco pesa di più le pagine difficili e i codici (dedotto). La stima pesata sul corpus sta di solito fra le pagine nuove e
il banco; per le due vie dell'app torna vicina al banco (5,3-5,5 contro 6,0-6,4), perché il corpus a peso di pagina è per il 23 per cento i
due codici, dove la catena perde le glosse fittizie (§ 31); per GLM grezzo, Xiaomi, GLM a piena precisione e la variante B sta sopra il
banco. **Attenzione alle stime pesate** (rilievo della revisione, § 43): dove una sola pagina pesa oltre un quinto del numeratore pesato
la T23 lo segna (⚠) e dà la stima senza quella pagina (la stima pesata di GLM a piena precisione, sul suo sottoinsieme di 60 pagine, non è una stima del corpus: una pagina ne fa il 55 per cento); per GLM grezzo una pagina del codice a due colonne, dove GLM salta parte della colonna
destra, fa il 38 per cento (3,23; senza, 2,05); per docling ed egret una pagina di v27 il 33-34 (1,84 e 1,76; senza, 1,25 e 1,17). Le stime
sul corpus più solide sono quelle col livello B e l'estensione insieme (§ 35.1), dove i due codici hanno 21 e 20 pagine in più. **Un limite del livello B, visto nei numeri e dichiarato**
(§ 10): ogni pagina nuova è un documento di una pagina, e la catena dell'app riconosce testatine e piè dalla loro ripetizione fra le pagine;
sulle pagine nuove le vie dell'app portano nel flusso il 67-69 per cento delle testatine contro il 20-21 del banco (i lettori da soli 15-17
in tutti e due). Per le vie dell'app, le testatine nel flusso e le parole plausibili inventate delle pagine nuove non si confrontano col
banco; le parole perse sì.

**Struttura sul corpus intero** (T28, livello A, 55 documenti, accordo con la lettura dell'iPad): (vedi § 30, tabella T28).
<!-- G3S29:fine -->

### Tabella T23 — Testo sul campione largo, scansione pulita: banco (179 pagine: le 185 senza le 6 di v11), pagine nuove (livello B), insieme, e la stima pesata sulle pagine del corpus (per cento; [intervallo al 95 %]; (mediana per pagina, quartili))

| configurazione | pagine (banco / nuove) | parole perse: banco | nuove | insieme | pesata sul corpus | lettere sbagliate: nuove | cifre sbagliate: nuove | plausibili inventate ‰: nuove |
|---|---|---|---|---|---|---|---|---|
| App: Apple + Heron (corretta) | 179 / 293 | 6,44 [4,04; 9,08] (med. 1,31, 0,40-3,68) | 3,35 [2,21; 4,71] (med. 0,60, 0,00-1,69) | 4,44 [3,28; 5,70] (med. 0,79, 0,00-2,16) | 5,49 [3,05; 7,81] | 0,17 [0,10; 0,26] (med. 0,03, 0,00-0,10) | 0,45 [0,32; 0,60] (med. 0,00, 0,00-0,00) | 3,81 [2,62; 5,28] (med. 0,00, 0,00-2,45) |
| App: GLM + guardia + Heron (corretta) | 179 / 293 | 6,02 [3,58; 8,69] (med. 0,79, 0,00-2,95) | 2,94 [1,81; 4,29] (med. 0,35, 0,00-0,93) | 4,02 [2,87; 5,29] (med. 0,47, 0,00-1,44) | 5,26 [2,84; 7,58] | 0,09 [0,06; 0,12] (med. 0,00, 0,00-0,09) | 0,15 [0,08; 0,23] (med. 0,00, 0,00-0,00) | 2,97 [2,07; 4,05] (med. 0,00, 0,00-2,07) |
| Apple, righe grezze | 179 / 293 | 4,15 [3,52; 4,93] (med. 3,27, 1,86-4,82) | 2,91 [2,57; 3,28] (med. 2,14, 0,79-3,61) | 3,35 [3,03; 3,71] (med. 2,46, 1,24-4,13) | 3,16 [2,79; 3,50] | 0,33 [0,26; 0,42] (med. 0,16, 0,00-0,39) | 0,54 [0,38; 0,72] (med. 0,00, 0,00-0,00) | 3,84 [2,68; 5,27] (med. 0,00, 0,00-2,82) |
| GLM Q8, testo grezzo | 179 / 293 | 2,24 [1,59; 3,08] (med. 0,83, 0,19-2,80) | 1,94 [1,48; 2,63] (med. 1,20, 0,26-2,01) | 2,05 [1,65; 2,57] (med. 1,16, 0,24-2,11) | 3,23 [1,87; 5,74] ⚠ una pagina fa il 38 %; senza: 2,05 | 0,05 [0,04; 0,07] (med. 0,00, 0,00-0,06) | 0,05 [0,00; 0,13] (med. 0,00, 0,00-0,00) | 0,95 [0,53; 1,48] (med. 0,00, 0,00-0,00) |
| GLM piena precisione (sottoinsieme) | 179 / 60 | 2,22 [1,57; 3,05] (med. 0,89, 0,18-2,74) | 3,15 [1,79; 5,59] (med. 1,58, 0,77-2,60) | 2,51 [1,80; 3,49] (med. 1,23, 0,23-2,73) | 4,85 [2,11; 10,06] ⚠ una pagina fa il 55 %; senza: 2,31 | 0,05 [0,03; 0,07] (med. 0,00, 0,00-0,09) | 0,05 [0,00; 0,12] (med. 0,00, 0,00-0,00) | 0,31 [0,08; 0,62] (med. 0,00, 0,00-0,00) |
| Surya 2.5 | 179 / 293 | 1,31 [0,73; 2,11] (med. 0,18, 0,00-0,81) | 0,23 [0,14; 0,38] (med. 0,00, 0,00-0,19) | 0,61 [0,39; 0,89] (med. 0,00, 0,00-0,29) | 0,32 [0,21; 0,44] | 0,01 [0,01; 0,02] (med. 0,00, 0,00-0,00) | 0,24 [0,11; 0,40] (med. 0,00, 0,00-0,00) | 1,59 [1,09; 2,18] (med. 0,00, 0,00-0,00) |
| Granite Docling | 179 / 293 | 4,62 [2,59; 7,23] (med. 1,19, 0,41-3,27) | 3,83 [2,64; 5,25] (med. 0,70, 0,21-2,09) | 4,11 [3,03; 5,38] (med. 0,93, 0,27-2,42) | 4,27 [2,85; 6,00] | 0,42 [0,38; 0,47] (med. 0,32, 0,15-0,51) | 0,35 [0,19; 0,53] (med. 0,00, 0,00-0,00) | 3,50 [2,81; 4,26] (med. 0,00, 0,00-3,82) |
| Xiaomi-OCR-0 Q8 | 179 / 293 | 1,89 [1,27; 2,69] (med. 0,67, 0,00-2,05) | 1,54 [1,38; 1,71] (med. 1,20, 0,29-2,01) | 1,67 [1,42; 1,96] (med. 1,12, 0,21-2,02) | 2,05 [1,80; 2,28] | 0,03 [0,02; 0,03] (med. 0,00, 0,00-0,02) | 0,14 [0,05; 0,25] (med. 0,00, 0,00-0,00) | 0,60 [0,23; 1,08] (med. 0,00, 0,00-0,00) |
| docling 2.150.1 | 179 / 293 | 3,37 [1,77; 5,66] (med. 0,85, 0,26-2,46) | 1,46 [0,81; 2,63] (med. 0,41, 0,00-1,06) | 2,13 [1,30; 3,24] (med. 0,57, 0,00-1,48) | 1,84 [1,01; 3,26] ⚠ una pagina fa il 33 %; senza: 1,25 | 0,05 [0,04; 0,06] (med. 0,00, 0,00-0,05) | 0,41 [0,28; 0,55] (med. 0,00, 0,00-0,00) | 2,10 [1,56; 2,73] (med. 0,00, 0,00-2,09) |
| docling + egret-large | 179 / 293 | 2,82 [1,55; 4,96] (med. 0,78, 0,24-2,46) | 1,42 [0,78; 2,58] (med. 0,42, 0,00-1,05) | 1,91 [1,16; 2,96] (med. 0,53, 0,00-1,32) | 1,76 [0,95; 3,18] ⚠ una pagina fa il 34 %; senza: 1,17 | 0,05 [0,04; 0,06] (med. 0,00, 0,00-0,06) | 0,39 [0,26; 0,54] (med. 0,00, 0,00-0,00) | 2,01 [1,48; 2,63] (med. 0,00, 0,00-2,03) |
| Apple, richiesta classica | 179 / 293 | 3,57 [2,97; 4,36] (med. 2,85, 1,58-4,31) | 2,23 [2,02; 2,43] (med. 1,86, 0,41-2,86) | 2,70 [2,44; 3,01] (med. 2,10, 0,83-3,45) | 2,88 [2,48; 3,22] | 0,21 [0,18; 0,23] (med. 0,11, 0,00-0,32) | 0,44 [0,30; 0,60] (med. 0,00, 0,00-0,00) | 2,03 [1,54; 2,57] (med. 0,00, 0,00-2,21) |
| Apple, struttura dei documenti (la richiesta dell'app) | 179 / 293 | 4,15 [3,52; 4,93] (med. 3,27, 1,86-4,82) | 2,75 [2,48; 3,03] (med. 2,11, 0,79-3,53) | 3,24 [2,95; 3,56] (med. 2,45, 1,24-4,13) | 3,12 [2,74; 3,45] | 0,29 [0,24; 0,35] (med. 0,16, 0,00-0,39) | 0,52 [0,37; 0,69] (med. 0,00, 0,00-0,00) | 3,36 [2,48; 4,39] (med. 0,00, 0,00-2,75) |
| Variante A: classica, via Apple | 179 / 293 | 5,70 [3,14; 8,64] (med. 0,75, 0,20-2,60) | 2,72 [1,60; 4,08] (med. 0,38, 0,00-1,05) | 3,76 [2,59; 5,12] (med. 0,45, 0,00-1,42) | 5,32 [2,92; 7,68] | 0,05 [0,04; 0,06] (med. 0,00, 0,00-0,08) | 0,40 [0,26; 0,55] (med. 0,00, 0,00-0,00) | 2,15 [1,61; 2,75] (med. 0,00, 0,00-2,03) |
| Variante A: classica, via GLM | 179 / 293 | 5,43 [2,87; 8,36] (med. 0,39, 0,00-2,20) | 2,52 [1,39; 3,88] (med. 0,19, 0,00-0,65) | 3,54 [2,36; 4,90] (med. 0,25, 0,00-0,91) | 5,19 [2,74; 7,54] | 0,06 [0,05; 0,07] (med. 0,00, 0,00-0,08) | 0,14 [0,06; 0,23] (med. 0,00, 0,00-0,00) | 1,93 [1,40; 2,52] (med. 0,00, 0,00-1,31) |
| Variante B: senza guardia, via GLM | 179 / 293 | 6,16 [3,60; 9,05] (med. 0,83, 0,00-3,59) | 2,98 [2,07; 4,05] (med. 1,20, 0,27-2,03) | 4,10 [2,99; 5,33] (med. 1,16, 0,20-2,23) | 6,83 [3,59; 10,12] ⚠ una pagina fa il 21 %; senza: 5,57 | 0,05 [0,04; 0,06] (med. 0,00, 0,00-0,06) | 0,02 [0,00; 0,04] (med. 0,00, 0,00-0,00) | 0,91 [0,50; 1,43] (med. 0,00, 0,00-0,00) |
| Variante D: tabelle di Heron, via Apple | 179 / 293 | 6,44 [4,04; 9,08] (med. 1,31, 0,40-3,68) | 3,35 [2,21; 4,71] (med. 0,60, 0,00-1,69) | 4,44 [3,28; 5,70] (med. 0,79, 0,00-2,16) | 5,49 [3,05; 7,81] | 0,17 [0,10; 0,26] (med. 0,03, 0,00-0,10) | 0,45 [0,32; 0,60] (med. 0,00, 0,00-0,00) | 3,81 [2,62; 5,28] (med. 0,00, 0,00-2,45) |
| Variante D: tabelle di Heron, via GLM | 179 / 293 | 6,02 [3,58; 8,69] (med. 0,79, 0,00-2,95) | 2,94 [1,81; 4,29] (med. 0,35, 0,00-0,93) | 4,02 [2,87; 5,29] (med. 0,47, 0,00-1,44) | 5,26 [2,84; 7,58] | 0,09 [0,06; 0,12] (med. 0,00, 0,00-0,09) | 0,15 [0,08; 0,23] (med. 0,00, 0,00-0,00) | 2,97 [2,07; 4,05] (med. 0,00, 0,00-2,07) |
| Comb.: GLM dell'app sulle regioni di Heron | 179 / 293 | 2,24 [1,59; 3,08] (med. 0,83, 0,19-2,80) | 1,94 [1,48; 2,63] (med. 1,20, 0,26-2,01) | 2,05 [1,65; 2,57] (med. 1,16, 0,24-2,11) | 3,23 [1,87; 5,74] ⚠ una pagina fa il 38 %; senza: 2,05 | 0,05 [0,04; 0,07] (med. 0,00, 0,00-0,06) | 0,05 [0,00; 0,13] (med. 0,00, 0,00-0,00) | 0,95 [0,53; 1,48] (med. 0,00, 0,00-0,00) |

### Tabella T23 — Testo sul campione largo, scansione degradata: banco (179 pagine: le 185 senza le 6 di v11), pagine nuove (livello B), insieme, e la stima pesata sulle pagine del corpus (per cento; [intervallo al 95 %]; (mediana per pagina, quartili))

| configurazione | pagine (banco / nuove) | parole perse: banco | nuove | insieme | pesata sul corpus | lettere sbagliate: nuove | cifre sbagliate: nuove | plausibili inventate ‰: nuove |
|---|---|---|---|---|---|---|---|---|
| App: Apple + Heron (corretta) | 179 / 293 | 5,67 [3,59; 7,96] (med. 1,28, 0,38-3,11) | 3,07 [1,98; 4,40] (med. 0,57, 0,00-1,70) | 3,98 [2,96; 5,15] (med. 0,78, 0,00-2,21) | 4,87 [2,74; 7,20] | 0,11 [0,08; 0,15] (med. 0,00, 0,00-0,11) | 0,48 [0,34; 0,64] (med. 0,00, 0,00-0,00) | 2,53 [1,89; 3,23] (med. 0,00, 0,00-2,18) |
| App: GLM + guardia + Heron (corretta) | 179 / 293 | 5,30 [3,01; 7,85] (med. 0,74, 0,19-2,74) | 2,81 [1,72; 4,14] (med. 0,30, 0,00-1,23) | 3,68 [2,62; 4,91] (med. 0,48, 0,00-1,64) | 4,72 [2,58; 7,06] | 0,08 [0,07; 0,10] (med. 0,00, 0,00-0,09) | 0,26 [0,17; 0,36] (med. 0,00, 0,00-0,00) | 2,12 [1,54; 2,76] (med. 0,00, 0,00-1,66) |
| Apple, righe grezze | 179 / 293 | 4,01 [3,40; 4,78] (med. 3,20, 2,01-4,66) | 2,73 [2,45; 3,03] (med. 2,13, 0,74-3,51) | 3,18 [2,89; 3,50] (med. 2,40, 1,15-4,01) | 3,27 [2,87; 3,62] | 0,26 [0,22; 0,31] (med. 0,16, 0,00-0,37) | 0,55 [0,39; 0,73] (med. 0,00, 0,00-0,00) | 2,61 [1,99; 3,30] (med. 0,00, 0,00-2,26) |
| GLM Q8, testo grezzo | 179 / 293 | 2,15 [1,49; 2,98] (med. 0,83, 0,17-2,62) | 1,62 [1,46; 1,80] (med. 1,20, 0,32-2,03) | 1,81 [1,55; 2,12] (med. 1,17, 0,24-2,12) | 2,09 [1,86; 2,32] | 0,06 [0,05; 0,07] (med. 0,00, 0,00-0,09) | 0,05 [0,01; 0,10] (med. 0,00, 0,00-0,00) | 0,87 [0,46; 1,39] (med. 0,00, 0,00-0,00) |
| GLM piena precisione (sottoinsieme) | 179 / 60 | 2,25 [1,59; 3,09] (med. 0,85, 0,21-2,62) | 2,08 [1,76; 2,42] (med. 1,58, 0,77-2,60) | 2,20 [1,73; 2,80] (med. 1,20, 0,26-2,60) | 2,54 [2,10; 3,03] | 0,05 [0,03; 0,07] (med. 0,00, 0,00-0,07) | 0,05 [0,00; 0,12] (med. 0,00, 0,00-0,00) | 0,19 [0,04; 0,37] (med. 0,00, 0,00-0,00) |
| Surya 2.5 | 179 / 293 | 1,31 [0,73; 2,10] (med. 0,19, 0,00-0,81) | 0,18 [0,13; 0,22] (med. 0,00, 0,00-0,17) | 0,57 [0,37; 0,85] (med. 0,00, 0,00-0,29) | 0,29 [0,19; 0,39] | 0,01 [0,01; 0,02] (med. 0,00, 0,00-0,00) | 0,27 [0,13; 0,43] (med. 0,00, 0,00-0,00) | 1,56 [1,07; 2,15] (med. 0,00, 0,00-0,00) |
| Granite Docling | 179 / 293 | 6,84 [5,12; 8,98] (med. 3,81, 1,91-6,69) | 5,92 [4,87; 7,21] (med. 3,17, 1,97-5,15) | 6,24 [5,31; 7,31] (med. 3,35, 1,95-5,62) | 6,39 [5,33; 7,66] | 0,71 [0,65; 0,77] (med. 0,55, 0,34-0,85) | 0,81 [0,50; 1,26] (med. 0,00, 0,00-0,00) | 4,38 [3,77; 5,07] (med. 2,24, 0,00-5,00) |
| Xiaomi-OCR-0 Q8 | 179 / 293 | 1,96 [1,33; 2,76] (med. 0,70, 0,15-2,40) | 1,57 [1,41; 1,74] (med. 1,18, 0,29-2,03) | 1,71 [1,46; 2,01] (med. 1,14, 0,22-2,07) | 2,07 [1,83; 2,29] | 0,03 [0,02; 0,03] (med. 0,00, 0,00-0,00) | 0,13 [0,05; 0,24] (med. 0,00, 0,00-0,00) | 0,62 [0,26; 1,09] (med. 0,00, 0,00-0,00) |
| docling 2.150.1 | 179 / 293 | 2,43 [1,73; 3,33] (med. 1,10, 0,38-2,67) | 1,38 [1,15; 1,64] (med. 0,65, 0,14-1,55) | 1,75 [1,45; 2,10] (med. 0,78, 0,20-1,78) | 1,67 [1,35; 1,95] | 0,08 [0,06; 0,09] (med. 0,00, 0,00-0,11) | 0,44 [0,29; 0,61] (med. 0,00, 0,00-0,00) | 2,35 [1,79; 3,00] (med. 0,00, 0,00-2,32) |
| docling + egret-large | 179 / 293 | 2,41 [1,67; 3,33] (med. 0,88, 0,26-2,51) | 1,33 [1,10; 1,60] (med. 0,56, 0,00-1,51) | 1,71 [1,40; 2,07] (med. 0,70, 0,17-1,76) | 1,50 [1,19; 1,78] | 0,07 [0,06; 0,09] (med. 0,00, 0,00-0,10) | 0,44 [0,28; 0,61] (med. 0,00, 0,00-0,00) | 2,27 [1,72; 2,90] (med. 0,00, 0,00-2,17) |
| Apple, richiesta classica | 179 / 293 | 3,58 [2,98; 4,35] (med. 2,66, 1,50-4,27) | 2,37 [2,14; 2,58] (med. 1,95, 0,61-3,05) | 2,79 [2,53; 3,10] (med. 2,17, 1,03-3,61) | 2,97 [2,58; 3,33] | 0,21 [0,18; 0,24] (med. 0,10, 0,00-0,33) | 0,47 [0,33; 0,63] (med. 0,00, 0,00-0,00) | 2,12 [1,62; 2,69] (med. 0,00, 0,00-2,17) |
| Apple, struttura dei documenti (la richiesta dell'app) | 179 / 293 | 4,01 [3,40; 4,78] (med. 3,20, 2,01-4,66) | 2,73 [2,45; 3,03] (med. 2,13, 0,74-3,51) | 3,18 [2,89; 3,50] (med. 2,40, 1,15-4,01) | 3,27 [2,87; 3,62] | 0,26 [0,22; 0,31] (med. 0,16, 0,00-0,37) | 0,55 [0,39; 0,73] (med. 0,00, 0,00-0,00) | 2,61 [1,99; 3,30] (med. 0,00, 0,00-2,26) |
| Variante A: classica, via Apple | 179 / 293 | 5,19 [2,92; 7,80] (med. 0,79, 0,18-2,46) | 2,73 [1,65; 4,07] (med. 0,48, 0,00-1,32) | 3,59 [2,52; 4,82] (med. 0,61, 0,00-1,59) | 4,77 [2,63; 7,08] | 0,05 [0,04; 0,06] (med. 0,00, 0,00-0,06) | 0,39 [0,27; 0,52] (med. 0,00, 0,00-0,00) | 2,22 [1,66; 2,85] (med. 0,00, 0,00-2,16) |
| Variante A: classica, via GLM | 179 / 293 | 4,91 [2,62; 7,54] (med. 0,41, 0,00-2,20) | 2,58 [1,50; 3,93] (med. 0,30, 0,00-1,03) | 3,40 [2,33; 4,64] (med. 0,35, 0,00-1,23) | 4,69 [2,53; 7,01] | 0,06 [0,05; 0,08] (med. 0,00, 0,00-0,09) | 0,18 [0,11; 0,25] (med. 0,00, 0,00-0,00) | 2,06 [1,53; 2,67] (med. 0,00, 0,00-1,74) |
| Variante B: senza guardia, via GLM | 179 / 293 | 5,82 [3,47; 8,42] (med. 0,79, 0,00-4,20) | 2,62 [1,92; 3,43] (med. 1,20, 0,32-2,11) | 3,74 [2,78; 4,80] (med. 1,16, 0,20-2,22) | 5,19 [3,02; 7,47] | 0,06 [0,05; 0,07] (med. 0,00, 0,00-0,09) | 0,03 [0,00; 0,09] (med. 0,00, 0,00-0,00) | 0,81 [0,40; 1,32] (med. 0,00, 0,00-0,00) |
| Variante D: tabelle di Heron, via Apple | 179 / 293 | 5,67 [3,59; 7,96] (med. 1,28, 0,38-3,11) | 3,07 [1,98; 4,40] (med. 0,57, 0,00-1,70) | 3,98 [2,96; 5,15] (med. 0,78, 0,00-2,21) | 4,87 [2,74; 7,20] | 0,11 [0,08; 0,15] (med. 0,00, 0,00-0,11) | 0,48 [0,34; 0,64] (med. 0,00, 0,00-0,00) | 2,53 [1,89; 3,23] (med. 0,00, 0,00-2,18) |
| Variante D: tabelle di Heron, via GLM | 179 / 293 | 5,30 [3,01; 7,85] (med. 0,74, 0,19-2,74) | 2,81 [1,72; 4,14] (med. 0,30, 0,00-1,23) | 3,68 [2,62; 4,91] (med. 0,48, 0,00-1,64) | 4,72 [2,58; 7,06] | 0,08 [0,07; 0,10] (med. 0,00, 0,00-0,09) | 0,26 [0,17; 0,36] (med. 0,00, 0,00-0,00) | 2,12 [1,54; 2,76] (med. 0,00, 0,00-1,66) |
| Comb.: GLM dell'app sulle regioni di Heron | 179 / 293 | 2,15 [1,49; 2,98] (med. 0,83, 0,17-2,62) | 1,62 [1,46; 1,80] (med. 1,20, 0,32-2,03) | 1,81 [1,55; 2,12] (med. 1,17, 0,24-2,12) | 2,09 [1,86; 2,32] | 0,06 [0,05; 0,07] (med. 0,00, 0,00-0,09) | 0,05 [0,01; 0,10] (med. 0,00, 0,00-0,00) | 0,87 [0,46; 1,39] (med. 0,00, 0,00-0,00) |

## 30. Giro globale — La struttura sul corpus intero (livello A, campo)

<!-- G3STR:inizio -->
Sui 55 documenti col testo (23.566 pagine), per ogni modello d'impaginazione, l'accordo con la lettura dell'iPad del libro intero
(titoli, note, tabelle, didascalie, glosse, testatine nel flusso), con gli intervalli per ricampionamento dei documenti (le pagine di un
documento non sono indipendenti) e le differenze appaiate sugli stessi documenti (T28). La lettura dell'iPad non è una verità
indipendente: dove i segnalibri del PDF la validano (9 documenti con almeno 10 segnalibri e l'80 per cento ritrovati) la tabella dà a
parte la quota; altrove l'accordo resta «non validato» (§ 27).

**Che cosa dice il corpus** (T28; differenze appaiate per ricampionamento dei documenti):
- **Note**: egret-large (89-90 per cento, in Core ML e in docling) e PP-DocLayoutV3 (89) contro Heron (65 nel porto Swift, 74 in docling):
  +24-25 punti sullo stesso porto Swift.
- **Titoli**: Heron ed egret si equivalgono (egret meno Heron −0,6 [−1,9; +0,5] nel porto Swift, −1,0 [−2,1; −0,2] in docling);
  PP-DocLayoutV3 67 per cento, con meno titoli in più (7.473 contro 10.300-10.860). Lo scarto fra docling e il porto Swift (+8,8 punti) viene
  tutto dai quattro volumi col riquadro di ritaglio spostato: lì Heron nel porto Swift trova 17 titoli su 1.086, docling con lo stesso Heron
  843; sugli altri 51 documenti −0,2 [−2,2; +3,4]. È il difetto della resa del modulo condiviso misurato nel § 26, che la correzione del Mac
  non tocca.
- **Glosse a margine**: solo PP-DocLayoutV3 le riconosce, 5.517 su 11.757 (47 per cento [18; 70]); tutti gli altri zero.
- **Tabelle**: Heron e PP-DocLayoutV3 80 su 86, egret 69-76, la struttura dei documenti di Apple 70; **didascalie** 6-9 su 12.
- **Testatine nel flusso**: docling con Heron 23 per cento, PP-DocLayoutV3 30, egret 31-54, Heron nel porto Swift 46, Apple 62.
- **La struttura dei documenti di Apple** (la richiesta dell'app sulle scansioni) non dà titoli né note: la richiesta non ha questi tipi.

Contro il banco (T13 del giro 2): sulle 34 pagine egret-large trovava più titoli di Heron (27 contro 22 su 47); sul corpus no. Sulle 34 pagine
Heron nel porto Swift valeva docling; sul corpus anche, fuori dai quattro volumi col riquadro spostato. Le glosse: sulle 34 pagine
PP-DocLayoutV3 le trovava tutte e 11; sul corpus quasi metà.
<!-- G3STR:fine -->

### Tabella T28 — Struttura sul corpus intero (livello A, 55 documenti, 23.566 pagine, PDF col testo): accordo con la lettura dell'iPad del libro (per cento; tra parentesi quadre l'intervallo al 95 % per ricampionamento dei documenti)

| configurazione | titoli | note | note agganciate | tabelle | didascalie | glosse | testatine nel flusso | titoli in più |
|---|---|---|---|---|---|---|---|---|
| Heron nell'app (Core ML, porto Swift) | 5186/9158 = 56,6 [42,7; 74,6] | 17708/27254 = 65,0 [44,6; 91,8] | 712/27254 = 2,6 [1,3; 4,7] | 80/86 = 93,0 [89,6; 100,0] | 9/12 = 75,0 [0,0; 90,0] | 0/11757 = 0,0 [0,0; 0,0] | 15225/33227 = 45,8 [33,8; 64,8] | 10860 |
| egret-large in Core ML (porto Swift) | 5135/9158 = 56,1 [42,6; 73,1] | 24520/27254 = 90,0 [83,5; 94,4] | 839/27254 = 3,1 [1,7; 5,3] | 76/86 = 88,4 [79,2; 100,0] | 8/12 = 66,7 [0,0; 80,0] | 0/11757 = 0,0 [0,0; 0,0] | 18011/33227 = 54,2 [36,5; 70,2] | 10433 |
| docling 2.150.1 + Heron | 5994/9158 = 65,5 [50,9; 84,0] | 20268/27254 = 74,4 [49,7; 92,4] | 1298/27254 = 4,8 [2,8; 7,9] | 79/86 = 91,9 [87,9; 100,0] | 9/12 = 75,0 [0,0; 90,0] | 0/11757 = 0,0 [0,0; 0,0] | 7599/33227 = 22,9 [9,8; 30,2] | 10568 |
| docling 2.150.1 + egret-large | 5900/9158 = 64,4 [50,2; 82,7] | 24354/27254 = 89,4 [83,1; 94,1] | 1378/27254 = 5,1 [2,9; 8,5] | 69/86 = 80,2 [67,0; 100,0] | 8/12 = 66,7 [0,0; 80,0] | 0/11757 = 0,0 [0,0; 0,0] | 10441/33227 = 31,4 [10,1; 43,3] | 10300 |
| struttura dei documenti di Apple | 0/9158 = 0,0 [0,0; 0,0] | 0/27254 = 0,0 [0,0; 0,0] | 0/27254 = 0,0 [0,0; 0,0] | 70/86 = 81,4 [58,5; 96,6] | 0/12 = 0,0 [0,0; 0,0] | 0/11757 = 0,0 [0,0; 0,0] | 20446/33227 = 61,5 [54,8; 73,7] | 0 |
| PP-DocLayoutV3 | 6157/9158 = 67,2 [56,7; 79,8] | 24267/27254 = 89,0 [82,8; 94,0] | 1082/27254 = 4,0 [2,4; 6,5] | 80/86 = 93,0 [89,6; 100,0] | 6/12 = 50,0 [0,0; 60,0] | 5517/11757 = 46,9 [17,5; 70,1] | 10012/33227 = 30,1 [6,3; 38,0] | 7473 |

Sottoinsieme validato (documenti con almeno 10 segnalibri, 80 % e più ritrovati fra i titoli della lettura: 9): titoli trovati Heron nell'app 93,5 %; egret-large in Core ML 91,1 %; docling 2.150.1 + Heron 92,3 %; docling 2.150.1 + egret-large 90,3 %; struttura dei documenti di Apple 0,0 %; PP-DocLayoutV3 82,4 %

**Differenze appaiate sugli stessi documenti** (punti percentuali, intervallo al 95 % per ricampionamento dei documenti):

- egret-large in Core ML (porto Swift) − Heron nell'app (Core ML, porto Swift): titoli -0,6 [-1,9; 0,5]; note 25,0 [0,1; 46,1]; note agganciate 0,5 [0,3; 0,7]; testatine nel flusso 8,4 [0,2; 18,0]
- docling 2.150.1 + Heron − Heron nell'app (Core ML, porto Swift): titoli 8,8 [0,9; 20,9]; note 9,4 [0,1; 22,2]; note agganciate 2,2 [1,1; 3,9]; testatine nel flusso -23,0 [-41,4; -15,8]
- docling 2.150.1 + egret-large − docling 2.150.1 + Heron: titoli -1,0 [-2,1; -0,2]; note 15,0 [0,1; 40,5]; note agganciate 0,3 [-0,0; 0,8]; testatine nel flusso 8,6 [-0,6; 19,9]
- docling 2.150.1 + egret-large − egret-large in Core ML (porto Swift): titoli 8,4 [0,2; 20,6]; note -0,6 [-1,3; 0,3]; note agganciate 2,0 [0,8; 3,9]; testatine nel flusso -22,8 [-42,3; -15,6]
- struttura dei documenti di Apple − Heron nell'app (Core ML, porto Swift): titoli -56,6 [-74,6; -42,7]; note -65,0 [-91,8; -44,6]; note agganciate -2,6 [-4,7; -1,3]; testatine nel flusso 15,7 [-6,9; 35,6]
- PP-DocLayoutV3 − Heron nell'app (Core ML, porto Swift): titoli 10,6 [-0,9; 23,2]; note 24,1 [0,1; 44,7]; note agganciate 1,4 [0,6; 2,6]; testatine nel flusso -15,7 [-54,4; -2,6]

**Contro la T13 del giro 2** (34 pagine con verità per blocchi, PDF col testo; titoli su 47, note su 76): Heron nell'app: titoli 22/47 = 46,8 % contro 56,6 % sul corpus, note 41/76 = 53,9 % contro 65,0 %; docling 2.150.1 + Heron: titoli 23/47 = 48,9 % contro 65,5 % sul corpus, note 41/76 = 53,9 % contro 74,4 %; docling 2.150.1 + egret-large: titoli 27/47 = 57,4 % contro 64,4 % sul corpus, note 44/76 = 57,9 % contro 89,4 %; egret-large in Core ML: titoli 27/47 = 57,4 % contro 56,1 % sul corpus, note 46/76 = 60,5 % contro 90,0 %

## 31. Giro globale — Dove si perdono le parole: la cascata della via delle scansioni, sul campione largo e sul corpus (campo)

<!-- G3CAS:inizio -->
La stessa attribuzione esatta in avanti del giro 2 (`strumenti/giro2/cascata.py`, importato; rifatta sul banco dà la T8 al centesimo: via di
Apple, pulita, perse 6,44 = lettore 2,13 + fuori dalla lettura per tipo 4,14 + 0,17), pagina per pagina sulle 293 pagine nuove, con la stima
pesata sulle pagine del corpus e l'intervallo al 95 per cento per ricampionamento delle pagine (T25).

### Tabella T25 — Cascata delle perdite della via delle scansioni (attribuzione esatta; per cento delle parole vere; [intervallo al 95 %])

| via, forma | in tutto: banco | nuove | pesata sul corpus | lettore: banco | nuove | pesata | guardia (GLM): banco | nuove | pesata | fuori dalla lettura per tipo: banco | nuove | pesata | di cui glosse fittizie: banco | nuove | pesata | sommario fittizio: nuove | pesata |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Apple, pulita | 6,44 | 4,04 | 6,05 [3,77; 8,43] | 2,13 | 2,14 | 1,68 [1,38; 2,01] | — | — | — | 4,14 | 1,86 | 4,28 [2,09; 6,58] | 4,13 | 0,85 | 3,44 [1,36; 5,71] | 1,01 | 0,84 [0,12; 1,97] |
| GLM, pulita | 5,64 | 3,26 | 5,54 [3,28; 7,94] | 0,48 | 0,33 | 0,36 [0,25; 0,47] | 0,82 | 1,00 | 0,70 [0,54; 0,89] | 4,21 | 1,89 | 4,40 [2,18; 6,77] | 4,20 | 0,88 | 3,56 [1,43; 5,89] | 1,01 | 0,84 [0,12; 1,98] |
| Apple, degradata | 5,65 | 3,55 | 5,34 [3,22; 7,68] | 2,08 | 1,76 | 1,72 [1,42; 2,06] | — | — | — | 3,44 | 1,72 | 3,51 [1,50; 5,80] | 3,43 | 0,63 | 2,60 [0,70; 4,82] | 1,09 | 0,91 [0,14; 2,02] |
| Apple, pulita, livello B ed estensione (485 pagine nuove) | 6,44 | 5,62 | 7,64 [5,89; 9,54] | 2,13 | 1,99 | 1,73 [1,52; 1,95] | — | — | — | 4,14 | 3,54 | 5,77 [4,12; 7,60] | 4,13 | 3,00 | 5,33 [3,75; 7,13] | 0,55 | 0,45 [0,07; 0,95] |
| GLM, pulita, livello B ed estensione | 5,64 | 4,92 | 7,06 [5,30; 8,96] | 0,48 | 0,41 | 0,45 [0,37; 0,53] | 0,82 | 0,89 | 0,72 [0,60; 0,85] | 4,21 | 3,54 | 5,76 [4,08; 7,61] | 4,20 | 2,99 | 5,31 [3,65; 7,13] | 0,55 | 0,45 [0,07; 0,96] |
| GLM, degradata | 4,91 | 3,15 | 5,04 [2,90; 7,37] | 0,47 | 0,39 | 0,39 [0,30; 0,49] | 0,84 | 0,94 | 0,92 [0,68; 1,19] | 3,49 | 1,75 | 3,62 [1,48; 6,01] | 3,48 | 0,66 | 2,71 [0,67; 4,95] | 1,09 | 0,92 [0,15; 2,07] |

Che cosa dice: **sul corpus il conto del giro 2 regge, e col livello B e l'estensione insieme è più grande** (via di Apple 7,64 per cento in tutto, glosse fittizie 5,33): la perdita in tutto e le glosse fittizie del banco stanno dentro gli intervalli
pesati sul corpus, e il 99 per cento delle parole perse come glosse fittizie (pesato) viene dai due codici (sulle pagine nuove 95-96 per
cento; sul banco 93). Sulle pagine nuove, stratificate a 5 per documento, le glosse fittizie pesano poco (0,85-0,88 punti): il numero da dire
in pubblico è quello pesato sul corpus. **Una perdita nuova**: righe di testo vero che la catena chiama «sommario generale» e non legge,
1,0 punto sulle pagine nuove e 0,8 pesato (sul banco quasi zero). Il lettore di Apple da solo perde 1,7 parole su cento sul corpus, GLM 0,4
più 0,7 tolte dalla guardia.
<!-- G3CAS:fine -->

## 32. Giro globale, Parte 4 — Il rumore udibile (campo, salvo dove detto)

<!-- G3RUM:inizio -->
**Che cosa si conta** (§ 25.3): ciò che VoiceOver leggerebbe ad alta voce senza che sia testo della pagina, sull'uscita che arriva
all'orecchio (la lettura finale per le vie dell'app, l'uscita intera per i modelli), per mille parole della verità, meno i segni delle stesse
classi che stanno nello strato di testo della pagina. **Che cosa si sente** (fonte: tabelle di punteggiatura di VoiceOver,
`ScreenReaderCore.framework/Versions/A/Resources/SCRCPunctuationLevel_{None,Some,All}.scrconfig`, file di sistema del 24 settembre, letti il
2026-11-19; i livelli sono cumulativi): barra rovesciata, accento circonflesso, trattino basso, cancelletto, asterisco e barra verticale si
pronunciano già al livello «Nessuno»; minore e maggiore di, parentesi graffe, più, uguale, barra, per cento, chiocciola e punto elenco da
«Alcuni», il livello predefinito (dedotto); dollaro, e commerciale, parentesi tonde e quadre, parentesi a larghezza piena, «›» e punto alto
solo a «Tutti». Quindi, a «Alcuni» (nomi italiani dedotti: non stanno nei file di sistema): un richiamo scritto `\( ^{12} \)` si sente «barra
rovesciata, accento circonflesso, parentesi graffa aperta, 12, parentesi graffa chiusa, barra rovesciata»; `$^{14}$` «accento circonflesso,
parentesi graffa aperta, 14, parentesi graffa chiusa» (il dollaro tace); un marcatore di tabella `<fcel>` «minore di fcel maggiore di»;
`**parola**` «asterisco asterisco parola asterisco asterisco»; `&amp;` «amp». La classe R3 conta anche simboli che a «Alcuni» tacciono: la
tabella ne dà a parte la quota udibile.

**Verifica a mano del contatore** (§ 25.3; 20 pagine fisse × 4 configurazioni): d'accordo in 76 configurazioni-pagina su 80; due buchi trovati
e chiusi prima di leggere i risultati del livello B (§ 10): la forma dei richiami di Xiaomi-OCR-0 `\( ^{12} \)` (prima non riconosciuta:
il rumore R5 di Xiaomi sul banco passa da 0 a 5,23 per mille parole, sulle 179 pagine del banco col testo vero) e i punti elenco «* » a inizio riga (7 asterischi in 4 pagine; il R2
delle vie dell'app sul banco passa a 1,42-1,90, T24). Il rivelatore dei cicli, provato su ripetizioni costruite, conta giusto; sulle
pagine del banco non trova cicli (le ripetizioni sono righe intere, R4).

**Il filtro dei richiami di Xiaomi-OCR-0** (laboratorio; banco, pulita): 306 sostituzioni; 291 col numero del richiamo presente nello strato
di testo come parola a sé, 14 nel codice a due colonne dove lo strato di testo attacca il richiamo al numero dell'articolo e il filtro dà la
stessa forma, 1 di forma diversa. Toglie il rumore R5 (4,87 → 0 per mille parole) senza togliere testo vero: parole perse 1,89 → 1,88 per
cento, lettere sbagliate 0,06 → 0,06, plausibili inventate 0,15 → 0,15 per mille.

**Un rilievo sulla via dell'app** (campo): la lettura delle scansioni scrive «* » a inizio riga di nota al posto del numero di nota, 40 volte
sul banco con Apple e 40 con GLM, 21 e 19 sulle pagine nuove; la verità mai. È il lettore di Apple che legge come asterisco il numero di nota
in corpo piccolo; GLM lo legge giusto, ma la via GLM lo perde dove la guardia ripiega sulle righe di Apple. Chi ascolta sente «asterisco»
dove la pagina ha il numero della nota.
**Limiti del metro, detti dopo la revisione** (§ 43): il totale «udibile a "Alcuni"» somma unità diverse (un marcatore conta 1 ma VoiceOver
ne dice tre parti, una riga di tabella conta 1, R4 conta parole, R5 conta formule): è un indice, non le parole pronunciate in più; e la
sottrazione per classe dei segni della pagina può nascondere rumore vero dove la pagina ha già segni della stessa classe. Il rumore si conta
sull'uscita grezza: un'app che interpretasse marcatori e markdown ne toglierebbe la maggior parte (R2). Non calcolati: il rumore di docling +
egret-large e delle combinazioni (T24, «—»).
<!-- G3RUM:fine -->

### Tabella T24 — Rumore udibile per mille parole vere, scansione pulita: pagine nuove (banco tra parentesi); classi del § 25.3

| configurazione | R1 notazione | di cui dollari (muti) | R2 formattazione | R3 simboli assenti | di cui udibili | R4 righe ripetute | R4 cicli | R5 richiami come formule | **udibile a «Alcuni»** |
|---|---|---|---|---|---|---|---|---|---|
| App: Apple + Heron (corretta) | 1,64 (0,09) | 1,61 (0,03) | 0,70 (1,42) | 1,09 (0,97) | 0,41 (0,51) | 0,00 (0,24) | 0,00 (0,00) | 0,00 (0,00) | 1,14 (2,22) |
| App: GLM + guardia + Heron (corretta) | 1,93 (0,32) | 1,83 (0,19) | 1,26 (1,90) | 0,58 (0,63) | 0,33 (0,39) | 0,00 (0,24) | 0,00 (0,00) | 0,00 (0,00) | 1,68 (2,67) |
| Apple, righe grezze | 1,64 (0,09) | 1,61 (0,03) | 0,80 (1,47) | 1,21 (1,03) | 0,50 (0,53) | 0,06 (2,14) | 0,00 (0,00) | 0,00 (0,00) | 1,39 (4,19) |
| GLM Q8, testo grezzo | 0,81 (0,80) | 0,49 (0,44) | 4,74 (24,66) | 0,62 (0,07) | 0,54 (0,05) | 0,06 (5,13) | 0,00 (0,00) | 2,86 (2,45) | 8,51 (32,64) |
| GLM piena precisione (sottoinsieme) | 1,07 (0,41) | 0,31 (0,31) | 5,05 (24,59) | 0,15 (0,17) | 0,08 (0,05) | 0,23 (4,89) | 0,00 (0,00) | 1,91 (2,89) | 8,04 (32,52) |
| Surya 2.5 | 0,03 (0,05) | 0,00 (0,00) | 148,55 (187,62) | 0,72 (0,15) | 0,26 (0,14) | 0,18 (1,08) | 0,00 (0,00) | 4,27 (6,45) | 153,28 (195,33) |
| Granite Docling | 5,95 (9,28) | 0,48 (0,68) | 211,00 (210,24) | 0,54 (0,15) | 0,43 (0,12) | 0,74 (4,22) | 0,44 (0,00) | 1,78 (2,14) | 219,86 (225,32) |
| Xiaomi-OCR-0 Q8 | 0,56 (1,01) | 0,00 (0,00) | 5,57 (35,63) | 0,61 (0,14) | 0,12 (0,03) | 14,76 (17,15) | 0,00 (0,00) | 3,81 (5,23) | 24,83 (59,06) |
| docling 2.150.1 | 0,97 (—) | 0,95 (—) | 19,49 (—) | 0,49 (—) | 0,19 (—) | 0,06 (—) | 0,20 (—) | 0,00 (—) | 19,96 (—) |
| docling + egret-large | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) |
| Apple, richiesta classica | 1,04 (0,12) | 1,03 (0,03) | 0,18 (0,15) | 0,76 (1,03) | 0,66 (0,82) | 0,11 (2,70) | 0,00 (0,00) | 0,00 (0,00) | 0,95 (3,76) |
| Apple, struttura dei documenti (la richiesta dell'app) | 1,64 (0,09) | 1,61 (0,03) | 0,81 (1,47) | 1,21 (1,03) | 0,50 (0,53) | 0,06 (2,14) | 0,00 (0,00) | 0,00 (0,00) | 1,41 (4,19) |
| Variante A: classica, via Apple | 1,04 (0,12) | 1,03 (0,03) | 0,15 (0,14) | 0,50 (1,03) | 0,40 (0,82) | 0,06 (0,50) | 0,00 (0,00) | 0,00 (0,00) | 0,61 (1,54) |
| Variante A: classica, via GLM | 1,43 (—) | 1,30 (—) | 0,97 (—) | 0,41 (—) | 0,35 (—) | 0,06 (—) | 0,00 (—) | 0,00 (—) | 1,52 (—) |
| Variante B: senza guardia, via GLM | 0,47 (0,26) | 0,31 (0,15) | 0,93 (1,08) | 0,62 (0,07) | 0,54 (0,05) | 0,00 (0,50) | 0,00 (0,00) | 0,00 (0,00) | 1,62 (1,73) |
| Variante D: tabelle di Heron, via Apple | 1,64 (0,09) | 1,61 (0,03) | 0,70 (1,42) | 1,09 (0,97) | 0,41 (0,51) | 0,00 (0,24) | 0,00 (0,00) | 0,00 (0,00) | 1,14 (2,22) |
| Variante D: tabelle di Heron, via GLM | 1,93 (—) | 1,83 (—) | 1,26 (—) | 0,58 (—) | 0,33 (—) | 0,00 (—) | 0,00 (—) | 0,00 (—) | 1,68 (—) |
| Comb.: GLM dell'app sulle regioni di Heron | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) |

### Tabella T24 — Rumore udibile per mille parole vere, scansione degradata: pagine nuove (banco tra parentesi); classi del § 25.3

| configurazione | R1 notazione | di cui dollari (muti) | R2 formattazione | R3 simboli assenti | di cui udibili | R4 righe ripetute | R4 cicli | R5 richiami come formule | **udibile a «Alcuni»** |
|---|---|---|---|---|---|---|---|---|---|
| App: Apple + Heron (corretta) | 1,56 (0,14) | 1,55 (0,09) | 0,79 (1,09) | 1,15 (1,42) | 0,43 (0,75) | 0,00 (0,00) | 0,00 (0,00) | 0,00 (0,00) | 1,23 (1,90) |
| App: GLM + guardia + Heron (corretta) | 1,77 (0,24) | 1,73 (0,14) | 1,10 (1,59) | 0,55 (0,92) | 0,31 (0,51) | 0,06 (0,24) | 0,00 (0,00) | 0,01 (0,02) | 1,51 (2,46) |
| Apple, righe grezze | 1,56 (0,14) | 1,55 (0,09) | 0,90 (1,18) | 1,35 (1,47) | 0,56 (0,80) | 0,16 (2,17) | 0,00 (0,00) | 0,00 (0,00) | 1,64 (4,21) |
| GLM Q8, testo grezzo | 0,30 (0,72) | 0,24 (0,34) | 1,98 (24,64) | 0,58 (0,07) | 0,52 (0,05) | 0,11 (5,13) | 0,00 (0,00) | 2,44 (2,39) | 5,11 (32,59) |
| GLM piena precisione (sottoinsieme) | 0,00 (0,72) | 0,00 (0,34) | 4,52 (24,54) | 0,11 (0,07) | 0,04 (0,05) | 0,46 (5,13) | 0,00 (0,00) | 1,91 (1,76) | 6,93 (31,85) |
| Surya 2.5 | 0,31 (0,05) | 0,00 (0,00) | 148,18 (177,09) | 0,70 (0,15) | 0,26 (0,14) | 0,66 (1,08) | 0,57 (0,00) | 4,33 (6,43) | 154,32 (184,78) |
| Granite Docling | 5,89 (6,14) | 0,38 (0,03) | 203,99 (219,04) | 1,57 (1,95) | 0,00 (0,00) | 0,11 (5,64) | 0,00 (0,00) | 0,36 (0,12) | 209,97 (230,91) |
| Xiaomi-OCR-0 Q8 | 0,19 (1,04) | 0,00 (0,00) | 5,64 (35,00) | 0,56 (0,05) | 0,31 (0,03) | 4,20 (24,38) | 0,00 (0,00) | 3,47 (3,81) | 13,81 (64,27) |
| docling 2.150.1 | 1,27 (—) | 1,21 (—) | 19,03 (—) | 0,62 (—) | 0,22 (—) | 0,12 (—) | 0,13 (—) | 0,00 (—) | 19,56 (—) |
| docling + egret-large | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) |
| Apple, richiesta classica | 1,42 (0,10) | 1,40 (0,09) | 0,37 (0,22) | 0,70 (0,56) | 0,58 (0,43) | 0,12 (2,58) | 0,00 (0,00) | 0,00 (0,00) | 1,09 (3,25) |
| Apple, struttura dei documenti (la richiesta dell'app) | 1,56 (0,14) | 1,55 (0,09) | 0,90 (1,18) | 1,35 (1,47) | 0,56 (0,80) | 0,16 (2,17) | 0,00 (0,00) | 0,00 (0,00) | 1,64 (4,21) |
| Variante A: classica, via Apple | 1,42 (0,10) | 1,40 (0,09) | 0,30 (0,22) | 0,48 (0,51) | 0,36 (0,39) | 0,06 (0,38) | 0,00 (0,00) | 0,00 (0,00) | 0,73 (1,01) |
| Variante A: classica, via GLM | 1,69 (—) | 1,64 (—) | 0,90 (—) | 0,39 (—) | 0,32 (—) | 0,06 (—) | 0,00 (—) | 0,01 (—) | 1,34 (—) |
| Variante B: senza guardia, via GLM | 0,30 (0,38) | 0,24 (0,17) | 0,81 (0,89) | 0,58 (0,07) | 0,52 (0,05) | 0,06 (0,50) | 0,00 (0,00) | 0,00 (0,00) | 1,44 (1,64) |
| Variante D: tabelle di Heron, via Apple | 1,56 (0,14) | 1,55 (0,09) | 0,79 (1,09) | 1,15 (1,42) | 0,43 (0,75) | 0,00 (0,00) | 0,00 (0,00) | 0,00 (0,00) | 1,23 (1,90) |
| Variante D: tabelle di Heron, via GLM | 1,77 (—) | 1,73 (—) | 1,10 (—) | 0,55 (—) | 0,31 (—) | 0,06 (—) | 0,00 (—) | 0,01 (—) | 1,51 (—) |
| Comb.: GLM dell'app sulle regioni di Heron | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) | — (—) |

## 33. Giro globale — Le varianti della catena e le combinazioni sul campione largo (campo)

<!-- G3VAR:inizio -->
Le varianti del giro 2, spente di serie nell'app e raggiungibili solo dall'officina, e le combinazioni del laboratorio, sulle 293 pagine
nuove nelle due forme (parole perse sulle nuove, pesate sul corpus; differenze appaiate contro la via di serie, T27):

- **Variante A, la richiesta classica di Apple** (via di Apple): parole perse 3,35 → 2,72 per cento sulla pulita (−0,63 [−1,04; −0,26];
  pesato −0,16 [−0,42; +0,13]); lettere sbagliate 0,17 → 0,05 (−0,12 [−0,21; −0,05]; pesato −0,06); richiami in apice letti 14 → 22 per cento;
  inventate 5,0 → 3,0 per mille; rumore udibile 1,14 → 0,61 per mille. Sulle vere la richiesta classica è il secondo lettore dopo Surya
  (1,50 per cento di parole perse, contro 4,75 della richiesta dell'app). Sulla degradata lo stesso senso.
- **Variante B, GLM senza la guardia stretta**: invenzioni ÷4 (3,80 → 0,96 per mille, −2,84 [−4,09; −1,83]; pesato −1,92 [−2,65; −1,31]),
  cifre sbagliate 0,15 → 0,02, richiami letti 66 → 76 per cento; parole perse uguali sulle nuove (+0,04 [−1,18; +1,08]) e un po' di più pesate
  sul corpus (+1,57 [−0,17; +3,74]: non distinguibile da zero; una pagina del codice pesa il 21 per cento della stima pesata della variante,
  6,83, che senza di essa scende a 5,57 contro 5,26 della via di serie); sulle **vere** la differenza grande: 19,84 → 2,80 per cento, perché la guardia
  rimette le righe di Apple dove Apple sbaglia (§ 34).
- **Variante D, le tabelle di Heron**: sulle pagine nuove identica alla via di serie (le pagine nuove hanno 3 tabelle vere): non
  verificabile qui.
- **Combinazione GLM dell'app sulle regioni di Heron dell'app**: stesse parole del testo grezzo di GLM (1,94 per cento sulla pulita, 1,62
  sulla degradata), ordinate e tipate da Heron; contro la via GLM dell'app −0,99 [−2,40; +0,23] sulla pulita e −1,19 [−2,52; −0,10] sulla
  degradata, pesato sul corpus −2,03 [−4,97; +0,91] e −2,63 [−5,01; −0,52]: la catena perde parole che il montaggio sulle regioni non perde.
- **Combinazione Xiaomi su egret-large**: stesse parole di Xiaomi (1,54 per cento), con le regioni e l'ordine di egret.
<!-- G3VAR:fine -->

### Tabella T30 — Rendimento per situazione di pagina sul livello B intero (banco + pagine nuove), testo (pulita_300): il migliore, lo scarto dal secondo e le due vie dell'app (parole perse %; lettere sbagliate %; caselle con meno di 20 pagine indicative)

| situazione | pagine | parole perse: migliore (valore) | secondo | App GLM | App Apple | lettere sbagliate: migliore (valore) | secondo | App GLM | App Apple |
|---|---|---|---|---|---|---|---|---|---|
| corsivi | 256 | Surya 2.5 (0,42) | Xiaomi Q8 (1,54, +1,12) | 4,78 | 5,19 | Surya 2.5 (0,04) | Xiaomi Q8 (0,04, +0,00) | 0,11 | 0,21 |
| testatine_e_pie | 183 | Surya 2.5 (0,55) | Xiaomi Q8 (1,70, +1,15) | 4,83 | 5,25 | Surya 2.5 (0,04) | Xiaomi Q8 (0,05, +0,00) | 0,11 | 0,23 |
| titoli | 175 | Surya 2.5 (0,46) | Xiaomi Q8 (1,23, +0,77) | 5,78 | 6,15 | Surya 2.5 (0,04) | Xiaomi Q8 (0,04, +0,00) | 0,12 | 0,19 |
| note_presenti | 160 | Surya 2.5 (0,42) | Xiaomi Q8 (1,48, +1,07) | 3,21 | 3,78 | Surya 2.5 (0,04) | Xiaomi Q8 (0,04, +0,00) | 0,11 | 0,24 |
| margini_stretti | 129 | Surya 2.5 (0,48) | Xiaomi Q8 (1,80, +1,32) | 6,28 | 6,85 | Surya 2.5 (0,05) | Xiaomi Q8 (0,05, +0,00) | 0,14 | 0,31 |
| richiami_in_apice | 131 | Surya 2.5 (0,50) | Xiaomi Q8 (1,55, +1,05) | 4,63 | 5,32 | Surya 2.5 (0,04) | Xiaomi Q8 (0,05, +0,01) | 0,15 | 0,31 |
| pagina_densa | 99 | Surya 2.5 (0,56) | Xiaomi Q8 (1,51, +0,95) | 6,66 | 7,14 | Surya 2.5 (0,05) | Xiaomi Q8 (0,06, +0,00) | 0,15 | 0,29 |
| titoli_piu_livelli | 65 | Surya 2.5 (0,49) | Xiaomi Q8 (1,65, +1,16) | 8,14 | 8,48 | Surya 2.5 (0,06) | Xiaomi Q8 (0,07, +0,00) | 0,17 | 0,25 |
| glosse_a_margine | 59 | Surya 2.5 (0,54) | Xiaomi Q8 (1,77, +1,22) | 2,42 | 2,98 | Xiaomi Q8 (0,03) | Surya 2.5 (0,03, +0,00) | 0,14 | 0,26 |
| testatina_maiuscoletto | 46 | Surya 2.5 (0,51) | docling (1,37, +0,86) | 10,77 | 10,83 | Xiaomi Q8 (0,04) | Surya 2.5 (0,05, +0,01) | 0,10 | 0,11 |
| note_dense | 46 | Surya 2.5 (0,48) | Xiaomi Q8 (1,38, +0,91) | 3,30 | 4,08 | Surya 2.5 (0,02) | Xiaomi Q8 (0,03, +0,01) | 0,16 | 0,42 |
| maiuscoletto | 42 | Surya 2.5 (0,40) | docling+egret-L (1,08, +0,68) | 9,85 | 10,02 | Xiaomi Q8 (0,04) | Surya 2.5 (0,05, +0,01) | 0,12 | 0,12 |
| codici | 36 | Surya 2.5 (0,73) | docling+egret-L (1,75, +1,02) | 15,14 | 15,10 | Xiaomi Q8 (0,09) | docling+egret-L (0,11, +0,02) | 0,15 | 0,17 |
| elenchi | 31 | Surya 2.5 (0,52) | Xiaomi Q8 (1,61, +1,10) | 7,40 | 7,52 | Xiaomi Q8 (0,08) | Surya 2.5 (0,09, +0,01) | 0,12 | 0,13 |
| due_colonne | 31 | Surya 2.5 (0,65) | docling+egret-L (1,77, +1,12) | 17,19 | 17,24 | Xiaomi Q8 (0,08) | Surya 2.5 (0,11, +0,03) | 0,17 | 0,18 |
| due_colonne_dense | 28 | Surya 2.5 (0,68) | Xiaomi Q8 (1,77, +1,09) | 18,25 | 18,27 | Xiaomi Q8 (0,09) | docling+egret-L (0,11, +0,02) | 0,17 | 0,18 |
| sommari_e_indici (indicativa) | 18 | Surya 2.5 (0,99) | docling+egret-L (1,36, +0,36) | 11,41 | 11,50 | Surya 2.5 (0,01) | Xiaomi Q8 (0,03, +0,02) | 0,07 | 0,10 |
| tabelle (indicativa) | 14 | Surya 2.5 (0,25) | docling+egret-L (1,36, +1,12) | 24,21 | 24,52 | Surya 2.5 (0,01) | GLM Q8 grezzo (0,02, +0,01) | 0,04 | 0,07 |
| figure_e_didascalie (indicativa) | 7 | Surya 2.5 (0,11) | docling+egret-L (2,41, +2,29) | 4,31 | 4,67 | Surya 2.5 (0,02) | Xiaomi Q8 (0,04, +0,02) | 0,27 | 0,57 |

Lettori: Surya 2.5, Xiaomi Q8, GLM Q8 grezzo, docling, docling+egret-L, Apple, righe, Apple classica, Granite, App GLM, App Apple. Classifica generale (pagine non rade): perse Surya 2.5, Xiaomi Q8, docling+egret-L, GLM Q8 grezzo, docling, Apple classica, Apple, righe, Granite, App GLM, App Apple; lettere Surya 2.5, Xiaomi Q8, docling+egret-L, GLM Q8 grezzo, docling, App GLM, App Apple, Apple classica, Apple, righe, Granite. Primi per situazione (situazioni con almeno 20 pagine, 16): perse Surya 2.5 16; lettere Surya 2.5 9; lettere Xiaomi Q8 7

### Tabella T31 — Incroci sul livello B intero: dove un lettore cambia posto di almeno tre rispetto alla classifica generale (pulita_300; situazioni con almeno 20 pagine)

| situazione | criterio | lettore | posto in generale | posto nella situazione | pagine |
|---|---|---|---|---|---|
| glosse_a_margine | perse | GLM Q8 grezzo | 4 | 10 | 59 |
| glosse_a_margine | perse | Granite | 8 | 3 | 59 |
| note_dense | perse | docling+egret-L | 3 | 8 | 46 |
| elenchi | perse | Granite | 8 | 3 | 31 |
| note_presenti | perse | Granite | 8 | 4 | 160 |
| glosse_a_margine | perse | App GLM | 9 | 5 | 59 |
| glosse_a_margine | perse | App Apple | 10 | 6 | 59 |
| glosse_a_margine | perse | docling+egret-L | 3 | 7 | 59 |
| note_dense | perse | Granite | 8 | 4 | 46 |
| maiuscoletto | perse | Granite | 8 | 4 | 42 |
| elenchi | perse | docling+egret-L | 3 | 7 | 31 |
| due_colonne_dense | perse | Granite | 8 | 4 | 28 |
| glosse_a_margine | perse | docling | 5 | 8 | 59 |
| testatina_maiuscoletto | perse | docling | 5 | 2 | 46 |
| note_dense | perse | App GLM | 9 | 6 | 46 |
| note_dense | perse | Apple, righe | 7 | 10 | 46 |
| elenchi | perse | docling | 5 | 8 | 31 |

Incroci nelle situazioni indicative (meno di 20 pagine): 7, non riportati.

## 34. Giro globale — Le scansioni vere, e la correzione delle pagine ruotate vista sulle vere (campo)

<!-- G3VER:inizio -->
Livello C: 75 pagine pubbliche (32 ruotate), verità su 14 (§ 27), stesse funzioni del giro 2 per il testo e per le crocette
(`globale/strumenti/vere_g.py`). **Prima e dopo la correzione della Parte 1** (stesse pagine, stessa verità; parole perse sulle 14 pagine):

| configurazione | prima | dopo | domande ritrovate (su 35) prima → dopo | coppie numero-risposta delle griglie (su 85) prima → dopo |
|---|---|---|---|---|
| righe del lettore di Apple (nella via dell'app) | 12,03 % | 4,75 % | 28 → 34 | 32 → 5 |
| testo di GLM Q8 (nella via dell'app) | 12,34 % | 2,80 % | 29 → 35 | 63 → 85 |
| via di Apple dell'app (lettura finale) | 27,25 % | 20,20 % | 25 → 31 | 32 → 5 |
| via GLM dell'app (lettura finale) | 27,02 % | 19,84 % | 25 → 31 | 32 → 7 |
| variante B, GLM senza la guardia stretta (dopo) | — | 2,80 % | 35 | 85 |
| variante A, richiesta classica, via di Apple (dopo) | — | 16,98 % | 31 | 57 |
| Surya 2.5 | — | 0,00 % | 35 | 85 |
| Xiaomi-OCR-0 Q8 | — | 1,95 % | 35 | 85 |
| GLM a piena precisione | — | 2,07 % | 35 | 85 |
| Apple, richiesta classica (sull'immagine dell'app) | — | 1,50 % | 34 | 2 |
| Apple, struttura dei documenti (la richiesta dell'app) | — | 4,75 % | 34 | 5 |
| docling 2.150.1 | — | 4,30 % | 35 | 55 |
| docling + egret-large | — | 3,99 % | 35 | 55 |
| Granite Docling | — | 13,44 % | 35 | 40 |

**La correzione restituisce la pagina intera ai lettori** (la perdita di GLM scende da 12,3 a 2,8 parole su cento, quella delle righe di
Apple da 12,0 a 4,8). **Nella lettura dell'app restano due perdite della catena**, non del lettore: una pagina intera di 541 parole chiamata
«sommario generale» e non letta (529 parole nel nodo; succede anche con la variante A, non con la B, che la legge con 7 parole perse); e la
guardia stretta di GLM, che dove scarta il testo di GLM rimette le righe di Apple, così che sulle due pagine dove il lettore di Apple sbaglia
(75 parole perse su 96, 45 su 86) la via GLM sbaglia uguale, mentre GLM da solo ne perde 0 e 4. Senza la guardia stretta (variante B, spenta
di serie) la via GLM dell'app legge le pagine vere come GLM da solo (2,80 per cento). Le griglie delle risposte su fondo grigio, invece,
peggiorano con le righe di Apple dopo la correzione (coppie numero-risposta ricomposte da 32 a 5, e 5-7 nella lettura dell'app): sulla pagina
intera l'ordine delle righe di Apple non tiene insieme numero e risposta (dedotto); GLM e Surya le ricompongono tutte, 85 su 85.
<!-- G3VER:fine -->

**Sulle pagine ruotate costruite** (livello B, 72 pagine: 24 a 90, 180 e 270 gradi; parole perse, via di Apple dell'app): a 90 e a 270 gradi
da 26,18 a 1,82 per cento, a 180 gradi 1,82 prima e dopo (la tela aveva già la misura giusta), contro 1,75 delle stesse pagine diritte; le
righe del lettore di Apple da 26,92 a 3,14, diritte 3,08. Con GLM: via GLM dell'app a 90 e 270 gradi da 25,91 a 1,47 per cento (diritte 1,39), GLM grezzo da 26,29 a 1,94 (diritte 1,93). Dopo la
correzione una pagina ruotata si legge come diritta. I lettori del banco, che leggono il PDF con la loro resa, sulle stesse pagine
ruotate perdono: Surya 0,18 per cento, Xiaomi 1,80, Granite 2,38, Apple classica 2,71; ma Xiaomi ripete più righe (39 parole ripetute
ogni mille contro 15 sulle pagine diritte).

## 35. Giro globale, Parte 5 — Il campione contro il corpus (campo)

<!-- G3CC:inizio -->
Tre confronti, sulla scansione pulita (la degradata dà lo stesso quadro: classifiche lettere 0,94, parole perse 0,89, rumore udibile 0,86; tabelle T26-T27 della degradata): **classifiche** (stessi lettori ordinati sul banco e sulle pagine
nuove; tau-b di Kendall con l'intervallo per ricampionamento delle pagine nuove, T26), **confronti appaiati** dei giri 1 e 2 rifatti sulle
pagine nuove e pesati sul corpus (T27), **struttura** sulle 34 pagine con verità per blocchi contro il corpus intero (§ 30, T28).

**Le classifiche reggono** per le parole e le lettere (9 lettori: lettere 0,89 [0,83; 0,94], cifre 1,00, parole perse 0,78 [0,50; 0,89],
inventate 1,00) e per il rumore udibile in tutto (0,79 [0,79; 0,93]); **cambiano** per tre classi del rumore, che dipendono da che cosa c'è
sulle pagine: notazione (0,19: sulle pagine nuove c'è il «§» che il lettore di Apple scrive «$»), simboli assenti (0,44) e righe ripetute
(0,56).

**Gli scarti**: reggono quelli fra i due lettori grandi e fra le due vie dell'app (via di Apple meno via GLM, +0,42 punti sul banco, +0,42
[+0,31; +0,53] sulle nuove, +0,23 [+0,13; +0,32] pesato); GLM compresso pari a GLM a piena precisione (−0,02 sul banco, +0,02 [−0,02; +0,09]
sulle nuove, +0,02 [−0,01; +0,05] pesato); Xiaomi meno GLM grezzo (−0,35; −0,40 [−1,06; −0,01]). **Cambiano di misura**, non di senso, gli
scarti fra la catena dell'app e un lettore da solo: Surya meno la via GLM dell'app −4,71 sul banco, −2,70 [−4,05; −1,57] sulle nuove, ma
−4,94 [−7,28; −2,51] pesato sul corpus (il banco ha ragione); GLM sulle regioni di Heron meno la via GLM dell'app −3,78, −0,99 [−2,40; +0,23]
sulle nuove, −2,03 [−4,97; +0,91] pesato (stesso senso, sul corpus non distinguibile da zero); le righe di Apple contro GLM grezzo, +1,90
sul banco, +0,97 [+0,22; +1,57] sulle nuove, −0,07 [−2,64; +1,32] pesato, ma la stima pesata la decide una pagina del codice dove GLM
salta parte della colonna destra (38 per cento del numeratore): senza quella pagina +1,07, GLM resta meglio delle righe di Apple, come sul
banco; Xiaomi contro Surya, +0,58 sul banco, +1,73 [+1,49; +1,95] pesato (Surya meglio più di quanto diceva il banco). La lettura che ne
traggo (dedotta, non una regola): **dove lo scarto viene dalla catena dell'app, il banco e il corpus si somigliano perché pesano entrambi i
codici, e le pagine nuove, a 5 per documento, li pesano poco**; fra lettori il senso regge e i numeri cambiano, anche di molto (Apple
contro GLM, Xiaomi contro Surya). Sulla degradata GLM sulle regioni di Heron batte la via GLM dell'app
anche pesato sul corpus (−2,63 [−5,01; −0,52]; banco −3,15).

**La struttura** (§ 30): sui 51 documenti senza riquadro spostato il corpus dà ragione al banco per i titoli (Heron nel porto Swift come
docling); sui 4 col riquadro spostato il modulo condiviso perde i titoli (−76 punti), un difetto che il banco aveva ma non poteva far vedere
nei totali: le sue pagine col riquadro spostato sono 4, tutte di v26 (3 fra le 34 con verità per blocchi; campo), il corpus ne ha 3.035. Egret-large: sul banco più titoli di Heron (27 contro 22 su
47), sul corpus no (−0,6 [−1,9; +0,5]); più note in tutti e due. Questo confronto non è appaiato: cambiano insieme la verità (per blocchi sulle 34 pagine,
la lettura dell'iPad sul corpus) e le pagine; i due cambi restano confusi (rilievo della revisione).
<!-- G3CC:fine -->

### 35.1 L'estensione del livello B, separata e insieme al campione (campo)

<!-- G3EST:inizio -->
Fatta tutta: 8 blocchi di 24, 192 pagine, ciascuna con le vie del fulcro nelle due forme (GLM nell'app, Xiaomi-OCR-0 Q8, Surya, la lettura di
Apple con le due richieste, la via dell'app corretta con Apple): 96 corse, tutte con uscita 0, dalle 03:50 alle 06:33. Gli altri modelli
(Granite, varianti) e dots.ocr sulle vere non sono partiti: oltre i limiti d'avvio dichiarati. **Separata** (strato 2 quasi in proporzione
alle pagine dei documenti, quindi quasi un campione a peso di pagina del corpus; pulita, parole perse, metro per pagina): Surya 0,38 per
cento, Xiaomi 2,23, Apple classica 3,01, righe di Apple 3,28, GLM grezzo 3,29, via GLM dell'app 6,59, via di Apple 6,99; la stima pesata è
quasi uguale (0,40, 2,10, 2,96, 3,21, 3,09, 6,80, 7,18), come ci si aspetta da un campione proporzionale. **Insieme al livello B** (293 + 192
pagine nuove, pesi ricalcolati; nessuna pagina pesa più di un quinto): Surya 0,40 [0,31; 0,51], Xiaomi 2,10 [1,96; 2,23], Apple classica
2,93, GLM grezzo 3,03 [2,37; 3,85], righe di Apple 3,24 [3,03; 3,45], via GLM dell'app 6,78 [5,04; 8,69], via di Apple 7,13 [5,40; 9,02].
**La cascata insieme** (attribuzione esatta, pesata): via di Apple 7,64 per cento [5,89; 9,54], il lettore 1,73 [1,52; 1,95], fuori dalla
lettura per tipo 5,77, di cui glosse fittizie 5,33 [3,75; 7,13] e sommario fittizio 0,45; via GLM 7,06 [5,30; 8,96], il lettore 0,45, la
guardia 0,72, glosse fittizie 5,31; sulla degradata 6,93 e 6,65. **Confronti appaiati insieme, pesati**: Surya meno la via GLM dell'app
−6,38 [−8,27; −4,64]; righe di Apple meno GLM grezzo +0,21 [−0,61; +0,86] (sul corpus non si distinguono: lo scarto del banco, +1,90, non
regge); Xiaomi meno GLM grezzo −0,94 [−1,71; −0,29] (Xiaomi meglio anche sul corpus); Xiaomi meno Surya +1,69 [+1,56; +1,81]; via di Apple
meno via GLM +0,35 [+0,19; +0,64]; Apple classica meno la richiesta dell'app −0,28 [−0,40; −0,16]. Classifiche banco contro nuove (B ed
estensione): lettere 0,90, parole perse 1,00, rumore udibile 0,93. Per situazione (livello B intero con l'estensione, T30-BE nel laboratorio; 7 lettori, perché docling, egret e Granite non sono girati sull'estensione):
18 situazioni con almeno 20 pagine misurate (tabelle 25, sommari e indici 24; figure e didascalie 16, ancora indicativa), Surya primo per
parole perse in 18 su 18, per lettere in 10, Xiaomi in 8. **Che cosa cambia rispetto al livello B da solo**: le vie dell'app sul corpus
perdono di più (6,8-7,1 contro 5,3-5,5, metro per pagina), e le glosse fittizie valgono di più (5,3 contro 3,4 punti), perché l'estensione dà
ai due codici 44 pagine in più (41 nello strato proporzionale, 3 nello strato delle situazioni scarse); GLM grezzo resta a 3,0 (non a 2,05, il valore del livello B senza la pagina più pesante); il resto dello
ordine non cambia.
<!-- G3EST:fine -->

### Tabella T26 — Classifiche: banco contro pagine nuove, scansione pulita (tau-b di Kendall; intervallo per ricampionamento delle pagine nuove)

| misura | lettori | tau-b | intervallo | pagine comuni |
|---|---|---|---|---|
| lettere_pct | 9 | 0,89 | [0,83; 0,94] | 293 |
| cifre_pct | 9 | 1,00 | [0,65; 1,00] | 293 |
| perse_pct | 9 | 0,78 | [0,50; 0,89] | 293 |
| plausibili_permille | 9 | 1,00 | [0,78; 1,00] | 293 |
| inventate_permille | 9 | 1,00 | [0,78; 1,00] | 293 |
| R1_notazione | 8 | 0,19 | [0,11; 0,70] | 293 |
| R2_formattazione | 8 | 1,00 | [0,86; 1,00] | 293 |
| R3_simboli_assenti | 8 | 0,44 | [-0,15; 0,87] | 293 |
| R4_ripetizioni | 8 | 0,56 | [0,23; 0,63] | 293 |
| R4_cicli | 8 | — | — | 293 |
| R5_richiami_formula | 8 | 1,00 | [1,00; 1,00] | 293 |
| R1_dollari_muti | 8 | 0,24 | [0,16; 0,48] | 293 |
| R3_udibili_alcuni | 8 | 0,43 | [0,25; 0,98] | 293 |
| udibile_alcuni | 8 | 0,79 | [0,79; 0,93] | 293 |

### Tabella T26 — Classifiche: banco contro pagine nuove, scansione degradata (tau-b di Kendall; intervallo per ricampionamento delle pagine nuove)

| misura | lettori | tau-b | intervallo | pagine comuni |
|---|---|---|---|---|
| lettere_pct | 9 | 0,94 | [0,89; 0,94] | 293 |
| cifre_pct | 9 | 0,78 | [0,67; 0,94] | 293 |
| perse_pct | 9 | 0,89 | [0,67; 1,00] | 293 |
| plausibili_permille | 9 | 0,91 | [0,70; 0,99] | 293 |
| inventate_permille | 9 | 0,89 | [0,61; 1,00] | 293 |
| R1_notazione | 8 | 0,19 | [-0,04; 0,41] | 293 |
| R2_formattazione | 8 | 1,00 | [0,64; 1,00] | 293 |
| R3_simboli_assenti | 8 | 0,69 | [0,14; 1,00] | 293 |
| R4_ripetizioni | 8 | 0,33 | [-0,04; 0,68] | 293 |
| R4_cicli | 8 | — | — | 293 |
| R5_richiami_formula | 8 | 1,00 | [0,94; 1,00] | 293 |
| R1_dollari_muti | 8 | 0,56 | [0,33; 0,64] | 293 |
| R3_udibili_alcuni | 8 | 0,43 | [0,07; 0,91] | 293 |
| udibile_alcuni | 8 | 0,86 | [0,79; 0,93] | 293 |

### Tabella T27 — I confronti appaiati dei giri 1 e 2 rifatti sulle pagine nuove, scansione pulita (differenza A − B in punti; intervallo al 95 %)

| A − B | misura | banco | nuove [intervallo] | esito |
|---|---|---|---|---|
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,01 | -0,06 [-0,15; 0,00] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,09 | -0,24 [-0,51; -0,03] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | perse_pct | -3,80 | -0,90 [-3,79; 1,92] | stesso segno, valore fuori dall'intervallo |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | plausibili_permille | -1,61 | -1,68 [-3,59; -0,48] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | inventate_permille | -3,06 | -2,45 [-5,18; -0,81] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | lettere_pct | 0,01 | 0,01 [0,00; 0,03] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | cifre_pct | 0,00 | -0,12 [-0,39; 0,00] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | perse_pct | -0,02 | 0,02 [-0,02; 0,09] | cambia segno |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | plausibili_permille | -0,19 | -0,04 [-0,12; 0,00] | stesso segno, valore fuori dall'intervallo |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | inventate_permille | -0,19 | -0,11 [-0,30; 0,00] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | lettere_pct | -0,10 | -0,13 [-0,22; -0,06] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | cifre_pct | -0,15 | -0,04 [-0,19; 0,11] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | perse_pct | -3,07 | -1,89 [-3,48; -0,22] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | plausibili_permille | -0,94 | -1,71 [-3,06; -0,64] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | inventate_permille | -1,74 | -2,06 [-3,79; -0,70] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,05 | -0,07 [-0,11; -0,04] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | cifre_pct | 0,09 | 0,09 [-0,04; 0,24] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | perse_pct | -4,71 | -2,70 [-4,05; -1,57] | stesso segno, valore fuori dall'intervallo |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | plausibili_permille | -0,96 | -1,38 [-2,26; -0,66] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | inventate_permille | -1,85 | -1,74 [-2,92; -0,76] | regge |
| Apple, righe grezze − GLM Q8, testo grezzo | lettere_pct | 0,30 | 0,28 [0,21; 0,36] | regge |
| Apple, righe grezze − GLM Q8, testo grezzo | cifre_pct | 0,73 | 0,49 [0,34; 0,66] | stesso segno, valore fuori dall'intervallo |
| Apple, righe grezze − GLM Q8, testo grezzo | perse_pct | 1,90 | 0,97 [0,22; 1,57] | stesso segno, valore fuori dall'intervallo |
| Apple, righe grezze − GLM Q8, testo grezzo | plausibili_permille | 2,34 | 2,89 [1,74; 4,32] | regge |
| Apple, righe grezze − GLM Q8, testo grezzo | inventate_permille | 4,98 | 4,26 [2,75; 6,13] | regge |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | lettere_pct | 0,09 | 0,09 [0,04; 0,14] | regge |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | cifre_pct | 0,42 | 0,30 [0,20; 0,41] | stesso segno, valore fuori dall'intervallo |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | perse_pct | 0,42 | 0,42 [0,31; 0,53] | regge |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | plausibili_permille | 0,72 | 0,84 [0,46; 1,29] | regge |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | inventate_permille | 1,16 | 1,18 [0,67; 1,81] | regge |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | lettere_pct | -0,01 | 0,01 [0,00; 0,02] | cambia segno |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | cifre_pct | -0,14 | -0,10 [-0,22; -0,01] | regge |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | perse_pct | 0,58 | 1,31 [1,10; 1,50] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | plausibili_permille | -0,84 | -0,99 [-1,34; -0,68] | regge |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | inventate_permille | -1,47 | -1,38 [-1,79; -1,01] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | lettere_pct | -0,04 | -0,02 [-0,04; 0,01] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | cifre_pct | 0,05 | 0,32 [0,06; 0,66] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | perse_pct | -0,33 | -1,17 [-3,50; 0,02] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | plausibili_permille | -0,19 | -0,27 [-0,58; -0,04] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | inventate_permille | -0,26 | -0,38 [-0,82; -0,04] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | lettere_pct | -0,03 | -0,03 [-0,04; -0,02] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | cifre_pct | 0,05 | 0,09 [0,02; 0,18] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | perse_pct | -0,35 | -0,40 [-1,06; -0,01] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | plausibili_permille | -0,38 | -0,35 [-0,52; -0,21] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | inventate_permille | -0,44 | -0,39 [-0,58; -0,23] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,02 | -0,03 [-0,06; -0,01] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,09 | -0,10 [-0,18; -0,01] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | perse_pct | -3,78 | -0,99 [-2,40; 0,23] | stesso segno, valore fuori dall'intervallo |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | plausibili_permille | -1,42 | -2,02 [-3,00; -1,23] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | inventate_permille | -2,87 | -2,73 [-3,99; -1,71] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | lettere_pct | -0,11 | -0,12 [-0,21; -0,05] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | cifre_pct | -0,28 | -0,05 [-0,21; 0,10] | stesso segno, valore fuori dall'intervallo |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | perse_pct | -0,74 | -0,63 [-1,04; -0,26] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | plausibili_permille | -0,96 | -1,67 [-3,01; -0,61] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | inventate_permille | -1,47 | -1,98 [-3,67; -0,66] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,03 | -0,03 [-0,06; -0,01] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,08 | -0,13 [-0,21; -0,07] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | perse_pct | 0,14 | 0,04 [-1,18; 1,08] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | plausibili_permille | -1,68 | -2,06 [-3,05; -1,27] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | inventate_permille | -3,13 | -2,84 [-4,09; -1,83] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,02 | -0,03 [-0,06; -0,00] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,08 | -0,01 [-0,09; 0,07] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | perse_pct | -0,59 | -0,42 [-0,74; -0,10] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | plausibili_permille | -0,55 | -1,05 [-1,96; -0,30] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | inventate_permille | -0,79 | -1,18 [-2,32; -0,26] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | lettere_pct | -0,11 | -0,09 [-0,14; -0,04] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | cifre_pct | -0,33 | -0,08 [-0,24; 0,08] | stesso segno, valore fuori dall'intervallo |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | perse_pct | -0,58 | -0,52 [-0,76; -0,30] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | plausibili_permille | -1,33 | -1,33 [-2,25; -0,58] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | inventate_permille | -2,50 | -1,74 [-2,95; -0,73] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | lettere_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | cifre_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | perse_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | plausibili_permille | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | inventate_permille | 0,00 | 0,00 [0,00; 0,00] | regge |

### Tabella T27 — I confronti appaiati dei giri 1 e 2 rifatti sulle pagine nuove, scansione degradata (differenza A − B in punti; intervallo al 95 %)

| A − B | misura | banco | nuove [intervallo] | esito |
|---|---|---|---|---|
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,05 | -0,06 [-0,11; -0,02] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,15 | -0,32 [-0,54; -0,13] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | perse_pct | -3,04 | -1,64 [-4,00; 0,25] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | plausibili_permille | -1,33 | -2,18 [-3,66; -0,99] | regge |
| GLM piena precisione (sottoinsieme) − App: GLM + guardia + Heron (corretta) | inventate_permille | -2,55 | -2,87 [-4,68; -1,45] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | lettere_pct | 0,00 | 0,00 [-0,01; 0,02] | cambia segno |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | cifre_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | perse_pct | 0,10 | 0,03 [-0,04; 0,14] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | plausibili_permille | -0,02 | -0,11 [-0,38; 0,00] | regge |
| GLM piena precisione (sottoinsieme) − GLM Q8, testo grezzo | inventate_permille | 0,00 | -0,15 [-0,44; 0,00] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | lettere_pct | -0,10 | -0,03 [-0,07; -0,00] | stesso segno, valore fuori dall'intervallo |
| docling 2.150.1 − App: Apple + Heron (corretta) | cifre_pct | 0,25 | -0,04 [-0,20; 0,13] | cambia segno |
| docling 2.150.1 − App: Apple + Heron (corretta) | perse_pct | -3,23 | -1,69 [-3,01; -0,62] | stesso segno, valore fuori dall'intervallo |
| docling 2.150.1 − App: Apple + Heron (corretta) | plausibili_permille | -0,65 | -0,18 [-0,73; 0,36] | regge |
| docling 2.150.1 − App: Apple + Heron (corretta) | inventate_permille | -0,99 | -0,23 [-0,99; 0,52] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,09 | -0,07 [-0,08; -0,05] | stesso segno, valore fuori dall'intervallo |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | cifre_pct | 0,09 | 0,01 [-0,15; 0,18] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | perse_pct | -3,99 | -2,63 [-3,97; -1,55] | stesso segno, valore fuori dall'intervallo |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | plausibili_permille | -0,94 | -0,56 [-1,06; -0,04] | regge |
| Surya 2.5 − App: GLM + guardia + Heron (corretta) | inventate_permille | -1,74 | -0,52 [-1,34; 0,41] | stesso segno, valore fuori dall'intervallo |
| Apple, righe grezze − GLM Q8, testo grezzo | lettere_pct | 0,31 | 0,20 [0,16; 0,25] | stesso segno, valore fuori dall'intervallo |
| Apple, righe grezze − GLM Q8, testo grezzo | cifre_pct | 0,59 | 0,51 [0,34; 0,68] | regge |
| Apple, righe grezze − GLM Q8, testo grezzo | perse_pct | 1,86 | 1,11 [0,82; 1,40] | stesso segno, valore fuori dall'intervallo |
| Apple, righe grezze − GLM Q8, testo grezzo | plausibili_permille | 2,12 | 1,74 [1,12; 2,39] | regge |
| Apple, righe grezze − GLM Q8, testo grezzo | inventate_permille | 4,00 | 2,68 [1,90; 3,51] | stesso segno, valore fuori dall'intervallo |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | lettere_pct | 0,08 | 0,03 [0,01; 0,06] | stesso segno, valore fuori dall'intervallo |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | cifre_pct | 0,32 | 0,22 [0,11; 0,34] | regge |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | perse_pct | 0,37 | 0,26 [0,19; 0,33] | stesso segno, valore fuori dall'intervallo |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | plausibili_permille | 0,65 | 0,41 [0,23; 0,61] | stesso segno, valore fuori dall'intervallo |
| App: Apple + Heron (corretta) − App: GLM + guardia + Heron (corretta) | inventate_permille | 0,91 | 0,64 [0,40; 0,90] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | lettere_pct | -0,01 | 0,01 [0,00; 0,02] | cambia segno |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | cifre_pct | -0,15 | -0,13 [-0,25; -0,04] | regge |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | perse_pct | 0,65 | 1,39 [1,23; 1,56] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | plausibili_permille | -0,79 | -0,94 [-1,29; -0,63] | regge |
| Xiaomi-OCR-0 Q8 − Surya 2.5 | inventate_permille | -1,16 | -1,58 [-2,36; -1,01] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | lettere_pct | -0,04 | -0,02 [-0,05; -0,00] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | cifre_pct | 0,09 | 0,29 [0,04; 0,64] | regge |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | perse_pct | -0,29 | -0,06 [-0,21; 0,05] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | plausibili_permille | -0,39 | 0,00 [-0,20; 0,22] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − GLM piena precisione (sottoinsieme) | inventate_permille | -0,36 | 0,04 [-0,18; 0,28] | cambia segno |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | lettere_pct | -0,04 | -0,04 [-0,05; -0,03] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | cifre_pct | 0,09 | 0,09 [-0,01; 0,19] | regge |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | perse_pct | -0,19 | -0,06 [-0,12; 0,01] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | plausibili_permille | -0,41 | -0,25 [-0,40; -0,12] | stesso segno, valore fuori dall'intervallo |
| Xiaomi-OCR-0 Q8 − GLM Q8, testo grezzo | inventate_permille | -0,36 | -0,24 [-0,40; -0,10] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,05 | -0,02 [-0,03; -0,01] | stesso segno, valore fuori dall'intervallo |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,15 | -0,21 [-0,31; -0,13] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | perse_pct | -3,15 | -1,19 [-2,52; -0,10] | stesso segno, valore fuori dall'intervallo |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | plausibili_permille | -1,32 | -1,25 [-1,78; -0,72] | regge |
| Comb.: GLM dell'app sulle regioni di Heron − App: GLM + guardia + Heron (corretta) | inventate_permille | -2,55 | -1,86 [-2,56; -1,20] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | lettere_pct | -0,09 | -0,06 [-0,09; -0,03] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | cifre_pct | -0,04 | -0,09 [-0,24; 0,07] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | perse_pct | -0,48 | -0,34 [-0,60; -0,10] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | plausibili_permille | -0,63 | -0,31 [-0,87; 0,21] | regge |
| Variante A: classica, via Apple − App: Apple + Heron (corretta) | inventate_permille | -0,70 | -0,23 [-0,96; 0,44] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,06 | -0,02 [-0,03; -0,01] | stesso segno, valore fuori dall'intervallo |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,04 | -0,23 [-0,32; -0,14] | stesso segno, valore fuori dall'intervallo |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | perse_pct | 0,52 | -0,20 [-1,35; 0,70] | cambia segno |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | plausibili_permille | -1,62 | -1,31 [-1,84; -0,79] | regge |
| Variante B: senza guardia, via GLM − App: GLM + guardia + Heron (corretta) | inventate_permille | -2,96 | -1,95 [-2,64; -1,30] | stesso segno, valore fuori dall'intervallo |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | lettere_pct | -0,03 | -0,02 [-0,03; -0,00] | stesso segno, valore fuori dall'intervallo |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | cifre_pct | -0,07 | -0,08 [-0,18; 0,02] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | perse_pct | -0,38 | -0,23 [-0,49; 0,01] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | plausibili_permille | -0,38 | -0,06 [-0,54; 0,40] | regge |
| Variante A: classica, via GLM − App: GLM + guardia + Heron (corretta) | inventate_permille | -0,48 | -0,06 [-0,66; 0,51] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | lettere_pct | -0,11 | -0,06 [-0,09; -0,03] | stesso segno, valore fuori dall'intervallo |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | cifre_pct | -0,04 | -0,08 [-0,23; 0,07] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | perse_pct | -0,43 | -0,36 [-0,60; -0,15] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | plausibili_permille | -0,75 | -0,49 [-1,12; 0,07] | regge |
| Apple, richiesta classica − Apple, struttura dei documenti (la richiesta dell'app) | inventate_permille | -1,09 | -0,47 [-1,25; 0,25] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | lettere_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | cifre_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | perse_pct | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | plausibili_permille | 0,00 | 0,00 [0,00; 0,00] | regge |
| Variante D: tabelle di Heron, via Apple − App: Apple + Heron (corretta) | inventate_permille | 0,00 | 0,00 [0,00; 0,00] | regge |

## 36. Giro globale, Parte 6 — Il controllo semantico (campo)

<!-- G3SEM:inizio -->
**Prova alla cieca** (§ 25.5). 24 fascicoli: le quattro coppie del fulcro, sei pagine ciascuna, fissate alle 17:10 prima di ogni corsa sulle
pagine (`semantica/COPPIE_CIECA.json` `362056a2…` nel laboratorio): GLM a piena precisione contro la via GLM dell'app (testo), Surya contro la
via GLM dell'app (lettura per chi ascolta), Xiaomi-OCR-0 contro GLM grezzo (testo), docling contro Heron nell'app (struttura sul PDF col
testo). Fascicoli con nomi neutri in ordine casuale (seme fisso) e in una cartella isolata, lontana dalle chiavi (nel giro 2 il giudice
aveva visto il nome della cartella delle chiavi); giudice nuovo, che giudica anche ciò che si sente. Esito: X migliore 10, Y 14, pari 0.
**Verdetto del banco** con una regola scritta dopo la fine del giudice e prima di aprire le chiavi (nessun nome di modello noto): parole perse, storpiate e inventate più i segni udibili a «Alcuni»
(per la struttura: titoli e note mancati, titoli in più, testatine nel flusso). **Accordo pieno 8 su 24; 19 su 24 contando come vicini gli 11 casi in cui il banco dice «pari» e il giudice sceglie** (il giudice non ha mai detto «pari»). Per coppia
(giudice): GLM piena meglio della via GLM dell'app 4 volte su 6; la via GLM dell'app meglio di Surya 4 su 6 (Surya arriva coi marcatori HTML
pronunciati); GLM grezzo meglio di Xiaomi 4 su 6; Heron nell'app meglio di docling 5 su 6 nella struttura (come nel giro 2). Riletti i 5
disaccordi netti coi conteggi delle uscite: le affermazioni del giudice reggono (esempio: su una pagina la via dell'app ha 9 segmenti di nota,
8 di una o due parole, nessuno col suo numero; su un'altra due note fuse in un segmento senza numero). **Accolgo il giudice in tutti**: il
verdetto del banco contava parole e segni, non i blocchi (fusi, spezzati, tipi sbagliati, numeri di nota), che per chi ascolta pesano di più.
Difetti ricorrenti secondo il giudice: codice di formattazione letto ad alta voce (9 fascicoli, fino a circa 200 marcatori su una pagina
d'indice), primo capoverso di continuazione perso (4), parole spezzate a fine riga (4), note senza numero, postille dette testo, grafici muti
o in frammenti detti nota. Dubbio dichiarato dal giudice: se un'app interpretasse il codice invece di leggerlo, tre fascicoli passerebbero
all'altra uscita e uno diventerebbe pari.

**La tassonomia contata** sulle 41 pagine non rade del campione semantico fisso del livello B (al più 5 per situazione, uguali per tutti):
per mille parole vere, perso: Surya 5,7, docling + egret-large 12,8, docling 13,5, Xiaomi 21,7, GLM grezzo 40,8, via GLM dell'app 38,9, via
di Apple 45,3; storpiato: Surya 1,9, via di Apple 16,1; nessun lettore riconosce le glosse come glosse; richiami in apice letti: Surya 95 per
cento, Xiaomi 91, Granite 84, GLM grezzo 80, via GLM 67, via di Apple 19.

**Le anomalie** (regola del § 8): sulle pagine nuove ne segnala 261 su 293 in almeno una configurazione, soprattutto per «almeno tre parole
plausibili inventate» (testatine e piè letti nel flusso che la verità non conta). Lette quelle che spiegano i numeri: (1) il lettore di Apple
scrive «$» al posto di «§» (sulle pagine nuove 174 volte su 221 segni di paragrafo; la via GLM dell'app ne scrive 198, e le righe di Apple ne hanno 174: almeno 24 vengono da GLM),
e VoiceOver, che pronuncia «§», tace «$»: chi ascolta perde «paragrafo» quattro volte su cinque; (2) il lettore di Apple legge come asterisco
il numero di nota in corpo piccolo, e la lettura dell'app comincia la nota con «* », che VoiceOver pronuncia (40 volte sul banco, 19-21 sulle
pagine nuove); (3) GLM grezzo salta parti della colonna destra di una pagina del codice a due colonne (425 parole scritte contro 712); (4)
Xiaomi riscrive intere parti della pagina (righe ripetute: 14,8 per mille parole sulle pagine nuove); (5) sulle scansioni vere, la pagina
intera chiamata «sommario generale» e non letta (§ 34).
**Le pagine ruotate del campione semantico** (12, quattro per angolo, fissate prima delle corse): a 90 e 270 gradi la via di Apple dell'app
perdeva prima della correzione circa un terzo della pagina (da 42 su 159 a 207 su 616 parole per pagina), dopo da 0 a 4, come le stesse pagine
diritte; a 180 gradi da 0 a 5 prima e dopo. **Le pagine vere con la verità**: le tre pagine con le perdite grandi spiegano da sole la differenza fra i
lettori e la lettura dell'app dopo la correzione (§ 34).
<!-- G3SEM:fine -->

## 37. Giro globale, Parte 7 — Tempi, energia, calore, qualità contro costo (campo)

<!-- G3TEM:inizio -->
Misure a priorità normale (nice 0), a Mac libero (indicazione del maintainer delle 22:1x: finestra da subito alle 10), con le file ferme,
dopo il controllo del file di pausa, della batteria (con l'alimentatore) e del carico (carico a un minuto sotto 1,5 e nessun processo sopra
il 30 per cento) prima di ogni passo, col carico annotato all'avvio di ogni corsa (il passo dei modelli nuovi del giro 2 ne fa girare
quattro di fila: MiniCPM e dots.ocr sono partiti con carico 1,9 e 2,4, dopo le corse precedenti dello stesso passo) (registro `globale/registri/notte.log` nel laboratorio). Potenza: il consumo del sistema
(SystemLoad), non la potenza in ingresso, che durante le misure comprendeva la carica della batteria. **Riposo** 4,9 W (mediana, 4 minuti).

### Tabella T29 — Tempi ed energia a Mac libero (corse lunghe: 300 pagine di fila di un volume denso, scansione pulita)

| corsa | pagine | secondi a pagina: mediana (quartili) | prime 50 / ultime 50 | pagine al minuto | potenza mediana del sistema | energia sopra il riposo a pagina | un libro di 300 pagine (tempo; energia sopra il riposo) | impronta di picco | avvisi termici |
|---|---|---|---|---|---|---|---|---|---|
| via di Apple dell'app | 300 | 0,28 (0,26-0,29) | 0,28 / 0,27 | 191 | 22,7 W | 4,2 J | 1,6 minuti, 0,35 Wh | 2,3 GB | 0 |
| via GLM dell'app | 300 | 11,7 (11,5-12,1) | 11,8 / 11,6 | 5,1 | 65,9 W | 650 J | 59 minuti, 54 Wh | 3,7 GB | 0 |
| Xiaomi-OCR-0 Q8 (motore dell'app) | 300 | 7,3 (6,9-7,7) | 7,2 / 7,2 | 8,2 | 70,2 W | 464 J | 37 minuti, 39 Wh | non misurata (il processo client 0,5 GB; il server del modello 11,9 GB residenti, compreso il modello mappato dal file) | 0 |

Nessuna corsa rallenta col tempo (pendenza dei secondi a pagina lungo la corsa sotto 0,002 s per pagina) e nessun avviso termico.
**Passi rimasti dal giro 2** (sottoinsieme fisso di 12 pagine, indicativi per il numero di pagine): Xiaomi a piena precisione 10,7 secondi a
pagina, Xiaomi Q8 6,3, MiniCPM Q8 5,2, dots.ocr Q8 22,0 (1.514 J a pagina); la via GLM dell'app dal vivo sui due documenti del giro 2, 7,7
secondi e 597 J a pagina; egret-large in Core ML 32 millesimi di secondo a pagina contro 255 di PyTorch, con 1.051 rilevazioni su 1.054
coincidenti. PP-DocLayoutV3 5 secondi per le 12 pagine, avvio compreso. **La verifica della priorità** (una pagina, via GLM dell'app, cache vuota, nice 10, 0, 10, 0): 8,29, 7,99, 7,99, 7,99 secondi di
GLM: a Mac libero la priorità bassa non rallenta (campo); il rallentamento delle corse di qualità di giorno (16,6-16,8 secondi a pagina) veniva
dalla contesa con l'altra fila sulla scheda grafica (dedotto: 12,8 secondi quando l'altra fila usava il processore, ma su pagine diverse e
senza una misura per processo).

**Qualità contro costo** (pulita; parole perse sulle pagine nuove e pesate sul corpus; tempo ed energia dalla T29): la via di Apple dell'app
3,35 e 5,49 per cento in 0,28 secondi e 4 J a pagina; la via GLM dell'app 2,94 e 5,26 in 11,7 secondi e 650 J; Xiaomi-OCR-0 Q8 da solo 1,54
e 2,05 in 7,3 secondi e 464 J. Ogni secondo in più rispetto alla via di Apple recupera 0,26 punti di parole perse sulle pagine nuove (0,49
pesato) con Xiaomi, 0,04 (0,02) con la via GLM dell'app: dentro la catena dell'app GLM costa quaranta volte il tempo di Apple e rende poco,
perché la catena perde quello che il lettore recupera (§ 31).
<!-- G3TEM:fine -->

## 38. Giro globale — Classifica e valutazione qualitativa, aggiornate (campo, salvo dove detto)

<!-- G3CLA:inizio -->
**Testo delle scansioni** (pulita, parole perse sulle pagine nuove e pesate sul corpus; lettere sbagliate): Surya 2.5 primo (0,23 e 0,32 per
cento; lettere 0,01; primo per parole perse in tutte le 16 situazioni con almeno 20 pagine misurate del livello B intero), poi docling con egret-large e docling (1,42-1,46;
1,76-1,84 sul corpus; il loro lettore sulle scansioni è quello di Apple attraverso ocrmac, con la resa di docling e l'ordine del modello d'impaginazione: § 18), Xiaomi-OCR-0 Q8 (1,54
e 2,05; lettere 0,03), GLM Q8 (1,94 e 3,23, o 2,05 senza la pagina più pesante; lettere 0,05), Apple con la richiesta classica (2,23), le righe di Apple con la richiesta dell'app
(2,91), poi le due vie dell'app (2,94-3,35 sulle nuove, 6,8-7,1 sul corpus col livello B e l'estensione, § 35.1) e Granite (3,83). **Per chi ascolta** l'ordine cambia: le uscite
grezze dei modelli arrivano coi loro segni (marcatori HTML di Surya, 148 segni udibili ogni mille parole; DocTags di Granite, 211; righe
ripetute di Xiaomi, 15; markdown e richiami in notazione di GLM, 8), che un'app dovrebbe interpretare, non leggere (§ 32); le vie dell'app
arrivano pulite (1,1-1,7 segni ogni mille parole) ma con la perdita della catena (le glosse fittizie dei codici, il sommario fittizio, la
guardia che rimette le righe di Apple) e con i difetti del lettore di Apple («§» letto «$», numeri di nota letti «*»).

**Struttura** (corpus intero, accordo con la lettura dell'iPad): per le note egret-large (89-90 per cento contro 65-74 di Heron); per i titoli
Heron ed egret si equivalgono (56-65 per cento: conta di più l'assemblaggio, docling meglio del porto Swift, ma solo per il riquadro spostato
dei quattro volumi); per le testatine fuori dal flusso docling con Heron (23 per cento nel flusso, contro 46 del porto Swift).
<!-- G3CLA:fine -->

## 39. Giro globale — Le ipotesi e le domande di ricerca, rifatte sul materiale nuovo (campo, salvo dove detto)

<!-- G3IPO:inizio -->
**Ipotesi** (esito del giro 2 nel § 23.6; qui con il livello A e il livello B):

- **H1 — Heron in Core ML col porto Swift riconosce la struttura quasi come docling: REGGE sui 51 documenti senza riquadro spostato,
  CAMBIA sui 4 col riquadro spostato.** Sul corpus intero docling con Heron trova più titoli del porto Swift (+8,8 punti [+0,9; +20,9], T28), ma
  sui 51 documenti senza riquadro di ritaglio spostato la differenza è −0,2 [−2,2; +3,4]; sui 4 col riquadro spostato +76 [+64; +91]: è il
  difetto della resa del modulo condiviso misurato nella Parte 1 (§ 26), che la correzione del Mac non tocca. Docling porta meno testatine
  nel flusso anche sui 51 (−15 punti).
- **H2 — docling il migliore nell'ordine, Surya cede sulle pagine dense: non rifatta** (l'ordine si misura sulle 34 pagine con verità per
  blocchi, che il giro non ha allargato; T22 del giro 2 invariata).
- **H3 — GLM più preciso del lettore di Apple, soprattutto sulle cifre: REGGE.** Pagine nuove, pulita: lettere 0,05 contro 0,33 per cento,
  cifre 0,05 contro 0,54 (righe grezze); pesato sul corpus 0,04 contro 0,28 e 0,15 contro 0,91. La richiesta classica di Apple dimezza lo
  scarto nell'app (lettere 0,05 contro 0,17, −0,12 [−0,21; −0,05]) e legge più richiami in apice (22 contro 14 per cento; sul banco 24
  contro 4).
- **H4 — il lettore di Apple perde parole e non vede le tabelle: REGGE IN PARTE, e sul corpus la cascata lo conferma**: il lettore perde
  1,7 parole su cento (pesato sul corpus), la catena il resto fino a 6,0, soprattutto con le glosse fittizie dei codici (3,4 [1,4; 5,7]); in
  più, due difetti del lettore che le parole non vedono e l'orecchio sì: «§» letto «$» (quattro volte su cinque) e i numeri di nota in
  corpo piccolo letti «*». Le tabelle: sul livello A Heron ne riconosce 80 su 86, egret 76 (la catena dell'app sulle scansioni non è stata
  rifatta sulle tabelle: le pagine nuove ne hanno solo 3 vere).

**Domande di ricerca**:
1. **Quanto costa restare nativi e compatibili con lo store?** Nei modelli poco: GLM compresso pari a GLM a piena precisione anche sulle
   pagine nuove (+0,02 punti [−0,02; +0,09]); Xiaomi-OCR-0 Q8 nel motore dell'app perde poche parole (1,54 per cento sulle nuove, 1,95 sulle
   vere) e, col filtro dei richiami del laboratorio, non scrive più formule (rumore R5 a zero, nessuna parola tolta). Il costo vero resta
   nella catena: sul corpus (livello B ed estensione insieme, § 35.1) la via dell'app perde 6,8-7,1 parole su cento contro 3,0 di GLM da solo, 2,1 di Xiaomi e 0,4 di Surya; sulle scansioni vere,
   dopo la correzione, il sommario fittizio e la guardia (20 per cento contro 2,8 della variante senza guardia).
2. **Quale modello per quale compito, e dove cede?** Testo: Surya (fuori dallo store per licenza), poi docling con egret-large, Xiaomi, GLM;
   sulle vere Surya e la richiesta classica di Apple. Struttura: egret-large per le note, Heron ed egret pari sui titoli. Dove cedono:
   Surya e Granite portano marcatori da interpretare; Xiaomi riscrive parti della pagina; GLM grezzo salta una colonna su una pagina del
   codice; Apple legge «§» come «$»; la catena dell'app chiama glosse le note dei codici e sommario intere pagine.
3. **Che cosa arriva all'orecchio?** Con la via GLM dell'app sulle pagine nuove: 1,7 segni udibili non della pagina ogni mille parole,
   «asterisco» al posto di alcuni numeri di nota, «paragrafo» perso davanti ai numeri; note trovate 179 su 313, agganciate al richiamo 49;
   titoli trovati 54 su 115 (cascata, P7). Dai lettori grezzi arriverebbero molti più segni (8 per mille con GLM, 25 con Xiaomi, 150-220 con
   Surya e Granite) se non fossero interpretati.
4. **Quanto costano?** A Mac libero (§ 37, T29): la via di Apple dell'app 0,28 secondi e 4 J a pagina (un libro di 300 pagine in 1,6
   minuti), la via GLM dell'app 11,7 secondi e 650 J (59 minuti, 54 Wh), Xiaomi-OCR-0 Q8 7,3 secondi e 464 J (37 minuti, 39 Wh); egret in
   Core ML 32 millesimi di secondo; nessun avviso termico. La priorità bassa non rallenta GLM a Mac libero (campo); lo rallenta l'altra fila sulla
   scheda grafica (dedotto). Qualità per secondo: Xiaomi recupera 0,26 punti di parole perse per secondo in più rispetto alla via di Apple, la via GLM
   0,04.
5. **Quanto cambiano i risultati fra versioni e fra corse?** La via delle scansioni corretta dà letture identiche al byte al giro 1 sulle
   pagine non ruotate (260 letture, 185 pagine, quattro configurazioni; § 26); fra banco e corpus le classifiche dei lettori reggono
   (tau-b 0,78-1,00 per le parole), quelle del rumore meno (0,19-0,56 per tre classi).
<!-- G3IPO:fine -->

## 40. Giro globale — Le frasi per la radio, riviste (campo, salvo dove detto)

<!-- G3FRA:inizio -->
Le 40 frasi del § 23.7 con l'esito sul materiale nuovo (confermata: stesso senso e numero del giro dentro l'intervallo nuovo; corretta: stesso
senso, numero nuovo; smentita: senso opposto; non verificata: non rifatta in questo giro; per le differenze vicine a zero vale «pari» se
lo scarto e l'intervallo stanno entro un decimo di punto), col numero nuovo e la tabella; poi le frasi nuove. **Il metro delle parole perse è
detto in ogni riga**: «metro per pagina» (T23) o «attribuzione esatta» (la cascata, T25); per la radio vale l'attribuzione esatta quando si
dice dove si perdono le parole, il metro per pagina quando si confrontano i lettori. Riviste dopo la revisione indipendente (§ 43).

| n. | esito | numero nuovo e rimando |
|---|---|---|
| 1 | corretta | attribuzione esatta, pesata sul corpus col livello B e l'estensione: il lettore di Apple perde 1,7 parole su cento, all'orecchio ne mancano 7,6: la catena fa più di tre quarti della perdita (77 per cento; § 35.1; col metro per pagina la via di Apple perde 7,1) |
| 2 | corretta | attribuzione esatta, pesata sul corpus col livello B e l'estensione: GLM perde 0,5, la guardia ne toglie 0,7, all'orecchio ne mancano 7,1 (§ 35.1) |
| 3 | confermata | glosse fittizie 5,3 punti sul corpus col livello B e l'estensione [3,7; 7,1] (3,4-3,6 col solo livello B); il 4,1-4,2 del banco sta dentro (§ 35.1, T25) |
| 4 | confermata | 95-96 per cento dai due codici sulle pagine nuove, 99 pesato sul corpus (§ 31) |
| 5 | confermata (pari) | GLM compresso meno GLM piena precisione, metro per pagina: +0,02 punti [−0,02; +0,09] sulle pagine nuove, +0,02 [−0,01; +0,05] pesato; la T27 dice «cambia segno» perché −0,02 diventa +0,02: dentro il decimo di punto, è pari (T27) |
| 6 | corretta | metro per pagina: GLM sulle regioni di Heron perde 1,9 parole su cento contro 2,9 della via GLM dell'app sulle pagine nuove (−0,99 [−2,40; +0,23]); pesato sul corpus −2,0 [−5,0; +0,9], ma la stima la decide in parte una pagina del codice: senza, −2,9; sulla degradata −2,6 [−5,0; −0,5]: stesso senso, numeri più piccoli del banco (T27; la stima più solida col livello B e l'estensione insieme, § 35.1) |
| 7 | non verificata | le pagine nuove hanno 3 tabelle vere; sul corpus Heron ne riconosce 80 su 86 (T28), la catena delle scansioni non è stata misurata sulle tabelle |
| 8 | corretta | Surya 0,23 per cento sulle pagine nuove, 0,40 [0,31; 0,51] sul corpus col livello B e l'estensione: lo 0,30 del giro 2 sta appena fuori dall'intervallo (T23, § 35.1) |
| 9 | confermata | primo in 16 situazioni su 16 con almeno 20 pagine misurate sul livello B intero, in 18 su 18 con l'estensione, dove però girano 7 lettori (docling, egret e Granite non sono girati sull'estensione; figure e didascalie ancora indicative) (T30, § 35.1) |
| 10 | smentita | sul livello B intero il primo per lettere è Surya in 9 situazioni su 16, Xiaomi-OCR-0 Q8 in 7 (T30; nel giro 2 c'era anche Xiaomi a piena precisione) |
| 11 | confermata | Xiaomi meno GLM grezzo: lettere −0,03 [−0,04; −0,02], parole perse −0,40 [−1,06; −0,01] sulle pagine nuove e −0,94 [−1,71; −0,29] pesato sul corpus col livello B e l'estensione (T27, § 35.1) |
| 12 | non verificata | MiniCPM non rifatto |
| 13 | confermata per i tempi | a Mac libero, sul sottoinsieme fisso, Q8 6,3 secondi a pagina contro 10,7 della piena precisione (identità delle uscite non rifatta; T29) |
| 14 | corretta | sulle pagine nuove Xiaomi legge l'89 per cento dei richiami in apice (banco 92) e scrive 3,8 formule ogni mille parole (circa 410 sulle 293 pagine); il filtro le toglie tutte senza togliere parole (T24, § 32) |
| 15 | corretta | sul corpus egret-large non trova più titoli di Heron (−0,6 punti [−1,9; +0,5]) ma molte più note (+25 [+0,1; +46]) (T28) |
| 16 | corretta | sul corpus intero PP-DocLayoutV3 riconosce 5.517 glosse su 11.757 (47 per cento); resta l'unico: tutti gli altri zero (T28) |
| 17 | confermata | a Mac libero 32 millesimi di secondo a pagina, 1.051 rilevazioni su 1.054 coincidenti con PyTorch (T29) |
| 18 | corretta | Granite storpia una parola ogni 55 sul campione semantico (18 per mille) e perde 3,8 parole su cento sulle pagine nuove; l'ordine non rifatto |
| 19 | non verificata | Marker non rifatto |
| 20 | corretta | via GLM dell'app sulle pagine nuove: titoli 54 su 115 (cascata) |
| 21 | corretta | note sulle pagine nuove: trovate 179 su 313, agganciate al richiamo 49 (cascata) |
| 22 | corretta | la richiesta classica legge il 22 per cento dei richiami contro il 14 di quella dell'app sulle pagine nuove (una volta e mezza, non sei) |
| 23 | corretta | senza la guardia stretta 0,96 parole inventate per mille contro 3,80, quattro volte meno e non sette (−2,84 [−4,09; −1,83]); le testatine sulle pagine nuove non si confrontano (documenti di una pagina, § 29); sulle vere la via GLM senza guardia perde 2,8 parole su cento contro 19,8 |
| 24 | smentita | il senso («il lettore di schermo pronuncerebbe i dollari») cade: le tabelle di VoiceOver dicono che il dollaro tace ai livelli «Nessuno» e «Alcuni» (si sente solo a «Tutti»); GLM grezzo ne scrive 669 sulle 293 pagine nuove, ma a «Alcuni» si sentono gli apici e le graffe attorno, non il dollaro (§ 32) |
| 25 | non verificata | coppia Xiaomi-Surya non rifatta alla cieca |
| 26 | corretta | 24 fascicoli: accordo pieno 8, coi pari 19; riletti i disaccordi, ragione al revisore in tutti (§ 36) |
| 27 | non verificata | non rimisurato |
| 28 | corretta | a Mac libero GLM nell'app legge una pagina in 8-12 secondi (11,7 su un libro denso di 300 pagine, 8,0 su una pagina di prova); Surya non rimisurato a Mac libero (T29) |
| 29 | non verificata | Granite, Surya e GLM a piena precisione non rimisurati a Mac libero; per altri modelli i numeri nuovi stanno fra le frasi nuove (T29) |
| 30 | non verificata | Surya non rimisurato a Mac libero; per Xiaomi e la via GLM dell'app i numeri nuovi stanno fra le frasi nuove (§ 37) |
| 31 | corretta per i tempi | dots.ocr 22 secondi a pagina a Mac libero (sottoinsieme fisso); sulle vere non rifatto (T29) |
| 32 | corretta | fra le 75 pagine vere 32 sono ruotate (21 delle 56 nuove) (§ 27) |
| 33 | confermata e superata | prima della correzione la via di Apple perdeva il 27 per cento delle parole sulle vere con verità e il 26 sulle ruotate costruite a 90 e 270 gradi; dopo 20 e 1,8 (§ 34) |
| 34 | confermata | la pagina di quiz che perdeva 110 parole su 313 ora ne perde 6, come raddrizzata (§ 34) |
| 35 | corretta | griglie su 85 coppie (le vere sono più del giro 2): Surya, GLM e Xiaomi 85, docling 55, la lettura dell'app 5-7 dopo la correzione; e il rimescolamento comincia già nelle righe del lettore di Apple (5 su 85), non solo nella catena (§ 34) |
| 36-39 | invariate | metodo e prove negative del giro 2 |
| 40 | non verificata | egret nella via dell'app non rifatto; ma sul corpus lo stesso Heron rende di più con l'assemblaggio di docling, per la resa del riquadro spostato (§ 30) |

**Frasi nuove** (raggruppate per tema; ciascuna col numero e il rimando):
- *Le pagine ruotate.* «Dopo la correzione, sul Mac una pagina ruotata si legge come diritta: a 90 e 270 gradi le parole perse scendono
  dal 26 all'1,8 per cento; diritte, le stesse pagine ne perdono l'1,75» (§ 34).
- *La catena.* «Sul corpus intero la catena delle scansioni perde circa cinque parole su cento chiamandole glosse e non leggendole, quasi tutte nei due
  codici» (5,3 punti [3,7; 7,1], § 35.1; il 99 per cento dai codici, § 31). «Una pagina intera di domande, 541 parole, la catena la chiama sommario e non la legge» (§ 34).
- *Costi* (T29, § 37). «A Mac libero la via di Apple legge un libro di 300 pagine in un minuto e mezzo; GLM nell'app in un'ora, con
  54 wattora sopra il consumo a riposo; Xiaomi-OCR-0 in 37 minuti». «Ogni secondo in più rispetto alla via di Apple recupera un quarto di
  punto di parole perse con Xiaomi, quattro centesimi con GLM dentro la catena dell'app».
- *Che cosa si sente.* «Il lettore di Apple legge il segno di paragrafo come un dollaro: VoiceOver, che di solito dice "paragrafo", lì
  tace; succede quattro volte su cinque» (§ 32). «Quando non capisce il numero di una nota, la lettura dell'app comincia la nota con un
  asterisco, e VoiceOver dice "asterisco"» (§ 32). «Il filtro dei richiami toglie a Xiaomi-OCR-0 tutte le formule al posto dei numeri di
  nota, senza togliere una parola» (§ 32).
- *Banco contro corpus.* «Le classifiche dei lettori sul banco di 185 pagine e sulle 293 nuove si somigliano: per le parole (tau 0,78-1,00) e per
  il rumore in tutto (0,79); cambiano solo tre classi del rumore, che dipendono da che cosa c'è sulle pagine» (§ 35). «Il difetto del riquadro spostato, sul corpus intero, costa al modello d'impaginazione dell'app quasi
  tutti i titoli dei quattro volumi che ce l'hanno: ne trova 17 su 1.086, contro 843 con la resa di docling» (§ 30).
<!-- G3FRA:fine -->

## 41. Giro globale — Le esperienze operative del giro (campo)

<!-- G3ESP:inizio -->
- **L'alimentazione.** L'alimentatore è stato staccato tre volte a giro avviato (17:07-17:43, 20:24-20:55, 22:03-22:33; ore dalla sonda di
  sistema). Le file avevano una guardia fra una corsa e l'altra; ne ho aggiunta una dentro le corse e, alla seconda volta, ho sospeso le
  corse in volo a metà batteria perché il Mac non andasse a dormire (si sarebbe persa la notte); tutto è ripartito da solo col ritorno
  dell'alimentatore. Le misure d'energia aspettano l'alimentatore: «Mac libero» e «Mac collegato» sono due condizioni diverse.
- **Le priorità.** zsh lancia i lavori in sottofondo a nice +5: le corse di qualità «a nice 10» erano a 15 e le misure «a nice 0» lo
  sarebbero state a 5. Trovato guardando i processi prima delle misure; da lì code e misure si lanciano da bash. A Mac libero la priorità
  bassa non rallenta GLM (verifica su una pagina); di giorno il rallentamento veniva dalla contesa fra le due file sulla scheda grafica (dedotto).
- **Le code.** Uno script di coda non si modifica mentre gira (bash lo legge a pezzi): ogni cambio in una copia numerata, e il cambio di fila
  fra una corsa e l'altra con la corsa in volo chiusa come orfana. Un mio errore ha bloccato le misure per 20 minuti: la fila delle misure
  aspettava il segnale d'attesa che crea l'orchestratore delle misure stesso.
- **Il campione.** Il livello B è fatto di documenti di una pagina: va bene per i lettori, non per la catena dell'app, che riconosce testatine
  e piè dalla ripetizione fra le pagine (testatine nel flusso 67-69 per cento contro 20 del banco). Un campione per la catena deve tenere le
  pagine nel loro libro.
- **Il metro.** La verifica a mano del contatore del rumore ha trovato due buchi prima di leggere i risultati del livello B; il verdetto del
  banco per la prova alla cieca contava parole e segni ma non i blocchi, e il giudice aveva ragione nei disaccordi. Per chi ascolta i blocchi
  (note col loro numero, frammenti detti titolo) contano quanto le parole: un metro dei blocchi per la lettura manca ancora.
- **Guardare per documento.** I totali del corpus nascondevano che lo scarto fra docling e Heron nell'app veniva tutto da quattro volumi:
  quelli col riquadro di ritaglio spostato, cioè il difetto della Parte 1 nel modulo condiviso.
- **Il controllo del testo dei volumi** ha fermato una riga con l'indirizzo del sito dei bandi (la stessa sequenza
  di cinque parole sta in un volume), riformulata; le ore scritte a memoria nel registro erano sbagliate di qualche minuto: si prendono dalle date dei file e dalla sonda.
<!-- G3ESP:fine -->

## 42. Giro globale — Che cosa resta (campo, salvo dove detto)

<!-- G3RES:inizio -->
- **Non fatto per il calcolo**: Marker sul livello A; dots.ocr sul livello B e (BLOCCO_DOTS) sulle vere; gli altri modelli
  dell'estensione (Granite e varianti: BLOCCO_ALTRI); (BLOCCO_EST).
- **Non rifatto in questo giro**: l'ordine di lettura per tutte le coppie (H2, T22 del giro 2), MiniCPM e Marker, la coppia alla cieca
  Xiaomi-Surya, l'identità delle uscite di Xiaomi fra fp16 e Q8, Surya a Mac libero.
- **Limiti del materiale**: il livello B è fatto di documenti di una pagina (la catena dell'app non può riconoscere le testatine dalla
  ripetizione: le sue testatine e invenzioni sul livello B non si confrontano col banco); le tabelle vere del livello B sono 3 (la frase 7 non si
  verifica); la verità del livello A è la lettura dell'iPad, validata dai segnalibri su 9 documenti.
- **Misure non fatte o non complete**: l'impronta di memoria del server del modello di Xiaomi (T29); il rumore di docling + egret-large e
  delle combinazioni; la struttura banco contro corpus sulle stesse 34 pagine (verità e pagine cambiano insieme); righe di Apple e struttura
  dei documenti rifatte da sole (divergono su 9 pagine per una corsa a Mac occupato).
- **Il metro**: il rumore si conta sull'uscita grezza dei modelli (marcatori HTML, DocTags, markdown): un'app che li interpretasse ne
  toglierebbe la maggior parte; un metro dei blocchi per l'ascolto (note col numero, frammenti detti titolo o nota) manca: la prova alla
  cieca dice che conta.
- **Difetti trovati, da decidere** *[decisi e curati poi: decisioni 23, 26 e 27, § 49.8]* (nessun codice toccato fuori dalla correzione del Mac): la resa del riquadro spostato nel modulo condiviso,
  che serve all'iPad, alla struttura e anche alla lettura migliore del Mac sui PDF col testo (OfficinaMac → PageStructureAnalyzer →
  renderPage: la correzione della Parte 1 copre la via delle scansioni del Mac, non questa; rilievo 2 della revisione) (§ 26, § 30: 17 titoli su 1.086 nei quattro volumi); il sommario fittizio della catena (una pagina vera intera,
  1 punto sulle pagine nuove); le glosse fittizie dei codici (3,4-3,6 punti sul corpus); la guardia stretta di GLM che rimette le righe di
  Apple (sulle vere 19,8 contro 2,8 per cento senza guardia); «§» letto «$» e i numeri di nota letti «*» dal lettore di Apple.
<!-- G3RES:fine -->

## 43. Giro globale — Verifiche e revisione (campo)

<!-- G3VERI:inizio -->
**Verifiche** (laboratorio: `globale/report3/appunti_verifiche.md`, `globale/strumenti/verifica_numeri.sh`):
- **Correzione delle pagine ruotate**: le reti della Parte 1 verdi, con la prova al contrario (§ 26); con tutto spento la via delle scansioni
  dà letture identiche al byte al giro 1 sulle pagine non ruotate (260 letture, 185 pagine, quattro configurazioni); sul livello B le
  ruotate si leggono come diritte (§ 34). L'officina delle misure «dopo» è compilata dai sorgenti identici al commit della correzione.
- **Nessun file sotto `app/ios` cambiato** (`git diff main..HEAD -- app/ios`: vuoto).
- **I numeri si ricalcolano**: 14 file di risultati rifatti da capo dai dati grezzi con gli stessi semi: 12 identici, gli altri due
  identici in tutto ciò che il report usa (le ruotate differiscono solo nei tempi per pagina, perché la via di Apple sulle ruotate è stata
  rifatta una seconda volta; il livello B ha in più tre configurazioni mai usate).
- **Impronte**: il banco del giro 1 (`0e7feec2…`), il campione largo (`50273006…`, `e08a5589…`), le vere (`28ffa58d…`, verità `84500113…`),
  l'estensione (`45b7cb8f…`, `386a9507…`) e i campioni della prova alla cieca e delle ruotate invariati dal congelamento.
- **Testo dei volumi e segreti a zero** su tutti i commit del ramo, a ogni push (due righe fermate e riformulate: § 41, § 10).

**Revisione indipendente** (sotto-agente nuovo, in sola lettura, sul diff, sui dati grezzi e su un campione dei risultati, con la lista del
brief; 33 minuti): **25 rilievi, 1 grave, 7 medi, 17 minori.** Lista di controllo (verdetti del revisore): correzione alla radice e prova al contrario (in parte: alla radice nella via delle
scansioni del Mac, con la prova al contrario; il modulo condiviso resta col difetto: dichiarato nel § 42); campione largo col banco e stratificato
(in parte: le pagine per documento erano 5, non le 4 del metodo, e le situazioni erano contate in due modi: corretto e dichiarato nel § 10);
confronto appaiato e conclusioni dai numeri (in parte: appaiato anche pesato, la struttura no; alcune conclusioni non seguivano: corrette); rumore udibile (sì nel principio; il totale somma unità diverse:
dichiarato nel § 32); tempi ed energia nella finestra, col carico annotato e il file di pausa (sì, con due eccezioni minori, dichiarate nel
§ 37); frasi per la radio (in parte: sei esiti riletti con la regola dichiarata e il metro nominato in ogni riga, § 40). **Il grave**: una
sola pagina del codice decideva la stima pesata sul corpus di GLM sulla pulita (38 per cento del numeratore pesato); ora ogni stima pesata
dice quanto pesa la pagina più pesante e dà il valore senza di essa (T23), e le conclusioni sul corpus si rifanno col livello B e
l'estensione insieme (§ 35.1). I 25 rilievi sono stati corretti nel testo o dichiarati nel § 10 (riga delle 04:59). **Seconda passata** dello stesso revisore sulle
correzioni e sul § 35.1 (5 minuti): 18 rilievi chiusi, 7 in parte, nessuno aperto; i numeri del § 35.1 e delle frasi aggiornate escono dai
JSON; i ritocchi chiesti (segno della pagina più pesante nella T23, base del banco a 179 pagine, esiti delle frasi 1, 8 e 9, 44 pagine dei
codici, verdetti della revisione riportati giusti qui, contesa sulla scheda grafica detta «dedotta», il margine «pari» dichiarato come
aggiunto dopo i numeri) fatti. Restano in parte: il test d'interfaccia di prima controlla solo la misura della tela; le 20 pagine nuove con
la verità vuota sono contate fra le pagine ma non entrano nelle misure del testo.
<!-- G3VERI:fine -->
<!-- G3BOZZA:fine -->

## 44. Giro «migliorie del banco nelle app» — le migliorie portate nell'app e la rete del banco prima e dopo (21 novembre 2026)

> Decisioni 23-25 di LAYER2 § 12.16: prima di altri giri di raccolta dati le migliorie dimostrate dal banco entrano nelle app; il banco
> delle scansioni è la rete; con le correzioni spente la via delle scansioni resta identica al byte. Referto del giro nel laboratorio
> (`banco_ocr/REFERTO_MIGLIORIE.md`), misure in `banco_ocr/migliorie/misure/`. Etichette come nel resto del documento.

### 44.1 Che cosa è entrato nell'app (via delle scansioni del Mac)
- **Tabelle e figure** (campo): le regioni «tabella» e «figura» del modello d'impaginazione sulle pagine lette arrivano alla catena come
  candidate delle risorse visive (variante D del giro 2, § 18) e si annunciano con le parole e il meccanismo dell'iPad (risorsa visiva
  additiva: il testo resta nel flusso, al suo posto). Stretta misurata: una tabella passa solo se larga almeno un quarto della pagina e
  con almeno due righe lette dentro (toglie i due falsi visti: l'intestazione incorniciata di una riga e la colonna stretta di un
  indice).
- **GLM senza la guardia stretta** (campo): la via GLM dell'app è la variante B (§ 18: il testo di GLM è l'autorità, le righe di Apple
  solo la geometria, ciò che solo Apple legge si toglie) più due protezioni: un filtro della notazione che toglie i segni del rumore
  udibile (classi R1 e R2) senza testo (etichette HTML solo da un elenco chiuso: il testo fra parentesi angolari delle edizioni
  critiche resta) e la protezione dagli anelli (una riga di GLM uguale alla precedente si dice una volta sola, classe R4). Provate e
  ritirate nel giro, perché la rete o la revisione le hanno trovate peggiori della variante B: le corse lette solo da Apple (parole
  inventate e plausibili sbagliate in più, righe di testatina che svuotavano pagine), la protezione che contava le copie identiche di
  Apple (toglieva frasi ripetute davvero nei codici), la stima del corpo sui caratteri della riga di Apple (titoli e note perse sulle
  pagine dei codici), l'allineamento a parte dei pezzi di soli segni (spostava parole fra righe, note non agganciate).
- **Il segno di paragrafo** (campo): «$ N» → «§ N» e «$$ N» → «§§ N» solo nei contesti che il corpus mostra (§ 44.3).
- **Provata e ritirata**: i numeri di nota letti come asterisco (§ 44.3).
- **Il sommario fittizio**: causa nel tronco comune, diagnosi e proposta, nessun codice (§ 44.4).
- **Il modulo dell'impaginazione** (iPad e Mac): la resa della pagina come si mostra, alla radice, un codice solo (§ 44.5): ramo
  pronto e verificato, NON unito in attesa di due decisioni del maintainer (le risorse già salvate sulle pagine col riquadro spostato,
  la verità dei posti del repo).

### 44.2 La rete del banco prima e dopo
Stati misurati (campo): **fotografia** = codice di main all'inizio del giro (identica al byte alle uscite del giro globale);
**variante B** = la via GLM senza guardia del giro 2 (§ 18), il termine di paragone che il brief fissa per la Parte 2; **finale** = il
codice unito (via di Apple dal commit `df65324`, via GLM dal commit `1c12279`, identiche al byte alle corse di verifica). Metri e classi
del rumore come nei § 25-34. Con le migliorie spente la via delle scansioni del codice finale è identica al byte alla fotografia su
tutti gli insiemi (9.360 letture, 2.974 pagine); una pagina del banco, nella forma degradata, ha due letture di Apple che si alternano
fra una corsa e l'altra (riquadri spostati di frazioni di punto): instabilità del lettore, non del codice.

**Banco del giro 1 (185 pagine)**

| via, forma | stato | perse % (doc.) | perse % (pag.) | plausibili ‰ | udibile ‰ (R1 / R2 / R3u / R4) | titoli trovati (in più) | note trovate / agganciate | tabelle annunciate (in più) | didascalie | testatine nel flusso | § letti / veri (in più) | $ in più | asterischi in più (note «* ») | pagine non lette |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Apple, pulita | fotografia | 5,58 | 6,44 | 2,67 | 2,17 (0,05 / 1,35 / 0,54 / 0,22) | 31/80 (101) | 186/267 / 35 | 0/19 (0) | 0/5 | 63/333 | 19/24 (1) | 2 | 89 (40) | 0 |
| Apple, pulita | finale | 5,58 | 6,44 | 2,67 | 2,17 (0,05 / 1,35 / 0,54 / 0,22) | 31/80 (101) | 186/267 / 35 | 18/19 (1) | 0/5 | 63/333 | 21/24 (1) | 0 | 89 (40) | 0 |
| Apple, degradata | fotografia | 4,71 | 5,67 | 2,56 | 1,83 (0,05 / 1,05 / 0,73 / 0,00) | 31/80 (91) | 199/267 / 23 | 0/19 (0) | 0/5 | 74/333 | 16/24 (0) | 7 | 57 (23) | 0 |
| Apple, degradata | finale | 4,71 | 5,67 | 2,56 | 1,83 (0,05 / 1,05 / 0,73 / 0,00) | 31/80 (91) | 199/267 / 23 | 17/19 (2) | 0/5 | 74/333 | 20/24 (0) | 3 | 57 (23) | 0 |
| GLM, pulita | fotografia | 5,18 | 6,02 | 1,95 | 2,55 (0,13 / 1,80 / 0,40 / 0,22) | 31/80 (99) | 186/267 / 35 | 0/19 (0) | 0/5 | 66/333 | 20/24 (1) | 11 | 117 (40) | 0 |
| GLM, pulita | variante B | 5,39 | 6,16 | 0,27 | 1,61 (0,10 / 1,00 / 0,05 / 0,46) | 28/80 (109) | 205/267 / 65 | 0/19 (0) | 0/5 | 40/333 | 21/24 (0) | 9 | 65 (0) | 0 |
| GLM, pulita | finale | 5,34 | 6,11 | 0,27 | 1,48 (0,00 / 0,97 / 0,05 / 0,46) | 28/80 (108) | 205/267 / 65 | 17/19 (2) | 0/5 | 40/333 | 21/24 (0) | 0 | 61 (0) | 0 |
| GLM, degradata | fotografia | 4,35 | 5,30 | 1,91 | 2,36 (0,10 / 1,51 / 0,51 / 0,22) | 31/80 (94) | 199/267 / 25 | 0/19 (0) | 0/5 | 78/333 | 16/24 (0) | 12 | 89 (23) | 0 |
| GLM, degradata | variante B | 4,99 | 5,82 | 0,29 | 1,53 (0,19 / 0,83 / 0,05 / 0,46) | 28/80 (131) | 210/267 / 54 | 0/19 (0) | 0/5 | 41/333 | 21/24 (0) | 10 | 54 (0) | 0 |
| GLM, degradata | finale | 4,93 | 5,76 | 0,29 | 1,31 (0,00 / 0,80 / 0,05 / 0,46) | 28/80 (131) | 210/267 / 54 | 17/19 (2) | 0/5 | 41/333 | 21/24 (0) | 0 | 50 (0) | 0 |

**Livello B con l'estensione (485 pagine nuove)**

| via, forma | stato | perse % (doc.) | perse % (pag.) | plausibili ‰ | udibile ‰ (R1 / R2 / R3u / R4) | titoli trovati (in più) | note trovate / agganciate | tabelle annunciate (in più) | didascalie | testatine nel flusso | § letti / veri (in più) | $ in più | asterischi in più (note «* ») | pagine non lette |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Apple, pulita | fotografia | 5,02 | 5,02 | 2,98 | 1,28 (0,02 / 0,64 / 0,38 / 0,24) | —/— (—) | —/— / — | 0/0 (0) | 0/7 | 341/542 | 96/418 (0) | 308 | 145 (33) | 4 |
| Apple, pulita | finale | 5,02 | 5,02 | 2,98 | 1,28 (0,02 / 0,64 / 0,38 / 0,24) | —/— (—) | —/— / — | 0/0 (2) | 0/7 | 341/542 | 358/418 (0) | 46 | 145 (33) | 4 |
| Apple, degradata | fotografia | 4,61 | 4,61 | 2,27 | 1,46 (0,02 / 0,66 / 0,50 / 0,28) | —/— (—) | —/— / — | 0/0 (0) | 0/7 | 327/542 | 97/418 (0) | 305 | 136 (23) | 5 |
| Apple, degradata | finale | 4,61 | 4,61 | 2,27 | 1,46 (0,02 / 0,66 / 0,50 / 0,28) | —/— (—) | —/— / — | 0/0 (2) | 0/7 | 327/542 | 366/418 (0) | 36 | 136 (23) | 5 |
| GLM, pulita | fotografia | 4,61 | 4,61 | 2,28 | 2,06 (0,05 / 1,22 / 0,34 / 0,46) | —/— (—) | —/— / — | 0/0 (0) | 0/7 | 346/542 | 99/418 (0) | 343 | 288 (32) | 4 |
| GLM, pulita | variante B | 5,62 | 5,62 | 0,57 | 1,65 (0,10 / 0,93 / 0,34 / 0,28) | —/— (—) | —/— / — | 0/0 (0) | 0/7 | 83/542 | 363/418 (0) | 54 | 212 (0) | 2 |
| GLM, pulita | finale | 5,40 | 5,40 | 0,57 | 1,44 (0,00 / 0,80 / 0,36 / 0,28) | —/— (—) | —/— / — | 0/0 (3) | 0/7 | 83/542 | 364/418 (0) | 0 | 159 (0) | 1 |
| GLM, degradata | fotografia | 4,38 | 4,38 | 1,91 | 1,65 (0,06 / 0,86 / 0,42 / 0,31) | —/— (—) | —/— / — | 0/0 (0) | 0/7 | 327/542 | 99/418 (0) | 341 | 191 (24) | 5 |
| GLM, degradata | variante B | 5,18 | 5,18 | 0,53 | 1,49 (0,09 / 0,62 / 0,33 / 0,46) | —/— (—) | —/— / — | 0/0 (0) | 0/7 | 82/542 | 362/418 (0) | 50 | 146 (0) | 2 |
| GLM, degradata | finale | 4,96 | 4,96 | 0,53 | 1,33 (0,01 / 0,52 / 0,35 / 0,46) | —/— (—) | —/— / — | 0/0 (3) | 0/7 | 82/542 | 363/418 (0) | 0 | 104 (0) | 1 |

**Pagine ruotate (72)**

| via, forma | stato | perse % (doc.) | perse % (pag.) | plausibili ‰ | udibile ‰ (R1 / R2 / R3u / R4) | titoli trovati (in più) | note trovate / agganciate | tabelle annunciate (in più) | didascalie | testatine nel flusso | § letti / veri (in più) | $ in più | asterischi in più (note «* ») | pagine non lette |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Apple, pulita | fotografia | 1,82 | 1,82 | 1,64 | 0,82 (0,00 / 0,61 / 0,20 / 0,00) | 12/21 (66) | 48/84 / 6 | 0/0 (0) | 0/0 | 54/69 | 15/33 (0) | 12 | 18 (3) | 0 |
| Apple, pulita | finale | 1,82 | 1,82 | 1,64 | 0,82 (0,00 / 0,61 / 0,20 / 0,00) | 12/21 (66) | 48/84 / 6 | 0/0 (0) | 0/0 | 54/69 | 21/33 (0) | 6 | 18 (3) | 0 |
| GLM, pulita | fotografia | 1,47 | 1,47 | 0,82 | 1,64 (0,00 / 1,53 / 0,10 / 0,00) | 12/21 (63) | 54/84 / 6 | 0/0 (0) | 0/0 | 54/69 | 15/33 (0) | 12 | 63 (3) | 0 |
| GLM, pulita | variante B | 2,75 | 2,75 | 0,41 | 1,33 (0,00 / 1,23 / 0,10 / 0,00) | 12/21 (63) | 54/84 / 9 | 0/0 (0) | 0/0 | 9/69 | 27/33 (0) | 0 | 54 (0) | 0 |
| GLM, pulita | finale | 2,75 | 2,75 | 0,41 | 0,72 (0,00 / 0,61 / 0,10 / 0,00) | 12/21 (63) | 54/84 / 9 | 0/0 (0) | 0/0 | 9/69 | 27/33 (0) | 0 | 18 (0) | 0 |

**Scansioni vere (75 pagine; testo e crocette sulle 14 con la verità)**

| via | stato | perse % | lettere % | inventate | domande ritrovate (su 35) | coppie numero-risposta (su 85) | pagine non lette (contro le righe del lettore) | tabelle annunciate | § letti / veri | $ letti / veri | asterischi letti / veri | note che cominciano con «* » |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| Apple | fotografia | 20,20 | 0,07 | 23 | 31 | 5 | 2 | 0 | 0/0 | 0/0 | 2/1 | 0 |
| Apple | finale | 20,20 | 0,07 | 23 | 31 | 5 | 2 | 4 | 0/0 | 0/0 | 2/1 | 0 |
| GLM | fotografia | 19,84 | 0,04 | 18 | 31 | 7 | 2 | 0 | 0/0 | 0/0 | 0/1 | 0 |
| GLM | variante B | 2,80 | 0,03 | 1 | 35 | 85 | 0 | 0 | 0/0 | 0/0 | 0/1 | 0 |
| GLM | finale | 2,80 | 0,03 | 1 | 35 | 85 | 0 | 5 | 0/0 | 0/0 | 0/1 | 0 |

Lettura della tabella. Via di Apple: tutto come la fotografia salvo tabelle annunciate (0 → 17-18 su 19 sul banco), «§» letti (banco 19
→ 21 su 24, livello B 96 → 358 su 418, 0 in più) e «$» in più (livello B 308 → 46). Via GLM contro la variante B: rumore udibile meglio in
ogni insieme, parole perse uguali o meno, tutto il resto uguale o meglio (pagine non lette sul livello B 2 → 1). Via GLM contro la
fotografia (decisione 23 del maintainer: togliere la guardia stretta): scansioni vere 19,84 → 2,80 per cento di parole perse, parole
inventate 18 → 1; sulle scansioni costruite da 0,2 a 1,3 punti di parole perse in più, in gran parte testatine che non entrano più nel
flusso (il metro della pagina singola le conta come testo), e qualche titolo trovato in meno (banco pulito 31 → 28).


### 44.3 Il segno di paragrafo e i numeri di nota
- **Il censimento** (campo, letture dell'iPad dei 55 libri e livello di testo): 14.826 «§» veri (12.148 davanti a un numero, 758
  doppi), 2 «$» veri (uno in un importo con le migliaia). I «§» veri attaccati al numero sono 59 su più di 8.300, tutti da una a tre
  cifre; quelli davanti a un numero di quattro cifre hanno lo spazio (24).
- **La rete ha trovato due errori nella prima regola** (campo, stato `fin3`): l'edizione in apice davanti all'anno, che GLM scrive come
  formula («$^{3}$1998»: il filtro la porta alla forma canonica dell'apice e la conversione prendeva il dollaro di chiusura, «3§§1998»),
  e il richiamo o l'edizione in apice che Apple legge come dollaro attaccato («$1998», «la causa $8.»). Il conteggio per pagina ne
  vedeva 5 su 4 pagine; il controllo occorrenza per occorrenza contro la verità della pagina (strumento `controllo_par.py`) li ha
  trovati tutti e ha misurato i tipi: dollaro singolo con lo spazio, conversioni confermate +332 e non confermate +0 (Apple), +305 e +1
  (GLM); raddoppiato +106 e +1 (Apple), +121 e +6 (GLM, i casi dell'apice); dollaro singolo attaccato +10 e +6 (Apple).
- **La regola finale** (`LetturaScansioni.segnoDiParagrafo`): «$ N» → «§ N» (dollaro singolo solo se staccato) e «$$ N», «$$N» →
  «§§»; mai dopo una lettera, una cifra o la chiusura di un apice, mai davanti a quattro o più cifre attaccate, mai su un importo
  (migliaia, decimali con la virgola, dollaro dopo il numero). Le 10 conversioni attaccate giuste si perdono (restano «$», come prima).
  Misura finale nella tabella del § 44.2 e qui: occorrenza per occorrenza contro la verità della pagina (`controllo_par.py`, banco, livello B, estensione, stato finale contro la via
  spenta): nessuna pagina in cui i «§» non confermati crescano; i confermati salgono (livello B, via di Apple 39 → 163; via GLM 39-41 →
  152-154).
- **I numeri di nota letti come asterisco: provata e ritirata** (campo). La regola metteva il numero vero «quando certo» (dalla
  sequenza delle note della pagina o dall'unico richiamo senza nota) e altrimenti toglieva l'asterisco. Sul banco i numeri messi dalla
  via di Apple sono stati 4, tutti sbagliati (2, 1, 3 e 5 su pagine con le note 306-310, 22-25, 43 e 462, 39-40): la «sequenza»
  prendeva per numeri di nota gli elenchi dentro le note e le cifre lette male. Togliere l'asterisco, poi, faceva sparire il segno
  d'inizio della nota e la catena fondeva note consecutive (in una pagina quattro note lette come una con tre continuazioni; sul banco,
  via di Apple, forma pulita, note agganciate da 35 a 32). Gli asterischi restano come prima del giro; un numero certo chiede un segnale
  che sulle scansioni oggi non c'è (residuo).

### 44.4 Il sommario fittizio
- **Il caso** (campo, fotografia): due pagine intere di un documento di quesiti delle scansioni vere (536 e 529 parole) finiscono in un
  nodo di sommario, escluso dalla lettura, nelle due vie.
- **La causa** (campo, sulle estrazioni): la regola dei sommari a puntini del tronco comune (ScaboCore,
  `GenericPlugin.isFrontMatterIndex`: almeno tre righe con quattro o più punti di fila) prende per sommario le lacune da completare
  «[.....]». Tolta la copertina restano sommario; tolti i soli puntini (8 pezzi) diventano corpo, note e titoli, lette. Con le stesse
  righe in un PDF col testo l'iPad farebbe lo stesso: la causa non è nel codice del Mac, e il tronco comune non si tocca in questo giro.
- **La proposta** (campo, sui 55 documenti, livello di testo, regioni di testa e di coda): escludere dai puntini da sommario quelli
  chiusi fra parentesi quadre o tonde; delle 109 pagine che oggi sono sommario non ne cambia nessuna, e le due pagine dei quesiti
  tornano lette. Scartata la stretta «puntini seguiti dal numero di pagina» (91 pagine di sommari veri dei codici smetterebbero di
  esserlo: lì i numeri stanno su un'altra riga). Decisione per il maintainer; un giro con le reti dell'iPad.
- **Dopo il giro** (campo): nella via GLM le due pagine si leggono (GLM scrive le lacune con meno puntini); nella via di Apple restano
  non lette (2 pagine, come nella fotografia). Le 11 pagine-sommario del livello B sono sommari veri.
  *[Corretto nel giro «modulo e sommario» (2026-11-21, sera): le due pagine si leggono anche nella via di Apple, § 45.2.]*

### 44.5 Il modulo dell'impaginazione (ramo `feat/modulo-impaginazione-riquadro`, pubblicato, non unito)
- **La correzione** (campo): nel modulo condiviso `ScaboPageStructure` la tela di `HeronPageRenderer.renderPage` ha la misura della
  pagina come si mostra e nessuna traslazione propria (`PDFPage.draw(with:to:)` riporta già il riquadro di ritaglio all'origine e
  ruota); il ritaglio di `RegionCropper.pngData` si prende sulla pagina mostrata. Sulle pagine diritte col riquadro all'origine resa e
  ritaglio identici al byte a prima. La via delle scansioni del Mac ora usa questa resa (la sua copia è tolta): un codice solo per le
  due piattaforme, e le sue letture restano identiche al byte (9.360 su 9.360, tutti gli insiemi, due lettori).
- **Test e prova al contrario** (campo): 6 test nuovi; con i corpi vecchi della resa e del ritaglio falliscono i due della pagina
  spostata e ruotata (15 asserzioni) e passano quelli della pagina diritta.
- **Reti dell'iPad** (campo, iOS 26.5 e 27, contro la build 66): letture senza le risorse visive identiche su 52 volumi su 52; 110
  elementi di prima al loro posto e 1 figura nuova (v39, pagina col riquadro spostato), giudicata contro la pagina: una fotografia con
  la didascalia che prima mancava; giudizio verde con la verità dei posti aggiornata nel laboratorio (111 su 111). Annotazioni ai
  quattro livelli di granularità: verdi. Cure mirate sui documenti di studio: verdi.
- **Il Mac** (campo): lettura migliore sui quattro volumi col riquadro spostato identica al byte senza le risorse, la stessa figura di
  v39 in più; struttura del modulo sul corpus nella tabella qui sotto (cambiano solo pagine col riquadro spostato: 2.940 su 3.035, 0 su
  20.531 diritte).
  | struttura del modulo sul corpus (55 documenti, contro la lettura dell'iPad del libro intero) | prima | dopo |
  |---|---|---|
  | titoli trovati su 9.158 (in più) | 5.186 (10.860) | 6.006 (10.498) |
  | note trovate su 27.254, agganciate | 17.708, 712 | 17.753, 913 |
  | tabelle su 86, didascalie su 12 | 80, 9 | 80, 9 |
  | testatine nel flusso su 33.227 | 15.225 | 11.365 |
  | richiami letti su 24.610 | 14.264 | 14.279 |

  Sui quattro volumi col riquadro spostato (prima → dopo): titoli trovati v06 2 → 292 su 481, v26 12 → 167 su 173, v32 1 → 217 su 250,
  v39 2 → 161 su 182 (in più: 263 → 46, 169 → 51, 338 → 352, 115 → 51); note agganciate v06 0 → 29, v26 0 → 59, v39 0 → 113;
  testatine nel flusso v06 2.481 → 719, v26 1.230 → 185, v32 935 → 54, v39 158 → 6. Peggioramenti piccoli: v32 titoli in più +14, v26
  richiami letti −9, v06 note trovate −1. Oggi la struttura del modulo raggiunge la lettura solo per le risorse visive.
- **Perché non è unito** (revisione indipendente del giro, campo dove detto). D1: le risorse visive già salvate (iPad build 66 o
  prima, letture del Mac registrate col livello delle cure 66) su pagine col riquadro spostato hanno le coordinate della resa vecchia,
  che il ritaglio vecchio compensava; col ritaglio nuovo «Estrai come immagine» e la descrizione della figura prenderebbero una
  regione spostata, e nessuna offerta raggiunge quei libri (sul banco 0 casi: i 110 elementi salvati stanno su pagine diritte; nelle
  librerie vere non misurato). D2: la verità dei posti delle risorse visive del repo non ha la figura nuova di v39, e la rete delle
  generazioni resterebbe rossa. Le due correzioni stanno fuori dal perimetro del giro (livello delle cure e invarianza in ScaboChain,
  offerta in ScaboApp, verità sotto `app/ios/scripts`); le misure per un livello delle cure 67 ci sono già (51 volumi su 52 identici al
  byte ai quattro livelli, le annotazioni al loro posto, cure mirate verdi). D3, latente e non nato qui: sulle pagine ruotate con testo
  le celle di PDFKit e le regioni stanno in spazi diversi (la lettura migliore del Mac non esclude le ruotate, l'iPad sì).

### 44.6 La richiesta classica di Apple (misurata, non accesa)
Misurata col codice finale della via di Apple (Parti 1-4 dentro), stato `cls6` contro `fin6` (campo; la via di Apple di `fin6` e
di quella finale è la stessa: l'ultimo commit tocca solo la via GLM). **Meglio**: parole perse (banco pulito 6,44 → 5,70 per cento col
metro per pagina, degradato 5,67 → 5,19; livello B 5,02 → 4,67 e 4,61 → 4,23; ruotate 1,82 → 1,35; scansioni vere 20,20 → 16,98),
plausibili sbagliate (2,67 → 1,71 per mille), rumore udibile (2,17 → 1,47; 1,83 → 0,97; livello B 1,28 → 0,83 e 1,46 → 0,87; ruotate
0,82 → 0,20), note trovate e agganciate (186 e 35 → 211 e 49), note che cominciano con «* » (40 → 3; livello B 33 → 2), coppie
numero-risposta delle scansioni vere (5 → 57 su 85), «§» letti sulle ruotate (21 → 30 su 33). **Peggio**: testatine nel flusso (banco
63 → 81 e 74 → 81; livello B 341 → 361; ruotate 54 → 57), titoli in più nella forma degradata (91 → 117), «§» letti sul livello B
(358 → 333 e 366 → 336), tabelle annunciate sul banco pulito (18 → 16 su 19, in più 1 → 3), una pagina non letta in più sul livello
B pulito (4 → 5). Non migliora tutto ciò che si sente: non si accende. Proposta al maintainer coi compromessi (referto, decisioni).

### 44.7 Residui
- Numeri di nota letti come asterisco: restano (regola provata e ritirata, § 44.3).
- Sommario fittizio delle pagine di quesiti nella via di Apple: decisione sul tronco comune (§ 44.4). *[Corretto il 2026-11-21, sera:
  § 45.2.]*
- «$» attaccato al numero: resta «$» (10 conversioni giuste perse sul banco, § 44.3); importi col dollaro staccato e senza separatori
  diventerebbero «§» (nessun caso nel corpus, limite dichiarato).
- Il modulo dell'impaginazione: ramo pronto, non unito (D1, D2; D3 latente; § 44.5).
- Il lettore di Apple non è del tutto stabile: una pagina su 2.974 è uscita diversa in una corsa sotto carico e uguale nella ripetizione.
- Tabelle e figure delle scansioni: senza didascalia; una figura senza testo si annuncia in testa alla pagina; 1-3 tabelle in più per
  forma sul banco (sulle pagine con tabelle).
- Il test d'interfaccia della scansione sceglie GLM se installato: a Mac carico (meno di 8 GB liberi) l'app rifiuta, come voluto; il
  test ora lo dice in pochi secondi.

## 45. Giro «modulo e sommario» — il modulo dell'impaginazione unito e il sommario fittizio corretto (21 novembre 2026, sera)

> Decisioni 26-28 di LAYER2 § 12.16. Referto nel laboratorio (`banco_ocr/REFERTO_MODULO_SOMMARIO.md`), misure in
> `banco_ocr/modulo_sommario/misure/`. Etichette come nel resto del documento.

### 45.1 Il modulo dell'impaginazione, unito
- **In main** (campo): la resa della pagina come si mostra del § 44.5, con il livello delle cure 67 e la verità dei posti delle risorse
  visive aggiornata (la figura nuova di v39, pagina 213, giudicata di nuovo contro la pagina: una fotografia con la didascalia, la
  regione coincide coi suoi bordi; nella verità solo posizione, tipo e impronte del posto).
- **Invarianza della cura 67** (campo): cinque forme della lettura, quattro livelli, due generazioni, catture della build 66 contro
  quelle col modulo corretto: 51 volumi del banco su 52 identici (cambia v39, lettura con le risorse visive), i tre documenti della rete
  delle cure mirate identici. Le loro 54 impronte non ricevono l'offerta; v39 e i libri sconosciuti sì.
- **Le risorse visive salvate prima** (campo, rilievo della revisione indipendente): una lettura preparata prima della cura 67 ha i
  riquadri nello spazio della resa di prima; «Estrai come immagine» li ritaglia in quello spazio (il ritaglio di prima, al byte) finché
  la lettura non è rifatta, e anche dopo un ritorno alla lettura precedente; le letture dalla 67 sulla pagina come si mostra.
- **Il Mac** (campo): importando da sé, l'app del Mac trova su v39 la stessa figura (rete della vista del Mac: una sola delle 36 righe
  delle differenze dell'estrattore cambia, quella di v39, con un elemento e un rotore in più).

### 45.2 Il sommario fittizio: prima e dopo
- **La correzione** (campo): nel tronco comune un leader conta solo se non sta subito fra due parentesi dello stesso tipo, quadre o tonde
  (al più con spazi dentro): le lacune da completare delle pagine di quesiti non fanno più di una pagina un sommario.
- **Corpus** (campo, livello di testo, 55 documenti, 11.919 pagine di testa e di coda): pagine-sommario 109 prima e 109 dopo, nessuna
  cambiata; nessuna riga con sole lacune fra parentesi. Catena dell'iPad sul banco (52 volumi, quattro livelli, due generazioni): il
  sommario da solo non cambia nessuna lettura.
- **La rete del banco delle scansioni** (campo; stato finale del giro «migliorie» contro la correzione; 44 corse, sotto sandbox, GLM dalla
  cache): identità al byte su 9.357 letture su 9.360 e 2.974 pagine lette su 2.974; le 3 letture diverse sono del documento di quesiti
  delle scansioni vere, via di Apple. Pagine-sommario su tutte le corse 53 → 51: tolte solo le due pagine di quesiti; i sommari veri
  restano sommari (banco, livello B, estensione).

  | scansioni vere (75 pagine), via | stato | parole perse % | inventate | domande ritrovate (su 35) | pagine non lette |
  |---|---|---|---|---|---|
  | Apple | prima | 20,20 | 23 | 31 | 2 |
  | Apple | dopo | 5,29 | 26 | 34 | 0 |
  | GLM | prima e dopo | 2,80 | 1 | 35 | 0 |

  Banco (185 pagine), livello B con l'estensione (485) e ruotate (72): ogni misura identica prima e dopo. Le 3 parole «inventate» in più
  sono errori del lettore di Apple sulle pagine ora lette (le righe lette dal lettore sono identiche al byte: la catena non aggiunge
  parole). Contro la pagina: le pagine 1 e 4 del documento di quesiti hanno gli stessi segmenti, le pagine 2 e 3 si leggono (598 e 467
  parole, prima 0) nell'ordine della pagina; alcune opzioni dei quesiti restano etichettate come note o titoli (limite già dichiarato).

### 45.3 Residui
- Una lettura del Mac preparata con la cura 67 e aperta su un iPad rimasto alla build 66 ha i riquadri nello spazio nuovo: sulle pagine
  spostate l'iPad vecchio la ritaglierebbe spostata. Per questo l'iPad 67 esce prima del Mac 4.
- Il posto della figura nuova di v39 è giudicato contro la pagina al livello 400 (la verità dei posti); a 600 e 1200 l'annuncio cade al
  confine del blocco che attraversa il salto di pagina, come per ogni risorsa a quelle granularità.
- Le pagine ruotate con testo: righe del testo non ruotate, resa e ritaglio ruotati (difetto latente; nel corpus nessuna pagina ruotata
  nei PDF col testo; l'iPad esclude le ruotate dal riconoscimento).
- Sulle scansioni le opzioni dei quesiti sono a volte etichettate come note o titoli; la richiesta classica di Apple resta spenta
  (decisione 28).
- Limiti della regola dei sommari, dichiarati (rilievo della revisione): contano ancora come leader, come prima, i puntini da
  completare senza parentesi, quelli fra parentesi graffe o a larghezza piena, quelli con due spazi o spazi sottili fra un punto e
  l'altro, e una lacuna spezzata su due righe. Nessun caso nel corpus; tre righe così su una pagina la farebbero ancora sommario.

## 46. Il banco embedding — cercare per significato quello che è stato letto (23 novembre 2026)

> Il capitolo dopo la lettura: modelli di embedding locali per cercare e collegare per significato, al banco e dentro l'app, contro la
> ricerca per parole che l'app ha già, con le scansioni del banco e le vere come ponte fra la qualità della lettura e il richiamo. Report
> completo in `docs/BANCO_EMBEDDING.md`; laboratorio `~/Developer/scabopdf-mac-lab/banco_embedding/`. Stesse regole di questo documento
> (nessun testo dei volumi, etichette di prova, confronti appaiati con l'intervallo).

Per il banco OCR conta soprattutto il livello 5 del report (§ 5). Sul banco delle scansioni (478 pagine, piccolo e facile: domande scritte
vedendo la pagina) gli errori di lettura arrivano alla ricerca solo oltre il 15% di parole perse: allora la pagina esce dai primi dieci per
una domanda a parole proprie su dieci fino a quasi una su quattro (S@10 sul testo letto 0,767-0,864, BM25 0,786) e per una frase su quattro fino
a più di una su tre (0,598-0,720, BM25 0,636). Il significato non ripara le parole perse; alcuni modelli perdono meno di BM25 (numeri
indicativi: coppie pagina-lettura non indipendenti). La rete di significato riconosce le pagine lette male contro la verità (area
0,81-0,94) ma non confrontando fra loro le due letture del Mac (0,48-0,57); le due vie sbagliano per lo più sulle stesse pagine (sulle
132 pagine Spearman fra le loro perdite 0,62-0,72; delle pagine lette male da almeno una, 20 su 30 e 21 su 32 lo sono da tutte e due),
e che sia questa la ragione è dedotto. Cercare sull'immagine della pagina senza leggerla trova fra un terzo e la metà in meno della lettura
con EmbeddingGemma 2 e quasi quanto con Jina Omni, che è solo da banco. (campo, `docs/BANCO_EMBEDDING.md` § 5.)

## 47. Giro «chiusura per la radio» — le frasi non verificate del § 40 (25 novembre 2026)

> Perimetro (decisione del maintainer delle 16:31 del 25 novembre, a giro avviato): **il livello 1 (la lettura delle scansioni dell'app e il metro dei
> blocchi per l'ascolto) è rimandato per intero alle build nuove**; si fanno le otto frasi del § 40 rimaste «non verificate» (qui), i completamenti degli
> embedding (`docs/BANCO_EMBEDDING.md` § 11) e, dei tempi e dell'energia, solo ciò che non dipende dall'app (Surya, Granite, GLM a piena precisione e i
> modelli di embedding). Le frasi sull'app restano quindi quelle del § 40, misurate prima delle migliorie dei § 44-45. Metodo fissato prima delle corse
> (`METODO.md` del laboratorio `~/Developer/scabopdf-mac-lab/banco_ocr/chiusura_radio/`, sha256 `b3b3c346…`), ogni scostamento in
> `registri/DEVIAZIONI.md`; stesse versioni e revisioni dei giri precedenti. Novità viste nel check-up e non misurate: docling 2.152.0,
> transformers 5.24.1, pesi INDRA di Marker `a04fa100` del 24 novembre (fonte: PyPI e API di Hugging Face, 25 novembre).

**Frase 25 — Surya contro Xiaomi-OCR-0 alla cieca: CONFERMATA** (campo). Sei pagine nuove del livello B, fissate con l'impronta prima di leggere le uscite (tre
coi richiami di nota in apice, tre qualsiasi, almeno 250 parole), le uscite divise in blocchi coi tipi come nel giro 2 (Xiaomi qui nella forma Q8), un giudice
nuovo che vede la pagina e due uscite anonime: **Surya scelta 5 volte su 6** (3 nette, 2 lievi), Xiaomi 1 (netta). Le tre pagine coi richiami sono tutte di
Surya: Xiaomi scrive i numeri delle note come formule (fino a 5 in una pagina) e in nessuna delle tre le dà come note. La pagina vinta da Xiaomi è un indice stampato,
dove Surya mette tutto in un blocco «tabella» e mescola le due colonne. Nel giro 2 era 5 su 6 (§ 22). Grezzi `semantica/cieca25/`, chiavi `semantica_chiavi/`;
script `fascicoli_25.py`.

**Frase 27 — peso e velocità del modello d'impaginazione nuovo: CONFERMATA** (campo il peso; la velocità è la misura del § 37, fonte: questo documento). Su disco egret-large in Core ML pesa 119,7 MiB (125,6 milioni di byte),
quello dell'app 164,1 MiB (172,1 milioni). La velocità è quella misurata a Mac libero nella notte del 19-20 novembre, 32 millesimi di secondo a pagina (T29,
§ 37; non rifatta qui): meno di un ventesimo di secondo.

**Frase 12 — MiniCPM-OCR sulle pagine dense: CORRETTA** (campo; metro per pagina, scansione pulita, 463 pagine nuove del livello B e dell'estensione con
la verità, stesso motore e stesso comando di GLM Q8). MiniCPM perde **8,1 parole su cento contro 2,6 di GLM** (+5,5 punti [+3,7; +7,5]; pesato sul corpus 6,7
[5,0; 8,8] contro 3,0 [2,3; 3,9], +3,6 [+1,7; +5,9]): tre volte di più, o due pesando sul corpus, non cinque. Le perdite stanno sulle pagine con molte note
(26,0 contro 1,6 per cento, 46 pagine) e sulle dense (11,1 contro 2,9, 128 pagine): 26 pagine perdono almeno il 40 per cento delle parole (15 sono dense),
con GLM 4. Non è la densità in sé: sulle pagine dense a due colonne MiniCPM perde meno di GLM grezzo (2,3 contro 5,1, 38 pagine). Degradata non misurata
(tempo). Grezzi `uscite/{b,e}/pulita_300/minicpm/`, script `numeri_cr.py`, `frasi_12_19.py`, `situazioni_cr.py`.

**Frase 19 — Marker: SMENTITA** (campo; stesse 463 pagine, sette lettori misurati su tutte). Marker non è ultimo: perde 2,3 parole su cento (pesato 2,7 [2,5; 2,9]) ed è
**terzo** dopo Surya (0,3) e Xiaomi-OCR-0 Q8 (1,9), pari a GLM grezzo (−0,2 [−0,9; +0,3]) e meglio delle righe di Apple (−0,8 [−1,0; −0,5]); nessuna pagina oltre il 40 per cento.
L'ultimo posto del banco veniva da **un solo documento di 19 pagine per il quale non dà uscita** (l'81 per cento della sua perdita; senza, 2,7 per cento; `misure/marker_banco.json`):
il difetto vero è quello, un documento intero perso in silenzio. E sulle glosse non «sale»: quarto su sette (2,8 per cento, 62 pagine). Sulle stesse 463 pagine, degradata, 2,5 per cento. Script `frasi_12_19.py`, `situazioni_cr.py` (anche la classifica per situazione sul livello B intero, dieci lettori, col banco dentro).

**Frase 40 — egret nella via dell'app: CONFERMATA** (campo; codice di `bc6605a`, stesse letture con `--modello-impaginazione` egret-large contro Heron, testo di GLM dalla
cache; banco 139 pagine misurate, livello B ed estensione 463). Parole perse: differenza egret meno Heron fra −0,12 e +0,17 punti in tutte e otto le configurazioni, ogni
intervallo contiene lo zero; scansioni vere uguali (5,29 e 2,80 per cento). Sul banco: titoli trovati +1 su 80; note trovate, pulita, 186 → 185 (Apple) e **205 → 195 (GLM)**, degradata 199 → 200 e **210 → 201**; note
agganciate, pulita, 35 → 27 e 65 → 54; tabelle uguali, testatine nel flusso 63 → 64 (Apple) e 40 → 40 (GLM). Il modello migliore nella struttura (§ 30) nella via dell'app non rende:
con GLM le note diminuiscono di una decina. Misure `misure/egret_contro_heron.json`, stati `som2` e `cr_egret`.

**Frase 7 — le tabelle nella catena delle scansioni: CORRETTA, e in peggio** (campo; codice di `bc6605a`, tutte e due le vie). Il «17-18
su 19» del § 44 veniva da un solo campione di 20 pagine di un volume. Le tabelle vere del corpus sono poche: 86 giudicate sull'iPad più 9 trovate guardando 27 pagine candidate
(6 con tabelle vere; le altre elenchi di abbreviazioni, indici e sommari) dove solo altri modelli ne vedevano: 95. Le 94 misurate (banco 19, B 2, E 5, le 28 pagine nuove 68) differiscono di una perché la
verità per pagina del banco ne conta 19 e la lettura del volume 20. Per non giudicare pagine da sole (la catena usa le pagine vicine: il PDF col testo
di una pagina sola ne annuncia 31 su 68, `misure/tabelle_pagina_sola.json`) ho costruito 13 estratti contigui di tre volumi (168 pagine, 69 tabelle su 29 pagine, con cinque pagine prima e cinque dopo): l'iPad,
sul PDF col testo, ne annuncia 58 su 69; **la via di Apple sulle scansioni 24 su 69 (35 per cento [20; 51]) pulite e 16 su 69 (23 [11; 37]) degradate, la via GLM 22 su 69 (32 [15; 49]) pulite**
(degradata non misurata con GLM sugli estratti; sulle 28 pagine da sole: 21 su 68, e 22 su 68 con Apple), zero annunci in più
sulle 139 pagine senza tabelle (nessuno nelle due vie; l'iPad sul PDF col testo 1). Il modello le vede (63 su 69, e tutte superano la stretta del § 44: larghe almeno un quarto della pagina, almeno due righe dentro): **le perde la guardia
della catena** (63 → 24 con Apple, 63 → 22 con GLM). Che sia la guardia sul testo che l'app non legge per scelta (nei codici la catena chiama glosse le colonne) è dedotto: il referto della catena non scrive
l'esito per regione. Proposta, senza correggere: scrivere l'esito della guardia per regione nel referto e provare la guardia sulle scansioni dei codici. Grezzi `uscite/x/`,
`uscite/tab/`, script `tabelle_x.py`, `tabelle_passi.py`, `tabelle_cr.py`.

**Il metodo nuovo dell'energia** (campo). La telemetria della batteria che i giri precedenti leggevano ogni secondo (`SystemLoad`) si aggiorna **una volta al
minuto**: le misure brevi leggevano un valore fermo, ed è la ragione delle due misure che nel banco embedding «non tornavano». Qui gli accumulatori della stessa
telemetria (`AccumulatedSystemLoad` e `SystemLoadAccumulatorCount`, un campione al secondo): potenza media esatta di ogni finestra da 60 secondi; energia di una corsa fra la
pubblicazione prima e quella dopo, meno il riposo. Serie a Mac libero (indicazione del maintainer delle 21:4x del 25: libero da subito) e collegato, dalle 21:44 (primo riposo finito alle 21:55) alle 04:50,
nessun'altra corsa: riposo di 4 minuti prima e dopo ogni serie (e in mezzo per gli embedding), base della serie = media dei suoi riposi (due per l'OCR, quattro per gli embedding); due passate a ordine invertito; sonda
leggera (una lettura ogni 5 secondi). Riposi da 2,0 a 3,6 W (più bassi dei 4,3-7,5 W dei giri precedenti, che misuravano con una sonda pesante): fra due riposi della stessa serie fino a
1,5 W (un riposo in mezzo agli embedding), fra le due passate circa 1 W; sui 40-60 W della scheda grafica vale al più il 4 per cento, sui 12-18 W del motore neurale fino a un decimo. Prima di 14 misure la serie ha atteso che il carico
scendesse sotto 1,5 (una volta per un processo di sistema al 58 per cento). Grezzi `misure/notte/`, script `serie_notte.py`, `misura_emb.py`, `energia.py`, risultato `misure/energia_notte.json`.

**Frase 29 — energia di Surya, Granite e GLM a piena precisione: CORRETTA** (campo; 60 pagine scansionate pulite del banco, energia e tempo per pagina = corsa di 60 pagine meno
corsa di una pagina, diviso 59; le due passate; solo la scansione pulita, la degradata non misurata):

| lettore | secondi a pagina | energia sopra il riposo a pagina | potenza nelle finestre piene | prima (§ 16, T7: pulita e degradata) |
|---|---|---|---|---|
| Granite Docling | 4,18 e 4,17 | 167 e 168 J | 42-45 W | 131-143 J |
| Surya 2.5 | 3,93 e 3,94 | 210 e 211 J | 55-59 W | 190-195 J |
| GLM-OCR a piena precisione | 13,24 e 13,21 | 496 e 493 J | 38-44 W | 330-372 J |

Le due passate coincidono entro l'1 per cento. L'ordine resta, i numeri crescono: Granite 170 J a pagina, Surya 210, GLM a piena precisione 500 (da 1,1 a 1,5 volte il valore di
prima: Surya 1,1, Granite 1,2, GLM a piena precisione 1,5, pulita contro pulita; *corretto il 28 novembre, sera*: prima qui «da 1,3 a 1,5», che valeva
solo per GLM; conto della revisione indipendente dei documenti del giro «chiusura, misure e correttore», STORICO_MISURE § 7). Le misure di prima venivano dal valore istantaneo fermo per un minuto (dedotto).

**Frase 30 — qualità contro tempo: CORRETTA per Surya, CONFERMATA per GLM** (campo per i tempi di questa notte e per le parole perse del banco, 179 pagine; il tempo della via di Apple,
0,28 secondi a pagina, è quello del § 37). Ogni secondo in più rispetto al lettore di Apple recupera **0,78 punti** di parole perse con Surya (righe di Apple 4,15 per cento, Surya 1,31,
3,9 secondi a pagina) e **0,15** con GLM a piena precisione (2,22 per cento, 13,2 secondi); prima 0,69 e 0,15-0,18 (T18, con altre basi: parole perse e tempi del giro 1; il confronto non è omogeneo).

**Che cosa resta di questo giro** (campo): il livello 1 per intero (lettura delle scansioni dell'app, metro dei blocchi già scritto e provato su 16 casi, `strumenti/blocchi.py`), l'elenco
unico delle frasi per la trasmissione (dipende dall'app), la via GLM dell'app nella serie d'energia (esclusa dal maintainer), Xiaomi fp16 contro Q8 e l'ordine di lettura per tutte le
coppie (facoltativi, non fatti), MiniCPM e GLM sulla degradata degli estratti delle tabelle, i pesi nuovi di Marker. Difetto trovato e proposto, non corretto: la guardia delle risorse visive
scarta quasi due tabelle su tre di quelle che il modello vede sulle scansioni (frase 7).

## 48. Giro «scansioni, ricerca e build» — le scansioni del Mac montate sulle regioni di Heron, la guardia delle tabelle, Xiaomi (28 novembre 2026)

> Codice misurato: ramo `feat/scansioni-mac`, officina del Mac compilata a ogni commit (`giro_scansioni_ricerca_build_20261128/officine/<data>_<commit>_mac4+`:
> il codice discende dalla build 4 del Mac, «+» = non ancora caricato). I nomi delle cartelle del laboratorio portano gli hash di prima della riscrittura del
> ramo (fatta per il controllo del testo dei volumi; corrispondenze in `registri/corrispondenza_hash_scansioni.txt` e
> `registri/corrispondenza_hash_scansioni_riscrittura_1450.txt`): `a688328` → `da53d1e`, `b3017e4` → `bd0a3c7`, `2bdba4d` → `cff16db`, `8aba576` →
> `fdbf30e`, `965c233` → `d07eb23`, con lo stesso codice (cambiano righe di commento). Le misure di `8aba576` sono quelle della regola delle colonne;
> dopo vengono tre correzioni chieste dalle revisioni indipendenti (`d339b2b`: glosse dentro una tabella non classificate, filetti contati dal primo
> pixel scuro; `0b7d62c` e `b978628`: il titolo corto accanto a una glossa diventata corpo resta a sé, solo nelle regioni di titolo di Heron), misurate
> col codice di main il 28 pomeriggio, sotto via libera del maintainer (in fondo al paragrafo). Strumenti: `migliorie/strumenti/misure_m.py` (`a47ed856…`), `vere_m.py`
> (`ea517fb6…`), `tabella_m.py` (`94f546ed…`), `globale/strumenti/rumore.py` (`c8bb2d90…`), metro dei blocchi `chiusura_radio/strumenti/blocchi.py`
> (`6fc24db9…`, prova del metro: 16 casi su 16) col pilota `giro_scansioni_ricerca_build_20261128/strumenti/blocchi_stati.py` (`f17963ca…`), estratti delle
> tabelle `guardia_per_regione.py` (`623a5775…`), stima pesata `pesata_corpus.py` (`3b4cfd56…`, uscita `misure/20261128_pesata_corpus_spente_8aba576.txt`),
> metro dei blocchi per un lettore solo `blocchi_lettore.py` (`afbc17f6…`, uscita `misure/20261128_blocchi/xiaomi_965c233_pulita.txt`); python con PyMuPDF 1.27.2.3. Materiale: banco del giro 1
> (`banco/MANIFESTO.json` `0e7feec2…`), livello B (`e08a5589…`), estensione (`386a9507…`), ruotate e scansioni vere del giro globale, 13 estratti delle tabelle
> del § 47 (`MANIFESTO_X.json` `bbbb2ae6…`). Testo di GLM dalla cache copiata del giro «migliorie» (le copie in `cache_glm/`), testo di Xiaomi dalla sua cache
> di questo giro. Uscite in cartelle nuove per stato (`uscite/<stato>/`), mai sovrascritte; misure in `banco_ocr/migliorie/misure/<stato>/`.

**La guardia delle risorse visive, regione per regione** (campo; officina `b3017e4` con l'uscita nuova `<stem>.guardia.json`, 13 estratti). Delle 63 tabelle che il
modello vede, la guardia ne scartava 34 con Apple e 38 con GLM per «marcatori di nota», 3 e 1 per «testo non letto», 2 e 2 per «blocco certo». La deduzione del § 47
(testo che l'app non legge per scelta) **non è la causa principale**. La causa: sulle scansioni la guardia non ha il conteggio dei disegni della pagina (la pagina è
un'immagine), quindi la regola della griglia non vale, e le righe di una tabella che cominciano con un numero sembrano note. Secondo ostacolo: la catena stessa
classifica come note le righe di tabella che cominciano con un numero (un difetto della lettura: righe di tabella lette fra le note). **Non è la stessa causa delle
glosse finte** (quelle sono righe a corpo di nota fuori dalla colonna stimata, sotto).

**Le tre migliorie** (campo), tutte nel punto d'innesto del Mac (`ChainGraft`, dopo la classificazione e prima dell'aggancio delle note), senza scrivere testo e senza
righe nuove verso l'iPad; ciascuna si spegne nel laboratorio (`--senza griglia,colonne,righetabella`):
- *griglia*: i filetti delle tabelle contati sull'immagine dentro la regione «tabella» di Heron (righe e colonne scure lunghe almeno tre decimi della regione, buchi di al più 2
  pixel, soglia del grigio 200, misurata: con 128 la degradata non ne trovava) e passati alla guardia come i disegni del PDF col testo;
- *righe di tabella*: una «nota» le cui righe stanno dentro una tabella ammessa diventa NON CLASSIFICATA (letta al suo posto dopo l'annuncio, senza
  introduzione, fuori dalle note). Prima prova: CORPO. La rete l'ha bocciata: le righe si univano col corpo vicino anche fra le pagine, e sul documento delle tabelle
  del banco (GLM, pulita) le tabelle annunciate scendevano da 17 a 2 su 19, tutti gli annunci in testa a una pagina;
- *colonne*: una «glossa» le cui righe stanno dentro regioni di Heron larghe almeno un terzo della pagina diventa CORPO (NOTA se la maggior parte delle righe sta in
  regioni «footnote» di Heron: scatta su due pagine del banco, misure identiche; NON CLASSIFICATA se sta in una tabella ammessa, da `d339b2b`). La catena fa glossa solo di una riga a corpo di nota fuori dalla
  colonna del corpo stimata; sulle pagine a due colonne la seconda colonna resta fuori. Al banco l'82 per cento delle parole fuori dalla lettura della via delle
  scansioni erano glosse finte (stima del giro non ritrovata in un'uscita salvata: *non verificato*; la T8 dà, per le righe fuori dalla
  lettura, 4,13 dei 6,44 punti persi con Apple, il 64 per cento, e 4,20 dei 5,64 con GLM, il 74 per cento).

**Prima e dopo** (campo; «prima» = stato `20261128_2bdba4d_mac4+_spente`, le tre migliorie spente; «dopo» = `20261128_8aba576_mac4+_regioni`, cioè `fdbf30e`). Con le migliorie spente
la via delle scansioni è identica a prima: 9.354 letture su 9.360 e 2.972 pagine su 2.974 identiche a `som2` (le due pagine diverse, Apple degradata, cambiano già
nelle righe grezze del lettore di Apple: instabilità del lettore sotto carico, non delle migliorie).

| | Apple pulita | Apple degradata | GLM pulita | GLM degradata |
|---|---|---|---|---|
| parole perse, banco (documento) | 5,58 → 1,57 | 4,71 → 1,46 | 5,34 → 1,33 | 4,93 → 1,38 |
| parole perse, livello B con l'estensione | 5,02 → 2,05 | 4,61 → 2,10 | 5,40 → 2,52 | 4,96 → 2,58 |
| idem, pesate sul corpus (metodo del § 35) | 7,08 → 1,84 (−5,2 [−7,0; −3,6]) | 6,44 → 2,00 (−4,4 [−6,1; −2,9]) | 8,14 → 3,07 (−5,1 [−6,8; −3,4]) | 7,16 → 2,99 (−4,2 [−5,8; −2,7]) |
| parole perse, ruotate | 1,82 → 1,03 | — | 2,75 → 1,94 | — |
| parole perse, scansioni vere | 5,29 → 5,29 | — | 2,80 → 2,80 | — |
| note trovate / agganciate, banco | 186 / 35 → 186 / 35 | 199 / 23 → 199 / 23 | 205 / 65 → 205 / 65 | 210 / 54 → 210 / 54 |
| tabelle, banco (su 19) | 18 → 19 | 17 → 17 | 17 → 17 | 17 → 17 |
| tabelle, 13 estratti (su 69; § 47: 24, 16, 22) | 24 → 55 | 16 → 51 | 22 → 51 | non misurata |
| tabelle annunciate, scansioni vere (nessuna verità) | 4 → 13 | — | 5 → 16 | — |
| metro dei blocchi, banco: difetti | 802 → 810 | 735 → 751 | 730 → 730 | 775 → 781 |
| metro dei blocchi, banco: false note | 86 → 86 | 79 → 79 | 65 → 57 | 87 → 78 |

*Corretto il 1° dicembre* (revisione globale, § 52.9): lo strumento delle stime pesate contava come perse le parole lette male delle pagine senza
parole perse; con lo strumento corretto la riga «pesate sul corpus» diventa 7,06 → 1,82 (−5,24 [−7,02; −3,56]), 6,42 → 1,98 (−4,44 [−6,08; −2,91]),
8,13 → 3,06 (−5,07 [−6,84; −3,41]), 7,15 → 2,99 (−4,17 [−5,78; −2,67]) (campo): differenze invariate al decimo.

Le tabelle degli estratti sono contate, come nel § 47, sulla pagina della regione accettata dalla guardia. Contate sulla pagina dove l'annuncio si sente
sono 53, 47 e 49 (Apple pulita, Apple degradata, GLM pulita; ricontate dalla revisione indipendente): 6, 5 e 5 annunci cadono una pagina prima, sulle tabelle
che continuano da una pagina all'altra; e gli annunci impilati (due o più «Tabella» di fila prima di un solo blocco di testo) passano da 1, 1 e 3 punti a 7, 6 e
8 (16, 12 e 25 annunci). Prima quelle tabelle non si annunciavano: non è un peggioramento, ma è un difetto d'ascolto nuovo, che toccherebbe la guardia
condivisa (un annuncio solo, col numero delle tabelle: un giro suo).

Le stime pesate «prima» non sono quelle del § 35.1 (Apple 7,13, GLM 6,78): là il codice della fotografia, con GLM con la guardia stretta; qui il codice di
oggi con le migliorie spente (confronto non omogeneo con quello del § 35). Sugli estratti nessuna tabella in più sulle pagine con tabelle; sulle pagine che la verità del § 47
dà senza tabelle, 3 (Apple) e 5 (GLM) annunci: tabelle vere di continuazione, giudicate contro la pagina (la verità del § 47 è incompleta lì).

**Le salite, giudicate una per una** (campo). *Rumore udibile* (livello B, Apple pulita 1,28 → 1,46 per mille): tutte le parole in più stanno su pagine dove l'innesto
ha reso leggibile testo prima taciuto; 24 delle 35 sono una ripetizione vera della pagina (la nota di un codice riporta il testo previgente, uguale al comma del corpo),
le altre il rumore del lettore sul testo ritrovato. *Testatine nel flusso* (+3..+5 sul livello B): sono l'ultima riga della seconda colonna in fondo alla pagina, ora letta;
le righe di testatina vere stanno in nodi che non cambiano (il metro conta ogni riga di due parole nella fascia dell'8 per cento). *Tabelle in più*: tabelle vere che la
verità di B ed E non conta (viste contro la pagina) e, sul banco, una tabella vera della pagina 15 annunciata a fine pagina 14, come già prima (annunci su una pagina
precedente alla loro: 2, 6 e 3 prima e dopo). *Metro dei blocchi*: qualche blocco spezzato e fuso in più (Apple degradata +14 spezzati, +5 fusioni), sul testo ritrovato
e dove una nota della seconda colonna, ora corpo, si unisce al corpo vicino; con GLM le false note calano (le righe di tabella non sono più note).

**Restringere la regola delle colonne: tre prove, tutte peggio** (campo; banco, metro dei blocchi, difetti per Apple pulita, Apple degradata, GLM pulita, GLM degradata):
corpo 810, 751, 730, 781; tutto nota (officina `20261128_fb2aa87_mac4+`) 839, 775, 759, 803, con false note da +11 a +14 (testo che la verità chiama corpo); nota
quando il corpo stimato è più vicino a quello delle note della pagina (officina `20261128_6259ee8_mac4+`) 837, 775, 757, 803 (sulle scansioni anche il testo a corpo pieno ha un corpo stimato da nota: su una pagina di codice
note 6,5, testo 8,0, e le glosse finte tutte 6,5); non classificata (provata senza commit) 836, 781, 761, 819 (meno fusioni, molti più paragrafi spezzati fra le due
colonne). Le parole perse scendono uguali in tutte. Resta il corpo: la variante che costa meno (le varianti non sono nella storia pubblicata del ramo).

**I residui per chi ascolta, contati uno per uno** (campo, revisione indipendente, metro dei blocchi sul banco): ogni blocco spezzato o interrotto nuovo divide un
testo che nello stato spento si perdeva in parte o del tutto; un solo testo già diviso in due blocchi ora è in tre; uno o due titoli per configurazione, sempre
nel codice a due colonne del banco, prima erano un blocco a sé (letto come testo, non annunciato come titolo) e ora stanno in un blocco insieme al testo
ritrovato: solo qui qualcosa che prima si sentiva separato ora si sente peggio. Il rumore udibile e gli asterischi in più su B ed E salgono solo
con Apple e solo sulle pagine col testo ritrovato (+35 e +20 segni udibili, +7 e +11 asterischi); con GLM no. In cambio circa 2.000-2.500 parole vere in più
per configurazione sul banco. Il giudizio per la decisione 24 e la domanda al maintainer stanno nella decisione 30 (LAYER2 § 12.16).

**Dove passa il confine fra collante e catena** (dedotto dalle misure). Il collante del laboratorio, che tiene il testo sulle regioni e i tipi di Heron, perde un
quinto delle parole che perde la catena ma lega le note peggio (17 contro 35, § 33). Nell'app la catena resta padrona di tutto ciò che fa bene (classificazione,
titoli, aggancio delle note, continuità del corpo); Heron decide solo due cose, dove la catena sbaglia e lui no: che una «glossa» è una colonna, e che una «nota» è una
riga di tabella. Il testo resta quello del lettore. Vale per tutti i lettori della via delle scansioni (Apple, GLM, Xiaomi): l'innesto non dipende dal lettore.

**Xiaomi-OCR-0 nel motore dell'app** (campo salvo dove detto). *Fonte*: scheda ufficiale `xiaomi-research/Xiaomi-OCR-0` su Hugging Face, revisione `bbd8cf8d`
(29 ottobre 2026), licenza apache-2.0, `model.safetensors` con impronta LFS `d4551e9f…`; nessun GGUF ufficiale di Xiaomi né di ggml-org (i GGUF trovati sono della
comunità e non si usano). *Motore*: il llama.cpp dell'app (b11429) non carica la conversione del 19 novembre (convertitore v1.0.0, che fonde due tensori: «tensor
'blk.0.ssm_beta.weight' not found»); riconvertito dai pesi ufficiali col convertitore del tag b11429 (commit `d8123504…`): testo Q8_0 `3bd7f5a2…`, proiettore f16
`3461266a…`. GLM non cambia motore, quindi non va rimisurato. Sonda su due pagine del banco: una identica al carattere al testo del banco, l'altra 0,998 di parole
uguali; 6,4 e 8,6 secondi a pagina col caricamento; picco del processo 2,07 GB. *Protezioni*: il filtro della notazione di GLM più la forma di Xiaomi (`\( \)` e
`\[ \]`, `<nl>`, i segni OTSL delle tabelle); la protezione dalle righe ripetute di GLM e, solo per Xiaomi, quella dai **blocchi** ripetuti di fila (`d07eb23`):
misurato, Xiaomi quando si incanta riscrive di fila un intero blocco, fino alla pagina intera (una pagina ruotata due volte: 21 righe e poi le stesse 21), e la
protezione di GLM guarda solo la riga precedente. Sulle ruotate il rumore udibile passa da 32,12 a 0,10 per mille (la protezione); le parole perse da 2,62 a 1,82
vengono in buona parte dall'innesto, entrato fra i due stati (GLM, col solo innesto, scende da 2,75 a 1,94).

*Numeri* (codice con la protezione dei blocchi, `965c233` del laboratorio = `d07eb23`, forma pulita, testo da cache; misurati con gli stessi strumenti attraverso uno stato di soli
collegamenti dove Xiaomi prende il posto di GLM, `strumenti/stato_xiaomi_come_glm.sh` `23d5e944…`; a confronto GLM e Apple del codice finale):

| | Xiaomi | GLM |
|---|---|---|
| parole perse, banco | 1,13 | 1,33 |
| parole perse, livello B con l'estensione | 1,92 | 2,52 |
| parole perse, ruotate | 1,82 | 1,94 |
| scansioni vere: parole perse, lettere sbagliate, parole inventate | 2,29; 0,01; 6 | 2,80; 0,03; 1 |
| rumore udibile, banco (per mille) | 0,59 | 1,48 |
| rumore udibile, livello B con l'estensione | 0,54 | 1,44 |
| parole plausibili inventate, banco (per mille) | 0,36 | 0,29 |
| note trovate / agganciate, banco | 203 / 69 | 205 / 65 |
| tabelle, banco (su 19) / 13 estratti (su 69) | 15 / 52 | 17 / 51 |
| metro dei blocchi, banco: false note / difetti | 112 / 801 | 57 / 730 |

Xiaomi perde meno parole e fa molto meno rumore, ma il metro dei blocchi gli trova più false note e più difetti di GLM: 52 delle 112 false note stanno su
due pagine d'indice, dove Xiaomi legge come note molte righe brevi e le altre letture non danno nulla; sul resto del banco sono 60 contro 57 (revisione
indipendente). Sulle tabelle del banco è un poco indietro. La voce provvisoria del catalogo dice ora questi numeri e questo difetto, con la dimensione della conversione per il
motore dell'app (1.038.579.744 byte; `83abb6c` e `ee794ed`, rilievi delle revisioni: dava la dimensione e i numeri della conversione del 19 novembre). La sonda
dei tempi (6,4 e 8,6 secondi a pagina, picco 2,07 GB) è stata fatta col codice di `e6b2cdf` più il lavoro poi entrato in `a688328` (oggi `da53d1e`), su due
pagine, col caricamento, a Mac non fermo. La degradata e i tempi a Mac fermo sono in fondo al paragrafo. La proposta per il maintainer è nel referto del giro e nella decisione 32: Xiaomi resta provvisorio, GLM resta il
lettore preimpostato.

**Il codice di main** (campo; `5ef516d`, cioè `b978628` più i rami della ricerca e dei documenti, che non toccano la via delle scansioni; officina
`20261128_5ef516d_mac4+`, compilata dalla coda alle 15:56 del 28 novembre; sotto via libera del maintainer, col Mac non usato da altri; uscite in
`uscite/20261128_vialibera_5ef516d/` e negli stati `20261128_5ef516d_mac4+_*`; strumenti con le impronte di sopra, più `differenze_letture.py`
`661daae8…` e `stato_xiaomi_degradata_come_glm.sh` `7ca66bdc…`). A confronto con `8aba576` (oggi `fdbf30e`):

- **Identità** (`identita_uscite.py` `10937143…`): 2.336 letture su 2.379 identiche. Le 43 diverse cambiano il ruolo di 1.933 parole, da corpo
  a non classificate; ogni parte che cambia ha il suo contatore nell'innesto: 193 glosse dentro una tabella (`d339b2b`) e 27 titoli corti tenuti a
  sé (`b978628`). Le parole restano le stesse e nello stesso ordine salvo 11, una per lettura (`differenze_letture.py`): in 2 letture, sulla forma
  degradata del documento delle tabelle del banco, cade una tabella annunciata per errore, con Apple e con GLM (i filetti contati dal primo pixel
  scuro, `d339b2b`); in 8 letture di Apple l'annuncio di una tabella cambia posto (in un estratto passa alla pagina dopo); in 1 cambia posto una parola
  del corpo. Le ultime due cose le ha contate la revisione indipendente dei documenti di chiusura, con un'analisi di soli ruoli e posizioni, che ha
  ricontato anche le tabelle sentite sulla pagina giusta e gli annunci impilati sugli estratti: identici. Nessun'altra differenza.
- **Banco, livello B con l'estensione, ruotate, scansioni vere**: parole perse, rumore, note trovate e agganciate, titoli e testatine identici su
  tutte le vie; sulla degradata del banco le tabelle in più scendono da 3 a 2, con Apple e con GLM.
- **Metro dei blocchi**: difetti identici (810, 751, 730, 781). Le fusioni di due unità diverse in un blocco scendono da 33, 38, 29, 31 a 29, 34,
  27, 27: sono i titoli corti, non più fusi col corpo. Con la via della build 4 erano 30, 33, 26, 25: rispetto a quella, una scende di uno e tre
  salgono di uno o due. Nessun'altra voce cambia.
- **Estratti delle tabelle** (su 69; nessuna in più sulle pagine con tabelle): Apple pulita 55, Apple degradata 51, GLM pulita 51, Xiaomi pulita 52,
  Xiaomi degradata 48.

Esito per la decisione 30: nessuna regressione, e la regola delle colonne resta accesa nella build 5 del Mac.

**Xiaomi sulla degradata** (campo; lettore vivo, stessa conversione e stesso motore di sopra; stato di misura di soli collegamenti
`20261128_5ef516d_mac4+_xiaomi_degradata_come_glm`; banco, 185 pagine; GLM e Apple dello stesso codice):

| | Xiaomi degradata | Xiaomi pulita | GLM degradata | Apple degradata |
|---|---|---|---|---|
| parole perse (per cento) | 1,23 | 1,13 | 1,38 | 1,46 |
| rumore udibile (per mille) | 0,53 | 0,59 | 1,31 | 1,86 |
| note trovate / agganciate | 206 / 54 | 203 / 69 | 210 / 54 | 199 / 23 |
| tabelle riconosciute su 19 / in più | 16 / 3 | 15 / 5 | 17 / 2 | 17 / 2 |
| titoli trovati su 80 / in più | 29 / 123 | 29 / 113 | 28 / 131 | 31 / 91 |

**I tempi a Mac fermo** (campo; 28 novembre 15:56-16:10, alimentazione collegata dalle 15:57, carico all'inizio 2,3; tre estratti delle tabelle,
41 pagine della forma pulita; lettori vivi senza cache, officina sotto `sandbox-exec`, `/usr/bin/time -l` per il picco della memoria; uscite in
`uscite/20261128_vialibera_5ef516d/B1_tempi/`):

| | secondi a pagina | per estratto | prima pagina | picco di memoria |
|---|---|---|---|---|
| Xiaomi | 7,95 | da 7,7 a 8,3 | da 7,7 a 8,6 | da 2,09 a 2,24 GB |
| GLM | 11,78 | da 11,4 a 12,2 | da 11,8 a 12,4 | da 2,56 a 2,74 GB |
| Apple | 0,36 | da 0,33 a 0,38 | da 0,4 a 0,5 | da 0,54 a 0,58 GB |

La prima pagina non costa più delle altre: il caricamento del modello pesa poco sul totale. La voce provvisoria del catalogo («da 6 a 9 secondi a
pagina») resta giusta; la frase dei lettori dell'app per GLM («circa undici secondi a pagina») sta un poco sotto la misura di oggi.

**Un passo fermo** (campo). Nella coda, sugli estratti, una lettura di Apple (Vision) non è mai tornata. L'officina è rimasta 88 minuti in attesa
senza lavorare (3 secondi di processore), mentre in un altro processo Xiaomi leggeva dal vivo la degradata. Fermato quel processo, l'estratto è stato
rifatto in uno stato nuovo (`20261128_5ef516d_mac4+_xiaomi_ripresa`): 5 secondi, con una lettura identica a quella dello stesso estratto col codice
`965c233`; le altre 12 letture rifatte sono identiche a quelle della coda. Nell'app la stessa attesa (`LetturaScansioni.attendi`) non ha un tempo massimo (dedotto dal codice): la proposta è
nel referto del giro.

## 49. Giro «chiusura, misure e correttore» — le misure sulle build 68 e 5 (28-29 novembre 2026)

> Codice misurato: la via delle scansioni del Mac della build 5 (`5ef516d`, officina `20261128_5ef516d_mac4+` del giro del 28, impronta
> `af73b866…`), Xiaomi-OCR-0 come voce provvisoria (conversione del 28 novembre, `3bd7f5a2…` e `3461266a…`), GLM Q8 (`glm_q8_65a42de1`).
> Laboratorio `~/Developer/scabopdf-mac-lab/giro_chiusura_misure_correttore_20261128/` (diario, registri, strumenti con le impronte, uscite e
> misure in cartelle nuove con data, commit e build). Strumenti della rete del banco: `migliorie/strumenti/misure_m.py`, `vere_m.py` (gli stessi
> del § 48). Etichette: campo (misurato in questo giro), fonte, dedotto, non verificato.
> I § 49.7 e 49.8 vengono dal lavoro in più del giro (29 novembre): la cura della memoria, su un ramo non fuso, e il conto delle glosse finte
> prima di una cura nel tronco comune.

### 49.1 Xiaomi sulla degradata del livello B con l'estensione

Corsa (campo): 28 novembre 22:02-23:01, officina `20261128_5ef516d_mac4+` (impronta `af73b866…` verificata), pesi di Xiaomi della conversione del 28
novembre (un posto solo), 485 documenti della forma degradata, tutti exit 0 (`registri/coda_20261128_5ef516d_mac5_xiaomi_degradata_BE.log`); misure
con `misure_m.py` attraverso lo stato di soli collegamenti `20261128_5ef516d_mac5_xiaomi_degradata_BE_come_glm` (29 novembre 00:28, exit 0, 29 s).

| 485 pagine del livello B con l'estensione | parole perse | lettere sbagliate | cifre sbagliate | parole inventate per mille | pagine vuote |
|---|---|---|---|---|---|
| Xiaomi, degradata | **1,96** | **0,03** | 0,12 | **0,57** | 9 |
| Xiaomi, pulita (§ 48) | 1,92 | 0,02 | 0,08 | 0,46 | 9 |
| GLM, degradata | 2,58 | 0,07 | 0,09 | 0,62 | 11 |
| Apple, degradata | 2,10 | 0,10 | 0,67 | 3,67 | 16 |

Sulla scansione rovinata Xiaomi perde quasi quanto sulla pulita (1,96 contro 1,92 per cento) e resta il migliore dei tre nelle parole, nelle
lettere e nelle parole inventate; nelle cifre GLM sbaglia un po' meno (0,09 contro 0,12). Per tipo di pagina il quadro è quello della pulita (§ 49.5).

### 49.2 Tempi ed energia delle tre vie dell'app, a Mac fermo, col metodo degli accumulatori

Materiale: il libro scansionato di 300 pagine della T29 (§ 37; `globale/notte/libro300`, sha256 `6c8dab1a…`) e i suoi sottoinsiemi delle prime 60
pagine (`519385cf…`) e della prima pagina (`b61aa17d…`), copiati con le immagini così come sono (`materiale/libro300_sottoinsiemi/MANIFESTO.json`).
Comando dell'officina come le misure dei tempi del 28 novembre (§ 48). Metodo del § 47: energia di una corsa = differenza degli accumulatori fra la
pubblicazione prima e quella dopo, meno il riposo della passata (media dei due riposi della stessa passata) per gli stessi secondi; a pagina = (corsa lunga − corsa di una pagina) / (pagine − 1).
Due passate a ordine invertito, riposo di 4 minuti prima e dopo ogni passata, alimentatore collegato, nessun'altra corsa (controllo delle code e dei
lettori del laboratorio). Due false partenze messe da parte (diario).

Serie (campo): 28 novembre 23:04 → 29 novembre 00:27; riposi 4,81 e 5,15 W (prima passata), 4,53 e 4,06 W (seconda); ogni corsa exit 0, nessuna
finestra aperta. Strumenti: `strumenti/energia_vie.py` (`cc2c409d…`) e `strumenti/energia_analisi.py` (`0f1b71be…`), uscite in
`misure/20261128_5ef516d_mac5_energia_vie/` e `misure/20261129_analisi/energia_vie_riassunto.json`.

| lettore | secondi a pagina | joule a pagina (netti) | libro di 300 pagine: tempo | netti | col riposo | picco di memoria residente |
|---|---|---|---|---|---|---|
| Apple | 0,32 | 4,4 | circa un minuto e mezzo (misurato: 94,0 e 96,1 s) | 0,36 Wh | 0,48 Wh | 0,41 GB (1 pagina), 2,57 (300) |
| GLM | 11,91 | 686 | circa un'ora (0,99 h, *dedotto*) | 57,1 Wh (*dedotto*) | 61,7 Wh (*dedotto*) | 2,43-2,48 GB (1), 2,97 (60) |
| Xiaomi (voce provvisoria) | 7,51 | 371 | 38 minuti (0,63 h, *dedotto*) | 30,9 Wh (*dedotto*) | 33,8 Wh (*dedotto*) | 2,04 GB (1), 2,47 (60) |

GLM e Xiaomi hanno letto la prima pagina e le prime 60, non il libro intero: i loro totali del libro di 300 pagine sono una proiezione (corsa di
una pagina più 299 volte l'energia e i secondi a pagina, *dedotto*); Apple ha letto le 300 pagine (campo). Che la proiezione regga è probabile
(*dedotto*: nella T29 GLM leggeva le prime 50 pagine in 11,8 secondi a pagina e le ultime 50 in 11,6, § 37). Le due passate concordano: scarto fra
le due di 0,2-0,9 per cento sui joule a pagina (col riposo di ciascuna passata), 0,4-2,2 sui secondi (campo). La potenza media del Mac
durante la lettura (lorda) è circa 62 W con GLM e 55 W con Xiaomi (finestre degli accumulatori, campo).

**Il libro di prima, rifatto sulle prime 60 pagine.** La frase «un libro in un'ora e 54 wattora» (T29, § 37) veniva dal codice della fotografia del
laboratorio (`13d02d9`), dalla lettura delle 300 pagine e dalla telemetria letta ogni
secondo, che si aggiorna una volta al minuto (§ 47): con gli accumulatori e il codice della build 5 GLM fa **un'ora e 57 Wh netti** (62 col riposo);
il tempo a pagina è lo stesso (11,7-11,8 allora, 11,9 ora). *Non omogeneo*: codice, metodo e materiale diversi insieme (le prime 60 pagine,
proiettate, contro le 300 lette); quanto venga da ciascuno *non è separato*.

**La memoria cresce con le pagine** (campo): circa 7 MB a pagina col lettore di Apple (da 0,41 a 2,57 GB fra una pagina e 300), 8-9 con GLM e 7 con
Xiaomi (fra una pagina e 60). Concorda con la T29, che sullo stesso libro intero aveva misurato un'impronta di picco di 2,3 GB con Apple e 3,7 con GLM
(§ 37; oggi l'impronta di Apple a 300 pagine è 2,33 GB, campo). Ogni pagina letta tiene solo le righe del testo (codice, `PaginaLetta`): la crescita non viene da lì; *dedotto*: la
cache delle immagini decodificate del documento PDF, aperto per tutto il libro. Proposta per un giro: riaprire il documento a blocchi di pagine e
misurare memoria e identità al byte sul banco.

### 49.3 Che cosa arriva all'orecchio: vecchio contro nuovo

**La prova alla cieca** (campo, 28 novembre, sera). Materiale: il banco del giro 1, forma pulita; per ciascun lettore dell'app (Apple, GLM) 12 pagine
scelte col seme 20261129 prima di guardare le letture, solo fra quelle in cui le due letture differiscono, metà fra i documenti a due colonne (dove
agisce la regola delle colonne) e metà fra gli altri (`strumenti/fascicoli_vecchio_nuovo.py`). Le due letture sono quelle della via delle scansioni
dell'app così come arrivano all'orecchio (i segmenti della pagina col loro ruolo): la via della build 4 del Mac (stato `20261128_2bdba4d_mac4+_spente`)
e quella della build 5 (`20261128_5ef516d_mac4+_regioni`), messe a caso in X e Y, con le chiavi in una cartella a parte. Giudice: un sotto-agente
indipendente che vede l'immagine della pagina e le due letture, con quattro criteri in ordine (il testo c'è tutto e si sente; il ruolo è giusto; l'ordine
segue la pagina; niente pezzi spezzati o fusi), e risponde X, Y o pari, motivando per categorie senza copiare testo.

| lettore | la build 5 meglio | la build 4 meglio | pari | sulle due colonne | sulle altre |
|---|---|---|---|---|---|
| Apple | 12 (5 nette, 7 lievi) | 0 | 0 | 6 su 6 (5 nette) | 6 su 6 (lievi) |
| GLM | 12 (5 nette, 7 lievi) | 0 | 0 | 6 su 6 (5 nette) | 6 su 6 (lievi) |

Le vittorie nette sono tutte sulle pagine a due colonne: la build 4 perde colonne destre intere, le note in fondo alla colonna destra, numero e rubrica di un
articolo; la build 5 le legge. Le lievi: frammenti di tabella che la build 4 dice «nota» e la build 5 lascia «testo non classificato» (un ruolo meno
fuorviante), una voce d'indice conservata, una parola non più troncata. **Il difetto che resta**, visto dal giudice su quasi tutte le pagine a due colonne:
le note della colonna destra tornano, ma dette come testo e non come nota; le tabelle restano frammentate nelle due letture. *Limiti*: il campione è fatto
solo di pagine dove le due letture differiscono (24 su 185 con Apple, 22 con GLM: il campione ne prende la metà circa; dice quale è meglio quando
cambiano, non quanto spesso cambiano) e viene da cinque documenti del banco (tredici pagine diverse, undici in comune ai due lettori); il giudice è
un modello, non una persona che ascolta (che il suo giudizio valga per chi ascolta è *dedotto*). Esito: `misure/20261129_analisi/cieca_vecchio_nuovo_esito.json`.

**Il metro dei blocchi** (campo, 29 novembre 01:13; `giro_scansioni_ricerca_build_20261128/strumenti/blocchi_stati.py` `f17963ca…` col metro
`chiusura_radio/strumenti/blocchi.py`, uscita `misure/20261129_analisi/blocchi_spente_regioni.json`; banco del giro 1, 52 documenti, 62.790
parole vere; build 4 → build 5):

| forma pulita | parole lette | note giuste (su 178) | false note | titoli giusti (su 91) | blocchi spezzati | interrotti | fusioni | fuori ordine (su quelli ordinabili) | difetti in tutto (senza testatine) |
|---|---|---|---|---|---|---|---|---|---|
| Apple | 61.290 → 63.751 | 17 → 17 | 86 → 86 | 41 → 41 | 166 → 172 | 49 → 51 | 30 → 29 | 57 → 65 (su 1.167 → 1.212) | 802 → 810 |
| GLM | 60.088 → 62.482 | 127 → 127 | 65 → 57 | 26 → 26 | 185 → 191 | 45 → 47 | 26 → 27 | 31 → 32 (su 1.139 → 1.180) | 730 → 730 |

Forma degradata, stesso quadro (Apple: lette 61.754 → 63.783, difetti 735 → 751; GLM: 61.335 → 63.459, difetti 775 → 781). Il guadagno della
build 5 sta tutto nelle parole che arrivano all'orecchio (circa 2.400 in più su 62.790, con tutti e due i lettori); la struttura dei blocchi resta
quella di prima: note e titoli uguali, qualche blocco spezzato o fuori ordine in più, sui blocchi che si aggiungono (che i difetti nuovi stiano sul
testo ritrovato è *dedotto*: la decisione 33 dice che non contano come peggioramento, ma vanno elencati per un giro futuro). Con Apple le parole
lette superano le vere (63.751 contro 62.790): testo vero ripetuto e rumore, come nel § 48. Le note restano il punto debole della via di Apple:
17 giuste su 178.

### 49.4 Perché sulle scansioni vere le parole perse non si sono mosse

Dai dati già prodotti, nessuna corsa (campo; `strumenti/perche_vere.py` `34edede3…`, uscita `misure/20261129_analisi/perche_vere.json`; misure per pagina
della rete del banco, `misure_m.py` e `vere_m.py`, sugli stati della build 4 e della build 5 del Mac).

**Sul banco tutto il calo viene dalle pagine a due colonne.** Delle 185 pagine del banco, 179 hanno la verità del testo (il metro per pagina del registro ne conta 139, senza le pagine rade: le
rade hanno poche parole, e col conto su tutte e 179 il totale resta lo stesso al centesimo, Apple pulita 2,39 per cento; campo); le 20 pagine a due colonne hanno
13.335 parole vere su 58.486; lì le parole perse passano da 2.614 a 243 con Apple e da 2.557 a 219 con GLM (forma pulita; degradata 2.209 → 256 e
2.287 → 218). Le altre 159 pagine non cambiano di una parola, salvo una pagina di codice con GLM (144 → 134). In tutto Apple, pulita, va dal 6,44 al
2,39 per cento: è il calo del § 48.

**Sulle scansioni vere la regola delle colonne non è mai scattata.** I contatori dell'innesto delle regioni di Heron danno, sui 24 documenti delle
scansioni vere, zero glosse riportate a corpo con tutti e due i lettori (sul banco, forma pulita, 38 con Apple e 36 con GLM): la catena lì non scambiava
nessuna colonna per glosse a margine. Sulle 14 pagine con la verità verificata le parole perse sono identiche pagina per pagina: Apple 187 su 3.534
(5,3 per cento), GLM 99 (2,8 per cento). Delle 75 pagine, con GLM 9 cambiano fra le due build, tutte per uno o due annunci di tabella in più (una parola, «tabella», per annuncio); con Apple 9,
otto per un annuncio in più (due su una pagina) e una, senza verità, per due parole lette in meno. **Le tabelle annunciate in più sono tutte
tabelle vere** (campo: giudice indipendente, un modello, sull'immagine della pagina e sulla lettura, 17 letture di Apple e GLM, `cieca_tabelle_vere_GIUDIZI.json`
del laboratorio, 29 novembre): griglie delle risposte, prospetti di bilancio, tabelle contabili. In 11 letture su 17 l'annuncio sta al posto
giusto e aiuta; in 6 no (5 confondono, 1 è indifferente): arriva dopo righe della tabella già lette come testo, a metà di una riga o di una cella,
o un secondo annuncio spezza la stessa tabella. Il posto dell'annuncio sulle scansioni vere è il difetto da curare, non il riconoscimento. *Dedotto*: le scansioni vere del campione (fascicoli, tracce, quiz) sono pagine a una colonna, dove la regola nuova
non ha niente da fare.

**Dove restano le parole perse delle scansioni vere.** Con Apple 120 delle 187 (il 64 per cento) stanno su due pagine corte ruotate di 270 gradi (75 su 96 e
45 su 86 parole vere); con GLM sono sparse, al massimo 20 su una pagina. Il prossimo guadagno sulle scansioni vere non viene dalle colonne.

### 49.5 Quale lettore per quale documento

Sulle 485 pagine del livello B con l'estensione (scelte dal corpus), per le «situazioni» che i manifesti assegnano a ogni pagina (una pagina può
averne più d'una), codice della build 5; Xiaomi è la voce provvisoria, misurata attraverso gli stati di soli collegamenti dove prende il posto di GLM
(campo; `strumenti/lettori_per_situazione.py` `2b53dc5d…`, uscite `misure/20261129_analisi/lettori_per_situazione_{pulita,degradata}.json`). Parole
perse per cento, fra parentesi le lettere sbagliate per cento (le 58 pagine dei codici vengono da due volumi; 39 delle 43 a due colonne dagli stessi):

| pagine (quante) | Apple | GLM | Xiaomi |
|---|---|---|---|
| tutte (485) | 2,05 (0,14) | 2,52 (0,06) | **1,92 (0,02)** |
| codici (58) | **1,64 (0,09)** | 5,20 (0,09) | 3,17 (0,04) |
| due colonne (43) | **1,66 (0,09)** | 5,40 (0,08) | 3,32 (0,03) |
| tabelle (37) | 14,75 (0,12) | 7,55 (0,08) | **3,26 (0,05)** |
| sommari e indici (24) | 10,09 (0,10) | 3,31 (0,09) | **2,07 (0,01)** |
| note dense (48) | 2,44 (0,37) | 1,68 (0,10) | **1,48 (0,03)** |
| glosse a margine (63) | **2,24 (0,30)** | 4,66 (0,06) | 2,55 (0,03) |
| materiali di studio (28) | 3,59 (0,06) | 3,35 (0,06) | **0,79 (0,01)** |
| titoli (250) | 2,51 (0,14) | 2,87 (0,07) | **1,97 (0,03)** |

Forma degradata: lo stesso quadro nelle parole perse (Apple, GLM e Xiaomi: tutte 2,10, 2,58 e 1,96; codici 1,56, 4,54 e 3,08; tabelle 16,28, 7,52 e 3,30; sommari e
indici 10,03, 2,24 e 1,99; § 49.1). **Scansioni vere** (14 pagine con la verità verificata, campo): Xiaomi 2,29, GLM 2,80, Apple 5,29 per cento di parole perse.

In breve: sui codici e sulle pagine a due colonne il lettore di Apple perde la metà delle parole di Xiaomi e un terzo di quelle di GLM; su tabelle,
sommari e indici è il peggiore, di molto, e lì Xiaomi è il migliore; nelle lettere Xiaomi sbaglia meno di tutti sui tipi di pagina della tabella,
GLM meno di Apple quasi dappertutto nella pulita (pari sui codici e sui materiali di studio; nella degradata Apple sbaglia meno lettere di GLM su
codici, due colonne, sommari e indici). Tempi ed energia per pagina: § 49.2.

### 49.6 La proposta sul lettore preimpostato

Oggi il preimpostato è GLM quando è installato, altrimenti la lettura di Apple (`Fornitori.swift`, `MisureLettori.predefinito`); la decisione 41
dice che non cambia in questo giro. La proposta, che decide il maintainer, coi numeri di questo paragrafo:

1. **Quando Xiaomi è depositato (decisione 39), il preimpostato diventa Xiaomi.** È il migliore sulle 485 pagine scelte dal corpus (parole perse
   1,92 contro 2,52 di GLM; lettere sbagliate 0,02 contro 0,06) e sulle scansioni vere (2,29 contro 2,80); è il migliore su tabelle, sommari e
   indici; è più svelto di GLM (7,5 contro 11,9 secondi a pagina, 371 contro 686 joule: un libro di 300 pagine in 38 minuti invece di un'ora) e occupa meno memoria (2,5 contro 3,0 GB su 60 pagine; § 49.2). Resta il difetto delle false note sulle pagine
   d'indice (§ 48) da curare prima. *Inclinazione: sì, dopo il deposito e la cura delle false note; la degradata del livello B è misurata (§ 49.1: 1,96, quasi come la pulita).*
2. **Per i codici e le pagine a due colonne, il lettore di Apple.** Lì perde la metà delle parole di Xiaomi e un terzo di quelle di GLM, in un minuto
   e mezzo per un libro di 300 pagine (sui due codici del corpus misurati: due volumi). Due modi: un consiglio nella scelta del lettore («per un codice a due colonne conviene la lettura di Apple»), oppure
   una scelta automatica quando la prima pagina ha la geometria dei codici. *Inclinazione: il consiglio, che non cambia niente da solo; la scelta
   automatica solo dopo una rete sui codici veri scansionati.*
3. **Fino al deposito, GLM resta il preimpostato** (decisione 41): nelle lettere sbaglia meno di Apple, sulle scansioni vere perde poco più della
   metà delle parole di Apple (2,80 contro 5,29), e sulle tabelle e sugli indici è molto meglio di Apple.

### 49.7 La cura della memoria della via delle scansioni, sul ramo `feat/memoria-scansioni` (29 novembre, campo)

La proposta del § 49.2 (riaprire il documento a blocchi di pagine) è fatta sul ramo `feat/memoria-scansioni` (due commit da `27fcecb`: `3e7de15`, la
cura, e `cc034ff`, i collegamenti simbolici e una prova più forte; ScaboMacKit e le sue prove): nella lettura delle scansioni del Mac il documento PDF
si riapre ogni 16 pagine tentate, e quello di prima si libera. La riapertura vale solo se il file è ancora lo stesso (identità del file system, data di
modifica e dimensione, prima e dopo l'apertura, sul file vero e non sul collegamento che ci porta), non è bloccato e ha le stesse pagine; se no si resta
fino alla fine col documento in uso, che legge lo stesso file dell'inizio, come prima della cura, e il rapporto della corsa conta la rinuncia. Questo
controllo è la correzione chiesta dalla revisione indipendente (laboratorio, `referto/REVISIONE_MEMORIA.md`, rilievo 5, e la sua verifica): senza, un
file sostituito a metà lettura, cosa possibile nell'officina (quella dell'app e quella a riga di comando) e attraverso i collegamenti, sarebbe stato
letto in silenzio. Misure (laboratorio `giro_chiusura_misure_correttore_20261128/`: `strumenti/prove_memoria.sh`, `prove_memoria_2.sh`,
`prove_memoria_glm.sh` e i registri con lo stesso nome; le due corse di 60 pagine col lettore di Apple sono comandi a mano, registro
`prove_memoria_apple60.log`), contro l'officina della build 6 (`20261129_933867f_mac5+`, compilata da `0e97857`, lo stesso codice dell'app di
`27fcecb`), con `/usr/bin/time -l`, una corsa per lunghezza:

| libro scansionato del § 49.2 | build 6: picco residente, impronta, tempo | con la cura |
|---|---|---|
| prime 60 pagine, lettore di Apple (`3e7de15`) | 0,76 GB, 0,90 GB, 22 s | 0,75 GB, 0,72 GB, 21 s |
| 300 pagine, lettore di Apple (`3e7de15`) | 2,57 GB, 2,34 GB, 96 s | 1,24 GB, 1,30 GB, 97 s |
| 300 pagine, lettore di Apple (`cc034ff`) | | 1,18 GB, 1,30 GB, 95 s |
| prime 60 pagine, GLM (prima versione `1551bf9`, senza il controllo) | 3,06 GB, 2,22 GB, 713 s | 2,83 GB, 2,04 GB, 712 s |

Le letture sono identiche al byte in tutte le corse (cambiano solo i due campi del tempo nel riassunto della corsa): il libro di 300 pagine con Apple,
le 60 pagine con Apple e con GLM vero, non dalla cache (tre riaperture), e il banco delle scansioni (Apple, e GLM dalla cache), identico alla build 6
in 234 letture su 234 con `3e7de15` e con `cc034ff`; nel banco 6 documenti su 52 e 2 estratti su 13 passano le 16 pagine (fonte: revisione). Prove del
pacchetto del Mac: 150, 4 saltate, 0 fallite, con quattro nuove (`RiaperturaDocumentoTests`: la lettura con la riapertura a ogni pagina è identica a
quella con un documento solo; un file sostituito a metà lettura da uno con le stesse pagine non entra, anche attraverso un collegamento; l'identità
del file); due mutazioni di prova le fanno fallire (togliere il solo controllo dell'identità: tre prove fallite; non risolvere il collegamento: una).
**Con la cura la memoria cresce ancora, ma più piano**: col lettore di Apple, fra 60 e 300 pagine, il picco residente cresce di circa 2,0 MB a pagina
contro 7,6 e l'impronta di 2,4 contro 6,0 (pendenze fra due corse sole, *dedotto*); che cosa cresca ancora non è misurato. Con GLM, sulle 60 pagine, il
residente scende di 0,23 GB e l'impronta di 0,18, quanto l'impronta col lettore di Apple sulle stesse pagine (0,17): il guadagno è piccolo perché 60
pagine sono poche (*dedotto*, dalla verifica della revisione); su un libro lungo con GLM o con Xiaomi non è misurato.

**Il ramo non è fuso**: per il lavoro in più di questo giro ciò che cambia il prodotto entra spento di serie o resta su un ramo, e una cura della memoria
spenta di serie non avrebbe senso. *Proposta*: fonderlo e farlo entrare nella prossima build del Mac (la 7). *Inclinazione: sì.* *[Fatto: `648d48ab`, `888918d8`.]*

### 49.8 Le glosse finte nel tronco comune: la cura per colonne oggi non ha dove agire (29 novembre, campo)

La diagnosi del 28 (referto del giro «scansioni, ricerca e build», parte 6): la regola delle glosse del tronco comune (`isLateralGloss`) fa glossa di una
riga a corpo di nota fuori dalla colonna del corpo stimata, una sola per pagina; sulle pagine a due colonne le righe a corpo di nota della seconda
colonna diventano glosse e non si leggono. La proposta era una stima per colonne nel tronco. Prima di scriverla, il conto di dove agirebbe:
- **PDF col testo, corpus intero (55 documenti, 23.566 pagine).** Pagine a due colonne riconosciute dalla geometria delle righe, con una regola del
  laboratorio (*non* quella dell'app): delle righe di PyMuPDF, quelle larghe almeno il 60 per cento della pagina sono a tutta pagina; quelle larghe fra
  il 28 e il 60 contano a sinistra se finiscono entro il 62 per cento della larghezza, altrimenti a destra se cominciano oltre il 38; una pagina è a due
  colonne se ha almeno sei righe per parte e meno righe a tutta pagina che righe della colonna più corta. Sono 5.318, in 14 documenti: quasi tutte dei
  due codici (2.597 e 2.492), poi 60, 59, 45, 26, 8, 8, 7, 5, 4, 3, 2 e 2 (`strumenti/due_colonne_corpus.py` `4175875f…`, tutte le pagine). Letti interi
  dal tronco della build 6, come li legge l'app (il corpo di riferimento, da cui dipende che cosa sia «a corpo di nota», si stima sul documento; la
  colonna sulla pagina), quei 14 documenti danno **zero glosse su tutte le 5.318 pagine a due colonne** (campo; officina `20261129_933867f_mac5+` con
  l'osservazione, `strumenti/glosse_due_colonne.py` `48d3a33d…`). Le 3.113 glosse del corpus, in otto documenti (le stesse nella lettura del banco
  del 19 novembre e in quella della build 6), stanno tutte su pagine a una colonna. Fra le 73 pagine a due colonne di quegli otto documenti, le 26 di
  uno sono il suo indice della giurisprudenza, che esce dalla lettura come apparato; le 2 di un altro sono testo e note; le 45 del documento con 1.781
  glosse sono il suo indice analitico in fondo, che il tronco legge come note. Lette una per una, come pagine sole, quelle 73 pagine danno ugualmente
  zero glosse.
- **Scansioni del Mac.** Dalla build 5 l'innesto delle regioni di Heron rende corpo la glossa finta che sta in una regione di colonna (§ 48). Una cura
  nel tronco le farebbe diventare note prima dell'innesto (*dedotto* dalla regola): è la variante «tutto nota» che al § 48 dava più difetti nel metro
  dei blocchi (839, 775, 759, 803 contro 810, 751, 730, 781) e da 11 a 14 false note in più.

Quindi oggi la cura nel tronco non toglierebbe niente sui PDF col testo del corpus e peggiorerebbe le scansioni, se non spenta lì: **non è stata
fatta** (nel dubbio non si tocca). *Visto di passaggio* (campo): l'indice analitico a due colonne di quel manuale, nel libro intero, si legge come
note; è un difetto di ruolo, non di glosse, da guardare con le decisioni del Layer 2. Resta la diagnosi, con questi conti: serve il giorno in cui entra nel corpus un documento a due colonne, fuori dai codici, con
righe a corpo di nota nella seconda colonna. Materiale e uscite nel laboratorio: `materiale/glosse_due_colonne/` (le 73 pagine, `MANIFESTO.json`),
`uscite/20261129_933867f_mac5+_glosse_due_colonne/`, `uscite/20261129_933867f_mac5+_due_colonne_interi/`,
`uscite/20261129_933867f_mac5+_glosse_libri_interi/`, `…_altri/`, `…_resto/` e `…_studio/` (coi documenti grezzi dell'osservazione); conti in
`misure/20261129_analisi/due_colonne_corpus_55.json`, `glosse_due_colonne_otto_documenti.json`, `glosse_due_colonne_resto.json` e
`glosse_due_colonne_studio.json`.

## 50. Giro «misure e disco» — il voto a tre lettori sulla lettura intera, le righe che legge solo Apple, la lettura a due velocità (29-30 novembre 2026)

> Codice misurato: la via delle scansioni del Mac della **build 6** (codice dell'app `0e97857`, uguale a quello di `f079f02`: diff vuoto in `app/`,
> campo), officina `giro_chiusura_misure_correttore_20261128/officine/20261129_933867f_mac5+` (impronta `5445059a…`, compilata da albero pulito).
> Lettori: Apple dal vivo, come nell'app; GLM Q8 (`glm_q8_65a42de1`) e Xiaomi-OCR-0 (voce provvisoria, conversione del 28 novembre, `3bd7f5a2…` e
> `3461266a…`) dal testo già letto (copie delle cache nel laboratorio; nessuna pagina letta dal vivo, campo). Materiale: lo stesso del giro globale e
> delle scansioni vere: banco del giro 1 (185 pagine, pulita e degradata, `0e7feec2…`), livello B (293, `e08a5589…`) con l'estensione (192,
> `386a9507…`), ruotate (72), scansioni vere (75, verità su 14), estratti delle tabelle (168 pagine, `bbbb2ae6…`). Metri: `migliorie/strumenti/misure_m.py`
> (`a47ed856…`), `vere_m.py` (`ea517fb6…`), `tabella_m.py` (`94f546ed…`), `guardia_per_regione.py` (`623a5775…`), python con PyMuPDF 1.27.2.3.
> Laboratorio `~/Developer/scabopdf-mac-lab/giro_misure_disco_20261129/` (diario, strumenti, uscite e misure per stato, referto). Etichette:
> campo, fonte, dedotto, non verificato. Nessun testo dei volumi. **Giro interrotto due volte** (§ 50.4): ciò che manca è detto in ogni paragrafo
> e nel § 50.5. La parte 4 (l'iPad) è saltata: il maintainer non l'ha collegato; le stime sull'A14 restano dedotte (BANCO_EMBEDDING § 13.3 e § 14.3).

### 50.0 Il metodo (fissato prima delle corse; ciò che è venuto dopo è detto)

**Il voto entra nell'app come un lettore.** La via GLM dell'app distribuisce il testo del lettore sulle righe di Apple (variante B, § 44). Per
misurare un'altra lettura con gli stessi metri, il suo testo prende il posto di quello di GLM nella cache e passa per la stessa via e la stessa
catena (`--scansioni glm --cache-glm`): note, titoli, tabelle e rumore si misurano come per gli altri lettori. **Controlli dello zero** (campo): il
testo delle righe finali della via di GLM rimesso tale e quale ridà la lettura di GLM in 1.180 letture su 1.183 e ogni numero dei metri al
decimale (le tre diverse: due forme di una pagina dove GLM si ferma presto e la via usa la guardia, e una riga ripetuta che la protezione dalle
ripetizioni toglie); lo stesso col testo di Xiaomi ridà sul banco ogni numero di Xiaomi al decimale; il testo di Apple ridà le parole perse e le
plausibili di Apple al decimale (il filtro della notazione di GLM toglie però una parte del suo rumore e qualche segno vero: paragrafi letti sul
livello B 358 → 310 su 418).

**Unità e allineamento.** Per ogni pagina, le parole che ciascuna via (Apple, GLM, Xiaomi) mette sulle righe di Apple, nell'ordine delle righe; le
righe sono le stesse nelle tre vie su tutte le 1.655 pagine (campo). Una parola spezzata a fine riga è un'unità sola per il confronto (chiavi:
minuscole, senza accenti, solo lettere e cifre, come la normalizzazione dell'app), così l'impaginazione non conta come disaccordo. Allineamento a
colonne come ROVER: la base contro il secondo lettore, poi il terzo contro le colonne.

**Il voto.** Per ogni colonna vince la parola (o l'assenza) che hanno almeno due lettori; senza maggioranza resta la base. Si sceglie solo fra
parole scritte da un lettore, con la sua forma: mai una parola nuova. Un numero della base non si cambia e non si toglie; un tratto con cifre entra
solo se gli altri due lo leggono uguale. Varianti: base GLM o base Xiaomi; *stretto* (si cambia e si aggiunge, la parola che ha solo la base
resta), *pieno* (anche quella si toglie), *doppioni* (si toglie solo se è un doppione di testo già presente nella pagina votata). Costo del voto
stesso: 4,3 millisecondi a pagina in Python (campo, 1.655 pagine in circa 7 secondi di processore).

**L'impaginazione nel metro** (la domanda del brief). Il metro conta le parole per pagina come insiemi, con la finestra delle pagine vicine: l'ordine
non conta; le parole spezzate a fine riga le ricompone la catena: nelle letture di base ne restano 5 su 127.245 parole (Apple, banco) e 6 su 215.130
(Apple, livello B), nessuna o una con GLM e Xiaomi (campo, `spezzate.py`). Le differenze d'impaginazione non contano come errori.

**Alternative considerate e scartate.** Allineare i testi interi senza le righe (l'ordine diverso dei blocchi fra i lettori fa doppioni e buchi: nel
giro del correttore l'83-88 per cento dei disaccordi erano impaginazione, BANCO_CORRETTORE § 3.2); un voto per lettere (fabbrica parole che nessuno ha
scritto); un voto pesato sulla fiducia (le cache non hanno le probabilità e le righe di Apple nelle osservazioni non hanno la fiducia); un modello di
linguaggio per i pareggi (nel giro del correttore non aggiungeva al voto).

**Una scoperta prima delle corse: il lettore di Apple ha cambiato risposta** (campo). Le letture di base della build 6 sono identiche a quelle salvate
della build 5 (28 novembre) in 2.362 letture su 2.379 (Apple e GLM) e 1.189 su 1.195 (Xiaomi). Le diverse sono 8 pagine, le stesse nelle tre vie:
cambia la lettura di Apple della pagina. Rilette il 29 sera con l'officina della build 5 e con quella della build 6, due volte ciascuna, danno le
stesse righe fra loro e diverse da quelle del 28: su 7 pagine del livello B pulito oggi Apple dà **da 3 a 8 righe intere in meno** (righe del
corpo, larghe quasi tutta la colonna). Non è il codice dell'app: è la risposta del lettore di Apple che è cambiata fra il 28 e il 29 novembre, senza
aggiornamenti del sistema (macOS 27.0.1 dal 4 ottobre); fra il 27 e il 29 si sono aggiornate da sole varie risorse del sistema (dati linguistici,
caratteri): che la causa sia una di quelle è *dedotto*, quale *non verificato*. Effetto: le parole perse della via di Apple sul livello B pulito
passano da 2,05 a 2,24 su cento; GLM e Xiaomi non cambiano (il loro testo è lo stesso). Le misure di questo giro usano tutte la risposta di oggi.

### 50.1 Il voto a tre lettori sulla lettura intera (campo)

**Le decisioni** (1.655 pagine, circa 665.000 unità): col voto di base GLM restano 653.026 unità, 2.588 cambiano, 4.104 si aggiungono (633 con cifre),
3.695 sono solo di GLM (tolte nel «pieno»), 2.715 colonne senza maggioranza; col voto di base Xiaomi 727 cambiano, 752 si aggiungono, 1.629 sono
solo di Xiaomi: GLM discorda dagli altri due molto più spesso di quanto Xiaomi discordi da Apple e GLM.

**Parole perse** (per cento delle parole vere; per pagina, salvo il banco «doc.» per documento; differenze appaiate per pagina, intervallo al 95 per
cento, 4.000 ricampionamenti, seme 20261129):

| lettura | banco pulita doc. (pag.) | banco degradata doc. (pag.) | livello B con l'estensione pulita / degradata | ruotate | scansioni vere (14 pagine) |
|---|---|---|---|---|---|
| Apple | 1,57 (2,39) | 1,46 (2,33) | 2,24 / 2,10 | 1,03 | 5,29 |
| GLM (preimpostato) | 1,33 (2,10) | 1,38 (2,22) | 2,52 / 2,58 | 1,94 | 2,80 |
| Xiaomi sulle regioni di Heron (via dell'app) | 1,13 (1,80) | 1,23 (2,00) | 1,92 / 1,96 | 1,82 | 2,29 |
| voto, base GLM, stretto | 1,12 (1,88) | 1,24 (2,08) | 2,00 / 2,03 | 1,87 | **1,73** |
| voto, base GLM, pieno / doppioni (solo banco) | 1,13 (1,88) / 1,13 (1,88) | 1,26 (2,08) / 1,24 (2,08) | — | — | — |
| voto, base Xiaomi, pieno | 1,09 (1,81) | 1,23 (2,03) | 2,17 / 2,21 | 1,83 | 2,04 |
| voto, base Xiaomi, doppioni (solo banco) | 1,08 (1,81) | 1,22 (2,01) | — | — | — |

- **Contro GLM**, il voto di base GLM toglie parole perse dappertutto, con intervalli tutti sotto zero: banco −0,22 punti [−0,42; −0,08] e −0,14
  [−0,26; −0,06] (per pagina; per documento anche questi restano sotto lo zero); livello B −0,53 [−0,93; −0,22] e −0,55 [−0,88; −0,28]; ruotate
  −0,07 [−0,11; −0,04]; vere −1,08 [−2,43; −0,19]: fra il 4 per cento (ruotate) e due quinti (vere) delle parole perse di GLM.
- **Contro il miglior lettore singolo**, Xiaomi: sulle pagine costruite il voto di base GLM non se ne distingue o perde di poco (banco +0,07 [−0,05;
  +0,23] e +0,08 [−0,05; +0,21]; livello B +0,07 [−0,08; +0,30] e +0,07 [−0,09; +0,31]; ruotate +0,05 [+0,02; +0,09], cioè peggio); **sulle
  scansioni vere fa un po' meglio**: −0,57 [−1,38; −0,06] per pagina (14 pagine), ma sono 20 parole, 18 da tre pagine dello stesso gruppo, e
  ricampionando per documento l'intervallo va da [−1,66; −0,02] (8 gruppi) a [−0,93; +0,09] (5) secondo il raggruppamento, che *non è verificato*
  (revisione indipendente). Il voto di base Xiaomi sul banco è pari a Xiaomi (+0,01 [−0,06; +0,12]).
- **Il voto di base Xiaomi sul livello B perde 0,25 punti** contro Xiaomi (+0,25 [−0,03; +0,68]): 518 parole vengono da **due pagine che la catena
  legge come un sommario** (un nodo solo di sommario: la pagina sparisce dal flusso). Lì il voto ha aggiunto due parole lette uguali da Apple e da
  Xiaomi e ne ha cambiata una: basta a far scattare il sommario fittizio. Sono le stesse due pagine che la via di Apple lascia non lette (campo,
  documento grezzo dell'osservazione). È un rischio di ogni regola che aggiunge righe di Apple (§ 50.2).
- **Il resto della lettura** (banco pulita, GLM → voto di base GLM stretto → voto di base Xiaomi doppioni): plausibili inventate 0,29 → 0,34 → 0,29 per
  mille; rumore udibile 1,48 → 1,48 → 0,61 per mille (il voto di base GLM tiene il rumore di GLM, quello di base Xiaomi ha il rumore basso di Xiaomi);
  note agganciate 65 → 64 → 71 (pieno e doppioni di base GLM 68); tabelle sul banco 17 su 19 → 17 → 15; titoli trovati 28 → 29 → 30 su 80;
  testatine nel flusso 41 → 46 → 45 su 333; estratti delle tabelle 51 → 53 su 69 (base Xiaomi pieno 52; Xiaomi 52, Apple 55). Sul livello B il voto di
  base GLM stretto alza il rumore da 1,44 a 1,61 per mille (ripetizioni: la variante che non toglie niente lascia qualche doppione).
- **Il costo di tre letture invece di una** (*dedotto* dai tempi e dalle energie misurati a Mac fermo, § 49.2, più il costo del voto, campo): circa 19
  secondi e 1.050 joule a pagina (Apple 0,32 s e 4,4 J, più la parte di GLM 11,6 s e 682 J, più quella di Xiaomi 7,2 s e 367 J), contro 7,5 s e 371 J
  di Xiaomi da solo e 11,9 s e 686 J di GLM: due volte e mezzo il tempo e quasi tre volte l'energia del miglior lettore singolo. Un libro di 300
  pagine circa un'ora e mezza.

**Che cosa dice.** Il voto a tre lettori, sulla lettura intera, è una buona correzione di GLM (fino a due quinti delle sue parole perse, con note e
tabelle quasi invariate: sul banco rovinato note agganciate 54 → 50 e tabelle 17 → 16), ma sulle pagine costruite arriva dove arriva Xiaomi da solo,
a due volte e mezzo il suo costo; sulle scansioni vere fa un po' meglio di Xiaomi (14 pagine con la verità, 20 parole: da confermare su più
pagine). *Non misurato*: i voti «pieno» e «doppioni» fuori dal banco.

### 50.2 Le righe che legge solo Apple (campo salvo dove detto)

**Che cosa sono.** Le righe di Apple a cui la via di GLM non dà nessuna parola, e che quindi toglie (variante B, § 44). Sul banco, sul livello B con
l'estensione e sulle ruotate (1.412 pagine) sono **7.213 righe su 71.536, il 10,1 per cento**, con 31.865 parole (`strumenti/parte2_righe_apple.py`).
Descritte per caratteristiche della pagina e della riga, senza testo, e per che cosa farebbero se si rimettessero, contate contro la verità della
pagina riga per riga: **recupera** (le sue parole mancano alla lettura e stanno nella verità), **doppione** (le ha già GLM sulla pagina), **fuori**
(la verità non le ha: testatine, numeri di pagina, di riga, a margine, testo di tabelle che la verità non legge nel flusso).

- **Sul banco** (documenti di più pagine: la verità toglie testatine e folii, il conto affidabile): 1.911 righe tolte su 18.340 (10,4 per cento); 286
  recuperano, 731 sono doppioni, 875 fuori dalla verità. Rimesse tutte: 1.251 parole recuperate contro 3.679 doppioni e 2.543 parole da non leggere.
  Le 1.251 parole sono un sesto delle 7.225 che GLM perde sul banco **contate allo stesso modo** (a insiemi per pagina, senza la finestra delle
  pagine vicine); col metro del banco, che ha la finestra, GLM ne perde 2.525, e quale quota di queste stia nelle righe tolte non è misurato
  (*dedotto* fra un sesto e la metà; revisione indipendente). La stima del giro del correttore («circa due terzi», BANCO_CORRETTORE § 3.3) è il
  conto del livello B (7.564 su 11.230), che dipende dalle testatine (sotto).
- **Sul livello B con l'estensione** la verità è la lettura dell'iPad di una pagina sola, che le testatine le legge (le riconosce solo dalla ripetizione
  fra le pagine): così le righe di testatina risultano «da recuperare» (1.143 delle 2.251 che recuperano stanno nella fascia dell'8 per cento in alto;
  4.764 parole nelle regioni di testatina di Heron). Fuori dalle regioni di testatina e di piè di pagina le righe tolte recuperano 1.835 parole e ne
  doppiano 13.404 (conti per regione).
- **Dove stanno.** Righe strette (meno del 15 per cento della larghezza, 3.815: numeri di pagina, di riga, a margine) per un terzo fuori dalla verità;
  a metà altezza (2.839) due terzi sono doppioni; dentro le regioni «testo» di Heron (2.662), l'80 per cento. **Il doppione è il caso
  delle pagine rovinate**: sulla forma degradata 4.215 righe tolte con 15.432 parole di doppione, sulla pulita 2.730 con 1.778: lì le parole di Apple e
  di GLM si allineano peggio, GLM mette il suo testo su meno righe e le altre restano «solo di Apple» anche se GLM le ha lette. Corpo stimato oltre 1,3
  volte quello prevalente (403 righe, titoli e testatine grandi): sul banco 88 su 118 fuori dalla verità (testatine). Pagine a due colonne: 983 righe
  (297 sul banco, 19 recuperano). Xiaomi legge 749 delle 7.213 (anche la sua via toglie le altre).

**Quanto renderebbe una regola che le riprende dalla lettura di Apple.** Misurata con la catena vera solo la variante più prudente, «la riga rimessa
solo se anche Xiaomi la legge» (che chiede la terza lettura: è un pezzo del voto), sul solo banco (le altre corse non sono partite, § 50.5): parole
perse 1,33 → 1,19 (−0,14 [−0,34; −0,01] per pagina, per documento [−0,39; 0,00]) sulla pulita e 1,38 → 1,28 (−0,10 [−0,22; −0,02]) sulla
degradata (il conto delle righe prevedeva circa 87 parole ritrovate sulla pulita, il metro ne misura circa 142), rumore invariato, una tabella in più
(18 su 19), titoli in più 108 → 109 e 131 → 134, testatine nel flusso 41 → 43 e 44, nessuna pagina persa. Per le regole che usano solo Apple, stima
dalle righe del banco (*dedotto*, conto a insiemi): rimesse tutte, per ogni parola recuperata quasi cinque parole in più (1.251 contro 6.222); con il
controllo dei doppioni (la riga entra solo se metà delle sue parole non ci sono già nel testo di GLM della pagina) i doppioni quasi spariscono (200) ma
restano le righe da non leggere (1.741 parole contro 618 recuperate); senza le regioni di testatina e di piè di pagina restano i doppioni (3.135 contro
671). In più, ogni riga aggiunta può far scattare il sommario fittizio (§ 50.1).

**Che cosa dice.** Nelle righe che legge solo Apple ci sono parole che GLM perde davvero, ma per lo più sono doppioni (sulle pagine rovinate) e righe
da non leggere. Una regola che le riprende da Apple senza la terza lettura porterebbe sul banco più parole in più che parole ritrovate.

### 50.3 La lettura a due velocità (campo, composta pagina per pagina; *dedotto* il costo)

Apple su tutte le pagine; il lettore lento (GLM o Xiaomi, nella via dell'app) solo sulle pagine che un segnale indica. Segnali che l'app avrebbe prima
del lettore lento, dalla lettura di Apple e dalle regioni di Heron della stessa pagina: quota delle parole di Apple fuori dal lessico italiano della
pipeline (898.221 voci); quota delle regioni di testo di Heron senza righe di Apple; quota delle righe cortissime; area delle regioni di tabella e
d'indice; due combinazioni per rango. Per confronto il caso (media di 200 ordini) e l'oracolo (il guadagno vero della pagina). La curva è composta
pagina per pagina dalle letture misurate (`strumenti/due_velocita.py`; 1.400 pagine del banco, del livello B con l'estensione e delle ruotate); il
tempo è la via di Apple su tutte più la parte del lettore lento sulle pagine scelte (§ 49.2), contro la via del lettore lento su tutte. Il segnale
degli embedding non è rifatto: al BANCO_EMBEDDING § 5.3 il confronto fra due letture non riconosce le pagine lette male (area 0,48-0,57), e prima
del lettore lento c'è una lettura sola.

| lettura (1.400 pagine) | tempo sul lento | parole perse % | errori di parola % | plausibili inventate ‰ | rumore udibile ‰ |
|---|---|---|---|---|---|
| solo Apple | 3-4 % | 2,15 | 3,91 | 2,52 | 1,59 |
| solo GLM | 100 % | 2,43 | 3,28 | 0,49 | 1,37 |
| solo Xiaomi | 100 % | 1,93 | 2,62 | 0,38 | 0,53 |
| GLM sul 30 % delle pagine (segnale combinato: lessico, righe corte, tabelle e indici) | 32 % | 1,82 | 3,14 | 1,70 | 1,62 |
| GLM sul 20 % (tabelle e indici) | 22 % | 1,82 | 3,39 | 2,08 | 1,61 |
| Xiaomi sul 30 % (segnale combinato) | 33 % | **1,56** | 2,84 | 1,73 | 1,11 |
| Xiaomi sul 50 % (segnale combinato) | 52 % | 1,62 | 2,68 | 1,26 | 0,90 |
| oracolo, Xiaomi sul 30 % | 33 % | 1,01 | 2,02 | 0,49 | 0,28 |
| caso, Xiaomi sul 30 % | 33 % | 2,08 | 3,51 | 1,88 | 1,27 |

- **Sulle parole perse una lettura a due velocità fa meglio di ogni lettore da solo**, con un terzo del tempo: Xiaomi sul 30 per cento delle pagine
  scelte dal segnale combinato perde 1,56 parole su cento, contro 1,93 di Xiaomi su tutte (−0,36 punti [−0,47; −0,24] per pagina, [−0,60; −0,11] per
  documento; revisione indipendente) e 2,15 di Apple. **Esplorativo**: il segnale combinato e la soglia del 30 per cento (il minimo della curva) sono
  stati scelti dopo aver visto la curva, non fissati prima; il senso regge su tutta la curva, da una pagina lenta su dieci a una su due. Il motivo: Apple è il
  migliore su molte pagine (i codici a due colonne, § 49.5) e il lettore lento su altre; GLM perde più di Apple su 688 pagine e meno su 347. L'oracolo
  dice che il guadagno possibile è più grande (1,01): i segnali semplici ne prendono circa un terzo. **Verifica con la catena vera** di quel punto,
  per le sole parole perse: 1,578 contro 1,563 composte (campo).
- **Sugli altri errori la curva è quella attesa**: le plausibili inventate scendono solo in proporzione alle pagine lente (Apple ne fa cinque volte più
  di GLM e Xiaomi) e per tenerle basse servono quasi tutte le pagine; il rumore udibile scende con Xiaomi, non con GLM.
- **Le scansioni vere** (14 pagine con la verità, indicative): il segnale delle righe cortissime manda al lettore lento 3 pagine su 14 (le griglie delle
  risposte) e le parole perse scendono da 5,29 a 1,81 con GLM e a 1,92 con Xiaomi, meglio di ciascuno dei due su tutte le pagine (2,80 e 2,29); qui
  quel segnale coincide con l'oracolo; col segnale combinato usato sulle 1.400 pagine, 2,21 con GLM e 2,01 con Xiaomi.
- *Non misurato*: la verifica con GLM (la corsa si è fermata a 260 documenti); gli errori in più della verifica con Xiaomi, per un mio errore di
  costruzione (alle pagine lente era andato il testo grezzo di Xiaomi, che nella via di GLM non passa dai filtri propri di Xiaomi), rifatta e fermata
  a 54 documenti; gli effetti fra le pagine di un libro letto da lettori diversi (testatine riconosciute dalla ripetizione, note che continuano).

### 50.4 Le due chiusure della sessione (campo salvo dove detto)

La sessione di lavoro si è chiusa due volte, il 29 alle 23:01:14 e il 30 alle 10:32:42. I registri di sistema (processo `xprotectd`, senza sudo)
danno, tutte e due le volte, «Killing container due to rules engine deny» e subito dopo «Prompting user about blocked scripted malware execution»: il
servizio antimalware del sistema ha giudicato malevola l'esecuzione di uno script senza file e ha chiuso tutto il gruppo di processi, la sessione e
— la prima volta — le sette corsie lanciate da lei, che si fermano tutte alle 23:01:13. Tutte e due le volte il comando era la scrittura di un
documento nel terminale con `cat` e un testo lungo, che parlava di protezioni del sistema, attributi dei file e pulizia del disco. **Falso allarme sul
contenuto del comando** (*dedotto*, d'accordo col maintainer): nessun file del laboratorio è stato bloccato o va tolto; nessun eseguibile dei
laboratori, del repo e degli ambienti del progetto porta l'attributo di provenienza dalla rete. Regola nuova (CLAUDE.md del repo, 30 novembre): i
documenti si scrivono solo con gli strumenti per i file, e le code lunghe si lanciano staccate dalla sessione. Una finestra precedente, alle 22:13:36,
era un altro evento (il controllo al primo lancio di uno script del laboratorio, che ha lasciato partire le code).

### 50.5 Che cosa non è stato fatto, e perché

- **La parte 4** (l'iPad): saltata, l'iPad non era collegato.
- **Fermate alle 23:01:13 e non rifatte** (di giorno solo lavoro silenzioso; ripartono col via libera o dalle 23): i voti «pieno» e «doppioni» e lo
  zero di Xiaomi oltre il banco; le tre regole delle righe di Apple con la sola lettura di Apple (tutte, senza doppioni, fuori dalle testatine); la
  regola «se anche Xiaomi la legge» oltre il banco; la verifica delle due velocità con GLM e la seconda con Xiaomi.
- **Il metro dei blocchi** e la stima pesata sul corpus per il voto: non fatti.
- *Nota del 1° dicembre*: le corse fermate e quelle mai partite sono state fatte nella notte del 30 novembre (§ 51.1); il «circa cinque parole in più
  per ogni parola ritrovata» del § 50.2, misurato con la catena, è circa 1,6 sulle pagine pulite e circa 6 sulle rovinate; la frazione al 30 per cento
  del § 50.3 dipende dall'ordine dei pari (§ 51.2, voce 4).

### 50.6 Riproducibilità

Strumenti in `strumenti/` del laboratorio: `voto.py` (voto, zeri, regole della parte 2), `coda_lettore.sh` e `corsia.sh` (corse), `stato_misura.sh`,
`misura.sh`, `misura_banco.sh` (misure), `confronto_stati.py` (intervalli), `tabella_parte1.py`, `parte2_righe_apple.py` e `tabella_parte2.py`,
`due_velocita.py` e `cache_due_velocita.py`, `identita_vie.py`, `spezzate.py`, `prova_righe_apple.sh`; impronte nel referto del laboratorio. Uscite in
`uscite/20261129_0e97857_mac6_*` (cartelle nuove, nessuna sovrascritta); misure in `banco_ocr/migliorie/misure/20261129_0e97857_mac6_m_*` e in
`misure/20261129_parte1/`, `20261129_parte2/`, `20261129_parte3/` del laboratorio; cache del voto in `cache_voto/`. Il testo delle cache e delle uscite
contiene testo dei volumi: resta nel laboratorio.

## 51. Notte del 30 novembre — le misure rimaste del § 50, le lacune dei dati per lo speciale (30 novembre - 1° dicembre 2026)

> Via libera del maintainer dalle 23 alle 8:30; ordine: disco, misure rimaste, primi passi (frasi § 8), lacune. Codice misurato: lo stesso del § 50
> (via delle scansioni del Mac della build 6, codice dell'app `0e97857`, identico a main `8262130` in `app/`, officina `20261129_933867f_mac5+`),
> stesse cache dei lettori, stesso materiale, stessi metri (`misure_m.py` `a47ed856…`, `vere_m.py` `ea517fb6…`). Stati nuovi col prefisso
> `20261130_0e97857_mac6`. Corse staccate dalla sessione (setsid) e con `caffeinate`; tutte exit 0. Laboratorio come nel § 50 (diario, sezione «Notte
> del 30 novembre»). Tutto ciò che sta nel § 51.2 è stato scelto dopo aver visto i dati: **esplorativo**. Nessun testo dei volumi.

### 51.0 Il lettore di Apple, terza giornata (campo)

La base rifatta stanotte (Apple dal vivo, GLM e Xiaomi dalla cache; 23:03-23:25) contro quella del 29 (`identita_vie.py`): Apple **1.195 letture
identiche su 1.196** (l'unica diversa: una riga, una lettera su 94, su una pagina del banco rovinato); GLM 1.183 su 1.183; Xiaomi 1.196 su 1.196. Dal 28
al 29 erano cambiate 8 pagine (§ 50.0); dal 29 al 30 una lettera. Gli stati del 29 restano confrontabili con quelli di stanotte e non sono stati rifatti.

### 51.1 Le misure rimaste del § 50.5 (campo)

- **Lo zero di Xiaomi su tutto il materiale**: il testo delle righe finali della via di Xiaomi rimesso come cache nella via GLM ridà la via di Xiaomi in
  1.175 letture su 1.183 e i metri al decimale (livello B con l'estensione, pulita, 1,925 contro 1,924). Ciò che il voto con la base Xiaomi cambia è
  del voto.
- **Le varianti del voto su tutto il materiale** (parole perse per pagina; tra parentesi il metro per documento del banco):

| variante | banco pulita | banco rovinata | livello B con l'estensione, pulita | rovinata | ruotate | vere (14) |
|---|---|---|---|---|---|---|
| GLM da solo | 2,10 (1,33) | 2,22 (1,38) | 2,52 | 2,58 | 1,94 | 2,80 |
| voto, base GLM, stretto | 1,88 (1,12) | 2,08 (1,24) | 2,00 | 2,03 | 1,87 | 1,73 |
| voto, base GLM, pieno | 1,88 (1,13) | 2,08 (1,26) | 2,17 | 2,21 | 1,87 | 1,78 |
| voto, base GLM, doppioni | 1,88 (1,13) | 2,08 (1,24) | 2,00 | 2,04 | 1,87 | 1,73 |
| voto, base Xiaomi, pieno | 1,81 (1,09) | 2,03 (1,23) | 2,17 | 2,21 | 1,83 | 2,04 |
| voto, base Xiaomi, doppioni | 1,81 (1,08) | 2,01 (1,22) | 2,16 | 2,19 | 1,82 | 2,04 |
| Xiaomi da solo | 1,80 (1,13) | 2,00 (1,23) | 1,92 | 1,96 | 1,82 | 2,29 |

  Lo «stretto» e il «pieno» di base Xiaomi del 29, gli altri di stanotte. Le varianti con base Xiaomi perdono sul livello B 919-994 parole in più di
  Xiaomi da solo, il «pieno» di base GLM 698 in più dello «stretto», quasi tutte su **due pagine lette come sommario fittizio** (le stesse del § 50.1: 325
  parole per forma su una, 193 sull'altra); lo «stretto» e il «doppioni» di base GLM no. Nessuna variante batte lo «stretto» di base GLM su tutto il
  materiale; «doppioni» gli è pari al centesimo; le varianti con base Xiaomi perdono qualche centesimo in meno sul banco e sulle ruotate (differenza non
  misurata con l'intervallo), ma con il «pieno» sono fragili sul livello B. Note agganciate sul banco pulito fra 64 e 71 per tutte le varianti (GLM 65,
  Xiaomi 69). Sul livello B i confronti con Apple risentono del difetto delle testatine (§ 51.2, voce 8); fra le varianti, che le tolgono tutte, no.
- **Le quattro regole delle righe che legge solo Apple, misurate con la catena** (le righe tolte dalla via GLM rimesse con la forma di Apple; parole
  perse per pagina, tra parentesi per documento; parole in più per mille parole vere; testatine nel flusso):

| regola | banco pulita | banco rovinata | livello B, pulita | testatine (banco / livello B) | vere (14) |
|---|---|---|---|---|---|
| GLM, nessuna riga rimessa | 2,10 (1,33); in più 32,9 ‰ | 2,22 (1,38); 38,6 ‰ | 2,52 | 41 su 333 / 86 su 542 | 2,80 |
| tutte | 1,36 (0,60); +12,0 ‰ [+7,3; +18,2] | 1,32 (0,50); **+52,0 ‰** | 0,90 | 74 / 342 | **0,88** |
| solo nuove | 1,60 (0,82); +5,7 ‰ | 1,77 (0,91); +9,5 ‰ | 1,33 | 73 / 324 | 1,19 |
| nuove fuori dalle testatine | 1,97 (1,19); +4,0 ‰ | 2,09 (1,25); +4,8 ‰ | 2,25 | 41 / 89 | 1,59 |
| solo se le legge anche Xiaomi | 1,96 (1,19); +0,75 ‰ | 2,12 (1,28); +2,1 ‰ | 2,10 | 43 / 90 | 2,01 |

  Differenze contro GLM sul banco pulito: tutte −0,73 [−1,07; −0,44], nuove −0,50 [−0,74; −0,30], fuori −0,13 [−0,23; −0,05], Xiaomi −0,14 [−0,34; −0,005];
  sulle vere tutte −1,92 [−3,42; −0,93]. **Parole ritrovate per parola in più** (banco, *dedotto* dalle differenze appaiate): tutte circa 1,6 in più per
  ogni parola ritrovata sulla pulita e 5,8 sulla rovinata; nuove 1,1 e 2,1; fuori 3,2 e 3,6; Xiaomi 0,5 e 2,1. Il § 50.2 stimava dal conto delle righe
  «circa cinque» (pulita e rovinata insieme): con la catena il costo dipende molto dalla forma, e il guadagno è grande. Sul livello B la verità di pagina
  sola legge le testatine (§ 50.2): le regole che rimettono le testatine vi guadagnano parole che sono testatine.
- **Le verifiche delle due velocità con la catena** (le 420 pagine scelte della frase 5.10): GLM sul 30 per cento parole perse composte 1,822, catena
  1,821; Xiaomi rifatta (righe finali della sua via) 1,563 e 1,570; plausibili e parole in più uguali al decimale; rumore udibile più basso con la catena
  (il filtro della notazione della via GLM tocca anche le pagine di Apple).

### 51.2 Le lacune dei dati per lo speciale (campo; *esplorativo*)

Elenco e metodo scritti nel diario alle 23:15, prima di misurare. In ordine di utilità per la trasmissione:

1. **La richiesta classica di Apple nella via di oggi** (`--variante classica` dell'officina: la richiesta `VNRecognizeTextRequest` che l'app ha già
   come ripiego, spenta per la decisione 28; nessuna modifica al codice). Via di Apple, classica contro quella di oggi: banco pulita 2,39 → 1,76 per
   pagina (per documento **1,57 → 1,00**), −0,63 [−0,91; −0,35]; rovinata 1,46 → 1,05 per documento; livello B 2,24 → **1,55** (−0,69 [−1,10; −0,37]) e
   2,10 → 1,66; ruotate 1,03 → 0,57; vere 5,29 → 2,01 (−3,28 [−8,45; −0,55]). Lettere 0,20 → 0,09, cifre 0,91 → 0,57, plausibili 2,77 → 1,71 ‰, note
   agganciate 35 → 49, asterischi a inizio nota 40 → 3. Contro i modelli (classica meno modello): banco pulita GLM −0,34 [−0,76; +0,04], Xiaomi −0,05
   [−0,41; +0,31]; livello B GLM **−0,97 [−1,65; −0,26]**, Xiaomi −0,38 [−0,89; +0,28]; ruotate tutti fuori dallo zero (Xiaomi −1,25). Costi:
   **testatine nel flusso 63 → 83** su 333 (livello B 346 → 365), segni di paragrafo letti sul livello B 358 → 333 su 418, cifre e lettere ancora peggio
   dei modelli (cifre 0,57 contro 0,16 di GLM e 0,06 di Xiaomi), rumore udibile 1,54 contro 0,63 di Xiaomi. Nella via GLM le righe della classica cambiano
   poco (note agganciate sulla rovinata 54 → 72). **Ma il confronto coi modelli risente del difetto delle testatine (voce 8)**: senza le pagine col
   difetto, banco pulita, classica 1,83, GLM 1,56 (GLM meno classica −0,27 [−0,58; +0,05]), Xiaomi 1,32 (−0,52 [−0,80; −0,25]); rovinata 2,03, GLM 1,66
   (−0,37 [−0,64; −0,10]), Xiaomi 1,38 (−0,65 [−0,85; −0,44]); livello B pulita 1,96, GLM 1,30, Xiaomi 1,04 (intervalli che toccano lo zero); ma quel
   sottoinsieme toglie i codici: **con la verità senza testatine (voce 9) la classica è pari a GLM** (banco 0,98 contro 0,95 per documento; pesato sul
   corpus 1,40 contro 1,91, intervallo che passa lo zero) **e dietro a Xiaomi** (banco 0,76; −0,31 [−0,57; −0,05] per pagina). Il calo contro la
   richiesta di oggi va dal 16 al 37 per cento secondo materiale e metro (il più piccolo sul livello B senza il difetto). Sulle ruotate resta la migliore anche senza testatine nella verità (0,42 contro Apple di oggi 0,68, GLM 1,33,
   Xiaomi 1,23).
   **1 bis. Tempo ed energia della classica** (metodo nel diario prima della misura; `energia_classica.py`; libro scansionato di 300 pagine della T29 e
   la sua prima pagina, due passate a ordine invertito, 4 minuti di riposo, metodo degli accumulatori del § 49.2; 1° dicembre 00:08-00:50): richiesta
   di oggi 0,313 secondi e 4,37 joule netti a pagina (passate 0,314 e 0,312; 4,28 e 4,47), 94 secondi per il libro, 0,36 Wh netti; classica **0,233 secondi
   e 4,42 joule** (0,234 e 0,233; 4,41 e 4,43), 70 secondi, 0,37 Wh; picco di memoria 2,33 e 2,35 GB. Più veloce di un quarto, con la stessa energia
   (la potenza è più alta mentre lavora). La richiesta di oggi torna col § 49.2 (0,32 secondi e 4,4 joule con la build 5).
2. **Il lettore di Apple cambia ancora?** No, dal 29 al 30 (§ 51.0).
3. **Le cifre** (cifre sbagliate per cento cifre vere; dati del 29): banco pulita Apple 0,91 (78 su 8.538), GLM 0,16, Xiaomi 0,06, voto 0,16; rovinata
   0,76, 0,20, 0,11, 0,18; livello B con l'estensione 0,70 (255 su 36.206), 0,06, 0,08, 0,06; ruotate 0,72, 0,00, 0,20, 0,00; vere 0,99 (11 su 1.107), 0,
   0, 0. Ogni differenza contro Apple esce dallo zero (banco pulita GLM −0,75 [−1,05; −0,46]), tranne sulle vere, dove l'intervallo arriva allo zero
   ([−2,00; 0,00]).
4. **Le due velocità con la soglia scelta su metà del materiale.** Documenti divisi a caso in due metà (seme 20261130); frazione scelta sulla taratura
   (0,15 per Xiaomi, 0,10 e 0,15 per GLM), soglia assoluta applicata alla prova: Xiaomi sul 14,5 per cento delle pagine 1,69 contro Xiaomi su tutte 2,13
   (−0,44 [−0,62; −0,25] per pagina, [−0,78; −0,11] per documento), nell'altra direzione 1,50 contro 1,73 (−0,22 [−0,41; −0,01], per documento [−0,54;
   +0,06]); GLM −0,68 e −0,47, fuori dallo zero anche per documento. **Il controllo ha trovato un difetto della 5.10**: il segnale combinato ha molte
   pagine a pari valore (righe corte zero su 903 pagine, nessuna tabella o indice su 1.319) e `due_velocita.py` le ordinava per posizione nell'elenco
   (prima il banco). Al 30 per cento Xiaomi: 1,563 coi pari per posizione, 1,623 col rango medio, **1,672 in media coi pari a caso** (fra 1,613 e
   1,735 nel 95 per cento di 200 ordini: è la variabilità dell'ordine, non un intervallo di confidenza); col rango percentile della prova su metà
   1,755 (contro Xiaomi su tutte −0,17 [−0,29; −0,05] per pagina, per documento [−0,36; +0,01]); GLM 1,822, 1,923, 1,954 (fra 1,870 e 2,044).
   **E il vantaggio non regge al difetto delle testatine (voce 8)**: sulle 910 forme di pagina senza il difetto (303.460 parole vere; segnale
   ricalcolato lì; `due_velocita_pulita.py`) Apple da solo 2,42, Xiaomi su tutte 1,16, GLM su tutte 1,42; Xiaomi sul 30 per cento 1,26 col rango medio e
   1,33 coi pari a caso, +0,10 [−0,02; +0,26] contro Xiaomi su tutte (dall'87 al 92 per cento del guadagno con il 33 per cento del tempo, *dedotto*); sul
   50 per cento 1,19 (+0,03 [−0,07; +0,15]); GLM sul 30 per cento 1,45 (+0,04 [−0,09; +0,20]), sul 50 per cento 1,41. Sulle 490 col difetto Xiaomi su
   tutte perde 2,89 e Apple 1,81: è da lì che veniva il vantaggio. La prova su metà mescolava gli stessi materiali. **Per materiale**
   (`due_velocita_materiale.py`, stessa scelta): banco Apple 2,51, Xiaomi su tutte 1,35, al 30 per cento 1,79 (0,62 del guadagno; +0,44 [+0,32;
   +0,57] per pagina, [+0,17; +0,71] per documento), con metà delle pagine lente 1,58 (0,80; +0,23 [+0,15; +0,31], per documento [−0,05; +0,49]); livello B
   Apple 2,51, Xiaomi 1,06, al 30 per cento 1,02 (lì la perdita di Apple sta quasi tutta su 31 pagine di tabelle, sommari e indici, che il segnale
   manda a Xiaomi; senza di esse, pulita, Apple 1,36, GLM 1,08, Xiaomi 1,01, campo della revisione). **La 5.10 si corregge**: la lettura a due
   velocità recupera da circa metà a nove decimi del guadagno con un terzo del tempo (meno sul banco), e con metà si avvicina senza raggiungerlo; non
   lo batte. Con la verità senza testatine su tutte le 1.400 forme (voce 9) il quadro è lo stesso (79-86 per cento in tutto, 0,55 sul banco, 0,92 sul
   livello B al 30 per cento).
5. **Xiaomi compresso contro piena precisione** (misure del giro 2, 178 pagine del banco, metro per pagina dei lettori al banco): parole perse pulita
   1,906 contro 1,894 (−0,012 [−0,026; −0,002]), rovinata 1,930 contro 1,963 (+0,032 [−0,012; +0,114]); lettere 0,063 e 0,062; su 178 pagine 7 diverse
   nella pulita. Legge come a piena precisione.
6. **Le 14 pagine vere** (8 documenti, 5 gruppi): GLM contro Apple −2,49 punti, per pagina [−9,24; +1,45], per documento [−7,40; +1,49], per gruppo
   [−4,42; +2,19]; Xiaomi −3,00 ([−9,34; +0,53], [−7,59; +0,29], [−4,53; 0,00]); voto −3,57 ([−10,27; +0,10], [−8,51; −0,22], [−4,84; −0,29]).
   **Metà della differenza fra Apple e i modelli viene da una pagina sola.**
7. **Un metro nuovo: l'ordine delle parole** (`ordine_m.py`: per pagina, le parole vere ritrovate nell'ordine giusto, sottosequenza comune più lunga,
   contro quelle ritrovate comunque; la differenza è «fuori posto»; verità con l'ordine della lettura dell'iPad sul PDF col testo; senza la finestra
   delle pagine vicine). Fuori posto, per cento delle parole vere:

| lettura | banco pulita | banco rovinata | livello B, pulita | livello B, rovinata |
|---|---|---|---|---|
| via di Apple | 2,98 | **7,37** | 1,77 | **8,51** |
| via di Apple, richiesta classica | 3,62 | 7,41 | 2,13 | 8,68 |
| via GLM | 2,78 | 3,29 | 1,39 | 1,68 |
| Xiaomi | 2,56 | 3,49 | 1,60 | 2,29 |
| voto, base GLM, stretto | 2,77 | 3,25 | 1,48 | 1,81 |

   Sulla rovinata GLM contro Apple −4,09 [−5,45; −2,85] (banco) e −6,83 [−7,64; −6,01] (livello B); sulla pulita le differenze sono piccole (livello B GLM
   −0,38 [−0,71; −0,08]). Sul livello B metà delle parole fuori posto di Apple sulla rovinata stanno in 69 pagine su 485: non è un caso isolato. Le righe
   grezze di Apple sono le stesse fra pulita e rovinata (3 pagine guardate); cambiano le regioni del modello d'impaginazione e nelle righe finali
   compaiono salti all'indietro: il disordine viene dalla catena che rimette alcune righe fuori posto (*dedotto* da 3-5 pagine), e la via GLM non ne
   risente perché l'ordine del testo è quello di GLM.
8. **Il difetto delle testatine nella verità di pagina sola** (trovato dalla revisione indipendente, ricontato: `testatine_split.py`,
   `situazioni_testatine.py`, `confronto_pulito.py`, `due_velocita_pulita.py`). Sulle pagine che sono documenti di una pagina sola la verità (la
   lettura dell'iPad della pagina col testo) contiene le testatine, perché senza la ripetizione fra le pagine l'app non le riconosce (frase 7.10); la
   via di Apple le tiene, i modelli le tolgono come devono: il metro delle parole perse premia Apple. Riguarda 204 delle 485 pagine del livello B con
   l'estensione (102.903 delle 199.166 parole vere) e 26 delle 179 del banco (10.471 parole). Parole perse per pagina, pulita:

| pagine | Apple | classica | GLM | Xiaomi | voto |
|---|---|---|---|---|---|
| livello B col difetto (204) | 1,97 | 1,16 | 3,67 | 2,75 | 2,70 |
| livello B senza (281) | **2,53** | 1,96 | **1,30** | **1,04** | 1,24 |
| banco, pagine sole col difetto (26) | 1,59 | 1,40 | 4,56 | 4,03 | — |
| banco senza il difetto (153) | **2,56** | 1,83 | **1,56** | **1,32** | 1,42 |
| ruotate senza testatine nella verità (42) | 0,68 | 0,42 | 1,33 | 1,23 | — |

   Senza il difetto, contro Apple: banco GLM −1,00 [−1,35; −0,64], Xiaomi −1,24 [−1,63; −0,85]; livello B GLM −1,23 [−2,49; −0,19], Xiaomi −1,49 [−2,84;
   −0,37]. Le 58 pagine dei codici e 42 delle 43 a due colonne del livello B hanno tutte il difetto: il vantaggio di Apple sui codici (§ 49.5) non si
   può separare. Per tipo di pagina, senza il difetto, i modelli perdono meno di Apple in molti tipi (titoli GLM 0,78, Xiaomi 0,76, Apple 3,78; note
   presenti 1,20, 1,07, 1,48), non in tutti (elenchi, pagine dense, maiuscoletto: Apple meglio); su tabelle, sommari e indici Apple resta molto peggio. Regole delle righe di Apple senza il difetto (livello B pulita):
   GLM 1,30, tutte 1,00, nuove 1,36, fuori 1,28, Xiaomi le legge 1,29. **Cambiano**: la 5.10 (voce 4), la 4.22 (voce 1); **vanno avvertite** le frasi
   già pubblicate che confrontano Apple coi modelli sul livello B o sulle stime pesate che lo usano: 1.4, 3.10, 4.18, 5.4 (note nelle frasi, voce 7.13).
   La stima pesata sul corpus del § 48 (Apple 1,84, GLM 3,07) usa il livello B: rifatta nella voce 9. Avvertenza: togliere le pagine col difetto
   toglie anche i codici e le pagine a due colonne, dove il lettore di Apple va bene; la stima giusta è quella della voce 9.
9. **Una verità senza testatine per le pagine prese da sole** (metodo scritto nel diario prima di lanciare le corse, ma con un'ora sbagliata nel
   titolo, 01:12 invece di prima delle 01:07, quando sono cominciate: dalle date dei file non si può verificare; `vst_m.py`, seconda versione, che toglie dalla
   verità dei documenti di una pagina le parole delle righe che il metro stesso chiama testatine e piè di pagina, `numeri.furniture_pagina`, una
   occorrenza per parola, e lascia com'è la verità dei documenti di più pagine; stati `…_m_vstb_*`; stima pesata con `pesata_corpus.py` del 28 novembre
   senza modifiche). Parole tolte: banco 387 su 14.775 (32 documenti di una pagina; nel metro del testo ne entrano 26, 297 parole su 10.471), livello B
   2.788 su 102.903 (204 pagine), ruotate 336 (30 pagine). Le testatine che un lettore tiene diventano parole in più (Apple sulle ruotate 16,9 per mille
   contro 3-4 dei modelli). **Avvertenza** (campo della revisione indipendente): la regola tocca anche righe di corpo nella fascia dell'8 per cento (sulle
   pagine toccate del livello B 112 righe di almeno dieci parole, 40 sui codici); delle parole tolte i modelli ne avevano perse circa due su tre e Apple
   una su dieci, quindi sono soprattutto testatine, ma sui codici la regola perdona a Xiaomi 778 parole mentre lo scarto fra Apple e Xiaomi lì è di circa
   80: il confronto fra Apple e Xiaomi sui codici dipende anche dalla regola; i numeri di pagina da soli restano nella verità (un piccolo vantaggio ad
   Apple). Parole perse:

| lettura | banco, per documento (pulita / rovinata) | livello B, per pagina (pulita / rovinata) | ruotate | pesato sul corpus (pulita) |
|---|---|---|---|---|
| via di Apple | 1,56 / 1,43 | 2,14 / 1,97 | 0,94 | 1,79 (prima 1,92) |
| via di Apple, richiesta classica | 0,98 / 1,03 | 1,46 / 1,55 | 0,52 | 1,40 (prima 1,52) |
| via GLM | 0,95 / 1,01 | 1,58 / 1,64 | 1,09 | 1,91 (prima 3,07) |
| Xiaomi | 0,76 / 0,86 | 1,04 / 1,08 | 0,96 | 1,11 (prima 2,23) |
| voto, base GLM, stretto | 0,76 / 0,89 | 1,12 / 1,15 | — | — |

   Differenze appaiate: banco per pagina GLM contro Apple −0,64 [−1,02; −0,25], Xiaomi −0,94 [−1,32; −0,55]; livello B GLM −0,56 [−1,33; +0,15], Xiaomi
   −1,10 [−1,79; −0,52]; pesato sul corpus GLM contro Apple +0,12 [−0,62; +0,89], Xiaomi contro Apple −0,68 [−1,23; −0,25], Xiaomi contro GLM −0,80 [−1,51;
   −0,23]; classica contro GLM, banco −0,01 (GLM meno classica, [−0,33; +0,32]), pesato +0,51 [−0,22; +1,32]; classica contro Xiaomi, banco −0,31 [−0,57;
   −0,05], pesato −0,29 [−0,82; +0,12]; ruotate classica contro Apple −0,42 [−0,70; −0,18]. Per tipo (livello B pulita): codici Apple 1,39, GLM 3,11,
   Xiaomi 1,17, classica 1,16; due colonne 1,37, 3,16, 1,23, 1,19; tabelle 14,96, 5,76, 2,36, 15,04; sommari e indici 10,20, 2,27, 1,00, 10,02; titoli
   2,55, 1,79, 0,99, 1,83; pagine con molte note 3,28, 0,93, 0,82, 1,25. Due velocità (`due_velocita_vst.py`, 1.400 forme): Apple 2,06, Xiaomi su tutte
   1,16; Xiaomi sul 30 per cento 1,28 (rango medio) e 1,34 (pari a caso), dal 79 all'86 per cento del guadagno, +0,13 [+0,04; +0,23]; sul 50 per cento
   1,21 e 1,24 (+0,06 [−0,01; +0,14]); banco 0,55 e 0,73 del guadagno, livello B 0,92 e 0,98. **In sintesi**: Xiaomi perde meno di tutti quasi
   ovunque; GLM e il lettore di Apple pesati come nel corpus sono pari (GLM meglio su tabelle, indici e note dense, Apple sui codici a due colonne, dove
   perde meno di metà di GLM e poco più di Xiaomi); la richiesta classica è pari a GLM; la 5.10 corretta regge. Correzioni nelle frasi 1.4, 3.10, 4.18,
   4.22, 5.4, 5.10 e 7.13.
   *Corretto il 1° dicembre* (revisione globale, § 52.9): con lo strumento delle stime pesate corretto la colonna «pesato sul corpus» diventa Apple
   1,76 (prima 1,90), classica 1,37 (1,50), GLM 1,90 (3,06), Xiaomi 1,11 (2,22); GLM contro Apple +0,14 [−0,60; +0,91], Xiaomi contro Apple −0,65
   [−1,20; −0,23], Xiaomi contro GLM −0,80 [−1,51; −0,23], classica contro GLM (GLM meno classica) +0,53 [−0,20; +1,33], Xiaomi meno classica −0,26
   [−0,80; +0,14] (campo). Raggruppando per volume invece che per pagina, sul banco GLM contro Apple diventa [−1,44; +0,07] e la classica contro Xiaomi
   [−0,14; +0,64]: non sono sicuri; Xiaomi contro Apple regge ([−1,86; −0,13]).

**In proposta, fuori dal tempo della notte**: una verità senza testatine scritta per bene per le pagine prese da sole (la voce 9 le toglie con la
regola del metro: una riga di corpo nella fascia dell'8 per cento verrebbe tolta anche lei, e una testatina di una parola sola, come il numero di
pagina, resta), e con essa la
rete del banco come riferimento; una prova d'ascolto alla cieca del maintainer al posto del giudice-modello; la verità su più scansioni vere;
l'iPad; un secondo campione alla cieca per Surya contro Xiaomi (6 pagine) e per i dubbi del correttore; il correttore sul flusso intero; l'energia delle
strategie combinate misurata a Mac fermo; le verità della ricerca fatte a mano su un campione; il perché del disordine sulle rovinate, pagina per pagina.

### 51.3 Riproducibilità

Strumenti nuovi in `strumenti/` del laboratorio (impronte SHA-256, primi otto caratteri): `lancia_notte.sh` `04d5d243`, `base_glm_notte.sh` `27456403`,
`lancia_classica.sh` `2f3afab3`, `classica_glm.sh` `4057b94b`, `staccato.py` `19e59d51`, `misura_notte.sh` `9d2f9b78`, `confronto_metri.py` `b368a516`
(cresciuto stanotte solo per aggiunte: conteggi, parole in più, le ruotate), `verifica_due_velocita.py` `8ae01db9`, `xiaomi_q8_hf.py` `4e8f6a63`,
`vere_gruppi.py` `28c12c81`, `due_velocita_meta.py` `2bcff800`, `due_velocita_pareggi.py` `77807e5f`, `ordine_m.py` `a8a3a63d`, `ordine_conti.py`
`12c4838d`, `ordine_blocchi.py` `98de548c`; dopo la revisione indipendente `testatine_split.py` `b9b45092`, `situazioni_testatine.py` `0d203a73`,
`confronto_pulito.py` `1407da8e`, `due_velocita_pulita.py` `354a1a3e`, `due_velocita_materiale.py` `6bd538fc`, `energia_classica.py` `b707bef8` (uscite
in `misure/20261201_energia_classica/`); per la voce 9 `vst_m.py` `6f2272fe`, `vst_tutti.sh` `2da4e9cc`, `situazioni_vst.py` `474480b4`,
`due_velocita_vst.py` `baaa45ef` e, senza modifiche, `giro_scansioni_ricerca_build_20261128/strumenti/pesata_corpus.py` (`3b4cfd56…`). Revisione indipendente in tre letture (referto `referto/REVISIONE_INDIPENDENTE_NOTTE.md` del laboratorio): ogni
numero ricontato; i rilievi bloccanti (5.10, 4.22, 4.21, 8.3, poi il «nove decimi» della 5.10) corretti prima della fusione; verdetto finale «da fondere».
Uscite in `uscite/20261130_0e97857_mac6_*`; misure in `banco_ocr/migliorie/misure/20261130_0e97857_mac6_m_*`
e `20261129_0e97857_mac6_m_ordine_*`; conti in `misure/20261130_lacune/`. Nessuna cartella di misura sovrascritta (una prima corsa dell'ordine sul
livello B con un aggancio sbagliato è tenuta com'è e dichiarata nel diario).

## 52. Giro «campione pubblico e revisione globale» — materiale pubblico nuovo, lettori al loro meglio e vie dell'app, revisione globale (1-2 dicembre 2026)

> Perimetro: solo laboratorio e documenti; il codice delle app non cambia. Codice misurato: la via delle scansioni del Mac della **build 6**
> (`0e97857`, identico a main in `app/`), officina `giro_chiusura_misure_correttore_20261128/officine/20261129_933867f_mac5+` (impronta
> `5445059a…`). Laboratorio `~/Developer/scabopdf-mac-lab/campione_pubblico_20261201/` (diario, `METODO.md`, registri delle fonti, strumenti con
> le impronte, uscite e misure in cartelle nuove col prefisso `20261201_0e97857_mac6`). Il materiale nuovo si chiama **campione pubblico** e sta a
> parte: i suoi numeri non si mescolano a quelli del banco, del livello B e delle scansioni vere dei giri precedenti, e ogni frase nuova dice su
> quale materiale vale. Nel repo solo numeri e descrizioni per caratteristiche: nessun titolo, autore, nome di file d'origine, nessun testo.
> Etichette: campo, fonte, dedotto, non verificato.

### 52.0 Il metodo, fissato prima delle corse (`METODO.md` del laboratorio, scritto alle 10:05 del 1° dicembre; le deviazioni, tutte prima di ogni corsa e di ogni uscita, nel suo registro e qui sotto)

*Impronta* (corretto dopo la revisione, fase C): l'impronta delle 10:05 (`63ef1e0c…`) oggi è impossibile da controllare, perché le deviazioni sono state
scritte in fondo allo stesso file (alle 11:02 `8390504c…`, nel registro delle impronte) e una copia delle 10:05 non c'è; alle 15:00 una voce sulle
ore delle corse, chiesta dalla revisione (`8ac8607b…`). Per il prossimo giro: una copia congelata del metodo e un registro che cresce solo in fondo.

**Il materiale, in due strati** (campo; scelta con regole fisse scritte nei programmi di scelta prima di scaricare; nessuna pagina scelta a mano).
- **W, scansioni vere con la trascrizione convalidata**: pagine di it.wikisource con la scansione accanto al testo «convalidato», cioè riletto da
  due persone diverse (fonte: https://wikisource.org/wiki/Help:Page_status, 1° dicembre). Candidati: gli indici interamente convalidati trovati
  con ricerche salvate, in ordine d'impronta del titolo; per ciascuno, una corsa di 4 pagine consecutive convalidate fuori dal primo 8 per cento
  (i fogli brevi: tutte le convalidate), con almeno 120 segni per pagina (40 per atti e giornali), almeno il 35 per cento di parole del lessico
  italiano della pipeline, senza errata corrige, annotazioni a lato o testo greco, scelta con l'impronta più piccola. **25 documenti, 91 pagine,
  22.848 parole di verità**: stampe del Cinque e Seicento 6 documenti e 24 pagine, del Settecento 5 e 20, libri dell'Ottocento 5 e 20, atti,
  leggi, bandi e regolamenti fino al 1925 6 e 18, giornali 2 e 5 (un terzo giornale scartato per la risoluzione), una rivista dell'Ottocento 1 e
  4. Immagini: la pagina resa da Wikimedia dalla scansione, in larghezze fisse (960 pixel 20 pagine, 1.280 37, 1.920 21, 3.840 13), messa
  senza ricompressione in un PDF di sole immagini per documento (zero caratteri di testo, controllato); 40 pagine a colori, 51 in grigio o in
  bianco e nero; 26 su carta ingiallita (regola sull'immagine: saturazione della carta almeno 0,08 e rosso oltre il blu di 12 livelli).
- **D, documenti nati digitali col loro testo**, rifatti come scansioni pulite e rovinate con la ricetta del banco (§ 4.1; seme 20261201):
  Gazzetta Ufficiale 2026 (4 fascicoli), resoconti stenografici della Camera 2026 (3 sedute), Annuario statistico italiano 2025 dell'ISTAT (4
  capitoli: testo, grafici e tavole), relazioni annuali 2025 di quattro società quotate (pagine di tabelle); i documenti scelti in ordine
  d'impronta di una chiave fissa (per le società: le prime quattro, delle 35 del FTSE MIB con sede in Italia, di cui due ricerche e una pagina del
  sito hanno dato la relazione 2025 in italiano; tre scartate prima, due perché non trovata, una perché solo in inglese). Estratti di **5 pagine
  contigue** (la catena dell'app riconosce testatine e piè di pagina dalla ripetizione: la lezione del livello B, frase 7.10): **15 documenti,
  75 pagine**, tre forme; 31 pagine a due colonne (regola del laboratorio del § 49.8), 23 con almeno un quarto di segni numerici (tabelle).
- **Fonti e licenze** (registro per documento con fonte, indirizzo, data, motivo, impronta, nel laboratorio): opere di pubblico dominio e atti
  ufficiali per W (licenza del file dichiarata da Wikimedia: «Public domain» per tutti e 25), atti ufficiali dello Stato per Gazzetta e Camera
  (art. 5 della legge 633/1941), licenza Creative Commons Attribuzione 4.0 per l'ISTAT, bilanci pubblicati per obbligo di legge usati solo in
  laboratorio; le trascrizioni di Wikisource (CC BY-SA) restano nel laboratorio. Scaricato con calma, senza account: una richiesta ogni 7 secondi
  verso Wikimedia (limite dei client anonimi, 10 al minuto; fonte: https://www.mediawiki.org/wiki/Wikimedia_APIs/Rate_limits, 1° dicembre),
  nessun programma; 114 MB di fonti.

**La verità.** W: il corpo convalidato reso dal sito, con le note in fondo alla pagina e le didascalie, **senza** testatina, numero di pagina,
segnatura e richiamo a fondo pagina (stanno nella testatina e nel piede della pagina di Wikisource, e vanno fra le parole «da non leggere ma non
inventate») e senza i numeri di richiamo delle note (il sito li numera da sé); nessuna correzione a mano. È indipendente dai lettori in gara;
il suo errore si stima con una **verifica alla cieca** di un campione fissato prima (una pagina per tipo) da parte di un sotto-agente nuovo,
parola per parola contro l'immagine. D: la lettura della catena dell'iPad sul PDF col testo dell'estratto, come la verità del banco (§ 4.3):
dipende dalla stessa catena delle vie dell'app (lo era anche nel banco) ma non dai lettori d'immagini.

**I lettori, al loro meglio, e le vie dell'app** (stesse versioni, pesi e comandi dei giri precedenti; corse di notte, a Mac fermo, una alla
volta, sotto `sandbox-exec` senza rete e con la sonda): le quattro vie dell'app (Apple con la richiesta di oggi, Apple con la richiesta classica,
GLM-OCR Q8, Xiaomi-OCR-0 come voce provvisoria, i due modelli dal vivo); i lettori del banco: Surya 2.5, GLM-OCR a piena precisione, Xiaomi-OCR-0 Q8
e GLM Q8 grezzi e le righe grezze di Apple (dalle stesse vie), docling 2.150.1, Granite Docling, Marker 2.2, e dots.ocr sul solo strato W se resta
tempo. **Dichiarazione d'interesse**: le vie dell'app sono del progetto stesso.

**I metri.** Quelli del banco (`numeri.testo_pagine`, § 6.1): per pagina, insieme di parole (lettere e cifre separate, minuscole, senza accenti
dopo NFC e la scomposizione NFKD, che scioglie anche la s lunga e le legature; apostrofo unificato), parole uguali, poi le non accoppiate contro le
pagine vicine (finestra di una pagina), poi l'accoppiamento per somiglianza (almeno 0,6) delle lette male; **parole perse** = parole vere senza
corrispondenza diviso parole vere, **lettere sbagliate** = distanza di modifica sulle lettere delle parole lette male diviso le lettere vere, **cifre
sbagliate** idem; le parole in più si contano a parte, per mille parole vere, per tipo, con le **plausibili inventate** isolate. Si sommano i
numeratori e i denominatori su tutte le pagine dell'insieme (non si media fra pagine); pagine con la verità vuota fuori. Due adattamenti dichiarati
prima delle corse, uguali per tutti i lettori, verità compresa: (1) le parole spezzate a fine riga col trattino si ricompongono (le trascrizioni lo
fanno già, la catena dell'app pure); (2) l'apostrofo separa le parole (nelle stampe vecchie lo spazio dopo l'apostrofo è incostante). Come
controllo, anche il metro del banco senza adattamenti. **Rumore udibile** (`rumore.py`, classi udibili a «Alcuni», § 32) e, aggiunto prima delle
corse, al netto di quello che il contatore trova nella verità della stessa pagina (sulle tabelle la classe delle ripetizioni conta anche le
ripetizioni vere). **Ordine delle parole** come nel § 51.2 voce 7. Le parole della filigrana «Digitized by Google», che sta su alcune scansioni,
vanno fra quelle da non leggere.

**Intervalli e confronti.** Intervallo al 95 per cento per **ricampionamento dei documenti** (bootstrap per gruppi, 10.000 repliche, seme 20261201,
il rapporto ricalcolato in ogni replica), e per confronto quello delle pagine; confronti fra lettori **appaiati** sulle stesse pagine; caselle con
meno di 20 pagine o di 5 documenti **indicative**. Per caratteristiche: tipo, carta ingiallita, due colonne, tabelle. Contro i libri di studio: il
banco e il livello B (codice della build 6, verità senza testatine del § 51.2 voce 9) affiancati, materiale diverso, nessun confronto appaiato.
Tutto ciò che si sceglie dopo aver visto i dati si chiama esplorativo.

**Il giudice alla cieca.** 12 pagine fissate prima di ogni uscita (6 di W, una per tipo; 6 di D pulita: Gazzetta, Camera, ISTAT, bilanci e due
fra le restanti; regola e impronta nel laboratorio), due fascicoli per pagina (via di Apple contro via GLM, via di Apple contro via di Xiaomi), le
letture come arrivano all'orecchio, in X e Y a caso, chiavi a parte; giudice un sotto-agente nuovo, che vede l'immagine e le due letture. È un
modello della stessa famiglia del revisore e dei giudici dei giri precedenti; nessun lettore in gara è di quella famiglia.

**Deviazioni, tutte prima delle corse** (registro del metodo): per l'ISTAT 5 pagine contigue qualunque dopo la copertina (nessuna corsa di 5
pagine di tabelle nei capitoli scelti); il rumore al netto (la verità contro sé stessa dava 8,4 per mille di ripetizioni sulle tabelle di D);
le immagini di W nelle larghezze fisse di Wikimedia (mio errore: le prime 40 immagini chieste a 2.200 pixel sono state respinte), con le scansioni
più strette di 960 pixel scartate (prima prova a 1.280, che scartava quasi tutte le stampe antiche); la filigrana fra le parole da non leggere.
Prova del metro con la verità contro sé stessa (D): zero parole perse, zero lettere e cifre, zero fuori posto (campo). Prova da capo a fondo, di
giorno, col solo lettore di Apple su due documenti, in cartelle a parte che non entrano nelle misure (campo).

**La verifica alla cieca della verità di W** (campo, 10:40-11:02, sotto-agente nuovo, una pagina per tipo fissata prima, parola per parola contro
l'immagine ingrandita; referto nel laboratorio, `semantica/verifica_W/VERIFICA.md`, impronta `3a0265ec…`): **32 discrepanze su 3.231 parole, 9,9
per mille**; zero sul libro dell'Ottocento e sulla stampa del Settecento, 7,3 per mille negli atti (la trascrizione legge tre volte la s lunga come
f), 7,9 nella rivista, 12,7 nel giornale (che omette anche un riquadro pubblicitario di 12 parole: 19,6 contandolo), 20,7 nella stampa del Seicento;
nel giornale e nella stampa antica le differenze sono di parole, non di lettura, e sembrano prese da un'altra edizione (dedotto dal verificatore),
anche se le pagine risultano convalidate. Conseguenze, decise prima delle corse: la verità resta com'è; **un controllo di sensibilità** con lo strato
W senza quei due documenti; e ogni numero su W dice che la verità stessa sbaglia circa una parola su cento, un errore che il margine degli
intervalli non copre.

**Quando sono girate le corse** (campo): il maintainer ha lasciato il Mac libero dalle 11:26 alle 14:15 circa del 1° dicembre («usalo a priorità»):
la coda della notte è partita allora, alimentatore collegato dalle 11:28 (le prove di una pagina per lettore, fuori dalle misure, in parte a
batteria), una corsa alla volta, nessuna corsa nuova dopo le 14:05. Fra le 11:26 e le 14:02 hanno finito le quattro vie dell'app e tutti i lettori
del banco tranne due: dots.ocr su W, partito alle 14:02, l'ho fermato alle 14:07 (finiva verso le 14:35, oltre la finestra; 3 documenti su 25,
cartella lasciata com'è e fuori dalle misure). Poi un secondo via libera del maintainer, solo per le corse da terminale, senza finestre («Pages ha
bisogno di poca computazione, quindi fai pure cose più complesse e pesanti»): alle 14:19 è partito GLM a piena precisione sulla forma rovinata
(finito alle 14:40), alle 14:41 dots.ocr su W da capo, in una cartella nuova (finito alle 15:14). Corse di giorno invece che di notte, a Mac non fermo (mie analisi in
parallelo, poi il maintainer al lavoro in un'applicazione leggera): voce nel registro delle deviazioni, **tempi indicativi**. Tutte le corse sotto
`sandbox-exec` con la sonda: **zero byte verso l'esterno** in ognuna.

### 52.1 Il materiale, per caratteristiche (campo)

- **W**: 91 pagine di 25 documenti, 22.848 parole di verità secondo il programma di scelta (col metro 22.664 senza adattamenti e 23.368 con i due
  adattamenti, che sono quelli delle misure): stampe del Cinque e
  Seicento 24 pagine (6 documenti), del Settecento 20 (5), libri dell'Ottocento 20 (5), atti, leggi, bandi e regolamenti 18 (6), giornali 5 (2: una
  pagina intera di un quotidiano del 1922 con 1.737 parole e quattro pagine a colonne di un giornale dell'Ottocento), una rivista scientifica
  dell'Ottocento 4 (1). Scansioni in bianco e nero o in grigio 51, a colori 40; carta ingiallita su 26 pagine (atti 10, libri 8, rivista 4, stampe
  antiche 4); larghezza delle immagini 960 pixel per 20 pagine, 1.280 per 37, 1.920 per 21, 3.840 per 13. Fra le stampe antiche la s lunga, le legature,
  i richiami a fondo pagina; fra gli atti manifesti e statuti, uno fotografato aperto su un fondo scuro.
- **D**: 75 pagine di 15 documenti, 74 con la verità (una pagina ISTAT che l'iPad non legge), 43.152 parole di verità: Gazzetta Ufficiale 20 pagine
  (16 a due colonne), Camera 15 (tutte a due colonne, corpo minuto), ISTAT 19 (testo, grafici e tavole; 3 pagine di tabelle), bilanci 20 (tutte di
  tabelle); in tre forme: il PDF col testo, la scansione pulita, la rovinata.

### 52.2 La verità e i suoi limiti (campo)

- **W**: il testo convalidato di Wikisource sbaglia circa **una parola su cento** (la verifica alla cieca del § 52.0: 9,9 per mille, da zero a 21 per
  mille secondo la pagina): sotto un punto percentuale le differenze fra lettori su W non si leggono; in due documenti (il quotidiano e una stampa del
  Seicento) la trascrizione sembra di un'altra edizione (controllo di sensibilità nel § 52.3). Le righe che l'app non legge per scelta (testatine,
  numero di pagina, segnatura, richiamo) sono fuori dalla verità: chi le legge prende parole in più, non perse.
- **D**: la lettura dell'iPad sul PDF col testo, come nel banco. Due limiti trovati guardando le pagine, nessuno corretto (decisione presa dopo aver
  visto i dati: si dichiara, non si aggiusta): nei capitoli ISTAT lo strato di testo ha come testo le **scritte dei grafici** (numeri degli assi e dei
  dati: su una pagina 354 delle 372 parole che quasi tutti i lettori perdono), e **27 parole spezzate dalle legature** («fi», «fl» staccati dal resto della
  parola, circa lo 0,3 per cento delle parole ISTAT). Perciò la perdita sull'ISTAT, simile per tutti i lettori tranne la richiesta classica di
  Apple (7,5 per cento contro 11-13: legge probabilmente parte delle scritte dei grafici, dedotto), misura soprattutto i grafici.
- **D, i bilanci**: anche qui la verità è parziale. La lettura dell'iPad sul PDF col testo ha il 31 per cento di parole in meno dello strato di
  testo su un bilancio (righe in mezzo alle tabelle) e il 7,9 su un altro (le intestazioni delle tabelle ripetute in cima a ogni pagina), contro
  l'1,7-4,1 per cento degli altri documenti (testatine e numeri di pagina; salvo un capitolo ISTAT col 14,6, per la pagina che l'iPad non legge,
  fuori dalle misure). L'estrazione dell'app ha tutte le parole dello strato; le perde il livello 1
  generico: sul primo bilancio solo 20 righe tolte come arredo di pagina, il resto altrove (punto preciso non verificato); sul secondo 86 righe, le
  intestazioni ripetute (diagnosi rifatta con
  `--osserva`, lettura identica alla verità). Le parole che mancano alla verità, chi le legge le prende come parole in più: sui bilanci la perdita
  vera rispetto alla pagina è più grande per tutti (dedotto).

### 52.3 Le parole perse (campo; misure `misure/20261201_1408_20261201_0e97857_mac6_misure_p/`, impronta di `metri.json` `18d5fb9b…`)

Per cento delle parole vere, variante adattata del metro, [intervallo al 95 per cento per documenti]:

| lettura | W, stampe e scritti antichi | D, scansione pulita | D, scansione rovinata |
|---|---|---|---|
| via di Apple (app, richiesta di oggi) | 19,63 [10,03; 31,95] | 13,04 [8,07; 18,89] | 12,34 [7,42; 18,12] |
| via di Apple, richiesta classica | 9,64 [6,51; 12,85] | 6,59 [3,27; 11,28] | 7,16 [3,87; 11,73] |
| via GLM (app) | 3,40 [1,75; 5,66] | 6,05 [2,92; 10,32] | 7,82 [4,46; 11,78] |
| via di Xiaomi (app, voce provvisoria) | 5,27 [3,46; 7,12] | 5,22 [2,15; 9,75] | 5,25 [2,16; 9,72] |
| Surya 2.5 | 2,28 [1,25; 3,52] | 2,55 [0,38; 5,84] | 2,72 [0,60; 5,97] |
| GLM Q8, grezzo | 2,97 [1,30; 5,33] | 3,97 [1,49; 7,38] | 5,74 [2,72; 9,34] |
| GLM a piena precisione | 3,06 [1,39; 5,22] | 5,55 [2,37; 9,15] | 5,69 [2,56; 9,36] (15:15) |
| Xiaomi Q8, grezzo | 4,90 [3,10; 6,76] | 3,12 [0,87; 6,50] | 3,17 [0,99; 6,60] |
| Marker 2.2 (modo veloce) | 7,02 [4,85; 9,13] | 5,08 [1,94; 9,68] | 5,51 [2,11; 10,71] |
| docling 2.150.1 | 13,93 [9,01; 20,01] | 4,85 [2,60; 7,96] | 5,38 [3,15; 8,39] |
| Granite Docling | 18,29 [10,03; 29,16] | 16,93 [8,84; 28,81] | 18,34 [10,46; 29,44] |
| Apple, righe grezze | 19,41 [9,76; 31,74] | 10,71 [6,55; 15,16] | 9,88 [5,78; 14,51] |
| dots.ocr Q8 | 2,16 [1,31; 3,23] (15:15) | — | — |

W 91 pagine, 25 documenti, 23.368 parole vere; D 74 pagine, 15 documenti, 43.152 parole. Le due caselle segnate «(15:15)» vengono dalle misure delle
15:15, fatte quando sono finite le due corse rimaste (§ 52.11); le altre restano quelle delle 14:08: i valori sono identici (5.634 voci in comune, tutte
uguali), ma gli estremi degli intervalli cambiano di qualche decimo fra le due misure (al più tre nella tabella, fino a nove nelle differenze
appaiate, di più nelle caselle per tipo, che sono larghe; sei confronti per sottogruppo, nessuno citato qui, passano perfino da sicuro a non sicuro o
viceversa), perché il ricampionamento usa un generatore solo per tutte le caselle: anche per questo le differenze al bordo si dicono «di poco»
(campo della revisione, rilettura). **dots.ocr su W** è alla pari con Surya (dots meno Surya −0,12 [−0,75; +0,37]); contro la via GLM −1,25 [−3,19; −0,10], di poco, e senza i
due documenti dubbi −0,32 [−0,69; +0,01], non sicuro (dots 2,13 senza i due documenti); contro GLM da solo −0,81 e contro GLM a piena precisione
−0,90, non sicuri (campo della revisione). **GLM a piena precisione sulla rovinata** 5,69: uguale a GLM compresso (−0,05 [−0,17; +0,09]: la forma
compressa legge come la piena anche sulla rovinata), contro Xiaomi da solo +2,51 [+0,64; +5,01], contro Surya +2,97 [+1,07; +5,38] (campo della
revisione per i primi due). **Differenze appaiate** (punti, [per documenti]):
- **W**: contro la via di Apple, classica −9,99 [−23,03; −0,90], GLM −16,23 [−26,83; −7,46], Xiaomi −14,36 [−27,58; −4,76]; **GLM contro Xiaomi
  −1,87 [−4,05; +0,84], non sicuro** (per documento GLM perde meno in 17 documenti su 25, di più in 4); Surya meglio di tutte le vie (contro la via
  GLM −1,12 [−2,48; −0,20]), ma **non distinguibile da GLM da solo** (Surya meno GLM grezzo −0,68 [−2,07; +0,19], meno GLM a piena precisione −0,77
  [−2,01; +0,02]: campo della revisione, fase C).
- **D pulita**: contro Apple, classica −6,45 [−9,57; −3,43], GLM −6,99 [−11,55; −2,89], Xiaomi −7,82 [−12,17; −3,55]; GLM contro Xiaomi +0,82
  [−0,14; +2,05] e classica contro Xiaomi +1,37 [−0,78; +3,62], non sicuri.
- **D rovinata**: contro Apple, classica −5,18 [−8,62; −1,70], Xiaomi −7,09 [−11,58; −2,75], **GLM −4,52 [−10,06; +0,89], non sicuro**; GLM contro
  Xiaomi +2,56 [+0,48; +5,05]: sulla rovinata la via di Xiaomi perde meno della via GLM.

**Controllo di sensibilità** (W senza i due documenti con la verità dubbia, deciso prima delle corse): via di Apple 14,16 [8,39; 20,86], classica
9,86, GLM 2,45 [1,56; 3,66], Xiaomi 5,28 [3,25; 7,33], Surya 2,00. L'ordine non cambia; Apple scende di cinque punti perché uno dei due è la pagina
intera del quotidiano, dove la richiesta di oggi legge solo i titoli (sotto, § 52.4); e cambiano due confronti: **la via GLM perde meno della via di
Xiaomi in modo netto** (−2,83 [−4,23; −1,41]) e Surya contro la via GLM scende a −0,45 [−0,88; −0,04], sotto il punto (campo della revisione).
*Avvertenze sugli intervalli* (revisione, fase C): non sono corretti per i molti confronti (3.046 voci in `confronti.json`); i confronti principali
detti sicuri reggono anche con la prova dei segni per documento (classica contro richiesta di oggi sui tre insiemi, via GLM contro via di Xiaomi
sulla rovinata, Surya contro via GLM su W), ma quelli al bordo (Surya meno via GLM su W fino a −0,20; via GLM meno via di Xiaomi sulla rovinata da
+0,48; classica meno Apple su W fino a −0,90) si dicono «di poco»; per tipo, con 4-6 documenti, nessuna differenza si dice sicura. **Col metro del banco senza adattamenti** il quadro è lo stesso:
su W da quattro a otto decimi più alto per le vie (via GLM 3,82, Xiaomi 5,77, Apple 20,37), fino a quasi due punti per i lettori del laboratorio; su D
circa due decimi per le vie. **Lettere e cifre sbagliate** fra le parole
lette (per cento): W via di Apple 2,43 e 3,12, classica 2,25 e 2,89, GLM 0,89 e 0,84, Xiaomi 1,56 e 0,53; D pulita 1,18 e 2,08, 0,09 e 0,48, 0,11 e
0,41, 0,07 e 0,59. **La catena dell'app contro il suo modello**: su W poco (via GLM 3,40 contro GLM grezzo 2,97; Xiaomi 5,27 contro 4,90); su D
pulita due punti (6,05 contro 3,97; 5,22 contro 3,12), quasi tutti dai bilanci (§ 52.4).

### 52.4 Per tipo e per caratteristica (campo; * = casella indicativa, meno di 20 pagine o di 5 documenti)

W, parole perse per tipo:

| tipo (pagine, documenti) | via di Apple | classica | via GLM | via di Xiaomi | Surya |
|---|---|---|---|---|---|
| stampe del Cinque e Seicento (24, 6) | 14,44 | 14,97 | 5,42 | 10,48 | 4,62 |
| stampe del Settecento (20, 5) | 12,18 | 9,71 | 2,24 | 6,48 | 1,91 |
| libri dell'Ottocento (20, 5) | 7,87 | 8,09 | 1,68 | 1,82 | 0,89 |
| atti, leggi e bandi (18, 6) * | 24,18 | 9,79 | 0,89 | 3,85 | 0,63 |
| giornali (5, 2) * | 62,60 | 3,72 | 11,20 | 2,51 | 4,77 |
| rivista dell'Ottocento (4, 1) * | 1,94 | 0,97 | 0,11 | 0,21 | 0,43 |

D pulita, parole perse per tipo (tutte indicative: 3 o 4 documenti per tipo):

| tipo (pagine) | via di Apple | classica | via GLM | via di Xiaomi | GLM grezzo | Xiaomi grezzo | Surya |
|---|---|---|---|---|---|---|---|
| Gazzetta Ufficiale (20) | 12,48 | 2,66 | 2,25 | 0,59 | 2,26 | 0,80 | 0,27 |
| Camera (15) | 0,34 | 0,28 | 0,12 | 0,06 | 0,23 | 0,17 | 0,14 |
| ISTAT (19) | 11,93 | 7,49 | 12,90 | 12,08 | 12,87 | 11,98 | 11,00 |
| bilanci (20) | 31,03 | 23,03 | 14,29 | 14,66 | 1,80 | 1,53 | 0,79 |

- **Caratteri antichi**: le stampe del Cinque e Seicento sono le più difficili per tutti (lì GLM da solo perde 4,53, Surya 4,62, dots.ocr 4,75, la
  via GLM 5,42; dots.ocr per tipo: Settecento 2,04, Ottocento 0,94, atti 1,03 *, giornali 2,14 *, rivista 0,21 *;
  Surya contro la via GLM −0,80 [−2,08; +0,51], non sicuro: campo della revisione). Sulle stampe la via di Xiaomi perde **circa il doppio** della via
  GLM (rapporto 2,21 [1,64; 3,09] sulle stampe insieme), con grandi differenze da un libro all'altro (per documento più in 8 libri su 11, meno in 2,
  rapporti da 0,8 a 5,6: con così pochi documenti l'intervallo per ricampionamento è troppo stretto; campo della revisione); la via di Apple storpia
  la s lunga (giudice, § 52.7).
- **Il quotidiano**: sulla pagina intera del 1922 (1.737 parole) la richiesta di oggi di Apple legge solo i titoli: 33 righe e 233 parole, contro
  230 righe e 1.786 parole della richiesta classica sulla stessa immagine; l'88 per cento delle parole perse. Su quella pagina, fitta e a molte
  colonne, anche GLM perde il 15,6 per cento, già da solo (il giudice: la lettura «si ferma prima della fine»), Surya 6,5, Xiaomi 3,1, la classica
  4,8. **Colonne strette**: sulle quattro pagine a colonne del giornale dell'Ottocento (736 parole) tutte le letture stanno sotto il 3 per cento
  (da 0,3, dots.ocr, a 3), tranne Granite (4,1).
- **La Gazzetta**: su 12 pagine delle 20, a una o a due colonne, la richiesta di oggi di Apple perde fra 107 e 260 parole per pagina; la classica,
  sulle stesse 12 pagine, fra 4 e 76 (e su un'altra pagina è la classica a perderne di più: 154 contro 36).
- **Carta ingiallita**: le pagine ingiallite perdono *meno* per tutti (via di Apple 10,71 contro 23,04, via GLM 1,41 contro 4,16), ma sono quasi
  tutte atti e libri dell'Ottocento, mentre le stampe antiche e i giornali sono quasi tutti su carta chiara: l'effetto della carta non si separa dal
  tipo (dedotto).
- **Due colonne** (D, gruppo fissato prima delle corse): sulle 31 pagine a due colonne (7 documenti) i modelli perdono poco, pulita via di Xiaomi
  0,20 [0,05; 0,33], via GLM 1,62 [0,30; 3,55], classica 1,55 [0,27; 3,32], via di Apple 7,05 [1,63; 11,65]; rovinata 0,36, 4,40, 2,93, 6,79.
  *Esplorativo* (scelto dopo aver visto i dati, `esplora_testo_p.py`): su Gazzetta e Camera insieme (35 pagine, 7 documenti), testo ufficiale in
  colonne, il materiale più simile ai libri di studio, pulita via di Apple 8,58 [3,45; 14,07], classica 1,89 [0,43; 3,56], GLM 1,56 [0,30; 3,34],
  Xiaomi 0,42 [0,11; 0,96], Surya 0,23; rovinata 8,04, 2,83, 4,39 [1,10; 8,43], 0,57, 0,50. Contro Apple sulla rovinata la classica −5,22 [−10,43;
  +0,62] e la via GLM −3,65 [−11,29; +4,33] non sono sicure, Xiaomi −7,47 [−13,26; −2,16] sì.
- **Le tabelle dense (bilanci)**: la catena delle scansioni toglie come arredo di pagina (testatine, numeri di pagina) molte righe delle tabelle.
  Sulle 20 pagine di bilancio il livello 1 generico ha tolto 538 righe nella via GLM, 480 nella via di Xiaomi, 657 nella via di Apple, 821 nella
  classica (avvisi `furniture_lines_removed` della catena); fra le parole estratte e quelle rimaste mancano circa il 13,4, l'11,5, il 18,3 e il 19,4
  per cento (una differenza che comprende anche piccole perdite d'altro: sugli altri tipi di D sta fra zero e 3,5, e su W, con al più quattro righe
  tolte, fra 2 e 4,4 per le due richieste di Apple; campo della revisione). Delle parole tolte sono numeri il 94 e il 96 per cento nelle vie GLM e
  Xiaomi, l'83 in quelle di Apple (campo della revisione). È quasi tutta la distanza fra la via GLM (14,29) e il suo modello (1,80): sulla pagina dove
  la via perde di più, col metro, 171 parole perse, in gran parte numeri, il modello da solo 24 (corretto dopo la revisione: la prima stesura dava
  un conteggio semplice di parole, non il metro). Le righe tolte sono ripetute fra le pagine o stanno nelle fasce delle testatine (dedotto, regola
  non riletta). E la verità dei bilanci manca già di una parte delle righe (§ 52.2).
- **ISTAT**: fra 11 e 13 per cento per tutti tranne la richiesta classica di Apple (7,5 sulla pulita, 8,4 sulla rovinata; sulla pagina ISTAT di 518
  parole 242 parole perse contro 365-391 degli altri: legge probabilmente parte delle scritte dei grafici, che la verità conta; dedotto), per le
  scritte dei grafici nella verità (§ 52.2).

### 52.5 Che cosa arriva all'orecchio (campo)

| via dell'app | W: rumore udibile al netto ‰ / plausibili inventate ‰ / parole fuori posto % | D pulita | D rovinata |
|---|---|---|---|
| via di Apple | 2,95 / 12,75 / 4,85 | 2,76 / 8,48 / 5,75 | 4,45 / 3,59 / 6,71 |
| via di Apple, richiesta classica | 2,78 / 13,35 / 6,59 | 4,40 / 1,34 / 5,88 | 1,60 / 1,11 / 7,39 |
| via GLM | 0,04 / 2,65 / 1,93 | 5,42 / 0,16 / 3,89 | 5,35 / 0,12 / 3,49 |
| via di Xiaomi | 0,00 / 4,75 / 1,78 | 4,40 / 0,77 / 3,55 | 4,17 / 0,49 / 3,70 |

Su W le due richieste di Apple inventano parole plausibili da quasi tre a cinque volte più dei modelli (rapporti da 2,68 a 5,04; senza i due
documenti dubbi da 2,89 a 4,90) e mettono fuori posto circa tre volte più parole (da 2,51 a 3,70; senza i due documenti da 2,64 a 2,89). Su D il rumore delle vie è fra 1,6 e 5,5 per mille (sulle tabelle la classe delle ripetizioni conta anche valori ripetuti
davvero, dove la verità non li ripete allo stesso modo). I lettori del laboratorio danno testo con i segni d'impaginazione (tabelle e formattazione
in HTML o in Markdown): il contatore li trova (al netto, Surya da 157 a 317 per mille, dots.ocr 170 su W, Granite da 232 a 250, GLM e Xiaomi grezzi
da 53 a 118 su D) e
non sono confrontabili con le vie, che quei segni li tolgono (dedotto).

### 52.6 Contro i libri di studio (materiale e metro non identici, nessun confronto appaiato; campo i numeri, dedotto il confronto)

Parole perse delle quattro vie dell'app (per cento):

| via | libri di studio, banco per documento (pulita / rovinata) | livello B per pagina (pulita / rovinata) | pesato sul corpus | campione pubblico, W | D (pulita / rovinata) | Gazzetta e Camera, esplorativo (pulita / rovinata) |
|---|---|---|---|---|---|---|
| via di Apple | 1,56 / 1,43 | 2,14 / 1,97 | 1,76 | 19,63 | 13,04 / 12,34 | 8,58 / 8,04 |
| classica | 0,98 / 1,03 | 1,46 / 1,55 | 1,37 | 9,64 | 6,59 / 7,16 | 1,89 / 2,83 |
| via GLM | 0,95 / 1,01 | 1,58 / 1,64 | 1,90 | 3,40 | 6,05 / 7,82 | 1,56 / 4,39 |
| via di Xiaomi | 0,76 / 0,86 | 1,04 / 1,08 | 1,11 | 5,27 | 5,22 / 5,25 | 0,42 / 0,57 |

Libri di studio dal § 51.2 voce 9 (verità senza testatine, metro per pagina del giro 2, pesato con lo strumento corretto del § 52.9). Che cosa cambia:
1. **Sulle stampe e sugli scritti antichi tutte le vie perdono di più**: molto di più le due richieste di Apple e Xiaomi (19,63, 9,64 e 5,27 contro
   1,76, 1,37 e 1,11 pesati sul corpus), di più GLM (3,40 contro 0,95-1,90 secondo il metro dei libri di studio). L'ordine cambia: prima la via GLM,
   non sicura contro Xiaomi nell'analisi principale ma netta senza i due documenti dalla verità dubbia (§ 52.3), mentre sui libri di studio era prima
   Xiaomi. La via di Apple scende da 19,63 a 14,15 senza la sola pagina del quotidiano (campo della revisione).
2. **La richiesta di oggi di Apple ha cadute che sui libri di studio non si vedevano**: la pagina intera del quotidiano, molte pagine della
   Gazzetta. La classica perde meno della richiesta di oggi su tutti e tre gli insiemi, come sui libri di studio (in media circa la metà: rapporto W
   0,49 [0,26; 0,91], D pulita 0,51 [0,33; 0,70], rovinata 0,58 [0,39; 0,83]; per documento meno in 15 su 25, 14 su 15 e 13 su 15). Ma la differenza
   viene soprattutto da poche pagine: senza la pagina del quotidiano il rapporto su W sale a 0,71, senza la Gazzetta su D a 0,71 e 0,81; per tipo, sulle
   stampe del Cinque e Seicento e sui libri dell'Ottocento le due richieste si equivalgono, e su due pagine di D è la classica a cadere (154 e 187
   parole perse; campo della revisione).
3. **Le tabelle dense**: la catena toglie righe di tabella come arredo di pagina (dall'11 al 19 per cento delle parole dei bilanci). Sui libri di
   studio le tabelle erano poche e andavano nella stessa direzione (livello B, tabelle: Apple 14,96, classica 15,04, GLM 5,76, Xiaomi 2,36).
4. **Sul testo ufficiale in colonne** (Gazzetta e Camera, esplorativo), sulla scansione pulita, le vie dei modelli perdono quanto o meno che sui
   libri di studio (Xiaomi 0,42, GLM 1,56); sulla rovinata la via GLM di più (4,39); la richiesta di oggi di Apple molto di più (8,58 e 8,04).

### 52.7 Il giudice alla cieca (campo)

Sotto-agente nuovo, 24 fascicoli (12 pagine fissate prima di ogni uscita, ciascuna con la via di Apple contro la via GLM e contro la via di Xiaomi,
letture come arrivano all'orecchio, X e Y a caso, chiavi a parte; laboratorio, `semantica/cieca/`):

| confronto | il modello migliore | la via di Apple migliore | pari | su W | su D |
|---|---|---|---|---|---|
| via di Apple contro via GLM | 10 (8 nette, 2 lievi) | 1 (lieve) | 1 | GLM 6 su 6 | GLM 4, Apple 1, pari 1 |
| via di Apple contro via di Xiaomi | 10 (7 nette, 3 lievi) | 0 | 2 | Xiaomi 6 su 6 | Xiaomi 4, pari 2 |

Motivi ricorrenti, per categorie: la via di Apple storpia molte parole delle stampe antiche (la s lunga letta come f) e salta righe; sui bilanci
perde quasi tutte le cifre delle tabelle; sulla pagina intera del quotidiano perde quasi tutto il corpo dell'articolo. Le pari sono la pagina della
Camera (testo identico, nei due confronti) e un fascicolo ISTAT. **Accordo col metro** (vince chi perde meno parole, pari sotto mezzo punto): 18
fascicoli su 24 pieni, 3 con un pari, 3 contrari (i due fascicoli di una stessa pagina ISTAT, dove il metro conta le scritte dei grafici, e una pagina
dell'Ottocento con differenze sotto il punto). Il giudice
segnala anche: in 8 fascicoli una lettura prosegue la frase oltre il fondo della pagina (la catena compone i capoversi fra una pagina e l'altra: non
sono invenzioni, dedotto); in 6 mancano a tutte e due le letture le prime due o tre righe, che sarebbero le testatine (sulle tre pagine testatina e
piede di Wikisource hanno insieme 2-3 righe non vuote e 2-7 parole; su una il giudice dice tre righe mancanti contro due in tutto), che l'app per
scelta non legge: spiegazione plausibile, dedotto. *Avvertenze*: il giudice è un modello di linguaggio della stessa famiglia di quello che ha fatto
le misure, non una persona che ascolta; 12 pagine, non 24 prove indipendenti (i due fascicoli di una pagina hanno la stessa lettura di Apple); l'ordine
non era bilanciato (la via di Apple in X 16 volte, in Y 8: una preferenza per la prima posizione la favorirebbe, quindi il risultato non ne esce
indebolito, dedotto); prova dei segni, 10 su 11 senza i pari, p = 0,006 a una coda, ma con due fascicoli per pagina (campo della revisione).

### 52.8 I tempi (campo; indicativi)

Corse del pomeriggio, con l'alimentatore, una alla volta, ma col mio lavoro d'analisi in parallelo; le due corse rimaste col maintainer al lavoro
in un'applicazione leggera. Niente energia (vuole il Mac fermo). **Vie dell'app**, secondi a pagina della catena intera, dal registro della coda,
compreso il caricamento del modello a ogni documento (un processo per documento, da 1 a 5 pagine): via di Apple W 0,34, D pulita 0,48, rovinata
0,47; classica 0,26, 0,32, 0,29; via GLM 7,6, 12,9, 12,8; via di Xiaomi 4,6, 9,4, 9,4. **Lettori**, mediana dei secondi a pagina dove l'uscita
li registra (W e D pulita): GLM Q8 7,31 e 11,83; Xiaomi Q8 3,78 e 7,96; GLM a piena precisione 7,27 e 15,36 (rovinata 16,30); dots.ocr Q8 su W
21,17 (quartili 17,88-23,96); Granite 2,43 e 4,70; docling 0,27 e 0,43; dalla durata della corsa, Surya 2,7 e 6,0, Marker 0,22 e 0,31 (modo veloce). Le pagine di W, immagini più piccole, vanno più svelte di quelle
di D (A4 a 300 punti per pollice).

### 52.9 La revisione globale indipendente (1° dicembre)

**Chi e come** (campo). Un sotto-agente nuovo, che non aveva visto il lavoro, in due fasi. *Prima fase* (09:44-10:24): senza aprire il repository né
il laboratorio, ha cercato in rete metodi e protocolli riconosciuti per misurare gli OCR e per raccogliere, analizzare e riportare i dati, e ne ha
ricavato una **lista di controllo** di 61 voci su sette temi (errori di caratteri e di parole; ordine e impaginazione; costruzione e dichiarazione
della verità; intervalli e confronti con dati raggruppati; risultati esplorativi; giudici alla cieca e modelli come giudici; riproducibilità e
comunicazione al pubblico), 21 da correggere prima di dire un numero in onda, 15 a una condizione, 15 con un'avvertenza, 10 per dopo, con 90 fonti
(laboratorio, `referto/revisione/LISTA_DI_CONTROLLO.md`, impronta `bff4d962…`). *Seconda fase* (10:25-10:48): con la lista, le frasi per intero, il
metodo e i § 49-51 di questo documento, le parti pertinenti di BANCO_EMBEDDING, BANCO_CORRETTORE e STORICO_MISURE, e **una trentina di numeri
ricalcolati dai dati grezzi** del laboratorio con tre programmi suoi (impronte `cfc5d81a…`, `23196ed3…`, `15881518…`, riportati nel referto),
ricampionando per pagina, per documento e **per volume** (i 52 documenti del banco vengono da 20 volumi, il livello B con l'estensione da 51).
Referto: `referto/revisione/REVISIONE_GLOBALE.md` (impronta `20970298…`). Dichiara due limiti d'indipendenza: l'ambiente gli ha mostrato da sé le
regole del progetto e i titoli degli ultimi commit; ed è un modello della stessa famiglia dei giudici alla cieca dei giri, di chi ha trascritto la
verità delle scansioni vere e di chi ha fatto le misure.

**Che cosa regge** (campo della revisione): i numeri ricontati tornano al centesimo coi dati grezzi, salvo le stime pesate; reggono anche
raggruppando per volume Xiaomi meglio di Apple e di GLM con la verità senza testatine (banco pulito, livello B rovinato, stima pesata), le cifre
(2.10: GLM contro Apple −0,75, per volume [−1,01; −0,23]), l'ordine delle parole sulle pagine rovinate (2.9: −4,08, per volume [−5,37; −2,73]), il voto
e le righe rimesse contro GLM sul banco (4.20, 4.21); il salto della build 5 (3.2) torna al centesimo (lì non serviva un intervallo); il metodo
scritto prima, le correzioni con l'ora e il motivo, le
misure esplorative dichiarate nelle prove sono pratiche che la lista chiede.

**Da correggere prima della trasmissione (7 voci), tutte corrette in questo giro**:
1. *Le stime pesate sul corpus* (A1): lo strumento (`giro_scansioni_ricerca_build_20261128/strumenti/pesata_corpus.py`) prendeva le parole perse
   con `get("perse", parole_vere − uguali)`: dove una pagina non ha parole perse il metro non scrive la chiave, e lo strumento contava come perse le
   parole lette male. **Verificato da me** (campo: lo strumento di prima ridà i numeri pubblicati, la copia corretta `pesata_corpus_v2.py` del
   laboratorio di questo giro, con `get("perse", 0)` come `confronto_g.py`, dà i valori nuovi): fotografia e build 3-4 7,08 → 7,06 (Apple), build 4
   GLM 8,14 → 8,13, build 5 1,84 → 1,82 e 3,07 → 3,06, rovinata 2,00 → 1,98; verità senza testatine Apple 1,79 → 1,76, GLM 1,91 → 1,90, classica 1,40
   → 1,37, Xiaomi 1,11 invariato; GLM contro Apple +0,12 → +0,14 [−0,60; +0,91]. Nessuna frase detta in onda cambia per questo; i numeri sì
   (le frasi da 1.4 a 1.6, poi 4.22, 5.4 e 7.13; nel § 48 e nel § 51.2 voce 9 una nota; nello STORICO_MISURE i paragrafi delle stime pesate e dei
   valori corretti).
2. *Frase 1.4 e 7.13* (A2): «sul banco più dei modelli» regge contro Xiaomi (per volume [−1,86; −0,13]) ma non contro GLM: −0,64 punti, per pagina
   [−1,03; −0,24], **per volume [−1,44; +0,07]** (**verificato da me** col programma della revisione, campo). Frase 1.4 riscritta: «sul banco più di
   Xiaomi, mentre con GLM la differenza non è sicura».
3. *Frase 4.22* (A3): «più di Xiaomi» non è sicuro nemmeno sul banco: classica meno Xiaomi +0,31, per volume [−0,14; +0,64] (verificato da me);
   frase: «rispetto a Xiaomi un po' di più, ma la differenza non è sicura». Regge per volume il calo contro la richiesta di oggi ([−1,27; −0,23]).
4. *I campi «Frase»* (A4) di 1.4, 3.10, 4.18, 5.4 contenevano ancora parole che le loro note vietavano: riscritti con la versione buona, le parole
   vecchie spostate in «Storia» con «non si dice più»; la 3.10 ora dice «circa una parola su cento».
5. *Frase 5.4* (A5): confrontava i lettori sulle quattordici pagine vere, troppo poche (togliendo una pagina GLM contro Apple scende da −2,49 a −0,38;
   prova a segni cambiati sugli 8 documenti p = 0,44): riscritta, e aggiunta all'elenco della 3.12.
6. *Frasi 6.1 e 6.2* (A6): «trova il libro giusto» vuol dire «il libro giusto è fra i dieci che propone» (dieci libri a caso su 55 lo conterrebbero
   circa 18 volte su cento): riscritte; nota nel BANCO_EMBEDDING § 12.5.
7. *Frase 6.4* (A7): «sempre al primo posto» per l'articolo col nome del codice è quasi per costruzione (la verità usa la stessa regola del salto); il
   controllo indipendente c'è solo sul codice civile (100 su 100): riscritta.

**Da dire con un'avvertenza (12 voci)**: messe in testa a `docs/FRASI_TRASMISSIONE.md` («Che cosa contano i numeri, e le avvertenze da dire») e
nelle voci: le parole perse contano la lettura dell'app sul PDF col testo, non una trascrizione (B1); le lettere sbagliate non sono il tasso d'errore
dei banchi pubblici (B2); maiuscole e accenti non contano (B3); le frasi esplorative si dicono con un'avvertenza (B4); giudici e verità delle
scansioni vere fatti da modelli della stessa famiglia (B5: 3.11, 4.13, 3.12); gli intervalli per pagina e per volume (B6); le migliorie misurate
dove il difetto era stato trovato (B7); 4.20 sulle scansioni vere (B8); 1.1 senza «due centesimi» (B9); gli intervalli della ricerca e il «fino a
quasi otto volte su dieci» della 6.3 (B10); la 4.17 accorciata (B11); i lettori del laboratorio sulle pagine prese da sole (B12: 1.2, 4.1, 4.6, 4.7).

**Consigli per dopo (10 voci)**, nessuno fatto in questo giro: strumenti con prove automatiche (una chiave mancante vale zero); intervalli per volume
come regola per ogni «meglio» o «sicuro», e per i due codici nessuna inferenza oltre quei due volumi; una verità delle scansioni vere più grande,
scritta due volte da persone diverse senza la bozza di un lettore in gara, con l'accordo misurato; la verità senza testatine scritta pagina per
pagina; un insieme di pagine mai usato per mettere a punto, su cui misurare per primo ogni miglioramento; giudici di un'altra famiglia o persone (la
prova d'ascolto del maintainer), con l'ordine scambiato e l'accordo misurato; accenti e maiuscole misurati a parte; per la ricerca, verità
indipendenti e intervalli per libro; un piano scritto prima delle prove; numeri per volume e programmi senza testo per il pubblico.

**La rilettura delle correzioni** (stesso revisore, 11:10-11:15; laboratorio, `referto/revisione/RILETTURA_CORREZIONI.md`): le sette voci A fatte
bene, con i valori pesati nuovi ricontati dai dati grezzi (fotografia compresa, prima lasciata non verificata) e «più di Xiaomi» non sicuro nemmeno
sulle pagine rovinate; delle voci B otto fatte bene e quattro in parte, più tre imprecisioni nuove (sei ritocchi in tutto). Ritocchi fatti prima di
fondere, confermati dallo stesso revisore alle 11:20: «fra le parole
che legge» nelle frasi sulle lettere (4.3, 5.4, 7.3); la 4.3 non dice più «sicuri» se non dove l'intervallo per volume c'è (via dell'app, banco: GLM
meno Xiaomi +0,29, per volume [+0,11; +0,50]); nella 1.5 detto che anche il livello B era nella rete delle migliorie; nella 4.17 accorciata rimessi il
«quasi» e il modello di Apple che aumenta gli errori; tolto dalla testa delle frasi l'annuncio di una sezione che non c'era ancora; la 3.2 non sta più
fra ciò che regge per volume (torna al centesimo e basta); la prova della 7.13 e la nota sotto la tabella pesata dello STORICO dicono lo strumento
corretto.

**La revisione del campione pubblico (fase C)** (stesso revisore, 14:24-14:57; laboratorio, `referto/revisione/REVISIONE_CAMPIONE_PUBBLICO.md`,
versione rivista `c0dc6895…`, con la rilettura in fondo `1727656a…`; ha rivisto i commit `6c45b51` e `cd861e3`): rifatti da zero quasi tutti i numeri
del § 52, che tornano al centesimo (gli estremi degli intervalli entro mezzo punto, per il ricampionamento); il metro uguale fra le misure delle 12:49
e delle 14:08 (3.374 voci identiche).
**Da correggere, 7 voci, tutte di testo e tutte corrette**: «il migliore» per Surya non reggeva contro GLM (frasi 9.5 e 9.11, CARRYOVER); la 9.3 diceva
«fra una e due» col banco per documento (valori sotto uno): ora le stime pesate; «197 parole, 163 numeri, contro 31» era un conteggio semplice, col
metro 171 contro 24; «ovunque» per la classica e «per tutti» per l'ISTAT non reggevano (la classica perde 7,5 sull'ISTAT; per tipo e su due pagine
di D cade anche lei); il paragrafo sulle ore delle corse e la tabella del § 52.3 erano rimasti indietro (e la voce nel registro delle deviazioni del
metodo); tre frasi del CARRYOVER; ritocchi di numeri («più di millesettecento», Granite 4,1 fuori da «fra 0,7 e 3», «da quasi tre a cinque volte»,
«da 1 a 5 pagine»). **Avvertenze, 7 voci, messe nelle frasi**: l'errore della verità di W prima di ogni frase su W (testa della sezione 9 e Prove);
giudice e verificatore detti modelli nella frase (9.2, 9.8); «venti» e «circa la metà» che dipendono da poche pagine (9.3, 9.12); «circa il doppio»
invece di «da due a tre volte»; la 9.7 sul gruppo «due colonne» fissato prima, con l'esplorativo come conferma; «di poco» per le differenze al bordo
e mai «sicuro» per tipo; «in gran parte cifre» e «circa» nella 9.6. **Consigli per dopo, 11**: fra questi le analisi del metodo non fatte (§ 52.10),
l'impronta del metodo (§ 52.0), un ricampionamento dentro i tipi, il giudice con l'ordine bilanciato, le righe tolte contate per parola.
**Rilettura delle correzioni** (stesso revisore, 15:20-15:27, commit `3d16209` e `1f1581f`): le sette voci A e le sette B fatte bene; i numeri delle
due ultime corse tornano e sono detti con le cautele giuste (dots.ocr contro la via GLM: meglio in 18 documenti su 25, ma senza i due documenti
dubbi non sicuro); tre ritocchi di una riga, fatti prima di fondere: gli estremi degli intervalli che fra le due misure cambiano di qualche decimo,
non di al più due; dots.ocr sotto lo 0,7 sulle colonne strette; l'impronta del referto. Verdetto: **«si può fondere»**.

### 52.10 Che cosa resta

- **Le due corse rimaste** sono finite (GLM a piena precisione sulla forma rovinata alle 14:40, dots.ocr su W, rifatto da capo nella cartella
  `…_notte_dots`, alle 15:14; exit 0, zero byte esterni): numeri nel § 52.3 e nel § 52.8. Coperti tutti i lettori previsti dal metodo; dots.ocr solo
  su W, come previsto («se resta tempo»).
- **Non fatto**: una stima pesata (il campione pubblico non ha un corpus su cui pesare); tempi ed energia a Mac fermo; la prova d'ascolto del
  maintainer; una verità di D scritta da persone per i grafici dell'ISTAT e per le tabelle dei bilanci; un giudice di un'altra famiglia.
- **Analisi fissate nel metodo e non fatte** (revisione, fase C): la risoluzione delle immagini fra le caratteristiche; quante parole della verità di
  D cadono nelle due fasce dell'8 per cento, quella della testatina e quella del piede; i tempi per tipo di materiale coi quartili; il tau di
  Kendall fra le classifiche, che la
  revisione ha calcolato sui numeri del § 52.6 per le quattro vie (W contro il banco pulito 0,67, solo GLM e Xiaomi scambiati; D pulita 1; D rovinata
  0,67; W contro le stime pesate 0; con quattro lettori dice poco). Un ricampionamento per documenti dentro ogni tipo seguirebbe meglio il disegno.
- **Per il prodotto, da guardare dopo** (nessun codice cambiato in questo giro): (1) le righe di tabella tolte come arredo di pagina, nella via
  delle scansioni e anche nella lettura del PDF col testo; (2) le cadute della richiesta di oggi di Apple sulla pagina intera del quotidiano e sulla
  Gazzetta, dove la classica regge (sul campione pubblico la classica perde meno della richiesta di oggi su tutti e tre gli insiemi), ma anche la
  classica ha cadute rare (154 e 187 parole su due pagine di D), da sapere se diventerà quella di serie; (3) la via di Xiaomi sulle stampe antiche,
  dove perde circa il doppio della via GLM; (4) sulla pagina fitta del quotidiano GLM perde il 15,6 per cento anche da solo (a piena precisione 14,7,
  Granite 79), e su una pagina della Gazzetta pulita GLM a piena precisione perde 579 parole su 1.156 (il compresso 10: è da lì che viene quasi tutto
  il suo 5,55 contro 3,97): da controllare se la lettura si ferma per il tetto dei segni generati (non verificato); (5) sulla Gazzetta rovinata la via GLM perde
  6,38 contro 2,25 della pulita, e GLM da solo 6,28: è il modello, non la catena (campo della revisione).

### 52.11 Riproducibilità

Laboratorio `~/Developer/scabopdf-mac-lab/campione_pubblico_20261201/`; impronte di tutti gli strumenti in `registri/impronte_strumenti.txt`.
Scelta e materiale: `scegli_wikisource.py` `9304b406…` (registro W `70ca930c…`), `scegli_digitali.py` `1180c68c…` (registro D `e1f106e0…`),
`assembla_W.py` `e7ae339f…` (manifesto W `a124b2f7…`), `prepara_digitali.py` `91a5a197…` (manifesto D `e9bad320…`), `caratteristiche_p.py`
`cddffef5…` (caratteristiche `6b410567…`), `scegli_cieca.py` `2aecac9a…` (campione del giudice `798326d4…`, della verifica `6c231712…`). Corse:
`coda_notte_v1.sh` `8a68b89d…` e `coda_notte_v2.sh` `0a6fe1ee…`, `verita_D.sh`, `diagnosi_verita_bilanci.sh` `04839976…`; registro
`registri/coda_notte.log`; uscite in `uscite/20261201_0e97857_mac6_*` (la corsa di dots.ocr del pomeriggio, fermata, resta in `…_dots/W` fuori dalle
misure). Misure: `misure_p.py` `c37987e2…` → `misure/20261201_1408_20261201_0e97857_mac6_misure_p/` (`metri.json` `18d5fb9b…`), `confronti_p.py`
`91e0992e…` (`confronti.json` `c5032781…`, 3.046 voci), `tabelle_p.py` `ea16a5bd…` (`tabelle.md`), `esplora_testo_p.py` `afa2b628…` (esplorativo);
con le due corse rimaste, stessi strumenti → `misure/20261201_1515_20261201_0e97857_mac6_misure_p/` (`metri.json` `90a932d6…`, `confronti.json`
`fbb680ac…`, 3.236 voci).
Giudice: `fascicoli_p.py` `dbd295b8…`, chiavi `53e81cb5…`, giudizi `a6786509…`, `accordo_p.py` `bf7b6b3b…` (`semantica/cieca/ESITO.json`).
Verifica della verità di W: `semantica/verifica_W/VERIFICA.md` `3a0265ec…`. Revisione: `referto/revisione/`.

## 53. Giro «Qwen 4 al banco» — Qwen4-35B-A3B misurato su questo Mac, per strade e compressioni (7-8 dicembre 2026)

> Perimetro: solo laboratorio e documenti; il codice delle app non cambia. Laboratorio `~/Developer/scabopdf-mac-lab/qwen4_banco_20261207/`
> (`DIARIO.md`; `metodo/METODO.md`, congelato alle 21:28 con l'impronta `db523ea2…`; `metodo/REGISTRO_DEVIAZIONI.md`; strumenti con le impronte in
> `registri/impronte.txt`; uscite e misure in cartelle nuove col prefisso `20261207_efe9c4e`). Via libera del maintainer dalle 21 alle 8:30, Mac in
> esclusiva, attaccato alla corrente. Nel repo solo numeri e descrizioni: nessun testo, titolo, autore o nome di file d'origine. Etichette:
> campo, fonte, dedotto, non verificato.

### 53.0 Il modello e la domanda

Qwen4-35B-A3B è il primo modello aperto della famiglia Qwen 4 (Apache 2.0, uscito il 3 dicembre 2026; fonte: la scheda su Hugging Face,
`https://huggingface.co/Qwen/Qwen4-35B-A3B`, revisione `e45bb952…`, letta il 7 dicembre): un modello a esperti con 35 miliardi di parametri, 3 attivi per parola (256 esperti, 8 scelti più uno condiviso),
più una tabella n-gram da circa 20 miliardi (10 milioni di voci, letta al secondo strato) e una testa MTP; 40 strati, attenzione lineare (Gated
DeltaNet) e attenzione rada; visione con un segno ogni 32×32 pixel; ragionamento attivo per difetto, spegnibile. Le domande, fissate prima (metodo
§ 1): come legge rispetto ai lettori del banco; come gira su questo Mac (M5 Pro, 24 GB; la GPU può tenere insieme 19.069,67 MB, campo dal registro del
server di S4, «recommendedMaxWorkingSetSize») per strada e compressione, compresa la lettura di parti del modello dal disco; se la compressione cambia la lettura; se fa il giudice nei
punti dubbi del banco del correttore.

### 53.1 I file: dalla versione ufficiale FP8, convertita da noi (campo)

- **La linea**: circa 2,7-3,6 MB/s in tutto (lo scaricamento a più connessioni non va più forte). Il BF16 ufficiale (113,68 GB) avrebbe chiesto circa
  otto ore: si è scaricata la versione **FP8 ufficiale di Qwen** (`Qwen/Qwen4-35B-A3B-FP8`, revisione `aeea6b31…`, 55 file, 60,20 GB), ogni file
  controllato all'arrivo contro le impronte dell'API di Hugging Face (sha256 dei file grandi, impronta git dei piccoli). Dalle 21:14 all'1:29, exit 0,
  55 file su 55. Nessun GGUF di terzi. Su richiesta del maintainer (22:15) la linea misurata con `networkQuality` a scaricatore fermo: 15,78 Mbps in
  discesa, mentre lo scaricamento ne faceva 26-29: **linea al limite**, modalità ad alte prestazioni non usata.
- **Due errori miei, senza dati persi** (`DIARIO.md`, 22:15 e 23:03): sospendere lo scaricatore per misurare la linea ha fatto chiudere quattro
  connessioni, e lo scaricatore ha buttato 6,15 GB di parziali (mezz'ora di linea); nella correzione ho tolto per sbaglio la riga dell'impronta, e alle
  23:03 lo scaricatore si è fermato scrivendo «nessun file fallito» con 4 file su 55: la conversione è fallita in un secondo e una corsa del giudice è
  partita su pesi che non c'erano (fallita in 5 secondi; la cartella resta, fuori dalle misure). Corretti lo scaricatore (impronta sul file intero
  all'arrivo, ripresa dei file corti, ogni file mancante contato come fallito) e la conversione (presenza e dimensione di ogni file prima di partire).
- **Strumenti ufficiali di llama.cpp** al commit `8b8662c` (7 dicembre; compilato nel laboratorio, Metal, interfaccia web e scaricamenti spenti),
  in un ambiente nuovo: quello dell'app non è toccato. Il convertitore accetta l'FP8 di Qwen (`--fp8-as-q8`; fonte: il convertitore a quel commit).
  Un intoppo: il tokenizzatore di Qwen 4 dichiara una classe che esiste solo da transformers 5, mentre i requisiti di llama.cpp fissano la 4.57.6;
  convertitore con transformers 5.26.0, verificato sul tokenizzatore (248.077 voci) senza codice del repository del modello.
- **Sei file**, tutti exit 0: tronco senza tabella n-gram e senza MTP in **Q8_0** (37,31 GB, 315 s; avvisi: un tensore 8192×4 lasciato in F16,
  «Unknown RoPE type: default»); dal Q8_0 (`--allow-requantize`, un passaggio in più, dichiarato) **Q4_K_M** (21,40 GB, 4,88 bit per peso, 83 s),
  **Q3_K_S** (15,35 GB, 3,50 bit, 27 s) e **Q2_K** (13,08 GB, 55 s); la **tabella n-gram a parte**, Q8_0, 21,76 GB (201 s), comune a tutte le
  compressioni: si legge dal disco solo dove serve (`--shard` con `--lazy-mode on`); il proiettore della visione F16 (0,90 GB, 5 s). La testa MTP
  non è convertita (voce 10). Impronte in `registri/impronte.txt` (Q4_K_M `1dc3e91b…`, Q8_0 `e8c58d23…`, n-gram `d30d37ae…`, visione `2062d334…`).
  SMART: lo scaricamento ha scritto circa 77 GB, la conversione e le compressioni circa 110.
- Gli **originali FP8 tolti** alle 01:55:03 (exit 0) dopo la conversione e il controllo; fonte, revisione e impronte in `pesi.noindex/ORIGINALI.md`
  per riscaricarli identici. Spazio libero mai sotto i 60 GB: 412 GB alle 21:04 (campo, `df`); con originali e GGUF insieme, prima delle 01:55,
  circa 240 (dedotto dalle dimensioni dei file); 277 alle 04:17 (campo).

### 53.2 Le strade

- **S1, llama.cpp ufficiale, tutto in memoria**: la compressione più spinta che sta tutta sulla GPU lasciando almeno 3 GB al sistema. Con la Q3_K_S ne
  restavano 2,34 (campo): **Q2_K**. Tabella n-gram dal disco.
- **S2, llama.cpp ufficiale, esperti in parte dalla parte della CPU**: Q4_K_M con l'adattamento automatico (`--fit on`), che riempie la GPU e lascia
  il resto degli esperti nel file mappato, letto dal disco quando serve. Configurazione principale per la qualità, nell'impostazione finale del § 53.5.
- **S3, llama.cpp ufficiale, esperti dal disco con la cache del 6 dicembre** (#33698, `--cpu-moe --moe-cache-mib 8192`) e la Q8_0, la versione più
  fedele: sul Mac la cache degli esperti c'è, la lettura «diretta» dal disco in anelli di buffer no (il codice la attiva solo su Linux e Windows:
  dedotto dal sorgente al commit fissato); le letture mancanti passano dalla mappa del file.
- **S4, InferSSD** (`wici-ai/inferssd`, commit `b42577c`, Apache-2.0): sorgente letto (script d'installazione, chiamate di rete) e compilato nel
  laboratorio; il suo lettore prende dal disco gli esperti scelti; impostazioni del suo lanciatore, che misura la macchina. Sotto la sandbox il
  lanciatore si ferma (non può eseguire `ps`, exit 2) dopo aver scritto il comando del server: usato quel comando, più il proiettore della visione
  (voce 12). InferSSD **non ha il limite dell'immagine** di llama.cpp (§ 53.3): il suo server accetta fino a 4.096 segni d'immagine
  (`image_max_pixels: 4194304` nel registro, campo). **Slipstream** non c'è: i due progetti con quel nome non leggono Qwen 4
  (`https://github.com/Schero94/slipstream` ricostruisce il motore da llama.cpp al commit `8e23278c7c36` del 27 novembre, prima del supporto del 3
  dicembre, e non elenca Qwen 4; `https://github.com/dwijenpatel/slipstream` è scritto per Qwen3.6-35B-A3B; fonte: sorgenti, API di GitHub e
  README, letti il 7 dicembre alle 21:12).
- Tutte le corse una alla volta, staccate dalla sessione, a nice 0, sotto `sandbox-exec` senza rete esterna (zero byte all'esterno in ogni corsa,
  campo dalla sonda di rete del banco), i programmi coi nostri file soltanto; con una sonda dei costi nuova: impronta in memoria del server, byte letti
  e scritti dal server e dal disco, swap, potenza, stato termico, contatori SMART del disco prima e dopo.

### 53.3 Istruzioni al modello

L'immagine della pagina col lato lungo di 2.000 pixel (come GLM, Xiaomi e dots.ocr al banco) e un'istruzione di trascrizione in inglese, fissata
prima (fedele, in ordine di lettura, colonne una dopo l'altra, niente traduzioni né correzioni, titoli e tabelle in Markdown); ragionamento spento
(`enable_thinking=false` insieme a `reasoning_effort="off"`: il server di llama.cpp mette da sé `enable_thinking=true` e il modello di chat rifiuta
il conflitto, voce 9); decodifica greedy, senza penalità, al massimo 8.192 segni a pagina. Deviazione dichiarata dalla scheda, che per la
conversazione consiglia temperature 0,7 e presence_penalty 1,5: una penalità di presenza punisce ogni parola già scritta, e una trascrizione deve
ripeterle.

**Un limite visto solo alle corse** (campo, registro del server): llama.cpp riduce l'immagine a **2.116 segni al massimo** («capped to 2116 by
default, the model supports up to 4096»; si alza con `--image-max-tokens`, con più memoria). Le pagine a 2.000 pixel ne varrebbero circa 2.700-3.000:
nelle corse di llama.cpp Qwen 4 le ha viste ridotte, a circa 1.750 pixel sul lato lungo (dedotto dai segni del prompt, quasi tutti fra 2.140 e
2.200, di cui circa 50 dell'istruzione). **InferSSD no**: con le stesse immagini i suoi prompt sulle 12 pagine di P1 vanno da 1.939 a 3.010 segni
(mediana 2.884, contro 2.164 di llama.cpp): su 11 pagine su 12 ha visto la pagina con circa un terzo di segni in più (campo). Lasciato com'è in
tutte le corse di llama.cpp, per non cambiare a metà; la prova col limite alzato resta da fare (§ 53.13).

### 53.4 Il lettore di Apple, rifatto stanotte (campo; esplorativo)

La via di Apple dell'app (richiesta di oggi e classica) rifatta sul campione pubblico con la stessa officina del 1° dicembre (impronta `5445059a…`):
55 documenti (W 25, D pulita 15, D rovinata 15) letti con le due richieste, 110 letture, tutte exit 0, zero byte all'esterno (21:39-21:43). Con lo stesso metro: **richiesta classica identica** sui tre insiemi; **richiesta di oggi
identica** sulle pagine antiche (W) e sulla forma rovinata di D, **diversa su 18 pagine della forma pulita di D**, dove le parole perse passano dal
13,04 al 19,08 per cento (74 delle 75 pagine della D pulita hanno la verità). Nel frattempo il sistema non è cambiato (macOS 27.0.1, 26A434, nessun riavvio dal 26 novembre): il lettore di Apple può
cambiare risposta da una sera all'altra senza aggiornamenti del sistema (perché, non verificato: modelli scaricati a parte dal sistema, o il carico
del Mac, che stasera scaricava i pesi); la richiesta classica no. Conferma la frase 7.11. Non c'era nel metodo come domanda.

### 53.5 Come gira su un Mac da 24 GB: strade, memoria, swap e disco (campo)

Mac fermo prima delle corse, 5 minuti: potenza mediana 5,17 W. Le 12 pagine di P1 (6 antiche di W, 6 digitali pulite di D), una corsa per strada:

| strada (compressione) | pagine | s/pagina, mediana | lettura dell'immagine, segni/s | generazione, segni/s | impronta del server | cablata max | letti dal disco a pagina | scritti sul disco (SMART) | energia netta a pagina |
|---|---|---|---|---|---|---|---|---|---|
| S1, tutto in memoria (Q2_K) | 12 | 129,8 | 412 | 65,8 | 7,0 GB | 17,7 GB | 0,05 GB | 1,3 GB | 1,32 Wh |
| S2, `--fit` di serie (Q4_K_M) | 12 | 52,1 | 68 | 39,6 | 10,5 GB | 20,9 GB | 17,6 GB | **233,9 GB** | 0,49 Wh |
| S3, esperti dal disco, cache 8 GB (Q8_0), `--no-repack` | 3 (tetto) | 484,4 | 38 | 5,7 | 11,5 GB | 16,6 GB | 128,8 GB | 0,2 GB | 1,76 Wh |
| S4, InferSSD (Q4_K_M) | 12 | 36,8 | 333 | 28,6 | 15,2 GB | 14,1 GB | 43,2 GB | 0,1 GB | 0,64 Wh |

1. **La compressione che sta tutta in memoria non legge.** S1 con la Q2_K genera velocissima (65,8 segni al secondo) ma **finisce in ripetizioni su
   9 pagine su 12** (al tetto di 8.192 segni): da qui i 129,8 s a pagina.
2. **Le impostazioni di serie di llama.cpp, sul Mac da 24 GB, consumano il disco.** Con la Q4_K_M `--fit` riempie la GPU fino a un margine di 1 GB
   (cablata 20,9 GB) e lascia una parte degli esperti alla CPU; llama.cpp li **ricopia in memoria** per riordinarli (repack) invece di lasciarli nel
   file mappato, e quella memoria va in swap: **234 GB scritti in 11 minuti** per 12 pagine (circa 1,3 TB all'ora; 14 milioni di pagine scambiate in
   uscita). Con la Q8_0 (S3 di serie, tutti gli esperti alla CPU) peggio: impronta del server 36,7 GB, circa 650 MB scritti al secondo, lettura
   dell'immagine a 2,3 segni al secondo: corsa fermata da me dopo due minuti (voce 17). La causa è dedotta dal comportamento e dall'avviso del
   programma («tensor overrides to CPU are used with mmap enabled»).
3. **`--no-repack` toglie quasi tutto lo swap; un margine più largo il resto.** Con gli esperti lasciati nel file mappato le pagine si leggono dal
   disco quando servono (letture, che non consumano il disco come le scritture: dedotto) e si scartano senza scritture; ma col margine di serie la GPU e
   il server insieme superano ancora i 24 GB: 0,74 GB scritti al minuto. Con `--no-repack`, un margine di 5 GB (`--fit-target 5120`) e blocchi di
   2.048 segni per la lettura dell'immagine (`-b 2048 -ub 2048`): **nessuna pagina scambiata in 3,5 minuti**. **L'impostazione finale** è dunque di
   quattro cambiamenti, **tre contro lo swap** (`--no-repack`, margine di 5 GB e, dal punto 6, la cache dei prompt spenta) **e uno per la lettura
   dell'immagine** (blocchi di 2.048 segni); scelta dopo i costi di P1, prima di vedere qualunque misura di qualità (registro, voci 14-19,
   esplorative). È l'impostazione di tutte le corse di qualità. **Sulla velocità** le prove brevi fuori dalle misure dicono di sì (sulla stessa
   pagina della prova 33,2 s contro 50,3 con le impostazioni di serie; sulle stesse quattro pagine antiche, con gli stessi segni generati, 30,8 s
   contro 35,6 col margine di serie), ma sulle 6 pagine antiche di P1 rilette nella corsa lunga, con la cache dei prompt ancora accesa (punto 6),
   l'impostazione finale è stata più lenta: mediana 47,8 s contro 43,6, in tutto 369 s contro 292, la pagina del quotidiano 141 s contro 78 (campo,
   secondi nei JSON di pagina). **Con la cache spenta**, sulle 6 pagine digitali di P1 rilette nella D pulita, l'impostazione finale è più veloce:
   mediana 47,2 s contro 54,2, in tutto 293 s contro 347 (InferSSD 37,4), con testi identici su 5 pagine su 6 (sulla sesta 762 segni generati contro
   794): il controllo promesso dalla voce 14 (campo).
4. **InferSSD**, lasciato scegliere (blocchi di 16.384 segni, 14 thread, esperti dal disco col suo lettore, `--no-repack`), è la strada più veloce
   con la Q4_K_M (36,8 s a pagina in P1), senza swap, ma **legge dal disco 43 GB a pagina** (1,06 GB/s in media, punte di 7,2 GB/s).
5. **La Q8_0 con gli esperti dal disco** (S3 rifatta con `--no-repack`): circa 8 minuti a pagina, 129 GB letti a pagina, 5,7 segni al secondo: si
   può, ma non per leggere un libro.
6. **Sulla corsa lunga** (le 91 pagine antiche, 65 minuti, impostazione finale): 40,5 s a pagina (mediana; quartili 35,5 e 46,5), lettura
   dell'immagine 88,5 segni al secondo, generazione 29,5; impronta del server fino a 11,5 GB, memoria cablata 16,6 GB; **18,5 GB letti dal disco a
   pagina** (gli esperti che non stanno nella GPU, riletti dal file mappato a ogni pagina: 1,7 TB letti in un'ora, 436 MB/s in media); 0,38 Wh netti a
   pagina; stato termico sempre normale. Ma dopo 8 minuti lo swap è tornato: **26,5 GB scritti in 65 minuti**, circa 0,4 GB al minuto. Causa trovata
   durante la corsa (dedotta dal registro del server, «making room for prompt cache entry», e da `vmmap`: 8,5 GB di grandi allocazioni quasi tutte
   nello swap): la **cache dei prompt** del server (di serie 8 GB in memoria, `--cache-ram`), che conserva lo stato di ogni richiesta, circa 250 MiB
   a pagina, per riusarlo se lo stesso prompt torna; qui non torna mai. Spenta (`--cache-ram 0`, voce 19) dalle corse seguenti: sulle tre forme del
   banco (36 pagine) impronta del server al massimo 2,7 GB, **nessuna pagina scambiata**, da 0,05 a 0,09 GB scritti per 12 pagine; lettura
   dell'immagine e generazione a 112-116 e 34,5-35,9 segni al secondo (mediane; nella corsa lunga 88,5 e 29,5, ma su pagine diverse); 36,9-42,6 s a
   pagina; 12,2-13,3 GB letti a pagina; 0,39-0,51 Wh netti a pagina. Sulle 75 pagine digitali pulite (69 minuti; 74 con la verità): impronta al massimo 2,5 GB, nessuna
   pagina scambiata, 0,71 GB scritti, 48,2 s a pagina, 16,7 GB letti a pagina, 0,68 Wh netti a pagina (§ 53.8). Non cambia il testo generato (dedotto: la cache serve solo a non rifare i conti di un prompt già visto).
7. **Il disco in tutta la notte** (contatori SMART, unità da 512.000 byte, `registri/smart_inizio_2111.txt` e `registri/smart.log`): dalle 21:11
   alle 05:04 **595 GB scritti** e 5,0 TB letti. Delle scritture: circa 77 lo scaricamento (dalle 21:11 all'1:29), 110 la conversione e le compressioni, **373 lo swap delle
   impostazioni di serie** (prova P0 53,9; P1 con S2 233,9; il primo S3 85,3 in due minuti e mezzo), 30 le corse con le impostazioni corrette a metà
   (W fermata 3,5; W_b con la cache accesa 26,5), circa 2,5 tutte le altre corse insieme (dallo SMART di ciascuna) e circa 1,8 fra una corsa e
   l'altra, soprattutto dopo le corse con lo swap. Delle letture: InferSSD 535 GB per 12 pagine, la Q8_0 dal
   disco 431 GB per 3 pagine, W_b 1,7 TB per 91 pagine. **Fino alla fine delle corse** (07:16): **596 GB scritti e 7,5 TB letti**; dalle 05:04 in poi
   (D pulita, livello B rovinato, D rovinata: 141 pagine) appena 1,2 GB scritti, e 2,5 TB letti.

### 53.6 Come legge: le pagine antiche del campione pubblico (W, 91 pagine, 25 documenti; campo)

Qwen 4 con S2 nell'impostazione finale (Q4_K_M; § 53.5, punto 3: scelta dopo i costi, prima di vedere la qualità, voci 14-19 esplorative), stesse
pagine e stesso metro del § 52 (variante adattata, intervalli per documenti; la trascrizione di riferimento sbaglia circa una parola su cento,
§ 52.0). Misure `misure/20261208_0411_q4p/` (`metri.json` `0064c76b…`, `confronti_q4.json`
`ab4168f8…`): i lettori già noti tornano al centesimo coi numeri del § 52.3.

| lettore | parole perse % [IC doc.] | lettere % | cifre % | fuori posto % | plausibili inventate ‰ |
|---|---|---|---|---|---|
| **Qwen 4 (Q4_K_M)** | **3,18** [1,97; 4,71] | 1,03 | 0,61 | 1,39 | 4,71 |
| Surya 2.5 | 2,28 [1,24; 3,47] | 0,89 | 1,22 | 1,24 | 2,82 |
| dots.ocr Q8 | 2,16 [1,30; 3,25] | 0,99 | 0,61 | 1,57 | 3,29 |
| GLM-OCR Q8, grezzo | 2,97 [1,28; 5,31] | 0,89 | 0,99 | 1,49 | 2,57 |
| GLM-OCR a piena precisione | 3,06 [1,39; 5,25] | 0,86 | 0,76 | 1,42 | 2,44 |
| Xiaomi-OCR-0 Q8, grezzo | 4,90 [3,15; 6,77] | 1,56 | 0,69 | 1,35 | 4,66 |
| righe grezze di Apple | 19,41 [9,73; 31,85] | 2,44 | 3,12 | 4,65 | 12,54 |
| via GLM dell'app | 3,40 | 0,89 | 0,84 | 1,93 | 2,65 |
| via di Xiaomi dell'app | 5,27 | 1,56 | 0,53 | 1,78 | 4,75 |
| via di Apple dell'app (rifatta stanotte, identica su W) | 19,63 | 2,43 | 3,12 | 4,85 | 12,75 |
| via di Apple dell'app, richiesta classica | 9,64 | 2,25 | 2,89 | 6,59 | 13,35 |

Differenze appaiate di Qwen 4 (punti di parole perse, [intervallo per documenti], documenti in cui perde meno / di più; un seme per casella):
- contro la via di Apple **−16,45** [−28,81; −6,53], 24 / 1; contro la richiesta classica −6,45 [−9,38; −4,00], 23 / 1;
- contro Xiaomi grezzo **−1,72** [−2,78; −0,59], 19 / 6, di poco; contro la via di Xiaomi −2,08 [−3,15; −0,97];
- contro GLM grezzo +0,22 [−2,38; +2,00] (GLM perde meno in 15 documenti, Qwen 4 in 8), GLM a piena precisione +0,13 [−2,35; +1,89], la via GLM
  −0,22 [−2,67; +1,50], Surya +0,90 [−0,39; +2,07] (Surya meno in 14, Qwen 4 in 7): **non sicure**; contro dots.ocr **+1,03** [+0,24; +1,88],
  4 / 15: dots.ocr perde meno, di poco.
- **Senza i due documenti dalla trascrizione dubbia** (86 pagine, il controllo di sensibilità del § 52.3): contro GLM grezzo +1,48 [+0,74; +2,30], la
  via GLM +1,02 [+0,27; +1,78], Surya +1,47 [+0,69; +2,35], dots.ocr +1,34 [+0,64; +2,12]: **GLM, Surya e dots.ocr perdono meno di Qwen 4** (di
  poco: i bordi degli intervalli stanno fra +0,27 e +0,74); Xiaomi
  grezzo resta peggiore (−1,43 [−2,57; −0,24]). La parità di tutte le pagine regge su uno dei due documenti dubbi, il quotidiano del 1922, dove gli
  altri si perdono: Qwen 4 perde 12 parole su 1.737, GLM grezzo 271, Surya 113, dots.ocr 51 (con le impostazioni di serie di P1 Qwen 4 ne perdeva 59).
- **Per tipo** (indicativo: da 1 a 6 documenti per tipo; parole perse, Qwen 4 / Surya / dots.ocr / GLM grezzo / Xiaomi grezzo / via di Apple):
  stampe del Cinque e Seicento 7,41 / 4,62 / 4,76 / 4,53 / 9,82 / 14,44; stampe del Settecento 3,68 / 1,91 / 2,04 / 1,93 / 6,31 / 12,18; libri
  dell'Ottocento 1,73 / 0,89 / 0,94 / 0,94 / 0,91 / 7,87; atti, leggi e bandi 1,48 / 0,63 / 1,03 / 0,74 / 3,78 / 24,18; giornali 0,49 / 4,77 / 2,14
  / 11,20 / 2,51 / 62,60; rivista 0,32 / 0,43 / 0,22 / 0,11 / 0,22 / 1,94. Su quattro tipi su sei (le stampe, i libri, gli atti) Qwen 4 perde più di
  Surya, GLM e dots.ocr; sulla rivista (un documento) meno di Surya e un decimo o due più di GLM e dots.ocr; sui giornali meno di tutti. Per tipo
  nessuna differenza si dice sicura (regola del § 52), con un'eccezione netta: **sulle stampe del Cinque e Seicento** Qwen 4 perde 2,7-2,9 punti più
  di Surya, GLM e dots.ocr, con intervalli sicuri, e di più in tutti e sei i documenti. Sui libri dell'Ottocento la differenza è di 0,8 punti, sotto
  la soglia e non sicura (contro Surya +0,84 [−0,05; +2,81]); sulle stampe del Settecento non sicura; i giornali sono due documenti, uno dei due
  dubbi (contro dots.ocr −1,66 [−2,25; −0,27], al bordo).
- **Parole plausibili inventate**: Qwen 4 più di GLM (+2,1 per mille [+0,5; +3,7]) e di Surya (+1,9 [+0,2; +3,5], di poco); come Xiaomi (+0,04
  [−1,75; +1,88]); molte meno del lettore di Apple (12,75). La differenza con GLM e Surya è di due decimi di punto, sotto l'errore della trascrizione
  di riferimento, ma resta senza i due documenti dubbi (+2,2 per mille contro GLM [+0,3; +4,0], +2,5 contro Surya [+1,0; +3,9]), e va nello stesso
  verso sul livello B (contro Surya, § 53.9) e sulle pagine digitali (contro GLM, § 53.8); non sul banco (1 parola contro 2 di Surya, § 53.9).
- Lettere sbagliate fra le parole lette: 1,03 per cento, alla pari con GLM e Surya, meglio di Xiaomi (−0,53 [−1,01; −0,15]). Cifre sbagliate 0,61 per
  cento, come dots.ocr; Surya 1,22 e GLM grezzo 0,99, ma sono 8, 16 e 13 cifre sbagliate su 1.313: differenze non sicure (contro Surya −0,61 [−1,55;
  0,00], contro GLM −0,38 [−1,36; +0,45]).
- **Rumore che si sentirebbe** (metro del § 52): 18,6 per mille delle parole vere, tutti segni di formattazione (434; nelle uscite ci sono, fra
  l'altro, 158 asterischi singoli e 372 barre di tabella: campo); GLM grezzo 0,7, Xiaomi grezzo 26,1, Surya 157 e dots.ocr 170 (che scrivono marcature e formule). Nelle vie dell'app la
  catena li toglie (via GLM 0,04, via di Xiaomi 0,00): per Qwen 4 si suppone lo stesso, non provato (dedotto).

### 53.7 Le compressioni e le strade sulle stesse pagine (P1, 12 pagine; campo, indicativo)

| strada | W, 6 pagine: parole perse % | D pulita, 6 pagine: parole perse % |
|---|---|---|
| S1, Q2_K tutta in memoria | 88,23 | 83,13 |
| S2, Q4_K_M, impostazione di serie | 3,69 | 3,38 |
| S4, InferSSD, Q4_K_M | 2,35 | 6,43 |
| S3, Q8_0 dal disco (solo 3 pagine, poi il tetto) | 1,04 (2 pagine) | 0,10 (1 pagina) |

La Q2_K perde quasi tutto perché si inceppa (le parole che legge prima di incepparsi sono per lo più giuste: lettere sbagliate 1-2 per cento). Con gli
**stessi pesi** i due motori danno testi diversi: InferSSD perde 40 parole su 1.033 di una pagina della Gazzetta che llama.cpp legge con una parola
persa, e 23 invece di 59 sul quotidiano. Ma **l'ingresso non è lo stesso**: InferSSD ha visto le pagine senza il limite dell'immagine (§ 53.3; la
pagina della Gazzetta con 2.884 segni contro 2.164), quindi la differenza può venire dall'immagine come dai calcoli (dedotto). E **le impostazioni
contano quanto il motore**: llama.cpp con due impostazioni diverse (blocchi e margine; P1 contro la corsa lunga) dà testi identici su 2 pagine
antiche su 6 e diversi sulle altre 4 di circa 3, 12, 20 e 176 caratteri; sul quotidiano le parole perse passano da 59 a 12; il solo cambio del margine
(corse W e W_b) cambia i segni generati su due pagine dello stesso documento (481 contro 382, 708 contro 645). Cambiano i calcoli (quali esperti
girano sulla CPU e quali sulla GPU, la grandezza dei blocchi), non i pesi (dedotto). Tre pagine della Q8_0 sono poche per sapere se la versione più
fedele legga meglio.

### 53.8 Le pagine digitali: D pulita e D rovinata (campo)

Le 75 pagine di D (15 documenti: Gazzetta, Camera, ISTAT, bilanci; 74 con la verità) rifatte come scansioni pulite e rovinate, con lo stesso metro e
gli stessi limiti del § 52 (la verità è la lettura dell'iPad del PDF col testo: conta come testo le scritte dei grafici ISTAT, e ai bilanci mancano
già righe di tabella, § 52.2): i totali **non si dicono come «quanto si perde sui documenti ufficiali»**, si dicono le voci per tipo. Qwen 4 con S2
nell'impostazione finale, cache dei prompt spenta. Misure `misure/20261208_0612_q4p/` (`metri.json` `f05b619f…`, `confronti_q4.json` `3e1b41e6…`;
i lettori già noti tornano al centesimo col § 52.3, e W resta uguale al § 53.6).

**D pulita** (74 pagine con la verità, 15 documenti), parole perse per cento [intervallo per documenti]: **Qwen 4 2,45** [0,47; 5,64]; Surya 2,55
[0,40; 5,89]; Xiaomi grezzo 3,12 [0,85; 6,58]; GLM grezzo 3,97 [1,54; 7,32]; GLM a piena precisione 5,55; righe grezze di Apple 10,71; vie dell'app:
Xiaomi 5,22, GLM 6,05, Apple classica 6,59, Apple 13,04 il 1° dicembre e 19,08 stanotte (§ 53.4). Differenze appaiate di Qwen 4: contro Surya
−0,10 [−0,51; +0,16], **pari**; contro Xiaomi grezzo −0,67 [−1,32; −0,18], di poco; contro GLM grezzo **−1,52** [−2,70; −0,54] (meno in 13 documenti
su 15, di più in 1); contro GLM a piena precisione −3,10 [−5,70; −0,97]; contro le righe di Apple −8,26 [−12,55; −4,15]; contro le vie dell'app GLM
−3,60 [−6,62; −1,45], Xiaomi −2,77 [−5,99; −0,69], Apple classica −4,15 [−8,66; −0,80], Apple −16,63 [−25,52; −8,22].

Per tipo (indicativo, 3 o 4 documenti per tipo; Qwen 4 / Surya / GLM grezzo / Xiaomi grezzo / righe di Apple): Gazzetta 0,43 / 0,27 / 2,26 / 0,80
/ 12,22; Camera 0,14 / 0,14 / 0,23 / 0,17 / 0,37; ISTAT 10,15 / 11,00 / 12,87 / 11,98 / 11,88 (la classica di Apple 7,49: le scritte dei grafici
stanno nella verità); bilanci 0,82 / 0,79 / 1,80 / 1,53 / 17,80 (le vie dell'app fra 14 e 31: la catena toglie righe di tabella come arredo, § 52.4).
**Due colonne** (Gazzetta e Camera, 31 pagine): 0,36 / 0,24 / 1,67 / 0,39. **Pagine con tabelle** (23 pagine, 7 documenti): 5,65 / 5,56 / 7,06 /
6,25 / 19,98; senza tabelle (51 pagine): 1,65 / 1,80 / 3,20 / 2,33. Ordine: parole fuori posto 4,09 per cento, come Surya (4,03) e Xiaomi (3,96).
Parole plausibili inventate 0,53 per mille (Surya 0,30, GLM 0,16, Xiaomi 0,26: contro GLM +0,37 [+0,05; +0,79], di poco). Cifre sbagliate 0,18 per
cento (Surya 0,10, GLM 0,24). Rumore che si sentirebbe: 110 per mille, soprattutto segni di formattazione (4.066 dei 4.746 segni contati), poi
ripetizioni (614) e notazione (409); GLM 56, Xiaomi 118, Surya 311; nelle vie dell'app fra 2,7 e 5,4, perché la catena li toglie.

Costi (75 pagine, 4.130 s): 48,2 s a pagina (mediana; quartili 45,1 e 63,9), lettura dell'immagine 110,7 segni al secondo, generazione 33,9; impronta
del server al massimo 2,5 GB, nessuna pagina scambiata, 0,71 GB scritti, 16,7 GB letti a pagina (1,28 TB in tutto, 308 MB/s in media); 0,68 Wh netti a
pagina; stato termico sempre normale.

**D rovinata, fino al tetto delle 7:15** (campo; misure `misure/20261208_0716_q4p/`, `metri.json` `91d52c9a…`, `confronti_q4.json` `35451932…`,
con W e D pulita identiche): lette **42 pagine di 9 documenti** su 75 e 15 (i 4 bilanci, le 3 sedute della Camera, una Gazzetta intera e 2 pagine di
un'altra); **non fatte**: le ultime 3 pagine di quella Gazzetta, le altre 2 Gazzette e i 4 documenti ISTAT (33 pagine). Sulle stesse 42 pagine (indicativo) Qwen 4 perde il 3,26 per cento
[0,14; 7,86]; contro Surya +2,84 [+0,02; +7,35] (di poco, Surya perde meno), contro Xiaomi grezzo +1,92 [−0,78; +6,09] e contro GLM grezzo +1,22
[−2,71; +6,00] non sicure, contro la via di Apple −9,94 [−20,05; −2,21], contro la sua classica −5,89 [−13,55; −0,36] (di poco). **Quasi tutta la
differenza viene da una pagina di bilancio dove Qwen 4 si inceppa**: ripete una riga 1.002 volte fino al tetto di 8.192 segni e perde 440 parole su
507 (Surya 3); nella forma pulita la stessa pagina la legge senza perdere niente. È **l'unica pagina al tetto** di tutte le corse di qualità (campo).
Per tipo: bilanci 6,83 (Surya 0,75, GLM 2,10, Xiaomi 1,71), Camera 0,14 (come Surya), Gazzetta (7 pagine di 2 documenti) 3,51 contro 0,45 di
Surya sulle stesse pagine (+3,07 [0,00; +7,29]; una pagina con 144 parole perse). Costi: 53,9 s a pagina (mediana, più dei 48,2 della pulita), impronta
2,5 GB, nessuna pagina scambiata, 0,3 GB scritti, 17,9 GB letti a pagina, 0,77 Wh netti a pagina; stato termico «fair» per l'86 per cento della corsa
(causa possibile della lentezza, dedotto).

### 53.9 Il banco e il livello B (campo)

**Il sottoinsieme fisso del banco** (12 pagine di 6 documenti, una per volume, già usato per le versioni vecchie; 10 pagine con la verità, 4.829
parole), nelle tre forme del metodo: testo (il PDF col testo reso come immagine), pulita, rovinata. Metro del banco sulla pagina sola (verità = la
lettura dell'iPad del documento, apostrofo unificato; i lettori di riferimento dalle loro uscite dei giri 1, 2 e globale sulle stesse pagine,
misurati qui con lo stesso metro); misure `misure/20261208_0435_banco_sub/` (`metri.json` `c29f5849…`). Dieci pagine di sei documenti:
**indicativo**, intervalli fragili.

| lettore | parole perse %, pulita | rovinata | richiami di nota letti (su 22), pulita / rovinata | cifre sbagliate (su 619), pulita |
|---|---|---|---|---|
| **Qwen 4 (Q4_K_M)** (forma testo: 8,39; richiami 10) | **8,47** | **8,03** | 16 / 9 | 8 |
| Surya 2.5 | 7,60 | 7,48 | 21 / 21 | 2 |
| GLM-OCR Q8, grezzo | 7,77 | 7,70 | 17 / 17 | 4 |
| Xiaomi-OCR-0 Q8 | 7,31 | 7,19 | 21 / 22 | 5 |
| righe grezze di Apple | 11,62 | 11,41 | 0 / 1 | 4 |
| via GLM dell'app | 7,89 | 9,84 | 16 / 17 | 4 |
| via di Apple dell'app | 9,05 | 11,12 | 0 / 1 | 2 |

Con questo metro i quattro modelli da soli perdono fra il 7,2 e l'8,5 per cento (le righe di Apple più dell'11), e in buona parte sono **le stesse
parole**, su tre pagine (righe che la verità ha e che i modelli non scrivono; la via di Apple ne perde poche): conta la differenza. **Qwen 4 perde fra
0,3 e 1,2 punti più di Surya, GLM e Xiaomi**, soprattutto sulla pagina con molte note e sulle pagine del codice a due colonne (circa dieci parole in
più a pagina), e meno delle righe di Apple. Differenze appaiate per documenti (sei documenti: intervalli fragili, `confronti_q4.json` nella stessa
cartella): pulita, contro Surya +0,87 [+0,43; +1,24], GLM grezzo +0,70 [+0,27; +1,07], Xiaomi +1,16 [+0,41; +1,93], righe di Apple −3,15 [−4,72;
−1,03]; rovinata, contro Surya +0,56 [+0,10; +1,33], GLM +0,33 [−0,31; +1,05] e Xiaomi +0,85 [−0,34; +1,82] non sicure, righe di Apple −3,38 [−4,60;
−1,44]. Per le parole perse la forma conta poco (rovinata 8,03, pulita 8,47, testo 8,39). **I numerini delle note** invece: 16 su 22 sulla pulita,
quanti la via GLM e uno meno di GLM grezzo, molti più delle due letture di Apple (0), meno di Surya e Xiaomi (21); sulla rovinata **scendono a 9**,
mentre Surya, GLM e Xiaomi restano dove sono; 10 sulla forma testo. Con l'immagine ridotta (§ 53.3) sono i primi segni a sparire (dedotto). Titoli:
2 su 5 (Surya 3, GLM grezzo 0). Ordine: 95,9 per cento delle parole lette in ordine, come gli altri modelli da soli e le righe grezze di Apple (fra
95,9 e 96,4; le due vie dell'app 97,6 e 97,7).
Costi della forma rovinata: 36,9 s a pagina (mediana), impronta del server 2,7 GB, nessuna pagina scambiata, 0,05 GB scritti, 12,3 GB letti a
pagina, 0,39 Wh netti a pagina.

**Il livello B, forma pulita** (le 24 pagine del primo blocco dell'estensione, prese da sole, 23 con la verità, 9.341 parole, 13 volumi; metro del
giro globale con la **verità senza testatine** del 1° dicembre, i lettori di riferimento dalle uscite del giro globale; misure
`misure/20261208_0454_livB/`, `metri.json` `1c5c2c80…`). Nel metodo il livello B veniva per ultimo, «solo se avanza tempo»; anticipato prima delle
pagine digitali con la voce 11 del registro (21:54, prima delle corse), perché il brief chiede anche le pagine nuove del corpus. Parole perse: **Qwen 4
1,09 per cento**; Surya 0,15; Xiaomi 1,51; GLM grezzo 6,03 (si ferma su alcune pagine fitte, come al § 52.10); righe grezze di Apple 2,82; via di Apple
2,75; via GLM 2,60. Differenze appaiate per pagina (ogni pagina un documento; più pagine possono venire dallo stesso volume: indicativo): contro Surya
**+0,94** [+0,34; +1,65] (Surya perde meno), contro Xiaomi −0,42 [−1,27; +0,44] e contro GLM grezzo −4,94 [−15,28; +0,35] non sicure, contro le righe
di Apple **−1,72** [−2,71; −0,90], contro la via di Apple −1,66 [−3,24; −0,20] e contro la via GLM −1,51 [−3,15; −0,03] (tutte e due di poco). Parole plausibili
inventate: 6,42 per mille, come le righe di Apple (6,21) e più di Surya (+1,4 [+0,1; +3,1]) e di Xiaomi (+6,2 [+3,5; +9,4]). Parole fuori posto 1,34
per cento, come Xiaomi e GLM, meno delle righe di Apple (−0,82 [−1,54; −0,24]). Costi: 43,4 s a pagina (mediana), impronta 2,6 GB, nessuna pagina
scambiata, 0,5 GB scritti in 19 minuti, 14,2 GB letti a pagina, 0,58 Wh netti a pagina. **Forma rovinata** (le stesse 24 pagine; misure
`misure/20261208_0634_livB/`, `metri.json` `9a81f6b1…`, con la forma pulita identica): Qwen 4 **1,05 per cento**; Surya 0,57; Xiaomi 1,38; GLM grezzo
6,05; righe di Apple 2,95; via di Apple 3,05; via GLM 2,88. Contro Surya +0,48 [−0,76; +1,49], contro Xiaomi −0,33 [−1,10; +0,50] e contro GLM grezzo
−5,00 [−15,37; +0,32] non sicure; contro le righe di Apple −1,91 [−3,14; −0,90], la via di Apple −2,00 [−3,87; −0,22] e la via GLM −1,83 [−3,70;
−0,06] (le ultime due di poco). La scansione rovinata non gli fa perdere più parole (1,05 contro 1,09). Costi: 51,4 s a pagina (mediana), più della
forma pulita, con le analisi a priorità minima e la seconda passata della revisione che giravano nello stesso tempo (dedotto); impronta 2,6 GB,
nessuna pagina scambiata, 0,22 GB scritti, 19,1 GB letti a pagina, 0,54 Wh netti a pagina.

### 53.10 Le scansioni vere (campo)

Le 14 pagine vere con la verità (livello C del giro globale: 6 del giro 2, 8 nuove; 8 documenti, 3.534 parole), corse solo su quelle pagine, col
metro di `globale/strumenti/vere_g.py`; misure `misure/20261208_0503_vere/` (`metri.json` `2bac2da5…`). Otto documenti: indicativo.

- **Parole perse**: **Qwen 4 7 su 3.534 (0,20 per cento)**; Surya 0; Xiaomi 69 (1,95); GLM grezzo 99 (2,80); GLM a piena precisione 73 (2,07); righe
  grezze di Apple 168 (4,75). Differenze appaiate per documenti: contro Xiaomi **−1,75** [−2,25; −1,10] (8 documenti su 8), contro GLM grezzo
  −2,60 [−3,85; −1,66], contro GLM a piena precisione −1,87 [−2,38; −1,22], contro le righe di Apple −4,56 [−9,23; −1,26]; contro Surya +0,20
  [0,00; +0,56]: alla pari.
- **Ma inventa**: 49 parole che la verità non ha (13,9 per mille), contro 6 di Surya, 1 di GLM e di Xiaomi, 25 delle righe di Apple; **48 stanno in
  una pagina sola**, una delle due che il PDF fa ruotare di 90 gradi (immagine in orizzontale), dove Qwen 4 ripete 13 righe e scrive una tabella
  (campo, dall'uscita e dal PDF). Anche sull'altra pagina ruotata dello stesso documento Qwen 4 scrive righe uguali più volte (10), ma lì le parole
  in più sono una sola: le righe ripetute possono esserci anche sulla pagina, e la rotazione da sola non spiega le 48 parole in più (dedotto). Che
  cosa ci sia nella pagina, non verificato a occhio. Con la misura delle sole parole plausibili inventate: Qwen 4 3, Surya 3, GLM e Xiaomi 1, righe
  di Apple 13.
- **Ordine**: parole fuori posto 6,2 per cento delle lette, contro 3,5-5,0 degli altri (differenze non sicure: contro GLM grezzo +2,7 [0,0; +9,4]).
- Lettere sbagliate 0,04 per cento, cifre nessuna. Costi: 35,7 s a pagina (mediana), impronta 2,4 GB, nessuna pagina scambiata, 0,12 GB scritti,
  15,0 GB letti a pagina, 0,48 Wh netti a pagina.

### 53.11 Il giudice alla cieca (campo; un modello di linguaggio)

Sulle 12 pagine del campione pubblico già fissate il 1° dicembre (6 di W, 6 di D pulita), 24 fascicoli: Qwen 4 (corsa P1, S2 di serie) contro GLM-OCR
Q8 grezzo e contro Xiaomi-OCR-0 Q8 grezzo, le letture come arrivano all'orecchio (stessi blocchi per i tre lettori), X e Y bilanciati (Qwen 4 in X
in 6 pagine per confronto, scelte dall'impronta), nomi neutri, chiavi in una cartella a parte; giudice un sotto-agente nuovo (un modello di linguaggio
della stessa famiglia di chi ha fatto le misure, non una persona), con le istruzioni scritte prima (`semantica/ISTRUZIONI_GIUDICE.md`); cieca tolta
dopo i giudizi.

- **Contro GLM**: Qwen 4 preferito **8 volte su 12** (4 nette), GLM 4 (una netta); prova dei segni p = 0,19 a una coda (0,39 a due code): **non
  sicuro**.
- **Contro Xiaomi**: Qwen 4 6, Xiaomi 5, un pari: Xiaomi vince sempre di misura, 4 volte su 6 sulle pagine digitali; Qwen 4 vince 4 a 1 sulle antiche.
- Il vincitore sta in X 13 volte, in Y 10. Gli errori gravi citati dal giudice (caratteri cinesi nel testo, un indirizzo web inventato, una lettura
  ferma a tre quarti della pagina di giornale, zeri aggiunti in una tabella) stanno nelle letture perdenti di GLM o di Xiaomi; la sola sconfitta netta
  di Qwen 4 è su una stampa del Settecento, contro GLM. Il giudice segnala (non verificato) che alcune letture tengono la s lunga «ſ» della stampa.

### 53.12 Qwen 4 come giudice nei punti dubbi del correttore (non fatto)

Domanda 4 del metodo, «solo se avanza tempo»: **non è partita**. La corsa era pronta (`strumenti/giudice_q4.py`: S2 con `--image-min-tokens 1024`,
come consiglia il registro di llama.cpp per i modelli Qwen-VL, sui 723 punti dubbi del banco del correttore, con lo stesso `giudice_llama.py` di
`docs/BANCO_CORRETTORE.md`) e aspettava in coda la fine delle corse di qualità, che hanno occupato il Mac fino al tetto delle 7:15: alle 07:16:10 la
sua coda ha scritto «TETTO: nessuna corsa nuova dopo le 7:15» ed è finita (campo, `registri/coda.log`). Una prima partenza alle 23:03 era fallita in 5 secondi perché i pesi non c'erano ancora (§ 53.1): la cartella resta, fuori
dalle misure. *(Nota del 9 dicembre: fatto nel giro «Qwen 4, arbitro e strade», sui 723 punti e su 1.512 nuovi, con la 3 bit tutta nella grafica:
`docs/BANCO_CORRETTORE.md` § 8, costi e strade nel § 54.)*

### 53.13 Che cosa resta

- **Corse non fatte entro le 7:15** (metodo § 4: si dichiarano non fatte): **la D rovinata per metà** (lette 42 pagine di 9 documenti; non lette le
  ultime 3 pagine di una Gazzetta, le altre 2 Gazzette e i 4 documenti ISTAT: 33 pagine, da riprendere con la stessa impostazione); **Qwen 4 come giudice** nei punti dubbi del
  correttore (723 punti del banco del correttore, metodo § 1, domanda 4, «solo se avanza tempo»): non partito.
- **Varianti esplorative del metodo non fatte**: i parametri della scheda (temperature 0,7, top_p 0,8, top_k 20, presence_penalty 1,5) sulle 12 pagine
  di P1; la Q3_K_S sulla qualità (solo il controllo della memoria); la testa MTP (non convertita), che potrebbe accelerare la generazione. *(Nota del
  9 dicembre: la testa MTP convertita e misurata, § 54.4: accetta più di otto segni proposti su dieci (dall'82 all'84 per cento) ma con gli esperti
  sul disco non accelera; i
  parametri della scheda e la Q3_K_S restano da fare.)*
- **Il limite dell'immagine** (§ 53.3): con llama.cpp Qwen 4 ha visto le pagine a circa 1.750 pixel (dedotto); una prova con `--image-max-tokens
  4096` (memoria permettendo) direbbe se sulle pagine fitte (Gazzetta a due colonne, quotidiano, note) legge meglio. La corsa di InferSSD è già, in
  parte, una lettura senza limite (12 pagine, altro motore), con esito misto: pagine antiche 2,35 per cento contro 3,69, digitali 6,43 contro 3,38;
  sul quotidiano, dove i due motori hanno visto quasi la stessa immagine (1.939 segni contro 1.910), InferSSD perde 23 parole, llama.cpp di serie 59 e
  nell'impostazione finale 12: lì conta l'impostazione, non l'immagine (dedotto). *(Nota del 9 dicembre: la prova con `--image-max-tokens 4096`
  fatta sulle 12 pagine di P1 e sul sottoinsieme del banco, § 54.5: nessuna differenza chiara, pagina più lenta da un quarto a un terzo.)*
- **InferSSD e llama.cpp danno testi diversi con gli stessi pesi** (§ 53.7): da guardare pagina per pagina, prima di dire quale strada legge meglio.
  Il controllo della voce 14 (i testi di P1 prima e dopo il cambio d'impostazione) è fatto: identici su 2 pagine antiche su 6 e su 5 digitali su 6
  (§ 53.5, punto 3; § 53.7).
- **La Q8_0** (S3) letta su 3 pagine soltanto: non si sa se la compressione più fedele legga meglio della Q4_K_M.
- Nel laboratorio restano i file parziali del BF16 (`pesi.noindex/hf_Qwen4-35B-A3B_e45bb952/`, ripresi dallo scaricatore se servisse) e i sei
  GGUF (circa 110 GB): da tenere finché le misure sopra non sono fatte, poi da togliere con l'elenco letterale. *(Nota del 9 dicembre: l'elenco
  letterale dei file del modello che si possono togliere, compresi questi, è nello STATO 2.82 del CARRYOVER; non tolti.)*
- **Per l'app**: niente da fare ora; Qwen 4 non è nell'app. Su un Mac da 24 GB la Q4_K_M gira senza swap solo con le tre impostazioni contro lo swap
  del § 53.5 e legge dal disco 12-18 GB a pagina (dedotto: è un costo che un'app non può chiedere a ogni pagina senza dirlo).

### 53.14 Riproducibilità

Laboratorio `~/Developer/scabopdf-mac-lab/qwen4_banco_20261207/`. Metodo `metodo/METODO_congelato_2128.md` `db523ea2…`, istruzione
`metodo/prompt_trascrizione.txt` `b0baad43…`, registro delle deviazioni (19 voci). Pesi: originali in `pesi.noindex/ORIGINALI.md` (revisione
`aeea6b31…`; l'elenco delle impronte dei 55 file in `pesi.noindex/ORIGINALI_impronte.tsv`, sha256 del file `65eae773…`); GGUF Q8_0 `e8c58d23…`, Q4_K_M `1dc3e91b…`, Q3_K_S `1079da07…`, Q2_K `6e941359…`, n-gram `d30d37ae…`, visione
`2062d334…`. Programmi: llama.cpp `8b8662c` (`llama-server` `9f82fab6…`), InferSSD `b42577c`; profilo della sandbox `sandbox_solo_localhost.sb`
`0e50c559…`. Strumenti: `corsa_qwen4.py` `4dc7e30a…`, `comandi.py` `39c7867f…` (con `--cache-ram 0`; `a9edef7b…` per W_b), `coda_qwen4_9.sh`
`9f040b08…`, `sonda_costi.py` `6aade997…`, `costi_q4.py` `bee691d1…`, `misure_q4p.py` `ce358fd5…` (sopra `campione_pubblico_20261201/strumenti/
misure_p.py`), `banco_sub_q4.py` `ccf0bf4c…`, `b_q4.py` `50617c43…`, `vere_q4.py` `35966130…`, `confronti_q4.py` `a66a9026…`, `fascicoli_q4.py`
`b75d54ea…`; ogni corsa ha nella sua cartella `comando.json`, `impronte.txt` (eseguibili e script), `run.log`, `rete.txt` (sonda di rete), `sonda/` e
`costi/` (costi a ogni secondo), e i contatori SMART prima e dopo in `registri/smart.log`. Uscite in `uscite/20261207_efe9c4e_*`, misure in
`misure/20261208_*`: campione pubblico `0411_q4p` (W, `metri.json` `0064c76b…`), `0612_q4p` (D pulita, `f05b619f…`), `0716_q4p` (D rovinata fino al tetto, con W e D pulita identiche, `91d52c9a…`); banco
`0435_banco_sub` (`c29f5849…`); livello B `0454_livB` (solo la forma pulita, `1c5c2c80…`) e `0634_livB` (le due forme, `9a81f6b1…`); scansioni vere
`0503_vere` (`2bac2da5…`); le cartelle `0259_q4p` e `0425_banco_sub_prova` sono prove superate, da non usare. Ogni cartella si rifà dai grezzi con
lo strumento indicato (`strumenti/analisi.sh` li mette in fila).

## 54. Giro «Qwen 4, arbitro e strade» — strade, compressioni e lettura di Qwen 4 su questo Mac (8-9 dicembre 2026)

> Perimetro: solo laboratorio e documenti; il codice delle app non cambia. Laboratorio `~/Developer/scabopdf-mac-lab/qwen4_arbitro_strade_20261208/`
> (`DIARIO.md`; metodo congelato alle 19:11 con l'impronta `35e5f2b0…`; registro delle deviazioni; strumenti con le impronte, quelli dei conti e dei
> costi solo dall'01:14 del 9 dicembre, BANCO_CORRETTORE § 8.1; uscite in `uscite/20261208_79799f0_*`, misure in `misure/`). Via libera del
> maintainer dalle 18:48 dell'8 dicembre alle 11 del 9, Mac in esclusiva, attaccato alla corrente; fra le 22:49 e le 23:21 il Mac è andato a batteria
> con l'alimentatore collegato (la spina era stata spostata e la carica è tenuta all'80 per cento; quale delle due cose abbia tolto e ridato la
> corrente non si sa): corse ferme dalle 23:02 alle 23:23, poi una guardia della corrente che le ferma da sola; e di nuovo per circa 10 secondi alle
> 23:30:25 (registro di `pmset`; la guardia, che aspetta due minuti, non è scattata) (diario). La parte sull'arbitro sta nel
> `docs/BANCO_CORRETTORE.md` § 8. Nel repo solo numeri e descrizioni. Etichette: campo, fonte, dedotto, non verificato.

### 54.0 I file e l'eccezione Unsloth (campo e fonte)

- **Pesi ufficiali**: `Qwen/Qwen4-35B-A3B-FP8`, revisione `aeea6b31…` (55 file, 60,2 GB), riscaricati interi il mattino dell'8 dicembre e
  controllati con le impronte dell'API (giro «Qwen 4, scaricamenti per il completamento», diario del giro): servono alla testa MTP e a MLX.
- **I nostri GGUF** del § 53 (llama.cpp `8b8662c`, § 53.1) e, stasera, dallo stesso tronco Q8_0 e con gli stessi strumenti: la **mappa
  d'importanza** (`llama-imatrix` sul tronco Q8_0, 50 pezzi da 2.048 segni = 102.400 segni di un testo di calibrazione pubblico, circa metà
  italiano e metà inglese: *I promessi sposi* dal Progetto Gutenberg, n. 45334, e wikitext-2 grezzo, a blocchi alternati), una **IQ4_XS** e una
  **3 bit** (IQ3_XXS) con la mappa; la **testa MTP** convertita dall'FP8 ufficiale (`convert_hf_to_gguf.py --mtp`, Q8_0).
- **L'eccezione Unsloth** (decisione del maintainer dell'8 dicembre: solo al banco, solo nel recinto senza rete, solo per i file scaricati quel
  mattino; mai nell'app né nel catalogo). Fonte: `https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF` (Apache 2.0), **revisione
  `252c8a4e6592fd0e6e9a603f0230eb55eddcbe5c`**, scaricata l'8 dicembre. File e impronte sha256, uguali a quelle dell'API all'arrivo (campo):
  - `UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00001-of-00002.gguf`, 20.516.282.464 byte, `9ac1d6d207656af457571f7acd06896f0af1a71c40cd14ea1c99d2c1d2bd1832`
    (il tronco in IQ4_XS, con dentro la testa MTP in Q5_K);
  - `UD-IQ4_XS/Qwen4-35B-A3B-UD-IQ4_XS-00002-of-00002.gguf`, 11.520.258.240 byte, `419b93856e79a6f2338160d98d3b6b75042c57786af92c3010405b7b808dc4b4`
    (solo la tabella n-gram, IQ4_NL);
  - `mmproj-BF16.gguf`, 902.822.144 byte, `db3ccef727493272bd338ca87a3e186caaf5fe442118de1c561f7e07ac15a70e` (il proiettore della visione).

  Nessun altro file binario della comunità: né le altre compressioni di Unsloth, né la sua mappa d'importanza, né i suoi file MTP, né il file MTP di
  Strata, né versioni MLX della comunità. In più, della stessa revisione, solo i testi (`LICENSE` e tre `README`) e due piccoli script letti e mai
  eseguiti (`MTP/graft_mtp.py`, `engram/set_split.py`); e, per un confronto e non usati, due tratti di byte dello stesso file alla revisione del 4
  dicembre (`85a51187…`: l'intestazione, 11 MB, e la testa MTP, 594 MB). La scheda dell'eccezione, con tutto, è
  `qwen4_completamento_20261208/pesi.noindex/unsloth_Qwen4-35B-A3B-GGUF_252c8a4e/ECCEZIONE_UNSLOTH.md` nei laboratori.
- **Strata 0.2.28** (`Niko1221/Strata`, MIT, tag `v0.2.28` = commit `e654c315…`) e **metal-cpp** di Apple (`release/metal-cpp_macOS26_iOS26` =
  `f567ed83…`), sorgenti letti e compilati da noi; **mlx-vlm 0.8.4** (`Neywa-Labs/mlx-vlm`, ex `Blaizzy`, MIT) con mlx 0.32.5 da PyPI con le impronte.

### 54.1 La preparazione (campo)

- llama.cpp ricompilato allo stesso commit del § 53 (`8b8662c`) per avere `llama-imatrix`: il `llama-server` ricompilato ha la stessa impronta di
  quello del § 53 (`9f82fab6…`): la compilazione è riproducibile. Le corse usano l'eseguibile del § 53.
- **Mappa d'importanza** sul tronco Q8_0: 50 pezzi da 2.048 segni in 21,6 minuti (24 s a pezzo; gli esperti che non stanno nella grafica si leggono
  dal disco), perplessità sul testo di calibrazione 12,58; swap 1,58 GB in tutto (una punta di circa 0,74 GB in un minuto all'inizio, sotto la
  soglia della guardia); file da 0,40 GB.
- **IQ4_XS con la mappa**: 79 s, 18,94 GB (4,32 bit per peso). **IQ3_XXS con la mappa**: al primo tentativo llama.cpp si ferma («Missing importance
  matrix for tensor output_hc_down.weight in a very low-bit quantization»: la mappa non raccoglie i tensori della testa d'uscita); rifatta tenendo
  in Q8_0 i due tensori `output_hc_down` e `output_hc_up` (8.192 × 256, già Q8_0 nel tronco): 591 s, 13,78 GB (3,14 bit per peso). La IQ3_XS (più
  grande) non si è fatta per lo spazio sul disco.
- **Testa MTP** convertita dall'FP8 ufficiale con `convert_hf_to_gguf.py --mtp`: 19 s, 2,0 GB (Q8_0; la testa e le matrici di ingresso e d'uscita).
- **La UD-IQ4_XS e il comando della guida di Unsloth**: con `-ot per_layer_token_embd=CPU` (la guida) llama.cpp spegne l'adattamento automatico alla
  memoria (`--fit`), mette tutto il tronco sulla grafica e ogni calcolo finisce in «Insufficient Memory» (campo, primo tentativo). Senza quell'opzione,
  con la lettura a richiesta della tabella n-gram (`--lazy-mode on`) e le impostazioni contro lo swap del § 53.5, funziona.
- **La 3 bit tutta nella grafica**: la IQ3_XXS col contesto della lettura (16.384 segni) lascia 2,28 GB di memoria libera o recuperabile (2,13 GiB;
  cablata 18,6 GB), sotto i 3 GB chiesti; è la più piccola delle 3 bit. Da arbitro, col contesto a 4.096, durante le corse la memoria libera o
  inattiva è stata quasi sempre sotto i 3 GB (sopra nello 0,3 per cento dei 13.004 campioni della sonda, sotto i 2 GB nel 9,1), con la mediana fra
  2,0 e 2,7 GB secondo il modo, fino a 1,1 GB nei modi col ritaglio alto e di rilettura, dove anche la memoria cablata sale da 18,4 a 19,3-20,1 GB
  (che sia il server, con le immagini più grandi e le risposte più lunghe, è dedotto): il margine di 3 GB quasi non c'è; nessuna pagina scambiata.
  (GB da 10^9 in tutto il paragrafo, come nel § 53.)

### 54.2 Da arbitro: un segno da scrivere, un prompt da leggere (campo)

L'arbitro scrive una cifra sola: il costo è la lettura del prompt (circa 1.300 segni col ritaglio ingrandito ad almeno 1.024 segni d'immagine, circa
220 senza immagine). Prove dei costi su 20 dubbi (tempi: mediane delle 19 richieste dopo la prima; per la Q4_K_M, del client su tutte e 20):

| strada | col ritaglio | senza immagine | rilettura del ritaglio (scrive la riga) | lettura del prompt col ritaglio | letti dal disco a dubbio | energia netta a dubbio, col ritaglio | memoria cablata |
|---|---|---|---|---|---|---|---|
| Q4_K_M (nostra) | 18,5 s | 7,9 s | circa 20 s (coi punti di ripresa accesi) | — | — | — | — |
| UD-IQ4_XS (Unsloth) | 13,6 s | 2,7 s | — | 97 segni/s | 7,4 GB | 231 J (indicativo) | 16,5 GB |
| IQ4_XS con la mappa (nostra) | 9,2 s | 1,0 s | — | 144 segni/s | 3,9 GB | 140 J (indicativo) | 16,6 GB |
| IQ3_XXS con la mappa, tutta nella grafica (nostra) | 2,1 s | 0,25 s | 2,75 s (scrittura 62,6 segni/s) | 615 segni/s | 0,01 GB | 134-135,5 J (corse lunghe) | 18,4 GB |

L'energia netta è il **carico del sistema** (`SystemLoad`) durante la corsa meno il riposo (7,46 W), per la durata, divisa per i dubbi. **La sonda del
carico si aggiorna una volta al minuto**: valgono solo le finestre di più minuti. Per la 3 bit la tabella dà quindi le corse lunghe (134,0 J sullo
sviluppo, 723 dubbi, e 135,5 sulla prova, 1.512; senza immagine circa 15 J, la rilettura 160 J): la sua prova dei costi, da 5 a 55 secondi a modo,
dava 89 J, un artefatto. Le finestre col ritaglio delle due 4 bit durano 194 e 271 secondi: 231 e 140 J sono indicativi, probabilmente un po' bassi (il
primo minuto porta ancora il valore di prima: dedotto). Con i numeri delle corse lunghe la 3 bit spende per dubbio circa quanto la IQ4_XS: è quattro
volte più svelta, ma assorbe circa 70 W invece di 22 (dedotto). Si usa il carico del sistema e non la potenza in ingresso perché le corse pilota della
UD-IQ4_XS e della IQ4_XS sono state fatte con la batteria ancora in carica (al 99 e al 100 per cento): con la potenza in ingresso sarebbero 409 e 175
J (campo; diario, 23:08-23:15; registro delle deviazioni del giro, voce 12). Con la batteria ferma le due misure coincidono entro l'1,5 per cento:
le misure d'energia del § 53 (batteria tenuta all'80 per cento in tutte le 24 sonde) non sono toccate.

Dove una parte degli esperti resta fuori dalla grafica (4 bit, `--fit` col margine di 5 GB), ogni pezzo di prompt li fa calcolare al processore e li
rilegge dal disco (dedotto dai tempi e dalle letture del disco, che sono misurate): con i punti di ripresa del contesto accesi (di serie) il prompt di
un dubbio si spezzava in tre pezzi e la Q4_K_M chiedeva 24,4 s; spenti (`--ctx-checkpoints 0`), 18,5. Tutta nella grafica la 3 bit non legge quasi niente dal disco e va più di quattro volte più svelta della 4 bit
più veloce (2,1 contro 9,2 s col ritaglio; 0,25 contro 1,0 senza immagine).

### 54.3 Da lettore: le quattro compressioni di llama.cpp sulle stesse 24 pagine (campo)

Le 12 pagine di P1 del § 53 (6 antiche di W, 6 digitali pulite di D) e il sottoinsieme fisso del banco (12 pagine di 6 documenti, forma pulita), con
l'istruzione del § 53.3 e l'impostazione finale del § 53.5 (le impostazioni contro lo swap; l'immagine limitata a 2.116 segni); una corsa alla volta,
dalle 03:54 alle 05:43 del 9 dicembre, con la batteria ferma all'80 per cento (ingresso e carico entro lo 0,3 per cento: l'energia vale, indicativa
per le finestre di 6-9 minuti con la sonda a un minuto). Metri di `misure_strade.py` e `banco_strade.py` (gli stessi del § 53.7 e del § 53.9), costi di
`costi_q4.py` (§ 53), in `misure/20261209_0544_riassunto_strade/` del laboratorio. Nessuna pagina scambiata in nessuna corsa.

| strada | secondi a pagina, P1 / banco (mediana) | lettura del prompt, segni al secondo | scrittura, segni al secondo | letti dal disco a pagina | memoria cablata | energia netta a pagina | parole perse su P1, antiche / digitali | parole perse sul banco (richiami di nota su 22) |
|---|---|---|---|---|---|---|---|---|
| Q4_K_M (nostra) | 42,7 / 36,8 | 114,6 | 35,1 | 14,0 GB | 16,6 GB | 0,54 Wh | 2,42 / 4,00 | 8,47 (16) |
| UD-IQ4_XS (Unsloth) | 39,4 / 33,2 | 124,2 | 35,4 | 10,5 GB | 16,6 GB | 0,52 Wh | 2,32 / 4,76 | 8,39 (10) |
| IQ4_XS con la mappa (nostra) | 37,1 / 31,1 | 127,3 | 39,9 | 8,9 GB | 16,6 GB | 0,30 Wh | 2,42 / 4,92 | 8,26 (10) |
| IQ3_XXS con la mappa, tutta nella grafica (nostra) | 17,9 / 14,9 | 390,7 | 61,2 | 0,17 GB | 18,6 GB | 0,30 Wh | 7,86 / 4,96 | 8,24 (15) |

**Con lo stesso file e le stesse impostazioni il testo non cambia da una notte all'altra** (campo, impronte dei testi pagina per pagina; revisione
indipendente, quarta passata, e controllo mio): la Q4_K_M di stanotte scrive, al byte, gli stessi testi delle corse della notte prima con
l'impostazione finale (W_b e D pulita, § 53.5) sulle 12 pagine di P1, e gli stessi sulle 12 del banco (W_b aveva ancora la cache dei prompt accesa:
il testo non cambia, come il § 53.5 deduceva). Cambia invece il conto: su P1 l'1,53 per cento della notte prima contro il 3,20 di stanotte, con testi
identici. Il metro di P1 rimette in gioco le parole non trovate su una pagina contro le pagine vicine lette dallo stesso lettore
(`numeri.testo_pagine` del banco); quelle corse avevano letto i documenti interi (91 e 75 pagine), quelle di stanotte solo le pagine di P1: la
differenza sta su due pagine ISTAT con le tabelle (48 parole perse contro 6, 64 contro 33), due antiche e un'altra digitale. I numeri di P1 di
stanotte si confrontano fra loro e con la corsa P1 del § 53.7, anch'essa sulle sole 12 pagine, non con l'1,53. Quanto cambia il testo se cambiano solo
i calcoli, sullo stesso file: con le impostazioni di serie la Q4_K_M perdeva il 3,69 per cento sulle antiche e il 3,38 sulle digitali (§ 53.7), con
quelle contro lo swap 2,42 e 4,00 (testi diversi su 5 pagine su 12). Su P1, quindi, differenze di un punto o due fra le strade possono venire da
qualunque cambio nei calcoli e non dicono quale strada legga meglio (dedotto); sul banco, dove il metro guarda la pagina sola, la Q4_K_M ridà l'8,47
della notte prima. I tempi invece variano anche a testi identici: sulle 6 pagine digitali, dal 2 all'11 per cento per pagina fra le due notti
(campo). La 3 bit ha girato tutta sulla grafica (`--fit off -ngl 99`, con `-b 2048 -ub 2048` e `--cache-ram 0`); le altre col margine di 5 GB del
§ 53.5. Le mediane dei tempi sono delle 11 pagine dopo la prima; le parole perse sul banco sono sulle 10 pagine con la verità.

Che cosa dice. Le tre 4 bit leggono allo stesso modo, entro quanto il testo cambia con un cambio nei calcoli: sul banco dall'8,26 all'8,47 per cento
di parole perse, sulle pagine antiche di P1 2,3-2,4. Le due compressioni a 4 bit più piccole leggono meno richiami di nota sul banco (10 su 22, la
Q4_K_M 16): la differenza sta su due pagine di due documenti, e la stessa Q4_K_M ne legge 16, 9 e 10 nelle tre forme del banco (§ 53.9): indicativo.
**La 3 bit tutta nella grafica legge il banco e le pagine digitali come le 4 bit, ma sulle pagine antiche perde molto di più** (7,86 per cento, su sei
pagine: indicativo): quasi tutto da una pagina lunga, 165 parole perse su 1.737 (la Q4_K_M 12). Fra le digitali, con la 3 bit e con nessun'altra
strada, una pagina della Gazzetta arriva al tetto di 8.192 segni, in 142 secondi, con 5 parole perse e nessuna in più. In compenso, a metà delle
pagine, la 3 bit è più di due volte più svelta (mediana 17,9 s contro 42,7); in tutto, con la pagina al tetto, 359 s per le 12 pagine di P1 contro
547 della Q4_K_M (sul banco 197 contro 493); legge il prompt più di tre volte più in fretta, scrive 61 segni al secondo invece di 35 e non rilegge
quasi niente dal disco. Fra le 4 bit, che tengono gli esperti in parte sul disco, va più svelta chi ne rilegge meno (da 14,0 GB a pagina della Q4_K_M
a 8,9 della IQ4_XS con la mappa; il nesso è dedotto). Energia a pagina (indicativa; dalla potenza in ingresso, uguale al carico del sistema entro lo
0,3 per cento): su P1 0,30 Wh la IQ4_XS e la 3 bit (con la pagina al tetto), 0,52-0,54 la UD-IQ4_XS e la Q4_K_M; sul banco 0,19 la 3 bit, 0,30 la
IQ4_XS, 0,36 la Q4_K_M, 0,41 la UD-IQ4_XS. La stessa Q4_K_M assorbe circa 50 W su P1 e 39 sul banco: fra le 4 bit l'ordine dell'energia non è sicuro.

### 54.4 La testa MTP: accetta più di otto segni su dieci, ma non accelera (campo)

La previsione di più segni per passo (MTP) con la testa convertita da noi dall'FP8 ufficiale (§ 54.1, Q8_0, 2,0 GB) sulla Q4_K_M e sulla IQ4_XS con
la mappa (la IQ4_XS con la MTP in più rispetto al metodo, in coda dall'inizio: registro delle deviazioni del giro, voce 23), e con quella dentro il
file della UD-IQ4_XS; `--spec-type draft-mtp --spec-draft-n-max 2`; le stesse 12 pagine di P1 e le stesse
impostazioni del § 54.3; dalle 05:43 alle 06:06 e dalle 06:58 alle 07:07 del 9 dicembre. Le velocità sono quelle che il server scrive per ogni
pagina (mediane delle 11 pagine dopo la prima).

| strada | MTP | secondi a pagina | lettura del prompt, segni al secondo | scrittura, segni al secondo | segni proposti accettati | letti dal disco a pagina | parole perse su P1 |
|---|---|---|---|---|---|---|---|
| Q4_K_M | spenta | 42,7 | 114,6 | 35,1 | — | 14,0 GB | 3,20 |
| Q4_K_M | accesa | 60,6 | 81,4 | 26,0 | 83,2 per cento (7.097 su 8.528) | 29,7 GB | 3,63 |
| UD-IQ4_XS | spenta | 39,4 | 124,2 | 35,4 | — | 10,5 GB | 3,52 |
| UD-IQ4_XS | accesa | 45,0 | 99,0 | 36,9 | 83,5 per cento (7.180 su 8.596) | 16,8 GB | 3,68 |
| IQ4_XS con la mappa | spenta | 37,1 | 127,3 | 39,9 | — | 8,9 GB | 3,65 |
| IQ4_XS con la mappa | accesa | 43,0 | 94,7 | 39,9 | 81,9 per cento (7.048 su 8.604) | 14,3 GB | 3,62 |

Che cosa dice. La testa indovina bene (più di otto segni proposti su dieci sono accettati), ma **su questo Mac, con gli esperti in parte sul disco,
la MTP non accelera**: con la Q4_K_M la scrittura scende da 35 a 26 segni al secondo e la pagina chiede 18 secondi in più; con la UD-IQ4_XS e con la
IQ4_XS la scrittura resta quasi uguale (37 contro 35, 40 contro 40), la lettura del prompt rallenta e la pagina chiede 6 secondi in più. In tutte e
tre le strade il disco rilegge molto di più (dedotto: ogni passo verifica più segni insieme, e gli esperti che servono a quei segni vanno riletti dal
disco; con la Q4_K_M e la IQ4_XS anche la testa da 2 GB, nello stesso margine, può lasciare più esperti fuori dalla grafica: non verificato). Il testo
cambia (campo, impronte dei testi): con la MTP la Q4_K_M scrive testi diversi su 7 pagine su 12, la UD-IQ4_XS e la IQ4_XS su 6 (la verifica di più
segni insieme cambia i calcoli: dedotto). Le parole perse cambiano quasi solo su una
pagina ISTAT con le tabelle (con la Q4_K_M da 64 a 93), dentro quanto il testo cambia con le impostazioni (§ 54.3). Con la 3 bit tutta nella grafica la
MTP non è stata provata.

**Le velocità, per un confronto con un PC con una scheda Nvidia** (campo; Qwen4-35B-A3B, 35 miliardi di parametri e 3 attivi per parola; MacBook Pro
con M5 Pro, 24 GB di memoria unificata; llama.cpp `8b8662c` col motore Metal; un utente alla volta; prompt di circa 2.160 segni, quasi tutti
d'immagine (al più 2.116, il limite di serie); contesto di 16.384 segni; decodifica greedy; mediane per pagina): **IQ3_XXS tutta nella memoria della
grafica, lettura del prompt 391 segni al secondo e scrittura 61**; IQ4_XS con la mappa 127 e 40 (con la MTP 95 e 40); UD-IQ4_XS 124 e 35 (con la MTP
99 e 37); Q4_K_M 115 e 35 (con la MTP 81 e 26). Le 4 bit non stanno nella memoria che la grafica può tenere (il «recommended working set» di Metal, circa 19 GB) e leggono a
ogni pagina da 9 a 14 GB dal disco interno (fino a 30 con la MTP): su un PC conta quanta memoria ha la scheda, e se il modello ci sta intero (dedotto).
Per il confronto: la lettura del prompt comprende la codifica dell'immagine (dedotto dal sorgente del server, `tools/server/server-context.cpp`);
blocchi di 2.048 segni (`-b 2048 -ub 2048`); le 4 bit con `--fit` e un margine di 5 GB (una parte degli esperti calcolata dal processore e riletta
dal disco a ogni pagina), la 3 bit tutta sulla grafica (`--fit off -ngl 99`); mediane delle 11 pagine dopo la prima. Quanto andrebbe una scheda
Nvidia non è misurato; su un PC con abbastanza memoria di sistema la parte del modello che non sta nella scheda resterebbe in memoria e non sul disco
(dedotto).

### 54.5 L'immagine senza il limite di 2.116 segni (campo)

Con `--image-max-tokens 4096` la Q4_K_M vede la pagina più grande: il prompt passa da 2.164 a 2.840 segni (mediane; quartili da 2.515 a 2.840).
Sulle 12 pagine di P1: 57,6 s a pagina (contro 42,7), prompt 92 segni al secondo, scrittura 32, 22,4 GB letti dal disco a pagina, nessuna pagina
scambiata; parole perse 2,94 per cento (antiche 2,51, digitali 3,38) contro 3,20 (2,42 e 4,00) con il limite di serie; testi diversi su 10 pagine
su 12. **Nessuna differenza chiara**: una delle due pagine ISTAT con le tabelle perde meno (45 parole contro 64), le altre pagine digitali uguali, le
antiche entro poche parole a pagina; dentro quanto il testo cambia con un cambio nei calcoli (§ 54.3; dedotto): la stessa pagina ISTAT perde 64
parole col limite di serie, 45 qui e 93 con la testa MTP. Sul sottoinsieme del banco (06:48-06:58 del 9 dicembre, 581 s, conti in
`misure/20261209_0659_strade_banco/`): 46,2 s a pagina contro 36,8, prompt di 2.778 segni (mediana), 17,7 GB letti dal disco a pagina, 0,43 Wh a
pagina (indicativo); parole perse 8,12 per cento contro 8,47, richiami di nota 14 su 22 contro 16: anche qui nessuna differenza chiara (dedotto).

### 54.6 Strata 0.2.28: con gli stessi file una pagina in 23 secondi invece di 39-43, rileggendo il disco tre volte di più (fonte e campo)

**Come l'abbiamo fatto girare.**
- **Compilazione** (campo, 8 dicembre, 19:36): il motore per il Mac (`engine/metal`, forma `q4_lite`, con metal-cpp di Apple) e il lettore
  d'immagini `strata-vision`, con CMake e Ninja del laboratorio, nel recinto senza rete; la compilazione non scarica niente (sorgente letto da un
  sotto-agente, `fonti/REFERTO_STRATA_COMPILAZIONE.md` del laboratorio). `strata --version` «0.1.74-metal», `--geometry` «q4_lite»; esperti Q4_K,
  Q6_K e IQ4_XS «supported». Impronte: `strata` `08c89854…`, `strata-vision` `2af94608…`.
- **Preparazione** (campo, 9 dicembre, 06:18-06:19), con gli strumenti del repository di Strata e il Python di un nostro ambiente: per la UD-IQ4_XS
  una vista del tronco a 40 blocchi senza la testa MTP (`qwen4_split_gguf.py`, 19,92 GB, 29 s) e il pacchetto delle parti dense (`iq_pack.py`, 0,81
  GB); per la nostra Q4_K_M solo il pacchetto (0,81 GB); un profilo neutro degli esperti (`qwen4_neutral_profile.py`).
- **Avvio**: il server Python del repository (`serve/server.py`, `RUN_UD.json` `758d07a3…`), motore e visione sulla GPU, immagine fino a 2.116
  segni come llama.cpp, esperti letti dal disco a richiesta (`--mmap-experts`, una cache di 64 esperti nella grafica), contesto di 16.384 segni,
  nessun riuso del prompt, **MTP spenta**; `STRATA_NO_ACQUIRE=1`, `STRATA_UPDATE_CHECK=0`, `STRATA_METAL_KEEP_FREE_GB=9`; casa, stato e file
  temporanei nel laboratorio, tutto nel recinto senza rete: zero byte all'esterno in ogni corsa. Il file MTP di Strata (`.strata`, della comunità)
  non si usa (decisione del maintainer).
- **Le bozze dal suffisso erano accese** (campo; fonte, il sorgente; registro delle deviazioni del giro, voce 20). Con un pacchetto nativo Strata
  vuole `--spec 2`, e con quello, di serie, propone segni copiandoli dal testo già visto, che il modello verifica; si spengono solo con
  `--suffix-draft 0`. Con la UD-IQ4_XS sulle pagine di P1 sono stati accettati 985 segni proposti su 1.989, circa il 9 per cento dei segni scritti,
  sul banco 505 su 953, circa il 6 per cento; con la Q4_K_M 774 su 1.549 e 540 su 984, circa il 7 e il 6 per cento. **La velocità di scrittura di Strata comprende quindi una previsione che llama.cpp non aveva**; il sorgente avverte che
  così il testo può differire di poco da quello senza previsione (per un'altra scheda; per questo Mac non verificato).
- **Da arbitro**: il server non ha la grammatica; la cifra si ottiene con `logit_bias` +100 sulle tre cifre e le loro probabilità con
  `allowed_token_ids`, rinormalizzate fra le tre; il ritaglio è ingrandito prima ad almeno 1.024 segni (Strata non ha un minimo di segni d'immagine).

**Da lettore** (campo; le stesse 24 pagine e lo stesso metro del § 54.3; dalle 06:19 alle 06:48; conti in `misure/20261209_0648_riassunto_strade/`;
energia indicativa, finestre di 5-6 minuti):

| motore e file | secondi a pagina, P1 / banco | lettura del prompt, segni al secondo (Strata senza la codifica dell'immagine) | scrittura, segni al secondo | letti dal disco a pagina | memoria cablata | energia netta a pagina | parole perse su P1 (antiche / digitali) | parole perse sul banco (richiami su 22) |
|---|---|---|---|---|---|---|---|---|
| Strata, UD-IQ4_XS | 23,4 / 20,8 | 811 | 41,0 | 29,7 GB | 18,2 GB | 0,21 Wh | 3,84 (2,58 / 5,15) | 7,99 (11) |
| llama.cpp, UD-IQ4_XS (§ 54.3) | 39,4 / 33,2 | 124 | 35,4 | 10,5 GB | 16,6 GB | 0,52 Wh | 3,52 (2,32 / 4,76) | 8,39 (10) |
| Strata, Q4_K_M | 23,4 / 21,4 | 818 | 40,9 | 41,7 GB | 16,8 GB | 0,37 Wh | 3,81 (2,64 / 5,02) | 8,57 (12) |
| llama.cpp, Q4_K_M (§ 54.3) | 42,7 / 36,8 | 115 | 35,1 | 14,0 GB | 16,6 GB | 0,54 Wh | 3,20 (2,42 / 4,00) | 8,47 (16) |

**Da arbitro sull'insieme fisso** (campo; i 120 dubbi del BANCO_CORRETTORE § 8.7; 06:30-06:37), Strata con la UD-IQ4_XS: 2,56 s a dubbio col
ritaglio e 0,72 senza immagine (llama.cpp con lo stesso file 12,3 e 2,6), lettura del prompt 798 e 329 segni al secondo (dal motore, senza la
codifica dell'immagine), **14,7 e 6,3 GB letti dal
disco a dubbio**, energia netta circa 113 J a dubbio col ritaglio (indicativa: finestra di 5 minuti; quella senza immagine, un minuto e mezzo, non
vale); stessa scelta di llama.cpp con lo stesso file in 116 dubbi su 120 col ritaglio e in 107 senza immagine; stessa scelta della Q4_K_M 95,0 e
78,3 per cento; così come risponde, errori dopo 24 e 15 su 23 (§ 8.7: su 120 dubbi non dice quale giudichi meglio). Strata con la nostra Q4_K_M
(07:07-07:15): 2,72 s a dubbio col ritaglio e 0,79 senza immagine (llama.cpp con lo stesso file 17,5 e 7,3), 17,5 e 7,8 GB letti dal disco a dubbio,
energia netta circa 95 J col ritaglio (indicativa; senza immagine non vale); stessa scelta di llama.cpp con lo stesso file in 111 e 114 dubbi su 120;
così come risponde, errori dopo 30 e 22 su 23.

**Senza le bozze dal suffisso** (campo; corsa in più, esplorativa, registro delle deviazioni del giro, voce 21; Strata con la UD-IQ4_XS e
`--suffix-draft 0` sulle 12 pagine di P1, 07:15-07:21, l'ultima corsa del giro): 25,4 s a pagina invece di 23,4 (in tutto 346 s invece di 333),
scrittura 39,3 segni al secondo invece di 41,0, 31,8 GB letti dal disco a pagina, 0,24 Wh a pagina; nessuna bozza nel registro del motore; parole perse
identiche (3,84 per cento, antiche 2,58, digitali 5,15), testo diverso su una pagina su 12. **Le bozze dal suffisso pesano poco**: senza, la
scrittura rallenta di circa un ventesimo e il tempo a pagina cresce di meno di un decimo (mediane). Anche la lettura del prompt è cambiata (906 segni
al secondo invece di 811), senza che le bozze c'entrino (dedotto: le bozze toccano la scrittura, non la lettura del prompt): nella corsa con le bozze
la lettura del prompt andava, pagina per pagina, da 703 a 912 segni al secondo (quartili), e 906 sta dentro (campo).

Che cosa dice. **Con gli stessi file Strata va molto più svelta di llama.cpp**: una pagina in 23 secondi invece di 39-43, un dubbio da arbitro in 2,6
secondi invece di 12,3, con meno energia a pagina (0,21 e 0,37 Wh contro 0,52 e 0,54; indicativo). Le velocità del prompt non si confrontano
direttamente: quella di Strata (811-818 segni al secondo) viene dal suo motore e non comprende la codifica dell'immagine, che fa `strata-vision`
prima; quella di llama.cpp la comprende (dedotto dai due sorgenti, `terminal/serve/server.py` di Strata e il server di llama.cpp, § 54.4). Il tempo a
pagina e a dubbio, preso dal client, comprende tutto in tutti e due. Scrive un po' più in fretta (41 segni al
secondo contro 35), ma lì conta anche la previsione dal suffisso. **Legge però dal disco molto di più**: da lettore tre volte tanto (30-42 GB a
pagina contro 10,5-14,0); da arbitro col ritaglio da una volta e mezza a due volte e mezza (14,7 e 17,5 GB a dubbio contro 6,1 e 12,4); in tutta la
corsa da arbitro con la UD-IQ4_XS (7 minuti) SMART conta 2,5 TB letti (dedotto: Strata legge gli esperti a pezzi grandi e in fila, quasi alla velocità del
disco, mentre llama.cpp li prende a pezzetti dalla mappatura in memoria); dei 16,4 TB letti in tutto il giro (SMART), 7,9 sono delle corse di
Strata. Le letture non consumano il disco come le scritture (dedotto). Nella corsa
di P1 con la UD-IQ4_XS sono finite nello swap circa 0,44 GB in 6 minuti (sotto la guardia); nelle altre niente. Parole perse: vicine a quelle di
llama.cpp con gli stessi file, dentro quanto il testo cambia con un cambio nei calcoli (§ 54.3; dedotto).

### 54.7 MLX con mlx-vlm 0.8.4: fermato dalla guardia dello swap (campo)

L'ambiente (da PyPI con le impronte: mlx 0.32.5, mlx-vlm 0.8.4, transformers 5.27.0, niente torch; scaricamenti spenti, recinto senza rete) e la
ricetta (dalla lettura del sorgente, `fonti/REFERTO_MLX_RICETTA.md`: conversione dall'FP8 ufficiale a 4 bit, gruppo 32, da una vista con
collegamenti fisici alle schede ufficiali e il config senza la `quantization_config`, perché altrimenti gli esperti resterebbero a 8 bit) erano
pronti. **La conversione è stata fermata dalla guardia dello swap dopo 9 secondi** (06:48:14-06:48:23 del 9 dicembre): 1,62 GiB scritti nello swap
in 10 secondi, con 4 dei 17 pezzi del modello convertito già scritti (8,38 GB, inutilizzabili). Come vuole il brief, fermata, scritta, e la coda è
passata oltre: il lettore e l'arbitro MLX non si sono fatti. Perché la conversione faccia scrivere nello swap non è stato indagato (non verificato);
una conversione a pezzi, un file alla volta, potrebbe evitarlo, ma non è stata provata.

### 54.8 Che cosa resta

- **MLX** non misurato: la conversione a 4 bit fermata dalla guardia dello swap (§ 54.7); una conversione a pezzi, un file alla volta, non provata.
- **La terza parte del metodo** non fatta: le 33 pagine rimaste della D rovinata (§ 53.13), i parametri della scheda sulle 12 pagine di P1 (il
  lettore del § 53 ha temperatura e penalità scritte nel codice: ne servirebbe uno nuovo), altre pagine per la Q8_0 dal disco. Nemmeno la
  perplessità su un testo tenuto da parte (metodo, § 2) né InferSSD da arbitro.
- **La MTP con la 3 bit tutta nella grafica** non provata (la testa da 2 GB toglierebbe memoria a una strada che ha già il margine stretto, § 54.1:
  dedotto).
- **Strata** provato solo con la UD-IQ4_XS e la nostra Q4_K_M, sulle 24 pagine e sull'insieme fisso; il suo file MTP non usato (decisione del
  maintainer).
- **Il confronto con una scheda Nvidia** non è misurato: il § 54.4 dà le velocità di questo Mac con le condizioni per confrontarle.
- Lo studio delle righe che legge solo Apple: BANCO_CORRETTORE § 8.8.
- **Per l'app**: niente; Qwen 4 non è nell'app (§ 53.13).

### 54.9 Riproducibilità

Laboratorio `~/Developer/scabopdf-mac-lab/qwen4_arbitro_strade_20261208/`: metodo `metodo/METODO_congelato_1911.md` `35e5f2b0…`, registro delle
deviazioni (23 voci), `DIARIO.md`. **Pesi di stanotte** (`registri/impronte_pesi.txt`, sha256): IQ4_XS con la mappa 18.937.912.992 byte `be80197f…`,
IQ3_XXS con la mappa 13.781.812.896 byte `27edf5dc…`, testa MTP Q8_0 2.005.577.856 byte `74b846ce…`, mappa d'importanza 395.708.384 byte
`6ba86ff4…`; i GGUF del § 53 con le impronte del § 53.14; la UD-IQ4_XS di Unsloth con quelle del § 54.0. **Programmi**: llama.cpp `8b8662c`
(`llama-server` `9f82fab6…`); Strata `e654c315` con metal-cpp `f567ed83` (`strata` `08c89854…`, `strata-vision` `2af94608…`; comandi
`ambienti/strata/RUN_UD.json` `758d07a3…`, `RUN_Q4KM.json` `380ba7df…`, `RUN_UD_NOSUF.json` `d54b9172…`); recinto senza rete
`sandbox_solo_localhost.sb` `0e50c559…`. **Strumenti**: il lettore del § 53 (`corsa_qwen4.py` `4dc7e30a…`, istruzione `b0baad43…`), `comandi_q4.py`
`427272e5…` (`b298130d…` per l'ultima corsa, con la riga di Strata senza bozze), `corsa_arbitro_strata.py` `4bd7bd64…`, `arbitro_strata.py`
`c17914a4…`; i conti con le impronte in `misure/20261209_0648_riassunto_strade/IMPRONTE_STRUMENTI.txt`. Ogni corsa ha nella sua cartella
(`uscite/20261208_79799f0_*`) `comando.json`, `impronte.txt`, `run.log`, `rete.txt`, le sonde e i costi; SMART prima e dopo in `registri/smart.log`;
stato termico in `registri/termico.log`. **Misure**: `misure/20261209_0618_riassunto_strade/` (le strade di llama.cpp, la MTP e l'immagine grande su
P1), `misure/20261209_0648_riassunto_strade/` (con Strata), `misure/20261209_0659_strade_banco/` (il banco con l'immagine grande),
`misure/20261209_0721_riassunto_strade/` (il riassunto finale, con tutte le corse); ogni riassunto si rifà dalle uscite con
`strumenti/riassunto_strade.sh`. Le cartelle delle misure hanno nel nome giorno e ora (`AAAAMMGG_HHMM`); il commit del repo (`79799f0`) sta nel nome delle uscite da
cui sono calcolate. La cartella `misure/20261209_0659_banco_img4096/` è un tentativo fallito (il Python del repo, senza numpy), da non usare.
