//
//  ScaboFields.swift
//  ScaboApp — i campi di testo e i selettori a segmenti nella tavolozza (decisione 48): la forma si vede quanto quella dei pulsanti, e il
//  suggerimento dentro al campo si legge come ogni altra scritta. Quelli di sistema, sulle pagine nuove, sparivano.
//

import ScaboCore
import UIKit

/// Il bordo di un controllo: un colore di livello non segue da sé i cambi d'aspetto, questa vista sì. Sta sopra il controllo, non si
/// tocca e per VoiceOver non c'è.
final class ScaboOutlineView: UIView {
    private let radius: CGFloat

    init(radius: CGFloat) {
        self.radius = radius
        super.init(frame: .zero)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        layer.cornerCurve = .continuous
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (view: ScaboOutlineView, _: UITraitCollection) in view.paint() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        paint()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = min(radius, bounds.height / 2)
    }

    private func paint() {
        layer.borderWidth = traitCollection.scaboAppearance.isReinforced ? 2 : 1.5
        layer.borderColor = UIColor.scaboControlBorder.resolvedColor(with: traitCollection).cgColor
    }

    /// Mette il bordo intorno a `control`, alla sua misura.
    static func add(to control: UIView, radius: CGFloat) {
        guard !control.subviews.contains(where: { $0 is ScaboOutlineView }) else { return }
        let outline = ScaboOutlineView(radius: radius)
        outline.frame = control.bounds
        outline.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        control.addSubview(outline)
    }
}

extension UITextField {
    /// I colori dell'app, il bordo dei comandi e il suggerimento `placeholder` nel colore del testo secondario.
    func applyScaboField(placeholder: String) {
        textColor = .scaboText
        tintColor = .scaboAccent
        backgroundColor = .scaboCard
        attributedPlaceholder = NSAttributedString(string: placeholder, attributes: [.foregroundColor: UIColor.scaboTextSecondary])
        let round: CGFloat = self is UISearchTextField ? 18 : 10
        layer.cornerRadius = round
        layer.cornerCurve = .continuous
        ScaboOutlineView.add(to: self, radius: round)
    }
}

extension UISegmentedControl {
    /// Il segmento scelto pieno, gli altri sul fondo dei comandi, col bordo.
    func applyScaboLook() {
        backgroundColor = .scaboRaised
        selectedSegmentTintColor = .scaboFill
        setTitleTextAttributes([.foregroundColor: UIColor.scaboText], for: .normal)
        setTitleTextAttributes([.foregroundColor: UIColor.scaboOnFill], for: .selected)
        ScaboOutlineView.add(to: self, radius: .greatestFiniteMagnitude)   // a capsula, come il selettore di sistema
    }
}
