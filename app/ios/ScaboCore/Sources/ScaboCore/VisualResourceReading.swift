//
//  VisualResourceReading.swift
//  ScaboCore
//
//  LE PAROLE DELLA RISORSA APERTA (LAYER2 § 12.16, decisione 56): che cosa dice la finestra che si apre con «Leggi la tabella» o «Leggi le
//  scritte», uguale su iPhone, iPad e Mac. La vista è delle app; qui solo il testo, come in `ReadingSpeech`.
//

import Foundation

public enum VisualResourceReading {

    /// Il titolo della finestra.
    public static func title(for payload: VisualResourcePayload) -> String { payload.kind == .table ? "Tabella" : "Scritte" }

    /// La pagina del file originale, come nel valore dell'elemento della lettura.
    public static func page(of payload: VisualResourcePayload) -> String { "pagina \(payload.pageIndex + 1) del file originale" }

    /// Una riga stampata, a voce: i suoi pezzi da sinistra a destra, separati da una virgola dove il pezzo non finisce già con un segno.
    /// Le parole sono quelle del PDF.
    public static func spokenRow(_ row: [String]) -> String {
        var out = ""
        for piece in row {
            let p = piece.trimmingCharacters(in: .whitespacesAndNewlines)
            if p.isEmpty { continue }
            if let last = out.last { out += ",;:.!?".contains(last) ? " " : ", " }
            out += p
        }
        return out
    }

    // MARK: Cella per cella (giro 6 del banco di finanza, TableGrid.swift)

    /// I due modi di leggere una tabella: i nomi dei comandi che passano dall'uno all'altro.
    public static let byCells = "Cella per cella"
    public static let byRows = "Riga per riga"
    public static let preparingCells = "Divido la tabella in celle."
    /// Una cella senza scritte: detta, perché chi la percorre sappia che c'è.
    public static let emptyCell = "vuota"

    /// Che cos'è quello che si sta per percorrere: quanto è grande, e da dove vengono celle e parole.
    public static func cellsSummary(_ g: TableGrid) -> String {
        "\(g.rows) righe e \(g.columns) colonne. La divisione in celle la fa il sistema guardando la pagina; le parole sono quelle del PDF."
    }

    /// Quanto fidarsi: sempre detto, prima della tabella. Nelle prove qualche divisione è sbagliata anche senza segni di errore, e lo si dice.
    public static func cellsReliability(_ g: TableGrid) -> String {
        if !g.doubts.subtracting([.sameNames]).isEmpty {
            return "Attenzione: qui la divisione in celle è incerta, e un valore può trovarsi sotto il nome di un'altra colonna. Con «\(byRows)» senti la "
                + "tabella com'è stampata."
        }
        let names = g.doubts.contains(.sameNames) ? "Due o più colonne hanno lo stesso nome: per distinguerle conta il loro numero. " : ""
        return names + "Non ci sono segni di errore, ma la divisione può sbagliare lo stesso: per un dato importante confronta con «\(byRows)»."
    }

    /// Perché la tabella si legge riga per riga.
    public static let noCells = "Questa tabella non si divide in celle con sicurezza: la leggi riga per riga, com'è stampata."
    public static let noPage = "Questa pagina non si può dividere in celle: la tabella la leggi riga per riga, com'è stampata."
    /// Le celle arrivano mentre chi legge ha già scelto le righe: glielo si dice, senza spostargli il cursore.
    public static let cellsReady = "La tabella è pronta anche cella per cella."
    public static let lateCells = "Il sistema non ha risposto in tempo, e la tabella non è divisa in celle: la leggi riga per riga. Riaprila fra poco per riprovare."

    /// Le righe della finestra, già a voce; quelle vuote non ci sono.
    public static func spokenRows(_ content: VisualResourceContent) -> [String] {
        content.rows.map(spokenRow).filter { !$0.isEmpty }
    }
}
