//
//  ScaboBarItem.swift
//  ScaboApp — i comandi in cima alle schermate e alle finestre, coi pulsanti dell'app (decisione 48).
//
//  Il posto, l'ordine, il nome e l'azione sono quelli di prima; cambia solo la forma. Il comando resta un `UIBarButtonItem`, con
//  dentro un pulsante dell'app: il sistema non gli mette dietro il suo vetro comune, perché il pulsante ha già il suo. Con la tinta
//  chiara delle atmosfere il sistema avrebbe scritto in bianco su un fondo chiaro: qui la scritta ha sempre il suo contrasto.
//

import UIKit

/// Il posto di un comando nella barra: almeno 44 punti per lato. A un pulsante messo da solo la barra dà la misura del suo contenuto (39 per
/// 37 punti con iOS 26), qualunque vincolo abbia; a una vista che dichiara la sua misura dà quella.
final class BarCommandView: UIView {
    let button: UIButton

    init(_ button: UIButton) {
        self.button = button
        super.init(frame: .zero)
        button.translatesAutoresizingMaskIntoConstraints = false
        addSubview(button)
        NSLayoutConstraint.activate([
            button.topAnchor.constraint(equalTo: topAnchor), button.bottomAnchor.constraint(equalTo: bottomAnchor),
            button.leadingAnchor.constraint(equalTo: leadingAnchor), button.trailingAnchor.constraint(equalTo: trailingAnchor),
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44), button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
        // Col testo che cambia (anche con un foglio aperto) la scritta cambia misura: la barra la rilegge.
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: BarCommandView, _: UITraitCollection) in
            view.invalidateIntrinsicContentSize()
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override var intrinsicContentSize: CGSize {
        let content = button.intrinsicContentSize
        return CGSize(width: max(44, content.width), height: max(44, content.height))
    }
}

extension UIBarButtonItem {

    /// Il pulsante dell'app dentro il comando, se ce n'è uno.
    var scaboButton: UIButton? { (customView as? BarCommandView)?.button }

    /// Un comando a icona. `label`, `hint` e `identifier` vanno sul pulsante, che è l'elemento che VoiceOver incontra.
    static func scabo(symbol: String, label: String, hint: String?, identifier: String? = nil, target: AnyObject, action: Selector) -> UIBarButtonItem {
        let button = UIButton(configuration: .plain())
        button.setScaboIcon(symbol, look: ScaboButtonLook(radius: 13, overDecorations: true))
        button.addTarget(target, action: action, for: .touchUpInside)
        return wrap(button, label: label, hint: hint, identifier: identifier, image: UIImage(systemName: symbol)) { [weak target, weak button] in
            guard let target else { return }
            UIApplication.shared.sendAction(action, to: target, from: button, for: nil)
        }
    }

    /// Un comando con la scritta, in cima a una finestra. `main`: quello che conclude («Conferma», «Colloca qui»); gli altri hanno il
    /// bordo e non la tinta.
    static func scabo(title: String, label: String? = nil, hint: String? = nil, identifier: String? = nil, main: Bool, run: @escaping () -> Void) -> UIBarButtonItem {
        var config = UIButton.Configuration.plain()
        config.title = title
        config.titleLineBreakMode = .byTruncatingTail
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 14, bottom: 8, trailing: 14)
        let button = UIButton(configuration: config)
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { [weak button] incoming in
            var a = incoming
            a.font = UIFont.preferredFont(forTextStyle: main ? .headline : .body, compatibleWith: button?.traitCollection)
            return a
        }
        button.configuration = config
        button.applyScaboLook(ScaboButtonLook(radius: 13, quiet: !main))
        button.addAction(UIAction { _ in run() }, for: .touchUpInside)
        return wrap(button, label: label ?? title, hint: hint, identifier: identifier, image: nil, run: run)
    }

    private static func wrap(_ button: UIButton, label: String, hint: String?, identifier: String?, image: UIImage?, run: @escaping () -> Void) -> UIBarButtonItem {
        // La barra in alto non cresce col testo: oltre questa taglia il comando ne uscirebbe. Come nei comandi di sistema, chi tiene
        // premuto vede nome e icona in grande.
        button.maximumContentSizeCategory = .extraExtraLarge
        button.accessibilityLabel = label
        button.accessibilityHint = hint
        button.accessibilityIdentifier = identifier
        button.offerLargeContent(title: label, image: image)
        let item = UIBarButtonItem(customView: BarCommandView(button))
        item.hidesSharedBackground = true
        // In una finestra stretta dell'iPad il sistema raccoglie i comandi nel menu coi tre puntini, com'è sempre stato: di un comando
        // fatto con una vista nostra non sa né il nome né l'azione, e glieli diciamo qui.
        item.menuRepresentation = UIAction(title: label, image: image) { _ in run() }
        return item
    }

    /// Acceso o spento: il comando, il pulsante che ha dentro e la sua voce nel menu delle finestre strette.
    func setScaboEnabled(_ enabled: Bool) {
        isEnabled = enabled
        scaboButton?.isEnabled = enabled
        (menuRepresentation as? UIAction)?.attributes = enabled ? [] : .disabled
    }
}
