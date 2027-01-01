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
//  display braille, il Controllo vocale e le prove d'interfaccia ricevono lo stesso testo. Quali parole sono del libro lo dice chi compone la frase, in ScaboCore
//  (`ReadingSpeech.pieces`, `BookSearchWording.rowPieces`, `quickConsultSummaryPieces`).
//

import ScaboCore
import UIKit

enum SpokenLanguage {

    /// Le parole dell'elemento, coi pezzi del libro nella lingua data, e coi segni che una voce non sa dire chiamati per nome (decisione 60).
    static func set(_ raw: [SpokenPiece], bookLanguage: String, on element: NSObject) {
        let pieces = raw.map { $0.naming(bookLanguage) }
        element.accessibilityLanguage = DocumentLanguage.interfaceCode
        if let label = attributed(pieces, bookLanguage: bookLanguage) {
            element.accessibilityAttributedLabel = label
        } else {
            element.accessibilityLabel = pieces.map(\.text).joined()
        }
    }

    /// Come sopra, per il valore dell'elemento.
    static func setValue(_ raw: [SpokenPiece], bookLanguage: String, on element: NSObject) {
        let pieces = raw.map { $0.naming(bookLanguage) }
        if let value = attributed(pieces, bookLanguage: bookLanguage) {
            element.accessibilityAttributedValue = value
        } else {
            element.accessibilityValue = pieces.map(\.text).joined()
        }
    }

    /// Le prime parole di un elemento, o una sua parola: possono cominciare col tipo di una risorsa («Tabella: …») o con un avviso, che sono dell'app.
    static func set(book text: String, language: String, on element: NSObject) {
        set(ReadingSpeech.resourcePieces(text), bookLanguage: language, on: element)
    }

    /// `nil` se basta la stringa semplice.
    static func attributed(_ pieces: [SpokenPiece], bookLanguage: String) -> NSAttributedString? {
        guard bookLanguage != DocumentLanguage.interfaceCode, pieces.contains(where: \.isBook) else { return nil }
        let out = NSMutableAttributedString()
        for p in pieces.joiningPunctuation() {
            out.append(NSAttributedString(string: p.text, attributes: [.accessibilitySpeechLanguage: p.isBook ? bookLanguage : DocumentLanguage.interfaceCode]))
        }
        return out
    }
}
