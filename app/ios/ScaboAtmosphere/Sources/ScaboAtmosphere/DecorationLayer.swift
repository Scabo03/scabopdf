//
//  DecorationLayer.swift
//  ScaboAtmosphere — i livelli di una decorazione e il suo RESPIRO.
//
//  Il respiro tocca solo la luminosità di ciò che è già disegnato (decisione 48): una luce lenta che percorre la catena, un pezzo
//  dopo l'altro; il campo di scintille e gli aloni respirano appena, più lenti ancora. Niente compare, niente sparisce, niente
//  lampeggia: il giro più corto dura undici secondi, quindi ogni punto cambia verso meno di una volta ogni cinque secondi, contro
//  i tre lampi al secondo di WCAG 2.3.1. Lo fa il motore grafico del sistema: il filo principale non lavora, e la frequenza
//  chiesta è bassa, perché un cambio così lento non ne ha bisogno.
//
//  Fermare non è spegnere: il tempo dei livelli si ferma dov'è e poi riparte da lì, senza scatti.
//

import Foundation
import QuartzCore
import ScaboCore

/// I tempi del respiro dell'Elettrico. Pubblici per le prove e per il referto.
public enum ElectricBreath {
    /// Il giro della luce che percorre la catena, e quanto ritardo c'è fra un pezzo e il seguente.
    public static let lightPeriod: CFTimeInterval = 11
    public static let lightStep: CFTimeInterval = 0.62
    public static let lightRange: ClosedRange<Float> = 0.28...1
    /// Il campo di scintille.
    public static let fieldPeriod: CFTimeInterval = 17
    public static let fieldRange: ClosedRange<Float> = 0.74...1
    /// Gli aloni.
    public static let auraPeriod: CFTimeInterval = 23
    public static let auraRange: ClosedRange<Float> = 0.7...1
    /// La frequenza chiesta al sistema, in fotogrammi al secondo.
    public static let frameRate = CAFrameRateRange(minimum: 8, maximum: 30, preferred: 15)
}

public final class DecorationLayer: CALayer {
    private let auras = CALayer()
    private let field = CALayer()
    private let arcs = CALayer()
    private let lights = CALayer()
    public private(set) var artwork: DecorationArtwork?
    /// Vero se il respiro è in corso in questo momento.
    public private(set) var isBreathing = false

    public override init() {
        super.init()
        for group in [auras, field, arcs, lights] {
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
        for group in [auras, field, arcs, lights] { group.frame = bounds }
    }

    /// Nessuna animazione implicita: un livello che cambia misura o contenuto lo fa subito.
    public override func action(forKey event: String) -> CAAction? { NSNull() }

    /// Mette le immagini nei livelli, al posto di quelle di prima. `nil` libera la memoria.
    public func show(_ new: DecorationArtwork?) {
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        stopClock()
        for group in [auras, field, arcs, lights] {
            group.sublayers?.forEach { $0.removeFromSuperlayer() }
            group.removeAllAnimations()
            group.frame = bounds
        }
        isBreathing = false
        artwork = new
        if let new {
            let scale = new.request.scale
            for piece in new.pieces {
                if let rest = piece.rest { (piece.role == .field ? field : arcs).addSublayer(tile(rest, piece.frame, scale)) }
                if let light = piece.light {
                    let layer = tile(light, piece.frame, scale)
                    layer.opacity = middle(ElectricBreath.lightRange)
                    layer.setValue(piece.order, forKey: Self.orderKey)
                    lights.addSublayer(layer)
                }
            }
            for aura in new.auras { auras.addSublayer(gradient(aura, sparks: new.request.sparks)) }
            field.opacity = middle(ElectricBreath.fieldRange)
            auras.opacity = middle(ElectricBreath.auraRange)
        }
        CATransaction.commit()
        restartClock()
    }

    /// Fa respirare la decorazione, o la ferma dov'è. Si può chiamare quante volte si vuole con lo stesso valore.
    public func setBreathing(_ moves: Bool) {
        guard artwork != nil, moves != isBreathing else { return }
        isBreathing = moves
        guard moves else { stopClock(); return }
        if field.animation(forKey: Self.breathKey) == nil {
            restartClock()
            let now = convertTime(CACurrentMediaTime(), from: nil)
            field.add(breath(ElectricBreath.fieldRange, period: ElectricBreath.fieldPeriod, begin: now), forKey: Self.breathKey)
            auras.add(breath(ElectricBreath.auraRange, period: ElectricBreath.auraPeriod, begin: now), forKey: Self.breathKey)
            for layer in lights.sublayers ?? [] {
                // La luce parte dal primo pezzo e arriva agli altri uno dopo l'altro; chi aspetta resta com'è.
                let order = layer.value(forKey: Self.orderKey) as? Int ?? 0
                layer.add(breath(ElectricBreath.lightRange, period: ElectricBreath.lightPeriod,
                                 begin: now + Double(order) * ElectricBreath.lightStep), forKey: Self.breathKey)
            }
        } else {
            restartClock()
        }
    }

    // MARK: - Il tempo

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
    private func breath(_ range: ClosedRange<Float>, period: CFTimeInterval, begin: CFTimeInterval) -> CAAnimation {
        let a = CAKeyframeAnimation(keyPath: "opacity")
        let mid = middle(range)
        a.values = [mid, range.upperBound, mid, range.lowerBound, mid]
        a.keyTimes = [0, 0.25, 0.5, 0.75, 1]
        a.timingFunctions = [.easeOut, .easeIn, .easeOut, .easeIn].map { CAMediaTimingFunction(name: $0) }
        a.duration = period
        a.repeatCount = .infinity
        a.beginTime = begin
        a.isRemovedOnCompletion = false
        a.preferredFrameRateRange = ElectricBreath.frameRate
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

    private func gradient(_ aura: DecorationAura, sparks: [String]) -> CALayer {
        let layer = StillGradientLayer()
        layer.type = .radial
        layer.frame = CGRect(x: aura.center.x - aura.radius, y: aura.center.y - aura.radius, width: aura.radius * 2, height: aura.radius * 2)
        layer.startPoint = CGPoint(x: 0.5, y: 0.5)
        layer.endPoint = CGPoint(x: 1, y: 1)
        let color = DecorationArtwork.color(sparks[min(aura.tone, sparks.count - 1)])
        layer.colors = [1, 0.62, 0.28, 0.08, 0].map { color.copy(alpha: aura.alpha * $0) as Any }
        layer.locations = [0, 0.25, 0.5, 0.75, 1]
        return layer
    }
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
