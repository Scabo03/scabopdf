//
//  ReprocessOffer.swift
//  ScaboApp
//
//  L'OFFERTA DI RIELABORAZIONE (LAYER2_PRODUCT_DECISIONS § 12.13 / § 12.14, docs/ANCORE_ANNOTAZIONI.md § 5).
//
//  Si offre, non si impone mai. Si rivolge a chi usa VoiceOver e non è pratico: dev'essere chiara al
//  primo ascolto e impossibile da accettare per sbaglio. Per questo:
//  - l'offerta vive in una schermata a sé, che si apre solo su scelta dell'utente (riga «Lettura
//    migliore disponibile» nella Home, opzioni del file, referto); il fuoco parte dal titolo e dalla
//    spiegazione, non dal pulsante;
//  - la spiegazione dice in parole semplici cosa cambia, quanto tempo serve e cosa succede alle
//    annotazioni;
//  - accettare richiede DUE gesti distinti: «Rielabora…» e poi la conferma in un avviso il cui
//    pulsante preferito è «Annulla»;
//  - la lettura precedente resta sul dispositivo finché l'utente non conferma la nuova: «Torna alla
//    lettura precedente» rimette tutto com'era (cache, annotazioni, posizione, etichetta).
//

import UIKit
import ScaboChain
import ScaboCore

// MARK: - Politica e testi

enum ReprocessOffer {

    /// Generazioni validate dalla doppia rete della build in uso, e l'ultima build che porta una cura da
    /// offrire. Da aggiornare nel giro che valida una nuova generazione o introduce una cura.
    /// La cura della build 53 (risorse visive) chiedeva iOS 17 (il modello d'impaginazione), e sotto l'ultima cura restava la
    /// 50: col sistema minimo 26 (decisione 43, attuata il 9 dicembre 2026) ogni dispositivo la può fare, e il controllo è
    /// tolto. Dal 2026-10-16 il numero della cura vive
    /// in un posto solo, il livello di cure della catena condivisa (`ProcessingChain.cureLevel`, ScaboChain), che porta
    /// anche il pacchetto del Mac.
    /// Le cure MIRATE su singoli documenti di studio (LAYER2 § 0-ter, giro del 2026-11-06) entrano con il registro della
    /// catena condivisa (`TargetedCures`): solo i libri la cui impronta è nel registro le ricevono.
    /// Dalla cura 64 (giro «rifiniture e cure per capacità», 2026-11-07) una cura della catena va a TUTTI E SOLI i libri la
    /// cui lettura cambia, per quanto si sa senza rielaborarli: i libri misurati al banco che la cura lascia identici
    /// (`ProcessingChain.booksUnchangedByCure`) non la ricevono; ogni altro libro sì. Dalla cura 66 (giro «prova 4, segnalibri e
    /// sigle», 2026-11-11) anche i testi normativi seguono questa regola (`ProcessingChain.aknActsUnchangedByCure`).
    static var policy: ReprocessingPolicy {
        let latest = ProcessingChain.cureLevel
        return ReprocessingPolicy(validatedSystemMajors: [26, 27], latestCureBuild: latest,
                                  latestCureBuildForMacReadings: latestCureForMacReadings(upTo: latest),
                                  latestCureBuildForAknActs: latestCureForAknActs,
                                  targetedCureBuilds: TargetedCures.cureBuildByFingerprint,
                                  cureBuilds: cures.map { $0.build },
                                  unchangedByCure: ProcessingChain.booksUnchangedByCure,
                                  aknCureBuilds: aknCures.map { $0.build },
                                  unchangedAknActsByCure: ProcessingChain.aknActsUnchangedByCure)
    }

    /// L'ultima cura da offrire a un testo normativo già importato (decisione 1 del maintainer, 2026-10-17): la più recente
    /// fra le cure della sua catena (`ProcessingChain.curesForAknActs`). Non dipende dal riconoscimento delle risorse visive.
    static var latestCureForAknActs: Int? {
        ProcessingChain.curesForAknActs.filter { $0 <= ProcessingChain.cureLevel }.max()
    }

    /// L'ultima cura che una lettura arrivata dal Mac può ricevere dall'iPad (giro del 2026-10-16): la più recente fra le
    /// cure che non sono già in ogni lettura del Mac (`ProcessingChain.curesAlwaysInMacReadings`: il frazionamento delle
    /// note lunghe, che il Mac fa da sempre) e che il Mac non porta da sé con una lettura nuova
    /// (`ProcessingChain.curesFromTheMacOnly`: rielaborare sull'iPad toglierebbe l'innesto del Mac).
    static func latestCureForMacReadings(upTo latest: Int) -> Int {
        cures.map { $0.build }
            .filter { $0 <= latest && !isNotOfferedToMacReadings($0) }
            .max() ?? latest
    }

    /// Una cura che non si promette né si offre a una lettura arrivata dal Mac.
    static func isNotOfferedToMacReadings(_ build: Int) -> Bool {
        ProcessingChain.curesAlwaysInMacReadings.contains(build) || ProcessingChain.curesFromTheMacOnly.contains(build)
    }

    /// Le cure portate dalle build, in parole semplici, per dire «cosa cambia».
    static let cures: [(build: Int, text: String)] = [
        (45, "i titoli dei paragrafi numerati si trovano nella navigazione per intestazioni"),
        (46, "le parole che il lettore di sistema incollava insieme vengono separate"),
        (47, "il titolo corrente e il numero di pagina in testa e in fondo alle pagine non vengono più letti come testo"),
        (48, "le annotazioni seguono il testo, e nelle testatine fuse con un elenco non si perde più la lettera dell'elenco"),
        (49, "nelle dispense scritte con Pages, Word o Google Docs i titoli si trovano nella navigazione per intestazioni "
            + "e il testo è diviso nei suoi paragrafi; nei codici i titoli delle leggi complementari sono intestazioni; "
            + "nei manuali si trovano i titoli dei paragrafi col segno di paragrafo e le sezioni; tornano letti i titoli "
            + "e le righe di testo che sparivano insieme a una testatina; gli abstract colorati delle riviste e gli "
            + "indirizzi web non sono più letti come titoli"),
        (50, "nei manuali l'etichetta del capitolo e il suo titolo sono un'intestazione sola e i livelli seguono l'indice "
            + "stampato; nei codici il titolo di ogni legge complementare è al primo livello; nelle riviste DPC si leggono "
            + "i titoli bianchi sulla fascia verde; il sommario iniziale col numero di pagina in testa non è più letto come "
            + "titoli; nelle dottrine e nelle massime DeJure i titoli in grassetto si trovano nella navigazione e l'ultima "
            + "pagina degli export brevi si legge; la testatina che il lettore di sistema incollava a una riga di testo "
            + "non viene più letta"),
        (53, "le tabelle e le figure sono riconosciute e annunciate come risorse visive, e si possono estrarre come "
            + "immagine per farle descrivere; il testo che contengono resta leggibile come prima"),
        (55, "le note lunghe si leggono a pezzi, da ascoltare uno alla volta: si annuncia solo il primo pezzo e gli altri "
            + "seguono, come già avveniva per i testi normativi"),
        (56, "molte note che si interrompevano a fine pagina e riprendevano più avanti si leggono intere, e le note lunghe "
            + "sono divise in pezzi più naturali, di solito a fine frase"),
        (57, "altre note che si interrompevano a fine pagina si leggono intere; alcune note che erano incollate per sbaglio "
            + "a un'altra nota, a una scritta a margine o a un titolo ora sono separate; il richiamo alla memoria prima di "
            + "una nota letta più avanti "
            + "comincia sempre a inizio parola; nelle note lunghe che elencano leggi, l'etichetta dell'elenco non resta più "
            + "da sola alla fine di un pezzo"),
        (58, "alcune note dei manuali che si interrompevano a fine pagina, vicino a una scritta a margine, si leggono "
            + "intere; la scritta a margine resta al suo posto"),
        (64, "alcuni titoli di capitolo che sparivano insieme alla testatina che li ripete si leggono di nuovo; nelle "
            + "dispense scritte con Word i titoli in grassetto si trovano nella navigazione per intestazioni; in alcuni libri "
            + "i titoli di sezione separati dal testo da uno spazio bianco sono intestazioni; alcune note stampate coi numeri "
            + "in una colonna a parte si leggono intere e nel loro ordine; alcune carte e figure impaginate allo stesso modo "
            + "su più pagine sono annunciate come risorse visive; con iOS 26.5 alcune parole spezzate in due da un trattino "
            + "invisibile si leggono intere"),
        (66, "il testo non si interrompe più dopo le abbreviazioni delle citazioni, come «disp. trans.» o «et al.», né dopo le "
            + "iniziali di un nome seguite dal cognome, né davanti a una parentesi o a una citazione che continuano la frase; "
            + "alcune note brevi si leggono alla fine vera della frase"),
        (67, "nei libri con alcune pagine spostate rispetto al foglio, le tabelle e le figure di quelle pagine sono riconosciute "
            + "nel punto giusto e, estratte come immagine, mostrano la parte giusta della pagina; qualche figura che prima non "
            + "era annunciata ora lo è; le pagine di quesiti con gli spazi da completare fra parentesi non sono più scambiate "
            + "per un sommario, e si leggono"),
        (70, "nei documenti in cui almeno un decimo del testo è chiaro su uno sfondo scuro, per esempio quelli esportati da Pages "
            + "con le pagine nere e le lettere bianche, il testo chiaro si legge: prima andava perso"),
        (78, "alcune note che non si leggevano mai, perché al loro posto si leggeva un'altra parte del libro per la seconda volta, "
            + "si leggono"),
        (79, "nei codici, e in qualche altro libro, le note che si leggevano sotto un articolo o un capoverso non loro, o staccate dal "
            + "loro seguito, si leggono al loro posto; alcuni numeri che perdevano una o più cifre si leggono interi"),
    ]

    /// Le cure che cambiano la lettura dei testi normativi, in parole semplici (la parte che li riguarda).
    static let aknCures: [(build: Int, text: String)] = [
        (56, "le note lunghe sono divise in pezzi più naturali, di solito a fine frase"),
        (57, "nelle note lunghe che elencano leggi o articoli, l'etichetta dell'elenco non resta più da sola alla fine di un pezzo"),
        (66, "nelle note lunghe i pezzi non si interrompono più dopo l'abbreviazione di una citazione, né fra il numero di un "
            + "comma e la sua indicazione fra parentesi, come «(abrogato)»"),
    ]

    private static var service: LibraryService { .shared }

    static func reason(for doc: ArchivedDocument) -> ReprocessingReason? {
        policy.reason(for: doc, currentSystemVersion: SystemGeneration.current, currentAppBuild: SystemGeneration.appBuild)
    }

    static func eligibleDocuments() -> [ArchivedDocument] {
        policy.eligibleDocuments(service.store.allDocuments(), currentSystemVersion: SystemGeneration.current,
                                 currentAppBuild: SystemGeneration.appBuild)
            .filter { service.hasArchivedSource(forDocumentId: $0.id, kind: $0.sourceKind) }
            .sorted { ($0.lastOpenedAt ?? .distantPast) > ($1.lastOpenedAt ?? .distantPast) }
    }

    /// Libri rielaborati in attesa della scelta. Una copia precedente rimasta da un'elaborazione INTERROTTA
    /// (app chiusa prima della fine: l'etichetta è ancora quella della fotografia, la cache non è stata
    /// sostituita) non è una scelta da fare: si cancella qui, il libro è rimasto com'era.
    static func pendingConfirmation() -> [ArchivedDocument] {
        service.store.allDocuments().filter { doc in
            guard service.hasPreviousReading(forDocumentId: doc.id) else { return false }
            if let snap = service.previousReadingSnapshot(forDocumentId: doc.id),
               snap.processedAt == doc.processedAt, snap.processedAppBuild == doc.processedAppBuild {
                service.discardPreviousReading(forDocumentId: doc.id)
                return false
            }
            return true
        }
    }

    /// Segnalibri e sottolineature di un libro, in parole («2 segnalibri e una sottolineatura»; vuoto se nessuno).
    static func annotationsCountText(_ doc: ArchivedDocument) -> String {
        let b = doc.bookmarks?.count ?? 0
        let u = doc.underlines?.count ?? 0
        var parts: [String] = []
        if b > 0 { parts.append(b == 1 ? "un segnalibro" : "\(b) segnalibri") }
        if u > 0 { parts.append(u == 1 ? "una sottolineatura" : "\(u) sottolineature") }
        return parts.joined(separator: " e ")
    }

    /// Cosa cambia, per questo libro.
    static func whatChanges(_ doc: ArchivedDocument, reason: ReprocessingReason) -> String {
        let since = doc.processedAppBuild.flatMap { Int($0) } ?? 0
        // Un testo normativo riceve solo le cure della sua catena, dette per lui.
        if doc.sourceKind == "akn" {
            // Una cura misurata come cura che lascia identico questo atto non si promette (cura 66 in poi).
            let list = aknCures.filter {
                $0.build > since && $0.build <= (latestCureForAknActs ?? 0) && !policy.aknCureLeavesUnchanged($0.build, doc)
            }.map { $0.text }
            guard !list.isEmpty else { return "" }
            // «di questo tipo» vale per ogni elenco: le note lunghe (56), le note lunghe con un elenco di leggi (57).
            return "Da quando questo testo normativo è stato importato, l'app ha imparato a leggere meglio i testi normativi: "
                + list.joined(separator: "; ") + ". Se il testo non ha note di questo tipo, la nuova lettura resta uguale."
        }
        // Una lettura arrivata dal Mac ha già le cure che il Mac fa da sempre (il frazionamento delle note lunghe), e quelle
        // che riceve dal Mac con una lettura nuova (la 56): non si promettono come novità della rielaborazione sull'iPad.
        let fromMac = doc.readingOrigin == ReadingOrigin.mac
        // Una cura misurata come cura che lascia identico questo libro non si promette (cura 64 in poi).
        let list = cures.filter {
            $0.build > since && $0.build <= policy.latestCureBuild && !(fromMac && isNotOfferedToMacReadings($0.build))
                && !policy.cureLeavesUnchanged($0.build, doc, currentSystemVersion: SystemGeneration.current)
        }.map { $0.text }
        var text = ""
        if doc.readingOrigin == ReadingOrigin.mac {
            text += "La lettura di adesso è arrivata dal Mac: rielaborando il libro qui, l'\(SystemGeneration.deviceName) la sostituisce con la sua. "
        }
        if doc.visualResourcesSkipped != nil {
            text += "L'ultima volta il riconoscimento di tabelle e figure non si è potuto fare, perché la memoria del dispositivo "
                + "non bastava o il modello che riconosce l'impaginazione non si è caricato: rielaborando, l'app ci riprova. "
        }
        if reason == .systemUpdate, let was = doc.processedSystemVersion {
            text += "Questo libro è stato letto con \(was); ora il lettore di sistema è \(SystemGeneration.current), già verificato per questa versione dell'app. "
        }
        if !list.isEmpty {
            // Le cure valgono per alcuni tipi di libri, non per tutti: l'offerta lo dice, così chi ha un libro che non
            // cambia non si aspetta una lettura diversa (revisione indipendente del giro «titoli e testatine»).
            text += "Da quando il libro è stato aperto la prima volta, l'app ha imparato a leggere meglio alcuni libri: "
                + list.joined(separator: "; ") + ". Se questo libro non è fra quelli, la nuova lettura resta uguale."
        }
        // Cura mirata (LAYER2 § 0-ter): solo per i libri del registro, detta per loro (mai titoli né nomi di file).
        if policy.pendingTargetedCureBuild(for: doc, currentAppBuild: SystemGeneration.appBuild) != nil,
           let entry = TargetedCures.entry(forFingerprint: doc.sourceSha256) {
            text += (text.isEmpty ? "" : " ") + "Per questo documento c'è una cura dedicata: " + entry.whatChanges + "."
        }
        return text
    }

    /// Quanto tempo serve, a voce (stima grossolana dichiarata come tale).
    static func howLong(_ doc: ArchivedDocument) -> String {
        switch doc.sourcePageCount {
        case ..<300: return "Di solito serve meno di un minuto."
        case ..<1500: return "Di solito servono uno o due minuti."
        default: return "È un volume molto grande: di solito servono alcuni minuti."
        }
    }

    /// Cosa succede alle annotazioni, con i numeri del libro.
    static func annotationsText(_ doc: ArchivedDocument) -> String {
        let b = doc.bookmarks?.count ?? 0
        let u = doc.underlines?.count ?? 0
        var parts: [String] = []
        if b > 0 { parts.append(b == 1 ? "un segnalibro" : "\(b) segnalibri") }
        if u > 0 { parts.append(u == 1 ? "una sottolineatura" : "\(u) sottolineature") }
        let head = parts.isEmpty
            ? "Non hai segnalibri né sottolineature in questo libro; il punto in cui eri arrivato viene ritrovato nel testo nuovo."
            : "In questo libro hai " + parts.joined(separator: " e ") + ". L'app li cerca nel testo nuovo: quelli che ritrova con sicurezza restano al loro posto; quelli che non ritrova restano nella lista dei segnalibri come «da ricollocare», e te lo dice. Non si cancella nulla."
        return head + " Finché non confermi, la lettura di adesso resta sul dispositivo e puoi tornarci in qualunque momento."
    }

    // MARK: Ingresso

    /// Apre la schermata dell'offerta per un libro (mai l'elaborazione diretta).
    static func presentOffer(for doc: ArchivedDocument, from presenter: UIViewController, onDone: @escaping () -> Void) {
        guard let reason = reason(for: doc) else { return }
        let vc = ReprocessOfferViewController(document: doc, reason: reason, onDone: onDone)
        presenter.present(UINavigationController(rootViewController: vc), animated: Motion.animated())
    }

    /// Azioni per un libro che ha una lettura precedente in attesa di conferma.
    static func presentPendingChoice(for doc: ArchivedDocument, from presenter: UIViewController, onDone: @escaping () -> Void) {
        let sheet = UIAlertController(
            title: doc.title,
            message: doc.readingOrigin == ReadingOrigin.mac
                ? "Questo libro ha una lettura nuova arrivata dal Mac e la lettura di prima è ancora sul dispositivo."
                : "Questo libro è stato rielaborato e la lettura di prima è ancora sul dispositivo.",
            preferredStyle: .actionSheet)
        sheet.addAction(UIAlertAction(title: "Tieni la nuova lettura", style: .default) { [weak presenter] _ in
            guard let presenter else { return }
            askToKeepNewReading(doc.id, from: presenter, onDone: onDone)
        })
        sheet.addAction(UIAlertAction(title: "Torna alla lettura precedente", style: .default) { _ in
            revertToPrevious(doc.id); onDone()
        })
        sheet.addAction(UIAlertAction(title: "Decidi più tardi", style: .cancel))
        FileOptions.configurePopover(sheet, in: presenter)
        presenter.present(sheet, animated: true)
    }

    // MARK: Esecuzione

    /// «Tieni la nuova lettura» cancella la lettura di prima: si chiede conferma in una schermata dell'app
    /// (testo grande pieno), con «Annulla» per primo e in evidenza.
    static func askToKeepNewReading(_ id: String, from presenter: UIViewController, onDone: @escaping () -> Void) {
        ReprocessConfirmViewController.present(
            from: presenter, identifier: "confirm.keep",
            question: "Tenere la nuova lettura?",
            explanation: "La lettura di prima verrà cancellata dal dispositivo e non potrai più tornarci. Le tue annotazioni restano.",
            actionTitle: "Tieni la nuova lettura") {
                confirmNewReading(id); onDone()
            }
    }

    static func confirmNewReading(_ id: String) {
        service.discardPreviousReading(forDocumentId: id)
        UIAccessibility.post(notification: .announcement, argument: "Nuova lettura confermata. La lettura precedente è stata cancellata.")
    }

    /// Torna alla lettura di prima. Le annotazioni fatte DOPO la rielaborazione non si perdono (§ 12.14): si
    /// riancorano sul contenuto ripristinato, o restano dichiarate «da ricollocare».
    static func revertToPrevious(_ id: String) {
        guard let snapshot = service.restorePreviousCache(forDocumentId: id) else { return }
        let restored = service.loadCache(forDocumentId: id).map { ContentAnchorIndex(segments: $0.content.pages.flatMap { $0.segments }) }
        let r = service.store.restore(snapshot, documentId: id, restoredContent: restored)
        var msg = "Sei tornato alla lettura precedente."
        if r.carried > 0 {
            msg += r.orphaned == 0
                ? " Anche le annotazioni fatte dopo la rielaborazione sono al loro posto."
                : " Delle annotazioni fatte dopo la rielaborazione, \(r.orphaned) sono da ricollocare."
        }
        UIAccessibility.post(notification: .announcement, argument: msg)
    }

    /// Rielabora il libro: conia le ancore mancanti sul contenuto di adesso, mette da parte la lettura
    /// di adesso, elabora nella schermata dedicata (§ 12.9), riancora le annotazioni sul testo nuovo e
    /// mostra l'esito. Su annullamento o errore il libro resta esattamente com'era.
    static func run(documentId id: String, from presenter: UIViewController, onDone: @escaping (ReanchorReport?) -> Void) {
        guard let doc = service.store.document(id: id),
              service.hasArchivedSource(forDocumentId: id, kind: doc.sourceKind) else {
            DocumentOpener.presentError("Il file di origine di questo libro non è più sul dispositivo: non si può rielaborare.", from: presenter)
            onDone(nil); return
        }
        // 1. Ancore mancanti, a contenuto fermo (gli id di adesso sono ancora veri).
        if let cached = service.loadCache(forDocumentId: id) {
            DocumentOpener.mintMissingAnchors(
                documentId: id, in: ContentAnchorIndex(segments: cached.content.pages.flatMap { $0.segments }))
        }
        // 2. La lettura di adesso si mette da parte.
        guard let snapshot = service.store.readingSnapshot(documentId: id) else { onDone(nil); return }
        do { try service.stashPreviousReading(snapshot, forDocumentId: id) } catch {
            DocumentOpener.presentError("Non c'è spazio per conservare la lettura di adesso: la rielaborazione non parte.", from: presenter)
            onDone(nil); return
        }
        // 3. Elaborazione nella schermata dedicata.
        let large = doc.sourcePageCount > DocumentOpener.LARGE_DOCUMENT_PAGE_THRESHOLD
        // La granularità scelta nelle Impostazioni (dal 2026-11-10, regola condivisa col Mac), non sempre quella predefinita:
        // altrimenti la prossima apertura rielaborerebbe di nuovo.
        let target = service.processingGranularity(isAkn: doc.sourceKind == "akn", large: large)
        // Un testo normativo si rielabora con la sua catena (decisione 1 del maintainer, 2026-10-17), un PDF con quella dei PDF.
        let processor: DocumentProcessing = doc.sourceKind == "akn" ? AknDocumentProcessor() : DocumentProcessor()
        let vc = ProcessingViewController(
            fileURL: service.archivedSourceURL(forDocumentId: id, kind: doc.sourceKind), sourceName: doc.title,
            granularityTarget: target, buildDoctrine: !large, processor: processor)
        vc.onOutcome = { [weak presenter] outcome in
            let visualSkipped = (processor as? DocumentProcessor)?.visualResourcesMissingReason
            switch outcome {
            case .success(let document, let content, let doctrine):
                // La cache e l'etichetta di generazione, poi il riancoraggio, fuori dal filo principale, CON LA SCHERMATA
                // D'ELABORAZIONE ANCORA SU, come l'apertura: la Home sotto non si tocca e nessuno apre il libro a metà; poi la
                // schermata si chiude e compare il referto (giro «prove rifatte e granularità», 2026-11-10: ScaboChain
                // `storeProcessedReadingOffMain`, lo stesso risultato di prima; rilievo R9 della revisione indipendente: prima
                // la schermata si chiudeva subito e la finestra senza schermata durava la scrittura della cache in più).
                service.storeProcessedReadingOffMain(
                    documentId: id, document: document, content: content, doctrineContent: doctrine,
                    large: large, target: target, visualResourcesSkipped: visualSkipped) { _ in
                    // 4. Riancoraggio sul testo nuovo (fuori dal thread principale: sui codici l'indice costa).
                    let segments = content.pages.flatMap { $0.segments }
                    let current = service.store.document(id: id) ?? doc
                    DispatchQueue.global(qos: .userInitiated).async {
                        let out = AnnotationReanchoring.reanchor(
                            bookmarks: current.bookmarks ?? [], underlines: current.underlines ?? [],
                            readingPosition: current.readingPosition, readingAnchor: current.readingAnchor,
                            in: ContentAnchorIndex(segments: segments))
                        DispatchQueue.main.async {
                            service.store.applyAnnotationState(
                                documentId: id, bookmarks: out.bookmarks, underlines: out.underlines,
                                readingPosition: out.readingPosition, readingAnchor: out.readingAnchor,
                                readingPositionIsApproximate: out.readingPositionIsApproximate ? true : nil)
                            presenter?.dismiss(animated: true) {
                                guard let presenter else { return }
                                let result = ReprocessResultViewController(documentId: id, report: out.report,
                                                                           positionApproximate: out.readingPositionIsApproximate) {
                                    onDone(out.report)
                                }
                                presenter.present(UINavigationController(rootViewController: result), animated: Motion.animated())
                            }
                        }
                    }
                }
            case .cancelled:
                presenter?.dismiss(animated: true) {
                    guard presenter != nil else { return }
                    if let snap = service.restorePreviousCache(forDocumentId: id) { service.store.restore(snap, documentId: id) }
                    UIAccessibility.post(notification: .announcement, argument: "Rielaborazione annullata. Il libro è rimasto com'era.")
                    onDone(nil)
                }
            case .failure(let message):
                presenter?.dismiss(animated: true) {
                    guard let presenter else { return }
                    if let snap = service.restorePreviousCache(forDocumentId: id) { service.store.restore(snap, documentId: id) }
                    DocumentOpener.presentError(message + " Il libro è rimasto com'era.", from: presenter)
                    onDone(nil)
                }
            }
        }
        presenter.present(vc, animated: Motion.animated())
    }

    /// Testo dell'esito, in parole semplici. Senza le pagine del file originale (un testo normativo) il salto di un segnalibro
    /// da ricollocare e la posizione non ritrovata con sicurezza portano vicino al punto di prima, non all'inizio di una pagina
    /// (`ContinuousReadingViewController`, `AnnotationReanchoring`).
    static func resultText(_ r: ReanchorReport, positionApproximate: Bool, hasOriginalPages: Bool = true) -> String {
        var lines: [String] = ["Il libro è stato rielaborato."]
        let bTotal = r.bookmarksRelocated + r.bookmarksOrphaned + r.bookmarksWithoutAnchor
        let uTotal = r.underlinesRelocated + r.underlinesOrphaned + r.underlinesWithoutAnchor
        if bTotal > 0 {
            let lost = r.bookmarksOrphaned + r.bookmarksWithoutAnchor
            lines.append(lost == 0
                ? "Tutti i segnalibri sono al loro posto (\(bTotal))."
                : "Segnalibri al loro posto: \(r.bookmarksRelocated) su \(bTotal). Da ricollocare: \(lost); li trovi in fondo alla lista dei segnalibri, e il salto porta "
                    + (hasOriginalPages ? "all'inizio della pagina da cui venivano." : "vicino al punto da cui venivano."))
        }
        if uTotal > 0 {
            let lost = r.underlinesOrphaned + r.underlinesWithoutAnchor
            lines.append(lost == 0
                ? "Tutte le sottolineature sono al loro posto (\(uTotal))."
                : "Sottolineature al loro posto: \(r.underlinesRelocated) su \(uTotal). \(lost) non sono state ritrovate: restano salvate ma non si vedono; tornando alla lettura precedente riappaiono.")
        }
        lines.append(positionApproximate
            ? "Il punto in cui eri arrivato non è stato ritrovato con sicurezza: riaprendo il libro partirai "
                + (hasOriginalPages ? "dall'inizio della stessa pagina." : "vicino al punto di prima.")
            : "Il punto in cui eri arrivato è stato ritrovato.")
        lines.append("Puoi tenere la nuova lettura oppure tornare a quella di prima. Se non decidi adesso, la scelta resta disponibile fra le opzioni del libro.")
        return lines.joined(separator: " ")
    }
}

// MARK: - Schermata a testo con pulsanti (base comune, accessibile)

class ReprocessTextViewController: UIViewController, EscapeClosable {
    let stack = UIStackView()
    /// L'azione di «Annulla» o «Chiudi» di questa finestra, se ne ha uno: Esc fa la stessa cosa (EscapeKey.swift).
    var escapeAction: (() -> Void)?
    var hasEscapeAction: Bool { escapeAction != nil }
    func performEscapeAction() { escapeAction?() }
    private let scroll = UIScrollView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .scaboPage
        scroll.translatesAutoresizingMaskIntoConstraints = false
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        scroll.addSubview(stack)
        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.readableContentGuide.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.readableContentGuide.trailingAnchor),
            stack.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor),
        ])
    }

    @discardableResult
    func addHeading(_ text: String) -> UILabel {
        let l = label(text, style: .title2)
        l.accessibilityTraits.insert(.header)
        stack.addArrangedSubview(l)
        return l
    }

    func addParagraph(_ text: String, identifier: String? = nil) {
        let l = label(text, style: .body)
        l.accessibilityIdentifier = identifier
        stack.addArrangedSubview(l)
    }

    @discardableResult
    func addButton(_ title: String, prominent: Bool, identifier: String, action: @escaping () -> Void) -> UIButton {
        var config: UIButton.Configuration = prominent ? .filled() : .bordered()
        config.title = title
        config.buttonSize = .large
        let b = UIButton(configuration: config, primaryAction: UIAction { _ in action() })
        b.accessibilityIdentifier = identifier
        b.titleLabel?.adjustsFontForContentSizeCategory = true
        b.heightAnchor.constraint(greaterThanOrEqualToConstant: 50).isActive = true
        b.applyScaboLook(ScaboButtonLook(radius: 14, quiet: !prominent))
        stack.addArrangedSubview(b)
        return b
    }

    private func label(_ text: String, style: UIFont.TextStyle) -> UILabel {
        let l = UILabel()
        l.text = text
        l.numberOfLines = 0
        l.font = .preferredFont(forTextStyle: style)
        l.textColor = .scaboText
        l.adjustsFontForContentSizeCategory = true
        return l
    }
}

// MARK: - L'offerta

final class ReprocessOfferViewController: ReprocessTextViewController {
    private let document: ArchivedDocument
    private let reason: ReprocessingReason
    private let onDone: () -> Void
    private var heading: UILabel?

    init(document: ArchivedDocument, reason: ReprocessingReason, onDone: @escaping () -> Void) {
        self.document = document
        self.reason = reason
        self.onDone = onDone
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Lettura migliore"
        escapeAction = { [weak self] in self?.dismiss(animated: true) }
        navigationItem.leftBarButtonItem = .scabo(title: "Chiudi", main: false) { [weak self] in self?.escapeAction?() }
        heading = addHeading("Rielaborare «\(document.title)»?")
        addParagraph("Cosa cambia. " + ReprocessOffer.whatChanges(document, reason: reason), identifier: "offer.what")
        addParagraph("Quanto tempo serve. " + ReprocessOffer.howLong(document), identifier: "offer.time")
        addParagraph("Le tue annotazioni. " + ReprocessOffer.annotationsText(document), identifier: "offer.annotations")
        addButton("Rielabora…", prominent: true, identifier: "offer.accept") { [weak self] in self?.askConfirmation() }
        addButton("Non ora", prominent: false, identifier: "offer.decline") { [weak self] in self?.dismiss(animated: true) }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        // Il fuoco parte dal titolo: si ascolta prima la domanda, mai il pulsante.
        UIAccessibility.post(notification: .screenChanged, argument: heading)
    }

    /// Secondo gesto, distinto: una schermata di conferma con «Annulla» per primo e in evidenza.
    private func askConfirmation() {
        ReprocessConfirmViewController.present(
            from: self, identifier: "confirm.reprocess",
            question: "Confermi la rielaborazione?",
            explanation: "«\(document.title)» verrà letto di nuovo. La lettura di adesso resta sul dispositivo finché non confermi quella nuova.",
            actionTitle: "Rielabora") { [weak self] in self?.start() }
    }

    private func start() {
        guard let presenter = presentingViewController else { return }
        let id = document.id
        let onDone = self.onDone
        dismiss(animated: true) {
            ReprocessOffer.run(documentId: id, from: presenter) { _ in onDone() }
        }
    }
}

// MARK: - La conferma (secondo gesto)

/// Conferma d'una scelta che conta: domanda, spiegazione, «Annulla» per primo e in evidenza, poi l'azione.
/// Schermata dell'app (non un avviso di sistema) per avere il testo grande pieno e l'audit d'accessibilità.
final class ReprocessConfirmViewController: ReprocessTextViewController {
    private let question: String
    private let explanation: String
    private let actionTitle: String
    private let identifier: String
    private let onConfirm: () -> Void
    private var heading: UILabel?
    /// Vero se la conferma è entrata nella stessa scheda della schermata che la chiede (invece di una seconda scheda
    /// sopra): «Annulla» torna indietro, l'azione la lascia chiudere a chi l'ha chiesta.
    private var pushed = false

    /// La conferma come pagina successiva della STESSA scheda (giro del 2026-10-16, ricezione dal Mac): sull'iPad due
    /// schede sovrapposte lasciano visibile il testo di quella di sotto, che l'audit d'accessibilità segnala.
    static func push(on navigation: UINavigationController, identifier: String, question: String, explanation: String,
                     actionTitle: String, onConfirm: @escaping () -> Void) {
        let vc = ReprocessConfirmViewController(identifier: identifier, question: question, explanation: explanation,
                                                actionTitle: actionTitle, onConfirm: onConfirm)
        vc.pushed = true
        navigation.pushViewController(vc, animated: Motion.animated())
    }

    static func present(from presenter: UIViewController, identifier: String, question: String, explanation: String,
                        actionTitle: String, onConfirm: @escaping () -> Void) {
        let vc = ReprocessConfirmViewController(identifier: identifier, question: question, explanation: explanation,
                                                actionTitle: actionTitle, onConfirm: onConfirm)
        let nav = UINavigationController(rootViewController: vc)
        nav.modalPresentationStyle = .formSheet
        presenter.present(nav, animated: Motion.animated())
    }

    private init(identifier: String, question: String, explanation: String, actionTitle: String, onConfirm: @escaping () -> Void) {
        self.identifier = identifier
        self.question = question
        self.explanation = explanation
        self.actionTitle = actionTitle
        self.onConfirm = onConfirm
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Conferma"
        heading = addHeading(question)
        addParagraph(explanation, identifier: "\(identifier).text")
        escapeAction = { [weak self] in
            guard let self else { return }
            if self.pushed { self.navigationController?.popViewController(animated: Motion.animated()) }
            else { self.dismiss(animated: true) }
        }
        addButton("Annulla", prominent: true, identifier: "\(identifier).cancel") { [weak self] in self?.escapeAction?() }
        addButton(actionTitle, prominent: false, identifier: "\(identifier).ok") { [weak self] in
            guard let self else { return }
            let onConfirm = self.onConfirm
            if self.pushed { onConfirm() } else { self.dismiss(animated: true) { onConfirm() } }
        }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIAccessibility.post(notification: .screenChanged, argument: heading)
    }
}

// MARK: - L'esito

final class ReprocessResultViewController: ReprocessTextViewController {
    private let documentId: String
    private let report: ReanchorReport
    private let positionApproximate: Bool
    private let onDone: () -> Void
    private var heading: UILabel?

    init(documentId: String, report: ReanchorReport, positionApproximate: Bool, onDone: @escaping () -> Void) {
        self.documentId = documentId
        self.report = report
        self.positionApproximate = positionApproximate
        self.onDone = onDone
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Rielaborazione"
        heading = addHeading("Rielaborazione conclusa")
        let hasOriginalPages = LibraryService.shared.store.document(id: documentId)?.sourceKind != "akn"
        addParagraph(ReprocessOffer.resultText(report, positionApproximate: positionApproximate, hasOriginalPages: hasOriginalPages),
                     identifier: "result.text")
        addButton("Tieni la nuova lettura", prominent: true, identifier: "result.keep") { [weak self] in
            guard let self else { return }
            ReprocessOffer.askToKeepNewReading(self.documentId, from: self) { [weak self] in self?.close() }
        }
        addButton("Torna alla lettura precedente", prominent: false, identifier: "result.revert") { [weak self] in
            guard let self else { return }
            ReprocessOffer.revertToPrevious(self.documentId); self.close()
        }
        addButton("Decidi più tardi", prominent: false, identifier: "result.later") { [weak self] in self?.close() }
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIAccessibility.post(notification: .screenChanged, argument: heading)
    }

    private func close() {
        let onDone = self.onDone
        dismiss(animated: true) { onDone() }
    }
}

// MARK: - L'elenco dei libri (dalla Home)

final class ReprocessListViewController: SoberListViewController, UITableViewDataSource, UITableViewDelegate {
    private var eligible: [ArchivedDocument] = []
    private var pending: [ArchivedDocument] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Lettura migliore"
        tableView.preservesSuperviewLayoutMargins = true   // i margini della pagina: il riquadro comincia sotto il titolo
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "cell")
        reload()
    }

    private func reload() {
        pending = ReprocessOffer.pendingConfirmation()
        let pendingIds = Set(pending.map { $0.id })
        eligible = ReprocessOffer.eligibleDocuments().filter { !pendingIds.contains($0.id) }
        tableView.reloadData()
    }

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? max(eligible.count, 1) : pending.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        section == 0 ? "Libri che si possono rielaborare" : (pending.isEmpty ? nil : "Rielaborati, in attesa di conferma")
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        section == 0
            ? "Ogni libro si rielabora solo se lo scegli tu, uno alla volta. Tocca un libro per sapere cosa cambia."
            : nil
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        var config = cell.defaultContentConfiguration()
        config.textProperties.numberOfLines = 0
        config.secondaryTextProperties.numberOfLines = 0
        if indexPath.section == 0 {
            if eligible.isEmpty {
                config.text = "Nessun libro da rielaborare."
                cell.accessoryType = .none
                cell.selectionStyle = .none
            } else {
                let d = eligible[indexPath.row]
                config.text = d.title
                config.secondaryText = "\(d.sourcePageCount) pagine"
                cell.accessoryType = .disclosureIndicator
                cell.accessibilityHint = "Apre la spiegazione: niente parte senza la tua conferma."
            }
        } else {
            let d = pending[indexPath.row]
            config.text = d.title
            config.secondaryText = "Da confermare: tieni la nuova lettura o torna a quella di prima."
            cell.accessoryType = .disclosureIndicator
        }
        cell.contentConfiguration = config
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: false)
        if indexPath.section == 0 {
            guard !eligible.isEmpty else { return }
            ReprocessOffer.presentOffer(for: eligible[indexPath.row], from: self) { [weak self] in self?.reload() }
        } else {
            ReprocessOffer.presentPendingChoice(for: pending[indexPath.row], from: self) { [weak self] in self?.reload() }
        }
    }
}
