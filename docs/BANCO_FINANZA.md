# Il banco di banca e finanza (26-27 dicembre 2026)

> Giro di sola misura e riflessione: nessuna riga di codice cambiata, nessuna build. Si misura come leggono 31 documenti nuovi e difficili di banca e finanza, di livello giuridico alto:
> ScaboPDF senza modelli, ScaboPDF coi modelli che l'app ha oggi, e gli strumenti di laboratorio alle ultime versioni. Tutto contro un riferimento indipendente, letto a occhio e sigillato
> prima di vedere qualunque uscita. Codice misurato: main `09c5c73`, identico nel codice (`app`, `pipeline`, `shared`) a `275d784`, cioè alla build 79 dell'iPad e alla 15 del Mac.
>
> **Solo numeri e descrizioni**: nessun testo dei documenti, nessun titolo, nessun nome di file. Le sigle nuove vanno da v53 a v83; la corrispondenza sta solo nel laboratorio
> (`giro_banco_finanza_20261226_09c5c73`). Etichette di prova: i numeri sono **campo** (misurati in questo giro) salvo dove è scritto **fonte**, **dedotto** o **non verificato**.
> «Banco» senza altro vuol dire i 52 volumi v01-v52 di sempre.

## 1. I materiali

Trentuno documenti, 3.267 pagine: 18 quasi tutti in inglese, 12 in italiano, uno bilingue (v76). Sono tutti nati digitali: nessuno è una scansione e la quota più alta di pagine senza testo è
il 6,2 per cento. Delle 51 pagine senza testo 47 sono bianche; una sola porta contenuto vero, una tabella stampata come immagine (v73, p. 79). Il documento v65 era già nel banco (è v14, stessa
impronta): riceve la sigla nuova ma si tiene a parte, come controllo.

Nove famiglie, confermate guardando le pagine. Tabelle e figure sono le regioni grandi (almeno un ventesimo della pagina) che il modello di impaginazione dell'app vede su tutte le pagine:

| Famiglia | documenti | pagine | tabelle | figure | richiami in apice | com'è fatta |
|---|---|---|---|---|---|---|
| Quaderni di banca centrale | v53, v54, v68 | 128 | 38 | 41 | 157 | una colonna, corpo 12, tabelle e grafici in fondo, bibliografia |
| Rapporti europei e internazionali | v55, v71, v74 | 503 | 176 | 147 | 1.271 | corpo piccolo, moltissime tabelle e grafici, riquadri, frasi d'attacco in grassetto a colori |
| Autorità nazionale dei mercati | v60, v70, v76, v78, v82 | 399 | 125 | 87 | 297 | copertina ruotata, quaderni di ricerca e rapporti statistici; v76 bilingue su due colonne |
| Preprint con copertina di serie | v59, v61, v66, v72, v80, v83 | 303 | 27 | 27 | 1.368 | stessa copertina, note fitte, titoli numerati alla taglia del corpo |
| Working paper sciolti | v62, v67, v81 | 239 | 32 | 21 | 156 | dattiloscritti, tabelle e figure in fondo, uno pieno di formule |
| Riviste impaginate | v57, v64, v75 | 610 | 2 | 9 | 1.094 | v57 fascicolo di 581 pagine, v64 a due colonne, v75 con una colonna di servizio in prima pagina |
| Volumi e rapporti di studio | v56, v73, v77 | 328 | 20 | 96 | 626 | v56 testo di legge con le modifiche (colori e barrato), v73 raccolta di contributi, v77 rapporto con 48 pagine di grafici-immagine |
| Materiali a fondo scuro | v58, v63, v69, v79 | 589 | 371 | 1 | 597 | appunti di studio chiari su scuro; v58, 533 pagine, ha oltre trecento tabelle |
| Controllo | v65 | 168 | 0 | 1 | 924 | già curato nel banco |

Che cosa il PDF dichiara da sé: 14 documenti hanno etichette di struttura (quattro però si dicono non marcati), 14 hanno segnalibri (705 stampati davvero sulla loro pagina, in 12 documenti), 20 un
indice stampato. Sedici hanno una bibliografia. Le pagine a due colonne sono una cinquantina, quasi tutte in v76 (34) e v64 (13): il rilevatore automatico dell'inventario ne segna 85, ma 33 sono tabelle o
copertine, guardate una per una. Le filiere sono molte: Word, InDesign, Distiller, LaTeX, Typst, PDFsharp, ReportLab, Photoshop.
**Attenzione alle etichette «Tabella N»**: contarle non dice quante tabelle ci sono. In v58 le etichette sono 4 e le tabelle vere più di trecento (12 guardate a occhio su 12).

## 2. Il riferimento

**Come è fatto.** 177 pagine su 31 documenti, scelte prima di vedere qualunque uscita, dal solo inventario e con un seme dichiarato, per coprire famiglie e difficoltà: aperture 26, corpo 39, note 33,
bibliografia 11, tabelle 18, figure 23, riquadri 3, due colonne 11, indici 3, altra lingua 7, riempimento 3. Ogni riga stampata ha un ruolo e un posto nell'ordine di lettura: 9.374 righe, 104
titoli coi livelli, 26 titoli di documento, 118 note con 105 richiami, 184 voci di bibliografia, 85 risorse (47 tabelle, 32 grafici, 2 schemi, 2 fotografie, 2 altre), 12 riquadri, 25 pagine
con tratti in altre lingue, tutto l'arredo. 107 pagine sono in inglese e 70 in italiano; 166 a una colonna, 11 a due.

**Quanto è affidabile.** L'ha letto un modello che guardava le pagine, con una guida scritta prima: è lo stesso che conduce il giro, quindi le immagini di quelle pagine sono passate dal suo servizio in rete,
mentre gli strumenti misurati sono girati tutti senza rete. Su 36 pagine la lettura è stata rifatta da capo da un secondo lettore che non vedeva la prima: ruoli
uguali in 1.623 righe su 1.626, ordine in tutte le 956 coppie, titoli 30 su 30, livelli 27 su 30, note e richiami 18 su 18. Una prima passata di revisione su 141 pagine ha trovato un errore e nove
scelte discutibili, tutte corrette o dichiarate; trenta correzioni in tutto. Il limite resta: chi ha letto e chi ha riletto sono lo stesso modello con la stessa guida, quindi l'accordo dice che la
lettura è ripetibile, non che sia giusta. La parte meno sicura sono i **livelli dei titoli**; poi le tabelle a due colonne di capoversi (v56), le tabelle che proseguono su più pagine, le figure doppie
con una didascalia sola, le note di prima pagina.

**Il sigillo.** Il riferimento è stato chiuso alle 12:47:46 del 26 dicembre, prima di aprire qualunque uscita. Una corsa sola era già finita, la cattura dell'iPad simulato (12:10-12:27), ma è rimasta chiusa:
dei suoi 124 file nessuno è stato riletto prima delle 13:03:58, e chi ha annotato o rivisto le pagine non ha mai toccato le cartelle delle uscite (controllato nei registri). Tutte le altre corse cominciano
alle 12:48:52. Impronta `788eae3374e62104c0847220e755d621989161c6147badf05d15129a719686d1`, 357 file. Dopo il sigillo sono entrati tre file, fatti tutti dai soli PDF: l'oracolo dei segnalibri (705 titoli in
12 documenti), l'oracolo degli indici stampati (189 titoli in 10 documenti senza segnalibri) e i riquadri delle 24 risorse che sono soltanto immagine. Dove un documento ha segnalibri e indice, i due oracoli
dicono la stessa cosa (201 voci su 201 in v58, 73 su 74 in v71).

**Le etichette di struttura non sono entrate nel riferimento**, perché sono meno sicure dell'occhio. Lette come se fossero uno strumento, sulle 69 pagine con testo di tredici dei quattordici documenti che le hanno
(v55 è rimasto fuori dal conto) danno 40 pagine buone (ScaboPDF 53), 20 titoli giusti su 53 e 8 note su 43; in v53, v54, v64 e v80 non dicono quasi niente. In v57 invece segnano 806 note, sette su nove di quelle del campione: è una conferma indipendente
che quelle righe, che l'app legge come testo, sono note.

**Un secondo campione, di controllo.** Le regole del § 9 sono nate guardando le 177 pagine, quindi lì il loro guadagno è un tetto. Per vedere quanto regge ho fatto annotare altre sessanta pagine, due per
documento prese a caso con un seme dichiarato (v65 fuori), da cinque lettori che non avevano visto nessuna uscita; otto le avevo lette io prima, e i 52 blocchi coincidono tutti. Sono state sigillate alle
19:56:15 (impronta `ab4a07134bfff43b9d160a61d9aa61ae62eb666218a88aa7f2b6e0e0ab9f6321`, 125 file) e misurate con lo stesso metro, senza ritocchi. Il limite: i documenti sono gli stessi.

**Le metriche.** Il testo si confronta senza maiuscole, accenti e punteggiatura (gli accenti si contano a parte, la punteggiatura no); ogni riga del riferimento si cerca nella pagina giusta e in quelle
accanto. Una **pagina buona** ha almeno il 98 per cento del testo principale, l'ordine giusto, nessun arredo in mezzo, nessuna frase spezzata a metà, nessuna nota incollata dentro una frase e niente di
letto due volte. Dice se il testo si può seguire, **non** se titoli e note sono riconosciuti, se le tabelle sono annunciate, se le note si sentono vicino al loro richiamo, se la frase continua alla pagina
dopo. Perciò accanto alla regola di base ci sono sempre altre due letture. **Con titoli e note giusti**: tutti i titoli e tutte le note della pagina riconosciuti, e niente chiamato titolo o nota che non lo sia,
comprese le scritte di tabelle e grafici chiamate note. **Regola severa**: conta come perdita anche le scritte di tabelle e grafici lette come testo, le note lontane, le frasi tagliate al cambio di pagina e
l'arredo letto da solo. «Testo principale» vuol dire corpo, elenchi, titoli, bibliografia, note e didascalie, lettere e cifre insieme; indici stampati, copertine e pagine dell'editore stanno a parte.

**La prova delle metriche.** Un lettore perfetto costruito dal riferimento prende 100 dappertutto, e ventisei lettori guasti, un guasto alla volta, muovono ciascuno gli indicatori che gli spettano. Tre
revisori indipendenti hanno rifatto le misure da zero (scarto massimo 0,1 punti sul testo), giudicato a occhio quattordici pagine prima di vedere i numeri (51 verdetti uguali su 56) e cercato dove il
confronto favorisce l'app.

**Le correzioni fatte dopo aver visto le uscite** sono sei, valgono per tutti i sistemi, e il lettore perfetto è rimasto a 100. Le più pesanti: la nota incollata dentro una frase ora conta (ScaboPDF da 82,3
a 78,5 pagine buone); la didascalia letta accanto alla tabella vale come legata anche per ScaboPDF, come per gli altri; l'ultima, dopo i tre revisori, ne raccoglie nove insieme. Quest'ultima alza GROBID
(da 62,7 a 67,7) e MinerU (da 87,3 a 91,1), lascia ScaboPDF a 78,5, e gli toglie due numeri che erano troppo buoni: il titolo del documento letto intero (da 76,9 a 19,2 per cento, perché un titolo sentito in
due titoli non è giusto) e i capoversi ricuciti fra una pagina e l'altra (da 95 a 81). Nel saldo delle sei, le pagine buone di ScaboPDF scendono da 80,4 a 78,5, quelle di GROBID salgono da 64,6 a 67,7 e
quelle di MinerU da 87,3 a 91,1.

**Quattro avvertenze** da tenere accanto a tutti i numeri. Trentuno documenti sono pochi: ricampionando i documenti, gli intervalli al 95 per cento sono larghi una ventina di punti. Chi legge dall'immagine è
un po' penalizzato, perché le lettere del riferimento vengono dal testo del PDF: con una lettera sbagliata su cento, un lettore per il resto perfetto scenderebbe a 87 pagine buone su 100. Le pagine quasi
vuote valgono come le altre. Su 41 pagine l'ordine ammette più d'una lettura, e il dubbio era scritto prima delle uscite; accettando le alternative la graduatoria non cambia.

## 3. Che cosa è stato provato

**ScaboPDF senza modelli.** La catena deterministica, sull'iPad (simulatore, iOS 27.0) e sul Mac. L'estrazione è identica nei due mondi in 24 documenti su 31; in sei cambia solo la geometria o lo
stile, in v74 il testo di quattro pagine. La lettura dell'iPad coi modelli si rifà identica sul Mac, 31 su 31, dando alla catena le sue estrazioni e le sue regioni: per questa strada è fatta anche quella
dell'iPad senza modelli. Su un iPad vero non è girato niente.

**ScaboPDF coi modelli dell'app.** Su un PDF che ha già il testo l'app permette una sola combinazione: **Heron** (il modello di impaginazione, su iPad e Mac) più i verdetti dell'officina del Mac. È quella
misurata. Il lettore di Apple e GLM-OCR partono solo se il documento conta come scansione (quattro quinti di pagine senza testo, oppure un quinto e almeno tre, oppure dieci di fila): **nessuno dei 31 ci
arriva**. Per provarli lo stesso, le stesse pagine sono state date all'app come sole immagini: col lettore di Apple i 31 documenti interi, con GLM-OCR le 177 pagine del campione e undici documenti interi.
Le altre voci del catalogo sono provvisorie (l'app non le usa) e il modello di sistema di Apple non ha ancora nessuna funzione nell'app.

**Gli strumenti di laboratorio**, tutti in locale, ciascuno nel suo ambiente, con la rete negata e ogni servizio esterno spento, alle ultime versioni ufficiali:

| Strumento | versione | come legge | licenza |
|---|---|---|---|
| docling | 2.159.2 | testo del PDF, impaginazione con lo stesso Heron dell'app, tabelle col suo modello; provato anche col lettore pdfium | codice MIT, pesi Apache 2.0, CDLA, MIT |
| Surya | 0.24.1, pesi 2.5 | dall'immagine, un modello solo; provato con due motori, llama.cpp e MLX | codice Apache 2.0, pesi con licenza propria di tipo aperto |
| marker | 2.2.1 | veloce (testo del PDF più impaginazione) e bilanciato (con Surya) | codice Apache 2.0, pesi come Surya |
| MinerU | 4.5.4 | catena di modelli, livello `standard` | Apache 2.0 con condizioni aggiuntive |
| Granite Docling v2 | 500M e 2B | dall'immagine, un modello solo, motore MLX | Apache 2.0 |
| PyMuPDF4LLM | 2.3 | testo del PDF e regole, impaginazione leggera | AGPL v3 |
| GROBID | 0.9.1 | nato per gli articoli scientifici: struttura, note, bibliografia | Apache 2.0 |

Queste licenze permettono l'uso di ricerca; resta non verificata solo quella della parte di impaginazione di PyMuPDF4LLM. Surya, Granite Docling e la variante di marker che usa solo il modello visivo hanno letto le 177 pagine del campione; gli altri i 31 documenti interi. Il motore nuovo delle tabelle di docling è stato
provato e scartato: ripete il testo nelle celle (6,9 milioni di lettere ripetute su 10,8) e conta giuste meno righe del vecchio; docling è quindi rappresentato dal motore vecchio. La lettura dei grafici
di docling e il suo motore per Granite rifiutano la scheda grafica del Mac: i due modelli sono stati provati con il motore MLX.

## 4. I risultati

Tutti i numeri di questa sezione sono **campo**, misurati il 26 dicembre sulle 177 pagine del riferimento (158 hanno testo principale). Le tavole famiglia per famiglia stanno nell'appendice, § 14.

### 4.1 In breve

1. **ScaboPDF legge quasi tutto il testo, e nell'ordine giusto**: 97,3 lettere su cento del testo principale (gli altri fra 96,6 e 99,9) e 95,6 pagine su cento in ordine perfetto, come loro. Le pagine buone sono
   78,5 su cento, contro 83,5-93 di tutti gli altri tranne GROBID, che sta a 67,7.
2. **La distanza vera sta nei ruoli.** Titoli giusti 53,8 su cento e tabelle annunciate 61,7: gli altri, GROBID a parte, stanno fra 71 e 93 e fra 94 e 100. E ogni cento elementi che l'app chiama «nota», 72 non
   lo sono. Se a una pagina buona si chiedono anche titoli e note giusti, ScaboPDF scende a 39,2 e gli altri stanno fra 70 e 87. Quasi metà di quel calo viene da una cosa sola, le scritte di tabelle e grafici
   chiamate «nota»: senza contarla ScaboPDF starebbe a 58,2, gli altri dove sono.
3. **A due colonne ScaboPDF è indietro**: sulle undici pagine a due colonne del campione ne ha buone due, docling cinque, MinerU tutte e undici (§ 4.4).
4. **I modelli dell'app, su questi PDF, aggiungono solo gli annunci di tabelle e figure.** Testo, ordine, titoli e note sono identici con e senza. iPad e Mac leggono allo stesso modo.
5. **Due difetti pesanti che nessuna misura del progetto vedeva**: note stampate al piede lette come testo, spesso dentro una frase (v57, 391 pagine su 581; e v23 del banco, 102 su 206), e note che si sentono
   decine di pagine dopo il loro richiamo, dove l'app non riconosce i titoli (fino a 123 pagine, v67).
6. **Il testo barrato di v56 si legge come se fosse in vigore** (§ 6.5).
7. **Dove ScaboPDF è avanti**: dal richiamo si va alla nota con un comando (56,7 su cento, gli altri zero o quasi), le frasi si ricuciono fra una pagina e l'altra, le note non sono mai tagliate a metà, i titoli
   hanno livelli sensati dove docling, marker e MinerU li danno quasi tutti uguali, e pesa pochissimo.

| | pagine buone | con titoli e note giusti | con la regola severa | testo principale | titoli giusti | note riconosciute | tabelle annunciate |
|---|---|---|---|---|---|---|---|
| ScaboPDF | 78,5 | 39,2 | 50 | 97,3 | 53,8 | 66,1 | 61,7 |
| docling | 83,5 | 72,8 | 78,5 | 96,6 | 83,7 | 75,4 | 95,7 |
| docling, lettore pdfium | 89,2 | 79,7 | 84,8 | 99,9 | 87,5 | 82,2 | 95,7 |
| PyMuPDF4LLM | 86,7 | 70,3 | 62 | 99,8 | 74 | 66,1 | 93,6 |
| GROBID | 67,7 | 43,7 | 39,9 | 97 | 30,8 | 28,8 | 25,5 |
| marker veloce | 87,3 | 72,8 | 63,9 | 99,9 | 71,2 | 78,8 | 100 |
| marker bilanciato | 90,5 | 76,6 | 67,7 | 99,9 | 73,1 | 81,4 | 97,9 |
| MinerU | 91,1 | 78,5 | 83,5 | 99,1 | 73,1 | 83,1 | 97,9 |
| Surya, llama.cpp | 92,4 | 85,4 | 69 | 99,8 | 91,3 | 81,4 | 97,9 |
| Surya, MLX | 93 | 86,7 | 69,6 | 99,9 | 93,3 | 81,4 | 97,9 |
| Granite 500M | 85,4 | 73,4 | 63,3 | 98,9 | 76,9 | 74,6 | 95,7 |
| Granite 2B | 88,6 | 77,2 | 65,8 | 99,2 | 89,4 | 76,3 | 97,9 |
| app + Apple, documenti interi | 55,7 | 29,1 | 36,1 | 95,1 | 45,2 | 28 | 66 |
| app + Apple, pagine isolate | 41,1 | 22,2 | 26,6 | 93,5 | 46,2 | 31,4 | 55,3 |
| app + GLM, pagine isolate | 50 | 27,2 | 35,4 | 95 | 42,3 | 37,3 | 57,4 |
| testo del file, com'è | 59,5 | 27,2 | 30,4 | 100 | 0 | 0 | 0 |

**Come si legge la tavola.** Le prime tre colonne vanno sentite insieme. Con la regola di base conta se il testo si può seguire. Con la regola severa ScaboPDF perde 45 pagine: in 34 le scritte di tabelle e
grafici si leggono come testo (è una scelta di prodotto, LAYER2 § 7.9, ma per gli altri il testo della tabella sta nelle celle), in 12 c'è una nota lontana dal suo richiamo. Surya e marker perdono quasi
altrettanto per un motivo opposto: non uniscono una pagina alla seguente e tagliano la frase dove la pagina finisce (37 e 33 pagine). Solo docling e MinerU restano in alto con tutte le regole. Le ultime
quattro righe sono di confronto: l'app costretta a leggere le pagine come immagini, e il testo del PDF preso così com'è, riga per riga.

**La riga «quanti»** delle tavole che seguono dice su quante unità si conta, e dà il numero più alto fra i sistemi: ognuno si giudica su quello che gli si trova. Per ScaboPDF è uguale o di poco minore, salvo dove è
scritto.

### 4.2 Le tre vie di ScaboPDF

**Senza modelli e coi modelli.** Sulle 177 pagine ogni misura di testo, ordine, titoli, note, arredo e bibliografia è identica. I modelli portano l'annuncio di 29 tabelle su 47 e di 29 figure su 38, con la
didascalia legata in 16 casi su 34 e in 19 su 27; senza, zero. I verdetti dell'officina del Mac non cambiano nessuna etichetta in nessuno dei 31 documenti. **iPad e Mac** coincidono in tutto, tranne una
figura e una didascalia di tabella.

**L'app come lettore di scansioni.** Date come sole immagini, le stesse pagine peggiorano molto: 55,7 pagine buone coi documenti interi e il lettore di Apple; sulle pagine isolate 41,1 con Apple e 50 con
GLM-OCR. GLM batte Apple su ordine (97,9 contro 89,1), arredo (0,3 contro 46,7 per cento passato), righe delle tabelle e richiami; costa undici o dodici secondi a pagina contro mezzo. Ma il testo che GLM scrive
da solo, prima di passare dalla catena dell'app, dà 88 pagine buone: il resto lo perde la catena. Su undici documenti letti interi (45 pagine misurate) GLM dentro l'app ne ha buone 55,6 su cento, da solo 82,2, e la
lettura normale dal testo del PDF 62,2. Avere tutto il documento aiuta la catena (rispetto alle pagine isolate le frasi spezzate scendono da 61 a 24 ogni cento pagine, i titoli falsi nel testo da 137 a 54), ma le
pagine buone salgono di due punti soltanto. Le cause sono tre: frasi spezzate (9 pagine), note incollate dentro una frase (6) e testo tolto (6), compresa la prima pagina di v64, buttata intera perché presa per
colophon, con GLM e con Apple. **Con un PDF che ha già il suo testo la strada giusta resta il testo del PDF.**

### 4.3 Completezza: testo perso, doppio, aggiunto

| | tolto | assente | doppio | rimescolato | aggiunto | righe con accenti persi % |
|---|---|---|---|---|---|---|
| quanti | 241526 | 241526 | 298642 | 298642 | 298642 | 469 |
| ScaboPDF | 26,5 | 0,54 | 0,2 | 2,6 | 0,2 | 0,67 |
| docling | 1,6 | 32,1 | 0 | 0,42 | 0,2 | 0 |
| docling, lettore pdfium | 1,2 | 0,21 | 0 | 0 | 1,4 | 0 |
| PyMuPDF4LLM | 1,1 | 0,77 | 0 | 1,9 | 0,31 | 0 |
| GROBID | 0 | 30 | 0,1 | 0,69 | 0,76 | 0 |
| marker veloce | 0,31 | 1,1 | 0 | 1,4 | 4,1 | 0 |
| marker bilanciato | 0,14 | 0,71 | 0 | 0,12 | 0 | 0,43 |
| MinerU | 0,77 | 8,4 | 0,2 | 0 | 0,14 | 0 |
| Surya, llama.cpp | 0,05 | 2,1 | 0 | 0,12 | 0 | 0,64 |
| Surya, MLX | 0,05 | 0,63 | 0 | 0,12 | 0 | 0 |
| Granite 500M | 0,82 | 9,1 | 0,37 | 0,41 | 0,09 | 0,45 |
| Granite 2B | 0,59 | 6,8 | 4,4 | 0 | 0,38 | 0,65 |

Sono lettere e cifre ogni mille; «tolto» è il testo che il sistema ha visto e dichiarato arredo o chiuso in una figura, «assente» quello che non c'è da nessuna parte.

**ScaboPDF non perde quasi niente per strada (0,54 lettere su mille): il testo che manca lo toglie lui**, 26,5 su mille, credendolo una nota a margine (glossa), testo invisibile, la pagina coi dati dell'editore
(colophon) o una testatina. Per genere di testo arrivano 99,5 lettere su cento del corpo, 82,4 dei titoli, 83,9 della bibliografia, 95,4 delle note, 99,6 delle didascalie. Quasi tutta la perdita sta in due
famiglie: le riviste (88,3), per la seconda colonna di v64 presa per glossa e la prima pagina di v75 presa per colophon, e i materiali a fondo scuro (96,6), per i titoli chiari presi per testo invisibile. Fuori
di lì il testo è completo, fra 99,1 e 100. Indici stampati (40,4) e copertine (66) l'app non li legge tutti per scelta di progetto. Testo letto due volte o aggiunto: quasi nessuno, per ScaboPDF e per quasi tutti
gli altri.

**Le cifre da sole.** Dei 1.660 numeri di almeno due cifre stampati nel testo principale ScaboPDF ne legge 1.593, 96 su cento, e 61 dei 67 che mancano stanno nella colonna persa di v64; con le regole del § 9 ne manca uno. GROBID 97,4,
docling 97,9 (v75), MinerU 98,4, tutti gli altri fra 98,8 e 100, compresi Surya e Granite che li leggono dall'immagine. L'app che legge le pagine come immagini si ferma a 90 con Apple e a 94 con GLM-OCR. Per le cifre
delle tabelle vedi § 6.3.

**Su tutte le pagine, non solo sul campione.** Un secondo conto, senza riferimento: le 65.273 righe di prosa dei trenta documenti (almeno 45 lettere, almeno sei parole, prese dal testo del PDF) cercate una per una
in tutto quello che ogni sistema dà per il documento intero. Non dice se l'ordine è giusto; dice se il testo c'è.

| | righe lette su 100 | righe che mancano | pagine con meno di nove righe su dieci | dove |
|---|---|---|---|---|
| ScaboPDF | 99,58 | 273 | 23 | v64 102, v69 41, v74 21, v58 20 |
| ScaboPDF, con le regole del § 9 | 99,89 | 71 | 7 | v74 21, v78 17, v68 13 |
| docling | 99,15 | 558 | 20 | v75 527: scrive solo segni di sostituzione |
| docling, lettore pdfium | 99,97 | 20 | 5 | – |
| PyMuPDF4LLM | 99,96 | 24 | 1 | – |
| GROBID | 97,81 | 1.432 | 147 | v57 402, v74 151, v70 129, v58 123 |
| marker veloce | 99,94 | 41 | 3 | – |
| marker bilanciato | 99,92 | 51 | 3 | v75 20 |
| MinerU | 99,19 | 531 | 42 | v67 216, v61 89, v56 54, v62 53 |

Le righe che mancano a ScaboPDF le ha viste e tolte lui, 230 su diciannove pagine sole: la seconda colonna di v64, le pagine di v69, v75 e v58 prese per colophon. Una è nuova: in v68, a p. 5,
sommario iniziale e indice stanno sulla stessa pagina, e l'app prende tutto per indice (tredici righe). Le altre sono davvero pagine dell'editore. **MinerU invece salta capoversi interi**, almeno quattro righe per volta
su trentanove pagine, senza dirlo: nel primo campione non si vedeva. **Nei 52 volumi del banco** la stessa conta dà 99,87 righe su cento (485.440 righe, 16.858 pagine), e quello che manca, guardato, è fatto di pagine dell'editore, indici e
testatine; una perdita sola è vera, e non era scritta: in v21 i diciotto commenti a margine di Word (52 righe) l'app li prende per glosse e non li legge.

### 4.4 Ordine, frasi e capoversi

| | pagine in ordine perfetto % | blocchi nell'ordine giusto % | frasi spezzate, ogni 100 pagine | capoversi ricuciti fra le pagine % | frasi tagliate al cambio di pagina % | riquadri letti di seguito % | riquadri incollati al testo % |
|---|---|---|---|---|---|---|---|
| quanti | 146 | 916 | 177 | 42 | 40 | 12 | 12 |
| ScaboPDF | 95,6 | 97,7 | 8,5 | 81 | 17,5 | 100 | 8,3 |
| docling | 95,1 | 97,5 | 4,5 | 80 | 15,8 | 100 | 0 |
| docling, lettore pdfium | 95,2 | 98,2 | 2,3 | 81 | 15 | 100 | 0 |
| PyMuPDF4LLM | 95,1 | 97,8 | 2,8 | 0 | 100 | 100 | 0 |
| GROBID | 95,6 | 98,1 | 0 | 61 | 35,9 | 100 | 83,3 |
| marker veloce | 93,8 | 96,7 | 3,4 | 0 | 100 | 100 | 8,3 |
| marker bilanciato | 95,9 | 97,9 | 2,3 | 0 | 100 | 100 | 8,3 |
| MinerU | 98,6 | 99,1 | 0,56 | 73,8 | 25 | 100 | 0 |
| Surya, llama.cpp | 97,9 | 98,9 | 2,3 | 0 | 100 | 100 | 0 |
| Surya, MLX | 97,9 | 99 | 2,3 | 0 | 100 | 100 | 0 |
| Granite 500M | 97,3 | 98,7 | 4,5 | 0 | 100 | 100 | 0 |
| Granite 2B | 97,3 | 98,8 | 4 | 0 | 100 | 100 | 0 |

**A una colonna l'ordine è buono per tutti. A due colonne ScaboPDF è indietro.** Il campione ha undici pagine a due colonne:

| | pagine buone su 11 | in ordine perfetto | testo principale % |
|---|---|---|---|
| ScaboPDF | 2 | 7 su 10 | 81,4 |
| ScaboPDF, con le regole del § 9 | 3 | 8 su 11 | 100 |
| docling | 5 | 9 su 10 | 97,2 |
| docling, lettore pdfium | 7 | 10 su 11 | 99,7 |
| PyMuPDF4LLM | 5 | 9 su 11 | 99,8 |
| marker bilanciato | 7 | 11 su 11 | 100 |
| MinerU | 11 | 11 su 11 | 100 |
| Surya, MLX | 6 | 10 su 11 | 99,7 |

In v64, l'unico articolo tutto a due colonne, ScaboPDF non ne ha buona nessuna su cinque: a pp. 4, 6 e 13 prende la seconda colonna, o parte, per una nota a margine e la toglie; a p. 1 toglie così la nota al piede;
a p. 11 prende per titoli i nomi d'autore in blu. In v75 la prima pagina, con la colonna di servizio, sparisce intera. Va bene invece in v76, dove le colonne portano lingue diverse (due pagine buone su tre). Il campione di
controllo dice lo stesso su tre pagine sole: ScaboPDF una, docling due, MinerU tre.

**Chi ascolta un libro di seguito sente bene la differenza al cambio di pagina**: ScaboPDF e docling tagliano la frase una volta su sei, MinerU una su quattro, GROBID una su tre; marker, PyMuPDF4LLM, Surya e Granite
sempre. Surya e Granite hanno visto pagine sciolte e non potevano fare altro; marker e PyMuPDF4LLM hanno letto i documenti interi. Le frasi spezzate di ScaboPDF (15 in 177 pagine) stanno tutte in due famiglie, i
rapporti europei e le riviste.

### 4.5 Titoli e livelli

| | giusti % | spezzati in più titoli % | letti come testo % | mancanti % | falsi nel testo, ogni 100 pagine | falsi in tabelle e figure, ogni 100 pagine |
|---|---|---|---|---|---|---|
| quanti | 104 | 104 | 104 | 104 | 177 | 177 |
| ScaboPDF | 53,8 | 0 | 25 | 21,2 | 6,8 | 29,9 |
| docling | 83,7 | 0 | 5,8 | 10,6 | 2,8 | 14,7 |
| docling, lettore pdfium | 87,5 | 0 | 6,7 | 5,8 | 2,8 | 13,6 |
| PyMuPDF4LLM | 74 | 3,8 | 20,2 | 0,96 | 4,5 | 14,1 |
| GROBID | 30,8 | 0 | 47,1 | 20,2 | 12,4 | 6,8 |
| marker veloce | 71,2 | 10,6 | 12,5 | 5,8 | 16,4 | 18,1 |
| marker bilanciato | 73,1 | 9,6 | 11,5 | 5,8 | 7,3 | 11,9 |
| MinerU | 73,1 | 0 | 9,6 | 8,7 | 6,2 | 10,2 |
| Surya, llama.cpp | 91,3 | 1,9 | 4,8 | 1,9 | 0,56 | 5,1 |
| Surya, MLX | 93,3 | 1,9 | 2,9 | 1,9 | 0,56 | 5,1 |
| Granite 500M | 76,9 | 0 | 9,6 | 4,8 | 5,6 | 18,6 |
| Granite 2B | 89,4 | 1,9 | 3,8 | 1,9 | 6,8 | 14,1 |

**Perché ScaboPDF ne perde quasi metà.** Dei 104 titoli, 26 arrivano come testo (quasi tutti titoli numerati alla taglia del corpo, senza il punto dopo il numero) e 22 non arrivano affatto (titoli chiari su
fondo scuro, titoli presi per testatina).

**Il titolo del documento** si sente intero 5 volte su 26 e spezzato in due, tre o quattro titoli 14 volte; docling lo dà intero 19 volte, Surya 19 o 20. La prima causa è una soglia: l'app riunisce le righe di
un titolo solo se il passo da una riga alla seguente non supera 1,35 altezze di riga, e su queste copertine sta fra 1,38 e 1,55. Con la soglia a 1,6 i titoli interi sarebbero 10.

**Sui documenti interi** gli oracoli sono due: 705 segnalibri stampati davvero sulla loro pagina (12 documenti) e 189 voci di indici stampati (altri 10). Titoli giusti:

| | segnalibri, su 705 | media dei 12 documenti % | indici, su 189 | media dei 10 documenti % |
|---|---|---|---|---|
| ScaboPDF | 638 | 70,5 | 106 | 47,3 |
| docling | 686 | 92,4 | 173 | 79,7 |
| docling, lettore pdfium | 684 | 92 | 173 | 79,7 |
| PyMuPDF4LLM | 662 | 88,4 | 172 | 82,3 |
| GROBID | 350 | 60,5 | 102 | 46,1 |
| marker veloce | 654 | 90,1 | 174 | 82,5 |
| marker bilanciato | 668 | 91,8 | 175 | 82,8 |
| MinerU | 665 | 90,2 | 171 | 81,1 |

La media per documento è la lettura più onesta, perché v58 da solo porta 340 segnalibri, tutti giusti. ScaboPDF va bene dove i titoli hanno un carattere loro (v53, v56, v58, v61, v65, v70, v71, v74 e v79, quasi
tutti giusti) e male dove hanno lo stesso del testo (v80 nessuno su 30, v68 nessuno su 11, v77 dodici su 32) o sono chiari su scuro (v63 otto su 35).

**I livelli.** Su cento coppie di titoli di livello diverso ScaboPDF mette nel verso giusto 85, ma quasi nove coppie su dieci sono di v58; come media dei documenti sta a 62, alla pari con chi ordina i titoli per taglia
(PyMuPDF4LLM 63, docling con la sua opzione di gerarchia 62). docling com'è di suo, marker veloce e MinerU danno a tutti lo stesso livello, marker bilanciato ne azzecca tre su cento; GROBID sta a 80 sui pochi
titoli che trova.

### 4.6 Note e richiami

| | riconosciute % | lette come testo % | dentro una frase, ogni 100 pagine | richiami che portano alla nota % | di cui con un comando % | «note» che note non sono % |
|---|---|---|---|---|---|---|
| quanti | 118 | 118 | 177 | 105 | 105 | 631 |
| ScaboPDF | 66,1 | 28 | 3,4 | 70,1 | 56,7 | 72 |
| docling | 75,4 | 20,3 | 0 | 17,8 | 0 | 4,9 |
| docling, lettore pdfium | 82,2 | 15,3 | 0 | 20,2 | 0 | 4,6 |
| PyMuPDF4LLM | 66,1 | 30,5 | 0 | 13,7 | 0 | 1,2 |
| GROBID | 28,8 | 63,6 | 7,3 | 22,6 | 9,7 | 2,8 |
| marker veloce | 78,8 | 19,5 | 1,1 | 21,4 | 0 | 2,8 |
| marker bilanciato | 81,4 | 18,6 | 1,1 | 21,2 | 0 | 3,8 |
| MinerU | 83,1 | 14,4 | 0 | 22,5 | 0 | 5,4 |
| Surya, llama.cpp | 81,4 | 17,8 | 0 | 20,2 | 0 | 0 |
| Surya, MLX | 81,4 | 17,8 | 0 | 20,2 | 0 | 0,99 |
| Granite 500M | 74,6 | 23,7 | 0 | 19,4 | 0 | 1 |
| Granite 2B | 76,3 | 21,2 | 0 | 21,2 | 0 | 1,1 |

**Tre cose da sapere.** Il legame fra richiamo e nota è una differenza di disegno: gli altri strumenti danno le note come testo e basta, quindi il 70 contro 20 dice che cosa fa l'app, non che gli altri
sbagliano. Le note che l'app **non** riconosce sono quelle composte a nove decimi del corpo del testo: la soglia di oggi è 0,85. Le «note» che note non sono (299 dei 415 elementi che ScaboPDF chiama «nota» nelle 177
pagine) sono per quasi quattro quinti celle di tabella, numeri di assi e righe di fonte: 132 ogni cento pagine stanno dentro tabelle e grafici.

**Le note grandi quasi come il testo, sui documenti interi.** È il difetto di forma più serio. Una nota piccola, ma non abbastanza, diventa testo, e quando sta sotto l'ultima riga di un capoverso ci si incolla:

| | pagine toccate | lettere | incollate al testo prima | di queste a metà frase |
|---|---|---|---|---|
| v57 | 391 di 581 | 361.049 | 310 | 281 |
| v56 | 29 di 122 | 15.412 | 19 | 10 |
| v70 | 21 di 54 | 15.653 | 10 | 6 |
| v75 | 8 di 15 | 3.660 | 8 | 7 |
| v81 | 4 di 29 | 1.034 | 3 | 2 |
| v23, nel banco | 102 di 206 | 122.112 | 84 | 66 |
| v38, nel banco | 16 di 657 | 4.108 | 9 | 7 |

Del banco era noto lo stesso difetto nei codici (v04 e v05, in coda nel CARRYOVER); **v23 e v38 non erano scritti da nessuna parte**. In v23 il rapporto fra nota e corpo è 0,86: un centesimo sopra la soglia.

**Dove si sentono le note.** Per decisione di prodotto (LAYER2 § 7.3, 18 ottobre 2026) le note brevi si leggono subito dopo la frase del richiamo e quelle medie e lunghe alla fine del paragrafo numerato, senza
un tetto alla distanza. La decisione regge finché l'app sa dove finisce il paragrafo. Dove i titoli non sono riconosciuti la sezione non finisce mai:

| | note legate al richiamo | stessa pagina o la seguente % | da 2 a 9 pagine dopo | da 10 a 19 | 20 e più | la più lontana |
|---|---|---|---|---|---|---|
| ScaboPDF oggi, 31 documenti | 1.500 | 44,0 | 590 | 114 | 136 | 123 pagine |
| ScaboPDF oggi, 52 volumi | 13.210 | 57,8 | 4.901 | 606 | 67 | 29 pagine |

Nei documenti nuovi le peggiori sono v67 (29 note su 30 almeno dieci pagine dopo), v80 (100 su 128), v59 (36 su 72), v66 (25 su 46), v82, v73, v77 e v83: lì è colpa dei titoli non visti, e con i soli titoli numerati le
note lontane scendono da 250 a 18 (§ 9.1). **Nel banco è il contrario**: sono 673, quasi tutte in v19 (235), v13 (162), v20 (130) e v52 (52), in sezioni lunghe davvero, dove la distanza è la conseguenza della scelta di
non mettere un tetto; in 23 casi soltanto, tutti in v19, c'è in mezzo un titolo dichiarato dai segnalibri che l'app non ha visto. Il conto vale per le note legate al richiamo: quasi un segnale di nota su due nei documenti
nuovi, e uno su tre nel banco, non ha nessun legame, e la sua distanza non è misurata. Dal richiamo ci si arriva di solito con un comando: delle 23 note lontane del campione, tre sono senza. Gli altri strumenti le
tengono dove sono stampate, tranne GROBID, che le raccoglie in fondo.

### 4.7 Arredo, indici, bibliografia, riquadri

| | arredo passato nel testo % | arredo dentro un capoverso % | voci di bibliografia una a una % | voci d'indice una a una % |
|---|---|---|---|---|
| quanti | 300 | 300 | 184 | 210 |
| ScaboPDF | 2,3 | 0,67 | 2 | 32,2 |
| docling | 3,7 | 1 | 96,7 | 12,9 |
| docling, lettore pdfium | 4 | 0,67 | 96,7 | 13,4 |
| PyMuPDF4LLM | 5,3 | 0 | 93,5 | 13,3 |
| GROBID | 10 | 6,7 | 88,7 | 4,3 |
| marker veloce | 2,7 | 0,33 | 0 | 4,8 |
| marker bilanciato | 1,3 | 0,33 | 35,3 | 10,5 |
| MinerU | 0,33 | 0 | 100 | 97,6 |
| Surya, llama.cpp | 0,33 | 0 | 96,7 | 14,3 |
| Surya, MLX | 0,33 | 0 | 96,7 | 19 |
| Granite 500M | 5,7 | 0 | 100 | 19 |
| Granite 2B | 5,3 | 0 | 96,7 | 13,3 |

**L'arredo** ScaboPDF lo toglie bene: ne passano 7 righe su 300. Il suo errore è l'opposto, togliere testo vero (§ 4.3). **La bibliografia** si legge tutta tranne che in v64, dove la seconda colonna si perde (in tutto
84 lettere su cento); ma arriva come capoversi lunghi: solo due voci su cento stanno in un elemento loro, e chi cerca una voce deve ascoltarle in fila. Le **citazioni nel testo** nella forma «autore, anno» sono
1.672 nei quattordici documenti con una bibliografia riconosciuta (v74 a parte, dove un paese seguito da un anno sembra una citazione): una regola di laboratorio ne porta 895 ad almeno una voce e 784 a una sola, e nei cinque
documenti più favorevoli sono giuste 562 su 685. Oggi l'app non le tratta. **I riquadri** si leggono di seguito, uno su dodici incollato al testo intorno.

### 4.8 Famiglia per famiglia

| | testo principale % | ordine perfetto % | titoli giusti % | note riconosciute % | richiami che portano alla nota % | «note» che note non sono % | tabelle annunciate % | figure annunciate % | pagine buone % |
|---|---|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 99,5 | 100 | 60 | 100 | 80 | 88,3 | 87,5 | 87,5 | 94,1 |
| Rapporti europei e internazionali | 99,9 | 86,7 | 88,9 | 75 | 77,8 | 82,4 | 44,4 | 85,7 | 63,2 |
| Autorità nazionale dei mercati | 99,9 | 93,3 | 83,3 | 84,6 | 66,7 | 79,7 | 57,1 | 57,1 | 86,2 |
| Preprint con copertina di serie | 100 | 100 | 14,3 | 100 | 91,2 | 53,3 | 57,1 | 100 | 95,7 |
| Working paper sciolti | 99,9 | 100 | 16,7 | 15,4 | 25 | 92,7 | 75 | 66,7 | 89,5 |
| Riviste impaginate | 88,3 | 87,5 | 50 | 9,5 | 21,4 | 81,8 | – | 100 | 43,8 |
| Volumi e rapporti di studio | 99,1 | 100 | 36,4 | 54,5 | 54,5 | 40 | 50 | 66,7 | 82,4 |
| Materiali a fondo scuro | 96,6 | 100 | 43,3 | – | – | 93,2 | 62,5 | – | 53,3 |
| Controllo, già nel banco | 99,9 | 100 | – | 100 | 100 | 0 | – | – | 100 |

Questa è ScaboPDF. Una famiglia per volta, con chi legge meglio:

- **Quaderni di banca centrale** (v53, v54, v68): 94,1 pagine buone, come docling e marker; MinerU 100. Note e richiami buoni, tabelle quasi tutte annunciate. Mancano i titoli di v68 e la copertina di v53; due dei
  tre sono letti con la voce italiana (§ 5).
- **Rapporti europei e internazionali** (v55, v71, v74): 63,2 contro il 94,7 di MinerU. Le frasi d'attacco in grassetto a colori diventano titoli e si tagliano a fine riga (v55, nessuna pagina buona su cinque); delle tabelle ne
  annuncia quattro su nove, perché in v74 una guardia ne scarta 129. I titoli veri invece ci sono quasi tutti.
- **Autorità nazionale dei mercati** (v60, v70, v76, v78, v82): 86,2, meglio di docling (79,3); marker bilanciato 100. Deboli le tabelle e i grafici (57,1), il sommario illustrato di v78, la seconda pagina di v76, dove
  titolo e colophon italiano stanno affiancati.
- **Preprint con copertina di serie** (v59, v61, v66, v72, v80, v83): 95,7, alla pari dei migliori, col testo intero e i richiami legati nove volte su dieci. Ma dei sette titoli se ne riconosce uno, e per questo le note
  si sentono lontano.
- **Working paper sciolti** (v62, v67, v81): 89,5, meglio di docling (78,9) e di MinerU (68,4, che perde capoversi interi). Titoli e note quasi tutti non riconosciuti.
- **Riviste impaginate** (v57, v64, v75): 43,8, il punto più debole; MinerU 93,8. Due colonne scambiate per glosse, nomi d'autore in blu presi per titoli, note grandi quasi come il testo, una prima pagina tolta.
- **Volumi e rapporti di studio** (v56, v73, v77): 82,4; docling, MinerU e Surya 100. Testo barrato, testatine che si portano via titoli veri, grafici che sono solo immagini.
- **Materiali a fondo scuro** (v58, v63, v69, v79): 53,3, Surya 100. Titoli chiari scartati come testo invisibile e, in v69, pagine intere prese per colophon. v58, dove si accende la foglia del chiaro su scuro, ha
  buone tutte e sei le pagine del campione.
- **Controllo** (v65, già curato nel banco): 100, ma sono tre pagine di un documento solo. È un indizio, non una prova, che dove l'albero ha la foglia giusta ScaboPDF legge come i migliori.

**Per lingua**: 81,8 pagine buone su cento in inglese e 72,9 in italiano. La differenza viene dai materiali a fondo scuro, tutti italiani, che fanno sette delle sedici pagine italiane non buone: senza di loro
l'italiano sta a 79,5. **Per genere di pagina** (quello con cui era stata scelta): aperture 54,5, note 78,1, bibliografia 81,8, tabelle 83,3, figure 86,4, corpo 87,9.

### 4.9 Quanto è solida la graduatoria

Il confronto regge al cambio delle soglie: col testo al 95 o al 99,5 per cento l'ordine dei sistemi resta quasi uguale. Regge meno al cambio dei documenti. Ricampionando i 31 documenti, le pagine buone di ScaboPDF
stanno fra 67 e 88, e il vantaggio degli altri è **certo** solo per docling col lettore pdfium (da 3 a 20 punti), marker bilanciato (da 3 a 22), Surya (da 6 a 24) e Granite 2B (da 1 a 20). Per docling, PyMuPDF4LLM,
marker veloce e MinerU è probabile, non certo. Contando il cambio di pagina nessuno è certamente sopra ScaboPDF. Coi titoli e le note giusti, invece, il vantaggio è certo per tutti tranne GROBID, da 20 a 56
punti: **il punto debole di ScaboPDF sono i ruoli**.

**Il campione di controllo** (sessanta pagine mai viste, 58 con testo, § 2) lascia ScaboPDF dov'era, fra docling e GROBID. Fra gli altri l'ordine cambia, e non stupisce: qui una pagina vale quasi due punti.

| | pagine buone, primo campione | controllo | con titoli e note giusti, primo campione | controllo |
|---|---|---|---|---|
| ScaboPDF | 78,5 | 75,9 | 39,2 | 25,9 |
| docling | 83,5 | 84,5 | 72,8 | 62,1 |
| docling, lettore pdfium | 89,2 | 94,8 | 79,7 | 75,9 |
| PyMuPDF4LLM | 86,7 | 91,4 | 70,3 | 69 |
| GROBID | 67,7 | 69 | 43,7 | 39,7 |
| marker veloce | 87,3 | 87,9 | 72,8 | 67,2 |
| marker bilanciato | 90,5 | 91,4 | 76,6 | 70,7 |
| MinerU | 91,1 | 89,7 | 78,5 | 72,4 |
| app + Apple, documenti interi | 55,7 | 56,9 | 29,1 | 27,6 |
| testo del file, com'è | 59,5 | 48,3 | 27,2 | 10,3 |

Surya, Granite e GLM-OCR hanno letto solo le pagine del primo campione. Con la regola di base, qui il vantaggio su ScaboPDF risulta certo per docling col lettore pdfium, PyMuPDF4LLM e i due marker. MinerU scende un poco
perché su tre di queste pagine salta dei capoversi (v61 pp. 43 e 46, v67 p. 55).

### 4.10 Dove e come sbaglia ciascuno

Descrizioni, mai testo. Delle 158 pagine, 58 sono buone per tutti e dodici i lettori e una non lo è per nessuno: la copertina di v55, che ammette più d'un ordine. Le pagine cattive per ScaboPDF e buone per i
quattro migliori insieme (docling col lettore pdfium, marker bilanciato, MinerU, Surya) sono 19; quelle buone per ScaboPDF e cattive per almeno due di loro, 4.

**Testo tolto (ScaboPDF).** Titoli chiari su fondo scuro presi per testo invisibile: v56 p. 1 (il titolo e venti righe di copertina), v63 pp. 1, 10 e 21, v69 pp. 1, 6 e 10, v79 p. 1, la copertina di v53; in tutto 644
righe in 13 documenti, 228 in v58. Seconda colonna presa per glossa a margine: v64 pp. 4, 6 e 13 (nella peggiore resta il 44 per cento del testo). Pagine intere prese per colophon: v75 p. 1, che è l'apertura di
un articolo, v58 p. 37, v69 pp. 5, 7, 8 e 11. Una pagina con sommario iniziale e indice insieme, presa tutta per indice: v68 p. 5. Titoli di sezione presi per testatina perché tornano uguali in più contributi: v73
pp. 22, 29, 36 e 80. Etichette «Tabella N» tolte come arredo: v62 p. 41, v76 p. 48.

**Testo tolto (gli altri).** docling col suo lettore ordinario non legge v75: scrive solo segni di sostituzione. Chi chiude un grafico in una figura butta le parole stampate lì accanto: docling (v72 p. 10, v82 p. 40, v68
p. 16), Surya e Granite (v72 p. 10), marker e MinerU (v62 p. 50). MinerU salta capoversi interi su trentanove pagine (§ 4.3): per esempio tutta la prosa di v62 p. 7, ventidue righe su ventotto di v61 p. 46, ventisei su trentaquattro di v56 p. 68.
GROBID non legge nove pagine di apertura e perde note (v57 p. 562). PyMuPDF4LLM non legge le copertine ruotate (v60, v82). Granite 2B perde il testo che spiega le tabelle (v53 p. 39, v61 pp. 77 e 83).

**Testo ripetuto o inventato.** Quasi nessuno. Granite 2B ripete righe su due pagine di tabelle (v58 p. 398, v74 p. 133; in tutto 4,4 lettere su mille); MinerU una volta (v83 p. 26); marker veloce aggiunge qualche riga
non stampata. Una parte di ciò che Surya e MinerU scrivono in più è stampata davvero, ma come immagine: non è inventata.

**Frasi spezzate.** ScaboPDF: una frase in grassetto a colori all'inizio del capoverso diventa titolo e finisce dove finisce la riga (v55 pp. 19, 20, 42 e 51); i nomi degli autori citati, stampati in blu, diventano
titoli e spezzano quattro frasi (v64 p. 11); gli indirizzi colorati di una bibliografia, lo stesso (v74 p. 151). Surya, marker, Granite e PyMuPDF4LLM: la frase che passa da una colonna all'altra (v64). docling: tre
capoversi di v67 interrotti a metà frase, di cui uno finisce in una nota che nota non è.

**Ordine.** Una pagina di bibliografia col numero a margine (v74 p. 151) mette in crisi tutti tranne MinerU e GROBID. ScaboPDF: la seconda pagina di v76, il sommario con fotografia e due pannelli di v78 p. 48.
PyMuPDF4LLM: le formule di v68 p. 15 e la prima pagina di v64. marker: un elenco numerato di v73 p. 60 e uno di v77 p. 7.

**Titoli falsi.** ScaboPDF: le parti a colori del testo di legge di v56 (675 righe), le righe di testa delle tabelle di v58 (532), le parole dentro i grafici. marker veloce ne fa 16 ogni cento pagine nel testo.

**Nota dentro la frase.** ScaboPDF: v56 p. 27, v57 pp. 139 e 562, v75 p. 12, v81 p. 22, v83 p. 4. Si sente la frase, poi la nota, poi il resto della frase, senza nessun avviso. GROBID lo fa il doppio delle volte; marker
in v61 p. 8 e v65 p. 52.

**Note false.** ScaboPDF: undici «note» di sole cifre lette da un asse (v55 p. 20); le righe di fonte sotto le tabelle; le celle che cominciano con un numero. Nei 31 documenti interi 473 elementi di sole cifre suonano come
note.

**Arredo che si sente.** ScaboPDF: i numeri di 17 pagine di v57, una riga di v76 p. 59. GROBID ne lascia passare una su dieci.

**Tabelle lette come un capoverso.** Dei 79 elementi oltre i 1.500 caratteri della lettura dell'iPad, 54 sono dentro una tabella; il più lungo ha 6.884 caratteri (v74).

**Testo barrato.** In v56, un testo di legge con le modifiche in vista, l'app legge le parole barrate come tutte le altre: vedi § 6.5.

**Cifre.** Surya col motore llama.cpp scambia la virgola decimale italiana con un punto (v70 p. 13, tutti e 73 i numeri); con MLX no. Chi prende le parole dal PDF non sbaglia cifre.

**Nel campione di controllo** ScaboPDF ha quattordici pagine non buone su 58, quasi tutte per cause già dette (titoli chiari in v63 e v69, seconda colonna in v64, note dentro una frase in v75, didascalie prese per testatina
in v71 e v76, attacchi in grassetto in v55). Due sono nuove: le lettere di un elenco staccate dal loro testo (v60 p. 29) e la riga di servizio dell'archivio incollata dentro un capoverso che continua alla pagina dopo
(v72 p. 5).

### 4.11 Che cosa arriva a VoiceOver

Nei 31 documenti, in Lettura continua, con le note segnalate dal suono e non dalla parola «Nota.», com'è di norma, sull'iPad arrivano 29.707 elementi: 3.691 titoli, 2.722 segnali di nota (473 su elementi di sole cifre), 840 annunci di risorse (562 di
tabella), 1.081 comandi «Vai alla nota» e 2.186 «Vai al testo del richiamo». Senza modelli gli elementi sono 28.867 e gli annunci zero; il resto è uguale. La stessa lettura con l'app costretta a leggere le
immagini ha 48.260 elementi, 10.619 titoli e 138 comandi «Vai alla nota». Gli elementi lunghi più di 1.500 caratteri sono 79, più di 3.000 diciannove, il più lungo 7.299; quelli di tre lettere o meno 536.

La didascalia di una risorsa si sente **due volte per scelta** (LAYER2 § 7.9): nell'annuncio e nel flusso. Succede in 181 annunci su 224 che ne hanno una, quasi sempre una subito dopo l'altra. Contandola come
testo doppio le pagine buone scenderebbero da 78,5 a 68,4.

Le prove con VoiceOver acceso davvero, sull'iPad simulato e sul Mac, stanno nel § 5.

## 5. La lingua: che voce legge l'inglese

La domanda del maintainer era una sola: ScaboPDF dice a VoiceOver che un testo è in inglese, così che lo legga con la voce inglese, e che cosa succede davvero? La risposta è diversa nei due mondi.

**Sull'iPad sì, ma per tutto il documento insieme, e su quattro documenti inglesi di diciotto sbaglia.** L'app sceglie una lingua sola per documento (`DocumentLanguage.code(for:)`) e la dichiara su ogni
elemento della vista di lettura. Sui 31 documenti:

| | documenti | dichiarati giusti | dichiarati italiani per errore |
|---|---|---|---|
| in inglese | 18 | 14 | **4: v53, v61, v62, v68** |
| in italiano | 12 | 12 | – |
| bilingue (v76) | 1 | – | dichiarato italiano; quasi un terzo del testo è inglese |

È stato provato con VoiceOver acceso nel simulatore, ascoltando quale voce prende: la voce segue la dichiarazione dell'app e nient'altro. v53, inglese ma dichiarato italiano, viene letto tutto con la
voce italiana; in v76 i capoversi inglesi vengono letti con la voce italiana; quando il passaggio è dichiarato giusto, la voce cambia al punto giusto ogni volta. Nelle impostazioni di VoiceOver di iOS 27
c'è una voce che riconosce le lingue da sé: come sia messa nel simulatore non è noto, e sull'iPad vero del maintainer è **non verificato** (basta ascoltare per un minuto uno dei quattro documenti).

**Perché sbaglia.** L'app dà al riconoscitore di lingua del sistema un campione di sessantamila caratteri preso lungo tutto il documento, ma il riconoscitore, davanti a una stringa lunga, risponde
guardando solo i **primi 100 caratteri**: misurato uguale su iOS 26.5, iOS 27.0 e macOS 27 (bastano 40 caratteri italiani in testa a un testo inglese lunghissimo perché dica «italiano, 0,992»). Decide
quindi la prima riga stampata. In v53 e v68 è una riga di copertina in italiano, e il riconoscitore dice italiano (0,99 e 0,84); in v61 e v62 sono nomi, dice inglese ma con poca sicurezza (0,66 e 0,61),
resta sotto la soglia di 0,9 e l'app torna all'italiano. Anche la taratura di ottobre sui 52 volumi, scritta nel codice, poggia sullo stesso equivoco: il risultato era giusto, il campione largo no.

**La regola che le riconosce tutte.** Dividere il testo in pezzi di almeno 120 caratteri, chiedere la lingua di ciascuno e contare i voti a lettere. Nei documenti inglesi l'inglese prende fra l'82 e il 98 per
cento di tutte le lettere, negli italiani l'italiano fra il 78 e il 98, in v76 si vede che sono due lingue (53 e 31). I 31 documenti nuovi escono tutti giusti e i 52 del banco restano tutti italiani,
come oggi (il più basso è v28, 61 per cento). È una regola di poche righe, senza modelli.

**Sul Mac l'app non dichiara niente, e VoiceOver si arrangia da sé.** Riconosce la lingua elemento per elemento e di solito prende la voce giusta: è quello che la guida di Apple descrive (**fonte**: guida di
VoiceOver per Mac, letta il 26 dicembre 2026). I capoversi vanno bene; le righe corte possono finire alla voce sbagliata (una riga di soli nomi è andata alla voce olandese).

**Gli altri strumenti la lingua non la dicono.** Solo GROBID la dichiara, per il documento intero: giusta in trenta documenti su trenta, e v76, che è
bilingue, lo dà inglese. Nelle uscite salvate nessuno segna i brani in un'altra lingua dentro un documento.

**I passaggi in un'altra lingua dentro un documento** oggi non sono dichiarati da nessuna parte: è una scelta scritta di prodotto, da decidere all'ascolto. Quanto pesano qui: inglese dentro documenti
dichiarati italiani per il 31,3 per cento delle lettere in v76, 5,0 in v60, 3,5 in v58, 2,6 in v65, 2,4 in v78; italiano dentro v62 per il 5,5. Sull'iPad, se l'app li dichiara, la voce cambia al punto
giusto. Ma la regola va scelta bene:

- **Guardare l'elemento intero non basta.** Nei 52 volumi cambierebbero voce 2.051 elementi; fuori da v28 e v29, che hanno interi articoli in spagnolo e in inglese, sono 590, e 305 sono note: spesso frasi italiane
  con dentro il titolo di un'opera straniera.
- **La regola prudente** taglia il capoverso in pezzi di circa 120 caratteri. Cambia voce solo se nessun pezzo è nella lingua del documento e almeno tre su quattro sono in una lingua sola fra inglese,
  francese, tedesco e spagnolo; vale per i capoversi del testo, non per le note. In v76 prende 116 dei 128 capoversi inglesi. Nel banco ne cambia 1.136, di cui 1.045 in v28 e v29. Gli altri 91, in sei volumi, li ho
  guardati uno per uno: sono tutti in un'altra lingua davvero. Una sessantina sono citazioni lunghe, una trentina voci di bibliografia; sette cominciano con qualche parola italiana.

A ottobre si era scelto di non farlo perché il riconoscitore poteva dare per stranieri anche brani italiani o latini: con questa regola, nei 91 casi guardati, non succede mai.

**Deciso dal maintainer il 27 dicembre 2026** (LAYER2 § 12.16, decisione 55): sull'iPad la voce cambia lingua per un capoverso intero in un'altra lingua, non per le singole parole né per le note. Attuata il 28 dicembre, col giro 1 del § 12 (`3e17ce03`).

## 6. Tabelle, grafici e testo barrato

### 6.1 Che cosa succede oggi

Oggi l'app annuncia una tabella o una figura («Risorsa visiva»), offre di saltarla e di estrarla come immagine, e lascia il testo che contiene nel flusso: è la decisione di prodotto in vigore
(`LAYER2_PRODUCT_DECISIONS.md` § 7.9), e i numeri vanno letti con quella in mente.

**Tabelle**

| | riconosciute % | didascalia legata % | con le celle % | righe giuste, su 45 | colonne giuste, su 45 | scritte lette come testo % | mescolate al testo % |
|---|---|---|---|---|---|---|---|
| quanti | 47 | 34 | 47 | 45 | 45 | 3561 | 45 |
| ScaboPDF | 61,7 | 47,1 | 0 | – | – | 98,9 | 4,4 |
| docling | 95,7 | 79,4 | 91,5 | 35 | 42 | 4,7 | 0 |
| PyMuPDF4LLM | 93,6 | 85,3 | 89,4 | 21 | 36 | 3,9 | 0 |
| GROBID | 25,5 | 32,4 | 14,9 | 6 | 5 | 85,4 | 42,2 |
| marker veloce | 100 | 88,2 | 100 | 29 | 39 | 0,31 | 0 |
| marker bilanciato | 97,9 | 85,3 | 97,9 | 30 | 40 | 2 | 0 |
| MinerU | 97,9 | 91,2 | 97,9 | 34 | 41 | 2 | 0 |
| Surya, MLX | 97,9 | 88,2 | 97,9 | 42 | 41 | 2 | 0 |
| Granite 2B | 97,9 | 88,2 | 97,9 | 38 | 44 | 2 | 0 |

**Grafici e figure**

| | riconosciute % | didascalia che arriva % | didascalia legata % | scritte lette come testo % | mescolate al testo % | riconoscimenti senza riscontro, ogni 100 pagine |
|---|---|---|---|---|---|---|
| quanti | 38 | 27 | 27 | 470 | 16 | 177 |
| ScaboPDF | 76,3 | 96,3 | 70,4 | 94,7 | 12,5 | 1,1 |
| docling | 100 | 85,2 | 85,2 | 1,5 | 6,2 | 40,7 |
| PyMuPDF4LLM | 97,4 | 85,2 | 66,7 | 0,64 | 0 | 44,1 |
| GROBID | 63,2 | 92,6 | 44,4 | 74,3 | 43,8 | 11,9 |
| marker veloce | 57,9 | 92,6 | 63 | 4,9 | 12,5 | 8,5 |
| marker bilanciato | 94,7 | 96,3 | 92,6 | 3,8 | 12,5 | 8,5 |
| MinerU | 100 | 96,3 | 92,6 | 4,5 | 6,2 | 13,6 |
| Surya, MLX | 100 | 92,6 | 88,9 | 0,43 | 0 | 11,3 |
| Granite 2B | 97,4 | 88,9 | 85,2 | 2,6 | 0 | 31,1 |

Sull'iPad le figure annunciate sono una in meno (28 su 38) e così le didascalie di tabella legate (15 su 34); il resto è uguale al Mac. Senza modelli l'app non annuncia niente, e tutto il resto della lettura
resta identico. I riconoscimenti senza riscontro degli altri strumenti sono quasi tutti loghi e fregi; ScaboPDF non ne fa quasi mai.

**Perché ne perde diciotto.** Sette le scarta una guardia (`noteMarkers`: «se dentro c'è un marcatore di nota, non è una tabella»), sei un'altra (`certainBlock`: «se metà delle lettere hanno un ruolo
sicuro, non è una tabella»), e in cinque il modello non vede una regione. Le due guardie sono nate per i manuali, dove proteggevano da falsi annunci; qui buttano via tabelle vere, perché le tabelle di
finanza hanno quasi sempre i richiami delle loro note in apice e le colonne numerate «(1)», «(2)». Sui documenti interi scartano 165 tabelle e 4 figure la prima, 55 tabelle e 33 figure la seconda. Un
revisore le ha guardate tutte: sono tabelle vere 160 su 165 e 51 su 55, e i grafici sono veri 37 su 37 (129 delle 165 vengono però dal solo v74). **Nel banco la stessa guardia scarta 13 tabelle, vere
tutte e 13, dei due codici v04 e v05.** Il ragionamento è circolare: le celle passano per note e titoli, e la guardia si fida di quei ruoli.

**Che cosa si sente.** Le scritte di una tabella arrivano come una fila di elementi brevi, molti annunciati come «Nota.» perché sono più piccoli del testo: 132 note false ogni 100 pagine stanno in tabelle,
grafici e didascalie. Quando invece le parole della tabella sono grandi come il testo, succede il contrario: **la tabella intera diventa un capoverso solo**, tutte le celle di fila senza una pausa. Dei 79
elementi più lunghi di 1.500 caratteri che l'app dà a VoiceOver nei 31 documenti, 54 sono tabelle così; dei 19 oltre i 3.000, 17 (16 in v74), fino a 6.884 caratteri, cioè parecchi minuti di voce senza un
punto dove fermarsi. In compenso le tabelle si mescolano poco al testo intorno (due su 45), e l'ordine delle celle, riga per riga, è giusto in 92 casi su 100.

### 6.2 Le tabelle cella per cella: il sistema sa già farlo

È la scoperta più utile del giro per le tabelle. La richiesta di lettura dei documenti di Apple (`RecognizeDocumentsRequest`), che l'app del Mac usa già per le scansioni buttando via le celle, sta su ogni
iPhone, iPad e Mac con la versione minima richiesta dall'app (la 26), non scarica niente e gira sull'apparecchio. Data la sola immagine della pagina, sulle 47 tabelle del campione (45 con righe e colonne
contate a occhio) sta alla pari coi migliori modelli di laboratorio:

| | tabelle trovate su 47 | righe giuste su 45 | colonne giuste su 45 | righe e colonne giuste insieme |
|---|---|---|---|---|
| **Apple, ritaglio della tabella, Mac** | 45 | 40 | 42 | **39** |
| **Apple, pagina intera, Mac** | 44 | 39 | 41 | **37** |
| Apple, pagina intera, simulatore iPad iOS 27.0 | 41 | 39 | 39 | 37 |
| Apple, pagina intera, simulatore iPad iOS 26.5 | 42 | 37 | 39 | 36 |
| Surya, MLX | 46 | 42 | 41 | 38 |
| **GLM-OCR, ritaglio della tabella**, il modello che l'app del Mac ha già | 47 | 41 | 41 | 38 |
| Surya, llama.cpp | 46 | 40 | 40 | 36 |
| Granite Docling 2B | 46 | 38 | 44 | 37 |
| Granite Docling 500M | 45 | 39 | 37 | 31 |
| docling | 45 | 35 | 42 | 34 |
| MinerU | 46 | 34 | 41 | 32 |
| marker bilanciato | 46 | 30 | 40 | 27 |
| marker veloce | 47 | 29 | 39 | 26 |
| PyMuPDF4LLM | 44 | 21 | 36 | 20 |
| GROBID | 12 | 6 | 5 | 4 |

**Nessuno va oltre 39 griglie giuste su 45.** Vuol dire che in sei tabelle su 45 col ritaglio, e in otto con la pagina intera, qualche valore può finire sotto il nome della colonna accanto, e chi ascolta non se ne
accorge. E il nome della colonna spesso non è uno solo: guardate a occhio, in venti tabelle su 47 l'intestazione sta su due o più righe (un nome per il gruppo, e sotto uno per ogni colonna), e in due non c'è, perché la
tabella continua dalla pagina prima. Quanto bene l'app saprebbe riconoscere le intestazioni non è misurato.

Tre cose la rendono adatta alla catena:

- **Non inventa**. Su tutte le 177 pagine vede 46 tabelle: 44 vere e due dentro un indice stampato. Nessun grafico e nessuna bibliografia presi per tabella.
- **Le parole restano quelle del PDF.** Da Apple si prende solo la griglia; il testo di ogni cella viene dal PDF. 5.544 parole su 5.621 cadono in una cella e una sola, nessuna in due: nessuna cifra letta
  dall'immagine, nessun errore di riconoscimento. È una condizione, non un dettaglio: il testo che Apple legge da sé in una cella coincide con quello del PDF solo nel 74 per cento dei casi (91 dal ritaglio).
- **Si completa con Heron.** Heron vede 42 delle 47 tabelle, Apple 44, insieme 46. Il modo leggero è darle solo il ritaglio delle regioni che l'app vede già, senza guardare ogni pagina: provato così, le
  tabelle trovate sono 41 e le griglie tutte giuste 36 su 45, una meno che con la pagina intera. Sul banco Apple rivede 88 delle 99 regioni di tabella che l'app conosce, comprese tutte e 13 quelle che la guardia scarta.

Costa 0,22 secondi a pagina sul Mac (la prima chiamata quasi un minuto, il sistema prepara il modello); 1,9 e 2,8 secondi nei due simulatori, che non hanno il motore neurale. **Su un iPad vero non è
misurato.**

Sulla presentazione la decisione resta del maintainer: la griglia si può leggere riga per riga con le intestazioni, o offrire come tabella navigabile. La domanda sta nel CARRYOVER, sezione 3.

### 6.3 Tabelle che esistono solo come immagine

Alcuni PDF con tutto il testo a posto hanno tabelle incollate come immagine: l'app le annuncia, ma dentro non resta niente da ascoltare. Sono 13 su 791 nei documenti nuovi (11 in v73) e 37 su 96 nel banco,
tutte in due volumi (v05, pagine 2179-2185, e v28, pagine 327-332). Il conto prende le regioni grandi almeno un ventesimo della pagina e nel banco dipende molto da quella soglia.

Lì il testo può venire solo dall'immagine, e allora conta quante cifre sono giuste. L'ho misurato sulle tabelle che nel PDF hanno il testo (37 o 38 del campione, circa duemila numeri):

| Lettura dall'immagine | numeri del PDF ritrovati, su 100 | numeri scritti che nel PDF non ci sono, su 100 | tabelle senza un errore |
|---|---|---|---|
| Surya, MLX | 99,8 | 0,1 | 34 su 37 |
| Granite Docling 2B | 99,8 | 0,1 | 35 su 37 |
| MinerU | 99,2 | 0,1 | 32 su 37 |
| **GLM-OCR, ritaglio** (Mac) | 98,2 | 0,8 | 26 su 38 |
| Surya, llama.cpp | 96,1 | 3,6 | 32 su 37 |
| **Apple, ritaglio** (Mac e iPad) | 93,7 | 1,1 | 19 su 38 |

Dalla pagina intera, invece che dal ritaglio, Apple scende a tre numeri giusti su quattro. Anche col lettore migliore una tabella ogni tanto ha una cifra sbagliata, e chi ascolta non può accorgersene:
un testo così va sempre dichiarato «letto dall'immagine». Una tabella resta fuori dal conto e spiega perché, quando il testo c'è, le parole vanno prese dal PDF: in v62 il bordo del foglio taglia
l'ultima colonna, chi guarda legge «34», e nel testo del PDF c'è «34.38».

### 6.4 I grafici

I grafici sono immagini o disegni: il testo del PDF ne dà le scritte (assi, legende, a volte i valori), non il senso.

**Che cosa c'è già nel PDF.** Sedici dei 32 grafici del campione hanno i valori stampati, 187 in tutto, e **117 sono già testo**: in otto grafici ci sono tutti. Oggi arrivano come numeri sciolti,
spesso annunciati come note; una regola che li tenga insieme alla loro didascalia li renderebbe utili senza nessun modello. Degli altri sedici, senza valori, si sentono solo le scritte.

**Che cosa sa fare un modello.** Due prove sui 34 ritagli (32 grafici e due schemi), tutto sul Mac: Granite Vision 4.1 4B, il modello più adatto che la ricerca d'inizio giro abbia trovato, e il modello
di sistema di Apple, che su questo Mac c'è già e accetta immagini.

| | Granite Vision 4B | modello di sistema di Apple | un numero fisso per serie |
|---|---|---|---|
| valori stampati riportati giusti, su 187 | 174 | 130 | |
| grafici con tutti i valori stampati giusti, su 16 | 14 | 7 | |
| valori da stimare sull'asse, giusti entro il 5 per cento della scala, su 203 | 165 | 76 | 97 |
| gli stessi, giusti anche entro un quinto del valore | 162 | 57 | 82 |
| descrizioni a parole giuste o quasi, su 18 | 5 | 3 | |
| con almeno un'affermazione falsa | 10 | 13 | |
| col senso rovesciato | 3 | 2 | |
| secondi per grafico, tabella dei valori | 10 | 3 | |
| memoria | 12,6 GB | del sistema, non misurata | |

- **Le barre si leggono, le serie lunghe si inventano.** Granite è affidabile sulle barre e sulle spezzate di pochi punti. Una serie di decine di punti, o una nuvola, la scrive come progressione regolare:
  numeri credibili e falsi. Un controllo semplice ne riconosce quasi tutte: in una colonna di almeno otto valori, lo stesso passo si ripete sei volte su dieci. Scatta su 9 dei 17 grafici con serie così,
  tutti e nove inventati; ne sfuggono due, una nuvola di punti (v54 p. 19) e un grafico coi valori dieci volte troppo grandi (v53 p. 41).
- **Il modello di sistema non basta.** Sui valori da stimare fa peggio di chi rispondesse sempre lo stesso numero.
- **Le descrizioni a parole non si possono dare a chi non può controllarle.** Sono scorrevoli e sicure anche quando sono false: chi ha una cosa scambiato con chi non l'ha, la linea più bassa detta la più
  alta, un grafico di quantili scambiato per uno di disuguaglianza. Il modello di sistema risponde in italiano ma traduce male la finanza: la percentuale di voti in assemblea diventa una
  «partecipazione elettorale», una società uscita dal listino è «venduta», il differenziale di rendimento è una «diffusione». Granite, alla richiesta in italiano, risponde quasi sempre in inglese.

Il giudizio sulle descrizioni è di un lettore solo. I valori da stimare li ho letti io a occhio sull'asse, per cinque grafici prima di aprire le risposte e per tre dopo averne visto l'inizio.

*Dedotto*: la via che regge è a tre gradini. Prima i valori già stampati, dal PDF, legati al grafico; poi, sul Mac, la **tabella dei valori** letta da un modello, solo per le barre, col controllo delle
serie inventate e dichiarata come stima; mai una descrizione libera.

### 6.5 Il testo barrato

v56 è un testo di legge con le modifiche in vista: le parole tolte sono stampate con una riga sopra. Sono 25.341 lettere, il 7,8 per cento del documento, su 51 pagine. **ScaboPDF le legge come tutte le
altre**, come testo o come titolo (98,9 su cento), e niente avverte che non sono più legge: chi ascolta sente due versioni della stessa norma una dietro l'altra, senza sapere quale vale. È l'unico difetto trovato
che fa passare per valido quello che non lo è più. Le segnano marker bilanciato e Surya; docling, MinerU, PyMuPDF4LLM, marker veloce, GROBID e Granite no, o quasi. Negli altri documenti il barrato non c'è, e nei 52
volumi il segnale scatta solo su una riga di servizio di v28 e v29 (campione di circa sessanta pagine per volume).

**Quanto è fitto.** I tratti barrati di fila sono 772, di solito tre o quattro parole: un avviso prima e uno dopo ciascuno farebbero una trentina di avvisi a pagina. Le parole aggiunte hanno un segno loro, rosso e
grassetto (69.000 lettere, un quinto del documento), e l'app non dice nemmeno quello; anzi ne prende una parte per titoli. Saltando il barrato si sentirebbe il testo in vigore, cioè quello rimasto più quello aggiunto.
Come dirlo a chi ascolta è una scelta di prodotto (CARRYOVER, sezione 3).

## 7. Tempi e memoria

Mac con M5 Pro, 15 core e 24 GB, in corrente, una corsa per volta, rete negata. Il tempo è quello dell'orologio dall'avvio del programma alla fine; la memoria è il picco di tutti i processi della corsa insieme.
Quasi ogni sistema è stato misurato almeno due volte, il 26 dicembre: la prima di giorno, la seconda la sera, con un testimone che ogni quindici secondi scrive quanto lavorano gli altri programmi. Sul Mac c'erano
infatti un altro agente, a priorità bassa, e i miei conteggi leggeri: l'ultima colonna dice quanti core si prendevano in media tutti gli altri processi durante la corsa ripetuta. ScaboPDF, GROBID e PyMuPDF4LLM, che ne erano
stati disturbati, sono stati ripetuti ancora dopo le 23, a Mac quieto, e quella è la corsa della tavola.

| 31 documenti interi, 3.267 pagine | prima corsa, secondi | corsa ripetuta | secondi a pagina | memoria di picco, GB | altri programmi, core |
|---|---|---|---|---|---|
| ScaboPDF senza modelli | 45 | 41 | 0,013 | 0,4 | 0,1 |
| ScaboPDF coi modelli | 100 | 97 | 0,030 | 0,9 | 0,1 |
| GROBID | 94 | 92 | 0,028 | 7,7 | 0,1 |
| PyMuPDF4LLM | 234 | 233 | 0,071 | 1,0 | 0,1 |
| marker veloce | 521 | 387 | 0,12 | 4,8 | 1,2 |
| docling, lettore pdfium | 846 | 675 | 0,21 | 5,0 | 0,6 |
| docling | 709 | 741 | 0,23 | 15,7 | 1,4 |
| app + Apple, pagine come immagini | 1.520 | – | 0,47 | 1,8 | non misurato |
| MinerU | 1.977 | 1.716 | 0,53 | 9,8 | 0,8 |
| marker bilanciato | 5.208 | 4.826 | 1,48 | 15,0 | 0,1 |

| 177 pagine isolate | prima corsa, secondi | corsa ripetuta | secondi a pagina | memoria di picco, GB | altri programmi, core |
|---|---|---|---|---|---|
| app + Apple, pagine come immagini | – | 87 | 0,49 | 0,7 | 0,1 |
| Granite Docling 500M | 284 | 259 | 1,47 | 5,1 | 0,1 |
| Surya, MLX | 531 | 415 | 2,35 | 9,1 | 0,1 |
| marker, un modello solo | 596 | 539 | 3,04 | 6,0 | 0,1 |
| Surya, llama.cpp | 726 | 573 | 3,24 | 2,8 | 0,2 |
| Granite Docling 2B | 946 | 917 | 5,18 | 10,9 | 0,1 |
| app + GLM-OCR, pagine come immagini | 2.186 | 1.900 | 10,7 | 2,2 | 0,1 |

**ScaboPDF senza modelli è il più veloce, e con o senza è il più leggero.** Un libro di cinquecento pagine senza modelli vuole sei secondi e 0,4 GB; con Heron quindici secondi, come GROBID, che però tiene 7,7 GB. Gli strumenti
che hanno più pagine buone stanno fra un decimo di secondo e cinque secondi a pagina, con 3-16 GB; solo PyMuPDF4LLM si accontenta di un GB.

**Per famiglia**, secondi a pagina nella corsa ripetuta (senza il caricamento iniziale dei modelli, per gli strumenti):

| | pagine | ScaboPDF senza modelli | ScaboPDF coi modelli | PyMuPDF4LLM | GROBID | docling | docling, pdfium | marker veloce | MinerU | marker bilanciato |
|---|---|---|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 128 | 0,012 | 0,035 | 0,071 | 0,10 | 0,28 | 0,25 | 0,16 | 0,45 | 1,08 |
| Rapporti europei e internazionali | 503 | 0,012 | 0,039 | 0,096 | 0,032 | 0,49 | 0,46 | 0,11 | 1,11 | 0,76 |
| Autorità nazionale dei mercati | 399 | 0,011 | 0,034 | 0,085 | 0,022 | 0,27 | 0,26 | 0,12 | 0,50 | 1,38 |
| Preprint con copertina di serie | 303 | 0,010 | 0,025 | 0,060 | 0,023 | 0,13 | 0,13 | 0,11 | 0,25 | 0,63 |
| Working paper sciolti | 239 | 0,007 | 0,017 | 0,055 | 0,017 | 0,27 | 0,24 | 0,11 | 0,54 | 0,41 |
| Riviste impaginate | 610 | 0,017 | 0,020 | 0,064 | 0,027 | 0,063 | 0,045 | 0,11 | 0,22 | 4,02 |
| Volumi e rapporti di studio | 328 | 0,013 | 0,030 | 0,072 | 0,025 | 0,067 | 0,052 | 0,13 | 0,64 | 2,52 |
| Materiali a fondo scuro | 589 | 0,012 | 0,039 | 0,058 | 0,021 | 0,28 | 0,25 | 0,12 | 0,53 | 0,24 |
| Controllo, già nel banco | 168 | 0,015 | 0,017 | 0,065 | 0,026 | 0,058 | 0,052 | 0,12 | 0,20 | 0,20 |
| Tutti | 3.267 | 0,013 | 0,030 | 0,071 | 0,028 | 0,22 | 0,20 | 0,12 | 0,52 | 1,47 |

- **docling e MinerU pagano le tabelle**: nei rapporti europei, che ne sono pieni, docling ci mette otto volte più che nelle riviste.
- **marker bilanciato paga il testo che non si fida di prendere dal file**: in v57, v56 e v64 ha riletto dall'immagine 716 pagine su 717, a quattro-sei secondi l'una; dove si fida (v63, v79) sta poco sopra il decimo di
  secondo.
- **ScaboPDF paga Heron solo dove c'è grafica**: lo chiama su 1.222 pagine su 3.267, da 70 su cento nei materiali a fondo scuro a 3 su cento nelle riviste.

**Undici documenti interi letti come immagini** da GLM-OCR dentro l'app: 3.750 secondi per 312 pagine, dodici a pagina.

**Sull'iPad**, solo nel simulatore, dove il modello gira sul processore e non sul motore neurale: i 31 documenti vogliono 46 secondi senza modelli (0,014 a pagina, come il Mac) e 493 coi modelli (0,15 a pagina), con un
picco di 104 e di 400 MB. **Quanto ci metta un iPad vero non è misurato.** Per famiglia, coi modelli: da 0,26 secondi a pagina nei materiali a fondo scuro a 0,03 nelle riviste; il documento più lento, v58, 147 secondi per 533 pagine.

## 8. Dove cadono questi materiali nell'albero

I nomi sono quelli di `MAPPA_DIVISIONE_LAVORO.md`: radici (l'estrattore), tronco (le funzioni comuni a tutti), Generico (chi legge quello che nessun ramo riconosce), rami, foglie accese da un segnale,
foglie di lettura (universali), officina (solo Mac).

**Cadono tutti nel Generico.** Dei trenta documenti nuovi nessuno accende un ramo (fiducia 0,05) e nessuno accende una foglia di famiglia. Si accendono solo due segnali di formato: «chiaro su scuro» in v58
e «documento di Word» in v62. Il controllo v65 accende la foglia del suo editore. Quindi tutto quello che questi documenti ricevono oggi viene dal tronco. Per questo il testo e l'ordine a una colonna sono
buoni (il tronco è solido) e i ruoli no (il tronco conosce la tipografia dei manuali e dei codici, non quella degli articoli e dei rapporti).

**Quello che si rompe è uguale in tutte le famiglie.** I difetti non seguono le famiglie: le note grandi quasi come il testo stanno in un fascicolo di rivista, in un testo di legge, in un quaderno di
vigilanza, in un articolo e in un working paper; il testo chiaro su fondo scuro si perde in tredici documenti di cinque famiglie; i titoli numerati senza punto stanno in sedici documenti di otto. Le famiglie dicono
quanto un difetto pesa, non quale sia.

**Le famiglie si riconoscono, ma non chiedono un ramo.** Due segnali composti, misurati su trenta documenti nuovi e sui 52 del banco, le trovano, e nel banco non si accendono mai:

| Segnale | documenti nuovi accesi | banco |
|---|---|---|
| **articolo**: parole chiave o codici di classificazione nelle prime pagine, oppure sommario iniziale più sezione «riferimenti bibliografici» | 18: v53 v54 v55 v59 v60 v61 v62 v64 v66 v67 v68 v72 v75 v77 v80 v81 v82 v83 | **0 su 52** |
| **rapporto**: almeno cinque etichette «Figura, Tabella, Grafico N» e almeno cinque ogni cento pagine, senza parole chiave | 10: v60 v62 v67 v70 v71 v73 v74 v76 v77 v78 | **0 su 52** |
| tutti e due | 4: v60 v62 v67 v77 | 0 |
| nessuno dei due | 6: v56 v57 v58 v63 v69 v79 | – |

I segnali seguono la forma, non il mittente: v55 è un rapporto e accende «articolo», perché ha sommario e bibliografia. **Neanche i documenti di vigilanza chiedono un ramo**: dei cinque dell'autorità dei mercati quattro
accendono «rapporto» (v60, v70, v76, v78) e due «articolo» (v60, v82). Un ramo «chi vince prende tutto» costringerebbe a scegliere, e lascerebbe fuori sei documenti che hanno gli stessi difetti. La conclusione è
la stessa a cui era arrivata l'analisi dell'architettura per altre strade: **un tronco un po' più largo, e foglie accese a grappolo da questi due segnali**.

## 9. Dove va ogni meccanica

**Come sono state provate.** Le regole girano dentro la catena vera dell'app, senza toccarne il codice, dandole copie delle estrazioni in cui le righe interessate hanno la taglia o il colore che le regole di oggi già
sanno leggere (senza modifiche la prova rende la lettura di oggi identica, 31 documenti su 31). Fanno eccezione il ruolo delle scritte di tabella, gli annunci in più e le copertine riunite, provati sull'uscita; i livelli e la lingua, misurati a parte;
e la guardia «i titoli dei riquadri fuori dalla gerarchia», che è un'idea mai provata. Guadagno: sulle 177 pagine annotate. Danno: sui 52 volumi, con la build 79 come paragone (sulle estrazioni che il laboratorio
conserva dal 5 ottobre, che danno 29 punti diversi in 13 volumi, più gli spazi di v27). **Le regole sono state scritte guardando questi stessi documenti**: quanto regge il loro guadagno su pagine mai viste lo
dice il campione di controllo, alla fine del § 9.1.

### 9.1 Nel tronco: il segnale regge, e nel banco il danno è piccolo e contato

| Meccanica | Segnale che la accende | Guardia che la tiene | Guadagno qui | Sul banco |
|---|---|---|---|---|
| **Note grandi quasi come il testo** | blocco in fondo alla colonna, taglia fra 0,60 e 0,965 del testo della pagina, una riga che si apre col suo numero in apice | il numero è richiamato nella pagina o continua la serie; le altre righe hanno la taglia di quella col numero | pagine buone da 78,5 a 81,6; note riconosciute da 66 a 83 su 100; note incollate dentro una frase da 3,4 a 0,6 ogni 100 pagine; **da sola allontana le note di v57** (vedi sotto) | cambiano solo v23, v38, v51, tutti in meglio; in v23, però, 50 delle note ritrovate si sentirebbero a dieci o più pagine dal richiamo |
| **Titoli numerati alla taglia del corpo** | numero senza punto finale, oppure «1.», «A.», «I.» in progressione; oppure riga tutta in grassetto | testo del corpo sotto, non in un indice, non al posto del numero di pagina, non nei codici | titoli giusti da 54 a 62 su 100; **note a dieci o più pagine dal richiamo da 250 a 18** | 21 righe in tre volumi (v25, v30, v31), titoli veri; 11 titoli che c'erano già cambiano livello, tutti in v30 |
| **Testo chiaro che si vede** | il fondo sotto le lettere, guardato sulla pagina disegnata, è scuro | la riga non ricorre (linguette dei codici, ancore di pagina di v24 restano fuori) | pagine buone da 78,5 a 82,3; titoli giusti da 54 a 62 su 100; titolo del documento riconosciuto da 73 a 92, in un pezzo solo da 19 a 27 | solo l'ultima pagina di v06 e v26, che è pubblicità dell'editore |
| **Una tabella con gli apici resta una tabella** | la regione ha una griglia disegnata | fuori dalla griglia le guardie restano come sono; un elenco o una bibliografia non è una griglia | tabelle annunciate da 62 a 87 su 100 | 13 tabelle vere in più (v04, v05), nient'altro |
| **Le scritte di tabelle e figure non sono né note né titoli** | l'elemento sta per almeno nove decimi dentro una regione che l'app ha già riconosciuto | il ruolo si cambia **dopo** la divisione in elementi, mai prima (sotto) | insieme alla cura qui sopra: note false in tabelle e figure da 132 a 51 ogni 100 pagine, titoli falsi da 30 a 20; elementi, testo e ordine identici a oggi | 208 elementi in cinque volumi (174 in v05, 19 in v04, 8 in v29, 6 in v38, uno in v34) non suonano più come note, nessuno legato a un richiamo; quello di v34, p. 169, è però una nota vera, da proteggere |
| **Seconda colonna che non è una glossa** | la «glossa» è larga più di tre decimi della pagina | le glosse vere stanno sotto 0,27 | v64: testo principale da 81 a 100; sul campione intero da 97,3 a 99,6. Ma nella colonna ritrovata due note restano dentro una frase (pp. 4 e 6) e gli intervalli di pagine della bibliografia passano per note, con tre frasi spezzate in più (p. 13) | nessun cambiamento, con la guardia della larghezza |
| **Pagina dell'editore** (colophon) | sta nelle prime o nelle ultime pagine e porta almeno due segni suoi (diritti, stampa, codice del libro, indirizzi) | mai con dieci righe piene di testo | v75: testo principale da 90 a 100; tornano intere anche v69 pp. 5, 7, 8 e 11 e v58 p. 37 | nessun cambiamento |
| **Le righe di un titolo di copertina riunite** | due righe di titolo della stessa taglia col passo fino a 1,6 volte l'altezza della riga (oggi il limite è 1,35) | la taglia è almeno 1,4 volte quella del corpo: sotto, le coppie sono quasi tutte false | titolo del documento in un pezzo solo da 5 a 10 su 26; 13 su 26 con le altre regole | nessuna coppia toccata nei 52 volumi |
| **Etichette di didascalia e titoli numerati mai arredo** | «Grafico 5», «Tabella 10»; numero a più livelli | – | 83 etichette perse oggi | 4 titoli veri di v42 |
| **Riga che ricorre con contenuto sopra e sotto** | sta dentro la colonna del testo | al massimo 8 pagine o il 5 per cento, nessun segno di colophon | v74 208 righe, v73 4, v76 e v82 2 ciascuno | solo le scritte del frontespizio di v24 |
| **Posto della testatina** | la prima riga della pagina, alla stessa altezza e taglia dell'arredo già tolto, è arredo anche se non ricorre | non la testatina da cui si riconosce un indice; non la riga in cui testatina e titolo sono fusi | 53 righe in 9 documenti (32 in v57) | 53 righe in 17 volumi (v06 17, v11 e v36 6 ciascuno), testatine che oggi si leggono |
| **Titoli falsi** | attacco di capoverso con lo stile diverso sotto; colore da solo su una riga attaccata a una frase; sole cifre | la numerazione dei paragrafi | frasi spezzate da 8,5 a 5,1 ogni 100 pagine | v24, 52 titoli in linea staccati dal loro capoverso; pochi e giusti in v11, v29, v33, v42 e v52 |
| **Maiuscole centrate, falsi maiuscoletti** | riga tutta maiuscola, centrata e staccata; maiuscole di due taglie, dove oggi conta la piccola | mai una didascalia, una formula, un codice | poco (v73 16 righe) | titoli veri: v25 91 righe, v30 48, v06 12, v23 7. Ma spostano il livello di 373 titoli che c'erano già: 255 in v30 e 78 in v25, a occhio in meglio, 22 in v38 e 18 in v26, in peggio |
| **Lingua per voto** | pezzi di almeno 120 caratteri, voti contati a lettere | – | 31 documenti su 31 | 52 su 52 restano italiani |

**Perché il ruolo si cambia dopo.** Il primo vincolo del maintainer sulle risorse visive (LAYER2 § 7.9) vuole il testo di una tabella «esattamente dov'era, elemento per elemento». Tre strade, provate sui 31 documenti:

| | note false in tabelle e figure, ogni 100 pagine | tabelle mescolate al testo, su 45 | elementi oltre i 1.500 caratteri | elementi in tutto | frasi spezzate, ogni 100 pagine |
|---|---|---|---|---|---|
| oggi | 132 | 2 | 79 | 28.867 | 8,5 |
| ruolo cambiato prima, dentro la catena (la via scritta per le scansioni) | 33 | 6 | 142 | 27.924 | 6,8 |
| come sopra, ma una riga stampata per elemento | 32 | 1 | 25 | 52.298 | 11,3 |
| **ruolo cambiato dopo, a elementi già divisi** | 51 | 2 | 79 | 28.867 | 8,5 |

La prima toglie più note false, ma una riga che smette di essere nota si fonde con la vicina: v55 p. 81 passa da 19 elementi a uno di 4.534 caratteri. La seconda non fonde niente, ma raddoppia le soste e taglia le frasi
dentro le celle di più righe. La terza non sposta e non unisce niente, ed è quella che propongo; lascia però com'è il difetto delle tabelle lette come un capoverso solo, che vuole la griglia (giro 6). Non è un cerotto
messo a valle: il ruolo viene dal sapere che lì c'è una tabella, e l'app lo sa solo dopo aver diviso il testo. Le ultime due sono provate sull'uscita, non dentro la catena.

**Tutte insieme.** Con le regole di questa tabella accese nello stesso momento, più i titoli isolati e i segnalibri e l'indice stampato dei paragrafi che seguono (restano fuori i livelli per rango e la lingua), sui due
campioni:

| | oggi | tutte le regole | Surya, MLX | docling | oggi, controllo | tutte le regole, controllo |
|---|---|---|---|---|---|---|
| pagine buone % | 78,5 | 87,3 | 93 | 83,5 | 75,9 | 84,5 |
| con titoli e note giusti % | 39,2 | 55,1 | 86,7 | 72,8 | 25,9 | 46,6 |
| regola severa % | 50 | 56,3 | 69,6 | 78,5 | 50 | 63,8 |
| testo principale % | 97,3 | 99,9 | 99,9 | 96,6 | 98,8 | 99,8 |
| titoli giusti % | 53,8 | 75 | 93,3 | 83,7 | 47,2 | 76,4 |
| titolo del documento in un pezzo solo % | 19,2 | 50 | 73,1 | 73,1 | – | – |
| note riconosciute % | 66,1 | 83,1 | 81,4 | 75,4 | 74,7 | 81,3 |
| elementi «nota» che non sono note % | 72 | 50,3 | 1 | 4,9 | 33,1 | 24,8 |
| tabelle annunciate % | 61,7 | 87,2 | 97,9 | 95,7 | 69,2 | 76,9 |
| tabelle mescolate al testo | 2 su 45 | 3 su 45 | 0 | 0 | 2 su 13 | 2 su 13 |

(Cambiando il ruolo delle scritte dentro la catena si arriverebbe a 88 e a 60,8, ma con le tabelle fuse in elementi enormi.)

**Il guadagno regge sulle pagine mai viste**: otto punti e mezzo di pagine buone contro quasi nove, ventuno punti con titoli e note giusti contro sedici. Ma i documenti sono gli stessi, e le cinque pagine recuperate
stanno dove il difetto era già noto (v63, v64, v75); documenti nuovi davvero darebbero di meno (dedotto). Per il testo e per le note da riconoscere le regole bastano a raggiungere i migliori. Sui titoli chiudono metà
della distanza da Surya, su titoli e note messi insieme un terzo: il resto lo può dare solo chi guarda la pagina (§ 10). **Di chi è il guadagno sui titoli**: dei 22 titoli giusti in più undici vengono dal testo chiaro e
dalle pagine non più prese per colophon, otto dai titoli numerati e in grassetto, due dai segnalibri, uno dalle altre regole dei titoli, nessuno dai titoli isolati.

**Le note lontane legano fra loro tre cure.** Una nota lunga si sente alla fine della sua sezione, ed è una scelta di prodotto (LAYER2 § 7.3); ma se il titolo dopo non è riconosciuto la sezione non finisce, e la
nota arriva decine di pagine più in là. Note legate che si sentono a dieci o più pagine dal richiamo, nei 31 documenti interi:

| | note legate | a 10 pagine o più | massimo |
|---|---|---|---|
| oggi | 1.500 | 250 | 123 |
| solo le note grandi quasi come il testo | 2.278 | 489 | 123 |
| solo i titoli numerati | 1.504 | 18 | 24 |
| note e titoli numerati insieme | 2.261 | 138 | 24 |
| tutte le regole | 2.268 | 133 | 23 |
| tutte le regole, più le etichette di Heron | 2.318 | 22 | 16 |

Le 250 di oggi stanno in otto documenti, e i titoli le curano quasi tutte. Quelle che la cura delle note aggiunge stanno quasi tutte in v57 (237 su 697): oggi lì le note sono lette come testo, e curate
finirebbero in fondo a sezioni i cui titoli l'app non vede; le regole dei titoli dimezzano il danno (120), Heron lo toglie. Per questo **le due cure vanno insieme**. Anche togliere titoli falsi allontana le note,
perché qualcuno chiudeva una sezione per caso: nel banco succede in v11 (da 10 a 35). La conseguenza è una rete: **la distanza delle note va misurata in ogni cura che tocca titoli, note o tabelle**.

**Una meccanica del tronco che serve ai manuali, non a questi documenti: i titoli isolati.** Segnale: stacco sopra di almeno 2,2 passi di riga e sotto di almeno 1,6, anche col punto finale o tutti maiuscoli. Qui tocca
otto righe e non rende nessun titolo del campione; nel banco 858: titoli oggi letti come testo in v38 (374), v32 (236), v12 (51), v05 (47), v04 (34), v25 (31), v21 (14) e v15 (6). Ma sposta anche il livello di 381 titoli che c'erano già (tutti i
212 di v32, a occhio in meglio, e 144 di v38, quasi tutti in peggio, perché il titolo nuovo è di un riquadro), e in v12 nove titoli su due righe escono divisi. Vuole una guardia per i riquadri e una verità letta a
occhio su quei volumi.

### 9.2 Nelle radici: l'informazione che oggi si butta via

| Che cosa manca | Perché serve | Stato |
|---|---|---|
| La posizione delle parole nelle righe di tabella | oggi una riga di tabella arriva come un tratto solo con le celle divise da uno spazio: a valle nessuna regola può ritrovare le colonne | PDFKit la dà; basta conservarla nelle sole regioni di tabella |
| I segnalibri e l'indice stampato | sono titoli dichiarati: da soli portano i titoli giusti da 54 a 67 su 100, insieme alle altre regole aggiungono poco (da 73 a 75) | **va oltre la regola scritta**: `ARCHITECTURE.md` dice che i segnalibri confermano i titoli, non li creano. Qui ne creerebbero, ma solo se le parole della voce sono stampate sulla pagina a cui punta. Sul banco toccano dieci volumi (v04, v12, v16, v17, v19, v24, v25, v30, v38, v52) e non perdono niente |
| I filetti che attraversano una riga | dicono che il testo è barrato, cioè tolto (§ 6.5) | la sonda della grafica li vede già (`PageGraphicsProbe`), ma nessuno li confronta con le righe. Sul banco il segnale scatta solo su una riga di servizio di v28 e v29 |

### 9.3 Foglie a grappolo

Ogni foglia ha un segnale suo; la colonna del banco dice fin dove verso il tronco quel segnale, da solo, resterebbe affidabile. Di queste foglie è misurata solo la bibliografia, con una regola di laboratorio; le altre sono
**dedotte** dai segnali contati sugli 83 documenti e dai difetti visti.

**Grappolo «articolo»** (18 documenti, 0 nel banco):

| Foglia | Segnale | Da solo, fin dove regge |
|---|---|---|
| Sommario iniziale a corpo piccolo, che non è una nota né l'indice | titolo «Abstract» o «Sommario» nelle prime pagine | 22 documenti nuovi, ma anche due volumi del banco (v13, v27): solo col segnale del grappolo |
| Affiliazioni degli autori | asterisco o numerino dopo un nome in prima pagina, con la sua nota al piede | solo le prime due pagine; oltre, è una nota come le altre |
| Bibliografia voce per voce | titolo «Bibliografia» o «References», poi rientro sporgente o stacco fra le voci: 175 voci giuste su 181, le sei sbagliate tutte in v74, coi numeri a margine | il titolo c'è in quindici documenti nuovi (non in v75, che la chiama in un altro modo) e in dieci volumi del banco: potrebbe stare nel tronco, ma nel banco la divisione in voci non è provata |
| Colonna di servizio della prima pagina | colonna stretta accanto al testo, solo a pagina 1 | un documento su trenta (v75): è un rametto |
| Livelli per rango della firma | taglia e stile dei titoli dentro il documento | **mai nel tronco**: nei manuali i livelli giusti crollerebbero dall'88 al 30 per cento. Accesi dove si accende uno dei due grappoli danno in media 81 coppie giuste su cento per documento, invece di 49, e nessun volume del banco è toccato |

E, se il maintainer lo vuole, il salto dalla citazione «Autore (anno)» alla sua voce: una regola senza modelli ne porta alla voce giusta 562 su 685 (82 su 100) nei cinque documenti con la bibliografia più pulita; su tutti i
quattordici (v74 a parte) ne lega poco più di metà.

**Grappolo «rapporto»** (10 documenti, 0 nel banco), che ha anche lui i livelli per rango:

| Foglia | Segnale | Da solo, fin dove regge |
|---|---|---|
| Il blocco del grafico: titolo, unità, fonte, nota, tenuti insieme alla loro risorsa | etichetta «Figura» o «Grafico N» e almeno tre righe «Fonte» | nove documenti nuovi, e quattro volumi del banco (v08, v09, v10, v28): solo col segnale del grappolo |
| I riquadri come unità con un titolo loro, fuori dalla gerarchia | almeno tre riquadri numerati, o un fondo colorato con dentro un titolo | quattro documenti nuovi, e uno del banco (v04) |
| Le frasi d'attacco in grassetto come titoli in linea | la riga cambia stile una volta sola, subito dopo un punto o due punti | regge nel tronco: nel banco tocca solo v24, 52 volte, e sono titoli in linea veri |

**Foglia «chiaro su scuro»** (c'è già, accesa oggi solo in v58): va allargata a v63, v69 e v79, che hanno lo stesso aspetto ma il cui testo sta appena sotto la soglia del quasi bianco. È la stessa cosa del
testo chiaro del tronco, vista dal lato del documento.

**Foglia «note dei codici»** (v04 e v05, già in coda): la causa è la stessa delle note grandi quasi come il testo, ma nei codici le note stanno anche a metà pagina, sotto il loro articolo. Vuole quindi un'altra guardia
di posizione, non quella del piede.

### 9.4 Rametti e foglie di lettura

- **Rametti di una filiera sola**: i numeri di pagina rimasti nel testo di v57 (17 pagine in 83 documenti); la copertina ruotata dei quaderni dell'autorità dei mercati; il mezzo riquadro con gli identificativi nella
  raccolta v73; la colonna di servizio di v75.
- **Foglie di lettura** (universali, senza gate): dentro una risorsa riconosciuta niente suona come nota e niente si annuncia come titolo, che è la riga delle scritte di tabella del § 9.1 vista dal lato della lettura
  (1.136 note e 783 titoli zittiti qui, contando anche le tabelle che oggi la guardia scarta); il segnale della nota non suona mai su un elemento senza lettere (473 su 2.722 qui, 291 su 20.209 nel banco; fra quelli
  sulle pagine annotate nessuno è una nota vera).

### 9.5 Che cosa non fare

Anche questo è stato provato, ed è servito a scartarlo. **Trasformare in corpo le note false**: le scritte delle tabelle si incollano ai capoversi (mescolate al testo dal 4 al 27 per cento) e nel banco si
rovinano i sommari di capitolo di 17 volumi. **Il veto di Heron sui titoli** («se il modello non lo chiama titolo, non lo è»): toglie titoli veri, 146 nel solo v09. **La regola delle colonne delle scansioni
portata nel tronco com'è**: 109 glosse finirebbero nel corpo, 101 delle quali sono glosse vere. **I livelli per rango nel tronco**: rovinano i manuali. **Un ramo nuovo per gli articoli o per la vigilanza**: vedi § 8.

## 10. Che cosa fanno meglio gli altri, e che cosa se ne può prendere

**Gli strumenti di laboratorio vincono sui ruoli e sulle due colonne, molto più che sul testo.** Per l'ordine a una colonna ScaboPDF sta con loro, per le lettere lette poco sotto (97,3 su cento contro 99-100 di quasi
tutti); per titoli, note e tabelle sta dietro. Il motivo è uno solo: loro guardano la pagina (o il suo disegno) e riconoscono un titolo o una nota dall'aspetto; la catena guarda la taglia dei caratteri, con soglie tarate
sui manuali.

| Che cosa fanno meglio | Chi | Si può fare con regole? | Oppure con un modello? |
|---|---|---|---|
| Riconoscere i titoli (93 su 100 contro 54) | Surya, Granite 2B, docling | in buona parte: con tutte le regole del § 9 si arriva a 75 | con le altre etichette di Heron, che l'app ha già, a 82 |
| Dare intero il titolo del documento (73 su 100 contro 19) | Surya, docling | in parte: 50 | – |
| Riconoscere le note (81-83 contro 66) | Surya, marker, MinerU | **sì, del tutto**: con la regola del piede 83 | non serve |
| Leggere le due colonne (11 pagine buone su 11 contro 2) | MinerU | in parte: il testo torna tutto, ma le pagine buone diventano solo 3 | non provato |
| Non chiamare nota le scritte delle tabelle | tutti | **in gran parte**: tre su cinque in meno, con le regioni che l'app ha già | Heron ne toglie altre |
| Annunciare tabelle e figure | tutti tranne GROBID | **sì**: è una guardia da correggere, 85-87 su 100 | Apple e Heron insieme, 46 tabelle su 47 |
| Leggere le tabelle a celle | Surya, Granite 2B | poco: a regole la griglia è tutta giusta in 18 tabelle su 43 | **sì, e c'è già nel sistema**: Apple, 36-39 griglie giuste su 45, quante Surya (38) |
| La bibliografia voce per voce | MinerU, docling, Surya | **sì**: 175 voci su 181 | non serve |
| L'indice stampato voce per voce | MinerU (98 su 100) | sì, ma oggi l'app l'indice lo salta per scelta | – |
| Le citazioni legate alla voce | GROBID | **sì**, alla pari con lui: nei cinque documenti più puliti ne lega 571 su 713, GROBID 519 su 680; di quelle vere 82 su 100 arrivano alla voce giusta | non serve |
| Segnare il testo barrato | marker bilanciato, Surya | **sì**: i filetti che attraversano la riga | non serve |

**La regola che ne esce**: per il testo e per le note da riconoscere le regole bastano, su ogni iPhone e iPad, senza modelli nuovi; gli annunci di tabelle e figure arrivano vicino agli altri. Sui titoli chiudono metà della
distanza, su titoli e note messi insieme un terzo, perché metà degli elementi chiamati «nota» resterebbero falsi. Un modello serve davvero in tre punti: la griglia delle tabelle (ed è già nel sistema), i titoli che non hanno nessun segno tipografico (Heron, già nell'app), e i valori dei grafici.

**Nessuno dei modelli grandi va portato sul Mac per questi documenti.** La prima ragione è una decisione già presa: gli strumenti in Python fuori dallo store sono fuori dal prodotto, e le voci provvisorie del catalogo,
Surya e docling comprese, restano tali (LAYER2 § 12.16, decisioni 16 e 22). La seconda è che il testo letto dall'immagine non serve: il PDF ce l'ha già, e Surya ogni tanto sbaglia una cifra (con un motore, in una
pagina, tutte le virgole decimali); in un documento di finanza è peggio di un titolo mancato. La strada giusta è il testo dal PDF, i ruoli e le griglie da un modello che guarda la pagina; e per i ruoli il primo
candidato è Heron, che l'app ha già.

## 11. Dove ScaboPDF è già migliore

- **Porta dal richiamo alla nota**: 70 richiami su 100, 57 con un comando; gli altri fra 14 e 23, e solo GROBID ha qualche legame suo. È una differenza di disegno, perché ScaboPDF mette la nota breve subito
  dopo la frase; ma è quello che serve a chi ascolta, e nessun altro lo fa.
- **Ricuce le frasi fra una pagina e l'altra**, alla pari con docling: ne taglia 17,5 su cento contro 15-16; MinerU 25, GROBID 36, tutti gli altri ogni volta.
- **I livelli dei titoli**: come media dei documenti 62 coppie giuste su 100, mentre docling com'è di suo, marker veloce e MinerU danno a tutti lo stesso livello. Chi ordina i titoli per taglia (PyMuPDF4LLM, docling
  con la sua opzione) sta però alla pari: è la stessa idea dei livelli per rango del § 9.
- **Quasi non annuncia a vuoto**: 1 risorsa inesistente ogni 100 pagine, contro 8-44.
- **Non perde testo per strada**: su tutte le pagine le righe di prosa che gli mancano le ha tolte una sua regola, che si può correggere; MinerU ne salta 531 senza motivo, il lettore di testo ordinario di docling
  sbaglia un documento intero (v75), GROBID salta nove pagine d'apertura. E non taglia mai una nota a metà.
- **Dove la tipografia somiglia a quella dei manuali il testo è a posto**: 16 pagine buone su 17 nei quaderni di banca centrale, 22 su 23 nei preprint. Con la regola severa, che conta anche tabelle, didascalie e
  note lontane, scendono sotto la metà: lì il lavoro da fare è sui ruoli.
- **È leggero, e il testo non dipende da nessun modello**: § 7.

## 12. Proposta di giri futuri

Solo una proposta: non è stato costruito niente. L'ordine segue tre criteri: prima ciò che toglie errori gravi con un segnale pulito e senza danno sul banco; insieme le cure che da sole si danneggiano; per ultimo ciò che
chiede un modello in più o serve ad altri materiali.

**Che cosa darebbe ogni giro, uno sopra l'altro.** Provato nella catena vera, sui due campioni e sui 52 volumi, tranne tre cose provate sull'uscita: gli annunci in più, il ruolo delle scritte di tabella e le copertine riunite
(senza queste, dopo il giro 4 le tabelle annunciate resterebbero 61,7 e le pagine con titoli e note giusti sarebbero 52,5). I giri da 6 in poi hanno misure loro.

| dopo il giro | pagine buone % | con titoli e note giusti % | testo principale % | titoli giusti % | note riconosciute % | tabelle annunciate % | note a dieci o più pagine | controllo: pagine buone % | controllo: con titoli e note giusti % | volumi del banco identici |
|---|---|---|---|---|---|---|---|---|---|---|
| oggi | 78,5 | 39,2 | 97,3 | 53,8 | 66,1 | 61,7 | 250 su 1.500 | 75,9 | 25,9 | 52 |
| 1 | 78,5 | 40,5 | 97,3 | 53,8 | 66,1 | 85,1 | 250 su 1.474 | 75,9 | 25,9 | 47 |
| 2 | 81,6 | 49,4 | 97,3 | 61,5 | 83,1 | 85,1 | 138 su 2.261 | 79,3 | 39,7 | 42 |
| 3 | 86,7 | 53,8 | 99,9 | 72,1 | 83,1 | 87,2 | 138 su 2.262 | 84,5 | 43,1 | 38 |
| 4 | 87,3 | 55,1 | 99,9 | 75 | 83,1 | 87,2 | 133 su 2.268 | 84,5 | 46,6 | 23 |
| 5 | 87,3 | 55,1 | 99,9 | 75 | 83,1 | 87,2 | 133 su 2.268 | 84,5 | 46,6 | 21 |

**Le reti, uguali per tutti i giri.** Quella di sempre sui 52 volumi. Poi questo banco, che si rimisura con un comando solo (§ 13), e quattro controlli che qui si sono dimostrati necessari: le lettere perse, i livelli dei
titoli che c'erano già (un titolo in più sposta quelli dopo), la distanza delle note dal loro richiamo e la lunghezza degli elementi. Prima del primo giro servono una decina di documenti nuovi di questa specie, mai usati, per
annotarne una trentina di pagine: le regole sono nate guardando questi 31. Li può dare solo il maintainer.

**1. Tabelle e figure annunciate, con le loro scritte fuori da note e titoli; la lingua per voto; le sottolineature.** *(Con la decisione 55 del 27 dicembre il giro comprende anche la lingua dei capoversi interi, § 5; la riga «1» della tavola qui sopra non la misura.)* Dentro una griglia via le due guardie; agli elementi che stanno dentro una regione riconosciuta si toglie
il ruolo di nota o di titolo, dopo la divisione in elementi, senza spostare né unire niente. Più le poche righe della lingua, e la cura delle sottolineature con soli segni, già decisa il 24 dicembre. *Guadagno*: tabelle
annunciate da 62 a 85 su 100, note false in tabelle e grafici da 132 a 51 ogni 100 pagine, titoli falsi lì dentro da 30 a 20, quattro documenti inglesi su diciotto non più letti con la voce italiana; nel banco 13 tabelle vere
in più. Sulle pagine di controllo, che hanno meno tabelle, rende meno: annunciate da 9 a 10 su 13, note false lì dentro da 22 a 14. *Rischio*: basso; cambiano ruolo 208 elementi in cinque volumi, e uno, in v34, è una nota vera da proteggere. *Che cosa cambia di scritto*: per quelle 13 tabelle di v04 e v05 `RISORSE_VISIVE.md` § 3 dice che «restano
testo, come vuole la regola».

**2. Le note grandi quasi come il testo, insieme ai titoli numerati.** Nel tronco la regola del piede e quella dei titoli numerati o in grassetto alla taglia del corpo: da sola la prima porterebbe le note lontane da 250 a
489, insieme sono 138, quasi tutte in v57. È il difetto di forma più serio, e tocca anche il banco: in v23 le note sono lette come testo in 102 pagine su 206, 66 volte dentro una frase. *Guadagno*: pagine buone da 78,5 a
81,6, con titoli e note giusti da 40,5 a 49,4, note riconosciute da 66 a 83 su 100, note dentro una frase da 3,4 a 0,6 ogni 100 pagine. *Rischio*: basso nel tronco: nel banco cambiano sei volumi (v23, v38 e v51 per le note,
v25, v30 e v31 per diciannove titoli veri), nessuna lettera persa, undici livelli spostati; in v23 cinquanta delle note ritrovate si sentirebbero lontane, finché non arrivano i titoli del giro 4. *Che cosa cambia di scritto*:
`NumberedTitles.swift` dice che una riga «1.» alla taglia del corpo resta sempre corpo; qui diventa titolo se è staccata e in progressione. **A parte, come secondo pezzo, le note dei codici**: la stessa misura con una guardia di
posizione loro; lì cambia la lettura in migliaia di punti, il rischio è medio e serve un ascolto.

**3. Quello che dice il disegno della pagina.** Il testo chiaro che si vede ma non si legge, la seconda colonna presa per glossa, le pagine intere prese per quella dell'editore o per indice, le righe che ricorrono in mezzo
al contenuto; e, con la stessa informazione presa alle radici, il testo barrato che si legge ma non vale più. È il giro dedicato che la decisione 45 aveva previsto per la regola generale della 44. *Guadagno*: testo
principale da 97,3 a 99,9 su 100, pagine buone da 81,6 a 86,7, titoli giusti da 62 a 72; in v56, 25.341 lettere barrate che finalmente si distinguono. *Rischio*: medio; nel banco cambiano poche righe di v06, v24, v26 e v42,
nessuna persa. Ma nella colonna ritrovata di v64 due note restano dentro una frase (da 0,6 a 1,7 ogni 100 pagine) e gli intervalli di pagine della bibliografia passano per note e spezzano tre frasi (da 8,5 a 10,2). Come
dire il barrato è una decisione da prendere prima.

**4. Gli altri titoli di questi documenti.** Copertine su più righe, titoli in linea, titoli falsi, maiuscole centrate, segnalibri e indice stampato, posto della testatina; e i livelli per rango accesi solo dai due segnali del
§ 8. *Guadagno*: titolo del documento intero da 8 a 13 su 26, titoli giusti da 72 a 75, frasi spezzate da 10,2 a 6,8 ogni 100 pagine, livelli giusti da 49 a 81 coppie su 100 in media per documento; nel banco 306 titoli in
più al netto (371 nuovi e 65 che spariscono, 57 dei quali titoli in linea di v24 che si accorciano). *Rischio*: medio-alto: spostano il livello di 388 titoli, in v30 e v25 a occhio in meglio, in v38 e v26 in peggio, finché i titoli dei riquadri non escono dalla gerarchia, che è una guardia ancora da scrivere. *Che cosa
cambia di scritto*: `ARCHITECTURE.md` vuole che i segnalibri confermino i titoli e non li creino.

**5. I titoli isolati, per i manuali.** A questi documenti non danno niente; nel banco renderebbero circa ottocento titoli oggi letti come testo, soprattutto in v38 e v32. *Rischio*: il più alto della lista: spostano il
livello di 381 titoli che c'erano già. Il banco non ha una verità letta a occhio: prima si annota qualche pagina di v12, v32 e v38, poi si scrive la regola.

**6. Le tabelle cella per cella.** Le posizioni delle parole nelle radici, la griglia dal lettore di Apple, solo sul ritaglio delle regioni che l'app vede già. *Guadagno*: 41 tabelle su 47 con le celle e le parole del PDF, la
griglia tutta giusta in 36 su 45; chi apre la tabella la sente riga per riga. Le tabelle lette come un capoverso solo, 54 dei 79 elementi più lunghi di 1.500 caratteri, nel flusso restano, a meno che si scelga di leggerle
riga per riga anche lì. *Rischio*: medio; in una tabella su cinque qualche valore può finire sotto
il nome della colonna accanto, il costo su un iPad vero non è misurato, e prima serve la decisione su come presentarle. Nello stesso giro le tabelle che sono soltanto immagine, dichiarate come tali: lette dal sistema solo la
metà è senza errori (19 su 38), da GLM-OCR sul Mac due su tre.

**7. Il grappolo «articolo».** Bibliografia voce per voce, sommario iniziale, affiliazioni, colonna di servizio; se il maintainer lo vuole, il salto dalla citazione alla voce. *Guadagno*: voci di bibliografia una a una da 2 a
quasi 97 su 100. *Rischio*: basso, il segnale non si accende mai nel banco. **Una condizione**: sono 793 voci in quindici documenti, 250 di fila in v67; insieme va il salto in blocco che LAYER2 § 7.11 chiede e che oggi l'app
non ha.

**8. Heron come testimone.** Tutte le etichette del modello che l'app ha già, come prova in più per titoli e note. *Guadagno*: titoli giusti da 73 a 82 su 100, titoli falsi in tabelle e figure da 28 a 15 ogni 100 pagine,
note a dieci o più pagine da 133 a 22. *Rischio*: medio-alto; il veto semplice toglie titoli veri nel banco, e con Heron i richiami che portano alla nota scendono da 75 a 72. Vuole il modello su ogni pagina, mentre oggi gira
su 37 su 100 qui e su 2,5 nel banco. Il modello sta anche sull'iPad, e il principio dell'utente senza Mac (LAYER2 § 0-bis) chiede di metterlo lì se si può: prima cosa da fare, misurarne il costo su un iPad vero.

**9. I valori dei grafici, con un modello, solo se il maintainer li vuole.** Dei 187 valori stampati 117 sono già testo nel PDF, e quelli che oggi suonano come note (72 dei 93 rintracciati) smettono di farlo, quasi tutti, col giro 1. Un modello sul Mac porterebbe a 174, e a stimare le barre
senza numeri. *Rischio*: alto, perché inventa le serie lunghe e chi ascolta non può accorgersene; le descrizioni libere sono sconsigliate (cinque giuste su diciotto).

**Fuori dalla fila.** Le scansioni: dentro l'app GLM-OCR ha 79 pagine buone su 158, da solo 139; la catena ne perde sessanta, e nessuno di questi giri se ne occupa. E i commenti a margine di Word che in v21 non si leggono.

**Che cosa non propongo.** Un ramo nuovo per questi documenti (§ 8); un modello grande in più sul Mac (§ 10); togliere a valle i risultati sbagliati invece di curarne la causa.

### 12.1 I giri fatti (28 e 29 dicembre 2026)

Il maintainer ne ha messi in coda cinque: 1, 2, 7, 6 e 3, in quest'ordine. Qui la misura del codice vero, non delle prove di laboratorio della tavola qui sopra: 177 pagine, lettura del Mac con i modelli, stesso riferimento sigillato.
I referti stanno nell'archivio del CARRYOVER.

| | build 79 e 15 | giri 1 e 2 (build 80 e 16) | anche i giri 7, 6 e 3 (build 81 e 17) |
|---|---|---|---|
| pagine buone % / mite / severa | 78,5 / 68,4 / 50 | 80,4 / 75,3 / 66,5 | 84,8 / 79,7 / 70,9 |
| testo principale % | 97,3 | 97,3 | 99,5 |
| titoli giusti % | 53,8 | 61,5 | 68,3 |
| note riconosciute %; elementi «nota» che non lo sono % | 66,1; 72 | 83,1; 52 | 89; 50,3 |
| richiami che portano alla nota % | 70,1 | 80,4 | 79,8 (83 su 104, erano 78 su 97) |
| note incollate dentro una frase, per 100 pagine | 3,4 | 0,6 | 0,6 |
| note false in tabelle, figure e didascalie, per 100 pagine | 132 | 59 | 59 |
| frasi tagliate al cambio di pagina % | 17,5 | 5 | 5 |
| tabelle annunciate %; figure % | 61,7; 76,3 | 87,2; 81,6 | 87,2; 81,6 |
| note a dieci o più pagine dal richiamo | 250 su 1.500 | 151 su 2.253 (la più lontana da 123 a 24) | 151 su 2.266 |
| voci di bibliografia lette una a una % | 2 | 2 | 96,7 |

Coi giri 7, 6 e 3 sette pagine diventano buone e nessuna smette di esserlo.

**Il giro «arretrati» (29 dicembre 2026, build 82 e 18)**, stessa misura, contro la 81 e 17:

| | build 81 e 17 | build 82 e 18 |
|---|---|---|
| pagine buone % / mite / severa | 84,8 / 79,7 / 70,9 | 85,4 / 80,4 / 72,8 |
| testo principale %; tolto dall'app, per mille | 99,52; 4,6 | 99,84; 1,4 |
| frontespizi e pagine dell'editore, testo % | 74,3 | 89,0 |
| titoli, testo %; titoli giusti % | 97,5; 68,3 | 98,9; 70,2 |
| titoli falsi in tabelle, figure e didascalie, per 100 pagine | 15,3 | 6,8 |
| frasi tagliate al cambio di pagina % | 5,0 | 2,5 |
| note in mezzo ai capoversi, per 100 pagine | 6,2 | 5,6 |
| note legate; a dieci o più pagine dal richiamo | 2.266; 151 | 2.274; 91 |

Una pagina diventa buona (v75 p. 1; con la regola severa anche v66 p. 8 e v83 p. 26) e nessuna smette di esserlo. Salgono di poco le note false sulle copertine (da 17,5 a 18,6 per 100 pagine)
e i titoli falsi sulle copertine (da 27,7 a 28,8): sono copertine che prima non si leggevano. Che cosa è cambiato:

- *Le pagine dell'editore.* Dieci pagine di contenuto non si leggevano: sette di sicuro (v58 p. 37; v68 p. 5; v69 pp. 5, 7, 8 e 11; v75 p. 1) e tre fra contenuto e presentazione (v73 p. 112; v74
  p. 256; v78 p. 2). Ora si leggono, e resta un solo dubbio, v77 p. 3. Una pagina si salta solo se almeno un terzo delle sue lettere parla d'editoria, di tre cose diverse; nel dubbio si legge. Nei
  52 volumi di contenuto non se ne perdeva: delle 339 pagine saltate, guardate tutte contro il PDF, nessuna. Le righe che ricorrono in mezzo al testo tornano in v04, v05, v24 e v30.
- *Il testo aggiunto* si dice fra i suoi due avvisi (decisione 58 del § 12.16 di LAYER2). Si accende solo in v56: 555 tratti, coi loro due avvisi ciascuno; 274 titoli finti in meno.
- *Note e titoli* rimasti dal giro 2: tredici volumi avevano note spezzate davanti a un numero, che ora sono intere (guardati contro la pagina: 109 unioni, due sbagliate, curate); i titoli numerati lunghi due o
  tre righe sono titoli (46 su 46 giusti).

**Sulle sessanta pagine di controllo** (§ 2), misurate una volta sola a codice chiuso: pagine buone da 75,9 a 84,5 per cento, con la regola mite da 69 a 81, con la severa da 50 a 70,7; titoli giusti da 47,2 a 65,3, note riconosciute da 74,7 a 85,3. Cinque pagine
diventano buone, nessuna smette. Il guadagno è quello del campione grande, ma 58 pagine sono poche: ricampionando i documenti sta fra 0 e 19 punti, ed è certo soltanto se si guardano anche titoli e note (da 25,9 a 39,7). Le celle vicine lette di seguito scendono da 82,9 a 78,1: dove una
cella va a capo, la riga stampata la separa dalla sua vicina; la lettura cella per cella serve a questo, e la misura non la guarda. Su documenti nuovi davvero non c'è ancora una prova.

**Dove resta sotto la prova di laboratorio.** Le pagine buone dopo il giro 2 dovevano essere 81,6: sono 80,4. Le copertine riunite e il ruolo delle scritte di tabella, che la tavola di sopra contava, stanno in altri giri.

**Che cosa scende, e perché.** «Didascalia che arriva» delle figure passa da 26 a 23 su 27: una è un falso della misura (in v55 l'annuncio la dice, dopo «Risorsa visiva»); una è un titolo senza etichetta stampato dentro la figura (v76 p. 59), che si sente
aprendola; una è una riga che cade nel riquadro della tabella sopra (v72 p. 10), dove già prima era attaccata alle celle. Le lettere «rimescolate» passano da 2,6 a 8,8 per mille: sono le celle su più righe di v58 e v74, che dentro la risorsa si leggono riga
stampata per riga stampata; le rimette in ordine il giro 6. Le note entro seicento lettere dal loro posto passano da 62 a 56 su 109: in v55, v56, v57 e v70 certe note si leggevano come testo in fondo alla loro pagina, e per la misura quello
era il posto giusto; ora sono note vere e l'app le dice in fondo alla sezione, per la scelta del 18 ottobre. Le lontane, oltre tremila lettere, scendono lo stesso da 23 a 20.

**Restavano dal giro 2, fatti il 29 dicembre** (qui sopra): i titoli numerati lunghi due righe, e il numero in apice chiesto anche per dividere le note normali. Resta: le note lontane dieci pagine o più, 91 (erano 151), quasi tutte di v57.

**Giro 7, la bibliografia voce per voce** (del grappolo «articolo» è la parte che c'era nel brief: sommario iniziale, affiliazioni e salto dalla citazione alla voce restano). Delle 184 voci annotate se ne leggevano da sole 3, ora tutte. La previsione
diceva che nel banco il segnale non si sarebbe acceso mai: si accende invece in sette manuali con una bibliografia vera, che adesso si legge a voci (v01 v12 v26 v34 v37 v51 v52, 1.822 voci). Nella finanza cambiano quattordici documenti; in v55 e v74 le voci
non passano più per titoli. Nessuna lettera persa, nessun titolo cambiato nel banco. Undici difetti li ha trovati la revisione, su casi veri e costruiti: gli autori in maiuscoletto presi per note, due bibliografie intere rimaste fuori per colpa di una nota lunga al
piede, voci fuse, le colonne dell'ultima pagina mescolate, la prosa dopo le voci inghiottita. Tutti curati, ciascuno con la sua prova.

*Restano.* In v26 e v51 la parola «Bibliografia» sta in coda al capoverso di prima, perché l'app non la riconosce come titolo; in v26 dodici etichette contano come voci, quindi il numero annunciato è un po' alto. Un segnalibro messo in una bibliografia di prima
dopo la rilettura spesso va ricollocato (236 su 743 nel banco), perché l'elemento che lo portava si è diviso; nessuno finisce in un punto sbagliato.

**Giro 6, le tabelle cella per cella.** La griglia c'è in 36 delle 38 tabelle annotate, con righe e colonne giuste in 31; in tutte le tabelle col testo dentro, in 629 su 676 qui e in 42 su 48 nel banco. Contare righe e colonne però non basta: la revisione ne ha guardate cento
contro la pagina, e in 36 c'era un errore (una colonna fusa, due righe di intestazione, parole in ordine sbagliato in una cella fitta), quasi sempre senza avviso. Dopo le cure quattro su cento restano sbagliate senza che l'app avverta. La previsione, «in una tabella su cinque qualche valore sotto il
nome della colonna accanto», era giusta. Il lavoro si fa quando la tabella si apre, quindi vale per i libri già importati e la lettura non cambia. Com'è fatto, i dubbi e i limiti: `RISORSE_VISIVE.md` § 9. Le tabelle che sono soltanto immagine restano da estrarre.

**Giro 3, il disegno della pagina.** Tre cose: le scritte chiare che si vedono, la seconda colonna, i tratti barrati. Sono la regola generale della decisione 44 e la decisione 57 (LAYER2 § 12.16). Cambiano quattordici documenti di finanza: tornano i titoli e le testate bianche su fondo
colorato (in v63 sono 2.555 lettere, in v74 1.502), in v64 il testo della colonna presa per glossa (4.380 lettere), in v56 una copertina intera. Nel banco cambia solo v05, col titolo della copertina; il paragrafo qui sopra ne prevedeva quattro. Nessuna lettera persa.
In v56 i tratti barrati si distinguono, uno per uno. La revisione indipendente ha trovato la soglia fragile nei due versi: un estratto di rivista coi collegamenti sottolineati e le frazioni di v53 diventavano barrati, mentre pochi tratti, o di una parola sola, tacevano. Curato, con le
prove sui suoi stessi casi.

*Il testo aggiunto* in v56 è segnato anche lui: rosso scuro e grassetto, mai sottolineato, circa 53.000 lettere nelle pagine del confronto. Dal 29 dicembre si dice, coi suoi due avvisi (decisione 58; qui sopra).

*Restano* dopo il 29 dicembre: le testatine «Tab. N.N» di v76 e «Chart N» di v55; il barrato e l'aggiunto sulle pagine ruotate. In v56, dove i titoli finti in rosso e grassetto sono tanti, la navigazione per intestazioni è ancora affollata.

## 13. Che cosa resta incerto, e come si rimisura

### 13.1 Che cosa resta incerto

- **Il campione è piccolo.** 177 pagine su 3.267: le differenze fra i sistemi migliori non sono certe, e i numeri di una famiglia sola poggiano su tre, cinque o sei documenti.
- **Il riferimento l'ha letto lo stesso modello che poi ha scritto le regole**, anche se prima di vedere le uscite. Un errore di lettura sistematico non si vedrebbe. La parte più debole sono i livelli dei titoli.
- **La misura è stata corretta sei volte dopo aver visto le uscite** (§ 2). Ogni correzione vale per tutti e tre revisori le hanno cercate apposta; resta possibile che ce ne sia un'altra da fare. L'ultima passata di
  revisione ha trovato un conto sbagliato in uno script mio, quello delle note lontane: rifatto.
- **I guadagni delle regole sono tetti.** Le regole sono nate guardando questi stessi documenti, e girano su copie dell'estrazione ritoccate, non come codice dell'app. Sulle sessanta pagine di controllo il guadagno
  regge quasi intero, ma i documenti sono gli stessi: quanto renderebbero su documenti nuovi davvero non si sa. Il ruolo delle scritte di tabella cambiato dopo e le copertine riunite sono provati sull'uscita, non dentro
  la catena.
- **Sul banco si vede il danno, non il guadagno.** I 52 volumi non hanno una verità a occhio: dico che cosa cambia, e ho guardato a campione se cambia in meglio. La base di laboratorio inoltre differisce dalla build 79
  in 29 punti di 13 volumi (più gli spazi di v27), perché le estrazioni conservate sono del 5 ottobre.
- **Le note senza legame.** La distanza dal richiamo è misurata solo per le note che l'app lega: restano fuori quasi metà dei segnali di nota dei documenti nuovi e un terzo di quelli del banco.
- **Nessun iPad vero.** Tempi, memoria e prove di voce dell'iPad vengono dal simulatore, dove il modello gira solo sul processore. Non sono verificati il costo delle celle di Apple su un iPad vero e lo stato
  dell'opzione «Rileva lingue» di VoiceOver sull'apparecchio del maintainer.
- **I grafici li ha giudicati un lettore solo**, e i valori da stimare sono letti a occhio sull'asse.
- **Non misurati**: la punteggiatura, le formule, il testo barrato nel banco oltre un campione di circa sessanta pagine per volume.
- **Gli strumenti di laboratorio sono provati in una configurazione**, quella consigliata dai loro autori, a una versione. Un'altra può dare numeri diversi: con docling il solo cambio del lettore di testo sposta le
  pagine buone da 83,5 a 89,2.

### 13.2 Come si rimisura

Nel laboratorio del giro, un comando solo: `strumenti/rimisura.sh <nome> [officina] [runner]`. Controlla che il riferimento sia quello sigillato, legge i 31 documenti con l'officina del Mac che gli si dà, li misura e dice
quali pagine cambiano rispetto a oggi. Dura circa due minuti. È stato provato sull'officina di oggi: stessi numeri in ogni riga, nessuna pagina che cambia. Se il nome esiste già si ferma: le misure non si sovrascrivono.

**Dal codice della build 80 quel comando da solo non basta** (trovato il 2 gennaio 2027). Il suo convertitore è di prima della decisione 56 e non conosce il testo dentro una tabella o una figura: sulle letture della build 83 stampa 78,5 pagine buone su cento, quando sono 85,4.
Le letture che produce sono giuste; il conto si rifà con il convertitore nuovo (`converti_dentro.py`) e coi documenti interni della lettura stessa. Lo fa `corsa2.sh` del laboratorio `giro_motore_piattaforme_20270102_6513ff9`, e `tutto.sh` accanto aggiunge i conti sui documenti
interi. Le sessanta pagine di controllo sono già state misurate più volte (per il banco, il 28 dicembre e il 2 gennaio): per un giudizio nuovo servono pagine nuove.

Da un giro sulla catena ci si aspetta di confrontare almeno questi valori di partenza (main `09c5c73`, build 79 e 15):

| | oggi |
|---|---|
| pagine buone, regola di base | 78,5 |
| con titoli e note giusti | 39,2 |
| col cambio di pagina / con gli annunci / mite / severa | 77,8 / 68,4 / 68,4 / 50 |
| testo principale letto | 97,3 |
| titoli giusti; titolo del documento intero | 53,8; 19,2 |
| segnalibri e indici, titoli giusti | 638 su 705; 106 su 189 |
| note riconosciute; «note» che note non sono | 66,1; 72 |
| richiami che portano alla nota | 70,1 |
| note a dieci o più pagine dal richiamo, fra quelle legate | 250 su 1.500 qui; 673 su 13.210 nel banco |
| tabelle e figure annunciate | 61,7 e 76,3 (figure sull'iPad 73,7) |
| elementi oltre i 1.500 caratteri | 79 |
| righe di prosa lette, su tutte le pagine | 99,58 su 100 qui; 99,87 nel banco |

**Tre regole per chi lo userà.** Il riferimento non si corregge per far tornare un numero: se una pagina è sbagliata si scrive, e la correzione vale per tutti i sistemi insieme. Un guadagno qui vale solo se le reti dei
52 volumi restano ferme: questo banco dice se si migliora, quelle dicono se si peggiora. E poiché le regole candidate sono nate su queste pagine, la prova vera di ciascuna sono documenti mai visti (§ 12).

## 14. Appendice: le tavole famiglia per famiglia

Ogni tavola ha una riga per famiglia e una colonna per sistema; la prima colonna di numeri dice quanti sono gli elementi contati. Una famiglia che manca da una tavola non ha elementi di quella specie sulle pagine
annotate. «–» = non si può contare. ScaboPDF è la lettura con i modelli, uguale su iPad e Mac; marker è il modo bilanciato, Surya quella col motore MLX. Con pochi elementi una percentuale balla molto: sotto i dieci va
presa come un'indicazione.

**Testo principale che arriva, su cento lettere**

| | lettere | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 14.961 | 99,5 | 99,8 | 99,9 | 99,8 | 99,9 | 98 |
| Rapporti europei e internazionali | 32.034 | 99,9 | 100 | 99,7 | 100 | 100 | 99,4 |
| Autorità nazionale dei mercati | 44.212 | 99,9 | 99,3 | 99,9 | 99,8 | 99,8 | 91,8 |
| Preprint con copertina di serie | 33.257 | 100 | 99,8 | 100 | 99,8 | 99,8 | 98,5 |
| Working paper sciolti | 20.098 | 99,9 | 99,9 | 99,9 | 91 | 100 | 99,3 |
| Riviste impaginate | 47.649 | 88,3 | 84 | 100 | 99,7 | 100 | 95,9 |
| Volumi e rapporti di studio | 26.295 | 99,1 | 100 | 100 | 100 | 100 | 97,6 |
| Materiali a fondo scuro | 15.637 | 96,6 | 99,4 | 100 | 99,4 | 100 | 100 |
| Controllo, già nel banco | 7.383 | 99,9 | 99,9 | 99,9 | 99,9 | 99,9 | 99,9 |

**Pagine nell'ordine giusto dall'inizio alla fine, su cento**

| | pagine | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 13 | 100 | 100 | 100 | 100 | 100 | 100 |
| Rapporti europei e internazionali | 17 | 86,7 | 82,4 | 88,2 | 94,1 | 88,2 | 100 |
| Autorità nazionale dei mercati | 31 | 93,3 | 100 | 96,8 | 100 | 100 | 92,9 |
| Preprint con copertina di serie | 20 | 100 | 95 | 100 | 100 | 100 | 100 |
| Working paper sciolti | 12 | 100 | 100 | 100 | 100 | 100 | 83,3 |
| Riviste impaginate | 17 | 87,5 | 92,9 | 100 | 100 | 94,1 | 100 |
| Volumi e rapporti di studio | 17 | 100 | 94,1 | 88,2 | 94,1 | 100 | 100 |
| Materiali a fondo scuro | 16 | 100 | 93,8 | 93,8 | 100 | 100 | 86,7 |
| Controllo, già nel banco | 3 | 100 | 100 | 100 | 100 | 100 | 100 |

**Frasi spezzate, ogni cento pagine**

| | pagine | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 18 | 0 | 0 | 0 | 0 | 0 | 0 |
| Rapporti europei e internazionali | 24 | 37,5 | 16,7 | 0 | 0 | 0 | 0 |
| Autorità nazionale dei mercati | 32 | 0 | 3,1 | 0 | 0 | 0 | 0 |
| Preprint con copertina di serie | 24 | 0 | 0 | 0 | 0 | 0 | 0 |
| Working paper sciolti | 19 | 0 | 15,8 | 0 | 0 | 0 | 0 |
| Riviste impaginate | 18 | 33,3 | 0 | 22,2 | 0 | 22,2 | 0 |
| Volumi e rapporti di studio | 21 | 0 | 0 | 0 | 0 | 0 | 0 |
| Materiali a fondo scuro | 18 | 0 | 0 | 0 | 5,6 | 0 | 0 |
| Controllo, già nel banco | 3 | 0 | 0 | 0 | 0 | 0 | 0 |

**Titoli giusti, su cento**

| | titoli | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 5 | 60 | 80 | 100 | 60 | 100 | 0 |
| Rapporti europei e internazionali | 9 | 88,9 | 88,9 | 88,9 | 100 | 100 | 55,6 |
| Autorità nazionale dei mercati | 24 | 83,3 | 91,7 | 41,7 | 54,2 | 95,8 | 16,7 |
| Preprint con copertina di serie | 7 | 14,3 | 100 | 100 | 100 | 100 | 57,1 |
| Working paper sciolti | 6 | 16,7 | 100 | 100 | 100 | 100 | 33,3 |
| Riviste impaginate | 12 | 50 | 66,7 | 100 | 91,7 | 100 | 50 |
| Volumi e rapporti di studio | 11 | 36,4 | 90,9 | 100 | 90,9 | 100 | 54,5 |
| Materiali a fondo scuro | 30 | 43,3 | 73,3 | 56,7 | 56,7 | 80 | 16,7 |

**Note riconosciute, su cento**

| | note | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 5 | 100 | 100 | 100 | 100 | 100 | 40 |
| Rapporti europei e internazionali | 12 | 75 | 83,3 | 75 | 66,7 | 75 | 58,3 |
| Autorità nazionale dei mercati | 13 | 84,6 | 76,9 | 92,3 | 61,5 | 92,3 | 53,8 |
| Preprint con copertina di serie | 34 | 100 | 85,3 | 97,1 | 100 | 100 | 17,6 |
| Working paper sciolti | 13 | 15,4 | 23,1 | 23,1 | 23,1 | 15,4 | 7,7 |
| Riviste impaginate | 21 | 9,5 | 81 | 90,5 | 95,2 | 90,5 | 33,3 |
| Volumi e rapporti di studio | 11 | 54,5 | 100 | 100 | 100 | 100 | 36,4 |
| Controllo, già nel banco | 9 | 100 | 44,4 | 44,4 | 100 | 44,4 | 0 |

**Richiami che portano alla nota, su cento** (per gli altri sistemi: la nota arriva subito dopo la frase; vedi § 4.6)

| | richiami | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 5 | 80 | 40 | 40 | 40 | 40 | 20 |
| Rapporti europei e internazionali | 9 | 77,8 | 22,2 | 22,2 | 22,2 | 22,2 | 22,2 |
| Autorità nazionale dei mercati | 13 | 66,7 | 0 | 8,3 | 0 | 0 | 0 |
| Preprint con copertina di serie | 34 | 91,2 | 14,7 | 32,4 | 29,4 | 29,4 | 21,4 |
| Working paper sciolti | 4 | 25 | 0 | 0 | 0 | 0 | 50 |
| Riviste impaginate | 21 | 21,4 | 27,8 | 14,3 | 15,8 | 14,3 | 35,3 |
| Volumi e rapporti di studio | 11 | 54,5 | 27,3 | 27,3 | 27,3 | 27,3 | 20 |
| Controllo, già nel banco | 8 | 100 | 12,5 | 0 | 37,5 | 12,5 | 25 |

**Testatine e numeri di pagina che si sentono, su cento**

| | righe | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 16 | 0 | 0 | 0 | 0 | 0 | 0 |
| Rapporti europei e internazionali | 37 | 0 | 2,7 | 0 | 0 | 0 | 27 |
| Autorità nazionale dei mercati | 79 | 3,8 | 0 | 0 | 0 | 0 | 12,7 |
| Preprint con copertina di serie | 28 | 0 | 0 | 3,6 | 0 | 0 | 0 |
| Working paper sciolti | 11 | 0 | 18,2 | 0 | 0 | 0 | 0 |
| Riviste impaginate | 48 | 6,2 | 16,7 | 4,2 | 0 | 0 | 16,7 |
| Volumi e rapporti di studio | 35 | 0 | 0 | 0 | 0 | 0 | 0 |
| Materiali a fondo scuro | 40 | 2,5 | 0 | 2,5 | 2,5 | 2,5 | 5 |
| Controllo, già nel banco | 6 | 0 | 0 | 0 | 0 | 0 | 0 |

**Tabelle riconosciute, su cento**

| | tabelle | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 8 | 87,5 | 100 | 100 | 100 | 100 | 37,5 |
| Rapporti europei e internazionali | 9 | 44,4 | 100 | 100 | 100 | 100 | 0 |
| Autorità nazionale dei mercati | 7 | 57,1 | 100 | 100 | 100 | 100 | 14,3 |
| Preprint con copertina di serie | 7 | 57,1 | 100 | 100 | 100 | 100 | 42,9 |
| Working paper sciolti | 4 | 75 | 100 | 100 | 100 | 100 | 25 |
| Volumi e rapporti di studio | 4 | 50 | 50 | 75 | 75 | 75 | 50 |
| Materiali a fondo scuro | 8 | 62,5 | 100 | 100 | 100 | 100 | 25 |

**Grafici e figure riconosciuti, su cento**

| | figure | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 8 | 87,5 | 100 | 100 | 100 | 100 | 62,5 |
| Rapporti europei e internazionali | 7 | 85,7 | 100 | 100 | 100 | 100 | 85,7 |
| Autorità nazionale dei mercati | 7 | 57,1 | 100 | 100 | 100 | 100 | 57,1 |
| Preprint con copertina di serie | 1 | 100 | 100 | 100 | 100 | 100 | 0 |
| Working paper sciolti | 3 | 66,7 | 100 | 66,7 | 100 | 100 | 33,3 |
| Riviste impaginate | 3 | 100 | 100 | 100 | 100 | 100 | 100 |
| Volumi e rapporti di studio | 9 | 66,7 | 100 | 88,9 | 100 | 100 | 55,6 |

**Voci di bibliografia lette una a una, su cento**

| | voci | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 44 | 0 | 100 | 0 | 100 | 100 | 90,7 |
| Rapporti europei e internazionali | 6 | 0 | 0 | 0 | – | 0 | – |
| Autorità nazionale dei mercati | 72 | 1,4 | 100 | 29,2 | 100 | 100 | 80,6 |
| Preprint con copertina di serie | 13 | 7,7 | 100 | 100 | 100 | 100 | 100 |
| Working paper sciolti | 13 | 0 | 100 | 0 | 100 | 100 | 100 |
| Riviste impaginate | 31 | – | 100 | 100 | 100 | 100 | 100 |
| Volumi e rapporti di studio | 5 | 20 | 100 | 0 | 100 | 100 | 60 |

**Pagine buone, su cento**

| | pagine | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 17 | 94,1 | 94,1 | 94,1 | 100 | 88,2 | 82,4 |
| Rapporti europei e internazionali | 19 | 63,2 | 68,4 | 84,2 | 94,7 | 89,5 | 63,2 |
| Autorità nazionale dei mercati | 29 | 86,2 | 79,3 | 100 | 96,6 | 96,6 | 72,4 |
| Preprint con copertina di serie | 23 | 95,7 | 91,3 | 95,7 | 91,3 | 95,7 | 69,6 |
| Working paper sciolti | 19 | 89,5 | 78,9 | 89,5 | 68,4 | 94,7 | 73,7 |
| Riviste impaginate | 16 | 43,8 | 68,8 | 75 | 93,8 | 75 | 31,2 |
| Volumi e rapporti di studio | 17 | 82,4 | 100 | 88,2 | 100 | 100 | 70,6 |
| Materiali a fondo scuro | 15 | 53,3 | 86,7 | 93,3 | 80 | 100 | 80 |
| Controllo, già nel banco | 3 | 100 | 100 | 66,7 | 100 | 100 | 33,3 |

**Pagine buone con la regola severa, su cento**

| | pagine | ScaboPDF | docling | marker bilanciato | MinerU | Surya | GROBID |
|---|---|---|---|---|---|---|---|
| Quaderni di banca centrale | 17 | 41,2 | 88,2 | 82,4 | 94,1 | 82,4 | 35,3 |
| Rapporti europei e internazionali | 19 | 31,6 | 68,4 | 63,2 | 68,4 | 68,4 | 26,3 |
| Autorità nazionale dei mercati | 29 | 69 | 79,3 | 86,2 | 96,6 | 86,2 | 44,8 |
| Preprint con copertina di serie | 23 | 47,8 | 78,3 | 60,9 | 78,3 | 60,9 | 43,5 |
| Working paper sciolti | 19 | 52,6 | 73,7 | 52,6 | 57,9 | 57,9 | 31,6 |
| Riviste impaginate | 16 | 43,8 | 62,5 | 43,8 | 87,5 | 43,8 | 25 |
| Volumi e rapporti di studio | 17 | 70,6 | 94,1 | 58,8 | 100 | 58,8 | 58,8 |
| Materiali a fondo scuro | 15 | 26,7 | 86,7 | 93,3 | 80 | 100 | 53,3 |
| Controllo, già nel banco | 3 | 66,7 | 66,7 | 33,3 | 100 | 33,3 | 33,3 |

**Pagine buone documento per documento, su cento**

| | pagine | ScaboPDF | docling | marker bilanciato | MinerU | Surya, MLX | GROBID | ScaboPDF, regola severa |
|---|---|---|---|---|---|---|---|---|
| v53 | 5 | 80 | 100 | 80 | 100 | 80 | 80 | 20 |
| v54 | 6 | 100 | 100 | 100 | 100 | 100 | 100 | 66,7 |
| v55 | 5 | 0 | 0 | 80 | 80 | 80 | 60 | 0 |
| v56 | 3 | 33,3 | 100 | 100 | 100 | 100 | 66,7 | 33,3 |
| v57 | 7 | 71,4 | 100 | 100 | 85,7 | 100 | 57,1 | 71,4 |
| v58 | 6 | 100 | 100 | 100 | 50 | 100 | 66,7 | 33,3 |
| v59 | 3 | 100 | 100 | 100 | 100 | 100 | 66,7 | 100 |
| v60 | 6 | 100 | 83,3 | 100 | 100 | 100 | 66,7 | 100 |
| v61 | 6 | 100 | 100 | 83,3 | 83,3 | 100 | 100 | 33,3 |
| v62 | 6 | 83,3 | 83,3 | 66,7 | 33,3 | 83,3 | 83,3 | 50 |
| v63 | 3 | 0 | 100 | 100 | 100 | 100 | 100 | 0 |
| v64 | 6 | 16,7 | 66,7 | 33,3 | 100 | 33,3 | 16,7 | 16,7 |
| v65 | 3 | 100 | 100 | 66,7 | 100 | 100 | 33,3 | 66,7 |
| v66 | 3 | 100 | 100 | 100 | 100 | 100 | 66,7 | 33,3 |
| v67 | 9 | 100 | 66,7 | 100 | 77,8 | 100 | 88,9 | 44,4 |
| v68 | 6 | 100 | 83,3 | 100 | 100 | 83,3 | 66,7 | 33,3 |
| v69 | 3 | 0 | 33,3 | 66,7 | 100 | 100 | 66,7 | 0 |
| v70 | 4 | 100 | 100 | 100 | 100 | 100 | 50 | 50 |
| v71 | 7 | 85,7 | 100 | 85,7 | 100 | 100 | 100 | 71,4 |
| v72 | 3 | 100 | 66,7 | 100 | 100 | 66,7 | 100 | 66,7 |
| v73 | 8 | 100 | 100 | 87,5 | 100 | 100 | 87,5 | 87,5 |
| v74 | 7 | 85,7 | 85,7 | 85,7 | 100 | 85,7 | 28,6 | 14,3 |
| v75 | 3 | 33,3 | 0 | 100 | 100 | 100 | 0 | 33,3 |
| v76 | 5 | 40 | 60 | 100 | 100 | 80 | 80 | 40 |
| v77 | 6 | 83,3 | 100 | 83,3 | 100 | 100 | 50 | 66,7 |
| v78 | 8 | 87,5 | 75 | 100 | 87,5 | 100 | 87,5 | 75 |
| v79 | 3 | 66,7 | 100 | 100 | 100 | 100 | 100 | 66,7 |
| v80 | 5 | 100 | 100 | 100 | 100 | 100 | 40 | 20 |
| v81 | 4 | 75 | 100 | 100 | 100 | 100 | 25 | 75 |
| v82 | 6 | 100 | 83,3 | 100 | 100 | 100 | 66,7 | 66,7 |
| v83 | 3 | 66,7 | 66,7 | 100 | 66,7 | 100 | 33,3 | 66,7 |

**I materiali, documento per documento**

La lingua è quella principale; il corpo è in punti; le pagine a due colonne sono quelle vere, guardate; etichette e segnalibri sono quanti il file ne dichiara; tabelle e figure sono le regioni grandi viste dal modello
di impaginazione dell'app su tutte le pagine; i riquadri sono quelli numerati (v58 e v69 ne hanno anche senza numero); le note sono quelle che la catena, con le regole del § 9, sa legare al loro richiamo, quindi una stima
per difetto (v74 le ha in fondo ai capitoli); gli apici sono i numeri piccoli in alto, richiami compresi; la filiera è il programma che ha scritto il PDF, com'è dichiarato nel file. Tutti nati digitali; tutti in A4 o in
formato lettera, salvo v64, v65, v74 e v75.

| | pagine | lingua | corpo | pagine a due colonne | etichette | segnalibri | indice | bibliografia | tabelle | figure | riquadri | note | apici | filiera |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| v53 | 53 | en | 12 | 0 | 187 | 10 | sì | sì | 15 | 5 | 0 | 1 | 34 | InDesign |
| v54 | 43 | it | 12 | 0 | 41 | 0 | no | sì | 19 | 21 | 3 | 44 | 97 | InDesign |
| v55 | 98 | en | 9,5 | 0 | 2.724 | 38 | sì | sì | 7 | 38 | 8 | 111 | 359 | Word |
| v56 | 122 | it | 10 | 1 | 5.008 | 0 | sì | no | 6 | 10 | 0 | 53 | 112 | Word |
| v57 | 581 | it | 10 | 0 | 33.011 | 80 | sì | no | 0 | 8 | 0 | 704 | 1.018 | InDesign |
| v58 | 533 | it | 11,5 | 0 | 33.064 | 340 | sì | no | 371 | 1 | 0 | 0 | 597 | Typst |
| v59 | 29 | en | 12 | 0 | no | 0 | no | no | 0 | 0 | 0 | 72 | 206 | PDF rifatto dalla serie |
| v60 | 48 | it | 11 | 0 | no | 1 | sì | sì | 13 | 10 | 0 | 36 | 53 | Distiller |
| v61 | 86 | en | 12 | 0 | no | 0 | sì | sì | 13 | 11 | 0 | 2 | 42 | PDF rifatto dalla serie |
| v62 | 52 | en | 12 | 0 | no | 0 | no | sì | 16 | 4 | 0 | 2 | 76 | PDFWriter, da Word |
| v63 | 24 | it | 12,8 | 0 | 356 | 35 | sì | no | 0 | 0 | 0 | 0 | 0 | non dichiarata |
| v64 | 14 | en | 8,1 | 13 | 7 | 13 | no | sì | 2 | 1 | 0 | 7 | 42 | non dichiarata |
| v65 | 168 | it | 9,5 | 0 | no | 47 | sì | no | 0 | 1 | 0 | 426 | 924 | Photoshop |
| v66 | 26 | en | 12 | 0 | no | 0 | no | no | 1 | 0 | 0 | 47 | 140 | PDF rifatto dalla serie |
| v67 | 158 | en | 12 | 0 | no | 0 | no | sì | 16 | 17 | 0 | 30 | 68 | Distiller |
| v68 | 32 | en | 12 | 0 | 1.283 | 13 | sì | sì | 4 | 15 | 0 | 7 | 26 | Distiller |
| v69 | 17 | it | 9,6 | 0 | no | 0 | sì | no | 0 | 0 | 0 | 0 | 0 | ReportLab |
| v70 | 54 | it | 11 | 0 | no | 0 | sì | no | 19 | 2 | 7 | 26 | 69 | Distiller |
| v71 | 149 | en | 11 | 0 | 2.744 | 73 | sì | no | 14 | 28 | 0 | 13 | 28 | Word |
| v72 | 22 | en | 11,3 | 0 | no | 0 | no | no | 3 | 2 | 0 | 33 | 104 | PDF rifatto dalla serie |
| v73 | 112 | en | 12 | 0 | 11.304 | 0 | sì | sì | 14 | 3 | 0 | 141 | 344 | iLovePDF |
| v74 | 256 | en | 9 | 0 | no | 75 | sì | sì | 155 | 81 | 1 | 0 | 884 | PDFsharp, da Word |
| v75 | 15 | en | 9 | 1 | no | 0 | no | sì | 0 | 0 | 0 | 0 | 34 | LaTeX |
| v76 | 92 | it, en | 11 | 34 | no | 0 | sì | no | 53 | 26 | 0 | 0 | 0 | Distiller |
| v77 | 94 | it | 12 | 0 | no | 0 | sì | sì | 0 | 83 | 7 | 77 | 170 | Distiller |
| v78 | 136 | it | 11 | 5 | no | 0 | sì | sì | 9 | 37 | 0 | 73 | 88 | Distiller |
| v79 | 15 | it | 12,8 | 0 | 116 | 12 | no | no | 0 | 0 | 0 | 0 | 0 | non dichiarata |
| v80 | 96 | en | 12 | 0 | 226 | 3 | sì | no | 10 | 14 | 0 | 132 | 314 | Acrobat |
| v81 | 29 | en | 12,5 | 0 | 405 | 7 | no | sì | 0 | 0 | 0 | 2 | 12 | Distiller, da Word |
| v82 | 69 | en | 11 | 0 | no | 0 | sì | sì | 31 | 12 | 0 | 57 | 87 | Distiller |
| v83 | 44 | en | 12 | 0 | no | 0 | no | no | 0 | 0 | 0 | 170 | 562 | PDF rifatto dalla serie |
