//
//  DecorationTests.swift
//  ScaboAtmosphereTests — la scena e la resa dell'Elettrico, senza simulatore: le zone calme restano vuote, i livelli si distinguono,
//  la memoria è poca, il respiro è lento, la vista non esiste per l'accessibilità (decisione 48).
//  Con `SCABO_FOTO_DECORAZIONI=<cartella>` scrive anche le fotografie della scena su ogni famiglia di sfondo.
//

import CoreGraphics
import Foundation
import ImageIO
import QuartzCore
import ScaboCore
import UniformTypeIdentifiers
import XCTest
@testable import ScaboAtmosphere

@MainActor
final class DecorationTests: XCTestCase {

    private func appearance(_ family: PaletteFamily = .night, level: DecorationLevel = .full, reduceTransparency: Bool = false) -> ResolvedAppearance {
        let traits = SystemAppearanceTraits(isDark: family.isDark, reduceTransparency: reduceTransparency)
        let (source, preset): (AppearanceSource, ReadingPreset) = switch family {
        case .night: (.appTheme, .standard)
        case .black: (.appTheme, .ipovisione)
        case .mist: (.followSystem, .standard)
        case .cream: (.appTheme, .comfort)
        case .calm: (.appTheme, .calma)
        }
        return resolveAppearance(source: source, preset: preset, accent: .standard,
                                 axes: AppearanceAxes(decorations: level, buttons: .filled, brightness: .balanced), traits: traits)
    }

    /// L'iPad Air in orizzontale, con le zone calme di una Home vera: barra di stato, barra in alto, titolo.
    private let iPad = CGSize(width: 1180, height: 820)
    private let iPadCalm = [CGRect(x: 0, y: 0, width: 1180, height: 80), CGRect(x: 20, y: 84, width: 180, height: 44)]

    private func request(_ a: ResolvedAppearance, size: CGSize? = nil, calm: [CGRect]? = nil, place: DecorationPlace = .backdrop(sideMargin: 20)) -> DecorationRequest {
        DecorationRequest(place: place, size: size ?? iPad, calm: calm ?? iPadCalm, appearance: a, scale: 2)
    }

    // MARK: - Le zone calme

    /// Nemmeno un punto disegnato sotto le scritte e i comandi, né nel margine intorno: si guardano i pixel di ogni immagine.
    func test_zoneCalme_nemmenoUnPuntoDisegnato() throws {
        for level in [DecorationLevel.full, .discrete] {
            let calm = iPadCalm + [CGRect(x: 400, y: 560, width: 300, height: 90), CGRect(x: 1120, y: 300, width: 44, height: 44)]
            let art = DecorationArtwork.make(request(appearance(level: level), calm: calm))
            XCTAssertFalse(art.pieces.isEmpty)
            let quiet = calm.map { $0.insetBy(dx: -DecorationRequest.calmMargin, dy: -DecorationRequest.calmMargin) }
            for piece in art.pieces {
                for image in [piece.rest, piece.light].compactMap({ $0 }) {
                    for zone in quiet where zone.intersects(piece.frame) {
                        XCTAssertEqual(try maximumAlpha(of: image, in: zone.intersection(piece.frame), frame: piece.frame), 0, "\(level) \(zone)")
                    }
                }
            }
        }
    }

    /// Sopra gli aloni, in ogni zona calma, sta il colore della pagina: dietro a una scritta il fondo è uno solo, e non respira.
    func test_zoneCalme_coperteSopraGliAloni() {
        for calm in [iPadCalm, [CGRect(x: 0, y: 0, width: 393, height: 103), CGRect(x: 16, y: 107, width: 361, height: 41), CGRect(x: 0, y: 769, width: 393, height: 83)]] {
            let size = calm == iPadCalm ? iPad : CGSize(width: 393, height: 852)
            let r = request(appearance(level: .full), size: size, calm: calm)
            for zone in calm.map({ $0.insetBy(dx: -DecorationRequest.calmMargin, dy: -DecorationRequest.calmMargin) }) {
                XCTAssertTrue(r.veils.contains { $0.contains(zone.intersection(CGRect(origin: .zero, size: size))) }, "\(zone)")
            }
        }
        // I comandi in alto e la riga del titolo, larghi e vicini, diventano una zona sola.
        let phone = request(appearance(level: .full), size: CGSize(width: 393, height: 852),
                            calm: [CGRect(x: 0, y: 0, width: 393, height: 103), CGRect(x: 16, y: 107, width: 361, height: 41)])
        XCTAssertEqual(phone.veils.count, 1)
    }

    /// Dove non c'è una zona calma l'alone resta tenue: anche senza il colore della pagina sopra, il testo avrebbe il suo contrasto.
    func test_aloni_nonSpostanoIlContrastoDelTesto() {
        for family in PaletteFamily.allCases {
            let a = appearance(family)
            for aura in request(a).drawing().auras {
                let seen = WCAGContrast.mix(a.palette.page, a.palette.sparks[aura.tone], Double(aura.alpha))
                XCTAssertGreaterThanOrEqual(WCAGContrast.ratio(a.palette.text, seen), 4.5, "\(family) tono \(aura.tone)")
            }
        }
    }

    // MARK: - I livelli

    func test_livelli_pienoDiscretoNessuno() {
        func ink(_ level: DecorationLevel) -> Int {
            request(appearance(level: level)).drawing().pieces.reduce(0) { $0 + elements($1.rest) + elements($1.light) }
        }
        let full = ink(.full), discrete = ink(.discrete)
        XCTAssertGreaterThan(full, 15_000, "tantissimi frammenti piccolissimi")
        XCTAssertGreaterThan(discrete, 500)
        XCTAssertLessThan(discrete, full / 4, "il livello discreto è molto più sobrio")
        XCTAssertEqual(ink(.none), 0)
        XCTAssertTrue(DecorationArtwork.make(request(appearance(level: .none))).isEmpty)
    }

    /// I frammenti sono piccolissimi: pochi punti l'uno.
    func test_frammenti_piccolissimi() {
        for piece in request(appearance()).drawing().pieces where piece.role == .field {
            for s in piece.rest {
                XCTAssertLessThanOrEqual(s.width, 1.2)
                var start = CGPoint.zero, longest: CGFloat = 0
                s.path.applyWithBlock { e in
                    if e.pointee.type == .moveToPoint { start = e.pointee.points[0] }
                    else { longest = max(longest, hypot(e.pointee.points[0].x - start.x, e.pointee.points[0].y - start.y)) }
                }
                XCTAssertLessThanOrEqual(longest, 20, "il più lungo è un filamento di quattro passi")
            }
        }
    }

    /// Riduci trasparenza: restano i tratti, spariscono i veli.
    func test_riduciTrasparenza_nienteAloni() {
        let d = request(appearance(reduceTransparency: true)).drawing()
        XCTAssertTrue(d.auras.isEmpty)
        XCTAssertTrue(d.pieces.allSatisfy { ($0.rest + $0.light).allSatisfy { $0.width < 2 } })
    }

    func test_stessaRichiesta_stessaScena() {
        func print_(_ d: DecorationDrawing) -> [String] { d.pieces.map { "\($0.frame) \($0.order) \($0.rest.map(\.path.boundingBoxOfPath))" } }
        XCTAssertEqual(print_(request(appearance()).drawing()), print_(request(appearance()).drawing()))
    }

    /// Schermate piccole, strette, col margine di un iPhone, e la riga fra due sezioni: nessuna misura rompe la scena.
    func test_ogniMisura() {
        for size in [CGSize(width: 393, height: 852), CGSize(width: 852, height: 393), CGSize(width: 320, height: 480), CGSize(width: 1366, height: 1024),
                     CGSize(width: 41, height: 9), .zero] {
            for level in DecorationLevel.allCases {
                let art = DecorationArtwork.make(request(appearance(level: level), size: size, calm: [CGRect(x: 0, y: 0, width: size.width, height: 60)],
                                                         place: .backdrop(sideMargin: 16)))
                let canvas = CGRect(origin: .zero, size: size).insetBy(dx: -1, dy: -1)
                XCTAssertTrue(art.pieces.allSatisfy { canvas.contains($0.frame) }, "\(size)")
            }
        }
        XCTAssertFalse(DecorationArtwork.make(request(appearance(), size: CGSize(width: 1140, height: 26), calm: [], place: .divider)).pieces.isEmpty)
    }

    // MARK: - Il costo

    /// La schermata intera dell'iPad di prova costa una ventina di megabyte e si disegna in fretta.
    func test_costo_memoriaETempo() {
        let r = request(appearance())
        let start = CACurrentMediaTime()
        let art = DecorationArtwork.make(r)
        let ms = (CACurrentMediaTime() - start) * 1000
        print("RISULTATO costo_decorazione {\"megabyte\": \(Double(art.byteCount) / 1_048_576), \"millisecondi\": \(ms), \"pezzi\": \(art.pieces.count)}")
        XCTAssertLessThan(art.byteCount, 30 * 1_048_576)
    }

    // MARK: - Il respiro

    /// Ben sotto i tre lampi al secondo di WCAG 2.3.1, e mai spento del tutto.
    func test_respiro_lentoEMaiSpento() {
        for (period, range) in [(ElectricBreath.lightPeriod, ElectricBreath.lightRange), (ElectricBreath.fieldPeriod, ElectricBreath.fieldRange),
                                (ElectricBreath.auraPeriod, ElectricBreath.auraRange)] {
            XCTAssertGreaterThanOrEqual(period, 10, "al più un giro ogni dieci secondi, cioè un cambio di verso ogni cinque")
            XCTAssertGreaterThan(range.lowerBound, 0.2, "niente sparisce")
        }
    }

    func test_respiro_siFermaERiparte() {
        let layer = DecorationLayer()
        layer.frame = CGRect(origin: .zero, size: iPad)
        layer.setBreathing(true)
        XCTAssertFalse(layer.isBreathing, "senza disegno non respira niente")
        layer.show(DecorationArtwork.make(request(appearance())))
        layer.setBreathing(true)
        XCTAssertTrue(layer.isBreathing)
        XCTAssertEqual(layer.speed, 1)
        layer.setBreathing(false)
        XCTAssertEqual(layer.speed, 0, "fermo dov'è")
        layer.setBreathing(true)
        XCTAssertEqual(layer.speed, 1)
        layer.show(nil)
        XCTAssertFalse(layer.isBreathing)
        XCTAssertNil(layer.artwork, "la memoria si libera")
    }

    /// Un disegno che ne sostituisce un altro non fa ripartire il respiro da capo, né quando si muove né quando è fermo.
    func test_respiro_continuaColDisegnoNuovo() throws {
        let key = "scabo.respiro"
        func starts(_ layer: DecorationLayer) -> [CFTimeInterval] {
            (layer.sublayers ?? []).flatMap { [$0] + ($0.sublayers ?? []) }.compactMap { $0.animation(forKey: key)?.beginTime }.sorted()
        }
        let layer = DecorationLayer()
        layer.frame = CGRect(origin: .zero, size: iPad)
        layer.show(DecorationArtwork.make(request(appearance())))
        layer.setBreathing(true)
        let before = starts(layer)
        XCTAssertGreaterThan(before.count, 3)
        layer.show(DecorationArtwork.make(request(appearance(.mist))))
        XCTAssertTrue(layer.isBreathing)
        XCTAssertEqual(starts(layer).first, before.first)
        layer.setBreathing(false)
        layer.show(DecorationArtwork.make(request(appearance())))
        XCTAssertFalse(layer.isBreathing)
        XCTAssertEqual(layer.speed, 0, "era fermo e resta fermo")
        XCTAssertEqual(starts(layer), before)
        // Passando alle decorazioni discrete, che stanno ferme, non resta niente a metà di un respiro.
        layer.show(DecorationArtwork.make(request(appearance(level: .discrete))))
        XCTAssertEqual(starts(layer), [])
        XCTAssertEqual(layer.speed, 1)
    }

    /// Una finestra che si ridimensiona chiede una misura dopo l'altra: si disegna solo l'ultima (o quella già cominciata).
    func test_richiesteSuperate_nonSiDisegnano() {
        let view = DecorationView(frame: CGRect(origin: .zero, size: iPad))
        var drawn: [CGSize] = []
        let done = expectation(description: "l'ultima")
        view.onShown = { artwork in
            guard let size = artwork?.request.size else { return }
            drawn.append(size)
            if size.width == 700 { done.fulfill() }
        }
        for width in stride(from: CGFloat(600), through: 700, by: 10) { view.show(request(appearance(), size: CGSize(width: width, height: 900))) }
        wait(for: [done], timeout: 20)
        XCTAssertLessThanOrEqual(drawn.count, 2)
        XCTAssertEqual(drawn.last?.width, 700)
    }

    // MARK: - L'accessibilità

    func test_vista_nonEsistePerLAccessibilita() {
        let view = DecorationView(frame: CGRect(origin: .zero, size: iPad))
        view.showNow(request(appearance()))
        #if canImport(UIKit)
        XCTAssertFalse(view.isAccessibilityElement)
        XCTAssertTrue(view.accessibilityElementsHidden)
        XCTAssertFalse(view.isUserInteractionEnabled)
        #else
        XCTAssertFalse(view.isAccessibilityElement())
        XCTAssertTrue(view.isAccessibilityHidden())
        XCTAssertNil(view.hitTest(NSPoint(x: 50, y: 50)))
        XCTAssertFalse(view.acceptsFirstResponder)
        #endif
        XCTAssertFalse(view.motionState.moves, "fuori da una schermata visibile non si muove niente")
    }

    // MARK: - Le fotografie

    func test_fotografie_aRichiesta() throws {
        guard let path = ProcessInfo.processInfo.environment["SCABO_FOTO_DECORAZIONI"] else {
            throw XCTSkip("le fotografie si scrivono solo con SCABO_FOTO_DECORAZIONI=<cartella>")
        }
        for family in PaletteFamily.allCases {
            for level in [DecorationLevel.full, .discrete] {
                for (name, size, calm) in [("ipad", iPad, iPadCalm), ("iphone", CGSize(width: 393, height: 852), [
                    CGRect(x: 0, y: 0, width: 393, height: 103), CGRect(x: 16, y: 107, width: 170, height: 44), CGRect(x: 0, y: 760, width: 393, height: 92)])] {
                    let a = appearance(family, level: level)
                    let layer = DecorationLayer()
                    layer.frame = CGRect(origin: .zero, size: size)
                    layer.show(DecorationArtwork.make(request(a, size: size, calm: calm, place: .backdrop(sideMargin: name == "ipad" ? 20 : 16))))
                    let context = CGContext(data: nil, width: Int(size.width * 2), height: Int(size.height * 2), bitsPerComponent: 8, bytesPerRow: 0,
                                            space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                    context.setFillColor(DecorationArtwork.color(a.palette.page))
                    context.fill(CGRect(x: 0, y: 0, width: size.width * 2, height: size.height * 2))
                    // Come in una vista capovolta di AppKit: la geometria del livello ha l'origine in alto, le immagini restano dritte.
                    layer.isGeometryFlipped = true
                    context.scaleBy(x: 2, y: 2)
                    layer.layoutIfNeeded()
                    layer.render(in: context)
                    // Reso così il livello ha l'alto in basso: la fotografia si raddrizza.
                    let upright = CGContext(data: nil, width: context.width, height: context.height, bitsPerComponent: 8, bytesPerRow: 0,
                                            space: context.colorSpace!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
                    upright.translateBy(x: 0, y: CGFloat(context.height))
                    upright.scaleBy(x: 1, y: -1)
                    upright.draw(context.makeImage()!, in: CGRect(x: 0, y: 0, width: context.width, height: context.height))
                    let url = URL(fileURLWithPath: path).appendingPathComponent("\(name)_\(family.rawValue)_\(level.rawValue).png")
                    let out = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)!
                    CGImageDestinationAddImage(out, upright.makeImage()!, nil)
                    XCTAssertTrue(CGImageDestinationFinalize(out))
                }
            }
        }
    }

    // MARK: - Attrezzi

    private func elements(_ strokes: [SparkStroke]) -> Int {
        strokes.reduce(0) { total, s in
            var n = 0
            s.path.applyWithBlock { if $0.pointee.type != .moveToPoint { n += 1 } }
            return total + n
        }
    }

    /// L'opacità più alta fra i pixel dell'immagine dentro `zone` (coordinate della vista).
    private func maximumAlpha(of image: CGImage, in zone: CGRect, frame: CGRect) throws -> UInt8 {
        let scale = CGFloat(image.width) / frame.width
        let local = CGRect(x: ((zone.minX - frame.minX) * scale).rounded(.up), y: ((zone.minY - frame.minY) * scale).rounded(.up),
                           width: ((zone.width) * scale).rounded(.down) - 1, height: (zone.height * scale).rounded(.down) - 1)
        guard local.width >= 1, local.height >= 1 else { return 0 }
        let crop = try XCTUnwrap(image.cropping(to: local))
        var pixels = [UInt8](repeating: 0, count: crop.width * crop.height)
        let context = try XCTUnwrap(CGContext(data: &pixels, width: crop.width, height: crop.height, bitsPerComponent: 8, bytesPerRow: crop.width,
                                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue))
        context.draw(crop, in: CGRect(x: 0, y: 0, width: crop.width, height: crop.height))
        return pixels.max() ?? 0
    }
}
