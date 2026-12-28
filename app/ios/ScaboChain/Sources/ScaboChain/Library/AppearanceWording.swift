//
//  AppearanceWording.swift
//  ScaboChain
//
//  Le PAROLE e le scelte dell'aspetto (decisioni 48 e 49): i temi, l'atmosfera, le decorazioni, i pulsanti, la luminosità del testo. I nomi
//  e le spiegazioni vengono da qui su iPhone, iPad e Mac; ogni app li mostra coi suoi controlli.
//
//  Le spiegazioni sono state riscritte nel giro «verifiche e rifiniture» (22 dicembre 2026), su richiesta del maintainer: dicono che cosa fa
//  oggi ogni scelta e per chi è pensata, in frasi intere e senza gergo, brevi da ascoltare. Dove l'iPad e il Mac fanno la stessa cosa la
//  frase è una sola; dove fanno cose diverse (`device`), ciascuno dice la sua. Chi cambia ciò che fa una scelta cambia anche la frase.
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

    /// Il nome della voce nelle Impostazioni. Su iPhone e iPad era «Aspetto della lettura», e non diceva il vero: il tema vale in tutta l'app
    /// (cambiato il 22 dicembre 2026; sul Mac era già così).
    public static let name = "Tema"

    // La scelta alla prima apertura: il titolo della schermata, la frase che la spiega, e la promessa che chiude quella in fondo.
    public static let chooserTitle = "Come vuoi leggere?"
    public static let chooserIntro = "Scegli come preferisci leggere. Ogni opzione è descritta: scegli quella che ti somiglia."
    public static let neverColourAlone = "L'app non affida mai un'informazione al solo colore."

    /// Che cosa succede quando si sceglie un tema, nelle Impostazioni. La spaziatura e la guida di lettura, che hanno solo l'iPhone e l'iPad,
    /// lo dicono da sé (`ReadingSettingsWording`).
    public static let footer = "Il tema vale in tutta l'app, libri compresi. Quando ne scegli uno, le decorazioni, i pulsanti e la luminosità "
        + "del testo tornano come li vuole quel tema; poi puoi cambiarli uno per uno. L'atmosfera resta quella che hai scelto."

    /// I cinque temi, nell'ordine. `device`: il nome dell'apparecchio («iPad», «iPhone», «Mac»).
    public static func all(device: String) -> [Theme] {
        [
            Theme(
                preset: nil, title: "Segui il sistema",
                subtitle: "L'app è chiara o scura come il tuo \(device) e cambia insieme a lui: per chi ha già scelto l'aspetto nelle "
                    + "impostazioni del sistema."),
            Theme(
                preset: .standard, title: "Scuro ad alto contrasto",
                subtitle: "Sfondo scuro e testo chiaro, anche quando il sistema è chiaro: per chi legge meglio su fondo scuro."),
            Theme(
                preset: .comfort, title: "Chiaro e caldo, lettura riposante",
                subtitle: "Sfondo color crema e più spazio fra le righe: per chi fatica a leggere o si stanca col contrasto forte."),
            Theme(
                preset: .ipovisione, title: "Testo grande, contrasto massimo",
                // Sul Mac il tema ingrandisce le scritte finché è scelto; su iPhone e iPad ingrandisce il testo dei libri una volta, alla
                // scelta (decisione 50), e chi lo aveva già non cambia: per questo la frase dice «quando lo scegli».
                subtitle: device == "Mac"
                    ? "Sfondo nero e testo bianco, più grande nei libri, nell'elenco dei libri e nei pulsanti, con una riga sottile fra un "
                        + "elemento e l'altro: per chi vede poco."
                    : "Sfondo nero, testo bianco e più spazio fra le righe; quando lo scegli, nei libri il testo cresce: per chi vede poco. "
                        + "Lo regoli con «Testo più grande» e «Testo più piccolo»."),
            Theme(
                preset: .calma, title: "Calma, poche distrazioni",
                // «L'elemento in lettura»: il cursore di VoiceOver o, per chi legge con gli occhi, il punto a cui si è arrivati con un salto.
                subtitle: "Sfondo scuro, colori smorzati e nessuna decorazione. Nei libri l'elemento in lettura risalta finché resta sullo "
                    + "schermo, e gli altri sono attenuati: per chi vuole concentrarsi."),
        ]
    }

    /// La dimensione del testo di sistema su iPhone e iPad: il suo gradino nella scala, e l'ultimo gradino.
    public struct SystemTextSize: Sendable {
        public let step: Int, lastStep: Int
        public init(step: Int, lastStep: Int) { (self.step, self.lastStep) = (step, lastStep) }
    }

    /// Applica il tema alle preferenze: la Fonte dell'aspetto, il preset e i suoi valori di partenza. L'atmosfera non cambia.
    /// `textSize`: su iPhone e iPad «Testo grande» muove anche la dimensione del testo dei libri, e gli altri temi la rimettono com'era
    /// (decisione 50). Il Mac non ha quella leva, e non la passa.
    public static func apply(_ theme: Theme, to store: KeyValueStore, textSize: SystemTextSize? = nil) {
        if let preset = theme.preset { applyReadingPreset(store, preset) } else { applyFollowSystem(store) }
        guard let textSize else { return }
        if theme.preset == .ipovisione {
            applyLargeTextStart(store, systemStep: textSize.step, lastStep: textSize.lastStep)
        } else {
            leaveLargeTextStart(store)
        }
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
    /// ciascuna seguono l'ordine dei casi in ScaboCore (una prova lo controlla). La nota di ogni domanda (`footer`) è di iPhone e iPad; il
    /// Mac ne ha una sola per tutte (`macFooter`).
    public static func questions(in store: KeyValueStore) -> [Question] {
        Axis.allCases.map { question($0, in: store) }
    }

    public static func question(_ axis: Axis, in store: KeyValueStore) -> Question {
        switch axis {
        case .atmosphere: return atmosphere
        case .decorations: return decorations(getStoredAtmosphere(store))
        case .buttons: return buttons
        case .brightness: return brightness
        }
    }

    /// La nota del Mac sotto le quattro domande. È una sola, e corta, perché la finestra delle Impostazioni deve stare per intero sullo
    /// schermo di un portatile: se scorresse, il giro di VoiceOver cambierebbe. Dove il Mac fa come l'iPad, dice la stessa cosa.
    public static let macFooter = "Le decorazioni stanno solo nella finestra principale, e VoiceOver non le incontra. Se nel sistema è acceso "
        + "Aumenta contrasto, lo stacco del testo è sempre il massimo e i pulsanti pieni sono in tinta unita, come con Riduci trasparenza."

    private static let atmosphere = Question(
        axis: .atmosphere, title: "Atmosfera",
        footer: "L'atmosfera dà i colori a tutta l'app, libri compresi, e il disegno alle decorazioni. È una questione di gusto: le scritte si "
            + "leggono bene con tutte. Il chiaro e lo scuro li decide il tema.",
        options: [
            Option(name: "Elettrico", explanation: "I colori sono il blu e il ciano; le decorazioni sono scintille e fulmini sottili."),
            Option(name: "Ambra", explanation: "I colori sono il blu, l'oro e l'arancio; le decorazioni sono aurore e nastri intrecciati."),
            Option(name: "Acido", explanation: "I colori sono il verde petrolio, il verde acido e il lime; le decorazioni sono lame lucide, "
                + "fili sottili e fumi."),
        ])

    private static func decorations(_ atmosphere: Atmosphere) -> Question {
        let shapes: String
        switch atmosphere {
        case .elettrico: shapes = "Scintille e fulmini"
        case .ambra: shapes = "Aurore e nastri intrecciati"
        case .acido: shapes = "Lame, fili e fumi"
        }
        return Question(
            axis: .decorations, title: "Decorazioni",
            footer: "Le decorazioni stanno soprattutto nella schermata iniziale, mai sotto le scritte né nel testo dei libri, e VoiceOver non le "
                + "incontra. Nelle altre schermate sono poche e ferme; mentre leggi c'è solo un filo sotto la barra dei comandi. Con Riduci "
                + "movimento, con Attenua luci lampeggianti e col risparmio energetico restano ferme anche quelle piene.",
            options: [
                Option(name: "Piene", explanation: "\(shapes) si vedono bene e la loro luce cambia molto lentamente: per chi ama un aspetto ricco."),
                Option(name: "Discrete", explanation: "Pochi segni sottili e fermi: per chi preferisce un aspetto tranquillo."),
                Option(name: "Nessuna", explanation: "Solo lo sfondo, le scritte e i comandi: per chi si distrae facilmente."),
            ])
    }

    private static let buttons = Question(
        axis: .buttons, title: "Pulsanti",
        footer: "La scelta vale in tutta l'app, anche nella barra della lettura. Con Riduci trasparenza e con Aumenta contrasto i pulsanti pieni "
            + "hanno un colore solo, senza sfumature.",
        options: [
            Option(name: "Pieni", explanation: "I pulsanti hanno un fondo colorato: per chi vuole trovare i comandi a colpo d'occhio."),
            Option(name: "Solo contorno", explanation: "I pulsanti hanno solo un bordo colorato, senza fondo: per chi preferisce meno colore sullo "
                + "schermo."),
        ])

    private static let brightness = Question(
        axis: .brightness, title: "Luminosità del testo",
        footer: "È quanto le scritte staccano dallo sfondo, nei libri e in tutta l'app. Se nel sistema è acceso Aumenta contrasto, lo stacco è "
            + "sempre il massimo.",
        options: [
            Option(name: "Attenuata", explanation: "Il testo stacca meno dallo sfondo: per chi viene abbagliato."),
            Option(name: "Equilibrata", explanation: "Il testo si legge bene senza abbagliare: per chi non ha esigenze particolari."),
            Option(name: "Massima", explanation: "Il testo stacca il più possibile dallo sfondo: per chi vede poco."),
        ])
}
