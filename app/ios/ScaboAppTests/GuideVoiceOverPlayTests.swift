//
//  GuideVoiceOverPlayTests.swift
//  ScaboAppTests — la guida intera con una PERSONA A CASO (decisione 47; giro «la guida ha la precedenza su VoiceOver», 15 dicembre
//  2026): il motore, il cancello e i passi veri, un VoiceOver simulato che parla nel tempo, un orologio finto e l'app ridotta al suo
//  stato. La persona fa il gesto giusto o uno sbagliato, aspetta o ha fretta, sfoglia le azioni, legge il riquadro, chiede di ripetere,
//  ferma la voce, apre la domanda d'uscita; il cursore arriva subito, in ritardo, o non arriva. Qualunque cosa faccia, devono valere le
//  regole della decisione:
//
//   - le due voci non si sovrappongono mai, e nessuna frase comincia mentre la sessione audio di VoiceOver è ancora attiva (volume
//     abbassato);
//   - nessuna frase comincia mentre il cursore sta per arrivare altrove (VoiceOver la taglierebbe, e una conferma non torna);
//   - il nome dell'elemento, il testo dove il passo chiede di ascoltare, e tutto quando la parola è della persona, non si tagliano; con
//     la domanda d'uscita aperta non si taglia niente;
//   - ogni frase ha senso dove la persona è quando comincia («questa è una nota» solo su una nota), nessuna si perde se ha senso, e chi
//     chiede ha una risposta;
//   - chi esplora mentre la guida aspetta di parlare si sente tagliare VoiceOver una volta sola;
//   - lo stesso errore si spiega al più due volte, e finché non si sono sentite tutt'e due, passato il riposo, un altro ha la sua;
//   - la guida non resta muta, non aspetta più del necessario, e fra due frasi di seguito non fa pause.
//
//  Che cosa spetta alla persona prima di ogni frase lo dice il banco (`owed`), non il codice che si prova. Nato dalle revisioni del giro,
//  che hanno trovato così i loro difetti. I tempi di VoiceOver e l'ordine delle sue notifiche sono quelli misurati con VoiceOver vero
//  (`GuideVoiceOverUITests`, sonde e tracce).
//

import ScaboGuide
import UIKit
import XCTest
@testable import ScaboApp

@MainActor
final class GuideVoiceOverPlayTests: XCTestCase {

    /// Tutte le voci (lenta, di serie, veloce), e la misura della voce esatta, sbagliata di poco, in ritardo o assente.
    private let cases: [(name: String, settings: Play.Settings)] = [
        ("senza fretta", .init(haste: 0)), ("con fretta", .init()), ("voce lenta", .init(rate: 9)), ("voce veloce", .init(rate: 42)),
        ("misura corta", .init(meter: 0.93)), ("misura lunga", .init(meter: 1.2)), ("misure in ritardo", .init(isLate: true)),
        ("nessuna misura", .init(meter: nil)), ("chi aspetta", .init(haste: 0.05, initiative: 0.04, curiosity: 0.15)),
    ]

    func testARandomPerson_neverHearsTheTwoVoicesTogether_norLosesWhatSheNeeds() throws {
        // Per una ricerca più larga: `TEST_RUNNER_SCABO_SEMI=<quanti>`.
        let seeds = ProcessInfo.processInfo.environment["SCABO_SEMI"].flatMap(Int.init) ?? 25
        var broken: [String: [String]] = [:]
        var sentences = 0, guides = 0, unknowable = 0, skipped = 0, replaced = 0, asked = 0, reminders = 0
        for (name, settings) in cases {
            for seed in 1...seeds {
                let play = try Play(seed: UInt64(seed), settings)
                play.run()
                guides += 1
                sentences += play.spoken
                unknowable += play.unknowable
                skipped += play.skipped
                replaced += play.replaced
                asked += play.requests
                reminders += play.reminders
                for problem in play.problems { broken[problem.rule, default: []].append("\(problem.detail) (\(name), seme \(seed))") }
            }
        }
        for (rule, cases) in broken { XCTFail("\(rule): \(cases.count) volte; \(cases.prefix(4).joined(separator: "; "))") }
        print("PERSONA A CASO|guide \(guides), frasi \(sentences), chieste \(asked), promemoria \(reminders), che non valevano più: saltate "
              + "\(skipped), cambiate \(replaced); sopra un'azione sfogliata \(unknowable)")
        XCTAssertEqual(guides, seeds * cases.count)
        XCTAssertGreaterThan(reminders, 50, "c'è chi aspetta i promemoria")
        XCTAssertGreaterThan(skipped, 10, "una frase che intanto non vale più capita")
        XCTAssertGreaterThan(replaced, 10, "e anche una che lascia il posto a quella giusta")
        XCTAssertGreaterThan(asked, 200, "la persona chiede la voce della guida")
        XCTAssertGreaterThan(sentences, guides * 20, "le guide si svolgono davvero")
        XCTAssertLessThan(Double(unknowable) / Double(sentences), 0.03, "l'unico caso che l'app non può sapere resta raro")
    }

    /// Per rivedere una guida sola: `TEST_RUNNER_SCABO_SEME=<seme>,<nome del caso>` ne stampa la cronaca.
    func testOneSeed() throws {
        guard let text = ProcessInfo.processInfo.environment["SCABO_SEME"] else { throw XCTSkip("si lancia a mano, con un seme") }
        let words = text.split(separator: ",").map(String.init)
        let settings = try XCTUnwrap(cases.first { $0.name == words.last }?.settings, "un nome fra \(cases.map(\.name))")
        let play = try Play(seed: try XCTUnwrap(UInt64(words[0])), settings)
        play.chronicle = []
        play.run()
        print("CRONACA\n" + (play.chronicle ?? []).joined(separator: "\n"))
        print("PROBLEMI\n" + play.problems.map { "\($0.rule): \($0.detail)" }.joined(separator: "\n"))
    }

    // MARK: Scene a copione, dalle revisioni del giro

    /// La persona cerca una nota, la supera, e poi ci torna.
    func testPassingOverTheNote_thenComingBack() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        let trovata = "lettore.nota.trovata", istruzione = "lettore.nota.istruzione"
        play.resume(at: "lettore.nota")
        XCTAssertTrue(play.hears(istruzione))
        play.wait(20)
        for element in 1...3 { play.go(to: element); play.wait(0.7) }      // la nota è la seconda
        play.wait(20)
        XCTAssertFalse(play.said.contains(trovata), "«questa è una nota», detto su un paragrafo, è falso")
        XCTAssertEqual(play.said.filter { $0 == istruzione }.count, 1, "e la persona sa già che cosa cercare")
        play.askAgain()
        XCTAssertTrue(play.hears(istruzione, times: 2), "ma se chiede, l'istruzione torna")
        play.wait(20)
        play.go(to: 2)
        XCTAssertTrue(play.hears(trovata), "tornata sulla nota")
        play.wait(8)
        for element in [3, 2] { play.go(to: element); play.wait(12) }
        XCTAssertEqual(play.said.filter { $0 == trovata }.count, 1, "sentita per intero, non si ripete a ogni nota")
        XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
    }

    /// Chi supera la nota ed esce dall'app prima che la guida parli, al ritorno sente che cosa fare, non solo che si riprende.
    func testLeavingTheApp_rightAfterPassingTheNote() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.nota")
        XCTAssertTrue(play.hears("lettore.nota.istruzione"))
        play.wait(20)
        for element in 2...3 { play.go(to: element); play.wait(0.5) }
        play.goAway()
        XCTAssertTrue(play.hears("lettore.nota.istruzione", times: 2))
        XCTAssertEqual(play.said.suffix(2), ["imprevisto.ripresa", "lettore.nota.istruzione"])
        XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
    }

    /// Dalla nota la persona passa ai comandi e apre la ricerca: sotto quella finestra la lettura è ancora sulla nota, ma lei non c'è.
    func testAnotherWindow_openedWhileTheReadingWaitsOnTheNote() throws {
        let trovata = "lettore.nota.trovata"
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.nota")
        XCTAssertTrue(play.hears("lettore.nota.istruzione"))
        play.wait(20)
        play.go(to: 2)
        XCTAssertTrue(play.hears(trovata))
        play.wait(1)
        play.scrub(isSecondThought: true)
        play.wait(8)
        play.openAnotherWindow()
        play.wait(25)
        XCTAssertEqual(play.said.last, "imprevisto.finestra_aperta")
        XCTAssertEqual(play.said.filter { $0 == trovata }.count, 1, "fra i comandi e nella finestra non si dice")
        XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
    }

    /// Nella finestra del segnalibro aperta prima dell'istruzione, dopo una pausa, e chiusa senza salvare.
    func testTheBookmarkWindow_beforeTheInstructionAndAfterAPause() throws {
        let finestra = "lettore.segnalibro.finestra", istruzione = "lettore.segnalibro.istruzione"
        for isHeard in [true, false] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            play.resume(at: "lettore.segnalibro")
            XCTAssertTrue(play.hears(istruzione + ".prima"), "una guida ripresa da qui spiega lo scrub per intero")
            play.wait(isHeard ? 25 : 2)
            if !isHeard { play.tapMagically(); play.wait(1) }      // pausa, e poi la persona fa da sé
            let before = play.said.count
            play.openBookmark()
            XCTAssertTrue(play.hears(finestra))
            XCTAssertEqual(play.said.dropFirst(before).first, finestra, "«torna al testo con lo scrub», qui, vuol dire Annulla")
            play.wait(15)
            let closed = play.said.count
            play.closeBookmark()
            XCTAssertTrue(play.hears("lettore.segnalibro.annullato"))
            XCTAssertEqual(play.said.count, closed + 1, "nient'altro prima: «torna al testo con lo scrub», detto nel testo, porta ai comandi")
            play.wait(8)
            play.askAgain()
            play.wait(6)
            let promemoria = "lettore.segnalibro.promemoria"
            XCTAssertEqual(play.said.last, isHeard ? promemoria : promemoria + ".prima", "lo scrub per intero, a chi non l'ha ancora sentito")
            XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
        }
    }

    /// Chi riapre la finestra mentre la guida dice che si è chiusa sente di nuovo che cosa farci, se non l'aveva sentito fino in fondo.
    func testReopeningTheBookmarkWindow_whileTheGuideSaysItClosed() throws {
        let finestra = "lettore.segnalibro.finestra"
        for seed in UInt64(1)...8 {     // l'app si accorge della finestra prima o dopo che VoiceOver ha fermato la guida
            let play = try Play(seed: seed, .init(lostCursors: 0))
            play.resume(at: "lettore.segnalibro")
            XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
            play.wait(25)
            play.openBookmark()
            XCTAssertTrue(play.hears(finestra))
            play.wait(2)
            play.closeBookmark()
            XCTAssertTrue(play.hears("lettore.segnalibro.annullato"))
            play.wait(1)
            play.openBookmark()
            play.wait(8)
            XCTAssertEqual(play.said.suffix(2), ["lettore.segnalibro.annullato", finestra], "seme \(seed)")
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems)")
        }
    }

    /// Due scrub di seguito: la conferma dice dove la persona è, una volta, e la guida va avanti di lì.
    func testAScrubAndItsSecondThought() throws {
        for isHeard in [true, false] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            play.resume(at: "lettore.zeta")
            XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
            play.wait(isHeard ? 20 : 2)
            let before = play.said.count
            play.scrub(isSecondThought: true)
            play.wait(2)
            play.scrub(isSecondThought: true)
            XCTAssertTrue(play.hears("lettore.dimensione.istruzione"))
            // Lo scrub si nomina per intero una volta: a chi non l'ha ancora sentito, la prima frase che lo nomina è questa.
            XCTAssertEqual(play.said.dropFirst(before), [isHeard ? "lettore.ritorno.conferma" : "lettore.ritorno.conferma.prima", "lettore.dimensione.istruzione"])
            XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
        }
    }

    /// Lo scrub sbagliato mentre la guida lo spiega: subito che cosa è successo, e solo se lo si interrompe di nuovo la spiegazione da capo.
    func testAWrongSwipe_whileTheGuideExplainsTheScrub() throws {
        for isInterrupted in [false, true] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            play.resume(at: "lettore.zeta")
            XCTAssertTrue(play.hears("lettore.contenitori"))
            play.wait(5)
            play.go(to: 1)      // qui lo scrub non si è ancora chiesto
            XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
            XCTAssertFalse(play.said.contains { $0.hasPrefix("lettore.zeta.scorrimento") }, "nemmeno per il cursore che si posa sul documento riaperto")
            play.wait(8)
            let before = play.said.count
            play.go(to: 3)
            play.wait(5)
            XCTAssertEqual(play.said.dropFirst(before), ["lettore.zeta.scorrimento"], "che cosa è successo, prima di tutto")
            if isInterrupted { play.go(to: 1) }
            play.wait(40)
            XCTAssertEqual(play.said.dropFirst(before + 1).first, isInterrupted ? "lettore.zeta.istruzione" : "lettore.zeta.promemoria")
            XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
        }
    }

    /// VoiceOver spento a metà: senza i contenitori l'istruzione del segnalibro non parla di scrub, e si dice intera.
    func testVoiceOverTurnedOff_whereTheReminderTookThePlaceOfTheInstruction() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.segnalibro")
        XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
        play.wait(25)
        play.askAgain()
        XCTAssertTrue(play.hears("lettore.segnalibro.promemoria"), "chi è già nel testo")
        play.wait(12)
        play.turnVoiceOverOff()
        XCTAssertTrue(play.hears("lettore.segnalibro.istruzione"))
        XCTAssertEqual(play.said.suffix(2), ["imprevisto.voiceover_spento", "lettore.segnalibro.istruzione"])
    }

    /// Chi scrive il nome del segnalibro non si sente parlare sopra; ma se chiede, la guida risponde.
    func testWhoIsTyping_andAsks_isAnswered() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.segnalibro")
        XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
        play.wait(25)
        play.openBookmark()
        XCTAssertTrue(play.hears("lettore.segnalibro.finestra"))
        let before = play.said.count
        play.typeSlowly()
        play.wait(20)
        XCTAssertEqual(play.said.count, before)
        play.askAgain()
        play.wait(4)
        XCTAssertEqual(play.said.dropFirst(before), ["lettore.segnalibro.finestra"])
    }

    /// Zittito VoiceOver per confermare uno scrub che poi si è disfatto senza che il cursore arrivasse: il terzo scrub ha di nuovo la sua risposta.
    func testAThirdScrub_afterACursorThatNeverCame() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(20)
        play.scrub(isSecondThought: true)
        play.waitForTheSilencer()
        play.scrubLosingTheCursor()
        play.wait(1)
        play.scrub(isSecondThought: true)
        play.wait(5)
        XCTAssertEqual(play.said.last, "lettore.zeta.conferma", "basta il nome del comando")
        XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
    }

    /// Chi ha chiuso la guida ed è già altrove non la sente più, e la guida finisce subito.
    func testClosingTheGuide_whoMovesOn_isNotFollowed() throws {
        for moves in [0, 2] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            play.resume(at: "fine")
            XCTAssertTrue(play.hears("fine.scelte"))
            play.waitForTheChoices()
            for _ in 0..<moves { play.moveInTheHome(); play.wait(0.5) }
            XCTAssertEqual(play.isFinished, moves > 0, "chi è già altrove non aspetta")
            play.wait(15)
            XCTAssertEqual(play.said.contains("fine.saluto"), moves == 0, "il saluto è per chi resta")
            XCTAssertTrue(play.isFinished)
            XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
        }
    }

    // MARK: Scene a copione, dal giro del 19 dicembre 2026

    /// Chi passa ai comandi mentre la guida dice la dimensione del testo, o l'uscita, non si sente chiedere di passarci con lo scrub: né quando
    /// l'istruzione torna, né nel promemoria.
    func testWhoIsAlreadyInTheCommands_isNotAskedForTheScrub() throws {
        for step in ["lettore.dimensione", "lettore.uscita"] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            if step == "lettore.uscita" {
                // A documento chiuso l'uscita risulta già fatta: ci si arriva dalla nota.
                play.resume(at: "lettore.nota")
                XCTAssertTrue(play.hears("lettore.nota.istruzione"))
                play.wait(20)
                play.go(to: 2)
                XCTAssertTrue(play.hears("lettore.nota.trovata"))
                play.wait(12)
                play.jumpToTheCall()
            } else {
                play.resume(at: step)
            }
            XCTAssertTrue(play.hears(step + ".istruzione.prima"), "\(step): \(play.said.suffix(3))")
            play.wait(2)
            play.scrub(isSecondThought: true)       // fra i comandi mentre la guida lo spiega
            XCTAssertTrue(play.hears(step + ".istruzione" + GuideFloor.commandsSuffix), "\(step): \(play.said.suffix(3))")
            XCTAssertTrue(play.hears(step + ".promemoria" + GuideFloor.commandsSuffix), "\(step): \(play.said.suffix(3))")
            XCTAssertEqual(play.said.filter { $0.hasPrefix(step + ".istruzione") && !$0.hasSuffix(GuideFloor.commandsSuffix) }.count, 1,
                           "\(step): la forma che chiede lo scrub, una volta sola, a chi era nel testo")
            XCTAssertTrue(play.problems.isEmpty, "\(step): \(play.problems)")
        }
    }

    /// «Ora sei sulla frase che richiama la nota» solo a chi c'è; chi è già andato avanti sente che il salto l'aveva portato lì.
    func testTheCallConfirmation_saysWhereThePersonIs() throws {
        let conferma = "lettore.nota.conferma", altrove = "lettore.nota.conferma" + GuideFloor.elsewhereSuffix
        for movesOn in [false, true] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            play.resume(at: "lettore.nota")
            XCTAssertTrue(play.hears("lettore.nota.istruzione"))
            play.wait(20)
            play.go(to: 2)
            XCTAssertTrue(play.hears("lettore.nota.trovata"))
            play.wait(12)
            play.jumpToTheCall()
            if movesOn { play.wait(1); play.go(to: 3) }
            XCTAssertTrue(play.hears(movesOn ? altrove : conferma), "\(movesOn): \(play.said.suffix(3))")
            XCTAssertFalse(play.said.contains(movesOn ? conferma : altrove))
            XCTAssertTrue(play.problems.isEmpty, "\(movesOn): \(play.problems)")
        }
    }

    /// «Con questo pulsante importi…» solo a chi è ancora su «Importa un documento».
    func testTheImportConfirmation_saysWhereThePersonIs() throws {
        let conferma = "home.importa.conferma", altrove = "home.importa.conferma" + GuideFloor.elsewhereSuffix
        for movesOn in [false, true] {
            let play = try Play(seed: 1, .init(lostCursors: 0))
            play.resume(at: "home.importa")
            XCTAssertTrue(play.hears("home.importa.istruzione"))
            play.wait(10)
            play.goInTheHome(to: 5)     // «Importa un documento»
            if movesOn { play.wait(1); play.goInTheHome(to: 4) }
            XCTAssertTrue(play.hears(movesOn ? altrove : conferma), "\(movesOn): \(play.said.suffix(3))")
            XCTAssertFalse(play.said.contains(movesOn ? conferma : altrove))
            XCTAssertTrue(play.problems.isEmpty, "\(movesOn): \(play.problems)")
        }
    }

    /// Dopo una pausa la persona chiede di riprendere, la guida zittisce VoiceOver, e lei si muove nel testo prima che la guida cominci: sta
    /// esplorando, e il suo è anche l'errore che l'istruzione voleva evitare. La spiegazione non taglia VoiceOver una seconda volta.
    func testAMistakeMadeWhileExploring_doesNotSilenceVoiceOverTwice() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(3)
        play.tapMagically()         // pausa
        play.wait(2)
        play.tapMagically()         // riprendi: VoiceOver si zittisce per ridire l'istruzione
        play.waitForTheSilencer()
        play.go(to: 1)
        play.wait(0.5)
        play.go(to: 2)
        play.wait(30)
        XCTAssertTrue(base(play.said).contains("lettore.zeta.scorrimento"), "\(play.said.suffix(3))")
        XCTAssertTrue(play.problems.isEmpty, "\(play.problems)")
    }

    /// La finestra del segnalibro chiusa e riaperta mentre la guida ne dice ancora la frase: il cursore che arriva nella finestra riaperta non è
    /// un gesto, e la frase resta la risposta alla finestra, con la sua precedenza.
    func testTheBookmarkWindow_closedAndReopenedWhileItsSentencePlays() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            play.resume(at: "lettore.segnalibro")
            XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
            play.wait(25)
            play.openBookmark()
            XCTAssertTrue(play.hears("lettore.segnalibro.finestra"))
            play.wait(1.5)
            play.closeBookmark()
            play.wait(0.4)
            play.openBookmark()
            play.wait(20)
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems)")
        }
    }

    // MARK: Scene a copione della prima revisione indipendente del giro del 19 dicembre 2026 (scritte dal revisore nel suo banco)

    /// I nomi delle frasi senza la forma `.prima`.
    private func base<S: Sequence>(_ ids: S) -> [String] where S.Element == String {
        ids.map { $0.replacingOccurrences(of: Copione.firstMentionSuffix, with: "") }
    }

    /// «Ripeti», il tocco magico o il ritorno all'app al passo dello scrub, già sentito per intero; uno scorrimento mentre la guida ridice i
    /// contenitori: si spiega subito. Con e senza i contenitori già tornati una volta nel passo (il motore li rimette in coda una volta sola).
    func testAMistake_whileTheContainersAreSaidAgain_isExplained() throws {
        for via in ["Ripeti", "tocco magico", "ritorno all'app"] {
            for replayedBefore in [false, true] {
                for seed in UInt64(1)...3 {
                    let play = try Play(seed: seed, .init(lostCursors: 0))
                    let name = "\(via), contenitori già tornati \(replayedBefore), seme \(seed)"
                    play.resume(at: "lettore.zeta")
                    XCTAssertTrue(play.hears("lettore.contenitori"))
                    if replayedBefore {
                        play.wait(3)
                        play.go(to: 1)                              // qui non è un errore: l'istruzione non è cominciata
                        XCTAssertTrue(play.hears("lettore.contenitori", times: 2))
                    }
                    XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
                    play.wait(25)                                   // sentita per intero
                    switch via {
                    case "Ripeti": play.askAgain()
                    case "tocco magico": play.tapMagically()
                    default: play.goAway()
                    }
                    XCTAssertTrue(play.hears("lettore.contenitori", times: replayedBefore ? 3 : 2), name)
                    play.wait(4)
                    let before = play.said.count
                    play.go(to: 3)                                  // uno scorrimento mentre la guida ridice i contenitori
                    play.wait(70)
                    XCTAssertEqual(base(play.said.dropFirst(before)).first, "lettore.zeta.scorrimento", "\(name): lo scorrimento si spiega subito")
                    XCTAssertTrue(play.problems.isEmpty, "\(name): \(play.problems.map(\.rule))")
                }
            }
        }
    }

    /// Un secondo errore, dopo un primo spiegato per intero: detto al posto dell'istruzione e interrotto, al suo posto torna l'istruzione.
    func testASecondMistake_explainedAndInterrupted_bringsBackTheInstruction() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.scorri")                           // il cursore del documento riaperto si posa qui, non allo scrub
        XCTAssertTrue(play.hears("lettore.scorri.istruzione"))
        play.wait(12)
        play.go(to: 1)
        play.wait(1)
        play.go(to: 2)
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(25)                                               // sentita per intero
        play.go(to: 3)                                              // primo errore
        XCTAssertTrue(play.hears("lettore.zeta.scorrimento"))
        play.wait(25)                                               // spiegato per intero; passa il riposo del motore
        play.askAgain()
        XCTAssertTrue(play.hears("lettore.zeta.istruzione", times: 2))
        play.wait(2)
        let before = play.said.count
        play.go(to: 4)                                              // secondo errore, durante l'istruzione
        XCTAssertTrue(play.hears("lettore.zeta.scorrimento", times: 2))
        play.wait(2)
        play.go(to: 1)                                              // e interrompe la spiegazione
        play.wait(40)
        XCTAssertEqual(Array(base(play.said.dropFirst(before)).prefix(2)), ["lettore.zeta.scorrimento", "lettore.zeta.istruzione"])
    }

    /// La finestra del segnalibro aperta durante l'istruzione e chiusa subito; la spiegazione interrotta da un passo nel testo: a chi è nel
    /// testo torna il promemoria, non «torna al testo con lo scrub». (Con 0,3 s di finestra il banco, che legge lo stato ogni mezzo secondo,
    /// può non vederla; nell'app non è così.)
    func testTheBookmarkWindowCancelledDuringTheInstruction_thenTheExplanationInterrupted() throws {
        for seed in UInt64(1)...8 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            play.resume(at: "lettore.segnalibro")
            XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
            play.wait(3)
            play.openBookmark()
            play.wait(0.3)
            play.closeBookmark()
            for _ in 0..<300 where !play.said.contains(where: { $0.hasPrefix("lettore.segnalibro.annullato") }) { play.wait(0.1) }
            play.wait(1.5)
            let before = play.said.count
            play.go(to: 2)
            play.wait(40)
            XCTAssertFalse(base(play.said.dropFirst(before)).contains("lettore.segnalibro.istruzione"), "seme \(seed): «torna al testo con lo scrub» a chi è nel testo")
        }
    }

    /// Chi chiude la finestra del segnalibro senza salvare per tre volte sente la spiegazione due volte, comunque vada la prima: con l'istruzione
    /// già sentita; al posto dell'istruzione, e interrotta da un passo nel testo; e poi con una pausa durante il promemoria che torna al suo turno,
    /// e che rimette in coda la voce già detta (22 dicembre 2026, semi 3354 e 7776 delle 20.000 guide piene di errori: quella voce si saltava, il
    /// motore la toglieva dal conto, e le spiegazioni erano tre).
    func testTheBookmarkWindowCancelledThreeTimes_isExplainedTwice() throws {
        for (wait, isPausing) in [(25.0, false), (3, false), (3, true)] {
            for seed in UInt64(1)...6 {
                let play = try Play(seed: seed, .init(lostCursors: 0))
                play.resume(at: "lettore.segnalibro")
                XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
                play.wait(wait)
                var explained: [Int] = []
                for time in 1...3 {
                    let before = play.said.count
                    play.openBookmark()
                    play.wait(2)
                    play.closeBookmark()
                    if time == 1 {
                        XCTAssertTrue(play.hears("lettore.segnalibro.annullato"), "seme \(seed): \(play.said.suffix(4))")
                        play.wait(1.5)
                        play.go(to: 2)
                        if isPausing {
                            XCTAssertTrue(play.hears("lettore.segnalibro.promemoria.prima"), "seme \(seed): \(play.said.suffix(4))")
                            play.wait(5)
                            play.tapMagically()                 // pausa
                            play.wait(1.5)
                            play.tapMagically()                 // riprende
                        }
                    }
                    play.wait(30)
                    explained.append(play.said.dropFirst(before).filter { $0.hasPrefix("lettore.segnalibro.annullato") }.count)
                }
                XCTAssertEqual(explained, [1, 1, 0], "\(wait) s, pausa \(isPausing), seme \(seed): \(play.said)")
                XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
            }
        }
    }

    /// Una pausa (tocco magico) mentre la guida spiega l'errore al posto dell'istruzione: alla ripresa si ridice la spiegazione.
    func testAPause_duringTheExplanationThatTookThePlaceOfTheInstruction() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(7)                                                // lo scrub è già nominato per intero
        let before = play.said.count
        play.go(to: 3)                                              // errore durante l'istruzione
        play.wait(4)
        XCTAssertEqual(base(play.said.dropFirst(before)), ["lettore.zeta.scorrimento"])
        play.tapMagically()                                         // pausa
        play.wait(3)
        play.tapMagically()                                         // riprende
        play.wait(30)
        XCTAssertEqual(Array(base(play.said.dropFirst(before)).prefix(2)), ["lettore.zeta.scorrimento", "lettore.zeta.scorrimento"], "si ridice la spiegazione")
    }

    /// Una frase sentita per intero nella forma `.prima`, ripetuta, si ridice uguale.
    func testAFirstMentionHeardInFull_isRepeatedTheSame() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.segnalibro")
        XCTAssertTrue(play.hears("lettore.segnalibro.istruzione.prima"))
        play.wait(25)                                               // sentita per intero
        play.scrub(isSecondThought: true)                           // nella barra dei comandi
        play.wait(8)
        let before = play.said.count
        play.askAgain()
        play.wait(25)
        XCTAssertEqual(play.said.dropFirst(before).first, "lettore.segnalibro.istruzione.prima", "ripetuta, si ridice uguale")
    }

    /// Lo scrub fatto poco prima che l'istruzione lo nomini per intero: la prima frase dopo che lo nomina lo dice per intero.
    func testAScrubJustBeforeTheNameIsSaid() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(4.5)
        play.scrub(isSecondThought: true)
        play.wait(60)
        XCTAssertTrue(play.said.contains("lettore.ritorno.istruzione.prima"), "\(play.said)")
    }

    /// Un passo nel testo nei tre secondi dopo una rotazione: l'app non lo distingue dal cursore che si ripresenta, e non lo spiega come un
    /// errore (limite dichiarato); nessuna regola si rompe.
    func testAMoveJustAfterARotation() throws {
        let play = try Play(seed: 1, .init(lostCursors: 0))
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(7)
        play.rotate()
        play.wait(1.5)
        play.go(to: 3)
        play.wait(40)
        XCTAssertTrue(play.problems.isEmpty, "\(play.problems.map(\.rule))")
    }

    // MARK: - Le scene della seconda revisione (giro «la guida, chiusura e test esterno», 19 dicembre 2026)

    /// Chi esplora mentre la guida aspetta di ridire i CONTENITORI (dopo il tocco magico a voce ferma, o «Ripeti», a istruzione già sentita):
    /// il suo passo è anche l'errore, e la spiegazione prende il posto dei contenitori. VoiceOver non si taglia una seconda volta (m1-bis).
    func testWhoExploresBeforeTheContainersAreSaidAgain_isNotSilencedTwice() throws {
        var outcomes: [String] = []
        var broken = 0
        for via in ["tocco magico", "Ripeti"] {
            for seed in UInt64(1)...6 {
                let play = try Play(seed: seed, .init(lostCursors: 0))
                play.resume(at: "lettore.zeta")
                XCTAssertTrue(play.hears("lettore.contenitori"))
                XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
                play.wait(25)                                   // sentita per intero
                if via == "Ripeti" { play.askAgain() } else { play.tapAsThePerson() }
                play.waitForTheSilencer()                       // la guida zittisce VoiceOver per ridire i contenitori
                let before = play.said.count
                play.go(to: 1)                                  // e la persona si muove prima che comincino: esplora, ed è l'errore
                play.wait(45)
                let after = Array(play.said.dropFirst(before))
                let rules = play.problems.map { "\($0.rule): \($0.detail)" }
                if !play.problems.isEmpty { broken += 1 }
                outcomes.append("\(via), seme \(seed): \(after.prefix(3)) | \(rules)")
            }
        }
        XCTAssertEqual(broken, 0, "\(broken) corse su 12 con regole rotte:\n" + outcomes.joined(separator: "\n"))
    }

    /// Al passo dello scrub, con l'istruzione già sentita per intero e poi ridetta dai CONTENITORI: il primo errore è adesso, mentre la guida li
    /// ridice, e la sua spiegazione ne prende il posto; poi viene la seconda parte dell'istruzione. Torna quante frasi si erano già dette, e
    /// l'ora dell'errore. `isAskingDuring`: a ridirla dai contenitori è «Ripeti», mentre la guida la dice; e toglie dalla coda del motore la voce
    /// del cursore che si era posato da sé sul documento riaperto, contata e mai detta.
    private func explainInPlaceOfTheContainers(_ play: Play, seed: UInt64, isAskingDuring: Bool = false) -> (before: Int, at: TimeInterval) {
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.contenitori"))
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        if isAskingDuring {
            play.wait(1.5)
            play.askAgain()
        } else {
            play.wait(25)                                       // sentita per intero
            play.tapAsThePerson()                               // il tocco magico a voce ferma: si ridice dai contenitori
        }
        XCTAssertTrue(play.hears("lettore.contenitori", times: 2))
        play.wait(4)
        let before = play.said.count, at = play.benchTime
        play.go(to: 3)
        XCTAssertTrue(play.hears("lettore.zeta.istruzione", times: 2), "seme \(seed): \(play.said.suffix(4))")
        XCTAssertEqual(base(play.said.dropFirst(before)), ["lettore.zeta.scorrimento", "lettore.zeta.istruzione"], "seme \(seed)")
        return (before, at)
    }

    /// La spiegazione detta al posto dei CONTENITORI conta per il motore come una delle due spiegazioni del passo, e fa partire il suo riposo di
    /// 20 secondi. La sua voce è ancora nella coda del motore, ma è già detta: un secondo errore durante l'istruzione che segue, nel riposo, non
    /// la fa tornare davanti; e se l'istruzione arriva in fondo, quella voce saltata non esce dal conto. Su tre errori se ne spiegano due, mai
    /// tre (m2-bis del giro del 19 dicembre 2026, curato il 22: la regola ricorda le spiegazioni già dette, finché un errore fatto passato il
    /// riposo non ne rende dovuta un'altra).
    func testAnExplanationSaidInPlaceOfTheContainers_countsForTheEngine() throws {
        var outcomes: [String] = []
        var broken = 0
        for (pause, second, answer) in [(1.5, "durante l'istruzione, nel riposo", "lettore.zeta.istruzione"),
                                        (30, "dopo l'istruzione sentita per intero", "lettore.zeta.scorrimento")] {
            for seed in UInt64(1)...6 {
                let play = try Play(seed: seed, .init(lostCursors: 0))
                var times: [String] = []
                play.onGuideStart = { clip, at in times.append(String(format: "%@ a %.1f s", clip, at)) }
                let first = explainInPlaceOfTheContainers(play, seed: seed)
                play.wait(pause)
                let before = play.said.count
                play.go(to: 2)                                  // secondo errore
                play.wait(45)
                XCTAssertEqual(base(play.said.dropFirst(before)).first, answer, "secondo errore \(second), seme \(seed)")
                play.go(to: 4)                                  // terzo errore, ben dopo il riposo
                play.wait(45)
                let explanations = play.said.dropFirst(first.before).filter { $0.hasPrefix("lettore.zeta.scorrimento") }.count
                outcomes.append(String(format: "secondo errore %@, seme %d: primo errore a %.1f s, spiegazioni %d: %@", second, seed, first.at,
                                       explanations, "\(times.filter { $0.hasPrefix("lettore.zeta.scorrimento") })"))
                if explanations != 2 { broken += 1 }
            }
        }
        XCTAssertEqual(broken, 0, "non due spiegazioni dello scorrimento nel passo in \(broken) corse su 12:\n" + outcomes.joined(separator: "\n"))
    }

    /// Le due spiegazioni del passo, la seconda al posto dei contenitori: la sua voce resta nella coda del motore, e comincia la seconda parte
    /// dell'istruzione. Torna quante frasi si erano dette prima di risentirla dai contenitori.
    private func spendBothExplanations(_ play: Play, seed: UInt64) -> Int {
        play.resume(at: "lettore.zeta")
        XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
        play.wait(25)
        play.go(to: 1)                                          // la prima
        XCTAssertTrue(play.hears("lettore.zeta.scorrimento"))
        play.wait(25)
        let before = play.said.count
        play.tapAsThePerson()
        XCTAssertTrue(play.hears("lettore.contenitori", times: 2))
        play.wait(4)
        play.go(to: 3)                                          // la seconda, al posto dei contenitori
        XCTAssertTrue(play.hears("lettore.zeta.istruzione", times: 2), "seme \(seed): \(play.said.suffix(4))")
        return before
    }

    /// Spese le due spiegazioni, la voce ancora in coda non è una terza, né davanti all'istruzione che un altro errore interrompe, né al suo
    /// turno, quando un errore ancora interrompe l'istruzione ridetta.
    func testAVoiceAlreadySaid_isNotAThirdExplanation() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            let before = spendBothExplanations(play, seed: seed)
            play.wait(1.5)
            play.go(to: 2)
            XCTAssertTrue(play.hears("lettore.zeta.istruzione", times: 3), "seme \(seed): \(play.said.suffix(4))")
            play.wait(1.5)
            play.go(to: 4)
            play.wait(20)
            XCTAssertEqual(base(play.said.dropFirst(before)), ["lettore.contenitori", "lettore.zeta.scorrimento", "lettore.zeta.istruzione",
                                                               "lettore.zeta.istruzione"], "seme \(seed)")
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
        }
    }

    /// E chi, spese le due spiegazioni, si muove ancora nel testo sente il promemoria circa venticinque secondi dopo: il motore le ha nel conto, e
    /// non rimette in coda una voce che la regola poi salta, e che farebbe ricominciare l'attesa (22 dicembre 2026: senza il conto, quaranta).
    func testAfterTwoExplanations_theReminderComesOnTime() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            _ = spendBothExplanations(play, seed: seed)
            play.wait(30)                                       // l'istruzione è finita, e la voce già detta ha avuto il suo turno
            play.go(to: 2)
            play.wait(32)
            XCTAssertEqual(play.said.last, "lettore.zeta.promemoria", "seme \(seed): \(play.said.suffix(4))")
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
        }
    }

    /// La spiegazione fermata da una pausa riparte da capo, e conta una volta sola: il secondo errore ha ancora la sua.
    func testAnExplanationRestartedAfterAPause_countsOnce() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            play.resume(at: "lettore.zeta")
            XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
            play.wait(25)
            let before = play.said.count
            play.go(to: 3)
            play.wait(7)                                        // la spiegazione è cominciata
            play.tapMagically()                                 // pausa
            play.wait(3)
            play.tapMagically()                                 // riprende
            play.wait(20)
            XCTAssertEqual(base(play.said.dropFirst(before)), ["lettore.zeta.scorrimento", "lettore.zeta.scorrimento"], "seme \(seed)")
            play.go(to: 1)
            play.wait(15)
            XCTAssertEqual(base(play.said.dropFirst(before + 2)).first, "lettore.zeta.scorrimento", "seme \(seed)")
        }
    }

    /// Ma una spiegazione NUOVA si dice: il secondo errore, fatto fuori dal riposo del motore, durante la seconda parte dell'istruzione, ha la
    /// sua, anche se la prima l'aveva detta la guida al posto dei contenitori (seme 2498 delle 27.000, terza revisione del giro del 19 dicembre
    /// 2026: una memoria che riconosceva la spiegazione dal solo nome la toglieva).
    func testANewMistake_afterAnExplanationSaidInPlaceOfTheContainers_isExplained() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            let first = explainInPlaceOfTheContainers(play, seed: seed)
            play.wait(max(0.5, first.at + 20.5 - play.benchTime))
            let before = play.said.count
            play.go(to: 2)
            play.wait(15)
            XCTAssertEqual(base(play.said.dropFirst(before)).first, "lettore.zeta.scorrimento", "seme \(seed)")
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
        }
    }

    /// Il motore può averne contata una che nessuno ha sentito: con quella detta al posto dei contenitori il suo conto è già a due, e in coda non
    /// ne mette più. Ma la persona ne ha sentita una sola, e il suo secondo errore, passato il riposo, si spiega: durante l'istruzione, con la
    /// voce che è ancora in coda; e dopo, quando quella voce è stata saltata. Al terzo errore niente, sono due (22 dicembre 2026: una memoria
    /// più semplice, che si fidava del conto del motore, su 6.000 guide piene di errori toglieva 40 spiegazioni dovute).
    func testAnExplanationCountedAndNeverSaid_doesNotTakeTheSecondAway() throws {
        for (rest, second) in [(20.5, "durante l'istruzione"), (45, "dopo l'istruzione sentita per intero")] {
            for seed in UInt64(1)...6 {
                let play = try Play(seed: seed, .init(lostCursors: 0))
                let first = explainInPlaceOfTheContainers(play, seed: seed, isAskingDuring: true)
                play.wait(max(0.5, first.at + rest - play.benchTime))
                let before = play.said.count
                play.go(to: 2)
                play.wait(15)
                XCTAssertEqual(base(play.said.dropFirst(before)).first, "lettore.zeta.scorrimento", "secondo errore \(second), seme \(seed)")
                play.wait(45)
                play.go(to: 4)
                play.wait(45)
                XCTAssertEqual(play.said.dropFirst(first.before).filter { $0.hasPrefix("lettore.zeta.scorrimento") }.count, 2,
                               "secondo errore \(second), seme \(seed): \(play.said.dropFirst(first.before))")
                XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
            }
        }
    }

    /// Le due spiegazioni dette al posto dell'istruzione, e la seconda interrotta da un gesto: torna l'istruzione, al turno della voce già detta.
    private func hearTheInstructionAtTheTurnOfAnExplanation(_ play: Play, seed: UInt64) {
        let first = explainInPlaceOfTheContainers(play, seed: seed)
        play.wait(max(0.5, first.at + 20.5 - play.benchTime))
        play.go(to: 2)                                          // la seconda spiegazione, al posto dell'istruzione
        XCTAssertTrue(play.hears("lettore.zeta.scorrimento", times: 2), "seme \(seed): \(play.said.suffix(4))")
        play.wait(3)
        play.go(to: 4)                                          // la interrompe
        XCTAssertTrue(play.hears("lettore.zeta.istruzione", times: 3), "seme \(seed): \(play.said.suffix(4))")
        play.wait(3)
    }

    /// Chi esce dall'app mentre risente l'istruzione al turno di una spiegazione già detta, al ritorno la risente: prima sentiva «Riprendiamo la
    /// guida» e poi più niente fino al promemoria (seme 1391 delle guide piene di errori, 22 dicembre 2026; curato il 28).
    func testLeavingTheApp_duringTheInstructionSaidAtTheTurnOfAnExplanation() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            hearTheInstructionAtTheTurnOfAnExplanation(play, seed: seed)
            let before = play.said.count
            play.goAway()
            play.wait(40)
            XCTAssertEqual(base(play.said.dropFirst(before)).prefix(2), ["imprevisto.ripresa", "lettore.zeta.istruzione"], "seme \(seed)")
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
        }
    }

    /// Una spiegazione messa in coda e mai detta non conta (28 dicembre 2026). In una guida ripresa allo scrub il cursore si posa da sé sul testo,
    /// e per il motore è un errore; poi la persona ne fa due veri, a trenta secondi: si spiegano tutt'e due. Il terzo no.
    func testTwoMistakesInAResumedGuide_areBothExplained() throws {
        for isHeardFirst in [false, true] {
            for seed in UInt64(1)...6 {
                let play = try Play(seed: seed, .init(lostCursors: 0))
                play.resume(at: "lettore.zeta")
                XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
                play.wait(isHeardFirst ? 25 : 7)
                var explained: [Int] = []
                for element in [3, 1, 4] {
                    let before = play.said.count
                    play.go(to: element)
                    play.wait(30)
                    explained.append(play.said.dropFirst(before).filter { $0.hasPrefix("lettore.zeta.scorrimento") }.count)
                }
                XCTAssertEqual(explained, [1, 1, 0], "istruzione sentita prima \(isHeardFirst), seme \(seed): \(play.said)")
                XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
            }
        }
    }

    /// Una pausa rimette in coda la voce già detta, che non è una terza spiegazione: chi fa riprendere la guida risente l'istruzione che aveva
    /// fermato (seme 886 delle 6.000 guide piene di errori, 22 dicembre 2026).
    func testAVoiceWhoseTurnWentToTheInstruction_isNotAThirdExplanation() throws {
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            hearTheInstructionAtTheTurnOfAnExplanation(play, seed: seed)
            let before = play.said.count
            play.tapAsThePerson()                               // la pausa
            play.wait(0.5)
            play.go(to: 5)                                      // intanto si muove nel testo
            play.wait(12)
            if play.said.count == before { play.tapAsThePerson() }     // fa riprendere la guida, se la persona simulata non l'ha già fatto da sé
            play.wait(30)
            XCTAssertEqual(base(play.said.dropFirst(before)), ["lettore.zeta.istruzione"], "seme \(seed)")
            XCTAssertTrue(play.problems.isEmpty, "seme \(seed): \(play.problems.map { "\($0.rule): \($0.detail)" })")
        }
    }

    /// Lo stesso sulla strada di prima: l'errore al posto della SECONDA parte dell'istruzione; al più due spiegazioni nel passo.
    func testAnExplanationSaidInPlaceOfTheInstruction_countsForTheEngine() throws {
        var outcomes: [String] = []
        var broken = 0
        for seed in UInt64(1)...6 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            play.resume(at: "lettore.zeta")
            XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
            play.wait(3)
            let before = play.said.count
            play.go(to: 3)                                      // primo errore, durante l'istruzione
            play.wait(18)
            play.go(to: 2)                                      // secondo errore, entro il riposo
            play.wait(45)
            play.go(to: 4)                                      // terzo errore, ben dopo
            play.wait(45)
            let explanations = play.said.dropFirst(before).filter { $0.hasPrefix("lettore.zeta.scorrimento") }.count
            outcomes.append("seme \(seed): spiegazioni \(explanations)")
            if explanations > 2 { broken += 1 }
        }
        XCTAssertEqual(broken, 0, "più di due spiegazioni dello scorrimento nel passo in \(broken) corse su 6:\n" + outcomes.joined(separator: "\n"))
    }

    /// Il secondo errore interrompe la spiegazione detta al posto dell'istruzione, e al suo posto torna l'istruzione, su dodici semi: le
    /// notifiche del cursore arrivano in un ordine qualunque (il 70 per cento delle volte prima una vuota). La stessa scena della prima
    /// revisione col seme 1 soltanto passava per caso (m3-bis, chiuso dalla terza revisione: la fermata di VoiceOver non si prende per una
    /// pausa, e il giudice non conta come dovuta, dentro il riposo del motore, la voce in coda già detta al posto di una frase).
    func testASecondMistake_explainedAndInterrupted_bringsBackTheInstruction_onTwelveSeeds() throws {
        var outcomes: [String] = []
        var broken = 0
        for seed in UInt64(1)...12 {
            let play = try Play(seed: seed, .init(lostCursors: 0))
            play.resume(at: "lettore.scorri")
            XCTAssertTrue(play.hears("lettore.scorri.istruzione"))
            play.wait(12)
            play.go(to: 1)
            play.wait(1)
            play.go(to: 2)
            XCTAssertTrue(play.hears("lettore.zeta.istruzione"))
            play.wait(25)
            play.go(to: 3)
            XCTAssertTrue(play.hears("lettore.zeta.scorrimento"))
            play.wait(25)
            play.askAgain()
            XCTAssertTrue(play.hears("lettore.zeta.istruzione", times: 2))
            play.wait(2)
            let before = play.said.count
            play.go(to: 4)
            XCTAssertTrue(play.hears("lettore.zeta.scorrimento", times: 2))
            play.wait(2)
            play.go(to: 1)
            play.wait(40)
            let after = Array(base(play.said.dropFirst(before)).prefix(2))
            if after != ["lettore.zeta.scorrimento", "lettore.zeta.istruzione"] { broken += 1 }
            outcomes.append("seme \(seed): \(after)")
        }
        XCTAssertEqual(broken, 0, "dopo la spiegazione interrotta non torna l'istruzione in \(broken) corse su 12:\n" + outcomes.joined(separator: "\n"))
    }

    /// Le stesse regole non le rispetterebbe chiunque: con un cancello che apre subito le violazioni si vedono.
    func testTheRulesCatchAGateThatNeverWaits() throws {
        var rules: Set<String> = []
        for seed in 1...12 {
            let play = try Play(seed: UInt64(seed), .init(isCareless: true))
            play.run()
            rules.formUnion(play.problems.map(\.rule))
        }
        XCTAssertTrue(rules.isSuperset(of: ["voci sovrapposte", "volume abbassato"]), "\(rules)")
    }
}

// MARK: - L'orologio e i dadi

@MainActor
private final class PlayClock: GuideClock {
    private(set) var now: TimeInterval = 100
    private var timers: [(id: Int, at: TimeInterval, block: () -> Void)] = []
    private var nextId = 0

    nonisolated final class Timer: GuideTimer {
        let stop: () -> Void
        init(_ stop: @escaping () -> Void) { self.stop = stop }
        func cancel() { stop() }
    }

    @discardableResult
    func after(_ seconds: TimeInterval, _ block: @escaping () -> Void) -> () -> Void {
        let id = nextId
        nextId += 1
        timers.append((id, now + max(1e-6, seconds), block))
        return { [weak self] in self?.timers.removeAll { $0.id == id } }
    }

    @discardableResult
    func schedule(after seconds: TimeInterval, _ block: @escaping () -> Void) -> GuideTimer { Timer(after(seconds, block)) }

    func advance(_ seconds: TimeInterval) {
        let target = now + seconds
        while let next = timers.filter({ $0.at <= target }).min(by: { ($0.at, $0.id) < ($1.at, $1.id) }) {
            timers.removeAll { $0.id == next.id }
            now = max(now, next.at)
            next.block()
        }
        now = target
    }
}

private struct Dice: RandomNumberGenerator {
    private var state: UInt64
    init(_ seed: UInt64) { state = (seed &* 0x9E37_79B9_7F4A_7C15) | 1 }
    mutating func next() -> UInt64 { state ^= state << 13; state ^= state >> 7; state ^= state << 17; return state }
    mutating func between(_ a: Double, _ b: Double) -> Double { Double.random(in: a...b, using: &self) }
    mutating func chance(_ p: Double) -> Bool { between(0, 1) < p }
}

// MARK: - VoiceOver che parla

/// Un elemento dell'app: il testo che VoiceOver ne dice, quanto dice dopo (ruolo, suggerimento, azioni), e dove sta.
private struct PlayElement {
    enum Place { case home, text, bar, window, outside }
    let label: String
    let place: Place
    var tail = 60
    var traits: UIAccessibilityTraits = .staticText
    var isNote = false
    var isPanelText = false
    var speech: GuideEssentialSpeech { GuideEssentialSpeech(label: label, value: nil, traits: traits) }
}

@MainActor
private final class PlayVoiceOver {

    struct Utterance {
        let text: String
        let start: TimeInterval
        let essentialEnd: TimeInterval
        let textEnd: TimeInterval
        let end: TimeInterval
        var isMute = false
        /// L'app ne sa già l'esito.
        var isReported = false
        /// Il nome di un'azione sfogliata col rotore.
        var isAction = false
        /// Detta senza che il cursore si sposti, ma l'app sa perché (una scheda attivata).
        var isUnannounced = false
    }

    private let clock: PlayClock
    private let rate: Double
    private let meter: Double?
    weak var gate: GuideVoiceOverGateIOS?
    private(set) var current: Utterance?
    /// Quando VoiceOver ha finito l'ultima parlata, anche muta (la sua sessione audio resta attiva un altro secondo), e se era il nome
    /// di un'azione.
    private(set) var lastEnd: TimeInterval = 0
    private(set) var lastWasAction = false
    /// L'ultima parlata non muta, coi tempi che avrebbe avuto da sé.
    private(set) var lastSpoken: Utterance?
    private var queue: [(text: String, isReported: Bool)] = []
    /// L'elemento da ridire dopo l'orientamento.
    private var afterTurning: PlayElement?
    private var stop: (() -> Void)?
    /// Dopo quanto arriva la misura di un testo.
    var measureDelay: () -> TimeInterval = { 0.05 }
    /// È arrivato lo zittitore; ha interrotto una parlata.
    var onSilencer: (() -> Void)?
    var onCut: ((Utterance) -> Void)?

    init(_ clock: PlayClock, rate: Double, meter: Double?) {
        self.clock = clock
        self.rate = rate
        self.meter = meter
    }

    var isSpeaking: Bool { current.map { !$0.isMute } ?? false }

    /// Le cifre si leggono per esteso: ognuna vale tre caratteri (una nota con date e articoli dura il doppio del suo testo).
    private func length(_ text: String) -> TimeInterval { text.reduce(0.0) { $0 + ($1.isNumber ? 3 : 1) } / rate }

    /// La sintesi in memoria: la stessa voce, con l'errore dato.
    func measure(_ text: String, _ done: @escaping (GuideSpeechMeter.Measure?) -> Void) {
        let measure = meter.map { GuideSpeechMeter.Measure(spoken: length(text) * $0, silence: 3.9 / rate) }
        clock.after(measureDelay()) { done(measure) }
    }

    /// `appName`: al ritorno nell'app VoiceOver dice prima il suo nome, nella stessa parlata (misurato).
    func say(_ element: PlayElement, appName: String = "") {
        interrupt()
        let speech = element.speech
        let pause = 0.72 * 17.7 / rate
        let from = clock.now + (appName.isEmpty ? 0 : length(appName) + 0.2)
        let essential = from + length(speech.essential), text = from + length(speech.text)
        start(Utterance(text: speech.text, start: clock.now, essentialEnd: essential, textEnd: text,
                        end: element.tail == 0 ? text : text + pause + Double(element.tail) / rate))
    }

    /// VoiceOver tace: l'app non è più davanti.
    func hush() { interrupt() }

    /// Un'azione del rotore: VoiceOver ne dice il nome, il cursore resta dov'è, e l'app non riceve nessuna notifica.
    func sayAction(_ name: String) {
        interrupt()
        let end = clock.now + 0.2 + length(name)
        start(Utterance(text: name, start: clock.now, essentialEnd: end, textEnd: end, end: end, isAction: true))
    }

    /// Qualcosa che VoiceOver dice senza che il cursore si sposti: una scheda attivata.
    func sayUnannounced(_ text: String) {
        interrupt()
        let end = clock.now + 0.2 + length(text)
        start(Utterance(text: text, start: clock.now, essentialEnd: end, textEnd: end, end: end, isUnannounced: true))
    }

    /// L'interfaccia ha girato: VoiceOver dice l'orientamento, poi l'elemento sotto il cursore (misurato).
    func sayOrientation(then element: PlayElement) {
        interrupt()
        afterTurning = element
        let end = clock.now + 1.2
        start(Utterance(text: "Porta a destra", start: clock.now, essentialEnd: end, textEnd: end, end: end))
    }

    func post(_ text: String, _ priority: UIAccessibilityPriority) {
        if priority == .high {
            if let current, !current.isMute { onCut?(current) }
            onSilencer?()
            interrupt()
            start(mute(text))
        } else {
            // Un annuncio in coda fa risultare interrotti quelli che aspettavano già, anche se poi VoiceOver li dice tutti (misurato).
            for i in queue.indices where !queue[i].isReported {
                queue[i].isReported = true
                confirm(queue[i].text, false)
            }
            queue.append((text, false))
            speakQueue()
        }
    }

    private func mute(_ text: String, isReported: Bool = false) -> Utterance {
        Utterance(text: text, start: clock.now, essentialEnd: clock.now, textEnd: clock.now, end: clock.now + 0.05, isMute: true,
                  isReported: isReported)
    }

    private func start(_ u: Utterance) {
        current = u
        if !u.isMute { lastSpoken = u }
        stop = clock.after(u.end - clock.now) { [weak self] in
            guard let self, let u = self.current else { return }
            self.close(u)
            if let element = self.afterTurning { self.say(element); return }
            if u.isMute && !u.isReported { self.confirm(u.text, true) }
            self.speakQueue()
        }
    }

    private func close(_ u: Utterance) {
        current = nil
        lastEnd = clock.now
        lastWasAction = u.isAction
    }

    private func speakQueue() {
        guard current == nil, !queue.isEmpty else { return }
        let next = queue.removeFirst()
        start(mute(next.text, isReported: next.isReported))
    }

    /// Un gesto o un annuncio ad alta priorità: tace tutto, anche ciò che era in coda.
    private func interrupt() {
        stop?()
        stop = nil
        afterTurning = nil
        var dropped = queue
        if let current {
            if current.isMute { dropped.insert((current.text, current.isReported), at: 0) }
            close(current)
        }
        queue = []
        for announcement in dropped where !announcement.isReported { confirm(announcement.text, false) }
    }

    private func confirm(_ text: String, _ ok: Bool) {
        clock.after(0.005) { [weak self] in self?.gate?.announcementFinished(said: text, ok: ok) }
    }
}

// MARK: - La guida, l'app e la persona

@MainActor
private final class PlaySpeaker: GuideSpeaker {
    private let clock: PlayClock
    private var current: (id: String, done: (Bool) -> Void)?
    private var stopTimer: (() -> Void)?
    var onStart: ((String) -> Void)?
    var onEnd: ((_ clipId: String, _ isComplete: Bool) -> Void)?
    var isPlaying: Bool { current != nil }
    init(_ clock: PlayClock) { self.clock = clock }

    func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        current = (clip.clipId, finished)
        onStart?(clip.clipId)
        stopTimer = clock.after(Double(clip.displayText.count) / 14) { [weak self] in self?.close(true) }
    }

    func stop() { close(false) }

    private func close(_ isComplete: Bool) {
        guard let c = current else { return }
        stopTimer?()
        current = nil
        onEnd?(c.id, isComplete)
        c.done(isComplete)
    }
}

/// Il cancello che il motore vede: annota quando la guida chiede di parlare. Con `careless` apre subito, per la controprova.
private final class WatchedGate: GuideVoiceOverGate {
    let inner: GuideVoiceOverGateIOS
    let careless: Bool
    var onRequest: (() -> Void)?
    init(_ inner: GuideVoiceOverGateIOS, careless: Bool) { self.inner = inner; self.careless = careless }
    func whenQuiet(_ ready: @escaping () -> Void) {
        onRequest?()
        if careless { ready() } else { inner.whenQuiet(ready) }
    }
    func cancel() { inner.cancel() }
}

@MainActor
private final class Play: GuideHost {

    struct Settings {
        /// Quanto spesso la persona si muove mentre la guida ha qualcosa da dire, e quando tace: chi ha poca iniziativa sente i promemoria.
        var haste = 0.2
        var initiative = 0.5
        /// Quanto spesso, a guida zitta, la persona sfoglia col rotore le azioni dell'elemento.
        var curiosity = 0.0
        /// Quanto spesso il cursore chiesto dall'app non arriva.
        var lostCursors = 0.03
        /// La voce di VoiceOver, in caratteri al secondo.
        var rate = 17.7
        /// La misura di un testo in proporzione alla sua durata vera; `nil`: il sistema non la dà.
        var meter: Double? = 1
        /// Una misura su due arriva in ritardo, fino a tre secondi.
        var isLate = false
        /// Il cancello apre subito, per la controprova.
        var isCareless = false
    }

    struct Problem { let rule: String; let detail: String }

    private(set) var problems: [Problem] = []
    /// Le frasi cominciate, come le nomina il copione.
    private(set) var said: [String] = []
    private(set) var spoken = 0
    /// Le frasi che non valevano più: saltate, o con un'altra al loro posto.
    private(set) var skipped = 0
    private(set) var replaced = 0
    /// Le volte che la persona ha chiesto la voce della guida.
    private(set) var requests = 0
    /// I promemoria e gli aiuti detti.
    private(set) var reminders = 0
    /// Le frasi cominciate sopra il nome di un'azione che la persona sfogliava.
    private(set) var unknowable = 0

    private let settings: Settings
    private let clock = PlayClock()
    private let vo: PlayVoiceOver
    private let speaker: PlaySpeaker
    private let gate: GuideVoiceOverGateIOS
    private let watched: WatchedGate
    private var engine: GuideEngine!
    private var conversation: GuideConversation!
    private var dice: Dice

    // L'app.
    let platform: GuidePlatform
    private final class Switch { var isOn = true }
    private let voiceOver = Switch()
    var isVoiceOverRunning: Bool { voiceOver.isOn }
    private var state = GuideObservation()
    private var lastState: GuideObservation?
    private var cursor: PlayElement?
    private var pendingCursors = 0
    /// Il cursore che non arriva, o fuori dall'app: la guida non può saperlo, e aspetta la sua finestra.
    private var cursorWasLost = false
    private(set) var isFinished = false
    private var textIndex = 0, barIndex = 0, homeIndex = 0
    /// L'elemento su cui è arrivato l'ultimo salto dalla nota al richiamo.
    private var callIndex: Int?
    /// L'ultimo gesto della persona, o l'ultimo arrivo del cursore: prima di farne un altro ci vuole un attimo.
    private var lastGesture: TimeInterval = 0

    // Che cosa la persona ha chiesto e sentito.
    /// Ha chiesto la prossima frase, e da allora non ha spostato il cursore.
    private var hasAsked = true
    /// Se la richiesta vale ancora non si può dire: dopo una finestra il cursore non è arrivato e la persona si è mossa da sé, o il cursore
    /// di un gesto fatto prima della richiesta arriva dopo.
    private var isUnsure = false
    /// Le frasi che VoiceOver ha fermato a metà e che non sono ricominciate; tutte quelle cominciate, e quelle sentite per intero.
    private var stopped: Set<String> = []
    private var begun: Set<String> = []
    private var heard: Set<String> = []
    /// VoiceOver sta ricominciando a parlare proprio adesso.
    private var isVoiceOverTakingTheFloor = false
    /// L'ultima parlata che lo zittitore ha interrotto, finché la guida non parla.
    private var cut: (said: PlayVoiceOver.Utterance, at: TimeInterval)?
    /// La guida ha zittito VoiceOver per questa frase, che non è ancora cominciata; e la persona intanto si è mossa: sta esplorando.
    private var silencedFor: (clip: String, madeSense: Bool)?
    private var exploringBefore: (clip: String, madeSense: Bool)?
    /// Se nel frattempo la frase ha smesso di avere senso, o l'ha ritrovato, è successo un fatto nuovo.
    private func isExploring(before clip: String) -> Bool {
        exploringBefore.map { $0.clip == clip && $0.madeSense == makesSense(clip) } ?? false
    }
    /// VoiceOver ridice dove si è con parole che l'app non conosce (una rotazione, il ritorno all'app), e da quando.
    private var retoldAt: TimeInterval?
    /// Da quando, se la persona chiede la guida, quel discorso si può tagliare: VoiceOver deve averlo cominciato. E se l'ha chiesta.
    private var retellingBegins: TimeInterval = 0
    private var retellingWasDeclined = false
    private var isTurning = false
    /// Il cursore si è spostato nei tre secondi dopo una rotazione: l'app non sa se è la persona, e aspetta che VoiceOver finisca.
    private var turnedAt: TimeInterval = -10
    private var landedWhileTurning = false
    /// Un'istruzione già sentita può tornare: la persona l'ha chiesta, una frase è stata interrotta, o la guida riprende il filo.
    private var mayRepeat = true
    /// La persona ha chiesto, e la guida non ha ancora risposto, anche se intanto il cursore si è spostato.
    private var owesAnAnswer = true
    /// Ha fatto il gesto sbagliato dopo che la guida le aveva detto che cosa fare, e la guida non gliel'ha ancora spiegato.
    private var hasErred = false
    /// Uno scorrimento fatto dopo l'inizio dell'istruzione dello scrub, fuori dalle rotazioni, e non ancora spiegato: anche quando il motore,
    /// nel suo riposo di 20 secondi, non ne mette in coda la spiegazione, la spiegazione che arriva dopo è vera (seconda revisione del giro
    /// del 19 dicembre 2026, seme 2606: il giudice lo dimenticava).
    private var hasScrolledSinceExplanation = false
    /// La spiegazione detta al posto di una frase lascia in coda la voce del motore: da quando (dall'errore che spiega), e per quale passo. Uno
    /// spostamento rende dovuta la spiegazione se il motore la mette in coda adesso; se in coda c'è la voce già detta al posto di una frase, solo
    /// fuori dal riposo di 20 secondi, come vuole il contratto dell'errore (`GuideMistake`) (terza revisione del giro del 19 dicembre 2026, G3:
    /// semi 1676 e 2150). Al più due volte nel passo: contano quelle sentite (`explanationsHeard`), non quelle messe in coda (28 dicembre).
    private var staleExplanationSince: TimeInterval?
    private var lastQueuedErrorAt: TimeInterval?
    private var errorsStep: String?
    /// Quando è cominciata l'ultima spiegazione sentita di ogni errore. Per il motore il riposo vale dall'errore, che viene un poco prima.
    private var restSince: [String: TimeInterval] = [:]
    /// L'ultima volta che la persona ha chiesto la voce della guida, e quante volte ha aperto la finestra del segnalibro.
    private var lastRequestAt: TimeInterval = -10
    private var windowsOpened = 0
    /// I passi con un errore da spiegare dove il gesto giusto è già riuscito.
    private var doneSteps: Set<String> = []
    /// Quante volte la persona ha sentito ogni spiegazione di un errore: al più due, e dopo due nessun errore ne ha un'altra dovuta. Quella che
    /// riparte da capo dopo una pausa conta una volta sola (22 dicembre 2026: il giudice contava solo le voci messe in coda dal motore).
    private var explanationsHeard: [String: Int] = [:]
    private static let explanations: Set<String> = ["lettore.zeta.scorrimento", "lettore.segnalibro.annullato"]
    /// Quante volte un'istruzione interrotta è ricominciata da sé, dall'ultima richiesta.
    private var returns: [String: Int] = [:]
    /// Il cursore chiesto per ultimo: uno chiesto prima, e non ancora arrivato, non arriva più.
    private var lastAsked = 0
    /// La persona sta scrivendo il nome del segnalibro: VoiceOver dice i tasti, e l'app sa solo che il testo cambia.
    private var isTyping = false
    /// La finestra del segnalibro è aperta, ma il cursore deve ancora arrivarci.
    private var isWindowOpening = false
    /// L'avviso «si è aperta un'altra finestra», per quella aperta adesso, si è già sentito.
    private var isNoticeSaid = false
    /// I gesti che la persona ha già deciso e farà fra poco.
    private var plans = 0
    /// Quante volte la persona si è spostata da quando ha chiuso la guida.
    private var movesAfterClosing = 0

    // Gli istanti da cui si misurano le attese: l'ultimo fatto, l'ultima cosa che fa aspettare il cancello, la guida.
    private var lastChange: TimeInterval = 0
    private var lastDisturbance: TimeInterval = 0
    private var guideStart: TimeInterval = 0
    private var guideEnd: TimeInterval = 0
    private var requestedAt: TimeInterval = 0
    private var isWaiting = false

    private static let copione = try? Copione.bundled()
    private static let milestones: Set<String> = ["home.importa.aperto", "lettore.segnalibro.finestra", "lettore.nota.trovata"]

    private static let home = ["ScaboPDF", "Home", "Ricerca", "Impostazioni", "Affianca due documenti", "Importa un documento"]
        .map { PlayElement(label: $0, place: .home, traits: .button) }
    private static let bar = ["Indietro", "Layout di lettura, Lettura Continua", "Cerca nel libro", "Segnalibri", "Testo più piccolo",
                              "Testo più grande", "Pagina 1 di 3"].map { PlayElement(label: $0, place: .bar, traits: .button) }
    private static let text = [
        PlayElement(label: "Intestazione di livello 2. Il mulino e la sua ruota", place: .text),
        PlayElement(label: "Il mulino sta sulla riva del fiume, e la ruota gira anche di notte, quando in paese dormono tutti e sulla "
                    + "strada non passa nessuno.", place: .text),
        PlayElement(label: "Costruito nel 1874 e rifatto nel 1921, il mulino ha 3 piani e 12 finestre: vedi l'art. 2043 e la p. 118.",
                    place: .text, isNote: true),
        PlayElement(label: "La farina scende dal secondo piano in un sacco di tela, e chi passa la sente prima ancora di vederla.",
                    place: .text),
        PlayElement(label: "Intestazione di livello 2. La strada che dal mulino sale al paese, passando per il bosco di castagni", place: .text),
        PlayElement(label: "D'inverno la strada gela e il mugnaio scende col carretto vuoto, piano, tenendo l'asino per la cavezza. In cima "
                    + "lo aspettano in quattro o cinque, con i sacchi già pesati, e nessuno ha fretta di ripartire finché il sole non arriva "
                    + "sul tetto della chiesa. Poi si torna giù tutti insieme, e chi è più giovane porta il peso di chi è più vecchio; il "
                    + "cane va avanti, conosce la strada, e si ferma solo al ponte.", place: .text),
    ]
    private static let panel = PlayElement(
        label: "Guida: muoviti fra gli elementi finché VoiceOver dice il comando che cerchi, e fermati lì, senza attivarlo.", place: .home,
        tail: 0, isPanelText: true)

    init(seed: UInt64, _ settings: Settings) throws {
        self.settings = settings
        platform = seed % 2 == 0 ? .iphone : .ipad
        dice = Dice(seed)
        vo = PlayVoiceOver(clock, rate: settings.rate, meter: settings.meter)
        speaker = PlaySpeaker(clock)
        var environment = GuideVoiceOverGateIOS.Environment()
        let clock = clock, vo = vo
        environment.isVoiceOverRunning = { [voiceOver] in voiceOver.isOn }
        environment.now = { clock.now }
        environment.schedule = { seconds, block in clock.after(seconds, block) }
        environment.post = { text, priority in vo.post(text, priority) }
        environment.measure = { text, done in vo.measure(text, done) }
        gate = GuideVoiceOverGateIOS(environment: environment)
        vo.gate = gate
        state.screen = .home
        watched = WatchedGate(gate, careless: settings.isCareless)
        // Il motore, la voce e il cancello collegati come nell'app.
        let tap = GuideSpeakerTap(inner: speaker)
        let copione = try XCTUnwrap(Self.copione)
        engine = GuideEngine(copione: copione, platform: platform, voiceOver: true, host: self, speaker: tap, gate: watched, clock: clock)
        conversation = GuideConversation(engine: engine, copione: copione, gate: gate, speaker: tap, host: self,
                                         isReadingPanel: { [weak self] in self?.cursor?.isPanelText == true },
                                         isTyping: { [weak self] in self?.isTyping == true })
        gate.isFocusCurrent = { [weak self] in self?.isCursorInPlace ?? true }
        gate.refresh = { [weak self] in self?.changed() }
        // Le spie delle regole.
        watched.onRequest = { [weak self] in
            self?.requestedAt = clock.now
            self?.isWaiting = true
        }
        speaker.onStart = { [weak self] in
            self?.said.append($0)
            if let self { self.onGuideStart?($0, self.clock.now) }
            self?.guideStarts(Self.baseId($0))
        }
        speaker.onEnd = { [weak self] in self?.guideEnds(Self.baseId($0), isComplete: $1) }
        tap.log = { [weak self] event in
            if event.hasPrefix("voce:saltata:") { self?.guideSkips(Self.baseId(String(event.dropFirst("voce:saltata:".count)))) }
            if event.hasPrefix("voce:al-posto-di:") { self?.taken = Self.baseId(String(event.dropFirst("voce:al-posto-di:".count))) }
        }
        gate.trace = { [weak self] in self?.note("  cancello \($0)") }
        vo.onCut = { [weak self] in self?.voiceOverIsCut($0) }
        vo.onSilencer = { [weak self] in
            guard let self else { return }
            self.silencedFor = self.upcoming.map { ($0, self.makesSense($0)) }
        }
        if settings.isLate {
            vo.measureDelay = { [weak self] in self?.dice.chance(0.5) == true ? self!.dice.between(0.3, 3) : 0.05 }
        }
    }

    private static func baseId(_ clipId: String) -> String { clipId.replacingOccurrences(of: Copione.firstMentionSuffix, with: "") }

    private func report(_ rule: String, _ detail: String) {
        problems.append(Problem(rule: rule, detail: detail))
        note("*** \(rule): \(detail)")
    }

    /// La cronaca, se la si vuole.
    var chronicle: [String]?
    private func note(_ event: @autoclosure () -> String) {
        guard chronicle != nil else { return }
        chronicle?.append(String(format: "%8.2f  %@", clock.now - 100, event()))
    }

    // MARK: Le regole

    private enum Owed { case name, text, everything }

    /// Che cosa la persona deve poter sentire da VoiceOver prima della frase `clip`, secondo la decisione del maintainer.
    private func owed(before clip: String) -> Owed {
        if retoldAt != nil { return .everything }
        // Nella scelta dei file (un altro processo) l'app non sa che cosa VoiceOver dice: aspetta che finisca (giro del 19 dicembre 2026).
        if state.screen == .modal("documentPicker") { return .everything }
        if hasAsked { return .name }
        if isExploring(before: taken) || isExploring(before: clip) || cursor?.isPanelText == true || stopped.contains(clip) || Self.closing.contains(clip) { return .everything }
        if clip == "lettore.scorri.conferma" || clip == "lettore.nota.trovata" { return .text }
        return (Self.isAnswerOnly(clip) || Self.milestones.contains(clip)) && !isReminder ? .name : .everything
    }

    /// Le ultime parole della guida: la persona le ha chieste, ma appena si muove la parola è sua.
    private static let closing: Set<String> = ["fine.saluto", "imprevisto.uscita", "importa.errore"]

    /// Le frasi che rispondono a un fatto e basta: interrotte non tornano, e se il fatto si ripete la precedenza è di nuovo loro.
    private static func isAnswerOnly(_ said: String) -> Bool {
        let clip = GuideFloor.samePlaceless(said)       // la forma per il posto è la stessa frase
        let kind = String(clip.split(separator: ".").last ?? "")
        return clip == "fine.saluto" || clip == "importa.aperto" || clip.hasPrefix("imprevisto.")
            || ["conferma", "scorrimento", "annullato"].contains(kind)
    }

    /// La frase ha senso dove la persona è adesso? «Questa è una nota» su un paragrafo no; «torna al testo con lo scrub», nella finestra
    /// del segnalibro, nemmeno. L'istruzione delle note spiega il suono: sulla nota serve ancora a chi non l'ha sentita per intero.
    private func makesSense(_ clip: String) -> Bool {
        let isInWindow = state.screen == .modal("bookmarkEditor")
        let isOnNote = state.readerFocusIsNote && state.readerContainer == .text
        switch clip {
        // Dalla barra dei comandi, con la lettura ferma sulla nota: a chi preme «Ripeti», e il promemoria, che dice dove andare.
        case "lettore.nota.trovata": return isOnNote || (state.readerFocusIsNote && owesAnAnswer)
        case "lettore.nota.promemoria_azione": return state.readerFocusIsNote
        case "lettore.nota.istruzione": return !isOnNote || !heard.contains(clip)
        case "lettore.nota.promemoria": return !isOnNote
        case "imprevisto.finestra_aperta": return isInWindow || [.modal("other"), .modal("documentPicker"), .reader].contains(state.screen)
        case "imprevisto.altra_scheda": return state.screen == .otherTab
        case "home.importa.aperto": return state.screen == .modal("documentPicker")
        case "home.importa.istruzione", "home.importa.promemoria", "home.importa.aiuto": return state.screen != .modal("documentPicker")
        case "lettore.zeta.scorrimento": return hasErred || hasScrolledSinceExplanation
        case "lettore.segnalibro.finestra": return isInWindow
        // «Torna al testo con lo scrub»: a chi c'è già, e l'ha sentita cominciare, no.
        case "lettore.segnalibro.istruzione": return !isInWindow && (state.readerContainer == .interface || !begun.contains(clip))
        case "lettore.segnalibro.promemoria": return !isInWindow
        case "lettore.segnalibro.annullato": return !isInWindow && hasErred
        case "lettore.zeta.conferma": return state.readerContainer == .interface
        case "lettore.ritorno.conferma": return state.readerContainer == .text
        case "fine.saluto": return hasAsked || isUnsure     // «Buona lettura» a chi è già altrove, no
        case "imprevisto.uscita": return movesAfterClosing < 4 || isUnsure
        default: return true
        }
    }

    /// Le frasi che dicono dove si è (giro del 19 dicembre 2026): chi è già fra i comandi non si sente chiedere di passarci con lo scrub, e chi è
    /// nel testo non si sente dire che è fra i comandi; «con questo pulsante», o «ora sei sulla frase che richiama la nota», solo a chi c'è.
    private static let askForTheScrub: Set<String> = ["lettore.dimensione.istruzione", "lettore.dimensione.istruzione_piu_piccolo",
                                                      "lettore.dimensione.promemoria", "lettore.uscita.istruzione", "lettore.uscita.promemoria"]
    private func isMisplaced(_ clip: String) -> Bool {
        let isInTheCommands = state.screen == .reader && state.readerContainer == .interface
        if clip.hasSuffix(GuideFloor.commandsSuffix) { return !isInTheCommands }
        if Self.askForTheScrub.contains(clip) { return isInTheCommands }
        switch clip {
        case "home.importa.conferma": return state.voiceOverFocusId != "home.importa"
        case "lettore.nota.conferma": return !observe().readerFocusIsCall
        default: return false
        }
    }

    /// La prossima frase che ha senso dire, nell'ordine della coda. L'errore spiegato prende il posto dell'istruzione che ha interrotto, ma
    /// non di ciò che le sta davanti: dopo un ritorno all'app «Riprendiamo», in testa alla coda, si dice prima (giro del 19 dicembre 2026:
    /// mettendo l'errore davanti a tutto il banco contava un secondo taglio «a vuoto» per una frase che la guida non stava per dire). La
    /// conferma dello scrub si dice sempre, per il contenitore di adesso.
    private var upcoming: String? {
        let queue = engine.queuedClipIds
        let error = hasErred ? queue.first(where: { Self.explainedErrors.values.contains($0) }).flatMap { makesSense($0) ? $0 : nil } : nil
        for clip in queue {
            if let error, clip == error || Self.explainedErrors[clip] == error { return error }
            if makesSense(clip) || (clip == "lettore.zeta.conferma" && state.readerContainer != nil) { return clip }
        }
        return queue.first
    }
    /// Le istruzioni, e l'errore che, spiegato, prende il loro posto.
    private static let explainedErrors = ["lettore.zeta.istruzione": "lettore.zeta.scorrimento",
                                          "lettore.segnalibro.istruzione": "lettore.segnalibro.annullato"]

    /// La frase che il motore ha tolto dalla coda, e se è un promemoria: al suo posto se ne può dire un'altra.
    private var taken = ""
    private var isReminder: Bool { taken.contains(".promemoria") || taken.hasSuffix(".aiuto") }

    private func guideStarts(_ clip: String) {
        spoken += 1
        if taken.isEmpty { taken = clip } else { replaced += 1 }
        if clip == "lettore.zeta.scorrimento" && taken != clip { staleExplanationSince = lastQueuedErrorAt ?? clock.now }
        if taken == "lettore.zeta.scorrimento" { staleExplanationSince = nil }
        defer { taken = "" }
        if isReminder { reminders += 1 }
        isWaiting = false
        let now = clock.now, owed = owed(before: clip)
        note("guida: \(clip) (spetta: \(owed))")
        // Un'azione sfogliata proprio nell'attimo prima di una frase: VoiceOver parla senza che iOS avvisi l'app, e il cancello non lo
        // può sapere (era così anche prima). Si conta a parte.
        if vo.isSpeaking {
            if vo.current?.isAction == true { unknowable += 1 } else { report("voci sovrapposte", clip) }
        } else if now - vo.lastEnd < 1 {
            if vo.lastWasAction { unknowable += 1 } else { report("volume abbassato", String(format: "%@ dopo %.2f s", clip, now - vo.lastEnd)) }
        }
        if pendingCursors > 0 && !cursorWasLost { report("frase prima del cursore", clip) }
        if isMisplaced(clip) { report("frase che non sa dove si è", clip) }
        if isTyping && !hasAsked { report("la guida parla a chi sta scrivendo", clip) }
        if !makesSense(clip) { report("frase che non vale più", clip) }
        if clip == "imprevisto.finestra_aperta" {
            if isNoticeSaid && state.screen == .modal("other") { report("avviso ridetto", clip) }
            isNoticeSaid = true
        }
        begun.insert(clip)
        // Un errore fatto mentre la guida spiega: prima la spiegazione dell'errore, poi, se serve, l'istruzione. Che torna una volta.
        let mistake = ["lettore.zeta.istruzione": "lettore.zeta.scorrimento", "lettore.segnalibro.istruzione": "lettore.segnalibro.annullato"][clip]
        if let mistake, hasErred, engine.queuedClipIds.contains(mistake) { report("l'istruzione prima dell'errore spiegato", clip) }
        if Self.explanations.contains(clip) {
            hasErred = false
            explanationsHeard[clip, default: 0] += 1
            restSince[clip] = clock.now
            if explanationsHeard[clip, default: 0] > 2 { report("errore spiegato più di due volte", clip) }
        }
        if clip == "lettore.zeta.scorrimento" { hasScrolledSinceExplanation = false }
        if stopped.contains(clip) && !owesAnAnswer && !isReminder && !clip.contains(".promemoria") {
            returns[clip, default: 0] += 1
            if returns[clip] == 2 { report("istruzione tornata più di una volta", clip) }
        }
        if clip.hasSuffix(".istruzione") {
            if heard.contains(clip) && !mayRepeat { report("istruzione ridetta senza motivo", clip) }
            mayRepeat = false
        }
        if !isUnsure {
            judgeCut(before: clip, owed)
            judgeWait(before: clip, owed)
        }
        if lastDisturbance < guideStart, requestedAt >= guideEnd, requestedAt - guideEnd < 0.01, now - requestedAt > 0.05 {
            report("pausa fra due frasi di seguito", String(format: "%@ dopo %.2f s", clip, now - requestedAt))
        }
        theGuideHadItsTurn()
        isWindowOpening = false
        stopped.remove(clip)
        lastChange = now
        guideStart = now
    }

    private func theGuideHadItsTurn() {
        cut = nil
        isUnsure = false
        hasAsked = false
        owesAnAnswer = false
        silencedFor = nil
        exploringBefore = nil
        retoldAt = nil
        retellingWasDeclined = false
    }

    private func guideEnds(_ clip: String, isComplete: Bool) {
        note("guida: \(isComplete ? "finita" : "fermata")")
        guideEnd = clock.now
        let isReopening = clip == "lettore.segnalibro.finestra" && isWindowOpening     // a finestra riaperta, la sua frase è una risposta
        if isComplete { heard.insert(clip) } else if isVoiceOverTakingTheFloor && !Self.isAnswerOnly(clip) && !isReopening { stopped.insert(clip) }
        if !isComplete || clip.hasPrefix("imprevisto.") { mayRepeat = true }
        // In pausa, o uscita dall'app: la frase resta in coda e si ridice per intero.
        if !isComplete && !isVoiceOverTakingTheFloor && Self.explanations.contains(clip) {
            hasErred = true
            explanationsHeard[clip, default: 1] -= 1
            restSince[clip] = nil
        }
    }

    /// Un errore vero, fatto adesso: chi ha sentito meno di due spiegazioni, e non si riposa da un errore spiegato, ne ha una dovuta, e la guida
    /// deve averla in coda, o in bocca (28 dicembre 2026: il motore contava anche quelle messe in coda e mai dette, e a chi sbagliava ancora non
    /// diceva più niente). `rest`: il riposo dell'errore nel copione dei passi.
    private func judgeMistake(_ clip: String, rest: TimeInterval) {
        guard explanationsHeard[clip, default: 0] < 2, restSince[clip].map({ clock.now - $0 > rest }) ?? true else { return }
        // A passo fatto, con la sua conferma ancora da dire o interrotta, non è più un errore.
        guard !engine.queuedClipIds.contains(clip), engine.playingClipId != clip, !doneSteps.contains(engine.currentStepId ?? "-") else { return }
        report("errore senza la spiegazione dovuta", "\(clip), sentita \(explanationsHeard[clip, default: 0]) volte")
    }

    /// La guida non dice una frase: può farlo solo se la frase non ha senso, e se la persona non gliel'ha chiesta.
    private func guideSkips(_ clip: String) {
        note("guida: salta \(clip)")
        skipped += 1
        isWaiting = false
        // Saltare la voce della spiegazione è una frase persa solo se l'errore è dovuto: il ricordo degli scorrimenti (G1) dice che una
        // spiegazione che arriva dopo vale, non che è dovuta (G3).
        let skippedAnOwedError = clip != "lettore.zeta.scorrimento" || hasErred
        if clip == "lettore.zeta.scorrimento" { staleExplanationSince = nil }
        // Al terzo spostamento l'uscita si può ancora dire, o già no: la guida conta anche il cursore che torna nella Home da sé.
        if makesSense(clip) && skippedAnOwedError && !isUnsure && !(clip == "imprevisto.uscita" && movesAfterClosing == 3) {
            report("frase persa", clip)
        }
        if hasAsked {
            // Può parlare la frase dopo, anche del passo dopo; o l'istruzione, appena l'app si accorge che non c'era altro da dire.
            let count = said.count, at = clock.now
            clock.after(4) { [weak self] in
                guard let self, self.said.count == count, self.lastGesture <= at, self.pendingCursors == 0, self.engine.state == .running else { return }
                self.report("la persona chiede e la guida tace", clip)
            }
        }
        theGuideHadItsTurn()
        (guideStart, guideEnd) = (clock.now, clock.now)     // la frase dopo la segue senza pause
    }

    private func voiceOverIsCut(_ said: PlayVoiceOver.Utterance) {
        if engine.held { report("VoiceOver tagliato con la domanda d'uscita aperta", "«\(said.text.prefix(24))»") }
        if let clip = upcoming, isExploring(before: clip) {
            report("VoiceOver tagliato a vuoto due volte di fila", "«\(said.text.prefix(24))», prima di \(clip)")
        }
        cut = (said, clock.now)
    }

    /// Lo zittitore ha interrotto VoiceOver: aveva già detto ciò che spettava alla persona prima di questa frase?
    private func judgeCut(before clip: String, _ owed: Owed) {
        guard let (said, at) = cut, !retellingWasDeclined, !(said.isUnannounced && hasAsked) else { return }
        if said.isAction {
            // Prima di una risposta l'app non può sapere che la persona sfoglia le azioni; quando la parola è sua, sì.
            if owed == .everything { report("azione sfogliata tagliata", "«\(said.text)» prima di \(clip)") }
            return
        }
        let due: TimeInterval, rule: String
        switch owed {
        case .name: (due, rule) = (said.essentialEnd, "nome tagliato")
        case .text: (due, rule) = (said.textEnd, "testo tagliato dove si ascolta")
        case .everything: (due, rule) = (said.end, "VoiceOver tagliato quando la parola è della persona")
        }
        if due - at > 0.03 { report(rule, String(format: "«%@» di %.2f s, prima di %@", String(said.text.prefix(24)), due - at, clip)) }
    }

    /// Quanto la guida ha aspettato oltre ciò che doveva lasciar dire: da quando ha chiesto di parlare, dall'ultimo fatto, o dalla fine di
    /// ciò che spettava a VoiceOver. Il di più che serve: l'assestamento o il silenzio prima della sentinella, i margini, la conferma, il
    /// volume che torna.
    private func judgeWait(before clip: String, _ owed: Owed) {
        guard let said = vo.lastSpoken, !said.isAction, !cursorWasLost, !settings.isLate, !landedWhileTurning, clock.now - guideEnd > 1 else { return }
        let due: TimeInterval
        let share = 1.1 * max(1, settings.meter ?? 1)
        switch owed {
        case .name where settings.meter != nil: due = min(said.start + (said.essentialEnd - said.start) * share, said.end)
        case .text where settings.meter != nil: due = min(said.start + (said.textEnd - said.start) * share, said.end)
        default: due = said.end     // la parola è della persona, o la durata non si sa
        }
        let waited = clock.now - max(due, lastChange, requestedAt)
        if waited > 2.6 { report("attesa evitabile", String(format: "%@ dopo %.1f s", clip, waited)) }
    }

    // MARK: L'app

    private var isCursorInPlace: Bool {
        guard let cursor else { return false }
        switch state.screen {
        case .home, .otherTab: return cursor.place == .home
        case .reader: return cursor.place == (state.readerContainer == .interface ? .bar : .text)
        default: return cursor.place == .window
        }
    }

    private func changed() {
        guard engine.state == .running else { return }
        guard state != lastState else { conversation.stateIsTheSame(); return }
        if state.screen != lastState?.screen { gate.screenChanged() }
        lastState = state
        conversation.stateChanged()
    }

    private func poll() {
        clock.after(0.5) { [weak self] in
            self?.changed()
            self?.poll()
        }
    }

    /// Il cursore arriva su un elemento: VoiceOver parla, e le notifiche arrivano come si sono misurate, quasi sempre prima una senza
    /// l'elemento, poi quella con l'elemento, e a volte un'altra ancora.
    private func land(on element: PlayElement) {
        note("cursore su «\(element.label.prefix(40))»")
        // Un cursore nuovo, e VoiceOver dice solo quello: ma se l'elemento è lo stesso, o il dispositivo ha appena girato, l'app non lo
        // distingue da quello che si ripresenta.
        if let at = retoldAt, (!isTurning && cursor?.label != element.label) || clock.now - at >= 3 { retoldAt = nil }
        landedWhileTurning = clock.now - turnedAt < 3
        cursor = element
        cursorWasLost = false
        lastGesture = clock.now
        lastChange = clock.now
        lastDisturbance = clock.now
        cut = nil
        retellingWasDeclined = false
        vo.say(element)
        // Lo stato dell'app e le notifiche di VoiceOver arrivano in un ordine qualunque.
        let isStateFirst = dice.chance(0.5)
        if isStateFirst { noteFocus(on: element) }
        notifyCursor(on: element)
        if dice.chance(0.3) { clock.after(0.01) { [weak self] in self?.gate.focusMoved(to: nil) } }
        if !isStateFirst { noteFocus(on: element) }
        isWindowOpening = false
    }

    private func noteFocus(on element: PlayElement) {
        if element.place == .text {
            if element.isNote && !state.readerFocusIsNote {
                // Arrivare sulla nota, anche di nuovo, è un fatto nuovo: la sua frase è una risposta.
                stopped.remove("lettore.nota.trovata")
                if exploringBefore?.clip == "lettore.nota.trovata" { exploringBefore = nil }
            }
            if state.readerFocusIndex != textIndex { state.readerFocusMoves += 1 }      // come nell'app
            state.readerFocusIndex = textIndex
            state.readerFocusIsNote = element.isNote
        }
        state.voiceOverFocusId = element.label == "Importa un documento" ? "home.importa" : element.label
        changed()
    }

    /// VoiceOver avvisa che il cursore è su un elemento: quasi sempre prima una notifica vuota, poi quella con l'elemento.
    private func notifyCursor(on element: PlayElement) {
        isVoiceOverTakingTheFloor = true
        if dice.chance(0.7) { gate.focusMoved(to: nil) }
        gate.focusMoved(to: element.speech)
        isVoiceOverTakingTheFloor = false
    }

    /// L'app chiede il cursore su un elemento: arriva dopo un po', e qualche volta non arriva. Se si apre o si chiude una finestra la prima
    /// notifica, senza elemento, può arrivare subito, e il cursore fino a due secondi dopo.
    private func askCursor(on element: PlayElement, window: Bool = true) {
        lastDisturbance = clock.now
        if window && dice.chance(0.5) {
            isVoiceOverTakingTheFloor = true
            gate.focusMoved(to: nil)
            isVoiceOverTakingTheFloor = false
        }
        lastAsked += 1
        if dice.chance(settings.lostCursors) { cursorWasLost = true; isUnsure = true; cursor = nil; return }
        pendingCursors += 1
        let number = lastAsked
        clock.after(dice.between(0.15, window ? 2 : 1.3)) { [weak self] in
            guard let self else { return }
            self.pendingCursors -= 1
            if self.lastAsked == number { self.land(on: element) }
        }
    }

    /// Lo scrub; una volta su quattro la persona ci ripensa subito, e torna di là.
    func scrub(isSecondThought: Bool = false) {
        if !isSecondThought, dice.chance(0.25) {
            plans += 1
            clock.after(dice.between(1.6, 4)) { [weak self] in
                guard let self else { return }
                self.plans -= 1
                guard self.state.screen == .reader, !self.engine.held, self.engine.state == .running else { return }
                self.note("persona: ci ripensa")
                self.scrub(isSecondThought: true)
            }
        }
        takeTheFloor()
        // Un fatto nuovo: la conferma che lo dice è una risposta, anche se prima la guida aveva zittito a vuoto per dire l'altra.
        if let clip = exploringBefore?.clip, ["lettore.zeta.conferma", "lettore.ritorno.conferma"].contains(clip) { exploringBefore = nil }
        let opening = state.readerContainer != .interface
        if opening, engine.currentStepId == "lettore.zeta" { doneSteps.insert("lettore.zeta") }
        state.readerContainer = opening ? .interface : .text
        lastChange = clock.now
        gate.expectFocus("contenitore")
        changed()
        if opening { barIndex = 0 }
        askCursor(on: opening ? Self.bar[0] : Self.text[textIndex], window: false)
    }

    // MARK: La persona

    func run() {
        land(on: Self.home[0])
        clock.advance(8)
        engine.start(snapshot: GuideSnapshot())
        poll()
        var closingAt = clock.now
        let limit = clock.now + 8000
        while !isFinished && clock.now < limit {
            clock.advance(dice.between(0.05, 1.2))
            if engine.state == .running { closingAt = clock.now }
            if engine.queuedClipIds == ["fine.saluto"], !hasAsked, !isUnsure, pendingCursors == 0 {
                report("la guida è chiusa, la persona è altrove, e lei aspetta", cursor?.label ?? "-")
            }
            if clock.now - closingAt > 60 { continue }      // chiusa la guida, prima o poi la persona si ferma
            guard pendingCursors == 0, plans == 0, clock.now - lastGesture > 0.35 else { continue }
            let isQuiet = !speaker.isPlaying && engine.queuedClipIds.isEmpty
            if isQuiet, engine.currentStepId == "lettore.nota", cursor?.isNote == true, clock.now - max(lastGesture, guideEnd) > 20,
               !heard.contains("lettore.nota.trovata") {
                report("la persona è sulla nota e la guida non gliel'ha detto", "dopo 20 s")
                heard.insert("lettore.nota.trovata")     // una volta basta
            }
            if dice.chance(isQuiet ? settings.initiative : settings.haste) {
                lastGesture = clock.now
                act()
            } else if isQuiet, dice.chance(settings.curiosity) {
                lastGesture = clock.now
                browse("Nessuna azione per questo elemento")
            }
        }
        if !isFinished { report("la guida non finisce", engine.currentStepId ?? "-") }
    }

    /// Un gesto della persona che sposta il cursore, da sé o attraverso l'app: la parola torna a lei.
    private func takeTheFloor() {
        isUnsure = (hasAsked || isUnsure) && cursorWasLost
        hasAsked = false
        if let silencedFor { exploringBefore = silencedFor }
        silencedFor = nil
        cut = nil   // ciò che spettava prima del gesto non si giudica con la frase che viene dopo
    }

    private func move(to element: PlayElement) {
        takeTheFloor()
        movesAfterClosing += 1
        land(on: element)
    }

    /// «Ripeti», o il tocco magico: la persona vuole la voce della guida. A guida che parla il tocco magico è una pausa, e lo ripete per
    /// riprendere.
    private func callTheGuide() {
        guard dice.chance(0.5) else { tap(); return }
        note("persona: Ripeti")
        request()
        conversation.repeatRequested()
    }

    private func request() {
        isUnsure = pendingCursors > 0
        hasAsked = true
        owesAnAnswer = true
        mayRepeat = true
        returns = [:]
        exploringBefore = nil
        if retoldAt != nil, clock.now >= retellingBegins {
            retoldAt = nil
            retellingWasDeclined = true
        }
        requests += 1
        lastRequestAt = clock.now
        lastChange = clock.now
    }

    private func tap() {
        let isPause = speaker.isPlaying
        note("persona: tocco magico\(isPause ? " (pausa)" : "")")
        if isPause { returns = [:] } else { request() }
        conversation.magicTap()
        // Dopo la pausa la persona riprende, o va avanti da sé.
        guard isPause, settings.haste == 0 || dice.chance(0.5) else { return }
        clock.after(dice.between(1, 6)) { [weak self] in
            guard let self, self.engine.state == .running, !self.engine.held, !self.speaker.isPlaying, self.cursor != nil else { return }
            self.tap()
        }
    }

    private func act() {
        let step = engine.currentStepId ?? "-"
        let right = dice.chance(0.65)
        note("persona: agisce al passo \(step), schermata \(state.screen), contenitore \(state.readerContainer?.rawValue ?? "-")")
        if engine.held { return }
        if engine.state == .running, isCursorInPlace, state.screen == .home || state.screen == .reader {
            if dice.chance(isWaiting ? 0.08 : 0.02) { askToLeave(); return }
            if dice.chance(0.06) { callTheGuide(); return }
            if dice.chance(isWaiting ? 0.06 : 0.015) { turn(); return }
            if dice.chance(isWaiting ? 0.06 : 0.015) { goAway(); return }
        }
        if engine.state == .finishing, state.screen == .home, dice.chance(0.3) { openABook(); return }
        switch state.screen {
        case .home:
            if dice.chance(0.06) { move(to: Self.panel); return }
            if [2, 3].contains(homeIndex), dice.chance(0.2) { activateTab(.otherTab); return }
            if dice.chance(0.03) { openThePicker(); return }        // Comando O
            homeIndex = right && step == "home.importa" ? min(homeIndex + 1, Self.home.count - 1) : Int(dice.between(0, 4.99))
            move(to: Self.home[homeIndex])
        case .reader where state.readerContainer != .interface:
            switch step {
            case "lettore.zeta" where right, "lettore.dimensione" where right, "lettore.uscita" where right:
                scrub()
            case "lettore.segnalibro" where right:
                if dice.chance(0.6) { browse("Aggiungi segnalibro"); return }   // la cerca col rotore, e la sente
                openBookmark()
            case "lettore.nota" where right && state.readerFocusIsNote:
                if dice.chance(0.6) { browse("Vai al testo che richiama la nota"); return }
                jumpToCall()
            default:
                moveOn()
                if dice.chance(0.4) { hurryOn() }
            }
        case .reader:
            if [2, 3].contains(barIndex), dice.chance(0.15) {
                openAnotherWindow()
                return
            }
            if barIndex == 0, step != "lettore.uscita", dice.chance(0.08) { closeTheDocument(); return }
            switch step {
            case "lettore.ritorno" where right, "lettore.segnalibro" where right, "lettore.nota" where right, "lettore.scorri" where right:
                scrub()
            case "lettore.dimensione" where right && barIndex == 5:
                clock.after(dice.between(0.05, 0.5)) { [weak self] in
                    guard let self else { return }
                    self.state.textSizeChangesApplied += 1
                    self.lastChange = self.clock.now
                    self.lastDisturbance = self.clock.now
                    self.gate.noteActivity("reimpaginazione")
                    self.changed()
                }
            case "lettore.uscita" where right && barIndex == 0:
                takeTheFloor()
                state.screen = .home
                state.tourDocumentOpen = false
                state.readerContainer = nil
                lastChange = clock.now
                homeIndex = 0
                askCursor(on: Self.home[0])
            default:
                barIndex = step == "lettore.dimensione" && right ? min(barIndex + 1, 5) : step == "lettore.uscita" ? 0 : (barIndex + 1) % Self.bar.count
                move(to: Self.bar[barIndex])
            }
        case .modal("bookmarkEditor"):
            if cursor?.label == "Conferma" && right {
                takeTheFloor()
                state.screen = .reader
                state.bookmarkCount += 1
                doneSteps.insert("lettore.segnalibro")
                lastChange = clock.now
                askCursor(on: Self.text[textIndex])
            } else if dice.chance(0.12) {
                note("persona: Annulla")
                closeBookmark()
            } else if cursor?.label == "Nome del segnalibro" {
                write()
            } else {
                let next = cursor?.label == "Annulla" ? "Nome del segnalibro" : "Conferma"
                move(to: PlayElement(label: next, place: .window, traits: .button))
            }
        case .otherTab:
            activateTab(.home)
        case .modal("documentPicker"):
            if dice.chance(0.6) { browse("Recenti"); return }       // in un altro processo: l'app non ne sa niente
            note("persona: chiude la scelta dei file")
            takeTheFloor()
            movesAfterClosing += 1
            state.screen = .home
            lastChange = clock.now
            homeIndex = 4
            askCursor(on: Self.home[homeIndex])
        case .modal("other"):
            note("persona: chiude la finestra")
            takeTheFloor()
            state.screen = .reader
            lastChange = clock.now
            askCursor(on: Self.bar[barIndex])
        default:
            break
        }
    }

    private func moveOn() {
        textIndex = (textIndex + (dice.chance(0.2) ? Self.text.count - 1 : 1)) % Self.text.count
        moveInTheText()
    }

    private func moveInTheText() {
        let hadIt = engine.queuedClipIds.contains("lettore.zeta.scorrimento"), moves = state.readerFocusMoves
        move(to: Self.text[textIndex])
        // Il cursore che torna da sé nel testo non è un errore; nemmeno un passo fatto prima che lo scrub si chieda. E gli errori di fila si
        // spiegano una volta: decide il motore (G3, sopra).
        if engine.currentStepId == "lettore.zeta", begun.contains("lettore.zeta.istruzione") {
            if errorsStep != engine.currentStepId {
                errorsStep = engine.currentStepId
                lastQueuedErrorAt = nil
                staleExplanationSince = nil
            }
            let hasIt = engine.queuedClipIds.contains("lettore.zeta.scorrimento")
            var owed = hasIt && !landedWhileTurning && explanationsHeard["lettore.zeta.scorrimento", default: 0] < 2
            // Una voce che aspetta ancora, e un errore passato il riposo: il motore la rimette in coda, e il riposo riparte da qui.
            let isRenewed = hasIt && staleExplanationSince == nil && lastQueuedErrorAt.map { clock.now - $0 >= 20 } == true
            if hasIt && !hadIt || isRenewed {
                lastQueuedErrorAt = clock.now
            } else if owed, let since = staleExplanationSince {
                if clock.now - since < 20 {
                    owed = false
                } else {
                    lastQueuedErrorAt = clock.now
                    staleExplanationSince = nil
                }
            }
            if landedWhileTurning && hasErred && hasIt { owed = true }      // la spiegazione dovuta da prima lo resta
            hasErred = owed
            if !landedWhileTurning {
                hasScrolledSinceExplanation = true
                if state.readerFocusMoves > moves { judgeMistake("lettore.zeta.scorrimento", rest: 20) }
            }
        }
    }

    /// La persona scrive il nome: VoiceOver dice ogni tasto, uno ogni secondo circa, e l'app sa solo che il testo è cambiato.
    private func write() {
        note("persona: scrive")
        takeTheFloor()
        isTyping = true
        plans += 1
        var at = 0.0
        for said in ["in modifica"] + "mulino".map(String.init) {
            clock.after(at) { [weak self] in
                guard let self else { return }
                self.vo.sayAction(said)
                self.isVoiceOverTakingTheFloor = true
                self.gate.personActed("scrittura")
                self.isVoiceOverTakingTheFloor = false
            }
            at += dice.between(0.6, 4)
        }
        clock.after(at) { [weak self] in
            guard let self else { return }
            self.isTyping = false
            self.plans -= 1
            if !self.engine.held { self.move(to: PlayElement(label: "Conferma", place: .window, traits: .button)) }
        }
    }

    /// Un altro elemento, subito dopo: una nota si sorpassa.
    private func hurryOn() {
        pendingCursors += 1
        clock.after(dice.between(0.4, 1.2)) { [weak self] in
            guard let self else { return }
            self.pendingCursors -= 1
            if self.state.screen == .reader, self.state.readerContainer != .interface, !self.engine.held { self.moveOn() }
        }
    }

    /// Il dispositivo gira: VoiceOver dice l'orientamento da sei o otto decimi dopo, poi l'elemento. Sull'iPad intanto il cursore si
    /// ripresenta; sull'iPhone no.
    private func turn() {
        guard let element = cursor else { return }
        note("persona: gira il dispositivo")
        retells(from: 1.5)
        isTurning = true
        turnedAt = clock.now
        isVoiceOverTakingTheFloor = true
        gate.interfaceTurned()
        isVoiceOverTakingTheFloor = false
        pendingCursors += 1
        clock.after(dice.between(0.6, 0.85)) { [weak self] in self?.vo.sayOrientation(then: element) }
        clock.after(1.21) { [weak self] in
            guard let self else { return }
            self.pendingCursors -= 1
            self.lastGesture = self.clock.now
            if self.dice.chance(0.5) { self.notifyCursor(on: element) }
        }
    }

    /// La persona esce dall'app e ci torna: il cursore si ripresenta un secondo dopo, e VoiceOver dice il nome dell'app e l'elemento.
    func goAway() {
        guard let element = cursor else { return }
        note("persona: esce dall'app")
        conversation.interruption(began: true)
        silencedFor = nil
        isWaiting = false
        cursor = nil
        vo.hush()
        pendingCursors += 1
        clock.after(dice.between(1, 8)) { [weak self] in
            guard let self else { return }
            self.note("persona: torna nell'app")
            self.goesAstray()
            self.retells(from: 1)
            self.isTurning = false
            self.isVoiceOverTakingTheFloor = true
            self.gate.appReturned()
            self.isVoiceOverTakingTheFloor = false
            self.conversation.interruption(began: false)
            self.clock.after(1) {
                self.pendingCursors -= 1
                self.lastGesture = self.clock.now
                self.cursor = element
                self.vo.say(element, appName: "ScaboPDF")
                self.notifyCursor(on: element)
            }
        }
    }

    /// VoiceOver ridice dove si è, anche ciò che la guida gli avesse tagliato.
    private func retells(from beginning: TimeInterval) {
        retoldAt = clock.now
        retellingBegins = clock.now + beginning
        retellingWasDeclined = false
        cut = nil
        silencedFor = nil
        lastDisturbance = clock.now
        lastChange = clock.now
    }

    /// La persona va fuori dal passo: quando torna, il motore ridice che cosa fare.
    private func goesAstray() {
        mayRepeat = true
        returns = [:]
    }

    /// Dalla barra, una finestra che non è del passo (la ricerca, l'elenco dei segnalibri).
    func openAnotherWindow() {
        note("persona: apre \(Self.bar[barIndex].label)")
        takeTheFloor()
        goesAstray()
        isNoticeSaid = false
        state.screen = .modal("other")
        lastChange = clock.now
        askCursor(on: PlayElement(label: "Chiudi", place: .window, traits: .button))
    }

    /// Due tocchi su una scheda: il cursore resta lì, VoiceOver dice solo «selezionato», e l'app non riceve avvisi.
    func activateTab(_ screen: GuideObservation.Screen) {
        note("persona: attiva una scheda")
        takeTheFloor()
        goesAstray()
        movesAfterClosing += 1
        state.screen = screen
        lastChange = clock.now
        lastDisturbance = clock.now
        cut = nil
        vo.sayUnannounced("selezionato")
        isVoiceOverTakingTheFloor = true
        gate.personActed("scheda")
        isVoiceOverTakingTheFloor = false
        changed()
    }

    /// La scelta dei file: il cursore va in un altro processo, e l'app ne riceve al più una notifica vuota.
    private func openThePicker() {
        note("persona: apre la scelta dei file")
        takeTheFloor()
        goesAstray()
        movesAfterClosing += 1
        state.screen = .modal("documentPicker")
        state.documentPickerOpenedCount += 1
        lastChange = clock.now
        lastDisturbance = clock.now
        cursor = nil
        cursorWasLost = true
        isUnsure = true
        vo.sayAction("Recenti, intestazione")
        if dice.chance(0.5) { gate.focusMoved(to: nil) }
    }

    /// «Indietro» prima del tempo: la guida riapre il documento.
    private func closeTheDocument() {
        note("persona: chiude il documento")
        takeTheFloor()
        goesAstray()
        state.screen = .home
        state.tourDocumentOpen = false
        state.readerContainer = nil
        state.readerFocusIsNote = false
        lastChange = clock.now
        homeIndex = 0
        askCursor(on: Self.home[0])
    }

    /// Chiusa la guida, la persona apre un suo libro: le ultime parole della guida non devono tagliarlo.
    private func openABook() {
        note("persona: apre un libro")
        takeTheFloor()
        movesAfterClosing += 1
        state.screen = .reader
        state.readerContainer = .text
        textIndex = Self.text.count - 1
        askCursor(on: Self.text[textIndex])
    }

    private func browse(_ action: String) {
        cut = nil
        vo.sayAction(action)
    }

    func openBookmark() {
        takeTheFloor()
        // Anche riaperta, è un fatto nuovo: la sua frase è una risposta.
        isWindowOpening = true
        windowsOpened += 1
        stopped.remove("lettore.segnalibro.finestra")
        if exploringBefore?.clip == "lettore.segnalibro.finestra" { exploringBefore = nil }
        state.screen = .modal("bookmarkEditor")
        lastChange = clock.now
        askCursor(on: PlayElement(label: "Annulla", place: .window, traits: .button))
    }

    private func jumpToCall() {
        takeTheFloor()
        state.noteToCallJumps += 1
        callIndex = 1
        lastChange = clock.now
        gate.expectFocus("salto", mustMove: true)
        changed()
        textIndex = 1
        askCursor(on: Self.text[1], window: false)
    }

    /// «Esci dalla guida», la domanda, e poi «Continua»: con la domanda aperta VoiceOver deve poterla leggere per intero.
    private func askToLeave() {
        note("persona: Esci dalla guida")
        let before = (state, cursor)
        conversation.hold()
        isWaiting = false
        silencedFor = nil
        state.screen = .modal("guide")
        askCursor(on: PlayElement(label: GuideWording.exitTitle, place: .window, tail: 12, traits: .header))
        clock.after(4) { [weak self] in
            self?.land(on: PlayElement(label: GuideWording.exitText, place: .window, tail: 0))
            self?.clock.after(9) { [weak self] in
                guard let self else { return }
                if self.dice.chance(0.07) {
                    self.note("persona: Chiudi la guida")
                    self.close { self.conversation.exit(choices: .restoreAll) }
                    return
                }
                self.note("persona: Continua la guida")
                self.state.screen = before.0.screen
                self.request()
                self.conversation.release()
                self.changed()
                if let element = before.1 { self.askCursor(on: element) }
            }
        }
    }

    /// La guida si chiude: la finestra se ne va, e il cursore torna nella Home.
    private func close(_ end: () -> Void) {
        state.screen = .home
        state.tourDocumentOpen = false
        state.readerContainer = nil
        homeIndex = 0
        movesAfterClosing = 0
        request()
        end()
        askCursor(on: Self.home[0])
    }

    // MARK: Le scene a copione

    /// La guida era a metà, e riprende dal passo `step`: la domanda si chiude, e il documento si riapre.
    func resume(at step: String) {
        state.screen = .modal("guide")
        land(on: PlayElement(label: GuideWording.resumeContinue, place: .window, traits: .button))
        clock.advance(8)
        state.screen = .home
        engine.resume(GuideProgress(stepId: step, snapshot: GuideSnapshot(), startedAt: Date()))
        // I passi del lettore riaprono il documento, e il cursore va lì; negli altri, chiusa la domanda, torna nella Home.
        if step == "fine" || step == "benvenuto" || step.hasPrefix("home.") { askCursor(on: Self.home[0]) }
        poll()
    }

    func wait(_ seconds: TimeInterval) { clock.advance(seconds) }

    func waitForTheSilencer() {
        for _ in 0..<600 where silencedFor == nil { clock.advance(0.05) }
    }

    /// Uno scrub, e il cursore non arriva da nessuna parte.
    func scrubLosingTheCursor() {
        takeTheFloor()
        state.readerContainer = state.readerContainer == .interface ? .text : .interface
        lastChange = clock.now
        gate.expectFocus("contenitore")
        changed()
        cursor = nil
        cursorWasLost = true
        isUnsure = true
    }

    func turnVoiceOverOff() {
        voiceOver.isOn = false
        vo.hush()
        gate.voiceOverChanged()
        conversation.voiceOverChanged(false)
    }

    /// Entra nel campo del nome, e ci resta.
    func typeSlowly() {
        takeTheFloor()
        isTyping = true
        vo.sayAction("in modifica")
        gate.personActed("scrittura")
    }

    /// Passa il tempo finché la guida comincia `clip` per la `times`-esima volta.
    func hears(_ clip: String, times: Int = 1) -> Bool {
        for _ in 0..<900 where said.filter({ $0 == clip }).count < times { clock.advance(0.1) }
        return said.filter { $0 == clip }.count >= times
    }

    func go(to index: Int) {
        textIndex = index
        moveInTheText()
    }

    func askAgain() {
        request()
        conversation.repeatRequested()
    }

    func tapMagically() { conversation.magicTap() }

    /// Per le scene della seconda revisione: il tocco magico della persona (a voce ferma è una richiesta, anche per il giudice), l'ora del banco,
    /// e una spia sull'inizio delle frasi.
    func tapAsThePerson() { tap() }
    var benchTime: TimeInterval { clock.now }
    var onGuideStart: ((String, TimeInterval) -> Void)?

    /// La rotazione del dispositivo, dalle scene a copione.
    func rotate() { turn() }

    func closeBookmark() {
        takeTheFloor()
        hasErred = engine.currentStepId == "lettore.segnalibro"
            && (begun.contains("lettore.segnalibro.istruzione") || begun.contains("lettore.segnalibro.finestra"))
        // La finestra chiusa senza salvare è un fatto nuovo, e la sua spiegazione risponde a quello: chi «esplorava» per l'istruzione o il
        // promemoria del segnalibro non esplora più per la spiegazione (seconda revisione del giro del 19 dicembre 2026, seme 1578). Solo per
        // quelle due frasi: per la conferma di un passo già fatto, o per la stessa spiegazione zittita a vuoto, la regola aspetta VoiceOver
        // (sulle 27.000 guide le versioni più larghe davano 86, poi 2, «attese evitabili»).
        if hasErred, let c = exploringBefore?.clip, ["lettore.segnalibro.istruzione", "lettore.segnalibro.promemoria"].contains(c) {
            exploringBefore = nil
        }
        let isSeenByTheApp = lastState?.screen == state.screen      // chi la chiude in un attimo la chiude prima che l'app la veda
        state.screen = .reader
        lastChange = clock.now
        if hasErred, isSeenByTheApp { judgeTheClosedWindow() }
        askCursor(on: Self.text[textIndex])
    }

    /// La finestra chiusa senza salvare è un errore dopo un secondo e mezzo, se intanto non è cambiato altro; e l'app se ne accorge entro mezzo
    /// secondo. Chi chiede, o esce dall'app, sente l'istruzione, che dice già come si fa.
    private func judgeTheClosedWindow() {
        let clip = "lettore.segnalibro.annullato", closedAt = clock.now, windows = windowsOpened, heard = explanationsHeard[clip, default: 0]
        clock.after(2.1) { [weak self] in
            guard let self, self.engine.state == .running, self.engine.currentStepId == "lettore.segnalibro", !self.engine.held,
                  self.windowsOpened == windows, self.state.screen == .reader, self.lastRequestAt < closedAt,
                  self.explanationsHeard[clip, default: 0] == heard else { return }
            self.judgeMistake(clip, rest: 6)
        }
    }

    /// Le scelte finali si fanno da sole (`perform`); poi il cursore torna nella Home.
    func waitForTheChoices() {
        while engine.state == .running { clock.advance(0.1) }
        while pendingCursors > 0 { clock.advance(0.05) }
        clock.advance(0.3)
    }

    func moveInTheHome() {
        homeIndex += 1
        move(to: Self.home[homeIndex])
    }

    /// Il cursore su un elemento della Home, per indice (l'ultimo è «Importa un documento»).
    func goInTheHome(to index: Int) {
        homeIndex = index
        move(to: Self.home[homeIndex])
    }

    /// Sulla nota, l'azione «Vai al testo del richiamo»: il cursore salta sulla frase che la richiama.
    func jumpToTheCall() { jumpToCall() }

    // MARK: GuideHost

    func observe() -> GuideObservation {
        var now = state
        now.readerFocusIsCall = callIndex != nil && now.readerFocusIndex == callIndex && now.readerContainer == .text     // come nell'app
        return now
    }
    func showCaption(_ text: String, clipId: String) {}
    func announceForTurn(_ text: String) {}
    func applyFinalChoices(_ choices: GuideFinalChoices, snapshot: GuideSnapshot) {}
    func saveProgress(_ progress: GuideProgress?) {}
    func tourDidEnd() { isFinished = true }

    func perform(_ action: GuideHostAction) {
        switch action {
        case .importTourDocument, .openTourDocument:
            let isImport = action == .importTourDocument    // riaprirlo è questione di un attimo, e senza finestre in mezzo
            lastChange = clock.now
            if isImport {
                state.screen = .processing
                askCursor(on: PlayElement(label: "Estrazione del testo", place: .window))
            }
            clock.after(isImport ? 3 : 0.3) { [weak self] in
                guard let self else { return }
                self.state.screen = .reader
                self.state.tourDocumentOpen = true
                self.state.readerContainer = .text
                self.textIndex = 0
                self.lastChange = self.clock.now
                self.conversation.hostActionFinished(action, success: true)
                self.askCursor(on: Self.text[0])
            }
        case .showFinalChoices:
            state.screen = .modal("guide")
            askCursor(on: PlayElement(label: "Che cosa vuoi tenere?", place: .window, traits: .header))
            clock.after(5) { [weak self] in
                guard let self else { return }
                self.close { self.conversation.finalChoicesMade(.restoreAll) }
            }
        }
    }
}
