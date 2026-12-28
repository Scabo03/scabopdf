#!/usr/bin/env python3
"""Rete sulle annotazioni (docs/ANCORE_ANNOTAZIONI.md): giudica il riancoraggio delle annotazioni sintetiche.

Uso:
  rete_annotazioni.py perturba <A.reading.json> <anchors.json> <modo> <out.reading.json>
      modo = orfana   : il testo dei segmenti campionati pari è SOSTITUITO da testo neutro → devono diventare orfani;
             scambio  : i testi (e le pagine) dei segmenti campionati sono scambiati a coppie → l'ancora deve seguire il testo;
             scorri   : un segmento sintetico è inserito in testa → tutti scalano di uno, nessuno deve perdersi.
  rete_annotazioni.py conio <A.reading.json> <anchors.json> <etichetta> <segnalibri per ruolo> <citazioni>
      le annotazioni sintetiche sono nate tutte? exit 1 se ne manca anche una sola senza un motivo giusto. Una citazione si può
      scartare solo se è davvero ambigua (il segmento contiene un altro passo uguale, con le stesse 16 lettere di contesto ai due
      lati) o se nessuna delle sue parole ha lettere o cifre: qui lo si ricontrolla sul testo. Fino al 28 dicembre 2026 bastava che la
      prima o l'ultima parola fosse di soli segni, ed era un difetto dell'app (quelle sottolineature si perdevano a ogni rilettura).
  rete_annotazioni.py giudica <A.reading.json> <anchors.json> <B.reading.json> <results.json> <etichetta> [--atteso identita|orfana|scambio|scorri] [--out riga.json]
      stampa il verdetto per il volume; exit 1 se c'è anche una sola RICOLLOCAZIONE SBAGLIATA (o, nella prova d'identità e nelle
      prove al contrario, un esito diverso dall'atteso), o se mancano campioni o risposte. Le orfane sono contate, mai un errore; nella
      prova d'identità (B è A, la lettura stessa che ha coniato le annotazioni) lo sono: un'ancora appena nata deve ritrovarsi.

Il giudizio NON ripete il meccanismo dell'ancora: dice che una ricollocazione è SBAGLIATA quando il passo ritrovato
non condivide con l'originale nemmeno una finestra di 32 lettere normalizzate (oppure la citazione non ha le stesse
parole), o quando sta a più di 2 pagine di distanza dalle pagine che il segmento ritrovato copre, o quando ATTRAVERSA il confine fra testo del libro ed elemento
«risorsa visiva» (giro 2026-10-12: l'annuncio della risorsa ripete la didascalia, le lettere coinciderebbero). «Orfana evitabile» = il testo originale esiste in B, uguale e
unico, ma l'ancora non l'ha ritrovato (misura di richiamo, informativa). Nessun testo dei volumi nell'uscita.
"""
import bisect, json, sys, re

EDGE = 32
VR = "VISUAL_RESOURCE"
# Il conio (programma `ultrafocus-runner anchors`): i ruoli dove nasce una citazione, e le lettere di contesto di `ContentAnchor`.
QUOTABLE = {"BODY", "NOTE", "ARTICLE_BODY", "NOTE_CONTINUATION", "LIST_ITEM"}
CONTEXT = 16


def crosses(sa_seg, sb_seg) -> bool:
    """Vero se la ricollocazione passa dal testo all'elemento «risorsa visiva» o viceversa."""
    return (sa_seg.get("role") == VR) != (sb_seg.get("role") == VR)


def another_resource(sa_seg, sb_seg) -> bool:
    """Vero se tutte e due sono risorse visive e non mostrano la stessa regione della pagina. Il testo non basta: molte dicono solo «Tabella», e un
    segnalibro passato da una all'altra sembrava giusto (revisione del 28 dicembre 2026)."""
    a, b = sa_seg.get("visual"), sb_seg.get("visual")
    if not a or not b:
        return False
    if a["pageIndex"] != b["pageIndex"]:
        return True
    p, q = a["bbox"], b["bbox"]
    w, h = min(p[2], q[2]) - max(p[0], q[0]), min(p[3], q[3]) - max(p[1], q[1])
    common = w * h if w > 0 and h > 0 else 0
    whole = (p[2] - p[0]) * (p[3] - p[1]) + (q[2] - q[0]) * (q[3] - q[1]) - common
    return whole <= 0 or common / whole < 0.5


def ns(t: str) -> str:
    return "".join(c for c in t.lower() if c.isalpha() or c.isnumeric())


def words(t: str):
    return t.split()


def shares_window(a: str, b: str) -> bool:
    """Vero se a e b condividono una finestra di EDGE lettere (o sono uguali / contenute, se più corte)."""
    if not a or not b:
        return False
    if len(a) < EDGE or len(b) < EDGE:
        return a in b or b in a
    short, long_ = (a, b) if len(a) <= len(b) else (b, a)
    for p in range(0, len(short) - EDGE + 1):
        if short[p:p + EDGE] in long_:
            return True
    return False


def load(path):
    return json.load(open(path))


def repeats(ws, start: int, end: int) -> int:
    """Quante volte le parole da start a end stanno in ws, a confini di parola e con lo stesso contesto (almeno una: loro stesse)."""
    letters = [ns(w) for w in ws]
    whole = "".join(letters)
    first, last, o = set(), set(), 0
    for t in letters:
        if t:
            first.add(o); last.add(o + len(t))
        o += len(t)
    p0 = sum(len(t) for t in letters[:start])
    size = sum(len(t) for t in letters[start:end + 1])

    def key(p):
        return whole[max(0, p - CONTEXT):p], whole[p:p + size], whole[p + size:p + size + CONTEXT]
    return sum(1 for p in first if p + size in last and key(p) == key(p0))


def conio(a_path, anchors_path, label, per_role, quotes):
    A, S = load(a_path), load(anchors_path)
    segs, errors = A["segments"], []
    by_role = {}
    for s in segs:
        if ns(s["text"]):
            by_role[s["role"]] = by_role.get(s["role"], 0) + 1
    expected = sum(min(per_role, n) for n in by_role.values())
    if len(S["bookmarks"]) != expected:
        errors.append(f"{len(S['bookmarks'])} segnalibri, attesi {expected}")
    discarded = S.get("discarded")
    if discarded is None:
        errors.append("gli scarti non sono scritti: il programma che conia è quello di prima del 22 dicembre 2026")
        discarded = []
    tried = min(quotes, sum(1 for s in segs if s["role"] in QUOTABLE and len(words(s["text"])) >= 6))
    if not expected or not tried:
        errors.append(f"la lettura non ha di che coniare ({len(segs)} segmenti): zero su zero non è una prova")
    if len(S["quotes"]) + len(discarded) != tried:
        errors.append(f"{len(S['quotes'])} citazioni e {len(discarded)} scarti, attesi in tutto {tried}")
    for q in discarded:
        ws, a, b = words(segs[q["index"]]["text"]), q["startWord"], q["endWord"]
        where = f"segmento {q['index']}, parole {a}-{b}"
        if not q["minted"]:
            if any(ns(w) for w in ws[a:b + 1]):
                errors.append(f"citazione mai nata ({where})")
        elif repeats(ws, a, b) < 2:
            errors.append(f"citazione che non si ritrova nella sua stessa lettura, e non è ambigua ({where})")
    print(f"{label[:34]:34} [conio  ] segnalibri {len(S['bookmarks'])}/{expected}, citazioni {len(S['quotes'])} + {len(discarded)} scartate "
          f"su {tried} | {'ROSSO' if errors else 'VERDE'}")
    for e in errors[:5]:
        print("    CONIO SBAGLIATO:", e)
    return not errors


def perturba(a_path, anchors_path, modo, out_path):
    A = load(a_path)
    S = load(anchors_path)
    segs = A["segments"]
    idx = sorted({b["index"] for b in S["bookmarks"]} | {q["index"] for q in S["quotes"]})
    if modo == "orfana":
        for k, i in enumerate(idx):
            if k % 2 == 0:
                segs[i]["text"] = (f"Testo sostituito numero {k} dalla prova al contrario della rete delle annotazioni, "
                                   f"parole neutre e abbastanza lunghe da avere una testa e una coda distinte.")
    elif modo == "scambio":
        # solo testi UNICI nel volume: scambiare un testo che ha gemelli non prova nulla (l'uno vale l'altro)
        counts = {}
        for s_ in segs:
            k = ns(s_["text"]); counts[k] = counts.get(k, 0) + 1
        idx = [i for i in idx if counts[ns(segs[i]["text"])] == 1]
        pairs = [(idx[k], idx[len(idx) - 1 - k]) for k in range(len(idx) // 2)]
        for i, j in pairs:
            if i == j:
                continue
            segs[i]["text"], segs[j]["text"] = segs[j]["text"], segs[i]["text"]
            segs[i]["page"], segs[j]["page"] = segs[j].get("page"), segs[i].get("page")
    elif modo == "scorri":
        segs.insert(0, {"role": "BODY", "lengthCategory": "", "acousticIntro": "",
                        "text": "Segmento sintetico inserito in testa dalla prova al contrario: tutti gli indici scalano di uno.",
                        "page": segs[0].get("page") if segs else 1})
    else:
        sys.exit(f"modo sconosciuto: {modo}")
    json.dump(A, open(out_path, "w"))
    print(f"perturba {modo}: {len(idx)} campioni, {len(segs)} segmenti")


def giudica(a_path, anchors_path, b_path, results_path, label, atteso=None, out_path=None):
    A, S, B, R = load(a_path), load(anchors_path), load(b_path), load(results_path)
    sa, sb = A["segments"], B["segments"]
    nsb = [ns(s["text"]) for s in sb]
    # Stesso testo nei due flussi (un cambio di granularità della stessa catena): il giudizio si fa per POSIZIONE NEL FLUSSO,
    # esatta (revisione indipendente del giro «prova 4, segnalibri e sigle», R5). Il segmento giusto di B è quello dove il passo
    # di A comincia; se comincia DENTRO un segmento di B e continua oltre (a cavallo), quello che ne contiene la parte maggiore,
    # a parità il primo. Negli altri confronti (altra generazione, prove al contrario) restano finestra comune e pagina.
    nsa = [ns(s["text"]) for s in sa]
    flusso_uguale = atteso is None and "".join(nsa) == "".join(nsb)
    fa, fb = [], []
    o = 0
    for t in nsa: fa.append(o); o += len(t)
    o = 0
    for t in nsb: fb.append(o); o += len(t)

    def giusto(i):
        a0, a1 = fa[i], fa[i] + len(nsa[i])
        if a1 == a0: return None
        j = bisect.bisect_right(fb, a0) - 1
        while j >= 0 and not nsb[j]: j -= 1
        if j < 0 or fb[j] + len(nsb[j]) <= a0: return None
        if fb[j] == a0: return j
        best, best_share = j, -1
        k = j
        while k < len(fb) and fb[k] < a1:
            if nsb[k]:
                share = min(a1, fb[k] + len(nsb[k])) - max(a0, fb[k])
                if share > best_share: best, best_share = k, share
            k += 1
        return best
    # indice esatto di B per le «orfane evitabili»
    exact_b = {}
    for i, k in enumerate(nsb):
        exact_b.setdefault(k, []).append(i)

    wrong, orphans, relocated, avoidable, prudent = [], [], 0, 0, 0
    twins_a = {}
    for s_ in sa:
        k = ns(s_["text"]); twins_a[k] = twins_a.get(k, 0) + 1
    by_role_orphan, by_role_total, levels = {}, {}, {}
    # perturbazione «scambio»: dove deve finire ogni campione
    swap_target = {}
    if atteso == "scambio":
        idx = sorted({b["index"] for b in S["bookmarks"]} | {q["index"] for q in S["quotes"]})
        counts = {}
        for s_ in sa:
            k = ns(s_["text"]); counts[k] = counts.get(k, 0) + 1
        idx = [i for i in idx if counts[ns(sa[i]["text"])] == 1]
        for k in range(len(idx) // 2):
            i, j = idx[k], idx[len(idx) - 1 - k]
            swap_target[i], swap_target[j] = j, i
    sampled_sorted = sorted({b["index"] for b in S["bookmarks"]} | {q["index"] for q in S["quotes"]})
    orphan_expected = {i for k, i in enumerate(sampled_sorted) if k % 2 == 0} if atteso == "orfana" else set()
    # gemelli di A per testo normalizzato: un'orfana è prudente solo se un SUO gemello è stato davvero sostituito
    twin_idx = {}
    for i_, s_ in enumerate(sa):
        twin_idx.setdefault(ns(s_["text"]), []).append(i_)

    def twin_replaced(i):
        return any(j != i and j in orphan_expected for j in twin_idx.get(ns(sa[i]["text"]), []))

    for b, r in zip(S["bookmarks"], R["bookmarks"]):
        assert b["id"] == r["id"]
        role = b["role"]
        by_role_total[role] = by_role_total.get(role, 0) + 1
        a_text = ns(sa[b["index"]]["text"])
        a_page = sa[b["index"]].get("page")
        expected = None
        if atteso == "scambio":
            expected = swap_target.get(b["index"], b["index"])
        elif atteso == "scorri":
            expected = b["index"] + 1
        elif atteso == "identita":
            expected = b["index"]
        if r.get("index") is None:
            orphans.append((b["id"], role, r.get("reason", "")))
            by_role_orphan[role] = by_role_orphan.get(role, 0) + 1
            if atteso == "orfana" and b["index"] not in orphan_expected:
                # un testo con GEMELLI nel volume può diventare orfano se un gemello è stato sostituito: è la
                # prudenza voluta (il superstite potrebbe essere l'altro), non un errore; senza gemello sostituito, errore
                if twin_replaced(b["index"]):
                    prudent += 1
                else:
                    wrong.append((b["id"], role, "orfana ma il testo era intatto (prova al contrario)"))
            elif expected is not None:
                wrong.append((b["id"], role, f"orfana ma attesa a {expected} ({atteso})"))
            elif atteso is None and len(exact_b.get(a_text, [])) == 1:
                avoidable += 1
            continue
        relocated += 1
        levels[r["level"]] = levels.get(r["level"], 0) + 1
        bi = r["index"]
        b_text, b_page = nsb[bi], sb[bi].get("page")
        if atteso == "orfana" and b["index"] in orphan_expected:
            wrong.append((b["id"], role, f"ricollocata a {bi} ma il testo era stato sostituito (prova al contrario)"))
            continue
        if expected is not None and bi != expected:
            # Due testi scambiati ma IDENTICI (etichette ripetute): l'uno vale l'altro per contenuto.
            if not (atteso == "scambio" and ns(sa[expected]["text"]) == ns(sa[b["index"]]["text"]) and ns(sb[bi]["text"]) == a_text):
                wrong.append((b["id"], role, f"ricollocata a {bi}, attesa a {expected} ({atteso})"))
                continue
        if crosses(sa[b["index"]], sb[bi]):
            wrong.append((b["id"], role, f"ricollocata a {bi}: attraversa il confine testo / risorsa visiva"))
            continue
        if sa[b["index"]].get("visual") and sb[bi].get("visual"):
            # Una risorsa si giudica per la regione che mostra, non per la parola con cui si annuncia (che può cambiare).
            if another_resource(sa[b["index"]], sb[bi]):
                wrong.append((b["id"], role, f"ricollocata a {bi}: è un'altra risorsa visiva"))
            continue
        if flusso_uguale and nsa[b["index"]]:
            g = giusto(b["index"])
            if g is not None and bi != g:
                wrong.append((b["id"], role, f"ricollocata a {bi} ({r['level']}): il passo sta in {g} (posizione nel flusso)"))
            continue
        # La distanza si misura dalle pagine che il segmento ritrovato COPRE — dalla sua prima pagina a quella dove comincia il
        # segmento seguente —, non dalla sola prima: un blocco ampio di una granularità larga (documenti con poco testo per
        # pagina) comincia anche qualche pagina prima del passo che contiene (giro «prova 4, segnalibri e sigle», 2026-11-11).
        # Un gemello lontano resta lontano: il suo segmento non copre la pagina d'origine.
        b_last = next((sb[k].get("page") for k in range(bi + 1, len(sb)) if sb[k].get("page") is not None), b_page)
        far = a_page is not None and b_page is not None and (a_page < b_page - 2 or a_page > max(b_page, b_last) + 2)
        no_window = not shares_window(a_text, b_text)
        if no_window or far:
            why = " e ".join(x for x, c in (("nessuna finestra comune", no_window), ("pagina lontana", far)) if c)
            wrong.append((b["id"], role, f"ricollocata a {bi} ({r['level']}): {why}"))

    q_wrong, q_orph, q_ok, q_glued, q_prudent = [], 0, 0, 0, 0
    for q, r in zip(S["quotes"], R["quotes"]):
        a_words = words(sa[q["index"]]["text"])[q["startWord"]:q["endWord"] + 1]
        a_norm = ns(" ".join(a_words))
        expected = None
        if atteso == "scambio":
            expected = swap_target.get(q["index"], q["index"])
        elif atteso == "scorri":
            expected = q["index"] + 1
        elif atteso == "identita":
            expected = q["index"]
        if r.get("segmentIndex") is None:
            q_orph += 1
            if atteso == "orfana" and q["index"] not in orphan_expected:
                # come per i segnalibri: se il segmento ha GEMELLI nel volume e un gemello è stato sostituito, l'orfana è
                # la prudenza voluta (il superstite potrebbe essere l'altro), non un errore (giro finale 2026-10-08)
                if twin_replaced(q["index"]):
                    q_prudent += 1
                else:
                    q_wrong.append((q["id"], "orfana ma il testo era intatto"))
            elif expected is not None:
                q_wrong.append((q["id"], f"orfana ma attesa a {expected}"))
            continue
        if atteso == "orfana" and q["index"] in orphan_expected:
            q_wrong.append((q["id"], "ricollocata ma il testo era stato sostituito"))
            continue
        if expected is not None and r["segmentIndex"] != expected:
            if not (atteso == "scambio" and ns(sa[expected]["text"]) == ns(sa[q["index"]]["text"])):
                q_wrong.append((q["id"], f"ricollocata a {r['segmentIndex']}, attesa a {expected}"))
                continue
        if crosses(sa[q["index"]], sb[r["segmentIndex"]]):
            q_wrong.append((q["id"], "attraversa il confine testo / risorsa visiva"))
            continue
        b_words = words(sb[r["segmentIndex"]]["text"])[r["startWord"]:r["endWord"] + 1]
        b_norm = ns(" ".join(b_words))
        # Nella sua stessa lettura una citazione torna con gli stessi estremi, segni compresi (una virgoletta o una lineetta staccata).
        if atteso == "identita" and (r["startWord"], r["endWord"]) != (q["startWord"], q["endWord"]):
            q_wrong.append((q["id"], f"estremi {r['startWord']}-{r['endWord']}, erano {q['startWord']}-{q['endWord']}"))
            continue
        if b_norm == a_norm:
            q_ok += 1
        elif a_norm in b_norm and len(b_norm) - len(a_norm) <= 24:
            # Le stesse lettere dentro parole INCOLLATE dal lettore di sistema (confini di parola diversi fra
            # generazioni): la sottolineatura copre il token incollato. Contata a parte, non è un errore di passo.
            q_glued += 1
        else:
            q_wrong.append((q["id"], "parole diverse"))

    nb, nq = len(S["bookmarks"]), len(S["quotes"])
    # Un verde senza campioni, o con meno risposte che domande, non dice niente: `zip` qui sopra si ferma al più corto dei due.
    complete = nb > 0 and nq > 0 and len(R["bookmarks"]) == nb and len(R["quotes"]) == nq
    if not complete:
        print(f"    INCOMPLETA: segnalibri {len(R['bookmarks'])} su {nb}, citazioni {len(R['quotes'])} su {nq}")
    verdict = "VERDE" if complete and not wrong and not q_wrong else "ROSSO"
    row = {
        "volume": label, "atteso": atteso or "catena", "segmenti_A": len(sa), "segmenti_B": len(sb),
        "indice_ms": R.get("indexBuildMs"),
        "segnalibri": nb, "ricollocati": relocated, "orfani": len(orphans), "orfane_evitabili": avoidable,
        "sbagliati": len(wrong), "orfane_prudenti": prudent, "livelli": levels, "orfani_per_ruolo": by_role_orphan, "campioni_per_ruolo": by_role_total,
        "citazioni": nq, "citazioni_ok": q_ok, "citazioni_incollate": q_glued, "citazioni_orfane": q_orph, "citazioni_prudenti": q_prudent, "citazioni_sbagliate": len(q_wrong),
        "verdetto": verdict,
    }
    print(f"{label[:34]:34} [{row['atteso']:7}] segn {relocated:3}/{nb:3} ricoll, {len(orphans):3} orf ({avoidable} evitabili), "
          f"{len(wrong)} SBAGLIATI | cit {q_ok:3}/{nq:3} ok (+{q_glued} incollate), {q_orph:3} orf, {len(q_wrong)} SBAGLIATE | indice {R.get('indexBuildMs')} ms | {verdict}")
    for w in wrong[:5]:
        print("    SBAGLIATO:", w)
    for w in q_wrong[:5]:
        print("    CITAZIONE SBAGLIATA:", w)
    if out_path:
        json.dump(row, open(out_path, "w"), ensure_ascii=False, indent=1)
    return verdict == "VERDE"


if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd = sys.argv[1]
    if cmd == "perturba":
        perturba(*sys.argv[2:6])
    elif cmd == "conio":
        sys.exit(0 if conio(*sys.argv[2:5], int(sys.argv[5]), int(sys.argv[6])) else 1)
    elif cmd == "giudica":
        args = sys.argv[2:7]
        atteso = out = None
        rest = sys.argv[7:]
        if "--atteso" in rest:
            atteso = rest[rest.index("--atteso") + 1]
        if "--out" in rest:
            out = rest[rest.index("--out") + 1]
        sys.exit(0 if giudica(*args, atteso=atteso, out_path=out) else 1)
    else:
        sys.exit(__doc__)
