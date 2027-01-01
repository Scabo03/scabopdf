//
//  FileOptions.swift
//  ScaboApp
//
//  Il menù "Opzioni" di un file (§ 12.4), presentato come action sheet (pienamente accessibile a
//  VoiceOver, standard). Le voci dipendono dal CONTESTO in cui si apre il file:
//
//  • `.recents`   — dai Recenti della Home: Apri, Aggiungi a un contenitore, Rinomina, Referto.
//  • `.container` — dentro un workspace/cartella/sottocartella: in più Sposta ed Elimina la
//                   collocazione (§ 12.6/§ 12.7), che operano sulla collocazione corrente.
//  • `.search`    — dal tab Ricerca: in più l'Elimina definitivamente dall'archivio, che è l'UNICO
//                   punto da cui si compie l'eliminazione irreversibile (§ 12.7).
//
//  In tutti e tre: «Scrivi una nota personale», o «Modifica…» e «Togli…» quando c'è già (decisione 61, PersonalNote.swift).
//
//  Le azioni distruttive passano dal pop-up di conferma con prosa visibile (§ 3.2).
//

import UIKit
import ScaboChain
import ScaboCore

enum FileOptionsContext {
    case recents
    case container(ContainerRef)
    case search
}

enum FileOptions {

    private static var service: LibraryService { .shared }

    static func present(
        document doc: ArchivedDocument,
        context: FileOptionsContext,
        from presenter: UIViewController,
        onChanged: @escaping () -> Void
    ) {
        let sheet = UIAlertController(title: doc.title, message: nil, preferredStyle: .actionSheet)

        sheet.addAction(UIAlertAction(title: "Apri", style: .default) { [weak presenter] _ in
            guard let presenter else { return }
            DocumentOpener.open(documentId: doc.id, from: presenter, onClosed: onChanged)
        })

        if case .container(let ref) = context {
            sheet.addAction(UIAlertAction(title: "Sposta", style: .default) { [weak presenter] _ in
                guard let presenter else { return }
                DestinationChooser_move(doc: doc, from: ref, presenter: presenter, onChanged: onChanged)
            })
            sheet.addAction(UIAlertAction(title: "Elimina dalla collocazione", style: .destructive) { [weak presenter] _ in
                guard let presenter else { return }
                LibraryDialogs.confirm(
                    title: "Eliminare dalla collocazione?",
                    message: "Il file viene tolto da questo contenitore ma resta nell'archivio e "
                        + "trovabile dalla Ricerca. Le altre eventuali collocazioni restano intatte.",
                    confirmTitle: "Elimina la collocazione",
                    from: presenter) {
                        service.store.removeCollocation(documentId: doc.id, from: ref)
                        onChanged()
                    }
            })
        }

        if case .recents = context {
            // Operazione di SOLA LISTA, non distruttiva (stile .default, non .destructive): toglie
            // il documento dalla sezione Recenti senza toccare archivio, collocazioni o posizione di
            // lettura. Riaprendolo tornerà fra i recenti.
            sheet.addAction(UIAlertAction(title: "Rimuovi dai recenti", style: .default) { _ in
                service.store.removeFromRecents(id: doc.id)
                onChanged()
            })
        }

        sheet.addAction(UIAlertAction(title: "Aggiungi a un contenitore", style: .default) { [weak presenter] _ in
            guard let presenter else { return }
            DestinationChooser_add(doc: doc, presenter: presenter, onChanged: onChanged)
        })

        sheet.addAction(UIAlertAction(title: "Rinomina", style: .default) { [weak presenter] _ in
            guard let presenter else { return }
            LibraryDialogs.prompt(
                title: "Rinomina documento", message: nil, initialText: doc.title,
                placeholder: "Nome del documento", from: presenter) { name in
                    service.store.renameDocument(id: doc.id, to: name)
                    onChanged()
                }
        })

        // La nota personale (decisione 61), in ogni posto in cui il file ha i suoi tre puntini.
        let hasNote = service.store.document(id: doc.id)?.personalNote != nil
        sheet.addAction(UIAlertAction(title: PersonalNote.writeTitle(documentId: doc.id), style: .default) { [weak presenter] _ in
            guard let presenter else { return }
            PersonalNote.write(documentId: doc.id, from: presenter, onChanged: onChanged)
        })
        if hasNote {
            sheet.addAction(UIAlertAction(title: LibraryWording.removePersonalNote, style: .destructive) { [weak presenter] _ in
                guard let presenter else { return }
                PersonalNote.askToRemove(documentId: doc.id, from: presenter, onChanged: onChanged)
            })
        }

        // Offerta di rielaborazione (§ 12.13): si apre la spiegazione, mai l'elaborazione diretta.
        if let fresh = service.store.document(id: doc.id) {
            if service.hasPreviousReading(forDocumentId: doc.id) {
                sheet.addAction(UIAlertAction(title: "Tieni la nuova lettura", style: .default) { [weak presenter] _ in
                    guard let presenter else { return }
                    ReprocessOffer.askToKeepNewReading(doc.id, from: presenter, onDone: onChanged)
                })
                sheet.addAction(UIAlertAction(title: "Torna alla lettura precedente", style: .default) { _ in
                    ReprocessOffer.revertToPrevious(doc.id); onChanged()
                })
            } else if ReprocessOffer.reason(for: fresh) != nil,
                      service.hasArchivedSource(forDocumentId: doc.id, kind: fresh.sourceKind) {
                sheet.addAction(UIAlertAction(title: "Lettura migliore disponibile…", style: .default) { [weak presenter] _ in
                    guard let presenter else { return }
                    ReprocessOffer.presentOffer(for: fresh, from: presenter, onDone: onChanged)
                })
            }
        }

        sheet.addAction(UIAlertAction(title: "Referto di elaborazione", style: .default) { [weak presenter] _ in
            guard let presenter, let fresh = service.store.document(id: doc.id) else { return }
            let report = ReportViewController(document: fresh)
            presenter.present(UINavigationController(rootViewController: report), animated: true)
        })

        if case .search = context {
            sheet.addAction(UIAlertAction(title: LibraryWording.definitiveDeleteAction, style: .destructive) { [weak presenter] _ in
                guard let presenter else { return }
                LibraryDialogs.confirm(
                    title: LibraryWording.definitiveDeleteTitle,
                    message: LibraryWording.definitiveDeleteMessage(title: doc.title, hasPersonalNote: hasNote),
                    confirmTitle: LibraryWording.definitiveDeleteAction,
                    from: presenter) {
                        service.store.deleteDocumentFromArchive(id: doc.id)
                        service.deleteFiles(forDocumentId: doc.id)
                        PersonalNote.keepDraft(nil, for: doc.id)
                        onChanged()
                    }
            })
        }

        sheet.addAction(UIAlertAction(title: "Annulla", style: .cancel))
        configurePopover(sheet, in: presenter)
        presenter.present(sheet, animated: true)
    }

    // MARK: - Helpers

    private static func DestinationChooser_add(doc: ArchivedDocument, presenter: UIViewController, onChanged: @escaping () -> Void) {
        guard !service.store.state.workspaces.isEmpty else {
            DocumentOpener.presentError(
                "Non ci sono ancora contenitori. Crea prima un workspace dalla Home.", from: presenter)
            return
        }
        DestinationChooserViewController.present(from: presenter, excluded: nil) { ref in
            service.store.addCollocation(documentId: doc.id, to: ref)
            onChanged()
        }
    }

    private static func DestinationChooser_move(doc: ArchivedDocument, from source: ContainerRef, presenter: UIViewController, onChanged: @escaping () -> Void) {
        DestinationChooserViewController.present(from: presenter, excluded: source) { destination in
            service.store.moveCollocation(documentId: doc.id, from: source, to: destination)
            onChanged()
        }
    }

    /// Su iPad un action sheet richiede una sorgente di popover: si ancora al centro per evitare crash.
    static func configurePopover(_ sheet: UIAlertController, in presenter: UIViewController) {
        if let pop = sheet.popoverPresentationController {
            pop.sourceView = presenter.view
            pop.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
            pop.permittedArrowDirections = []
        }
    }
}
