//
//  Preferences.swift
//  ScaboCore
//
//  Persistent app-preferences LOGIC (theme selection + reading layout). Faithful
//  translation of `app/src/storage/preferences.ts`.
//
//  CONFINE LOGICA / PERSISTENZA. The TS reads/writes `@react-native-async-storage`
//  directly. Here the concrete persistence is abstracted behind `KeyValueStore`,
//  so the *logic* — the keys, the defaults, the validation of a stored value
//  against the closed vocabulary, the round-trip — is verifiable in memory today.
//  The real system-backed store (`UserDefaults`, the plan's replacement for
//  AsyncStorage) is a banda-successiva (POST-MAC) implementation of this same
//  protocol; it is intentionally absent here. `InMemoryKeyValueStore` is the
//  non-system implementation the logic and the tests run against.
//
//  Language difference (documented). The TS getters/setters are `async`
//  (AsyncStorage is promise-based) and the getters wrap the read in try/catch,
//  falling through to the default on any failure. The behaviour under test is the
//  default-and-validate logic, which is synchronous; the `KeyValueStore` boundary
//  is therefore synchronous and a missing/unknown value collapses to the default
//  exactly as the TS does. A concrete async store (UserDefaults is itself sync; a
//  future file/iCloud store could be async) is free to adapt at its own layer —
//  that is precisely what the boundary buys. A store that fails to read MUST
//  return `nil` (never throw), preserving "the getter never throws".
//

import Foundation

/// The minimal key/value persistence boundary the preferences logic depends on.
/// Mirrors the slice of AsyncStorage the TS uses (`getItem` / `setItem`).
public protocol KeyValueStore: AnyObject {
    /// Returns the stored string for `key`, or `nil` when absent or unreadable.
    func getItem(_ key: String) -> String?
    /// Stores `value` for `key`.
    func setItem(_ key: String, _ value: String)
}

/// An in-memory `KeyValueStore` — the non-system implementation used by the logic
/// and the tests. The concrete `UserDefaults`-backed store is banda POST-MAC.
public final class InMemoryKeyValueStore: KeyValueStore {
    private var storage: [String: String]

    public init(_ initial: [String: String] = [:]) {
        self.storage = initial
    }

    public func getItem(_ key: String) -> String? {
        storage[key]
    }

    public func setItem(_ key: String, _ value: String) {
        storage[key] = value
    }

    /// Mirrors `AsyncStorage.clear()` used by the TS test `beforeEach`.
    public func clear() {
        storage.removeAll()
    }
}

/// A `UserDefaults`-backed `KeyValueStore` — the real, system persistence for app preferences.
/// `UserDefaults` is Foundation-only (no UIKit), synchronous, and never throws on read, so it
/// satisfies the boundary contract exactly: a missing value returns `nil`. This is the concrete
/// store the app injects; the in-memory store stays for tests.
public final class UserDefaultsKeyValueStore: KeyValueStore {
    private let defaults: UserDefaults
    public init(_ defaults: UserDefaults = .standard) { self.defaults = defaults }
    public func getItem(_ key: String) -> String? { defaults.string(forKey: key) }
    public func setItem(_ key: String, _ value: String) { defaults.set(value, forKey: key) }
}

/// Storage keys, verbatim from the TS.
public enum PreferenceKeys {
    public static let layoutId = "@scabopdf/reading/layout"
    /// Livello di granularità di lettura GLOBALE di default (§ 7.7).
    public static let granularityLevel = "@scabopdf/reading/granularity"
    /// Prefisso della chiave PER-DOCUMENTO della granularità (§ 7.7, additivo).
    /// La chiave effettiva è `granularityLevelPrefix + documentId`.
    public static let granularityLevelPrefix = "@scabopdf/reading/granularity/"

    /// Toggle globale "Mostra numero pagine file originale" (§ 4.2).
    public static let showOriginalPageNumbers = "@scabopdf/reading/showOriginalPages"

    /// Offset GLOBALE della dimensione del testo di lettura (Fase 0 accessibilità visiva): passi sulla
    /// scala Dynamic Type a partire dalla dimensione di sistema (0 = come il sistema, >0 più grande).
    public static let readingTextSizeOffset = "@scabopdf/reading/textSizeOffset"
    /// L'offset di prima e quello messo dal tema «Testo grande» alla scelta («0 4»), per rimetterlo com'era. Vuota: il tema non l'ha mosso.
    public static let largeTextStart = "@scabopdf/reading/largeTextStart"
    /// L'offset di prima e quello che la guida ha fatto provare («0 1»): finché la guida non finisce, quello vero della persona è il primo.
    /// Vuota: la prova è finita.
    public static let textSizeOnTrial = "@scabopdf/reading/textSizeOnTrial"

    // Sistema di accessibilità visiva (design DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md).
    /// Fonte dell'aspetto: `followSystem` (A) o `appTheme` (B).
    public static let appearanceSource = "@scabopdf/reading/appearanceSource"
    /// Preset di lettura esclusivo (standard/comfort/ipovisione/calma).
    public static let readingPreset = "@scabopdf/reading/preset"
    /// Profilo di spaziatura (compact/standard/comfortable/generous).
    public static let spacingProfile = "@scabopdf/reading/spacing"
    /// Modalità accento (standard/monochrome).
    public static let accentMode = "@scabopdf/reading/accent"
    /// Guida di lettura (comfort opt-in).
    public static let readingGuide = "@scabopdf/reading/readingGuide"
    /// Note: annuncia a voce l'identità della nota (ripristina l'intro «Nota.»), mai-solo-suono.
    public static let noteSpokenLabels = "@scabopdf/reading/noteSpokenLabels"
    /// Note: riquadro visivo per le note (sordi vedenti).
    public static let noteVisualBox = "@scabopdf/reading/noteVisualBox"
    /// L'atmosfera (elettrico/ambra/acido), decisioni 49 e 51. Assente o vuota: quella di serie.
    public static let atmosphere = "@scabopdf/appearance/atmosphere"
    /// Quante decorazioni (full/discrete/none), decisione 48. Assente o vuota: come parte il tema.
    public static let decorationLevel = "@scabopdf/appearance/decorations"
    /// Pulsanti pieni o col solo contorno (filled/outlined), decisione 48. Assente o vuota: come parte il tema.
    public static let buttonFill = "@scabopdf/appearance/buttons"
    /// Luminosità del testo (soft/balanced/maximum), decisione 48. Assente o vuota: come parte il tema.
    public static let textBrightness = "@scabopdf/appearance/textBrightness"
    /// Flag: la schermata di scelta tema alla prima apertura è stata completata.
    public static let firstOpenCompleted = "@scabopdf/firstOpenCompleted"

    /// Chiave per-documento della granularità, derivata dall'id del documento.
    public static func documentGranularityLevel(_ documentId: String) -> String {
        granularityLevelPrefix + documentId
    }
}

// MARK: - Toggle pagine del file originale (§ 4.2)

/// Legge il toggle globale "Mostra numero pagine file originale" (§ 4.2). Default `true` quando
/// la preferenza non è mai stata espressa; resta `false` solo se l'utente l'ha spenta di proposito.
///
/// Il default era `false` quando accanto c'era SEMPRE la "pagina di visualizzazione" e questo
/// toggle aggiungeva una seconda informazione. Con l'Opzione A verticale la pagina di
/// visualizzazione non esiste più (il flusso non ha pagine di impaginazione): la pagina del file
/// è rimasta l'UNICO indicatore, e un default spento lasciava la barra senza alcun orientamento —
/// il contatore semplicemente non compariva. Acceso per difetto, spegnibile esplicitamente.
public func getStoredShowOriginalPageNumbers(_ store: KeyValueStore) -> Bool {
    guard let raw = store.getItem(PreferenceKeys.showOriginalPageNumbers) else { return true }
    return raw == "1"
}

public func setStoredShowOriginalPageNumbers(_ store: KeyValueStore, _ enabled: Bool) {
    store.setItem(PreferenceKeys.showOriginalPageNumbers, enabled ? "1" : "0")
}

// MARK: - Dimensione del testo di lettura (Fase 0 accessibilità visiva)

/// Limiti di sicurezza dell'offset globale della dimensione del testo (validazione dello store; il
/// clamp fine alla scala Dynamic Type avviene nella reading view, che conosce la scala delle
/// `UIContentSizeCategory`).
public let READING_TEXT_SIZE_OFFSET_MIN = -11
public let READING_TEXT_SIZE_OFFSET_MAX = 11

/// Legge l'offset globale della dimensione del testo, validato e clampato. Un valore mancante o non
/// numerico collassa a 0 (come il sistema), esattamente come gli altri default preferenze.
public func getStoredReadingTextSizeOffset(_ store: KeyValueStore) -> Int {
    guard let raw = store.getItem(PreferenceKeys.readingTextSizeOffset), let value = Int(raw) else {
        return 0
    }
    return min(max(READING_TEXT_SIZE_OFFSET_MIN, value), READING_TEXT_SIZE_OFFSET_MAX)
}

public func setStoredReadingTextSizeOffset(_ store: KeyValueStore, _ offset: Int) {
    let clamped = min(max(READING_TEXT_SIZE_OFFSET_MIN, offset), READING_TEXT_SIZE_OFFSET_MAX)
    store.setItem(PreferenceKeys.readingTextSizeOffset, String(clamped))
}

// MARK: - Il testo grande dei libri, su iPhone e iPad (decisione 50)

/// Dove il tema «Testo grande, contrasto massimo» porta il testo dei libri quando lo si sceglie: la prima delle taglie che il sistema
/// chiama «di accessibilità», l'ottava della scala (28 punti contro i 17 di serie, 1,65 volte: sul Mac lo stesso tema va da 16 a 26).
public let LARGE_TEXT_START_STEP = 7

/// L'offset da cui parte il testo dei libri. `systemStep` e `lastStep`: il gradino della dimensione di sistema e l'ultimo della scala. Chi
/// ha già il sistema a una taglia di accessibilità sale di un gradino solo, e chi col tasto A è già più su resta dov'è.
func largeTextStartingOffset(systemStep: Int, lastStep: Int, current: Int) -> Int {
    let start = max(LARGE_TEXT_START_STEP - systemStep, 1)
    return max(current, min(start, max(0, lastStep - systemStep)))
}

/// Una nota di due offset, quello di prima e quello messo al suo posto.
private func notedSizes(_ store: KeyValueStore, _ key: String) -> (before: Int, after: Int)? {
    let noted = (store.getItem(key) ?? "").split(separator: " ").compactMap { Int($0) }
    return noted.count == 2 ? (noted[0], noted[1]) : nil
}

/// L'offset della persona: quello di adesso, o quello di prima se adesso c'è ancora la dimensione che la guida ha fatto provare.
private func sizeOutsideTheTrial(_ store: KeyValueStore) -> Int {
    let current = getStoredReadingTextSizeOffset(store)
    return notedSizes(store, PreferenceKeys.textSizeOnTrial).flatMap { $0.after == current ? $0.before : nil } ?? current
}

/// La guida ha fatto provare un'altra dimensione. Più prove di fila sono una sola: prima di tutte c'era quella della persona, che torna.
@discardableResult
public func tryTextSize(_ store: KeyValueStore, from old: Int, to new: Int) -> Int {
    let before = notedSizes(store, PreferenceKeys.textSizeOnTrial).flatMap { $0.after == old ? $0.before : nil } ?? old
    store.setItem(PreferenceKeys.textSizeOnTrial, "\(before) \(new)")
    return before
}

/// La prova è finita: la guida è arrivata in fondo, o il tema ha già messo la dimensione giusta.
public func endTextSizeTrial(_ store: KeyValueStore) {
    if notedSizes(store, PreferenceKeys.textSizeOnTrial) != nil { store.setItem(PreferenceKeys.textSizeOnTrial, "") }
}

/// Si è appena scelto «Testo grande»: il testo dei libri parte più grande, e ci si ricorda com'era. Si chiama solo alla scelta: chi aveva
/// già il tema tiene la dimensione che ha. Scelto due volte di fila, «com'era» è prima della prima.
public func applyLargeTextStart(_ store: KeyValueStore, systemStep: Int, lastStep: Int) {
    var own = sizeOutsideTheTrial(store)
    if let noted = notedSizes(store, PreferenceKeys.largeTextStart), noted.after == own { own = noted.before }
    let start = largeTextStartingOffset(systemStep: systemStep, lastStep: lastStep, current: own)
    guard start != own else { return }
    endTextSizeTrial(store)
    setStoredReadingTextSizeOffset(store, start)
    store.setItem(PreferenceKeys.largeTextStart, "\(own) \(start)")
}

/// Si è scelto un altro tema: la dimensione torna com'era prima di «Testo grande», se da allora nessuno l'ha cambiata coi tasti A. Quella
/// scelta dalla persona resta; quella che la guida ha fatto provare no.
public func leaveLargeTextStart(_ store: KeyValueStore) {
    guard let noted = notedSizes(store, PreferenceKeys.largeTextStart) else { return }
    if sizeOutsideTheTrial(store) == noted.after {
        endTextSizeTrial(store)
        setStoredReadingTextSizeOffset(store, noted.before)
    }
    store.setItem(PreferenceKeys.largeTextStart, "")
}

// MARK: - Sistema di accessibilità visiva (Fonte dell'aspetto, preset, assi)

/// Default prima che l'utente scelga: `followSystem` (l'app rispecchia il sistema).
public let DEFAULT_APPEARANCE_SOURCE: AppearanceSource = .followSystem
/// Default del preset (equilibrio generalista).
public let DEFAULT_READING_PRESET: ReadingPreset = .standard
/// Default dello spaziatura (moderata).
public let DEFAULT_SPACING_PROFILE: SpacingProfile = .standard
/// Default dell'accento (sicuro per la visione dei colori).
public let DEFAULT_ACCENT_MODE: AccentMode = .standard

/// Fonte dell'aspetto memorizzata (default `followSystem`). Validata contro il
/// vocabolario chiuso; un valore mancante/sconosciuto collassa al default.
public func getStoredAppearanceSource(_ store: KeyValueStore) -> AppearanceSource {
    if let raw = store.getItem(PreferenceKeys.appearanceSource),
       let value = AppearanceSource(rawValue: raw) {
        return value
    }
    return DEFAULT_APPEARANCE_SOURCE
}

public func setStoredAppearanceSource(_ store: KeyValueStore, _ value: AppearanceSource) {
    store.setItem(PreferenceKeys.appearanceSource, value.rawValue)
}

/// Preset di lettura memorizzato (default `standard`).
public func getStoredReadingPreset(_ store: KeyValueStore) -> ReadingPreset {
    if let raw = store.getItem(PreferenceKeys.readingPreset),
       let value = ReadingPreset(rawValue: raw) {
        return value
    }
    return DEFAULT_READING_PRESET
}

public func setStoredReadingPreset(_ store: KeyValueStore, _ value: ReadingPreset) {
    store.setItem(PreferenceKeys.readingPreset, value.rawValue)
}

/// Profilo di spaziatura memorizzato (default `standard`).
public func getStoredSpacingProfile(_ store: KeyValueStore) -> SpacingProfile {
    if let raw = store.getItem(PreferenceKeys.spacingProfile),
       let value = SpacingProfile(rawValue: raw) {
        return value
    }
    return DEFAULT_SPACING_PROFILE
}

public func setStoredSpacingProfile(_ store: KeyValueStore, _ value: SpacingProfile) {
    store.setItem(PreferenceKeys.spacingProfile, value.rawValue)
}

/// Modalità accento memorizzata (default `standard`).
public func getStoredAccentMode(_ store: KeyValueStore) -> AccentMode {
    if let raw = store.getItem(PreferenceKeys.accentMode),
       let value = AccentMode(rawValue: raw) {
        return value
    }
    return DEFAULT_ACCENT_MODE
}

public func setStoredAccentMode(_ store: KeyValueStore, _ value: AccentMode) {
    store.setItem(PreferenceKeys.accentMode, value.rawValue)
}

/// Guida di lettura memorizzata (default `false`).
public func getStoredReadingGuide(_ store: KeyValueStore) -> Bool {
    store.getItem(PreferenceKeys.readingGuide) == "1"
}

public func setStoredReadingGuide(_ store: KeyValueStore, _ enabled: Bool) {
    store.setItem(PreferenceKeys.readingGuide, enabled ? "1" : "0")
}

/// Note annunciate a voce (default `false`): ripristina l'intro «Nota.» — mai-solo-suono.
public func getStoredNoteSpokenLabels(_ store: KeyValueStore) -> Bool {
    store.getItem(PreferenceKeys.noteSpokenLabels) == "1"
}

public func setStoredNoteSpokenLabels(_ store: KeyValueStore, _ enabled: Bool) {
    store.setItem(PreferenceKeys.noteSpokenLabels, enabled ? "1" : "0")
}

/// Riquadro visivo per le note (default `false`).
public func getStoredNoteVisualBox(_ store: KeyValueStore) -> Bool {
    store.getItem(PreferenceKeys.noteVisualBox) == "1"
}

public func setStoredNoteVisualBox(_ store: KeyValueStore, _ enabled: Bool) {
    store.setItem(PreferenceKeys.noteVisualBox, enabled ? "1" : "0")
}

/// La schermata di scelta tema alla prima apertura è stata completata? (default `false`).
public func getStoredFirstOpenCompleted(_ store: KeyValueStore) -> Bool {
    store.getItem(PreferenceKeys.firstOpenCompleted) == "1"
}

public func setStoredFirstOpenCompleted(_ store: KeyValueStore, _ done: Bool) {
    store.setItem(PreferenceKeys.firstOpenCompleted, done ? "1" : "0")
}

/// Applica in blocco un preset: scrive il preset E i valori di PARTENZA dei suoi assi
/// (spaziatura), lasciandoli poi regolabili singolarmente (design § 4.1: il preset è
/// un punto di partenza, non un lucchetto). Imposta anche la Fonte dell'aspetto su
/// `appTheme` (posizione B), perché scegliere un preset È scegliere un tema dell'app.
public func applyReadingPreset(_ store: KeyValueStore, _ preset: ReadingPreset) {
    setStoredAppearanceSource(store, .appTheme)
    setStoredReadingPreset(store, preset)
    setStoredSpacingProfile(store, preset.startingSpacing)
    // Calma suggerisce la guida di lettura; gli altri preset non la forzano.
    if preset == .calma { setStoredReadingGuide(store, true) }
    resetAppearanceAxes(store)
}

/// «Segui il sistema» (posizione A): chiaro o scuro lo sceglie il sistema, e i tre assi dell'aspetto tornano al punto di partenza.
public func applyFollowSystem(_ store: KeyValueStore) {
    setStoredAppearanceSource(store, .followSystem)
    resetAppearanceAxes(store)
}

// MARK: - L'atmosfera (decisione 49)

/// L'atmosfera di serie. È l'Elettrico: è quella che chi ha già l'app vede oggi, e nessuno si ritrova l'app di un altro colore senza
/// averlo chiesto. Il maintainer l'ha giudicata buona come partenza.
public let DEFAULT_ATMOSPHERE: Atmosphere = .elettrico

/// L'atmosfera scelta. Il tema non la tocca: `applyReadingPreset` e `applyFollowSystem` la lasciano com'è.
public func getStoredAtmosphere(_ store: KeyValueStore) -> Atmosphere {
    store.getItem(PreferenceKeys.atmosphere).flatMap(Atmosphere.init(rawValue:)) ?? DEFAULT_ATMOSPHERE
}

public func setStoredAtmosphere(_ store: KeyValueStore, _ value: Atmosphere) {
    store.setItem(PreferenceKeys.atmosphere, value.rawValue)
}

// MARK: - Decorazioni, pulsanti, luminosità del testo (decisione 48)

/// I tre assi come sono adesso: ciò che la persona ha scelto, e dove non ha scelto i valori con cui parte il tema.
public func getStoredAppearanceAxes(_ store: KeyValueStore) -> AppearanceAxes {
    var axes = AppearanceAxes.startingPoint(source: getStoredAppearanceSource(store), preset: getStoredReadingPreset(store))
    if let v = store.getItem(PreferenceKeys.decorationLevel).flatMap(DecorationLevel.init(rawValue:)) { axes.decorations = v }
    if let v = store.getItem(PreferenceKeys.buttonFill).flatMap(ButtonFill.init(rawValue:)) { axes.buttons = v }
    if let v = store.getItem(PreferenceKeys.textBrightness).flatMap(TextBrightness.init(rawValue:)) { axes.brightness = v }
    return axes
}

public func setStoredDecorationLevel(_ store: KeyValueStore, _ value: DecorationLevel) {
    store.setItem(PreferenceKeys.decorationLevel, value.rawValue)
}

public func setStoredButtonFill(_ store: KeyValueStore, _ value: ButtonFill) {
    store.setItem(PreferenceKeys.buttonFill, value.rawValue)
}

public func setStoredTextBrightness(_ store: KeyValueStore, _ value: TextBrightness) {
    store.setItem(PreferenceKeys.textBrightness, value.rawValue)
}

/// Toglie le scelte dei tre assi: tornano i valori con cui parte il tema. Il valore vuoto è «nessuna scelta» (il confine
/// `KeyValueStore` non ha una cancellazione).
public func resetAppearanceAxes(_ store: KeyValueStore) {
    for key in [PreferenceKeys.decorationLevel, PreferenceKeys.buttonFill, PreferenceKeys.textBrightness] {
        store.setItem(key, "")
    }
}

/// L'aspetto dell'app risolto dai valori memorizzati e dai tratti del sistema.
public func resolvedAppearance(_ store: KeyValueStore, traits: SystemAppearanceTraits) -> ResolvedAppearance {
    resolveAppearance(
        atmosphere: getStoredAtmosphere(store),
        source: getStoredAppearanceSource(store),
        preset: getStoredReadingPreset(store),
        accent: getStoredAccentMode(store),
        axes: getStoredAppearanceAxes(store),
        traits: traits)
}

/// Costruisce lo stile di lettura risolto dai valori memorizzati + i trait di
/// sistema. Un solo punto che unisce preferenze e stato di sistema per la reading view.
public func resolvedReadingStyle(
    _ store: KeyValueStore, traits: SystemAppearanceTraits
) -> ResolvedReadingStyle {
    resolveReadingStyle(
        source: getStoredAppearanceSource(store),
        preset: getStoredReadingPreset(store),
        spacing: getStoredSpacingProfile(store),
        accent: getStoredAccentMode(store),
        readingGuide: getStoredReadingGuide(store),
        noteSpokenLabels: getStoredNoteSpokenLabels(store),
        noteVisualBox: getStoredNoteVisualBox(store),
        atmosphere: getStoredAtmosphere(store),
        brightness: getStoredAppearanceAxes(store).brightness,
        traits: traits)
}

/// Reads the stored layout id, validating it against the closed vocabulary. A
/// missing or unknown value yields `.continuous`, the TS default.
public func getStoredLayoutId(_ store: KeyValueStore) -> LayoutId {
    if let raw = store.getItem(PreferenceKeys.layoutId),
       let layout = LayoutId(rawValue: raw) {
        return layout
    }
    return .continuous
}

public func setStoredLayoutId(_ store: KeyValueStore, _ layout: LayoutId) {
    store.setItem(PreferenceKeys.layoutId, layout.rawValue)
}

// MARK: - Granularità di lettura (§ 7.7) — default globale + override per-documento

/// Legge il livello di granularità GLOBALE, validandolo contro il vocabolario
/// chiuso `GranularityLevel`. Un valore mancante o fuori vocabolario collassa a
/// `DEFAULT_GRANULARITY_LEVEL` (fine/400), esattamente come tema e layout.
public func getStoredGranularityLevel(_ store: KeyValueStore) -> GranularityLevel {
    if let raw = store.getItem(PreferenceKeys.granularityLevel),
       let level = GranularityLevel(rawValue: raw) {
        return level
    }
    return DEFAULT_GRANULARITY_LEVEL
}

public func setStoredGranularityLevel(_ store: KeyValueStore, _ level: GranularityLevel) {
    store.setItem(PreferenceKeys.granularityLevel, level.rawValue)
}

/// Livello di granularità EFFETTIVO per un documento: l'override per-documento se
/// presente e valido (§ 7.7), altrimenti il default globale. Risoluzione a due
/// livelli che non spezza chi non ha mai scelto: documento → globale → default.
public func getDocumentGranularityLevel(_ store: KeyValueStore, documentId: String) -> GranularityLevel {
    if let raw = store.getItem(PreferenceKeys.documentGranularityLevel(documentId)),
       let level = GranularityLevel(rawValue: raw) {
        return level
    }
    return getStoredGranularityLevel(store)
}

public func setDocumentGranularityLevel(
    _ store: KeyValueStore, documentId: String, _ level: GranularityLevel
) {
    store.setItem(PreferenceKeys.documentGranularityLevel(documentId), level.rawValue)
}
