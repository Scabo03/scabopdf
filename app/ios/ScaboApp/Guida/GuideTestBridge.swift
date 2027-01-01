//
//  GuideTestBridge.swift
//  ScaboApp — il PONTE fra le prove d'interfaccia della guida e VoiceOver (decisione 47; giro «la guida ha la precedenza su
//  VoiceOver», 15 dicembre 2026). SOLO nelle build di sviluppo e SOLO con l'argomento di lancio `-uiTestGuidePonte`: assente
//  dalle build di TestFlight.
//
//  Il servizio VoiceOver dei test (`XCUIDevice.voiceOverService`) sposta il cursore e legge ciò che VoiceOver dice, ma non fa
//  lo strofinamento a due dita, il doppio tocco, il tocco magico né le azioni personalizzate. Il ponte le fa come le fa VoiceOver:
//  sull'elemento che ha il cursore, chiamando lo stesso metodo che VoiceOver chiama (`accessibilityPerformEscape`,
//  `accessibilityPerformMagicTap`, `accessibilityActivate` o il tocco sul controllo, il gestore dell'azione). Il resto è vero, non simulato: l'app cambia contenitore e sposta il cursore, e
//  VoiceOver parla. I comandi arrivano dalla prova con una notifica di Darwin (il processo della prova e quello
//  dell'app sono due); ogni comando si annota, con l'ora, nella stessa traccia della guida (`Documents/guida_traccia.txt`),
//  così il tempo fra il gesto e la frase si misura con un orologio solo.
//

#if DEBUG
import UIKit

enum GuideTestBridge {

    static var isRequested: Bool { CommandLine.arguments.contains("-uiTestGuidePonte") }

    /// Il prefisso delle notifiche di Darwin, e i comandi.
    static let prefix = "com.scabo.scabopdf.guida.ponte."
    /// `schermata-avanti` è ⌘↓ della lettura: con VoiceOver acceso, nel simulatore i comandi col Comando non scattano.
    static let commands = ["scrub", "attiva", "tocco-magico", "azione-segnalibro", "azione-richiamo", "schermata-avanti", "tieni-premuto"]

    /// Comincia ad ascoltare i comandi della prova.
    static func start() {
        guard isRequested else { return }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        for command in commands {
            CFNotificationCenterAddObserver(center, nil, { _, _, name, _, _ in
                guard let raw = name?.rawValue as String?, raw.hasPrefix(GuideTestBridge.prefix) else { return }
                let command = String(raw.dropFirst(GuideTestBridge.prefix.count))
                DispatchQueue.main.async { GuideTestBridge.perform(command) }
            }, (prefix + command) as CFString, nil, .deliverImmediately)
        }
        log("ponte:pronto")
    }

    /// Esegue un comando sull'elemento che ha il cursore di VoiceOver.
    static func perform(_ command: String) {
        guard let focused = UIAccessibility.focusedElement(using: .notificationVoiceOver) as? NSObject else {
            log("ponte:\(command):nessun-cursore")
            return
        }
        // L'ora del gesto: prima di agire, come il dito che si alza; e su quale elemento.
        log("ponte:\(command):\((focused.accessibilityLabel ?? "").prefix(40)):\(type(of: focused))")
        let done: Bool
        switch command {
        case "scrub": done = chain(from: focused).contains { $0.accessibilityPerformEscape() }
        case "attiva": done = activate(focused)
        case "tocco-magico": done = chain(from: focused).contains { $0.accessibilityPerformMagicTap() }
        case "azione-segnalibro": done = performAction(named: "Aggiungi segnalibro", on: focused)
        case "azione-richiamo": done = performAction(named: "Vai al testo del richiamo", on: focused)
        case "tieni-premuto":   // la scorciatoia della riga di un file: la nota personale
            let row = chain(from: focused).lazy.compactMap { $0 as? LibraryRowCell }.first
            row?.onNote?()
            done = row?.onNote != nil
        case "schermata-avanti":
            let text = chain(from: focused).lazy.compactMap { $0 as? ContinuousReadingView }.first
            text?.scrollByViewport(forward: true)
            done = text != nil
        default: done = false
        }
        if !done { log("ponte:\(command):niente-da-fare") }
    }

    /// Dall'elemento in su, come VoiceOver quando cerca chi risponde: i contenitori d'accessibilità, poi la catena dei
    /// risponditori.
    private static func chain(from element: NSObject) -> [NSObject] {
        var out: [NSObject] = []
        var current: NSObject? = element
        while let c = current, out.count < 100 {
            out.append(c)
            if let r = c as? UIResponder {
                current = r.next
            } else {
                current = (c as? UIAccessibilityElement)?.accessibilityContainer as? NSObject
            }
        }
        return out
    }

    /// Il doppio tocco: l'attivazione dell'elemento, o il tocco sul controllo che lo contiene.
    private static func activate(_ element: NSObject) -> Bool {
        // Un campo: il doppio tocco lo apre alla scrittura.
        if let field = chain(from: element).first(where: { $0 is UITextField }) as? UITextField { return field.becomeFirstResponder() }
        if element.accessibilityActivate() { return true }
        for case let control as UIControl in chain(from: element) where control.isEnabled {
            control.sendActions(for: .touchDown)
            control.sendActions(for: .touchUpInside)
            return true
        }
        return false
    }

    /// Un'azione personalizzata dell'elemento, cercata per nome.
    private static func performAction(named name: String, on element: NSObject) -> Bool {
        guard let action = element.accessibilityCustomActions?.first(where: { $0.name.hasPrefix(name) }) else { return false }
        if let handler = action.actionHandler { return handler(action) }
        guard let target = action.target as? NSObject, target.responds(to: action.selector) else { return false }
        target.perform(action.selector, with: action)
        return true
    }

    /// Una riga nella traccia della guida, con l'ora del sistema in millisecondi (come `GuideCoordinator.trace`).
    static func log(_ event: String) {
        let line = "\(Int(ProcessInfo.processInfo.systemUptime * 1000)) \(event)\n"
        guard let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else { return }
        let url = dir.appendingPathComponent("guida_traccia.txt")
        if let h = try? FileHandle(forWritingTo: url) {
            h.seekToEndOfFile()
            h.write(Data(line.utf8))
            try? h.close()
        } else {
            try? Data(line.utf8).write(to: url)
        }
    }
}
#endif
