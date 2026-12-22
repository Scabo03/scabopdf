//
//  ScaboButtonStyle.swift
//  ScaboApp — i pulsanti dell'app, pieni o col solo contorno (decisione 48).
//
//  La forma viene prima della scritta: un fondo pieno e colorato, o un contorno netto, si trovano senza leggere. La ricetta (quanto è
//  coperto il fondo, quanto si vede l'angolo chiaro, se dietro c'è il vetro) viene da ScaboCore (`ButtonPlate`), che garantisce i
//  contrasti nel caso peggiore; qui la si applica a `UIButton.Configuration`.
//
//  ── Il vetro ─────────────────────────────────────────────────────────────────────────────────────────────────────────────
//
//  Dove dietro a un pulsante c'è qualcosa (la barra della Home e le intestazioni, sopra le decorazioni) sotto la lastra sta il
//  vetro di sistema (`UIGlassEffect`): il cursore del Liquid Glass, Riduci trasparenza e Aumenta contrasto agiscono su di lui da
//  soli, e con gli ultimi due la lastra diventa piena. Nella barra del lettore e nelle righe degli elenchi il fondo è un colore
//  uniforme: lì il vetro non avrebbe niente da mostrare e costerebbe soltanto, quindi resta la lastra con l'angolo chiaro.
//
//  Ciò che VoiceOver dice non passa di qui: etichette, suggerimenti e tratti restano quelli del pulsante.
//

import ScaboAtmosphere
import ScaboCore
import UIKit

/// La lastra di un pulsante pieno, col vetro di sistema dietro quando serve.
final class ScaboPlateView: UIView {
    private let front = UIView()
    private let plate = PlateLayer()
    /// Il vetro si crea solo se serve: la maggior parte dei pulsanti non ce l'ha.
    private var glass: UIVisualEffectView?

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        front.layer.addSublayer(plate)
        front.layer.cornerCurve = .continuous
        front.clipsToBounds = true
        addSubview(front)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    override func layoutSubviews() {
        super.layoutSubviews()
        let r = min(radius, bounds.height / 2)
        glass?.frame = bounds
        glass?.cornerConfiguration = .corners(radius: .fixed(Double(r)))
        front.frame = bounds
        front.layer.cornerRadius = r
        plate.frame = front.layer.bounds
    }

    var radius: CGFloat = 12 { didSet { setNeedsLayout() } }

    func configure(fill: String, highlight: String, plate recipe: ButtonPlate, overGlass: Bool) {
        if overGlass {
            let effect = UIGlassEffect(style: .regular)
            effect.tintColor = UIColor.fromHex(fill)
            if let glass { glass.effect = effect } else {
                let view = UIVisualEffectView(effect: effect)
                view.isUserInteractionEnabled = false
                insertSubview(view, at: 0)
                glass = view
                setNeedsLayout()
            }
        } else {
            glass?.removeFromSuperview()
            glass = nil
        }
        plate.configure(fill: fill, highlight: highlight, plate: recipe, overGlass: overGlass)
    }
}

/// Come si presenta un pulsante dell'app.
struct ScaboButtonLook {
    /// Il raggio degli angoli.
    var radius: CGFloat = 12
    /// Quanto la forma sta dentro l'area che si tocca: l'area resta di almeno 44 punti, la forma respira.
    var backgroundInsets: NSDirectionalEdgeInsets = .zero
    /// Quanto la forma ESCE dai due lati, dove lo spazio della disposizione è contato (la barra del lettore): le misure del pulsante
    /// restano quelle di prima, la forma prende lo spazio vuoto fra un comando e l'altro.
    var outset: (leading: CGFloat, trailing: CGFloat) = (0, 0)
    /// Lo stesso, solo alle taglie del testo per l'accessibilità, dove un'icona riempie tutto il suo pulsante.
    var outsetAtLargeText: CGFloat = 0
    /// Il vetro di sistema dietro la lastra (solo dove dietro c'è qualcosa).
    var overDecorations = false
    /// Un pulsante di una coppia o di una serie: pieno quando è scelto, altrimenti col bordo. Vale anche per chi ha scelto i pulsanti
    /// col solo contorno: lì il pieno non è uno stile, è ciò che dice quale è scelto.
    var selectable = false
    /// Scelto adesso, per chi non porta il tratto «selezionato» (le parole della sottolineatura).
    var chosen = false
    /// Un'azione secondaria accanto a una principale: fondo suo e bordo dei comandi, ma non la tinta piena.
    var quiet = false
}

extension UIButton {

    /// Dà al pulsante l'aspetto dell'app e lo tiene in pari con le scelte, col sistema e col suo stato. Il contenuto (titolo,
    /// immagine, margini) resta quello della configurazione di partenza.
    func applyScaboLook(_ look: ScaboButtonLook = ScaboButtonLook()) {
        let plate = ScaboPlateView()
        configurationUpdateHandler = { button in
            guard var c = button.configuration else { return }
            let a = button.traitCollection.scaboAppearance, p = a.palette
            let on = !look.selectable || look.chosen || button.accessibilityTraits.contains(.selected)
            let filled = a.buttons == .filled
            let large = button.traitCollection.preferredContentSizeCategory.isAccessibilityCategory ? look.outsetAtLargeText : 0
            c.cornerStyle = .fixed
            c.background.cornerRadius = look.radius
            c.background.backgroundInsets = look.backgroundInsets
            c.background.backgroundInsets.leading -= look.outset.leading + large
            c.background.backgroundInsets.trailing -= look.outset.trailing + large
            c.background.customView = nil
            c.background.visualEffect = nil
            c.background.backgroundColorTransformer = nil
            c.background.strokeColorTransformer = nil
            // Solo i toni della tavolozza. Il colore di base non basta: UIKit lo attenua al 75 per cento mentre si preme e, da spento, lo
            // cambia con uno suo. Scritto anche dentro la scritta, resta quello chiesto (revisione fresca dell'overhaul, 22 dicembre 2026).
            func ink(_ hex: String) {
                let color = UIColor.fromHex(hex)
                c.baseForegroundColor = color
                c.attributedTitle?.foregroundColor = color
                c.attributedSubtitle?.foregroundColor = color
                // La barra in alto ricolora da sé le immagini dei suoi comandi: col colore già dentro, l'immagine resta la nostra.
                c.image = c.image?.withTintColor(color, renderingMode: .alwaysOriginal)
            }
            if !button.isEnabled {
                // Spento: si vede dov'è, e si vede che non agisce (il contrasto minimo non vale per i comandi spenti, ma la forma resta).
                c.background.backgroundColor = UIColor.fromHex(p.raised).withAlphaComponent(filled ? 1 : 0)
                c.background.strokeColor = UIColor.fromHex(p.separator)
                c.background.strokeWidth = 1
                ink(p.textSecondary)
            } else if filled || look.selectable, on, !look.quiet {
                // Lo scelto è pieno anche quando gli altri pulsanti hanno solo il contorno: allora in tinta unita, senza vetro.
                let recipe = filled ? a.plate : ButtonPlate(opacity: 1, highlight: 0, usesGlass: false, borderWidth: a.isReinforced ? 2 : 0)
                plate.radius = look.radius
                let pressed = button.isHighlighted
                plate.configure(fill: pressed ? p.fillPressed : p.fill, highlight: pressed ? p.fillPressed : p.fillHighlight, plate: recipe,
                                overGlass: look.overDecorations && recipe.usesGlass)
                c.background.backgroundColor = .clear
                c.background.customView = plate
                c.background.strokeColor = UIColor.fromHex(p.text)
                c.background.strokeWidth = recipe.borderWidth
                ink(p.onFill)
            } else {
                // Col contorno: il colore dell'atmosfera sul bordo, la scritta nel colore del testo. Sopra le decorazioni il fondo è
                // quello della pagina, mai trasparente: la scritta ha sempre il suo contrasto. Mentre si preme il fondo cambia sempre tono:
                // chi ha già il rialzo prende quello del riquadro, come sul Mac.
                let base = filled ? p.raised : (look.overDecorations ? p.page : p.card)
                c.background.backgroundColor = UIColor.fromHex(button.isHighlighted ? (filled ? p.card : p.raised) : base)
                    .withAlphaComponent(filled || look.overDecorations || button.isHighlighted ? 1 : 0)
                // Il bordo nel colore dei comandi, e più sottile, per un'azione secondaria o una cosa non scelta: accanto a lei l'azione
                // principale resta riconoscibile anche col solo contorno.
                let plain = filled || look.quiet || look.selectable
                c.background.strokeColor = UIColor.fromHex(plain ? p.controlBorder : p.accent)
                c.background.strokeWidth = plain ? (a.isReinforced ? 2 : 1.5) : max(2, a.plate.borderWidth)
                ink(p.text)
            }
            button.configuration = c
        }
        // Con un foglio o un menù aperto il sistema spegne le tinte di ciò che sta sotto: spegneva la scritta e non la lastra, e il
        // pulsante si svuotava. Così resta com'è, e il velo del foglio lo attenua tutto insieme.
        tintAdjustmentMode = .normal
        isPointerInteractionEnabled = true   // col puntatore dell'iPad il pulsante si fa riconoscere, come quelli di sistema
        registerForTraitChanges([ScaboAppearanceTrait.self]) { (button: UIButton, _: UITraitCollection) in button.setNeedsUpdateConfiguration() }
        setNeedsUpdateConfiguration()
    }

    /// Un pulsante a icona dell'app: l'immagine di sistema `symbol`, coi margini che lasciano la forma intorno, e l'aspetto dell'app.
    func setScaboIcon(_ symbol: String, look: ScaboButtonLook = ScaboButtonLook(), margin: CGFloat = 8) {
        var config = UIButton.Configuration.plain()
        config.image = UIImage(systemName: symbol)
        config.contentInsets = NSDirectionalEdgeInsets(top: margin, leading: margin, bottom: margin, trailing: margin)
        configuration = config
        applyScaboLook(look)
    }

    /// Col testo molto grande, chi tiene premuto un pulsante a icona ne vede l'immagine e il nome in grande, come nelle barre di
    /// sistema (che lo fanno da sé; per un pulsante nostro si chiede).
    func offerLargeContent(title: String, image: UIImage?) {
        showsLargeContentViewer = true
        largeContentTitle = title
        largeContentImage = image
        addInteraction(UILargeContentViewerInteraction())
    }
}
