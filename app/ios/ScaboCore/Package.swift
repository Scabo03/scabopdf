// swift-tools-version: 5.9
//
// ScaboCore — platform-agnostic Layer 2 logic for ScaboPDF.
//
// This package holds the deterministic, UI-free logic translated from the
// TypeScript app during the React Native → Swift migration (Piano di
// migrazione, banda OGGI, Fase 1). It is deliberately a separate, reusable
// SwiftPM library rather than code inside the app target so that:
//
//   * the same logic serves a future MuPDF-based extractor and a possible
//     macOS build (the extraction/classification seam is documented in
//     `PdfExtraction.swift`, Piano § 10);
//   * it imports ONLY Foundation (plus CryptoKit for SHA-256 fingerprints
//     since 2026-10-07: content anchors and the document fingerprint, and
//     NaturalLanguage since 2027-01-01: the language of a paragraph) — no
//     PDFKit, no UIKit, no SwiftUI — so it builds and tests on the macOS host
//     via `swift test` with no Simulator and no accessibility daemon (the
//     sandbox can run it today, exactly like the existing non-UI
//     `ScaboPDFExtractionTests` unit layer).
//
// Sistema minimo: 26 per iPhone, iPad e Mac (decisione 43 del maintainer, 8 dicembre 2026, LAYER2 § 12.16; attuata nel
// giro «build 7 del Mac e 70 dell'iPad», 9 dicembre 2026: prima iOS 15 e macOS 12). Forma con la stringa perché
// `swift-tools-version: 5.9` non conosce `.v26`, e alzare la versione degli strumenti cambierebbe il modo del linguaggio.
// macOS è dichiarato anche perché le prove girano sull'host.
import PackageDescription

let package = Package(
    name: "ScaboCore",
    platforms: [
        .iOS("26.0"),
        .macOS("26.0"),
    ],
    products: [
        .library(name: "ScaboCore", targets: ["ScaboCore"]),
    ],
    targets: [
        .target(name: "ScaboCore"),
        .testTarget(name: "ScaboCoreTests", dependencies: ["ScaboCore"]),
    ]
)
