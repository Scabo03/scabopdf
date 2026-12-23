# Validation loop — lo scudo sulle prove di iPhone e iPad

`app/ios/scripts/validate.sh` esegue con un comando solo **le prove Swift
dell'app per iPhone e iPad** e restituisce un verdetto netto verde/rosso. È il
gesto standard **prima e dopo ogni lavoro**: segnala subito le regressioni.

Restano fuori il pacchetto e le prove d'interfaccia dell'app per Mac
(`app/macos/ScaboMac`, vedi il suo README) e le reti di fedeltà, che confrontano
le letture dei libri veri (`app/ios/scripts/rete_*.sh`).

## Come si lancia

Dalla root del repo (lo script si auto-localizza, quindi funziona da qualsiasi
cartella):

```sh
app/ios/scripts/validate.sh
```

Nessun prerequisito d'ambiente da preparare a mano: lo script imposta
internamente `DEVELOPER_DIR` sulla toolchain di Xcode e toglie le variabili che
il Python di sistema lascia nell'ambiente (`SDKROOT`, `CPATH`, `LIBRARY_PATH`),
quindi non dipende da dove punta `xcode-select` né dalla shell chiamante.

## Cosa esegue

Sei passi, uno dopo l'altro, fra venti e trenta minuti in tutto (trenta il 23
dicembre 2026):

1. i cinque pacchetti di `app/ios` via `swift test`: **ScaboCore**,
   **ScaboChain**, **ScaboPageStructure**, **ScaboGuide**, **ScaboAtmosphere**;
2. **App tests**: lo schema `ScaboApp`, cioè le prove unitarie (`ScaboAppTests`)
   e quelle d'interfaccia (`ScaboAppUITests`), via `xcodebuild test` sul
   Simulator **iPhone 16 / iOS 26.5**.

Li esegue **tutti** anche se uno cade, così il verdetto mostra tutte le rotture in
un colpo solo, non solo la prima.

## Cosa significa l'output

Output progressivo durante l'esecuzione, poi un riepilogo finale con una riga per
passo. I numeri di queste righe sono solo un esempio:

```
VERDETTO
  ScaboCore          VERDE  1178 test, 1 saltati, 0 falliti
  ScaboChain         VERDE  52 test, 0 saltati, 0 falliti
  …
  App tests          VERDE  371 test, 51 saltati, 0 falliti
  ✓ TUTTO VERDE  —  … test, … saltati, 0 falliti
```

I «test» sono quelli eseguiti: i saltati si contano a parte. Le prove saltate
hanno sempre un motivo, scritto nel log: vogliono un'altra generazione di iOS, un
file di richiesta in `/tmp`, o un simulatore iPad.

**Con VoiceOver vero questo scudo non prova niente**: il servizio che lo accende
nelle prove c'è solo da iOS 27, e qui il simulatore ha iOS 26.5. Quelle prove
girano nella stessa suite lanciata sui simulatori con iOS 27, prima di ogni
rilascio.

Se rosso, il riepilogo elenca **quali** test sono caduti e **in quale** passo,
senza dover scavare nel log. È rosso anche un passo che finisce senza aver eseguito
nessun test: uno schema o un filtro sbagliato escono con zero, e non provano niente.

I log completi restano in una cartella temporanea, indicata nell'ultima riga, per
l'analisi di dettaglio.

## Exit code

| Code | Significato |
|---|---|
| `0` | Tutto verde |
| `1` | Almeno un test rosso, una build fallita, o un passo che non ha eseguito nessun test |
| `2` | Prerequisito mancante (toolchain, Simulator assente) |

Usabile sia a mano sia in automatismi futuri (CI): il codice è la fonte di verità.

## Prerequisiti

Se mancano, lo script fallisce con un messaggio esplicito (exit 2), non con un
errore oscuro: Xcode in `/Applications/Xcode.app`, il runtime Simulator
**iOS 26.5** installato, e un device **iPhone 16** su quel runtime.

## Numeri attesi

I numeri dell'ultimo giro stanno in `docs/STORICO_MISURE.md`, con il commit e la
versione degli strumenti: qui non si ripetono, perché cambiano a ogni giro. Il
passaggio di generazione a Xcode 27 è raccontato in
`docs/VERIFICA_AMBIENTE_XCODE27.md`.

## Perché NON è agganciato a un hook git

Scelta deliberata: il loop è **separato e invocabile a mano** (o da CI), non
auto-eseguito a ogni commit. Le prove sul Simulator prendono fino a mezz'ora;
legarle a ogni commit lo renderebbe penoso.
L'unico hook configurato nel repo è il `.pre-commit-config.yaml` del **pipeline
Python** (`files: ^pipeline/`), orthogonale al lavoro Swift e non toccato da
questo loop.
