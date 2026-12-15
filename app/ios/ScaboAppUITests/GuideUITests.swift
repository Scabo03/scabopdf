//
//  GuideUITests.swift
//  ScaboAppUITests — la GUIDA con la voce (decisione 47; giro «tutorial guidato con voce», 14 dicembre 2026).
//
//  1. La SONDA del cancello di VoiceOver: con VoiceOver vero (da iOS 27, `XCUIDevice.voiceOverService`) l'app prova le
//     sentinelle candidate e scrive gli esiti; la prova registra intanto che cosa VoiceOver pronuncia. Non fallisce per gli
//     esiti (sono misure): li stampa (righe `SONDA|` e `VOCE|`) e li allega.
//  2. La guida dall'inizio alla fine e gli IMPREVISTI (punto 8 del brief): azione sbagliata, nessuna azione, gesti e finestre
//     nel momento sbagliato, uscita a metà, app chiusa e riaperta (ripresa e chiusura), app in secondo piano, rotazione,
//     dimensione del testo cambiata mentre la guida parla, VoiceOver acceso o spento a metà; la proposta al primo avvio e la
//     riapertura dalle Impostazioni.
//
//  Come si legge la guida: con l'argomento `-uiTestGuideTraccia` (solo build di sviluppo) la finestra porta nel suo
//  identificatore la storia delle frasi dette («guida.frasi|benvenuto.saluto|…|FINE»), leggibile anche con VoiceOver acceso
//  (il riquadro, nel lettore, sta nel contenitore dei comandi). Con `-uiTestGuideVoceVeloce` la voce è finta e breve: le prove
//  del percorso non aspettano l'audio. Senza VoiceOver i comandi del lettore si danno con la tastiera, come in
//  `KeyboardUITests` (⌘+ col tasto «]» della tastiera americana, Esc con Comando-punto).
//

import XCTest

final class GuideUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    override func tearDown() {
        if #available(iOS 27.0, *) { try? voiceOver(false) }
        super.tearDown()
    }

    // MARK: - Aiuti

    private static let fast = ["-uiTestGuideVoceVeloce", "-uiTestGuideTraccia", XCUIApplication.reportsKeysArgument]
    /// La riapertura dopo una chiusura a metà guida: la domanda della ripresa, che nelle prove è sospesa, qui si chiede.
    private static let relaunch = fast + ["-uiTestGuideResume"]

    /// Lancia l'app con la guida che parte da sola, ripartendo da zero.
    private func launchTour(_ extra: [String] = [], fastVoice: Bool = true) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia",
                                XCUIApplication.reportsKeysArgument]
        if fastVoice { app.launchArguments.append("-uiTestGuideVoceVeloce") }
        app.launchArguments += extra
        app.launch()
        return app
    }

    /// La storia delle frasi dette (dall'identificatore della finestra), senza le righe «finita:…» e «fermata:…», che guarda
    /// `GuideVoiceOverUITests`.
    private func history(_ app: XCUIApplication) -> [String] {
        let id = app.windows.firstMatch.identifier
        guard id.hasPrefix("guida.frasi|") else { return [] }
        return id.split(separator: "|").dropFirst().map(String.init).filter { !$0.contains(":") }
    }

    /// Aspetta che la guida abbia detto (o mostrato) la frase `clip`, dopo le prime `after` frasi della storia.
    @discardableResult
    private func waitClip(_ app: XCUIApplication, _ clip: String, after: Int = 0, timeout: TimeInterval = 60,
                          file: StaticString = #filePath, line: UInt = #line) -> Int? {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let h = history(app)
            if let i = h.indices.first(where: { $0 >= after && h[$0] == clip }) { return i }
            RunLoop.current.run(until: Date().addingTimeInterval(0.2))
        }
        XCTFail("la guida non ha detto «\(clip)»; storia: \(history(app).joined(separator: " > "))", file: file, line: line)
        return nil
    }

    private func typeTextLarger(_ app: XCUIApplication) {
        // Uno dei due arriva come ⌘+ (o ⌘=) secondo la disposizione della tastiera del simulatore; l'altro non fa nulla.
        app.press("]", .command)
        app.press("=", .command)
    }

    private func escape(_ app: XCUIApplication) { app.pressEscape() }

    @available(iOS 27.0, *)
    private func voiceOver(_ on: Bool) throws {
        let vo = XCUIDevice.shared.voiceOverService
        guard vo.isEnabled != on else { return }
        if on { try vo.enable() } else { try vo.disable() }
        let deadline = Date().addingTimeInterval(10)
        while vo.isEnabled != on, Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.25)) }
        sleep(1)
    }

    /// Le scelte finali: chiude la guida con le scelte di serie (nulla si tiene).
    private func closeWithDefaultChoices(_ app: XCUIApplication) {
        let close = app.buttons["guida.scelte.chiudi"]
        XCTAssertTrue(close.waitForExistence(timeout: 30), "le scelte finali")
        close.tap()
    }

    private func guideDocumentInRecents(_ app: XCUIApplication) -> Bool {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Documento della guida")).firstMatch.exists
    }

    /// Porta la guida (senza VoiceOver) fino alla frase d'istruzione della dimensione del testo, col documento aperto.
    private func goToTextSizeStep(_ app: XCUIApplication) {
        waitClip(app, "lettore.scorri.istruzione", timeout: 90)
        sleep(1)
        app.swipeUp()   // sulla finestra: il lettore la riempie (sull'iPhone il primo elenco trovato può essere quello della Home, sotto)
        waitClip(app, "lettore.dimensione.istruzione")
    }

    // MARK: - La sonda del cancello di VoiceOver

    func testSentinelProbeWithRealVoiceOver() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        continueAfterFailure = true
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideSonda"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        let result = app.staticTexts["guida.sonda.esito"]
        XCTAssertTrue(result.waitForExistence(timeout: 20), "la sonda c'è")
        var spoken: [String] = []
        var last = ""
        let start = Date()
        while Date().timeIntervalSince(start) < 240 {
            if let u = try? vo.currentSpeech().utterance, u != last {
                last = u
                spoken.append(String(format: "%.1f s|%@", Date().timeIntervalSince(start), u))
            }
            if result.label.hasSuffix("fine") { break }
            RunLoop.current.run(until: Date().addingTimeInterval(0.15))
        }
        let outcome = result.label
        try? vo.disable()
        let text = outcome.components(separatedBy: " ;; ").map { "SONDA|\($0)" }.joined(separator: "\n")
            + "\n" + spoken.map { "VOCE|\($0)" }.joined(separator: "\n")
        print(text)
        let attachment = XCTAttachment(string: text)
        attachment.name = "sonda-sentinella"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertTrue(outcome.hasSuffix("fine"), "la sonda è arrivata in fondo: \(outcome)")
    }

    // MARK: - Il percorso intero, senza VoiceOver

    /// Senza VoiceOver: benvenuto, Home, importazione con la catena vera, scorrimento, dimensione del testo (conferma solo a
    /// reimpaginazione finita), segnalibro, sottolineatura, uscita, scelte, saluto; il documento della guida non resta.
    func testGuideTour_withoutVoiceOver_endToEnd() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        waitClip(app, "benvenuto.saluto", timeout: 30)
        waitClip(app, "home.panoramica")
        XCTAssertFalse(history(app).contains("home.importa.istruzione"), "senza VoiceOver la ricerca di «Importa» non c'è")
        goToTextSizeStep(app)
        // Nel lettore il riquadro della guida sta in fondo allo schermo (misura del giro: saliva della propria altezza, sull'iPhone
        // in orizzontale fino a metà schermo).
        let ripeti = app.buttons["guida.ripeti"]
        XCTAssertTrue(ripeti.waitForExistence(timeout: 10))
        XCTAssertGreaterThan(ripeti.frame.midY, app.windows.firstMatch.frame.height * 0.8, "il riquadro in fondo allo schermo")
        typeTextLarger(app)
        waitClip(app, "lettore.dimensione.conferma")
        waitClip(app, "lettore.segnalibro.istruzione")
        app.press("b", .command)
        let confirm = app.navigationBars.buttons["Conferma"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10), "la finestra del segnalibro")
        waitClip(app, "lettore.segnalibro.finestra")
        confirm.tap()
        waitClip(app, "lettore.segnalibro.conferma")
        waitClip(app, "lettore.sottolineatura.istruzione")
        sleep(1)
        app.press("e", .command)
        let add = app.buttons["Aggiungi sottolineatura"]
        XCTAssertTrue(add.waitForExistence(timeout: 10), "gli strumenti dell'elemento")
        add.tap()
        let underlineConfirm = app.navigationBars.buttons["Conferma"]
        XCTAssertTrue(underlineConfirm.waitForExistence(timeout: 10), "la finestra della sottolineatura")
        let navFrames = app.navigationBars.allElementsBoundByIndex.map(\.frame)
        let word = app.buttons.allElementsBoundByIndex.first { b in
            b.isHittable && !navFrames.contains { $0.intersects(b.frame) } && b.label.count >= 3
                && b.label.unicodeScalars.allSatisfy { CharacterSet.letters.contains($0) }
        }
        XCTAssertNotNil(word, "una parola da sottolineare")
        word?.tap()
        underlineConfirm.tap()
        waitClip(app, "lettore.sottolineatura.conferma")
        waitClip(app, "lettore.uscita.istruzione")
        sleep(1)
        escape(app)
        waitClip(app, "lettore.uscita.conferma")
        waitClip(app, "fine.riepilogo")
        closeWithDefaultChoices(app)
        waitClip(app, "fine.saluto")
        waitClip(app, "FINE")
        XCTAssertFalse(app.otherElements["guida.riquadro"].exists, "il riquadro se n'è andato")
        sleep(1)
        XCTAssertFalse(guideDocumentInRecents(app), "il documento della guida non resta nella libreria")
    }

    // MARK: - Imprevisti

    /// Uscita a metà, col testo cambiato: conferma, scelte, saluto; il documento non resta.
    func testGuide_exitMidway_restoresEverything() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        goToTextSizeStep(app)
        typeTextLarger(app)
        waitClip(app, "lettore.dimensione.conferma")
        let exit = app.buttons["guida.esci"]
        XCTAssertTrue(exit.waitForExistence(timeout: 10), "«Esci dalla guida» nel riquadro")
        exit.tap()
        let confirmExit = app.buttons["guida.uscita.esci"]
        XCTAssertTrue(confirmExit.waitForExistence(timeout: 10), "la conferma dell'uscita")
        XCTAssertTrue(app.buttons["guida.uscita.continua"].exists, "«Continua la guida» c'è")
        confirmExit.tap()
        XCTAssertTrue(app.switches["guida.scelte.documento"].waitForExistence(timeout: 10), "si può scegliere il documento")
        XCTAssertTrue(app.switches["guida.scelte.dimensione"].exists, "si può scegliere la dimensione: è cambiata")
        // L'interruttore resta intero (fotografie del giro: sull'iPhone in verticale arrivava al bordo dell'area scorrevole e lì
        // restava tagliato, perché si disegna qualche punto oltre la sua cornice): deve stare qualche punto dentro il bordo del
        // contenuto, che il pulsante «Chiudi la guida» occupa per intero (vale anche sull'iPad, dove la finestra è più stretta).
        let edge = app.buttons["guida.scelte.chiudi"].frame.maxX
        for id in ["guida.scelte.documento", "guida.scelte.dimensione"] {
            XCTAssertLessThanOrEqual(app.switches[id].frame.maxX, edge - 4, "«\(id)» intero, dentro il bordo del contenuto")
        }
        closeWithDefaultChoices(app)
        waitClip(app, "imprevisto.uscita")
        waitClip(app, "FINE")
        sleep(2)
        if app.buttons["Indietro"].exists { escape(app) }
        XCTAssertFalse(guideDocumentInRecents(app), "il documento della guida non resta nella libreria")
    }

    /// La domanda d'uscita chiede silenzio: con la domanda aperta la guida tace; «Continua la guida» ridice l'istruzione e il
    /// passo continua.
    func testGuide_exitQuestion_isSilent_thenContinue() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        goToTextSizeStep(app)
        sleep(2)
        let count = history(app).count
        app.buttons["guida.esci"].tap()
        let cont = app.buttons["guida.uscita.continua"]
        XCTAssertTrue(cont.waitForExistence(timeout: 10), "la domanda d'uscita")
        sleep(5)
        XCTAssertEqual(history(app).count, count, "con la domanda aperta la guida tace")
        cont.tap()
        waitClip(app, "lettore.dimensione.istruzione", after: count)
        typeTextLarger(app)
        waitClip(app, "lettore.dimensione.conferma")
    }

    /// App chiusa a metà e riaperta, e alla domanda della ripresa la persona preme Esc: la guida non riparte (mai imposta) e
    /// la domanda torna; anche dalle Impostazioni la guida lasciata a metà si riprende, non si ricomincia sopra.
    func testGuide_relaunchMidway_escapeLeavesTheQuestionForLater() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        waitClip(app, "lettore.scorri.istruzione", timeout: 90)
        app.terminate()
        let again = XCUIApplication()
        again.launchArguments += Self.relaunch
        again.launch()
        let resume = again.buttons["guida.ripresa.riprendi"]
        XCTAssertTrue(resume.waitForExistence(timeout: 30), "la schermata della ripresa")
        escape(again)
        sleep(3)
        XCTAssertFalse(resume.exists, "Esc chiude la domanda")
        XCTAssertTrue(history(again).isEmpty, "e la guida non parla")
        XCTAssertTrue(again.tapTab("Impostazioni"))
        let row = again.cells["impostazioni.guida"]
        for _ in 0..<12 where !row.isHittable { again.swipeUp() }
        row.tap()
        XCTAssertTrue(again.buttons["guida.ripresa.chiudi"].waitForExistence(timeout: 10),
                      "dalle Impostazioni torna la domanda della ripresa")
        again.buttons["guida.ripresa.chiudi"].tap()
        closeWithDefaultChoices(again)
        sleep(2)
        XCTAssertTrue(again.tapTab("Home"))
        sleep(1)
        XCTAssertFalse(guideDocumentInRecents(again), "il documento della guida non resta nella libreria")
    }

    /// App chiusa a metà guida e riaperta: la ripresa riapre il documento e riprende dallo stesso passo.
    func testGuide_relaunchMidway_resumesTheSameStep() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        goToTextSizeStep(app)
        app.terminate()
        let again = XCUIApplication()
        again.launchArguments += Self.relaunch
        again.launch()
        let resume = again.buttons["guida.ripresa.riprendi"]
        XCTAssertTrue(resume.waitForExistence(timeout: 30), "la schermata della ripresa")
        resume.tap()
        waitClip(again, "imprevisto.riaperta")
        waitClip(again, "lettore.dimensione.istruzione", timeout: 90)
        XCTAssertFalse(history(again).contains("imprevisto.documento_chiuso"), "dopo una riapertura nessun «si è chiuso»")
        typeTextLarger(again)
        waitClip(again, "lettore.dimensione.conferma")
        again.buttons["guida.esci"].tap()
        again.buttons["guida.uscita.esci"].tap()
        closeWithDefaultChoices(again)
        waitClip(again, "FINE")
    }

    /// App chiusa a metà e riaperta, e la persona sceglie di chiudere la guida: scelte, poi tutto com'era.
    func testGuide_relaunchMidway_closeRestores() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        waitClip(app, "lettore.scorri.istruzione", timeout: 90)
        app.terminate()
        let again = XCUIApplication()
        again.launchArguments += Self.relaunch
        again.launch()
        let close = again.buttons["guida.ripresa.chiudi"]
        XCTAssertTrue(close.waitForExistence(timeout: 30), "la schermata della ripresa")
        close.tap()
        closeWithDefaultChoices(again)
        sleep(2)
        XCTAssertFalse(guideDocumentInRecents(again), "il documento della guida non resta nella libreria")
        XCTAssertFalse(again.buttons["guida.esci"].exists, "nessuna guida in corso")
    }

    /// Una finestra che il passo non chiede (Cerca nel libro, ⌘F): la guida lo dice; chiusa, ridice l'istruzione.
    func testGuide_unexpectedWindow_isNamedAndTheInstructionReturns() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        goToTextSizeStep(app)
        let before = history(app).count
        app.press("f", .command)
        waitClip(app, "imprevisto.finestra_aperta", after: before)
        sleep(1)
        escape(app)
        waitClip(app, "lettore.dimensione.istruzione", after: before)
        typeTextLarger(app)
        waitClip(app, "lettore.dimensione.conferma")
    }

    /// L'app in secondo piano a metà frase e poi di nuovo davanti: «Riprendiamo» e l'istruzione.
    func testGuide_backgroundAndBack_resumes() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        goToTextSizeStep(app)
        let before = history(app).count
        XCUIDevice.shared.press(.home)
        sleep(3)
        app.activate()
        waitClip(app, "imprevisto.ripresa", after: before)
        waitClip(app, "lettore.dimensione.istruzione", after: before)
    }

    /// La rotazione a metà passo: la guida non perde il filo.
    func testGuide_rotation_keepsTheThread() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        goToTextSizeStep(app)
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(2)
        XCTAssertTrue(app.buttons["guida.esci"].exists, "il riquadro c'è anche in orizzontale")
        typeTextLarger(app)
        waitClip(app, "lettore.dimensione.conferma")
        XCUIDevice.shared.orientation = .portrait
        sleep(2)
        waitClip(app, "lettore.segnalibro.istruzione")
    }

    /// La dimensione cambiata prima del passo (mentre la guida parla d'altro) non lo chiude: il passo vuole il suo cambio.
    func testGuide_textSizeChangedWhileSpeaking_doesNotSkipTheStep() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour()
        waitClip(app, "lettore.scorri.istruzione", timeout: 90)
        typeTextLarger(app)
        sleep(1)
        app.swipeUp()   // sulla finestra: il lettore la riempie (sull'iPhone il primo elenco trovato può essere quello della Home, sotto)
        waitClip(app, "lettore.dimensione.istruzione")
        sleep(4)
        XCTAssertFalse(history(app).contains("lettore.dimensione.conferma"), "il cambio di prima non vale per il passo")
        typeTextLarger(app)
        waitClip(app, "lettore.dimensione.conferma")
    }

    /// Nessuna azione: un promemoria dopo un po' (tempi brevi delle prove), poi l'aiuto o, se il passo non ne ha, lo stesso
    /// promemoria una seconda volta; poi la guida tace (resta «Ripeti»).
    func testGuide_noAction_getsAReminderThenSilence() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = launchTour(["-uiTestGuideTempiBrevi"])
        let start = waitClip(app, "lettore.scorri.istruzione", timeout: 90) ?? 0
        let first = waitClip(app, "lettore.scorri.promemoria", after: start + 1, timeout: 20) ?? start
        waitClip(app, "lettore.scorri.promemoria", after: first + 1, timeout: 20)
        let count = history(app).count
        sleep(14)
        XCTAssertEqual(history(app).count, count, "dopo due richiami la guida tace")
        XCTAssertTrue(app.buttons["guida.ripeti"].exists, "«Ripeti» resta")
    }

    // MARK: - Con VoiceOver vero (iOS 27)

    /// L'app aperta con la guida che parte dopo `after` secondi, e VoiceOver acceso subito dopo l'avvio: la guida comincia già
    /// con VoiceOver. Misurato nel simulatore (iPad, iOS 27, anche senza guida): con VoiceOver acceso PRIMA dell'avvio il cursore
    /// resta sulla maniglia «Ridimensiona ScaboApp» della finestra e né avanti né indietro entra nell'app; acceso ad app aperta
    /// percorre la Home come sempre. Su un dispositivo vero VoiceOver è acceso prima: questa è la via del simulatore.
    @available(iOS 27.0, *)
    private func launchTourWithVoiceOver(fastVoice: Bool, after: Int = 10) throws -> XCUIApplication {
        try voiceOver(false)
        let app = launchTour(["-uiTestGuideStartAfter", String(after)], fastVoice: fastVoice)
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home")
        try voiceOver(true)
        return app
    }

    /// Con VoiceOver: la guida aspetta VoiceOver (voce vera, segnaposto); il cursore su «Importa un documento» chiude il passo;
    /// nello strofinamento, uno scorrimento è spiegato come errore. La sincronia si legge dalla traccia dell'app.
    func testGuide_voiceOver_findImportThenWrongSwipe() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        continueAfterFailure = true
        let app = try launchTourWithVoiceOver(fastVoice: false)
        let vo = XCUIDevice.shared.voiceOverService
        waitClip(app, "home.importa.istruzione", timeout: 150)
        XCTAssertFalse(history(app).contains("imprevisto.voiceover_acceso"), "la guida è partita già con VoiceOver")
        var found = false
        for _ in 0..<40 {
            if let u = try? vo.moveForward().utterance, u.contains("Importa un documento") { found = true; break }
        }
        XCTAssertTrue(found, "VoiceOver arriva su «Importa un documento»")
        waitClip(app, "home.importa.conferma", timeout: 60)
        waitClip(app, "lettore.scorri.istruzione", timeout: 180)
        sleep(2)
        _ = try? vo.moveForward()
        sleep(1)
        _ = try? vo.moveForward()
        waitClip(app, "lettore.zeta.istruzione", timeout: 120)
        sleep(2)
        // Il gesto sbagliato mentre la guida lo spiega: subito che cosa è successo, prima che l'istruzione torni (con la build 71 dopo
        // quaranta secondi). Lo scrub non era ancora stato nominato per intero, e lo nomina questa frase.
        let wrong = history(app).count
        _ = try? vo.moveForward()
        if let i = waitClip(app, "lettore.zeta.scorrimento.prima", after: wrong, timeout: 20) {
            XCTAssertFalse(history(app)[wrong..<i].contains("lettore.zeta.istruzione"), "prima la spiegazione dell'errore")
        }
        // Il servizio VoiceOver dei test non fa lo strofinamento; «esci» (moveOut) si prova e si annota.
        let before = history(app).count
        _ = try? vo.moveOut()
        sleep(8)
        let after = Array(history(app).dropFirst(before))
        print("DOPO-MOVEOUT|\(after.joined(separator: " > "))")
    }

    /// VoiceOver spento a metà: la guida lo dice e continua con le frasi senza VoiceOver (i passi dei contenitori si saltano).
    func testGuide_voiceOverTurnedOffMidway() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = try launchTourWithVoiceOver(fastVoice: true)
        let vo = XCUIDevice.shared.voiceOverService
        waitClip(app, "home.importa.istruzione", timeout: 90)
        for _ in 0..<40 {
            if let u = try? vo.moveForward().utterance, u.contains("Importa un documento") { break }
        }
        waitClip(app, "lettore.scorri.istruzione", timeout: 120)
        let before = history(app).count
        try voiceOver(false)
        waitClip(app, "imprevisto.voiceover_spento", after: before, timeout: 30)
        app.swipeUp()   // sulla finestra: il lettore la riempie (sull'iPhone il primo elenco trovato può essere quello della Home, sotto)
        waitClip(app, "lettore.dimensione.istruzione", after: before, timeout: 60)
        XCTAssertFalse(Array(history(app).dropFirst(before)).contains("lettore.zeta.istruzione"),
                       "senza VoiceOver lo strofinamento non si chiede")
    }

    /// VoiceOver acceso a metà: la guida lo dice e ridice l'istruzione nella variante con VoiceOver.
    func testGuide_voiceOverTurnedOnMidway() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        try voiceOver(false)
        let app = launchTour()
        let start = waitClip(app, "lettore.scorri.istruzione", timeout: 90) ?? 0
        try voiceOver(true)
        waitClip(app, "imprevisto.voiceover_acceso", after: start + 1, timeout: 30)
        waitClip(app, "lettore.scorri.istruzione", after: start + 1, timeout: 60)
    }

    // MARK: - Proposta e Impostazioni

    /// Al primo avvio, dopo la scelta del tema, la proposta; «Non ora»; poi la guida si apre dalle Impostazioni.
    func testGuide_proposalAtFirstLaunch_thenFromSettings() throws {
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestFreshStart", "-uiTestGuideReset", "-uiTestGuideProposal"] + Self.fast
        app.launch()
        let firstTheme = app.cells.firstMatch
        XCTAssertTrue(firstTheme.waitForExistence(timeout: 30), "la scelta del tema")
        firstTheme.tap()
        let later = app.buttons["guida.proposta.nonora"]
        XCTAssertTrue(later.waitForExistence(timeout: 20), "la proposta della guida dopo il tema")
        XCTAssertTrue(app.buttons["guida.proposta.inizia"].exists)
        later.tap()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 20), "la Home")
        XCTAssertTrue(app.tapTab("Impostazioni"))
        let row = app.cells["impostazioni.guida"]
        for _ in 0..<12 where !row.isHittable { app.swipeUp() }
        XCTAssertTrue(row.waitForExistence(timeout: 10), "la riga della guida nelle Impostazioni")
        row.tap()
        waitClip(app, "benvenuto.saluto", timeout: 30)
        let exit = app.buttons["guida.esci"]
        XCTAssertTrue(exit.waitForExistence(timeout: 10))
        exit.tap()
        app.buttons["guida.uscita.esci"].tap()
        waitClip(app, "FINE")
    }

    // MARK: - Misure della disposizione (per il copione)

    /// Solo a richiesta (`TEST_RUNNER_SCABO_GUIDA_MISURE=1`): le posizioni vere degli elementi, per le frasi del copione che dicono
    /// dove stanno le cose (correzione del maintainer, 14 dicembre 2026). Per ogni schermata, in verticale e in orizzontale, una
    /// riga per elemento con il centro e la misura in frazioni della finestra («MISURA|…»), e la fotografia allegata.
    private func measure(_ app: XCUIApplication, _ screen: String) {
        let win = app.windows.firstMatch.frame
        guard win.width > 0, win.height > 0 else { return }
        let orientation = win.width > win.height ? "orizzontale" : "verticale"
        let types: [XCUIElement.ElementType: String] = [.button: "pulsante", .staticText: "testo", .cell: "cella",
                                                        .textField: "campo", .switch: "interruttore",
                                                        .searchField: "ricerca", .segmentedControl: "segmenti"]
        var lines: [String] = []
        // Da una fotografia della gerarchia presa una volta sola: una schermata che cambia mentre la si misura (la scelta dei
        // file, un'elaborazione) farebbe fallire le richieste elemento per elemento.
        if let root = try? app.snapshot() {
            var queue: [XCUIElementSnapshot] = root.children
            var seen = 0
            while !queue.isEmpty, seen < 1500 {
                let e = queue.removeFirst()
                seen += 1
                queue.append(contentsOf: e.children)
                guard let name = types[e.elementType] else { continue }
                let f = e.frame
                guard f.width > 1, f.height > 1, f.intersects(win) else { continue }
                let cx = (f.midX - win.minX) / win.width, cy = (f.midY - win.minY) / win.height
                let label = e.label.replacingOccurrences(of: "\n", with: " ")
                lines.append(String(format: "MISURA|%@|%@|%@|%@|%@|cx=%.2f cy=%.2f w=%.2f h=%.2f", orientation, screen, name,
                                    String(label.prefix(60)), e.identifier, cx, cy, f.width / win.width, f.height / win.height))
            }
        }
        lines.append(String(format: "MISURA|%@|%@|finestra|%.0fx%.0f", orientation, screen, win.width, win.height))
        print(lines.joined(separator: "\n"))
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "misura-\(screen)-\(orientation)"
        shot.lifetime = .keepAlways
        add(shot)
    }

    private var measuring: Bool { ProcessInfo.processInfo.environment["SCABO_GUIDA_MISURE"] == "1" }

    /// La Home e le Impostazioni (in cima e in fondo), senza guida, in verticale e in orizzontale.
    func testMeasureLayout_homeAndSettings() throws {
        guard measuring else { throw XCTSkip("solo a richiesta: TEST_RUNNER_SCABO_GUIDA_MISURE=1") }
        if #available(iOS 27.0, *) { try voiceOver(false) }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", XCUIApplication.reportsKeysArgument]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30))
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            sleep(2)
            _ = app.tapTab("Home")
            sleep(1)
            measure(app, "home")
            // La scelta dei file (la frase `home.importa.aperto` dice dov'è «Annulla»).
            let importa = app.buttons["home.importa"]
            if importa.exists {
                importa.tap()
                sleep(3)
                measure(app, "scelta-file")
                let annulla = app.buttons["Annulla"].firstMatch
                if annulla.exists { annulla.tap() } else { escape(app) }
                sleep(2)
            }
            XCTAssertTrue(app.tapTab("Impostazioni"))
            sleep(1)
            measure(app, "impostazioni")
            let row = app.cells["impostazioni.guida"]
            for _ in 0..<15 where !row.isHittable { app.swipeUp() }
            sleep(1)
            measure(app, "impostazioni-fondo")
            for _ in 0..<15 { app.swipeDown() }
        }
        XCUIDevice.shared.orientation = .portrait
    }

    /// La Home vuota del primo avvio, com'è quando la guida si propone, con la frase lunga della panoramica in vista (voce finta
    /// lenta, senza audio): in verticale, in orizzontale, e in orizzontale col testo molto grande (revisione del giro: la Home vuota
    /// non era misurata; il testo lungo del riquadro poteva restare tagliato). Da lanciare da sola, su un simulatore appena pulito.
    func testMeasureLayout_emptyHomeWithTheGuide() throws {
        guard measuring else { throw XCTSkip("solo a richiesta: TEST_RUNNER_SCABO_GUIDA_MISURE=1") }
        if #available(iOS 27.0, *) { try voiceOver(false) }
        for (orientation, extra, name) in [(UIDeviceOrientation.portrait, [String](), "home-vuota-guida"),
                                           (.landscapeLeft, [], "home-vuota-guida"),
                                           (.landscapeLeft, ["-UIPreferredContentSizeCategoryName",
                                                             "UICTContentSizeCategoryAccessibilityL"], "home-vuota-guida-testo-grande")] {
            XCUIDevice.shared.orientation = orientation
            sleep(1)
            let app = XCUIApplication()
            app.launchArguments += ["-uiTestFreshStart", "-uiTestGuideReset", "-uiTestGuideProposal", "-uiTestGuideVoceLenta"]
                + Self.fast + extra
            app.launch()
            let firstTheme = app.cells.firstMatch
            XCTAssertTrue(firstTheme.waitForExistence(timeout: 30), "la scelta del tema")
            firstTheme.tap()
            let start = app.buttons["guida.proposta.inizia"]
            XCTAssertTrue(start.waitForExistence(timeout: 20), "la proposta della guida")
            start.tap()
            waitClip(app, "home.panoramica", timeout: 90)
            sleep(2)
            measure(app, name)
            app.terminate()
        }
        XCUIDevice.shared.orientation = .portrait
    }

    /// Il lettore senza la guida sull'iPhone e sull'iPad in orizzontale e in verticale: per capire se il testo che esce dal bordo
    /// destro (visto sull'iPhone in orizzontale con la guida) c'era anche senza (revisione del giro, fuori perimetro).
    func testMeasureLayout_readerWithoutTheGuide() throws {
        guard measuring else { throw XCTSkip("solo a richiesta: TEST_RUNNER_SCABO_GUIDA_MISURE=1") }
        if #available(iOS 27.0, *) { try voiceOver(false) }
        // Il libro si apre già in orizzontale, come la guida apre il suo documento nelle misure con la guida.
        XCUIDevice.shared.orientation = .landscapeLeft
        sleep(1)
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30))
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro di prova uno")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 20), "il libro di prova")
        book.tap()
        // Il lettore: col contenitore del testo attivo i comandi non si vedono dalle prove; basta che la Home non ci sia più.
        let home = app.buttons["home.importa"]
        for _ in 0..<60 where home.exists { sleep(1) }
        sleep(5)
        for orientation in [UIDeviceOrientation.landscapeLeft, .portrait] {
            XCUIDevice.shared.orientation = orientation
            sleep(3)
            measure(app, "lettore-senza-guida")
        }
        XCUIDevice.shared.orientation = .portrait
    }

    /// Con la guida: la Home col riquadro, il lettore con la barra dei comandi e il riquadro, la finestra del segnalibro; in
    /// verticale e in orizzontale (una partenza per orientamento).
    func testMeasureLayout_withTheGuide() throws {
        guard measuring else { throw XCTSkip("solo a richiesta: TEST_RUNNER_SCABO_GUIDA_MISURE=1") }
        if #available(iOS 27.0, *) { try voiceOver(false) }
        for orientation in [UIDeviceOrientation.portrait, .landscapeLeft] {
            XCUIDevice.shared.orientation = orientation
            sleep(1)
            let app = launchTour()
            waitClip(app, "home.panoramica", timeout: 60)
            sleep(1)
            measure(app, "home-guida")
            waitClip(app, "lettore.scorri.istruzione", timeout: 120)
            sleep(2)
            measure(app, "lettore")
            app.press("b", .command)
            let confirm = app.navigationBars.buttons["Conferma"]
            if confirm.waitForExistence(timeout: 10) {
                sleep(1)
                measure(app, "segnalibro")
                escape(app)
                sleep(1)
            }
            // La finestra della sottolineatura (senza VoiceOver).
            app.press("e", .command)
            let add = app.buttons["Aggiungi sottolineatura"]
            if add.waitForExistence(timeout: 10) {
                add.tap()
                if app.navigationBars.buttons["Conferma"].waitForExistence(timeout: 10) {
                    sleep(1)
                    measure(app, "sottolineatura")
                }
                escape(app)
                sleep(1)
            }
            // La domanda d'uscita e le scelte finali.
            let exit = app.buttons["guida.esci"]
            if exit.waitForExistence(timeout: 10) {
                exit.tap()
                let confirmExit = app.buttons["guida.uscita.esci"]
                if confirmExit.waitForExistence(timeout: 10) {
                    sleep(1)
                    measure(app, "uscita")
                    confirmExit.tap()
                    if app.buttons["guida.scelte.chiudi"].waitForExistence(timeout: 30) {
                        sleep(1)
                        measure(app, "scelte")
                        app.buttons["guida.scelte.chiudi"].tap()
                        sleep(1)
                    }
                }
            }
            app.terminate()
        }
        XCUIDevice.shared.orientation = .portrait
    }
}
