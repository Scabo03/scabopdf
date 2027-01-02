# Studio: il motore di lettura

> Prima parte del giro di studio «il motore di lettura e le piattaforme» (2 gennaio 2027, da main `6513ff9d`, build 83 per iPhone e iPad e 19 per il Mac). La seconda è [`STUDIO_PIATTAFORME.md`](STUDIO_PIATTAFORME.md). Il codice delle app non è cambiato: il prototipo
> vive nel laboratorio (`giro_motore_piattaforme_20270102_6513ff9`), su un ramo locale.
> **Solo numeri e descrizioni**: nessun testo dei libri, nessun titolo. I numeri sono **campo** (misurati nel giro) salvo dove è scritto **fonte**, **dedotto** o **non verificato**. «Volumi» vuol dire i 52 del banco, v01-v52; «finanza» i 31 documenti v53-v83.
>
> **Pagina buona**, con le definizioni di [`BANCO_FINANZA.md`](BANCO_FINANZA.md) § 2. Regola *di base*: il testo c'è tutto, nell'ordine giusto, senza frasi spezzate né cose estranee in mezzo. Regola *mite*: in più, titoli e note sono riconosciuti, e niente è chiamato titolo o nota
> senza esserlo. Regola *severa*: contano anche le note lette lontano e le frasi tagliate al cambio di pagina. Tre numeri in fila sono sempre in quest'ordine.

## 1. In breve

**Sì: il motore nuovo si fa.** È un modello d'impaginazione aperto (PP-DocLayoutV4, licenza Apache 2.0), convertito per i dispositivi Apple, che guarda ogni pagina e dice che cos'è ogni pezzo e in che ordine si legge. Non scrive mai testo: le parole restano quelle
del PDF. I nove criteri, scritti prima di vedere i risultati, sono tutti rispettati (§ 6).

- **Articoli, rapporti e dispense di finanza**: sulle pagine di controllo, misurate una volta sola, quelle buone passano **da 49 a 55 su 58**; le difettose da nove a tre. Su tutte le 216 pagine, da 85,2 a 94,4 per cento.
- **Libri di diritto**: le pagine buone quasi non si muovono, da 44 a 45 su 52 nel controllo e da 90 a 92 su 104 in tutto. Cambia un'altra cosa, **chi è titolo, chi è nota, chi è testo**: nei volumi interi un quarto di titoli in più, che entrano nell'indice e nel rotore, e i riquadri che
  l'app teneva per note tornano testo.
- **Alla cieca**, su pagine cambiate prese a caso e mai viste prima: nei libri di diritto 49 migliori, nessuna peggiore, 6 pari e 5 sbagliate in tutte e due le letture; in finanza 24 migliori, 3 peggiori di poco, 3 pari.
- **Senza il modello l'app legge esattamente come oggi**, byte per byte, su tutti gli 83 documenti. È la via per tornare indietro.

**Che cosa vuol dire per un manuale di mille pagine.** Oggi circa 18 pagine hanno un difetto serio: una riga persa o una frase spezzata. Altre 73 hanno una frase o una nota tagliata al cambio di pagina, e 181 qualcosa col ruolo sbagliato, di solito un titolo mancato o al livello
sbagliato. Col motore nuovo le prime restano quasi uguali, 17; le seconde scendono a 22, le terze a 131. **Le pagine senza nessun difetto passano da 596 a 676.** Il verso è sicuro, la misura no: più di metà del guadagno viene da una pagina sola del campione (§ 2).

**Quanto manca al 98 per cento** (§ 8). Nei manuali, con la regola di base, ci siamo già: 98,2 per cento, ma con due pagine per volume l'intervallo va da 95,6 a 100. In finanza mancano otto pagine su 216, e quasi nessuna dipende dal modello. I tre codici del banco sono un'altra
storia: due pagine buone su sei.

**Tutto è misurato su libri che il progetto conosce.** Il controllo è fatto di pagine nuove degli stessi 83 documenti, non di libri nuovi. Che il guadagno valga allo stesso modo su un editore mai visto è **non verificato** (§ 10).

## 2. Dove siamo sui libri di diritto

**Il riferimento.** Due pagine a caso per ciascuno dei 52 volumi, una di lavoro e una di controllo: 104 pagine lette da otto lettori che non avevano visto nessuna uscita dell'app, 24 rilette da capo da altri due (ruoli uguali in 1.200 righe su 1.200, ordine in 885 coppie
su 885). I lettori sono tutti lo stesso modello di linguaggio con la stessa guida: l'accordo dice che la lettura è ripetibile, non che sia giusta. Sigillato prima della prima misura. Le regole del prototipo sono nate guardando la metà di lavoro; il controllo si è misurato una
volta, a prototipo chiuso.

| volumi, app di oggi | base | mite | severa |
| --- | --- | --- | --- |
| lavoro, 52 pagine | 46 = 88,5 % [77-95] | 46 | 34 |
| controllo, 52 pagine | 44 = 84,6 % [72-92] | 42 | 35 |
| tutte, 104 | 90 = 86,5 % [79-92] | 88 = 84,6 % | 69 = 66,3 % |

**Pesando ogni volume per le sue pagine** serve dividere. I tre codici (v04-v06) fanno da soli 6.649 pagine su 21.940, e delle loro sei pagine due sono buone: con sei pagine non si può dire quanto valgono, e tirano la media generale a 75 per cento con un intervallo che va da
55 a 97. Gli altri 49 volumi danno il numero che conta per un manuale. Ogni pagina sta in una riga sola, quella del suo difetto più grave:

| su mille pagine di un manuale (98 pagine, 49 volumi) | oggi | prototipo |
| --- | --- | --- |
| testo perso | 14 | 14 |
| ordine sbagliato | 0 | 0 |
| frase spezzata | 4 | 4 |
| **somma dei difetti seri** | **18** [0-44] | **17** [0-44] |
| frase o nota tagliata al cambio di pagina | 73 [0-205] | 22 [0-72] |
| ruolo sbagliato (titolo, nota o testo) | 181 [64-326] | 131 [25-262] |
| solo una nota lunga letta lontano dal richiamo, che è una scelta (LAYER2 § 7.3) | 132 [49-245] | 154 [56-283] |
| **nessun difetto** | **596** [426-752] | **676** [500-820] |

**Due avvertenze su questa tabella.** *La prima*: due pagine che il metro boccia sono lette bene, guardate sulla pagina (v03 p. 609, dove il capoverso comincia cinque pagine prima, e v27 p. 212), e qui contano come buone. Senza questa correzione i difetti seri sarebbero 57 [5-137] in
tutte e due le letture, e le pagine senza difetti 557 e 637. *La seconda*: la differenza di 80 pagine ha un intervallo fra 0 e 211. Cambiano classe otto pagine su 98, e 49 di quegli 80 punti vengono da una sola (v30 p. 1023, che pesa molto perché il volume ha 1.559 pagine).

**Che cos'è un ruolo sbagliato, e quanto si sente.** Delle 181 pagine, 131 hanno un titolo mancato o al livello sbagliato (col prototipo 90), 70 del testo che l'app tiene per nota (16), 48 delle note lette come testo (48, quasi tutte di v24); una pagina può averne due. Il
secondo caso oggi **si vede ma non si sente**: quando una «nota» non ha un numero in testa, l'app la legge al suo posto senza dire «Nota».

**Le glosse a margine** si contano a parte, perché non si leggono per scelta: nel campione sono 22, oggi se ne leggono tre, col prototipo una.

**Un difetto dell'app di oggi che non si conosceva.** In dieci volumi 36 righe cortissime, l'ultima parola di un capoverso col richiamo della nota, non si sentono in nessun punto del libro (189 lettere in tutto). Il prototipo le legge. L'hanno trovato i lettori alla cieca; si può
curare anche senza modello.

## 3. Perché le pagine non sono buone, e fin dove si può arrivare

**Finanza, 23 pagine di lavoro non buone su 158.** Titoli falsi dentro un capoverso 7 (la frase d'attacco a colori, i nomi d'autore in blu); ordine sbagliato 6; righe vere tolte come testatine perché tornano uguali 5 (etichette di tabella, titoletti ricorrenti);
didascalie chiuse nella figura 2; testo piccolo preso per nota 1; una pagina dell'editore saltata; un testo contato due volte. Per 21 su 23 la cura sta nell'impaginazione, cioè nel guardare la pagina.

**Volumi, 14 pagine non buone su 104.** Un numero o una testatina rimasti nel testo (v02, due volte: il prototipo li cura); tre note lette come testo in una scansione riversata (v31); la riga che dice quale sentenza è, tolta come testatina in tutta una stampa da banca dati (v09, due
volte); un titolo di documento attaccato alla pagina prima (v37); le righe di una nota che l'estrazione mescola (v41); le etichette piccole della prima pagina di una stampa da banca dati (v10); quattro pagine dei codici; i due falsi del metro (v03 e v27). Con la regola severa
cadono altre 19 pagine; le dodici del gruppo di lavoro, guardate una per una, **tutte per la stessa ragione**: una nota lunga letta alla fine della sezione, oltre tremila lettere dopo il richiamo. È la scelta di LAYER2 § 7.3.

**Il tetto.** Ho dato alla catena le regioni, i ruoli e l'ordine del riferimento al posto di quelli del modello, come se il modello fosse perfetto. A parità di condizioni, cioè col testimone sulle sole pagine di lavoro e le regole definitive:

| | modello vero | modello perfetto | perfetto, se decide tutto |
| --- | --- | --- | --- |
| finanza, pagine buone su 158 (oggi 135) | 147 / 140 / 124 | 148 / 141 / 124 | 151 / 144 / 127, una rovinata |
| finanza, titoli giusti su 98 | 87 | 92 | 92 |
| volumi, pagine buone su 52 (oggi 46) | 47 | 48 | – |

**Sulle pagine buone il limite non è più il modello: sono le regole.** Sui ruoli no: un modello perfetto troverebbe qualche titolo in più, e con una versione precedente delle regole trovava tutte le 118 note della finanza e 69 su 70 nei volumi, contro 105 e 61 del prototipo. Lì c'è
ancora da prendere, e dipende dal modello e dalle regole insieme.

**Quanto è merito del modello.** Per 9 di quelle 21 pagine di finanza basterebbe anche una regola tipografica, senza guardare la pagina (`BANCO_FINANZA.md` § 9.1 ne ha di simili), e 8 delle 14 pagine ricuperate sono di quel tipo. Le regole da sole, senza nessun modello, **non le ho
misurate**. Ho misurato che cosa danno le stesse regole con le regioni di Heron, che l'app ha già: 140 pagine buone, due rovinate e il doppio di note false. Il modello conta, e non basta uno qualunque.

## 4. I modelli

**Il candidato del brief è cambiato.** MinerU 4.5.4 non usa più PP-DocLayoutV2: usa **PP-DocLayoutV4**, con gli stessi pesi che PaddlePaddle pubblica (stessa impronta SHA-256), licenza Apache 2.0 (fonte: schede su Hugging Face, revisione `129c3f7aa406`).

| da solo, sulle pagine di lavoro (fra parentesi i volumi) | PP-DocLayoutV4 | V3 | V2 | Heron (nell'app) | egret-large |
| --- | --- | --- | --- | --- | --- |
| ordine perfetto, su 143 pagine di finanza | 130 | 130 | 124 | 108 | 112 |
| a due colonne, su 11 | 8 | 8 | 8 | 1 | 1 |
| ordine perfetto, su 52 pagine dei volumi | 52 | 51 su 51 | 52 | 49 | 48 |
| titoli trovati / giusti | 74 / 69 (67 / 80) | 76 / 79 (57 / 74) | 72 / 71 (60 / 75) | 88 / 58 (67 / 77) | 86 / 59 (70 / 70) |
| note trovate / giuste | 89 / 98 (79 / 100) | 92 / 98 (82 / 99) | 94 / 98 (88 / 100) | 79 / 97 (76 / 100) | 80 / 96 (78 / 100) |
| testatine e numeri di pagina trovati / giusti | 96 / 96 (93 / 97) | 96 / 95 (95 / 97) | 94 / 94 (95 / 94) | 93 / 96 (90 / 99) | 91 / 96 (88 / 99) |
| glosse a margine trovate (volumi) | 67 | 67 | 67 | 0 | 0 |
| peso dei pesi ufficiali | 138 MB | 133 MB | 215 MB | 172 MB | 125 MB |
| **nella catena, con le regole definitive**: finanza, pagine buone su 158 (oggi 135 / 127 / 115) | **147 / 140 / 124** | **147 / 140 / 124** | 145 / 138 / 122 | 140 / 133 / 118 | – |
| pagine rovinate | 0 | 0 | 0 | 2 | – |

Le quote sono righe su cento. Heron ed egret non danno un ordine: qui è quello geometrico. **L'ordine è in parte del modello e in parte di MinerU**: gli stessi pesi, da soli, leggono giuste 8 pagine a due colonne su 11; MinerU, con le sue regole intorno, 11. Nel prototipo le
pagine a due colonne buone passano da 4 a 8 su 11, ma una sola di quelle quattro aveva l'ordine sbagliato: due avevano titoli falsi dentro un capoverso, una del testo tolto. Le tre che restano hanno ancora l'ordine sbagliato (una copertina e due pagine di v64): **sulle colonne il motore nuovo guadagna poco**.

**La scelta è V4, di misura.** Nell'ordine vale quanto V3; in finanza V3 è un po' meglio su titoli e note, nei volumi V4 trova più titoli; ed è il più recente, con i pesi aggiornati a dicembre (fonte). **Il guadagno non dipende da un modello solo**: le regole sono nate guardando V4, e con V3 danno
altrettante pagine buone. Se domani V4 non andasse più bene si cambia senza riscriverle.

**Un modello solo per tutto?** Oggi Heron trova le tabelle e le figure. Provato V4 anche per quelle: le stesse pagine buone con la regola di base, e nel controllo della finanza qualcosa di meglio con le altre due (55, 55 e 49 contro 55, 54 e 46). Ma sui volumi interi, nelle 31
pagine dove le due scelte si dividono, guardate una per una, V4 trova 17 tabelle vere che oggi mancano, ne inventa 8 (riquadri di testo su fondo grigio, pagine di sommario) e non vede 5 cose vere (fotografie, tabelle dentro un riquadro). **Nel primo giro restano tutti e due**; togliere
Heron, che pesa 164 MB, è un passo dopo, con regole sue per i riquadri.

## 5. Il prototipo

### 5.1 Com'è fatto

Il modello guarda l'immagine della pagina e consegna un elenco di regioni: che cos'è, quanto è sicuro, in che posto si legge. È un **testimone**: nessuna lettera passa da lui. La parte che decide è in Swift, sopra la catena vera (un file nuovo, `LayoutWitness.swift`, e un
centinaio di righe negli agganci), e lavora **dopo** la catena: testatine, profilo del documento, indici e sommari si calcolano sulla pagina com'è oggi, e il testimone interviene soltanto su che cosa si legge, con che ruolo e in che ordine. Dove tace, la lettura è quella di oggi.

Tre gradi, sulle pagine di lavoro della finanza (oggi 135 pagine buone su 158 e 71 titoli giusti su 98), tutti con le regole definitive:

| grado | che cosa fa | pagine buone | rovinate | titoli giusti | note false |
| --- | --- | --- | --- | --- | --- |
| testimone | interviene solo dove la catena è incerta | 146 | 0 | 71 | 119 |
| guida | decide ruoli e ordine | 149 | 1 | 73 | 34 |
| **di mezzo** | l'ordine e i titoli falsi solo dove la catena è incerta; note, testatine, didascalie e testo piccolo al modello quando è sicuro; i titoli di tutti e due | **149** | **0** | **87** | **34** |

Le regole del grado di mezzo, una per difetto:

- *ordine*: quello del modello, se quello della catena spezza una regione o torna in su nella stessa colonna; non nelle pagine di sommario;
- *titoli falsi*: una riga detta titolo per colore o grassetto che sta dentro un capoverso è testo;
- *testatine*: una riga tolta perché ricorre torna, se il modello di solito la chiama titolo, didascalia o testo; una riga si toglie solo se è un numero di pagina, in testa o in piede, o se ricorre su almeno tre pagine, e mai se è molto più grande del testo o se è il richiamo di una nota;
- *didascalie, fonti, note di tabella*: elementi a sé, che non tagliano una frase aperta;
- *testo piccolo*: torna testo dove quella non è la taglia delle note del documento, o dove sotto il discorso continua;
- *titoli in più*: quelli che il modello vede e nessuna regola della catena ha preso, se hanno l'aspetto, le parole e il posto di un titolo.

Provate una per volta (alla versione 14), la regola dei titoli falsi vale sei pagine, quella delle testatine tre, le altre una ciascuna; i titoli in più non spostano pagine buone, ma sedici titoli giusti su novantotto. Il testimone è spento nei codici, nella Rivista DPC e nelle stampe da banca dati: lì la
catena ha regole sue, e accenderlo su tre codici e una stampa non ha dato niente e ha rovinato una pagina.

### 5.2 Che cosa hanno insegnato i documenti interi

**Il campione di pagine non basta.** Alla versione 8 il prototipo era già a 149 e a 47 pagine buone, senza una pagina rovinata: su quelle pagine sembrava finito. Ce ne sono volute altre ventiquattro; le pagine buone sono scese a 145 mentre si curavano i danni, e poi sono tornate. Tutto
il resto lo hanno trovato i confronti fra le letture **intere**, riga per riga: 13.000 righe di nota diventate testo, metà a ragione (i riquadri di un manuale) e metà a torto; sommari di capitolo e bibliografie disfatti; la riga del copyright che
tornava a leggersi su mille pagine; otto note di una riga sparite; 132 voci d'indice diventate titoli; tabelle di frasi lette mescolando le colonne; un titolo falso in fondo a un libro che spingeva giù di un livello tutti gli altri.

Da qui quattro regole per chi lavorerà sul motore:

1. **nessuna modifica si giudica sulle sole pagine di riferimento.** Servono i conti sui documenti interi, che ora ci sono e girano in due minuti: le lettere (`bilancio_lettere.py`), le frasi rotte e ricucite (`frasi_intere.py`), i livelli dei titoli giudicati con la loro
   numerazione (`livelli_coerenti.py`), i titoli divisi o persi (`danni.py`), le quattro cose di `BANCO_FINANZA.md` § 12 (`quattro_controlli.py`);
2. **il testimone non deve mai entrare nei conti che la catena fa sul documento intero**: testatine, profilo, scala dei livelli. Quasi tutti i danni venivano da lì;
3. **ogni decisione si prende una volta sola per pagina.** Due punti del codice che decidono la stessa cosa per conto loro, prima o poi, decidono diverso;
4. **ogni riga che il testimone toglie si guarda**, tutte, non a campione. Il conto delle lettere dà per spiegato ciò che il testimone ha tolto, e quindi non vede se l'ha tolto a torto. Due perdite vere sono passate di lì (§ 6).

### 5.3 Che cosa cambia nelle letture intere

| documenti interi, oggi → prototipo | volumi (49, senza i codici) | finanza (31) |
| --- | --- | --- |
| documenti la cui lettura cambia | 35 | 30 |
| pagine con almeno un cambiamento | 2.083 su 13.196 | 1.295 su 3.252 |
| titoli | 5.638 → 7.075 (+25 %): 1.446 nuovi, 9 tolti | 3.167 → 3.244: 421 nuovi, 344 tolti |
| titoli di oggi che cambiano livello | 408 (7 %), 399 dei quali perché ora si legge il titolo che li contiene | 62 (2 %) |
| sottotitoli numerati senza il titolo che li contiene | 353 → 24 | 294 → 256 |
| volte in cui l'app dice «Nota» | 14.141 → 14.006 | 3.257 → 3.046 |
| testo tenuto per nota senza dirlo, in lettere | 926.000 → 182.000 | 218.000 → 73.000 |
| frasi con una metà testo e una metà nota | 139 → 43 | 54 → 8 |
| note legate al loro richiamo | 12.523 → 12.708 | 2.274 → 2.304 |
| note a dieci o più pagine dal richiamo | 721 → 725 | **91 → 31** |
| a capo in mezzo a una frase: rotti / ricuciti | 12 / 81 | 8 / 96 |
| note cadute dentro una frase aperta | 19 → 3 | 8 → 3 |

**I titoli in più sono veri, ma non stanno dappertutto.** Guardati uno per uno 67, presi a caso nei volumi alla versione 26: 61 lo sono, sei no (due voci di sommario, due firme, due frasi che aprono un elenco o una citazione). Pesando ogni volume per quanti ne ha, è vero il 98 per cento.
Quasi tre quarti stanno in quattro volumi (v38, v32, v25, v24); 22 volumi su 49 non ne hanno nessuno.

**Il livello è il punto debole.** Dei 61 era giusto in 40, sbagliato in 18, e in tre dalla pagina non si capisce. La versione definitiva ne corregge sette, quasi tutti riquadri messi alla pari del paragrafo che li ospita (ricontati da chi conduce il giro, non da un lettore indipendente).
Pesato, resta sbagliato un titolo nuovo ogni cinque.

**Due difetti del prototipo, da curare nel primo giro.** *In v24* 181 dei titoli nuovi sono la sola scritta «Note», che in quel libro sta sopra le note di ogni pagina. Sentirla serve, perché separa le note dal testo; come titolo riempirebbe l'indice e il rotore. La cura è scritta e provata
(`prototipo/cure_pronte/`), ma tocca una pagina di controllo, e perciò è rimasta fuori. *In v38* un riquadro che passa da una pagina all'altra resta testo per metà e nota per l'altra metà: succede 13 volte, su oltre trecento riquadri, e oggi non succede perché è tutto nota.

## 6. Il giudizio

I criteri sono stati scritti alle 11:06, prima di qualunque lettura con un modello vero (`CRITERI.md` nel laboratorio). I primi cinque vengono dal brief, gli altri quattro li ha aggiunti il giro per essere più severo.

| criterio | esito sulla versione definitiva |
| --- | --- |
| 1. Finanza, controllo: le pagine non buone almeno si dimezzano | **da 9 a 3** su 58 |
| 2. Volumi, controllo: nessuna regola peggiora | 44 → 45, 42 → 43, 35 → 37 su 52 |
| 3. Nessuna pagina buona si perde senza una causa capita | nessuna con la regola di base, nei due banchi, lavoro e controllo. Con la severa una sola (v80 p. 44): caduto un titolo falso che chiudeva la sezione, la nota si sente più in là |
| 4. Volumi interi: nessuna lettera persa | nessuna. In meno 1.604: 1.409 di 203 scritte a margine, che non si leggono per scelta e stanno tutte fuori dalla colonna del testo, e 195 di dieci righe, tutte testatine e numeri di pagina |
| 5. Senza il modello, identico al byte | 332 file su 332 (52 volumi e 31 documenti) |
| 6. Finanza intera: nessuna lettera persa | nessuna. In meno 2.514, tutte di 75 righe di testatine, filigrane e numeri di pagina |
| 7. Sessanta cambiamenti dei volumi guardati sulla pagina: al massimo un peggioramento ogni dieci miglioramenti, e nessuno grave | **49 contro 0**; pari 6, sbagliate tutte e due 5. Nessun testo perso e nessun ordine rotto dal prototipo; nella lettura di oggi, 13 e 2 |
| 8. Le quattro cose di `BANCO_FINANZA.md` § 12 non peggiorano di più del 5 per cento | volumi: note lontane +0,6 %, note legate +1,5 %, elementi lunghi +1,8 %. Finanza: −65,9 %, +1,3 %, −3,4 %. Livelli dei titoli: quelli giusti secondo la loro numerazione da 96,2 a 97,5 per cento sui volumi, da 83,5 a 87,7 in finanza |
| 9. Il giudizio si dà sul controllo, misurato una volta | fatto alle 13:57, a prototipo chiuso |

**La versione definitiva è la 32; il controllo è misurato sulla 29.** Dopo la misura la revisione dello studio e i lettori hanno trovato tre difetti, curati uno per uno con una condizione: la cura entra solo se non cambia nessuna pagina di controllo. Nessuna delle 112 cambia
(le 52 dei volumi e le 60 della finanza, due delle quali senza testo; `controllo_fermo.py`), e la misura resta valida. I tre difetti: il nome dell'autore in testa a un articolo, tolto come testatina perché poi torna in piccolo su ogni pagina (v01); il richiamo di una nota in coda alla prima riga, tolto come numero di pagina (v24); una nota spezzata da un
numero d'articolo andato a capo (v57). **I primi due erano perdite vere**, piccole, e il conto delle lettere non le aveva viste (§ 5.2, regola 4).

**Le pagine, prima e dopo** (base / mite / severa):

| | pagine | oggi | prototipo |
| --- | --- | --- | --- |
| finanza, lavoro | 158 | 135 / 127 / 115 | 149 / 142 / 127 |
| **finanza, controllo** | 58 | 49 / 47 / 41 | **55 / 54 / 46** |
| finanza, tutte | 216 | 184 / 174 / 156 = 85,2 / 80,6 / 72,2 % | 204 / 196 / 173 = **94,4 / 90,7 / 80,1 %** |
| volumi, lavoro | 52 | 46 / 46 / 34 | 47 / 47 / 35 |
| **volumi, controllo** | 52 | 44 / 42 / 35 | **45 / 43 / 37** |
| volumi, tutte | 104 | 90 / 88 / 69 = 86,5 / 84,6 / 66,3 % | 92 / 90 / 72 = **88,5 / 86,5 / 69,2 %** |

Il guadagno sul controllo non è minore di quello sul lavoro: le regole non si sono adattate alle pagine su cui sono nate. Sempre sul controllo della finanza: titoli giusti da 49 a 57 su 72, note false da 27 a 13, e titoli falsi da 2 a 4. **Due riserve.** Le pagine di controllo della
finanza non erano nuove per il progetto: i giri di dicembre le avevano già misurate, e di tre delle sei ricuperate il difetto era già descritto in `BANCO_FINANZA.md` § 4.10. Quelle dei volumi erano nuove per tutti, ma i conti sui documenti interi comprendono anche loro nei totali.

**Alla cieca, anche la finanza**: su 30 pagine cambiate 24 migliori, 3 peggiori, 3 pari. È un rapporto più debole che sui volumi, perché lì ci sono tabelle e colonne di commento: con la soglia del criterio 7, un peggioramento ogni dieci miglioramenti, non passerebbe di poco. Le tre
peggiori lo sono di misura: una nota letta dopo la tabella invece che prima, due voci di un elenco staccate dalle altre, un titolo falso. Un primo giudizio, sulla versione 26, aveva dato 50 contro 3 sui volumi e 24 contro 5 in finanza. Delle otto pagine peggiori di allora la versione definitiva
ne cura cinque; restano v25 p. 78, v34 p. 255 e v74 p. 105.

**La conclusione è un sì**, per tutti i documenti in cui il testimone si accende. Con due limiti da tenere davanti: sui volumi il conto delle pagine buone non si muove, e chi si aspetta quello resterà deluso; e i libri mai visti non li ha provati nessuno.

## 7. Quanto costa

**Il modello convertito** pesa 65 MB, cento meno di Heron. La conversione parte dai pesi ufficiali, con due riscritture che non cambiano i conti (scarto massimo un millesimo). **A mezza precisione il motore neurale sbagliava i riquadri** (130 regioni giuste su 493 nei volumi, 331 su 1.847 in
finanza); a precisione mista sono giuste tutte, sulle 229 pagine di lavoro.

**La pagina disegnata dall'app.** Le misure di questo studio partono da immagini fatte con PDFium. L'app disegna con PDFKit, e le lettere vengono un po' diverse: l'ho provato col modello convertito, sul motore neurale.

| pagina disegnata con PDFKit | regioni uguali a quelle dello studio | pagine buone, finanza e volumi | disegno |
| --- | --- | --- | --- |
| grande (lato lungo 1.600 punti) e poi ridotta a 800 per 800 | 97 % | 148 e 47 | 12 ms |
| direttamente a 800 per 800 | 92-95 % | 148 e 47 | 4 ms |
| a 72 punti per pollice e poi ridotta, come si fa oggi per Heron | 90 % | 147 e 47 | 9 ms |

Con le immagini dello studio, a parità di condizioni, sono 147 e 47: **la qualità non cambia**. Cambiano però pagine singole. Su sette documenti letti per intero (2.449 pagine), con le regioni dello studio e con quelle che avrebbe l'app, 116 pagine si leggono in modo un po' diverso: nessuna
parola persa, e quasi lo stesso numero di titoli e di note. È circa una pagina ogni otto fra quelle che il motore nuovo cambia. Succede dove il modello è quasi alla soglia fra un sì e un no. Nel primo giro la pagina si disegna grande e poi si riduce, **con lo stesso codice su iPad e Mac**.

**Tempi e memoria** su questo Mac (chip M5 Pro, 24 GB, macOS 27.0.1, in carica e fermo), cento pagine di un manuale, tre giri, mediana:

| | motore neurale | scheda grafica | scelta del sistema | memoria al picco |
| --- | --- | --- | --- | --- |
| PP-DocLayoutV4, precisione mista | 40 ms a pagina | **18 ms** | 18 ms | 174 MB, 427 sulla scheda grafica |
| Heron, oggi nell'app | 126 ms | 26 ms | 26 ms | 49 MB, 439 sulla scheda grafica |

**Quanto dura un'importazione.** Un manuale di 919 pagine oggi entra in 21 secondi su questo Mac. Col motore nuovo ce ne metterà da 50 a 70: per mille pagine, da mezzo minuto a un minuto scarso in più (dedotto da tempi misurati: il modello, 12 millesimi a pagina per il disegno, e sei
decimi di secondo in tutto per le regole).

**Sull'iPad del maintainer (chip A14, 4 GB) non è misurato**, e il simulatore non lo può dire. La prova è pronta nel laboratorio (`prova_ipad/LEGGIMI.md`), con le soglie scritte prima: il motore si accende su tutte le pagine se ne guarda una in meno di 300 millesimi, con meno di
600 MB, e con le stesse regioni del Mac; fra 300 e mille, solo sulle pagine incerte; oltre resta spento, e l'iPad legge come oggi. A 300 millesimi, mille pagine sono cinque minuti in più.

## 8. Quanto manca al 98 per cento

**Nei manuali, con la regola di base, il 98 per cento c'è già**: 18 pagine su mille con un difetto serio vuol dire 98,2 per cento. Ma è una stima su 98 pagine, e l'intervallo va da 95,6 a 100: per dirlo con sicurezza ne servirebbero qualche centinaio. Quello che resta, e che la
regola di base non conta, è altro: su mille pagine 131 con un ruolo sbagliato, quasi sempre un titolo, e 22 tagliate al cambio di pagina, anche col motore nuovo. I difetti seri che restano stanno ognuno in un tipo di libro: la riga della sentenza nelle stampe da banca dati, un titolo incollato alla pagina prima, le
scansioni riversate, le note che l'estrazione mescola. E un volume intero, v24, ha tutte le note lette come testo, perché sono stampate grandi come il testo: non le vede nemmeno il modello, ma la scritta «Note» che le apre su 182 pagine basta a riconoscerle. **Nessuno chiede un modello più grande.**

**In finanza** le pagine non buone sono 12 su 216; per il 98 per cento devono essere quattro. Una per una: quattro sono copertine, colophon o prime pagine di un articolo, dove l'ordine giusto è quasi un'opinione; una è la pagina dell'editore, che l'app salta per scelta; una
ha due righe che l'estrazione spezza in parole sciolte; una ha le note di una tabella contate due volte; una mette le etichette di una bibliografia dal lato sbagliato; quattro hanno una riga incollata, una frase rotta o un blocco fuori posto. Un modello perfetto ne
salverebbe due o tre (§ 3). **La cura che rende di più è una regola sola per le prime pagine**: titolo, autori, sommario, testo.

**Nei codici** il modello non serve: hanno regole loro, e sei pagine non bastano nemmeno a dire quanto siano letti bene. Ci vuole un campione fatto apposta, di una trentina di pagine.

**Con la regola severa** il 98 per cento non è raggiungibile con il prodotto com'è, perché conta come difetto una nota lunga letta a fine sezione, che è una scelta.

## 9. Che cosa fare, e in che ordine

### 9.1 La sequenza proposta

1. **Il motore nuovo dentro le app** (§ 9.2). È il solo giro che si sente leggendo, e per questo viene prima. Finisce con due build interne su TestFlight, la seconda da provare a orecchio.
2. **Le cure dei difetti che restano**, quasi tutte tipografiche (§ 8), e i tre codici. Insieme, il passo da due modelli a uno.
3. **Il riordino del repo** (`STUDIO_PIATTAFORME.md` § 3.3): i cinque pacchetti comuni in `app/comune`, la parte sullo schema di `CLAUDE.md` dentro `pipeline/`. Un giro breve, che non si sente e non si vede.
4. **L'app per iPhone e iPad sull'App Store** (`STUDIO_PIATTAFORME.md` § 8).
5. **Il Mac**: la scelta fra store e GitHub, poi la pubblicazione.

Il primo viene prima del riordino perché il riordino sposta gli stessi file che il primo cambia: fatti insieme, nessuno dei due si potrebbe annullare da solo.

### 9.2 Il primo giro, pronto da lanciare

**Perimetro.** Le due app guardano ogni pagina di un PDF col testo con il modello d'impaginazione nuovo, e le regole del prototipo decidono che cosa cambia nella lettura. Dove il modello non può girare, la lettura è quella di oggi. Non cambiano: le scansioni, i
testi normativi, gli EPUB, i codici, la Rivista DPC, le stampe da banca dati; le tabelle e le figure, che restano a Heron; l'aspetto delle app; VoiceOver, i rotori, le azioni.

**I passi, ognuno annullabile da solo.**

1. **`library.json`** (`STUDIO_PIATTAFORME.md` § 6), da sola e per prima: è piccola, non c'entra col motore, e protegge i libri prima di una build che li fa rileggere.
2. **La decodifica in Swift**, provata da sola contro le regioni del laboratorio.
3. **Le regole, a modello spento**: le reti devono restare verdi senza toccare niente.
4. **Il motore acceso sul Mac**, e si rifanno le misure di questo studio.
5. **Prima build interna, col motore spento sull'iPad** e la sola voce che lo misura: il maintainer la tocca e manda i numeri.
6. **Seconda build interna, col motore acceso** dove le soglie del § 7 lo permettono. Ogni build si carica solo con la conferma del maintainer.

**I file.**

| che cosa | dove | da dove viene |
| --- | --- | --- |
| il modello convertito, 65 MB, e la sua nota di licenza | `app/ios/ScaboPageStructure/Sources/ScaboPageStructure/Resources/`; `Package.swift` lo dichiara; `.gitattributes` oggi mette in Git LFS solo il file di Heron, e vuole una riga in più | `coreml/PPDocLayoutV4_misto.mlmodelc` del laboratorio, con la ricetta (`converti_v4.py`) e le impronte |
| la pagina disegnata grande e ridotta a 800 per 800, e la chiamata al modello | `PPDocLayoutModel.swift`, nuovo, accanto a `HeronLayoutModel.swift` | il disegno è provato (`DisegnaPagine.swift`, modo «grande») |
| la decodifica di riquadri e ordine | nello stesso file | da portare da transformers, licenza Apache 2.0 (`image_processing_pp_doclayout_v4.py`: la scelta delle regioni, `_quad_to_corners`, `_decode_reading_order` e i suoi cinque aiuti sui grafi), 290 righe di Python |
| il giro su tutte le pagine, con la guardia della memoria, l'annullamento e l'avanzamento | `LayoutWitnessDetector.swift`, nuovo, in `ScaboChain` | `VisualRegionDetector.swift`: stesse soglie (600 MB liberi per caricare, 250 a pagina), stessi motivi, stessa proposta di riprovare più avanti; anche le pagine girate si escludono come lì |
| le regole | `LayoutWitness.swift`, nuovo, in `ScaboCore`, 838 righe | il prototipo, intero; più le due cure del § 5.3, la scritta «Note» (pronta) e il riquadro che passa da una pagina all'altra (da scrivere) |
| gli agganci | dieci file di ScaboCore e ScaboChain (`GenericPlugin`, `ManualLevels`, `PdfExtraction`, `VisualResourceIsolation`, `ProcessingChain`, `Granularity`, `SchemaTypes`, `LineSummary`, `ContentModel`, `BuildSegments`), circa 110 righe; e `Taxonomy.swift`, dove è scritto che la categoria «senza nome» non si usa mai, mentre qui la portano didascalie e fonti | il prototipo |
| chi lo accende | `DocumentProcessor.swift` (iPhone e iPad), `MacProcessor.swift` e `scabomac-officina/main.swift` (Mac) | il Mac dal prototipo, l'iPad nuovo |
| l'offerta di rileggere i libri | `CureOffer.swift` e `CureInvariance.swift`, in `ScaboChain` | com'è oggi per ogni cura: si offre, non si impone, e non ai libri che si sa che non cambiano. Le durate che l'offerta dice («uno o due minuti») vanno rifatte con quelle vere |
| la misura sull'iPad vero | una voce nuova nelle Impostazioni dell'iPad, solo nelle build interne; sul Mac c'è già «Per chi sviluppa ScaboPDF» | `MisuraModello.swift` del laboratorio, che gira già uguale sul Mac |
| `library.json` | `LibraryService.swift`, in `ScaboChain` | nuovo: prima di scrivere si mette da parte il file che non si è riusciti a leggere, e lo si dice |

I campi nuovi sui nodi e sui segmenti sono interni: non entrano nella cache né nello schema.

**Le verifiche.**

- **Senza modello, identico al byte**: 52 volumi e 31 documenti di finanza, com'è oggi. È la condizione per andare avanti.
- **La decodifica**: sulla stessa immagine, tutte le regioni uguali a quelle del laboratorio, etichetta, riquadro, ordine e sicurezza.
- **La pagina disegnata dall'app**: almeno il 95 per cento delle regioni uguali a quelle di questo studio (qui il 97), e le stesse pagine buone. Fra iPad e Mac, con lo stesso disegno, almeno il 99, guardando anche la **sicurezza**: è quella che fa passare una riga da un lato all'altro
  di una soglia.
- **Le pagine buone**: le stesse di questo studio, sui due banchi, con gli stessi comandi (§ 10). Il controllo non si riguarda: è già stato usato.
- **I documenti interi**: nessuna lettera senza spiegazione, e **ogni riga tolta guardata**; frasi rotte non più di quelle del prototipo, livelli dei titoli coerenti, i quattro conti di `BANCO_FINANZA.md` § 12. Sono cinque strumenti del laboratorio, e diventano una rete del repo.
- **Libri mai visti**: una decina, con un giudizio alla cieca come quello del § 6. È la prova che qui manca.
- **Le reti della lettura**: quelle che confrontano con una lettura di riferimento diventano due. Una a modello spento, che non cambia; una a modello acceso, con un riferimento nuovo e le differenze dichiarate volume per volume.
- **Le annotazioni**: una libreria finta con segnalibri, sottolineature e punto di lettura sui volumi che cambiano di più, riletta col motore nuovo. Ogni segno resta sul suo testo o finisce fra quelli da ricollocare, mai nel posto sbagliato.
- **Le altre vie di lettura**: Consultazione Rapida e Dottrina Inline col motore acceso, che in questo giro non si sono guardate.
- **Il guasto voluto**: modello che manca, memoria che finisce a metà libro, annullamento a metà, pagina girata.

**I rischi.**

| rischio | che cosa lo contiene |
| --- | --- |
| l'iPad datato è lento o non ha memoria | la guardia che c'è già; la misura sull'iPad del maintainer prima di accenderlo lì (§ 7) |
| il motore neurale sbaglia i riquadri, come è successo qui a mezza precisione | la conversione a precisione mista; il confronto delle regioni sull'apparecchio, che entra nella misura |
| una lettura cambia in peggio su un libro che oggi va bene | l'offerta non si impone; «Torna alla lettura precedente» c'è già; un interruttore solo spegne tutto |
| un libro nuovo, di un editore mai visto, trova una regola che non regge | le regole chiedono sicurezza al modello e tacciono altrove; la prova sui libri mai visti, prima degli esterni |
| iPad e Mac leggono in modo un po' diverso la stessa pagina | stesso modello, stesse regole, stesso disegno, stesso commit; la versione del motore scritta nella cache accanto a quella della catena; e per un libro portato da un apparecchio all'altro vale la lettura che viaggia con lui |

**Come si torna indietro.** Il testimone entra nella catena da un punto solo (`ChainOptions.layoutWitness`): se è vuoto, la lettura è quella di oggi, identica al byte (§ 6). Una riga spegne il motore per tutti, senza toccare altro. Per un libro solo basta
«Torna alla lettura precedente».

**Che cosa noterà il maintainer.** In alcuni manuali, molti titoli in più nel rotore e nell'indice, compresi quelli dei riquadri, con i sottotitoli un livello sotto; qualcuno al livello sbagliato. In altri, quasi niente: in 14 volumi su 49 la lettura non cambia affatto. Le
didascalie in un elemento loro. Negli articoli di finanza, le frasi colorate in testa a un capoverso non spezzano più il discorso. La prima lettura di un libro dura di più. Aprendo l'app dopo l'aggiornamento, l'offerta di rileggere i libri, come dopo ogni cura.

**Che cosa dovrà fare a mano.** Dare, prima, una decina di libri che il progetto non ha mai visto. Dare il via a ciascuna delle due build interne. Con l'iPad in carica, toccare «Misura il modello d'impaginazione» e mandare il foglio di numeri che ne esce: due minuti. Poi ascoltare tre
libri che conosce, venti minuti in tutto: un manuale con i riquadri, uno con i paragrafi numerati, un articolo a due colonne.

### 9.3 Le decisioni di LAYER2 che il motore tocca (proposte, non registrate)

Una nuova, che se il maintainer l'approva si registra con il numero che le tocca (la 62 è proposta in `STUDIO_PIATTAFORME.md` § 9):

> **63. Il motore che guarda la pagina.** L'app legge i PDF col testo guardando anche l'immagine di ogni pagina, con un modello d'impaginazione che sta dentro l'app e non manda niente fuori. Il modello dice che cos'è ogni pezzo e in che ordine si legge; le parole restano quelle
> del PDF. Dove il modello non può girare, l'app legge con le regole di prima, lo dice, e propone di rifare la lettura più avanti. Le didascalie e le fonti stanno in un elemento loro. Ai libri già letti la lettura nuova si offre, non si impone.

E **una da riscrivere, che è una scelta di prodotto**: il § 7.10 vuole i box di approfondimento letti come note lunghe, cioè spostati alla fine del paragrafo numerato, con un'etichetta loro e la lunghezza. **L'app di oggi non lo fa.** Li legge dove sono stampati, senza annunciarli; in un
libro solo, curato apposta (`CURE_MIRATE.md`, studio-B), li annuncia «Riquadro.», sempre al loro posto. Il prototipo li lascia lì e aggiunge il loro titolo ai titoli. Il consiglio è di scriverlo così: il modello non dice dove un riquadro finisce, e spostare un blocco senza esserne sicuri può
portare via del testo; con il titolo nel rotore si salta con un gesto. Il prezzo è che un riquadro può cadere a metà di un paragrafo, com'è sulla pagina. Se annunciarli tutti «Riquadro.», come nel libro curato, si decide meglio dopo averli ascoltati. Il testo proposto:

> **7.10, primo capoverso.** I **box di approfondimento** si leggono dove sono stampati, come testo, e il loro titolo è un titolo, un livello sotto il paragrafo che li ospita. Non sono note e non si spostano. Chi vuole saltarli passa al titolo dopo.

I **casi pratici** dello stesso paragrafo restano nel flusso, com'è scritto; l'etichetta leggera «Caso pratico» non c'è nemmeno oggi, e il loro titolo stampato ora si sente come titolo.

## 10. Come si rifà, che cosa non è verificato, che cosa hanno trovato le revisioni

**Come si rifà.** Tutto sta in `giro_motore_piattaforme_20270102_6513ff9` del laboratorio; `prototipo/LEGGIMI.md` dice dov'è ogni cosa e come si rilancia. Una versione nuova delle regole si costruisce e si misura, con tutti i conti sui documenti interi, in meno di
quattro minuti. I pesi dei modelli, le regioni di ogni pagina (25.893), le letture, i giudizi e le chiavi restano nell'archivio.

**Non verificato.**

- **Libri mai visti.** Il controllo è fatto di pagine nuove dei soliti 83 documenti, e le regole si sono formate anche sui conti dei documenti interi.
- **Le regole da sole**, senza nessun modello: quanto del guadagno darebbero (§ 3).
- **L'iPad vero**: tempi, memoria, regioni, calore.
- **Il sistema 26**: le estrazioni sono del 27. Col 26 le righe possono essere un po' diverse.
- **Consultazione Rapida, Dottrina Inline, le annotazioni** col motore acceso.
- **Il motore dentro le app**: il modello convertito e la pagina disegnata con PDFKit sono provati, ma la decodifica è ancora in Python e le regioni arrivano alla catena da un file.
- **I lettori che hanno giudicato** sono modelli di linguaggio che guardano l'immagine della pagina, non persone che ascoltano. Il giudizio vero è quello dell'orecchio del maintainer.

**Le revisioni.** Una **del codice**, a metà lavoro, ha trovato dodici difetti confrontando i documenti interi, fra cui cinque gravi: tabelle di frasi lette mescolando le colonne, note incollate al testo, l'ordine rimesso su pagine già giuste, numeri di capitolo tolti come numeri di
pagina, testatine di pagine bianche riportate. Undici curati; il dodicesimo, le pagine girate di 180 gradi, non ha casi nei documenti ed è nel piano. Una **di questo studio**, alla fine: «regge con correzioni», diciannove, tutte accolte. Le più pesanti: il conto del manuale di mille pagine, che
metteva le note lontane fra le pagine senza difetti (diceva da 689 a 791); una riga vera persa che lo strumento dava per spiegata; il giudizio alla cieca fatto su una versione precedente, e perciò rifatto; il conflitto col § 7.10 di LAYER2, che la bozza non nominava. Undici lettori alla cieca in
tre riprese, e uno per i titoli, hanno fatto il resto (§ 6 e § 5.3).
