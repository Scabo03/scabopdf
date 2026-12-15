//
//  GuideEssentialSpeech.swift
//  ScaboApp — la PARTE ESSENZIALE di ciò che VoiceOver dice di un elemento (decisione 47; giro «la guida ha la precedenza su
//  VoiceOver», 15 dicembre 2026). Quando un passo è fatto e la guida deve parlare, VoiceOver sta dicendo l'elemento appena
//  raggiunto: la guida gliene lascia dire la parte che serve a sapere dove si è, poi prende la parola (`GuideVoiceOverGateIOS`).
//
//  Che cosa è essenziale lo dice il testo dell'elemento, che è dell'app:
//  - un elemento BREVE (un pulsante, una scheda, un titolo corto): il NOME intero, col valore se ne ha uno. Restano fuori il
//    ruolo («pulsante», «intestazione»), le azioni e i suggerimenti, che VoiceOver dice dopo. Solo «Barra pannelli», sull'iPhone, e «è
//    selezionato», della scheda di adesso, vengono prima del nome;
//  - un BLOCCO di testo (un paragrafo, una nota, un titolo lungo): l'inizio, fino alla fine della prima frase se è corta, altrimenti
//    fino a una parola intera. Basta per riconoscere il punto; il resto si può riascoltare quando si vuole. Nel lettore il ruolo dei
//    titoli sta nell'etichetta («Intestazione di livello 2.») e da solo non dice dove si è: l'inizio si conta dopo.
//
//  Quanto dura lo misura `GuideSpeechMeter`, con la voce e la velocità della persona.
//

import ScaboCore
import UIKit

struct GuideEssentialSpeech: Equatable {

    /// Tutto il testo dell'elemento come lo dice VoiceOver («è selezionato» se lo è, l'etichetta, il valore), senza il ruolo, le azioni
    /// e i suggerimenti, che vengono dopo.
    let text: String
    /// La parte che la guida gli lascia dire: il nome intero, o l'inizio del blocco.
    let essential: String
    /// L'elemento è breve: la parte essenziale è il nome intero.
    let isName: Bool

    /// Fino a questa lunghezza (etichetta e valore) un elemento è un nome.
    static let nameLimit = 60
    /// L'inizio di un blocco: la prima frase, se finisce in questa fascia di caratteri; altrimenti l'ultima parola intera prima del
    /// limite (cinque o sei parole).
    static let openingRange = 15...30
    /// «è selezionato», detto prima del nome (la scheda di adesso).
    static let selectedPrefix = "è selezionato, "

    /// «Barra pannelli», detto prima ancora quando il cursore entra nella barra delle schede dell'iPhone (misurato): si conta sempre.
    static let tabBarPrefix = "Barra pannelli, "

    /// Dall'elemento che ha il cursore di VoiceOver.
    init(element: NSObject) {
        var bar = element as? UIView
        while let view = bar, !(view is UITabBar) { bar = view.superview }
        self.init(label: element.accessibilityLabel, value: element.accessibilityValue, traits: element.accessibilityTraits, isTab: bar != nil)
    }

    init(label: String?, value: String?, traits: UIAccessibilityTraits, isTab: Bool = false) {
        let name = [label, value].compactMap { $0?.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
            .joined(separator: ", ")
        let prefix = (isTab ? Self.tabBarPrefix : "") + (traits.contains(.selected) ? Self.selectedPrefix : "")
        text = prefix + name
        isName = name.count <= Self.nameLimit
        essential = prefix + (isName ? name : Self.opening(of: name))
    }

    /// L'inizio di un blocco.
    static func opening(of text: String) -> String {
        let qualifier = headingQualifiers.first { text.hasPrefix($0) } ?? ""
        let rest = text.dropFirst(qualifier.count)
        let head = rest.prefix(openingRange.upperBound)
        // La fine della prima frase, se cade nella fascia.
        if let end = head.enumerated().first(where: { $0.offset + 1 >= openingRange.lowerBound && ".:;!?".contains($0.element) }) {
            return qualifier + head.prefix(end.offset + 1)
        }
        // Altrimenti l'ultima parola intera.
        guard head.count < rest.count, let space = head.lastIndex(where: \.isWhitespace) else { return qualifier + head }
        return qualifier + head[..<space]
    }

    /// Il ruolo dei titoli del lettore, detto nell'etichetta davanti al testo.
    private static let headingQualifiers = ["HEADING_1", "HEADING_2", "HEADING_3", "HEADING_4", "ARTICLE_HEADER"]
        .map { ReadingSpeech.headingQualifier(for: $0) + " " }
}
