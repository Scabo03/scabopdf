#!/usr/bin/env python3
"""IL LETTO CONTRO L'ESTRATTO (giro «verifiche e rifiniture», 2026-12-23): l'app legge tutto ciò che ha estratto, una volta sola.

Le parità confrontano due letture fra loro: un difetto che sta già nella linea di base non lo vedono. La rete C del banco
(`RealPdfBenchTests.test_readingSubsetOfExtraction_fromRequest`) confronta le lettere del libro intero, e le lettere delle testatine,
estratte e non lette, coprono un elemento letto due volte; e nessuna rete la lancia. Questo passo lavora sui file della fotografia,
senza simulatori, e per ogni volume fa tre conti:
  1. CONSERVAZIONE: fra il documento (`.doc.json`) e la lettura (`.reading.json`) l'app sposta le note, unisce e divide i capoversi, ma
     ogni lettera e ogni cifra resta, e resta una volta sola. Fuori dal conto le categorie che l'app non legge per scelta, e il numero di un
     richiamo che l'app toglie ricucendo una parola spezzata (`Granularity.swift`, mattone 3): solo se nell'estratto è un apice, cioè un
     pezzo di riga suo, più piccolo del resto. Un numero del testo tolto per sbaglio è una cifra persa (giro «correzioni, residui e
     pulizia», 2026-12-23: prima si contavano solo le lettere).
  2. NIENTE D'INVENTATO: le lettere e le cifre lette stanno tutte nell'estratto (`.extraction.json`).
  3. NIENTE DI RIPETUTO: un elemento non si legge più volte di quante è stampato lì vicino (almeno 20 fra lettere e cifre: le formule più
     brevi dei codici si ripetono davvero nella stessa pagina).
Due limiti. I conti sono per volume e per carattere: una cifra persa in un punto e la stessa cifra letta in più in un altro si annullano. E ciò che si
perde prima, fra l'estratto e il documento, non fa rosso: sono quasi sempre testatine, indici e glosse, e se ne dà solo il numero, lettere e cifre.
I difetti già noti stanno in `letto_contro_estratto_noti.json`, per etichetta del banco e coi numeri esatti: un difetto nuovo è ROSSO, e
lo è anche un difetto noto che cambia o che sparisce (allora si aggiorna quel file). Uso, dalla rete delle generazioni:
  letto_contro_estratto.py <estrazioni> <letture> <lista.json> <uscita senza estensione>
Scrive <uscita>.md, senza testo né nomi dei volumi. Codici d'uscita: 0 a posto, 1 rosso, 2 un file che manca.
"""
import json, os, re, sys, unicodedata
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import banco  # noqa: E402

NON_LETTE = {"MARGINAL_GLOSS", "TOC_GENERAL", "ARTIFACT_STAMP", "INDEX_ENTRY", "ARTIFACT_RUNNING_HEADER"}  # NON_READ_ROLES, BuildSegments.swift
LEGATURE = {"ﬁ": "fi", "ﬂ": "fl", "ﬀ": "ff", "ﬃ": "ffi", "ﬄ": "ffl", "ﬅ": "st", "ﬆ": "st"}  # l'app le scioglie leggendo
MINIMO, PEZZO = 20, 16
CODA, APICE = 40, 0.8  # FRAGMENT_TAIL_MAX_LEN, Granularity.swift; il corpo di un apice, rispetto alla riga
CODA_COL_NUMERO = re.compile(r"[^\W\d_]\W*?[(\[]?(\d{1,3})[)\]]?\s*$")
A_POSTO = {"perse": 0, "in_piu": 0, "cifre_perse": 0, "cifre_in_piu": 0, "inventate": 0, "ripetuti": []}


def piana(testo):
    t = unicodedata.normalize("NFC", testo or "")
    for a, b in LEGATURE.items():
        t = t.replace(a, b)
    return "".join(c for c in t.lower() if c.isalnum())


def conta(testo, lettere):
    return Counter(c for c in piana(testo) if c.isalpha() == lettere)


def richiami_tolti(documento, estratto, letto):
    """Le cifre dei richiami in apice in coda a una parola spezzata: la parola si ricuce e il numero, che rimanda a una nota letta per conto suo, no."""
    note = defaultdict(list)
    for nodo in documento["structure"]:
        if nodo["type"] in ("NOTE", "EDITORIAL_NOTE"):
            note[nodo["page_index"]].append(piana(nodo.get("text")))
    code = defaultdict(int)
    for p in estratto["pages"]:
        for riga in p["lines"]:
            testo = "".join(s["text"] for s in riga["spans"]).strip()
            trovato = CODA_COL_NUMERO.search(testo) if len(testo) <= CODA else None
            if not trovato or not piana(testo)[0].islower() or not any(n.startswith(piana(testo)) for n in note[p["pageIndex"]]):
                continue
            pieni = [s for s in riga["spans"] if piana(s["text"])]
            corpo = max((s["fontSize"] for s in pieni if any(c.isalpha() for c in s["text"])), default=0)
            if piana(pieni[-1]["text"]) == trovato[1] and pieni[-1]["fontSize"] < APICE * corpo:
                code[piana(testo), trovato[1]] += 1
    # Tolta davvero, e non letta col suo numero da sola o unita ad altro: la coda compare nel letto meno volte che nel documento.
    nel_documento = "|".join(piana(n.get("text")) for n in documento["structure"] if n["type"] not in NON_LETTE)
    nel_letto = "|".join(piana(s["text"]) for s in letto["segments"])
    tolte = Counter()
    for (coda, numero), volte in code.items():
        for _ in range(min(volte, max(0, nel_documento.count(coda) - nel_letto.count(coda)))):
            tolte.update(numero)
    return tolte


def ripetuti(elementi, pagine):
    """Le pagine (da 1) dove un elemento si legge più volte di quante è stampato, fra la pagina prima e le due dopo: una voce per ogni volta in più."""
    fuori = []
    for (pagina, testo), volte in Counter(elementi).items():
        if volte < 2:
            continue
        vicine = pagine[max(0, pagina - 2):pagina + 2]
        tutto = "".join(vicine)
        stampate = max(1, tutto.count(testo), sum(p.count(testo) for p in vicine))
        if volte > stampate:
            # Nell'estratto le righe possono non essere di fila (una testatina o una nota in mezzo): si contano i pezzi che stanno in una riga.
            pezzi = sorted(n for n in (tutto.count(testo[i:i + PEZZO]) for i in range(0, max(1, len(testo) - PEZZO + 1), 4)) if n)
            stampate = max(stampate, pezzi[len(pezzi) // 2] if pezzi else 0)
        fuori += [pagina] * max(0, volte - stampate)
    return sorted(fuori)


def volume(percorsi):
    if not all(os.path.exists(p) for p in percorsi):
        return None
    estratto, documento, letto = (json.load(open(p, encoding="utf-8")) for p in percorsi)
    pagine = [piana("".join(s["text"] for riga in p["lines"] for s in riga["spans"])) for p in estratto["pages"]]
    segmenti = [(s["page"], s["text"]) for s in letto["segments"]]
    testo_letto = " ".join(t for _, t in segmenti)
    testo_documento = " ".join(n.get("text") or "" for n in documento["structure"] if n["type"] not in NON_LETTE)
    c_letto, c_documento = conta(testo_letto, True), conta(testo_documento, True)
    richiami = richiami_tolti(documento, estratto, letto)
    n_letto, n_documento = conta(testo_letto, False), conta(testo_documento, False) - richiami
    c_estratto = Counter(c for p in pagine for c in p)
    elementi = [(p, t) for p, t in ((p, piana(t)) for p, t in segmenti) if len(t) >= MINIMO]
    return {"elementi": len(segmenti), "lettere": sum(c_letto.values()), "cifre": sum(n_letto.values()), "richiami": sum(richiami.values()),
            "non_lette": sum(n for c, n in (c_estratto - c_letto).items() if c.isalpha()),
            "cifre_non_lette": sum((Counter({c: n for c, n in c_estratto.items() if not c.isalpha()}) - n_letto - richiami).values()),
            "esito": {"perse": sum((c_documento - c_letto).values()), "in_piu": sum((c_letto - c_documento).values()),
                      "cifre_perse": sum((n_documento - n_letto).values()), "cifre_in_piu": sum((n_letto - n_documento).values()),
                      "inventate": sum(((c_letto + n_letto) - c_estratto).values()), "ripetuti": ripetuti(elementi, pagine)}}


def main(argv):
    if len(argv) != 5:
        sys.exit(__doc__)
    estrazioni, letture, lista, uscita = argv[1:]
    _, corrispondenza = banco.carica()
    etichette = {p: e for e, p in corrispondenza.items()}
    noti = json.load(open(os.path.join(QUI, "letto_contro_estratto_noti.json"), encoding="utf-8"))["volumi"]
    volumi = [(etichette.get(v, f"fuori banco {i}"), os.path.splitext(v)[0]) for i, v in enumerate(json.load(open(lista, encoding="utf-8")))]
    with ProcessPoolExecutor(max_workers=4) as gruppo:
        esiti = list(gruppo.map(volume, [(f"{estrazioni}/{v}.extraction.json", f"{letture}/{v}.doc.json", f"{letture}/{v}.reading.json") for _, v in volumi]))
    righe, rossi, conosciuti, mancanti = [], [], 0, []
    for (et, _), r in zip(volumi, esiti):
        if r is None or not r["elementi"]:
            mancanti.append(et)
            continue
        e, noto = r["esito"], noti.get(et, A_POSTO)
        if e == A_POSTO and noto == A_POSTO:
            continue
        if e == noto:
            conosciuti += 1
        else:
            rossi.append(et)
        dove = ", ".join(str(p) for p in e["ripetuti"][:12]) + (f" e altre {len(e['ripetuti']) - 12}" if len(e["ripetuti"]) > 12 else "")
        righe.append(f"| {et} | {e['perse']} | {e['in_piu']} | {e['cifre_perse']} | {e['cifre_in_piu']} | {e['inventate']} | "
                     f"{len(e['ripetuti'])}{f' (pagine {dove})' if dove else ''} | "
                     f"{'già noto' if e == noto else f'ROSSO (noto: {noto})' if noto != A_POSTO else 'ROSSO'} |\n")
    buoni = [r for r in esiti if r]
    riassunto = (f"Volumi {len(volumi)}: a posto {len(volumi) - len(mancanti) - len(righe)}, con difetti già noti {conosciuti}, rossi {len(rossi)}, "
                 f"mancanti {len(mancanti)}; elementi letti {sum(r['elementi'] for r in buoni)}, lettere lette {sum(r['lettere'] for r in buoni)}, cifre "
                 f"lette {sum(r['cifre'] for r in buoni)}, cifre di richiami tolte ricucendo una parola {sum(r['richiami'] for r in buoni)}, estratte e "
                 f"non lette (testatine, indici, glosse a margine) {sum(r['non_lette'] for r in buoni)} lettere e "
                 f"{sum(r['cifre_non_lette'] for r in buoni)} cifre.")
    with open(uscita + ".md", "w", encoding="utf-8") as f:
        f.write(f"# Il letto contro l'estratto: {os.path.basename(letture)} (misure prive di contenuto)\n\n{riassunto}\n")
        if righe:
            f.write("\n| volume | lettere perse | lettere in più | cifre perse | cifre in più | non estratte | elementi ripetuti | giudizio |\n"
                    "|---|---|---|---|---|---|---|---|\n" + "".join(righe))
        if mancanti:
            f.write(f"\nMancano i file di: {', '.join(mancanti)}.\n")
    print(riassunto)
    return 2 if mancanti or not volumi else 1 if rossi else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
