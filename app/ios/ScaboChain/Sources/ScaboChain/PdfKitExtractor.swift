//
//  PdfKitExtractor.swift
//  ScaboChain (fino al 2026-10-16 nel bersaglio ScaboApp)
//
//  The on-device PDF extractor (Piano di migrazione, banda POST-MAC punto 2).
//  Opens a PDF with Apple PDFKit and produces the boundary value type
//  `PdfExtraction` (ScaboCore) behind the `PdfExtracting` seam. It is the single
//  component in the app that knows PDFKit; the classifier consumes only the
//  returned `PdfExtraction` (§ 10 del piano).
//
//  ── Decisione A vs B (vedi docs/PDFKIT_EXTRACTOR.md per la motivazione estesa) ──
//
//  Scelta: **A — trapianto dell'algoritmo di estrazione validato, confine
//  riscritto pulito.** L'estrattore PDFKit preesistente nel pod RN
//  (`ScaboNative/ScaboPdfExtractor.swift`) NON era intriso di React: importava
//  solo Foundation/PDFKit/UIKit, zero simboli RN. L'accoppiamento RN viveva tutto
//  ai BORDI — il ritorno come stringa JSON (per attraversare il bridge JS),
//  l'annotazione `@objc`, il TurboModule `.mm`, le chiamate a `ScaboLog`. Il
//  CUORE (ricostruzione run/line via `attributedString`, geometria via
//  `PDFSelection`, risoluzione colore, fallback scanned, convenzione coordinate
//  page-local origin-in-basso-a-sinistra) è esattamente ciò che ha prodotto le 7
//  capture reali v2 su cui l'intera migrazione si è calibrata: conoscenza
//  validata contro PDF veri, priva di unit test (Piano § 4, zona ad alta
//  attenzione). Riscriverlo da zero significherebbe ri-derivare le stesse
//  chiamate PDFKit e ri-scoprire gli stessi casi limite, col rischio concreto di
//  perderne uno in silenzio — qualità più bassa, non più alta. Trapiantare il
//  cuore e SCARTARE i bordi produce il risultato più completo e robusto e per
//  giunta più pulito del punto di partenza: il ritorno tipizzato `PdfExtraction`
//  elimina il round-trip serialise→JSON.parse che esisteva solo per il bridge.
//
//  Cosa cambia rispetto all'originale (i bordi, riscritti):
//    * ritorna `PdfExtraction` tipizzato invece di una `String` JSON;
//    * conforma a `PdfExtracting` (metodo d'istanza) invece di `@objc static`;
//    * nessuna dipendenza da `ScaboLog` (le metriche content-free erano una
//      preoccupazione dell'era RN; non fanno parte del contratto del seam).
//
//  Cosa NON cambia (il cuore, verbatim): la convenzione coordinate (page-local,
//  origin bottom-left, relativa al cropBox — la stessa che `summarizeLine` e
//  `detectFurniture` consumano via `yTop/height`), la preservazione degli span
//  whitespace (spaziatura inter-parola), lo split su "\n" dentro un run che
//  attraversa più righe impaginate, la regola di drop (scarta una riga solo se
//  tutti gli span uniti danno whitespace), il fallback scanned (`plainLines`),
//  la risoluzione colore RGB-poi-bianco, i messaggi d'errore italiani.
//
//  L'originale nel pod resta intatto e dormiente (ancora referenziato dal
//  TurboModule RN) finché non si smantella RN: il trapianto è puramente additivo
//  e non tocca l'apparato Pods/RN.
//
//  Compute puro: nessun requisito di main-thread; safe da chiamare off-main.
//
//  ── Condiviso con il Mac (giro «costruzione della linea Mac», 2026-10-16) ──
//
//  Il file è passato dal bersaglio dell'app al modulo ScaboChain SENZA cambiare la logica: l'app Mac lo
//  riusa (le cure dell'estrazione non si duplicano). Le sole differenze di piattaforma sono confinate in
//  tre funzioni qui sotto (`fontTraits`, `rgbComponents`, `whiteComponent`): su iOS chiamano esattamente le
//  API di prima (UIFont/UIColor, `getRed` poi `getWhite`); su macOS le equivalenti di AppKit (NSFont/NSColor
//  convertito nello spazio sRGB esteso o grigio, come l'adattatore provato nella parità del primo giro Mac:
//  zero differenze di colore sui 52 volumi).
//

import Foundation
import PDFKit
import ScaboCore
#if canImport(UIKit)
import UIKit
private typealias PlatformFont = UIFont
private typealias PlatformColor = UIColor
#elseif canImport(AppKit)
import AppKit
private typealias PlatformFont = NSFont
private typealias PlatformColor = NSColor
#endif

/// Structured PDF text extraction via Apple PDFKit, behind the `PdfExtracting`
/// seam. Produces the per-span schema (`version: 2`) that ScaboCore's classifier
/// consumes: per page, laid-out lines, each a sequence of spans carrying
/// text + font size + bold + italic + resolved colour + page-local bbox.
public struct PdfKitExtractor: PdfExtracting {

    public init() {}

    /// Numero di pagine estratte per "chunk" prima di rilasciare il `PDFDocument` e riaprirne uno
    /// fresco. È l'unico parametro dell'ESTRAZIONE A FLUSSO (gestione della memoria, non della logica):
    /// PDFKit tiene in cache il contenuto di OGNI pagina toccata finché il `PDFDocument` è vivo, così su
    /// un volume enorme (Codice civile, ~2697 pp) la cache cresce fino a ~1,6 GB — sul filo del tetto di
    /// jetsam. Riaprendo un documento fresco ogni `STREAM_CHUNK_PAGES` pagine, la cache è limitata a un
    /// chunk; con l'`autoreleasepool` per pagina (attributedString/selection transitorie) il picco
    /// d'apertura crolla ben sotto il tetto. L'output resta byte-identico: cambia SOLO come il PDF è
    /// tenuto in memoria, non cosa si estrae (provato da `PdfExtractionParityTests`: chunk piccolo ==
    /// chunk enorme). Riaprire ~50 volte un PDF costa quanto ~50 parse dell'xref: trascurabile.
    public static let STREAM_CHUNK_PAGES = 50

    /// Extracts the PDF at `uri` (a local `file://` URI or a filesystem path)
    /// into a `PdfExtraction`. Throws an `NSError` carrying a readable Italian
    /// message when the path is invalid, the PDF cannot be opened, or it is
    /// password-protected.
    public func extract(fromUri uri: String) throws -> PdfExtraction {
        // Variante senza progresso/cancellazione: percorso storico, identico nel comportamento
        // (closures no-op, mai cancellato). Il `!` è sicuro per costruzione: con `isCancelled`
        // costante falso la variante progress-aware non ritorna mai `nil`.
        try extract(fromUri: uri, onPageExtracted: { _, _ in }, isCancelled: { false })!
    }

    /// Estrazione con reporting di progresso reale per pagina e cancellazione COOPERATIVA
    /// (ADDITIVO, sessione import). `onPageExtracted(done, total)` scatta una volta per pagina
    /// realmente estratta (`done` monotòno da 1 a `total` = numero di pagine, noto subito dopo
    /// l'apertura). `isCancelled()` è consultato a ogni tappa naturale (prima di ciascuna pagina):
    /// se diventa vero, l'estrazione si ferma pulita e ritorna `nil` — nessuna estrazione parziale
    /// viene spacciata per completa. Gli errori di apertura (percorso non valido, PDF danneggiato,
    /// protetto da password) restano `throw` con messaggio in prosa italiana.
    public func extract(
        fromUri uri: String,
        onPageExtracted: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool
    ) throws -> PdfExtraction? {
        try extract(fromUri: uri, onPageExtracted: onPageExtracted, onBackgroundPage: { _, _ in }, isCancelled: isCancelled,
                    chunkPages: Self.STREAM_CHUNK_PAGES)
    }

    /// Come sopra, con in più l'avanzamento del controllo dello sfondo del testo chiaro (passo 4, giro «manutenzione, ordine e doppi
    /// controlli», 12 dicembre 2026): `onBackgroundPage(done, total)` scatta solo nei documenti in cui le pagine si disegnano davvero,
    /// una volta con `done` = 0 all'inizio del disegno e poi una volta per pagina disegnata (`total` = pagine da disegnare). Prima di
    /// questo il disegno veniva dopo che l'avanzamento aveva contato tutte le pagine e l'indicatore restava fermo senza dire niente.
    /// L'estrazione è la stessa al byte con o senza questo avanzamento.
    public func extract(
        fromUri uri: String,
        onPageExtracted: (_ done: Int, _ total: Int) -> Void,
        onBackgroundPage: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool
    ) throws -> PdfExtraction? {
        try extract(fromUri: uri, onPageExtracted: onPageExtracted, onBackgroundPage: onBackgroundPage, isCancelled: isCancelled,
                    chunkPages: Self.STREAM_CHUNK_PAGES)
    }

    /// Variante parametrizzata sul `chunkPages` (estrazione a flusso). `chunkPages` è SOLO gestione
    /// della memoria: con un chunk enorme (≥ pageCount) equivale al caricamento storico "tutto insieme"
    /// (un solo documento), con un chunk piccolo si riapre un documento fresco ogni `chunkPages` pagine
    /// per svuotare la cache di PDFKit. L'output `PdfExtraction` è IDENTICO qualunque sia `chunkPages`:
    /// la logica per-pagina (`preparedLines`/`spanBBox`/…) è invariata e ogni pagina è estratta una sola volta,
    /// in ordine. È la superficie che `PdfExtractionParityTests` esercita per la prova byte-identica.
    public func extract(
        fromUri uri: String,
        onPageExtracted: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool,
        chunkPages: Int
    ) throws -> PdfExtraction? {
        try extract(fromUri: uri, onPageExtracted: onPageExtracted, onBackgroundPage: { _, _ in }, isCancelled: isCancelled,
                    chunkPages: chunkPages)
    }

    /// La variante completa: `chunkPages` (sopra) e l'avanzamento del controllo dello sfondo del testo chiaro (`onBackgroundPage`).
    public func extract(
        fromUri uri: String,
        onPageExtracted: (_ done: Int, _ total: Int) -> Void,
        onBackgroundPage: (_ done: Int, _ total: Int) -> Void,
        isCancelled: () -> Bool,
        chunkPages: Int
    ) throws -> PdfExtraction? {
        guard let url = Self.fileURL(from: uri) else {
            throw Self.makeError("Percorso del file PDF non valido.")
        }
        // Apertura "sonda": pageCount + metadati editoriali. Riusata come documento del PRIMO chunk.
        guard let probe = PDFDocument(url: url) else {
            throw Self.makeError("Impossibile aprire il PDF. Potrebbe essere danneggiato.")
        }
        if probe.isLocked {
            throw Self.makeError("Il PDF è protetto da password e non può essere letto.")
        }

        // Metadati editoriali del documento (firma di famiglia auto-dichiarante per i
        // rami di corpus; il tronco Generic non li legge). Affiorati qui alle radici e
        // trasportati su `PdfExtraction`: dato in più, inerte finché un ramo non lo legge.
        let attributes = probe.documentAttributes
        let producer = attributes?[PDFDocumentAttribute.producerAttribute] as? String
        let creator = attributes?[PDFDocumentAttribute.creatorAttribute] as? String
        // L'impronta del file (SHA-256 dei byte, a flusso): la porta delle cure mirate (`TargetedCures`, LAYER2 § 0-ter).
        // Dieci-venti millisecondi anche sui volumi più grandi; se il file non si rilegge, nessuna impronta e nessuna cura.
        let sourceSha256 = try? DocumentFingerprint.sha256Hex(ofFileAt: url)

        let pageCount = probe.pageCount
        // Le pagine estratte, con le righe come le danno PDFKit e le cure di ScaboCore fino alla riparazione dei confini di parola; la
        // separazione delle righe fuse viene alla fine, quando si sa se il documento è a testo chiaro su sfondo scuro (sotto).
        var pending: [(index: Int, cropBox: CGRect, lines: [PdfTextLine])] = []
        pending.reserveCapacity(pageCount)

        let step = max(1, chunkPages)
        var start = 0
        // Il primo chunk riusa la sonda; i successivi aprono un documento FRESCO (la sonda è già
        // rilasciata) così la cache pagine di PDFKit del chunk precedente viene svuotata.
        var chunkDocument: PDFDocument? = probe
        while start < pageCount {
            if isCancelled() { return nil }
            let doc: PDFDocument
            if let existing = chunkDocument {
                doc = existing
            } else if let reopened = PDFDocument(url: url) {
                doc = reopened
            } else {
                throw Self.makeError("Impossibile riaprire il PDF durante l'estrazione.")
            }

            let end = min(start + step, pageCount)
            for index in start..<end {
                if isCancelled() { return nil }
                // Pool per-pagina: drena le `attributedString`/`PDFSelection` transitorie subito, invece
                // di lasciarle accumulare fino a fine estrazione. Il `PdfPageExtraction` (value type) è
                // copiato in `pages`, FUORI dal pool: sopravvive al drenaggio.
                autoreleasepool {
                    guard let page = doc.page(at: index) else { return }
                    let cropBox = page.bounds(for: .cropBox)
                    pending.append((index, cropBox, Self.preparedLines(for: page, cropBox: cropBox)))
                }
                onPageExtracted(index + 1, pageCount)
            }
            start = end
            chunkDocument = nil  // rilascia il documento del chunk → PDFKit svuota la cache pagine
        }
        if isCancelled() { return nil }

        // (4) Giro «build 7 del Mac e 70 dell'iPad» (9 dicembre 2026, decisione 44, terza strada scelta dal maintainer): IL DOCUMENTO A
        // TESTO CHIARO SU SFONDO SCURO. Solo se il testo chiaro, per colore, arriva a un decimo dei caratteri si disegnano le pagine che
        // ne hanno e si guarda lo sfondo sotto ogni span chiaro (TextBackground.swift); il documento è a testo chiaro su sfondo scuro se
        // il testo chiaro su uno sfondo che chiaro non è arriva anch'esso a un decimo (soglia `LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE`; un
        // PDF esportato da Pages con le pagine dipinte di nero e il testo bianco: quasi tutto; i 52 volumi del banco: al più 0,49 su
        // cento). Gli sfondi restano nell'estrazione SOLO in un documento a testo chiaro su sfondo scuro: negli altri, anche se le pagine
        // sono state disegnate (testo chiaro per colore oltre il decimo, ma su carta chiara), le righe tornano quelle di prima, e
        // l'estrazione di ogni documento non segnato resta identica al byte a quella di prima (rilievo 2 della revisione indipendente).
        // Il disegno viene dopo che l'avanzamento ha contato tutte le pagine (sull'host circa 12 ms a pagina disegnata; sull'iPad A14 non
        // misurato): dal 12 dicembre 2026 ha un avanzamento suo, `onBackgroundPage` (prima l'indicatore restava fermo, rilievo 5 della
        // revisione del 9 dicembre). Le pagine da disegnare e il loro ordine sono quelli di prima.
        var lightTextOnDark = false
        let counts = lightTextCounts(pending.map { $0.lines })
        if counts.total > 0, Double(counts.light) >= LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE * Double(counts.total),
           let cgDocument = CGPDFDocument(url as CFURL) {
            var annotatedPages = pending.map { $0.lines }   // copie a scrittura: cambiano solo le pagine disegnate
            let toDraw = pending.indices.filter { i in pending[i].lines.contains(where: { $0.spans.contains { isNearWhite($0.color) } }) }
            onBackgroundPage(0, toDraw.count)
            for (drawn, i) in toDraw.enumerated() {
                if isCancelled() { return nil }
                autoreleasepool {
                    guard let cgPage = cgDocument.page(at: pending[i].index + 1) else { return }
                    annotatedPages[i] = TextBackground.annotating(pending[i].lines, page: cgPage, cropBox: pending[i].cropBox)
                }
                onBackgroundPage(drawn + 1, toDraw.count)
            }
            let annotated = lightTextCounts(annotatedPages)
            lightTextOnDark = Double(annotated.lightOnDark) >= LIGHT_TEXT_ON_DARK_DOCUMENT_MIN_SHARE * Double(annotated.total)
            if lightTextOnDark {
                for i in pending.indices { pending[i].lines = annotatedPages[i] }
            }
        }
        if isCancelled() { return nil }

        // (4-bis) QUELLO CHE DICE IL DISEGNO DELLA PAGINA (PageDrawing.swift, 28 dicembre 2026): le scritte chiare che si vedono, dove il documento non è tutto a
        // testo chiaro, e il testo barrato. Le pagine si riaprono a gruppi, come nell'estrazione, per non tenere in memoria il volume.
        let light = lightTextOnDark ? Array(repeating: Set<Int>(), count: pending.count) : PageDrawing.lightLinesToCheck(pending.map(\.lines))
        var opened: (group: Int, document: PDFDocument)?, strikes = PageDrawing.Strikes(), struck: [Int: [Int: [PdfSpan]]] = [:], annotated: [Int: [Int: [PdfSpan]]] = [:]
        for i in pending.indices {
            if isCancelled() { return nil }
            autoreleasepool {
                let group = pending[i].index / step
                if opened?.group != group { opened = PDFDocument(url: url).map { (group, $0) } }
                guard let page = opened?.document.page(at: pending[i].index) else { return }
                let seen = PageDrawing.annotating(pending[i].lines, light: light[i], page: page)
                pending[i].lines = seen.lines
                strikes += seen.strikes
                if !seen.struck.isEmpty { struck[i] = seen.struck }
                if !seen.annotated.isEmpty { annotated[i] = seen.annotated }
            }
        }
        opened = nil
        for (i, marks) in annotated { for (l, spans) in marks { pending[i].lines[l].spans = spans } }
        if strikes.areReal { for (i, marks) in struck { for (l, spans) in marks { pending[i].lines[l].spans = spans } } }

        // (5) La riga che PDFKit fonde con la testatina o il piè torna alle sue righe fisiche (RowSplit.swift), con la regola del testo
        // invisibile del documento; poi la cura delle legature, SPENTA (LigatureExpansion.swift: decide il maintainer).
        let pages = pending.map { p -> PdfPageExtraction in
            let split = splittingFusedBandRows(p.lines, pageHeight: Double(p.cropBox.height), lightTextOnDarkDocument: lightTextOnDark)
            return PdfPageExtraction(pageIndex: p.index, width: Double(p.cropBox.width), height: Double(p.cropBox.height),
                                     lines: LIGATURE_EXPANSION_ENABLED ? expandingLigatureCharacters(split) : split)
        }
        return PdfExtraction(
            version: 2, pageCount: pageCount, pages: pages,
            producer: producer, creator: creator, sourceSha256: sourceSha256,
            lightTextOnDarkDocument: lightTextOnDark ? true : nil)
    }

    // MARK: - Line / span extraction

    /// Walks a page's attributed string, grouping uniform-attribute runs into
    /// spans and breaking spans into lines at laid-out "\n" boundaries. Falls
    /// back to the plain page string (one span, no font/colour/bbox) for scanned
    /// / image-only PDFs. Le righe tornano PRIMA della separazione delle righe fuse, che `extract` fa alla fine, quando sa se il
    /// documento è a testo chiaro su sfondo scuro (passi 4 e 5).
    private static func preparedLines(for page: PDFPage, cropBox: CGRect) -> [PdfTextLine] {
        guard let attributed = page.attributedString, attributed.length > 0 else {
            return plainLines(for: page)
        }
        let raw = rawLines(for: page, attributed: attributed, cropBox: cropBox)
        // Cure pure di ScaboCore, applicate subito dopo l'estrazione (giro «generazioni del
        // lettore», docs/GENERAZIONI_LETTORE.md): (1) i segnaposto d'immagine U+FFFC che PDFKit 27
        // emette e che in lettura diventavano intestazioni vuote; (2) i confini di parola che PDFKit 27
        // perde ignorando il `Tc` (tracking InDesign), ricostruiti dal flusso di contenuto letto con
        // CoreGraphics: solo spazi inseriti, allineamento esatto, mai altro. Su iOS 26.5 entrambe
        // sono identità (nessun U+FFFC; gli spazi ci sono già). (3) Giro finale 2026-10-08: la riga che
        // PDFKit fonde con la testatina o il piè torna alle sue righe fisiche (RowSplit.swift), DOPO la
        // riparazione, che allinea i run a una e una sola riga di PDFKit. Lettere mai aggiunte né tolte. Dal 9 dicembre 2026 la
        // separazione delle righe fuse (3) si fa in `extract`, dopo lo sfondo sotto il testo chiaro (4); i risultati, per i documenti
        // che non sono a testo chiaro su sfondo scuro, sono gli stessi di prima. (5) Cura 83, 1 gennaio 2027: i segni stampati con Symbol o Wingdings,
        // che PDFKit dà come codici di uso privato, tornano i segni che sono (ScaboCore `SymbolFonts`), dopo la riparazione (2), che allinea i codici.
        let cleaned = removingObjectReplacementCharacters(raw)
        guard let ref = page.pageRef else { return cleaned }
        let content = PdfContentGlyphRuns.scan(ref)
        return replacingSymbolCodes(repairWordBoundaries(cleaned, runs: content.runs).lines, fonts: content.symbolFonts)
    }

    /// Le righe come le dà PDFKit (il cuore trapiantato, verbatim): run uniformi → span, "\n" → riga.
    private static func rawLines(for page: PDFPage, attributed: NSAttributedString, cropBox: CGRect) -> [PdfTextLine] {

        let full = attributed.string as NSString
        var result: [PdfTextLine] = []
        var currentSpans: [PdfSpan] = []

        func flush() {
            // Keep whitespace-only spans (inter-word spaces that PDFKit splits
            // into their own attribute run) so the joined line text preserves
            // spacing; drop only a line whose text is entirely whitespace.
            let joined = currentSpans.map { $0.text }.joined()
            if !joined.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                result.append(PdfTextLine(
                    spans: currentSpans,
                    bbox: unionBBox(currentSpans.map { $0.bbox })
                ))
            }
            currentSpans = []
        }

        attributed.enumerateAttributes(
            in: NSRange(location: 0, length: full.length),
            options: []
        ) { attrs, range, _ in
            var size = 0.0
            var bold = false
            var italic = false
            if let font = attrs[.font] as? PlatformFont {
                size = Double(font.pointSize)
                (bold, italic) = fontTraits(font)
            }
            let colour = hexString(from: attrs[.foregroundColor] as? PlatformColor)

            // A run can span several laid-out lines: PDFKit separates them
            // with "\n".
            let runText = full.substring(with: range)
            let segments = runText.components(separatedBy: "\n")
            var offset = 0
            for (i, segment) in segments.enumerated() {
                if i > 0 {
                    flush()
                    offset += 1 // the "\n" itself
                }
                let segLen = (segment as NSString).length
                if segLen > 0 {
                    let spanRange = NSRange(location: range.location + offset, length: segLen)
                    let bbox = spanBBox(page: page, range: spanRange, cropBox: cropBox)
                    currentSpans.append(PdfSpan(
                        text: segment, fontSize: size, bold: bold,
                        italic: italic, color: colour, bbox: bbox
                    ))
                }
                offset += segLen
            }
        }
        flush()
        return result
    }

    /// Image / scanned fallback: page text as lines of one bare span (no font,
    /// colour or geometry) so the reader still degrades gracefully.
    private static func plainLines(for page: PDFPage) -> [PdfTextLine] {
        guard let string = page.string else { return [] }
        return string.components(separatedBy: "\n").compactMap { raw in
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { return nil }
            let zero = BBox(x: 0, y: 0, width: 0, height: 0)
            let span = PdfSpan(text: trimmed, fontSize: 0, bold: false, italic: false,
                               color: "#000000", bbox: zero)
            return PdfTextLine(spans: [span], bbox: zero)
        }
    }

    // MARK: - Geometry / colour helpers

    /// Page-local bbox of a character range via a PDFKit selection. Returns a
    /// `BBox` (origin bottom-left, cropBox-relative), or a zero box when the
    /// range has no resolvable geometry.
    private static func spanBBox(page: PDFPage, range: NSRange, cropBox: CGRect) -> BBox {
        let zero = BBox(x: 0, y: 0, width: 0, height: 0)
        guard range.length > 0, let selection = page.selection(for: range) else {
            return zero
        }
        let rect = selection.bounds(for: page)
        if rect.isNull || rect.isInfinite || rect.isEmpty {
            return zero
        }
        return BBox(
            x: round2(Double(rect.minX - cropBox.minX)),
            y: round2(Double(rect.minY - cropBox.minY)),
            width: round2(Double(rect.width)),
            height: round2(Double(rect.height))
        )
    }

    /// Union of page-local bboxes.
    private static func unionBBox(_ boxes: [BBox]) -> BBox {
        let valid = boxes.filter { $0.width > 0 || $0.height > 0 }
        guard let first = valid.first else { return BBox(x: 0, y: 0, width: 0, height: 0) }
        var minX = first.x, minY = first.y
        var maxX = first.x + first.width, maxY = first.y + first.height
        for b in valid.dropFirst() {
            minX = min(minX, b.x); minY = min(minY, b.y)
            maxX = max(maxX, b.x + b.width); maxY = max(maxY, b.y + b.height)
        }
        return BBox(x: round2(minX), y: round2(minY),
                    width: round2(maxX - minX), height: round2(maxY - minY))
    }

    /// Resolves a colour to "#rrggbb". Absent colour (PDF default) → black.
    private static func hexString(from color: PlatformColor?) -> String {
        guard let color = color else { return "#000000" }
        if let (r, g, b) = rgbComponents(color) {
            return hex(r, g, b)
        }
        if let w = whiteComponent(color) {
            return hex(w, w, w)
        }
        return "#000000"
    }

    // MARK: - Platform (le sole righe diverse fra iOS e macOS)

    /// Grassetto e corsivo dai tratti del font.
    private static func fontTraits(_ font: PlatformFont) -> (bold: Bool, italic: Bool) {
        let traits = font.fontDescriptor.symbolicTraits
        #if canImport(UIKit)
        return (traits.contains(.traitBold), traits.contains(.traitItalic))
        #else
        return (traits.contains(.bold), traits.contains(.italic))
        #endif
    }

    /// Componenti RGB, o `nil` se il colore non è convertibile (iOS: `getRed`; macOS: sRGB esteso, che non solleva).
    private static func rgbComponents(_ color: PlatformColor) -> (CGFloat, CGFloat, CGFloat)? {
        #if canImport(UIKit)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        return color.getRed(&r, green: &g, blue: &b, alpha: &a) ? (r, g, b) : nil
        #else
        guard let c = color.usingColorSpace(.extendedSRGB) else { return nil }
        return (c.redComponent, c.greenComponent, c.blueComponent)
        #endif
    }

    /// Componente di grigio, o `nil` se il colore non è convertibile (iOS: `getWhite`; macOS: grigio gamma 2,2).
    private static func whiteComponent(_ color: PlatformColor) -> CGFloat? {
        #if canImport(UIKit)
        var w: CGFloat = 0, a: CGFloat = 0
        return color.getWhite(&w, alpha: &a) ? w : nil
        #else
        guard let c = color.usingColorSpace(.genericGamma22Gray) else { return nil }
        return c.whiteComponent
        #endif
    }

    private static func hex(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> String {
        func c(_ v: CGFloat) -> Int { max(0, min(255, Int((v * 255).rounded()))) }
        return String(format: "#%02X%02X%02X", c(r), c(g), c(b))
    }

    private static func round2(_ v: Double) -> Double {
        (v * 100).rounded() / 100
    }

    // MARK: - Misc helpers

    private static func fileURL(from uri: String) -> URL? {
        if let url = URL(string: uri), url.isFileURL {
            return url
        }
        return URL(fileURLWithPath: uri)
    }

    private static func makeError(_ message: String) -> NSError {
        NSError(
            domain: "PdfKitExtractor",
            code: 1,
            userInfo: [NSLocalizedDescriptionKey: message]
        )
    }
}
