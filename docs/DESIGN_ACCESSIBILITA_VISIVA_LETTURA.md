# Design — Sistema di accessibilità visiva della lettura

> **AGGIORNAMENTO DEL 20 DICEMBRE 2026 (decisione 48).** Il disegno di questo documento resta: i preset, gli assi, la Fonte dell'aspetto,
> la verità sui filtri, la clausola di non degrado. Sono invece superati i **nomi e i valori** che citava allora: `Tokens.swift`,
> `ThemeResolution.swift`, la chiave `themeSelection` e `resolveThemeId` non ci sono più, e i colori (il fondo `#0A0A0A`, la palette
> Okabe-Ito degli accenti) hanno lasciato il posto alle tavolozze delle atmosfere (`ScaboCore/Atmosphere.swift`; SPECS § A.2). Vale per la
> nota di stato qui sotto e per i §§ 1, 3.1, 5.1 e 5.2. Come si innestano le atmosfere: § 9.

> **AGGIUNTA DEL 22 DICEMBRE 2026.** I §§ 2-7 sono il disegno di luglio. Alcune cose sono rimaste sulla carta o sono cambiate; nell'app di
> oggi è così:
>
> - su iPhone e iPad il tema muove la spaziatura e, in Comfort, la larghezza della riga; dal 29 dicembre (build 82, decisione 50) «Testo grande»
>   muove anche la dimensione del testo dei libri, una volta, alla scelta; sul Mac ingrandisce tutte le scritte finché è scelto;
> - la spaziatura ha quattro profili con un nome, senza cursori; i valori di WCAG 1.4.12 non fanno da pavimento. Comfort e Ipovisione partono
>   dalla «Comoda», Standard e Calma dalla «Standard»;
> - per il colore ci sono due scelte: «Colori distinti», già sicuri per la visione dei colori, e «Senza colore»;
> - il grado di differenziazione dei ruoli non c'è: si calcolava, nessuna vista lo leggeva, e dal 29 dicembre è tolto dal codice. Nel testo di iPhone e iPad barre, riquadri e titoli hanno la
>   stessa forma in ogni tema, e solo «Calma» toglie il colore ai titoli e il fondo ai riquadri. «Differenzia senza colore» quindi non cambia
>   niente di ciò che si vede: i segnali che non sono colore ci sono sempre;
> - di serie c'è «Segui il sistema», dove lo scuro è la famiglia Notte e il chiaro è Bruma; con Aumenta contrasto gli scuri passano al nero e i
>   chiari tengono lo sfondo (§ 9.1);
> - nelle Impostazioni la Fonte e il preset sono una lista sola di cinque temi; la dimensione del testo non è lì, ma nella barra del lettore.
>   Su iPhone e iPad ciò che si sceglie nelle Impostazioni si vede riaprendo il libro; sul Mac il libro aperto lo segue subito;
> - lo schermo diviso è nell'app, su iPad.

> **STATO — IMPLEMENTATO come blocco coeso (2026-07-11, branch
> `feature/visual-accessibility`).** Il maintainer ha approvato il design e sciolto
> i quattro bivi del § 8: quattro preset (Calma inclusa), Comfort + «Aumenta
> contrasto» = crema mantenuta + testo massimo, collisione d'accento risolta **alla
> radice** con una **scelta tema alla prima apertura** (accenti sicuri per la
> visione dei colori di serie), guida di lettura **inclusa ora**. In più, requisito
> del maintainer: la schermata di prima apertura è **pienamente accessibile a
> VoiceOver** (descrizioni parlate, comprensibile senza vedere i colori). Realizzato:
> `ScaboCore/ReadingStyle.swift` (seam puro + palette Okabe-Ito verificate WCAG +
> resolver con la precedenza del § 2), `Preferences` estese, `ReadingAppearance`
> (ponte hex→UIColor + trait onesti + Fonte dell'aspetto sulla finestra),
> `ContinuousReadingView` cablata (palette/spaziatura/box-ruolo mai-solo-colore/guida,
> un unico builder in misura e resa → `misurato == reso`), `SettingsViewController`
> riscritto + `FirstOpenThemeChooserViewController`. Reti verdi: **668 test**
> (ScaboCore 548 + App 120), **v13 byte-identico** al freeze build-19
> (`c0e9877…eaedd`, verificato per costruzione e via shasum), AKN 13/13, memoria
> invariata (nessuno stato per-elemento aggiunto). Nessun file di
> pipeline/estrazione/classificazione/emissione toccato. **Branch di feature: nessun
> merge senza il via del maintainer; build caricata su TestFlight per il collaudo.**


**Giro di PROGETTAZIONE (su carta). Nessuna implementazione: nessun codice di
funzione, nessun branch, nessuna build.** Documento di design coeso che siede
sopra `docs/ANALYSIS_ACCESSIBILITA_VISIVA_LETTURA.md` (la fase esplorativa: la
ricerca sugli standard, la mappa dei conflitti, il modello a modalità, l'innesto
sulla finestra, le sei decisioni aperte del § 11 di quel documento). Qui quelle
decisioni vengono **risolte in un disegno unico**; i pochi bivi che restano
davvero al maintainer sono raccolti in fondo (§ 8) per un'unica approvazione. Dopo
l'approvazione, un secondo giro implementerà il blocco intero.

**Metodo.** Ogni affermazione tecnica è verificata sul codice reale (non sulla
memoria: la sessione è stata azzerata e i file sono stati riletti) e, dove tocca
ciò che il sistema operativo espone o nasconde all'app, sulla **documentazione
Apple** — perché è esattamente lì (§ 3) che una promessa di «adattamento perfetto
ai filtri colore» rischia di essere tecnicamente non mantenibile, e va detta la
verità.

**Punti fermi dal maintainer** (non rimessi in discussione qui):
1. **Font: solo font di sistema.** Nessun font dedicato, nessun OpenDyslexic di
   default (coerente con l'evidenza negativa sui font «per dislessia», analisi
   § 2). La leva sulla dislessia è la **spaziatura**, non il carattere.
2. **Colori e temi — doppia via.** L'utente sceglie tra (a) adattamento pieno e
   coerente alle impostazioni di sistema e (b) forzare un tema interno all'app.
   Le due vie non devono pestarsi i piedi: dev'essere sempre chiaro quale comanda.

---

## 1. Fondamenta verificate (cosa esiste davvero, per non duplicare)

Riletto sul codice il 2026-07-11:

- **Logica temi pura in `ScaboCore`** (`Tokens.swift`, `ThemeResolution.swift`):
  tre `Theme` (`dark` `#0A0A0A`, `light` avorio `#F5F2EB`, `highContrast`
  `#000000`/`#F2F2EC`), ciascuno con `Palette` (sfondo/testo/accento come stringhe
  hex) e `Typography`. Accenti condivisi tra i temi. `resolveThemeId(selection,
  systemScheme, systemHighContrast)` è **puro e testato**: onora light/highContrast
  espliciti, `.system` segue lo schema OS, e **auto-promuove dark→highContrast**
  quando il sistema ha «Aumenta contrasto» (il light non è mai promosso — non
  esiste una palette light ad alto contrasto). Bianco puro e giallo esclusi
  (SPECS § A.2).
- **Preferenze** (`Preferences.swift`, su `UserDefaults`): `themeSelection`,
  `layoutId`, `granularityLevel` (+override per-documento), `showOriginalPageNumbers`,
  e — dalla Fase 0 — `readingTextSizeOffset` (offset globale della dimensione,
  clampato ±11 passi).
- **Differenziazione ruoli oggi SOLO acustica** (`RoleStyle.swift`): intro parlate
  per `AMENDMENT`/`QUOTED_TEXT_OLD`/`QUOTED_TEXT_NEW`/`UPDATE_BLOCK`/
  `SECTION_DIVIDER`/`NOTE`. Il **box/tinta visivo dei ruoli è dichiarato «lavoro
  della vista nativa» ma NON costruito**. Quindi c'è pochissima informazione
  affidata al colore da correggere: la costruiamo già «mai-solo-colore».
- **Le palette NON sono cablate nella reading view.** Verificato:
  `ContinuousReadingView.setUp()` fa `backgroundColor = .systemBackground` e la
  cella fa `textLabel.textColor = .label`. La lettura oggi **segue solo il
  chiaro/scuro di sistema con i colori di sistema** — le palette crema/alto-contrasto
  dei `Tokens` esistono come dato ma **non sono applicate**. (Confermato anche da
  CARRYOVER: «tema applicato (logica c'è, reading view usa colori di sistema,
  nessun selettore)».)
- **Fase 0 acquisita e in `main`** (commit `fb6cbad`/`9691d0b`/`012a9c1`, build 38
  su device): la **leva dimensione-testo live** funziona — offset sulla scala
  Dynamic Type, `compatibleWith` traits espliciti in MISURA e in RESA
  (`misurato == reso`), **ri-misura completa via percorso cambio-larghezza con
  posizione conservata**, sanamento dell'incoerenza Dynamic Type. La barra
  (`ReadingInterfaceBar`) ha già i **pulsanti +/− accessibili** («Testo più
  grande»/«Testo più piccolo», `setTextSizeControls(available:canDecrease:canIncrease:)`).
- **Il meccanismo di ri-misura** (la fondazione di ogni leva geometrica):
  `heightCache: [CGFloat]` (un `CGFloat`/elemento), misurato una volta, servito da
  `sizeForItemAt`. `remeasurePreservingPosition()` fa `resetHeightCache()` +
  `reconfigureVisibleCells()` + `invalidateLayout()` + `scrollToItem(àncora)` +
  `.layoutChanged` per il fuoco VoiceOver. Il **percorso cambio-larghezza**
  (`layoutSubviews`) è lo stesso. Le leve **solo-colore** hanno il percorso
  economico `reconfigureVisibleCells()` (solo celle visibili, nessun cambio
  d'altezza).

Questo è il terreno. Il design che segue **non tocca la pipeline** (v13
byte-identico per costruzione), non tocca l'architettura a finestra (memoria
invariata: sempre un `CGFloat`/elemento), non ridefinisce gesti VoiceOver.

---

## 2. La doppia via «aspetto»: temi interni vs sistema — la logica di precedenza

Questa è la parte da capire bene, perché è dove le due vie rischiano di pestarsi i
piedi. La chiave è un fatto tecnico spesso rimosso: **un'app controlla solo una
fetta sottile di «che colore appare sullo schermo».** Ci sono strati sovrapposti,
dall'occhio verso il basso:

| Strato | Chi lo governa | L'app lo percepisce? | L'app lo controlla? |
|---|---|---|---|
| **1. Composizione display** — Filtri colore (daltonismo/grigi/tinta), Night Shift, True Tone, luminosità | Sistema, **sopra** l'app | Quasi mai (solo il grigio, § 3) | **No** |
| **2. Inversione** — Classic/Smart Invert | Sistema | Classic sì (`isInvertColorsEnabled`); Smart no | Solo proteggere viste (`accessibilityIgnoresInvertColors`) |
| **3. Trait** — chiaro/scuro, Aumenta contrasto, Differentiate Without Color, Riduci trasparenza, Testo in grassetto, Dynamic Type | Sistema, ma **leggibile** | **Sì, tutti** | Solo chiaro/scuro (`overrideUserInterfaceStyle`) |
| **4. App** — quale palette disegna, spaziatura, leva dimensione propria, box ruoli, sottolineature, guida di lettura | **L'app** | — | **Sì, pienamente** |

La conseguenza è netta: **la «doppia via» governa solo gli strati 3 e 4.** Non può
mai governare 1 e 2 — sono sopra l'app. Questo è il perno onesto di tutto il design
colore (§ 3), e va scritto a chiare lettere anche all'utente.

### 2.1 Il modello: un unico interruttore «Fonte dell'aspetto»

Propongo **un solo interruttore in cima al pannello**, con due posizioni, che
decide **una cosa sola**: chi sceglie la palette.

- **Posizione A — «Segui il sistema».** L'app **rispecchia** l'OS. Il chiaro/scuro
  viene da `userInterfaceStyle`; l'auto-promozione a `highContrast` quando è attivo
  «Aumenta contrasto» (già implementata) resta; Differentiate Without Color e
  Riduci trasparenza vengono onorati. L'app **non** imposta
  `overrideUserInterfaceStyle` (lo lascia `.unspecified`): la finestra eredita il
  sistema e, se l'utente cambia dark mode a metà lettura, l'app segue.
  *Chiarimento importante:* «segui il sistema» significa «lascia che il sistema
  scelga **quale delle mie palette disegnate**», **non** «disegna con
  `.systemBackground`/`.label` grezzi». Oggi la reading view fa erroneamente la
  seconda cosa; la Fase 1 caba le palette vere. In A, dark→palette `dark`,
  light→palette `light`, «Aumenta contrasto»→`highContrast`. *[22 dicembre 2026:
  fatto. Adesso in A lo scuro è Notte e il chiaro è Bruma; con «Aumenta contrasto»
  lo scuro passa a Nero e il chiaro resta Bruma, rinforzata.]*

- **Posizione B — «Tema dell'app».** L'utente sceglie **esplicitamente** un tema
  ScaboPDF e quello **tiene, a prescindere dal chiaro/scuro di sistema**.
  Realizzata bloccando la selezione di palette sul tema scelto **e** impostando
  `overrideUserInterfaceStyle` sulla finestra di lettura sul chiaro/scuro base del
  tema — così anche il croma di sistema che entra nella superficie di lettura
  (maniglie di selezione, menù) è coerente e l'app non lampeggia se l'utente muove
  il dark mode OS. In B rientrano i temi che possiamo **disegnare noi** e che non
  hanno equivalente di sistema (la crema Comfort, la Calma).

### 2.2 La regola di precedenza (perché non si pestano i piedi)

Enunciata una volta, vale sempre:

> L'interruttore «Fonte dell'aspetto» decide **una cosa sola: chi sceglie la
> palette** — il sistema (A) o la scelta esplicita dell'utente (B). Tutto ciò che
> l'app **non può** controllare (Filtri colore, Night Shift, Smart Invert) sta
> **sopra entrambe** le posizioni e si applica comunque: l'app non promette mai di
> scavalcarlo. Tutto ciò che è un **trait di accessibilità di sistema leggibile**
> (Aumenta contrasto, Differentiate Without Color, Riduci trasparenza, Grassetto,
> Dynamic Type) è **sempre onorato, in entrambe le posizioni**, perché sono
> garanzie di leggibilità, non preferenze estetiche: si stratificano sopra
> qualunque palette sia attiva. **L'unica cosa che la posizione B scavalca è il
> chiaro-scuro.**

Modello mentale per l'utente: **A = «il sistema guida il mio aspetto»; B = «guido
io il mio aspetto — il sistema impone comunque i suoi obblighi di leggibilità
sopra».** Nessuna delle due tocca lo strato di composizione, e l'app lo dichiara
con onestà.

### 2.3 «Aumenta contrasto» dentro un tema forzato — una generalizzazione pulita

Un caso sottile che risolvo qui (non è un bivio, ha una risposta giusta): in
posizione B l'utente ha scelto una palette; auto-promuoverla a un'altra palette
scavalcherebbe la sua scelta esplicita. Ma «Aumenta contrasto» è un obbligo di
accessibilità. **Risoluzione: generalizzare l'attuale promozione dark→highContrast
in una variante «a contrasto rinforzato» di ogni tema.** Quando «Aumenta contrasto»
è attivo, non si cambia tema: si seleziona la **variante rinforzata del tema
corrente** (testo alla coppia di massimo contrasto che quella palette definisce,
separatori più marcati). Così l'intento di «Aumenta contrasto» è onorato senza
buttare la scelta di palette dell'utente, in A come in B.

L'unico punto dove questo tocca un vero attrito è la **crema Comfort**, il cui
scopo è un contrasto *ridotto*: lì «Aumenta contrasto» a livello OS è in tensione
diretta con la scelta di comfort. Regola: **«Aumenta contrasto» vince sempre sulla
leggibilità del testo, mai sullo sfondo.** Comfort + «Aumenta contrasto» = sfondo
crema **mantenuto** (non-bianco, come da BDA), testo spinto al massimo contrasto
**sulla crema**. È difendibile (un flag OS esplicito di accessibilità supera il
default di un preset) e onesto. Lo segnalo comunque come conferma leggera in § 8.

*[22 dicembre 2026: realizzato così solo per i temi chiari, dove lo sfondo resta e si
rinforzano testo e bordi. I temi scuri, «Calma» compresa, passano al nero (§ 9.1).]*

---

## 3. I filtri colore di sistema: la verità tecnica (l'esito onesto della verifica)

Il maintainer ha chiesto di **verificare** cosa l'app percepisce davvero dei filtri
colore, e di **non promettere** un adattamento perfetto se non è ottenibile.
Verificato sulla documentazione Apple e sulla superficie API pubblica (specchiata
1:1 da `AccessibilityInfo` di React Native, che è una mappa fedele di ciò che iOS
espone).

**Cosa l'app PERCEPISCE** (proprietà statiche `UIAccessibility`, con notifica di
cambio ciascuna):

- `isDarkerSystemColorsEnabled` → «Aumenta contrasto» (già usato per la promozione).
- `shouldDifferentiateWithoutColor` → «Differenzia senza colore» (già rispettato).
- `isReduceTransparencyEnabled` → «Riduci trasparenza».
- `isInvertColorsEnabled` → Classic Invert (Smart Invert non è leggibile, ma si
  proteggono viste con `accessibilityIgnoresInvertColors`).
- `isGrayscaleEnabled` → il **filtro Scala di grigi** (l'**unico** filtro colore
  rilevabile).
- `isBoldTextEnabled`, `isReduceMotionEnabled`, `preferredContentSizeCategory`
  (Dynamic Type), chiaro/scuro via `userInterfaceStyle`.

**Cosa l'app NON PERCEPISCE** (confermato: nessuna API pubblica):

- I **filtri per il daltonismo** — Rosso/Verde (protanopia), Verde/Rosso
  (deuteranopia), Blu/Giallo (tritanopia) — né **quale** sia attivo, né **che** un
  filtro non-grigi sia attivo.
- La **Tinta colore** (tonalità/intensità).
- Night Shift, True Tone.

Questi operano allo **strato di composizione display**, sopra l'app, come Night
Shift: rimappano ogni pixel **dopo** che l'app ha disegnato. L'app non li spegne,
non li legge, non può «adattarsi» perché non sa che ci sono.

### 3.1 La conseguenza sul design (e la promessa che NON facciamo)

**Non promettiamo «adattamento perfetto ai filtri colore».** Sarebbe una bugia
tecnica. I contributi onesti dell'app alla percezione del colore sono quattro, e
**nessuno richiede di rilevare il filtro** — per questo reggono sotto qualunque
filtro:

1. **Mai-solo-colore** (WCAG 1.4.1). Ogni elemento che porta colore ha un **secondo
   segnale non-cromatico**. Robusto sotto qualsiasi filtro perché non dipende dal
   fatto che la tinta sopravviva. È il cuore dell'asse cromatico (§ 4.2).
2. **Onorare «Differentiate Without Color»** (già promesso). Quando è attivo, l'app
   si appoggia ancora di più a forma/etichetta/tratto e smorza le tinte
   puramente decorative, tenendo solo i segnali strutturali. *[22 dicembre 2026:
   oggi non cambia niente di ciò che si vede, perché i segnali che non sono colore
   ci sono sempre.]*
3. **Palette d'accento alternative disegnate per sopravvivere alle dicromie più
   comuni.** Scelta dall'utente, non un filtro dell'app. *Reperto rilevante:* gli
   accenti attuali condivisi (`Tokens`) hanno un **problema rosso-verde** —
   smeraldo `#1DB87A` (intestazioni) contro rubino `#C0392B` (avvisi) è proprio la
   coppia che collassa per protan/deutan — e oro/acciaio/blu sono vicini in
   luminanza. Una palette «sicura per la visione dei colori» ri-sceglie gli accenti
   per **massimizzare la separazione di luminanza** tra i ruoli, così si
   distinguono anche in scala di grigi.
4. **Onorare la Scala di grigi** quando rilevabile (`isGrayscaleEnabled`):
   garantire che la differenziazione dei ruoli sopravviva con **zero tinta** (già
   garantita da «mai-solo-colore», e in più si può passare a un set d'accento
   scalato per luminanza).

E — punto strutturale dall'analisi § 4 — **la rimappatura per dicromia resta
compito dei filtri di sistema Apple** (globali, per-utente, per-tipo), che è
esattamente il posto giusto: un singolo filtro d'app non può servire un pubblico
misto (protan + deutan + tritan + normovedenti insieme). L'app **sta fuori** da
quel mestiere e lo dichiara, indirizzando l'utente alle Impostazioni iOS con una
riga cortese nel pannello (§ 6).

---

## 4. Preset + assi: la composizione e la risoluzione dei conflitti

Il motivo per cui il sistema è **preset (esclusivi) × assi (combinabili)** è la
mappa dei conflitti dell'analisi § 6: alcune esigenze si oppongono *davvero*
(contrasto massimo vs sfondo caldo-morbido; ricchezza visiva vs calma), quindi
**non esiste una singola impostazione «accessibile»**. L'utente dichiara da che
parte sta (preset) e affina le dimensioni ortogonali (assi).

### 4.1 I quattro preset (se ne sceglie UNO)

Ogni preset fissa **le tre cose in conflitto**: la famiglia sfondo/contrasto, il
profilo di spaziatura di partenza, e la ricchezza della differenziazione dei ruoli.
Tutto il resto resta poi **regolabile singolarmente** (il preset è un punto di
partenza in blocco, non un lucchetto).

| Preset | Sfondo/contrasto | Spaziatura di partenza | Differenziazione ruoli | Per chi (linguaggio del pannello) |
|---|---|---|---|---|
| **Standard** | Scuro alto contrasto (allora di serie; oggi c'è «Segui il sistema») | Moderata | Piena | «Sfondo scuro e testo chiaro, anche quando il sistema è chiaro: per chi legge meglio su fondo scuro.» |
| **Comfort** | **Crema** non-bianca, contrasto **sufficiente non massimo** | **Generosa** (interlinea 1,5; parole ≥3,5× lettere; +spaziatura lettere opzionale, Zorzi), riga più corta ~60–70 caratteri, a sinistra, niente corsivo nel corpo | **Sobria**, enfasi in grassetto | «Sfondo color crema e più spazio fra le righe: per chi fatica a leggere o si stanca col contrasto forte.» |
| **Ipovisione** | **Massimo** contrasto (`highContrast`, verso 7:1 AAA) | Generosa | **Forte** (box, accenti laterali spessi, titoli grandi) | «Sfondo nero, testo bianco e più spazio fra le righe; quando lo scegli, nei libri il testo cresce: per chi vede poco. Lo regoli con “Testo più grande” e “Testo più piccolo”.» |
| **Calma** | Neutro, contrasto moderato | Moderata | **Sobria**, accenti smorzati | «Sfondo scuro, colori smorzati e nessuna decorazione. Nei libri risalta l'elemento che stai leggendo e gli altri sono attenuati: per chi vuole concentrarsi.» |

*[22 dicembre 2026: le frasi dell'ultima colonna sono quelle di oggi su iPhone e iPad
(`ScaboChain/AppearanceWording`); sul Mac il tema di Ipovisione ha la sua, perché lì
ingrandisce le scritte. La differenziazione dei ruoli è rimasta sulla carta, e la
spaziatura da cui partono Comfort e Ipovisione oggi si chiama «Comoda»: nota in testa.]*

### 4.2 Gli assi trasversali (combinabili con QUALUNQUE preset)

- **Dimensione del testo** — la leva propria dell'app, **già costruita** (Fase 0).
  Il preset ne imposta un *punto di partenza*; l'asse affina. Ortogonale.
  *[29 dicembre 2026, build 82: fatto su iPhone e iPad per «Testo grande» (decisione 50).
  Si parte dalla prima taglia che il sistema chiama di accessibilità, 28 punti dai 17 di
  serie; si calcola alla scelta, resta regolabile coi tasti A, e lasciando il tema torna
  com'era se nessuno l'ha toccato.]*
- **Spaziatura** — interlinea / spaziatura parole / lettere / paragrafi / celle,
  con i **minimi WCAG 1.4.12** come pavimento (interlinea ≥1,5× font; paragrafo
  ≥2×; lettere ≥0,12×; parole ≥0,16×) e i **default BDA** come partenza della
  modalità Comfort. Il preset imposta un *profilo*; ogni sotto-leva resta poi
  affinabile (stesso schema della dimensione). *[22 dicembre 2026: realizzata con
  quattro profili, Compatta, Standard, Comoda e Generosa, senza sotto-leve. I valori
  di WCAG 1.4.12 non sono un pavimento: sono ciò che un testo deve sopportare senza
  rompersi, quando la spaziatura la impone la persona.]*
- **Asse cromatico / percezione colore** — «mai-solo-colore» è **sempre attivo**
  (non è un interruttore). L'asse offre: scelta della **palette d'accento** (default
  brand / sicura-per-visione-colori / monocroma per luminanza) e onora
  Differentiate Without Color + Scala di grigi. **Non è un filtro** (§ 3).
  *[22 dicembre 2026: le scelte sono due, «Colori distinti», già sicuri per la
  visione dei colori, e «Senza colore».]*
- **Guida di lettura** — comfort dichiarato non provato (analisi § 5): elemento
  corrente evidenziato / altri attenuati. Opt-in, combinabile con ogni preset (è
  il default suggerito *dentro* Calma). *[22 dicembre 2026: l'elemento corrente è
  quello su cui sta il cursore di VoiceOver; senza VoiceOver è quello da cui si
  riprende la lettura o a cui si è saltati, e conta solo finché è in vista. Quando
  non c'è, perché il libro si apre dall'inizio o perché col dito ci si è
  allontanati, il testo è tutto pieno. Prima, senza VoiceOver, un libro aperto
  dall'inizio era attenuato per intero. È la regola che il Mac segue con «Calma».]*
- **VoiceOver** — di sistema, ortogonale a tutto, **mai** toccato.

### 4.3 Come la composizione risolve i conflitti mappati (analisi § 6)

| Conflitto (analisi § 6) | Come il design lo scioglie |
|---|---|
| **Contrasto** (max 7:1 vs caldo-morbido crema) | I due lati sono **preset distinti** (Ipovisione vs Comfort): sono mutuamente esclusivi perché lo sfondo è uno solo alla volta. Nessun compromesso: scegli il lato. |
| **Filtro colore** (protan vs deutan vs …) | **Non** un filtro d'app (§ 3). Rimandato ai filtri di sistema per-tipo; l'app garantisce «mai-solo-colore», che regge sotto ogni filtro. |
| **Dimensione ↔ lunghezza riga** (testo enorme accorcia la riga) | Comfort **cappa la larghezza massima della misura** (inset laterali ampi) così alzare la dimensione aggiunge righe invece di accorciare troppo la misura; su iPad si preferisce una colonna più larga. |
| **Spaziatura ↔ densità** (più spazio = più scroll) | La spaziatura è un **asse regolabile**, non forzato: chi vuole densità la lascia bassa; il default alto è solo nei preset Comfort e Ipovisione. La finestra riflette già senza scroll orizzontale (WCAG 1.4.10). |
| **Ricchezza visiva ↔ calma** | Sono la **differenziazione ruoli** che il preset fissa (Forte in Ipovisione, Sobria in Calma/Comfort). Un solo asse, due estremi, scelti dal preset. *[22 dicembre 2026: rimasto sulla carta, nota in testa.]* |
| **VoiceOver ↔ solo-visivo** | Ortogonale per costruzione: VoiceOver è un asse a sé, combinabile con ogni preset (l'ipovedente lo tiene con testo grande; il dislessico vedente lo spegne). |

**Esempi del maintainer risolti:** *ipovedente che vuole VoiceOver + testo grande*
= Ipovisione + VoiceOver on + dimensione su (tutti combinano); *dislessico vedente*
= Comfort + VoiceOver off; *ipovedente deuteranopico* = Ipovisione + palette
sicura-colori + (i filtri protan/deutan restano al sistema).

---

## 5. Le leve e il loro innesto tecnico sulla reading view a finestra

Il principio, dall'analisi § 9, è **riusare il meccanismo di ri-misura già provato**
instradando ogni leva sul percorso giusto. Verificato sul codice: due percorsi
puliti già esistono.

### 5.1 Il seam: uno «Stile di lettura risolto»

Oggi `textStyle(for:)` è statico, gli inset sono hardcoded, e la dimensione è
pilotata dai `sizingTraits` (una `UITraitCollection` esplicita, identica in misura
e resa → `misurato == reso`). L'innesto **generalizza questo seam**: introduco un
valore puro **`ResolvedReadingStyle`** in `ScaboCore` (font, offset dimensione,
moltiplicatori interlinea/lettere/parole/paragrafi, inset cella/misura, palette
sfondo/testo/accento, stile box ruoli, livello differenziazione, guida on/off),
**derivato** da `Preferences` + tema risolto + trait di sistema da una funzione
pura (sorella di `resolveThemeId`, testabile senza UI). `measuredHeight` e
`configure` **leggono lo stesso** `ResolvedReadingStyle` — così `misurato == reso`
si conserva per costruzione, esattamente come oggi per la sola dimensione. La
derivazione sta in `ScaboCore` (logica); l'applicazione alla cella e alla misura in
`ScaboApp`.

### 5.2 Instradamento leva → percorso di invalidazione

| Leva | Cambia altezza? | Percorso | Costo |
|---|---|---|---|
| Dimensione, interlinea, spaziatura lettere/parole/paragrafi, inset cella, larghezza misura, faccia font | **Sì** | **Percorso cambio-larghezza**: `resetHeightCache` + `reconfigureVisibleCells` + `invalidateLayout` + ripristino posizione (= `remeasurePreservingPosition()`, già provato sul Codice civile) | ≈ una apertura documento; **memoria invariata** (un `CGFloat`/elemento) |
| Tema/palette (sfondo/testo), colore accenti, tinta box ruoli, colore sottolineatura | **No** | **Solo `reconfigureVisibleCells()`** (celle visibili) | Economico. **È qui che le palette dei `Tokens`, oggi non cablate, vengono finalmente applicate** (da `.systemBackground`/`.label` alla palette risolta) |
| Guida di lettura (evidenzia corrente/attenua altri) | No | `reconfigureVisibleCells()` keyed sull'elemento in lettura, finché è in vista (`guidedIndex`, dal 22 dicembre 2026; anche lo scorrimento lo ricontrolla); **inerte a VoiceOver** (solo visivo), **non** tocca l'ordine di lettura | Economico |
| Box ruoli on/off (bordo + inset + etichetta) | **Sì** (il bordo/inset aggiunge geometria) | Percorso cambio-larghezza quando un preset accende/spegne i box | ≈ una ri-misura |

**Box ruoli e «mai-solo-colore» (§ 3, § 4.2).** I quattro ruoli `BOXED_ROLES` +
`SECTION_DIVIDER` hanno **già** l'intro parlata (`acousticIntroFor`). Il visivo che
aggiungiamo porta **sempre un secondo segnale non-cromatico** oltre alla tinta:
bordo/peso, un piccolo SF Symbol o etichetta, il rientro. Così il cieco ha il
parlato, il daltonico vedente ha bordo+etichetta, l'ipovedente ha entrambi. Le
**sottolineature** (già solo-visive, § build 25) devono differire per **più della
tinta** (es. tratto pieno vs punteggiato, o spessore) per soddisfare 1.4.1.

### 5.3 Clausola di non-degrado (esplicita)

- **Finestra/riciclo:** invariati. `heightCache` resta un `CGFloat`/elemento →
  **memoria permanente invariata**. Il picco O(N) della ri-misura è transitorio e
  drena, come all'apertura.
- **Navigazione:** i rotori leggono lo stesso `headingIndex`; nessun cambio.
- **Split:** ogni metà persiste già posizione/larghezza e gira il percorso
  cambio-larghezza per conto suo al cambio di larghezza → una leva geometrica in una
  metà è già un caso coperto. (Nota: lo split è **parcheggiato sul tetto di
  memoria**, CARRYOVER build 26; il design colore/geometria **non lo aggrava** —
  nessuna seconda vista viva in più.) *[Lo schermo diviso è poi entrato nell'app,
  su iPad.]*
- **AKN / v13:** **nessun file di pipeline/classificazione/emissione toccato**
  → v13 **byte-identico** per costruzione. Lo stile di lettura è uno strato di
  **presentazione** sopra gli stessi segmenti; `accessibilityLabel`/`spokenText`
  **mai** alterati (rete additiva di sempre).

### 5.4 Il rischio architetturale da ri-segnalare

Dall'analisi § 9/§ 10: una leva geometrica **LIVE a metà lettura su un gigante** è
una passata di ri-misura **sincrona O(N)**. La Fase 0 ha **provato su device** che
la leva *dimensione* è fluida sul Codice civile (caso peggiore). Un **cambio di
preset** muove *più* leve geometriche insieme (dimensione + spaziatura + misura +
faccia font): **ma resta una sola passata di ri-misura** (stesso O(N): «invalida
tutte le altezze, ri-misura pigramente al prossimo layout»). Quindi, **costo-wise,
un cambio di preset ≈ un cambio di dimensione** — già dimostrato accettabile. La
**ri-misura incrementale** (misura prima il vicinato del fuoco, il resto pigramente)
resta il **rimedio in riserva, NON implementato**, da attivare solo se il device
reale lo reclamasse su un cambio di preset su un gigante. È l'unico punto dove va
tenuto un occhio al collaudo.

---

## 6. Come si presenta accessibile (l'anello diagnostica → descrizione → scelta)

Il pannello di impostazioni **è esso stesso** un banco di prova VoiceOver: il
maintainer è cieco, e un ipovedente o dislessico poco pratico deve capirlo senza
sforzo. Vincoli di progetto rispettati: **nessun menù numerato, nessun quiz
inaccessibile** (regola d'interazione del progetto); lista raggruppata di controlli
etichettati, ciascuno elemento accessibile con label + value + hint; **nessun gesto
VoiceOver ridefinito** (§ 2.4).

**L'anello, senza chiedere una diagnosi che l'app non può fare.** Invece di
«sei protanope?» (auto-diagnosi che l'utente può non conoscere), ogni preset è
presentato **per ciò che fa, in lingua piana** (le righe «per chi» della tabella
§ 4.1). L'utente **si riconosce** nella descrizione → sceglie. Questo è l'anello:
l'app **descrive l'effetto**, l'utente **si identifica**, l'app **applica**.
Nessuna auto-diagnosi, nessun test cromatico inaccessibile.

**Anteprima = la lettura stessa.** Poiché le leve si applicano **dal vivo** (Fase 0)
con posizione conservata, cambiare un'impostazione **è** la sua anteprima: l'utente
sente/vede la reading view aggiornarsi subito, restando dov'era. Per un cieco è
meglio di un riquadro d'anteprima separato. *[22 dicembre 2026: è così sul Mac,
dove il libro aperto segue le Impostazioni. Su iPhone e iPad le Impostazioni sono
una scheda e il libro la copre: da dentro un libro si cambia dal vivo solo la
dimensione del testo, e le altre scelte si vedono riaprendolo.]*

**Struttura del pannello:**
1. In cima, l'interruttore **«Fonte dell'aspetto»** (Segui il sistema / Tema
   dell'app) — § 2.
2. **Preset** (il bundle di partenza; picker o, in «Tema dell'app», la scelta che
   tiene).
3. **Leve fini** raggruppate: *Dimensione* (i +/− già in barra), *Spaziatura*,
   *Colore e segnali* (palette d'accento, mai-solo-colore sempre on), *Guida di
   lettura*. Ogni controllo annuncia il valore corrente.
4. Una riga informativa piana **«Cosa fa il sistema che l'app non controlla»** che
   nomina con onestà i Filtri colore / Night Shift come impostazioni **di
   sistema**, rimandando a Impostazioni iOS — trasforma la verità del § 3 in
   cortesia verso l'utente.

*[22 dicembre 2026: realizzato con una lista sola di cinque temi, che fonde la Fonte e
il preset; dopo vengono atmosfera, decorazioni, pulsanti, luminosità del testo,
spaziatura, colore, guida di lettura, note e filtri di sistema. La dimensione del testo
resta nella barra del lettore, e la riga dei filtri non nomina Night Shift.]*

Tutto raggiungibile via swipe; il pannello obbedisce agli stessi contratti
VoiceOver della reading view.

---

## 7. Il filo WCAG 2.1/2.2 AA (e la nota EAA)

Bersaglio: **WCAG 2.1/2.2 Livello AA** come base (analisi § 8), i criteri di lettura
AAA come traguardo dei preset Comfort/Ipovisione. Il filo per elemento:

| Elemento del design | Criterio |
|---|---|
| Contrasto di ogni palette × ruolo | **1.4.3** (AA 4.5:1 / 3:1), **1.4.6** (AAA 7:1) — verifica numerica in Fase 3 su **tutte** le combinazioni palette×ruolo×accento |
| Asse cromatico «mai-solo-colore» | **1.4.1** Use of Color (A) |
| Bordi dei box ruoli, controlli | **1.4.11** Non-text Contrast (AA 3:1) |
| Leva dimensione + Dynamic Type; la finestra riflette senza scroll orizzontale | **1.4.4** Resize (200%), **1.4.10** Reflow |
| Asse spaziatura (minimi come pavimento *[oggi no: nota in testa]*) | **1.4.12** Text Spacing (AA) |
| Comfort/Ipovisione: fg/bg scelti dall'utente, misura ≤80 char, non giustificato, interlinea ≥1,5 | **1.4.8** Visual Presentation (AAA) come traguardo |
| Niente auto-scroll (già), guida di lettura non-lampeggiante | **2.2.2** Pause/Stop/Hide (A) |

**Nota EAA / alternative-a-pulsante ai gesti (segnalata, anche se ai margini dello
scope visivo puro).** L'EAA / EN 301 549 vuole che le azioni a gesto abbiano
alternative non-gestuali. Nella reading view le azioni core hanno **già**
equivalenti accessibili (swipe = VoiceOver standard; segnalibri via rotore azioni;
escape a due dita) e la **barra** (`ReadingInterfaceBar`) offre pulsanti — la leva
dimensione **ha già** i +/−. **Checkpoint per l'implementazione:** ogni nuova leva
esposta *solo* per gesto deve avere anche un pulsante nella barra/pannello. L'audit
completo delle alternative-a-gesto eccede lo scope visivo puro e va tenuto come voce
a parte; qui basta segnalarlo perché il design non introduca leve senza pulsante.

---

## 8. Bivi residui per il maintainer (raccolti per un'unica decisione)

Delle sei decisioni del § 11 dell'analisi, molte sono ora chiuse dal maintainer o
da questo design. **Assunte chiuse** (riaprire solo se lo si vuole): *Font* — solo
font di sistema, niente OpenDyslexic (punto fermo 1); al più una scelta tra poche
facce di sistema, default SF Pro, come rifinitura minore. *Dimensione* — leva
propria dell'app, **già costruita** (Fase 0). *Asse cromatico* — appoggio ai filtri
di sistema + palette alternative, **nessun filtro d'app** (§ 3). *Contrasto ridotto*
— offerto come preset Comfort, dichiarato comfort non-intervento-validato.

Restano **quattro bivi** che hanno vere implicazioni di prodotto:

1. **Numero e identità dei preset — «Calma» è un preset o un asse?** Propongo
   quattro preset (Standard/Comfort/Ipovisione/Calma). Ma «Calma» è quasi
   interamente *differenziazione sobria + accenti smorzati + guida di lettura* —
   tutte cose ortogonali. Alternativa: **tre preset** (Standard/Comfort/Ipovisione)
   e «Calma» come combinazione di assi (guida di lettura + accenti smorzati). Io
   lascio quattro per **scopribilità** (un utente ADHD si riconosce in un nome più
   che in tre interruttori), ma è una scelta di prodotto tua.

2. **Comfort + «Aumenta contrasto» di sistema.** La mia regola (§ 2.3): mantenere lo
   sfondo crema, spingere il testo al massimo contrasto **sulla crema** (il flag OS
   vince sulla leggibilità del testo, mai sullo sfondo). È l'unico punto dove
   l'intento *a contrasto ridotto* di un preset incontra una richiesta OS di
   *contrasto massimo*. Confermi questa risoluzione?

3. **Palette d'accento di default — toccare il brand o no?** Gli accenti condivisi
   attuali hanno una collisione rosso-verde (smeraldo intestazioni vs rubino
   avvisi, § 3.1). Opzioni: **(a)** tenere gli accenti attuali come default e
   **aggiungere** una palette «sicura per la visione dei colori» opzionale (il
   brand SPECS § A.2 resta intatto; «mai-solo-colore» copre comunque tutti); **(b)**
   **ri-scegliere gli accenti di default** perché siano sicuri per tutti (cambia
   l'aspetto dell'app ovunque). Io propendo per **(a)** — additivo, non tocca il
   brand — ma è una scelta di prodotto/estetica tua.

4. **Guida di lettura — ora o dopo?** È a basso costo (solo-colore, § 5.2) e
   dichiarata comfort non provato. Includerla in questo blocco (come progettata) o
   rimandarla a un giro successivo per tenere il primo blocco più stretto? Io
   propendo per **includerla** (marginale sul rischio), ma è go/defer tuo.

**STOP.** Il giro finisce qui, con questo documento. Nessun codice, nessun branch,
nessuna build. Sciolti i quattro bivi sopra, il secondo giro implementerà il blocco
intero: `ResolvedReadingStyle` in `ScaboCore`, cablaggio delle palette e delle leve
sui due percorsi di invalidazione già provati, l'interruttore «Fonte dell'aspetto»
con la precedenza del § 2, il pannello accessibile del § 6, e la passata di
conformità WCAG AA del § 7.

---

## 9. Le atmosfere: gli assi nuovi (decisioni 48, 49 e 51, 20-22 dicembre 2026)

Scritto a cose fatte, con la prima tappa dell'overhaul grafico, e aggiornato con la seconda (l'Ambra e i temi sul Mac, §§ 9.6 e 9.7) e con la
terza (l'Acido e le altre schermate, § 9.8). Le regole visive stanno in `SPECS.md` § A, le decisioni del maintainer in
`LAYER2_PRODUCT_DECISIONS.md` § 12.16 (48, 49 e 51). Qui sta come si innestano nel disegno di sopra, che resta valido: preset esclusivi × assi
combinabili, la Fonte dell'aspetto del § 2, la verità sui filtri del § 3, la clausola di non degrado del § 5.3.

### 9.1 Gli assi

| Asse | Valori | Chiave | Dove agisce |
|---|---|---|---|
| Atmosfera | Elettrico (di serie), Ambra, Acido | `@scabopdf/appearance/atmosphere` | tavolozza, linguaggio delle decorazioni, tempi del respiro |
| Decorazioni | piene, discrete, nessuna | `@scabopdf/appearance/decorations` | schermata iniziale; su iPhone e iPad anche un fondo sobrio nelle altre schermate (§ 9.8) e il filo sotto la barra del lettore |
| Pulsanti | pieni, solo contorno | `@scabopdf/appearance/buttons` | tutta l'app, salvo «Modelli e officina» e i fogli del Mac |
| Luminosità del testo | attenuata, equilibrata, massima | `@scabopdf/appearance/textBrightness` | tutta l'app, libri compresi |

Non ci sono doppioni con gli assi del § 4.2: la spaziatura, la dimensione, il colore («Senza colore»), la guida di lettura restano quelli.
«Senza colore» e la Scala di grigi valgono anche per tasti e decorazioni.

**Una scelta non fatta resta non fatta.** La chiave vuota vuol dire «come parte il tema» (`AppearanceAxes.startingPoint`; la
tabella è in SPECS § A.6). Chi ha già l'app riceve l'aspetto nuovo del suo tema senza che l'app scriva una preferenza al suo posto;
scegliere un tema azzera i tre assi, come il preset già faceva con la spaziatura. L'atmosfera no: è una scelta a sé, e nessun tema la muove.

**Dal tema allo sfondo.** Il preset e la Fonte scelgono una delle cinque famiglie di sfondo (`PaletteFamily.resolve`), l'atmosfera dà la
tavolozza di quella famiglia. La regola del § 2.3 resta: Aumenta contrasto porta gli scuri al nero, e sui chiari tiene lo sfondo e
rinforza testo e bordi; porta sempre la luminosità al massimo.

### 9.2 Come l'aspetto arriva alle viste

- **iPhone e iPad.** Un tratto su misura (`ScaboAppearanceTrait`) sulla finestra porta l'aspetto risolto; i colori dell'app sono colori
  dinamici che lo leggono. Una scelta cambia un valore solo e si ridisegna tutto, senza ricaricare le altre schermate. Le Impostazioni
  ricaricano la sezione in cui si sceglie (tutta la tabella, per un tema) per spostare la spunta: lo facevano già. Con l'atmosfera si
  ricarica anche la sezione delle decorazioni, perché la descrizione di quelle piene dipende da lei.
- **Mac.** Le viste leggono lo stesso aspetto risolto (`AspettoMac`) e si aggiornano con una notifica, con i cambi di chiaro e scuro e con
  le impostazioni di accessibilità di macOS.
- **Il contenitore del testo** riceve i colori dallo stile risolto del § 5.1, come prima: nessuna vista, nessuna misura e nessuna stringa in
  più. La barra dei comandi ha in più una lastra per ogni tasto pieno e il filo colorato sotto; le misure dei suoi tasti sono quelle di
  prima, quindi sta sullo stesso numero di righe e il testo non perde spazio.

### 9.3 Il tasto pieno e il vetro

Il cursore del Liquid Glass di iOS, iPadOS e macOS 27 **non si può leggere** con un'interfaccia pubblica; Riduci trasparenza e Aumenta
contrasto sì. Quindi il contrasto non si può correggere a posteriori: si garantisce per costruzione. Davanti al vetro di sistema
(`UIGlassEffect`) sta una lastra colorata, coperta all'88 % o quanto basta perché la scritta stia sopra 4,5 a 1 e la forma sopra 3 a 1 con
**qualunque** cosa dietro: il nero, il bianco, il fondo, i toni delle decorazioni. Si provano tutti i toni della lastra: il colore pieno,
l'angolo chiaro, il tasto premuto; nelle famiglie chiare serve qualche punto di copertura in più, fino al 92 %. Il cursore di sistema cambia ciò che
traspare in quel poco che resta, mai la leggibilità. Con Riduci trasparenza e Aumenta contrasto niente vetro e tinta unita. Il vetro sta
solo dove dietro c'è qualcosa (i comandi a icona in cima alla schermata iniziale, ai Tag, ai workspace e alle cartelle, e «Nuovo workspace»);
nella barra del lettore, nelle righe e sul Mac il fondo è uniforme, e la lastra copre del tutto.

### 9.4 Le decorazioni

Il pacchetto `ScaboAtmosphere` è comune a iPad, iPhone e Mac: una scena calcolata da un seme fisso, resa in immagini piccole fuori dal filo
principale, montata in livelli. Le **zone calme** si ritagliano nel disegno (barra di stato e comandi, scritta del titolo, barra delle
schede, frasi senza riquadro); le intestazioni che scorrono si portano dietro la loro. Le righe degli elenchi sono opache.

**Il movimento** è un'animazione della sola opacità dei livelli, affidata al motore grafico del sistema, a 8-30 fotogrammi al secondo: il
filo principale non lavora. Si ferma con Riduci movimento, Attenua luci lampeggianti, risparmio energetico, stato termico alto, app non in
primo piano, schermata coperta o sotto il velo di un'elaborazione; sul Mac anche quando la finestra principale è un'altra, per esempio un
libro aperto accanto. Su iPhone e iPad un foglio che non copre tutto lo schermo non dice alla schermata sotto che è coperta: l'app se ne accorge
perché il sistema spegne le tinte (`tintAdjustmentMode`), e ferma le decorazioni anche lì (dal 22 dicembre). Il tempo dei livelli si ferma dov'è e riparte da lì, e continua anche se il disegno cambia: la luminosità non salta.

**Il ridimensionamento.** Una finestra che cambia misura chiede un disegno a ogni passo: le richieste superate non si disegnano. Sul Mac si
ridisegna alla fine del trascinamento.

**La memoria.** Un disegno a schermo intero su un iPad costa una ventina di megabyte. Su iPhone e iPad si libera ogni volta che un libro, o
lo schermo diviso, copre le altre schermate, da qualunque parte lo si sia aperto, e quando il sistema avvisa che la memoria scarseggia; si
rifà al ritorno. Sul Mac si libera quando si chiude la finestra coi libri. La clausola del § 5.3 resta intera: nel contenitore del testo non
c'è un livello o un filo in più.

Un costo nascosto c'era: con un tratto su misura sulla finestra, ogni richiesta di un carattere crea due oggetti temporanei di sistema in
più, e all'apertura di un libro il carattere si chiede una volta per elemento (19 MB con 30.000 elementi, misurati). La misura delle altezze
ora lascia andare i temporanei elemento per elemento: il picco della prima apertura è molto più basso anche di prima dell'overhaul (numeri in
`STORICO_MISURE.md` § 19).

### 9.5 Le impostazioni di sistema, una per una

| Impostazione | Che cosa fa l'app |
|---|---|
| Riduci movimento; Attenua luci lampeggianti | decorazioni ferme |
| Riduci trasparenza | niente vetro, tasti in tinta unita, decorazioni senza aloni |
| Aumenta contrasto | la promozione di sempre; testo al massimo, tasti in tinta unita col bordo |
| Forme pulsanti (iOS) | bordo su ogni tasto, più spesso sul contorno |
| Differenzia senza colore | nessuna informazione dipende dal colore: ciò che è scelto ha una spunta, o un fondo pieno dove gli altri hanno solo il bordo |
| Testo in grassetto; dimensione del testo | i caratteri sono quelli di sistema; la barra del lettore va su più righe, i titoli vanno a capo |
| Inverti colori smart | le decorazioni si invertono col resto: restano nei toni della pagina, e nessuna porta un'informazione |
| Scala di grigi (iOS) | come «Senza colore» |
| Aumenta contrasto, Riduci trasparenza, Riduci movimento, Attenua luci lampeggianti (macOS) | come sopra |
| Differenzia senza colore (macOS) | niente da cambiare: sul Mac nessuna informazione sta nel solo colore |

### 9.6 Un'atmosfera nuova: che cosa aggiunge, e l'Ambra (21 dicembre 2026)

Un'atmosfera è cinque tavolozze (`ScaboCore`), una scena (`ScaboAtmosphere`), i suoi tempi del respiro (`DecorationBreath`) e due righe di
parole (`ScaboChain/AppearanceWording`). Il resto (lastre, zone calme, livelli, movimento, memoria) è comune e non si tocca.

**I toni delle decorazioni sono dell'atmosfera.** L'Elettrico ne ha otto, due scale di quattro che si dividono la schermata per zone (indaco e
blu elettrico, oltremare e ciano): le linee sono quelle di prima, cambia quale blu sta dove, e c'è un alone in più al bordo sinistro. L'Ambra ne ha sei: tre blu, arancio, oro, luce.
Il tasto pieno si prova con dietro **ciascuno** di loro. Il filo sotto la barra della lettura ha tre toni suoi.

**La scena dell'Ambra** (`AmberScene.swift`): nebbie (aloni larghi), veli d'aurora (colonne di luce, disegnate a un pixel per punto perché sono
sole sfumature), due nastri a righe che si intrecciano passando davanti a turno, un terzo che passa sotto, un'elica a filo nel margine sinistro e una fra le
sezioni, reticoli di onde. Con Riduci trasparenza spariscono nebbie, veli e chiarori, e restano i nastri, pieni. Tre cose imparate disegnandola:

- le giunture fra i pezzi di un nastro stanno nei ventri, dove i due nastri sono lontani, e si tagliano a pixel interi in due modi (`DecorationPiece.Cut`):
  ciò che è pieno si sovrappone di un pixel o due, perché altrimenti resterebbe un filo, soprattutto sull'iPhone, che ha tre pixel per punto e
  ingrandisce l'immagine; il chiarore, che è trasparente, finisce sul taglio esatto, perché sovrapposto raddoppierebbe e si vedrebbe una riga;
- la luce che percorre un nastro si spegne ai capi di ogni pezzo in dissolvenza: due pezzi vicini respirano uno dopo l'altro, e senza si vedrebbe
  un gradino;
- ciò che passa sotto porta con sé la sua luce (`role: .under`): i riflessi in un livello solo, sopra a tutto, finivano davanti alla treccia.

**L'abbaglio.** Oro e arancio sono luminosi per natura. Le prove (`test_ambraEAcido_nonAbbagliano`) tengono la luminanza dei tasti dell'Ambra sulle pagine
scure non oltre quella dei tasti dell'Elettrico, il testo attenuato non più staccato del suo, e sui chiari vietano l'oro nei comandi e negli
accenti. L'aurora e le nebbie, composte tutte insieme punto per punto al massimo del respiro, lascerebbero al testo 4,5 a 1 con ogni luminosità
anche senza zona calma (4,61 nel caso peggiore, Calma sull'iPad più grande, dove le nebbie sono più larghe); alle scritte secondarie no, ed è per loro che la zona calma c'è sempre.

**Che cosa non deve somigliare a un comando.** Tre cose tolte dopo la prima revisione: il punto di luce agli incroci era fatto di due tratti in
croce, cioè il «+» di «Importa un documento», ed è una scaglia stesa lungo il nastro; l'elica del margine destro stava dove il sistema disegna
l'indicatore di scorrimento: ora l'elica sta solo a sinistra, e non supera i quattordici punti nemmeno coi margini larghi (iPhone in
orizzontale); la zona calma di «Recenti» aveva i lati netti, e sfuma.

### 9.7 I temi sul Mac (decisione 49)

Gli stessi cinque dell'iPad, con le parole da un posto solo (`AppearanceThemes`): i nomi sono gli stessi, e solo la spiegazione di «Testo
grande» è diversa, perché sul Mac il tema ingrandisce le scritte. Il tema mette `NSApp.appearance`, quindi il chiaro e lo
scuro arrivano da soli a menu, fogli, pannelli di sistema e finestre senza tavolozza; «Segui il sistema» lo restituisce al sistema. La finestra
principale, i libri, le Impostazioni, la guida, il primo avvio e, dalla terza tappa, la Diagnostica leggono la tavolozza (`AspettoMac`);
«Modelli e officina» ne prende i fondi (§ 9.8).

Ciò che il tema promette a parole, sul Mac è fatto di misure (`MisureMac`): il corpo e l'altezza della riga nel libro, la riga di separazione,
l'elenco dei libri, i pulsanti; per «Calma», l'opacità degli elementi fuori dal fuoco, la stessa della guida di lettura dell'iPad col suo minimo di
contrasto, e solo finché la riga del fuoco è in vista (chi scorre lontano col trackpad legge altrove, e lì il testo è pieno); dal 22 dicembre
la guida dell'iPad segue la stessa regola (§ 4.2). Cambiando tema a
libro aperto l'elemento che si legge resta in vista alla stessa altezza. Richiudere il menu «Tema» sulla voce che c'era già non è una scelta:
AppKit manda l'azione lo stesso, e le altre tre scelte restano come sono. Il parlato, l'ordine e i figli della vista
non dipendono dal tema: solo le cornici degli elementi.

**Il primo avvio.** La domanda compare se l'app non è mai stata usata su quel Mac (`FinestraPrimoAvvio.eNuovo`): nessun libro, nessuna preferenza,
nessuna proposta della guida, nessuna posizione salvata della finestra principale. Chi ha già l'app riceve il segno «già fatto» senza che cambi
altro. Mentre la domanda è aperta i comandi dell'app sono spenti, e i file aperti dal Finder aspettano. Le frecce passano
da un tema all'altro perché lo fa la finestra: AppKit non le gestisce fra pulsanti d'opzione sciolti, e con «Navigazione da tastiera» spenta
(com'è di serie) nemmeno Tab li raggiunge. Su uno schermo basso il contenuto scorre, come nelle Impostazioni (`FinestraCheCiSta`). Lì nessun tema si dice «predefinito», perché la domanda si apre con «Segui il sistema» già scelto; dal 22 dicembre la parola non c'è più nemmeno su iPhone e iPad.

**Tre trappole di AppKit.** L'elemento d'accessibilità di un'etichetta è la sua cella: `setAccessibilityElement(false)` sulla sola vista non la
nasconde a VoiceOver (`NSTextField.muta()`).

La barra della finestra principale cambia come i suoi pulsanti si presentano da fuori. In modo «solo icona» macOS dà il loro nome come descrizione
e lascia vuoto il titolo; in modo «icona e scritta» lascia il titolo del pulsante, com'era prima dell'overhaul. Per questo la barra è «icona e
scritta» con la scritta sotto vuota (il nome è già nel pulsante), e il nome sta anche nella voce per il menu in fondo alla barra
(`menuFormRepresentation`), da cui macOS lo riprende negli altri modi. Dentro il processo tutto questo non si vede: si misura con le prove
d'interfaccia (`test_barraDellaHome_ogniModoHaUnNome`).

La barra non ridà spazio da sola a un pulsante che cresce: cambiando tema a finestra aperta tagliava la scritta. Il pulsante chiede di non essere
compresso, e se il posto manca va intero nel menu in fondo alla barra. Una prova sulla misura che il pulsante chiede non se ne accorge: serve quella
che ha avuto (`test_barra_pulsantiInteriAlCambioDiTema`).

### 9.8 L'Acido e le altre schermate (decisione 51 del 21 dicembre 2026, attuata il 22)

**La tavolozza** (`AcidPalette.swift`) segue le regole dell'Ambra contro l'abbaglio, provate per tutte e due (`test_ambraEAcido_nonAbbagliano`):
sugli scuri il tasto è una giada piena non più luminosa del tasto dell'Elettrico, il lime solo nell'angolo che sfuma; sui chiari verde bosco
scuro, almeno 5,5 a 1 sulla pagina. I colori dei ruoli vengono da un banco (`strumenti/ruoli_acido.py` del laboratorio): la distanza minima fra
due ruoli è almeno 10,7 con le tre dicromie. Sui chiari il colore dei titoli sta sotto 6,9 a 1 su pagina e riquadro: appena sopra 7 su una
superficie sola, con Aumenta contrasto (soglia 7) la guida di lettura non potrebbe quasi attenuarlo.

**La scena** (`AcidScene.swift`) usa gli attrezzi dell'Ambra (la linea morbida coi suoi campioni, la dissolvenza della luce ai capi): lame a
mezzaluna dipinte a fasce dal petrolio del taglio al lime del dorso, col riflesso che passa da una all'altra; una lama lunga che passa sotto;
fasci di fili che si avvicinano e si allontanano, e se cominciano dentro la schermata si accendono nei primi 140 punti; archi d'angolo che
sfumano verso i capi, corti a destra; tre o quattro segni piccoli dove non c'è niente (né zone calme, né lame): la luna e il segno
dell'acqua, solo curve, perché un triangolo somiglia a un indicatore d'apertura o a una freccia d'ordinamento, una croce a un pulsante per
chiudere (prima passata di revisione; una prova vuole i segni senza lati dritti). Raggi e fumo si appoggiano sopra la barra delle schede, e
il «pavimento» della scena è solo una zona che tocca il bordo in basso. Discreta: un fascio e il profilo di una lama, a filo, fermi.

**I raggi sono colonne che pendono.** `AuroraColumn.lean` sposta la cima di lato, per ogni punto d'altezza: il contorno è un parallelogramma, la
sfumatura resta dall'alto in basso, e i bordi si ammorbidiscono come quelli delle colonne dritte (tagliati netti, i raggi sembravano
tratteggiati). La prova del contrasto sotto aloni e veli misura ogni punto dove la colonna sta davvero (`depth(of:)`), e conta un punto sul
confine fra due colonne in una sola, come `CGRect.contains`: chiuso da tutti e due i lati, lo contava due volte e dava l'Ambra a 3,3 a 1
invece dei suoi 4,6.

**Le altre schermate dell'iPhone e dell'iPad**, comprese dal 22 dicembre «Lettura migliore» e «Letture dal Mac». `ScreenBackdrop(…, sober: true)` chiede al più il livello discreto; zone calme in più che
conosce solo la schermata (`extraCalm`: la barra di ricerca, il filtro dei tag, la scritta della lista vuota), e quelle delle scritte di una
tabella vuota. Con un fondo sobrio la tabella (`ScaboTableView.calmsSectionTexts`) mette dietro le scritte e i comandi di ogni intestazione e
piè di sezione una `CalmBandView`, rifatta se l'intestazione viene riusata con scritte diverse; quella dei piè sfuma verso l'alto, dove
stanno le righe. Sotto un titolo grande (il primo avvio; nelle pile delle schede è spento) la zona della barra in alto si misura solo con
la lista in cima, col titolo aperto, e resta quella: scorrendo il titolo si richiude, e il disegno, che deve stare fermo, salterebbe; dopo un
cambio di larghezza resta la misura vecchia finché la lista non torna in cima. Mentre la lista si tira giù oltre la cima il titolo scende
con la barra stirata: il disegno resta fermo, e una maschera sfumata (`CAGradientLayer` sulla `DecorationView`, senza rifare il disegno) ne
nasconde la parte fin sotto il titolo spostato più il margine delle zone calme. Il fondo diventa la prima sottovista, dove UIKit cerca la vista che scorre sotto le barre: dove
prima c'era la tabella, `setContentScrollView` gliela indica, e il comportamento delle barre resta quello di prima. Le finestre sopra il
libro non hanno fondo decorato: `screenIsVisible(true)` direbbe che la lettura è finita mentre il libro è ancora sotto.

**Una schermata nuova col fondo sobrio** (il modello è `SettingsViewController`), in quattro passi: in fondo a `viewDidLoad`, con la tabella già
al suo posto nella vista, `backdrop = ScreenBackdrop(owner: self, behind: tableView, sober: true)`; in `viewDidLayoutSubviews`,
`backdrop.update()`; in `viewIsAppearing`, `backdrop.screenIsVisible(true)`; in `viewDidDisappear`, `backdrop.screenIsVisible(false)`. La tabella è
una `ScaboTableView`, con le righe opache. Ciò che sta sulla pagina fuori dalla tabella si dichiara in `extraCalm`. Se il fondo si crea prima che
la tabella sia nella vista, `setContentScrollView` non parte e il fondo della barra in alto non la segue più. Se si dimentica `viewIsAppearing`,
il disegno liberato da un libro non torna. Se la schermata è un elenco solo, basta ereditare da `SoberListViewController`, che fa tutti e quattro i
passi. Un `UITableViewController` non può avere il fondo, perché la sua vista è la tabella stessa. Chi converte una schermata nata così rimette
anche i margini della pagina (`tableView.preservesSuperviewLayoutMargins = true`): senza, le righe si spostano di quattro punti e il riquadro non
comincia più sotto il titolo.

**Sul Mac.** La Diagnostica si veste come le Impostazioni (`AspettoMac.vesti`, `OsservatoreAspetto`); i suoi tre comandi sono `PulsanteScabo`, e una
prova controlla che per VoiceOver e per la tastiera siano uguali al pulsante di sistema di prima. «Modelli e officina» riceve la tavolozza
nell'ambiente di SwiftUI (`tavolozzeScabo`, la chiara e la scura, scelte dalla vista col suo `colorScheme`, insieme alle scritte; il fondo
della finestra è un colore dinamico calcolato prima): fondo della pagina e dei riquadri; scritte e pulsanti restano di sistema, che seguono
già il chiaro e lo scuro del tema. L'audit delle prove d'interfaccia di quella finestra rimisura sulla fotografia i rilievi di contrasto,
come quello della finestra principale.
