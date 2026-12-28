//
//  AppearanceWordingTests.swift
//  ScaboChainTests
//
//  Le parole delle Impostazioni, scritte per intero: chi le cambia lo fa sapendo di cambiare ciò che si sente. Fino al 22 dicembre 2026 erano
//  quelle della build 74 dell'iPad; il giro «verifiche e rifiniture» le ha riscritte su richiesta del maintainer, perché dicano che cosa fa
//  oggi ogni scelta e per chi è pensata. I nomi delle voci sono quelli di prima.
//
//  In fondo, le prove che una spiegazione dica il vero: se domani una scelta fa un'altra cosa, qui diventa rossa la frase che non torna più.
//

import ScaboChain
import ScaboCore
import XCTest

final class AppearanceWordingTests: XCTestCase {

    // MARK: Le parole

    func test_iTemi_eLaPrimaApertura() {
        XCTAssertEqual(AppearanceThemes.all(device: "iPad").map(\.spoken), [
            "Segui il sistema. L'app è chiara o scura come il tuo iPad e cambia insieme a lui: per chi ha già scelto l'aspetto nelle impostazioni "
                + "del sistema.",
            "Scuro ad alto contrasto. Sfondo scuro e testo chiaro, anche quando il sistema è chiaro: per chi legge meglio su fondo scuro.",
            "Chiaro e caldo, lettura riposante. Sfondo color crema e più spazio fra le righe: per chi fatica a leggere o si stanca col contrasto "
                + "forte.",
            "Testo grande, contrasto massimo. Sfondo nero, testo bianco e più spazio fra le righe; quando lo scegli, nei libri il testo cresce: "
                + "per chi vede poco. Lo regoli con «Testo più grande» e «Testo più piccolo».",
            "Calma, poche distrazioni. Sfondo scuro, colori smorzati e nessuna decorazione. Nei libri l'elemento in lettura risalta finché resta "
                + "sullo schermo, e gli altri sono attenuati: per chi vuole concentrarsi.",
        ])
        XCTAssertEqual(AppearanceThemes.name, "Tema")
        XCTAssertEqual(AppearanceThemes.footer,
                       "Il tema vale in tutta l'app, libri compresi. Quando ne scegli uno, le decorazioni, i pulsanti e la luminosità del testo "
                        + "tornano come li vuole quel tema; poi puoi cambiarli uno per uno. L'atmosfera resta quella che hai scelto.")
        XCTAssertEqual(AppearanceThemes.chooserTitle, "Come vuoi leggere?")
        XCTAssertEqual(AppearanceThemes.chooserIntro, "Scegli come preferisci leggere. Ogni opzione è descritta: scegli quella che ti somiglia.")
        XCTAssertEqual(AppearanceThemes.neverColourAlone, "L'app non affida mai un'informazione al solo colore.")
    }

    /// Dove l'iPhone, l'iPad e il Mac fanno la stessa cosa, la frase è una sola. Cambia il nome dell'apparecchio, e «Testo grande», che sul Mac
    /// ingrandisce tutte le scritte finché è scelto, e su iPhone e iPad il testo dei libri, una volta, alla scelta.
    func test_iTemi_unaFraseSola_doveFannoLaStessaCosa() {
        let mac = AppearanceThemes.all(device: "Mac"), iPad = AppearanceThemes.all(device: "iPad"), iPhone = AppearanceThemes.all(device: "iPhone")
        for other in [mac, iPhone] {
            XCTAssertEqual(other.map(\.title), iPad.map(\.title))
            XCTAssertEqual(other.map(\.preset), iPad.map(\.preset))
        }
        XCTAssertEqual(mac[0].subtitle, iPad[0].subtitle.replacingOccurrences(of: "iPad", with: "Mac"))
        XCTAssertEqual(iPhone.map(\.subtitle), iPad.map { $0.subtitle.replacingOccurrences(of: "iPad", with: "iPhone") })
        for k in mac.indices where k != 0 && mac[k].preset != .ipovisione { XCTAssertEqual(mac[k].subtitle, iPad[k].subtitle) }
        XCTAssertEqual(mac[3].spoken,
                       "Testo grande, contrasto massimo. Sfondo nero e testo bianco, più grande nei libri, nell'elenco dei libri e nei pulsanti, con "
                        + "una riga sottile fra un elemento e l'altro: per chi vede poco.")
    }

    func test_leQuattroDomande_conLElettrico() {
        let prefs = InMemoryKeyValueStore()
        func check(_ axis: AppearanceWording.Axis, _ title: String, _ footer: String, _ options: [String], line: UInt = #line) {
            let q = AppearanceWording.question(axis, in: prefs)
            XCTAssertEqual(q.title, title, line: line)
            XCTAssertEqual(q.footer, footer, line: line)
            XCTAssertEqual(q.options.map(\.spoken), options, line: line)
        }
        check(.atmosphere, "Atmosfera",
              "L'atmosfera dà i colori a tutta l'app, libri compresi, e il disegno alle decorazioni. È una questione di gusto: le scritte si leggono "
                + "bene con tutte. Il chiaro e lo scuro li decide il tema.",
              ["Elettrico. I colori sono il blu e il ciano; le decorazioni sono scintille e fulmini sottili.",
               "Ambra. I colori sono il blu, l'oro e l'arancio; le decorazioni sono aurore e nastri intrecciati.",
               "Acido. I colori sono il verde petrolio, il verde acido e il lime; le decorazioni sono lame lucide, fili sottili e fumi."])
        check(.decorations, "Decorazioni",
              "Le decorazioni stanno soprattutto nella schermata iniziale, mai sotto le scritte né nel testo dei libri, e VoiceOver non le incontra. "
                + "Nelle altre schermate sono poche e ferme; mentre leggi c'è solo un filo sotto la barra dei comandi. Con Riduci movimento, con "
                + "Attenua luci lampeggianti e col risparmio energetico restano ferme anche quelle piene.",
              ["Piene. Scintille e fulmini si vedono bene e la loro luce cambia molto lentamente: per chi ama un aspetto ricco.",
               "Discrete. Pochi segni sottili e fermi: per chi preferisce un aspetto tranquillo.",
               "Nessuna. Solo lo sfondo, le scritte e i comandi: per chi si distrae facilmente."])
        check(.buttons, "Pulsanti",
              "La scelta vale in tutta l'app, anche nella barra della lettura. Con Riduci trasparenza e con Aumenta contrasto i pulsanti pieni "
                + "hanno un colore solo, senza sfumature.",
              ["Pieni. I pulsanti hanno un fondo colorato: per chi vuole trovare i comandi a colpo d'occhio.",
               "Solo contorno. I pulsanti hanno solo un bordo colorato, senza fondo: per chi preferisce meno colore sullo schermo."])
        check(.brightness, "Luminosità del testo",
              "È quanto le scritte staccano dallo sfondo, nei libri e in tutta l'app. Se nel sistema è acceso Aumenta contrasto, lo stacco è sempre "
                + "il massimo.",
              ["Attenuata. Il testo stacca meno dallo sfondo: per chi viene abbagliato.",
               "Equilibrata. Il testo si legge bene senza abbagliare: per chi non ha esigenze particolari.",
               "Massima. Il testo stacca il più possibile dallo sfondo: per chi vede poco."])
    }

    /// Sul Mac le domande e le scelte sono le stesse; sotto c'è una nota sola, che di ciò che fanno tutti e due dice quello che dice l'iPad.
    func test_laNotaDelMac() {
        XCTAssertEqual(AppearanceWording.macFooter,
                       "Le decorazioni stanno solo nella finestra principale, e VoiceOver non le incontra. Se nel sistema è acceso Aumenta contrasto, "
                        + "lo stacco del testo è sempre il massimo e i pulsanti pieni sono in tinta unita, come con Riduci trasparenza.")
        let prefs = InMemoryKeyValueStore()
        for (axis, common) in [(AppearanceWording.Axis.decorations, "e VoiceOver non le incontra."), (.brightness, "è sempre il massimo"),
                               (.brightness, "Se nel sistema è acceso Aumenta contrasto, lo stacco"),
                               (.buttons, "i pulsanti pieni"), (.buttons, "Riduci trasparenza"), (.buttons, "Aumenta contrasto")] {
            XCTAssertTrue(AppearanceWording.macFooter.contains(common), common)
            XCTAssertTrue(AppearanceWording.question(axis, in: prefs).footer.contains(common), common)
        }
    }

    /// L'atmosfera cambia una frase sola: quella che descrive le decorazioni piene. Le sue scelte sono tre, nell'ordine dei casi di ScaboCore.
    func test_lAtmosfera_cambiaSoloLaDescrizioneDellePiene() {
        func words(_ atmosphere: Atmosphere) -> [String] {
            let store = InMemoryKeyValueStore()
            setStoredAtmosphere(store, atmosphere)
            return AppearanceWording.questions(in: store).flatMap { [$0.title, $0.footer] + $0.options.map(\.spoken) }
        }
        let electric = words(.elettrico)
        for (atmosphere, shapes) in [(Atmosphere.ambra, "Aurore e nastri intrecciati"), (.acido, "Lame, fili e fumi")] {
            let after = words(atmosphere)
            XCTAssertEqual(after.count, electric.count)
            XCTAssertEqual(zip(electric, after).filter { $0 != $1 }.map(\.1),
                           ["Piene. \(shapes) si vedono bene e la loro luce cambia molto lentamente: per chi ama un aspetto ricco."])
        }
        let choices = AppearanceWording.question(.atmosphere, in: InMemoryKeyValueStore()).options
        XCTAssertEqual(choices.map(\.name), ["Elettrico", "Ambra", "Acido"])
        XCTAssertEqual(Atmosphere.allCases, [.elettrico, .ambra, .acido])
    }

    /// Le voci della lettura: quelle comuni al Mac, poi quelle dell'iPhone e dell'iPad.
    func test_leVociDellaLettura() {
        typealias W = ReadingSettingsWording
        XCTAssertEqual(W.granularityTitle, "Granularità di lettura predefinita")
        XCTAssertEqual(W.granularityLevels.map(\.1), ["Fine — 400 caratteri", "Media — 600 caratteri", "Ampia — 900 caratteri", "Piena — 1200 caratteri"])
        XCTAssertEqual(W.granularityFooter,
                       "È quanto testo sta in ogni elemento dei manuali e dei saggi, a frasi intere: poco per chi studia, molto per chi ascolta di "
                        + "seguito. Gli atti di Normattiva seguono i loro articoli e commi; i libri oltre le 1500 pagine hanno sempre elementi lunghi.")
        XCTAssertEqual(W.granularityWhenItApplies,
                       "Vale per i libri che apri da adesso: uno letto con un'altra granularità si prepara di nuovo alla prossima apertura.")
        XCTAssertEqual(W.granularityFromTheMac, "Una lettura arrivata dal Mac resta com'è.")
        XCTAssertEqual(W.noteSpokenSwitch, "Annuncia le note a voce")
        XCTAssertEqual(W.noteSpokenFooter,
                       "Di norma un suono breve ti avverte che l'elemento è una nota. Con «Annuncia le note a voce» VoiceOver dice «Nota», o «Nota "
                        + "lunga», prima del testo, al posto del suono: per chi non sente i suoni e per chi legge col display braille.")

        XCTAssertEqual(W.spacingTitle, "Spaziatura del testo")
        XCTAssertEqual(W.spacingOptions.map(\.1.spoken), [
            "Compatta. Le righe sono più vicine: per chi vuole vedere più testo insieme.",
            "Standard. Uno spazio medio fra le righe: per chi non ha esigenze particolari.",
            "Comoda. Più spazio fra le righe, e un poco anche fra le lettere e fra le parole: per chi fatica a leggere.",
            "Generosa. Molto spazio fra le righe, fra le lettere e fra le parole: per chi confonde le righe o le parole vicine.",
        ])
        XCTAssertEqual(W.spacingFooter,
                       "Vale nel testo dei libri, tranne che nella Consultazione Rapida. Ogni tema ha la sua spaziatura e la rimette quando lo scegli; "
                        + "solo «Segui il sistema» non la cambia.")
        XCTAssertEqual(W.accentTitle, "Colore e segnali")
        XCTAssertEqual(W.accentOptions.map(\.1.spoken), [
            "Colori distinti (consigliato). I titoli, i pulsanti e i segni accanto al testo hanno colori diversi: per chi si orienta volentieri "
                + "anche coi colori.",
            "Senza colore. I titoli, i pulsanti, i segni accanto al testo e le decorazioni perdono la tinta; restano le forme e il contrasto: per "
                + "chi distingue male i colori o li trova faticosi.",
        ])
        XCTAssertEqual(W.accentFooter,
                       "L'app non affida mai un'informazione al solo colore. C'è sempre anche una forma o una scritta. Se nel sistema è accesa la "
                        + "Scala di grigi, l'app è già senza colore.")
        XCTAssertEqual(W.readingGuideSwitch, "Guida di lettura")
        XCTAssertEqual(W.readingGuideFooter,
                       "Mette in evidenza l'elemento che stai leggendo e attenua gli altri: per chi si distrae o perde il segno. Con VoiceOver è "
                        + "l'elemento su cui si trova il cursore; senza VoiceOver è il punto in cui riprendi la lettura o a cui salti, finché resta "
                        + "sullo schermo. Il tema «Calma» la accende, e cambiando tema resta accesa.")
        XCTAssertEqual(W.notesTitle, "Note (per chi non sente)")
        XCTAssertEqual(W.noteBoxSwitch, "Riquadro visivo per le note")
        XCTAssertEqual(W.noteBoxFooter,
                       "Con «Riquadro visivo per le note» ogni nota ha di lato una barra che la distingue dal testo: per chi vuole riconoscerla con "
                        + "gli occhi.")
        XCTAssertEqual([W.systemFiltersTitle, W.systemFiltersOpen, W.systemFiltersHint],
                       ["Filtri colore di sistema", "Apri le impostazioni di iOS", "Apre le Impostazioni di iOS"])
        XCTAssertEqual(W.systemFiltersFooter,
                       "I filtri per chi distingue male i colori sono del sistema e valgono anche in ScaboPDF. Si accendono nelle Impostazioni di iOS: "
                        + "dall'elenco principale apri Accessibilità, poi «Schermo e dimensioni testo», poi «Filtri colore». Se il pulsante apre "
                        + "un'altra pagina, torna prima all'elenco principale.")
        XCTAssertEqual([W.keyboardTitle, W.keyboardOpen, W.keyboardHint],
                       ["Tastiera", "Comandi da tastiera", "Apre l'elenco dei comandi da tastiera"])
        XCTAssertEqual(W.keyboardFooter,
                       "Con una tastiera collegata puoi leggere, cercare e muoverti nei libri senza gesti. Qui trovi l'elenco dei comandi.")
        XCTAssertEqual(W.searchFooter,
                       "Qui scegli come funziona la ricerca nel libro e nella libreria: in che ordine vengono i risultati, quanti ne ricevi, che cosa "
                        + "succede quando cerchi il numero di un articolo o di un paragrafo, e che cosa dice VoiceOver di ogni risultato.")
        XCTAssertEqual([W.pagesTitle, W.pagesSwitch], ["Pagine del file originale", "Mostra numero pagine file originale"])
        XCTAssertEqual(W.pagesFooter,
                       "Se è acceso, la barra della lettura dice a che pagina sei del file originale, e «Cerca nel libro» dice la pagina di ogni "
                        + "risultato: per chi deve ritrovare un punto nel file o indicarlo ad altri. È la pagina del file, non il numero stampato sul "
                        + "libro. La scelta vale dalla prossima volta che apri un libro.")
    }

    // MARK: Le spiegazioni dicono il vero

    /// La nota dei temi: ogni tema riporta decorazioni, pulsanti e luminosità ai suoi valori, e lascia l'atmosfera. Quelle della spaziatura e
    /// della guida di lettura: la spaziatura la cambia ogni tema tranne «Segui il sistema»; «Calma» accende la guida, e nessuno la spegne.
    func test_ilVero_cheCosaMuoveUnTema() {
        let spacing: [ReadingPreset: SpacingProfile] = [.standard: .standard, .comfort: .comfortable, .ipovisione: .comfortable, .calma: .standard]
        for theme in AppearanceThemes.all(device: "iPad") {
            for k in [1, 2] {   // due valori diversi per ogni scelta: uno dei due non è quello del tema
                let store = InMemoryKeyValueStore()
                setStoredAtmosphere(store, .acido)
                setStoredDecorationLevel(store, DecorationLevel.allCases[k])
                setStoredButtonFill(store, ButtonFill.allCases[k % 2])
                setStoredTextBrightness(store, TextBrightness.allCases[k])
                setStoredSpacingProfile(store, .generous)
                setStoredReadingGuide(store, k == 1)
                AppearanceThemes.apply(theme, to: store)
                let start = AppearanceAxes.startingPoint(source: theme.preset == nil ? .followSystem : .appTheme, preset: theme.preset ?? .standard)
                XCTAssertEqual(getStoredAppearanceAxes(store), start, theme.title)
                XCTAssertEqual(getStoredAtmosphere(store), .acido, theme.title)
                XCTAssertEqual(getStoredSpacingProfile(store), theme.preset.map { spacing[$0]! } ?? .generous, theme.title)
                XCTAssertEqual(getStoredReadingGuide(store), k == 1 || theme.preset == .calma, theme.title)
            }
        }
    }

    /// «Testo grande» su iPhone e iPad (decisione 50): scelto, il testo dei libri parte più grande; gli altri temi non lo toccano, e lasciarlo
    /// rimette la dimensione di prima, se la persona non l'ha cambiata nel frattempo. Il Mac non passa la dimensione, e non muove niente.
    func test_ilVero_testoGrande_muoveLaDimensioneDeiLibri() throws {
        let iPad = AppearanceThemes.all(device: "iPad")
        let large = try XCTUnwrap(iPad.first { $0.preset == .ipovisione })
        let size = AppearanceThemes.SystemTextSize(step: 3, lastStep: 11)
        for before in [0, 2] {
            for other in iPad where other.preset != .ipovisione {
                let store = InMemoryKeyValueStore()
                setStoredReadingTextSizeOffset(store, before)
                AppearanceThemes.apply(other, to: store, textSize: size)
                XCTAssertEqual(getStoredReadingTextSizeOffset(store), before, other.title)
                AppearanceThemes.apply(large, to: store, textSize: size)
                XCTAssertEqual(getStoredReadingTextSizeOffset(store), 4, other.title)
                AppearanceThemes.apply(other, to: store, textSize: size)
                XCTAssertEqual(getStoredReadingTextSizeOffset(store), before, other.title)
                // La dimensione scelta coi tasti A è della persona, e resta.
                AppearanceThemes.apply(large, to: store, textSize: size)
                setStoredReadingTextSizeOffset(store, 5)
                AppearanceThemes.apply(other, to: store, textSize: size)
                XCTAssertEqual(getStoredReadingTextSizeOffset(store), 5, other.title)
            }
        }
        let mac = InMemoryKeyValueStore()
        AppearanceThemes.apply(try XCTUnwrap(AppearanceThemes.all(device: "Mac").first { $0.preset == .ipovisione }), to: mac)
        XCTAssertNil(mac.getItem(PreferenceKeys.readingTextSizeOffset))
    }

    /// Lo stile che ha un libro quando si è appena scelto quel tema, con quell'atmosfera e quel sistema.
    private func style(_ preset: ReadingPreset?, _ atmosphere: Atmosphere = .elettrico, systemIsDark: Bool = false) -> ResolvedReadingStyle {
        let store = InMemoryKeyValueStore()
        AppearanceThemes.apply(AppearanceThemes.all(device: "iPad").first { $0.preset == preset }!, to: store)
        return resolveReadingStyle(source: getStoredAppearanceSource(store), preset: getStoredReadingPreset(store),
                                   spacing: getStoredSpacingProfile(store), accent: .standard, readingGuide: getStoredReadingGuide(store),
                                   atmosphere: atmosphere, brightness: getStoredAppearanceAxes(store).brightness,
                                   traits: SystemAppearanceTraits(isDark: systemIsDark))
    }

    /// Ciò che si dice dello sfondo e della spaziatura di ogni tema: chi segue il sistema è chiaro o scuro con lui, gli altri no; il nero e il
    /// bianco sono quelli veri; «più spazio fra le righe» è più di quello di partenza.
    func test_ilVero_loSfondoELaSpaziaturaDeiTemi() {
        for atmosphere in Atmosphere.allCases {
            for dark in [false, true] {
                XCTAssertEqual(style(nil, atmosphere, systemIsDark: dark).isDark, dark, "chiaro o scuro come il sistema")
                XCTAssertTrue(style(.standard, atmosphere, systemIsDark: dark).isDark, "scuro anche quando il sistema è chiaro")
                XCTAssertFalse(style(.comfort, atmosphere, systemIsDark: dark).isDark, "crema anche quando il sistema è scuro")
                XCTAssertTrue(style(.calma, atmosphere, systemIsDark: dark).isDark)
                XCTAssertEqual(style(.ipovisione, atmosphere, systemIsDark: dark).colors.background.uppercased(), "#000000", "sfondo nero")
                XCTAssertEqual(style(.ipovisione, atmosphere, systemIsDark: dark).colors.textPrimary.uppercased(), "#FFFFFF", "testo bianco")
            }
        }
        for preset in [ReadingPreset.comfort, .ipovisione] {
            XCTAssertGreaterThan(style(preset).lineHeightMultiple, style(.standard).lineHeightMultiple, "«più spazio fra le righe»")
        }
        XCTAssertTrue(style(.calma).readingGuide, "«l'elemento in lettura risalta»")
        XCTAssertFalse(style(.standard).readingGuide)
        XCTAssertEqual(AppearanceAxes.startingPoint(source: .appTheme, preset: .calma).decorations, .none, "«nessuna decorazione»")
    }

    /// Le quattro spaziature, come le spiega ciascuna riga: solo «Comoda» e «Generosa» allargano anche le lettere e le parole.
    func test_ilVero_leSpaziature() {
        XCTAssertEqual(ReadingSettingsWording.spacingOptions.map(\.0), SpacingProfile.allCases, "tutte, in ordine")
        let v = ReadingSettingsWording.spacingOptions.map { (profile, option) in
            (name: option.name,
             style: resolveReadingStyle(source: .appTheme, preset: .standard, spacing: profile, accent: .standard, readingGuide: false,
                                        atmosphere: .elettrico, traits: SystemAppearanceTraits(isDark: true)))
        }
        for (a, b) in zip(v, v.dropFirst()) { XCTAssertLessThan(a.style.lineHeightMultiple, b.style.lineHeightMultiple, "\(a.name) e \(b.name)") }
        for (name, style) in v {
            XCTAssertEqual(style.letterSpacingEm > 0, ["Comoda", "Generosa"].contains(name), name)
            XCTAssertEqual(style.wordSpacingEm > 0, ["Comoda", "Generosa"].contains(name), name)
        }
        XCTAssertGreaterThan(v[3].style.letterSpacingEm, v[2].style.letterSpacingEm)
        XCTAssertGreaterThan(v[3].style.wordSpacingEm, v[2].style.wordSpacingEm)
    }

    /// «Senza colore»: in ogni atmosfera titoli, collegamenti e segni prendono la tinta del testo; con la Scala di grigi del sistema è già
    /// così.
    func test_ilVero_senzaColore() {
        for atmosphere in Atmosphere.allCases {
            func colors(_ accent: AccentMode, grayscale: Bool) -> ReadingColors {
                resolveReadingStyle(source: .appTheme, preset: .standard, spacing: .standard, accent: accent, readingGuide: false,
                                    atmosphere: atmosphere, traits: SystemAppearanceTraits(isDark: true, grayscale: grayscale)).colors
            }
            func accents(_ c: ReadingColors) -> [String] { [c.accentHeading, c.accentLink, c.accentWarning, c.accentProcedural, c.accentNote] }
            let distinct = colors(.standard, grayscale: false), without = colors(.monochrome, grayscale: false)
            XCTAssertFalse(accents(distinct).contains(distinct.textPrimary), "«i titoli, i pulsanti e i segni hanno colori diversi»")
            XCTAssertEqual(Set(accents(without)), [without.textPrimary])
            XCTAssertEqual(colors(.standard, grayscale: true), without, "«se è accesa la Scala di grigi, l'app è già senza colore»")
        }
    }

    /// La granularità: gli atti di Normattiva non la seguono, e oltre le 1500 pagine vale sempre la più ampia.
    func test_ilVero_laGranularita() {
        let widest = GranularityLevel.allCases.map(\.target).max()
        for level in GranularityLevel.allCases {
            XCTAssertEqual(ReadingAssembly.processingGranularity(chosen: level.target, isAkn: false, large: false), level.target)
            XCTAssertEqual(ReadingAssembly.processingGranularity(chosen: level.target, isAkn: true, large: false), DEFAULT_GRANULARITY_TARGET)
            XCTAssertEqual(ReadingAssembly.processingGranularity(chosen: level.target, isAkn: false, large: true), widest)
        }
        XCTAssertFalse(ReadingAssembly.isLarge(pageCount: 1500))
        XCTAssertTrue(ReadingAssembly.isLarge(pageCount: 1501))
        XCTAssertEqual(ReadingSettingsWording.granularityLevels.map(\.0), GranularityLevel.allCases)
        for (level, name) in ReadingSettingsWording.granularityLevels { XCTAssertTrue(name.contains("\(level.target) caratteri"), name) }
    }

    /// «Annuncia le note a voce»: le parole che la spiegazione cita sono quelle che si sentono, e il suono tace.
    func test_ilVero_leNoteAVoce() {
        func note(_ length: String) -> ContentSegment {
            ContentSegment(id: "n", role: "NOTE", text: "(1) Testo.", lengthCategory: length, acousticIntro: acousticIntroFor("NOTE", length))
        }
        for (length, word) in [("SHORT", "Nota."), ("LONG", "Nota lunga.")] {
            XCTAssertEqual(ReadingSpeech.intendedAccessibilityLabel(for: note(length), restoreNoteIntro: true), "\(word) (1) Testo.")
            XCTAssertEqual(ReadingSpeech.intendedAccessibilityLabel(for: note(length), restoreNoteIntro: false), "(1) Testo.")
            XCTAssertEqual(ReadingSpeech.focusSignals(for: note(length), previousFocusedRole: nil, noteSpokenLabels: false).count, 1, "il suono")
            XCTAssertEqual(ReadingSpeech.focusSignals(for: note(length), previousFocusedRole: nil, noteSpokenLabels: true).count, 0, "al suo posto")
        }
    }

    /// Le spiegazioni si ascoltano: frasi intere, che finiscono col punto, senza gergo, e brevi. Una scelta si dice in una decina di secondi,
    /// una nota in venticinque (alla velocità di serie, circa tre parole al secondo).
    func test_leSpiegazioni_siAscoltanoBene() {
        typealias W = ReadingSettingsWording
        var options = W.spacingOptions.map(\.1.explanation) + W.accentOptions.map(\.1.explanation)
        var footers = [AppearanceThemes.footer, AppearanceWording.macFooter, W.spacingFooter, W.accentFooter, W.readingGuideFooter,
                       W.noteSpokenFooter + " " + W.noteBoxFooter, W.systemFiltersFooter, W.keyboardFooter, W.searchFooter,
                       W.granularityFooter + " " + W.granularityWhenItApplies + " " + W.granularityFromTheMac, W.pagesFooter]
        for device in ["iPad", "Mac"] { options += AppearanceThemes.all(device: device).map(\.subtitle) }
        for atmosphere in Atmosphere.allCases {
            let store = InMemoryKeyValueStore()
            setStoredAtmosphere(store, atmosphere)
            for q in AppearanceWording.questions(in: store) {
                footers.append(q.footer)
                options += q.options.map(\.explanation)
            }
        }
        let jargon = ["earcon", "pdf", "preset", "rotor", "segment", "cache", "akn", "xml", " / "]
        for text in options + footers {
            XCTAssertTrue(text.hasSuffix("."), text)
            XCTAssertFalse(text.contains("  "), text)
            for word in jargon { XCTAssertFalse(text.replacingOccurrences(of: "ScaboPDF", with: "").lowercased().contains(word), text) }
        }
        for text in options { XCTAssertLessThanOrEqual(text.split(separator: " ").count, 32, text) }
        for text in footers { XCTAssertLessThanOrEqual(text.split(separator: " ").count, 75, text) }
    }
}
