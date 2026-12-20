//
//  ScaboBarItem.swift
//  ScaboApp — i comandi in cima alle schermate con le schede, coi pulsanti dell'app (decisione 48).
//
//  Il posto, l'ordine, il nome e l'azione sono quelli di prima; cambia solo la forma. Il comando resta un `UIBarButtonItem`, con
//  dentro un pulsante dell'app: il sistema non gli mette dietro il suo vetro comune, perché il pulsante ha già il suo.
//

import UIKit

extension UIBarButtonItem {

    /// Un comando a icona. `label`, `hint` e `identifier` vanno sul pulsante, che è l'elemento che VoiceOver incontra.
    static func scabo(symbol: String, label: String, hint: String?, identifier: String? = nil, target: AnyObject, action: Selector) -> UIBarButtonItem {
        let button = UIButton(configuration: .plain())
        button.setScaboIcon(symbol, look: ScaboButtonLook(radius: 13, overDecorations: true))
        button.addTarget(target, action: action, for: .touchUpInside)
        button.accessibilityLabel = label
        button.accessibilityHint = hint
        button.accessibilityIdentifier = identifier
        button.offerLargeContent(title: label, image: UIImage(systemName: symbol))
        NSLayoutConstraint.activate([
            button.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            button.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),
        ])
        let item = UIBarButtonItem(customView: button)
        item.hidesSharedBackground = true
        return item
    }
}
