//
//  LetturaMigliore.swift
//  ScaboMacLettura — LA LETTURA MIGLIORE ARRIVA DA SOLA (giro «modelli e scansioni», 2026-11-18; LAYER2 § 12.16, decisione 20;
//  DISEGNO_LETTURA_MAC § 6.6, via A). All'importazione il Mac dà la lettura dell'iPad; la lettura migliore dei modelli (l'innesto
//  dell'officina, e per le scansioni il lettore scelto) si prepara su un libro della libreria — dal menu del libro, o
//  dall'officina su un PDF che è già in libreria — e, quando è pronta, entra da sola nell'offerta «Lettura migliore disponibile»
//  di quel libro: un annuncio di VoiceOver, un pulsante «Apri ora» nella Home, un segno nella riga del libro.
//
//  Le regole dell'offerta sono quelle dell'iPad (§ 12.13, § 12.14), con le stesse funzioni condivise della libreria (ScaboChain):
//    - si offre solo se la lettura CAMBIA: la lettura pronta si confronta con quella in uso; se è uguale, nessuna offerta, e
//      l'annuncio dice che il libro resta com'è (niente arriva in silenzio);
//    - accettare richiede due gesti, e la conferma ha «Annulla» come pulsante preferito;
//    - la lettura di prima resta sul Mac finché non si conferma la nuova (`stashPreviousReading`); «Torna alla lettura
//      precedente» rimette tutto com'era (`restorePreviousCache` e `restore`);
//    - le annotazioni si riancorano per contenuto (`reanchorAfterProcessing`): nessuna si sposta in silenzio, quelle che non si
//      ritrovano con sicurezza restano «da ricollocare».
//  Le parole sono quelle dell'iPad (ScaboApp `ReadingFromMac`, `ReprocessOffer`), dette per il Mac.
//
//  LE CURE AI LIBRI GIÀ IMPORTATI (giro «correzioni, residui e pulizia», 2026-12-23; LAYER2 § 12.16, decisione 54). Come sull'iPad,
//  un libro letto prima di una cura che può cambiarlo ha nella riga «lettura migliore disponibile» (`LibreriaMac.motivoRilettura`, la
//  politica condivisa `CureOffer`). La voce «Lettura migliore disponibile…» allora dice cosa cambia e propone di prepararla: il Mac
//  rilegge il libro in sottofondo, e da lì in poi tutto è come per la lettura dei modelli (confronto, annuncio, due gesti, la lettura
//  di prima che resta). Il libro si rilegge COM'ERA STATO LETTO: senza modelli chi era senza modelli (resta un libro di questo
//  Mac, che segue la granularità delle Impostazioni), coi modelli chi li aveva. Le scansioni non ricevono l'offerta: rileggerle può
//  durare molto e dipende dal lettore scelto; per loro resta «Prepara una lettura migliore…».
//

import AppKit
import Foundation
import ScaboChain
import ScaboCore

/// Una lettura migliore pronta, in attesa della scelta (nessun testo del libro fuori dalla lettura stessa).
public struct LetturaMiglioreInAttesa: Codable {
    public var creata: Date
    /// Ciò che l'officina ha fatto in più, in righe brevi e senza testo del libro.
    public var righe: [String]
    public var lettura: PackagedReading
    /// Se la lettura è stata preparata con un lettore delle scansioni: da dove viene il testo (va nella riga quando si usa).
    public var provenienza: ProvenienzaScansione?
    /// Con che cosa è stata preparata. `nil`: preparata da una build che non lo scriveva ancora (fino alla 14).
    public var etichetta: EtichettaLettura?

    public init(creata: Date, righe: [String], lettura: PackagedReading, provenienza: ProvenienzaScansione? = nil,
                etichetta: EtichettaLettura? = nil) {
        self.creata = creata; self.righe = righe; self.lettura = lettura; self.provenienza = provenienza; self.etichetta = etichetta
    }
}

/// Con che cosa è stata preparata una lettura: va sul libro quando la si usa, che può essere giorni dopo e con un'altra build.
public struct EtichettaLettura: Codable, Equatable {
    public var sistema: String
    public var build: String?
    public var livelloCure: Int
    /// Vero se è la lettura dell'importazione rifatta adesso, senza i modelli dell'officina.
    public var senzaModelli: Bool
    /// Perché il riconoscimento di tabelle e figure è saltato, se è da riprovare.
    public var risorseSaltate: String?

    public static func adesso(senzaModelli: Bool, risorseSaltate: String? = nil) -> EtichettaLettura {
        EtichettaLettura(sistema: SystemGeneration.current, build: SystemGeneration.appBuild, livelloCure: ProcessingChain.cureLevel,
                         senzaModelli: senzaModelli, risorseSaltate: risorseSaltate)
    }
}

/// Le letture migliori in attesa: un file per libro nella libreria del Mac (`ScaboMac/Migliori/<id>.json`).
public final class OfferteMigliori {
    private let cartella: URL
    private var indice: Set<String>

    public init(service: LibraryService) {
        let radice = service.archivedPDFURL(forDocumentId: "_").deletingLastPathComponent().deletingLastPathComponent()
        cartella = radice.appendingPathComponent("ScaboMac", isDirectory: true).appendingPathComponent("Migliori", isDirectory: true)
        let nomi = (try? FileManager.default.contentsOfDirectory(atPath: cartella.path)) ?? []
        indice = Set(nomi.filter { $0.hasSuffix(".json") }.map { String($0.dropLast(5)) })
    }

    private func url(_ id: String) -> URL { cartella.appendingPathComponent(id + ".json") }

    public var libri: Set<String> { indice }

    public func inAttesa(_ id: String) -> LetturaMiglioreInAttesa? {
        guard indice.contains(id) else { return nil }
        return try? JSONDecoder().decode(LetturaMiglioreInAttesa.self, from: Data(contentsOf: url(id)))
    }

    /// Il file di una lettura in attesa c'è, ma adesso non si legge (un permesso, il disco che non risponde): può essere intero, e non si butta.
    /// Vero solo quando non si riescono ad avere i suoi dati; dati che si leggono e non si capiscono sono un file rovinato.
    public func nonSiLeggeAdesso(_ id: String) -> Bool {
        indice.contains(id) && FileManager.default.fileExists(atPath: url(id).path) && (try? Data(contentsOf: url(id))) == nil
    }

    @discardableResult
    public func salva(_ l: LetturaMiglioreInAttesa, per id: String) -> Bool {
        try? FileManager.default.createDirectory(at: cartella, withIntermediateDirectories: true)
        guard let data = try? JSONEncoder().encode(l), (try? data.write(to: url(id), options: .atomic)) != nil else { return false }
        indice.insert(id)
        return true
    }

    public func togli(_ id: String) {
        try? FileManager.default.removeItem(at: url(id))
        indice.remove(id)
    }
}

/// Un ruolo di modello nella schermata «Prepara una lettura migliore» (Parte 3): le scelte e la predefinita.
public struct RuoloModello: Equatable {
    public let ruolo: String
    public let scelte: [(id: String, nome: String)]
    public let predefinito: String
    public let nota: String?

    public init(ruolo: String, scelte: [(id: String, nome: String)], predefinito: String, nota: String? = nil) {
        self.ruolo = ruolo; self.scelte = scelte; self.predefinito = predefinito; self.nota = nota
    }

    public static func == (a: RuoloModello, b: RuoloModello) -> Bool {
        a.ruolo == b.ruolo && a.scelte.map(\.id) == b.scelte.map(\.id) && a.predefinito == b.predefinito && a.nota == b.nota
    }
}

/// Chi prepara la lettura migliore (lo dà l'app: i modelli vivono in ScaboMacKit).
@MainActor
public protocol FornitoreLetturaMigliore: AnyObject {
    /// I modelli per ruolo, col predefinito già scelto, per il libro `pdf` (con o senza pagine scansionate).
    func ruoli(pdf: URL) -> [RuoloModello]
    /// Prepara la lettura migliore fuori dal filo principale; `completion` arriva sul filo principale con la lettura e le righe
    /// dell'officina, o con un errore in prosa.
    func prepara(pdf: URL, scelte: [String: String], granularita: Int,
                 completion: @escaping (Result<(lettura: PackagedReading, righe: [String], provenienza: ProvenienzaScansione?), Error>) -> Void)
}

/// Le parole della lettura migliore sul Mac (quelle dell'iPad, § 12.13).
public enum ParoleLetturaMigliore {
    public static let segnoRiga = "lettura migliore disponibile"
    public static let segnoPreparazione = "lettura migliore in preparazione"
    public static let voceMenuPrepara = "Prepara una lettura migliore…"
    public static let voceMenuOfferta = "Lettura migliore disponibile…"
    public static let voceMenuTorna = "Torna alla lettura precedente…"
    public static let voceMenuTieni = "Tieni la nuova lettura…"
    public static let voceMenuInformazioni = "Informazioni sul libro…"
    public static let preparaTitolo = "Prepara una lettura migliore"
    public static func preparaSpiegazione(_ titolo: String) -> String {
        "Per «\(titolo)» il Mac prepara una lettura con l'aiuto dei modelli scelti qui sotto. Puoi continuare a usare l'app: "
            + "quando la lettura è pronta te lo dice, e la trovi fra le opzioni del libro. Se non cambia nulla, il libro resta com'è."
    }
    public static let prepara = "Prepara"
    public static func arrivata(_ titolo: String) -> String { "È pronta una lettura migliore per «\(titolo)»." }
    public static func nienteDaCambiare(_ titolo: String) -> String {
        "La lettura migliore di «\(titolo)» sarebbe uguale a quella di adesso: il libro resta com'è."
    }
    public static func nienteDiNuovo(_ titolo: String) -> String {
        "Per «\(titolo)» i modelli non hanno trovato nulla da fare in più: il libro resta com'è."
    }
    /// Una lettura con pagine che la lettura di Apple non ha restituito non si offre come migliore (revisione indipendente del 29
    /// novembre: § 12.13, l'offerta dice il vero; la regola d'oro, nel dubbio non si tocca): quelle pagine resterebbero senza testo.
    public static func nonOffertaPagineNonLette(_ titolo: String, pagine: [Int]) -> String {
        let quali = pagine.count == 1 ? "la pagina \(pagine[0] + 1) non è stata letta e resterebbe"
            : "\(pagine.count) pagine non sono state lette e resterebbero"
        return "La lettura migliore di «\(titolo)» non si offre: \(quali) senza testo, perché la lettura del testo di Apple non ha "
            + "risposto. Il libro resta com'è; puoi riprovare più tardi."
    }
    public static func nonRiuscita(_ titolo: String, _ motivo: String) -> String {
        "La lettura migliore di «\(titolo)» non si è potuta preparare. \(motivo)"
    }
    /// Una rilettura senza tabelle e figure non si offre a un libro che le aveva: chi la usasse ascolterebbe meno di prima.
    public static let senzaTabelleEFigure = "Il riconoscimento di tabelle e figure non è riuscito. Il libro resta com'è; puoi riprovare più tardi."
    public static let nonSalvata = "Il salvataggio non è riuscito: forse lo spazio sul disco è finito. Il libro resta com'è; puoi riprovare più tardi."
    /// Il file di una lettura pronta non si legge più.
    public static func rovinata(_ titolo: String) -> String {
        "La lettura migliore preparata per «\(titolo)» non si può più aprire, perché il suo file è rovinato. Il libro resta com'è; se la vuoi, "
            + "preparala di nuovo."
    }
    /// Lo stesso, mentre se ne prepara già un'altra.
    public static func rovinataMaInArrivo(_ titolo: String) -> String {
        "La lettura migliore che era pronta per «\(titolo)» non si può più aprire, perché il suo file è rovinato. Il Mac ne sta già preparando "
            + "un'altra, e te lo dice quando è pronta."
    }
    /// Il file c'è, ma per adesso non si legge.
    public static func nonSiLeggeAdesso(_ titolo: String) -> String {
        "La lettura migliore preparata per «\(titolo)» per ora non si riesce ad aprire. Resta da parte: riprova fra poco."
    }
    public static let apriOra = "Apri ora"
    public static func titoloOfferta(_ titolo: String) -> String { "Lettura migliore disponibile per «\(titolo)»" }
    /// La voce «Lettura migliore disponibile…» di un libro letto prima di una cura: cosa cambia e quanto ci vuole, con le parole
    /// dell'iPad (`CureOffer`), e che cosa fa il Mac se si dice di sì.
    public static func cosaCambia(_ d: ArchivedDocument, motivo: ReprocessingReason) -> String {
        "Cosa cambia. " + CureOffer.whatChanges(CureOffer.asOnTheIPad(d), reason: motivo, currentAppBuild: CureOffer.currentBuildOnTheMac)
            + "\n\nQuanto tempo serve. " + CureOffer.howLong(d) + " Il Mac prepara la lettura nuova mentre continui a usare l'app, e te lo "
            + "dice quando è pronta. Se è uguale a quella di adesso, il libro resta com'è."
    }
    public static func cosaArriva(_ titolo: String, data: Date, righe: [String], senzaModelli: Bool = false) -> String {
        let f = DateFormatter(); f.locale = Locale(identifier: "it_IT"); f.dateStyle = .long; f.timeStyle = .short
        var t = "Cosa arriva. È pronta la lettura migliore di «\(titolo)», preparata il \(f.string(from: data)) qui sul Mac"
            + (senzaModelli ? ", con quello che l'app ha imparato da quando il libro era stato letto." : " con l'aiuto dei modelli.")
        if !righe.isEmpty { t += " In questo libro: " + righe.joined(separator: "; ") + "." }
        t += " Il testo viene dallo stesso file del libro."
        return t
    }
    public static func annotazioni(segnalibri: Int, sottolineature: Int) -> String {
        var parti: [String] = []
        if segnalibri > 0 { parti.append(segnalibri == 1 ? "un segnalibro" : "\(segnalibri) segnalibri") }
        if sottolineature > 0 { parti.append(sottolineature == 1 ? "una sottolineatura" : "\(sottolineature) sottolineature") }
        let base = parti.isEmpty ? "In questo libro non hai segnalibri né sottolineature."
            : "In questo libro hai \(parti.joined(separator: " e ")): l'app li cerca nella lettura nuova; quelli che non ritrova con "
            + "sicurezza restano «da ricollocare»."
        return "Le tue annotazioni. " + base + " Finché non confermi, la lettura di adesso resta sul Mac e puoi tornarci in qualunque momento."
    }
    public static let usa = "Usa la lettura migliore…"
    public static let nonOra = "Non ora"
    public static let togli = "Togli questa lettura…"
    public static let confermaTitolo = "Usare la lettura migliore?"
    public static func confermaTesto(_ titolo: String) -> String {
        "«\(titolo)» userà la lettura migliore. La lettura di adesso resta sul Mac finché non confermi quella nuova."
    }
    public static let confermaAzione = "Usa la lettura migliore"
    public static let annulla = "Annulla"
    public static let togliTitolo = "Togliere questa lettura?"
    public static func togliTesto(_ titolo: String) -> String {
        "La lettura migliore preparata per «\(titolo)» si cancella. Il libro resta com'è, con le sue annotazioni. Se poi la vorrai, "
            + "preparala di nuovo."
    }
    public static let togliAzione = "Togli la lettura"
    public static let esitoTitolo = "Lettura migliore in uso"
    public static let tieni = "Tieni la nuova lettura"
    public static let torna = "Torna alla lettura precedente"
    public static let piuTardi = "Decidi più tardi"
    public static let tieniTitolo = "Tenere la nuova lettura?"
    public static let tieniTesto = "La lettura di prima verrà cancellata dal Mac e non potrai più tornarci. Le tue annotazioni restano."
    public static let confermata = "Nuova lettura confermata. La lettura precedente è stata cancellata."
    public static let tornato = "Sei tornato alla lettura precedente."
    public static let rimandata = "La scelta resta disponibile fra le opzioni del libro."
    public static func esito(_ r: ReanchorReport, segnalibri: Int, sottolineature: Int) -> String {
        var t = "Il libro usa la lettura migliore."
        if segnalibri > 0 {
            // Anche quelli senza ancora, come su iPhone e iPad (`ReprocessOffer.resultText`): fino alla build 15 il messaggio non li contava e
            // diceva che erano tutti al loro posto.
            let persi = r.bookmarksOrphaned + r.bookmarksWithoutAnchor
            t += persi == 0 ? " Tutti i segnalibri sono al loro posto (\(segnalibri))."
                : " Segnalibri al loro posto: \(segnalibri - persi) su \(segnalibri). Da ricollocare: \(persi); li trovi in fondo alla lista dei segnalibri."
        }
        if sottolineature > 0 {
            let perse = r.underlinesOrphaned + r.underlinesWithoutAnchor
            t += perse == 0 ? " Tutte le sottolineature sono al loro posto (\(sottolineature))."
                : " Sottolineature al loro posto: \(sottolineature - perse) su \(sottolineature). \(perse) non sono state ritrovate: restano salvate ma non si vedono; tornando alla lettura precedente riappaiono."
        }
        return t + " Puoi tenere la nuova lettura oppure tornare a quella di prima. Se non decidi adesso, la scelta resta disponibile fra le opzioni del libro."
    }
    public static func informazioni(_ d: ArchivedDocument, provenienza: ProvenienzaScansione?, offerta: Bool, precedente: Bool) -> String {
        var righe: [String] = []
        if d.sourcePageCount > 0 { righe.append(d.sourcePageCount == 1 ? "Una pagina." : "\(d.sourcePageCount) pagine.") }
        if let provenienza {
            let r = ParoleScansioni.riga(provenienza)
            righe.append(r.prefix(1).uppercased() + r.dropFirst() + ".")
        } else {
            righe.append("Testo dal PDF.")
        }
        if offerta { righe.append("C'è una lettura migliore disponibile: la trovi fra le opzioni del libro.") }
        if precedente { righe.append("La lettura di prima è ancora sul Mac: puoi tenerla o tornarci fra le opzioni del libro.") }
        return righe.joined(separator: " ")
    }
}

/// Ciò che l'offerta fa (preparazione, arrivo, scelta), sopra la libreria del Mac. Le finestre sono fogli della Home.
@MainActor
public final class OffertaMac {
    let libreria: LibreriaMac
    public weak var fornitore: FornitoreLetturaMigliore?
    /// La finestra su cui si aprono i fogli (la Home).
    public weak var finestra: NSWindow?
    /// Avvisa la Home che c'è una lettura arrivata (mostra «Apri ora» per quel libro).
    public var quandoArriva: ((String) -> Void)?
    /// La lettura pronta di questo libro si sta guardando: il suo «Apri ora» non serve più. Quello di un altro libro resta (28 dicembre 2026:
    /// con due letture pronte, guardarne una dal menu lo toglieva anche all'altra).
    public var quandoSiGuarda: ((String) -> Void)?
    /// Una preparazione è finita senza una lettura da offrire (il libro, la frase): la Home mostra la stessa frase dell'annuncio.
    public var quandoNienteDaOffrire: ((_ id: String, _ testo: String, _ subito: Bool) -> Void)?
    /// Solo prove: gli annunci, invece di VoiceOver.
    public var annunciPerProva: ((String) -> Void)?
    /// Solo prove: le scelte dei fogli, invece delle finestre (id del foglio → indice del pulsante).
    public var scelteDiProva: ((String) -> Int)?

    /// La rilettura senza modelli in corso (tenerla viva e poterla fermare), e i libri che aspettano. Se ne fa una alla volta: dopo un
    /// aggiornamento si possono chiedere per molti libri, e insieme rallenterebbero chi intanto legge.
    private var rilettura: (id: String, processore: DocumentProcessing)?
    private var daRileggere: [ArchivedDocument] = []
    /// Chi rilegge (le prove ne mettono uno finto); vero = un testo normativo.
    var nuovoProcessore: (_ atto: Bool) -> DocumentProcessing = { $0 ? AknDocumentProcessor() : DocumentProcessor() }

    public init(libreria: LibreriaMac) {
        self.libreria = libreria
        libreria.quandoElimina.append { [weak self] id in
            guard let self else { return }
            if self.rilettura?.id == id { self.rilettura?.processore.cancel() }
            if self.daRileggere.contains(where: { $0.id == id }) {
                self.daRileggere.removeAll { $0.id == id }
                self.libreria.inPreparazione.remove(id)
            }
        }
    }

    private var service: LibraryService { libreria.service }

    func annuncia(_ testo: String) {
        if let annunciPerProva { annunciPerProva(testo); return }
        NSAccessibility.post(element: (finestra ?? NSApp.mainWindow) as Any, notification: .announcementRequested,
                             userInfo: [.announcement: testo, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

    /// Una preparazione è finita senza una lettura da offrire: la riga del libro torna com'era, e il perché si dice e si vede. `subito`: è la
    /// risposta a un gesto di adesso.
    private func nienteDaOffrire(_ testo: String, per id: String, subito: Bool = false) {
        libreria.avvisa()
        quandoNienteDaOffrire?(id, testo, subito)
        annuncia(testo)
    }

    // MARK: Preparazione

    /// «Prepara una lettura migliore…»: i modelli per ruolo, col predefinito già scelto, poi la preparazione in sottofondo.
    public func chiediPreparazione(_ d: ArchivedDocument) {
        guard let fornitore, service.hasArchivedPDF(forDocumentId: d.id) else { return }
        let pdf = service.archivedPDFURL(forDocumentId: d.id)
        let ruoli = fornitore.ruoli(pdf: pdf)
        let a = NSAlert()
        a.messageText = ParoleLetturaMigliore.preparaTitolo
        a.informativeText = ParoleLetturaMigliore.preparaSpiegazione(d.title)
        a.addButton(withTitle: ParoleLetturaMigliore.prepara)
        let annulla = a.addButton(withTitle: ParoleLetturaMigliore.annulla)
        annulla.keyEquivalent = "\u{1b}"
        var menu: [(String, NSPopUpButton)] = []
        let pila = NSStackView()
        pila.orientation = .vertical
        pila.alignment = .leading
        for r in ruoli {
            let etichetta = NSTextField(labelWithString: r.ruolo)
            etichetta.font = .boldSystemFont(ofSize: NSFont.systemFontSize)
            let p = NSPopUpButton(frame: .zero, pullsDown: false)
            for s in r.scelte { p.addItem(withTitle: s.nome); p.lastItem?.representedObject = s.id }
            if let k = r.scelte.firstIndex(where: { $0.id == r.predefinito }) { p.selectItem(at: k) }
            p.setAccessibilityLabel(r.ruolo)
            p.isEnabled = r.scelte.count > 1
            pila.addArrangedSubview(etichetta)
            pila.addArrangedSubview(p)
            if let nota = r.nota { pila.addArrangedSubview(NSTextField(wrappingLabelWithString: nota)) }
            menu.append((r.ruolo, p))
        }
        pila.frame = NSRect(x: 0, y: 0, width: 360, height: max(40, CGFloat(ruoli.count) * 64))
        a.accessoryView = pila
        a.window.setAccessibilityIdentifier("prepara.finestra")
        mostra(a, id: "prepara") { [weak self] k in
            guard let self, k == 0 else { return }
            var scelte: [String: String] = [:]
            for (ruolo, p) in menu { scelte[ruolo] = p.selectedItem?.representedObject as? String }
            self.prepara(d, scelte: scelte)
        }
    }

    /// Prepara in sottofondo e, quando è pronta, la fa arrivare (o dice che il libro non cambierebbe).
    public func prepara(_ d: ArchivedDocument, scelte: [String: String]) {
        guard let fornitore, !libreria.inPreparazione.contains(d.id) else { return }
        let pdf = service.archivedPDFURL(forDocumentId: d.id)
        let granularita = service.requiredCacheGranularity(for: d)
            ?? PreferenzeLettura.granularita(libreria.prefs, isAkn: d.sourceKind == "akn", large: service.isLarge(d))
        libreria.inPreparazione.insert(d.id)
        libreria.avvisa()
        fornitore.prepara(pdf: pdf, scelte: scelte, granularita: granularita) { [weak self] esito in
            guard let self else { return }
            self.libreria.inPreparazione.remove(d.id)
            switch esito {
            case .success(let pronta): self.arriva(pronta.lettura, righe: pronta.righe, per: d.id, provenienza: pronta.provenienza)
            case .failure(let e): self.nonRiuscita(d, e.localizedDescription)
            }
        }
    }

    /// Un libro letto prima di una cura (`LibreriaMac.motivoRilettura`): cosa cambia, e la proposta di preparare la lettura nuova.
    /// Dire di sì non cambia ancora niente: la lettura pronta passa dall'offerta, coi suoi due gesti.
    private func chiediRilettura(_ d: ArchivedDocument) {
        guard let motivo = libreria.motivoRilettura(d), !libreria.inPreparazione.contains(d.id) else { return }
        let a = NSAlert()
        a.messageText = ParoleLetturaMigliore.titoloOfferta(d.title)
        a.informativeText = ParoleLetturaMigliore.cosaCambia(d, motivo: motivo) + "\n\n"
            + ParoleLetturaMigliore.annotazioni(segnalibri: d.bookmarks?.count ?? 0, sottolineature: d.underlines?.count ?? 0)
        a.addButton(withTitle: ParoleLetturaMigliore.prepara)
        a.addButton(withTitle: ParoleLetturaMigliore.nonOra).keyEquivalent = "\u{1b}"
        a.window.setAccessibilityIdentifier("rilettura.finestra")
        mostra(a, id: "rilettura") { [weak self] k in
            guard let self, k == 0 else { return }
            self.rileggi(d)
        }
    }

    /// Rilegge il libro com'era stato letto: coi modelli predefiniti se li aveva, se no con la stessa catena dell'importazione.
    func rileggi(_ d: ArchivedDocument) {
        if d.readingOrigin == ReadingOrigin.mac {
            guard let fornitore else { return }
            let ruoli = fornitore.ruoli(pdf: service.archivedPDFURL(forDocumentId: d.id))
            prepara(d, scelte: Dictionary(ruoli.map { ($0.ruolo, $0.predefinito) }, uniquingKeysWith: { a, _ in a }))
            return
        }
        guard !libreria.inPreparazione.contains(d.id), service.hasArchivedSource(forDocumentId: d.id, kind: d.sourceKind) else { return }
        // Un file rovinato non è un'offerta; uno che per adesso non si legge sì.
        if libreria.offerte.inAttesa(d.id) == nil, !libreria.offerte.nonSiLeggeAdesso(d.id) { libreria.offerte.togli(d.id) }
        daRileggere.append(d)
        libreria.inPreparazione.insert(d.id)
        libreria.avvisa()
        prossimaRilettura()
    }

    private func prossimaRilettura() {
        guard rilettura == nil, !daRileggere.isEmpty else { return }
        let d = daRileggere.removeFirst()
        let isAkn = d.sourceKind == "akn", large = service.isLarge(d)
        let granularita = PreferenzeLettura.granularita(libreria.prefs, isAkn: isAkn, large: large)
        let processore = nuovoProcessore(isAkn)
        rilettura = (d.id, processore)
        processore.process(fileURL: service.archivedSourceURL(forDocumentId: d.id, kind: d.sourceKind), sourceName: d.sourceFileName,
                           granularityTarget: granularita, buildDoctrine: !large, onProgress: { _ in }) { [weak self] esito in
            guard let self else { return }
            self.rilettura = nil
            defer { self.prossimaRilettura() }
            guard case .success(let documento, let contenuto, let dottrina) = esito else {
                self.libreria.inPreparazione.remove(d.id)
                if case .failure(let motivo) = esito { self.nonRiuscita(d, motivo) } else { self.libreria.avvisa() }
                return
            }
            let saltate = (processore as? DocumentProcessor)?.visualResourcesMissingReason
            // La mappa delle pagine e l'albero fuori dal filo principale, come alla riapertura (`completeReprocessedOpening`).
            LibraryService.heavyWorkQueue.async {
                let lettura = PackagedReading(
                    content: contenuto,
                    pageMap: ReadingAssembly.buildPageMap(documento, content: contenuto, doctrineContent: dottrina),
                    doctrineContent: large ? nil : dottrina,
                    quickConsultTree: large ? nil : ReadingAssembly.quickConsultTreeIfAvailable(documento), contentTarget: granularita)
                DispatchQueue.main.async { [weak self] in
                    guard let self else { return }
                    self.libreria.inPreparazione.remove(d.id)
                    // Se intanto è arrivata una lettura coi modelli (dall'officina), in attesa o già in uso, resta quella.
                    guard let adesso = self.service.store.document(id: d.id), adesso.readingOrigin == nil,
                          self.libreria.offerte.inAttesa(d.id) == nil else { return self.libreria.avvisa() }
                    // Se intanto il libro si è rielaborato da sé aprendosi, ha già tutte le cure, e questa può avere la granularità di prima.
                    guard CureOffer.reasonOnTheMac(adesso) != nil else {
                        return self.nienteDaOffrire(ParoleLetturaMigliore.nienteDaCambiare(d.title), per: d.id)
                    }
                    self.arriva(lettura, righe: [], per: d.id, etichetta: .adesso(senzaModelli: true, risorseSaltate: saltate))
                }
            }
        }
    }

    /// La preparazione non è riuscita: lo dice, se il libro c'è ancora.
    private func nonRiuscita(_ d: ArchivedDocument, _ motivo: String) {
        guard service.store.document(id: d.id) != nil else { return libreria.avvisa() }
        nienteDaOffrire(ParoleLetturaMigliore.nonRiuscita(d.title, motivo), per: d.id)
    }

    // MARK: Arrivo

    /// Una lettura migliore è pronta per il libro `id` (dal menu del libro o dall'officina). Se cambia la lettura, entra
    /// nell'offerta: annuncio, «Apri ora», segno nella riga. Se non cambia nulla, lo dice e non offre niente.
    @discardableResult
    public func arriva(_ lettura: PackagedReading, righe: [String], per id: String, il data: Date = Date(),
                       provenienza: ProvenienzaScansione? = nil, etichetta: EtichettaLettura = .adesso(senzaModelli: false)) -> Bool {
        guard let d = service.store.document(id: id) else { return false }
        if let n = provenienza?.pagineNonLette, !n.isEmpty {
            // Non si offre (vedi `nonOffertaPagineNonLette`); un'offerta di prima per questo libro, se c'è, resta com'era.
            nienteDaOffrire(ParoleLetturaMigliore.nonOffertaPagineNonLette(d.title, pagine: n), per: id)
            return false
        }
        if etichetta.senzaModelli, etichetta.risorseSaltate != nil, d.visualResourcesSkipped == nil {
            nonRiuscita(d, ParoleLetturaMigliore.senzaTabelleEFigure)
            return false
        }
        let attuale = service.loadCache(forDocumentId: id)
        // Una rilettura senza niente con cui confrontarla (la cache è sparita) si offre: il libro non ha altra lettura.
        guard (attuale == nil && etichetta.senzaModelli) || cambierebbe(lettura, attuale: attuale, righe: righe) else {
            // Uguale a quella in uso: un'offerta vecchia per questo libro non vale più.
            libreria.offerte.togli(id)
            if attuale != nil { segnaAggiornata(d, etichetta, righe: righe) }
            nienteDaOffrire(attuale == nil ? ParoleLetturaMigliore.nienteDiNuovo(d.title)
                : ParoleLetturaMigliore.nienteDaCambiare(d.title), per: id)
            return false
        }
        guard libreria.offerte.salva(LetturaMiglioreInAttesa(creata: data, righe: righe, lettura: lettura, provenienza: provenienza,
                                                             etichetta: etichetta), per: id) else {
            nonRiuscita(d, ParoleLetturaMigliore.nonSalvata)
            return false
        }
        libreria.avvisa()
        quandoArriva?(id)
        annuncia(ParoleLetturaMigliore.arrivata(d.title))
        return true
    }

    /// La lettura rifatta adesso è uguale a quella in uso: il libro ha già tutte le cure, e la riga smette di proporlo.
    private func segnaAggiornata(_ d: ArchivedDocument, _ e: EtichettaLettura, righe: [String]) {
        guard libreria.provenienze.provenienza(d.id) == nil else { return }
        if d.readingOrigin == ReadingOrigin.mac {
            guard !e.senzaModelli else { return }
            service.store.recordReceivedReading(id: d.id, systemVersion: e.sistema, cureLevel: e.livelloCure, at: Date(),
                                                visualResourcesSkipped: d.visualResourcesSkipped)
        } else if e.senzaModelli || (righe.isEmpty && d.visualResourcesSkipped == nil) {
            // Senza modelli, o coi modelli che non hanno trovato niente da fare: è la lettura che darebbe l'importazione di adesso.
            service.store.recordProcessed(id: d.id, systemVersion: e.sistema, appBuild: e.build, visualResourcesSkipped: e.risorseSaltate)
        }
    }

    /// Vero se i blocchi della lettura pronta (quelli che VoiceOver legge) non coincidono coi blocchi della cache del libro.
    /// Senza cache da confrontare (volume enorme) decide ciò che l'officina ha fatto in più.
    public func cambierebbe(_ lettura: PackagedReading, id: String, righe: [String]) -> Bool {
        cambierebbe(lettura, attuale: service.loadCache(forDocumentId: id), righe: righe)
    }

    func cambierebbe(_ lettura: PackagedReading,
                     attuale: (content: PaginatedContent, pageMap: [String: Int], doctrineContent: PaginatedContent?,
                               quickConsultTree: [QuickConsultNode]?, contentTarget: Int?)?,
                     righe: [String]) -> Bool {
        guard let attuale else { return !righe.isEmpty }
        return attuale.content.pages.flatMap { $0.segments } != lettura.content.pages.flatMap { $0.segments }
            || attuale.doctrineContent?.pages.flatMap { $0.segments } != lettura.doctrineContent?.pages.flatMap { $0.segments }
    }

    // MARK: L'offerta

    /// La schermata dell'offerta: cosa arriva, le annotazioni, due gesti per accettare. Se la lettura non è ancora pronta, ma il libro può
    /// averne una migliore, la proposta di prepararla.
    public func apriOfferta(_ id: String) {
        guard let d = service.store.document(id: id) else { return }
        guard let l = libreria.offerte.inAttesa(id) else {
            // Il file di una lettura pronta si è rovinato: non è più un'offerta. Se il libro si può rileggere lo si propone; se no lo si dice, e
            // la riga smette di prometterla (28 dicembre 2026: diceva «lettura migliore disponibile», e premendo non succedeva niente).
            if libreria.offerte.libri.contains(id) {
                // Un file intero che per un momento non si legge non si butta: può essere costato ore.
                func rispondi(_ frase: (String) -> String) { nienteDaOffrire(frase(d.title), per: id, subito: true) }
                if libreria.offerte.nonSiLeggeAdesso(id) { return rispondi(ParoleLetturaMigliore.nonSiLeggeAdesso) }
                libreria.offerte.togli(id)
                if libreria.inPreparazione.contains(id) { return rispondi(ParoleLetturaMigliore.rovinataMaInArrivo) }
                guard libreria.motivoRilettura(d) != nil else { return rispondi(ParoleLetturaMigliore.rovinata) }
                libreria.avvisa()
            }
            return chiediRilettura(d)
        }
        quandoSiGuarda?(id)
        let a = NSAlert()
        a.messageText = ParoleLetturaMigliore.titoloOfferta(d.title)
        a.informativeText = ParoleLetturaMigliore.cosaArriva(d.title, data: l.creata, righe: l.righe,
                                                             senzaModelli: l.etichetta?.senzaModelli ?? false) + "\n\n"
            + ParoleLetturaMigliore.annotazioni(segnalibri: d.bookmarks?.count ?? 0, sottolineature: d.underlines?.count ?? 0)
        a.addButton(withTitle: ParoleLetturaMigliore.usa)
        a.addButton(withTitle: ParoleLetturaMigliore.nonOra).keyEquivalent = "\u{1b}"
        a.addButton(withTitle: ParoleLetturaMigliore.togli)
        a.window.setAccessibilityIdentifier("offerta.finestra")
        mostra(a, id: "offerta") { [weak self] k in
            guard let self else { return }
            switch k {
            case 0: self.confermaUso(id)
            case 2: self.confermaTogli(id)
            default: break
            }
        }
    }

    private func confermaUso(_ id: String) {
        guard let d = service.store.document(id: id) else { return }
        let a = NSAlert()
        a.messageText = ParoleLetturaMigliore.confermaTitolo
        a.informativeText = ParoleLetturaMigliore.confermaTesto(d.title)
        let annulla = a.addButton(withTitle: ParoleLetturaMigliore.annulla)    // preferito: Invio annulla
        annulla.keyEquivalent = "\r"
        let usa = a.addButton(withTitle: ParoleLetturaMigliore.confermaAzione)
        usa.keyEquivalent = ""
        a.window.setAccessibilityIdentifier("offerta.conferma")
        mostra(a, id: "offerta.conferma") { [weak self] k in
            guard let self, k == 1 else { return }
            self.usa(id)
        }
    }

    private func confermaTogli(_ id: String) {
        guard let d = service.store.document(id: id) else { return }
        let a = NSAlert()
        a.messageText = ParoleLetturaMigliore.togliTitolo
        a.informativeText = ParoleLetturaMigliore.togliTesto(d.title)
        let annulla = a.addButton(withTitle: ParoleLetturaMigliore.annulla)
        annulla.keyEquivalent = "\r"
        let togli = a.addButton(withTitle: ParoleLetturaMigliore.togliAzione)
        togli.keyEquivalent = ""
        mostra(a, id: "offerta.togli") { [weak self] k in
            guard let self, k == 1 else { return }
            self.libreria.offerte.togli(id)
            self.libreria.avvisa()
        }
    }

    /// Usa la lettura migliore: la lettura di adesso si mette da parte, la nuova si scrive, le annotazioni si riancorano per
    /// contenuto; poi l'esito con «Tieni», «Torna alla lettura precedente», «Decidi più tardi». Ritorna il rapporto del
    /// riancoraggio, o nil se il libro è rimasto com'era.
    @discardableResult
    public func usa(_ id: String, mostraEsito: Bool = true) -> ReanchorReport? {
        guard let prima = service.store.document(id: id), let l = libreria.offerte.inAttesa(id) else { return nil }
        if let cached = service.loadCache(forDocumentId: id) {
            service.mintMissingAnchors(documentId: id, in: ContentAnchorIndex(segments: cached.content.pages.flatMap { $0.segments }))
        }
        // Una finestra di lettura aperta su questo libro si chiude prima (salva la sua posizione sulla lettura di adesso): così
        // la posizione si riancora insieme alle annotazioni, sulla lettura nuova (§ 12.14).
        for f in libreria.quandoCambiaLettura { f(id) }
        let hadPrevious = service.hasPreviousReading(forDocumentId: id)
        guard let snapshot = service.store.readingSnapshot(documentId: id),
              (try? service.stashPreviousReading(snapshot, forDocumentId: id)) != nil else { return nil }
        let r = l.lettura
        guard service.writeCache(r.content, pageMap: r.pageMap, doctrineContent: r.doctrineContent,
                                 quickConsultTree: r.quickConsultTree, contentTarget: r.contentTarget, forDocumentId: id) else {
            if !hadPrevious { service.discardPreviousReading(forDocumentId: id) }
            return nil
        }
        if let e = l.etichetta, e.senzaModelli {
            // La lettura dell'importazione, rifatta: il libro resta com'era, e segue ancora la granularità delle Impostazioni.
            service.store.recordProcessed(id: id, systemVersion: e.sistema, appBuild: e.build, visualResourcesSkipped: e.risorseSaltate)
        } else {
            // L'origine «lettura del Mac», come una lettura arrivata dal Mac sull'iPad (§ 12.12, decisione 3): un cambio di
            // granularità non la fa rielaborare in silenzio con la catena senza modelli (`requiredCacheGranularity`). Una lettura
            // preparata prima delle etichette (build 14 o prima) non dice con quali cure: si prende il livello più basso, così ciò
            // che le manca si offre ancora.
            service.store.recordReceivedReading(id: id, systemVersion: l.etichetta?.sistema ?? SystemGeneration.current,
                                                cureLevel: l.etichetta?.livelloCure ?? CureOffer.macCureLevels[0].level,
                                                at: Date(), visualResourcesSkipped: nil)
        }
        if let p = l.provenienza { libreria.provenienze.registra(p, per: id) }
        let corrente = service.store.document(id: id) ?? prima
        let rapporto = AnnotationReanchoring.reanchor(
            bookmarks: corrente.bookmarks ?? [], underlines: corrente.underlines ?? [], readingPosition: corrente.readingPosition,
            readingAnchor: corrente.readingAnchor, in: ContentAnchorIndex(segments: r.content.pages.flatMap { $0.segments })).report
        service.reanchorAfterProcessing(documentId: id, content: r.content)
        libreria.offerte.togli(id)
        libreria.avvisa()
        if mostraEsito {
            let a = NSAlert()
            a.messageText = ParoleLetturaMigliore.esitoTitolo
            a.informativeText = ParoleLetturaMigliore.esito(rapporto, segnalibri: corrente.bookmarks?.count ?? 0,
                                                            sottolineature: corrente.underlines?.count ?? 0)
            a.addButton(withTitle: ParoleLetturaMigliore.tieni)
            a.addButton(withTitle: ParoleLetturaMigliore.torna)
            a.addButton(withTitle: ParoleLetturaMigliore.piuTardi).keyEquivalent = "\u{1b}"
            a.window.setAccessibilityIdentifier("offerta.esito")
            mostra(a, id: "offerta.esito") { [weak self] k in
                switch k {
                case 0: self?.chiediTieni(id)
                case 1: self?.torna(id)
                default: self?.annuncia(ParoleLetturaMigliore.rimandata)
                }
            }
        }
        return rapporto
    }

    public func chiediTieni(_ id: String) {
        let a = NSAlert()
        a.messageText = ParoleLetturaMigliore.tieniTitolo
        a.informativeText = ParoleLetturaMigliore.tieniTesto
        let annulla = a.addButton(withTitle: ParoleLetturaMigliore.annulla)
        annulla.keyEquivalent = "\r"
        let tieni = a.addButton(withTitle: ParoleLetturaMigliore.tieni)
        tieni.keyEquivalent = ""
        mostra(a, id: "offerta.tieni") { [weak self] k in
            guard let self, k == 1 else { return }
            self.service.discardPreviousReading(forDocumentId: id)
            self.annuncia(ParoleLetturaMigliore.confermata)
            self.libreria.avvisa()
        }
    }

    /// Torna alla lettura di prima: le annotazioni fatte dopo non si perdono (§ 12.14).
    public func torna(_ id: String) {
        for f in libreria.quandoCambiaLettura { f(id) }
        guard let snapshot = service.restorePreviousCache(forDocumentId: id) else { return }
        let restored = service.loadCache(forDocumentId: id).map { ContentAnchorIndex(segments: $0.content.pages.flatMap { $0.segments }) }
        let r = service.store.restore(snapshot, documentId: id, restoredContent: restored)
        var msg = ParoleLetturaMigliore.tornato
        if r.carried > 0 {
            msg += r.orphaned == 0 ? " Anche le annotazioni fatte dopo il cambio di lettura sono al loro posto."
                : " Delle annotazioni fatte dopo il cambio di lettura, \(r.orphaned) sono da ricollocare."
        }
        annuncia(msg)
        libreria.avvisa()
    }

    public func informazioni(_ d: ArchivedDocument) {
        let a = NSAlert()
        a.messageText = d.title
        a.informativeText = ParoleLetturaMigliore.informazioni(
            d, provenienza: libreria.provenienze.provenienza(d.id), offerta: libreria.offertaAperta(d),
            precedente: service.hasPreviousReading(forDocumentId: d.id))
        a.addButton(withTitle: LibraryWording.errorDismiss)
        a.window.setAccessibilityIdentifier("informazioni.finestra")
        mostra(a, id: "informazioni") { _ in }
    }

    /// Un foglio sulla Home (o la scelta di prova).
    private func mostra(_ a: NSAlert, id: String, _ esito: @escaping (Int) -> Void) {
        if let scelteDiProva { esito(scelteDiProva(id)); return }
        let rispondi: (NSApplication.ModalResponse) -> Void = { r in esito(r.rawValue - NSApplication.ModalResponse.alertFirstButtonReturn.rawValue) }
        if let finestra { a.beginSheetModal(for: finestra, completionHandler: rispondi) } else { rispondi(a.runModal()) }
    }
}
