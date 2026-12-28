//
//  ReadingTextSizePreferenceTests.swift
//  ScaboCoreTests
//
//  Fase 0 accessibilità visiva: la preferenza GLOBALE dell'offset di dimensione del testo. Logica
//  pura (default, validazione, clamp, round-trip) verificabile in memoria, come le altre preferenze.
//

import XCTest
@testable import ScaboCore

final class ReadingTextSizePreferenceTests: XCTestCase {

    func test_default_isZero_whenAbsent() {
        let store = InMemoryKeyValueStore()
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 0)
    }

    func test_default_isZero_whenNonNumeric() {
        let store = InMemoryKeyValueStore([PreferenceKeys.readingTextSizeOffset: "abc"])
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 0)
    }

    func test_roundTrip_preservesValueInRange() {
        let store = InMemoryKeyValueStore()
        setStoredReadingTextSizeOffset(store, 3)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 3)
        setStoredReadingTextSizeOffset(store, -2)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), -2)
    }

    func test_clampsOnWrite() {
        let store = InMemoryKeyValueStore()
        setStoredReadingTextSizeOffset(store, 999)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), READING_TEXT_SIZE_OFFSET_MAX)
        setStoredReadingTextSizeOffset(store, -999)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), READING_TEXT_SIZE_OFFSET_MIN)
    }

    // MARK: Il testo grande dei libri (decisione 50)

    /// Dalla dimensione di serie si arriva alla prima taglia di accessibilità; chi ha il sistema già grande sale di un gradino; chi è in cima
    /// alla scala resta lì; chi coi tasti A è già più su non torna giù.
    func test_largeText_startingOffset() {
        XCTAssertEqual(largeTextStartingOffset(systemStep: 3, lastStep: 11, current: 0), 4)
        XCTAssertEqual(largeTextStartingOffset(systemStep: 0, lastStep: 11, current: 0), 7)
        XCTAssertEqual(largeTextStartingOffset(systemStep: 7, lastStep: 11, current: 0), 1)
        XCTAssertEqual(largeTextStartingOffset(systemStep: 10, lastStep: 11, current: 0), 1)
        XCTAssertEqual(largeTextStartingOffset(systemStep: 11, lastStep: 11, current: 0), 0)
        XCTAssertEqual(largeTextStartingOffset(systemStep: 3, lastStep: 11, current: 6), 6)
        XCTAssertEqual(largeTextStartingOffset(systemStep: 3, lastStep: 11, current: -2), 4)
    }

    /// Chi aveva già il tema non passa dalla scelta: la sua dimensione è quella salvata, o quella del sistema.
    func test_largeText_doesNotTouchWhoAlreadyHasTheTheme() {
        let store = InMemoryKeyValueStore()
        applyReadingPreset(store, .ipovisione)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 0)
        leaveLargeTextStart(store)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 0)
    }

    /// Scelto due volte di fila, non si dimentica com'era prima; rimesso una volta, non si rimette più.
    func test_largeText_chosenTwice_thenLeft() {
        let store = InMemoryKeyValueStore()
        setStoredReadingTextSizeOffset(store, 1)
        applyLargeTextStart(store, systemStep: 3, lastStep: 11)
        applyLargeTextStart(store, systemStep: 3, lastStep: 11)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 4)
        leaveLargeTextStart(store)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 1)
        setStoredReadingTextSizeOffset(store, 4)
        leaveLargeTextStart(store)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 4)
    }

    func test_clampsOnRead_forDirtyStoredValue() {
        let dirty = InMemoryKeyValueStore([PreferenceKeys.readingTextSizeOffset: "500"])
        XCTAssertEqual(getStoredReadingTextSizeOffset(dirty), READING_TEXT_SIZE_OFFSET_MAX)
    }
}
