# ScaboPDF — Project rules

## Layer 2 — documento di prodotto di riferimento (LEGGERE PRIMA)

**Prima di qualunque scelta di prodotto, di interfaccia o di architettura della
reading view del Layer 2, leggi `docs/LAYER2_PRODUCT_DECISIONS.md`.** È il
documento di prodotto completo del Layer 2 — la visione dell'app a pubblicazione
ufficiale: principi inderogabili di accessibilità (§ 2: swipe orizzontale mai
ostacolato § 2.2, container di accessibilità separati e chiusi § 2.3, gesti
VoiceOver mai ridefiniti § 2.4), architettura dell'interfaccia e **testo in un
flusso verticale solo, con il container di accessibilità unitario e continuo; il
senso di pagina è quello del file originale** (§ 3.3, § 4), i tre
Layout di output (Lettura Continua § 7, Consultazione Rapida § 8, Dottrina Inline
§ 10; l'Apparato Critico è stato scartato § 9), sistema note per i sei regimi di
lunghezza, segnalibri/tag, sottolineature, split screen iPad (§ 11), libreria e
importazione (§ 12), e l'orizzonte verso il Layer 3 (differenziazione acustica).

Nessuna sessione deve più decidere interfaccia o architettura della reading view
senza avere questo documento davanti: è la fonte di verità di **prodotto** (il
COSA e il PERCHÉ del comportamento utente). Caveat di un punto solo: il § 1.1
descrive l'implementazione come "React Native + moduli Swift"; quel dettaglio
*tecnologico* è superato dalla migrazione a Swift/UIKit puro, eseguita a giugno 2026
secondo `docs/SWIFT_MIGRATION_PLAN.md`. La specifica di **comportamento** del documento
resta interamente vincolante; cambia solo la tecnologia con cui la si realizza.

## Regole dei giri (LEGGERE all'inizio di ogni giro)

Le regole di ogni giro di lavoro (apertura e permessi, carico del Mac, simulatori, reti, testo dei volumi, git, referto)
stanno in `docs/REGOLE_DEI_GIRI.md`. Non ripetono quelle di questo file, che valgono sempre.

## Mandatory interaction rules

These rules are absolute. They override any other behavior, default, or convention.

**No interactive prompts.** Never present numbered menus, multiple-choice lists, "type something" boxes, "skip interview" options, or any UI that expects me to pick from a list. The user is blind and uses VoiceOver; these prompts are inaccessible and waste his time.

**Only two kinds of decisions belong to the user (since 20 December 2026).** The first is the macro product decisions: the user's own discretionary choices about what the app is and how it works seen from the outside, that is, which features it has, how it behaves, how it presents itself. The second is anything that costs or can do damage: credits beyond the cap, deletion of data, anything sent to the external testers, exceptions to the rules, and anything that would make worse what the app already reads well. When you meet one of these, do NOT decide on your own: present it to the user in plain prose (state the question, the possible roads with their trade-offs in flowing sentences, not bullets unless strictly necessary, and your recommendation) and wait for the answer.

**Plain prose only for clarifications.** When you need input, write a short prose paragraph, then wait.

**Everything below that, you decide, and you account for it.** Technical, design and architecture choices (API design, schema, dependencies, libraries, file organization, naming), organizational and logistical choices, choices of detail and minor decisions in general, not only the trivial ones, are yours: do not stop to ask. Every decision you take is reported with its reason in the final report of the work and, following the project's practice, in the documents of the repo. This does not relax any other rule of this file: the schema discipline, the caution rules, the networks and the confirmation of every TestFlight upload stay as they are.

## Regole di prudenza di questo progetto (dal 2026-11-18)

Valgono per ogni sessione e per ogni sotto-agente: chi lancia un sotto-agente gliele scrive nelle istruzioni, insieme all'elenco
delle cartelle personali protette che sta nelle istruzioni generali dell'utente.

**I nomi delle cartelle protette non si scrivono nei comandi.** Le cartelle personali protette (elencate nelle istruzioni generali
dell'utente, non qui) non si nominano in nessun comando: né nei percorsi, né nei modelli di ricerca, né nei controlli fatti
proprio per verificare che un documento non le contenga, e nemmeno per cercarle nelle note. Per verificare che un documento non
contenga quei percorsi si usano schemi che non li scrivono per intero (per esempio un frammento del nome con una classe di
caratteri al posto di una lettera); per cercare nelle note si usano parole neutre. Le regole di permesso confrontano il testo dei
comandi (un nome protetto dentro un modello di ricerca fa scattare la richiesta; su più righe può sfuggirle).

**I documenti si scrivono con gli strumenti per i file, mai nel terminale (dal 2026-11-30).** Documenti, referti, diari e bozze si creano e si
modificano solo con gli strumenti per i file (Write, Edit), mai con `cat`, `echo`, `tee` o testi lunghi passati fra due segni a un comando del
terminale. Nei comandi della shell non si mettono testi che parlano di quarantena, di protezioni del sistema o di comandi di sistema. Il motivo:
nella notte del 29 novembre e alla mattina del 30 il servizio antimalware di macOS ha giudicato malevolo il comando stesso (un'esecuzione di
script senza file) mentre si scriveva un documento così, e ha chiuso tutto il gruppo di processi, la sessione di Claude Code e le corse lanciate
da lei (`docs/BANCO_OCR.md` § 50.4). Le code lunghe si lanciano comunque staccate dalla sessione, in un gruppo di processi loro.

**Prudenza generale.**
- Niente `sudo`.
- Nessun dialogo di sistema chiuso da Claude Code, e nessuna richiesta di password risposta da Claude Code: li gestisce l'utente.
- I codici d'uscita dei comandi si riportano sempre, anche quando sono zero.
- Le cancellazioni si fanno solo con percorsi letterali o con variabili protette nella forma `"${VAR:?}"`, mai con glob né con
  variabili non protette; prima di cancellare o sovrascrivere si guarda il bersaglio.
- Ogni affermazione di un referto o di un messaggio finale porta la sua etichetta di prova: **campo** (misurato in questa
  sessione), **fonte** (un documento, con indirizzo e data), **dedotto**, **non verificato**.

## Convivenza con il maintainer sul Mac (dal 2026-11-28)

Il maintainer usa il Mac di sviluppo anche di giorno, con VoiceOver, e non vuole automazioni che gli girano sotto le mani. Vale
per ogni giro e per ogni sotto-agente (chi lo lancia gliela scrive nelle istruzioni). Il brief di un giro può cambiarla: vale il brief.

**Due specie di lavoro.** Il lavoro **silenzioso** si fa sempre: leggere, scrivere codice e documenti, analizzare dati già
prodotti, i test brevi che girano nel terminale senza aprire finestre, i commit e i push. Il lavoro che **disturba** aspetta il
via: tutto ciò che apre o mostra finestre e simulatori o può prendere il fuoco; tutto ciò che apre o chiude app; le corse che
tengono occupati a lungo il processore o la scheda grafica (i lettori e i modelli sul banco, le reti lunghe dell'iPad, le suite
intere, gli archivi delle build). Dove passa il confine, nel dettaglio, lo decide il giro e lo scrive nel suo diario all'inizio;
un lavoro che si può rendere silenzioso (per esempio i simulatori senza finestra) è meglio.

**Organizzazione.** Prima tutto il lavoro silenzioso possibile; intanto una coda del lavoro che disturba, in blocchi compatti,
ciascuno con la durata stimata, nell'ordine d'importanza delle parti.

**I segnali.** Messaggi brevi del maintainer, in qualunque momento: «Sto usando il Mac» (si finisce il passo in corso, si mette in
pausa ciò che disturba e si prosegue col lavoro silenzioso); «Via libera» (la coda gira finché non arriva un altro segnale); «Via
libera fino alle 18», o un'altra ora (la coda gira fino a quell'ora). Il file `~/Developer/scabopdf-mac-lab/MAC_IN_USO`, se
esiste, vale «sto usando il Mac», anche di notte; quando il maintainer lo toglie vale come via libera. Si controlla prima di ogni
blocco che disturba e almeno ogni trenta minuti durante i blocchi lunghi. Il file di pausa delle misure (`PAUSA_MISURE`, nella cartella
del giro di misura, per esempio `banco_ocr/globale/PAUSA_MISURE`) resta valido per i tempi e l'energia.

**Senza segnali.** Dalle 23 alle 8:30 il Mac è libero, salvo il file, e il giro ha la priorità: il lavoro che disturba si fa
nell'ordine più efficiente, anche cambiando la sequenza delle parti, purché le più importanti non restino scoperte; di notte
vanno preferibilmente le corse più lunghe e pesanti e le misure di tempo e d'energia, che vogliono il Mac fermo. Di giorno,
senza via libera, il lavoro che disturba aspetta finché resta lavoro silenzioso da fare; quando resta solo la coda si scrive nel
terminale un avviso breve con il prossimo blocco e la sua durata, poi si aspettano quindici minuti: se non arriva nessun segnale
e il file non c'è, si parte. Un messaggio arrivato a blocco avviato si rispetta appena finisce il passo in corso: non si lascia a
metà niente che rovini i dati, ma nemmeno ci si tiene il Mac per un'ora. In fondo il diario dice quanto lavoro è rimasto in coda
e perché.

**Due precisazioni del maintainer (28 novembre 2026, sera).** I quindici minuti di avviso di giorno restano. Un «sto usando il Mac»
detto di giorno finisce alle 23, a meno che il file `MAC_IN_USO` non resti: allora vale il file.

## I dati di misura non si buttano (dal 2026-11-28)

Nessun dato di misura si butta o si sovrascrive. Le uscite e le misure fatte sul codice di prima restano nel laboratorio come
sono; quelle nuove vanno in cartelle nuove, con la data, il commit e il numero di build nel nome (per il codice non ancora
caricato, la build da cui discende e il segno «+»). La pulizia di fine giro tocca solo i file temporanei, mai i dati grezzi né le
uscite dei lettori. Ogni numero porta con sé il commit e la build del codice misurato, le versioni degli strumenti e dei modelli e
l'impronta del materiale. Le misure che contano per la trasmissione hanno anche una riga per versione nel registro storico
`docs/STORICO_MISURE.md`.

## Project conventions

**Test fixtures.** `pipeline/tests/fixtures/private/` is **gitignored** and hosts the copyright-protected PDFs each developer keeps locally; see `pipeline/tests/fixtures/README.md` for the full private/public convention. Integration tests that depend on a private fixture MUST use `pytest.skip(...)` with an explicit message pointing to the README when the file is missing, never `assert` or raise. This keeps the suite green on a fresh clone without local fixtures.

**Commit hygiene.** Formatting fixes, cleanups, or any incidental changes not strictly part of the task you're working on go into a **dedicated housekeeping commit**, never bundled with the task commit. If you notice preexisting drift along the way, commit it separately first with a clear message (e.g. "Apply ruff format to file.py (preexisting drift)") so the task commit stays focused and the git log stays readable.

**Commit & push workflow.** Completing a task means committing and pushing it yourself: once the work is done, `git commit` and then `git push origin <branch>` are normal parts of wrapping up, **not** actions to get separately authorized. Do not wait for a separate go-ahead to commit or to push. The one decision that always stays explicitly with the user is the **TestFlight upload** (build + upload): that is never automatic and must be requested/confirmed every time.

**Pre-commit hook for the pipeline.** A local `.pre-commit-config.yaml` runs `ruff check`, `ruff format --check`, `mypy --strict` and `pytest tests/unit` on every `git commit` once it is installed with `pipeline/.venv/bin/pre-commit install` (see `docs/DEVELOPMENT.md` for the full bootstrap). As of 12 December 2026 it is not installed on the maintainer's Mac and the pipeline's virtual environment carries no development tools (the pipeline is dormant): a session that changes `pipeline/` installs them, or runs the same four checks by hand, before committing. Bypassing it with `--no-verify` is reserved for emergencies and must be paired with a follow-up commit that restores the gate.

## Architectural notes

Le note architetturali della pipeline Python (Layer 1: i due tier di classificazione, l'interfaccia dei plugin, i plugin dei corpora, i backend XML ed EPUB, i pattern da (a) a (ffff)) e la decisione E rinviata stanno, identiche, in `docs/ARCHITECTURAL_NOTES.md`. **Si leggono prima di toccare `pipeline/` o lo schema**; per il lavoro sulle app non servono.

## Schema discipline

The JSON schema at `shared/schema.json`, version 0.7.0, is the binding contract between Layer 1 (the Python pipeline) and Layer 2 (the Swift apps for iPad and Mac, which carry their own copy of the document model in ScaboCore, `SUPPORTED_SCHEMA_VERSION = "0.7.0"`). Its authoritative source are the Pydantic v2 models in `pipeline/src/scabopdf_pipeline/schema/contract.py`; the file `shared/schema.json` is regenerated from them via `pipeline/scripts/generate_schema.py` and must never be edited by hand. The narrative reference, with field-by-field semantics and a long section on the rules that govern the whole arrangement, lives in `docs/SCHEMA_v0.7.0.md` (with `docs/SCHEMA_v0.6.0.md`, `docs/SCHEMA_v0.5.0.md`, `docs/SCHEMA_v0.4.0.md`, `docs/SCHEMA_v0.3.0.md`, `docs/SCHEMA_v0.2.0.md` and `docs/SCHEMA_v0.1.0.md` kept as historic baselines); the per-version delta lives in `docs/SCHEMA_CHANGELOG.md`; the SemVer policy for the schema lives in `docs/json-schema-versioning.md`.

Any session that modifies production code capable of changing the shape of Layer 1's output is responsible for verifying conformance with the contract. The sensitive surfaces are concrete and finite: `pipeline/src/scabopdf_pipeline/extraction/types.py`, `pipeline/src/scabopdf_pipeline/classification/types.py`, `pipeline/src/scabopdf_pipeline/reconstruction/types.py`, `pipeline/src/scabopdf_pipeline/apparatus/types.py`, `pipeline/src/scabopdf_pipeline/postprocessing/types.py`, `pipeline/src/scabopdf_pipeline/profiling/profile.py`, `pipeline/src/scabopdf_pipeline/schema/categories.py`, and the corpus plugins under `pipeline/src/scabopdf_pipeline/profiles/` whenever they introduce new categories, new node fields or new warning vocabulary that the contract must mirror. The emission converter at `pipeline/src/scabopdf_pipeline/emission/converter.py` is the symmetrical surface that translates the Python representation into the contract: it sees both sides of the boundary and must stay in lockstep with every change to the upstream types. A change to any of these — adding a field, removing one, renaming one, changing a type, altering cardinality, or extending the set of values of a closed enum — requires an explicit conformance check against `contract.py` performed during the same session that introduces the change. The alignment is never deferred to a later session: deferring it is precisely what produces silent drift between code and contract.

The operational pattern is precise and goes in seven steps. First, modify the production code. Second, update `contract.py` to reflect the new shape of the output, including the `Literal` of `schema_version` if the bump is minor or major. Third, update `converter.py` (for the PDF backend) and `xml_akn/emitter.py` (for the XML backend) to populate any new fields or drop fields that have been removed — the converters/emitters are the bridge that the drift test cannot see, and the integration tests are what catch a converter that has fallen behind. Fourth, regenerate `shared/schema.json` by running `python pipeline/scripts/generate_schema.py` from the repository root. Fifth, update `docs/SCHEMA_v0.7.0.md` (or the current-version successor) to describe the change narratively. Sixth, update `docs/SCHEMA_CHANGELOG.md` with the motivation, the list of fields added/modified/removed, and a `BREAKING:` line if it applies. Seventh, run the full test suite and verify that every test passes — including the drift test in `pipeline/tests/unit/schema/test_generate_schema.py`, the unit tests in `pipeline/tests/unit/schema/test_categories.py` (which carries an explicit closed-set of expected enum values), the end-to-end integration tests, and the byte-for-byte baseline suites in `pipeline/tests/snapshots/` (le P-* del backend PDF, le N-* del backend XML AKN, le E-* del backend EPUB; le N-* portano `schema_version` nel JSON dump e devono essere rigenerate via `pipeline/scripts/capture_xml_akn_baseline.py --mode write` quando il bump cambia il valore). The drift test regenerates the schema in memory from the current `contract.py` and compares it byte-for-byte with the committed `shared/schema.json`; if the two differ the test fails with a message that reminds you to rerun the generator. Treat the drift test as the schema-side gate.

The contract has a third line of defence active in production since the post-audit consolidation of 13 May 2026 (commit `615173e`, Decision H of the audit). The emission boundary in `pipeline/src/scabopdf_pipeline/emission/emitter.py` and the CLI's `_run_pipeline` in `pipeline/src/scabopdf_pipeline/emission/cli.py` now run **two independent validators in sequence** under the same `validate=True` flag of `emit_to_file`: first `validate_document` parses the dumped dict against the Pydantic models (which is what `contract.py` describes), then `validate_against_schema` validates the same dict against the committed `shared/schema.json` read from disk with `jsonschema`. The committed schema is loaded once per process through an `@lru_cache(maxsize=1)`-decorated helper, so the disk read and JSON parsing cost is amortised. If the two validators ever disagree — because Pydantic's `model_json_schema()` emits something subtly different from what its own `model_validate` enforces, or because the committed schema on disk has drifted from `contract.py` between regenerations — the second check catches it at runtime as a `jsonschema.ValidationError` and the emitter wraps it into an `EmissionError` with `__cause__` preserved. The flag is meant to stay on in production: turning it off (`validate=False` on `emit_to_file`, `--no-validate` on the CLI) is reserved for emergencies and benchmarks.

This discipline is non-negotiable. It must hold under the pressure of long sessions, unexpected discoveries mid-implementation, time constraints, or any reason that might make skipping a step feel reasonable. The schema is useful only insofar as Layer 1's emitted output and `contract.py` describe the same thing: the moment they diverge, the contract becomes a quiet lie, the test suite stops protecting the boundary it was built to protect, and the next session that runs the pipeline end-to-end inherits a bug whose origin will be buried under intervening commits. Section 6 of `docs/SCHEMA_v0.4.0.md` is the extended reference for this discipline and must be consulted before any structural change to the contract or to the production surfaces listed above; il bump 0.7.0 (2026-05-25, debt xiv) è il primo bump dell'era dual-backend e ha esercitato la disciplina su entrambi i percorsi PDF e XML AKN, con lo script `pipeline/scripts/capture_xml_akn_baseline.py` promosso a tool canonico per la rigenerazione meccanica delle 10 baseline N-*.
