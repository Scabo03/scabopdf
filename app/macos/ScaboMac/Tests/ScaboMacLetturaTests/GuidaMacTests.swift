//
//  GuidaMacTests.swift
//  ScaboMacLetturaTests — la GUIDA con la voce sul Mac (decisione 47, giro «tutorial guidato con voce», 14 dicembre 2026):
//  il percorso del Mac col motore vero, il copione vero, il documento della guida passato dalla catena vera e finestre di
//  lettura vere; la voce è quella finta e breve (nessun audio), le domande modali sono sostituite dalle risposte della prova e
//  la finestra principale la sceglie la prova (in un processo di test nessuna finestra diventa principale da sola).
//  VoiceOver è spento: il percorso senza VoiceOver (la guida parla da sé). Il turno con VoiceOver è provato nel motore
//  (ScaboGuide, `GuideEngineTests`).
//
import AppKit
import ScaboChain
import ScaboCore
import ScaboGuide
import XCTest
@testable import ScaboMacLettura

/// L'app finta: la Home e le finestre di lettura aperte.
@MainActor
final class AppGuidaDiProva: AppPerLaGuida {
    let home = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 400, height: 300), styleMask: [.titled], backing: .buffered,
                        defer: false)
    var letture: [FinestraLettura] = []
    var principale: NSWindow?
    var finestraHome: NSWindow? { home }
    var finestreDiLettura: [FinestraLettura] { letture }
    func mostraLaHome() { principale = home }

    func chiudiLettura(_ f: FinestraLettura) {
        f.window?.close()
        letture.removeAll { $0 === f }
        principale = home
    }
}

/// Il presentatore che apre davvero la finestra di lettura, come quello dell'app.
@MainActor
final class PresentatoreGuidaDiProva: PresentatoreImportazione {
    private let app: AppGuidaDiProva
    private let libreria: LibreriaMac
    var errori: [String] = []

    init(app: AppGuidaDiProva, libreria: LibreriaMac) {
        self.app = app
        self.libreria = libreria
    }

    func elabora(fileURL: URL, nome: String, granularita: Int, dottrina: Bool, processore: DocumentProcessing, scansione: Bool,
                 esito: @escaping (DocumentProcessor.Outcome, String?) -> Void) {
        processore.process(fileURL: fileURL, sourceName: nome, granularityTarget: granularita, buildDoctrine: dottrina,
                           onProgress: { _ in },
                           completion: { o in esito(o, (processore as? DocumentProcessor)?.visualResourcesMissingReason) })
    }
    func chiediLibroGiaPresente(esistente: ArchivedDocument, copie: Int, scelta: @escaping (SceltaDoppione) -> Void) {
        scelta(.importaComeCopia)
    }
    func mostraErrore(_ messaggio: String) { errori.append(messaggio) }
    func apriLettura(documento: ArchivedDocument, lettura: LibraryReading) {
        let f = FinestraLettura(documento: documento, lettura: lettura, libreria: libreria, voiceOver: false)
        app.letture.append(f)
        f.showWindow(nil)
        app.principale = f.window
    }
}

@MainActor
final class GuidaMacTests: XCTestCase {
    private var radice: URL!
    private var libreria: LibreriaMac!
    private var importazione: ImportazioneMac!
    private var app: AppGuidaDiProva!
    private var presentatore: PresentatoreGuidaDiProva!
    private var guida: GuidaMac!
    private var righe: [String] = []
    private var attese: [String: (volte: Int, e: XCTestExpectation)] = [:]

    override func setUp() async throws {
        radice = FileManager.default.temporaryDirectory.appendingPathComponent("guida-mac-\(UUID().uuidString)", isDirectory: true)
        libreria = LibreriaMac(service: LibraryService(rootDirectory: radice, prefs: InMemoryKeyValueStore()))
        importazione = ImportazioneMac(libreria: libreria)
        app = AppGuidaDiProva()
        presentatore = PresentatoreGuidaDiProva(app: app, libreria: libreria)
        importazione.presentatore = presentatore
        libreria.quandoElimina.append { [weak self] id in
            guard let self else { return }
            for f in self.app.letture where f.documentId == id { self.app.chiudiLettura(f) }
        }
        app.principale = app.home
        guida = nuovaGuida()
        righe = []
    }

    override func tearDown() async throws {
        for f in app.letture { f.window?.close() }
        try? FileManager.default.removeItem(at: radice)
    }

    private func nuovaGuida() -> GuidaMac {
        let g = GuidaMac(libreria: libreria, importazione: importazione, app: app)
        g.voceVeloce = true
        g.finestraPrincipale = { [weak self] in self?.app.principale }
        g.finestraModale = { nil }
        g.domandaScelte = { _ in .restoreAll }
        g.domandaUscita = { true }
        g.traccia = { [weak self] riga in
            guard let self else { return }
            self.righe.append(riga)
            if let a = self.attese[riga], self.righe.filter({ $0 == riga }).count >= a.volte {
                self.attese[riga] = nil
                a.e.fulfill()
            }
        }
        return g
    }

    /// Aspetta che la guida abbia registrato `riga` (almeno `volte` volte).
    private func aspetta(_ riga: String, volte: Int = 1, timeout: TimeInterval = 90,
                         file: StaticString = #filePath, line: UInt = #line) async {
        if righe.filter({ $0 == riga }).count >= volte { return }
        let e = expectation(description: riga)
        attese[riga] = (volte, e)
        await fulfillment(of: [e], timeout: timeout)
        if attese[riga] != nil {
            attese[riga] = nil
            XCTFail("la guida non ha registrato «\(riga)»; righe: \(righe.filter { $0.hasPrefix("riquadro:") })", file: file, line: line)
        }
    }

    /// Una pausa che fa girare il ciclo degli eventi (i timer della guida scattano).
    private func pausa(_ secondi: TimeInterval) async {
        let e = expectation(description: "pausa")
        e.isInverted = true
        await fulfillment(of: [e], timeout: secondi)
    }

    /// Senza VoiceOver, dall'inizio alla fine: benvenuto, Home (col cenno a «Modelli e officina»), importazione con la catena
    /// vera, due elementi avanti, un titolo, le Impostazioni, la chiusura della finestra del documento, il saluto. Il documento
    /// della guida non resta; nessun imprevisto. In mezzo, la schermata letta dalle finestre.
    func test_percorsoMac_senzaVoiceOver_daCapoAFondo() async throws {
        guida.avvia()
        await aspetta("riquadro:home.modelli")
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 180)
        let f = try XCTUnwrap(app.letture.first, "la finestra del documento della guida")
        XCTAssertEqual(f.window?.title, GuideWording.documentTitle)
        XCTAssertEqual(guida.observe().screen, .reader)
        XCTAssertTrue(guida.observe().tourDocumentOpen)
        // La mappa delle finestre: la Home, un'altra finestra, di nuovo il documento.
        app.principale = app.home
        XCTAssertEqual(guida.observe().screen, .home)
        let altra = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 100, height: 100), styleMask: [.titled], backing: .buffered,
                             defer: false)
        app.principale = altra
        XCTAssertEqual(guida.observe().screen, .modal("otherWindow"))
        app.principale = f.window
        // Due elementi avanti con le frecce.
        f.vista.spostaFuoco(a: 1, origine: .tastiera)
        f.vista.spostaFuoco(a: 2, origine: .tastiera)
        await aspetta("riquadro:lettore.scorri.conferma")
        await aspetta("riquadro:lettore.titoli")
        f.vista.titolo(avanti: true)
        await aspetta("riquadro:lettore.titoli.conferma")
        await aspetta("riquadro:lettore.impostazioni")
        XCTAssertFalse(righe.contains("riquadro:lettore.nota.istruzione"), "le note a voce sono un passo solo con VoiceOver")
        await aspetta("riquadro:lettore.uscita.istruzione")
        app.chiudiLettura(f)
        await aspetta("riquadro:lettore.uscita.conferma")
        await aspetta("riquadro:fine.saluto")
        await aspetta("guida:fine")
        XCTAssertTrue(righe.contains("documento:tolto"))
        XCTAssertTrue(libreria.libri().isEmpty, "il documento della guida non resta nella libreria")
        XCTAssertFalse(righe.contains { $0.hasPrefix("riquadro:imprevisto.") }, "nessun imprevisto: \(righe)")
        XCTAssertFalse(guida.attiva)
        XCTAssertEqual(libreria.prefs.getItem(GuidaMac.Chiavi.completata), "1")
        XCTAssertEqual(libreria.prefs.getItem(GuidaMac.Chiavi.progresso), "", "nessuna guida a metà")
    }

    /// L'uscita a metà: «Continua la guida» ridice l'istruzione (e la guida tace mentre si decide); poi «Esci» tenendo il
    /// documento: il documento resta.
    func test_uscitaAMeta_continuaPoiEsciTenendoIlDocumento() async throws {
        guida.avvia()
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 180)
        guida.domandaUscita = { false }
        guida.chiediUscita()
        await aspetta("riquadro:lettore.scorri.istruzione", volte: 2)
        guida.domandaUscita = { true }
        guida.domandaScelte = { _ in GuideFinalChoices(keepDocument: true, keepTextSize: false) }
        guida.chiediUscita()
        await aspetta("riquadro:imprevisto.uscita")
        await aspetta("guida:fine")
        XCTAssertEqual(libreria.libri().count, 1, "il documento scelto resta")
        XCTAssertFalse(righe.contains("documento:tolto"))
    }

    /// L'app chiusa a metà guida e riaperta: «Riprendi» riapre il documento in silenzio (niente «si è chiusa») e riprende dallo
    /// stesso passo; Esc alla domanda («dopo») non fa ripartire nulla.
    func test_ripresaDopoUnaRiapertura() async throws {
        guida.avvia()
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 180)
        // L'app «si chiude»: la guida si ferma senza finire, la finestra del documento se ne va.
        guida.tourDidEnd()
        for f in app.letture { app.chiudiLettura(f) }
        XCTAssertEqual(libreria.libri().count, 1, "a metà guida il documento c'è")
        // Riapertura, Esc alla domanda: nulla riparte.
        righe = []
        guida = nuovaGuida()
        guida.domandaRipresa = { .dopo }
        guida.controllaAllAvvio(utenteEsistente: true, proposteSospese: false)
        await aspetta("ripresa:rimandata")
        XCTAssertFalse(guida.attiva)
        // Di nuovo dal menu: la domanda torna, e «Riprendi».
        guida.domandaRipresa = { .riprendi }
        guida.avvia()
        await aspetta("riquadro:imprevisto.riaperta")
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 120)
        XCTAssertFalse(righe.contains("riquadro:imprevisto.documento_chiuso"), "dopo una riapertura nessun «si è chiusa»")
        XCTAssertEqual(app.letture.count, 1, "il documento si è riaperto")
        XCTAssertEqual(libreria.libri().count, 1, "lo stesso documento, non una copia nuova")
        guida.chiediUscita()
        await aspetta("guida:fine")
        XCTAssertTrue(libreria.libri().isEmpty)
    }

    /// Revisione del giro: l'app chiusa fra la registrazione del documento e la conferma, con il punto salvato su «importa»;
    /// alla ripresa la guida apre il documento che c'è, senza importarne una seconda copia. E nelle prove (argomenti di prova)
    /// la domanda della ripresa non compare.
    func test_ripresaAlPassoImporta_nessunaSecondaCopia_eDomandaSospesaNelleProve() async throws {
        guida.avvia()
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 180)
        let salvato = try XCTUnwrap(libreria.prefs.getItem(GuidaMac.Chiavi.progresso))
        let progresso = try JSONDecoder().decode(GuideProgress.self, from: Data(salvato.utf8))
        XCTAssertNotNil(progresso.snapshot["documento"])
        guida.tourDidEnd()
        for f in app.letture { app.chiudiLettura(f) }
        let alImporta = GuideProgress(stepId: "importa", snapshot: progresso.snapshot, startedAt: progresso.startedAt)
        libreria.prefs.setItem(GuidaMac.Chiavi.progresso, String(decoding: try JSONEncoder().encode(alImporta), as: UTF8.self))
        // Con gli argomenti di prova: nessuna domanda.
        righe = []
        guida = nuovaGuida()
        var domande = 0
        guida.domandaRipresa = { domande += 1; return .riprendi }
        guida.controllaAllAvvio(utenteEsistente: true, proposteSospese: true)
        await pausa(1.5)
        XCTAssertEqual(domande, 0, "nelle prove la domanda della ripresa non compare")
        // Senza: la domanda, «Riprendi», e il documento di prima.
        guida.controllaAllAvvio(utenteEsistente: true, proposteSospese: false)
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 120)
        XCTAssertEqual(domande, 1)
        XCTAssertEqual(libreria.libri().count, 1, "nessuna seconda copia del documento della guida")
        XCTAssertEqual(app.letture.first?.documentId, progresso.snapshot["documento"], "si è aperto quello di prima")
        guida.chiediUscita()
        await aspetta("guida:fine")
        XCTAssertTrue(libreria.libri().isEmpty)
    }

    /// Quarta revisione: con la finestra di un altro libro davanti (per esempio riaperto all'avvio), la ripresa al passo
    /// «importa» importa il documento della guida e prosegue; prima la guida restava muta, perché ogni finestra principale diversa
    /// dalla Home contava come «fuori posto».
    func test_ripresaAlPassoImporta_conUnAltroLibroDavanti() async throws {
        let altro = try LibroSintetico.scrivi(in: radice.deletingLastPathComponent()
            .appendingPathComponent("Libro di prova \(UUID().uuidString).pdf"))
        defer { try? FileManager.default.removeItem(at: altro) }
        importazione.importa(altro)
        var attese = 0
        while app.letture.isEmpty && attese < 240 { await pausa(0.5); attese += 1 }
        let finestraAltro = try XCTUnwrap(app.letture.first?.window, "il libro della persona aperto")
        app.principale = finestraAltro
        let progresso = GuideProgress(stepId: "importa", snapshot: GuideSnapshot(), startedAt: Date())
        libreria.prefs.setItem(GuidaMac.Chiavi.progresso, String(decoding: try JSONEncoder().encode(progresso), as: UTF8.self))
        guida.domandaRipresa = { .riprendi }
        guida.controllaAllAvvio(utenteEsistente: true, proposteSospese: false)
        await aspetta("riquadro:lettore.scorri.istruzione", timeout: 180)
        XCTAssertEqual(libreria.libri().count, 2, "il libro della persona e il documento della guida")
        guida.chiediUscita()
        await aspetta("guida:fine")
        XCTAssertEqual(libreria.libri().count, 1, "resta solo il libro della persona")
    }

    /// La proposta una volta sola; sospesa nelle prove.
    func test_propostaUnaVoltaSola() async throws {
        var proposte = 0
        guida.domandaProposta = { _ in proposte += 1; return false }
        guida.controllaAllAvvio(utenteEsistente: false, proposteSospese: true)
        await pausa(1.2)
        XCTAssertEqual(proposte, 0, "nelle prove nessuna proposta")
        guida.controllaAllAvvio(utenteEsistente: false, proposteSospese: false)
        await pausa(1.2)
        XCTAssertEqual(proposte, 1)
        guida.controllaAllAvvio(utenteEsistente: false, proposteSospese: false)
        await pausa(1.2)
        XCTAssertEqual(proposte, 1, "una volta sola")
        XCTAssertFalse(guida.attiva, "«Non ora»: la guida non parte")
    }

    /// Il menu «Aiuto»: la guida, ⌥⌘G per tornarci, «Ascolta la guida»; nessun tasto di VoiceOver.
    func test_menuAiuto() throws {
        let barra = MenuPrincipale.barra(comandi: ComandiFinti())
        let aiuto = try XCTUnwrap(barra.items.first { $0.submenu?.title == Parole.menuAiuto }?.submenu)
        XCTAssertEqual(aiuto.items.map(\.title), [Parole.guidaApri, Parole.guidaTorna, Parole.guidaAscolta])
        let torna = aiuto.items[1]
        XCTAssertEqual(torna.keyEquivalent, "g")
        XCTAssertEqual(torna.keyEquivalentModifierMask, [.command, .option])
    }
}
