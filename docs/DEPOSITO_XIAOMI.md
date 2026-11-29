# Il deposito di Xiaomi-OCR-0 per il catalogo del Mac: istruzioni brevi

> Scritte il 28 novembre 2026 (giro «chiusura, misure e correttore»), per la decisione 39 del maintainer (`docs/LAYER2_PRODUCT_DECISIONS.md`
> § 12.16): Xiaomi-OCR-0 resta provvisorio; il deposito per scaricarlo si fa dopo la trasmissione, con l'accesso fatto dal maintainer, che
> tiene per sé la chiave. Smette di essere provvisorio solo dopo il deposito e il giro del catalogo (passo 4). Qui solo i passi, in pochi
> minuti. Claude Code non chiede, non legge e non scrive la chiave in nessun file.

## Che cosa si deposita

I due file della conversione fatta il 28 novembre dai pesi ufficiali (scheda `xiaomi-research/Xiaomi-OCR-0`, revisione
`bbd8cf8d21f256b3644b44cb860f3a7cecb93c30`, licenza Apache 2.0, `model.safetensors` con impronta
`d4551e9f6127ac9e35cff7b4f7a72a90410e03e6c8676a36f0e2b7eaeb5d5348`) col convertitore ufficiale di llama.cpp al tag del motore dell'app
(`b11429`, commit `d81235049384534c167caea52b85a694f6103d14`):

| file | byte | SHA-256 | ruolo |
|---|---|---|---|
| `Xiaomi-OCR-0-Q8_0.gguf` | 833.592.480 | `3bd7f5a2a98ccf3c40e454e05195f0167f1831f2cb511532fa437ebdbbe8d6b1` | pesi |
| `mmproj-Xiaomi-OCR-0-f16.gguf` | 204.987.264 | `3461266ad4e87325e92f72004fa7b6ce25421b689c6847b0a3829b43a18ef292` | proiettore |

Stanno nel laboratorio, in `~/Developer/scabopdf-mac-lab/giro_scansioni_ricerca_build_20261128/pesi/20261128_xiaomi_bbd8cf8d_llama-b11429/`,
insieme a `ORIGINE.txt` (come sono stati fatti) e alle impronte di partenza e d'arrivo. In tutto 1.038.579.744 byte, il numero che la voce del
catalogo dice già.

## I passi (maintainer: l'accesso; Claude Code: il resto)

1. **Il maintainer** apre l'accesso al servizio scelto per il deposito (per esempio un deposito di modelli del progetto su Hugging Face) dal
   Terminale con il suo comando di accesso, scrivendo lui la chiave quando la chiede: serve l'accesso dal Terminale, perché il passo 2 lo fa
   Claude Code da lì (un accesso aperto solo sul sito non basta; in quel caso il maintainer fa sul sito anche il passo 2). La chiave resta
   sua: non va in nessun file del repo né del laboratorio, e non va detta a Claude Code.
2. **Claude Code**, con l'accesso già aperto dal maintainer, crea il deposito pubblico (nome proposto: `scabopdf/Xiaomi-OCR-0-GGUF`, da
   decidere), con la licenza Apache 2.0 dell'originale (il file `LICENSE` dell'originale copiato nel deposito, e il `NOTICE` se l'originale
   ne ha uno) e una scheda breve che dice da dove vengono i file (le righe di `ORIGINE.txt`), poi
   carica i due file. Subito dopo li riscarica in una cartella nuova del laboratorio e ne confronta le impronte con la tabella qui sopra:
   devono essere identiche al carattere.
3. **Il maintainer** chiude l'accesso (o revoca la chiave, se ne ha creata una apposta).
4. **Claude Code**, in un giro con le sue reti: nella voce `xiaomi-ocr-0` di
   `app/macos/ScaboMac/Sources/ScaboMacKit/Resources/catalogo.json` aggiunge il blocco `scaricamento` (deposito, revisione del commit del
   deposito, i due file con indirizzo fissato a quella revisione, byte, SHA-256 e ruolo, come la voce di GLM) e toglie `provvisoria`; poi
   la prova del pannello dei modelli (scaricamento, verifica dell'impronta, lettura di una pagina), le reti del Mac e la build, solo col
   via del maintainer per il caricamento.

## Prima di offrirlo (dal referto del giro del 28 novembre)

Il difetto da curare o almeno da dire: sulle pagine d'indice Xiaomi legge come note molte righe brevi (52 false note su due pagine del
banco). La frase per la schermata della scansione proposta allora: «più veloce di GLM, circa otto secondi a pagina; perde meno parole, ma
sulle pagine d'indice può leggere come note le righe brevi; chiede circa 4 gigabyte di memoria libera» (la soglia rivista dalla decisione
40 sui picchi misurati: 2,2 GB residenti su 41 pagine; su 60 pagine di un libro 2,5 GB, e il picco cresce con le pagine: BANCO_OCR § 49).
