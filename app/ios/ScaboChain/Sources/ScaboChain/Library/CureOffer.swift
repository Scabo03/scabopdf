//
//  CureOffer.swift
//  ScaboChain (fino al 2026-12-23 in ScaboApp, `ReprocessOffer`; condiviso con l'app Mac: stessa politica, stesse parole)
//
//  L'OFFERTA «LETTURA MIGLIORE DISPONIBILE» (LAYER2_PRODUCT_DECISIONS § 12.13): a quali libri va, e che cosa dice che cambia. La
//  regola è di ScaboCore (`ReprocessingPolicy`); qui stanno le costanti di prodotto — le generazioni validate, le cure e le loro
//  parole — e, dal giro «correzioni, residui e pulizia» (2026-12-23, LAYER2 § 12.16, decisione 54), il modo di leggere le etichette dei
//  libri del Mac: sull'iPad il numero della build e il livello delle cure sono la stessa cosa, sul Mac no.
//  Le schermate restano delle app: `ReprocessOffer` sull'iPad, `OffertaMac` sul Mac.
//

import Foundation
import ScaboCore

public enum CureOffer {

    /// Le versioni maggiori del sistema che la doppia rete ha validato. Da aggiornare nel giro che valida una generazione nuova.
    public static let validatedSystemMajors: Set<Int> = [26, 27]

    /// Generazioni validate dalla doppia rete della build in uso, e l'ultima build che porta una cura da
    /// offrire. Da aggiornare nel giro che valida una nuova generazione o introduce una cura.
    /// La cura della build 53 (risorse visive) chiedeva iOS 17 (il modello d'impaginazione), e sotto l'ultima cura restava la
    /// 50: col sistema minimo 26 (decisione 43, attuata il 9 dicembre 2026) ogni dispositivo la può fare, e il controllo è
    /// tolto. Dal 2026-10-16 il numero della cura vive
    /// in un posto solo, il livello di cure della catena condivisa (`ProcessingChain.cureLevel`), che porta
    /// anche il pacchetto del Mac.
    /// Le cure MIRATE su singoli documenti di studio (LAYER2 § 0-ter, giro del 2026-11-06) entrano con il registro della
    /// catena condivisa (`TargetedCures`): solo i libri la cui impronta è nel registro le ricevono.
    /// Dalla cura 64 (giro «rifiniture e cure per capacità», 2026-11-07) una cura della catena va a TUTTI E SOLI i libri la
    /// cui lettura cambia, per quanto si sa senza rielaborarli: i libri misurati al banco che la cura lascia identici
    /// (`ProcessingChain.booksUnchangedByCure`) non la ricevono; ogni altro libro sì. Dalla cura 66 (giro «prova 4, segnalibri e
    /// sigle», 2026-11-11) anche i testi normativi seguono questa regola (`ProcessingChain.aknActsUnchangedByCure`).
    public static var policy: ReprocessingPolicy {
        let latest = ProcessingChain.cureLevel
        return ReprocessingPolicy(validatedSystemMajors: validatedSystemMajors, latestCureBuild: latest,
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
    public static var latestCureForAknActs: Int? {
        ProcessingChain.curesForAknActs.filter { $0 <= ProcessingChain.cureLevel }.max()
    }

    /// L'ultima cura che una lettura arrivata dal Mac può ricevere dall'iPad (giro del 2026-10-16): la più recente fra le
    /// cure che non sono già in ogni lettura del Mac (`ProcessingChain.curesAlwaysInMacReadings`: il frazionamento delle
    /// note lunghe, che il Mac fa da sempre) e che il Mac non porta da sé con una lettura nuova
    /// (`ProcessingChain.curesFromTheMacOnly`: rielaborare sull'iPad toglierebbe l'innesto del Mac).
    public static func latestCureForMacReadings(upTo latest: Int) -> Int {
        cures.map { $0.build }
            .filter { $0 <= latest && !isNotOfferedToMacReadings($0) }
            .max() ?? latest
    }

    /// Una cura che non si promette né si offre a una lettura arrivata dal Mac.
    public static func isNotOfferedToMacReadings(_ build: Int) -> Bool {
        ProcessingChain.curesAlwaysInMacReadings.contains(build) || ProcessingChain.curesFromTheMacOnly.contains(build)
    }

    /// Le cure portate dalle build, in parole semplici, per dire «cosa cambia».
    public static let cures: [(build: Int, text: String)] = [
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
            + "immagine per farle descrivere"),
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
        (80, "le tabelle, i grafici e le figure riconosciuti con sicurezza si annunciano una volta sola, e il testo che contengono si "
            + "legge aprendoli, invece di mescolarsi al resto; le note stampate grandi quasi come il testo si leggono come note, e non "
            + "più in mezzo alle frasi; i titoli stampati grandi come il testo si trovano nella navigazione per intestazioni"),
        (81, "le bibliografie si leggono una voce alla volta, e si saltano con un'azione; le scritte bianche su uno sfondo colorato, spesso "
            + "titoli, si leggono: prima andavano perse; in qualche pagina a due colonne si legge anche quella che restava fuori; il testo "
            + "barrato si legge fra «inizio testo barrato» e «fine testo barrato»"),
        (82, "si leggono delle pagine che prima si saltavano per intero, perché l'app le scambiava per la pagina dell'editore o per un indice; "
            + "tornano delle righe che sparivano perché uguali su più pagine, come il titolo «Premessa» di più capitoli; delle note che si leggevano "
            + "spezzate in due si leggono intere, e nella navigazione per intestazioni ci sono anche dei titoli numerati lunghi due o tre righe; nei "
            + "testi di legge con le modifiche in vista anche il testo nuovo ha i suoi avvisi, «inizio testo aggiunto» e «fine testo aggiunto»"),
        (83, "si leggono dei segni che prima non si sentivano, come le lettere greche, le frecce e i segni di spunta stampati con un carattere speciale, e le "
            + "voci d'elenco segnate con una lettera greca stanno ognuna per conto suo"),
    ]

    /// Le cure che cambiano la lettura dei testi normativi, in parole semplici (la parte che li riguarda).
    public static let aknCures: [(build: Int, text: String)] = [
        (56, "le note lunghe sono divise in pezzi più naturali, di solito a fine frase"),
        (57, "nelle note lunghe che elencano leggi o articoli, l'etichetta dell'elenco non resta più da sola alla fine di un pezzo"),
        (66, "nelle note lunghe i pezzi non si interrompono più dopo l'abbreviazione di una citazione, né fra il numero di un "
            + "comma e la sua indicazione fra parentesi, come «(abrogato)»"),
    ]

    /// Cosa cambia, per questo libro. `currentAppBuild`: la build in uso, come la vuole `ReprocessingPolicy` (sul Mac il livello delle
    /// cure, vedi `asOnTheIPad`). Le parole sono le stesse sul Mac: dalla sua build 16 anche lì le figure si estraggono come immagine.
    public static func whatChanges(_ doc: ArchivedDocument, reason: ReprocessingReason,
                                   currentAppBuild: String? = SystemGeneration.appBuild) -> String {
        let policy = Self.policy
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
        if policy.pendingTargetedCureBuild(for: doc, currentAppBuild: currentAppBuild) != nil,
           let entry = TargetedCures.entry(forFingerprint: doc.sourceSha256) {
            text += (text.isEmpty ? "" : " ") + "Per questo documento c'è una cura dedicata: " + entry.whatChanges + "."
        }
        return text
    }

    /// Quanto tempo serve, a voce (stima grossolana dichiarata come tale).
    public static func howLong(_ doc: ArchivedDocument) -> String {
        switch doc.sourcePageCount {
        case ..<300: return "Di solito serve meno di un minuto."
        case ..<1500: return "Di solito servono uno o due minuti."
        default: return "È un volume molto grande: di solito servono alcuni minuti."
        }
    }

    // MARK: I libri del Mac (2026-12-23, LAYER2 § 12.16, decisione 54)
    //
    // Un libro letto dal Mac senza modelli porta, in `processedAppBuild`, il numero della build DEL MAC (1, 2, … 14), che conta per
    // conto suo; una lettura coi modelli porta già il livello delle cure (`recordReceivedReading`). La politica parla in livelli di cure.

    /// Il livello delle cure di ogni build del Mac: da quella build in poi, fino alla riga dopo. Ricavato dal commit di ogni build
    /// (docs/RELEASE_TESTFLIGHT.md). QUANDO CAMBIA `ProcessingChain.cureLevel` si aggiunge una riga con la prossima build del Mac: una
    /// prova (`CureOfferTests`) resta rossa finché l'ultima riga non dice il livello di adesso.
    public static let macCureLevels: [(fromBuild: Int, level: Int)] = [(1, 66), (4, 67), (7, 70), (14, 78), (15, 79), (16, 80), (17, 81), (18, 82),
                                                                           (19, 83)]

    /// Il livello delle cure della build `build` del Mac; `nil` se il numero non è di una build del Mac.
    public static func cureLevel(ofMacBuild build: Int) -> Int? {
        macCureLevels.last { $0.fromBuild <= build }?.level
    }

    /// Il libro del Mac con l'etichetta come la porterebbe l'iPad: il livello delle cure con cui è stato letto. Una lettura fatta dalla
    /// build in uso ha tutte le cure di adesso; una senza etichetta non si sa, e resta senza. L'origine «dal Mac» qui non conta: dice
    /// all'iPad di aspettare la lettura nuova dal Mac, e il Mac è qui.
    public static func asOnTheIPad(_ doc: ArchivedDocument, macBuild: String? = SystemGeneration.appBuild) -> ArchivedDocument {
        var d = doc
        let label = doc.processedAppBuild
        if doc.readingOrigin != ReadingOrigin.mac {
            d.processedAppBuild = (label == macBuild ? ProcessingChain.cureLevel
                                   : label.flatMap { Int($0) }.flatMap { cureLevel(ofMacBuild: $0) }).map { String($0) }
        }
        d.readingOrigin = nil
        // Il riconoscimento di tabelle e figure ritentato con questa versione dell'app: non si ripropone (vedi il campo).
        d.visualResourcesRetriedBuild = doc.visualResourcesRetriedBuild != nil && doc.visualResourcesRetriedBuild == macBuild
            ? currentBuildOnTheMac : nil
        return d
    }

    /// La build in uso sul Mac, nella lingua della politica: il livello delle cure.
    public static var currentBuildOnTheMac: String { String(ProcessingChain.cureLevel) }

    /// Perché questo libro del Mac può avere una lettura migliore, o `nil`.
    public static func reasonOnTheMac(_ doc: ArchivedDocument, systemVersion: String = SystemGeneration.current,
                                      macBuild: String? = SystemGeneration.appBuild) -> ReprocessingReason? {
        policy.reason(for: asOnTheIPad(doc, macBuild: macBuild), currentSystemVersion: systemVersion, currentAppBuild: currentBuildOnTheMac)
    }
}
