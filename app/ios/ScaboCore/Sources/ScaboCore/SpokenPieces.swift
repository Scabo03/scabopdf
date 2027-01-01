//
//  SpokenPieces.swift
//  ScaboCore
//
//  DI CHI SONO LE PAROLE (giro «la voce nei documenti inglesi e le note personali», 1 gennaio 2027; LAYER2 § 12.16, decisione 59). In ogni elemento della
//  lettura stanno insieme parole dell'app («Intestazione di livello 2.», «Nota lunga.», «inizio testo barrato») e parole del libro. Le prime si sentono sempre
//  con la voce italiana, le seconde con la voce della loro lingua: qui la frase è divisa in pezzi, ciascuno col suo proprietario. Uniti, i pezzi sono la stessa
//  identica etichetta (`ReadingSpeech.intendedAccessibilityLabel`): cambia solo la voce, mai le parole.
//

import Foundation

/// Un pezzo di ciò che VoiceOver dice di un elemento.
public struct SpokenPiece: Equatable, Sendable {
    public var text: String
    /// Vero se sono parole del libro; falso se le aggiunge l'app.
    public var isBook: Bool

    public init(_ text: String, isBook: Bool) {
        self.text = text
        self.isBook = isBook
    }
}

extension Array where Element == SpokenPiece {
    /// Un pezzo senza lettere né cifre (il punto dopo un avviso) va con quello prima: da solo VoiceOver ne direbbe il nome.
    public func joiningPunctuation() -> [SpokenPiece] {
        reduce(into: []) { out, piece in
            if !out.isEmpty, !piece.text.contains(where: { $0.isLetter || $0.isNumber }) { out[out.count - 1].text += piece.text } else { out.append(piece) }
        }
    }
}

extension ReadingSpeech {

    /// L'etichetta di un elemento, divisa fra le parole dell'app e quelle del libro, nell'ordine. Gli spazi fra un pezzo e l'altro stanno in fondo al primo.
    public static func pieces(for segment: ContentSegment, restoreNoteIntro: Bool = false) -> [SpokenPiece] {
        func clean(_ s: String) -> String { s.trimmingCharacters(in: .whitespacesAndNewlines) }
        var out: [SpokenPiece] = []
        // La qualifica di intestazione NEL PARLATO: le celle non portano il tratto di intestazione (vedi
        // `ReadingElementRole`), quindi l'orecchio in lettura lineare riceve «è un titolo, di livello N» da qui.
        let qualifier = headingQualifier(for: segment.role)
        if !qualifier.isEmpty { out.append(SpokenPiece(qualifier + " ", isBook: false)) }
        let intro = noteSignal(for: segment) == nil || restoreNoteIntro ? clean(segment.acousticIntro) : ""
        let book = [segment.memoryRefresh, segment.text].map(clean).filter { !$0.isEmpty }.joined(separator: " ")
        if !intro.isEmpty { out.append(SpokenPiece(book.isEmpty ? intro : intro + " ", isBook: false)) }
        return out + (segment.role == VISUAL_RESOURCE_ROLE ? resourcePieces(book) : bookPieces(book))
    }

    /// Un testo del libro, con gli avvisi del testo barrato e aggiunto (decisioni 57 e 58), che sono parole dell'app.
    public static func bookPieces(_ text: String) -> [SpokenPiece] {
        guard !text.isEmpty else { return [] }
        var out: [SpokenPiece] = []
        var from = text.startIndex
        for notice in revisionNoticeRanges(text).sorted(by: { $0.lowerBound < $1.lowerBound }) where notice.lowerBound >= from {
            if notice.lowerBound > from { out.append(SpokenPiece(String(text[from..<notice.lowerBound]), isBook: true)) }
            // La virgola e lo spazio dopo l'avviso sono la sua pausa.
            let end = text[notice.upperBound...].hasPrefix(", ") ? text.index(notice.upperBound, offsetBy: 2) : notice.upperBound
            out.append(SpokenPiece(String(text[notice.lowerBound..<end]), isBook: false))
            from = end
        }
        if from < text.endIndex { out.append(SpokenPiece(String(text[from...]), isBook: true)) }
        return out
    }

    /// Il testo di una risorsa visiva (`visualResourceText`): il suo tipo lo dice l'app, la didascalia è del libro.
    public static func resourcePieces(_ text: String) -> [SpokenPiece] {
        let words = [VisualResourceKind.table.word, VISUAL_CHART_WORD, VisualResourceKind.figure.word, VISUAL_GENERIC_WORD]
        for word in words {
            if text == word { return [SpokenPiece(text, isBook: false)] }
            if text.hasPrefix(word + ": ") { return [SpokenPiece(word + ": ", isBook: false)] + bookPieces(String(text.dropFirst(word.count + 2))) }
        }
        return bookPieces(text)
    }
}
