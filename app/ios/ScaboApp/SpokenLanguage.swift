//
//  SpokenLanguage.swift
//  ScaboApp
//
//  OGNI PAROLA CON LA SUA VOCE (giro «la voce nei documenti inglesi e le note personali», 1 gennaio 2027; LAYER2 § 12.16, decisione 59). Le parole dell'app si
//  sentono sempre con la voce italiana, il testo del libro con quella della sua lingua, anche dentro lo stesso elemento.
//
//  La causa di prima: la lettura dichiarava la lingua del libro sull'elemento intero (`accessibilityLanguage`), e VoiceOver dice in quella lingua anche le parole
//  che aggiunge lui («Intestazione», «Azioni disponibili», la riga e la colonna di una tabella). In un libro inglese diventava inglese tutto. Ora l'elemento è
//  sempre nella lingua dell'app, e quella del libro sta solo sulle sue parole (`accessibilitySpeechLanguage`, nell'etichetta con gli attributi). Con VoiceOver
//  vero (iOS 27): un pezzo per lingua, nessuna parola ripetuta, e le parole di VoiceOver in italiano.
//
//  Un libro italiano non si divide: l'etichetta è la stringa semplice di sempre. In ogni caso la stringa è la stessa, attributi o no, quindi il
//  display braille, il Controllo vocale e le prove d'interfaccia ricevono lo stesso testo.
//

import ScaboCore
import UIKit

enum SpokenLanguage {

    /// Le parole dell'elemento, coi pezzi del libro nella lingua data.
    static func set(_ pieces: [SpokenPiece], bookLanguage: String, on element: NSObject) {
        element.accessibilityLanguage = DocumentLanguage.interfaceCode
        if let label = attributed(pieces, bookLanguage: bookLanguage) {
            element.accessibilityAttributedLabel = label
        } else {
            element.accessibilityLabel = pieces.map(\.text).joined()
        }
    }

    /// Un testo tutto del libro.
    static func set(book text: String, language: String, on element: NSObject) {
        set([SpokenPiece(text, isBook: true)], bookLanguage: language, on: element)
    }

    /// Una frase già composta, di cui si conoscono, in ordine, le parti che vengono dal libro; il resto è dell'app.
    static func set(_ label: String, bookParts: [String], language: String, on element: NSObject) {
        set(pieces(label, bookParts: bookParts), bookLanguage: language, on: element)
    }

    /// `nil` se basta la stringa semplice.
    static func attributed(_ pieces: [SpokenPiece], bookLanguage: String) -> NSAttributedString? {
        guard bookLanguage != DocumentLanguage.interfaceCode, pieces.contains(where: \.isBook) else { return nil }
        let out = NSMutableAttributedString()
        for p in pieces {
            out.append(NSAttributedString(string: p.text, attributes: [.accessibilitySpeechLanguage: p.isBook ? bookLanguage : DocumentLanguage.interfaceCode]))
        }
        return out
    }

    /// Divide una frase composta. Una parte che non si ritrova resta con la voce dell'app. Il titolo di una sezione può stare in testa a una frase, con la
    /// maiuscola: si cerca senza badare alle maiuscole.
    static func pieces(_ label: String, bookParts: [String]) -> [SpokenPiece] {
        var out: [SpokenPiece] = []
        var from = label.startIndex
        for part in bookParts where !part.isEmpty {
            guard let r = label.range(of: part, options: .caseInsensitive, range: from..<label.endIndex) else { continue }
            if r.lowerBound > from { out.append(SpokenPiece(String(label[from..<r.lowerBound]), isBook: false)) }
            out += ReadingSpeech.bookPieces(String(label[r]))
            from = r.upperBound
        }
        if from < label.endIndex { out.append(SpokenPiece(String(label[from...]), isBook: false)) }
        return out
    }
}
