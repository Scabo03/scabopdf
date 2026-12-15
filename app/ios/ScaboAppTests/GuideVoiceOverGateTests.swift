//
//  GuideVoiceOverGateTests.swift
//  ScaboAppTests — il CANCELLO DI VOICEOVER della guida (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026), provato con un VoiceOver finto e un orologio finto: quando la guida zittisce VoiceOver, quanto gli lascia dire, che
//  cosa fa un gesto nuovo della persona a ogni momento. La guida intera con una persona a caso sta in `GuideVoiceOverPlayTests`;
//  il comportamento di VoiceOver vero lo misurano le prove d'interfaccia (`GuideVoiceOverUITests`).
//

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
        var sentinels: [Post] { posts.filter { $0.text == GuideVoiceOverGateIOS.sentinelText } }
    }

    private var vo: FakeVoiceOver!
    private var gate: GuideVoiceOverGateIOS!
    private var opened: [TimeInterval] = []
    private var activities = 0
    private let timing = GuideVoiceOverGateIOS.Timing()

    override func setUp() {
        super.setUp()
        vo = FakeVoiceOver()
        gate = GuideVoiceOverGateIOS(timing: timing, environment: vo.environment)
        opened = []
        activities = 0
        gate.onActivity = { self.activities += 1 }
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
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: true)
        vo.advance(timing.duckRelease + 0.01)
    }

    /// Il margine dopo l'ultimo suono: il silenzio della voce e un quarto in più.
    private var margin: TimeInterval { max(timing.leastMargin, vo.silence * timing.silenceShare) }

    /// Dal cursore allo zittitore: la parte essenziale alla voce della persona, più il margine.
    private func wait(_ speech: GuideEssentialSpeech) -> TimeInterval { Double(speech.essential.count) / 20 + margin }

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
            XCTAssertEqual(vo.silencers[before].at, reached + Double(longName.essential.count) / rate + margin, accuracy: 0.02,
                           "a \(rate) caratteri al secondo")
            vo.advance(10)
        }
        XCTAssertEqual(margin, timing.leastMargin, accuracy: 1e-9, "a voce veloce il margine si accorcia, ma non sparisce")
    }

    func testWithoutAMeasure_theGuideFallsBackToACautiousEstimate() {
        let estimate = timing.estimatedLatency + Double(shortName.essential.count) / timing.estimatedRate
        for (delay, name) in [(0.03, "il sistema non sa dirla"), (nil, "la risposta non arriva")] as [(TimeInterval?, String)] {
            vo.length = { _ in nil }
            vo.measureDelay = delay
            let before = vo.silencers.count
            gate.focusMoved(to: shortName)
            let reached = vo.now
            ask()
            vo.advance(estimate - 0.05)
            XCTAssertEqual(vo.silencers.count, before, name)
            vo.advance(0.1)
            XCTAssertEqual(vo.silencers.count, before + 1, name)
            XCTAssertEqual(vo.silencers[before].at, reached + estimate, accuracy: 0.02, name)
            vo.advance(20)
        }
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

    func testWithVoiceOverSilent_theGuideSilencesAtOnce() {
        gate.focusMoved(to: shortName)
        vo.advance(30)
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.silencers.count, 1, "il nome è stato detto da un pezzo: nessuna misura, nessuna attesa")
        XCTAssertTrue(vo.measured.isEmpty)
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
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
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: false)   // la sentinella di prima non conta più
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
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + text * (1 + timing.textMargin) + margin, accuracy: 0.03,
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

    func testAFocusThatIsInPlaceWithoutItsNotification_isNotWaitedToTheEnd() {
        var current = false
        gate.isFocusCurrent = { current }
        ask()
        vo.advance(0.45)
        current = true
        vo.advance(0.1 + timing.unknownSpeech + 0.05)
        XCTAssertEqual(vo.silencers.count, 1, "meno della finestra intera")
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
        vo.advance(timing.sentinelTimeout * Double(timing.maxSentinels) + timing.silencerTimeout / 2)
        XCTAssertEqual(vo.sentinels.count, timing.maxSentinels)
        XCTAssertEqual(vo.silencers.count, 1, "prima di parlare si zittisce comunque: le voci non si sovrappongono")
        confirmSilence()
        XCTAssertEqual(opened.count, 1)
    }

    func testTheSentinelConfirmation_isNotTakenForTheSilencer() {
        XCTAssertNotEqual(GuideVoiceOverGateIOS.silencerText, GuideVoiceOverGateIOS.sentinelText)
        ask()
        vo.advance(0.01)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: true)
        vo.advance(0.1)
        XCTAssertTrue(opened.isEmpty, "la conferma di un altro annuncio non apre")
    }

    func testARotation_doesNotCutTheName() {
        gate.focusMoved(to: longName)
        let reached = vo.now
        ask()
        vo.advance(0.6)
        gate.noteActivity("orientamento", speaks: true)
        vo.advance(wait(longName) - 0.6 - 0.05)
        XCTAssertTrue(vo.silencers.isEmpty, "il nome lungo si dice intero (revisione del giro)")
        vo.advance(0.3)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wait(longName), accuracy: 0.05)
    }

    func testAfterARepagination_theGuideAnswersAtOnce() {
        gate.focusMoved(to: shortName)
        vo.advance(30)
        gate.noteActivity("reimpaginazione", speaks: false)
        ask()
        vo.advance(timing.settle + 0.01)
        XCTAssertEqual(vo.silencers.count, 1, "VoiceOver non dice niente di nuovo")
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

    func testTheFloor() {
        var floor = GuideFloor(platform: .ipad)
        func courtesy(_ queue: String..., panel: Bool = false) -> GuideVoiceOverGateIOS.Courtesy {
            floor.courtesy(queue: queue, isReadingPanel: panel)
        }
        XCTAssertEqual(courtesy("benvenuto.saluto"), .essential, "la persona ha chiesto la guida")
        floor.guideSpoke()
        XCTAssertEqual(courtesy("home.importa.conferma"), .essential, "una conferma")
        XCTAssertEqual(courtesy("lettore.zeta.scorrimento"), .essential, "un errore spiegato")
        XCTAssertEqual(courtesy("lettore.segnalibro.finestra"), .essential, "un traguardo")
        XCTAssertEqual(courtesy("imprevisto.finestra_aperta"), .essential, "un imprevisto")
        XCTAssertEqual(courtesy("imprevisto.voiceover_acceso", "lettore.scorri.istruzione"), .everything,
                       "VoiceOver appena acceso dice di esserlo, poi dove si è: lo si lascia dire")
        XCTAssertEqual(courtesy("lettore.scorri.conferma", "lettore.contenitori"), .text, "il testo si ascolta")
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .text, "la nota si sente col suo suono")
        XCTAssertEqual(courtesy("lettore.nota.conferma"), .essential, "il suono è già passato")
        XCTAssertEqual(courtesy("lettore.zeta.istruzione"), .everything, "un'istruzione che torna")
        XCTAssertEqual(courtesy("lettore.zeta.promemoria"), .everything, "un promemoria")
        XCTAssertEqual(courtesy("lettore.nota.promemoria_azione"), .everything)
        XCTAssertEqual(courtesy("home.importa.conferma", panel: true), .everything, "la persona legge il riquadro con VoiceOver")
        XCTAssertEqual(courtesy(), .everything)
    }

    func testTheFloor_afterAGestureAndAfterARequest() {
        var floor = GuideFloor(platform: .iphone)
        func courtesy(_ clip: String) -> GuideVoiceOverGateIOS.Courtesy { floor.courtesy(queue: [clip], isReadingPanel: false) }
        floor.guideSpoke()
        floor.personInterrupted("lettore.nota.trovata")
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .everything, "un gesto l'ha interrotta: torna quando VoiceOver ha finito")
        XCTAssertEqual(courtesy("lettore.nota.conferma"), .essential, "il passo intanto è fatto")
        floor.personInterrupted(nil)
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .everything, "un altro gesto, a guida zitta")
        floor.personAsked()
        XCTAssertEqual(courtesy("lettore.nota.trovata"), .essential, "«Ripeti»")
        floor.personInterrupted("lettore.nota.trovata")
        XCTAssertEqual(courtesy("lettore.nota.istruzione"), .everything)
    }

    func testTheFloor_anInstructionOvertakenByItsMilestone_isOutdated() {
        var floor = GuideFloor(platform: .ipad)
        floor.guideSpoke()
        XCTAssertTrue(floor.isOutdated("lettore.nota.istruzione", before: ["lettore.nota.trovata"]), "la persona è già sulla nota")
        XCTAssertTrue(floor.isOutdated("lettore.segnalibro.istruzione", before: ["lettore.segnalibro.finestra"]))
        XCTAssertFalse(floor.isOutdated("lettore.nota.istruzione", before: []), "senza traguardo torna una volta")
        XCTAssertFalse(floor.isOutdated("lettore.zeta.istruzione", before: ["lettore.zeta.scorrimento"]),
                       "un errore spiegato non sostituisce l'istruzione, che spiega il gesto per intero")
        XCTAssertFalse(floor.isOutdated("lettore.nota.trovata", before: ["lettore.nota.trovata"]))
        XCTAssertFalse(floor.isOutdated("imprevisto.voiceover_acceso", before: ["lettore.segnalibro.finestra"]),
                       "VoiceOver acceso con la finestra aperta: l'avviso si dice")
        XCTAssertEqual(floor.courtesy(queue: ["lettore.nota.istruzione", "lettore.nota.trovata"], isReadingPanel: false), .text,
                       "conta la frase che si dirà davvero")
        XCTAssertEqual(floor.courtesy(queue: ["lettore.segnalibro.istruzione", "lettore.segnalibro.finestra"], isReadingPanel: false),
                       .essential)
    }

    /// La voce salta la frase superata senza dirla, e il motore passa alla prossima.
    func testTheSpeaker_skipsAnOutdatedSentence() throws {
        final class Silent: GuideSpeaker {
            var played: [String] = []
            var isPlaying: Bool { false }
            func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) { played.append(clip.clipId) }
            func stop() {}
        }
        let copione = try Copione.bundled()
        let variant = GuideVariant(platform: .ipad, voiceOver: true)
        let inner = Silent()
        let tap = GuideSpeakerTap(inner: inner)
        var started = 0, ended = 0, outcome: [Bool] = []
        tap.onStart = { started += 1 }
        tap.onEnd = { ended += 1 }
        tap.isOutdated = { $0 == "lettore.segnalibro.istruzione" }
        tap.play(try XCTUnwrap(copione.resolve("lettore.segnalibro.istruzione" + Copione.firstMentionSuffix, for: variant))) { outcome.append($0) }
        XCTAssertEqual(inner.played, [])
        XCTAssertEqual(outcome, [false], "non detta: non conta come sentita")
        XCTAssertEqual([started, ended], [0, 1])
        tap.play(try XCTUnwrap(copione.resolve("lettore.segnalibro.finestra", for: variant))) { outcome.append($0) }
        XCTAssertEqual(inner.played, ["lettore.segnalibro.finestra"])
        XCTAssertEqual(started, 1)
    }
}
