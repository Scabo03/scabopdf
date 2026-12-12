//
//  CorpusBaselines.swift
//  ScaboCore
//
//  The fixture → corpus → Layer 1 baseline registry. Faithful translation of
//  `app/src/measurement/corpusBaselines.ts`, preserved AS-IS.
//
//  Maps each on-device capture (by its filename-derived slug) to the Layer 1
//  corpus it belongs to and the committed baseline file under
//  pipeline/tests/snapshots/ that carries a `category_counts` map. Not every
//  fixture has a structural baseline (some snapshot families carry no
//  category_counts, and a few corpora have no full-document structural snapshot);
//  those set `baselineFile = nil` and the comparison degrades to a one-sided
//  report. The slug and corpus id are content-free: since 12 December 2026 they are the bank's neutral labels v01-v52
//  (decision 42; the names live only in the lab's correspondence), and the baselines carry the same labels. The dormant
//  capture flow (`app/ios/scripts/seed_fixtures.sh`, `pull_captures.sh`) names each capture after the seeded PDF file: if it is
//  ever revived, seed from the private fixtures' sigla-named links (`v24.pdf`, …) so the slugs below match.
//

import Foundation

/// A baseline file under pipeline/tests/snapshots/ (relative name only).
public struct CorpusBaselineEntry: Equatable, Sendable {
    /// Capture basename without the .capture.json suffix (the fixture slug).
    public var captureSlug: String
    /// Layer 1 corpus identifier (matches the baseline naming family).
    public var corpusId: String
    /// Baseline filename carrying `category_counts`, or nil when none exists.
    public var baselineFile: String?
    /// Why there is no structural baseline (only set when baselineFile is nil).
    public var note: String?

    public init(captureSlug: String, corpusId: String, baselineFile: String?, note: String? = nil) {
        self.captureSlug = captureSlug
        self.corpusId = corpusId
        self.baselineFile = baselineFile
        self.note = note
    }
}

/// The seven seeded fixtures. The four with a baseline use the snapshot carrying
/// `category_counts`; where two snapshots cover a corpus the earliest structural
/// snapshot is chosen. Verbatim from corpusBaselines.ts.
public let CORPUS_BASELINES: [CorpusBaselineEntry] = [
    CorpusBaselineEntry(
        captureSlug: "v32_pdf",
        corpusId: "v32",
        baselineFile: nil,
        note: "only a p040 matches-score snapshot exists for v32; no category_counts baseline."
    ),
    CorpusBaselineEntry(
        captureSlug: "v17_pdf",
        corpusId: "v17",
        baselineFile: "p018_baseline_v17.json"
    ),
    CorpusBaselineEntry(
        captureSlug: "v18_pdf",
        corpusId: "v18",
        baselineFile: nil,
        note: "no Vol. II structural snapshot in pipeline/tests/snapshots (only Vol. I and Vol. III)."
    ),
    CorpusBaselineEntry(
        captureSlug: "v26_pdf",
        corpusId: "v26",
        baselineFile: "p019_baseline_v26.json"
    ),
    CorpusBaselineEntry(
        captureSlug: "v20_pdf",
        corpusId: "v20",
        baselineFile: nil,
        note: "no Vol. IV structural snapshot in pipeline/tests/snapshots (only Vol. I and Vol. III)."
    ),
    CorpusBaselineEntry(
        captureSlug: "v24_pdf",
        corpusId: "v24",
        baselineFile: "p014_baseline_v24.json"
    ),
    CorpusBaselineEntry(
        captureSlug: "v30_pdf",
        corpusId: "v30",
        baselineFile: "p019_baseline_v30.json"
    ),
]

/// Looks up the registry entry for a capture slug, or nil if unknown.
public func corpusEntryForSlug(_ slug: String) -> CorpusBaselineEntry? {
    CORPUS_BASELINES.first { $0.captureSlug == slug }
}

/// Extracts the `category_counts` map from a parsed Layer 1 baseline object.
/// Returns nil when the object carries no category_counts (e.g. a matches-score or
/// pure-digest snapshot), so the caller degrades to a one-sided report rather than
/// inventing data.
///
/// `parsed` is an already-decoded JSON value (`JSONSerialization` output or an
/// equivalent Swift dictionary). Mirrors the TS `unknown` input. Only finite
/// numeric values are kept; JSON booleans (which bridge to `NSNumber`) are
/// excluded, matching the TS `typeof value === 'number'` guard.
public func extractCategoryCounts(_ parsed: Any?) -> [String: Int]? {
    guard let object = parsed as? [String: Any] else { return nil }
    guard let counts = object["category_counts"] as? [String: Any] else { return nil }
    var out: [String: Int] = [:]
    for (key, value) in counts {
        if let n = finiteJSONNumber(value) {
            out[key] = Int(n)
        }
    }
    return out
}

/// Returns the numeric value of a JSON scalar, excluding booleans and non-finite
/// values; nil for anything else. (JSON booleans bridge to `NSNumber`, so they are
/// filtered via the CoreFoundation boolean type id.)
private func finiteJSONNumber(_ value: Any) -> Double? {
    guard let number = value as? NSNumber else { return nil }
    if CFGetTypeID(number) == CFBooleanGetTypeID() { return nil }
    let d = number.doubleValue
    return d.isFinite ? d : nil
}
