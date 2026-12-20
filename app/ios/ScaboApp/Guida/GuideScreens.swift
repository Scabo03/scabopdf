//
//  GuideScreens.swift
//  ScaboApp — le SCHERMATE della guida (decisione 47): la proposta (al primo avvio, e una volta a chi ha già l'app), la ripresa
//  dopo una chiusura dell'app a guida a metà, la conferma dell'uscita, le scelte finali. Sono schermate dell'app sulla stessa
//  base delle conferme della rielaborazione (`ReprocessTextViewController`: titolo come intestazione, testo, pulsanti grandi,
//  Esc = l'azione che chiude senza fare nulla), non avvisi di sistema, che non reggono il testo molto grande.
//

import ScaboGuide
import UIKit

/// Una schermata della guida con un titolo, un testo e i suoi pulsanti.
class GuideTextScreen: ReprocessTextViewController {
    private(set) var heading: UILabel?

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        UIAccessibility.post(notification: .screenChanged, argument: heading)
    }

    func setUp(title screenTitle: String, heading text: String, paragraph: String) {
        title = screenTitle
        heading = addHeading(text)
        addParagraph(paragraph)
    }

    /// Chiusa la finestra, chi l'aveva presentata (di solito il lettore) riprende i comandi da tastiera: una finestra a foglio non
    /// lo fa ripassare da `viewWillAppear`, dove se li riprende di solito (lo stesso recupero della finestra della ricerca).
    /// Misurato nel simulatore dell'iPhone: dopo la domanda della ripresa sopra il lettore riaperto all'avvio, ⌘+ non arrivava.
    override func dismiss(animated flag: Bool, completion: (() -> Void)? = nil) {
        let presenter = navigationController?.presentingViewController ?? presentingViewController
        super.dismiss(animated: flag) {
            if let presenter, presenter.canBecomeFirstResponder { presenter.becomeFirstResponder() }
            completion?()
        }
    }

    /// Un interruttore con la sua etichetta, letto da VoiceOver come un interruttore solo.
    func addSwitch(_ text: String, isOn: Bool, identifier: String, changed: @escaping (Bool) -> Void) -> UISwitch {
        let label = UILabel()
        label.text = text
        label.numberOfLines = 0
        label.font = .preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .scaboText
        label.isAccessibilityElement = false
        let toggle = ScaboSwitch()
        toggle.isOn = isOn
        toggle.accessibilityLabel = text
        toggle.accessibilityIdentifier = identifier
        toggle.addAction(UIAction { [weak toggle] _ in changed(toggle?.isOn ?? false) }, for: .valueChanged)
        // L'etichetta va a capo e l'interruttore resta intero (misura del giro: sull'iPhone in verticale l'etichetta lunga
        // spingeva l'interruttore oltre il bordo destro, tagliato a metà).
        label.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        toggle.setContentCompressionResistancePriority(.required, for: .horizontal)
        toggle.setContentHuggingPriority(.required, for: .horizontal)
        let row = UIStackView(arrangedSubviews: [label, toggle])
        row.axis = .horizontal
        row.alignment = .center
        row.spacing = 12
        // L'interruttore di iOS 27 si disegna qualche punto oltre la sua cornice, e l'area scorrevole della schermata taglia ciò
        // che esce: un margine a destra lo tiene intero (fotografia del giro, sull'iPhone in verticale).
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 0, leading: 0, bottom: 0, trailing: 8)
        stack.addArrangedSubview(row)
        return toggle
    }

    static func present(_ screen: UIViewController, from presenter: UIViewController) {
        let nav = UINavigationController(rootViewController: screen)
        nav.modalPresentationStyle = .formSheet
        nav.isModalInPresentation = true   // si chiude solo coi suoi pulsanti (o Esc), mai trascinando
        presenter.present(nav, animated: Motion.animated())
    }
}

/// La proposta della guida: «Inizia la guida» o «Non ora». Esc = «Non ora».
final class GuideProposalScreen: GuideTextScreen {
    private let existingUser: Bool
    private let onChoice: (Bool) -> Void

    init(existingUser: Bool, onChoice: @escaping (Bool) -> Void) {
        self.existingUser = existingUser
        self.onChoice = onChoice
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        let heading = existingUser ? GuideWording.proposalTitleExisting : GuideWording.proposalTitle
        setUp(title: GuideWording.settingsSection, heading: heading, paragraph: GuideWording.proposalText)
        addButton(GuideWording.proposalStart, prominent: true, identifier: "guida.proposta.inizia") { [weak self] in
            self?.close(start: true)
        }
        addButton(GuideWording.proposalLater, prominent: false, identifier: "guida.proposta.nonora") { [weak self] in
            self?.close(start: false)
        }
        addParagraph(GuideWording.proposalLaterNote)
        escapeAction = { [weak self] in self?.close(start: false) }
    }

    private func close(start: Bool) {
        let onChoice = self.onChoice
        dismiss(animated: Motion.animated()) { onChoice(start) }
    }
}

/// La ripresa: «Riprendi la guida» o «Chiudi la guida». Esc = nessuna scelta adesso: la guida non riparte (mai imposta) e la
/// domanda torna al prossimo avvio, o quando la si riapre dalle Impostazioni.
final class GuideResumeScreen: GuideTextScreen {
    enum Choice { case resume, close, later }
    private let onChoice: (Choice) -> Void

    init(onChoice: @escaping (Choice) -> Void) {
        self.onChoice = onChoice
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUp(title: GuideWording.settingsSection, heading: GuideWording.resumeTitle, paragraph: GuideWording.resumeText)
        addButton(GuideWording.resumeContinue, prominent: true, identifier: "guida.ripresa.riprendi") { [weak self] in
            self?.close(.resume)
        }
        addButton(GuideWording.resumeClose, prominent: false, identifier: "guida.ripresa.chiudi") { [weak self] in
            self?.close(.close)
        }
        escapeAction = { [weak self] in self?.close(.later) }
    }

    private func close(_ choice: Choice) {
        let onChoice = self.onChoice
        dismiss(animated: Motion.animated()) { onChoice(choice) }
    }
}

/// La conferma dell'uscita: «Continua la guida» (prima, e Esc) o «Esci dalla guida».
final class GuideExitScreen: GuideTextScreen {
    private let onChoice: (Bool) -> Void

    init(onChoice: @escaping (Bool) -> Void) {
        self.onChoice = onChoice
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUp(title: GuideWording.settingsSection, heading: GuideWording.exitTitle, paragraph: GuideWording.exitText)
        addButton(GuideWording.exitContinue, prominent: true, identifier: "guida.uscita.continua") { [weak self] in
            self?.close(exit: false)
        }
        addButton(GuideWording.exitConfirm, prominent: false, identifier: "guida.uscita.esci") { [weak self] in
            self?.close(exit: true)
        }
        escapeAction = { [weak self] in self?.close(exit: false) }
    }

    private func close(exit: Bool) {
        let onChoice = self.onChoice
        dismiss(animated: Motion.animated()) { onChoice(exit) }
    }
}

/// Le scelte finali: tenere il documento della guida, tenere la nuova dimensione del testo. Spenti di serie: se non si sceglie
/// nulla tutto torna com'era. Esc = «Chiudi la guida» con le scelte com'erano.
final class GuideChoicesScreen: GuideTextScreen {
    private let documentAlreadyKept: Bool
    private let textSizeChanged: Bool
    private let onDone: (GuideFinalChoices) -> Void
    private var choices = GuideFinalChoices.restoreAll

    init(documentAlreadyKept: Bool, textSizeChanged: Bool, onDone: @escaping (GuideFinalChoices) -> Void) {
        self.documentAlreadyKept = documentAlreadyKept
        self.textSizeChanged = textSizeChanged
        self.onDone = onDone
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func viewDidLoad() {
        super.viewDidLoad()
        setUp(title: GuideWording.settingsSection, heading: GuideWording.choicesTitle, paragraph: GuideWording.choicesText)
        if documentAlreadyKept {
            addParagraph(GuideWording.keepDocumentAlreadyThere, identifier: "guida.scelte.documento.gia")
        } else {
            _ = addSwitch(GuideWording.keepDocument, isOn: false, identifier: "guida.scelte.documento") { [weak self] on in
                self?.choices.keepDocument = on
            }
        }
        if textSizeChanged {
            _ = addSwitch(GuideWording.keepTextSize, isOn: false, identifier: "guida.scelte.dimensione") { [weak self] on in
                self?.choices.keepTextSize = on
            }
        }
        addButton(GuideWording.choicesDone, prominent: true, identifier: "guida.scelte.chiudi") { [weak self] in self?.finish() }
        escapeAction = { [weak self] in self?.finish() }
    }

    private func finish() {
        let onDone = self.onDone
        let choices = self.choices
        dismiss(animated: Motion.animated()) { onDone(choices) }
    }
}
