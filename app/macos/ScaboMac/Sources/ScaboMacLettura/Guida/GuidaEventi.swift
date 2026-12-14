//
//  GuidaEventi.swift
//  ScaboMacLettura — gli avvisi che la lettura del Mac manda alla GUIDA (decisione 47, giro «tutorial guidato con voce»,
//  14 dicembre 2026). La lettura non sa nulla della guida: posta due avvisi e basta; quando la guida non c'è, nessuno li
//  ascolta e non cambia nulla.
//
import Foundation

public enum GuidaEventi {
    /// Il fuoco della lettura è arrivato su un elemento. `userInfo["indice"]`: l'indice (Int); `userInfo["origine"]`: da dove
    /// è arrivato (`VistaLettura.OrigineFuoco.rawValue`: accessibilità, tastiera, programma). L'oggetto è la `VistaLettura`.
    public static let fuoco = Notification.Name("scabo.guida.fuoco")
    /// Un salto dalla nota al testo che la richiama (azione «Vai al testo del richiamo» o ⌘J da una nota). L'oggetto è la
    /// `VistaLettura`.
    public static let richiamo = Notification.Name("scabo.guida.richiamo")
}
