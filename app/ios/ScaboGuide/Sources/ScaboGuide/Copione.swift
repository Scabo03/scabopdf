//
//  Copione.swift
//  ScaboGuide — il COPIONE della guida: lettura del file `COPIONE.md`, varianti e scelta della frase per l'apparecchio.
//
//  Il formato è quello spiegato in testa al copione: una frase per titolo di terzo livello col nome fra apici inversi, una riga
//  per variante («- variante: testo»), «(niente)» per dire che in quella variante la frase non si dice, i tag di ElevenLabs fra
//  parentesi quadre. Tutto il resto (titoli di passo, note) è commento. Il lettore è severo: un errore di formato (variante
//  sconosciuta, nome ripetuto, testo vuoto, parentesi aperta) ferma la lettura con la riga e il motivo, perché le prove lo
//  trovino prima di una build.
//

import Foundation

/// Le piattaforme della guida.
public enum GuidePlatform: String, Codable, Sendable, CaseIterable {
    case iphone, ipad, mac
}

/// L'apparecchio e lo stato di VoiceOver per cui si sceglie una frase.
public struct GuideVariant: Equatable, Hashable, Codable, Sendable {
    public var platform: GuidePlatform
    public var voiceOver: Bool
    public init(platform: GuidePlatform, voiceOver: Bool) {
        self.platform = platform
        self.voiceOver = voiceOver
    }
}

/// La chiave di una riga del copione: a chi vale («tutti», «iOS», «iPhone», «iPad», «Mac») e, se detto, con o senza VoiceOver.
public struct CopioneKey: Hashable, Sendable, CustomStringConvertible {
    public enum Scope: String, Sendable, CaseIterable {
        case tutti, ios, iphone, ipad, mac
        /// Il nome nel copione.
        var spoken: String {
            switch self {
            case .tutti: return "tutti"
            case .ios: return "iOS"
            case .iphone: return "iPhone"
            case .ipad: return "iPad"
            case .mac: return "Mac"
            }
        }
    }
    public var scope: Scope
    /// `true` = «con VoiceOver», `false` = «senza VoiceOver», `nil` = in tutti e due i casi.
    public var voiceOver: Bool?

    public init(scope: Scope, voiceOver: Bool?) {
        self.scope = scope
        self.voiceOver = voiceOver
    }

    /// La chiave come si scrive nel copione («iPad con VoiceOver»).
    public var description: String {
        switch voiceOver {
        case .none: return scope.spoken
        case .some(true): return "\(scope.spoken) con VoiceOver"
        case .some(false): return "\(scope.spoken) senza VoiceOver"
        }
    }

    /// La parte della chiave nel nome del file audio («ipad-vo», «ios-novo», «tutti»).
    public var fileComponent: String {
        switch voiceOver {
        case .none: return scope.rawValue
        case .some(true): return "\(scope.rawValue)-vo"
        case .some(false): return "\(scope.rawValue)-novo"
        }
    }

    /// Legge una chiave scritta nel copione; `nil` se non è una delle chiavi ammesse.
    public static func parse(_ text: String) -> CopioneKey? {
        let t = text.trimmingCharacters(in: .whitespaces)
        var vo: Bool? = nil
        var base = t
        for (suffix, value) in [(" con VoiceOver", true), (" senza VoiceOver", false)] where t.hasSuffix(suffix) {
            vo = value
            base = String(t.dropLast(suffix.count))
        }
        guard let scope = Scope.allCases.first(where: { $0.spoken == base }) else { return nil }
        return CopioneKey(scope: scope, voiceOver: vo)
    }

    /// L'ordine in cui si cercano le chiavi per una variante: dalla più precisa alla più generale.
    public static func searchOrder(for variant: GuideVariant) -> [CopioneKey] {
        let own: Scope = {
            switch variant.platform {
            case .iphone: return .iphone
            case .ipad: return .ipad
            case .mac: return .mac
            }
        }()
        var order: [CopioneKey] = [CopioneKey(scope: own, voiceOver: variant.voiceOver), CopioneKey(scope: own, voiceOver: nil)]
        if variant.platform != .mac {
            order += [CopioneKey(scope: .ios, voiceOver: variant.voiceOver), CopioneKey(scope: .ios, voiceOver: nil)]
        }
        order += [CopioneKey(scope: .tutti, voiceOver: variant.voiceOver), CopioneKey(scope: .tutti, voiceOver: nil)]
        return order
    }
}

/// Una riga del copione: la chiave e il testo con i tag, oppure nessun testo («(niente)»).
public struct CopioneLine: Equatable, Sendable {
    public let key: CopioneKey
    /// Il testo da registrare, con i tag; `nil` per «(niente)».
    public let audioText: String?
    /// Il numero della riga nel file (1 = la prima), per i messaggi d'errore.
    public let lineNumber: Int
}

/// Una frase del copione con le sue righe.
public struct CopioneClip: Equatable, Sendable {
    public let id: String
    public let lines: [CopioneLine]
}

/// La frase scelta per una variante: il testo da registrare, quello da mostrare e il file audio.
public struct ResolvedClip: Equatable, Sendable {
    public let clipId: String
    public let key: CopioneKey
    /// Il testo con i tag, come va a ElevenLabs (e com'è nel copione).
    public let audioText: String
    /// Il testo senza tag, come si mostra nel riquadro della guida e come lo leggono VoiceOver e il braille.
    public let displayText: String
    /// Il nome del file audio nella cartella `Audio` delle risorse.
    public var audioFileName: String { Copione.audioFileName(clipId: clipId, key: key) }
}

/// Un errore di formato del copione, con la riga.
public struct CopioneError: Error, Equatable, CustomStringConvertible {
    public let line: Int
    public let reason: String
    public var description: String { "copione, riga \(line): \(reason)" }
}

/// Il copione letto.
public struct Copione: Equatable, Sendable {
    /// Il suffisso delle frasi «per la prima volta» (`<nome>.prima`): la stessa frase con la forma completa di un nome che dopo
    /// si accorcia (lo scrub); il motore la sceglie al posto della frase quando la forma completa non è ancora stata detta.
    public static let firstMentionSuffix = ".prima"
    /// I suffissi delle forme PER IL POSTO (giro del 19 dicembre 2026): la stessa frase per chi, quando viene il suo turno, è già fra i
    /// comandi del lettore (`<nome>.fra_i_comandi`: non gli chiede di passarci con lo scrub), o ha già lasciato l'elemento che la frase
    /// chiamerebbe «questo» (`<nome>.altrove`). Le sceglie l'ospite di iPhone e iPad (`GuideFloor`), che sa dove sta la persona.
    public static let inTheCommandsSuffix = ".fra_i_comandi"
    public static let elsewhereSuffix = ".altrove"
    public static let placeSuffixes = [inTheCommandsSuffix, elsewhereSuffix]

    /// Il nome della frase senza la forma per il posto: è la stessa frase.
    public static func placeless(_ id: String) -> String {
        for suffix in placeSuffixes where id.hasSuffix(suffix) { return String(id.dropLast(suffix.count)) }
        return id
    }

    /// Le frasi nell'ordine del file.
    public let clips: [CopioneClip]
    private let byId: [String: CopioneClip]

    public init(clips: [CopioneClip]) {
        self.clips = clips
        var map: [String: CopioneClip] = [:]
        for c in clips { map[c.id] = c }
        byId = map
    }

    public func clip(_ id: String) -> CopioneClip? { byId[id] }

    /// La frase `id` per la variante: la riga più precisa che vale. `nil` se la frase non c'è, o se in quella variante
    /// non si dice («(niente)», o nessuna riga che valga).
    public func resolve(_ id: String, for variant: GuideVariant) -> ResolvedClip? {
        guard let clip = byId[id] else { return nil }
        for key in CopioneKey.searchOrder(for: variant) {
            guard let line = clip.lines.first(where: { $0.key == key }) else { continue }
            guard let text = line.audioText else { return nil }
            return ResolvedClip(clipId: id, key: key, audioText: text, displayText: Self.displayText(text))
        }
        return nil
    }

    /// Ogni riga con testo del copione, una volta sola: ciò che si registra (un file per riga).
    public var recordedLines: [ResolvedClip] {
        clips.flatMap { clip in
            clip.lines.compactMap { line in
                line.audioText.map { ResolvedClip(clipId: clip.id, key: line.key, audioText: $0, displayText: Self.displayText($0)) }
            }
        }
    }

    /// Il nome del file audio di una riga: il nome della frase, due trattini bassi, la chiave («benvenuto.saluto__tutti.m4a»).
    public static func audioFileName(clipId: String, key: CopioneKey) -> String {
        "\(clipId)__\(key.fileComponent).m4a"
    }

    /// Il testo senza tag: le parentesi quadre e il loro contenuto tolti, gli spazi ricomposti.
    public static func displayText(_ audioText: String) -> String {
        var out = ""
        var depth = 0
        for ch in audioText {
            if ch == "[" { depth += 1; continue }
            if ch == "]" { depth = max(0, depth - 1); continue }
            if depth == 0 { out.append(ch) }
        }
        let collapsed = out.split(whereSeparator: { $0 == " " || $0 == "\t" }).joined(separator: " ")
        return collapsed.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Il marcatore di «in questa variante la frase non si dice».
    public static let nothingMarker = "(niente)"

    /// Legge il testo del copione. Severo: ogni errore di formato ferma la lettura con la riga e il motivo.
    public static func parse(_ text: String) throws -> Copione {
        var clips: [CopioneClip] = []
        var seen = Set<String>()
        var currentId: String? = nil
        var currentLines: [CopioneLine] = []
        var currentStart = 0

        func close() throws {
            guard let id = currentId else { return }
            if currentLines.isEmpty { throw CopioneError(line: currentStart, reason: "la frase «\(id)» non ha righe") }
            clips.append(CopioneClip(id: id, lines: currentLines))
            currentId = nil
            currentLines = []
        }

        let lines = text.components(separatedBy: "\n")
        for (offset, raw) in lines.enumerated() {
            let n = offset + 1
            let line = raw.trimmingCharacters(in: CharacterSet(charactersIn: "\r"))
            if line.hasPrefix("### ") {
                try close()
                let rest = line.dropFirst(4).trimmingCharacters(in: .whitespaces)
                guard rest.hasPrefix("`"), rest.hasSuffix("`"), rest.count > 2 else {
                    throw CopioneError(line: n, reason: "il nome della frase va fra apici inversi")
                }
                let id = String(rest.dropFirst().dropLast())
                guard id.unicodeScalars.allSatisfy({ CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyz0123456789._").contains($0) }),
                      !id.hasPrefix("."), !id.hasSuffix(".") else {
                    throw CopioneError(line: n, reason: "nome «\(id)»: solo lettere minuscole, cifre, punto e trattino basso")
                }
                guard seen.insert(id).inserted else { throw CopioneError(line: n, reason: "nome «\(id)» ripetuto") }
                currentId = id
                currentStart = n
                continue
            }
            if line.hasPrefix("## ") || line.hasPrefix("# ") {
                try close()
                continue
            }
            guard line.hasPrefix("- "), currentId != nil else { continue }
            let body = line.dropFirst(2)
            guard let colon = body.range(of: ": ") else {
                throw CopioneError(line: n, reason: "manca «variante: testo»")
            }
            let keyText = String(body[body.startIndex..<colon.lowerBound])
            guard let key = CopioneKey.parse(keyText) else {
                throw CopioneError(line: n, reason: "variante «\(keyText)» sconosciuta")
            }
            if currentLines.contains(where: { $0.key == key }) {
                throw CopioneError(line: n, reason: "variante «\(key)» ripetuta nella stessa frase")
            }
            let value = String(body[colon.upperBound...]).trimmingCharacters(in: .whitespaces)
            if value == nothingMarker {
                currentLines.append(CopioneLine(key: key, audioText: nil, lineNumber: n))
                continue
            }
            guard !value.isEmpty else { throw CopioneError(line: n, reason: "testo vuoto") }
            var depth = 0
            for ch in value {
                if ch == "[" { depth += 1; if depth > 1 { throw CopioneError(line: n, reason: "parentesi quadre una dentro l'altra") } }
                if ch == "]" { depth -= 1; if depth < 0 { throw CopioneError(line: n, reason: "parentesi quadra chiusa senza aprirla") } }
            }
            guard depth == 0 else { throw CopioneError(line: n, reason: "parentesi quadra aperta e mai chiusa") }
            guard !displayText(value).isEmpty else { throw CopioneError(line: n, reason: "la riga ha solo tag, nessun testo") }
            currentLines.append(CopioneLine(key: key, audioText: value, lineNumber: n))
        }
        try close()
        return Copione(clips: clips)
    }

    /// Il copione delle risorse del pacchetto.
    public static func bundled() throws -> Copione {
        guard let url = Bundle.module.url(forResource: "COPIONE", withExtension: "md") else {
            throw CopioneError(line: 0, reason: "il copione non è fra le risorse")
        }
        return try parse(String(contentsOf: url, encoding: .utf8))
    }
}
