//
//  AppearanceWording.swift
//  ScaboChain
//
//  Le PAROLE e le scelte dell'aspetto (decisioni 48 e 49): i temi, l'atmosfera, le decorazioni, i pulsanti, la luminosità del testo. I nomi
//  e le spiegazioni sono gli stessi su iPhone, iPad e Mac, da un posto solo; ogni app li mostra coi suoi controlli. Le frasi in fondo a
//  ciascuna parte sono dell'iPad; il Mac, che le raccoglie in una sola, ha la sua (`Parole`).
//

import Foundation
import ScaboCore

// MARK: - I temi

/// I temi dell'app, presentati allo stesso modo alla prima apertura e nelle Impostazioni: la Fonte dell'aspetto e il preset fusi in una
/// scelta esclusiva, con una descrizione dell'EFFETTO che si capisce senza vedere i colori. Dal 21 dicembre 2026 anche sul Mac.
public enum AppearanceThemes {

    public struct Theme: Sendable {
        /// `nil` = «Segui il sistema».
        public let preset: ReadingPreset?
        public let title: String
        public let subtitle: String
        /// La frase di VoiceOver: titolo e descrizione insieme.
        public var spoken: String { "\(title). \(subtitle)" }
    }

    // La scelta alla prima apertura: il titolo della schermata, la frase che la spiega, e la promessa che chiude quella in fondo.
    public static let chooserTitle = "Come vuoi leggere?"
    public static let chooserIntro = "Scegli come preferisci leggere. Ogni opzione è descritta: scegli quella che ti somiglia."
    public static let neverColourAlone = "L'app non affida mai un'informazione al solo colore."

    /// I cinque temi, nell'ordine. `device`: il nome dell'apparecchio («iPad», «iPhone», «Mac»).
    public static func all(device: String) -> [Theme] {
        [
            Theme(
                preset: nil, title: "Segui il sistema",
                subtitle: "L'app segue le impostazioni del tuo \(device): chiaro o scuro, aumento del contrasto."),
            Theme(
                preset: .standard, title: "Scuro ad alto contrasto",
                // Sul Mac la domanda si apre con «Segui il sistema» già scelto: dire «predefinito» di un altro tema confonderebbe.
                subtitle: "Sfondo scuro, testo chiaro ben leggibile." + (device == "Mac" ? "" : " L'equilibrio predefinito.")),
            Theme(
                preset: .comfort, title: "Chiaro e caldo, lettura riposante",
                subtitle: "Sfondo color crema non bianco, testo più spaziato: per chi fatica a leggere o si stanca col contrasto forte."),
            Theme(
                preset: .ipovisione, title: "Testo grande, contrasto massimo",
                subtitle: "Testo molto grande e contrasto massimo, elementi ben distinti: per chi ha bisogno di ingrandire."),
            Theme(
                preset: .calma, title: "Calma, poche distrazioni",
                subtitle: "Aspetto sobrio, accenti attenuati, un elemento alla volta: per concentrarsi sulla lettura."),
        ]
    }

    /// Applica il tema alle preferenze: la Fonte dell'aspetto, il preset e i suoi valori di partenza. L'atmosfera non cambia.
    public static func apply(_ theme: Theme, to store: KeyValueStore) {
        if let preset = theme.preset { applyReadingPreset(store, preset) } else { applyFollowSystem(store) }
    }

    /// Il tema è quello scelto adesso?
    public static func isSelected(_ theme: Theme, in store: KeyValueStore) -> Bool {
        if getStoredAppearanceSource(store) == .followSystem { return theme.preset == nil }
        return theme.preset == getStoredReadingPreset(store)
    }
}

// MARK: - Le altre domande

public enum AppearanceWording {

    public enum Axis: String, CaseIterable, Sendable { case atmosphere, decorations, buttons, brightness }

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
            case .atmosphere: return Atmosphere.allCases.firstIndex(of: getStoredAtmosphere(store)) ?? 0
            case .decorations: return DecorationLevel.allCases.firstIndex(of: axes.decorations) ?? 0
            case .buttons: return ButtonFill.allCases.firstIndex(of: axes.buttons) ?? 0
            case .brightness: return TextBrightness.allCases.firstIndex(of: axes.brightness) ?? 0
            }
        }

        public func choose(_ index: Int, in store: KeyValueStore) {
            guard options.indices.contains(index) else { return }
            switch axis {
            case .atmosphere: setStoredAtmosphere(store, Atmosphere.allCases[index])
            case .decorations: setStoredDecorationLevel(store, DecorationLevel.allCases[index])
            case .buttons: setStoredButtonFill(store, ButtonFill.allCases[index])
            case .brightness: setStoredTextBrightness(store, TextBrightness.allCases[index])
            }
        }
    }

    /// Le domande, nell'ordine, come sono adesso: ciò che si dice delle decorazioni piene dipende dall'atmosfera scelta. Le opzioni di
    /// ciascuna seguono l'ordine dei casi in ScaboCore (una prova lo controlla).
    public static func questions(in store: KeyValueStore) -> [Question] { Axis.allCases.map { question($0, in: store) } }

    public static func question(_ axis: Axis, in store: KeyValueStore) -> Question {
        switch axis {
        case .atmosphere: return atmosphere
        case .decorations: return decorations(getStoredAtmosphere(store))
        case .buttons: return buttons
        case .brightness: return brightness
        }
    }

    private static let atmosphere = Question(
        axis: .atmosphere, title: "Atmosfera",
        footer: "L'atmosfera dà i colori all'app, libri compresi, e il disegno alle decorazioni. Ogni tema ha la sua versione: chiaro resta "
            + "chiaro, scuro resta scuro. Quando cambi tema, l'atmosfera resta quella che hai scelto.",
        options: [
            Option(name: "Elettrico", explanation: "Blu e ciano, con scintille e fulmini sottili."),
            Option(name: "Ambra", explanation: "Blu, oro e arancio, con aurore e nastri intrecciati."),
            Option(name: "Acido", explanation: "Verde petrolio, verde acido e lime, con lame lucide, fili sottili e fumi."),
        ])

    private static func decorations(_ atmosphere: Atmosphere) -> Question {
        let full: String
        switch atmosphere {
        case .elettrico: full = "Scintille e fulmini ben visibili, con una luce che cambia molto lentamente."
        case .ambra: full = "Aurore e nastri intrecciati ben visibili, con una luce che cambia molto lentamente."
        case .acido: full = "Lame, fili e fumi ben visibili, con una luce che cambia molto lentamente."
        }
        return Question(
            axis: .decorations, title: "Decorazioni",
            footer: "Le decorazioni stanno nella schermata iniziale, mai sotto le scritte e mai nel testo dei libri; mentre leggi c'è solo "
                + "un filo sotto la barra dei comandi. VoiceOver non le incontra. Restano ferme con Riduci movimento, con Attenua luci "
                + "lampeggianti e col risparmio energetico.",
            options: [
                Option(name: "Piene", explanation: full),
                Option(name: "Discrete", explanation: "Pochi segni sottili e fermi."),
                Option(name: "Nessuna", explanation: "Solo lo sfondo, le scritte e i comandi."),
            ])
    }

    private static let buttons = Question(
        axis: .buttons, title: "Pulsanti",
        footer: "La scelta vale in tutta l'app, anche nella barra della lettura. Con Riduci trasparenza e con Aumenta contrasto i "
            + "pulsanti pieni hanno un colore solo, senza sfumature.",
        options: [
            Option(name: "Pieni", explanation: "Fondo colorato: la forma si trova a colpo d'occhio."),
            Option(name: "Solo contorno", explanation: "Un bordo colorato intorno al comando, senza fondo."),
        ])

    private static let brightness = Question(
        axis: .brightness, title: "Luminosità del testo",
        footer: "Vale nei libri e in tutta l'app. Se nel sistema è attivo Aumenta contrasto, lo stacco è sempre il massimo.",
        options: [
            Option(name: "Attenuata", explanation: "Il testo stacca meno dallo sfondo: per chi viene abbagliato."),
            Option(name: "Equilibrata", explanation: "Ben leggibile, senza eccessi."),
            Option(name: "Massima", explanation: "Il massimo stacco fra testo e sfondo."),
        ])
}
