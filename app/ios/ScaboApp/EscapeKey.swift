//
//  EscapeKey.swift
//  ScaboApp
//
//  ESC COME «ANNULLA» O «CHIUDI» (giro «ricerca nella libreria», 2026-10-20; decisione 2 del referto della ricerca nel
//  libro). In ogni finestra dell'app aperta sopra il lettore o sopra la Home che ha un pulsante «Annulla» o «Chiudi», il
//  tasto Esc fa la stessa cosa di quel pulsante, e mai qualcosa di nascosto sotto la finestra.
//
//  ── Come ──────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  Ogni finestra con quel pulsante dichiara la sua azione (`EscapeClosable`: la stessa funzione del pulsante). La
//  FINESTRA DELLA SCENA (`ScaboWindow`) chiude la catena dei destinatari dei tasti: chiunque abbia i tasti — un campo
//  della finestra, la finestra stessa, o il lettore rimasto sotto (che con una finestra sopra non tiene più nessun comando:
//  `ContinuousReadingViewController.keyCommands`) — un Esc che nessuno prende prima arriva qui, e qui si fa l'azione della
//  finestra PIÙ IN ALTO, se ne ha una. Se la finestra più in alto non ne ha (un avviso di sistema, che Esc lo gestisce da
//  sé; una finestra senza «Annulla»/«Chiudi»), Esc non fa nulla: mai l'azione di una finestra più sotto, mai il lettore.
//  La finestra della ricerca nel libro tiene il suo Esc (lo stesso «Annulla»), che arriva prima.
//
//  Lo stesso vale per il gesto di uscita di VoiceOver (lo scrub a due dita) quando nessun elemento lo prende prima.
//

import UIKit

/// Una finestra dell'app con un pulsante «Annulla» o «Chiudi»: Esc fa la stessa cosa.
protocol EscapeClosable: AnyObject {
    /// Vero se in questo momento la finestra mostra il pulsante (per esempio no ai livelli interni di una scelta, dove c'è
    /// «Indietro»).
    var hasEscapeAction: Bool { get }
    /// L'azione del pulsante, la stessa.
    func performEscapeAction()
}

extension EscapeClosable {
    var hasEscapeAction: Bool { true }
}

/// La finestra della scena: instrada Esc all'azione «Annulla»/«Chiudi» della finestra più in alto (vedi l'intestazione).
final class ScaboWindow: UIWindow {

    /// La schermata presentata più in alto, o `nil` se non ce n'è.
    static func topmostPresented(from root: UIViewController?) -> UIViewController? {
        var top = root?.presentedViewController
        while let next = top?.presentedViewController { top = next }
        return top
    }

    /// La finestra a cui va Esc, se la più in alto ne ha l'azione in questo momento.
    static func escapeTarget(from root: UIViewController?) -> EscapeClosable? {
        guard let top = topmostPresented(from: root), !(top is UIAlertController) else { return nil }
        let shown = (top as? UINavigationController)?.topViewController ?? top
        guard let target = shown as? EscapeClosable, target.hasEscapeAction else { return nil }
        // Una schermata che se ne sta già andando non riceve più nulla.
        guard !top.isBeingDismissed, !shown.isBeingDismissed else { return nil }
        return target
    }

    #if DEBUG
    /// Solo per le prove d'interfaccia, con l'argomento `-uiTestTasti`: che cosa l'app sa della tastiera, nel valore d'accessibilità della
    /// finestra («tasti|ricevuti|di cui combinazioni|modificatori dell'ultimo|volte che UIKit ha chiesto i comandi|carattere dell'ultimo»). La
    /// prova deve sapere se il tasto che ha battuto è arrivato o se il sistema l'ha dato a un altro processo, e che cosa scrive con la
    /// disposizione in uso: `KeyTyping.swift`, fra le prove, dice perché.
    private static let reportsKeys = CommandLine.arguments.contains("-uiTestTasti")
    private var keyReport = (received: 0, combinations: 0, modifiers: 0, commandRequests: 0, character: "") {
        didSet {
            accessibilityValue = ["tasti", "\(keyReport.received)", "\(keyReport.combinations)", "\(keyReport.modifiers)",
                                  "\(keyReport.commandRequests)", keyReport.character].joined(separator: "|")
        }
    }

    override func sendEvent(_ event: UIEvent) {
        if Self.reportsKeys, let presses = (event as? UIPressesEvent)?.allPresses {
            // Da `keyboardLeftControl` in poi sono i modificatori da soli.
            for case let key? in presses.filter({ $0.phase == .began }).map(\.key)
            where key.keyCode.rawValue < UIKeyboardHIDUsage.keyboardLeftControl.rawValue {
                let modifiers = key.modifierFlags.intersection([.shift, .control, .alternate, .command])
                keyReport.modifiers = modifiers.rawValue
                keyReport.character = key.charactersIgnoringModifiers   // ciò che UIKit confronta coi comandi dell'app
                if !modifiers.subtracting(.shift).isEmpty { keyReport.combinations += 1 }
                keyReport.received += 1
            }
        }
        super.sendEvent(event)
    }
    #endif

    override var keyCommands: [UIKeyCommand]? {
        #if DEBUG
        if Self.reportsKeys { keyReport.commandRequests += 1 }
        #endif
        guard Self.escapeTarget(from: rootViewController) != nil else { return super.keyCommands }
        let esc = UIKeyCommand(input: UIKeyCommand.inputEscape, modifierFlags: [], action: #selector(escapePressed))
        esc.wantsPriorityOverSystemBehavior = true
        return (super.keyCommands ?? []) + [esc]
    }

    @objc private func escapePressed() {
        Self.escapeTarget(from: rootViewController)?.performEscapeAction()
    }

    override func accessibilityPerformEscape() -> Bool {
        if let target = Self.escapeTarget(from: rootViewController) {
            target.performEscapeAction()
            return true
        }
        return super.accessibilityPerformEscape()
    }

    /// Il tocco magico (due tocchi con due dita) SOLO a guida in corso (decisione 47): ferma la voce della guida o le fa
    /// ripetere l'ultima istruzione. Senza la guida in corso la risposta è quella di sempre (il sistema decide).
    override func accessibilityPerformMagicTap() -> Bool {
        if GuideCoordinator.shared.handleMagicTap() { return true }
        return super.accessibilityPerformMagicTap()
    }
}
