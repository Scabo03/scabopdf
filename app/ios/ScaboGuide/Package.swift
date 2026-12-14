// swift-tools-version: 5.9
//
// ScaboGuide — la GUIDA con la voce di ScaboPDF (decisione 47 del maintainer, LAYER2 § 12.16; giro «tutorial guidato con
// voce», 14 dicembre 2026), condivisa fra l'app per iPhone e iPad (ScaboApp) e l'app per Mac (app/macos/ScaboMac).
//
//   * il COPIONE (`Resources/COPIONE.md`): la fonte unica del testo di ogni frase della guida, con le sue varianti per
//     piattaforma e per VoiceOver acceso o spento, e i tag di ElevenLabs; lo legge l'app (testo mostrato, letto da VoiceOver e
//     dal display braille) e lo strumento di generazione dell'audio;
//   * l'AUDIO (`Resources/Audio/`): un file per riga del copione, generato una volta sola fuori dall'app, con il manifesto
//     delle impronte del testo da cui è nato (l'app non contatta mai ElevenLabs né la rete);
//   * il MOTORE dei passi (`GuideEngine`): parla, aspetta l'azione della persona, verifica lo stato vero dell'app attraverso
//     l'ospite (l'app), conferma solo quando VoiceOver ha finito (attraverso il cancello dell'ospite), ripete, ritrova il filo
//     dopo errori, interruzioni e riaperture;
//   * i PERCORSI dei passi (`GuideFlows`): quello di iPhone e iPad e quello del Mac.
//
// Perché un pacchetto a sé: la guida non tocca la catena né la lettura (ScaboCore e ScaboChain restano identici), le sue
// risorse (alcuni megabyte d'audio) stanno in un bundle suo, e il motore si prova sull'host con `swift test`, senza simulatore.
// Importa solo Foundation e AVFoundation (riproduzione dell'audio, uguale su iOS e macOS).
//
// Sistema minimo 26 per iPhone, iPad e Mac (decisione 43), nella forma con la stringa come gli altri pacchetti.
import PackageDescription

let package = Package(
    name: "ScaboGuide",
    defaultLocalization: "it",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "ScaboGuide", targets: ["ScaboGuide"]),
    ],
    targets: [
        .target(
            name: "ScaboGuide",
            resources: [
                .copy("Resources/COPIONE.md"),
                .copy("Resources/Audio"),
                .copy("Resources/Documento della guida.pdf"),
            ]
        ),
        // Lo strumento dell'audio (righe da registrare, segnaposto, importazione dell'audio vero, verifica): solo sul Mac di
        // sviluppo, mai dentro l'app.
        .executableTarget(name: "scaboguide-audio", dependencies: ["ScaboGuide"]),
        // Lo strumento che scrive il documento della guida (un PDF vero, testo originale): solo sul Mac di sviluppo.
        .executableTarget(name: "scaboguide-documento"),
        .testTarget(name: "ScaboGuideTests", dependencies: ["ScaboGuide"]),
    ]
)
