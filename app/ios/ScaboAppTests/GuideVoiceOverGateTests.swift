//
//  GuideVoiceOverGateTests.swift
//  ScaboAppTests — il CANCELLO DI VOICEOVER della guida (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026), provato con un VoiceOver finto e un orologio finto: quando la guida zittisce VoiceOver, quanto gli lascia dire, che
//  cosa fa un gesto nuovo della persona a ogni momento. Il comportamento di VoiceOver vero lo misurano le prove d'interfaccia
//  (`GuideVoiceOverUITests`).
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
        private(set) var posts: [Post] = []
        private var timers: [(id: Int, at: TimeInterval, block: () -> Void)] = []
        private var nextId = 0

        var environment: GuideVoiceOverGateIOS.Environment {
            var e = GuideVoiceOverGateIOS.Environment()
            e.isVoiceOverRunning = { self.running }
            e.now = { self.now }
            e.post = { text, priority in self.posts.append(Post(at: self.now, text: text, priority: priority)) }
            e.schedule = { delay, block in
                let id = self.nextId
                self.nextId += 1
                self.timers.append((id, self.now + delay, block))
                return { self.timers.removeAll { $0.id == id } }
            }
            return e
        }

        func advance(_ seconds: TimeInterval) {
            let target = now + seconds
            while let next = timers.filter({ $0.at <= target + 1e-9 }).min(by: { $0.at < $1.at }) {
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

    private let shortName = GuideEssentialSpeech(label: "Importa un libro", value: nil, traits: .button)
    private let longName = GuideEssentialSpeech(label: "Apri la guida di ScaboPDF dalle Impostazioni", value: nil, traits: .button)
    private let block = GuideEssentialSpeech(
        label: "Il mulino sta sulla riva del fiume, e la ruota gira anche di notte, quando in paese dormono tutti.",
        value: nil, traits: .staticText)

    // MARK: - La parte essenziale

    func testEssentialPart_ofANameIsTheNameAlone() {
        XCTAssertTrue(shortName.isName)
        XCTAssertEqual(shortName.characters,"Importa un libro".count, "il ruolo di un pulsante VoiceOver lo dice dopo: non è essenziale")
        let withValue = GuideEssentialSpeech(label: "Pagina", value: "3 di 12", traits: .staticText)
        XCTAssertEqual(withValue.characters, "Pagina, 3 di 12".count, "col valore")
        let heading = GuideEssentialSpeech(label: "ScaboPDF", value: nil, traits: .header)
        XCTAssertEqual(heading.characters, 8, "anche di un titolo VoiceOver dice prima il nome")
        let tab = GuideEssentialSpeech(label: "Home", value: nil, traits: [.button, .selected])
        XCTAssertEqual(tab.characters, GuideEssentialSpeech.selectedPrefixCharacters + 4, "«è selezionato» viene prima")
    }

    func testEssentialPart_ofABlockIsItsOpening() {
        XCTAssertFalse(block.isName)
        XCTAssertEqual(block.characters, "Il mulino sta sulla riva del".count, "l'ultima parola intera prima del limite")
        XCTAssertLessThanOrEqual(block.characters, GuideEssentialSpeech.openingRange.upperBound)
        let sentence = GuideEssentialSpeech(label: "La neve copre i tetti. Poi arriva il disgelo e la valle si riempie d'acqua.",
                                            value: nil, traits: .staticText)
        XCTAssertEqual(sentence.characters, "La neve copre i tetti.".count, "la prima frase, se è corta")
        XCTAssertEqual(gate.duration(of: GuideEssentialSpeech(label: nil, value: nil, traits: .staticText)), 0, "niente da dire")
    }

    func testEssentialPart_aNameGetsAMarginThatFallsInThePauseBeforeItsRole() {
        let voice = timing.voiceLatency + Double(shortName.characters) / timing.defaultRate
        XCTAssertEqual(gate.duration(of: shortName), voice + timing.nameMargin, accuracy: 1e-9)
        XCTAssertEqual(gate.duration(of: block), timing.voiceLatency + Double(block.characters) / timing.defaultRate, accuracy: 1e-9)
    }

    // MARK: - La precedenza

    func testAfterAFocusMove_theNameIsSaidThenVoiceOverIsSilencedThenTheGuideSpeaksAtFullVolume() {
        gate.focusMoved(to: shortName)
        let reached = vo.now
        ask()
        let length = gate.duration(of: shortName)
        vo.advance(length - 0.05)
        XCTAssertTrue(vo.posts.isEmpty, "il nome non si taglia")
        vo.advance(0.1)
        XCTAssertEqual(vo.silencers.count, 1)
        XCTAssertEqual(vo.silencers[0].at, reached + length, accuracy: 0.02, "subito dopo il nome, non dopo i suggerimenti")
        XCTAssertEqual(vo.silencers[0].priority, .high, "interrompe ciò che VoiceOver sta dicendo")
        gate.announcementFinished(said: GuideVoiceOverGateIOS.silencerText, ok: true)
        vo.advance(timing.duckRelease - 0.05)
        XCTAssertTrue(opened.isEmpty, "il volume deve prima tornare quello di sempre")
        vo.advance(0.1)
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.sentinels.isEmpty, "la coda di VoiceOver non si aspetta")
    }

    func testANotificationWithoutTheElement_doesNotCutTheName() {
        gate.focusMoved(to: longName)
        let reached = vo.now
        ask()
        vo.advance(0.01)
        gate.focusMoved(to: nil)    // lo stesso spostamento, seconda notifica senza l'elemento (visto nel simulatore)
        vo.advance(gate.duration(of: longName) + 0.05)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + gate.duration(of: longName), accuracy: 0.02)
        XCTAssertEqual(activities, 2, "anche la seconda notifica ferma la guida, se parla")
    }

    func testALongBlock_isCutAfterItsOpening() {
        gate.focusMoved(to: block)
        let reached = vo.now
        ask()
        vo.advance(20)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + gate.duration(of: block), accuracy: 0.02)
        XCTAssertLessThan(gate.duration(of: block), 3.5, "l'inizio, non il paragrafo")
    }

    func testWithVoiceOverSilent_theGuideSilencesAtOnce() {
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.silencers.count, 1, "nessuna parte essenziale da aspettare")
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
        ask()
        vo.advance(0.01)
        XCTAssertEqual(opened.count, 2, "VoiceOver tace già")
        XCTAssertEqual(vo.silencers.count, 1, "nessun annuncio in più")
    }

    func testALongPauseAfterASentence_asksForSilenceAgain() {
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(6)
        gate.guideSpeechEnded()
        vo.advance(25)              // un promemoria dopo un po': VoiceOver può aver parlato senza avvisare
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.silencers.count, 2)
        XCTAssertEqual(opened.count, 1)
    }

    func testAfterASentenceInterruptedByTheCursor_theNewElementComesFirst() {
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(2)
        gate.focusMoved(to: shortName)   // la persona si muove mentre la guida parla: la guida si ferma
        gate.guideSpeechEnded()
        let reached = vo.now
        ask()                       // l'istruzione interrotta torna
        vo.advance(gate.duration(of: shortName) - 0.05)
        XCTAssertEqual(vo.silencers.count, 1, "il nome nuovo si dice intero")
        vo.advance(0.1)
        XCTAssertEqual(vo.silencers.last?.at ?? 0, reached + gate.duration(of: shortName), accuracy: 0.02)
    }

    // MARK: - Un gesto nuovo ridà la precedenza a VoiceOver

    func testANewGesture_restartsFromTheNewElement() {
        gate.focusMoved(to: block)
        ask()
        vo.advance(1)
        gate.focusMoved(to: shortName)   // la persona si muove mentre VoiceOver legge
        let reached = vo.now
        XCTAssertEqual(activities, 2, "ogni spostamento ferma la guida, se parla")
        vo.advance(gate.duration(of: shortName) + 0.05)
        XCTAssertEqual(vo.silencers.count, 1)
        XCTAssertEqual(vo.silencers[0].at, reached + gate.duration(of: shortName), accuracy: 0.02, "il nuovo nome si dice intero")
    }

    func testAGesture_whileTheSilencerIsPending_cancelsTheOpening() {
        ask()
        vo.advance(0.01)
        XCTAssertEqual(vo.silencers.count, 1)
        gate.focusMoved(to: shortName)   // la persona si muove proprio ora
        confirmSilence()            // la conferma arriva in ritardo
        XCTAssertTrue(opened.isEmpty, "la guida non parla sopra il nome nuovo")
        vo.advance(gate.duration(of: shortName))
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

    // MARK: - Il cursore che deve ancora arrivare

    func testAnExpectedFocus_isWaitedFor_thenTheNewElementIsSaid() {
        ask()
        gate.expectFocus("contenitore")
        vo.advance(0.5)
        XCTAssertTrue(vo.posts.isEmpty, "il cursore sta per arrivare: zittire adesso vorrebbe dire essere tagliati")
        gate.focusMoved(to: shortName)
        let reached = vo.now
        vo.advance(gate.duration(of: shortName) + 0.05)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + gate.duration(of: shortName), accuracy: 0.02)
    }

    func testAnExpectedFocus_breaksTheSilenceBetweenTwoSentences() {
        ask()
        vo.advance(0.01)
        confirmSilence()
        vo.advance(3)
        gate.expectFocus("salto")   // durante la frase la persona salta al richiamo
        gate.guideSpeechEnded()
        ask()
        vo.advance(0.5)
        XCTAssertEqual(opened.count, 1, "non di seguito: VoiceOver sta per dire il nuovo elemento")
    }

    func testAnExpectedFocusThatNeverComes_doesNotLeaveTheGuideMute() {
        ask()
        gate.expectFocus("salto")
        vo.advance(timing.focusWait + timing.unknownEssential + 0.1)
        XCTAssertEqual(vo.silencers.count, 1)
    }

    func testWhileTheFocusIsOutsideTheCurrentScreen_theGuideWaits() {
        var current = false
        gate.isFocusCurrent = { current }
        ask()
        vo.advance(0.8)
        XCTAssertTrue(vo.posts.isEmpty, "la finestra nuova deve ancora ricevere il cursore")
        current = true
        gate.focusMoved(to: shortName)
        vo.advance(gate.duration(of: shortName) + 0.05)
        XCTAssertEqual(vo.silencers.count, 1)
    }

    // MARK: - Dove il passo chiede di ascoltare

    func testWhereTheStepAsksToListen_nothingIsCut() {
        gate.listensToText = { true }
        gate.focusMoved(to: block)
        ask()
        vo.advance(gate.duration(of: block) + 3)
        XCTAssertTrue(vo.silencers.isEmpty, "il testo non si taglia")
        XCTAssertEqual(vo.sentinels.count, 1)
        XCTAssertEqual(vo.sentinels[0].priority, .low, "in coda, dopo il testo")
        vo.advance(6)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: true)   // VoiceOver ha finito
        vo.advance(timing.duckRelease - 0.05)
        XCTAssertTrue(opened.isEmpty, "anche qui la frase entra a volume pieno")
        vo.advance(0.1)
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.silencers.isEmpty)
    }

    func testOnceTheRateIsKnown_theWholeTextIsHeard_andOnlyItsTailIsCut() {
        readInFull(Double(longBlock.labelCharacters) / 20 + timing.voiceLatency)
        let rate = gate.measuredRate ?? 0
        gate.listensToText = { true }
        gate.focusMoved(to: block)
        let reached = vo.now
        ask()
        let wholeText = timing.voiceLatency + Double(block.allCharacters) / rate
        vo.advance(wholeText)
        XCTAssertTrue(vo.silencers.isEmpty, "il testo si sente tutto")
        vo.advance(1)
        XCTAssertEqual(vo.silencers.first?.at ?? 0, reached + wholeText + timing.nameMargin * timing.defaultRate / rate, accuracy: 0.02,
                       "poi si taglia la coda: azioni e suggerimenti")
        XCTAssertEqual(vo.sentinels.count, 1, "solo quella che ha misurato la velocità")
    }

    func testTheListeningSteps() {
        XCTAssertTrue(GuideCoordinator.listensToText(step: "lettore.scorri", clip: "lettore.scorri.conferma"))
        XCTAssertTrue(GuideCoordinator.listensToText(step: "lettore.nota", clip: "lettore.nota.trovata"), "la nota si sente col suo suono")
        XCTAssertFalse(GuideCoordinator.listensToText(step: "lettore.nota", clip: "lettore.nota.conferma"), "il suono è già passato")
        XCTAssertFalse(GuideCoordinator.listensToText(step: "home.importa", clip: "home.importa.conferma"))
        XCTAssertFalse(GuideCoordinator.listensToText(step: nil, clip: nil))
    }

    // MARK: - La velocità di VoiceOver

    private let longBlock = GuideEssentialSpeech(
        label: String(repeating: "La barca torna al porto prima di sera. ", count: 5), value: nil, traits: .staticText)

    /// Un blocco lungo letto per intero, in `seconds` secondi dal cursore.
    private func readInFull(_ seconds: TimeInterval) {
        gate.listensToText = { true }
        gate.focusMoved(to: longBlock)
        ask()
        vo.advance(seconds)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: true)
        vo.advance(timing.duckRelease + 0.01)
        gate.listensToText = { false }
    }

    func testAFullyReadBlock_measuresTheRate_andAFastVoiceWaitsLess() {
        let slow = gate.duration(of: shortName)
        readInFull(Double(longBlock.labelCharacters) / 28 + timing.voiceLatency)   // VoiceOver veloce: 28 caratteri al secondo
        XCTAssertEqual(gate.measuredRate ?? 0, 28, accuracy: 0.5)
        XCTAssertLessThan(gate.duration(of: shortName), slow / 1.6, "chi tiene VoiceOver veloce aspetta meno")
    }

    func testASlowVoice_getsMoreTimeForTheName() {
        let before = gate.duration(of: shortName)
        readInFull(Double(longBlock.labelCharacters) / 9 + timing.voiceLatency)
        XCTAssertGreaterThan(gate.duration(of: shortName), before, "chi lo tiene lento non perde il nome")
    }

    func testABlockReadInFullWhileTheGuideWaits_measuresTheRateToo() {
        gate.focusMoved(to: longBlock)      // la guida aspetta la persona: nessuno ha chiesto il cancello
        vo.advance(timing.quiet + 0.01)
        XCTAssertEqual(vo.sentinels.count, 1, "una sentinella muta, in coda al blocco")
        XCTAssertTrue(vo.silencers.isEmpty, "la lettura non si tocca")
        vo.advance(Double(longBlock.labelCharacters) / 30)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: true)
        XCTAssertEqual(gate.measuredRate ?? 0, 30, accuracy: 4)
        XCTAssertTrue(opened.isEmpty)
        gate.focusMoved(to: longBlock)
        vo.advance(timing.quiet + 0.01)
        XCTAssertEqual(vo.sentinels.count, 1, "misurata una volta, non si misura più")
    }

    func testAnInterruptedBlock_measuresNothing() {
        gate.focusMoved(to: longBlock)
        vo.advance(timing.quiet + 0.01)
        gate.announcementFinished(said: GuideVoiceOverGateIOS.sentinelText, ok: false)   // la persona si è mossa prima della fine
        XCTAssertNil(gate.measuredRate)
        gate.focusMoved(to: shortName)
        vo.advance(timing.quiet + 0.01)
        XCTAssertEqual(vo.sentinels.count, 1, "un nome non misura niente")
    }

    func testAMutedVoiceOver_isNotMeasured() {
        readInFull(0.95)            // la sentinella torna subito: VoiceOver non parla (voce spenta, solo braille)
        XCTAssertNil(gate.measuredRate)
    }

    // MARK: - Conferme perse, VoiceOver spento, attesa annullata

    func testALostSilencer_isRepeatedOnce_thenTheGuideGoesOn() {
        ask()
        vo.advance(timing.silencerTimeout + 0.02)
        XCTAssertEqual(vo.silencers.count, 2)
        vo.advance(timing.silencerTimeout + timing.duckRelease + 0.02)
        XCTAssertEqual(vo.silencers.count, 2, "non all'infinito")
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

    func testWithVoiceOverOff_theGateIsAlwaysOpen() {
        vo.running = false
        ask()
        vo.advance(0.01)
        XCTAssertEqual(opened.count, 1)
        XCTAssertTrue(vo.posts.isEmpty, "nessun annuncio")
    }

    func testVoiceOverTurnedOff_whileWaiting_opens() {
        gate.focusMoved(to: block)
        ask()
        vo.advance(0.5)
        vo.running = false
        gate.noteActivity("voiceover")
        vo.advance(timing.settle + 0.01)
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
}
