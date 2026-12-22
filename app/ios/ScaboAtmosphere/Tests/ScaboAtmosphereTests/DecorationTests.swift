//
//  DecorationTests.swift
//  ScaboAtmosphereTests — le scene e la resa delle due atmosfere, senza simulatore: le zone calme restano vuote, i livelli si distinguono,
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

    private func appearance(_ family: PaletteFamily = .night, _ atmosphere: Atmosphere = .elettrico, level: DecorationLevel = .full,
                            reduceTransparency: Bool = false) -> ResolvedAppearance {
        let traits = SystemAppearanceTraits(isDark: family.isDark, reduceTransparency: reduceTransparency)
        let (source, preset): (AppearanceSource, ReadingPreset) = switch family {
        case .night: (.appTheme, .standard)
        case .black: (.appTheme, .ipovisione)
        case .mist: (.followSystem, .standard)
        case .cream: (.appTheme, .comfort)
        case .calm: (.appTheme, .calma)
        }
        return resolveAppearance(atmosphere: atmosphere, source: source, preset: preset, accent: .standard,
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
        for atmosphere in Atmosphere.allCases {
            for level in [DecorationLevel.full, .discrete] {
                let calm = iPadCalm + [CGRect(x: 400, y: 660, width: 300, height: 60), CGRect(x: 1120, y: 300, width: 44, height: 44)]
                let art = DecorationArtwork.make(request(appearance(.night, atmosphere, level: level), calm: calm))
                XCTAssertFalse(art.pieces.isEmpty)
                let quiet = calm.map { $0.insetBy(dx: -DecorationRequest.calmMargin, dy: -DecorationRequest.calmMargin) }
                var looked = 0   // senza immagini che passano sotto una zona calma la prova non direbbe niente
                for piece in art.pieces {
                    for image in [piece.rest, piece.light].compactMap({ $0 }) {
                        for zone in quiet where zone.intersects(piece.frame) {
                            looked += 1
                            XCTAssertEqual(try maximumAlpha(of: image, in: zone.intersection(piece.frame), frame: piece.frame), 0, "\(atmosphere) \(level) \(zone)")
                        }
                    }
                }
                XCTAssertGreaterThan(looked, 0, "\(atmosphere) \(level)")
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

    /// Come si vede sullo schermo: disegnata tutta la decorazione sopra il colore della pagina, sotto ogni scritta e ogni comando resta solo quel
    /// colore. La controprova è la stessa scena senza le coperture: lì un alone si vede, quindi a toglierlo sono loro.
    func test_zoneCalme_sulloSchermo_soloIlColoreDellaPagina() throws {
        let calm = iPadCalm + [CGRect(x: 400, y: 660, width: 300, height: 60)]
        for (atmosphere, family) in Atmosphere.allCases.flatMap({ a in [PaletteFamily.night, .mist].map { (a, $0) } }) {
            let art = DecorationArtwork.make(request(appearance(family, atmosphere), calm: calm))
            var bare = art.request
            bare.calm = []
            let uncovered = DecorationArtwork(request: bare, pieces: art.pieces, auras: art.auras)
            XCTAssertEqual(try farthestFromThePage(art, in: calm), 0, "\(atmosphere) \(family)")
            XCTAssertGreaterThan(try farthestFromThePage(uncovered, in: calm), 20, "\(atmosphere) \(family): senza coperture un alone si vede")
        }
    }

    /// Dove non c'è una zona calma aloni e veli restano tenui: composti tutti insieme, punto per punto, al massimo del respiro, lascerebbero
    /// al testo 4,5 a 1 anche senza il colore della pagina sopra, con ogni luminosità. (Alle scritte secondarie no: per loro la zona calma
    /// serve davvero, e `test_zoneCalme_coperteSopraGliAloni` prova che c'è.)
    func test_aloniEVeli_nonSpostanoIlContrastoDelTesto() {
        /// L'opacità lungo una sfumatura, dai suoi gradini.
        func along(_ stops: [(CGFloat, CGFloat)], _ t: CGFloat) -> CGFloat {
            for k in 1..<stops.count where t <= stops[k].0 {
                let (a, b) = (stops[k - 1], stops[k])
                return a.1 + (b.1 - a.1) * (t - a.0) / max(0.0001, b.0 - a.0)
            }
            return 0
        }
        // Le nebbie crescono col lato corto della schermata: la misura peggiore è l'iPad più grande in verticale.
        for (atmosphere, size) in Atmosphere.allCases.flatMap({ a in [iPad, CGSize(width: 1024, height: 1366), CGSize(width: 393, height: 852)].map { (a, $0) } }) {
            for family in PaletteFamily.allCases {
                let calm = size == iPad ? iPadCalm : [CGRect(x: 0, y: 0, width: size.width, height: 60)]
                let a = appearance(family, atmosphere), scene = request(a, size: size, calm: calm).drawing(), sparks = a.palette.sparks
                let columns = scene.pieces.flatMap(\.columns)
                XCTAssertEqual(columns.isEmpty, atmosphere == .elettrico, "l'aurora dell'Ambra, i raggi e i fumi dell'Acido")
                let inks = TextBrightness.allCases.map { AtmospherePalettes.interface(atmosphere, family, brightness: $0).text }
                var worst = Double.infinity
                // I punti di una griglia, e i più accesi: il centro di ogni alone, il piede di ogni colonna.
                let grid = stride(from: CGFloat(6), to: size.width, by: 24).flatMap { x in stride(from: CGFloat(6), to: size.height, by: 24).map { CGPoint(x: x, y: $0) } }
                // Le colonne che pendono (i raggi dell'Acido) si misurano dove stanno davvero, non dove starebbero dritte.
                let peaks = (scene.auras.map(\.center) + columns.map { $0.point(atDepth: 0.88) })
                    .filter { CGRect(origin: .zero, size: size).contains($0) }
                for p in grid + peaks {
                    var seen = a.palette.page
                    for aura in scene.auras {
                        let d = hypot((p.x - aura.center.x) / (aura.radius * aura.stretch), (p.y - aura.center.y) / aura.radius)
                        let alpha = aura.alpha * along(DecorationLayer.auraStops, d)
                        if alpha > 0 { seen = WCAGContrast.mix(seen, sparks[aura.tone], Double(alpha)) }
                    }
                    for c in columns {
                        guard let depth = c.depth(of: p) else { continue }
                        let alpha = Double(c.alpha * along(DecorationArtwork.curtainStops, depth))
                        seen = WCAGContrast.mix(seen, WCAGContrast.mix(sparks[c.tone], sparks[c.towards], Double(c.blend)), alpha)
                    }
                    worst = min(worst, inks.map { WCAGContrast.ratio($0, seen) }.min() ?? 0)
                }
                print("RISULTATO testo_su_aloni_e_veli_\(atmosphere.rawValue)_\(family.rawValue)_\(Int(size.width)) \(worst)")
                XCTAssertGreaterThanOrEqual(worst, 4.5, "\(atmosphere) \(family) \(size)")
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
        for atmosphere in Atmosphere.allCases {
            let d = request(appearance(.night, atmosphere, reduceTransparency: true)).drawing()
            XCTAssertTrue(d.auras.isEmpty)
            XCTAssertTrue(d.pieces.allSatisfy { $0.role != .curtain }, "niente aurora")
            // Un velo è largo e quasi trasparente: i nastri, larghi, sono pieni.
            XCTAssertTrue(d.pieces.allSatisfy { ($0.rest + $0.light).allSatisfy { ($0.width > 0 && $0.width < 2) || $0.alpha > 0.7 } }, "\(atmosphere)")
        }
    }

    func test_stessaRichiesta_stessaScena() {
        func print_(_ d: DecorationDrawing) -> [String] { d.pieces.map { "\($0.frame) \($0.order) \($0.rest.map(\.path.boundingBoxOfPath)) \($0.columns.map(\.rect))" } }
        for a in Atmosphere.allCases {
            XCTAssertEqual(print_(request(appearance(.night, a)).drawing()), print_(request(appearance(.night, a)).drawing()))
        }
    }

    // MARK: - L'Ambra

    /// Nastri di blu e d'oro intrecciati, aurora, reticoli: tutti i toni della tavolozza al lavoro, e i due colori che si fronteggiano.
    func test_ambra_blueOroInsieme() {
        let scene = request(appearance(.night, .ambra)).drawing()
        let strokes = scene.pieces.flatMap { $0.rest + $0.light }
        XCTAssertEqual(Set(strokes.map(\.tone)), Set(0...5))
        XCTAssertGreaterThan(strokes.filter { $0.width == 0 }.count, 200, "nastri a righe piene")
        XCTAssertGreaterThanOrEqual(scene.pieces.filter { $0.role == .curtain }.count, 2, "l'aurora")
        XCTAssertGreaterThan(scene.auras.count, 2, "le nebbie")
        // Discreta: pochi segni sottili, senza nastri né veli né nebbie, e fermi (niente che respiri).
        let discrete = request(appearance(.night, .ambra, level: .discrete)).drawing()
        XCTAssertFalse(discrete.pieces.isEmpty)
        XCTAssertTrue(discrete.auras.isEmpty)
        XCTAssertTrue(discrete.pieces.allSatisfy { $0.light.isEmpty && $0.columns.isEmpty && $0.rest.allSatisfy { $0.width > 0 && $0.width < 1.3 } })
    }

    // MARK: - L'Acido

    /// Lame dipinte a fasce, fasci di fili, raggi che pendono, un fumo, aloni e pochi segni: tutti i toni della tavolozza al lavoro. La luce
    /// passa da una lama all'altra in ordine. Discreta: un fascio e il profilo di una lama, sottili e fermi, senza raggi, fumi né aloni.
    func test_acido_lameFasciRaggiESegni() {
        let scene = request(appearance(.night, .acido)).drawing()
        let strokes = scene.pieces.flatMap { $0.rest + $0.light }
        XCTAssertEqual(Set(strokes.map(\.tone)), Set(0...5))
        XCTAssertGreaterThan(strokes.filter { $0.width == 0 && !$0.veil }.count, 40, "lame dipinte a fasce")
        let curtains = scene.pieces.filter { $0.role == .curtain }
        XCTAssertEqual(curtains.count, 2, "i raggi e il fumo")
        XCTAssertTrue(curtains.contains { $0.columns.contains { $0.lean < 0 } }, "i raggi pendono verso sinistra")
        XCTAssertTrue(curtains.contains { $0.columns.allSatisfy { $0.lean == 0 } }, "il fumo sale dritto")
        XCTAssertGreaterThan(scene.auras.count, 2, "i vapori")
        let blades = scene.pieces.filter { $0.role == .arc }
        XCTAssertEqual(blades.count, 3, "tre lame lungo la linea che ondeggia")
        // La luce le percorre in ordine lungo la linea, da sinistra a destra: in ordine di respiro, le lame stanno sempre più a destra.
        let byOrder = blades.sorted { $0.order < $1.order }.map(\.frame.midX)
        XCTAssertEqual(byOrder, byOrder.sorted(), "la luce le percorre in ordine")
        XCTAssertEqual(Set(blades.map(\.order)).count, blades.count)
        XCTAssertTrue(blades.allSatisfy { !$0.light.isEmpty && $0.fades.count == 2 }, "il riflesso, che si spegne alle punte")
        // I segni: pochi, piccoli, a filo e tenui.
        let signs = scene.pieces.filter { $0.role == .field && $0.frame.width < 40 && $0.frame.height < 40 }
        XCTAssertFalse(signs.isEmpty)
        XCTAssertLessThanOrEqual(signs.count, 4)
        XCTAssertTrue(signs.flatMap(\.rest).allSatisfy { $0.width > 0 && $0.width < 1.2 && $0.alpha <= 0.55 })
        // Solo curve: nessun lato dritto, quindi né triangoli (un indicatore d'apertura, una freccia d'ordinamento) né croci.
        for s in signs.flatMap(\.rest) {
            var straight = 0
            s.path.applyWithBlock { if $0.pointee.type == .addLineToPoint { straight += 1 } }
            XCTAssertEqual(straight, 0, "un segno con un lato dritto in \(s.path.boundingBoxOfPath)")
        }
        let discrete = request(appearance(.night, .acido, level: .discrete)).drawing()
        XCTAssertFalse(discrete.pieces.isEmpty)
        XCTAssertTrue(discrete.auras.isEmpty)
        XCTAssertTrue(discrete.pieces.allSatisfy { $0.light.isEmpty && $0.columns.isEmpty && $0.rest.allSatisfy { $0.width > 0 && $0.width < 1.3 } })
    }

    /// Un raggio che pende si disegna pendente: nell'immagine del velo, in alto la luce sta più a sinistra che in basso.
    func test_acido_iRaggiPendono() throws {
        let column = AuroraColumn(rect: CGRect(x: 200, y: 20, width: 12, height: 200), tone: 5, towards: 5, blend: 0, alpha: 1, lean: -0.5)
        XCTAssertEqual(column.bounds.minX, 100, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(column.depth(of: CGPoint(x: 106, y: 21))), 0.005, accuracy: 0.001, "la cima sta cento punti più a sinistra")
        XCTAssertNil(column.depth(of: CGPoint(x: 206, y: 21)), "dove starebbe dritta, in cima, non c'è")
        XCTAssertEqual(try XCTUnwrap(column.depth(of: CGPoint(x: 206, y: 219))), 0.995, accuracy: 0.001)
        XCTAssertEqual(column.point(atDepth: 0).x, 106, accuracy: 0.01)
        XCTAssertEqual(column.point(atDepth: 1).x, 206, accuracy: 0.01)
        // Disegnato (a un pixel per punto, come i veli): il centro della luce, poco sopra il piede, sta 17,5 punti a sinistra del piede, e a
        // metà altezza cinquanta.
        let frame = column.bounds.integral
        let image = try XCTUnwrap(DecorationArtwork.curtain([column], in: frame, calm: [], tones: [DecorationArtwork.color("#FFFFFF")]))
        var pixels = [UInt8](repeating: 0, count: image.width * image.height)
        let context = try XCTUnwrap(CGContext(data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width,
                                              space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue))
        context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        /// Il centro dei pixel accesi di una riga (la riga zero della memoria è quella in cima), nelle coordinate della vista.
        func centre(atY y: CGFloat) -> CGFloat {
            let row = Int(y - frame.minY), values = (0..<image.width).map { pixels[row * image.width + $0] }
            let top = values.max() ?? 0
            let lit = values.indices.filter { values[$0] > 0 && values[$0] >= top / 2 }
            return frame.minX + CGFloat(lit.reduce(0, +)) / CGFloat(max(1, lit.count)) + 0.5
        }
        XCTAssertEqual(centre(atY: 185), 206 - 0.5 * 35, accuracy: 2, "poco sopra il piede")
        XCTAssertEqual(centre(atY: 120), 206 - 0.5 * 100, accuracy: 2, "a metà altezza")
    }

    /// Agli incroci i due nastri si passano davanti a turno: il bordo dell'uno è dipinto dopo l'altro, e poi il contrario.
    func test_ambra_iNastriSiIntrecciano() throws {
        let braid = request(appearance(.night, .ambra), size: CGSize(width: 900, height: 26), calm: [], place: .divider).drawing()
        XCTAssertGreaterThan(braid.pieces.count, 8)
        XCTAssertEqual(braid.pieces.map(\.order), braid.pieces.map(\.order).sorted(), "la luce li percorre in ordine")
        // L'ultima riga dipinta sta sul nastro di sopra. Poco prima dell'incrocio quel nastro è, a turno, quello alto o quello basso.
        let sides = try braid.pieces.dropFirst(2).dropLast(2).map { piece -> Bool in
            let top = try XCTUnwrap(piece.rest.last)
            let left = top.path.boundingBoxOfPath
            var first = CGPoint.zero
            top.path.applyWithBlock { if $0.pointee.type == .moveToPoint { first = $0.pointee.points[0] } }
            return first.y > left.midY
        }
        XCTAssertTrue(zip(sides, sides.dropFirst()).allSatisfy { $0 == $1 }, "di due pezzi vicini sta sopra il nastro che scende nello stesso verso")
    }

    /// Schermate piccole, strette, larghe, coi comandi in alto e con la barra delle schede in basso, coi margini stretti e con quelli di un
    /// iPhone in orizzontale, e la riga fra due sezioni: nessuna misura rompe la scena.
    func test_ogniMisura() {
        let sizes: [(CGFloat, CGFloat, margin: CGFloat, bottom: CGFloat)] = [
            (393, 852, 16, 92), (852, 393, 78, 70), (320, 480, 16, 80), (1366, 1024, 20, 0), (375, 1194, 16, 0), (41, 9, 16, 0), (0, 0, 16, 0),
            (460, 1300, 14, 0), (2560, 1300, 14, 0),   // una finestra del Mac alta e stretta, e una grande
        ]
        for (width, height, margin, bottom) in sizes {
            let size = CGSize(width: width, height: height)
            var calm = [CGRect(x: 0, y: 0, width: width, height: 60)]
            if bottom > 0 { calm.append(CGRect(x: 0, y: height - bottom, width: width, height: bottom)) }
            for atmosphere in Atmosphere.allCases {
                for level in DecorationLevel.allCases {
                    let r = request(appearance(.night, atmosphere, level: level), size: size, calm: calm, place: .backdrop(sideMargin: margin))
                    let art = DecorationArtwork.make(r)
                    let canvas = CGRect(origin: .zero, size: size).insetBy(dx: -1, dy: -1)
                    XCTAssertTrue(art.pieces.allSatisfy { canvas.contains($0.frame) }, "\(atmosphere) \(size)")
                    // Le eliche del margine stanno in quattordici punti, più lo spessore: nessun margine le allarga.
                    guard atmosphere == .ambra, level == .full, width > 300 else { continue }
                    let helices = r.drawing().pieces.filter { $0.role == .arc && $0.frame.maxX < margin + 6 && $0.frame.height > $0.frame.width }
                    XCTAssertFalse(helices.isEmpty, "\(size)")
                    XCTAssertTrue(helices.allSatisfy { $0.frame.width <= 24 }, "\(size): \(helices.map(\.frame.width))")
                    // A destra, dove il sistema disegna l'indicatore di scorrimento, niente guide verticali.
                    XCTAssertTrue(r.drawing().pieces.allSatisfy { $0.role != .arc || $0.frame.minX < width - margin || $0.frame.height < 60 }, "\(size)")
                }
            }
        }
        for atmosphere in Atmosphere.allCases {
            let line = request(appearance(.night, atmosphere), size: CGSize(width: 1140, height: 26), calm: [], place: .divider)
            XCTAssertFalse(DecorationArtwork.make(line).pieces.isEmpty)
        }
    }

    /// I pezzi di un nastro si sovrappongono di un pixel o due, e solo dove sono pieni: il chiarore raddoppierebbe. Alle giunture non resta un
    /// filo, nemmeno sull'iPhone, che ha tre pixel per punto e ingrandisce l'immagine. E la riga fra due sezioni sta tutta nella sua altezza,
    /// che nell'app è di 13-15 punti: in cima e in fondo non è tagliata.
    func test_ambra_giuntureERiga_allAltezzaVera() throws {
        func alpha(_ image: CGImage) throws -> [UInt8] {
            var pixels = [UInt8](repeating: 0, count: image.width * image.height)
            let context = try XCTUnwrap(CGContext(data: &pixels, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width,
                                                  space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.alphaOnly.rawValue))
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return pixels
        }
        let line = CGSize(width: 353, height: 14)
        for (r, role) in [(request(appearance(.mist, .ambra), size: line, calm: [], place: .divider), DecorationPiece.Role.arc),
                          (request(appearance(.mist, .ambra), calm: []), .arc), (request(appearance(.mist, .ambra), calm: []), .under)] {
            let pieces = DecorationArtwork.make(r).pieces.filter { $0.role == role && $0.frame.width > 30 }.sorted { $0.order < $1.order }
            XCTAssertGreaterThan(pieces.count, 2)
            XCTAssertEqual(pieces.map(\.order), Array(pieces[0].order..<(pieces[0].order + pieces.count)), "\(role), \(r.size): i pezzi si seguono tutti")
            for (a, b) in zip(pieces, pieces.dropFirst()) {
                let left = try XCTUnwrap(a.rest), right = try XCTUnwrap(b.rest), common = a.frame.intersection(b.frame)
                guard !common.isEmpty else { XCTFail("fra i pezzi \(a.order) e \(b.order), \(r.size), resta un vuoto"); continue }
                let one = try alpha(left), two = try alpha(right)
                var widest = 0, soft = 0
                for y in Int(common.minY * 2)..<Int(common.maxY * 2) {
                    var doubled = 0
                    for x in Int(common.minX * 2)..<Int(common.maxX * 2) {
                        let p = one[(y - Int(a.frame.minY * 2)) * left.width + x - Int(a.frame.minX * 2)]
                        let q = two[(y - Int(b.frame.minY * 2)) * right.width + x - Int(b.frame.minX * 2)]
                        if p > 0 && q > 0 { doubled += 1 }
                        if (1..<90).contains(p) && (1..<90).contains(q) { soft += 1 }
                    }
                    widest = max(widest, doubled)
                }
                XCTAssertGreaterThan(widest, 0, "pezzi \(a.order) e \(b.order), \(r.size)")
                XCTAssertLessThanOrEqual(widest, 5, "pezzi \(a.order) e \(b.order), \(r.size)")
                // Il chiarore non raddoppia: restano i pochi punti del bordo ammorbidito dei nastri. (Ai capi della riga fra le sezioni
                // sfumano anche i nastri pieni, e lì si sovrappongono.)
                if r.size != line { XCTAssertLessThanOrEqual(soft, 12, "una riga nel chiarore fra i pezzi \(a.order) e \(b.order), \(r.size)") }
            }
            guard r.size == line else { continue }
            // Come si vede sullo schermo, a due e a tre pixel per punto: lungo il ventre di un nastro il colore non salta da un pixel al seguente
            // per tornare subito com'era.
            for scale in [2, 3] {
                let w = Int(line.width) * scale, h = Int(line.height) * scale
                var pixels = [UInt8](repeating: 0, count: w * h * 4)
                let context = try XCTUnwrap(CGContext(data: &pixels, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
                context.setFillColor(DecorationArtwork.color(r.page))
                context.fill(CGRect(x: 0, y: 0, width: w, height: h))
                context.interpolationQuality = .low
                for piece in pieces {
                    let f = piece.frame   // il contesto ha l'origine in basso
                    context.draw(try XCTUnwrap(piece.rest), in: CGRect(x: f.minX * CGFloat(scale), y: (line.height - f.maxY) * CGFloat(scale), width: f.width * CGFloat(scale), height: f.height * CGFloat(scale)))
                }
                func value(_ x: Int, _ y: Int, _ c: Int) -> Int { Int(pixels[(y * w + x) * 4 + c]) }
                // Le giunture stanno nei ventri: otto ventri interi in 353 punti, e i due mezzi ai capi, dove la riga sfuma.
                let pitch = Double(line.width) / 8
                for turn in 2...7 {
                    let joint = Int((Double(turn) - 0.5) * pitch * Double(scale))
                    for y in [Int(3.5 * Double(scale)), Int(10.5 * Double(scale))] {   // al centro dei due nastri
                        // Ogni pixel contro la media di quelli a un punto di distanza: lungo il nastro il colore cambia piano, un filo no.
                        for x in (joint - 2 * scale)...(joint + 2 * scale) { for c in 0..<3 {
                            let around = (value(x - scale, y, c) + value(x + scale, y, c)) / 2
                            XCTAssertLessThan(abs(value(x, y, c) - around), 20, "un filo a \(Double(x) / Double(scale)) punti, \(scale) pixel per punto")
                        } }
                    }
                }
            }
            for piece in pieces {
                let image = try XCTUnwrap(piece.rest), values = try alpha(image)
                XCTAssertEqual(piece.frame.minY, 0); XCTAssertEqual(piece.frame.maxY, line.height)
                XCTAssertLessThan(values.prefix(image.width).max() ?? 0, 40, "la prima fila di pixel")
                XCTAssertLessThan(values.suffix(image.width).max() ?? 0, 40, "l'ultima fila di pixel")
            }
        }
    }

    // MARK: - Il costo

    /// La schermata intera dell'iPad di prova costa una ventina di megabyte, e il disegno, che sta fuori dal filo principale, sul Mac di
    /// sviluppo sta in una frazione di secondo. Il limite del tempo è largo apposta: scatta se il costo cambia di natura, non se il Mac è occupato.
    func test_costo_memoriaETempo() {
        for atmosphere in Atmosphere.allCases {
            let r = request(appearance(.night, atmosphere))
            let start = CACurrentMediaTime()
            let art = DecorationArtwork.make(r)
            let ms = (CACurrentMediaTime() - start) * 1000
            print("RISULTATO costo_decorazione_\(atmosphere.rawValue) {\"megabyte\": \(Double(art.byteCount) / 1_048_576), \"millisecondi\": \(ms), \"pezzi\": \(art.pieces.count)}")
            XCTAssertLessThan(art.byteCount, 30 * 1_048_576, "\(atmosphere)")
            XCTAssertLessThan(ms, 1500, "\(atmosphere)")
            // Il fondo sobrio delle altre schermate (terza tappa) è il livello discreto: costa molto meno.
            let quiet = request(appearance(.night, atmosphere, level: .discrete))
            let startQuiet = CACurrentMediaTime()
            let quietArt = DecorationArtwork.make(quiet)
            let quietMs = (CACurrentMediaTime() - startQuiet) * 1000
            print("RISULTATO costo_decorazione_discreta_\(atmosphere.rawValue) {\"megabyte\": \(Double(quietArt.byteCount) / 1_048_576), \"millisecondi\": \(quietMs), \"pezzi\": \(quietArt.pieces.count)}")
            XCTAssertLessThan(quietArt.byteCount, art.byteCount / 2, "\(atmosphere): il discreto costa meno della metà")
        }
    }

    /// Agli incroci dei nastri, e fra i segni alchemici dell'Acido, nessun segno a croce: nella stessa schermata il «+» è il simbolo di due
    /// comandi. Nessun tratto dell'Ambra e dell'Acido è fatto di segmenti corti, dritti e staccati, uno orizzontale e uno verticale.
    func test_ambraEAcido_nienteSegniACroce() {
        for (atmosphere, size) in [Atmosphere.ambra, .acido].flatMap({ a in [iPad, CGSize(width: 393, height: 852)].map { (a, $0) } }) {
            for s in request(appearance(.night, atmosphere), size: size, calm: []).drawing().pieces.flatMap({ $0.rest + $0.light }) {
                var from = CGPoint.zero, flat = false, upright = false, elements = 0
                s.path.applyWithBlock { e in
                    let p = e.pointee.points[0]
                    switch e.pointee.type {
                    case .moveToPoint: from = p
                    case .addLineToPoint:
                        elements += 1
                        if abs(p.y - from.y) < 0.01, abs(p.x - from.x) > 4 { flat = true }
                        if abs(p.x - from.x) < 0.01, abs(p.y - from.y) > 4 { upright = true }
                        from = p
                    default: break
                    }
                }
                XCTAssertFalse(elements <= 4 && flat && upright, "un segno a croce in \(s.path.boundingBoxOfPath)")
            }
        }
    }

    // MARK: - Il respiro

    /// Ben sotto i tre lampi al secondo di WCAG 2.3.1, e mai spento del tutto.
    func test_respiro_lentoEMaiSpento() {
        for atmosphere in Atmosphere.allCases {
            let b = DecorationBreath.of(atmosphere)
            for swing in [b.light, b.curtain, b.field, b.aura] {
                XCTAssertGreaterThanOrEqual(swing.period, 10, "al più un giro ogni dieci secondi, cioè un cambio di verso ogni cinque")
                XCTAssertGreaterThan(swing.range.lowerBound, 0.2, "niente sparisce")
                XCTAssertEqual(swing.range.upperBound, 1)
            }
        }
        XCTAssertGreaterThan(DecorationBreath.of(.ambra).light.period, DecorationBreath.of(.elettrico).light.period, "l'Ambra è più lenta")
        let acid = DecorationBreath.of(.acido), amber = DecorationBreath.of(.ambra)
        XCTAssertGreaterThan(acid.light.period, amber.light.period, "l'Acido è il più lento")
        // Quasi solo luminosità, e delicata: il fondo e gli aloni dell'Acido cambiano meno di quelli dell'Ambra.
        XCTAssertGreaterThan(acid.field.range.lowerBound, amber.field.range.lowerBound)
        XCTAssertGreaterThan(acid.aura.range.lowerBound, amber.aura.range.lowerBound)
    }

    /// Cambiare atmosfera ricomincia il respiro coi tempi di quella nuova, dal punto di mezzo.
    func test_respiro_atmosferaNuova_tempiNuovi() {
        let layer = DecorationLayer()
        layer.frame = CGRect(origin: .zero, size: iPad)
        func periods() -> Set<CFTimeInterval> {
            Set((layer.sublayers ?? []).flatMap { [$0] + ($0.sublayers ?? []) }.compactMap { $0.animation(forKey: "scabo.respiro")?.duration })
        }
        layer.show(DecorationArtwork.make(request(appearance(.night, .elettrico))))
        layer.setBreathing(true)
        let electric = DecorationBreath.of(.elettrico), amber = DecorationBreath.of(.ambra)
        XCTAssertEqual(periods(), [electric.light.period, electric.field.period, electric.aura.period])
        layer.show(DecorationArtwork.make(request(appearance(.night, .ambra))))
        XCTAssertFalse(layer.isBreathing, "chi ospita la vista lo fa ripartire")
        layer.setBreathing(true)
        XCTAssertEqual(periods(), [amber.light.period, amber.curtain.period, amber.field.period, amber.aura.period])
        XCTAssertEqual(layer.speed, 1)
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
        // SCABO_FOTO_ATMOSFERA e SCABO_FOTO_FAMIGLIA: una sola, per guardare in fretta mentre si disegna.
        let only = ProcessInfo.processInfo.environment
        let backdrops: [(String, CGSize, [CGRect], DecorationPlace)] = [
            ("ipad", iPad, iPadCalm, .backdrop(sideMargin: 20)),
            ("iphone", CGSize(width: 393, height: 852), [CGRect(x: 0, y: 0, width: 393, height: 103), CGRect(x: 16, y: 107, width: 170, height: 44),
                                                         CGRect(x: 0, y: 760, width: 393, height: 92)], .backdrop(sideMargin: 16)),
            ("mac", CGSize(width: 720, height: 520), [CGRect(x: 0, y: 0, width: 720, height: 10)], .backdrop(sideMargin: 14)),
            ("riga", CGSize(width: 820, height: 26), [], .divider), ("rigavera", CGSize(width: 353, height: 14), [], .divider),
        ]
        for (atmosphere, family) in Atmosphere.allCases.flatMap({ a in PaletteFamily.allCases.map { (a, $0) } })
        where (only["SCABO_FOTO_ATMOSFERA"] ?? atmosphere.rawValue) == atmosphere.rawValue && (only["SCABO_FOTO_FAMIGLIA"] ?? family.rawValue) == family.rawValue {
            for level in [DecorationLevel.full, .discrete] {
                for (name, size, calm, place) in backdrops {
                    let a = appearance(family, atmosphere, level: level)
                    let layer = DecorationLayer()
                    layer.frame = CGRect(origin: .zero, size: size)
                    layer.show(DecorationArtwork.make(request(a, size: size, calm: calm, place: place)))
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
                    let url = URL(fileURLWithPath: path).appendingPathComponent("\(atmosphere.rawValue)_\(family.rawValue)_\(name)_\(level.rawValue).png")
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

    /// Disegna la decorazione ferma sopra il colore della sua pagina, un pixel per punto, e dice quanto se ne allontana il colore, nel canale
    /// peggiore (0-255), dentro le zone date col loro margine calmo.
    private func farthestFromThePage(_ art: DecorationArtwork, in zones: [CGRect]) throws -> Int {
        let size = art.request.size, width = Int(size.width), height = Int(size.height)
        let layer = DecorationLayer()
        layer.frame = CGRect(origin: .zero, size: size)
        layer.show(art)
        layer.isGeometryFlipped = true   // l'origine in alto, come nella vista
        layer.layoutIfNeeded()
        var pixels = [UInt8](repeating: 0, count: width * height * 4)
        let context = try XCTUnwrap(CGContext(data: &pixels, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4,
                                              space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
        context.setFillColor(DecorationArtwork.color(art.request.page))
        context.fill(CGRect(origin: .zero, size: size))
        context.translateBy(x: 0, y: size.height)
        context.scaleBy(x: 1, y: -1)
        layer.render(in: context)
        let page = try XCTUnwrap(DecorationArtwork.color(art.request.page).components).prefix(3).map { Int(($0 * 255).rounded()) }
        // Meno l'ultimo punto del margine: le immagini, a due pixel per punto, rimpicciolite a uno lasciano lì un filo di ciò che sta fuori.
        let margin = DecorationRequest.calmMargin - 1
        var farthest = 0
        for zone in zones {
            let r = zone.insetBy(dx: -margin, dy: -margin).intersection(CGRect(origin: .zero, size: size))
            for y in Int(r.minY)..<Int(r.maxY) { for x in Int(r.minX)..<Int(r.maxX) { for c in 0..<3 {
                farthest = max(farthest, abs(Int(pixels[(y * width + x) * 4 + c]) - page[c]))
            } } }
        }
        return farthest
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
