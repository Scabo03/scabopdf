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
    /// Il punto più basso raggiunto dalla barra in alto con la lista in cima (col titolo grande aperto), per il fondo sobrio, con la larghezza in
    /// cui è stato misurato; `stale` dopo un cambio di larghezza, finché la lista non torna in cima.
    private var tallestBar: (width: CGFloat, bottom: CGFloat, stale: Bool) = (0, 0, false)
    /// Segue la lista tirata giù oltre la cima, sotto un titolo grande.
    private var pullObservation: NSKeyValueObservation?
    /// Le schermate che non sono la Home (terza tappa dell'overhaul, 22 dicembre 2026): il fondo è al più discreto, fermo e sobrio, anche
    /// quando la persona ha scelto le decorazioni piene; con «Nessuna» resta nessuna.
    private let sober: Bool
    /// Zone calme che conosce solo la schermata (la barra di ricerca, i filtri sopra la tabella), nelle coordinate della sua vista.
    var extraCalm: (() -> [CGRect])?

    init(owner: UIViewController, behind scroll: UIScrollView, sober: Bool = false) {
        self.owner = owner
        self.scroll = scroll
        self.sober = sober
        scroll.backgroundColor = .clear
        // Sul fondo sobrio le intestazioni e i piè di sezione stanno sulla pagina, non su un riquadro: hanno la loro zona calma.
        if sober { (scroll as? ScaboTableView)?.calmsSectionTexts = true }
        // UIKit cerca la vista che scorre sotto le barre (il fondo della barra in alto, il titolo grande che si richiude, la barra delle schede)
        // nella vista radice o nella sua prima sottovista, e da qui la prima sottovista è il fondo: se prima era la tabella, glielo si dice, e
        // tutto torna com'era (seconda passata di revisione). Dove prima c'era un'altra vista (la barra di ricerca, il filtro dei tag) UIKit non
        // seguiva la tabella, e non la segue nemmeno ora (terza passata). La Home, che ha il fondo dalla prima tappa, resta com'è.
        let tableWasFirst = owner.view.subviews.first === scroll
        view.translatesAutoresizingMaskIntoConstraints = false
        owner.view.insertSubview(view, at: 0)
        if sober, tableWasFirst { owner.setContentScrollView(scroll) }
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
        if sober {
            pullObservation = scroll.observe(\.contentOffset) { [weak self] _, _ in
                MainActor.assumeIsolated { self?.followPull() }
            }
        }
    }

    /// Quando la lista si tira giù oltre la cima, il titolo grande scende con la barra stirata, sotto la zona calma misurata a riposo. Il
    /// disegno resta fermo, senza rifarsi: una maschera ne nasconde la parte sopra il titolo spostato, con lo stesso margine sfumato, e se
    /// ne va quando la lista torna (quinta passata di revisione). Solo dove la barra si misura col titolo grande.
    private func followPull() {
        let pull = scroll.map { -($0.contentOffset.y + $0.adjustedContentInset.top) } ?? 0
        guard tallestBar.bottom > 0, pull > 0.5, view.bounds.height > 0 else {
            if view.layer.mask != nil { view.layer.mask = nil }
            return
        }
        let mask = (view.layer.mask as? CAGradientLayer) ?? CAGradientLayer()
        // Sotto la barra spostata, il margine delle zone calme e poi la sfumatura.
        let edge = tallestBar.bottom + pull + DecorationRequest.calmMargin, fade: CGFloat = 24, height = view.bounds.height
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        mask.frame = view.bounds
        mask.colors = [UIColor.clear.cgColor, UIColor.clear.cgColor, UIColor.black.cgColor]
        mask.locations = [0, NSNumber(value: Double(min(1, edge / height))), NSNumber(value: Double(min(1, (edge + fade) / height)))]
        view.layer.mask = mask
        CATransaction.commit()
    }

    /// Dove comincia il disegno mentre la lista è tirata giù (nessuna maschera: dall'alto). Per le prove.
    var visibleFromY: CGFloat {
        guard let mask = view.layer.mask as? CAGradientLayer, let start = mask.locations?[1] else { return 0 }
        return CGFloat(truncating: start) * view.bounds.height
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
        var request = DecorationRequest(
            place: .backdrop(sideMargin: max(8, scroll?.layoutMargins.left ?? 16)), size: owner.view.bounds.size, calm: calmZones(),
            appearance: owner.traitCollection.scaboAppearance, scale: owner.traitCollection.displayScale)
        if sober, request.level == .full { request.level = .discrete }
        view.show(request)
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
            var bottom = bar.isHidden ? space.safeAreaInsets.top : bar.convert(bar.bounds, to: space).maxY
            // Sul fondo sobrio, dove il titolo grande c'è davvero (il primo avvio; nelle pile delle schede è spento), la zona della barra resta
            // la più alta vista a riposo: scorrendo il titolo si richiude e la barra si abbassa, e il disegno, che deve stare fermo, salterebbe
            // in su (terza passata di revisione). Non conta la barra stirata quando la lista si tira giù oltre la cima, e a ogni rotazione si
            // rimisura (quarta passata).
            // La misura si prende solo con la lista in cima, dove il titolo è aperto; dopo un cambio di larghezza (rotazione, Split View) si
            // tiene la misura vecchia finché la lista non torna in cima (quinta passata).
            if sober, !bar.isHidden, bar.prefersLargeTitles, owner.navigationItem.largeTitleDisplayMode != .never {
                if tallestBar.width != space.bounds.width { tallestBar.width = space.bounds.width; tallestBar.stale = true }
                let atTop = scroll.map { abs($0.contentOffset.y + $0.adjustedContentInset.top) <= 0.5 } ?? true
                if atTop {
                    tallestBar.bottom = tallestBar.stale ? bottom : max(tallestBar.bottom, bottom)
                    tallestBar.stale = false
                }
                if tallestBar.bottom > 0 { bottom = tallestBar.bottom }
            }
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
        // Le scritte che stanno sul fondo senza riquadro («Nessun tag», il filtro dei tag, la barra di ricerca) le dice la schermata.
        return zones + (extraCalm?() ?? [])
    }
}

/// Una schermata fatta di un elenco solo, col fondo sobrio dietro. Un `UITableViewController` non può averlo: la sua vista è la tabella stessa,
/// e quello che le si mette dentro scorre con le righe. Chi la eredita riempie l'elenco.
class SoberListViewController: UIViewController {
    let tableView: UITableView = ScaboTableView(frame: .zero, style: .insetGrouped)
    /// Visibile alle prove, come quello della Home.
    private(set) var backdrop: ScreenBackdrop!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .scaboPage
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        backdrop = ScreenBackdrop(owner: self, behind: tableView, sober: true)
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        backdrop.update()
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        backdrop.screenIsVisible(true)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        backdrop.screenIsVisible(false)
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
                band.shadowRadius = 5
                band.shadowOffset = .zero
                band.cornerRadius = 4
                layer.addSublayer(band)
                return band
            }
            setNeedsLayout()
        }
    }
    private var bands: [CALayer] = []
    /// Vero per un piè di sezione: le righe stanno sopra la scritta, e la zona sfuma verso l'alto invece che verso il basso.
    var rowsAbove = false { didSet { if rowsAbove != oldValue { setNeedsLayout() } } }
    /// Le scritte e le cornici per cui la zona è stata fatta (`ScaboTableView`): se cambiano, si rifà.
    var signature = ""
    /// Dove sta la parte piena di ogni zona, nelle coordinate della vista (per le prove).
    var zones: [CGRect] { bands.map(\.frame) }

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
        var lowest: CGFloat = 0, highest = CGFloat.greatestFiniteMagnitude
        for (band, view) in zip(bands, around) {
            // Di un'etichetta conta la scritta, non la cornice, che può essere larga quanto la riga.
            let used = (view as? UILabel).map { $0.textRect(forBounds: $0.bounds, limitedToNumberOfLines: 0) } ?? view.bounds
            // La parte piena è stretta intorno alla scritta; il resto è un'ombra, che sul bordo della parte piena vale già nove decimi. Più
            // netta sembrerebbe un tasto, sopra le nebbie dell'Ambra; più larga spegnerebbe l'elica del margine e scurirebbe la riga di sopra.
            band.frame = convert(used, from: view).insetBy(dx: -2, dy: -1)
            band.backgroundColor = color
            band.shadowColor = color
            let spread = band.bounds.insetBy(dx: -6, dy: -5), round = min(spread.width, spread.height) / 2
            band.shadowPath = CGPath(roundedRect: spread, cornerWidth: round, cornerHeight: round, transform: nil)
            lowest = max(lowest, band.frame.maxY)
            highest = min(highest, band.frame.minY)
        }
        // Sotto l'intestazione comincia il riquadro opaco delle righe, e la tabella disegna le intestazioni SOPRA le righe: la zona finisce
        // lì, e ci arriva sfumando, perché negli angoli tondi del riquadro il fondo si vede. Sopra e ai lati resta larga. Un piè di sezione
        // ha le righe sopra: lo stesso, rovesciato (terza tappa: i piè delle schermate sobrie).
        let limit = layer.mask as? CAGradientLayer ?? CAGradientLayer()
        if rowsAbove {
            limit.frame = CGRect(x: -60, y: 0, width: bounds.width + 120, height: bounds.height + 60)
            limit.colors = [UIColor.clear.cgColor, UIColor.black.cgColor, UIColor.black.cgColor]
            limit.locations = [0, NSNumber(value: min(1, max(0, highest == .greatestFiniteMagnitude ? 0 : highest) / max(1, limit.frame.height))), 1]
        } else {
            limit.frame = CGRect(x: -60, y: -60, width: bounds.width + 120, height: bounds.height + 60)
            limit.colors = [UIColor.black.cgColor, UIColor.black.cgColor, UIColor.clear.cgColor]
            limit.locations = [0, NSNumber(value: min(1, (lowest + 60) / max(1, limit.frame.height))), 1]
        }
        layer.mask = limit
        // Senza decorazioni non serve: il fondo è già quello.
        isHidden = traitCollection.scaboAppearance.decorations == .none
        CATransaction.commit()
    }
}
