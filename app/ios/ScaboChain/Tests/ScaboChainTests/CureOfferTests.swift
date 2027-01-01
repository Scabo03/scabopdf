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
    private let build = "19"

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

    /// I livelli delle diciotto build già uscite, letti dal commit di ognuna.
    func test_livelloDelleBuildDelMacUscite() {
        let expected = [(66, 3), (67, 3), (70, 7)].flatMap { Array(repeating: $0.0, count: $0.1) } + Array(78...82)
        XCTAssertEqual((1...18).map { CureOffer.cureLevel(ofMacBuild: $0) }, expected)
        XCTAssertNil(CureOffer.cureLevel(ofMacBuild: 0))
    }

    func test_offerta_aChiMancaUnaCura_nonAChiLeHaTutte() {
        XCTAssertEqual(reason(book("13")), .cure)
        XCTAssertEqual(reason(book("14")), .cure, "alla build 14 manca la cura 79")
        XCTAssertEqual(reason(book("15")), .cure, "alla build 15 manca la cura 80")
        XCTAssertEqual(reason(book("16")), .cure, "alla build 16 manca la cura 81")
        XCTAssertEqual(reason(book("17")), .cure, "alla build 17 manca la cura 82")
        XCTAssertEqual(reason(book("18")), .cure, "alla build 18 manca la cura 83")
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
        // Un libro misurato per tutte le cure dalla build 14 in poi: i documenti del banco di finanza lo sono solo dalla 83.
        let sha = try XCTUnwrap((79...latest).reduce(unchanged) { $0.intersection(ProcessingChain.booksUnchangedByCure[$1]?[27] ?? []) }.sorted().first)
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
        let cure70 = try text(70), cure78 = try text(78), cure79 = try text(79), cure80 = try text(80), cure81 = try text(81), cure82 = try text(82)
        XCTAssertTrue(says("17").contains(cure82))
        XCTAssertFalse(says("17").contains(cure81), "la build 17 aveva già la 81")
        XCTAssertTrue(says("16").contains(cure81) && says("16").contains(cure82))
        XCTAssertFalse(says("16").contains(cure80), "la build 16 aveva già la 80")
        XCTAssertTrue(says("15").contains(cure80))
        XCTAssertFalse(says("15").contains(cure79), "la build 15 aveva già la 79")
        XCTAssertTrue(says("14").contains(cure79) && says("14").contains(cure80))
        XCTAssertFalse(says("14").contains(cure78), "la build 14 aveva già la 78")
        XCTAssertTrue(says("13").contains(cure78) && says("13").contains(cure79))
        XCTAssertFalse(says("13").contains(cure70))
        XCTAssertTrue(says("78", origin: ReadingOrigin.mac).contains(cure79))
        XCTAssertFalse(says("78", origin: ReadingOrigin.mac).contains("arrivata dal Mac"), "il libro è già sul Mac")
    }

    /// Dalla build 16 anche il Mac estrae le figure come immagine: l'offerta dice le stesse parole dell'iPad, e solo le cure che mancano.
    func test_cosaCambia_leParoleDelMac() throws {
        for (label, level) in [("2", 66), ("4", 67), ("15", 79), ("16", 80), ("17", 81), (build, 82)] {
            let text = CureOffer.whatChanges(CureOffer.asOnTheIPad(book(label), macBuild: build), reason: .cure,
                                             currentAppBuild: CureOffer.currentBuildOnTheMac)
            XCTAssertEqual(text.contains("estratte come immagine"), level < 67, label)
            XCTAssertEqual(text.contains("pagine di quesiti"), level < 67, label)
            XCTAssertEqual(text.contains("il testo che contengono si legge aprendoli"), level < 80, label)
        }
        // Chi viene da prima delle risorse visive non sente due frasi che si contraddicono sul testo delle tabelle.
        XCTAssertFalse(CureOffer.cures.contains { $0.text.contains("resta leggibile come prima") })
    }
}
