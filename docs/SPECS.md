# ScaboPDF — Specifiche di Progetto
> Versione 0.4 — Aggiornata con quattro regimi acustici A/B/C/D Layout 4 (decisione utente formalizzata maggio 2026)
> Stato: bozza di lavoro, da aggiornare sessione per sessione

> **Nota di allineamento (2026-06-13).** Due punti di questo documento sono superati.
> (1) I **«quattro regimi acustici A/B/C/D»** del Layout 4 sono stati rimpiazzati dai
> **sei regimi di lunghezza** MICRO/SHORT/MEDIUM/LONG/VERY_LONG/MEGA
> (vedi `docs/LAYER2_PRODUCT_DECISIONS.md` § 10.4 e § 16). (2) L'**ambiente di
> sviluppo** non è più «Ubuntu 90% / MacInCloud PAYG 10%»: si lavora su **Mac fisico
> con Xcode 26.5** e l'app Layer 2 è **Swift/UIKit puro** (non React Native). La
> sostanza di prodotto (accessibilità, Layout, vincoli VoiceOver) resta valida.

---

## Identità del Progetto

| Proprietà | Valore |
|-----------|--------|
| **Nome app** | ScaboPDF |
| **Sviluppatore** | Scabo / Scabo03 |
| **Piattaforma primaria** | iOS e iPadOS |
| **Categoria App Store** | Produttività / Accessibilità |

---

## A. Identità Visiva e Design System

> **Riscritto il 20 dicembre 2026** (decisione 48, `docs/LAYER2_PRODUCT_DECISIONS.md` § 12.16; giro «overhaul grafico, prima tappa») e
> aggiornato il 21 con l'Ambra, i blu nuovi dell'Elettrico e i temi sul Mac (decisione 49), e il 22 con l'Acido e le altre schermate
> (decisione 51).
> Fino alla build 73 dell'iPad e alla 9 del Mac valeva un'identità austera: un tema scuro su nero, accenti fissi, decorazioni quasi
> nulle, divieto di ombre, di raggi oltre gli 8 punti, di trame, di sfondi non uniformi, di giallo e di animazioni. Quel testo è nella
> storia di git. La tecnica (assi, precedenze, vetro) sta in `docs/DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md` § 9; i valori dei colori
> stanno nel codice (`ScaboCore/Atmosphere.swift` e, per l'Ambra e l'Acido, `AmberPalette.swift` e `AcidPalette.swift`), verificati uno per
> uno dalle prove.

### A.1 Filosofia visiva

ScaboPDF è un'app **accademica e ricca**: l'aspetto è curato e decorato, il carattere resta quello della pubblicazione scientifica e
giuridica di qualità. Al livello pieno le decorazioni sono marcate e decise, a quello intermedio sobrie e discrete, e si possono
togliere. Non è mai infantile, bizzarra, stroboscopica né pacchiana.

Tre principi vengono prima della bellezza:

1. **La forma prima della scritta.** Un comando si trova dal suo fondo pieno e colorato, o dal suo contorno, prima ancora di leggerlo.
   Il contrasto delle forme conta quanto quello del testo.
2. **Chi ascolta non perde e non sente niente.** Decorazioni e movimento non esistono per VoiceOver, per il Controllo interruttori, per
   la tastiera. Le parole, l'ordine e i posti dei comandi non cambiano con l'aspetto (due eccezioni piccole, dichiarate nel § A.6).
3. **Il testo dei libri è intoccabile.** Nel contenitore del testo non c'è nessuna decorazione, e nella vista di lettura non si muove
   niente, a nessun livello.

### A.2 Le atmosfere e la palette

L'aspetto è un'**atmosfera**: una tavolozza e un linguaggio decorativo. Sono tre, e dalla terza tappa dell'overhaul ci sono tutte nell'app.

| Atmosfera | Linguaggio decorativo | Stato |
|---|---|---|
| **Elettrico** | Tantissimi frammenti piccolissimi e intrecciati, come scintille elettrostatiche, con piccole scariche e fulmini a catena. I blu vanno dall'indaco al ciano, per zone | nell'app dalla prima tappa; è quella di serie |
| **Ambra** | Aurora e nebbie, nastri di blu, oro e arancio che si intrecciano, reticoli sottili, eliche come il DNA | nell'app dalla seconda tappa |
| **Acido** | Linee, curve, sagome gassose e fumose, filamenti e segni alchemici: lame lucide a mezzaluna, fasci di fili, raggi di sbieco, un fumo, archi agli angoli in basso, pochi segni fatti di curve (la luna, il segno dell'acqua). I verdi del petrolio, dell'acqua, dell'acido e del lime | nell'app dalla terza tappa |

L'atmosfera si sceglie nelle Impostazioni, subito dopo il tema, e **il tema non la cambia**: il tema dice quanto è chiaro lo sfondo,
l'atmosfera di che colori è fatta l'app. Ogni atmosfera ha una tavolozza per ciascuna delle **cinque famiglie di sfondo**. I temi restano
così riconoscibili da un'atmosfera all'altra: la crema di Comfort resta crema, il nero di Ipovisione resta nero.

| Famiglia | Quando | Elettrico: fondo, riquadro, testo, tasto pieno | Ambra: fondo, riquadro, testo, tasto pieno |
|---|---|---|---|
| Notte | «Scuro ad alto contrasto», e «Segui il sistema» col sistema scuro | `#070B21`, `#10173B`, `#E3E8FA`, `#17B6FF` | `#0C1122`, `#182038`, `#F4ECDD`, `#E39D2C` |
| Nero | «Testo grande, contrasto massimo», e Aumenta contrasto sugli scuri | `#000000`, `#0A0F28`, `#F1F4FF`, `#33C6FF` | `#000000`, `#12131C`, `#FFF7E8`, `#ECAC42` |
| Bruma | «Segui il sistema» col sistema chiaro | `#F1F5FF`, `#FCFDFF`, `#0D1233`, `#0A42E4` | `#F5F8FE`, `#FDFEFF`, `#1B1730`, `#8F4200` |
| Crema | «Chiaro e caldo, lettura riposante» | `#F5F2EB`, `#FBF9F4`, `#191C2B`, `#1746CC` | `#F5F2EB`, `#FBF9F4`, `#231B12`, `#8C450B` |
| Calma | «Calma, poche distrazioni» | `#10131D`, `#191E2C`, `#D6DAE6`, `#84BDE8` | `#15151B`, `#1F1F27`, `#E0D9CD`, `#D2B07A` |

L'Acido, sulle stesse famiglie (fondo, riquadro, testo, tasto pieno): Notte `#06151A`, `#0E2228`, `#E4F2EA`, `#22B887`; Nero `#000000`,
`#0A1614`, `#E9F5EE`, `#36CB98`; Bruma `#F2F7F4`, `#FCFEFD`, `#0E1F19`, `#0A6642`; Crema `#F5F2EB`, `#FBF9F4`, `#1A2018`, `#2F6420`; Calma
`#11171A`, `#1A2226`, `#D8E2DC`, `#84BB9D`.

**Oro e arancio senza abbaglio.** Sulle pagine scure i tasti dell'Ambra sono d'ambra piena, mai gialli: la loro luminanza non supera quella
dei tasti dell'Elettrico e sta sotto la metà di quella del bianco, con la scritta quasi nera; il testo è avorio. Sulle pagine chiare tasti e accenti
sono d'ambra bruciata con la scritta bianca, perché un oro chiaro sparirebbe: lì l'oro chiaro vive solo nelle decorazioni.

**Il verde acido senza abbaglio**, con la stessa regola. Sulle pagine scure i tasti dell'Acido sono d'una giada piena, mai verde acido o
lime, e la loro luminanza non supera quella dei tasti dell'Elettrico; il lime colora solo l'angolo che sfuma del tasto; il testo è un bianco
appena verde. Sulle pagine chiare tasti e accenti sono d'un verde bosco scuro con la scritta bianca. Il verde acido e il lime vivono nelle
decorazioni.

Il testo ha tre luminosità (attenuata, equilibrata, massima): per il testo il bianco e il nero puri sono ammessi solo come luminosità
massima, che è una scelta della persona, di Ipovisione o di Aumenta contrasto. (Il nero puro è anche la pagina della famiglia Nero, il
bianco puro la scritta dei tasti sui fondi chiari e il segno del fuoco su Notte e Nero.) I colori dei ruoli della lettura (titoli, rimandi, modifiche, parti
procedurali, note) cambiano con la famiglia e restano distinguibili anche con le tre forme comuni di daltonismo. Con «Senza colore»
accenti, tasti e decorazioni prendono i toni del testo.

**Le soglie**, provate su ogni combinazione di famiglia, luminosità, Aumenta contrasto e «Senza colore»:

- testo e scritte sui tasti: almeno 4,5 a 1. Nel tema a contrasto massimo, 7 a 1 per tutto, colori dei ruoli compresi; con Aumenta
  contrasto, 7 a 1 per testo e scritte sui tasti (sui fondi chiari i colori dei ruoli restano sopra 5 a 1);
- forma e bordo dei comandi, indicatore del fuoco: almeno 3 a 1;
- i tasti sopra le decorazioni si misurano nel caso peggiore: vetro del tutto trasparente, con dietro il nero, il bianco, il fondo, il
  riquadro e ogni tono delle decorazioni; e in ogni loro tono, cioè il colore pieno, l'angolo chiaro e il tasto premuto. Dove la scritta
  non reggerebbe, il tasto prende più colore;
- il testo che la guida di lettura attenua resta sopra le stesse soglie del testo, anche dentro i riquadri (con Aumenta contrasto, sui fondi
  chiari, un titolo che intero non arriva a 7 tiene 4,5). La guida evidenzia l'elemento in lettura e attenua gli altri finché quell'elemento è
  in vista: senza VoiceOver, aprendo un libro dall'inizio o allontanandosi col dito, il testo è tutto pieno. Il tema «Calma» del Mac fa lo
  stesso.

### A.3 Tipografia

| Ruolo | Font | Dimensione | Peso |
|-------|------|------------|------|
| Testo e note dei libri, iPhone e iPad | SF Pro Text (stile «body») | 17pt | Regular |
| Titoli di livello 1, 2 e 3 dei libri, iPhone e iPad | SF Pro Display (stili «title 1», «title 2» e «title 3») | 28, 22 e 20pt | Regular |
| Titoli di livello 4, articoli e separatori dei libri, iPhone e iPad | SF Pro Text (stile «headline») | 17pt | Semibold |
| Voci della Consultazione Rapida, dalle più alte alle più interne | stili «title 2», «title 3», «headline», poi «body» | 22, 20, 17 e 17pt | Regular; «headline» Semibold |
| Libri sul Mac | SF Pro Text | 16pt (26 con «Testo grande») | Medium; i titoli Bold, della stessa misura |
| Selettore di Layout e comandi che concludono | SF Pro Text (stile «headline») | 17pt | Semibold |
| «Indietro», comandi secondari in cima alle finestre, «Nuovo workspace», etichette dei tag | SF Pro Text (stile «body») | 17pt | Regular |
| Scritte della barra dello schermo diviso | SF Pro Text (stile «footnote») | 13pt | Regular |
| Pulsanti del Mac | SF Pro Text | 13pt (17 con «Testo grande») | Semibold |
| Titolo della schermata | SF Pro Display (stile «large title») | 34pt | Bold |

Le misure sono quelle alla dimensione del testo di serie: su iPhone e iPad crescono con quella scelta dalla persona, sul Mac le cambia solo il
tema «Testo grande».

Uso esclusivo di font di sistema Apple per garantire la massima compatibilità con VoiceOver e le preferenze di accessibilità dell'utente (Dynamic Type).

### A.4 Decorazioni, pulsanti e movimento

**Le decorazioni.**

- Tre quantità: **piene** (marcate e decise), **discrete** (pochi segni sottili e fermi), **nessuna**.
- Vivono nella schermata iniziale: ai bordi, fra le sezioni e anche al centro. Le altre schermate dell'iPhone e dell'iPad (Tag, workspace
  e cartelle, Ricerca, Impostazioni, segnalibri per tag, primo avvio, e dal 22 dicembre «Lettura migliore» e «Letture dal Mac») hanno dalla
  terza tappa un fondo più sobrio: al più discreto, quindi
  fermo, anche con le decorazioni piene; le scritte delle intestazioni e dei piè di sezione hanno la loro zona calma. Le finestre che si
  aprono sopra un libro non ne hanno. Sul Mac le decorazioni stanno nella finestra principale; libri, Impostazioni, primo avvio, guida,
  Diagnostica e «Modelli e officina» hanno la tavolozza, senza decorazioni; i fogli e gli avvisi restano di sistema. Nella vista di lettura di
  iPhone e iPad c'è solo un filo fermo sotto la barra degli strumenti, fuori dal contenitore del testo; in quella del Mac niente.
- Non passano mai sotto una scritta, e lasciano una **zona calma** intorno a ogni scritta e a ogni comando.
- Non somigliano mai a un comando, e non portano mai un'informazione.
- Sono una cosa sola, disegnata con un seme fisso: la schermata di oggi è uguale a quella di domani.

**I pulsanti.**

- **Pieni**, la strada principale: un fondo colorato con un po' di variabilità, poca (un angolo che sfuma verso un tono più chiaro). Su
  iPhone e iPad, dove dietro c'è qualcosa, dietro la lastra sta il vetro di sistema, governato dalle impostazioni del Liquid Glass; sul Mac la
  lastra copre del tutto.
- **Col solo contorno**, una scelta: un bordo di almeno due punti nell'accento, la scritta nel colore del testo.
- **Ciò che è scelto è sempre pieno**, anche col solo contorno: un filtro attivo, il modo dello schermo diviso, la parola scelta si
  distinguono dalla forma. Un'azione secondaria accanto a una principale ha il bordo dei comandi, non la tinta.
- **Premuto**, un tasto pieno cambia tono dalla parte che aumenta lo stacco della scritta; col solo contorno, e con «Senza colore», prende un
  fondo appena diverso, sempre sopra le soglie.
- Con Riduci trasparenza e con Aumenta contrasto il fondo è di un colore solo; con Aumenta contrasto e con Forme pulsanti c'è anche il
  bordo.
- L'area che si tocca dei comandi delle schermate e della barra di lettura resta di almeno 44 punti; la forma può starci dentro. I
  comandi fitti (la barra dello schermo diviso, le etichette dei tag, le parole della sottolineatura) tengono le misure di prima. Sul Mac
  un pulsante è alto almeno 30 punti. Angoli arrotondati fra 8 e 14 punti.
- I campi di testo, gli interruttori e i selettori a segmenti hanno un bordo o un fondo che si stacca, come i pulsanti.

**Il movimento.**

- Solo col livello pieno, solo fuori dalla vista di lettura. Tocca quasi solo la **luminosità** di decorazioni che ci sono già: niente
  compare, niente sparisce, niente si sposta. Quando il disegno arriva (all'avvio e al ritorno da un libro, che se n'era preso la
  memoria) affiora piano, in poco più di un secondo; dove le decorazioni stanno ferme è subito al suo posto.
- È lento e graduale. Elettrico: ogni fulmine si accende e si attenua in undici secondi, uno dopo l'altro, così la luce percorre la catena
  in una dozzina di secondi; le scintille respirano in diciassette, gli aloni in ventitré. Ambra, più lenta: un riflesso percorre i nastri,
  sedici secondi per ciascun tratto; i veli dell'aurora si accendono uno dopo l'altro in ventuno, i reticoli respirano in diciannove, le
  nebbie in ventisette. Acido, la più lenta e la più delicata: un riflesso passa da una lama all'altra, venti secondi per lama; raggi e
  fumo si accendono in ventisei, fili e segni respirano appena in ventitré, i vapori in trentuno. Nessun lampo (WCAG 2.3.1): la luminosità di un
  punto cambia in secondi, non in frazioni di secondo.
- Si può sempre fermare o togliere (WCAG 2.2.2): con «Decorazioni» nelle Impostazioni, e con le impostazioni di sistema qui sotto.
- Si ferma con Riduci movimento, con Attenua luci lampeggianti, col risparmio energetico, col dispositivo caldo, quando l'app non è in
  primo piano, quando la schermata è coperta, durante un'elaborazione, e sul Mac quando la finestra principale è un'altra.

**Restano esclusi:** lampi e luci intermittenti; oggetti che entrano, escono o attraversano la schermata; transizioni vistose; icone
illustrate ed emoji nell'interfaccia; trame sotto il testo; qualunque decorazione dentro un libro.

### A.5 Icona dell'app

L'icona è ancora quella provvisoria del giugno 2026: una «S» quasi bianca (`#F7F9FF`) su un fondo blu ardesia (`#333E65`), la stessa su iPhone, iPad e Mac.

Il disegno pensato prima delle atmosfere non è mai stato fatto: sfondo nero profondo, simbolo in verde smeraldo o blu elettrico, tipografia bold e pulita, nessun gradiente elaborato, nessun effetto tridimensionale, l'impressione di un timbro o di un colophon editoriale.

L'overhaul del 20 dicembre 2026 non la tocca; un'eventuale icona nella tavolozza delle atmosfere è una proposta per il maintainer.

### A.6 I temi e le scelte della persona

Su iPhone, iPad e Mac il tema si sceglie al primo avvio e nelle Impostazioni: «Segui il sistema», «Scuro ad alto contrasto», «Chiaro e caldo»,
«Testo grande, contrasto massimo», «Calma, poche distrazioni» (nella tabella qui sotto i primi nomi sono abbreviati). Ogni tema dà un **punto di partenza** alle tre scelte dell'aspetto, che poi
si cambiano una per una:

| Tema | Decorazioni | Pulsanti | Luminosità del testo |
|---|---|---|---|
| Segui il sistema | Piene | Pieni | Equilibrata |
| Scuro ad alto contrasto | Piene | Pieni | Equilibrata |
| Chiaro e caldo | Discrete | Pieni | Equilibrata |
| Testo grande, contrasto massimo | Discrete | Pieni | Massima |
| Calma, poche distrazioni | Nessuna | Solo contorno | Attenuata |

L'atmosfera sta fuori da questa tabella: di serie è l'Elettrico, e nessun tema la muove. Se la luce che si muove stanca, si sceglie
«Discrete»; se dà fastidio, «Nessuna» (decisione 49: una quantità «piene, ma ferme» non c'è, apposta).

**Sul Mac** i temi sono gli stessi, con gli stessi nomi (dal 21 dicembre 2026), e decidono il chiaro e lo scuro di tutta l'app. «Testo
grande» ingrandisce il testo del libro, l'elenco dei libri e i pulsanti, e mette una riga sottile fra gli elementi del libro; «Chiaro e caldo»
allarga le righe; «Calma» attenua gli elementi che non si stanno leggendo, sempre sopra i contrasti minimi. Anche «Diagnostica» e «Modelli e
officina» hanno la tavolozza, senza decorazioni; in «Modelli e officina» sono della tavolozza i fondi, mentre scritte e pulsanti restano di
sistema. La domanda del primo avvio compare solo a chi è nuovo.

Le impostazioni di accessibilità del sistema valgono sempre sopra ogni scelta.

Nessuna scelta dell'aspetto altera la struttura dell'interfaccia, l'ordine e il posto dei comandi o il comportamento di VoiceOver. Due
eccezioni nei posti, dichiarate, tutte e due nella schermata iniziale di iPhone e iPad: con le decorazioni accese l'intestazione
«Workspaces» e ciò che le sta sotto scendono di otto punti, per dare una zona calma alla decorazione che sta fra le due sezioni; col testo
grande, su uno schermo stretto dove i due non stanno su una riga, «Nuovo workspace» sta sotto il titolo e non di fianco, perché di fianco la parola
«Workspaces» si spezzava a metà.

---

## 0. Principio Fondamentale e Inderogabile: Accessibilità Totale

> **Questo principio ha priorità assoluta su qualsiasi altra considerazione di design, sviluppo o ottimizzazione. Non è negoziabile e non ammette eccezioni.**

### 0.1 Definizione

Ogni singolo elemento del software — senza eccezioni — deve essere al 100% accessibile tramite VoiceOver e sintesi vocale. Questo include:

- Il contenuto dei documenti (obiettivo primario e naturale del progetto)
- Ogni pulsante, controllo e elemento interattivo dell'interfaccia
- Ogni etichetta, titolo e testo descrittivo dell'interfaccia
- Ogni messaggio di stato, notifica, avviso e feedback di sistema
- Ogni opzione nelle impostazioni, qualunque sia la sua importanza percepita
- Ogni schermata, pannello, modale e overlay
- Ogni elemento di navigazione tra sezioni dell'app
- Ogni indicatore di progresso o stato di elaborazione
- Ogni messaggio di errore e di conferma
- Ogni elemento decorativo che abbia un significato funzionale

### 0.2 La regola operativa

**Non esiste un elemento "minore" o "secondario" ai fini dell'accessibilità.**

Un bottone senza `accessibilityLabel`, un'icona senza descrizione, un'opzione nelle impostazioni senza testo leggibile dalla sintesi vocale, costituiscono bug critici esattamente come un crash dell'applicazione. Vengono trattati con la stessa priorità e risolti prima del rilascio di qualsiasi versione, anche di testing.

### 0.3 Motivazione

Il software nasce per risolvere il problema dell'inaccessibilità dei PDF per utenti che dipendono da VoiceOver. Sarebbe una contraddizione radicale — e un fallimento del progetto stesso — se l'app che risolve quel problema contenesse al suo interno elementi inaccessibili. L'utente che usa questo software si affida esclusivamente alla sintesi vocale: non ha alternative per scoprire autonomamente cosa fa un elemento non etichettato.

### 0.4 Implicazioni per lo sviluppo

**Durante la scrittura di ogni componente UI:**
- Ogni elemento interattivo riceve `accessibilityLabel` esplicita e descrittiva
- Ogni elemento informativo riceve `accessibilityHint` dove il comportamento non è autoevidente
- Ogni elemento decorativo privo di significato funzionale viene marcato come `accessibilityElementsHidden = true`
- L'ordine di navigazione VoiceOver viene verificato esplicitamente per ogni schermata
- Nessun componente viene considerato "finito" finché non è stato testato con VoiceOver attivo

**Durante il testing:**
- Ogni sessione di test include obbligatoriamente un ciclo completo con VoiceOver attivo
- Il testing con VoiceOver copre ogni schermata, non solo la schermata di lettura
- I bug di accessibilità UI vengono registrati e risolti prima dei bug funzionali non critici

**Nelle sessioni di sviluppo con Claude Code:**
- Ogni prompt che richiede la creazione di un componente UI include esplicitamente il requisito di accessibilità completa
- Il codice generato viene verificato per la presenza di tutte le proprietà di accessibilità necessarie prima di essere accettato

### 0.5 Standard di riferimento per l'implementazione

- `accessibilityLabel`: presente su ogni elemento interattivo e informativo
- `accessibilityHint`: presente dove l'azione non è autoevidente dal label
- `accessibilityTraits`: corretti per ogni tipo di elemento (button, header, link, ecc.)
- `accessibilityValue`: presente per slider, toggle, progress indicator
- `accessibilityElementsHidden`: applicato a elementi puramente decorativi
- Ordine di focus VoiceOver: logico e coerente con il flusso d'uso in ogni schermata
- Dimensioni minime touch target: 44×44pt per ogni elemento interattivo (linea guida Apple HIG)

---

## 1. Visione e Obiettivo

### 1.1 Problema che il software risolve
I PDF giuridici e accademici italiani sono quasi universalmente privi di struttura accessibile (non tagged). Le app di lettura PDF esistenti (Adobe Acrobat, PDF Expert) presentano problemi gravi e progressivamente peggiorati con VoiceOver su macOS e iOS:

- VoiceOver aggancia elementi UI dell'applicazione (slider di navigazione, indicatore di pagina) invece del contenuto, rendendo necessario disattivare e riattivare VoiceOver ad ogni cambio pagina
- I tag strutturali, quando presenti, vengono spesso ignorati perché VoiceOver privilegia l'ordine geometrico rispetto alla struttura semantica
- Il bug FB14496130 (page skipping) causa salti spontanei durante la lettura automatica di PDF lunghi in Preview
- Layout a doppia colonna vengono letti nell'ordine geometrico, producendo testo privo di senso

### 1.2 Approccio architetturale fondamentale
Il software **non è un visualizzatore PDF con accessibilità migliorata**. È un **convertitore PDF che produce un'esperienza di lettura nativa**.

Il PDF è il formato di ingresso, non il formato di visualizzazione. Il flusso è:

```
PDF in ingresso
    ↓
Estrazione e classificazione semantica
    ↓
Rappresentazione interna strutturata (indipendente dal layout originale)
    ↓
Rendering in uno dei layout di output selezionati
    ↓
Presentazione tramite componente nativo (UITextView / UIAccessibilityReadingContent)
```

Questo approccio elimina strutturalmente:
- Il problema del focus hijacking (nessun elemento UI superfluo nell'Accessibility Tree)
- Il bug di page skipping (PDFKit non è coinvolto nella lettura)
- La latenza dell'Accessibility Tree per documenti grandi

---

## 2. Input Supportati

### 2.1 Principio generale
Il software accetta qualsiasi PDF testuale. Le differenze di layout tra i vari tipi di documento (doppia colonna, singola colonna non accessibile, articolo scientifico, voce enciclopedica, manuale) **non richiedono pipeline separate**. Sono tutte varianti dello stesso problema: estrazione del flusso testuale ordinato correttamente e classificazione semantica dei blocchi.

Il tipo di layout originale è irrilevante una volta che la rappresentazione interna è costruita.

### 2.2 Tipi di documento target (priorità decrescente)
1. **Codici annotati** (es. Giuffrè, Zanichelli) — analisi completa disponibile, vedi `ANALYSIS_GIUFFRE.md`
2. **Articoli di riviste giuridiche** — da analizzare in sessione dedicata
3. **Manuali e trattati** — da analizzare in sessione dedicata
4. **Massimari e raccolte di giurisprudenza** — da analizzare in sessione dedicata
5. **Testi universitari di diritto** — da analizzare in sessione dedicata

### 2.3 Esclusioni esplicite
- Immagini, fotografie, diagrammi: ignorati e rimossi
- Testo reso come immagine (senza strato testuale estraibile): ignorato
- Eccezione: se un elemento grafico ha testo estraibile associato, quel testo viene conservato

### 2.4 Garanzie di integrità del contenuto
La pipeline di estrazione opera in tre livelli di sicurezza:

**Livello 1 — Conservazione totale in estrazione**
Il parser non scarta nulla durante l'estrazione. Ogni span viene registrato con tutte le proprietà tipografiche. Le decisioni di esclusione avvengono solo in fase di classificazione e solo per elementi che soddisfano criteri espliciti e sicuri (footer copyright, running header con font identificati).

**Livello 2 — Classificazione conservativa**
Quando il classificatore è incerto, il blocco viene marcato come `UNCLASSIFIED` e incluso nell'output, non scartato. È preferibile avere un blocco in eccesso che perdere contenuto.

**Livello 3 — Verifica quantitativa post-conversione**
Confronto del conteggio caratteri/parole tra testo estratto dal PDF originale e testo nell'output. Se la differenza supera una soglia configurabile, il sistema segnala un'anomalia.

---

## 3. Architettura della Pipeline di Elaborazione

### 3.1 Fase 1: Analisi diagnostica
Per ogni PDF in ingresso:
- Rilevamento PDF tagged vs non-tagged
- Identificazione del sistema tipografico (font, dimensioni, flag)
- Rilevamento geometria delle colonne
- Rilevamento tipo di documento (lookup sulla firma tipografica)
- Rilevamento font con encoding Custom o Identity-H senza CMap (rischio testo corrotto)

### 3.2 Fase 2: Estrazione con coordinate
Estrazione di ogni span con:
- Testo
- Font name
- Font size
- Flags (bold, italic, bold+italic)
- Bounding box (x0, y0, x1, y1)
- Numero di pagina
- Colore

Strumento primario: **PyMuPDF (fitz)** — `page.get_text("dict")`

### 3.3 Fase 3: Classificazione semantica
Ogni blocco viene classificato in una delle seguenti categorie:

| Categoria | Tag interno |
|-----------|-------------|
| Intestazione documento (libro, parte, titolo) | `HEADING_1` |
| Intestazione capitolo / capo | `HEADING_2` |
| Intestazione sezione / paragrafo | `HEADING_3` |
| Numero e rubrica articolo | `ARTICLE_HEADER` |
| Comma / testo normativo | `ARTICLE_BODY` |
| Nota a piè di pagina | `NOTE` |
| Blocco procedurale (competenza, arresto, ecc.) | `PROCEDURAL` |
| Testo corpo (dottrina, manuale) | `BODY` |
| Running header | `ARTIFACT` (scartato) |
| Footer copyright | `ARTIFACT` (scartato) |
| Non classificato | `UNCLASSIFIED` (conservato) |

### 3.4 Fase 4: Ricostruzione dell'ordine logico
Per documenti a doppia colonna:
1. Separazione blocchi per colonna (soglia x identificata in fase di analisi)
2. Ordinamento per y all'interno di ogni colonna
3. Merge delle colonne nell'ordine: colonna sinistra → colonna destra, pagina per pagina
4. Gestione delle discontinuità di articolo tra colonne (articolo che inizia a sinistra e continua a destra)

### 3.5 Fase 5: Risoluzione delle note
Algoritmo di associazione nota → articolo di appartenenza:

**Regola primaria:** una nota appartiene all'ultimo `ARTICLE_HEADER` o `ARTICLE_BODY` che precede il blocco nota nella stessa colonna e nella stessa pagina.

**Regola di disambiguazione per note omonime** (es. due note "(1)" nella stessa colonna):
- La nota `(N)` appartiene al blocco precedente più prossimo che contiene il rimando `(N)` nel suo testo
- La corrispondenza è lessicale (presenza del pattern `(N)` nel testo del blocco), non solo geometrica
- La prossimità verticale è il criterio di tie-breaking quando la corrispondenza lessicale è ambigua

**Caso speciale — note a cavallo di pagina:**
- Se l'articolo inizia nella colonna sinistra e continua nella colonna destra, le note sono associate all'articolo tramite il numero di rimando presente nel testo, indipendentemente dalla colonna

### 3.6 Fase 6: Rendering nel layout selezionato
La rappresentazione interna viene renderizzata nel layout scelto dall'utente. Il cambio di layout non richiede ri-elaborazione del PDF.

---

## 4. Layout di Output

### 4.1 Principio comune
Tutti i layout condividono:
- Colonna singola
- Tema scuro ad alto contrasto (default, configurabile)
- Font grande e leggibile
- Nessun elemento UI nell'Accessibility Tree tranne il contenuto e i controlli essenziali
- Implementazione tramite `UIAccessibilityReadingContent` con `causesPageTurn`

### 4.2 Layout 1 — Lettura Continua
**Caso d'uso:** studio sistematico, lettura integrale  
**Struttura:**
- Sezione / capo in evidenza
- Numero e rubrica articolo
- Commi in sequenza
- Separatore visivo
- Tutte le note in ordine numerico, immediatamente dopo l'ultimo comma
- Blocco procedurale (se presente) dopo le note

**Note:** tutte in fondo all'articolo, in ordine numerico, senza eccezioni

### 4.3 Layout 2 — Consultazione Rapida
**Caso d'uso:** uso in udienza, ricerca veloce di un articolo specifico  
**Struttura:**
- Densità alta
- Numero e rubrica articolo prominenti (ottimizzati per navigazione rapida con rotore VoiceOver)
- Testo commi
- Note collassate in una riga sintetica dopo i commi
- Blocco procedurale sintetizzato su una riga

**Note:** collassate in sommario sintetico, espandibili on-demand

### 4.4 Layout 3 — Struttura Visibile
**Caso d'uso:** uso misto (vista + VoiceOver), studio con supporto visivo  
**Struttura:**
- Gerarchia H1/H2/H3 resa esplicita con indentazione progressiva e separatori visivi
- Banner colorati che distinguono note e blocchi procedurali
- Ottimizzato per chi usa il documento anche con la vista

**Note:** tutte in fondo alla sezione con banner separatore visivo esplicito

### 4.5 Layout 4 — Dottrina Inline
**Caso d'uso:** articoli di riviste giuridiche, saggi, monografie  
**Struttura:**
- Flusso continuo del testo
- Note inserite inline nel flusso, **tutte senza eccezioni**
- La posizione di inserimento dipende dalla struttura sintattica, non dalla posizione tipografica

**Regole di posizionamento delle note (inline totale):**

| Caso | Comportamento |
|------|---------------|
| Rimando singolo a fine frase | Nota inserita dopo il punto fermo |
| Rimando singolo nel mezzo di una frase | Nota spostata a fine frase (mai nel mezzo) |
| Rimandi multipli nella stessa frase | Tutte le note di quella frase raggruppate dopo il punto fermo, lette in sequenza con segnale unico di apertura/chiusura |
| Paragrafo con mix di frasi singole e multiple | Ogni frase gestita secondo le regole sopra, indipendentemente |

**Differenziazione acustica delle note (Layout 4) — quattro regimi A/B/C/D:**

| Regime | Soglia caratteri | Comportamento VoiceOver |
|--------|------------------|-------------------------|
| A — nota breve | < 100 car. | Parola "nota" pronunciata rapidamente, testo nota inline, ripresa immediata del flusso senza interruzione percepibile |
| B — nota media | 100–500 car. | Breve pausa, segnale acustico discreto di apertura, lettura inline del testo, segnale di chiusura, ripresa del flusso |
| C — nota lunga | 500–1500 car. | Ducking pieno dell'audio del corpo, voce di durata 30–90 secondi, pause-marker tra apertura e chiusura, ripresa del flusso |
| D — mini-saggio | ≥ 1500 car. | Ducking pieno, voce > 90 secondi, pause-marker obbligatorio + accent acustico distinto per segnalare la lunghezza eccezionale, opzione utente di posticipazione a fine sezione |

**Motivazione dei quattro regimi**: l'analisi statistica condotta su dieci campioni di voci EdD e su due campioni di Dottrina DeJure ha mostrato che le note ≥ 1500 caratteri (regime D) sono presenti in modo non marginale in voci dense moderne (tre voci del 1997, del 1998 e del 2022, rispettivamente al 2%, all'1,8% e al 5,6%) e storiche (una voce del 1966 al 6,5%, max 4.010 caratteri), oltre che nella Dottrina DeJure più ricca (v07 al 10%, picchi 4.000–5.000 caratteri). Senza il regime D, una nota di 4.000 caratteri verrebbe trattata percettivamente come una di 600 caratteri, perdendo la distinzione fondamentale tra commento lungo e mini-saggio. I quattro regimi consentono al sintetizzatore vocale di adattare il rendering acustico in modo proporzionato alla densità informativa della nota.

**Soglie e taratura**: le soglie 100 / 500 / 1500 caratteri sono il risultato dell'analisi statistica delle distribuzioni reali e non vanno modificate arbitrariamente. Eventuali raffinamenti (es. transizione fluida tra regimi adiacenti) possono essere sperimentati in fase di sviluppo, ma le quattro classi devono rimanere distinte per garantire la riconoscibilità percettiva delle note di diversa entità.

---

## 5. Gestione dell'Interfaccia Utente

### 5.1 Interfaccia di lettura
- Nessun slider di navigazione esposto all'Accessibility Tree
- Nessun indicatore di pagina esposto all'Accessibility Tree
- Elementi UI decorativi marcati come artefatti
- Solo il contenuto del documento e i controlli essenziali sono accessibili a VoiceOver
- Cambio pagina automatico tramite `causesPageTurn` senza intervento manuale

### 5.2 Selezione del layout
- Il layout è una preferenza per documento, non un'impostazione globale
- Cambiare layout non richiede riconversione del PDF
- Il layout predefinito è configurabile dall'utente
- La selezione avviene prima della lettura, non durante

### 5.3 Preferenze di conservazione
- Impostazione "includi tutto" vs "includi solo classificato con certezza"
- Default per uso giuridico: "includi tutto" (ogni parola ha rilevanza potenziale)

### 5.4 Guida con la voce (decisione 47, dicembre 2026)
- Una visita guidata parlata, a passi, dentro l'app (iPhone, iPad, Mac): Home, poi un documento scritto apposta che passa dalla catena vera
- La voce della guida non si sovrappone a VoiceOver. iOS: le frasi con cui la guida risponde a un gesto o a un fatto hanno la
  precedenza sulla coda di VoiceOver (VoiceOver dice il nome dell'elemento raggiunto o l'inizio del blocco, poi la guida lo zittisce e
  parla a volume pieno; dove il passo chiede di ascoltare, tutto il testo); un gesto nuovo ridà la precedenza a VoiceOver, e
  un'istruzione interrotta torna una volta, quando VoiceOver ha finito. Mac: a turni, col pulsante «Ascolta», quando VoiceOver è acceso
- Su tutte le piattaforme: quando viene il suo turno, una frase che intanto non vale più (la nota superata, la finestra già aperta, uno
  scrub ripensato) non si dice, o lascia il posto a quella giusta per dove sta la persona (sul Mac il turno è «Ascolta», e la finestra
  della guida mostra ciò che si sentirà); un errore fatto mentre la guida spiega si commenta subito, al posto dell'istruzione interrotta;
  mentre la persona scrive in un campo la guida tace
- iOS con VoiceOver: le frasi che dicono dove si è hanno una forma per chi è già fra i comandi (dimensione del testo, uscita) e una per
  chi ha già lasciato l'elemento (conferme di «Importa» e del salto al richiamo); nella scelta dei file la guida non zittisce mai VoiceOver
- Ogni frase ha il suo testo, leggibile con VoiceOver e col braille; l'ultima istruzione si ripete; funziona anche senza VoiceOver
- Ogni passo dice com'è fatto lo schermo e dove sta ogni cosa, anche con VoiceOver, con le posizioni misurate sull'interfaccia vera;
  lo scrub si nomina per intero («lo strofinamento a due dita, detto anche scrub») solo la prima volta, poi «scrub»
- Proposta al primo avvio, mai imposta; si esce in ogni momento; si riapre dalle Impostazioni (e dal menu «Aiuto» sul Mac)
- Alla fine tutto torna com'era, salvo ciò che la persona sceglie di tenere (il documento della guida, la dimensione del testo)
- Audio generato una volta (ElevenLabs, Eleven v4) e incluso nell'app: nessuna rete
- Dettagli e motivazioni: `docs/LAYER2_PRODUCT_DECISIONS.md`, decisione 47 (§ 12.16); il testo nel copione
  `app/ios/ScaboGuide/Sources/ScaboGuide/Resources/COPIONE.md`

---

## 6. Stack Tecnologico

### 6.1 Piattaforma target
- **Primaria:** iOS e iPadOS
- **Secondaria (fase successiva):** macOS tramite React Native for macOS
- **Android:** architettura predisposta, implementazione in fase futura

### 6.2 Distribuzione del workflow

| Ambiente | Quota | Attività |
|----------|-------|----------|
| Ubuntu via WSL (Windows) | ~90% | Pipeline Python, logica app React Native, testing unitario |
| MacInCloud PAYG | ~10% | Compilazione iOS, firma codice, TestFlight, test VoiceOver su dispositivo reale |

### 6.3 Layer 1 — Pipeline di estrazione (Python, Ubuntu)
- **Runtime:** Python 3.11+
- **Estrazione PDF:** PyMuPDF (fitz) — `page.get_text("dict")`
- **Output:** JSON strutturato con rappresentazione semantica del documento
- **Testing:** pytest su Ubuntu, completamente indipendente da iOS
- **Note:** questo layer è cross-platform per definizione, non richiede mai MacInCloud

### 6.4 Layer 2 — Applicazione mobile (React Native)
- **Framework:** React Native (esperienza pregressa confermata)
- **Linguaggio:** JavaScript / TypeScript
- **Sviluppo:** principalmente su Ubuntu, compilazione su MacInCloud
- **Moduli nativi custom (Swift):** necessari per UIAccessibilityReadingContent e causesPageTurn — scritti in Swift, bridgiati a React Native
- **Storage locale:** AsyncStorage per preferenze, file system nativo per documenti convertiti
- **Sincronizzazione:** iCloud Drive (fase 1), Google Drive SDK (fase 2)

### 6.5 Layer 3 — Differenziazione acustica (integrazioni esterne)
- **Voci sintetiche per note significative:** ElevenLabs API (abbonamento esistente)
- **Segnali acustici discreti:** StableAudio (abbonamento esistente)
- **Fallback:** voce di sistema iOS quando connettività non disponibile
- **Nota:** queste integrazioni sono un upgrade della versione base, non un prerequisito

### 6.6 Formato di scambio tra layer
```json
{
  "document_id": "uuid",
  "source_type": "codice_annotato_giuffre",
  "metadata": { "title": "...", "pages_original": 2640 },
  "sections": [
    {
      "id": "sec_001",
      "type": "HEADING_1",
      "text": "CODICE PENALE",
      "level": 1
    },
    {
      "id": "art_309",
      "type": "ARTICLE_HEADER",
      "text": "309. Riesame delle ordinanze...",
      "notes_refs": [1, 2],
      "children": [
        { "type": "ARTICLE_BODY", "comma": 1, "text": "..." },
        { "type": "NOTE", "number": 1, "text": "...", "length": 245 },
        { "type": "PROCEDURAL", "entries": [...] }
      ]
    }
  ]
}
```

### 6.7 Componenti da valutare
- Necessità di LLM per classificazione: **probabilmente non necessaria** per documenti con firma tipografica identificata. Da rivalutare per documenti con formattazione irregolare o per editori non ancora mappati.
- Pipeline OCR per PDF scansionati: fuori scope nella fase iniziale

---

## 7. Domande Aperte e Sessioni Future

### 7.1 Analisi documenti da completare
- [x] Codici annotati Giuffrè (penale 2025 + civile 2024) — vedi `ANALYSIS_GIUFFRE_CODICI.md`
- [x] DeJure Massime (3 campioni inclusi il massivo da 57 pp.) — vedi `ANALYSIS_DEJURE_MASSIME.md`, profilo CHIUSO
- [x] DeJure Note a Sentenza (2 campioni: breve narrativa + accademica lunga) — vedi `ANALYSIS_DEJURE_NOTE.md`
- [ ] DeJure Dottrina pura (senza campo "Nota a:") — da caricare
- [ ] Manuale / trattato — per gestione gerarchia profonda H1-H4+
- [ ] Testo universitario — per gestione elementi didattici (box, schemi, domande)
- [ ] Secondo editore (es. Zanichelli) — per mappa tipografica comparativa

### 7.2 Decisioni architetturali aperte
- [ ] Strategia di distribuzione (App Store pubblico vs TestFlight privato vs distribuzione diretta)
- [ ] Gestione documenti protetti da DRM (il codice Giuffrè ha AES-256 sui permessi ma testo estraibile — situazione comune, va definita una policy esplicita)
- [ ] Struttura del modulo nativo Swift per UIAccessibilityReadingContent (da progettare prima dello sviluppo React Native)
- [ ] Modalità offline completa vs richiesta connettività per voci ElevenLabs

### 7.3 Decisioni architetturali risolte
- [x] Piattaforma primaria: iOS/iPadOS con React Native
- [x] Ambiente di sviluppo: Ubuntu WSL 90% / MacInCloud PAYG 10%
- [x] Motore estrazione PDF: PyMuPDF
- [x] Accessibilità UI: 100% totale, inderogabile, su ogni elemento (vedi sezione 0)
- [x] Sincronizzazione: iCloud fase 1, Google Drive fase 2
- [x] Differenziazione acustica: ElevenLabs + StableAudio come upgrade della versione base
- [x] **Quattro regimi acustici A/B/C/D Layout 4 con soglie 100/500/1500 caratteri (decisione utente maggio 2026)**: vedi sezione 4.5

### 7.4 Calibrazioni da fare su dati reali
- [x] Soglia caratteri nota Layout 4 — **fissate definitivamente a quattro regimi A/B/C/D con soglie 100/500/1500 (decisione utente maggio 2026)**, sulla base dell'analisi statistica di 10 campioni di voci EdD + 2 campioni di Dottrina DeJure. Vedi sezione 4.5.
- [ ] Verifica soglia x colonna sinistra/destra su altri editori
- [ ] Frequenza statistica di rimandi multipli per frase in dottrina reale
- [ ] Comportamento del parser su PDF con encoding Custom senza CMap completa

---

## 8. Riferimenti

- Analisi tecnica documento sorgente principale: `ANALYSIS_GIUFFRE.md`
- PDF dimostrativo layout: `anteprima_layout_accessibile.pdf`
- Documentazione standard PDF/UA-2: ISO 14289-2:2024
- Protocollo lettura iOS: `UIAccessibilityReadingContent` (Apple Developer Documentation, WWDC19 session 248)
- Bug VoiceOver page skipping: FB14496130 (AppleVis forum)
