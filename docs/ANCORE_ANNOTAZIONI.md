# Ancore per contenuto delle annotazioni, rete sulle annotazioni, offerta di rielaborazione

> Giro del 2026-10-07 (pomeriggio), HEAD di partenza `ba5643b` (build 47 su TestFlight). Doppio riferimento iOS 27 / 26.5.
> Principio di prodotto (`LAYER2_PRODUCT_DECISIONS.md` § 12.14): **un'annotazione non si sposta mai in silenzio**; dopo
> qualunque rielaborazione o è al suo posto, verificato, oppure l'app lo dice. Nessun testo dei volumi in questo documento.
> Laboratorio fuori repo: `~/Developer/scabopdf-gen-lab/` (`reti/annotazioni_*`, `annotazioni/<foto>/`, `logs/`).
> **Etichette di prova**: **(1)** campo; **(2)** fonte; **(3)** dedotto; **(4)** non verificato.

## 1. Censimento delle identità instabili (1, codice)

Tutto ciò che nell'app si aggancia a un identificativo che cambia con l'elaborazione (`node_N` sequenziale del Layer 1,
suffisso di granularità `#k`, indice del segmento nel flusso):

| Elemento | Agganciato a | Dopo una rielaborazione (prima di questo giro) | In questo giro |
|---|---|---|---|
| Segnalibro (`Bookmark`) | id del segmento + indice di ripiego | atterrava su un altro passo **in silenzio** (sonde del giro testatine) | **ancora per contenuto**; orfano dichiarato |
| Sottolineatura (`UnderlineSpan`) | id del segmento + indici di parola | idem, e indici di parola invalidi se il testo cambia | **citazione con contesto** (impronte); orfana dichiarata, non resa, non blocca la selezione |
| Posizione di lettura | indice del segmento | scivolava o cadeva oltre la fine | **ancora per contenuto**; se non ritrovata, inizio della pagina d'origine **e lo si annuncia** |
| Posizioni delle due metà dello split | sono le posizioni dei documenti | come sopra | coperte dall'ancora di posizione (le metà salvano l'ancora) |
| Tag | UUID globali, appesi ai segnalibri | stabili | nulla da fare |
| Vista globale segnalibri per tag | il segnalibro | come il segnalibro | dichiara «da ricollocare»; il salto a un'orfana va alla pagina d'origine |
| Salti nota ↔ richiamo (§ 7.12) | indici calcolati sui segmenti a ogni apertura (`noteCallLinks`) | ricalcolati: mai salvati | nulla da portare |
| Consultazione Rapida — albero | in cache con il contenuto | rigenerato con il contenuto | nulla da portare |
| Consultazione Rapida — rami espansi | `UserDefaults`, per id d'intestazione | dopo la rielaborazione possono aprire rami diversi (solo aspetto, nessun contenuto) | **non portato**: residuo cosmetico dichiarato (§ 8) |
| Ricerca | titoli dei documenti | stabile | nulla da fare |
| Ultimo documento aperto, Recenti, collocazioni | UUID del documento | stabile | nulla da fare |
| Mappa pagine (`pageMap`) | in cache con il contenuto | rigenerata | nulla da fare |
| Dottrina Inline | flusso a sé, posizione non salvata | — | nulla da fare |

## 2. Le ancore (`ScaboCore/ContentAnchor.swift`, `AnnotationReanchoring.swift`)

**Disegno.** Un'ancora guarda al **contenuto** del segmento attraverso **impronte** (SHA-256 troncato a 16 byte) di un
testo **normalizzato** (minuscole, solo lettere e cifre Unicode: spazi, punteggiatura, trattini di sillabazione, segnaposto
spariscono). Per segmento: impronta intera, delle prime e delle ultime **64** lettere, scala di prefissi a 128/256/512/1024
lettere; pagina del file originale; rango fra i testi identici entro la finestra di pagine; indice di lettura come
suggerimento. Per la sottolineatura: l'ancora del segmento più l'impronta della citazione normalizzata con 16 lettere di
contesto prima e dopo. È il modello W3C delle annotazioni web (selettore per citazione + selettore per posizione come
suggerimento) adattato a due vincoli nostri: nessun testo nell'ancora, tolleranza alle differenze fra generazioni.

**Scala di confidenza, tarata sul danno** (ricollocare con sicurezza nel posto sbagliato è peggio di un'orfana):
`exact` 1,0 (impronta intera) · `contained` 0,95 (il vecchio testo sta **a un'estremità** di un segmento nuovo più lungo
di almeno 64 lettere: fusione; per il corpo e i pezzi della stessa nota anche **dentro** o **a cavallo**, § 2-bis) · `headAndTail` 0,9 (stessa testa e stessa coda, interno diverso: ordine delle righe) ·
`headOnly` 0,8 (il nuovo segmento è un **pezzo iniziale** del vecchio, ≥ 128 lettere, verificato sulla scala di prefissi:
spezzatura). Soglia 0,8. Quando la pagina d'origine è nota (sempre, per i PDF: il corpus non ha segmenti senza pagina),
**ogni** riscontro, anche esatto, vale solo entro ±2 pagine (±1 sotto le 64 lettere) e mai su un candidato senza pagina;
senza pagina d'origine un riscontro esatto unico è accettato ovunque; fra gemelli identici nella finestra decide il rango **solo** se la finestra ne
ha ancora lo stesso numero. Tutto il resto — sola coda, testo corto non ritrovato, candidati equivalenti, gemello sparito,
riscontro lontano — è **orfano**.

**Ogni regola ha avuto il suo caso sbagliato prima** (1): le prove al contrario della rete (§ 4) hanno bocciato in ordine
la finestra a 32 lettere (titoli brevi e note formulari dei codici ritrovati nei loro simili vicini), il riscontro esatto
senza finestra di pagine (la nota ripetuta alla lettera cento pagine dopo), il rango per sola pagina (gemelli su pagine
vicine), la fusione «dentro» un segmento (un titolo citato nel sommario), la fusione di poche lettere (la testatina =
titolo del paragrafo + folio), la spezzatura senza scala (due voci di bibliografia dello stesso autore con 64 lettere
comuni). Esito finale: zero ricollocazioni sbagliate (§ 4).

**Requisiti** (1, dalla rete): spazi diversi fra 26 e 27 → normalizzazione (altra generazione: 0 sbagliate); sillabazioni
ricomposte → normalizzazione; ordine delle righe → `headAndTail`; nodi spezzati/fusi → `headOnly`/`contained`; testatine
tolte → orfane (sono testo che non c'è più); titoli nuovi → nessun effetto (non si ancora nulla a un testo che non c'era).

**Compromesso sul testo** (3). L'ancora pensata per viaggiare fra iPad e Mac porta solo impronte, ruolo, pagina e indici:
nessun testo dei volumi (verificato: un test controlla che il JSON delle ancore di segmento e di citazione non contenga
nessuna parola del testo). Le impronte non sono un segreto: per un testo breve (una citazione di poche lettere, un titolo
corto) si possono indovinare per dizionario — non è una riproduzione, ma va saputo. Il
prezzo: non si misura una somiglianza «quasi uguale» (Levenshtein, ricerca sfocata) — una finestra coincide o no. Lo si
compensa con più finestre e con la scala; il residuo è un tasso di orfane più alto di quello di un'ancora a testo pieno,
che però si dichiara sempre. I campi `preview` del segnalibro (12 parole) e della sottolineatura (10 parole) restano nella
libreria locale come oggi; quando le annotazioni viaggeranno, andranno esclusi dal canale o sostituiti dal nome dato
dall'utente (decisione futura, § 10 del referto).

**Migrazione** (1, test): le annotazioni create prima delle ancore ricevono l'ancora gratis alla prima apertura dalla cache
(contenuto fermo: gli id sono ancora veri), prima di ogni rielaborazione offerta e prima della rielaborazione unica dei
volumi enormi con la cache pesante delle build precedenti; mai su un'orfana. A ogni apertura, inoltre, una **verifica**
confronta l'impronta del segmento puntato con quella dell'ancora e, al primo disaccordo (rielaborazione interrotta), riancora
tutto per contenuto. Quelle che non l'hanno (libro mai
riaperto, cache mancante) diventano **orfane**, mai risolte per id. Niente codice di compatibilità permanente: i campi sono
opzionali additivi della libreria; il formato della cache resta 6.

**Costo** (1 sul Mac, 4 sul dispositivo): costruzione dell'indice in coda a ogni apertura, fuori dal thread principale;
sul corpus, mediana ~70 ms, massimo ~1,4 s (codici, ~47.000 segmenti), misurati dal runner di rilascio sul Mac. Memoria:
tre impronte per segmento più il testo normalizzato di ogni segmento (l'indice lo tiene per le fusioni): dell'ordine della
dimensione del testo del libro. Sul dispositivo né tempo né memoria sono misurati (4).

**I segni agli estremi (28 dicembre 2026).** L'impronta di una citazione è fatta di sole lettere e cifre, e fino alla build 79 una sottolineatura che
cominciava o finiva con una parola di soli segni (una virgoletta o una lineetta staccata) non ne aveva nessuna: a ogni rilettura si perdeva di vista, anche
col testo identico. Ora l'impronta va dalla prima all'ultima parola con una lettera o una cifra, e l'ancora conta quante parole di soli segni stavano prima e
dopo (`signsBefore`, `signsAfter`): si rimettono quando la citazione si ritrova, al più tante quante erano e solo se ci sono ancora. Un tratto di soli segni in
mezzo a una sottolineatura su più elementi (un fregio) non ha ancora e lo dice (`UnderlineSpan.onlySigns`): non fa perdere gli altri tratti, e torna se accanto
a loro c'è ancora un elemento di soli segni. Una sottolineatura di soli segni resta da ricollocare: non ha niente da cui ritrovarsi.

**Le risorse visive si ritrovano per dove stanno (28 dicembre 2026).** Molte dicono la stessa parola («Tabella»), e per testo si distinguevano solo per rango:
se fra due letture ne nasceva una e ne spariva un'altra, un segnalibro passava in silenzio alla vicina. L'ancora di una risorsa porta adesso la sua regione
(`ContentAnchor.region`: pagina e riquadro) e si risolve solo con quella: stessa pagina e riquadri che si coprono almeno per metà, se no è da ricollocare. Le
ancore di prima la prendono alla prima apertura. Un segnalibro messo su una cella, quando il testo della tabella esce dal flusso (decisione 56), è da ricollocare.

**Alternative scartate.** (a) Id stabili nel Layer 1 (hash del contenuto come id del nodo): cambierebbe il formato della
cache e i confronti byte-identici delle reti, e non risolve fusioni e spezzature. (b) Ancora a testo pieno (W3C puro, con
ricerca sfocata): più robusta, ma porta testo dei volumi, vietato per ciò che viaggia. (c) Pagina + offset: fragile a ogni
ricucitura fra pagine. (d) Riancoraggio per somiglianza con punteggio continuo: senza testo non si calcola; e un punteggio
continuo invita a ricollocare «quasi» sicuro — il contrario della taratura sul danno.

## 2-bis. Pezzi di mezzo e blocchi a cavallo (giro «prova 4, segnalibri e sigle», 2026-11-11)

**Il problema.** Dalla build 65 la granularità scelta conta davvero (LAYER2 § 7.7), e cambiandola i blocchi del corpo si
fondono o si spostano: un segnalibro su un **pezzo di mezzo** di un blocco più ampio (né all'inizio né alla fine) o su un blocco
che la granularità nuova mette **a cavallo** di due restava «da ricollocare» (residuo dichiarato della build 65: dal 10 al 26 %
dei segnalibri di corpo campionati, tornavano al ritorno). La regola delle estremità (una fusione incolla, non inserisce nel
mezzo) è giusta per i titoli, non per il corpo, che la granularità raggruppa proprio così.

**La regola (passo 3-ter della risoluzione, `ContentAnchor.swift`).** Solo per la famiglia del corpo (i ruoli che la granularità
raggruppa) e per i pezzi della stessa nota:
- il vecchio testo INTERO dentro un segmento nuovo, in un punto qualunque: impronta intera verificata (non solo testa e coda),
  inizio e fine a confini di parola, **una sola** posizione in un solo segmento della finestra di pagine (quelle che il
  segmento copre); con meno di 64 lettere in più, solo se il vecchio testo è fatto di frasi intere del nuovo (la testatina =
  titolo + folio resta orfana: la prova al contrario l'aveva mostrato per le estremità);
- oppure a cavallo di segmenti consecutivi della famiglia, cominciando dentro il primo (`regionChain`): segnalibro e posizione
  vanno nel pezzo che porta la PARTE MAGGIORE del vecchio testo (a parità il primo) — un vecchio blocco che comincia con l'ultima
  parola di un blocco nuovo non porta chi ascolta all'inizio del blocco di prima —, le citazioni si cercano in tutta la catena;
- mai se, quando l'ancora è nata, il testo stava già dentro un altro segmento della sua famiglia (campo additivo
  `interiorElsewhere`, coniato da ora; le ancore di prima, senza il campo, si ritrovano con la sola condizione dell'unicità);
- l'ancora d'origine resta (livello «contenuto»): tornando alla granularità di prima si ritrova il suo pezzo, esatto.

**Tre rifiniture trovate dalla misura.** (a) Il passo «testa e coda» cede al «contenuto» quando lo stesso segmento contiene il
vecchio testo intero a un'estremità: un pezzo in coda che ripete l'inizio del blocco (un titolo ripetuto in una bibliografia)
non è un interno ritoccato, e la citazione si cerca nel suo tratto. (b) Se il vecchio testo compare **più volte** nel segmento
ritrovato (una clausola ripetuta alla lettera in due commi), il tratto è ambiguo (`ambiguousRegionStarts`) e una citazione resta
da ricollocare: prima finiva in silenzio sul gemello. Il segnalibro e la posizione vanno sul segmento solo se il vecchio testo vi sta
a un'estremità (passo 3: il segmento è unico); dentro o a cavallo (passo 3-ter) vale la posizione unica, e restano da ricollocare.
Il passo 3-ter non si applica mai a un testo che alla nascita dell'ancora aveva gemelli esatti nella finestra (`windowCount`), e
`interiorElsewhere` si conia sulle pagine che i segmenti coprono, come la ricerca (revisione indipendente, R1). Fondendo le
annotazioni di un pacchetto del Mac, due segnalibri sullo stesso blocco sono un doppione solo se il loro passo comincia nello
stesso punto (R2). La verifica d'apertura riconosce senza rifare la risoluzione un'ancora conservata che sta intera nel segmento
puntato (R3: 0,02 s per 256 segnalibri, prima circa 1,9 s per 200). Un segnalibro con l'ancora conservata tiene la pagina del suo
passo, non quella d'inizio del blocco (R6). (c) Le
citazioni si cercano solo nel tratto del vecchio testo, anche a cavallo; il ripiego sui blocchi vicini vale solo per un pezzo
iniziale in cui la citazione non c'è, mai per una citazione ambigua; due span della stessa citazione separati solo da parole
senza lettere (una lineetta) tornano uno.

**Il giudice della rete, adattato** (§ 4). Una ricollocazione dentro un blocco ampio può stare qualche pagina dopo l'inizio del
blocco (nei documenti con poco testo per pagina, un blocco da 1.200 caratteri copre anche cinque pagine): il giudice misura ora
la distanza dalle pagine che il segmento ritrovato copre, non dalla sola prima; la finestra comune di 32 lettere resta richiesta,
e un gemello lontano resta lontano. E quando i due flussi hanno lo stesso testo (un cambio di granularità) giudica per posizione
nel flusso, esatta (revisione indipendente, R5; § 4).

## 2-ter. Le lettere tornate col loro segno (giro «la voce e le note personali», 2027-01-01, cura 83)

La cura 83 rimette una lettera greca, o una cifra, dove il PDF dava un codice di uso privato. Il codice non aveva impronta, la lettera sì: l'impronta
dell'elemento cambia. Senza rimedio, in v38 (1): 114 elementi su 1.583 senza segnalibro e 1.244 sottolineature possibili su 7.441 da ricollocare.

**Il rimedio.** L'ancora porta anche l'impronta che il suo elemento avrà coi segni al loro posto (`ContentAnchor.withSigns`, `QuoteAnchor.withSigns`, campi additivi). Si
conia finché la lettura di prima è ancora in cache: la completa `mintMissingAnchors`, che ogni strada di rielaborazione chiama prima di sostituirla. Il codice da solo non
dice se è di Symbol o di Wingdings, che non ha lettere: le impronte possono essere due, e vale quella che coincide. Anche un elemento senza codici può averla, se accanto
aveva un gemello che gemello non è più. Nell'altro verso (il ritorno alla lettura di prima) si guarda il tratto di pagine attorno, coi segni al posto dei codici.

**Le regole.** Si guarda solo dove ci sono quei codici: un libro col greco suo segue la strada di sempre. Vince il riscontro migliore; a pari livello quello coi segni.
Fra gemelli il rango vale solo sulla stessa pagina. Una citazione ritrovata su un codice senza impronta diventa un tratto di soli segni che tiene la sua ancora.
All'apertura si riancora una volta sola.

**Le misure (1).** Dodici libri che cambiano, quattro livelli: ogni segnalibro al suo posto, ogni sottolineatura ritrovata, zero altrove. Un libro di 47.000 elementi con
tre codici: 22 millesimi in più all'apertura; con 3.000 codici e quaranta segnalibri 573, una volta sola.

**Due strade scartate.** Cercare in un secondo indice senza lettere greche: in un libro col greco suo un segnalibro orfano finiva in silenzio sulla voce vicina (prima
revisione). Un secondo indice del libro intero: più di cinque secondi sul filo principale (seconda revisione).

## 3. Nell'app

Conio all'apertura (indice in coda), a ogni segnalibro, sottolineatura e salvataggio di posizione (anche nelle metà dello
split); conio delle ancore mancanti a contenuto fermo; riancoraggio quando l'apertura ha dovuto rielaborare (cache assente)
e nell'offerta; verifica a ogni apertura. Le citazioni si cercano solo a confini di parola. Orfane: segnalibri in coda alla lista con «Da ricollocare» (anche nell'etichetta VoiceOver), stessa
dichiarazione nella vista globale per tag; il salto a un'orfana porta all'inizio della pagina d'origine e lo annuncia;
sottolineature orfane salvate, non rese, mai d'ostacolo a una sottolineatura nuova; posizione non ritrovata → inizio della
pagina, annunciato alla riapertura.

## 4. La rete sulle annotazioni (`app/ios/scripts/rete_annotazioni.sh <foto>`)

Entra fra le reti fisse di ogni build, dopo `rete_generazioni.sh`. Per ciascuna generazione e per i 52 volumi conia sulla
linea di base segnalibri sintetici su **ogni ruolo** (fino a 12 per ruolo, equispaziati: corpo, note, continuazioni di nota,
titoli di ogni livello, articoli, sommari, elenchi, letteratura, …) e 40 citazioni; li riancora su (i) la catena attuale,
(ii) l'altra generazione, (iii) la catena della build 44 (ricostruita compilando ScaboCore a `8e47592~1`); e li sottopone a
tre **prove al contrario**: testo sostituito (devono diventare orfane), testi unici scambiati a coppie (l'ancora deve
seguire il testo), segmento inserito in testa (tutti scalano di uno, nessuno si perde). Giudice indipendente dal meccanismo
(`generazioni/rete_annotazioni.py`): una ricollocazione è **sbagliata** se il passo ritrovato non condivide con l'originale
una finestra di 32 lettere o sta a più di 2 pagine, o, nelle prove, se l'esito non è quello atteso. Criterio: **zero
sbagliate**; le orfane si contano. Emette anche la tabella dei volumi la cui sequenza dei nodi cambia (`sequenza_nodi.py`),
da allegare al referto di ogni build. Dal giro «prova 4, segnalibri e sigle» (2026-11-11): quando i due flussi hanno lo stesso
testo (un cambio di granularità della stessa catena) il giudizio dei segnalibri si fa per POSIZIONE NEL FLUSSO, esatta (il segmento
dove il passo comincia; a cavallo, se comincia dentro un segmento, quello con la parte maggiore); negli altri confronti la distanza
di più di 2 pagine si misura dalle pagine che il segmento ritrovato copre, non dalla sola prima. Dal giro «verifiche e rifiniture»
(2026-12-22) la rete guarda anche le annotazioni **appena nate**: (a) il **conio**, cioè che ce ne siano quante se ne aspettano, e che
ogni citazione scartata lo meriti (davvero ambigua, le stesse parole con lo stesso contesto due volte nel segmento, oppure con la prima
o l'ultima parola senza lettere): il giudice lo ricontrolla sul testo; (b) l'**identità**, cioè che ognuna si ritrovi nella lettura che
l'ha coniata, dove un'orfana è un errore. Prima una citazione che l'app non sapeva più ritrovare si scartava come ambigua, contata e mai
giudicata: un guasto voluto (fra testi identici, sempre il primo invece di quello annotato) dava verde.

**Esito sulla catena finale (fotografia `ancore`)** (1, `reti/annotazioni_ancore_ios27.md` e `_ios265.md`): 312 righe su 312
verdi per generazione. iOS 27: catena attuale 2.771/2.846 segnalibri ricollocati, 75 orfani, **0 sbagliati**, citazioni
1.979 ok / 8 orfane / **0 sbagliate**; altra generazione 2.741/2.846, **0 sbagliati**; catena b44 2.536/2.846, 310 orfani,
**0 sbagliati**; prove al contrario 7.105/8.538 ricollocati, 1.433 orfani, **0 sbagliati**, 0 citazioni sbagliate. iOS 26.5:
2.762/2.833, **0**; b44 2.528/2.833, **0**; prove 7.046/8.499, **0**. Orfani della catena attuale per ruolo (27): NOTE 54/434
e HEADING_1 12/174 — le testatine che la cura delle build 47-48 ha tolto (testo che non c'è più), BODY 3/615, HEADING_2/3
1-2, ARTICLE_HEADER 0/24, HEADING_4 0/294. «Evitabili» 10 (stima per eccesso: testo ancora presente in B, unico): 7 righe
ricorrenti di v01-v02 tolte come testatina salvo la prima occorrenza (l'orfana è giusta), un LIBRO del Codice penale
ritrovato 1.400 pagine dopo, un gemello di v37, una nota di 5 lettere di v39.

## 5. L'offerta di rielaborazione (`ScaboApp/ReprocessOffer.swift`, `ScaboCore/Reprocessing.swift`)

*Dal 23 dicembre 2026* l'offerta c'è anche sul Mac (LAYER2 § 12.16, decisione 54): la politica, le cure e le loro parole stanno in
`CureOffer` (ScaboChain), e le due app hanno ciascuna le sue schermate. Qui sotto quella dell'iPad.

Politica (§ 12.13): si offre, non si impone. Riguarda i libri PDF elaborati con una catena precedente all'ultima cura «da
offrire» (etichetta `processedAppBuild` assente o minore di 48, e diversa dalla build in uso) o con un'altra versione
maggiore del sistema; e **solo** se la generazione corrente è validata dalla build in uso (oggi 26 e 27). Ingressi: riga
«Lettura migliore disponibile per N libri» in Home (solo se N > 0) → elenco; «Lettura migliore disponibile…» fra le opzioni
del libro; riga di stato nel referto. La schermata dell'offerta dice in parole semplici cosa cambia (le cure dalla build
del libro in poi), quanto tempo serve (stima per numero di pagine), cosa succede alle annotazioni (con i numeri del libro).
Il fuoco parte dal titolo. Accettare richiede **due gesti**: «Rielabora…» e poi la conferma in un avviso il cui pulsante
preferito è «Annulla». Prima di elaborare: conio delle ancore mancanti sul contenuto di adesso, poi la cache diventa
`<id>.prev.json` e lo stato (annotazioni, posizione, etichetta) `<id>.prev-state.json`. Elaborazione nella schermata
dedicata (§ 12.9); riancoraggio fuori dal thread principale; esito in parole semplici con tre scelte: «Tieni la nuova
lettura» (con conferma: cancella la lettura di prima), «Torna alla lettura precedente» (le annotazioni fatte nel frattempo
non si perdono: si riancorano sul contenuto di prima o restano «da ricollocare»), «Decidi più tardi». Annullamento o errore:
il libro resta esattamente com'era; una copia precedente rimasta da un'elaborazione interrotta si riconosce (etichetta
invariata) e si cancella da sola.

Prove (1): 6 test ScaboCore sulla politica e sul ritorno; test app sulla copia precedente (messa da parte, ritorno,
conferma; una seconda messa da parte non sovrascrive la lettura di partenza; il ritorno non perde le annotazioni nuove);
test d'interfaccia su iPhone 16 iOS 26.5 e iOS 27 con audit di accessibilità su Home con l'offerta, elenco, offerta,
conferme, esito e vista dei segnalibri con un'orfana. Sugli avvisi di sistema si sopprimono solo i rilievi su viste interne
che XCUI non risolve (elemento nullo); un rilievo su un elemento risolto resta un fallimento.

## 6. Rifinitura v39 (Parte 5)

Su due pagine il lettore di sistema fonde la testatina (9,5 pt, sulla riga del folio) con le lettere di un elenco del corpo
(11,3-11,5 pt). La cura del giro testatine toglieva la riga e con lei le lettere. Guardia la più stretta possibile
(`carriesBodyListMarkers`): una riga di banda con uno span **a taglia di corpo** fatto **solo** di marcatori d'elenco
(`a)`, `iv)`) non si toglie. Doppia rete (1): rispetto alla fotografia precedente cambia **solo** v39, su entrambe le
generazioni; blocchi persi rispetto alla base 2 → **0**; misura invariata (719 / 803); 0 parole inesistenti nuove.

## 7. Residui
- Rami espansi della Consultazione Rapida: legati agli id d'intestazione, dopo una rielaborazione possono aprirsi rami
  diversi (solo aspetto).
- Sottolineature orfane: salvate ma invisibili; non c'è ancora una vista per ricollocarle (le si ritrova tornando alla
  lettura precedente o rifacendole).
- Costo dell'indice sul dispositivo non misurato (4).
- L'offerta rielabora un libro alla volta (scelta voluta: niente rielaborazioni a raffica su un dispositivo con poca memoria).
- Rischi teorici di ricollocazione sicura nel posto sbagliato, non osservati nella rete: un gemello identico che sparisce
  mentre un altro compare nella stessa finestra (il conteggio torna e il rango può indicare l'altro); una chiusura dell'app
  fra la scrittura della cache e il riancoraggio quando le annotazioni non avevano ancora l'ancora e mancava la cache.
- Riancoraggio sul thread principale quando l'apertura di un volume enorme rielabora (una volta): ~1,4 s sul Mac.
- Le ancore coniate prima della build 66 non hanno `interiorElsewhere`: dentro e a cavallo si ritrovano con la sola condizione
  dell'unicità (misurato nell'andata e ritorno con le ancore spogliate del campo: 0 sbagliati e 0 silenziosi su ogni giro).
- Rischio teorico preesistente, non osservato e non peggiorato: al passo 3 (estremità) un testo con gemelli esatti alla nascita
  si ricolloca ancora a un'estremità di un segmento più lungo; la guardia `windowCount` vale per il 3-ter.
- Quasi gemelli per testa e coda (residuo della build 65, non cambiato): nella prova al contrario «orfana» della rete, con A sulla
  segmentazione della build 65 a 600, in un volume di rivista un pezzo di nota col testo sostituito trova per testa e coda un pezzo
  quasi gemello tre segmenti prima. Il passaggio vero (build 65 → cura allo stesso livello) è verde su quel volume. Cura proposta:
  un segno al conio («quasi gemello per testa e coda nella finestra») che escluda il passo «testa e coda» per quell'ancora.
- L'offerta della cura 66 è misurata per libro sulle quattro granularità insieme, non per livello: un libro identico solo al suo
  livello riceve l'offerta, e accettandola ottiene la stessa lettura (giro «prova 4, segnalibri e sigle», § 7 del referto).
- La cura 67 (giro «modulo e sommario», 2026-11-21) cambia sul banco un solo volume, per un elemento «risorsa visiva» in più:
  passando dalla lettura della build 66 a quella nuova le annotazioni restano al loro posto; tornando alla lettura di prima, un
  segnalibro messo sulla figura nuova resta «da ricollocare» (dichiarato: la figura nella lettura di prima non c'è). Le risorse
  visive restano un mondo separato dal testo: «Estrai come immagine» ritaglia i riquadri nello spazio della lettura che li ha
  salvati (livello delle cure della lettura), così una lettura di prima non dà ritagli spostati.

### 7.1 Testo del titolo ripetuto nel corpo (osservato e curato, 2026-10-08)

**Osservato (campo).** Con le basi del laboratorio promosse alla foto `v7`, la prova al contrario «orfana» è diventata rossa su
entrambe le generazioni, perché il campione sintetico comprende ora i titoli del giro finale:
- **DPC v29, 2 segnalibri su titoli d'articolo (H2).** Tolto il titolo, l'ancora finiva per contenimento nel blocco di corpo
  della pagina prima (titolo + traduzioni), che lo ripete in testa. Quel blocco lo conteneva già quando l'ancora è nata: non è
  una fusione.
- **DeJure, 3 citazioni.** Erano su segmenti con gemelli identici nel volume (una riga di rinvio alla sentenza ripetuta tre
  volte, una nota ripetuta nove), di cui la prova aveva sostituito un gemello. L'orfana è la prudenza voluta dei gemelli; il
  giudice della rete la accettava per i segnalibri ma la contava come errore per le citazioni.

**Cura.** Due regole decise quando l'ancora viene coniata, con due campi opzionali dell'ancora (`nil` nelle ancore coniate prima,
che si comportano come prima; JSON identico per le ancore senza doppioni):
1. `containedElsewhere`: il testo stava già a un'estremità di un altro segmento più lungo della finestra → il riscontro per
   contenimento non vale per quell'ancora.
2. `familyTwins`: gemelli esatti nella finestra con un'altra famiglia di ruolo (titoli contro tutto il resto: il titolo di una
   massima DeJure è anche la prima frase del corpo) → rango e conteggio nella famiglia dell'ancora; se l'impronta resta solo
   nell'altra famiglia, orfana.

Nel giudice (`rete_annotazioni.py`), la citazione orfana nella prova «orfana» il cui segmento ha un gemello nel volume davvero
sostituito dalla prova conta come prudente, come il segnalibro; la stessa condizione stretta vale ora per i segnalibri (prima
bastava avere gemelli), su rilievo della verifica indipendente. Una ricollocazione sbagliata resta errore.

**Scartata la regola generale «solo fra segmenti dello stesso ruolo».** Avrebbe reso orfane ricollocazioni giuste fra ruoli
diversi prodotte dalle cure delle build 47-50: un'etichetta passata da corpo a titolo, le traduzioni della DPC passate da righe
H3 al blocco di corpo. Avrebbe anche fatto fallire la prova «scambio», che porta un testo dentro un segmento di altro ruolo.

**Reti (campo, foto `prom` contro le basi `v7`, entrambe le generazioni).**
- Prova «orfana»: segnalibri sbagliati 2 → 0, citazioni sbagliate 3 → 0.
- «Scambio» e «scorri»: invariate, verdi.
- Confronti reali invariati ancora per ancora: catena 3.081/3.081 (iOS 27) e 3.068/3.068 (26.5), altra generazione 30 e 22
  orfane, catena b44 863 e 862 orfane, 0 sbagliate. Nessuna orfana nuova.
- Nella prova «orfana» cambiano esito 4 ancore per generazione: i 2 segnalibri della DPC diventano orfani; 2 segnalibri intatti
  (DeJure ST+MM e v37), prima orfani prudenti per un gemello dell'altra famiglia, ora si
  ricollocano esatti e giusti.
- Test: `ContentAnchorTests` (3 nuovi, con prova al contrario: con il campo azzerato torna il comportamento di prima); ScaboCore
  776 e ScaboAppTests 139 (9 saltati) verdi.
- Verifica indipendente (sotto-agente, solo diff e numeri): nessun rilievo bloccante; su 10.143 ancore coniate, 35 portano i campi
  nuovi (28 gemelli di famiglia, 7 contenimento) e le altre hanno JSON identico; ancore vecchie riancorate col codice nuovo con
  esiti identici in 624/624 esecuzioni. Rischi dichiarati: una fusione vera di un testo che stava già in testa a un blocco vicino
  diventa orfana dichiarata (0,35 % delle ancore, nessuna perdita fra i 343 riscontri per contenimento della catena b44); un
  elemento gemellato che una cura futura spostasse fra titolo e testo diventerebbe orfano invece di seguire il rango.

La cura entra nella build successiva alla 50.
