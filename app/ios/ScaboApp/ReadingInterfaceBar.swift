//
//  ReadingInterfaceBar.swift
//  ScaboApp
//
//  Il SECONDO container di accessibilità della reading view (§ 2.3, § 3.1): la zona
//  dell'interfaccia, separata e CHIUSA rispetto al container del testo. In questa sessione ospita
//  due soli elementi — il titolo "Lettura Continua" e il tasto "Indietro" — ma è posata fin d'ora
//  come il container permanente dove in futuro vivrà la barra strumenti piena (selettore Layout,
//  indicatore di pagina, ecc.).
//
//  ── Container chiuso (il punto strutturale, inderogabile) ────────────────────────────────────
//
//  `isAccessibilityElement = false` (è un container, non una foglia) e `accessibilityElements` è
//  l'elenco ESPLICITO e ordinato dei soli elementi d'interfaccia: VoiceOver, dentro questo
//  container, attraversa esclusivamente [Indietro, titolo]. Mai un elemento di testo del
//  documento. Lo `accessibilityContainerType = .semanticGroup` dichiara la natura di gruppo.
//
//  Scenario blindato (§ 2.2/§ 2.3): il container ATTIVO è modale (lo decide il view controller),
//  così lo swipe non sconfina mai fra i container. Il passaggio DA/VERSO il container del testo
//  avviene SOLO col gesto di scrub a due dita: l'override `accessibilityPerformEscape` instrada
//  l'`onEscape` impostato dal view controller, che riattiva il container del testo riportando il
//  fuoco dove l'utente era. Nessun gesto VoiceOver è ridefinito (§ 2.4): si definisce solo la
//  risposta dell'elemento all'azione di escape. (Vedi la nota di testata del view controller per
//  perché la versione "aperta con tocco" non è realizzabile in modo affidabile senza modalità.)
//

import UIKit
import ScaboCore

final class ReadingInterfaceBar: UIView {

    /// I tasti della barra (decisione 48): pieni o col contorno. Le MISURE dei tasti sono quelle di prima (margini, carattere, distanze), a
    /// ogni larghezza e a ogni taglia del testo: la barra non prende mai una riga o un punto in più, e il testo non perde niente. La forma
    /// sta tre punti dentro l'area che si tocca, e dove serve esce dai lati, nello spazio vuoto fra i comandi. Niente vetro: dietro c'è un
    /// colore uniforme, e qui niente si muove.
    static let look = ScaboButtonLook(radius: 10, backgroundInsets: barInsets, outsetAtLargeText: 4)
    private static let barInsets = NSDirectionalEdgeInsets(top: 3, leading: 0, bottom: 3, trailing: 0)

    /// Un tasto a icona della barra.
    private static func iconButton(_ symbol: String, label: String, hint: String? = nil) -> UIButton {
        let b = UIButton(configuration: .plain())
        b.setScaboIcon(symbol, look: look, margin: 0)
        b.accessibilityLabel = label
        b.accessibilityHint = hint
        b.offerLargeContent(title: label, image: UIImage(systemName: symbol))
        return b
    }

    /// Il filo fra la barra e il testo, nei toni dell'atmosfera: fermo, e fuori dal contenitore del testo.
    private let edge = BarEdgeView()

    /// Tasto "Indietro": torna alla Home nuda (azione impostata dal controller).
    let backButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.title = "Indietro"
        config.titleLineBreakMode = .byTruncatingTail
        config.contentInsets = .zero   // la forma prende il margine della barra e lo spazio prima del selettore
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var a = incoming
            a.font = UIFont.preferredFont(forTextStyle: .body)
            return a
        }
        let button = UIButton(configuration: config)
        button.applyScaboLook(ScaboButtonLook(radius: 10, backgroundInsets: barInsets, outset: (leading: 6, trailing: 5)))
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.translatesAutoresizingMaskIntoConstraints = false
        button.accessibilityLabel = "Indietro"
        button.accessibilityHint = "Chiude il documento e torna alla schermata iniziale"
        return button
    }()

    /// Selettore di Layout (§ 3.4) al centro della barra: mostra il layout corrente e, al doppio
    /// tap, apre il menù delle scelte (Lettura Continua / Dottrina Inline). Sostituisce il vecchio
    /// titolo statico (mostrava già il nome del layout). Vive in QUESTO container d'interfaccia,
    /// mai raggiungibile dallo swipe del testo (§ 2.2). È un `UIButton` con `UIMenu`: VoiceOver lo
    /// annuncia come pulsante a comparsa, ne legge il valore corrente, e la scelta è navigabile.
    ///
    /// Configurazione moderna (giro del 2026-10-16): il titolo VA A CAPO invece di troncarsi in «L…» e il pulsante cresce
    /// in altezza con il testo grande (la barra passa a due righe quando non ci sta, `layoutSubviews`).
    let layoutSelectorButton: UIButton = {
        var config = UIButton.Configuration.plain()
        config.titleLineBreakMode = .byWordWrapping
        config.titleAlignment = .center
        config.contentInsets = NSDirectionalEdgeInsets(top: 6, leading: 8, bottom: 6, trailing: 8)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { incoming in
            var a = incoming
            a.font = UIFont.preferredFont(forTextStyle: .headline)
            return a
        }
        let button = UIButton(configuration: config)
        button.applyScaboLook(ScaboButtonLook(radius: 10, backgroundInsets: barInsets))
        button.titleLabel?.adjustsFontForContentSizeCategory = true
        button.translatesAutoresizingMaskIntoConstraints = false
        button.showsMenuAsPrimaryAction = true   // il doppio tap apre il menù, non un'azione separata
        return button
    }()

    /// Il titolo visibile del selettore (il layout attivo).
    var layoutSelectorTitle: String? { layoutSelectorButton.configuration?.title }

    /// Pulsante Segnalibri (§ 5.4): apre la finestra dei segnalibri del documento corrente. Vive in
    /// QUESTO container d'interfaccia (chiuso): mai raggiungibile dallo swipe di lettura (§ 2.2).
    let bookmarksButton: UIButton = {
        let b = iconButton("bookmark", label: "Segnalibri", hint: "Apre i segnalibri del documento e il filtro per tag")
        b.isHidden = true   // visibile solo quando il documento è reale (lo abilita il controller)
        return b
    }()

    /// Azione del pulsante Segnalibri (impostata dal controller).
    var onBookmarks: (() -> Void)?

    /// Ricerca nel libro (§ 13.3): apre la finestra «Cerca nel libro», da ogni Layout. Con una ricerca attiva il valore
    /// dice quanti risultati e per che cosa (il nome resta lo stesso).
    let searchButton: UIButton = {
        let b = iconButton("magnifyingglass", label: "Cerca nel libro",
                           hint: "Cerca una parola o una frase nel testo del libro, note comprese")
        b.isHidden = true   // visibile solo con un documento reale (lo abilita il controller)
        return b
    }()

    /// Con una ricerca attiva: il risultato precedente e il successivo nella lettura (per chi guarda o usa i comandi a
    /// sfioramento; con VoiceOver ci sono anche il rotore «Risultati della ricerca» e, da tastiera, ⌘G e Maiuscole ⌘G).
    let prevResultButton: UIButton = {
        let b = iconButton("chevron.up", label: "Risultato precedente")
        b.isHidden = true
        return b
    }()
    let nextResultButton: UIButton = {
        let b = iconButton("chevron.down", label: "Risultato successivo")
        b.isHidden = true
        return b
    }()

    /// Azioni della ricerca (impostate dal controller).
    var onSearch: (() -> Void)?
    var onPrevResult: (() -> Void)?
    var onNextResult: (() -> Void)?

    /// Mostra il pulsante della ricerca (`available`) e, con una ricerca attiva (`activeSummary` non `nil`), le frecce dei
    /// risultati; il riassunto («12 risultati per «x»») diventa il valore del pulsante.
    func setSearchControls(available: Bool, activeSummary: String?) {
        searchButton.isHidden = !available
        let active = available && activeSummary != nil
        searchButton.accessibilityValue = active ? activeSummary : nil
        prevResultButton.isHidden = !active
        nextResultButton.isHidden = !active
        setNeedsLayout()
        refreshAccessibilityElements()
    }

    /// Pulsante Split screen (§ 11.1, attivazione da dentro un file): apre lo split con questo
    /// documento in una metà. Solo iPad, solo full-screen (mai in una metà già embedded).
    let splitButton: UIButton = {
        let b = iconButton("rectangle.split.2x1", label: "Affianca", hint: "Apre questo documento in split screen accanto a un altro")
        b.isHidden = true
        return b
    }()

    /// Azione del pulsante Split (impostata dal controller).
    var onSplit: (() -> Void)?

    // ── Dimensione del testo (Fase 0 accessibilità visiva) ────────────────────────────────────
    // Due pulsanti — rimpicciolisci / ingrandisci — che cambiano la dimensione del testo del
    // documento DAL VIVO. Vivono in QUESTO container d'interfaccia (chiuso): raggiungibili solo
    // scrubando alla barra, mai dallo swipe di lettura (§ 2.2).

    let decreaseTextSizeButton: UIButton = {
        let b = iconButton("textformat.size.smaller", label: "Testo più piccolo", hint: "Riduce la dimensione del testo del documento")
        b.isHidden = true
        return b
    }()
    let increaseTextSizeButton: UIButton = {
        let b = iconButton("textformat.size.larger", label: "Testo più grande", hint: "Aumenta la dimensione del testo del documento")
        b.isHidden = true
        return b
    }()

    /// Azioni dei pulsanti dimensione (impostate dal controller).
    var onDecreaseTextSize: (() -> Void)?
    var onIncreaseTextSize: (() -> Void)?

    private lazy var textSizeStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [decreaseTextSizeButton, increaseTextSizeButton])
        stack.axis = .horizontal
        stack.spacing = 12
        stack.alignment = .center
        stack.isHidden = true
        return stack
    }()

    /// Mostra/nasconde i pulsanti dimensione del testo e ne imposta lo stato abilitato ai limiti.
    func setTextSizeControls(available: Bool, canDecrease: Bool = true, canIncrease: Bool = true) {
        textSizeStack.isHidden = !available
        decreaseTextSizeButton.isHidden = !available
        increaseTextSizeButton.isHidden = !available
        if available { setTextSizeButtonsEnabled(canDecrease: canDecrease, canIncrease: canIncrease) }
        refreshAccessibilityElements()
    }

    /// Aggiorna il solo stato abilitato dei pulsanti dimensione (ai limiti della scala).
    func setTextSizeButtonsEnabled(canDecrease: Bool, canIncrease: Bool) {
        decreaseTextSizeButton.isEnabled = canDecrease
        increaseTextSizeButton.isEnabled = canIncrease
        decreaseTextSizeButton.accessibilityTraits = canDecrease ? .button : [.button, .notEnabled]
        increaseTextSizeButton.accessibilityTraits = canIncrease ? .button : [.button, .notEnabled]
    }

    /// Mostra/nasconde il pulsante Segnalibri (§ 5.4). Il controller lo abilita solo per un
    /// documento reale (id non vuoto); nei test senza libreria resta nascosto e l'interfaccia è
    /// identica a prima.
    func setBookmarksAvailable(_ available: Bool) {
        bookmarksButton.isHidden = !available
        refreshAccessibilityElements()
    }

    /// Mostra/nasconde il pulsante Split (§ 11.1). Il controller lo abilita solo full-screen su iPad.
    func setSplitAvailable(_ available: Bool) {
        splitButton.isHidden = !available
        refreshAccessibilityElements()
    }

    /// Layout-id usato come fallback quando il selettore non è ancora configurato.
    private var currentLayout: LayoutId = .continuous
    /// Inoltrata dal controller: l'utente ha scelto un layout dal menù.
    private var onLayoutSelected: ((LayoutId) -> Void)?

    /// Indicatore di pagina (§ 4.3) come DUE BOX DISTINTI e separati. Quando ci sono entrambe le
    /// numerazioni (toggle pagine originali attivo) si mostrano due elementi accessibili a sé —
    /// `originalPageLabel` e `visualizationPageLabel` — letti SEPARATAMENTE da VoiceOver, ciascuno
    /// con la propria etichetta che chiarisce quale numerazione è (così con lo scrub l'utente
    /// distingue quale numero sta sentendo). In modalità singola resta il solo box della
    /// numerazione continua (di visualizzazione). Vivono in QUESTO container d'interfaccia (chiuso):
    /// mai raggiungibili dallo swipe orizzontale di lettura → nessuna interferenza col vincolo
    /// costitutivo (§ 2.2). L'utente li consulta scrubando alla barra.

    /// Box della pagina del FILE ORIGINALE (mostrato solo in modalità doppia).
    let originalPageLabel = ReadingInterfaceBar.makePageBox()

    /// Box della pagina di VISUALIZZAZIONE (numerazione continua, sempre presente con impaginazione).
    let visualizationPageLabel = ReadingInterfaceBar.makePageBox()

    /// Contenitore visivo dei due box, allineato a destra. La gestione della visibilità del singolo
    /// box passa per `isHidden` sui box (uno stack li impacchetta automaticamente).
    private lazy var pageIndicatorStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [originalPageLabel, visualizationPageLabel])
        stack.axis = .horizontal
        stack.spacing = 8
        stack.alignment = .center
        return stack
    }()

    // ── Controlli specifici della Consultazione Rapida (§ 8.5): Reset struttura + frecce ──────
    // Compaiono SOLO quando il Layout attivo è Consultazione Rapida; in quel Layout l'indicatore
    // di pagina del bar è nascosto (la pagina sta nelle etichette dell'albero, § 8.4).

    /// "Reset struttura" (§ 8.5): comprime tutto l'albero, previo pop-up di conferma.
    let resetStructureButton: UIButton = {
        iconButton("arrow.up.left.and.arrow.down.right.circle", label: "Reset struttura",
                   hint: "Comprime tutte le tendine dell'albero. Chiede conferma.")
    }()
    /// Freccia "precedente" (§ 8.5): va alla foglia espansa precedente.
    let prevExpandedButton: UIButton = {
        iconButton("chevron.left", label: "Elemento espanso precedente")
    }()
    /// Freccia "successivo" (§ 8.5): va alla foglia espansa successiva.
    let nextExpandedButton: UIButton = {
        iconButton("chevron.right", label: "Elemento espanso successivo")
    }()

    private lazy var quickControlsStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [resetStructureButton, prevExpandedButton, nextExpandedButton])
        stack.axis = .horizontal
        stack.spacing = 12
        stack.alignment = .center
        stack.isHidden = true   // visibile solo in Consultazione Rapida
        return stack
    }()

    /// Lo stack di destra impacchetta indicatore-pagina e controlli-quick: si mostra l'uno o gli
    /// altri secondo il Layout attivo (uno stack collassa gli arranged hidden).
    private lazy var rightStack: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [searchButton, prevResultButton, nextResultButton, splitButton, bookmarksButton,
                                                   textSizeStack, quickControlsStack, pageIndicatorStack])
        stack.axis = .horizontal
        stack.spacing = 12
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    /// Azioni dei controlli quick (impostate dal controller).
    var onResetStructure: (() -> Void)?
    var onPrevExpanded: (() -> Void)?
    var onNextExpanded: (() -> Void)?

    /// Costruisce un box-etichetta per l'indicatore: padding, sfondo tenue e angoli, così i due box
    /// si distinguono visivamente (bi-modale, § 2.1). È un elemento accessibile a sé.
    private static func makePageBox() -> InsetLabel {
        let label = InsetLabel()
        label.font = UIFont.preferredFont(forTextStyle: .footnote)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = .scaboText
        label.textAlignment = .center
        label.numberOfLines = 1
        // Un fondo tenue, senza bordo: è un'informazione, non un tasto.
        label.backgroundColor = .scaboRaised
        label.layer.cornerRadius = 6
        label.layer.masksToBounds = true
        label.setContentHuggingPriority(.required, for: .horizontal)
        label.setContentCompressionResistancePriority(.required, for: .horizontal)
        label.isAccessibilityElement = true
        label.isHidden = true
        return label
    }

    /// Azione del tasto Indietro (impostata dal controller).
    var onBack: (() -> Void)?

    /// Azione di escape (scrub a due dita): passa al container del testo.
    var onEscape: (() -> Void)?

    override init(frame: CGRect) {
        super.init(frame: frame)
        setUp()
        // Al posto di `traitCollectionDidChange`, superato in iOS 17 (giro «manutenzione», 12 dicembre 2026): stesso tratto
        // osservato, stessa reazione. Il testo più grande può non starci più in una riga (o starci di nuovo).
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (bar: ReadingInterfaceBar, _: UITraitCollection) in
            bar.setNeedsLayout()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato: ReadingInterfaceBar è costruita in codice.")
    }

    private func setUp() {
        backgroundColor = .scaboPage
        addSubview(edge)
        addSubview(backButton)
        addSubview(layoutSelectorButton)
        addSubview(rightStack)

        rightStack.setContentHuggingPriority(.required, for: .horizontal)
        rightStack.setContentCompressionResistancePriority(.required, for: .horizontal)

        // Tre disposizioni (giro del 2026-10-16: sull'iPhone al selettore restavano 0 punti e si leggeva «L…»; sull'iPad lo
        // stesso con il testo più grande). UNA RIGA quando tutto ci sta: Indietro a sinistra, selettore al centro, tasti e
        // pagina a destra. DUE RIGHE quando non ci sta: sopra Indietro e accanto il selettore, sotto tasti e pagina. TRE RIGHE
        // quando nemmeno Indietro e il selettore stanno affiancati (testo per l'accessibilità): Indietro, il selettore su una
        // riga sua (va a capo fra le parole se serve), tasti e pagina. Indietro non si comprime mai; la barra cresce in
        // altezza (il controller la vincola a un minimo, non a un'altezza fissa); l'ordine di VoiceOver non cambia.
        backButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        backButton.setContentHuggingPriority(.required, for: .vertical)
        layoutSelectorButton.setContentCompressionResistancePriority(UILayoutPriority(999), for: .horizontal)
        layoutSelectorButton.setContentHuggingPriority(UILayoutPriority(999), for: .vertical)
        let compact = heightAnchor.constraint(equalToConstant: 44)
        compact.priority = .defaultLow     // la barra resta bassa quando il contenuto lo permette
        // Un pulsante che può andare a capo dichiara come larghezza naturale quella della parola più corta: senza questo
        // vincolo il sistema lo stringerebbe a poche decine di punti. Larghezza minima = il titolo su una riga (aggiornata
        // in `layoutSubviews`), appena sotto l'obbligo: scende solo quando la riga è davvero più stretta.
        selectorMinWidth.priority = UILayoutPriority(999)
        selectorMinWidth.isActive = true
        NSLayoutConstraint.activate([
            backButton.leadingAnchor.constraint(equalTo: layoutMarginsGuide.leadingAnchor),
            rightStack.trailingAnchor.constraint(equalTo: layoutMarginsGuide.trailingAnchor),
            compact,
            backButton.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            layoutSelectorButton.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            rightStack.topAnchor.constraint(greaterThanOrEqualTo: topAnchor),
            backButton.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor),
            layoutSelectorButton.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor),
            rightStack.bottomAnchor.constraint(lessThanOrEqualTo: bottomAnchor),
            layoutSelectorButton.leadingAnchor.constraint(greaterThanOrEqualTo: layoutMarginsGuide.leadingAnchor),
            layoutSelectorButton.trailingAnchor.constraint(lessThanOrEqualTo: layoutMarginsGuide.trailingAnchor),
            rightStack.leadingAnchor.constraint(greaterThanOrEqualTo: layoutMarginsGuide.leadingAnchor),
        ])
        let centeredOne = layoutSelectorButton.centerXAnchor.constraint(equalTo: centerXAnchor)
        centeredOne.priority = .defaultHigh   // al centro quando può, mai a costo di sovrapporsi
        oneRowConstraints = [
            backButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            rightStack.centerYAnchor.constraint(equalTo: centerYAnchor),
            layoutSelectorButton.centerYAnchor.constraint(equalTo: centerYAnchor),
            layoutSelectorButton.leadingAnchor.constraint(greaterThanOrEqualTo: backButton.trailingAnchor, constant: 8),
            layoutSelectorButton.trailingAnchor.constraint(lessThanOrEqualTo: rightStack.leadingAnchor, constant: -8),
            centeredOne,
        ]
        let alignedWithBack = layoutSelectorButton.centerYAnchor.constraint(equalTo: backButton.centerYAnchor)
        alignedWithBack.priority = .defaultHigh
        twoRowConstraints = [
            backButton.topAnchor.constraint(equalTo: topAnchor),
            layoutSelectorButton.topAnchor.constraint(equalTo: topAnchor),
            alignedWithBack,
            layoutSelectorButton.leadingAnchor.constraint(equalTo: backButton.trailingAnchor, constant: 8),
            rightStack.topAnchor.constraint(greaterThanOrEqualTo: backButton.bottomAnchor),
            rightStack.topAnchor.constraint(greaterThanOrEqualTo: layoutSelectorButton.bottomAnchor),
            rightStack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ]
        let centeredThree = layoutSelectorButton.centerXAnchor.constraint(equalTo: centerXAnchor)
        centeredThree.priority = .defaultHigh
        threeRowConstraints = [
            backButton.topAnchor.constraint(equalTo: topAnchor),
            layoutSelectorButton.topAnchor.constraint(equalTo: backButton.bottomAnchor),
            centeredThree,
            rightStack.topAnchor.constraint(equalTo: layoutSelectorButton.bottomAnchor),
            rightStack.bottomAnchor.constraint(equalTo: bottomAnchor),
        ]
        NSLayoutConstraint.activate(oneRowConstraints)

        backButton.addTarget(self, action: #selector(backTapped), for: .touchUpInside)
        searchButton.addTarget(self, action: #selector(searchTapped), for: .touchUpInside)
        prevResultButton.addTarget(self, action: #selector(prevResultTapped), for: .touchUpInside)
        nextResultButton.addTarget(self, action: #selector(nextResultTapped), for: .touchUpInside)
        bookmarksButton.addTarget(self, action: #selector(bookmarksTapped), for: .touchUpInside)
        splitButton.addTarget(self, action: #selector(splitTapped), for: .touchUpInside)
        decreaseTextSizeButton.addTarget(self, action: #selector(decreaseTextSizeTapped), for: .touchUpInside)
        increaseTextSizeButton.addTarget(self, action: #selector(increaseTextSizeTapped), for: .touchUpInside)
        resetStructureButton.addTarget(self, action: #selector(resetTapped), for: .touchUpInside)
        prevExpandedButton.addTarget(self, action: #selector(prevTapped), for: .touchUpInside)
        nextExpandedButton.addTarget(self, action: #selector(nextTapped), for: .touchUpInside)

        // Bersagli di tocco ≥ 44×44 pt (HIG Apple; WCAG 2.5.8 [2.2] chiede ≥ 24pt): i pulsanti a icona
        // erano altrimenti sotto misura. L'altezza riempie la barra (44pt); la larghezza minima 44 è sui
        // pulsanti a icona (quelli testuali sono già larghi). Verificato da unit test sui frame resi.
        let iconButtons = [searchButton, prevResultButton, nextResultButton, bookmarksButton, splitButton,
                           decreaseTextSizeButton, increaseTextSizeButton,
                           resetStructureButton, prevExpandedButton, nextExpandedButton]
        for b in iconButtons {
            b.widthAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        }
        for b in [backButton, layoutSelectorButton] + iconButtons {
            b.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        }
        // Menù iniziale (solo Lettura Continua finché il controller non lo configura).
        configureLayoutSelector(current: .continuous, doctrineAvailable: false,
                                quickAvailable: false, onSelect: { _ in })

        // ── Container chiuso: elenco esplicito e ordinato dei soli elementi d'interfaccia ──────
        isAccessibilityElement = false
        accessibilityContainerType = .semanticGroup
        refreshAccessibilityElements()
    }

    // MARK: - Una, due o tre righe

    enum Rows: Equatable { case one, two, three }
    private lazy var selectorMinWidth = layoutSelectorButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 0)
    private var oneRowConstraints: [NSLayoutConstraint] = []
    private var twoRowConstraints: [NSLayoutConstraint] = []
    private var threeRowConstraints: [NSLayoutConstraint] = []
    /// Su quante righe è disposta la barra.
    private(set) var rows: Rows = .one
    /// Vero se la barra è su più righe (non ci stava in una).
    var isTwoRows: Bool { rows != .one }

    private func constraints(_ r: Rows) -> [NSLayoutConstraint] {
        switch r {
        case .one: return oneRowConstraints
        case .two: return twoRowConstraints
        case .three: return threeRowConstraints
        }
    }

    private func use(_ r: Rows) {
        guard r != rows else { return }
        NSLayoutConstraint.deactivate(constraints(rows))
        NSLayoutConstraint.activate(constraints(r))
        rows = r
        superview?.setNeedsLayout()   // l'altezza della barra cambia: la vista che la contiene si ridispone
    }

    /// La larghezza che un pulsante vuole su una riga sola.
    private func singleLineWidth(_ b: UIButton) -> CGFloat {
        b.sizeThatFits(CGSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)).width
    }

    /// Verifica SULLA DISPOSIZIONE REALE (le stime a priori sottovalutano i tasti di destra). In una riga: se il selettore
    /// è schiacciato sotto la larghezza del suo titolo o tocca Indietro o i tasti, si passa a più righe. Su più righe: due
    /// se Indietro e il selettore stanno affiancati, altrimenti tre; si torna a una quando tutto ci starebbe con un margine
    /// (niente andirivieni).
    override func layoutSubviews() {
        super.layoutSubviews()
        edge.frame = CGRect(x: 0, y: bounds.height - BarEdgeView.thickness, width: bounds.width, height: BarEdgeView.thickness)
        guard bounds.width > 0 else { return }
        let row = bounds.width - layoutMargins.left - layoutMargins.right
        let back = singleLineWidth(backButton), selector = singleLineWidth(layoutSelectorButton)
        if abs(selectorMinWidth.constant - selector) > 0.5 {
            selectorMinWidth.constant = selector
            super.layoutSubviews()
        }
        let multi: Rows = back + 8 + selector <= row ? .two : .three
        switch rows {
        case .one:
            let squeezed = layoutSelectorButton.frame.width + 0.5 < selector
            let touches = layoutSelectorButton.frame.intersects(backButton.frame)
                || layoutSelectorButton.frame.intersects(rightStack.frame)
            if squeezed || touches { use(multi); super.layoutSubviews() }
        case .two, .three:
            if back + 8 + selector + 8 + rightStack.frame.width + 16 <= row {
                use(.one)
            } else {
                use(multi)
            }
            super.layoutSubviews()
        }
    }

    /// Aggiorna l'ordine di lettura del container: [Indietro, selettore Layout], poi — quando
    /// presenti — il box pagina ORIGINALE e infine quello di VISUALIZZAZIONE (§ 4.3).
    private func refreshAccessibilityElements() {
        var elements: [NSObject] = [backButton, layoutSelectorButton]
        if !searchButton.isHidden { elements.append(searchButton) }
        if !prevResultButton.isHidden { elements.append(prevResultButton) }
        if !nextResultButton.isHidden { elements.append(nextResultButton) }
        if !splitButton.isHidden { elements.append(splitButton) }
        if !bookmarksButton.isHidden { elements.append(bookmarksButton) }
        if !decreaseTextSizeButton.isHidden { elements.append(decreaseTextSizeButton) }
        if !increaseTextSizeButton.isHidden { elements.append(increaseTextSizeButton) }
        if !quickControlsStack.isHidden {
            elements.append(resetStructureButton)
            elements.append(prevExpandedButton)
            elements.append(nextExpandedButton)
        }
        if !originalPageLabel.isHidden { elements.append(originalPageLabel) }
        if !visualizationPageLabel.isHidden { elements.append(visualizationPageLabel) }
        // In fondo, solo a guida in corso, i tre elementi della guida (decisione 47): restano nel contenitore dei comandi.
        elements.append(contentsOf: guideAccessoryElements)
        accessibilityElements = elements
    }

    /// Gli elementi della guida in fondo al contenitore (vuoto quando la guida non è in corso: la barra è quella di sempre).
    var guideAccessoryElements: [UIAccessibilityElement] = [] {
        didSet { refreshAccessibilityElements() }
    }

    /// Mostra/nasconde i controlli specifici della Consultazione Rapida (§ 8.5). In quel Layout
    /// l'indicatore di pagina del bar è nascosto (la pagina sta nelle etichette dell'albero, § 8.4).
    /// `canNavigate` abilita le frecce solo con ≥ 2 foglie espanse (altrimenti oscurate).
    func setQuickControls(visible: Bool, canNavigate: Bool) {
        quickControlsStack.isHidden = !visible
        pageIndicatorStack.isHidden = visible || (originalPageLabel.isHidden && visualizationPageLabel.isHidden)
        prevExpandedButton.isEnabled = canNavigate
        nextExpandedButton.isEnabled = canNavigate
        prevExpandedButton.accessibilityTraits = canNavigate ? .button : [.button, .notEnabled]
        nextExpandedButton.accessibilityTraits = canNavigate ? .button : [.button, .notEnabled]
        refreshAccessibilityElements()
    }

    @objc private func resetTapped() { onResetStructure?() }
    @objc private func prevTapped() { onPrevExpanded?() }
    @objc private func nextTapped() { onNextExpanded?() }
    @objc private func decreaseTextSizeTapped() { onDecreaseTextSize?() }
    @objc private func increaseTextSizeTapped() { onIncreaseTextSize?() }

    // MARK: - Selettore di Layout (§ 3.4)

    /// Configura il selettore: `current` è il layout attivo, `doctrineAvailable` decide se la voce
    /// Dottrina Inline è scegliibile (§ 10.3: disabilitata, con motivo esplicito, se il documento
    /// non ha note). `onSelect` è invocato quando l'utente sceglie un layout dal menù.
    func configureLayoutSelector(
        current: LayoutId, doctrineAvailable: Bool, quickAvailable: Bool,
        onSelect: @escaping (LayoutId) -> Void
    ) {
        currentLayout = current
        onLayoutSelected = onSelect

        let continuousAction = UIAction(
            title: LAYOUT_DISPLAY_NAMES[.continuous] ?? "Lettura Continua",
            state: current == .continuous ? .on : .off
        ) { [weak self] _ in self?.onLayoutSelected?(.continuous) }

        // Consultazione Rapida (§ 8): disponibile solo se il documento ha una gerarchia
        // consultabile (§ 8.8); altrimenti disabilitata con motivo esplicito (come Dottrina Inline).
        let quickTitle = quickAvailable
            ? (LAYOUT_DISPLAY_NAMES[.quick] ?? "Consultazione Rapida")
            : "Consultazione Rapida — non disponibile (nessuna gerarchia)"
        let quickAction = UIAction(
            title: quickTitle,
            attributes: quickAvailable ? [] : [.disabled],
            state: current == .quick ? .on : .off
        ) { [weak self] _ in self?.onLayoutSelected?(.quick) }

        let doctrineTitle = doctrineAvailable
            ? (LAYOUT_DISPLAY_NAMES[.doctrine] ?? "Dottrina Inline")
            : "Dottrina Inline — non disponibile (nessuna nota)"
        let doctrineAction = UIAction(
            title: doctrineTitle,
            attributes: doctrineAvailable ? [] : [.disabled],
            state: current == .doctrine ? .on : .off
        ) { [weak self] _ in self?.onLayoutSelected?(.doctrine) }

        layoutSelectorButton.menu = UIMenu(
            title: "Layout di lettura", children: [continuousAction, quickAction, doctrineAction])
        let name = LAYOUT_DISPLAY_NAMES[current] ?? "Lettura Continua"
        var config = layoutSelectorButton.configuration ?? .plain()
        config.title = name
        layoutSelectorButton.configuration = config
        setNeedsLayout()
        layoutSelectorButton.accessibilityLabel = "Layout di lettura, \(name)"
        layoutSelectorButton.accessibilityHint = "Doppio tap per scegliere il layout di lettura"
    }

    /// Imposta l'indicatore di pagina (§ 4.3): due box indipendenti, ciascuno elemento accessibile a
    /// sé con la propria etichetta qualificata (bi-modale, § 2.1). Quello della pagina di
    /// visualizzazione si nasconde con `visualizationTotal == 0`: il lettore passa sempre 0, perché
    /// il flusso verticale non ha pagine di impaginazione. Quello della pagina del file originale si
    /// mostra con `showOriginal` vero e dato disponibile: oggi è l'unico che si vede.
    func setPageIndicator(
        visualizationCurrent: Int,
        visualizationTotal: Int,
        originalCurrent: Int?,
        originalTotal: Int,
        showOriginal: Bool
    ) {
        // Box di visualizzazione e box del file originale sono INDIPENDENTI (Opzione A verticale: la
        // pagina di visualizzazione sintetica cade — `visualizationTotal == 0` la nasconde — mentre la
        // pagina del file originale resta l'unico indicatore, § 4).
        if visualizationTotal > 0 {
            visualizationPageLabel.text = "\(visualizationCurrent) di \(visualizationTotal)"
            visualizationPageLabel.accessibilityLabel =
                "pagina \(visualizationCurrent) di \(visualizationTotal) di visualizzazione"
            visualizationPageLabel.isHidden = false
        } else {
            visualizationPageLabel.isHidden = true
        }

        // Box del file originale: se richiesto e con dato disponibile.
        if showOriginal, let original = originalCurrent, originalTotal > 0 {
            originalPageLabel.text = "\(original) di \(originalTotal)"
            originalPageLabel.accessibilityLabel =
                "pagina \(original) di \(originalTotal) del file originale"
            originalPageLabel.isHidden = false
        } else {
            originalPageLabel.isHidden = true
        }
        refreshAccessibilityElements()
    }

    @objc private func backTapped() {
        onBack?()
    }

    @objc private func bookmarksTapped() {
        onBookmarks?()
    }

    @objc private func searchTapped() { onSearch?() }
    @objc private func prevResultTapped() { onPrevResult?() }
    @objc private func nextResultTapped() { onNextResult?() }

    @objc private func splitTapped() {
        onSplit?()
    }

    override func accessibilityPerformEscape() -> Bool {
        guard let onEscape else { return false }
        onEscape()
        return true
    }
}

/// Il filo in fondo alla barra del lettore: una lama sottile nei toni dell'atmosfera, oppure, senza decorazioni, una riga piana. Sta
/// nella barra, non nel testo; non si muove mai; per VoiceOver non esiste.
final class BarEdgeView: UIView {
    static let thickness: CGFloat = 2

    override static var layerClass: AnyClass { CAGradientLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (view: BarEdgeView, _: UITraitCollection) in view.paint() }
        paint()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        paint()
    }

    private func paint() {
        guard let gradient = layer as? CAGradientLayer else { return }
        let a = traitCollection.scaboAppearance
        let line = UIColor.fromHex(a.palette.separator)
        let thread = a.palette.thread.map { UIColor.fromHex($0) }
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
        switch a.decorations {
        case .full:
            gradient.colors = [line, thread[0], thread[1], thread[2], thread[1], thread[0], line].map(\.cgColor)
            gradient.locations = [0, 0.2, 0.42, 0.5, 0.58, 0.8, 1]
        case .discrete:
            gradient.colors = [line, thread[0], line].map(\.cgColor)
            gradient.locations = [0, 0.5, 1]
        case .none:
            gradient.colors = [line, line].map(\.cgColor)
            gradient.locations = [0, 1]
        }
    }
}

/// `UILabel` con padding interno, per rendere i box dell'indicatore di pagina come riquadri
/// distinti (sfondo + angoli + spazio attorno al testo).
final class InsetLabel: UILabel {
    var insets = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right,
                      height: size.height + insets.top + insets.bottom)
    }
}
