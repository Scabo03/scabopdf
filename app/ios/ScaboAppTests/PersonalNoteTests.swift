//
//  PersonalNoteTests.swift
//  ScaboAppTests
//
//  La nota personale di un file (decisione 61): che cosa dice la riga, che cosa si vede, e la finestra che non perde quello che si è scritto. Testi inventati.
//

import ScaboChain
import ScaboCore
import UIKit
import XCTest

@testable import ScaboApp

final class PersonalNoteTests: XCTestCase {

    private func doc(_ note: String?) -> ArchivedDocument {
        var d = ArchivedDocument(id: "f", title: "Il mulino", sourceFileName: "m.pdf", importedAt: Date(timeIntervalSince1970: 0), sourcePageCount: 3)
        d.personalNote = note
        return d
    }

    private func buttons(_ cell: LibraryRowCell) -> [UIButton] { cell.accessibilityElements?.compactMap { $0 as? UIButton } ?? [] }
    private func mark(_ cell: LibraryRowCell) -> UIView? { cell.contentView.subviews.first { $0.accessibilityIdentifier == "row.noteMark" } }

    /// VoiceOver dice la nota dopo l'etichetta, che resta quella di sempre; il segno a vista non è un elemento in più.
    func test_row_saysTheNoteAsItsValue_andShowsAMark() throws {
        let cell = LibraryRowCell(style: .default, reuseIdentifier: nil)
        cell.configure(file: doc("Da finire.\nChiedere della ruota."))
        let file = try XCTUnwrap(buttons(cell).first)
        XCTAssertEqual(file.accessibilityLabel, "Il mulino, documento, 3 pagine")
        XCTAssertEqual(file.accessibilityValue, "Nota personale: Da finire.\nChiedere della ruota.")
        XCTAssertFalse(file.accessibilityHint?.contains("Nota") ?? false, "non nel suggerimento, che si può spegnere")
        XCTAssertEqual(buttons(cell).count, 2)
        XCTAssertEqual(mark(cell)?.isHidden, false)
        XCTAssertEqual(mark(cell)?.isAccessibilityElement, false)
        // I segni hanno un nome anche qui, e una nota scritta in un'altra lingua ha la sua voce (decisioni 59 e 60).
        cell.configure(file: doc("pag. 3 → 5, con α ≤ 2"))
        XCTAssertEqual(file.accessibilityValue, "Nota personale: pag. 3 freccia 5, con alfa minore o uguale a 2")
        let english = "The miller opened the gates before sunrise and walked along the river with his dog, while the children of the village came to watch the wheel turning in the morning light. "
        cell.configure(file: doc(String(repeating: english, count: 3)))
        let said = try XCTUnwrap(file.accessibilityAttributedValue)
        XCTAssertEqual(said.attribute(.accessibilitySpeechLanguage, at: 0, effectiveRange: nil) as? String, "it")
        XCTAssertEqual(said.attribute(.accessibilitySpeechLanguage, at: 40, effectiveRange: nil) as? String, "en")
        // La stessa riga, riusata per un file senza nota e per un contenitore: non resta niente di prima.
        cell.configure(file: doc(nil))
        XCTAssertNil(file.accessibilityValue)
        XCTAssertEqual(mark(cell)?.isHidden, true)
        cell.configure(file: doc("Altra"))
        cell.configure(title: "Cartella", detail: nil, accessibilityText: "Cartella", openHint: "", symbolName: "folder", optionsHint: "")
        XCTAssertNil(file.accessibilityValue)
        XCTAssertNil(cell.documentId)
        XCTAssertEqual(mark(cell)?.isHidden, true)
    }

    /// Il titolo non passa sotto il segno, e un tocco sul segno è un tocco sul file.
    func test_mark_doesNotCoverTheTitle_norTakeTheTouch() throws {
        let window = sceneWindow(width: 320, height: 300)
        let cell = LibraryRowCell(style: .default, reuseIdentifier: nil)
        cell.configure(file: doc("Da finire"))
        cell.frame = CGRect(x: 0, y: 0, width: 320, height: 90)
        window.addSubview(cell)
        window.isHidden = false
        window.layoutIfNeeded()
        let file = try XCTUnwrap(buttons(cell).first), sign = try XCTUnwrap(mark(cell))
        let title = try XCTUnwrap(file.titleLabel)
        XCTAssertLessThanOrEqual(title.convert(title.bounds, to: cell).maxX, sign.convert(sign.bounds, to: cell).minX)
        XCTAssertTrue(cell.hitTest(sign.convert(CGPoint(x: sign.bounds.midX, y: sign.bounds.midY), to: cell), with: nil)?.isDescendant(of: file) ?? false)
    }

    private func open(_ note: String?, draft: String? = nil, onCancel: @escaping () -> Void = {}, onSave: @escaping (String) -> Void = { _ in },
                      onDraft: @escaping (String?) -> Void = { _ in }) -> (PersonalNoteEditorViewController, UIViewController) {
        let root = UIViewController(), window = sceneWindow()
        window.rootViewController = root
        window.makeKeyAndVisible()
        PersonalNoteEditorViewController.present(from: root, fileTitle: "Il mulino", note: note, draft: draft, onDraft: onDraft, onCancel: onCancel, onSave: onSave)
        let nav = root.presentedViewController as! UINavigationController
        nav.view.layoutIfNeeded()
        return (nav.viewControllers[0] as! PersonalNoteEditorViewController, root)
    }

    private func type(_ text: String, in editor: PersonalNoteEditorViewController) {
        editor.textView.text = text
        editor.textViewDidChange(editor.textView)
    }

    private func wait(until done: @escaping () -> Bool, _ why: String) {
        wait(for: [expectation(for: NSPredicate { _, _ in done() }, evaluatedWith: nil)], timeout: 8)
        XCTAssertTrue(done(), why)
    }

    func test_editor_savesTheTextWithoutOuterSpaces() {
        var saved: String?
        let (editor, root) = open(nil) { XCTFail("salvare non è annullare") } onSave: { saved = $0 }
        XCTAssertEqual(editor.navigationItem.rightBarButtonItem?.isEnabled, false, "una nota vuota non si salva")
        XCTAssertFalse(editor.isModalInPresentation)
        type("Da finire.\nDomani.\n", in: editor)
        XCTAssertEqual(editor.navigationItem.rightBarButtonItem?.isEnabled, true)
        XCTAssertTrue(editor.isModalInPresentation, "col testo cambiato la finestra non si trascina via")
        editor.navigationItem.rightBarButtonItem?.scaboButton?.sendActions(for: .touchUpInside)
        wait(until: { saved != nil && root.presentedViewController == nil }, "salva e chiude")
        XCTAssertEqual(saved, "Da finire.\nDomani.")
    }

    /// Ciò che non si è salvato si conserva a ogni cambiamento, e riaprendo si riprende da lì.
    func test_editor_keepsADraft_andResumesIt() {
        var kept: [String?] = []
        let (editor, _) = open("Da finire", onDraft: { kept.append($0) })
        type("Da finire presto", in: editor)
        type("Da finire", in: editor)
        XCTAssertEqual(kept, [nil, "Da finire presto", nil], "tornato com'era, la bozza sparisce")
        let (resumed, _) = open("Da finire", draft: "Da finire presto")
        XCTAssertEqual(resumed.textView.text, "Da finire presto")
        XCTAssertTrue(resumed.hasChanges && resumed.isModalInPresentation, "la bozza non è ancora salvata")
    }

    func test_draft_isOfItsFile() {
        addTeardownBlock { PersonalNote.keepDraft(nil, for: "a"); PersonalNote.keepDraft(nil, for: "b") }
        PersonalNote.keepDraft("prima riga\n«due»", for: "a")
        PersonalNote.keepDraft("altra", for: "b")
        PersonalNote.keepDraft(nil, for: "b")
        XCTAssertEqual(PersonalNote.draft(for: "a"), "prima riga\n«due»")
        XCTAssertNil(PersonalNote.draft(for: "b"))
        XCTAssertEqual(PersonalNote.writeTitle(documentId: "a"), "Riprendi la nota personale non salvata")
        XCTAssertEqual(PersonalNote.writeTitle(documentId: "b"), "Scrivi una nota personale")
    }

    func test_duplicateImport_namesTheNote() {
        let text = DuplicateImport.explanation(existing: doc("Da finire"), copies: 1)
        XCTAssertTrue(text.contains("In quel libro hai la tua nota personale."), text)
        XCTAssertTrue(text.hasSuffix("la copia parte senza annotazioni e senza nota."), text)
        XCTAssertTrue(DuplicateImport.explanation(existing: doc(nil), copies: 1).hasSuffix("la copia parte senza annotazioni."))
    }

    /// «Annulla» senza cambi chiude subito; coi cambi chiede, e «Esc» fa lo stesso.
    func test_editor_asksBeforeLosingWhatWasWritten() {
        var cancelled = 0
        let (still, root) = open("Da finire") { cancelled += 1 } onSave: { _ in XCTFail("non si salva") }
        still.performEscapeAction()
        wait(until: { cancelled == 1 && root.presentedViewController == nil }, "senza cambi chiude")

        let (changed, _) = open("Da finire") { cancelled += 1 } onSave: { _ in XCTFail("non si salva") }
        type("Da finire presto", in: changed)
        changed.performEscapeAction()
        wait(until: { changed.presentedViewController is UIAlertController }, "coi cambi chiede")
        XCTAssertEqual((changed.presentedViewController as? UIAlertController)?.actions.map(\.title), ["Chiudi senza salvare", "Continua a scrivere"])
        XCTAssertEqual(cancelled, 1)
        XCTAssertEqual(changed.textView.text, "Da finire presto")
    }

    /// Svuotare il campo e salvare è togliere la nota: la conferma arriva anche qui.
    func test_editor_emptyingTheNote_asksToRemoveIt() {
        let (editor, _) = open("Da finire", onSave: { _ in XCTFail("prima la conferma") })
        type(" \n", in: editor)
        editor.navigationItem.rightBarButtonItem?.scaboButton?.sendActions(for: .touchUpInside)
        wait(until: { editor.presentedViewController is UIAlertController }, "chiede")
        XCTAssertEqual((editor.presentedViewController as? UIAlertController)?.title, "Togliere la nota personale?")
    }

    func test_definitiveDeletion_saysThatTheNoteGoesToo() {
        XCTAssertTrue(LibraryWording.definitiveDeleteMessage(title: "T", hasPersonalNote: true).contains("segnalibri, posizione di lettura e la tua nota personale."))
        XCTAssertFalse(LibraryWording.definitiveDeleteMessage(title: "T").contains("nota"))
    }
}
