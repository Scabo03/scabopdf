//
//  SpokenSigns.swift
//  ScaboCore
//
//  I SEGNI CHE LE VOCI NON SANNO DIRE (giro «la voce nei documenti inglesi e le note personali», 1 gennaio 2027; LAYER2 § 12.16, decisione 60). Le voci di
//  sistema saltano in silenzio quasi ogni segno poco usato: le lettere greche con le voci italiane, quelle degli alfabeti matematici con
//  tutte, il meno tipografico, le frecce, «minore o uguale», e spezzano una parola stampata con una legatura («eﬃcace» si sente «e cace»). Chi ascolta
//  perde un pezzo di frase senza saperlo. Qui ogni segno ha un nome, nella lingua dell'elemento.
//
//  Cambia SOLO ciò che si dice: il testo del libro resta com'è, quindi la ricerca, le sottolineature e le impronte dei segnalibri non se ne accorgono. Vale subito
//  per tutti i libri, su iPhone, iPad e Mac, perché sta nella fonte unica del parlato.
//
//  Le regole:
//  - una parola greca resta una parola: si nominano le lettere da sole («α)», «σ²»), e le coppie senza accenti («αβ»);
//  - il segno meno è un meno davanti a un numero o dentro una formula; stampato al posto di un trattino resta un trattino;
//  - un pallino in testa a una voce d'elenco non si nomina (le voci lo saltano, ed è giusto); in una casella di tabella sì, perché lì è il contenuto;
//  - una lingua che non è fra le cinque in cui l'app sa nominare i segni non cambia niente.
//

import Foundation

public enum SpokenSigns {

    /// Il testo da dire, coi nomi dei segni nella lingua data (codice BCP 47). Il testo senza segni torna identico.
    public static func naming(_ text: String, language: String) -> String {
        guard mayName(text), let names = Names(language: language) else { return text }
        var speaker = Speaker(text, names)
        return speaker.run()
    }

    /// Falso se il testo non ha segni da nominare: la sua lingua, allora, non si cerca.
    public static func mayName(_ text: String) -> Bool { text.unicodeScalars.contains(where: isCandidate) }

    /// Quelli che possono avere un nome: si guarda ogni carattere di ogni elemento, quindi prima il caso comune.
    private static func isCandidate(_ u: Unicode.Scalar) -> Bool {
        let v = u.value
        if v < 0xA4 { return false }
        switch v {
        case 0xA4, 0xAF, 0xB1...0xB3, 0xB5, 0xB9, 0xD7, 0xF7, 0x2C7, 0x2D8, 0x338: return true
        case 0x370...0x3FF, 0x400...0x45F: return true
        case 0x2030, 0x2032, 0x2033, 0x2070...0x2079: return true
        case 0x2100...0x214F: return v != 0x2116 && v != 0x2122
        case 0x2153...0x215F, 0x2190...0x22FF, 0x25A0...0x27BF: return true
        case 0xFB00...0xFB06, 0xFFFD, 0x1D400...0x1D7FF: return true
        default: return false
        }
    }
}

/// I nomi in una lingua.
private struct Names {
    let column: Int

    /// Le lingue, nell'ordine delle colonne delle tabelle qui sotto.
    static let languages = ["it", "en", "fr", "de", "es"]

    /// La coda dei nomi inglesi di «≤» e «≥».
    static let orEqual = "or equal to"

    init?(language: String) {
        let base = language.lowercased().split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map(String.init) ?? ""
        guard let i = Names.languages.firstIndex(of: base) else { return nil }
        column = i
    }

    func greek(_ u: Unicode.Scalar) -> String? {
        // «Δ» è quasi sempre una variazione, e si dice «delta» e basta; le altre maiuscole si distinguono, perché in una formula sono un'altra cosa.
        if u == "Δ" { return Names.greek["δ"]?[column] }
        if let n = Names.greek[u] { return n[column] }
        guard let low = Names.variants[u] ?? u.properties.lowercaseMapping.unicodeScalars.first, low != u, let n = Names.greek[low] else { return nil }
        if Names.variants[u] != nil { return n[column] }
        switch column {
        case 0: return n[0] + " maiuscola"
        case 1: return "capital " + n[1]
        case 2: return n[2] + " majuscule"
        case 3: return "großes " + n[3]
        default: return n[4] + " mayúscula"
        }
    }

    func sign(_ u: Unicode.Scalar) -> String? { Names.signs[u]?[column] }
    func alone(_ u: Unicode.Scalar) -> String? { Names.alone[u]?[column] }
    var minus: String { ["meno", "minus", "moins", "minus", "menos"][column] }
    var times: String { ["per", "times", "fois", "mal", "por"][column] }
    var star: String { ["asterisco", "asterisk", "astérisque", "Sternchen", "asterisco"][column] }
    var defined: String { ["è definito come", "is defined as", "est défini comme", "ist definiert als", "se define como"][column] }
    var oneOver: String { ["uno fratto", "one over", "un sur", "eins durch", "uno partido por"][column] }
    var prime: String { ["primo", "prime", "prime", "Strich", "prima"][column] }
    var micro: String { ["micro", "micro", "micro", "Mikro", "micro"][column] }
    /// «al quadrato», «al cubo», «alla quarta»…
    func power(_ n: Int) -> String? {
        let words: [[String]] = [
            ["al quadrato", "squared", "au carré", "hoch zwei", "al cuadrado"], ["al cubo", "cubed", "au cube", "hoch drei", "al cubo"],
            ["alla quarta", "to the fourth", "puissance quatre", "hoch vier", "a la cuarta"], ["alla quinta", "to the fifth", "puissance cinq", "hoch fünf", "a la quinta"],
        ]
        return n >= 2 && n - 2 < words.count ? words[n - 2][column] : nil
    }

    static let greek: [Unicode.Scalar: [String]] = [
        "α": ["alfa", "alpha", "alpha", "Alpha", "alfa"], "β": ["beta", "beta", "bêta", "Beta", "beta"],
        "γ": ["gamma", "gamma", "gamma", "Gamma", "gamma"], "δ": ["delta", "delta", "delta", "Delta", "delta"],
        "ε": ["epsilon", "epsilon", "epsilon", "Epsilon", "épsilon"], "ζ": ["zeta", "zeta", "zêta", "Zeta", "dseta"],
        "η": ["eta", "eta", "êta", "Eta", "eta"], "θ": ["teta", "theta", "thêta", "Theta", "theta"],
        "ι": ["iota", "iota", "iota", "Iota", "iota"], "κ": ["kappa", "kappa", "kappa", "Kappa", "kappa"],
        "λ": ["lambda", "lambda", "lambda", "Lambda", "lambda"], "μ": ["mu", "mu", "mu", "Mü", "mu"],
        "ν": ["nu", "nu", "nu", "Nü", "nu"], "ξ": ["csi", "xi", "xi", "Xi", "xi"],
        "ο": ["omicron", "omicron", "omicron", "Omikron", "ómicron"], "π": ["pi greco", "pi", "pi", "Pi", "pi"],
        "ρ": ["ro", "rho", "rhô", "Rho", "ro"], "σ": ["sigma", "sigma", "sigma", "Sigma", "sigma"],
        "τ": ["tau", "tau", "tau", "Tau", "tau"], "υ": ["ipsilon", "upsilon", "upsilon", "Ypsilon", "ípsilon"],
        "φ": ["fi", "phi", "phi", "Phi", "fi"], "χ": ["chi", "chi", "khi", "Chi", "ji"],
        "ψ": ["psi", "psi", "psi", "Psi", "psi"], "ω": ["omega", "omega", "oméga", "Omega", "omega"],
    ]
    /// Le stesse lettere in un'altra forma.
    static let variants: [Unicode.Scalar: Unicode.Scalar] = ["ς": "σ", "ϐ": "β", "ϑ": "θ", "ϕ": "φ", "ϖ": "π", "ϰ": "κ", "ϱ": "ρ", "ϵ": "ε"]

    static let signs: [Unicode.Scalar: [String]] = [
        "±": ["più o meno", "plus or minus", "plus ou moins", "plus oder minus", "más o menos"],
        "∓": ["meno o più", "minus or plus", "moins ou plus", "minus oder plus", "menos o más"],
        "÷": ["diviso", "divided by", "divisé par", "geteilt durch", "dividido por"],
        "∑": ["sommatoria", "sum", "somme", "Summe", "sumatorio"],
        "∏": ["produttoria", "product", "produit", "Produkt", "productorio"],
        "√": ["radice quadrata di", "square root of", "racine carrée de", "Wurzel aus", "raíz cuadrada de"],
        "∛": ["radice cubica di", "cube root of", "racine cubique de", "Kubikwurzel aus", "raíz cúbica de"],
        "∞": ["infinito", "infinity", "infini", "unendlich", "infinito"],
        "∂": ["derivata parziale", "partial", "dérivée partielle", "partielle Ableitung", "derivada parcial"],
        "∇": ["nabla", "nabla", "nabla", "Nabla", "nabla"],
        "∫": ["integrale", "integral", "intégrale", "Integral", "integral"],
        "∀": ["per ogni", "for all", "pour tout", "für alle", "para todo"],
        "∃": ["esiste", "there exists", "il existe", "es existiert", "existe"],
        "∈": ["appartiene a", "is in", "appartient à", "Element von", "pertenece a"],
        "∉": ["non appartiene a", "is not in", "n'appartient pas à", "nicht Element von", "no pertenece a"],
        "∅": ["insieme vuoto", "empty set", "ensemble vide", "leere Menge", "conjunto vacío"],
        "∩": ["intersezione", "intersection", "intersection", "geschnitten mit", "intersección"],
        "∪": ["unione", "union", "union", "vereinigt mit", "unión"],
        "⊂": ["sottoinsieme di", "subset of", "sous-ensemble de", "Teilmenge von", "subconjunto de"],
        "⊆": ["sottoinsieme di", "subset of", "sous-ensemble de", "Teilmenge von", "subconjunto de"],
        "∧": ["e", "and", "et", "und", "y"], "∨": ["o", "or", "ou", "oder", "o"],
        "∴": ["quindi", "therefore", "donc", "daher", "por lo tanto"],
        "≤": ["minore o uguale a", "less than \(Names.orEqual)", "inférieur ou égal à", "kleiner oder gleich", "menor o igual que"],
        "≥": ["maggiore o uguale a", "greater than \(Names.orEqual)", "supérieur ou égal à", "größer oder gleich", "mayor o igual que"],
        "≪": ["molto minore di", "much less than", "très inférieur à", "viel kleiner als", "mucho menor que"],
        "≫": ["molto maggiore di", "much greater than", "très supérieur à", "viel größer als", "mucho mayor que"],
        "≈": ["circa uguale a", "approximately equal to", "environ égal à", "ungefähr gleich", "aproximadamente igual a"],
        "≅": ["circa uguale a", "approximately equal to", "environ égal à", "ungefähr gleich", "aproximadamente igual a"],
        "≃": ["circa uguale a", "approximately equal to", "environ égal à", "ungefähr gleich", "aproximadamente igual a"],
        "≠": ["diverso da", "not equal to", "différent de", "ungleich", "distinto de"],
        "≡": ["identico a", "identical to", "identique à", "identisch mit", "idéntico a"],
        "∝": ["proporzionale a", "proportional to", "proportionnel à", "proportional zu", "proporcional a"],
        "≔": ["è definito come", "is defined as", "est défini comme", "ist definiert als", "se define como"],
        "→": ["freccia", "arrow", "flèche", "Pfeil", "flecha"],
        "←": ["freccia a sinistra", "left arrow", "flèche vers la gauche", "Pfeil nach links", "flecha a la izquierda"],
        "↑": ["freccia in su", "up arrow", "flèche vers le haut", "Pfeil nach oben", "flecha hacia arriba"],
        "↓": ["freccia in giù", "down arrow", "flèche vers le bas", "Pfeil nach unten", "flecha hacia abajo"],
        "↔": ["freccia nei due versi", "two-way arrow", "flèche dans les deux sens", "Pfeil in beide Richtungen", "flecha en ambos sentidos"],
        "↗": ["freccia in salita", "rising arrow", "flèche montante", "steigender Pfeil", "flecha ascendente"],
        "↘": ["freccia in discesa", "falling arrow", "flèche descendante", "fallender Pfeil", "flecha descendente"],
        "⇒": ["doppia freccia", "double arrow", "double flèche", "Doppelpfeil", "doble flecha"],
        "⇔": ["doppia freccia nei due versi", "two-way double arrow", "double flèche dans les deux sens", "Doppelpfeil in beide Richtungen", "doble flecha en ambos sentidos"],
        "➔": ["freccia", "arrow", "flèche", "Pfeil", "flecha"], "➜": ["freccia", "arrow", "flèche", "Pfeil", "flecha"],
        "✓": ["segno di spunta", "check mark", "coche", "Häkchen", "marca de verificación"],
        "✔": ["segno di spunta", "check mark", "coche", "Häkchen", "marca de verificación"],
        "✗": ["crocetta", "cross mark", "croix", "Kreuzchen", "cruz"], "✘": ["crocetta", "cross mark", "croix", "Kreuzchen", "cruz"],
        "☐": ["casella vuota", "empty box", "case vide", "leeres Kästchen", "casilla vacía"],
        "☑": ["casella spuntata", "checked box", "case cochée", "angekreuztes Kästchen", "casilla marcada"],
        "☒": ["casella con la croce", "crossed box", "case avec croix", "Kästchen mit Kreuz", "casilla con cruz"],
        "★": ["stellina", "star", "étoile", "Stern", "estrella"], "☆": ["stellina vuota", "white star", "étoile vide", "leerer Stern", "estrella vacía"],
        // Il PDF non dice che segno è: lo si dice, perché chi ascolta sappia che lì c'è qualcosa.
        "\u{FFFD}": ["segno non leggibile", "unreadable sign", "signe illisible", "unlesbares Zeichen", "signo ilegible"],
        "¤": ["simbolo di valuta", "currency sign", "symbole monétaire", "Währungszeichen", "símbolo de moneda"],
        "‰": ["per mille", "per thousand", "pour mille", "Promille", "por mil"],
        "⅓": ["un terzo", "one third", "un tiers", "ein Drittel", "un tercio"], "⅔": ["due terzi", "two thirds", "deux tiers", "zwei Drittel", "dos tercios"],
        "⅕": ["un quinto", "one fifth", "un cinquième", "ein Fünftel", "un quinto"], "⅖": ["due quinti", "two fifths", "deux cinquièmes", "zwei Fünftel", "dos quintos"],
        "⅗": ["tre quinti", "three fifths", "trois cinquièmes", "drei Fünftel", "tres quintos"], "⅘": ["quattro quinti", "four fifths", "quatre cinquièmes", "vier Fünftel", "cuatro quintos"],
        "⅙": ["un sesto", "one sixth", "un sixième", "ein Sechstel", "un sexto"], "⅚": ["cinque sesti", "five sixths", "cinq sixièmes", "fünf Sechstel", "cinco sextos"],
        "⅛": ["un ottavo", "one eighth", "un huitième", "ein Achtel", "un octavo"], "⅜": ["tre ottavi", "three eighths", "trois huitièmes", "drei Achtel", "tres octavos"],
        "⅝": ["cinque ottavi", "five eighths", "cinq huitièmes", "fünf Achtel", "cinco octavos"], "⅞": ["sette ottavi", "seven eighths", "sept huitièmes", "sieben Achtel", "siete octavos"],
    ]

    /// I segni che sono un contenuto solo quando stanno per conto loro: in testa a una voce d'elenco sono il suo pallino.
    static let alone: [Unicode.Scalar: [String]] = {
        let full = ["cerchio pieno", "filled circle", "cercle plein", "voller Kreis", "círculo lleno"]
        let empty = ["cerchio vuoto", "empty circle", "cercle vide", "leerer Kreis", "círculo vacío"]
        let square = ["quadrato pieno", "filled square", "carré plein", "volles Quadrat", "cuadrado lleno"]
        let hollow = ["quadrato vuoto", "empty square", "carré vide", "leeres Quadrat", "cuadrado vacío"]
        return ["●": full, "⚫": full, "⬤": full, "○": empty, "⚪": empty, "◯": empty, "■": square, "▪": square, "◼": square, "□": hollow, "▫": hollow, "◻": hollow]
    }()
}

/// Una passata su un testo: i caratteri, e dove serve i nomi, con gli spazi attorno.
private struct Speaker {
    private var chars: [Unicode.Scalar] = []
    /// Le lettere di un alfabeto matematico: sono simboli anche quando diventano lettere comuni.
    private var fromFormula: Set<Int> = []
    private let names: Names
    private var out = String.UnicodeScalarView()
    /// Dopo un nome, una lettera o una cifra vuole uno spazio.
    private var afterName = false
    /// Il testo ha un uguale o una lettera di formula: un meno fra due parole è un meno.
    private let isFormula: Bool

    init(_ text: String, _ names: Names) {
        self.names = names
        for u in text.unicodeScalars {
            switch u.value {
            case 0xFB00...0xFB06:   // le legature tornano lettere: le voci spezzano la parola
                chars += String(u).decomposedStringWithCompatibilityMapping.unicodeScalars
            case 0x1D400...0x1D7FF, 0x2100...0x214F:
                let plain = String(u).decomposedStringWithCompatibilityMapping.unicodeScalars
                if plain.count == 1, let p = plain.first, p != u, p.properties.isAlphabetic || p.properties.numericType != nil {
                    fromFormula.insert(chars.count)
                    chars.append(p)
                } else { chars.append(u) }
            case 0x2206: chars.append("Δ")   // il segno d'incremento: stampato è la stessa lettera
            default: chars.append(u)
            }
        }
        isFormula = !fromFormula.isEmpty || chars.contains { "=≈≠≤≥∑√×⋅".unicodeScalars.contains($0) }
    }

    mutating func run() -> String {
        var i = 0
        while i < chars.count {
            let u = chars[i]
            switch u.value {
            case 0x370...0x3FF, 0xB5:
                i = greek(at: i)
                continue
            case 0x400...0x45F:
                i = cyrillic(at: i)
                continue
            case 0x2212: if isMinus(i) { say(names.minus) } else { copy(u) }
            case 0xD7, 0x22C5: say(names.times)
            case 0x2217: if near(i, -1)?.spaced == true, near(i, 1)?.spaced == true { say(names.times) } else { say(names.star) }
            case 0x338:   // una barra sopra il segno dopo («̸=») o quello prima: «diverso da»
                if i + 1 < chars.count, chars[i + 1] == "=" { say(names.sign("≠") ?? ""); i += 1 } else { copy(u) }
            case 0x3D where i + 1 < chars.count && chars[i + 1].value == 0x338: say(names.sign("≠") ?? ""); i += 1
            case 0x2236:   // «∶=» è una definizione; da solo, due punti
                if i + 1 < chars.count, chars[i + 1] == "=" { say(names.defined); i += 1 } else { copy(":") }
            case 0xB2, 0xB3, 0xB9, 0x2070...0x2079: superscript(u, i)
            case 0x215F: say(names.oneOver)
            case 0x2032:
                if let p = near(i, -1), !p.spaced, isSymbol(p.index), !(near(i, 1).map { !$0.spaced && isLetter($0.index) } ?? false) { say(names.prime) } else { copy(u) }
            case 0x2C7, 0xAF, 0x2D8:   // un accento stampato a parte, in mezzo a una parola: la voce la spezzerebbe
                if let p = near(i, -1), let n = near(i, 1), !p.spaced, !n.spaced, isLetter(p.index), isLetter(n.index) { break }
                copy(u)
            default:
                if let n = names.sign(u) { say(n) } else if let n = names.alone(u), !isBullet(i) { say(n) } else { copy(u) }
            }
            i += 1
        }
        return String(out)
    }

    // MARK: Scrivere

    private mutating func copy(_ u: Unicode.Scalar) {
        if afterName, u.properties.isAlphabetic || u.properties.numericType != nil || u.properties.generalCategory == .currencySymbol { out.append(" ") }
        afterName = false
        out.append(u)
    }

    private mutating func say(_ name: String) {
        if let last = out.last, !last.properties.isWhitespace, !"([{«“‘/".unicodeScalars.contains(last) { out.append(" ") }
        out.append(contentsOf: name.unicodeScalars)
        afterName = true
    }

    // MARK: Guardare attorno

    private func isLetter(_ i: Int) -> Bool { chars[i].properties.isAlphabetic }

    /// Il primo carattere che non è uno spazio, di qua o di là, e se in mezzo c'è uno spazio.
    private func near(_ i: Int, _ step: Int) -> (index: Int, spaced: Bool)? {
        var j = i + step, spaced = false
        while chars.indices.contains(j) {
            if !chars[j].properties.isWhitespace { return (j, spaced) }
            spaced = true
            j += step
        }
        return nil
    }

    /// Una lettera per conto suo (una variabile), greca o di un alfabeto matematico.
    private func isSymbol(_ i: Int) -> Bool {
        guard isLetter(i) else { return false }
        if fromFormula.contains(i) || (0x370...0x3FF).contains(chars[i].value) { return true }
        return !(i > 0 && isLetter(i - 1)) && !(i + 1 < chars.count && isLetter(i + 1))
    }

    /// Il pallino di una voce d'elenco: in testa all'elemento, o dopo la fine della voce prima, con del testo dopo. Un quadratino davanti a una parola lo è sempre.
    private func isBullet(_ i: Int) -> Bool {
        guard let n = near(i, 1), isLetter(n.index) || chars[n.index].properties.numericType != nil || "\"«“‘([".unicodeScalars.contains(chars[n.index]) else { return false }
        guard let p = near(i, -1) else { return true }
        return ";:.".unicodeScalars.contains(chars[p.index]) || "▪▫".unicodeScalars.contains(chars[i])
    }

    private func isMinus(_ i: Int) -> Bool {
        guard let n = near(i, 1) else { return false }
        let next = chars[n.index], before = near(i, -1).map { chars[$0.index] }
        if next.properties.numericType != nil || "€$£(∑√Δ∞−+.".unicodeScalars.contains(next) { return true }
        // Dopo la fine di una voce («…; − t.u. …») è il trattino di quella dopo.
        if let before, ";:.,".unicodeScalars.contains(before), !fromFormula.contains(n.index) { return false }
        // Fra due parole: un meno in una formula («attivo − passivo = …»), se no un trattino.
        return isSymbol(n.index) || (isFormula && before != nil)
    }

    // MARK: Lettere ed esponenti

    /// Una lettera greca sola, o due senza accenti (un prodotto); una parola greca resta com'è.
    private mutating func greek(at i: Int) -> Int {
        var end = i
        func isGreek(_ u: Unicode.Scalar) -> Bool { (0x370...0x3FF).contains(u.value) || (0x1F00...0x1FFF).contains(u.value) || (0x300...0x36F).contains(u.value) || u.value == 0xB5 }
        while end < chars.count, isGreek(chars[end]) { end += 1 }
        let word = Array(chars[i..<end])
        let wordBefore = i > 0 && ((0x1F00...0x1FFF).contains(chars[i - 1].value) || (0x300...0x36F).contains(chars[i - 1].value))
        let inFormula = (i..<end).allSatisfy(fromFormula.contains)
        // In mezzo a una parola latina («imµateriale») è uno sbaglio di chi ha riconosciuto la pagina: un nome la spezzerebbe ancora di più.
        func latin(_ j: Int) -> Bool { chars.indices.contains(j) && isLetter(j) && !fromFormula.contains(j) }
        let insideAWord = !inFormula && latin(i - 1) && (latin(i - 2) || latin(end))
        if !wordBefore, !insideAWord, word.count <= 2 || inFormula, word.allSatisfy({ $0.value == 0xB5 || names.greek($0) != nil }) {
            for (k, u) in word.enumerated() {
                if u.value == 0xB5 || u == "μ" {
                    // «µm», «μg»: un'unità di misura.
                    if word.count == 1, end < chars.count, "mgsLl".unicodeScalars.contains(chars[end]), !(end + 1 < chars.count && isLetter(end + 1)), i > 0,
                       near(i, -1).map({ chars[$0.index].properties.numericType != nil }) == true { say(names.micro) } else { say(names.greek("μ") ?? "") }
                } else if let n = names.greek(u) { say(n) }
                _ = k
            }
        } else { word.forEach { copy($0) } }
        return end
    }

    /// Le lettere cirilliche che un carattere tipografico ha messo al posto di quelle latine o greche: disegnate sono uguali. Una parola cirillica resta com'è.
    private mutating func cyrillic(at i: Int) -> Int {
        var end = i
        while end < chars.count, (0x400...0x45F).contains(chars[end].value) { end += 1 }
        let run = Array(chars[i..<end])
        if run.count == 1, run[0] == "Ф" { say(names.greek("Φ") ?? "") } else if run.allSatisfy({ Self.lookalikes[$0] != nil }) { run.forEach { copy(Self.lookalikes[$0]!) } } else { run.forEach { copy($0) } }
        return end
    }

    private static let lookalikes: [Unicode.Scalar: Unicode.Scalar] = ["А": "A", "В": "B", "Е": "E", "К": "K", "М": "M", "Н": "H", "О": "O", "Р": "P", "С": "C", "Т": "T", "Х": "X"]

    /// Un esponente, dopo una variabile o una parentesi; dopo un numero, solo in una formula. Altrove può essere il richiamo di una nota: lo dice la voce.
    private mutating func superscript(_ u: Unicode.Scalar, _ i: Int) {
        let n = Int(u.properties.numericValue ?? 0)
        if let name = names.power(n), let p = near(i, -1), !p.spaced,
           isSymbol(p.index) || (isFormula && (chars[p.index] == ")" || chars[p.index].properties.numericType != nil)) { say(name) } else { copy(u) }
    }
}
