//
//  ScaboLists.swift
//  ScaboApp — gli elenchi dell'app nella tavolozza (decisione 48): la tabella, la riga, l'interruttore, la barra d'avanzamento.
//
//  Le schermate continuano a riempire le righe con le configurazioni di sistema; qui i colori di sistema (`.label`,
//  `.secondaryLabel`, `.link`) diventano quelli dell'app in un punto solo. Testi, etichette e tratti d'accessibilità non si toccano.
//

import ScaboCore
import UIKit

/// Una riga della lettura a tendine (Consultazione Rapida): il contenitore del testo non ha riquadri, resta il fondo della pagina.
final class ScaboReadingCell: ScaboCell {
    override var surface: UIColor { .scaboPage }
}

/// Una riga d'elenco: il riquadro opaco dell'atmosfera, così le scritte hanno sempre il loro fondo, anche sopra le decorazioni.
class ScaboCell: UITableViewCell {

    var surface: UIColor { .scaboCard }

    override func updateConfiguration(using state: UICellConfigurationState) {
        super.updateConfiguration(using: state)
        var background = defaultBackgroundConfiguration().updated(for: state)
        background.backgroundColor = state.isHighlighted || state.isSelected ? .scaboRaised : surface
        background.visualEffect = nil
        // Il fuoco della tastiera: un contorno pieno e spesso, non un'ombra di colore.
        background.strokeColor = state.isFocused ? .scaboFocus : .clear
        background.strokeWidth = state.isFocused ? 3 : 0
        backgroundConfiguration = background
        if var content = contentConfiguration as? UIListContentConfiguration {
            Self.paint(&content)
            contentConfiguration = content.updated(for: state)
        }
        tintColor = .scaboAccent
    }

    /// La freccia delle righe che aprono qualcosa: quella di sistema è più tenue del contrasto minimo delle forme. La nostra è la stessa
    /// freccia nel colore del testo secondario; per VoiceOver non c'è, come non c'è quella di sistema.
    private lazy var chevron: UIImageView = {
        let image = UIImage(systemName: "chevron.forward", withConfiguration: UIImage.SymbolConfiguration(textStyle: .footnote).applying(UIImage.SymbolConfiguration(weight: .semibold)))
        let view = UIImageView(image: image)
        view.tintColor = .scaboTextSecondary
        view.isAccessibilityElement = false
        return view
    }()

    override var accessoryType: UITableViewCell.AccessoryType {
        didSet {
            if accessoryType == .disclosureIndicator { accessoryView = chevron } else if accessoryView === chevron { accessoryView = nil }
        }
    }

    /// I colori di sistema di una configurazione diventano quelli dell'app. Una riga che ha già un colore suo lo tiene.
    static func paint(_ content: inout UIListContentConfiguration) {
        content.textProperties.color = translate(content.textProperties.color)
        content.secondaryTextProperties.color = translate(content.secondaryTextProperties.color)
        if content.imageProperties.tintColor == nil { content.imageProperties.tintColor = .scaboAccent }
    }

    static func translate(_ color: UIColor) -> UIColor {
        switch color {
        case .label, .black, .white: return .scaboText
        case .secondaryLabel, .tertiaryLabel: return .scaboTextSecondary
        case .link, .tintColor: return .scaboAccent
        default: return color
        }
    }
}

/// Una tabella dell'app: il fondo della pagina, i separatori dell'atmosfera, intestazioni e piè di sezione nei colori dell'app.
class ScaboTableView: UITableView {

    override init(frame: CGRect, style: UITableView.Style) {
        super.init(frame: frame, style: style)
        backgroundColor = .scaboPage
        separatorColor = .scaboSeparator
        tintColor = .scaboAccent
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// Vero quando dietro la tabella c'è un fondo decorato sobrio (`ScreenBackdrop`, terza tappa dell'overhaul): le scritte e i comandi delle
    /// intestazioni e dei piè di sezione, che stanno sulla pagina e non su un riquadro, hanno la loro zona calma, e scorrendo se la portano dietro.
    var calmsSectionTexts = false { didSet { setNeedsLayout() } }

    override func layoutSubviews() {
        super.layoutSubviews()
        // Le intestazioni le crea il sistema dal titolo: se ne cambia solo il colore, quando compaiono.
        for case let header as UITableViewHeaderFooterView in subviews { Self.paint(header) }
        guard calmsSectionTexts else { return }
        // Sezione per sezione, perché un'intestazione ha le righe sotto e un piè le ha sopra: la zona calma sfuma dalla loro parte.
        for section in 0..<numberOfSections {
            if let header = headerView(forSection: section) { Self.calm(header, rowsAbove: false) }
            if let footer = footerView(forSection: section) { Self.calm(footer, rowsAbove: true) }
        }
    }

    /// La zona calma di un'intestazione o di un piè: intorno alle sue scritte e ai suoi comandi. Le scritte prendono prima la loro misura
    /// (come fa la Home), e la zona si rifà quando cambiano le scritte o le loro cornici: le intestazioni si riusano, e una zona rimasta della
    /// misura di un titolo più corto lascerebbe la coda del nuovo sulle decorazioni (prima passata di revisione). Nascosta all'accessibilità,
    /// come ogni `CalmBandView`.
    private static func calm(_ header: UITableViewHeaderFooterView, rowsAbove: Bool) {
        func parts(_ v: UIView) -> [UIView] {
            v.subviews.flatMap { sub -> [UIView] in
                if sub is CalmBandView { return [] }
                if let label = sub as? UILabel { return (label.text ?? "").isEmpty || label.isHidden ? [] : [label] }
                return sub is UIControl ? [sub] : parts(sub)
            }
        }
        header.layoutIfNeeded()
        let found = parts(header)
        let band: CalmBandView
        if let existing = header.backgroundConfiguration?.customView as? CalmBandView {
            band = existing
        } else {
            guard !found.isEmpty, header.backgroundConfiguration?.customView == nil else { return }
            band = CalmBandView()
            var background = UIBackgroundConfiguration.clear()
            background.customView = band
            header.backgroundConfiguration = background
        }
        band.rowsAbove = rowsAbove
        let signature = found.map { "\(ObjectIdentifier($0))|\(($0 as? UILabel)?.text ?? "")|\($0.convert($0.bounds, to: header))" }.joined(separator: ";")
        if band.signature != signature {
            band.signature = signature
            band.around = found
        }
    }

    /// Le due strade del sistema: una configurazione, o (quando il testo viene dal titolo di sezione) l'etichetta interna.
    static func paint(_ header: UITableViewHeaderFooterView) {
        // Solo quelle create dal sistema: a una nostra, leggere `textLabel` aggiungerebbe un'etichetta vuota.
        guard type(of: header) == UITableViewHeaderFooterView.self else { return }
        if var content = header.contentConfiguration as? UIListContentConfiguration {
            guard content.textProperties.color != .scaboTextSecondary else { return }
            content.textProperties.color = .scaboTextSecondary
            header.contentConfiguration = content
        } else if let label = header.textLabel, label.textColor != .scaboTextSecondary {
            label.textColor = .scaboTextSecondary
        }
    }
}

/// Un piè (o un'intestazione) con un'etichetta nostra dentro: la tabella non lo dipinge.
final class ScaboFooterView: UITableViewHeaderFooterView {}

/// L'interruttore nei colori dell'atmosfera, con un contorno che lo fa vedere anche da spento.
final class ScaboSwitch: UISwitch {
    override init(frame: CGRect) {
        super.init(frame: frame)
        onTintColor = .scaboSwitchOn
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (view: ScaboSwitch, _: UITraitCollection) in view.paint() }
        paint()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        paint()
    }

    private func paint() {
        layer.borderWidth = 2
        layer.borderColor = UIColor.scaboControlBorder.resolvedColor(with: traitCollection).cgColor
        layer.cornerCurve = .continuous
    }
}

/// La barra d'avanzamento nei colori dell'atmosfera: il tratto fatto nell'accento, quello da fare nel tono del rialzo, con un contorno che ne
/// mostra la fine. Il separatore, che faceva da fondo fino al 22 dicembre 2026, con Aumenta contrasto diventa un bordo forte, quasi uguale
/// all'accento: la barra sembrava una riga sola.
final class ScaboProgressView: UIProgressView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        progressTintColor = .scaboAccent
        trackTintColor = .scaboRaised
        clipsToBounds = true
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (view: ScaboProgressView, _: UITraitCollection) in view.paint() }
        paint()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// Alta abbastanza perché dentro il contorno resti una striscia che si vede.
    override var intrinsicContentSize: CGSize { CGSize(width: super.intrinsicContentSize.width, height: 8) }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = bounds.height / 2
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        paint()
    }

    private func paint() {
        layer.borderWidth = 1
        layer.borderColor = UIColor.scaboControlBorder.resolvedColor(with: traitCollection).cgColor
        layer.cornerCurve = .continuous
    }
}
