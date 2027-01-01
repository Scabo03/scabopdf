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
//  - il segno meno è un meno in un conto o davanti a un numero negativo; stampato al posto di un trattino («pp. 120−135», fra due parole) resta un trattino;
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

    /// «metri quadrati», «chilometri cubi»: `prefix` è «k», «d», «c», «m», o niente.
    func area(_ prefix: Unicode.Scalar?, cubic: Bool) -> String {
        let k = prefix.flatMap { Array("kdcm".unicodeScalars).firstIndex(of: $0) }.map { $0 + 1 } ?? 0
        let unit = [["metri", "chilometri", "decimetri", "centimetri", "millimetri"], ["meters", "kilometers", "decimeters", "centimeters", "millimeters"],
                    ["mètres", "kilomètres", "décimètres", "centimètres", "millimètres"], ["meter", "kilometer", "dezimeter", "zentimeter", "millimeter"],
                    ["metros", "kilómetros", "decímetros", "centímetros", "milímetros"]][column][k]
        switch column {
        case 0: return unit + (cubic ? " cubi" : " quadrati")
        case 1: return (cubic ? "cubic " : "square ") + unit
        case 2: return unit + (cubic ? " cubes" : " carrés")
        case 3: return (cubic ? "Kubik" : "Quadrat") + unit
        default: return unit + (cubic ? " cúbicos" : " cuadrados")
        }
    }

    /// Le parole di una lettera sola: «− i beni» non è un conto.
    func isOneLetterWord(_ u: Unicode.Scalar) -> Bool { ["aeioèéàòìEÈ", "aiAI", "aàyôAÀY", "", "aeouyAEOUY"][column].unicodeScalars.contains(u) }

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
    /// Il testo ha un segno d'operazione o una lettera di formula: un esponente dopo un numero è un esponente.
    private let isFormula: Bool
    /// Il testo ha caselle piene e vuote: si nominano tutte, anche quelle che sembrano il pallino di una voce («■ sì □ no»).
    private let hasBoxes: Bool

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
        hasBoxes = chars.contains { "■◼".unicodeScalars.contains($0) } && chars.contains { "□◻".unicodeScalars.contains($0) }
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
            case 0x2217:
                // «∗ ∗ ∗» è un fregio fra due paragrafi: si dice una volta. Fra due grandezze è una moltiplicazione.
                if let p = near(i, -1), p.spaced, chars[p.index] == u { break }
                if let p = near(i, -1), let n = near(i, 1), p.spaced, n.spaced, (isQuantity(p.index, -1) && isQuantity(n.index, 1)) || isInACount(i) { say(names.times) } else { say(names.star) }
            case 0x6D, 0x6B, 0x63, 0x64:
                if let a = area(at: i) { say(a.name); i = a.end; continue }
                copy(u)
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
                if let n = names.sign(u) { say(n) } else if let n = names.alone(u), hasBoxes || !isBullet(i) { say(n) } else { copy(u) }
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

    private func isNumber(_ i: Int) -> Bool { chars[i].properties.numericType != nil }

    private func isOperator(_ u: Unicode.Scalar) -> Bool { "=<>+×÷".unicodeScalars.contains(u) || ((0x2200...0x22FF).contains(u.value) && u.value != 0x2212 && u.value != 0x2217) }

    /// Una grandezza: un numero, una lettera per conto suo che non è una parola, una parentesi.
    private func isQuantity(_ i: Int, _ step: Int) -> Bool {
        isNumber(i) || (isSymbol(i) && (fromFormula.contains(i) || !names.isOneLetterWord(chars[i]))) || (step < 0 ? ")]%" : "([").unicodeScalars.contains(chars[i])
    }

    /// Un meno o un trattino: il PDF stampa lo stesso segno. Nel dubbio è un trattino, che le voci non dicono: un «meno» di troppo in una citazione si sente, e confonde.
    private func isMinus(_ i: Int) -> Bool {
        if isGrade(i) { return true }
        guard let n = near(i, 1) else { return false }
        let next = chars[n.index]
        let isAmount = isNumber(n.index) || "€$£(∑√Δ∞−+.".unicodeScalars.contains(next)
        guard let p = near(i, -1) else { return !n.spaced && (isAmount || isQuantity(n.index, 1)) || !chars.contains { $0.properties.isAlphabetic } }
        let before = chars[p.index]
        // Dopo un segno d'operazione non può essere un trattino.
        if isOperator(before) { return true }
        // Attaccato a ciò che segue e staccato da ciò che precede è un numero negativo, o una grandezza negativa: «rende −5%», «31 −12», «, −C».
        let isNegative = !n.spaced && (isAmount || isQuantity(n.index, 1))
        // Dopo la fine di una voce («…; − t.u. …») è il trattino di quella dopo.
        if ";:.,".unicodeScalars.contains(before) { return fromFormula.contains(n.index) || isNegative }
        if before == "(", next == ")" { return true }   // «50 (−)»: il segno per conto suo
        if "([{/|«“\"".unicodeScalars.contains(before) { return isAmount || isQuantity(n.index, 1) }
        if p.spaced, isNegative { return true }
        if isInACount(i) { return true }
        if isCitation(p.index) { return false }
        let left = token(at: p.index), right = token(at: n.index), isClosed = ")]%".unicodeScalars.contains(before)
        if !p.spaced, !n.spaced {
            // «t−1», «x−y», «Δ−AB», «(a + b)−3»; non «10−K», «10b−5», «US−EU», «G−8».
            if (0x370...0x3FF).contains(before.value) || fromFormula.contains(p.index) { return true }
            let isSmall = isClosed || (isSymbol(p.index) && !names.isOneLetterWord(before) && (!before.properties.isUppercase || "NTKX".unicodeScalars.contains(before)))
            return isSmall && (isAmount || isQuantity(n.index, 1))
        }
        // Due importi: «120 − 135», «1990 − 1995» e «1998 − 99» sono un intervallo, «10 − 4» e «100 € − 20 €» un conto. «12 − 1. Il molo» è un comma.
        if let a = amount(endingAt: p.index), let b = amount(startingAt: n.index) {
            return a.value >= b.value && !((1_000...2_100).contains(a.value) && b.value < 100) && !isItemNumber(endingAt: b.end)
        }
        if isAmount {
            // «ABC − 0,4%», «P0 − 1», «(a + b) − 3», «un saldo di − 15 milioni».
            return isClosed || isVariable(left, at: p.index, maximum: 6) || Self.introducesAnAmount.contains(left.lowercased())
        }
        if ["max", "min", "log", "ln", "exp", "var", "cov"].contains(right.lowercased()), n.index + right.unicodeScalars.count < chars.count,
           chars[n.index + right.unicodeScalars.count] == "(" { return true }
        // Due grandezze: «x − y», «Rm − Rf», «ABCD − g», «1 − Tc». Una delle due dev'essere proprio una variabile: «US − EU» e «CONSOB − BANCA» no.
        let isLeft = isClosed || isNumber(p.index) || isVariable(left, at: p.index, maximum: 5) || left.count == 1
        let isRight = isVariable(right, at: n.index, maximum: 5) || isQuantity(n.index, 1)
        return isLeft && isRight && (isSmallVariable(right, at: n.index) || (isSmallVariable(left, at: p.index) && !names.isOneLetterWord(next)))
    }

    /// «BBB−»: il segno di un giudizio, attaccato alla sua sigla e a nient'altro.
    private func isGrade(_ i: Int) -> Bool {
        guard i > 0, !(i + 1 < chars.count && (isLetter(i + 1) || isNumber(i + 1))) else { return false }
        return ["A", "AA", "AAA", "B", "BB", "BBB", "C", "CC", "CCC", "D"].contains(token(at: i - 1))
    }

    /// Una variabile: una lettera che non è una parola, una lettera con un indice («P0», «Rm», «St»).
    private func isSmallVariable(_ word: String, at i: Int) -> Bool {
        let u = Array(word.unicodeScalars)
        guard let first = u.first, first.properties.isAlphabetic else { return false }
        if u.count == 1 { return isQuantity(i, 1) || fromFormula.contains(i) }
        if u.count <= 3, u.dropFirst().allSatisfy({ $0.properties.numericType != nil }) { return true }
        return u.count == 2 && first.properties.isUppercase && !u[1].properties.isUppercase && !Self.shortWords.contains(word.lowercased())
    }

    /// Una variabile, o una sigla fino a `maximum` lettere. Un numero romano è una sigla solo se è di una lettera.
    private func isVariable(_ word: String, at i: Int, maximum: Int) -> Bool {
        if isSmallVariable(word, at: i) { return true }
        guard word.count >= 2, word.count <= maximum, word.contains(where: \.isLetter), word == word.uppercased() else { return false }
        return !word.allSatisfy { "IVXLCDM".contains($0) }
    }

    /// «pp. 345 − 7», «art. 12 − 1», «sez. I − 12 marzo», «lett. a − b», «a) − c)»: la parola prima del numero, della cifra romana o della lettera dice che è una citazione.
    private func isCitation(_ i: Int) -> Bool {
        var j = i
        if chars[i] == ")" {
            // «a)» apre una voce: la sua parentesi è solo chiusa.
            guard i > 0, isLetter(i - 1) || isNumber(i - 1) else { return false }
            j = i - 1
            while j > 0, isLetter(j - 1) || isNumber(j - 1) { j -= 1 }
            return !(j > 0 && chars[j - 1] == "(") && i - j <= 3 && !chars[..<j].contains("(")
        }
        guard isLetter(i) || isNumber(i) else { return false }
        while j > 0, isLetter(j - 1) || isNumber(j - 1) { j -= 1 }
        j -= 1
        while j >= 0, chars[j].properties.isWhitespace || chars[j] == "." { j -= 1 }
        guard j >= 0 else { return false }
        return chars[j] == "§" || Self.citationWords.contains(token(at: j).lowercased())
    }

    private static let citationWords: Set<String> = [
        "p", "pp", "pag", "pagg", "pagina", "pagine", "n", "nn", "nr", "num", "numero", "numeri", "art", "artt", "articolo", "articoli", "s", "ss", "vol", "voll", "cap", "capp",
        "capitolo", "sez", "sezione", "tit", "titolo", "capo", "parte", "libro", "lett", "lettera", "lettere", "c", "co", "comma", "commi", "punto", "punti", "nota", "note", "tab",
        "tabella", "fig", "figura", "form", "rule", "rules", "section", "sections", "sec", "article", "articles", "nos", "page", "pages", "chapter", "ch", "part", "title",
        "table", "figure", "note", "notes", "let", "letter", "letters", "abs", "abschnitt", "artikel", "seite", "chap", "chapitre", "alinéa", "apartado", "capítulo", "pág", "artículo",
    ]
    private static let introducesAnAmount: Set<String> = [
        "di", "a", "da", "pari", "è", "era", "variazione", "saldo", "rendimento", "of", "to", "by", "at", "is", "was", "change", "return", "de", "à", "est", "von", "auf", "um", "ist", "es",
    ]
    /// Parole di due lettere che cominciano con la maiuscola a inizio frase: non sono variabili.
    private static let shortWords: Set<String> = [
        "il", "la", "lo", "le", "li", "gli", "di", "da", "de", "du", "ma", "no", "se", "si", "un", "in", "ad", "ed", "od", "al", "ai", "su", "tu", "io", "ne", "ci", "vi", "mi", "ti", "re", "va",
        "of", "on", "at", "by", "to", "we", "it", "he", "if", "is", "as", "an", "so", "mr", "dr", "or", "up", "us", "my", "me", "do", "go", "be", "am", "no", "et", "en", "au", "ou", "ce", "ne",
        "on", "sa", "es", "el", "tu", "su", "lo", "me", "yo", "ya", "er", "im", "zu", "wo", "ob", "um", "ab", "da", "du", "uk", "eu", "ue",
    ]

    /// Un importo che finisce in `i`: «100», «8.000», «100 €».
    private func amount(endingAt i: Int) -> (value: Int, end: Int)? {
        var k = i
        if "€$£".unicodeScalars.contains(chars[i]), let q = near(i, -1) { k = q.index }
        guard isNumber(k), token(at: k).allSatisfy(\.isNumber) else { return nil }
        return (number(endingAt: k), i)
    }

    /// Un importo che comincia in `i`: «20», «€ 20»; `end`: dove finiscono le cifre.
    private func amount(startingAt i: Int) -> (value: Int, end: Int)? {
        var k = i
        if "€$£".unicodeScalars.contains(chars[i]), let q = near(i, 1) { k = q.index }
        guard isNumber(k), token(at: k).allSatisfy(\.isNumber) else { return nil }
        var end = k
        while end + 1 < chars.count, isNumber(end + 1) || isThousands(end + 1) { end += 1 }
        return (number(startingAt: k), end)
    }

    /// «1. Il molo»: un numero col suo punto, e poi una maiuscola.
    private func isItemNumber(endingAt i: Int) -> Bool {
        guard i + 1 < chars.count, chars[i + 1] == ".", let n = near(i + 1, 1), n.spaced else { return false }
        return chars[n.index].properties.isUppercase
    }

    /// In un conto: entro quattro parole, di qua o di là, c'è un segno d'operazione, senza la fine di una frase in mezzo («attivo − passivo = capitale»).
    private func isInACount(_ i: Int) -> Bool {
        func meets(_ step: Int) -> Bool {
            var j = i + step, words = 0
            while chars.indices.contains(j) {
                let u = chars[j]
                if isOperator(u) { return true }
                if ";:!?…«»“”\"".unicodeScalars.contains(u) { return false }
                if u == "." || u == ",", !(j > 0 && j + 1 < chars.count && isNumber(j - 1) && isNumber(j + 1)) { return false }
                if u.properties.isWhitespace, chars.indices.contains(j - step), !chars[j - step].properties.isWhitespace, j - step != i { words += 1 }
                if words > 4 { return false }
                j += step
            }
            return false
        }
        return meets(-1) || meets(1)
    }

    /// La parola, di lettere e cifre, che passa per `i`.
    private func token(at i: Int) -> String {
        func isPart(_ j: Int) -> Bool { chars.indices.contains(j) && (isLetter(j) || isNumber(j)) }
        guard isPart(i) else { return "" }
        var a = i, b = i
        while isPart(a - 1) { a -= 1 }
        while isPart(b + 1) { b += 1 }
        return String(String.UnicodeScalarView(chars[a...b]))
    }

    private func number(endingAt i: Int) -> Int {
        var j = i
        while j > 0, isNumber(j - 1) || (isThousands(j - 1)) { j -= 1 }
        return number(startingAt: j)
    }

    /// Il punto di «8.000».
    private func isThousands(_ i: Int) -> Bool {
        chars[i] == "." && i > 0 && isNumber(i - 1) && i + 3 < chars.count && (1...3).allSatisfy { isNumber(i + $0) } && !(i + 4 < chars.count && isNumber(i + 4))
    }

    private func number(startingAt i: Int) -> Int {
        var j = i, n = 0
        while j < chars.count, j - i < 12 {
            if let d = chars[j].properties.numericValue { n = n * 10 + Int(d) } else if !isThousands(j) { break }
            j += 1
        }
        return n
    }

    /// «80 m²», «3 km³»: un'unità di misura, dopo un numero.
    private func area(at i: Int) -> (name: String, end: Int)? {
        guard i == 0 || !isLetter(i - 1), let p = near(i, -1), isNumber(p.index) else { return nil }
        let prefixed = i + 1 < chars.count && chars[i + 1] == "m"
        let m = prefixed ? i + 1 : i
        guard chars[m] == "m", m + 1 < chars.count, chars[m + 1].value == 0xB2 || chars[m + 1].value == 0xB3 else { return nil }
        return (names.area(prefixed ? chars[i] : nil, cubic: chars[m + 1].value == 0xB3), m + 2)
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
        // Accanto a una parola greca («το δίκαιο») anche una parola di una o due lettere è una parola.
        func isGreekWord(_ from: Int, _ step: Int) -> Bool {
            guard let n = near(from, step), isGreek(chars[n.index]) else { return false }
            var j = n.index, count = 0
            while chars.indices.contains(j), isGreek(chars[j]) { count += 1; j += step }
            return count >= 3
        }
        let inGreekText = isGreekWord(i, -1) || isGreekWord(end - 1, 1)
        let insideAWord = !inFormula && latin(i - 1) && (latin(i - 2) || latin(end))
        if !wordBefore, !insideAWord, !inGreekText, word.count <= 2 || inFormula, word.allSatisfy({ $0.value == 0xB5 || names.greek($0) != nil }) {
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

    /// Le lettere cirilliche che un carattere tipografico ha messo al posto di quelle latine o greche: disegnate sono uguali. Solo una o due, o in mezzo a lettere
    /// latine: una parola cirillica resta com'è («НАТО»).
    private mutating func cyrillic(at i: Int) -> Int {
        var end = i
        while end < chars.count, (0x400...0x45F).contains(chars[end].value) { end += 1 }
        let run = Array(chars[i..<end])
        let mixed = (i > 0 && isLetter(i - 1)) || (end < chars.count && isLetter(end))
        if run.count == 1, run[0] == "Ф" { say(names.greek("Φ") ?? "") } else if run.count <= 2 || mixed, run.allSatisfy({ Self.lookalikes[$0] != nil }) { run.forEach { copy(Self.lookalikes[$0]!) } } else { run.forEach { copy($0) } }
        return end
    }

    /// «lett. b²»: la lettera di un articolo, e il numero in alto è il richiamo di una nota.
    private func isLetteredItem(_ i: Int) -> Bool {
        var j = i - 1, word = ""
        while j >= 0, chars[j].properties.isWhitespace || chars[j] == "." { j -= 1 }
        while j >= 0, isLetter(j) { word = String(chars[j]) + word; j -= 1 }
        return ["lett", "lettera", "lettere", "let", "letter", "lit", "litt", "litera", "buchst", "buchstabe", "letra", "punto", "sub"].contains(word.lowercased())
    }

    private static let lookalikes: [Unicode.Scalar: Unicode.Scalar] = ["А": "A", "В": "B", "Е": "E", "К": "K", "М": "M", "Н": "H", "О": "O", "Р": "P", "С": "C", "Т": "T", "Х": "X"]

    /// Un esponente, dopo una variabile o una parentesi; dopo un numero, solo in una formula. Altrove può essere il richiamo di una nota: lo dice la voce.
    private mutating func superscript(_ u: Unicode.Scalar, _ i: Int) {
        let n = Int(u.properties.numericValue ?? 0)
        if let name = names.power(n), let p = near(i, -1), !p.spaced, !isLetteredItem(p.index),
           isSymbol(p.index) || (isFormula && (chars[p.index] == ")" || chars[p.index].properties.numericType != nil)) { say(name) } else { copy(u) }
    }
}
