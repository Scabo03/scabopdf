//
//  MotionPreferences.swift
//  ScaboApp
//
//  Rispetto di «Riduci movimento» (WCAG 2.3.3 Animation from Interactions; HIG Apple
//  Reduce Motion). Le transizioni dell'app sono poche e brevi (SPECS § A.4: niente
//  lampi, niente transizioni vistose); qui si disattivano del tutto quando l'utente ha attivato
//  Riduci movimento. Il respiro delle decorazioni ha le sue condizioni, più severe
//  (ScaboAtmosphere `DecorationView`, decisione 48).
//  Il parametro `reduceMotion` è iniettabile per la verifica a unit test.
//

import UIKit

enum Motion {
    /// `true` se l'animazione richiesta va eseguita: disattivata quando Riduci movimento è attivo.
    static func animated(
        _ base: Bool = true,
        reduceMotion: Bool = UIAccessibility.isReduceMotionEnabled
    ) -> Bool {
        base && !reduceMotion
    }
}
