//
//  FinestraDiagnostica.swift
//  ScaboMacLettura — il PANNELLO «Diagnostica» (giro «ScaboPDF per Mac su TestFlight», 2026-11-12; LAYER2 § 12.16, decisione
//  17): una finestra AppKit come le Impostazioni, pensata per VoiceOver — ogni controllo con la sua etichetta, le spiegazioni
//  come testo statico subito dopo il loro controllo, nell'ordine di lettura. Dall'alto: la versione e
//  la build in chiaro; il diario (acceso o spento, dove si scrive, la cartella nel Finder, l'esportazione in un file); le prove
//  guidate col libro sintetico che l'app scrive da sé, in una libreria a parte. Esc chiude. La scelta fra le quattro varianti dei
//  titoli, che stava fra il diario e le prove, è stata tolta col giro «titoli definitivi» (2026-11-18): resta la C, per tutti.
//
import AppKit
import ScaboCore

/// La finestra del pannello: Esc la chiude, come «Chiudi» (Esc arriva alla finestra per la catena dei risponditori, non al suo
/// controllore: misurato col test d'interfaccia).
final class FinestraConEsc: NSWindow {
    override func cancelOperation(_ sender: Any?) { performClose(sender) }
}

@MainActor
public final class FinestraDiagnostica: NSWindowController {
    private let diagnostica: Diagnostica
    let interruttoreDiario = NSButton(checkboxWithTitle: Parole.diagnosticaDiarioInterruttore, target: nil, action: nil)
    let statoDiario = NSTextField(wrappingLabelWithString: "")
    /// I tre comandi sono i pulsanti dell'app (terza tappa dell'overhaul, 22 dicembre 2026): stesso nome, stesso ruolo, stessa tastiera,
    /// il disegno della tavolozza. Le due caselle restano quelle di sistema, con la scritta nella tavolozza.
    let mostraCartella: NSButton
    let esporta: NSButton
    let finestraPiccola = NSButton(checkboxWithTitle: Parole.diagnosticaFinestraPiccola, target: nil, action: nil)
    let apriLibro: NSButton
    private let prefs: KeyValueStore?
    private var osservatore: OsservatoreAspetto?

    /// Chiamata quando il maintainer apre il libro di prova (`true`: con la finestra dei figli piccola).
    public var quandoApreIlLibroDiProva: ((Bool) -> Void)?
    /// Chiamata quando il diario si accende o si spegne dal pannello (l'app salva la scelta).
    public var quandoCambiaIlDiario: ((Bool) -> Void)?

    /// `prefs`: le preferenze dell'app, da cui vengono il tema e l'atmosfera. Senza (le prove della finestra da sola) le scritte e il fondo
    /// restano di sistema, e i tre comandi hanno la tavolozza di serie, quella dell'Elettrico.
    /// I tre comandi sono «secondari» (fondo suo e bordo, senza la tinta piena): nessuno risponde a Invio, e il bordo della tinta, col solo
    /// contorno, segna nell'app il pulsante che ci risponde (prima passata di revisione).
    public init(diagnostica: Diagnostica, info: [String: Any]? = Bundle.main.infoDictionary, prefs: KeyValueStore? = nil) {
        self.diagnostica = diagnostica
        self.prefs = prefs
        mostraCartella = PulsanteScabo(titolo: Parole.diagnosticaMostraCartella, prefs: prefs, secondario: true)
        esporta = PulsanteScabo(titolo: Parole.diagnosticaEsporta, prefs: prefs, secondario: true)
        apriLibro = PulsanteScabo(titolo: Parole.diagnosticaApriLibroDiProva, prefs: prefs, secondario: true)
        let w = FinestraConEsc(contentRect: NSRect(x: 0, y: 0, width: 600, height: 640), styleMask: [.titled, .closable],
                               backing: .buffered, defer: false)
        w.title = Parole.diagnostica
        w.setAccessibilityIdentifier("diagnostica.finestra")
        w.isReleasedWhenClosed = false
        super.init(window: w)

        func titolo(_ testo: String) -> NSTextField {
            let t = NSTextField(labelWithString: testo)
            t.font = .boldSystemFont(ofSize: 13)
            t.setAccessibilityRole(.staticText)
            return t
        }
        func testo(_ s: String) -> NSTextField {
            let t = NSTextField(wrappingLabelWithString: s)
            t.preferredMaxLayoutWidth = 550
            return t
        }
        let v = Diagnostica.versione(info)
        let versione = testo(Parole.diagnosticaVersione(v.versione, v.build))
        versione.setAccessibilityIdentifier("diagnostica.versione")

        interruttoreDiario.target = self
        interruttoreDiario.action = #selector(cambiaDiario(_:))
        interruttoreDiario.setAccessibilityIdentifier("diagnostica.diario")
        statoDiario.preferredMaxLayoutWidth = 550
        statoDiario.setAccessibilityIdentifier("diagnostica.diario.stato")
        mostraCartella.target = self
        mostraCartella.action = #selector(mostraLaCartella(_:))
        mostraCartella.setAccessibilityIdentifier("diagnostica.cartella")
        esporta.target = self
        esporta.action = #selector(esportaIlDiario(_:))
        esporta.setAccessibilityIdentifier("diagnostica.esporta")

        var viste: [NSView] = [testo(Parole.diagnosticaSpiegazione), versione,
                               titolo(Parole.diagnosticaDiarioTitolo), interruttoreDiario,
                               testo(Parole.diagnosticaDiarioSpiegazione), statoDiario, mostraCartella, esporta]
        finestraPiccola.setAccessibilityIdentifier("diagnostica.finestraPiccola")
        finestraPiccola.state = .on
        apriLibro.target = self
        apriLibro.action = #selector(apriIlLibroDiProva(_:))
        apriLibro.setAccessibilityIdentifier("diagnostica.libroDiProva")
        viste += [titolo(Parole.diagnosticaProveTitolo), testo(Parole.diagnosticaProveSpiegazione), finestraPiccola, apriLibro,
                  testo(Parole.diagnosticaIstruzioni)]
        let pila = NSStackView(views: viste)
        pila.orientation = .vertical
        pila.alignment = .leading
        pila.spacing = 8
        for dopo in [versione, esporta] { pila.setCustomSpacing(18, after: dopo) }
        pila.edgeInsets = NSEdgeInsets(top: 18, left: 20, bottom: 18, right: 20)
        w.contentView = pila
        aggiorna()
        // La finestra prende l'altezza del suo contenuto: nulla resta tagliato dal bordo (le istruzioni sono lunghe).
        pila.layoutSubtreeIfNeeded()
        w.setContentSize(NSSize(width: max(600, pila.fittingSize.width), height: pila.fittingSize.height))
        diagnostica.quandoCambia.append { [weak self] in self?.aggiorna() }
        // La tavolozza del tema e dell'atmosfera, come nelle Impostazioni, rifatta a ogni cambio d'aspetto. Le spiegazioni nel tono secondario.
        if prefs != nil {
            let minori = viste.compactMap { $0 as? NSTextField }.filter { $0.font?.fontDescriptor.symbolicTraits.contains(.bold) != true && $0 !== statoDiario }
            vesti(minori: minori)
            osservatore = OsservatoreAspetto(finestra: w) { [weak self] in self?.vesti(minori: minori) }
        }
    }

    private func vesti(minori: [NSTextField]) {
        guard let prefs, let w = window else { return }
        AspettoMac.vesti(w, prefs, minori: minori)
    }

    required init?(coder: NSCoder) { fatalError("non si usa") }

    /// Rilegge lo stato: il diario (acceso, il suo file).
    public func aggiorna() {
        interruttoreDiario.state = diagnostica.acceso ? .on : .off
        if diagnostica.acceso, let f = diagnostica.file {
            statoDiario.stringValue = Parole.diagnosticaDiarioAcceso(f.lastPathComponent)
        } else {
            statoDiario.stringValue = Parole.diagnosticaDiarioSpento
        }
    }

    @objc func cambiaDiario(_ sender: NSButton) {
        if sender.state == .on { diagnostica.accendi() } else { diagnostica.spegni() }
        quandoCambiaIlDiario?(sender.state == .on)
        aggiorna()
    }

    @objc func apriIlLibroDiProva(_ sender: Any?) {
        quandoApreIlLibroDiProva?(finestraPiccola.state == .on)
        aggiorna()
    }

    @objc func mostraLaCartella(_ sender: Any?) { diagnostica.mostraCartella() }

    @objc func esportaIlDiario(_ sender: Any?) {
        guard let w = window else { return }
        guard let sorgente = diagnostica.fileDaEsportare else { annuncia(Parole.diagnosticaEsportaNessuno); return }
        let pannello = NSSavePanel()
        pannello.nameFieldStringValue = sorgente.lastPathComponent
        pannello.allowedContentTypes = [.plainText]
        pannello.beginSheetModal(for: w) { [weak self] r in
            guard r == .OK, let url = pannello.url else { return }
            MainActor.assumeIsolated {
                do { try self?.diagnostica.esporta(verso: url); self?.annuncia(Parole.diagnosticaEsportaFatto) }
                catch { self?.annuncia(Parole.diagnosticaEsportaProblema) }
            }
        }
    }

    /// Un annuncio di VoiceOver dalla finestra del pannello.
    private func annuncia(_ testo: String) {
        guard let w = window else { return }
        NSAccessibility.post(element: w, notification: .announcementRequested,
                             userInfo: [.announcement: testo, .priority: NSAccessibilityPriorityLevel.high.rawValue])
    }

}
