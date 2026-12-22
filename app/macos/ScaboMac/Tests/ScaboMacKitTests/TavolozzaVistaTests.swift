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

    /// Due tavolozze finte, coi fondi di colori saturi e lontani da ogni colore di sistema: se i modificatori perdessero la tavolozza (chiave
    /// sbagliata, fondo di sistema preso sempre) la prova lo vedrebbe (seconda passata di revisione). Il collegamento nell'app (l'ambiente messo
    /// in `ModelliEOfficinaView`, le tavolozze rifatte da `mostraModelliEOfficina`) sta nell'eseguibile, che le prove unitarie non raggiungono:
    /// lo guardano l'audit e la fotografia della finestra nelle prove d'interfaccia.
    private func finta(pagina: String, riquadro: String) -> InterfacePalette {
        InterfacePalette(page: pagina, card: riquadro, raised: riquadro, separator: "#808080", controlBorder: "#808080", text: "#000000",
                         textSecondary: "#000000", accent: "#000000", fill: "#000000", fillHighlight: "#000000", onFill: "#FFFFFF",
                         focus: "#000000", sparks: [], thread: [])
    }

    /// Il fondo dei riquadri e quello della pagina seguono da sé il chiaro e lo scuro di chi li ospita, senza nessun avviso: la vista sceglie la
    /// tavolozza col `colorScheme`, insieme alle scritte di sistema (prima passata di revisione della terza tappa). Senza tavolozze resta il
    /// fondo di sistema, come prima.
    func test_ilFondoSegueIlChiaroEScuro_senzaAvvisi() throws {
        let t = TavolozzeScabo(chiara: finta(pagina: "#E0F000", riquadro: "#D02020"), scura: finta(pagina: "#00A060", riquadro: "#2030D0"))
        XCTAssertEqual(t.per(.dark), t.scura)
        XCTAssertEqual(t.per(.light), t.chiara)
        XCTAssertNil(EnvironmentValues().tavolozzeScabo, "di serie, i colori di sistema")
        _ = NSApplication.shared
        // Accanto alle viste SwiftUI, una vista AppKit dipinta col colore atteso: si confrontano due fotografie fatte nello stesso modo, perché
        // la fotografia di una vista passa per lo spazio colore dello schermo e sposta un poco i colori (trappola già nota: si confronta
        // dentro con dentro).
        let riquadro = NSHostingView(rootView: Color.clear.frame(width: 40, height: 40).sfondoRiquadro().environment(\.tavolozzeScabo, t))
        let pagina = NSHostingView(rootView: Color.clear.frame(width: 40, height: 40).sfondoPagina().environment(\.tavolozzeScabo, t))
        let senza = NSHostingView(rootView: Color.clear.frame(width: 40, height: 40).sfondoRiquadro())
        let campione = Campione(frame: NSRect(x: 120, y: 0, width: 40, height: 40))
        for (k, v) in [riquadro, pagina, senza].enumerated() { v.frame = NSRect(x: CGFloat(k) * 40, y: 0, width: 40, height: 40) }
        let contenuto = NSView(frame: NSRect(x: 0, y: 0, width: 160, height: 40))
        [riquadro, pagina, senza, campione].forEach(contenuto.addSubview)
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 160, height: 40), styleMask: [.borderless], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentView = contenuto
        for scuro in [false, true, false] {
            window.appearance = NSAppearance(named: scuro ? .darkAqua : .aqua)
            let p = scuro ? t.scura : t.chiara
            for (vista, atteso, nome) in [(riquadro as NSView, p.card, "riquadro"), (pagina, p.page, "pagina")] {
                let visto = try mostra(vista, accanto: campione, colore: atteso, in: contenuto)
                XCTAssertLessThanOrEqual(visto.scarto, 3, "scuro \(scuro), \(nome): \(visto.vista) invece di \(visto.campione) (\(atteso))")
            }
            // Senza ambiente il fondo è quello di sistema, ben lontano da quello della tavolozza finta.
            let sistema = try mostra(senza, accanto: campione, colore: p.card, in: contenuto)
            XCTAssertGreaterThan(sistema.scarto, 60, "scuro \(scuro): senza tavolozze resta il fondo di sistema")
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

    /// Dipinge il campione del colore atteso, ridispone, e fotografa la vista e il campione: lo scarto massimo fra i canali, su 255.
    private func mostra(_ vista: NSView, accanto campione: Campione, colore hex: String, in contenuto: NSView) throws
        -> (scarto: Int, vista: String, campione: String) {
        let v = UInt32(hex.dropFirst(), radix: 16) ?? 0
        campione.colore = NSColor(srgbRed: CGFloat((v >> 16) & 0xFF) / 255, green: CGFloat((v >> 8) & 0xFF) / 255, blue: CGFloat(v & 0xFF) / 255, alpha: 1)
        campione.needsDisplay = true
        contenuto.layoutSubtreeIfNeeded()
        RunLoop.main.run(until: Date().addingTimeInterval(0.2))
        let a = try canali(vista), b = try canali(campione)
        let scarto = zip(a, b).map { abs($0 - $1) }.max() ?? 255
        func esa(_ c: [Int]) -> String { String(format: "#%02X%02X%02X", c[0], c[1], c[2]) }
        return (scarto, esa(a), esa(b))
    }

    /// I tre canali del colore al centro della vista, come la disegna AppKit.
    private func canali(_ vista: NSView) throws -> [Int] {
        let rep = try XCTUnwrap(vista.bitmapImageRepForCachingDisplay(in: vista.bounds))
        vista.cacheDisplay(in: vista.bounds, to: rep)
        let c = try XCTUnwrap(rep.colorAt(x: rep.pixelsWide / 2, y: rep.pixelsHigh / 2)?.usingColorSpace(.sRGB))
        return [c.redComponent, c.greenComponent, c.blueComponent].map { Int(round($0 * 255)) }
    }
}
