//
//  AtmospherePhotoUITests.swift
//  ScaboAppUITests
//
//  Il giro fotografico dell'aspetto (decisione 48), A RICHIESTA: la Home, la lettura e le Impostazioni in ogni tema, per confrontare
//  prima e dopo e per guardare le schermate senza toccarle. Non giudica niente: le fotografie restano fra gli allegati della prova
//  (`xcrun xcresulttool export attachments`). Si lancia con `TEST_RUNNER_SCABO_FOTO=<elenco>` davanti a xcodebuild, dove l'elenco è
//  «temi», «scelte», «schermate» o più d'uno separati da virgole. Il chiaro e lo scuro del sistema li mette chi lancia
//  (`xcrun simctl ui <apparecchio> appearance dark`) e li dice con `TEST_RUNNER_SCABO_FOTO_STILE`: cambiati da dentro la prova non
//  arrivavano all'app.
//
//  Il tema e le scelte passano dagli argomenti di lancio, che per le preferenze valgono più di ciò che è memorizzato: niente di ciò che
//  si fotografa resta alle prove che seguono.
//

import XCTest

final class AtmospherePhotoUITests: XCTestCase {

    private var requested: Set<String> {
        Set((ProcessInfo.processInfo.environment["SCABO_FOTO"] ?? "").split(separator: ",").map(String.init))
    }

    private func shot(_ name: String) {
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private struct Look {
        let name: String
        var arguments: [String] = []
    }

    /// «scuro» o «chiaro»: com'è il sistema adesso, per i nomi delle fotografie.
    private var style: String { ProcessInfo.processInfo.environment["SCABO_FOTO_STILE"] ?? "chiaro" }

    private func preset(_ p: String) -> [String] {
        ["-@scabopdf/reading/appearanceSource", "appTheme", "-@scabopdf/reading/preset", p]
    }

    /// `TEST_RUNNER_SCABO_FOTO_ATMOSFERA`: «elettrico» o «ambra»; senza, quella di serie.
    private var atmosphere: [String] {
        ProcessInfo.processInfo.environment["SCABO_FOTO_ATMOSFERA"].map { ["-@scabopdf/appearance/atmosphere", $0] } ?? []
    }

    private func launch(_ look: Look, seed: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = [seed, "-scabo.guida.proposta", "1"] + atmosphere + look.arguments
        app.launch()
        XCTAssertTrue(app.waitForScreen("ScaboPDF", timeout: 30), "la Home compare")
        return app
    }

    private func photographHome(_ look: Look) {
        _ = launch(look, seed: "-uiTestSeedHomeOrder")
        sleep(3)   // la decorazione si disegna fuori dal filo principale e affiora piano
        shot("home_\(look.name)")
    }

    private func photographReader(_ look: Look) {
        let app = launch(look, seed: "-uiTestSeedKeyboardBooks")
        let book = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", "Libro tastiera due")).firstMatch
        XCTAssertTrue(book.waitForExistence(timeout: 10))
        book.tap()
        XCTAssertTrue(app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "Capitolo primo")).firstMatch.waitForExistence(timeout: 20))
        sleep(1)
        shot("lettura_\(look.name)")
    }

    private func photographSettings(_ look: Look, scrolls: Int = 0) {
        let app = launch(look, seed: "-uiTestSeedHomeOrder")
        XCTAssertTrue(app.tapTab("Impostazioni"))
        XCTAssertTrue(app.waitForScreen("Impostazioni"))
        sleep(1)
        shot("impostazioni_\(look.name)_0")
        for k in 0..<scrolls {
            app.swipeUp(velocity: .slow)
            sleep(1)
            shot("impostazioni_\(look.name)_\(k + 1)")
        }
    }

    /// «temi»: «Segui il sistema» e i quattro temi dell'app, ciascuno con Home e lettura.
    func testPhotographs_everyTheme() throws {
        guard requested.contains("temi") else { throw XCTSkip("a richiesta: TEST_RUNNER_SCABO_FOTO=temi") }
        for look in [Look(name: "sistema_\(style)"), Look(name: "standard", arguments: preset("standard")),
                     Look(name: "comfort", arguments: preset("comfort")), Look(name: "ipovisione", arguments: preset("ipovisione")),
                     Look(name: "calma", arguments: preset("calma"))] {
            photographHome(look)
            photographReader(look)
        }
    }

    /// «sistema»: solo «Segui il sistema» (per il secondo stile, o con un'impostazione del sistema accesa).
    func testPhotographs_systemOnly() throws {
        guard requested.contains("sistema") else { throw XCTSkip("a richiesta: TEST_RUNNER_SCABO_FOTO=sistema") }
        let look = Look(name: "sistema_\(style)")
        photographHome(look)
        photographReader(look)
    }

    /// «scelte»: decorazioni, pulsanti, luminosità e «Senza colore».
    func testPhotographs_everyChoice() throws {
        guard requested.contains("scelte") else { throw XCTSkip("a richiesta: TEST_RUNNER_SCABO_FOTO=scelte") }
        for (choice, arguments) in [
            ("discrete_contorno", ["-@scabopdf/appearance/decorations", "discrete", "-@scabopdf/appearance/buttons", "outlined"]),
            ("nessuna_attenuata", ["-@scabopdf/appearance/decorations", "none", "-@scabopdf/appearance/textBrightness", "soft"]),
            ("massima", ["-@scabopdf/appearance/textBrightness", "maximum"]),
            ("senza_colore", ["-@scabopdf/reading/accent", "monochrome"]),
        ] {
            let look = Look(name: "\(style)_\(choice)", arguments: arguments)
            photographHome(look)
            photographReader(look)
        }
    }

    /// «schermate»: le Impostazioni, e la Home coricata o dritta secondo l'apparecchio.
    func testPhotographs_otherScreens() throws {
        guard requested.contains("schermate") else { throw XCTSkip("a richiesta: TEST_RUNNER_SCABO_FOTO=schermate") }
        let look = Look(name: "sistema_\(style)")
        photographSettings(look, scrolls: 3)
        let pad = UIDevice.current.userInterfaceIdiom == .pad
        XCUIDevice.shared.orientation = pad ? .portrait : .landscapeLeft
        let turned = Look(name: look.name + (pad ? "_verticale" : "_orizzontale"))
        photographHome(turned)
        photographReader(turned)
    }

    /// «giro»: le altre schermate, una fotografia ciascuna. Chi non si trova si salta: non è una prova.
    func testPhotographs_tour() throws {
        guard requested.contains("giro") else { throw XCTSkip("a richiesta: TEST_RUNNER_SCABO_FOTO=giro") }
        for (theme, arguments) in [("sistema_\(style)", [String]()), ("comfort", preset("comfort"))] {
            let chooser = XCUIApplication()
            chooser.launchArguments = ["-uiTestSeedHomeOrder", "-scabo.guida.proposta", "1", "-@scabopdf/firstOpenCompleted", "0"] + arguments
            chooser.launch()
            sleep(2)
            shot("giro_primavvio_\(theme)")

            let app = launch(Look(name: theme, arguments: arguments), seed: "-uiTestSeedHomeOrder")
            let options = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Opzioni'")).firstMatch
            if options.waitForExistence(timeout: 5) { options.tap(); sleep(1); shot("giro_opzioni_\(theme)"); app.terminate() }
            let again = launch(Look(name: theme, arguments: arguments), seed: "-uiTestSeedHomeOrder")
            again.buttons["Tag"].firstMatch.tap()
            sleep(1)
            shot("giro_tag_\(theme)")
            again.backButton.tap()
            sleep(1)
            again.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Workspace di prova A'")).firstMatch.tap()
            sleep(1)
            shot("giro_workspace_\(theme)")
            let folder = again.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Cartella di prova'")).firstMatch
            if folder.exists { folder.tap(); sleep(1); shot("giro_cartella_\(theme)") }   // c'è un libro dentro: il selettore dell'ordine
            again.tapTab("Ricerca")
            sleep(1)
            shot("giro_ricerca_\(theme)")

            let book = launch(Look(name: theme, arguments: arguments), seed: "-uiTestSeedKeyboardBooks")
            book.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Libro tastiera due'")).firstMatch.tap()
            sleep(2)
            // La barra del lettore è un contenitore chiuso e le prove non la vedono: le finestre si aprono da tastiera. Comando F la
            // ricerca, Comando B il segnalibro, Comando E la sottolineatura.
            for (key, name) in [("f", "cerca"), ("b", "segnalibro"), ("e", "sottolinea")] {
                book.typeKey(key, modifierFlags: .command)
                sleep(2)
                let field = book.textFields["ricerca.campo"]
                if key == "f", field.exists { field.tap(); field.typeText("mulino\n"); sleep(2) }
                shot("giro_\(name)_\(theme)")
                if key != "e" { book.typeKey(".", modifierFlags: .command); sleep(1) }
            }
            book.terminate()

            let split = launch(Look(name: theme, arguments: arguments), seed: "-uiTestSeedKeyboardBooks")
            let side = split.buttons["Affianca due documenti"].firstMatch
            guard side.exists else { continue }
            side.tap()
            for title in ["Libro tastiera uno", "Libro tastiera due"] {
                let bar = split.navigationBars["Aggiungi un file"]
                guard bar.waitForExistence(timeout: 10) else { break }
                sleep(1)
                if title.hasSuffix("uno") { shot("giro_scelta_\(theme)") }
                let sheet = bar.frame
                split.cells.allElementsBoundByIndex.first { $0.frame.minX >= sheet.minX - 1 && $0.frame.maxX <= sheet.maxX + 1 && $0.staticTexts[title].exists }?.tap()
                sleep(2)
            }
            shot("giro_affiancati_\(theme)")
            split.terminate()
        }
    }

    override func setUp() {
        super.setUp()
        continueAfterFailure = true
        if UIDevice.current.userInterfaceIdiom == .pad { XCUIDevice.shared.orientation = .landscapeLeft }
    }

    override func tearDown() {
        XCUIDevice.shared.orientation = .portrait
        super.tearDown()
    }
}
