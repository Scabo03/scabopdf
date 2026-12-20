//
//  ProcessingViewController.swift
//  ScaboApp
//
//  La finestra di elaborazione BLOCCANTE e MODALE (§ 12.9, decisione C). Mentre l'app elabora il
//  PDF importato: oscura lo schermo, blocca l'interazione sottostante, espone l'avanzamento
//  bi-modale (barra visiva + percentuale testuale annunciabile), e offre il tasto Annulla che
//  interrompe l'elaborazione in modo pulito. L'esito (successo / annullamento / errore in prosa)
//  è consegnato al presentatore via `onOutcome`.
//
//  ── Sigillatura modale (§ 2.3) ──────────────────────────────────────────────────────────────
//
//  `accessibilityViewIsModal = true` + `isModalInPresentation = true`: lo swipe VoiceOver resta
//  dentro la finestra (stato di avanzamento + Annulla) e non raggiunge nulla sotto; la finestra
//  non è scartabile con lo swipe-giù. È il container di accessibilità corrente finché è aperta.
//
//  ── Annunci MODERATI (no mitragliamento) ────────────────────────────────────────────────────
//
//  VoiceOver NON annuncia ogni singola percentuale. Si annuncia a scatti sensati: il cambio di
//  FASE (estrazione → struttura → impaginazione) e ogni nuovo DECILE di avanzamento (~10%). La
//  percentuale puntuale resta sempre interrogabile come `accessibilityValue` dell'elemento di
//  stato, senza essere sparata a ogni tick.
//
//  ── Percentuale REALE (mai finta) ───────────────────────────────────────────────────────────
//
//  La barra e la percentuale riflettono il progresso VERO della catena (pagine elaborate),
//  calcolato dal `DocumentProcessor`. Niente avanzamento simulato/temporizzato.
//

import UIKit
import ScaboChain
import ScaboCore

final class ProcessingViewController: UIViewController {

    /// Esito dell'elaborazione, consegnato al presentatore (che gestisce dismissal e navigazione).
    var onOutcome: ((DocumentProcessor.Outcome) -> Void)?

    private let fileURL: URL
    private let sourceName: String
    private let granularityTarget: Int
    private let buildDoctrine: Bool
    private let processor: DocumentProcessing

    /// Il riconoscimento di tabelle e figure è saltato per una ragione da riprovare (memoria, modello)? Da leggere dopo
    /// l'esito, per segnare il libro (`ArchivedDocument.visualResourcesSkipped`).
    var visualResourcesMissingReason: String? {
        (processor as? DocumentProcessor)?.visualResourcesMissingReason
    }

    /// Player dei segnali acustici (seam per i test). Stati cablati: `loading` (in loop
    /// mentre l'elaborazione è in corso), `completion` (successo), `error` (fallimento).
    private let signalPlayer: SignalPlaying

    /// Una sola consegna dell'esito (Annulla immediato + completion del processor convergono qui).
    private var finished = false

    /// Gli annunci moderati (ultimo decile e ultima fase annunciati): la regola condivisa con il Mac (ScaboChain
    /// `ProcessingWording.swift`, dal 2026-11-08).
    private var announcements = ProcessingAnnouncements()

    // MARK: - UI

    private let card: UIView = {
        let view = UIView()
        view.backgroundColor = .scaboCard
        view.layer.cornerRadius = 16
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = ProcessingWording.title
        label.font = UIFont.preferredFont(forTextStyle: .headline)
        label.textColor = .scaboText
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let fileLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .scaboTextSecondary
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let progressView: UIProgressView = {
        let view = UIProgressView(progressViewStyle: .default)
        view.progress = 0
        view.progressTintColor = .scaboAccent
        view.trackTintColor = .scaboSeparator
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    /// Elemento di stato bi-modale: visivamente mostra "Fase — NN%"; per VoiceOver porta la fase
    /// come `accessibilityLabel` e la percentuale come `accessibilityValue` (interrogabile a
    /// richiesta, senza annunci a raffica).
    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.preferredFont(forTextStyle: .body)
        label.textColor = .scaboText
        label.adjustsFontForContentSizeCategory = true
        label.numberOfLines = 0
        label.textAlignment = .center
        label.translatesAutoresizingMaskIntoConstraints = false
        label.isAccessibilityElement = true
        return label
    }()

    private let cancelButton: UIButton = {
        var config = UIButton.Configuration.bordered()
        config.title = ProcessingWording.cancelTitle
        let button = UIButton(configuration: config)
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.translatesAutoresizingMaskIntoConstraints = false
        button.accessibilityLabel = ProcessingWording.cancelTitle
        button.accessibilityHint = ProcessingWording.cancelHint
        button.applyScaboLook()
        return button
    }()

    // MARK: - Init

    init(
        fileURL: URL,
        sourceName: String,
        granularityTarget: Int = DEFAULT_GRANULARITY_TARGET,
        buildDoctrine: Bool = true,
        processor: DocumentProcessing = DocumentProcessor(),
        signalPlayer: SignalPlaying = SignalPlayer.shared
    ) {
        self.fileURL = fileURL
        self.sourceName = sourceName
        self.granularityTarget = granularityTarget
        self.buildDoctrine = buildDoctrine
        self.processor = processor
        self.signalPlayer = signalPlayer
        super.init(nibName: nil, bundle: nil)
        modalPresentationStyle = .overFullScreen
        modalTransitionStyle = .crossDissolve
        isModalInPresentation = true   // niente swipe-giù per scartare
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato: ProcessingViewController è costruito in codice.")
    }

    // MARK: - Ciclo di vita

    override func viewDidLoad() {
        super.viewDidLoad()
        // Oscura lo schermo sottostante (blocco visivo + modale).
        view.backgroundColor = UIColor.black.withAlphaComponent(0.6)
        layoutCard()
        fileLabel.text = sourceName
        applyStatus(phaseLabel: ProcessingWording.openingPhaseLabel, percent: 0)
        cancelButton.addTarget(self, action: #selector(cancelTapped), for: .touchUpInside)

        // Sigillatura modale di accessibilità: solo stato + Annulla raggiungibili via swipe.
        view.accessibilityViewIsModal = true
        view.accessibilityElements = [statusLabel, cancelButton]
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        DecorationsCover.setVeiled(false)
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        DecorationsCover.setVeiled(true)   // sotto il velo niente si muove mentre l'app lavora
        // Avvia l'elaborazione DOPO la comparsa (gli annunci VoiceOver atterrano nel container
        // modale corretto). Una sola volta.
        startProcessingIfNeeded()
    }

    private var started = false
    private func startProcessingIfNeeded() {
        guard !started else { return }
        started = true
        // Segnale di stato "in corso": parte all'avvio reale dell'elaborazione e gira in
        // loop finché non arriva l'esito (clip breve, l'elaborazione può durare di più).
        signalPlayer.playLooping(.loading)
        processor.process(
            fileURL: fileURL,
            sourceName: sourceName,
            granularityTarget: granularityTarget,
            buildDoctrine: buildDoctrine,
            onProgress: { [weak self] progress in self?.apply(progress) },
            completion: { [weak self] outcome in self?.finish(outcome) }
        )
    }

    // MARK: - Avanzamento

    private func apply(_ progress: DocumentProcessor.Progress) {
        let fraction = ProcessingWording.clampedFraction(progress.fraction)
        let percent = ProcessingWording.percent(ofClampedFraction: fraction)
        progressView.setProgress(Float(fraction), animated: true)
        applyStatus(phaseLabel: progress.phaseLabel, percent: percent)
        announceModerately(phaseLabel: progress.phaseLabel, percent: percent, fraction: fraction)
    }

    private func applyStatus(phaseLabel: String, percent: Int) {
        statusLabel.text = ProcessingWording.statusText(phaseLabel: phaseLabel, percent: percent)
        statusLabel.accessibilityLabel = phaseLabel
        statusLabel.accessibilityValue = ProcessingWording.spokenPercent(percent)
    }

    /// Annunci a scatti sensati: cambio di fase e ogni nuovo decile. Mai ogni singolo tick.
    private func announceModerately(phaseLabel: String, percent: Int, fraction: Double) {
        for text in announcements.announcements(phaseLabel: phaseLabel, percent: percent, fraction: fraction) {
            UIAccessibility.post(notification: .announcement, argument: text)
        }
    }

    // MARK: - Annulla / esito

    @objc private func cancelTapped() {
        // Cancellazione cooperativa del lavoro in background + risposta immediata in UI.
        processor.cancel()
        cancelButton.isEnabled = false
        finish(.cancelled)
    }

    /// Punto unico e idempotente di consegna dell'esito (Annulla e completion del processor
    /// convergono qui; il primo vince, il resto è ignorato).
    private func finish(_ outcome: DocumentProcessor.Outcome) {
        guard !finished else { return }
        finished = true
        // Consegnato l'esito non si annulla più: dopo un'elaborazione riuscita la schermata resta su finché i passi pesanti
        // della libreria non sono finiti, e «Annulla» (con Esc, che lo segue) si spegne invece di restare attivo e ignorato
        // (giro «prove rifatte e granularità», 2026-11-10, rilievo R7 della revisione indipendente).
        cancelButton.isEnabled = false
        // Chiude il segnale "in corso" e suona l'esito: completamento o errore. Su
        // annullamento non si suona nulla (l'utente torna alla Home nuda in silenzio).
        signalPlayer.stop(.loading)
        switch outcome {
        case .success:
            signalPlayer.play(.completion)
        case .failure:
            signalPlayer.play(.error)
        case .cancelled:
            break
        }
        onOutcome?(outcome)
    }

    // MARK: - Introspezione per i test

    /// Vero se la finestra è un container modale sigillato (swipe confinato a stato + Annulla).
    var isModalSealedForTesting: Bool { view.accessibilityViewIsModal }
    /// La percentuale puntuale esposta a VoiceOver come valore dell'elemento di stato.
    var statusValueForTesting: String? { statusLabel.accessibilityValue }
    /// La frazione attuale della barra visiva.
    var progressFractionForTesting: Float { progressView.progress }
    /// Applica un avanzamento (per verificare gli aggiornamenti UI senza avviare l'elaborazione).
    func applyForTesting(_ progress: DocumentProcessor.Progress) { apply(progress) }
    /// Simula il tocco su Annulla (senza avviare l'elaborazione reale).
    func cancelForTesting() { cancelTapped() }
    /// Consegna un esito (per verificare i segnali acustici di stato senza l'elaborazione reale).
    func finishForTesting(_ outcome: DocumentProcessor.Outcome) { finish(outcome) }
    /// Avvia il segnale "in corso" come farebbe l'avvio reale (per i test, senza estrazione).
    func startSignalForTesting() { startProcessingIfNeeded() }

    // MARK: - Layout

    private func layoutCard() {
        view.addSubview(card)
        let stack = UIStackView(arrangedSubviews: [titleLabel, fileLabel, progressView, statusLabel, cancelButton])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)

        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            card.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 24),
            card.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -24),
            card.widthAnchor.constraint(lessThanOrEqualToConstant: 420),

            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24),
        ])
    }
}

// Esc = «Annulla» (EscapeKey.swift, giro «ricerca nella libreria»).
extension ProcessingViewController: EscapeClosable {
    /// Finché l'elaborazione è in corso e «Annulla» si può premere.
    var hasEscapeAction: Bool { cancelButton.isEnabled && !cancelButton.isHidden && cancelButton.window != nil }
    func performEscapeAction() { cancelTapped() }
}
