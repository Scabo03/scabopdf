//
//  ReadingSettingsWording.swift
//  ScaboChain
//
//  Le PAROLE delle impostazioni di lettura. Prima quelle che l'iPad e il Mac hanno in comune (giro «app unica per Mac, tappa A»,
//  2026-11-08): la granularità di lettura con i suoi quattro livelli (LAYER2 § 7.6-7.7) e l'interruttore delle note annunciate a voce. Poi
//  quelle che ha solo l'iPhone o l'iPad, che fino al 22 dicembre 2026 stavano letterali in ScaboApp `SettingsViewController`.
//
//  Le spiegazioni sono state riscritte nel giro «verifiche e rifiniture» (22 dicembre 2026), su richiesta del maintainer: dicono che cosa fa
//  oggi ogni scelta e per chi è pensata, in frasi intere e senza gergo, brevi da ascoltare. I nomi delle voci sono quelli di prima: ciò che
//  «Comoda», «Generosa» e «Senza colore» dicevano dopo il trattino sta ora nella loro spiegazione.
//

import Foundation
import ScaboCore

public enum ReadingSettingsWording {

    // MARK: - Uguali su iPhone, iPad e Mac

    /// La sezione della granularità e la sua spiegazione.
    public static let granularityTitle = "Granularità di lettura predefinita"
    public static let granularityFooter = "È quanto testo sta in ogni elemento dei manuali e dei saggi, a frasi intere: poco per chi studia, "
        + "molto per chi ascolta di seguito. Gli atti di Normattiva seguono i loro articoli e commi; i libri oltre le 1500 pagine hanno sempre "
        + "elementi lunghi."
    /// Quando vale la scelta (dal Mac, giro «app unica per Mac, tappa A»; anche sull'iPad dal giro «prove rifatte e
    /// granularità», 2026-11-10, quando la scelta è entrata nell'elaborazione).
    public static let granularityWhenItApplies = "Vale per i libri che apri da adesso: uno letto con un'altra granularità si prepara di nuovo "
        + "alla prossima apertura."
    /// I quattro livelli, nell'ordine, con le loro parole.
    public static let granularityLevels: [(GranularityLevel, String)] = [
        (.fine, "Fine — 400 caratteri"),
        (.medium, "Media — 600 caratteri"),
        (.coarse, "Ampia — 900 caratteri"),
        (.veryCoarse, "Piena — 1200 caratteri"),
    ]
    /// L'interruttore delle note annunciate a voce, e che cosa fa. Le parole sono quelle di `ReadingSpeech` («Nota.», «Nota lunga.»…).
    public static let noteSpokenSwitch = "Annuncia le note a voce"
    public static let noteSpokenFooter = "Di norma un suono breve ti avverte che l'elemento è una nota. Con «\(noteSpokenSwitch)» VoiceOver dice "
        + "«Nota», o «Nota lunga», prima del testo, al posto del suono: per chi non sente i suoni e per chi legge col display braille."

    // MARK: - Solo su iPhone e iPad

    /// Una riga con la sua spiegazione: le stesse di `AppearanceWording`.
    public typealias Option = AppearanceWording.Option

    /// L'iPad riceve anche letture preparate dal Mac: quelle si aprono come sono (§ 12.12, decisione 3).
    public static let granularityFromTheMac = "Una lettura arrivata dal Mac resta com'è."

    public static let spacingTitle = "Spaziatura del testo"
    public static let spacingOptions: [(SpacingProfile, Option)] = [
        (.compact, Option(name: "Compatta", explanation: "Le righe sono più vicine: per chi vuole vedere più testo insieme.")),
        (.standard, Option(name: "Standard", explanation: "Uno spazio medio fra le righe: per chi non ha esigenze particolari.")),
        (.comfortable, Option(name: "Comoda", explanation: "Più spazio fra le righe, e un poco anche fra le lettere e fra le parole: per chi "
            + "fatica a leggere.")),
        (.generous, Option(name: "Generosa", explanation: "Molto spazio fra le righe, fra le lettere e fra le parole: per chi confonde le righe "
            + "o le parole vicine.")),
    ]
    public static let spacingFooter = "Vale nel testo dei libri, tranne che nella Consultazione Rapida. Ogni tema ha la sua spaziatura e la "
        + "rimette quando lo scegli; solo «Segui il sistema» non la cambia."

    public static let accentTitle = "Colore e segnali"
    public static let accentOptions: [(AccentMode, Option)] = [
        (.standard, Option(name: "Colori distinti (consigliato)", explanation: "I titoli, i pulsanti e i segni accanto al testo hanno colori "
            + "diversi: per chi si orienta volentieri anche coi colori.")),
        (.monochrome, Option(name: "Senza colore", explanation: "I titoli, i pulsanti, i segni accanto al testo e le decorazioni perdono la "
            + "tinta; restano le forme e il contrasto: per chi distingue male i colori o li trova faticosi.")),
    ]
    public static let accentFooter = AppearanceThemes.neverColourAlone + " C'è sempre anche una forma o una scritta. Se nel sistema è accesa la "
        + "Scala di grigi, l'app è già senza colore."

    /// La guida di lettura: la riga con l'interruttore si chiama come la sezione.
    public static let readingGuideSwitch = "Guida di lettura"
    public static let readingGuideFooter = "Mette in evidenza l'elemento che stai leggendo e attenua gli altri: per chi si distrae o perde il "
        + "segno. Con VoiceOver è l'elemento su cui si trova il cursore; senza VoiceOver è il punto in cui riprendi la lettura o a cui salti, "
        + "finché resta sullo schermo. Il tema «Calma» la accende, e cambiando tema resta accesa."

    public static let notesTitle = "Note (per chi non sente)"
    public static let noteBoxSwitch = "Riquadro visivo per le note"
    public static let noteBoxFooter = "Con «\(noteBoxSwitch)» ogni nota ha di lato una barra che la distingue dal testo: per chi vuole "
        + "riconoscerla con gli occhi."

    public static let systemFiltersTitle = "Filtri colore di sistema"
    public static let systemFiltersOpen = "Apri le impostazioni di iOS"
    public static let systemFiltersHint = "Apre le Impostazioni di iOS"
    /// Il cammino coi nomi che le voci hanno sullo schermo di iOS 27 (le tabelle del sistema dicono anche «dimensioni del testo»: è la stessa
    /// voce). In quale pagina si aprono le Impostazioni lo decide il sistema: quella dell'app, quella delle app (iOS 26.5) o l'elenco
    /// principale (iOS 27). La spiegazione vale in tutti i casi.
    public static let systemFiltersFooter = "I filtri per chi distingue male i colori sono del sistema e valgono anche in ScaboPDF. Si accendono "
        + "nelle Impostazioni di iOS: dall'elenco principale apri Accessibilità, poi «Schermo e dimensioni testo», poi «Filtri colore». Se il "
        + "pulsante apre un'altra pagina, torna prima all'elenco principale."

    public static let keyboardTitle = "Tastiera"
    public static let keyboardOpen = "Comandi da tastiera"
    public static let keyboardHint = "Apre l'elenco dei comandi da tastiera"
    public static let keyboardFooter = "Con una tastiera collegata puoi leggere, cercare e muoverti nei libri senza gesti. Qui trovi l'elenco dei "
        + "comandi."

    public static let searchFooter = "Qui scegli come funziona la ricerca nel libro e nella libreria: in che ordine vengono i risultati, quanti ne "
        + "ricevi, che cosa succede quando cerchi il numero di un articolo o di un paragrafo, e che cosa dice VoiceOver di ogni risultato."

    public static let pagesTitle = "Pagine del file originale"
    public static let pagesSwitch = "Mostra numero pagine file originale"
    public static let pagesFooter = "Se è acceso, la barra della lettura dice a che pagina sei del file originale, e «Cerca nel libro» dice la "
        + "pagina di ogni risultato: per chi deve ritrovare un punto nel file o indicarlo ad altri. È la pagina del file, non il numero stampato "
        + "sul libro. La scelta vale dalla prossima volta che apri un libro."
}
