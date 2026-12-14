//
//  GuideProbe.swift
//  ScaboApp — la SONDA del cancello di VoiceOver della guida (decisione 47). SOLO nelle build di sviluppo e SOLO con
//  l'argomento di lancio `-uiTestGuideSonda`: assente dalle build di TestFlight.
//
//  Misura, con VoiceOver vero (lo accende la prova d'interfaccia `GuideUITests`), che cosa fa VoiceOver con le sentinelle
//  candidate: un annuncio a priorità bassa con un testo brevissimo. Per ogni candidata:
//   - a VoiceOver zitto: dopo quanti millisecondi arriva la conferma di fine, e se è «riuscito»;
//   - a VoiceOver occupato da una frase lunga: se la sentinella aspetta la fine della frase (in coda) o no.
//  Gli esiti vanno in un'etichetta accessibile (`guida.sonda.esito`) che la prova legge; la prova intanto registra ciò che
//  VoiceOver pronuncia.
//

#if DEBUG
@preconcurrency import UIKit

enum GuideProbe {

    static var isRequested: Bool { CommandLine.arguments.contains("-uiTestGuideSonda") }

    /// Le sentinelle candidate, con il nome che compare negli esiti.
    static let candidates: [(String, String)] = [
        ("spazio-indivisibile", "\u{00A0}"),
        ("spazio", " "),
        ("unione-di-parola", "\u{2060}"),
        ("punto", "."),
        ("punto-medio", "\u{00B7}"),
    ]

    static let longSentence = "Questa è una frase lunga di prova per la sonda della guida: VoiceOver la legge per intero, "
        + "parola per parola, e intanto la sentinella dovrebbe aspettare in coda dietro di lei, senza interromperla."

    static func run(in window: UIWindow) {
        guard isRequested else { return }
        let label = UILabel()
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .footnote)
        label.accessibilityIdentifier = "guida.sonda.esito"
        label.text = "sonda: in corso"
        label.translatesAutoresizingMaskIntoConstraints = false
        window.addSubview(label)
        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: window.leadingAnchor, constant: 20),
            label.trailingAnchor.constraint(equalTo: window.trailingAnchor, constant: -20),
            label.bottomAnchor.constraint(equalTo: window.safeAreaLayoutGuide.bottomAnchor, constant: -20),
        ])
        Task { @MainActor in
            var lines: [String] = []
            // Si aspetta che VoiceOver sia acceso (lo accende la prova) e che abbia detto la schermata.
            for _ in 0..<60 where !UIAccessibility.isVoiceOverRunning { try? await Task.sleep(nanoseconds: 500_000_000) }
            lines.append("voiceover:\(UIAccessibility.isVoiceOverRunning)")
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            for (name, text) in candidates {
                // A VoiceOver zitto.
                let idle = await post(text, priority: .low, timeout: 6)
                lines.append("zitto|\(name)|\(idle)")
                try? await Task.sleep(nanoseconds: 1_500_000_000)
                // A VoiceOver occupato: la frase lunga, poi la sentinella 300 ms dopo.
                let t0 = ProcessInfo.processInfo.systemUptime
                async let long = post(longSentence, priority: .default, timeout: 30)
                try? await Task.sleep(nanoseconds: 300_000_000)
                let sentinel = await post(text, priority: .low, timeout: 30)
                let longResult = await long
                let ms = Int((ProcessInfo.processInfo.systemUptime - t0) * 1000)
                lines.append("occupato|\(name)|frase \(longResult)|sentinella \(sentinel)|totale \(ms)ms")
                label.text = lines.joined(separator: "\n")
                label.accessibilityLabel = lines.joined(separator: " ;; ")
                try? await Task.sleep(nanoseconds: 2_000_000_000)
            }
            lines.append("fine")
            label.text = lines.joined(separator: "\n")
            label.accessibilityLabel = lines.joined(separator: " ;; ")
        }
    }

    /// Lo stato di un'attesa: chiusa una volta sola (dalla conferma o dal tempo massimo).
    private final class Wait: @unchecked Sendable {
        var done = false
        var token: NSObjectProtocol?
    }

    /// Pubblica un annuncio e aspetta la sua conferma di fine: «ms|riuscito» o «ms|interrotto» o «nessuna-conferma».
    @MainActor
    static func post(_ text: String, priority: UIAccessibilityPriority, timeout: TimeInterval) async -> String {
        await withCheckedContinuation { (cont: CheckedContinuation<String, Never>) in
            let t0 = ProcessInfo.processInfo.systemUptime
            let wait = Wait()
            wait.token = NotificationCenter.default.addObserver(forName: UIAccessibility.announcementDidFinishNotification,
                                                                object: nil, queue: .main) { note in
                guard !wait.done, (note.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String) == text else { return }
                wait.done = true
                if let token = wait.token { NotificationCenter.default.removeObserver(token) }
                let ok = (note.userInfo?[UIAccessibility.announcementWasSuccessfulUserInfoKey] as? NSNumber)?.boolValue ?? false
                let ms = Int((ProcessInfo.processInfo.systemUptime - t0) * 1000)
                cont.resume(returning: "\(ms)ms|\(ok ? "riuscito" : "interrotto")")
            }
            let attributed = NSAttributedString(string: text, attributes: [.accessibilitySpeechAnnouncementPriority: priority])
            UIAccessibility.post(notification: .announcement, argument: attributed)
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
                guard !wait.done else { return }
                wait.done = true
                if let token = wait.token { NotificationCenter.default.removeObserver(token) }
                cont.resume(returning: "nessuna-conferma")
            }
        }
    }
}
#endif
