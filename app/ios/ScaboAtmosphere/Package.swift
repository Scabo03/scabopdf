// swift-tools-version: 5.9
//
// ScaboAtmosphere — il DISEGNO delle atmosfere di ScaboPDF (decisione 48 del maintainer, LAYER2 § 12.16; SPECS § A), condiviso fra
// l'app per iPhone e iPad (ScaboApp) e l'app per Mac (app/macos/ScaboMac).
//
//   * la SCENA (`DecorationScene.swift`; una per atmosfera: `ElectricScene`, `AmberScene`, `AcidScene`): dove stanno i segni, i veli e
//     gli aloni, calcolata dalla misura e dalle zone calme (le scritte e i comandi), sempre la stessa a parità di quelle, senza
//     disegnare niente; si prova sull'host;
//   * la RESA (`DecorationArtwork`): la scena diventa poche immagini piccole, disegnate una volta fuori dal filo principale;
//   * il RESPIRO (`DecorationLayer`): cambia solo la luminosità di ciò che c'è già, lento e graduale, sul motore grafico del
//     sistema; si ferma da sé quando una condizione lo chiede;
//   * la VISTA (`DecorationView`) per UIKit e per AppKit: nascosta all'accessibilità, trasparente ai tocchi;
//   * la LASTRA (`PlateLayer`) dei pulsanti pieni, con l'angolo che sfuma verso il tono più chiaro.
//
// Perché un pacchetto a sé: ScaboCore resta senza grafica (le scelte e le tavolozze stanno lì, pure), la catena e la lettura non ne
// dipendono, e il disegno è uno solo per le due app. Nessuna immagine nel pacchetto: tutto è calcolato.
//
// Sistema minimo 26 per iPhone, iPad e Mac (decisione 43), nella forma con la stringa come gli altri pacchetti.
import PackageDescription

let package = Package(
    name: "ScaboAtmosphere",
    defaultLocalization: "it",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "ScaboAtmosphere", targets: ["ScaboAtmosphere"]),
    ],
    dependencies: [
        .package(path: "../ScaboCore"),
    ],
    targets: [
        .target(name: "ScaboAtmosphere", dependencies: [.product(name: "ScaboCore", package: "ScaboCore")]),
        .testTarget(name: "ScaboAtmosphereTests", dependencies: ["ScaboAtmosphere"]),
    ]
)
