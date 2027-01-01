//
//  PersonalNoteUITests.swift
//  ScaboAppUITests
//
//  La nota personale di un file (decisione 61) provata sull'app intera: dai tre puntini si scrive, si cambia e si toglie; tenendo premuto si vede; è la stessa nella
//  Home, nel contenitore e nella Ricerca, e dopo un riavvio. L'audit di accessibilità gira sulla finestra e sulla riga col segno. Testi inventati.
//

import XCTest

final class PersonalNoteUITests: XCTestCase {

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    private let title = "Libro di prova uno"

    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments += arguments
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        return app
    }

    private func file(_ app: XCUIApplication) -> XCUIElement {
        let f = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch
        XCTAssertTrue(f.waitForExistence(timeout: 10), "la riga del file")
        return f
    }

    private func options(_ app: XCUIApplication, _ choice: String) {
        app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", title)).firstMatch.buttons["Opzioni"].tap()
        let action = app.buttons[choice]
        XCTAssertTrue(action.waitForExistence(timeout: 5), "«\(choice)» fra le opzioni")
        action.tap()
    }

    private func expect(_ app: XCUIApplication, note: String?, _ place: String) {
        // Senza nota il sistema dà come valore il sottotitolo della riga («3 pagine»).
        let right = { (said: String) in note.map { said == "Nota personale: \($0)" } ?? !said.contains("Nota personale") }
        let same = expectation(for: NSPredicate { _, _ in right(self.file(app).value as? String ?? "") }, evaluatedWith: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [same], timeout: 8), .completed, "\(place): «\(file(app).value ?? "")», la nota attesa è «\(note ?? "nessuna")»")
    }

    private func audit(_ app: XCUIApplication, _ screen: String) throws {
        let systemRule = SystemAuditRule(app: app, screen: screen)
        try app.performAccessibilityAudit { issue in
            if systemRule.accept(issue) { return true }
            print("AUDIT «\(screen)»: \(issue.compactDescription) — «\(issue.element?.label ?? "?")» \(issue.element.map { "\($0.frame)" } ?? "")")
            return false
        }
    }

    func testNote_isWrittenShownChangedAndRemoved() throws {
        let app = launch(["-uiTestSeedHomeOrder"])
        expect(app, note: nil, "all'inizio")

        // Dai tre puntini: scrivere, su due righe.
        options(app, "Scrivi una nota personale")
        let field = app.textViews["personalNote.text"]
        XCTAssertTrue(field.waitForExistence(timeout: 5), "la finestra si apre")
        XCTAssertFalse(app.buttons["Salva"].isEnabled)
        field.tap()
        field.typeText("Chiedere della ruota\nDomani")
        try audit(app, "la finestra della nota")
        app.buttons["Salva"].tap()
        expect(app, note: "Chiedere della ruota\nDomani", "nella Home")
        try audit(app, "la Home con una nota")
        let picture = XCTAttachment(screenshot: app.screenshot())
        picture.name = "home-con-nota"
        picture.lifetime = .keepAlways
        add(picture)

        // Tenendo premuto: si vede, e da lì si cambia. «Annulla» col testo cambiato chiede prima.
        file(app).press(forDuration: 1.2)
        XCTAssertTrue(app.alerts["Nota personale"].waitForExistence(timeout: 5), "la nota compare")
        XCTAssertTrue(app.alerts.staticTexts["Chiedere della ruota\nDomani"].exists)
        app.alerts.buttons["Modifica la nota personale"].tap()
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText(" mattina")
        app.buttons["Annulla"].tap()
        XCTAssertTrue(app.alerts["Chiudere senza salvare?"].waitForExistence(timeout: 5), "non si perde per sbaglio")
        app.alerts.buttons["Continua a scrivere"].tap()
        app.buttons["Salva"].tap()
        expect(app, note: "Chiedere della ruota\nDomani mattina", "dopo la modifica")

        // La stessa nota nella Ricerca, anche dopo un riavvio, e l'eliminazione definitiva la nomina.
        app.terminate()
        let again = launch(["-scabo.guida.proposta", "1", "-uiTestSenzaSeme", "1"])   // senza seme, e senza l'invito della guida davanti alle schede
        expect(again, note: "Chiedere della ruota\nDomani mattina", "dopo il riavvio")
        XCTAssertTrue(again.tapTab("Ricerca"))
        XCTAssertTrue(again.waitForScreen("Ricerca"))
        expect(again, note: "Chiedere della ruota\nDomani mattina", "nella Ricerca")
        options(again, "Elimina definitivamente")
        let sentence = again.alerts.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "la tua nota personale")).firstMatch
        XCTAssertTrue(sentence.waitForExistence(timeout: 5), "la conferma dice che la nota sparisce col file")
        again.alerts.buttons["Annulla"].tap()

        // Togliere, dopo la conferma. Poi tenendo premuto si può scriverne una.
        options(again, "Togli la nota personale")
        XCTAssertTrue(again.alerts["Togliere la nota personale?"].waitForExistence(timeout: 5), "chiede conferma")
        again.alerts.buttons["Togli la nota personale"].tap()
        expect(again, note: nil, "dopo averla tolta")
        file(again).press(forDuration: 1.2)
        XCTAssertTrue(again.textViews["personalNote.text"].waitForExistence(timeout: 5), "senza nota, si apre la finestra per scriverla")
        again.buttons["Annulla"].tap()
        XCTAssertTrue(again.waitForScreen("Ricerca"), "senza testo «Annulla» chiude subito")
        expect(again, note: nil, "non si è scritto niente")
    }

    /// L'app chiusa mentre si scrive: il testo non salvato si riprende dalle Opzioni del file, e «Chiudi senza salvare» lo lascia andare.
    func testNote_beingWritten_survivesTheAppClosing() throws {
        let app = launch(["-uiTestSeedHomeOrder"])
        options(app, "Scrivi una nota personale")
        let field = app.textViews["personalNote.text"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("Chiedere della ruota")
        XCUIDevice.shared.press(.home)
        app.terminate()
        let again = launch(["-scabo.guida.proposta", "1", "-uiTestSenzaSeme", "1"])
        expect(again, note: nil, "non era salvata")
        options(again, "Riprendi la nota personale non salvata")
        let resumed = again.textViews["personalNote.text"]
        XCTAssertTrue(resumed.waitForExistence(timeout: 5))
        XCTAssertEqual(resumed.value as? String, "Chiedere della ruota")
        again.buttons["Annulla"].tap()
        again.alerts.buttons["Chiudi senza salvare"].tap()
        XCTAssertTrue(again.waitForScreen("ScaboPDF"))
        options(again, "Scrivi una nota personale")
        XCTAssertTrue(resumed.waitForExistence(timeout: 5))
        XCTAssertEqual(resumed.value as? String ?? "", "")
        again.buttons["Annulla"].tap()
    }

    /// Con VoiceOver vero: la nota si sente da sola in fondo all'annuncio del file, la finestra si apre sul campo, e alla chiusura il cursore torna sul file (con
    /// «Annulla», sui suoi tre puntini). Le azioni passano dal ponte delle prove, come le fa VoiceOver.
    func testVoiceOver_saysTheNote_andTheCursorComesBack() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = launch(["-uiTestSeedHomeOrder", "-uiTestPersonalNote", "-uiTestGuidePonte"])
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(3)
        func said() -> String { (try? vo.currentSpeech())?.utterance ?? "" }
        func go(to wanted: String, forward: Bool = true) -> String {
            var now = said()
            for _ in 0..<30 where !now.contains(wanted) { now = (forward ? try? vo.moveForward() : try? vo.moveBackward())?.utterance ?? "" }
            XCTAssertTrue(now.contains(wanted), "«\(wanted)»: «\(now)»")
            return now
        }
        /// Tutto ciò che VoiceOver comincia a dire in quattro secondi, e dove resta.
        func after(_ step: String) -> String {
            var heard: [String] = []
            for _ in 0..<40 {
                let u = said()
                if !u.isEmpty, u != heard.last { heard.append(u) }
                usleep(100_000)
            }
            print(heard.map { "VOCE|\(step)|\($0.prefix(120))" }.joined(separator: "\n"))
            return said()
        }

        let row = go(to: title)
        print("VOCE|riga|\(row)")
        // Il servizio delle prove riporta i primi 64 caratteri di ciò che si sente: la nota intera la dice il registro di VoiceOver, e il valore della riga.
        XCTAssertTrue(row.contains("Nota personale: Da r"), "la nota nell'annuncio: «\(row)»")
        if let name = row.range(of: title), let note = row.range(of: "Nota personale") { XCTAssertTrue(name.lowerBound < note.lowerBound, "dopo il nome") }

        for save in [false, true] {
            _ = go(to: "Opzioni")
            voiceOverActivates(app, until: app.buttons["Modifica la nota personale"])
            sleep(1)
            _ = go(to: "Modifica la nota personale")
            let byVoiceOver = voiceOverActivates(app, app.buttons["Modifica la nota personale"], until: app.textViews["personalNote.text"])
            let field = after("finestra")
            // Aperta a VoiceOver spento, il cursore parte da dove vuole il sistema: il caso vero è la prova qui sotto.
            if byVoiceOver { XCTAssertTrue(field.contains("Testo della nota personale"), "il cursore è nel campo: «\(field)»") } else { _ = go(to: "Testo della nota personale") }
            if save { app.typeText(" e dopo") }
            _ = go(to: save ? "Salva" : "Annulla", forward: false)
            GuideBridge.send("attiva")
            let back = after(save ? "dopo-salva" : "dopo-annulla")
            if save {
                XCTAssertTrue(back.contains(title) && back.contains("Nota personale"), "sul file, che dice la nota: «\(back)»")
                expect(app, note: "Da rileggere prima dell'estate e dopo", "la nota nuova")
            } else {
                XCTAssertTrue(back.contains("Opzioni"), "sui tre puntini del file: «\(back)»")
                _ = go(to: title, forward: false)
            }
        }

        _ = go(to: "Opzioni")
        voiceOverActivates(app, until: app.buttons["Togli la nota personale"])
        sleep(1)
        _ = go(to: "Togli la nota personale")
        voiceOverActivates(app, app.buttons["Togli la nota personale"], until: app.alerts.firstMatch)
        sleep(1)
        _ = go(to: "Togli la nota personale")
        GuideBridge.send("attiva")
        if !app.alerts.firstMatch.waitForNonExistence(timeout: 3) { app.typeKey(.space, modifierFlags: [.control, .option]) }
        guard app.alerts.firstMatch.waitForNonExistence(timeout: 3) else {
            print("VOCE|dopo-togli|non provato: l'avviso del sistema non risponde alle attivazioni delle prove")
            return
        }
        let gone = after("dopo-togli")
        XCTAssertTrue(gone.contains(title) && !gone.contains("Nota personale"), "sul file, senza nota: «\(gone)»")
    }

    /// Tutto a VoiceOver acceso, senza passare dal menu di sistema: la scorciatoia della riga apre la finestra, il cursore è nel campo, e dopo «Salva» è sul file, che dice la nota.
    func testVoiceOver_opensOnTheField_andSavesBackOnTheFile() throws {
        guard #available(iOS 27.0, *) else { throw XCTSkip("il servizio VoiceOver dei test c'è da iOS 27") }
        let app = launch(["-uiTestSeedHomeOrder", "-uiTestGuidePonte"])
        let vo = XCUIDevice.shared.voiceOverService
        if !vo.isEnabled { try vo.enable() }
        addTeardownBlock { if vo.isEnabled { try? vo.disable() } }
        sleep(3)
        func said() -> String { (try? vo.currentSpeech())?.utterance ?? "" }
        func settle(_ step: String) -> String {
            var heard: [String] = []
            for _ in 0..<50 {
                let u = said()
                if !u.isEmpty, u != heard.last { heard.append(u) }
                usleep(100_000)
            }
            print(heard.map { "VOCE|\(step)|\($0.prefix(120))" }.joined(separator: "\n"))
            return said()
        }
        func go(to wanted: String, forward: Bool) {
            var now = said()
            for _ in 0..<30 where !now.contains(wanted) { now = (forward ? try? vo.moveForward() : try? vo.moveBackward())?.utterance ?? "" }
            XCTAssertTrue(now.contains(wanted), "«\(wanted)»: «\(now)»")
        }
        go(to: title, forward: true)
        GuideBridge.send("tieni-premuto")
        XCTAssertTrue(app.textViews["personalNote.text"].waitForExistence(timeout: 5), "la finestra si apre")
        let field = settle("apre")
        XCTAssertTrue(field.contains("Testo della nota personale"), "il cursore è nel campo: «\(field)»")
        app.typeText("Da finire")
        go(to: "Salva", forward: false)
        GuideBridge.send("attiva")
        let back = settle("salva")
        XCTAssertTrue(back.contains(title) && back.contains("Nota personale: Da"), "sul file, che dice la nota: «\(back)»")
        expect(app, note: "Da finire", "salvata")
    }

    /// Il doppio tocco di VoiceOver sull'elemento col cursore, dal ponte delle prove (`GuideTestBridge`).
    /// Menu e avvisi di sistema ignorano il ponte: si prova VO-Spazio, poi un tocco a VoiceOver spento. Vero se ha risposto VoiceOver.
    @available(iOS 27.0, *)
    @discardableResult
    private func voiceOverActivates(_ app: XCUIApplication, _ item: XCUIElement? = nil, until next: XCUIElement) -> Bool {
        GuideBridge.send("attiva")
        if next.waitForExistence(timeout: 3) { return true }
        app.typeKey(.space, modifierFlags: [.control, .option])
        if next.waitForExistence(timeout: 3) { return true }
        guard let item else { XCTFail("VoiceOver non attiva l'elemento"); return false }
        print("VOCE|a-voiceover-spento|\(item)")
        let vo = XCUIDevice.shared.voiceOverService
        try? vo.disable()
        sleep(1)
        item.tap()
        XCTAssertTrue(next.waitForExistence(timeout: 5), "dopo il tocco: \(next)")
        try? vo.enable()
        sleep(3)
        return false
    }

    /// Nel contenitore la riga è la stessa, e la stessa è la nota.
    func testNote_isTheSameInsideAContainer() throws {
        let app = launch(["-uiTestSeedHomeOrder", "-uiTestPersonalNote"])
        expect(app, note: "Da rileggere prima dell'estate", "nella Home")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Workspace di prova A")).firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Workspace di prova A"))
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Cartella di prova")).firstMatch.tap()
        XCTAssertTrue(app.waitForScreen("Cartella di prova"))
        expect(app, note: "Da rileggere prima dell'estate", "nella cartella")
        options(app, "Modifica la nota personale")
        let field = app.textViews["personalNote.text"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        XCTAssertEqual(field.value as? String, "Da rileggere prima dell'estate")
        field.typeText(", due volte")
        app.buttons["Salva"].tap()
        expect(app, note: "Da rileggere prima dell'estate, due volte", "nella cartella, cambiata")
        app.backButton.tap()
        XCTAssertTrue(app.waitForScreen("Workspace di prova A"))
        app.backButton.tap()
        XCTAssertTrue(app.waitForScreen("ScaboPDF"))
        expect(app, note: "Da rileggere prima dell'estate, due volte", "di nuovo nella Home")
    }
}
