# Regole dei giri

> Nato il 27 dicembre 2026 (giro «riordino dei documenti»). Raccoglie le regole di **ogni giro di lavoro**, prese dai brief
> degli ultimi giri, dalla sezione 6 del CARRYOVER 3.12 e dalle note di lavoro. **I prompt dei giri dicono «valgono le regole di
> `docs/REGOLE_DEI_GIRI.md`» e scrivono solo ciò che è nuovo.** Un brief può restringere, allargare o cambiare una regola: vale il brief.
>
> **Perché queste regole**: il maintainer è cieco, lavora con VoiceOver e lascia il Mac per ore. Le richieste devono arrivare all'inizio, i
> giri devono finire da soli, e niente deve toccare i suoi dati personali, la sua libreria vera o il testo dei volumi protetti.
>
> Ogni regola sta in un posto solo. Quelle scritte altrove qui non si ripetono, e valgono sempre:
>
> - **`CLAUDE.md` del repo**: niente menu né scelte a elenco; chi decide che cosa e come si chiede; prudenza (cartelle protette mai nei
>   comandi, documenti con Write ed Edit, niente `sudo`, dialoghi e password, codici d'uscita, cancellazioni, code staccate, etichette di
>   prova); convivenza col maintainer sul Mac; dati di misura che non si buttano; fixture, commit di pulizia, commit e push, caricamento su
>   TestFlight solo su richiesta; disciplina dello schema.
> - **`~/.claude/CLAUDE.md`**: cartelle personali protette e libere, anche per i sotto-agenti.
> - **`docs/RELEASE_TESTFLIGHT.md`**: la regola fissa di ogni caricamento, le note «Cosa testare», gli errori dopo il caricamento, la prova
>   esterna, il contenitore in comune del Mac e il diario della diagnostica.
> - **`docs/LAYER2_PRODUCT_DECISIONS.md`**: il prodotto (per esempio: un'annotazione non si sposta mai in silenzio, § 12.14).

## 1. Apertura del giro

- **Il brief si salva subito**, con Write, come `BRIEF.md` nel laboratorio del giro
  (`~/Developer/scabopdf-mac-lab/giro_<tema>_<aaaammgg>_<commit>/`). Se la sessione si compatta, si rilegge da lì. Nello stesso
  laboratorio stanno diario, registri, uscite, misure e `REFERTO.md`.
- **Si legge**: questo documento, il CARRYOVER (domande, coda, laboratori), ciò che il brief indica. Se il brief indica sezioni precise,
  solo quelle; le misure già fatte non si ripetono.
- **Si portano a termine tutte le parti** del brief.
- **Raccolta dei permessi (2026-10-19).** Prima di ogni altro lavoro si elenca tutto ciò che può chiedere un'autorizzazione o un intervento
  del maintainer (regole «ask», accessi fuori dal repo e dai laboratori, scaricamenti, simulatori e VoiceOver nelle prove, firma e
  portachiavi, deposito dei certificati, push, App Store Connect, caricamento, dialoghi di sistema) e **lo si provoca subito**, con
  operazioni innocue e reali, mentre è presente (per esempio `git push --dry-run` o il push del ramo, `git ls-remote` dei certificati, una
  firma di prova per impronta con ciascuna «Apple Distribution», una lettura in sola lettura di App Store Connect, `xcodebuild
  -checkFirstLaunchStatus`, una prova breve d'interfaccia con VoiceOver vero). Se il brief vieta le firme, non si provocano. Poi un
  messaggio breve che comincia con **«HO TUTTO, VADO A LAVORARE»**, con la durata stimata e quando servirà di nuovo (o che non servirà più
  fino al referto). Ciò che il maintainer nega non si aggira. Una richiesta imprevista a giro avviato si annota, si va avanti col resto e
  nel referto si dice che è arrivata tardi e perché. L'esito delle richieste si controlla nel registro della sessione
  (`permissionDecision`). Le regole «ask» confrontano il testo dei comandi e su più righe possono sfuggire: quel varco non si usa mai.
- **Il carico del Mac prima delle parti pesanti (2026-12-12).** Si giudica dal processore libero e dalla pressione della memoria, non dal
  carico medio, con `~/Developer/scabopdf-mac-lab/giro_manutenzione_20261212_652d323/strumenti/misura_carico.sh`. Le parti pesanti partono
  solo dopo due misure a dieci minuti l'una dall'altra, ciascuna con almeno il 40 per cento di processore libero, la memoria normale, e
  solo col Mac in carica. Il lavoro silenzioso parte subito.
- **Se tempo o quota non bastano**, si segue l'ordine del brief, si chiude bene ciò che è avviato e nel referto si scrive che cosa resta:
  meglio meno e verificato.

## 2. Fermarsi e chiedere

- Oltre alle domande che il `CLAUDE.md` riserva al maintainer, ci si ferma per **una rete di fedeltà che fallisce** e per **una scoperta che
  cambia la natura del compito**.
- Le scelte tecniche di chi lavora vanno verso completezza, solidità, lungo termine e ambizione.
- **Se due richieste del brief si scontrano (2026-12-09)**: la strada più prudente (quella che non cambia ciò che oggi funziona), avanti, e
  nel referto che cosa si scontrava e perché quella strada.
- **Le domande vanno in fondo (2026-12-09).** Quando si aspetta una risposta, l'ultimo messaggio finisce con la domanda intera, che si
  capisce senza leggere i messaggi di prima: che cosa decidere, le strade, la raccomandazione.
- **Le regole globali** (`~/.claude/CLAUDE.md`) non le scrive chi lavora: una proposta va al maintainer.

## 3. Il Mac, i simulatori, il sistema

- **Niente debugger (2026-12-22)** né strumenti che si attaccano a un processo o che chiedono la password di sistema. Al primo avviso di
  macOS ci si ferma, si annota e non si riprova.
- **Gli altri progetti non si toccano**: processi, simulatori e build degli altri agenti (per esempio Lumar Bench e VigilBank), né il
  `caffeinate` del maintainer.
- Il `caffeinate` del giro si lega alla coda con `-w` e si controlla con `pmset`; il Mac resta in carica, col coperchio aperto.
- **Rete di casa.** Se cade, la finestra d'accesso del Wi-Fi può coprire le app: alla ripresa si ricontrollano le prove girate in quel
  tempo e si rifanno quelle cadute per la finestra.
- **Simulatori.** Prima di avviarne uno si verifica che il CrashReporter non mostri finestre (`DialogType none`), e se serve lo si
  reimposta; se una finestra compare lo stesso, se ne trova la causa e la si risolve o la si aggira senza chiedere (senza chiuderla).
  Si spengono alla fine di ogni uso, **solo i propri, per UDID** (mai `simctl shutdown all`), poi
  `app/ios/scripts/pulisci_sfondi_simulatore.sh <UDID>` (2026-12-07; le reti lo fanno da sé; `--spenti` per gli altri, a simulatori spenti).
  Prima di un simulatore che usa la libreria si svuota quella delle prove d'interfaccia. Prima di una suite VoiceOver dev'essere spento.
- **Le prove con VoiceOver acceso parlano dagli altoparlanti del Mac: prima si avvisa il maintainer (2026-12-29).** Un modo di tenerle mute senza toccare il
  volume del Mac non c'è: ogni simulatore ha un file col suo volume (`data/var/run/simulatoraudio/audiosettings.plist`), ma lo riscrive a ogni avvio e non lo
  rilegge mentre è acceso (provato su iPadOS 27). Di notte, o col via libera, si dice nel diario quando cominciano e quando finiscono; di giorno si avvisa nel
  terminale prima di lanciarle, con la durata.
- **Niente tasti sintetici né controllo dell'accessibilità di altre app fuori da XCTest.** Un giro dell'albero da fuori salta la barra dei
  menu, che contiene dati personali.
- **Binari scaricati (2026-10-05)**: si eseguono solo con fonte ufficiale e impronta pubblicata (o compilati dal tag), con la firma dove
  esiste. Niente sonde impacchettate come `.app`, niente `-skipMacroValidation`.
- **Impostazioni di sistema, password e chiavi**: le impostazioni di sistema non si cambiano; le password non si chiedono né si scrivono; le
  chiavi private non si leggono (le chiavi dei servizi si leggono dal loro file e non compaiono mai in chiaro). La modalità di automazione
  delle prove del Mac vuole la password del maintainer: non la si chiede. Nel dubbio non si tocca.
- **Commit prima dei passi rischiosi.** Uno script bash che sta girando non si modifica (bash lo legge per posizione; quella di macOS è la
  3.2: una variabile seguita da un carattere non ASCII va fra graffe).
- **ScaboPDF per Mac.** Quando il maintainer sta usando l'app di TestFlight (lo dice il brief): non aprirla né chiuderla, non compilare né
  lanciare la build di sviluppo, niente prove che aprono l'app, contenitore intoccato.
- **Le build di sviluppo si aprono solo con `--libreria-di-prova` (2026-12-27)**, mai sulla libreria vera, che è la stessa dell'app di
  TestFlight: il perché e ciò che resta in comune stanno in `RELEASE_TESTFLIGHT.md`, «Un contenitore per due build».
- **L'audio della guida (2026-12-27).** Nei giri che lo toccano si usano la voce Giulia (`7itfebRFmfmZSBSR31JR`) ed Eleven v4, con le impostazioni
  di sempre (quelle di `elevenlabs.py`, CARRYOVER § 5), entro il tetto di crediti scritto nel brief e rifacendo solo le frasi che cambiano. La
  chiave si legge dal suo file e non si scrive mai in chiaro.
- **Modelli pesanti in locale**: una corsa per volta, con le guardie di swap e disco che il brief fissa (nel banco di finanza: fermarsi se
  lo swap cresce di più di 1 GB al minuto o se il disco libero scende sotto i 100 GB).

## 4. Il lavoro sul codice e sulla lettura

- **Anche il codice e i messaggi dei commit** si scrivono solo con Write ed Edit, mai con script passati al Terminale (il `CLAUDE.md` lo
  dice per i documenti).
- **Come si cura la lettura**: si toglie la causa, mai un cerotto a valle; il testo estratto è intoccabile; precisione prima del recupero
  (nel dubbio non si fonde); non si rompe il buono per il marginale.
- **VoiceOver dice e fa esattamente le stesse cose**, salvo ciò che le cure del giro correggono o aggiungono; lo conferma la rete del
  parlato, con `--vista`.
- La struttura si giudica **contro la pagina del PDF**; al maintainer solo domande d'orecchio brevi.
- I volumi si usano dalle copie del laboratorio.

## 5. Git e pubblicazione

- Un **ramo nuovo da main**, pubblicato a ogni voce conclusa; la fusione solo **in avanti veloce**; poi il ramo si cancella, in locale e in
  remoto, e su origin resta solo main.
- Con un'altra istanza nello stesso repo: `git add <file>`, mai `git add .`.
- **Niente testo dei volumi** nel repo, nei commit, nei nomi dei rami, nei test, nei referti e nella memoria; niente nomi d'autore, titoli o
  nomi dei file d'origine (decisione 42). I testi delle prove si inventano.
- **Prima di ogni push**, sull'intervallo da pubblicare:
  `pipeline/.venv/bin/python ~/Developer/scabopdf-gen-lab/studio_mirato/strumenti/controllo_testo_studio.py <base>..HEAD` e
  `bash ~/Developer/scabopdf-mac-lab/lettura_mac/mac_testflight/strumenti/controllo_segreti.sh <base>..HEAD`, **letti per intero** (i
  riscontri stanno sopra il riassunto). Per i documenti che parlano dei volumi v53-v83 anche
  `controllo_testo_nuovi.py <laboratorio> git <base>..HEAD`, nel laboratorio del banco di finanza.
  Il push parte **solo con tutti a zero**, in un comando a parte, con lo script che spinge a controlli zero (la copia di `pubblica.sh` e
  `pubblica_main.sh` del giro). Gli UUID segnalati si guardano (i Delivery UUID non sono segreti). Una frase italiana comune di cinque
  parole può far scattare il controllo: la si riformula e si corregge il commit non ancora pubblicato (`--amend`, o `git reset --mixed
  <ultimo pubblicato>` e nuovo commit).

## 6. Reti e verifiche

- **Il livello di verifica lo dà il brief**, per parte: *leggero* (tocca solo una parte, l'altra non cambia di un byte; per la catena una
  generazione sola, iOS 27), *medio*, *pieno* (la lettura cambia: reti complete sulle due generazioni e suite sui quattro simulatori sul
  codice finale, o si dichiara ciò che non si è rifatto).
- **Le reti girano sul codice finale**, in proporzione a ciò che si tocca; il referto dice quali si saltano e perché. Non si saltano mai:
  - quelle della **catena toccata da una cura** (generazioni, annotazioni);
  - quella delle **cure mirate**, in ogni giro che tocca la catena finché il registro ha voci (`app/ios/scripts/rete_cure_mirate.sh`,
    `docs/CURE_MIRATE.md`);
  - quella del **parlato**, in ogni giro che tocca vista, parlato, rotori, azioni o segnali (`rete_parlato.sh`, con `--vista` se cambia la
    vista dell'iPad; ciò che VoiceOver dice viene da una fonte sola, ScaboCore `ReadingSpeech`);
  - quella della **vista del Mac**, se si tocca la lettura del Mac, il parlato o la catena (`rete_vista_mac.sh`: verde solo con tutti i libri,
    vista identica, niente di non misurato e letture dell'app del Mac identiche al byte a quelle congelate; dopo un cambio voluto e giudicato
    il riferimento si rifà con `--congela-app`). `confronto_letture_ipad_mac.sh` resta la prova a livello di catena.
- **Una rete non dice verde senza aver controllato (2026-11-10)**: lo schema `app/ios/scripts/generazioni/esiti_passi.sh` vuole, per ogni
  passo, uscita 0 e uscite attese; un passo escluso è «non previsto», col motivo; la prova al contrario
  `SCABO_RETE_GUASTO=ferma:<passo>|togli:<passo>` deve finire rossa con quel nome.
- **Una rete o una prova vale se è stata vista rossa (2026-12-22)**: chi ne scrive o ne cambia una la prova con un guasto voluto in un albero
  di lavoro a parte, dopo aver misurato che il guasto cambi davvero qualcosa; corsa sana verde e corsa col guasto rossa, nel passo giusto e
  per la ragione giusta. I guasti non si pubblicano mai.
- **Una richiesta per ogni cattura (dal 29 dicembre 2026).** Le reti dicono alla prova che cattura dove sta la sua richiesta con una variabile d'ambiente
  (`TEST_RUNNER_SCABO_EXTRACTION_REQUEST`, e `…_REGIONS_REQUEST` per i riquadri); senza la variabile le prove di cattura si saltano, e un file con quel nome in
  `/tmp` non conta più. Così una suite dell'app può girare mentre una rete cattura, su un altro simulatore. Resta: due reti insieme non catturano sullo
  stesso simulatore, e non si tocca ScaboCore mentre una rete ricompila.
- Il banco delle reti sta fuori dal repo: nel repo i 52 volumi sono solo sigle e impronte (`app/ios/scripts/generazioni/banco_volumi.json`).
- **Revisione indipendente prima di ogni build**, con un sotto-agente nuovo che riceve il codice o il diff, non le conclusioni, e che
  riconta i numeri dei documenti. Si va a passate fino a una pulita, al massimo quante ne dà il brief. Le prove d'unità dell'app si fanno
  prima della revisione; le reti lunghe dopo l'ultima.

## 7. TestFlight

- Le build partono solo con le reti verdi sul codice fuso in main. Se il tetto arriva prima, si fonde ciò che è completo e coerente, non si
  carica e lo si riferisce. Agli esterni solo se il brief lo dice.

## 8. Chiusura e referto

- **Pulizia di fine giro**: si fermano tutti i processi e le shell avviati, si tolgono gli alberi di lavoro dei guasti, si spengono i propri
  simulatori per UDID, si verifica che il repo sia pulito e allineato e si scrive che non resta niente di attivo.
- **A fine giro le uscite si archiviano e gli originali si tolgono (2026-12-29, decisione del maintainer).** L'originale si toglie solo dopo aver riaperto
  l'archivio e ricontrollato **tutte** le impronte: nessun file in meno, nessuno in più, nessuno diverso. L'archivio è un deposito solo per tutti i giri, che
  riconosce le parti ripetute; come si archivia e come si riapre sta in `~/Developer/scabopdf-mac-lab/archivio_giri/LEGGIMI.md`. Così «i dati di misura non si
  buttano» resta vero: il posto dove si conservano è l'archivio. Restano fuori i riferimenti che le reti leggono oggi, i simboli delle build e ciò che uno
  strumento in uso chiama per nome.
- **Ciò che si riapre da un archivio si toglie a fine sessione**: l'originale è nell'archivio, la copia riaperta no.
- **Il referto dice lo spazio libero vero a inizio giro e a fine giro** (`diskutil info /System/Volumes/Data`, «Container Free Space»), non la somma delle cartelle:
  `du` e il Finder contano ogni clone per intero.
- **Si aggiornano** i documenti che il giro rende vecchi (CARRYOVER, LAYER2 per le decisioni, `RELEASE_TESTFLIGHT.md` per le build,
  `INDICE.md` se un documento nasce o cambia posto) e le note di lavoro.
- **Il referto** è tecnico, preciso e compatto, rivolto all'interlocutore che lo traduce, salvato come `REFERTO.md` nel laboratorio: per
  ogni parte che cosa si è fatto e come è verificato, le reti fatte e quelle saltate, le decisioni prese col motivo, che cosa resta; in
  fondo, solo se servono, le domande, in prosa, con la raccomandazione. Il messaggio finale porta gli hash, il destino del ramo, l'esito di
  ogni parte, i numeri delle verifiche, i rilievi, ciò che resta e le decisioni.
- **Messaggi, aggiornamenti e referto sempre in italiano** (anche quando il referto è «per l'interlocutore»).
