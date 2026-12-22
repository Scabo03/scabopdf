//
//  TestWindows.swift
//  ScaboAppTests
//
//  Le finestre delle prove. Da iOS 26 una finestra nasce da una scena (`UIWindow(frame:)` è deprecato), e senza scena non va mai a
//  schermo: le prove usano quella dell'app che le ospita, come fa l'app con le sue.
//

import UIKit
import XCTest

extension XCTestCase {

    /// Una finestra nella scena dell'app, con la cornice chiesta (anche più grande dello schermo). A fine prova si toglie da sé: una
    /// finestra rimasta in vista coprirebbe quelle delle prove che vengono dopo. Senza `@MainActor`, come le classi di prova che la usano
    /// (le prove girano comunque sul filo principale). `make`: per una finestra d'un tipo dell'app (`ScaboWindow`).
    func sceneWindow(_ frame: CGRect, make: (UIWindowScene) -> UIWindow = { UIWindow(windowScene: $0) }) -> UIWindow {
        guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first else {
            preconditionFailure("le prove girano dentro l'app, che ha sempre una scena")
        }
        let window = make(scene)
        window.frame = frame
        addTeardownBlock { [weak window] in
            window?.isHidden = true
            window?.rootViewController = nil
        }
        return window
    }

    /// Come sopra, dall'angolo in alto a sinistra.
    func sceneWindow(width: CGFloat, height: CGFloat) -> UIWindow {
        sceneWindow(CGRect(x: 0, y: 0, width: width, height: height))
    }
}
