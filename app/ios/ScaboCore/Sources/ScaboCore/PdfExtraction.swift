//
//  PdfExtraction.swift
//  ScaboCore
//
//  The extraction ⇄ classification seam (Piano di migrazione § 10).
//
//  Fase 1 does NOT implement an extractor. This file only *predisposes* the
//  boundary so that adding one later — PDFKit first (the distributable base),
//  MuPDF later (the private quality ceiling) — costs nothing structurally:
//
//    * `PdfExtraction` (and its `PdfPageExtraction` / `PdfTextLine` / `PdfSpan`
//      / `BBox` leaves) is the single data contract an extractor produces and a
//      classifier consumes. It mirrors the TypeScript `PdfExtraction` shape in
//      `app/src/native/pdfExtraction.ts` (payload `version`, `pageCount`, and
//      per-page per-span text/size/bold/italic/colour/bbox + page geometry).
//    * `PdfExtracting` is the protocol the extractor conforms to. A future
//      `PdfKitExtractor` and a future `MuPdfExtractor` both produce the *same*
//      `PdfExtraction`; the classifier depends only on this type, never on a
//      concrete engine.
//
//  Hard rule preserved here: ScaboCore imports ONLY Foundation. No PDFKit, no
//  engine type, leaks across this boundary — that is what keeps the extractor
//  swappable. The signal-reduction adapter (`summarizeLine` / `LineSummary`)
//  and the classifier belong on the consumer side and arrive in Fase 2; they
//  are intentionally absent now.
//

import Foundation

/// A page-local bounding box, origin bottom-left, y up. Mirrors the TS
/// `[x, y, w, h]` tuple.
///
/// `Codable` decodes/encodes the JSON **array** form `[x, y, w, h]` (the shape a
/// captured device extraction uses), not a keyed object — added in Fase 4 so the
/// measurement layer can parse a `Capture` with the production decode (the Swift
/// analog of the TS `normalizeExtraction`). The conformance is additive: existing
/// `Equatable`/`Sendable` behaviour is unchanged, and no PDFKit type leaks across
/// the seam.
public struct BBox: Codable, Equatable, Sendable {
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(from decoder: Decoder) throws {
        var c = try decoder.unkeyedContainer()
        let x = try c.decode(Double.self)
        let y = try c.decode(Double.self)
        let w = try c.decode(Double.self)
        let h = try c.decode(Double.self)
        self.init(x: x, y: y, width: w, height: h)
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.unkeyedContainer()
        try c.encode(x)
        try c.encode(y)
        try c.encode(width)
        try c.encode(height)
    }
}

/// One maximal run of uniform typographic attributes within a laid-out line.
public struct PdfSpan: Codable, Equatable, Sendable {
    public var text: String
    /// Font point size (0 if the engine reported none, e.g. a scanned PDF).
    public var fontSize: Double
    public var bold: Bool
    public var italic: Bool
    /// Resolved fill colour as "#rrggbb" (PDF default → "#000000").
    public var color: String
    public var bbox: BBox
    /// LO SFONDO CHE IL TESTO HA DAVVERO SOTTO (decisione 44 del maintainer, LAYER2 § 12.16): "#rrggbb" del colore sotto lo span nella pagina disegnata, oppure
    /// `nil`. L'estrattore lo guarda solo per il testo chiaro, il solo che può confondersi con la carta: per tutto nei documenti a testo chiaro su sfondo
    /// scuro (`PdfExtraction.lightTextOnDarkDocument`, `TextBackground`), e negli altri solo per le scritte che non ricorrono, tenendolo solo se le fa
    /// vedere (`PageDrawing`, dal 28 dicembre 2026). Per ogni altro span resta `nil`, e un `nil` non si scrive nel JSON: una pagina senza scritte chiare che
    /// si vedono resta identica al byte. Le catture di prima e le estrazioni sintetiche non l'hanno: `nil` vale come la carta bianca.
    public var background: String?
    /// Una riga sottile attraversa queste parole: testo tolto (decisione 57, ScaboChain `PageDrawing`). `nil` ovunque altrove, e un `nil` non si scrive.
    public var struck: Bool?
    /// Parole nuove, in un documento che ha anche parole tolte (decisione 58). Lo scrive solo `markingAddedText`, in memoria, su una copia dell'estrazione.
    public var added: Bool?

    public init(text: String, fontSize: Double, bold: Bool, italic: Bool, color: String, bbox: BBox, background: String? = nil, struck: Bool? = nil) {
        self.text = text
        self.fontSize = fontSize
        self.bold = bold
        self.italic = italic
        self.color = color
        self.bbox = bbox
        self.background = background
        self.struck = struck
    }
}

/// One laid-out line of text: its spans plus the union bbox.
public struct PdfTextLine: Codable, Equatable, Sendable {
    public var spans: [PdfSpan]
    public var bbox: BBox
    /// La riga sta DENTRO una risorsa visiva di cui l'app è sicura (LAYER2 § 12.16, decisione 56): si legge entrando nella risorsa, e la
    /// classificazione la salta (`pageItems`). Lo scrive solo `isolatingSureVisualResources`, su una copia dell'estrazione, in memoria;
    /// l'estrattore non lo scrive mai. `nil` ovunque altrove, e un `nil` non si scrive nel JSON: le estrazioni restano identiche al byte.
    public var insideVisualResource: Bool?

    public init(spans: [PdfSpan], bbox: BBox, insideVisualResource: Bool? = nil) {
        self.spans = spans
        self.bbox = bbox
        self.insideVisualResource = insideVisualResource
    }
}

/// The lines extracted from a single PDF page, in reading order.
public struct PdfPageExtraction: Codable, Equatable, Sendable {
    /// 0-based page index (the Layer 1 `PageIndex` convention).
    public var pageIndex: Int
    /// Page (cropBox) width/height in points, for normalising bbox positions.
    public var width: Double
    public var height: Double
    public var lines: [PdfTextLine]
    /// `true` se le righe le ha lette un lettore di scansioni dall'immagine della pagina: le taglie sono stimate dall'altezza delle parole, e la riga corta che
    /// chiude un capoverso può sembrare più piccola delle altre. `nil` per il testo del PDF, e un `nil` non si scrive nel JSON.
    public var recognized: Bool?

    public init(pageIndex: Int, width: Double, height: Double, lines: [PdfTextLine], recognized: Bool? = nil) {
        self.pageIndex = pageIndex
        self.width = width
        self.height = height
        self.lines = lines
        self.recognized = recognized
    }
}

/// The full structured extraction of a PDF — the boundary value type.
public struct PdfExtraction: Codable, Equatable, Sendable {
    /// Payload shape version (2 = per-span).
    public var version: Int
    public var pageCount: Int
    public var pages: [PdfPageExtraction]
    /// Document `Producer` metadata (the exporter that wrote the PDF, e.g.
    /// "Skia/PDF … Google Docs Renderer", "Aspose.PDF for .NET", "PDFsharp …"),
    /// or `nil` if the engine reported none. A self-declaring family signal used by
    /// corpus branches (the user-generated branch keys on Google Docs / Word); the
    /// trunk Generic never reads it. Optional + default `nil` keeps the field purely
    /// additive — existing constructions and captured JSON without it are unchanged
    /// (synthesised `Codable` omits a `nil` optional on encode, and decodes a missing
    /// key to `nil`).
    public var producer: String?
    /// Document `Creator` metadata (the authoring app), or `nil`. Same role as
    /// `producer`; some pipelines stamp the family signal here instead.
    public var creator: String?
    /// L'IMPRONTA del file da cui viene l'estrazione (SHA-256 esadecimale dei byte, `DocumentFingerprint`: la stessa
    /// `sourceSha256` dell'identità del libro), o `nil` se l'estrattore non l'ha calcolata (estrazioni catturate prima del
    /// giro «cure mirate per lo studio», 2026-11-06, costruzioni sintetiche). La legge un solo punto della catena: il
    /// cancello delle cure mirate (`TargetedCures`, LAYER2 § 0-ter), consultato da `estimateProfile`. Opzionale e additivo
    /// come `producer`: un JSON senza la chiave si decodifica a `nil`, e un `nil` non si scrive.
    public var sourceSha256: String?
    /// IL DOCUMENTO A TESTO CHIARO SU SFONDO SCURO (giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026; decisione 44 del maintainer,
    /// terza strada): `true` se almeno un decimo dei caratteri del documento (`LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE`) è testo chiaro
    /// su uno sfondo che chiaro non è, come un PDF esportato da Pages con ogni pagina dipinta di nero e il testo bianco; `nil` altrimenti, e
    /// un `nil` non si scrive nel JSON (le estrazioni dei documenti non segnati restano identiche al byte, sfondi compresi: non ne hanno).
    /// In questi documenti si guarda lo sfondo di tutto il testo chiaro; negli altri, dal 28 dicembre 2026, solo delle scritte che non ricorrono
    /// (`PageDrawing`). Lo scrive l'estrattore (`PdfKitExtractor`), che solo per i documenti col testo chiaro per colore
    /// sopra la stessa soglia disegna le pagine e guarda lo sfondo. Le catture di prima del 9 dicembre 2026 e le costruzioni sintetiche non
    /// l'hanno: `nil`, la regola di prima.
    public var lightTextOnDarkDocument: Bool?

    public init(
        version: Int,
        pageCount: Int,
        pages: [PdfPageExtraction],
        producer: String? = nil,
        creator: String? = nil,
        sourceSha256: String? = nil,
        lightTextOnDarkDocument: Bool? = nil
    ) {
        self.version = version
        self.pageCount = pageCount
        self.pages = pages
        self.producer = producer
        self.creator = creator
        self.sourceSha256 = sourceSha256
        self.lightTextOnDarkDocument = lightTextOnDarkDocument
    }
}

/// The protocol an extractor conforms to. A `PdfKitExtractor` (base) and a
/// `MuPdfExtractor` (ceiling) are interchangeable behind this single seam; the
/// classifier consumes only the returned `PdfExtraction`.
public protocol PdfExtracting {
    func extract(fromUri uri: String) throws -> PdfExtraction
}
