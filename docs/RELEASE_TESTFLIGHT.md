# Pubblicazione su TestFlight — iPad e Mac

ScaboPDF ha **due piattaforme nello stesso record App Store** (`com.scabo.scabopdf`, acquisto universale): l'app dell'iPad
(e dell'iPhone) e ScaboPDF per Mac. Ciascuna ha la sua corsia `fastlane`, la sua serie di numeri di build e il suo file di note
per i tester; chiavi, record, gruppo dei tester e lezioni sui caricamenti sono in comune. Il documento ha tre parti: **la parte
comune** (da leggere sempre), **la parte iPad**, **la parte Mac**. Il caricamento su TestFlight si fa solo quando il maintainer lo
chiede o lo conferma, ogni volta (`CLAUDE.md`, «Commit & push workflow»).

**Stato delle build** (da aggiornare a ogni caricamento, insieme alla riga di stato del CARRYOVER):
**iPad** — ultima build **83** (2027-01-01, commit `aaf2be38`; solo tester interni), prossima **84**. **Mac** — ultima build **19** (2027-01-01,
commit `aaf2be38`; solo tester interni), prossima **20**. Tutte e due VALID, IN_BETA_TESTING (campo, 2027-01-01 alle 23:47; il gruppo interno riceve
tutte le build); scadono dopo novanta giorni, verso il 1° aprile 2027 (dedotto). **Agli esterni** le ultime sono la **79** dell'iPad e la **15** del Mac
(2026-12-23, commit `275d784`; revisione beta approvata, campo, 2026-12-23 alle 21:33 e alle 21:38), che scadono verso il 23 marzo 2027 (dedotto). Nel gruppo
esterno «ScaboPDF Prova esterna» ci sono anche la 73 dell'iPad (2026-12-20, commit `93e012e`; scade verso il 20 marzo 2027, dedotto) e la 2 del
Mac (2026-11-18, commit `d4d4d60`; scade il 16 febbraio 2027). Quel gruppo oggi non ha tester, e il suo link pubblico è acceso (campo): come una
build approvata arriva davvero agli esterni è nella parte del Mac, «La prova esterna».
*[Fino al 21 novembre questa riga diceva ancora «ultima 1, prossima 2» per il Mac: una svista del giro della build 2, corretta.]*

> Storia del metodo: una versione molto vecchia di questa nota ipotizzava «Xcode GUI Archive→Distribute»; era sbagliata. Il
> metodo reale, verificato eseguendolo il 2026-06-22 (build 6 dell'iPad), è la corsia `fastlane` dalla riga di comando: firma via
> **match**, costruzione, caricamento con la **chiave API di App Store Connect**; nessun login con ID Apple, nessun clic in Xcode.
> Il 2026-11-14 il documento è stato riordinato in parte comune, iPad e Mac (giro «corsie e memoria»): i contenuti sono gli stessi
> di prima, spostati, salvo dove una riga *[fra parentesi quadre]* dice che cosa è cambiato.

---

# Parte comune

## Il record unico

- **Un'app sola per App Store Connect:** identificativo `com.scabo.scabopdf`, squadra `D2KQYQ8YU8`, versione 1.0 su entrambe le
  piattaforme, acquisto universale (`LAYER2_PRODUCT_DECISIONS.md` § 12.16, decisione 15). Piattaforme del record: **IOS** e
  **MAC_OS**; la piattaforma macOS è stata aggiunta il 2026-11-12 con l'API (parte Mac, «Errori noti e lezioni») e, dopo il primo
  caricamento di una build del Mac, non si toglie più.
- **Sistema minimo: 26 per iPhone, iPad e Mac**, dalla build 70 dell'iPad e dalla build 7 del Mac (LAYER2 § 12.16, decisione 43, attuata il
  9 dicembre 2026 nel giro «build 7 del Mac e 70 dell'iPad»; prima iOS 15 e macOS 14). Nell'archivio dell'iPad `MinimumOSVersion` viene da
  `IPHONEOS_DEPLOYMENT_TARGET = 26.0` del progetto; nel pacchetto del Mac `LSMinimumSystemVersion` è 26.0 nell'app e nel servizio di
  scaricamento (`app/macos/ScaboMac/scripts/Info.plist`, `ScaboMacScaricatore-Info.plist`). Un dispositivo con un sistema più vecchio non può
  installare queste build; come lo mostra TestFlight non è verificato (i dispositivi del maintainer hanno il 27).
- **Due serie di numeri di build, distinte** (App Store Connect Help, acquisto universale: le app degli altri sistemi «may each
  have different version numbers and build strings than the iOS app»). La corsia dell'iPad conta solo le build iOS
  (`latest_testflight_build_number` senza piattaforma; campo, 2026-11-13, dopo la build 1 del Mac: «Latest upload for version 1.0
  on ios platform is build: 66»); quella del Mac chiede la sua serie con `platform: "osx"`. Lo stesso numero può quindi esistere
  sulle due piattaforme (c'è una build «1» anche dell'iPad): **ogni interrogazione di App Store Connect va filtrata per
  piattaforma.**

## La regola fissa di ogni caricamento (dal 2026-11-14)

1. **Si dichiara la piattaforma all'inizio.** Una corsa carica una piattaforma sola; il caricamento, il suo diario e il messaggio
   del giro cominciano con «Caricamento per iPad, build N» oppure «Caricamento per Mac, build N». Le corsie lo stampano da sé.
2. **Prima dell'invio si verifica l'archivio:** piattaforma, identificativo, versione, numero di build e commit d'origine. Lo fanno
   le corsie, fra la costruzione e il caricamento, e si fermano col motivo («caricamento fermato prima dell'invio: …») se qualcosa
   non torna. iPad: `app/ios/fastlane/carta_archivio.rb` (albero di lavoro pulito alla partenza, Info.plist dentro l'IPA, HEAD
   invariato). Mac: `app/macos/ScaboMac/fastlane/identita_pacchetto.rb` (identità del pacchetto contro lo HEAD attuale, file
   Distribution dentro il pacchetto). Prove senza costruire né caricare: `ruby app/ios/fastlane/prove/test_carta_archivio.rb` e
   `ruby app/macos/ScaboMac/fastlane/prove/test_identita_pacchetto.rb`. Conseguenza: **le note per i tester si committano prima di
   lanciare la corsia**, e durante la corsa non si committa.
3. **Dopo l'invio si verifica con l'API** (sola lettura, filtrata per piattaforma) che la build sia comparsa **sulla piattaforma
   giusta** e che **l'ultima build dell'altra piattaforma non sia cambiata**. Strumento: lo script di laboratorio
   `~/Developer/scabopdf-mac-lab/lettura_mac/mac_testflight/strumenti/asc_build_mac.rb <numero_mac> <COSA_TESTARE.txt del Mac>
   <numero_ipad>` (senza `imposta` non scrive nulla; mostra per ciascuna piattaforma numero, versione, elaborazione, stato dei
   tester e «Cosa testare»), lanciato come sotto («Interrogare App Store Connect»). Il conteggio dopo il caricamento si scrive
   nel diario del giro: ultima dell'iPad, ultima del Mac.
4. **Riga di stato:** a ogni caricamento si aggiornano lo «Stato delle build» qui sopra e la riga di stato del CARRYOVER, sempre con
   l'ultima build e la prossima **per ciascuna piattaforma**.
5. **Quando una build porta una cura della lettura** (dal 2026-12-23): sale `ProcessingChain.cureLevel` al numero della build dell'iPad, si
   aggiunge la voce con le sue parole in `CureOffer.cures` e **una riga in `CureOffer.macCureLevels` con la prossima build del Mac e quel
   livello** (ScaboChain). Da lì il Mac sa a quali libri già importati offrirla; `CureOfferTests` resta rossa finché la riga manca. Se poi quella
   build del Mac esce con un altro numero, la riga si corregge nello stesso giro.

## Strumenti, segreti e chiavi sulla macchina (riusare, non ricreare)

- **fastlane**: gem **2.236.1**, eseguibile in `/opt/homebrew/lib/ruby/gems/4.0.0/bin/fastlane`
  (NON nel PATH di default → vedi sotto). `bundle` è in `/opt/homebrew/bin`.
- **xcpretty**: il formatter che `gym` usa di default. Deve essere **trovabile nel PATH**. Se
  manca: `gem install xcpretty` (installa in `/opt/homebrew/lib/ruby/gems/4.0.0/bin`). Il sintomo
  se non è nel PATH è `sh: xcpretty: command not found` e il build fallisce per `pipefail`.
- **Segreti**: tutti in **`/Users/lucascabini/Developer/private_keys/scabo_deploy.env`** (file
  `export KEY=...`, fuori dal repo, mai committato). Definisce: `APP_IDENTIFIER`, `APPLE_TEAM_ID`,
  `APP_STORE_CONNECT_API_KEY_ID`, `APP_STORE_CONNECT_API_KEY_ISSUER_ID`,
  `APP_STORE_CONNECT_API_KEY_PATH`, `MATCH_PASSWORD`, `MATCH_GIT_URL`, `MATCH_READONLY`,
  `SCABO_BUILD_NUMBER`.
- **Chiave API ASC**: `/Users/lucascabini/Developer/private_keys/AuthKey_MGW9GC97HV.p8`
  (key id `MGW9GC97HV`; issuer id nel file env).
- **match**: repo certificati **`github.com/Scabo03/scabopdf-certs`** (storage git, branch
  `master`), decifrato con `MATCH_PASSWORD`. Contiene il certificato di distribuzione, la `.p12`
  e il profilo **`match AppStore com.scabo.scabopdf`**. `MATCH_READONLY=true` → installa soltanto,
  non rigenera.
- **Certificato**: `Apple Distribution: Luca Scabini (D2KQYQ8YU8)`, **valido fino al 2027-05-30**.
- **App**: bundle `com.scabo.scabopdf`, team `D2KQYQ8YU8`, marketing version `1.0`.
- **Profili e certificati nel deposito di match:** iPad, profilo `match AppStore com.scabo.scabopdf`; Mac, profilo
  `match AppStore com.scabo.scabopdf macos` (tipo Mac App Store, stesso certificato Apple Distribution) e certificato
  «3rd Party Mac Developer Installer» per il pacchetto d'installazione. Nel portachiavi «login» i certificati con lo stesso nome
  «Apple Distribution: Luca Scabini» sono **tre**: si sceglie per impronta (lo script del Mac la prende dal certificato del
  profilo).
- **Ambiente comune a ogni comando delle corsie:** `export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer`; la cartella
  dei programmi delle gemme nel `PATH` (`/opt/homebrew/lib/ruby/gems/4.0.0/bin`: rende risolvibili `fastlane` e `xcpretty`);
  `set -a; . /Users/lucascabini/Developer/private_keys/scabo_deploy.env; set +a`; poi `unset` dei numeri di build forzati
  (`SCABO_BUILD_NUMBER` per l'iPad, `SCABOMAC_BUILD_NUMBER` per il Mac): Ruby tratta anche la stringa vuota come un valore.

## Il portachiavi: le chiavi di firma e le finestre a ogni firma

- **Il portachiavi: una finestra a ogni firma, e l'autorizzazione degli strumenti di Apple (dal 2026-11-14).** Ogni firma del pacchetto con
  la chiave del certificato del pacchetto apre la finestra del portachiavi di «productbuild», e il maintainer scrive la password di
  accesso (campo, 12-13 novembre 2026: cinque firme, cinque finestre; «Consenti sempre» non è rimasto). *Perché* (fonte: codice di
  match 2.236.1, `fastlane_core/keychain_importer.rb`): importando la chiave, match la dà già a `codesign`, `security`,
  `productbuild` e `productsign` (`security import -T …`), poi imposta la **lista di partizione** della chiave con
  `security set-key-partition-list -S apple-tool:,apple:,codesign: -s -k <password>`; senza la password del portachiavi questo
  secondo passo è fallito («Could not configure imported keychain item… to prevent UI permission popup»). La lista di partizione
  è il controllo in più che limita l'uso della chiave secondo la firma del programma; per cambiarla serve la password del
  portachiavi, e perché `codesign` usi la chiave vi deve stare `apple:` (fonte: `man security`, `set-key-partition-list`, sul Mac;
  Apple DTS nel forum degli sviluppatori, «Resolving errSecInternalComponent errors during code signing», thread 712005, che
  imposta la lista con un'etichetta e senza la password nel comando).
  **L'istruzione per il maintainer, da fare da sé una volta sola**, nel Terminale (app Terminale; con VoiceOver: incolla la riga e
  premi Invio):

  ```sh
  security set-key-partition-list -S apple-tool:,apple:,codesign: -s -l "Imported Private Key" ~/Library/Keychains/login.keychain-db >/dev/null && echo FATTO
  ```

  Il comando chiede la password di accesso del Mac (quella del portachiavi «login») da sé: la si scrive alla richiesta, il Terminale
  non mostra né legge nulla mentre si scrive, poi Invio; alla fine VoiceOver legge «FATTO». Se invece della richiesta nel Terminale
  compare una finestra di sistema, è la stessa password (non verificato quale delle due compare: Code non l'ha eseguito). La
  password non sta mai nel comando; l'uscita normale va scartata (`>/dev/null`), come fa match, perché elenca gli attributi delle
  chiavi. **Che cosa autorizza:** i programmi di Apple già nella lista d'accesso delle chiavi (`codesign`, `productbuild`, `productsign`
  e `security`, che match vi ha messo all'importazione; `xcodebuild` firma passando da `codesign`) a usarle senza chiedere, con le quattro chiavi private dette «Imported Private Key» del portachiavi «login», che sono esattamente le tre di
  «Apple Distribution» e quella del «3rd Party Mac Developer Installer» (campo, 14 novembre: chiavi pubbliche dei certificati
  confrontate con le chiavi, in sola lettura); è ciò che match avrebbe fatto con la password, ristretto a quelle quattro. **Che cosa
  no:** nessun programma di terzi, nessun'altra chiave (la chiave «Apple Development» e le altre restano com'erano), nessuna password
  né elemento del portachiavi di iCloud, nessun cambio di password; il comando non esporta nulla (non è verificato che, dopo,
  un'esportazione con `security export` chieda ancora conferma). Il prezzo: un programma che
  gira col tuo utente può far firmare `codesign` con quelle chiavi senza che compaia la finestra. Se in futuro si importa un'altra
  chiave con match, avrà la stessa etichetta: il comando si ripete. L'alternativa in Accesso Portachiavi (la chiave del certificato
  del pacchetto, Ottieni informazioni, Controllo d'accesso) è sconsigliata con VoiceOver: le quattro chiavi si chiamano tutte «Imported
  Private Key», e quella giusta si raggiunge solo aprendo il certificato in «I miei certificati»; e non è accertato che basti senza la lista di partizione.
  Finché non è fatto: `valida` (una firma, una finestra), poi `beta` col riuso (nessuna firma). Dopo: la prima `valida` dice se le
  finestre sono sparite.
  *[Fino al 13 novembre questa voce diceva «sceglie Consenti sempre; da lì le firme non la chiedono più»: smentito sul campo. Fino al
  14 novembre proponeva il comando `security set-key-partition-list -S apple-tool:,apple: -s` per tutte le chiavi di firma: ristretto
  alle quattro chiavi della corsia e allineato alla lista che usa match.]*

## Il gruppo dei tester

Il gruppo interno **«ScaboPDF Sperimentazione»** riceve ogni build, dell'iPad e del Mac. Sull'iPad la build si installa dall'app
TestFlight; sul Mac dall'app TestFlight del Mac, con lo stesso ID Apple del tester. Se l'iPad chiede la «Modalità sviluppo», è una
build installata da Xcode rimasta sul dispositivo (firma di sviluppo, stesso identificativo), non la build di TestFlight: si toglie
l'app e la si installa da TestFlight (2026-07-09). Un tester vede le build solo se l'ID Apple con cui è collegato è quello iscritto
nel gruppo.

## Dopo il caricamento: la lezione della build 55 e l'errore del file di ripresa

- **Con «UPLOAD SUCCEEDED» e un Delivery UUID, la build di solito c'è, anche se la corsia esce con un errore.** Non si rilancia
  alla cieca (rilanciare darebbe un numero nuovo, o un rifiuto per numero già usato): si controlla con l'API in sola lettura e si
  completa il solo passo mancante (di solito «Cosa testare»). Origine: build 55 (tre errori 500 di App Store Connect) e build 36.
- **L'errore del file di ripresa** (Xcode 27.2; build 62-70 dell'iPad e 1-7 del Mac): subito dopo «UPLOAD SUCCEEDED» il caricatore
  dava «Failed to create URL for 'CDUploaderStateInfoResumeFilePath'. The file doesn't exist» e la corsia usciva con exit 1 prima
  dell'elaborazione e delle note. **Dalla 71 dell'iPad e dalla 8 del Mac (15 dicembre 2026) non è più comparso**: la corsia aspetta
  l'elaborazione, imposta «Cosa testare», dà la build ai tester interni ed esce con exit 0. Se torna, si completa a mano: aspettare
  qualche minuto, verificare la build (VALID), impostare il solo «Cosa testare» (it) col testo del file delle note, rileggerlo
  identico. Script di laboratorio: iPad
  `~/Developer/scabopdf-gen-lab/studio_mirato/build62/asc_imposta_note.rb <numero> <COSA_TESTARE.txt>`; Mac `asc_build_mac.rb …
  imposta` (sopra). *[Gli script dell'iPad cercano la build per numero senza piattaforma: finché i numeri dell'iPad (67 e oltre) non
  coincidono con quelli del Mac non sbagliano, ma la verifica della regola fissa usa `asc_build_mac.rb`, che filtra.]*
- **Un accordo mancante blocca tutto** («A required agreement is missing or has expired», build 45): lo accetta il titolare
  dell'account sul sito; poi si rilancia la corsia.

## I `log stream` orfani

Durante esportazione e caricamento nascono processi `/usr/bin/log stream … subsystem == "com.apple.network"` (padre launchd, su
«Xcode» e su «altool») che restano vivi. Prima e dopo ogni corsa: `pgrep -fl "^/usr/bin/log stream"`; si fermano **per PID** solo
quelli nati durante la corsa; quelli di prima, non nati da comandi del giro, si lasciano stare.

## Interrogare App Store Connect

Con gli script di laboratorio in Spaceship, la gemma di fastlane e l'ambiente dei segreti caricato:
`GEM_HOME=/opt/homebrew/lib/ruby/gems/4.0.0 /opt/homebrew/opt/ruby/bin/ruby -e 'gem "fastlane"' -e 'load ARGV.shift' <script.rb>
<argomenti>` (il `ruby` semplice non trova la gemma). Non `fastlane run <azione>`: legge il file della chiave come JSON e fallisce.
Il segnale affidabile del numero è `latest_testflight_build_number` (con la piattaforma), non gli elenchi paginati delle build.

## Note per i tester («Cosa testare») — obbligatorie da build 47 (decisione permanente del maintainer, 2026-10-07)

Ogni build caricata su TestFlight porta le note per i tester nel campo «Cosa testare», in italiano piano. La lane `beta`
le legge da **`app/ios/fastlane/COSA_TESTARE.txt`** (file nel repo, riscritto a ogni build, ≤ 4.000 caratteri) e **si ferma
prima dell'archive se il file manca o è vuoto**: niente build muta. Le note finiscono nel campo «Cosa testare» della build
tramite `upload_to_testflight(changelog:)`, che per riuscirci deve **attendere il processing Apple** (qualche minuto:
`skip_waiting_for_build_processing: false`, controllo ogni 60 s); prima della 47 la lane non attendeva e il campo restava
vuoto, da riempire a mano. `fastlane note_tester` controlla e stampa le note senza caricare nulla. Struttura consigliata
delle note: che cosa è cambiato; su quali libri si sente; a quali libri arriva l'offerta «Lettura migliore disponibile», che
tiene le annotazioni; che importare di nuovo lo stesso file apre «Libro già presente», e solo «Importa come copia a parte» fa
una copia senza annotazioni.

Il file è uno per piattaforma: iPad `app/ios/fastlane/COSA_TESTARE.txt`, Mac `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt`;
la prova senza caricare è `fastlane note_tester` (iPad) o `fastlane mac note_tester` (Mac). Si scrive e si committa prima di
lanciare la corsia (regola fissa, punto 2).

## Il certificato in scadenza

Nessuno, di norma: l'autenticazione è la **chiave API** (non Apple ID), già su disco. Serve solo
che cert (in scadenza 2027) e repo `scabopdf-certs` restino accessibili. Se il certificato scadrà,
rigenerare con `MATCH_READONLY=false fastlane beta` (richiede accesso in scrittura al repo certs).
Vale per entrambe le piattaforme: il certificato Apple Distribution è lo stesso nei due profili (scade il 2027-05-30); il
certificato del pacchetto del Mac si rigenera con la corsia del Mac (`MATCH_READONLY=false fastlane mac setup_signing`), tenendo
presente il gotcha di match della parte Mac.

---

# Parte iPad

## La corsia dell'iPad: `fastlane beta`, da `app/ios`

La corsia fa tutto in una corsa: commit di partenza con albero pulito (prima di tutto), note per i tester (si ferma se mancano),
firma via match in sola lettura, numero di build, archivio ed esportazione via `gym` dal solo `ScaboPDF.xcodeproj`, carta
d'identità dell'archivio, caricamento con altool e la chiave API, attesa dell'elaborazione per scrivere «Cosa testare».
Prova storica: `app/ios/fastlane/report.xml` del 13 giugno registra il primo giro completo; il 2026-06-22 la stessa corsia ha
caricato la build 6 («UPLOAD SUCCEEDED with no errors»).

```sh
cd app/ios
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export PATH="/opt/homebrew/lib/ruby/gems/4.0.0/bin:$PATH"   # rende fastlane E xcpretty risolvibili
set -a; . /Users/lucascabini/Developer/private_keys/scabo_deploy.env; set +a
unset SCABO_BUILD_NUMBER    # IMPORTANTE: il valore nell'env è statico/vecchio; la lane,
                            # senza questa var, calcola "ultimo su TestFlight + 1"
fastlane beta
```

Esito atteso: `... upload_to_testflight ...` → `UPLOAD SUCCEEDED` → `fastlane.tools finished
successfully 🎉`. La build appare su App Store Connect dopo qualche minuto di processing Apple.

**Firma (dalla build 53).** Identità «Apple Distribution» e profilo `match AppStore com.scabo.scabopdf` stanno nel progetto,
sul solo bersaglio ScaboApp in Release e per i build su dispositivo (`[sdk=iphoneos*]`), con firma manuale; la lane passa
solo `CURRENT_PROJECT_VERSION` e `DEVELOPMENT_TEAM`. Prima stavano negli argomenti globali di xcodebuild, che toccano anche
il bundle di risorse del pacchetto `ScaboPageStructure` (il modello Core ML): un bundle di risorse non accetta profili e
l'archiviazione si fermava con «does not support provisioning profiles» (commit `dc2305f`).

## Numero di build dell'iPad (prossima: 84)

- La lane usa `ENV["SCABO_BUILD_NUMBER"]` **se presente** (anche stringa vuota = valore!), altrimenti
  `latest_testflight_build_number + 1`. Per questo si fa `unset SCABO_BUILD_NUMBER` (auto-calcolo).
- Con le build del Mac nello stesso record la corsia dell'iPad conta ancora solo le sue: `latest_testflight_build_number` senza
  piattaforma vale per iOS (campo, 2026-11-13, dopo la build 1 del Mac: «Latest upload for version 1.0 on ios platform is build:
  66»). La corsia del Mac chiede la sua serie con `platform: "osx"` (parte Mac).
- La lane passa `CURRENT_PROJECT_VERSION=<n>` come `xcarg`, quindi **sovrascrive** il valore nel
  `project.pbxproj`. Il valore committato (allineato a 7 il 2026-06-22, commit `a6760dd`) è solo
  cosmetico/coerenza.

## Controlli prima e dopo il caricamento (iPad)

- **Prima:** note committate (`fastlane note_tester`, exit 0), albero pulito, `pgrep` dei `log stream`. La corsia stessa rifiuta
  un albero non pulito e, prima dell'invio, stampa la carta d'identità dell'archivio (piattaforma iphoneos, identificativo,
  versione, build, commit d'origine).
- **Dopo:** regola fissa, punto 3 (build dell'iPad comparsa e VALID, ultima del Mac invariata); «Cosa testare» identico al file;
  `log stream` nati durante la corsa fermati per PID. Per cercare un testo nel binario dell'app si usa `strings -a` prima di
  cercare: `grep -F` diretto sul binario Mach-O non trova nulla (build 64).

## Errori noti e lezioni (iPad)

- `sh: xcpretty: command not found` e build fallita per `pipefail`: `xcpretty` non è nel `PATH` (sopra, ambiente comune); se manca,
  `gem install xcpretty`.
- `SCABO_BUILD_NUMBER` nel file dei segreti è statico e vecchio: senza `unset` la corsia lo userebbe al posto di «ultima + 1».
- L'errore del file di ripresa, se compare già a `latest_testflight_build_number`, ferma la corsia prima dell'archivio; con
  `SCABO_BUILD_NUMBER` impostato si può almeno verificare l'archivio (build 62).
- L'assenza di un commit «chore(release): build number N» non vuol dire «non caricata»: la corsia passa il numero come `xcarg` al
  momento del caricamento (build 9-11). Fa fede la storia qui sotto.

## Storia delle build dell'iPad

Le voci sono quelle di prima del riordino, nello stesso testo: prima le build 2-37 in ordine crescente, poi la nota sullo stato
dei rami del 2026-07-09, poi le build dalla più recente alla 46 in ordine decrescente. Le build 38-45 non avevano una voce qui: la riga
seguente le riassume dalla memoria di lavoro di quei giri *[aggiunta il 2026-11-14]*.

- Storia: build 2–5 il 2026-06-13; build 6 il 2026-06-22; **build 7 il 2026-06-22** (tre fix del
  primo collaudo d'orecchio); **build 8 il 2026-06-23** (memory refresh note differite §7.4/7.5 +
  strato segnali acustici earcon); **build 9 il 2026-06-24** (plugin Raffaello Cortina: sotto-titoli
  di sezione maiuscoli → HEADING_4, confine di scarico note; Generic invariato — vedi
  `docs/CARRYOVER.md` § STATO 2026-06-24); **build 10 il 2026-06-24** (furniture per le
  testatine correnti di capitolo nel Generic: la riga più in alto, ancorata, ricorrente su
  ≥3 pagine è rimossa anche sotto il 15% — toglie la fetta più grossa del rumore "Nota."
  falso su tutti i volumi, zero falsi positivi sul corpo, apparato/v23 invariati);
  **build 11 il 2026-06-25** (mattone 2 — continuità del corpo attraverso le pagine:
  de-sillabazione + nota tenuta fuori dalla frase, commit `9487c8b`); **build 12 il 2026-06-25**
  (mattone 3 — coda di parola spezzata classificata NOTE ricucita, commit `b7b5300`);
  **build 13 il 2026-06-26** (consolidamento tronco: i 3 mattoni + le 2 famiglie pulite
  SOMMARIO→CHAPTER_SUMMARY e struttura→HEADING, commit `c0561e8`); **build 14 il 2026-06-28**
  (focus v13: titoli di capitolo+paragrafo via taglia+struttura gated `isEstrattoChrome`,
  commit `50f23a6`; + apparato denso — ricucitura note per identità cross-page/same-page +
  reclassify testatina corrente, falsi-"Nota." 240→52 con anti-fusione 0, commit `2bd48b1`;
  `UPLOAD SUCCEEDED`, Delivery UUID `92dc26b4-3d56-48c8-b220-8320457476b3`).
- **Build 15 il 2026-06-28** (prima sessione UI del Layer 2: Home a tab con Recenti +
  Workspaces, libreria archivio/collocazioni a tre livelli, memoria dello stato fra
  sessioni, riapertura del documento al punto di lettura; persistenza via `LibraryStore`
  in ScaboCore + cache contenuto; commit `7cce6a2`, Delivery UUID
  `1bd3acdf-edaa-4884-b8d2-03bdfd6bd9be`).
- **Build 16 il 2026-06-28** (reader: primo tentativo di riaggancio VoiceOver diretto al
  segmento — poi SUPERATO in build 17 — + indicatore di pagina in toolbar, commit
  `928121d`, Delivery UUID `864a8f16-11a9-490b-b7c9-01f0ede3d427`).
- **Build 17 il 2026-06-28** (reader: indicatore di pagina a DUE BOX separati visualizzazione
  + file originale, **ancora VoiceOver al tasto Indietro** alla riattivazione — scelta
  definitiva dopo il collaudo che ha escluso il ritorno diretto — e "Rimuovi dai recenti"
  come operazione di sola lista; commit `fc70147`, Delivery UUID
  `c921b624-839b-4455-8d9a-4f1754acb4e3`).
- **Build 18 il 2026-06-28** (primo ramo DeJure on-device gated sulla porta Aspose + Letter +
  piè "Pagina N di M": foglia furniture timbro+banner `c84620e`, split del suffisso-timbro
  colophon `708847c`; + layout **Dottrina Inline** con piazzamento tutto-inline § 10.2 e
  **selettore di Layout** in toolbar; commit `69e114f`, Delivery UUID
  `4e5699f4-65be-4681-9e29-34f86bb7da63`).
- **Build 19 il 2026-06-29** (recupero delle note della dottrina DeJure: separazione della
  zona-note via etichetta "Note:" + aggancio per-articolo delle endnote; v07 96/98 note
  piazzate al richiamo, v08 ~455/468; Dottrina Inline si abilita su quei volumi; commit
  `d32bccf`, Delivery UUID `ff07b1be-034b-4e5c-be2c-f8f50934de2b`).
- **Build 20 il 2026-06-30** (Layout **Consultazione Rapida** §8: vista nativa ad albero collassabile
  a 5 livelli + chiusura del modulo codici; commit `50c05b2`).
- **Build 21-23 (saga crash apertura → memoria), 2026-06-30/07-01** (numeri↔commit ricostruiti dai
  commit; build 20 confermata da `docs/CARRYOVER.md`): la build 20 crashava all'apertura → **21**
  cache retrocompatibile, niente rielaborazione forzata (`b81b508`); crash secco + stato di
  presentazione instabile → **22** avvio sempre su Home + apertura robusta (`e4069e3`); il **Codice
  civile** (2697 pp → ~47k segmenti = ~47k UILabel vivi, picco ~865 MB) espelleva l'app → **23**
  apertura alleggerita a **granularità grossa** gated >1500 pp (`9ee43de`, −~40% sul picco). Tampone,
  non struttura: la radice memoria resta aperta.
- **Build 24 il 2026-07-01** (**segnalibri + tag** §5 end-to-end: azioni VoiceOver, finestra di
  creazione, finestra Segnalibri del documento con filtro-tag, schermata Tag globali dalla Home con
  vista per-tag cross-libreria; modello dati in ScaboCore sullo store esistente, campi additivi
  opzionali → nessun reset librerie; commit `5d122bb`, Delivery UUID
  `e26cfa6b-234d-4bd0-b33a-b1d7217ac24e`).
- **Build 25 il 2026-07-02** (**long press** per creare segnalibro — accesso non-VoiceOver, §5.7 — +
  **sottolineature** §6 versione ridotta solo-visive/solo-vedenti: modello a intervalli di parole,
  menù dal long press, finestra di selezione a due fasi tap-only, resa via `attributedText` con
  `accessibilityLabel` invariato; due commit `8517ff1` + `1411c1a`, Delivery UUID
  `2bc33f0a-4bfd-4729-ac18-ae15184b8959`. È 25 e non 24 per l'auto-incremento della lane: 24 era
  già occupata).
- **Build 26 il 2026-07-02** (**split screen** §11 iPad: due reading view affiancate, tre regimi di
  parallelizzazione, linea di divisione, 6 container di accessibilità; **branch `feature/split-screen`**
  commit `3f436fc`, Delivery UUID `bb258d39-fca1-46ef-abda-b2414abdeadb`). **PARCHEGGIATO** — fragile
  sul tetto di memoria (due reading view vive); da riprendere nel lavoro su peso/rendering.
- **Build 27 il 2026-07-02** (fix persistenza/focus: il **salto al segnalibro ora ATTERRA** — scroll
  VoiceOver-indipendente — + ripristino della posizione dopo interruzione di sistema, snapshot su
  `willResignActive`; **branch `fix/reading-focus-restore`** commit `7d2583f`, Delivery UUID
  `25956743-ea7e-472b-9f03-a46ac0168372`).
- **Build 28 il 2026-07-02** (finestra di protezione event-hooked contro il salvataggio di posizione
  **0 spurio** del reset VoiceOver; commit `de3c172`, Delivery UUID
  `3f0c216f-22d8-4e85-ac27-5e295186dce9`).
- **Build 29 il 2026-07-02** (**ancora di posizione immune al reset** — `stickyReadingPosition`, non
  più lettura live post-reset — alla riaccensione di VoiceOver; commit `5ee3d2b`, Delivery UUID
  `f1c00236-f8de-4a3b-aeba-230eaeacb8cb`). Il bug **toggle VoiceOver in-place** resta **accantonato**
  (diagnosi definitiva in `docs/CARRYOVER.md` e `docs/NOTES_BINDING.md` §12).
- **Arco peso di memoria/rendering — build ~30-34, 2026-07-05/08.** Il "fronte aperto" delle build
  24-29 (render di ~47k elementi VoiceOver vivi) è stato **chiuso**: reading view verticale nativa a
  **finestra scorrevole** che ricicla le celle (`72c3a8a`), celle a piena larghezza + ordine di
  lettura sul contenuto reale (`4a134e8`), **estrazione a flusso** per i volumi enormi (`5aef936`),
  **navigazione per intestazioni** sulla finestra via rotore su misura per-livello (`2cf7705`,
  `4319750`), **cache delle altezze** per il salto lungo e il primo scroll fluido sui giganti
  (`86a3cc7`). Cleanup finale dello **split** nel mondo a finestra: la posizione di ciascuna metà
  torna a persistere §11.9 (`2260ed4`) = **build 34** (confermata su TestFlight, 2026-07-08). I
  numeri di build 30-33 ↔ commit sono **ricostruiti dai commit** (mappatura per-build e Delivery UUID
  non registrati in questa nota; build 34 confermata).
- **Import normativo AKN — build 35, 2026-07-09.** Swipe VoiceOver mai
  ostacolato — indicatore di scorrimento disattivato §2.2 (`c96dafe`); parser AKN Swift in ScaboCore,
  parità 13/13 sui baseline N-* (`28e241b`); rifinitura segmenti AKN, i tre attriti del gate
  (`fbf6ab2`); import + persistenza di prima classe — picker `.xml`, orchestratore parallelo
  `AknDocumentProcessor`, campo `ArchivedDocument.sourceKind` (`a99c3ba`). Percorso PDF/v13
  intatti (file nuovi, confluenza su `ScabopdfDocument`). **Numero confermato = 35**: al giro di
  enablement TestFlight del 2026-07-09 `latest_testflight_build_number` ha restituito 35 come ultima
  presente prima dell'upload — chiude la ricostruzione "~35" con il dato reale.
- **Enablement TestFlight (installazione senza Modalità sviluppo) — build 36 + 37, 2026-07-09.** Giro
  operativo di sola distribuzione (nessuna modifica di codice): confermato che la Modalità sviluppo
  serve solo alle build lanciate da Xcode e che una build TestFlight (firma di distribuzione) si
  installa come normale app, e verificata la configurazione picker/AKN (`[.pdf, .xml]`, `asCopy:true`,
  export compliance `ITSAppUsesNonExemptEncryption=false`). Entrambe le build da `fd264a1` (= import
  AKN + allineamento doc; **codice app identico alla 35**, delta solo-documentazione → binario di fatto
  equivalente). **Build 36** (`fastlane beta` #1): archive+export OK, upload con **500 transitorio di
  Apple** su `GET UPLOAD STATE (ASSET_DESCRIPTION)` (Delivery UUID `14942684-aa84-41e6-93fa-2c83d2c5c57c`)
  — il binario è però stato **accettato** (il retry ha poi calcolato 37 come successivo). **Build 37**
  (`fastlane beta` #2, retry): `UPLOAD SUCCEEDED with no errors`, Delivery UUID
  `a3263764-2c4e-4ad0-9064-0e8ecb085085`, `fastlane.tools finished successfully`. **La build da
  installare è la 37** (l'ultima, caricata pulita; la 36 può comparire su App Store Connect come
  duplicato di codice identico).
- **Stato branch corrente (verificato sui commit 2026-07-09).** `main` = `origin/main`, working tree
  pulito, **nessun branch di feature residuo** (né in locale né su `origin`): l'unica ref è `main`. Le
  sei feature-branch dell'arco peso/famiglie (`feat/streaming-extraction`,
  `feat/reading-vertical-collection`, `feat/heading-navigation`, `feat/giappichelli-photoshop-family-leaf`,
  `feat/lezioni-verso-header-furniture`, `feat/lezioni-section-bibliography-hold`) erano interamente
  contenute in `main` (0 commit avanti, `git branch --merged main` le elencava) e sono state
  **cancellate** (locale + `origin`) nel giro di manutenzione git del 2026-07-09, insieme al branch di
  pulizia `chore/igiene-ricognizione-2026-07-09` (mergiato in `main` in fast-forward prima della
  cancellazione). I branch `feature/split-screen` / `fix/reading-focus-restore` citati nelle build
  26-29 non esistevano già più. **Correzione di fatto:** una versione precedente di questa nota
  affermava «`main` è fermo a `1411c1a` = build 25, le build 26-29 vivono su branch non mergiati, il
  prossimo run produrrà 30» — era **stale/errata già alla scrittura** (i commit `3f436fc`/`7d2583f`/
  `de3c172`/`5ee3d2b` erano già in `main`, come dichiarava correttamente `CARRYOVER.md` nello stesso
  commit `f2cda73`).

- **Build 38-45 (2026-07-10 → 2026-10-05)** *[riassunto aggiunto il 2026-11-14]*: 38 (2026-07-10, `fb6cbad`) dimensione del testo
  dal vivo; 39 (2026-07-11, `102083f`/`4779d10`/`eea425c`, Delivery UUID `a793088d-ef51-49cb-9dd1-d9c46dd26d4e`) accessibilità
  visiva, caricata da un ramo di funzione; 40 (2026-07-13, `84f7348`/`58fe491`, Delivery UUID
  `534d09a3-aeea-4058-8eed-47a707675827`) comandi da tastiera, alternative ai gesti, lingua dichiarata, ramo sopra quello della 39;
  41 (2026-07-14, `7b56960`, Delivery UUID `acb7a1df-1ce2-486e-a9e1-d2ac6b3bacfc`) fusione dei titoli spezzati; 43 (2026-07-18,
  `f021f41`/`4588170`, Delivery UUID `2dc424a8-8cb2-413c-9904-697355b15e1d`) contatore delle pagine e titoli a rientro sporgente,
  formato della cache 5; 44 (2026-08-12, `68fde13`, Delivery UUID `c707a335-45e7-47ca-afbe-a1e7219d3d21`) codici a due colonne e
  falsi «Nota.»; 45 (2026-10-05, `8e47592`) titoli numerati, salto fra nota e testo, abbreviazioni, formato della cache 6,
  caricata al secondo tentativo dopo l'accordo accettato. I rami delle 39-41 sono stati poi fusi in main (CARRYOVER). Nessuna
  voce registrata per la 42.

- **Build 83 — 2027-01-01, commit `aaf2be38` di main (giro «la voce nei documenti inglesi e le note personali», decisioni 59-61 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.18, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio (`strumenti/build_83.sh`), con la verifica in sola lettura prima (iPad 82,
  Mac 18). `fastlane note_tester` exit 0; `fastlane beta` da main, exit 0: «Latest upload for version 1.0 on ios platform is build: 82», altool «UPLOAD SUCCEEDED
  with no errors» alle 23:36 (Delivery UUID nel registro della corsia); build data ai tester interni alle 23:39. Verifica con la chiave API: build 83 IOS 1.0, VALID,
  tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.302 caratteri; ultima build del Mac invariata (18). **Niente agli esterni.** I due `log stream` nati
  durante i caricamenti fermati per PID.
- **Build 82 — 2026-12-29, commit `98aeac0f` di main (giro «arretrati», decisioni 50 e 58 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.17, sezione 8).** Xcode
  27.3. Lanciata dallo script del laboratorio (`strumenti/build_82_18.sh`), con la verifica in sola lettura prima (iPad 81, Mac 17). `fastlane note_tester` exit 0;
  `fastlane beta` da main, exit 0: «Latest upload for version 1.0 on ios platform is build: 81», EXPORT SUCCEEDED alle 06:17, altool «UPLOAD SUCCEEDED with no
  errors» alle 06:20 (Delivery UUID nel registro della corsia); build data ai tester interni alle 06:26. Verifica con la chiave API: build 82 IOS 1.0, VALID,
  tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.449 caratteri; ultima build del Mac invariata (17). **Niente agli esterni.** I due `log stream` nati
  durante i caricamenti fermati per PID.
- **Build 81 — 2026-12-28, commit `3b5863d4` di main (giri 7, 6 e 3 del banco di banca e finanza, decisioni 44, 56 e 57 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.16, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio (`strumenti/build_81_17.sh`), con la verifica in sola lettura prima
  (iPad 80, Mac 16). `fastlane note_tester` exit 0; `fastlane beta` da main, exit 0: «Latest upload for version 1.0 on ios platform is build: 80», EXPORT
  SUCCEEDED alle 14:41, altool «UPLOAD SUCCEEDED with no errors» alle 14:43 (Delivery UUID nel registro della corsia); build data ai tester interni alle 14:46.
  Verifica con la chiave API: build 81 IOS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.669 caratteri; ultima build del Mac invariata
  (16). **Niente agli esterni**, per scelta del maintainer. I due `log stream` nati durante i caricamenti fermati per PID.
- **Build 80 — 2026-12-28, commit `2da152e4` di main (giri 1 e 2 del banco di banca e finanza, decisioni 55-57 in LAYER2 § 12.16; `docs/CARRYOVER.md`
  3.15, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio (`strumenti/build_80_16.sh`), con la verifica in sola lettura prima (iPad 79, Mac 15).
  `fastlane note_tester` exit 0; `fastlane beta` da main, exit 0: «Latest upload for version 1.0 on ios platform is build: 79», EXPORT SUCCEEDED alle 11:57,
  altool «UPLOAD SUCCEEDED with no errors» alle 11:59 (Delivery UUID nel registro della corsia); «Cosa testare» impostato e build data ai tester interni alle
  12:02. Verifica con la chiave API: build 80 IOS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.885 caratteri; ultima build del Mac
  invariata (15). **Niente agli esterni**, per scelta del maintainer. I due `log stream` nati durante i caricamenti fermati per PID.
- **Build 79 — 2026-12-23, commit `275d784` di main (giro «correzioni, residui e pulizia», decisione 54 in LAYER2 § 12.16; `docs/CARRYOVER.md`
  3.11, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio del giro (`strumenti/build_79_15.sh`), con la verifica in sola lettura prima
  (iPad 78, Mac 14). `fastlane note_tester` exit 0; `fastlane beta` da main: «Latest upload for version 1.0 on ios platform is build: 78», EXPORT
  SUCCEEDED alle 21:07, carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 79, commit d'origine
  `275d784`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 21:10 (Delivery UUID nel registro della corsia, nel laboratorio del
  giro); «Cosa testare» impostato e build data ai tester interni dalla corsia stessa alle 21:13, exit 0. Verifica con la chiave API filtrata per
  piattaforma: build 79 IOS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.864 caratteri; ultima build del Mac invariata (14).
  **Prova esterna** (`strumenti/esterni.sh`): note per la revisione beta, comuni a tutta l'app, riscritte uguali; build aggiunta al gruppo esterno
  «ScaboPDF Prova esterna» e mandata alla revisione beta: APPROVED subito, stato esterno BETA_APPROVED. Poi la distribuzione a mano
  (`strumenti/asc_distribuisci_esterni.rb IOS:79 avvisa`): risposta 201, stato invariato, col gruppo senza tester. I due `log stream` nati durante
  i caricamenti (su «Xcode» e su «altool») fermati per PID. Il codice dell'app è quello di `4be1c62`, su cui sono girate le reti (CARRYOVER,
  sezione 8): da lì a `275d784` cambia solo il CARRYOVER.
- **Build 78 — 2026-12-23, commit `9d5539e` di main (giro «manutenzione: i sei difetti e il nome», decisione 53 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.10, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio del giro (`strumenti/build_78_14.sh`), con la verifica
  in sola lettura prima (iPad 77, Mac 13). `fastlane note_tester` exit 0; `fastlane beta` da main: «Latest upload for version 1.0 on ios platform
  is build: 77», EXPORT SUCCEEDED alle 14:33, carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build
  78, commit d'origine `9d5539e`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 14:36 (Delivery UUID nel registro della corsia, nel
  laboratorio del giro); «Cosa testare» impostato e build data ai tester interni dalla corsia stessa alle 14:39, exit 0. Verifica con la chiave API
  filtrata per piattaforma: build 78 IOS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) di 1.962 caratteri, quanti il file senza il
  ritorno a capo finale; ultima build del Mac invariata (13). Solo tester interni. I due `log stream` nati durante i caricamenti (su «Xcode» e su
  «altool») fermati per PID. Il codice dell'app è quello di `7742275`, su cui sono girate le reti (CARRYOVER, sezione 8): da lì a `9d5539e` cambiano
  solo i documenti.
- **Build 77 — 2026-12-23, commit `97c6e6a` di main (giro «verifiche e rifiniture», decisione 52 in LAYER2 § 12.16 per le spiegazioni delle
  Impostazioni, § 2.5 per il punto di lettura; `docs/CARRYOVER.md` 3.9, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio
  del giro (`strumenti/build_77_13.sh`), con la verifica in sola lettura prima (iPad 76, Mac 12). `fastlane note_tester` exit 0; `fastlane beta` da main: «Latest upload for version 1.0 on ios platform is build: 76»,
  EXPORT SUCCEEDED alle 05:55, carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 77, commit
  d'origine `97c6e6a`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 05:58 (Delivery UUID nel registro della corsia, nel
  laboratorio del giro); «Cosa testare» impostato e build data ai tester interni dalla corsia stessa alle 06:01, exit 0. Verifica con la chiave API
  filtrata per piattaforma: build 77 IOS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.647 caratteri, quanti il file senza il
  ritorno a capo finale; ultima build del Mac invariata (12). Solo tester interni: la build non è data al gruppo esterno. I due `log stream` nati
  durante i caricamenti (su «Xcode» e su «altool») fermati per PID. Le reti, tutte, verdi sul codice `084e13d`, l'ultimo che cambia l'app: da lì a
  `97c6e6a` cambiano quattro file di prove del Mac (rifatte su `398e7c3` e `1a50d6a`), il passo nuovo della rete delle generazioni (`b3b8be9`,
  provato a parte), le note per i tester e i documenti.
- **Build 76 — 2026-12-22, commit `83d6ab0` di main (giro «overhaul grafico, terza tappa: l'Acido e le altre schermate», decisione 51 in
  LAYER2 § 12.16; `docs/CARRYOVER.md` 3.8, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio del giro
  (`strumenti/build_76_12.sh`), con la verifica in sola lettura prima (iPad 75, Mac 11). `fastlane note_tester` exit 0; `fastlane beta` da
  main: «Latest upload for version 1.0 on ios platform is build: 75», EXPORT SUCCEEDED alle 04:59, carta d'identità dell'archivio prima
  dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 76, commit d'origine `83d6ab0`, albero pulito), altool «UPLOAD SUCCEEDED
  with no errors» alle 05:02 (Delivery UUID nel registro della corsia, nel laboratorio del giro); «Cosa testare» impostato e build data ai
  tester interni dalla corsia stessa alle 05:05, exit 0. Verifica con la chiave API filtrata per piattaforma: build 76 IOS 1.0, VALID,
  tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.206 caratteri, quanti il file senza il ritorno a capo finale; ultima build del
  Mac invariata (11). Solo tester interni: la build non è data al gruppo esterno. I due `log stream` nati durante l'esportazione e il
  caricamento (su «Xcode» e su «altool») fermati per PID. Le reti, verdi, sul codice `169ef21`, l'ultimo che cambia l'app: da lì a
  `83d6ab0` solo documenti.
- **Build 75 — 2026-12-21, commit `6942453` di main (giro «overhaul grafico, seconda tappa: l'atmosfera Ambra e i temi sul Mac», decisione
  49 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.7, sezione 8).** Xcode 27.3. Lanciata dallo script del laboratorio del giro
  (`strumenti/build_75_11.sh`), con la verifica in sola lettura prima (iPad 74, Mac 10). `fastlane note_tester` exit 0; `fastlane beta` da
  main: «Latest upload for version 1.0 on ios platform is build: 74», EXPORT SUCCEEDED alle 23:47, carta d'identità dell'archivio prima
  dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 75, commit d'origine `6942453`, albero pulito), altool «UPLOAD SUCCEEDED
  with no errors» alle 23:51 (Delivery UUID nel registro della corsia, nel laboratorio del giro); «Cosa testare» impostato e build data ai
  tester interni dalla corsia stessa alle 23:54, exit 0. Verifica con la chiave API filtrata per piattaforma: build 75 IOS 1.0, VALID,
  tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.468 caratteri, quanti il file senza il ritorno a capo finale; ultima build del
  Mac invariata (10). Solo tester interni: la build non è data al gruppo esterno. I due `log stream` nati durante l'esportazione e il
  caricamento (su «Xcode» e su «altool») fermati per PID. Le reti, verdi, sul codice `47f9b23`, l'ultimo che cambia l'app: da lì a
  `6942453` cambiano solo il file di una prova d'interfaccia (rifatta verde sui quattro simulatori) e i documenti (`docs/CARRYOVER.md` 3.7,
  sezione 8).
- **Build 74 — 2026-12-21, commit `248bc27` di main (giro «overhaul grafico, prima tappa: l'atmosfera Elettrico», decisione 48 in LAYER2
  § 12.16; `docs/CARRYOVER.md` 3.6, sezione 8; dentro anche la manutenzione del 20 dicembre).** Xcode 27.3 (27C47). Lanciata dallo script
  del laboratorio del giro (`strumenti/build_74_10.sh`), con la verifica in sola lettura prima (iPad 73, Mac 9). `fastlane note_tester`
  exit 0; `fastlane beta` da main: «Latest upload for version 1.0 on ios platform is build: 73», EXPORT SUCCEEDED alle 03:00:30, carta
  d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 74, commit d'origine `248bc27`, albero
  pulito), altool «UPLOAD SUCCEEDED with no errors» alle 03:03:15 (Delivery UUID nel registro della corsia, nel laboratorio del giro);
  elaborazione finita alle 03:06:22, «Cosa testare» impostato e build distribuita ai tester interni dalla corsia stessa, exit 0. Verifica
  con la chiave API filtrata per piattaforma: build 74 IOS 1.0, VALID, caricata alle 03:04:07, tester interni IN_BETA_TESTING, «Cosa
  testare» (it) di 2.886 caratteri, quanti il file senza il ritorno a capo finale; ultima build del Mac invariata (9). Nell'IPA
  `MinimumOSVersion` 26.0, `CFBundleVersion` 74 (campo). Solo tester interni: la build non è data al gruppo esterno. dSYM e impronta
  dell'IPA nel laboratorio del giro (`uscite/20261221_build_74_10/`). Le reti, verdi, sul codice `66665d4` per iPhone e iPad (da cui
  `248bc27` non cambia il codice di iPhone e iPad) e su `e0e2c13` per il Mac: `docs/CARRYOVER.md` 3.6, sezione 8.
- **Build 73 — 2026-12-20, commit `93e012e` di main (giro «la guida, chiusura e test esterno», decisione 47 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.3, sezione 8).** Xcode 27.3 (27C47). `fastlane note_tester` exit 0; `fastlane beta` da main: «Latest upload for version
  1.0 on ios platform is build: 72», EXPORT SUCCEEDED alle 00:59:29, carta d'identità dell'archivio prima dell'invio (iphoneos,
  `com.scabo.scabopdf`, versione 1.0, build 73, commit d'origine `93e012e`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle
  01:02:01 (Delivery UUID nel registro della corsia, nel laboratorio del giro); elaborazione finita alle 01:05:09, «Cosa testare» impostato e build
  distribuita ai tester interni dalla corsia stessa, exit 0. Verifica con la chiave API filtrata per piattaforma: build 73 IOS 1.0, VALID,
  caricata alle 01:02:47, tester interni IN_BETA_TESTING, «Cosa testare» (it) di 2.292 caratteri, quelli del file; ultima build del Mac
  invariata (8). Nell'IPA `MinimumOSVersion` 26.0, `CFBundleVersion` 73 (campo). **Prova esterna**: note per la revisione beta riscritte
  (comuni a tutta l'app: prima iPad e iPhone, poi Mac, in italiano e in inglese; account di prova non obbligatorio), build aggiunta al
  gruppo esterno «ScaboPDF Prova esterna» e mandata alla revisione beta: invio APPROVED subito, stato esterno BETA_APPROVED alle 01:18
  (campo). Il «Cosa testare» è scritto per i tester esterni (che cos'è la guida con la voce, come si riapre dalle Impostazioni, due limiti
  noti). dSYM nel laboratorio del giro. Le reti, tutte verdi, sul codice `09b3260` (da cui `93e012e` cambia solo documenti):
  `docs/CARRYOVER.md` 3.3, sezione 8.
- **Build 72 — 2026-12-16, commit `719ac5e` di main (giro «la guida ha la precedenza su VoiceOver», decisione 47 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.2, sezione 8).** Xcode 27.2 (27B52). `fastlane note_tester` exit 0; `fastlane beta` da main: «Latest upload for version
  1.0 on ios platform is build: 71», EXPORT SUCCEEDED alle 05:39:58, carta d'identità dell'archivio prima dell'invio (iphoneos,
  `com.scabo.scabopdf`, versione 1.0, build 72, commit d'origine `719ac5e`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle
  05:41:29, Delivery UUID `1e5d72cc-df61-410a-a2c7-262a537142f6`; la corsia ha aspettato l'elaborazione, ha distribuito la build ai tester
  interni ed è uscita con exit 0 alle 05:44:37. Verifica con la chiave API filtrata per piattaforma: build 72 IOS 1.0, VALID, caricata alle
  05:42:21, tester interni IN_BETA_TESTING; ultima build del Mac invariata (8). Nell'IPA `MinimumOSVersion` 26.0, `CFBundleVersion` 72 (campo).
  Il «Cosa testare» è stato corretto subito dopo, senza rilanciare la corsia: il primo testo diceva la lettura confrontata sui 52 volumi con due
  versioni di iPadOS, una rete saltata in questo giro. I due `log stream` nati durante la corsia fermati per PID. dSYM nel laboratorio del giro.
  Reti fatte e saltate: `docs/CARRYOVER.md` 3.2, sezione 8; le correzioni dopo la sesta revisione non hanno avuto una revisione indipendente.

- **Build 71 — 2026-12-15, commit `8f6a4f3` di main (il codice dell'app da `5403cf4`; giro «tutorial guidato con voce»: la guida con la voce,
  decisione 47 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.1, sezione 8).** Xcode 27.2 (27B52). Note committate prima della corsia
  (`fastlane note_tester` exit 0, 2.716 caratteri col ritorno a capo finale). `fastlane beta` da main: «Latest upload for version 1.0 on ios
  platform is build: 70», `CURRENT_PROJECT_VERSION` 71, EXPORT SUCCEEDED alle 11:05:13, carta d'identità dell'archivio prima dell'invio
  (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 71, commit d'origine `8f6a4f3`, albero pulito), altool «UPLOAD SUCCEEDED with no errors»
  alle 11:09:26, Delivery UUID `866392dd-0036-4b95-9095-d81ede078cb5`. Questa volta nessun errore del file di ripresa: la corsia ha aspettato
  l'elaborazione (finita alle 11:20:50), ha impostato il «Cosa testare» e ha distribuito la build ai tester, poi è uscita con exit 0. Verifica
  con la chiave API filtrata per piattaforma: build 71 IOS 1.0, VALID, caricata alle 11:10:18, tester interni IN_BETA_TESTING, «Cosa testare»
  di 2.715 caratteri (il file senza il ritorno a capo finale); ultima build del Mac invariata (7) fino al caricamento della build 8, venuto
  subito dopo. Nell'IPA `MinimumOSVersion` 26.0, `CFBundleVersion` 71, le risorse della guida (133 file, 9.233.388 byte, di cui 127 frasi
  registrate) (campo). I due `log stream` nati durante le corsie (11:04 per Xcode, 11:23 per altool; prima nessuno) fermati per PID. dSYM
  copiati nel laboratorio del giro (`uscite/20261214_build_71_8/ScaboApp_71.app.dSYM.zip`). Nessun tester aggiunto; la build non è data al
  gruppo esterno. Reti e suite prima del caricamento: `docs/CARRYOVER.md` 3.1, sezione 8 (la lettura dei 52 volumi identica alla base
  `mds2`; una prova intermittente della guida sull'iPad con iOS 26.5, verde cinque volte su cinque rifatta); revisione indipendente pulita
  (ottava e nona).

- **Build 70 — 2026-12-09, commit `1d046fa` di main (il codice dell'app da `1196c4c`; giro «build 7 del Mac e 70 dell'iPad»: il testo chiaro su
  sfondo scuro si legge nei documenti in cui almeno un decimo dei caratteri è chiaro su uno sfondo non chiaro, con la frase nuova quando un PDF col
  testo non lascia niente da leggere, e la cura 70 nell'offerta di rielaborazione; il sistema minimo 26; LAYER2 § 12.16 decisioni 43-46 e § 12.13;
  `docs/CARRYOVER.md` STATO del 2026-12-09).** Xcode 27.2. Note committate prima della corsia (`fastlane note_tester` exit 0, 3.652 caratteri col
  ritorno a capo finale). `fastlane beta` da main: commit di partenza `1d046fa`, «Latest upload for version 1.0 on ios platform is build: 69»,
  `CURRENT_PROJECT_VERSION` 70, EXPORT SUCCEEDED alle 18:33:43, carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`,
  versione 1.0, build 70, commit d'origine `1d046fa`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 18:37:19, Delivery UUID
  `090bc3f3-2651-442a-b942-1b19cbe50439`; subito dopo l'errore del file di ripresa del caricatore, corsia uscita con exit 1 prima dell'elaborazione
  e delle note (atteso dalla build 62). Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 70 IOS 1.0, VALID, caricata alle
  18:38:09, cifratura dichiarata esente, scade il 9 marzo 2027; i dettagli beta della build, cioè lo stato dei tester interni ed esterni, non erano
  ancora creati da App Store Connect all'ultima lettura, alle 18:59, venti minuti dopo l'elaborazione, mentre per la 69 e per la 7 del Mac c'erano
  subito: che i tester interni vedano la 70 non è verificato; nessun errore segnalato), impostato il solo «Cosa testare» (it) col testo del file
  (`studio_mirato/build62/asc_imposta_note.rb`) e riletto: 3.651 caratteri, identico al file. Ultima build del Mac invariata (6) fino al caricamento
  della build 7, venuto subito dopo. Nell'IPA `MinimumOSVersion` 26.0 e `CFBundleVersion` 70 (campo). I due `log stream` nati durante le due corsie
  (18:33 per Xcode e 18:39 per altool) fermati per PID; i due che c'erano prima delle corsie (12039, di altool, di prima del giro, e 86172) sono spariti
  da sé durante la corsa. dSYM
  copiati nel laboratorio del giro (`uscite/20261209_build_70_7/ScaboApp_70.app.dSYM.zip`). Nessun tester aggiunto; la build non è data al gruppo
  esterno. Elenco delle cure dell'offerta (`ReprocessOffer.swift`): la cura 70, che i 55 libri misurati identici (i 52 volumi del banco e i tre
  documenti della rete delle cure mirate) non ricevono. Reti prima del caricamento (CARRYOVER 2.84): generazioni identiche al byte alla base `mds2`
  sulle due generazioni, con la cattura vera e le risorse visive (`tc1209c`) e sul codice finale senza ricattura (`tc1209d`); cure mirate verdi;
  parlato con la vista verde (192 su 192 al byte); suite sui quattro simulatori, 1.054 passate e 0 fallite; `validate.sh` 1.215 prove, tutto verde;
  sul codice dell'app di `1196c4c`, prove di unità dell'app e prove dell'offerta sull'iPad iOS 27, 0 fallite; revisione indipendente «si può fondere».
- **Build 69 — 2026-11-29, commit `27fcecb` di main (giro «chiusura, misure e correttore», parte 2: nella ricerca nella libreria il
  predefinito «prima la frase esatta», «Lo stesso articolo di sopra.» sulla riga esatta che ripete l'intestazione del salto, «Passi pertinenti:» sulla
  prima riga dei passi con l'annuncio breve, tutte le parole contate in una passata sola; LAYER2 § 12.16 decisioni 34-37; `docs/BANCO_EMBEDDING.md`
  § 14; `docs/CARRYOVER.md` STATO del 2026-11-29).** Xcode 27.2. `fastlane note_tester` exit 0 (2.365 caratteri). `fastlane beta` da main: commit di
  partenza `27fcecb`, «Latest upload for version 1.0 on ios platform is build: 68», `CURRENT_PROJECT_VERSION` 69, EXPORT SUCCEEDED alle 02:44:07,
  carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 69, commit d'origine `27fcecb`, albero pulito),
  altool «UPLOAD SUCCEEDED with no errors» alle 02:46:29, Delivery UUID `c899f926-b605-4cd9-ac73-455c385ddf9e`; subito dopo l'errore del file di ripresa
  del caricatore, corsia uscita con exit 1 prima dell'elaborazione e delle note (atteso dalla build 62). Nessun rilancio: verifica con la chiave API
  filtrata per piattaforma (build 69 IOS 1.0, VALID alle 02:51, tester interni IN_BETA_TESTING, esterni READY_FOR_BETA_SUBMISSION, cioè non data al
  gruppo esterno), impostato il solo «Cosa testare» (it) col testo di
  `app/ios/fastlane/COSA_TESTARE.txt` (`studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2.365 caratteri, identico al file. Ultima build del Mac
  invariata (5) fino al caricamento della build 6, venuto subito dopo. I due `log stream` nati durante le due corsie (02:43 e 02:48, uno per Xcode e uno
  per altool) fermati per PID. Nessun tester aggiunto. Elenco delle cure dell'offerta (`ReprocessOffer.swift`): invariato dalla build 68, nessun libro
  riceve l'offerta. Reti prima del caricamento, sul codice finale (`0e97857`, il codice dell'app identico a `27fcecb`): suite intera sull'iPad Pro 11
  (M5) iOS 27, 262 passati e 23 saltati, 0 falliti; `validate.sh` sull'iPhone 16 iOS 26.5, ScaboCore 1.158 e app 44, tutto verde; generazioni iOS 27
  identiche alla base mds2; parlato con la vista verde (192/192 al byte); vista del Mac verde; tempi della ricerca nella libreria misurati sul Mac
  (`docs/BANCO_EMBEDDING.md` § 14: risultati identici sulle 2.402 domande del banco).
- **Build 68 — 2026-11-28, commit `5ef516d` di main (giro «scansioni, ricerca e build», livello medio per la ricerca: la sezione «Ricerca» nelle
  Impostazioni, con otto domande spiegate a parole e i predefiniti del brief; arriva sull'iPad anche la ricerca del giro «la ricerca» del 26 novembre,
  che non aveva avuto una build: passi per parole pesate, regola del blocco corto, salto per numero; LAYER2 § 12.16 decisioni 29 e 31;
  `docs/BANCO_EMBEDDING.md` § 12-13; `docs/CARRYOVER.md` STATO del 2026-11-28).** Xcode 27.2 (27B52). `fastlane note_tester` exit 0 (2.071 caratteri).
  `fastlane beta` da main: commit di partenza `5ef516d`, «Latest upload for version 1.0 on ios platform is build: 67», `CURRENT_PROJECT_VERSION` 68,
  EXPORT SUCCEEDED alle 20:22:17, carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build 68, commit
  d'origine `5ef516d`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 20:24:50, Delivery UUID `c7587d32-f126-4581-89b7-a57a21361abc`;
  subito dopo l'errore del file di ripresa del caricatore, corsia uscita con exit 1 prima dell'elaborazione e delle note (atteso dalla build 62).
  Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 68 IOS 1.0 caricata alle 20:26:04, VALID alle 20:28, tester interni
  IN_BETA_TESTING, esterni READY_FOR_BETA_SUBMISSION, cioè non data al gruppo esterno), impostato il solo «Cosa testare» (it) col testo di
  `app/ios/fastlane/COSA_TESTARE.txt` (script di laboratorio `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2.071 caratteri, identico al file.
  Ultima build del Mac invariata (4) fino al caricamento della build 5, che è venuto dopo. I due `log stream` nati durante la corsa (20:22:03 e
  20:22:31, padre launchd) fermati per PID. Nessun tester aggiunto. Elenco delle cure dell'offerta (`ReprocessOffer.cures`): nessuna voce nuova,
  livello delle cure invariato (67): nessun libro riceve l'offerta. Reti prima del caricamento, sul codice finale: generazioni iOS 27 identiche al
  byte alla base della build 67 (52/52, `--identiche-attese --base mds2`); parlato con la vista verde (192/192 al byte); vista del Mac verde (55/55,
  identica libro per libro alla rete della build 4). Suite intere verdi sui quattro simulatori del giro, 0 falliti, su 284 test per dispositivo:
  iPhone 16 iOS 27, 264 passati; iPad Pro 11 (M5) iOS 27, 266; iPad Pro 11 (M5) iOS 26.5, 261; sull'iPhone 16 iOS 26.5, con `validate.sh`, ScaboCore
  1.152 e i test d'unità e d'interfaccia dell'app, passati. ScaboMac 219 test (0 falliti, 14 saltati) e 19 d'interfaccia verdi. Non rifatte le reti
  delle risorse visive, delle annotazioni e delle cure mirate, né la generazione iOS 26.5: dalla build 67 la catena di lettura non cambia (git diff;
  in `GenericPlugin` solo una funzione resa pubblica), e le letture iOS 27 sono identiche al byte. Prossimo numero: 69.
- **Build 67 — 2026-11-22, commit `8d05735` di main (giro «modulo e sommario», 21 novembre sera, livello di verifica pieno: il modulo
  condiviso dell'impaginazione con la resa della pagina come si mostra, unito con la cura 67 — offerta a tutti e soli i libri che
  cambiano, 54 impronte misurate identiche ai quattro livelli, risorse visive salvate prima ritagliate nel loro spazio — e con la verità
  dei posti aggiornata; il sommario fittizio corretto nel tronco comune: le pagine di quesiti con le lacune fra parentesi si leggono;
  LAYER2 § 12.13 e § 12.16 decisioni 26-28; `docs/BANCO_OCR.md` § 45; `docs/CARRYOVER.md` STATO del 2026-11-21 sera).** Xcode 27.2
  (27B52). `fastlane beta` da main: carta d'identità dell'archivio prima dell'invio (iphoneos, `com.scabo.scabopdf`, versione 1.0, build
  67, commit d'origine `8d05735`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 00:33:28, Delivery UUID
  `87603bec-5c11-4466-9863-8b1709e297cc`; subito dopo l'errore del file di ripresa del caricatore, corsia uscita con exit 1 prima
  dell'elaborazione e delle note (atteso dalla build 62). Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 67 IOS 1.0 caricata alle 00:34:37, VALID alle 00:38,
  tester interni IN_BETA_TESTING), impostato il solo «Cosa testare» (it) col testo di `app/ios/fastlane/COSA_TESTARE.txt` (script di
  laboratorio `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 1.830 caratteri, identico al file. Ultima build del Mac invariata
  (3) fino al caricamento della build 4, che è venuto dopo, come voluto dalla revisione indipendente (una lettura del Mac 4 su un iPad
  66 avrebbe i ritagli delle figure spostati sulle pagine spostate). Nessun tester aggiunto. Elenco delle cure dell'offerta
  (`ReprocessOffer.cures`): la voce 67; i testi normativi nessuna. Reti prima del caricamento, sul codice finale: generazioni con le
  risorse visive verde (52/52 identiche alla build 66 per generazione, risorse visive 111/111 al posto), annotazioni ai quattro livelli
  con le risorse visive verdi (0 sbagliate), cure mirate e parlato verdi, vista del Mac verde (55/55), suite complete sui quattro
  simulatori verdi (235 test d'unità e 44 d'interfaccia per dispositivo, 0 falliti; sull'iPhone iOS 27 i test d'unità rifatti dopo aver
  svuotato la libreria dei test d'interfaccia), ScaboMac 194 test e 19 d'interfaccia verdi. Prossimo numero: 68.
- **Build 66 — 2026-11-11, commit `814b562` (giro «prova 4, segnalibri e sigle», livello di verifica pieno nella seconda parte: i
  segnalibri, le posizioni e le sottolineature dei pezzi di mezzo si ritrovano al cambio di granularità e tornano esatti; le frasi
  non si spezzano più dopo le abbreviazioni delle citazioni, le iniziali dei nomi e davanti a parentesi e citazioni che continuano,
  livello di cure 66 offerto a tutti e soli i libri che cambiano, testi normativi compresi; `docs/CARRYOVER.md` STATO del
  2026-11-11, LAYER2 § 7.6 e § 12.16, ANCORE_ANNOTAZIONI § 2-bis, CURE_MIRATE § 4.1, DISEGNO § 6.7).** Xcode 27.2 (27B52).
  `fastlane beta` da main: «Latest upload … is build: 65», `CURRENT_PROJECT_VERSION` 66, EXPORT SUCCEEDED alle 21:08:43, altool
  «UPLOAD SUCCEEDED with no errors» alle 21:10:04, Delivery UUID `3068168b-31bb-464d-a69a-e0371a710bc6`; subito dopo, per la quinta
  build di fila, l'errore del file di ripresa del caricatore, corsia uscita con exit 1 prima dell'elaborazione e delle note. Nessun
  rilancio: verifica in sola lettura con la chiave API (build 66 caricata alle 21:11 ora italiana, elaborazione VALID, «Cosa
  testare» vuoto), impostato il solo «Cosa testare» (it) col testo di `app/ios/fastlane/COSA_TESTARE.txt` (script di laboratorio
  `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2 013 caratteri, identico al file. I due `log stream` nati durante la
  corsa (21:08:29 e 21:08:54, padre launchd) fermati per PID; altri due, di prima della corsa (18:49 e 18:50, non nati da comandi
  del giro), lasciati stare: dopo la corsa non c'erano più. Elenco delle cure dell'offerta (`ReprocessOffer.cures`): la voce 66, e
  per i testi normativi `aknCures` 66. Reti prima del caricamento, sul codice finale: rete delle generazioni verde (risorse visive
  110/110 al posto), parità iPad-Mac 52/52 + 3/3, parlato e cure mirate verdi, annotazioni a ogni livello verdi (un residuo
  dichiarato, preesistente), andata e ritorno di granularità 0 spostamenti sbagliati o silenziosi, suite complete sui quattro
  simulatori verdi (278 test per dispositivo, 0 falliti), ScaboMac 112 test verdi. Prossimo numero: 67.
- **Build 65 — 2026-11-11, commit `4c1b9a3` (giro «prove rifatte e granularità», livello di verifica pieno: la granularità delle
  Impostazioni vale anche sull'iPad, con una regola sola per iPad e Mac; i tre lavori della libreria fuori dal filo principale;
  l'andata e ritorno di granularità delle annotazioni curata; reti che non dicono verde senza aver controllato; l'elenco dei
  volumi fuori dal repo; `docs/CARRYOVER.md` STATO del 2026-11-10, LAYER2 § 7.7 e § 12.16, DISEGNO § 6.7 e § 11).** Xcode 27.2
  (27B52). `fastlane beta` da main: «Latest upload … is build: 64», `CURRENT_PROJECT_VERSION` 65, EXPORT SUCCEEDED alle
  00:30:42, altool «UPLOAD SUCCEEDED with no errors» alle 00:31:55, Delivery UUID `c5e1046c-d809-4baa-9243-5ac27f2cfdfd`; subito
  dopo, per la quarta build di fila, l'errore del file di ripresa del caricatore, corsia uscita con exit 1 prima dell'elaborazione
  e delle note. Nessun rilancio: verifica in sola lettura con la chiave API dopo circa quattro minuti (build 65 caricata alle
  00:32:54 ora italiana, elaborazione VALID, «Cosa testare» vuoto), impostato il solo «Cosa testare» (it) col testo di
  `app/ios/fastlane/COSA_TESTARE.txt` (script di laboratorio `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2 172
  caratteri, identico al file. IPA 163 436 348 byte; nell'archivio `CFBundleVersion` 65 e nel binario la frase nuova delle
  Impostazioni («La scelta vale per i libri che apri da adesso…»). I due `log stream` nati durante la corsa (00:30:28 e
  00:30:53, padre launchd) fermati per PID; altri due, di prima della corsa (21:49 e 21:50 del 10 novembre, non nati da comandi
  del giro), lasciati stare: dopo la corsa non c'erano più. Elenco delle cure dell'offerta (`ReprocessOffer.cures`) invariato:
  nessuna voce per la build 65, al predefinito la lettura è identica alla build 64. Reti prima del caricamento, sul codice di
  `4c1b9a3`: rete delle generazioni completa verde con identità al byte alla build 64, risorse visive 110/110 al posto, parità
  iPad-Mac 52/52 + 3/3, cure mirate e parlato verdi, annotazioni a ogni livello (un residuo dichiarato, preesistente), suite
  complete sui quattro simulatori verdi (278 test per dispositivo, 0 falliti; `validate.sh` 1 135 test). Prossimo numero: 66.
- **Build 64 — 2026-11-07, commit `0b48f18` (giro «rifiniture e cure per capacità», seconda parte, livello di verifica
  pieno: sei cure per capacità del tronco dai difetti del volume della prova alla cieca, livello di cure 64, offerta
  «Lettura migliore disponibile» a tutti e soli i libri la cui lettura cambia; `docs/CARRYOVER.md` STATO del 2026-11-07,
  LAYER2 § 0-ter e § 12.13, `docs/CURE_MIRATE.md` § 4.2 e § 5).** Xcode 27.2 (27B52). `fastlane beta` da main: «Latest
  upload … is build: 63», `CURRENT_PROJECT_VERSION` 64, EXPORT SUCCEEDED alle 03:25:15, altool «UPLOAD SUCCEEDED with no
  errors» alle 03:27:34, Delivery UUID `1a866f6a-c7ab-4e46-b7db-4086ad3375c7`; subito dopo, per la terza build di fila,
  l'errore del file di ripresa del caricatore, corsia uscita con exit 1 prima dell'elaborazione e delle note. Nessun
  rilancio: verifica in sola lettura con la chiave API dopo circa tre minuti (build 64 caricata alle 03:28:29 ora italiana,
  elaborazione VALID, «Cosa testare» vuoto), impostato il solo «Cosa testare» (it) col testo di
  `app/ios/fastlane/COSA_TESTARE.txt` (script di laboratorio `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2 508
  caratteri, identico al file. IPA 163 309 780 byte; nell'archivio `CFBundleVersion` 64, le 51 impronte del registro
  d'invarianza (`ProcessingChain.booksUnchangedByCure`) e le 2 del registro delle cure mirate; il nome della regola mirata
  tolta (`titoli_grassetto`) è assente. I due `log stream` nati durante la corsa fermati per PID. Reti prima del
  caricamento, sul codice `80bdf8f` (il commit `0b48f18` aggiunge solo il CARRYOVER): suite complete sui quattro
  simulatori verdi (`validate.sh` 1 104 test; app 232 e interfaccia 42 su iPhone e iPad, iOS 26.5 e 27, audit di
  accessibilità compresi), rete dei documenti di studio verde coi tre volumi stabili, parità iPad-Mac 52/52 + 3/3,
  annotazioni del banco 0 righe rosse, risorse visive 110/110 al posto. Per la verifica dei testi nel binario va usato
  `strings -a` prima di cercare: `grep -F` diretto sul binario Mach-O non trovava nessuna delle impronte.
- **Build 63 — 2026-11-07, commit `30d6819` (giro «rifiniture e cure per capacità», prima parte, livello di verifica
  pieno: le due cure mirate dei documenti di studio rifinite, regole nuove sempre accese solo dall'impronta; offerta di
  nuovo ai due documenti e solo a loro; ogni altro libro identico al byte alla build 62; `docs/CARRYOVER.md` STATO del
  2026-11-07, `docs/CURE_MIRATE.md` § 4.1).** Xcode 27.2 (27B52). `fastlane beta` da main: «Latest upload … is build: 62»,
  `CURRENT_PROJECT_VERSION` 63, EXPORT SUCCEEDED alle 01:48:28, altool «UPLOAD SUCCEEDED with no errors» alle 01:50:55,
  Delivery UUID `e1981740-c162-4691-84bc-4fa89fe4c8cf`; subito dopo **lo stesso errore della build 62** («Failed to create
  URL for 'CDUploaderStateInfoResumeFilePath'. The file doesn't exist»), corsia uscita con exit 1 prima dell'elaborazione e
  delle note. **Lezione della build 55 applicata**, nessun rilancio: verifica in sola lettura con la chiave API dopo circa
  tre minuti (build 63 caricata alle 01:51:45 ora italiana, elaborazione VALID, «Cosa testare» vuoto), poi impostato il solo
  «Cosa testare» (it) col testo di `app/ios/fastlane/COSA_TESTARE.txt` (script di laboratorio
  `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2 641 caratteri, identico al file. IPA 163 256 195 byte; nel
  binario archiviato `CFBundleVersion` 63, le due impronte del registro e la regola `salto_al_richiamo_ampliato`. I due
  `log stream` nati durante la corsa (sul processo «Xcode» e su «altool», padre launchd) fermati per PID. Con due build di
  fila, l'errore del file di ripresa del caricatore di Xcode 27.2 è ormai il comportamento atteso: dopo «UPLOAD SUCCEEDED»
  la verifica in sola lettura e le note impostate a mano sono il passo normale, non un'eccezione.
- **Build 62 — 2026-11-06, commit `f0a71e5` (giro «cure mirate per lo studio», livello di verifica pieno: due documenti di
  studio del maintainer curati con regole accese solo dalla loro impronta, registro `TargetedCures`, offerta «Lettura
  migliore disponibile» solo a loro; tutti gli altri libri identici al byte; `docs/CARRYOVER.md` STATO del 2026-11-06,
  `LAYER2_PRODUCT_DECISIONS.md` § 0-ter, `docs/CURE_MIRATE.md`).** Prima build con **Xcode 27.2 (27B52)**. `fastlane beta`
  da main: `CURRENT_PROJECT_VERSION` 62 (calcolato dalla corsia; coincide con la build della cura del registro), archivio
  ed EXPORT SUCCEEDED alle 21:47:39, altool «UPLOAD SUCCEEDED with no errors» alle 21:50:12, Delivery UUID
  `6d2663a6-2a56-4bb2-b37c-fae0ffcfabed`; **subito dopo** il caricatore ha dato «Failed to create URL for
  'CDUploaderStateInfoResumeFilePath'. The file doesn't exist» e la corsia è uscita con exit 1 («Error uploading ipa file»)
  prima di attendere l'elaborazione e di scrivere le note; pochi secondi dopo anche la verifica in sola lettura falliva per un
  errore di DNS (nome del server non risolto), tornato normale entro un minuto. **Lezione della build 55 applicata**, nessun
  rilancio: verificato con la chiave API in sola lettura che la build 62 c'era (comparsa dopo circa 4 minuti, caricata alle
  21:52:06 ora italiana, elaborazione VALID, «Cosa testare» vuoto); provate le note con `fastlane note_tester` (exit 0);
  impostato il solo «Cosa testare» (it) col testo di `app/ios/fastlane/COSA_TESTARE.txt` (script di laboratorio
  `studio_mirato/build62/asc_imposta_note.rb`) e riletto: 2 732 caratteri, identico al file. IPA 163 211 867 byte; nel binario
  caricato `CFBundleVersion` 62 e le due impronte del registro. I due `log stream` nati durante la corsa fermati per PID.
  Reti prima del caricamento: invarianza al byte dei 52 volumi (runner e catena dell'iPad, iOS 26.5 e 27, con catture nuove
  che portano l'impronta), annotazioni 416/416 per generazione, risorse visive 110/110, parità iPad-Mac 52/52, rete delle cure
  mirate verde, suite complete sui quattro simulatori (2 rossi d'ambiente su iPad iOS 27, verdi a libreria pulita); revisione
  indipendente senza bloccanti, rilievi corretti.
- **Build 61 — 2026-10-20, commit `6d90262` (giro «ricerca nella libreria», livello di verifica leggero: dal tab Ricerca
  della Home si cerca nel testo di tutti i libri, con un testo di ricerca per libro accanto alla cache; Esc come «Annulla» o
  «Chiudi» in ogni finestra; «Parola intera» trova le parole col richiamo di nota attaccato; frasi del Mac con iPad e
  iPhone; `docs/CARRYOVER.md` STATO del 2026-10-20, `LAYER2_PRODUCT_DECISIONS.md` § 13.2-13.3).** `fastlane beta` exit 0
  (Xcode 27.1): `CURRENT_PROJECT_VERSION` 61 (calcolato dalla corsia), EXPORT SUCCEEDED alle 11:38:21, altool «UPLOAD
  SUCCEEDED with no errors» alle 11:40:14, Delivery UUID `649592ca-424c-40d5-a337-bf19cb3ac556`, «Successfully set the
  changelog for build» alle 11:43:20, nessun errore di App Store Connect. Verifica in sola lettura con la chiave API
  (`asc_build_56.rb 61`): VALID, «Cosa testare» (it) di 3.110 caratteri identico al file (provato prima con
  `fastlane note_tester`, exit 0). Nessuna cura di lettura nuova (`cureLevel` 58), nessuna offerta. Reti (iOS 27, catture
  ric0): letture identiche al byte alla build 60 (runner 0 su 260, catena 0 su 312), correttezza della ricerca nel libro
  7.501/7.501 e nella libreria 605/605, prove al contrario rosse. Prove: ScaboCore 1.028, app iPad iOS 27 230 (16 saltate)
  e interfaccia nuove su iPad e iPhone iOS 27 verdi, ScaboMac 66 (3 saltate). Revisione indipendente: 7 rilievi, nessuno
  bloccante, corretti in `9513879`. IPA 163 157 614 byte. Due `log stream` orfani nati durante la corsa fermati per PID dal
  conduttore (`libreria/strumenti/build61.sh`). Prossimo numero: 62.
- **Build 60 — 2026-10-20 notte, commit `f9f49de` (giro «ricerca nel libro»: la ricerca dentro il testo del libro
  aperto — finestra «Cerca nel libro», rotore «Risultati della ricerca», ⌘F ⌘G Maiuscole ⌘G —, due pulizie di
  riservatezza dei laboratori e di `docs/DIAGNOSI_INTESTAZIONI.md`, «del tuo iPhone» corretto; `docs/CARRYOVER.md` STATO del
  2026-10-19 sera, `LAYER2_PRODUCT_DECISIONS.md` § 13.3).** `fastlane beta` exit 0 (Xcode 27.1): `CURRENT_PROJECT_VERSION`
  60 (calcolato dalla corsia, `SCABO_BUILD_NUMBER` tolto), EXPORT SUCCEEDED alle 01:34:34, altool «UPLOAD SUCCEEDED with no
  errors» alle 01:36:47, Delivery UUID `1da56d8a-f2f5-4361-a8bc-15899d1b9a9d`, «Successfully set the changelog for build»
  alle 01:39:54, nessun errore di App Store Connect. Verifica in sola lettura con la chiave API
  (`ricucitura/strumenti/asc_build_56.rb 60`): build 60 VALID, «Cosa testare» (it) di 3.888 caratteri identico a
  `app/ios/fastlane/COSA_TESTARE.txt` (provato prima con `fastlane note_tester`, exit 0). Nessuna cura di lettura nuova
  (`ProcessingChain.cureLevel` resta 58): nessuna offerta «Lettura migliore disponibile». Reti sul codice della build
  (`f9f49de`, due generazioni, catture riusate): letture identiche al byte alla build 59 (0 differenze su 260 file del
  runner e su 312 della catena dell'iPad, per generazione), iPad e Mac identici 52/52, annotazioni uguali alla build 59,
  risorse visive 110 su 110 al posto registrato, v23 identico; correttezza della ricerca 7.501/7.501 (iOS 27) e
  7.498/7.498 (iOS 26.5) con la prova al contrario rossa. Suite intere sul codice della build: `validate.sh` (iPhone 16 iOS
  26.5) ScaboCore 1.016 e prove dell'app verdi; iPhone 16 iOS 27 216 (15 saltate) e 36 (2 saltate); iPad iOS 27 216 (15) e
  36; iPad iOS 26.5 216 (15) e 36 (4); 0 cadute; split 5/5; ScaboChain 8, ScaboPageStructure 19 (1 saltato), ScaboMac 65
  (3 saltati); pipeline non toccata, 2.465/2.465. Revisione indipendente prima del caricamento (sotto-agente nuovo, lista
  del maintainer, regola del perimetro dei file): 18 rilievi, nessuno bloccante, i «da correggere» corretti (`49a69bc`,
  `f9f49de`). IPA 163 080 358 byte (155,5 MiB). Dopo la corsa due processi `log stream` orfani (padre launchd, predicato
  `subsystem == "com.apple.network"` su «Xcode» e su «altool»), fermati per PID dal conduttore del giro
  (`ricerca/strumenti/build60.sh`, che li confronta con quelli di prima della corsa). Prossimo numero: 61.
- **Build 59 — 2026-10-19 notte, commit `9877676` (giro «accessibilità e completamento»: l'ordine di lettura nelle
  schermate con le schede — titolo, schede, comandi, contenuto —, il salto fra nota e richiamo per 8.879 delle 9.030
  note differite, tastiera e lingua (WCAG 2.1.1, 2.1.2, 3.1.1); `docs/CARRYOVER.md` STATO del 2026-10-18 sera,
  `LAYER2_PRODUCT_DECISIONS.md` § 12.1, § 7.12 e § 11.8).** `fastlane beta` exit 0 (Xcode 27.1):
  `CURRENT_PROJECT_VERSION` 59 (calcolato dalla corsia, `SCABO_BUILD_NUMBER` tolto), EXPORT SUCCEEDED alle 03:02:43,
  altool «UPLOAD SUCCEEDED with no errors» alle 03:04:37, Delivery UUID `3531342b-da63-47f2-b5ca-fd6b2cb9d367`,
  elaborazione finita alle 03:07:42, «Successfully set the changelog for build» alle 03:07:44, nessun errore di App
  Store Connect. Verifica in sola lettura con la chiave API (`ricucitura/strumenti/asc_build_56.rb 59`): build 59 VALID,
  «Cosa testare» (it) di 3.722 caratteri identico a `app/ios/fastlane/COSA_TESTARE.txt` (provato prima con `fastlane
  note_tester`, exit 0). Nessuna cura di lettura nuova (`ProcessingChain.cureLevel` resta 58): il salto si calcola nella
  vista e la lettura non cambia, quindi nessuna offerta «Lettura migliore disponibile». Reti prima del caricamento (due
  generazioni, codice `b07ba15`; dopo, nessuna riga cambiata nella catena né nei pacchetti fino al commit della build):
  doppia rete delle generazioni exit 0 (v23 identico; risorse visive 110 su 110 al posto registrato, prova al
  contrario 201/201); letture identiche al byte alla build 58 (0 differenze su 260 file del runner e su 312 della catena
  dell'iPad, per generazione); iPad e Mac identici al byte 52/52; annotazioni 416 righe verdi per generazione con le tre
  prove al contrario, 0 sbagliati. Suite intere sul codice finale `63db679`: `validate.sh` (iPhone 16 iOS 26.5)
  ScaboCore 989, ScaboAppTests 194 (14 saltati), test d'interfaccia 28 (4 saltati), 0 falliti; iPhone 16 iOS 27 194/14 e
  28 (1 saltato); iPad Pro 11" iOS 27 194/14 e 28/28; iPad Pro 11" iOS 26.5 194/14 e 28 (3 saltati); 0 falliti ovunque,
  audit d'accessibilità compresi (sull'iPad i rilievi della barra delle schede di sistema e del testo sotto un foglio
  accettati con condizioni e un tetto, stampati); lo split ripetuto 5 volte: 5/5; ScaboChain 8/8, ScaboPageStructure 19
  (1 saltato), pacchetto del Mac 65 (3 saltati); pipeline non toccata, 2.465/2.465. Revisione indipendente prima del
  caricamento (sotto-agente nuovo, lista del maintainer, regola del perimetro dei file): nessun rilievo bloccante, 14
  rilievi curati o dichiarati; le suite intere che chiedeva hanno trovato due difetti del giro, curati prima della build
  (`d6fb738`, `d67dcf5`). IPA 162 959 804 byte (155,4 MiB). Dopo la corsa restavano due processi `log stream` orfani
  (padre launchd, predicato `subsystem == "com.apple.network"` su «Xcode» e su «altool», partiti durante l'esportazione
  e il caricamento): fermati per PID; a fine caricamento si controlla con `pgrep -fl "^/usr/bin/log stream"`. Prossimo
  numero: 60.
- **Build 58 — 2026-10-18, commit `a43243c` (giro «chiusura del capitolo note e pulizia del repo»: le 13 note dei
  volumi v17-v20 spezzate vicino a una glossa a margine ricucite con la glossa al suo posto (659 → 672 ricuciture), la rete
  delle risorse visive che giudica anche il posto, testo dei volumi tolto dall'albero del repo; `docs/CARRYOVER.md` STATO
  del 2026-10-18, `LAYER2_PRODUCT_DECISIONS.md` § 7.3 e § 12.12).** `fastlane beta` exit 0 (Xcode 27.1):
  `CURRENT_PROJECT_VERSION` 58 (calcolato dalla corsia, `SCABO_BUILD_NUMBER` tolto), EXPORT SUCCEEDED alle 18:42:21,
  altool «UPLOAD SUCCEEDED with no errors» alle 18:43:48, Delivery UUID `72b52138-3c9d-4a37-b103-fde59c3e4f4d`,
  elaborazione finita alle 18:46:54, «Successfully set the changelog for build» alle 18:46:55, nessun errore di App Store
  Connect. Verifica in sola lettura con la chiave API (`ricucitura/strumenti/asc_build_56.rb 58`): build 58 VALID, «Cosa
  testare» (it) di 3.098 caratteri identico a `app/ios/fastlane/COSA_TESTARE.txt` (provato prima con `fastlane
  note_tester`, exit 0). Reti prima del caricamento (due generazioni): doppia rete delle generazioni exit 0 dopo ogni
  parte (`chi0`, `chi1`, `chi2`, `chi3` sul codice finale; v23 identico; risorse visive 110 su 110 giudicate e al
  posto registrato, prova al contrario 201/201); letture finali identiche al byte a quelle giudicate; cambiano solo i
  volumi v19 e v20 (v13 e codici identici alla 57); le 25 coppie della glossa giudicate contro la pagina stampata
  (13 ricucite, 12 note complete separate); lettere e cifre identiche, nessuna parola nuova nel testo; ogni nota
  frazionata ricomposta identica; iPad e Mac identici al byte 52/52; titoli e struttura invariati; annotazioni: rete fissa
  416 righe verdi con le tre prove al contrario, passaggio 57 → 58 con 0 sbagliati; vista nel simulatore senza veto.
  Suite: `validate.sh` (iPhone 16 iOS 26.5) ScaboCore 976, ScaboAppTests 177 (14 saltati), test d'interfaccia 18, 0
  falliti; iPhone 16 iOS 27 uguale (177/14/0, interfaccia 18/18); ScaboChain 8/8; pacchetto del Mac 65 (3 saltati, 0
  errori); pipeline 2.465/2.465; iPad Pro iOS 27 test d'interfaccia con 7 rossi PREESISTENTI, gli stessi test della build
  57 (uno si ferma ora più avanti, all'audit di Dynamic Type); dopo la revisione ScaboCore 978/978 con due prove al
  contrario nuove. Revisione indipendente prima del caricamento (sotto-agente nuovo, lista del maintainer): nessun rilievo
  bloccante; corretti le note per i tester (`a43243c`), i documenti (`73a8216`, `5875562` e il CARRYOVER) e i test
  (`cc9331d`, `b4bf154`). IPA 162 902 960 byte (155,4 MiB). Cura di lettura nuova: `ProcessingChain.cureLevel` 58
  (`curesFromTheMacOnly` = [56, 57, 58], `curesForAknActs` invariato [56, 57]). Prossimo numero: 59.
- **Build 57 — 2026-10-17 pomeriggio, commit `8c7bd27` (giro «pulizia e rifinitura finale del capitolo note»: separate le
  42 fusioni fuori dall'ordine d'origine nel flusso, ricomposte 16 teste-frammento, 125 note spezzate in più ricucite con la
  successione confermata (534 → 659), offerta «Lettura migliore disponibile» ai testi normativi già importati e non alle
  letture del Mac, salto ai richiami fra parentesi, rinfresco a inizio parola, note-elenco, guardia delle risorse visive in
  posizioni logiche; `docs/CARRYOVER.md` STATO del 2026-10-17, `LAYER2_PRODUCT_DECISIONS.md` § 12.12).** Prima build con
  **Xcode 27.1** (27A9275, aggiornato da solo a giro in corso). `fastlane beta` exit 0: `CURRENT_PROJECT_VERSION` 57
  (calcolato dalla corsia, `SCABO_BUILD_NUMBER` tolto), EXPORT SUCCEEDED alle 15:26:44, altool «UPLOAD SUCCEEDED with no
  errors» alle 15:29:12, Delivery UUID `5e0bd0e7-4a04-408d-9f36-fc7da5f382a3`, «Successfully set the changelog for build»
  alle 15:32:20, nessun errore di App Store Connect. Verifica in sola lettura con la chiave API (script del laboratorio
  `ricucitura/strumenti/asc_build_56.rb 57`): build 57 VALID, «Cosa testare» (it) di 3.131 caratteri identico a
  `app/ios/fastlane/COSA_TESTARE.txt` (provato prima con `fastlane note_tester`, exit 0). Reti prima del caricamento:
  doppia rete delle generazioni exit 0 dopo ogni parte (`pul1`, `pul2`, `pul5`; v23 identico; risorse visive 110 su 110
  giudicate, collocazioni identiche alla build 56 nella lettura dell'app); rete fissa sulle annotazioni `pul5` 416 righe
  verdi con le tre prove al contrario e 0 ricollocazioni sbagliate; passaggio delle annotazioni dalla lettura 56 alla 57
  con 0 sbagliati (31 orfani su 10.846 all'andata, 18 al ritorno, due generazioni); le 125 ricuciture nuove giudicate tutte
  vere contro la pagina; lettere e cifre identiche (cambiano solo 9 + 9 trattini, giustificati), 0 parole nuove fuori
  lessico (codici compresi), ogni nota frazionata ricomposta identica; iPad e Mac identici byte per byte 52/52 sulle due
  generazioni; titoli e struttura invariati; vista nel simulatore senza veto. Suite: `validate.sh` (iPhone 16 iOS 26.5)
  ScaboCore 966, ScaboAppTests 177 (14 saltati), test UI 18, 0 falliti; iPhone 16 iOS 27 uguale (177/14/0, UI 18/18);
  ScaboChain 8/8; pacchetto Mac 65 (3 saltati, 0 errori); iPad Pro iOS 27 test UI con 6 rossi PREESISTENTI (audit di Dynamic
  Type e i test che aspettano la barra dell'iPhone), provati sul codice della build 56 con Xcode 27.1. Revisione
  indipendente prima del caricamento: nessun rilievo bloccante, 40 ricuciture rigiudicate giuste; corretti le parole
  dell'offerta e i test (`c357a2d`), le note per i tester (`232d713`), i numeri dei documenti (`e0128fb`) e il testo dei
  volumi rimasto in vecchi test e commenti (`a49e780`, `8c7bd27`). IPA 162 899 552 byte (155,4 MiB). Cura di lettura nuova:
  `ProcessingChain.cureLevel` 57 (`curesFromTheMacOnly` = [56, 57], `curesForAknActs` = [56, 57]).
- **Build 56 — 2026-10-17 notte, commit `11cd858` (giro «cura delle note»: le note spezzate fra pagine contigue ricucite
  sull'iPad, i pezzi delle note lunghe chiusi a fine frase, cura 56 con l'offerta «Lettura migliore disponibile» ai libri
  preparati dall'iPad da un PDF, non alle letture arrivate dal Mac né ai testi normativi già importati; `docs/CARRYOVER.md`
  STATO del 2026-10-16 sera, `LAYER2_PRODUCT_DECISIONS.md` § 10.6 e § 12.12).** `fastlane beta` exit 0:
  `CURRENT_PROJECT_VERSION` 56, EXPORT SUCCEEDED alle 01:35:34, altool «UPLOAD SUCCEEDED with no errors» alle 01:37:52,
  Delivery UUID `64686da2-7e6b-4782-8b64-2fceca3a21e0`, «Successfully set the changelog for build» alle 01:41:00, nessun
  errore di App Store Connect. Verifica in sola lettura con la chiave API (script Spaceship del laboratorio,
  `ricucitura/strumenti/asc_build_56.rb`): build 56 VALID, «Cosa testare» (it) identico a
  `app/ios/fastlane/COSA_TESTARE.txt` (provato prima con `fastlane note_tester`, exit 0). Reti prima del caricamento:
  doppia rete delle generazioni `ric1` (cattura nuova) e `ric2` exit 0, v23 identico, risorse visive 110 su 110 già
  giudicate; rete fissa sulle annotazioni `ric1` e `ric2` exit 0 con 0 ricollocazioni sbagliate e le tre prove al
  contrario; 534 ricuciture tutte giudicate vere contro la pagina; lettere e cifre identiche e ogni nota ricomposta
  identica su 52 volumi e due generazioni; iPad e Mac identici byte per byte 52/52; titoli e struttura invariati; vista
  nel simulatore senza veto. Suite (`validate.sh`, iPhone 16 iOS 26.5): ScaboCore 917, ScaboAppTests 176 (14 saltati),
  test UI 17, 0 falliti; iPhone 16 iOS 27 uguale; iPad Pro iOS 27 test UI con gli stessi 6 rossi PREESISTENTI della build
  55 (stessi casi, stessi 17 fallimenti, stessi messaggi; una corsa con un problema d'audit in più sulla Home, passeggero:
  ripetuta, di nuovo i 3 preesistenti). Revisione indipendente prima del caricamento: nessun rilievo bloccante, 30
  ricuciture rigiudicate vere; corretti la cura offerta alle letture del Mac (`3b19074`), quattro prove senza denti
  (`6016519`) e le note per i tester (`25b9f7f`). IPA 162 858 501 byte (155,3 MiB, come la 55). Cura di lettura nuova:
  `ProcessingChain.cureLevel` 56 (`ProcessingChain.curesFromTheMacOnly` = [56]).
- **Build 55 — 2026-10-16 pomeriggio, commit `91aaf7b` (giro «uniformità della lettura e misura»: le note lunghe si
  frazionano anche quando l'iPad elabora da sé un PDF, cura 55 con l'offerta «Lettura migliore disponibile»;
  `docs/CARRYOVER.md` STATO del 2026-10-16 pomeriggio, `LAYER2_PRODUCT_DECISIONS.md` § 10.6 e § 12.12).** `fastlane beta`:
  archiviazione ed esportazione riuscite (`CURRENT_PROJECT_VERSION` 55, EXPORT SUCCEEDED alle 15:17:45), poi altool «UPLOAD
  SUCCEEDED with no errors», Delivery UUID `80cf20c4-fc3f-4ed3-bd95-3f674dbdd339`, ma App Store Connect ha risposto con tre
  errori 500 interni (list-apps, operazioni di caricamento, stato del caricamento) e la lane è uscita con exit 1 («Error
  uploading ipa file») PRIMA di attendere l'elaborazione e di scrivere le note. Nessun nuovo tentativo alla cieca: verificato
  con la chiave API (script Spaceship in sola lettura) che la build 55 c'era, caricata alle 15:24:54 ora italiana, elaborazione
  VALID, «Cosa testare» vuoto; poi impostato il solo «Cosa testare» (it) col testo di `app/ios/fastlane/COSA_TESTARE.txt` e
  riletto: 2 372 caratteri, identico al file (provato prima con `fastlane note_tester`, exit 0). **Lezione:** con «UPLOAD
  SUCCEEDED» e un Delivery UUID ma errori 500 di App Store Connect, la build di solito c'è: si controlla con l'API e si
  completa il passo mancante, non si rilancia (rilanciare darebbe una 56, o un rifiuto per numero già usato). Reti prima
  del caricamento: catena dell'iPad, app vera nel simulatore e Mac con l'innesto spento identici byte per byte 52/52 per
  generazione; doppia rete delle generazioni `fraz55 --risorse-visive` exit 0; ogni nota frazionata ricomposta esattamente
  (spazi doppi a parte in 11 note di un volume), lettere e cifre identiche; annotazioni 416/416 verdi per generazione, 0
  ricollocazioni sbagliate, passaggio fra le letture 54 e 55 senza errori; pacchetti 7/7 identici all'andata e ritorno;
  misure dei titoli e di struttura invariate; vista di lettura giudicata contro il PDF senza veto. Suite (`validate.sh`,
  iPhone 16 iOS 26.5): ScaboCore 876, ScaboAppTests 176 (14 saltati), test UI 17, 0 falliti (al primo giro un test fissava
  l'ultima cura a 53: aggiornato, `7b42715`); iPhone 16 iOS 27 uguale; iPad Pro iOS 27 test UI 11/17 con 6 rossi
  PREESISTENTI, identici col codice di partenza `72319f2` (Dynamic Type, testo potenzialmente inaccessibile, due test
  dell'importazione doppia scritti per la barra delle schede dell'iPhone). Revisione indipendente prima del caricamento:
  nessun difetto del codice; tre frasi delle note per i tester corrette, documenti e commenti corretti. Cura di lettura nuova:
  `ProcessingChain.cureLevel` 55 (le letture del Mac ne sono escluse). IPA 162 818 162 byte (155,3 MiB, come la 54);
  `weight.bin` 171 698 672 byte; firma Apple Distribution del team D2KQYQ8YU8, profilo «match AppStore
  com.scabo.scabopdf»; `UIFileSharingEnabled` attivo. Prossimo numero: 56.
- **Build 54 — 2026-10-16, commit `16317ff` (giro «costruzione della linea Mac»: ricezione delle letture preparate sul
  Mac, protezione della memoria nel riconoscimento di tabelle e figure, selettore del layout su iPhone, e le correzioni della
  revisione indipendente; `docs/CARRYOVER.md` STATO 2026-10-16, `LAYER2_PRODUCT_DECISIONS.md` § 12.12).** `fastlane beta`
  exit 0 (ultima build letta dalla lane: 53; `CURRENT_PROJECT_VERSION` 54), EXPORT SUCCEEDED, UPLOAD SUCCEEDED alle 08:09:22
  del 16 ottobre, Delivery UUID `9bfa68d7-2b5e-4f76-b976-9fd1466f3df3`, processing Apple concluso alle 08:12:27 e
  «Successfully set the changelog for build» alle 08:12:28: note da `app/ios/fastlane/COSA_TESTARE.txt` (2 950 caratteri,
  provate prima con `fastlane note_tester`). Reti prima del caricamento sul codice definitivo `1e0fe21` (foto `giro_mac_fin2`,
  entrambe le generazioni): letture identiche alla base 52/52 su iOS 26.5 e su iOS 27 e identiche byte per byte a quelle
  finali della build 53 (`rv53k`) con e senza risorse visive, 104/104 per generazione; catture e regioni come la build 53;
  v23 identico; oracolo invariato; risorse visive 52/52 con 110 elementi già giudicati; annotazioni 416/416 verdi per
  generazione, 0 ricollocazioni sbagliate, tre prove al contrario pulite. Suite (`validate.sh`, iPhone 16 iOS 26.5): ScaboCore
  872, ScaboAppTests 173 (12 saltati) e test UI 17, 0 falliti; ricezione 10/10 anche su iPhone 16 e iPad Pro iOS 27 (sull'iPad
  con i due rilievi d'accessibilità preesistenti dichiarati). Revisione indipendente prima del caricamento: tre difetti veri
  corretti e riprovati (annotazioni nelle note lunghe dopo una lettura del Mac; file del Mac arrivato durante
  un'elaborazione; sul Mac, scaricamento interrotto). Nessuna cura di lettura nuova: `latestCureBuild` 53 invariato (la
  lettura cambia solo se arriva un file dal Mac). IPA 162 813 572 byte (155,3 MiB; la 53 154,9); nell'app archiviata
  `weight.bin` di 171 698 672 byte come la 53; firma Apple Distribution del team D2KQYQ8YU8; `UIFileSharingEnabled` attivo.
  Prossimo numero: 55.
- **Build 53 — 2026-10-12, commit `dc2305f` (giro «risorse visive», `docs/RISORSE_VISIVE.md`, `LAYER2_PRODUCT_DECISIONS.md` § 7.9;
  porta anche i rilievi della revisione del giro «identità» già su main dopo la build 52, `39bbad6`).** Primo tentativo fermo
  all'archiviazione (exit 65, nessun caricamento): la firma passata come argomento globale toccava il bundle di risorse del
  modello; corretta in `dc2305f` (firma sul solo bersaglio dell'app, vedi sopra). `fastlane beta` exit
  0 (`CURRENT_PROJECT_VERSION` 53), UPLOAD SUCCEEDED alle 23:58:06 del 12 ottobre, Delivery UUID `6f3ee37a-98ee-493b-bdf8-9a407554fc9a`, processing Apple concluso alle 00:01:13 del 13 ottobre e «Successfully set the changelog for build» alle 00:01:14: note da
  `app/ios/fastlane/COSA_TESTARE.txt` (2 505 caratteri). Prima build con il modello d'impaginazione incorporato (Core ML fp32,
  pesi 164 MB in Git LFS, caricati su `origin` col push di `e234782`): l'app compressa passa da circa 2 a circa 154 MB. Reti
  prima del caricamento (foto `rv53k` sulle catture `rv53`, entrambe le generazioni, codice definitivo): letture senza risorse
  identiche alla base `v7` 52/52 su iOS 26.5 e su iOS 27; identità con le risorse 52/52, lettere e cifre identiche, 110 risorse
  per generazione (86 tabelle, 24 figure) tutte giudicate contro la pagina; v23 identico; oracolo invariato; misure dei
  titoli e di struttura invariate; annotazioni 416/416 verdi per generazione, 0 ricollocazioni sbagliate, tre prove al
  contrario pulite; catena dell'app = catena della rete (anche alla granularità 1.200 dei codici). Suite: ScaboCore 830,
  ScaboPageStructure 19 (1 saltata), ScaboAppTests 163 (11 saltati) e test UI 7 su iOS 26.5 e iOS 27 (iPhone 16), tutte
  verdi. Revisione indipendente con verifica delle correzioni prima del caricamento. `latestCureBuild` 53 sui dispositivi che
  possono riconoscere (iOS 17+), 50 sotto. IPA 154,9 MB; nell'app archiviata `weight.bin` di 171 698 672 byte con
  l'impronta del NOTICE (`afc3e4a2…`). Prossimo numero: 54.
- **Build 52 — 2026-10-11, commit `3d85836` (giro «identità del documento», `docs/CARRYOVER.md` STATO 2026-10-11,
  `LAYER2_PRODUCT_DECISIONS.md` § 12.8 e § 12.12).** `fastlane beta` exit 0 (`CURRENT_PROJECT_VERSION` 52), UPLOAD SUCCEEDED,
  Delivery UUID `649e3a88-a621-4033-a0f3-c26686560bcf`, caricata alle 21:33:18, «Successfully set the changelog for build» alle 21:35:24: note da
  `app/ios/fastlane/COSA_TESTARE.txt` (1 784 caratteri). Porta l'impronta SHA-256 della sorgente archiviata
  (`ArchivedDocument.sourceSha256`, migrazione in sottofondo al primo avvio) e la schermata «Libro già presente»
  all'importazione. Reti: letture identiche al byte 52/52 su iOS 26.5 e iOS 27 (foto `b52` sulle estrazioni `b51`), v23
  identico, rete sulle annotazioni 312/312 verdi per generazione con 0 ricollocazioni sbagliate; ScaboCore 793, ScaboAppTests 146
  (9 saltati) su 26.5 e su 27, audit UI 6/6 su entrambe (3 di AccessibilityAudit/ReprocessOffer + 3 nuovi di DuplicateImport).
  `latestCureBuild` invariato (50): la lettura non cambia. Prossimo numero: 53.
- **Build 51 — 2026-10-11, commit `c3a2a10` (solo la cura delle ancore `397f38e` già su main + le note per i tester).**
  `fastlane beta` exit 0 (`CURRENT_PROJECT_VERSION` 51), UPLOAD SUCCEEDED alle 20:56:54, Delivery UUID
  `8c815312-7502-49fa-bc51-65a6fa701988`, processing concluso alle 20:58:58 e «Successfully set the changelog for build» alle
  20:59:00: note da `app/ios/fastlane/COSA_TESTARE.txt` (1 373 caratteri). Reti prima del caricamento (foto `b51`, cattura nuova
  su entrambe le generazioni): letture identiche alla base `v7` 52/52 su iOS 26.5 e su iOS 27, v23 identico, scarto
  26.5 → 27 1,40 %, oracolo invariato; misure dei titoli e di struttura invariate; parole fuori lessico 0/0; rete sulle
  annotazioni 312/312 verdi per generazione con le tre prove al contrario e 0 ricollocazioni sbagliate; `validate.sh` verde
  (ScaboCore 776, ScaboAppTests 139 con 9 saltati, audit UI 3) e ScaboAppTests 139 + audit 3 su iOS 27. Incidente
  d'ambiente risolto prima del caricamento: il simulatore iOS 27 rifiutava di avviarsi («runtime path not found») per due
  processi utente CoreSimulator stantii; riavviati, nessun sudo. `latestCureBuild` invariato (50).
- **Build 50 — 2026-10-08, commit `14b1a9d` (caricata dal commit locale `a40f034`, riscritto solo per due frasi delle note nel repo dopo il controllo sul testo dei volumi: binario identico) (giro finale della ripulizia mobile, `docs/TITOLI_MONOTIPOGRAFICI.md` § 7,
  `docs/BILANCIO_FASE_MOBILE.md`).** `fastlane beta` exit 0 (`CURRENT_PROJECT_VERSION` 50), UPLOAD SUCCEEDED, Delivery UUID
  `0c534d4f-e1fe-4a1c-ba9f-00bc7a82fb08`, «Successfully set the changelog for build» alle 15:43: note da
  `app/ios/fastlane/COSA_TESTARE.txt` (3.799 caratteri). Reti verdi sulle due generazioni (foto `v7`, cattura `v5` con
  l'estrattore nuovo), annotazioni 0 ricollocazioni sbagliate, `validate.sh` verde sul HEAD (ScaboCore 773, ScaboAppTests 139
  con 9 saltati, audit UI 3, iOS 26.5; su iOS 27 ScaboAppTests 139 e audit 3 sul codice uguale salvo commenti); `latestCureBuild` 50.
  Prossimo numero: 51.
- **Build 49 — 2026-10-07, commit `6e9e551` (giro «titoli e testatine», `docs/TITOLI_MONOTIPOGRAFICI.md`).** `fastlane beta`
  exit 0 (ultima su App Store Connect 48 → **49**; archivio incrementale in 20 s), UPLOAD SUCCEEDED, Delivery UUID
  `b13c2c37-dd5d-494b-a1f4-cee911cb6d47`, «Successfully set the changelog for build» alle 23:14: note per i tester da
  `app/ios/fastlane/COSA_TESTARE.txt` (3.056 caratteri, provate prima con `fastlane note_tester`). Archivio verificato dopo il
  caricamento: `CFBundleVersion` 49 e nel binario i testi del codice finale (offerta riformulata, titoli di legge dei codici).
  Reti verdi sulle due generazioni (foto `fin2`) e rete sulle annotazioni a 0 ricollocazioni sbagliate; `latestCureBuild` 49.
  Prossimo numero: 50.
- **Build 48 — 2026-10-07, commit `0f3ec7b` (giro «ancore», `docs/ANCORE_ANNOTAZIONI.md`).** UPLOAD SUCCEEDED, Delivery UUID
  `67466ea7-ad84-477f-9552-a603507aace0`; processing concluso alle 17:31, note per i tester scritte in «Cosa testare» dalla lane.
  Prossimo numero: 49. Prima della prossima build: rete sulle annotazioni (`app/ios/scripts/rete_annotazioni.sh`) oltre alla
  doppia rete, e aggiornare `ReprocessOffer.policy` (`latestCureBuild`) se la build porta una cura da offrire.
- **Build 47 — 2026-10-07, commit `1f1fdc7` (giro «testatine», `docs/TESTATINE_MISURA_STRUTTURA.md`).** UPLOAD SUCCEEDED,
  Delivery UUID `2be6f4c9-ac99-4fa6-972a-f5d1b90f6686`; processing Apple concluso alle 04:32 e **note per i tester scritte in «Cosa
  testare» dalla lane** («Successfully set the changelog for build», prima volta). Prossimo numero: 48 (poi 49, vedi sopra).
- **Build 46 — 2026-10-06, commit `a749894` (giro «generazioni del lettore», `docs/GENERAZIONI_LETTORE.md`).** `fastlane beta`
  con `SCABO_BUILD_NUMBER` unset → ultima su App Store Connect 45 → **46**; archive+export OK su Xcode 27, `UPLOAD SUCCEEDED
  with no errors`, Delivery UUID `86ce5c6a-0060-4fd2-b292-d84af60040bd`, `fastlane.tools finished successfully`. Reti verdi
  su ENTRAMBE le generazioni (iOS 26.5 identità assoluta; iOS 27 7 volumi/509 segmenti con lettere identiche): cura dei
  confini di parola persi da PDFKit 27 e dei segnaposto U+FFFC; etichetta di generazione sui documenti. **Note di rilascio
  (da scrivere in TestFlight «Cosa testare», la lane non le invia):** i libri già aperti restano letti come prima (la cache non
  si rielabora); per sentire la cura su un libro, reimportarlo. Il referto di elaborazione mostra ora con quale versione di
  sistema e build dell'app il libro è stato letto.

---

# Parte Mac

## La corsia del Mac: `fastlane mac`, da `app/macos/ScaboMac` (dal 2026-11-12)

ScaboPDF per Mac sta **nello stesso record App Store dell'iPad**, come acquisto universale (`LAYER2_PRODUCT_DECISIONS.md` § 12.16,
decisione 15): stesso identificativo `com.scabo.scabopdf`, stesso nome, build separate. La corsia è accanto a quella dell'iPad
ma nel pacchetto del Mac, così nessun file dell'iPad cambia: `app/macos/ScaboMac/fastlane/Fastfile`, con le stesse chiavi e la
stessa procedura.

```sh
cd app/macos/ScaboMac
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
export PATH="/opt/homebrew/lib/ruby/gems/4.0.0/bin:$PATH"
set -a; . /Users/lucascabini/Developer/private_keys/scabo_deploy.env; set +a
unset SCABO_BUILD_NUMBER SCABOMAC_BUILD_NUMBER   # la build del Mac: l'ultima del Mac su TestFlight più uno
fastlane mac note_tester    # le note del Mac, senza caricare (fastlane/COSA_TESTARE.txt del pacchetto Mac)
fastlane mac valida         # il pacchetto firmato, controllato da App Store Connect, senza caricarlo
SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta   # carica il pacchetto controllato, senza rifirmarlo, se è dello HEAD attuale
```

Senza `SCABOMAC_RIUSA_PACCHETTO=1`, `fastlane mac beta` rifà e rifirma il pacchetto da sé (una finestra del portachiavi in più,
finché gli strumenti di Apple non sono autorizzati sulla chiave: parte comune, «Il portachiavi»). La build 1 del Mac è stata
caricata col riuso (sotto, «Storia delle build del Mac»).

- **Che cosa fa `beta`:** legge le note (obbligatorie, ≤ 4.000 caratteri, come per l'iPad); installa con `match` in sola
  lettura il profilo **«match AppStore com.scabo.scabopdf macos»** (tipo Mac App Store, col certificato Apple Distribution del
  profilo dell'iPad, che scade il 2027-05-30) e il certificato **«3rd Party Mac Developer Installer»** del pacchetto
  d'installazione; calcola la build; lancia `scripts/build_app.sh` in modalità distribuzione (`SCABOMAC_DISTRIBUZIONE=1`:
  firma «Apple Distribution» scelta dall'impronta del certificato del profilo — i certificati omonimi sono tre —, profilo
  incorporato in `Contents/embedded.provisionprofile`, nella firma dell'app l'identificativo dell'app e della squadra, che
  TestFlight vuole per il Mac; il servizio di scaricamento senza profilo né identificativo nella firma, perché ha solo permessi
  che non ne chiedono; poi `ScaboPDF.pkg` firmato col certificato del pacchetto); prima dell'invio verifica l'identità del pacchetto e ne stampa la
  carta d'identità (regola fissa, punto 2); carica con `upload_to_testflight(pkg:, app_platform: "osx")` e aspetta l'elaborazione per scrivere «Cosa testare».
- **Il riuso del pacchetto e la sua identità (dal 2026-11-14, cura di N16).** Ogni costruzione del pacchetto (`valida`, o `beta`
  quando lo rifà) scrive accanto a lui `build/distribuzione/ScaboPDF.pkg.identita.json`: il commit (HEAD) e lo stato pulito
  dell'albero di lavoro all'inizio della costruzione e di nuovo alla fine (dopo l'ultima firma, cioè dopo le eventuali finestre del
  portachiavi), il numero della build e l'impronta SHA-256 del pacchetto (`app/macos/ScaboMac/fastlane/identita_pacchetto.rb`).
  `valida`, solo dopo «VERIFY SUCCEEDED» di altool, segna nell'identità il pacchetto come controllato (`validato`).
  `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` riusa il pacchetto solo se l'identità c'è, impronta e build corrispondono, il
  pacchetto è segnato come controllato,
  l'albero era pulito per tutta la costruzione, lo HEAD non è cambiato durante la costruzione ed è uguale allo HEAD attuale;
  altrimenti si ferma col motivo («il pacchetto pronto non si riusa: …») e si rifà `valida`. In pratica: le note per i tester si
  scrivono e si committano **prima** di `valida` (anche un commit di soli documenti dopo `valida` fa rifiutare il riuso), e mentre
  `valida` lavora non si committa e non si lasciano modifiche nell'albero. Prove senza firmare né caricare:
  `ruby app/macos/ScaboMac/fastlane/prove/test_identita_pacchetto.rb` (23 prove, comprese la riproduzione di N16, la prova al
  contrario, il segno di controllo e la carta d'identità del pacchetto). `beta` rifiuta subito, alla partenza, un albero di
  lavoro non pulito (prima di costruire e firmare). *[Fino al 14 novembre il controllo confrontava l'ora dell'ultimo commit nei percorsi dell'app con l'ora del pacchetto,
  che `productbuild` scrive solo dopo la risposta alla finestra del portachiavi: un commit fatto in quell'attesa sfuggiva (N16, per
  la build 1 14 ore di attesa). La regola provvisoria «nessun commit nel codice dell'app fra `valida` e `beta`» è tolta: il controllo
  ora la fa da sé, più stretta (qualunque commit).]*

## Numero di build del Mac (prossima: 20)

- **Numero di versione e di build:** versione 1.0, come la versione macOS del record. La build del Mac ha la sua serie, distinta
  da quella dell'iPad (App Store Connect Help sull'acquisto universale: le app degli altri sistemi «may each have different
  version numbers and build strings than the iOS app»): la corsia usa l'ultima build del Mac su TestFlight più uno
  (`latest_testflight_build_number(platform: "osx")`), o `SCABOMAC_BUILD_NUMBER` se è dato.

## Controlli prima e dopo il caricamento (Mac)

- **Prima:** note committate (`fastlane mac note_tester`, exit 0), albero pulito; `fastlane mac valida` («VERIFY SUCCEEDED with no
  errors»); niente commit fra `valida` e `beta` (altrimenti il riuso si rifiuta da sé e si rifà `valida`). Prima dell'invio la
  corsia verifica sempre l'identità del pacchetto e stampa la sua carta d'identità (pacchetto d'installazione macOS,
  identificativo, versione, build, commit d'origine).
- **Dopo:** regola fissa, punto 3 (`asc_build_mac.rb`: build del Mac MAC_OS comparsa e VALID, ultima dell'iPad invariata);
  «Cosa testare» identico al file; `log stream` fermati per PID; i simboli (dSYM) accanto al pacchetto, in
  `build/distribuzione/simboli_<versione>_<build>` (ignorata da git), copiati nel laboratorio.

## Errori noti e lezioni (Mac)

- **La piattaforma macOS nel record** è stata aggiunta il 2026-11-12 con l'API di App Store Connect (`POST /v1/appStoreVersions`,
  piattaforma `MAC_OS`, versione 1.0: «Add a new App Store version or platform to an app»); nessun passo sul sito. Dopo il primo
  caricamento di una build del Mac la piattaforma non si toglie più (App Store Connect Help, «Add platforms»).
- **La firma, creata una volta il 2026-11-12** (match in scrittura, script di laboratorio): il profilo del Mac e il certificato
  del pacchetto stanno ora nel deposito dei certificati, accanto a quelli dell'iPad. **Gotcha:** con `type:
  "mac_installer_distribution"` da solo match 2.236.1 chiede al portale un altro Apple Distribution (ce ne sono già tre: Apple
  risponde 409 «You already have a current Distribution certificate…»); il certificato del pacchetto va chiesto come
  `additional_cert_types: ["mac_installer_distribution"]` del profilo Mac App Store. E la variabile del percorso della chiave
  `APP_STORE_CONNECT_API_KEY_PATH` va tolta dall'ambiente dopo aver letto la chiave: sigh la legge come `api_key_path`, in
  conflitto con `api_key`.
- **Mentre la finestra del portachiavi è aperta** le app lanciate non diventano attive: i test che lanciano l'app (da fuori e
  d'interfaccia) vanno rossi per l'ambiente, non per il codice (giro del 2026-11-12). Con la lista di partizione impostata (parte
  comune) la finestra non dovrebbe più comparire (non verificato).
- **Il caricatore** dava lo stesso errore del file di ripresa dell'iPad (build 1-7; dalla 8 non più): parte comune, «Dopo il caricamento».
- **La prova esterna (dal 2026-11-18, build 2).** Il gruppo esterno «ScaboPDF Prova esterna» (senza tester) si crea con la chiamata
  diretta `POST v1/betaGroups` (nome, `isInternalGroup: false`, `publicLinkEnabled: false`, relazione con l'app): `create_beta_group`
  di fastlane 2.236.1 manda sempre `publicLinkLimit`, che App Store Connect rifiuta a link spento («Public link limit cannot be
  changed when public link is disabled»). Poi `patch_beta_app_review_detail` (account di prova non obbligatorio, note per la revisione
  in italiano e in inglese), la descrizione della beta (it), `add_beta_groups_to_build` e, come passo a sé,
  `post_beta_app_review_submissions`; lo stato si legge con `v1/betaAppReviewSubmissions?filter[build]=` (il prefisso `v1/` serve).
  Script del laboratorio: `~/Developer/scabopdf-mac-lab/modelli_app/strumenti/asc_prova_esterna.rb <build> [imposta|invia]` (senza
  secondo argomento: sola lettura; non stampa mai i dati di contatto). *[Dal 23 dicembre 2026 uno script solo per iPad e Mac, nel laboratorio
  `giro_correzioni_20261223_df5733f/strumenti/`: `esterni.sh <IOS:n | MAC_OS:n> [imposta|invia]`. Le note per la revisione sono una cosa sola per
  tutta l'app: lo script vecchio, lanciato per il Mac, toglierebbe le istruzioni per l'iPad.]*
- **Approvata non vuol dire distribuita (dal 2026-12-23).** Le corsie caricano con `notify_external_testers: false`, che spegne l'avviso automatico
  ai tester. Con l'avviso spento la build approvata va distribuita a mano (fonte: App Store Connect Help, «Invite external testers», letta il
  2026-12-23: «you must manually distribute the build to testers after it's approved by TestFlight App Review»). Per la 73 dell'iPad non si era fatto.
  Dopo `invia` si lancia quindi `asc_distribuisci_esterni.rb <build> avvisa` se è già BETA_APPROVED, oppure `… automatico` se è ancora in
  revisione. Quanti tester ha il gruppo e se l'avviso è acceso lo dice `asc_gruppo_conteggi.rb`, in sola lettura e senza nomi. Col gruppo vuoto lo
  stato resta BETA_APPROVED anche dopo la distribuzione (campo). Che cosa riceve chi entra dal link pubblico la guida di Apple non lo dice (non
  verificato).

## Un contenitore per due build: sviluppo e TestFlight

- **Un contenitore solo per due build — regola del laboratorio (dal 2026-11-12).** La build di sviluppo (`build/ScaboPDF.app`,
  firma di sviluppo: test, reti, misure) e quella di TestFlight hanno lo stesso identificativo, quindi lo stesso contenitore della
  sandbox sul Mac del maintainer: preferenze, libreria vera, modelli scaricati e diari sono in comune. Per questo: (1) le build di
  sviluppo si aprono SOLO con `--libreria-di-prova` (libreria e preferenze a parte, diario nella cartella della libreria di prova),
  mai sulla libreria vera; (2) la prova di laboratorio del pannello dei modelli (`-ScaboMacProvaPannello`) non toglie più un modello
  che trova già scaricato, e comunque non si lancia senza chiedere dopo l'installazione da TestFlight; (3) i test che lanciano l'app
  (da fuori e d'interfaccia) usano già `--libreria-di-prova`. Separare i due contenitori vorrebbe un identificativo di sviluppo
  distinto: allora la build dei test non sarebbe più la stessa app di TestFlight (decisione per il maintainer nel referto del giro).
- **Anche le preferenze di sistema dell'app sono in comune**, libreria di prova compresa *[dal CARRYOVER, 21 dicembre 2026; corregge il
  «a parte» della voce qui sopra per le preferenze che scrive il sistema]*: una prova d'interfaccia aveva lasciato larga 97 punti la finestra
  principale di chi usa l'app (rimessa com'era). Da allora con la libreria di prova la finestra principale non ricorda la sua misura; una
  prova che cambia altro di condiviso lo rimette a posto da sé, come quella delle altezze di «Modelli e officina».

## Il diario della diagnostica

**Il diario della diagnostica, dove lo legge Code nei giri futuri.** Il pannello «Diagnostica» dell'app Mac (Impostazioni →
«Mostra la diagnostica nel menu Finestra», poi menu Finestra → «Diagnostica…») tiene, se il maintainer lo accende, un diario di soli codici e
numeri in `~/Library/Containers/com.scabo.scabopdf/Data/Library/Application Support/ScaboPDF per Mac/Diagnostica/`, un file per
accensione, `diario_<aaaammgg>_<hhmmss>.txt`, scritto in coda ogni due secondi; si tengono gli ultimi venti. Mai in rete: l'app
non ha il permesso di rete. Code lo legge da lì senza chiedere, ma **solo quella cartella**: elencarla per trovare il diario più
recente va bene, perché contiene solo i diari; mai elencare né cercare altrove nel contenitore, né con ricerche che lo attraversano,
perché contiene collegamenti verso cartelle personali protette. *[Fino al 14 novembre: «solo quel percorso preciso, un file del
diario alla volta»; precisato perché senza elencare la cartella non si sa il nome del diario più recente.]* In alternativa il maintainer
usa «Esporta il diario…» e lo salva nella cartella Download, che è libera.

## Storia delle build del Mac

- **Build 19 del Mac (versione 1.0) — 2027-01-01, commit `aaf2be38` di main** (giro «la voce nei documenti inglesi e le note personali», decisione 60 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.18, sezione 8). Firma di prova del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac note_tester` exit 0;
  `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 23:41; `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, exit 0, dopo la build 83
  dell'iPad: «Latest upload for version 1.0 on osx platform is build: 18», altool «UPLOAD SUCCEEDED with no errors» alle 23:44 (Delivery UUID nel registro della
  corsia); build data ai tester interni alle 23:47. Verifica con la chiave API: build 19 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it)
  identico al file (2.436 caratteri); ultima build dell'iPad invariata (83). **Niente agli esterni.**
- **Build 18 del Mac (versione 1.0) — 2026-12-29, commit `98aeac0f` di main** (giro «arretrati», decisione 58 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.17,
  sezione 8). Firma di prova del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac note_tester` exit 0; `fastlane mac valida`
  exit 0, «VERIFY SUCCEEDED with no errors» alle 06:28; `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, exit 0, dopo la build 82 dell'iPad: «Latest upload
  for version 1.0 on osx platform is build: 17», altool «UPLOAD SUCCEEDED with no errors» alle 06:31 (Delivery UUID nel registro della corsia); build data ai tester
  interni alle 06:34. Verifica con la chiave API: build 18 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file (2.780
  caratteri); ultima build dell'iPad invariata (82). **Niente agli esterni.** È la prima che dichiara l'SDK con cui è fatta: SwiftPM scriveva 26.0, il minimo del
  pacchetto, e ora `build_app.sh` corregge i due eseguibili con `vtool` prima della firma e lo controlla (sull'app spedita: minimo 26.0, SDK 27.3).
- **Build 17 del Mac (versione 1.0) — 2026-12-28, commit `3b5863d4` di main** (giri 7, 6 e 3 del banco di banca e finanza, decisioni 44, 56 e 57 in LAYER2
  § 12.16; `docs/CARRYOVER.md` 3.16, sezione 8). Firma di prova del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac
  note_tester` exit 0; `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 14:49; `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, exit
  0, dopo la build 81 dell'iPad: «Latest upload for version 1.0 on osx platform is build: 16», altool «UPLOAD SUCCEEDED with no errors» alle 14:52 (Delivery
  UUID nel registro della corsia); build data ai tester interni alle 14:54. Verifica con la chiave API: build 17 MAC_OS 1.0, VALID, tester interni
  IN_BETA_TESTING, «Cosa testare» (it) identico al file (3.014 caratteri); ultima build dell'iPad invariata (81). **Niente agli esterni.**
- **Build 16 del Mac (versione 1.0) — 2026-12-28, commit `2da152e4` di main** (giri 1 e 2 del banco di banca e finanza, decisioni 55-57 in LAYER2 § 12.16;
  `docs/CARRYOVER.md` 3.15, sezione 8). Firma di prova del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac note_tester` exit
  0; `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 12:05; `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, exit 0, dopo la build 80
  dell'iPad: «Latest upload for version 1.0 on osx platform is build: 15», altool «UPLOAD SUCCEEDED with no errors» alle 12:08 (Delivery UUID nel registro
  della corsia); build data ai tester interni alle 12:12. Verifica con la chiave API: build 16 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa
  testare» (it) identico al file (2.944 caratteri); ultima build dell'iPad invariata (80). **Niente agli esterni.**
- **Build 15 del Mac (versione 1.0) — 2026-12-23, commit `275d784` di main** (giro «correzioni, residui e pulizia»: «Lettura migliore disponibile»
  per i libri già in libreria, le note dei codici, la frase della guida sulle Impostazioni; decisione 54 in LAYER2 § 12.16; `docs/CARRYOVER.md`
  3.11, sezione 8). Note committate prima della corsia (`fastlane mac note_tester` exit 0). Firma di prova del pacchetto prima della corsia: nessuna
  finestra del portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 21:16. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac
  beta` da main, dopo il caricamento della build 79 dell'iPad: «Latest upload for version 1.0 on osx platform is build: 14», pacchetto riusato
  (build 15, commit `275d784`, albero pulito durante tutta la costruzione), carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`,
  versione 1.0, build 15, commit d'origine `275d784`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 21:19 (Delivery UUID nel
  registro della corsia, nel laboratorio); «Cosa testare» impostato e build distribuita ai tester interni dalla corsia stessa alle 21:22 (exit 0).
  Verifica con la chiave API filtrata per piattaforma: build 15 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al
  file (2.965 caratteri); ultima build dell'iPad invariata (79). **Prova esterna**: build aggiunta al gruppo esterno e mandata alla revisione beta,
  WAITING_FOR_BETA_REVIEW alle 21:33; avviso automatico ai tester acceso intanto (`asc_distribuisci_esterni.rb MAC_OS:15 automatico`); APPROVED e
  BETA_APPROVED alla lettura delle 21:38. Reti: come per la build 79 dell'iPad.
- **Build 14 del Mac (versione 1.0) — 2026-12-23, commit `9d5539e` di main** (giro «manutenzione: i sei difetti e il nome»: le note che non si
  leggevano mai, gli strumenti di Apple in «Modelli e officina»; decisione 53 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.10, sezione 8). Note
  committate prima della corsia (`fastlane mac note_tester` exit 0). Firma di prova del pacchetto prima della corsia: nessuna finestra del
  portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 14:41. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da
  main, dopo il caricamento della build 78 dell'iPad: «Latest upload for version 1.0 on osx platform is build: 13», pacchetto riusato (build 14,
  commit `9d5539e`, albero pulito durante tutta la costruzione), carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`, versione
  1.0, build 14, commit d'origine `9d5539e`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 14:44 (Delivery UUID nel registro della
  corsia, nel laboratorio); «Cosa testare» impostato e build distribuita ai tester interni dalla corsia stessa alle 14:47 (exit 0). Verifica con la
  chiave API filtrata per piattaforma: build 14 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file (2.398
  caratteri); ultima build dell'iPad invariata (78). Solo tester interni. Reti: come per la build 78 dell'iPad.
- **Build 13 del Mac (versione 1.0) — 2026-12-23, commit `97c6e6a` di main** (giro «verifiche e rifiniture»: le spiegazioni delle Impostazioni
  riscritte, la domanda della schermata delle scansioni detta una volta sola, «Ascolta» che dice tutte le frasi del turno; decisione 52 in
  LAYER2 § 12.16; `docs/CARRYOVER.md` 3.9, sezione 8). Note committate prima della corsia (`fastlane mac note_tester` exit 0). Firma di prova del
  pacchetto col certificato del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY
  SUCCEEDED with no errors» alle 06:03. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, dopo il caricamento della build 77 dell'iPad:
  «Latest upload for version 1.0 on osx platform is build: 12», pacchetto riusato (build 13, commit `97c6e6a`, albero pulito durante tutta la
  costruzione), carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`, versione 1.0, build 13, commit
  d'origine `97c6e6a`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 06:06 (Delivery UUID nel registro della corsia, nel
  laboratorio); «Cosa testare» impostato e build distribuita ai tester interni dalla corsia stessa alle 06:08 (exit 0). Verifica con la
  chiave API filtrata per piattaforma: build 13 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file
  (2.666 caratteri); ultima build dell'iPad invariata (77). Solo tester interni. Reti: come per la build 77 dell'iPad (`docs/CARRYOVER.md` 3.9,
  sezione 8).
- **Build 12 del Mac (versione 1.0) — 2026-12-22, commit `83d6ab0` di main** (giro «overhaul grafico, terza tappa»: l'atmosfera Acido,
  la Diagnostica vestita con la tavolozza e i pulsanti dell'app, «Modelli e officina» coi fondi della tavolozza; decisione 51 in LAYER2 §
  12.16; `docs/CARRYOVER.md` 3.8, sezione 8). Note committate prima della corsia (`fastlane mac note_tester` exit 0). Firma di prova del
  pacchetto col certificato del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY
  SUCCEEDED with no errors» alle 05:07. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, dopo il caricamento della build 76 dell'iPad:
  «Latest upload for version 1.0 on osx platform is build: 11», pacchetto riusato (build 12, commit `83d6ab0`, albero pulito durante tutta la
  costruzione), carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`, versione 1.0, build 12, commit
  d'origine `83d6ab0`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 05:10 (Delivery UUID nel registro della corsia, nel
  laboratorio); «Cosa testare» impostato e build distribuita ai tester interni dalla corsia stessa alle 05:13 (exit 0). Verifica con la
  chiave API filtrata per piattaforma: build 12 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file
  (2.559 caratteri); ultima build dell'iPad invariata (76). Solo tester interni. Reti: come per la build 76 dell'iPad (sul codice `169ef21`,
  `docs/CARRYOVER.md` 3.8, sezione 8).
- **Build 11 del Mac (versione 1.0) — 2026-12-21, commit `6942453` di main** (giro «overhaul grafico, seconda tappa»: l'atmosfera
  Ambra, la voce «Atmosfera», l'Elettrico rivisto, i temi dell'iPad sul Mac con la scelta al primo avvio solo per chi è nuovo, i due
  pulsanti in cima com'erano prima dell'overhaul; decisione 49 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.7, sezione 8). Note committate
  prima della corsia (`fastlane mac note_tester` exit 0). Firma di prova del pacchetto col certificato del pacchetto prima della corsia:
  nessuna finestra del portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 23:56.
  `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, dopo il caricamento della build 75 dell'iPad: «Latest upload for version 1.0 on
  osx platform is build: 10», pacchetto riusato, carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`, versione 1.0,
  build 11, commit d'origine `6942453`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 23:59 (Delivery UUID nel registro
  della corsia, nel laboratorio); «Cosa testare» impostato e build distribuita ai tester interni dalla corsia stessa alle 00:03 del 22
  dicembre (exit 0). Verifica con la chiave API filtrata per piattaforma: build 11 MAC_OS 1.0, VALID, tester interni IN_BETA_TESTING,
  «Cosa testare» (it) identico al file (3.158 caratteri); ultima build dell'iPad invariata (75). Solo tester interni. Reti: come per la
  build 75 dell'iPad (sul codice `47f9b23`, `docs/CARRYOVER.md` 3.7, sezione 8).
- **Build 10 del Mac (versione 1.0) — 2026-12-21, commit `248bc27` di main** (giro «overhaul grafico, prima tappa»: l'atmosfera
  Elettrico nella finestra principale, nei libri, nelle Impostazioni con la sezione «Aspetto» e nella guida; la barra del titolo resta
  quella di sistema; decisione 48 in LAYER2 § 12.16; `docs/CARRYOVER.md` 3.6, sezione 8). Note committate prima della corsia (`fastlane
  mac note_tester` exit 0). Firma di prova del pacchetto col certificato del pacchetto prima della corsia: nessuna finestra del portachiavi
  (1 s). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 03:08:32. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da
  main, dopo il caricamento della build 74 dell'iPad: «Latest upload for version 1.0 on osx platform is build: 9», pacchetto riusato
  (build 10, commit `248bc27`, albero pulito per tutta la costruzione), carta d'identità del pacchetto prima dell'invio
  (`com.scabo.scabopdf`, versione 1.0, build 10, commit d'origine `248bc27`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle
  03:12:27 (Delivery UUID nel registro della corsia, nel laboratorio); elaborazione finita alle 03:15:35, «Cosa testare» impostato e build
  distribuita ai tester interni dalla corsia stessa (exit 0). Verifica con la chiave API filtrata per piattaforma: build 10 MAC_OS 1.0,
  VALID, caricata alle 03:14:12, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file (2.679 caratteri); ultima build
  dell'iPad invariata (74). Prima del caricamento, sul codice del Mac della build (`e0e2c13`, da cui `248bc27` cambia una riga di commento
  in una prova e i documenti): prove d'interfaccia del Mac (25, 9 saltate: 7 a richiesta e 2 perché la navigazione da tastiera di sistema è
  spenta; nessun errore), swift test del pacchetto (104 prove di `ScaboMacLettura`, 12 saltate, e 150 di `ScaboMacKit`, 4 saltate), vista
  del Mac verde; i dettagli in `docs/CARRYOVER.md` 3.6, sezione 8. Nessun tester aggiunto; la build non è data al
  gruppo esterno.
- **Build 9 del Mac (versione 1.0) — 2026-12-20, commit `93e012e` di main** (giro «la guida, chiusura e test esterno»: la guida a turni
  con la regola comune, e il riquadro che dice ciò che si sentirà premendo «Ascolta»; decisione 47 in LAYER2 § 12.16; `docs/CARRYOVER.md`
  3.3, sezione 8). Note committate prima della corsia (`fastlane mac note_tester` exit 0, 2.218 caratteri col ritorno a capo finale). Firma
  di prova del pacchetto col certificato del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac valida`
  exit 0, «VERIFY SUCCEEDED with no errors» alle 01:06:42 (build 9, Xcode 27.3 (27C47), SDK macOS 27.3). `SCABOMAC_RIUSA_PACCHETTO=1
  fastlane mac beta` da main, dopo il caricamento della build 73 dell'iPad: «Latest upload for version 1.0 on osx platform is build: 8»,
  carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`, versione 1.0, build 9, commit d'origine `93e012e`, albero
  pulito), altool «UPLOAD SUCCEEDED with no errors» alle 01:09:20 (Delivery UUID nel registro della corsia, nel laboratorio); elaborazione
  finita alle 01:12:30, «Cosa testare» impostato e build distribuita dalla corsia stessa (exit 0). Verifica con la chiave API filtrata per
  piattaforma: build 9 MAC_OS 1.0, VALID, caricata alle 01:10:24, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file;
  ultima build dell'iPad invariata (73). Prima del caricamento, sul codice della build: prove d'interfaccia del Mac (21, 7 saltate, nessun
  errore), swift test del pacchetto (150 prove), banco delle scansioni identico alle build 8 e 7 (234 letture su 234); i dettagli in
  `docs/CARRYOVER.md` 3.3, sezione 8. Nessun tester aggiunto; la build non è data al gruppo esterno.
- **Build 8 del Mac (versione 1.0) — 2026-12-15, commit `8f6a4f3` di main** (il codice dell'app da `5403cf4`; giro «tutorial guidato con
  voce»: la guida con la voce, con la finestra «Guida di ScaboPDF», il menu Aiuto e ⌥⌘G; decisione 47 in LAYER2 § 12.16; `docs/CARRYOVER.md`
  3.1, sezione 8). Note committate prima della corsia (`fastlane mac note_tester` exit 0, 2.785 caratteri col ritorno a capo finale). Firma di
  prova del pacchetto col certificato del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac valida` exit 0,
  «VERIFY SUCCEEDED with no errors» alle 11:23:36 (build 8, Xcode 27.2, SDK macOS 27.2). `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da
  main, dopo il caricamento della build 71 dell'iPad: «Latest upload for version 1.0 on osx platform is build: 7», pacchetto riusato (build
  8, commit `8f6a4f3`, albero pulito per tutta la costruzione), carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`,
  versione 1.0, build 8, commit d'origine `8f6a4f3`, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 11:30:11, Delivery UUID
  `f1300312-dd91-47d7-93e5-204fae2a768d`; elaborazione finita alle 11:33:31, «Cosa testare» impostato e build distribuita dalla corsia
  stessa (exit 0, nessun errore del file di ripresa). Verifica con la chiave API filtrata per piattaforma: build 8 MAC_OS 1.0, VALID,
  caricata alle 11:31:41, tester interni IN_BETA_TESTING, «Cosa testare» (it) identico al file; ultima build dell'iPad invariata (71). Prima
  del caricamento: prove d'interfaccia del Mac (14 eseguite verdi, 9 rifatte la mattina dopo una finestra di sistema che le aveva coperte
  nella notte), swift test del pacchetto, banco delle scansioni identico alla build 7 (234 letture su 234); i dettagli in
  `docs/CARRYOVER.md` 3.1, sezione 8. Nessun tester aggiunto; la build non è data al gruppo esterno.
- **Build 7 del Mac (versione 1.0) — 2026-12-09, commit `1d046fa` di main** (il codice dell'app da `1196c4c`; giro «build 7 del Mac e 70 dell'iPad»:
  il testo chiaro su sfondo scuro e la frase nuova, con la stessa catena dell'iPad; la cura della memoria delle scansioni, la riapertura del PDF ogni 16
  pagine; il sistema minimo macOS 26; LAYER2 § 12.16 decisioni 43-46; `docs/BANCO_OCR.md` § 49.7; `docs/CARRYOVER.md` STATO del 2026-12-09). Note
  committate prima della corsia (`fastlane mac note_tester` exit 0, 3.834 caratteri col ritorno a capo finale). Firma di prova del pacchetto col
  certificato del pacchetto prima della corsia: nessuna finestra del portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no
  errors» alle 18:39:13 (build 7, commit `1d046fa`, albero pulito per tutta la costruzione). `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main,
  dopo il caricamento della build 70 dell'iPad: build 7 calcolata dal record («Latest upload for version 1.0 on osx platform is build: 6»), pacchetto
  riusato, carta d'identità del pacchetto prima dell'invio (`com.scabo.scabopdf`, versione 1.0, build 7, commit d'origine `1d046fa`, albero pulito),
  altool «UPLOAD SUCCEEDED with no errors» alle 18:42:43, Delivery UUID `10be115f-d947-4d14-a2b2-e7beb6a66037`; subito dopo l'errore del file di
  ripresa, corsia uscita con exit 1 prima dell'elaborazione e delle note (atteso). Nessun rilancio: verifica con la chiave API filtrata per
  piattaforma (build 7 MAC_OS 1.0, VALID, caricata alle 18:43:45, tester interni IN_BETA_TESTING), impostato il solo «Cosa testare» (it) dal file
  `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` (`asc_build_mac.rb … imposta`) e riletto: 3.833 caratteri, identico al file. Ultima build dell'iPad
  invariata (70, VALID, note di 3.651 caratteri); conteggio dopo: ultima dell'iPad 70, ultima del Mac 7. Nell'app `LSMinimumSystemVersion` 26.0 e
  `CFBundleVersion` 7, 26.0 anche nel servizio di scaricamento (campo). Simboli in `build/distribuzione/simboli_1.0_7`, copiati nel laboratorio
  (`lettura_mac/mac_testflight/simboli/`). Nessun tester aggiunto; la build 7 non è data al gruppo esterno. Verifiche (CARRYOVER 2.84): banco delle
  scansioni identico al byte alla build 6 (234 letture su 234, con Apple, e GLM dalla cache, sul codice `760dadb`: rispetto a `1196c4c` cambia solo la frase della
  guardia, che scatta solo quando un PDF non lascia niente da leggere); il libro scansionato di 300 pagine col lettore di Apple in 94 s con picco residente
  1,23 GB (build 6: 2,57); gli appunti col testo bianco letti dall'officina, identici agli azzurri; sul codice dell'app di `1196c4c`, prove del pacchetto
  del Mac 150 e 83 (0 fallite) e prove d'interfaccia 19 (6 saltate, 0 fallite; una corsa precedente con un rilievo di contrasto occasionale
  dell'audit, residuo da tenere d'occhio); vista del Mac verde; revisione indipendente «si può fondere».
- **Build 6 del Mac (versione 1.0) — 2026-11-29, commit `27fcecb` di main** (giro «chiusura, misure e correttore», parte 2: la lettura di Apple
  delle scansioni con un tempo massimo di 30 secondi per pagina, un nuovo tentativo e la pagina detta come non letta in tutti i percorsi; una lettura
  migliore con pagine non lette non si offre; la stima del tempo del libro intero con ogni lettore; la memoria chiesta per Xiaomi rivista; LAYER2
  § 12.16 decisioni 38-40; `docs/BANCO_OCR.md` § 49; `docs/CARRYOVER.md` STATO del 2026-11-29). Note committate prima della corsia
  (`fastlane mac note_tester` exit 0, 3.813 caratteri). Firma di prova del pacchetto col certificato del pacchetto prima della corsia: nessuna finestra
  del portachiavi (1 s). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 02:48:44 (build 6, commit `27fcecb`, albero pulito per
  tutta la costruzione). `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, dopo il caricamento della build 69 dell'iPad: build 6 calcolata dal
  record («Latest upload … on osx platform is build: 5»), pacchetto riusato, carta d'identità del pacchetto prima dell'invio, altool «UPLOAD SUCCEEDED
  with no errors» alle 02:51:39, Delivery UUID `9e7b9b94-b99d-43fc-894d-7046c614d6ee`; subito dopo l'errore del file di ripresa, corsia uscita con
  exit 1 prima dell'elaborazione e delle note (atteso). Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 6 MAC_OS 1.0,
  VALID alle 02:55, tester interni IN_BETA_TESTING, esterni READY_FOR_BETA_SUBMISSION), impostato il solo «Cosa testare» (it) dal file
  `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` e riletto: 3.813 caratteri, identico al file. Ultima build dell'iPad invariata (69, VALID, note di
  2.365 caratteri, esterni READY_FOR_BETA_SUBMISSION); conteggio dopo: ultima dell'iPad 69, ultima del Mac 6. Il `log stream` nato durante la
  corsia fermato per PID. Nessun tester aggiunto; la build 6 non è data al gruppo esterno. Simboli in `build/distribuzione/simboli_1.0_6`, copiati nel
  laboratorio (`lettura_mac/mac_testflight/simboli/`). Verifiche sul codice del pacchetto (`0e97857`, il codice dell'app identico a `27fcecb`):
  banco delle scansioni identico al byte alla build 5 (234 letture su 234, banco ed estratti, con Apple e GLM); ScaboMac 146 test (4 saltati, 0
  falliti) e ScaboChain 23; vista del Mac verde; interfaccia del Mac 19 (6 saltati, 0 falliti, compresa la verifica d'accessibilità della scelta del
  lettore); revisione indipendente chiusa («da fondere a coda verde»).
- **Build 5 del Mac (versione 1.0) — 2026-11-28, commit `5ef516d` di main** (giro «scansioni, ricerca e build», livello pieno per le scansioni:
  le scansioni montate sulle regioni di Heron, con la seconda colonna dei libri a due colonne letta e le righe di tabella non più fra le note; la
  griglia delle tabelle contata sull'immagine; Xiaomi-OCR-0 nel motore come voce provvisoria del catalogo, senza scaricamento; LAYER2 § 12.16 decisioni
  30 e 32; `docs/BANCO_OCR.md` § 48; `docs/CARRYOVER.md` STATO del 2026-11-28). Note committate prima della corsia (`fastlane mac note_tester` exit 0,
  2.865 caratteri). **Portachiavi: nessuna domanda.** `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 20:27:38 (build 5, commit
  `5ef516d`, albero pulito per tutta la costruzione; pacchetto SHA-256 che comincia con `328d62b3a577ea29`). `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta`
  da main, partita dopo che la build 68 dell'iPad era elaborata e aveva le note: build 5 calcolata dal record («Latest upload … on osx platform is
  build: 4»), pacchetto riusato (lo HEAD, albero pulito), carta d'identità del pacchetto prima dell'invio, altool «UPLOAD SUCCEEDED with no errors» alle
  20:32:02, Delivery UUID `71a97478-7771-408a-b2c2-df116d3b4208`; subito dopo l'errore del file di ripresa, corsia uscita con exit 1 prima
  dell'elaborazione e delle note (atteso). Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 5 MAC_OS 1.0 caricata alle
  20:33:07, VALID alle 20:34, tester interni IN_BETA_TESTING, esterni READY_FOR_BETA_SUBMISSION), impostato il solo «Cosa testare» (it) dal file
  `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` e riletto: 2.865 caratteri, identico al file. Ultima build dell'iPad invariata (68, VALID, note di
  2.071 caratteri); conteggio dopo: ultima dell'iPad 68, ultima del Mac 5. Il `log stream` nato durante la corsia (20:29:55) fermato per PID. Nessun
  tester aggiunto; la build 5 non è data al gruppo esterno. Simboli in `build/distribuzione/simboli_1.0_5`, copiati nel laboratorio
  (`lettura_mac/mac_testflight/simboli/`, insieme a quelli delle build 3 e 4, che mancavano). Verifiche sul codice del pacchetto: rete del banco delle
  scansioni (prima e dopo, § 48, e il codice di main contro la regola delle colonne di prima: 43 letture su 2.379 cambiano il ruolo di alcune parti,
  11 parole cambiano posto o cadono, misure identiche); rete sul parlato verde (192/192); vista del Mac verde (55/55, identica libro per libro alla rete
  della build 4); ScaboMac 219 test (80 di ScaboMacLetturaTests con 10 saltati, 139 di ScaboMacKitTests con 4 saltati, 0 falliti); interfaccia del Mac
  19 (0 falliti, 6 saltati).

- **Build 4 del Mac (versione 1.0) — 2026-11-22, commit `8d05735` di main** (giro «modulo e sommario», livello pieno per il modulo
  condiviso dell'impaginazione e per il tronco comune: le figure delle pagine col riquadro di ritaglio spostato riconosciute come
  sull'iPad; le pagine di quesiti con le lacune fra parentesi lette, nelle scansioni lette con Apple e nei PDF col testo; LAYER2 § 12.16
  decisioni 26-28; `docs/BANCO_OCR.md` § 45; `docs/CARRYOVER.md` STATO del 2026-11-21 sera). Note committate prima della corsia
  (`fastlane mac note_tester` exit 0). **Portachiavi: nessuna domanda.** `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no
  errors» alle 00:31:55 (build 4, commit `8d05735`, albero pulito per tutta la costruzione; pacchetto SHA-256 che comincia con
  `c037e57719e4d908`). `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main, partita dopo che la build 67 dell'iPad era elaborata:
  build 4 calcolata dal record («Latest upload … on osx platform is build: 3»), pacchetto riusato (lo HEAD, albero pulito), carta
  d'identità del pacchetto prima dell'invio, altool «UPLOAD SUCCEEDED with no errors» alle 00:41:06, Delivery UUID
  `70c0dfee-24c5-4684-8c98-cb87f69342d1`; subito dopo l'errore del file di ripresa, corsia uscita con exit 1 prima dell'elaborazione
  e delle note (atteso). Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 4 MAC_OS 1.0 caricata alle
  00:42:12, VALID alle 00:44, tester interni IN_BETA_TESTING, esterni non coinvolti), impostato il solo «Cosa testare» (it) dal file
  `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` e riletto: 2.461 caratteri, identico al file. Ultima build dell'iPad invariata (67,
  VALID, note di 1.830 caratteri); conteggio dopo: ultima dell'iPad 67, ultima del Mac 4. I `log stream` nati durante le corsie
  (00:30:38 e 00:38:49) fermati per PID; quelli di prima (21:40, non nati da comandi del giro) erano usciti da soli. Nessun tester
  aggiunto. Prova esterna: la build 4 non è data al gruppo esterno (READY_FOR_BETA_SUBMISSION); secondo App Store Connect Help solo
  la prima build di una versione richiede la revisione completa e le successive possono non richiederla (la build 2, versione 1.0,
  è approvata). Verifiche sul codice del pacchetto: rete sul parlato verde (192/192), vista del Mac verde (55/55; delle 36 righe
  dell'estrattore cambia solo quella di v39, con la figura nuova), ScaboMac 194 test (0 falliti, 5 saltati), interfaccia del Mac 19
  (0 falliti, 6 saltati), rete del banco delle scansioni (prima e dopo, § 45).

- **Build 3 del Mac (versione 1.0) — 2026-11-21, commit `4e470ce` di main** (giro «migliorie del banco nelle app», livello pieno per la
  via delle scansioni del Mac con la rete del banco: tabelle delle scansioni annunciate come sull'iPad; GLM senza la guardia stretta,
  cioè la variante B col filtro della notazione e la protezione dagli anelli, con la guardia di prima solo dove GLM si ferma presto; il
  segno di paragrafo; LAYER2 § 12.16 decisioni 23-25 con l'esito; `docs/BANCO_OCR.md` § 44; `docs/CARRYOVER.md` STATO del 2026-11-21).
  Note committate prima della corsia (`fastlane mac note_tester` exit 0, 2.699 caratteri). **Portachiavi: nessuna domanda.** `fastlane
  mac valida` exit 0, «VERIFY SUCCEEDED with no errors» alle 18:29:35 (versione 1.0, build 3, Xcode 27.2, SDK macOS 27.2).
  `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main: build 3 calcolata dal record («Latest upload … on osx platform is build: 2»),
  pacchetto riusato (commit `4e470ce3af23`, lo HEAD, albero pulito), altool «UPLOAD SUCCEEDED with no errors» alle 18:32:39, Delivery
  UUID `44d2ef6d-7b30-4296-929e-cfe879a32350`; subito dopo l'errore del file di ripresa, corsia uscita con exit 1 prima
  dell'elaborazione e delle note (atteso, dalla build 62). Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 3
  MAC_OS 1.0 caricata alle 18:33:33, VALID, tester interni IN_BETA_TESTING, esterni non coinvolti), impostato il solo «Cosa testare»
  (it) dal file `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` e riletto: 2.699 caratteri, identico al file. Pacchetto di 169.854.253
  byte, SHA-256 che comincia con `946314237e27d0c8`. Ultima build dell'iPad invariata (66, VALID, note di 2.013 caratteri); conteggio
  dopo: ultima dell'iPad 66, ultima del Mac 3. Il `log stream` nato durante la corsia (altool) fermato per PID. Nessun tester aggiunto.

- **Build 2 del Mac (versione 1.0) — 2026-11-18, commit `d4d4d60` di main** (giro «modelli e scansioni», livello pieno per la catena
  condivisa e leggero per l'app Mac: le scansioni lette sul Mac, la lettura migliore che arriva da sola, le scelte nella schermata
  dell'elaborazione, il catalogo misurato, i titoli definitivi; LAYER2 § 12.16 decisioni 19-22; `docs/CARRYOVER.md` STATO del
  2026-11-18). **Portachiavi: nessuna domanda** (firma dell'app con «Apple Distribution» in meno di un secondo, 23:27:24-25, pacchetto
  firmato alle 23:27:26: la lista di partizione del 14 novembre regge). `fastlane mac valida` exit 0, «VERIFY SUCCEEDED with no
  errors» alle 23:28:45. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main: build 2 calcolata dal record («Latest upload … on
  osx platform is build: 1»), pacchetto riusato (commit `d4d4d607421b`, lo HEAD, albero pulito), altool «UPLOAD SUCCEEDED with no
  errors» alle 23:31:57, Delivery UUID `f68088c3-7820-43ef-81e8-1f9458bb8caa`; subito dopo l'errore del file di ripresa, corsia uscita
  con exit 1 prima dell'elaborazione e delle note. Nessun rilancio: verifica con la chiave API filtrata per piattaforma (build 2
  MAC_OS 1.0 caricata alle 23:32:49, VALID alle 23:34, tester interni IN_BETA_TESTING), impostato il solo «Cosa testare» (it) dal
  file `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` e riletto: 3.424 caratteri, identico al file. Pacchetto di 169.784.231 byte,
  SHA-256 che comincia con `9991152ec63b562a`. La build 66 dell'iPad intatta (VALID, IN_BETA_TESTING, note di 2.013 caratteri);
  conteggio dopo: ultima dell'iPad 66, ultima del Mac 2. **Prova esterna:** creato il gruppo esterno «ScaboPDF Prova esterna» (id
  `8718ee35-5a32-4bac-8f36-aa10e7465513`, senza tester); revisione beta: account di prova non più obbligatorio, nome e password
  cancellati (autorizzato dal maintainer il 18 novembre), contatto e email per i commenti lasciati com'erano, note per la revisione in
  italiano e in inglese (847 caratteri); descrizione della beta (it, 309 caratteri); build 2 aggiunta al gruppo e mandata alla
  revisione beta di Apple: **WAITING_FOR_REVIEW** alle 23:39 del 18 novembre. Il `log stream` nato durante il caricamento fermato per
  PID, quello della convalida uscito da solo; dopo, nessuno. Simboli in `app/macos/ScaboMac/build/distribuzione/simboli_1.0_2`
  (ignorata da git) e nel laboratorio (`~/Developer/scabopdf-mac-lab/lettura_mac/mac_testflight/simboli/`). Verifiche sul codice del
  pacchetto: rete sul parlato verde (192/192), vista del Mac identica alla vista dell'iPad su 55 libri su 55 con la sola eccezione
  dichiarata dei titoli (esiti uguali al giro precedente), ScaboMac 166 test (0 falliti, 14 saltati), FuocoDaFuori 9 su 9,
  interfaccia del Mac 18 (0 falliti, 3 saltati: i due percorsi solo tastiera, con la navigazione da tastiera del sistema spenta, e lo
  scaricamento a richiesta).

- **Build 1 del Mac (versione 1.0) — 2026-11-13, commit `193cb29` del ramo `feat/mac-testflight`, poi in main** (giro «ScaboPDF per
  Mac su TestFlight», livello di verifica leggero: l'identificativo dell'iPad, la piattaforma macOS nel record dell'iPad, il pannello
  «Diagnostica» col diario, le quattro varianti dei titoli con la C predefinita, il modo di distribuzione e la corsia del Mac;
  `docs/CARRYOVER.md` STATO del 2026-11-12/14, LAYER2 § 12.16 decisioni 15-18, DISEGNO § 8, § 10 e § 11). Xcode 27.2 (27B52).
  Pacchetto assemblato e firmato il 12 novembre alle 20:55 (finestra del portachiavi risposta il 13 alle 11:20), 169 612 324 byte,
  SHA-256 che comincia con `868ffbe4e2644e20`; `fastlane mac valida` exit 0, poi «VERIFY SUCCEEDED with no errors» alle 11:24 sullo
  stesso pacchetto. `SCABOMAC_RIUSA_PACCHETTO=1 fastlane mac beta` da main: build calcolata dal record («Using initial build number
  of 0»), pacchetto riusato («nessun cambiamento del codice da allora»), altool «UPLOAD SUCCEEDED with no errors» alle 11:31:41,
  Delivery UUID `d2f721ab-de78-45a0-a418-f8e60d6b5812`; subito dopo l'errore del file di ripresa del caricatore, come per le ultime
  cinque build dell'iPad, corsia uscita con exit 1 prima dell'elaborazione e delle note. Nessun rilancio: verifica in sola lettura con
  la chiave API filtrata per piattaforma (build 1 MAC_OS 1.0 caricata alle 11:32:55 ora italiana, VALID alle 11:34:36, tester interni
  IN_BETA_TESTING), impostato il solo «Cosa testare» (it) col testo di `app/macos/ScaboMac/fastlane/COSA_TESTARE.txt` e riletto: 2 384
  caratteri, identico al file. La build 66 dell'iPad intatta (VALID, IN_BETA_TESTING, note di 2 013 caratteri); conteggio dopo:
  ultima dell'iPad 66, ultima del Mac 1. Il `log stream` nato durante la corsa fermato per PID, quello della validazione delle 11:23
  uscito da solo; dopo, nessuno. Simboli (dSYM, stesso UUID del binario) in `app/macos/ScaboMac/build/distribuzione/simboli_1.0_1`
  (ignorata da git) e nel laboratorio (`~/Developer/scabopdf-mac-lab/lettura_mac/mac_testflight/simboli/`). Verifiche sul codice del
  pacchetto: rete sul parlato verde (192/192), vista del Mac identica alla vista dell'iPad su 55 libri su 55 con la sola eccezione
  dichiarata dei titoli, ScaboMac 136 test (0 falliti, 4 saltati), interfaccia del Mac 15 (0 falliti, 5 saltati). Riverificata in
  sola lettura il 14 novembre: VALID, note identiche.

---

## In una riga

**iPad:** ambiente comune → `cd app/ios` → note committate → `fastlane beta` → regola fissa, punto 3.
**Mac:** ambiente comune → `cd app/macos/ScaboMac` → note committate → `fastlane mac valida` → `SCABOMAC_RIUSA_PACCHETTO=1
fastlane mac beta` → regola fissa, punto 3. Tutto già configurato; niente Xcode aperto, niente ID Apple.
