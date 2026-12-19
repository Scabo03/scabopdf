//
//  GuideCoordinator.swift
//  ScaboApp — l'OSPITE della guida su iPhone e iPad (decisione 47). Tiene il motore (`ScaboGuide.GuideEngine`), la voce
//  (`GuideAudioPlayer`), il cancello di VoiceOver (`GuideVoiceOverGateIOS`) e il riquadro (`GuidePanelView`); legge lo stato
//  VERO dell'app (schermata in primo piano, lettore e suo contenitore attivo, fuoco, dimensione del testo reimpaginata,
//  segnalibri e sottolineature del documento della guida); importa il documento della guida con la catena vera e lo riapre se
//  si chiude; alla fine applica le scelte della persona e rimette il resto com'era.
//
//  Quando la guida non è in corso, nulla di tutto questo esiste: nessun osservatore, nessun riquadro, nessuna voce. L'app è
//  identica a prima.
//
//  ── Ciò che la guida cambia e rimette ─────────────────────────────────────────────────────────────────────────────────
//
//  All'inizio si fotografa (`GuideSnapshot`): la dimensione del testo, l'ultimo libro aperto, i tag, le copie del documento
//  della guida già in libreria. Alla fine (o all'uscita, o alla chiusura dopo una riapertura dell'app): il documento importato
//  dalla guida si toglie dall'archivio (libro, sorgente, cache, testo di ricerca, segnalibri e sottolineature con lui), salvo che
//  la persona scelga di tenerlo e non ne avesse già una copia; la dimensione del testo torna quella di prima, salvo che la persona
//  scelga di tenere la nuova; i tag nati durante la guida si tolgono col documento; l'ultimo libro aperto torna quello di prima.
//

import ScaboChain
import ScaboCore
import ScaboGuide
import UIKit
import AVFoundation

final class GuideCoordinator: GuideHost {

    static let shared = GuideCoordinator()

    // MARK: - Chiavi delle preferenze

    enum Keys {
        /// Il punto della guida (JSON di `GuideProgress`), finché la guida non è finita.
        static let progress = "scabo.guida.progresso"
        /// La proposta è già stata fatta (al primo avvio, o una volta a chi aveva già l'app).
        static let proposed = "scabo.guida.proposta"
        /// La guida è stata finita almeno una volta.
        static let completed = "scabo.guida.completata"
    }

    // MARK: - Stato

    private(set) var engine: GuideEngine?
    private var gate: GuideVoiceOverGateIOS?
    /// A chi tocca la parola, fra la guida e VoiceOver.
    private var conversation: GuideConversation?
    /// Quanto dura ciò che VoiceOver dice.
    private var meter: GuideSpeechMeter?
    private let player = GuideAudioPlayer()
    let panel = GuidePanelView()
    private weak var window: UIWindow?
    private var observers: [NSObjectProtocol] = []
    private var pollTimer: Timer?
    private var copione: Copione?
    private var snapshot = GuideSnapshot()
    private var lastObservation: GuideObservation?
    private weak var panelHost: UIView?
    private weak var panelReader: ContinuousReadingViewController?
    private var panelConstraints: [NSLayoutConstraint] = []
    /// L'ancora del fondo del riquadro (nel lettore compensa la zona sicura allargata dalla guida).
    private var panelBottom: NSLayoutConstraint?
    /// Un'importazione del documento della guida è in corso; se la guida finisce intanto, il documento si toglie all'arrivo.
    private var importInProgress = false
    private var removeImportedOnArrival = false

    // I contatori dello stato vero (da quando la guida è partita).
    private var readerFocusMoves = 0
    private var readerScrolls = 0
    private var noteToCallJumps = 0
    private var textSizeChangesApplied = 0
    private var documentPickerOpenedCount = 0
    private var lastReaderFocusIndex: Int?
    /// L'elemento su cui è arrivato l'ultimo salto dalla nota al richiamo.
    private var lastCallIndex: Int?
    private var voiceOverFocusId: String?
    private var pickerWasShown = false

    private var prefs: KeyValueStore { LibraryService.shared.prefs }
    private var service: LibraryService { .shared }

    /// La guida è in corso (sta parlando, aspetta un passo o dice l'ultima frase).
    var isActive: Bool {
        guard let engine else { return false }
        return engine.state == .running || engine.state == .finishing
    }

    private init() {
        panel.onRepeat = { [weak self] in self?.conversation?.repeatRequested() }
        panel.onExit = { [weak self] in self?.exitRequested() }
        player.willPlay = { GuideCoordinator.prepareAudioSession() }
    }

    // MARK: - Avvio, proposta, ripresa

    /// La finestra della scena (dal `SceneDelegate`).
    func attach(window: UIWindow) {
        self.window = window
    }

    /// Le prove (unitarie e d'interfaccia) non vedono la proposta, salvo chiederla esplicitamente.
    /// La domanda della ripresa all'avvio: sospesa nelle prove, salvo `-uiTestGuideResume` (le prove della ripresa).
    static var resumeSuppressed: Bool {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return true }
        #if DEBUG
        let args = CommandLine.arguments
        if args.contains("-uiTestGuideResume") { return false }
        if args.contains(where: { $0.hasPrefix("-uiTest") }) { return true }
        #endif
        return false
    }

    static var proposalsSuppressed: Bool {
        if ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil { return true }
        #if DEBUG
        let args = CommandLine.arguments
        if args.contains("-uiTestGuideProposal") { return false }
        if args.contains(where: { $0.hasPrefix("-uiTest") }) { return true }
        #endif
        return false
    }

    /// All'avvio, con la Home in vista: se la guida era a metà, la schermata della ripresa; altrimenti, una volta sola, la
    /// proposta (a chi ha appena scelto il tema, e a chi aveva già l'app).
    func launchCheck(existingUser: Bool) {
        guard !isActive, let root = rootController else { return }
        if savedProgress() != nil {
            // Nelle prove (e nei lanci di misura) la domanda della ripresa non compare: una suite lanciata dopo le prove della
            // guida la troverebbe sopra la Home (revisione del giro). Le prove della ripresa la chiedono con un argomento.
            guard !Self.resumeSuppressed else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
                guard let self, let presenter = self.topmostController, presenter.presentedViewController == nil else { return }
                self.askResume(from: presenter)
            }
            return
        }
        guard !Self.proposalsSuppressed, prefs.getItem(Keys.proposed) != "1" else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { [weak self] in
            guard let self, root.presentedViewController == nil else { return }
            self.prefs.setItem(Keys.proposed, "1")
            GuideTextScreen.present(GuideProposalScreen(existingUser: existingUser) { [weak self] start in
                if start { self?.start() }
            }, from: root)
        }
    }

    /// Avvia la guida dall'inizio (dalla proposta o dalle Impostazioni): si torna alla Home, poi si parte.
    /// La domanda della ripresa (guida lasciata a metà): riprendere, chiudere rimettendo tutto com'era, o nulla adesso.
    private func askResume(from presenter: UIViewController) {
        guard let progress = savedProgress() else { return }
        GuideTextScreen.present(GuideResumeScreen { [weak self] choice in
            switch choice {
            case .resume: self?.resume(progress)
            case .close: self?.closeAfterRelaunch(progress)
            case .later: self?.trace("ripresa:rimandata")
            }
        }, from: presenter)
    }

    func start() {
        guard !isActive, let root = rootController else { return }
        // Una guida lasciata a metà (e rimandata con Esc) non si ricomincia da capo sopra l'altra: la si riprende o la si
        // chiude, così la fotografia di prima resta quella vera.
        if savedProgress() != nil {
            if let presenter = topmostController { askResume(from: presenter) }
            return
        }
        root.selectedIndex = 0
        (root.selectedViewController as? UINavigationController)?.popToRootViewController(animated: false)
        snapshot = takeSnapshot()
        resetCounters()
        let e = makeEngine()
        prefs.setItem(Keys.proposed, "1")
        e.start(snapshot: snapshot)
    }

    /// Riprende la guida salvata (dopo una chiusura dell'app).
    private func resume(_ progress: GuideProgress) {
        guard !isActive else { return }
        snapshot = progress.snapshot
        resetCounters()
        let e = makeEngine()
        e.resume(progress)
    }

    /// La guida era a metà e la persona sceglie di chiuderla: le scelte, poi si rimette tutto com'era.
    private func closeAfterRelaunch(_ progress: GuideProgress) {
        snapshot = progress.snapshot
        let apply: (GuideFinalChoices) -> Void = { [weak self] choices in
            guard let self else { return }
            self.applyFinalChoices(choices, snapshot: progress.snapshot)
            self.saveProgress(nil)
        }
        if needsChoices(snapshot: progress.snapshot), let presenter = topmostController {
            GuideTextScreen.present(makeChoicesScreen(snapshot: progress.snapshot, onDone: apply), from: presenter)
        } else {
            apply(.restoreAll)
        }
    }

    private func makeEngine() -> GuideEngine {
        let copione = (try? Copione.bundled()) ?? Copione(clips: [])
        self.copione = copione
        // Quanto dura ciò che VoiceOver dice, con la voce e la velocità della persona (`GuideSpeechMeter`).
        let meter = GuideSpeechMeter()
        self.meter = meter
        if UIAccessibility.isVoiceOverRunning { meter.prepare() }
        var environment = GuideVoiceOverGateIOS.Environment()
        environment.measure = { text, done in meter.measure(text) { done($0) } }
        let gate = GuideVoiceOverGateIOS(environment: environment)
        gate.trace = { [weak self] event in
            self?.trace("cancello:\(event)")
            #if DEBUG
            if let mark = ["zittitore:inviato": "zittito:", "attivita:orientamento": "girata:"][event] { self?.appendToTestHistory(mark) }
            #endif
        }
        self.gate = gate
        var inner: GuideSpeaker = player
        #if DEBUG
        // Solo per le prove della guida: una voce finta e veloce (le prove del percorso non aspettano l'audio vero).
        if CommandLine.arguments.contains("-uiTestGuideVoceVeloce") { inner = GuideQuickSpeaker() }
        #endif
        let tap = GuideSpeakerTap(inner: inner)
        tap.log = { [weak self] event in
            self?.trace(event)
            #if DEBUG
            for (kind, mark) in [("voce:inizio:", ""), ("voce:fine:", "finita:"), ("voce:fermata:", "fermata:"), ("voce:saltata:", "saltata:")]
            where event.hasPrefix(kind) {
                self?.appendToTestHistory(mark + event.dropFirst(kind.count))
            }
            #endif
        }
        speakerTap = tap
        let engine = GuideEngine(copione: copione, platform: platform, voiceOver: UIAccessibility.isVoiceOverRunning,
                                 host: self, speaker: tap, gate: gate)
        #if DEBUG
        if CommandLine.arguments.contains("-uiTestGuideTempiBrevi") {
            engine.timing.reminderAfter = 4
            engine.timing.helpAfter = 6
        }
        #endif
        // Il testo del riquadro porta l'identificatore «guida.testo…», nella Home e fra i comandi del lettore.
        conversation = GuideConversation(engine: engine, copione: copione, gate: gate, speaker: tap, host: self,
                                         isReadingPanel: { [weak self] in self?.voiceOverFocusId?.hasPrefix("guida.testo") == true },
                                         isTyping: { [weak self] in self?.isPersonTyping ?? false })
        gate.isFocusCurrent = { [weak self] in self?.voiceOverFocusIsCurrent() ?? true }
        gate.refresh = { [weak self] in self?.changed() }
        self.engine = engine
        trace("=== guida:inizio:voiceover-\(UIAccessibility.isVoiceOverRunning):\(platform.rawValue)")
        startObserving()
        placePanel()
        return engine
    }

    /// Il cursore di VoiceOver è dentro la schermata in primo piano (e, nel lettore, dentro il contenitore attivo)? Se no,
    /// VoiceOver sta per spostarlo (una finestra che si apre o si chiude, il passaggio fra testo e comandi) e la guida lo aspetta:
    /// parlare prima vorrebbe dire essere tagliata dal nuovo elemento (il primo difetto sentito dal maintainer con la build 71).
    private func voiceOverFocusIsCurrent() -> Bool {
        guard UIAccessibility.isVoiceOverRunning, let root = rootController else { return true }
        guard let element = UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject else { return false }
        let (screen, reader) = currentScreen()
        let holder: UIView?
        switch screen {
        case .unknown: return true
        case .home, .otherTab: holder = root.view
        case .reader, .processing, .modal: holder = topmostController?.view
        }
        // Un elemento di cui non si trova la vista: non si può dire dove sta, e non si aspetta a vuoto.
        guard let holder, let inside = Self.isElement(element, inside: holder) else { return true }
        guard inside else { return false }
        // Nel lettore i contenitori sono chiusi: col testo attivo il cursore sta nel testo, coi comandi attivi nella barra.
        guard case .reader = screen, let reader else { return true }
        let inBar = Self.isElement(element, inside: reader.guideInterfaceContainer) ?? false
        return reader.guideActiveContainer == "interface" ? inBar : !inBar
    }

    /// Il campo in modifica (il nome del segnalibro, un tag), e quando la persona ci ha scritto l'ultima volta.
    private weak var editedField: UIView?
    private var lastKey = Date.distantPast

    /// La persona sta scrivendo: il cursore di VoiceOver è nel campo, e l'ultima lettera è di poco fa; oppure è sui tasti, che stanno in un altro
    /// processo (l'app non sa quale elemento sia). Se il cursore è su un altro elemento dell'app, anche a tastiera aperta, no.
    private var isPersonTyping: Bool {
        guard let editedField, editedField.isFirstResponder else { return false }
        guard let element = UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject,
              let isInField = Self.isElement(element, inside: editedField) else { return true }
        return isInField && Date().timeIntervalSince(lastKey) < 5
    }

    private func typed() {
        lastKey = Date()
        gate?.personActed("scrittura")
    }

    /// L'elemento (una vista o un elemento d'accessibilità) sta dentro la vista? `nil` se non si risale alla sua vista.
    private static func isElement(_ element: NSObject, inside view: UIView) -> Bool? {
        var current: NSObject? = element
        var steps = 0
        while let c = current, steps < 50 {
            if let v = c as? UIView { return v.isDescendant(of: view) }
            current = (c as? UIAccessibilityElement)?.accessibilityContainer as? NSObject
            steps += 1
        }
        return nil
    }

    /// La voce con la sua traccia (la voce vera o, nelle prove, quella finta).
    private var speakerTap: GuideSpeakerTap?

    /// La traccia degli eventi della guida, solo nelle prove (`-uiTestGuideTraccia`): `Documents/guida_traccia.txt`.
    private func trace(_ event: String) {
        #if DEBUG
        guard CommandLine.arguments.contains("-uiTestGuideTraccia") else { return }
        let ms = Int(ProcessInfo.processInfo.systemUptime * 1000)
        let line = "\(ms) \(event)\n"
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = dir.appendingPathComponent("guida_traccia.txt")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile()
            h.write(Data(line.utf8))
            try? h.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
        #endif
    }

    // MARK: - GuideHost

    var platform: GuidePlatform { UIDevice.current.userInterfaceIdiom == .pad ? .ipad : .iphone }

    var isVoiceOverRunning: Bool { UIAccessibility.isVoiceOverRunning }

    func observe() -> GuideObservation {
        var o = GuideObservation()
        let (screen, reader) = currentScreen()
        o.screen = screen
        if case .modal("documentPicker") = screen {
            if !pickerWasShown { pickerWasShown = true; documentPickerOpenedCount += 1 }
        } else {
            pickerWasShown = false
        }
        let tourId = snapshot["documento"]
        if let reader, let tourId, reader.guideDocumentId == tourId {
            o.tourDocumentOpen = true
            o.readerContainer = GuideObservation.Container(rawValue: reader.guideActiveContainer) ?? .other
            o.readerFocusIndex = reader.guideFocusIndex
            o.readerFocusIsCall = lastCallIndex != nil && reader.guideFocusIndex == lastCallIndex && o.readerContainer == .text
            if let role = reader.guideFocusRole {
                o.readerFocusIsNote = role == "NOTE" || role == "NOTE_CONTINUATION"
                o.readerFocusIsHeading = ReadingSpeech.isHeadingRole(role)
            }
            o.canIncreaseTextSize = reader.guideCanIncreaseTextSize
        }
        if let tourId {
            o.bookmarkCount = service.store.bookmarks(documentId: tourId).count
            o.underlineCount = service.store.underlines(documentId: tourId).count
        }
        o.readerFocusMoves = readerFocusMoves
        o.readerScrolls = readerScrolls
        o.noteToCallJumps = noteToCallJumps
        o.textSizeChangesApplied = textSizeChangesApplied
        o.voiceOverFocusId = voiceOverFocusId
        o.documentPickerOpenedCount = documentPickerOpenedCount
        return o
    }

    func perform(_ action: GuideHostAction) {
        switch action {
        case .importTourDocument: importTourDocument()
        case .openTourDocument: openTourDocument()
        case .showFinalChoices: showFinalChoices()
        }
    }

    func showCaption(_ text: String, clipId: String) {
        // Nel riquadro sta ciò che la guida dice davvero: può essere un'altra frase, o niente.
        guard let said = conversation?.said(for: clipId) else { return }
        panel.setCaption(said.displayText, clipId: said.clipId)
        trace("riquadro:\(said.clipId)")
        placePanel()
    }

    #if DEBUG
    private var debugHistory: [String] = []

    /// Solo per le prove (`-uiTestGuideTraccia`): la storia delle frasi dette nell'identificatore della finestra, che le prove leggono
    /// anche con VoiceOver acceso (VoiceOver non legge gli identificatori). Una frase vi compare quando comincia, e poi come
    /// «finita:<nome>» o «fermata:<nome>»; una che non vale più, come «saltata:<nome>». In mezzo, «zittito:» quando la guida zittisce
    /// VoiceOver e «girata:» quando l'interfaccia gira.
    private func appendToTestHistory(_ entry: String) {
        guard CommandLine.arguments.contains("-uiTestGuideTraccia") else { return }
        debugHistory.append(entry)
        window?.accessibilityIdentifier = "guida.frasi|" + debugHistory.joined(separator: "|")
    }
    #endif

    func announceForTurn(_ text: String) {
        // Su iPhone e iPad la guida non parla a turni: qui non arriva nulla. Se arrivasse, lo dice VoiceOver in coda.
        let s = NSAttributedString(string: text, attributes: [.accessibilitySpeechAnnouncementPriority: UIAccessibilityPriority.low])
        UIAccessibility.post(notification: .announcement, argument: s)
    }

    func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot) {
        trace("scelte:documento-\(choices.keepDocument):dimensione-\(choices.keepTextSize):prima-\(snapshot["dimensioneTesto"] ?? "?")")
        let before = Set((snapshot["documentiPrima"] ?? "").split(separator: ",").map(String.init))
        let imported = snapshot["documento"]
        let keepDocument = choices.keepDocument && before.isEmpty
        // Si rimette solo ciò che la guida ha cambiato davvero. Una guida può restare sospesa anche per giorni (Esc alla domanda
        // della ripresa) mentre la persona usa l'app: ciò che cambia nel frattempo è suo e resta (revisione del giro).
        // I tag nati durante la guida: solo quelli usati soltanto dai segnalibri del documento della guida (prima di toglierlo).
        if !keepDocument, let imported, let raw = snapshot["tag"] {
            let old = Set(raw.split(separator: ",").map(String.init))
            for tag in service.store.tags() where !old.contains(tag.id) {
                let users = service.store.bookmarksAcrossLibrary(withAnyTag: [tag.id])
                if !users.isEmpty && users.allSatisfy({ $0.document.id == imported }) {
                    service.store.deleteTag(id: tag.id)
                    trace("tag:tolto")
                }
            }
        }
        // Il documento della guida: si toglie se non si tiene (o se una copia c'era già).
        if let imported, !keepDocument {
            closeReaderIfShowing(documentId: imported) { [weak self] in self?.deleteDocument(imported) }
        }
        if importInProgress && !keepDocument { removeImportedOnArrival = true }
        // La dimensione del testo: torna com'era solo se è ancora quella lasciata dalla guida.
        if !choices.keepTextSize, textSizeChanged(snapshot: snapshot), let raw = snapshot["dimensioneTesto"], let offset = Int(raw) {
            setStoredReadingTextSizeOffset(prefs, offset)
            readerController?.guideApplyTextSizeOffset(offset)
            trace("dimensione:rimessa:\(offset)")
        }
        // L'ultimo libro aperto: si rimette solo se è ancora il documento della guida (o nessuno).
        let current = service.store.lastOpenDocumentId
        if current == nil || current == imported {
            let last = snapshot["ultimoAperto"].flatMap { $0.isEmpty ? nil : $0 }
            if let last, service.store.document(id: last) != nil {
                service.store.setLastOpenDocument(id: last)
            } else if !keepDocument {
                service.store.setLastOpenDocument(id: nil)
            }
        }
        prefs.setItem(Keys.completed, "1")
    }

    func tourDidEnd() {
        stopObserving()
        removePanel()
        player.stop()
        engine = nil
        conversation = nil
        meter = nil
        gate?.cancel()
        gate = nil
        trace("guida:fine")
        #if DEBUG
        appendToTestHistory("FINE")
        #endif
    }

    func saveProgress(_ progress: GuideProgress?) {
        trace("passo:\(progress?.stepId ?? "fine")")
        guard let progress else {
            prefs.setItem(Keys.progress, "")
            return
        }
        // La fotografia del coordinatore è la più fresca (il documento importato vi si aggiunge dopo l'avvio).
        var p = progress
        p.snapshot = snapshot
        if let data = try? JSONEncoder().encode(p), let text = String(data: data, encoding: .utf8) {
            prefs.setItem(Keys.progress, text)
        }
    }

    private func savedProgress() -> GuideProgress? {
        guard let text = prefs.getItem(Keys.progress), !text.isEmpty, let data = text.data(using: .utf8),
              let p = try? JSONDecoder().decode(GuideProgress.self, from: data), p.version == GuideProgress.currentVersion
        else { return nil }
        return p
    }

    // MARK: - Fotografia e scelte

    private func takeSnapshot() -> GuideSnapshot {
        var s = GuideSnapshot()
        s["dimensioneTesto"] = String(getStoredReadingTextSizeOffset(prefs))
        s["ultimoAperto"] = service.store.lastOpenDocumentId ?? ""
        s["tag"] = service.store.tags().map(\.id).joined(separator: ",")
        s["documentiPrima"] = existingTourDocumentIds().joined(separator: ",")
        return s
    }

    /// Le copie del documento della guida già in libreria (riconosciute dall'impronta del contenuto, mai dal nome).
    private func existingTourDocumentIds() -> [String] {
        guard let fp = Self.tourDocumentFingerprint else { return [] }
        return service.store.state.documents.filter { $0.sourceSha256 == fp }.map(\.id)
    }

    static let tourDocumentURL: URL? = GuideResources.tourDocumentURL
    static let tourDocumentFingerprint: String? = tourDocumentURL.flatMap { try? DocumentFingerprint.sha256Hex(ofFileAt: $0) }

    private func needsChoices(snapshot: GuideSnapshot) -> Bool {
        let imported = snapshot["documento"].map { service.store.document(id: $0) != nil } ?? false
        return imported || textSizeChanged(snapshot: snapshot)
    }

    /// La dimensione del testo l'ha cambiata la guida, e da allora nessuno l'ha toccata: è ancora quella lasciata dalla guida
    /// (`dimensioneGuida`, annotata a ogni cambio applicato durante la guida) e diversa da quella di prima. Solo allora la si
    /// offre fra le scelte e, se non la si tiene, la si rimette.
    private func textSizeChanged(snapshot: GuideSnapshot) -> Bool {
        guard let raw = snapshot["dimensioneTesto"], let offset = Int(raw),
              let guided = snapshot["dimensioneGuida"].flatMap(Int.init) else { return false }
        let current = getStoredReadingTextSizeOffset(prefs)
        return current != offset && current == guided
    }

    private func makeChoicesScreen(snapshot: GuideSnapshot, onDone: @escaping (GuideFinalChoices) -> Void) -> GuideChoicesScreen {
        let before = (snapshot["documentiPrima"] ?? "").split(separator: ",").map(String.init)
        return GuideChoicesScreen(documentAlreadyKept: !before.isEmpty, textSizeChanged: textSizeChanged(snapshot: snapshot),
                                  onDone: onDone)
    }

    private func showFinalChoices() {
        guard let presenter = topmostController else {
            conversation?.hostActionFinished(.showFinalChoices, success: false)
            return
        }
        GuideTextScreen.present(makeChoicesScreen(snapshot: snapshot) { [weak self] choices in
            self?.conversation?.finalChoicesMade(choices)
        }, from: presenter)
    }

    /// «Esci dalla guida»: la conferma; poi, se c'è qualcosa da scegliere, le scelte.
    private func exitRequested() {
        guard isActive, engine?.state == .running, let presenter = topmostController else { return }
        conversation?.hold()   // la voce si ferma mentre la persona decide, e nulla riparte finché non ha deciso
        GuideTextScreen.present(GuideExitScreen { [weak self] exit in
            guard let self else { return }
            guard exit else {
                self.conversation?.release()   // la frase fermata riparte per intero
                return
            }
            if self.needsChoices(snapshot: self.snapshot), let presenter = self.topmostController {
                GuideTextScreen.present(self.makeChoicesScreen(snapshot: self.snapshot) { [weak self] choices in
                    self?.conversation?.exit(choices: choices)
                }, from: presenter)
            } else {
                self.conversation?.exit(choices: .restoreAll)
            }
        }, from: presenter)
    }

    /// Il tocco magico (due tocchi con due dita), dalla finestra della scena: solo a guida in corso.
    func handleMagicTap() -> Bool {
        guard isActive else { return false }
        conversation?.magicTap()
        return true
    }

    // MARK: - Il documento della guida

    private func importTourDocument() {
        // Una ripresa al passo «importa» dopo che il documento era già registrato (l'app si è chiusa fra la registrazione e la
        // conferma): si apre quello, mai una seconda copia che resterebbe in libreria (revisione del giro).
        if let id = snapshot["documento"], service.store.document(id: id) != nil {
            openTourDocument(reporting: .importTourDocument)
            return
        }
        guard let url = Self.tourDocumentURL, let presenter = homePresenter else {
            conversation?.hostActionFinished(.importTourDocument, success: false)
            return
        }
        importInProgress = true
        DocumentOpener.importTourDocument(at: url, title: GuideWording.documentTitle, from: presenter) { [weak self] id in
            guard let self else { return }
            self.importInProgress = false
            guard let id else {
                self.conversation?.hostActionFinished(.importTourDocument, success: false)
                return
            }
            if self.removeImportedOnArrival {
                // La persona è uscita dalla guida durante l'importazione. La registrazione arriva PRIMA che il lettore si
                // apra da sé: si aspetta il lettore (al più qualche secondo), lo si chiude, e solo allora si toglie il libro.
                self.removeImportedOnArrival = false
                self.removeWhenReaderArrives(id, attemptsLeft: 24)
                return
            }
            // La fotografia del motore è quella che va alle scelte finali e alla ripresa: l'identificatore va lì (e qui, per
            // le riaperture del documento durante la guida).
            self.snapshot["documento"] = id
            self.engine?.noteSnapshot("documento", id)
            // Il lettore si apre da sé dopo l'importazione; la valutazione arriva con l'osservazione.
            self.conversation?.hostActionFinished(.importTourDocument, success: true)
        }
    }

    /// Apre il documento della guida già registrato; `action`: l'azione del motore a cui rispondere (anche l'importazione, quando
    /// il documento c'è già).
    private func openTourDocument(reporting action: GuideHostAction = .openTourDocument) {
        guard let id = snapshot["documento"], service.store.document(id: id) != nil else {
            // Il documento non c'è più (eliminato a metà guida): si importa di nuovo, con la catena vera.
            importTourDocument()
            return
        }
        guard let presenter = homePresenter else {
            conversation?.hostActionFinished(action, success: false)
            return
        }
        // Se un lettore è ancora sopra (un altro libro), prima si chiude.
        if let root = rootController, root.presentedViewController != nil {
            root.dismiss(animated: false) { [weak self] in
                DocumentOpener.open(documentId: id, from: presenter)
                self?.conversation?.hostActionFinished(action, success: true)
            }
            return
        }
        DocumentOpener.open(documentId: id, from: presenter)
        conversation?.hostActionFinished(action, success: true)
    }

    private func deleteDocument(_ id: String) {
        guard service.store.document(id: id) != nil else { return }
        service.store.deleteDocumentFromArchive(id: id)
        service.deleteFiles(forDocumentId: id)
        trace("documento:tolto")
        NotificationCenter.default.post(name: ReceivedReadings.didChange, object: nil)   // la Home si aggiorna
    }

    private func closeReaderIfShowing(documentId: String, then: @escaping () -> Void) {
        guard let reader = readerController, reader.guideDocumentId == documentId, let presenter = reader.presentingViewController
        else { then(); return }
        presenter.dismiss(animated: false, completion: then)
    }

    /// Dopo un'uscita durante l'importazione: aspetta (un quarto di secondo per volta) che il lettore del documento appena
    /// registrato sia sopra, lo chiude e toglie il documento; finiti i tentativi, lo toglie comunque.
    private func removeWhenReaderArrives(_ id: String, attemptsLeft: Int) {
        let readerUp = readerController?.guideDocumentId == id && readerController?.presentingViewController != nil
            && readerController?.isBeingPresented == false
        if readerUp || attemptsLeft <= 0 {
            trace("documento:arrivato-dopo-uscita:lettore-\(readerUp)")
            closeReaderIfShowing(documentId: id) { [weak self] in self?.deleteDocument(id) }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { [weak self] in
            self?.removeWhenReaderArrives(id, attemptsLeft: attemptsLeft - 1)
        }
    }

    // MARK: - Osservazione

    private func resetCounters() {
        readerFocusMoves = 0
        readerScrolls = 0
        noteToCallJumps = 0
        textSizeChangesApplied = 0
        documentPickerOpenedCount = 0
        lastReaderFocusIndex = nil
        lastCallIndex = nil
        voiceOverFocusId = nil
        pickerWasShown = false
        lastObservation = nil
    }

    private func startObserving() {
        stopObserving()
        let c = NotificationCenter.default
        func on(_ name: Notification.Name, _ block: @escaping (Notification) -> Void) {
            observers.append(c.addObserver(forName: name, object: nil, queue: .main, using: block))
        }
        on(GuideAppEvents.readerFocusMoved) { [weak self] note in
            guard let self, let index = note.userInfo?["indice"] as? Int else { return }
            if index != self.lastReaderFocusIndex {
                self.lastReaderFocusIndex = index
                if self.readerController?.guideActiveContainer == "text" { self.readerFocusMoves += 1 }
            }
            self.changed()
        }
        on(GuideAppEvents.readerUserScrolled) { [weak self] _ in
            guard let self else { return }
            self.readerScrolls += 1
            self.changed()
        }
        on(GuideAppEvents.textSizeApplied) { [weak self] note in
            guard let self else { return }
            self.textSizeChangesApplied += 1
            // La dimensione lasciata dalla guida: alla fine si rimette quella di prima solo se è ancora questa.
            if let passi = note.userInfo?["passi"] as? Int {
                self.snapshot["dimensioneGuida"] = String(passi)
                self.engine?.noteSnapshot("dimensioneGuida", String(passi))
            }
            // Dopo il tocco su «Testo più grande» VoiceOver non dice niente di nuovo (finisce il suggerimento del pulsante: misurato nel
            // simulatore, 15 dicembre 2026); se il cursore si sposta, arriva con la sua notifica.
            self.gate?.noteActivity("reimpaginazione")
            self.changed()
        }
        on(GuideAppEvents.noteToCallJump) { [weak self] note in
            guard let self else { return }
            self.noteToCallJumps += 1
            self.lastCallIndex = note.userInfo?["indice"] as? Int     // la frase che richiama la nota
            self.gate?.expectFocus("salto", mustMove: true)   // il cursore è già nel testo, ma sta per saltare sul richiamo
            self.changed()
        }
        on(GuideAppEvents.callToNoteJump) { [weak self] _ in self?.gate?.expectFocus("salto", mustMove: true) }
        on(GuideAppEvents.readerContainerChanged) { [weak self] _ in
            self?.gate?.expectFocus("contenitore")
            self?.placePanel()
            self?.changed()
        }
        on(GuideAppEvents.interfaceTurned) { [weak self] _ in self?.gate?.interfaceTurned() }
        on(GuideAppEvents.tabSelected) { [weak self] _ in
            self?.gate?.personActed("scheda")
            self?.changed()
        }
        on(UIAccessibility.elementFocusedNotification) { [weak self] note in
            guard let self else { return }
            if let element = note.userInfo?[UIAccessibility.focusedElementUserInfoKey] as? NSObject {
                let id = (element as? UIAccessibilityIdentification)?.accessibilityIdentifier
                let label = element.accessibilityLabel
                self.voiceOverFocusId = (id == "home.importa" || label == LibraryWording.importDocument) ? "home.importa" : (id ?? label)
            }
            self.changed()
        }
        for (begin, change, end) in [
            (UITextField.textDidBeginEditingNotification, UITextField.textDidChangeNotification, UITextField.textDidEndEditingNotification),
            (UITextView.textDidBeginEditingNotification, UITextView.textDidChangeNotification, UITextView.textDidEndEditingNotification),
        ] {
            on(begin) { [weak self] in
                self?.editedField = $0.object as? UIView
                self?.typed()       // VoiceOver dice che il campo è in modifica
            }
            on(change) { [weak self] _ in self?.typed() }
            on(end) { [weak self] _ in self?.editedField = nil }
        }
        on(UIAccessibility.voiceOverStatusDidChangeNotification) { [weak self] _ in
            if UIAccessibility.isVoiceOverRunning { self?.meter?.prepare() }
            self?.conversation?.voiceOverChanged(UIAccessibility.isVoiceOverRunning)
            self?.placePanel()
        }
        on(AVAudioSession.interruptionNotification) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            if type == .ended { self?.gate?.appReturned() }
            self?.conversation?.interruption(began: type == .began)
        }
        on(AVAudioSession.routeChangeNotification) { [weak self] note in
            // Le cuffie staccate: la voce va in pausa (non continua dall'altoparlante); riprende col tocco magico o «Ripeti».
            guard let raw = note.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt,
                  AVAudioSession.RouteChangeReason(rawValue: raw) == .oldDeviceUnavailable,
                  let engine = self?.engine, engine.playingClipId != nil else { return }
            engine.handle(.magicTap)
        }
        on(UIApplication.willResignActiveNotification) { [weak self] _ in self?.conversation?.interruption(began: true) }
        on(UIApplication.didBecomeActiveNotification) { [weak self] _ in
            self?.gate?.appReturned()
            self?.conversation?.interruption(began: false)
        }
        // Il controllo periodico dello stato vero (il timer gira sul ciclo principale).
        pollTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.changed() }
        }
    }

    private func stopObserving() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        pollTimer?.invalidate()
        pollTimer = nil
    }

    /// Qualcosa può essere cambiato: il motore rilegge lo stato vero se la fotografia è diversa da quella di prima.
    private func changed() {
        guard let engine, engine.state == .running else { return }
        let now = observe()
        if now != lastObservation {
            if now.screen != lastObservation?.screen { gate?.screenChanged() }
            lastObservation = now
            placePanel()
            conversation?.stateChanged()
        } else {
            conversation?.stateIsTheSame()
        }
    }

    // MARK: - Schermate

    private var rootController: RootTabBarController? { window?.rootViewController as? RootTabBarController }

    /// La schermata più in alto (per presentare le schermate della guida).
    private var topmostController: UIViewController? {
        var top: UIViewController? = rootController
        while let next = top?.presentedViewController, !next.isBeingDismissed { top = next }
        return top
    }

    /// Da dove si importa e si apre il documento della guida: la Home.
    private var homePresenter: UIViewController? {
        guard let root = rootController else { return nil }
        let nav = root.viewControllers?.first as? UINavigationController
        return nav?.topViewController ?? root
    }

    /// Il lettore presentato, se c'è (anche sotto una finestra).
    private var readerController: ContinuousReadingViewController? {
        var p = rootController?.presentedViewController
        while let x = p {
            if let r = x as? ContinuousReadingViewController { return r }
            p = x.presentedViewController
        }
        return nil
    }

    private func currentScreen() -> (GuideObservation.Screen, ContinuousReadingViewController?) {
        guard let root = rootController else { return (.unknown, nil) }
        let reader = readerController
        var chain: [UIViewController] = []
        var p = root.presentedViewController
        while let x = p, !x.isBeingDismissed { chain.append(x); p = x.presentedViewController }
        guard let top = chain.last else {
            let nav = root.selectedViewController as? UINavigationController
            let isHome = root.selectedIndex == 0 && nav?.topViewController is HomeViewController
            return (isHome ? .home : .otherTab, nil)
        }
        let shown = (top as? UINavigationController)?.topViewController ?? top
        switch shown {
        case is ContinuousReadingViewController: return (.reader, reader)
        case is ProcessingViewController: return (.processing, reader)
        case is UIDocumentPickerViewController: return (.modal("documentPicker"), reader)
        case is BookmarkEditorViewController: return (.modal("bookmarkEditor"), reader)
        case is UnderlineSelectionViewController: return (.modal("underline"), reader)
        case is BookmarksWindowViewController: return (.modal("bookmarksWindow"), reader)
        case is BookSearchViewController: return (.modal("search"), reader)
        case is DuplicateImportViewController: return (.modal("duplicateImport"), reader)
        case is GuideTextScreen: return (.modal("guide"), reader)
        case let alert as UIAlertController:
            if alert.view.accessibilityIdentifier == "lettore.menuElemento" { return (.modal("elementMenu"), reader) }
            return (.modal("other"), reader)
        default:
            return (.modal("other"), reader)
        }
    }

    // MARK: - Il riquadro

    /// Mette il riquadro nella schermata giusta: nel lettore, se il lettore è in primo piano; altrimenti nella schermata con le
    /// schede. Sotto una finestra resta dov'è (la finestra lo copre).
    private func placePanel() {
        guard isActive, let root = rootController else { return }
        let (screen, reader) = currentScreen()
        let host: UIView
        var targetReader: ContinuousReadingViewController? = nil
        switch screen {
        case .reader:
            guard let reader else { return }
            host = reader.view
            targetReader = reader
        case .home, .otherTab:
            host = root.view
        default:
            return
        }
        if panel.superview !== host {
            detachPanel()
            panel.translatesAutoresizingMaskIntoConstraints = false
            host.addSubview(panel)
            let guide = host.safeAreaLayoutGuide
            var cs = [
                panel.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 12),
                panel.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -12),
                panel.heightAnchor.constraint(lessThanOrEqualTo: host.heightAnchor, multiplier: 0.45),
            ]
            let bottom: NSLayoutConstraint
            if targetReader == nil, root.traitCollection.userInterfaceIdiom == .phone {
                bottom = panel.bottomAnchor.constraint(equalTo: root.tabBar.topAnchor, constant: -8)
            } else {
                bottom = panel.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -8)
            }
            cs.append(bottom)
            NSLayoutConstraint.activate(cs)
            panelConstraints = cs
            panelBottom = bottom
            panelHost = host
            panelReader = targetReader
        }
        host.bringSubviewToFront(panel)
        host.layoutIfNeeded()
        let inset = panel.bounds.height + 16
        if let reader = targetReader {
            reader.additionalSafeAreaInsets.bottom = inset
            // Il riquadro è ancorato alla zona sicura del lettore, che la riga qui sopra allarga della sua altezza (perché il
            // testo si possa scorrere fin sopra il riquadro): l'ancora compensa, e il riquadro resta in fondo allo schermo.
            // Misurato nei simulatori prima di questa riga: il riquadro saliva della sua altezza, a metà schermo sull'iPhone in
            // orizzontale, sopra il testo.
            panelBottom?.constant = inset - 8
            host.layoutIfNeeded()
            if UIAccessibility.isVoiceOverRunning {
                // Con VoiceOver il riquadro sta nel contenitore dei comandi (mai in quello del testo, § 2.3): si raggiunge
                // con lo strofinamento a due dita, come ogni comando.
                panel.accessibilityElementsHidden = true
                reader.guideExtraRootElements = []
                reader.guideSetAccessory(panel.accessoryElements(in: reader.guideInterfaceContainer))
            } else {
                // Senza VoiceOver (Controllo vocale, Controllo interruttori, tastiera, le prove) il riquadro è una vista
                // della schermata accanto al contenitore attivo: «Ripeti» ed «Esci dalla guida» si possono chiamare.
                panel.accessibilityElementsHidden = false
                reader.guideSetAccessory([])
                reader.guideExtraRootElements = [panel]
            }
        } else {
            panel.accessibilityElementsHidden = false
            for case let nav as UINavigationController in root.viewControllers ?? [] {
                nav.additionalSafeAreaInsets.bottom = inset
            }
            root.refreshReadingOrder()
        }
    }

    private func detachPanel() {
        NSLayoutConstraint.deactivate(panelConstraints)
        panelConstraints = []
        panelBottom = nil
        if let reader = panelReader {
            reader.additionalSafeAreaInsets.bottom = 0
            reader.guideSetAccessory([])
            reader.guideExtraRootElements = []
        } else if let root = rootController, panelHost === root.view {
            for case let nav as UINavigationController in root.viewControllers ?? [] {
                nav.additionalSafeAreaInsets.bottom = 0
            }
        }
        panel.removeFromSuperview()
        panelHost = nil
        panelReader = nil
        rootController?.refreshReadingOrder()
    }

    private func removePanel() {
        detachPanel()
        panel.setCaption("")
    }

    // MARK: - Sessione audio

    /// La stessa sessione dei segnali acustici (`SignalPlayer`): riproduzione, mescolata agli altri suoni.
    static func prepareAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
    }
}

/// Gli eventi dell'app che la guida ascolta (li manda il lettore; nessuno li ascolta quando la guida non è in corso).
enum GuideAppEvents {
    /// Il fuoco si è spostato su un elemento del testo (userInfo «indice»).
    static let readerFocusMoved = Notification.Name("scabo.guida.lettore.fuoco")
    /// La persona ha fatto scorrere il testo col dito (senza VoiceOver).
    static let readerUserScrolled = Notification.Name("scabo.guida.lettore.scorrimento")
    /// Un cambio di dimensione del testo è arrivato in fondo: reimpaginazione finita.
    static let textSizeApplied = Notification.Name("scabo.guida.lettore.dimensione")
    /// Un salto dalla nota al testo del richiamo.
    static let noteToCallJump = Notification.Name("scabo.guida.lettore.richiamo")
    /// Il salto contrario, dal testo che richiama alla nota.
    static let callToNoteJump = Notification.Name("scabo.guida.lettore.nota")
    /// Il contenitore attivo del lettore è cambiato (testo, comandi, albero).
    static let readerContainerChanged = Notification.Name("scabo.guida.lettore.contenitore")
    /// L'interfaccia ha girato (lo dice la scena): col blocco della rotazione, o posando il dispositivo sul tavolo, non succede.
    static let interfaceTurned = Notification.Name("scabo.guida.interfaccia.girata")
    /// La persona ha attivato una scheda (Home, Ricerca, Impostazioni), anche quella di adesso.
    static let tabSelected = Notification.Name("scabo.guida.scheda")
}

/// La voce della guida fra il motore e l'altoparlante: quando viene il turno di una frase chiede che cosa dire davvero (`GuideFloor`), la
/// inoltra alla voce vera, e annota inizio, fine e fermata.
final class GuideSpeakerTap: GuideSpeaker {

    enum Turn {
        case say(ResolvedClip)
        /// Non si dice niente, e il motore passa avanti. `countsAsSaid`: per il motore è come detta, e non torna in coda.
        case skip(countsAsSaid: Bool)
    }

    let inner: GuideSpeaker
    var log: ((String) -> Void)?
    var turn: ((ResolvedClip) -> Turn)?
    /// La guida comincia una frase; la frase è finita, o è stata fermata.
    var onStart: ((ResolvedClip) -> Void)?
    var onEnd: ((_ clip: ResolvedClip, _ isComplete: Bool) -> Void)?
    var onSkip: (() -> Void)?
    init(inner: GuideSpeaker) { self.inner = inner }
    var isPlaying: Bool { inner.isPlaying }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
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

    func stop() { inner.stop() }
}

#if DEBUG
/// Solo per le prove (`-uiTestGuideVoceVeloce`): una voce che «parla» per un tempo breve, proporzionale al testo (al più
/// un secondo e mezzo; con `-uiTestGuideVoceLenta` quanto la voce vera), senza audio.
final class GuideQuickSpeaker: GuideSpeaker {
    private var pending: ((Bool) -> Void)?
    private var item: DispatchWorkItem?
    var isPlaying: Bool { pending != nil }
    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        stop()
        pending = finished
        // Con `-uiTestGuideVoceLenta` la frase resta quanto la direbbe la voce vera (circa 14 caratteri al secondo), sempre senza
        // audio: per misurare il riquadro con una frase lunga in vista.
        let seconds = CommandLine.arguments.contains("-uiTestGuideVoceLenta")
            ? Double(clip.displayText.count) / 14
            : min(1.5, 0.3 + Double(clip.displayText.count) / 300)
        let work = DispatchWorkItem { [weak self] in
            let f = self?.pending
            self?.pending = nil
            f?(true)
        }
        item = work
        DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
    }
    func stop() {
        item?.cancel()
        item = nil
        let f = pending
        pending = nil
        f?(false)
    }
}
#endif

/// Le risorse della guida.
enum GuideResources {
    /// Il documento della guida fra le risorse del pacchetto.
    static var tourDocumentURL: URL? { GuideResourceLocator.tourDocumentURL }
}
