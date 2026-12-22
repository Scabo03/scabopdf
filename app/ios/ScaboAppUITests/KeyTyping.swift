//
//  KeyTyping.swift
//  ScaboAppUITests — BATTERE UN TASTO ed essere sicuri che l'app l'abbia ricevuto (giro «la guida ha la precedenza su VoiceOver», 15
//  dicembre 2026).
//
//  Perché un tasto a volte non arriva. `typeKey` collega una tastiera virtuale al simulatore, batte il tasto e la scollega, per ogni
//  tasto, in due o tre decimi di secondo. Il sistema (backboardd) consegna una combinazione a chi l'ha registrata, e UIKit registra i
//  comandi dell'app solo quando si accorge di una tastiera, qualche millesimo dopo il collegamento: la prima combinazione dopo un
//  lancio parte prima, e va a SpringBoard. All'app non arriva niente, anche se il lettore è il primo risponditore e la finestra è
//  quella chiave. Un tasto innocuo prima (Maiuscole) di solito basta a far registrare i comandi, ma non sempre, perché anche quel
//  collegamento dura poco: così `testGuide_relaunchMidway_resumesTheSameStep` cadeva qualche volta su cento. Misure nel registro di
//  sistema del simulatore (iPad iOS 26.5, 72 riprese): coi comandi registrati prima di ⌘+, arrivato 58 volte su 58; non registrati,
//  perso 14 su 14, a SpringBoard. Una tastiera vera resta collegata, e i suoi collegamenti non durano due decimi di secondo.
//
//  La cura: l'app dice quali tasti ha ricevuto e quante volte UIKit le ha chiesto i comandi (`ScaboWindow`, con `-uiTestTasti`). Il
//  riscaldamento si ripete finché UIKit li chiede. La prima combinazione dopo un lancio, se l'app non l'ha vista, si ribatte, e il
//  registro della prova lo dice (righe «TASTI|»). Ricevuta quella, i comandi sono registrati e ogni combinazione persa è un errore della
//  prova: un difetto vero dell'app non si nasconde dietro una ribattuta. Esc non conta come combinazione: arriva anche a comandi non
//  registrati, quindi non dice niente di loro. Se il tasto arriva e il comando non parte, cade la prova.
//
//  Dal giro «verifiche e rifiniture» (22 dicembre 2026) battono così tutte le prove con la tastiera, non solo quelle della guida. La prova
//  di ⌘+ e ⌘- (`KeyboardUITests`) era caduta una volta su 36 con la tastiera italiana: il primo ⌘+ dopo il lancio si era perso, la prova ne
//  aveva dedotto una tastiera americana, e i due tasti battuti dopo lì non sono comandi.
//

import XCTest

extension XCUIApplication {

    /// L'argomento di lancio che fa dire all'app che cosa sa della tastiera.
    static let reportsKeysArgument = "-uiTestTasti"

    /// Esc. Si batte Comando-punto, e il sistema consegna all'app il tasto Esc, senza modificatori (misurato).
    @discardableResult
    func pressEscape(file: StaticString = #filePath, line: UInt = #line) -> Bool {
        press(".", .command, arrivingAs: [], file: file, line: line)
    }

    /// A capo («\n»: `XCUIKeyboardKey.return` e «\r» non arrivano all'app). In un campo, alla prima comparsa della tastiera di un iPhone, può
    /// perdersi: si ribatte una volta, e solo se l'app non l'ha visto. Se l'ha visto e non è successo niente, la prova deve cadere.
    @discardableResult
    func pressReturn(file: StaticString = #filePath, line: UInt = #line) -> Bool {
        press("\n", [], attempts: 2, file: file, line: line)
    }

    /// Un tasto che ha un nome, come le frecce.
    @discardableResult
    func press(_ key: XCUIKeyboardKey, _ modifiers: XCUIElement.KeyModifierFlags, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        press(key.rawValue, modifiers, file: file, line: line)
    }

    /// Più tasti di seguito, senza pause, come chi batte svelto; alla fine l'app deve averli ricevuti tutti. Si chiama dopo una combinazione
    /// arrivata (`press`): da lì il sistema le consegna tutte all'app.
    func pressInARow(_ keys: [(key: String, modifiers: XCUIElement.KeyModifierFlags)], file: StaticString = #filePath, line: UInt = #line) {
        let before = keyReport?.received ?? 0
        for k in keys { typeKey(k.key, modifierFlags: k.modifiers) }
        XCTAssertTrue(waitForKeys { $0.received >= before + keys.count },
                      "dei \(keys.count) tasti di seguito l'app ne ha ricevuti \((keyReport?.received ?? before) - before)", file: file, line: line)
    }

    /// Batte una combinazione e aspetta che l'app l'abbia ricevuta coi suoi modificatori. Solo finché l'app non ne ha ricevuta nessuna
    /// dopo il lancio si ribatte, al più cinque volte.
    @discardableResult
    func press(_ key: String, _ modifiers: XCUIElement.KeyModifierFlags, arrivingAs arrived: XCUIElement.KeyModifierFlags? = nil,
               attempts: Int = 1, file: StaticString = #filePath, line: UInt = #line) -> Bool {
        let isFirst = (keyReport?.combinations ?? 0) == 0
        if isFirst { warmUpKeyboard(file: file, line: line) }
        // I modificatori di XCTest e quelli di UIKit sono gli stessi, sedici posti più in là.
        let expected = Int((arrived ?? modifiers).rawValue) << 16
        for attempt in 1...(isFirst ? 5 : attempts) {
            let before = keyReport?.received ?? 0
            typeKey(key, modifierFlags: modifiers)
            if waitForKeys({ $0.received > before && $0.modifiers == expected }) { return true }
            let seen = keyReport.map { "ricevuti \($0.received), combinazioni \($0.combinations), modificatori \($0.modifiers), comandi chiesti \($0.commandRequests)" }
            print("TASTI|«\(key)» non è arrivato all'app (tentativo \(attempt)); prima ricevuti \(before), adesso \(seen ?? "nulla")")
        }
        XCTFail("«\(key)» non arriva all'app\(isFirst ? ": \(Self.advice)" : ", che pure ne aveva già ricevute")", file: file, line: line)
        return false
    }

    /// Dopo un lancio: un tasto innocuo, finché UIKit ha chiesto all'app i suoi comandi (da lì il sistema le consegna le combinazioni).
    func warmUpKeyboard(file: StaticString = #filePath, line: UInt = #line) {
        for attempt in 1...5 {
            let before = keyReport?.commandRequests ?? 0
            typeKey(XCUIKeyboardKey.shift, modifierFlags: [])
            if waitForKeys({ $0.commandRequests > before }) { return }
            print("TASTI|riscaldamento: UIKit non ha chiesto i comandi (tentativo \(attempt))")
        }
        XCTFail("la tastiera non si collega: \(Self.advice)", file: file, line: line)
    }

    private static let advice = "i comandi dell'app non si registrano, o manca l'argomento \(reportsKeysArgument)"

    private func waitForKeys(_ done: (KeyReport) -> Bool) -> Bool {
        let deadline = Date().addingTimeInterval(2)
        repeat {
            if let report = keyReport, done(report) { return true }
            RunLoop.current.run(until: Date().addingTimeInterval(0.1))
        } while Date() < deadline
        return false
    }

    private struct KeyReport { var received, combinations, modifiers, commandRequests: Int }

    /// Che cosa l'app sa della tastiera; `nil` finché non è successo nulla.
    private var keyReport: KeyReport? {
        let parts = (windows.firstMatch.value as? String ?? "").split(separator: "|")
        guard parts.count == 5, parts[0] == "tasti", let received = Int(parts[1]), let combinations = Int(parts[2]),
              let modifiers = Int(parts[3]), let requests = Int(parts[4]) else { return nil }
        return KeyReport(received: received, combinations: combinations, modifiers: modifiers, commandRequests: requests)
    }
}
