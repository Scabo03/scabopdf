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

**E un modello grande, Qwen 4? (§ 8, notte dell'8-9 dicembre 2026; campo salvo dove detto.)** La domanda: Qwen4-35B-A3B come arbitro fra le due
letture toglie gli errori dove i giudici piccoli non ci riuscivano, senza introdurne? **No.** Dove i piccoli non ci riuscivano, guardando
l'immagine, non migliora nemmeno lui; usato con prudenza fa circa quanto il piccolo di novembre usato allo stesso modo.
1. **Usato con prudenza** (senza immagine, solo quando è sicuro) **toglie il 30 per cento degli errori dei dubbi locali** introducendone pochissimi
   (sulla prova di 1.512 dubbi nuovi: 102 corretti, 12 introdotti, −30 [−42; −20] per documenti), **circa quanto Qwen3.5-4B** di novembre rifatto
   sulla stessa prova (−29 [−40; −19]), che ha quasi nove volte meno parametri in tutto (Qwen 4 per ogni parola ne usa 3 miliardi, meno di lui)
   (§ 8.4, § 8.5).
2. **Guardando il ritaglio della riga e rispondendo sempre non migliora**: aggiunge più errori di quanti ne toglie (170 corretti, 259 introdotti; +30
   per cento [−9; +74], non sicuro), mentre i giudici piccoli, nello stesso modo, peggiorano con sicurezza; un intervallo sulla differenza fra i
   giudici non c'è. Con la soglia non migliora con sicurezza. Preferisce la seconda delle due letture, come Qwen3.5-4B (Gemma senza immagine no); il
   modello di Apple la prima.
3. **Il voto del terzo lettore, sui libri, fa quello che faceva a novembre** (−61 per cento [−77; −35]), ma sulle stampe antiche introduce errori:
   quasi tutti una «s» letta «f» da Apple e da Xiaomi insieme (dedotto: la s lunga). La regola esplorativa del voto con due terzi lettori, Xiaomi e
   Qwen 4 che rilegge il ritaglio, è quella con meno errori dopo sui dubbi della prova (198; −33 per cento [−56; −10]; senza intervallo sulla
   differenza con le altre), ma vuole due modelli in più.
4. **Sulla pagina** (le scelte rimesse nella lettura del banco, del livello B e dell'estensione): sulle pagine della prova, dove tutti i dubbi locali
   sono stati giudicati, il voto toglie il 5,8 per cento degli errori della pagina e Qwen 4 prudente il 4,0, con l'intervallo sotto lo zero: quei
   punti pesano poco, come a novembre (dal 4 al 6 per cento sulle pagine coi dubbi). Su tutte le 1.328 pagine-forma dei tre insiemi il guadagno è
   dell'1,2 e dello 0,8 per cento, perché su 646 di esse ci sono dubbi mai giudicati (§ 8.6).
5. **Il costo**: con la versione a 3 bit tutta nella grafica 2 secondi a dubbio guardando il ritaglio e un quarto di secondo senza immagine; con le
   versioni a 4 bit, che rileggono una parte del modello dal disco (dedotto), da 9 a 18,5 secondi guardando il ritaglio e da 1 a 8 senza immagine (§ 8.2).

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

## 8. Qwen 4 come arbitro (giro «Qwen 4, arbitro e strade», notte dell'8-9 dicembre 2026)

> La domanda del maintainer: **un modello grande come Qwen 4 (Qwen4-35B-A3B), usato come arbitro fra le due letture dell'app, toglie gli errori di
> lettura dove i giudici piccoli di novembre non ci riuscivano, senza introdurne?** Stesso impianto del § 1, campione allargato, soglie scelte su un
> insieme e verificate su un altro. Laboratorio `~/Developer/scabopdf-mac-lab/qwen4_arbitro_strade_20261208/` (`DIARIO.md`; metodo congelato alle
> 19:11 con l'impronta `35e5f2b0…`, `metodo/METODO_congelato_1911.md`; registro delle deviazioni `metodo/REGISTRO_DEVIAZIONI.md`). Via libera del
> maintainer dalle 18:48 dell'8 dicembre alle 11 del 9, Mac in esclusiva, attaccato alla corrente. Le strade e le compressioni di Qwen 4 sono nel
> BANCO_OCR § 54. Etichette: campo, fonte, dedotto, non verificato. Nessun testo dei volumi.

### 8.1 Il metodo

**L'impianto è quello del § 1, senza cambiarlo.** Un dubbio è un tratto di una riga dove la via GLM (la lettura di oggi, base) e la via di Apple
(l'alternativa) leggono parole diverse sulla stessa riga; niente cifre (un numero non si tocca mai), al più quattro parole per parte; solo il
**filtro più stretto dei dubbi locali** (§ 3.2). La risposta ha tre valori imposti dalla grammatica (lettura 1, lettura 2, nessuna delle due o non
sicuro, che lascia la base); l'ordine delle due letture è estratto a caso con un seme fisso. Contano la verità del flusso e quella di riga (§ 3.2).

**Due insiemi.** *Sviluppo*: i 723 dubbi locali di novembre (585 base, 108 alternativa, 30 nessuna), coi ritagli di allora: **solo lì** si scelgono
soglie e combinazioni. *Prova*: dubbi nuovi, costruiti con gli stessi strumenti di novembre (copiati; cambiano solo le fonti e il seme dell'ordine;
controllo dello zero: i dubbi di novembre del livello B pulito e dell'estensione rovinata, rifatti così, escono identici campo per campo, 889 e 1.204)
dalle pagine non usate a novembre: le altre 243 delle 293 pagine nuove del livello B e le 185 del banco del giro 1 (il livello B intero è di 478
pagine), le altre 152 dell'estensione, nelle due forme; e, terreno nuovo, il campione pubblico del 1° dicembre (91 pagine antiche, 75 digitali
pulite e 75 rovinate). Le scansioni vere con la verità sono già tutte nello sviluppo. In tutto **7.483 dubbi locali nuovi** in 415 documenti, con
1.590 errori della lettura di oggi. La prova si fa su un prefisso di un ordine fissato prima (una pagina con le sue due forme alla volta, presa dalla
fonte che ha meno dubbi finora; le pagine di ogni fonte in ordine casuale col seme): così le cinque fonti pesano quasi alla pari (registro, voci 2 e 4).

**Qwen 4 arbitro, quattro modi**, con la domanda, la grammatica e le probabilità di novembre: A, il ritaglio della riga ingrandito ad almeno 1.024
segni d'immagine; B, senza immagine; C, un ritaglio più alto con le righe intorno (variante); D, Qwen 4 **rilegge** il ritaglio (trascrive la riga) e
fa da terzo lettore nel voto, al posto della lettura di Xiaomi della pagina intera (idea nuova). Ragionamento spento, temperatura 0.

**Le regole** (scritte prima di vedere la prova): tenere sempre la lettura di oggi; il voto del terzo lettore (Xiaomi) di novembre; Qwen 4 così come
risponde e con una soglia di fiducia; il voto, oppure Qwen 4 molto sicuro; il voto con Qwen 4 come terzo lettore; i giudici di novembre rifatti sulla
prova con le loro soglie di novembre. Le soglie si scelgono sullo sviluppo (meno errori dopo, a pari la più alta) e sulla prova non si ritoccano.
**Intervalli al 95 per cento per documenti** (si ricampionano i documenti; un seme per casella): un «meglio» o un «peggio» si dice solo se
l'intervallo non comprende lo zero. Per il livello B e l'estensione il «documento» è la pagina, che può venire dallo stesso volume di un'altra:
raggruppando per volume (sulla prova 65 grappoli invece di 99) gli intervalli delle regole principali cambiano di un punto o due e nessuna
conclusione cambia (campo, 9 dicembre 03:40, `strumenti/intervalli_volume.py`, `misure/20261209_0340_intervalli_volume/`; per esempio Qwen 4 senza
immagine almeno 0,9 [−42; −19], il voto con due terzi lettori [−54; −9], Qwen3.5-4B con l'immagine grande così come risponde [+4; +110]).

**La misura che conta**: per le regole migliori sullo sviluppo, le scelte rientrano nella lettura (dove la regola cambia, nella riga della via GLM
entra il tratto letto da Apple; il testo delle righe fa da cache di GLM per la stessa via dell'app della build 6) e si misura il flusso intero delle
pagine col metro del banco, contro lo stesso testo senza cambi rifatto nella stessa notte (controllo dello zero: la cache senza cambi esce identica al bit a
quella del 29 novembre, 1.340 pagine).

**Gli strumenti dei conti**, scritti prima della prova, ridanno al numero i risultati di novembre sui 723 dubbi coi giudizi di allora (il voto 103
corretti e 23 introdotti; Qwen3.5-4B senza immagine almeno 0,7, 50 e 13); una revisione indipendente degli strumenti (sotto-agente, 20:25-20:40) ha
fatto correggere cinque cose nello strumento dei conti e altre quattro negli strumenti della misura sul flusso, prima di ogni conto sulla prova
(registro, voce 9). Delle versioni degli strumenti dei conti usate fino all'01:14 del 9 dicembre non è stata scritta l'impronta, e lo strumento dei
conti è cambiato alle 21:5x e alle 00:24 (registro, voci 13 e 16): quale versione abbia prodotto ogni conto è dedotto dalle ore; da allora l'impronta
sta in ogni cartella delle misure.

### 8.2 Le strade e quanto costa un dubbio (campo; 20 dubbi dello sviluppo per strada)

Tempi: mediane delle 19 richieste dopo la prima (per la Q4_K_M, del client su tutte e 20: le sue due corse pilota non hanno l'ora d'inizio dei
dubbi). Energia: vedi sotto; per la 3 bit è quella delle corse lunghe dello sviluppo e della prova.

| strada (compressione) | col ritaglio (A) | senza immagine (B) | rilettura del ritaglio (D) | letti dal disco a dubbio (A) | energia netta a dubbio (A; B; D) |
|---|---|---|---|---|---|
| Q4_K_M, la nostra (riferimento) | 18,5 s | 7,9 s | circa 20 s (coi punti di ripresa accesi) | — | — |
| UD-IQ4_XS di Unsloth | 13,6 s | 2,7 s | — | 7,4 GB | 231 J (indicativo); — |
| IQ4_XS con la mappa d'importanza, la nostra | 9,2 s | 1,0 s | — | 3,9 GB | 140 J (indicativo); — |
| **IQ3_XXS con la mappa, tutta nella grafica** | **2,1 s** | **0,25 s** | **2,75 s** | 0,01 GB | 134-135,5 J; circa 15 J; 160 J |

Il costo viene soprattutto dalla lettura del prompt (l'arbitro scrive una cifra sola): col ritaglio ingrandito ad almeno 1.024 segni d'immagine il
prompt è di circa 1.300 segni, e dove una parte degli esperti sta fuori dalla grafica (le 4 bit) il processore la calcola e il disco la rilegge, a
97-144 segni al secondo; tutta nella grafica la 3 bit legge circa 615 segni al secondo. Con la regola del metodo (sviluppo e prova in 5 ore) la strada
principale è la 3 bit; la Q4_K_M, la UD-IQ4_XS e la IQ4_XS si misurano da arbitro su 120 dubbi fissi dello sviluppo. Le prove della Q4_K_M: la prima con
i punti di ripresa del contesto accesi (24,4 s col ritaglio, 14 senza immagine, la rilettura circa 20), la seconda senza (18,5 e 7,9). Durante le
corse d'arbitro della 3 bit tutta nella grafica (contesto 4.096) la memoria libera o inattiva è stata **quasi sempre sotto i 3 GB** (sopra nello 0,3
per cento dei 13.004 campioni della sonda, sotto i 2 GB nel 9,1), con la mediana fra 2,0 e 2,7 GB secondo il modo, fino a 1,1 GB nei modi col ritaglio
alto e di rilettura, dove anche la memoria cablata sale da 18,4 a 19,3-20,1 GB (che sia il server è dedotto): il margine di 3 GB chiesto quasi non c'è
(registro, voce 7); nessuna pagina scambiata. Memoria cablata massima della UD-IQ4_XS e della IQ4_XS, con gli esperti in parte sul disco: 16,5 e 16,6
GB (GB da 10^9, come nel BANCO_OCR § 53). Energia del ritaglio alto e della rilettura sullo sviluppo: 125,9 e 153,6 J a dubbio.

L'energia netta è il carico del sistema durante la corsa meno quello a riposo (7,46 W), per la durata, divisa per i dubbi. **La sonda del carico si
aggiorna una volta al minuto** (come gli accumulatori di novembre, § 3.5): valgono solo le finestre di più minuti. Per questo l'energia della 3 bit è
quella delle corse lunghe (col ritaglio 134,0 J sullo sviluppo, 723 dubbi, e 135,5 sulla prova, 1.512; senza immagine 15,1 e 14,7; la rilettura 160,1
sulla prova): le sue prove dei costi duravano da 5 a 55 secondi a modo e davano 89 J col ritaglio, un artefatto. Le finestre col ritaglio delle due 4
bit durano 194 e 271 secondi (3 e 4 minuti e mezzo): 231 e 140 J sono indicativi, probabilmente un po' bassi (il primo minuto porta ancora il valore
di prima: dedotto); quelle senza immagine (25 e 59 secondi) non misurano il modo. Con l'energia delle corse lunghe la 3 bit col ritaglio spende per
dubbio circa quanto la IQ4_XS
(134-135 contro 140 J): è quattro volte più svelta, ma assorbe circa 70 W invece di 22 (dedotto). Si usa il **carico del sistema** che misura la
batteria (`SystemLoad`), non la potenza che entra dall'alimentatore, perché le corse pilota della UD-IQ4_XS e della IQ4_XS sono state fatte con la
batteria ancora in carica (al 99 e al 100 per cento): con la potenza in ingresso sarebbero 409 e 175 J col ritaglio (diario, 23:08-23:15; registro,
voce 12). Con la batteria ferma le due misure coincidono entro l'1,5 per cento: le corse della 3 bit fino alle 22:49, con la batteria piena al 100
per cento, e quelle della notte prima, all'80. Dopo no: la rilettura della prova ha gli ultimi 11 minuti a batteria (160 J col carico, 132 con
l'ingresso); nello sviluppo dei modi C e D, con la batteria al limite dell'80, un distacco di circa 10 secondi alle 23:30:25 (registro di `pmset`;
la sonda, che si aggiorna ogni minuto, lo mostra come un minuto senza ingresso; la guardia della corrente, che aspetta due minuti, non è scattata) e
una ricarica dal 79 fra le 00:00 e le 00:12 (ingresso contro carico −4,9 e +8,8 per cento): per questo si usa sempre il carico. Perché alle 23:30 la
corrente sia mancata per quei secondi è non verificato.

### 8.3 Lo sviluppo: i 723 dubbi locali di novembre (campo)

Qwen 4 con la IQ3_XXS, modi A e B, poi C e D (finiti alle 00:22 del 9 dicembre); intervalli al 95 per cento per documenti (80 documenti; in parentesi
quadre). Errori della lettura di oggi: 138. **t_C (23:49) e R1 (00:22) sono stati scelti dopo aver visto i conti della prova dei modi A e B** (21:52),
con regole meccaniche scritte prima (la griglia del metodo; la voce 11 del registro, delle 21:52) e sui soli conti dello sviluppo.

| regola | corretti | introdotti | errori dopo | variazione [per documenti] |
|---|---|---|---|---|
| tenere sempre la lettura di oggi | 0 | 0 | 138 | — |
| il voto del terzo lettore (Xiaomi) | 103 | 23 | 58 | −58 % [−73; −41] |
| Qwen 4 col ritaglio, così come risponde | 101 | 116 | 153 | +11 % [−23; +62] |
| Qwen 4 col ritaglio, almeno 0,8 (soglia scelta qui) | 86 | 59 | 111 | −20 % [−46; +22] |
| Qwen 4 senza immagine, così come risponde | 86 | 80 | 132 | −4 % [−29; +30] |
| Qwen 4 senza immagine, almeno 0,9 (soglia scelta qui) | 52 | 10 | 96 | −30 % [−41; −19] |
| il voto, oppure Qwen 4 col ritaglio almeno 0,99 | 103 | 30 | 65 | −53 % [−69; −33] |
| il voto, oppure Qwen 4 senza immagine almeno 0,99 | 104 | 23 | 57 | −59 % [−74; −41] |
| Qwen 4 col ritaglio alto (C), così come risponde | 101 | 109 | 146 | +6 % [−28; +59] |
| Qwen 4 col ritaglio alto, almeno 0,8 (soglia scelta qui) | 76 | 49 | 111 | −20 % [−42; +16] |
| il voto con Qwen 4 come terzo lettore (D: rilettura del ritaglio, al posto di Xiaomi) | 94 | 48 | 92 | −33 % [−59; +5] |
| il voto con due terzi lettori (Xiaomi e la rilettura di Qwen 4 leggono tutti e due come Apple; esplorativa: non era fra le regole del metodo) | 91 | 3 | 50 | −64 % [−74; −53] |
| (novembre) Qwen3.5-4B senza immagine, almeno 0,7 | 50 | 13 | 101 | −27 % [−36; −17] |
| (novembre) Qwen3.5-4B con l'immagine grande, almeno 0,95 | 37 | 20 | 121 | −12 % [−25; +4] |
| (novembre) Gemma 4 E4B senza immagine, almeno 0,6 | 60 | 28 | 106 | −23 % [−37; −7] |
| (novembre) il modello di Apple con l'immagine | 66 | 165 | 237 | +72 % [+30; +131] |

**Per fonte** (corretti / introdotti, su errori di oggi): col ritaglio almeno 0,8, livello B pulito 20 / 1 su 31, rovinato 18 / 8 su 29, estensione
pulita 24 / 5 su 37, rovinata 19 / 13 su 35, **scansioni vere 5 / 32 su 6**; il voto, nelle stesse fonti, 23 / 4, 21 / 2, 29 / 5, 25 / 8, 5 / 4. Sulle
pagine pulite Qwen 4 col ritaglio sopra la soglia si avvicina al voto (44 corretti e 6 introdotti, contro 52 e 9); sulle scansioni vere sbaglia nei
tratti dove la lettura di Apple non ha parole che la trascrizione ha (31 dei 32 introdotti hanno l'alternativa vuota; a novembre lo stesso con
Qwen3.5-4B e l'immagine grande, § 3.4). Senza immagine almeno 0,9 introduce poco ovunque (10 in tutto, 4 sulle vere) ma corregge la metà del voto.

Curva della soglia (errori dopo, soglia 0,5 / 0,6 / 0,7 / 0,8 / 0,9 / 0,95 / 0,99): col ritaglio 152, 136, 124, 111, 115, 123, 128; senza immagine 119, 115,
104, 100, 96, 102, 123. Sui 669 dubbi locali dove sulla riga è scritta una delle due letture, Qwen 4 sceglie quella scritta nell'84,6 per cento delle
risposte col ritaglio e nell'82,7 senza immagine; chi tiene sempre GLM fa il 75,5; Qwen3.5-4B con l'immagine grande l'85,1. Posizione: col ritaglio
sceglie la lettura messa per seconda 419 volte su 723 (58 per cento); senza immagine 408 volte la seconda, 211 la prima e 104 «nessuna delle due».
**Soglie registrate alle 20:53, prima di guardare la prova** (registro, voce 10): 0,8 col ritaglio, 0,9 senza immagine, 0,99 per «il voto, oppure Qwen 4
molto sicuro».

Col **ritaglio alto** (C) la soglia scelta allo stesso modo è 0,8 (curva 143, 126, 116, 111, 115, 118, 129): come il ritaglio semplice, con meno
introdotti; sceglie la lettura scritta nell'85,6 per cento. La **rilettura** del ritaglio (D) si allinea alla riga in 698 dubbi su 723; è uguale alla
base in 369, all'alternativa in 148, alla verità del flusso in 463. **Le regole della misura sul flusso** (registro, voci 11, 13 e 15): R1, scelta da
uno script con la regola scritta alle 21:52 (fra le regole di solo Qwen 4, meno errori dopo sullo sviluppo), è il voto con Qwen 4 come terzo lettore
(92 contro 96); R2 il voto; R3 il voto, oppure Qwen 4 col ritaglio almeno 0,99; e due regole **aggiunte al flusso dopo aver visto la prova**: R4,
Qwen 4 senza immagine almeno 0,9 (regola e soglia del metodo, registrate alle 20:53: esplorativa è la sua scelta per il flusso), e R5, il voto con due
terzi lettori (esplorativa anche come regola).

### 8.4 La prova: 1.512 dubbi nuovi, con le soglie dello sviluppo (campo)

Il prefisso fissato prima (registro, voce 8): 1.512 dubbi locali in 99 documenti (livello B 290, estensione 301, banco 296, pagine antiche 308,
digitali 317), **297 errori della lettura di oggi** (188 dove ha ragione l'alternativa, 109 dove non ha ragione nessuna delle due). Qwen 4 con la
IQ3_XXS; soglie registrate alle 20:53 e non ritoccate; intervalli al 95 per cento per documenti (99). Conti in `misure/20261209_0027_arbitro_prova_q4/`
del laboratorio (i modi A e B anche alle 21:52 e alle 21:53). Le corse sono finite alle 23:00; gli ultimi 11 minuti a batteria, perché l'alimentatore
non dava corrente, coi tempi di prima (rilettura: mediana 2,67 s nei 1.270 dubbi prima delle 22:49:07, 2,66 nei 242 dopo; diario, 23:30). **Mancano
qui** i giudici di novembre rifatti sulla stessa prova, ripartiti alle 00:43 dopo aver ricompilato il loro llama.cpp (tolto dalla pulizia del disco
del 7 dicembre; registro, voce 14): § 8.5; e la misura sul flusso: § 8.6. Le conclusioni di questo paragrafo sono sui dubbi, non sulla pagina.
Nella tabella i mezzi punti (−12,5, −17,5, −19,5) si lasciano col decimale per non arrotondarli.

| regola | corretti | introdotti | errori dopo | variazione [per documenti] | sullo sviluppo |
|---|---|---|---|---|---|
| tenere sempre la lettura di oggi | 0 | 0 | 297 | — | — |
| il voto del terzo lettore (Xiaomi) | 173 | 117 | 241 | −19 % [−49; +16] | −58 % |
| Qwen 4 col ritaglio, così come risponde | 170 | 259 | 386 | +30 % [−9; +74] | +11 % |
| Qwen 4 col ritaglio, almeno 0,8 | 147 | 116 | 266 | −10 % [−31; +14] | −20 % |
| Qwen 4 senza immagine, così come risponde | 157 | 120 | 260 | −12,5 % [−31; +7] | −4 % |
| **Qwen 4 senza immagine, almeno 0,9** | **102** | **12** | **207** | **−30 % [−42; −20]** | −30 % |
| il voto, oppure Qwen 4 col ritaglio almeno 0,99 | 174 | 122 | 245 | −17,5 % [−48; +16] | −53 % |
| il voto, oppure Qwen 4 senza immagine almeno 0,99 | 175 | 117 | 239 | −19,5 % [−49; +14] | −59 % |
| il voto con Qwen 4 come terzo lettore (D) | 161 | 104 | 240 | −19 % [−46; +11] | −33 % |
| il voto con due terzi lettori (Xiaomi e la rilettura di Qwen 4 leggono tutti e due come Apple; **esplorativa**: non era fra le regole del metodo, registro, voce 15) | 151 | 52 | 198 | −33 % [−56; −10] | −64 % |

**I gruppi del metodo** (pagine pulite: la forma pulita; rumorose: la forma rovinata, le pagine antiche; variazione [per documenti]):

| regola | pulite (116 errori, 86 documenti) | rumorose (181 errori, 88 documenti) |
|---|---|---|
| il voto | −57 % [−77; −31] | +5,5 % [−36; +49] |
| Qwen 4 col ritaglio, almeno 0,8 | −36 % [−56; −9] | +6 % [−20; +31] |
| Qwen 4 senza immagine, almeno 0,9 | −44 % [−57; −30] | −21,5 % [−33; −13] |
| il voto con Qwen 4 come terzo lettore | −53 % [−68; −35] | +3 % [−35; +40] |
| il voto con due terzi lettori (esplorativa) | −64 % [−76; −50] | −14 % [−45; +15] |

**Per famiglia di materiale** (corretti / introdotti; variazione [per documenti]). Questo raggruppamento delle fonti del metodo è stato aggiunto alle
21:53, dopo il primo conto della prova (registro, voce 16); non tocca soglie né regole.

| regola | libri (livello B, estensione, banco: 186 errori, 81 documenti) | pagine antiche (75 errori, 10 documenti) | digitali (36 errori, 8 documenti) |
|---|---|---|---|
| il voto | 145 / 32, −61 % [−77; −35] | 11 / 74, +84 % [+13; +194] | 17 / 11, −17 % [−68; +85] |
| Qwen 4 col ritaglio, almeno 0,8 | 127 / 62, −35 % [−54; −10] | 6 / 39, +44 % [+7; +91] | 14 / 15, +3 % [−34; +138] |
| Qwen 4 senza immagine, almeno 0,9 | 93 / 12, −43,5 % [−54; −31] | 2 / 0, −3 % [−6; 0] | 7 / 0, −19 % [−48; −3] |
| il voto, oppure Qwen 4 col ritaglio almeno 0,99 | 145 / 34, −60 % [−76; −34] | 11 / 74, +84 % [+12; +200] | 18 / 14, −11 % [−64; +100] |
| il voto con Qwen 4 come terzo lettore | 131 / 24, −58 % [−69; −43] | 12 / 70, +77 % [+10; +168] | 18 / 10, −22 % [−35; 0] |
| il voto con due terzi lettori (esplorativa) | 126 / 5, −65 % [−75; −53] | 10 / 47, +49 % [−1; +121] | 15 / 0, −42 % [−74; −14] |

Che cosa dice. **Sui libri** il voto del terzo lettore fa quello che faceva a novembre (−61 per cento, intervallo tutto sotto lo zero); Qwen 4 senza
immagine sopra la soglia toglie il 43,5 per cento introducendo 12 errori, tutti sui libri (887 dubbi); col ritaglio un terzo, ma introducendone 62. **Sulle pagine
antiche** il voto introduce 74 errori (la lettura di oggi ne ha 75 e il voto ne corregge 11): 72 in quattro documenti, 2 in altri due; **63 sono una
sola lettera, una «s» di GLM e della trascrizione di Wikisource che Apple e Xiaomi leggono «f»** (dedotto: la s lunga delle stampe antiche; fra i
dubbi delle pagine antiche 103 hanno solo questa differenza, e la verità dà ragione a GLM in 91); gli altri 11 sono forme vicine (5 una parola contro
una, 6 di due parole), nessuno di soli accenti o di u e v. Qwen 4 col ritaglio ne introduce 39 (17 di questa lettera); **Qwen 4 senza immagine sopra la
soglia si astiene** (2 corretti, nessuno introdotto). Sulle digitali i numeri sono piccoli (36 errori in 8 documenti).

**La rilettura di Qwen 4 come terzo lettore** fa circa quanto Xiaomi (161 corretti e 104 introdotti, contro 173 e 117) e sulle pagine antiche sbaglia
come il voto (70 introdotti, contro 75 errori di oggi). **Il voto con due terzi lettori** (si cambia solo se Xiaomi e la rilettura di Qwen 4 leggono
tutti e due come Apple) è **esplorativo**: non era fra le regole del metodo (§ 8.1) né fra le candidate di R1; lo calcola da sé lo strumento dei conti,
e che ci fosse già prima della prova è dedotto (l'impronta dello strumento non era stata scritta; registro, voci 15 e 16); fra le circa dieci regole
confrontate, è stata scelta da guardare dopo aver visto la prova. Sui libri toglie quasi due terzi degli errori con 5 introdotti, sulle digitali 15 e
nessuno, sulle antiche ne introduce ancora 47 (non sicuro); sullo sviluppo era la migliore di tutte (50 errori dopo, contro 58 del voto).

In totale, sulla prova, **la regola registrata prima, Qwen 4 senza immagine sopra 0,9, ha l'intervallo tutto sotto lo zero (−30 per cento [−42;
−20])**, e così la regola esplorativa del voto con due terzi lettori (−33 [−56; −10]). Il voto di novembre e le altre combinazioni no: sui libri sì,
ma le pagine antiche, che nella prova pesano un quinto dei dubbi e un quarto degli errori per la scelta del metodo di far pesare le fonti quasi alla
pari (registro, voce 4), allargano il loro intervallo fin sopra lo zero (la stima resta sotto, da −17,5 a −19,5 per cento; dedotto dai conti per
famiglia).

**Dove sbaglia col ritaglio.** Dei 116 errori introdotti col ritaglio (almeno 0,8), 52 sono tratti in cui GLM non legge niente e Apple legge parole:
in 28 di questi le parole sono davvero scritte su quella riga (verità di riga), ma nella verità del flusso in quel punto non vanno, e guardando il
ritaglio Qwen 4 le aggiunge (perché non vadano lì è dedotto: già lette altrove, o arredo della pagina). È il nodo del § 3.2 fra la verità del flusso e
quella di riga (dedotto: un arbitro che vede una riga sola non sa se quelle parole stanno già altrove nel flusso). Senza immagine (almeno 0,9) gli
introdotti sono 12, tutti sui libri. (La verità di riga dei dubbi dei documenti A_ del banco rovinato è incerta, registro, voce 9: 10 dei 52 e 3 dei
28 vengono da lì.)

**Lettura scritta** (verità di riga, 1.317 dubbi dove è scritta una delle due): Qwen 4 senza immagine sceglie la lettura scritta nell'88,4 per cento
delle risposte che scelgono una delle due (1.221 su 1.317; contando le astensioni come lettura lasciata, 87,2), col ritaglio nell'85,1 (1.314 risposte),
chi tiene sempre GLM nel 78,0 (su tutti i 1.317). La verità di riga di 102 di questi dubbi, nel banco rovinato, è incerta (registro, voce 9). La
rilettura del ritaglio si allinea in 1.463 dubbi; è uguale alla base in 730, all'alternativa in 278, alla verità del flusso in 889.

**La posizione conta** (l'ordine delle due letture è estratto a caso), come per Qwen3.5-4B e per il modello di Apple a novembre (In breve, punto 2):
quando la lettura giusta è la seconda Qwen 4 la sceglie più spesso di quando è la prima (contato per dubbi, senza intervallo). Sulla prova col ritaglio 85,1 contro 75,2 per cento (690
e 703 dubbi), senza immagine 96,1 contro 80,6 (647 e 619); sullo sviluppo 89,3 contro 74,7 e 96,5 contro 70,0. Nelle risposte: col ritaglio la seconda
834 volte, la prima 668, «nessuna» 10; senza immagine 804, 548 e 160.

### 8.5 I giudici di novembre sulla stessa prova (campo)

Gli stessi 1.512 dubbi giudicati coi modelli e il client di novembre (`corsa_giudice_nov.py` con `giudice_llama.py` di allora). llama.cpp b11429
ricompilato alle 00:42 dalla stessa sorgente e controllato con Qwen3.5-4B senza immagine: sui primi 100 dubbi dello sviluppo risposte uguali a novembre
in 100 casi su 100 e probabilità dell'alternativa uguali al millesimo; per le immagini e per Gemma l'equivalenza è dedotta (stessa sorgente, stesso
compilatore; registro, voce 14). Qwen3.5-4B senza immagine ha girato sul server dell'immagine grande (con `--image-min-tokens 1024`), che tocca solo le
immagini (dedotto). **Le soglie**: il metodo voleva quelle di novembre (regola 8); lo strumento le ha prese invece con la stessa griglia di Qwen 4, già
alle 20:52, prima di ogni conto della prova. Per Qwen3.5-4B la griglia ridà le soglie di novembre del metodo (0,7 senza immagine; 0,95 e 0,7 con
l'immagine grande); il giudice con l'immagine piccola (0,8) e «Gemma con l'immagine almeno 0,99» (sullo sviluppo 137 errori dopo, contro 140 con 0,8)
sono **aggiunte al metodo** (registro, voce 18). Il modello di Apple non dà probabilità: con la soglia non cambia niente; i suoi 43 rifiuti contano come
lettura lasciata. Conti in `misure/20261209_0305_arbitro_prova/` (con le impronte degli strumenti; quelli delle 01:46, senza Gemma senza immagine,
danno gli stessi numeri per gli altri giudici). Anche qui le conclusioni sono sui dubbi, non sulla pagina. **Gemma senza immagine**: la guardia dello
swap ha fermato il suo server alle 01:36:45, a 371 giudizi su 1.512, probabilmente per la cache dei prompt di llama.cpp, accesa di serie, che il
registro del server mostra piena (dedotto); rifatto dalle 02:59:58 alle 03:05:28 con la cache spenta (`--cache-ram 0`; registro, voce 17), senza
scritture nello swap: sui 371 giudizi validi della corsa fermata risposte uguali in 371 casi su 371 e probabilità dell'alternativa uguali al millesimo
(campo).

| giudice e regola | corretti | introdotti | errori dopo, su 297 | variazione [per documenti] | sullo sviluppo, su 138 |
|---|---|---|---|---|---|
| Qwen 4 senza immagine, almeno 0,9 (per confronto, § 8.4) | 102 | 12 | 207 | −30 % [−42; −20] | 96 |
| **Qwen3.5-4B senza immagine, almeno 0,7** | **101** | **16** | **212** | **−29 % [−40; −19]** | 101 |
| Qwen3.5-4B con l'immagine grande, almeno 0,95 | 65 | 63 | 295 | −1 % [−13; +15] | 121 |
| Qwen3.5-4B con l'immagine grande, almeno 0,7 | 142 | 248 | 403 | +36 % [−7; +85] | 135 |
| Qwen3.5-4B con l'immagine piccola, almeno 0,8 (aggiunta al metodo) | 58 | 50 | 289 | −3 % [−16; +13] | 117 |
| Gemma 4 E4B con l'immagine, almeno 0,99 (aggiunta al metodo) | 11 | 7 | 293 | −1 % [−5; +3] | 137 |
| Gemma 4 E4B senza immagine, almeno 0,6 | 109 | 41 | 229 | −23 % [−35; −12] | 106 |
| il modello di Apple con l'immagine | 117 | 319 | 499 | +68 % [+36; +106] | 237 |
| il modello di Apple senza immagine | 103 | 341 | 535 | +80 % [+47; +118] | 262 |
| *così come rispondono*: Qwen 4 col ritaglio | 170 | 259 | 386 | +30 % [−9; +74] | 153 |
| Qwen 4 senza immagine | 157 | 120 | 260 | −12,5 % [−31; +7] | 132 |
| Qwen3.5-4B con l'immagine grande | 160 | 312 | 449 | +51 % [+4; +109] | 156 |
| Qwen3.5-4B con l'immagine piccola | 142 | 290 | 445 | +50 % [+9; +98] | 180 |
| Qwen3.5-4B senza immagine | 150 | 187 | 334 | +12,5 % [−11; +40] | 198 |
| Gemma 4 E4B con l'immagine | 144 | 270 | 423 | +42 % [+4; +86] | 173 |
| Gemma 4 E4B senza immagine | 133 | 114 | 278 | −6 % [−23; +12] | 144 |

Per famiglia, le due regole migliori (corretti / introdotti; variazione [per documenti]): Qwen3.5-4B senza immagine almeno 0,7 sui libri 86 / 13
([−51; −26]), sulle pagine antiche 5 / 1 ([−15; −1]), sulle digitali 10 / 2 ([−46; +7]); Qwen 4 senza immagine almeno 0,9, nello stesso ordine,
93 / 12 ([−54; −31]), 2 / 0 ([−6; 0]), 7 / 0 ([−48; −3]).

Che cosa dice. **Usato con prudenza, Qwen 4 fa circa quanto Qwen3.5-4B senza immagine**, il giudice piccolo con meno errori dopo sullo sviluppo e
sulla prova (101 e 212, contro 106 e 229 di Gemma senza immagine almeno 0,6; senza intervallo sulla differenza): 207 errori dopo contro 212, con
intervalli quasi uguali e simili per famiglia (sulle antiche l'intervallo di Qwen3.5-4B è tutto sotto lo zero e quello di Qwen 4 arriva a zero; sulle digitali il contrario); un
intervallo sulla differenza fra i due non c'è.
**Dove i giudici piccoli non ci riuscivano**, cioè guardando l'immagine e così come rispondono, i tre giudici piccoli peggiorano con sicurezza (Gemma
+42 per cento, Qwen3.5-4B +50 e +51, intervalli tutti sopra lo zero), Qwen 4 col ritaglio non peggiora con sicurezza (+30 [−9; +74]) e nemmeno migliora;
senza immagine −12,5 [−31; +7] contro +12,5 [−11; +40]. I suoi errori dopo sono di meno (386 contro 423-449), ma un intervallo sulla differenza fra i
giudici non c'è. Il modello di Apple peggiora sempre. Lettura scritta (risposte che scelgono una delle due, sui 1.317 dubbi dove la riga ne ha una):
Qwen 4 88,4 senza immagine e 85,1 col ritaglio; Qwen3.5-4B 83,2 senza immagine, 80,9 con l'immagine grande, 80,0 con la piccola; Gemma 87,1 senza
immagine e 82,3 con l'immagine; Apple 74,5 con l'immagine e 67,9 senza; chi tiene sempre GLM 78,0. Posizione (quante volte viene scelta la lettura messa
per prima e quella messa per seconda, su 1.512; contato per risposte, senza intervallo): Qwen3.5-4B senza immagine preferisce la seconda (567 e 944),
Gemma con l'immagine appena (695 e 777), Gemma senza immagine no (695 e 675, 142 «nessuna»), il modello di Apple la prima (971 e 498 con l'immagine,
1.184 e 328 senza).

### 8.6 La misura che conta: le scelte rimesse nella lettura delle pagine (campo)

Per ogni regola, le scelte sui dubbi dello sviluppo e della prova sono rimesse nella via GLM dell'app della build 6 (l'officina `933867f_mac5+`, la
stessa del 29 novembre), con la cache del testo di GLM cambiata solo nelle righe dei dubbi (`scelte_cache.py`); le pagine sono quelle del banco, del
livello B e dell'estensione nelle due forme (1.340 pagine-forma, cioè 670 pagine nelle due forme; 1.328 con la verità, 515.304 parole vere); il metro
è quello del banco (`misure_m.py`); i conti di `confronto_flusso.py` (impronta `698a709d…`), in `misure/20261209_0300_flusso_confronto/`. Le pagine
antiche e digitali del campione pubblico non sono in questa misura (il metodo la fa su quei tre insiemi, col metro del banco): qui contano i libri,
dove il voto non ha il problema delle stampe antiche. **Il controllo dello zero**: la stessa lettura senza cambi, rifatta nella notte dell'8-9
dicembre, è uguale nel metro, pagina per pagina, allo stato del 29 novembre (`20261129_0e97857_mac6_m_base`) su tutte le 1.328 pagine-forma: 17.211
errori della pagina in tutti e due (12.690 parole perse, 1.415 lette male, 3.106 in più). Sei passate, dalle 01:44:58 alle 02:59:48, tutte intere.
Errori della pagina = parole perse + lette male + in più, come nel § 3.3; differenza in punti per cento delle parole vere, con l'intervallo al 95 per
cento per documenti.

**La misura del metodo** (§ 1.6 del metodo congelato): le pagine-forma che hanno dubbi della prova, dove tutti i dubbi locali sono stati giudicati
(179, con 82.723 parole vere e 2.087 errori della pagina, il 2,52 per cento):

| regola (registro, voci 11, 13 e 15) | errori della pagina, su 2.087 | quanto ne toglie | differenza [per documenti] | parole perse / lette male / in più |
|---|---|---|---|---|
| R1, il voto con Qwen 4 come terzo lettore | 1.972 | 115, il 5,5 per cento | −0,139 punti [−0,198; −0,091] | 1.769 / 135 / 68 |
| R2, il voto del terzo lettore (Xiaomi) | 1.966 | 121, il 5,8 per cento | −0,146 punti [−0,209; −0,092] | 1.766 / 124 / 76 |
| R3, il voto, oppure Qwen 4 col ritaglio almeno 0,99 | 1.965 | 122, il 5,8 per cento | −0,147 punti [−0,211; −0,092] | 1.765 / 124 / 76 |
| R4, Qwen 4 senza immagine almeno 0,9 (scelta per il flusso dopo la prova) | 2.003 | 84, il 4,0 per cento | −0,102 punti [−0,147; −0,064] | 1.764 / 168 / 71 |
| R5, il voto con due terzi lettori (esplorativa) | 1.968 | 119, il 5,7 per cento | −0,144 punti [−0,202; −0,096] | 1.762 / 137 / 69 |

Sulle 129 pagine-forma dello sviluppo (2.530 errori) da −0,073 punti (R4, l'1,9 per cento) a −0,125 (R5), tutte con l'intervallo sotto lo zero.

**Su tutte le 1.328 pagine-forma** il guadagno si diluisce, perché le regole hanno giudicato solo i dubbi di 308 di esse (179 della prova e 129 dello
sviluppo); su altre 646 ci sono 3.282 dubbi locali nuovi, con 786 errori della lettura di oggi, che nessuno ha giudicato (fuori dal prefisso della
prova; campo, `strumenti/dubbi_non_giudicati.py`), e 374 non hanno dubbi locali:

| regola | cambi nei dubbi | errori della pagina, su 17.211 (3,34 per cento delle parole) | differenza [per documenti] | parole perse / lette male / in più |
|---|---|---|---|---|
| R1 | 426 | 17.035 (−176) | −0,034 punti [−0,048; −0,022] | 12.700 / 1.244 / 3.091 |
| R2, il voto | 427 | 17.011 (−200) | −0,039 punti [−0,053; −0,027] | 12.677 / 1.233 / 3.101 |
| R3 | 442 | 17.010 (−201) | −0,039 punti [−0,053; −0,027] | 12.676 / 1.233 / 3.101 |
| R4 | 183 | 17.080 (−131) | −0,025 punti [−0,035; −0,017] | 12.673 / 1.312 / 3.095 |
| R5 | 303 | 17.012 (−199) | −0,039 punti [−0,051; −0,028] | 12.670 / 1.250 / 3.092 |

I cambi contati sono dello sviluppo e della prova insieme; nella lettura delle pagine dei tre insiemi ne entra una parte (col voto 294 su 427, in 153
pagine-forma). Sulle sole pagine dove la regola ha cambiato qualcosa (da 103 a 154): da −0,226 (R1) a −0,306 (R5) punti.

Che cosa dice. **Rimesse nella lettura, tutte e cinque le regole migliorano la pagina con sicurezza, ma di poco**: dove tutti i punti in cui le due
letture discordano sono stati giudicati, il voto e le sue varianti col terzo lettore tolgono dal 5,5 al 5,8 per cento degli errori della pagina (col
voto da 2,52 a 2,38 errori ogni cento parole), Qwen 4 da solo, prudente, il 4,0: quei punti pesano poco, come a novembre (dal 4 al 6 per cento sulle
pagine coi dubbi, § 3.3). Su tutte le pagine dei tre insiemi, dove solo un terzo dei dubbi è stato giudicato, l'1,2 e lo 0,8 per cento; giudicandoli
tutti, il voto toglierebbe circa 700 errori su 17.211, il 4 per cento (dedotto, in proporzione agli errori dei dubbi giudicati; non misurato). Quasi
tutto viene dalle parole lette male (sulle pagine della prova col voto da 241 a 124); le parole perse, più di tre quarti degli errori della pagina,
restano dove sono (1.770 → 1.766): non sono punti in cui le due letture discordano, quindi nessun arbitro le vede (§ 3.3; dedotto). Il voto, la
combinazione e il voto con due terzi lettori tolgono quasi lo stesso numero di errori (121, 122 e 119 sulle pagine della prova), il voto con la
rilettura di Qwen 4 115; la variante coi due terzi lettori cambia meno (303 dubbi contro 427). Un confronto diretto fra le regole, con l'intervallo
sulla differenza, non è stato fatto.

### 8.7 Le strade da arbitro sull'insieme fisso: le compressioni scelgono come la Q4_K_M? (campo)

Le stesse domande (modi A e B) su 120 dubbi dello sviluppo estratti col seme «20261208|fisso» (23 errori della lettura di oggi), con le altre
compressioni di llama.cpp e con Strata. Per la IQ3_XXS giudizi, tempi, energia e letture sono quelli della corsa dello sviluppo (723 dubbi, i 120
compresi; batteria ferma al 100 per cento, § 8.2; senza immagine una finestra di 3 minuti, e sulla prova, 6 minuti e mezzo, 14,7 J). Corse da 20 a
48 minuti (Strata 7), batteria ferma all'80 per cento. L'energia (carico del sistema, sonda a un minuto) vale per modo, sulla sua finestra: col
ritaglio da 18 a 35 minuti; senza immagine 13 minuti la Q4_K_M, quasi 6 la UD-IQ4_XS, meno di 2 la IQ4_XS (i suoi 21 J sono indicativi); Strata col
ritaglio poco più di 5 minuti (indicativo), senza immagine un minuto e mezzo (non vale). Conti in
`misure/20261209_0544_riassunto_strade/` del laboratorio (`accordo_strade.py`, `costi_arbitro.py`); Strata in `misure/20261209_0648_riassunto_strade/`
(la UD-IQ4_XS) e `misure/20261209_0721_riassunto_strade/` (la Q4_K_M).

| strada | stessa scelta della Q4_K_M, col ritaglio / senza immagine | così come risponde: errori dopo, su 23 | secondi a dubbio | energia netta a dubbio | letti dal disco a dubbio |
|---|---|---|---|---|---|
| Q4_K_M (riferimento) | — | 26 / 24 | 17,5 / 7,3 | 271 / 88 J | 12,4 / 4,6 GB |
| UD-IQ4_XS di Unsloth | 93,3 / 83,3 per cento | 23 / 18 | 12,3 / 2,6 | 255 / 36 J | 6,1 / 1,3 GB |
| IQ4_XS con la mappa | 90,0 / 85,0 per cento | 27 / 17 | 8,8 / 0,81 | 174 / 21 J (indicativo) | 3,3 / 0,16 GB |
| IQ3_XXS con la mappa, tutta nella grafica (corsa dello sviluppo) | 82,5 / 84,2 per cento | 29 / 27 | 2,1 / 0,26 | 134 / 15 J | 0,01 GB |
| Strata con la UD-IQ4_XS (BANCO_OCR § 54.6) | 95,0 / 78,3 per cento | 24 / 15 | 2,56 / 0,72 | circa 113 J (indicativo) / non vale | 14,7 / 6,3 GB |
| Strata con la Q4_K_M (BANCO_OCR § 54.6) | 92,5 / 95,0 per cento | 30 / 22 | 2,72 / 0,79 | circa 95 J (indicativo) / non vale | 17,5 / 7,8 GB |

Che cosa dice. Le compressioni scelgono come la Q4_K_M in una gran parte dei dubbi: la 3 bit nell'83-84 per cento, le due 4 bit nell'83-93. Così come
rispondono, gli errori dopo vanno, su 23 di partenza, da 23 a 29 col ritaglio e da 17 a 27 senza immagine (la 3 bit 27, le due 4 bit più piccole 17
e 18, la Q4_K_M 24; Strata 24 e 30 col ritaglio, 15 e 22 senza immagine): senza un intervallo, su 120 dubbi e 23 errori, non si dice quale
compressione, o quale motore, giudichi meglio. Il costo invece cambia molto: col
ritaglio la 3 bit tutta nella grafica fa un dubbio in un ottavo del tempo della Q4_K_M e con metà dell'energia (senza immagine in un ventottesimo e
con circa un sesto); fra le 4 bit va più svelta chi rilegge meno dal disco (da 12,4 GB a dubbio della Q4_K_M a 3,3 della IQ4_XS con la mappa; il nesso
è dedotto). Strata, con gli stessi file, sceglie come llama.cpp in 116 e 107 dubbi su 120 con la UD-IQ4_XS (col ritaglio e senza immagine) e in 111 e
114 con la Q4_K_M, ed è da cinque a sei volte più svelta col ritaglio, ma legge 14,7-17,5 GB dal disco a dubbio (BANCO_OCR § 54.6; la sua energia
senza immagine, su un minuto e mezzo, non vale). MLX non è stato misurato: la conversione è stata fermata dalla guardia dello swap (BANCO_OCR § 54.7).

### 8.8 Che cosa non è stato fatto

- **I dubbi della prova oltre il prefisso.** Dei 7.483 dubbi locali nuovi ne sono stati giudicati 1.512, il prefisso fissato alle 20:17 col tempo
  della notte (registro, voce 8); gli altri 5.971 no, e fra questi i 3.282 delle 646 pagine-forma della misura sul flusso dove nessun dubbio è stato
  giudicato (§ 8.6). Quanto toglierebbe il voto giudicandoli tutti è dedotto in proporzione, non misurato.
- **Il ritaglio alto (C) solo sullo sviluppo**, per scelta: sulla prova i modi A, B e D (registro, voce 8). Sullo sviluppo non cambiava le
  conclusioni del ritaglio semplice (§ 8.3).
- **Nessuna soglia per materiale.** Il metodo sceglie una soglia per modo sui 723 dubbi, uguale per libri, pagine antiche e digitali (§ 1.5 del
  metodo congelato). Che il voto convenga solo sui
  libri (sulle stampe antiche introduce le «s» lunghe lette «f», § 8.4) è un'idea nata guardando la prova: andrebbe verificata su dubbi nuovi
  (dedotto).
- **Nessun intervallo sulla differenza fra due regole** (ricampionamento appaiato), né sui dubbi né sul flusso: che il voto con due terzi lettori
  faccia meglio di Qwen 4 prudente, o il contrario, non si può dire.
- **Lo studio esplorativo delle righe che legge solo Apple** (metodo, § 1.7; nell'ordine del § 4, dopo la seconda parte): non fatto, per il tempo
  (andava costruito da zero; registro, voce 21).
- **Nelle app non cambia niente**: nessuna regola è stata portata nel codice, che il giro non toccava. La risposta alla domanda è no, e un arbitro da
  35 miliardi di parametri, usato con prudenza, fa circa quanto il piccolo di novembre usato allo stesso modo (207 e 212 errori dopo sulla prova,
  § 8.5).

### 8.9 Per rifare i conti

Laboratorio `~/Developer/scabopdf-mac-lab/qwen4_arbitro_strade_20261208/`: metodo `metodo/METODO_congelato_1911.md` (`35e5f2b0…`), registro delle
deviazioni `metodo/REGISTRO_DEVIAZIONI.md` (23 voci), `DIARIO.md`. **Dati**: `dati/dev_723.jsonl` `5b2383f3…` (i 723 dubbi di novembre),
`dati/dev_723_alto.jsonl` `fb484374…` (gli stessi, coi ritagli alti), `dati/prova_1500.jsonl` `f2586de8…` (il prefisso della prova, 1.512 dubbi),
`dati/fisso_120.jsonl` `0b4bf37f…` (l'insieme fisso). **Motori e pesi**: llama.cpp `8b8662c` (`llama-server` `9f82fab6…`); per i giudici di novembre
b11429 ricompilato (`f870cafd…`), coi loro pesi; Qwen 4 IQ3_XXS con la mappa d'importanza, 13.781.812.896 byte, sha256 `27edf5dc…` (le impronte degli
altri pesi in `registri/impronte_pesi.txt` e nel BANCO_OCR §§ 53.14 e 54.0); recinto senza rete `sandbox_solo_localhost.sb` `0e50c559…`. **Strumenti
dei conti**: `conti_arbitro.py` `c4a5418b…`, `scegli_r1.py` `ad3dab54…`, `scelte_cache.py` `4f9c5f45…`, `confronto_flusso.py` `698a709d…`,
`intervalli_volume.py` `e3c416bf…`, `dubbi_non_giudicati.py` `89123146…`, `costi_arbitro.py` `3fab5bb5…`, `analisi_prova.sh` `0d52c83a…` (rifà i
conti della prova dai giudizi; le impronte valgono dalle 01:14 del 9 dicembre, prima dedotte dalle ore, § 8.1). **Giudizi** in
`uscite/20261208_79799f0_*`: ogni corsa con `comando.json`, `impronte.txt`, `run.log`, `rete.txt`, le sonde e i costi; SMART prima e dopo in
`registri/smart.log`. **Conti** in `misure/20261209_0022_arbitro_sviluppo/`, `misure/20261209_0305_arbitro_prova/` (`conti.json` `d8a6ba1d…`),
`misure/20261209_0300_flusso_confronto/` (`confronto.json` `927bbd3a…`), `misure/20261209_0340_intervalli_volume/`,
`misure/20261209_0544_riassunto_strade/`, `misure/20261209_0648_riassunto_strade/` e `misure/20261209_0721_riassunto_strade/` (le strade sull'insieme
fisso). Per la misura sul flusso,
l'officina della build 6 `20261129_933867f_mac5+` (la stessa del 29 novembre).
