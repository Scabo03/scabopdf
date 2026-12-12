# Conteggio delle note spezzate fra pagine che l'iPad lascia aperte

Misura del 2026-10-16 (giro «uniformità della lettura e misura», Parte 2), sulla lettura dell'iPad della **build 55**
(note lunghe frazionate). Solo misura: nessuna modifica al codice. **La cura e la rimisura dopo la cura (giro «cura delle
note», build 56) sono al § 8.** Documento privo di testo dei volumi: volumi, pagine,
categorie e conteggi. Il materiale con il testo (prospetti, immagini, giudizi riga per riga) resta nel laboratorio
`~/Developer/scabopdf-gen-lab/frazionamento/conteggio/`, fuori dal repo.

Etichette di prova: **campo** = misurato in questo giro; **fonte** = letto nel codice o nei documenti; **dedotto** =
ragionato dai numeri; **non verificato** = detto senza prova.

## 1. Che cosa si è contato

**Criterio (fonte: voce A.1 di `ULTRAFOCUS_INBOX.md` e banco del gate, `ULTRAFOCUS_GATE_BENCH.md`).** Una pagina B il cui
apparato di note COMINCIA senza il marcatore di una nota (numero a inizio riga o simbolo `*`/`†`/`‡` seguito da testo: le
stesse regole di `splitFootnotes`/`noteOpening` dell'app) è una continuazione candidata della nota che chiude l'apparato
della pagina con note che la precede (A = B−1, o più indietro se le pagine in mezzo non hanno note). Per ogni candidata:

- **ricucita dall'aggancio delle note** — la ricucitura per identità prima del piazzamento
  (`stitchCrossPageFootnotes` con `allowCrossPage`), oggi accesa solo su v13;
- **ricucita nel flusso** — `mergeNoteContinuations` della granularità, quando testa e coda sono vicine nel flusso;
- **aperta** — la coda è letta come nota a sé (o come altro ruolo), con il PERCHÉ: il predicato dell'app
  (`noteTailContinuesHead`) la respinge (la coda sembra una nota nuova; la testa sembra chiusa), oppure la accetterebbe ma
  testa e coda non sono vicine nel flusso (la testa è stata piazzata al suo richiamo o a fine sezione), oppure è un codice
  (ricucitura esclusa per costruzione).

**Limiti del criterio (fonte; rilievo della revisione indipendente).** Il rilevatore vede solo le continuazioni che
l'app legge come nota a sé SENZA marcatore. Non vede: una continuazione che comincia con una, due o tre cifre seguite da
uno spazio (per la regola dell'app è una nota nuova, con quel numero); una continuazione che l'app ha classificato come
corpo. La stima che segue vale quindi dentro il criterio A.1 e non conta le note spezzate che gli sfuggono.

**Su che cosa (campo).** La lettura della build 55 prodotta dalla catena dell'iPad (`ProcessingChain.run` con le opzioni
dell'iPad) sulle catture del simulatore, iOS 27 e iOS 26.5, 52 volumi; è byte per byte la lettura che l'app vera prepara
nel simulatore (52/52 per generazione). Strumento: `conteggio_spezzate.py` del laboratorio (uscite senza testo).

## 2. I numeri

| | iOS 27 | iOS 26.5 |
|---|---:|---:|
| pagine il cui apparato di note comincia senza marcatore | 3.345 | 3.349 |
| — già ricucite dall'aggancio delle note (tutte in v13: la prima nota di B non esiste più come nota a sé) | 136 | 136 |
| — **candidate** (la prima nota di B è letta come nota a sé senza marcatore) | 3.209 | 3.213 |
| di cui ricucite nel flusso | 211 | 211 |
| di cui senza una nota prima (non giudicabili) | 37 | 37 |
| di cui **aperte** | **2.961** | **2.965** |
| — la coda sembra una nota nuova (predicato) | 1.284 | 1.288 |
| — la testa sembra chiusa (predicato) | 583 | 583 |
| — il predicato le accetta ma sono lontane nel flusso | 560 | 560 |
| — codici (ricucitura esclusa) | 534 | 534 |

Le due generazioni differiscono solo in due volumi (v12 20 contro 22, v26 129 contro 131): è la differenza
dell'estrattore già misurata dalla doppia rete. Nei codici le aperte sono 1.095 (Codice penale 679, Codice civile 416), di
cui 534 escluse per costruzione e 561 respinte dal predicato.

## 3. Il giudizio contro la pagina stampata

**Campione dichiarato (campo).** Le aperte sono più di 100, quindi un campione per volume: tutti i casi nei volumi con al
più 8 aperte; negli altri 6 casi stratificati (successione dei numeri su B secondo la voce A.1, motivo, salto di una pagina
o di più: un caso per strato dal più numeroso, poi riempimento, casi equispaziati per pagina); più sempre gli 11 casi
storici della voce A.1. Totale **202 casi in 37 volumi** (iOS 27).

**Come (campo).** Prospetto PyMuPDF di ogni caso, indipendente dall'estrattore dell'app: le righe della pagina A dove
finisce la testa e quelle della pagina B dove comincia la coda, con quota, ascissa, corpo e grassetto; per i 22 casi in cui
testa o coda non si ritrovavano nel prospetto, l'immagine delle due pagine. Nessun caso lasciato in dubbio.

**Esito (campo): 71 veri, 131 falsi.**

- **Veri, per forma:** frase che continua 33; parola o cognome spezzati col trattino 20; coda che comincia in maiuscolo
  (frase nuova della stessa nota, elenco bibliografico che prosegue) 8; testa che finisce con un'abbreviazione, una cifra
  o una data 6; coppia sbagliata o incerta ma con la continuazione vera presente sulla pagina B 4.
- **Falsi, per che cosa è davvero la «coda»:** glosse e rinvii a margine 22; bibliografie di paragrafo, di capitolo e
  finali 20; citazioni a corpo minore e righe di corpo col loro richiamo 16; metadati delle massime DeJure 16; indici e
  testatine 15; note nuove il cui numero non è riconosciuto 12; tabelle e prospetti 8; colophon, firme, segnature tipografiche
  ed elenchi del front-matter 7; riquadri di approfondimento 6; commenti di revisione di Word stampati a margine 4;
  didascalie di figura 2; un capoverso di una nota della pagina B nei codici, un titolo, un frammento dello strato OCR.
- **Gli 11 casi storici della voce A.1:** 9 veri e 2 falsi, gli stessi del censimento storico (v36
  46-47, 162-163, 480-481, 514-515, 770-771, 825-826, 899-900 e v34 43-44, 265-266 veri; v34 33-34 e 168-169
  falsi). Tutti e 11 restano aperti nella lettura dell'iPad.

**Per strato (campo, campione; dedotto il tasso).**

| strato (fuori dai codici) | aperte | giudicati | veri |
|---|---:|---:|---:|
| il predicato le accetta, lontane nel flusso, pagine contigue | 533 | 36 | 35 |
| — di cui con la successione dei numeri confermata su B | 418 | 18 | 18 |
| il predicato le respinge, pagine contigue, successione confermata su B | 309 | 36 | 16 |
| il predicato le respinge, pagine contigue, nessuna nota numerata su B | 429 | 48 | 14 |
| il predicato le respinge, pagine contigue, successione non confermata | 89 | 14 | 4 |
| salto di più di una pagina (qualunque motivo) | 506 | 56 | 0 |

L'unico falso fra i 36 casi dello strato «il predicato le accetta, pagine contigue» è un riquadro di approfondimento (non
una nota) che continua davvero sulla pagina seguente.

## 4. Stima dei casi aperti veri

Stima per volume (campo il giudizio, dedotta la stima): volumi con tutti i casi giudicati → conteggio esatto; altrimenti,
per ogni strato giudicato, veri/giudicati × numerosità dello strato, e per gli strati non giudicati il tasso del volume
(variante prudente: il tasso dello stesso strato sul corpus). Intervallo: Wilson 95 % sul tasso del volume.

**Totale stimato: circa 930 note spezzate aperte vere** (928; 906 con il tasso di strato del corpus), **circa 710 fuori
dai codici**. I codici sono la parte più incerta: Codice penale circa 158 (intervallo 20–383), Codice civile circa 61
(13–234), su soli 6 casi giudicati ciascuno.

| volume | aperte | giudicati | veri | stima | intervallo 95 % |
|---|---:|---:|---:|---:|---|
| v05 (codici) | 679 | 6 | 1 | 158 | 20–383 |
| v20 | 153 | 6 | 6 | 153 | 93–153 |
| v19 | 166 | 6 | 5 | 129 | 72–161 |
| v52 | 78 | 6 | 4 | 68 | 23–70 |
| v36 | 65 | 13 | 13 | 65 | 50–65 |
| v04 (codici) | 416 | 6 | 1 | 61 | 13–234 |
| v14 | 47 | 6 | 6 | 47 | 29–47 |
| v06 | 74 | 6 | 3 | 46 | 14–60 |
| DPC v42 | 43 | 6 | 5 | 36 | 19–42 |
| v26 | 129 | 6 | 1 | 32 | 4–73 |
| Rivista DPC v29 | 32 | 6 | 3 | 26 | 6–26 |
| v13 | 38 | 6 | 4 | 25 | 11–34 |
| DPC v41 | 27 | 6 | 5 | 25 | 12–26 |
| v39 | 36 | 6 | 2 | 17 | 3–25 |
| DPC v43 | 18 | 6 | 4 | 14 | 5–16 |
| v51 | 32 | 6 | 2 | 11 | 3–22 |
| v34 | 45 | 10 | 3 | 7 | 5–27 |
| v33 | 14 | 6 | 1 | 4 | 0–8 |
| v37 | 49 | 6 | 1 | 3 | 1–28 |
| v11 | 23 | 6 | 1 | 2 | 1–13 |

**Zero veri giudicati** (stima 0) in: DeJure MM, DeJure DT (Cartabia, Concause), DeJure ST+MM, v12,
v16, v17 e v18, v38,
v25, v21, v23, v40, Rivista
DPC v28, v30, e i due fascicoli di rivista. In questi volumi le «code» aperte sono materiale che nota non è (glosse,
bibliografie, tabelle, riquadri, metadati, indici).

## 5. Confronto con la ricucitura del Mac (giro Mac del 2026-10-16)

**Le coppie che la ricucitura del Mac voleva unire (campo, `confronto_ricucitura_mac.py` sui referti dell'officina della
prima versione).** 602 coppie: **429 sono APERTE sull'iPad** (il predicato le accetta, ma testa e coda sono lontane nel
flusso), 135 sono ricucite dall'aggancio delle note (tutte in v13), 17 ricucite nel flusso, 21 non sono candidate.

**Che cosa cambia (dedotto).** Il referto del giro Mac aveva spento la ricucitura del Mac per due cause: (1) le righe della
coda riconosciute per contenimento del testo spostavano righe sbagliate (parole fabbricate, cifre perse); (2) «le coppie
scelte con il predicato dell'app sono proprio le note che l'iPad già ricuce». La causa (2) vale solo per v13 e per
17 coppie: per 429 coppie su 602 non vale. Sono lo strato «il predicato le accetta, pagine contigue», vero in 35 casi
giudicati su 36. La causa (1) resta: è un difetto del modo di spostare le righe, non della scelta delle coppie.

## 6. Risposte

**Quanti casi aperti veri, e dove (dedotto dal giudizio di campo).** Circa 930, di cui circa 710 fuori dai codici, in 20
volumi: soprattutto v19 e v20 (circa 280), v52 (68), v36 (65: veri tutti i 13 giudicati), v14
(47), v06 (46), i tre volumi DPC (circa 75), v26 (32), Rivista DPC v29 (26), v13 (25),
v39 (17); nei codici la stima è larga (circa 220; somma degli intervalli dei due volumi 33–617). Il resto delle aperte (circa 2.030) non sono
note spezzate.

**Vale un giro dedicato per riaccendere la ricucitura sul Mac? (dedotto)** Non come priorità. I casi veri sono in gran parte
coppie che il predicato dell'app già accetta: il loro problema è il PUNTO in cui l'iPad ricuce (dopo il piazzamento, quando
testa e coda sono lontane), non un giudizio che solo il Mac sa dare. Riaccendere il Mac lascerebbe senza rimedio chi non ha
il Mac, e la causa (1) della rete rossa chiederebbe comunque di rifare il riconoscimento delle righe.

**Un percorso sicuro sull'iPad per una parte? (dedotto)** Sì, per la parte più grande. La ricucitura per identità prima
del piazzamento esiste già ed è accesa solo su v13 (`stitchCrossPageFootnotes` con `allowCrossPage`); fuori
da v13 gira solo sulla stessa pagina e dentro lo stesso nodo. Estenderla alle coppie di pagine CONTIGUE che il
predicato dell'app accetta, con la guardia di successione e senza i codici, coprirebbe lo strato da 533 casi (35 veri su 36
giudicati; intervallo 95 % sul tasso 86–99,5 %) — e la sua parte con la successione confermata su B, 418 casi, è 18 su 18
(82–100 %). È circa tre quarti dei casi veri fuori dai codici. Le cautele: la ricucitura attraverserebbe il confine fra nodi
(la restrizione `withinNodeOnly` nacque da una rete rossa sulle bibliografie a due colonne dell'EdD), quindi va limitata
all'ultima nota della pagina A con la prima della pagina B; e va misurata con le reti del corpus intero e con un giudizio
contro la pagina di ogni ricucitura nuova (lo strumento del conteggio la prepara già). Il resto dei veri (code che il
predicato respinge: elenchi bibliografici che proseguono in maiuscolo, teste che finiscono con un'abbreviazione o una
cifra) ha tassi di vero fra il 20 e il 45 %: non è un percorso sicuro senza un predicato nuovo.

## 7. Fenomeni incontrati durante il giudizio (fuori dalla misura)

- **Ordine delle righe nella prima nota di una pagina (campo, 3 casi nel campione).** In tre code vere (v14,
  v20, DPC v41) il testo letto comincia con un frammento di una riga più in basso, o
  con una glossa a margine posta più in basso, già nel documento grezzo dell'iPad: le lettere ci sono tutte, l'ordine no.
  Non è nato in questo giro (lettere e cifre identiche prima e dopo); non è misurato sul corpus.
- **Materiale collassato in nota.** Glosse, bibliografie, tabelle, riquadri, didascalie, metadati, commenti di revisione: la
  gran parte delle «code» false: materia della classificazione per famiglia, non del frazionamento né della ricucitura.
- **Codici.** La testa letta può essere troncata dall'ordine delle due colonne sulla stessa pagina (un caso): fenomeno noto
  dell'apparato a due colonne (voce codici dell'INBOX), non una nota spezzata fra pagine.

## 8. Dopo la cura (giro «cura delle note», 2026-10-16 sera, build 56)

**La cura (fonte, commit `479d859` e `6fc5ad1`).** La strada indicata al § 6: la ricucitura per identità prima del
piazzamento, estesa fuori da v13 alle coppie di pagine contigue (`stitchAdjacentPageFootnotes` in
`NoteBinding.swift`), solo l'ultima nota della pagina A con la prima della pagina A + 1, esclusi i codici. Guardie: il
predicato dell'app; la successione dei numeri (primo gradino: confermata su B; secondo gradino: anche assente o non
confermata, ma mai con la nota seguente che salta un numero, né col richiamo della nota seguente nel corpo senza la sua
nota); la coda e la testa sotto il corpo e i titoli della loro pagina (contro glosse, citazioni in corpo minore, riquadri,
tabelle); lo stesso corpo tipografico; mai una testa senza numero proprio.

**Ricuciture (campo): 534**, lo stesso insieme su iOS 27 e iOS 26.5, in 16 volumi: v19 117,
v20 111, v52 58, v36 42, v06 39, v26 31, v14 31, Rivista DPC
v29 22, DPC v42 21, DPC v41 19, v39 17, DPC v43 11, v51 9, v37 3, EdD v11 2,
v34 1. **Tutte giudicate contro la pagina stampata: 534 vere, 0 false** (zero fusioni fra note diverse, zero fusioni con
il corpo). Le guardie hanno fermato 5 coppie false che il predicato e la successione accettavano (righe di citazione in
corpo minore, una glossa marginale) e 3 coppie vere, per prudenza (due note che riempiono una pagina senza corpo, un corpo
tipografico diverso). Dello strato «418 con successione confermata» ne sono ricuciti 414 (i 4 restanti sono fra i falsi
fermati); delle 108 coppie dello strato «533» senza successione confermata e con la testa numerata, tutte vere al giudizio,
ne sono ricucite 105 (le 3 restanti fermate per prudenza), più un passo di catena.

**Rimisura (campo, lo stesso strumento del § 2 sulla lettura nuova).** Aperte **2.961 → 2.442** su iOS 27 (2.965 → 2.446 su
iOS 26.5); candidate 2.675; ricucite dall'aggancio 670, nel flusso 196. Per volume, aperte prima → dopo: v19
166 → 56, v20 153 → 44, v26 129 → 98, v52 78 → 22, v06 74 → 35, v36 65 → 24, v37
49 → 46, v14 47 → 17, v34 45 → 44, DPC v42 43 → 22, v39 36 → 20, Rivista DPC v29 32 → 10,
v51 32 → 23, DPC v41 27 → 8, EdD v11 23 → 21, DPC v43 18 → 8; gli altri volumi invariati.

**Quante ne restano vere (dedotto, con i giudizi del campione del § 3 che restano aperti: 167 casi, 36 veri).** Circa 401
(376 col tasso di strato del corpus): circa 219 nei codici (esclusi per decisione) e circa **182 negli altri volumi, contro
circa 710 prima**. Le principali: v20 ~44, v13 ~25, v36 ~24, v19 ~18,
v14 ~17, DPC v42 ~15, v52 ~10. Quasi tutte sono coppie che il predicato dell'app respinge (la coda
comincia con una maiuscola, la testa finisce con un punto: la stessa forma di una nota nuova senza numero), anche dove la
successione su B conferma (v19: 49 casi aperti con la successione confermata; v20: 37); poi le
teste senza numero proprio (96 coppie), le pagine non contigue e la variante MULTIPAGE (INBOX A.1), non toccate.

**Una scoperta (campo): fusioni sbagliate nel flusso già nella build 55.** La ricucitura nel flusso
(`mergeNoteContinuations`) unisce un pezzo di nota al pezzo di nota che lo precede nel flusso, chiunque sia: quando la testa
vera è stata spostata al suo richiamo, la coda orfana finisce accanto a un'altra nota e vi viene incollata. Misura: 33
fusioni sbagliate nella lettura della build 55 (iOS 27), 18 dopo la cura (le code vanno ora alla testa giusta prima del
piazzamento): 12 nei codici e 6 negli altri volumi, preesistenti e invariate (dichiarate; il conteggio del § 2 le contava
fra le «ricucite nel flusso»).

## 9. Dopo la pulizia (giro «pulizia e rifinitura finale del capitolo note», 2026-10-17, build 57)

**Le decisioni (fonte, `LAYER2_PRODUCT_DECISIONS.md` § 12.12, decisioni del 2026-10-17).** (2) Le note spezzate fra pagine
contigue che il predicato dell'app respinge si ricuciono con la successione CONFERMATA sulla pagina seguente al posto del
predicato, tenendo le guardie geometriche; (3) le fusioni sbagliate nel flusso e le teste-frammento si curano.

**La ricucitura (campo, commit `25f76ff`).** Con la successione confermata (la prima nota numerata dopo la coda porta il
numero della testa più uno) il predicato non serve; restano coda e testa sotto il corpo, lo stesso corpo tipografico (ora
misurato sui soli span con lettere o cifre), mai una testa senza numero; una pagina fatta di sole note si ricuce se vale il
predicato. Due guardie per le categorie false trovate giudicando: la conferma deve venire da una nota che si apre come una
nota (non da un numero seguito da una minuscola: il marcatore staccato e spostato dall'estrazione, v06 p. 1170) e la
coda non è aperta da una glossa a margine né fatta della sola glossa (v19 e v20, 25 coppie: la glossa
stampata nel margine entra nel nodo delle note; 13 sono note davvero spezzate, 10 con la glossa in testa alla coda e 3 con un
nodo di sola glossa prima della coda vera, e 12 sono note complete seguite da un nodo di sola glossa, dove la guardia evita
una fusione nota-glossa; giudicate dalla revisione indipendente). **Ricuciture 534 → 659**, stesso insieme su iOS 27 e 26.5; nessuna delle
534 cambiata; **le 125 nuove giudicate tutte vere contro la pagina**, e per tutte le 659 gli estremi della giunzione
ritrovati sulle pagine stampate. Nuove per volume: v19 38, v20 24, DPC v42 16, v14
11, v52 10, v36 6, DPC v41 4, DPC v43 4, v26 3, v37 2, v39 2, Rivista DPC
v29 2, v06 1, EdD v11 1, v51 1.

**Fusioni sbagliate nel flusso (campo, commit `09d6799`).** La ricucitura nel flusso unisce ora un pezzo di nota all'ultimo
pezzo assorbito solo se lo segue SUBITO nell'origine (il documento come l'ha costruito la legatura delle note). Separate
tutte le fusioni fuori dall'ordine d'origine: 36 in Lettura Continua e 6 in Dottrina Inline (il conteggio di 18 del § 8 ne
vedeva una parte; il rilevatore nuovo registra ogni fusione con il suo meccanismo); intatte le 151 + 101 giuste. Di queste
42, 41 univano testi diversi; una (un riquadro del manuale v38, pp. 158→159, in entrambi i flussi)
aveva il contenuto giusto ma la de-sillabazione fabbricava una parola alla giunzione: separata per la parola, il riquadro
resta aperto. In tutto le separazioni tolgono 7 parole fuori lessico (5 nel civile con 6 occorrenze, 1 nel penale, 1 nel
manuale v38). Le note separate restano aperte e sono dichiarate (nei codici: frammenti dell'apparato interfoliato fra le
colonne). **Teste-frammento (campo, commit `0e4376b`):** 15 ricuciture la cui «testa» era un frammento staccato a un numero
spurio a inizio riga; 12 ricomposte con la loro nota (successione oltre la pagina e geometria delle righe), 3 dichiarate (DPC
v41 p. 26: margine non misurabile; v06 pp. 569 e 1316: nessuna nota seguente che provi la successione). Altre 4
teste-frammento sono nate con le ricuciture nuove (v06 pp. 521→522, v19 pp. 255→256, DPC v42
pp. 120→121, v36 pp. 205→206) e la stessa cura le ricompone: **16 nella lettura finale**, su entrambe le generazioni,
giudicate tutte sulla pagina dalla revisione indipendente.

**Rimisura (campo, lo strumento del § 2 sulle letture finali).** Aperte iOS 27: 2.442 (build 56) → 2.448 dopo le fusioni
separate (+6: civile +2, v30 +2, v26 +1, v38 +1) → **2.324**; iOS 26.5: 2.446 → 2.452 → **2.328**. Per
volume (iOS 27, build 56 → build 57): v19 56 → 18, v20 44 → 20, v14 17 → 6,
DPC v42 22 → 6, v52 22 → 13, v36 24 → 18, DPC v41 8 → 4, DPC v43 8 → 4, v26 98 → 96, v37
46 → 44, v39 20 → 18, Rivista DPC v29 10 → 8, v06 35 → 34, EdD v11 21 → 20, v51 23 → 22.

**Quante ne restano vere (dedotto).** Delle circa 182 vere aperte fuori dai codici dopo la build 56, 125 sono ricucite e 12
(le coppie dei volumi v19 e v20 con una nota completa seguita da un nodo di sola glossa) non erano note spezzate: ne restano circa
45. Le più pesanti: le 13 coppie dei volumi v19 e v20 con la glossa a margine davvero spezzate (ricucirle porterebbe la glossa
dentro la nota: servirebbe togliere la glossa dalla coda o saltare il nodo-glossa); le teste senza numero proprio
(93 coppie, quasi tutte riquadri del manuale v38, poi v16 9, v30
3); le coppie respinte dal predicato con la successione ASSENTE sulla pagina seguente (fra cui i casi storici v36
46-47, 514-515, 770-771, 899-900 e v34 43-44, 265-266, rimasti aperti); le pagine non contigue e la variante MULTIPAGE
(fuori dal giro). Nei codici, circa 219 (esclusi per decisione).

## 10. Dopo la chiusura (giro «chiusura del capitolo note e pulizia del repo», 2026-10-18, build 58)

**La decisione (fonte, `LAYER2_PRODUCT_DECISIONS.md` § 12.12, decisione 2 del 2026-10-18).** Si curano le 13 note dei
volumi v19 e v20 spezzate fra pagine vicino a una glossa a margine; la glossa resta nel flusso come prima; le 12 note complete
restano separate; ogni caso giudicato contro la pagina stampata.

**Le 25 coppie (campo).** La glossa stampata nel margine sinistro, accanto alle note, entra nel nodo delle note della
pagina B in due forme. **Glossa in testa alla coda, poi il seguito** (10 coppie, tutte note spezzate): vol. 3 pp. 80→81,
270→271, 286→287, 291→292, 325→326, 361→362, 408→409; vol. 4 pp. 216→217, 328→329, 399→400. **Glossa come prima nota a
sé** (15 coppie; in 4 un nodo fatto della sola glossa, vol. 3 p. 303 e vol. 4 pp. 104, 120, 237, in 11 la prima nota di
un nodo che prosegue con le note seguenti: i documenti della build 57 dicono «nodo di sola glossa» per tutte e 15): dopo
la glossa viene il seguito vero, senza numero, in 3 coppie (vol. 3 pp. 302→303; vol. 4 pp. 103→104, 236→237: note
spezzate) e la nota N+1 in 12 coppie (le note complete del § 9). Ciò che distingue le 13 dalle 12 non è un tratto del
testo ma la successione delle righe dopo la glossa; il segnale dell'app (righe dell'estrazione, regola di
`splitFootnotes`) e la pagina stampata (prima riga dell'apparato nella colonna, PyMuPDF) danno la stessa partizione su
tutte le 25 coppie.

**La cura (campo, commit `fa71598`, nel codice condiviso: iPad e Mac identici).** Dove la guardia della glossa fermava
la coppia, `marginGlossSeparation` separa le righe della glossa (fuori dalla colonna del corpo, alla stessa ascissa fra
loro) dal resto della prima nota della pagina B. Con la glossa in testa, il seguito si ricuce alla testa solo con la
successione CONFERMATA da una nota che si apre come una nota e se la prima riga del seguito sta sotto il corpo, dentro
la colonna, con lo stesso corpo tipografico della testa, e non apre né porta il numero della nota seguente; la prima
nota della pagina B resta con la sola glossa, allo stesso posto. Con la glossa come nota a sé, la glossa resta dov'è e
si vaglia con le guardie di sempre la nota che la segue: un seguito senza numero si ricuce, una nota N+1 non è nemmeno
candidata. Nel dubbio la coppia resta aperta, col suo motivo.

**Il giudizio (campo).** Tutte e 25 le coppie confrontate con la pagina stampata su entrambe le generazioni (testa nuova
= testa di prima più il seguito; estremi della giunzione ritrovati sulle due pagine; la glossa con le lettere della
glossa stampata e con gli stessi vicini nel flusso, in Lettura Continua e in Dottrina Inline; il seguito non compare più
altrove; per le 12 complete, testa, glossa e nota seguente invariate): **25/25**, più il giudizio a vista delle 25
pagine. Ricuciture fra pagine contigue **659 → 672** (vol. 3 155 → 163, vol. 4 135 → 140), stesso insieme su iOS 27 e
26.5; nessun altro volume cambia. Lettere e cifre identiche in ogni flusso; cambiano solo i trattini, due in meno per
flusso nel vol. 3 e tre nel vol. 4 (4 parole spezzate fra le due pagine ricomposte alla giunzione e 1 parola del corpo
ricomposta fra le pp. 303 e 304 del vol. 3, ora che la coda non sta più fra le due metà del paragrafo: verificate sulla
pagina); nessuna parola nuova nel testo (nei richiami alla memoria 3 parole che prima non vi comparivano, tutte presenti
nel volume).

**Rimisura (campo, lo strumento del § 2 sulle letture finali).** Aperte 2.324 (iOS 27) e 2.328 (iOS 26.5), come nella build
57: lo strumento guarda la prima riga dell'apparato della pagina B, e nelle 25 coppie quella riga è la glossa, che resta
nel flusso per decisione. Le 13 ricuciture si vedono nelle righe dell'elenco: 13 cambiano per generazione, in tutte la
lunghezza della testa (che ora contiene il seguito); in 10 anche la lunghezza della coda (ridotta alla glossa), in 4 i
pezzi della coda, in 5 il richiamo alla memoria della testa (diventata media, ora letta a fine paragrafo); in 2 cambia
la sola testa.

**Quante ne restano vere (dedotto).** Fuori dai codici circa 32 (le circa 45 della build 57 meno le 13 ricucite): le teste
senza numero proprio (93 coppie, quasi tutte riquadri del manuale v38), le coppie con la successione
ASSENTE sulla pagina seguente (fra cui i casi storici v36 e v34), le pagine non contigue e la variante MULTIPAGE.
Nei codici circa 219, in attesa di una cura vera dell'ordine delle colonne (decisione 3 del 2026-10-18). Con questo giro il
capitolo delle note è chiuso: le voci che restano aperte lo sono per scelta (CARRYOVER, STATO del 2026-10-18).

## Appendice — I 202 casi giudicati (volume, pagine, strato, verdetto, tipo)

Strato = successione dei numeri su B · motivo per cui l'iPad non ricuce · salto. Il «tipo» dice che cos'è davvero la coda
(falsi) o in che forma la nota continua (veri). L'elenco completo delle 2.961 aperte, privo di testo, è nel laboratorio
(`conteggio/ios27/conteggio.casi.tsv`).

| volume | pagine | strato | verdetto | tipo |
|---|---|---|---|---|
| v01 | 2→17 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | piè di pagina + bibliografia |
| v01 | 17→18 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografia |
| v02 | 2→3 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | piè di pagina + testatina |
| v33 | 46→47 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione |
| v33 | 123→129 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | segnatura tipografica |
| v33 | 144→145 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | segnatura tipografica |
| v33 | 164→169 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | indice |
| v33 | 174→175 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografia finale |
| v33 | 176→179 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografia finale e indice |
| v04 | 813→814 | nessuna nota numerata su B · codici (ricucita esclusa) · salto 1 | falso | riga di una nota nuova (codici) |
| v04 | 861→862 | successione non confermata su B · codici (ricucita esclusa) · salto 1 | falso | riga di una nota nuova (codici) |
| v04 | 904→906 | nessuna nota numerata su B · codici (ricucita esclusa) · salto >1 | falso | riga di una nota nuova (codici) |
| v04 | 1179→1180 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | riga di una nota nuova (codici) |
| v04 | 1279→1286 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | riga di una nota nuova (codici) |
| v04 | 1471→1472 | successione non confermata su B · la testa sembra chiusa · salto 1 | vero | continuazione, coppia sbagliata (codici a due colonne) |
| v05 | 766→767 | nessuna nota numerata su B · codici (ricucita esclusa) · salto 1 | falso | riga di una nota nuova (codici) |
| v05 | 1005→1006 | successione non confermata su B · la testa sembra chiusa · salto 1 | falso | riga di una nota nuova (codici) |
| v05 | 1086→1087 | successione non confermata su B · codici (ricucita esclusa) · salto 1 | vero | continuazione, coppia incerta (codici a due colonne) |
| v05 | 1350→1352 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | codici: capoverso di una nota della pagina B |
| v05 | 1426→1427 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | riga di una nota nuova (codici) |
| v05 | 2557→2558 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | indice analitico |
| v06 | 101→108 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | testatina letta come nota |
| v06 | 122→123 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | testatina letta come nota |
| v06 | 220→222 | successione confermata su B · la testa sembra chiusa · salto >1 | falso | richiamo del corpo letto come nota |
| v06 | 941→942 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | vero | continuazione (testa che finisce con una cifra) |
| v06 | 943→944 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v06 | 1156→1157 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v41 | 26→27 | successione non confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| DPC v41 | 66→67 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v41 | 81→82 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v41 | 86→87 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| DPC v41 | 87→88 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione |
| DPC v41 | 121→122 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| DPC v42 | 86→87 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| DPC v42 | 100→101 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v42 | 135→136 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v42 | 150→151 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| DPC v42 | 184→185 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| DPC v42 | 192→193 | successione non confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v43 | 8→9 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | elenco delle opere citate |
| DPC v43 | 48→49 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v43 | 113→114 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| DPC v43 | 117→118 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (nuova frase della stessa nota) |
| DPC v43 | 135→136 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| DPC v43 | 140→141 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v07 | 1→42 | successione non confermata su B · la coda sembra una nota nuova · salto >1 | falso | metadati e nota editoriale (DeJure) |
| v08 | 1→22 | successione non confermata su B · la coda sembra una nota nuova · salto >1 | falso | metadati e nota editoriale (DeJure) |
| v08 | 22→38 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati dell'articolo seguente (DeJure) |
| v08 | 71→82 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati dell'articolo seguente (DeJure) |
| v08 | 95→98 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati dell'articolo seguente (DeJure) |
| v08 | 121→138 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati dell'articolo seguente (DeJure) |
| v08 | 138→146 | successione non confermata su B · la coda sembra una nota nuova · salto >1 | falso | metadati e intestazione (DeJure) |
| v08 | 146→164 | successione non confermata su B · la coda sembra una nota nuova · salto >1 | falso | metadati e nota editoriale (DeJure) |
| v08 | 164→172 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati dell'articolo seguente (DeJure) |
| v09 | 5→6 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | metadati «Fonte» delle massime (DeJure) |
| v09 | 19→22 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati «Fonte» delle massime (DeJure) |
| v09 | 22→23 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | metadati «Fonte» delle massime (DeJure) |
| v09 | 34→36 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati «Fonte» delle massime (DeJure) |
| v09 | 41→42 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | metadati «Fonte» delle massime (DeJure) |
| v09 | 51→53 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | metadati «Fonte» delle massime (DeJure) |
| v10 | 1→2 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | etichette e metadati (DeJure) |
| v34 | 33→34 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | falso | didascalia di figura (caso storico) |
| v34 | 43→44 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | vero | continuazione (caso storico; coppia sbagliata) |
| v34 | 49→51 | successione confermata su B · la testa sembra chiusa · salto >1 | falso | citazione in corpo minore letta come nota |
| v34 | 168→169 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | falso | tabella |
| v34 | 172→173 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | citazione in corpo minore letta come nota |
| v34 | 230→231 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| v34 | 253→254 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | nota nuova |
| v34 | 254→255 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | didascalia di figura |
| v34 | 265→266 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 · caso storico A.1 | vero | continuazione (caso storico) |
| v34 | 278→279 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografia finale |
| v36 | 46→47 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | vero | continuazione (caso storico) |
| v36 | 110→111 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| v36 | 128→129 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v36 | 162→163 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 · caso storico A.1 | vero | continuazione (caso storico) |
| v36 | 225→226 | successione confermata su B · la testa sembra chiusa · salto 1 | vero | continuazione |
| v36 | 344→345 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (coda maiuscola) |
| v36 | 370→371 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v36 | 480→481 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 · caso storico A.1 | vero | continuazione (caso storico) |
| v36 | 514→515 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | vero | continuazione (caso storico, coda maiuscola) |
| v36 | 770→771 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | vero | continuazione (caso storico, coda maiuscola) |
| v36 | 825→826 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 · caso storico A.1 | vero | continuazione (caso storico) |
| v36 | 883→884 | successione non confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v36 | 899→900 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 · caso storico A.1 | vero | continuazione (caso storico, coda maiuscola) |
| v11 | 15→16 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| v11 | 19→20 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | nota nuova col numero guastato dall'OCR |
| v11 | 22→23 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v11 | 32→33 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | nota nuova col numero guastato dall'OCR |
| v11 | 34→35 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | titolo di sezione |
| v11 | 46→47 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | frammento della scansione |
| v12 | 9→13 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | firma e testatina |
| v12 | 20→21 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | testatina della bibliografia |
| v12 | 22→23 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | testatina della bibliografia |
| v12 | 208→264 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografia di capitolo che continua |
| v12 | 264→312 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | bibliografia di capitolo che continua |
| v12 | 423→424 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | indice analitico |
| v13 | 35→36 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (coda maiuscola) |
| v13 | 161→162 | successione confermata su B · la testa sembra chiusa · salto 1 | vero | continuazione (testa che finisce con un'abbreviazione) |
| v13 | 193→194 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| v13 | 255→256 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| v13 | 309→310 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (testa che finisce con un'abbreviazione) |
| v13 | 312→313 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| v14 | 52→53 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (nuovo capoverso della stessa nota) |
| v14 | 62→63 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione |
| v14 | 63→64 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione |
| v14 | 90→91 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v14 | 111→112 | successione confermata su B · la testa sembra chiusa · salto 1 | vero | continuazione |
| v14 | 115→116 | successione non confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v37 | 27→29 | successione confermata su B · la coda sembra una nota nuova · salto >1 | falso | testatina |
| v37 | 38→39 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | testatina |
| v37 | 44→45 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | testatina |
| v37 | 45→46 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v37 | 116→117 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | testatine e titolo di sezione |
| v37 | 129→131 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografia e epigrafe |
| v16 | 51→52 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografia di paragrafo che continua |
| v16 | 106→109 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografie di due paragrafi |
| v16 | 327→329 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografie di due paragrafi |
| v16 | 394→395 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografie di due paragrafi |
| v16 | 439→440 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | indice analitico |
| v16 | 441→442 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | indice analitico |
| v51 | 18→20 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | testatine dell'indice |
| v51 | 118→119 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v51 | 152→153 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (testa che finisce con una data) |
| v51 | 195→196 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografia di capitolo |
| v51 | 219→220 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | glossa marginale letta come nota |
| v51 | 287→288 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | glossa marginale letta come nota |
| v17 | 15→16 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | firme delle prefazioni |
| v17 | 43→73 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | glosse marginali lette come note |
| v17 | 118→128 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | glosse marginali lette come note |
| v17 | 204→225 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | glosse marginali lette come note |
| v17 | 235→236 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | glosse marginali lette come note |
| v17 | 255→276 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | glosse marginali lette come note |
| v18 | 15→16 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | firme delle prefazioni |
| v18 | 40→54 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | glossa marginale e bibliografia di capitolo |
| v18 | 94→95 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | glosse marginali lette come note |
| v18 | 95→124 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | glosse marginali lette come note |
| v18 | 175→187 | successione non confermata su B · la coda sembra una nota nuova · salto >1 | falso | glosse marginali lette come note |
| v18 | 195→208 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | glosse marginali lette come note |
| v19 | 181→182 | successione confermata su B · la testa sembra chiusa · salto 1 | vero | continuazione (testa che finisce con un'abbreviazione) |
| v19 | 249→250 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v19 | 325→326 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | glossa marginale in grassetto |
| v19 | 345→346 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione |
| v19 | 360→361 | successione non confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v19 | 383→384 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v20 | 212→213 | successione confermata su B · la testa sembra chiusa · salto 1 | vero | continuazione (testa che finisce con una cifra) |
| v20 | 217→218 | successione non confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v20 | 244→245 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| v20 | 267→268 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v20 | 270→271 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (cognome spezzato col trattino) |
| v20 | 392→393 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (parola spezzata) |
| v21 | 10→59 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | commenti di revisione a margine |
| v21 | 59→70 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto >1 | falso | commenti di revisione a margine |
| v21 | 70→89 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | commenti di revisione a margine |
| v21 | 89→93 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | commenti di revisione a margine |
| v38 | 155→156 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | falso | riquadro di approfondimento |
| v38 | 199→201 | successione non confermata su B · la coda sembra una nota nuova · salto >1 | falso | riquadro di approfondimento |
| v38 | 242→243 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | riquadro di approfondimento |
| v38 | 336→337 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | riquadro di approfondimento |
| v38 | 371→374 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | riquadro di approfondimento |
| v38 | 409→410 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | riquadro di approfondimento |
| v23 | 30→32 | successione non confermata su B · la testa sembra chiusa · salto >1 | falso | citazione in corpo minore letta come nota |
| v23 | 151→161 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | bibliografia di capitolo |
| v25 | 62→65 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | tabella di corrispondenza |
| v25 | 120→121 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | tabella di corrispondenza |
| v25 | 147→150 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | tabella di corrispondenza |
| v25 | 240→241 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | tabella di corrispondenza |
| v25 | 310→311 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | tabella di corrispondenza |
| v25 | 319→323 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | tabella di corrispondenza |
| v26 | 54→55 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | nota nuova col numero in apice |
| v26 | 216→217 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v26 | 293→294 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | glosse marginali lette come note |
| v26 | 324→325 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | glosse marginali lette come note |
| v26 | 330→332 | successione confermata su B · la testa sembra chiusa · salto >1 | falso | glosse marginali lette come note |
| v26 | 449→450 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | glosse marginali lette come note |
| v39 | 90→91 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | citazione in corpo minore letta come nota |
| v39 | 92→93 | successione confermata su B · la coda sembra una nota nuova · salto 1 | falso | citazione in corpo minore letta come nota |
| v39 | 173→174 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v39 | 250→251 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione (parola spezzata) |
| v39 | 329→331 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | bibliografia finale |
| v39 | 342→349 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografia finale |
| v40 | 33→34 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | titoletto e citazione |
| v40 | 134→135 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | citazione in corpo minore letta come nota |
| v40 | 162→164 | successione confermata su B · la testa sembra chiusa · salto >1 | falso | citazione in corpo minore letta come nota |
| Rivista DPC v28 | 2→5 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto >1 | falso | colophon e piè di pagina |
| Rivista DPC v29 | 2→5 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto >1 | falso | colophon e piè di pagina |
| Rivista DPC v29 | 85→86 | successione confermata su B · la testa sembra chiusa · salto 1 | falso | riga di corpo letta come nota |
| Rivista DPC v29 | 118→119 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | tabella |
| Rivista DPC v29 | 134→135 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| Rivista DPC v29 | 208→209 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (coppia sbagliata) |
| Rivista DPC v29 | 227→228 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione |
| v52 | 157→158 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v52 | 199→200 | successione confermata su B · testa e coda lontane nel flusso · salto 1 | vero | continuazione |
| v52 | 325→326 | successione confermata su B · la coda sembra una nota nuova · salto 1 | vero | continuazione (nuova frase della stessa nota) |
| v52 | 343→344 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | vero | continuazione |
| v52 | 353→354 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | bibliografia finale |
| v52 | 362→370 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | bibliografia finale |
| v30 | 538→539 | nessuna nota numerata su B · la testa sembra chiusa · salto 1 | falso | glosse marginali lette come note |
| v30 | 590→592 | nessuna nota numerata su B · la coda sembra una nota nuova · salto >1 | falso | glosse marginali lette come note |
| v30 | 702→712 | nessuna nota numerata su B · testa e coda lontane nel flusso · salto >1 | falso | glosse marginali lette come note |
| v30 | 1023→1024 | nessuna nota numerata su B · la coda sembra una nota nuova · salto 1 | falso | glosse marginali lette come note |
| v30 | 1042→1044 | nessuna nota numerata su B · la testa sembra chiusa · salto >1 | falso | glosse marginali lette come note |
| v30 | 1533→1534 | successione non confermata su B · la coda sembra una nota nuova · salto 1 | falso | indice analitico |
