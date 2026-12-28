#!/usr/bin/env bash
#
# rete_vista_mac.sh — LA RETE D'IDENTITÀ DELLA VISTA DEL MAC (giro «app unica per Mac, tappa A», 2026-11-08; DISEGNO_LETTURA_MAC
# § 3.4, passo 1): ciò che dice la lettura dell'app Mac contro ciò che dice la vista dell'iPad, su tutti i libri della rete sul
# parlato (i 52 volumi del banco e i tre documenti di studio), dentro il processo (banco `BancoIdentitaTests` del pacchetto
# ScaboMac, compilato in release). Per ogni libro due misure separate, perché si sappia da dove viene una differenza:
#   (V) la VISTA del Mac sulla lettura congelata dell'iPad, descritta da sé, contro i riferimenti dell'iPad (VoiceOver spento e
#       acceso, «note a voce» spenta e accesa), senza le azioni che l'app del Mac non ha ancora (segnalibro, «Strumenti
#       elemento»; «Estrai come immagine» c'è dalla build 16): una differenza qui è della vista;
#   (A) l'APP: il PDF importato dall'app Mac col percorso vero (estrattore del Mac), riaperto come l'app lo riapre, descritto
#       dalla vista; e la sua lettura contro quella congelata dell'iPad: una differenza che (V) non ha è dell'ESTRATTORE.
# Le letture del Mac restano nel laboratorio (`<uscite>/letture_mac/`) per il confronto con le due generazioni di iOS.
# È la misura della vista del Mac che il passo 3 di `confronto_letture_ipad_mac.sh` aspettava; quello script resta la prova a
# livello di catena (catena dell'iPad, vista vera dell'iPad, catena del Mac).
#
# Dal giro «verifiche e rifiniture» (2026-12-22) anche ciò che l'app del Mac legge da sé ha un riferimento: le impronte delle sue
# letture, congelate in `<parlato>/riferimento_app_mac.json`. Prima le differenze dell'estrattore fra Mac e iPad si elencavano e basta
# (quota documentata), e la rete restava verde anche se crescevano: un guasto voluto nell'elaborazione del Mac non la accendeva.
#
# Verde (exit 0) solo se ogni passo è verde (schema comune `generazioni/esiti_passi.sh`):
#   «banco»               il banco esce pulito e scrive gli esiti;
#   «libri»               l'esito ha tutti i libri attesi (almeno uno; senza --solo, tutti quelli delle letture congelate) e nessuno è
#                         «non misurato» (corpus o PDF assente, impronta diversa, errore d'importazione);
#   «vista»               la vista è identica su tutti i libri;
#   «letture dell'app»    ogni lettura fatta dall'app del Mac è identica al byte a quella congelata.
# Le differenze dell'estrattore fra Mac e iPad si elencano sempre, con la loro quota. Prova al contrario: SCABO_RETE_GUASTO.
#
# Uso: app/ios/scripts/rete_vista_mac.sh <etichetta> [--solo STEM] [--misure STEM] [--congela-app]
#   --solo          un libro solo, per fine del nome
#   --misure        il libro su cui misurare anche tempi e memoria (apertura, primo elemento, scorrimento)
#   --congela-app   questa corsa diventa il riferimento delle letture dell'app del Mac, se «libri» e «vista» sono verdi: solo per un
#                   cambio voluto e già giudicato della catena o dell'estrattore. Il riferimento di prima resta accanto, con la data.
#                   Se un libro è uscito apposta dall'elenco, prima si mette da parte a mano il riferimento che lo ha ancora.
# Variabili (con default): SCABO_GEN_LAB (~/Developer/scabopdf-gen-lab), SCABO_PARLATO (<lab>/parlato), SCABO_CORPUS
# (~/Developer/scabopdf-triple-take), SCABO_MAC_LAB (~/Developer/scabopdf-mac-lab/lettura_mac/app_unica: le uscite).
# Le uscite CONTENGONO TESTO dei volumi: solo nel laboratorio. Codici d'uscita: 0 verde, 1 rosso, 2 prerequisito mancante.
set -uo pipefail
export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
TAG="${1:-}"; [ -n "$TAG" ] || { echo "uso: $0 <etichetta> [--solo STEM] [--misure STEM] [--congela-app]"; exit 2; }
shift
SOLO=""; MISURE=""; CONGELA=0
while [ $# -gt 0 ]; do case "$1" in --solo) SOLO="$2"; shift 2;; --misure) MISURE="$2"; shift 2;; --congela-app) CONGELA=1; shift;; *) echo "opzione sconosciuta: $1"; exit 2;; esac; done
[ "$CONGELA" = 1 ] && [ -n "$SOLO" ] && { echo "--congela-app vuole tutti i libri: non si usa con --solo"; exit 2; }
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"
LAB="${SCABO_GEN_LAB:-$HOME/Developer/scabopdf-gen-lab}"
PAR="${SCABO_PARLATO:-$LAB/parlato}"
CORPUS="${SCABO_CORPUS:-$HOME/Developer/scabopdf-triple-take}"
MACLAB="${SCABO_MAC_LAB:-$HOME/Developer/scabopdf-mac-lab/lettura_mac/app_unica}"
MAC="$REPO_ROOT/app/macos/ScaboMac"
OUT="$MACLAB/rete_vista/$TAG"
RIF_APP="$PAR/riferimento_app_mac.json"
# shellcheck source=generazioni/esiti_passi.sh
source "$SCRIPT_DIR/generazioni/esiti_passi.sh"
[ -e "$OUT" ] && { echo "etichetta già usata: $OUT"; exit 2; }
[ -f "$PAR/libri.json" ] && [ -d "$PAR/riferimento" ] && [ -d "$PAR/riferimento_vo" ] && [ -d "$CORPUS" ] || { echo "prerequisiti del laboratorio assenti"; exit 2; }
[ "$CONGELA" = 1 ] || [ -f "$RIF_APP" ] || { echo "manca il riferimento delle letture dell'app del Mac: $RIF_APP (si fa con --congela-app)"; exit 2; }
[ -d "$MAC/Vendor/llama.xcframework" ] || { echo "manca Vendor/llama.xcframework: app/macos/ScaboMac/scripts/prepara_llama.sh"; exit 2; }
mkdir -p "$OUT"
/usr/bin/python3 -I - "$OUT" "$PAR" "$CORPUS" "$LAB" "$SOLO" "$MISURE" <<'PYEOF' || exit 2
import json, sys
out, par, corpus, lab, solo, misure = sys.argv[1:7]
r = {"libri": f"{par}/libri.json", "riferimento": f"{par}/riferimento", "riferimentoVO": f"{par}/riferimento_vo",
     "corpus": {"originals": f"{corpus}/originals", "originals_new": f"{corpus}/originals_new",
                "originals_maint": f"{corpus}/originals_maint", "studio": f"{lab}/studio_mirato/corpus/studio"},
     "uscite": out}
if solo: r["solo"] = solo
if misure: r["misure"] = misure
json.dump(r, open(f"{out}/richiesta.json", "w"), ensure_ascii=False)
# Quanti libri ci si aspetta nell'esito (lo stesso filtro del banco): la rete è rossa se ne trova di meno, o nessuno.
libri = json.load(open(f"{par}/libri.json"))
voci = (libri.get("letture") or libri.get("libri") or []) if isinstance(libri, dict) else libri
attesi = [v for v in voci if not solo or (v["libro"] if isinstance(v, dict) else v).endswith(solo)]
open(f"{out}/attesi.txt", "w").write(str(len(attesi)))
PYEOF
COMMIT="$(cd "$REPO_ROOT" && git rev-parse --short HEAD)"
HEADINFO="$COMMIT$(cd "$REPO_ROOT" && git diff --quiet HEAD -- app || echo " con modifiche non committate")"
banco() (
  cd "$MAC" && SCABO_BANCO_MAC_RICHIESTA="$OUT/richiesta.json" swift test -c release -Xswiftc -enable-testing --filter BancoIdentitaTests
)
esegui_passo "banco" banco > "$OUT/banco.log" 2>&1
rc=$?
echo "[1] banco della vista del Mac a HEAD $HEADINFO: exit=$rc"
chiudi_passo "banco" "$rc" "$OUT/esiti.json" || { esito_rete "rete_vista_mac" "$TAG"; exit 1; }
/usr/bin/python3 -I - "$OUT" "$(cat "$OUT/attesi.txt")" "$PAR/libri.json" "$RIF_APP" "$CONGELA" "$SOLO" "$TAG" "$HEADINFO" <<'PYEOF'
import datetime, hashlib, json, os, sys
out, attesi, libri_json, rif, congela, solo, tag, commit = sys.argv[1], int(sys.argv[2]), sys.argv[3], sys.argv[4], sys.argv[5] == "1", sys.argv[6], sys.argv[7], sys.argv[8]
d = json.load(open(f"{out}/esiti.json"))["libri"]
def ok(x): return isinstance(x, dict) and x.get("identiche") is True
v = sum(1 for b in d if all(ok(b.get("vista", {}).get(k)) for k in ("n0", "n1", "n0_vo", "n1_vo")))
f = sum(1 for b in d if all(b.get("vista", {}).get(k) is True for k in ("n0_moduloMac_rifFiltrato", "n1_moduloMac_rifFiltrato", "n0_vistaUgualeModulo_byte", "n1_vistaUgualeModulo_byte")))
a = sum(1 for b in d if isinstance(b.get("app"), dict) and ok(b["app"].get("n0")) and ok(b["app"].get("n1")))
s = sum(1 for b in d if isinstance(b.get("app"), dict) and b["app"].get("segmentiIdentici") is True)
def non_misurato(app): return not isinstance(app, dict) or "non misurato" in app
nm = [b for b in d if non_misurato(b.get("app"))]
n = len(d)
print(f"[2] vista del Mac sulla lettura dell'iPad ↔ vista dell'iPad (4 descrizioni per libro): {v}/{n} libri identici")
print(f"    modulo con le impostazioni del Mac ↔ riferimento filtrato, vista ↔ modulo al byte: {f}/{n}")
print(f"[3] app Mac (importa da sé) ↔ vista dell'iPad (2 descrizioni per libro): {a}/{n} libri identici")
print(f"    lettura del Mac ↔ lettura congelata dell'iPad, segmento per segmento: {s}/{n} identiche")
print(f"    libri nell'esito {n} su {attesi} attesi; esiti dell'app non misurati {len(nm)}")
for b in d:
    app = b.get("app")
    if not (isinstance(app, dict) and ok(app.get("n0")) and ok(app.get("n1"))):
        if non_misurato(app):
            quota = "non misurata"
        else:
            quota = "vista" if not all(ok(b.get("vista", {}).get(k)) for k in ("n0", "n1")) else "estrattore"
        print(f"    diverso: {b['libro'].split('/')[0]}/… quota={quota} app={json.dumps(app, ensure_ascii=False)[:400] if isinstance(app, dict) else app}")
# Le letture dell'app del Mac contro quelle congelate, al byte. I libri si dicono col posto nell'elenco, mai per nome.
L = json.load(open(libri_json))
voci = (L.get("letture") or L.get("libri") or []) if isinstance(L, dict) else L
posto = {(x["libro"] if isinstance(x, dict) else x): i + 1 for i, x in enumerate(voci)}
fatte = {}
for b in d:
    p = f"{out}/letture_mac/{b['libro']}.lettura.json"
    if os.path.exists(p):
        fatte[b["libro"]] = {"impronta": hashlib.sha256(open(p, "rb").read()).hexdigest(), "segmenti": b["app"].get("segmentiMac") if isinstance(b.get("app"), dict) else None}
R = json.load(open(rif)) if os.path.exists(rif) else {"libri": {}}
# Se l'elenco dei libri ne perdesse uno, attesi e trovati calerebbero insieme: lo dice il riferimento di prima, anche quando si congela.
persi = 0 if solo else len(set(R["libri"]) - {b["libro"] for b in d})
if persi: print(f"    MANCANO {persi} libri che il riferimento ha")
libri_a_posto, vista_a_posto = n > 0 and n == attesi and not nm and not persi, n > 0 and v == n and f == n
if congela and libri_a_posto and vista_a_posto and len(fatte) == n:
    if os.path.exists(rif):
        os.rename(rif, rif[:-len(".json")] + datetime.datetime.now().strftime("_fino_al_%Y%m%d_%H%M%S.json"))
    R = {"corsa": tag, "commit": commit, "data": datetime.date.today().isoformat(), "libri": fatte}
    json.dump(R, open(rif, "w"), ensure_ascii=False, indent=1, sort_keys=True)
    print(f"    CONGELATE: le letture dell'app del Mac di questa corsa sono il nuovo riferimento ({len(fatte)} libri)")
elif congela:
    print("    NON CONGELATE: il riferimento cambia solo con «libri» e «vista» verdi e con tutte le letture")
uguali = 0; diverse = []
for b in d:
    x, y = fatte.get(b["libro"]), R["libri"].get(b["libro"])
    if x and y and x["impronta"] == y["impronta"]: uguali += 1
    else: diverse.append(f"libro {posto.get(b['libro'], '?')} dell'elenco: " + ("lettura assente" if not x else "assente dal riferimento" if not y else f"segmenti {x['segmenti']}, nel riferimento {y['segmenti']}"))
print(f"[4] letture dell'app del Mac ↔ quelle congelate (corsa {R.get('corsa', '—')}, commit {R.get('commit', '—')}), al byte: {uguali}/{n} identiche")
for r in diverse[:12]: print(f"    cambiata: {r}")
if len(diverse) > 12: print(f"    … e altre {len(diverse) - 12}")
json.dump({"libri": 0 if libri_a_posto else 1, "vista": 0 if vista_a_posto else 1,
           "letture": 0 if n > 0 and uguali == n else 1}, open(f"{out}/verdetto.json", "w"))
PYEOF
pyrc=$?
esito() { [ "$pyrc" = 0 ] && /usr/bin/python3 -I -c "import json, sys; print(json.load(open(sys.argv[1]))[sys.argv[2]])" "$OUT/verdetto.json" "$1" || echo 1; }
chiudi_passo "libri" "$(esito libri)"
chiudi_passo "vista" "$(esito vista)"
chiudi_passo "letture dell'app" "$(esito letture)"
echo ""
esito_rete "rete_vista_mac" "$TAG"
exit $?
