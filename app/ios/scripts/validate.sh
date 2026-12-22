#!/usr/bin/env bash
#
# validate.sh — Validation loop (lo "scudo") della migrazione Swift.
#
# Esegue i test Swift dell'app per iPhone e iPad e produce un verdetto unico
# verde/rosso, un passo dopo l'altro:
#
#   1-5) i cinque pacchetti SwiftPM (`PACKAGES`), via `swift test` (toolchain di
#        Xcode, comando canonico del README di ScaboCore);
#   6)   App tests — lo schema `ScaboApp`, cioè le prove unitarie e quelle
#        d'interfaccia, via `xcodebuild test` sul Simulator iPhone 16 / iOS 26.5.
#
# Restano fuori il pacchetto e le prove d'interfaccia dell'app per Mac
# (`app/macos/ScaboMac`, vedi il suo README).
#
# Aggrega gli esiti in un riepilogo conciso (per ogni passo test eseguiti,
# saltati e falliti, e in rosso QUALI test sono caduti e in quale suite) e
# restituisce un exit code netto:
#   0  → tutto verde
#   1  → almeno un test rosso, una build fallita, o un passo che non ha eseguito
#        nessun test (un filtro o uno schema sbagliato escono con zero)
#   2  → prerequisito mancante (toolchain, Simulator assente)
#
# È auto-contenuto: imposta `DEVELOPER_DIR` internamente (non dipende dalla shell
# chiamante) e si localizza da solo la root del repo, quindi funziona lanciato da
# qualsiasi cartella, tipicamente da root:  app/ios/scripts/validate.sh
#
# NON è agganciato ad alcun hook git: la suite app/Simulator è lenta e va invocata
# a mano (o da CI), non a ogni commit. Vedi docs/VALIDATION_LOOP.md.
#
# Questo è lo scudo sui test ESISTENTI. I guardiani su contenuto-perso e ordine di
# lettura arriveranno col gradino 2 (reading view), dove avranno cosa misurare.
#

# Niente `set -e`: vogliamo eseguire TUTTI i passi e aggregare, anche se uno cade.
# Catturiamo gli exit code esplicitamente.
set -uo pipefail

# ── Toolchain: auto-contenuta, indipendente dall'ambiente del chiamante ──────────
export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
# Come in generazioni/esiti_passi.sh: il python di sistema con cui si staccano le code
# lunghe lascia la radice di sistema del Mac, e ogni compilazione sceglie da sé.
unset SDKROOT CPATH LIBRARY_PATH

# ── Configurazione ──────────────────────────────────────────────────────────────
PACKAGES=(ScaboCore ScaboChain ScaboPageStructure ScaboGuide ScaboAtmosphere)
DEVICE_NAME="iPhone 16"
RUNTIME_LABEL="iOS 26.5"
SCHEME="ScaboApp"

# ── Localizzazione della root del repo dalla posizione di questo script ──────────
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../../.." && pwd)"   # app/ios/scripts → root
IOS_DIR="$REPO_ROOT/app/ios"
PROJECT="$IOS_DIR/ScaboPDF.xcodeproj"

# ── Log temporanei (per estrarre il dettaglio dei fallimenti) ────────────────────
LOG_DIR="$(mktemp -d "${TMPDIR:-/tmp}/scabo_validate.XXXXXX")"

# ── Colori (disattivati se non si scrive su un terminale) ────────────────────────
if [ -t 1 ] && command -v tput >/dev/null 2>&1 && [ -n "$(tput colors 2>/dev/null || echo)" ]; then
  C_GREEN="$(tput setaf 2)"; C_RED="$(tput setaf 1)"; C_YELLOW="$(tput setaf 3)"
  C_BOLD="$(tput bold)"; C_RST="$(tput sgr0)"
else
  C_GREEN=""; C_RED=""; C_YELLOW=""; C_BOLD=""; C_RST=""
fi

say() { printf '%s\n' "$*"; }
hr()  { printf '%s\n' "════════════════════════════════════════════════════════════"; }

die_prereq() {
  say ""
  say "${C_RED}${C_BOLD}✗ PREREQUISITO MANCANTE${C_RST}"
  say "${C_RED}  $*${C_RST}"
  say "  (log: $LOG_DIR)"
  exit 2
}

# ── Prerequisiti: falliamo con un messaggio esplicito, non un errore oscuro ──────
check_prereqs() {
  [ -d "$DEVELOPER_DIR" ] \
    || die_prereq "Xcode non trovato in $DEVELOPER_DIR — installa Xcode 26.5."
  command -v xcodebuild >/dev/null 2>&1 \
    || die_prereq "xcodebuild non disponibile sotto DEVELOPER_DIR=$DEVELOPER_DIR."
  command -v xcrun >/dev/null 2>&1 \
    || die_prereq "xcrun non disponibile."
  command -v swift >/dev/null 2>&1 \
    || die_prereq "swift non disponibile sotto DEVELOPER_DIR=$DEVELOPER_DIR."
  local package
  for package in "${PACKAGES[@]}"; do
    [ -f "$IOS_DIR/$package/Package.swift" ] \
      || die_prereq "$package non trovato: manca $IOS_DIR/$package/Package.swift."
  done
  [ -d "$PROJECT" ] \
    || die_prereq "Progetto Xcode non trovato: $PROJECT."

  # Runtime iOS 26.5 installato?
  if ! xcrun simctl list runtimes 2>/dev/null | grep -q "$RUNTIME_LABEL"; then
    die_prereq "Runtime Simulator '$RUNTIME_LABEL' non installato. \
In Xcode → Settings → Components, scarica iOS 26.5."
  fi
  # Device 'iPhone 16' presente sotto iOS 26.5?
  if ! xcrun simctl list devices available 2>/dev/null \
        | awk -v r="-- $RUNTIME_LABEL --" '$0 ~ r {f=1; next} /^-- /{f=0} f' \
        | grep -q "$DEVICE_NAME ("; then
    die_prereq "Simulatore '$DEVICE_NAME' su '$RUNTIME_LABEL' non disponibile. \
Crealo da Xcode → Window → Devices and Simulators."
  fi
}

# ── Parsing dell'output XCTest (uguale per swift test e xcodebuild) ──────────────
# Stampa "N K M": test eseguiti, saltati e falliti. XCTest chiude ogni bundle con
# una riga "Executed N tests, with K tests skipped and M failures" e i bundle
# possono essere più d'uno (l'app ne ha due): si sommano quelle che seguono la fine
# di un gruppo intero. Nel conto di XCTest i saltati stanno fra gli eseguiti: qui no.
# M = -1 segnala "nessun riepilogo trovato" → fallimento di build/infrastruttura.
count_tests() {
  awk '
    /Test Suite .(All|Selected) tests. (passed|failed)/ { closing = 1; next }
    closing && /Executed [0-9]+ test/ {
      closing = 0; found = 1
      for (i = 1; i <= NF; i++) {
        if ($i == "Executed")   total += $(i + 1)
        if ($i ~ /^skipped/)    skipped += $(i - 2)
        if ($i ~ /^failures?/)  failed += $(i - 1)
      }
    }
    END { if (found) printf "%d %d %d\n", total - skipped, skipped, failed; else print "0 0 -1" }
  ' "$1"
}

# Nomi dei test caduti (univoci) da un log XCTest.
list_failures() {
  grep -E "Test Case '.*' failed" "$1" 2>/dev/null \
    | sed -E "s/.*Test Case '([^']*)' failed.*/\1/" \
    | sort -u
}

# ── I passi: nome, verdetto (0 verde), conteggi e log, nello stesso posto ────────
STEPS=$(( ${#PACKAGES[@]} + 1 ))
NAMES=(); REDS=(); RUNS=(); SKIPS=(); FAILS=(); LOGS=()

# $1 nome, $2 rc del comando, $3 log. Verde = uscita zero E almeno un test eseguito.
close_step() {
  local ran skipped failed red=1
  read -r ran skipped failed <<< "$(count_tests "$3")"
  # Un `swift test` che non trova prove esce con zero e senza riepilogo: non è una build fallita.
  if [ "$2" -eq 0 ] && [ "$failed" = "-1" ]; then failed=0; fi
  if [ "$2" -eq 0 ] && [ "$ran" -gt 0 ]; then red=0; fi
  NAMES+=("$1"); REDS+=("$red"); RUNS+=("$ran"); SKIPS+=("$skipped"); FAILS+=("$failed"); LOGS+=("$3")
}

# ── Esecuzione: un pacchetto ─────────────────────────────────────────────────────
run_package() {
  local package="$1" log="$LOG_DIR/$1.log"
  say ""
  say "${C_BOLD}[$(( ${#NAMES[@]} + 1 ))/$STEPS] $package — swift test (toolchain Xcode)…${C_RST}"
  ( cd "$IOS_DIR/$package" && swift test ) 2>&1 | tee "$log" \
    | grep --line-buffered -E "Test Suite '.*' (passed|failed)|Test Case '.*' failed|error:" \
    | sed 's/^/    /'
  close_step "$package" "${PIPESTATUS[0]}" "$log"
}

# ── Esecuzione: target app sul Simulator ─────────────────────────────────────────
run_app() {
  local log="$LOG_DIR/app.log"
  say ""
  say "${C_BOLD}[$STEPS/$STEPS] App — xcodebuild test (ScaboApp · $DEVICE_NAME · $RUNTIME_LABEL)…${C_RST}"
  say "    (build + test: da venti a trenta minuti)"
  xcodebuild test \
      -project "$PROJECT" \
      -scheme "$SCHEME" \
      -destination "platform=iOS Simulator,name=$DEVICE_NAME,OS=26.5" \
      2>&1 | tee "$log" \
    | grep --line-buffered -E "Test Suite '.*' (passed|failed)|Test Case '.*' failed|^\*\* (TEST|BUILD)|error:" \
    | sed 's/^/    /'
  close_step "App tests" "${PIPESTATUS[0]}" "$log"
}

# ── Riga di verdetto per un passo ($1 = il suo indice) ───────────────────────────
arm_line() {
  local verdict="${C_GREEN}VERDE${C_RST}" detail="${RUNS[$1]} test, ${SKIPS[$1]} saltati, ${FAILS[$1]} falliti"
  if [ "${REDS[$1]}" -ne 0 ]; then
    verdict="${C_RED}ROSSO${C_RST}"
    if [ "${FAILS[$1]}" = "-1" ]; then
      detail="build/infrastruttura fallita (nessun test eseguito)"
    elif [ "${RUNS[$1]}" -eq 0 ]; then
      detail="nessun test eseguito, ${SKIPS[$1]} saltati"
    fi
  fi
  printf '  %-18s %s  %s\n' "${NAMES[$1]}" "$verdict" "$detail"
}

main() {
  hr
  say "${C_BOLD}VALIDATION LOOP — scudo sui test esistenti${C_RST}"
  say "  repo: $REPO_ROOT"
  hr
  check_prereqs

  local package
  for package in "${PACKAGES[@]}"; do run_package "$package"; done
  run_app

  say ""
  hr
  say "${C_BOLD}VERDETTO${C_RST}"
  hr
  local i overall_rc=0 ran=0 skipped=0
  for (( i = 0; i < STEPS; i++ )); do
    arm_line "$i"
    ran=$(( ran + RUNS[i] )); skipped=$(( skipped + SKIPS[i] ))
    if [ "${REDS[$i]}" -ne 0 ]; then overall_rc=1; fi
  done

  if [ "$overall_rc" -ne 0 ]; then
    say ""
    say "${C_RED}${C_BOLD}  Test caduti:${C_RST}"
    for (( i = 0; i < STEPS; i++ )); do
      [ "${REDS[$i]}" -ne 0 ] || continue
      say "    ${C_YELLOW}${NAMES[$i]}:${C_RST}"
      if [ "${FAILS[$i]}" = "-1" ]; then
        say "      (build fallita — vedi ${LOGS[$i]})"
      elif [ "${RUNS[$i]}" -eq 0 ]; then
        say "      (nessun test eseguito — vedi ${LOGS[$i]})"
      else
        list_failures "${LOGS[$i]}" | sed 's/^/      • /'
      fi
    done
  fi

  hr
  if [ "$overall_rc" -eq 0 ]; then
    say "  ${C_GREEN}${C_BOLD}✓ TUTTO VERDE${C_RST}  —  $ran test, $skipped saltati, 0 falliti"
  else
    say "  ${C_RED}${C_BOLD}✗ ROSSO${C_RST}  —  uno o più passi hanno fallito (vedi sopra)"
  fi
  say "  Log completi: $LOG_DIR"
  hr
  exit "$overall_rc"
}

main "$@"
