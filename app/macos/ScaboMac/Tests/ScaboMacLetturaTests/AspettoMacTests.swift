//
//  AspettoMacTests.swift
//  ScaboMacLetturaTests
//
//  L'aspetto nuovo sul Mac (decisione 48, 20 dicembre 2026): la Home decorata senza che l'accessibilità se ne accorga, i pulsanti con
//  una forma, il libro nella tavolozza e senza decorazioni, le tre scelte delle Impostazioni. Nessuna finestra va sullo schermo: le
//  viste si disegnano in un'immagine. Con `SCABO_FOTO_MAC=<cartella>` le immagini restano lì, per guardarle.
//
import AppKit
import ScaboAtmosphere
import ScaboChain
import ScaboCore
import XCTest
@testable import ScaboMacLettura

@MainActor
final class AspettoMacTests: XCTestCase {

    private var radice: URL!
    private var libreria: LibreriaMac!

    /// Il Mac che fa girare le prove può avere le sue impostazioni di accessibilità: qui valgono quelle scritte nella prova.
    private func tratti(contrasto: Bool = false) {
        AspettoMac.trattiPerLeProve = {
            SystemAppearanceTraits(isDark: $0.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua, increaseContrast: contrasto, reduceTransparency: contrasto)
        }
    }

    override func setUp() async throws {
        tratti()
        radice = FileManager.default.temporaryDirectory.appendingPathComponent("aspetto-\(UUID().uuidString)", isDirectory: true)
        libreria = LibreriaMac(service: LibraryService(rootDirectory: radice, prefs: InMemoryKeyValueStore()))
    }

    override func tearDown() async throws {
        libreria = nil
        AspettoMac.trattiPerLeProve = nil
        if let radice { try? FileManager.default.removeItem(at: radice) }
    }

    private func aspetta(_ secondi: TimeInterval = 8, finche fatto: () -> Bool) {
        let fine = Date().addingTimeInterval(secondi)
        while !fatto(), Date() < fine { RunLoop.current.run(until: Date().addingTimeInterval(0.02)) }
    }

    /// Come `aspetta`, ma smista anche gli eventi dell'app. Per le finestre vere serve: che il processo delle prove è passato davanti, e
    /// quindi quale finestra è la principale, macOS lo dice con un evento, e nessuno lo legge se gira solo il ciclo delle attese.
    private func aspettaConGliEventi(_ secondi: TimeInterval = 8, finche fatto: () -> Bool) {
        let fine = Date().addingTimeInterval(secondi)
        while !fatto(), Date() < fine {
            if let e = NSApp.nextEvent(matching: .any, until: Date().addingTimeInterval(0.02), inMode: .default, dequeue: true) { NSApp.sendEvent(e) }
        }
    }

    private func discendenti(_ v: NSView) -> [NSView] { v.subviews.flatMap { [$0] + discendenti($0) } }

    private let comandi = ComandiFinti()

    private func home(libri: [String] = [], scuro: Bool = true, misura: NSSize = NSSize(width: 720, height: 520)) -> FinestraHome {
        for nome in libri { libreria.service.store.addDocument(title: nome, sourceFileName: "prova.pdf", sourcePageCount: 3) }
        let h = FinestraHome(libreria: libreria, importazione: ImportazioneMac(libreria: libreria), comandi: comandi)
        h.window?.setFrameAutosaveName("")
        h.window?.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
        h.window?.setContentSize(misura)
        h.window?.contentView?.layoutSubtreeIfNeeded()
        h.aggiornaAspetto()
        return h
    }

    /// Disegna la vista in un'immagine, senza finestra sullo schermo.
    private func immagine(_ v: NSView) throws -> NSBitmapImageRep {
        let r = try XCTUnwrap(v.bitmapImageRepForCachingDisplay(in: v.bounds))
        v.cacheDisplay(in: v.bounds, to: r)
        return r
    }

    private func fotografa(_ v: NSView, _ nome: String) throws {
        guard let cartella = ProcessInfo.processInfo.environment["SCABO_FOTO_MAC"] else { return }
        let dati = try XCTUnwrap(try immagine(v).representation(using: .png, properties: [:]))
        try FileManager.default.createDirectory(atPath: cartella, withIntermediateDirectories: true)
        try dati.write(to: URL(fileURLWithPath: cartella).appendingPathComponent(nome + ".png"))
    }

    // MARK: La Home

    func test_home_decorata_calmaIntornoAlleScritte() throws {
        let h = home()
        aspetta { h.pila.decorazione.decoration.artwork != nil }
        XCTAssertNotNil(h.pila.decorazione.decoration.artwork)
        XCTAssertTrue(h.pila.subviews.first === h.pila.decorazione, "dietro a tutto")
        XCTAssertNil(h.pila.decorazione.hitTest(NSPoint(x: 20, y: 20)), "lascia passare i clic")
        XCTAssertFalse(h.pila.decorazione.acceptsFirstResponder)
        // La frase della libreria vuota sta in una zona calma.
        let frase = try XCTUnwrap(discendenti(h.pila).compactMap { $0 as? NSTextField }.first { $0.stringValue == Parole.libreriaVuota })
        let cornice = h.pila.decorazione.convert(frase.bounds, from: frase)
        let richiesta = try XCTUnwrap(h.pila.decorazione.decoration.artwork?.request)
        XCTAssertTrue(richiesta.calm.contains { $0.contains(cornice) })
    }

    /// Anche l'avviso «È pronta una lettura migliore», che compare a finestra aperta, ha subito la sua zona calma; e i comandi della
    /// barra hanno la striscia in cima.
    func test_home_avvisoELaBarra_nelleZoneCalme() throws {
        let h = home(libri: ["Libro di prova"])
        aspetta { h.pila.decorazione.decoration.artwork != nil }
        let prima = try XCTUnwrap(h.pila.decorazione.decoration.artwork?.request)
        XCTAssertTrue(prima.calm.contains { $0.minY == 0 && $0.width == prima.size.width }, "la striscia sotto la barra")
        h.mostraArrivo(try XCTUnwrap(libreria.libri().first).id)
        aspetta { h.pila.decorazione.decoration.artwork?.request != prima }
        let richiesta = try XCTUnwrap(h.pila.decorazione.decoration.artwork?.request)
        let avviso = try XCTUnwrap(discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.avviso" })
        let apri = try XCTUnwrap(discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.apriOra" })
        for v in [avviso, apri] {
            let cornice = h.pila.decorazione.convert(v.bounds, from: v)
            XCTAssertGreaterThan(cornice.width, 40)
            XCTAssertTrue(richiesta.calm.contains { $0.contains(cornice) }, "\(v.accessibilityIdentifier())")
        }
    }

    /// Una lettura che non si offre: il perché si vede nella Home, senza «Apri ora», finché quel libro non si prepara di nuovo, non si toglie o
    /// dalla Home se ne apre uno. Prima lo diceva solo VoiceOver, e chi guarda vedeva sparire «in preparazione».
    func test_home_unaLetturaCheNonSiOffre_siVedeIlPerche() throws {
        let h = home(libri: ["Libro di prova", "Altro libro"])
        let offerta = OffertaMac(libreria: libreria)
        offerta.annunciPerProva = { _ in }
        h.offerta = offerta
        let avviso = try XCTUnwrap(discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.avviso" } as? NSTextField)
        let id = try XCTUnwrap(libreria.libri().first { $0.title == "Libro di prova" }).id
        let altro = try XCTUnwrap(libreria.libri().first { $0.title == "Altro libro" }).id
        let vuota = PackagedReading(content: PaginatedContent(pages: [], totalSegments: 0), pageMap: [:], doctrineContent: nil,
                                    quickConsultTree: nil, contentTarget: 400)
        XCTAssertTrue(avviso.isHiddenOrHasHiddenAncestor)
        XCTAssertFalse(offerta.arriva(vuota, righe: [], per: id))
        XCTAssertFalse(avviso.isHiddenOrHasHiddenAncestor)
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.nienteDiNuovo("Libro di prova"))
        func apriOra() -> NSView? {
            discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.apriOra" && !$0.isHiddenOrHasHiddenAncestor }
        }
        XCTAssertNil(apriOra())
        libreria.avvisa()
        XCTAssertFalse(avviso.isHiddenOrHasHiddenAncestor, "chiudere un libro o importarne uno non la toglie prima che si sia vista")
        // Una seconda sta sotto la prima, e se quel libro si prepara di nuovo la sua va via.
        XCTAssertFalse(offerta.arriva(vuota, righe: [], per: altro))
        XCTAssertEqual(avviso.stringValue, ["Libro di prova", "Altro libro"].map(ParoleLetturaMigliore.nienteDiNuovo).joined(separator: "\n"))
        libreria.inPreparazione = [altro]
        libreria.avvisa()
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.nienteDiNuovo("Libro di prova"))
        libreria.inPreparazione = []
        // Una lettura arrivata ha il suo «Apri ora», e un altro esito non glielo toglie: si vede dopo.
        XCTAssertTrue(offerta.arriva(vuota, righe: ["una voce dell'indice"], per: id))
        XCTAssertNotNil(apriOra())
        XCTAssertFalse(offerta.arriva(vuota, righe: [], per: altro))
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.arrivata("Libro di prova"))
        XCTAssertNotNil(apriOra())
        libreria.offerte.togli(id)
        libreria.avvisa()
        XCTAssertNil(apriOra())
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.nienteDiNuovo("Altro libro"))
        XCTAssertFalse(avviso.isHiddenOrHasHiddenAncestor)
        // Chi apre un libro dalla Home l'ha avuta davanti.
        h.apriLibroSelezionato(nil)
        XCTAssertTrue(avviso.isHiddenOrHasHiddenAncestor)
        // Un secondo tentativo non riesce, poi si usa la lettura che c'era: quel libro non ha più un esito da dire.
        XCTAssertTrue(offerta.arriva(vuota, righe: ["una voce dell'indice"], per: id))
        h.mostraEsito(ParoleLetturaMigliore.nonRiuscita("Libro di prova", ParoleLetturaMigliore.nonSalvata), di: id)
        XCTAssertNotNil(offerta.usa(id, mostraEsito: false))
        XCTAssertFalse(libreria.offerte.libri.contains(id))
        XCTAssertTrue(avviso.isHiddenOrHasHiddenAncestor, avviso.stringValue)
        XCTAssertFalse(offerta.arriva(vuota, righe: [], per: altro))
        libreria.eliminaDefinitivamente(altro)
        XCTAssertTrue(avviso.isHiddenOrHasHiddenAncestor, "il libro non c'è più")
    }

    /// Con due letture pronte «Apri ora» è dell'ultima arrivata: guardare dal menu quella dell'altro libro non glielo toglie, guardare la sua sì
    /// (28 dicembre 2026).
    func test_home_dueLetturePronte_guardarneUna_lasciaApriOraAllAltra() throws {
        let h = home(libri: ["Libro di prova", "Altro libro"])
        let offerta = OffertaMac(libreria: libreria)
        offerta.annunciPerProva = { _ in }
        var fogli: [String] = []
        offerta.scelteDiProva = { fogli.append($0); return 1 }      // «Non ora»
        h.offerta = offerta
        let avviso = try XCTUnwrap(discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.avviso" } as? NSTextField)
        let id = try XCTUnwrap(libreria.libri().first { $0.title == "Libro di prova" }).id
        let altro = try XCTUnwrap(libreria.libri().first { $0.title == "Altro libro" }).id
        let vuota = PackagedReading(content: PaginatedContent(pages: [], totalSegments: 0), pageMap: [:], doctrineContent: nil,
                                    quickConsultTree: nil, contentTarget: 400)
        for libro in [id, altro] { XCTAssertTrue(offerta.arriva(vuota, righe: ["una voce dell'indice"], per: libro)) }
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.arrivata("Altro libro"))
        offerta.apriOfferta(id)
        XCTAssertEqual(fogli, ["offerta"])
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.arrivata("Altro libro"))
        XCTAssertFalse(avviso.isHiddenOrHasHiddenAncestor, "«Apri ora» dell'altro libro resta")
        offerta.apriOfferta(altro)
        XCTAssertTrue(avviso.isHiddenOrHasHiddenAncestor, "guardata la sua, va via")
        XCTAssertEqual(libreria.offerte.libri, [id, altro], "le offerte restano, e le righe dei libri le dicono")
    }

    /// Il file di una lettura pronta si rovina, e il libro non ha niente da rileggere: chi preme la voce del menu lo sente e lo vede, e la riga
    /// smette di prometterla. Prima la riga la diceva ancora, e premendo non succedeva niente (28 dicembre 2026).
    func test_home_unaLetturaProntaRovinata_siDice_eLaRigaTornaVera() throws {
        let h = home(libri: ["Libro di prova"])
        let offerta = OffertaMac(libreria: libreria)
        var annunci: [String] = []
        offerta.annunciPerProva = { annunci.append($0) }
        offerta.scelteDiProva = { XCTFail("nessun foglio: \($0)"); return 1 }
        h.offerta = offerta
        let avviso = try XCTUnwrap(discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.avviso" } as? NSTextField)
        let libro = try XCTUnwrap(libreria.libri().first)
        let vuota = PackagedReading(content: PaginatedContent(pages: [], totalSegments: 0), pageMap: [:], doctrineContent: nil,
                                    quickConsultTree: nil, contentTarget: 400)
        XCTAssertTrue(offerta.arriva(vuota, righe: ["una voce dell'indice"], per: libro.id))
        let cartella = libreria.service.archivedPDFURL(forDocumentId: "_").deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("ScaboMac/Migliori")
        try Data("rovinata".utf8).write(to: cartella.appendingPathComponent(libro.id + ".json"))
        XCTAssertTrue(libreria.rigaDelLibro(libro).contains(ParoleLetturaMigliore.segnoRiga))
        offerta.apriOfferta(libro.id)
        XCTAssertEqual(annunci.last, ParoleLetturaMigliore.rovinata("Libro di prova"))
        XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.rovinata("Libro di prova"))
        XCTAssertFalse(avviso.isHiddenOrHasHiddenAncestor)
        XCTAssertFalse(libreria.rigaDelLibro(libro).contains(ParoleLetturaMigliore.segnoRiga))
        XCTAssertFalse(libreria.offertaAperta(libro))
    }

    /// I casi intorno al file rovinato (revisione del 29 dicembre 2026), con due letture pronte e «Apri ora» dell'altro libro in vista: la risposta
    /// a chi preme si vede; un file intero che per un momento non si legge non si cancella; se una lettura nuova è già in preparazione non si
    /// chiede di prepararla.
    func test_home_rovinataOIlleggibile_conApriOraDellAltroLibro() throws {
        for caso in ["rovinata", "non si legge", "rovinata mentre si prepara"] {
            let h = home(libri: ["Libro di prova", "Altro libro"])
            let offerta = OffertaMac(libreria: libreria)
            var annunci: [String] = []
            offerta.annunciPerProva = { annunci.append($0) }
            offerta.scelteDiProva = { XCTFail("nessun foglio: \($0)"); return 1 }
            h.offerta = offerta
            let avviso = try XCTUnwrap(discendenti(h.pila).first { $0.accessibilityIdentifier() == "home.avviso" } as? NSTextField)
            let id = try XCTUnwrap(libreria.libri().first { $0.title == "Libro di prova" }).id
            let altro = try XCTUnwrap(libreria.libri().first { $0.title == "Altro libro" }).id
            let vuota = PackagedReading(content: PaginatedContent(pages: [], totalSegments: 0), pageMap: [:], doctrineContent: nil,
                                        quickConsultTree: nil, contentTarget: 400)
            for libro in [id, altro] { XCTAssertTrue(offerta.arriva(vuota, righe: ["una voce dell'indice"], per: libro)) }
            annunci = []
            let file = libreria.service.archivedPDFURL(forDocumentId: "_").deletingLastPathComponent().deletingLastPathComponent()
                .appendingPathComponent("ScaboMac/Migliori/\(id).json")
            if caso == "non si legge" {
                try FileManager.default.setAttributes([.posixPermissions: 0o000], ofItemAtPath: file.path)
            } else { try Data("rovinata".utf8).write(to: file) }
            if caso == "rovinata mentre si prepara" { libreria.inPreparazione.insert(id) }
            let frase = [ParoleLetturaMigliore.rovinata, ParoleLetturaMigliore.nonSiLeggeAdesso, ParoleLetturaMigliore.rovinataMaInArrivo][
                ["rovinata", "non si legge", "rovinata mentre si prepara"].firstIndex(of: caso)!]("Libro di prova")
            offerta.apriOfferta(id)
            XCTAssertEqual(annunci, [frase], caso)
            XCTAssertEqual(avviso.stringValue, ParoleLetturaMigliore.arrivata("Altro libro") + "\n" + frase, caso)
            XCTAssertFalse(avviso.isHiddenOrHasHiddenAncestor, caso)
            XCTAssertEqual(FileManager.default.fileExists(atPath: file.path), caso == "non si legge", caso)
            XCTAssertEqual(libreria.offerte.libri.contains(id), caso == "non si legge", caso)
            // Tornato leggibile, è un'offerta come prima.
            if caso == "non si legge" {
                try FileManager.default.setAttributes([.posixPermissions: 0o644], ofItemAtPath: file.path)
                XCTAssertNotNil(libreria.offerte.inAttesa(id))
            }
            libreria.inPreparazione.remove(id)
            for libro in [id, altro] { libreria.eliminaDefinitivamente(libro) }
        }
    }

    /// Chiusa (cioè nascosta), la Home lascia la memoria del disegno, e un cambio d'aspetto nel frattempo non lo rifà.
    func test_home_chiusa_liberaIlDisegno() throws {
        let h = home()
        aspetta { h.pila.decorazione.decoration.artwork != nil }
        XCTAssertFalse(h.windowShouldClose(try XCTUnwrap(h.window)))
        XCTAssertNil(h.pila.decorazione.decoration.artwork)
        h.aggiornaAspetto()
        aspetta(1) { false }
        XCTAssertNil(h.pila.decorazione.decoration.artwork)
    }

    /// La Home si muove solo da finestra principale, in vista e senza un foglio sopra: accanto a un libro aperto sta ferma. Una finestra
    /// delle prove non va mai sullo schermo, e lì tutto sta fermo comunque: qui al suo posto ce n'è una che risponde come vuole la prova.
    func test_home_siMuoveSoloDaPrincipale_inVista_senzaFogli() throws {
        let h = home()
        let vera = try XCTUnwrap(h.window)
        XCTAssertTrue(vera.delegate === h, "è la Home a sentire quando la sua finestra cambia stato")
        let finta = FinestraFinta(contentRect: vera.frame, styleMask: [.titled], backing: .buffered, defer: true)
        finta.isReleasedWhenClosed = false
        h.window = finta
        let foglio = NSWindow(contentRect: .zero, styleMask: [.titled], backing: .buffered, defer: true)
        foglio.isReleasedWhenClosed = false
        for stato in 0..<8 {
            finta.inVista = stato & 1 != 0
            finta.principale = stato & 2 != 0
            finta.foglio = stato & 4 != 0 ? foglio : nil
            h.aggiornaAspetto()
            XCTAssertEqual(h.pila.decorazione.isScreenVisible, stato == 3,
                           "in vista \(finta.isVisible), principale \(finta.isMainWindow), foglio \(finta.attachedSheet != nil)")
        }
        // E cambia appena la finestra lo dice: si apre un libro accanto, e si torna alla Home.
        finta.foglio = nil
        for principale in [true, false, true] {
            finta.principale = principale
            let avviso = Notification(name: principale ? NSWindow.didBecomeMainNotification : NSWindow.didResignMainNotification, object: finta)
            if principale { h.windowDidBecomeMain(avviso) } else { h.windowDidResignMain(avviso) }
            XCTAssertEqual(h.pila.decorazione.isScreenVisible, principale)
        }
        withExtendedLifetime(vera) {}   // la pila con le decorazioni resta la sua
    }

    private final class FinestraFinta: NSWindow {
        var inVista = false, principale = false, foglio: NSWindow?
        override var isVisible: Bool { inVista }
        override var isMainWindow: Bool { principale }
        override var attachedSheet: NSWindow? { foglio }
    }

    /// A richiesta (`SCABO_FINESTRE_VERE=1`), perché apre finestre e prende il fuoco: la Home si muove da finestra principale, si ferma
    /// quando si apre un libro accanto e sotto un foglio, e riprende dopo. Si lancia da un Terminale che sta davanti: macOS lascia venire davanti
    /// il processo delle prove solo se è figlio dell'app attiva, e una corsa staccata non lo è. Allora la prova si salta, e lo dice; nell'app vera
    /// la stessa cosa la mostrano `test_decorazioni_gestiPerIlDiario` e `test_decorazioni_accantoAUnLibro_perIlDiario`.
    func test_home_finestreVere_siMuoveSoloDaPrincipale() throws {
        guard ProcessInfo.processInfo.environment["SCABO_FINESTRE_VERE"] == "1" else { throw XCTSkip("a richiesta: apre finestre sullo schermo") }
        NSApplication.shared.setActivationPolicy(.regular)
        NSApp.activate()
        let h = home(libri: ["Libro di prova"])
        let w = try XCTUnwrap(h.window)
        defer { w.orderOut(nil) }
        w.makeKeyAndOrderFront(nil)
        aspettaConGliEventi { w.isMainWindow && h.pila.decorazione.isScreenVisible }
        guard NSApp.isActive else { throw XCTSkip("macOS ha lasciato dietro il processo delle prove: si lancia da un Terminale che sta davanti") }
        XCTAssertTrue(w.isMainWindow, "davanti, ma la finestra non è la principale")
        XCTAssertTrue(h.pila.decorazione.isScreenVisible, "da principale si muove")
        let f = finestraDiLettura()
        f.window?.makeKeyAndOrderFront(nil)
        aspettaConGliEventi { !h.pila.decorazione.isScreenVisible }
        XCTAssertFalse(h.pila.decorazione.isScreenVisible, "accanto a un libro sta ferma")
        f.close()
        w.makeKeyAndOrderFront(nil)
        aspettaConGliEventi { h.pila.decorazione.isScreenVisible }
        XCTAssertTrue(h.pila.decorazione.isScreenVisible, "chiuso il libro riprende")
        let foglio = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
        foglio.isReleasedWhenClosed = false
        w.beginSheet(foglio)
        aspettaConGliEventi { !h.pila.decorazione.isScreenVisible }
        XCTAssertFalse(h.pila.decorazione.isScreenVisible, "sotto un foglio sta ferma")
        w.endSheet(foglio)
        aspettaConGliEventi { h.pila.decorazione.isScreenVisible }
        XCTAssertTrue(h.pila.decorazione.isScreenVisible, "chiuso il foglio riprende")
        XCTAssertEqual(w.contentView?.frame.size, h.pila.frame.size)
    }

    /// Ciò che VoiceOver trova nella Home è identico con le decorazioni piene e senza.
    func test_home_accessibilita_ugualeConESenzaDecorazioni() {
        func voci(_ livello: DecorationLevel) -> [String] {
            setStoredDecorationLevel(libreria.prefs, livello)
            let h = home()
            if livello != .none { aspetta { h.pila.decorazione.decoration.artwork != nil } }
            func visita(_ e: Any, _ passo: Int) -> [String] {
                guard let a = e as? NSAccessibilityProtocol, passo < 12 else { return [] }
                let riga = "\(passo)|\(a.accessibilityRole()?.rawValue ?? "")|\(a.accessibilityIdentifier() ?? "")|\(a.accessibilityLabel() ?? "")"
                return [riga] + (a.accessibilityChildren() ?? []).flatMap { visita($0, passo + 1) }
            }
            return visita(h.pila!, 0)
        }
        libreria.service.store.addDocument(title: "Libro di prova", sourceFileName: "prova.pdf", sourcePageCount: 3)
        let piene = voci(.full)
        XCTAssertGreaterThan(piene.count, 2)
        XCTAssertEqual(piene, voci(.none))
    }

    /// I comandi della barra restano pulsanti, coi nomi di prima, e hanno una forma che stacca dal fondo.
    func test_comandiDellaBarra_pulsantiConLaForma() throws {
        let h = home()
        for (id, nome) in [(FinestraHome.importa, LibraryWording.importDocument), (FinestraHome.modelli, Parole.modelliEOfficina)] {
            let item = try XCTUnwrap(h.toolbar(try XCTUnwrap(h.window?.toolbar), itemForItemIdentifier: id, willBeInsertedIntoToolbar: false))
            let b = try XCTUnwrap(item.view as? PulsanteScabo)
            XCTAssertEqual(b.title, nome)
            // Per l'accessibilità è un pulsante di AppKit come gli altri: stesso ruolo, stesso nome.
            let comune = NSButton(title: nome, target: nil, action: nil)
            XCTAssertEqual(b.accessibilityRole(), comune.accessibilityRole())
            XCTAssertEqual(b.cell?.accessibilityRole(), comune.cell?.accessibilityRole())
            XCTAssertEqual(b.cell?.accessibilityRole(), .button)
            XCTAssertEqual(b.cell?.accessibilityTitle(), comune.cell?.accessibilityTitle())
            XCTAssertGreaterThanOrEqual(b.intrinsicContentSize.height, 28)
        }
        // Anche i due che stanno davvero nella barra della finestra.
        let nellaBarra = try XCTUnwrap(h.window?.toolbar?.items).compactMap { ($0.view as? PulsanteScabo)?.cell?.accessibilityTitle() }
        XCTAssertEqual(nellaBarra, [LibraryWording.importDocument, Parole.modelliEOfficina])
    }

    // MARK: Le scritte

    /// Il contrasto di una scritta com'è disegnata. A quattro pixel per punto il mezzo dei tratti ha il suo colore pieno: la scritta è il
    /// colore della zona che stacca di più, e si confronta con ogni colore del fondo che le sta intorno (il bordo della zona).
    private func contrastoDellaScritta(_ v: NSView, zona: NSRect) throws -> Double {
        let scala: CGFloat = 4
        let r = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: Int(v.bounds.width * scala), pixelsHigh: Int(v.bounds.height * scala), bitsPerSample: 8,
            samplesPerPixel: 4, hasAlpha: true, isPlanar: false, colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 32)?.retagging(with: .sRGB))
        r.size = v.bounds.size
        v.cacheDisplay(in: v.bounds, to: r)
        let dati = try XCTUnwrap(r.bitmapData)
        let x0 = Int(zona.minX * scala), x1 = Int(zona.maxX * scala) - 1, y0 = Int(zona.minY * scala), y1 = Int(zona.maxY * scala) - 1
        var dentro: Set<String> = [], intorno: Set<String> = []
        for y in y0...y1 {
            for x in x0...x1 {
                let p = dati + y * r.bytesPerRow + x * 4
                let c = String(format: "#%02X%02X%02X", p[0], p[1], p[2])
                dentro.insert(c)
                if x == x0 || x == x1 || y == y0 || y == y1 { intorno.insert(c) }
            }
        }
        let uno = try XCTUnwrap(intorno.first)
        let scritta = try XCTUnwrap(dentro.max { WCAGContrast.ratio($0, uno) < WCAGContrast.ratio($1, uno) })
        return try XCTUnwrap(intorno.map { WCAGContrast.ratio(scritta, $0) }.min())
    }

    /// Le scritte si leggono come sono disegnate, non solo come dice la tavolozza: i pulsanti di ogni forma e i titoli dei libri, in ogni
    /// atmosfera, con lo scuro e col chiaro.
    func test_scritte_siLeggonoComeSonoDisegnate() throws {
        for atmosfera in Atmosphere.allCases {
            setStoredAtmosphere(libreria.prefs, atmosfera)
            for scuro in [true, false] {
                let nome = "\(atmosfera), \(scuro ? "scuro" : "chiaro")"
                for (forma, riempimento, secondario) in [("pieno", ButtonFill.filled, false), ("contorno", .outlined, false), ("secondario", .filled, true)] {
                    setStoredButtonFill(libreria.prefs, riempimento)
                    let b = PulsanteScabo(titolo: "Prova", prefs: libreria.prefs, secondario: secondario)
                    b.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
                    b.frame = NSRect(x: 0, y: 0, width: 160, height: 34)
                    XCTAssertGreaterThanOrEqual(try contrastoDellaScritta(b, zona: NSRect(x: 50, y: 7, width: 60, height: 20)), 4.5, "\(forma): \(nome)")
                }
                let h = home(libri: libreria.libri().isEmpty ? ["Libro di prova"] : [], scuro: scuro)
                let elenco = try XCTUnwrap(discendenti(h.pila).compactMap { $0 as? TabellaLibri }.first)
                let riga = try XCTUnwrap(elenco.rowView(atRow: 0, makeIfNecessary: true))
                riga.layoutSubtreeIfNeeded()
                let titolo = try XCTUnwrap(discendenti(riga).compactMap { $0 as? NSTextField }.first)
                XCTAssertGreaterThanOrEqual(try contrastoDellaScritta(riga, zona: riga.convert(titolo.bounds, from: titolo)), 4.5, "libro: \(nome)")
            }
        }
    }

    // MARK: Il pulsante

    /// Il fondo e il bordo di ogni forma, misurati sull'immagine disegnata.
    func test_pulsante_coloriDisegnati() throws {
        for scuro in [true, false] {
            for (scelta, fill) in [(ButtonFill.filled, true), (.outlined, false)] {
                setStoredButtonFill(libreria.prefs, scelta)
                let b = PulsanteScabo(titolo: "Prova", prefs: libreria.prefs)
                b.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
                b.frame = NSRect(origin: .zero, size: NSSize(width: 160, height: 34))
                let a = AspettoMac.risolto(libreria.prefs, per: try XCTUnwrap(b.appearance))
                let r = try immagine(b)
                let k = CGFloat(r.pixelsWide) / b.bounds.width
                func pixel(_ x: CGFloat, _ y: CGFloat) -> String {
                    let c = r.colorAt(x: Int(x * k), y: Int(y * k))!.usingColorSpace(.sRGB)!
                    return String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
                }
                let label = "\(scuro ? "scuro" : "chiaro") \(scelta)"
                let fondo = pixel(140, 17)
                let atteso = fill ? a.palette.fill : a.palette.page
                XCTAssertLessThan(WCAGContrast.ratio(fondo, atteso), 1.06, "\(label): fondo \(fondo), atteso \(atteso)")
                if !fill {
                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(pixel(80, 0.6), a.palette.page), 3, "\(label): il bordo stacca dal fondo")
                }
            }
        }
    }

    /// Il colore disegnato in un punto, dall'alto.
    private func disegnato(_ b: NSView, x: CGFloat, y: CGFloat) throws -> String {
        let r = try immagine(b), k = CGFloat(r.pixelsWide) / b.bounds.width
        let c = try XCTUnwrap(r.colorAt(x: Int(x * k), y: Int(y * k))?.usingColorSpace(.sRGB))
        return String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
    }

    /// Il colore che prevale nel mezzo del lato destro, lontano dalla scritta e dall'angolo chiaro.
    private func fondo(_ b: NSView) throws -> String { try disegnato(b, x: 140, y: b.bounds.midY) }

    /// Premuto si vede, e chiede di essere ridisegnato: durante il clic AppKit cambia la cella, non il pulsante.
    func test_pulsante_premuto_siVede() throws {
        for scuro in [true, false] {
            let b = PulsanteScabo(titolo: "Prova", prefs: libreria.prefs)
            b.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
            b.frame = NSRect(x: 0, y: 0, width: 160, height: 34)
            let w = NSWindow(contentRect: b.frame, styleMask: [.borderless], backing: .buffered, defer: true)   // mai sullo schermo
            w.isReleasedWhenClosed = false
            w.contentView?.addSubview(b)
            let riposo = try fondo(b)   // dentro la finestra: l'immagine prende il suo spazio colore
            b.needsDisplay = false
            b.cell?.highlight(true, withFrame: b.bounds, in: b)
            XCTAssertTrue(b.isHighlighted)
            XCTAssertTrue(b.needsDisplay)
            let premuto = try fondo(b)
            XCTAssertGreaterThan(WCAGContrast.ratio(riposo, premuto), 1.1, "scuro \(scuro)")
            b.cell?.highlight(false, withFrame: b.bounds, in: b)
            XCTAssertEqual(try fondo(b), riposo)
        }
    }

    /// Col solo contorno il pulsante principale, quello di Invio, si distingue ancora dal secondario; e ogni forma stacca anche dal
    /// fondo di sistema delle Impostazioni e della guida.
    func test_pulsante_formeSulFondoDiSistema() throws {
        for scuro in [true, false] {
            for contrasto in [false, true] {
                tratti(contrasto: contrasto)
                let aspetto = try XCTUnwrap(NSAppearance(named: scuro ? .darkAqua : .aqua))
                var sistema = ""
                aspetto.performAsCurrentDrawingAppearance {
                    let c = NSColor.windowBackgroundColor.usingColorSpace(.sRGB)!
                    sistema = String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
                }
                let p = AspettoMac.risolto(libreria.prefs, per: aspetto).palette
                let nome = "scuro \(scuro), contrasto \(contrasto), fondo \(sistema)"
                for (cosa, colore) in [("pieno", p.fill), ("bordo della tinta", p.accent), ("bordo dei comandi", p.controlBorder)] {
                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(colore, sistema), 3, "\(cosa): \(nome)")
                }
            }
        }
        tratti()
        setStoredButtonFill(libreria.prefs, .outlined)
        for scuro in [true, false] {
            let aspetto = try XCTUnwrap(NSAppearance(named: scuro ? .darkAqua : .aqua))
            let p = AspettoMac.risolto(libreria.prefs, per: aspetto).palette
            // Il bordo del principale è della tinta, e a due punti dall'orlo c'è ancora; quello del secondario è dei comandi, e lì è già finito.
            for (secondario, orlo, dentro) in [(false, p.accent, p.accent), (true, p.controlBorder, p.page)] {
                let b = PulsanteScabo(titolo: "Prova", prefs: libreria.prefs, secondario: secondario)
                b.appearance = aspetto
                b.frame = NSRect(x: 0, y: 0, width: 160, height: 34)
                for (y, atteso) in [(CGFloat(0.6), orlo), (2.3, dentro)] {
                    let c = try disegnato(b, x: 80, y: y)
                    XCTAssertLessThan(WCAGContrast.ratio(c, atteso), 1.06, "secondario \(secondario), scuro \(scuro), a \(y): \(c), atteso \(atteso)")
                }
            }
        }
    }

    // MARK: La lettura

    private func finestraDiLettura() -> FinestraLettura {
        let doc = libreria.service.store.addDocument(title: "Libro di prova", sourceFileName: "prova.pdf", sourcePageCount: 3)
        let segmenti = (0..<20).map {
            ContentSegment(id: "node_\($0)", role: $0.isMultiple(of: 7) ? "HEADING_2" : "BODY", text: "Paragrafo \($0): il mulino, la strada e i campi.",
                           lengthCategory: "", acousticIntro: "")
        }
        let content = PaginatedContent(pages: [ContentPage(pageNumber: 1, segments: segmenti)], totalSegments: segmenti.count)
        return FinestraLettura(documento: doc, lettura: LibraryReading(content: content, pageMap: [:], doctrineContent: nil, quickConsultTree: nil), libreria: libreria)
    }

    func test_lettura_nellaTavolozza_senzaDecorazioni() throws {
        let f = finestraDiLettura()
        let w = try XCTUnwrap(f.window)
        w.appearance = NSAppearance(named: .darkAqua)
        f.vista.aggiornaColori()
        XCTAssertTrue(discendenti(try XCTUnwrap(w.contentView)).allSatisfy { !($0 is DecorationView) })
        let a = AspettoMac.risolto(libreria.prefs, per: w.effectiveAppearance)
        XCTAssertEqual(f.vista.colori.fondo, AspettoMac.colore(a.palette.page))
        XCTAssertNotEqual(f.vista.colori.titoli, f.vista.colori.testo, "i titoli nel colore dell'atmosfera")
        let prima = f.vista.colori.testo
        // Una scelta nelle Impostazioni vale subito, a libro aperto, e non tocca ciò che si sente.
        let detto = (0..<f.vista.conteggio).map { f.vista.testoPronunciato($0) }
        setStoredTextBrightness(libreria.prefs, .soft)
        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
        aspetta(2) { f.vista.colori.testo != prima }
        XCTAssertNotEqual(f.vista.colori.testo, prima)
        XCTAssertEqual((0..<f.vista.conteggio).map { f.vista.testoPronunciato($0) }, detto)
        f.close()
    }

    // MARK: Le Impostazioni

    /// Sceglie una voce come fa chi la prende dal menu aperto: è il menu a mandare la sua azione, se ce l'ha.
    private func scegli(_ voce: Int, in menu: NSPopUpButton) {
        menu.selectItem(at: voce)
        menu.sendAction(menu.action, to: menu.target)
    }

    func test_impostazioni_leScelte_conLeParoleDelliPad() throws {
        let p = InMemoryKeyValueStore()
        let w = FinestraImpostazioni(prefs: p)
        XCTAssertEqual(w.aspetto.count, 4)
        for (menu, domanda) in zip(w.aspetto, AppearanceWording.questions(in: p)) {
            XCTAssertEqual(menu.accessibilityLabel(), domanda.title)
            XCTAssertEqual(menu.itemTitles, domanda.options.map(\.name))
            XCTAssertEqual(menu.itemArray.map(\.subtitle), domanda.options.map(\.explanation))
            XCTAssertEqual(menu.indexOfSelectedItem, domanda.selectedIndex(in: p))
        }
        XCTAssertNil(p.getItem(PreferenceKeys.decorationLevel), "aprire le Impostazioni non scrive la scelta")
        var avvisi = 0
        let o = NotificationCenter.default.addObserver(forName: AspettoMac.cambiato, object: nil, queue: nil) { _ in avvisi += 1 }
        defer { NotificationCenter.default.removeObserver(o) }
        scegli(2, in: w.aspetto[1])
        XCTAssertEqual(getStoredAppearanceAxes(p).decorations, .none)
        XCTAssertEqual(avvisi, 1)
        w.close()
    }

    /// Il tema, in cima all'aspetto: le parole dell'iPad (col nome del Mac), vale subito, porta le altre scelte al suo inizio e lascia
    /// l'atmosfera; e l'atmosfera cambia ciò che si dice delle decorazioni piene.
    func test_impostazioni_ilTema_eLAtmosfera() throws {
        let p = InMemoryKeyValueStore()
        let w = FinestraImpostazioni(prefs: p)
        let temi = AppearanceThemes.all(device: "Mac")
        XCTAssertEqual(w.tema.itemTitles, temi.map(\.title))
        XCTAssertEqual(w.tema.itemArray.map(\.subtitle), temi.map(\.subtitle))
        XCTAssertEqual(w.tema.accessibilityLabel(), "Tema")
        XCTAssertTrue(temi[0].subtitle.contains("come il tuo Mac"), temi[0].subtitle)
        XCTAssertEqual(w.tema.indexOfSelectedItem, 0, "chi ha già l'app segue il sistema, come prima")
        XCTAssertNil(p.getItem(PreferenceKeys.appearanceSource), "aprire le Impostazioni non scrive niente")
        let piene = w.aspetto[1].item(at: 0)?.subtitle
        scegli(1, in: w.aspetto[0])
        XCTAssertEqual(getStoredAtmosphere(p), .ambra)
        XCTAssertNotEqual(w.aspetto[1].item(at: 0)?.subtitle, piene)
        let calma = try XCTUnwrap(temi.firstIndex { $0.preset == .calma })
        scegli(calma, in: w.tema)
        XCTAssertEqual(getStoredAppearanceSource(p), .appTheme)
        XCTAssertEqual(getStoredReadingPreset(p), .calma)
        XCTAssertEqual(w.aspetto.map(\.indexOfSelectedItem), [1, 2, 1, 0], "Ambra resta; nessuna decorazione, solo contorno, attenuata")
        // Richiudere il menu sul tema che c'è già non azzera le scelte fatte dopo.
        scegli(2, in: w.aspetto[3])
        scegli(calma, in: w.tema)
        XCTAssertEqual(getStoredAppearanceAxes(p).brightness, .maximum)
        XCTAssertEqual(w.aspetto.map(\.indexOfSelectedItem), [1, 2, 1, 2])
        w.close()
    }

    /// Il nome di una scelta sta accanto al suo menu, non dall'altra parte della finestra.
    func test_impostazioni_ilNomeAccantoAlMenu() throws {
        let w = FinestraImpostazioni(prefs: InMemoryKeyValueStore(), altezzaMassima: 2000)
        let v = try XCTUnwrap(w.window?.contentView)
        v.layoutSubtreeIfNeeded()
        let scritte = discendenti(v).compactMap { $0 as? NSTextField }
        var sinistre: Set<CGFloat> = [], larghezze: Set<CGFloat> = []
        for menu in [w.tema] + w.aspetto {
            let nome = try XCTUnwrap(scritte.first { $0.stringValue == menu.accessibilityLabel() })
            let a = nome.convert(nome.bounds, to: v), b = menu.convert(menu.bounds, to: v)
            // La colonna è larga quanto il nome più lungo, «Luminosità del testo»: di più non serve.
            XCTAssertLessThan(b.minX - (a.minX + nome.intrinsicContentSize.width), 130, nome.stringValue)
            sinistre.insert(b.minX.rounded())
            larghezze.insert(b.width.rounded())
        }
        XCTAssertEqual(sinistre.count, 1, "i menu in colonna")
        XCTAssertEqual(larghezze.count, 1, "e larghi uguali")
        w.close()
    }

    /// Le scritte che VoiceOver incontra in una vista: gli elementi col ruolo di testo, dall'albero d'accessibilità.
    private func scritteDiVoiceOver(_ e: Any) -> [String] {
        guard let a = e as? NSAccessibilityProtocol else { return [] }
        let mia = a.accessibilityRole() == .staticText && a.isAccessibilityElement() ? [a.accessibilityValue() as? String ?? ""] : []
        return mia + (a.accessibilityChildren() ?? []).flatMap(scritteDiVoiceOver)
    }

    /// Il nome di ogni scelta dell'aspetto si sente una volta sola, dal suo menu: la scritta accanto è muta. Le altre scritte sono i titoli
    /// delle parti e le spiegazioni, una volta ciascuna, nell'ordine; la nota del tema sta fra il tema e le altre scelte.
    func test_impostazioni_iNomiDelleScelte_unaVoltaSola() throws {
        let w = FinestraImpostazioni(prefs: InMemoryKeyValueStore(), altezzaMassima: 2000)
        let v = try XCTUnwrap(w.window?.contentView)
        let scritte = scritteDiVoiceOver(v)
        for menu in [w.tema] + w.aspetto {
            let nome = try XCTUnwrap(menu.accessibilityLabel())
            XCTAssertFalse(nome.isEmpty)
            XCTAssertFalse(scritte.contains(nome), nome)
        }
        XCTAssertEqual(scritte, [ReadingSettingsWording.granularityTitle, Parole.granularitaSpiegazione, Parole.noteAVoceSpiegazione,
                                 Parole.impostazioniAspetto, Parole.impostazioniTemaSpiegazione, Parole.impostazioniAspettoSpiegazione,
                                 Parole.impostazioniGuida, Parole.impostazioniGuidaSpiegazione,
                                 Parole.impostazioniSviluppo, Parole.impostazioniMostraDiagnosticaSpiegazione])
        v.layoutSubtreeIfNeeded()
        func alto(_ x: NSView) -> CGFloat { v.isFlipped ? x.convert(x.bounds, to: v).minY : -x.convert(x.bounds, to: v).maxY }
        let nota = try XCTUnwrap(discendenti(v).compactMap { $0 as? NSTextField }.first { $0.stringValue == Parole.impostazioniTemaSpiegazione })
        XCTAssertGreaterThan(alto(nota), alto(w.tema))
        XCTAssertLessThan(alto(nota), alto(w.aspetto[0]))
        w.close()
    }

    /// La schermata delle scansioni, misurata con VoiceOver vero il 22 dicembre 2026. La domanda è il nome del gruppo di pulsanti, e la sua
    /// scritta è muta: prima si sentiva due volte. La descrizione di ogni lettore invece si sente dalla sua scritta, e solo da lì: del
    /// pulsante VoiceOver dice il titolo, cioè il nome. Ammutolita, sparirebbe.
    func test_scansioni_laDomandaUnaVolta_eLeDescrizioniRestano() throws {
        let lettori = [LettoreDisponibile(id: "apple", nome: "lettore di prova uno", descrizione: "veloce", installato: true, secondiAPagina: 0.4),
                       LettoreDisponibile(id: "glm", nome: "lettore di prova due", descrizione: "più preciso", installato: true, secondiAPagina: 12)]
        let s = SchermataScansione(nome: "Libro di prova", senzaTesto: 3, totale: 3, lettori: lettori, predefinito: "apple") {}
        let v = try XCTUnwrap(s.window?.contentView)
        let scritte = scritteDiVoiceOver(v)
        XCTAssertEqual(scritte, [ParoleScansioni.titolo, ParoleScansioni.spiegazione(nome: "Libro di prova", senzaTesto: 3, totale: 3),
                                 "Veloce. " + ParoleScansioni.stimaLibro(pagine: 3, secondiAPagina: 0.4),
                                 "Più preciso. " + ParoleScansioni.stimaLibro(pagine: 3, secondiAPagina: 12)])
        XCTAssertTrue(discendenti(v).contains { ($0 as? NSTextField)?.stringValue == ParoleScansioni.sceltaLettore }, "la domanda si vede")
        let gruppo = try XCTUnwrap(discendenti(v).first { $0.accessibilityRole() == .radioGroup })
        XCTAssertEqual(gruppo.accessibilityLabel(), ParoleScansioni.sceltaLettore)
        XCTAssertEqual(discendenti(gruppo).compactMap { ($0 as? NSButton)?.title }, ["Lettore di prova uno", "Lettore di prova due"])
        s.close()
    }

    // MARK: I temi (decisione 49)

    /// Il tema decide il chiaro e lo scuro di tutta l'app; «Segui il sistema» li restituisce al sistema.
    func test_tema_chiaroEScuroDiTuttaLApp() {
        let app = NSApplication.shared, prima = app.appearance
        defer { app.appearance = prima }
        let p = InMemoryKeyValueStore()
        for (preset, nome) in [(ReadingPreset.standard, NSAppearance.Name.darkAqua), (.comfort, .aqua), (.ipovisione, .darkAqua), (.calma, .darkAqua)] {
            applyReadingPreset(p, preset)
            AspettoMac.applicaTema(p, a: app)
            XCTAssertEqual(app.appearance?.name, nome, "\(preset)")
            XCTAssertEqual(app.appearance.map { AspettoMac.risolto(p, per: $0).isDark }, nome == .darkAqua, "\(preset): la tavolozza è d'accordo")
        }
        applyFollowSystem(p)
        AspettoMac.applicaTema(p, a: app)
        XCTAssertNil(app.appearance)
        XCTAssertNil(AspettoMac.tema(p))
        XCTAssertEqual(AspettoMac.misure(p), MisureMac(), "senza un tema le misure sono quelle di sempre")
    }

    /// Ogni tema mantiene ciò che promette, nel libro, senza cambiare una parola di ciò che si sente; e chi leggeva resta dov'era.
    func test_lettura_neiTemi_promesseMantenute_stesseParole() throws {
        let f = finestraDiLettura()
        let w = try XCTUnwrap(f.window)
        w.appearance = NSAppearance(named: .darkAqua)
        w.setContentSize(NSSize(width: 700, height: 300))
        w.contentView?.layoutSubtreeIfNeeded()
        f.vista.aggiornaColori()
        XCTAssertEqual(f.vista.altezzaRiga, 28)
        f.vista.spostaFuoco(a: 9, origine: .tastiera)
        let detto = (0..<f.vista.conteggio).map { f.vista.testoPronunciato($0) }
        func applica(_ preset: ReadingPreset) {
            applyReadingPreset(libreria.prefs, preset)
            NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
            f.vista.aggiornaColori()
        }
        func dallAlto(_ i: Int) -> CGFloat { f.vista.rettangolo(i).minY - f.vista.visibleRect.minY }
        // Chi legge un elemento a metà della finestra lo ritrova alla stessa altezza, con le righe più alte o più basse.
        f.vista.scroll(NSPoint(x: 0, y: f.vista.rettangolo(6).minY))
        let altezza = dallAlto(9)
        XCTAssertGreaterThan(altezza, 40)
        applica(.comfort)
        XCTAssertEqual(dallAlto(9), altezza, accuracy: 1)
        applica(.standard)
        XCTAssertEqual(dallAlto(9), altezza, accuracy: 1)
        // Chi ha scorso lontano dal fuoco resta sulle righe che guardava.
        f.vista.spostaFuoco(a: 17, origine: .tastiera)
        f.vista.scroll(.zero)
        applica(.ipovisione)
        XCTAssertEqual(f.vista.visibleRect.minY, 0, accuracy: 1)
        XCTAssertEqual(f.vista.fuoco, 17)
        applica(.standard)
        f.vista.spostaFuoco(a: 9, origine: .tastiera)
        for preset in ReadingPreset.allCases {
            applica(preset)
            let c = f.vista.colori, nome = "\(preset)"
            XCTAssertEqual((0..<f.vista.conteggio).map { f.vista.testoPronunciato($0) }, detto, nome)
            XCTAssertEqual(f.vista.frame.height, CGFloat(f.vista.conteggio) * f.vista.altezzaRiga, accuracy: 0.5, nome)
            XCTAssertEqual(f.vista.fuoco, 9, nome)
            XCTAssertTrue(f.vista.visibleRect.contains(f.vista.rettangolo(9).insetBy(dx: 2, dy: 1)), "\(nome): l'elemento in lettura resta in vista")
            switch preset {
            case .standard: XCTAssertEqual(c.misure, MisureMac(), nome)
            case .comfort: XCTAssertGreaterThan(c.misure.rigaLibro, 28, "più spazio fra le righe")
            case .ipovisione:
                XCTAssertGreaterThanOrEqual(c.misure.corpoLibro, 24, "testo molto grande")
                XCTAssertTrue(c.misure.separatori, "elementi ben distinti")
            case .calma:
                XCTAssertLessThan(c.fuoriDalFuoco, 1, "un elemento alla volta")
                XCTAssertEqual(c.titoli, c.testo, "accenti spenti")
            }
        }
        f.close()
    }

    /// Nel tema «Calma» il testo attenuato si vede attenuato, e tiene comunque il contrasto minimo sulla pagina.
    func test_lettura_calma_attenuatoMaLeggibile() throws {
        for atmosfera in Atmosphere.allCases {
            let p = InMemoryKeyValueStore()
            setStoredAtmosphere(p, atmosfera)
            applyReadingPreset(p, .calma)
            let scuro = try XCTUnwrap(NSAppearance(named: .darkAqua))
            let c = AspettoMac.lettura(p, per: scuro), stile = resolvedReadingStyle(p, traits: AspettoMac.tratti(scuro))
            let visto = WCAGContrast.mix(stile.colors.background, stile.colors.textPrimary, Double(c.fuoriDalFuoco))
            XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(visto, stile.colors.background), 4.5, "\(atmosfera)")
        }
    }

    /// Lo stesso, sul disegno: la riga che si legge è piena e le altre attenuate; chi scorre lontano col trackpad trova tutto pieno, e
    /// tornando ritrova l'attenuazione. La barra del fuoco sta nella zona che si ridisegna quando il fuoco si sposta.
    func test_lettura_calma_attenuaSoloAccantoAlFuoco() throws {
        applyReadingPreset(libreria.prefs, .calma)
        let f = finestraDiLettura(), v = f.vista
        let w = try XCTUnwrap(f.window)
        w.appearance = NSAppearance(named: .darkAqua)
        w.setContentSize(NSSize(width: 700, height: 160))
        w.contentView?.layoutSubtreeIfNeeded()
        v.aggiornaColori()
        /// Quanto stacca dal fondo il punto più chiaro della riga, a destra della barra del fuoco.
        func stacco(_ i: Int) throws -> Double {
            let zona = v.rettangolo(i).insetBy(dx: 4, dy: 2)
            let rep = try XCTUnwrap(v.bitmapImageRepForCachingDisplay(in: zona))
            v.cacheDisplay(in: zona, to: rep)
            var piu = 1.0
            let fondo = esa(v.colori.fondo)
            for y in 0..<rep.pixelsHigh { for x in stride(from: 0, to: min(rep.pixelsWide, 400), by: 1) {
                if let c = rep.colorAt(x: x, y: y) { piu = max(piu, WCAGContrast.ratio(esa(c), fondo)) }
            } }
            return piu
        }
        // Dall'apertura, senza che nessuno abbia mosso il fuoco.
        XCTAssertEqual(v.fuoco, 0)
        XCTAssertTrue(v.attenua)
        let pieno = try stacco(0), attenuato = try stacco(2)
        XCTAssertTrue(v.attenuata, "com'è stato disegnato")
        XCTAssertLessThan(attenuato, pieno * 0.8)
        XCTAssertGreaterThanOrEqual(attenuato, 4.4)
        // Le righe fuori vista si disegnano, se AppKit le chiede: scorrendo le mostra com'erano.
        XCTAssertGreaterThan(try stacco(15), 4.4)
        // Un salto lontano dal fuoco: la vista chiede il disegno nuovo, e il testo è tutto pieno.
        v.needsDisplay = false
        v.scroll(NSPoint(x: 0, y: v.rettangolo(12).minY))
        XCTAssertEqual(v.fuoco, 0)
        XCTAssertFalse(v.attenua)
        XCTAssertTrue(v.needsDisplay, "si ridisegna")
        XCTAssertGreaterThan(try stacco(12), pieno * 0.9)
        v.needsDisplay = false
        v.scroll(.zero)
        XCTAssertTrue(v.attenua)
        XCTAssertTrue(v.needsDisplay, "si ridisegna")
        XCTAssertLessThan(try stacco(2), pieno * 0.8)
        // Il fuoco che si sposta ridisegna le due righe per intero, barra compresa.
        let zone = v.zoneDaRidisegnare(da: 3, a: 4)
        for i in [3, 4] {
            XCTAssertTrue(zone.contains { $0.contains(v.barraDelFuoco(i)) && $0.contains(v.rettangolo(i)) }, "\(i)")
        }
        XCTAssertEqual(v.zoneDaRidisegnare(da: nil, a: 4).count, 1)
        f.close()
    }

    /// Un titolo lungo va su due righe, e se non basta finisce coi puntini: non si taglia a metà parola senza dirlo.
    func test_home_titoloLungo_dueRighe() throws {
        let h = home(libri: [String(repeating: "Il mulino e la strada lungo il fiume ", count: 6)])
        let tabella = try XCTUnwrap(discendenti(h.pila).compactMap { $0 as? NSTableView }.first)
        for preset in [ReadingPreset.standard, .ipovisione] {
            applyReadingPreset(libreria.prefs, preset)
            NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
            aspetta(2) { tabella.rowHeight == AspettoMac.misure(self.libreria.prefs).rigaElenco }
            let cella = try XCTUnwrap(tabella.view(atColumn: 0, row: 0, makeIfNecessary: true) as? CellaLibro)
            cella.layoutSubtreeIfNeeded()
            let testo = try XCTUnwrap(cella.textField), riga = try XCTUnwrap(testo.font).boundingRectForFont.height
            XCTAssertGreaterThan(testo.frame.height, riga * 1.4, "\(preset): due righe")
            XCTAssertLessThanOrEqual(testo.frame.height, tabella.rowHeight, "\(preset): dentro la riga")
            XCTAssertLessThanOrEqual(testo.frame.maxX, cella.bounds.width, "\(preset)")
            XCTAssertTrue(testo.cell?.truncatesLastVisibleLine == true)
        }
        h.close()
    }

    /// Col testo grande l'elenco dei libri e i pulsanti crescono, e tornano com'erano.
    func test_home_colTestoGrande() throws {
        let h = home(libri: ["Libro di prova"])
        let tabella = try XCTUnwrap(discendenti(h.pila).compactMap { $0 as? NSTableView }.first)
        // Il pulsante vero della barra, nella finestra già aperta.
        let voci = try XCTUnwrap(h.window?.toolbar?.items)
        let b = try XCTUnwrap(voci.compactMap { $0.view as? PulsanteScabo }.first), prima = b.intrinsicContentSize
        XCTAssertEqual(tabella.rowHeight, 52)
        let detta = libreria.rigaDelLibro(try XCTUnwrap(libreria.libri().first))
        applyReadingPreset(libreria.prefs, .ipovisione)
        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
        aspetta(2) { tabella.rowHeight != 52 }
        XCTAssertGreaterThan(tabella.rowHeight, 60)
        XCTAssertGreaterThan(b.intrinsicContentSize.height, prima.height)
        XCTAssertGreaterThan(b.intrinsicContentSize.width, prima.width)
        let cella = try XCTUnwrap(tabella.view(atColumn: 0, row: 0, makeIfNecessary: true) as? CellaLibro)
        XCTAssertEqual(cella.accessibilityValue() as? String, detta)
        XCTAssertGreaterThan(try XCTUnwrap(cella.textField?.font).pointSize, 20)
        applyFollowSystem(libreria.prefs)
        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
        aspetta(2) { tabella.rowHeight == 52 }
        XCTAssertEqual(tabella.rowHeight, 52)
        XCTAssertEqual(b.intrinsicContentSize, prima)
    }

    /// Cambiando tema con la finestra aperta, la barra dà a ogni pulsante lo spazio della sua scritta: con «Testo grande» «Importa un
    /// documento» si vedeva a metà (trovato sulla fotografia, 21 dicembre 2026).
    func test_barra_pulsantiInteriAlCambioDiTema() throws {
        let h = home(misura: NSSize(width: 800, height: 600))
        let w = try XCTUnwrap(h.window)
        w.orderFront(nil)
        defer { h.close() }
        let pulsanti = try XCTUnwrap(w.toolbar?.items).compactMap { $0.view as? PulsanteScabo }
        XCTAssertEqual(pulsanti.count, 2)
        for preset in [nil, ReadingPreset.ipovisione, .calma, .ipovisione, nil] {
            if let preset { applyReadingPreset(libreria.prefs, preset) } else { applyFollowSystem(libreria.prefs) }
            NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
            func interi() -> Bool { pulsanti.allSatisfy { $0.window != nil && $0.frame.width >= $0.intrinsicContentSize.width - 0.5 } }
            aspetta(2) { interi() }
            for b in pulsanti {
                XCTAssertGreaterThanOrEqual(b.frame.width, b.intrinsicContentSize.width - 0.5, "\(String(describing: preset)): «\(b.title)» tagliato")
                XCTAssertGreaterThanOrEqual(b.frame.height, b.intrinsicContentSize.height - 0.5, "\(String(describing: preset)): «\(b.title)» basso")
            }
        }
    }

    // MARK: Il primo avvio (decisione 49)

    /// La domanda è solo per chi è nuovo: basta un segno qualsiasi di una versione di prima, e non compare.
    func test_primoAvvio_soloPerChiENuovo() {
        let nessuno: (String) -> Bool = { _ in false }
        XCTAssertTrue(FinestraPrimoAvvio.eNuovo(InMemoryKeyValueStore(), libri: 0, segno: nessuno))
        XCTAssertFalse(FinestraPrimoAvvio.eNuovo(InMemoryKeyValueStore(), libri: 1, segno: nessuno), "ha già un libro")
        XCTAssertFalse(FinestraPrimoAvvio.eNuovo(InMemoryKeyValueStore(), libri: 0, segno: { $0 == "NSWindow Frame home" }), "ha già aperto l'app")
        for (chiave, valore) in [(GuidaMac.Chiavi.proposta, "1"), (PreferenceKeys.granularityLevel, "fine"), (PreferenceKeys.decorationLevel, "none"),
                                 (PreferenceKeys.firstOpenCompleted, "1")] {
            XCTAssertFalse(FinestraPrimoAvvio.eNuovo(InMemoryKeyValueStore([chiave: valore]), libri: 0, segno: nessuno), chiave)
        }
        // Uscito a metà: la finestra della Home può aver lasciato il suo segno, e un tema può essere già provato. La domanda torna.
        let aMeta = InMemoryKeyValueStore([FinestraPrimoAvvio.chiaveInCorso: "1", PreferenceKeys.appearanceSource: "appTheme"])
        XCTAssertTrue(FinestraPrimoAvvio.eNuovo(aMeta, libri: 0, segno: { _ in true }))
        setStoredFirstOpenCompleted(aMeta, true)
        XCTAssertFalse(FinestraPrimoAvvio.eNuovo(aMeta, libri: 0, segno: nessuno))
    }

    /// Cinque temi con le parole dell'iPad, dette per intero; si parte da «Segui il sistema»; una scelta vale subito; «Continua» finisce una
    /// volta sola.
    func test_primoAvvio_sceglieEContinua() throws {
        let p = InMemoryKeyValueStore()
        var finite = 0
        let f = FinestraPrimoAvvio(prefs: p) { finite += 1 }
        let w = try XCTUnwrap(f.window)
        XCTAssertFalse(w.styleMask.contains(.closable), "una scelta si fa, come sull'iPad")
        XCTAssertEqual(w.title, "Come vuoi leggere?")
        let temi = AppearanceThemes.all(device: "Mac")
        XCTAssertEqual(f.scelte.map { $0.accessibilityLabel() }, temi.map(\.spoken))
        XCTAssertEqual(f.scelte.map(\.state), [.on, .off, .off, .off, .off])
        XCTAssertTrue(w.initialFirstResponder === f.scelte[0])
        XCTAssertEqual(f.continua.keyEquivalent, "\r")
        // Ogni scritta che non sia già detta da un pulsante la trova VoiceOver, una volta sola.
        XCTAssertEqual(scritteDiVoiceOver(try XCTUnwrap(w.contentView)), [AppearanceThemes.chooserIntro, Parole.primoAvvioDopo])
        let k = try XCTUnwrap(temi.firstIndex { $0.preset == .comfort })
        f.scegli(f.scelte[k])
        XCTAssertEqual(getStoredReadingPreset(p), .comfort)
        XCTAssertEqual(f.scelte.map(\.state).filter { $0 == .on }.count, 1)
        XCTAssertFalse(getStoredFirstOpenCompleted(p), "finché non si preme «Continua»")
        f.conferma(nil)
        f.conferma(nil)
        XCTAssertTrue(getStoredFirstOpenCompleted(p))
        XCTAssertEqual(finite, 1)
        XCTAssertFalse(FinestraPrimoAvvio.eNuovo(p, libri: 0, segno: { _ in false }))
    }

    /// Le frecce passano da un tema all'altro e si fermano ai capi. Il tasto vero, dato al pulsante a fuoco e alla finestra senza fuoco.
    func test_primoAvvio_leFrecce() throws {
        let p = InMemoryKeyValueStore()
        let f = FinestraPrimoAvvio(prefs: p) {}
        let w = try XCTUnwrap(f.window)
        func premi(_ codice: UInt16, _ carattere: Int) throws {
            let s = String(try XCTUnwrap(UnicodeScalar(carattere)))
            let e = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [.numericPad, .function], timestamp: 0, windowNumber: w.windowNumber,
                                                   context: nil, characters: s, charactersIgnoringModifiers: s, isARepeat: false, keyCode: codice))
            try XCTUnwrap(w.firstResponder).keyDown(with: e)
        }
        func giu() throws { try premi(125, NSDownArrowFunctionKey) }
        func su() throws { try premi(126, NSUpArrowFunctionKey) }
        func scelto() -> Int? { f.scelte.firstIndex { $0.state == .on } }
        for partenza in [f.scelte[0] as NSResponder, w] {
            f.scegli(f.scelte[0])
            XCTAssertTrue(w.makeFirstResponder(partenza === w ? nil : partenza))
            try su()
            XCTAssertEqual(scelto(), 0, "in cima ci si ferma")
            try giu(); try giu()
            XCTAssertEqual(scelto(), 2)
            XCTAssertTrue(w.firstResponder === f.scelte[2], "il fuoco va col tema")
            XCTAssertEqual(getStoredReadingPreset(p), .comfort)
            try su()
            XCTAssertEqual(scelto(), 1)
            for _ in 0..<6 { try giu() }
            XCTAssertEqual(scelto(), 4, "in fondo ci si ferma")
        }
        // Dal tema a fuoco, se non è quello scelto; e su «Continua» la scelta non si tocca.
        f.scegli(f.scelte[0])
        XCTAssertTrue(w.makeFirstResponder(f.scelte[2]))
        try giu()
        XCTAssertEqual(scelto(), 3)
        XCTAssertTrue(w.makeFirstResponder(f.continua))
        try su()
        XCTAssertEqual(scelto(), 3)
        f.close()
    }

    /// Le finestre vestite dalla tavolozza: ogni scritta tiene il suo contrasto sul fondo, in ogni tema e in ogni atmosfera.
    func test_finestreVestite_contrastoInOgniTema() throws {
        // Anche con Aumenta contrasto (soglia 7), e le caselle oltre alle scritte (prima passata di revisione della terza tappa).
        for contrasto in [false, true] {
            tratti(contrasto: contrasto)
            for atmosfera in Atmosphere.allCases {
                for tema in AppearanceThemes.all(device: "Mac") {
                    for scuro in [true, false] {
                        let p = InMemoryKeyValueStore()
                        setStoredAtmosphere(p, atmosfera)
                        AppearanceThemes.apply(tema, to: p)
                        // Dalla terza tappa anche la Diagnostica è vestita con la tavolozza. I controllori restano vivi per tutta la misura.
                        let cartella = FileManager.default.temporaryDirectory.appendingPathComponent("aspetto-diagnostica-\(UUID().uuidString)")
                        let controllori: [NSWindowController] = [FinestraImpostazioni(prefs: p, altezzaMassima: 2000), FinestraPrimoAvvio(prefs: p) {},
                                                                 FinestraDiagnostica(diagnostica: Diagnostica(prefs: p, cartella: cartella), prefs: p)]
                        try withExtendedLifetime(controllori) {
                            for w in controllori.compactMap(\.window) {
                                w.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
                                NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
                                let risolto = AspettoMac.risolto(p, per: w.effectiveAppearance)
                                let soglia = risolto.family == .black || contrasto ? 7.0 : 4.5
                                let nome = "\(atmosfera) \(tema.title) scuro \(scuro) contrasto \(contrasto)"
                                let scritte = discendenti(w.contentView!).compactMap { $0 as? NSTextField }
                                XCTAssertFalse(scritte.isEmpty, "\(nome): nessuna scritta in «\(w.title)»")
                                for t in scritte {
                                    let c = WCAGContrast.ratio(esa(try XCTUnwrap(t.textColor)), esa(w.backgroundColor))
                                    XCTAssertGreaterThanOrEqual(c, soglia, "\(nome): \(t.stringValue.prefix(30))")
                                }
                                // Le scritte delle caselle e dei pulsanti d'opzione, colorate da `vesti`.
                                for b in discendenti(w.contentView!).compactMap({ $0 as? NSButton }) where !(b is PulsanteScabo) && !(b is NSPopUpButton) && !b.title.isEmpty {
                                    guard let colore = b.attributedTitle.attribute(.foregroundColor, at: 0, effectiveRange: nil) as? NSColor else {
                                        XCTFail("\(nome): «\(b.title)» senza il colore della tavolozza")
                                        continue
                                    }
                                    XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(esa(colore), esa(w.backgroundColor)), soglia, "\(nome): \(b.title.prefix(30))")
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    /// Il chiaro e lo scuro del sistema che cambiano a finestra aperta, senza nessun altro avviso: Impostazioni, primo avvio e guida se ne
    /// accorgono da sole.
    func test_finestreVestite_seguonoIlChiaroEScuroDelSistema() throws {
        let p = InMemoryKeyValueStore()
        let i = FinestraImpostazioni(prefs: p, altezzaMassima: 2000), a = FinestraPrimoAvvio(prefs: p) {}
        // Dalla terza tappa anche la Diagnostica.
        let cartella = FileManager.default.temporaryDirectory.appendingPathComponent("aspetto-diagnostica-\(UUID().uuidString)")
        let d = FinestraDiagnostica(diagnostica: Diagnostica(prefs: p, cartella: cartella), prefs: p)
        for w in [i.window!, a.window!, d.window!] {
            for scuro in [false, true, false] {
                let aspetto = try XCTUnwrap(NSAppearance(named: scuro ? .darkAqua : .aqua))
                w.appearance = aspetto
                let atteso = AspettoMac.risolto(p, per: aspetto).palette.page
                aspetta(2) { esa(w.backgroundColor) == atteso }
                XCTAssertEqual(esa(w.backgroundColor), atteso, "\(w.title) scuro \(scuro)")
            }
        }
        i.close(); a.close(); d.close()
    }

    private func esa(_ c: NSColor) -> String {
        let s = c.usingColorSpace(.sRGB)!
        return String(format: "#%02X%02X%02X", Int(round(s.redComponent * 255)), Int(round(s.greenComponent * 255)), Int(round(s.blueComponent * 255)))
    }

    /// Le Impostazioni stanno per intero sullo schermo del Mac del maintainer (740 punti liberi fra la barra dei menu e il Dock, meno la
    /// barra del titolo), senza scorrere: per VoiceOver la finestra resta fatta come sempre.
    func test_impostazioni_stannoSuUnPortatile() throws {
        for tema in AppearanceThemes.all(device: "Mac") {
            let p = InMemoryKeyValueStore()
            AppearanceThemes.apply(tema, to: p)
            let w = FinestraImpostazioni(prefs: p, altezzaMassima: 2000)
            let alta = try XCTUnwrap(w.window?.contentView).fittingSize.height
            print("RISULTATO impostazioni_altezza {\"tema\": \"\(tema.title)\", \"punti\": \(alta), \"schermo\": \(NSScreen.main?.visibleFrame.height ?? 0)}")
            XCTAssertLessThanOrEqual(alta, 702, tema.title)
            w.close()
        }
    }

    /// Il primo avvio su uno schermo basso: il contenuto scorre, e «Continua» si raggiunge anche col solo mouse.
    func test_primoAvvio_suUnoSchermoBasso_scorre() throws {
        let p = InMemoryKeyValueStore()
        let alta = FinestraPrimoAvvio(prefs: p, altezzaMassima: 2000) {}, bassa = FinestraPrimoAvvio(prefs: p, altezzaMassima: 400) {}
        XCTAssertFalse(alta.window?.contentView is NSScrollView)
        let area = try XCTUnwrap(bassa.window?.contentView as? NSScrollView)
        area.layoutSubtreeIfNeeded()
        XCTAssertEqual(area.frame.height, 400, accuracy: 1)
        XCTAssertEqual(area.contentView.bounds.minY, 0, "si comincia dalla domanda")
        XCTAssertEqual(try XCTUnwrap(area.documentView).frame.height, try XCTUnwrap(alta.window?.contentView).fittingSize.height, accuracy: 2)
        XCTAssertTrue(bassa.window!.makeFirstResponder(bassa.continua))
        XCTAssertTrue(area.contentView.bounds.contains(bassa.continua.convert(bassa.continua.bounds, to: area.contentView)))
        alta.close(); bassa.close()
    }

    /// Su uno schermo alto la finestra è fatta come sempre; su uno basso il contenuto scorre e non resta fuori niente. Per VoiceOver gli
    /// elementi e il loro ordine sono gli stessi.
    func test_impostazioni_suUnoSchermoBasso_scorrono() throws {
        func comandi(_ w: FinestraImpostazioni) -> [String] {
            discendenti(w.window!.contentView!).compactMap { $0.accessibilityIdentifier() }.filter { $0.hasPrefix("impostazioni.") }
        }
        let p = InMemoryKeyValueStore()
        let alta = FinestraImpostazioni(prefs: p, altezzaMassima: 2000), bassa = FinestraImpostazioni(prefs: p, altezzaMassima: 500)
        XCTAssertFalse(alta.window?.contentView is NSScrollView)
        let area = try XCTUnwrap(bassa.window?.contentView as? NSScrollView)
        XCTAssertEqual(area.frame.height, 500, accuracy: 1)
        area.layoutSubtreeIfNeeded()
        let altezza = try XCTUnwrap(alta.window?.contentView).fittingSize.height
        XCTAssertEqual(try XCTUnwrap(area.documentView).frame.height, altezza, accuracy: 2)
        XCTAssertEqual(area.contentView.bounds.minY, 0, "si comincia dall'alto")
        XCTAssertEqual(comandi(alta).last, "impostazioni.diagnostica")
        XCTAssertEqual(comandi(alta), comandi(bassa))
        // L'ultimo comando, raggiunto con la tastiera, viene in vista.
        XCTAssertTrue(bassa.window!.makeFirstResponder(bassa.diagnostica))
        let dove = bassa.diagnostica.convert(bassa.diagnostica.bounds, to: area.contentView)
        XCTAssertTrue(area.contentView.bounds.contains(dove), "\(dove) in \(area.contentView.bounds)")
        // La stessa finestra riaperta su schermi diversi: alta, bassa, alta, bassa. I comandi restano tutti, al loro posto.
        let misura = try XCTUnwrap(alta.misura), nomi = comandi(alta)
        for spazio in [CGFloat(500), 2000, 420] {
            misura.massima = spazio
            misura.disponi()
            let v = try XCTUnwrap(alta.window?.contentView)
            v.layoutSubtreeIfNeeded()
            XCTAssertEqual(v is NSScrollView, spazio < 2000, "\(spazio)")
            XCTAssertEqual(comandi(alta), nomi, "\(spazio)")
            XCTAssertEqual(v.frame.height, min(spazio, altezza), accuracy: 2, "\(spazio)")
        }
        alta.close(); bassa.close()
    }

    // MARK: Le fotografie

    /// Ogni tema in ogni atmosfera: la finestra principale coi libri, un libro aperto, le Impostazioni e il primo avvio.
    func test_fotografieDeiTemi() throws {
        guard ProcessInfo.processInfo.environment["SCABO_FOTO_MAC"] != nil else { throw XCTSkip("a richiesta: SCABO_FOTO_MAC=<cartella>") }
        for nome in ["Libro di prova uno", "Libro di prova due", "Libro di prova tre"] {
            libreria.service.store.addDocument(title: nome, sourceFileName: "prova.pdf", sourcePageCount: 3)
        }
        func scatta(_ w: NSWindow?, _ nome: String) throws {
            w?.contentView?.superview?.layoutSubtreeIfNeeded()
            try fotografa(try XCTUnwrap(w?.contentView?.superview), nome)
        }
        for atmosfera in Atmosphere.allCases {
            setStoredAtmosphere(libreria.prefs, atmosfera)
            for (k, tema) in AppearanceThemes.all(device: "Mac").enumerated() {
                AppearanceThemes.apply(tema, to: libreria.prefs)
                for scuro in k == 0 ? [true, false] : [k != 2] {
                    let segno = "\(atmosfera.rawValue)_\(["sistema", "standard", "comfort", "ipovisione", "calma"][k])_\(scuro ? "scuro" : "chiaro")"
                    let h = home(scuro: scuro)
                    if getStoredAppearanceAxes(libreria.prefs).decorations != .none { aspetta { h.pila.decorazione.decoration.artwork != nil } }
                    try scatta(h.window, "home_\(segno)")
                    let f = finestraDiLettura()
                    f.window?.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
                    f.vista.aggiornaColori()
                    f.vista.spostaFuoco(a: 3, origine: .tastiera)
                    try scatta(f.window, "lettura_\(segno)")
                    f.close()
                    libreria.libri().filter { $0.title == "Libro di prova" }.forEach { libreria.service.store.deleteDocumentFromArchive(id: $0.id) }
                    let i = FinestraImpostazioni(prefs: libreria.prefs, altezzaMassima: 2000), a = FinestraPrimoAvvio(prefs: libreria.prefs) {}
                    for (w, nome) in [(i.window, "impostazioni"), (a.window, "primoavvio")] {
                        w?.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
                        NotificationCenter.default.post(name: AspettoMac.cambiato, object: nil)
                        try scatta(w, "\(nome)_\(segno)")
                    }
                }
            }
        }
    }

    func test_fotografie() throws {
        guard ProcessInfo.processInfo.environment["SCABO_FOTO_MAC"] != nil else { throw XCTSkip("a richiesta: SCABO_FOTO_MAC=<cartella>") }
        let nomi = ["Libro di prova uno", "Libro di prova due", "Libro di prova tre"]
        for (n, (scuro, livello, pulsanti)) in [(true, DecorationLevel.full, ButtonFill.filled), (false, .full, .filled), (true, .discrete, .outlined),
                                                (true, .full, .filled)].enumerated() {
            tratti(contrasto: n == 3)
            let segno = n == 3 ? "_contrasto" : ""
            setStoredDecorationLevel(libreria.prefs, livello)
            setStoredButtonFill(libreria.prefs, pulsanti)
            let h = home(libri: n == 0 ? nomi : [], scuro: scuro)
            aspetta { h.pila.decorazione.decoration.artwork != nil }
            h.window?.contentView?.superview?.layoutSubtreeIfNeeded()
            try fotografa(try XCTUnwrap(h.window?.contentView?.superview), "home_\(scuro ? "scuro" : "chiaro")_\(livello)_\(pulsanti)\(segno)")
            let i = FinestraImpostazioni(prefs: libreria.prefs)
            i.window?.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
            i.window?.contentView?.layoutSubtreeIfNeeded()
            try fotografa(try XCTUnwrap(i.window?.contentView?.superview), "impostazioni_\(scuro ? "scuro" : "chiaro")_\(pulsanti)\(segno)")
            i.close()
            let f = finestraDiLettura()
            f.window?.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
            f.vista.aggiornaColori()
            f.window?.contentView?.layoutSubtreeIfNeeded()
            try fotografa(try XCTUnwrap(f.window?.contentView?.superview), "lettura_\(scuro ? "scuro" : "chiaro")_\(n)")
            f.close()
        }
    }
}
