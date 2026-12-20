//
//  GuidePanelView.swift
//  ScaboApp — il RIQUADRO DELLA GUIDA (decisione 47): in fondo allo schermo, il testo della frase che la guida dice (lo stesso
//  della voce, senza i tag), e i pulsanti «Ripeti» ed «Esci dalla guida». Si legge con VoiceOver e col display braille, si
//  vede in grande col testo dinamico, si tocca senza VoiceOver.
//
//  ── Dove sta per VoiceOver ─────────────────────────────────────────────────────────────────────────────────────────────
//
//  Nella Home il riquadro è una vista della schermata con le schede: l'ordine di lettura (`ScreenReadingOrder`) lo mette
//  DOPO il contenuto, l'ultimo blocco, raggiungibile anche toccando il fondo dello schermo. Nel lettore i contenitori sono
//  chiusi (§ 2.3): il riquadro non entra nel contenitore del testo, mai; i suoi tre elementi stanno in fondo al contenitore
//  dei COMANDI, come elementi d'accessibilità della barra (`accessoryElements`) con la cornice delle viste vere, che lì restano
//  nascoste all'accessibilità. Così, nel lettore, la guida si raggiunge come ogni comando: con lo strofinamento a due dita.
//

import ScaboGuide
import UIKit

final class GuidePanelView: UIView {

    let captionLabel = GuideCaptionLabel()
    /// Il testo della frase scorre quando non ci sta: il riquadro è alto al più il 45 per cento dello schermo, e una frase lunga
    /// sull'iPhone in orizzontale, o col testo molto grande, restava tagliata per chi legge con gli occhi (revisione del giro).
    private let captionScroll = UIScrollView()
    /// L'altezza minima del testo visibile quando la frase ha almeno due righe: due righe del carattere attuale (si aggiorna col
    /// testo dinamico); una frase di una riga resta di una riga.
    private lazy var captionMinHeight = captionScroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 44)
    let repeatButton = UIButton(configuration: .bordered())
    let exitButton = UIButton(configuration: .bordered())

    var onRepeat: (() -> Void)?
    var onExit: (() -> Void)?

    private let stack = UIStackView()
    private let buttons = UIStackView()

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .scaboCard
        layer.cornerRadius = 14
        layer.borderWidth = 1.5
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (panel: GuidePanelView, _: UITraitCollection) in panel.paintBorder() }
        paintBorder()
        accessibilityIdentifier = "guida.riquadro"
        accessibilityLanguage = "it"

        captionLabel.numberOfLines = 0
        captionLabel.font = .preferredFont(forTextStyle: .body)
        captionLabel.adjustsFontForContentSizeCategory = true
        captionLabel.textColor = .scaboText
        captionLabel.accessibilityIdentifier = "guida.testo"
        captionLabel.accessibilityTraits = .staticText
        captionLabel.setContentCompressionResistancePriority(.defaultHigh, for: .vertical)

        configure(repeatButton, title: GuideWording.repeatButton, identifier: "guida.ripeti",
                  hint: GuideWording.repeatHint) { [weak self] in self?.onRepeat?() }
        configure(exitButton, title: GuideWording.exitButton, identifier: "guida.esci",
                  hint: GuideWording.exitHint) { [weak self] in self?.onExit?() }

        buttons.axis = .horizontal
        buttons.spacing = 12
        buttons.distribution = .fillEqually
        buttons.addArrangedSubview(repeatButton)
        buttons.addArrangedSubview(exitButton)

        captionScroll.translatesAutoresizingMaskIntoConstraints = false
        captionScroll.alwaysBounceVertical = false
        captionScroll.showsVerticalScrollIndicator = true
        // Nessuno spazio automatico dalla zona sicura: nel lettore il riquadro sta proprio nella fascia che il lettore gli lascia
        // libera in fondo, e lo scorrimento avrebbe ricevuto uno spazio vuoto alto quanto lui (settima revisione).
        captionScroll.contentInsetAdjustmentBehavior = .never
        captionScroll.automaticallyAdjustsScrollIndicatorInsets = false
        captionLabel.translatesAutoresizingMaskIntoConstraints = false
        // L'etichetta resta alta quanto il suo testo (sopra l'altezza minima di due righe, priorità 745): una frase di una riga
        // non si allunga su due (settima revisione).
        captionLabel.setContentHuggingPriority(UILayoutPriority(760), for: .vertical)
        captionScroll.addSubview(captionLabel)
        // Alto quanto il testo se c'è posto (mai di più); più basso, e scorrevole, quando il riquadro arriva alla sua altezza
        // massima: questa priorità sta sotto la resistenza dei pulsanti, che restano interi. Quando si accorcia, il testo tiene
        // almeno due righe se lo spazio c'è (priorità appena più alta, sempre sotto i pulsanti).
        let fit = captionScroll.heightAnchor.constraint(equalTo: captionLabel.heightAnchor)
        fit.priority = UILayoutPriority(740)
        captionMinHeight.priority = UILayoutPriority(745)
        NSLayoutConstraint.activate([
            captionLabel.topAnchor.constraint(equalTo: captionScroll.contentLayoutGuide.topAnchor),
            captionLabel.bottomAnchor.constraint(equalTo: captionScroll.contentLayoutGuide.bottomAnchor),
            captionLabel.leadingAnchor.constraint(equalTo: captionScroll.contentLayoutGuide.leadingAnchor),
            captionLabel.trailingAnchor.constraint(equalTo: captionScroll.contentLayoutGuide.trailingAnchor),
            captionLabel.widthAnchor.constraint(equalTo: captionScroll.frameLayoutGuide.widthAnchor),
            captionScroll.heightAnchor.constraint(lessThanOrEqualTo: captionLabel.heightAnchor),
            fit,
            captionMinHeight,
        ])

        stack.axis = .vertical
        stack.spacing = 10
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(captionScroll)
        stack.addArrangedSubview(buttons)
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 12),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -12),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 14),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -14),
        ])
        isAccessibilityElement = false
        accessibilityElements = [captionLabel, repeatButton, exitButton]
        updateCaptionAccessibility()
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self, UITraitVerticalSizeClass.self]) {
            (panel: GuidePanelView, _: UITraitCollection) in
            panel.updateButtonAxis()
        }
        updateButtonAxis()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// La frase della guida: il testo si vede e si legge; VoiceOver la legge come «Guida: …». L'identificatore porta il nome
    /// della frase (per le prove d'interfaccia; VoiceOver non lo dice).
    func setCaption(_ text: String, clipId: String? = nil) {
        captionLabel.text = text
        captionLabel.accessibilityIdentifier = clipId.map { "guida.testo.\($0)" } ?? "guida.testo"
        updateCaptionAccessibility()
        // Una frase nuova si legge dall'inizio; se non ci sta, la barra di scorrimento si mostra un momento.
        captionScroll.setContentOffset(.zero, animated: false)
        DispatchQueue.main.async { [weak self] in
            guard let self else { return }
            if self.captionScroll.contentSize.height > self.captionScroll.bounds.height + 1 {
                self.captionScroll.flashScrollIndicators()
            }
        }
    }

    private func updateCaptionAccessibility() {
        let text = captionLabel.text ?? ""
        captionLabel.accessibilityLabel = text.isEmpty ? GuideWording.captionEmpty : "\(GuideWording.captionPrefix) \(text)"
    }

    /// Con il testo molto grande i due pulsanti vanno uno sotto l'altro (niente testo tagliato), ma non quando l'altezza è compatta
    /// (l'iPhone in orizzontale): lì la larghezza basta per affiancarli, e impilati lasciavano al testo della frase una riga sola
    /// (misura del giro). Il testo visibile tiene almeno due righe del suo carattere, quando la frase ne ha almeno due.
    private func updateButtonAxis() {
        let large = traitCollection.preferredContentSizeCategory.isAccessibilityCategory
        buttons.axis = large && traitCollection.verticalSizeClass != .compact ? .vertical : .horizontal
        captionMinHeight.constant = ceil(UIFont.preferredFont(forTextStyle: .body, compatibleWith: traitCollection).lineHeight * 2)
    }

    /// Il bordo del riquadro segue l'aspetto dell'app (un colore di livello non si aggiorna da sé).
    private func paintBorder() {
        layer.borderColor = UIColor.scaboControlBorder.resolvedColor(with: traitCollection).cgColor
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        paintBorder()
    }

    private func configure(_ button: UIButton, title: String, identifier: String, hint: String, action: @escaping () -> Void) {
        var config = UIButton.Configuration.bordered()
        config.title = title
        config.buttonSize = .medium
        config.titleLineBreakMode = .byWordWrapping
        button.configuration = config
        button.applyScaboLook(ScaboButtonLook(radius: 12))
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.accessibilityIdentifier = identifier
        button.accessibilityHint = hint
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        button.addAction(UIAction { _ in action() }, for: .touchUpInside)
    }

    // MARK: - I tre elementi dentro il contenitore dei comandi del lettore

    /// Gli elementi d'accessibilità che rappresentano il riquadro dentro un altro contenitore (la barra del lettore): stessa
    /// etichetta, stessa cornice, stessa azione delle viste vere.
    func accessoryElements(in container: UIView) -> [UIAccessibilityElement] {
        // Gli stessi elementi a ogni aggiornamento (etichette e cornici si leggono al momento): elementi nuovi a ogni frase o a
        // ogni spostamento sostituivano quello sotto il cursore di VoiceOver, che poteva perdere la posizione (revisione del giro).
        if proxyContainer === container, !proxies.isEmpty { return proxies }
        // La cornice è quella della parte visibile del testo (il riquadro scorrevole), non dell'etichetta intera.
        let caption = PanelProxyElement(accessibilityContainer: container, view: captionScroll)
        caption.labelProvider = { [weak self] in self?.captionLabel.accessibilityLabel }
        caption.identifierProvider = { [weak self] in self?.captionLabel.accessibilityIdentifier }
        caption.accessibilityTraits = .staticText
        let rep = PanelProxyElement(accessibilityContainer: container, view: repeatButton)
        rep.labelProvider = { GuideWording.repeatButton }
        rep.accessibilityHint = GuideWording.repeatHint
        rep.accessibilityTraits = .button
        rep.accessibilityIdentifier = "guida.ripeti"
        rep.onActivate = { [weak self] in self?.onRepeat?() }
        let ex = PanelProxyElement(accessibilityContainer: container, view: exitButton)
        ex.labelProvider = { GuideWording.exitButton }
        ex.accessibilityHint = GuideWording.exitHint
        ex.accessibilityTraits = .button
        ex.accessibilityIdentifier = "guida.esci"
        ex.onActivate = { [weak self] in self?.onExit?() }
        proxies = [caption, rep, ex]
        proxyContainer = container
        return proxies
    }

    private var proxies: [UIAccessibilityElement] = []
    private weak var proxyContainer: UIView?
}

/// L'etichetta della frase: dentro l'area che scorre, per VoiceOver la sua cornice è la parte visibile, non l'etichetta intera
/// (che con una frase lunga copriva i pulsanti e usciva dallo schermo: settima revisione).
final class GuideCaptionLabel: UILabel {
    override var accessibilityFrame: CGRect {
        get {
            guard let scroll = superview as? UIScrollView else { return super.accessibilityFrame }
            let visible = scroll.bounds.intersection(frame)
            return UIAccessibility.convertToScreenCoordinates(visible.isNull ? scroll.bounds : visible, in: scroll)
        }
        set { super.accessibilityFrame = newValue }
    }
}

/// Un elemento d'accessibilità con la cornice (sempre attuale) di una vista vera del riquadro; se ha un'azione, la esegue come
/// il pulsante vero (VoiceOver, Controllo vocale, Controllo interruttori, Accesso completo da tastiera).
private final class PanelProxyElement: UIAccessibilityElement {
    private weak var view: UIView?
    var onActivate: (() -> Void)?
    var labelProvider: (() -> String?)?
    var identifierProvider: (() -> String?)?

    init(accessibilityContainer container: Any, view: UIView) {
        self.view = view
        super.init(accessibilityContainer: container)
    }

    override var accessibilityLabel: String? {
        get { labelProvider?() }
        set {}
    }

    override var accessibilityIdentifier: String? {
        get { identifierProvider?() ?? super.accessibilityIdentifier }
        set { super.accessibilityIdentifier = newValue }
    }

    override var accessibilityFrame: CGRect {
        get { view.map { UIAccessibility.convertToScreenCoordinates($0.bounds, in: $0) } ?? .zero }
        set {}
    }

    override func accessibilityActivate() -> Bool {
        guard let onActivate else { return false }
        onActivate()
        return true
    }
}
