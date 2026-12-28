//
//  SkippedPages.swift
//  ScaboCore
//
//  LE PAGINE CHE SI SALTANO INTERE: quando una pagina è davvero dell'editore, e quando è davvero un indice (giro «arretrati», 28 dicembre 2026).
//
//  Fino alla build 81 bastava una riga con un ISBN o con un «copyright» perché tutta la pagina non si leggesse, nel primo quarto del libro; e
//  bastavano tre righe coi puntini. Così sparivano pagine di contenuto che parlano di libri, la figura di un manuale con la sua fonte, la prima pagina di
//  un articolo col titolo e il sommario. La regola di prodotto: nel dubbio la pagina si legge. Una pagina dell'editore letta di troppo è un fastidio,
//  una pagina di contenuto persa è un difetto grave.
//
//  Contare le righe non basta: le vere pagine dell'editore ne hanno da 7 a 62, quelle di contenuto perse da 10 a 40. Le distingue di che cosa parlano. Nelle
//  43 pagine di testa dei due banchi (83 documenti) le righe d'editoria portano almeno il 47 per cento delle lettere, in quelle di contenuto al più il 28.
//

import Foundation

private func matches(_ re: NSRegularExpression, _ s: String) -> Bool { re.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s)) != nil }
private func letters(_ s: String) -> Int { s.reduce(0) { $1.isLetter || $1.isNumber ? $0 + 1 : $0 } }
private func letters(_ lines: some Sequence<LineSummary>) -> Int { lines.reduce(0) { $0 + letters($1.text) } }
private func pattern(_ p: String, _ options: NSRegularExpression.Options = [.caseInsensitive]) -> NSRegularExpression { try! NSRegularExpression(pattern: p, options: options) }

// MARK: - La pagina dell'editore

/// Quanta parte delle lettere della pagina deve stare in righe d'editoria.
let PUBLISHER_PAGE_MIN_SHARE = 0.35
/// Di quante cose diverse deve parlare (l'ISBN, i diritti, lo stampatore, l'indirizzo…).
let PUBLISHER_PAGE_MIN_KINDS = 3
/// La forma breve (il solo «©» col nome, la data dello stampatore, la quarta di copertina col solo codice): al più queste righe, e quasi solo d'editoria.
let PUBLISHER_SHORT_PAGE_MAX_LINES = 4
let PUBLISHER_SHORT_PAGE_MIN_SHARE = 0.8

/// Le parole di una pagina dell'editore, una riga per cosa. Mancano apposta quelle che un libro di diritto usa a ogni pagina (diritti, licenza,
/// autorizzazione, edizione, composizione, redazione, contrassegno): da sole non dicono niente.
private enum PublisherWord: Int, CaseIterable {
    case code, copyright, rights, copying, printing, making, publisher, edition, collecting, licence, library, contacts

    var regex: NSRegularExpression { Self.all[rawValue] }
    private static let all: [NSRegularExpression] = allCases.map { word in
        switch word {
        case .code: return pattern("\\b(?:ISBN|ISSN|EAN)\\b")
        case .copyright: return pattern("©|\\bcopyright\\b")
        case .rights: return pattern("diritti\\s+(?:sono\\s+)?riservati|sono\\s+riservati\\s+per|rights\\s+(?:are\\s+)?reserved|droits\\s+r[ée]serv|rechte\\s+vorbehalten|derechos\\s+reservados")
        case .copying: return pattern("\\bfotocopi|\\bmicrofilm|memorizzazione\\s+(?:elettronica|digitale)|\\breproduc(?:ed|tion|ing)\\b|\\breprint"
            + "|riproduzion[ei]\\s+(?:editorial|digital|totale|parziale|con\\s+qualsiasi|effettuat|(?:a|per|ad)\\s+uso)|(?:without|obtaining|written|express)\\s+(?:the\\s+)?(?:prior\\s+)?(?:written\\s+)?permission")
        case .printing: return pattern("finito\\s+di\\s+stampare|\\bstampat[oa]\\s+(?:da|in|presso|nel|su|a)\\b|\\bstampa\\s*:|\\btipografi|\\blitografi|\\bstampatre\\b|\\bprinted\\s+(?:in|by|and|on)\\b|\\btypeset"
            + "|\\bimprim[ée]\\b|\\bimpreso\\s+(?:en|por)\\b|\\bgedruckt\\b|d[ée]p[ôo]t\\s+l[ée]gal|dep[óo]sito\\s+legal")
        case .making: return pattern("\\bcomposizione\\s*:|\\bimpaginazione\\b|\\bfotocomposizione\\b|\\bprogetto\\s+grafico\\b|\\bcopertina\\b|\\bcover\\s+(?:design|image|photo|©)|\\bphoto\\s+credits?\\b|\\bredazione\\s*:")
        case .publisher: return pattern("\\beditor[ei]\\b|\\beditrice\\b|\\bedizioni\\b|\\bpublish(?:er|ers|ed|ing)\\b|\\bverlag\\b|\\b[ée]ditions\\b|cite\\s+this\\s+publication")
        case .edition: return pattern("\\bprima\\s+edizione\\b|\\bristamp[ae]\\b|\\bfirst\\s+(?:published|edition)\\b|\\bauflage\\b")
        case .collecting: return pattern("\\bS\\.?\\s?I\\.?\\s?A\\.?\\s?E\\b|\\bAIDRO\\b|\\bCLEAR[Ee]?di\\b")
        case .licence: return pattern("\\bcreative\\s+commons\\b|\\blicen[cs]ed?\\s+under\\b|\\blicenza\\s+d.uso\\b|(?:under|of|by)\\s+th(?:is|e)\\s+(?:terms\\s+of\\s+this\\s+)?licen[cs]e\\b|third.party\\s+material")
        case .library: return pattern("library\\s+of\\s+congress|british\\s+library|catalogu?ing.in.publication|catalogue\\s+record")
        // L'indirizzo vuole il nome della strada con la maiuscola e un numero civico: «nel corso del 2023» non lo è.
        case .contacts: return pattern("https?://|\\bwww\\.|\\S+@\\S+\\.\\w+|\\b(?:tel|fax)\\b\\.?\\s*[:.+\\d]"
            + "|\\b(?:via|viale|corso|piazza|largo|c\\.so|p\\.zza)\\s+(?:(?:di|del|della|dello|dei|degli|delle|de)\\s+)?(?-i:[A-ZÀ-Ý])[\\w.'’ ]{0,40}?,?\\s*(?:n\\.\\s*)?(?!(?:19|20)\\d\\d\\b)\\d{1,4}\\b")
        }
    }
}
private let printedByRegex = pattern("finito\\s+di\\s+stampare|\\bstampa\\s*:|\\bprinted\\s+(?:in|by)\\b")
/// Una riga di sole cifre, come quelle di un codice a barre o del prezzo.
private let digitsLineRegex = pattern("^[\\d\\s.,€-]+$")
/// Le parole che aprono il contenuto di un articolo: con loro la pagina si legge, per quanto lunga sia la licenza stampata accanto.
private let articleHeadRegex = pattern("^\\s*(?:abstract|riassunto|summary|keywords|parole\\s+chiave|introduzione|introduction)\\b\\s*(?:$|[:.—–-])")
/// Un ISBN in fondo a una riga che dice altro: la voce di una bibliografia.
private let citedCodeRegex = pattern("\\S.{24,}\\bISBN\\b")

/// Quanta parte delle lettere sta in righe d'editoria, e di quante cose diverse parlano. Una riga in mezzo a due righe d'editoria conta con loro: è lo
/// stesso capoverso andato a capo.
func publisherShare(_ content: [LineSummary]) -> (share: Double, kinds: Int) {
    let found = publisherWords(content)
    return (found.share, found.kinds.count)
}

private func publisherWords(_ content: [LineSummary]) -> (share: Double, kinds: Set<PublisherWord>) {
    var kinds: Set<PublisherWord> = []
    var own = content.map { line -> Bool in
        let found = PublisherWord.allCases.filter { matches($0.regex, line.text) }
        kinds.formUnion(found)
        return !found.isEmpty
    }
    for i in own.indices where kinds.contains(.code) && matches(digitsLineRegex, content[i].text) { own[i] = true }
    for i in own.indices.dropFirst().dropLast() where !own[i] && own[i - 1] && own[i + 1] { own[i] = true }
    let sizes = content.map { letters($0.text) }
    return (Double(zip(sizes, own).reduce(0) { $0 + ($1.1 ? $1.0 : 0) }) / Double(max(1, sizes.reduce(0, +))), kinds)
}

/// Vero se la pagina è dell'editore: porta uno dei suoi segni (`isFrontMatterColophon`), ha di che identificare il volume (il codice, un indirizzo, lo
/// stampatore) e parla soprattutto d'editoria. Una pagina sul diritto d'autore, un contratto di edizione, una bibliografia con gli ISBN non lo sono.
/// `inTail`: la zona in coda al libro, dove la pagina ha anche poche righe (`COLOPHON_MAX_CONTENT_LINES`).
func isPublisherPage(_ content: [LineSummary], inTail: Bool = false) -> Bool {
    guard isFrontMatterColophon(content), !inTail || content.count <= COLOPHON_MAX_CONTENT_LINES else { return false }
    guard !content.contains(where: { matches(articleHeadRegex, $0.text) }), content.filter({ matches(citedCodeRegex, $0.text) }).count < 3 else { return false }
    let (share, kinds) = publisherWords(content)
    if content.count <= PUBLISHER_SHORT_PAGE_MAX_LINES, share >= PUBLISHER_SHORT_PAGE_MIN_SHARE { return true }
    return share >= PUBLISHER_PAGE_MIN_SHARE && kinds.count >= PUBLISHER_PAGE_MIN_KINDS
        && (!kinds.isDisjoint(with: [.code, .contacts]) || content.contains { matches(printedByRegex, $0.text) })
}

// MARK: - L'indice

/// Un numero di pagina: cifre, un numero romano fino a novantanove (non «il» né «di», che finiscono le righe di un modulo), o la forma «A-3» delle appendici.
private let pageNumber = "(?:[A-Z]-)?\\d{1,4}|(?=[IVXL])(?:XC|XL|L?X{0,3})(?:IX|IV|V?I{0,3})|(?!li\\b)(?=[ivxl])(?:xc|xl|l?x{0,3})(?:ix|iv|v?i{0,3})"
private let pageNumberRegex = pattern("^(?:\(pageNumber))$", [])
/// Ciò che sta dopo i puntini di una voce d'indice: il suo numero di pagina, o più d'uno, o niente se il numero è finito in una riga sua. «1,250» è un importo.
private let indexTailRegex = pattern("^[\\s.\u{2026}\u{00B7})\\]]*(?:[»\"”]|pagg?\\.?|pp?\\.?)?\\s*(?!\\d{1,3}(?:,\\d{3})+\\s*$)(?:\(pageNumber))(?:\\s*[,;–-]\\s*(?:\(pageNumber)))*\\s*$", [])
/// Uno o più numeri di pagina soli nella loro riga.
private let bareNumberLineRegex = pattern("^\\s*(?:[»\"”]|pagg?\\.?|pp?\\.?)?\\s*(?:\(pageNumber))(?:\\s+(?:\(pageNumber)))*\\s*$", [])

/// Quante righe coi puntini sono voci d'indice: quelle seguite dal numero di pagina, più quelle senza, fin dove ci sono numeri di pagina soli nella loro
/// riga (il PDF li stacca). I puntini di un modulo in bianco, o le lacune di un'iscrizione, sono senza numeri.
func indexEntryCount(_ content: [LineSummary]) -> Int {
    var numbered = 0, others = 0, bare = 0
    for line in content {
        if let tail = textAfterLastIndexLeader(line.text) {
            if matches(indexTailRegex, tail) { numbered += 1 } else { others += 1 }
        } else if matches(bareNumberLineRegex, line.text) { bare += line.text.split(whereSeparator: \.isWhitespace).filter { matches(pageNumberRegex, String($0)) }.count }
    }
    return numbered + min(others, bare)
}

/// Quante lettere di prosa, e che parte della pagina, la salvano dall'essere un indice.
let INDEX_PAGE_PROSE_MIN_LETTERS = 300
let INDEX_PAGE_PROSE_MIN_SHARE = 0.5
private let sentenceEndRegex = pattern("[.:!?][»”\"’)\\]]*\\s*$")

/// Le lettere di prosa che non sono voci: le righe lunghe che la voce dopo non continua. In un indice di leggi una voce può essere lunga cinque righe, ma
/// arriva fino ai suoi puntini senza chiudere la frase; la prosa che sta sopra un listino la frase la chiude.
private func proseLettersOutsideEntries(_ content: [LineSummary]) -> Int {
    var out = 0, block = 0
    for line in content {
        if textAfterLastIndexLeader(line.text) != nil { block = 0; continue }
        let n = letters(line.text)
        block = n >= 40 ? block + n : 0
        if matches(sentenceEndRegex, line.text) { out += block; block = 0 }
    }
    return out
}

/// Vero se la pagina, che ha le sue tre voci coi puntini, è soprattutto prosa: un testo con dentro un piccolo listino.
func isProseWithAFewLeaders(_ content: [LineSummary]) -> Bool {
    let prose = proseLettersOutsideEntries(content)
    return prose >= INDEX_PAGE_PROSE_MIN_LETTERS && Double(prose) >= INDEX_PAGE_PROSE_MIN_SHARE * Double(letters(content))
}

/// Il titolo di un indice, da solo nella sua riga.
private let contentsTitleRegex = pattern(
    "^\\s*(?:\\d{1,4}\\s+)?(?:indice(?:[\\s-]+(?:generale|sommario|del\\s+volume|degli\\s+argomenti|dei\\s+contenuti))?|sommario|contenuti|(?:table\\s+of\\s+)?contents|index|outline"
        + "|sommaire|table\\s+des\\s+mati[èe]res|[íi]ndice|inhalt(?:sverzeichnis|s[üu]bersicht)?)\\s*:?\\s*$")

/// Quante lettere di testo devono stare sopra il titolo dell'indice perché la pagina sia mista.
let MIXED_INDEX_MIN_LETTERS_ABOVE = 200
/// Quante righe e quante lettere devono stare sotto l'ultima voce. Una voce lunga interrotta dal cambio di pagina ne ha meno: nei codici fino a tre righe e 174 lettere.
let MIXED_INDEX_MIN_LINES_BELOW = 5
let MIXED_INDEX_MIN_LETTERS_BELOW = 300
/// Un'avvertenza sotto l'indice può essere più corta, se è una frase finita: la voce interrotta non lo è.
let MIXED_INDEX_MIN_LETTERS_OF_A_REMARK = 60

/// LA PAGINA MISTA: le righe dell'indice dentro una pagina che ha anche del testo vero, sopra il titolo dell'indice (la prima pagina di un articolo: titolo,
/// autori, sommario, e sotto l'indice) o sotto la sua ultima voce (l'indice finisce e comincia il libro). `nil` se la pagina è tutta indice. Il testo sopra
/// si riconosce solo dal titolo dell'indice che lo divide dalle voci: senza, le prime righe di una pagina d'indice possono essere la fine di una voce lunga.
/// `textBelow`: cercare anche sotto (in testa al libro; in coda, dopo un indice, non comincia più niente).
func indexLines(in content: [LineSummary], textBelow: Bool) -> Range<Int>? {
    var from = 0, to = content.count
    let leaders = content.indices.filter { textAfterLastIndexLeader(content[$0].text) != nil }
    if let title = content.lastIndex(where: { matches(contentsTitleRegex, $0.text) }), title < content.count - 1, leaders.first.map({ $0 > title }) ?? true {
        // «Sommario» può essere il riassunto: allora l'indice comincia dalle voci.
        if let first = leaders.first, letters(content[(title + 1)..<first]) >= MIXED_INDEX_MIN_LETTERS_ABOVE, matches(sentenceEndRegex, content[first - 1].text) { from = first }
        else if letters(content[..<title]) >= MIXED_INDEX_MIN_LETTERS_ABOVE { from = title }
    }
    if let last = leaders.last, last >= from {
        // I numeri di pagina rimasti soli dopo l'ultima voce sono ancora indice.
        var end = last + 1
        while end < content.count, matches(bareNumberLineRegex, content[end].text) { end += 1 }
        let below = content[end...], size = letters(below)
        let entries = below.filter { endsWithPageReference($0.text) }.count
        let isText = textBelow && (below.count >= MIXED_INDEX_MIN_LINES_BELOW && size >= MIXED_INDEX_MIN_LETTERS_BELOW && entries * 5 <= below.count * 3
            || size >= MIXED_INDEX_MIN_LETTERS_OF_A_REMARK && entries == 0 && matches(sentenceEndRegex, below.last!.text))
        if from > 0 || isText { to = end }
    }
    return from > 0 || to < content.count ? from..<to : nil
}
