//
//  GuidaMac.swift
//  ScaboMacLettura — l'OSPITE della guida con la voce sul Mac (decisione 47, giro «tutorial guidato con voce», 14 dicembre
//  2026). Il motore, il copione e la voce sono quelli dell'iPad (pacchetto ScaboGuide); qui c'è ciò che sul Mac è diverso:
//
//  - la guida sta in una finestra piccola a parte, «Guida di ScaboPDF» (`FinestraGuida`), sempre sopra le finestre dell'app;
//  - con VoiceOver la guida parla A TURNI: le frasi aspettano che la persona prema «Ascolta» nella finestra della guida, e a
//    fatto compiuto in un'altra finestra l'avviso lo dice VoiceOver stesso, in coda a ciò che sta dicendo. Il motivo: sul Mac
//    nessuna notifica dice quando VoiceOver ha finito di parlare (sull'iPad sì: la sentinella del cancello), e la regola è che
//    la voce della guida e VoiceOver non si sovrappongano mai. A turni la sovrapposizione è esclusa per costruzione: la guida
//    parla solo dopo un comando esplicito, nella sua finestra, quando VoiceOver ha appena detto il pulsante premuto. Finito il
//    turno, la guida riporta in primo piano la finestra dove si fa la prova;
//  - senza VoiceOver la guida parla da sé, come sull'iPad, e la finestra resta di lato senza prendere la tastiera;
//  - lo stato vero si legge dalle finestre: la principale in primo piano (la Home o la lettura del documento della guida),
//    gli avvisi della lettura (`GuidaEventi`: fuoco e salti dalla nota al richiamo), le finestre aperte;
//  - il documento della guida passa dalla catena vera (`ImportazioneMac.importaPerLaGuida`), e alla fine si toglie se la
//    persona non sceglie di tenerlo; l'ultimo libro aperto torna quello di prima;
//  - quando viene il turno di una frase si dice ciò che vale ancora, con la regola di iPhone e iPad (`GuideFloor`, collegata ai
//    turni da `GuideTurnConversation`; giro «la guida, chiusura e test esterno», 19 dicembre 2026): «Questa è una nota» non si dice più
//    su un paragrafo, e l'istruzione delle note non si ridice a chi è già sulla nota.
//
import AppKit
import ScaboChain
import ScaboCore
import ScaboGuide

/// Ciò che la guida chiede all'app (lo fa il delegato dell'app).
@MainActor
public protocol AppPerLaGuida: AnyObject {
    /// La finestra principale (la Home).
    var finestraHome: NSWindow? { get }
    /// Le finestre di lettura aperte.
    var finestreDiLettura: [FinestraLettura] { get }
    /// Porta davanti la Home.
    func mostraLaHome()
}

@MainActor
public final class GuidaMac: GuideHost {

    /// Le chiavi delle preferenze: le stesse dell'iPad.
    public enum Chiavi {
        public static let progresso = "scabo.guida.progresso"
        public static let proposta = "scabo.guida.proposta"
        public static let completata = "scabo.guida.completata"
    }

    private let libreria: LibreriaMac
    private let importazione: ImportazioneMac
    private weak var app: AppPerLaGuida?
    private var prefs: KeyValueStore { libreria.prefs }
    private var motore: GuideEngine?
    private var snapshot = GuideSnapshot()
    private var voce: GuideSpeaker
    private let lettore = GuideAudioPlayer()
    private var cancello: CancelloMac?
    /// La regola comune (che cosa si dice quando viene il turno di una frase), collegata ai turni del Mac.
    private var conversazione: GuideTurnConversation?
    private lazy var finestra: FinestraGuida = {
        let f = FinestraGuida(prefs: prefs)
        f.quandoAscolta = { [weak self] in self?.ascolta() }
        f.quandoEsce = { [weak self] in self?.chiediUscita() }
        return f
    }()
    private var osservatori: [NSObjectProtocol] = []
    private var orologio: Timer?
    private var ultima: GuideObservation?
    private var mosseFuoco = 0
    private var saltiRichiamo = 0
    private var voiceOverVisto: Bool
    private var osservatoreVoiceOver: NSKeyValueObservation?
    private var osservatoreRisponditore: NSKeyValueObservation?
    /// Per le prove: una riga per ogni fatto della guida (frasi, passi, cancello).
    public var traccia: ((String) -> Void)?
    // Le prove sostituiscono le finestre di sistema e le domande modali (che fermerebbero il test).
    var finestraPrincipale: () -> NSWindow? = { NSApp.mainWindow }
    var finestraModale: () -> NSWindow? = { NSApp.modalWindow }
    var domandaProposta: (Bool) -> Bool = { DomandeGuida.proposta(utenteEsistente: $0) }
    var domandaRipresa: () -> DomandeGuida.Ripresa = { DomandeGuida.ripresa() }
    var domandaUscita: () -> Bool = { DomandeGuida.uscita() }
    var domandaScelte: (Bool) -> GuideFinalChoices = { DomandeGuida.scelte(copiaGiaPresente: $0) }
    /// Per le prove: la voce finta e veloce (nessun audio).
    public var voceVeloce = false {
        didSet { voce = voceVeloce ? VoceVeloce() : lettore }
    }

    public init(libreria: LibreriaMac, importazione: ImportazioneMac, app: AppPerLaGuida) {
        self.libreria = libreria
        self.importazione = importazione
        self.app = app
        self.voce = lettore
        voiceOverVisto = NSWorkspace.shared.isVoiceOverEnabled
    }

    /// Se la guida è in corso.
    public var attiva: Bool { motore != nil }

    // MARK: - Avvio, proposta, ripresa

    /// All'avvio dell'app: se la guida era a metà, la domanda della ripresa; altrimenti, una volta sola, la proposta.
    /// `proposteSospese`: le prove e i lanci di misura non vedono domande.
    public func controllaAllAvvio(utenteEsistente: Bool, proposteSospese: Bool) {
        // Con gli argomenti di prova e di misura nessuna domanda: né la proposta né la ripresa (un lancio di misura con le
        // preferenze vere si fermerebbe su un avviso modale; revisione del giro).
        guard !proposteSospese else { return }
        if progressoSalvato() != nil {
            Self.dopo(0.8) { [weak self] in self?.chiediRipresa() }
            return
        }
        guard prefs.getItem(Chiavi.proposta) != "1" else { return }
        Self.dopo(0.8) { [weak self] in
            guard let self, !self.attiva else { return }
            self.prefs.setItem(Chiavi.proposta, "1")
            if self.domandaProposta(utenteEsistente) { self.avvia() }
        }
    }

    /// Le domande sono modali: partono da un timer del ciclo degli eventi, non da un blocco della coda principale di GCD, che
    /// resterebbe occupato per tutta la domanda (la coda è seriale: nessun altro blocco del filo principale girerebbe).
    static func dopo(_ secondi: TimeInterval, _ blocco: @escaping @MainActor () -> Void) {
        Timer.scheduledTimer(withTimeInterval: secondi, repeats: false) { _ in MainActor.assumeIsolated { blocco() } }
    }

    /// «Guida di ScaboPDF…» (menu Aiuto, Impostazioni): comincia. Con la guida che sta già andando, mette davanti la sua finestra;
    /// con una guida rimasta a metà, domanda se riprenderla (sopra una guida lasciata a metà non si ricomincia: la fotografia di
    /// prima resta quella vera).
    public func avvia() {
        if attiva { tornaAllaGuida(); return }
        if progressoSalvato() != nil { chiediRipresa(); return }
        app?.mostraLaHome()
        snapshot = fotografia()
        azzeraContatori()
        let m = creaMotore()
        prefs.setItem(Chiavi.proposta, "1")
        finestra.mostra(fuoco: isVoiceOverRunning)
        m.start(snapshot: snapshot)
    }

    /// «Torna alla guida» (⌥⌘G): la finestra della guida davanti, col fuoco su «Ascolta».
    public func tornaAllaGuida() {
        guard attiva else { return }
        finestra.mostra(fuoco: true)
    }

    /// «Ascolta» (pulsante e menu): con VoiceOver il turno della guida; senza, ridice l'istruzione. La frase che si dice la decide la regola
    /// comune quando viene il turno (`GuideTurnConversation`).
    public func ascolta() {
        // La pressione del pulsante: VoiceOver la dice, la guida aspetta un attimo.
        conversazione?.listen { cancello?.notaAttivita() }
    }

    private func chiediRipresa() {
        guard !attiva, let progresso = progressoSalvato() else { return }
        switch domandaRipresa() {
        case .riprendi:
            snapshot = progresso.snapshot
            azzeraContatori()
            let m = creaMotore()
            finestra.mostra(fuoco: isVoiceOverRunning)
            m.resume(progresso)
        case .chiudi:
            chiudiDopoRiapertura(progresso)
        case .dopo:
            traccia?("ripresa:rimandata")
        }
    }

    private func chiudiDopoRiapertura(_ progresso: GuideProgress) {
        snapshot = progresso.snapshot
        let scelte = documentoDellaGuidaPresente(progresso.snapshot)
            ? domandaScelte(copiaGiaPresente(progresso.snapshot)) : .restoreAll
        applyFinalChoices(scelte, snapshot: progresso.snapshot)
        saveProgress(nil)
    }

    func chiediUscita() {
        guard let motore, motore.state == .running else { return }
        motore.hold()   // silenzio mentre la persona decide
        guard domandaUscita() else { conversazione?.release(); return }
        let scelte = documentoDellaGuidaPresente(snapshot)
            ? domandaScelte(copiaGiaPresente(snapshot)) : .restoreAll
        conversazione?.exit(choices: scelte)
    }

    private func creaMotore() -> GuideEngine {
        let copione = (try? Copione.bundled()) ?? Copione(clips: [])
        let c = CancelloMac()
        c.traccia = { [weak self] in self?.traccia?("cancello:\($0)") }
        cancello = c
        // La voce passa dalla regola comune: quando viene il turno di una frase, si dice ciò che vale ancora (giro del 19 dicembre 2026).
        let voceConRegola = GuideSpeakerTap(inner: voce)
        voceConRegola.log = { [weak self] in self?.traccia?($0) }
        let m = GuideEngine(copione: copione, platform: .mac, voiceOver: isVoiceOverRunning, host: self, speaker: voceConRegola, gate: c)
        c.quandoAttivita = { [weak m] in m?.handle(.voiceOverActivity) }
        conversazione = GuideTurnConversation(engine: m, copione: copione, speaker: voceConRegola, host: self)
        motore = m
        voiceOverVisto = isVoiceOverRunning
        iniziaOsservazione()
        traccia?("=== guida:inizio:voiceover-\(isVoiceOverRunning):mac")
        return m
    }

    // MARK: - GuideHost

    public var platform: GuidePlatform { .mac }
    public var isVoiceOverRunning: Bool { NSWorkspace.shared.isVoiceOverEnabled }

    public func observe() -> GuideObservation {
        var o = GuideObservation()
        o.screen = schermata()
        if let f = letturaDellaGuida() {
            o.tourDocumentOpen = true
            o.readerContainer = .text
            if let i = f.vista.fuoco, i >= 0, i < f.vista.conteggio {
                o.readerFocusIndex = i
                let ruolo = f.vista.segmento(i).role
                o.readerFocusIsNote = ruolo == "NOTE" || ruolo == "NOTE_CONTINUATION"
                o.readerFocusIsHeading = ReadingSpeech.isHeadingRole(ruolo)
            }
        }
        o.readerFocusMoves = mosseFuoco
        o.noteToCallJumps = saltiRichiamo
        // Sul Mac le finestre convivono: l'importazione del documento della guida la bloccano solo un foglio sulla Home (il
        // pannello d'apertura, una domanda) o un'importazione già in corso (quarta revisione).
        o.canStartImport = !importazione.occupato && app?.finestraHome?.attachedSheet == nil
        return o
    }

    public func perform(_ action: GuideHostAction) {
        switch action {
        case .importTourDocument: importaDocumento()
        case .openTourDocument: apriDocumento()
        case .showFinalChoices:
            // Fuori dal giro del motore (la domanda è modale), da un timer e non da GCD (vedi `dopo`).
            Self.dopo(0.05) { [weak self] in
                guard let self, self.motore != nil else { return }
                let scelte = self.documentoDellaGuidaPresente(self.snapshot)
                    ? self.domandaScelte(self.copiaGiaPresente(self.snapshot)) : .restoreAll
                self.conversazione?.finalChoicesMade(scelte)
            }
        }
    }

    public func showCaption(_ text: String, clipId: String) {
        // Nel riquadro sta ciò che la guida dirà davvero (la regola comune): può essere un'altra frase, o niente. Con VoiceOver, ciò che si
        // sentirà premendo «Ascolta», e VoiceOver lo legge prima. Le ultime frasi, a guida che si chiude, le dice VoiceOver stesso: si mostrano
        // come sono.
        var testo = text, id = clipId
        if motore?.state == .running, let conversazione {
            guard let detta = conversazione.caption(for: clipId) else { return }
            testo = detta.displayText
            id = detta.clipId
        }
        finestra.impostaTesto(testo)
        traccia?("riquadro:\(id)")
        if !(finestra.window?.isVisible ?? false) { finestra.mostra(fuoco: false) }
    }

    public func announceForTurn(_ text: String) {
        traccia?("annuncio-di-voiceover")
        // Dopo un attimo, perché VoiceOver abbia già detto ciò che la prova ha cambiato; priorità media: in coda, non sopra.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            NSAccessibility.post(element: (NSApp.mainWindow ?? NSApp) as Any, notification: .announcementRequested,
                                 userInfo: [.announcement: text, .priority: NSAccessibilityPriorityLevel.medium.rawValue])
        }
    }

    public func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot) {
        traccia?("scelte:documento-\(choices.keepDocument)")
        let tieni = choices.keepDocument && !copiaGiaPresente(snapshot)
        let documento = snapshot["documento"]
        // L'ultimo libro aperto prima di togliere il documento (la chiusura della sua finestra lo tocca).
        let ultimoAdesso = libreria.service.store.lastOpenDocumentId
        if let id = documento, !tieni, libreria.service.store.document(id: id) != nil {
            // `eliminaDefinitivamente` chiude anche la finestra di lettura del libro (l'app ascolta `quandoElimina`).
            libreria.eliminaDefinitivamente(id)
            traccia?("documento:tolto")
        }
        // Si rimette solo se è ancora il documento della guida (o nessuno): una guida rimasta sospesa per giorni non riporta
        // indietro l'ultimo libro che la persona ha aperto nel frattempo (revisione del giro).
        if ultimoAdesso == nil || ultimoAdesso == documento {
            let ultimo = snapshot["ultimoAperto"].flatMap { $0.isEmpty ? nil : $0 }
            if let ultimo, libreria.service.store.document(id: ultimo) != nil {
                libreria.service.store.setLastOpenDocument(id: ultimo)
            } else if !tieni {
                libreria.service.store.setLastOpenDocument(id: nil)
            }
        }
        prefs.setItem(Chiavi.completata, "1")
        libreria.avvisa()
    }

    public func tourDidEnd() {
        fermaOsservazione()
        finestra.nascondi()
        voce.stop()
        motore = nil
        conversazione = nil
        cancello?.cancel()
        cancello = nil
        traccia?("guida:fine")
        app?.mostraLaHome()
    }

    public func saveProgress(_ progress: GuideProgress?) {
        guard let progress, let data = try? JSONEncoder().encode(progress), let s = String(data: data, encoding: .utf8) else {
            prefs.setItem(Chiavi.progresso, "")
            return
        }
        prefs.setItem(Chiavi.progresso, s)
    }

    public func turnEnded() {
        // Finito il turno d'ascolto, la finestra dove si fa la prova torna davanti (VoiceOver la dice; la guida tace).
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.attiva, self.finestra.window?.isKeyWindow == true else { return }
            if let f = self.letturaDellaGuida() {
                f.window?.makeKeyAndOrderFront(nil)
            } else {
                self.app?.mostraLaHome()
            }
        }
    }

    // MARK: - Il documento della guida

    private static var urlDocumento: URL? { GuideResourceLocator.tourDocumentURL }

    private func importaDocumento() {
        // Una ripresa al passo «importa» dopo che il documento era già registrato: si apre quello, mai una seconda copia
        // (revisione del giro).
        if let id = snapshot["documento"], libreria.service.store.document(id: id) != nil {
            apriDocumento(rispondendoA: .importTourDocument)
            return
        }
        guard let url = Self.urlDocumento else {
            conversazione?.hostActionFinished(.importTourDocument, success: false)
            return
        }
        importazione.importaPerLaGuida(url, nome: GuideWording.documentTitle + ".pdf") { [weak self] id in
            guard let self else { return }
            guard let id else {
                self.conversazione?.hostActionFinished(.importTourDocument, success: false)
                return
            }
            guard let motore = self.motore, motore.state == .running else {
                // La guida si è chiusa (o si sta chiudendo) durante l'importazione: il documento non resta, e la sua finestra
                // non si apre (la lettura di un libro eliminato non si mostra).
                self.libreria.eliminaDefinitivamente(id)
                self.traccia?("documento:arrivato-dopo-uscita")
                return
            }
            self.snapshot["documento"] = id
            motore.noteSnapshot("documento", id)
            self.conversazione?.hostActionFinished(.importTourDocument, success: true)
        }
    }

    /// Apre il documento della guida già registrato; `azione`: l'azione del motore a cui rispondere.
    private func apriDocumento(rispondendoA azione: GuideHostAction = .openTourDocument) {
        guard let id = snapshot["documento"], libreria.service.store.document(id: id) != nil else {
            importaDocumento()   // il documento non c'è più: si importa di nuovo, con la catena vera
            return
        }
        importazione.apri(id)
        conversazione?.hostActionFinished(azione, success: true)
    }

    private func letturaDellaGuida() -> FinestraLettura? {
        guard let id = snapshot["documento"] else { return nil }
        return app?.finestreDiLettura.first { $0.documentId == id && ($0.window?.isVisible ?? false) }
    }

    private func documentoDellaGuidaPresente(_ s: GuideSnapshot) -> Bool {
        s["documento"].map { libreria.service.store.document(id: $0) != nil } ?? false
    }

    private func copiaGiaPresente(_ s: GuideSnapshot) -> Bool {
        !(s["documentiPrima"] ?? "").isEmpty
    }

    // MARK: - Lo stato vero

    /// La schermata, dalla finestra principale (il pannello della guida non diventa mai principale).
    private func schermata() -> GuideObservation.Screen {
        guard let w = finestraPrincipale() else { return .unknown }
        if finestraModale() != nil { return .modal("guide") }   // le domande della guida (e solo loro sono modali per l'app)
        if w === app?.finestraHome {
            if w.attachedSheet != nil { return importazione.occupato ? .processing : .modal("sheet") }
            return .home
        }
        if let f = app?.finestreDiLettura.first(where: { $0.window === w }) {
            if f.documentId == snapshot["documento"] { return w.attachedSheet != nil ? .modal("sheet") : .reader }
            return .modal("otherReader")
        }
        return .modal("otherWindow")
    }

    private func fotografia() -> GuideSnapshot {
        var s = GuideSnapshot()
        s["ultimoAperto"] = libreria.service.store.lastOpenDocumentId ?? ""
        let impronta = Self.urlDocumento.flatMap { try? DocumentFingerprint.sha256Hex(ofFileAt: $0) }
        let prima = impronta.map { imp in libreria.libri().filter { $0.sourceSha256 == imp }.map(\.id) } ?? []
        s["documentiPrima"] = prima.joined(separator: ",")
        return s
    }

    private func progressoSalvato() -> GuideProgress? {
        guard let s = prefs.getItem(Chiavi.progresso), !s.isEmpty, let d = s.data(using: .utf8),
              let p = try? JSONDecoder().decode(GuideProgress.self, from: d), p.version == GuideProgress.currentVersion
        else { return nil }
        return p
    }

    private func azzeraContatori() {
        mosseFuoco = 0
        saltiRichiamo = 0
        ultima = nil
    }

    private func iniziaOsservazione() {
        fermaOsservazione()
        let c = NotificationCenter.default
        osservatori.append(c.addObserver(forName: GuidaEventi.fuoco, object: nil, queue: .main) { [weak self] n in
            let origine = n.userInfo?["origine"] as? String
            let vista = n.object as? VistaLettura
            MainActor.assumeIsolated {
                guard let self, let vista, self.letturaDellaGuida()?.vista === vista else { return }
                self.mosseFuoco += 1
                // Il cursore di VoiceOver arrivato su un elemento: VoiceOver parla, la guida tace.
                let daVoiceOver = origine == VistaLettura.OrigineFuoco.accessibilita.rawValue
                self.conversazione?.gesture(cursorInText: true, stopsTheGuide: daVoiceOver)
                if daVoiceOver { self.cancello?.notaAttivita() }
                self.valuta()
            }
        })
        osservatori.append(c.addObserver(forName: GuidaEventi.richiamo, object: nil, queue: .main) { [weak self] n in
            let vista = n.object as? VistaLettura
            MainActor.assumeIsolated {
                guard let self, let vista, self.letturaDellaGuida()?.vista === vista else { return }
                self.saltiRichiamo += 1
                self.valuta()
            }
        })
        // Le finestre: in primo piano, chiuse. Una finestra che cambia è un'attività (VoiceOver la dice).
        for nome in [NSWindow.didBecomeKeyNotification, NSWindow.didBecomeMainNotification, NSWindow.willCloseNotification] {
            osservatori.append(c.addObserver(forName: nome, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    self?.conversazione?.gesture(cursorInText: false, stopsTheGuide: true)
                    self?.cancello?.notaAttivita()
                    self?.valuta()
                }
            })
        }
        // L'app in secondo piano: un'interruzione (la voce si ferma; al ritorno «Riprendiamo»).
        osservatori.append(c.addObserver(forName: NSApplication.didResignActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.conversazione?.interruption(began: true) }
        })
        osservatori.append(c.addObserver(forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.conversazione?.interruption(began: false) }
        })
        // VoiceOver acceso o spento a metà.
        osservatoreVoiceOver = NSWorkspace.shared.observe(\.isVoiceOverEnabled, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async { MainActor.assumeIsolated { self?.controllaVoiceOver() } }
        }
        // Il fuoco della tastiera nella finestra della guida (con VoiceOver segue il suo cursore): un'attività.
        osservatoreRisponditore = finestra.window?.observe(\.firstResponder, options: [.new]) { [weak self] _, _ in
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    self?.conversazione?.gesture(cursorInText: false, stopsTheGuide: true)
                    self?.cancello?.notaAttivita()
                }
            }
        }
        orologio = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.controllaVoiceOver()
                self?.valuta()
            }
        }
    }

    private func fermaOsservazione() {
        for o in osservatori { NotificationCenter.default.removeObserver(o) }
        osservatori = []
        osservatoreVoiceOver = nil
        osservatoreRisponditore = nil
        orologio?.invalidate()
        orologio = nil
    }

    private func controllaVoiceOver() {
        let acceso = isVoiceOverRunning
        guard acceso != voiceOverVisto else { return }
        voiceOverVisto = acceso
        traccia?("voiceover:\(acceso)")
        conversazione?.voiceOverChanged(acceso)
    }

    /// Una nuova osservazione va al motore solo se qualcosa è cambiato.
    private func valuta() {
        guard let motore else { return }
        let o = observe()
        guard o != ultima else { return }
        ultima = o
        motore.handle(.stateChanged)
    }
}

// MARK: - Il cancello del Mac

/// Il cancello di VoiceOver sul Mac. Nessuna notifica dice quando VoiceOver ha finito di parlare: a turni (con VoiceOver) la
/// guida parla solo dopo «Ascolta», e il cancello aspetta un breve silenzio dopo l'ultima attività vista (la pressione del
/// pulsante, una finestra che cambia, il cursore che arriva su un elemento della lettura); senza VoiceOver apre subito.
/// Un'attività durante la frase la ferma (`quandoAttivita`).
@MainActor
final class CancelloMac: GuideVoiceOverGate {
    /// Il silenzio da aspettare dopo l'ultima attività (VoiceOver dice il pulsante premuto in meno di un secondo).
    static let silenzio: TimeInterval = 0.9
    var quandoAttivita: (() -> Void)?
    var traccia: ((String) -> Void)?
    private var attesa: (() -> Void)?
    private var ultimaAttivita = Date.distantPast
    private var timer: Timer?

    func whenQuiet(_ ready: @escaping () -> Void) {
        timer?.invalidate()
        guard NSWorkspace.shared.isVoiceOverEnabled else {
            traccia?("aperto:voiceover-spento")
            attesa = nil
            DispatchQueue.main.async { ready() }
            return
        }
        attesa = ready
        programma()
    }

    func cancel() {
        attesa = nil
        timer?.invalidate()
        timer = nil
    }

    /// Qualcosa che VoiceOver dice: la frase in corso si ferma, e l'attesa ricomincia.
    func notaAttivita() {
        ultimaAttivita = Date()
        guard NSWorkspace.shared.isVoiceOverEnabled else { return }
        quandoAttivita?()
        if attesa != nil { programma() }
    }

    private func programma() {
        timer?.invalidate()
        let resto = max(0.05, Self.silenzio - Date().timeIntervalSince(ultimaAttivita))
        timer = Timer.scheduledTimer(withTimeInterval: resto, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let a = self.attesa else { return }
                if Date().timeIntervalSince(self.ultimaAttivita) < Self.silenzio { self.programma(); return }
                self.attesa = nil
                self.traccia?("aperto:silenzio")
                a()
            }
        }
    }
}

/// La voce finta delle prove: ogni frase «dura» tre decimi di secondo, nessun audio.
@MainActor
final class VoceVeloce: GuideSpeaker {
    private var fine: ((Bool) -> Void)?
    private var timer: Timer?
    var isPlaying: Bool { fine != nil }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        stop()
        fine = finished
        timer = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, let f = self.fine else { return }
                self.fine = nil
                f(true)
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        guard let f = fine else { return }
        fine = nil
        f(false)
    }
}
