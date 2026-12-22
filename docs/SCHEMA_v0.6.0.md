# ScaboPDF — JSON Schema v0.6.0

> **Nota (2026-10-18, giro «chiusura del capitolo note»).** Le righe citate dai volumi analizzati sono state sostituite
> da descrizioni prive di testo (posizione, numero di parole, tipo, forma) o da esempi inventati della stessa forma,
> dichiarati; numeri, misure, pagine e conclusioni sono invariati. Restano i testi di legge, i riferimenti ufficiali e
> le formule editoriali riconosciute dal codice.
> **Decisione 42 (12, 20 e 22 dicembre 2026).** I volumi del banco sono indicati con le sigle v01-v52, senza nomi d'autore, titoli,
> ISBN né nomi dei file d'origine; dell'identificazione restano editore, rivista, edizione, anno e pagine. Gli altri documenti usati
> (le voci EdD e i campioni DeJure fuori dal banco) hanno il nome della loro fixture o una descrizione, senza nomi d'autore né titoli;
> della loro collocazione restano solo il tipo e l'anno (per esempio «la rivista del 2024», «il volume del 1977»).

> Riferimento narrativo dello schema JSON che fa da contratto fra Layer 1 (pipeline Python) e Layer 2 (app React Native).
> Versione: 0.6.0, instabile (pre-1.0).
> Stato: introduzione del campo opzionale `length_category` su `NodeDict`, classificatore acustico delle note in **sei regimi chiusi** (`MICRO` / `SHORT` / `MEDIUM` / `LONG` / `VERY_LONG` / `MEGA`) deciso dopo l'ispezione empirica di **22 294 Node `NOTE`** estratti da tutti i 22 fixture privati dei nove plugin che emettono note. È il contract surface dello **Layout 4 acoustic regime** che la analysis EdD § 12.8 e la analysis Dottrina avevano dichiarato come partizione sei-vie e che la 0.5.0 lasciava esplicitamente fuori (vedi [`SCHEMA_v0.5.0.md`](SCHEMA_v0.5.0.md) § 5). Layer 2 lo consuma per scegliere l'intestazione vocale prima di leggere il testo della nota a voce. Vedi [`SCHEMA_v0.5.0.md`](SCHEMA_v0.5.0.md), [`SCHEMA_v0.4.0.md`](SCHEMA_v0.4.0.md), [`SCHEMA_v0.3.0.md`](SCHEMA_v0.3.0.md), [`SCHEMA_v0.2.0.md`](SCHEMA_v0.2.0.md) e [`SCHEMA_v0.1.0.md`](SCHEMA_v0.1.0.md) per le baseline storiche e [`SCHEMA_CHANGELOG.md`](SCHEMA_CHANGELOG.md) per il delta versione-per-versione.

---

## 1. Scopo del documento

Questo file è la guida didattica allo schema JSON che attraversa il "ponte" fra il Layer 1 e il Layer 2 di ScaboPDF. La sua controparte tecnica è `shared/schema.json`, un file JSON Schema Draft 2020-12 generato automaticamente. La descrizione formale di ogni campo (tipi, vincoli, riferimenti, `enum`) sta in quel file; qui invece raccontiamo in prosa che cosa significano i campi, da dove vengono, perché sono fatti così, e quali invarianti non sono ancora codificati ma valgono comunque.

I modelli Pydantic in `pipeline/src/scabopdf_pipeline/schema/contract.py` sono la **fonte autoritativa**: `shared/schema.json` viene rigenerato da essi tramite `pipeline/scripts/generate_schema.py`. Codice e schema JSON non possono divergere: un test di drift nei test unitari verifica questa proprietà e fallisce se qualcuno modifica i modelli senza rigenerare. Anche questo documento narrativo è parte del contratto: descrive la semantica che né Pydantic né JSON Schema da soli possono catturare (le invarianti cross-field, la provenienza dei dati, le promesse di emissione).

## 2. Stato dello schema

La versione 0.6.0 è **dichiaratamente instabile**. Riflette quello che la pipeline produce oggi dopo i §§ 1-6, § 8 e § 9 di `ARCHITECTURE.md`, i **tre** step generici reali del § 7 (`dehyphenate_with_log`, `recompose_marginal_ellipsis`, `merge_cross_page_notes`) e i **tredici plugin di corpus** attivi al 2026-05-20 (i dodici plugin editoriali — `manuale_zanichelli_giuridica`, `compendio_utet`, `manuale_utet_wolterskluwer`, `manuale_giappichelli`, `manuale_giuffre_diretto`, `manuale_bic`, `dejure_nota_sentenza`, `dejure_massime`, `dejure_dottrina`, `enciclopedia_moderna`, `enciclopedia_storica`, `giuffre_codici` — più il primo plugin user-generated `materiali_studio`). Rispetto alla 0.5.0 il delta è **additivo**: un nuovo campo opzionale `length_category: ("MICRO" | "SHORT" | "MEDIUM" | "LONG" | "VERY_LONG" | "MEGA") | null` su `NodeDict`, popolato **solo sui Node di category `NOTE`**, lasciato `null` per ogni altra categoria (incluso il sibling `EDITORIAL_NOTE` la cui regolamentazione acustica resta differita).

In fase 0.x i breaking change sono ammessi anche nei bump minor, purché documentati esplicitamente in `docs/SCHEMA_CHANGELOG.md`. Il salto a 1.0.0 avverrà quando il Layer 1 sarà funzionalmente completo: tutti i plugin di corpus operativi e il § 7 di post-processing chiuso. Da 1.0.0 in poi i breaking change richiederanno bump major. La policy di versioning sta in `docs/json-schema-versioning.md`.

## 3. Riferimento campo-per-campo

### `schema_version`

Stringa letterale `"0.6.0"` — è un `Literal` Pydantic e una `const` JSON Schema, quindi qualunque altro valore fallisce la validazione. Serve al Layer 2 per riconoscere quale dialetto sta leggendo e per avvertire se l'app è più vecchia del documento. Quando lo schema cambia, il modello Pydantic cambia il `Literal` e tutto il resto (file generato, esempio, test) si allinea di conseguenza.

### `document_id`, `metadata`, `profile`, `warnings`, `transformations`, `structure`

Identici alla 0.5.0. Vedi [`SCHEMA_v0.5.0.md`](SCHEMA_v0.5.0.md) §§ 3 per il riferimento completo. Nessun campo è stato modificato, rimosso o rinominato sui modelli `ScabopdfDocument`, `DocumentMetadata`, `DocumentProfileDict`, `ApparatusRefDict`, `ChapterSummaryItem`, `TocGeneralItem`, `TransformationDict`.

### `length_category` (NodeDict, nuovo in 0.6.0)

Campo opzionale dichiarato come `length_category: NoteLengthCategory | null`, dove `NoteLengthCategory` è il `Literal["MICRO", "SHORT", "MEDIUM", "LONG", "VERY_LONG", "MEGA"]` definito in `pipeline/src/scabopdf_pipeline/schema/categories.py`. Default `null` per tutti i Node di category diversa da `NOTE`; popolato con uno dei sei valori chiusi per ogni Node di category `NOTE` che abbia `text` non-`None` non-vuoto.

Le **sei soglie** che partizionano l'intervallo `[0, +∞)` di `len(stripped_text)` (dove `stripped_text` è il testo della nota dopo aver tolto il marker iniziale `(N)` o `N`) sono:

- `MICRO`      — `0 ≤ n < 50` char (~10,0 % globale)
- `SHORT`      — `50 ≤ n < 100` char (~18,7 %)
- `MEDIUM`     — `100 ≤ n < 500` char (~49,6 %)
- `LONG`       — `500 ≤ n < 1000` char (~13,6 %)
- `VERY_LONG`  — `1000 ≤ n < 3000` char (~7,3 %)
- `MEGA`       — `n ≥ 3000` char (~0,7 %)

Le percentuali sono empiriche: misurate sui **22 294 Node `NOTE`** emessi dalla pipeline su tutti i 22 fixture privati dei nove plugin che producono note (v26 941, v19 1161, v20 964, v30 1, v24 1454, NS giudizio 54, DT bundle 181, DT v07 96, DT v08 459, EM abuso 79, EM factoring 22, EM giudizio 102, ES eccesso 4, ES lavoro 18, ES pagamento 100, ES azienda 148, codice civile 8627, codice penale 7883). I tagli 50 / 100 / 500 / 1000 / 3000 sono **universali cross-corpus**: non sono stratificati per plugin, perché l'esperienza acustica dell'utente VoiceOver è universale (1500 char restano 1500 char qualunque sia la provenienza del testo, e il tempo di lettura è lo stesso).

La scelta delle **sei** soglie (anziché le tre/quattro che la analysis pre-sessione proponeva) è ratificata dall'utente in sessione 2026-05-20 dopo l'analisi: le sei fasce mappano in modo proporzionato sulla coda effettiva della distribuzione (la fascia `MICRO` cattura i rinvii secchi tipo `1, 2,` di v26; la fascia `MEGA` cattura le mega-note di EM giudizio_legittimita che arrivano a 6 418 char e la nota da 11 198 char di DT v07; le fasce intermedie `SHORT` / `MEDIUM` / `LONG` / `VERY_LONG` raffinano la zona dominante `100-2999` su quattro varianti acustiche distinguibili).

**Calcolo.** Il valore è calcolato dalla funzione `compute_note_length_category(text: str | None) -> NoteLengthCategory | None` in `pipeline/src/scabopdf_pipeline/reconstruction/types.py`. La funzione applica `_NOTE_MARKER_STRIP_REGEX = r"^\s*\(?\d+\)\s*"` per rimuovere il marker iniziale prima di misurare `len()`. Casi limite: `text is None` → `None`; `text` vuoto dopo lo strip (es. `"(1) "` da solo) → `None`. Le sei soglie sono inclusive del lower bound ed esclusive dell'upper bound (`MICRO` = `[0, 50)`, `SHORT` = `[50, 100)`, etc.).

**Produttori del campo cross-pipeline:**

1. **Tier 1 reconstruction** (`reconstruction/tier1.py`, `_NodeBuilder.to_frozen()`) — popola automaticamente il campo per ogni `NOTE` Node materializzato da un `ClassifiedBlock` di category `NOTE`. Copre i nove plugin nella misura in cui essi emettono `ClassifiedBlock(NOTE)` in `refine_classification` o tier 1 generic.

2. **Plugin synthetic minters in `refine_reconstruction`** — i plugin che mintano `Node(category=NOTE, ...)` direttamente nel proprio `refine_reconstruction` (body+note splitter v17-v20, multi-block splitter e continuation rescuer BIC, multi-sibling notes consolidator NS, DT consolidator con la variante EDITORIAL_NOTE che resta `null`, codici multi-note splitter, v26 cross-page consolidator) **devono** passare `length_category=compute_note_length_category(text)` al costruttore di `Node`. La convenzione è documentata nel docstring di `Node` e applicata uniformemente.

3. **Apparatus resolver** (`apparatus/resolver.py`, `_NodeBuilder` + `_thaw_node` + `to_frozen`) — **preserva** il campo attraverso il thaw / freeze round-trip. Aggiunge `length_category: NoteLengthCategory | None = None` al `_NodeBuilder`, lo legge in `_thaw_node` (`length_category=node.length_category`) e lo restituisce in `to_frozen` (`length_category=self.length_category`).

4. **Post-processing step `merge_cross_page_notes`** — **ricalcola** `length_category` sulla head NOTE merged perché il testo cresce (una head `SHORT` di 80 char può diventare `MEDIUM` dopo aver assorbito una continuation di 150 char). Lo step costruisce un nuovo `Node` per la replacement (linee 271-282 e 315-326 del modulo) e in entrambi i siti passa `length_category=compute_note_length_category(merged_text)`.

5. **Altri post-processing step** (`dehyphenate_with_log`, `recompose_marginal_ellipsis`) — usano `dataclasses.replace(node, ...)` che preserva il campo automaticamente. Il loro impatto sulla lunghezza del testo è negligibile (`dehyphenate_with_log` rimuove qualche soft hyphen, cioè -1-2 char per Node; `recompose_marginal_ellipsis` opera su `MARGINAL_HEADING` non su `NOTE`), quindi non serve ricomputare il valore.

6. **Emission converter** (`emission/converter.py`, `_convert_node`) — propaga `length_category=node.length_category` dal Python `Node` al `NodeDict` JSON.

**Invariante semantica non validata dal contratto:** `length_category` deve essere `None` per ogni Node di category diversa da `NOTE`, e deve essere uno dei sei valori chiusi per ogni Node di category `NOTE` con `text` non-vuoto. L'invariante non è espressa come cross-field constraint nel contratto al `SCHEMA_VERSION` corrente per mantenere lo schema additivo; potrebbe diventare un constraint validato in una versione successiva.

**Limiti di consumo Layer 2.** Layer 2 legge il campo per scegliere l'intestazione vocale (es. `"Nota breve N"` per `MICRO`, `"Nota N"` per `MEDIUM`, `"Nota lunga N, circa X parole"` per `VERY_LONG`/`MEGA`); il mapping esatto regime → intestazione è interno al Layer 2 e non è parte del contratto. Layer 2 può anche scegliere di esporre un'opzione utente "leggi solo note brevi" filtrando per `length_category in ("MICRO", "SHORT")`.

## 4. Esempio JSON

Un documento minimale che esercita la 0.6.0 (un Node `NOTE` di ciascuna fascia per dimostrare il campo):

```json
{
  "schema_version": "0.6.0",
  "document_id": "01234567-89ab-cdef-0123-456789abcdef",
  "metadata": {
    "pages_pdf": 5,
    "page_size_pt": [482.0, 680.0],
    "source_pdf_filename": "example.pdf"
  },
  "profile": {
    "profile_id": "manuale_giappichelli",
    "editorial_family": "giappichelli",
    "genre": "manuale",
    "confidence": 0.9
  },
  "warnings": [],
  "transformations": [],
  "structure": [
    {
      "id": "node_0001",
      "type": "HEADING_1",
      "page_index": 0,
      "text": "PARTE PRIMA",
      "level": 1,
      "items": null,
      "toc_items": null,
      "length_category": null,
      "block_indices": [0],
      "children": [
        {
          "id": "node_0002",
          "type": "NOTE",
          "page_index": 0,
          "text": "(1) Cfr. supra.",
          "level": null,
          "items": null,
          "toc_items": null,
          "length_category": "MICRO",
          "block_indices": [1],
          "children": [],
          "apparatus_refs": []
        },
        {
          "id": "node_0003",
          "type": "NOTE",
          "page_index": 1,
          "text": "(2) Per un quadro d'insieme si veda, per tutti, Autore, Titolo di un saggio di esempio, in Rivista di esempio, vol. II, Milano, 2019, 112 ss.",
          "level": null,
          "items": null,
          "toc_items": null,
          "length_category": "MEDIUM",
          "block_indices": [2],
          "children": [],
          "apparatus_refs": []
        }
      ],
      "apparatus_refs": []
    }
  ]
}
```

## 5. Cosa NON c'è ancora nello schema 0.6.0

Quasi identico all'elenco di [`SCHEMA_v0.5.0.md`](SCHEMA_v0.5.0.md) § 5, ridotto di una voce perché la 0.6.0 ha portato dentro la fascia "Layout 4 acoustic regime" come `length_category`:

- **Metadati editoriali ricchi**: titolo, autori, ISBN, anno, lingua, edizione, editore, conteggio pagine con contenuto. Rimandati a una versione successiva quando lo step di metadata extraction sarà costruito.
- **Detection signals del profilo**: i campi `detection_signals`, `layouts_available`, `layouts_disabled`, `categories_emitted`, `post_processing` del `DocumentProfile` Pydantic interno non vengono ancora emessi nel JSON.
- **Span granulari**: il `BODY` resta una stringa piatta, senza rappresentazione di italic/bold/small-caps a livello carattere.
- **Acoustic regime di `EDITORIAL_NOTE`**: il sibling editoriale dichiarativo (oggi solo in DejureDottrina con 3 occorrenze totali) resta `null` su `length_category`. La sua regolamentazione acustica andrà gestita separatamente in una versione successiva, probabilmente con un campo distinto perché il marker `(*)` e la natura strutturale di una "nota dell'editore" giustifica una linea acustica diversa da `Nota breve N` / `Nota N` / `Nota lunga N`.
- **Strutture profile-specific**: i campi che i futuri plugin di corpus introdurranno (massima, rubrica, comma marker, etc.) non sono ancora qui.

### 5.1 Scope formalmente chiuso per `length_category` (decisione 2026-05-20)

La domanda "altre categorie testualmente lunghe oltre a `NOTE` beneficerebbero di un proprio `length_category`?" è stata esaminata empiricamente nella sessione del 20 maggio 2026 tarda sera (CARRYOVER v2.18.x post-igiene v26). Lo script `pipeline/scripts/analyze_cross_category_length_distribution.py` raccoglie la distribuzione di lunghezza per ogni `SemanticCategory` cross-corpus (22 fixture, 13 plugin). I numeri aggregati sulle categorie potenzialmente "interruzione del flusso" sono:

- `NOTE` — n=22 294, distribuzione 9 % <50 / 19 % 50-99 / 50 % 100-499 / 14 % 500-999 / 7 % 1000-2999 / 1 % >=3000. **Già coperta a 0.6.0**, l'intero schema field esiste per questa categoria.
- `BODY` — n=11 947, distribuzione 5 % <50 / 5 % 50-99 / 35 % 100-499 / 24 % 500-999 / 23 % 1000-2999 / 8 % 3000-9999 / 1 % >=10000.
- `ARTICLE_BODY` — n=15 754, distribuzione 5 % <50 / 3 % 50-99 / 45 % 100-499 / 25 % 500-999 / 18 % 1000-2999 / 3 % 3000-9999 / 1 % >=10000.
- `MARGINAL_GLOSS` — n=26 (solo Giappichelli), distribuzione 38 % <50 / 62 % 50-99. Massimo 98 char, **tutti sotto la fascia MEDIUM** della NOTE.
- `EXAMPLE_BOX` — n=414 (solo v26), distribuzione 21 % 100-499 / 36 % 500-999 / 39 % 1000-2999 / 4 % 3000-9999. Massimo 4 103 char.
- `CHAPTER_SUMMARY` — n=124, distribuzione 1 % <50 / 6 % 50-99 / 56 % 100-499 / 24 % 500-999 / 14 % 1000-2999. Massimo 2 560 char.
- `EDITORIAL_NOTE` — n=4 (solo DejureDottrina), distribuzione 25 % 50-99 / 75 % 100-499. Già deferred in 0.6.0 per ragioni acustiche (marker `(*)` distinto).

**Classificazione semantica (flusso vs interruzione) e decisione formale per ciascuna categoria:**

- `BODY` e `ARTICLE_BODY` sono **flusso**: l'utente cieco li ascolta in lettura sequenziale, come il testo principale del libro/articolo. Non c'è una decisione "vale la pena ascoltare questo" — è il contenuto. Non è prevista un'intestazione acustica differenziata. Aggiungere `length_category` produrrebbe dato derivato che Layer 2 non consuma. **Decisione: NON estendere**. Layer 2 può sempre calcolare `len(text)` al momento della presentazione se serve.

- `MARGINAL_GLOSS` è **interruzione strutturalmente breve**: tutti i 26 Node osservati stanno sotto 100 char, distribuzione bimodale solo `<50` e `50-99`, nessuno raggiunge la fascia `MEDIUM` della NOTE. L'intestazione acustica può essere piatta (`"Glossa: ..."`) senza varianti di lunghezza. **Decisione: NON estendere**. Se in futuro un corpus emette glosse marginali lunghe (>500 char), la decisione andrà rivisitata, ma sui 13 plugin attuali la distribuzione è strutturalmente uniforme nella fascia breve.

- `EXAMPLE_BOX` ha **forte varianza di lunghezza** (100-2999 char dominante, max 4 103 char) e semantica di interruzione: l'utente cieco *decide* se aprire un example box prima di ascoltarlo. Una distinzione acustica `"Esempio breve"` / `"Esempio"` / `"Esempio lungo"` sarebbe utile. **Decisione: DIFFERIRE al bump 0.7.0** quando il Layer 2 acoustic design per `EXAMPLE_BOX` sarà specificato. Estendere il contratto adesso significherebbe esporre una superficie che il Layer 2 non consuma ancora; preferiamo aggiungere il campo quando la specifica acustica scenderà dal Layer 2 al Layer 1.

- `CHAPTER_SUMMARY` ha **varianza simile a EXAMPLE_BOX** (50-2999 char, max 2 560 char) e semantica di intro sezionale. Strutturalmente però è già differenziato dalla coesistenza del campo `items: list[ChapterSummaryItem]` quando il sommario è parsato come lista TOC-like, vs `text` quando è prosa. Layer 2 può già decidere l'intestazione acustica leggendo `items is None` vs `items != None`. **Decisione: DIFFERIRE al bump 0.7.0** insieme a EXAMPLE_BOX se la specifica Layer 2 acoustic la giustificherà.

- `EDITORIAL_NOTE` resta deferred per le ragioni già documentate nel bullet precedente di § 5 (marker `(*)` distintivo, semantica di "nota dell'editore" diversa da una NOTE numerata). **Decisione: confermata deferred**.

- Tutte le altre categorie del `SemanticCategory` enum (HEADING_1/2/3/4, TITLE, SUBTITLE, GENRE_BANNER, SECTION_LABEL, MASSIMA_LABEL, REFERRAL, FONTE_LABEL, FONTE_VALUE, META_*, AUTHORS, ARTICLE_HEADER, PROCEDURAL, HEADING_LETTER_INITIAL, FONTI, LETTERATURA, LIST_ITEM, INDEX_ENTRY, TOC_GENERAL, BODY_CONTINUATION, NOTE_CONTINUATION, MARGINAL_HEADING, CROSS_REFERENCE, BOOK_PAGE_ANCHOR, ARTIFACT_*, EMPTY_PAGE, UNCLASSIFIED) sono **strutturalmente brevi** o **derivate** (CROSS_REFERENCE è un marker; BOOK_PAGE_ANCHOR un numero) o **artefatti scartati acusticamente** (ARTIFACT_*, EMPTY_PAGE). Nessuna ha varianza di lunghezza che giustifichi un bucket acustico. **Decisione: NON estendere a nessuna di queste**.

**Sintesi.** A 0.6.0 il contratto `length_category` resta `NOTE`-only. La scelta è additiva-friendly: un futuro bump 0.7.0 può estendere il campo o introdurne uno parallelo per `EXAMPLE_BOX` + `CHAPTER_SUMMARY` + `EDITORIAL_NOTE` senza rompere la 0.6.0 (i Node di tutte le altre categorie continuerebbero ad avere `length_category: null`). La decisione è stata presa con delega totale dell'utente Scabo (la prosa del task brief della sessione 2026-05-20 esplicita "Costi accettati senza riserva, NON FERMARTI per chiedere approvazione, decisione delegata"). Lo script empirico è preservato in `pipeline/scripts/analyze_cross_category_length_distribution.py` per futura riferibilità.

## 6. Disciplina di lavoro sullo schema

La regola d'oro è la stessa di sempre, con un'aggiunta operativa alla 0.6.0. Vedi [`SCHEMA_v0.5.0.md`](SCHEMA_v0.5.0.md) § 6 e [`SCHEMA_v0.4.0.md`](SCHEMA_v0.4.0.md) § 6 per il riferimento normativo completo.

**Aggiunta 0.6.0 — propagazione del nuovo campo opzionale `length_category` su Node.** Quando si aggiunge un campo opzionale al modello `Node` (e specularmente a `NodeDict`), i punti del pipeline da toccare sono **cinque** (vedi anche la nota normativa "Propagating new `Node` fields through the pipeline" in `CLAUDE.md`):

1. **`reconstruction/types.py`**: aggiungere il campo a `Node` con default `None`.
2. **`reconstruction/tier1.py`**: aggiornare `_NodeBuilder.to_frozen()` per popolarlo (o lasciarlo `None`) sui Node materializzati da `ClassifiedBlock`.
3. **`apparatus/resolver.py`**: aggiungere il campo al `_NodeBuilder` con default `None`, leggerlo in `_thaw_node`, restituirlo in `to_frozen`. Senza questo passo il campo viene silenziosamente droppato durante il thaw/freeze round-trip del resolver — bug invisibile al drift test ma catturato dall'integration test su corpora reali.
4. **`postprocessing/steps/*.py`**: aggiornare ogni step che ricostruisce manualmente un `Node` (oggi solo `merge_cross_page_notes` con due siti di `Node(...)`). Gli step che usano `dataclasses.replace(node, ...)` preservano automaticamente.
5. **`emission/converter.py`**: aggiornare `_convert_node` per propagare il campo a `NodeDict`.

**Aggiunta 0.6.0 — definizione del `Literal` enumerato in `schema/categories.py`.** Il nuovo enum `NoteLengthCategory` è dichiarato in `schema/categories.py` (modulo dependency-free) e non in `schema/contract.py` per evitare l'**import cycle** `reconstruction.types` → `schema.contract` → `apparatus.*` → `reconstruction.types`. Sia `schema.contract.NodeDict` sia `reconstruction.types.Node` lo importano da `schema.categories`. Future aggiunte di nuovi enum del contratto che devono essere visti da `reconstruction.types` devono seguire la stessa convenzione.

**Aggiunta 0.6.0 — ricomputazione `length_category` in `merge_cross_page_notes`.** Quando un post-processing step modifica `text` di un Node che porta `length_category`, il campo va **ricomputato** sul testo nuovo. Non è un'opzione: una head `SHORT` (80 char) che assorbe una continuation di 150 char diventa `MEDIUM`, e il valore stale `SHORT` produrrebbe l'intestazione acustica sbagliata. Lo step `merge_cross_page_notes` ricalcola via `compute_note_length_category(merged_text)`. Future step che mutano `text` di `NOTE` Nodes hanno lo stesso obbligo.
