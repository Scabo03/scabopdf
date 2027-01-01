//
//  LibraryWording.swift
//  ScaboChain
//
//  Le PAROLE della libreria che l'app Mac (ScaboPDF per Mac, giro «app unica per Mac, tappa A», 2026-11-08) dice come
//  l'iPad: il titolo della Home, il comando d'importazione, gli errori in prosa (§ 12.10) e la conferma dell'eliminazione
//  definitiva (§ 12.7). Fino a quel giro stavano letterali nei file UIKit dell'iPad (HomeViewController, DocumentOpener,
//  FileOptions), che ora le prendono da qui: le stesse frasi, in un posto solo. Solo Foundation.
//

import Foundation

public enum LibraryWording {
    /// Il titolo della schermata della Home (sull'iPad la scheda si chiama «Home», § 12.1).
    public static let homeTitle = "ScaboPDF"
    /// Il comando d'importazione (§ 12.8).
    public static let importDocument = "Importa un documento"

    /// Il titolo di ogni errore in prosa (§ 12.10) e il pulsante che lo chiude.
    public static let errorTitle = "Operazione non riuscita"
    public static let errorDismiss = "Ho capito"
    /// Il file scelto non si legge (copia temporanea fallita).
    public static let unreadablePickedFile = "Non è stato possibile leggere il file scelto. Riprova selezionandolo di nuovo."
    /// Il libro non c'è più nella libreria (aperto da un elenco rimasto indietro).
    public static let documentNoLongerAvailable = "Il documento non è più disponibile."
    /// All'apertura, se dopo una rielaborazione la posizione di lettura è stata ritrovata solo per pagina (§ 12.14). Per un
    /// testo normativo, senza pagine del file originale, si riparte vicino al punto di prima.
    public static func approximatePositionAnnouncement(isAkn: Bool) -> String {
        "Dopo la rielaborazione il punto in cui eri arrivato non è stato ritrovato con sicurezza: "
            + (isAkn ? "riparti vicino al punto di prima." : "riparti dall'inizio della stessa pagina.")
    }
    /// La sorgente d'archivio manca e la cache non si può usare: il libro non si riapre.
    public static let sourceMissing = "Il file di origine di questo documento non è più disponibile sul dispositivo, "
        + "quindi non può essere riaperto. Reimportalo per leggerlo di nuovo."

    /// L'eliminazione definitiva (§ 12.7): domanda, spiegazione, conferma.
    public static let definitiveDeleteAction = "Elimina definitivamente"
    public static let definitiveDeleteTitle = "Eliminare definitivamente?"
    public static func definitiveDeleteMessage(title: String, hasPersonalNote: Bool = false) -> String {
        "Il documento «\(title)» viene rimosso del tutto da ScaboPDF: "
            + "dall'archivio, da ogni collocazione, con "
            + (hasPersonalNote ? "segnalibri, posizione di lettura e la tua nota personale. " : "segnalibri e posizione di lettura. ")
            + "L'operazione non è reversibile."
    }

    /// La nota personale di un file (decisione 61): per ora solo su iPhone e iPad.
    public static let personalNoteTitle = "Nota personale"
    public static let writePersonalNote = "Scrivi una nota personale"
    public static let editPersonalNote = "Modifica la nota personale"
    /// Quando c'è una bozza: il testo di una nota che non si era fatto in tempo a salvare.
    public static let resumePersonalNote = "Riprendi la nota personale non salvata"
    public static let removePersonalNote = "Togli la nota personale"
    public static let removePersonalNoteTitle = "Togliere la nota personale?"
    public static func removePersonalNoteMessage(title: String) -> String {
        "La nota che hai scritto su «\(title)» viene tolta, e non si può riprendere. Il file resta com'è."
    }
}
