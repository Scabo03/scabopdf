//
//  GuideAudio.swift
//  ScaboGuide — l'AUDIO della guida: i file nelle risorse (uno per riga del copione), il manifesto con l'impronta del testo da
//  cui ciascuno è nato, e il riproduttore (AVAudioPlayer, uguale su iOS e macOS). L'app non contatta mai la rete: i file sono
//  generati una volta sola fuori dall'app (con ElevenLabs; nel primo tempo del giro, con una voce di sistema come segnaposto,
//  agli stessi percorsi).
//

import AVFoundation
import CryptoKit
import Foundation

/// Il manifesto dei file audio (`Audio/manifesto.json`): per ogni file, l'impronta del testo con i tag da cui è nato, la
/// durata e l'origine. Serve a non spedire mai un audio vecchio rispetto al copione (le prove lo verificano riga per riga).
public struct GuideAudioManifest: Codable, Equatable, Sendable {
    public struct Entry: Codable, Equatable, Sendable {
        /// SHA-256 del testo della riga del copione, tag compresi (in esadecimale minuscolo).
        public var impronta: String
        /// Durata in millisecondi.
        public var durataMs: Int
        /// Da dove viene: «segnaposto:<voce di sistema>» o «elevenlabs:<modello>:<voce>».
        public var origine: String
        public init(impronta: String, durataMs: Int, origine: String) {
            self.impronta = impronta
            self.durataMs = durataMs
            self.origine = origine
        }
    }
    public var versione: Int
    public var voci: [String: Entry]

    public init(versione: Int = 1, voci: [String: Entry] = [:]) {
        self.versione = versione
        self.voci = voci
    }

    /// L'impronta del testo di una riga.
    public static func fingerprint(_ audioText: String) -> String {
        SHA256.hash(data: Data(audioText.utf8)).map { String(format: "%02x", $0) }.joined()
    }

    /// L'impronta di un file (SHA-256 dei suoi byte, in esadecimale minuscolo): quella dei momenti misurati (`GuideScrubMoments`).
    public static func fingerprint(of data: Data) -> String {
        SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }
}

/// Le regolazioni della voce per la generazione, frase per frase (la regola è scritta anche in testa al copione).
public enum GuideVoiceSettings {
    /// Stabilità della voce di ElevenLabs: 0,25 per il saluto e la chiusura, 0,35 per le conferme, 0,5 per il resto
    /// (decisione del maintainer dopo i campioni del 14 dicembre 2026: fra 0,2 e 0,5, alternata secondo il contenuto).
    public static func stability(forClipId raw: String) -> Double {
        // Una frase `.prima`, e una forma per il posto (`.fra_i_comandi`, `.altrove`), hanno la stabilità della loro frase di sempre.
        let first = raw.hasSuffix(Copione.firstMentionSuffix) ? String(raw.dropLast(Copione.firstMentionSuffix.count)) : raw
        let id = Copione.placeless(first)
        if ["benvenuto.saluto", "fine.riepilogo", "fine.saluto"].contains(id) { return 0.25 }
        if id.hasSuffix(".conferma") || id == "importa.aperto" { return 0.35 }
        return 0.5
    }
}

/// Le risorse della guida che non sono audio.
public enum GuideResourceLocator {
    /// Il documento della guida (`Documento della guida.pdf`), che la guida importa con la catena vera.
    public static var tourDocumentURL: URL? {
        Bundle.module.url(forResource: "Documento della guida", withExtension: "pdf")
    }
}

/// Dove stanno i file audio e il manifesto.
public enum GuideAudioLibrary {
    /// La cartella `Audio` delle risorse del pacchetto.
    public static var directory: URL? { Bundle.module.url(forResource: "Audio", withExtension: nil) }

    /// Il file di una frase scelta, se c'è.
    public static func url(for clip: ResolvedClip) -> URL? {
        guard let dir = directory else { return nil }
        let url = dir.appendingPathComponent(clip.audioFileName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    /// Il manifesto delle risorse.
    public static func manifest() -> GuideAudioManifest? {
        guard let dir = directory,
              let data = try? Data(contentsOf: dir.appendingPathComponent("manifesto.json")) else { return nil }
        return try? JSONDecoder().decode(GuideAudioManifest.self, from: data)
    }

    /// I momenti misurati in cui la voce finisce di dire «scrub» nella forma completa (`Audio/momenti_scrub.json`).
    public static func scrubMoments() -> GuideScrubMoments? {
        guard let dir = directory,
              let data = try? Data(contentsOf: dir.appendingPathComponent(GuideScrubMoments.fileName)) else { return nil }
        return try? JSONDecoder().decode(GuideScrubMoments.self, from: data)
    }
}

/// Quando la voce finisce di dire «scrub» nella forma completa («lo strofinamento a due dita, detto anche scrub»), file per file: misurato
/// sull'audio col riconoscimento vocale locale di Apple, con l'impronta del file da cui è nato (giro del 19 dicembre 2026; prima si stimava
/// dalla posizione del nome nel testo, in proporzione alla durata, fino a un secondo dopo il nome vero). Le prove controllano che ogni file
/// con la forma completa abbia il suo momento, e che l'impronta sia quella del file di adesso.
public struct GuideScrubMoments: Codable, Equatable, Sendable {
    public static let fileName = "momenti_scrub.json"
    public struct Moment: Codable, Equatable, Sendable {
        /// Millisecondi dall'inizio del file alla fine della parola «scrub».
        public var fineScrubMs: Int
        /// L'impronta SHA-256 del file audio misurato.
        public var sha256: String
    }
    public var versione: Int
    public var fonte: String
    public var voci: [String: Moment]
}

/// La voce della guida: riproduce i file con AVAudioPlayer. La sessione audio (su iOS) la prepara l'ospite.
@MainActor
public final class GuideAudioPlayer: NSObject, GuideSpeaker, AVAudioPlayerDelegate {

    private var player: AVAudioPlayer?
    private var finished: ((Bool) -> Void)?
    /// Chiamato appena prima di ogni riproduzione (l'ospite attiva la sessione audio).
    public var willPlay: (() -> Void)?
    /// Chiamato dopo ogni fine o fermata (l'ospite può rilasciare la sessione).
    public var didStop: (() -> Void)?
    /// Dove cercare i file (le prove lo cambiano).
    public var locate: (ResolvedClip) -> URL? = { GuideAudioLibrary.url(for: $0) }

    public override init() { super.init() }

    public var isPlaying: Bool { player?.isPlaying ?? false }

    public func play(_ clip: ResolvedClip, finished: @escaping (Bool) -> Void) {
        stopImmediately()
        guard let url = locate(clip), let p = try? AVAudioPlayer(contentsOf: url) else {
            // Nessun file: la frase si salta (il testo resta nel riquadro); le prove impediscono che manchi un file.
            DispatchQueue.main.async { finished(false) }
            return
        }
        p.delegate = self
        p.prepareToPlay()
        self.finished = finished
        player = p
        willPlay?()
        if !p.play() {
            player = nil
            self.finished = nil
            didStop?()
            DispatchQueue.main.async { finished(false) }
        }
    }

    /// Ferma la frase: la fine (`false`) si dà SUBITO, prima di tornare (il motore conta su questo: con la fine data dopo la
    /// dissolvenza, la revisione del giro ha misurato istruzioni ripetute due o tre volte); il suono sfuma per conto suo in 60
    /// ms, su un riproduttore che non avvisa più nessuno.
    public func stop() {
        guard let p = player else { return }
        player = nil
        p.delegate = nil
        fading.append(p)
        p.setVolume(0, fadeDuration: 0.06)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { [weak self] in
            p.stop()
            self?.fading.removeAll { $0 === p }
        }
        let f = finished
        finished = nil
        didStop?()
        f?(false)
    }

    /// I riproduttori che stanno sfumando dopo `stop()`.
    private var fading: [AVAudioPlayer] = []

    private func stopImmediately() {
        for p in fading { p.stop() }
        fading.removeAll()
        guard player != nil else { return }
        complete(false)
    }

    private func complete(_ ok: Bool) {
        player?.stop()
        player = nil
        let f = finished
        finished = nil
        didStop?()
        f?(ok)
    }

    // I richiami del riproduttore possono arrivare da un altro filo: si torna sul principale prima di toccare lo stato.
    nonisolated public func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let id = ObjectIdentifier(player)
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let current = self.player, ObjectIdentifier(current) == id else { return }
                self.complete(flag)
            }
        }
    }

    nonisolated public func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
        let id = ObjectIdentifier(player)
        DispatchQueue.main.async { [weak self] in
            MainActor.assumeIsolated {
                guard let self, let current = self.player, ObjectIdentifier(current) == id else { return }
                self.complete(false)
            }
        }
    }
}
