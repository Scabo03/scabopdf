//
//  GuideModel.swift
//  ScaboGuide — i tipi che il motore della guida scambia con l'ospite (l'app per iPhone e iPad, o quella per Mac): ciò che
//  l'ospite osserva dello stato VERO dell'app, gli eventi che gli comunica, le azioni che il motore gli chiede, e i servizi che
//  l'ospite gli dà (la voce, il cancello di VoiceOver, l'orologio, la memoria).
//

import Foundation

// MARK: - Ciò che l'ospite osserva

/// Una fotografia dello stato vero dell'app, presa dall'ospite quando il motore la chiede. Nessun campo è presunto: dove
/// l'ospite non sa, lascia il valore neutro (`nil`, `false`, zero).
public struct GuideObservation: Equatable, Sendable {

    /// Dove si trova la persona.
    public enum Screen: Equatable, Sendable {
        /// La Home (la scheda Home in cima, senza nulla sopra); sul Mac, la finestra principale in primo piano.
        case home
        /// Un'altra scheda (Ricerca, Impostazioni) o una schermata dentro la Home (un workspace, i Tag).
        case otherTab
        /// La schermata d'elaborazione di un documento.
        case processing
        /// Un lettore in primo piano, senza nulla sopra; sul Mac, una finestra di lettura in primo piano.
        case reader
        /// Una finestra sopra a tutto: il tipo dice quale («bookmarkEditor», «underline», «elementMenu», «bookmarksWindow»,
        /// «search», «documentPicker», «duplicateImport», «guide…» per le finestre della guida stessa, «other»).
        case modal(String)
        /// Lo stato non si riconosce (il motore non reagisce).
        case unknown
    }

    /// Il contenitore attivo del lettore (§ 2.3).
    public enum Container: String, Equatable, Sendable {
        case text, interface, other
    }

    public var screen: Screen = .unknown
    /// Il documento della guida è quello aperto nel lettore in primo piano (sotto un'eventuale finestra).
    public var tourDocumentOpen = false
    /// Il contenitore attivo del lettore, se un lettore è in primo piano.
    public var readerContainer: Container? = nil
    /// L'indice dell'elemento del testo col fuoco (o il primo visibile, senza VoiceOver).
    public var readerFocusIndex: Int? = nil
    /// L'elemento col fuoco è una nota.
    public var readerFocusIsNote = false
    /// L'elemento col fuoco è un titolo.
    public var readerFocusIsHeading = false
    /// Quante volte, da quando la guida è partita, la persona ha fatto scorrere il testo col dito (senza VoiceOver).
    public var readerScrolls = 0
    /// Quante volte il fuoco si è spostato nel testo da quando la guida è partita.
    public var readerFocusMoves = 0
    /// Quanti salti dalla nota al testo del richiamo («Vai al testo del richiamo», ⌘J) da quando la guida è partita.
    public var noteToCallJumps = 0
    /// L'elemento col fuoco, nel testo, è quello su cui è arrivato l'ultimo salto dalla nota al richiamo (la frase che richiama la nota).
    public var readerFocusIsCall = false
    /// Quanti cambi di dimensione del testo sono ARRIVATI IN FONDO (reimpaginazione finita) da quando la guida è partita.
    public var textSizeChangesApplied = 0
    /// Se il testo si può ancora ingrandire (il tasto «Testo più grande» è attivo).
    public var canIncreaseTextSize = true
    /// I segnalibri e le sottolineature del documento della guida.
    public var bookmarkCount = 0
    public var underlineCount = 0
    /// L'identificatore dell'ultimo elemento su cui VoiceOver si è posato fuori dal testo (per esempio «home.importa»).
    public var voiceOverFocusId: String? = nil
    /// La scelta dei file è stata aperta almeno una volta durante il passo in corso (iOS).
    public var documentPickerOpenedCount = 0
    /// L'importazione del documento della guida può partire adesso: lo dice l'ospite, che sa che cosa la bloccherebbe (sul Mac
    /// un foglio sulla Home o un'importazione in corso, non le altre finestre, che convivono). `nil`: l'ospite non lo dice, e
    /// vale la regola della schermata (una finestra sopra la Home, un'elaborazione, un altro libro aperto la bloccano).
    public var canStartImport: Bool? = nil

    public init() {}

    /// Vero se la schermata è una finestra di quel tipo.
    public func isModal(_ kind: String) -> Bool {
        if case .modal(let k) = screen { return k == kind }
        return false
    }

    /// Vero se la schermata è una finestra della guida stessa (proposta, conferma dell'uscita, scelte finali).
    public var isGuideModal: Bool {
        if case .modal(let k) = screen { return k.hasPrefix("guide") }
        return false
    }
}

// MARK: - Eventi, azioni, servizi

/// Ciò che l'ospite comunica al motore.
public enum GuideEvent: Equatable, Sendable {
    /// Qualcosa nello stato dell'app può essere cambiato: il motore rilegge l'osservazione.
    case stateChanged
    /// VoiceOver sta per parlare o parla per un'azione della persona (fuoco spostato, schermata cambiata, rotazione, testo
    /// reimpaginato): la voce della guida si ferma subito e aspetta. Lo manda il cancello di VoiceOver dell'ospite.
    case voiceOverActivity
    /// VoiceOver si è acceso o spento.
    case voiceOverChanged(Bool)
    /// Un'interruzione dell'audio (chiamata, avviso, app in secondo piano) comincia o finisce.
    case interruption(began: Bool)
    /// La persona chiede di ripetere l'ultima istruzione (pulsante «Ripeti», voce di menu).
    case repeatRequested
    /// Il tocco magico (due tocchi con due dita): ferma la voce se parla, altrimenti ripete.
    case magicTap
    /// Sul Mac con VoiceOver: la persona chiede di ascoltare (pulsante «Ascolta» della finestra della guida).
    case listenRequested
}

/// Ciò che il motore chiede all'ospite di fare.
public enum GuideHostAction: Equatable, Sendable {
    /// Importare il documento della guida con la catena vera e aprirlo nel lettore.
    case importTourDocument
    /// Riaprire il documento della guida (già importato) nel lettore.
    case openTourDocument
    /// Mostrare le scelte finali (tenere il documento, tenere la dimensione del testo). L'ospite risponde con
    /// `GuideEngine.finalChoicesMade`.
    case showFinalChoices
}

/// Le scelte finali della persona.
public struct GuideFinalChoices: Equatable, Sendable, Codable {
    public var keepDocument: Bool
    public var keepTextSize: Bool
    public init(keepDocument: Bool, keepTextSize: Bool) {
        self.keepDocument = keepDocument
        self.keepTextSize = keepTextSize
    }
    /// Nessuna scelta: tutto torna com'era.
    public static let restoreAll = GuideFinalChoices(keepDocument: false, keepTextSize: false)
}

/// L'ospite: l'app che ospita la guida. Tutto il dialogo fra motore e ospite avviene sul filo principale.
@MainActor
public protocol GuideHost: AnyObject {
    /// La piattaforma.
    var platform: GuidePlatform { get }
    /// Se VoiceOver è acceso adesso.
    var isVoiceOverRunning: Bool { get }
    /// Lo stato vero dell'app adesso.
    func observe() -> GuideObservation
    /// Esegue un'azione; quando ha finito (anche con un fallimento) chiama `engine.hostActionFinished`.
    func perform(_ action: GuideHostAction)
    /// Mostra (e rende leggibile a VoiceOver e al braille) la frase che la guida dice adesso, o quella da ascoltare (Mac).
    func showCaption(_ text: String, clipId: String)
    /// Sul Mac con VoiceOver: un avviso breve detto da VoiceOver stesso, in coda a ciò che sta dicendo (a fatto compiuto).
    func announceForTurn(_ text: String)
    /// Applica le scelte finali sulla fotografia d'inizio: toglie il documento della guida se non si tiene, rimette la
    /// dimensione del testo se non si tiene, e ogni altra cosa che la guida ha cambiato. Il riquadro resta finché la guida
    /// non ha detto l'ultima frase.
    func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot)
    /// La guida ha detto l'ultima frase: si toglie il riquadro.
    func tourDidEnd()
    /// Salva il punto della guida (per ritrovarlo dopo una chiusura dell'app); `nil` = guida finita.
    func saveProgress(_ progress: GuideProgress?)
    /// Sul Mac con VoiceOver (a turni): la persona ha ascoltato tutto ciò che c'era da dire e ora la guida aspetta la sua prova.
    /// L'ospite del Mac riporta in primo piano la finestra dove la prova si fa; altrove non serve (c'è un'implementazione vuota).
    func turnEnded()
}

public extension GuideHost {
    func turnEnded() {}
}

/// La voce: riproduce il file di una frase.
@MainActor
public protocol GuideSpeaker: AnyObject {
    /// Riproduce la frase; `finished(true)` se è arrivata in fondo, `finished(false)` se è stata fermata o non si è potuta
    /// riprodurre. Una frase sola per volta.
    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void)
    /// Ferma la frase in corso (con una dissolvenza di poche decine di millisecondi); chiama il suo `finished(false)`, di
    /// preferenza subito, prima di tornare. Il motore regge anche una fine data più tardi (la frase fermata per «ripeti» o per
    /// un cambio non torna in coda comunque).
    func stop()
    var isPlaying: Bool { get }
}

/// Il cancello di VoiceOver: dice quando la guida può parlare senza sovrapporsi a VoiceOver.
@MainActor
public protocol GuideVoiceOverGate: AnyObject {
    /// Chiama `ready` quando la guida può parlare senza sovrapporsi a VoiceOver (subito, se VoiceOver è spento). Quanto VoiceOver
    /// può ancora dire prima lo decide il cancello (decisione 47). Una sola attesa per volta: una nuova richiesta sostituisce quella di
    /// prima.
    func whenQuiet(_ ready: @escaping () -> Void)
    /// Annulla l'attesa in corso.
    func cancel()
}

/// L'orologio (sostituibile nelle prove).
@MainActor
public protocol GuideClock: AnyObject {
    var now: TimeInterval { get }
    @discardableResult
    func schedule(after seconds: TimeInterval, _ block: @escaping () -> Void) -> GuideTimer
}

public protocol GuideTimer: AnyObject {
    func cancel()
}

/// L'orologio vero, sul filo principale.
@MainActor
public final class GuideMainClock: GuideClock {
    public init() {}
    public var now: TimeInterval { ProcessInfo.processInfo.systemUptime }
    @discardableResult
    public func schedule(after seconds: TimeInterval, _ block: @escaping () -> Void) -> GuideTimer {
        let t = MainTimer()
        // Il blocco tiene vivo il segnale fino allo scatto; `cancel` lo spegne senza toglierlo dalla coda.
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { if !t.cancelled { block() } }
        return t
    }
    private final class MainTimer: GuideTimer {
        var cancelled = false
        func cancel() { cancelled = true }
    }
}

// MARK: - Fotografia e punto della guida

/// Ciò che la guida trova all'inizio e rimette alla fine (salvo le scelte della persona). Le chiavi le decide l'ospite.
public struct GuideSnapshot: Equatable, Codable, Sendable {
    public var values: [String: String]
    public init(values: [String: String] = [:]) { self.values = values }
    public subscript(_ key: String) -> String? {
        get { values[key] }
        set { values[key] = newValue }
    }
}

/// Il punto della guida, salvato a ogni passo: se l'app si chiude a metà, alla riapertura si propone di riprendere da lì.
public struct GuideProgress: Equatable, Codable, Sendable {
    public static let currentVersion = 1
    public var version: Int
    public var stepId: String
    public var snapshot: GuideSnapshot
    public var startedAt: Date
    public init(stepId: String, snapshot: GuideSnapshot, startedAt: Date) {
        self.version = Self.currentVersion
        self.stepId = stepId
        self.snapshot = snapshot
        self.startedAt = startedAt
    }
}
