//
//  main.swift — scaboguide-documento
//  Scrive il DOCUMENTO DELLA GUIDA (`Resources/Documento della guida.pdf`): un testo originale, scritto per la guida di
//  ScaboPDF (decisione 47), che non viene da nessun libro. È un PDF vero, con titoli, paragrafi, un cambio di pagina e una
//  nota a piè di pagina per sezione: la guida lo importa con la catena vera, così mostra l'app com'è. Solo sul Mac di
//  sviluppo (AppKit), mai dentro l'app; si rilancia solo se il testo cambia (il PDF è nel deposito, con la sua impronta).
//
//  Uso, dalla cartella del pacchetto: `swift run scaboguide-documento`
//

#if os(macOS)
import AppKit
import Foundation

/// Un blocco del documento.
enum Blocco {
    case titolo(String)
    case sottotitolo(String)
    case intestazione(String)
    /// Un paragrafo; `richiamo` è il numero della nota richiamata alla fine del paragrafo, se c'è.
    case paragrafo(String, richiamo: Int?)
    case nuovaPagina
}

/// Il testo del documento. Ogni sezione ha la sua nota, in fondo alla pagina dove sta il richiamo.
let blocchi: [Blocco] = [
    .titolo("Prova di lettura"),
    .sottotitolo("Il documento della guida di ScaboPDF"),
    .intestazione("1. Come si legge"),
    .paragrafo("Questo documento è stato scritto per la guida di ScaboPDF e non viene da nessun libro. Serve a provare "
               + "l'app senza toccare i tuoi documenti: alla fine della guida puoi tenerlo nella libreria, oppure lasciarlo "
               + "andare.", richiamo: nil),
    .paragrafo("Nel testo si avanza da un elemento all'altro senza ostacoli, anche quando continua nella pagina seguente. "
               + "La nota non interrompe la lettura: arriva dopo la frase che la richiama", richiamo: 1),
    .paragrafo("Gli elementi hanno una misura pensata per l'ascolto: abbastanza lunghi da contenere un pensiero compiuto, "
               + "abbastanza brevi da poterli riascoltare senza perdere il filo. La misura si sceglie nelle Impostazioni, alla "
               + "voce della granularità di lettura.", richiamo: nil),
    .paragrafo("I titoli sono elementi a sé. Chi usa VoiceOver li riconosce dal ruolo di intestazione e li raggiunge col "
               + "rotore, uno dopo l'altro; chi legge con gli occhi li vede in un corpo più grande, con lo spazio prima e dopo.",
               richiamo: nil),
    .nuovaPagina,
    .intestazione("2. I comandi stanno a parte"),
    .paragrafo("Nel testo non c'è nessun pulsante. I comandi del documento, come la dimensione del testo e i segnalibri, "
               + "stanno in un contenitore separato, che si raggiunge con un gesto apposta", richiamo: 2),
    .paragrafo("Questa separazione permette di leggere un libro di mille pagine senza mai inciampare in un comando a metà "
               + "di un capitolo. Fra i comandi c'è anche Indietro, che riporta alla Home.", richiamo: nil),
    .paragrafo("Nella barra dei comandi ci sono il selettore del layout, la ricerca nel libro, i segnalibri e i due tasti "
               + "della dimensione del testo. Quando la dimensione cambia, l'app rifà l'impaginazione di tutto il documento: su "
               + "un libro lungo serve qualche secondo.", richiamo: nil),
    .paragrafo("Il punto di lettura non si perde: chiudendo il documento e riaprendolo, la lettura riparte dall'ultimo "
               + "elemento raggiunto, anche quando nel frattempo si sono letti altri libri.", richiamo: nil),
    .nuovaPagina,
    .intestazione("3. Segni e richiami"),
    .paragrafo("Un segnalibro ricorda un punto del documento: si mette con le azioni dell'elemento e si ritrova nella "
               + "finestra dei segnalibri, anche dopo aver chiuso e riaperto il documento", richiamo: 3),
    .paragrafo("Un segnalibro può avere un nome e uno o più tag. I tag valgono per tutta la libreria: dalla Home si "
               + "ritrovano insieme i segnalibri di ogni documento che porta lo stesso tag.", richiamo: nil),
    .paragrafo("Questa è l'ultima sezione. Quando hai finito di provare, torna alla Home: la guida ti chiede che cosa "
               + "tenere e rimette il resto com'era.", richiamo: nil),
]

/// Il testo delle note, per numero.
let note: [Int: String] = [
    1: "Questa è la nota della prima sezione. Prima di lei, al posto della parola «Nota», si sente un breve suono; fra le sue "
        + "azioni, «Vai al testo del richiamo» riporta alla frase che la richiama.",
    2: "Con VoiceOver il gesto è lo strofinamento a due dita. Con una tastiera, Comando E apre gli strumenti dell'elemento e "
        + "Comando J salta fra la nota e il suo richiamo.",
    3: "Per chi vede, dallo stesso menu dei segnalibri si può anche sottolineare una parte del testo.",
]

// MARK: - Impaginazione (A4, un solo carattere di famiglia Times New Roman, corpi diversi per ruolo)

let pagina = CGRect(x: 0, y: 0, width: 595.28, height: 841.89)
let margine: CGFloat = 72
let larghezza = pagina.width - 2 * margine
let corpo: CGFloat = 12
let corpoNota: CGFloat = 9

func font(_ nome: String, _ size: CGFloat) -> NSFont {
    NSFont(name: nome, size: size) ?? NSFont.systemFont(ofSize: size)
}
let tondo = "TimesNewRomanPSMT"
let neretto = "TimesNewRomanPS-BoldMT"
let corsivo = "TimesNewRomanPS-ItalicMT"

func stile(_ interlinea: CGFloat, dopo: CGFloat, allinea: NSTextAlignment = .justified) -> NSParagraphStyle {
    let p = NSMutableParagraphStyle()
    p.lineSpacing = interlinea
    p.paragraphSpacing = dopo
    p.alignment = allinea
    p.hyphenationFactor = 0
    return p
}

func testo(_ blocco: Blocco) -> NSAttributedString? {
    switch blocco {
    case .titolo(let t):
        return NSAttributedString(string: t, attributes: [.font: font(neretto, 22), .paragraphStyle: stile(2, dopo: 6, allinea: .left)])
    case .sottotitolo(let t):
        return NSAttributedString(string: t, attributes: [.font: font(corsivo, 13), .paragraphStyle: stile(2, dopo: 20, allinea: .left)])
    case .intestazione(let t):
        return NSAttributedString(string: t, attributes: [.font: font(neretto, 15), .paragraphStyle: stile(2, dopo: 10, allinea: .left)])
    case .paragrafo(let t, let richiamo):
        let s = NSMutableAttributedString(string: t, attributes: [.font: font(tondo, corpo), .paragraphStyle: stile(3, dopo: 12)])
        if let n = richiamo {
            // Il richiamo: la cifra in apice, a corpo piccolo, attaccata alla parola; poi il punto della frase.
            s.append(NSAttributedString(string: String(n), attributes: [.font: font(tondo, 7.5), .baselineOffset: 4.5,
                                                                         .paragraphStyle: stile(3, dopo: 12)]))
            s.append(NSAttributedString(string: ".", attributes: [.font: font(tondo, corpo), .paragraphStyle: stile(3, dopo: 12)]))
        }
        return s
    case .nuovaPagina:
        return nil
    }
}

func altezza(_ s: NSAttributedString) -> CGFloat {
    ceil(s.boundingRect(with: CGSize(width: larghezza, height: 10_000), options: [.usesLineFragmentOrigin, .usesFontLeading]).height)
}

func testoNota(_ n: Int) -> NSAttributedString {
    let s = NSMutableAttributedString(string: "\(n) ", attributes: [.font: font(tondo, corpoNota), .paragraphStyle: stile(1, dopo: 4)])
    s.append(NSAttributedString(string: note[n] ?? "", attributes: [.font: font(tondo, corpoNota), .paragraphStyle: stile(1, dopo: 4)]))
    return s
}

// MARK: - Scrittura del PDF

let destinazione = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    .appendingPathComponent("Sources/ScaboGuide/Resources/Documento della guida.pdf")
var box = pagina
let info: [CFString: Any] = [
    kCGPDFContextTitle: "Prova di lettura",
    kCGPDFContextCreator: "ScaboPDF, documento della guida",
    kCGPDFContextAuthor: "ScaboPDF",
]
guard let consumer = CGDataConsumer(url: destinazione as CFURL),
      let ctx = CGContext(consumer: consumer, mediaBox: &box, info as CFDictionary) else {
    FileHandle.standardError.write(Data("non riesco a creare il PDF\n".utf8))
    exit(1)
}

/// Le pagine: i blocchi di ciascuna e le note richiamate.
var pagine: [[Blocco]] = [[]]
for b in blocchi {
    if case .nuovaPagina = b { pagine.append([]) } else { pagine[pagine.count - 1].append(b) }
}

for blocchiPagina in pagine {
    ctx.beginPDFPage(nil)
    let gc = NSGraphicsContext(cgContext: ctx, flipped: true)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = gc
    // Il sistema di coordinate dall'alto, come la pagina che si legge.
    ctx.translateBy(x: 0, y: pagina.height)
    ctx.scaleBy(x: 1, y: -1)
    var y = margine
    var richiami: [Int] = []
    for b in blocchiPagina {
        guard let s = testo(b) else { continue }
        let h = altezza(s)
        s.draw(with: CGRect(x: margine, y: y, width: larghezza, height: h + 4), options: [.usesLineFragmentOrigin, .usesFontLeading])
        y += h + ((s.attribute(.paragraphStyle, at: 0, effectiveRange: nil) as? NSParagraphStyle)?.paragraphSpacing ?? 0)
        if case .paragrafo(_, let r?) = b { richiami.append(r) }
    }
    // Le note in fondo alla pagina, sopra il margine, con un filetto corto sopra.
    if !richiami.isEmpty {
        let testi = richiami.map(testoNota)
        let altezze = testi.map(altezza)
        var yNote = pagina.height - margine - altezze.reduce(0, +) - CGFloat(testi.count - 1) * 4
        NSColor.black.setStroke()
        let filetto = NSBezierPath()
        filetto.move(to: CGPoint(x: margine, y: yNote - 8))
        filetto.line(to: CGPoint(x: margine + larghezza * 0.3, y: yNote - 8))
        filetto.lineWidth = 0.5
        filetto.stroke()
        for (t, h) in zip(testi, altezze) {
            t.draw(with: CGRect(x: margine, y: yNote, width: larghezza, height: h + 4), options: [.usesLineFragmentOrigin, .usesFontLeading])
            yNote += h + 4
        }
    }
    NSGraphicsContext.restoreGraphicsState()
    ctx.endPDFPage()
}
ctx.closePDF()
print("scritto \(destinazione.path)")
#else
print("solo su macOS")
#endif
