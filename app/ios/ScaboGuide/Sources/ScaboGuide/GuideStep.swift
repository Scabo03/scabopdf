//
//  GuideStep.swift
//  ScaboGuide — la definizione di un PASSO della guida: che cosa dice entrando, che cosa chiede all'ospite, quando è fatto
//  (sullo stato vero dell'app), che cosa dice a metà strada, come reagisce agli errori, che cosa ricorda a chi non agisce.
//  I passi sono dati: i percorsi stanno in `GuideFlows`, il motore che li esegue in `GuideEngine`.
//

import Foundation

/// Un traguardo intermedio di un passo: quando la condizione diventa vera la guida dice le sue frasi (una volta sola), e da
/// lì il promemoria e il «Ripeti» usano le frasi del traguardo.
public struct GuideMilestone: Sendable {
    public let id: String
    /// La condizione, sulla fotografia d'ingresso del passo e su quella di adesso.
    public let reached: @Sendable (_ base: GuideObservation, _ now: GuideObservation) -> Bool
    /// Le frasi da dire quando il traguardo è raggiunto.
    public let clips: [String]
    /// Il promemoria da qui in avanti (`nil` = quello del passo).
    public let reminder: String?
    /// Se le frasi del traguardo diventano l'istruzione che «Ripeti» ridice.
    public let becomesInstruction: Bool

    public init(id: String, clips: [String], reminder: String? = nil, becomesInstruction: Bool = true,
                reached: @escaping @Sendable (_ base: GuideObservation, _ now: GuideObservation) -> Bool) {
        self.id = id
        self.clips = clips
        self.reminder = reminder
        self.becomesInstruction = becomesInstruction
        self.reached = reached
    }
}

/// Un errore riconoscibile: quando la condizione scatta (fra la fotografia di prima e quella di adesso) la guida spiega con
/// calma, al più `maxTimes` volte nel passo e non più spesso di `cooldown` secondi.
public struct GuideMistake: Sendable {
    public let id: String
    public let clip: String
    public let cooldown: TimeInterval
    public let maxTimes: Int
    /// Se maggiore di zero: l'errore si conferma solo se, passato questo tempo, la condizione vale ancora rispetto alla
    /// fotografia di prima (per esempio: la finestra del segnalibro si è chiusa, e dopo un secondo e mezzo il segnalibro non
    /// c'è: il salvataggio arriva un attimo dopo la chiusura, e senza assestamento sembrerebbe un annullamento).
    public let settle: TimeInterval
    public let happened: @Sendable (_ before: GuideObservation, _ now: GuideObservation) -> Bool

    public init(id: String, clip: String, cooldown: TimeInterval = 20, maxTimes: Int = 2, settle: TimeInterval = 0,
                happened: @escaping @Sendable (_ before: GuideObservation, _ now: GuideObservation) -> Bool) {
        self.id = id
        self.clip = clip
        self.cooldown = cooldown
        self.maxTimes = maxTimes
        self.settle = settle
        self.happened = happened
    }
}

/// Un passo della guida.
public struct GuideStep: Sendable {

    /// La fase del passo: decide quali guardie valgono (che cosa vuol dire «fuori posto»).
    public enum Phase: String, Sendable {
        /// Benvenuto: nessuna guardia.
        case welcome
        /// Nella Home: la persona deve restare nella Home.
        case home
        /// Durante l'importazione del documento della guida: nessuna guardia.
        case importing
        /// Dentro il documento della guida: il documento dev'essere aperto, senza finestre inattese sopra.
        case reader
        /// Le scelte finali: nessuna guardia.
        case closing
    }

    public let id: String
    public let phase: Phase
    /// In quali varianti il passo esiste (per esempio: solo con VoiceOver).
    public let applies: @Sendable (GuideVariant) -> Bool
    /// Le frasi da dire entrando, secondo la variante e lo stato d'ingresso (per esempio la dimensione del testo).
    public let intro: @Sendable (GuideVariant, GuideObservation) -> [String]
    /// Ciò che l'ospite deve fare dopo le frasi d'ingresso (importare, aprire), o `nil`.
    public let action: GuideHostAction?
    /// Quando il passo è fatto, sulla fotografia d'ingresso e su quella di adesso. `nil` = passo solo parlato.
    public let done: (@Sendable (_ base: GuideObservation, _ now: GuideObservation) -> Bool)?
    public let milestones: [GuideMilestone]
    public let mistakes: [GuideMistake]
    /// Il promemoria dopo un po' di silenzio senza il passo fatto, e l'aiuto più ampio dopo un silenzio più lungo.
    public let reminder: String?
    public let help: String?
    /// Le frasi da dire a passo fatto (quando il cancello di VoiceOver si apre).
    public let confirm: [String]
    /// Le finestre che il passo si aspetta (non fanno scattare la guardia «si è aperta un'altra finestra»).
    public let allowedModals: Set<String>
    /// Il passo si aspetta che il documento si chiuda (l'uscita): la guardia «documento chiuso» non vale.
    public let expectsReaderToClose: Bool

    public init(id: String, phase: Phase,
                applies: @escaping @Sendable (GuideVariant) -> Bool = { _ in true },
                intro: @escaping @Sendable (GuideVariant, GuideObservation) -> [String],
                action: GuideHostAction? = nil,
                done: (@Sendable (_ base: GuideObservation, _ now: GuideObservation) -> Bool)? = nil,
                milestones: [GuideMilestone] = [],
                mistakes: [GuideMistake] = [],
                reminder: String? = nil,
                help: String? = nil,
                confirm: [String] = [],
                allowedModals: Set<String> = [],
                expectsReaderToClose: Bool = false) {
        self.id = id
        self.phase = phase
        self.applies = applies
        self.intro = intro
        self.action = action
        self.done = done
        self.milestones = milestones
        self.mistakes = mistakes
        self.reminder = reminder
        self.help = help
        self.confirm = confirm
        self.allowedModals = allowedModals
        self.expectsReaderToClose = expectsReaderToClose
    }

    /// Ogni frase che il passo può dire (per le prove: ogni nome deve esistere nel copione).
    public func allClipIds(variants: [GuideVariant], sample: GuideObservation = GuideObservation()) -> Set<String> {
        var ids = Set<String>()
        for v in variants {
            ids.formUnion(intro(v, sample))
            var big = sample
            big.canIncreaseTextSize = false
            ids.formUnion(intro(v, big))
        }
        ids.formUnion(milestones.flatMap(\.clips))
        ids.formUnion(milestones.compactMap(\.reminder))
        ids.formUnion(mistakes.map(\.clip))
        if let reminder { ids.insert(reminder) }
        if let help { ids.insert(help) }
        ids.formUnion(confirm)
        return ids
    }
}
