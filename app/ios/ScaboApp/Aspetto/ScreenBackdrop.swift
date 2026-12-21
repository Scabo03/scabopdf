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

/// Chi copre le schermate decorate lo dice qui. Un libro aperto a tutto schermo: i disegni si liberano, da qualunque parte lo si sia
/// aperto (la Home, un workspace, la Ricerca, i segnalibri). L'elaborazione, che copre con un velo: i disegni restano ma stanno fermi, e
/// se la memoria scarseggia si liberano.
@MainActor
enum DecorationsCover {
    static let readingAppeared = Notification.Name("scabo.decorazioni.lettura")
    static let veilChanged = Notification.Name("scabo.decorazioni.velo")
    private(set) static var isVeiled = false { didSet { if isVeiled != oldValue { NotificationCenter.default.post(name: veilChanged, object: nil) } } }
    /// Vero da quando un libro è comparso a quando una schermata decorata ricompare. L'ordine in cui il sistema avvisa chi arriva e chi sta
    /// sotto non è promesso: chi sparisce dopo che il libro è comparso lo sa da qui.
    private(set) static var isReading = false

    static func readingDidAppear() {
        isReading = true
        NotificationCenter.default.post(name: readingAppeared, object: nil)
    }
    static func screenCameBack() { isReading = false }
    static func setVeiled(_ veiled: Bool) { isVeiled = veiled }
}

/// Il fondo di una schermata con le schede.
@MainActor
final class ScreenBackdrop {
    let view = DecorationView(frame: .zero)
    private weak var owner: UIViewController?
    private weak var scroll: UIScrollView?
    private var observers: [NSObjectProtocol] = []
    private var isVisible = false
    /// Vero mentre il disegno è stato lasciato andare: si rifà quando la schermata ricompare.
    private var released = false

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
        observe(DecorationsCover.readingAppeared) { $0.releaseIfHidden() }
        observe(DecorationsCover.veilChanged) { backdrop in
            backdrop.refreshVisibility()
            if backdrop.view.isScreenVisible { backdrop.takeBack() }
        }
        observe(UIApplication.didReceiveMemoryWarningNotification) { $0.releaseIfHidden() }
    }

    deinit { observers.forEach(NotificationCenter.default.removeObserver(_:)) }

    private func observe(_ name: Notification.Name, _ action: @escaping @MainActor (ScreenBackdrop) -> Void) {
        observers.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self.map(action) }
        })
    }

    /// Rifà il disegno se è cambiato qualcosa che si vede: misura, zone calme, aspetto.
    func update() {
        guard let owner, owner.isViewLoaded, owner.view.bounds.width > 0, !released else { return }
        view.show(DecorationRequest(
            place: .backdrop(sideMargin: max(8, scroll?.layoutMargins.left ?? 16)), size: owner.view.bounds.size, calm: calmZones(),
            appearance: owner.traitCollection.scaboAppearance, scale: owner.traitCollection.displayScale))
    }

    /// La schermata si vede, o non si vede più.
    func screenIsVisible(_ visible: Bool) {
        isVisible = visible
        if visible { DecorationsCover.screenCameBack() }
        refreshVisibility()
        if visible { takeBack() } else if DecorationsCover.isReading { releaseIfHidden() }
    }

    /// Le altre decorazioni della stessa schermata: si muovono e si fermano insieme al fondo.
    var companions: [DecorationView] = [] { didSet { refreshVisibility() } }

    private func refreshVisibility() {
        let moves = isVisible && !DecorationsCover.isVeiled
        view.isScreenVisible = moves
        companions.forEach { $0.isScreenVisible = moves }
    }

    private func takeBack() {
        released = false
        update()
    }

    private func releaseIfHidden() {
        guard !view.isScreenVisible else { return }
        released = true
        view.show(nil)
    }

    /// Dove non si decora: la striscia della barra di stato e dei comandi in alto, la riga del titolo, la barra delle schede in basso.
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
                band.shadowRadius = 12   // sfuma piano: una macchia netta sembrerebbe un riquadro
                band.shadowOffset = .zero
                band.cornerRadius = 12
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
        registerForTraitChanges([UITraitPreferredContentSizeCategory.self]) { (view: CalmBandView, _: UITraitCollection) in
            // Le scritte prendono la misura nuova in questa disposizione: la zona si rifà dopo di loro.
            DispatchQueue.main.async { [weak view] in view?.setNeedsLayout() }
        }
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
            band.frame = convert(used, from: view).insetBy(dx: -8, dy: -4)
            band.backgroundColor = color
            band.shadowColor = color
            // La sfumatura comincia più in fuori del bordo: un'ombra grande quanto la zona sul bordo varrebbe la metà, e sopra le nebbie
            // dell'Ambra si vedrebbe un rettangolo coi lati netti, che somiglia a un tasto.
            let spread = band.bounds.insetBy(dx: -20, dy: -16)
            band.shadowPath = CGPath(roundedRect: spread, cornerWidth: 20, cornerHeight: min(20, spread.height / 2), transform: nil)
        }
        // Sotto l'intestazione comincia il riquadro opaco delle righe, e la tabella disegna le intestazioni SOPRA le righe: la zona, ombra
        // compresa, si ferma lì. Sopra e ai lati resta larga.
        let limit = layer.mask ?? CALayer()
        limit.backgroundColor = UIColor.black.cgColor
        limit.frame = CGRect(x: -60, y: -60, width: bounds.width + 120, height: bounds.height + 60)
        layer.mask = limit
        // Senza decorazioni non serve: il fondo è già quello.
        isHidden = traitCollection.scaboAppearance.decorations == .none
        CATransaction.commit()
    }
}
