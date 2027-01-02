# Registro storico delle misure

> Aperto il 28 novembre 2026 (giro «scansioni, ricerca e build»), su richiesta del maintainer: per ogni misura che conta per lo
> speciale radiofonico sugli OCR, una riga per ogni versione già misurata, con il commit, la correzione che ha causato il cambiamento
> e il paragrafo da cui viene il numero. Mostra con i numeri l'effetto di ogni cambiamento del software. **Solo numeri**: nessun testo
> dei volumi, nessun nome di file d'origine, nessun nome d'autore. I valori già misurati vengono dai report e dalla storia del repo,
> senza corse nuove; la storia si ferma alla migrazione a Swift (prima l'architettura era un'altra e i confronti non sarebbero
> omogenei). Dove un confronto non è omogeneo (materiale o metro diversi) lo si dice invece di mettere i numeri in fila. Etichette: i
> numeri sono **fonte** (il paragrafo indicato, alla data del suo commit) salvo dove detto; **dedotto** dove una riga lega una misura a
> una build senza una corsa su quella build. Le righe del 28 novembre portano le misure del giro «scansioni, ricerca e build», sul codice
> delle build 68 dell'iPad e 5 del Mac (`5ef516d`) o sui commit indicati; ciò che manca lo completa il giro di misura sulle build nuove
> (sezione 9). Hash del giro del 28 novembre: alcuni stati del laboratorio portano gli hash di prima
> della riscrittura del ramo delle scansioni (corrispondenze nel laboratorio, `giro_scansioni_ricerca_build_20261128/registri/`): `a688328` →
> `da53d1e`, `b3017e4` → `bd0a3c7`, `2bdba4d` → `cff16db`, `8aba576` → `fdbf30e`, `965c233` → `d07eb23`, con lo stesso codice.

## 1. Le versioni

| versione | commit | data | che cosa cambia nelle misure di questo registro |
|---|---|---|---|
| iPad build 66 | `814b562` | 2026-11-11 | (riferimento iPad prima della linea delle scansioni del Mac) ricerca solo per frase intera |
| Mac build 2 | `d4d4d60` | 2026-11-18 | prima via delle scansioni del Mac: Apple + Heron; GLM con la guardia stretta |
| (laboratorio) | `738342d`, `89924eb`, `9b588fd` | 2026-11-18/19 | stessa via della build 2: nessun commit sui percorsi della via fra `d4d4d60` e `738342d` (campo, `git log`); `89924eb` e `9b588fd` aggiungono solo punti d'osservazione spenti, identità al byte provata (BANCO_OCR § 18) |
| (laboratorio, «fotografia») | `13d02d9` | 2026-11-20 | la via della build 2 più la correzione delle pagine ruotate e col riquadro spostato (`cbb1eb3`): cambia solo quelle pagine |
| Mac build 3 | `4e470ce` | 2026-11-21 | tabelle annunciate (variante D), GLM senza la guardia stretta (variante B + filtro della notazione + protezione dalle righe ripetute), segno di paragrafo (BANCO_OCR § 44) |
| Mac build 4, iPad build 67 | `8d05735` | 2026-11-21/22 | modulo dell'impaginazione con la pagina come si mostra (cura 67), sommario fittizio corretto nel tronco comune (BANCO_OCR § 45) |
| (laboratorio) | `bc6605a` | 2026-11-24 | stessa catena della build 4 (solo documenti e laboratorio dopo `8d05735` fino a qui) |
| (laboratorio, non caricata) | `e6b2cdf` | 2026-11-26 | ricerca per parole pesate, blocco corto, salto per numero (decisione 29); letture del banco identiche al byte (CARRYOVER 2.74 e referto del giro «la ricerca»; il BANCO_EMBEDDING § 12 non lo dice: citazione corretta dal doppio controllo, § 10) |
| Mac build 5 | `5ef516d` (main; regola delle colonne da `fdbf30e`, nel laboratorio `8aba576`) | 2026-11-28 | griglia delle tabelle sulle scansioni, innesto delle regioni di Heron (colonne → corpo, righe di tabella → non classificate), Xiaomi-OCR-0 nel motore (voce provvisoria); `d07eb23` aggiunge la protezione dai blocchi ripetuti, solo per Xiaomi; `d339b2b` glosse in tabella non classificate e filetti dal primo pixel scuro; `0b7d62c` e `b978628` il titolo corto accanto a una glossa diventata corpo resta a sé (BANCO_OCR § 48; le ultime tre misurate sul codice di main il 28 pomeriggio, in fondo al § 48) |
| iPad build 68 | `5ef516d` (main; la sezione da `94f8889`) | 2026-11-28 | prima build con la ricerca della decisione 29 (passi per parole pesate, blocco corto, salto per numero, da `e6b2cdf`); sezione «Ricerca» nelle Impostazioni: predefiniti prima le esatte, 20 passi, annuncio breve (`60f66ff`, più le correzioni della revisione: l'elenco non cambia, BANCO_EMBEDDING § 13) |
| iPad build 69, Mac build 6 | `27fcecb` (main; il codice delle app da `0e97857`) | 2026-11-29 | ricerca: «prima la frase esatta» predefinito nella libreria, tutte le parole contate in una passata sola (stessi risultati; tempi nella sezione 6); Mac: tempo massimo della lettura di Apple per pagina, nuovo tentativo, pagina detta non letta; letture del banco e degli estratti identiche al byte alla build 5 (234 su 234: RELEASE_TESTFLIGHT, voce della build 6 del Mac) |
| iPad build 70, Mac build 7 | `1d046fa` (main; il codice delle app da `1196c4c`) | 2026-12-09 | sistema minimo 26 (decisione 43); il testo chiaro su sfondo scuro letto nei soli documenti a testo chiaro su sfondo scuro (decisioni 44-46, cura 70): letture del banco dei 52 volumi identiche al byte alla base `mds2` sulle due generazioni, 55 libri misurati identici ai quattro livelli; Mac: la cura della memoria delle scansioni (libro di 300 pagine col lettore di Apple, picco residente da 2,57 a 1,23 GB: sezione 6), letture del banco delle scansioni e degli estratti identiche al byte alla build 6 (234 su 234; CARRYOVER 2.84) |
| iPad build 71, Mac build 8 | `8f6a4f3` (main; il codice delle app da `5403cf4`) | 2026-12-15 | la guida con la voce (decisione 47; 127 frasi registrate, 9,2 MB di risorse nell'IPA), il controllo del testo chiaro con l'avanzamento suo (`6d9b5bb`): letture del banco dei 52 volumi identiche al byte alla base `mds2` (iOS 26.5 e 27, sul codice di prima delle ultime correzioni della guida, che non toccano la lettura); parlato con la vista e confronto iPad-Mac 192 su 192 al byte; Mac: letture del banco delle scansioni e degli estratti identiche al byte alla build 7 (234 su 234; CARRYOVER 3.1, sezione 8) |
| iPad build 72 | `719ac5e` (main) | 2026-12-16 | le frasi della guida hanno la precedenza su VoiceOver (decisione 47; i tempi nella sezione 17); il codice che legge i PDF non cambia, e la rete delle generazioni non è stata rifatta; parlato con la vista vera identico al byte su 55 libri (192 descrizioni, sul codice `d896515`). Il Mac resta alla build 8 |
| iPad build 73, Mac build 9 | `93e012e` (main; il codice delle app da `09b3260`) | 2026-12-20 | la guida a turni con la regola comune (i tempi e la persona a caso nella sezione 18); il codice che legge i PDF non cambia |
| iPad build 74, Mac build 10 | `248bc27` (main; il codice di iPhone e iPad da `66665d4`, quello del Mac da `e0e2c13`) | 2026-12-21 | l'atmosfera Elettrico (decisione 48; le misure nella sezione 19): la lettura dei PDF e il parlato non cambiano (parlato con la vista identico al byte su 192 descrizioni); la prima apertura di un documento grande usa molta meno memoria, coi tempi di prima |
| iPad build 75, Mac build 11 | `6942453` (main; il codice delle app da `47f9b23`) | 2026-12-21 | l'atmosfera Ambra, l'Elettrico rivisto e i temi sul Mac (decisione 49; le misure nella sezione 20): la lettura dei PDF e il parlato non cambiano (parlato con la vista identico al byte su 192 descrizioni, confronto iPad-Mac 192 su 192); apertura, scorrimento e memoria come prima |
| iPad build 76, Mac build 12 | `83d6ab0` (main; il codice delle app da `169ef21`) | 2026-12-22 | l'atmosfera Acido e il fondo sobrio delle altre schermate, la Diagnostica e «Modelli e officina» con la tavolozza (decisione 51; le misure nella sezione 21): la lettura dei PDF e il parlato non cambiano (parlato con la vista identico al byte su 192 descrizioni, confronto iPad-Mac verde); la Home ferma senza processore dell'app, memoria come prima, zero lampi |
| iPad build 77, Mac build 13 | `97c6e6a` (main; il codice delle app da `084e13d`) | 2026-12-23 | le spiegazioni delle Impostazioni riscritte, il punto di lettura e il numero di pagina per chi non usa VoiceOver, «Ascolta» sul Mac (le spiegazioni sono la decisione 52, la regola del punto sta in LAYER2 § 2.5; le misure nella sezione 22): la lettura dei PDF e il parlato non cambiano (parlato con la vista identico al byte su 192 descrizioni, confronto iPad-Mac 192 su 192, generazioni 52 su 52, banco delle scansioni 234 su 234) |
| iPad build 78, Mac build 14 | `9d5539e` (main; il codice delle app da `7742275`) | 2026-12-23 | i sei difetti della manutenzione e il nome «ScaboPDF» sotto l'icona (decisione 53; le misure nella sezione 23): la lettura dei PDF cambia solo per la cura 78, in due volumi del banco su 52 (50 identici sui due sistemi); il parlato non cambia (parlato con la vista identico al byte su 192 descrizioni, confronto iPad-Mac 192 su 192) |
| iPad build 79, Mac build 15 | `275d784` (main; il codice delle app da `c498abb`) | 2026-12-23 | le note e le cifre dei codici, i residui della posizione di lettura, i libri collegati, «Lettura migliore disponibile» sul Mac (decisione 54; le misure nella sezione 24): la lettura dei PDF cambia solo per la cura 79, in cinque volumi del banco su 52 (47 identici sui due sistemi), e «letto contro estratto» torna verde su 52; il parlato non cambia (parlato con la vista identico al byte su 192 descrizioni, confronto iPad-Mac 192 su 192); banco delle scansioni 230 letture identiche su 234, le altre 4 giudicate |
| (laboratorio) | `09c5c73` | 2026-12-26/27 | stessa catena delle build 79 dell'iPad e 15 del Mac (solo documenti dopo `275d784`): banco di banca e finanza (sezione 25) |
| iPad build 80, Mac build 16 | `2da152e4` (main) | 2026-12-28 | tabelle, figure e grafici un elemento solo, lingua a voti e per capoverso, note e titoli alla taglia del testo (decisioni 55 e 56, cura 80; le misure nella sezione 26): cambiano tredici volumi del banco su 52, nessuna lettera persa |
| iPad build 81, Mac build 17 | `3b5863d4` (main) | 2026-12-28 | bibliografie voce per voce, tabelle cella per cella, scritte chiare che si vedono, seconda colonna, testo barrato (decisioni 44, 56 e 57, cura 81; le misure nella sezione 27): cambiano otto volumi del banco su 52, nessuna lettera persa; parlato e confronto iPad-Mac 192 su 192 |
| iPad build 82, Mac build 18 | `98aeac0f` (main) | 2026-12-29 | pagine e righe che si saltavano, testo aggiunto, note e titoli spezzati (decisione 58, cura 82), il testo grande nei libri su iPhone e iPad (decisione 50; le misure nella sezione 28): cambiano ventidue volumi del banco su 52, nessuna lettera persa |
| iPad build 83, Mac build 19 | `aaf2be38` (main) | 2027-01-01 | le parole dell'app con la loro voce, i nomi dei segni, le note personali (decisioni 59-61; le misure nella sezione 29): la lettura dei PDF cambia solo per la cura 83, in cinque volumi del banco su 52 e sette documenti di finanza su 31, nessuna lettera persa; il parlato cambia in 804 elementi su 630.124, tutti coi nomi dei segni |
| (laboratorio, non nelle app) | prototipo `860382d5`, ramo locale da `6513ff9d` | 2027-01-02 | il motore di lettura nuovo: un modello d'impaginazione guarda ogni pagina e la catena ne ascolta regioni, ruoli e ordine (le misure nella sezione 30). Senza il modello, identico al byte alla build 83 |

## 2. Scansioni del Mac: parole perse, per via e per materiale

Metro: parole perse contro la verità (la lettura dell'iPad delle stesse pagine col testo), apostrofo unificato; «doc.» = insieme di
parole per documento, «pag.» = per pagina. Il banco del giro 1 ha 185 pagine (179 nel metro per documento della T12, 139 con parole vere
nel metro per pagina); il livello B con l'estensione 485 pagine nuove (463 con la verità); le ruotate 72; le scansioni vere 75 (testo sulle
14 con la verità, di cui 7 a 90 o 270 gradi).

**Banco del giro 1, scansione pulita** (BANCO_OCR T12 § 19 per la build 2, § 44.2 per le altre; T12 e «fotografia» coincidono: stesso
metro, stesso codice sulle pagine diritte del banco, dedotto dalla correzione che tocca solo le ruotate)

| versione | commit | via di Apple, perse % doc. (pag.) | via GLM, perse % doc. (pag.) | correzione | paragrafo |
|---|---|---|---|---|---|
| Mac build 2 | `738342d` | 5,58 | 5,18 | — | § 19, T12 |
| fotografia | `13d02d9` | 5,58 (6,44) | 5,18 (6,02) | pagine ruotate (nessun effetto qui) | § 44.2 |
| Mac build 3 | `4e470ce` | 5,58 (6,44) | 5,34 (6,11) | GLM senza la guardia stretta: +0,16 punti, in gran parte testatine non più nel flusso | § 44.2 |
| Mac build 4 | `8d05735` | 5,58 (6,44) | 5,34 (6,11) | nessun cambio sul banco | § 45.2 |
| 28 novembre, migliorie nuove spente | `cff16db` (laboratorio `2bdba4d`) | 5,58 (6,44) | 5,34 (6,11) | identità con la via di prima (9.354 letture su 9.360) | § 48 |
| regola delle colonne | `fdbf30e` (laboratorio `8aba576`) | 1,57 (2,39) | 1,33 (2,10) | colonne di Heron: le glosse finte della seconda colonna lette | § 48 |
| Mac build 5 | `5ef516d` | 1,57 (2,39) | 1,33 (2,10) | glosse in tabella e titoli corti a sé: cambia il ruolo di alcune parti; le parole perse no (campo) | § 48, in fondo |

**Banco del giro 1, scansione degradata** (§ 44.2): build 2 e fotografia Apple 4,71 (5,67), GLM 4,35 (5,30); build 3 e 4 Apple 4,71
(5,67), GLM 4,93 (5,76); regola delle colonne (`fdbf30e`, § 48) e Mac build 5 (`5ef516d`, campo, identica) Apple 1,46 (2,33), GLM 1,38 (2,22).
Xiaomi (laboratorio, `5ef516d`, campo): 1,23 (pulita 1,13).

**Livello B con l'estensione, 485 pagine, pulita** (§ 44.2, metro per pagina = per documento: un documento per pagina): fotografia Apple
5,02, GLM 4,61; build 3 e 4 Apple 5,02, GLM 5,40; regola delle colonne (`fdbf30e`) e Mac build 5 (`5ef516d`, identica) Apple 2,05, GLM 2,52.
Degradata: fotografia 4,61 e 4,38; build 3 e 4 4,61 e 4,96; regola delle colonne e build 5 2,10 e 2,58. *Non omogeneo* con il banco (altre pagine, altro peso dei codici).
Xiaomi (laboratorio, voce provvisoria, codice della build 5 `5ef516d`): pulita 1,92 (§ 48, 28 novembre), **degradata 1,96** (campo del 29 novembre,
BANCO_OCR § 49.1).
*Per tipo di pagina* (le «situazioni» dei manifesti; una pagina può averne più d'una; pulita, build 5, BANCO_OCR § 49.5, campo): codici (58 pagine)
Apple 1,64, GLM 5,20, Xiaomi 3,17; tabelle (37) 14,75, 7,55, 3,26; sommari e indici (24) 10,09, 3,31, 2,07; materiali di studio (28) 3,59, 3,35,
0,79. *Non omogeneo* con le righe per insieme (sottoinsiemi delle stesse pagine).

**Pesato sul corpus** (livello B + estensione insieme, metro per pagina, pesi delle pagine del corpus). Serie omogenea, rifatta dal doppio
controllo del 28-29 novembre (§ 10) con il metodo del 28 novembre (pesi ricalcolati sulle 463 pagine con la verità, stesso strumento), **e
ricalcolata il 1° dicembre con lo strumento corretto** (revisione globale, BANCO_OCR § 52.9: lo strumento contava come perse le parole lette male
delle pagine senza parole perse; valori di prima nel § 7; campo, `campione_pubblico_20261201/strumenti/pesata_corpus_v2.py`):

| versione | commit | via di Apple | via GLM |
|---|---|---|---|
| fotografia (laboratorio) | `13d02d9` | 7,06 [5,38; 8,94] | 6,71 [5,00; 8,57] |
| Mac build 3 e 4 (= le migliorie nuove spente) | `4e470ce`, `8d05735` | 7,06 [5,38; 8,94] | 8,13 [6,24; 10,12] (+1,43 [+0,65; +2,25] per la guardia stretta tolta) |
| Mac build 5 | `5ef516d` | 1,82 [1,41; 2,34] | 3,06 [2,43; 3,86] |

Fonte e prova: la riga «build 3 e 4» (le migliorie del 28 spente, identiche alla via della build 4) è del § 48 (campo il 28 novembre), come la
stima della regola delle colonne (`fdbf30e`); la fotografia e la build 5 (identica a `fdbf30e`) sono campo del doppio controllo (dati grezzi degli stati del laboratorio; la build 5 identica al centesimo a `fdbf30e`: prima era *dedotta*).
Tutti i valori della tabella sono stati poi ricalcolati il 1° dicembre con lo strumento corretto (campo; ricontati dalla revisione globale, fotografia
compresa); i valori di prima stanno nel § 7.
Il § 35.1 dava, col metodo di allora (pesi sulle 485 pagine), 7,13 [5,40; 9,02] e 6,78 [5,04; 8,69] per la fotografia: *non omogeneo* con la
serie qui sopra (prima il registro diceva «stessi pesi», § 10).

**Pagine ruotate, 72, pulita** (§ 44.2): Mac build 2 Apple 18,06, GLM 17,77 (la build 2 tagliava il terzo alto delle pagine con `/Rotate`,
§ 21, § 34; sulle sole pagine a 90 e 270 gradi 26,18 e 25,91, § 34; le 72 pagine misurate col metro del giro globale, campo del doppio
controllo, `globale/misure/numeri_R.json`); fotografia Apple 1,82, GLM 1,47; build 3 e 4 Apple 1,82, GLM 2,75; regola delle colonne (`fdbf30e`)
Apple 1,03, GLM 1,94 (Mac build 5, `5ef516d`: identiche, campo). *Prima il registro diceva «build 2 non misurata con questo metro»: § 10.*

**Scansioni vere, 75 pagine** (§ 44.2 e § 45.2)

| versione | via di Apple: perse % / inventate / domande ritrovate su 35 / pagine non lette | via GLM: perse % / inventate / domande / coppie numero-risposta su 85 | correzione |
|---|---|---|---|
| Mac build 2 (prima della correzione delle pagine ruotate, `cbb1eb3`) | 27,25 / 11 / 25 / — | 27,02 / 8 / 25 / 32 | — (§ 34, tabella «prima»; le inventate dai dati grezzi, campo del doppio controllo; le pagine non lette non hanno il campo in quei dati) |
| fotografia (laboratorio: la build 2 con la correzione delle ruotate, mai caricata) | 20,20 / 23 / 31 / 2 | 19,84 / 18 / 31 / 7 | pagine ruotate corrette |
| Mac build 3 | 20,20 / 23 / 31 / 2 | 2,80 / 1 / 35 / 85 | pagine ruotate corrette (`cbb1eb3`) e, per GLM, la guardia stretta tolta: dalla build 2 sono due cambiamenti insieme |
| Mac build 4 | 5,29 / 26 / 34 / 0 | 2,80 / 1 / 35 / 85 | sommario fittizio corretto (pagine di quesiti lette) |
| regola delle colonne (`fdbf30e`) | 5,29 / 26 / 34 / 0 | 2,80 / 1 / 35 / 85 | invariate (le colonne non toccano queste pagine); tabelle annunciate 4 → 13 e 5 → 16 |
| Mac build 5 (`5ef516d`) | 5,29 / 26 / 34 / 0 | 2,80 / 1 / 35 / 85 | identiche (campo) |

*Xiaomi-OCR-0 nella via dell'app* (laboratorio, voce provvisoria non offerta agli utenti; `d07eb23`, nel laboratorio `965c233`, forma pulita, § 48): banco 1,13, livello B
con l'estensione 1,92, ruotate 1,82, scansioni vere 2,29 per cento.

## 3. Rumore udibile (per mille parole; banco del giro 1, pulita; § 44.2)

| versione | via di Apple (R1 / R2 / R3u / R4) | via GLM (R1 / R2 / R3u / R4) | correzione |
|---|---|---|---|
| fotografia (= build 2 sul banco, *dedotto*: il banco non ha pagine ruotate) | 2,17 (0,05 / 1,35 / 0,54 / 0,22) | 2,55 (0,13 / 1,80 / 0,40 / 0,22) | — |
| Mac build 3 e 4 | 2,17 (invariato) | 1,48 (0,00 / 0,97 / 0,05 / 0,46) | filtro della notazione e protezione dalle righe ripetute |
| regola delle colonne (`fdbf30e`) e Mac build 5 (`5ef516d`) | 2,17 (invariato) | 1,48 (invariato) | — |

Livello B con l'estensione, pulita: GLM 2,06 → 1,44 (build 3); Apple 1,28 invariato fino alla build 4, 1,46 con la regola delle colonne e con la build 5 (sul testo
ritrovato dalle colonne: delle 35 parole in più, 24 sono testo vero ripetuto dalla pagina e 11 rumore del lettore, § 48). Ruotate: GLM 1,64 → 0,72. Xiaomi
(laboratorio, `d07eb23`): banco 0,59, livello B 0,54, ruotate 0,10 (prima della protezione dai blocchi 2,40, 3,92 e 32,12, misurati su `a688328`, cioè
anche senza le migliorie delle colonne e delle tabelle: *non omogeneo*).

## 4. Titoli, note legate, tabelle, segni di paragrafo (banco del giro 1, pulita)

| versione | titoli trovati su 80 (in più): Apple / GLM | note trovate su 267 / agganciate al richiamo: Apple / GLM | tabelle annunciate su 19: Apple / GLM | § letti su 24: Apple / GLM | paragrafo |
|---|---|---|---|---|---|
| fotografia (= build 2 sul banco, *dedotto*) | 31 (101) / 31 (99) | 186 / 35 — 186 / 35 | 0 / 0 | 19 / 20 | § 44.2 |
| Mac build 3 e 4 | 31 (101) / 28 (108) | 186 / 35 — 205 / 65 | 18 / 17 (in più 1 e 2) | 21 / 21 | § 44.2 |
| regola delle colonne (`fdbf30e`) | 31 (101) / 28 (108) | 186 / 35 — 205 / 65 | 19 / 17 (in più 1 e 3) | 21 / 21 | § 48 |
| Mac build 5 (`5ef516d`) | 31 (101) / 28 (108) | 186 / 35 — 205 / 65 | 19 / 17 (in più 1 e 3; sulla degradata in più 2 invece di 3) | 21 / 21 | § 48, in fondo (campo) |

**Tabelle sui 13 estratti contigui (69 tabelle vere su 29 pagine; BANCO_OCR § 47, codice `bc6605a` = catena della build 4)**: iPad sul PDF
col testo 58 su 69; via di Apple 24 su 69 (pulita) e 16 (degradata); via GLM 22 su 69 (pulita). *Non omogeneo* col «17-18 su 19» del § 44,
misurato su un campione di 20 pagine di un volume solo (il § 47 lo ha corretto). Il 28 novembre, sulla stessa verità (`fdbf30e`, nel laboratorio `8aba576`, § 48): via di Apple
55 su 69 (pulita) e 51 (degradata), via GLM 51 su 69 (pulita), nessun annuncio in più sulle pagine con tabelle; Xiaomi (laboratorio) 52. Contate
dove l'annuncio si sente: 53, 47 e 49 (qualche annuncio cade una pagina prima). Mac build 5 (`5ef516d`, campo): Apple 55 e 51, GLM 51, Xiaomi 52
sulla pulita e 48 sulla degradata.
Sulle pagine di continuazione di due tabelle lunghe la verità del § 47 non conta alcune tabelle vere (otto regioni candidate per configurazione,
giudicate contro la pagina il 28 novembre: fonte il diario di quel giro, non il § 48): i numeri del 28 novembre riportano le due cose separate.

**Metro dei blocchi, banco del giro 1** (52 documenti, 62.790 parole vere; BANCO_OCR § 49.3, campo del 29 novembre): build 4 (`2bdba4d` del
laboratorio, le migliorie del 28 spente) → build 5 (`5ef516d`): pulita, parole lette Apple 61.290 → 63.751, GLM 60.088 → 62.482; difetti senza le
testatine 802 → 810 e 730 → 730; note giuste (su 178) 17 e 127, invariate; degradata, parole lette 61.754 → 63.783 e 61.335 → 63.459, difetti
735 → 751 e 775 → 781. **Prova alla cieca, vecchio contro nuovo** (§ 49.3, campo del 28 novembre): la build 5 preferita in 24 confronti su 24 (12
per lettore, 13 pagine diverse di 5 documenti; 10 nette, tutte sulle due colonne); giudice: un modello.

## 5. Ricerca

**Nel libro** (BANCO_EMBEDDING § 12.1; S@1 = primo risultato giusto, S@10 = fra i primi dieci; domande e verità del banco embedding)

| versione | voci d'indice (1.250) | parole proprie (352) | voci dei codici (500) | citazioni (300) | articolo col codice (200) | paragrafo (100) | paragrafo |
|---|---|---|---|---|---|---|---|
| iPad build 66 e 67 (frase intera, esatte in ordine di lettura; *dedotto*: misurato sul codice della ricerca di prima, nessuna corsa su `814b562`) | 0,17 / 0,26 | 0,00 / 0,00 | 0,02 / 0,03 | 0,00 / 0,00 | 0,00 / 0,00 | 0,25 / 0,49 | § 12.1 «prima» |
| `e6b2cdf` (decisione 29: prima i passi, 50) | 0,37 / 0,78 | 0,14 / 0,40 | 0,45 / 0,76 | 0,27 / 0,40 | 1,00 / 1,00 | 1,00 / 1,00 | § 12.1 «dopo» |
| iPad build 68 (`5ef516d`; predefiniti di `94f8889`: prima le esatte, 20; «fra i primi dieci» è un limite superiore: contato per righe, voci d'indice 0,760-0,779) | 0,33 / 0,78 | 0,14 / 0,40 | 0,45 / 0,75 | 0,27 / 0,40 | 1,00 / 1,00 | 1,00 / 1,00 | BANCO_EMBEDDING § 13 |
| iPad build 68, con «prima i passi» | 0,37 / 0,78 | 0,14 / 0,40 | 0,45 / 0,76 | 0,27 / 0,40 | 1,00 / 1,00 | 1,00 / 1,00 | BANCO_EMBEDDING § 13 |

**Nella libreria** (BANCO_EMBEDDING § 12.5, tutte le 2.402 domande): libro giusto trovato 0,23 → 0,91, al primo posto 0,15 → 0,36, fra i primi
tre 0,20 → 0,63 (build 67 → `e6b2cdf`). Con la build 68 (`5ef516d`; misurato su `60f66ff`, ordine invariato in `94f8889`): per pertinenza, il predefinito, 0,355 al primo
posto; «prima la frase esatta» 0,393 (BANCO_EMBEDDING § 13.2).

## 6. Tempi ed energia

| misura | versione | valore | paragrafo |
|---|---|---|---|
| ricerca nella libreria, Mac, 55 documenti (52 volumi e 3 documenti di studio) | codice della build 67 dell'iPad (frase intera), misurato sul Mac | mediana 0,03 s, 90° percentile 0,06 s | BANCO_EMBEDDING § 12.5 |
| ricerca nella libreria, Mac | `e6b2cdf` | mediana 0,20 s, 90° percentile 0,85 s | BANCO_EMBEDDING § 12.5 |
| indice delle parole, volume più grande, Mac | `e6b2cdf` | 0,10 s (testo normalizzato 0,53 s), ricerca 7 ms in media | BANCO_EMBEDDING § 12.1 |
| via delle scansioni, lettura di Apple (300 pagine di fila di un volume denso) | fotografia | 0,28 s a pagina (mediana; media 0,31) e 4 J | BANCO_OCR § 37, T29 (energia con la telemetria di prima della correzione del § 47) |
| via delle scansioni, GLM (stesse 300 pagine) | fotografia | 11,7 s a pagina (mediana; media 11,79) e 650 J | BANCO_OCR § 37, T29 (idem) |
| energia dei lettori del laboratorio (non dell'app), 60 pagine pulite del banco | — | Granite 170 J, Surya 210 J, GLM a piena precisione 500 J a pagina | BANCO_OCR § 47, frase 29 |
| ricerca nella libreria, iPad A14 | `94f8889` | mediana almeno 0,44 s, 90° percentile almeno 1,9 s (*dedotto* dai tempi del Mac di `e6b2cdf` col rapporto a un nucleo, circa 2,2; con la base del Mac di `60f66ff` sarebbero almeno 0,48 e 2,0 s) | BANCO_EMBEDDING § 13.3 |
| prima ricerca di più parole nel volume più grande, iPad A14 | `94f8889` | almeno 1,4 s; poi circa 15 ms (*dedotto*) | BANCO_EMBEDDING § 13.3 |
| Xiaomi-OCR-0 nel motore dell'app, Mac (laboratorio) | `e6b2cdf` + il lavoro poi entrato in `a688328` (dopo la riscrittura `da53d1e`) | 6,4 e 8,6 s a pagina del solo lettore (la via intera 7,2 e 9,2 s), col caricamento, due pagine; picco 2,07 GB | BANCO_OCR § 48 |
| via delle scansioni a Mac fermo, 41 pagine pulite di tre estratti delle tabelle, lettori dal vivo, secondi totali diviso pagine: Xiaomi / GLM / Apple (*non omogeneo* con la T29: altro materiale, media invece di mediana) | `5ef516d` (Mac build 5; Xiaomi voce provvisoria) | 7,95 / 11,78 / 0,36 s a pagina; picco di memoria 2,2 / 2,7 / 0,6 GB (campo, 28 novembre 15:56-16:10, alimentazione collegata dalle 15:57; tre estratti) | BANCO_OCR § 48, in fondo |
| via delle scansioni dell'app a Mac fermo, libro scansionato di 300 pagine (T29) e i suoi sottoinsiemi di 1 e 60 pagine, energia al netto del riposo col metodo degli accumulatori (§ 47), due passate a ordine invertito | `5ef516d` (Mac build 5; Xiaomi voce provvisoria) | a pagina: Apple 0,32 s e 4,4 J, GLM 11,91 s e 686 J, Xiaomi 7,51 s e 371 J; un libro di 300 pagine: Apple circa un minuto e mezzo e 0,36 Wh (misurato), GLM circa un'ora e 57,1 Wh (61,7 col riposo), Xiaomi 38 minuti e 30,9 Wh (GLM e Xiaomi *dedotti*: proiezione dalle corse di 1 e 60 pagine) | BANCO_OCR § 49.2 |
| via delle scansioni, lettore di Apple, libro scansionato di 300 pagine (T29), con la riapertura del PDF ogni 16 pagine (cura della memoria, build 7 del Mac), `/usr/bin/time -l`, una corsa | `888918d` (la cura da `cc034ff`, su main `5db10b2` col sistema minimo 26) | 94 s, picco residente 1,23 GB (1.225.785.344 byte), impronta di picco 1,34 GB (1.335.511.056 byte); build 6 sullo stesso libro 2,57 GB, 2,34 GB, 96 s (§ 49.7); letture identiche (6 file su 6) | BANCO_OCR § 49.7 (misura del 29 novembre su `cc034ff`: 1,18 GB, 1,30 GB, 95 s); CARRYOVER 2.84 |
| picco di memoria residente della via delle scansioni, per lunghezza del libro | `5ef516d` | Apple 0,41 GB per una pagina, 2,57 per 300; GLM 2,43-2,48 per una, 2,97 per 60; Xiaomi 2,04 per una, 2,47 per 60: cresce di circa 7-9 MB a pagina (concorda con la T29: impronta di picco 2,3 GB con Apple e 3,7 con GLM sul libro intero, § 37) | BANCO_OCR § 49.2 |
| ricerca nella libreria, Mac, 2.279 domande di più parole (delle 2.402 del banco), 55 documenti: conteggio di prima → tutte le parole in una passata (decisione 37) | `73d703a` (= build 68) → `933867f` (ramo della parte 2) | mediana 0,21 → 0,26 s, 90° percentile 0,89 → 0,30 s, massimo 3,30 → 0,46 s; risultati identici in tutte le domande | BANCO_EMBEDDING § 14.2 |
| ricerca nella libreria, iPad A14, conteggio di prima → una passata | idem | mediana almeno 0,46 → 0,57 s, 90° percentile almeno 1,9 → 0,66 s, massimo almeno 7,3 → 1,0 s (*dedotto*: rapporto a un nucleo, circa 2,2) | BANCO_EMBEDDING § 14.3 |

*Non omogeneo*: l'energia della frase 29 è dei lettori del laboratorio, non della via dell'app (la via GLM dell'app era esclusa dalla serie
d'energia del 25 novembre per decisione del maintainer; è misurata nel giro «chiusura, misure e correttore», riga della via delle scansioni
dell'app qui sopra). Sull'iPad i tempi della ricerca non sono mai stati misurati (*non misurato*).

## 7. Valori corretti o tolti nella storia

| misura | valore di prima | fonte di prima (paragrafo o commit) | valore corretto | commit e paragrafo della correzione |
|---|---|---|---|---|
| tabelle annunciate dalla via delle scansioni | 17-18 su 19 (un campione di 20 pagine) | `4e470ce` (§ 44) | 24, 16, 22 su 69 (estratti contigui) | § 47, frase 7 (giro «chiusura per la radio») |
| energia a pagina, Granite / Surya / GLM a piena precisione | 131-143 / 190-195 / 330-372 J | § 16, T7 | 167-168 / 210-211 / 493-496 J, cioè da 1,1 a 1,5 volte: Surya 1,1, Granite 1,2, GLM a piena precisione 1,5 (né «una volta e mezza» né «da 1,3 a 1,5», come diceva il § 47: conto della revisione della parte 1); il prima era il banco intero, pulita e degradata, il dopo 60 pagine pulite (*non omogeneo*); la causa, la telemetria letta ferma, è *dedotta* | § 47, frase 29 (`5bfff6a`, valori di prima corretti in `2b8ec3b`: la telemetria si aggiorna una volta al minuto) |
| MiniCPM contro GLM, parole perse | cinque volte (sul banco: 179 pagine, metro per documento) | § 23.7, frase 12 | tre volte (due pesando sul corpus), sulle 463 pagine nuove col metro per pagina: *altro materiale*, la frase per la radio si corregge, il numero del banco resta | § 47, frase 12 |
| Marker | ultimo (sul banco, tredici lettori) | § 23.7, frase 19 | terzo su sette, sulle 463 pagine nuove: *altro materiale* | § 47, frase 19 |
| qualità contro tempo, Surya | 0,69 punti di parole perse recuperati per secondo | § 23.7, frase 30 (T18) | 0,78 (con altre basi: *non omogeneo*) | § 47, frase 30 (`5bfff6a`, `2b8ec3b`) |
| parole fuori dalla lettura della via delle scansioni che erano glosse finte | 82 per cento | § 48 (prima stesura) | *non verificato* (stima non ritrovata in un'uscita salvata; la T8 dà il 64 per cento con Apple e il 74 con GLM) | § 48 (`71e0f7d`) |
| energia di un libro di 300 pagine con GLM | 650 J a pagina, 54 Wh (codice della fotografia del laboratorio `13d02d9`, 300 pagine lette, telemetria letta ogni secondo) | § 37, T29 | 686 J a pagina, 57 Wh netti (codice della build 5, accumulatori, prime 60 pagine e proiezione): *non omogeneo*, codice, metodo e materiale insieme | BANCO_OCR § 49.2 (giro «chiusura, misure e correttore») |
| memoria della via delle scansioni, lettore di Apple | «mezzo gigabyte» (0,54-0,58 GB) | § 48, frase 5.3 | vero per i documenti brevi; la memoria cresce con le pagine: 2,57 GB per un libro di 300 pagine (la T29 l'aveva già mostrato per i libri lunghi: 2,3 GB d'impronta, § 37) | BANCO_OCR § 49.2 |
| stime pesate sul corpus (via di Apple / via GLM, pulita) | fotografia 7,08 / 6,74; build 3 e 4 7,08 / 8,14; build 5 1,84 / 3,07; verità senza testatine 1,79 / 1,91, classica 1,40, Xiaomi 1,11 (con le testatine 1,92 / 3,07, classica 1,52, Xiaomi 2,23) | § 48, § 51.2 voce 9, frasi 1.4-1.6, 4.22, 5.4, 7.13 | 7,06 / 6,71; 7,06 / 8,13; 1,82 / 3,06; 1,76 / 1,90, classica 1,37, Xiaomi 1,11 (1,90 / 3,06, 1,50, 2,22); rovinata build 5 1,98 / 2,99; differenze appaiate cambiate di qualche centesimo (GLM contro Apple senza testatine +0,14 [−0,60; +0,91]); nessuna frase detta in onda cambia per questo | revisione globale del 1° dicembre, BANCO_OCR § 52.9 (strumento `pesata_corpus.py`: `get("perse", parole_vere − uguali)` contava come perse le parole lette male delle pagine senza parole perse; corretto in `pesata_corpus_v2.py`) |

La ricerca nella storia del repo dei numeri cambiati (`git log -S`) è cominciata da questi; il doppio controllo del 28-29 novembre (§ 10) ne
ha aggiunto due e ha corretto il rapporto dell'energia; il giro «chiusura, misure e correttore» ne ha aggiunto due (energia del libro e memoria).

## 8. Che cosa dice, in breve (dedotto dalle righe sopra)

- Le scansioni vere sono quelle che più sono cambiate col software. Fra le build caricate: con GLM le parole perse passano da 27,0 per cento
  (build 2) a 2,8 (build 3: le pagine ruotate corrette e la guardia stretta tolta); con il lettore di Apple da 27,3 (build 2) a 20,2 (build 3,
  le pagine ruotate) e a 5,3 (build 4, il sommario fittizio corretto).
- Sul banco costruito le parole perse si muovono poco fra le build 2 e 4 (Apple 5,58 sempre; GLM 5,18 → 5,34), mentre il rumore udibile di
  GLM cala da 2,55 a 1,48 per mille e, con GLM, le note agganciate passano da 35 a 65 (con Apple restano 35).
- Le tabelle annunciate passano da 0 a 17-18 su 19 sul banco alla build 3; sugli estratti contigui il § 47 ha misurato 24 su 69, la
  build 5 55 (Apple, pulita).
- Con la build 5 le parole perse sulle scansioni costruite scendono di circa quattro punti sul banco (Apple pulita da 5,6 a 1,6 per cento) e
  di circa cinque pesate sul corpus (da 7,1 a 1,8, misurato sul codice della build 5): il testo della seconda colonna, che la catena chiamava
  glossa e taceva, ora si legge.

## 9. Da completare (giro di misura sulle build nuove)

- *Chiuso il 29 novembre:* Xiaomi sulla forma degradata del livello B con l'estensione, 1,96 (§ 2; BANCO_OCR § 49.1).
- Nella ricerca, «fra i primi dieci» coi predefiniti (esatte prima) è un limite superiore (BANCO_EMBEDDING § 13, «una cautela»): non va messo in fila
  con le righe di prima senza questa avvertenza (detto ora anche nella tabella del § 5).
- I tempi della ricerca sull'iPad: ancora *dedotti* (nessun iPad collegato nemmeno il 29 novembre); quelli del Mac con la passata sola sono
  misurati (sezione 6). *Chiusa il 29 novembre:* l'energia della via delle scansioni dell'app sulla build 5 (sezione 6; BANCO_OCR § 49.2).
- La ricerca completa nella storia del repo dei numeri poi corretti o tolti, fino alla migrazione a Swift.
- *Chiuso dal doppio controllo:* la stima pesata sul corpus per le build 3 e 4 (§ 2).

## 10. Il doppio controllo del 28-29 novembre

Un revisore indipendente, che non ha scritto il registro, ha ricontrollato ogni numero ricostruito dalla storia del repo (giro «chiusura,
misure e correttore»; referto nel laboratorio `giro_chiusura_misure_correttore_20261128/referto/CONTROLLO_REGISTRO.md`, script in
`diagnosi/controllo_registro/`): ha aperto il commit e il paragrafo citati, controllato metro e materiale, la confrontabilità delle righe in fila
e la sezione 8, e ricalcolato dai dati grezzi del laboratorio dove si poteva. Su 78 voci: 61 verificate, 8 discrepanze, 5 confronti non omogenei
non detti, 4 senza metro o materiale dichiarato, nessuna non verificabile. **Tutti i valori coincidono col paragrafo citato**; gli errori stavano
in righe che mancavano, in equivalenze che non reggevano e in confronti non detti. Le correzioni, già fatte nelle sezioni sopra:

| voce | prima | dopo | causa |
|---|---|---|---|
| scansioni vere, build 2 (§ 2) | riga «fotografia (= build 2 sulle pagine diritte)»: Apple 20,20, GLM 19,84 | riga nuova «Mac build 2»: Apple 27,25, GLM 27,02 (§ 34; inventate 11 e 8, domande 25 e 25, coppie 32); la fotografia resta come stato di laboratorio | l'equivalenza «fotografia = build 2» vale sul banco, senza pagine ruotate, ed era stata estesa alle scansioni vere, dove 32 pagine su 75 sono ruotate |
| sezione 8, prima frase | «con GLM da 19,84 a 2,80 alla build 3; con Apple da 20,20 a 5,29 alla build 4» | GLM 27,0 → 2,8 (build 2 → 3); Apple 27,3 → 20,2 → 5,3 (build 2 → 3 → 4) | 19,84 e 20,20 erano di uno stato mai caricato |
| pagine ruotate, build 2 (§ 2) | «non misurata con questo metro» | Apple 18,06, GLM 17,77 sulle 72 pagine (a 90 e 270 gradi 26,18 e 25,91) | il taglio del terzo alto era stato letto come «non confrontabile»: la misura c'era |
| stima pesata sul corpus (§ 2) | «stessi pesi» del § 35.1; fotografia 7,13 e 6,78; build 3 e 4 non misurate; build 5 dedotta | serie omogenea col metodo del 28 novembre: fotografia 7,08 e 6,74, build 3 e 4 7,08 e 8,14, build 5 1,84 e 3,07 (misurata; corretti il 1° dicembre di 1-3 centesimi per un difetto dello strumento: § 7) | i pesi del 28 novembre si calcolano sulle 463 pagine con la verità, quelli del § 35.1 sulle 485 |
| tempi della T29 (§ 6) | «0,28 s» e «11,7 s» a pagina | mediane; medie 0,31 e 11,79 s; detto il materiale (300 pagine di un volume denso) | messi in fila con le medie del 28 novembre su 41 pagine di altro materiale: «da 0,28 a 0,36» non è un rallentamento |
| sonda di Xiaomi (§ 6) | 6,4 e 8,6 s a pagina | del solo lettore; la via intera 7,2 e 9,2 s | il campo letto era il tempo del lettore |
| ricerca nel libro, build 68 (§ 5) | 0,78 fra i primi dieci senza avvertenza | limite superiore, per righe 0,760-0,779 | l'avvertenza stava solo nella sezione 9 |
| MiniCPM e Marker (§ 7) | correzioni in fila coi numeri del banco | dichiarato che cambia il materiale (463 pagine nuove) e citato il § 23.7 | citazione e materiale |
| rumore, livello B (§ 3) | «rumore del lettore: 24 delle 35 parole sono una ripetizione vera» | 24 testo vero ripetuto, 11 rumore del lettore | il senso era rovesciato rispetto al § 48 |
| note agganciate (§ 8) | «passano da 35 a 65» | con GLM; con Apple restano 35 | formulazione |
| banco, metro per pagina (§ 2) | — | 139 pagine con parole vere | materiale non dichiarato |
| `e6b2cdf`, letture identiche (§ 1) | citato BANCO_EMBEDDING § 12 | CARRYOVER 2.74 e referto del giro | la frase non sta in quel paragrafo |
| sezione 7 | quattro righe | due righe nuove (frase 30, l'82 per cento) e il rapporto dell'energia corretto (da 1,1 a 1,5 volte, dalla revisione della parte 1) | numeri cambiati nella storia e non ancora elencati |

## 11. Il correttore semantico (laboratorio, codice della build 5)

Prima misura, senza storia: la via delle scansioni del Mac della build 5 (`5ef516d`; per la build 6 le stesse letture, *dedotto* dall'identità sul
banco), banco del correttore del 29 novembre (BANCO_CORRETTORE § 3, campo; versioni dei modelli e del motore e impronte degli strumenti e del
materiale nel § 2 e nel § 7). Materiale: 50 pagine del livello B e 40 dell'estensione, pulite e rovinate, e 14 pagine vere con la verità; 4.153 dei
5.174 punti in cui GLM e Apple non coincidono; 723 «dubbi locali» dopo il filtro dell'impaginazione più stretto (514 con quello di prima). Errori
della lettura di oggi (GLM) nei dubbi locali, contati sul flusso della lettura. *Esplorativo*: il filtro e le soglie sono scelti dopo i giudizi.

| regola o giudice (solo sul Mac, senza rete) | errori nei dubbi locali | corretti / introdotti | col filtro di prima |
|---|---|---|---|
| lettura di oggi | 138 | — | 109 |
| voto del terzo lettore (Xiaomi, voce provvisoria) | 58 (−58 % [−68; −47]) | 103 / 23 | 43 |
| Qwen3.5-4B senza immagine, probabilità almeno 0,7 | 101 (−27 % [−36; −17]) | 50 / 13 | 76 |
| Gemma 4 E4B senza immagine, probabilità almeno 0,6 | 106 (−23 % [−35; −11]) | 60 / 28 | 71 |
| modello di Apple del sistema, con l'immagine / senza | 237 / 262 | 66 / 165, 51 / 175 | 145 / 181 |

## 12. Build 6 sulla lettura intera: il lettore di Apple cambiato, il voto a tre lettori, la lettura a due velocità (laboratorio, 29-30 novembre)

Codice della build 6 del Mac (`0e97857`, officina `20261129_933867f_mac5+`), materiale e metri della rete del banco (BANCO_OCR § 50, campo salvo
dove detto). Xiaomi voce provvisoria. Parole perse per cento delle parole vere; banco col metro per documento, gli altri per pagina.

**La via di Apple della build 6 contro quella della build 5** (stessi due codici rifatti il 29 sera: la differenza viene dal lettore di Apple, non dal
codice; § 50.0). Le altre righe per insieme del § 2 restano uguali nella build 6 (2.362 letture su 2.379 identiche); la stima pesata sul corpus
e i numeri per tipo di pagina (§ 49.5) non sono rifatti con la build 6.

| versione | commit | livello B con l'estensione, Apple pulita | correzione | paragrafo |
|---|---|---|---|---|
| Mac build 5, lettore di Apple del 28 novembre | `5ef516d` | 2,05 | — | § 48 |
| Mac build 6, lettore di Apple del 29 novembre | `0e97857` | 2,24 | nessuna nell'app: il lettore di Apple salta da 3 a 8 righe su 7 pagine | § 50.0 |

**Il voto a tre lettori sulla lettura intera** (prima misura, senza storia):

| lettura | banco pulita / degradata | livello B con l'estensione pulita / degradata | ruotate | scansioni vere | paragrafo |
|---|---|---|---|---|---|
| GLM (preimpostato) | 1,33 / 1,38 | 2,52 / 2,58 | 1,94 | 2,80 | § 50.1 |
| Xiaomi (via dell'app) | 1,13 / 1,23 | 1,92 / 1,96 | 1,82 | 2,29 | § 50.1 |
| voto, base GLM, stretto | 1,12 / 1,24 | 2,00 / 2,03 | 1,87 | 1,73 | § 50.1 |
| voto, base Xiaomi, pieno | 1,09 / 1,23 | 2,17 / 2,21 (due pagine lette come sommario) | 1,83 | 2,04 | § 50.1 |
| righe di Apple riprese solo se anche Xiaomi le legge (solo banco) | 1,19 / 1,28 | — | — | — | § 50.2 |

**La lettura a due velocità** (prima misura, composta pagina per pagina, 1.400 pagine; tempo sul lettore lento *dedotto* dal § 49.2):

| lettura | tempo sul lento | parole perse | plausibili inventate ‰ | paragrafo |
|---|---|---|---|---|
| solo Apple / solo GLM / solo Xiaomi | — / 100 % / 100 % | 2,15 / 2,43 / 1,93 | 2,52 / 0,49 / 0,38 | § 50.3 |
| Xiaomi sul 30 % delle pagine (segnale combinato; esplorativo, scelto dopo la curva) | 33 % | 1,56 (con la catena vera 1,578) | 1,73 | § 50.3 |
| GLM sul 30 % delle pagine (segnale combinato) | 32 % | 1,82 | 1,70 | § 50.3 |

## 13. Notte del 30 novembre: le misure rimaste, le lacune (laboratorio, codice della build 6)

Stesso codice, materiale e metri del § 12 (BANCO_OCR § 51, campo salvo dove detto). Stati del 30 novembre per le corse nuove; quelli del 29 dove il
lettore di Apple è rimasto lo stesso (1.195 letture su 1.196 identiche fra il 29 e il 30, § 51.0). Tutto ciò che viene dalle lacune è *esplorativo*.

**Il lettore di Apple, giorno per giorno** (via di Apple, livello B con l'estensione, pulita):

| giorno | letture identiche al giorno prima | parole perse | paragrafo |
|---|---|---|---|
| 28 novembre (build 5) | — | 2,05 | § 48 |
| 29 novembre (build 5 e 6) | 2.362 su 2.379 (8 pagine diverse) | 2,24 | § 50.0 |
| 30 novembre (build 6) | 1.195 su 1.196 per Apple (una lettera diversa) | 2,24 | § 51.0 |

**Le varianti del voto su tutto il materiale** (si aggiungono alle righe del § 12; parole perse, banco col metro per documento):

| lettura | banco pulita / degradata | livello B con l'estensione pulita / degradata | ruotate | scansioni vere | paragrafo |
|---|---|---|---|---|---|
| voto, base GLM, pieno | 1,13 / 1,26 | 2,17 / 2,21 (due pagine lette come sommario) | 1,87 | 1,78 | § 51.1 |
| voto, base GLM, doppioni | 1,13 / 1,24 | 2,00 / 2,04 | 1,87 | 1,73 | § 51.1 |
| voto, base Xiaomi, doppioni | 1,08 / 1,22 | 2,16 / 2,19 (le stesse due pagine) | 1,82 | 2,04 | § 51.1 |

**Le righe che legge solo Apple, rimesse con la catena** (parole perse; parole in più per mille sul banco pulito; testatine nel flusso sul banco, su 333):

| regola | banco pulita / degradata | livello B pulita | vere | in più ‰ | testatine | paragrafo |
|---|---|---|---|---|---|---|
| nessuna (GLM) | 1,33 / 1,38 | 2,52 | 2,80 | 32,9 | 41 | § 51.1 |
| tutte | 0,60 / 0,50 | 0,90 (gonfiato dalle testatine) | 0,88 | 44,9 (rovinata 90,6) | 74 | § 51.1 |
| solo nuove | 0,82 / 0,91 | 1,33 | 1,19 | 38,6 | 73 | § 51.1 |
| nuove fuori dalle testatine | 1,19 / 1,25 | 2,25 | 1,59 | 36,9 | 41 | § 51.1 |
| solo se le legge anche Xiaomi (prima solo banco, § 12) | 1,19 / 1,28 | 2,10 | 2,01 | 33,7 | 43 | § 51.1 |

**La lettura a due velocità, corretta due volte** (§ 12 per la prima versione):

| lettura | tempo sul lento | parole perse | paragrafo |
|---|---|---|---|
| Xiaomi sul 30 %, 1.400 pagine, pari del segnale ordinati per posizione (prima versione) | 33 % | 1,563 (catena 1,570, rifatta col testo giusto) | § 51.1 |
| Xiaomi sul 30 %, 1.400 pagine, pari a caso / rango percentile | 33 % | 1,67 (fra 1,61 e 1,74 secondo l'ordine) / 1,76; Xiaomi su tutte 1,93 | § 51.2 |
| GLM sul 30 %, 1.400 pagine, pari per posizione / a caso | 32 % | 1,822 (catena 1,821) / 1,95 | § 51.1, § 51.2 |
| **senza il difetto delle testatine** (910 forme di pagina): solo Apple / solo Xiaomi / solo GLM | — | 2,42 / 1,16 / 1,42 | § 51.2 |
| Xiaomi sul 30 % / sul 50 %, senza il difetto (rango medio; pari a caso 1,33 al 30 %) | 33 % / 52 % | 1,26 / 1,19 | § 51.2 |
| GLM sul 30 % / sul 50 %, senza il difetto | 32 % / 51 % | 1,45 / 1,41 | § 51.2 |
| Xiaomi sul 30 % / sul 50 % delle pagine pulite, solo le pagine del banco (lì lente il 35 % / 53 %; Apple 2,51, Xiaomi su tutte 1,35) | 37 % / 55 % | 1,79 / 1,58 (0,62 e 0,80 del guadagno) | § 51.2 |
| idem, solo le pagine del livello B (lì lente il 28 % / 48 %; Apple 2,51, Xiaomi su tutte 1,06) | 31 % / 50 % | 1,02 / 1,00 | § 51.2 |

**Le lacune** (prima misura, senza storia):

| misura | valori | paragrafo |
|---|---|---|
| via di Apple con la richiesta classica (banco pulita per documento / livello B pulita / vere) | 1,00 / 1,55 / 2,01 (richiesta di oggi 1,57 / 2,24 / 5,29) | § 51.2 |
| richiesta classica senza il difetto delle testatine, per pagina (banco pulita: classica / GLM / Xiaomi) | 1,83 / 1,56 / 1,32 | § 51.2 |
| tempo ed energia a pagina, libro di 300 pagine (richiesta di oggi / classica) | 0,313 s e 4,37 J / 0,233 s e 4,42 J | § 51.2 |
| **il difetto delle testatine**: livello B, pulita, pagine col difetto (Apple / GLM / Xiaomi) | 1,97 / 3,67 / 2,75 | § 51.2 |
| idem, pagine senza il difetto | 2,53 / 1,30 / 1,04 | § 51.2 |
| banco senza il difetto (153 pagine; Apple / GLM / Xiaomi) | 2,56 / 1,56 / 1,32 | § 51.2 |
| **verità senza testatine**: banco per documento, pulita (Apple / classica / GLM / Xiaomi / voto) | 1,56 / 0,98 / 0,95 / 0,76 / 0,76 | § 51.2, voce 9 |
| idem, livello B per pagina, pulita | 2,14 / 1,46 / 1,58 / 1,04 / 1,12 | § 51.2, voce 9 |
| idem, pesato sul corpus, pulita (Apple / classica / GLM / Xiaomi; prima 1,90 / 1,50 / 3,06 / 2,22; strumento corretto il 1° dicembre, § 7: prima della correzione 1,79 / 1,40 / 1,91 / 1,11 e 1,92 / 1,52 / 3,07 / 2,23) | 1,76 / 1,37 / 1,90 / 1,11 | § 51.2, voce 9; § 52.9 |
| idem, codici del livello B (Apple / GLM / Xiaomi; frase 4.18: prima 1,64 / 5,20 / 3,17 con la build 5) | 1,39 / 3,11 / 1,17 | § 51.2, voce 9 |
| idem, due velocità, Xiaomi sul 30 % / sul 50 % (Apple 2,06, Xiaomi su tutte 1,16) | 1,28 / 1,21 | § 51.2, voce 9 |
| cifre sbagliate per cento cifre vere (banco pulita: Apple / GLM / Xiaomi / voto) | 0,91 / 0,16 / 0,06 / 0,16 | § 51.2 |
| parole fuori posto per cento (banco rovinata: Apple / GLM / Xiaomi / voto) | 7,37 / 3,29 / 3,49 / 3,25 (livello B 8,51 / 1,68 / 2,29 / 1,81) | § 51.2 |
| Xiaomi compresso contro piena precisione, parole perse per pagina, pulita | 1,894 contro 1,906 (−0,012) | § 51.2 |

## 14. Il campione pubblico (laboratorio, codice della build 6, 1° dicembre)

Materiale nuovo e **a parte** (BANCO_OCR § 52): strato W, 91 pagine antiche di Wikisource con la trascrizione convalidata (25 documenti; la
trascrizione sbaglia circa una parola su cento, § 52.0); strato D, 75 pagine di Gazzetta, Camera, ISTAT e bilanci rifatte come scansioni pulite e
rovinate (15 documenti; la verità è la lettura dell'iPad sul PDF col testo, con due limiti dichiarati: le scritte dei grafici ISTAT e righe di
tabella dei bilanci, § 52.2). Prima misura, senza storia; **non è omogenea con le sezioni sopra** (materiale e metro diversi: variante adattata,
con le parole spezzate ricomposte e l'apostrofo che separa; intervalli per documenti). Campo; stato `misure/20261201_1408_20261201_0e97857_mac6_misure_p/`
(`metri.json` `18d5fb9b…`); materiale: manifesti W `a124b2f7…` e D `e9bad320…`; codice della build 6 (`0e97857`), officina `5445059a…`; lettori
nelle stesse versioni e coi pesi dei giri precedenti (Surya 2.5, GLM-OCR Q8 e a piena precisione, Xiaomi-OCR-0 Q8, docling 2.150.1, Granite Docling,
Marker 2.2, dots.ocr Q8; BANCO_OCR § 52.0 e § 52.11).

| misura | via di Apple | classica | via GLM | via di Xiaomi | paragrafo |
|---|---|---|---|---|---|
| parole perse, W | 19,63 [10,03; 31,95] | 9,64 [6,51; 12,85] | 3,40 [1,75; 5,66] | 5,27 [3,46; 7,12] | § 52.3 |
| idem, W senza i due documenti dalla verità dubbia | 14,16 | 9,86 | 2,45 | 5,28 | § 52.3 |
| parole perse, D pulita | 13,04 [8,07; 18,89] | 6,59 [3,27; 11,28] | 6,05 [2,92; 10,32] | 5,22 [2,15; 9,75] | § 52.3 |
| parole perse, D rovinata | 12,34 [7,42; 18,12] | 7,16 [3,87; 11,73] | 7,82 [4,46; 11,78] | 5,25 [2,16; 9,72] | § 52.3 |
| due colonne (gruppo fissato prima: Gazzetta e Camera, 31 pagine), pulita / rovinata | 7,05 / 6,79 | 1,55 / 2,93 | 1,62 / 4,40 | 0,20 / 0,36 | § 52.4 |
| *esplorativo*: Gazzetta e Camera intere (35 pagine), pulita / rovinata | 8,58 / 8,04 | 1,89 / 2,83 | 1,56 / 4,39 | 0,42 / 0,57 | § 52.4 |
| stampe del Cinque e Seicento (24 pagine) | 14,44 | 14,97 | 5,42 | 10,48 | § 52.4 |
| bilanci, D pulita (20 pagine; indicativo) | 31,03 | 23,03 | 14,29 | 14,66 | § 52.4 |
| righe dei bilanci tolte come arredo di pagina (fra parentesi: per cento di parole fra estratte e rimaste) | 657 (18,3) | 821 (19,4) | 538 (13,4) | 480 (11,5) | § 52.4 |
| plausibili inventate per mille / fuori posto per cento, W | 12,75 / 4,85 | 13,35 / 6,59 | 2,65 / 1,93 | 4,75 / 1,78 | § 52.5 |
| giudice alla cieca, 12 pagine: vittorie contro la via di Apple | — | — | 10 su 12 (Apple 1, pari 1) | 10 su 12 (Apple 0, pari 2) | § 52.7 |
| secondi a pagina, catena intera, W / D pulita (pomeriggio, indicativi) | 0,34 / 0,48 | 0,26 / 0,32 | 7,6 / 12,9 | 4,6 / 9,4 | § 52.8 |

Lettori del laboratorio, parole perse W / D pulita / D rovinata: Surya 2,28 / 2,55 / 2,72; GLM compresso da solo 2,97 / 3,97 / 5,74; GLM a piena
precisione 3,06 / 5,55 / 5,69; Xiaomi compresso da solo 4,90 / 3,12 / 3,17; Marker (modo veloce) 7,02 / 5,08 / 5,51; docling 13,93 / 4,85 / 5,38;
Granite 18,29 / 16,93 / 18,34; dots.ocr Q8, solo W, 2,16. Il 5,69 di GLM a piena precisione e il 2,16 di dots.ocr vengono dalle misure delle 15:15
(`misure/20261201_1515_…_misure_p/`, `metri.json` `90a932d6…`); il resto da quelle delle 14:08, con gli stessi valori. **Contro i libri di studio** (§ 13, verità senza testatine): le stesse quattro vie
perdevano fra 0,76 e 1,56 per documento sul banco; il confronto è affiancato, non appaiato (§ 52.6).

## 15. Qwen 4 al banco (laboratorio, 7-8 dicembre)

Un modello nuovo, **fuori dall'app** (BANCO_OCR § 53): Qwen4-35B-A3B dai pesi ufficiali FP8 (revisione `aeea6b31…`), convertito e compresso in
Q4_K_M con gli strumenti di llama.cpp al commit `8b8662c` (file `1dc3e91b…`), su questo Mac (M5 Pro, 24 GB), nell'impostazione finale del § 53.5
(scelta dopo i costi, prima di vedere la qualità: registro del giro, voci 14-19, esplorative). Campione pubblico: stessi materiali e stesso metro del
§ 14, e i lettori di riferimento tornano al centesimo coi valori di quella sezione (W: `misure/20261208_0411_q4p/`; D pulita: `misure/20261208_0612_q4p/`, `metri.json` `f05b619f…`; D rovinata:
`misure/20261208_0716_q4p/`, `91d52c9a…`). Banco (sottoinsieme fisso, metro della pagina sola con la verità
dell'iPad), livello B (primo blocco di 24 pagine preso da solo, verità senza testatine) e scansioni vere (metro di `vere_g.py`): i lettori di
riferimento dalle loro uscite dei giri precedenti sulle stesse pagine, misurati con lo stesso metro di Qwen 4 (§ 53.9, § 53.10); il § 13 non riporta
questi sottoinsiemi, quindi non si confrontano con lui. Prima misura, senza storia. Campo; stato `misure/20261208_0411_q4p/` (`metri.json` `0064c76b…`),
`misure/20261208_0612_q4p/`, `misure/20261208_0716_q4p/` (`91d52c9a…`), `misure/20261208_0435_banco_sub/` (`c29f5849…`), `misure/20261208_0634_livB/` (`9a81f6b1…`),
`misure/20261208_0503_vere/` (`2bac2da5…`); laboratorio `qwen4_banco_20261207/`, commit del repo `efe9c4e`.

| misura | Qwen 4 (Q4_K_M) | GLM grezzo | Xiaomi grezzo | Surya | via di Apple | paragrafo |
|---|---|---|---|---|---|---|
| parole perse, W (91 pagine antiche) | 3,18 [1,97; 4,71] | 2,97 | 4,90 | 2,28 | 19,63 | § 53.6 |
| plausibili inventate per mille, W | 4,71 | 2,57 | 4,66 | 2,82 | 12,75 | § 53.6 |
| parole perse, D pulita (74 pagine) | 2,45 [0,47; 5,64] | 3,97 | 3,12 | 2,55 | 19,08 (stanotte; 13,04 il 1° dicembre) | § 53.8 |
| parole perse, D rovinata, solo le 42 pagine lette entro il tetto (9 documenti; indicativo): Qwen 4, e nelle altre colonne la differenza di Qwen 4 contro quel lettore sulle stesse pagine | 3,26 (una pagina inceppata) | +1,22 | +1,92 | +2,84 [+0,02; +7,35] | −9,94 | § 53.8 |
| parole perse, D pulita: bilanci (20 pagine) / due colonne (31) / pagine con tabelle (23) | 0,82 / 0,36 / 5,65 | 1,80 / 1,67 / 7,06 | 1,53 / 0,39 / 6,25 | 0,79 / 0,24 / 5,56 | 31,03 / 17,17 (stanotte; 7,05 il 1° dicembre) / 31,05 | § 53.8 |
| giudice alla cieca, 12 pagine: vittorie di Qwen 4 | — | 8 a 4 | 6 a 5, un pari | — | — | § 53.11 |
| parole perse, banco, sottoinsieme fisso, pulita / rovinata (10 pagine, metro della pagina sola; indicativo) | 8,47 / 8,03 | 7,77 / 7,70 | 7,31 / 7,19 | 7,60 / 7,48 | 9,05 / 11,12 | § 53.9 |
| richiami di nota letti su 22, banco, pulita / rovinata | 16 / 9 | 17 / 17 | 21 / 22 | 21 / 21 | 0 / 1 | § 53.9 |
| parole perse, livello B pulito / rovinato (23 pagine, verità senza testatine; indicativo) | 1,09 / 1,05 | 6,03 / 6,05 | 1,51 / 1,38 | 0,15 / 0,57 | 2,75 / 3,05 | § 53.9 |
| parole perse, scansioni vere (14 pagine; indicativo) | 0,20 | 2,80 | 1,95 | 0,00 | 4,75 (righe grezze) | § 53.10 |
| parole in più, scansioni vere (48 su una pagina sola per Qwen 4) | 49 | 1 | 1 | 6 | 25 (righe grezze) | § 53.10 |

Costi per pagina sulle stesse 12 pagine (P1), per strada: Q2_K tutta in memoria 129,8 s (ripetizioni su 9 pagine), 1,3 GB scritti; Q4_K_M con le
impostazioni di serie 52,1 s, **233,9 GB scritti** in 11 minuti; Q8_0 con gli esperti dal disco 484 s, 129 GB letti a pagina; InferSSD con la Q4_K_M
36,8 s, 43 GB letti a pagina; impostazione finale: 40,5 s sulle 91 pagine antiche (cache dei prompt ancora accesa: 26,5 GB scritti in 65 minuti),
poi con la cache spenta 35,7-53,9 s a pagina sui libri, sulle scansioni vere e sulle pagine digitali, nessuna pagina scambiata, 0,05-0,7 GB scritti a
corsa, 12-19 GB letti a pagina (§ 53.5, § 53.8-53.10). Disco in tutta la notte (SMART): 596 GB scritti, 373 dei quali dallo swap delle impostazioni di
serie, e 7,5 TB letti.

## 16. Qwen 4 come arbitro, strade e compressioni (laboratorio, 8-9 dicembre)

Un modello **fuori dall'app** (BANCO_CORRETTORE § 8, BANCO_OCR § 54): Qwen4-35B-A3B dai pesi ufficiali FP8 (revisione `aeea6b31…`), compresso da noi con
gli strumenti di llama.cpp (`8b8662c`); l'arbitro principale è la IQ3_XXS con la mappa d'importanza, tutta nella grafica (file da 13,78 GB), su questo
Mac (M5 Pro, 24 GB). **Le misure dell'arbitro non sono le parole perse della pagina**: contano gli errori nei punti in cui le due letture dell'app
discordano davvero (i dubbi locali, § 11 e BANCO_CORRETTORE § 3.2), con la verità del flusso; a novembre erano fra il 4 e il 6 per cento degli errori
di lettura delle stesse pagine (dedotto, § 11). Soglie scelte sui 723 dubbi di novembre (sviluppo) e verificate senza ritoccarle sui 1.512 dubbi
nuovi (prova: 99 documenti; livello B, estensione e banco nelle due forme, pagine antiche, digitali pulite e rovinate). Intervalli al 95 per cento per
documenti (per il livello B e l'estensione il documento è la pagina; raggruppando per volume cambiano di un punto o due, BANCO_CORRETTORE § 8.1).
Prima misura per Qwen 4; i giudici di novembre (§ 11) rifatti sulla stessa prova coi loro modelli e il loro client (llama.cpp b11429 ricompilato,
`f870cafd…`, e controllato con Qwen3.5-4B senza immagine), con le soglie di novembre, che la griglia sullo sviluppo ridà uguali (l'immagine piccola e
Gemma con l'immagine, aggiunte al metodo, con quelle della griglia). Campo; conti in `misure/20261209_0022_arbitro_sviluppo/`,
`misure/20261209_0305_arbitro_prova/` (`conti.json` `d8a6ba1d…`) e `misure/20261209_0300_flusso_confronto/` (`confronto.json` `927bbd3a…`) del
laboratorio `qwen4_arbitro_strade_20261208/`, commit del repo `79799f0`. Impronte: metodo congelato `35e5f2b0…`; prefisso della prova
`prova_1500.jsonl` `f2586de8…`; dubbi dello sviluppo `dev_723_alto.jsonl` `fb484374…` (i 723 di novembre, `dev_723.jsonl` `5b2383f3…`, coi
ritagli alti); `conti_arbitro.py` `c4a5418b…` e `confronto_flusso.py`
`698a709d…` (le versioni dei conti di prima delle 01:14 senza impronta, BANCO_CORRETTORE § 8.1); officina della build 6 `20261129_933867f_mac5+`
per la misura sul flusso.

| regola | sviluppo: errori dopo, su 138 | prova: corretti / introdotti | prova: errori dopo, su 297 | prova: variazione [per documenti] | paragrafo |
|---|---|---|---|---|---|
| tenere sempre la lettura di oggi | 138 | 0 / 0 | 297 | — | BANCO_CORRETTORE § 8.4 |
| il voto del terzo lettore (Xiaomi) | 58 | 173 / 117 | 241 | −19 % [−49; +16] | § 8.4 |
| Qwen 4 col ritaglio, così come risponde | 153 | 170 / 259 | 386 | +30 % [−9; +74] | § 8.4 |
| Qwen 4 col ritaglio, almeno 0,8 | 111 | 147 / 116 | 266 | −10 % [−31; +14] | § 8.4 |
| Qwen 4 senza immagine, così come risponde | 132 | 157 / 120 | 260 | −12,5 % [−31; +7] | § 8.4 |
| **Qwen 4 senza immagine, almeno 0,9** | 96 | **102 / 12** | **207** | **−30 % [−42; −20]** | § 8.4 |
| il voto, oppure Qwen 4 col ritaglio almeno 0,99 | 65 | 174 / 122 | 245 | −17,5 % [−48; +16] | § 8.4 |
| il voto con Qwen 4 come terzo lettore (rilettura del ritaglio) | 92 | 161 / 104 | 240 | −19 % [−46; +11] | § 8.4 |
| il voto con due terzi lettori (Xiaomi e la rilettura di Qwen 4; esplorativa) | 50 | 151 / 52 | 198 | −33 % [−56; −10] | § 8.4 |
| (novembre) Qwen3.5-4B senza immagine, almeno 0,7 | 101 | 101 / 16 | 212 | −29 % [−40; −19] | § 8.5 |
| (novembre) Qwen3.5-4B con l'immagine grande, almeno 0,95 | 121 | 65 / 63 | 295 | −1 % [−13; +15] | § 8.5 |
| (novembre) Qwen3.5-4B con l'immagine grande, almeno 0,7 | 135 | 142 / 248 | 403 | +36 % [−7; +85] | § 8.5 |
| (novembre) Gemma 4 E4B con l'immagine, almeno 0,99 (aggiunta al metodo) | 137 | 11 / 7 | 293 | −1 % [−5; +3] | § 8.5 |
| (novembre) Gemma 4 E4B senza immagine, almeno 0,6 | 106 | 109 / 41 | 229 | −23 % [−35; −12] | § 8.5 |
| (novembre) il modello di Apple con l'immagine | 237 | 117 / 319 | 499 | +68 % [+36; +106] | § 8.5 |

Per materiale, sulla prova (corretti / introdotti): **libri** (186 errori, 81 documenti) il voto 145 / 32 (−61 % [−77; −35]), Qwen 4 senza immagine
almeno 0,9 93 / 12 (−43,5 % [−54; −31]); **pagine antiche** (75, 10 documenti) il voto 11 / 74 (+84 % [+13; +194]; 63 dei 74 sono una «s» letta «f»,
la s lunga: dedotto), Qwen 4 2 / 0; **digitali** (36, 8 documenti) il voto 17 / 11 (non sicuro), Qwen 4 7 / 0 (−19 % [−48; −3]).

**Sulla pagina** (le scelte rimesse nella via GLM dell'app; la lettura senza cambi rifatta nella notte dell'8-9 dicembre è uguale nel metro, pagina per
pagina, a quella del 29 novembre, § 12): sulle 179 pagine-forma con i dubbi della prova, dove tutti i dubbi locali sono stati giudicati (82.723 parole
vere, 2.087 errori della pagina, il 2,52 per cento), il voto ne toglie 121 (il 5,8 per cento; −0,146 punti [−0,209; −0,092]), il voto con due terzi
lettori 119, il voto con Qwen 4 come terzo lettore 115, Qwen 4 senza immagine almeno 0,9 84 (il 4,0 per cento; −0,102 [−0,147; −0,064]): tutte meglio
con sicurezza. Su tutte le 1.328 pagine-forma dei tre insiemi (515.304 parole vere, 17.211 errori), dove solo i dubbi di 308 pagine-forma sono stati
giudicati, l'1,2 per cento col voto (17.011) e lo 0,8 con Qwen 4 (17.080) (BANCO_CORRETTORE § 8.6).

Costo di un dubbio da arbitro, per strada (20 dubbi, mediane; energia col carico del sistema, che si aggiorna una volta al minuto): IQ3_XXS 2,1 s col
ritaglio e 0,25 senza immagine (134-135,5 J e circa 15 J nelle corse lunghe dello sviluppo e della prova); IQ4_XS con la mappa 9,2 e 1,0 s (140 J col
ritaglio, indicativo); UD-IQ4_XS di Unsloth 13,6 e 2,7 s (231 J col ritaglio, indicativo); Q4_K_M 18,5 e 7,9 s (BANCO_CORRETTORE § 8.2).

**Le strade da lettore** (BANCO_OCR §§ 54.3-54.5; campo): le 12 pagine di P1 del § 15 (6 antiche, 6 digitali pulite) e il sottoinsieme fisso del
banco (12 pagine di libri in forma pulita, 10 con la verità), con l'istruzione del § 15, le impostazioni contro lo swap e l'immagine fino a 2.116
segni salvo dove detto; llama.cpp `8b8662c` (`llama-server` `9f82fab6…`); il 9 dicembre dalle 03:54 alle 07:07, una corsa alla volta, batteria ferma
all'80 per cento; conti in `misure/20261209_0618_riassunto_strade/` del laboratorio, coi metri del § 15, e, per la IQ4_XS con la testa MTP e il banco
con l'immagine grande, in `misure/20261209_0721_riassunto_strade/` e `misure/20261209_0659_strade_banco/`. File: IQ4_XS (18,94 GB) e IQ3_XXS (13,78 GB)
con la mappa d'importanza (0,40 GB), nostri, dal tronco Q8_0 del § 15; testa MTP Q8_0 (2,0 GB), nostra, dall'FP8 ufficiale, con la Q4_K_M e la IQ4_XS
(la UD-IQ4_XS ha la sua); UD-IQ4_XS di Unsloth,
revisione `252c8a4e…`, con le impronte nel BANCO_OCR § 54.0 (eccezione dichiarata, solo al banco). Energia indicativa: finestre di 6-13 minuti con la
sonda a un minuto. Tempi: mediane delle 11 pagine dopo la prima. Impronte degli strumenti dei conti della seconda parte (in
`misure/20261209_0648_riassunto_strade/IMPRONTE_STRUMENTI.txt`): `riassunto_strade.sh` `400ee692…`, `misure_strade.py` `b6554c08…`,
`banco_strade.py` `1a01cf30…`, `accordo_strade.py` `44d7d941…`, `costi_arbitro.py` `3fab5bb5…`, `costi_q4.py` del § 15 `bee691d1…`; insieme fisso
`dati/fisso_120.jsonl` `0b4bf37f…`; pesi di stanotte con le impronte in `registri/impronte_pesi.txt` (IQ3_XXS `27edf5dc…`, IQ4_XS `be80197f…`, testa
MTP `74b846ce…`, mappa d'importanza `6ba86ff4…`).

| strada | secondi a pagina, P1 | lettura del prompt / scrittura, segni al secondo | letti dal disco a pagina | energia netta a pagina | parole perse su P1 (antiche / digitali) | parole perse sul banco (richiami di nota su 22) |
|---|---|---|---|---|---|---|
| Q4_K_M | 42,7 | 115 / 35 | 14,0 GB | 0,54 Wh | 3,20 (2,42 / 4,00) | 8,47 (16) |
| Q4_K_M con la testa MTP | 60,6 | 81 / 26 | 29,7 GB | 0,54 Wh | 3,63 (2,35 / 4,96) | — |
| Q4_K_M con l'immagine fino a 4.096 segni | 57,6 | 92 / 32 | 22,4 GB | 0,55 Wh | 2,94 (2,51 / 3,38) | 8,12 (14) |
| UD-IQ4_XS di Unsloth | 39,4 | 124 / 35 | 10,5 GB | 0,52 Wh | 3,52 (2,32 / 4,76) | 8,39 (10) |
| UD-IQ4_XS con la sua testa MTP | 45,0 | 99 / 37 | 16,8 GB | 0,38 Wh | 3,68 (2,48 / 4,92) | — |
| IQ4_XS con la mappa | 37,1 | 127 / 40 | 8,9 GB | 0,30 Wh | 3,65 (2,42 / 4,92) | 8,26 (10) |
| IQ4_XS con la mappa e la testa MTP | 43,0 | 95 / 40 | 14,3 GB | 0,47 Wh | 3,62 (2,35 / 4,92) | — |
| IQ3_XXS con la mappa, tutta nella grafica | 17,9 | 391 / 61 | 0,17 GB | 0,30 Wh | 6,43 (7,86 / 4,96) | 8,24 (15) |

Con lo stesso file e le stesse impostazioni la Q4_K_M scrive al byte gli stessi testi della notte prima (P1 e banco); l'1,53 per cento della notte
prima su P1 veniva da corse sui documenti interi, dove il metro conta anche le pagine vicine, e non si confronta (BANCO_OCR § 54.3). Cambiando solo
le impostazioni, sullo stesso file, P1 passa da 3,69 e 3,38 a 2,42 e 4,00 (antiche e digitali, BANCO_OCR § 53.7): le differenze fra le strade su P1
stanno dentro questo, salvo la 3 bit sulle pagine antiche (una pagina lunga: 165 parole perse su 1.737). Con la MTP il testo cambia su 7, 6 e 6 pagine
su 12 (Q4_K_M, UD-IQ4_XS, IQ4_XS; segni proposti accettati 83,2, 83,5 e 81,9 per cento), con l'immagine grande su 10. Sul banco, con lo stesso
metro (§ 15): GLM grezzo 7,77, Xiaomi 7,31, Surya 7,60. La MTP accetta più di otto segni proposti su dieci ma non accelera, con gli esperti in parte
sul disco.

**Le strade da arbitro sull'insieme fisso** (BANCO_CORRETTORE § 8.7; campo): 120 dubbi dello sviluppo (seme «20261208|fisso», 23 errori), modi col
ritaglio e senza immagine; per la IQ3_XXS giudizi, tempi ed energia della corsa dello sviluppo (723 dubbi, i 120 compresi); conti in
`misure/20261209_0544_riassunto_strade/` e, per Strata, `misure/20261209_0648_riassunto_strade/` (UD-IQ4_XS) e `misure/20261209_0721_riassunto_strade/`
(Q4_K_M).

| strada | stessa scelta della Q4_K_M, col ritaglio / senza immagine | errori dopo così come risponde, su 23 | secondi a dubbio | energia netta a dubbio |
|---|---|---|---|---|
| Q4_K_M | — | 26 / 24 | 17,5 / 7,3 | 271 / 88 J |
| UD-IQ4_XS di Unsloth | 93,3 / 83,3 per cento | 23 / 18 | 12,3 / 2,6 | 255 / 36 J |
| IQ4_XS con la mappa | 90,0 / 85,0 per cento | 27 / 17 | 8,8 / 0,81 | 174 / 21 J (indicativo: finestra di meno di 2 minuti) |
| IQ3_XXS con la mappa (corsa dello sviluppo) | 82,5 / 84,2 per cento | 29 / 27 | 2,1 / 0,26 | 134 / 15 J |
| Strata con la UD-IQ4_XS | 95,0 / 78,3 per cento | 24 / 15 | 2,56 / 0,72 | circa 113 J (indicativo) / non vale |
| Strata con la Q4_K_M | 92,5 / 95,0 per cento | 30 / 22 | 2,72 / 0,79 | circa 95 J (indicativo) / non vale |

**Strata 0.2.28** (BANCO_OCR § 54.6; campo): compilato da noi (`strata` `08c89854…`, `strata-vision` `2af94608…`), coi nostri file e con la
UD-IQ4_XS; MTP spenta, ma le bozze dal suffisso accese di serie (registro delle deviazioni del giro, voce 20); dalle 06:19 alle 07:21. Da lettore, con
la UD-IQ4_XS e con la Q4_K_M: 23,4 s a pagina su P1 (llama.cpp 39,4 e 42,7), lettura del prompt 811 e 818 segni al secondo (dal motore, senza la
codifica dell'immagine: non si confronta con quella di llama.cpp), scrittura 41, 29,7 e 41,7
GB letti dal disco a pagina, 0,21 e 0,37 Wh a pagina (indicativo); parole perse su P1 3,84 e 3,81, sul banco 7,99 (11 richiami) e 8,57 (12). Da
arbitro con la UD-IQ4_XS: 14,7 e 6,3 GB letti dal disco a dubbio (SMART: 2,55 TB in tutta la corsa, 7 minuti); stessa scelta di llama.cpp con lo
stesso file in 116 e 107 dubbi su 120 (con la Q4_K_M 111 e 114). Senza le bozze dal suffisso (`--suffix-draft 0`, UD-IQ4_XS su P1, esplorativa):
25,4 s a pagina invece di 23,4, scrittura 39,3 invece di 41,0, parole perse identiche (3,84), testo diverso su una pagina su 12: le bozze pesano poco.
In tutto il giro SMART conta 16,4 TB letti, 7,9 dei quali dalle corse di Strata, e 120 GB scritti; conti finali in
`misure/20261209_0721_riassunto_strade/`. **MLX** (mlx-vlm 0.8.4, BANCO_OCR § 54.7): la conversione a 4 bit è stata fermata dalla guardia dello swap
dopo 9 secondi (1,62 GiB scritti nello swap in 10 secondi); lettore e arbitro non misurati.

## 17. La guida con VoiceOver: dal gesto alla frase (15-16 dicembre 2026, build 71 e 72 dell'iPad)

Campo, con VoiceOver vero nel simulatore: iPad Pro 11 pollici (M5), iOS 27.0, velocità di serie della voce (17,7 caratteri al secondo); Xcode 27.2,
macOS 27.0.1. La prova è `testGuide_voiceOver_everyConfirmationIsHeard`, col documento della guida. Il tempo va dal gesto giusto all'inizio della
frase. «Build 71»: codice di `401e6cd`, mediane di tre corse. «Build 72»: codice di `d896515`, mediane di tre corse; una quarta con la voce
registrata intera e una sull'iPhone 16 (iOS 27.0) danno gli stessi tempi entro 0,1 s. Dati grezzi nel laboratorio del giro, `prove/` e `registri/`.

| Passo | Build 71 | Build 72 |
|---|---|---|
| Importa un documento | 6,3 s | 3,4 s |
| Documento aperto (da quando il cursore è nel testo) | 11,2 s | 4,8 s |
| Avanzare nel testo (il testo si ascolta tutto) | 5,5 s, su un titolo | 26,5 s, su un paragrafo di 397 caratteri |
| Scrub verso i comandi | 0,1 s, tagliata 3 volte su 3; intera dopo 6,3 s | 3,4 s |
| Scrub verso il testo | 0,1 s, tagliata 3 su 3; intera dopo 12,8 s | 4,2 s |
| Testo più grande | 4,2 s | 1,9 s |
| Finestra del segnalibro | 1,9 s | 2,6 s |
| Segnalibro salvato | 1,1 s, tagliata 3 su 3, voci sovrapposte fino a 166 ms; intera dopo 13,3 s | 4,8 s |
| Nota trovata (la nota si ascolta tutta) | 7,7 s | 7,6 s |
| Salto al richiamo | 0,1 s, tagliata 3 su 3; intera dopo 12,7 s | 4,2 s |
| Ritorno alla Home | 1,1 s, tagliata 3 su 3; intera dopo 5,2 s | 4,4 s |

Nella build 71, 15 frasi su 33 tagliate e 32 su 33 entrate a volume abbassato; nella 72 nessuna, e nessuna sovrapposizione. Il volume su un
dispositivo vero non è misurato. La prova simulata della regola (una persona a caso, 13.500 guide, 405.187 frasi) segnala 8 casi rari, tutti lievi
(CARRYOVER, sezione 4).

## 18. La guida, chiusura e test esterno (19 dicembre 2026, build 73 dell'iPad e 9 del Mac)

Codice finale `09b3260` (dalla base `27d39e9`, build 72; la persona a caso è misurata su `123fde3`, da cui `09b3260` cambia solo prove e
note per i tester); Xcode 27.3 (27C47), macOS 27.0.1; simulatori iPhone 16 e iPad Pro 11 pollici (M5)
con iOS 27.0 (24A434) e 26.5 (23F77). Dati grezzi nel laboratorio del giro (`giro_guida_chiusura_20261219_27d39e9`: `registri/`, `cure/`,
`audio/`, `revisione1`-`revisione4`).

**La persona a caso** (la regola della guida di iPhone e iPad simulata nel banco, 27.000 guide, semi da 1 a 3.000 per nove casi; campo). Sulla
base, col giudice corretto in questo giro: 11 casi, tutti lievi e già presenti prima. Sul codice finale: **nessuna regola rotta**, 807.266 frasi,
27.234 saltate perché non valevano più, 86.239 dette in un'altra forma; gli stessi conti, rifatti dalla terza revisione sullo stesso codice. Il
giudice è cambiato tre volte nel giro (G1, G2, G3: errori del giudice trovati dalle revisioni); ogni cambio è stato provato anche sul codice di
prima, senza nascondere casi.

**L'audio** (ElevenLabs, Eleven v4, voce Giulia, stesse impostazioni, seme 1214): 12 frasi (7 nuove, 5 cambiate), 2.522 caratteri, **2.526
crediti** (tetto 3.000). Controllo automatico: 10 pulite, 2 da sentire («zeta» trascritta «Z», falso allarme noto; il nome dell'app in
`fine.riepilogo.prima`). Il momento in cui lo scrub è nominato, misurato col riconoscimento locale di Apple nei 14 file con la forma completa:
uguale entro 0,3 s alla misura del 14 dicembre; ora il motore usa la tabella misurata (margine 0,15 s) al posto della stima.

**La vista di lettura** (campo, VoiceOver vero del simulatore, senza la guida, testo alla dimensione massima):

| Misura | Prima (base) | Dopo (codice finale) |
|---|---|---|
| iPhone 16, iOS 27.0: «avanti» su otto paragrafi più alti dello schermo | fermo sul primo | tutti e otto, e «indietro» fino al titolo |
| Cambiare verso su un paragrafo più alto dello schermo | suono di bordo | suono di bordo (limite noto, § 2.2) |
| iPhone 16 in orizzontale, libro aperto in orizzontale: celle oltre il bordo destro | 59 pt | 0 |
| Lo stesso: testo oltre il bordo destro | 39 pt | 0 |
| iPad Pro 11, iPadOS 27.0: Annulla nella finestra del segnalibro dopo aver scritto | il cursore sulla maniglia «Ridimensiona» | il cursore sul paragrafo, e «Ridimensiona» mai detto nei 4 s dopo (un campione ogni 0,1 s) |

**Le reti sul codice finale** (`09b3260`, campo; etichette `gc1219_09b3260` e simili, nel laboratorio delle generazioni): letture identiche
52 su 52 sulle due generazioni, identità al byte 104 su 104 per generazione, risorse visive identiche (111 elementi al loro posto);
annotazioni 52 su 52; parlato con la vista vera dell'iPad 192 descrizioni su 192 identiche al byte (630.124 elementi); confronto
iPad-Mac 192 su 192 al byte (628.256 elementi); banco delle scansioni identico alle build 8 e 7 (234 letture su 234); suite dell'app
senza errori sui quattro simulatori (409, 407, 392 e 390 prove passate); prove d'interfaccia del Mac 21 senza errori; `validate.sh` 1248
test senza errori; la prova al contrario dello schema dei passi rossa, come deve.

## 19. L'overhaul grafico, prima tappa: quanto costa l'aspetto (20 dicembre 2026, build 74 dell'iPad e 10 del Mac)

Prima: `df73100` (build 73+). Dopo: il ramo dell'overhaul, ai commit scritti riga per riga. Xcode 27.3 (27C47), macOS 27.0.1, simulatori iPad Pro 11
pollici (M5) e iPhone 16 con iOS 27.0 (24A434), configurazione Debug, stesso simulatore nelle due versioni, misure alternate (campo). Sono
tempi del Mac di sviluppo: dicono se una cosa costa di più di prima, non quanto ci mette un iPad A14. Dati grezzi nel laboratorio
`giro_overhaul_20261220_df73100` (`registri/ui_misure_*`, `ui_mem_*`, `uscite/misure_home.txt`, `impronta_*`, `heap_*`, `lampi_*`).

**La lettura** (un documento inventato di 30.000 elementi, sei aperture per corsa). Corse valide: quelle col Mac senza altre prove in
parallelo, in coppie alternate prima/dopo (`misure_*_f2`, `misure_*_f3`, `mem_dopo_3`, `fin_*`); le escluse sono scritte sotto.

| Misura | Prima (`df73100`) | Dopo, `2c3583c` | Dopo, con la cura (`f9f7afc` e `a72dfc5`) |
|---|---|---|---|
| Apertura, mediana della corsa | 2,41 e 2,48 s (`f2`, `f3`); 2,43 s (`fin_prima_1`) | 2,43 e 2,48 s (`f2`, `f3`) | 2,39 s (`mem_dopo_3`); 2,46 e 2,49 s (`fin_dopo_1`, `fin_dopo_2`) |
| Scorrimento di 40 schermate | 65-90 ms | 67-94 ms | 67-91 ms |
| Memoria alla prima apertura, oltre quella di partenza | 353-362 MB (otto corse) | 375-400 MB (sei corse) | **18, 19 e 49 MB** (tre corse) |
| Memoria alle aperture seguenti | 9,8-20,3 MB | 15,9-19,1 MB | 8,7-17,8 MB |

Escluse dalle mediane: le corse con altre prove in parallelo sul Mac (`misure_prima_f1`, `misure_dopo_f1`, `mem_prima_3` a 2,77 s, `misure_dopo_f4`
a 2,75 s) e quelle con le pause per leggere la memoria (`imp_*`); i loro numeri restano nei registri. La memoria «di partenza» cambia da una
prova all'altra (fra 35 e 50 MB): i valori sono differenze.

La memoria della prima apertura: con il tratto su misura dell'aspetto sulla finestra, ogni richiesta di un carattere crea due oggetti temporanei
di sistema in più (contati: 150.063 contro 90.062, 320 byte l'uno), cioè 18-19 MB con 30.000 elementi. La cura lascia andare i temporanei
elemento per elemento, mentre si misurano le altezze: tolgono anche quelli di prima (soprattutto le righe composte, 239 MB).

**Le altezze**, elemento per elemento (6.000 elementi, a 393 e 820 punti con la dimensione di serie, a 820 con una grande, a 1.366 con la più
grande delle normali): somme e impronte **identiche** prima e dopo la cura (`fin_prima_1`, `fin_dopo_1`).

**La schermata iniziale, ferma** (30 secondi; due corse per le righe dell'iPad coi valori doppi; dopo: `6a6df63` per l'iPad, `2c3583c` per
l'iPhone):

| Misura | Prima | Decorazioni piene | Discrete |
|---|---|---|---|
| iPad: processore dell'app | 0,00 s | 0,00 s | 0,00 s |
| iPad: processore del motore grafico del simulatore | 0,02 s | 1,55-1,57 s (il 5 % di un core) | 0,01 s |
| iPad: memoria dell'app | 20 MB | 25-26 MB | 22 MB |
| iPhone: processore del motore grafico, scuro e chiaro | non misurato | 1,12 e 2,00 s | non misurato |

**I lampi** (WCAG 2.3.1; video della schermata iniziale, caselle di 16 punti, luminanza relativa): zero in tutti i video. Il cambio più grande
in un secondo è 0,016 sull'iPad scuro, 0,040 e 0,061 sull'iPhone scuro e chiaro; per un lampo ne servono due opposti di 0,10.

**La barra della lettura**: stesse righe di prima in 1.080 combinazioni (30 larghezze, 12 dimensioni del testo, 3 scene); in 123, coi testi
grandi, è più bassa di 2-13 punti, perché «Indietro» non ha più il margine verticale che il sistema dava al pulsante di prima. Mai più alta.

## 20. L'overhaul grafico, seconda tappa: l'Ambra e i blu nuovi (21 dicembre 2026, build 75 dell'iPad e 11 del Mac)

Prima: `3382c4b` (build 74). Dopo: `e8c4904`, un commit di lavoro della seconda tappa, mai pubblicato e ricomposto in `b43a885` (la differenza
fra i due è nel laboratorio, `uscite/e8c4904_b43a885.diff`); dopo di lui sono cambiati, nell'Ambra, le giunture e i capi dei
nastri, la riga fra le sezioni, i colori dei fili, nebbie e veli un poco più tenui, e nella schermata iniziale la forma della zona calma intorno
alle intestazioni: niente che cambi il numero o la misura delle immagini. Stessi strumenti, stesse macchine e stessa configurazione del § 19 (Xcode 27.3, iOS
27.0, Debug), corse alternate sullo stesso simulatore, Mac senza altre prove in parallelo (campo). Sono tempi del Mac di sviluppo, non
dell'iPad A14. Dati grezzi nel laboratorio `giro_ambra_20261221_3382c4b` (`uscite/misure_m1_e8c4904/`, `uscite/misure_home.txt`,
`uscite/lampi.txt`, `prove/video/`).

**La lettura** (30.000 elementi inventati, sei aperture per corsa; mediana e, fra parentesi, minimo e massimo):

| Misura | Prima, corsa 1 | Dopo, Elettrico | Prima, corsa 2 | Dopo, Ambra |
|---|---|---|---|---|
| Apertura | 2,43 s (2,40-2,71) | 2,39 s (2,37-2,58) | 2,41 s (2,40-2,66) | 2,39 s (2,36-2,46) |
| Scorrimento di 40 schermate | 90 ms (69-92) | 89 ms (70-92) | 85 ms (70-90) | 89 ms (89-90) |
| Memoria alla prima apertura, oltre quella di partenza | 18,8 MB | 18,7 MB | 19,0 MB | 19,0 MB |
| Memoria alle aperture seguenti | 8,7-8,9 MB | 8,9-9,0 MB | 9,0 MB | 9,3-9,4 MB |

Le altezze, elemento per elemento (6.000 elementi, quattro combinazioni di larghezza e dimensione del testo): somme e impronte identiche in
tutte e quattro le corse, e uguali a quelle del § 19.

**La schermata iniziale, ferma, decorazioni piene** (30 secondi):

| Schermata | Processore dell'app | Processore del motore grafico del simulatore | Memoria dell'app |
|---|---|---|---|
| iPad scuro, prima (Elettrico della build 74) | 0,00 s | 1,29 s | 25 MB |
| iPad scuro, Elettrico | 0,00 s | 1,41 s | 26 MB |
| iPad scuro, Ambra | 0,00 s | 1,25 s | 23 MB |
| iPad chiaro, Ambra | 0,00 s | 1,36 s | 23 MB |
| iPhone scuro, Ambra | 0,00 s | 1,09 s | 22 MB |
| iPhone chiaro, Ambra | 0,00 s | 1,09 s | non letta |

Le due colonne del § 19 sommavano anche i processi comuni a tutti i simulatori; qui c'è solo quello del simulatore misurato.

**Il disegno della decorazione** (una volta per schermata, fuori dal filo principale; iPad da 1180 per 820 punti; codice di `b43a885`, sei
corse da sole, `uscite/costo_decorazione_ff405d3.txt`): Ambra 16,6 MB e 53 ms, Elettrico 19,8 MB e 109-113 ms.

**I lampi** (WCAG 2.3.1): zero in cinque video, quattro da un minuto per l'Ambra e uno di 35 secondi per l'Elettrico. Il cambio di luminanza più
grande in un secondo è 0,016 con l'Elettrico (iPad scuro) e 0,018-0,029 con l'Ambra; per un lampo ne servono due opposti di 0,10.

## 21. L'overhaul grafico, terza tappa: l'Acido e le altre schermate (22 dicembre 2026, build 76 dell'iPad e 12 del Mac)

Prima: l'app del codice della build 75 (`47f9b23`, lo stesso codice dell'app di `6942453`). Dopo: `430750e` più la prova nuova di `80e251e`,
prima delle cure della prima revisione (che non cambiano niente di ciò che si misura qui, salvo i segni dell'Acido e il colore dell'accento).
Xcode 27.3, iOS 26.5 sui simulatori iPad e iPhone, Debug, corse alternate prima e dopo sullo stesso simulatore. **Il Mac era carico**: insieme
giravano altri due simulatori e le prove d'interfaccia del Mac (alle 00:36 il processore libero era al 33,5 per cento); i confronti prima e
dopo restano validi, perché alternati nelle stesse condizioni, i valori assoluti meno. La lettura non è misurata: il giro non tocca il suo
codice, e l'atmosfera cambia solo i valori dei colori. Dati grezzi nel laboratorio `giro_acido_20261222_6f284e4` (`uscite/misure_home.txt`,
`uscite/lampi.txt`, `prove/video/`).

**La schermata iniziale, ferma, decorazioni piene, scura** (30 secondi; processore dell'app, memoria dell'app):

| Schermata | Prima (build 75) | Dopo |
|---|---|---|
| iPad, Elettrico | 0,02 s, 29 MB | 0,02 s, 30 MB |
| iPhone, Elettrico | 0,01 s, 27 MB | 0,02 s, 28 MB |
| iPad, Ambra | 0,02 s, 27 MB | 0,01 s, 27 MB |
| iPhone, Ambra | 0,01 s, 26 MB | 0,01 s, 26 MB |
| iPad, Acido | — | 0,02 s, 26 MB (chiaro: 0,02 s, 26 MB) |
| iPhone, Acido | — | 0,01 s, 25 MB |

**Il disegno della decorazione** (una volta per schermata, fuori dal filo principale; iPad da 1180 per 820 punti; `swift test` sul Mac di
sviluppo, una corsa, col Mac carico): pieno, Acido 19,6 MB e 69 ms, Ambra 16,6 MB e 56 ms, Elettrico 19,8 MB e 114 ms; discreto, il fondo
delle altre schermate, Acido 0,6 MB e 1 ms, Ambra 0,7 MB e 2 ms, Elettrico 4,9 MB e 20 ms.

**I lampi** (WCAG 2.3.1): zero in quattro video da un minuto dell'Acido (iPad e iPhone, scuro e chiaro). Il cambio di luminanza più grande in un
secondo è 0,008 sull'iPad scuro; sull'iPhone scuro 0,069 in una casella sola e fra due fotogrammi soli: è la barra di stato, a 22,3 secondi,
quando l'ora cambia minuto (fuori dalla barra il cambio più grande fra due fotogrammi è 0,02 livelli di grigio su 255). Per un lampo servono
due cambi opposti di 0,10.

**Il contrasto sotto aloni e veli** (aloni e veli composti tutti insieme punto per punto al massimo del respiro, senza zona calma; `DecorationTests`):
il testo dell'Acido tiene almeno 5,70 a 1 (Notte, iPad in verticale), l'Ambra 4,61 e l'Elettrico 7,18 come prima.

**I contrasti della tavolozza** (il valore più basso in tutte le combinazioni di famiglia, luminosità e «Senza colore»; il tasto nel caso peggiore,
col vetro trasparente e dietro il nero, il bianco, il fondo, il riquadro o un tono delle decorazioni; `AtmosphereTests`, tabella
`uscite/contrasti_v4.tsv`, codice `54706dc`): Acido, testo 7,3, testo secondario 6,4, accento 5,4, ruoli della lettura 5,3, bordo dei comandi 4,3,
scritta sul tasto 4,5, forma del tasto 4,1; con Aumenta contrasto testo 13,0 e scritta sul tasto 7,0. Nella stessa tabella, per confronto,
l'Elettrico 7,3, 6,0, 6,3, 5,3, 4,2, 4,5 e 4,0, l'Ambra 7,2, 5,8, 6,2, 5,1, 3,9, 4,5 e 4,0 (il bordo dei comandi è una forma: soglia 3).

## 22. Il punto di lettura, la guida e le prove (22-23 dicembre 2026, build 77 dell'iPad e 13 del Mac)

Prima: il codice della build 76 (`2478644`, o il commit subito prima della cura). Dopo: il commit di ogni cura. Xcode 27.3 (27C47), macOS 27.0.1,
simulatori iPhone 16 e iPad Pro 11 pollici (M5) con iOS 27.0 e 26.5, Debug. Tutto **campo**, salvo dove detto. Dati grezzi nel laboratorio
`giro_verifiche_20261222_2478644` (`registri/`, `prove/`).

**Senza VoiceOver, il numero di pagina scritto in alto** (`4eedfb1`; una prova d'interfaccia scorre col dito e legge il numero dalla fotografia; iPad con
iOS 26.5). Prima: scritto 4 e a schermo 7, scritto 7 e a schermo 11, scritto 10 e a schermo 14; lasciato il libro a pagina 14, si riapriva a pagina 1.
Dopo: uguali in 8 passi su 8 sui due iPad e sull'iPhone con iOS 27, e il libro si riapre alla pagina di prima.

**Senza VoiceOver, il passo che si tiene** (`9de153a` e `8384b4a`):

| Che cosa succede | Prima | Dopo |
|---|---|---|
| iPhone, iOS 27: si gira lo schermo due volte, il primo elemento che si vede | 28 → 43 | 28 → 28 → 28 |
| iPad, iOS 27 e 26.5: lo stesso | 52 → 52 (con questo libro non si spostava) | 52 → 52 → 52 |
| iPhone, iOS 27: si esce dall'app e si torna, l'altezza del passo sullo schermo | da 51 a 147 punti | non cambia |
| iPad, iOS 26.5: lo stesso | da 11,5 a 76 punti | non cambia |
| Due libri affiancati, lasciati agli elementi 30 e 45 | si aprono a 0 e 0 | 30 e 45 |

Rimisurare le altezze di un codice intero (47.000 elementi) a ogni cambio di larghezza costa circa 3,3 s, come prima: la misura è una sola per rotazione.

**Senza VoiceOver, il punto è ciò che si vede** (`da463c7`, le cure della revisione indipendente; prove d'unità sulla vista vera; prima = `25dc805`; iPhone
con iOS 26.5, salvo dove detto):

| Che cosa succede | Prima | Dopo |
|---|---|---|
| Si scorre altrove, si apre «Cerca nel libro» e si annulla (o si chiude la ricerca) | lo scorrimento passa da 1.264 a 3.027 punti | resta a 1.264 |
| Comando G coi risultati agli elementi 3, 10 e 25, partendo dal 3: si scorre fino al 12 e si va avanti | al 10, già passato | al 25 |
| Lo stesso, scorrendo poi fino al 40 e andando indietro | al 3 | al 25 |
| «Testo più grande», a quattro decimi d'un paragrafo | si torna al suo inizio | si resta a quattro decimi |
| Un salto a un'altra pagina: il numero in alto e il punto | restano fermi | seguono (pagina 1 di 4, elemento 7) |
| Due libri collegati, il primo scorso col dito fino al 40 | il secondo resta al 25 | va a 40, 40 o 60, secondo il collegamento |
| VoiceOver spento a due libri aperti, ai punti 30 e 45 | si vedono 0 e 0 | 30 e 45 |
| Guida di lettura accesa sull'elemento 40, schermo girato e rigirato | l'evidenza si spegne e in cima c'è il 60 | 40 in evidenza e in cima |
| iPad, iOS 27 e 26.5: celle preparate prima che si vedano, con la guida | gli elementi 33-36 attenuati al 71 % con niente in evidenza | pieni |
| iPad, iOS 27 e 26.5: celle preparate prima di una ricerca | tre o quattro elementi (fra il 19 e il 22) senza evidenza né «risultato N di 80» | ce l'hanno tutti |

**Con VoiceOver, il cursore quando si gira lo schermo** (iOS 27, quattro rotazioni dal paragrafo 41; il difetto resta, la cura è provata e non è
nell'app: CARRYOVER, sezione 4):

| | iPhone | iPad |
|---|---|---|
| Nell'app | 41 → 61 → 40 → 60 → 39 | 41 → 40 → 31 → 30 → 23 |
| Tenendo il primo elemento che si vede | 41 → 40 → 39 → 38 → 37 | 41 → 37 → 34 → 34 → 34 |
| Riportando in vista l'elemento sotto il cursore, e dicendolo a VoiceOver | 41, tutte e quattro | 41, tutte e quattro |

**Con VoiceOver, dopo una ricerca nel libro** (iOS 27; 67 risultati, la finestra chiusa con «Annulla», 35 elementi percorsi): non dicono «risultato N di
67» sette paragrafi di fila sull'iPhone, da undici passi dopo la partenza, e almeno cinque elementi sull'iPad, da ventotto passi dopo. Uguale nella
build 76. Rifacendo la cella quando compare anche con VoiceOver, nessuno: il difetto resta, la cura è provata e non è nell'app.

**Con VoiceOver, due libri collegati** (prova d'unità sullo split vero, con gli avvisi di VoiceOver simulati; iPad con iOS 26.5, codice di `084e13d`; un
titolo ogni dieci elementi). Il primo libro si legge dall'elemento 5 al 23, e il secondo lo segue. Quando il cursore passa al secondo, il primo si
sposta da sé: al 40 con «Segui livello», al 20 con «Segui pagina»; e tornandoci il suo punto si salva lì. Aggiornando il conto degli spostamenti
quando una metà segue, resta al 23 in tutti e due i modi: il difetto resta, la cura è provata e non è nell'app.

**Il letto contro l'estratto** (il passo nuovo della rete delle generazioni, `b3b8be9`; letture della linea di base `mds2`, 52 volumi). Con iOS 27 l'app
legge 224.284 elementi e 50.856.618 lettere, con iOS 26.5 224.329 e 50.863.622. In cinquanta volumi tutto il documento si legge, una volta sola, e niente è
inventato. Negli altri due quattro note non si leggono mai: l'app legge invece un altro elemento. Il conto, fatto per differenza, segna 11
lettere in meno e 17 in più in v04 (pagine 921 e 1794), 104 in meno in v08 (pagina 146). Con la cura provata, che non è nell'app, zero in tutti e 52. A
parte stanno le testatine, gli indici e le glosse a margine, che l'app non legge per scelta: 1,7 milioni di lettere.

**La guida** (`2d9e7c1`, `afe830c`). La persona a caso di iPhone e iPad (27.000 guide, semi da 1 a 3.000 per nove casi): diario identico byte per byte a
prima delle due cure, 807.266 frasi, nessuna regola rotta; il giudice ha una regola in più, «errore spiegato più di due volte». Persona a caso del Mac,
8.000 guide: le frasi chieste e saltate passano da 1.113 a 0. Una persona che sbaglia di continuo, 20.000 guide: i passi con tre o quattro spiegazioni
passano da 28 a 0. Restano 82 guide su 27.000 in cui un errore non riceve la spiegazione dovuta (com'era prima).

**Il contrasto** (la revisione di tutto l'arco dell'overhaul; 2.880 combinazioni di tema, atmosfera, luminosità, colore e contrasto di sistema, 780.000
rapporti): fra il tratto fatto e il fondo della barra d'avanzamento, con Aumenta contrasto, da 1,03-1,84 a 5,39-10,71; la parola cercata dentro un
elemento attenuato, da 4,46 a sopra la soglia di 4,5. Le decorazioni: 1.404 disegni a misure estreme e a caso, nessun pixel nelle 70.800 zone calme.

**La prova di Comando + e Comando −** (iPad, iOS 27): 60 corse su 60 (719,8 s in tutto); prima ne cadeva qualcuna (una su 36 il 20 dicembre, una su 20
rifacendole apposta).

## 23. I sei difetti della manutenzione (23 dicembre 2026, build 78 dell'iPad e 14 del Mac)

Prima = `e254e70` (il codice delle build 77 e 13); dopo = `0656ce3` e, per l'accensione di VoiceOver, `7742275`. Grezzi nel laboratorio, giro
«manutenzione» del 23 dicembre.

**Con VoiceOver vero** (simulatori con iOS 27, VoiceOver acceso e mosso da XCTest, sul codice di `0656ce3`):

| Prova | Prima | Dopo |
|---|---|---|
| Lo schermo girato, su iPad e iPhone | il cursore perde il paragrafo | resta sul suo |
| «Risultato N di M» dopo una ricerca, su iPad e iPhone | alcuni elementi non lo dicono | lo dicono tutti |
| Due libri affiancati, su iPad | ripartono dall'inizio, e quello si salva | ognuno al suo punto, anche riaprendo |

**Due libri affiancati, coi suoi avvisi simulati** (prove d'unità sullo split vero): lasciati agli elementi 30 e 45, mentre lo split compare erano a 0
e 0, ora a 30 e 45. VoiceOver acceso con una metà in Dottrina inline scorsa fino al 50 e l'altra che corre ancora al 60: il cursore parte da 50 e 60,
anche se il testo è già tornato all'inizio prima dell'avviso.

**Le note che non si leggevano mai** (cura 78): sui 52 volumi e sui tre documenti delle cure mirate, a quattro livelli di spezzettamento e sulle due
generazioni, le letture cambiano solo in v04 e v08. Contare anche le cifre, oltre alle lettere, non cambia nessuna lettura: 16 confronti su 16 senza
file diversi.

## 24. Le note e le cifre dei codici, e i residui della posizione di lettura (23 dicembre 2026, build 79 dell'iPad e 15 del Mac)

Prima = `df5733f` (il codice delle build 78 e 14); dopo = la cura 79 (`b7144ac`, `2400cab`, `75836d7`) e le cure della posizione (`2fc55f8`). I
ritocchi delle ultime due revisioni (`24f53d1`, `50a93b9`) non cambiano nessuna lettura del banco. Grezzi nel laboratorio, giro «correzioni, residui e
pulizia» del 23 dicembre.

**Le note dei due codici** (contate per posto di lettura; stesse note e stessi testi prima e dopo, tranne una nota di v04 che prima stava dentro
un'altra):

| | v04, prima | v04, dopo | v05, prima | v05, dopo |
|---|---|---|---|---|
| Note lette sotto un altro articolo | 315 | 0 | 356 | 0 |
| Prime righe lette staccate dal loro seguito | 568 | 0 | 593 | 0 |
| Note portate al loro richiamo | 1.146 | 26 | 1.198 | 63 |

Quelle portate al richiamo calano perché prima erano quasi tutte pezzi di nota, agganciati a un numero qualunque della pagina. Le altre si leggono dove
sono stampate, subito dopo il loro articolo. Prima dell'ultimo ritocco (`75836d7`) in v05 erano 66: tre seguivano il numerino di un comma.

**Le cifre** (controllo «letto contro estratto», che dal 23 dicembre conta anche quelle), sui 52 volumi e sulle due generazioni:

| | Prima | Dopo |
|---|---|---|
| Volumi a posto | 48 su 52 | 52 su 52 |
| Cifre del testo perse | 42 (v04 15, v05 24, v26 3) | 0 |
| Cifre lette due volte | 2 (v06) | 0 |

Le letture cambiano solo in v04, v05, v06, v08 e v26; identici gli altri 47 e i tre documenti delle cure mirate.

**Le scansioni del Mac** (banco e estratti, lettore di Apple e GLM, due qualità; contro le letture delle build 7 e 8): 230 su 234 identiche al byte. Le
quattro diverse sono due estratti di v04 e v05 col lettore di Apple: una coda di nota che si leggeva due volte (64 lettere e cifre alla qualità alta, 39
alla bassa) si legge una volta sola, e tornano le tre cifre di un numero d'articolo.

**Con VoiceOver vero** (simulatori con iOS 27, VoiceOver acceso e mosso da XCTest):

| Prova | Prima | Dopo |
|---|---|---|
| Schermate da tastiera e poi lo schermo girato, iPad e iPhone | il cursore, a pagina 21, si ritrova a pagina 8 | resta a pagina 21 |
| «Segui livello» fino all'ultimo titolo, iPad | il secondo libro si ferma al penultimo | arriva all'ultimo |
| Due libri di lunghezza diversa, tornando da un'altra app: «Segui pagina» e «Parallele», iPad | restano al loro punto | restano al loro punto |

L'ultima riga dice che col VoiceOver del simulatore quel difetto non si riproduce: la cura è provata dalle prove d'unità, coi suoi avvisi simulati.

**Le cure ai libri già in libreria sul Mac** (importati col codice della build 14, con 20 segnalibri e 20 sottolineature per libro, poi il codice nuovo):

| Libro | Tempo della rilettura | Segnalibri e sottolineature al loro posto |
|---|---|---|
| v08 | 2,3 s | 20 su 20 e 20 su 20 |
| v26 | 11,5 s | 20 su 20 e 20 su 20 |
| v04 (2.697 pagine) | 64,5 s | 20 su 20 e 19 su 20 |

La sottolineatura non ritrovata in v04 (verificata il 24 dicembre 2026, `5ce40a0`) non dipende dalla cura: il suo testo è identico nella lettura nuova.
Cominciava da una virgoletta staccata, e una sottolineatura che comincia o finisce con una parola di soli segni non riceve l'ancora per contenuto
(`ContentAnchorIndex.quoteAnchor`, dal 7 ottobre 2026): a ogni rilettura si perde di vista. Nei 52 volumi comincia così l'1,5 per cento degli elementi
e finisce così il 2,6. *[Fino al 24 dicembre qui c'era scritto che il suo testo era cambiato: era una deduzione, sbagliata.]*

v07, che la cura non cambia, non riceve l'offerta. Togliendo e reimportando v04 si perdono segnalibri, sottolineature e punto di lettura; restano i tag.

## 25. Il banco di banca e finanza (laboratorio, 26-27 dicembre 2026, codice delle build 79 dell'iPad e 15 del Mac)

Trentuno documenti nuovi, v53-v83 (v65 è v14, di controllo), 3.267 pagine; codice `09c5c73`, identico a `275d784` nelle app. La verità sono 177 pagine
lette a occhio e sigillate prima di aprire qualunque uscita (impronta `788eae33…`), più sessanta di controllo lette dopo da chi non aveva visto le uscite
(impronta `ab4a0713…`); il metro è l'`m14`, descritto in `BANCO_FINANZA.md` § 2. Non è omogeneo con nessuna sezione qui sopra. Grezzi nel laboratorio, giro
«banco banking & finance».

**La riga di partenza dell'app**, da confrontare con le build che verranno (`strumenti/rimisura.sh`). iPad e Mac danno gli stessi valori, tranne una figura
(sull'iPad 73,7); senza modelli cambiano solo le due colonne degli annunci, che vanno a zero.

| versione | commit | pagine | pagine buone | con titoli e note giusti | regola severa | testo principale | titoli giusti | note riconosciute | tabelle annunciate | figure annunciate |
|---|---|---|---|---|---|---|---|---|---|---|
| iPad build 79, Mac build 15 | `275d784` | le 177 | 78,5 | 39,2 | 50 | 97,3 | 53,8 | 66,1 | 61,7 | 76,3 |
| iPad build 79, Mac build 15 | `275d784` | le 60 di controllo | 75,9 | 25,9 | 50 | 98,8 | 47,2 | 74,7 | 69,2 | – |

| versione | titoli dei segnalibri | titoli degli indici stampati | note a dieci o più pagine dal richiamo | righe di prosa lette, su tutte le pagine | documenti inglesi dichiarati italiani (iPad) |
|---|---|---|---|---|---|
| iPad build 79, Mac build 15 | 638 su 705 | 106 su 189 | 250 su 1.500 | 99,58 su 100 | 4 su 18 |

**Gli altri strumenti**, stesse pagine e stesso metro (valori su cento; l'ultima colonna è sulle 60 pagine di controllo):

| strumento | versione | pagine buone | con titoli e note giusti | testo principale | titoli giusti | note riconosciute | tabelle riconosciute | pagine buone, controllo |
|---|---|---|---|---|---|---|---|---|
| Surya (MLX) | 0.24.1 | 93 | 86,7 | 99,9 | 93,3 | 81,4 | 97,9 | – |
| MinerU | 4.5.4 | 91,1 | 78,5 | 99,1 | 73,1 | 83,1 | 97,9 | 89,7 |
| marker, bilanciato | 2.2.1 | 90,5 | 76,6 | 99,9 | 73,1 | 81,4 | 97,9 | 91,4 |
| docling, lettore pdfium | 2.159.2 | 89,2 | 79,7 | 99,9 | 87,5 | 82,2 | 95,7 | 94,8 |
| Granite Docling 2B | v2 | 88,6 | 77,2 | 99,2 | 89,4 | 76,3 | 97,9 | – |
| marker, veloce | 2.2.1 | 87,3 | 72,8 | 99,9 | 71,2 | 78,8 | 100 | 87,9 |
| PyMuPDF4LLM | 2.3 | 86,7 | 70,3 | 99,8 | 74 | 66,1 | 93,6 | 91,4 |
| docling, lettore di fabbrica | 2.159.2 | 83,5 | 72,8 | 96,6 | 83,7 | 75,4 | 95,7 | 84,5 |
| GROBID | 0.9.1 | 67,7 | 43,7 | 97 | 30,8 | 28,8 | 25,5 | 69 |

**L'app che legge le stesse pagine come immagini** (via delle scansioni del Mac): col lettore di Apple 55,7 pagine buone sui documenti interi e 41,1 sulle
pagine isolate; con GLM-OCR 50 sulle pagine isolate. Su undici documenti interi (45 pagine col testo principale) GLM-OCR dà 55,6 e il lettore di Apple 53,3;
GLM-OCR da solo, senza la catena, 82,2.

**I 52 volumi**, letture della build 79: note lette come testo su 102 pagine di 206 in v23, 16 in v38 e una in v51; 673 note su 13.210 legate al richiamo si
sentono dieci o più pagine dopo (al massimo 29), quasi sempre in sezioni lunghe davvero, per la scelta del 18 ottobre; 13 tabelle vere non annunciate in v04 e
v05; 99,87 righe di prosa lette su 100 (485.440 righe), e fra quelle che mancano sono testo vero solo le 52 dei commenti a margine di v21.

**Tempi e memoria**, i 31 documenti interi (3.267 pagine), Mac M5 Pro da 24 GB, 26 dicembre dopo le 23, Mac quieto: l'app senza modelli 41 s e 0,4 GB, con
Heron 97 s e 0,9 GB; GROBID 92 s e 7,7 GB; PyMuPDF4LLM 233 s e 1,0 GB. La sera, col Mac poco occupato da altro: marker veloce 387 s e 4,8 GB, docling 741 s e
15,7 GB (col lettore pdfium 675 s e 5,0 GB), MinerU 1.716 s e 9,8 GB, marker bilanciato 4.826 s e 15,0 GB. iPad simulato (il modello gira sul processore): 46 s
senza modelli e 493 s con Heron, 104 e 400 MB di picco.

## 26. I primi due giri del banco di finanza (28 dicembre 2026, build 80 dell'iPad e 16 del Mac)

Prima = `275d784` (build 79 e 15); dopo = `2da152e4` (nel laboratorio si chiama
`9853138f`, prima del riallineamento a main: la cartella `app` è identica). Stesse 177 pagine, stesso metro `m14` e stesso riferimento sigillato della sezione 25: i numeri si possono confrontare riga per riga.
Grezzi nel laboratorio, giro «cinque giri in coda».

| versione | commit | pagine | pagine buone | con titoli e note giusti | regola severa | testo principale | titoli giusti | note riconosciute | tabelle annunciate | figure annunciate |
|---|---|---|---|---|---|---|---|---|---|---|
| iPad build 80, Mac build 16 | `2da152e4` | le 177 | 80,4 | 48,7 | 66,5 | 97,3 | 61,5 | 83,1 | 87,2 | 81,6 |

| versione | titoli dei segnalibri | titoli degli indici stampati | note a dieci o più pagine dal richiamo | documenti inglesi dichiarati italiani (iPad) |
|---|---|---|---|---|
| iPad build 80, Mac build 16 | 651 su 705 | 167 su 189 | 151 su 2.253 | 0 su 18 |

**I 52 volumi** (contro la build 79, quattro livelli di spezzettamento, due generazioni): cambiano tredici volumi, sempre gli stessi, e nessuna lettera né cifra si perde. Otto per le tabelle e le figure (v04 v05 v28
v29 v34 v35 v38 v39), sei per note e titoli (v23 v25 v30 v31 v38 v51; v38 sta in entrambi). Risorse annunciate 124 (erano 111), 49 col testo dentro.

**Le scansioni del Mac** (banco ed estratti, lettore di Apple e GLM, due qualità; contro la build 15): 234 letture, 57 diverse. In 26 cambia solo un campo interno dell'annuncio; nelle altre 31 una sessantina di titoli
veri che si leggevano come testo diventano titoli, nessuno sparisce, sette cambiano livello. Nessuna lettera persa, nessuna nota in più.

## 27. Bibliografia, celle e disegno della pagina (28 dicembre 2026, build 81 dell'iPad e 17 del Mac)

Prima = `2da152e4` (build 80 e 16); dopo = `3b5863d4` (nel laboratorio si chiama `f7fc2e3b`, prima del riallineamento a main: la cartella `app` è identica).
Stesse pagine, stesso metro e stesso riferimento delle sezioni 25 e 26.

| versione | commit | pagine | pagine buone | con titoli e note giusti | regola severa | testo principale | titoli giusti | note riconosciute | tabelle annunciate | figure annunciate |
|---|---|---|---|---|---|---|---|---|---|---|
| iPad build 81, Mac build 17 | `3b5863d4` | le 177 | 84,8 | 51,9 | 70,9 | 99,5 | 68,3 | 89 | 87,2 | 81,6 |
| iPad build 81, Mac build 17 | `3b5863d4` | le 60 di controllo | 84,5 | 39,7 | 70,7 | 99,9 | 65,3 | 85,3 | 76,9 | – |

| versione | titoli dei segnalibri | titoli degli indici stampati | note a dieci o più pagine dal richiamo | voci di bibliografia lette una a una |
|---|---|---|---|---|
| iPad build 81, Mac build 17 | 678 su 705 | 171 su 189 | 151 su 2.266 | 96,7 su 100 (erano 2) |

Ricampionando i 31 documenti, il guadagno delle pagine buone rispetto alla build 79 sta fra 1,2 e 12,3 punti sulle 177, con una fiducia del 95 per cento; sulle 60 di controllo, fra 0 e 19.

**I 52 volumi** (contro la build 80, quattro livelli, due generazioni): cambiano otto volumi, nessuna lettera persa: v01 v12 v26 v34 v37 v51 v52 per la bibliografia (1.822 voci), v05 per il titolo della copertina.

**Il testo barrato** (v56, contato a carattere con PyMuPDF): 25.791 lettere barrate su 25.793 hanno l'avviso, e nessuna delle 290.589 valide. Aperture e chiusure 368 e 368.

**Le celle delle tabelle**: griglia in 671 tabelle su 724; cento confrontate a occhio con la pagina: sbagliate senza avviso 4, giuste con un avviso di troppo 4 su 64. Mediana 0,17-0,26 secondi a tabella (Mac M5 Pro).

**Le scansioni del Mac** (234 letture, contro la build 16): cambiano tre letture, tutte per la bibliografia di v01, da nove blocchi di note a 24 voci.

## 28. Il testo che si saltava, note e titoli spezzati (29 dicembre 2026, build 82 dell'iPad e 18 del Mac)

Prima = `3b5863d4` (build 81 e 17); dopo = `58a00efb` (la lettura dei PDF col testo della build, `98aeac0f`, è la stessa: 86 documenti riletti, nessuno cambia). Stesse pagine, stesso metro e stesso
riferimento delle sezioni 25-27. Grezzi nel laboratorio `giro_arretrati_20261228_8f247bd`.

| versione | commit | pagine | pagine buone | con titoli e note giusti | regola severa | testo principale | titoli giusti | note riconosciute | tabelle annunciate | figure annunciate |
|---|---|---|---|---|---|---|---|---|---|---|
| iPad build 82, Mac build 18 | `58a00efb` | le 177 | 85,4 | 52,5 | 72,8 | 99,8 | 70,2 | 89 | 87,2 | 81,6 |

| versione | titoli dei segnalibri | titoli degli indici stampati | note a dieci o più pagine dal richiamo |
|---|---|---|---|
| iPad build 82, Mac build 18 | 680 su 705 | 172 su 189 | 91 su 2.274 |

**Le pagine di contenuto che non si leggevano affatto**: 0 nei 52 volumi (339 pagine saltate, guardate tutte contro il PDF: sono dell'editore o indici); nei 31 documenti di
finanza 10, di cui 7 di sicuro e 3 fra contenuto e presentazione; dopo, 0 di sicuro e una dubbia.

**I 52 volumi** (contro la build 81, quattro livelli, due generazioni): cambiano ventidue volumi, gli stessi sulle due generazioni e a ogni livello, tranne v32 che al più alto
resta com'era; nessuna lettera persa. Quattro per le righe che ricorrono (v04 v05 v24 v30), gli altri per note, titoli e numeri di capoverso.

**Il testo aggiunto** (v56): 555 tratti, coi due avvisi ciascuno; titoli finti in meno, 274. Il barrato resta com'era.

**Le scansioni del Mac** (234 letture, contro la build 17): 230 identiche, 4 diverse, nessuna lettera persa. Una pagina d'apertura col suo sommario, prima saltata intera, si legge (3.085 lettere, v11); due
pagine d'indice di v30, a pagina sola, ora si leggono; in un codice un titolo su due righe è uno solo.

## 29. I segni, e le annotazioni attorno (1 gennaio 2027, build 83 dell'iPad e 19 del Mac)

Prima = `b4aae515` (il codice delle build 82 e 18); dopo = `aaf2be38`. Grezzi nel laboratorio `giro_voce_note_20270101_b4aae51`.

**I segni nei libri** (52 volumi e 31 documenti di finanza, 255.221 elementi): 178 segni diversi fuori dall'uso comune. Alfabeti matematici 531 volte (v55, v58, v68), lettere
greche 272, operatori e frecce 1.404 (864 sono il segno meno), legature 618, codici di uso privato 2.822 (1.408 sono una freccia di v38), segni senza nome nel file 12.
«%» registrato come un altro carattere: nessuno (conti uguali a PyMuPDF pagina per pagina).

**Le voci** (macOS 27, in silenzio): Samantha, Daniel, Karen ed Eddy in inglese, Alice e Flo in italiano. Le italiane non dicono le greche; nessuna dice gli alfabeti
matematici, «√ ≤ ≥ ≈ →» e i codici; le legature si spezzano.

**Il meno**: degli 864 segni, 75 restano trattini: stanno al posto di una lineetta, o il senso non è certo.

**La cura 83** (quattro livelli, due generazioni per i 52 volumi): v24 v25 v36 v38 v52 e v67 v70 v73 v74 v76 v78 v83. Stessi titoli, livelli e ruoli; 332 lettere in più in v38, zero perse.
Due documenti hanno codici di un carattere che non si riconosce (v54, v81) e restano com'erano.

**Le annotazioni**: `ANCORE_ANNOTAZIONI.md` § 2-ter.

## 30. Lo studio del motore di lettura (laboratorio, 2 gennaio 2027, codice delle build 83 dell'iPad e 19 del Mac)

Prima = `6513ff9d` (nelle app è `aaf2be38`); dopo = il prototipo, ramo locale del laboratorio, versione 32, commit `860382d5`, col modello PP-DocLayoutV4 (pesi `129c3f7aa406`): **non è nelle app**. Il controllo è misurato una volta sola, sulla versione 29 (`55b71f91`), e fra la 29 e la 32 nessuna delle sue pagine cambia. Metro `m14`. Le pagine di finanza sono quelle delle sezioni 25-28; quelle dei volumi sono
nuove, 104 in tutto, due per volume, sigillate prima delle misure (impronta `b020d2f0…`). Racconto e limiti in `STUDIO_MOTORE.md`; grezzi nel laboratorio `giro_motore_piattaforme_20270102_6513ff9`.

| versione | pagine | buone, base | mite | severa | titoli giusti | note riconosciute |
|---|---|---|---|---|---|---|
| iPad build 83, Mac build 19 | finanza, 158 di lavoro | 85,4 | 80,4 | 72,8 | 71 su 98 | 105 su 118 |
| prototipo | le stesse | 94,3 | 89,9 | 80,4 | 87 su 98 | 105 su 118 |
| iPad build 83, Mac build 19 | finanza, 58 di controllo | 84,5 | 81 | 70,7 | 49 su 72 | 64 su 75 |
| prototipo | le stesse | 94,8 | 93,1 | 79,3 | 57 su 72 | 65 su 75 |
| iPad build 83, Mac build 19 | volumi, 52 di lavoro | 88,5 | 88,5 | 65,4 | 19 su 24 | 61 su 70 |
| prototipo | le stesse | 90,4 | 90,4 | 67,3 | 22 su 24 | 61 su 70 |
| iPad build 83, Mac build 19 | volumi, 52 di controllo | 84,6 | 80,8 | 67,3 | 31 su 40 | 48 su 57 |
| prototipo | le stesse | 86,5 | 82,7 | 71,2 | 32 su 40 | 50 su 57 |

La base di finanza della build 83 è quella della 82, pagina per pagina (sezione 28).

| documenti interi | titoli | note a dieci o più pagine dal richiamo | note legate | a capo a metà frase, rotti e ricuciti | lettere in meno senza spiegazione |
|---|---|---|---|---|---|
| volumi, build 83 → prototipo | 5.638 → 7.075 | 721 → 725 | 12.523 → 12.708 | 12 e 81 | 0 |
| finanza, build 83 → prototipo | 3.167 → 3.244 | 91 → 31 | 2.274 → 2.304 | 8 e 96 | 0 |

**Un manuale di mille pagine**, pesando i 49 volumi che non sono codici (98 pagine, due delle quali corrette a occhio perché il metro le boccia a torto): difetti seri 18 oggi e 17 col prototipo, fra 0 e 44; senza nessun difetto 596 oggi, 676 col prototipo, differenza +80 fra 0 e +211. Senza la
correzione a occhio: 57 e 57, 557 e 637.

**Le stesse regole con altri modelli**, sulle 158 pagine di lavoro della finanza, col testimone su quelle pagine soltanto (base / mite / severa; oggi 135 / 127 / 115): V4 e V3 147 / 140 / 124, V2 145 / 138 / 122, Heron 140 / 133 / 118 con due pagine rovinate; un modello perfetto 148 / 141 / 124. Con la
pagina disegnata come farebbe l'app e il modello convertito: 148 / 141 / 125.

**Alla cieca**, pagine cambiate prese a caso: volumi, 60, migliore il prototipo 49, oggi 0, pari 6, sbagliate tutte e due 5; finanza, 30: 24, 3, 3, 0.

**Tempi** (M5 Pro da 24 GB, macOS 27.0.1, Mac fermo e in carica, 2 gennaio 14:09-14:13; millesimi a pagina, mediana di cento): PP-DocLayoutV4 in Core ML a precisione mista 40 sul motore neurale e 18 sulla scheda grafica, 174 e 427 MB al picco; Heron 126 e 26, 49 e 439 MB.
Un volume di 919 pagine: l'importazione di oggi 21 s; la sola catena 8,5 s, e 9,1 con le regole del prototipo.
