# Il banco del correttore semantico

> Giro «chiusura, misure e correttore», notte del 28-29 novembre 2026. La domanda del maintainer: **un modello locale, usato come giudice e non come
> scrittore, porta verso zero gli errori di lettura senza inventarne?** Gli studi del 2025-2026 sulla correzione degli OCR coi modelli di linguaggio
> dicono che aiutano sui testi rumorosi ma correggono troppo quelli già puliti (fonte: check-up del giro, `diagnosi/checkup_correttore/CHECKUP.md`
> § 6); le nostre letture hanno già pochi errori, quindi il rischio è proprio quello. Codice misurato: la via delle scansioni del Mac della build 5
> (`5ef516d`, stato del laboratorio `20261128_5ef516d_mac4+_regioni`); che le letture della build 6 siano le stesse su queste pagine è *dedotto*
> (l'identità al byte è misurata su 234 letture del banco e degli estratti, BANCO_OCR § 49 e RELEASE_TESTFLIGHT). Laboratorio
> `~/Developer/scabopdf-mac-lab/giro_chiusura_misure_correttore_20261128/`. Etichette: campo, fonte, dedotto, non verificato. Nessun testo dei
> volumi in questo documento: solo numeri e descrizioni. I modelli girano solo sul Mac, senza rete. Revisione indipendente in
> `referto/REVISIONE_PARTE4.md` del laboratorio: le sue correzioni sono dentro.

## In breve

**No** (campo salvo dove detto). Fra le due letture dell'app (GLM, il lettore preimpostato, e quella di Apple), dove discordano su un tratto di riga,
nessuno dei tre modelli locali provati (il modello di Apple del sistema, Qwen3.5-4B, Gemma 4 E4B) porta gli errori verso zero:
1. **La grande maggioranza dei punti in disaccordo non sono letture diverse**: dall'83 all'88 per cento, secondo come si conta, sono differenze
   d'impaginazione fra le due vie, e quasi sempre è una parola spezzata a fine riga, che una lettura tiene intera sulla prima riga e l'altra in due
   pezzi su due righe. Un giudice messo su tutti i disaccordi, così come risponde, peggiorerebbe la lettura: introdurrebbe da 11 a 24 volte gli errori
   che corregge. Un filtro che l'app potrebbe applicare lascia i 723 «dubbi locali», dove per lo più le due letture leggono davvero parole diverse.
2. **Leggono poco il ritaglio, così come gliel'abbiamo dato** (una riga sola, poche decine di token d'immagine): sui dubbi locali scelgono la lettura
   scritta fra sette e otto volte su dieci, quanto chi tiene sempre GLM. Apple e Qwen seguono la posizione delle due letture nel prompt. Con un'immagine più grande (più di mille
   token, una corsa in più) Qwen legge il ritaglio molto meglio: sceglie la lettura scritta nell'85 per cento dei dubbi locali, contro il 76 di chi tiene
   sempre GLM; ma sugli errori del flusso resta sotto il voto, e dove una lettura ha parole che l'altra non ha ne introduce molti (§ 3.4).
3. **Sui dubbi locali i due modelli aperti, nel caso migliore, tolgono da un quarto a quasi quattro decimi degli errori** (con una soglia di fiducia scelta dopo
   aver visto i dati: è un risultato esplorativo); senza soglia, col filtro più stretto, li aumentano o li lasciano; il modello di Apple li aumenta sempre. **Un terzo
   lettore che vota**, senza nessun modello di linguaggio, ne toglie tre quinti (138 → 58). Aggiungere un modello al voto non migliora.
4. **E quei punti pesano poco**: gli errori dei dubbi locali sono fra il 4 e il 6 per cento degli errori di lettura delle stesse pagine. Il grosso
   sono parole perse, che stanno soprattutto in righe lette solo da Apple e non diventano dubbi (*dedotto*, § 3.3).

## 1. Il metodo (gli strumenti scritti prima delle corse dei giudici; ciò che è venuto dopo è detto)

Gli strumenti dei dubbi, della verità e della valutazione e i due giudici sono del 28 novembre sera, prima di ogni corsa sui 4.153 dubbi (campo,
date dei file: 22:52-23:32); la descrizione del metodo qui sotto è scritta il 29 alle 01:21, a giudice di Apple partito e prima dei suoi risultati. Il filtro dei dubbi locali, la verità di riga e le soglie di fiducia vengono dopo i giudizi (§ 3.2, § 3.3): i numeri
che ne dipendono sono **esplorativi**.

**Dove interviene.** Solo dove c'è un dubbio. Il dubbio misurato è il primo dei tre del brief: **i due lettori della via delle scansioni dell'app
discordano** su un punto di una riga. La via GLM dell'app usa la geometria delle righe del lettore di Apple, quindi le due letture di una riga
hanno lo stesso riquadro e si appaiano per riquadro; nel tratto in cui le parole differiscono (al più quattro parole per parte) c'è un dubbio.
La lettura di base è quella di GLM, il lettore preimpostato dell'app (decisione 41: non cambia); l'altra, l'alternativa, viene da Apple. Gli altri due
dubbi del brief, *una parola fuori vocabolario* senza un'altra lettura (non dà al giudice nulla da scegliere) e *un blocco di tipo incerto* (nota,
glossa, titolo, testo: un esperimento a sé), non sono misurati in questo giro (§ 5).

**Che cosa fa.** Sceglie: lettura 1, lettura 2, oppure «nessuna delle due o non sono sicuro», che lascia la base. Non scrive mai testo: la
risposta è vincolata a tre valori (grammatica in llama.cpp, generazione guidata in FoundationModels). **Non tocca mai un numero**: i dubbi in cui
una delle due letture ha una cifra non vanno al giudice e si contano a parte. L'ordine delle due letture nel prompt è estratto a caso, con un seme
fisso (20261128) per ogni file di dubbi (bilanciato: 2.122 e 2.031), contro la preferenza per una posizione, e si misura.

**La verifica sull'immagine.** Il giudice vede il ritaglio della riga dalla scansione (200 punti per pollice, sei punti di margine; in mediana 757 per
66 pixel) insieme alle due letture della riga e al tratto in cui differiscono. Ogni modello si prova anche senza immagine, per misurare quanto conta
vederla.

**La verità** (come fissata prima delle corse; il § 3.2 dice perché da sola non basta). Le pagine del livello B e dell'estensione (scansioni
costruite da PDF col testo): la lettura dell'iPad della stessa pagina, il metro del banco OCR (`globale/uscite/{b,e}/verita/`); le scansioni vere:
la verità trascritta e verificata alla cieca dove c'è (`globale/vere/verita/`). Un dubbio ha la verità se le parole subito prima e subito dopo il
tratto si allineano alla verità della pagina (allineamento della pagina intera, non della riga); allora la verità del tratto è ciò che sta fra le
due, e dice quale lettura è giusta: la base, l'alternativa o nessuna. I dubbi senza verità si contano e si escludono.

**Che cosa si conta.** Per insieme e forma: i dubbi; quante volte ha ragione la base, l'alternativa, nessuna; per ogni giudice gli errori
**corretti** (verità «alternativa», scelta «alternativa»), gli errori **introdotti** (verità «base», scelta «alternativa»), il **saldo**,
separatamente sulle **pagine pulite** (forma pulita del livello B e dell'estensione) e su quelle **rumorose** (forma degradata, scansioni vere).
Per i modelli che danno le probabilità della risposta, la curva al variare della soglia di fiducia per cambiare. Poi tempi (secondi a dubbio, mediana
e 90° percentile), energia a Mac fermo, memoria residente del server a fine corsa (non il picco), peso, licenza.

**La prova alla cieca.** Un giudice nuovo e indipendente (sotto-agente) vede, per un campione fissato prima con un seme, il ritaglio e le due
letture senza sapere quale ha scelto il modello né quale è la base, e dice quale è scritta: controlla la verità del banco sui dubbi.

**Alternative considerate e scartate, col motivo.**
- *Far riscrivere la riga al modello* (correzione generativa): scartata. Gli studi del 2026 trovano che la correzione libera peggiora i testi
  già puliti e che i modelli piccoli aggiungono spiegazioni o errori; un veto sulle modifiche rende più della generazione (fonte: check-up, § 6).
- *Il giudizio sulla pagina intera*: scartato. Il contesto del modello di Apple è di 8.192 token e un'immagine ne consuma molti; e un giudizio
  sulla pagina non si verifica punto per punto.
- *Lo strumento OCR di Vision dentro il modello di Apple*: scartato come giudice, perché rilegge con lo stesso lettore di Apple che è una delle
  due parti in causa.
- *Il voto di maggioranza fra tre lettori senza modello di linguaggio* (Apple, GLM, Xiaomi): non scartato, è il termine di confronto più economico
  (le uscite di Xiaomi ci sono per 4.136 dubbi su 4.153).

## 2. I candidati (check-up del 28 novembre, fonte: `diagnosi/checkup_correttore/CHECKUP.md`)

- **Apple AFM 3 Core Advanced** (FoundationModels, macOS 27): 20 miliardi di parametri sparsi, da 1 a 4 attivi; immagini come allegati; nel
  sistema, niente da scaricare. Su questo Mac è la variante che il giudice ha avuto (campo, registro del giudice); sull'iPad A14 manca (niente
  Apple Intelligence). Il modello denso da 3 miliardi (AFM 3 Core; nell'SDK `.core3`, secondo il check-up) non è stato provato (§ 5).
- **Qwen3.5-4B** (ggml-org, revisione `8d43d974…`, Apache-2.0, vede le immagini, Q8_0 con il proiettore Q8_0, 4,85 GB; impronte LFS verificate all'arrivo),
  con la sorella da 0,8 miliardi per l'iPad (non provata).
- **Gemma 4 E4B** (GGUF QAT Q4_0 ufficiale di Google, revisione `4b4a2c1d…`, licenza apache-2.0 nei metadati, senza accesso con account, 6,15 GB
  col proiettore; impronte LFS verificate all'arrivo; la scheda rimanda anche a un documento di licenza Gemma 4 a parte, non letto: per l'app va letto).
- **Phi-4 mini** (MIT): solo testo e solo i pesi originali, da convertire; in fondo.
- **GLM e Xiaomi come rilettori del ritaglio**: un terzo parere di lettura, non di linguaggio.

I giudici aperti girano in llama-server al tag del motore dell'app (b11429), solo su 127.0.0.1 dentro un recinto senza rete; temperatura 0, una
cifra sola imposta dalla grammatica, ragionamento spento; le probabilità delle tre cifre dalle prime alternative.

## 3. I risultati

### 3.1 I dubbi (campo, 29 novembre 01:14)

**Il campione.** 50 pagine a caso del livello B e 40 dell'estensione (seme fisso per insieme, le stesse nella pulita e nella degradata), più le
scansioni vere con la verità (14 pagine, di cui 13 danno dubbi); `strumenti/correttore/dubbi.py`. Su 9.122 righe appaiate fra le due letture, 4.190
diverse; 5.174 punti di disaccordo, di cui 643 con cifre (esclusi: non si tocca mai un numero), 66 lunghi (più di quattro parole per parte) e 312
senza verità allineabile: **4.153 dubbi al giudice** (livello B pulita 889, degradata 751; estensione pulita 1.248, degradata 1.204; scansioni vere
61). Per 4.136 c'è anche la lettura di Xiaomi (il terzo lettore, voce provvisoria) sullo stesso tratto.

### 3.2 Che cosa sono davvero i dubbi (campo, 29 novembre 03:40-03:54; esplorativo)

**La prova alla cieca della verità.** 40 dubbi estratti col seme 20261129 (`cieca_dubbi.py`), scelti apposta per strati: 20 fra gli «errori
introdotti» dai giudici, 10 in cui la verità dava ragione all'alternativa, 10 a caso fra gli altri. Il giudice indipendente (un sotto-agente della
sessione di lavoro, senza le chiavi né la verità) guarda il ritaglio della riga e le due letture del tratto, in ordine casuale, e dice quale è
scritta. Contro la verità del § 1 **disaccordo in 26 casi su 39** (uno illeggibile), tutti nello stesso verso: la verità dà ragione alla base,
l'immagine mostra l'alternativa. Il motivo: quella verità è il **flusso** della lettura dell'iPad, ciò che si deve sentire (unisce le parole spezzate
a fine riga e toglie testatine e folii), mentre il tratto di una riga è ciò che vi è **scritto**. Il campione non rappresenta tutti i dubbi (è
scelto per strati): su tutti, flusso e riga concordano nel 17 per cento (714 su 4.150).

**La verità di riga**, costruita dopo la prova alla cieca: le parole del PDF col testo da cui la scansione è fatta, dentro il riquadro della riga,
allineate alla riga di base; per la forma degradata il riquadro si riporta all'indietro della rotazione della ricetta (0,4-1 grado attorno al
centro, angolo dal seme del documento: fonte, `globale/strumenti/costruisci_livello_b.py` e `costruisci_estensione_b.py`; il metodo è del revisore);
per le scansioni vere resta la trascrizione, quindi lì flusso e riga coincidono per costruzione. Con la verità di riga ha ragione l'alternativa
(Apple) in 3.459 dubbi, la base (GLM) in 589, nessuna in 102: l'inverso del flusso. Il giudice alla cieca le dà ragione 39 volte su 39, ma è una
convalida fatta dopo e debole: 36 delle 39 erano risposte «Apple», 3 «GLM», nessuna «nessuna».

**Che cosa sono.** La via GLM dell'app distribuisce il suo testo sulle righe di Apple (§ 1): sui tratti di una riga le due vie differiscono soprattutto
per **dove** mettono le parole, non per **quali** parole leggono. Il caso che domina è una parola spezzata a fine riga: GLM la tiene
intera sulla prima riga, Apple la legge in due pezzi, la prima metà in fondo alla prima riga e la seconda all'inizio della riga dopo; ogni parola
spezzata fa così due punti di disaccordo (sulle pagine costruite, dei 1.734 tratti presenti in una lettura sola, 1.613 sono la seconda metà di una
parola spezzata). Folii e richiami numerici non ci sono, perché i dubbi con cifre sono esclusi a monte; sulle scansioni vere i tratti da una parte
sola sono per lo più parole che Apple perde (fonte: revisione, rilievo 2). Quanti sono: il filtro più stretto (sotto) ne mette da parte 3.430 su
4.153 (83 per cento), quello di prima 3.639 (88); le due verità discordano in 3.436 dei 4.089 dubbi delle pagine costruite (84). Scegliere la
versione della riga in quei punti creerebbe doppioni o buchi nel flusso: per l'ascolto la verità giusta resta il flusso, ma solo dove le due vie
leggono davvero parole diverse.

**Il filtro dei dubbi locali**, che l'app potrebbe applicare perché usa solo le due letture. La prima versione (`filtro_locale.py`) scartava la parola
spezzata («a capo»), il tratto che c'è da una parte sola («inserimento») e la parola che una via mette sulla riga accanto («spostamento»), ma
scartava anche letture diverse vere: 74 «a capo» stanno in mezzo alla riga, e 135 «inserimenti» non sono impaginazione (fonte: revisione, rilievo
8). Il filtro più stretto, quello usato da qui in avanti (`conti_referto.py`, dalla prova del revisore): «a capo» solo se il tratto tocca l'inizio o
la fine della riga, «inserimento» solo se è il resto di una parola spezzata sulla riga prima o una parola che l'altra via ha sulla riga accanto.
**Restano 723 dubbi locali** (livello B pulita 228, degradata 138; estensione pulita 145, degradata 156; scansioni vere 56): la base ha ragione in
585, l'alternativa in 108, nessuna delle due in 30, cioè **138 errori della lettura di oggi**. Sulle pagine costruite flusso e riga concordano
nell'86 per cento dei dubbi locali (568 su 664), contro il 2,5 per cento degli altri (85 su 3.425). Col filtro di prima i dubbi locali erano 514,
con 109 errori: i numeri tornano accanto, per il confronto. Anche il filtro più stretto lascia passare un po' d'impaginazione: fra i dubbi locali
delle pagine costruite, 43 hanno il flusso che dà ragione a GLM e la riga che dà ragione ad Apple (36 tratti da una parte sola); pesano poco sul voto
(ci cambia 4 volte) e molto su chi legge bene la riga (Qwen con l'immagine grande ci cambia 30 volte, § 3.4).

### 3.3 I giudici sui dubbi locali (campo; verità del flusso; esplorativo)

Intervalli al 95 per cento: bootstrap appaiato sui dubbi, 4.000 ricampionamenti, seme 20261129 (non tengono conto della scelta della soglia). I rifiuti
del modello di Apple e i dubbi senza la lettura di Xiaomi (13 dei 723, 5 con la base sbagliata) contano come lettura lasciata.

| regola o giudice | corretti | introdotti | errori dopo, su 138 | variazione [intervallo] | col filtro di prima, su 109 |
|---|---|---|---|---|---|
| lasciare sempre la lettura di oggi | 0 | 0 | 138 | — | 109 |
| prendere sempre l'altra | 108 | 585 | 615 | +346 % | 429 |
| **voto del terzo lettore**: si cambia solo se Xiaomi legge come Apple | **103** | **23** | **58** | **−58 % [−68; −47]** | 43 (−61 % [−71; −49]) |
| modello di Apple con l'immagine (10 rifiuti) | 66 | 165 | 237 | +72 % [+46; +104] | 145 (+33 %) |
| modello di Apple senza immagine | 51 | 175 | 262 | +90 % [+64; +123] | 181 (+66 %) |
| Qwen con l'immagine | 79 | 121 | 180 | +30 % [+10; +56] | 110 (+1 %) |
| Qwen con l'immagine, probabilità di cambiare almeno 0,8 | 31 | 10 | 117 | −15 % [−24; −7] | 91 (−17 %) |
| Qwen senza immagine | 77 | 137 | 198 | +44 % [+21; +72] | 128 (+17 %) |
| Qwen senza immagine, almeno 0,7 | 50 | 13 | 101 | −27 % [−36; −17] | 76 (−30 %) |
| Qwen senza immagine, almeno 0,8 | 35 | 2 | 105 | −24 % [−32; −16] | 84 (−23 %) |
| Gemma con l'immagine | 83 | 118 | 173 | +25 % [+4; +51] | 102 (−6 %) |
| Gemma con l'immagine, almeno 0,8 | 61 | 63 | 140 | +1 % [−14; +19] | 84 (−23 %) |
| Gemma senza immagine | 82 | 88 | 144 | +4 % [−13; +25] | 84 (−23 %) |
| Gemma senza immagine, almeno 0,6 | 60 | 28 | 106 | −23 % [−35; −11] | 71 (−35 %) |
| il voto, oppure Qwen senza immagine almeno 0,9 | 103 | 24 | 59 | −57 % | 44 |
| il voto, oppure Qwen senza immagine e Gemma con l'immagine entrambi almeno 0,8 | 105 | 25 | 58 | −58 % | 44 |
| il voto, ma solo se anche Gemma con l'immagine dà almeno 0,5 | 77 | 15 | 76 | −45 % | 60 |
| Qwen con l'immagine grande (almeno 1.024 token; corsa in più, § 3.4) | 86 | 104 | 156 | +13 % [−6; +37] | 78 (−28 % [−43; −12]) |
| Qwen con l'immagine grande, almeno 0,7 | 77 | 74 | 135 | −2 % [−18; +17] | 68 (−38 % [−49; −25]) |
| Qwen con l'immagine grande, almeno 0,95 | 37 | 20 | 121 | −12 % [−22; −2] | 87 (−20 % [−29; −12]) |

**La curva della soglia** (errori dopo, sui 138 del filtro più stretto; fra parentesi sui 109 di quello di prima):

| soglia per cambiare | 0,5 | 0,6 | 0,7 | 0,8 | 0,9 | 0,95 |
|---|---|---|---|---|---|---|
| Qwen con l'immagine | 152 (99) | 132 (89) | 123 (85) | 117 (91) | 129 (101) | 135 (107) |
| Qwen senza immagine | 168 (116) | 117 (83) | 101 (76) | 105 (84) | 128 (102) | 136 (108) |
| Gemma con l'immagine | 163 (98) | 153 (91) | 142 (86) | 140 (84) | 140 (86) | 143 (90) |
| Gemma senza immagine | 116 (72) | 106 (71) | 110 (83) | 113 (85) | 127 (100) | 137 (108) |
| Qwen con l'immagine grande (almeno 1.024 token) | 148 (73) | 142 (73) | 135 (68) | 135 (73) | 133 (83) | 121 (87) |

Che cosa dice. Il voto è il risultato più solido: −58 per cento col filtro più stretto, −61 con quello di prima, e va allo stesso modo sulle pagine
pulite (52 corretti e 9 introdotti) e sulle rumorose (51 e 14). Il modello di Apple peggiora in ogni modo. I due modelli aperti, senza soglia,
peggiorano o pareggiano; con una soglia scelta guardando questa curva, nel caso migliore tolgono un quarto degli errori (Qwen senza immagine a 0,7)
col filtro più stretto e un terzo (Gemma senza immagine a 0,6) con quello di prima, quasi quattro decimi con Qwen a immagine grande a 0,7 (che col
filtro più stretto toglie al più il 12 per cento); Gemma con l'immagine, che col filtro di prima sembrava togliere
un quarto, col filtro più stretto non toglie nulla: quel risultato non regge. Pulite contro rumorose dipende dal filtro: col filtro di prima i modelli vanno un po' meglio sulle rumorose (Gemma
senza immagine −15 per cento sulle pulite, −31 sulle rumorose); col filtro più stretto peggio (Gemma senza immagine −15 e +23, Qwen con l'immagine
grande −29 e +54), soprattutto per i tratti delle scansioni vere in cui Apple perde parole. Il voto va allo stesso modo nei due casi (−63 e −53
col filtro più stretto).

**Posizione e rifiuti.** I modelli seguono la posizione: sui 4.153 dubbi, senza soglia, Apple sceglie la lettura messa per prima nel 71 per cento delle
risposte con l'immagine e nel 76 senza, Qwen quella messa per seconda nel 71 e nell'81; Gemma è più equilibrato (la seconda nel 55 e nel 48 per
cento) e risponde più spesso «nessuna delle due» (46 e 134 volte). Il modello di Apple rifiuta 149 dubbi su 4.153 col suo filtro di sicurezza («May
contain unsafe content»), solo quando ha l'immagine: righe di testo giuridico.

**Quanto pesano.** Sulle 156 pagine del livello B e dell'estensione che hanno dubbi, la lettura di GLM ha 2.508 parole perse, 219 lette male e 53 in
più (34 inventate, 19 storpiate) su 73.806 parole vere: 2.780 errori (metro del banco, campo); a parte, 176 parole che sono testo della pagina ma
che il flusso non ha in quel punto (testatine o doppioni). I 132 dubbi locali di quelle pagine in cui la base sbaglia toccano al più 163 parole, il
6 per cento dei 2.780 errori; col filtro di prima 105 e 116, il 4 per cento (*dedotto* dai due conti). Il grosso sono parole perse, che non diventano
dubbi come li abbiamo definiti: secondo una stima grossolana del revisore, circa due terzi delle parole perse da GLM stanno in righe che legge solo
Apple, che non diventano mai dubbi perché `dubbi.py` appaia solo le righe col riquadro uguale (*dedotto*, fonte: revisione, rilievo 7). Se una regola
per righe intere le recuperi senza danni non è misurato: le stesse righe portano anche parole che GLM ha già altrove sulla pagina.

### 3.4 La valutazione ingenua, su tutti i 4.153 dubbi, e la lettura del ritaglio (campo)

Contando su tutti i dubbi con la verità del flusso, i giudici sembrano disastrosi: Apple con l'immagine 68 corretti e 1.632 introdotti, senza
immagine 53 e 1.106; Qwen con l'immagine 80 e 1.578, senza 78 e 1.601; Gemma con l'immagine 85 e 1.630, senza 83 e 894. Il voto del terzo lettore
corregge 105 e introduce 31. Con la probabilità almeno 0,9 i due modelli aperti senza immagine invece non peggiorano (Qwen 202 → 192, Gemma 202 →
191). Dall'82 al 91 per cento degli «errori introdotti», a seconda del giudice, stanno nei dubbi d'impaginazione (§ 3.2) e sulla riga è scritta
proprio l'alternativa: il conto ingenuo misura insieme la lettura e l'impaginazione. Contando su tutti i dubbi con la verità di riga, l'errore
opposto: prendere sempre la lettura di Apple sembrerebbe ottimo, e romperebbe il flusso. La lezione vale per ogni confronto fra due vie che
impaginano in modo diverso: prima di contare, separare le letture diverse dalle impaginazioni diverse.

**I giudici leggono il ritaglio?** La domanda del prompt era proprio quale delle due letture è scritta nella riga, e la verità di riga dice che cosa
vi è scritto. Sui 4.048 dubbi in cui è scritta una delle due, i giudici con l'immagine scelgono quella scritta nel 50-53 per cento delle risposte
valide (prendere sempre quella di Apple farebbe l'85): sono per lo più pezzi di parola spezzata, e un modello di linguaggio preferisce la parola
intera. Sui dubbi locali, dove le due letture leggono davvero parole diverse (669 in cui è scritta una delle due), con l'immagine Apple sceglie la
lettura scritta nel 72 per cento dei casi, Qwen nel 78, Gemma nell'81; chi tiene sempre GLM fa il 76 (col filtro di prima: 76, 82, 84 contro 78).
Senza immagine: 68, 73, 80. L'immagine, così com'era, aggiunge poco: i ritagli erano piccoli (in mediana 757 per 66 pixel), e la differenza fra i
token del prompt con e senza immagine ha mediana 43 per Qwen su tutti i dubbi (53 sui dubbi locali, da 3 a 241) e 87 per Gemma (83 sui locali), mentre il registro del server di Qwen avverte
che i modelli Qwen-VL vogliono almeno 1.024 token d'immagine (campo).

**Con un'immagine più grande.** Per vedere se è la dimensione, Qwen con l'immagine è stato rifatto sui 723 dubbi locali col server che chiede almeno
1.024 token d'immagine (`--image-min-tokens 1024`, 1.075 token d'immagine in mediana; `strumenti/correttore/qwen_1024.sh`, 29 novembre 05:06-05:24). Così legge
il ritaglio molto meglio: sceglie la lettura scritta nell'85 per cento dei dubbi locali (89 con quelli del filtro di prima), contro il 76 (78) di chi tiene
sempre GLM e il 78 (82) della corsa con l'immagine piccola, e segue meno la posizione (la seconda nel 58 per cento delle risposte). Sugli errori del
flusso, però, il guadagno dipende dall'insieme: coi dubbi locali del filtro di prima toglie il 28 per cento degli errori senza soglia e il 38 a 0,7;
con quelli del filtro più stretto li aumenta del 13 per cento senza soglia e ne toglie al più il 12, a 0,95. Dei 104 errori che introduce senza soglia,
35 sono sulle scansioni vere (31 in tratti dove Apple non ha parole che la trascrizione ha; se stiano dentro il ritaglio non è verificato). Dei 69
sulle pagine costruite, in 30 la riga scritta dà ragione ad Apple: impaginazione che il filtro più stretto non riconosce (§ 3.2), dove il giudice
legge bene la riga ma il flusso vuole l'altra lettura; in 28 a GLM, in 11 a nessuna (*dedotto* il perché). Resta sotto il voto (−58 e −61 per cento), e costa
cinque volte il tempo (§ 3.5).

### 3.5 Tempi, energia, memoria, licenze (campo; riposo dalle 02:52, corse dalle 02:56 alle 04:10)

Energia col metodo degli accumulatori (BANCO_OCR § 47): riposo di 4 minuti prima delle corse (2,8 W), poi accumulatore e conteggio prima e dopo ogni
corsa su tutti i 4.153 dubbi (`uscite/correttore/energia_giudici.tsv`). Gli accumulatori si aggiornano una volta al minuto: le finestre misurate
differiscono dall'orologio di 11-23 secondi, quindi l'energia a dubbio ha un'incertezza di qualche per cento. Il Mac era fermo salvo lavoro leggero
della sessione (App Store Connect e una copia di file alle 02:55; la prova alla cieca, la verità di riga, il filtro e le valutazioni fra le 03:40 e
le 03:54): effetto sotto l'uno per cento (*dedotto*). Il riposo è più basso di quello del BANCO_OCR § 49.2 (4,1-5,2 W): i netti dei giudici e della
lettura con GLM non sono del tutto omogenei.

| giudice | secondi a dubbio, mediana (90° percentile) | potenza lorda | energia netta a dubbio | memoria del server a fine corsa |
|---|---|---|---|---|
| Qwen con l'immagine | 0,31 (0,33) | 57 W | 16,5 J | 15,0 GB residenti |
| Qwen senza immagine | 0,21 (0,22) | 59 W | 12,2 J | non letta |
| Gemma con l'immagine | 0,34 (0,34) | 55 W | 17,3 J | 16,2 GB |
| Gemma senza immagine | 0,21 (0,22) | 54 W | 11,0 J | 15,1 GB |
| Apple con l'immagine / senza | 0,51 (0,58) / 0,30 (0,34) (*non valgono come misura*: il Mac faceva le reti della parte 2) | *non misurata* | — | nel sistema |
| Qwen con l'immagine grande (almeno 1.024 token; 723 dubbi locali; 05:06-05:24, con 45 secondi di una prova del lettore di Apple in mezzo: effetto piccolo) | 1,51 (1,60) | non misurata | non misurata | 14,7 GB |

Con circa quattro dubbi locali a pagina (723 sulle 194 pagine del campione), un giudice costerebbe circa un secondo e 40-65 J a pagina, in più
degli 11,9 s e 686 J della lettura con GLM (BANCO_OCR § 49.2) (*dedotto*). Il voto non chiede un modello di linguaggio ma una terza lettura della
pagina intera: con Xiaomi altri 7,5 s e 371 J a pagina (§ 49.2), più della metà del costo della lettura (*dedotto*). La memoria dei server, 15-16 GB
residenti (`ps`, unità da 1.024 byte), non è quella che servirebbe a un'app (*dedotto*): i pesi sono 4,85 GB (Qwen) e 6,15 (Gemma), e il server teneva
quattro posti da 8.192 token e una cache dei prompt in memoria, che il suo registro mostra piena (scartava le voci più vecchie). Licenze: Qwen3.5-4B
Apache-2.0; Gemma 4 E4B apache-2.0 nei metadati, con un documento di licenza a parte da leggere prima di metterlo in un'app; il modello di Apple è
del sistema (niente da scaricare, solo sui dispositivi con Apple Intelligence: non sull'iPad del 2020).

## 4. La risposta alla domanda

Un modello locale usato come giudice **non** porta gli errori di lettura verso zero. Messo su tutti i disaccordi, così come risponde, ne introduce
molti più di quanti ne tolga. Sui dubbi locali, i due modelli aperti tolgono nel caso migliore da un quarto a quasi quattro decimi degli errori, con
una soglia scelta dopo aver visto i dati, e quello di Apple li aumenta sempre: circa l'uno per cento degli errori della pagina (*dedotto*: 38 errori in meno sui 2.780 delle pagine
costruite, col filtro più stretto). **Il voto di un terzo lettore fa meglio, tre quinti dei dubbi locali, senza modello di linguaggio** (circa il
3 per cento degli errori della pagina: 79 in meno, *dedotto*), al prezzo di una terza lettura della pagina (con Xiaomi, oltre metà del tempo e dell'energia della lettura). La
perdita più grande, le parole perse in righe che legge solo Apple, sta fuori da questo correttore.

*Proposta, che decide il maintainer*: non mettere un giudice di linguaggio nell'app; se si vuole un correttore, provare in laboratorio il voto a tre
lettori dietro il filtro dei dubbi locali, misurato sul flusso della lettura intera (non sui dubbi) e solo per le scansioni lette coi modelli; e,
a parte, guardare le righe che legge solo Apple. *Inclinazione: no al giudice; il voto come esperimento di laboratorio, dopo che Xiaomi è depositato;
le righe di Apple prima, perché lì sta la perdita grande.*

## 5. Che cosa non è stato fatto, e perché

- **Il modello denso di Apple da 3 miliardi** (AFM 3 Core): non provato. Il giudice ha usato la variante che il sistema dà per impostazione, su
  questo Mac AFM 3 Core Advanced; se l'SDK lasci scegliere quella densa su questo Mac è *non verificato*. Sull'iPad A14 non c'è Apple Intelligence:
  nessun giudice di Apple lì.
- **Phi-4 mini e la sorella piccola di Qwen**: non convertiti né provati, dopo tre modelli che da soli non portano gli errori verso zero.
- **Il dubbio sul tipo di blocco** (nota, glossa, titolo, testo) e **la parola fuori vocabolario**: non misurati; la seconda non dà al giudice niente
  da scegliere, il primo è un esperimento a sé.
- **GLM e Xiaomi come rilettori del solo ritaglio**: il voto usa la lettura di Xiaomi della pagina intera; la rilettura del ritaglio non è misurata.
- **I giudici con un'immagine più grande**: fatto solo per Qwen con l'immagine (almeno 1.024 token, § 3.4); non per Gemma, né con ritagli più
  alti (le righe intorno) o col riquadro dell'altra lettura.
- **Le righe che legge solo Apple**: non esaminate come dubbi (§ 3.3).
- **Un secondo campione alla cieca** sulle risposte «base» e «nessuna» della verità di riga e sui dubbi locali: non fatto.
- **Il correttore sul flusso intero**: tutte le misure sono sui dubbi; l'effetto sulla lettura intera è *dedotto* dalla quota del § 3.3, non
  misurato rimettendo le scelte nella lettura.

## 6. Le frasi per la trasmissione

Stanno in `docs/FRASI_TRASMISSIONE.md`, voci 4.17 e 4.19.

## 7. Riproducibilità

Strumenti in `strumenti/correttore/` del laboratorio: `dubbi.py` `1ceeb0f2…`, `verita_riga.py` `12ec5cab…`, `filtro_locale.py` `4196efe7…`, `cieca_dubbi.py`
`79695507…`, `valuta.py` `53ee3e8e…`, `giudice_llama.py` `715f7422…`, `apple/giudice_apple.swift` `ac88390c…`, coda `coda_correttore.sh` `ddd766a5…`; **i numeri dei
§ 3.2-3.4** dai file grezzi con `conti_referto.py` `f8fefc75…` (verità di riga corretta per la rotazione, filtro più stretto, curva, intervalli,
lettura scritta, token, tempi dei giudizi, peso sulla pagina; non vengono dallo script i conti del § 3.1, da `dubbi.py`, la prova alla cieca, dal suo
esito, e l'energia e la memoria, dai registri e da `energia_giudici.tsv`), uscita `misure/20261129_analisi/correttore_conti_referto.json`, dubbi annotati
in `uscite/correttore/dubbi_conti_referto.jsonl`. I dubbi in `uscite/correttore/dubbi_tutti.jsonl` (`2a1a1bc7…`, 4.153 righe) coi ritagli in
`ritagli/`; i giudizi in `giudizi_*.jsonl`; l'energia in `energia_giudici.tsv`; le valutazioni di prima in `misure/20261129_analisi/correttore_*.json`;
la prova alla cieca in `cieca_dubbi/` (chiavi a parte, giudizi in `cieca_dubbi_GIUDIZI.json`) e il suo esito in
`misure/20261129_analisi/cieca_dubbi_esito.json`; i registri in `registri/coda_correttore.log`. La revisione indipendente e i suoi script (il filtro
più stretto e la rotazione vengono da lì) in `referto/REVISIONE_PARTE4.md` e `referto/revisione_parte4_strumenti/`. Pesi: Qwen in
`pesi/qwen35_4b_ggml-org_8d43d97/`, Gemma in `pesi/gemma4_e4b_qat_google_4b4a2c1d/`, con le impronte all'arrivo e l'origine; motore llama.cpp b11429 in
`ambienti/llama_cpp_b11429_build/`. Il testo dei dubbi e i ritagli contengono testo dei volumi: restano nel laboratorio, mai nel repo.
