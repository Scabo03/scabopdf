//
//  DocumentLanguage.swift
//  ScaboCore (fino al 1° gennaio 2027 in ScaboApp)
//
//  LA LINGUA delle parole del libro (WCAG 3.1.1 e 3.1.2; LAYER2 § 12.16, decisioni 55 e 59). Su iPhone e iPad dice con quale voce si sentono; su tutti, Mac
//  compreso, in che lingua si nominano i segni che una voce non sa dire (`SpokenSigns`).
//
//  1. LA LINGUA DEL DOCUMENTO (3.1.1, livello A; giro «accessibilità e completamento», 2026-10-18). Fino alla build 58 ogni lettura
//     dichiarava l'italiano: giusto per i libri del progetto, sbagliato per un libro in un'altra lingua. Si ricava dal testo col
//     riconoscitore di sistema (NaturalLanguage), A VOTI: un campione preso lungo tutto il documento si divide in pezzi di almeno
//     `pieceLength` caratteri, ciascuno dice la sua lingua, e i voti si contano a lettere. Fino alla build 79 al riconoscitore si dava
//     tutto il campione in una volta, ma davanti a una stringa lunga risponde guardando i soli primi cento caratteri (misurato il 26
//     dicembre 2026 su iOS 26.5, iOS 27 e macOS 27): decideva la prima riga stampata, e quattro documenti inglesi su diciotto, con una
//     riga italiana o dei nomi in copertina, si leggevano tutti con la voce italiana.
//     Misura coi voti: nei documenti inglesi l'inglese prende fra l'82 e il 98 per cento delle lettere, negli italiani l'italiano fra il
//     61 e il 98; giusti 83 documenti su 83 (i 52 volumi del banco e i 31 di finanza; il bilingue resta italiano, che ha più lettere).
//
//  2. LA LINGUA DI UN CAPOVERSO INTERO (3.1.2, livello AA; decisione 55 del maintainer, 27 dicembre 2026). Un capoverso tutto in
//     un'altra lingua si dichiara in quella lingua, e la voce cambia; le singole parole e le note no. La regola è prudente: nessun pezzo
//     del capoverso è nella lingua del documento, e almeno tre su quattro sono in una lingua sola fra quelle di `paragraphLanguages`.
//     Così non cambia voce una frase italiana con dentro il titolo di un'opera straniera. Si decide quando la cella serve, un capoverso
//     alla volta: quasi sempre basta il primo pezzo.
//

import Foundation
import NaturalLanguage

public enum DocumentLanguage {
    /// La lingua dell'INTERFACCIA: tutte le scritte dell'app sono in italiano. Dichiarata all'avvio sull'app e sulla
    /// finestra (`SceneDelegate`): senza, VoiceOver userebbe la lingua dell'utente (`UIAccessibility.h`: «If no language is
    /// set, the user's language is used»), e su un apparecchio in inglese leggeva le scritte italiane con la voce inglese.
    public static let interfaceCode = "it"
    /// La lingua di difetto dei libri: i libri dell'app sono in italiano.
    public static let defaultCode = "it"
    /// La quota delle lettere che un'altra lingua deve avere, più della metà, perché prenda il posto dell'italiano.
    static let minimumShare = 0.5
    /// Caratteri minimi del campione perché un'altra lingua prenda il posto dell'italiano.
    public static let minimumSample = 2_000
    /// Caratteri massimi del campione (distribuito su tutto il documento).
    public static let maximumSample = 60_000
    /// Un pezzo di testo da riconoscere: almeno tanti caratteri. Oltre il centinaio il riconoscitore non ne guarda altri.
    static let pieceLength = 120

    /// Le lingue in cui un capoverso intero può cambiare voce: quelle che nei libri del banco ci sono davvero. Le altre che il
    /// riconoscitore propone (rumeno, olandese, vietnamita) sono quasi sempre italiano, latino o nomi propri.
    static let paragraphLanguages: Set<String> = ["it", "en", "fr", "de", "es"]
    /// Quanti pezzi del campione votano al più, presi a passo costante: bastano, e la lettura si apre sul thread principale.
    static let maximumPieces = 120
    /// Quanto dev'essere sicuro il riconoscitore perché un pezzo conti per un'altra lingua (di più se il capoverso è un pezzo solo: una frase
    /// italiana piena di latino passava per spagnola), e quanto perché conti per quella del documento (meno: nel dubbio la voce non cambia).
    static let foreignConfidence = 0.8
    static let singlePieceConfidence = 0.9
    static let homeConfidence = 0.5
    /// La quota dei pezzi che devono essere nella stessa altra lingua.
    static let foreignPieceShare = 0.75

    /// Il codice BCP 47 della lingua del documento: l'italiano, o un'altra lingua che ha più della metà delle lettere.
    public static func code(for segments: [ContentSegment]) -> String {
        let sample = self.sample(segments)
        guard sample.count >= minimumSample else { return defaultCode }
        var votes: [String: Int] = [:]
        var total = 0
        let pieces = self.pieces(of: sample)
        let step = max(1, Int((Double(pieces.count) / Double(maximumPieces)).rounded(.up)))
        for piece in stride(from: 0, to: pieces.count, by: step).map({ pieces[$0] }) {
            let letters = piece.reduce(0) { $0 + ($1.isLetter ? 1 : 0) }
            // Le lettere dei pezzi incerti contano nel totale ma non votano: sigle, numeri e formule somigliano a lingue qualunque (l'indonesiano, il
            // polacco), e non devono dare la voce al libro.
            total += letters
            if let best = recognize(piece), best.confidence >= foreignConfidence { votes[best.code, default: 0] += letters }
        }
        guard let winner = votes.max(by: { ($0.value, $1.key) < ($1.value, $0.key) }), winner.key != defaultCode,
              Double(winner.value) > minimumShare * Double(total) else { return defaultCode }
        return winner.key
    }

    /// La lingua di un capoverso intero in un'altra lingua (decisione 55), o `nil` se resta quella del documento. Solo per i capoversi del
    /// testo: mai per le note, i titoli e gli annunci.
    public static func paragraphCode(for segment: ContentSegment, in documentCode: String) -> String? {
        guard isParagraph(segment.role), segment.text.count >= pieceLength else { return nil }
        let pieces = self.pieces(of: segment.text)
        let needed = pieces.count == 1 ? singlePieceConfidence : foreignConfidence
        var foreign: [String: Int] = [:]
        for piece in pieces {
            guard let best = recognize(piece) else { continue }
            // Basta un pezzo nella lingua del documento: il capoverso non è tutto in un'altra lingua.
            if best.code == documentCode, best.confidence >= homeConfidence { return nil }
            if paragraphLanguages.contains(best.code), best.confidence >= needed { foreign[best.code, default: 0] += 1 }
        }
        guard let winner = foreign.max(by: { ($0.value, $1.key) < ($1.value, $0.key) }), winner.key != documentCode,
              Double(winner.value) >= foreignPieceShare * Double(pieces.count) else { return nil }
        return winner.key
    }

    /// Un capoverso del testo: corpo, commi, voci d'elenco, riquadri. Fuori le note (decisione 55), i titoli, la bibliografia breve, gli
    /// annunci.
    static func isParagraph(_ role: String) -> Bool {
        switch role {
        case SemanticCategory.BODY.rawValue, SemanticCategory.ARTICLE_BODY.rawValue, SemanticCategory.LIST_ITEM.rawValue,
             SemanticCategory.EXAMPLE_BOX.rawValue: return true
        default: return false
        }
    }

    /// Vero se il pezzo è fatto di parole: almeno metà delle sue lettere sta in parole di quattro lettere o più. Le sigle («DKR 7/2, SUP 33») e le
    /// formule non lo sono, e il riconoscitore le dà per indonesiano o polacco anche con grande sicurezza (iPhone, iOS 27).
    public static func isMadeOfWords(_ piece: String) -> Bool {
        var letters = 0, inWords = 0, run = 0
        for ch in piece + " " {
            if ch.isLetter { run += 1; continue }
            letters += run
            if run >= 4 { inWords += run }
            run = 0
        }
        return letters > 0 && 2 * inWords >= letters
    }

    /// La lingua più probabile di un pezzo, con la sua sicurezza; `nil` se il pezzo non è fatto di parole.
    private static func recognize(_ piece: String) -> (code: String, confidence: Double)? {
        guard isMadeOfWords(piece) else { return nil }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(piece)
        guard let best = recognizer.languageHypotheses(withMaximum: 1).first, best.key != .undetermined else { return nil }
        return (best.key.rawValue, best.value)
    }

    /// Il testo in pezzi di almeno `pieceLength` caratteri, a parole intere; una coda più corta della metà va col pezzo prima.
    static func pieces(of text: String) -> [String] {
        var out: [String] = []
        var piece = "", count = 0
        for word in text.split(whereSeparator: { $0.isWhitespace }) {
            if !piece.isEmpty { piece += " "; count += 1 }
            piece += word
            count += word.count
            if count >= pieceLength { out.append(piece); piece = ""; count = 0 }
        }
        if piece.isEmpty { return out }
        if count >= pieceLength / 2 || out.isEmpty { out.append(piece) } else { out[out.count - 1] += " " + piece }
        return out
    }

    /// Il testo da riconoscere: i segmenti di lettura (di un elemento «risorsa visiva» le scritte che porta dentro, mai la parola con cui si
    /// annuncia, che è dell'app; e solo se il testo da solo non basta: un documento di sole tabelle, col suo titolo), presi a passo costante su tutto
    /// il documento fino a circa `maximumSample` caratteri. Si contano i byte (immediato) e non i caratteri: nei codici i
    /// segmenti sono decine di migliaia e la lettura si apre sul thread principale.
    public static func sample(_ segments: [ContentSegment]) -> String {
        var texts = segments.filter { $0.role != VISUAL_RESOURCE_ROLE && !$0.text.isEmpty }.map(\.text)
        if texts.reduce(0, { $0 + $1.count }) < minimumSample { texts += segments.compactMap { $0.visualResource?.content?.plainText } }
        let total = texts.reduce(0) { $0 + $1.utf8.count }
        let step = max(1, Int((Double(total) / Double(maximumSample)).rounded(.up)))
        var out = ""
        var bytes = 0
        var i = 0
        while i < texts.count, bytes < maximumSample {
            out += texts[i] + "\n"
            bytes += texts[i].utf8.count + 1
            i += step
        }
        return out
    }
}
