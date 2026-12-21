//
//  AppearanceWordingTests.swift
//  ScaboChainTests
//
//  Le parole dell'aspetto che VoiceOver diceva già prima dell'atmosfera Ambra (build 74 dell'iPad), scritte per intero: chi le cambia lo fa
//  sapendo di cambiare ciò che si sente. La regola dell'overhaul è che su ciò che esisteva VoiceOver dica le stesse cose (decisione 48).
//

import ScaboChain
import ScaboCore
import XCTest

final class AppearanceWordingTests: XCTestCase {

    func test_iTemi_eLaPrimaApertura_leParoleDellaBuild74() {
        XCTAssertEqual(AppearanceThemes.all(device: "iPad").map(\.spoken), [
            "Segui il sistema. L'app segue le impostazioni del tuo iPad: chiaro o scuro, aumento del contrasto.",
            "Scuro ad alto contrasto. Sfondo scuro, testo chiaro ben leggibile. L'equilibrio predefinito.",
            "Chiaro e caldo, lettura riposante. Sfondo color crema non bianco, testo più spaziato: per chi fatica a leggere o si stanca col "
                + "contrasto forte.",
            "Testo grande, contrasto massimo. Testo molto grande e contrasto massimo, elementi ben distinti: per chi ha bisogno di ingrandire.",
            "Calma, poche distrazioni. Aspetto sobrio, accenti attenuati, un elemento alla volta: per concentrarsi sulla lettura.",
        ])
        XCTAssertEqual(AppearanceThemes.all(device: "iPhone")[0].subtitle,
                       "L'app segue le impostazioni del tuo iPhone: chiaro o scuro, aumento del contrasto.")
        XCTAssertEqual(AppearanceThemes.chooserTitle, "Come vuoi leggere?")
        XCTAssertEqual(AppearanceThemes.chooserIntro, "Scegli come preferisci leggere. Ogni opzione è descritta: scegli quella che ti somiglia.")
        XCTAssertEqual(AppearanceThemes.neverColourAlone, "L'app non affida mai un'informazione al solo colore.")
    }

    /// Sul Mac la domanda si apre con «Segui il sistema» già scelto: lì nessun altro tema si dice «predefinito».
    func test_sulMac_nessunTemaSiDicePredefinito() {
        let mac = AppearanceThemes.all(device: "Mac"), iPad = AppearanceThemes.all(device: "iPad")
        XCTAssertFalse(mac.contains { $0.spoken.contains("predefinito") })
        XCTAssertEqual(mac[1].spoken, "Scuro ad alto contrasto. Sfondo scuro, testo chiaro ben leggibile.")
        XCTAssertEqual(mac.map(\.title), iPad.map(\.title))
        XCTAssertEqual(mac.map(\.preset), iPad.map(\.preset))
        XCTAssertEqual(mac.suffix(3).map(\.subtitle), iPad.suffix(3).map(\.subtitle))
    }

    func test_leTreDomande_leParoleDellaBuild74_conLElettrico() {
        let prefs = InMemoryKeyValueStore()
        func check(_ axis: AppearanceWording.Axis, _ title: String, _ footer: String, _ options: [String], line: UInt = #line) {
            let q = AppearanceWording.question(axis, in: prefs)
            XCTAssertEqual(q.title, title, line: line)
            XCTAssertEqual(q.footer, footer, line: line)
            XCTAssertEqual(q.options.map(\.spoken), options, line: line)
        }
        check(.decorations, "Decorazioni",
              "Le decorazioni stanno nella schermata iniziale, mai sotto le scritte e mai nel testo dei libri; mentre leggi c'è solo un filo sotto "
                + "la barra dei comandi. VoiceOver non le incontra. Restano ferme con Riduci movimento, con Attenua luci lampeggianti e col "
                + "risparmio energetico.",
              ["Piene. Scintille e fulmini ben visibili, con una luce che cambia molto lentamente.",
               "Discrete. Pochi segni sottili e fermi.",
               "Nessuna. Solo lo sfondo, le scritte e i comandi."])
        check(.buttons, "Pulsanti",
              "La scelta vale in tutta l'app, anche nella barra della lettura. Con Riduci trasparenza e con Aumenta contrasto i pulsanti pieni "
                + "hanno un colore solo, senza sfumature.",
              ["Pieni. Fondo colorato: la forma si trova a colpo d'occhio.",
               "Solo contorno. Un bordo colorato intorno al comando, senza fondo."])
        check(.brightness, "Luminosità del testo",
              "Vale nei libri e in tutta l'app. Se nel sistema è attivo Aumenta contrasto, lo stacco è sempre il massimo.",
              ["Attenuata. Il testo stacca meno dallo sfondo: per chi viene abbagliato.",
               "Equilibrata. Ben leggibile, senza eccessi.",
               "Massima. Il massimo stacco fra testo e sfondo."])
    }

    /// Con l'Ambra cambia una frase sola: quella che descrive le decorazioni piene.
    func test_conLAmbra_cambiaSoloLaDescrizioneDellePiene() {
        let electric = InMemoryKeyValueStore(), amber = InMemoryKeyValueStore()
        setStoredAtmosphere(amber, .ambra)
        func words(_ store: KeyValueStore) -> [String] {
            AppearanceWording.questions(in: store).flatMap { [$0.title, $0.footer] + $0.options.map(\.spoken) }
        }
        let before = words(electric), after = words(amber)
        XCTAssertEqual(before.count, after.count)
        let changed = zip(before, after).filter { $0 != $1 }.map(\.1)
        XCTAssertEqual(changed, ["Piene. Aurore e nastri intrecciati ben visibili, con una luce che cambia molto lentamente."])
    }

    /// Con l'Acido, lo stesso: cambia solo la descrizione delle decorazioni piene. E la voce «Atmosfera» ha tre scelte, nell'ordine dei casi
    /// di ScaboCore, ciascuna col suo nome e la sua spiegazione.
    func test_conLAcido_cambiaSoloLaDescrizioneDellePiene_eLAtmosferaHaTreScelte() {
        let electric = InMemoryKeyValueStore(), acid = InMemoryKeyValueStore()
        setStoredAtmosphere(acid, .acido)
        func words(_ store: KeyValueStore) -> [String] {
            AppearanceWording.questions(in: store).flatMap { [$0.title, $0.footer] + $0.options.map(\.spoken) }
        }
        let before = words(electric), after = words(acid)
        XCTAssertEqual(before.count, after.count)
        XCTAssertEqual(zip(before, after).filter { $0 != $1 }.map(\.1),
                       ["Piene. Lame, fili e fumi ben visibili, con una luce che cambia molto lentamente."])
        let atmosphere = AppearanceWording.question(.atmosphere, in: acid)
        XCTAssertEqual(atmosphere.options.map(\.name), ["Elettrico", "Ambra", "Acido"])
        XCTAssertEqual(atmosphere.options.count, Atmosphere.allCases.count)
        XCTAssertEqual(atmosphere.options.last?.spoken, "Acido. Verde petrolio, verde acido e lime, con lame lucide, fili sottili e fumi.")
    }
}
