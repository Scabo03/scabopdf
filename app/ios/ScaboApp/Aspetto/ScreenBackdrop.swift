//
//  ScreenBackdrop.swift
//  ScaboApp — il fondo decorato di una schermata, e le sue zone calme (decisione 48).
//
//  La decorazione sta ferma dietro il contenuto: le righe, opache, le scorrono sopra. Le scritte che non hanno una riga sotto (il
//  titolo, le intestazioni di sezione) e i comandi hanno una zona calma: quelli fermi la ritagliano nel disegno, le intestazioni, che
//  scorrono, se la portano dietro (`CalmBandView`).
//

import ScaboAtmosphere
import ScaboCore
import UIKit

/// Una schermata col fondo decorato: la fascia del titolo, sopra di lei, è trasparente.
protocol DecoratedScreen: UIViewController {}

/// Il fondo di una schermata con le schede.
@MainActor
final class ScreenBackdrop {
    let view = DecorationView(frame: .zero)
    private weak var owner: UIViewController?
    private weak var scroll: UIScrollView?

    init(owner: UIViewController, behind scroll: UIScrollView) {
        self.owner = owner
        self.scroll = scroll
        scroll.backgroundColor = .clear
        view.translatesAutoresizingMaskIntoConstraints = false
        owner.view.insertSubview(view, at: 0)
        NSLayoutConstraint.activate([
            view.topAnchor.constraint(equalTo: owner.view.topAnchor),
            view.bottomAnchor.constraint(equalTo: owner.view.bottomAnchor),
            view.leadingAnchor.constraint(equalTo: owner.view.leadingAnchor),
            view.trailingAnchor.constraint(equalTo: owner.view.trailingAnchor),
        ])
        owner.registerForTraitChanges([ScaboAppearanceTrait.self, UITraitDisplayScale.self]) { [weak self] (_: UIViewController, _: UITraitCollection) in
            self?.update()
        }
    }

    /// Rifà il disegno se è cambiato qualcosa che si vede: misura, zone calme, aspetto.
    func update() {
        guard let owner, owner.isViewLoaded, owner.view.bounds.width > 0, !released else { return }
        view.show(DecorationRequest(
            place: .backdrop(sideMargin: max(8, scroll?.layoutMargins.left ?? 16)), size: owner.view.bounds.size, calm: calmZones(),
            appearance: owner.traitCollection.scaboAppearance, scale: owner.traitCollection.displayScale))
    }

    /// La schermata si vede, o non si vede più. Quando la copre per intero un libro in lettura, il disegno si libera: la memoria serve
    /// a lui. Torna quando la schermata ricompare.
    func screenIsVisible(_ visible: Bool, coveredByReading: Bool = false) {
        view.isScreenVisible = visible
        released = coveredByReading
        if coveredByReading { view.show(nil) } else if visible { update() }
    }

    private var released = false

    /// Dove non si decora: la striscia della barra di stato e dei comandi in alto, la scritta del titolo, la barra delle schede in basso.
    func calmZones() -> [CGRect] {
        guard let owner else { return [] }
        let space = owner.view!
        var zones: [CGRect] = []
        if let navigation = owner.navigationController {
            let bar = navigation.navigationBar
            let bottom = bar.isHidden ? space.safeAreaInsets.top : bar.convert(bar.bounds, to: space).maxY
            zones.append(CGRect(x: 0, y: 0, width: space.bounds.width, height: max(0, bottom)))
            if let band = (navigation as? TabStackNavigationController)?.titleBand, !band.isHidden {
                zones.append(band.convert(band.textFrame, to: space))
            }
        }
        if let bar = owner.tabBarController?.tabBar, !bar.isHidden, bar.window != nil {
            let frame = bar.convert(bar.bounds, to: space)
            if frame.minY > space.bounds.midY {
                zones.append(CGRect(x: 0, y: frame.minY, width: space.bounds.width, height: space.bounds.height - frame.minY))
            }
        }
        return zones
    }
}

/// La zona calma delle scritte e dei comandi che scorrono sopra le decorazioni: il colore della pagina, coi bordi che sfumano. Sta solo
/// intorno a ciascuno, non su tutta la riga. Non sembra un comando: non ha bordo né angoli netti.
final class CalmBandView: UIView {
    /// Che cosa proteggere: viste della stessa intestazione.
    var around: [UIView] = [] {
        didSet {
            bands.forEach { $0.removeFromSuperlayer() }
            bands = around.map { _ in
                let band = CALayer()
                band.shadowOpacity = 1
                band.shadowRadius = 7
                band.shadowOffset = .zero
                layer.addSublayer(band)
                return band
            }
            setNeedsLayout()
        }
    }
    private var bands: [CALayer] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (view: CalmBandView, _: UITraitCollection) in view.setNeedsLayout() }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func layoutSubviews() {
        super.layoutSubviews()
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        let color = UIColor.scaboPage.resolvedColor(with: traitCollection).cgColor
        for (band, view) in zip(bands, around) {
            // Di un'etichetta conta la scritta, non la cornice, che può essere larga quanto la riga.
            let used = (view as? UILabel).map { $0.textRect(forBounds: $0.bounds, limitedToNumberOfLines: 0) } ?? view.bounds
            band.frame = convert(used, from: view).insetBy(dx: -10, dy: -4)
            band.backgroundColor = color
            band.shadowColor = color
            band.shadowPath = CGPath(rect: band.bounds, transform: nil)
        }
        // Senza decorazioni non serve: il fondo è già quello.
        isHidden = traitCollection.scaboAppearance.decorations == .none
        CATransaction.commit()
    }
}
