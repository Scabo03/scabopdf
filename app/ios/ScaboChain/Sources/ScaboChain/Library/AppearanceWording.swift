//
//  AppearanceWording.swift
//  ScaboChain
//
//  Le PAROLE e le scelte della parte nuova dell'aspetto (decisione 48): decorazioni, pulsanti, luminosità del testo. I nomi e le
//  spiegazioni sono gli stessi su iPhone, iPad e Mac, da un posto solo; ogni app li mostra coi suoi controlli. Le frasi in fondo a
//  ciascuna parte sono dell'iPad; il Mac, che ha meno schermate nuove, ha la sua (`Parole`). L'atmosfera non è fra le domande finché è
//  unica: una voce compare quando ha una scelta vera.
//

import Foundation
import ScaboCore

public enum AppearanceWording {

    public enum Axis: String, CaseIterable, Sendable { case decorations, buttons, brightness }

    public struct Option: Sendable {
        public let name: String
        public let explanation: String
        /// Il nome e la spiegazione insieme: chi ascolta capisce che cosa fa la scelta senza vedere la riga sotto.
        public var spoken: String { "\(name). \(explanation)" }
    }

    public struct Question: Sendable {
        public let axis: Axis
        public let title: String
        public let footer: String
        public let options: [Option]

        /// La scelta di adesso: quella della persona, o quella con cui parte il tema.
        public func selectedIndex(in store: KeyValueStore) -> Int {
            let axes = getStoredAppearanceAxes(store)
            switch axis {
            case .decorations: return DecorationLevel.allCases.firstIndex(of: axes.decorations) ?? 0
            case .buttons: return ButtonFill.allCases.firstIndex(of: axes.buttons) ?? 0
            case .brightness: return TextBrightness.allCases.firstIndex(of: axes.brightness) ?? 0
            }
        }

        public func choose(_ index: Int, in store: KeyValueStore) {
            guard options.indices.contains(index) else { return }
            switch axis {
            case .decorations: setStoredDecorationLevel(store, DecorationLevel.allCases[index])
            case .buttons: setStoredButtonFill(store, ButtonFill.allCases[index])
            case .brightness: setStoredTextBrightness(store, TextBrightness.allCases[index])
            }
        }
    }

    /// Le tre domande, nell'ordine. Le opzioni di ciascuna seguono l'ordine dei casi in ScaboCore (una prova lo controlla).
    public static let questions: [Question] = [
        Question(
            axis: .decorations, title: "Decorazioni",
            footer: "Le decorazioni stanno nella schermata iniziale, mai sotto le scritte e mai nel testo dei libri; mentre leggi c'è solo "
                + "un filo sotto la barra dei comandi. VoiceOver non le incontra. Restano ferme con Riduci movimento, con Attenua luci "
                + "lampeggianti e col risparmio energetico.",
            options: [
                Option(name: "Piene", explanation: "Scintille e fulmini ben visibili, con una luce che cambia molto lentamente."),
                Option(name: "Discrete", explanation: "Pochi segni sottili e fermi."),
                Option(name: "Nessuna", explanation: "Solo lo sfondo, le scritte e i comandi."),
            ]),
        Question(
            axis: .buttons, title: "Pulsanti",
            footer: "La scelta vale in tutta l'app, anche nella barra della lettura. Con Riduci trasparenza e con Aumenta contrasto i "
                + "pulsanti pieni hanno un colore solo, senza sfumature.",
            options: [
                Option(name: "Pieni", explanation: "Fondo colorato: la forma si trova a colpo d'occhio."),
                Option(name: "Solo contorno", explanation: "Un bordo colorato intorno al comando, senza fondo."),
            ]),
        Question(
            axis: .brightness, title: "Luminosità del testo",
            footer: "Vale nei libri e in tutta l'app. Se nel sistema è attivo Aumenta contrasto, lo stacco è sempre il massimo.",
            options: [
                Option(name: "Attenuata", explanation: "Il testo stacca meno dallo sfondo: per chi viene abbagliato."),
                Option(name: "Equilibrata", explanation: "Ben leggibile, senza eccessi."),
                Option(name: "Massima", explanation: "Il massimo stacco fra testo e sfondo."),
            ]),
    ]

    public static func question(_ axis: Axis) -> Question { questions.first { $0.axis == axis }! }
}
