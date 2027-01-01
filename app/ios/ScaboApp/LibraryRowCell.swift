//
//  LibraryRowCell.swift
//  ScaboApp
//
//  La riga riusabile delle liste della libreria (Home, contenitori, Ricerca). Realizza la
//  convenzione di accessibilità del § 12.4: ogni elemento gestibile espone DUE elementi accessibili
//  consecutivi — prima il riquadro dell'elemento (nome + sommario, doppio tap = apri/entra), poi il
//  suo tasto "Opzioni" (i tre puntini), raggiunto dallo swipe immediatamente successivo. Niente
//  gesti nascosti (triplo tap, tap prolungato): ogni funzione è un elemento esplicito (§ 12.4).
//
//  Bi-modale (§ 2.1): resa VISIVA con icona di tipo + titolo + sommario, e resa ACCESSIBILE con
//  etichetta esplicita e hint. Entrambi gli elementi sono UIButton: VoiceOver li annuncia come
//  pulsanti, il doppio tap attiva l'azione, in ordine logico [apri, opzioni].
//

import ScaboChain
import ScaboCore
import UIKit

final class LibraryRowCell: ScaboCell {

    static let reuseId = "LibraryRowCell"

    /// Pulsante principale che occupa la riga: apre il documento o entra nel contenitore.
    private let openButton = UIButton(type: .system)
    /// Pulsante "Opzioni" (tre puntini), raggiunto dallo swipe dopo il riquadro principale.
    private let optionsButton = UIButton(type: .system)

    /// Azione di apertura/ingresso (doppio tap sul riquadro principale).
    var onOpen: (() -> Void)?
    /// Azione del menù Opzioni (doppio tap sui tre puntini).
    var onOptions: (() -> Void)?
    /// Solo per i file: la nota personale, tenendo premuto sul riquadro (decisione 61). È la scorciatoia di chi vede: le stesse cose si fanno dai tre puntini.
    var onNote: (() -> Void)? { didSet { longPress.isEnabled = onNote != nil } }

    /// Il file della riga; `nil` per un contenitore.
    private(set) var documentId: String?
    /// Il segno che il file ha una nota personale, a destra nel riquadro. VoiceOver la nota la dice, e il segno non lo vede.
    private let noteMark = UIImageView()
    private lazy var longPress = UILongPressGestureRecognizer(target: self, action: #selector(longPressed))

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato: LibraryRowCell è costruita in codice.")
    }

    private func setUp() {
        // Il riquadro opaco della riga lo dà `ScaboCell`: le scritte hanno sempre il loro fondo, anche sopra le decorazioni.
        selectionStyle = .none

        var openConfig = UIButton.Configuration.plain()
        openConfig.titleLineBreakMode = .byWordWrapping   // va a capo: mai testo tagliato (audit WCAG, testo grande)
        openConfig.titleAlignment = .leading
        openConfig.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 8)
        openConfig.imagePadding = 12
        openConfig.baseForegroundColor = .scaboAccent   // il simbolo; titolo e sommario hanno il loro colore in `configure`
        openButton.configuration = openConfig
        // Mentre si preme cambia il fondo di tutta la riga (`updateConfiguration`): il pulsante da solo non mostrerebbe niente.
        openButton.configurationUpdateHandler = { [weak self] _ in self?.setNeedsUpdateConfiguration() }
        openButton.contentHorizontalAlignment = .leading
        openButton.titleLabel?.adjustsFontForContentSizeCategory = true
        openButton.translatesAutoresizingMaskIntoConstraints = false
        openButton.addTarget(self, action: #selector(openTapped), for: .touchUpInside)

        var optionsConfig = UIButton.Configuration.plain()
        optionsConfig.image = UIImage(systemName: "ellipsis")
        optionsConfig.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 13, bottom: 12, trailing: 21)
        optionsButton.configuration = optionsConfig
        // La forma sta dentro l'area che si tocca, che resta di almeno 44 punti.
        optionsButton.applyScaboLook(ScaboButtonLook(
            radius: 10, backgroundInsets: NSDirectionalEdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 12)))
        optionsButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
        optionsButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44).isActive = true
        optionsButton.translatesAutoresizingMaskIntoConstraints = false
        optionsButton.setContentHuggingPriority(.required, for: .horizontal)
        optionsButton.setContentCompressionResistancePriority(.required, for: .horizontal)
        optionsButton.accessibilityLabel = "Opzioni"
        optionsButton.addTarget(self, action: #selector(optionsTapped), for: .touchUpInside)

        noteMark.image = UIImage(systemName: "note.text")
        noteMark.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .headline)
        noteMark.adjustsImageSizeForAccessibilityContentSizeCategory = true
        noteMark.maximumContentSizeCategory = .accessibilityMedium   // oltre, su un iPhone stretto, toglierebbe la riga al titolo
        noteMark.tintColor = .scaboAccent
        noteMark.isHidden = true
        noteMark.isAccessibilityElement = false
        noteMark.accessibilityIdentifier = "row.noteMark"
        noteMark.translatesAutoresizingMaskIntoConstraints = false
        longPress.isEnabled = false
        openButton.addGestureRecognizer(longPress)

        contentView.addSubview(openButton)
        contentView.addSubview(optionsButton)
        contentView.addSubview(noteMark)   // sopra il riquadro, ma il tocco passa al riquadro: le immagini non lo prendono
        NSLayoutConstraint.activate([
            noteMark.trailingAnchor.constraint(equalTo: openButton.trailingAnchor, constant: -6),
            noteMark.centerYAnchor.constraint(equalTo: openButton.centerYAnchor),
            openButton.leadingAnchor.constraint(equalTo: contentView.leadingAnchor),
            openButton.topAnchor.constraint(equalTo: contentView.topAnchor),
            openButton.bottomAnchor.constraint(equalTo: contentView.bottomAnchor),
            openButton.trailingAnchor.constraint(equalTo: optionsButton.leadingAnchor),
            optionsButton.trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            optionsButton.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
        ])

        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (cell: LibraryRowCell, _: UITraitCollection) in cell.keepTitleClearOfTheMark() }

        // Ordine di lettura esplicito: prima il riquadro, poi le Opzioni (§ 12.4).
        isAccessibilityElement = false
        accessibilityElements = [openButton, optionsButton]
    }

    /// Configura la riga. `title` è il nome visualizzato; `detail` il sommario visivo (riga
    /// secondaria); `accessibilityText` ciò che VoiceOver legge sul riquadro principale (più
    /// ricco del solo titolo); `openHint` l'hint del doppio tap; `symbol` l'icona di tipo;
    /// `optionsHint` l'hint del tasto Opzioni.
    func configure(
        title: String,
        detail: String?,
        accessibilityText: String,
        openHint: String,
        symbolName: String,
        optionsHint: String
    ) {
        setNote(nil, of: nil)
        var config = openButton.configuration
        let titleFont = UIFont.preferredFont(forTextStyle: .headline)
        config?.attributedTitle = AttributedString(
            title, attributes: AttributeContainer([.font: titleFont, .foregroundColor: UIColor.scaboText]))
        if let detail, !detail.isEmpty {
            let detailFont = UIFont.preferredFont(forTextStyle: .footnote)
            config?.attributedSubtitle = AttributedString(
                detail, attributes: AttributeContainer([.font: detailFont, .foregroundColor: UIColor.scaboTextSecondary]))
        } else {
            config?.attributedSubtitle = nil
        }
        config?.image = UIImage(systemName: symbolName)
        openButton.configuration = config

        openButton.accessibilityLabel = accessibilityText
        openButton.accessibilityHint = openHint
        optionsButton.accessibilityHint = optionsHint
    }

    /// La riga di un file, uguale nella Home, nei contenitori e nella Ricerca: le parole, e la nota personale se c'è.
    func configure(file doc: ArchivedDocument, optionsHint: String = LibraryFormatting.fileOptionsHint) {
        configure(title: doc.title, detail: LibraryFormatting.fileDetail(doc), accessibilityText: LibraryFormatting.fileAccessibility(doc),
                  openHint: LibraryFormatting.fileOpenHint, symbolName: "doc.text", optionsHint: optionsHint)
        setNote(LibraryFormatting.filePersonalNote(doc), of: doc.id)
    }

    /// VoiceOver dice la nota come valore del riquadro: subito dopo l'etichetta, intera, anche coi suggerimenti spenti.
    private func setNote(_ note: (pieces: [SpokenPiece], language: String)?, of id: String?) {
        documentId = id
        if let note { SpokenLanguage.setValue(note.pieces, bookLanguage: note.language, on: openButton) } else { openButton.accessibilityValue = nil }
        noteMark.isHidden = note == nil
        keepTitleClearOfTheMark()
    }

    /// Il titolo non finisce sotto il segno, anche quando la dimensione del testo cambia con l'elenco aperto.
    private func keepTitleClearOfTheMark() {
        openButton.configuration?.contentInsets.trailing = noteMark.isHidden ? 8 : 8 + noteMark.intrinsicContentSize.width + 6
    }

    /// Il cursore di VoiceOver sul file `id` nell'elenco di `screen`, o sui suoi tre puntini. Niente, se la riga non è a vista.
    static func focusFile(_ id: String, in screen: UIViewController?, options: Bool = false) {
        func table(_ v: UIView) -> UITableView? { v as? UITableView ?? v.subviews.lazy.compactMap(table).first }
        guard let list = screen?.viewIfLoaded.flatMap(table) else { return }
        list.layoutIfNeeded()
        guard let cell = list.visibleCells.lazy.compactMap({ $0 as? LibraryRowCell }).first(where: { $0.documentId == id }) else { return }
        UIAccessibility.post(notification: .screenChanged, argument: options ? cell.optionsButton : cell.openButton)
    }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        if openButton.isHighlighted { backgroundConfiguration?.backgroundColor = .scaboRaised }
    }

    @objc private func openTapped() { onOpen?() }
    @objc private func optionsTapped() { onOptions?() }
    @objc private func longPressed(_ g: UILongPressGestureRecognizer) { if g.state == .began { onNote?() } }

    override func prepareForReuse() {
        super.prepareForReuse()
        onOpen = nil
        onOptions = nil
        onNote = nil
    }
}
