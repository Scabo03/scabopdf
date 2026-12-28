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

    /// Scelto due volte con la dimensione di sistema cambiata in mezzo: «com'era» resta quella di prima della prima scelta.
    func test_largeText_chosenTwice_withAnotherSystemSize() {
        let store = InMemoryKeyValueStore()
        applyLargeTextStart(store, systemStep: 9, lastStep: 11)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 1)
        applyLargeTextStart(store, systemStep: 3, lastStep: 11)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 4)
        leaveLargeTextStart(store)
        XCTAssertEqual(getStoredReadingTextSizeOffset(store), 0)
    }

    /// La guida fa provare una dimensione, e a metà la persona cambia tema: vale la dimensione della persona, non quella provata.
    func test_largeText_andTheSizeTriedByTheGuide() {
        let store = InMemoryKeyValueStore()
        func size() -> Int { getStoredReadingTextSizeOffset(store) }
        func tried(_ from: Int, _ to: Int) -> Int { setStoredReadingTextSizeOffset(store, to); return tryTextSize(store, from: from, to: to) }
        // Due prove di fila sono una: prima c'era 0. Il tema parte da lì, e lasciandolo si torna lì.
        XCTAssertEqual(tried(0, 1), 0)
        XCTAssertEqual(tried(1, 2), 0)
        applyLargeTextStart(store, systemStep: 3, lastStep: 11)
        XCTAssertEqual(size(), 4)
        XCTAssertEqual(store.getItem(PreferenceKeys.textSizeOnTrial), "", "la prova è finita: la guida non rimette più niente")
        // Col tema scelto, la guida ne fa provare un'altra; il tema si lascia prima che la guida finisca.
        XCTAssertEqual(tried(4, 5), 4)
        leaveLargeTextStart(store)
        XCTAssertEqual(size(), 0)
        XCTAssertEqual(store.getItem(PreferenceKeys.textSizeOnTrial), "")
        // Una dimensione scelta coi tasti A dopo la prova è della persona, e il tema la lascia stare.
        applyLargeTextStart(store, systemStep: 3, lastStep: 11)
        XCTAssertEqual(tried(4, 5), 4)
        setStoredReadingTextSizeOffset(store, 6)
        leaveLargeTextStart(store)
        XCTAssertEqual(size(), 6)
    }

    func test_clampsOnRead_forDirtyStoredValue() {
        let dirty = InMemoryKeyValueStore([PreferenceKeys.readingTextSizeOffset: "500"])
        XCTAssertEqual(getStoredReadingTextSizeOffset(dirty), READING_TEXT_SIZE_OFFSET_MAX)
    }
}
