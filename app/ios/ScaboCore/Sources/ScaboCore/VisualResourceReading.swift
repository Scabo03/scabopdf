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

    /// Le righe della finestra, già a voce; quelle vuote non ci sono.
    public static func spokenRows(_ content: VisualResourceContent) -> [String] {
        content.rows.map(spokenRow).filter { !$0.isEmpty }
    }
}
