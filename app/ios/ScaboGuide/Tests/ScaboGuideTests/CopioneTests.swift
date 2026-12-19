//
//  CopioneTests.swift
//  ScaboGuideTests — il copione: si legge senza errori, ogni frase che i percorsi chiamano esiste e si dice dove serve, nessuna
//  frase resta orfana, i tag sono quelli ammessi, e ogni riga ha il suo file audio nato da QUEL testo (manifesto).
//

import XCTest
@testable import ScaboGuide

final class CopioneTests: XCTestCase {

    private let allVariants: [GuideVariant] = GuidePlatform.allCases.flatMap { p in
        [GuideVariant(platform: p, voiceOver: true), GuideVariant(platform: p, voiceOver: false)]
    }

    func testBundledCopioneParses() throws {
        let c = try Copione.bundled()
        XCTAssertGreaterThan(c.clips.count, 40)
        XCTAssertGreaterThan(c.recordedLines.count, 60)
    }

    func testEveryClipCalledByTheFlowsExists() throws {
        let c = try Copione.bundled()
        for platform in GuidePlatform.allCases {
            let variants = allVariants.filter { $0.platform == platform }
            for step in GuideFlows.steps(for: platform) {
                for id in step.allClipIds(variants: variants) {
                    XCTAssertNotNil(c.clip(id), "\(platform) passo «\(step.id)»: la frase «\(id)» non è nel copione")
                }
            }
        }
        for id in GuideFlows.Clips.all {
            XCTAssertNotNil(c.clip(id), "la frase d'imprevisto «\(id)» non è nel copione")
        }
    }

    func testNoOrphanClips() throws {
        let c = try Copione.bundled()
        var used = Set(GuideFlows.Clips.all)
        for platform in GuidePlatform.allCases {
            let variants = allVariants.filter { $0.platform == platform }
            for step in GuideFlows.steps(for: platform) { used.formUnion(step.allClipIds(variants: variants)) }
        }
        for clip in c.clips {
            // La versione «per la prima volta» (`<nome>.prima`) e le forme per il posto (`<nome>.fra_i_comandi`, `<nome>.altrove`) sono
            // usate se è usata la loro frase.
            let suffix = Copione.firstMentionSuffix
            let first = clip.id.hasSuffix(suffix) ? String(clip.id.dropLast(suffix.count)) : clip.id
            let base = Copione.placeless(first)
            XCTAssertTrue(used.contains(base), "la frase «\(clip.id)» non la chiama nessun passo")
            if base != clip.id {
                XCTAssertNotNil(c.clip(base), "la versione «\(clip.id)» non ha la sua frase")
            }
        }
    }

    /// Le forme per il posto (giro del 19 dicembre 2026): chi è già fra i comandi non si sente chiedere lo scrub, e la frase gli dice che ci
    /// è già; ogni forma ha la sua frase, e c'è dove c'è la frase (iPhone e iPad con VoiceOver).
    func testPlaceFormsSayWhereThePersonIs() throws {
        let c = try Copione.bundled()
        var forms = 0
        for platform in [GuidePlatform.iphone, .ipad] {
            let variant = GuideVariant(platform: platform, voiceOver: true)
            for clip in c.clips where Copione.placeSuffixes.contains(where: clip.id.hasSuffix) {
                forms += 1
                let base = Copione.placeless(clip.id)
                XCTAssertNotNil(c.resolve(base, for: variant), "«\(clip.id)»: la sua frase non c'è su \(platform)")
                let text = try XCTUnwrap(c.resolve(clip.id, for: variant)?.displayText, "«\(clip.id)» manca su \(platform)")
                if clip.id.hasSuffix(Copione.inTheCommandsSuffix) {
                    XCTAssertFalse(text.lowercased().contains("scrub"), "«\(clip.id)» è per chi è già fra i comandi: non chiede lo scrub")
                    XCTAssertTrue(text.contains("fra i comandi"), "«\(clip.id)» dice alla persona che è già fra i comandi")
                }
            }
        }
        XCTAssertGreaterThanOrEqual(forms, 14, "sette forme, su iPhone e su iPad")
    }

    /// Lo scrub: la forma completa («lo strofinamento a due dita, detto anche scrub») nella prima spiegazione e in ogni versione
    /// «per la prima volta»; altrove, dopo, solo «scrub» (correzione del maintainer, 14 dicembre 2026).
    func testScrubIsNamedInFullOnlyWhereItCanBeTheFirstMention() throws {
        let c = try Copione.bundled()
        let full = "strofinamento a due dita, detto anche scrub"
        for clip in c.clips {
            for line in clip.lines {
                guard let text = line.audioText?.lowercased(), text.contains("scrub") || text.contains("strofinamento") else { continue }
                if clip.id == "lettore.zeta.istruzione" || clip.id.hasSuffix(Copione.firstMentionSuffix) {
                    XCTAssertTrue(text.contains(full), "«\(clip.id)» deve dire la forma completa")
                } else {
                    XCTAssertFalse(text.contains("strofinamento"), "«\(clip.id)» dice solo «scrub»")
                }
            }
        }
    }

    /// Le versioni «per la prima volta» valgono solo su iPhone e iPad con VoiceOver (altrove lo scrub non si nomina), e ogni
    /// frase che nomina lo scrub, tranne la prima spiegazione, ne ha una: dopo una ripresa può essere la prima a nominarlo.
    func testFirstMentionVersionsOnlyOnIOSWithVoiceOver() throws {
        let c = try Copione.bundled()
        for clip in c.clips where clip.id.hasSuffix(Copione.firstMentionSuffix) {
            for v in allVariants {
                let resolved = c.resolve(clip.id, for: v)
                if v.platform != .mac && v.voiceOver {
                    XCTAssertNotNil(resolved, "«\(clip.id)» manca per \(v)")
                } else {
                    XCTAssertNil(resolved, "«\(clip.id)» non deve valere per \(v)")
                }
            }
        }
        for clip in c.clips where !clip.id.hasSuffix(Copione.firstMentionSuffix) && clip.id != "lettore.zeta.istruzione" {
            let names = clip.lines.contains { ($0.audioText ?? "").lowercased().contains("scrub") }
            if names {
                XCTAssertNotNil(c.clip(clip.id + Copione.firstMentionSuffix), "«\(clip.id)» nomina lo scrub: serve la sua versione .prima")
            }
        }
    }

    /// Ogni passo che vale in una variante dice qualcosa entrando, e un passo che aspetta un'azione ha la sua conferma.
    func testEveryApplicableStepSpeaksInEveryVariant() throws {
        let c = try Copione.bundled()
        for v in allVariants {
            for step in GuideFlows.steps(for: v.platform) where step.applies(v) {
                let intro = step.intro(v, GuideObservation()).compactMap { c.resolve($0, for: v) }
                XCTAssertFalse(intro.isEmpty, "\(v): il passo «\(step.id)» non dice nulla entrando")
                if step.done != nil && step.id != "importa" {
                    let confirm = step.confirm.compactMap { c.resolve($0, for: v) }
                    XCTAssertFalse(confirm.isEmpty, "\(v): il passo «\(step.id)» non ha conferma")
                }
                if let r = step.reminder {
                    XCTAssertNotNil(c.resolve(r, for: v), "\(v): il passo «\(step.id)» non ha promemoria («\(r)»)")
                }
            }
            for id in [GuideFlows.Clips.resume, GuideFlows.Clips.reopened, GuideFlows.Clips.voiceOverOff,
                       GuideFlows.Clips.voiceOverOn, GuideFlows.Clips.exit, GuideFlows.Clips.importFailed,
                       GuideFlows.Clips.goodbye, GuideFlows.Clips.documentClosed] {
                XCTAssertNotNil(c.resolve(id, for: v), "\(v): manca la frase d'imprevisto «\(id)»")
            }
        }
    }

    /// I tag sono pochi e da un elenco chiuso: un refuso in un tag si leggerebbe ad alta voce. Il maintainer, dopo i campioni
    /// del 14 dicembre, ha scartato i tag di tono e di pausa (campioni 04, 08, 11): resta [warmly], al saluto e alla chiusura.
    func testTagsAreFromTheClosedList() throws {
        let allowed: Set<String> = ["warmly"]
        let c = try Copione.bundled()
        var tagged = 0
        for line in c.recordedLines {
            var tags: [String] = []
            var cur: String? = nil
            for ch in line.audioText {
                if ch == "[" { cur = ""; continue }
                if ch == "]" { if let t = cur { tags.append(t) }; cur = nil; continue }
                if cur != nil { cur!.append(ch) }
            }
            if !tags.isEmpty { tagged += 1 }
            for t in tags { XCTAssertTrue(allowed.contains(t), "«\(line.clipId)» (\(line.key)): tag «\(t)» fuori elenco") }
        }
        XCTAssertLessThan(Double(tagged) / Double(c.recordedLines.count), 0.25, "pochi tag, solo dove servono")
    }

    /// Le righe stanno in misura: nessuna frase troppo lunga per una persona che ascolta.
    func testLinesAreNotTooLong() throws {
        for line in try Copione.bundled().recordedLines {
            XCTAssertLessThanOrEqual(line.displayText.count, 420, "«\(line.clipId)» (\(line.key)) troppo lunga")
        }
    }

    func testVariantSearchOrder() throws {
        let text = """
        ### `prova.uno`
        - tutti: A
        - iOS: B
        - iPad con VoiceOver: C
        - Mac: (niente)
        """
        let c = try Copione.parse(text)
        XCTAssertEqual(c.resolve("prova.uno", for: GuideVariant(platform: .ipad, voiceOver: true))?.audioText, "C")
        XCTAssertEqual(c.resolve("prova.uno", for: GuideVariant(platform: .ipad, voiceOver: false))?.audioText, "B")
        XCTAssertEqual(c.resolve("prova.uno", for: GuideVariant(platform: .iphone, voiceOver: true))?.audioText, "B")
        XCTAssertNil(c.resolve("prova.uno", for: GuideVariant(platform: .mac, voiceOver: true)))
        XCTAssertEqual(c.resolve("prova.uno", for: GuideVariant(platform: .ipad, voiceOver: true))?.audioFileName,
                       "prova.uno__ipad-vo.m4a")
    }

    func testDisplayTextDropsTags() {
        XCTAssertEqual(Copione.displayText("[warmly] Ciao.  [short pause] Ecco."), "Ciao. Ecco.")
        XCTAssertEqual(Copione.displayText("Senza tag."), "Senza tag.")
    }

    func testParserRejectsMalformedCopione() {
        let cases: [(String, String)] = [
            ("### `a.b`\n- Android: x", "sconosciuta"),
            ("### `a.b`\n- tutti: x\n### `a.b`\n- tutti: y", "ripetuto"),
            ("### `a.b`\n- tutti: [warmly ciao", "aperta"),
            ("### `a.b`\n- tutti: [warmly]", "solo tag"),
            ("### `a.b`\n- tutti: x\n- tutti: y", "ripetuta"),
            ("### `A.b`\n- tutti: x", "minuscole"),
            ("### `a.b`\n", "non ha righe"),
        ]
        for (text, reason) in cases {
            XCTAssertThrowsError(try Copione.parse(text), text) { error in
                XCTAssertTrue("\(error)".contains(reason), "«\(text)»: \(error)")
            }
        }
    }

    /// Ogni riga registrata ha il suo file, e il file è nato dal testo di adesso (il manifesto ne tiene l'impronta): un
    /// copione corretto senza rigenerare l'audio fa fallire questa prova.
    func testEveryRecordedLineHasItsAudioFromTheCurrentText() throws {
        let c = try Copione.bundled()
        let manifest = try XCTUnwrap(GuideAudioLibrary.manifest(), "manca Audio/manifesto.json")
        let dir = try XCTUnwrap(GuideAudioLibrary.directory)
        var names = Set<String>()
        for line in c.recordedLines {
            let name = line.audioFileName
            names.insert(name)
            XCTAssertTrue(FileManager.default.fileExists(atPath: dir.appendingPathComponent(name).path), "manca il file \(name)")
            let entry = manifest.voci[name]
            XCTAssertNotNil(entry, "\(name) non è nel manifesto")
            XCTAssertEqual(entry?.impronta, GuideAudioManifest.fingerprint(line.audioText),
                           "\(name): l'audio è nato da un testo diverso da quello del copione (rigenerare)")
            XCTAssertGreaterThan(entry?.durataMs ?? 0, 300, "\(name): durata sospetta")
        }
        // Nessun file in più (un audio orfano peserebbe sull'app per niente).
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path).filter { $0.hasSuffix(".m4a") }
        for f in files { XCTAssertTrue(names.contains(f), "file audio orfano: \(f)") }
        XCTAssertEqual(Set(manifest.voci.keys), names, "il manifesto non corrisponde alle righe del copione")
    }
}
