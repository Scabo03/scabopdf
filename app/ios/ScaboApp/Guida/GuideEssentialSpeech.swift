//
//  GuideEssentialSpeech.swift
//  ScaboApp — la PARTE ESSENZIALE di ciò che VoiceOver dice di un elemento (decisione 47; giro «la guida ha la precedenza su
//  VoiceOver», 15 dicembre 2026). Quando un passo è fatto e la guida deve parlare, VoiceOver sta dicendo l'elemento appena
//  raggiunto: la guida gliene lascia dire la parte che serve a sapere dove si è, poi prende la parola (`GuideVoiceOverGateIOS`).
//
//  Che cosa è essenziale lo dice il testo dell'elemento, che è dell'app:
//  - un elemento BREVE (un pulsante, una scheda, un titolo corto): il NOME intero, col valore se ne ha uno. Restano fuori il
//    ruolo («pulsante», «intestazione»), le azioni e i suggerimenti, che VoiceOver dice dopo. Solo «è selezionato», della scheda di
//    adesso, viene prima del nome, e si conta. Nel lettore il ruolo dei titoli («Intestazione di livello 2.») sta già nell'etichetta;
//  - un BLOCCO di testo (un paragrafo, una nota): l'inizio, fino alla fine della prima frase se è corta, altrimenti fino a una
//    parola intera. Basta per riconoscere il punto; il resto si può riascoltare quando si vuole.
//
//  Quanto dura lo dà il numero di caratteri alla velocità di VoiceOver (`GuideVoiceOverGateIOS`, che la misura quando può). Misure
//  con VoiceOver vero a velocità di serie (simulatore iPad, iOS 27, sonda `GuideSilencerProbe`, 15 dicembre 2026), dall'arrivo
//  del cursore: un nome dura 0,38 s più i suoi caratteri a 17,7 al secondo (20 caratteri: 1,52 s); poi una pausa di mezzo secondo, e
//  il ruolo («Pulsante») finisce 0,93 s dopo il nome; il suggerimento viene dopo un'altra pausa, quasi un secondo.
//

import UIKit

struct GuideEssentialSpeech: Equatable {

    /// I caratteri che VoiceOver dice per primi e che la guida gli lascia dire.
    let characters: Int
    /// L'elemento è breve: si dice il nome intero.
    let isName: Bool
    /// Tutto il testo dell'elemento (etichetta e valore, con «è selezionato» davanti se c'è), senza ruolo, azioni e suggerimenti.
    let allCharacters: Int
    /// I caratteri dell'etichetta (per misurare la velocità di VoiceOver quando l'elemento viene letto per intero).
    let labelCharacters: Int

    /// Fino a questa lunghezza (etichetta e valore) un elemento è un nome.
    static let nameLimit = 60
    /// L'inizio di un blocco: la prima frase, se finisce in questa fascia di caratteri; altrimenti l'ultima parola intera prima del
    /// limite (cinque o sei parole; a velocità di serie VoiceOver ne dice una o due di più, perché la velocità è prudente).
    static let openingRange = 15...30
    /// La pausa di VoiceOver fra una parte e l'altra (mezzo secondo), in caratteri alla sua velocità: così segue la velocità.
    static let pauseCharacters = 8
    /// «è selezionato», detto prima del nome (la scheda di adesso), con la sua pausa.
    static let selectedPrefixCharacters = 13 + pauseCharacters

    init(characters: Int, isName: Bool, allCharacters: Int, labelCharacters: Int) {
        self.characters = characters
        self.isName = isName
        self.allCharacters = allCharacters
        self.labelCharacters = labelCharacters
    }

    /// Dall'elemento che ha il cursore di VoiceOver.
    init(element: NSObject) {
        self.init(label: element.accessibilityLabel, value: element.accessibilityValue, traits: element.accessibilityTraits)
    }

    init(label: String?, value: String?, traits: UIAccessibilityTraits) {
        let label = (label ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let value = (value ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let spoken = [label, value].filter { !$0.isEmpty }.joined(separator: ", ")
        let prefix = traits.contains(.selected) ? Self.selectedPrefixCharacters : 0
        let isName = spoken.count <= Self.nameLimit
        self.init(characters: prefix + (isName ? spoken.count : Self.openingLength(of: spoken)), isName: isName,
                  allCharacters: prefix + spoken.count, labelCharacters: label.count)
    }

    /// Quanti caratteri dell'inizio di un blocco si lasciano dire.
    static func openingLength(of text: String) -> Int {
        let head = text.prefix(openingRange.upperBound)
        // La fine della prima frase, se cade nella fascia.
        for (i, c) in head.enumerated() where i + 1 >= openingRange.lowerBound && ".:;!?".contains(c) {
            return i + 1
        }
        // Altrimenti l'ultima parola intera.
        if let space = head.lastIndex(where: { $0.isWhitespace }) {
            return head.distance(from: head.startIndex, to: space)
        }
        return head.count
    }
}
