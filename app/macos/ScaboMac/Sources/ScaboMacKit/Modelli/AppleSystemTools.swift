//
//  AppleSystemTools.swift
//  ScaboMacKit
//
//  Verifica REALE della disponibilità degli strumenti di sistema Apple che il catalogo elenca con motore
//  «strumento di sistema Apple». Non scarica nulla e non invia contenuti: interroga solo la disponibilità.
//
//  - Riconoscimento del testo e della struttura dei documenti (Vision): da macOS 26.
//  - Modello di linguaggio di sistema (Foundation Models, solo locale): da macOS 26, se Apple Intelligence
//    è attiva e la lingua è supportata. Non si usa mai la variante in cloud (`PrivateCloudComputeLanguageModel`):
//    non viene nominata né linkata.
//
//  L'identificazione avviene sull'`id` della voce di catalogo, che per questi strumenti è fisso.
//

import Foundation
#if canImport(Vision)
import Vision
#endif
#if canImport(FoundationModels)
import FoundationModels
#endif

public enum AppleSystemTools {

    /// Identificativi riservati alle voci di sistema del catalogo.
    public static let idVisionDocumenti = "apple-vision-documenti"
    public static let idVisionTesto = "apple-vision-testo"
    public static let idModelloSistema = "apple-modello-di-sistema"

    public static func isAvailable(_ entry: CatalogEntry) -> Bool {
        switch entry.id {
        case idVisionDocumenti: return visionDocumentsAvailable()
        case idVisionTesto: return visionTextAvailable()
        case idModelloSistema: return systemLanguageModelAvailable()
        default: return false
        }
    }

    // Col sistema minimo 26 (decisione 43, attuata il 9 dicembre 2026) i controlli di versione di macOS 15 e 26 sono tolti: le
    // richieste esistono sempre. Restano i controlli veri, che dipendono da altro: le lingue che la richiesta dichiara, e per il
    // modello di sistema la sua disponibilità, che varia con lingua, regione e Apple Intelligence.
    public static func visionDocumentsAvailable() -> Bool {
        #if canImport(Vision)
        // La richiesta dichiara le lingue: basta per dire «disponibile».
        return !RecognizeDocumentsRequest().supportedRecognitionLanguages.isEmpty
        #else
        return false
        #endif
    }

    public static func visionTextAvailable() -> Bool {
        #if canImport(Vision)
        return !RecognizeTextRequest().supportedRecognitionLanguages.isEmpty
        #else
        return false
        #endif
    }

    public static func systemLanguageModelAvailable() -> Bool {
        #if canImport(FoundationModels)
        return SystemLanguageModel.default.isAvailable
        #else
        return false
        #endif
    }
}
