//
//  FinestraCheCiSta.swift
//  ScaboMacLettura — l'altezza di una finestra fatta di una pila sola (Impostazioni, primo avvio): quella che serve al contenuto. Se lo
//  schermo è più basso (un portatile piccolo con «Testo più grande») il contenuto scorre; altrimenti l'area di scorrimento non c'è, e per
//  VoiceOver la finestra è fatta come sempre.
//
import AppKit

@MainActor
final class FinestraCheCiSta {
    private weak var finestra: NSWindow?
    private let pila: NSStackView
    private let larghezza, minima: CGFloat
    /// Quanto può essere alto il contenuto (le prove); di serie lo dice lo schermo.
    var massima: CGFloat?
    private var seguiIlFuoco: NSKeyValueObservation?

    init(finestra: NSWindow, pila: NSStackView, larghezza: CGFloat, minima: CGFloat = 0, massima: CGFloat?) {
        self.finestra = finestra
        self.pila = pila
        self.larghezza = larghezza
        self.minima = minima
        self.massima = massima
        disponi()
    }

    /// Da rifare ogni volta che la finestra si mostra: lo schermo può essere un altro.
    func disponi() {
        guard let w = finestra else { return }
        let serve = max(minima, pila.fittingSize.height)
        let cornice = w.frameRect(forContentRect: NSRect(x: 0, y: 0, width: larghezza, height: 100)).height - 100
        let spazio = massima ?? (((w.screen ?? NSScreen.main)?.visibleFrame.height ?? 900) - cornice)
        if serve > spazio {
            if !(w.contentView is NSScrollView) { faiScorrere(in: w) }
        } else if w.contentView !== pila {
            seguiIlFuoco = nil
            pila.removeFromSuperview()
            pila.translatesAutoresizingMaskIntoConstraints = true
            w.contentView = pila
        }
        let misura = NSSize(width: larghezza, height: min(serve, spazio))
        if w.contentView?.frame.size != misura { w.setContentSize(misura) }
    }

    private func faiScorrere(in w: NSWindow) {
        final class Foglio: NSView { override var isFlipped: Bool { true } }   // si comincia dall'alto
        let foglio = Foglio(), area = NSScrollView()
        // Prima la finestra cambia contenuto, poi la pila entra nel foglio: `contentView` toglie il contenuto di prima da dove sta, e se la
        // pila fosse già nel foglio la toglierebbe da lì.
        w.contentView = area
        foglio.translatesAutoresizingMaskIntoConstraints = false
        pila.translatesAutoresizingMaskIntoConstraints = false
        area.drawsBackground = false
        area.hasVerticalScroller = true
        area.documentView = foglio
        foglio.addSubview(pila)
        NSLayoutConstraint.activate([
            pila.topAnchor.constraint(equalTo: foglio.topAnchor), pila.bottomAnchor.constraint(equalTo: foglio.bottomAnchor),
            pila.leadingAnchor.constraint(equalTo: foglio.leadingAnchor), pila.trailingAnchor.constraint(equalTo: foglio.trailingAnchor),
            foglio.topAnchor.constraint(equalTo: area.contentView.topAnchor), foglio.leadingAnchor.constraint(equalTo: area.contentView.leadingAnchor),
            foglio.widthAnchor.constraint(equalTo: area.contentView.widthAnchor),
        ])
        // Con la tastiera si arriva anche ai comandi fuori vista: li si porta in vista.
        seguiIlFuoco = w.observe(\.firstResponder) { w, _ in
            MainActor.assumeIsolated {
                guard let v = w.firstResponder as? NSView, v.isDescendant(of: foglio) else { return }
                v.scrollToVisible(v.bounds.insetBy(dx: 0, dy: -12))
            }
        }
    }
}
