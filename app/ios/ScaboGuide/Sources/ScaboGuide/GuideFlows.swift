//
//  GuideFlows.swift
//  ScaboGuide — i PERCORSI della guida: l'ordine dei passi su iPhone e iPad e sul Mac, con le condizioni sullo stato vero
//  dell'app. I testi sono nel copione (`COPIONE.md`); qui solo i nomi delle frasi.
//

import Foundation

public enum GuideFlows {

    /// I passi della piattaforma, nell'ordine.
    public static func steps(for platform: GuidePlatform) -> [GuideStep] {
        platform == .mac ? mac : ios
    }

    /// Le frasi degli imprevisti, dette dal motore fuori dai passi.
    public enum Clips {
        public static let resume = "imprevisto.ripresa"
        public static let reopened = "imprevisto.riaperta"
        public static let documentClosed = "imprevisto.documento_chiuso"
        public static let otherWindow = "imprevisto.finestra_aperta"
        /// Sul Mac: l'importazione del documento della guida aspetta la finestra principale libera.
        public static let importBlocked = "imprevisto.importazione_attesa"
        public static let otherTab = "imprevisto.altra_scheda"
        public static let voiceOverOff = "imprevisto.voiceover_spento"
        public static let voiceOverOn = "imprevisto.voiceover_acceso"
        public static let exit = "imprevisto.uscita"
        public static let importFailed = "importa.errore"
        public static let goodbye = "fine.saluto"
        public static let all = [resume, reopened, documentClosed, otherWindow, importBlocked, otherTab, voiceOverOff,
                                 voiceOverOn, exit, importFailed, goodbye]
    }

    // MARK: - iPhone e iPad

    static let ios: [GuideStep] = [
        GuideStep(id: "benvenuto", phase: .welcome,
                  intro: { _, _ in ["benvenuto.saluto", "benvenuto.comandi"] }),

        GuideStep(id: "home.panoramica", phase: .home,
                  intro: { _, _ in ["home.panoramica"] }),

        // Con VoiceOver: trovare «Importa un documento» col cursore, senza toccarlo. Se la scelta dei file si apre lo stesso,
        // la guida chiede di chiuderla; chiusa, il comando è trovato.
        GuideStep(id: "home.importa", phase: .home,
                  applies: { $0.voiceOver },
                  intro: { _, _ in ["home.importa.istruzione"] },
                  done: { base, now in
                      now.screen == .home && (now.voiceOverFocusId == "home.importa"
                                              || now.documentPickerOpenedCount > base.documentPickerOpenedCount)
                  },
                  milestones: [
                      GuideMilestone(id: "scelta-dei-file", clips: ["home.importa.aperto"], becomesInstruction: true,
                                     reached: { _, now in now.isModal("documentPicker") }),
                  ],
                  reminder: "home.importa.promemoria",
                  help: "home.importa.aiuto",
                  confirm: ["home.importa.conferma"],
                  allowedModals: ["documentPicker"]),

        GuideStep(id: "importa", phase: .importing,
                  intro: { _, _ in ["importa.annuncio"] },
                  action: .importTourDocument,
                  done: { _, now in now.tourDocumentOpen && now.screen == .reader },
                  confirm: ["importa.aperto"]),

        GuideStep(id: "lettore.scorri", phase: .reader,
                  intro: { _, _ in ["lettore.scorri.istruzione"] },
                  done: { base, now in
                      now.readerFocusMoves >= base.readerFocusMoves + 2 || now.readerScrolls > base.readerScrolls
                  },
                  reminder: "lettore.scorri.promemoria",
                  confirm: ["lettore.scorri.conferma"]),

        // Il cuore della guida: i contenitori separati e lo strofinamento a due dita (solo con VoiceOver).
        GuideStep(id: "lettore.zeta", phase: .reader,
                  applies: { $0.voiceOver },
                  intro: { _, _ in ["lettore.contenitori", "lettore.zeta.istruzione"] },
                  done: { _, now in now.readerContainer == .interface },
                  mistakes: [
                      GuideMistake(id: "scorrimento", clip: "lettore.zeta.scorrimento",
                                   happened: { before, now in
                                       now.readerContainer == .text && now.readerFocusMoves > before.readerFocusMoves
                                   }),
                  ],
                  reminder: "lettore.zeta.promemoria",
                  help: "lettore.zeta.aiuto",
                  confirm: ["lettore.zeta.conferma"]),

        GuideStep(id: "lettore.ritorno", phase: .reader,
                  applies: { $0.voiceOver },
                  intro: { _, _ in ["lettore.ritorno.istruzione"] },
                  done: { _, now in now.readerContainer == .text },
                  reminder: "lettore.ritorno.promemoria",
                  confirm: ["lettore.ritorno.conferma"]),

        // La dimensione del testo: fatto solo quando la reimpaginazione è ARRIVATA IN FONDO (l'ospite conta i cambi finiti).
        GuideStep(id: "lettore.dimensione", phase: .reader,
                  intro: { _, obs in
                      [obs.canIncreaseTextSize ? "lettore.dimensione.istruzione" : "lettore.dimensione.istruzione_piu_piccolo"]
                  },
                  done: { base, now in now.textSizeChangesApplied > base.textSizeChangesApplied },
                  reminder: "lettore.dimensione.promemoria",
                  confirm: ["lettore.dimensione.conferma"]),

        GuideStep(id: "lettore.segnalibro", phase: .reader,
                  intro: { _, _ in ["lettore.segnalibro.istruzione"] },
                  done: { base, now in now.bookmarkCount > base.bookmarkCount && !now.isModal("bookmarkEditor") },
                  milestones: [
                      GuideMilestone(id: "finestra", clips: ["lettore.segnalibro.finestra"],
                                     reached: { _, now in now.isModal("bookmarkEditor") }),
                  ],
                  mistakes: [
                      GuideMistake(id: "annullato", clip: "lettore.segnalibro.annullato", cooldown: 5, settle: 1.5,
                                   happened: { before, now in
                                       before.isModal("bookmarkEditor") && !now.isModal("bookmarkEditor")
                                           && now.bookmarkCount <= before.bookmarkCount
                                   }),
                  ],
                  reminder: "lettore.segnalibro.promemoria",
                  confirm: ["lettore.segnalibro.conferma"],
                  allowedModals: ["bookmarkEditor", "elementMenu"]),

        // Senza VoiceOver: la sottolineatura (con VoiceOver non è fra le azioni, LAYER2 § 6).
        GuideStep(id: "lettore.sottolineatura", phase: .reader,
                  applies: { !$0.voiceOver },
                  intro: { _, _ in ["lettore.sottolineatura.istruzione"] },
                  done: { base, now in now.underlineCount > base.underlineCount && !now.isModal("underline") },
                  reminder: "lettore.sottolineatura.promemoria",
                  confirm: ["lettore.sottolineatura.conferma"],
                  allowedModals: ["underline", "elementMenu"]),

        GuideStep(id: "lettore.nota", phase: .reader,
                  applies: { $0.voiceOver },
                  intro: { _, _ in ["lettore.nota.istruzione"] },
                  done: { base, now in now.noteToCallJumps > base.noteToCallJumps },
                  milestones: [
                      GuideMilestone(id: "trovata", clips: ["lettore.nota.trovata"], reminder: "lettore.nota.promemoria_azione",
                                     reached: { _, now in now.readerFocusIsNote }),
                  ],
                  reminder: "lettore.nota.promemoria",
                  confirm: ["lettore.nota.conferma"]),

        GuideStep(id: "lettore.uscita", phase: .reader,
                  intro: { _, _ in ["lettore.uscita.istruzione"] },
                  done: { _, now in !now.tourDocumentOpen && now.screen == .home },
                  reminder: "lettore.uscita.promemoria",
                  confirm: ["lettore.uscita.conferma"],
                  expectsReaderToClose: true),

        GuideStep(id: "fine", phase: .closing,
                  intro: { _, _ in ["fine.riepilogo", "fine.scelte"] },
                  action: .showFinalChoices),
    ]

    // MARK: - Mac

    static let mac: [GuideStep] = [
        GuideStep(id: "benvenuto", phase: .welcome,
                  intro: { _, _ in ["benvenuto.saluto", "benvenuto.comandi"] }),

        GuideStep(id: "home.panoramica", phase: .home,
                  intro: { _, _ in ["home.panoramica", "home.modelli"] }),

        GuideStep(id: "importa", phase: .importing,
                  intro: { _, _ in ["importa.annuncio"] },
                  action: .importTourDocument,
                  done: { _, now in now.tourDocumentOpen && now.screen == .reader },
                  confirm: ["importa.aperto"]),

        GuideStep(id: "lettore.scorri", phase: .reader,
                  intro: { _, _ in ["lettore.scorri.istruzione"] },
                  done: { base, now in now.readerFocusMoves >= base.readerFocusMoves + 2 },
                  reminder: "lettore.scorri.promemoria",
                  confirm: ["lettore.scorri.conferma"]),

        GuideStep(id: "lettore.titoli", phase: .reader,
                  intro: { _, _ in ["lettore.titoli"] },
                  done: { base, now in now.readerFocusIsHeading && now.readerFocusMoves > base.readerFocusMoves },
                  reminder: "lettore.titoli.promemoria",
                  confirm: ["lettore.titoli.conferma"]),

        GuideStep(id: "lettore.nota", phase: .reader,
                  applies: { $0.voiceOver },
                  intro: { _, _ in ["lettore.nota.istruzione"] },
                  done: { base, now in now.noteToCallJumps > base.noteToCallJumps },
                  milestones: [
                      GuideMilestone(id: "trovata", clips: ["lettore.nota.trovata"], reminder: "lettore.nota.promemoria_azione",
                                     reached: { _, now in now.readerFocusIsNote }),
                  ],
                  reminder: "lettore.nota.promemoria",
                  confirm: ["lettore.nota.conferma"]),

        GuideStep(id: "lettore.impostazioni", phase: .reader,
                  intro: { _, _ in ["lettore.impostazioni"] }),

        GuideStep(id: "lettore.uscita", phase: .reader,
                  intro: { _, _ in ["lettore.uscita.istruzione"] },
                  done: { _, now in !now.tourDocumentOpen && now.screen == .home },
                  reminder: "lettore.uscita.promemoria",
                  confirm: ["lettore.uscita.conferma"],
                  expectsReaderToClose: true),

        GuideStep(id: "fine", phase: .closing,
                  intro: { _, _ in ["fine.riepilogo", "fine.scelte"] },
                  action: .showFinalChoices),
    ]
}
