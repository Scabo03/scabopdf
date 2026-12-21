//
//  TavolozzaVistaTests.swift
//  ScaboMacKitTests — la tavolozza dell'atmosfera nelle viste SwiftUI di «Modelli e officina» (terza tappa dell'overhaul, 22 dicembre 2026).
//

import AppKit
import ScaboCore
import SwiftUI
import XCTest
@testable import ScaboMacKit

@MainActor
final class TavolozzaVistaTests: XCTestCase {

    /// Il fondo dei riquadri segue da sé il chiaro e lo scuro di chi lo ospita, senza nessun avviso: la vista sceglie la tavolozza col
    /// `colorScheme`, insieme alle scritte di sistema (prima passata di revisione della terza tappa). Senza tavolozze resta il fondo di
    /// sistema, come prima.
    func test_ilFondoSegueIlChiaroEScuro_senzaAvvisi() throws {
        let t = TavolozzeScabo(chiara: AtmospherePalettes.interface(.acido, .mist, brightness: .balanced),
                               scura: AtmospherePalettes.interface(.acido, .night, brightness: .balanced))
        XCTAssertEqual(t.per(.dark), t.scura)
        XCTAssertEqual(t.per(.light), t.chiara)
        XCTAssertNil(EnvironmentValues().tavolozzeScabo, "di serie, i colori di sistema")
        _ = NSApplication.shared
        // Accanto alla vista SwiftUI, una vista AppKit dipinta col colore atteso: si confrontano due fotografie fatte nello stesso modo, perché
        // la fotografia di una vista passa per lo spazio colore dello schermo e sposta un poco i colori (trappola già nota: si confronta
        // dentro con dentro).
        let hosting = NSHostingView(rootView: Color.clear.frame(width: 60, height: 60).sfondoRiquadro().environment(\.tavolozzeScabo, t))
        hosting.frame = NSRect(x: 0, y: 0, width: 60, height: 60)
        let campione = Campione(frame: NSRect(x: 60, y: 0, width: 60, height: 60))
        let contenuto = NSView(frame: NSRect(x: 0, y: 0, width: 120, height: 60))
        contenuto.addSubview(hosting)
        contenuto.addSubview(campione)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 120, height: 60), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = contenuto
        for (scuro, atteso) in [(false, t.chiara.card), (true, t.scura.card), (false, t.chiara.card)] {
            window.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
            campione.colore = Self.colore(atteso)
            campione.needsDisplay = true
            contenuto.layoutSubtreeIfNeeded()
            RunLoop.main.run(until: Date().addingTimeInterval(0.2))
            let visto = try colore(al: hosting), riferimento = try colore(al: campione)
            XCTAssertLessThan(WCAGContrast.ratio(visto, riferimento), 1.03, "scuro \(scuro): \(visto) invece di \(riferimento) (\(atteso))")
        }
        window.close()
    }

    /// Una vista che si dipinge di un colore solo.
    private final class Campione: NSView {
        var colore = NSColor.clear
        override func draw(_ dirtyRect: NSRect) {
            colore.setFill()
            bounds.fill()
        }
    }

    private static func colore(_ hex: String) -> NSColor {
        let v = UInt32(hex.dropFirst(), radix: 16) ?? 0
        return NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
    }

    /// Il colore al centro della vista, come la disegna AppKit.
    private func colore(al vista: NSView) throws -> String {
        let rep = try XCTUnwrap(vista.bitmapImageRepForCachingDisplay(in: vista.bounds))
        vista.cacheDisplay(in: vista.bounds, to: rep)
        let c = try XCTUnwrap(rep.colorAt(x: rep.pixelsWide / 2, y: rep.pixelsHigh / 2)?.usingColorSpace(.sRGB))
        return String(format: "#%02X%02X%02X", Int(round(c.redComponent * 255)), Int(round(c.greenComponent * 255)), Int(round(c.blueComponent * 255)))
    }
}
