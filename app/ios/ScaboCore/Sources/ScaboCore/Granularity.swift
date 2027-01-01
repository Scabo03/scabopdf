//
//  Granularity.swift
//  ScaboCore
//
//  Motore di granularità di lettura per i TESTI DISCORSIVI (manuali, saggi,
//  dottrina, voci, materiali di studio). Riassembla il corpo discorsivo in blocchi
//  di dimensione controllata secondo le regole di prodotto § 7.6, a target di
//  caratteri parametrico (default 400, granularità fine).
//
//  ── Cosa fa e perché vive QUI ────────────────────────────────────────────────────
//
//  È LOGICA DETERMINISTICA: dato il flusso di segmenti del corpo e il target,
//  produce sempre gli stessi blocchi. Sta in ScaboCore accanto a BuildSegments /
//  Pagination, indipendente dalla presentazione, coperto dai test veloci `swift
//  test`. La view consuma il risultato; non sa nulla di come è stato prodotto.
//
//  ── Discorsivo vs normativo: determinazione per CATEGORIA (non per genere) ──────
//
//  Il prodotto (§ 7.7) prescrive che SOLO i testi discorsivi usino questa
//  modulazione; i testi normativi (codici, leggi, atti) restano alle loro unità
//  native (articoli, commi). Il `genre` del documento NON è un segnale affidabile
//  on-device: il plugin Generic — unico produttore PDF dell'app oggi — emette
//  sempre `genre = "unknown"`. La distinzione affidabile, ed esattamente quella a
//  cui il prodotto lega la regola, è la CATEGORIA del segmento:
//    • `BODY` è il corpo discorsivo (prodotto dal Generic e dai plugin discorsivi)
//      → viene granularizzato;
//    • `ARTICLE_BODY` / `PROCEDURAL` sono le unità native normative (riservate ai
//      backend AKN / EPUB e ai plugin dei codici) → NON vengono toccate;
//    • ogni altra categoria (HEADING_*, NOTE, SECTION_DIVIDER, gli artefatti, ecc.)
//      è un CONFINE di run e passa invariata.
//  Così il motore granularizza il corpo discorsivo ovunque appaia e lascia intatte
//  le strutture normative quando un produttore normative-aware le emette.
//
//  Limite noto e dichiarato: un PDF normativo processato dal SOLO Generic
//  on-device viene collassato a `BODY` (il Generic non possiede categorie
//  normative), e verrebbe quindi granularizzato. È il collasso preesistente del
//  Generic (documentato nella sua taxonomy), non un errore del motore; si risolve
//  quando i produttori normativi (plugin codici, AKN, EPUB), che emettono
//  `ARTICLE_BODY`, sono presenti.
//
//  ── Regole § 7.6, inderogabili ───────────────────────────────────────────────────
//
//  1. Non si attraversa MAI un confine di unità strutturale: il run di `BODY` si
//     chiude su qualunque segmento non-`BODY` (intestazione, paragrafo numerato,
//     sezione = sono segmenti HEADING_*; e così note/strutture). Un blocco può
//     restare sotto il target perché il run finisce al confine di struttura.
//  2. Non si spezza MAI una frase: i blocchi sono composti da frasi INTERE; se una
//     singola frase supera il target, diventa un blocco a sé più lungo del target.
//  3. Ogni blocco inizia all'inizio di una frase e finisce a un punto fermo (salvo
//     inizio/fine assoluti dell'unità: la prima/ultima frase del run può iniziare/
//     finire dove inizia/finisce il run).
//  Note, blocchi procedurali, schede operative NON rientrano nel raggruppamento per
//  caratteri: sono già unità a sé (categorie non-`BODY`) e passano invariate.
//
//  ── Segmentazione di frase: euristica CONSERVATIVA (la scelta-cardine) ──────────
//
//  I confini di frase non sono pre-annotati dalla classificazione: si calcolano dal
//  testo. Un naive "punto + spazio + maiuscola" sbaglierebbe sulle abbreviazioni
//  giuridiche ("art.", "c.c.", "n.", "cfr.") spezzando frasi a metà — degrado di
//  lettura che il prodotto vieta. Il segmentatore qui è deliberatamente
//  CONSERVATIVO: riconosce un confine SOLO ad alta confidenza (`.`/`!`/`?` +
//  eventuali virgolette/parentesi di chiusura + spazio + inizio-frase maiuscolo/
//  numerico/virgoletta-aperta), e per il punto fermo SOPPRIME il confine quando il
//  token che precede è una abbreviazione nota o una singola iniziale. Il modo di
//  fallimento è quindi ASIMMETRICO e SICURO: nel dubbio NON spezza, al più produce
//  un blocco più lungo del target — esito che § 7.6 esplicitamente ammette — e mai
//  spezza una frase a un'abbreviazione. La lista di abbreviazioni è chiusa e
//  documentata; resta un rischio residuo (un'abbreviazione fuori lista seguita da
//  maiuscola) che la validazione su corpus reale potrà ridurre estendendo la lista.
//

import Foundation

/// Target di caratteri per blocco, valore più fine del prodotto (§ 7.6). È un
/// parametro: il controllo utente dei quattro livelli (§ 7.7) è esposto da
/// `GranularityLevel`.
public let DEFAULT_GRANULARITY_TARGET = 400

/// I quattro livelli di granularità di lettura del prodotto (§ 7.7), come
/// vocabolario CHIUSO. Il `rawValue` è la stringa persistita, esattamente come
/// `LayoutId`: un valore mancante o fuori vocabolario collassa al
/// default in `getStoredGranularityLevel`. Ogni livello mappa a un target di
/// caratteri consumato da `granularizeBody(_:target:)` — il motore §7.6 esistente,
/// invariato. `fine` (400) è il default e coincide con `DEFAULT_GRANULARITY_TARGET`,
/// così esporre i livelli NON cambia il comportamento di chi non sceglie.
public enum GranularityLevel: String, CaseIterable, Sendable {
    case fine = "400"        // granularità fine (default, § 7.6)
    case medium = "600"
    case coarse = "900"
    case veryCoarse = "1200"

    /// Target di caratteri per blocco corrispondente al livello.
    public var target: Int {
        switch self {
        case .fine: return 400
        case .medium: return 600
        case .coarse: return 900
        case .veryCoarse: return 1200
        }
    }
}

/// Il livello di default globale (§ 7.6 "granularità fine"). Coincide con
/// `DEFAULT_GRANULARITY_TARGET` per non alterare il comportamento preesistente.
public let DEFAULT_GRANULARITY_LEVEL: GranularityLevel = .fine

/// Le categorie il cui flusso è riassemblato per caratteri: il corpo discorsivo.
/// Tutto il resto è confine di run e passa invariato (vedi docstring di testata).
public let GRANULARIZABLE_ROLES: Set<String> = [SemanticCategory.BODY.rawValue]

// ── Ricostruzione del corpo attraverso le pagine (continuità della colonna) ──────
//
// Un paragrafo che scavalca il salto pagina diventa due nodi BODY distinti; in mezzo,
// nell'ordine di lettura per posizione, finisce l'apparato (nota a piè) — letto DENTRO
// la frase. E le due metà restano spezzate, spesso a metà parola col trattino
// ("giu-"/"stizia" sull'Iliade di v34). Qui le ricuciamo, in modo deterministico:
//  • la giunzione del run DE-SILLABA (trattino di fine riga assorbito) quando la metà
//    seguente inizia in minuscolo (caso sicuro);
//  • un'APPARATO (NOTE/EDITORIAL_NOTE) incontrato mentre il run di corpo è APERTO (la
//    metà finisce a metà parola o a metà periodo) viene TRATTENUTO e ri-emesso DOPO il
//    paragrafo ricucito — mai dentro il periodo — purché la metà seguente sia una
//    continuazione. Così la nota resta letta (rete A), solo spostata fuori dalla frase.
//
// GUARDIE anti-fusione (zero falsi-fusione, calibrate sul banco reale su 10 volumi):
//  • la metà che "apre" deve finire a metà parola (trattino) o a metà periodo (lettera
//    o virgola, MAI punteggiatura forte . ! ? : » ») — un paragrafo completo finisce col
//    punto e NON si ricuce;
//  • la metà che "apre" NON dev'essere maiuscola (uno SCHEMA/titolo collassato in BODY)
//    né troppo corta (un'etichetta/frammento);
//  • la metà seguente deve iniziare in MINUSCOLO (le frasi/paragrafi nuovi iniziano in
//    maiuscolo; i versi pure) e NON con un marcatore d'elenco ("a)", "i)", "-", "1.").
// Nel dubbio NON si ricuce (stella polare): si perde al più una ricucitura, mai si
// fondono due paragrafi distinti.
//
// ── MATTONE 3: la CODA di una parola spezzata classificata NOTE ──────────────────
//
// Caso emerso dal mattone 2 e documentato lì: una parola spezzata col trattino di
// fine riga ("ecce-") la cui coda è finita INCOLLATA al numero di richiamo di nota
// ("zionali.14") e, per la dimensione ridotta dell'apice, classificata NOTE dal
// classificatore size-only. Risultato a orecchio: "…più ecce-" poi una falsa nota
// "zionali quattordici" poi "Si parla…" — la parola "eccezionali" spezzata in due e
// un numero letto in mezzo. Qui la coda viene RICUCITA nella parola (de-sillabazione)
// e il SOLO numero di richiamo rimosso (la nota vera resta letta a fondo pagina come
// nodo NOTE proprio: il numero in linea era solo il rimando, ridondante una volta che
// la nota è comunque letta). Il frammento-NOTE spurio sparisce.
//
// PALETTO ESPLICITO (deciso dal maintainer): la rimozione del numero di richiamo vale
// SOLO E UNICAMENTE per questa ricucitura di parola spezzata, MAI come regola
// generale. I numeri di richiamo nelle frasi normali restano e vanno letti (servono al
// lettore per sapere che, e quanti, richiami ci sono): vivono nei nodi BODY e li
// gestisce `NoteBinding` a monte — questo ramo, che lavora dopo, su un segmento NOTE
// trattenuto, non li raggiunge MAI. Le guardie (TUTTE necessarie insieme):
//  • il run di corpo aperto finisce in lettera+trattino (parola spezzata davvero);
//  • la coda trattenuta è UNA sola, corta (≤ FRAGMENT_TAIL_MAX_LEN), inizia MINUSCOLA
//    (completa la parola), NON apre con un marcatore di nota (≠ nota vera "14. Autore…");
//  • la coda FINISCE con un numero di richiamo (1–3 cifre) — l'unico token rimosso.
//  • il segmento seguente è una NUOVA frase (non una continuazione: quella la prende
//    già il mattone 2) — la parola si completa DENTRO la coda, non dopo.
//
// Dal 23 dicembre 2026 (cura 79) il numero si toglie solo se la coda non porta altre cifre e non finisce con una virgola o con un'abbreviazione
// che attende un numero («art.», «n.»): lì in fondo può esserci un numero del testo, e se ne perdeva un pezzo (di «1991» col richiamo 47 restava
// «199»; di un numero d'articolo a quattro cifre la prima). La coda si ricuce lo stesso, coi suoi numeri com'è stampata.

/// Lunghezza minima della metà che "apre" perché valga come paragrafo in corso (sotto,
/// è un'etichetta/frammento → non si ricuce).
let CROSS_PAGE_MIN_OPEN_LEN = 40
/// Frazione massima di maiuscole della metà che "apre": sopra, è uno SCHEMA/titolo
/// collassato in BODY → non si ricuce.
let CROSS_PAGE_MAX_OPEN_CAPS = 0.7
/// Apparato trattenibile mentre un run di corpo è aperto: solo le note (non le
/// strutture). Glosse/indici/colophon sono già fuori dal flusso (NON_READ_ROLES).
let HOLDABLE_APPARATUS_ROLES: Set<String> = [
    SemanticCategory.NOTE.rawValue, SemanticCategory.EDITORIAL_NOTE.rawValue,
]

/// Vero se `s` termina con lettera + trattino (sillabazione di fine riga).
func endsWithLetterHyphenG(_ s: String) -> Bool {
    let sc = Array(s.unicodeScalars)
    guard sc.count >= 2, sc[sc.count - 1] == "-" else { return false }
    let v = sc[sc.count - 2].value
    return (v >= 0x41 && v <= 0x5A) || (v >= 0x61 && v <= 0x7A) || (v >= 0xC0 && v <= 0xFF)
}

/// Le parole che dopo «ex-» sono parole loro. L'elenco è chiuso, perché di solito «ex-» a fine riga è davvero mezza parola («ex-» e «trapenale», «expediente»).
private let AFTER_EX_RE = try! NSRegularExpression(
    pattern: "^(?:artt?\\.|articol[oi]\\b|legge\\b|lege\\b|comma\\b|ante\\b|post\\b|novo\\b|tunc\\b|nunc\\b|officio\\b"
        + "|(?:ministr|president|segretari|senator|deputat|magistrat|giudic[ei]|direttor|dipendent|coniug|marit|mogli|combattent|detenut|socialist|sovietic|jugoslav)\\p{L}*)",
    options: [.caseInsensitive])

/// Vero se il trattino in fondo a `head` è della parola e non dell'a capo: «ex-» seguito da «ministro» o da «art. 12» (28 dicembre 2026).
func endsWithOwnHyphen(_ head: String, before tail: String) -> Bool {
    guard head.hasSuffix("-"), String(head.suffix(6).dropLast().reversed().prefix { $0.isLetter }.reversed()).lowercased() == "ex" else { return false }
    let t = jsTrim(String(tail.prefix(40)))
    return AFTER_EX_RE.firstMatch(in: t, range: NSRange(t.startIndex..<t.endIndex, in: t)) != nil
}

/// La parola spezzata a fine riga torna intera: `head` finisce col trattino, che si toglie se non è suo.
func joiningBrokenWord(_ head: String, _ tail: String) -> String { (endsWithOwnHyphen(head, before: tail) ? head : String(head.dropLast())) + tail }

/// Vero se la metà di corpo "apre" (il paragrafo prosegue): finisce a metà parola
/// (trattino) o a metà periodo (lettera/virgola, non punteggiatura forte), ed è prosa
/// in corso (non maiuscola-schema, non troppo corta). Guardia anti-fusione.
func bodyRunOpens(_ text: String) -> Bool {
    let s = withoutClosingNotice(text.trimmingCharacters(in: .whitespacesAndNewlines))
    guard s.count >= CROSS_PAGE_MIN_OPEN_LEN else { return false }
    if capsRatioCortina(s) >= CROSS_PAGE_MAX_OPEN_CAPS { return false }
    if endsWithLetterHyphenG(s) { return true }
    guard let last = s.last else { return false }
    return last == "," || last.isLetter
}

/// Le parole con cui una frase non finisce mai (articoli, preposizioni, congiunzioni), nelle lingue dei libri che si leggono di più.
private let NEVER_LAST_WORDS: Set<String> = Set("""
    il lo la i gli le un uno una di del dello della dei degli delle a al allo alla ai agli alle da dal dallo dalla dai dagli dalle in nel nello
    nella nei negli nelle con col su sul sullo sulla sui sugli sulle per tra fra e ed o od che cui né ma se come quale quali presso secondo ex
    the an of to and or in on at by for from with that which is are as between under
    der die das den dem des ein eine und oder von zu mit für im am
    les des du et ou à au aux dans par pour sur avec el los las y con por para
    """.split(whereSeparator: \.isWhitespace).map(String.init))

/// Vero se il testo si ferma a metà di un'espressione: a una virgola, a una parola spezzata, a un apostrofo, a una parola che non chiude mai una
/// frase. Un titoletto o una voce senza punto no.
func stopsMidPhrase(_ text: String) -> Bool {
    let s = withoutClosingNotice(text.trimmingCharacters(in: .whitespacesAndNewlines))
    guard let last = s.last else { return false }
    if last == "," || last == "'" || last == "’" || endsWithLetterHyphenG(s) { return true }
    let word = s.split(whereSeparator: { !$0.isLetter }).last.map { $0.lowercased() } ?? ""
    return last.isLetter && NEVER_LAST_WORDS.contains(word)
}

/// Anche «α)»: dalla cura 83 le lettere greche arrivano col loro segno, minuscole come il seguito di una frase.
private let CROSS_PAGE_LIST_MARKER = try! NSRegularExpression(
    pattern: "^\\s*([a-zα-ω]\\)|[ivxlcdm]{1,4}\\)|[-–—•∙·*]\\s|\\d{1,2}[.)]\\s)")

/// Vero se la metà seguente è una CONTINUAZIONE: inizia in minuscolo (le frasi/
/// paragrafi/versi nuovi iniziano in maiuscolo) e NON con un marcatore d'elenco.
func bodyContinues(_ text: String) -> Bool {
    let s = withoutOpeningNotice(text.trimmingCharacters(in: .whitespacesAndNewlines))
    if CROSS_PAGE_LIST_MARKER.firstMatch(in: s, range: NSRange(s.startIndex..<s.endIndex, in: s)) != nil {
        return false
    }
    for ch in s {
        if ch.isLetter { return ch.isLowercase }
        if ch.isWhitespace { continue }
        return false  // inizia con cifra/virgoletta/parentesi → non una continuazione chiara
    }
    return false
}

// ── Mattone 3 — coda di parola spezzata classificata NOTE ────────────────────────

/// Lunghezza massima della "coda spezzata + numero" perché valga come troncone di
/// parola e non come prosa vera. Gli 8 casi reali su v34 stanno in 7–18 caratteri;
/// il cap a 40 lascia margine ma resta ben sotto la nota vera più corta del corpus che
/// inizierebbe minuscola (≥ ~100 char), così nessuna nota vera vi cade dentro.
let FRAGMENT_TAIL_MAX_LEN = 40

/// Numero di richiamo a fine coda: 1–3 cifre, eventualmente fra ( ) o [ ], con
/// whitespace di contorno. È il SOLO marcatore che il mattone 3 rimuove, e solo dalla
/// coda fusa. Ancorato a fine stringa: non tocca cifre interne (anni, pagine) della coda.
private let FRAGMENT_CALL_MARKER = try! NSRegularExpression(
    pattern: "\\s*[\\(\\[]?\\d{1,3}[\\)\\]]?\\s*$")

/// Vero se il primo carattere alfabetico di `s` è minuscolo (la coda completa la parola
/// spezzata; una frase/nota vera inizia in maiuscolo o con la cifra del proprio numero).
func firstAlphaIsLower(_ s: String) -> Bool {
    for ch in s where ch.isLetter { return ch.isLowercase }
    return false
}

/// Vero se il segmento NOTE `seg` è, da solo, una coda-di-parola-spezzata + numero di
/// richiamo (le guardie sul solo frammento; il contesto — corpo-trattino prima — lo
/// verifica il chiamante). Ritorna la coda col SOLO numero rimosso (parola e punto di
/// fine frase conservati), o intera se il numero può essere del testo; altrimenti nil.
/// `open` è il testo che la coda completa, col suo trattino: che cosa precede il numero si
/// decide sulla parola intera («pubbli-» e «co.» fanno «pubblico.», non l'abbreviazione di comma).
func brokenWordTailCompletion(_ seg: ContentSegment, after open: String = "") -> String? {
    guard HOLDABLE_APPARATUS_ROLES.contains(seg.role) else { return nil }
    let t = seg.text.trimmingCharacters(in: .whitespacesAndNewlines)
    guard t.count <= FRAGMENT_TAIL_MAX_LEN,   // troncone corto, non prosa vera
          firstAlphaIsLower(t),               // completa la parola (minuscola)
          noteOpening(t) == nil               // non è una nota vera "14. Autore…"
    else { return nil }
    // Deve FINIRE con un numero di richiamo, che è l'unica cosa rimossa; davanti deve
    // restare la coda della parola (match non all'inizio della stringa).
    let ns = t as NSString
    guard let m = FRAGMENT_CALL_MARKER.firstMatch(in: t, range: NSRange(location: 0, length: ns.length)),
          m.range.location > 0 else { return nil }
    let completion = ns.substring(to: m.range.location)
        .trimmingCharacters(in: .whitespacesAndNewlines)
    if completion.isEmpty { return nil }
    // Dopo una parola intera il numero è del testo solo se ne è staccato («comma 3»): attaccato o fra parentesi è un richiamo («legge14»).
    let number = ns.substring(from: m.range.location)
    let detached = number.first?.isWhitespace == true && !number.contains { "([".contains($0) }
    // Dopo «ex-» la coda è una parola sua: «ex-» e «art. 12» non fanno «exart.».
    let whole = endsWithOwnHyphen(open, before: t) ? completion : open.dropLast() + completion
    let mayBeText = completion.contains(where: \.isNumber) || completion.last == ","
        || (endsWithNumberedWord(whole) && (detached || completion.last?.isLetter == false))
    return mayBeText ? t : completion
}

/// Le sigle che finiscono come un'abbreviazione che aspetta un numero, e non lo sono: codici, società in nome collettivo, prima e dopo Cristo.
private let ACRONYM_BEFORE_CALL =
    "(?<!\\p{L})(c\\.\\s?c|c\\.\\s?p(\\.\\s?[cp])?|s\\.\\s?n\\.\\s?c|[ad]\\.\\s?c)\\.$"

/// Vero se `s` finisce con una parola a cui segue un numero del testo («art.», «comma», «articolo», «§»). Solo per la coda di una parola
/// spezzata: `NOTE_CONT_NUMBER_ABBR` decide anche quali note continuano.
private func endsWithNumberedWord(_ s: String) -> Bool {
    if s.last == "§" { return true }
    if s.range(of: ACRONYM_BEFORE_CALL, options: [.regularExpression, .caseInsensitive]) != nil { return false }
    let bare = s.last == "." ? s.dropLast() : s[...]
    let word = String(bare.reversed().prefix { $0.isLetter }.reversed()).lowercased()
    let abbreviations: Set = ["c", "co", "tit", "fasc"]
    let words: Set = ["comma", "commi", "articolo", "articoli", "legge", "nota", "note", "paragrafo", "paragrafi", "capitolo", "capitoli",
                      "tabella", "anno"]
    return s.last == "." ? abbreviations.contains(word) || endsWithNumberAbbreviation(s) : words.contains(word)
}

/// Se fra l'apparato trattenuto c'è la CODA DI UNA PAROLA SPEZZATA + numero di richiamo
/// (mattone 3), ritorna `(indice nel vettore, coda ripulita)`; altrimenti nil. Il
/// chiamante fonde la coda e RIMUOVE solo quell'elemento, lasciando trattenute le note
/// VERE (ri-emesse dopo, mattone 2). Si cerca dall'ULTIMO perché `bindAndPlaceNotes` può
/// piazzare una nota lunga FRA il corpo-trattino e il frammento (il frammento, che è la
/// coda fisica della parola, resta l'ultimo trattenuto). Guardia di contesto: il run di
/// corpo aperto DEVE finire in lettera+trattino (parola spezzata davvero). nel dubbio nil.
func wordTailFragmentInHeld(_ held: [ContentSegment], openRunLast: String?)
    -> (index: Int, completion: String)?
{
    guard let last = openRunLast?.trimmingCharacters(in: .whitespacesAndNewlines),
          endsWithLetterHyphenG(last) else { return nil }
    for i in stride(from: held.count - 1, through: 0, by: -1) {
        if let completion = brokenWordTailCompletion(held[i], after: last) { return (i, completion) }
    }
    return nil
}

/// Vero se la parola spezzata in fondo a `open` la completa la coda trattenuta e non il capoverso che segue, benché cominci in minuscolo: lo dice il libro
/// stesso, dove la parola che fa con la coda c'è, da qualche parte, e quella che farebbe col capoverso no (28 dicembre 2026). Senza questa prova vale la regola
/// di sempre: un capoverso in minuscolo continua la frase. La coda dev'essere di almeno due lettere, e la parola di almeno cinque: una nota che comincia con «n.»
/// o «l.» farebbe «con», «dal», «nel», che ci sono in ogni libro. E la coda da sola non dev'essere una parola del libro («ma v. p. 14» dopo «for-»: «forma»).
func heldTailCompletesTheWord(_ completion: String, open: String, paragraph: String, words: () -> Set<String>) -> Bool {
    let head = open.trimmingCharacters(in: .whitespacesAndNewlines).dropLast().reversed().prefix { $0.isLetter }.reversed()
    func tail(_ text: String) -> Substring { Substring(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix { $0.isLetter }) }
    func word(_ tail: Substring) -> String { (String(head) + tail).lowercased() }
    let own = tail(completion)
    guard own.count >= 2, head.count + own.count >= 5 else { return false }
    let known = words()
    return known.contains(word(own)) && !known.contains(own.lowercased()) && !known.contains(word(tail(paragraph)))
}

/// Le parole intere di questi elementi, in minuscolo: senza le metà rimaste in fondo a un elemento col loro trattino.
func wholeWords(_ segments: [ContentSegment]) -> Set<String> {
    var out: Set<String> = []
    for s in segments {
        var words = s.text.lowercased().split { !$0.isLetter }
        // «×» e «÷» per `endsWithLetterHyphenG` sono lettere, e l'elenco può essere vuoto.
        if endsWithLetterHyphenG(s.text.trimmingCharacters(in: .whitespacesAndNewlines)) { words = words.dropLast() }
        out.formUnion(words.map(String.init))
    }
    return out
}

// ── MATTONE 2/3 esteso al REGIME DELLE NOTE: continuità cross-pagina delle note ───
//
// Una nota spezzata dal salto pagina riaffiora come DUE segmenti NOTE consecutivi: il
// primo finisce a metà citazione (APRE: virgola, lettera, lettera+trattino, o
// un'abbreviazione che ATTENDE un numero — "p."/"n."/"art."/"vol."…), il secondo la
// CONTINUA (minuscola, oppure un numero di pagina/data che NON è un nuovo marcatore di
// nota). Si ricuciono in una sola nota (de-sillabando una parola spezzata
// "media-"|"tica"→"mediatica"), così la nota è letta di seguito e il frammento minuscolo/
// numerico spurio — che il classificatore size-only lascia come falso-"Nota." — sparisce.
//
// REGIME-AWARE (il punto chiave del mandato): nel regime AGGANCIATO una nuova nota apre
// con un marcatore "N " (1–3 cifre + spazio + Maiuscola); la guardia lo riconosce ed
// ESCLUDE, così non si fondono MAI due note distinte ("…493 ss." || "13 Le pronunce…"
// resta separato). Nel regime BIBLIOGRAFIA non agganciato non ci sono marcatori, e le
// continuazioni minuscole/di-pagina ("…Torino 2031, p." | "508 ss.; ROSSI…") si ricuciono.
// PRECISIONE PRIMA DEL RECALL: una nota che finisce con punteggiatura forte (completa) NON
// apre; un frammento che inizia Maiuscolo (nuova voce/frase) o con un marcatore è una nuova
// nota → mai fuso. Nel dubbio non si ricuce: si lascia un frammento, mai si fondono due note.
// rete A: il testo è solo concatenato (de-sillabato), nessuna lettera persa.

/// Abbreviazioni che ATTENDONO un numero a seguire (la nota continua: "p." → "508").
/// Le abbreviazioni COMPLETE ("ss.", "cit.", "op.", "ecc.", "cfr.") NON aprono: un range
/// "64 ss." è finito, e un eventuale numero a seguire sarebbe un NUOVO marcatore di nota.
let NOTE_CONT_NUMBER_ABBR: Set<String> = [
    "p", "pp", "pag", "pagg", "n", "nn", "art", "artt",
    "vol", "voll", "cap", "capp", "par", "parr", "sez", "lett",
]
/// Marcatore di nota in testa al frammento: "5." "5)" "(5)" — è una NUOVA nota, mai fusa.
private let NOTE_NEW_MARKER_PUNCT = try! NSRegularExpression(pattern: "^\\s*[\\(\\[]?\\d{1,3}[\\.\\)]")
/// Marcatore del regime AGGANCIATO: "5 Sembra" / "39 F." (1–3 cifre + spazio + Maiuscola).
/// È il discriminante che impedisce di fondere due note distinte sotto questo regime.
private let NOTE_NEW_MARKER_BOUND = try! NSRegularExpression(pattern: "^\\s*\\d{1,3}\\s+[A-ZÀ-Ý]")

/// Vero se la nota `s` "apre" (attende una continuazione): finisce a metà — lettera,
/// virgola, lettera+trattino, o un'abbreviazione-che-attende-numero. Una nota completa
/// (punto forte, o abbreviazione completa tipo "ss.") NON apre.
func noteOpensForContinuation(_ s: String) -> Bool {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    guard let last = t.last else { return false }
    if last == "," { return true }
    if endsWithLetterHyphenG(t) { return true }
    if last.isLetter { return true }
    return endsWithNumberAbbreviation(t)
}

/// Vero se `s` finisce con un'abbreviazione col punto che attende un numero («art.», «p.»).
func endsWithNumberAbbreviation(_ s: String) -> Bool {
    guard s.last == "." else { return false }
    let word = s.dropLast().reversed().prefix { $0.isLetter }
    return NOTE_CONT_NUMBER_ABBR.contains(String(word.reversed()).lowercased())
}

/// Vero se la nota `s` è una CONTINUAZIONE (non una nuova nota): non un marcatore (né
/// "5."/"5)" né "5 Maiuscola"), e inizia in minuscolo o con una cifra (pagina/data);
/// mai Maiuscola (nuova voce/frase) né virgoletta/parentesi (avvio ambiguo).
func noteContinuation(_ s: String) -> Bool {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    let ns = t as NSString
    let r = NSRange(location: 0, length: ns.length)
    if NOTE_NEW_MARKER_PUNCT.firstMatch(in: t, range: r) != nil { return false }
    if NOTE_NEW_MARKER_BOUND.firstMatch(in: t, range: r) != nil { return false }
    for ch in t {
        if ch.isLetter { return ch.isLowercase }
        if ch.isNumber { return true }
        if ch.isWhitespace { continue }
        return false
    }
    return false
}

/// Citazioni di giurisprudenza che ATTENDONO UNA DATA a seguire ("Cass." → "25 ottobre
/// 2001, n. 13196"; "C. Cost." → "26 maggio 2020 n. 145"). A differenza delle
/// abbreviazioni di `NOTE_CONT_NUMBER_ABBR` (che attendono un numero e le cui code sono
/// sempre cifre di pagina/volume), queste aprono SOLO se la coda è una data — la
/// restrizione neutralizza per costruzione la sentinella "39 van der Esempio" (esempio
/// inventato: una nota NUOVA non inizia mai con una data nuda) e confina la fusione ai
/// richiami spezzati dal salto pagina delle note dei manuali (misurato: 16 casi, tutti su
/// v19-v20; zero sugli altri 39 volumi, v13 e codici compresi).
let NOTE_CONT_COURT_ABBR: Set<String> = ["cass", "cost"]

/// Vero se `s` finisce con una citazione di giurisprudenza ("… Cass." / "… C. Cost.").
/// Ultima parola alfabetica prima del punto finale ∈ `NOTE_CONT_COURT_ABBR`.
func headEndsWithCourtCitation(_ s: String) -> Bool {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    guard t.last == "." else { return false }
    var word = ""
    for ch in t.dropLast().reversed() {
        if ch.isLetter { word.append(ch) } else { break }
    }
    return NOTE_CONT_COURT_ABBR.contains(String(word.reversed()).lowercased())
}

/// Marcatore di data italiana in testa alla coda: giorno 1–31 (con eventuale "°") +
/// nome di mese. È il discriminante che fa aprire una testa che finisce con "Cass."/"Cost."
/// solo su una vera continuazione di citazione datata.
private let NOTE_TAIL_DATE_RE = try! NSRegularExpression(
    pattern: "^\\s*(3[01]|[12]?\\d)°?\\s+(gennaio|febbraio|marzo|aprile|maggio|giugno|"
        + "luglio|agosto|settembre|ottobre|novembre|dicembre)\\b",
    options: [.caseInsensitive])

/// Vero se la coda `s` inizia con una data italiana ("25 ottobre 2001…").
func tailStartsWithDate(_ s: String) -> Bool {
    let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
    let ns = t as NSString
    return NOTE_TAIL_DATE_RE.firstMatch(in: t, range: NSRange(location: 0, length: ns.length)) != nil
}

/// La coda `tail` continua la testa `head`? Predicato di ricucitura condiviso dai due
/// percorsi (mergeNoteContinuations cross-pagina e stitchCrossPageFootnotes). Vero se la
/// coda è una CONTINUAZIONE (`noteContinuation`, che esclude i marcatori di nota nuova) E
/// la testa APRE: o per abbreviazione-che-attende-numero (`noteOpensForContinuation`), o
/// perché finisce con una citazione di giurisprudenza ("Cass."/"C. Cost.") E la coda è una
/// DATA (`tailStartsWithDate`). Anti-fusione invariata: una nota nuova apre col proprio
/// marcatore → `noteContinuation` la esclude → due note distinte non si fondono MAI.
/// Il predicato di ricucitura delle note dell'app, esposto per l'officina Mac (giro del 2026-10-16): la coda `tail`
/// continua la testa `head` (la testa resta aperta, la coda comincia in minuscolo o con una cifra e non apre con il
/// marcatore di una nota nuova). Identico a `noteTailContinuesHead`: anti-fusione invariata.
public func officinaNoteTailContinuesHead(head: String, tail: String) -> Bool {
    noteTailContinuesHead(head: head, tail: tail)
}

func noteTailContinuesHead(head: String, tail: String) -> Bool {
    guard noteContinuation(tail) else { return false }
    if noteOpensForContinuation(head) { return true }
    if headEndsWithCourtCitation(head), tailStartsWithDate(tail) { return true }
    return false
}

/// Pre-passo (mattone 2/3 esteso al regime note): ricuce le note spezzate dal salto
/// pagina. Fonde un segmento NOTE nel NOTE immediatamente precedente quando il primo APRE
/// e il secondo lo CONTINUA (vedi guardie). De-sillaba se la prima metà finisce in
/// lettera+trattino. Ricomputa lengthCategory/acousticIntro della nota fusa (cresciuta);
/// se l'intro della testa era già azzerata dal band-aid (nota senza marcatore, regime
/// bibliografia) resta azzerata. Conserva id/memoryRefresh della nota-testa.
func mergeNoteContinuations(_ segments: [ContentSegment]) -> [ContentSegment] {
    let NOTE = SemanticCategory.NOTE.rawValue
    var out: [ContentSegment] = []
    // Per ogni segmento in uscita, l'id dell'ultima nota individuale che contiene (all'inizio la sua): la coda deve
    // seguire SUBITO quella nell'ordine d'origine (catene di più pezzi comprese).
    var lastAbsorbed: [String] = []
    for seg in segments {
        if seg.role == NOTE, let prev = out.last, prev.role == NOTE,
           noteFollowsInOrigin(seg, headLast: lastAbsorbed[lastAbsorbed.count - 1]),
           noteTailContinuesHead(head: prev.text, tail: seg.text) {
            let a = prev.text.trimmingCharacters(in: .whitespacesAndNewlines)
            let b = seg.text.trimmingCharacters(in: .whitespacesAndNewlines)
            let merged: String
            if endsWithLetterHyphenG(a), let f = b.first, f.isLowercase {
                merged = joiningBrokenWord(a, b)            // de-sillabazione
            } else {
                merged = a + " " + b
            }
            let lc = lengthCategoryFor(merged).rawValue
            var m = prev
            m.text = merged
            m.lengthCategory = lc
            m.acousticIntro = prev.acousticIntro.isEmpty ? "" : acousticIntroFor(NOTE, lc)
            out[out.count - 1] = m
            lastAbsorbed[lastAbsorbed.count - 1] = seg.id
        } else {
            out.append(seg)
            lastAbsorbed.append(seg.id)
        }
    }
    return out
}

/// Guardia d'ORIGINE della ricucitura nel flusso (giro «pulizia e rifinitura finale del capitolo note», 2026-10-17): la
/// coda segue SUBITO, nel documento d'origine, l'ultima nota contenuta nella testa (`ContentSegment.noteOriginPrevious`,
/// annotato da `bindAndPlaceNotes`). Una nota spostata al suo richiamo, un corpo, un titolo o una glossa in mezzo: la coda
/// non è la continuazione di QUESTA testa, e unirle incollerebbe due note diverse (o salterebbe una riga). Senza
/// informazione (segmenti costruiti fuori dall'aggancio, nelle prove) vale la regola di prima.
func noteFollowsInOrigin(_ seg: ContentSegment, headLast: String) -> Bool {
    guard let previous = seg.noteOriginPrevious else { return true }
    return !previous.isEmpty && previous == headLast
}

// ── BIBLIOGRAFIA in corpo-piccolo: riconoscimento alla RADICE (NOTE → LETTERATURA) ─
//
// Una voce di bibliografia ("AUTORE, opera, in Riv., …, p. N ss.") è una riga corpo-piccolo
// classificata NOTE dal classificatore size-only, ma NON è una nota d'apparato con richiamo.
// Oggi resta letta come falso-"Nota." (zittita dal band-aid sui volumi generic). Qui la si
// RICONOSCE per ciò che è e la si riclassifica `LETTERATURA` — categoria già esistente
// (apparato bibliografico EdD), letta in loco, NON granularizzata, NON trattenuta, con intro
// acustica derivata dal ruolo (`acousticIntroFor(LETTERATURA)` = "", non un annuncio "Nota.").
// È riclassificazione alla radice, NON soppressione: cambia il RUOLO (riconoscimento) e ne
// deriva l'intro, non azzera l'annuncio di una NOTE lasciandola NOTE. Così la voce non diventa
// MAI un falso-"Nota." e il band-aid si ritira (resta corretta anche quando sarà rimosso).
//
// REGIME-AWARE + PRECISIONE (il rischio è l'altra direzione: una NOTA VERA scambiata per
// bibliografia). Guardia cardine: si tocca SOLO una NOTE SENZA marcatore di richiamo. Nel
// regime AGGANCIATO una nota vera apre col marcatore ("14 ANTOLISEI…") → esclusa → il suo
// "Nota." e il suo richiamo restano intatti. Una NOTE senza marcatore è già zittita dal
// band-aid (stessa lettura prima/dopo): riclassificarla non perde alcun richiamo (il richiamo
// in-corpo lo gestisce NoteBinding, qui non si tocca). Riconoscimento per PATTERN: cognome in
// MAIUSCOLETTO (o AA.VV./ID. o iniziali+cognome) + virgola in testa, E uno stilema bibliografico
// (", in ", "cit.", "a cura di", "p. N", "N ss.", rivista/enciclopedia, luogo di pubblicazione).
// Stress su 0 falsi-positivi: Cortina (v34/v40), codici, DeJure, box v38,
// v27, v26, v23 → ZERO match (verificato sul campione). Gira DOPO
// `granularizeBody` (e quindi dopo `mergeNoteContinuations`): le bibliografie spezzate dal
// salto pagina sono già ricucite in un'unica NOTE, che qui viene riconosciuta intera — le due
// foglie non si pestano i piedi.

/// Marcatore di richiamo in testa (1–3 cifre + punto/paren, o "N Maiuscola" del regime
/// agganciato): se presente è una NOTA VERA con richiamo → MAI riclassificata.
private let BIBLIO_CALL_MARKER = try! NSRegularExpression(
    pattern: "^\\s*[\\(\\[]?\\d{1,3}[\\.\\)]|^\\s*\\d{1,3}\\s+[A-ZÀ-Ý]")
/// Autore in testa: AA.VV. / ID. / (iniziali) + cognome in MAIUSCOLETTO (≥3, accenti/'/-),
/// seguito da virgola o spazio. Il maiuscoletto (tutte maiuscole) distingue la voce
/// bibliografica dalla prosa Title-case. INVARIATO: è il predicato d'autore storico, e ogni
/// voce che accettava continua ad accettarla byte-identica (rete B su tutti i volumi).
private let BIBLIO_AUTHOR = try! NSRegularExpression(
    pattern: "^\\s*(AA\\.?\\s?VV\\.?|ID\\.|(?:[A-ZÀ-Ý]\\.\\s*){0,3}[A-ZÀ-Ý][A-ZÀ-Ý’'\\-]{2,})[,\\s]")

/// Autore con PARTICELLA nobiliare/patronimica STACCATA da spazio ("DE NICTOLIS",
/// "DE GIORGI CEZZI", "DE LEONARDIS", "DI MAJO", "DELLA CANANEA"): il token-cognome richiede
/// ≥3 lettere, così la particella corta ("DE"/"DI", 2 lettere) faceva fallire il predicato
/// storico e la voce restava NOTE (letta senza earcon). Questo è il RECUPERO addizionale: si
/// applica SOLO quando l'autore storico NON matcha, e — a differenza di quello — è subordinato
/// alla guardia di contenuto (vedi sotto), perché la particella è l'unico segnale nuovo e va
/// tenuto stretto. Le particelle-omografe di articoli ("LA"/"LO"/"LE"/"LI") sono ESCLUSE
/// (rischio "LA CORTE, in …"): insieme CHIUSO di particelle inequivoche. Le forme attaccate con
/// apostrofo ("D'AMICO", "DELL'ACQUA") sono già coperte dal predicato storico (la classe di
/// caratteri del cognome include l'apostrofo).
private let BIBLIO_AUTHOR_PARTICLE = try! NSRegularExpression(
    pattern: "^\\s*(?:[A-ZÀ-Ý]\\.\\s*){0,3}"
        + "(?:DE|DI|DEL|DELLA|DELLE|DELLO|DEGLI|DEI|VAN|VON|DER|DEN)\\s+"
        + "[A-ZÀ-Ý][A-ZÀ-Ý’'\\-]{2,}[,\\s]")

/// Stilema bibliografico: strutturali (in/cit/a cura di/p./ss./trad), riviste/enciclopedie,
/// e luogo di pubblicazione dopo virgola. Uno qualunque, in presenza dell'autore in testa.
private let BIBLIO_STYLEME = try! NSRegularExpression(
    pattern: ",\\s+in\\s+|[\\s(]cit\\.|op\\.\\s*cit|a\\s+cura\\s+di|,\\s+pp?\\.\\s*\\d|\\b\\d+\\s+ss\\.|,\\s+trad\\.|in\\s+Enc\\.|in\\s+Dig\\.|in\\s+Riv\\.|in\\s+Foro\\b|in\\s+Giur\\.|in\\s+Giust\\.|,\\s+(?:Milano|Torino|Bologna|Padova|Roma|Napoli|Firenze|Genova|Venezia|Pisa|Bari|Giuffrè)\\b")

/// Marcatore di nota IN LINEA "(N) Testo" (1–3 cifre fra parentesi, seguite da spazio e da un
/// carattere): è la firma di un blocco di NOTE NUMERATE incollate dal salto pagina/estrazione
/// che PORTANO CONTENUTO ("… p. 61. (59) Ciò comporta … (60) Che potrebbe …", forma inventata). Una VOCE
/// di bibliografia pura non contiene MAI un tale marcatore in linea. È la guardia di contenuto:
/// un blocco che porta contenuto non va mai degradato a bibliografia, anche se il suo incipit è
/// una citazione d'autore. L'anno fra parentesi "(2019)" ha 4 cifre → escluso; "(5)." (a fine,
/// senza spazio dopo) → escluso (serve spazio + prosa a seguire). Si applica al SOLO ramo di
/// recupero-particella: il ramo storico resta invariato (rete B), il recupero nuovo è protetto.
private let BIBLIO_INLINE_NOTE_MARKER = try! NSRegularExpression(
    pattern: "\\(\\d{1,3}\\)\\s+\\S")

/// Prosa DISCORSIVA: un confine di frase reale — un punto NON preceduto da una maiuscola (così
/// non è un'abbreviazione "p."/"L."/"D." né una singola iniziale "A.") seguito da spazio, una
/// parola in Title-case (maiuscola + minuscole) e altra prosa in minuscolo. È il segnale che il
/// blocco PORTA CONTENUTO: una nota di piè che comincia con una citazione d'autore ma prosegue
/// con un periodo discorsivo (forma inventata: "… cit., p. 1203. Una regola simile valeva …";
/// v19 nota 58, che il salto-pagina spezza dai suoi "(59)…(63)" perdendo così il
/// marcatore in linea). Una LISTA di bibliografia è nominale: i suoi punti sono abbreviazioni o
/// fine-voce, e dopo un ";" o un "." viene un cognome in MAIUSCOLETTO (tutte maiuscole) — che
/// questo pattern NON cattura (richiede minuscole dopo la maiuscola iniziale). Guardia di
/// contenuto del ramo di recupero-particella (mai degradare a bibliografia un blocco discorsivo).
private let BIBLIO_DISCURSIVE_PROSE = try! NSRegularExpression(
    pattern: "(?<![A-Z])\\.\\s+[A-ZÀ-Ý][a-zà-ÿ'’]+\\s+[a-zà-ÿ]")

/// RINVIO INTERNO a un'altra nota / paragrafo del volume — un dispositivo di prosa di piè:
/// "v. oltre, la nota 15 del §", "In proposito v. anche … alla nota 28", "retro, alla nota 22".
/// Una VOCE di bibliografia (autore, opera, in Riv., p. N ss.; …) non rinvia MAI a "la nota N"
/// del proprio volume: cita opere, non l'apparato interno. È perciò un segnale robusto e
/// trasversale che il blocco PORTA CONTENUTO (una nota discorsiva, non una lista di citazioni) —
/// da NON degradare a bibliografia. GUARDIA DI CONTENUTO UNIVERSALE: applicata a entrambi i rami
/// (storico e particella), a differenza della guardia di prosa-discorsiva (che è ambigua con i
/// SOTTOTITOLI dei libri — es. inventato "L'acqua pubblica. Storia e teoria" — e resta perciò confinata al
/// solo ramo particella). Empiricamente, sul corpus di 40 volumi, colpisce SOLO le note-contenuto
/// di v19 con rinvio interno; ZERO su ogni altro volume, incluse le 97 voci
/// genuine di bibliografia di v16.
private let BIBLIO_INTERNAL_XREF = try! NSRegularExpression(
    pattern: "(?:\\bv\\.|\\bcfr\\.|\\bvedi|\\bsi\\s+veda)\\s+(?:anche\\s+)?(?:oltre|retro|supra|infra)\\b"
        + "|(?:oltre|retro|supra|infra),?\\s+(?:al|alla|il|la)\\s+(?:nota|§|par\\.|cap\\.|capitolo|sezione)\\b"
        + "|\\balla\\s+nota\\s+\\d"
        + "|\\bnota\\s+\\d+\\s+(?:del|nel)\\s+§"
        + "|\\bIn\\s+proposito\\s+v\\.")

/// Vero se `text` è una VOCE DI BIBLIOGRAFIA (autore-maiuscoletto in testa + stilema), e NON
/// una nota con richiamo (marcatore in testa → esclusa) né una NOTA DISCORSIVA con rinvio interno
/// (guardia di contenuto universale `BIBLIO_INTERNAL_XREF`). Due rami d'autore: (1) il predicato
/// STORICO — ogni voce già riconosciuta resta accettata, ma ora protetta anch'essa dalla guardia
/// universale di rinvio-interno (chiude le note-contenuto di v19 che iniziavano con
/// una citazione ma rinviano a "la nota N"); (2) il RECUPERO con particella staccata
/// ("DE NICTOLIS"), con in più le due guardie del giro precedente (nessun marcatore in linea
/// "(59) …"; nessuna prosa discorsiva) confinate a questo ramo perché la prosa-discorsiva è
/// ambigua coi sottotitoli e va tenuta stretta.
func looksLikeBibliographyEntry(_ text: String) -> Bool {
    let t = text.trimmingCharacters(in: .whitespacesAndNewlines)
    let ns = t as NSString
    let r = NSRange(location: 0, length: ns.length)
    if BIBLIO_CALL_MARKER.firstMatch(in: t, range: r) != nil { return false }
    guard BIBLIO_STYLEME.firstMatch(in: t, range: r) != nil else { return false }
    // Guardia di contenuto UNIVERSALE: un rinvio interno a un'altra nota/paragrafo → nota
    // discorsiva, mai bibliografia (entrambi i rami).
    if BIBLIO_INTERNAL_XREF.firstMatch(in: t, range: r) != nil { return false }
    // Ramo storico: accetta ogni voce già riconosciuta (ora oltre la guardia universale).
    if BIBLIO_AUTHOR.firstMatch(in: t, range: r) != nil { return true }
    // Ramo di recupero-particella (nuovo): solo se lo storico non matcha, e con le due guardie
    // di contenuto (blocco incollato non spezzato / prosa discorsiva → mai bibliografia).
    if BIBLIO_AUTHOR_PARTICLE.firstMatch(in: t, range: r) != nil,
       BIBLIO_INLINE_NOTE_MARKER.firstMatch(in: t, range: r) == nil,
       BIBLIO_DISCURSIVE_PROSE.firstMatch(in: t, range: r) == nil { return true }
    return false
}

/// Post-passo: riclassifica le voci di bibliografia (NOTE senza richiamo + pattern) in
/// `LETTERATURA`, ricalcolando l'intro acustica dal nuovo ruolo (= "", non "Nota."). Testo
/// invariato (rete A: nessuna lettera tocca). Le NOTE con richiamo e ogni altra categoria
/// passano invariate.
func reclassifyBibliographyEntries(_ segments: [ContentSegment]) -> [ContentSegment] {
    let LETTERATURA = SemanticCategory.LETTERATURA.rawValue
    return segments.map { seg in
        guard seg.role == SemanticCategory.NOTE.rawValue,
              looksLikeBibliographyEntry(seg.text) else { return seg }
        var s = seg
        s.role = LETTERATURA
        s.acousticIntro = acousticIntroFor(LETTERATURA, s.lengthCategory)
        return s
    }
}

/// Riassembla i segmenti del corpo discorsivo in blocchi ~`target` caratteri (§ 7.6),
/// ricostruendo la continuità del corpo attraverso le pagine (vedi sopra). I segmenti
/// non-`BODY` sono confini di run; le note possono essere TRATTENUTE oltre un run aperto
/// e ri-emesse dopo il paragrafo ricucito. Prima si ricuciono le note spezzate dal salto
/// pagina (`mergeNoteContinuations`, mattone 2/3 esteso al regime note).
public func granularizeBody(
    _ rawSegments: [ContentSegment],
    target: Int = DEFAULT_GRANULARITY_TARGET,
    holdSectionBibliography: Bool = false
) -> [ContentSegment] {
    let segments = mergeNoteContinuations(rawSegments)
    var out: [ContentSegment] = []
    var runTexts: [String] = []
    var runPages: [Int?] = []
    var runIdBase: String?
    var heldApparatus: [ContentSegment] = []   // note trattenute mentre il run è aperto
    // Le parole del libro, contate solo se servono (`heldTailCompletesTheWord`). Non quelle delle note: ci sarebbe anche la coda da giudicare.
    var known: Set<String>?
    func bookWords() -> Set<String> {
        if known == nil { known = wholeWords(segments.filter { $0.role != SemanticCategory.NOTE.rawValue }) }
        return known!
    }
    func heldTailComesFirst(_ paragraph: String) -> Bool {
        guard let open = runTexts.last, let tail = wordTailFragmentInHeld(heldApparatus, openRunLast: open) else { return false }
        return heldTailCompletesTheWord(tail.completion, open: open, paragraph: paragraph, words: bookWords)
    }

    func flushRun() {
        if let base = runIdBase, !runTexts.isEmpty {
            out.append(contentsOf: granularizeRun(
                runTexts, pages: runPages, idBase: base, target: target))
        }
        out.append(contentsOf: heldApparatus)   // l'apparato trattenuto va DOPO il paragrafo
        runTexts = []
        runPages = []
        runIdBase = nil
        heldApparatus = []
    }

    for segment in segments {
        if GRANULARIZABLE_ROLES.contains(segment.role) {
            if segment.opensParagraph, !runTexts.isEmpty {
                // Paragrafo dell'editor (documento monotipografico, vedi MonoTitles.swift): il blocco
                // precedente si chiude qui, mai ricucito attraverso il confine.
                flushRun()
            }
            if runTexts.isEmpty {
                runIdBase = segment.id
                runTexts = [segment.text]
                runPages = [segment.sourcePage]
            } else if heldApparatus.isEmpty {
                runTexts.append(segment.text)   // corpo adiacente: comportamento invariato
                runPages.append(segment.sourcePage)
            } else if bodyContinues(segment.text), !heldTailComesFirst(segment.text) {
                runTexts.append(segment.text)   // continuazione OLTRE l'apparato trattenuto
                runPages.append(segment.sourcePage)
            } else if let frag = wordTailFragmentInHeld(
                        heldApparatus, openRunLast: runTexts.last) {
                // MATTONE 3: fra l'apparato trattenuto c'è la CODA DELLA PAROLA SPEZZATA +
                // il numero di richiamo. Si de-sillaba la coda nel run (assorbendo il
                // trattino), si rimuove il SOLO numero di richiamo (la nota vera resta
                // letta a fondo pagina), si CONSUMA il solo frammento-NOTE spurio (le note
                // vere eventualmente trattenute restano, ri-emesse dopo) e la frase
                // prosegue nello stesso run. Vedi PALETTO nella testata.
                let last = runTexts[runTexts.count - 1]
                    .trimmingCharacters(in: .whitespacesAndNewlines)
                runTexts[runTexts.count - 1] = joiningBrokenWord(last, frag.completion)
                heldApparatus.remove(at: frag.index)
                runTexts.append(segment.text)   // stessa unità: la frase prosegue
                runPages.append(segment.sourcePage)
            } else {
                flushRun()                       // metà seguente NON è continuazione: chiudi
                runIdBase = segment.id
                runTexts = [segment.text]
                runPages = [segment.sourcePage]
            }
        } else if HOLDABLE_APPARATUS_ROLES.contains(segment.role),
                  let last = runTexts.last, bodyRunOpens(last) {
            heldApparatus.append(segment)        // nota dentro un paragrafo aperto: trattieni
        } else {
            flushRun()
            out.append(segment)  // confine di struttura / apparato non trattenibile: invariato
        }
    }
    flushRun()
    // Post-passo: le voci di bibliografia in corpo-piccolo (NOTE senza richiamo + pattern
    // autore-maiuscoletto) sono riconosciute alla radice come LETTERATURA — dopo la ricucitura
    // delle note spezzate, così una bibliografia cross-pagina già unita è riconosciuta intera.
    let withLetteratura = reclassifyBibliographyEntries(out)
    // Trattenimento della bibliografia di sezione fino a fine sezione — abilitato solo per la
    // famiglia Giappichelli/Photoshop (v16), no-op altrove. Permutazione pura (rete A).
    // I tratti barrati o aggiunti che sono una frase intera stanno in un blocco loro (RevisedText.swift, decisioni 57 e 58); senza, non cambia niente.
    return separatingRevisions(holdSectionBibliography ? holdGiappichelliSectionBibliography(withLetteratura) : withLetteratura)
}

/// Ruoli che aprono una sezione/capitolo (confine strutturale): i quattro livelli di heading
/// e il sommario di capitolo. Al confine, la bibliografia trattenuta della sezione appena
/// chiusa esce (prima del titolo che apre la sezione successiva).
private let GIAPPICHELLI_SECTION_BOUNDARY_ROLES: Set<String> = [
    SemanticCategory.HEADING_1.rawValue, SemanticCategory.HEADING_2.rawValue,
    SemanticCategory.HEADING_3.rawValue, SemanticCategory.HEADING_4.rawValue,
    SemanticCategory.CHAPTER_SUMMARY.rawValue,
]

/// Trattiene la bibliografia di sezione fino a FINE SEZIONE (v16).
/// Sul libro ogni § si apre con la sua nota bibliografica (o la trova a metà del discorso):
/// qui il blocco LETTERATURA viene TRATTENUTO e ri-emesso appena prima del titolo che apre la
/// sezione successiva (o a fondo documento se è l'ultima), così il discorso della sezione scorre
/// intero e la bibliografia arriva in coda con il suo earcon.
///
/// È una PERMUTAZIONE PURA dei segmenti — rete A per costruzione: ogni segmento compare
/// esattamente una volta, nessun testo è toccato (né perso, né duplicato, né spezzato). Il corpo
/// attorno al blocco spostato si ricuce da sé: i segmenti di corpo, già distinti a monte, restano
/// invariati e diventano adiacenti dove prima c'era la bibliografia in mezzo.
///
/// GUARDIA d'isolamento: agisce solo se il documento ha titoli di paragrafo § (HEADING_4 a firma
/// §, prodotti solo dalla foglia gated di build 30 → nella famiglia solo v16 li ha). Sui
/// volumi della famiglia a note numerate (niente §) è un no-op → byte-identici.
func holdGiappichelliSectionBibliography(_ segments: [ContentSegment]) -> [ContentSegment] {
    let letteratura = SemanticCategory.LETTERATURA.rawValue
    let heading4 = SemanticCategory.HEADING_4.rawValue
    let hasSectionMarkers = segments.contains {
        $0.role == heading4 && giappichelliIsSectionTitle($0.text)
    }
    guard hasSectionMarkers else { return segments }
    var out: [ContentSegment] = []
    out.reserveCapacity(segments.count)
    var pending: [ContentSegment] = []   // bibliografia trattenuta della sezione corrente
    for seg in segments {
        if GIAPPICHELLI_SECTION_BOUNDARY_ROLES.contains(seg.role) {
            out.append(contentsOf: pending)   // fine sezione: la bibliografia esce prima del titolo
            pending.removeAll(keepingCapacity: true)
            out.append(seg)
        } else if seg.role == letteratura {
            pending.append(seg)               // trattieni fino a fine sezione
        } else {
            out.append(seg)
        }
    }
    out.append(contentsOf: pending)           // ultima sezione: bibliografia a fondo documento
    return out
}

/// Il numero di un capoverso a più livelli in fondo a una frase: da solo, o dopo il richiamo di una nota che non ha il punto («…su tutta la terra” 77 3.4.3.»).
private let PARAGRAPH_NUMBER_RE = try! NSRegularExpression(pattern: "(?:^|(?<=[\\p{L}»”\"’)\\]] \\d{1,3}) )(\\d{1,2}(?:\\.\\d{1,2}){1,4}\\.)$")
/// Una frase che si ferma a una sigla: il numero dopo è il suo («Cfr. Ulp. 6.10.»). In maiuscolo, qualunque parola corta; in minuscolo solo quelle che si sa
/// («ad famil. 3.28.», «cap. 4.2.»), perché una frase finisce spesso con una parola corta.
private let SHORT_WORD_END_RE = try! NSRegularExpression(
    pattern: "(?<!\\p{L})(?:\\p{Lu}\\p{L}{0,4}|artt?|capp?|co|comm|parr?|para|paras|sez|sect?|ch|chap|voll?|lib|tit|tab|figg?|app|all|lett|nn?|nr|no|pp?|cc?|ss?"
        + "|op|cit|loc|ibid|id|orat|off|top|famil|fam|fin|leg|rep|att|div|inst|acad|tusc|phil|verr|cat|brut|ep|epist|hist|ann|nat|quint"
        + "|lat|inv|deor|civ|ben|clem|or|agr|rom|mem|carm|sat|iul|sent|tav|cl|def|prop|punt|racc|reg|mod|prot|es|ex|eq|fn|subsec|subpar)\\.$")

/// Il numero di un capoverso a più livelli («3.4.3.») che la divisione in frasi lascia in fondo alla frase prima, o da solo, sta con la frase che apre: se no
/// si sentiva in coda al blocco prima (28 dicembre 2026). I numeri a un livello solo («4.») restano come sono: nei codici sono migliaia, e vogliono una
/// misura loro.
func joiningParagraphNumbers(_ sentences: [String]) -> [String] {
    var out: [String] = [], number: String?
    for (i, sentence) in sentences.enumerated() {
        var s = sentence
        if let n = number { s = n + " " + s; number = nil }
        let whole = NSRange(sentence.startIndex..<sentence.endIndex, in: sentence)
        if i + 1 < sentences.count, let m = PARAGRAPH_NUMBER_RE.firstMatch(in: sentence, range: whole), let r = Range(m.range(at: 1), in: sentence),
           r.lowerBound > sentence.startIndex || !(sentences[..<i].last.map { SHORT_WORD_END_RE.firstMatch(in: $0, range: NSRange($0.startIndex..<$0.endIndex, in: $0)) != nil } ?? false) {
            number = String(sentence[r])
            s = String(s.dropLast(sentence.distance(from: r.lowerBound, to: r.upperBound))).trimmingCharacters(in: .whitespaces)
        }
        if !s.isEmpty { out.append(s) }
    }
    return out
}

/// Granularizza un singolo run di corpo (testi di `BODY` consecutivi della stessa
/// unità strutturale). Concatena, segmenta in frasi, raggruppa in blocchi ~target
/// senza mai spezzare una frase. Gli id dei blocchi sono deterministici e stabili
/// (`<idBase>#<k>`), così lo stesso input produce sempre lo stesso output.
private func granularizeRun(
    _ texts: [String], pages: [Int?], idBase: String, target: Int
) -> [ContentSegment] {
    // Giunzione DE-SILLABANTE: se una metà finisce con lettera+trattino e la successiva
    // inizia in minuscolo, è sillabazione di fine riga → si assorbe il trattino e si
    // concatena senza spazio ("giu-" + "stizia" → "giustizia"); altrimenti spazio
    // (comportamento invariato: il trattino+uppercase resta com'era, niente distorsioni).
    var joined = ""
    // Confini di provenienza: offset (in caratteri di `joined`) a cui comincia ciascuna metà
    // di origine, con la sua pagina del file. È la traccia che permette a ogni fetta di
    // dichiarare la pagina su cui il suo testo comincia DAVVERO, invece della pagina della
    // testa del paragrafo ricucito.
    var partStarts: [(offset: Int, page: Int?)] = []
    for (i, raw) in texts.enumerated() {
        let t = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if t.isEmpty { continue }
        let page = i < pages.count ? pages[i] : nil
        if joined.isEmpty {
            partStarts.append((0, page))
            joined = t
        } else if let halves = joiningRevisedHalves(joined, t) {
            // Le due metà di un tratto barrato o aggiunto a cavallo di pagina: un avviso solo prima e uno solo dopo.
            joined = halves.text
            partStarts.append((halves.offset, page))
        } else if endsWithLetterHyphenG(joined), let first = t.first, first.isLowercase {
            if !endsWithOwnHyphen(joined, before: t) { joined = String(joined.dropLast()) }
            partStarts.append((joined.count, page))   // la coda de-sillabata apre la metà nuova
            joined += t
        } else {
            joined += " "
            partStarts.append((joined.count, page))
            joined += t
        }
    }
    let sentences = joiningParagraphNumbers(splitIntoSentences(joined))
    if sentences.isEmpty { return [] }

    /// Pagina della metà di origine che copre l'offset dato (l'ultima che comincia non oltre).
    func page(atOffset offset: Int) -> Int? {
        var found: Int? = partStarts.first?.page
        for p in partStarts {
            if p.offset <= offset { found = p.page } else { break }
        }
        return found
    }

    // Offset di ciascuna frase dentro `joined`: le frasi sono sottostringhe di `joined` prodotte
    // in ordine, quindi un cursore che avanza le localizza senza ambiguità.
    var sentenceOffsets: [Int] = []
    var cursor = joined.startIndex
    for sentence in sentences {
        if let r = joined.range(of: sentence, range: cursor..<joined.endIndex) {
            sentenceOffsets.append(joined.distance(from: joined.startIndex, to: r.lowerBound))
            cursor = r.upperBound
        } else if let space = sentence.firstIndex(of: " "),
                  let r = joined.range(of: sentence[sentence.index(after: space)...], range: cursor..<joined.endIndex) {
            // Un capoverso col suo numero, che nel libro due spazi dividevano dal testo: la pagina è quella del testo.
            sentenceOffsets.append(joined.distance(from: joined.startIndex, to: r.lowerBound))
            cursor = r.upperBound
        } else {
            sentenceOffsets.append(joined.distance(from: joined.startIndex, to: cursor))
        }
    }

    var blocks: [(text: String, offset: Int)] = []
    var current = ""
    var currentOffset = 0
    for (i, sentence) in sentences.enumerated() {
        if current.isEmpty {
            current = sentence
            currentOffset = sentenceOffsets[i]
        } else if current.count + 1 + sentence.count <= target {
            current += " " + sentence
        } else {
            blocks.append((current, currentOffset))
            current = sentence  // una frase più lunga del target resta intera (blocco a sé)
            currentOffset = sentenceOffsets[i]
        }
    }
    if !current.isEmpty { blocks.append((current, currentOffset)) }

    return blocks.enumerated().map { index, block in
        ContentSegment(
            id: "\(idBase)#\(index)",
            role: SemanticCategory.BODY.rawValue,
            text: block.text,
            lengthCategory: "",
            acousticIntro: acousticIntroFor(SemanticCategory.BODY.rawValue, ""),
            sourcePage: page(atOffset: block.offset)
        )
    }
}

/// Offset di carattere (indici in `Array(text)`) a cui termina un confine di
/// frase ad alta confidenza (subito dopo il terminatore + eventuali virgolette di
/// chiusura). Stessa euristica CONSERVATIVA di `splitIntoSentences`. Lo usa il
/// piazzamento delle note (§ 7.3) per trovare la fine della frase che contiene il
/// richiamo: una nota breve si legge subito dopo quel confine.
public func sentenceBoundaryOffsets(_ text: String) -> [Int] {
    let chars = Array(text)
    let count = chars.count
    var bounds: [Int] = []
    var i = 0
    while i < count {
        let ch = chars[i]
        if ch == "." || ch == "!" || ch == "?" {
            // I segni di un tratto barrato o aggiunto (RevisedText.swift) non sono testo: quello che chiude sta con la frase, quello che apre con la dopo.
            var afterClosings = i + 1
            while afterClosings < count, CLOSING_CHARS.contains(chars[afterClosings]) || isRevisionMark(chars[afterClosings], closing: true) {
                afterClosings += 1
            }
            if afterClosings < count, chars[afterClosings].isWhitespace {
                var nextStart = afterClosings
                while nextStart < count, chars[nextStart].isWhitespace || isRevisionMark(chars[nextStart], closing: false) { nextStart += 1 }
                if nextStart < count, startsSentence(chars, nextStart, after: i) {
                    let isBoundary = (ch == ".")
                        ? !isAbbreviationBefore(chars, periodIndex: i) && !targetedSplitDateAt(chars, i, nextStart)
                            && !citationAbbreviationContinues(chars, i, nextStart) && !initialsBeforeAuthorSurname(chars, i, nextStart)
                        : true
                    if isBoundary {
                        bounds.append(afterClosings)
                        i = nextStart
                        continue
                    }
                }
            }
        }
        i += 1
    }
    return bounds
}

// MARK: - Segmentazione di frase (euristica conservativa)

/// Abbreviazioni italiane/giuridiche note (forma minuscola, senza punto finale,
/// punti interni conservati). Un punto fermo preceduto da una di queste NON è un
/// confine di frase. Lista chiusa; estendibile su evidenza di corpus reale.
let SENTENCE_ABBREVIATIONS: Set<String> = [
    // riferimenti normativi
    "art", "artt", "n", "nn", "nr", "co", "comma", "cost",
    "c.c", "c.p", "c.p.c", "c.p.p", "cc", "cpc", "cpp",
    "d.lgs", "dlgs", "d.l", "dl", "r.d", "rd", "t.u", "tu", "l", "lett",
    // riferimenti bibliografici / editoriali
    "cfr", "ss", "seg", "segg", "sg", "sgg", "es", "cap", "capp", "par", "parr",
    "p", "pp", "pag", "pagg", "vol", "voll", "fig", "tab", "ecc", "etc",
    "op", "cit", "vd", "ibid", "sub", "tit", "ed", "rist", "trad", "nota",
    // organi / soggetti
    "trib", "cass", "sez", "rel", "ord", "decr", "dott", "prof", "avv", "sig",
    "spa", "srl", "s.p.a", "s.r.l", "sec", "secc",
    // ── Estensione 2026-10-05 (cura intestazioni, voce abbreviazioni) ─────────────────────
    // Solo sigle delle CITAZIONI giuridiche italiane che nel corpus reale (52 volumi) sono
    // seguite quasi sempre dalla continuazione della citazione (data, numero, «Stato», città)
    // e quasi mai da un attacco di frase. Tra parentesi: occorrenze seguite da continuazione
    // / da attacco di frase. Escluse di proposito perché chiudono spesso una frase: «c.p.a.»
    // (33/32), «t.u.f.» (107/48), «civ.» (35/13), «pr.» (principium: alla rete di delta 12
    // spezzature curate contro 4 frasi chiuse male), «UE», «CEDU», «lav.». Ogni voce aggiunta è una
    // parola dopo la quale la frase non si chiude più: lista corta e sicura.
    "cons",    // Cons. Stato, Cons. St. (920/6)
    "st",      // Cons. St., St. lav. (37/2)
    "un",      // Cass. Sez. un. 1464-1983 (412/0)
    "sent",    // sent. 203/1989, Sent. A e B (373/1)
    "reg",     // reg. (UE) n., reg. Consob (484/1)
    "c.d", "cd", // c.d. Legge Pinto, cd. Jobs Act — «cosiddetto» (1302/7)
    "d.p.r",   // d.P.R. 22 dicembre 1986 (882/1)
    "r.d.l",   // r.d.l. 20 … (59/0)
    "g.u",     // G.U. 27 dicembre 1947 (715/1)
    "gazz", "uff", // Gazz. Uff. (19/0)
    "d.m",     // d.m. 12 gennaio 2001 (496/0)
    "att",     // disp. att. 2, att. min. 24 (1126/24)
    "min",     // att. min. 24, circ. Min. Lav. (403/2)
    "nt",      // nt. 7 — nota (1034/2)
    "conf",    // conf. Cass. — conforme (206/1)
    "spec",    // spec. 33 ss. — specialmente (141/0)
    "app",     // App. Milano — Corte d'appello (225/1)
    "pen",     // Cass. pen. Sez. III (82/2)
    "giur",    // Giur. it., Quot. giur. (96/2)
    "dir",     // Riv. dir. proc., dir. 70/50/CEE (217/1)
    "proc",    // Riv. dir. proc. (17/0)
    "giust",   // Giust. civ. 6 (67/0)
    "ult",     // ult. cit., da ult. Cass. (48/0)
    "ud", "dep", "rv", // ud. 21/06/2016, dep. 30/09/2016, Rv. 235793 (86/0)
]

/// Caratteri di chiusura ammessi dopo il terminatore e prima dello spazio.
let CLOSING_CHARS: Set<Character> = ["»", "\u{201D}", "\u{2019}", "\"", "'", ")", "]"]

/// Caratteri di apertura ammessi come inizio di una nuova frase.
let OPENING_CHARS: Set<Character> = ["«", "\u{201C}", "\u{2018}", "\"", "'", "(", "["]

/// Spezza un testo in frasi (in ordine, contenuto preservato), riconoscendo un
/// confine SOLO ad alta confidenza. Conservativo per costruzione: nel dubbio non
/// spezza. Un testo senza punteggiatura forte resta un'unica "frase".
public func splitIntoSentences(_ text: String) -> [String] {
    let chars = Array(text)
    let count = chars.count
    var sentences: [String] = []
    var start = 0
    var i = 0

    while i < count {
        let ch = chars[i]
        if ch == "." || ch == "!" || ch == "?" {
            // Consuma eventuali virgolette/parentesi di chiusura subito dopo.
            var afterClosings = i + 1
            while afterClosings < count, CLOSING_CHARS.contains(chars[afterClosings]) {
                afterClosings += 1
            }
            // Serve almeno uno spazio, poi un inizio-frase ad alta confidenza.
            if afterClosings < count, chars[afterClosings].isWhitespace {
                var nextStart = afterClosings
                while nextStart < count, chars[nextStart].isWhitespace { nextStart += 1 }
                if nextStart < count, startsSentence(chars, nextStart, after: i) {
                    let isBoundary = (ch == ".")
                        ? !isAbbreviationBefore(chars, periodIndex: i) && !targetedSplitDateAt(chars, i, nextStart)
                            && !citationAbbreviationContinues(chars, i, nextStart) && !initialsBeforeAuthorSurname(chars, i, nextStart)
                        : true
                    if isBoundary {
                        let sentence = String(chars[start..<afterClosings])
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        if !sentence.isEmpty { sentences.append(sentence) }
                        start = nextStart
                        i = nextStart
                        continue
                    }
                }
            }
        }
        i += 1
    }

    if start < count {
        let tail = String(chars[start..<count]).trimmingCharacters(in: .whitespacesAndNewlines)
        if !tail.isEmpty { sentences.append(tail) }
    }
    return sentences
}

/// Un carattere che può aprire una nuova frase: maiuscola, cifra, o virgoletta/
/// parentesi di apertura. Una minuscola NON apre una frase (guardia conservativa
/// contro i falsi confini, es. continuazioni di abbreviazione).
func isSentenceStart(_ c: Character) -> Bool {
    c.isUppercase || c.isNumber || OPENING_CHARS.contains(c)
}

// ── Le sigle col punto (giro «prova 4, segnalibri e sigle», 2026-11-11; LAYER2 § 7.6) ──────────────────────────────────────
//
// Il riconoscimento delle frasi tagliava dopo forme che non chiudono la frase: blocchi del corpo e pezzi di nota cominciavano a
// metà di una frase (le citazioni di sentenze e di norme, le iniziali dei nomi). Misurato sui 52 volumi del banco e sui tre
// documenti di studio, alle due generazioni (laboratorio `segnalibri_sigle/misure/`), tre FORME, ciascuna giustificata dai
// conteggi di ciò che segue il punto (attacchi di frase tipici contro continuazioni) e nessuna presa dalle parole di un libro:
//   1. dopo un terminatore, una PARENTESI d'apertura seguita da una minuscola non apre una frase («(art. 5).», «(v. Cass. …),»,
//      «(estensione …).», «(che …)»: riferimenti, fonti, esempi), salvo la lettera o il richiamo d'elenco fra parentesi («(a)»,
//      «(iv)», «(1a)»), che apre una voce, e salvo la parentesi che, chiusa, è seguita da una maiuscola o da una cifra: lì può
//      essere l'etichetta della frase che segue (riga a sé sulla pagina) o la fonte di quella prima, e resta un inizio; VIRGOLETTE
//      seguite da una minuscola continuano la frase solo dopo il punto di una sigla, di un numero o dei puntini («il P.M.
//      «può…»», «1. «le sentenze…»»): dopo una parola piena o dopo «?» e «!» spesso aprono una frase vera (un termine citato
//      che le fa da soggetto), e restano un inizio;
//   2. una sigla di INIZIALI («Q.Z.», «A.W.B.») seguita da un cognome in MAIUSCOLO e da una virgola («ZORBELLINI, …», «DE
//      ZORBELLINI, …», nomi inventati) è il nome di un autore in una citazione: il punto non chiude la frase;
//   3. le abbreviazioni delle citazioni di atti e bibliografiche di `CITATION_ABBREVIATIONS`, fuori dalla lista generale, dopo
//      cui non si è mai misurato un attacco di frase; salvo quando il testo riprende con una voce numerata fra parentesi e una
//      maiuscola («(2) V. …»: la nota seguente di un codice annotato), che resta un confine. Il CRITERIO d'ammissione (revisione
//      indipendente del giro, R7): forme generali della citazione di atti, disposizioni e bibliografia, quelle dei repertori di
//      stile giuridico, con zero attacchi di frase tipici dopo il punto sul banco, qualunque sia il numero di volumi che le usa (che
//      «disp. prel.» o «disp. coord.» compaiano in due volumi del banco è un caso del banco, non un tratto di quei libri); mai un
//      nome proprio (le abbreviazioni dei giuristi romani, pur senza attacchi di frase sul banco, sono parole di un genere di
//      libro). «fr.» è la forma generale del frammento citato, non un nome.
// Scartate dalla misura: le sigle dei codici e delle autorità che chiudono spesso la frase («t.u.f.», «c.p.a.», «p.a.», «a.C.»:
// dopo di loro un attacco di frase vero in un caso su tre o quattro), le cifre dopo le iniziali (un rimando di nota seguito dal
// numero di un paragrafo), i nomi abbreviati dei giuristi romani (parole di un solo genere di libro). La lista
// `SENTENCE_ABBREVIATIONS` resta com'era: la usano anche i titoli, che non cambiano.

/// Abbreviazioni delle citazioni (forma minuscola, punti interni conservati, senza il punto finale) dopo cui il punto non chiude
/// la frase, fuori da `SENTENCE_ABBREVIATIONS` perché valgono solo per il riconoscimento delle frasi (corpo e note), non per i
/// titoli. Fra parentesi: confini misurati dopo la forma alla build 65 (banco e documenti di studio, iOS 27), quanti seguiti da un
/// attacco di frase tipico. Tutte zero.
let CITATION_ABBREVIATIONS: Set<String> = [
    // atti
    "lgs",          // «d. lgs.» col numero o la data (426, 0)
    "d.lg",         // «d.lg.» (88, 0)
    "d.lgs.lt",     // del luogotenente (50, 0)
    "d.p.c.m",      // (39, 0)
    "r.d.lgs",      // (6, 0)
    "c.p.s", "dlgscps", // del Capo provvisorio, anche attaccata al «d.lgs.» (5 e 9, 0); la seconda in sole lettere, come «ccdd»
    // disposizioni e codici
    "trans",        // «disp. trans.» (98, 0)
    "prel",         // «disp. prel.» (47, 0)
    "coord",        // «disp. coord.», testo coordinato (98, 0)
    "nav",          // «cod. nav.», «c. nav.» (13, 0)
    "provv",        // provvedimento (7, 0)
    "delib",        // delibera (5, 0)
    "dec",          // decisione («Dec. quadro») (9, 0)
    "mod",          // modificato, modulo (11, 0)
    "leg",          // «med. leg.», «d. leg.» (9, 0)
    // bibliografia
    "enc",          // «Enc. giur.», «Enc. dir.» (31, 0)
    "comm",         // commentario, «Giur. comm.» (9, 0)
    "fasc",         // fascicolo (6, 0)
    "coll",         // collana, collezione (17, 0)
    "sentt",        // sentenze (15, 0)
    "num",          // numero (6, 0)
    "vv",           // versi (11, 0)
    "fr",           // frammento (19, 0)
    "eds",          // «(eds.)» (14, 0)
    "al",           // «et al.» (10, 0)
    "id",           // «Id.» (8, 0)
    "aa",           // «AA. VV.» (8, 0)
    "vs",           // versus (24, 0)
    "cc.dd", "ccdd", // cosiddetti, plurale di «c.d.» (4, 0)
]

/// Un inizio di frase ad alta confidenza in `at` (dopo gli spazi che seguono il terminatore in `terminator`): `isSentenceStart`,
/// ma con la forma 1 della testata. Una parentesi d'apertura seguita da una minuscola non apre una frase, salvo la voce
/// d'elenco fra parentesi (da una a quattro minuscole o cifre e la chiusa: «(a)», «(iv)», «(1a)»); virgolette seguite da una
/// minuscola non aprono una frase solo dopo il punto di una sigla, di un numero o dei puntini.
func startsSentence(_ chars: [Character], _ at: Int, after terminator: Int) -> Bool {
    let c = chars[at]
    guard isSentenceStart(c) else { return false }
    guard OPENING_CHARS.contains(c) else { return true }
    var k = at
    while k < chars.count, OPENING_CHARS.contains(chars[k]) || chars[k].isWhitespace { k += 1 }
    guard k < chars.count, chars[k].isLetter, chars[k].isLowercase else { return true }
    if c == "(" || c == "[" {
        var e = k
        while e < chars.count, e - k < 5, (chars[e].isLetter && chars[e].isLowercase) || (chars[e].isASCII && chars[e].isNumber) {
            e += 1
        }
        if e - k <= 4, e < chars.count, chars[e] == ")" || chars[e] == "]" { return true }
        // chiusa e seguita da una maiuscola o da una cifra (o non chiusa entro 300 caratteri): ambiguo, resta un inizio
        guard let close = matchingClose(chars, from: at, limit: 300) else { return true }
        var j = close + 1
        while j < chars.count, chars[j].isWhitespace { j += 1 }
        return j >= chars.count || chars[j].isUppercase || chars[j].isNumber
    }
    return !(chars[terminator] == "." && periodClosesSiglaNumberOrDots(chars, terminator))
}

/// La parentesi (tonda o quadra) che chiude quella aperta in `from`, entro `limit` caratteri; `nil` se non c'è.
func matchingClose(_ chars: [Character], from: Int, limit: Int) -> Int? {
    let open = chars[from], close: Character = open == "[" ? "]" : ")"
    var depth = 0, k = from
    while k < chars.count, k - from <= limit {
        if chars[k] == open { depth += 1 } else if chars[k] == close { depth -= 1; if depth == 0 { return k } }
        k += 1
    }
    return nil
}

/// Vero se il punto in `periodIndex` chiude una sigla (lettere separate da punti, un'iniziale), un numero o dei puntini: non
/// una parola piena e non una chiusura di virgolette o di parentesi.
func periodClosesSiglaNumberOrDots(_ chars: [Character], _ periodIndex: Int) -> Bool {
    guard periodIndex > 0 else { return false }
    let before = chars[periodIndex - 1]
    if before == "." { return true }                       // puntini
    if before.isNumber { return true }                     // «1.», «3.»
    guard before.isLetter else { return false }            // chiusura di virgolette o parentesi, altro
    let t = dottedToken(chars, periodIndex)
    return t.letters.count == 1 || t.dotted.contains(".")  // un'iniziale, una sigla puntata
}

/// Il token (corsa massima di lettere e punti) che finisce al punto `periodIndex`, in minuscolo, col punto finale tolto, e le
/// sue sole lettere.
private func dottedToken(_ chars: [Character], _ periodIndex: Int) -> (dotted: String, letters: String, raw: ArraySlice<Character>) {
    var begin = periodIndex - 1
    while begin >= 0, chars[begin].isLetter || chars[begin] == "." { begin -= 1 }
    let raw = chars[(begin + 1)...periodIndex]
    let letters = String(raw.filter { $0.isLetter }).lowercased()
    var dotted = String(raw).lowercased()
    if dotted.hasSuffix(".") { dotted.removeLast() }
    return (dotted, letters, raw)
}

/// Vero se il punto in `periodIndex` chiude un'abbreviazione di `CITATION_ABBREVIATIONS` (forma 3 della testata) e il testo non
/// riprende con una voce numerata fra parentesi seguita da una maiuscola.
func citationAbbreviationContinues(_ chars: [Character], _ periodIndex: Int, _ nextStart: Int) -> Bool {
    let t = dottedToken(chars, periodIndex)
    guard !t.letters.isEmpty, CITATION_ABBREVIATIONS.contains(t.dotted) || CITATION_ABBREVIATIONS.contains(t.letters) else { return false }
    // «(2) V. …»: una voce numerata comincia qui.
    var k = nextStart
    if k < chars.count, chars[k] == "(" {
        k += 1
        let d0 = k
        while k < chars.count, chars[k].isASCII, chars[k].isNumber { k += 1 }
        if k > d0, k - d0 <= 3, k < chars.count, chars[k] == ")" {
            k += 1
            if k < chars.count, chars[k].isWhitespace {
                while k < chars.count, chars[k].isWhitespace { k += 1 }
                if k < chars.count, chars[k].isUppercase { return false }
            }
        }
    }
    return true
}

/// Vero se il punto in `periodIndex` chiude una sigla di INIZIALI (due o più maiuscole, ciascuna col suo punto) e il testo
/// riprende con un cognome in maiuscolo — una o più parole di sole maiuscole, al più 40 caratteri — subito seguito da una
/// virgola (forma 2 della testata): il nome di un autore in una citazione.
func initialsBeforeAuthorSurname(_ chars: [Character], _ periodIndex: Int, _ nextStart: Int) -> Bool {
    let t = dottedToken(chars, periodIndex)
    guard t.letters.count >= 2, isInitialsSigla(Array(t.raw)) else { return false }
    var k = nextStart, longest = 0, run = 0
    while k < chars.count, k - nextStart <= 40 {
        let c = chars[k]
        if c.isLetter {
            guard c.isUppercase else { return false }
            run += 1; longest = max(longest, run)
        } else if c == "'" || c == "\u{2019}" || c == " " || c == "-" {
            run = 0
        } else if c == "," {
            return longest >= 2 && chars[k - 1] != " "
        } else {
            return false
        }
        k += 1
    }
    return false
}

/// Vero se il punto in `periodIndex` segue un'abbreviazione nota o una singola
/// iniziale → NON è un confine di frase. Un punto preceduto da sole cifre (es.
/// "1218.") NON è abbreviazione e può essere confine.
private func isAbbreviationBefore(_ chars: [Character], periodIndex: Int) -> Bool {
    // Token = run massima di lettere e punti che termina al punto corrente.
    var begin = periodIndex - 1
    while begin >= 0, chars[begin].isLetter || chars[begin] == "." {
        begin -= 1
    }
    let token = chars[(begin + 1)...periodIndex]
    let letters = token.filter { $0.isLetter }
    if letters.isEmpty { return false }     // punto dopo cifre → non abbreviazione
    if letters.count == 1 { return true }   // singola iniziale (es. "L.", "F.") → abbreviazione

    let dotted = String(token).lowercased()
    let dottedNoTrailingDot = dotted.hasSuffix(".") ? String(dotted.dropLast()) : dotted
    let plain = String(letters).lowercased()
    if SENTENCE_ABBREVIATIONS.contains(dottedNoTrailingDot) || SENTENCE_ABBREVIATIONS.contains(plain) { return true }
    // Cure mirate (TargetedSentenceRules): vuoto per ogni documento non registrato.
    let extra = TargetedSentenceRules.extraAbbreviations
    return !extra.isEmpty && (extra.contains(dottedNoTrailingDot) || extra.contains(plain))
}

// MARK: - Regole di frase delle cure mirate

/// Regole di frase aggiuntive delle CURE MIRATE (LAYER2 § 0-ter, `TargetedCures.sentenceRules`): le abbreviazioni delle
/// citazioni che un documento del registro usa e la lista generale non conosce, e la data spezzata a fine riga («18.2.»
/// seguito dall'anno) che non chiude la frase. Valori legati al compito (`TaskLocal`) e accesi SOLO da
/// `TargetedSentenceRules.with(_:_:)` attorno all'aggancio delle note e alla granularità di un documento del registro
/// (`ProcessingChain.run`): per ogni altro documento restano vuoti, e la segmentazione di frase è quella di sempre.
public enum TargetedSentenceRules {
    @TaskLocal public static var extraAbbreviations: Set<String> = []
    @TaskLocal public static var splitDates: Bool = false

    /// Esegue `body` con le regole di frase delle regole mirate date (nessun cambiamento se non ne portano).
    public static func with<R>(_ rules: Set<TargetedRule>, _ body: () throws -> R) rethrows -> R {
        let r = TargetedCures.sentenceRules(for: rules)
        if r.abbreviations.isEmpty && !r.splitDates { return try body() }
        return try $extraAbbreviations.withValue(r.abbreviations) {
            try $splitDates.withValue(r.splitDates) { try body() }
        }
    }
}

/// Vero (solo con `TargetedSentenceRules.splitDates`) se il punto in `periodIndex` chiude giorno e mese di una data
/// («18.2.») e il testo riprende con l'anno a quattro cifre (19.. o 20..): la data andata a capo, non una fine di frase.
func targetedSplitDateAt(_ chars: [Character], _ periodIndex: Int, _ nextStart: Int) -> Bool {
    guard TargetedSentenceRules.splitDates else { return false }
    var k = periodIndex - 1, month = 0
    while k >= 0, chars[k].isASCII, chars[k].isNumber { k -= 1; month += 1 }
    guard (1...2).contains(month), k >= 0, chars[k] == "." else { return false }
    var d = k - 1, day = 0
    while d >= 0, chars[d].isASCII, chars[d].isNumber { d -= 1; day += 1 }
    guard (1...2).contains(day), d < 0 || !(chars[d].isNumber || chars[d] == ".") else { return false }
    guard nextStart + 4 <= chars.count else { return false }
    let year = String(chars[nextStart..<(nextStart + 4)])
    guard year.allSatisfy({ $0.isASCII && $0.isNumber }), year.hasPrefix("19") || year.hasPrefix("20") else { return false }
    return nextStart + 4 == chars.count || !chars[nextStart + 4].isNumber
}
