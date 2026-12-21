//
//  FinestraGuida.swift
//  ScaboMacLettura — la FINESTRA della guida sul Mac (decisione 47, giro «tutorial guidato con voce», 14 dicembre 2026) e le
//  sue domande (proposta, ripresa, uscita, scelte finali).
//
//  La finestra «Guida di ScaboPDF» è un pannello piccolo, sempre sopra le finestre dell'app, con il testo della frase in corso
//  (o in attesa) e due pulsanti: «Ascolta» ed «Esci dalla guida». Il testo è un testo statico: VoiceOver e il display braille
//  lo leggono come ogni altro testo. Il pannello non ha il pulsante di chiusura: ⌘W, detto dalla guida per chiudere il
//  documento, non deve chiudere la guida per errore quando il pannello è davanti; dalla guida si esce col suo pulsante.
//
//  Le domande sono avvisi standard di AppKit (`NSAlert`), modali per l'app: accessibili come ogni avviso del sistema, con
//  Invio sul pulsante principale ed Esc sulla scelta che non cambia nulla.
//
import AppKit
import ScaboCore
import ScaboGuide

@MainActor
public final class FinestraGuida: NSWindowController {
    public static let identificatore = "guida.finestra"

    let testo = NSTextField(wrappingLabelWithString: GuideWording.captionEmpty)
    let ascolta: PulsanteScabo
    let esci: PulsanteScabo
    /// «Ascolta»: la frase in attesa o, a voce ferma, l'istruzione del passo.
    var quandoAscolta: (() -> Void)?
    /// «Esci dalla guida»: la domanda d'uscita.
    var quandoEsce: (() -> Void)?

    /// `prefs`: le scelte dell'aspetto, per i pulsanti (decisione 48).
    init(prefs: KeyValueStore) {
        ascolta = PulsanteScabo(titolo: GuideWording.listenButton, prefs: prefs)
        esci = PulsanteScabo(titolo: GuideWording.exitButton, prefs: prefs, secondario: true)
        let p = NSPanel(contentRect: NSRect(x: 0, y: 0, width: 420, height: 170),
                        styleMask: [.titled, .utilityWindow], backing: .buffered, defer: false)
        p.title = GuideWording.macWindowTitle
        p.setAccessibilityIdentifier(Self.identificatore)
        p.isFloatingPanel = true
        p.becomesKeyOnlyIfNeeded = false
        p.hidesOnDeactivate = true
        p.isReleasedWhenClosed = false
        super.init(window: p)

        testo.preferredMaxLayoutWidth = 380
        testo.isSelectable = true
        testo.setAccessibilityIdentifier("guida.testo")
        ascolta.target = self
        ascolta.action = #selector(premiAscolta(_:))
        ascolta.keyEquivalent = "\r"
        ascolta.setAccessibilityIdentifier("guida.ascolta")
        ascolta.toolTip = GuideWording.listenHint
        esci.target = self
        esci.action = #selector(premiEsci(_:))
        esci.setAccessibilityIdentifier("guida.esci")
        esci.toolTip = GuideWording.exitHint
        let pulsanti = NSStackView(views: [ascolta, esci])
        pulsanti.orientation = .horizontal
        pulsanti.spacing = 12
        let pila = NSStackView(views: [testo, pulsanti])
        pila.orientation = .vertical
        pila.alignment = .leading
        pila.spacing = 14
        pila.edgeInsets = NSEdgeInsets(top: 16, left: 18, bottom: 16, right: 18)
        p.contentView = pila
        p.initialFirstResponder = ascolta
        AspettoMac.vesti(p, prefs)
        osservatore = OsservatoreAspetto(finestra: p) { [weak p] in p.map { AspettoMac.vesti($0, prefs) } }
    }
    private var osservatore: OsservatoreAspetto?

    required init?(coder: NSCoder) { fatalError("non si usa") }

    /// Il testo della frase in corso o in attesa. Non si posta nessun avviso di cambiamento: VoiceOver non deve leggerlo sopra la
    /// voce della guida; chi vuole lo rilegge col cursore, sul pannello.
    func impostaTesto(_ s: String) {
        testo.stringValue = s
    }

    /// Mostra il pannello in alto a destra dello schermo della finestra principale; `fuoco`: anche in primo piano (tastiera e
    /// VoiceOver sul pulsante «Ascolta»).
    func mostra(fuoco: Bool) {
        guard let w = window else { return }
        if !w.isVisible {
            let schermo = (NSApp.mainWindow?.screen ?? NSScreen.main)?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1280, height: 800)
            w.setFrameTopLeftPoint(NSPoint(x: schermo.maxX - w.frame.width - 24, y: schermo.maxY - 24))
        }
        if fuoco {
            NSApp.activate(ignoringOtherApps: true)
            w.makeKeyAndOrderFront(nil)
            w.makeFirstResponder(ascolta)
        } else {
            w.orderFront(nil)
        }
    }

    func nascondi() { window?.orderOut(nil) }

    @objc private func premiAscolta(_ sender: Any?) { quandoAscolta?() }
    @objc private func premiEsci(_ sender: Any?) { quandoEsce?() }
}

/// Le domande della guida sul Mac: avvisi modali standard. Invio sceglie il primo pulsante; Esc (che un pulsante d'avviso non
/// può portare insieme a Invio) sceglie, con un ascoltatore dei tasti attivo solo durante la domanda, la risposta che non
/// cambia nulla.
@MainActor
enum DomandeGuida {

    /// Esegue l'avviso; Esc vale `esc`.
    private static func esegui(_ a: NSAlert, esc: NSApplication.ModalResponse) -> NSApplication.ModalResponse {
        let finestra = a.window
        let ascoltatore = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { e in
            guard e.keyCode == 53, e.modifierFlags.intersection([.command, .option, .control, .shift]).isEmpty,
                  NSApp.keyWindow === finestra || e.window === finestra else { return e }
            NSApp.stopModal(withCode: esc)
            return nil
        }
        defer { if let ascoltatore { NSEvent.removeMonitor(ascoltatore) } }
        return a.runModal()
    }

    /// La proposta (una volta sola): `true` = inizia. Esc: «Non ora».
    static func proposta(utenteEsistente: Bool) -> Bool {
        let a = NSAlert()
        a.messageText = utenteEsistente ? GuideWording.proposalTitleExisting : GuideWording.proposalTitle
        a.informativeText = GuideWording.proposalText + " " + GuideWording.proposalLaterNote
        a.addButton(withTitle: GuideWording.proposalStart)
        a.addButton(withTitle: GuideWording.proposalLater)
        a.window.setAccessibilityIdentifier("guida.proposta")
        return esegui(a, esc: .alertSecondButtonReturn) == .alertFirstButtonReturn
    }

    enum Ripresa { case riprendi, chiudi, dopo }

    /// La guida era a metà: riprendere o chiudere; Esc: nulla adesso (la guida non riparte e la domanda torna), come sull'iPad.
    static func ripresa() -> Ripresa {
        let a = NSAlert()
        a.messageText = GuideWording.resumeTitle
        a.informativeText = GuideWording.resumeText
        a.addButton(withTitle: GuideWording.resumeContinue)
        a.addButton(withTitle: GuideWording.resumeClose)
        a.window.setAccessibilityIdentifier("guida.ripresa")
        switch esegui(a, esc: .alertThirdButtonReturn) {
        case .alertFirstButtonReturn: return .riprendi
        case .alertSecondButtonReturn: return .chiudi
        default: return .dopo
        }
    }

    /// Uscire a metà? `true` = esci. Invio ed Esc: «Continua la guida».
    static func uscita() -> Bool {
        let a = NSAlert()
        a.messageText = GuideWording.exitTitle
        a.informativeText = GuideWording.exitText
        a.addButton(withTitle: GuideWording.exitContinue)
        a.addButton(withTitle: GuideWording.exitConfirm)
        a.window.setAccessibilityIdentifier("guida.uscita")
        return esegui(a, esc: .alertFirstButtonReturn) == .alertSecondButtonReturn
    }

    /// Le scelte finali. Sul Mac non c'è la dimensione del testo da tenere: solo il documento. `copiaGiaPresente`: il documento
    /// della guida c'era già, la copia della guida si toglie comunque.
    static func scelte(copiaGiaPresente: Bool) -> GuideFinalChoices {
        let a = NSAlert()
        a.messageText = GuideWording.choicesTitle
        a.informativeText = GuideWording.choicesText
        var tieni: NSButton?
        if copiaGiaPresente {
            a.informativeText += " " + GuideWording.keepDocumentAlreadyThere
        } else {
            let b = NSButton(checkboxWithTitle: GuideWording.keepDocument, target: nil, action: nil)
            b.state = .off
            b.setAccessibilityIdentifier("guida.scelte.documento")
            b.sizeToFit()
            a.accessoryView = b
            tieni = b
        }
        a.addButton(withTitle: GuideWording.choicesDone)
        a.window.setAccessibilityIdentifier("guida.scelte")
        if let tieni { a.window.initialFirstResponder = tieni }
        // Esc come «Chiudi la guida», con le scelte come sono (come sull'iPad).
        _ = esegui(a, esc: .alertFirstButtonReturn)
        return GuideFinalChoices(keepDocument: tieni?.state == .on, keepTextSize: false)
    }
}
