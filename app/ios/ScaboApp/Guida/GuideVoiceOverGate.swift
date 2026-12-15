//
//  GuideVoiceOverGate.swift
//  ScaboApp — il CANCELLO DI VOICEOVER della guida su iPhone e iPad (decisione 47): dice al motore quando la voce della
//  guida può parlare senza sovrapporsi a VoiceOver, e gli dice subito quando VoiceOver riprende a parlare per un'azione della
//  persona.
//
//  ── La regola (decisione del maintainer, 15 dicembre 2026) ────────────────────────────────────────────────────────────
//
//  Le frasi della guida hanno la precedenza sulla coda di VoiceOver, ma un gesto nuovo della persona ridà la precedenza a VoiceOver.
//  Quanto si lascia dire a VoiceOver prima di parlare lo decide l'ospite per ogni frase (`Courtesy`):
//
//   - la PARTE ESSENZIALE, quando la guida risponde a un fatto appena successo (un passo chiuso, un errore riconosciuto, una finestra
//     aperta): il nome dell'elemento raggiunto, o l'inizio del blocco (`GuideEssentialSpeech`);
//   - tutto il TESTO dell'elemento, dove il passo chiede di ascoltarlo (avanzare nel testo, la nota col suo suono): si taglia solo
//     la coda, le azioni e i suggerimenti;
//   - TUTTO, quando la parola è della persona: un'istruzione interrotta da un suo gesto che torna, un promemoria, il riquadro
//     della guida letto con VoiceOver. Come prima di questa decisione.
//
//  Nel primo caso e nel secondo la guida zittisce VoiceOver con lo ZITTITORE, un annuncio muto ad alta priorità (Apple: «will
//  interrupt other speech and cannot be interrupted once started»), quando la parte da lasciar dire è finita: la durata di nomi e
//  testi si misura con la voce e la velocità della persona (`GuideSpeechMeter`). Nel terzo caso aspetta che VoiceOver abbia finito con
//  la SENTINELLA, un annuncio muto a bassa priorità che VoiceOver dice in fondo, quando ha detto tutto il resto. Così anche quando non
//  si sa che cosa stia dicendo, o quanto dura: si aspetta, e non si taglia a caso.
//
//  Prima di tutto si aspetta il cursore: se una schermata, un contenitore o un salto lo stanno per spostare (`expectFocus`, o il
//  cursore è ancora fuori dalla schermata di adesso: `isFocusCurrent`), la guida non parte prima che arrivi, altrimenti VoiceOver la
//  taglierebbe leggendo il nuovo elemento; si ricontrolla anche all'ultimo, prima di aprire. Se non arriva in tempo non lo si
//  aspetta più, e VoiceOver si lascia finire. Alla fine si aspetta che il volume degli altri suoni torni quello di sempre.
//
//  Fra due frasi consecutive della guida non si aspetta nulla: VoiceOver tace già dalla frase di prima. Ogni spostamento del
//  cursore, anche mentre la guida parla, la ferma (il motore, con una dissolvenza di 60 ms) e fa ricominciare da capo.
//
//  ── Che cosa fa VoiceOver (misurato) ─────────────────────────────────────────────────────────────────────────────────
//
//  Con VoiceOver vero nel simulatore (iPad, iOS 27, sonda `GuideSilencerProbe` e registro di sistema di VoiceOver, 15 dicembre 2026):
//  - di un elemento VoiceOver fa UNA parlata sola: nome, ruolo, suggerimento, «Azioni disponibili, usa il rotore…». Un annuncio in
//    coda la aspetta tutta: la sentinella non può dire dove finisce il nome;
//  - un annuncio ad alta priorità la interrompe in un paio di millesimi; così quello normale e quello «non in coda» di prima di iOS
//    17. Dopo, VoiceOver non riprende né il testo né i suggerimenti (otto secondi d'ascolto), e un gesto fatto subito dopo parla
//    senza ritardo. Si usa l'alta priorità perché un altro annuncio dell'app non la possa interrompere prima della conferma;
//  - di un testo vuoto VoiceOver non dà conferma; uno spazio lo dice («spazio»); l'unione di parola (U+2060), anche ripetuta, è muta e
//    la conferma arriva in 40-60 millesimi. Zittitore (una) e sentinella (due o tre, a turno) hanno testi diversi, così la conferma
//    dell'uno non si scambia per quella dell'altra. Il display braille non cambia per nessuno dei due;
//  - una sentinella mandata mentre un'altra è ancora in coda fa risultare subito interrotta quella di prima, anche se VoiceOver poi le
//    dice tutte e due: conta la conferma dell'ultima;
//  - dopo ogni parlata, anche muta, la sessione audio di VoiceOver resta attiva un secondo (lo scrive lui stesso nel registro). Se è
//    quella che abbassa gli altri suoni (Apple: «the other audio will be ducked for as long as the current session is active»), una
//    frase della guida cominciata prima entrerebbe col volume sfumato: il secondo difetto sentito dal maintainer con la build 71;
//  - spento, VoiceOver dice ancora che si spegne, per un secondo e mezzo;
//  - al ritorno nell'app dice prima il nome dell'app e poi l'elemento, in una parlata sola; dopo una rotazione l'orientamento («Porta a
//    destra», da sei o otto decimi dopo l'avviso della scena, per un secondo) e poi l'elemento, e sull'iPhone il cursore non si
//    ripresenta. Di queste parlate l'app non sa le parole: si lasciano finire.
//
//  iOS non dice a un'app quando VoiceOver comincia o finisce di parlare. Dice però quando il cursore si sposta
//  (`elementFocusedNotification`, anche per i cursori chiesti dall'app) e quando un ANNUNCIO dell'app è stato detto
//  (`announcementDidFinishNotification`, con l'esito). Con VoiceOver spento il cancello è sempre aperto. Conferme perse o interrotte: lo
//  zittitore si ripete una volta, la sentinella per cinquanta secondi almeno, poi si zittisce; la guida non resta muta per sempre.
//
//  ── I limiti ──────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  - VoiceOver non avvisa l'app quando la persona sfoglia le azioni di un elemento: una frase può cominciare sopra il loro nome, o zittirlo.
//    Lo stesso nella scelta dei file, che sta in un altro processo.
//  - La notifica del cursore arriva qualche millesimo dopo il gesto: un gesto fatto proprio nell'attimo in cui parte lo zittitore può
//    perdere il nome del nuovo elemento (con un ritardo di 20 ms, nel banco, 18 volte su 26.000 frasi).
//

import ScaboGuide
import UIKit

final class GuideVoiceOverGateIOS: GuideVoiceOverGate {

    /// Quanto si lascia dire a VoiceOver prima di una frase della guida.
    enum Courtesy: Equatable {
        /// Il nome dell'elemento, o l'inizio del blocco.
        case essential
        /// Tutto il testo dell'elemento, senza le azioni e i suggerimenti.
        case text
        /// Tutto ciò che sta dicendo.
        case everything
    }

    /// I tempi del cancello, in secondi (misurati con VoiceOver vero: diario del giro del 15 dicembre 2026).
    struct Timing: Equatable {
        /// Dopo uno spostamento del cursore, quanto si aspettano gli altri dello stesso gesto.
        var settle: TimeInterval = 0.25
        /// Due notifiche del cursore entro questo tempo sono lo stesso spostamento.
        var sameMove: TimeInterval = 0.3
        /// Il cursore che deve ancora arrivare: al più quanto lo si aspetta.
        var focusWait: TimeInterval = 1.5
        /// Dopo un ritorno all'app o una rotazione VoiceOver ridice dove si è: il nome dell'app o l'orientamento («Porta a destra»), e poi
        /// l'elemento. Un cursore che si presenta entro questo tempo fa parte di quel discorso.
        var retelling: TimeInterval = 3
        /// Dopo una rotazione, quanto si aspetta che VoiceOver cominci (lo fa dopo sei o otto decimi) prima di mandargli la sentinella.
        var turnDelay: TimeInterval = 1.5
        /// La parte che si lascia dire dura quanto la misura, più un decimo: la voce di VoiceOver potrebbe non essere proprio quella che il
        /// sistema dà alle app.
        var measureShare: Double = 0.1
        /// Poi un margine che cade nella pausa di VoiceOver prima del ruolo: il silenzio che la voce lascia dopo il testo, e un quarto in
        /// più, ma non meno di questo.
        var leastMargin: TimeInterval = 0.15
        var silenceShare: Double = 1.25
        /// Il silenzio prima della sentinella.
        var quiet: TimeInterval = 0.9
        /// Dopo la conferma di VoiceOver: la sua sessione audio si chiude un secondo dopo, più mezzo secondo per la risalita del volume
        /// (nessuna fonte ne dice la durata; i file della guida cominciano subito, senza silenzio davanti).
        var duckRelease: TimeInterval = 1.5
        /// Dopo quanto uno zittitore senza conferma si ripete; e quante volte al più.
        var silencerTimeout: TimeInterval = 0.8
        var maxSilencers = 2
        /// Dopo quanto una sentinella senza risposta si manda di nuovo; e quanto si aspetta al più la fine di ciò che VoiceOver dice, prima di
        /// zittirlo (di più se il testo è così lungo che la voce più lenta, in caratteri al secondo, non lo finirebbe in tempo). Conta il
        /// tempo, non quante se ne sono mandate: interrotte, può essere la persona che sfoglia le azioni di un elemento.
        var sentinelTimeout: TimeInterval = 10
        var longestListening: TimeInterval = 50
        var slowestRate: Double = 5
        /// Mentre si aspetta la sentinella, ogni quanto si ricontrolla che cosa la guida deve dire.
        var recheck: TimeInterval = 0.25
        /// Entro quanto dalla fine di una frase della guida la frase dopo la segue senza aspettare.
        var sequenceWindow: TimeInterval = 1
        /// VoiceOver appena spento dice che si spegne (un secondo e mezzo), poi la sua sessione audio si chiude.
        var farewell: TimeInterval = 3
    }

    /// Ciò che il cancello chiede al sistema; le prove lo sostituiscono con un VoiceOver finto.
    struct Environment {
        var isVoiceOverRunning: () -> Bool = { UIAccessibility.isVoiceOverRunning }
        var now: () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }
        var post: (String, UIAccessibilityPriority) -> Void = { text, priority in
            UIAccessibility.post(notification: .announcement, argument: NSAttributedString(
                string: text, attributes: [.accessibilitySpeechAnnouncementPriority: priority]))
        }
        /// Esegue il blocco dopo i secondi dati; torna come annullarlo.
        var schedule: (TimeInterval, @escaping () -> Void) -> (() -> Void) = { delay, block in
            let item = DispatchWorkItem(block: block)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay, execute: item)
            return { item.cancel() }
        }
        /// Quanto VoiceOver ci mette a dire un testo, con la voce e la velocità della persona; `nil` se non si può sapere.
        var measure: (String, @escaping (GuideSpeechMeter.Measure?) -> Void) -> Void = { _, done in done(nil) }
    }

    var timing: Timing
    private let environment: Environment
    /// L'orologio del cancello, in secondi.
    var uptime: TimeInterval { environment.now() }

    /// Lo zittitore (alta priorità) e la sentinella (bassa priorità): muti e distinti. La sentinella ha due testi, a turno: quella di
    /// prima, ancora in coda quando parte la nuova, risulta interrotta, e non si deve scambiare per la nuova.
    static let silencerText = "\u{2060}"
    static let sentinelTexts = ["\u{2060}\u{2060}", "\u{2060}\u{2060}\u{2060}"]

    /// Chiamato a ogni attività di VoiceOver: il motore ferma la voce. `cursorMoved`: un gesto della persona, il cursore è su un altro elemento
    /// (uno spostamento conta una volta, anche se le sue notifiche sono due o tre; non conta quello che si ripresenta dopo una rotazione o
    /// un ritorno all'app), o `personActed`. `wasSilenced`: la guida aveva appena zittito VoiceOver, e non ha fatto in tempo a parlare.
    var onActivity: ((_ cursorMoved: Bool, _ wasSilenced: Bool) -> Void)?
    /// Quanto si lascia dire a VoiceOver prima della prossima frase: lo dice l'ospite, che sa quale frase è.
    var courtesy: () -> Courtesy = { .essential }
    /// Il cursore di VoiceOver è nella schermata (e nel contenitore) di adesso? Lo dice l'ospite. Se no, sta per spostarsi.
    var isFocusCurrent: () -> Bool = { true }
    /// Prima di decidere, l'ospite rilegge lo stato dell'app, se no lo farebbe entro mezzo secondo: la frase che aspetta dev'essere quella
    /// giusta adesso.
    var refresh: () -> Void = {}
    /// La persona sta scrivendo: VoiceOver dice i tasti, e di questo iOS non avvisa l'app. Finché non smette la guida non parla.
    var mustWait: () -> Bool = { false }
    /// Diario delle prove: «evento:dettaglio».
    var trace: ((String) -> Void)?

    private enum Phase {
        /// Si aspetta: il cursore, l'assestamento, la parte da lasciar dire, o il silenzio prima della sentinella.
        case waiting
        /// La sentinella è in coda a VoiceOver, da quando.
        case listening(since: TimeInterval)
        /// Lo zittitore è partito, da quando.
        case silencing(since: TimeInterval)
        /// VoiceOver tace: si aspetta che il volume torni quello di sempre, fino a quando.
        case releasing(until: TimeInterval)
    }

    /// La durata di un testo detto da VoiceOver.
    private enum Length: Equatable {
        case notAsked
        /// Chiesta: non è ancora arrivata, o il sistema non la sa dire.
        case unknown
        case known(GuideSpeechMeter.Measure)
    }

    /// L'elemento su cui il cursore è arrivato, quando, e le durate della sua voce man mano che si sanno.
    private struct Focused {
        let serial: Int
        let speech: GuideEssentialSpeech
        let at: TimeInterval
        var essential = Length.notAsked
        var text = Length.notAsked
    }

    private var ready: (() -> Void)?
    private var phase: Phase = .waiting
    /// L'ultima attività di VoiceOver.
    private var lastActivity: TimeInterval
    private var focused: Focused?
    private var focusSerial = 0
    /// VoiceOver sta dicendo qualcosa che l'app non conosce: lo si lascia finire.
    private var isSpeechUnknown = false
    /// Fino a quando un cursore che si presenta fa parte di ciò che VoiceOver ridice da sé (il ritorno all'app, la rotazione).
    private var retellingEnd: TimeInterval = 0
    /// Al ritorno nell'app, l'elemento su cui il cursore si è ripresentato: un altro, dopo, è già un gesto della persona.
    private var isBackInTheApp = false
    private var retold: GuideEssentialSpeech?
    /// Prima di allora VoiceOver può non avere ancora cominciato: la sentinella lo darebbe per zitto.
    private var sentinelNotBefore: TimeInterval = 0
    /// Fino a quando si aspetta un cursore che deve arrivare; `nil`: non se ne aspetta nessuno.
    private var focusDeadline: TimeInterval?
    /// Il cursore atteso deve spostarsi anche se è già nella schermata di adesso (un salto nel testo).
    private var focusMustMove = false
    /// Il cursore atteso non è arrivato in tempo: finché non succede altro non lo si aspetta più, e VoiceOver si lascia finire.
    private var focusMissed = false
    /// VoiceOver ha confermato di tacere, e da allora nessuna attività.
    private var isSilent = false
    /// Quando la guida ha finito (o interrotto) l'ultima frase.
    private var guideEndedAt: TimeInterval?
    /// Quando VoiceOver si è spento, durante la guida.
    private var turnedOffAt: TimeInterval?
    private var silencersSent = 0
    /// Da quando si chiede a VoiceOver se ha finito.
    private var listeningSince: TimeInterval?
    /// La guida ha zittito VoiceOver per la frase che aspetta, e il cursore da allora non si è spostato.
    private var hasSilenced = false
    /// La sentinella che si aspetta adesso, o l'ultima aspettata.
    private var sentinelText = sentinelTexts[0]
    private var cancelTimer: (() -> Void)?
    private var observers: [NSObjectProtocol] = []
    /// Un tempo raggiunto a meno di un millesimo è raggiunto: un timer che scatta un soffio prima non si rimanda all'infinito.
    private static let tolerance: TimeInterval = 0.001

    init(timing: Timing = Timing(), environment: Environment = Environment()) {
        self.timing = timing
        self.environment = environment
        lastActivity = environment.now()
        // Le notifiche arrivano sulla coda principale: si resta sul filo principale.
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: UIAccessibility.elementFocusedNotification, object: nil, queue: .main) {
            [weak self] note in
            let element = note.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject
            MainActor.assumeIsolated { self?.focusMoved(to: element.map { GuideEssentialSpeech(element: $0) }) }
        })
        observers.append(center.addObserver(forName: UIAccessibility.announcementDidFinishNotification, object: nil,
                                            queue: .main) { [weak self] note in
            let said = note.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String
            let ok = (note.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? NSNumber)?.boolValue ?? false
            MainActor.assumeIsolated { self?.announcementFinished(said: said, ok: ok) }
        })
        observers.append(center.addObserver(forName: UIAccessibility.voiceOverStatusDidChangeNotification, object: nil,
                                            queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.voiceOverChanged() } })
    }

    deinit {
        observers.forEach(NotificationCenter.default.removeObserver)
        cancelTimer?()
    }

    // MARK: - GuideVoiceOverGate

    func whenQuiet(_ ready: @escaping () -> Void) {
        self.ready = ready
        // Un cursore atteso quando la guida non aveva niente da dire, e mai arrivato: passato il suo tempo non conta più.
        if let deadline = focusDeadline, environment.now() >= deadline { focusDeadline = nil }
        backToWaiting()
        schedule(after: 0)
    }

    func cancel() {
        ready = nil
        hasSilenced = false
        backToWaiting()
        cancelTimer?()
        cancelTimer = nil
    }

    /// Una finestra della guida chiede silenzio (la domanda d'uscita): la frase in attesa si libera senza zittire nessuno. Il motore,
    /// in silenzio, non la dice, e la chiede di nuovo quando la finestra si chiude.
    func standDown() {
        guard ready != nil else { return }
        trace?("aperto:silenzio-chiesto")
        isSilent = false
        open()
    }

    // MARK: - Che cosa succede a VoiceOver e alla guida

    /// Il cursore di VoiceOver si è spostato su un elemento: VoiceOver lo sta per dire. Lo stesso spostamento manda due o tre notifiche, e
    /// una, quasi sempre la prima, arriva senza l'elemento (misurato nel simulatore): di solito un millesimo prima, fino a due secondi se
    /// intanto si chiude una finestra. Se arriva dopo, vale l'elemento appena detto; da sola dice che VoiceOver parla, non di che cosa.
    func focusMoved(to speech: GuideEssentialSpeech?) {
        let now = environment.now()
        let isSameMove = focused.map { now - $0.at <= timing.sameMove && (speech == nil || speech == $0.speech) } ?? false
        focusDeadline = nil
        focusMissed = false
        if isBackInTheApp, now < retellingEnd, let speech, !speech.text.isEmpty {
            if let retold, retold != speech { retellingEnd = 0 } else { retold = speech }
        }
        if !isSameMove {
            focused = nil
            isSpeechUnknown = speech == nil || now < retellingEnd
            if let speech {
                focusSerial += 1
                focused = Focused(serial: focusSerial, speech: speech, at: now)
                trace?("essenziale:\(speech.essential.count):\(speech.isName ? "nome" : "blocco"):\(speech.text.count)")
            }
        }
        activity("fuoco", cursorMoved: !isSameMove && speech != nil && now >= retellingEnd)
    }

    /// Qualcosa è cambiato senza che VoiceOver ne dica niente (la reimpaginazione: misurato, finisce il suggerimento del pulsante). Una
    /// frase che aspetta lascia passare l'assestamento; la guida che parla continua: chi tocca due volte «Testo più grande» non perde la
    /// conferma.
    func noteActivity(_ what: String) {
        lastActivity = environment.now()
        trace?("attivita:\(what)")
        guard ready != nil else { return }
        backToWaiting()
        schedule(after: timing.settle)
    }

    /// La persona torna all'app (dal Centro di Controllo, da un'altra app, da una chiamata): VoiceOver dice dove si è, e con quali parole
    /// l'app non lo sa (misurato: prima il nome dell'app, poi l'elemento, in una parlata sola).
    func appReturned() {
        retells()
        isBackInTheApp = true
        activity("ritorno")
    }

    /// L'interfaccia ha girato: VoiceOver dice l'orientamento, poi l'elemento sotto il cursore. La notifica di quel cursore arriva mentre
    /// VoiceOver dice l'orientamento (sull'iPad), o non arriva (sull'iPhone).
    func interfaceTurned() {
        retells()
        sentinelNotBefore = environment.now() + timing.turnDelay
        activity("orientamento")
    }

    /// La persona fa qualcosa che VoiceOver dice senza che il cursore si sposti, e senza che iOS avvisi l'app: scrive in un campo, attiva una
    /// scheda («selezionato»). È un gesto come uno spostamento: la guida, se parla, si ferma, e lascia finire VoiceOver.
    func personActed(_ what: String) {
        isSpeechUnknown = true
        activity(what, cursorMoved: true)
    }

    /// La persona chiede la voce della guida mentre VoiceOver dice qualcosa che l'app non conosce (dove si è, al ritorno nell'app): basta il
    /// tempo del nome, da quando il cursore è lì. Se VoiceOver deve ancora cominciare, no.
    func personAsked() {
        guard isSpeechUnknown, environment.now() >= sentinelNotBefore else { return }
        isSpeechUnknown = false
        guard ready != nil else { return }
        backToWaiting()
        schedule(after: 0)
    }

    /// VoiceOver ridice dove si è, anche ciò che la guida gli avesse appena tagliato.
    private func retells() {
        retellingEnd = environment.now() + timing.retelling
        isBackInTheApp = false
        retold = nil
        isSpeechUnknown = true
        hasSilenced = false
    }

    /// VoiceOver si è acceso o spento.
    func voiceOverChanged() {
        focused = nil
        isSpeechUnknown = true
        focusDeadline = nil
        focusMissed = false
        turnedOffAt = environment.isVoiceOverRunning() ? nil : environment.now()
        activity("voiceover")
    }

    /// Il cursore di VoiceOver sta per spostarsi (un contenitore, un salto): la guida lo aspetta, al più `focusWait`. `mustMove`: si
    /// sposta anche se è già nella schermata di adesso.
    func expectFocus(_ why: String, mustMove: Bool = false) {
        guard environment.isVoiceOverRunning() else { return }
        trace?("cursore-atteso:\(why)")
        focusDeadline = environment.now() + timing.focusWait
        focusMustMove = mustMove
        focusMissed = false
        isSilent = false
        guard ready != nil else { return }
        backToWaiting()
        schedule(after: 0)
    }

    /// La schermata è cambiata: il cursore di prima, anche se era fuori posto, adesso può arrivare.
    func screenChanged() { focusMissed = false }

    /// La guida ha finito o interrotto una frase: se nel frattempo VoiceOver non si è mosso, tace ancora, e la frase dopo può seguirla.
    func guideSpeechEnded() { guideEndedAt = environment.now() }

    private func activity(_ what: String, cursorMoved: Bool = false) {
        lastActivity = environment.now()
        isSilent = false
        backToWaiting()
        trace?("attivita:\(what)")
        guard environment.isVoiceOverRunning() || what == "voiceover" else { return }
        let wasSilenced = hasSilenced
        if cursorMoved { hasSilenced = false }
        onActivity?(cursorMoved, wasSilenced)
        if ready != nil { schedule(after: timing.settle) }
    }

    private func backToWaiting() {
        phase = .waiting
        silencersSent = 0
        listeningSince = nil
    }

    /// VoiceOver ha detto (o interrotto) un annuncio: conta solo la conferma di quello che il cancello aspetta adesso.
    func announcementFinished(said: String?, ok: Bool) {
        guard ready != nil else { return }
        let now = environment.now()
        switch phase {
        case .listening(let since) where said.map(Self.sentinelTexts.contains) == true:
            // Quella di prima, data per interrotta perché ne è partita una nuova: VoiceOver sta ancora parlando.
            if !ok && said != sentinelText { return }
            trace?("sentinella:\(ok ? "finita" : "interrotta"):\(Int((now - since) * 1000))ms")
            if ok { release() } else { restart(at: now) }
        case .silencing(let since) where said == Self.silencerText:
            trace?("zittitore:\(ok ? "finito" : "interrotto"):\(Int((now - since) * 1000))ms")
            // Interrotto da altro che VoiceOver dice: si riprova, ma non all'infinito.
            if ok || silencersSent >= timing.maxSilencers { release() } else { restart(at: now) }
        default:
            return
        }
    }

    // MARK: - Quanto si lascia dire a VoiceOver

    private func currentCourtesy() -> Courtesy { focusMissed || isSpeechUnknown ? .everything : courtesy() }

    /// Quando VoiceOver finisce la parte che gli si lascia dire. `nil`: deve finire tutto, o la durata non si sa (la misura non è ancora
    /// arrivata, o il sistema non la dà). Allora si aspetta che finisca da sé, e lo dice la sentinella.
    private func end(of courtesy: Courtesy) -> TimeInterval? {
        guard courtesy != .everything else { return nil }
        guard let f = focused else { return lastActivity }   // VoiceOver non ha detto niente da quando c'è la guida
        let part: WritableKeyPath<Focused, Length> = courtesy == .text ? \.text : \.essential
        let text = courtesy == .text ? f.speech.text : f.speech.essential
        guard !text.isEmpty else { return nil }   // senza un nome, VoiceOver dice qualcos'altro
        if f[keyPath: part] == .notAsked { askLength(part, of: text) }
        guard case .known(let measure) = focused?[keyPath: part] else { return nil }
        let margin = max(timing.leastMargin, measure.silence * timing.silenceShare)
        return f.at + measure.spoken * (1 + timing.measureShare) + margin
    }

    /// Chiede quanto dura un testo dell'elemento sotto il cursore; la risposta fa rivalutare il cancello.
    private func askLength(_ part: WritableKeyPath<Focused, Length>, of text: String) {
        guard let serial = focused?.serial else { return }
        focused?[keyPath: part] = .unknown
        environment.measure(text) { [weak self] measure in
            guard let self, self.focused?.serial == serial else { return }
            self.trace?("durata:\(text.count):\(measure.map { "\(Int($0.spoken * 1000))+\(Int($0.silence * 1000))ms" } ?? "ignota")")
            guard let measure else { return }
            self.focused?[keyPath: part] = .known(measure)
            if self.ready != nil { self.schedule(after: 0) }
        }
    }

    // MARK: - Il ciclo

    /// Rivaluta il cancello dopo `delay` secondi. I conti del tempo che manca hanno già tolto la tolleranza: qui la si rimette, così il
    /// timer scatta a tempo passato davvero.
    private func schedule(after delay: TimeInterval) {
        cancelTimer?()
        cancelTimer = environment.schedule(delay > 0 ? delay + Self.tolerance : 0) { [weak self] in self?.evaluate() }
    }

    /// Ricomincia dopo una conferma mancata: VoiceOver ha ripreso a parlare per qualcos'altro.
    private func restart(at now: TimeInterval) {
        lastActivity = now
        phase = .waiting
        schedule(after: timing.settle)
    }

    /// VoiceOver tace: si aspetta il volume pieno, poi si apre.
    private func release() {
        isSilent = true
        isSpeechUnknown = false
        guideEndedAt = nil      // il silenzio comincia adesso, non da prima dell'ultima frase: la prossima aspetta il volume
        phase = .releasing(until: environment.now() + timing.duckRelease)
        schedule(after: timing.duckRelease)
    }

    private func evaluate() {
        cancelTimer = nil
        guard ready != nil else { return }
        refresh()
        guard ready != nil, cancelTimer == nil else { return }      // intanto è ricominciata l'attesa, o non c'è più niente da dire
        let now = environment.now() + Self.tolerance
        guard environment.isVoiceOverRunning() else {
            if let turnedOffAt, now - turnedOffAt < timing.farewell { schedule(after: timing.farewell - (now - turnedOffAt)); return }
            trace?("aperto:voiceover-spento")
            open()
            return
        }
        if mustWait() {
            trace?("aspetta:scrittura")
            isSilent = false
            lastActivity = environment.now()
            backToWaiting()
            schedule(after: timing.quiet)
            return
        }
        switch phase {
        case .waiting:
            evaluateWaiting(now)
        case .listening(let since):
            evaluateListening(now, since: since)
        case .silencing(let since):
            guard now - since >= timing.silencerTimeout else { schedule(after: timing.silencerTimeout - (now - since)); return }
            if silencersSent >= timing.maxSilencers {
                trace?("zittitore:scaduto:avanti")
                release()
            } else {
                trace?("zittitore:scaduto")
                silence()
            }
        case .releasing(let until):
            // Una durata arrivata in ritardo fa rivalutare il cancello prima del tempo: il volume va aspettato lo stesso.
            guard now >= until else { schedule(after: until - now); return }
            // All'ultimo: se intanto il cursore deve arrivare altrove (la persona ha chiuso una finestra, ha cambiato contenitore), la
            // guida non parte, perché VoiceOver la taglierebbe.
            if focusDeadline != nil || (!focusMissed && !isFocusCurrent()) {
                isSilent = false
                backToWaiting()
                evaluateWaiting(now)
                return
            }
            trace?("aperto")
            open()
        }
    }

    /// Il cursore deve ancora arrivare? Se sì, il controllo è già in programma.
    private func waitsForFocus(_ now: TimeInterval) -> Bool {
        if focusDeadline == nil {
            if focusMissed || isFocusCurrent() { return false }
            trace?("cursore-atteso:schermata")
            focusDeadline = now + timing.focusWait
            focusMustMove = false
            isSilent = false
        }
        guard let deadline = focusDeadline else { return false }
        if now >= deadline {
            // Non è arrivato (il cursore è fuori dall'app, o VoiceOver non l'ha spostato): che cosa VoiceOver stia dicendo non si sa.
            trace?("cursore-mancato")
            focusDeadline = nil
            focusMissed = true
            return false
        }
        if !focusMustMove && isFocusCurrent() {
            // È al suo posto senza una notifica nuova: o era arrivato un attimo prima dell'avviso (o la schermata è cambiata sotto di
            // lui), e l'elemento è quello; o la notifica si è persa, e che cosa VoiceOver stia dicendo non si sa.
            trace?("cursore-arrivato")
            focusDeadline = nil
            if focused.map({ now - $0.at > timing.focusWait }) ?? true {
                focused = nil
                isSpeechUnknown = true
            }
            return false
        }
        // Arriva con la sua notifica (`focusMoved`); si controlla anche ogni tanto.
        schedule(after: min(0.1, deadline - now))
        return true
    }

    private func evaluateWaiting(_ now: TimeInterval) {
        // 1. Il cursore.
        if waitsForFocus(now) { return }
        // 2. Una frase della guida è appena finita e VoiceOver tace da prima che cominciasse: la frase dopo la segue subito.
        if isSilent, let ended = guideEndedAt, now - ended <= timing.sequenceWindow {
            trace?("aperto:di-seguito")
            open()
            return
        }
        // 3. L'assestamento dopo l'ultima attività.
        let quietFor = now - lastActivity
        if quietFor < timing.settle { schedule(after: timing.settle - quietFor); return }
        // 4. Quanto si lascia dire a VoiceOver. Un nome dura poco; un testo VoiceOver può finirlo prima della sua misura (il decimo in più),
        //    e allora lo dice la sentinella, come quando la durata non si sa.
        let courtesy = currentCourtesy(), end = end(of: courtesy)
        if let end, now >= end { silence(); return }
        if let end, courtesy == .essential { schedule(after: end - now); return }
        let rest = max(timing.quiet - quietFor, sentinelNotBefore - now)
        if rest > 0 { schedule(after: min(rest, end.map { $0 - now } ?? .infinity)); return }
        listen(now)
    }

    /// La sentinella è in coda: VoiceOver finisce da sé, o finisce la parte che gli si lascia dire. Si richiede ogni volta: la guida
    /// intanto può dover dire altro (un passo fatto), o la durata può essere arrivata.
    private func evaluateListening(_ now: TimeInterval, since: TimeInterval) {
        var next = timing.recheck
        if let end = end(of: currentCourtesy()) {
            if now >= end {
                // Da capo, perché prima si guarda il cursore: se sta per spostarsi, zittire adesso sarebbe a vuoto.
                backToWaiting()
                evaluateWaiting(now)
                return
            }
            next = min(next, end - now)
        }
        if now - since >= timing.sentinelTimeout {
            // Nessuna risposta: forse VoiceOver legge ancora (un paragrafo lungo), forse la sentinella si è persa. Se ne manda un'altra,
            // che VoiceOver mette in coda come la prima.
            trace?("sentinella:scaduta")
            listen(now)
            return
        }
        schedule(after: min(next, timing.sentinelTimeout - (now - since)))
    }

    /// Manda la sentinella; se si aspetta già da troppo (perse, o sempre interrotte), si zittisce.
    private func listen(_ now: TimeInterval) {
        let since = listeningSince ?? now
        let slowest = Double(focused?.speech.text.count ?? 0) / timing.slowestRate
        guard now - since < max(timing.longestListening, slowest + 2 * timing.sentinelTimeout) else {
            trace?("sentinella:mai-arrivata")
            silence()
            return
        }
        listeningSince = since
        sentinelText = Self.sentinelTexts.first { $0 != sentinelText } ?? sentinelText
        phase = .listening(since: now)
        trace?("sentinella:inviata")
        environment.post(sentinelText, .low)
        schedule(after: timing.recheck)
    }

    private func silence() {
        silencersSent += 1
        hasSilenced = true
        phase = .silencing(since: environment.now())
        trace?("zittitore:inviato")
        environment.post(Self.silencerText, .high)
        schedule(after: timing.silencerTimeout)
    }

    private func open() {
        cancelTimer?()
        cancelTimer = nil
        backToWaiting()
        hasSilenced = false
        guideEndedAt = nil
        let r = ready
        ready = nil
        r?()
    }
}
