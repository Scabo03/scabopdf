//
//  GuideFloor.swift
//  ScaboGuide — CHE COSA dice la guida quando viene il turno di una frase, e A CHI TOCCA LA PAROLA fra lei e VoiceOver (decisione 47;
//  decisione del maintainer del 15 dicembre 2026). Nata nell'app di iPhone e iPad; dal giro «la guida, chiusura e test esterno» (19 dicembre
//  2026) sta nel pacchetto, comune col Mac: il motore (`GuideEngine`) dà la frase di un traguardo una volta e non ci torna su, e ridice
//  un'istruzione anche a chi ha già fatto ciò che chiede; la regola lo corregge su tutte le piattaforme. Ogni ospite la collega a modo suo:
//  su iPhone e iPad con il cancello di VoiceOver (`GuideConversation` nell'app), sul Mac con i turni di «Ascolta» (`ConversazioneMac`).
//
//  ── La parola (iPhone e iPad) ──────────────────────────────────────────────────────────────────────────────────────────
//
//  Le frasi della guida hanno la precedenza sulla coda di VoiceOver; un gesto nuovo della persona ridà la precedenza a VoiceOver. Da qui il
//  cancello sa quanto lasciar dire a VoiceOver prima di ogni frase (`courtesy`):
//
//  - la guida RISPONDE a un fatto appena successo: conferme, errori spiegati, finestre che si aprono, traguardi. Precedenza: basta la
//    parte essenziale dell'elemento. Una risposta interrotta non torna (salvo quella di un traguardo, che diventa l'istruzione); se il
//    fatto succede di nuovo, la precedenza è di nuovo sua;
//  - la guida risponde, ma il passo chiedeva di ASCOLTARE: avanzare nel testo, la nota col suono all'inizio dell'elemento. La
//    persona sente tutto il testo; poi la precedenza vale sulla coda delle azioni e dei suggerimenti;
//  - la persona CHIEDE la frase (avvio, «Ripeti», il tocco magico, «Continua la guida», la chiusura): precedenza. Se prima che la guida
//    parli sposta il cursore, la parola torna a lei: chi ha chiuso la guida e apre un suo libro non se lo sente tagliare;
//  - altrimenti la parola è della persona: un'istruzione interrotta da un suo gesto, che torna una volta; un promemoria, detto perché
//    non è successo nulla; il testo del riquadro letto con VoiceOver; VoiceOver appena acceso, che dice prima di essere attivo e poi
//    dove si è. La guida aspetta che VoiceOver abbia finito tutto. Serve anche a chi cerca un'azione col rotore: VoiceOver ne dice il
//    nome senza spostare il cursore, e l'app non lo può sapere;
//  - e lo è quando la guida ha zittito VoiceOver A VUOTO: la persona si è mossa prima che la frase cominciasse. Sta esplorando: per quella
//    frase la guida non la zittisce a ogni passo, e parla quando si ferma.
//
//  Sul Mac la parola si dà a turni: con VoiceOver la guida parla solo dopo «Ascolta», nella sua finestra; senza, da sé. La cortesia non serve.
//  «Ascolta» chiede tutto il turno, non solo la sua prima frase (deciso il 20 dicembre 2026).
//
//  ── Le frasi che non valgono più (tutte le piattaforme) ────────────────────────────────────────────────────────────────
//
//  Una frase può aspettare a lungo il suo turno, e intanto le cose cambiano (sul Mac con VoiceOver aspetta «Ascolta», premuto in un'altra
//  finestra: vale lo stato del documento dietro, dove la lettura è ferma). Quando il turno viene, si confronta con lo stato vero dell'app.
//  Le conferme dei contenitori: chi fa lo scrub e ci ripensa subito non sente «ora sei nella barra dei comandi» nel testo, ma «sei di nuovo
//  nel testo». E i passi con un traguardo a metà strada (la nota raggiunta, la finestra del segnalibro o la scelta dei file aperta):
//
//  - a traguardo raggiunto, le frasi che lo chiedono lasciano il posto alla sua: chi è nella finestra del segnalibro non deve sentirsi
//    dire «torna al testo con lo scrub», che lì vuol dire Annulla. L'istruzione delle note spiega anche il suono che le annuncia:
//    interrotta, torna anche sulla nota;
//  - a traguardo passato (la persona ha superato la nota, la finestra si è chiusa) la sua frase non si dice: «Questa è una nota» su un
//    paragrafo è falso. Se la persona la chiede, o se la frase torna, si dice l'istruzione del passo, salvo che un errore spiegato la aspetti
//    già; se torna sulla nota, la frase. Nella barra dei comandi, con la lettura ferma sulla nota, la si ridice solo a chi preme «Ripeti»;
//    sul Mac, con la lettura ferma lì da un'altra finestra, a chi ha premuto «Ascolta», in qualunque punto del turno;
//  - l'istruzione del segnalibro comincia con «torna al testo»: chi c'è già, e l'ha sentita cominciare, sente il promemoria, che parte da lì.
//
//  E le frasi che dicono dove si è (giro del 19 dicembre 2026; solo iPhone e iPad con VoiceOver, dove c'è il loro audio): la dimensione del
//  testo e l'uscita chiedono di passare ai comandi con lo scrub, e chi c'è già sente la loro forma `.fra_i_comandi`, che non lo chiede; la
//  conferma di «Importa un documento» e quella del salto al richiamo chiamano «questo» l'elemento dov'è arrivato il cursore, e chi l'ha già
//  lasciato sente la loro forma `.altrove`. Sono le stesse frasi: rispondono allo stesso fatto, con la stessa precedenza.
//
//  Un gesto sbagliato fatto mentre la guida spiega interrompe la spiegazione. Il motore rimette in coda l'istruzione, e dietro l'errore
//  spiegato: qui l'errore passa davanti, perché risponde a ciò che è appena successo e dice già che cosa fare; l'istruzione torna se
//  interrompono anche lui. Ma se l'istruzione non era ancora cominciata non era un errore, e non si dice: chi va avanti di un elemento prima
//  che gli si chieda lo scrub, e il cursore che si posa da sé sul documento riaperto. La spiegazione detta così conta come le altre: la sua
//  voce, rimasta nella coda del motore, si ridice solo per un errore fatto passato il riposo, e al più due volte nel passo.
//

import Foundation

/// Quanto si lascia dire a VoiceOver prima di una frase della guida (il cancello di iPhone e iPad).
public enum GuideCourtesy: Equatable {
    /// Il nome dell'elemento, o l'inizio del blocco.
    case essential
    /// Tutto il testo dell'elemento, senza le azioni e i suggerimenti.
    case text
    /// Tutto ciò che sta dicendo.
    case everything
}

public struct GuideFloor {

    /// Le frasi dove la persona deve prima sentire il testo dell'elemento.
    public static let afterListening: Set<String> = ["lettore.scorri.conferma", "lettore.nota.trovata"]
    /// Le istruzioni che spiegano anche altro: servono pure a traguardo raggiunto, finché non si sono sentite per intero.
    public static let explanations: Set<String> = ["lettore.nota.istruzione"]
    /// Le frasi dei traguardi che stanno nel testo, non in una finestra loro.
    public static let inTheText: Set<String> = ["lettore.nota.trovata"]
    /// Le conferme di uno scrub: dicono in quale contenitore si è.
    public static let confirmsAScrub: Set<String> = ["lettore.zeta.conferma", "lettore.ritorno.conferma"]
    /// Le istruzioni che cominciano con «torna al testo».
    public static let fromTheCommands: Set<String> = ["lettore.segnalibro.istruzione"]
    /// Rispondono a un fatto, ma senza precedenza loro. VoiceOver appena acceso dice lui di esserlo, e dove si è. Le ultime parole della
    /// guida ce l'hanno come frasi chieste, finché la persona non si muove; il saluto, dopo, non si dice proprio, e l'uscita solo finché la
    /// persona non è andata altrove (`movesToBeElsewhere` spostamenti).
    public static let withoutPrecedence: Set<String> = [GuideFlows.Clips.voiceOverOn, GuideFlows.Clips.exit, GuideFlows.Clips.importFailed]
    public static let movesToBeElsewhere = 4

    /// Un passo con un traguardo a metà strada, e le frasi che valgono solo prima, o solo finché il traguardo vale.
    private struct Passage {
        let step: String
        /// Il traguardo vale. La nota vale anche dalla barra dei comandi, o sotto un'altra finestra, se la lettura è ferma lì: ma la persona non
        /// c'è sopra (`isThere`).
        let isReached: (GuideObservation) -> Bool
        /// La frase del traguardo, e il promemoria da lì in avanti, se è suo.
        let sentence: String
        let laterReminder: String?
        let instruction: String
        /// Il promemoria del passo e l'aiuto; gli errori spiegati.
        let reminders: [String]
        let mistakes: Set<String>

        init?(_ step: GuideStep, platform: GuidePlatform) {
            guard let milestone = step.milestones.first(where: \.becomesInstruction), let sentence = milestone.clips.first,
                  let instruction = step.intro(GuideVariant(platform: platform, voiceOver: true), GuideObservation()).last else { return nil }
            self.step = step.id
            isReached = { milestone.reached($0, $0) }
            self.sentence = sentence
            laterReminder = milestone.reminder
            self.instruction = instruction
            reminders = [step.reminder, step.help].compactMap { $0 }
            mistakes = Set(step.mistakes.map(\.clip))
        }

        func isThere(_ state: GuideObservation) -> Bool {
            isReached(state) && (!inTheText.contains(sentence) || (state.screen == .reader && state.readerContainer != .interface))
        }

        /// La frase vale solo prima del traguardo.
        func isBefore(_ clip: String) -> Bool { clip == instruction || reminders.contains(clip) || mistakes.contains(clip) }
        func contains(_ clip: String) -> Bool { isBefore(clip) || clip == sentence || clip == laterReminder }
    }

    /// Un passo che spiega un errore: le frasi dell'istruzione (l'ultima dice che cosa fare), e quelle degli errori. L'errore è muoversi nel testo,
    /// oppure, dove il traguardo è una finestra, chiuderla.
    private struct Explained {
        let instructions: [String]
        let mistakes: Set<String>
        let isAboutMoving: Bool
    }

    private let platform: GuidePlatform
    private let passages: [Passage]
    private let explained: [Explained]
    /// Le frasi dei traguardi: rispondono a un fatto, e poi diventano la nuova istruzione.
    private let milestones: Set<String>
    /// Le frasi che rispondono a un fatto e basta: conferme, errori spiegati, imprevisti. Interrotte, non tornano.
    private let answers: Set<String>
    /// I promemoria e gli aiuti: si dicono perché non è successo nulla.
    private let reminders: Set<String>

    /// La persona ha chiesto la prossima frase (o la guida intera), che non ha ancora avuto il suo turno; e se l'aveva chiesta quella di adesso.
    private var wasAsked = true
    private var isAnswering = false
    /// L'ha chiesta, e la frase che aspettava non valeva più: finora non ha sentito niente. E se intanto si è mossa: la risposta arriva lo
    /// stesso, ma la parola è sua (giro del 19 dicembre 2026: la guida tagliava VoiceOver a chi, senza risposta, era già andato avanti).
    public private(set) var owesAnAnswer = false
    public private(set) var hasMovedSinceItOwes = false
    /// L'ha chiesta, e da allora non si è mossa.
    public private(set) var isRequested = true
    /// La richiesta è venuta da una finestra che si chiude: il cursore si sposta una volta da sé, e non è un gesto della persona.
    private var isWindowClosing = true
    /// Quante volte la persona si è spostata dall'ultima richiesta.
    private var moves = 0
    /// La frase per cui la guida ha zittito VoiceOver a vuoto: la persona si è mossa prima che cominciasse. E, se quello spostamento era
    /// anche l'errore che l'istruzione voleva evitare, la sua spiegazione, che si dirà al posto dell'istruzione: la persona sta esplorando, e
    /// non si zittisce una seconda volta (giro del 19 dicembre 2026). Un fatto nuovo (la finestra riaperta, uno scrub) ha la sua frase, che non
    /// sta qui.
    private var inVain: Set<String> = []
    /// Le istruzioni che VoiceOver ha fermato a metà e che tornano, finché non ricominciano; e quelle già tornate dall'ultima richiesta.
    private var stopped: Set<String> = []
    private var returned: Set<String> = []
    /// Le spiegazioni degli errori fatti davvero: il gesto è venuto dopo l'ultimo inizio dell'istruzione, e la persona non ne ha ancora sentito niente.
    private var errors: Set<String> = []
    /// Le spiegazioni dette al posto dell'istruzione che l'errore aveva interrotto, e quell'istruzione.
    private var swapped: [String: String] = [:]
    /// La frase di adesso è un'istruzione, detta al turno della voce di una spiegazione già detta: quella voce, e l'istruzione.
    private var atTheTurnOfAnExplanation: (voice: String, instruction: String)?
    /// Le spiegazioni già dette, che un errore fatto passato il riposo non ha ancora reso di nuovo dovute. Lo scambio decade quando si dice
    /// l'istruzione, ma la loro voce resta nella coda del motore: non si ridice (22 dicembre 2026: detta al posto dei contenitori, passava davanti
    /// a ogni errore, e in un passo se ne sentivano fino a quattro).
    private var alreadySaid: Set<String> = []
    /// Quante volte ogni spiegazione si è detta; quella che riparte da capo dopo una pausa conta una volta sola.
    public private(set) var timesSaid: [String: Int] = [:]
    /// La frase che VoiceOver ha appena fermato: quando la voce dice che si è fermata non è stata una pausa, anche se lo stesso spostamento
    /// ha già rimesso il suo errore fra quelli fatti (con la notifica del cursore che arriva per prima); così al suo posto torna l'istruzione,
    /// e non di nuovo la spiegazione (seconda e terza revisione del giro del 19 dicembre 2026, m3-bis).
    private var stoppedByVoiceOver: String?
    /// Le frasi cominciate almeno una volta, e quelle sentite per intero.
    private var begun: Set<String> = []
    private var heard: Set<String> = []
    /// Le frasi dei traguardi il cui turno è già venuto: il motore da sé non le dà più.
    private var passed: Set<String> = []
    /// Le frasi dei traguardi che adesso valgono come istruzione del passo: se il traguardo non vale, si dice l'istruzione al loro posto.
    private var instructions: Set<String> = []
    /// La persona è al traguardo del passo; e ci è tornata, ma la guida non ha ancora potuto dirglielo.
    private var isAtMilestone = false
    public private(set) var isReturning = false
    /// Con VoiceOver spento i contenitori non ci sono, e nessuna frase parla di scrub.
    public var isWithVoiceOver = true
    /// Sul Mac con VoiceOver la guida parla a turni, e un turno lo apre solo «Ascolta»: la persona ha chiesto tutte le sue frasi, non solo la
    /// prima (deciso il 20 dicembre 2026: «Questa è una nota», dietro «Riprendiamo», si saltava).
    private var isByTurns: Bool { platform == .mac && isWithVoiceOver }

    public init(platform: GuidePlatform) {
        self.platform = platform
        let steps = GuideFlows.steps(for: platform)
        passages = steps.compactMap { Passage($0, platform: platform) }
        explained = steps.filter { !$0.mistakes.isEmpty }.map {
            Explained(instructions: $0.intro(GuideVariant(platform: platform, voiceOver: true), GuideObservation()),
                      mistakes: Set($0.mistakes.map(\.clip)), isAboutMoving: $0.milestones.isEmpty)
        }
        milestones = Set(steps.flatMap(\.milestones).flatMap(\.clips))
        answers = Set(steps.flatMap(\.confirm)).union(steps.flatMap(\.mistakes).map(\.clip)).union(GuideFlows.Clips.all)
        reminders = Set(steps.flatMap { [$0.reminder, $0.help] + $0.milestones.map(\.reminder) }.compactMap { $0 })
    }

    // MARK: - Che cosa succede

    /// La persona chiede alla guida di parlare. `closingWindow`: da una finestra che si chiude. `hasPrecedence` falso: la risposta a una
    /// richiesta rimasta senza risposta, quando intanto il cursore ha cambiato elemento per un gesto della persona.
    public mutating func personAsked(closingWindow: Bool = false, hasPrecedence: Bool = true) {
        wasAsked = true
        owesAnAnswer = false
        hasMovedSinceItOwes = false
        isRequested = hasPrecedence
        isWindowClosing = closingWindow
        moves = 0
        inVain = []
        returned = []
    }

    /// La prossima frase sarà l'istruzione del passo: la persona l'ha chiesta, o la guida riprende il filo. La frase di un traguardo ancora in
    /// coda (`queue`) non si può più saltare in silenzio.
    public mutating func instructionIsDue(queue: [String]) { instructions.formUnion(milestones.intersection(queue)) }

    /// VoiceOver ha ripreso a parlare, e ha fermato la frase `clip` (`nil`: la guida non parlava). `cursorMoved`: il cursore si è spostato, e
    /// `inTheText`: la persona è nel testo del lettore. `silencedFor`: la frase per cui la guida aveva appena zittito VoiceOver, e che non è
    /// cominciata.
    public mutating func voiceOverSpoke(stopping clip: String?, cursorMoved: Bool, inTheText: Bool = false, silencedFor waiting: String? = nil) {
        // La frase di un traguardo ancora in corso quando la persona ci torna (la finestra chiusa e riaperta mentre la guida la diceva): il
        // cursore che arriva nella finestra non è un gesto, e la frase resta la risposta alla finestra riaperta (giro del 19 dicembre 2026).
        let isArrivingBack = isReturning && passages.contains { $0.sentence == clip && !Self.inTheText.contains($0.sentence) }
        if let clip, !answers.contains(clip), !isArrivingBack { stopped.insert(clip) }
        // Un'istruzione detta al posto della frase del traguardo torna anche lei, una volta.
        if let clip, !returned.contains(clip), let p = passages.first(where: { $0.instruction == clip }) { instructions.insert(p.sentence) }
        // La spiegazione fermata da VoiceOver non torna; ma lo spostamento che l'ha fermata può essere un errore nuovo (prima revisione del
        // giro del 19 dicembre 2026: un secondo scorrimento fatto durante la spiegazione detta da sé si perdeva).
        if let clip {
            errors.remove(clip)
            stoppedByVoiceOver = clip
        }
        // Muoversi nel testo è un errore solo dopo che la guida ha detto che cosa fare, e non se il cursore ci torna da sé. Se la guida aveva
        // zittito VoiceOver per una frase qualunque dell'istruzione (anche i contenitori, che l'errore ora scavalca: seconda revisione, m1-bis),
        // la sua spiegazione resta zittita a vuoto come lei.
        var madeNow: Set<String> = []
        if cursorMoved && inTheText && !isWindowClosing {
            for e in explained where e.isAboutMoving && e.instructions.last.map(begun.contains) == true {
                errors.formUnion(e.mistakes)
                if let waiting, e.instructions.contains(Self.samePlaceless(waiting)) { madeNow.formUnion(e.mistakes) }
            }
        }
        if clip == nil, cursorMoved, let waiting { inVain = madeNow.union([Self.samePlaceless(waiting)]) }
        if clip != nil || (cursorMoved && !isWindowClosing) { isRequested = false }
        if cursorMoved && !isWindowClosing && owesAnAnswer { hasMovedSinceItOwes = true }
        if cursorMoved {
            moves += 1
            isWindowClosing = false
        }
    }

    /// È venuto il turno di `clip`, e si dice `said` (`nil`: niente).
    public mutating func tookItsTurn(_ clip: String, saying said: String? = nil) {
        if milestones.contains(clip) {
            passed.insert(clip)
            instructions.insert(clip)
        }
        atTheTurnOfAnExplanation = said == nil ? nil : swapped[clip].map { (clip, $0) }
        swapped[clip] = nil
        if let said {
            let isAnError = explained.contains { $0.mistakes.contains(said) }
            // Quando si dice una frase dell'istruzione, decade lo scambio fra un errore e un'altra frase della stessa istruzione.
            let parts = explained.first(where: { $0.instructions.contains(clip) })?.instructions ?? [clip]
            swapped = swapped.filter { !parts.contains($0.value) }
            if isAnError {
                timesSaid[said, default: 0] += 1
                alreadySaid.insert(said)
            }
            if isAnError && said != clip {
                swapped[said] = clip
                heard.remove(said)      // conta se arriva in fondo adesso
            }
            // L'istruzione, detta adesso, dice già come si fa: la sua ultima parte, non quella prima («Ora la cosa più importante…», che non dice
            // il gesto; giro del 19 dicembre 2026).
            if let e = explained.first(where: { $0.instructions.last == said }) { errors.subtract(e.mistakes) }
        }
        isAnswering = wasAsked
        let owedBefore = owesAnAnswer
        owesAnAnswer = said == nil && (wasAsked || owesAnAnswer)
        if !owesAnAnswer || !owedBefore { hasMovedSinceItOwes = false }
        wasAsked = isByTurns        // a turni la richiesta vale per tutto il turno
        isRequested = false
        inVain = []
    }

    /// La guida ha cominciato la frase `clip`. Se è un'istruzione, quella del suo traguardo torna a essere una risposta: se non vale, non c'è altro
    /// da dire.
    public mutating func guideSpoke(_ clip: String) {
        begun.insert(clip)
        stoppedByVoiceOver = nil
        if stopped.remove(clip) != nil && !isAnswering { returned.insert(clip) }
        if let p = passages.first(where: { $0.instruction == clip }) { instructions.remove(p.sentence) }
        if passages.contains(where: { $0.sentence == clip }) { isReturning = false }     // da qui in poi è un'istruzione come le altre
    }

    /// La persona ha sentito la frase per intero. Se una finestra si era chiusa, il cursore che doveva tornare da sé è tornato, o non torna
    /// più (la notifica col suo elemento si è persa): da qui uno spostamento è un gesto della persona (giro del 19 dicembre 2026: dopo
    /// «Continua la guida», con un cursore che non arrivava, il primo scorrimento sbagliato non si spiegava).
    public mutating func wasHeard(_ clip: String) {
        heard.insert(clip)
        errors.remove(clip)
        isWindowClosing = false
    }

    /// La frase si è fermata a metà. Se non è stato VoiceOver (una pausa, l'uscita dall'app) si ridice lei, non l'istruzione di cui ha preso il posto.
    public mutating func wasStopped(_ clip: String) {
        if errors.contains(clip) && stoppedByVoiceOver != clip {
            swapped[clip] = nil
            alreadySaid.remove(clip)
            timesSaid[clip, default: 1] -= 1
        }
        // L'istruzione detta al turno di una spiegazione: nella coda del motore torna quella voce, che è già detta, e senza lo scambio non
        // direbbe più niente. Chi usciva dall'app in quel momento al ritorno sentiva «Riprendiamo la guida», e poi silenzio fino al promemoria
        // (seme 1391 del 22 dicembre 2026, curato il 28).
        if let now = atTheTurnOfAnExplanation, stoppedByVoiceOver != clip { swapped[now.voice] = now.instruction }
        atTheTurnOfAnExplanation = nil
        stoppedByVoiceOver = nil
    }

    /// Un errore fatto quando il riposo da quello di prima è passato (lo misura il motore): la sua spiegazione si può ridire, se nel passo non si
    /// è già detta tutte le volte. Contano quelle dette (`timesSaid`), qui e nel motore. La voce in coda da qui è la sua: lo scambio di quella di
    /// prima non vale più (28 dicembre 2026: al suo turno si ridiceva l'istruzione, e la seconda spiegazione andava persa).
    public mutating func mistakeHappened(_ mistake: GuideMistake) {
        guard timesSaid[mistake.clip, default: 0] < mistake.maxTimes else { return }
        alreadySaid.remove(mistake.clip)
        swapped[mistake.clip] = nil
        if atTheTurnOfAnExplanation?.voice == mistake.clip { atTheTurnOfAnExplanation = nil }
    }

    /// La persona è passata in un altro contenitore: un fatto nuovo, e la frase che lo conferma ha di nuovo la sua precedenza.
    public mutating func containerChanged() {
        if !inVain.isDisjoint(with: Self.confirmsAScrub) { inVain = [] }
    }

    /// Lo stato dell'app è cambiato, al passo `step`. Arrivare al traguardo, anche di nuovo, è un fatto nuovo: la sua frase è una risposta, con la
    /// sua precedenza. Torna vero se la persona ci è tornata, e la frase ha già avuto il suo turno senza arrivare in fondo: il motore da sé non
    /// la darà più. Se la guida ha altro da dire (`isIdle` falso), lo tiene a mente.
    public mutating func isBackAtMilestone(of step: String?, isIdle: Bool, now: () -> GuideObservation) -> Bool {
        guard let p = passages.first(where: { $0.step == step }) else { return false }
        let wasThere = isAtMilestone
        isAtMilestone = p.isThere(now())
        if isAtMilestone && !wasThere {
            stopped.remove(p.sentence)
            if inVain.contains(p.sentence) { inVain = [] }
        } else if wasThere && !isAtMilestone {
            errors.formUnion(p.mistakes)        // la finestra si è chiusa: il motore dirà se senza salvare
        }
        isReturning = isAtMilestone && (isReturning || !wasThere) && passed.contains(p.sentence) && !heard.contains(p.sentence)
        guard isReturning, isIdle else { return false }
        isReturning = false
        instructions.remove(p.sentence)     // di nuovo una risposta: se la persona passa oltre, non c'è altro da dire
        return true
    }

    // MARK: - Che cosa si dice

    /// Quando viene il turno di `clip`, con `queue` dietro di lei in coda: che cosa si dice davvero, con lo stato dell'app di adesso; `nil`,
    /// niente.
    public func sentence(for clip: String, before queue: [String], now: () -> GuideObservation) -> String? {
        switch clip {
        case GuideFlows.Clips.goodbye: return isRequested ? clip : nil      // «Buona lettura» a chi sta già leggendo non serve
        case GuideFlows.Clips.exit: return moves < Self.movesToBeElsewhere ? clip : nil
        case _ where Self.confirmsAScrub.contains(clip): return Self.confirmation(clip, in: now().readerContainer)
        default: break
        }
        let p = passages.first { $0.contains(clip) }, state = now()
        if let p, p.isThere(state) {
            guard p.isBefore(clip) else { return clip }
            if Self.explanations.contains(clip) && !heard.contains(clip) { return clip }
            if p.reminders.contains(clip) { return p.laterReminder ?? p.sentence }
            // Ha già riaperto la finestra: se non aveva sentito che cosa farci, lo risente perché ci è tornata (`isBackAtMilestone`).
            if p.mistakes.contains(clip) && !wasAsked { return nil }
            return queue.contains(p.sentence) ? nil : p.sentence
        }
        // L'errore passa davanti all'istruzione che ha interrotto, a qualunque sua frase già cominciata, anche alla prima (i contenitori, ridetti
        // dopo «Ripeti», una pausa o un ritorno all'app: prima revisione del giro del 19 dicembre 2026, che la trovava persa); se lo
        // interrompono, al suo posto torna l'istruzione.
        if begun.contains(clip), let e = explained.first(where: { $0.instructions.contains(clip) }),
           let error = queue.first(where: { e.mistakes.contains($0) && errors.contains($0) && swapped[$0] == nil && !alreadySaid.contains($0) }) {
            return error
        }
        if let instruction = swapped[clip] {
            guard !heard.contains(clip) else { return nil }
            return p.map { self.instruction(of: $0, in: state) } ?? instruction
        }
        if explained.contains(where: { $0.mistakes.contains(clip) }) { return errors.contains(clip) && !alreadySaid.contains(clip) ? clip : nil }
        guard let p else { return placed(clip, in: state) }
        // La persona è nella barra dei comandi, o in un'altra finestra, e la lettura l'aspetta sulla nota.
        let isWaitingThere = p.isReached(state)
        switch clip {
        case p.laterReminder: return isWaitingThere ? clip : p.reminders.first
        case p.sentence where isWaitingThere && isByTurns: return wasAsked ? clip : nil     // anche dietro l'istruzione, nello stesso turno
        case p.sentence:
            // La prima volta la persona ci è solo passata, e sa già che cosa cercare; dopo, la frase è l'istruzione che chiede o che torna.
            guard instructions.contains(clip) else { return nil }
            if isWaitingThere { return wasAsked ? clip : nil }
            guard let said = instruction(of: p, in: state), wasAsked || !returned.contains(said), p.mistakes.isDisjoint(with: queue) else { return nil }
            return said
        case p.instruction: return instruction(of: p, in: state)
        default: return clip
        }
    }

    /// La conferma di uno scrub, nel contenitore di adesso: la persona può averci ripensato.
    private static func confirmation(_ clip: String, in container: GuideObservation.Container?) -> String? {
        switch container {
        case .text: return "lettore.ritorno.conferma"
        case .interface: return clip == "lettore.zeta.conferma" ? clip : nil
        case .other: return clip
        case nil: return nil     // il documento si è chiuso
        }
    }

    /// Le frasi che chiedono di passare ai comandi con lo scrub: chi, quando viene il loro turno, è già fra i comandi (la barra, o il riquadro
    /// della guida in fondo allo stesso contenitore) sente la loro forma `.fra_i_comandi` (giro del 19 dicembre 2026: le sentiva uguali, e lo
    /// scrub lo avrebbe riportato nel testo).
    public static let toTheCommands: Set<String> = ["lettore.dimensione.istruzione", "lettore.dimensione.istruzione_piu_piccolo",
                                                    "lettore.dimensione.promemoria", "lettore.uscita.istruzione", "lettore.uscita.promemoria"]
    public static let commandsSuffix = Copione.inTheCommandsSuffix
    /// Le conferme che chiamano «questo» l'elemento dov'è arrivato il cursore: chi l'ha già lasciato sente la loro forma `.altrove`.
    public static let elsewhereSuffix = Copione.elsewhereSuffix

    /// La frase per dove sta la persona adesso. Le forme per il posto ci sono su iPhone e iPad con VoiceOver; sul Mac la lettura non ha i
    /// contenitori di iOS, e le conferme si ascoltano a turni, dalla finestra della guida.
    private func placed(_ clip: String, in state: GuideObservation) -> String {
        guard isWithVoiceOver, platform != .mac else { return clip }
        if Self.toTheCommands.contains(clip), state.screen == .reader, state.readerContainer == .interface { return clip + Self.commandsSuffix }
        switch clip {
        case "home.importa.conferma" where state.voiceOverFocusId != "home.importa": return clip + Self.elsewhereSuffix
        case "lettore.nota.conferma" where !state.readerFocusIsCall: return clip + Self.elsewhereSuffix
        default: return clip
        }
    }

    /// Il nome della frase senza la forma per il posto (`.fra_i_comandi`, `.altrove`): è la stessa frase.
    public static func samePlaceless(_ id: String) -> String { Copione.placeless(id) }

    /// L'istruzione del passo, per dove la persona è adesso.
    private func instruction(of p: Passage, in state: GuideObservation) -> String? {
        guard isWithVoiceOver, Self.fromTheCommands.contains(p.instruction), begun.contains(p.instruction), state.screen == .reader,
              state.readerContainer == .text else { return p.instruction }
        return p.reminders.first
    }

    /// Saltata, la frase di un traguardo non torna in coda.
    public func isOfAMilestone(_ clip: String) -> Bool { milestones.contains(clip) }

    /// La prossima frase della coda che si dirà davvero: com'è in coda, e com'è quando si dice.
    public func next(in queue: [String], now: () -> GuideObservation) -> (clip: String, said: String)? {
        for (i, clip) in queue.enumerated() {
            if let said = sentence(for: clip, before: Array(queue[(i + 1)...]), now: now) { return (clip, said) }
        }
        return nil
    }

    /// Quanto si lascia dire a VoiceOver prima della prossima frase della coda (iPhone e iPad). `now`: lo stato vero dell'app.
    public func courtesy(queue: [String], isReadingPanel: Bool, now: () -> GuideObservation) -> GuideCourtesy {
        // Nella scelta dei file, che è di un altro processo, l'app non sa che cosa dice VoiceOver né quando la persona si muove: la guida non
        // lo zittisce mai, aspetta che abbia finito (giro del 19 dicembre 2026; il resto del limite resta: un gesto fatto proprio mentre la
        // guida comincia non le arriva).
        if now().isModal("documentPicker") { return .everything }
        if isRequested { return .essential }
        // La forma per il posto (`.altrove`, `.fra_i_comandi`) è la stessa frase: zittita a vuoto, lo resta anche se intanto la persona ha
        // lasciato l'elemento.
        guard let (clip, said) = next(in: queue, now: now), !isReadingPanel, !inVain.contains(Self.samePlaceless(said)), !stopped.contains(said),
              answersAFact(said), !reminders.contains(clip) else { return .everything }      // un promemoria lo resta, anche se se ne dice un'altra
        return Self.afterListening.contains(said) ? .text : .essential
    }

    private func answersAFact(_ said: String) -> Bool {
        let clip = Self.samePlaceless(said)
        return !Self.withoutPrecedence.contains(clip) && (answers.contains(clip) || milestones.contains(clip))
    }
}

/// La voce della guida fra il motore e l'altoparlante: quando viene il turno di una frase chiede che cosa dire davvero (`GuideFloor`), la
/// inoltra alla voce vera, e annota inizio, fine e fermata. La usano l'app di iPhone e iPad e quella del Mac.
@MainActor
public final class GuideSpeakerTap: GuideSpeaker {

    public enum Turn {
        case say(ResolvedClip)
        /// Non si dice niente, e il motore passa avanti. `countsAsSaid`: per il motore è come detta, e non torna in coda.
        case skip(countsAsSaid: Bool)
    }

    public let inner: GuideSpeaker
    public var log: ((String) -> Void)?
    public var turn: ((ResolvedClip) -> Turn)?
    /// La guida comincia una frase; la frase è finita, o è stata fermata.
    public var onStart: ((ResolvedClip) -> Void)?
    public var onEnd: ((_ clip: ResolvedClip, _ isComplete: Bool) -> Void)?
    public var onSkip: (() -> Void)?
    public init(inner: GuideSpeaker) { self.inner = inner }
    public var isPlaying: Bool { inner.isPlaying }

    public func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        switch turn?(clip) ?? .say(clip) {
        case .skip(let countsAsSaid):
            log?("voce:saltata:\(clip.clipId)")
            onSkip?()
            finished(countsAsSaid)
        case .say(let said):
            if said.clipId != clip.clipId { log?("voce:al-posto-di:\(clip.clipId)") }
            log?("voce:inizio:\(said.clipId)")
            onStart?(said)
            inner.play(said) { [weak self] isComplete in
                self?.log?("voce:\(isComplete ? "fine" : "fermata"):\(said.clipId)")
                self?.onEnd?(said, isComplete)
                finished(isComplete)
            }
        }
    }

    public func stop() { inner.stop() }
}
