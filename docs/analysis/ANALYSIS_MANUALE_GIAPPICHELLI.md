# Analisi Tecnica — v19 (volume III della serie v17-v20)

> **Nota (2026-10-18, giro «chiusura del capitolo note»).** Le righe citate dai volumi analizzati sono state sostituite
> da descrizioni prive di testo (posizione, numero di parole, tipo, forma) o da esempi inventati della stessa forma,
> dichiarati; numeri, misure, pagine e conclusioni sono invariati. Restano i testi di legge, i riferimenti ufficiali e
> le formule editoriali riconosciute dal codice.
> **Decisione 42 (12, 20 e 22 dicembre 2026).** I volumi del banco sono indicati con le sigle v01-v52, senza nomi d'autore, titoli,
> ISBN né nomi dei file d'origine; dell'identificazione restano editore, rivista, edizione, anno e pagine. Gli altri documenti usati
> (le voci EdD e i campioni DeJure fuori dal banco) hanno il nome della loro fixture o una descrizione, senza nomi d'autore né titoli;
> della loro collocazione restano solo il tipo e l'anno (per esempio «la rivista del 2024», «il volume del 1977»).

> Editore: **Giappichelli** · 30ª edizione · 498 pp. (l'ISBN è tolto: identifica il volume come il titolo, decisione 42)
> Autori: [autori della serie v17-v20]
> Sottotitolo: [sottotitolo di v19]
> Profilo: **`manuale_giappichelli`** (nuovo, distinto dai quattro profili manuali della prima ondata)
> Generato: Adobe InDesign 20.2 (Windows) · creationDate marzo 2025 · modDate marzo 2026
> Stato: PRIMO CAMPIONE del profilo

---

## 0. Risultato chiave

Manuale **fortissimamente sbilanciato sull'apparato note**: in 303 pagine su 473 di corpo (64%) le note occupano più caratteri del body. In casi estremi le note arrivano al 93% della pagina lasciando 4-5 righe di body. Sistema tipografico **monocomponente SimonciniGaramondStd** (la stessa famiglia dell'EdD moderna), con sole 19 firme uniche su 70 pagine campione — sistema editoriale classico italiano molto pulito, nessun bold, gerarchia espressa via maiuscoletto + italic + size.

Outline tagged a 4 livelli incluso (113 voci) — utile ma non esaustivo né perfettamente coerente: il parser deve combinare outline + rilevamento tipografico.

**Distribuzione regimi acustici A/B/C/D Layout 4** misurata su 744 note estratte:

| Regime | Soglia | Note | % |
|---|---|---|---|
| A | < 100 char | 101 | 13.6% |
| B | 100–500 char | 343 | 46.1% |
| C | 500–1500 char | 254 | **34.1%** |
| D | ≥ 1500 char | 46 | **6.2%** |

Mediana 388 char, media 557, max 3.402. È la **mediana più alta di tutti i campioni del progetto** (v26 note a piè aveva mediana 67 char), **regime D al 6.2%** ai livelli della voce EdD storica del 1966 e della voce EdD del 2022. Conferma definitiva del regime D del Layout 4.

---

## 1. Metadati del file

| Proprietà | Valore |
|---|---|
| Titolo dichiarato | [titolo di v19] |
| Pagine | 498 |
| Versione PDF | 1.3 (PDF/X-1:2001 prepress) |
| Tagged | NO |
| Crittografia | nessuna |
| Form | AcroForm (vuoto) |
| Page size dominante | 482.0 × 680.0 pt (489/498 pp.) |
| Page size copertina/occhietto | 481.9 × 680.3 pt (6 pp.) |
| Page size cover | 485.0 × 702.7 pt (2 pp.) |
| File size | 4.6 MB |
| Optimized | sì |
| Dimensione paragonabile a | EdD moderna (504×726) ma più stretta |

**Producer e creator atipici**:
- Creator: `Adobe InDesign 20.2 (Windows)` (InDesign 2025)
- Producer: `Adobe Photoshop for Windows -- Image Conversion Plug-in`

Il producer Photoshop è insolito per un volume di testo: probabilmente la copertina (raster) è stata composta in Photoshop e l'export finale dell'intero PDF è passato per quel plug-in (per via della conformità PDF/X-1 CMYK richiesta dalla pipeline tipografica). La pipeline editoriale resta InDesign; il producer non è marker storico-editoriale né diagnostico per la struttura interna.

**Outline (TOC) embedded**: 113 voci a 4 livelli.
- L1: 11 voci (Cover, Occhiello, Indice, Premesse, Capitoli, Parti, Indici finali)
- L2: 10 voci (Capitoli I-X)
- L3: 50 voci (Sezioni)
- L4: 42 voci (Paragrafi numerati)

L'outline è ricco ma **non esaustivo**: dei 74 marker tipografici di paragrafo size 11.5pt rilevati, solo 42 hanno corrispondente entry L4 nell'outline. Inoltre la gerarchia outline ha incoerenze (es. `1. [titolo di paragrafo troncato dopo 3 parole]…` è classificato L2 anziché L4). Da combinare con rilevamento tipografico.

---

## 2. Geometria della pagina (corpo manuale)

| Zona | x da | x a | larghezza |
|---|---|---|---|
| Margine sinistro | 0 | ~42 | — |
| **Glossa marginale** | ~42 | ~155 | ~110 |
| **Body / colonna principale** | ~60 | ~426 | ~366 |
| Margine destro | ~426 | 482 | — |

| Zona | y da | y a |
|---|---|---|
| Running header | ~55 | ~66 |
| Body (top) | ~84 | — |
| Body / note (bottom) | — | ~621 |
| Filetto separatore body→note | variabile per pagina | — |
| Footer area | ~667 | ~680 |

**Singola colonna giustificata** in tutto il corpo. Layout classico italiano da manuale accademico. Diverso dal doppia-colonna dei codici Giuffrè e dell'EdD.

---

## 3. Sistema tipografico completo

### 3.1 Famiglia primaria

Il corpo manuale usa **un unico carattere**: `SimonciniGaramondStd` (Type 1C, encoding Custom, embedded e subsetted). Inventario dei sub-font:

- `SimonciniGaramondStd` (roman)
- `SimonciniGaramondStd-Italic` (corsivo)
- `SimonciniGaramondStd-Bold` (presenza marginalissima — 1 char in 70 pagine campione)

**Nessun bold strutturale nel body**. Le emfasi e le gerarchie sono espresse via:
- size (13 / 11.5 / 11 / 9 / 7.5 / 7)
- maiuscoletto (small caps) per heading, autori, sigle
- italic per termini, citazioni, riferimenti dottrinali

Sistema tipografico **classico italiano**, profondamente diverso dal manuale v30 (Giuffrè, MScotchRoman+TimesNewRoman bold pesante) e dal manuale v27 (Times New Roman monocomponente). Più simile all'EdD moderna `enciclopedia_moderna` che condivide la stessa famiglia SimonciniGaramondStd.

### 3.2 Tabella sintetica delle firme tipografiche

Dati rilevati su pagine 30-100 (corpo manuale, 70 pp. campione):

| Font | Size pt | Flags | Ruolo | Spans (chars) |
|---|---|---|---|---|
| SimonciniGaramondStd | 13.0 | 4 | Heading capitolo (CAPITOLO N + titolo) | poche occorrenze |
| SimonciniGaramondStd | 11.5 | 4 | Heading paragrafo (numero `N.` roman) | 1.4K |
| SimonciniGaramondStd-Ita | 11.5 | 6 | Heading paragrafo (titolo italic) | 1.4K |
| **SimonciniGaramondStd** | **11.0** | **4** | **BODY (testo paragrafo)** | **98K** |
| SimonciniGaramondStd-Ita | 11.0 | 6 | BODY corsivo (termini, citazioni, riferimenti) | 16K |
| SimonciniGaramondStd | 10.5 | 4 | Running header (titolo capitolo) | poche |
| **SimonciniGaramondStd** | **9.0** | **4** | **NOTE / SOMMARIO (testo)** | **132K** |
| SimonciniGaramondStd-Ita | 9.0 | 6 | NOTE corsivo (termini, citazioni) | 14K |
| SimonciniGaramondStd | 8.5 | 4 | (raro, contesto note) | 34 |
| SimonciniGaramondStd | 7.5 | 4 | Running header (numeri pagina/paragrafo) | 2K |
| SimonciniGaramondStd | 7.0 | 4 | "SOMMARIO" maiuscoletto + apici nelle note | 3.2K |

**Firma diagnostica del corpo**: combinazione 11.0pt body + 9.0pt note in SimonciniGaramondStd, con assenza quasi totale di Bold. Chiave univoca del profilo `manuale_giappichelli`.

### 3.3 Font accessori (presenti ma marginali nel corpo)

- `Karla-Regular/Bold` (TrueType) e `TiemposHeadline-Semibold/Light` (Type 1C): **solo su pp. 3, 7, 8, 498** — paratesto di colophon e contropiatto, NON parte del corpo manuale.
- `AGaramondPro-BoldItalic` 8.5pt: **glosse marginali** nel margine sinistro (12 occorrenze nel corpo, vedi § 5).
- `AGaramondPro-SemiboldItalic` 11.5pt: anomalia tipografica isolata (p.170 dentro al body, presumibile fallback automatico InDesign per qualche glifo non disponibile).
- `TimesNewRoman` 10–12pt: pochi span sparsi (10 char in 70 pp.), uso ignoto, possibile fallback per simboli matematici o glifi ridotti — ARTIFACT.
- `Mangal` (devanagari!) 5–8pt: 60 char totali sparsi, falso positivo di mappatura caratteri InDesign — ARTIFACT.
- `Courier`/`CourierNew` 8.0/5.0pt: rari, uso ignoto — ARTIFACT.

Nessuno di questi font accessori è strutturale. La pipeline può ignorarli (= ARTIFACT) salvo l'AGaramondPro-BoldItalic 8.5 che è il marker delle glosse.

### 3.4 Encoding Custom: nessun problema di estrazione

Nonostante l'encoding Custom sui Type 1C SimonciniGaramondStd, l'estrazione testo via PyMuPDF è **perfettamente pulita**: zero glifi sostituiti, accenti italiani corretti, virgolette `«»` e apostrofi curly `'` decodificati correttamente. Verificato su 5 pagine campione (50, 100, 200, 300, 400): zero caratteri sospetti su ~20K caratteri totali.

---

## 4. Struttura gerarchica e numerazione

### 4.1 Quattro livelli

```
H1: PARTE Prima/Seconda/Terza/Quarta
H2: CAPITOLO I/II/.../X
H3: Sezione prima/seconda/...  +  [titolo di 5 parole, in maiuscolo] (titolo sez.)
H4: <num>. <Titolo paragrafo>
```

### 4.2 Frontespizio interno di apertura capitolo

Layout fisso:

```
[Block]    "CAPITOLO N"                          Garamond 13.0pt
[Block]    "TITOLO CAPITOLO MAIUSCOLETTO"        Garamond 13.0pt
[Block]    "Sezione N"                           Garamond 11.0pt italic (eventuale)
[Block]    "TITOLO SEZIONE MAIUSCOLETTO"         Garamond 11.5pt (eventuale)
[Block]    "SOMMARIO: <num>. <titolo>. – ..."    Garamond 9.0pt + 7.0pt iniziali
[spazio]
[Block]    "<num>. <Titolo paragrafo>"           Garamond 11.5pt roman + italic
[Block]    BODY                                  Garamond 11.0pt
```

**`CAPITOLO N` e titolo capitolo NON sono in maiuscoletto vero**: sono capitalized nel testo sorgente (`[titolo di capitolo di 5 parole, in maiuscolo]`). Lo small-cap visivo è ottenuto da CSS-like font feature, non da Unicode small-caps. Il testo estratto è in maiuscolo.

### 4.3 SOMMARIO: blocco "tematico-bibliografico" di apertura

Ogni nuovo capitolo (o sezione) si apre con un blocco SOMMARIO che è un riassunto in prosa dei paragrafi che lo compongono.

Pattern testuale:
```
SOMMARIO: <num>. <Titolo paragrafo 1>. – <num>. <Titolo paragrafo 2>. – ... .
```

**15 blocchi SOMMARIO censiti** in tutto il manuale (uno per capitolo / sezione / sotto-blocco). Lunghezze:

| Range | Conteggio |
|---|---|
| < 200 char (sommario di 1-2 paragrafi) | 4 |
| 200–500 char | 6 |
| 500–1000 char | 1 |
| > 1500 char | 4 (max 1.746) |

**Importante per la pipeline**: il SOMMARIO è in **size 9.0pt** — la stessa size delle note. Il classifier ingenuo "size 9 = nota" lo etichetterebbe erroneamente come nota. Necessario riconoscere il pattern di apertura `SOMMARIO:` (parola in maiuscoletto 7.0pt seguita da `:`) e classificarlo come categoria separata `CHAPTER_SUMMARY` (categoria già introdotta nel carryover dal manuale v27).

Tag interno proposto: `CHAPTER_SUMMARY` (riusa categoria esistente).

### 4.4 Heading paragrafo: numero + titolo italic

Layout:
```
"<num>. <Titolo paragrafo>."
   ^             ^
   roman 11.5    italic 11.5
```

Rilevamento robusto: blocco con max 2 righe contenente span size 11.5pt e che matcha il pattern `^(\d+)\. (.+)$`. Su tutto il corpo: **74 paragrafi rilevati**, contro 42 entry outline L4 (l'outline perde 32 paragrafi).

### 4.5 Numerazione note: reset per capitolo

Le note sono numerate `(1) (2) (3)…` con **reset all'inizio di ogni capitolo o macro-sezione**.

10 punti di reset rilevati nel corpo:

| Reset alla pagina | Note massime nel capitolo precedente |
|---|---|
| p.114 | 320 (record: lavoro/previdenziale, da p.23) |
| p.127 | 46 |
| p.145 | 61 |
| p.265 | 289 (stato persone/famiglie, da p.161) |
| p.277 | 25 |
| p.321 | 151 (procedimento ingiuntivo, da p.277) |
| p.355 | 28 |
| p.371 | 39 |
| p.469 | 330 (arbitrato, da p.371) |
| p.487 | 59 |

Quattro capitoli macro (lavoro, stato persone, ingiuntivo, arbitrato) hanno > 150 note ciascuno. Il record è 330 note nel capitolo arbitrato (pp.371-468).

Implicazione per il parser: la chiave univoca di una nota è `(capitolo, numero_nota)`, non solo `numero_nota`. Quando si segue un rimando `(N)` nel body, va risolto al capitolo corrente.

---

## 5. Glosse marginali (categoria nuova: `MARGINAL_GLOSS`)

Feature minore ma **distintiva** del profilo. **12 occorrenze** in tutto il manuale (densità ~1 ogni 40 pp.).

### 5.1 Caratteristiche tipografiche

| Proprietà | Valore |
|---|---|
| Font | `AGaramondPro-BoldItalic` |
| Size | 8.5pt |
| Bbox larghezza | ~80–115 pt (1/3 della colonna body) |
| Bbox x | ~38–43 (margine sinistro, FUORI dalla colonna body che inizia a x≈60) |
| Lunghezza testo | 5–115 char (etichetta breve) |

### 5.2 Posizione semantica

Le glosse sono **incassate nel margine sinistro accanto a punti specifici delle NOTE**, non del body. Visualmente la glossa "accompagna" una porzione di nota, suggerendone il tema.

Esempi reali rilevati:
- p.81 — "[glossa di 5 parole]"
- p.214 — "[glossa di 6 parole, chiusa da un punto]"
- p.282 — "[glossa di 14 parole, con un rinvio all'art. 14 D.Lgs. 150/2011]"
- p.300 — "[glossa di 8 parole]"
- p.303 — "[glossa di 2 parole]"
- p.326 — "[glossa di 10 parole, con un rinvio all'art. 55 L. 392/1978]"
- p.360 — "[glossa di 10 parole, con un rinvio al Reg. 1215/2012]"
- p.409 — "[glossa di 2 parole]"

### 5.3 Rilevamento

Trigger univoco: span con font che **contiene `AGaramondPro`**, indipendentemente dal weight (BoldItalic per le glosse vere; SemiboldItalic 11.5 è il falso positivo a p.170 dentro il body, va scartato).

Tag interno proposto: **`MARGINAL_GLOSS`** (nuovo, distinto da `MARGINAL_HEADING` del manuale v30 e del manuale v26 che sono in posizione diversa e con ruolo diverso).

### 5.4 Resa accessibile

Le glosse sono tematicamente legate alla nota a fianco. In Layout 1/2/3 vanno lette come heading di micro-sezione delle note. In Layout 4 (Dottrina Inline) **non vanno lette**: sarebbero rumore acustico nel flusso del body. Marcare `accessibilityElementsHidden = true` in Layout 4, o annunciare opzionalmente con prosodia distinta dopo la nota associata.

**Anomalia da gestire**: a p.170 PyMuPDF rileva due span `AGaramondPro-SemiboldItalic` 11.5pt **dentro** il body (non come glossa marginale). Trattasi di fallback automatico InDesign per due parole ("[locuzione di 3 parole, con la prima parola spezzata a fine riga da un trattino]"). Va distinto dalle glosse vere via geometria (bbox dentro la colonna body, non nel margine sinistro). Soglia robusta: **glossa vera = bbox.x < 50** (margine sinistro) **AND** font BoldItalic.

---

## 6. Apparato note: il cuore del problema

### 6.1 Caratteristiche generali

- **744 note totali estratte** sul corpo manuale (esclusi paratesti).
- Marker di apertura: `(N)` con `N` numero arabo, in flusso di testo size 9.0pt.
- Filetto orizzontale corto separa visivamente body da note (rilevabile come `drawing` o `path`, non come testo).
- Le note sono in **flusso continuo** sotto al body, separate dal filetto.
- Numerazione **reset per capitolo** (vedi § 4.5).

### 6.2 Distribuzione lunghezze (744 note)

| Statistica | Valore |
|---|---|
| Min | 26 char |
| Max | 3.402 char |
| Media | 557 char |
| **Mediana** | **388 char** |

| Regime acustico Layout 4 | Conteggio | % |
|---|---|---|
| A < 100 char | 101 | 13.6% |
| B 100–500 char | 343 | 46.1% |
| **C 500–1500 char** | **254** | **34.1%** |
| **D ≥ 1500 char** | **46** | **6.2%** |

Coda lunga oltre il regime D:
- ≥ 2000 char: 15 note (2.0%)
- ≥ 3000 char: 4 note (0.5%)
- ≥ 4000 char: 0 (max assoluto: 3.402)

### 6.3 Confronto con altri campioni del progetto

| Campione | Mediana note | %A | %B | %C | %D | Max |
|---|---|---|---|---|---|---|
| Codice Penale (Giuffrè) | 352 | 16% sotto-100 | — | — | — | 3.252 |
| Codice Civile (Giuffrè) | 140 | 41% sotto-100 | — | — | — | 2.387 |
| v26 note a piè (UTET-WK 2024) | 67 | 43% A | — | 14% | 1.6% | 3.169 |
| v26 box approfondimento | 864 | — | — | 55% | 23% | 4.114 |
| v24 (BIC 2009) | n.d. | — | — | 17.6% | 0.6% | 2.044 |
| Voce EdD del 1997 | 295 | 25% A | 52% B | 22% C | 2% | 2.221 |
| Voce EdD del 1998 | 266 | 24.6% | 43.9% | 29.8% | 1.8% | 2.474 |
| Voce EdD del 2022 | 392 | 18.3% | 42.1% | 34.1% | 5.6% | 2.465 |
| Voce EdD storica del 1966 | 105 | 49% A | 26% B | 19% C | 6.5% | 4.010 |
| Dottrina v07 | n.d. | ~35% | ~40% | ~15% | ~10% | 4.000-5.000 |
| **v19** | **388** | **13.6%** | **46.1%** | **34.1%** | **6.2%** | **3.402** |

**Mediana 388 char**: la **più alta del progetto** insieme alla voce EdD del 2022. Distribuzione sovrapponibile a quella voce. Il regime D al 6.2% è ai livelli della voce storica del 1966 (6.5%) e della voce del 2022 (5.6%). Conferma definitiva del regime D del Layout 4 (decisione utente formalizzata maggio 2026, vedi `CARRYOVER.md` § "Stato decisionale Layout 4").

### 6.4 Top 10 note più lunghe

Tutte sono note di carattere bibliografico-dottrinale, nessuna "narrativa":

| Numero nota | Lunghezza | Incipit |
|---|---|---|
| (316) | 3.402 | "[apertura della nota: prosa di commento, 8 parole]…" |
| (32) | 3.137 | "[apertura della nota: prosa di commento, 8 parole]…" |
| (46) | 3.074 | "[apertura della nota: prosa di commento, 8 parole]…" |
| (8) | 3.031 | "[apertura della nota: prosa di commento, 10 parole]…" |
| (1) | 2.509 | "[apertura della nota: rinvio bibliografico a un'opera di due autori, cognomi in maiuscoletto, 11 parole]…" |
| (256) | 2.492 | "[apertura della nota: rinvio bibliografico a un'opera di un autore, cognome in maiuscoletto, 9 parole]…" |
| (13) | 2.410 | "[apertura della nota: rinvio generico su un tema, 9 parole]…" |
| (83) | 2.347 | "[apertura della nota: rinvio bibliografico a un'opera di un autore, con una parola del titolo fra virgolette, 11 parole]…" |
| (230) | 2.325 | "[apertura della nota: prosa di commento, 13 parole]…" |
| (1) | 2.310 | "[apertura della nota: rinvio bibliografico a un contributo in un'opera di due autori, 11 parole]…" |

**La nota (1) ricorre in cima alla lista**: è la **bibliografia di apertura del paragrafo / capitolo**, sistematicamente lunghissima. Ogni capitolo o sezione importante apre con un paragrafo di pochi caratteri di body seguito da una nota (1) bibliografica di 1.500–3.000 caratteri. Pattern editoriale ricorrente: la nota (1) raccoglie l'apparato dottrinale di riferimento dell'intero capitolo.

### 6.5 Pagine dominate dalle note

**303 pagine su 473 di corpo (64%)** hanno più caratteri di nota che di body.

Top 5 pagine "estreme":

| Pagina | Body | Note | % note |
|---|---|---|---|
| 215 | 309 | 4.244 | 93.2% |
| 381 | 345 | 4.393 | 92.7% |
| 23 | 158 | 1.980 | 92.6% |
| 206 | 334 | 4.175 | 92.6% |
| 307 | 341 | 4.034 | 92.2% |

In casi estremi la pagina ha 2-5 righe di body in alto e poi quasi 4.000 caratteri di nota. **Nessuna pagina ha body=0**: anche nei casi più estremi c'è sempre almeno un frammento di body. La pipeline può sfruttare questa invariante come sanity check.

### 6.6 Cross-page: note che continuano nella pagina successiva

Censite **62 pagine (13% del corpo)** in cui la prima riga del blocco-note inferiore **non inizia con `(N)`**. Sono casi di nota che continua dalla pagina precedente.

Algoritmo di rilevamento (validato sul campione):

```
Per ogni pagina del corpo:
  - Trova i blocchi nella metà inferiore (y > 40% della pagina)
  - Filtra i blocchi che sono ≥ 85% in size 9.0 SimonciniGaramondStd
  - Esclude i blocchi che iniziano con "SOMMARIO:" (sono CHAPTER_SUMMARY)
  - Se il PRIMO blocco-nota della pagina NON matcha r"^\s*\(\d+\)" → CONTINUAZIONE
```

Esempi reali:
- p.24: continuazione bibliografica della nota (1) di p.23 (apertura cap. lavoro)
- p.49: `[continuazione di nota di 16 parole: riparte a metà del titolo di un'opera, in minuscolo, poi una rivista con anno e pagina, poi un nuovo autore in maiuscoletto]…`
- p.86: `[continuazione di nota di 15 parole: riparte dall'anno di una citazione, chiuso da punto e virgola, poi rinvii ad autori in maiuscoletto con «cit.» e pagina]…`

In un manuale di 498 pp con 744 note, una nota su 12 attraversa il confine di pagina. È **caratteristica strutturale frequente**, non eccezionale.

**Implicazione per la pipeline**:
- La risoluzione del confine di nota richiede look-ahead alla pagina successiva.
- L'algoritmo di splitting `(?=\(\d+\))` non basta: prima va concatenato il flusso note di pagine consecutive in caso di continuazione.
- Pseudocodice:
  ```python
  def get_note_text(start_page, note_num):
      buffer = []
      for p in range(start_page, last_page+1):
          notes_block = extract_notes_block(p)
          if p == start_page or not first_note_starts_with_marker(notes_block):
              # accumulo, può continuare
              buffer.append(notes_block_text)
          else:
              break  # nuova nota inizia, fine continuazione
      full_text = ' '.join(buffer)
      # ora splitto su (N) e prendo la nota cercata
      ...
  ```

**Sanity check**: il numero di note "intere" + "continuazioni" deve essere consistente con i numeri di nota dichiarati nel body. Su 744 note splittate, l'ordine deve essere strettamente crescente entro ogni capitolo (con reset alle pagine 114, 127, 145, 265, 277, 321, 355, 371, 469, 487).

### 6.7 Continuazioni multi-pagina (nota lunga su 3+ pagine)

Caso raro ma possibile: una nota di 3.000+ caratteri può estendersi su 2 o 3 pagine se inserita in un punto in cui il body era già scarso. Da verificare con un controllo statistico esteso (non eseguito in questa analisi). L'algoritmo di § 6.6 lo gestisce naturalmente (loop fino a quando non si trova un nuovo `(N)` all'inizio di pagina).

---

## 7. Body: italic, citazioni, rimandi inline

### 7.1 Italic strutturale nel body

Il body 11.0pt usa italic 11.0pt per:
- Termini tecnici evidenziati (`[locuzione di 5 parole]`, `causa petendi`, `rebus sic stantibus`)
- Titoli di articoli/leggi citati (`Norme per le controversie in materia di lavoro`)
- Citazioni testuali brevi (es. `«limitatamente agli interessi patrimoniali dei figli minori o legalmente incapaci»` reso in italic dopo ` solo ` roman)
- Latinismi giuridici

Distribuzione misurata: 16K char italic body / 98K char roman body = **~14% del body è in italic**. Densità alta, conferma stile dottrinale.

### 7.2 Rimandi inline nel body

Pattern principale: `(N)` con `N` numero arabo, sempre in roman 11.0pt (stessa size del body), separato da uno spazio dal carattere precedente.

Densità: 744 note nel corpo → ~1.6 rimandi per pagina di media. Su pagine dense può salire a 8-10 rimandi per pagina.

Pattern di disambiguazione vs altre parentesi:
- Citazione di articolo: `art. 416` (no parentesi attorno al numero da solo)
- Versetto/comma: `2° comma` (no parentesi attorno al numero)
- Riferimento di pagina: `p. 1037` (no parentesi)
- **Rimando nota**: `(N)` con parentesi tonde — pattern specifico

### 7.3 Citazioni virgolettate

Le citazioni testuali nel body sono in **`«»`** (virgolette caporali italiane), spesso in italic (es. p.50: `«Il giudice – [inciso dell'autore di 5 parole che indica il comma citato] –, entro cinque giorni dal deposito del ri-corso, fissa, con decreto, l'udienza di discussione, alla quale le parti sono tenute a comparire personalmente»`).

Le citazioni `«»` brevi (< 30 char) sono inline; quelle lunghe (> 100 char) sono in italic per intero. Per Layout 4 (Dottrina Inline) si potrebbe applicare differenziazione acustica anche alle citazioni lunghe in italic, analoga a quella già discussa nelle Note a Sentenza DeJure. Decisione di prodotto, non di pipeline.

### 7.4 Sigla autori in maiuscoletto

Nelle note (e talvolta nel body) gli autori sono citati in **maiuscoletto** (size 7.0pt secondo il rilevamento PyMuPDF). Esempi inventati della stessa forma: `A. ROSSI BIANCHI`, `G. VERDI`, `G. NERI`. Pattern: nome puntato + cognome in maiuscoletto.

Per il rendering accessibile: lo speech engine pronuncia comunque i nomi correttamente in maiuscolo, non serve fare nulla. Per Layout 3 (Struttura Visibile) si può rendere visivamente con small-caps CSS-like.

---

## 8. Sintesi differenze rispetto ai profili manuali esistenti

| Caratteristica | `manuale_bic` (v24) | `manuale_giuffre_diretto` (v30) | `manuale_utet_wk` (v26) | `manuale_zanichelli` (v27) | **`manuale_giappichelli` (v19)** |
|---|---|---|---|---|---|
| Pipeline editoriale | BIC accessibile | Giuffrè PDFsharp | Adobe InDesign + PDF Library | (creator stripped) | **Adobe InDesign 20.2 + PDF/X-1** |
| Tagged | sì (PDF/UA) | no | no | no | **no** |
| Outline | 1.562 entry | n.d. | n.d. | n.d. | **113 entry, 4 livelli** |
| Famiglia primaria | Verdana 4 colori | MScotchRoman + TimesNewRoman bold | TimesTenLTStd | Times New Roman | **SimonciniGaramondStd** |
| Body size | n.d. | n.d. | n.d. | n.d. | **11.0pt** |
| Note size | n.d. | n.d. | n.d. | n.a. | **9.0pt** |
| Bold strutturale | sì (tipografia accessibile) | sì (heading e termini) | n.d. | sì (inline) | **assente** |
| Apparato note | 1.485 raggruppato a fine paragrafo | 3.957 marginali (zero a piè) | 965 a piè + 593 marginali + 420 box | nessuna nota | **744 a piè, mediana 388** |
| Note marginali | no | sì (apparato primario) | sì (mediana 67) | no | **no (solo 12 glosse marker)** |
| Box di approfondimento | no | no | sì (420, mediana 864) | no | **no** |
| CHAPTER_SUMMARY | no | no | no | sì (Helvetica-Light 9pt) | **sì (Garamond 9.0pt prosa)** |
| Mediana note | n.d. | n.d. (no a piè) | 67 char | n.a. | **388 char (record)** |
| %D regime D ≥1500 | 0.6% | n.a. | 1.6% (a piè) / 23% (box) | n.a. | **6.2%** |
| Glosse marginali | no | no | no | no | **sì (12, AGaramondPro-BoldIta 8.5pt)** |
| Cross-page note | n.a. (raggruppate) | n.a. | n.d. | n.a. | **13% delle pp.** |

Il profilo `manuale_giappichelli` è **distinto** da tutti i precedenti per: famiglia tipografica, assenza totale di bold, mediana nota record, frequenza cross-page note, presenza di glosse marginali AGaramondPro.

---

## 9. Implicazioni per la pipeline ScaboPDF

### 9.1 Categorie semantiche da emettere

Per questo profilo:

| Categoria | Quando emessa | Esempio |
|---|---|---|
| `HEADING_1` | "PARTE Prima/Seconda/…" | Frontespizio interno capitolo |
| `HEADING_2` | "CAPITOLO N + titolo" | size 13.0pt, due blocchi |
| `HEADING_3` | "Sezione N + titolo" | non sempre presente |
| `HEADING_4` | "<num>. <Titolo paragrafo>" | size 11.5pt italic |
| `CHAPTER_SUMMARY` | blocco "SOMMARIO: ..." | size 9.0pt + maiuscoletto 7.0pt |
| `BODY` | testo paragrafo | size 11.0pt |
| `NOTE` | nota a piè | size 9.0pt, marker `(N)` |
| `MARGINAL_GLOSS` | glossa marginale | font AGaramondPro-BoldItalic 8.5pt |
| `RUNNING_HEADER` | header pagina | size 10.5+7.5pt → ARTIFACT |
| `ARTIFACT` | font fallback (TimesNewRoman, Mangal, Courier) | scartati |

`MARGINAL_GLOSS` è una **categoria nuova del progetto** (distinta da `MARGINAL_HEADING` di v30/v26 che ha posizione e ruolo diversi). Da aggiungere al modello dati JSON.

### 9.2 Algoritmo di parsing proposto

```
1. PROFILAZIONE:
   - Producer Adobe Photoshop Image Conversion + Creator InDesign 20.2
   - 19 firme uniche, dominante SimonciniGaramondStd
   - body 11.0 + note 9.0 (firma diagnostica)
   → profilo = manuale_giappichelli

2. FASE STRUTTURALE (per ogni pagina del corpo):
   - Trova running header (size 10.5+7.5 in zona y < 70) → ARTIFACT
   - Trova heading capitolo (size 13.0) → HEADING_2
   - Trova heading paragrafo (size 11.5) → HEADING_4
   - Trova SOMMARIO (size 9.0 con incipit "SOMMARIO:") → CHAPTER_SUMMARY
   - Trova glosse marginali (font AGaramondPro-BoldItalic, x < 50) → MARGINAL_GLOSS
   - Tutto il resto size 11.0 → BODY
   - Tutto il resto size 9.0 in metà inferiore pagina, ≥85% del blocco → NOTE

3. FASE NOTE (cross-page resolution):
   - Concatenare i blocchi NOTE di pagine consecutive se la pagina N+1 inizia
     con nota che non matcha r"^\(\d+\)"
   - Splittare il testo concatenato con r"(?=\s\(\d+\))"
   - Validare: numerazione strettamente crescente entro capitolo, reset ai punti noti

4. FASE RIMANDI:
   - Nel body, identificare tutti i pattern r"\((\d+)\)" come CROSS_REFERENCE
   - Risolverli con la nota corrispondente nel capitolo corrente

5. EMISSIONE JSON:
   - Combinare con outline embedded (113 entry) per validare la gerarchia
   - Discrepanze outline/tipografia: privilegia tipografia (l'outline manca 32 paragrafi su 74)
```

### 9.3 Layout di output

| Layout | Comportamento per questo manuale |
|---|---|
| **L1 Lettura Continua** | Body in flusso, tutte le note in fondo al paragrafo in ordine numerico, glosse marginali come heading di micro-sezione delle note. Funziona benissimo. |
| **L2 Consultazione Rapida** | Body sintetico, note collassate (espansione on-demand), glosse marginali come metadata cliccabile. Le note lunghe (mediana 388, 6.2% > 1.500 char) vanno collassate per default. |
| **L3 Struttura Visibile** | H2/H3/H4 esplicitati, SOMMARIO come blocco riepilogativo collassabile inizio capitolo, glosse marginali rese visivamente sul lato sinistro. |
| **L4 Dottrina Inline** | **Layout di elezione per questo manuale**. Le 744 note inline annunciate secondo i 4 regimi A/B/C/D. **Il regime D al 6.2% è centrale**: 46 note ≥1500 char vanno con pause-marker obbligatorio + accent acustico distinto. Glosse marginali NON lette inline (rumore). Citazioni `«»` italic lunghe potrebbero avere differenziazione prosodica leggera. |

**Regime D è il caso critico**: la nota (316) di 3.402 char richiede ~3 minuti di lettura a velocità normale. Senza pause-marker e accent distinto, l'utente perderebbe il riferimento al body. La distinzione fra regime D e regime C (≤1500) è qui particolarmente sensibile.

### 9.4 Opzione di posticipazione note lunghe (Layout 4)

Per questo manuale specificamente, la posticipazione delle note ≥1500 char a fine paragrafo o fine sezione (opzione utente già discussa nel `CARRYOVER.md`) è probabilmente desiderabile come default per il Layout 4: la densità delle note D (6.2% = 46 note) è abbastanza elevata da rendere la lettura fortemente interrotta se tutte vengono lette inline. Da calibrare con l'utente.

---

## 10. Punti aperti

1. **Verifica continuazioni multi-pagina (3+ pagine)**: il metodo di § 6.6 le gestisce ma non sono state contate nel campione. Possibile statistica futura.
2. **Caso speciale: nota (1) bibliografica di apertura capitolo**. Pattern editoriale ricorrente. Potrebbe essere classificato come categoria a sé (`CAPITOLO_BIBLIOGRAPHY`) per essere reso in modo distinto dalle note di commento (es. nei layout di consultazione, esposto come "bibliografia di riferimento" anziché come prima nota del capitolo). Decisione di prodotto.
3. **Volumi I e II della serie v17-v20**: il manuale è la 30ª edizione di un'opera storica in 3 volumi. Volumi I e II (cognizione e esecuzione) presumibilmente condividono il profilo `manuale_giappichelli`. Da confermare se l'utente li ha.
4. **Altri manuali Giappichelli**: Giappichelli pubblica decine di manuali giuridici (Verde, Luiso, Vassalli, ecc). È plausibile che condividano il profilo. Lacuna minore.
5. **Verifica retrospettiva sulle citazioni `«»` italic lunghe**: il body usa citazioni virgolettate frequenti, alcune in italic per intero. Per Layout 4 può servire differenziazione acustica analoga a quella delle note significative. Da decidere con l'utente.
6. **Sanity check delle note 0%-body**: l'analisi ha rilevato che nessuna pagina ha body=0. Nei manuali Giappichelli più densi (es. note ultra-lunghe in Vol. II del Luiso) potrebbero esistere pagine completamente occupate da continuazione di nota. Da verificare se emerge.

---

## 11. Riepilogo per il carryover

**Cosa è stato fatto in questa sessione**:
- Analisi PyMuPDF completa del manuale v19, Giappichelli, 30ª ed., 498 pp.
- Diagnosi del nuovo profilo `manuale_giappichelli`, distinto dai quattro precedenti.
- Misurate distribuzione note (744 totali, mediana 388 char, regime D 6.2%) e densità cross-page (13% delle pagine).
- Identificate categorie nuove: `MARGINAL_GLOSS` (font AGaramondPro-BoldItalic 8.5pt nel margine sinistro).
- Riusata categoria esistente: `CHAPTER_SUMMARY` (introdotta dal manuale v27).

**Cosa serve aggiornare nei file di progetto**:
- `CARRYOVER.md` § "Manuali giuridici": aggiungere quinto profilo `manuale_giappichelli`.
- `CARRYOVER.md` § "Stato decisionale Layout 4": aggiungere il dato di v19 nella distribuzione regimi.
- Modello JSON: aggiungere categoria `MARGINAL_GLOSS`.

**Cosa NON serve fare**:
- Modificare le soglie A/B/C/D (sono confermate).
- Modificare le decisioni architetturali esistenti.
- Aprire un nuovo asse di analisi: questo è un consolidamento del lavoro sui manuali.

**Profilo strutturale dichiarato**: PRIMO CAMPIONE del profilo `manuale_giappichelli`. Per chiusura definitiva del profilo servirebbe un secondo campione Giappichelli (es. un altro volume della serie v17-v20, o un manuale diverso dello stesso editore). Bassa priorità: il profilo è già coerente e ben caratterizzato dal singolo campione.
