// swift-tools-version: 5.9
//
// ScaboChain — la CATENA DI ELABORAZIONE di un PDF, condivisa fra l'app per iPad/iPhone (ScaboApp) e l'app Mac
// (app/macos/ScaboMac). Nasce nel giro «costruzione della linea Mac» (2026-10-16) spostando qui, senza cambiarne la
// logica, i pezzi che vivevano nel bersaglio dell'app iOS e che il Mac deve RIUSARE, mai duplicare:
//
//   * l'estrazione PDFKit con le sue cure (`PdfKitExtractor`, `PdfContentGlyphRuns`: confini di parola persi da
//     PDFKit 27, segnaposto U+FFFC, righe fuse di banda — le ultime due pure, in ScaboCore);
//   * il riconoscimento delle risorse visive (`VisualRegionDetector`: sonda, prefiltro, modello Heron di
//     ScaboPageStructure sulle sole pagine scelte);
//   * il corpo della Lettura Continua (`ContinuousBodyBuilder`);
//   * l'orchestrazione estrazione → risorse visive → classificazione → aggancio delle note → corpo
//     (`ProcessingChain`), di cui `DocumentProcessor` dell'app è ora solo l'involucro (coda, avanzamento sul main).
//   * dal giro «app unica per Mac, tappa A» (2026-11-08) anche la LIBRERIA senza interfaccia (`Library/`), spostata dal
//     bersaglio dell'app iOS senza cambiarne la logica perché l'app Mac (ScaboPDF per Mac) importi e legga come l'iPad:
//     `LibraryService` (archivio, cache nel formato dell'iPad, testo di ricerca, lettura precedente), `DocumentIdentity`
//     (impronta, «Libro già presente»), `DocumentProcessor` e `AknDocumentProcessor` (l'involucro della catena e degli
//     atti), `SystemGeneration`, `ReaderAnchorBox`, `LibraryFormatting`; e, estratte dai file UIKit, la registrazione dopo
//     l'importazione, la regola della cache all'apertura, il riancoraggio (`LibraryReadings`), le parole di «Libro già
//     presente» (`DuplicateImportWording`) e quelle della schermata d'elaborazione (`ProcessingWording`).
//
// Perché un pacchetto a sé e non dentro ScaboCore: ScaboCore resta SOLO Foundation (più CryptoKit per le impronte) e
// si prova sull'host senza simulatore; qui si importano PDFKit e CoreGraphics. Perché non dentro ScaboPageStructure:
// quel modulo non conosce ScaboCore (i verdetti escono come dati semplici), e la catena ne ha bisogno.
//
// Piattaforme: quelle dell'app e del Mac, sistema minimo 26 (decisione 43, attuata il 9 dicembre 2026; prima iOS 15 e
// macOS 14; forma con la stringa, come in ScaboCore). L'estrattore usa UIFont/UIColor su iOS e NSFont/NSColor su macOS
// (stessa lettura dei tratti e dei colori: provato dalla rete di parità del primo giro Mac e da quella di questo giro).
import PackageDescription

let package = Package(
    name: "ScaboChain",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "ScaboChain", targets: ["ScaboChain"]),
    ],
    dependencies: [
        .package(path: "../ScaboCore"),
        .package(path: "../ScaboPageStructure"),
    ],
    targets: [
        .target(
            name: "ScaboChain",
            dependencies: [
                .product(name: "ScaboCore", package: "ScaboCore"),
                .product(name: "ScaboPageStructure", package: "ScaboPageStructure"),
            ]),
        .testTarget(name: "ScaboChainTests", dependencies: ["ScaboChain"]),
    ]
)
