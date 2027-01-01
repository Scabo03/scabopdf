//
//  SceneDelegate.swift
//  ScaboApp
//
//  Created by Luca Scabini on 11/06/2026.
//

import UIKit
import ScaboChain
import ScaboCore

class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?
    private var appearanceKeeper: AppearanceKeeper?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        // Radicamento programmatico della navigazione a tab (Home, Ricerca, Impostazioni, § 12.1).
        // ADDITIVO E REVERSIBILE: sovrascrive la window dello storyboard senza toccare
        // `Main.storyboard`/`ViewController` (che restano dormienti). Il tema memorizzato è applicato
        // alla finestra; se all'ultima chiusura era aperto un documento e il suo contenuto è in cache,
        // lo si riapre al punto di lettura (§ 2.5, riapertura nello stato di chiusura).
        guard let windowScene = scene as? UIWindowScene else { return }
        // La finestra della scena instrada Esc all'«Annulla»/«Chiudi» della finestra dell'app più in alto (EscapeKey.swift).
        let window = ScaboWindow(windowScene: windowScene)
        self.window = window
        // La lingua dell'interfaccia (WCAG 3.1.1; giro «accessibilità e completamento», 2026-10-18): l'app è in italiano e
        // lo dichiara, così VoiceOver e il display braille la rendono in italiano anche su un apparecchio in un'altra
        // lingua. La lingua del contenuto la dichiara la lettura, sulle sole parole del libro (`DocumentLanguage`, `SpokenLanguage`).
        UIApplication.shared.accessibilityLanguage = DocumentLanguage.interfaceCode
        window.accessibilityLanguage = DocumentLanguage.interfaceCode
        let prefs = LibraryService.shared.prefs

        #if DEBUG
        // Affordance SOLO per gli UI-test (guardata `DEBUG` → assente in Release/TestFlight): riporta
        // lo stato di prima apertura, così l'audit di accessibilità parte deterministico dal chooser.
        if CommandLine.arguments.contains("-uiTestFreshStart") {
            setStoredFirstOpenCompleted(prefs, false)
            applyFollowSystem(prefs)                    // «Segui il sistema», decorazioni e pulsanti di partenza
            setStoredAtmosphere(prefs, DEFAULT_ATMOSPHERE)
            setStoredSearchSettings(prefs, .standard)   // le scelte della ricerca di serie, ogni volta
        }
        if CommandLine.arguments.contains("-uiTestSeedReprocess")
            || CommandLine.arguments.contains("-uiTestSeedReprocessKinds")
            || CommandLine.arguments.contains("-uiTestSeedDuplicateImport")
            || CommandLine.arguments.contains("-uiTestSeedVisualResource")
            || CommandLine.arguments.contains("-uiTestSeedVisualResourceInside")
            || CommandLine.arguments.contains("-uiTestSeedVisualResourceControl")
            || CommandLine.arguments.contains("-uiTestSeedHomeOrder")
            || CommandLine.arguments.contains("-uiTestSeedKeyboardBooks")
            || CommandLine.arguments.contains("-uiTestSeedLongParagraphs")
            || CommandLine.arguments.contains("-uiTestSeedPagedBook")
            || CommandLine.arguments.contains("-uiTestSeedEnglishBook")
            || UITestSeeding.macReadingSeeds.contains(where: CommandLine.arguments.contains) {
            setStoredFirstOpenCompleted(prefs, true)
            resetAppearanceAxes(prefs)                  // decorazioni, pulsanti e luminosità di partenza
            setStoredAtmosphere(prefs, DEFAULT_ATMOSPHERE)
            setStoredSearchSettings(prefs, .standard)   // le scelte della ricerca di serie, ogni volta
            UITestSeeding.applyIfRequested()
        }
        // Consegna di «Apri con» ad APP IN CORSA, per i test d'interfaccia: `XCUIApplication.open` rilancia l'app, quindi
        // non prova l'arrivo con un libro aperto. Dopo i secondi dati si chiama la stessa funzione del sistema.
        if let i = CommandLine.arguments.firstIndex(of: "-uiTestDeliverMacReadingAfter"),
           CommandLine.arguments.indices.contains(i + 1), let seconds = Double(CommandLine.arguments[i + 1]) {
            DispatchQueue.main.asyncAfter(deadline: .now() + seconds) { [weak self] in
                self?.receive([URL(fileURLWithPath: UITestSeeding.outsidePackagePath)])
            }
        }
        #endif

        // L'aspetto scelto (decisione 48) sta sulla finestra prima delle schermate, e la segue: scelte nelle Impostazioni, chiaro e
        // scuro del sistema, Aumenta contrasto, Riduci trasparenza, Forme pulsanti, Scala di grigi.
        appearanceKeeper = AppearanceKeeper(window: window, prefs: prefs)

        // La guida con la voce (decisione 47): conosce la finestra; propone sé stessa dopo la scelta del tema (al primo avvio)
        // o, una volta sola, a chi ha già l'app; se l'app si era chiusa con la guida a metà, propone di riprenderla.
        GuideCoordinator.shared.attach(window: window)
        #if DEBUG
        // Solo per le prove della guida (assenti in Release): riparte da zero, ed eventualmente parte da sola.
        if CommandLine.arguments.contains("-uiTestGuideReset") {
            for key in [GuideCoordinator.Keys.progress, GuideCoordinator.Keys.proposed, GuideCoordinator.Keys.completed] {
                prefs.setItem(key, "")
            }
            // Anche la dimensione del testo: le prove la ingrandiscono, e una dopo l'altra arrivavano al massimo.
            setStoredReadingTextSizeOffset(prefs, 0)
        }
        if CommandLine.arguments.contains("-uiTestGuideStart") {
            setStoredFirstOpenCompleted(prefs, true)
            // `-uiTestGuideStartAfter <secondi>`: la guida parte più tardi. Nel simulatore, con VoiceOver acceso PRIMA
            // dell'avvio il cursore resta sulla maniglia «Ridimensiona» della finestra e non entra nell'app (misurato anche
            // senza guida): le prove accendono VoiceOver ad app aperta, e la guida parte dopo, già con VoiceOver.
            let args = CommandLine.arguments
            let delay = args.firstIndex(of: "-uiTestGuideStartAfter").flatMap { i in
                i + 1 < args.count ? Double(args[i + 1]) : nil
            } ?? 1.0
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { GuideCoordinator.shared.start() }
        }
        #endif

        // Prima apertura (design accessibilità visiva): l'utente sceglie il tema con una schermata
        // PIENAMENTE ACCESSIBILE, PRIMA di aver configurato qualsiasi cosa. La si radica come
        // rootViewController (nessun problema di timing di presentazione modale); alla scelta si
        // applica l'aspetto e si passa alla Home. La scelta resta modificabile dalle Impostazioni.
        if getStoredFirstOpenCompleted(prefs) {
            window.rootViewController = RootTabBarController()
            GuideCoordinator.shared.launchCheck(existingUser: true)
        } else {
            let chooser = FirstOpenThemeChooserViewController(prefs: prefs) { [weak window] in
                guard let window else { return }
                ReadingAppearance.applyToWindow(window, prefs: LibraryService.shared.prefs)
                window.rootViewController = RootTabBarController()  // niente transizione vistosa (SPECS § A)
                GuideCoordinator.shared.launchCheck(existingUser: false)
            }
            window.rootViewController = UINavigationController(rootViewController: chooser)
        }
        scheduleSearchTextCatchUp()
        window.makeKeyAndVisible()
        #if DEBUG
        GuideProbe.run(in: window)   // solo con `-uiTestGuideSonda`: la sonda del cancello di VoiceOver della guida
        GuideSilencerProbe.run(in: window)   // solo con `-uiTestGuideSondaZittitore`: che cosa fa tacere VoiceOver
        GuideTestBridge.start()   // solo con `-uiTestGuidePonte`: lo strofinamento e le azioni di VoiceOver per le prove
        #endif

        // Identità del documento (giro «identità», 2026-10-11): i libri già in libreria ricevono
        // l'impronta del contenuto in sottofondo, uno alla volta, senza bloccare la lettura e senza
        // rielaborare nulla. Serve a riconoscere lo stesso libro (importazione, e il frutto del Mac).
        DocumentIdentity.fingerprintMissingDocumentsInBackground()

        // Letture preparate dal Mac (giro «costruzione della linea Mac», 2026-10-16, § 12.12): quelle trascinate col
        // cavo nella cartella dell'app si raccolgono; quella con cui l'app è stata aperta (AirDrop, «Apri con») si propone.
        ReceivedReadings.collectArrivals()
        if !connectionOptions.urlContexts.isEmpty {
            let urls = connectionOptions.urlContexts.map { $0.url }
            DispatchQueue.main.async { [weak self] in self?.receive(urls) }
        }

        // Avvio SEMPRE sulla Home stabile. La riapertura automatica dell'ultimo documento
        // all'avvio è DISABILITATA di proposito: presentare (e far leggere a VoiceOver) un
        // documento pesante durante il collegamento della scena rischia un'espulsione all'avvio
        // (jetsam/watchdog) e lascia l'app in uno stato di presentazione instabile. Il documento
        // si apre SOLO su azione dell'utente dai Recenti. Degradazione ragionevole (§ 2.5: il
        // principio di riapertura non è un vincolo assoluto). L'ultimo-documento resta memorizzato
        // per i Recenti; semplicemente non lo si ripresenta da solo.
    }

    /// I testi di ricerca dei libri già in libreria (o che non valgono più) si rimettono in pari in sottofondo, poco dopo
    /// l'avvio e solo con la Home in vista, un libro alla volta (LibrarySearchIndex.swift). Non durante le prove d'unità:
    /// le prove la chiamano da sé.
    private func scheduleSearchTextCatchUp() {
        guard ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] == nil else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) { [weak self] in
            LibrarySearchIndex.shared.catchUp(isIdle: { [weak self] in
                guard let root = self?.window?.rootViewController as? RootTabBarController else { return false }
                return root.presentedViewController == nil && UIApplication.shared.applicationState == .active
            })
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        // Called as the scene is being released by the system.
        // This occurs shortly after the scene enters the background, or when its session is discarded.
        // Release any resources associated with this scene that can be re-created the next time the scene connects.
        // The scene may re-connect later, as its session was not necessarily discarded (see `application:didDiscardSceneSessions` instead).
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        // Called when the scene has moved from an inactive state to an active state.
        // Use this method to restart any tasks that were paused (or not yet started) when the scene was inactive.
    }

    func sceneWillResignActive(_ scene: UIScene) {
        // Called when the scene will move from an active state to an inactive state.
        // This may occur due to temporary interruptions (ex. an incoming phone call).
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        // Le letture del Mac trascinate col cavo mentre l'app era in sottofondo: la Home le mostra al ritorno.
        if ReceivedReadings.collectArrivals() > 0 {
            NotificationCenter.default.post(name: ReceivedReadings.didChange, object: nil)
        }
    }

    /// La guida (decisione 47) deve sapere quando l'interfaccia gira, perché VoiceOver lo dice; quando non è in corso nessuno ascolta.
    func windowScene(_ windowScene: UIWindowScene, didUpdateEffectiveGeometry previousEffectiveGeometry: UIWindowScene.Geometry) {
        guard windowScene.effectiveGeometry.interfaceOrientation != previousEffectiveGeometry.interfaceOrientation else { return }
        NotificationCenter.default.post(name: GuideAppEvents.interfaceTurned, object: nil)
    }

    /// AirDrop, «Apri con», File: iOS consegna il file della lettura (copiato in `Documents/Inbox`).
    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        receive(URLContexts.map { $0.url })
    }

    /// Accoglie le letture arrivate. Se l'utente è sulla Home, propone subito la prima (le altre restano nella riga della
    /// Home). Se è aperto qualcosa — un libro in lettura, un'elaborazione in corso, la schermata della prima apertura,
    /// un'altra scheda — NON si chiude nulla: un'elaborazione interrotta andrebbe persa e un libro aperto non si strappa
    /// all'utente (revisione indipendente del giro, 2026-10-16). La lettura aspetta nella Home e l'app lo dice.
    private func receive(_ urls: [URL]) {
        let accepted = urls.filter { ReceivedReadings.isPackage($0) }.compactMap { ReceivedReadings.accept($0) }
        NotificationCenter.default.post(name: ReceivedReadings.didChange, object: nil)
        guard let first = accepted.first else { return }
        guard let root = window?.rootViewController as? RootTabBarController, root.presentedViewController == nil else {
            UIAccessibility.post(notification: .announcement, argument: Self.arrivalWhileBusyAnnouncement)
            return
        }
        UIAccessibility.post(notification: .announcement, argument: "È arrivata una lettura preparata dal Mac.")
        let presenter = (root.selectedViewController as? UINavigationController)?.topViewController ?? root
        ReadingFromMac.start(fileURL: first, from: presenter) {
            NotificationCenter.default.post(name: ReceivedReadings.didChange, object: nil)
        }
    }

    static let arrivalWhileBusyAnnouncement =
        "È arrivata una lettura preparata dal Mac. Quello che stai facendo non si interrompe: la trovi nella Home, "
        + "fra le letture arrivate dal Mac."


    func sceneDidEnterBackground(_ scene: UIScene) {
        // Called as the scene transitions from the foreground to the background.
        // Use this method to save data, release shared resources, and store enough scene-specific state information
        // to restore the scene back to its current state.
    }


}

