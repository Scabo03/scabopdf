//
//  PersonalNote.swift
//  ScaboApp
//
//  LA NOTA PERSONALE DI UN FILE (decisione 61, giro «la voce nei documenti inglesi e le note personali», 1 gennaio 2027): quello che l'utente scrive su un file,
//  per sé. Si scrive, si cambia e si toglie dai tre puntini del file (§ 12.4), nella Home, nei contenitori e nella Ricerca. Con VoiceOver si sente da sola in
//  fondo all'annuncio del file (`LibraryRowCell`, il valore della riga: non un suggerimento, che si può spegnere). Chi vede la trova anche tenendo premuto sul
//  file: è una scorciatoia, non l'unica strada.
//

import ScaboChain
import ScaboCore
import UIKit

enum PersonalNote {

    private static var service: LibraryService { .shared }

    private static func note(_ id: String) -> String? { service.store.document(id: id)?.personalNote }

    // MARK: La bozza

    /// Il testo che si sta scrivendo si conserva a ogni cambiamento, file per file: se l'app si chiude prima di «Salva» (il sistema che riprende memoria, una finestra dell'iPad
    /// chiusa) non va perso, e le Opzioni del file dicono «Riprendi la nota personale non salvata». Sparisce con «Salva» e con «Chiudi senza salvare».
    private static let draftsKey = "scabo.notaPersonale.bozze"

    private static var drafts: [String: String] {
        service.prefs.getItem(draftsKey).flatMap { try? JSONDecoder().decode([String: String].self, from: Data($0.utf8)) } ?? [:]
    }

    static func draft(for id: String) -> String? { drafts[id] }

    static func keepDraft(_ text: String?, for id: String) {
        var all = drafts
        guard all[id] != text else { return }
        all[id] = text
        guard let data = try? JSONEncoder().encode(all) else { return }
        service.prefs.setItem(draftsKey, String(decoding: data, as: UTF8.self))
    }

    /// La voce delle Opzioni che apre la finestra.
    static func writeTitle(documentId id: String) -> String {
        draft(for: id) != nil ? LibraryWording.resumePersonalNote : note(id) != nil ? LibraryWording.editPersonalNote : LibraryWording.writePersonalNote
    }

    // MARK: Le azioni

    /// La scorciatoia di chi vede: la nota, con la possibilità di cambiarla; se non c'è, la finestra per scriverla.
    static func show(documentId id: String, from presenter: UIViewController, onChanged: @escaping () -> Void) {
        guard let note = note(id) else { return write(documentId: id, from: presenter, onChanged: onChanged) }
        let alert = UIAlertController(title: LibraryWording.personalNoteTitle, message: note, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: writeTitle(documentId: id), style: .default) { [weak presenter] _ in
            guard let presenter else { return }
            write(documentId: id, from: presenter, onChanged: onChanged)
        })
        alert.addAction(UIAlertAction(title: "Chiudi", style: .cancel))
        presenter.present(alert, animated: true)
    }

    /// La finestra per scrivere o cambiare la nota. Alla chiusura il cursore torna sul file, che la dice; con «Annulla» torna ai suoi tre puntini.
    static func write(documentId id: String, from presenter: UIViewController, onChanged: @escaping () -> Void) {
        guard let doc = service.store.document(id: id) else { return }
        PersonalNoteEditorViewController.present(from: presenter, fileTitle: doc.title, note: doc.personalNote, draft: draft(for: id), onDraft: { keepDraft($0, for: id) }, onCancel: { [weak presenter] in
            keepDraft(nil, for: id)
            LibraryRowCell.focusFile(id, in: presenter, options: true)
        }, onSave: { [weak presenter] text in
            service.store.setPersonalNote(id: id, text)
            keepDraft(nil, for: id)
            onChanged()
            LibraryRowCell.focusFile(id, in: presenter)
        })
    }

    /// «Togli la nota personale», dopo la conferma.
    static func askToRemove(documentId id: String, from presenter: UIViewController, onChanged: @escaping () -> Void) {
        guard let doc = service.store.document(id: id) else { return }
        confirmRemoval(fileTitle: doc.title, from: presenter) { [weak presenter] in
            service.store.setPersonalNote(id: id, nil)
            keepDraft(nil, for: id)
            onChanged()
            LibraryRowCell.focusFile(id, in: presenter)
        }
    }

    static func confirmRemoval(fileTitle: String, from presenter: UIViewController, onConfirm: @escaping () -> Void) {
        LibraryDialogs.confirm(title: LibraryWording.removePersonalNoteTitle, message: LibraryWording.removePersonalNoteMessage(title: fileTitle),
                               confirmTitle: LibraryWording.removePersonalNote, from: presenter, onConfirm: onConfirm)
    }
}

/// La finestra della nota: il nome del file, un campo ampio su più righe, «Salva» e «Annulla». Quello che si è scritto non si perde per sbaglio: se il testo è
/// cambiato, «Annulla», Esc e il gesto di chiusura chiedono prima, e la finestra non si trascina via.
final class PersonalNoteEditorViewController: UIViewController {

    private let fileTitle: String
    private let original: String
    /// Il testo di una volta prima, che non si era salvato.
    private let draft: String?
    private let onDraft: (String?) -> Void
    private let onCancel: () -> Void
    private let onSave: (String) -> Void
    private(set) var textView = UITextView()
    private var hasAppeared = false

    /// `onDraft`: il testo non ancora salvato, a ogni cambiamento; `nil` quando è tornato quello salvato.
    static func present(from presenter: UIViewController, fileTitle: String, note: String?, draft: String? = nil, onDraft: @escaping (String?) -> Void = { _ in },
                        onCancel: @escaping () -> Void, onSave: @escaping (String) -> Void) {
        let editor = PersonalNoteEditorViewController(fileTitle: fileTitle, note: note, draft: draft, onDraft: onDraft, onCancel: onCancel, onSave: onSave)
        let nav = UINavigationController(rootViewController: editor)
        nav.modalPresentationStyle = .formSheet
        nav.presentationController?.delegate = editor
        presenter.present(nav, animated: true)
    }

    init(fileTitle: String, note: String?, draft: String?, onDraft: @escaping (String?) -> Void, onCancel: @escaping () -> Void, onSave: @escaping (String) -> Void) {
        self.fileTitle = fileTitle
        self.draft = draft
        self.onDraft = onDraft
        self.original = note ?? ""
        self.onCancel = onCancel
        self.onSave = onSave
        super.init(nibName: nil, bundle: nil)
        title = LibraryWording.personalNoteTitle
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    /// Il testo com'è salvato: senza spazi e a capo in testa e in fondo.
    private var text: String { textView.text.trimmingCharacters(in: .whitespacesAndNewlines) }
    var hasChanges: Bool { text != original }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .scaboPage
        navigationItem.leftBarButtonItem = .scabo(title: "Annulla", main: false) { [weak self] in self?.cancelTapped() }
        navigationItem.rightBarButtonItem = .scabo(title: "Salva", main: true) { [weak self] in self?.saveTapped() }

        let fileLabel = UILabel()
        fileLabel.font = .preferredFont(forTextStyle: .subheadline)
        fileLabel.adjustsFontForContentSizeCategory = true
        fileLabel.textColor = .scaboTextSecondary
        fileLabel.numberOfLines = 3
        let resumed = draft == nil ? "" : "Ripresa da prima: non è ancora salvata."
        fileLabel.text = [fileTitle, resumed].filter { !$0.isEmpty }.joined(separator: "\n")
        fileLabel.accessibilityLabel = "File: \(fileTitle). \(resumed)"
        fileLabel.setContentCompressionResistancePriority(.defaultLow, for: .vertical)   // col testo grande e la tastiera aperta cede lei, non il campo

        textView.text = draft ?? original
        textView.font = .preferredFont(forTextStyle: .body)
        textView.adjustsFontForContentSizeCategory = true
        textView.textColor = .scaboText
        textView.tintColor = .scaboAccent
        textView.backgroundColor = .scaboCard
        textView.textContainerInset = UIEdgeInsets(top: 12, left: 10, bottom: 12, right: 10)
        textView.alwaysBounceVertical = true
        textView.delegate = self
        textView.accessibilityLabel = "Testo della nota personale"
        textView.accessibilityIdentifier = "personalNote.text"

        // Il bordo sta dietro al campo, fermo: dentro scorrerebbe col testo.
        let frame = UIView()
        frame.backgroundColor = .scaboCard
        frame.layer.cornerRadius = 10
        frame.layer.cornerCurve = .continuous
        frame.clipsToBounds = true
        frame.addSubview(textView)
        ScaboOutlineView.add(to: frame, radius: 10)

        for v in [fileLabel, frame, textView] { v.translatesAutoresizingMaskIntoConstraints = false }
        view.addSubview(fileLabel)
        view.addSubview(frame)
        let side = view.layoutMarginsGuide
        NSLayoutConstraint.activate([
            fileLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            fileLabel.leadingAnchor.constraint(equalTo: side.leadingAnchor),
            fileLabel.trailingAnchor.constraint(equalTo: side.trailingAnchor),
            frame.topAnchor.constraint(equalTo: fileLabel.bottomAnchor, constant: 10),
            frame.leadingAnchor.constraint(equalTo: side.leadingAnchor),
            frame.trailingAnchor.constraint(equalTo: side.trailingAnchor),
            frame.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor, constant: -12),
            frame.heightAnchor.constraint(greaterThanOrEqualToConstant: 60),
            textView.topAnchor.constraint(equalTo: frame.topAnchor),
            textView.bottomAnchor.constraint(equalTo: frame.bottomAnchor),
            textView.leadingAnchor.constraint(equalTo: frame.leadingAnchor),
            textView.trailingAnchor.constraint(equalTo: frame.trailingAnchor),
        ])
        textViewDidChange(textView)
    }

    /// Si apre per scrivere: la tastiera è già lì e il cursore è nel campo, in fondo a quello che c'è.
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        guard !hasAppeared else { return }
        hasAppeared = true
        textView.becomeFirstResponder()
        textView.selectedRange = NSRange(location: (textView.text as NSString).length, length: 0)
        UIAccessibility.post(notification: .screenChanged, argument: textView)
    }

    /// Con VoiceOver la finestra si chiude senza animazione, come quella dei segnalibri: il cursore arriva subito dove lo riporta chi l'ha aperta.
    private func close(then done: @escaping () -> Void) { dismiss(animated: !UIAccessibility.isVoiceOverRunning, completion: done) }

    private func saveTapped() {
        let text = self.text
        guard text.isEmpty, !original.isEmpty else { return close { [onSave] in onSave(text) } }
        // Svuotare il campo è togliere la nota: si chiede anche qui.
        PersonalNote.confirmRemoval(fileTitle: fileTitle, from: self) { [weak self] in self?.close { [onSave = self?.onSave] in onSave?("") } }
    }

    private func cancelTapped() {
        guard hasChanges else { return close(then: onCancel) }
        guard presentedViewController == nil else { return }
        let alert = UIAlertController(title: "Chiudere senza salvare?", message: "Quello che hai scritto non è salvato: se chiudi, si perde.", preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "Chiudi senza salvare", style: .destructive) { [weak self] _ in self?.close(then: self?.onCancel ?? {}) })
        alert.addAction(UIAlertAction(title: "Continua a scrivere", style: .cancel))
        present(alert, animated: true)
    }
}

extension PersonalNoteEditorViewController: UITextViewDelegate {
    func textViewDidChange(_ textView: UITextView) {
        onDraft(hasChanges ? textView.text : nil)
        isModalInPresentation = hasChanges
        // Una nota vuota non si salva: «Salva» è spento finché non si scrive, se prima la nota non c'era.
        navigationItem.rightBarButtonItem?.setScaboEnabled(!(text.isEmpty && original.isEmpty))
    }
}

// Esc e il gesto di chiusura di VoiceOver = «Annulla» (EscapeKey.swift).
extension PersonalNoteEditorViewController: EscapeClosable {
    func performEscapeAction() { cancelTapped() }
}

extension PersonalNoteEditorViewController: UIAdaptivePresentationControllerDelegate {
    func presentationControllerDidAttemptToDismiss(_ presentationController: UIPresentationController) { cancelTapped() }
    func presentationControllerDidDismiss(_ presentationController: UIPresentationController) { onCancel() }
}
