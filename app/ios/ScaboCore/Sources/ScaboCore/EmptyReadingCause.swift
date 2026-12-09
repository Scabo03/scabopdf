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
//  resta solo per i PDF senza testo; per gli altri si dice quante righe di testo c'erano e perché nessuna è rimasta (invisibili;
//  arredo di pagina; pagine d'apparato di coda).
//
//  Solo conti sulle righe dell'estrazione, fatti con `detectFurniture`, `isInvisibleLine` e `detectBackMatterApparatus` come nella
//  costruzione: niente testo del documento nelle frasi.
//

import Foundation

/// Quante righe di testo ha un'estrazione, e perché nessuna è rimasta nella lettura.
public struct EmptyReadingCause: Equatable, Sendable {
    /// Righe con almeno un carattere che non sia uno spazio.
    public let textLines: Int
    /// Righe di testo invisibile secondo la regola unica (`isInvisibleText`, decisione 44): nei documenti a testo chiaro su sfondo scuro il
    /// testo chiaro su uno sfondo chiaro come lui; negli altri, il testo chiaro.
    public let invisibleLines: Int
    /// Righe (visibili) tolte come arredo di pagina: testatine, piè di pagina, numeri di pagina, filigrane (`detectFurniture`).
    public let furnitureLines: Int
    /// Righe (visibili, non d'arredo) delle pagine d'apparato di coda che la lettura scarta (indici, colophon:
    /// `detectBackMatterApparatus`).
    public let backMatterLines: Int

    public init(textLines: Int, invisibleLines: Int, furnitureLines: Int, backMatterLines: Int) {
        self.textLines = textLines
        self.invisibleLines = invisibleLines
        self.furnitureLines = furnitureLines
        self.backMatterLines = backMatterLines
    }

    /// I conti di un'estrazione.
    public static func of(_ extraction: PdfExtraction) -> EmptyReadingCause {
        let furniture = detectFurniture(extraction)
        let apparatus = detectBackMatterApparatus(extraction, furniture)
        let lightOnDark = extraction.lightTextOnDarkDocument == true
        var text = 0, invisible = 0, furn = 0, back = 0
        for page in extraction.pages {
            for (lineIndex, line) in page.lines.enumerated() {
                let sm = summarizeLine(line)
                if sm.text.isEmpty { continue }
                text += 1
                if isInvisibleLine(sm, lightTextOnDarkDocument: lightOnDark) { invisible += 1; continue }
                if furniture.contains("\(page.pageIndex):\(lineIndex)") { furn += 1; continue }
                if apparatus[page.pageIndex] != nil { back += 1 }
            }
        }
        return EmptyReadingCause(textLines: text, invisibleLines: invisible, furnitureLines: furn, backMatterLines: back)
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
        let notAScan = "Non è una scansione, e un passaggio di OCR non servirebbe."
        if invisibleLines == textLines {
            return intro + "Tutto il testo ha lo stesso colore dello sfondo che ha sotto, per esempio bianco su una pagina bianca: "
                + "sulla pagina non si vede, e per questo ScaboPDF non lo legge. " + notAScan
        }
        let other = textLines - invisibleLines - furnitureLines - backMatterLines
        if textLines == 1 {
            let why = furnitureLines == 1 ? "La riga è un elemento di contorno della pagina, come una testatina o un numero di pagina."
                : backMatterLines == 1 ? "La riga sta in una pagina d'indice o di colophon alla fine del documento, che ScaboPDF non legge."
                : "La riga non è stata riconosciuta come testo da leggere."
            return intro + why + " " + notAScan + " Se sulla pagina il testo si vede, è un difetto di ScaboPDF."
        }
        var parts: [String] = []
        if invisibleLines > 0 {
            parts.append("\(Self.righe(invisibleLines)) \(invisibleLines == 1 ? "ha" : "hanno") lo stesso colore dello sfondo che "
                + "\(invisibleLines == 1 ? "ha" : "hanno") sotto, quindi sulla pagina non si \(invisibleLines == 1 ? "vede" : "vedono")")
        }
        if furnitureLines > 0 {
            parts.append("\(Self.righe(furnitureLines)) \(furnitureLines == 1 ? "è un elemento" : "sono elementi") di contorno della "
                + "pagina, come testatine e numeri di pagina")
        }
        if backMatterLines > 0 {
            parts.append("\(Self.righe(backMatterLines)) \(backMatterLines == 1 ? "sta" : "stanno") in pagine d'indice o di colophon "
                + "alla fine del documento, che ScaboPDF non legge")
        }
        if other > 0 {
            parts.append("\(Self.righe(other)) non \(other == 1 ? "è stata riconosciuta" : "sono state riconosciute") come testo da leggere")
        }
        let body = parts.count <= 1 ? parts.joined() : parts.dropLast().joined(separator: "; ") + "; e " + parts.last!
        return intro + "Di queste, " + body + ". " + notAScan + " Se sulla pagina il testo si vede, è un difetto di ScaboPDF."
    }

    /// «una riga» / «N righe».
    static func righe(_ n: Int) -> String { n == 1 ? "una riga" : "\(n) righe" }
}
