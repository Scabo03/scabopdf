#!/bin/bash
# pulisci_sfondi_simulatore.sh — toglie le cartelle di lavoro («scratch») del deposito degli sfondi di un simulatore SPENTO.
#
# Perché (giro «pulizia del disco», 2026-12-07): a ogni avvio di un simulatore iOS il servizio degli sfondi (PosterBoard) scrive un
# pacchetto nuovo di trame (file .atx) nelle cartelle «scratch» di PRBPosterExtensionDataStore e non toglie mai i pacchetti vecchi:
# 0,17 GB a ogni avvio su un iPhone Air nuovo, più di 0,4 GB sull'iPad Pro 11-inch (M5) delle reti. Sul Mac di sviluppo erano 103 GB
# in 32 simulatori, il 97 % nelle cartelle «scratch», metà nei simulatori di ScaboPDF. simctl non ha un'impostazione che lo eviti.
# Le cartelle «scratch» si comportano come una cache: al primo avvio dopo la pulizia il servizio le rigenera (prova su un simulatore
# nuovo, tre avvii: stesso peso, nessun crash nuovo), e nei 32 depositi e nelle 21 cartelle PosterKit, controllati sui contenuti,
# non c'erano dati delle app. `simctl shutdown` ritorna a spegnimento compiuto (provato: lo stato subito dopo è «Shutdown»).
#
# Uso: pulisci_sfondi_simulatore.sh <UDID>     un simulatore; le reti lo chiamano dopo aver spento il proprio
#      pulisci_sfondi_simulatore.sh --spenti   tutti i simulatori spenti dell'insieme predefinito, a mano
# Tocca solo i simulatori spenti («Shutdown»), solo il loro deposito degli sfondi e solo le cartelle che si chiamano «scratch»:
# impostazioni e database degli sfondi restano. Un simulatore acceso, in avvio, in spegnimento o assente si salta e lo si dice.
# Scrive per ogni simulatore una riga con data, ora e codice d'uscita. Codici con un UDID: 0 fatto o niente da fare; 3 saltato
# perché non spento o assente; 1 una cancellazione non riuscita, o una cartella fuori dal modello lasciata com'è; 2 uso sbagliato.
# Con --spenti: 2 se ci sono altri argomenti; altrimenti 1 se un simulatore ha dato 1, e 0 negli altri casi. Le reti registrano le
# righe ma non ne fanno dipendere il verdetto.
set -uo pipefail
DEVICES="$HOME/Library/Developer/CoreSimulator/Devices"
RE_UDID='^[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}$'

di() { echo "$(date '+%Y-%m-%d %H:%M:%S') pulisci_sfondi_simulatore $*"; }

# Spento se la riga del simulatore in `simctl list devices` finisce con «(<UDID>) (Shutdown)», al più seguita dalla nota
# «(unavailable, …)»: l'ancora a fine riga impedisce che il nome di un altro simulatore inganni il controllo.
spento() {
  xcrun simctl list devices 2>/dev/null | grep -E '\('"$1"'\) \(Shutdown\)( \(unavailable[^)]*\))? *$' >/dev/null
}

pulisci_uno() {
  local u="$1" s n=0 err=0 prima dopo p
  if ! spento "$u"; then
    di "$u: non spento o assente, saltato (exit 3)"
    return 3
  fi
  s="$DEVICES/$u/data/Library/Application Support/PRBPosterExtensionDataStore"
  if [ ! -d "$s" ]; then
    di "$u: nessun deposito degli sfondi (exit 0)"
    return 0
  fi
  prima="$(du -sk "$s" 2>/dev/null | cut -f1)"
  while IFS= read -r -d '' p; do
    case "$p" in
      "$s"/scratch | "$s"/*/scratch)
        if rm -rf -- "${p:?}"; then n=$((n + 1)); else err=1; fi ;;
      *) di "$u: cartella fuori dal modello, lasciata: $p"; err=1 ;;
    esac
  done < <(find "$s" -type d -name scratch -prune -print0 2>/dev/null)
  dopo="$(du -sk "$s" 2>/dev/null | cut -f1)"
  # Se un'altra sessione l'ha acceso nel frattempo, lo si dice: al peggio sono state tolte trame appena scritte, mai altro.
  spento "$u" || di "$u: attenzione, alla fine della pulizia il simulatore non era più spento"
  di "$u: tolte $n cartelle scratch, deposito da ${prima:-?} a ${dopo:-?} KiB (exit $err)"
  return "$err"
}

case "${1:-}" in
  --spenti)
    if [ "$#" != 1 ]; then
      echo "uso: $0 <UDID> | --spenti" >&2
      exit 2
    fi
    rc=0
    for u in $(xcrun simctl list devices 2>/dev/null | grep -F '(Shutdown)' \
               | grep -o -E '\([0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}\)' | tr -d '()'); do
      pulisci_uno "$u"
      [ $? = 1 ] && rc=1
    done
    exit "$rc"
    ;;
  *)
    if [ "$#" != 1 ] || ! [[ "$1" =~ $RE_UDID ]]; then
      echo "uso: $0 <UDID> | --spenti" >&2
      exit 2
    fi
    pulisci_uno "$1"
    exit $?
    ;;
esac
