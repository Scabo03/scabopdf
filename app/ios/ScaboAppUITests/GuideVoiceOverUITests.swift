//
//  GuideVoiceOverUITests.swift
//  ScaboAppUITests — la guida (decisione 47) con VOICEOVER VERO: la sonda dello zittitore e i tempi fra il gesto giusto e la
//  frase della guida (giro «la guida ha la precedenza su VoiceOver», 15 dicembre 2026). Da iOS 27 (`XCUIDevice.voiceOverService`).
//
//  Le ore sono quelle del sistema in millisecondi (`ProcessInfo.systemUptime`), le stesse della traccia dell'app
//  (`Documents/guida_traccia.txt`) e della sonda (`Documents/guida_sonda_zittitore.txt`): il processo della prova e quello
//  dell'app leggono lo stesso orologio, quindi i due registri si mettono in fila senza correzioni. Le misure non fanno fallire
//  la prova: si stampano (righe `MISURA|`, `VOCE|`) e si allegano; le verifiche sono quelle scritte qui sotto.
//

import XCTest

final class GuideVoiceOverUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
    }

    override func tearDown() {
        if #available(iOS 27.0, *) { try? setVoiceOver(false) }
        super.tearDown()
    }

    // MARK: - Aiuti

    private var lines: [String] = []

    private static func now() -> Int { Int(ProcessInfo.processInfo.systemUptime * 1000) }

    private func note(_ kind: String, _ text: String) {
        lines.append("\(kind)|\(Self.now())|\(text)")
    }

    private func report(_ name: String) {
        let text = lines.joined(separator: "\n")
        print(text)
        let attachment = XCTAttachment(string: text)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @available(iOS 27.0, *)
    private func setVoiceOver(_ on: Bool) throws {
        let vo = XCUIDevice.shared.voiceOverService
        guard vo.isEnabled != on else { return }
        if on { try vo.enable() } else { try vo.disable() }
        let deadline = Date().addingTimeInterval(10)
        while vo.isEnabled != on, Date() < deadline { RunLoop.current.run(until: Date().addingTimeInterval(0.25)) }
        RunLoop.current.run(until: Date().addingTimeInterval(1))
    }

    private var lastSpeech = ""

    /// Ascolta per `seconds`: annota ogni parlata nuova di VoiceOver. `until`: smette prima, quando diventa vera.
    @available(iOS 27.0, *)
    @discardableResult
    private func listen(for seconds: TimeInterval, until done: (() -> Bool)? = nil) -> Bool {
        let vo = XCUIDevice.shared.voiceOverService
        let deadline = Date().addingTimeInterval(seconds)
        while Date() < deadline {
            if let u = try? vo.currentSpeech().utterance, u != lastSpeech {
                lastSpeech = u
                note("VOCE", u)
            }
            if let done, done() { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.04))
        }
        return done.map { $0() } ?? false
    }

    // MARK: - La sonda dello zittitore

    func testSilencerProbeWithRealVoiceOver() throws { try runProbe("-uiTestGuideSondaZittitore", report: "sonda-zittitore") }

    /// Quanto dura il nome di un elemento: per tarare la parte essenziale (`GuideEssentialSpeech`).
    func testNameDurationsWithRealVoiceOver() throws { try runProbe("-uiTestGuideSondaDurate", report: "sonda-durate") }

    /// La durata della sintesi in memoria contro quella vera di VoiceOver (`GuideSpeechMeter`).
    func testSpeechMeterWithRealVoiceOver() throws { try runProbe("-uiTestGuideSondaVoce", report: "sonda-voce") }

    private func runProbe(_ argument: String, report title: String) throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        // Le sonde misurano, non verificano: si lanciano a mano, non a ogni suite (qualche minuto ciascuna).
        guard ProcessInfo.processInfo.environment["SCABO_SONDE"] == "1" else {
            throw XCTSkip("sonda di misura: si lancia con TEST_RUNNER_SCABO_SONDE=1")
        }
        try setVoiceOver(false)
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", argument]
        app.launch()
        let result = app.staticTexts["guida.sonda.esito"]
        XCTAssertTrue(result.waitForExistence(timeout: 30), "la sonda c'è")
        try setVoiceOver(true)
        note("MISURA", "voiceover-acceso")
        listen(for: 700) { result.label == "fine" }
        let outcome = result.label
        try setVoiceOver(false)
        report(title)
        XCTAssertEqual(outcome, "fine", "la sonda è arrivata in fondo")
    }

    /// Chi usa il braille con la voce di VoiceOver spenta (VO S dalla tastiera, o tre dita e due tocchi): la guida aspetta conferme che
    /// potrebbero non arrivare. Misura, dalla traccia dell'app, quanto ci mettono lo zittitore e la sentinella; e verifica che la guida
    /// risponda entro pochi secondi, e che un'istruzione interrotta torni.
    func testGuideWithVoiceOverMuted() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        guard ProcessInfo.processInfo.environment["SCABO_SONDE"] == "1" else {
            throw XCTSkip("sonda di misura: si lancia con TEST_RUNNER_SCABO_SONDE=1")
        }
        try setVoiceOver(false)
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia",
                                "-uiTestGuidePonte", "-uiTestGuideStartAfter", "10", "-uiTestGuideVoceVeloce", "-uiTestGuideVoceLenta"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home")
        try setVoiceOver(true)
        note("GESTO", "voce-spenta")
        app.typeKey("s", modifierFlags: [.control, .option])
        listen(for: 4)
        guard let i = waitClip(app, "home.importa.istruzione", after: 0, timeout: 180) else { return XCTFail("la guida parla anche così") }
        // Un gesto durante l'istruzione: torna una volta.
        listen(for: 3)
        forward()
        let moved = Date()
        let again = waitClip(app, "home.importa.istruzione", after: i + 1, timeout: 90)
        note("MISURA", "istruzione tornata dopo \(String(format: "%.1f", Date().timeIntervalSince(moved))) s")
        XCTAssertNotNil(again, "l'istruzione torna")
        // Il gesto giusto: la conferma.
        XCTAssertTrue(move(until: ["Importa un documento"]))
        let right = Date()
        let confirm = waitClip(app, "home.importa.conferma", after: i + 1, timeout: 60)
        let elapsed = Date().timeIntervalSince(right)
        note("MISURA", "conferma dopo \(String(format: "%.1f", elapsed)) s")
        XCTAssertNotNil(confirm)
        XCTAssertLessThan(elapsed, 8)
        note("MISURA", "storia: \(history(app).joined(separator: " > "))")
        app.typeKey("s", modifierFlags: [.control, .option])
        listen(for: 2)
        try setVoiceOver(false)
        report("guida-voiceover-muto")
    }

    // MARK: - I tempi fra il gesto giusto e la frase della guida, in ogni passo

    /// La storia delle frasi dette (l'identificatore della finestra, con `-uiTestGuideTraccia`): il nome quando una frase comincia, poi
    /// «finita:<nome>» o «fermata:<nome>».
    private func history(_ app: XCUIApplication) -> [String] {
        let id = app.windows.firstMatch.identifier
        guard id.hasPrefix("guida.frasi|") else { return [] }
        return Array(id.split(separator: "|").dropFirst().map(String.init))
    }

    /// Aspetta, ascoltando, che la guida cominci la frase `clip` dopo le prime `after` della storia; l'indice, o `nil`. Vale anche la sua
    /// versione `.prima` (lo scrub nominato per intero: chi ne interrompe la prima spiegazione la sente più avanti).
    @available(iOS 27.0, *)
    @discardableResult
    private func waitClip(_ app: XCUIApplication, _ clip: String, after: Int, timeout: TimeInterval = 60) -> Int? {
        var found: Int?
        listen(for: timeout) {
            let h = self.history(app)
            found = h.indices.first { $0 >= after && (h[$0] == clip || h[$0] == clip + ".prima") }
            return found != nil
        }
        if let found { note("MISURA", "frase \(clip)"); return found }
        note("MISURA", "MANCA \(clip); storia: \(history(app).suffix(6).joined(separator: " > "))")
        return nil
    }

    /// Ascolta finché la frase `clip`, cominciata all'indice `j` della storia, finisce o si ferma; vero se è arrivata in fondo (falso:
    /// VoiceOver l'ha tagliata).
    @available(iOS 27.0, *)
    @discardableResult
    private func heardToTheEnd(_ app: XCUIApplication, _ clip: String, at j: Int) -> Bool {
        var outcome: String?
        listen(for: 60) {
            outcome = self.history(app).dropFirst(j + 1).first {
                [":\(clip)", ":\(clip).prima"].contains(where: $0.hasSuffix) && ($0.hasPrefix("finita:") || $0.hasPrefix("fermata:"))
            }
            return outcome != nil
        }
        return outcome?.hasPrefix("finita:") == true
    }

    /// Manda al ponte dell'app (`GuideTestBridge`) un gesto di VoiceOver sull'elemento che ha il cursore.
    private func gesture(_ command: String) {
        note("GESTO", command)
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName("com.scabo.scabopdf.guida.ponte.\(command)" as CFString), nil, nil, true)
    }

    /// Come cominciano le note del documento della guida.
    private static let notes = ["Questa è la nota della prima sezione", "Con VoiceOver il gesto", "Per chi vede"]

    /// L'ultimo elemento raggiunto: come comincia ciò che VoiceOver ne dice (l'interfaccia delle prove ne dà i primi 64 caratteri), e
    /// l'istante della mossa.
    private var lastMove: (speech: String, at: Date) = ("", .distantPast)

    /// Un elemento avanti, annotato prima di farlo.
    @available(iOS 27.0, *)
    @discardableResult
    private func forward() -> String {
        note("GESTO", "avanti")
        let at = Date()
        let said = (try? XCUIDevice.shared.voiceOverService.moveForward().utterance) ?? ""
        note("VOCE", said)
        lastSpeech = said
        lastMove = (said, at)
        return said
    }

    /// Avanza finché VoiceOver dice un elemento che contiene una delle parole.
    @available(iOS 27.0, *)
    private func move(until words: [String], max: Int = 40) -> Bool {
        for _ in 0..<max {
            let said = forward()
            if words.contains(where: said.contains) { return true }
        }
        return false
    }

    /// Dove il passo chiede di ascoltare, la guida ha aspettato tutto il testo dell'ultimo elemento raggiunto? Di serie VoiceOver fa 17,7
    /// caratteri al secondo (misurato): a più di diciannove non può averlo letto. Poi la guida aspetta un secondo e mezzo che il volume torni.
    private func assertHadTimeToRead(_ app: XCUIApplication, before clip: String, saidAt: Date) {
        let start = String(lastMove.speech.prefix(40))
        let length = app.descendants(matching: .any).matching(NSPredicate(format: "label BEGINSWITH %@", start)).firstMatch.label.count
        let elapsed = saidAt.timeIntervalSince(lastMove.at)
        note("MISURA", "ascolto \(clip): \(length) caratteri, \(String(format: "%.1f", elapsed)) s")
        XCTAssertGreaterThan(length, 0, "l'elemento «\(start)»")
        XCTAssertGreaterThan(elapsed - 1.5, Double(length) / 19, "VoiceOver non ha potuto leggere tutti i \(length) caratteri prima di «\(clip)»")
    }

    /// La guida intera con VoiceOver vero, un gesto giusto per passo. Dopo ogni gesto la frase della guida deve arrivare, e arrivare in
    /// fondo: con la build 71 cinque conferme su undici partivano prima che VoiceOver dicesse il nuovo elemento, VoiceOver le tagliava
    /// e non si sentivano più (misura del giro, 15 dicembre 2026). I tempi si leggono dalla traccia dell'app (`guida_traccia.txt`) e
    /// dalle righe GESTO di questa prova. La voce finta e breve, salvo `TEST_RUNNER_SCABO_VOCE_VERA=1`: il cancello non la distingue
    /// da quella vera.
    func testGuide_voiceOver_everyConfirmationIsHeard() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let realVoice = ProcessInfo.processInfo.environment["SCABO_VOCE_VERA"] == "1"
        try setVoiceOver(false)
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia",
                                "-uiTestGuidePonte", "-uiTestGuideStartAfter", "10"]
        if !realVoice { app.launchArguments.append("-uiTestGuideVoceVeloce") }
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home")
        try setVoiceOver(true)
        note("MISURA", "voce \(realVoice ? "vera" : "finta")")

        /// Aspetta l'istruzione, la lascia finire, poi fa il gesto e aspetta la frase attesa. `listens`: il passo chiede di ascoltare.
        func step(_ instruction: String, after start: Int, listens: Bool = false, gesture make: () -> Bool, expected: String) -> Int? {
            guard let i = waitClip(app, instruction, after: start, timeout: 180) else {
                XCTFail("la guida non ha detto l'istruzione «\(instruction)»")
                return nil
            }
            heardToTheEnd(app, instruction, at: i)
            listen(for: 1)
            guard make() else { XCTFail("il gesto per «\(expected)» non è riuscito"); return i + 1 }
            guard let j = waitClip(app, expected, after: i + 1, timeout: 90) else {
                XCTFail("dopo il gesto giusto la guida non ha detto «\(expected)»")
                return i + 1
            }
            let saidAt = Date()
            XCTAssertTrue(heardToTheEnd(app, expected, at: j), "VoiceOver ha tagliato «\(expected)»")
            if listens { assertHadTimeToRead(app, before: expected, saidAt: saidAt) }
            return j + 1
        }

        var n: Int? = step("home.importa.istruzione", after: 0,
                           gesture: { move(until: ["Importa un documento"]) }, expected: "home.importa.conferma")
        // Tre elementi avanti, fino a un paragrafo di quasi quattrocento caratteri, che si deve sentire tutto (nel giro la durata dei
        // testi lunghi era misurata a metà, e il paragrafo veniva tagliato). Con `TEST_RUNNER_SCABO_TITOLO=1` due, fino a un titolo: per
        // confrontare i tempi con le misure fatte sulla build 71.
        let moves = ProcessInfo.processInfo.environment["SCABO_TITOLO"] == "1" ? 2 : 3
        n = n.flatMap { step("lettore.scorri.istruzione", after: $0, listens: true, gesture: {
            for i in 1...moves {
                forward()
                if i < moves { listen(for: 1.5) }
            }
            return true
        }, expected: "lettore.scorri.conferma") }
        n = n.flatMap { step("lettore.zeta.istruzione", after: $0, gesture: { gesture("scrub"); return true },
                             expected: "lettore.zeta.conferma") }
        n = n.flatMap { step("lettore.ritorno.istruzione", after: $0, gesture: { gesture("scrub"); return true },
                             expected: "lettore.ritorno.conferma") }
        n = n.flatMap { step("lettore.dimensione.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 2)
            guard move(until: ["Testo più grande"]) else { return false }
            listen(for: 1); gesture("attiva"); return true
        }, expected: "lettore.dimensione.conferma") }
        n = n.flatMap { step("lettore.segnalibro.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 2.5); gesture("azione-segnalibro"); return true
        }, expected: "lettore.segnalibro.finestra") }
        if let start = n {
            // La finestra del segnalibro: Conferma, e la frase della conferma.
            if move(until: ["Conferma"]) { listen(for: 1); gesture("attiva") }
            let confirm = app.navigationBars.buttons["Conferma"]
            var said = waitClip(app, "lettore.segnalibro.conferma", after: start, timeout: 12)
            if said == nil, confirm.exists {
                note("GESTO", "conferma-tocco"); confirm.tap()
                said = waitClip(app, "lettore.segnalibro.conferma", after: start, timeout: 30)
            }
            XCTAssertNotNil(said, "dopo «Conferma» la guida non ha detto «lettore.segnalibro.conferma»")
            if let said {
                XCTAssertTrue(heardToTheEnd(app, "lettore.segnalibro.conferma", at: said), "VoiceOver ha tagliato «lettore.segnalibro.conferma»")
            }
            n = (said ?? start) + 1   // l'istruzione dopo segue subito la conferma: si cerca da qui, non dal fondo della storia
        }
        n = n.flatMap { step("lettore.nota.istruzione", after: $0, listens: true, gesture: { move(until: Self.notes) },
                             expected: "lettore.nota.trovata") }
        n = n.flatMap { step("lettore.nota.trovata", after: max(0, $0 - 1), gesture: { gesture("azione-richiamo"); return true },
                             expected: "lettore.nota.conferma") }
        // Lo strofinamento porta il cursore su Indietro, il primo comando: si attiva lì (il ponte scrive su quale elemento agisce).
        n = n.flatMap { step("lettore.uscita.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 2.5); gesture("attiva"); return true
        }, expected: "lettore.uscita.conferma") }
        if let n { XCTAssertNotNil(waitClip(app, "fine.riepilogo", after: n, timeout: 60), "la guida arriva alla fine") }
        // Le scelte, e chi resta fermo sente il saluto.
        if n != nil, app.buttons["guida.scelte.chiudi"].waitForExistence(timeout: 120) {
            listen(for: 2)
            XCTAssertTrue(move(until: ["Chiudi la guida"]))
            listen(for: 1)
            gesture("attiva")
            let j = waitClip(app, "fine.saluto", after: n ?? 0, timeout: 30)
            XCTAssertNotNil(j, "il saluto")
            if let j { XCTAssertTrue(heardToTheEnd(app, "fine.saluto", at: j), "VoiceOver ha tagliato il saluto") }
            XCTAssertTrue(listen(for: 10) { self.history(app).last == "FINE" }, "la guida è finita")
        }
        let story = history(app)
        note("MISURA", "storia: \(story.joined(separator: " > "))")
        XCTAssertFalse(story.contains { $0.hasPrefix("imprevisto.") }, "nessun imprevisto coi gesti giusti")
        try setVoiceOver(false)
        report("tempi-guida-voiceover")
    }

    /// Chi conosce l'app non aspetta: fa il gesto mentre la guida lo sta ancora spiegando, qualche volta sbaglia, e agisce mentre la
    /// guida aspetta di parlare. Ogni risposta della guida deve arrivare in fondo lo stesso, e un'istruzione che non serve più non si
    /// ridice; quella delle note sì, perché spiega anche il loro suono (la voce finta dura quanto quella vera: le frasi lunghe si possono
    /// tagliare). Difetti trovati dalle revisioni del giro e dalla persona a caso di `GuideVoiceOverPlayTests`.
    func testGuide_voiceOver_aHurriedPersonLosesNothing() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        try setVoiceOver(false)
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia",
                                "-uiTestGuidePonte", "-uiTestGuideStartAfter", "10", "-uiTestGuideVoceVeloce", "-uiTestGuideVoceLenta"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home")
        try setVoiceOver(true)

        /// Un secondo e mezzo dopo l'inizio dell'istruzione, il gesto; poi la risposta, subito dopo il gesto e fino in fondo. `listens`: il
        /// passo chiede di ascoltare. `explains`: l'istruzione spiega anche altro, e prima della risposta torna.
        func hurry(_ instruction: String, after start: Int, listens: Bool = false, explains: Bool = false, gesture make: () -> Void,
                   answer: String) -> Int? {
            guard let i = waitClip(app, instruction, after: start, timeout: 180) else {
                XCTFail("la guida non ha detto «\(instruction)»")
                return nil
            }
            listen(for: 1.5)
            make()
            let done = history(app).count
            guard let j = waitClip(app, answer, after: i + 1, timeout: 90) else {
                XCTFail("dopo il gesto fatto durante l'istruzione la guida non ha detto «\(answer)»")
                return i + 1
            }
            let saidAt = Date()
            let between = history(app).prefix(j).dropFirst(done).filter { !$0.contains(":") }
            XCTAssertEqual(between, explains ? [instruction] : [], "ciò che la guida ha detto fra il gesto e «\(answer)»")
            XCTAssertTrue(heardToTheEnd(app, answer, at: j), "VoiceOver ha tagliato «\(answer)»")
            if listens { assertHadTimeToRead(app, before: answer, saidAt: saidAt) }
            return j + 1
        }

        var n: Int? = hurry("home.importa.istruzione", after: 0, gesture: { _ = move(until: ["Importa un documento"]) },
                            answer: "home.importa.conferma")
        n = n.flatMap { hurry("lettore.scorri.istruzione", after: $0, listens: true, gesture: {
            for _ in 1...2 { forward(); listen(for: 0.8) }
        }, answer: "lettore.scorri.conferma") }
        // Lo scrub riuscito al secondo tentativo, mentre la guida aspetta che il volume torni dopo il primo, che ha spostato il cursore.
        if let start = n, let i = waitClip(app, "lettore.zeta.istruzione", after: start, timeout: 180) {
            listen(for: 1.5)
            forward()
            listen(for: 2.8)
            gesture("scrub")
            let j = waitClip(app, "lettore.zeta.conferma", after: i + 1, timeout: 90)
            XCTAssertNotNil(j, "dopo il secondo tentativo la guida conferma")
            if let j { XCTAssertTrue(heardToTheEnd(app, "lettore.zeta.conferma", at: j), "VoiceOver ha tagliato la conferma") }
            n = j.map { $0 + 1 }
        } else {
            XCTFail("la guida non ha detto «lettore.zeta.istruzione»")
            n = nil
        }
        n = n.flatMap { hurry("lettore.ritorno.istruzione", after: $0, gesture: { gesture("scrub") }, answer: "lettore.ritorno.conferma") }
        n = n.flatMap { hurry("lettore.dimensione.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 1.5)
            _ = move(until: ["Testo più grande"])
            gesture("attiva")
        }, answer: "lettore.dimensione.conferma") }
        n = n.flatMap { hurry("lettore.segnalibro.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 1.5); gesture("azione-segnalibro")
        }, answer: "lettore.segnalibro.finestra") }
        if n != nil {
            // La finestra è appena spiegata: Conferma, attivata un secondo e mezzo dopo averla raggiunta.
            let start = history(app).count
            if move(until: ["Conferma"]) { listen(for: 1.5); gesture("attiva") }
            let j = waitClip(app, "lettore.segnalibro.conferma", after: start, timeout: 60)
            XCTAssertNotNil(j, "il segnalibro è salvato")
            if let j { XCTAssertTrue(heardToTheEnd(app, "lettore.segnalibro.conferma", at: j), "VoiceOver ha tagliato la conferma") }
            n = j.map { $0 + 1 }
        }
        n = n.flatMap { hurry("lettore.nota.istruzione", after: $0, listens: true, explains: true, gesture: {
            _ = move(until: Self.notes)
        }, answer: "lettore.nota.trovata") }
        if n != nil {
            let start = history(app).count
            gesture("azione-richiamo")
            let j = waitClip(app, "lettore.nota.conferma", after: start, timeout: 60)
            XCTAssertNotNil(j, "il salto al richiamo è confermato")
            if let j { XCTAssertTrue(heardToTheEnd(app, "lettore.nota.conferma", at: j), "VoiceOver ha tagliato la conferma") }
            n = j.map { $0 + 1 }
        }
        n = n.flatMap { hurry("lettore.uscita.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 1.5); gesture("attiva")
        }, answer: "lettore.uscita.conferma") }
        XCTAssertNotNil(n, "la guida arriva alla fine")
        note("MISURA", "storia: \(history(app).joined(separator: " > "))")
        try setVoiceOver(false)
        report("guida-voiceover-fretta")
    }

    /// Le finestre della guida e i ritorni, con VoiceOver vero: l'avvio dalla proposta, «Esci dalla guida» e «Continua la guida», l'app in
    /// secondo piano, la rotazione. Quando una finestra si chiude VoiceOver manda le sue notifiche in un ordine che le prove di unità
    /// possono solo copiare: qui si vede se la precedenza che la persona ha chiesto arriva davvero (la terza revisione del giro ha trovato
    /// che la chiusura, contata due volte, la toglieva).
    func testGuide_voiceOver_windowsAndReturns() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        try setVoiceOver(false)
        XCUIDevice.shared.orientation = .portrait
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideProposal", "-uiTestGuideTraccia",
                                "-uiTestGuidePonte", "-uiTestGuideVoceVeloce"]
        app.launch()
        XCTAssertTrue(app.buttons["guida.proposta.inizia"].waitForExistence(timeout: 30), "la proposta della guida")
        try setVoiceOver(true)

        /// La persona ha chiesto la voce da una finestra che si chiude: la guida dice `clip`, e per farlo ha zittito VoiceOver.
        func takesTheFloor(_ clip: String, after start: Int) -> Int? {
            guard let i = waitClip(app, clip, after: start, timeout: 60) else {
                XCTFail("chiusa la finestra la guida non ha detto «\(clip)»")
                return nil
            }
            XCTAssertTrue(history(app).prefix(i).dropFirst(start).contains("zittito:"), "«\(clip)» ha aspettato la coda di VoiceOver")
            XCTAssertTrue(heardToTheEnd(app, clip, at: i), "VoiceOver ha tagliato «\(clip)»")
            return i + 1
        }

        // 1. L'avvio dalla proposta.
        XCTAssertTrue(move(until: ["Inizia la guida"]), "il pulsante della proposta")
        listen(for: 1.5)
        gesture("attiva")
        var n = takesTheFloor("benvenuto.saluto", after: 0)
        // 2. Fino al documento aperto; poi, dai comandi, «Esci dalla guida» e «Continua la guida».
        if let start = n, let i = waitClip(app, "home.importa.istruzione", after: start, timeout: 120) {
            heardToTheEnd(app, "home.importa.istruzione", at: i)
            XCTAssertTrue(move(until: ["Importa un documento"]))
            n = waitClip(app, "lettore.scorri.istruzione", after: i, timeout: 120)
        }
        if let i = n {
            heardToTheEnd(app, "lettore.scorri.istruzione", at: i)
            gesture("scrub")
            listen(for: 3)
            XCTAssertTrue(move(until: ["Esci dalla guida"]), "il riquadro in fondo ai comandi")
            listen(for: 1.5)
            gesture("attiva")
            let cont = app.buttons["guida.uscita.continua"]
            XCTAssertTrue(cont.waitForExistence(timeout: 10), "la domanda d'uscita")
            let held = history(app).count
            listen(for: 5)
            XCTAssertEqual(history(app).count, held, "con la domanda aperta la guida tace, e non zittisce VoiceOver")
            XCTAssertTrue(move(until: ["Continua la guida"]))
            listen(for: 1.5)
            gesture("attiva")
            n = takesTheFloor("lettore.scorri.istruzione", after: held)
        }
        // 3. L'app in secondo piano, e il ritorno.
        if let start = n {
            XCUIDevice.shared.press(.home)
            listen(for: 3)
            app.activate()
            let i = waitClip(app, "imprevisto.ripresa", after: start, timeout: 60)
            XCTAssertNotNil(i, "al ritorno la guida riprende")
            if let i { XCTAssertTrue(heardToTheEnd(app, "imprevisto.ripresa", at: i), "VoiceOver ha tagliato la ripresa") }
        }
        // 4. La rotazione: la guida lo sa dalla scena.
        listen(for: 3)
        XCUIDevice.shared.orientation = .landscapeLeft
        listen(for: 10) { self.history(app).contains("girata:") }
        XCTAssertTrue(history(app).contains("girata:"), "l'interfaccia ha girato, e il cancello lo sa")
        listen(for: 3)
        note("MISURA", "storia: \(history(app).joined(separator: " > "))")
        try setVoiceOver(false)
        report("guida-voiceover-finestre")
    }

    /// Ciò che intanto non vale più non si dice, e ciò che serve adesso sì (la quarta revisione del giro), con VoiceOver vero. La guida è a metà
    /// e si riprende; poi un altro tocco su «Testo più grande» mentre la guida conferma il primo; la pausa col tocco magico e, da sé, la
    /// finestra del segnalibro («torna al testo con lo scrub» lì vuol dire Annulla); una nota superata in fretta, il tocco magico, e il
    /// ritorno sulla nota; la guida chiusa, e la persona subito altrove. La voce finta dura quanto quella vera.
    func testGuide_voiceOver_whatNoLongerHoldsIsNotSaid() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        try setVoiceOver(false)
        let first = XCUIApplication()
        first.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia", "-uiTestGuideVoceVeloce"]
        first.launch()
        XCTAssertNotNil(waitClip(first, "lettore.scorri.istruzione", after: 0, timeout: 90))
        listen(for: 1)
        first.swipeUp()
        XCTAssertNotNil(waitClip(first, "lettore.dimensione.istruzione", after: 0))
        first.terminate()

        let app = XCUIApplication()
        app.launchArguments = ["-uiTestGuideResume", "-uiTestGuideTraccia", "-uiTestGuidePonte", "-uiTestGuideVoceVeloce", "-uiTestGuideVoceLenta"]
        app.launch()
        XCTAssertTrue(app.buttons["guida.ripresa.riprendi"].waitForExistence(timeout: 30), "la domanda della ripresa")
        try setVoiceOver(true)

        /// La guida dice `clip` fino in fondo, dopo le prime `start` della storia; l'indice dopo. `without`: e prima di lei non dice questa.
        func says(_ clip: String, after start: Int, without useless: String? = nil, _ why: String) -> Int {
            guard let i = waitClip(app, clip, after: start, timeout: 120) else { XCTFail("\(why): manca «\(clip)»"); return start }
            if let useless {
                let before = history(app).prefix(i).dropFirst(start)
                XCTAssertFalse(before.contains { $0 == useless || $0 == useless + ".prima" }, "\(why): prima si è sentita «\(useless)»")
            }
            XCTAssertTrue(heardToTheEnd(app, clip, at: i), "\(why): «\(clip)» non è arrivata in fondo")
            return i + 1
        }
        func stopped(_ clip: String) -> Bool { history(app).last.map { $0.hasPrefix("fermata:\(clip)") } ?? false }

        // 1. «Riprendi».
        XCTAssertTrue(move(until: ["Riprendi la guida"]), "il pulsante della ripresa")
        listen(for: 1.5)
        gesture("attiva")
        var n = says("imprevisto.riaperta", after: 0, "la ripresa")
        // 2. La dimensione del testo, e un secondo tocco mentre la guida conferma.
        XCTAssertNotNil(waitClip(app, "lettore.dimensione.istruzione", after: n, timeout: 90))
        listen(for: 1.5)
        gesture("scrub")
        listen(for: 2)
        XCTAssertTrue(move(until: ["Testo più grande"]))
        listen(for: 1)
        gesture("attiva")
        let confirm = waitClip(app, "lettore.dimensione.conferma", after: n, timeout: 60)
        XCTAssertNotNil(confirm, "la dimensione è cambiata")
        listen(for: 1.5)
        gesture("attiva")
        if let confirm {
            XCTAssertTrue(heardToTheEnd(app, "lettore.dimensione.conferma", at: confirm), "il secondo tocco non ferma la conferma")
            n = confirm + 1
        }
        // 3. La pausa, e poi la finestra.
        XCTAssertNotNil(waitClip(app, "lettore.segnalibro.istruzione", after: n, timeout: 60))
        listen(for: 3)
        gesture("tocco-magico")
        XCTAssertTrue(listen(for: 5) { stopped("lettore.segnalibro.istruzione") }, "il tocco magico ferma la voce")
        gesture("scrub")
        listen(for: 2.5)
        n = history(app).count
        gesture("azione-segnalibro")
        n = says("lettore.segnalibro.finestra", after: n, without: "lettore.segnalibro.istruzione", "nella finestra del segnalibro")
        XCTAssertTrue(move(until: ["Conferma"]))
        listen(for: 1)
        gesture("attiva")
        n = says("lettore.segnalibro.conferma", after: n, "il segnalibro salvato")
        // 4. La nota superata, il tocco magico, il ritorno.
        n = says("lettore.nota.istruzione", after: n, "il passo delle note")
        XCTAssertTrue(move(until: Self.notes))
        forward()
        XCTAssertTrue(listen(for: 90) { self.history(app).contains("saltata:lettore.nota.trovata") }, "«questa è una nota» non si dice altrove")
        XCTAssertFalse(history(app).contains("lettore.nota.trovata"))
        n = history(app).count
        gesture("tocco-magico")
        n = says("lettore.nota.istruzione", after: n, without: "lettore.nota.trovata", "chi chiede di ripetere")
        note("GESTO", "indietro")
        lastSpeech = (try? XCUIDevice.shared.voiceOverService.moveBackward().utterance) ?? ""
        note("VOCE", lastSpeech)
        XCTAssertTrue(Self.notes.contains { lastSpeech.contains($0) }, "di nuovo sulla nota: «\(lastSpeech)»")
        n = says("lettore.nota.trovata", after: n, "il ritorno sulla nota")
        gesture("azione-richiamo")
        n = says("lettore.nota.conferma", after: n, "il salto al richiamo")
        // 5. L'uscita dal documento, le scelte, e la persona che va subito altrove: il saluto non la insegue.
        XCTAssertNotNil(waitClip(app, "lettore.uscita.istruzione", after: n, timeout: 60))
        listen(for: 1.5)
        gesture("scrub")
        listen(for: 2)
        gesture("attiva")
        n = says("lettore.uscita.conferma", after: n, "il ritorno alla Home")
        XCTAssertTrue(app.buttons["guida.scelte.chiudi"].waitForExistence(timeout: 120), "le scelte finali")
        listen(for: 2)
        XCTAssertTrue(move(until: ["Chiudi la guida"]))
        listen(for: 1)
        lastSpeech = ""
        gesture("attiva")
        listen(for: 6) { self.lastSpeech.contains("ScaboPDF") }
        forward()
        forward()
        XCTAssertTrue(listen(for: 20) { self.history(app).last == "FINE" }, "la guida è finita")
        XCTAssertFalse(history(app).contains("fine.saluto"), "senza inseguire la persona col saluto")
        note("MISURA", "storia: \(history(app).joined(separator: " > "))")
        try setVoiceOver(false)
        report("guida-voiceover-non-vale-piu")
    }

    /// Chi ci ripensa dopo uno scrub, chi fa il gesto mentre la guida lo sta ancora chiedendo, chi scrive il nome del segnalibro, chi annulla
    /// (dalla quinta revisione del giro).
    func testGuide_voiceOver_secondThoughtsAndTyping() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        try setVoiceOver(false)
        let first = XCUIApplication()
        first.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia",
                                  "-uiTestGuideStartAfter", "6", "-uiTestGuideVoceVeloce"]
        first.launch()
        XCTAssertTrue(first.waitForScreen("ScaboPDF", timeout: 30), "la Home")
        try setVoiceOver(true)
        XCTAssertNotNil(waitClip(first, "home.importa.istruzione", after: 0, timeout: 120))
        XCTAssertTrue(move(until: ["Importa un documento"]))
        XCTAssertNotNil(waitClip(first, "lettore.scorri.istruzione", after: 0, timeout: 120))
        listen(for: 2)
        forward()
        forward()
        XCTAssertNotNil(waitClip(first, "lettore.zeta.istruzione", after: 0, timeout: 90))
        first.terminate()

        let app = XCUIApplication()
        app.launchArguments = ["-uiTestGuideResume", "-uiTestGuideTraccia", "-uiTestGuidePonte", "-uiTestGuideVoceVeloce", "-uiTestGuideVoceLenta"]
        app.launch()
        XCTAssertTrue(app.buttons["guida.ripresa.riprendi"].waitForExistence(timeout: 30), "la domanda della ripresa")
        listen(for: 2)
        XCTAssertTrue(move(until: ["Riprendi la guida"]), "il pulsante della ripresa")
        listen(for: 1.5)
        gesture("attiva")

        /// La guida dice `clip` fino in fondo, e prima, dalla frase `start`, non dice `useless`; l'indice dopo.
        func says(_ clip: String, after start: Int, without useless: String? = nil, _ why: String) -> Int {
            guard let i = waitClip(app, clip, after: start, timeout: 120) else { XCTFail("\(why): manca «\(clip)»"); return start }
            let before = history(app).prefix(i).dropFirst(start)
            if let useless { XCTAssertFalse(before.contains { $0 == useless || $0 == useless + ".prima" }, "\(why): prima si è sentita «\(useless)»") }
            XCTAssertTrue(heardToTheEnd(app, clip, at: i), "\(why): «\(clip)» non è arrivata in fondo")
            return i + 1
        }

        // 1. Due scrub di seguito: la conferma dice dove la persona è.
        XCTAssertNotNil(waitClip(app, "lettore.zeta.istruzione", after: 0, timeout: 120))
        listen(for: 2)
        var n = history(app).count
        gesture("scrub")
        listen(for: 1.6)
        gesture("scrub")
        n = says("lettore.ritorno.conferma", after: n, without: "lettore.zeta.conferma", "lo scrub ripensato")
        // 2. La dimensione del testo, poi lo scrub mentre la guida dice ancora «torna al testo»: torna il promemoria, che parte dal testo.
        XCTAssertNotNil(waitClip(app, "lettore.dimensione.istruzione", after: n, timeout: 60))
        listen(for: 1.5)
        gesture("scrub")
        listen(for: 2)
        XCTAssertTrue(move(until: ["Testo più grande"]))
        listen(for: 1)
        gesture("attiva")
        n = says("lettore.dimensione.conferma", after: n, "la dimensione è cambiata")
        XCTAssertNotNil(waitClip(app, "lettore.segnalibro.istruzione", after: n, timeout: 60))
        listen(for: 3)
        n = history(app).count
        gesture("scrub")
        n = says("lettore.segnalibro.promemoria", after: n, without: "lettore.segnalibro.istruzione", "chi è già nel testo")
        // 3. Il nome del segnalibro: mentre VoiceOver dice i tasti la guida tace, anche se la sua frase era stata interrotta.
        gesture("azione-segnalibro")
        XCTAssertNotNil(waitClip(app, "lettore.segnalibro.finestra", after: n, timeout: 60))
        listen(for: 1.5)
        XCTAssertTrue(move(until: ["ampo di testo"]), "il campo del nome, dopo la sua etichetta")
        listen(for: 1)
        gesture("attiva")
        XCTAssertTrue(listen(for: 10) { app.keyboards.firstMatch.exists }, "il campo è in modifica")
        n = history(app).count
        for letter in ["m", "u", "l"] {
            note("GESTO", "scrive")
            app.typeText(letter)
            listen(for: 3)
        }
        if app.keys["a"].exists {
            note("GESTO", "dito su un tasto")
            app.keys["a"].tap()
            listen(for: 9)
        } else {
            note("MISURA", "la tastiera sullo schermo non c'è")
        }
        XCTAssertEqual(history(app).count, n, "la guida ha parlato a chi stava scrivendo: \(history(app).suffix(3))")
        // Di nuovo sul campo, senza scrivere: la guida parla.
        note("GESTO", "dito sul campo")
        app.textFields.firstMatch.tap()
        n = says("lettore.segnalibro.finestra", after: n, "chi ha smesso di scrivere")
        // 4. Annulla: lo dice la spiegazione dell'errore, e niente prima.
        for _ in 0..<12 where !lastSpeech.contains("Annulla") {
            note("GESTO", "indietro")
            lastSpeech = (try? XCUIDevice.shared.voiceOverService.moveBackward().utterance) ?? ""
            note("VOCE", lastSpeech)
        }
        XCTAssertTrue(lastSpeech.contains("Annulla"), "«\(lastSpeech)»")
        n = history(app).count
        gesture("attiva")
        n = says("lettore.segnalibro.annullato", after: n, without: "lettore.segnalibro.istruzione", "la finestra chiusa senza salvare")
        note("MISURA", "storia: \(history(app).joined(separator: " > "))")
        app.terminate()
        try setVoiceOver(false)
        report("guida-voiceover-ripensamenti")
    }
}
