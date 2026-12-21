//
//  DecorationLayer.swift
//  ScaboAtmosphere — i livelli di una decorazione e il suo RESPIRO.
//
//  Il respiro tocca solo la luminosità di ciò che è già disegnato (decisione 48): una luce lenta che percorre la catena, un pezzo
//  dopo l'altro; il fondo e gli aloni respirano appena, più lenti ancora. Ogni atmosfera ha i suoi tempi (`DecorationBreath`). Niente
//  compare, niente sparisce, niente lampeggia: il giro più corto dura undici secondi, quindi ogni livello cambia verso una volta ogni
//  cinque secondi e mezzo, contro i tre lampi al secondo di WCAG 2.3.1. Lo fa il motore grafico del sistema: il filo principale non
//  lavora, e la frequenza chiesta è bassa, perché un cambio così lento non ne ha bisogno.
//
//  Fermare non è spegnere: il tempo dei livelli si ferma dov'è e poi riparte da lì, senza scatti.
//

import Foundation
import QuartzCore
import ScaboCore

/// I tempi del respiro di un'atmosfera. Pubblici per le prove e per il referto.
public struct DecorationBreath: Equatable, Sendable {
    /// Un movimento: quanto dura un giro, quanto ritardo c'è fra un pezzo e il seguente, e fra quali luminosità.
    public struct Swing: Equatable, Sendable {
        public let period: CFTimeInterval
        public let step: CFTimeInterval
        public let range: ClosedRange<Float>
    }
    /// La luce che percorre la catena (i fulmini, i nastri).
    public let light: Swing
    /// I veli d'aurora: si accendono uno dopo l'altro, come se la luce si spostasse.
    public let curtain: Swing
    /// Il fondo minuto: le scintille, i reticoli.
    public let field: Swing
    /// Gli aloni e le nebbie.
    public let aura: Swing

    public static func of(_ atmosphere: Atmosphere) -> DecorationBreath {
        switch atmosphere {
        case .elettrico:
            return DecorationBreath(light: Swing(period: 11, step: 0.62, range: 0.28...1), curtain: Swing(period: 21, step: 2.6, range: 0.5...1),
                                    field: Swing(period: 17, step: 0, range: 0.74...1), aura: Swing(period: 23, step: 0, range: 0.7...1))
        case .ambra:
            // Più lenta dell'Elettrico: qui la luce sono aurore e riflessi su un nastro, non scariche.
            return DecorationBreath(light: Swing(period: 16, step: 0.95, range: 0.24...1), curtain: Swing(period: 21, step: 3.4, range: 0.4...1),
                                    field: Swing(period: 19, step: 0, range: 0.76...1), aura: Swing(period: 27, step: 0, range: 0.66...1))
        case .acido:
            // La più lenta delle tre, e quasi solo di luminosità: il riflesso passa da una lama all'altra, i raggi e i fumi si accendono piano,
            // e il resto appena respira (decisione 48: animazioni lente e delicate).
            return DecorationBreath(light: Swing(period: 20, step: 1.3, range: 0.32...1), curtain: Swing(period: 26, step: 4.4, range: 0.46...1),
                                    field: Swing(period: 23, step: 0, range: 0.82...1), aura: Swing(period: 31, step: 0, range: 0.72...1))
        }
    }

    /// La frequenza chiesta al sistema, in fotogrammi al secondo.
    public static let frameRate = CAFrameRateRange(minimum: 8, maximum: 30, preferred: 15)
}

public final class DecorationLayer: CALayer {
    private let auras = CALayer()
    /// Il colore della pagina sopra gli aloni, dove c'è una scritta o un comando: dietro alle scritte il fondo è uno solo e non respira.
    private let veils = CALayer()
    /// I veli d'aurora: sopra i colori della pagina, perché le loro zone calme sono già ritagliate nel disegno.
    private let curtains = CALayer()
    /// Ciò che passa sotto agli altri tratti, e la sua luce.
    private let unders = CALayer()
    private let underLights = CALayer()
    private let field = CALayer()
    private let arcs = CALayer()
    private let lights = CALayer()
    public private(set) var artwork: DecorationArtwork?
    /// Vero se il respiro è in corso in questo momento.
    public private(set) var isBreathing = false
    private var groups: [CALayer] { [auras, veils, curtains, unders, underLights, field, arcs, lights] }
    /// Dove va un pezzo: la parte ferma, e quella che respira.
    private func homes(_ role: DecorationPiece.Role) -> (rest: CALayer, light: CALayer) {
        switch role {
        case .field: return (field, lights)
        case .arc: return (arcs, lights)
        case .under: return (unders, underLights)
        case .curtain: return (curtains, curtains)
        }
    }
    private var tempo: DecorationBreath { .of(artwork?.request.atmosphere ?? DEFAULT_ATMOSPHERE) }

    public override init() {
        super.init()
        for group in groups {
            // Ogni pezzo prende da sé l'opacità del gruppo: niente composizione fuori schermo.
            group.allowsGroupOpacity = false
            addSublayer(group)
        }
        allowsGroupOpacity = false
    }

    public override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    public override func layoutSublayers() {
        super.layoutSublayers()
        for group in groups { group.frame = bounds }
    }

    /// Nessuna animazione implicita: un livello che cambia misura o contenuto lo fa subito.
    public override func action(forKey event: String) -> CAAction? { NSNull() }

    /// Mette le immagini nei livelli, al posto di quelle di prima. `nil` libera la memoria. Se un disegno ne sostituisce un altro (una
    /// finestra ridimensionata, un tema cambiato) il respiro continua da dov'è: la luminosità non salta.
    public func show(_ new: DecorationArtwork?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        // Un disegno che sta fermo per sua natura (discreto), o di un'altra atmosfera, che respira coi suoi tempi, comincia invece dal punto di
        // mezzo, non da dove si era fermato l'altro.
        let goesOn = artwork != nil && new?.request.level == .full && breathStart != nil && artwork?.request.atmosphere == new?.request.atmosphere
        if !goesOn {
            stopClock()
            isBreathing = false
            breathStart = nil
        }
        for group in groups {
            group.sublayers?.forEach { $0.removeFromSuperlayer() }
            if !goesOn { group.removeAllAnimations() }
            group.frame = bounds
        }
        artwork = new
        if let new {
            let scale = new.request.scale
            for piece in new.pieces {
                let home = homes(piece.role)
                if let rest = piece.rest { home.rest.addSublayer(tile(rest, piece.frame, scale)) }
                if let light = piece.light {
                    let isCurtain = piece.role == .curtain
                    let layer = tile(light, piece.frame, isCurtain ? 1 : scale)
                    layer.opacity = middle((isCurtain ? tempo.curtain : tempo.light).range)
                    layer.setValue(piece.order, forKey: Self.orderKey)
                    home.light.addSublayer(layer)
                }
            }
            for aura in new.auras { auras.addSublayer(gradient(aura, sparks: new.request.sparks)) }
            if !new.auras.isEmpty { for zone in new.request.veils { veils.addSublayer(veil(zone, page: new.request.page)) } }
            field.opacity = middle(tempo.field.range)
            auras.opacity = middle(tempo.aura.range)
            if goesOn, let breathStart { breathePieces(from: breathStart) }
        }
        CATransaction.commit()
        if !goesOn { restartClock() }
    }

    /// Fa respirare la decorazione, o la ferma dov'è. Si può chiamare quante volte si vuole con lo stesso valore.
    public func setBreathing(_ moves: Bool) {
        guard artwork != nil, moves != isBreathing else { return }
        isBreathing = moves
        guard moves else { stopClock(); return }
        restartClock()
        guard breathStart == nil else { return }   // era solo fermo: riprende da dov'era
        let now = convertTime(CACurrentMediaTime(), from: nil)
        breathStart = now
        field.add(breath(tempo.field, begin: now), forKey: Self.breathKey)
        auras.add(breath(tempo.aura, begin: now), forKey: Self.breathKey)
        breathePieces(from: now)
    }

    /// La luce parte dal primo pezzo e arriva agli altri uno dopo l'altro; chi aspetta resta com'è.
    private func breathePieces(from start: CFTimeInterval) {
        for (group, swing) in [(lights, tempo.light), (underLights, tempo.light), (curtains, tempo.curtain)] {
            for layer in group.sublayers ?? [] {
                let order = layer.value(forKey: Self.orderKey) as? Int ?? 0
                layer.add(breath(swing, begin: start + Double(order) * swing.step), forKey: Self.breathKey)
            }
        }
    }

    // MARK: - Il tempo

    /// Quando è cominciato il respiro di adesso, nel tempo di questo livello (che si ferma con lui). `nil` se non è mai cominciato.
    private var breathStart: CFTimeInterval?

    private static let breathKey = "scabo.respiro"
    private static let orderKey = "scabo.ordine"

    private func stopClock() {
        guard speed != 0 else { return }
        let paused = convertTime(CACurrentMediaTime(), from: nil)
        speed = 0
        timeOffset = paused
    }

    private func restartClock() {
        guard speed == 0 else { return }
        let paused = timeOffset
        speed = 1
        timeOffset = 0
        beginTime = 0
        beginTime = convertTime(CACurrentMediaTime(), from: nil) - paused
    }

    /// Un giro: dal punto di mezzo al massimo, di nuovo al mezzo, al minimo e al mezzo. Comincia e finisce dov'è la decorazione
    /// ferma, così non c'è mai uno scatto.
    private func breath(_ swing: DecorationBreath.Swing, begin: CFTimeInterval) -> CAAnimation {
        let a = CAKeyframeAnimation(keyPath: "opacity")
        let mid = middle(swing.range)
        a.values = [mid, swing.range.upperBound, mid, swing.range.lowerBound, mid]
        a.keyTimes = [0, 0.25, 0.5, 0.75, 1]
        a.timingFunctions = [.easeOut, .easeIn, .easeOut, .easeIn].map { CAMediaTimingFunction(name: $0) }
        a.duration = swing.period
        a.repeatCount = .infinity
        a.beginTime = begin
        a.isRemovedOnCompletion = false
        a.preferredFrameRateRange = DecorationBreath.frameRate
        return a
    }

    private func middle(_ r: ClosedRange<Float>) -> Float { (r.lowerBound + r.upperBound) / 2 }

    // MARK: - I livelli

    private func tile(_ image: CGImage, _ frame: CGRect, _ scale: CGFloat) -> CALayer {
        let layer = StillLayer()
        layer.frame = frame
        layer.contents = image
        layer.contentsScale = scale
        layer.contentsGravity = .resize
        return layer
    }

    private func veil(_ zone: CGRect, page: String) -> CALayer {
        let layer = StillLayer()
        layer.frame = zone
        let color = DecorationArtwork.color(page)
        layer.backgroundColor = color
        layer.shadowColor = color
        layer.shadowOpacity = 1
        // L'alone si spegne piano verso la scritta. La sfumatura comincia più in fuori del bordo: un'ombra grande quanto la zona sul bordo
        // varrebbe la metà, e lì si vedrebbe un gradino.
        layer.shadowRadius = 18
        layer.shadowOffset = .zero
        layer.shadowPath = CGPath(rect: layer.bounds.insetBy(dx: -28, dy: -28), transform: nil)
        return layer
    }

    private func gradient(_ aura: DecorationAura, sparks: [String]) -> CALayer {
        let layer = StillGradientLayer()
        layer.type = .radial
        let wide = aura.radius * aura.stretch
        layer.frame = CGRect(x: aura.center.x - wide, y: aura.center.y - aura.radius, width: wide * 2, height: aura.radius * 2)
        layer.startPoint = CGPoint(x: 0.5, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 1)
        let color = DecorationArtwork.color(sparks[min(aura.tone, sparks.count - 1)])
        layer.colors = Self.auraStops.map { color.copy(alpha: aura.alpha * $0.1) as Any }
        layer.locations = Self.auraStops.map { NSNumber(value: Double($0.0)) }
        return layer
    }

    /// Come si spegne un alone dal centro al bordo: (posizione, quanta della sua opacità).
    nonisolated static let auraStops: [(CGFloat, CGFloat)] = [(0, 1), (0.25, 0.62), (0.5, 0.28), (0.75, 0.08), (1, 0)]
}

/// Livelli senza animazioni implicite.
private final class StillLayer: CALayer {
    override func action(forKey event: String) -> CAAction? { NSNull() }
}

private final class StillGradientLayer: CAGradientLayer {
    override func action(forKey event: String) -> CAAction? { NSNull() }
}

/// La lastra di un tasto pieno: il colore dell'atmosfera, con l'angolo in alto all'inizio che sfuma verso il tono più chiaro.
public final class PlateLayer: CAGradientLayer {
    public override init() {
        super.init()
        startPoint = CGPoint(x: 0, y: 0)
        endPoint = CGPoint(x: 1, y: 1)
        locations = [0, 0.22, 0.6, 1]
    }

    public override init(layer: Any) { super.init(layer: layer) }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    public override func action(forKey event: String) -> CAAction? { NSNull() }

    /// `fill` e `highlight` in hex. `overGlass`: dietro c'è il vetro, e la lastra ne lascia passare un poco; altrimenti copre del
    /// tutto, e il colore è quello della tavolozza. Lo spegnimento (tasto premuto, tasto non disponibile) lo decide chi chiama, coi
    /// colori.
    public func configure(fill: String, highlight: String, plate: ButtonPlate, overGlass: Bool) {
        let corner = WCAGContrast.mix(fill, highlight, plate.highlight)
        let soft = WCAGContrast.mix(fill, highlight, plate.highlight * 0.45)
        colors = [corner, soft, fill, fill].map { DecorationArtwork.color($0).copy(alpha: overGlass ? plate.opacity : 1) as Any }
    }
}
