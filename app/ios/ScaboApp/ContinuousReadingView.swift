//
//  ContinuousReadingView.swift
//  ScaboApp
//
//  Reading view UIKit per il Layout "Lettura Continua". Rende il CORPO di un documento
//  classificato (ScaboCore) come contenuto accessibile VoiceOver, in SCROLL VERTICALE
//  sopra un contenitore nativo che RICICLA (`UICollectionView`): solo le celle visibili
//  (più il margine di riciclo di UIKit) sono elementi di accessibilità vivi, il resto è
//  fuori dalla finestra. È la finestra scorrevole nativa validata nel prototipo Fase 0.
//
//  ── PERCHÉ il contenitore nativo verticale ─────────────────────────────────────────
//
//  Il muro di memoria che rendeva illeggibili i volumi medio-grandi a VoiceOver era la
//  materializzazione di TUTTI gli elementi di accessibilità in un array piatto (~400 KB
//  per elemento, misurato su device: 3742 elementi → ~1544 MB). Il riciclo nativo tiene
//  vive solo le celle attorno al fuoco: sul banco, 50.000 elementi a VoiceOver acceso
//  stavano in decine di MB, con continuità di swipe perfetta in verticale. Il paging
//  ORIZZONTALE è stato abbandonato (VoiceOver si murava sulla prima pagina). Vedi i
//  referti del prototipo e dell'approfondimento verticale.
//
//  ── VINCOLO INVIOLABILE — swipe orizzontale continuo (§ 2.2) ────────────────────────
//
//  Lo swipe VoiceOver elemento-per-elemento scorre fluido da un capo all'altro del
//  documento, senza mai percepire un confine interno. In `UICollectionView` questo è la
//  continuità NATIVA delle liste lunghe (Contatti/Mail/Safari): VoiceOver naviga le celle
//  in ordine e scorre-e-materializza da solo. Il contenitore è UNO (la collection), i suoi
//  elementi sono le celle; nessun confine di pagina esiste a livello di accessibilità.
//
//  ── Il senso di pagina nel verticale (§ 3.3 / § 4, Opzione A) ───────────────────────
//
//  La "pagina di visualizzazione" orizzontale sintetica è caduta. Il senso di pagina
//  coincide con la PAGINA REALE del PDF: uno stacco visivo discreto (`PageMarkerView`) in
//  testa alla prima cella di ogni pagina originale. È NON focalizzabile e MUTO per
//  VoiceOver (§ 4.5: nessun annuncio automatico del cambio pagina): la cella è un elemento
//  foglia, le sue sotto-viste non sono esposte. Il numero di pagina del file originale
//  resta un dato del SEGMENTO (`pageProvider` = `sourcePage` del controller, che pesca
//  `page_index` del nodo): indipendente dall'impaginazione, si conserva per costruzione.
//
//  ── Bi-modale / strumenti al riuso della cella ──────────────────────────────────────
//
//  Ogni cella ha resa VISIVA (UILabel per ruolo, Dynamic Type, underline additivo) e
//  ACCESSIBILE (etichetta parlata mai vuota). Poiché le celle si RICICLANO, la resa —
//  underline compreso — si (ri)applica a OGNI configurazione (`SegmentCell.configure`),
//  non una volta a etichette persistenti. Nessun gesto VoiceOver ridefinito. Onestà: il
//  Simulator non riproduce VoiceOver; la continuità dello swipe e i fuochi si certificano
//  su device reale.
//

import UIKit
import ScaboCore

/// Se VoiceOver è acceso, per le regole della lettura (dove si è, dove si torna, che cosa si salva). Le prove d'unità girano sempre con
/// VoiceOver spento: qui possono dire che è acceso, e controllare che per chi lo usa quelle regole restino quelle di sempre.
enum VoiceOver {
    static var isRunning: Bool { assumedByTests ?? UIAccessibility.isVoiceOverRunning }
    static var assumedByTests: Bool?
}

/// Il coordinatore degli strumenti sull'elemento di testo (§ 5 segnalibri, § 6 sottolineature): la
/// reading view gli chiede lo stato (segnalibro esistente) e gli instrada le azioni. Lo implementa
/// il view controller, che ha lo store e le finestre modali. `weak` per rompere il ciclo di retain.
protocol ReadingElementCoordinator: AnyObject {
    /// Il segnalibro che marca l'elemento con questo id-segmento, o `nil` se non ce n'è.
    func existingBookmark(forSegmentId id: String) -> Bookmark?
    /// Apre la finestra di creazione segnalibro (§ 5.7) per l'elemento indicato.
    func addBookmark(segmentId: String, orderIndex: Int, segmentText: String)
    /// Apre la finestra di modifica del segnalibro esistente.
    func editBookmark(_ bookmark: Bookmark)
    /// Rimuove il segnalibro (con l'annuncio VoiceOver).
    func removeBookmark(_ bookmark: Bookmark)
    /// Presenta il menù d'azione dei vedenti sull'elemento (§ 5 + § 6): voci di segnalibro e di
    /// sottolineatura secondo lo stato. `sourcePoint` è nel sistema di coordinate della reading view.
    func presentElementMenu(segmentId: String, orderIndex: Int, segmentText: String, sourcePoint: CGPoint)
    /// «Estrai come immagine» (§ 7.9): ritaglia la regione della risorsa visiva e la offre al foglio di
    /// condivisione di sistema (che comprende «Salva su File»). `sourceRect` è nella reading view (popover iPad).
    func extractVisualResource(_ payload: VisualResourcePayload, label: String, sourceRect: CGRect)
    /// «Leggi la tabella» / «Leggi le scritte» (decisione 56 del § 12.16): apre la risorsa il cui testo è uscito dal flusso.
    func readVisualResource(_ payload: VisualResourcePayload, segmentId: String, orderIndex: Int, label: String)
}

extension ReadingElementCoordinator {
    func extractVisualResource(_ payload: VisualResourcePayload, label: String, sourceRect: CGRect) {}
    func readVisualResource(_ payload: VisualResourcePayload, segmentId: String, orderIndex: Int, label: String) {}
}

// MARK: - Marcatore di pagina originale (Opzione A): stacco visivo, MUTO per VoiceOver

/// Stacco discreto in testa alla prima cella di una pagina del file originale: una linea sottile e
/// un'etichetta "p. N". Puramente visivo — vive dentro una cella-elemento-foglia, quindi VoiceOver
/// non lo raggiunge né lo annuncia (§ 4.5).
final class PageMarkerView: UIView {
    private let line = UIView()
    private let label = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)
        isAccessibilityElement = false
        line.backgroundColor = .scaboSeparator
        line.translatesAutoresizingMaskIntoConstraints = false
        label.font = .preferredFont(forTextStyle: .caption2)
        label.textColor = .scaboTextSecondary   // prima era più tenue del contrasto minimo
        // La dimensione è pilotata ESPLICITAMENTE dalla leva "dimensione del testo" (via
        // `applyTextSizeTraits`), non dall'auto-adeguamento di UIKit: così lo stacco scala col corpo e
        // la sua altezza (in cache) combacia sempre con la resa. Il cambio di Dynamic Type di sistema è
        // gestito dalla reading view con una ri-misura completa (percorso cambio-larghezza).
        label.adjustsFontForContentSizeCategory = false
        label.translatesAutoresizingMaskIntoConstraints = false
        addSubview(line)
        addSubview(label)
        NSLayoutConstraint.activate([
            line.topAnchor.constraint(equalTo: topAnchor, constant: 6),
            line.leadingAnchor.constraint(equalTo: leadingAnchor),
            line.trailingAnchor.constraint(equalTo: trailingAnchor),
            line.heightAnchor.constraint(equalToConstant: 1),
            label.topAnchor.constraint(equalTo: line.bottomAnchor, constant: 2),
            label.leadingAnchor.constraint(equalTo: leadingAnchor),
            label.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -6),
        ])
    }
    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func setPageNumber(_ page: Int?) {
        label.text = page.map { "p. \($0)" } ?? ""
    }

    /// Applica allo stacco la categoria di dimensione testo EFFETTIVA (leva + Dynamic Type di
    /// sistema), così il marcatore scala col corpo e la sua altezza resta congruente con la misura.
    func applyTextSizeTraits(_ traits: UITraitCollection) {
        label.font = .preferredFont(forTextStyle: .caption2, compatibleWith: traits)
    }
}

/// La larghezza dello schermo su cui sta l'app, trovata attraverso la scena: prende il posto di `UIScreen.main`, superato in
/// iOS 26 (giro «manutenzione, ordine e doppi controlli», 12 dicembre 2026). Serve solo come valore di partenza, finché la
/// collezione non ha una larghezza sua. Prima la scena della vista, se è già in una finestra; poi la scena attiva in primo
/// piano; poi una qualunque scena di finestre collegata. Ovunque l'app costruisca una cella (una scena sola, collegata, sullo
/// schermo del dispositivo) il valore coincide con quello di `UIScreen.main`; differisce solo senza nessuna scena (0) o con la
/// finestra su uno schermo esterno (la larghezza di quello schermo), e la misura delle altezze non ne dipende (revisione del giro).
@MainActor
func larghezzaSchermoDellApp(per vista: UIView? = nil) -> CGFloat {
    if let schermo = vista?.window?.windowScene?.screen { return schermo.bounds.width }
    let scene = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scena = scene.first { $0.activationState == .foregroundActive } ?? scene.first
    return scena?.screen.bounds.width ?? 0
}

// MARK: - Cella-segmento (l'elemento di accessibilità riciclabile)

/// La cella che rende UN segmento. È l'elemento di accessibilità foglia (etichetta parlata, tratto
/// header, azioni-segnalibro a richiesta, earcon al fuoco). Si RICICLA: `configure` riapplica tutta
/// la resa (testo, font, underline, marcatore di pagina) ogni volta. Porta con sé il `ContentSegment`
/// così i test possono ispezionare la corrispondenza segmento→cella.
final class SegmentCell: UICollectionViewCell {
    static let reuseId = "SegmentCell"

    let textLabel = UILabel()
    private let pageMarker = PageMarkerView()
    private let stack = UIStackView()

    /// La reading view proprietaria (debole): fornisce azioni-segnalibro ed earcon su richiesta.
    weak var host: ContinuousReadingView?
    /// Il segmento e l'indice di lettura correnti (aggiornati a ogni `configure`).
    private(set) var segment: ContentSegment?
    private(set) var readingIndex: Int = 0
    /// La versione (`ContinuousReadingView.cellVersion`) con cui è stata configurata.
    fileprivate var version = 0

    /// Vincolo di larghezza a PIENA pagina: senza di esso l'auto-dimensionamento del flow layout
    /// dimensiona la cella alla larghezza del suo CONTENUTO (un segmento corto → cella stretta), e più
    /// celle corte finirebbero AFFIANCATE sulla stessa riga — rompendo sia la resa visiva sia l'ORDINE
    /// di lettura di VoiceOver (che segue la disposizione visiva). Fissando la larghezza, ogni cella
    /// occupa una riga propria e solo l'altezza varia: impilamento verticale, ordine sequenziale.
    private var widthConstraint: NSLayoutConstraint!
    /// Inset orizzontali dello stack, mutabili per cappare la misura (preset Comfort, design § 4.3).
    private var stackLeading: NSLayoutConstraint!
    private var stackTrailing: NSLayoutConstraint!
    /// Il margine sopra e sotto il testo.
    static let verticalPadding: CGFloat = 8
    /// Barra d'accento del ruolo apparato: il secondo segnale NON cromatico
    /// («mai-solo-colore», design § 3.1). Conta la sua PRESENZA/posizione (una barra a
    /// contrasto di luminanza al lato del testo), non solo la tinta.
    private let roleBar = UIView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        widthConstraint = contentView.widthAnchor.constraint(equalToConstant: larghezzaSchermoDellApp())
        widthConstraint.priority = .required - 1  // evita conflitti coi vincoli transitori del self-sizing
        widthConstraint.isActive = true

        pageMarker.translatesAutoresizingMaskIntoConstraints = false
        textLabel.numberOfLines = 0
        textLabel.lineBreakMode = .byWordWrapping
        // Dimensione pilotata esplicitamente dalla leva (via `sizingTraits` in `configure`), non
        // dall'auto-adeguamento di UIKit: garantisce misurato == reso (vedi PageMarkerView).
        textLabel.adjustsFontForContentSizeCategory = false
        textLabel.textColor = .label
        textLabel.isAccessibilityElement = false
        textLabel.translatesAutoresizingMaskIntoConstraints = false

        stack.axis = .vertical
        stack.spacing = 0
        stack.translatesAutoresizingMaskIntoConstraints = false
        stack.addArrangedSubview(pageMarker)
        stack.addArrangedSubview(textLabel)
        contentView.addSubview(stack)
        stackLeading = stack.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: 20)
        stackTrailing = stack.trailingAnchor.constraint(equalTo: contentView.trailingAnchor, constant: -20)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Self.verticalPadding),
            stack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -Self.verticalPadding),
            stackLeading, stackTrailing,
        ])

        // Barra d'accento del ruolo: hugga la colonna di testo (6pt a sinistra), alta come lo stack.
        // Larghezza 4pt: un segno accanto alla colonna, che non le toglie spazio. Nascosta di default; mostrata
        // per i ruoli apparato solo quando è applicato uno stile di lettura.
        roleBar.translatesAutoresizingMaskIntoConstraints = false
        roleBar.isHidden = true
        roleBar.layer.cornerRadius = 1.5
        roleBar.isAccessibilityElement = false
        contentView.addSubview(roleBar)
        NSLayoutConstraint.activate([
            roleBar.trailingAnchor.constraint(equalTo: stack.leadingAnchor, constant: -6),
            roleBar.topAnchor.constraint(equalTo: stack.topAnchor),
            roleBar.bottomAnchor.constraint(equalTo: stack.bottomAnchor),
            roleBar.widthAnchor.constraint(equalToConstant: 4),
        ])

        // La cella È l'elemento accessibile foglia: le sotto-viste (testo, marcatore) non sono esposte.
        isAccessibilityElement = true
        // Lingua del contenuto (WCAG 3.1.1): quella del documento (`DocumentLanguage`, l'italiano salvo un libro
        // chiaramente in un'altra lingua), riapplicata a ogni configurazione; VoiceOver e il display braille rendono il
        // testo nella sua lingua anche su un apparecchio configurato in un'altra.
        accessibilityLanguage = DocumentLanguage.defaultCode
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// (Ri)applica TUTTA la resa per il segmento dato. Chiamata a ogni `cellForItemAt` (riuso).
    func configure(
        segment: ContentSegment,
        index: Int,
        host: ContinuousReadingView,
        underlineIntervals: [ClosedRange<Int>]?,
        pageStart: Bool,
        pageNumber: Int?,
        width: CGFloat,
        sizingTraits: UITraitCollection,
        style: ResolvedReadingStyle? = nil,
        horizontalInset: CGFloat = 20,
        guide: ContinuousReadingView.ReadingGuideMark = .none
    ) {
        self.segment = segment
        self.readingIndex = index
        self.host = host
        if width > 0 { widthConstraint.constant = width }
        stackLeading.constant = horizontalInset
        stackTrailing.constant = -horizontalInset

        // Font alla dimensione EFFETTIVA (leva + Dynamic Type di sistema), IDENTICO a quello con cui la
        // reading view misura l'altezza (`measuredHeight`): è ciò che tiene misurato == reso.
        textLabel.font = UIFont.preferredFont(
            forTextStyle: ContinuousReadingView.textStyle(for: segment.role), compatibleWith: sizingTraits)

        if let style {
            // Percorso CON stile: palette + spaziatura + underline in un unico attributed string,
            // costruito dallo STESSO builder che usa la misura (`measuredHeight`) → misurato == reso.
            textLabel.textColor = ContinuousReadingView.textColor(for: segment.role, style: style)
            textLabel.attributedText = ContinuousReadingView.styledAttributedString(
                for: segment, style: style, sizingTraits: sizingTraits, underlineIntervals: underlineIntervals)
            ContinuousReadingView.applyRoleBoxAndGuide(
                bar: roleBar, contentView: contentView, textLabel: textLabel,
                segment: segment, style: style, guide: guide)
        } else {
            // Percorso STORICO (test senza stile applicato): resa byte-identica a prima.
            textLabel.textColor = .label
            roleBar.isHidden = true
            contentView.backgroundColor = nil
            textLabel.alpha = 1
            if let intervals = underlineIntervals, !intervals.isEmpty {
                textLabel.attributedText = ContinuousReadingView.underlinedAttributedString(
                    for: segment, intervals: intervals, sizingTraits: sizingTraits)
            } else {
                textLabel.attributedText = nil
                textLabel.text = segment.text
            }
        }

        // Resa accessibile: tutto ciò che VoiceOver dice dell'elemento viene dalla FONTE UNICA DEL PARLATO (ScaboCore,
        // `ReadingSpeech`, condivisa col Mac): l'etichetta mai vuota (con l'opzione «note a voce» l'intro della nota è
        // ripristinata, mai-solo-suono), il ruolo (testo statico: niente tratto di intestazione sulle celle-titolo, la
        // navigazione per titoli passa ai rotori su misura e la qualifica è nel parlato) e il valore (la pagina della risorsa
        // visiva, o i risultati della ricerca). Qui si traduce soltanto nel vocabolario di UIKit.
        accessibilityLabel = ReadingSpeech.intendedAccessibilityLabel(
            for: segment, restoreNoteIntro: style?.noteSpokenLabels ?? false)
        accessibilityTraits = ContinuousReadingView.traits(for: ReadingSpeech.role(for: segment))
        accessibilityValue = host.elementValue(forIndex: index)
        // La lingua del documento (WCAG 3.1.1), o quella di un capoverso intero in un'altra lingua (3.1.2, decisione 55): la voce cambia lì.
        accessibilityLanguage = host.language(ofElementAt: index)

        // Stacco di pagina originale (Opzione A): visivo, muto per VoiceOver. Scala con la leva.
        pageMarker.isHidden = !pageStart
        pageMarker.setPageNumber(pageStart ? pageNumber : nil)
        pageMarker.applyTextSizeTraits(sizingTraits)
    }

    /// Ricerca nel libro (§ 13.3): evidenzia le occorrenze nel testo reso, a colori INVERTITI (fondo = colore del testo,
    /// testo = colore del fondo): il contrasto resta quello della palette scelta e il segno non dipende da una tinta (mai
    /// solo colore). Solo visivo: il parlato non cambia. Fondo e primo piano non toccano la misura (altezza in cache).
    func applySearchHighlights(_ ranges: [NSRange], textColor: UIColor, backgroundColor: UIColor) {
        guard !ranges.isEmpty, let segment else { return }
        let base: NSMutableAttributedString
        if let attributed = textLabel.attributedText, attributed.length == (segment.text as NSString).length {
            base = NSMutableAttributedString(attributedString: attributed)
        } else {
            base = NSMutableAttributedString(string: segment.text, attributes: [
                .font: textLabel.font as Any, .foregroundColor: textLabel.textColor as Any])
        }
        for r in ranges where r.length > 0 && NSMaxRange(r) <= base.length {
            base.addAttribute(.backgroundColor, value: textColor, range: r)
            base.addAttribute(.foregroundColor, value: backgroundColor, range: r)
        }
        textLabel.attributedText = base
    }

    /// Le azioni dell'elemento, costruite PIGRAMENTE dall'host solo per la cella a fuoco: nessun peso per elemento. Quali
    /// azioni e con quale nome lo decide la fonte unica del parlato (ScaboCore, `ReadingSpeechModel.actions`): risorsa visiva
    /// (§ 7.9), salti nota ↔ richiamo (§ 7.12), segnalibro (§ 5.1) e, a VoiceOver spento, «Strumenti elemento» per le
    /// altre tecnologie assistive non gestuali (la sottolineatura è solo-vedenti, § 6: VoiceOver non la offre fra le sue
    /// azioni; WCAG 2.5.1 / 2.1.1). L'host costruisce i gestori. `nil` senza host → nessuna azione.
    override var accessibilityCustomActions: [UIAccessibilityCustomAction]? {
        get {
            guard let segment, let host else { return nil }
            let actions = host.customActions(
                forIndex: readingIndex, segment: segment, sourceRect: convert(bounds, to: host),
                toolsSourcePoint: CGPoint(x: bounds.midX, y: bounds.midY))
            return actions.isEmpty ? nil : actions
        }
        set { /* sola lettura: derivano dallo stato dei segnalibri */ }
    }

    /// Hook standard di VoiceOver: NON ridefinisce gesti (§ 2.4), registra il fuoco e fa scattare gli
    /// earcon (nota / ingresso bibliografia) e l'aggiornamento della posizione di lettura.
    override func accessibilityElementDidBecomeFocused() {
        guard let segment else { return }
        host?.cellDidBecomeFocused(index: readingIndex, segment: segment)
    }
}

/// La reading view del Layout "Lettura Continua": scroll verticale nativo riciclante, contenitore di
/// accessibilità unico e continuo su tutto il documento (le celle sono i suoi elementi, finestrati).
final class ContinuousReadingView: UIView {

    // MARK: - Sottoviste

    /// Il contenitore nativo che ricicla: scroll VERTICALE, celle auto-dimensionanti. È l'unico
    /// container di accessibilità del testo; VoiceOver ne attraversa le celle visibili (finestra).
    private let collectionView: UICollectionView

    // MARK: - Stato

    /// I segmenti correnti (ordine di lettura). Modello leggero: ~1 KB/segmento, tenuto tutto; solo
    /// la RESA (celle/accessibilità) è finestrata.
    private var segments: [ContentSegment] = []

    /// Mappa id-segmento → indice, per il salto a segnalibro e la risoluzione d'ancora (O(1)).
    private var idToIndex: [String: Int] = [:]

    /// Indici (in `segments`) che aprono una nuova PAGINA del file originale — gli stacchi visivi e la
    /// nozione di "pagina" nel verticale (Opzione A). Ricostruita a ogni render dalla `pageProvider`.
    private(set) var pageStartElementIndices: [Int] = []

    /// Il PARLATO del flusso reso (ScaboCore, `ReadingSpeechModel`, la fonte unica condivisa col Mac): gli indici leggeri
    /// dei titoli e delle risorse visive che i rotori percorrono, i legami nota ↔ richiamo, i valori e le azioni di ogni
    /// elemento. Ricostruito a ogni render dai segmenti e dalle opzioni dei legami.
    private(set) var speech = ReadingSpeechModel.empty

    /// Indice LEGGERO delle intestazioni (indice-di-lettura + livello), in ordine, dal parlato del flusso. È il dato che il
    /// rotore Intestazioni consulta per saltare a titoli anche FUORI dalla finestra: i titoli non materializzati non sono
    /// elementi di accessibilità vivi (nessun muro di memoria), ma i loro indice+livello vivono qui e il rotore li raggiunge
    /// scorrendo e materializzando la sola cella bersaglio (meccanismo validato in Fase 0).
    var headingIndex: [ReadingHeadingEntry] { speech.headingIndex }
    /// La lingua del contenuto (WCAG 3.1.1, `DocumentLanguage`): l'italiano, salvo un documento chiaramente in un'altra
    /// lingua. Ogni cella la dichiara a VoiceOver e al display braille.
    private(set) var contentLanguage = DocumentLanguage.defaultCode
    /// La lingua dei capoversi già guardati, per indice: si decide quando la cella serve, e si ricorda finché il flusso è questo.
    private var paragraphLanguages: [Int: String] = [:]

    /// La lingua da dichiarare sull'elemento di indice dato (decisione 55): quella del documento, o quella di un capoverso intero in un'altra
    /// lingua. Mai per le note, i titoli e gli annunci.
    func language(ofElementAt index: Int) -> String {
        guard index >= 0, index < segments.count else { return contentLanguage }
        if let known = paragraphLanguages[index] { return known }
        let code = DocumentLanguage.paragraphCode(for: segments[index], in: contentLanguage) ?? contentLanguage
        paragraphLanguages[index] = code
        return code
    }

    /// Legami nota ↔ segmento del richiamo (§ 7.12), calcolati a ogni render (`noteCallLinks`, nel parlato del flusso).
    var noteLinks: NoteCallLinks { speech.noteLinks }
    /// Opzioni dei legami nota↔richiamo: le predefinite per ogni libro; quelle delle CURE MIRATE (LAYER2 § 0-ter) solo per
    /// i documenti del registro, impostate dal controller dall'impronta del libro PRIMA di `render`.
    var noteJumpOptions = NoteJumpOptions()

    /// Indice dell'ultimo elemento messo a fuoco (o preimpostato), o `nil`. La posizione di lettura.
    private var lastFocusedIndex: Int? { didSet { scrolledSinceJump = false; placeBeyondTheEnd = nil } }

    /// Ruolo dell'ultimo segmento a fuoco, per l'earcon di blocco bibliografico (una volta all'ingresso).
    private var lastFocusedRole: String?

    /// Token dell'osservatore di cambio Dynamic Type (rimosso in deinit).
    private var contentSizeObserver: NSObjectProtocol?

    /// Il NOSTRO recognizer di long press (§ 5.7): tenuto a parte perché la `UICollectionView` ne
    /// installa uno proprio, e i test devono ispezionare il nostro, non quello del sistema.
    private var longPressRecognizer: UILongPressGestureRecognizer?

    // MARK: - Cache delle altezze (rifinitura perf)
    //
    // Un'altezza MISURATA per elemento, servita da `sizeForItemAt`, così l'offset di scroll è ESATTO
    // su decine di migliaia di elementi. Dati LEGGERI — un `CGFloat` per elemento (~pochi byte),
    // NON elementi di accessibilità vivi: la memoria non risale. `-1` = non ancora misurato (misura
    // pigra al primo bisogno, poi in cache). L'etichetta di misura è una UILabel riusata configurata
    // come quella della cella, così l'altezza combacia con la resa reale (niente clip né salti).
    private var heightCache: [CGFloat] = []
    private let sizingLabel = UILabel()
    private var cachedMarkerHeight: CGFloat = 0
    private var lastMeasuredWidth: CGFloat = 0

    // MARK: - Leva "dimensione del testo" (Fase 0 accessibilità visiva)
    //
    // Una sola leva applicabile DAL VIVO: la dimensione del testo del DOCUMENTO (solo il corpo reso —
    // la chrome dell'interfaccia resta sul Dynamic Type di sistema). È un OFFSET in passi sulla scala
    // delle categorie Dynamic Type a partire dalla dimensione di sistema, così si INTEGRA con la
    // scelta dell'utente invece di combatterla (HIG Apple: Dynamic Type). La dimensione effettiva è
    // calcolata `compatibleWith` una `UITraitCollection` esplicita, IDENTICA nella misura (label di
    // misura) e nella resa (cella): è ciò che tiene l'altezza in cache combaciante con la resa reale
    // (nessun clip/gap). Il cambio di dimensione — e il cambio di Dynamic Type di sistema — passano
    // per lo STESSO percorso del cambio-larghezza (reset cache + invalidate) con ripristino posizione.

    /// La scala ordinata delle categorie Dynamic Type, dalla più piccola standard di Apple alla massima
    /// di accessibilità (AX5). Il minimo `.extraSmall` tiene il corpo ~14pt (sopra il minimo iOS di
    /// 11pt, HIG Apple); il massimo AX5 supera ampiamente il 200% richiesto da WCAG 2.2 SC 1.4.4.
    private static let categoryLadder: [UIContentSizeCategory] = [
        .extraSmall, .small, .medium, .large, .extraLarge, .extraExtraLarge, .extraExtraExtraLarge,
        .accessibilityMedium, .accessibilityLarge, .accessibilityExtraLarge,
        .accessibilityExtraExtraLarge, .accessibilityExtraExtraExtraLarge,
    ]

    /// La dimensione di sistema corrente (Dynamic Type): la base da cui la leva scosta. Aggiornata
    /// all'init e a ogni notifica di cambio Dynamic Type.
    private var systemBaselineCategory: UIContentSizeCategory = .large

    /// Offset della leva in passi sul ladder (0 = come il sistema; >0 più grande; <0 più piccolo).
    private var textSizeOffsetSteps = 0

    /// Lo stile di lettura risolto corrente (accessibilità visiva: palette, spaziatura,
    /// differenziazione, guida). `nil` finché non applicato (test unitari): in quel caso
    /// la resa resta quella storica (colori di sistema, nessuna spaziatura).
    private var readingStyle: ResolvedReadingStyle?

    private func ladderIndex(of category: UIContentSizeCategory) -> Int {
        Self.categoryLadder.firstIndex(of: category) ?? 3  // 3 = .large
    }

    /// Il gradino di una dimensione di sistema nella scala, e l'ultimo gradino: da qui il tema «Testo grande» sa di quanto far salire i
    /// libri (decisione 50).
    static func textSizeStep(of category: UIContentSizeCategory) -> (step: Int, last: Int) {
        (categoryLadder.firstIndex(of: category) ?? 3, categoryLadder.count - 1)
    }

    /// L'indice sul ladder della dimensione di sistema risolta (mai `.unspecified`).
    private var resolvedBaselineIndex: Int {
        ladderIndex(of: systemBaselineCategory == .unspecified ? .large : systemBaselineCategory)
    }

    /// L'indice EFFETTIVO = base di sistema + offset leva, clampato agli estremi del ladder.
    private var effectiveCategoryIndex: Int {
        min(max(0, resolvedBaselineIndex + textSizeOffsetSteps), Self.categoryLadder.count - 1)
    }

    /// La categoria di dimensione testo EFFETTIVA (sistema + leva).
    private var effectiveContentSizeCategory: UIContentSizeCategory {
        Self.categoryLadder[effectiveCategoryIndex]
    }

    /// La `UITraitCollection` esplicita con cui si calcolano i font in MISURA e in RESA (identica nei
    /// due → misurato == reso).
    private var textSizeTraitCollection: UITraitCollection {
        UITraitCollection(preferredContentSizeCategory: effectiveContentSizeCategory)
    }

    // MARK: - Callback e collaboratori (impostati dal view controller)

    /// Azione di escape (scrub a due dita, § 2.3/§ 2.4): passa al container dell'interfaccia.
    var onEscape: (() -> Void)?

    /// Notifica del cambio di posizione di lettura (§ 2.5): indice 0-based dell'elemento a fuoco.
    var onReadingPositionChanged: ((Int) -> Void)?

    /// Notifica che l'impaginazione (qui: gli stacchi di pagina) è stata ricalcolata.
    var onPaginationChanged: (() -> Void)?

    /// Paging GUIDATO DALL'UTENTE (scroll manuale): indice del primo elemento visibile raggiunto.
    var onUserScroll: ((Int) -> Void)?

    /// Lo scorrimento di chi legge si è fermato (dito, spazio, tocco in cima allo schermo): indice del primo elemento sullo schermo, e se ce
    /// l'ha portato di sicuro la persona (il dito, un tasto, un salto) e non può essere stato il sistema.
    var onReadingPointReached: ((_ index: Int, _ byThePerson: Bool) -> Void)?

    /// Con VoiceOver, un comando della persona l'ha portata al primo elemento del libro: non è VoiceOver che torna all'inizio da sé.
    var onJumpToTheBeginning: (() -> Void)?

    /// Fornitore della pagina del file originale per id-segmento (= `sourcePage` del controller). Guida
    /// gli stacchi visivi di pagina (Opzione A). `nil` → nessuno stacco (test / documenti senza pagine).
    var pageProvider: ((String) -> Int?)?

    /// Player dei segnali acustici (seam per i test). Earcon-nota e earcon-bibliografia al fuoco.
    var signalPlayer: SignalPlaying = SignalPlayer.shared

    /// Il coordinatore degli strumenti (§ 5 / § 6). `nil` → nessuna azione (test). `weak`.
    weak var elementCoordinator: ReadingElementCoordinator?

    // MARK: - Init

    override init(frame: CGRect) {
        let layout = UICollectionViewFlowLayout()
        layout.scrollDirection = .vertical
        layout.minimumLineSpacing = 0
        layout.minimumInteritemSpacing = 0
        // NIENTE `estimatedItemSize`/self-sizing a runtime: l'altezza di ogni cella è MISURATA una
        // volta e servita da `sizeForItemAt` (cache delle altezze). Così l'offset di scroll è esatto
        // su decine di migliaia di elementi — il salto lontano atterra pronto e il primo scroll è
        // fluido — senza auto-dimensionare cella per cella mentre si scorre (che causava tentennamento
        // sul salto lungo e scatti al primo scroll dei giganti).
        collectionView = UICollectionView(frame: frame, collectionViewLayout: layout)
        super.init(frame: frame)
        setUp()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) non supportato: ContinuousReadingView è costruita in codice.")
    }

    deinit {
        if let token = contentSizeObserver {
            NotificationCenter.default.removeObserver(token)
        }
    }

    private func setUp() {
        backgroundColor = .systemBackground

        // Base della leva dimensione = dimensione di sistema corrente (Dynamic Type). L'offset parte a 0
        // (nessuno scostamento) finché l'utente non muove la leva o il documento applica quello salvato.
        systemBaselineCategory = UIApplication.shared.preferredContentSizeCategory

        // Etichetta di misura riusata, configurata come la `textLabel` della cella. Dimensione pilotata
        // esplicitamente (font impostato a ogni misura con `compatibleWith`), non auto-adeguata.
        sizingLabel.numberOfLines = 0
        sizingLabel.lineBreakMode = .byWordWrapping
        sizingLabel.adjustsFontForContentSizeCategory = false

        collectionView.backgroundColor = .systemBackground
        // §2.2 (swipe orizzontale mai ostacolato): l'indicatore di scorrimento verticale è una barra
        // laterale puramente visiva che, dopo una cella molto alta (note lunghe dei testi normativi),
        // VoiceOver aggancia come elemento ADJUSTABLE, intrappolando lo swipe (il gesto diventa
        // micro-scorrimento invece di avanzamento elemento-per-elemento). Disattivarlo lo toglie
        // dall'albero di accessibilità senza costo: non ha valore per VoiceOver. Emerso al gate AKN.
        collectionView.showsVerticalScrollIndicator = false
        collectionView.showsHorizontalScrollIndicator = false
        collectionView.contentInsetAdjustmentBehavior = .always
        collectionView.dataSource = self
        collectionView.delegate = self
        collectionView.register(SegmentCell.self, forCellWithReuseIdentifier: SegmentCell.reuseId)
        collectionView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(collectionView)
        NSLayoutConstraint.activate([
            collectionView.topAnchor.constraint(equalTo: topAnchor),
            collectionView.leadingAnchor.constraint(equalTo: leadingAnchor),
            collectionView.trailingAnchor.constraint(equalTo: trailingAnchor),
            collectionView.bottomAnchor.constraint(equalTo: bottomAnchor),
        ])

        // Long press (§ 5.7, accesso non-VoiceOver): individua la cella sotto il dito. Fermo 0.5s;
        // ogni swipe lo fa fallire e lo scroll vince. Nessun ritardo su tap/swipe.
        let longPress = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress(_:)))
        longPress.minimumPressDuration = 0.5
        longPress.delaysTouchesBegan = false
        longPress.delaysTouchesEnded = false
        collectionView.addGestureRecognizer(longPress)
        longPressRecognizer = longPress

        // Cambio di Dynamic Type di SISTEMA → aggiorna la base della leva e RI-MISURA COMPLETAMENTE
        // conservando la posizione (Fase 0: sanamento dell'incoerenza latente). Prima qui si faceva
        // SOLO `reconfigureVisibleCells()`, che riconfigurava le celle visibili col nuovo font ma NON
        // azzerava la cache delle altezze: le altezze fuori schermo restavano quelle vecchie → clip/gap
        // al ritorno. Ora si riusa lo stesso percorso del cambio-larghezza (reset cache + invalidate).
        contentSizeObserver = NotificationCenter.default.addObserver(
            forName: UIContentSizeCategory.didChangeNotification, object: nil, queue: .main
        ) { [weak self] note in
            guard let self else { return }
            let newCategory = (note.userInfo?[UIContentSizeCategory.newValueUserInfoKey]
                as? UIContentSizeCategory) ?? UIApplication.shared.preferredContentSizeCategory
            self.systemBaselineCategory = newCategory
            self.remeasurePreservingPosition()
        }
    }

    // MARK: - Escape (§ 2.3/§ 2.4)

    override func accessibilityPerformEscape() -> Bool {
        guard let onEscape else { return false }
        onEscape()
        return true
    }

    // MARK: - Rendering (API pubblica della view)

    /// Renderizza un layout di ScaboCore (le pagine logiche di `PaginatedContent` sono chunk
    /// geometry-agnostic: si appiattiscono; la vera nozione di pagina qui è quella del file originale).
    func render(_ content: PaginatedContent) {
        render(content.pages.flatMap { $0.segments })
    }

    /// Renderizza una sequenza piatta di segmenti in ordine di lettura.
    func render(_ segments: [ContentSegment]) {
        self.segments = segments
        idToIndex = [:]
        for (i, s) in segments.enumerated() where idToIndex[s.id] == nil { idToIndex[s.id] = i }
        lastFocusedIndex = nil
        guidedIndex = nil
        placeToKeep = nil
        cursorToKeep = nil
        lastFocusedRole = nil
        // Le fermate della ricerca sono indici del flusso di prima: il controller le reimposta se il flusso è lo stesso.
        searchResult = nil
        searchHighlighter = nil
        recomputePageStarts()
        // Il parlato del flusso (titoli, risorse visive, legami nota ↔ richiamo) PRIMA dei rotori, che lo percorrono.
        speech = ReadingSpeechModel(segments: segments, noteJumpOptions: noteJumpOptions)
        rebuildHeadingIndexAndRotors()
        contentLanguage = DocumentLanguage.code(for: segments)
        paragraphLanguages = [:]
        resetHeightCache()  // nuovo contenuto → nuove altezze da misurare
        collectionView.reloadData()
        onPaginationChanged?()
    }

    /// Ricostruisce gli indici di inizio-pagina-originale dalla `pageProvider` (Opzione A).
    private func recomputePageStarts() {
        guard let pageProvider, !segments.isEmpty else {
            pageStartElementIndices = segments.isEmpty ? [] : [0]
            return
        }
        var starts: [Int] = []
        var prev: Int? = nil
        for (i, s) in segments.enumerated() {
            let page = pageProvider(s.id)
            if i == 0 || page != prev { starts.append(i) }
            prev = page
        }
        pageStartElementIndices = starts.isEmpty ? [0] : starts
    }

    // MARK: - Posizione di lettura / fuoco

    /// L'indice dell'ultimo elemento messo a fuoco (o preimpostato), o `nil`.
    var currentReadingElementIndex: Int? { lastFocusedIndex }

    /// L'elemento accessibile di indice dato, SE la sua cella è materializzata (visibile), altrimenti
    /// `nil`. Per il ripristino del fuoco si usa `goToElement`, che prima scrolla e materializza.
    func element(atIndex index: Int) -> NSObject? {
        guard index >= 0, index < segments.count else { return nil }
        return collectionView.cellForItem(at: IndexPath(item: index, section: 0))
    }

    /// L'ultima cella di testo messa a fuoco, se ancora materializzata. Nel modello riciclante il
    /// ripristino del fuoco passa da `goToElement(atIndex:)` (per indice), non da questo riferimento.
    var lastFocusedTextElement: NSObject? {
        guard let i = lastFocusedIndex else { return nil }
        return collectionView.cellForItem(at: IndexPath(item: i, section: 0))
    }

    /// L'id del segmento di indice dato (per mappare la posizione alla pagina del file originale).
    func segmentId(atIndex index: Int) -> String? {
        guard index >= 0, index < segments.count else { return nil }
        return segments[index].id
    }

    /// Preimposta la posizione di lettura SENZA spostare il fuoco (registra l'indice).
    func presetReadingPosition(toIndex index: Int) {
        guard index > 0, index < segments.count else { return }
        lastFocusedIndex = index
        updateReadingGuide()
    }

    /// Un rotore ha portato a `index`: è un comando della persona, anche quando porta al primo elemento (il titolo del libro).
    private func rotorArrived(at index: Int) {
        presetReadingPosition(toIndex: index)
        if index == 0, VoiceOver.isRunning { onJumpToTheBeginning?() }
    }

    /// Come sopra, e la prima volta che si dispone la vista comincia da lì, col passo in cima: per chi lo chiede prima che si veda, quando
    /// un salto non avrebbe ancora una misura su cui contare.
    func startReading(atIndex index: Int) {
        guard index > 0, index < segments.count else { return }
        presetReadingPosition(toIndex: index)
        placeToKeep = (index, 0)
        setNeedsLayout()
    }

    // MARK: Che cosa si vede, e da dove si riparte
    //
    // Con VoiceOver il punto è il suo cursore, e qui ogni regola è quella di sempre. Senza, il punto è ciò che si vede: l'elemento
    // dell'ultimo salto (o quello a cui il libro si è riaperto), e dalla prima scorsa il primo sullo schermo.

    /// Il primo elemento di cui si vede il testo. Decide la cornice, non `indexPathsForVisibleItems` da sola: nell'app che gira UIKit ci
    /// tiene per un po' anche le celle già uscite dallo schermo, e il «primo visibile» restava indietro di pagine. Chi scorreva col dito
    /// vedeva in alto un numero di pagina vecchio, ritrovava il libro più indietro di dove l'aveva lasciato, e cambiando la dimensione del
    /// testo tornava indietro (giro «verifiche e rifiniture», 22 dicembre 2026).
    private var firstElementOnScreen: Int? {
        let visible = collectionView.indexPathsForVisibleItems.map(\.item)
        return (VoiceOver.isRunning ? visible : visible.filter(isTextOnScreen)).min()
    }

    /// Vero dalla prima scorsa dopo l'ultimo salto: l'elemento del salto non è più il punto, anche se se ne vede ancora una riga. Si spegne da
    /// solo quando cambia l'elemento in lettura (`lastFocusedIndex`).
    private var scrolledSinceJump = false { didSet { if scrolledSinceJump { placeBeyondTheEnd = nil } } }

    /// Quando la persona ha toccato la cima dello schermo per tornare all'inizio, finché il testo non ci arriva.
    private var askedForTheTopAt: TimeInterval?

    /// Vero se si vede il testo dell'elemento: il solo margine non conta.
    func isTextOnScreen(_ index: Int) -> Bool {
        guard collectionView.bounds.height > 0, let frame = collectionView.collectionViewLayout
            .layoutAttributesForItem(at: IndexPath(item: index, section: 0))?.frame else { return false }
        return frame.insetBy(dx: 0, dy: SegmentCell.verticalPadding).intersects(collectionView.bounds)
    }

    /// Dopo un'interruzione (una telefonata, un'altra app, la finestra della ricerca) il punto di prima va rimesso: con VoiceOver sempre,
    /// perché al ritorno manda il fuoco all'inizio; senza, solo se non si è più lì. Rimetterlo comunque spostava il testo a chi legge con gli
    /// occhi.
    func mustReturn(toElement index: Int) -> Bool { VoiceOver.isRunning || !isTextOnScreen(index) }

    /// Il punto da ritrovare dopo: con VoiceOver il suo cursore, senza ciò che si vede.
    var elementToReturnTo: Int? { VoiceOver.isRunning ? lastFocusedIndex : orientationElementIndex }

    /// L'elemento dell'ultimo salto finché da lì non si è scorso, poi `nil`: il punto è ciò che si vede.
    var placeOfLastJump: Int? { scrolledSinceJump ? nil : lastFocusedIndex }

    /// L'elemento in lettura, finché vale: con VoiceOver sempre (il suo cursore c'è sempre, anche mentre la pagina scorre per raggiungere
    /// l'elemento dopo); senza, finché se ne vede il testo, perché chi scorre col dito lo lascia indietro.
    private var elementInReading: Int? {
        guard let i = lastFocusedIndex, i < segments.count, VoiceOver.isRunning || isTextOnScreen(i) else { return nil }
        return i
    }

    /// Il passo che si legge con gli occhi, da ritrovare quando la colonna cambia larghezza: il primo elemento di cui si vede il testo, e
    /// quanta parte della sua altezza è già passata sopra il bordo (da 0 a 1). Un salto o un testo nuovo lo buttano.
    private var placeToKeep: (index: Int, passed: CGFloat)?

    /// Dalle altezze misurate, non dalla disposizione: mentre la larghezza cambia, sull'iPhone la disposizione dà cornici vuote.
    private var placeOnScreen: (index: Int, passed: CGFloat)? {
        let edge = collectionView.bounds.minY + collectionView.adjustedContentInset.top
        var top: CGFloat = 0
        for (index, height) in heightCache.enumerated() {
            guard height > 0 else { return nil }   // non ancora misurate: non si è ancora visto niente
            if top + height - SegmentCell.verticalPadding > edge { return (index, max(0, (edge - top) / height)) }
            top += height
        }
        return nil
    }

    private func bringBack(_ place: (index: Int, passed: CGFloat)) {
        let heights = segments.indices.map(measuredHeight(at:)), insets = collectionView.adjustedContentInset
        let y = heights[..<place.index].reduce(0, +) + place.passed * heights[place.index] - insets.top
        let last = heights.reduce(0, +) + insets.bottom - collectionView.bounds.height
        collectionView.setContentOffset(CGPoint(x: -insets.left, y: max(-insets.top, min(last, y))), animated: false)
        placeBeyondTheEnd = y > last && !VoiceOver.isRunning ? place : nil
    }

    /// Il passo che non è potuto tornare in cima, perché con la larghezza nuova il testo finisce prima (le ultime righe del libro): finché non
    /// si scorre, la larghezza dopo riparte da lui. Ripartendo da ciò che si vedeva, girando l'iPhone in verticale e ritorno ci si trovava
    /// fino a una schermata più indietro (23 dicembre 2026).
    private var placeBeyondTheEnd: (index: Int, passed: CGFloat)?

    /// Il passo di chi legge con gli occhi: quello che non è potuto tornare in cima, finché non si scorre, se no il primo sullo schermo. Prima
    /// contava sempre il primo sullo schermo: alle ultime righe, lasciando l'app in verticale si salvava un punto più indietro, e cambiando la
    /// dimensione del testo si tornava indietro anche rigirando l'iPhone (28 dicembre 2026).
    private var passageOnScreen: Int? { (VoiceOver.isRunning ? nil : placeBeyondTheEnd?.index) ?? firstElementOnScreen }

    /// `placeOnScreen` appena prima che la vista si ridisponga: vicino alla fine del libro, quando la collezione cresce in altezza, il sistema
    /// la fa scorrere indietro da sé, e dopo è tardi per sapere dov'era il passo.
    private var placeBeforeLayout: (index: Int, passed: CGFloat)?
    private var laidOutSize: CGSize = .zero

    // MARK: Guida di lettura

    /// Come la guida di lettura rende un elemento: com'è di solito, quello in lettura (evidenziato), o uno degli altri (attenuato).
    enum ReadingGuideMark { case none, current, other }

    /// L'elemento che la guida evidenzia adesso: quello in lettura, finché vale (`elementInReading`). `nil` = niente si evidenzia e niente
    /// si attenua. È la regola del Mac (`VistaLettura.attenua`): chi legge con gli occhi, senza VoiceOver, all'apertura non ha ancora un
    /// elemento in lettura, e scorrendo col dito lo lascia indietro; lì il testo è pieno. Prima la guida attenuava tutto (giro «verifiche
    /// e rifiniture», 22 dicembre 2026).
    private(set) var guidedIndex: Int?

    private func currentGuidedIndex() -> Int? { readingStyle?.readingGuide == true ? elementInReading : nil }

    /// Da chiamare quando può essere cambiato l'elemento in lettura o ciò che è in vista. Rifà le celle visibili solo se serve, e una per una:
    /// chiederlo alla collezione (`reconfigureItems`) rimette anche lo scorrimento di prima, e a metà d'una rotazione, con iOS 26, si perdeva
    /// il punto (dal paragrafo 40 al 60; giro «verifiche e rifiniture», 23 dicembre 2026).
    private func updateReadingGuide() {
        let now = currentGuidedIndex()
        guard now != guidedIndex else { return }
        guidedIndex = now
        cellVersion += 1
        for path in collectionView.indexPathsForVisibleItems where path.item < segments.count {
            if let cell = collectionView.cellForItem(at: path) as? SegmentCell { configure(cell, at: path.item) }
        }
    }

    private func guideMark(at index: Int) -> ReadingGuideMark {
        guidedIndex.map { $0 == index ? .current : .other } ?? .none
    }

    // MARK: -

    /// Chiamata dalla cella al fuoco: aggiorna la posizione e fa scattare gli earcon (§ 10.4/§ 10.5).
    func cellDidBecomeFocused(index: Int, segment: ContentSegment) {
        let previous = lastFocusedIndex
        lastFocusedIndex = index
        // VoiceOver chiama due volte per ogni spostamento: la seconda tiene il verso deciso dalla prima. Indietro è solo il passo
        // all'elemento prima; dopo un salto (rotore, ricerca, nota) si prosegue in avanti.
        let backward = (previous == index && tallElementMove?.index == index) ? tallElementMove?.backward == true : previous == index + 1
        tallElementMove = (index, backward)
        revealTheNextElementBeyondATallOne(index, movingBackward: backward)
        if let r = searchResult, r.settings.rotorIncludesPassages, r.isStop(index) { lastSearchStop = index }
        onReadingPositionChanged?(index)
        // Guida di lettura: sposta l'evidenziazione sul nuovo elemento (attenua gli altri).
        // Solo-visiva, economica (celle visibili), inerte all'ordine di lettura VoiceOver.
        updateReadingGuide()
        // I segnali li sceglie la fonte unica del parlato (ScaboCore, `ReadingSpeech.focusSignals`): l'earcon della nota
        // (taciuto con «note annunciate a voce», § 10.4) e quello d'ingresso nel blocco bibliografico, una volta sola. La
        // vista tiene lo stato del fuoco e il riproduttore.
        for signal in ReadingSpeech.focusSignals(
            for: segment, previousFocusedRole: lastFocusedRole, noteSpokenLabels: readingStyle?.noteSpokenLabels == true) {
            signalPlayer.play(signal)
        }
        lastFocusedRole = segment.role
    }

    /// Un elemento più alto della zona visibile, con VoiceOver (giro «la guida, chiusura e test esterno», 19 dicembre 2026). La collezione
    /// crea solo le celle che toccano la zona visibile, e VoiceOver si sposta solo fra le celle che esistono, senza chiedere all'app di
    /// scorrere (misurato con VoiceOver vero nel simulatore: nessuna richiesta di scorrimento). Un paragrafo più alto dello schermo (il testo
    /// molto grande sull'iPhone) occupa da solo tutta la zona, la cella dopo non esiste, e «avanti» restava fermo sul paragrafo, anche senza
    /// la guida. Quando il cursore si posa su un elemento così, la vista scorre fino a mostrare l'inizio dell'elemento dopo, nel verso della
    /// lettura: avanti, la fine del paragrafo e l'inizio di quello dopo; indietro, l'inizio del paragrafo e la fine di quello prima.
    /// VoiceOver legge comunque tutto il paragrafo. Limite (misurato; resta una violazione del § 2.2, da pesare col maintainer): cambiando
    /// verso proprio su un paragrafo così (avanti e subito indietro) manca la cella del paragrafo opposto, VoiceOver dà il suono di bordo e
    /// non avvisa l'app; si esce con un passo nel verso di prima e due nell'altro. Mostrare i due vicini insieme non si può (il paragrafo è
    /// più alto dello schermo). Provato e misurato con VoiceOver vero nel simulatore (seconda revisione del giro, 19 dicembre 2026), per un
    /// giro dedicato: una disposizione che restituisce anche gli attributi dei vicini (le loro celle non entrano nell'albero
    /// d'accessibilità); un elemento muto per il vicino accanto alla collezione, nel contenitore del testo (VoiceOver non esce dalla prima
    /// cella di una collezione che può ancora scorrere: suono di bordo); `accessibilityElements` della collezione (UIKit non lo chiede); i
    /// metodi del contenitore (`accessibilityElementCount` e gli altri: VoiceOver li usa e arriva all'elemento muto, ma un elenco che
    /// cambia mentre la vista scorre gli fa perdere il filo, e «avanti» salta e torna indietro); `accessibilityScroll` della collezione
    /// (VoiceOver non lo chiama). Una cura che regga va pensata da capo, con un elenco stabile.
    private func revealTheNextElementBeyondATallOne(_ index: Int, movingBackward: Bool) {
        guard VoiceOver.isRunning else { return }
        let neighbor = movingBackward ? index - 1 : index + 1
        guard neighbor >= 0, neighbor < segments.count else { return }
        let top = collectionView.adjustedContentInset.top
        let visibleHeight = collectionView.bounds.height - top - collectionView.adjustedContentInset.bottom
        guard visibleHeight > 0, measuredHeight(at: index) > visibleHeight - Self.neighborReveal else { return }
        // Dopo lo scorrimento con cui VoiceOver porta in vista l'elemento: poi si mostra il vicino.
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
            guard let self, self.lastFocusedIndex == index,
                  let element = self.collectionView.collectionViewLayout.layoutAttributesForItem(at: IndexPath(item: index, section: 0))
            else { return }
            let y = movingBackward ? element.frame.minY - Self.neighborReveal
                                   : element.frame.maxY + Self.neighborReveal - visibleHeight
            let maxOffset = max(-top, self.collectionView.contentSize.height + self.collectionView.adjustedContentInset.bottom
                                      - self.collectionView.bounds.height)
            self.collectionView.setContentOffset(CGPoint(x: self.collectionView.contentOffset.x, y: min(max(y - top, -top), maxOffset)),
                                                 animated: false)
        }
    }
    /// Quanto si mostra dell'elemento vicino.
    private static let neighborReveal: CGFloat = 60
    /// L'ultimo elemento a fuoco e il verso con cui ci si è arrivati.
    private var tallElementMove: (index: Int, backward: Bool)?

    /// Porta in vista (scroll VISIVO) l'elemento SENZA spostare il fuoco: sincronizzazione del follower
    /// nello split (§ 11.4). Ricorda anche la posizione. Senza VoiceOver è un salto come gli altri. `byThePerson`: l'altra metà ce l'ha portata
    /// la persona. Se no può essere VoiceOver che, accendendosi, riporta l'altra all'inizio, e questa ricorda ancora dov'era. Prima non lo si
    /// distingueva, e chi riportava all'inizio i due libri col dito trovava il secondo al vecchio punto (28 dicembre 2026).
    func revealElement(atIndex index: Int, byThePerson: Bool = false) {
        guard index >= 0, index < segments.count else { return }
        guard VoiceOver.isRunning else { return goToElement(atIndex: index, focus: false, byThePerson: byThePerson) }
        placeToKeep = nil
        cursorToKeep = nil
        collectionView.scrollToItem(at: IndexPath(item: index, section: 0), at: .top, animated: false)
        lastFocusedIndex = index   // anche lo zero: portata all'inizio, la metà che segue ricordava ancora il punto di prima
        updateReadingGuide()
    }

    /// Porta la reading view all'elemento `index` col meccanismo SANO: SCROLL visivo (onora la
    /// posizione anche a VoiceOver spento) e, se `focus` e VoiceOver è attivo, vi posta il fuoco su una
    /// cella CONCRETA (materializzata dallo scroll). È il pattern validato nel prototipo Fase 0.
    /// Un salto è anche un punto da ricordare: con VoiceOver lo dice il fuoco che arriva, senza lo si dice qui. `moved` falso quando nessuno
    /// si è mosso: il libro si riapre dov'era, o cambia Layout.
    func goToElement(atIndex index: Int, focus: Bool, moved: Bool = true, byThePerson: Bool = true) {
        guard index >= 0, index < segments.count else { return }
        placeToKeep = nil
        cursorToKeep = nil
        let ip = IndexPath(item: index, section: 0)
        collectionView.scrollToItem(at: ip, at: .top, animated: false)
        collectionView.layoutIfNeeded()
        // Un salto è una posizione di lettura vera, anche il primo elemento (`presetReadingPosition` salta lo 0: senza
        // VoiceOver, dopo un salto al primo elemento ⌘G ripartiva dalla posizione di prima).
        lastFocusedIndex = index
        updateReadingGuide()   // l'evidenziazione arriva col salto: il fuoco di VoiceOver, dopo, trova già questo elemento
        if focus, VoiceOver.isRunning {
            let target: Any = collectionView.cellForItem(at: ip) ?? self
            UIAccessibility.post(notification: .screenChanged, argument: target)
        }
        if moved, !VoiceOver.isRunning { onReadingPointReached?(index, byThePerson) }
        if moved, byThePerson, index == 0, VoiceOver.isRunning { onJumpToTheBeginning?() }
    }

    /// Risolve l'ancora di un segnalibro (§ 5.6): id esatto, poi id-nodo base (senza `#k`), infine il
    /// fallback clampato (§ 2.5).
    func indexOfSegment(anchorId: String, hint: Int) -> Int {
        if let i = idToIndex[anchorId] { return i }
        let base = Self.baseNodeId(anchorId)
        if let i = segments.firstIndex(where: { Self.baseNodeId($0.id) == base }) { return i }
        return min(max(0, hint), max(0, segments.count - 1))
    }

    /// L'id-nodo base di un id-segmento (toglie il suffisso di granularità `#k`).
    static func baseNodeId(_ segmentId: String) -> String {
        segmentId.split(separator: "#", maxSplits: 1, omittingEmptySubsequences: false)
            .first.map(String.init) ?? segmentId
    }

    // MARK: - Azioni sull'elemento (§ 5 / § 6)
    //
    // QUALI azioni ha un elemento, in quale ordine e con quale NOME, lo decide la fonte unica del parlato (`speech`,
    // ScaboCore `ReadingSpeechModel.actions`, condivisa col Mac). Qui la vista costruisce soltanto i GESTORI: i salti con
    // scorrimento e fuoco VoiceOver sulla cella materializzata (`goToElement`), i segnalibri e gli strumenti col
    // coordinatore. Nessun legame nota ↔ richiamo riscontrato → nessuna azione di salto (un salto sbagliato è peggio di
    // nessun salto).

    /// Le azioni dell'elemento all'indice dato, nell'ordine in cui VoiceOver le offre: risorsa visiva (§ 7.9), salti nota ↔
    /// richiamo (§ 7.12), segnalibro (§ 5.1), «Strumenti elemento» a VoiceOver spento. `sourceRect` (nel sistema della
    /// reading view) serve al popover di «Estrai come immagine»; `toolsSourcePoint` al menù degli strumenti.
    func customActions(
        forIndex index: Int, segment: ContentSegment, sourceRect: CGRect, toolsSourcePoint: CGPoint
    ) -> [UIAccessibilityCustomAction] {
        let coordinator = elementCoordinator
        let bookmark = coordinator?.existingBookmark(forSegmentId: segment.id)
        let state: ReadingBookmarkState = coordinator == nil ? .unavailable : (bookmark == nil ? .absent : .present)
        let settings = ReadingSpeechSettings(voiceOverRunning: VoiceOver.isRunning)
        return speech.actions(forIndex: index, bookmark: state, settings: settings).map {
            uiAction($0, index: index, segment: segment, coordinator: coordinator, bookmark: bookmark,
                     sourceRect: sourceRect, toolsSourcePoint: toolsSourcePoint)
        }
    }

    /// Le azioni di salto nota ↔ testo (§ 7.12) per l'elemento di indice dato: sulla nota «Vai al testo del richiamo»; sul
    /// blocco che richiama note «Vai alla nota N» (una per nota).
    func noteJumpActions(forIndex index: Int) -> [UIAccessibilityCustomAction] {
        speech.noteJumpActions(forIndex: index).map {
            uiAction($0, index: index, segment: nil, coordinator: nil, bookmark: nil, sourceRect: .zero, toolsSourcePoint: .zero)
        }
    }

    /// Salto fra nota e richiamo DA TASTIERA (WCAG 2.1.1; giro «accessibilità e completamento», 2026-10-18): sull'elemento
    /// in lettura fa ciò che fanno le azioni VoiceOver «Vai al testo del richiamo» (sulla nota) e «Vai alla nota N» (sul
    /// testo che richiama, la prima delle sue note). Falso se l'elemento non è né una nota legata né un testo che richiama.
    @discardableResult
    func jumpBetweenNoteAndCall() -> Bool {
        // Il bersaglio lo dà la fonte unica del parlato (lo stesso delle azioni «Vai al testo del richiamo» / «Vai alla nota»).
        let from = currentOrTopIndex
        guard let target = speech.noteCallJumpTarget(from: from) else { return false }
        goToElement(atIndex: target, focus: true)
        // La guida (decisione 47) conta i salti dalla nota al richiamo (Comando J da una nota).
        let isFromNote = from >= 0 && from < segments.count && ["NOTE", "NOTE_CONTINUATION"].contains(segments[from].role)
        NotificationCenter.default.post(name: isFromNote ? GuideAppEvents.noteToCallJump : GuideAppEvents.callToNoteJump, object: self,
                                        userInfo: ["indice": target])
        return true
    }

    /// Le azioni della RISORSA VISIVA per l'elemento di indice dato (§ 7.9 e decisione 56, `docs/RISORSE_VISIVE.md`): «Leggi la
    /// tabella» o «Leggi le scritte» se il suo testo è uscito dal flusso; «Estrai come immagine» sempre; «Salta la risorsa» solo se il
    /// suo testo è rimasto nel flusso, subito dopo.
    func visualResourceActions(forIndex index: Int, sourceRect: CGRect) -> [UIAccessibilityCustomAction] {
        speech.visualResourceActions(forIndex: index).map {
            uiAction($0, index: index, segment: nil, coordinator: nil, bookmark: nil, sourceRect: sourceRect,
                     toolsSourcePoint: .zero)
        }
    }

    /// L'elemento subito dopo il testo della risorsa all'indice dato (il bersaglio di «Salta la risorsa»).
    func indexAfterVisualResource(at index: Int) -> Int { speech.indexAfterVisualResource(at: index) }

    /// Le azioni-segnalibro VoiceOver per il segmento a fuoco (§ 5.1), `nil` senza coordinatore.
    func bookmarkActions(forSegment segment: ContentSegment, orderIndex: Int) -> [UIAccessibilityCustomAction]? {
        guard let coordinator = elementCoordinator else { return nil }
        let bookmark = coordinator.existingBookmark(forSegmentId: segment.id)
        return ReadingSpeechModel.bookmarkActions(bookmark == nil ? .absent : .present).map {
            uiAction($0, index: orderIndex, segment: segment, coordinator: coordinator, bookmark: bookmark,
                     sourceRect: .zero, toolsSourcePoint: .zero)
        }
    }

    /// Il gestore UIKit di un'azione del parlato. Il nome viene dal modulo; qui solo ciò che l'azione FA.
    private func uiAction(
        _ action: ReadingAction, index: Int, segment: ContentSegment?, coordinator: ReadingElementCoordinator?,
        bookmark: Bookmark?, sourceRect: CGRect, toolsSourcePoint: CGPoint
    ) -> UIAccessibilityCustomAction {
        switch action {
        case .readVisualResource:
            let resource = index >= 0 && index < segments.count ? segments[index] : nil
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                guard let self, let resource, let payload = resource.visualResource, let coordinator = self.elementCoordinator else { return false }
                coordinator.readVisualResource(payload, segmentId: resource.id, orderIndex: index, label: resource.text)
                return true
            }
        case .extractVisualResource:
            let inRange = index >= 0 && index < segments.count
            let payload = inRange ? segments[index].visualResource : nil
            let label = inRange ? segments[index].text : ""
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                guard let payload else { return false }
                self?.elementCoordinator?.extractVisualResource(payload, label: label, sourceRect: sourceRect)
                return self?.elementCoordinator != nil
            }
        case .skipVisualResource:
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                guard let self else { return false }
                // Il bersaglio si calcola al gesto, sul flusso di quel momento.
                self.goToElement(atIndex: self.speech.indexAfterVisualResource(at: index), focus: true)
                return true
            }
        case .skipBibliography(let target):
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                self?.goToElement(atIndex: target, focus: true)
                return self != nil
            }
        case .goToCall(let target):
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                self?.goToElement(atIndex: target, focus: true)
                // La guida (decisione 47): il salto, e la frase su cui arriva.
                NotificationCenter.default.post(name: GuideAppEvents.noteToCallJump, object: self, userInfo: ["indice": target])
                return true
            }
        case .goToNote(let target, _):
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                self?.goToElement(atIndex: target, focus: true)
                NotificationCenter.default.post(name: GuideAppEvents.callToNoteJump, object: self)
                return true
            }
        case .addBookmark:
            return UIAccessibilityCustomAction(name: action.name) { [weak coordinator] _ in
                if let segment {
                    coordinator?.addBookmark(segmentId: segment.id, orderIndex: index, segmentText: segment.text)
                }
                return true
            }
        case .editBookmark:
            return UIAccessibilityCustomAction(name: action.name) { [weak coordinator] _ in
                if let bookmark { coordinator?.editBookmark(bookmark) }
                return true
            }
        case .removeBookmark:
            return UIAccessibilityCustomAction(name: action.name) { [weak coordinator] _ in
                if let bookmark { coordinator?.removeBookmark(bookmark) }
                return true
            }
        case .elementTools:
            return UIAccessibilityCustomAction(name: action.name) { [weak self] _ in
                self?.openElementMenu(forSegmentAt: index, sourcePoint: toolsSourcePoint)
                return true
            }
        }
    }

    /// Apre il menù d'azione dei vedenti (§ 5 + § 6) per il segmento all'indice dato: instrada al
    /// coordinatore, che costruisce le voci di segnalibro e sottolineatura secondo lo stato.
    func openElementMenu(forSegmentAt index: Int, sourcePoint: CGPoint) {
        guard index >= 0, index < segments.count else { return }
        let segment = segments[index]
        elementCoordinator?.presentElementMenu(
            segmentId: segment.id, orderIndex: index,
            segmentText: segment.text, sourcePoint: sourcePoint)
    }

    /// Long press (accesso non-VoiceOver): individua la cella sotto il dito e apre il menù d'azione.
    @objc private func handleLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard gesture.state == .began else { return }
        guard !VoiceOver.isRunning else { return }
        guard elementCoordinator != nil else { return }
        let point = gesture.location(in: collectionView)
        guard let ip = collectionView.indexPathForItem(at: point) else { return }
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        openElementMenu(forSegmentAt: ip.item, sourcePoint: gesture.location(in: self))
    }

    // MARK: - Navigazione per lo split (§ 11.4 / § 11.5)

    /// Numero di elementi (segmenti) resi.
    var elementCount: Int { segments.count }

    /// I segmenti CORRENTEMENTE resi, in ordine (per la finestra di selezione underline § 6.2).
    var currentSegments: [ContentSegment] { segments }

    /// Numero di segmenti resi (per i test, sostituisce l'introspezione su `segmentLabels`).
    var renderedSegmentCount: Int { segments.count }

    /// Il primo elemento (indice) della "pagina" indicata (nel verticale = pagina del file originale).
    func firstElementIndex(ofVisualPage page: Int) -> Int? {
        guard page >= 0, page < pageStartElementIndices.count else { return nil }
        return pageStartElementIndices[page]
    }

    /// L'unità strutturale (0-based) dell'elemento: il numero di intestazioni fino a quell'elemento.
    func structuralUnitIndex(ofElementAt index: Int) -> Int {
        guard index >= 0, index < segments.count else { return 0 }
        var unit = 0
        for i in 0...index where ReadingSpeech.isHeadingRole(segments[i].role) { unit += 1 }
        return max(0, unit)
    }

    /// Quante unità strutturali: ciò che sta prima del primo titolo (l'unità 0) e una per titolo. Prima l'unità 0 non si contava, e «Segui
    /// livello» si fermava al penultimo titolo; in un libro con un titolo solo tornava sempre all'inizio (23 dicembre 2026).
    var structuralUnitCount: Int {
        1 + segments.reduce(0) { $0 + (ReadingSpeech.isHeadingRole($1.role) ? 1 : 0) }
    }

    /// Il primo elemento (indice) dell'unità strutturale indicata (l'intestazione che la apre).
    func firstElementIndex(ofUnit unit: Int) -> Int? {
        guard !segments.isEmpty else { return nil }
        if unit <= 0 { return 0 }
        var seen = 0
        for (i, s) in segments.enumerated() where ReadingSpeech.isHeadingRole(s.role) {
            seen += 1
            if seen == unit { return i }
        }
        return segments.count - 1
    }

    // MARK: - Navigazione per intestazioni (rotore Intestazioni + per livello, § 2.4 — meccanica NATIVA)
    //
    // Si replica il comportamento nativo di VoiceOver esponendo i tipi di rotore DI SISTEMA `.heading`
    // (tutte le intestazioni, in sequenza) e `.headingLevelN` (salto tra intestazioni dello STESSO
    // livello). Entrambi poggiano sulla STESSA informazione — il livello di ciascun titolo — letto dal
    // ruolo già prodotto dalla classificazione (non ridefinito qui). L'`itemSearchBlock` calcola il
    // bersaglio dal `headingIndex` (che copre ANCHE i titoli fuori finestra), poi scorre e materializza
    // la sola cella bersaglio (Fase 0): nessun titolo fuori finestra è un elemento di accessibilità vivo.

    private static func systemRotorType(forLevel level: Int?) -> UIAccessibilityCustomRotor.SystemRotorType {
        switch level {
        case 1: return .headingLevel1
        case 2: return .headingLevel2
        case 3: return .headingLevel3
        case 4: return .headingLevel4
        case 5: return .headingLevel5
        case 6: return .headingLevel6
        default: return .heading  // nil = rotore Intestazioni (tutti i livelli, in sequenza)
        }
    }

    /// I livelli di intestazione presenti nel documento, in ordine (un rotore per livello solo per i livelli presenti).
    var headingLevelsPresent: [Int] { speech.headingLevelsPresent }

    /// (Re)installa i rotori sul contenitore del testo, nell'ordine e nell'insieme che dice il parlato del flusso
    /// (`ReadingSpeechModel.installedRotors`): «Risultati della ricerca» per primo con una ricerca attiva, Intestazioni
    /// sempre, un rotore per livello presente, Tabelle e Immagini se il documento ne ha. Qui solo la traduzione in rotori
    /// UIKit, con la stessa meccanica per tutti (indice leggero, poi scorrimento e materializzazione della sola cella).
    /// Chiamata a ogni render e a ogni cambio della ricerca.
    private func rebuildHeadingIndexAndRotors() {
        collectionView.accessibilityCustomRotors = speech.installedRotors(searchActive: searchResult != nil).map { rotor in
            switch rotor {
            case .searchResults: return searchRotor()
            case .headings: return headingRotor(level: nil)
            case .headingLevel(let level): return headingRotor(level: level)
            case .tables: return visualRotor(.table)
            case .images: return visualRotor(.figure)
            }
        }
    }

    // MARK: - Ricerca nel libro (§ 13.3): fermate, valore parlato, evidenza, rotore «Risultati della ricerca»
    //
    // La ricerca (ScaboCore `BookSearchCorpus`) consegna le occorrenze in ordine di lettura; qui servono le FERMATE (gli
    // elementi con almeno un'occorrenza): il rotore e i tasti ⌘G / ⇧⌘G le percorrono con la stessa meccanica dei titoli
    // (indice leggero, poi scorrimento e materializzazione della sola cella bersaglio), il valore parlato dell'elemento
    // dice quali risultati porta, l'evidenza visiva li mostra a chi guarda.

    /// La ricerca attiva, o `nil` (nessuna ricerca, o nessun risultato: niente rotore, valori, evidenze).
    private(set) var searchResult: BookSearchResult?
    /// Gli intervalli (UTF-16 del testo del segmento) da evidenziare, per indice di segmento e testo.
    private var searchHighlighter: ((Int, String) -> [NSRange])?
    /// Con le fermate nell'ordine dei risultati («anche sui passi pertinenti»): l'ultima fermata raggiunta, da cui ripartono il
    /// rotore e Comando G quando chi ascolta è andato avanti dopo un risultato.
    private var lastSearchStop: Int?

    /// Imposta (o toglie, con `nil`) la ricerca attiva: rotore, valori parlati ed evidenze delle celle visibili.
    func setSearchResult(_ result: BookSearchResult?, highlighter: ((Int, String) -> [NSRange])?) {
        // Attiva con almeno una fermata: di serie le occorrenze esatte; con «anche sui passi pertinenti» anche i passi.
        let active = ReadingSpeechModel.activeSearch(result)
        if active != searchResult { lastSearchStop = nil }
        searchResult = active
        searchHighlighter = active == nil ? nil : highlighter
        rebuildHeadingIndexAndRotors()
        reconfigureVisibleCells()
    }

    /// Chiamata PRIMA di ogni passo fra i risultati (rotore, tasti): il controller ricorda dove si leggeva prima del primo.
    var onSearchStop: (() -> Void)?

    /// Il valore parlato dell'elemento che contiene risultati della ricerca attiva («risultato 4 di 12»), o `nil`.
    func searchValue(forIndex index: Int) -> String? { speech.searchValue(forIndex: index, search: searchResult) }

    /// Il valore che l'elemento annuncia (dal parlato del flusso): i risultati della ricerca, o la pagina della risorsa
    /// visiva, o nessuno.
    func elementValue(forIndex index: Int) -> String? { speech.value(forIndex: index, search: searchResult) }

    /// Porta la lettura all'elemento con risultati successivo (`forward`) o precedente a quello in lettura, col fuoco di
    /// VoiceOver. L'indice raggiunto, o `nil` se non ce n'è (oltre l'ultimo o prima del primo) o non c'è una ricerca.
    @discardableResult
    func goToAdjacentSearchResult(forward: Bool) -> Int? {
        guard let r = searchResult else { return nil }
        // Perso di vista l'ultimo risultato (senza VoiceOver) si parte da ciò che si vede: avanti il primo da qui in giù, indietro l'ultimo
        // prima di qui.
        let top = firstElementOnScreen ?? 0
        let current = elementInReading ?? (forward || VoiceOver.isRunning ? top - 1 : top)
        guard let target = r.adjacentStop(from: current, forward: forward, lastStop: lastSearchStop) else { return nil }
        lastSearchStop = target
        onSearchStop?()
        goToElement(atIndex: target, focus: true)
        return target
    }

    /// Il rotore «Risultati della ricerca» (solo con una ricerca attiva): fermate dal risultato, come i titoli.
    private func searchRotor() -> UIAccessibilityCustomRotor {
        UIAccessibilityCustomRotor(name: ReadingSpeech.searchRotorName) { [weak self] predicate in
            guard let self, let r = self.searchResult else { return nil }
            let current: Int
            if let cell = predicate.currentItem.targetElement as? SegmentCell { current = cell.readingIndex }
            else if let idx = self.lastFocusedIndex { current = idx }
            else { current = (self.firstElementOnScreen ?? 0) - 1 }
            guard let t = r.adjacentStop(from: current, forward: predicate.searchDirection == .next,
                                         lastStop: self.lastSearchStop) else { return nil }
            self.lastSearchStop = t
            self.onSearchStop?()
            let ip = IndexPath(item: t, section: 0)
            self.collectionView.scrollToItem(at: ip, at: .top, animated: false)
            self.collectionView.layoutIfNeeded()
            self.rotorArrived(at: t)
            guard let cell = self.collectionView.cellForItem(at: ip) else { return nil }
            return UIAccessibilityCustomRotorItemResult(targetElement: cell, targetRange: nil)
        }
    }

    /// I nomi dei rotori su misura installati (per i test).
    var customRotorNamesForTesting: [String] {
        (collectionView.accessibilityCustomRotors ?? []).filter { $0.systemRotorType == .none }.map { $0.name }
    }

    /// Esegue il rotore «Risultati della ricerca» come farebbe VoiceOver (per i test): l'indice della cella restituita.
    func searchRotorStepForTesting(from current: Int?, forward: Bool) -> Int? {
        guard let rotor = (collectionView.accessibilityCustomRotors ?? []).first(where: { $0.name == ReadingSpeech.searchRotorName })
        else { return nil }
        let predicate = UIAccessibilityCustomRotorSearchPredicate()
        predicate.searchDirection = forward ? .next : .previous
        // Senza elemento corrente, come VoiceOver all'inizio: un bersaglio che non è una cella (vale la posizione ricordata).
        let target: NSObject = current.flatMap { element(atIndex: $0) } ?? self
        predicate.currentItem = UIAccessibilityCustomRotorItemResult(targetElement: target, targetRange: nil)
        let result = rotor.itemSearchBlock(predicate)
        return (result?.targetElement as? SegmentCell)?.readingIndex
    }

    /// Indice leggero degli elementi «risorsa visiva» (indice di lettura, tipo), dal parlato del flusso.
    var visualIndex: [ReadingVisualEntry] { speech.visualIndex }

    private func visualRotor(_ kind: VisualResourceKind) -> UIAccessibilityCustomRotor {
        UIAccessibilityCustomRotor(systemType: kind == .table ? .table : .image) { [weak self] predicate in
            guard let self else { return nil }
            let current: Int
            if let cell = predicate.currentItem.targetElement as? SegmentCell { current = cell.readingIndex }
            else if let idx = self.lastFocusedIndex { current = idx }
            else { current = (self.firstElementOnScreen ?? 0) - 1 }
            guard let t = self.nextVisualIndex(from: current, kind: kind, forward: predicate.searchDirection == .next) else { return nil }
            let ip = IndexPath(item: t, section: 0)
            self.collectionView.scrollToItem(at: ip, at: .top, animated: false)
            self.collectionView.layoutIfNeeded()
            self.rotorArrived(at: t)
            guard let cell = self.collectionView.cellForItem(at: ip) else { return nil }
            return UIAccessibilityCustomRotorItemResult(targetElement: cell, targetRange: nil)
        }
    }

    /// Il valore annunciato sull'elemento «risorsa visiva» all'indice dato (dal parlato del flusso): «pagina N del file
    /// originale» e, se la pagina ha più risorse, quale. `nil` per ogni altro elemento.
    func visualResourceValue(forIndex index: Int) -> String? { speech.visualResourceValue(forIndex: index) }

    /// Indice della risorsa visiva del tipo dato successiva (o precedente) a `current`.
    func nextVisualIndex(from current: Int, kind: VisualResourceKind, forward: Bool) -> Int? {
        speech.nextVisualIndex(from: current, kind: kind, forward: forward)
    }

    private func headingRotor(level: Int?) -> UIAccessibilityCustomRotor {
        UIAccessibilityCustomRotor(systemType: Self.systemRotorType(forLevel: level)) { [weak self] predicate in
            self?.headingSearch(predicate, level: level)
        }
    }

    /// Cuore della navigazione: dato l'elemento a fuoco e la direzione (su/giù del rotore), trova il
    /// titolo successivo/precedente (filtrato per livello se il rotore è per-livello) LEGGENDO il
    /// `headingIndex` — quindi anche titoli lontanissimi fuori finestra — poi scorre e materializza la
    /// cella bersaglio e la restituisce a VoiceOver. Da lì lo swipe elemento-per-elemento prosegue
    /// continuo (la finestra si è ricostruita attorno all'atterraggio).
    private func headingSearch(
        _ predicate: UIAccessibilityCustomRotorSearchPredicate, level: Int?
    ) -> UIAccessibilityCustomRotorItemResult? {
        guard !headingIndex.isEmpty else { return nil }

        // Indice corrente: la cella a fuoco se è nota, altrimenti l'ultima posizione ricordata, altrimenti
        // il primo elemento visibile (o -1 → il primo titolo è "successivo").
        let current: Int
        if let cell = predicate.currentItem.targetElement as? SegmentCell {
            current = cell.readingIndex
        } else if let idx = lastFocusedIndex {
            current = idx
        } else {
            current = (firstElementOnScreen ?? 0) - 1
        }

        let forward = predicate.searchDirection == .next
        guard let t = nextHeadingIndex(from: current, level: level, forward: forward) else {
            return nil  // oltre l'ultimo / prima del primo titolo → fine
        }

        let ip = IndexPath(item: t, section: 0)
        collectionView.scrollToItem(at: ip, at: .top, animated: false)
        collectionView.layoutIfNeeded()
        rotorArrived(at: t)  // ricorda la posizione: lo swipe da qui è continuo
        // Nota: su un salto LONTANO con celle auto-dimensionanti l'offset è stimato e la cella può non
        // essere ancora materializzata (piccolo stagger + eventuale suono di "fine" al primo swipe).
        // È il residuo della rifinitura perf "primo scroll sui giganti" (stima/cache delle altezze),
        // fase successiva dedicata: qui non lo si forza per non aggiungere latenza senza risolverlo.
        guard let cell = collectionView.cellForItem(at: ip) else { return nil }
        return UIAccessibilityCustomRotorItemResult(targetElement: cell, targetRange: nil)
    }

    /// Indice-di-lettura del titolo successivo (`forward`) o precedente rispetto a `current`, filtrato per `level` (nil =
    /// qualsiasi livello): la logica di sequenza del rotore, dal parlato del flusso (titoli anche fuori finestra).
    func nextHeadingIndex(from current: Int, level: Int?, forward: Bool) -> Int? {
        speech.nextHeadingIndex(from: current, level: level, forward: forward)
    }

    // MARK: - Supporto ai comandi da tastiera (accessibilità motoria, WCAG 2.1.1)
    //
    // Alternative NON-gestuali allo scroll a trascinamento e allo swipe VoiceOver. Si AGGIUNGONO:
    // lo swipe elemento-per-elemento di VoiceOver resta intatto (è l'anima dell'app per i ciechi).

    /// Scorre di ~una schermata (lettura da tastiera). Non sposta il fuoco VoiceOver, e con VoiceOver il punto resta il suo cursore (§ 2.5):
    /// prima diventava il primo elemento sullo schermo, e girando l'iPad subito dopo ci finiva anche il cursore (23 dicembre 2026).
    func scrollByViewport(forward: Bool) {
        guard collectionView.bounds.height > 0 else { return }
        let delta = max(40, collectionView.bounds.height * 0.85) * (forward ? 1 : -1)
        let minY = -collectionView.adjustedContentInset.top
        let maxY = max(minY, collectionView.contentSize.height - collectionView.bounds.height
            + collectionView.adjustedContentInset.bottom)
        let y = min(max(minY, collectionView.contentOffset.y + delta), maxY)
        collectionView.setContentOffset(CGPoint(x: collectionView.contentOffset.x, y: y), animated: false)
        guard !VoiceOver.isRunning else { return }
        collectionView.layoutIfNeeded()   // le celle della nuova schermata
        if let top = firstElementOnScreen { presetReadingPosition(toIndex: top) }
        scrolledSinceJump = true   // tornati all'inizio, il punto è l'inizio (`presetReadingPosition` lo salta)
        readingPointReached(byThePerson: true)
    }

    /// Salta all'intestazione successiva/precedente (equivalente da tastiera del rotore Intestazioni).
    /// Ritorna `true` se un titolo è stato trovato e raggiunto.
    @discardableResult
    func goToAdjacentHeading(forward: Bool) -> Bool {
        guard let target = nextHeadingIndex(from: currentOrTopIndex, level: nil, forward: forward) else { return false }
        goToElement(atIndex: target, focus: VoiceOver.isRunning)
        return true
    }

    /// L'indice dell'elemento che ORIENTA l'utente in questo istante — quello di cui l'indicatore
    /// deve dichiarare la pagina.
    ///
    /// Con VoiceOver è il segmento che si sta ascoltando, se la sua cella c'è. Senza, è il punto raggiunto con un salto (segnalibro,
    /// intestazione, ripristino) finché non si scorre. Altrimenti è il PRIMO SULLO SCHERMO, come per chi scorre col dito: lì
    /// il vecchio fuoco è uscito di vista (senza VoiceOver non si muove affatto) e seguirlo terrebbe il contatore congelato
    /// sulla pagina d'apertura.
    var orientationElementIndex: Int? {
        let listening = lastFocusedIndex.flatMap { collectionView.indexPathsForVisibleItems.contains(IndexPath(item: $0, section: 0)) ? $0 : nil }
        let point = VoiceOver.isRunning ? listening : (scrolledSinceJump ? nil : elementInReading)
        return point ?? passageOnScreen ?? lastFocusedIndex
    }

    /// L'elemento da cui partono i comandi da tastiera (titoli, segnalibro, strumenti) e a cui si torna cambiando la dimensione del testo:
    /// con VoiceOver il suo cursore, senza lo stesso che orienta. Senza un documento sullo schermo, l'inizio.
    var currentOrTopIndex: Int { elementToReturnTo ?? firstElementOnScreen ?? 0 }

    /// Testo del segmento all'indice dato (per costruire azioni segnalibro/strumenti da tastiera).
    func segmentText(atIndex index: Int) -> String? {
        guard index >= 0, index < segments.count else { return nil }
        return segments[index].text
    }

    // MARK: - Sottolineature (§ 6) — resa additiva, solo-visiva, RIAPPLICATA al riuso

    /// Mappa id-segmento → intervalli di parole (inclusivi) da sottolineare. Costruita dal view
    /// controller; qui è consumata a ogni configurazione di cella (riuso-sicuro).
    private var underlineRangesBySegmentId: [String: [ClosedRange<Int>]] = [:]

    /// Colore/spessore della sottolineatura (regime UI).
    private static let underlineStyle = NSUnderlineStyle.thick

    /// Imposta gli intervalli e riconfigura le celle visibili (le altre riprenderanno la resa al riuso).
    func setUnderlineRanges(_ map: [String: [ClosedRange<Int>]]) {
        underlineRangesBySegmentId = map
        reconfigureVisibleCells()
    }

    /// Cresce quando cambia ciò che le celle mostrano (guida di lettura, risultati della ricerca, sottolineature, stile): ogni cella ricorda
    /// con quale è stata fatta, e una preparata prima del cambio si riconosce quando compare (`willDisplay`).
    private var cellVersion = 0

    /// Riconfigura le celle attualmente visibili senza ricrearle (riapplica underline / stacchi / font).
    private func reconfigureVisibleCells() {
        cellVersion += 1
        let visible = collectionView.indexPathsForVisibleItems
        guard !visible.isEmpty else { return }
        collectionView.reconfigureItems(at: visible)
    }

    // MARK: - Stile di lettura (accessibilità visiva): applicazione + instradamento

    /// Applica uno stile di lettura risolto. Instrada sul percorso GIUSTO (design § 5.2):
    /// se cambia la GEOMETRIA (spaziatura, cap misura) → percorso ri-misura (reset cache
    /// + posizione conservata, come la leva dimensione); se cambia solo il COLORE
    /// (palette, accenti, guida) → riconfigurazione delle celle visibili (economica). Il
    /// colore di sfondo si applica sempre (economico).
    func applyReadingStyle(_ style: ResolvedReadingStyle) {
        let old = readingStyle
        readingStyle = style
        let bg = UIColor.fromHex(style.colors.background, fallback: .systemBackground)
        backgroundColor = bg
        collectionView.backgroundColor = bg
        guidedIndex = currentGuidedIndex()   // la guida può essersi accesa o spenta: le celle si rifanno comunque
        if Self.geometryChanged(from: old, to: style) {
            remeasurePreservingPosition()
            updateReadingGuide()
        } else {
            reconfigureVisibleCells()
        }
    }

    /// Imposta lo stile INIZIALE senza ri-misura, per l'apertura (prima del primo
    /// `render`): la misura successiva userà già lo stile giusto, senza uno scatto
    /// d'avvio (stesso schema di `setInitialTextSizeOffset`, Fase 0).
    func setInitialReadingStyle(_ style: ResolvedReadingStyle) {
        readingStyle = style
        let bg = UIColor.fromHex(style.colors.background, fallback: .systemBackground)
        backgroundColor = bg
        collectionView.backgroundColor = bg
    }

    /// Lo stile di lettura corrente (per l'app: colori di barra, coerenza chrome).
    var currentReadingStyle: ResolvedReadingStyle? { readingStyle }

    private static func geometryChanged(from a: ResolvedReadingStyle?, to b: ResolvedReadingStyle) -> Bool {
        guard let a else { return true }
        return a.lineHeightMultiple != b.lineHeightMultiple
            || a.paragraphSpacingEm != b.paragraphSpacingEm
            || a.letterSpacingEm != b.letterSpacingEm
            || a.wordSpacingEm != b.wordSpacingEm
            || a.maxContentWidth != b.maxContentWidth
    }

    /// Inset orizzontale effettivo: 20pt di base, più il margine per centrare la colonna
    /// quando il preset cappa la misura (Comfort) e la larghezza la supera (design § 4.3).
    private func horizontalInset(forWidth width: CGFloat) -> CGFloat {
        let base: CGFloat = 20
        guard let maxW = readingStyle?.maxContentWidth, width > CGFloat(maxW) else { return base }
        return base + (width - CGFloat(maxW)) / 2
    }

    /// Costruisce l'`attributedText` di un segmento con l'attributo `.underlineStyle` sugli intervalli
    /// di parole indicati. L'underline è un ATTRIBUTO del testo (§ 6.5): resta sotto i glifi esatti a
    /// qualunque corpo carattere e a-capo, senza calcoli geometrici.
    static func underlinedAttributedString(
        for segment: ContentSegment, intervals: [ClosedRange<Int>],
        sizingTraits: UITraitCollection = UITraitCollection(preferredContentSizeCategory: .large)
    ) -> NSAttributedString {
        let text = segment.text
        let font = UIFont.preferredFont(forTextStyle: textStyle(for: segment.role), compatibleWith: sizingTraits)
        let attributed = NSMutableAttributedString(
            string: text, attributes: [.font: font, .foregroundColor: UIColor.label])
        let words = WordTokenizer.wordRanges(text)
        guard !words.isEmpty else { return attributed }
        for interval in intervals {
            let lo = max(0, interval.lowerBound)
            let hi = min(words.count - 1, interval.upperBound)
            guard lo <= hi else { continue }
            let charRange = words[lo].lowerBound..<words[hi].upperBound
            let nsRange = NSRange(charRange, in: text)
            attributed.addAttribute(.underlineStyle, value: underlineStyle.rawValue, range: nsRange)
            attributed.addAttribute(.underlineColor, value: UIColor.label, range: nsRange)
        }
        return attributed
    }

    // MARK: - Introspezione per i test

    /// Gli elementi accessibili ESPOSTI: nel modello finestrato sono le celle VISIBILI (in ordine di
    /// lettura), non tutto il documento. È il cuore del risparmio di memoria.
    var exposedAccessibilityElements: [NSObject] {
        collectionView.indexPathsForVisibleItems.sorted()
            .compactMap { collectionView.cellForItem(at: $0) }
    }

    /// Vero se la view del testo si espone come elemento foglia. DEVE essere falso: è un container
    /// (VoiceOver ne attraversa le celle, non la mette a fuoco come un unico blocco).
    var isDocumentContainerAnAccessibilityElement: Bool { isAccessibilityElement }

    /// Numero di "pagine" (nel verticale = pagine del file originale con almeno un segmento).
    var visualPageCount: Int { pageStartElementIndices.count }

    /// La "pagina" (originale) dell'elemento di indice dato, o `nil` se fuori range.
    func visualPageIndex(ofElementAt index: Int) -> Int? {
        guard index >= 0, index < segments.count, !pageStartElementIndices.isEmpty else { return nil }
        var page = 0
        for (p, start) in pageStartElementIndices.enumerated() where start <= index { page = p }
        return page
    }

    /// La "pagina" attualmente in vista (dal primo elemento visibile).
    var currentVisualPage: Int {
        visualPageIndex(ofElementAt: firstElementOnScreen ?? 0) ?? 0
    }

    /// Vero se il contenuto si estende oltre un viewport (scroll necessario).
    var contentSpansMultiplePages: Bool {
        collectionView.contentSize.height > collectionView.bounds.height + 0.5
    }

    /// Il NOSTRO recognizer di long press (§ 5.7), per i test (config swipe-safe). NON quello che la
    /// `UICollectionView` installa per conto suo.
    var longPressGestureForTesting: UILongPressGestureRecognizer? { longPressRecognizer }

    /// Indice dell'elemento in cima alla porzione visibile (proxy dello SCROLL per i test di
    /// ripristino posizione: 0 = inizio file, N = scrollato alla posizione). Richiede una finestra. È ciò che si vede davvero, anche quando la
    /// prova fa conto che VoiceOver sia acceso.
    var topVisibleElementIndexForTesting: Int? { collectionView.indexPathsForVisibleItems.map(\.item).filter(isTextOnScreen).min() }

    /// I rotori di sistema installati sul container del testo (per i test).
    var systemRotorTypesForTesting: [UIAccessibilityCustomRotor.SystemRotorType] {
        (collectionView.accessibilityCustomRotors ?? []).map { $0.systemRotorType }
    }

    /// Costruisce e configura una cella per l'indice dato SENZA passare dal ciclo di riciclo: per i
    /// test unitari, che (senza finestra/VoiceOver) non materializzano celle. Riflette esattamente la
    /// resa di `cellForItemAt`.
    func makeConfiguredCellForTesting(at index: Int) -> SegmentCell? {
        guard index >= 0, index < segments.count else { return nil }
        let cell = SegmentCell(frame: .zero)
        configure(cell, at: index)
        return cell
    }

    // MARK: - Configurazione della cella (unico punto di verità di resa)

    private func configure(_ cell: SegmentCell, at index: Int) {
        cell.version = cellVersion
        let segment = segments[index]
        let intervals = underlineRangesBySegmentId[segment.id]
        let pageStart = isPageStart(index)
        let pageNumber = pageProvider?(segment.id)
        // Piena larghezza: la cella occupa tutta la riga (solo l'altezza varia). Fallback alla larghezza
        // dello schermo finché il collection non ha bounds (es. cella costruita a mano nei test prima del layout).
        let width = columnWidth > 0 ? columnWidth : larghezzaSchermoDellApp(per: self)
        cell.configure(
            segment: segment, index: index, host: self,
            underlineIntervals: intervals, pageStart: pageStart, pageNumber: pageNumber, width: width,
            sizingTraits: textSizeTraitCollection,
            style: readingStyle, horizontalInset: horizontalInset(forWidth: width),
            guide: guideMark(at: index))
        if let highlighter = searchHighlighter {
            let ranges = highlighter(index, segment.text)
            if !ranges.isEmpty {
                let text = readingStyle.map { Self.textColor(for: segment.role, style: $0) } ?? .label
                let background = readingStyle.map { UIColor.fromHex($0.colors.background, fallback: .systemBackground) }
                    ?? .systemBackground
                cell.applySearchHighlights(ranges, textColor: text, backgroundColor: background)
            }
        }
    }

    private func isPageStart(_ index: Int) -> Bool {
        guard pageProvider != nil else { return false }
        return pageStartElementIndices.contains(index)
    }

    // MARK: - Misura delle altezze (cache)

    /// Altezza (misurata, in cache) della cella dell'elemento `index`. Replica esattamente la resa
    /// della cella: inset verticali dello stack (8+8) + eventuale marcatore di pagina + altezza della
    /// label per il testo alla larghezza della colonna. Misura pigra e in cache; prima che la larghezza
    /// sia nota restituisce una stima innocua (ricalcolata al primo layout valido).
    private func measuredHeight(at index: Int) -> CGFloat {
        guard index >= 0, index < segments.count else { return 44 }
        if index < heightCache.count, heightCache[index] >= 0 { return heightCache[index] }
        let width = columnWidth
        guard width > 0 else { return 44 }
        let inset = horizontalInset(forWidth: width)
        let labelWidth = max(1, width - 2 * inset)  // inset orizzontali (base 20, o cap misura)
        let segment = segments[index]
        // La misura usa lo STESSO builder della resa: con stile → attributed (palette+spaziatura);
        // senza stile → testo puro (resa storica). In entrambi i casi misurato == reso.
        // Un documento si misura tutto in un giro: gli oggetti temporanei di ogni elemento (caratteri, righe composte) si lasciano
        // andare subito, altrimenti si accumulano fino alla fine (con 30.000 elementi, centinaia di megabyte).
        let labelH = autoreleasepool { () -> CGFloat in
            if let style = readingStyle {
                sizingLabel.attributedText = Self.styledAttributedString(
                    for: segment, style: style, sizingTraits: textSizeTraitCollection,
                    underlineIntervals: underlineRangesBySegmentId[segment.id])
            } else {
                sizingLabel.font = UIFont.preferredFont(
                    forTextStyle: Self.textStyle(for: segment.role), compatibleWith: textSizeTraitCollection)
                sizingLabel.attributedText = nil
                sizingLabel.text = segment.text
            }
            return ceil(sizingLabel.sizeThatFits(
                CGSize(width: labelWidth, height: .greatestFiniteMagnitude)).height)
        }
        var markerH: CGFloat = 0
        if isPageStart(index) {
            if cachedMarkerHeight <= 0 { cachedMarkerHeight = computeMarkerHeight() }
            markerH = cachedMarkerHeight
        }
        let h = 2 * SegmentCell.verticalPadding + markerH + labelH
        if index < heightCache.count { heightCache[index] = h }
        return h
    }

    private func resetHeightCache() {
        heightCache = [CGFloat](repeating: -1, count: segments.count)
    }

    /// Altezza misurata dell'elemento (per i test: verifica che combaci con la resa reale della cella).
    func measuredHeightForTesting(at index: Int) -> CGFloat { measuredHeight(at: index) }

    /// Altezza (costante) del marcatore di pagina, misurata una volta per larghezza.
    private func computeMarkerHeight() -> CGFloat {
        let width = columnWidth
        guard width > 0 else { return 0 }
        let marker = PageMarkerView(frame: .zero)
        marker.setPageNumber(1)
        marker.applyTextSizeTraits(textSizeTraitCollection)
        let size = marker.systemLayoutSizeFitting(
            CGSize(width: width - 40, height: UIView.layoutFittingCompressedSize.height),
            withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel)
        return ceil(size.height)
    }

    /// La larghezza della colonna di lettura: quella della collezione meno i margini che il sistema aggiunge ai lati. Con
    /// `contentInsetAdjustmentBehavior = .always` l'iPhone in orizzontale (tacca o isola) mette la zona sicura nei margini sinistro e
    /// destro, e il contenuto comincia dopo il margine sinistro: una cella larga quanto la collezione usciva dal bordo destro (giro «la
    /// guida, chiusura e test esterno», 19 dicembre 2026). Sull'iPad e sull'iPhone in verticale i margini laterali sono zero.
    private var columnWidth: CGFloat {
        max(0, collectionView.bounds.width - collectionView.adjustedContentInset.left - collectionView.adjustedContentInset.right)
    }

    /// Al cambio di larghezza (rotazione, split) le altezze cambiano: azzera la cache e ricalcola.
    override func layoutSubviews() {
        if bounds.size != laidOutSize { placeBeforeLayout = placeOnScreen }
        laidOutSize = bounds.size
        super.layoutSubviews()
        columnWidthMayHaveChanged()
        placeBeforeLayout = nil
        if columnWidth > 0, let place = placeToKeep {   // adesso misura e margini sono quelli nuovi
            placeToKeep = nil
            bringBack(place)
            collectionView.layoutIfNeeded()   // la guida guarda le cornici: vuote, spegneva l'evidenza finché non si scorreva
        }
        if let index = cursorToKeep {
            cursorToKeep = nil
            if let cell = collectionView.cellForItem(at: IndexPath(item: index, section: 0)) {
                UIAccessibility.post(notification: .layoutChanged, argument: cell)
                // Se con le altezze nuove riempie da solo lo schermo, «avanti» deve trovare la cella dopo anche se VoiceOver, che era già
                // su questo elemento, non lo riannuncia.
                revealTheNextElementBeyondATallOne(index, movingBackward: tallElementMove?.index == index && tallElementMove?.backward == true)
            }
        }
        updateReadingGuide()   // una posizione ripresa prima che la vista avesse una misura, o una rotazione
    }

    /// L'elemento su cui rimettere il cursore di VoiceOver quando la colonna ha la larghezza nuova. Un salto o un testo nuovo lo buttano,
    /// come `placeToKeep`.
    private var cursorToKeep: Int?

    /// Vero se il cursore di VoiceOver è nel testo: il testo è il contenitore attivo, niente lo copre, e il fuoco non è altrove (il riquadro
    /// della guida). Chi sta fra i comandi, sulla linea dello split o in una finestra non va riportato nel testo.
    private var cursorIsInTheText: Bool {
        guard accessibilityViewIsModal, window != nil else { return false }
        let controller = sequence(first: self as UIResponder, next: \.next).lazy.compactMap { $0 as? UIViewController }.first
        guard controller?.presentedViewController == nil else { return false }
        guard let focused = UIAccessibility.focusedElement(using: .notificationVoiceOver) else { return true }
        return (focused as? UIView)?.isDescendant(of: self) ?? false   // gli elementi del testo sono celle, cioè viste
    }

    /// Se la colonna ha cambiato larghezza (rotazione, split, margini della zona sicura che arrivano dopo l'apertura): nuove altezze, nuovo
    /// layout, e le celle già in vista prendono la larghezza nuova (il loro vincolo di larghezza è fissato quando si configurano). A chi legge
    /// con gli occhi il passo torna al suo posto: con le altezze nuove lo stesso punto di scorrimento cade altrove nel libro (girando
    /// l'iPhone a pagina 10 ci si trovava a pagina 16; giro «verifiche e rifiniture», 22 dicembre 2026). Con VoiceOver il punto è il suo
    /// cursore: il suo elemento torna in cima (o resta dov'era, se era già il primo), e il cursore ci si rimette. Prima VoiceOver restava
    /// nello stesso posto dello schermo, dove intanto era arrivato un altro paragrafo (23 dicembre 2026).
    fileprivate func columnWidthMayHaveChanged() {
        let width = columnWidth
        guard width > 0, width != lastMeasuredWidth else { return }
        if placeToKeep == nil, let place = (VoiceOver.isRunning ? nil : placeBeyondTheEnd) ?? placeBeforeLayout ?? placeOnScreen {
            placeToKeep = place
            if VoiceOver.isRunning, let cursor = lastFocusedIndex, cursor < segments.count {
                if cursor != place.index { placeToKeep = (cursor, 0) }
                if cursorIsInTheText { cursorToKeep = cursor }
            }
            setNeedsLayout()
        }
        lastMeasuredWidth = width
        cachedMarkerHeight = 0
        resetHeightCache()
        collectionView.collectionViewLayout.invalidateLayout()
        reconfigureVisibleCells()
    }

    // MARK: - Leva "dimensione del testo": applicazione live + ripristino posizione (Fase 0)

    /// Imposta l'offset INIZIALE della dimensione del testo SENZA re-misura, per l'apertura (prima del
    /// primo `render`): la misura successiva userà già la categoria giusta, senza uno scatto d'avvio.
    func setInitialTextSizeOffset(_ steps: Int) {
        textSizeOffsetSteps = steps
    }

    /// L'offset corrente della leva (per la persistenza globale).
    var textSizeOffset: Int { textSizeOffsetSteps }

    /// Vero se c'è ancora margine per ingrandire / rimpicciolire (per abilitare i pulsanti ai limiti).
    var canIncreaseTextSize: Bool { effectiveCategoryIndex < Self.categoryLadder.count - 1 }
    var canDecreaseTextSize: Bool { effectiveCategoryIndex > 0 }

    /// Cambia la dimensione del testo DAL VIVO di `delta` passi sul ladder, riusando ESATTAMENTE il
    /// percorso del cambio-larghezza (reset cache + invalidate) e CONSERVANDO la posizione di lettura.
    /// Ritorna l'offset effettivo dopo il clamp (invariato — e nessuna re-misura — se già al limite).
    @discardableResult
    func changeTextSize(by delta: Int) -> Int {
        let newIndex = min(max(0, effectiveCategoryIndex + delta), Self.categoryLadder.count - 1)
        let newOffset = newIndex - resolvedBaselineIndex
        guard newOffset != textSizeOffsetSteps else { return textSizeOffsetSteps }  // già al limite
        textSizeOffsetSteps = newOffset
        remeasurePreservingPosition()
        return textSizeOffsetSteps
    }

    /// Ri-applica il layout dopo un cambio che altera le altezze (leva dimensione o Dynamic Type di
    /// sistema): stessa meccanica del cambio-larghezza — azzera cache-marcatore e cache-altezze,
    /// riconfigura le celle visibili col nuovo font, invalida il layout — poi RIPORTA la vista
    /// sull'elemento dov'era (posizione di lettura conservata: l'utente non è sbalzato altrove né a
    /// inizio file). L'offset di scroll è esatto perché le altezze sono MISURATE, non stimate.
    private func remeasurePreservingPosition() {
        let anchor = currentOrTopIndex
        let place = VoiceOver.isRunning ? nil : placeToKeep ?? placeBeyondTheEnd ?? placeOnScreen
        cachedMarkerHeight = 0
        resetHeightCache()
        reconfigureVisibleCells()
        collectionView.collectionViewLayout.invalidateLayout()
        collectionView.layoutIfNeeded()
        // Chi legge con gli occhi ritrova la riga che aveva in cima, anche a metà di un paragrafo: tornare al suo inizio, in uno più alto
        // dello schermo, erano schermate intere. Un salto che non è arrivato in cima (le ultime righe del libro) torna come un salto.
        if let place, place.index == anchor { return bringBack(place) }
        guard anchor >= 0, anchor < segments.count else { return }
        let ip = IndexPath(item: anchor, section: 0)
        collectionView.scrollToItem(at: ip, at: .top, animated: false)
        collectionView.layoutIfNeeded()
        lastFocusedIndex = anchor
        // Rientro del fuoco VoiceOver sullo STESSO elemento: non è un cambio di schermo, quindi
        // `.layoutChanged` (riposiziona il fuoco senza semantica di nuova schermata), non `.screenChanged`.
        if VoiceOver.isRunning {
            let target: Any = collectionView.cellForItem(at: ip) ?? collectionView
            UIAccessibility.post(notification: .layoutChanged, argument: target)
        }
    }

    /// Forza una dimensione effettiva nota (base data, offset azzerato) e ri-misura: per i test
    /// deterministici, indipendenti dalla dimensione di sistema dell'host.
    func setTextSizeCategoryForTesting(_ category: UIContentSizeCategory) {
        systemBaselineCategory = category
        textSizeOffsetSteps = 0
        remeasurePreservingPosition()
    }

    // MARK: - Mappature ruolo → stile (la semantica del parlato è in ScaboCore, `ReadingSpeech`)

    /// Il ruolo di accessibilità del parlato nel vocabolario di UIKit.
    static func traits(for role: ReadingElementRole) -> UIAccessibilityTraits {
        switch role {
        case .staticText: return .staticText
        }
    }

    /// Stile tipografico (Dynamic Type) per ruolo.
    static func textStyle(for role: String) -> UIFont.TextStyle {
        switch role {
        case "HEADING_1": return .title1
        case "HEADING_2": return .title2
        case "HEADING_3": return .title3
        case "HEADING_4": return .headline
        case "ARTICLE_HEADER": return .headline
        case SECTION_DIVIDER_ROLE: return .headline
        default: return .body
        }
    }

    // MARK: - Stile di lettura risolto: resa unificata (RESA + MISURA)

    /// Colore del TESTO per ruolo. I titoli prendono l'accento heading (segnale
    /// strutturale, contrasto verificato); il corpo e i ruoli apparato restano sul testo
    /// primario (leggibilità), col segnale portato dalla barra + intro parlata. Calma
    /// («accenti spenti») usa il testo primario anche per i titoli.
    static func textColor(for role: String, style: ResolvedReadingStyle) -> UIColor {
        let primary = UIColor.fromHex(style.colors.textPrimary)
        if style.mutedAccents { return primary }
        if ReadingSpeech.isHeadingRole(role) { return UIColor.fromHex(style.colors.accentHeading, fallback: primary) }
        return primary
    }

    /// Colore della barra d'accento del ruolo apparato (distinta per ruolo).
    static func roleBarColor(for role: String, style: ResolvedReadingStyle) -> UIColor {
        let c = style.colors
        let hex: String
        switch role {
        case "AMENDMENT": hex = c.accentWarning
        case "QUOTED_TEXT_OLD": hex = c.accentProcedural
        case "QUOTED_TEXT_NEW": hex = c.accentHeading
        case "UPDATE_BLOCK": hex = c.accentLink
        case "NOTE", "NOTE_CONTINUATION": hex = c.accentNote
        case VISUAL_RESOURCE_ROLE: hex = c.accentLink
        default: hex = c.accentHeading  // SECTION_DIVIDER e altri
        }
        return UIColor.fromHex(hex, fallback: UIColor.fromHex(c.textPrimary))
    }

    /// Barra + tinta del box-ruolo («mai-solo-colore») e guida di lettura. Solo-colore,
    /// nessun cambio d'altezza: la barra vive nell'inset, la tinta è di fondo.
    static func applyRoleBoxAndGuide(
        bar: UIView, contentView: UIView, textLabel: UILabel,
        segment: ContentSegment, style: ResolvedReadingStyle, guide: ReadingGuideMark
    ) {
        let role = segment.role
        // Le NOTE ottengono un box visivo SOLO se l'utente ha scelto l'opzione «riquadro visivo per
        // le note» (default OFF): serve i sordi vedenti (mai-solo-suono), senza toccare gli altri. Anche i
        // pezzi di seguito di una nota lunga frazionata (§ 10.6) sono nota: il riquadro li copre tutti.
        let noteBoxed = style.showNoteBox && (role == "NOTE" || role == "NOTE_CONTINUATION")
        let boxed = noteBoxed
            || (style.showRoleBoxes && (BOXED_ROLES.contains(role) || role == SECTION_DIVIDER_ROLE))
        if boxed {
            bar.backgroundColor = roleBarColor(for: role, style: style)
            bar.isHidden = false
            contentView.backgroundColor = style.mutedAccents
                ? nil : UIColor.fromHex(style.colors.backgroundSecondary, fallback: .clear)
        } else {
            bar.isHidden = true
            contentView.backgroundColor = nil
        }
        // Guida di lettura: evidenzia il fuoco, attenua gli altri (NON lampeggiante, WCAG 2.2.2).
        switch guide {
        case .none:
            textLabel.alpha = 1.0
        case .current:
            contentView.backgroundColor = UIColor.fromHex(style.colors.backgroundSecondary, fallback: .clear)
            textLabel.alpha = 1.0
        case .other:
            textLabel.alpha = CGFloat(style.guideDimming)   // la metà, o quanto basta per il contrasto minimo
        }
    }

    /// L'UNICO builder dell'attributed string (palette + spaziatura + underline): usato
    /// in RESA (cella) e in MISURA (`measuredHeight`) → l'altezza in cache combacia con la
    /// resa reale. La dimensione del font viene dai `sizingTraits` (leva Fase 0, invariata).
    static func styledAttributedString(
        for segment: ContentSegment, style: ResolvedReadingStyle,
        sizingTraits: UITraitCollection, underlineIntervals: [ClosedRange<Int>]?
    ) -> NSAttributedString {
        let text = segment.text
        let font = UIFont.preferredFont(forTextStyle: textStyle(for: segment.role), compatibleWith: sizingTraits)
        let size = font.pointSize
        let para = NSMutableParagraphStyle()
        para.alignment = .natural  // a sinistra, mai giustificato (WCAG 1.4.8 / BDA)
        para.lineBreakMode = .byWordWrapping
        para.lineHeightMultiple = CGFloat(style.lineHeightMultiple)
        para.paragraphSpacing = CGFloat(style.paragraphSpacingEm) * size
        let color = textColor(for: segment.role, style: style)
        let letterKern = CGFloat(style.letterSpacingEm) * size
        var attrs: [NSAttributedString.Key: Any] = [
            .font: font, .foregroundColor: color, .paragraphStyle: para,
        ]
        if letterKern != 0 { attrs[.kern] = letterKern }
        let attributed = NSMutableAttributedString(string: text, attributes: attrs)
        // Spaziatura parole (BDA: parole ≈3,5× lettere): kern extra sui caratteri-spazio.
        let wordExtra = CGFloat(style.wordSpacingEm) * size
        if wordExtra != 0 {
            let ns = text as NSString
            ns.enumerateSubstrings(
                in: NSRange(location: 0, length: ns.length), options: .byComposedCharacterSequences
            ) { sub, range, _, _ in
                if sub == " " { attributed.addAttribute(.kern, value: letterKern + wordExtra, range: range) }
            }
        }
        // Underline additivo (rete A: il parlato non cambia); lo SPESSORE è il segnale
        // non-cromatico (WCAG 1.4.1), non la sola tinta.
        if let intervals = underlineIntervals, !intervals.isEmpty {
            let words = WordTokenizer.wordRanges(text)
            if !words.isEmpty {
                for interval in intervals {
                    let lo = max(0, interval.lowerBound), hi = min(words.count - 1, interval.upperBound)
                    guard lo <= hi else { continue }
                    let charRange = words[lo].lowerBound..<words[hi].upperBound
                    let nsr = NSRange(charRange, in: text)
                    attributed.addAttribute(.underlineStyle, value: underlineStyle.rawValue, range: nsr)
                    attributed.addAttribute(.underlineColor, value: color, range: nsr)
                }
            }
        }
        return attributed
    }
}

// MARK: - Data source / delegate

extension ContinuousReadingView: UICollectionViewDataSource, UICollectionViewDelegateFlowLayout {

    func collectionView(_ cv: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        segments.count
    }

    func collectionView(_ cv: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = cv.dequeueReusableCell(withReuseIdentifier: SegmentCell.reuseId, for: indexPath) as! SegmentCell
        configure(cell, at: indexPath.item)
        return cell
    }

    /// La collezione prepara qualche cella prima che si veda (sull'iPad fino a cinque): una nata prima di un cambio si rifà quando compare.
    /// Così dopo una ricerca ogni elemento dice il suo «risultato N di M», anche con VoiceOver (dal 23 dicembre 2026).
    func collectionView(_ cv: UICollectionView, willDisplay cell: UICollectionViewCell, forItemAt indexPath: IndexPath) {
        guard let cell = cell as? SegmentCell, cell.version != cellVersion, indexPath.item < segments.count else { return }
        configure(cell, at: indexPath.item)
    }

    func collectionView(
        _ cv: UICollectionView, layout: UICollectionViewLayout, sizeForItemAt indexPath: IndexPath
    ) -> CGSize {
        // Larghezza della colonna (la collezione meno i margini laterali); altezza MISURATA e in cache (offset di scroll esatto →
        // salto lontano pronto, primo scroll fluido, senza auto-dimensionamento a runtime).
        CGSize(width: columnWidth, height: measuredHeight(at: indexPath.item))
    }
}

extension ContinuousReadingView: UIScrollViewDelegate {
    /// I margini della zona sicura possono arrivare dopo il primo layout (un libro aperto già in orizzontale) senza che cambi la
    /// larghezza della collezione: la colonna si ricalcola anche qui.
    func scrollViewDidChangeAdjustedContentInset(_ scrollView: UIScrollView) {
        columnWidthMayHaveChanged()
    }

    /// Aggiorna la posizione reale SOLO su scroll guidato dall'utente (i reset programmatici non sono
    /// `isDragging` e non falsano la posizione tracciata).
    func scrollViewDidScroll(_ scrollView: UIScrollView) {
        updateReadingGuide()   // l'elemento in lettura è uscito di vista, o ci è tornato
        guard scrollView.isDragging || scrollView.isDecelerating else { return }
        onUserScroll?(firstElementOnScreen ?? 0)
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { scrolledSinceJump = true }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        if !decelerate { readingPointReached(byThePerson: true) }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) { readingPointReached(byThePerson: true) }

    /// Il tocco in cima allo schermo: il sistema chiede prima se si può, e lo chiede solo a quel tocco. È la prova che all'inizio ci torna la
    /// persona, e non VoiceOver che si accende. Prima non si guardava, e chi accendeva VoiceOver subito dopo ripartiva dal vecchio punto (28
    /// dicembre 2026).
    func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool {
        if !VoiceOver.isRunning { askedForTheTopAt = ProcessInfo.processInfo.systemUptime }
        return true
    }

    func scrollViewDidScrollToTop(_ scrollView: UIScrollView) {
        scrolledSinceJump = true
        let isAsked = askedForTheTopAt.map { ProcessInfo.processInfo.systemUptime - $0 < 2 } ?? false
        askedForTheTopAt = nil
        readingPointReached(byThePerson: isAsked)
    }

    /// Uno scorrimento animato non è mai dell'app: è di chi scorre senza toccare il testo, coi comandi di sistema (Controllo interruttori,
    /// Controllo vocale, Accesso completo da tastiera). Con VoiceOver è il suo cursore che arriva a un elemento, e il punto resta quello.
    func scrollViewDidEndScrollingAnimation(_ scrollView: UIScrollView) {
        guard !VoiceOver.isRunning else { return }
        scrolledSinceJump = true
        readingPointReached()
    }

    /// Chi legge con gli occhi non ha un fuoco: dove lo scorrimento si ferma è il punto di lettura. Con VoiceOver è il suo cursore.
    /// `byThePerson`: uno zero raggiunto col dito o con un tasto è l'inizio davvero; da un altro scorrimento può essere VoiceOver che si accende.
    fileprivate func readingPointReached(byThePerson: Bool = false) {
        guard !VoiceOver.isRunning, let top = passageOnScreen else { return }
        onReadingPointReached?(top, byThePerson)
    }

    /// La lettura si chiude, o l'app si lascia, e il testo può correre ancora: il punto è dov'è adesso. Senza una scorsa resta quello di prima
    /// (in fondo al libro l'ultimo elemento non arriva in cima, e il punto arretrerebbe da sé a ogni apertura).
    func settleReadingPoint() {
        if scrolledSinceJump { readingPointReached() }
    }
}
