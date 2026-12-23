//
//  CureOfferTests.swift
//  ScaboChainTests
//
//  L'offerta «Lettura migliore disponibile» sul Mac (giro «correzioni, residui e pulizia», 2026-12-23; LAYER2 § 12.16, decisione 54): la
//  build del Mac tradotta nel livello delle cure, e a quali libri del Mac va l'offerta. La politica dell'iPad è provata in
//  `ReprocessingTests` (ScaboCore) e in `VisualResourceTests` (ScaboApp).
//

import Foundation
import ScaboCore
import XCTest
@testable import ScaboChain

final class CureOfferTests: XCTestCase {

    private let system = "macOS 27.0.1"
    private let build = "15"

    private func book(_ label: String?, origin: String? = nil, sha: String = String(repeating: "a", count: 64), kind: String? = nil,
                      read: String = "macOS 27.0.1", skipped: String? = nil) -> ArchivedDocument {
        ArchivedDocument(id: "libro", title: "Libro di prova", sourceFileName: "prova.pdf", importedAt: Date(timeIntervalSince1970: 0),
                         sourcePageCount: 100, sourceKind: kind, processedSystemVersion: read, processedAppBuild: label, sourceSha256: sha,
                         readingOrigin: origin, visualResourcesSkipped: skipped)
    }

    private func reason(_ d: ArchivedDocument, on system: String? = nil) -> ReprocessingReason? {
        CureOffer.reasonOnTheMac(d, systemVersion: system ?? self.system, macBuild: build)
    }

    /// Chi alza `ProcessingChain.cureLevel` deve aggiungere la riga della prossima build del Mac: senza, un libro letto da quella build
    /// riceverebbe l'offerta di cure che ha già, o non riceverebbe quelle dopo.
    func test_tabella_ultimaRigaUgualeAlLivelloDiAdesso() {
        XCTAssertEqual(CureOffer.macCureLevels.last?.level, ProcessingChain.cureLevel,
                       "aggiungi a CureOffer.macCureLevels la prossima build del Mac col livello di cure di adesso")
        for (a, b) in zip(CureOffer.macCureLevels, CureOffer.macCureLevels.dropFirst()) {
            XCTAssertTrue(a.fromBuild < b.fromBuild && a.level < b.level, "\(a) prima di \(b)")
        }
    }

    /// I livelli delle quattordici build già uscite, letti dal commit di ognuna.
    func test_livelloDelleBuildDelMacUscite() {
        let expected = [66, 66, 66, 67, 67, 67, 70, 70, 70, 70, 70, 70, 70, 78]
        XCTAssertEqual((1...14).map { CureOffer.cureLevel(ofMacBuild: $0) }, expected)
        XCTAssertNil(CureOffer.cureLevel(ofMacBuild: 0))
    }

    func test_offerta_aChiMancaUnaCura_nonAChiLeHaTutte() {
        XCTAssertEqual(reason(book("13")), .cure)
        XCTAssertEqual(reason(book("14")), .cure, "alla build 14 manca la cura 79")
        XCTAssertNil(reason(book(build)), "letto dalla build in uso")
        XCTAssertEqual(reason(book(nil)), .cure, "senza etichetta non si sa: si offre, come sull'iPad")
        // Una lettura coi modelli porta il livello delle cure, non la build del Mac.
        XCTAssertEqual(reason(book("78", origin: ReadingOrigin.mac)), .cure)
        XCTAssertNil(reason(book(String(ProcessingChain.cureLevel), origin: ReadingOrigin.mac)))
        // Con la politica dell'iPad quel libro aspetterebbe la lettura nuova dal Mac.
        XCTAssertNil(CureOffer.policy.reason(for: book("78", origin: ReadingOrigin.mac), currentSystemVersion: "iPadOS 27.0.1",
                                             currentAppBuild: "79"))
    }

    func test_offerta_nonAiLibriMisuratiCheNonCambiano() throws {
        let latest = ProcessingChain.cureLevel
        let unchanged = try XCTUnwrap(ProcessingChain.booksUnchangedByCure[latest]?[27])
        let sha = try XCTUnwrap(unchanged.sorted().first)
        XCTAssertNil(reason(book("14", sha: sha)), "misurato: la cura lo lascia com'è")
        XCTAssertEqual(reason(book("14", sha: sha), on: "macOS 28.0"), nil, "un sistema non ancora validato non offre niente")
    }

    func test_offerta_sistemaNuovo_eTestiNormativi() {
        XCTAssertEqual(reason(book(build, read: "macOS 26.4")), .systemUpdate)
        XCTAssertNil(reason(book("1", kind: "akn")), "nessuna cura degli atti dopo la prima build del Mac")
    }

    /// Tabelle e figure saltate: si ripropone, ma non dopo un secondo tentativo fallito con la stessa versione dell'app.
    func test_offerta_risorseVisiveSaltate() {
        var d = book(build, skipped: "memoria")
        XCTAssertEqual(reason(d), .cure)
        d.visualResourcesRetriedBuild = build
        XCTAssertNil(reason(d))
        d.visualResourcesRetriedBuild = "14"
        XCTAssertEqual(reason(d), .cure)
    }

    func test_cosaCambia_soloLeCureCheMancano() throws {
        func text(_ level: Int) throws -> String { try XCTUnwrap(CureOffer.cures.first { $0.build == level }?.text) }
        func says(_ label: String, origin: String? = nil) -> String {
            CureOffer.whatChanges(CureOffer.asOnTheIPad(book(label, origin: origin), macBuild: build), reason: .cure,
                                  currentAppBuild: CureOffer.currentBuildOnTheMac)
        }
        let cure70 = try text(70), cure78 = try text(78), cure79 = try text(79)
        XCTAssertTrue(says("14").contains(cure79))
        XCTAssertFalse(says("14").contains(cure78), "la build 14 aveva già la 78")
        XCTAssertTrue(says("13").contains(cure78) && says("13").contains(cure79))
        XCTAssertFalse(says("13").contains(cure70))
        XCTAssertTrue(says("78", origin: ReadingOrigin.mac).contains(cure79))
        XCTAssertFalse(says("78", origin: ReadingOrigin.mac).contains("arrivata dal Mac"), "il libro è già sul Mac")
    }

    /// Il Mac non ha il comando che estrae le figure come immagine: da nessuna sua build l'offerta ne parla.
    func test_cosaCambia_leParoleDelMac() throws {
        for (label, level) in [("2", 66), ("4", 67), (build, 79)] {
            let text = CureOffer.whatChanges(CureOffer.asOnTheIPad(book(label), macBuild: build), reason: .cure,
                                             currentAppBuild: CureOffer.currentBuildOnTheMac, onTheMac: true)
            XCTAssertFalse(text.contains("immagin"), label)
            XCTAssertEqual(text.contains("pagine di quesiti"), level < 67, label)
        }
        let onTheIPad = CureOffer.whatChanges(CureOffer.asOnTheIPad(book("2"), macBuild: build), reason: .cure,
                                              currentAppBuild: CureOffer.currentBuildOnTheMac)
        XCTAssertTrue(onTheIPad.contains("estratte come immagine"))
    }
}
