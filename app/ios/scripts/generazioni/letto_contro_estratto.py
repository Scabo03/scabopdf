#!/usr/bin/env python3
"""IL LETTO CONTRO L'ESTRATTO (giro «verifiche e rifiniture», 2026-12-23): l'app legge tutto ciò che ha estratto, una volta sola.

Le parità confrontano due letture fra loro: un difetto che sta già nella linea di base non lo vedono. La rete C del banco
(`RealPdfBenchTests.test_readingSubsetOfExtraction_fromRequest`) confronta le lettere del libro intero, e le lettere delle testatine,
estratte e non lette, coprono un elemento letto due volte; e nessuna rete la lancia. Questo passo lavora sui file della fotografia,
senza simulatori, e per ogni volume fa tre conti:
  1. CONSERVAZIONE: fra il documento (`.doc.json`) e la lettura (`.reading.json`) l'app sposta le note, unisce e divide i capoversi, ma
     ogni lettera resta, e resta una volta sola. Fuori dal conto le categorie che l'app non legge per scelta.
  2. NIENTE D'INVENTATO: le lettere lette stanno tutte nell'estratto (`.extraction.json`).
  3. NIENTE DI RIPETUTO: un elemento non si legge più volte di quante è stampato lì vicino (almeno 20 fra lettere e cifre: le formule più
     brevi dei codici si ripetono davvero nella stessa pagina).
I difetti già noti stanno in `letto_contro_estratto_noti.json`, per etichetta del banco e coi numeri esatti: un difetto nuovo è ROSSO, e
lo è anche un difetto noto che cambia o che sparisce (allora si aggiorna quel file). Uso, dalla rete delle generazioni:
  letto_contro_estratto.py <estrazioni> <letture> <lista.json> <uscita senza estensione>
Scrive <uscita>.md, senza testo né nomi dei volumi. Codici d'uscita: 0 a posto, 1 rosso, 2 un file che manca.
"""
import json, os, sys, unicodedata
from collections import Counter
from concurrent.futures import ProcessPoolExecutor

QUI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, QUI)
import banco  # noqa: E402

NON_LETTE = {"MARGINAL_GLOSS", "TOC_GENERAL", "ARTIFACT_STAMP", "INDEX_ENTRY", "ARTIFACT_RUNNING_HEADER"}  # NON_READ_ROLES, BuildSegments.swift
LEGATURE = {"ﬁ": "fi", "ﬂ": "fl", "ﬀ": "ff", "ﬃ": "ffi", "ﬄ": "ffl", "ﬅ": "st", "ﬆ": "st"}  # l'app le scioglie leggendo
MINIMO, PEZZO = 20, 16
A_POSTO = {"perse": 0, "in_piu": 0, "inventate": 0, "ripetuti": []}


def piana(testo):
    t = unicodedata.normalize("NFC", testo or "")
    for a, b in LEGATURE.items():
        t = t.replace(a, b)
    return "".join(c for c in t.lower() if c.isalnum())


def lettere(testo):
    """Solo le lettere: il numero di un richiamo può sparire dal capoverso (la nota si legge comunque)."""
    return Counter(c for c in piana(testo) if c.isalpha())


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
    c_letto = lettere(" ".join(t for _, t in segmenti))
    c_documento = lettere(" ".join(n.get("text") or "" for n in documento["structure"] if n["type"] not in NON_LETTE))
    c_estratto = Counter(c for p in pagine for c in p if c.isalpha())
    elementi = [(p, t) for p, t in ((p, piana(t)) for p, t in segmenti) if len(t) >= MINIMO]
    return {"elementi": len(segmenti), "lettere": sum(c_letto.values()), "non_lette": sum((c_estratto - c_letto).values()),
            "esito": {"perse": sum((c_documento - c_letto).values()), "in_piu": sum((c_letto - c_documento).values()),
                      "inventate": sum((c_letto - c_estratto).values()), "ripetuti": ripetuti(elementi, pagine)}}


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
        righe.append(f"| {et} | {e['perse']} | {e['in_piu']} | {e['inventate']} | {len(e['ripetuti'])}{f' (pagine {dove})' if dove else ''} | "
                     f"{'già noto' if e == noto else f'ROSSO (noto: {noto})' if noto != A_POSTO else 'ROSSO'} |\n")
    buoni = [r for r in esiti if r]
    riassunto = (f"Volumi {len(volumi)}: a posto {len(volumi) - len(mancanti) - len(righe)}, con difetti già noti {conosciuti}, rossi {len(rossi)}, "
                 f"mancanti {len(mancanti)}; elementi letti {sum(r['elementi'] for r in buoni)}, lettere lette {sum(r['lettere'] for r in buoni)}, lettere "
                 f"estratte e non lette (testatine, indici, glosse a margine) {sum(r['non_lette'] for r in buoni)}.")
    with open(uscita + ".md", "w", encoding="utf-8") as f:
        f.write(f"# Il letto contro l'estratto: {os.path.basename(letture)} (misure prive di contenuto)\n\n{riassunto}\n")
        if righe:
            f.write("\n| volume | lettere perse | lettere in più | lettere non estratte | elementi ripetuti | giudizio |\n|---|---|---|---|---|---|\n" + "".join(righe))
        if mancanti:
            f.write(f"\nMancano i file di: {', '.join(mancanti)}.\n")
    print(riassunto)
    return 2 if mancanti or not volumi else 1 if rossi else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
