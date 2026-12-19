//
//  main.swift — scaboguide-audio
//  Lo strumento dell'AUDIO della guida (solo sul Mac di sviluppo, mai dentro l'app). Legge il copione col lettore vero del
//  pacchetto (`Copione.parse`), quindi i nomi dei file, le varianti e le impronte sono le stesse che l'app userà.
//
//  Comandi (dalla cartella del pacchetto, `swift run scaboguide-audio <comando>`):
//    righe                       le righe da registrare, una per riga in JSON: nome, variante, file, testo con i tag, testo senza
//                                tag, caratteri, stabilità della voce (per lo strumento di generazione con ElevenLabs).
//    segnaposto [voce]           l'audio SEGNAPOSTO con una voce di sistema di Apple (predefinita «Alice»), agli stessi percorsi
//                                dei file finali: `say` sul testo senza tag, poi AAC mono a 48 kbit/s in .m4a; scrive il manifesto.
//    importa <cartella> <origine>  l'audio vero: per ogni riga prende `<cartella>/<nome del file senza .m4a>.wav` (o .mp3),
//                                lo converte in AAC mono a 48 kbit/s nella cartella delle risorse e scrive il manifesto con
//                                l'origine data (per esempio «elevenlabs:eleven_v4:<id della voce>»). Le righe che mancano
//                                nella cartella restano come sono (si rigenerano solo i pezzi difettosi).
//    verifica                    controlla che ogni riga abbia il suo file e che il manifesto sia nato dal testo di adesso.
//
//  La cartella delle risorse è `Sources/ScaboGuide/Resources/Audio` (relativa alla cartella del pacchetto).
//

import AVFoundation
import Foundation
import ScaboGuide

#if os(macOS)

let resources = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("Sources/ScaboGuide/Resources")
let audioDir = resources.appendingPathComponent("Audio")
let manifestURL = audioDir.appendingPathComponent("manifesto.json")

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func loadCopione() -> Copione {
    let url = resources.appendingPathComponent("COPIONE.md")
    guard let text = try? String(contentsOf: url, encoding: .utf8) else { fail("non trovo \(url.path): lancia dalla cartella del pacchetto") }
    do { return try Copione.parse(text) } catch { fail("\(error)") }
}

func loadManifest() -> GuideAudioManifest {
    guard let data = try? Data(contentsOf: manifestURL) else { return GuideAudioManifest() }
    return (try? JSONDecoder().decode(GuideAudioManifest.self, from: data)) ?? GuideAudioManifest()
}

func save(_ manifest: GuideAudioManifest) {
    let enc = JSONEncoder()
    enc.outputFormatting = [.prettyPrinted, .sortedKeys]
    guard let data = try? enc.encode(manifest), (try? data.write(to: manifestURL, options: .atomic)) != nil else {
        fail("non riesco a scrivere il manifesto")
    }
}

@discardableResult
func run(_ tool: String, _ args: [String]) -> Int32 {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: tool)
    p.arguments = args
    do { try p.run() } catch { fail("non riesco a lanciare \(tool): \(error)") }
    p.waitUntilExit()
    return p.terminationStatus
}

/// Converte in AAC mono (.m4a) al bitrate dato e restituisce la durata in millisecondi. Il segnaposto si scrive a 16 kbit/s
/// (pesa poco nella storia del deposito, che è pubblica: la sua qualità non conta); l'audio vero a 48 kbit/s, o a quello che
/// il giro decide misurando.
func toAAC(_ input: URL, _ output: URL, bitrate: Int = 48000) -> Int {
    try? FileManager.default.removeItem(at: output)
    let code = run("/usr/bin/afconvert", ["-f", "m4af", "-d", "aac", "-b", String(bitrate), "-c", "1", input.path, output.path])
    guard code == 0 else { fail("afconvert ha dato \(code) su \(input.lastPathComponent)") }
    guard let file = try? AVAudioFile(forReading: output) else { fail("non riesco a rileggere \(output.lastPathComponent)") }
    return Int((Double(file.length) / file.fileFormat.sampleRate * 1000).rounded())
}

func lineJSON(_ r: ResolvedClip) -> String {
    let obj: [String: Any] = [
        "nome": r.clipId, "variante": r.key.description, "file": r.audioFileName,
        "testo": r.audioText, "testo_senza_tag": r.displayText, "caratteri": r.audioText.count,
        "stabilita": GuideVoiceSettings.stability(forClipId: r.clipId),
    ]
    let data = try! JSONSerialization.data(withJSONObject: obj, options: [.sortedKeys])
    return String(decoding: data, as: UTF8.self)
}

func removeOrphans(_ copione: Copione, _ manifest: inout GuideAudioManifest) {
    let names = Set(copione.recordedLines.map(\.audioFileName))
    let files = (try? FileManager.default.contentsOfDirectory(atPath: audioDir.path)) ?? []
    for f in files where f.hasSuffix(".m4a") && !names.contains(f) {
        try? FileManager.default.removeItem(at: audioDir.appendingPathComponent(f))
        print("tolto il file orfano \(f)")
    }
    manifest.voci = manifest.voci.filter { names.contains($0.key) }
}

let args = Array(CommandLine.arguments.dropFirst())
switch args.first {
case "righe":
    for r in loadCopione().recordedLines { print(lineJSON(r)) }

case "segnaposto":
    let voice = args.count > 1 ? args[1] : "Alice"
    let copione = loadCopione()
    var manifest = loadManifest()
    let tmp = FileManager.default.temporaryDirectory.appendingPathComponent("scaboguide-segnaposto-\(getpid())")
    try? FileManager.default.createDirectory(at: tmp, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: tmp) }
    var made = 0
    for r in copione.recordedLines {
        let fp = GuideAudioManifest.fingerprint(r.audioText)
        let out = audioDir.appendingPathComponent(r.audioFileName)
        if args.count < 3 || args[2] != "--tutti", let e = manifest.voci[r.audioFileName], e.impronta == fp,
           e.origine == "segnaposto:\(voice)", FileManager.default.fileExists(atPath: out.path) { continue }
        let aiff = tmp.appendingPathComponent("riga.aiff")
        try? FileManager.default.removeItem(at: aiff)
        guard run("/usr/bin/say", ["-v", voice, "-o", aiff.path, r.displayText]) == 0 else { fail("say non è riuscito su \(r.audioFileName)") }
        let ms = toAAC(aiff, out, bitrate: 16000)
        manifest.voci[r.audioFileName] = .init(impronta: fp, durataMs: ms, origine: "segnaposto:\(voice)")
        made += 1
    }
    removeOrphans(copione, &manifest)
    save(manifest)
    print("segnaposto: \(made) file nuovi, \(manifest.voci.count) in tutto")

case "importa":
    guard args.count >= 3 else { fail("uso: importa <cartella> <origine>") }
    let source = URL(fileURLWithPath: args[1])
    let origin = args[2]
    let copione = loadCopione()
    var manifest = loadManifest()
    var made = 0, missing = 0
    for r in copione.recordedLines {
        let stem = (r.audioFileName as NSString).deletingPathExtension
        guard let input = ["wav", "mp3"].map({ source.appendingPathComponent("\(stem).\($0)") })
                .first(where: { FileManager.default.fileExists(atPath: $0.path) }) else { missing += 1; continue }
        let ms = toAAC(input, audioDir.appendingPathComponent(r.audioFileName))
        manifest.voci[r.audioFileName] = .init(impronta: GuideAudioManifest.fingerprint(r.audioText), durataMs: ms, origine: origin)
        made += 1
    }
    removeOrphans(copione, &manifest)
    save(manifest)
    print("importa: \(made) file convertiti, \(missing) righe senza file nella cartella (lasciate come sono)")

case "verifica":
    let copione = loadCopione()
    let manifest = loadManifest()
    var problems = 0
    var totalMs = 0
    var bytes = 0
    var origins: [String: Int] = [:]
    for r in copione.recordedLines {
        let url = audioDir.appendingPathComponent(r.audioFileName)
        guard let e = manifest.voci[r.audioFileName], FileManager.default.fileExists(atPath: url.path) else {
            print("MANCA \(r.audioFileName)"); problems += 1; continue
        }
        if e.impronta != GuideAudioManifest.fingerprint(r.audioText) { print("VECCHIO \(r.audioFileName)"); problems += 1 }
        totalMs += e.durataMs
        bytes += ((try? FileManager.default.attributesOfItem(atPath: url.path)[.size]) as? Int) ?? 0
        origins[e.origine, default: 0] += 1
        // Le frasi con la forma completa dello scrub hanno il loro momento misurato, sul file di adesso (giro del 19 dicembre 2026).
        if r.audioText.contains(GuideEngine.scrubFullForm) {
            let moments = (try? Data(contentsOf: audioDir.appendingPathComponent(GuideScrubMoments.fileName)))
                .flatMap { try? JSONDecoder().decode(GuideScrubMoments.self, from: $0) }
            let data = (try? Data(contentsOf: url)) ?? Data()
            if let m = moments?.voci[r.audioFileName], m.sha256 == GuideAudioManifest.fingerprint(of: data) { continue }
            print("MOMENTO DA MISURARE \(r.audioFileName) (\(GuideScrubMoments.fileName))"); problems += 1
        }
    }
    print("righe \(copione.recordedLines.count), problemi \(problems), durata \(totalMs / 1000) s, \(bytes) byte, origini \(origins)")
    exit(problems == 0 ? 0 : 1)

default:
    fail("comandi: righe | segnaposto [voce] | importa <cartella> <origine> | verifica")
}

#else
print("solo su macOS")
#endif
