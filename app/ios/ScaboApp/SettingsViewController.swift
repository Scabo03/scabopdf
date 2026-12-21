//
//  SettingsViewController.swift
//  ScaboApp
//
//  Le impostazioni GLOBALI dell'app (§ 2.5). Il blocco «Aspetto della lettura» è il
//  pannello del sistema di accessibilità visiva (design DESIGN_ACCESSIBILITA_VISIVA_LETTURA.md
//  § 6): un'unica scelta esclusiva di tema (Fonte dell'aspetto + preset fusi in una
//  lista), più gli assi (spaziatura, colore/segnali, guida di lettura), e una riga
//  onesta sui filtri colore di sistema che l'app NON può rilevare. Seguono le voci
//  storiche (granularità, pagine originali). Tutto pienamente accessibile a VoiceOver:
//  ogni riga annuncia il proprio stato; niente menù numerati; l'anello descrizione→
//  scelta è portato dai footer in prosa. Dalle decisioni 48 e 49, subito dopo il tema, le domande dell'aspetto nuovo
//  (atmosfera, decorazioni, pulsanti, luminosità del testo), con le parole comuni al Mac (ScaboChain `AppearanceWording`).
//

import UIKit
import ScaboChain
import ScaboCore
import ScaboGuide

final class SettingsViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {

    private var prefs: KeyValueStore { LibraryService.shared.prefs }
    private let tableView: UITableView = ScaboTableView(frame: .zero, style: .insetGrouped)

    /// La lista ESCLUSIVA di tema (Fonte dell'aspetto + preset fusi), condivisa col chooser
    /// di prima apertura: `AppearanceOptions.all`.

    private let spacingRows: [(SpacingProfile, String)] = [
        (.compact, "Compatta"),
        (.standard, "Standard"),
        (.comfortable, "Comoda — più spazio fra righe e parole"),
        (.generous, "Generosa — massimo spazio"),
    ]

    private let accentRows: [(AccentMode, String)] = [
        (.standard, "Colori distinti (consigliato)"),
        (.monochrome, "Senza colore — solo forma e contrasto"),
    ]

    /// I quattro livelli con le loro parole: le stesse del Mac (ScaboChain `ReadingSettingsWording`, dal 2026-11-08).
    private let granularities: [(GranularityLevel, String)] = ReadingSettingsWording.granularityLevels

    private enum Section: Int, CaseIterable {
        case appearance
        /// L'atmosfera (decisione 49), che è una scelta a sé; poi decorazioni, pulsanti e luminosità del testo (decisione 48), di cui il
        /// tema dà il punto di partenza.
        case atmosphere, decorations, buttons, brightness
        case spacing, colorSignals, readingGuide, notes, systemFilters, keyboard, search, granularity, pages
        /// La guida con la voce (decisione 47), in fondo: si riapre da qui.
        case guide

        var axis: AppearanceWording.Axis? {
            switch self {
            case .atmosphere: return .atmosphere
            case .decorations: return .decorations
            case .buttons: return .buttons
            case .brightness: return .brightness
            default: return nil
            }
        }
    }

    /// La domanda di una sezione dell'aspetto, con le parole comuni a iPhone, iPad e Mac.
    private func question(_ section: Int) -> AppearanceWording.Question {
        AppearanceWording.question(Section(rawValue: section)!.axis!, in: prefs)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Impostazioni"
        view.backgroundColor = .scaboPage
        navigationController?.navigationBar.prefersLargeTitles = true
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "cell")
        tableView.register(ScaboCell.self, forCellReuseIdentifier: "subtitle")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        // Il fondo sobrio dell'atmosfera (terza tappa dell'overhaul): qui si vede subito che cosa cambia scegliendo un'atmosfera.
        backdrop = ScreenBackdrop(owner: self, behind: tableView, sober: true)
    }

    /// Visibile alle prove, come quello della Home.
    var backdrop: ScreenBackdrop!

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        backdrop.update()
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        backdrop.screenIsVisible(true)
    }

    override func viewDidDisappear(_ animated: Bool) {
        super.viewDidDisappear(animated)
        backdrop.screenIsVisible(false)
    }

    // MARK: - Struttura

    func numberOfSections(in tableView: UITableView) -> Int { Section.allCases.count }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        switch Section(rawValue: section)! {
        case .appearance: return AppearanceOptions.all.count
        case .atmosphere, .decorations, .buttons, .brightness: return question(section).options.count
        case .spacing: return spacingRows.count
        case .colorSignals: return accentRows.count
        case .readingGuide: return 1
        case .notes: return 2
        case .systemFilters: return 1
        case .keyboard: return 1
        case .search: return 1
        case .granularity: return granularities.count
        case .pages: return 1
        case .guide: return 1
        }
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        switch Section(rawValue: section)! {
        case .appearance: return "Aspetto della lettura"
        case .atmosphere, .decorations, .buttons, .brightness: return question(section).title
        case .spacing: return "Spaziatura del testo"
        case .colorSignals: return "Colore e segnali"
        case .readingGuide: return "Guida di lettura"
        case .notes: return "Note (per chi non sente)"
        case .systemFilters: return "Filtri colore di sistema"
        case .keyboard: return "Tastiera"
        case .search: return SearchSettingsWording.title
        case .granularity: return ReadingSettingsWording.granularityTitle
        case .pages: return "Pagine del file originale"
        case .guide: return GuideWording.settingsSection
        }
    }

    func tableView(_ tableView: UITableView, titleForFooterInSection section: Int) -> String? {
        switch Section(rawValue: section)! {
        case .appearance:
            return "Scegli come vuoi leggere. Ogni tema cambia insieme lo sfondo, il contrasto e la spaziatura, e riporta ai suoi valori "
                + "iniziali le decorazioni, i pulsanti e la luminosità del testo. Poi puoi cambiarli uno per uno qui sotto."
        case .atmosphere, .decorations, .buttons, .brightness:
            return question(section).footer
        case .spacing:
            return "Più spazio fra righe e parole aiuta chi fatica a leggere; meno spazio mostra più testo a schermata."
        case .colorSignals:
            return "L'app non affida mai un'informazione al solo colore: sottolineature, box delle modifiche e "
                + "indicatori hanno sempre anche una forma o un'etichetta. «Senza colore» rinuncia del tutto alla tinta."
        case .readingGuide:
            return "Evidenzia l'elemento in lettura e attenua gli altri. È un aiuto alla concentrazione, non una cura."
        case .notes:
            return "Di norma l'identità di una nota è affidata a un suono (earcon). Chi non sente può "
                + "farla annunciare a voce (torna l'intro «Nota.», utile anche col display braille) e/o "
                + "darle un riquadro visivo. Chi preferisce i suoni può lasciare tutto spento: nulla cambia."
        case .keyboard:
            return "Con una tastiera esterna puoi leggere e navigare senza gesti. L'elenco dei comandi "
                + "è qui perché i tasti sono altrimenti invisibili."
        case .search:
            return "Qui scegli come la ricerca ordina i risultati nel libro e nella libreria, quanti passi pertinenti ti mostra, "
                + "come salta ad articoli e paragrafi, come si comportano il rotore e Comando G e che cosa senti di ogni risultato."
        case .systemFilters:
            return "I filtri per il daltonismo (rosso/verde, verde/rosso, blu/giallo) si impostano da Impostazioni "
                + "iOS. L'app non può rilevarli né controllarli, ma garantisce che nulla dipenda dal solo colore. "
                + "Tocca qui per aprire le impostazioni di iOS."
        case .granularity:
            // Dal 2026-11-10 la scelta entra nell'elaborazione anche sull'iPad: la frase del Mac dice quando vale.
            return ReadingSettingsWording.granularityFooter + " " + ReadingSettingsWording.granularityWhenItApplies
        case .pages:
            return "Quando attivo, gli indicatori di pagina mostrano anche la pagina del PDF di origine."
        case .guide:
            return GuideWording.settingsFooter
        }
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        switch Section(rawValue: indexPath.section)! {
        case .appearance:
            let cell = tableView.dequeueReusableCell(withIdentifier: "subtitle", for: indexPath)
            var config = UIListContentConfiguration.subtitleCell()
            let row = AppearanceOptions.all[indexPath.row]
            config.text = row.title
            config.secondaryText = row.subtitle
            config.textProperties.numberOfLines = 0
            config.secondaryTextProperties.numberOfLines = 0
            config.secondaryTextProperties.color = .secondaryLabel
            cell.contentConfiguration = config
            let selected = isAppearanceRowSelected(indexPath.row)
            cell.accessoryType = selected ? .checkmark : .none
            cell.accessibilityTraits = selected ? [.button, .selected] : .button
            // L'etichetta VoiceOver è titolo + descrizione: comprensibile senza vedere i colori.
            cell.accessibilityLabel = row.spoken
            cell.accessibilityIdentifier = nil   // le righe delle domande nuove hanno il loro, e le celle si riusano
            return cell

        case .atmosphere, .decorations, .buttons, .brightness:
            let question = question(indexPath.section)
            let option = question.options[indexPath.row]
            let cell = tableView.dequeueReusableCell(withIdentifier: "subtitle", for: indexPath)
            var config = UIListContentConfiguration.subtitleCell()
            config.text = option.name
            config.secondaryText = option.explanation
            config.textProperties.numberOfLines = 0
            config.secondaryTextProperties.numberOfLines = 0
            config.secondaryTextProperties.color = .secondaryLabel
            cell.contentConfiguration = config
            let selected = question.selectedIndex(in: prefs) == indexPath.row
            cell.accessoryType = selected ? .checkmark : .none
            cell.accessibilityTraits = selected ? [.button, .selected] : .button
            cell.accessibilityLabel = option.spoken
            cell.accessibilityIdentifier = "aspetto.\(question.axis.rawValue).\(indexPath.row)"
            return cell

        case .spacing:
            let (level, label) = spacingRows[indexPath.row]
            return checkmarkCell(label, selected: getStoredSpacingProfile(prefs) == level)

        case .colorSignals:
            let (mode, label) = accentRows[indexPath.row]
            return checkmarkCell(label, selected: getStoredAccentMode(prefs) == mode)

        case .readingGuide:
            return switchCell(
                "Guida di lettura", isOn: getStoredReadingGuide(prefs),
                action: #selector(toggleReadingGuide(_:)))

        case .notes:
            if indexPath.row == 0 {
                return switchCell(
                    ReadingSettingsWording.noteSpokenSwitch, isOn: getStoredNoteSpokenLabels(prefs),
                    action: #selector(toggleNoteSpoken(_:)))
            }
            return switchCell(
                "Riquadro visivo per le note", isOn: getStoredNoteVisualBox(prefs),
                action: #selector(toggleNoteBox(_:)))

        case .systemFilters:
            let cell = freshCell()
            var config = cell.defaultContentConfiguration()
            config.text = "Apri le impostazioni di iOS"
            config.textProperties.color = .link
            cell.contentConfiguration = config
            cell.accessoryType = .none
            cell.accessibilityTraits = .button
            cell.accessibilityHint = "Apre Impostazioni iOS per i filtri colore"
            return cell

        case .keyboard:
            let cell = freshCell()
            var config = cell.defaultContentConfiguration()
            config.text = "Comandi da tastiera"
            cell.contentConfiguration = config
            cell.accessoryType = .disclosureIndicator
            cell.accessibilityTraits = .button
            cell.accessibilityHint = "Apre l'elenco dei comandi da tastiera"
            return cell

        case .search:
            let cell = freshCell()
            var config = cell.defaultContentConfiguration()
            config.text = SearchSettingsWording.openRow
            cell.contentConfiguration = config
            cell.accessoryType = .disclosureIndicator
            cell.accessibilityTraits = .button
            cell.accessibilityHint = SearchSettingsWording.openRowHint
            return cell

        case .granularity:
            let (level, label) = granularities[indexPath.row]
            return checkmarkCell(label, selected: getStoredGranularityLevel(prefs) == level)

        case .pages:
            return switchCell(
                "Mostra numero pagine file originale", isOn: getStoredShowOriginalPageNumbers(prefs),
                action: #selector(togglePages(_:)))

        case .guide:
            let cell = freshCell()
            var config = cell.defaultContentConfiguration()
            config.text = GuideWording.settingsOpen
            config.textProperties.numberOfLines = 0
            cell.contentConfiguration = config
            cell.accessoryType = .none
            cell.accessibilityTraits = .button
            cell.accessibilityHint = GuideWording.settingsHint
            cell.accessibilityIdentifier = "impostazioni.guida"
            return cell
        }
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        switch Section(rawValue: indexPath.section)! {
        case .appearance:
            AppearanceOptions.apply(AppearanceOptions.all[indexPath.row], to: prefs)
            ReadingAppearance.applyToWindow(view.window, prefs: prefs)
            tableView.reloadData()  // aggiorna le spunte dell'aspetto e di ciò che il tema muove: spaziatura, decorazioni, pulsanti, luminosità
        case .atmosphere, .decorations, .buttons, .brightness:
            question(indexPath.section).choose(indexPath.row, in: prefs)
            ReadingAppearance.applyToWindow(view.window, prefs: prefs)
            // Con l'atmosfera cambia anche ciò che si dice delle decorazioni piene.
            let changed = indexPath.section == Section.atmosphere.rawValue ? [indexPath.section, Section.decorations.rawValue] : [indexPath.section]
            tableView.reloadSections(IndexSet(changed), with: .none)
        case .spacing:
            setStoredSpacingProfile(prefs, spacingRows[indexPath.row].0)
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
        case .colorSignals:
            setStoredAccentMode(prefs, accentRows[indexPath.row].0)
            ReadingAppearance.applyToWindow(view.window, prefs: prefs)   // «Senza colore» vale anche per pulsanti e decorazioni
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
        case .systemFilters:
            if let url = URL(string: UIApplication.openSettingsURLString) {
                UIApplication.shared.open(url)
            }
        case .keyboard:
            navigationController?.pushViewController(KeyboardCommandsViewController(), animated: true)
        case .search:
            navigationController?.pushViewController(SearchSettingsViewController(store: prefs), animated: true)
        case .granularity:
            setStoredGranularityLevel(prefs, granularities[indexPath.row].0)
            tableView.reloadSections(IndexSet(integer: indexPath.section), with: .none)
        case .readingGuide, .notes, .pages:
            break
        case .guide:
            if GuideCoordinator.shared.isActive {
                UIAccessibility.post(notification: .announcement, argument: GuideWording.settingsRunning)
            } else {
                GuideCoordinator.shared.start()
            }
        }
    }

    // MARK: - Helper di cella

    private func isAppearanceRowSelected(_ row: Int) -> Bool {
        AppearanceOptions.isSelected(AppearanceOptions.all[row], prefs: prefs)
    }

    /// Le proprietà di una riga nuova, prese una volta sola da una cella appena creata.
    private static let freshCellTraits = UITableViewCell().accessibilityTraits

    /// Una riga «cell» ripresa dal riuso e riportata com'è una riga nuova: tutte le righe delle Impostazioni (tranne quelle
    /// dell'aspetto) condividono l'identificatore, e una riga riusata teneva l'interruttore, il suggerimento, i tratti e lo
    /// stile di selezione della riga di prima (VoiceOver annunciava «Comandi da tastiera» e «Apri le impostazioni di iOS» come
    /// interruttori, e l'interruttore riusato restava collegato all'impostazione dell'altra riga; giro «accessibilità e
    /// completamento», 2026-10-18, revisione indipendente). Ogni ramo configura poi solo ciò che è suo.
    private func freshCell() -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell")!
        cell.accessoryView = nil
        cell.accessoryType = .none
        cell.selectionStyle = .default
        cell.accessibilityTraits = Self.freshCellTraits
        cell.accessibilityLabel = nil
        cell.accessibilityHint = nil
        cell.accessibilityValue = nil
        cell.accessibilityIdentifier = nil   // la riga della guida ha il suo; una riga riusata non deve portarselo dietro
        return cell
    }

    private func checkmarkCell(_ text: String, selected: Bool) -> UITableViewCell {
        let cell = freshCell()
        var config = cell.defaultContentConfiguration()
        config.text = text
        config.textProperties.numberOfLines = 0
        cell.contentConfiguration = config
        cell.accessoryView = nil
        cell.accessoryType = selected ? .checkmark : .none
        cell.accessibilityTraits = selected ? [.button, .selected] : .button
        return cell
    }

    private func switchCell(_ text: String, isOn: Bool, action: Selector) -> UITableViewCell {
        let cell = freshCell()
        var config = cell.defaultContentConfiguration()
        config.text = text
        config.textProperties.numberOfLines = 0
        cell.contentConfiguration = config
        let toggle = ScaboSwitch()
        toggle.isOn = isOn
        toggle.addTarget(self, action: action, for: .valueChanged)
        toggle.accessibilityLabel = text
        cell.accessoryView = toggle
        cell.accessoryType = .none
        cell.selectionStyle = .none
        return cell
    }

    @objc private func toggleReadingGuide(_ sender: UISwitch) {
        setStoredReadingGuide(prefs, sender.isOn)
    }

    @objc private func toggleNoteSpoken(_ sender: UISwitch) {
        setStoredNoteSpokenLabels(prefs, sender.isOn)
    }

    @objc private func toggleNoteBox(_ sender: UISwitch) {
        setStoredNoteVisualBox(prefs, sender.isOn)
    }

    @objc private func togglePages(_ sender: UISwitch) {
        setStoredShowOriginalPageNumbers(prefs, sender.isOn)
    }
}
