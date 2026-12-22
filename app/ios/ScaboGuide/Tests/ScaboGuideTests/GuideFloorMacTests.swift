//
//  GuideFloorMacTests.swift
//  ScaboGuideTests — la regola comune (`GuideFloor`) sul percorso del Mac (giro «la guida, chiusura e test esterno», 19 dicembre 2026).
//  Il motore dà la frase di un traguardo anche a traguardo passato, e ridice un'istruzione a chi ha già fatto ciò che chiede; sul Mac,
//  con VoiceOver, la frase aspetta «Ascolta» e si decide quando viene il turno, con lo stato della lettura dietro la finestra della guida.
//

import XCTest
@testable import ScaboGuide

final class GuideFloorMacTests: XCTestCase {

    private func reading(onNote: Bool) -> GuideObservation {
        var o = GuideObservation()
        o.screen = .reader
        o.tourDocumentOpen = true
        o.readerContainer = .text
        o.readerFocusIsNote = onNote
        return o
    }

    private func heardInFull(_ clip: String, _ floor: inout GuideFloor) {
        floor.tookItsTurn(clip, saying: clip)
        floor.guideSpoke(clip)
        floor.wasHeard(clip)
    }

    /// «Questa è una nota» aspetta «Ascolta»; intanto la persona è andata oltre la nota: si dice l'istruzione del passo. Sulla nota, la frase.
    func testTheNoteSentence_afterThePersonLeftTheNote_isTheInstruction() {
        var floor = GuideFloor(platform: .mac)
        heardInFull("lettore.nota.istruzione", &floor)
        floor.personAsked()
        floor.instructionIsDue(queue: ["lettore.nota.trovata"])
        let onParagraph = reading(onNote: false), onNote = reading(onNote: true)
        XCTAssertEqual(floor.sentence(for: "lettore.nota.trovata", before: [], now: { onParagraph }), "lettore.nota.istruzione")
        XCTAssertEqual(floor.sentence(for: "lettore.nota.trovata", before: [], now: { onNote }), "lettore.nota.trovata")
    }

    /// Chi è già sulla nota e preme «Ascolta» non si sente chiedere di cercarla: sente la frase della nota. Ma se l'istruzione non l'ha
    /// sentita per intero, quella spiega anche il suono, e si dice.
    func testTheNoteInstruction_toWhoIsAlreadyOnTheNote_isTheNoteSentence() {
        var floor = GuideFloor(platform: .mac)
        heardInFull("lettore.nota.istruzione", &floor)
        floor.personAsked()
        floor.instructionIsDue(queue: ["lettore.nota.istruzione"])
        let onNote = reading(onNote: true)
        XCTAssertEqual(floor.sentence(for: "lettore.nota.istruzione", before: [], now: { onNote }), "lettore.nota.trovata")

        let fresh = GuideFloor(platform: .mac)
        XCTAssertEqual(fresh.sentence(for: "lettore.nota.istruzione", before: [], now: { onNote }), "lettore.nota.istruzione")
    }

    /// A turni la richiesta vale per tutto il turno (decisione del maintainer, 22 dicembre 2026): con la lettura ferma sulla nota da un'altra
    /// finestra, «Questa è una nota» si dice anche dietro «Riprendiamo». «Ripeti», su iPhone e iPad, chiede la prossima frase e basta: a chi
    /// è fra i comandi, con la lettura ferma sulla nota, la seconda non si dice. Lo stesso sul Mac senza VoiceOver, dove i turni non ci sono.
    func testTheRequest_holdsForTheWholeTurn_onlyWhereThereAreTurns() {
        func theNoteSentence_afterResume(on platform: GuidePlatform, voiceOver: Bool = true) -> String? {
            var floor = GuideFloor(platform: platform)
            floor.isWithVoiceOver = voiceOver
            heardInFull("lettore.nota.istruzione", &floor)
            floor.personAsked()
            floor.instructionIsDue(queue: [GuideFlows.Clips.resume, "lettore.nota.trovata"])
            heardInFull(GuideFlows.Clips.resume, &floor)
            var elsewhere = reading(onNote: true)
            if platform == .mac { elsewhere.screen = .home } else { elsewhere.readerContainer = .interface }
            return floor.sentence(for: "lettore.nota.trovata", before: [], now: { elsewhere })
        }
        XCTAssertEqual(theNoteSentence_afterResume(on: .mac), "lettore.nota.trovata")
        XCTAssertNil(theNoteSentence_afterResume(on: .mac, voiceOver: false))
        XCTAssertNil(theNoteSentence_afterResume(on: .iphone))
        XCTAssertNil(theNoteSentence_afterResume(on: .ipad))
    }

    /// Le forme per il posto sono di iPhone e iPad con VoiceOver: sul Mac la conferma del salto al richiamo resta quella di sempre.
    func testThePlaceForms_areNotUsedOnTheMac() {
        let somewhere = reading(onNote: false)
        var mac = GuideFloor(platform: .mac)
        mac.isWithVoiceOver = true
        XCTAssertEqual(mac.sentence(for: "lettore.nota.conferma", before: [], now: { somewhere }), "lettore.nota.conferma")
        let ipad = GuideFloor(platform: .ipad)
        XCTAssertEqual(ipad.sentence(for: "lettore.nota.conferma", before: [], now: { somewhere }),
                       "lettore.nota.conferma" + Copione.elsewhereSuffix)
    }
}
