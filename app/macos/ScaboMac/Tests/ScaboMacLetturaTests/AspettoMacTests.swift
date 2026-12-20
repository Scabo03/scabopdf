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

    /// Accanto a un libro aperto la Home sta ferma: si muove solo da finestra principale.
    func test_home_fermaSeNonEPrincipale() throws {
        let h = home()
        XCTAssertFalse(try XCTUnwrap(h.window).isMainWindow)
        h.aggiornaAspetto()
        XCTAssertFalse(h.pila.decorazione.isScreenVisible)
    }

    /// A richiesta (`SCABO_FINESTRE_VERE=1`), perché apre finestre e prende il fuoco: la Home si muove da finestra principale, si ferma
    /// quando si apre un libro accanto e sotto un foglio, e riprende dopo.
    func test_home_finestreVere_siMuoveSoloDaPrincipale() throws {
        guard ProcessInfo.processInfo.environment["SCABO_FINESTRE_VERE"] == "1" else { throw XCTSkip("a richiesta: apre finestre sullo schermo") }
        NSApplication.shared.setActivationPolicy(.regular)
        NSApp.activate()
        let h = home(libri: ["Libro di prova"])
        let w = try XCTUnwrap(h.window)
        w.makeKeyAndOrderFront(nil)
        aspetta { w.isMainWindow && h.pila.decorazione.isScreenVisible }
        XCTAssertTrue(h.pila.decorazione.isScreenVisible, "da principale si muove")
        let f = finestraDiLettura()
        f.window?.makeKeyAndOrderFront(nil)
        aspetta { !h.pila.decorazione.isScreenVisible }
        XCTAssertFalse(h.pila.decorazione.isScreenVisible, "accanto a un libro sta ferma")
        f.close()
        w.makeKeyAndOrderFront(nil)
        aspetta { h.pila.decorazione.isScreenVisible }
        XCTAssertTrue(h.pila.decorazione.isScreenVisible, "chiuso il libro riprende")
        let foglio = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 300, height: 120), styleMask: [.titled], backing: .buffered, defer: false)
        foglio.isReleasedWhenClosed = false
        w.beginSheet(foglio)
        aspetta { !h.pila.decorazione.isScreenVisible }
        XCTAssertFalse(h.pila.decorazione.isScreenVisible, "sotto un foglio sta ferma")
        w.endSheet(foglio)
        aspetta { h.pila.decorazione.isScreenVisible }
        XCTAssertTrue(h.pila.decorazione.isScreenVisible)
        XCTAssertEqual(w.contentView?.frame.size, h.pila.frame.size)
        w.orderOut(nil)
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
    }

    // MARK: Il pulsante

    /// Il fondo, la scritta e il bordo di ogni forma, misurati sull'immagine disegnata.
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

    /// Il colore che prevale nel mezzo del lato destro, lontano dalla scritta e dall'angolo chiaro.
    private func fondo(_ b: NSView) throws -> String {
        let r = try immagine(b), k = CGFloat(r.pixelsWide) / b.bounds.width
        let c = try XCTUnwrap(r.colorAt(x: Int(140 * k), y: Int(b.bounds.midY * k))?.usingColorSpace(.sRGB))
        return String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
    }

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
        func disegno(_ secondario: Bool) throws -> Data {
            let b = PulsanteScabo(titolo: "Prova", prefs: libreria.prefs, secondario: secondario)
            b.frame = NSRect(x: 0, y: 0, width: 160, height: 34)
            return try XCTUnwrap(try immagine(b).representation(using: .png, properties: [:]))
        }
        XCTAssertNotEqual(try disegno(false), try disegno(true))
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

    func test_impostazioni_treScelte_conLeParoleDelliPad() throws {
        let p = InMemoryKeyValueStore()
        let w = FinestraImpostazioni(prefs: p)
        XCTAssertEqual(w.aspetto.count, 3)
        for (menu, domanda) in zip(w.aspetto, AppearanceWording.questions) {
            XCTAssertEqual(menu.accessibilityLabel(), domanda.title)
            XCTAssertEqual(menu.itemTitles, domanda.options.map(\.name))
            XCTAssertEqual(menu.itemArray.map(\.subtitle), domanda.options.map(\.explanation))
            XCTAssertEqual(menu.indexOfSelectedItem, domanda.selectedIndex(in: p))
        }
        XCTAssertNil(p.getItem(PreferenceKeys.decorationLevel), "aprire le Impostazioni non scrive la scelta")
        var avvisi = 0
        let o = NotificationCenter.default.addObserver(forName: AspettoMac.cambiato, object: nil, queue: nil) { _ in avvisi += 1 }
        defer { NotificationCenter.default.removeObserver(o) }
        w.aspetto[0].selectItem(at: 2)
        w.cambiaAspetto(w.aspetto[0])
        XCTAssertEqual(getStoredAppearanceAxes(p).decorations, .none)
        XCTAssertEqual(avvisi, 1)
        w.close()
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
        XCTAssertEqual(comandi(alta), comandi(bassa))
        // L'ultimo comando, raggiunto con la tastiera, viene in vista.
        XCTAssertTrue(bassa.window!.makeFirstResponder(bassa.diagnostica))
        let dove = bassa.diagnostica.convert(bassa.diagnostica.bounds, to: area.contentView)
        XCTAssertTrue(area.contentView.bounds.contains(dove), "\(dove) in \(area.contentView.bounds)")
        alta.close(); bassa.close()
    }

    // MARK: Le fotografie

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
