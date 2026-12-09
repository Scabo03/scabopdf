//
//  EmptyReadingCause.swift
//  ScaboCore
//
//  PERCHÉ UN PDF NON HA DATO NIENTE DA LEGGERE (giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026).
//
//  La guardia di contenuto della catena (`ProcessingChain`, LAYER2 § 12.10-12.11) ferma l'apertura quando il PDF ha pagine ma la
//  struttura è vuota. Fino a questo giro diceva sempre che il PDF era senza testo leggibile, forse una scansione: falso per un PDF col
//  testo vero, selezionabile, che la catena aveva scartato tutto (il caso del PDF di appunti esportato da Pages col testo bianco sulle
//  pagine dipinte di nero, prima della decisione 44). Qui si conta che cosa è successo, e se ne fa la frase: la frase della scansione
//  resta per i PDF senza testo; per gli altri si dice quante righe di testo c'erano e perché nessuna è rimasta (invisibili, o arredo di
//  pagina, o non riconosciute come testo da leggere).
//
//  La frase non afferma mai che il PDF «non è una scansione»: una scansione può avere qualche riga di testo aggiunta al computer (un timbro,
//  un numero di pagina, una firma), che la costruzione toglie come arredo (rilievo 1 della revisione indipendente del giro). Quando c'è
//  almeno una riga d'arredo o non riconosciuta, la frase dice al condizionale che, se le pagine sono immagini, serve un passaggio di OCR,
//  anche se altre righe sono state tolte per il colore (rilievo N1); quando tutto il testo è stato tolto per il colore, parla solo del
//  colore. È un'attuazione prudente della richiesta del brief di non parlare di scansione (LAYER2 § 12.16, esito del giro della build 70):
//  non si toglie l'indicazione dell'OCR senza una decisione del maintainer.
//
//  Le pagine d'apparato di coda (indici, colophon) non si contano: la costruzione le emette come nodi (`.apparatus`), quindi una loro riga
//  visibile lascia la struttura non vuota e la guardia non scatta (rilievo 3 della revisione). Solo conti sulle righe dell'estrazione, fatti
//  con `detectFurniture` e `isInvisibleLine` come nella costruzione: niente testo del documento nelle frasi.
//

import Foundation

/// Quante righe di testo ha un'estrazione, e perché nessuna è rimasta nella lettura.
public struct EmptyReadingCause: Equatable, Sendable {
    /// Righe con almeno un carattere che non sia uno spazio.
    public let textLines: Int
    /// Righe di testo invisibile secondo la regola unica (`isInvisibleText`, decisione 44): nei documenti a testo chiaro su sfondo scuro il
    /// testo chiaro su uno sfondo chiaro come lui; negli altri, il testo chiaro.
    public let invisibleLines: Int
    /// Righe (visibili) tolte come arredo di pagina: testatine, piè di pagina, numeri di pagina, filigrane, timbri ripetuti
    /// (`detectFurniture`).
    public let furnitureLines: Int

    public init(textLines: Int, invisibleLines: Int, furnitureLines: Int) {
        self.textLines = textLines
        self.invisibleLines = invisibleLines
        self.furnitureLines = furnitureLines
    }

    /// I conti di un'estrazione.
    public static func of(_ extraction: PdfExtraction) -> EmptyReadingCause {
        let furniture = detectFurniture(extraction)
        let lightOnDark = extraction.lightTextOnDarkDocument == true
        var text = 0, invisible = 0, furn = 0
        for page in extraction.pages {
            for (lineIndex, line) in page.lines.enumerated() {
                let sm = summarizeLine(line)
                if sm.text.isEmpty { continue }
                text += 1
                if isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark) { invisible += 1; continue }
                if furniture.contains("\(page.pageIndex):\(lineIndex)") { furn += 1 }
            }
        }
        return EmptyReadingCause(textLines: text, invisibleLines: invisible, furnitureLines: furn)
    }

    /// La frase della guardia di contenuto, in prosa, per chi ascolta con VoiceOver.
    public var message: String {
        if textLines == 0 {
            // Nessun testo nel PDF: la frase di sempre.
            return "Il PDF è stato aperto, ma non contiene testo leggibile: con ogni probabilità "
                + "è una scansione di immagini priva del livello di testo. ScaboPDF non può "
                + "renderlo accessibile. Serve un PDF con testo selezionabile (o un passaggio "
                + "di OCR prima dell'importazione)."
        }
        let intro = textLines == 1 ? "Il PDF contiene del testo, ma la sua unica riga non è rimasta nella lettura. "
            : "Il PDF contiene del testo, ma nessuna delle sue \(textLines) righe è rimasta nella lettura. "
        // Tutto tolto per il colore, la causa della decisione 44: si dice che cosa ScaboPDF ha considerato invisibile, senza parlare di
        // scansioni.
        let seen = "Se sulla pagina il testo si vede, è un difetto di ScaboPDF."
        // Almeno una riga d'arredo o non riconosciuta: forse una scansione con qualche riga di testo aggiunta al computer (anche se altre
        // righe sono state tolte per il colore: rilievo N1 della revisione indipendente).
        let scanHint = "Se le pagine sono immagini, per esempio una scansione con un timbro o un numero di pagina aggiunti al computer, "
            + "serve un passaggio di OCR prima dell'importazione. Se sulla pagina si vede altro testo, selezionabile, è un difetto di ScaboPDF."
        if invisibleLines == textLines {
            return intro + (textLines == 1
                ? "La riga è bianca o quasi bianca, e ScaboPDF la considera invisibile, come un testo bianco su una pagina bianca: per questo non la legge. "
                : "Tutto il testo è bianco o quasi bianco, e ScaboPDF lo considera invisibile, come un testo bianco su una pagina bianca: per questo non lo legge. ")
                + seen
        }
        let other = textLines - invisibleLines - furnitureLines
        if textLines == 1 {
            let why = furnitureLines == 1 ? "La riga è un elemento di contorno della pagina, come una testatina, un numero di pagina o un timbro."
                : "La riga non è stata riconosciuta come testo da leggere."
            return intro + why + " " + scanHint
        }
        var parts: [String] = []
        if invisibleLines > 0 {
            parts.append("\(Self.righe(invisibleLines)) \(invisibleLines == 1 ? "è bianca o quasi bianca" : "sono bianche o quasi bianche"), "
                + "e ScaboPDF \(invisibleLines == 1 ? "la considera invisibile" : "le considera invisibili")")
        }
        if furnitureLines > 0 {
            parts.append("\(Self.righe(furnitureLines)) \(furnitureLines == 1 ? "è un elemento" : "sono elementi") di contorno della "
                + "pagina, come testatine, numeri di pagina o timbri")
        }
        if other > 0 {
            parts.append("\(Self.righe(other)) non \(other == 1 ? "è stata riconosciuta" : "sono state riconosciute") come testo da leggere")
        }
        let body = parts.count <= 1 ? parts.joined() : parts.dropLast().joined(separator: "; ") + "; e " + parts.last!
        // Qui non tutto è invisibile: c'è almeno una riga d'arredo o non riconosciuta.
        return intro + "Di queste, " + body + ". " + scanHint
    }

    /// «una riga» / «N righe».
    static func righe(_ n: Int) -> String { n == 1 ? "una riga" : "\(n) righe" }
}
