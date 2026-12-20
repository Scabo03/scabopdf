//
//  UIButton+ScaboConfiguration.swift
//  ScaboApp
//
//  I pulsanti di testo con `UIButton.Configuration` che rendono come quelli di prima con `contentEdgeInsets` (superato da iOS 15;
//  manutenzione del 20 dicembre 2026): i box dei tag, le parole della finestra di sottolineatura, i pulsanti di testo della barra dello
//  split. Sfondo, angoli e bordo restano del pulsante, come prima; qui vanno margini, titolo e carattere.
//

import UIKit

/// Un pulsante di testo con la configurazione: la sua misura naturale si arrotonda al punto, come quella dei pulsanti di prima (la
/// configurazione arrotonda al pixel, mezzo punto in meno: i box e le righe si spostavano di un pixel).
class ScaboTextButton: UIButton {
    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
    }

    override func sizeThatFits(_ size: CGSize) -> CGSize {
        let fit = super.sizeThatFits(size)
        return CGSize(width: fit.width.rounded(.up), height: fit.height.rounded(.up))
    }

    // Le griglie dei tag e delle parole misurano i pulsanti così.
    override func systemLayoutSizeFitting(_ targetSize: CGSize) -> CGSize {
        let fit = super.systemLayoutSizeFitting(targetSize)
        return CGSize(width: fit.width.rounded(.up), height: fit.height.rounded(.up))
    }

    override func systemLayoutSizeFitting(_ targetSize: CGSize, withHorizontalFittingPriority horizontal: UILayoutPriority,
                                          verticalFittingPriority vertical: UILayoutPriority) -> CGSize {
        let fit = super.systemLayoutSizeFitting(targetSize, withHorizontalFittingPriority: horizontal, verticalFittingPriority: vertical)
        return CGSize(width: fit.width.rounded(.up), height: fit.height.rounded(.up))
    }
}

extension UIButton {

    /// Mette al pulsante una configurazione «plain» col titolo `title` su una riga, troncato come `lineBreakMode` (di serie in mezzo,
    /// come l'etichetta dei pulsanti di prima), nel carattere dello stile `style`, coi margini `insets` e con gli angoli di raggio fisso
    /// `cornerRadius` (lo stile di serie della configurazione li farebbe a capsula, sopra il raggio del livello). Il carattere si calcola
    /// coi tratti del pulsante e si ricalcola quando cambia la dimensione del testo, come faceva `adjustsFontForContentSizeCategory`:
    /// senza, la configurazione prende la dimensione dell'app e non quella della finestra.
    func setScaboTextConfiguration(title: String, style: UIFont.TextStyle, insets: NSDirectionalEdgeInsets, cornerRadius: CGFloat,
                                   lineBreakMode: NSLineBreakMode = .byTruncatingMiddle) {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.titleLineBreakMode = lineBreakMode
        config.contentInsets = insets
        config.cornerStyle = .fixed
        config.background.cornerRadius = cornerRadius
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { [weak self] attributes in
            var a = attributes
            a.font = UIFont.preferredFont(forTextStyle: style, compatibleWith: self?.traitCollection)
            return a
        }
        configuration = config
        layer.cornerRadius = cornerRadius
        // Un pulsante schiacciato dallo spazio (la barra dello split col testo grandissimo) non lascia uscire il titolo sopra i comandi
        // vicini: con la configurazione il titolo disegnava fuori dai bordi; l'etichetta di prima spariva.
        clipsToBounds = true
        // Quando cambia la dimensione del testo, un trasformatore nuovo col carattere di adesso: la configurazione cambia e si ridisegna,
        // anche dove gli aggiornamenti automatici sono spenti (rimettere la stessa configurazione non basta: è uguale).
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (button: UIButton, _: UITraitCollection) in
            guard var updated = button.configuration else { return }
            let font = UIFont.preferredFont(forTextStyle: style, compatibleWith: button.traitCollection)
            updated.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
                var a = attributes
                a.font = font
                return a
            }
            button.configuration = updated
            button.invalidateIntrinsicContentSize()
        }
    }
}
