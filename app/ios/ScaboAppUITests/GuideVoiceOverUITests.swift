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

    // MARK: - I tempi fra il gesto giusto e la frase della guida, in ogni passo

    /// La storia delle frasi dette (l'identificatore della finestra, con `-uiTestGuideTraccia`).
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

    /// La frase all'indice `j` della storia si è fermata prima della fine: VoiceOver l'ha tagliata.
    private func wasCut(_ app: XCUIApplication, _ clip: String, at j: Int) -> Bool {
        history(app).dropFirst(j + 1).contains { $0 == "fermata:\(clip)" || $0 == "fermata:\(clip).prima" }
    }

    /// Le durate vere dei file audio, dal manifesto (solo con la voce vera): il percorso arriva da `TEST_RUNNER_SCABO_MANIFESTO`.
    private lazy var durations: [String: Double] = {
        guard let path = ProcessInfo.processInfo.environment["SCABO_MANIFESTO"],
              let data = FileManager.default.contents(atPath: path),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let voci = json["voci"] as? [String: [String: Any]] else { return [:] }
        return voci.compactMapValues { ($0["durataMs"] as? Int).map { Double($0) / 1000 } }
    }()

    /// Quanto dura la frase: la voce finta e veloce al più un secondo e mezzo; la voce vera secondo il manifesto.
    private func length(of clip: String, fastVoice: Bool) -> TimeInterval {
        guard !fastVoice else { return 1.6 }
        for slug in ["ipad-vo", "iphone-vo", "ios-vo", "ipad", "iphone", "ios", "tutti-vo", "tutti"] {
            if let d = durations["\(clip)__\(slug).m4a"] { return d }
        }
        return 12
    }

    /// Manda al ponte dell'app (`GuideTestBridge`) un gesto di VoiceOver sull'elemento che ha il cursore.
    private func gesture(_ command: String) {
        note("GESTO", command)
        CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                             CFNotificationName("com.scabo.scabopdf.guida.ponte.\(command)" as CFString), nil, nil, true)
    }

    /// Avanza finché VoiceOver dice un elemento che contiene una delle parole; la mossa decisiva è annotata prima di farla.
    @available(iOS 27.0, *)
    private func move(until words: [String], max: Int = 40) -> Bool {
        let vo = XCUIDevice.shared.voiceOverService
        for _ in 0..<max {
            note("GESTO", "avanti")
            let said = (try? vo.moveForward().utterance) ?? ""
            note("VOCE", said)
            lastSpeech = said
            if words.contains(where: { said.contains($0) }) { return true }
        }
        return false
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

        /// Aspetta l'istruzione, la lascia finire, poi fa il gesto e aspetta la frase attesa.
        func step(_ instruction: String, after start: Int, gesture make: () -> Bool, expected: String) -> Int? {
            guard let i = waitClip(app, instruction, after: start, timeout: 180) else {
                XCTFail("la guida non ha detto l'istruzione «\(instruction)»")
                return nil
            }
            listen(for: length(of: instruction, fastVoice: !realVoice) + 1.0)
            guard make() else { XCTFail("il gesto per «\(expected)» non è riuscito"); return i + 1 }
            guard let j = waitClip(app, expected, after: i + 1, timeout: 90) else {
                XCTFail("dopo il gesto giusto la guida non ha detto «\(expected)»")
                return i + 1
            }
            listen(for: length(of: expected, fastVoice: !realVoice) + 1.5)   // e intanto: VoiceOver parla sopra?
            assertHeard(expected, after: j)
            return j + 1
        }

        /// La frase è arrivata in fondo: VoiceOver non l'ha tagliata.
        func assertHeard(_ clip: String, after j: Int) {
            XCTAssertFalse(wasCut(app, clip, at: j), "VoiceOver ha tagliato «\(clip)»")
        }

        var n: Int? = step("home.importa.istruzione", after: 0,
                           gesture: { move(until: ["Importa un documento"]) }, expected: "home.importa.conferma")
        // Due elementi avanti, fino a un titolo; con `TEST_RUNNER_SCABO_PARAGRAFO=1` tre, fino a un paragrafo ascoltato per intero: il
        // cancello ne misura la velocità di VoiceOver, e nei passi dopo aspetta meno.
        let moves = ProcessInfo.processInfo.environment["SCABO_PARAGRAFO"] == "1" ? 3 : 2
        n = n.flatMap { step("lettore.scorri.istruzione", after: $0, gesture: {
            let vo = XCUIDevice.shared.voiceOverService
            for i in 1...moves {
                note("GESTO", "avanti"); note("VOCE", (try? vo.moveForward().utterance) ?? "")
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
            listen(for: length(of: "lettore.segnalibro.conferma", fastVoice: !realVoice) + 1.5)
            if let said { assertHeard("lettore.segnalibro.conferma", after: said) }
            n = (said ?? start) + 1   // l'istruzione dopo segue subito la conferma: si cerca da qui, non dal fondo della storia
        }
        n = n.flatMap { step("lettore.nota.istruzione", after: $0, gesture: {
            move(until: ["Questa è la nota della prima sezione", "Con VoiceOver il gesto", "Per chi vede"])
        }, expected: "lettore.nota.trovata") }
        n = n.flatMap { step("lettore.nota.trovata", after: max(0, $0 - 1), gesture: { gesture("azione-richiamo"); return true },
                             expected: "lettore.nota.conferma") }
        // Lo strofinamento porta il cursore su Indietro, il primo comando: si attiva lì (il ponte scrive su quale elemento agisce).
        n = n.flatMap { step("lettore.uscita.istruzione", after: $0, gesture: {
            gesture("scrub"); listen(for: 2.5); gesture("attiva"); return true
        }, expected: "lettore.uscita.conferma") }
        if let n { XCTAssertNotNil(waitClip(app, "fine.riepilogo", after: n, timeout: 60), "la guida arriva alla fine") }
        let story = history(app)
        note("MISURA", "storia: \(story.joined(separator: " > "))")
        XCTAssertFalse(story.contains { $0.hasPrefix("imprevisto.") }, "nessun imprevisto coi gesti giusti")
        try setVoiceOver(false)
        report("tempi-guida-voiceover")
    }

    /// Chi conosce l'app non aspetta: fa il gesto mentre la guida lo sta ancora spiegando, qualche volta sbaglia, e agisce mentre la
    /// guida aspetta di parlare. Ogni risposta della guida deve arrivare in fondo lo stesso, e un'istruzione ormai superata non si
    /// ridice (la voce finta dura quanto quella vera: le frasi lunghe si possono tagliare). Difetti trovati dalla prima revisione del
    /// giro e dalla persona a caso di `GuideVoiceOverPlayTests`.
    func testGuide_voiceOver_aHurriedPersonLosesNothing() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        try setVoiceOver(false)
        let app = XCUIApplication()
        app.launchArguments += ["-uiTestSeedHomeOrder", "-uiTestGuideReset", "-uiTestGuideStart", "-uiTestGuideTraccia",
                                "-uiTestGuidePonte", "-uiTestGuideStartAfter", "10", "-uiTestGuideVoceVeloce", "-uiTestGuideVoceLenta"]
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home")
        try setVoiceOver(true)
        let vo = XCUIDevice.shared.voiceOverService

        /// Un secondo e mezzo dopo l'inizio dell'istruzione, il gesto; poi la risposta, subito dopo il gesto (senza ridire
        /// l'istruzione) e fino in fondo: la frase che la segue comincia solo quando è finita.
        func hurry(_ instruction: String, after start: Int, gesture make: () -> Void, answer: String) -> Int? {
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
            let between = history(app).prefix(j).dropFirst(done).filter { !$0.hasPrefix("fermata:") }
            XCTAssertTrue(between.isEmpty, "fra il gesto e «\(answer)» la guida ha detto \(between)")
            listen(for: 60) { self.history(app).count > j + 1 }
            XCTAssertFalse(wasCut(app, answer, at: j), "VoiceOver ha tagliato «\(answer)»")
            XCTAssertGreaterThan(history(app).count, j + 1, "dopo «\(answer)» la guida va avanti")
            return j + 1
        }

        var n: Int? = hurry("home.importa.istruzione", after: 0, gesture: { _ = move(until: ["Importa un documento"]) },
                            answer: "home.importa.conferma")
        n = n.flatMap { hurry("lettore.scorri.istruzione", after: $0, gesture: {
            for _ in 1...2 { note("GESTO", "avanti"); note("VOCE", (try? vo.moveForward().utterance) ?? ""); listen(for: 0.8) }
        }, answer: "lettore.scorri.conferma") }
        // Lo scrub riuscito al secondo tentativo, mentre la guida aspetta che il volume torni dopo il primo, che ha spostato il cursore.
        if let start = n, let i = waitClip(app, "lettore.zeta.istruzione", after: start, timeout: 180) {
            listen(for: 1.5)
            note("GESTO", "avanti"); note("VOCE", (try? vo.moveForward().utterance) ?? "")
            listen(for: 2.8)
            gesture("scrub")
            let j = waitClip(app, "lettore.zeta.conferma", after: i + 1, timeout: 90)
            XCTAssertNotNil(j, "dopo il secondo tentativo la guida conferma")
            if let j {
                listen(for: 60) { self.history(app).count > j + 1 }
                XCTAssertFalse(wasCut(app, "lettore.zeta.conferma", at: j), "VoiceOver ha tagliato la conferma")
            }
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
            if let j {
                listen(for: 60) { self.history(app).count > j + 1 }
                XCTAssertFalse(wasCut(app, "lettore.segnalibro.conferma", at: j), "VoiceOver ha tagliato la conferma")
            }
            n = j.map { $0 + 1 }
        }
        n = n.flatMap { hurry("lettore.nota.istruzione", after: $0, gesture: {
            _ = move(until: ["Questa è la nota della prima sezione", "Con VoiceOver il gesto", "Per chi vede"])
        }, answer: "lettore.nota.trovata") }
        if n != nil {
            let start = history(app).count
            gesture("azione-richiamo")
            let j = waitClip(app, "lettore.nota.conferma", after: max(0, start - 1), timeout: 60)
            XCTAssertNotNil(j, "il salto al richiamo è confermato")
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

}
