//
//  GuideVoiceOverGateTests.swift
//  ScaboAppTests — il CANCELLO DI VOICEOVER della guida (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026), provato con un VoiceOver finto e un orologio finto: quando la guida zittisce VoiceOver, quanto gli lascia dire, che
//  cosa fa un gesto nuovo della persona a ogni momento. La guida intera con una persona a caso sta in `GuideVoiceOverPlayTests`;
//  il comportamento di VoiceOver vero lo misurano le prove d'interfaccia (`GuideVoiceOverUITests`). In fondo, ciò che la guida rimette
//  a posto quando finisce (`GuideFinalChoicesTests`).
//

import ScaboChain
import ScaboCore
import ScaboGuide
import UIKit
import XCTest
@testable import ScaboApp

@MainActor
final class GuideVoiceOverGateTests: XCTestCase {

    /// Un VoiceOver finto: raccoglie gli annunci, e li conferma quando la prova lo dice; i timer girano sull'orologio finto.
    @MainActor
    private final class FakeVoiceOver {
        struct Post { let at: TimeInterval; let text: String; let priority: UIAccessibilityPriority }
        var now: TimeInterval = 100
        var running = true
        /// Quanto dura un testo con la voce della persona (`nil`: il sistema non lo sa dire), il silenzio che la voce lascia dopo, e dopo
        /// quanto arriva la misura.
        var length: (String) -> TimeInterval? = { Double($0.count) / 20 }
        var silence: TimeInterval = 0.2
        var measureDelay: TimeInterval? = 0.03
        private(set) var measured: [String] = []
        private(set) var posts: [Post] = []
        private var timers: [(id: Int, at: TimeInterval, block: () -> Void)] = []
        private var nextId = 0

        var environment: GuideVoiceOverGateIOS.Environment {
            var e = GuideVoiceOverGateIOS.Environment()
            e.isVoiceOverRunning = { self.running }
            e.now = { self.now }
            e.post = { text, priority in self.posts.append(Post(at: self.now, text: text, priority: priority)) }
            e.schedule = { delay, block in self.after(delay, block) }
            e.measure = { text, done in
                self.measured.append(text)
                guard let delay = self.measureDelay else { return }   // la risposta non arriva mai
                let measure = self.length(text).map { GuideSpeechMeter.Measure(spoken: $0, silence: self.silence) }
                if delay == 0 { done(measure) } else { _ = self.after(delay) { done(measure) } }
            }
            return e
        }

        private func after(_ delay: TimeInterval, _ block: @escaping () -> Void) -> () -> Void {
            let id = nextId
            nextId += 1
            timers.append((id, now + delay, block))
            return { self.timers.removeAll { $0.id == id } }
        }

        func advance(_ seconds: TimeInterval) {
            let target = now + seconds
            while let next = timers.filter({ $0.at <= target + 1e-9 }).min(by: { ($0.at, $0.id) < ($1.at, $1.id) }) {
                timers.removeAll { $0.id == next.id }
                now = max(now, next.at)
                next.block()
            }
            now = target
        }

        var silencers: [Post] { posts.filter { $0.text == GuideVoiceOverGateIOS.silencerText } }
        var sentinels: [Post] { posts.filter { GuideVoiceOverGateIOS.sentinelTexts.contains($0.text) } }
    }

    private var vo: FakeVoiceOver!
    private var gate: GuideVoiceOverGateIOS!
    private var opened: [TimeInterval] = []
    private var activities = 0
    /// Quante di quelle attività sono uno spostamento nuovo del cursore; l'ultima è arrivata a VoiceOver zittito, prima che la guida parlasse.
    private var moves = 0
    private var wasSilenced = false
    private let timing = GuideVoiceOverGateIOS.Timing()

    override func setUp() {
        super.setUp()
        vo = FakeVoiceOver()
        gate = GuideVoiceOverGateIOS(timing: timing, environment: vo.environment)
        opened = []
        activities = 0
        moves = 0
        gate.onActivity = { cursorMoved, wasSilenced in
            self.wasSilenced = wasSilenced
            self.activities += 1
            if cursorMoved { self.moves += 1 }
        }
        vo.advance(10)   // VoiceOver zitto da un pezzo
    }

    private func ask() { gate.whenQuiet { self.opened.append(self.vo.now) } }

    /// VoiceOver conferma lo zittitore, e il volume torna.
    private func confirmSilence() {
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        vo.advance(timing.duckRelease + 0.01)
    }

    /// VoiceOver ha finito da sé: arriva la conferma della sentinella, e il volume torna.
    private func confirmEnd() {
        gate.announcementFinished(said: vo.sentinels.last?.text, ok: true)
        vo.advance(timing.duckRelease + 0.01)
    }

    /// Il margine dopo l'ultimo suono: il silenzio della voce e un quarto in più.
    private var margin: TimeInterval { max(timing.leastMargin, vo.silence * timing.silenceShare) }

    /// Dal cursore allo zittitore: la parte essenziale alla voce della persona, un decimo in più, e il margine.
    private func wait(_ speech: GuideEssentialSpeech) -> TimeInterval { Double(speech.essential.count) / 20 * 1.1 + margin }

    private let shortName = GuideEssentialSpeech(label: "Importa un libro", value: nil, traits: .button)
    private let longName = GuideEssentialSpeech(label: "Apri la guida di ScaboPDF dalle Impostazioni", value: nil, traits: .button)
    private let block = GuideEssentialSpeech(
        label: "Il mulino sta sulla riva del fiume, e la ruota gira anche di notte, quando in paese dormono tutti.",
        value: nil, traits: .staticText)

    // MARK: - La parte essenziale

    func testEssentialPart_ofANameIsTheNameAlone() {
        XCTAssertTrue(shortName.isName)
        XCTAssertEqual(shortName.essential, "Importa un libro", "il ruolo di un pulsante VoiceOver lo dice dopo: non è essenziale")
        XCTAssertEqual(GuideEssentialSpeech(label: "Pagina", value: "3 di 12", traits: .staticText).essential, "Pagina, 3 di 12",
                       "col valore")
        XCTAssertEqual(GuideEssentialSpeech(label: "ScaboPDF", value: nil, traits: .header).essential, "ScaboPDF",
                       "anche di un titolo VoiceOver dice prima il nome")
        XCTAssertEqual(GuideEssentialSpeech(label: "Home", value: nil, traits: [.button, .selected]).essential, "è selezionato, Home",
                       "«è selezionato» viene prima")
        XCTAssertEqual(GuideEssentialSpeech(label: "  ", value: nil, traits: .staticText).essential, "", "niente da dire")
    }

    func testEssentialPart_ofATab_includesTheNameOfTheBar() {
        // Sull'iPhone, entrando nella barra delle schede, VoiceOver dice prima «Barra pannelli»: senza contarlo il nome si tagliava.
        final class Tab: UIView {
            override var accessibilityLabel: String? { get { "Home" } set {} }
        }
        let bar = UITabBar(), tab = Tab()
        XCTAssertEqual(GuideEssentialSpeech(element: tab).essential, "Home")
        bar.addSubview(tab)
        XCTAssertEqual(GuideEssentialSpeech(element: tab).essential, "Barra pannelli, Home")
        XCTAssertEqual(GuideEssentialSpeech(label: "Home", value: nil, traits: [.button, .selected], isTab: true).essential,
                       "Barra pannelli, è selezionato, Home")
    }

    func testEssentialPart_ofABlockIsItsOpening() {
        XCTAssertFalse(block.isName)
        XCTAssertEqual(block.essential, "Il mulino sta sulla riva del", "l'ultima parola intera prima del limite")
        XCTAssertTrue(block.text.hasSuffix("dormono tutti."), "ma il testo intero si sa")
        let sentence = GuideEssentialSpeech(label: "La neve copre i tetti. Poi arriva il disgelo e la valle si riempie d'acqua.",
                                            value: nil, traits: .staticText)
        XCTAssertEqual(sentence.essential, "La neve copre i tetti.", "la prima frase, se è corta")
    }

    func testEssentialPart_ofALongHeadingIncludesItsTitle() {
        let heading = GuideEssentialSpeech(
            label: "Intestazione di livello 2. La valle del mulino e la strada che sale al paese di sopra", value: nil, traits: .staticText)
        XCTAssertFalse(heading.isName)
        XCTAssertEqual(heading.essential, "Intestazione di livello 2. La valle del mulino e la",
                       "il livello da solo non dice dove si è (revisione del giro)")
    }

    // MARK: - La precedenza

    func testAfterAFocusMove_theNameIsSaidThenVoiceOverIsSilencedThenTheGuideSpeaksAtFullVolume() {
        gate.focusMoved(to: shortName)
        let reached = vo.now
        ask()
        vo.advance(wait(shortName) - 0.05)
        XCTAssertTrue(vo.posts.isEmpty, "il nome non si taglia")
        vo.advance(0.1)
        XCTAssertEqual(vo.silencers.count, 1)
        XCTAssertEqual(vo.silencers[0].at, reached + wait(shortName), accuracy: 0.02, "subito dopo il nome, non dopo i suggerimenti")
        XCTAssertEqual(vo.silencers[0].priority, .high, "interrompe ciò che VoiceOver sta dicendo")
        XCTAssertEqual(vo.measured, [shortName.essential], "si misura solo ciò che serve")
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        vo.advance(timing.duckRelease - 0.05)
        XCTAssertTrue(opened.isEmpty, "il volume deve prima tornare quello di sempre")
        vo.advance(0.1)
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.sentinels.isEmpty, "la coda di VoiceOver non si aspetta")
    }

    func testTheWaitFollowsTheVoiceOfThePerson() {
        for (rate, silence) in [(14.0, 0.27), (20, 0.22), (48, 0.084)] {     // misurati al 31, al 50 e all'82 per cento
            vo.length = { Double($0.count) / rate }
            vo.silence = silence
            let before = vo.silencers.count
            gate.focusMoved(to: longName)
            let reached = vo.now
            ask()
            vo.advance(10)
            XCTAssertEqual(vo.silencers.count, before + 2, "senza conferma si ripete una volta")
            XCTAssertEqual(vo.silencers[before].at, reached + Double(longName.essential.count) / rate * 1.1 + margin, accuracy: 0.02,
                           "a \(rate) caratteri al secondo")
            vo.advance(10)
        }
        XCTAssertEqual(margin, timing.leastMargin, accuracy: 1e-9, "a voce veloce il margine si accorcia, ma non sparisce")
    }

    func testAVoiceALittleSlowerThanItsMeasure_stillSaysTheWholeName() {
        // Una voce che VoiceOver ha e le app no: la misura dice l'85 per cento della durata vera (revisione del giro).
        for name in [shortName, longName, block] {
            let before = vo.silencers.count
            gate.focusMoved(to: name)
            let reached = vo.now
            ask()
            vo.advance(20)
            let spoken = Double(name.essential.count) / 20 / 0.85
            XCTAssertGreaterThanOrEqual(vo.silencers[before].at, reached + spoken, "«\(name.essential)» si sente tutto")
        }
    }

    func testWithoutAMeasure_nothingIsGuessed_andVoiceOverFinishes() {
        for (delay, name) in [(0.03, "il sistema non sa dirla"), (nil, "la risposta non arriva")] as [(TimeInterval?, String)] {
            vo.length = { _ in nil }
            vo.measureDelay = delay
            let sent = vo.sentinels.count, openings = opened.count
            gate.focusMoved(to: shortName)
            ask()
            vo.advance(6)
            XCTAssertTrue(vo.silencers.isEmpty, name)
            XCTAssertEqual(vo.sentinels.count, sent + 1, name)
            confirmEnd()
            XCTAssertEqual(opened.count, openings + 1, name)
        }
    }

    func testAnElementWithoutAName_isLeftToVoiceOver() {
        gate.focusMoved(to: GuideEssentialSpeech(label: nil, value: nil, traits: .image))   // ne dice qualcosa che l'app non sa
        ask()
        vo.advance(5)
        XCTAssertTrue(vo.silencers.isEmpty)
        XCTAssertEqual(vo.sentinels.count, 1)
        gate.focusMoved(to: nil)    // e così un cursore senza il suo elemento
        vo.advance(5)
        XCTAssertTrue(vo.silencers.isEmpty)
        XCTAssertEqual(vo.sentinels.count, 2)
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
    }

    func testALateMeasure_doesNotShortenTheWaitForTheVolume() {
        for delay in stride(from: 0.7, through: 2.6, by: 0.1) {
            vo.measureDelay = delay
            let openings = opened.count, posts = vo.posts.count
            gate.focusMoved(to: shortName)
            ask()
            while vo.posts.count == posts { vo.advance(0.01) }
            vo.advance(0.05)
            let silent = vo.now
            gate.announcementFinished(said: vo.posts.last?.text, ok: true)   // VoiceOver ha finito
            vo.advance(5)
            XCTAssertEqual(opened.count, openings + 1)
            XCTAssertGreaterThanOrEqual(opened[openings], silent + timing.duckRelease - 0.002,
                                        "misura dopo \(delay) s: la frase entrerebbe col volume abbassato (revisione del giro)")
        }
    }

    func testALateMeasure_isStillUsed() {
        vo.measureDelay = 1.5
        gate.focusMoved(to: shortName)      // VoiceOver dice il nome e poi una lunga coda
        ask()
        vo.advance(1.7)
        XCTAssertEqual(vo.sentinels.count, 1, "intanto aspetta che finisca da sé")
        vo.advance(0.2)
        XCTAssertEqual(vo.silencers.count, 1, "arrivata la durata, la coda non si aspetta più")
    }

    func testAShortNameSaidFast_waitsForTheOtherNotificationsOfTheGesture() {
        vo.length = { _ in 0.05 }
        vo.measureDelay = 0
        gate.focusMoved(to: GuideEssentialSpeech(label: "Uno", value: nil, traits: .button))
        ask()
        vo.advance(0.2)
        XCTAssertTrue(vo.posts.isEmpty)
        XCTAssertTrue(vo.measured.isEmpty, "il gesto può non essere finito")
        gate.focusMoved(to: longName)       // il cursore prosegue
        vo.advance(0.2)
        XCTAssertTrue(vo.posts.isEmpty)
        vo.advance(0.5)
        XCTAssertEqual(vo.measured, [longName.essential])
    }

    func testASecondNotificationOfTheSameMove_doesNotCutTheName() {
        gate.focusMoved(to: longName)
        let reached = vo.now
        ask()
        vo.advance(0.01)
        gate.focusMoved(to: nil)        // lo stesso spostamento, seconda notifica senza l'elemento (visto nel simulatore)
        vo.advance(0.01)
        gate.focusMoved(to: longName)   // e una terza, con
        vo.advance(wait(longName) + 0.05)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wait(longName), accuracy: 0.03)
        XCTAssertEqual(vo.measured.count, 1, "una misura sola")
        XCTAssertEqual(activities, 3, "ogni notifica ferma la guida, se parla")
    }

    func testALongBlock_isCutAfterItsOpening() {
        gate.focusMoved(to: block)
        let reached = vo.now
        ask()
        vo.advance(20)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wait(block), accuracy: 0.02, "l'inizio, non il paragrafo")
    }

    func testWithVoiceOverSilent_theGuideAnswersAtOnce() {
        gate.focusMoved(to: shortName)
        vo.advance(30)
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.posts.count, 1, "il nome è stato detto da un pezzo: si chiede subito se tace")
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
        XCTAssertEqual(opened[0], 140 + timing.duckRelease, accuracy: 0.05)
    }

    func testBetweenTwoSentencesOfTheGuide_thereIsNoWait() {
        ask()
        vo.advance(0.01)
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
        vo.advance(6)               // la guida parla per sei secondi
        gate.guideSpeechEnded()
        gate.courtesy = { .everything }
        ask()
        vo.advance(0.01)
        XCTAssertEqual(opened.count, 2, "VoiceOver tace già, qualunque sia la frase")
        XCTAssertEqual(vo.posts.count, 1, "nessun annuncio in più")
    }

    func testALongPauseAfterASentence_asksForSilenceAgain() {
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(6)
        gate.guideSpeechEnded()
        vo.advance(25)
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.silencers.count, 2, "VoiceOver può aver parlato senza avvisare")
        XCTAssertEqual(opened.count, 1)
    }

    func testASilencerSaidAfterASentence_breaksTheSequence() {
        // Con una voce velocissima il nome, lo zittitore e un secondo tocco su «Testo più grande» stanno tutti entro un secondo dalla fine
        // della frase di prima: la conferma entrava col volume ancora abbassato (revisione del giro).
        vo.length = { Double($0.count) / 200 }
        vo.silence = 0.02
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(6)
        gate.guideSpeechEnded()
        gate.focusMoved(to: shortName)
        ask()
        vo.advance(timing.settle + 0.05)
        XCTAssertEqual(vo.silencers.count, 2)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        gate.noteActivity("reimpaginazione")
        vo.advance(0.5)
        XCTAssertEqual(opened.count, 1, "il volume non è ancora tornato")
        confirmSilence()
        XCTAssertEqual(opened.count, 2)
    }

    // MARK: - Un gesto nuovo ridà la precedenza a VoiceOver

    func testANewGesture_restartsFromTheNewElement() {
        gate.focusMoved(to: block)
        ask()
        vo.advance(1)
        gate.focusMoved(to: shortName)   // la persona si muove mentre VoiceOver legge
        let reached = vo.now
        XCTAssertEqual(activities, 2, "ogni spostamento ferma la guida, se parla")
        vo.advance(wait(shortName) + 0.05)
        XCTAssertEqual(vo.silencers.count, 1)
        XCTAssertEqual(vo.silencers[0].at, reached + wait(shortName), accuracy: 0.02, "il nuovo nome si dice intero")
    }

    func testAGesture_whileTheSilencerIsPending_cancelsTheOpening() {
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.silencers.count, 1)
        gate.focusMoved(to: shortName)   // la persona si muove proprio ora
        confirmSilence()                 // la conferma arriva in ritardo
        XCTAssertTrue(opened.isEmpty, "la guida non parla sopra il nome nuovo")
        vo.advance(wait(shortName))
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testAGesture_whileTheVolumeComesBack_cancelsTheOpening() {
        ask()
        vo.advance(0.01)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        vo.advance(timing.duckRelease / 2)
        gate.focusMoved(to: shortName)
        vo.advance(timing.duckRelease)
        XCTAssertTrue(opened.isEmpty)
    }

    func testWhenTheFloorIsThePersons_voiceOverIsNeverCut() {
        gate.courtesy = { .everything }
        gate.focusMoved(to: shortName)
        ask()
        vo.advance(8)
        XCTAssertTrue(vo.silencers.isEmpty)
        XCTAssertEqual(vo.sentinels.count, 1)
        XCTAssertEqual(vo.sentinels[0].priority, .low, "in coda, dopo tutto ciò che VoiceOver dice")
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.silencers.isEmpty)
        XCTAssertTrue(vo.measured.isEmpty)
    }

    func testAStepDoneWhileTheGuideWaits_takesThePrecedence() {
        var courtesy = GuideVoiceOverGateIOS.Courtesy.everything
        gate.courtesy = { courtesy }
        gate.focusMoved(to: block)
        ask()                       // un'istruzione interrotta torna: si aspetta tutto il paragrafo
        vo.advance(2.5)
        XCTAssertEqual(vo.sentinels.count, 1)
        courtesy = .essential       // il passo è fatto: la stessa attesa adesso serve alla conferma
        vo.advance(timing.recheck + 0.01)
        XCTAssertEqual(vo.silencers.count, 1)
        gate.announcementFinished(said: vo.sentinels[0].text, ok: false)   // la sentinella di prima non conta più
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    // MARK: - Dove il passo chiede di ascoltare

    func testWhereTheStepAsksToListen_theWholeTextIsHeard_andOnlyItsTailIsCut() {
        gate.courtesy = { .text }
        gate.focusMoved(to: block)
        let reached = vo.now
        ask()
        let text = Double(block.text.count) / 20
        vo.advance(text + 0.1)
        XCTAssertTrue(vo.silencers.isEmpty, "il testo si sente tutto")
        vo.advance(1.5)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + text * 1.1 + margin, accuracy: 0.03,
                       "poi si taglia la coda: azioni e suggerimenti")
        XCTAssertEqual(vo.measured, [block.text])
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testWhereTheStepAsksToListen_ifVoiceOverFinishesFirst_theGuideDoesNotWaitMore() {
        gate.courtesy = { .text }
        vo.length = { Double($0.count) / 5 }    // la misura dice venti secondi
        gate.focusMoved(to: block)
        ask()
        vo.advance(3)
        confirmEnd()                            // ma VoiceOver ha finito
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.silencers.isEmpty)
    }

    func testWhereTheStepAsksToListen_withoutAMeasureNothingIsCut() {
        gate.courtesy = { .text }
        vo.length = { _ in nil }
        gate.focusMoved(to: block)
        ask()
        vo.advance(9)
        XCTAssertTrue(vo.silencers.isEmpty, "non si sa quando finisce il testo: si aspetta tutto")
        XCTAssertEqual(vo.sentinels.count, 1)
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
    }

    // MARK: - Il cursore che deve ancora arrivare

    func testAnExpectedFocus_isWaitedFor_thenTheNewElementIsSaid() {
        ask()
        gate.expectFocus("salto", mustMove: true)
        vo.advance(0.5)
        XCTAssertTrue(vo.posts.isEmpty, "il cursore sta per arrivare: zittire adesso vorrebbe dire essere tagliati")
        gate.focusMoved(to: shortName)
        let reached = vo.now
        vo.advance(wait(shortName) + 0.05)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wait(shortName), accuracy: 0.02)
    }

    func testAnExpectedFocus_breaksTheSilenceBetweenTwoSentences() {
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(3)
        gate.expectFocus("salto", mustMove: true)   // durante la frase la persona salta al richiamo
        gate.guideSpeechEnded()
        ask()
        vo.advance(0.5)
        XCTAssertEqual(opened.count, 1, "non di seguito: VoiceOver sta per dire il nuovo elemento")
    }

    func testAnExpectedFocusThatNeverComes_breaksTheSilenceToo() {
        // Il cursore atteso durante una frase non arriva, o la sua notifica si perde: VoiceOver può avere parlato, e non lo si dà per zitto.
        ask()
        vo.advance(0.01)
        confirmSilence()
        for length in [1, 5.0] {        // la frase finisce prima, o dopo il tempo concesso al cursore
            let before = (opened: opened.count, posts: vo.posts.count)
            gate.expectFocus("salto", mustMove: true)
            vo.advance(length)
            gate.guideSpeechEnded()
            ask()
            vo.advance(timing.focusWait + timing.quiet)
            XCTAssertEqual(opened.count, before.opened, "non di seguito")
            XCTAssertGreaterThan(vo.posts.count, before.posts, "si chiede a VoiceOver")
            if vo.posts.last?.priority == .high { confirmSilence() } else { confirmEnd() }
            XCTAssertEqual(opened.count, before.opened + 1)
        }
    }

    func testAContainerChange_whileTheVolumeComesBack_waitsForTheCursor() {
        var current = true
        gate.isFocusCurrent = { current }
        ask()
        vo.advance(0.01)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        vo.advance(timing.duckRelease / 2)
        current = false
        gate.expectFocus("contenitore")     // la persona riesce nello strofinamento proprio adesso
        vo.advance(0.8)
        XCTAssertTrue(opened.isEmpty, "la conferma sarebbe tagliata dal nuovo elemento, e non torna (revisione del giro)")
        current = true
        gate.focusMoved(to: shortName)
        vo.advance(wait(shortName) + 0.05)
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testAWindowClosing_whileTheVolumeComesBack_waitsForTheCursor() {
        var current = true
        gate.isFocusCurrent = { current }
        ask()
        vo.advance(0.01)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        current = false                     // la finestra si chiude, senza che nessuno avvisi il cancello
        vo.advance(timing.duckRelease + 0.05)
        XCTAssertTrue(opened.isEmpty, "si ricontrolla all'ultimo")
        current = true
        gate.focusMoved(to: shortName)
        vo.advance(wait(shortName) + 0.05)
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testAFocusOutsideTheScreenForever_doesNotLeaveTheGuideMute() {
        gate.isFocusCurrent = { false }     // la barra di stato, la scelta dei file (un altro processo)
        ask()
        vo.advance(timing.focusWait + timing.quiet + 0.1)
        XCTAssertTrue(vo.silencers.isEmpty, "che cosa VoiceOver stia dicendo non si sa: non si taglia")
        XCTAssertEqual(vo.sentinels.count, 1)
        confirmEnd()
        XCTAssertEqual(opened.count, 1, "la guida parla (revisione del giro: restava muta per sempre)")
        gate.guideSpeechEnded()
        ask()
        vo.advance(0.02)
        XCTAssertEqual(opened.count, 2, "e la frase dopo segue subito")
    }

    func testAScreenChange_makesTheGuideWaitForTheCursorAgain() {
        gate.isFocusCurrent = { false }
        ask()
        vo.advance(timing.focusWait + timing.quiet + 0.1)
        confirmEnd()
        gate.screenChanged()
        gate.guideSpeechEnded()
        ask()
        vo.advance(timing.focusWait - 0.1)
        XCTAssertEqual(opened.count, 1, "nella schermata nuova il cursore può arrivare")
    }

    func testAFocusThatIsInPlaceWithoutItsNotification_saysSomethingUnknown_andVoiceOverFinishes() {
        var current = false
        gate.isFocusCurrent = { current }
        ask()
        vo.advance(1.2)
        XCTAssertTrue(vo.posts.isEmpty)
        current = true
        vo.advance(0.1 + 0.05)
        XCTAssertEqual(vo.sentinels.count, 1, "non si aspetta la finestra intera")
        vo.advance(3)
        XCTAssertTrue(vo.silencers.isEmpty, "ma che cosa stia dicendo non si sa: lo si lascia finire")
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
    }

    func testEveryActivityStopsTheGuide_butOnlyANewElementIsAMove() {
        gate.focusMoved(to: shortName)
        XCTAssertEqual([activities, moves], [1, 1])
        gate.focusMoved(to: shortName)
        gate.focusMoved(to: nil)
        XCTAssertEqual([activities, moves], [3, 1], "lo stesso spostamento, altre notifiche")
        gate.interfaceTurned()
        gate.appReturned()
        vo.advance(1)
        gate.focusMoved(to: shortName)
        XCTAssertEqual([activities, moves], [6, 1], "il cursore si ripresenta da sé: non è un gesto")
        vo.advance(timing.retelling)
        gate.focusMoved(to: shortName)
        XCTAssertEqual([activities, moves], [7, 2], "di nuovo lì, ma per un altro gesto")
        gate.focusMoved(to: longName)
        XCTAssertEqual([activities, moves], [8, 3])
        for gap in [0.001, 1.8] {
            // Quasi sempre la prima notifica arriva senza l'elemento: un millesimo prima, o due secondi se si chiude una finestra
            // (misurato). È uno spostamento solo (revisione del giro: contato due volte, toglieva la precedenza a «Continua la guida»).
            vo.advance(1)
            let before = moves
            gate.focusMoved(to: nil)
            XCTAssertEqual(moves, before)
            vo.advance(gap)
            gate.focusMoved(to: shortName)
            XCTAssertEqual(moves, before + 1)
        }
    }

    func testAFocusThatArrivesJustBeforeItsNotice_isTheNewOne() {
        gate.focusMoved(to: longName)       // il cursore è già nel contenitore nuovo
        let reached = vo.now
        ask()
        vo.advance(0.05)
        gate.expectFocus("contenitore")     // e solo adesso l'app dice che il contenitore è cambiato
        vo.advance(wait(longName))
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wait(longName), accuracy: 0.03, "non si aspetta un cursore già arrivato")
    }

    func testAScreenThatChangesUnderTheCursor_keepsItsElement() {
        var current = false
        gate.isFocusCurrent = { current }
        gate.focusMoved(to: longName)       // il cursore arriva mentre la finestra di prima si sta ancora chiudendo
        let reached = vo.now
        ask()
        vo.advance(0.4)
        current = true
        vo.advance(wait(longName) - 0.4 - 0.05)
        XCTAssertTrue(vo.silencers.isEmpty, "il nome lungo si dice intero")
        vo.advance(0.2)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wait(longName), accuracy: 0.1)
    }

    func testAnOldExpectation_doesNotSlowALaterSentence() {
        gate.expectFocus("contenitore")     // nessun cursore, e la guida non aveva niente da dire
        vo.advance(40)
        ask()
        vo.advance(0.02)
        XCTAssertEqual(vo.silencers.count, 1)
    }

    func testAnExpectedFocusThatNeverComes_doesNotLeaveTheGuideMute() {
        ask()
        gate.expectFocus("salto", mustMove: true)
        vo.advance(timing.focusWait + timing.quiet + 0.1)
        XCTAssertEqual(vo.sentinels.count, 1)
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
    }

    // MARK: - Una finestra della guida chiede silenzio

    func testStandingDown_freesTheWaitWithoutSilencingVoiceOver() {
        gate.focusMoved(to: shortName)
        ask()
        vo.advance(0.5)
        gate.standDown()            // «Esci dalla guida»: VoiceOver sta per leggere la domanda
        XCTAssertEqual(opened.count, 1, "il motore, in silenzio, non dice la frase")
        vo.advance(10)
        XCTAssertTrue(vo.posts.isEmpty, "nessuno zittisce VoiceOver (revisione del giro)")
        XCTAssertEqual(opened.count, 1)
    }

    // MARK: - Conferme perse, altre parlate, VoiceOver acceso o spento, attesa annullata

    func testALostSilencer_isRepeatedOnce_thenTheGuideGoesOn() {
        ask()
        vo.advance(timing.silencerTimeout + 0.02)
        XCTAssertEqual(vo.silencers.count, 2)
        vo.advance(timing.silencerTimeout + timing.duckRelease + 0.02)
        XCTAssertEqual(vo.silencers.count, 2, "non all'infinito")
        XCTAssertEqual(opened.count, 1)
    }

    func testASilencerInterrupted_isNotTakenForSilence() {
        ask()
        vo.advance(0.01)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: false)   // VoiceOver dice altro
        let interrupted = vo.now
        vo.advance(timing.settle + 0.02)
        XCTAssertEqual(vo.silencers.count, 2, "si riprova")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
        XCTAssertGreaterThan(opened[0], interrupted + timing.settle + timing.duckRelease)
    }

    func testASilencerAlwaysInterrupted_isNotRepeatedForever() {
        ask()
        for _ in 0..<60 {
            vo.advance(1)
            gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: false)
        }
        XCTAssertEqual(vo.silencers.count, timing.maxSilencers)
        XCTAssertEqual(opened.count, 1)
    }

    func testASentinelThatNeverComesBack_endsWithTheSilencer() {
        gate.courtesy = { .everything }
        ask()
        vo.advance(timing.longestListening - 0.1)
        XCTAssertEqual(vo.sentinels.count, 5)
        XCTAssertTrue(vo.silencers.isEmpty)
        vo.advance(timing.silencerTimeout)
        XCTAssertEqual(vo.silencers.count, 1, "prima di parlare si zittisce comunque: le voci non si sovrappongono")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testASentinelAlwaysInterrupted_doesNotLeaveTheGuideMute() {
        gate.courtesy = { .everything }
        gate.focusMoved(to: block)
        ask()
        func interruptFor(_ seconds: Int) {
            for _ in 0..<seconds {
                vo.advance(1)
                gate.announcementFinished(said: vo.sentinels.last?.text, ok: false)
            }
        }
        interruptFor(Int(timing.longestListening) - 2)
        XCTAssertTrue(vo.silencers.isEmpty, "può essere la persona che sfoglia le azioni, una dopo l'altra")
        interruptFor(12)
        XCTAssertFalse(vo.silencers.isEmpty, "ma non all'infinito; prima di parlare si zittisce comunque (revisione del giro)")
        XCTAssertEqual(opened.count, 1)
    }

    func testALongTextWithASlowVoice_isNotSilencedBeforeItsEnd() {
        // Quattrocento caratteri alla voce più lenta durano ottanta secondi: più di quanto si aspetta di solito.
        gate.courtesy = { .everything }
        let text = String(repeating: "Il mulino sta sulla riva. ", count: 16)
        gate.focusMoved(to: GuideEssentialSpeech(label: text, value: nil, traits: .staticText))
        ask()
        vo.advance(Double(text.count) / timing.slowestRate + 10)
        XCTAssertTrue(vo.silencers.isEmpty, "si sta ancora ascoltando")
        XCTAssertTrue(opened.isEmpty)
        vo.advance(40)
        XCTAssertFalse(vo.silencers.isEmpty, "prima di parlare si zittisce comunque")
        XCTAssertEqual(opened.count, 1, "la guida non resta muta per sempre")
    }

    func testAnOldSentinelReplacedByTheNewOne_isNotTakenForIt() {
        gate.courtesy = { .everything }
        gate.focusMoved(to: block)
        ask()
        vo.advance(timing.quiet + timing.sentinelTimeout + 0.1)
        XCTAssertEqual(vo.sentinels.count, 2, "la prima è ancora in coda: VoiceOver legge un testo lungo")
        XCTAssertNotEqual(vo.sentinels[0].text, vo.sentinels[1].text)
        gate.announcementFinished(said: vo.sentinels[0].text, ok: false)   // risulta interrotta appena parte la nuova (misurato)
        vo.advance(5)
        XCTAssertEqual(vo.sentinels.count, 2, "la nuova è in coda: non se ne mandano altre")
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.silencers.isEmpty)
    }

    func testASentinelInterruptedBySomethingElse_isSentAgain() {
        gate.courtesy = { .everything }
        ask()
        vo.advance(timing.quiet + 0.1)
        XCTAssertEqual(vo.sentinels.count, 1)
        gate.announcementFinished(said: vo.sentinels[0].text, ok: false)   // VoiceOver ha detto altro
        vo.advance(timing.quiet + 0.1)
        XCTAssertEqual(vo.sentinels.count, 2)
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
    }

    func testTheSentinelConfirmation_isNotTakenForTheSilencer() {
        XCTAssertFalse(GuideVoiceOverGateIOS.sentinelTexts.contains(GuideVoiceOverGateIOS.silencerText))
        ask()
        vo.advance(0.01)
        for text in GuideVoiceOverGateIOS.sentinelTexts { gate.announcementFinished(said: text, ok: true) }
        vo.advance(0.1)
        XCTAssertTrue(opened.isEmpty, "la conferma di un altro annuncio non apre")
    }

    func testWhenVoiceOverRetellsWhereItIs_itIsLeftToFinish() {
        // Misurato: dopo una rotazione VoiceOver dice l'orientamento e poi l'elemento, e il cursore si ripresenta (iPad) o no (iPhone); al
        // ritorno nell'app dice il nome dell'app e l'elemento, e il cursore si ripresenta. La guida gli tagliava l'orientamento, o il nome.
        for (event, landsAgain) in [("rotazione", true), ("rotazione", false), ("ritorno", true), ("ritorno", false)] {
            let before = (opened: opened.count, silencers: vo.silencers.count, sentinels: vo.sentinels.count, moves: moves)
            gate.focusMoved(to: longName)
            vo.advance(0.3)         // anche mentre VoiceOver dice ancora l'elemento
            ask()
            if event == "rotazione" { gate.interfaceTurned() } else { gate.appReturned() }
            vo.advance(1.1)
            if landsAgain { gate.focusMoved(to: shortName) }
            vo.advance(8)
            XCTAssertEqual(vo.silencers.count, before.silencers, "\(event): che cosa dica l'app non lo sa")
            XCTAssertGreaterThan(vo.sentinels.count, before.sentinels, "lo si lascia finire")
            XCTAssertEqual(moves, before.moves + 1, "\(event): il cursore che si ripresenta non è un gesto")
            confirmEnd()
            XCTAssertEqual(opened.count, before.opened + 1)
            // Finita quella parlata, si torna alla regola di sempre: col cursore fermo, e quando si sposta.
            gate.guideSpeechEnded()
            vo.advance(30)
            ask()
            vo.advance(0.05)
            XCTAssertEqual(vo.silencers.count, before.silencers + 1, "VoiceOver tace da un pezzo, e che cosa abbia detto non conta più")
            confirmSilence()
            gate.guideSpeechEnded()
            vo.advance(30)
            gate.focusMoved(to: shortName)
            ask()
            vo.advance(wait(shortName) + 0.05)
            XCTAssertEqual(vo.silencers.count, before.silencers + 2)
            confirmSilence()
        }
    }

    func testWhoMovesOnJustAfterComingBack_hasAlreadyMoved() {
        // Tornata nell'app, la persona va avanti subito: VoiceOver dice il nuovo elemento, e quello l'app lo conosce.
        gate.focusMoved(to: longName)
        vo.advance(20)
        ask()
        gate.appReturned()
        vo.advance(0.9)
        let before = moves
        gate.focusMoved(to: GuideEssentialSpeech(label: "", value: nil, traits: .staticText))    // un elemento del sistema (misurato sull'iPad)
        vo.advance(0.1)
        gate.focusMoved(to: longName)
        XCTAssertEqual(moves, before, "il cursore che si ripresenta")
        vo.advance(0.6)
        gate.focusMoved(to: shortName)
        XCTAssertEqual(moves, before + 1)
        vo.advance(wait(shortName) + 0.05)
        XCTAssertEqual(vo.silencers.count, 1, "basta il nome")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
        // Dopo una rotazione no: l'elemento può cambiare da sé (l'indicatore della pagina).
        gate.interfaceTurned()
        vo.advance(1.2)
        gate.focusMoved(to: shortName)
        vo.advance(0.5)
        gate.focusMoved(to: longName)
        XCTAssertEqual(moves, before + 1)
    }

    func testBeforeDeciding_theAppReadsItsStateAgain() {
        // Lo stato dell'app si rilegge ogni mezzo secondo: la persona che ha appena cambiato schermata sentirebbe l'inizio di una frase che
        // non vale più.
        gate.focusMoved(to: shortName)
        ask()
        vo.advance(wait(shortName) + 0.05)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        vo.advance(timing.duckRelease - 0.05)
        gate.refresh = { self.gate.cancel() }      // la frase che aspettava non c'è più
        vo.advance(1)
        XCTAssertTrue(opened.isEmpty)
        var reads = 0
        gate.refresh = {
            reads += 1
            if reads == 1 { self.gate.expectFocus("contenitore") }     // o il cursore sta per spostarsi
        }
        ask()
        vo.advance(timing.focusWait - 0.1)
        XCTAssertTrue(opened.isEmpty)
        XCTAssertEqual(vo.silencers.count, 1, "e non si zittisce nessuno")
    }

    func testARotation_isSaidBeforeTheSentinel() {
        ask()
        gate.interfaceTurned()
        vo.advance(timing.turnDelay - 0.02)
        XCTAssertTrue(vo.posts.isEmpty, "mandata prima che VoiceOver cominci, la sentinella lo darebbe per zitto")
        vo.advance(0.1)
        XCTAssertEqual(vo.sentinels.count, 1)
    }

    func testWhoIsTyping_isNotSpokenOver() {
        // VoiceOver dice i tasti, e di questo iOS non avvisa l'app: si sa solo che il testo cambia (revisione del giro).
        var isTyping = true
        gate.mustWait = { isTyping }
        gate.focusMoved(to: shortName)
        ask()
        let before = activities
        gate.personActed("scrittura")
        XCTAssertEqual([activities, moves], [before + 1, 2], "la guida, se parla, si ferma: è un gesto della persona")
        vo.advance(30)
        XCTAssertTrue(vo.posts.isEmpty)
        isTyping = false            // il campo si è chiuso, senza che il cursore si sposti
        vo.advance(2 * timing.quiet + 0.05)
        XCTAssertTrue(vo.silencers.isEmpty, "che cosa VoiceOver stia dicendo non si sa")
        XCTAssertEqual(vo.sentinels.count, 1)
        isTyping = true             // ricomincia
        vo.advance(timing.recheck + 0.05)
        confirmEnd()
        XCTAssertTrue(opened.isEmpty)
        isTyping = false
        gate.focusMoved(to: longName)
        vo.advance(wait(longName) + 0.05)
        XCTAssertEqual(vo.silencers.count, 1, "passata ad altro, si torna alla regola di sempre")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testATabActivated_isAGesture_andItsNameIsLeftToVoiceOver() {
        // Il cursore resta sulla scheda, e VoiceOver dice «selezionato» senza che iOS avvisi l'app: la guida ci parlava sopra, subito dopo la
        // frase che stava dicendo (revisione del giro).
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(6)
        gate.guideSpeechEnded()
        gate.personActed("scheda")
        ask()
        vo.advance(0.5)
        XCTAssertEqual(opened.count, 1)
        vo.advance(timing.quiet)
        XCTAssertEqual(vo.silencers.count, 1, "non lo si taglia")
        XCTAssertEqual(vo.sentinels.count, 1)
        confirmEnd()
        XCTAssertEqual(opened.count, 2)
    }

    func testWhoAsksWhileVoiceOverRetellsWhereItIs_isAnsweredAtOnce() {
        gate.focusMoved(to: longName)
        vo.advance(20)
        gate.appReturned()
        vo.advance(1)
        gate.focusMoved(to: longName)       // «ScaboPDF, Apri la guida di ScaboPDF…»: parole che l'app non sa
        vo.advance(0.5)
        gate.personAsked()
        ask()
        vo.advance(wait(longName) - 0.5 - 0.05)
        XCTAssertTrue(vo.posts.isEmpty, "il tempo del nome glielo si lascia")
        vo.advance(0.1)
        XCTAssertEqual(vo.silencers.count, 1, "«Ripeti»: la persona vuole la guida")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
        gate.guideSpeechEnded()
        vo.advance(20)
        ask()
        gate.appReturned()
        vo.advance(1.3)
        gate.personAsked()                  // anche se la guida aspettava già
        vo.advance(0.05)
        XCTAssertEqual(vo.silencers.count, 2)
        confirmSilence()
        gate.guideSpeechEnded()
        vo.advance(20)
        ask()
        gate.interfaceTurned()
        gate.personAsked()
        vo.advance(timing.turnDelay - 0.05)
        XCTAssertEqual(vo.silencers.count, 2, "dopo una rotazione VoiceOver deve ancora cominciare: zittirlo adesso sarebbe a vuoto")
    }

    func testAGestureAfterTheSilencer_saysItWasInVain() {
        gate.focusMoved(to: shortName)
        ask()
        vo.advance(0.3)
        gate.focusMoved(to: longName)
        XCTAssertFalse(wasSilenced, "VoiceOver stava ancora dicendo il nome")
        vo.advance(wait(longName) + 0.05)
        XCTAssertEqual(vo.silencers.count, 1)
        gate.expectFocus("contenitore")     // anche se il cursore arriva dopo, e la prima notifica è senza l'elemento
        vo.advance(0.4)
        gate.focusMoved(to: nil)
        gate.focusMoved(to: shortName)
        XCTAssertTrue(wasSilenced, "zittito, e la guida non ha fatto in tempo a parlare")
        vo.advance(0.5)
        gate.focusMoved(to: longName)
        XCTAssertFalse(wasSilenced, "si conta una volta")
        vo.advance(wait(longName) + 0.05)
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
        vo.advance(2)
        gate.focusMoved(to: shortName)
        XCTAssertFalse(wasSilenced, "la guida ha parlato")
    }

    func testAfterARepagination_theGuideAnswersAtOnce() {
        gate.focusMoved(to: shortName)
        vo.advance(30)
        gate.noteActivity("reimpaginazione")
        ask()
        vo.advance(timing.settle + 0.05)
        XCTAssertEqual(vo.silencers.count, 1, "VoiceOver non dice niente di nuovo")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
        let before = activities
        gate.noteActivity("reimpaginazione")    // un altro tocco su «Testo più grande», mentre la guida conferma il primo
        XCTAssertEqual(activities, before, "la conferma non si ferma (revisione del giro)")
        gate.guideSpeechEnded()
        ask()
        vo.advance(0.01)
        XCTAssertEqual(opened.count, 2, "e la frase dopo la segue subito: VoiceOver tace ancora")
    }

    func testWithVoiceOverOff_theGateIsAlwaysOpen() {
        vo.running = false
        ask()
        vo.advance(0.01)
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.posts.isEmpty, "nessun annuncio")
    }

    func testVoiceOverTurnedOff_whileWaiting_letsItSaySo_thenOpens() {
        gate.focusMoved(to: block)
        ask()
        vo.advance(0.5)
        vo.running = false
        gate.voiceOverChanged()
        vo.advance(timing.farewell - 0.1)
        XCTAssertTrue(opened.isEmpty, "VoiceOver dice ancora che si spegne")
        vo.advance(0.2)
        XCTAssertEqual(opened.count, 1)
        gate.guideSpeechEnded()
        ask()
        vo.advance(0.01)
        XCTAssertEqual(opened.count, 2, "poi il cancello è sempre aperto")
    }

    func testVoiceOverTurnedOn_isLeftToSaySo() {
        vo.running = false
        gate.voiceOverChanged()
        vo.advance(20)
        vo.running = true
        gate.voiceOverChanged()
        ask()
        vo.advance(3)
        XCTAssertTrue(vo.silencers.isEmpty, "dice di essere acceso, con parole che l'app non sa")
        XCTAssertEqual(vo.sentinels.count, 1)
        confirmEnd()
        XCTAssertEqual(opened.count, 1)
    }

    func testACancelledWait_neverOpens() {
        ask()
        vo.advance(0.01)
        gate.cancel()
        confirmSilence()
        vo.advance(5)
        XCTAssertTrue(opened.isEmpty)
        XCTAssertEqual(vo.silencers.count, 1)
    }

    // MARK: - A chi tocca la parola

    /// Lo stato dell'app con la persona nel lettore, su una nota, e con la finestra del segnalibro aperta.
    private func reader(_ container: GuideObservation.Container, isOnNote: Bool = false) -> GuideObservation {
        var state = GuideObservation()
        state.screen = .reader
        state.readerContainer = container
        state.readerFocusIsNote = isOnNote
        return state
    }
    private var onTheNote: GuideObservation { reader(.text, isOnNote: true) }
    private var bookmarkWindow: GuideObservation {
        var state = GuideObservation()
        state.screen = .modal("bookmarkEditor")
        return state
    }

    func testTheFloor() {
        var floor = GuideFloor(platform: .ipad)
        func courtesy(_ queue: String..., panel: Bool = false, at state: GuideObservation? = nil) -> GuideVoiceOverGateIOS.Courtesy {
            floor.courtesy(queue: queue, isReadingPanel: panel) { state ?? GuideObservation() }
        }
        XCTAssertEqual(courtesy("benvenuto.saluto"), .essential, "la persona ha chiesto la guida")
        speak("benvenuto.saluto", &floor)
        XCTAssertEqual(courtesy("home.importa.conferma"), .essential, "una conferma")
        speak("lettore.zeta.istruzione", &floor)
        for _ in 1...2 { floor.voiceOverSpoke(stopping: nil, cursorMoved: true, inTheText: true) }      // il primo è della finestra che si chiude
        XCTAssertEqual(courtesy("lettore.zeta.scorrimento"), .essential, "un errore spiegato")
        XCTAssertEqual(courtesy("lettore.segnalibro.finestra", at: bookmarkWindow), .essential, "un traguardo")
        XCTAssertEqual(courtesy("imprevisto.finestra_aperta"), .essential, "un imprevisto")
        XCTAssertEqual(courtesy("imprevisto.voiceover_acceso", "lettore.scorri.istruzione"), .everything,
                       "VoiceOver appena acceso dice di esserlo, poi dove si è: lo si lascia dire")
        XCTAssertEqual(courtesy("lettore.scorri.conferma", "lettore.contenitori"), .text, "il testo si ascolta")
        XCTAssertEqual(courtesy("lettore.nota.trovata", at: onTheNote), .text, "la nota si sente col suo suono")
        XCTAssertEqual(courtesy("lettore.nota.conferma"), .essential, "il suono è già passato")
        XCTAssertEqual(courtesy("lettore.zeta.istruzione"), .everything, "un'istruzione che torna")
        XCTAssertEqual(courtesy("lettore.zeta.promemoria"), .everything, "un promemoria")
        XCTAssertEqual(courtesy("lettore.nota.promemoria_azione", at: onTheNote), .everything)
        XCTAssertEqual(courtesy("home.importa.conferma", panel: true), .everything, "la persona legge il riquadro con VoiceOver")
        XCTAssertEqual(courtesy(), .everything)
    }

    /// Viene il turno della frase `clip`, e la guida la dice fino in fondo.
    private func speak(_ clip: String, _ floor: inout GuideFloor) {
        floor.tookItsTurn(clip)
        floor.guideSpoke(clip)
        floor.wasHeard(clip)
    }

    func testTheFloor_theLastWordsOfTheGuideDoNotFollowThePersonIntoTheirBook() {
        // Revisione del giro: chiusa la guida, chi apriva subito un suo libro si sentiva tagliare il paragrafo per un «Buona lettura».
        for (clip, isSaid) in [("fine.saluto", false), ("imprevisto.uscita", true), ("importa.errore", true)] {
            var floor = GuideFloor(platform: .ipad)
            speak("fine.riepilogo", &floor)
            func courtesy() -> GuideVoiceOverGateIOS.Courtesy { floor.courtesy(queue: [clip], isReadingPanel: false) { GuideObservation() } }
            floor.personAsked(closingWindow: true)
            floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
            XCTAssertEqual(courtesy(), .essential, "la finestra si è chiusa: si risponde subito")
            XCTAssertEqual(floor.sentence(for: clip, before: []) { GuideObservation() }, clip)
            floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
            XCTAssertEqual(courtesy(), .everything, "la persona è già altrove")
            XCTAssertEqual(floor.sentence(for: clip, before: []) { GuideObservation() } != nil, isSaid, "\(clip): il saluto da solo non serve più")
            for _ in 3...GuideFloor.movesToBeElsewhere { floor.voiceOverSpoke(stopping: nil, cursorMoved: true) }
            let isStillSaid = clip == "importa.errore"
            XCTAssertEqual(floor.sentence(for: clip, before: []) { GuideObservation() } != nil, isStillSaid, "\(clip): chi legge già altro sa di essere uscito")
            floor.personAsked(closingWindow: true)
            XCTAssertEqual(floor.sentence(for: clip, before: []) { GuideObservation() }, clip)
        }
    }

    func testTheFloor_whoIsExploring_isNotSilencedAtEveryStep() {
        // Chi esplora la barra dei comandi a un elemento ogni due secondi sentiva solo i nomi, e la guida intanto non parlava.
        var floor = GuideFloor(platform: .ipad)
        speak("lettore.zeta.istruzione", &floor)
        let clip = "lettore.zeta.conferma", bar = reader(.interface)
        func courtesy(_ clip: String = "lettore.zeta.conferma") -> GuideVoiceOverGateIOS.Courtesy {
            floor.courtesy(queue: [clip], isReadingPanel: false) { bar }
        }
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertEqual(courtesy(), .essential)
        floor.voiceOverSpoke(stopping: nil, cursorMoved: false, silencedFor: clip)
        XCTAssertEqual(courtesy(), .essential, "non è un gesto")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true, silencedFor: clip)
        XCTAssertEqual(courtesy(), .everything, "zittito a vuoto: la guida aspetta che la persona si fermi")
        XCTAssertEqual(courtesy("imprevisto.documento_chiuso"), .essential, "ma un fatto nuovo ha la sua precedenza")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertEqual(courtesy(), .everything)
        floor.personAsked()
        XCTAssertEqual(courtesy(), .essential, "«Ripeti»")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true, silencedFor: clip)
        speak(clip, &floor)
        XCTAssertEqual(courtesy(), .essential, "detta la frase, si ricomincia")
    }

    func testTheFloor_afterAGestureAndAfterARequest() {
        var floor = GuideFloor(platform: .iphone)
        let note = onTheNote
        func courtesy(_ clip: String) -> GuideVoiceOverGateIOS.Courtesy { floor.courtesy(queue: [clip], isReadingPanel: false) { note } }
        speak("lettore.nota.istruzione", &floor)
        floor.tookItsTurn("lettore.nota.trovata")
        floor.guideSpoke("lettore.nota.trovata")
        floor.voiceOverSpoke(stopping: "lettore.nota.trovata", cursorMoved: true)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .everything, "un gesto l'ha interrotta: torna quando VoiceOver ha finito")
        XCTAssertEqual(courtesy("lettore.nota.conferma"), .essential, "il passo intanto è fatto")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .everything, "un altro gesto, a guida zitta")
        speak("imprevisto.finestra_aperta", &floor)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .everything, "e un'altra frase detta nel mezzo non cambia niente")
        floor.personAsked()
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .essential, "«Ripeti»")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: false)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .essential, "una reimpaginazione non è un gesto")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .everything, "un gesto dopo la richiesta: la parola torna alla persona")
        floor.personAsked()
        floor.voiceOverSpoke(stopping: "lettore.nota.trovata", cursorMoved: false)
        XCTAssertEqual(courtesy("lettore.nota.promemoria_azione"), .everything)
        speak("lettore.nota.trovata", &floor)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .text, "ridetta, non è più una frase interrotta")
    }

    func testTheFloor_anAnswerInterruptedOnce_hasItsPrecedenceTheNextTime() {
        // Conferme, errori spiegati e imprevisti interrotti non tornano: la volta dopo rispondono a un fatto nuovo (revisione del giro:
        // la seconda spiegazione dello stesso errore aspettava tutto il paragrafo, 28 secondi invece di 4).
        var floor = answered(GuideFloor(platform: .ipad))
        let text = reader(.text)
        speak("lettore.zeta.istruzione", &floor)
        for clip in ["lettore.zeta.scorrimento", "lettore.ritorno.conferma", "imprevisto.finestra_aperta", "imprevisto.altra_scheda"] {
            floor.guideSpoke(clip)
            floor.voiceOverSpoke(stopping: clip, cursorMoved: true, inTheText: true)
            floor.voiceOverSpoke(stopping: nil, cursorMoved: true, inTheText: true)
            XCTAssertEqual(floor.courtesy(queue: [clip], isReadingPanel: false) { text }, .essential, clip)
        }
        floor.voiceOverSpoke(stopping: "lettore.scorri.conferma", cursorMoved: true)
        XCTAssertEqual(floor.courtesy(queue: ["lettore.scorri.conferma"], isReadingPanel: false) { GuideObservation() }, .text)
    }

    func testTheFloor_aClosingWindowMovesTheCursorOnce_withoutTakingBackTheRequest() {
        var floor = GuideFloor(platform: .ipad)
        func courtesy() -> GuideVoiceOverGateIOS.Courtesy {
            floor.courtesy(queue: ["lettore.zeta.istruzione"], isReadingPanel: false) { GuideObservation() }
        }
        // L'avvio della guida chiude una finestra, e così «Continua la guida».
        for _ in 1...2 {
            XCTAssertEqual(courtesy(), .essential)
            floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
            XCTAssertEqual(courtesy(), .essential, "il cursore torna nella schermata di prima")
            floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
            XCTAssertEqual(courtesy(), .everything, "poi la persona si muove")
            floor.personAsked(closingWindow: true)
        }
        floor.personAsked()
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertEqual(courtesy(), .everything, "«Ripeti» non chiude finestre")
    }

    // MARK: - Le frasi che non valgono più

    func testInTheBookmarkWindow_theSentencesThatAskForItGiveWayToItsOwn() {
        // «Torna al testo con lo scrub», nella finestra del segnalibro, vuol dire Annulla: chi obbediva perdeva il segnalibro (revisione del
        // giro). Vale comunque l'istruzione sia rimasta in coda: mai detta, fermata col tocco magico, interrotta.
        let floor = GuideFloor(platform: .ipad)
        let window = bookmarkWindow
        func said(_ clip: String, before queue: String...) -> String? { floor.sentence(for: clip, before: queue) { window } }
        XCTAssertNil(said("lettore.segnalibro.istruzione", before: "lettore.segnalibro.finestra"), "la frase della finestra è già in coda")
        XCTAssertEqual(said("lettore.segnalibro.istruzione"), "lettore.segnalibro.finestra")
        XCTAssertEqual(said("lettore.segnalibro.promemoria"), "lettore.segnalibro.finestra", "il promemoria di chi è già lì")
        XCTAssertNil(answered(floor).sentence(for: "lettore.segnalibro.annullato", before: []) { window }, "l'ha già riaperta")
        XCTAssertEqual(said("lettore.segnalibro.annullato"), "lettore.segnalibro.finestra", "ma se chiede, la guida non tace")
        XCTAssertEqual(said("lettore.segnalibro.finestra"), "lettore.segnalibro.finestra")
        XCTAssertEqual(said("imprevisto.voiceover_acceso", before: "lettore.segnalibro.finestra"), "imprevisto.voiceover_acceso")
        XCTAssertEqual(said("lettore.segnalibro.conferma"), "lettore.segnalibro.conferma")
        func courtesy(_ queue: String...) -> GuideVoiceOverGateIOS.Courtesy { answered(floor).courtesy(queue: queue, isReadingPanel: false) { window } }
        XCTAssertEqual(courtesy("lettore.segnalibro.istruzione", "lettore.segnalibro.finestra"), .essential, "conta la frase che si dirà davvero")
        XCTAssertEqual(courtesy("lettore.segnalibro.promemoria"), .everything, "ma un promemoria resta un promemoria")
    }

    /// La stessa regola, dopo la prima frase e il primo spostamento: la persona non ha più niente da chiedere.
    private func answered(_ floor: GuideFloor) -> GuideFloor {
        var floor = floor
        floor.tookItsTurn("benvenuto.saluto", saying: "benvenuto.saluto")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        return floor
    }

    func testInTheFilePicker_theGuideAsksToCloseIt() {
        let floor = GuideFloor(platform: .iphone)
        var picker = GuideObservation()
        picker.screen = .modal("documentPicker")
        for clip in ["home.importa.istruzione", "home.importa.promemoria", "home.importa.aiuto"] {
            XCTAssertEqual(floor.sentence(for: clip, before: []) { picker }, "home.importa.aperto", clip)
        }
    }

    func testOnTheNote_whoHasNotHeardTheInstructionToTheEnd_hearsIt() {
        // L'istruzione spiega il suono che annuncia le note: chi si muove un attimo dopo il suo inizio, o comincia il passo già sulla nota,
        // non la deve perdere (revisione del giro). Sentita per intero, non si ridice.
        var floor = GuideFloor(platform: .ipad)
        let note = onTheNote
        func said(_ clip: String, before queue: String...) -> String? { floor.sentence(for: clip, before: queue) { note } }
        XCTAssertEqual(said("lettore.nota.istruzione", before: "lettore.nota.trovata"), "lettore.nota.istruzione", "mai cominciata")
        floor.tookItsTurn("lettore.nota.istruzione")
        floor.guideSpoke("lettore.nota.istruzione")
        floor.voiceOverSpoke(stopping: "lettore.nota.istruzione", cursorMoved: true)
        XCTAssertEqual(said("lettore.nota.istruzione", before: "lettore.nota.trovata"), "lettore.nota.istruzione", "interrotta")
        XCTAssertEqual(floor.courtesy(queue: ["lettore.nota.istruzione", "lettore.nota.trovata"], isReadingPanel: false) { note }, .everything)
        speak("lettore.nota.istruzione", &floor)
        XCTAssertNil(said("lettore.nota.istruzione", before: "lettore.nota.trovata"), "«Ripeti», e subito il dito sulla nota")
        XCTAssertEqual(floor.courtesy(queue: ["lettore.nota.istruzione", "lettore.nota.trovata"], isReadingPanel: false) { note }, .text)
        XCTAssertEqual(said("lettore.nota.promemoria"), "lettore.nota.promemoria_azione", "chi è sulla nota non la deve più cercare")
    }

    func testBeyondTheNote_theGuideDoesNotSayItIsOne() {
        // «Questa è una nota», detto su un paragrafo, è falso, e l'azione che chiede lì non c'è (revisione del giro).
        var floor = GuideFloor(platform: .ipad)
        speak("lettore.nota.istruzione", &floor)
        let note = onTheNote, paragraph = GuideObservation()
        func isBack(_ state: GuideObservation, isIdle: Bool = true, step: String = "lettore.nota") -> Bool {
            floor.isBackAtMilestone(of: step, isIdle: isIdle) { state }
        }
        XCTAssertFalse(isBack(note), "la prima volta la frase la dà il motore")
        XCTAssertFalse(isBack(paragraph))
        func said(_ clip: String, _ state: GuideObservation) -> String? { floor.sentence(for: clip, before: []) { state } }
        XCTAssertNil(said("lettore.nota.trovata", paragraph), "la persona ci è solo passata")
        XCTAssertTrue(floor.isOfAMilestone("lettore.nota.trovata"), "e non torna in coda")
        floor.tookItsTurn("lettore.nota.trovata")
        XCTAssertEqual(said("lettore.nota.trovata", paragraph), "lettore.nota.istruzione", "«Ripeti»: adesso serve l'istruzione")
        XCTAssertEqual(said("lettore.nota.promemoria_azione", paragraph), "lettore.nota.promemoria")
        XCTAssertEqual(said("lettore.nota.trovata", note), "lettore.nota.trovata")
        floor.voiceOverSpoke(stopping: "lettore.nota.trovata", cursorMoved: true)
        XCTAssertFalse(isBack(note, isIdle: false), "la guida ha già altro da dire")
        XCTAssertFalse(isBack(paragraph))
        XCTAssertFalse(isBack(paragraph), "e intanto la persona se n'è andata")
        XCTAssertEqual(said("lettore.nota.trovata", paragraph), "lettore.nota.istruzione", "chi aveva chiesto l'istruzione la sente")
        XCTAssertFalse(isBack(note, isIdle: false))
        XCTAssertTrue(isBack(note), "tornata sulla nota: la frase si dice, appena la guida tace")
        XCTAssertEqual(floor.courtesy(queue: ["lettore.nota.trovata"], isReadingPanel: false) { note }, .text, "ed è una risposta")
        XCTAssertNil(said("lettore.nota.trovata", paragraph), "se la supera di nuovo non si ridice l'istruzione")
        XCTAssertFalse(isBack(note), "una volta")
        speak("lettore.nota.trovata", &floor)
        XCTAssertFalse(isBack(paragraph))
        XCTAssertFalse(isBack(note), "sentita per intero, non si ripete a ogni nota")
        XCTAssertFalse(isBack(note, step: "lettore.uscita"))
    }

    func testTheInstructionSaidInPlaceOfTheSentenceOfTheNote_isSaidOnce_andComesBackIfInterrupted() {
        var floor = GuideFloor(platform: .ipad)
        let trovata = "lettore.nota.trovata", istruzione = "lettore.nota.istruzione"
        func said(_ clip: String) -> String? { floor.sentence(for: clip, before: []) { GuideObservation() } }
        floor.instructionIsDue(queue: [istruzione, trovata])    // «Continua la guida», con le due frasi in coda
        floor.tookItsTurn(istruzione)
        floor.guideSpoke(istruzione)
        XCTAssertNil(said(trovata), "l'istruzione si è appena detta")
        floor.tookItsTurn(trovata)
        XCTAssertEqual(said(trovata), istruzione, "«Ripeti»")
        floor.tookItsTurn(trovata)
        floor.guideSpoke(istruzione)
        floor.voiceOverSpoke(stopping: istruzione, cursorMoved: true)
        XCTAssertEqual(said(trovata), istruzione, "interrotta, torna una volta")
        XCTAssertEqual(floor.courtesy(queue: [trovata], isReadingPanel: false) { GuideObservation() }, .everything)
    }

    func testWhoAsksWhileTheSentenceOfTheNoteIsStillWaiting_hearsTheInstruction() {
        // La persona supera la nota, e prima che venga il turno della sua frase chiede di ripetere: non deve restare senza risposta.
        var floor = GuideFloor(platform: .ipad)
        speak("lettore.nota.istruzione", &floor)
        let note = onTheNote, paragraph = GuideObservation()
        floor.instructionIsDue(queue: [])
        XCTAssertNil(floor.sentence(for: "lettore.nota.trovata", before: []) { paragraph }, "la nota non si è ancora vista")
        floor.instructionIsDue(queue: ["lettore.nota.trovata"])
        XCTAssertEqual(floor.sentence(for: "lettore.nota.trovata", before: []) { paragraph }, "lettore.nota.istruzione")
        XCTAssertEqual(floor.sentence(for: "lettore.nota.trovata", before: []) { note }, "lettore.nota.trovata")
    }

    func testInTheCommands_theSentenceOfTheNoteIsForWhoAsks() {
        // «Ripeti» sta fra i comandi: chi va a premerlo dalla nota vuole risentire che cosa fare lì. Ma «Questa è una nota», detto da sé fra i
        // comandi, è falso: si dice quando la persona torna nel testo, che la ritrova sulla nota (revisione del giro).
        var floor = GuideFloor(platform: .ipad)
        speak("lettore.nota.istruzione", &floor)
        let bar = reader(.interface, isOnNote: true), trovata = "lettore.nota.trovata"
        func said(_ clip: String) -> String? { floor.sentence(for: clip, before: []) { bar } }
        func isBack(_ state: GuideObservation) -> Bool { floor.isBackAtMilestone(of: "lettore.nota", isIdle: true) { state } }
        XCTAssertFalse(isBack(onTheNote))
        floor.tookItsTurn(trovata)
        floor.guideSpoke(trovata)
        floor.voiceOverSpoke(stopping: trovata, cursorMoved: true)     // lo scrub la interrompe
        XCTAssertFalse(isBack(bar))
        XCTAssertNil(said(trovata))
        XCTAssertEqual(said("lettore.nota.promemoria_azione"), "lettore.nota.promemoria_azione", "dice lui dove: «sulla nota»")
        XCTAssertEqual(said("lettore.nota.istruzione"), "lettore.nota.istruzione")
        floor.personAsked()
        XCTAssertEqual(said(trovata), trovata, "«Ripeti»")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertEqual(said(trovata), trovata, "anche se intanto la persona si è spostata")
        floor.tookItsTurn(trovata)
        XCTAssertTrue(isBack(onTheNote), "tornata nel testo")
    }

    func testAfterASecondThought_theScrubIsConfirmedWhereThePersonIs() {
        // Due scrub di seguito: «Ora sei nella barra dei comandi», ventiquattro secondi, a chi è di nuovo nel testo (revisione del giro).
        let floor = answered(GuideFloor(platform: .iphone))
        let zeta = "lettore.zeta.conferma", ritorno = "lettore.ritorno.conferma"
        func said(_ clip: String, _ state: GuideObservation) -> String? { floor.sentence(for: clip, before: []) { state } }
        XCTAssertEqual(said(zeta, reader(.interface)), zeta)
        XCTAssertEqual(said(zeta, reader(.text)), ritorno)
        XCTAssertEqual(said(ritorno, reader(.text)), ritorno)
        XCTAssertNil(said(ritorno, reader(.interface)), "è fra i comandi: la frase dopo parla di loro")
        XCTAssertEqual(said(zeta, reader(.other)), zeta)
        for clip in [zeta, ritorno] { XCTAssertNil(said(clip, GuideObservation()), "il documento si è chiuso") }
        XCTAssertEqual(floor.courtesy(queue: [zeta], isReadingPanel: false) { self.reader(.text) }, .essential, "è la risposta al secondo scrub")
    }

    func testTheBookmarkInstruction_forWhoIsAlreadyInTheText() {
        // L'istruzione comincia con «torna al testo con lo scrub»: chi lo fa subito la interrompe, e risentirla nel testo lo rimanda ai comandi.
        var floor = GuideFloor(platform: .ipad)
        let istruzione = "lettore.segnalibro.istruzione", promemoria = "lettore.segnalibro.promemoria", finestra = "lettore.segnalibro.finestra"
        func said(_ clip: String, before queue: String..., at state: GuideObservation) -> String? {
            floor.sentence(for: clip, before: queue) { state }
        }
        XCTAssertEqual(said(istruzione, at: reader(.text)), istruzione, "la prima volta dice di che cosa si parla")
        floor.tookItsTurn(istruzione)
        floor.guideSpoke(istruzione)
        floor.voiceOverSpoke(stopping: istruzione, cursorMoved: true)
        XCTAssertEqual(said(istruzione, at: reader(.text)), promemoria)
        XCTAssertEqual(said(istruzione, at: reader(.interface)), istruzione)
        XCTAssertEqual(said(istruzione, at: bookmarkWindow), finestra)
        floor.isWithVoiceOver = false
        XCTAssertEqual(said(istruzione, at: reader(.text)), istruzione, "senza VoiceOver non parla di scrub")
        floor.isWithVoiceOver = true
        // La finestra chiusa senza salvare: lo dice la spiegazione dell'errore, che aspetta già (revisione del giro: prima arrivava
        // l'istruzione, e la spiegazione dopo ventiquattro secondi).
        floor.tookItsTurn(finestra)
        XCTAssertNil(said(finestra, before: "lettore.segnalibro.annullato", at: reader(.text)))
        XCTAssertEqual(said(finestra, at: reader(.text)), promemoria)
        XCTAssertEqual(said(finestra, at: reader(.interface)), istruzione)
    }

    func testAMistakeMadeDuringTheInstruction_isExplainedFirst_andTheInstructionComesBackIfThatIsInterruptedToo() throws {
        // Chi sbagliava mentre la guida spiegava lo scrub risentiva tutta la spiegazione, e solo dopo «quello era uno scorrimento»: 40 secondi
        // dopo, misurati con VoiceOver vero (revisione del giro).
        for (istruzione, errore) in [("lettore.zeta.istruzione", "lettore.zeta.scorrimento"), ("lettore.segnalibro.istruzione", "lettore.segnalibro.annullato")] {
            let mistake = try XCTUnwrap(GuideFlows.steps(for: .ipad).flatMap(\.mistakes).first { $0.clip == errore })
            for isInterrupted in [true, false] {
                var floor = answered(GuideFloor(platform: .ipad))
                let state = reader(istruzione.contains("zeta") ? .text : .interface), window = bookmarkWindow
                func said(_ clip: String, before queue: String...) -> String? { floor.sentence(for: clip, before: queue) { state } }
                /// La persona si muove nel testo, o chiude la finestra senza salvare.
                func err(stopping clip: String?) {
                    floor.voiceOverSpoke(stopping: clip, cursorMoved: true, inTheText: true)
                    for s in [window, state] { _ = floor.isBackAtMilestone(of: "lettore.segnalibro", isIdle: false) { s } }
                }
                XCTAssertEqual(said(istruzione, before: errore), istruzione, "mai cominciata")
                floor.tookItsTurn(istruzione, saying: istruzione)
                floor.guideSpoke(istruzione)
                err(stopping: istruzione)
                XCTAssertEqual(said(istruzione, before: errore), errore)
                XCTAssertEqual(floor.courtesy(queue: [istruzione, errore], isReadingPanel: false) { state }, .essential, "è una risposta")
                XCTAssertEqual(said(istruzione), istruzione, "interrotta senza sbagliare, torna")
                floor.tookItsTurn(istruzione, saying: errore)
                floor.guideSpoke(errore)
                if isInterrupted { floor.voiceOverSpoke(stopping: errore, cursorMoved: true) } else { floor.wasHeard(errore) }
                XCTAssertEqual(said(errore), isInterrupted ? istruzione : nil)
                if isInterrupted { XCTAssertEqual(floor.courtesy(queue: [errore], isReadingPanel: false) { state }, .everything, "un'istruzione che torna") }
                floor.tookItsTurn(errore, saying: said(errore))
                // La volta dopo si spiega di nuovo, quando il motore dice che il riposo è passato; e nel passo al più due volte (22 dicembre 2026).
                err(stopping: nil)
                XCTAssertNil(said(errore), "nel riposo: è già detta")
                XCTAssertEqual(said(istruzione, before: errore), istruzione, "e non passa davanti")
                floor.mistakeHappened(mistake)
                XCTAssertEqual(said(errore), errore, "passato il riposo")
                floor.tookItsTurn(errore, saying: errore)
                floor.guideSpoke(errore)
                floor.wasHeard(errore)
                err(stopping: nil)
                floor.mistakeHappened(mistake)
                XCTAssertNil(said(errore), "due volte")
            }
        }
    }

    /// La spiegazione si è detta al posto dell'istruzione, e la sua voce è ancora in coda quando la persona sbaglia di nuovo, passato il riposo:
    /// quella voce adesso è del secondo errore, e al suo turno lo si spiega. Prima lo scambio restava, e la spiegazione dovuta andava persa
    /// (28 dicembre 2026; la prova è del 29: senza, la cura la vedeva solo lo strumento di laboratorio).
    func testASecondMistake_whileTheFirstVoiceIsStillInTheQueue_isExplained() throws {
        let errore = "lettore.zeta.scorrimento", istruzione = "lettore.zeta.istruzione", text = reader(.text)
        let mistake = try XCTUnwrap(GuideFlows.steps(for: .ipad).flatMap(\.mistakes).first { $0.clip == errore })
        var floor = answered(GuideFloor(platform: .ipad))
        floor.tookItsTurn(istruzione, saying: istruzione)
        floor.guideSpoke(istruzione)
        floor.voiceOverSpoke(stopping: istruzione, cursorMoved: true, inTheText: true)
        XCTAssertEqual(floor.sentence(for: istruzione, before: [errore]) { text }, errore)
        floor.tookItsTurn(istruzione, saying: errore)
        floor.guideSpoke(errore)
        floor.wasHeard(errore)
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true, inTheText: true)
        XCTAssertNil(floor.sentence(for: errore, before: []) { text }, "nel riposo: è già detta")
        floor.mistakeHappened(mistake)
        XCTAssertEqual(floor.sentence(for: errore, before: []) { text }, errore)
    }

    func testWhatHappenedBeforeTheInstruction_wasNotAMistake() {
        // Un elemento avanti prima che lo scrub si chieda, o il cursore che si posa da sé sul documento riaperto: «quello era uno scorrimento»
        // rimproverava chi non aveva fatto niente (revisione del giro).
        var floor = GuideFloor(platform: .iphone)
        let text = reader(.text), errore = "lettore.zeta.scorrimento", istruzione = "lettore.zeta.istruzione"
        func said() -> String? { floor.sentence(for: errore, before: []) { text } }
        func begin(_ clip: String) {
            floor.tookItsTurn(clip, saying: clip)
            floor.guideSpoke(clip)
        }
        begin("benvenuto.saluto")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        begin("lettore.contenitori")
        floor.voiceOverSpoke(stopping: "lettore.contenitori", cursorMoved: true, inTheText: true)
        XCTAssertNil(said(), "che cosa fare la guida non l'ha ancora detto")
        begin(istruzione)
        floor.voiceOverSpoke(stopping: istruzione, cursorMoved: false, inTheText: true)
        XCTAssertNil(said(), "una rotazione")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true)
        XCTAssertNil(said(), "il cursore è nella domanda d'uscita")
        floor.personAsked(closingWindow: true)
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true, inTheText: true)
        XCTAssertNil(said(), "«Continua la guida»: il cursore torna nel testo da sé")
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true, inTheText: true)
        XCTAssertEqual(said(), errore, "adesso sì")
        begin(istruzione)
        XCTAssertNil(said(), "l'istruzione, detta dopo, spiega già come si fa")
        // Della finestra del segnalibro l'errore è chiuderla, non muoversi.
        begin("lettore.segnalibro.istruzione")
        floor.voiceOverSpoke(stopping: "lettore.segnalibro.istruzione", cursorMoved: true)
        func annullato() -> String? { floor.sentence(for: "lettore.segnalibro.annullato", before: []) { text } }
        XCTAssertNil(annullato())
        for state in [bookmarkWindow, text] { _ = floor.isBackAtMilestone(of: "lettore.segnalibro", isIdle: true) { state } }
        XCTAssertEqual(annullato(), "lettore.segnalibro.annullato")
        floor.guideSpoke("lettore.segnalibro.annullato")
        XCTAssertEqual(annullato(), "lettore.segnalibro.annullato", "fermata da una pausa, si ridice")
        floor.wasHeard("lettore.segnalibro.annullato")
        XCTAssertNil(annullato())
    }

    func testAnInterruptedInstruction_comesBackOnce() {
        // Decisione del maintainer. Chi si muoveva mentre la guida parlava, e superava la nota, la risentiva fino a tre volte (revisione del giro).
        var floor = answered(GuideFloor(platform: .ipad))
        let trovata = "lettore.nota.trovata", istruzione = "lettore.nota.istruzione", paragraph = reader(.text)
        func said(_ clip: String) -> String? { floor.sentence(for: clip, before: []) { paragraph } }
        func begin(_ clip: String, saying: String) {
            floor.tookItsTurn(clip, saying: saying)
            floor.guideSpoke(saying)
            floor.voiceOverSpoke(stopping: saying, cursorMoved: true)
        }
        begin(istruzione, saying: istruzione)
        XCTAssertEqual(said(trovata), istruzione, "al posto di quella della nota, già superata")
        begin(istruzione, saying: istruzione)       // il motore la rimette in coda una volta
        XCTAssertNil(said(trovata))
        begin(trovata, saying: trovata)             // di nuovo sulla nota, e via
        XCTAssertNil(said(trovata), "è già tornata")
        floor.personAsked()
        XCTAssertEqual(said(trovata), istruzione, "«Ripeti»")
        begin(trovata, saying: istruzione)
        XCTAssertEqual(said(trovata), istruzione, "e chi l'ha chiesta e la interrompe la risente una volta")
        begin(trovata, saying: istruzione)
        XCTAssertNil(said(trovata))
    }

    func testAnExplanationStoppedByAPause_isSaidAgain_notTheInstruction() {
        var floor = answered(GuideFloor(platform: .ipad))
        let text = reader(.text), errore = "lettore.zeta.scorrimento", istruzione = "lettore.zeta.istruzione"
        func said() -> String? { floor.sentence(for: istruzione, before: [errore]) { text } }
        floor.tookItsTurn(istruzione, saying: istruzione)
        floor.guideSpoke(istruzione)
        floor.voiceOverSpoke(stopping: istruzione, cursorMoved: true, inTheText: true)
        floor.tookItsTurn(istruzione, saying: errore)
        floor.guideSpoke(errore)
        floor.wasStopped(errore)
        XCTAssertEqual(said(), errore, "il tocco magico, o l'uscita dall'app: la frase resta in coda")
        floor.tookItsTurn(istruzione, saying: errore)
        floor.guideSpoke(errore)
        floor.voiceOverSpoke(stopping: errore, cursorMoved: false, inTheText: true)
        floor.wasStopped(errore)
        floor.voiceOverSpoke(stopping: nil, cursorMoved: true, inTheText: true)
        XCTAssertEqual(said(), istruzione, "un gesto: torna l'istruzione")
    }

    func testWhoAsks_whenNothingInTheQueueHolds_isOwedAnAnswer() {
        var floor = answered(GuideFloor(platform: .ipad))
        XCTAssertFalse(floor.owesAnAnswer)
        floor.tookItsTurn("lettore.segnalibro.finestra", saying: nil)
        XCTAssertFalse(floor.owesAnAnswer, "nessuno ha chiesto")
        floor.personAsked()
        floor.tookItsTurn("lettore.segnalibro.finestra", saying: nil)
        floor.tookItsTurn("lettore.segnalibro.annullato", saying: nil)
        XCTAssertTrue(floor.owesAnAnswer, "in coda c'era solo ciò che non valeva più")
        floor.personAsked()
        XCTAssertFalse(floor.owesAnAnswer)
        floor.tookItsTurn("lettore.segnalibro.finestra", saying: nil)
        floor.tookItsTurn("lettore.segnalibro.istruzione", saying: "lettore.segnalibro.istruzione")
        XCTAssertFalse(floor.owesAnAnswer, "ha risposto la frase dopo")
    }

    func testAnotherScrub_isANewFact() {
        // Zittito VoiceOver a vuoto per confermare uno scrub, la guida non lo zittisce di nuovo: ma un altro scrub è un fatto nuovo.
        for (clip, after) in [("lettore.zeta.conferma", GuideVoiceOverGateIOS.Courtesy.essential), ("imprevisto.documento_chiuso", .everything)] {
            var floor = answered(GuideFloor(platform: .ipad))
            let bar = reader(.interface)
            func courtesy() -> GuideVoiceOverGateIOS.Courtesy { floor.courtesy(queue: [clip], isReadingPanel: false) { bar } }
            floor.voiceOverSpoke(stopping: nil, cursorMoved: true, silencedFor: clip)
            XCTAssertEqual(courtesy(), .everything, clip)
            floor.containerChanged()
            XCTAssertEqual(courtesy(), after, clip)
        }
    }

    /// La voce dice la frase che le si indica, o niente, e il motore passa alla prossima.
    func testTheSpeaker_saysWhatItIsToldInstead() throws {
        final class Silent: GuideSpeaker {
            var played: [String] = []
            var isPlaying: Bool { false }
            func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) { played.append(clip.clipId); finished(true) }
            func stop() {}
        }
        let copione = try Copione.bundled()
        let variant = GuideVariant(platform: .ipad, voiceOver: true)
        func clip(_ id: String) throws -> ResolvedClip { try XCTUnwrap(copione.resolve(id, for: variant)) }
        let inner = Silent()
        let tap = GuideSpeakerTap(inner: inner)
        let other = try clip("lettore.nota.istruzione")
        var started: [String] = [], ended: [String] = [], skipped = 0, outcome: [Bool] = []
        tap.onStart = { started.append($0.clipId) }
        tap.onEnd = { clip, isComplete in ended.append("\(clip.clipId) \(isComplete)") }
        tap.onSkip = { skipped += 1 }
        tap.turn = {
            switch $0.clipId {
            case "lettore.segnalibro.istruzione.prima": return .skip(countsAsSaid: false)
            case "lettore.nota.trovata": return .say(other)
            default: return .say($0)
            }
        }
        for id in ["lettore.segnalibro.istruzione.prima", "lettore.nota.trovata", "lettore.segnalibro.finestra"] {
            tap.play(try clip(id)) { outcome.append($0) }
        }
        XCTAssertEqual(inner.played, ["lettore.nota.istruzione", "lettore.segnalibro.finestra"])
        XCTAssertEqual(started, inner.played)
        XCTAssertEqual(ended, inner.played.map { "\($0) true" })
        XCTAssertEqual(skipped, 1)
        XCTAssertEqual(outcome, [false, true, true], "lo scrub nominato in una frase non detta non conta come nominato")
    }
}

/// Le scelte alla fine della guida, sulle preferenze vere dell'app che ospita le prove (alla fine tornano com'erano).
@MainActor
final class GuideFinalChoicesTests: XCTestCase {

    /// Chi leggeva a +1 e con la guida ha provato fino a +3: uscendo ritrova +1, se non sceglie di tenere la dimensione nuova. Se dopo la
    /// guida l'ha cambiata da sé, resta la sua.
    func testTheTextSize_goesBackToWhatItWas() {
        let prefs = LibraryService.shared.prefs
        let keys = [PreferenceKeys.readingTextSizeOffset, PreferenceKeys.textSizeOnTrial, GuideCoordinator.Keys.completed]
        let before = keys.map { prefs.getItem($0) ?? "" }
        defer { for (key, value) in zip(keys, before) { prefs.setItem(key, value) } }

        let snapshot = GuideSnapshot(values: ["dimensioneTesto": "1", "dimensioneGuida": "3"])
        func size(leaving now: Int, _ choices: GuideFinalChoices) -> Int {
            tryTextSize(prefs, from: 1, to: 3)
            setStoredReadingTextSizeOffset(prefs, now)
            GuideCoordinator.shared.applyFinalChoices(choices, snapshot: snapshot)
            return getStoredReadingTextSizeOffset(prefs)
        }
        XCTAssertEqual(size(leaving: 3, .restoreAll), 1, "torna com'era")
        XCTAssertEqual(size(leaving: 3, GuideFinalChoices(keepDocument: false, keepTextSize: true)), 3, "scelta di tenerla")
        XCTAssertEqual(size(leaving: 2, .restoreAll), 2, "cambiata da chi legge dopo la guida")
    }

    /// Il tema «Testo grande» e la guida non si disfano a vicenda, nei due ordini: la guida rimette la dimensione che c'era quando l'ha fatta
    /// cambiare, e chi lascia il tema a metà guida ritrova quella di prima del tema.
    func testTheTextSize_andTheLargeTextTheme() throws {
        let prefs = LibraryService.shared.prefs, guide = GuideCoordinator.shared
        let keys = [PreferenceKeys.readingTextSizeOffset, PreferenceKeys.largeTextStart, PreferenceKeys.textSizeOnTrial, PreferenceKeys.readingPreset,
                    PreferenceKeys.appearanceSource, GuideCoordinator.Keys.completed]
        let before = keys.map { prefs.getItem($0) ?? "" }
        defer { for (key, value) in zip(keys, before) { prefs.setItem(key, value) } }
        let large = try XCTUnwrap(AppearanceOptions.all.first { $0.preset == .ipovisione }), other = AppearanceOptions.all[1]
        func start() {
            setStoredReadingTextSizeOffset(prefs, 0)
            for key in [PreferenceKeys.largeTextStart, PreferenceKeys.textSizeOnTrial] { prefs.setItem(key, "") }
        }
        func theGuideTries(from old: Int, to new: Int) {
            setStoredReadingTextSizeOffset(prefs, new)
            guide.noteTextSizeTried(from: old, to: new)
        }

        // La guida è a metà; la persona sceglie il tema; la guida riprende e le fa provare il tasto A.
        start()
        AppearanceOptions.apply(large, to: prefs, systemTextSize: .large)
        XCTAssertEqual(getStoredReadingTextSizeOffset(prefs), 4)
        theGuideTries(from: 4, to: 5)
        guide.applyFinalChoices(.restoreAll, snapshot: guide.snapshotForTesting)
        XCTAssertEqual(getStoredReadingTextSizeOffset(prefs), 4, "col tema «Testo grande» i libri restano grandi")

        // Il tema c'è già, la guida fa provare il tasto A, e prima della fine la persona sceglie un altro tema.
        start()
        AppearanceOptions.apply(large, to: prefs, systemTextSize: .large)
        theGuideTries(from: 4, to: 5)
        AppearanceOptions.apply(other, to: prefs, systemTextSize: .large)
        guide.applyFinalChoices(.restoreAll, snapshot: guide.snapshotForTesting)
        XCTAssertEqual(getStoredReadingTextSizeOffset(prefs), 0, "lasciato il tema, i libri tornano com'erano prima del tema")
    }
}
