//
//  DecorationView.swift
//  ScaboAtmosphere — la vista di una decorazione, per UIKit e per AppKit.
//
//  Per VoiceOver e per ogni tecnologia assistiva non esiste: non è un elemento, non ha figli, non manda annunci e non prende il
//  fuoco. Per chi tocca o clicca non esiste: lascia passare tutto. Il disegno si fa fuori dal filo principale, e si rifà solo se
//  cambia qualcosa che si vede.
//

import MediaAccessibility
import QuartzCore
import ScaboCore

#if canImport(UIKit)
import UIKit
public typealias PlatformView = UIView
#elseif canImport(AppKit)
import AppKit
public typealias PlatformView = NSView
#endif

/// Le condizioni del sistema che fermano le decorazioni, lette adesso.
public enum DecorationConditions {
    public static var reduceMotion: Bool {
        #if canImport(UIKit)
        return UIAccessibility.isReduceMotionEnabled
        #else
        return NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        #endif
    }

    /// «Attenua luci lampeggianti»: il sistema lo offre, e chi l'ha acceso non vuole luci che cambiano.
    public static var dimFlashingLights: Bool { MADimFlashingLightsEnabled() }

    public static var lowPower: Bool { ProcessInfo.processInfo.isLowPowerModeEnabled }

    public static var overheated: Bool {
        switch ProcessInfo.processInfo.thermalState {
        case .serious, .critical: return true
        default: return false
        }
    }

    /// Gli avvisi di cambio di ognuna, col centro che li manda.
    static var changes: [(NotificationCenter, Notification.Name)] {
        var list: [(NotificationCenter, Notification.Name)] = [
            (.default, .NSProcessInfoPowerStateDidChange),
            (.default, ProcessInfo.thermalStateDidChangeNotification),
            (.default, Notification.Name(kMADimFlashingLightsChangedNotification as String)),
        ]
        #if canImport(UIKit)
        list += [
            (.default, UIAccessibility.reduceMotionStatusDidChangeNotification),
            (.default, UIApplication.didBecomeActiveNotification),
            (.default, UIApplication.willResignActiveNotification),
            (.default, UIApplication.didEnterBackgroundNotification),
        ]
        #else
        list += [
            (NSWorkspace.shared.notificationCenter, NSWorkspace.accessibilityDisplayOptionsDidChangeNotification),
            (.default, NSApplication.didBecomeActiveNotification),
            (.default, NSApplication.didResignActiveNotification),
            (.default, NSWindow.didChangeOcclusionStateNotification),
        ]
        #endif
        return list
    }

    #if canImport(UIKit)
    static let gainsFocus = UIApplication.didBecomeActiveNotification
    static let losesFocus: Set<Notification.Name> = [UIApplication.willResignActiveNotification, UIApplication.didEnterBackgroundNotification]
    #else
    static let gainsFocus = NSApplication.didBecomeActiveNotification
    static let losesFocus: Set<Notification.Name> = [NSApplication.didResignActiveNotification]
    #endif
}

/// La richiesta più recente, fra il filo principale che la scrive e quello che disegna.
private final class LatestRequest: @unchecked Sendable {
    private let lock = NSLock()
    private var stored: DecorationRequest?
    var value: DecorationRequest? {
        get { lock.withLock { stored } }
        set { lock.withLock { stored = newValue } }
    }
}

@MainActor
public final class DecorationView: PlatformView {

    /// I livelli della decorazione (pubblico in lettura per le prove).
    public let decoration = DecorationLayer()
    private var wanted: DecorationRequest? { didSet { latest.value = wanted } }
    /// La richiesta che vale adesso, leggibile anche dal filo che disegna: un disegno già superato non si comincia nemmeno.
    private let latest = LatestRequest()
    private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    /// Falso da quando il sistema avvisa che l'app sta per perdere il primo piano: in quel momento lo stato della scena è ancora quello di
    /// prima, e leggerlo non basterebbe (per esempio col Centro di Controllo aperto sopra).
    private var appIsActive = true
    /// Vero quando la schermata che ospita la vista è quella che si vede: lo dice chi la ospita.
    public var isScreenVisible = false { didSet { if isScreenVisible != oldValue { updateMotion() } } }
    /// Chiamata quando un disegno nuovo è in mostra (per le prove e le misure).
    public var onShown: ((DecorationArtwork?) -> Void)?

    private static let queue = DispatchQueue(label: "com.scabo.scabopdf.decorazioni", qos: .utility)

    public override init(frame: CGRect) {
        super.init(frame: frame)
        #if canImport(UIKit)
        isUserInteractionEnabled = false
        isAccessibilityElement = false
        accessibilityElementsHidden = true
        backgroundColor = .clear
        clipsToBounds = true
        layer.addSublayer(decoration)
        #else
        wantsLayer = true
        layer?.masksToBounds = true
        layer?.addSublayer(decoration)
        setAccessibilityElement(false)
        setAccessibilityHidden(true)
        #endif
        // Apple: lo stato termico va letto prima di registrarsi, altrimenti l'avviso di cambio può non arrivare (NSProcessInfo.h).
        _ = DecorationConditions.overheated
        for (center, name) in DecorationConditions.changes {
            let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                MainActor.assumeIsolated {
                    if DecorationConditions.losesFocus.contains(name) { self?.appIsActive = false }
                    if name == DecorationConditions.gainsFocus { self?.appIsActive = true }
                    self?.updateMotion()
                }
            }
            observers.append((center, token))
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) non supportato.") }

    deinit { for (center, token) in observers { center.removeObserver(token) } }

    // MARK: - Il disegno

    /// Chiede la decorazione per questa misura, queste zone calme e questo aspetto. Se è già quella in mostra non fa nulla.
    /// `nil` toglie la decorazione e libera la memoria.
    public func show(_ request: DecorationRequest?) {
        guard request != wanted else { return }
        wanted = request
        guard let request, request.level != .none else { set(nil); return }
        if let ready = Self.dividers[request] { set(ready); return }
        Self.queue.async { [weak self, latest] in
            // Ridimensionando una finestra arriva una misura a ogni fotogramma: si disegna solo quella che vale ancora.
            guard latest.value == request else { return }
            let artwork = DecorationArtwork.make(request)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    // Nel frattempo può essere cambiato qualcosa: vale solo l'ultima richiesta.
                    guard let self, self.wanted == request else { return }
                    if case .divider = request.place {
                        if Self.dividers.count >= 4 { Self.dividers.removeAll() }
                        Self.dividers[request] = artwork
                    }
                    let first = self.decoration.artwork == nil
                    self.set(artwork)
                    if first { self.fadeIn() }
                }
            }
        }
    }

    /// Il disegno subito, sul filo di chi chiama: per le prove e le fotografie.
    public func showNow(_ request: DecorationRequest) {
        wanted = request
        set(DecorationArtwork.make(request))
    }

    /// Le righe fra le sezioni già disegnate: piccole, e la tabella ricrea la loro vista a ogni aggiornamento. Così ricompaiono subito.
    private static var dividers: [DecorationRequest: DecorationArtwork] = [:]

    /// Dove la decorazione si muove, quando arriva affiora piano invece di comparire di colpo: alla prima comparsa e al ritorno da un
    /// libro, che se n'era presa la memoria. Dove sta ferma (discrete, Riduci movimento, Attenua luci lampeggianti, risparmio
    /// energetico) è subito al suo posto.
    private func fadeIn() {
        guard motionState.moves else { return }
        let a = CABasicAnimation(keyPath: "opacity")
        a.fromValue = 0
        a.toValue = 1
        a.duration = 1.2
        a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layerOfTheView?.add(a, forKey: "scabo.affiora")
    }

    private var layerOfTheView: CALayer? { layer }   // su AppKit è facoltativo

    private func set(_ artwork: DecorationArtwork?) {
        decoration.show(artwork)
        #if canImport(UIKit)
        setNeedsLayout()
        #else
        needsLayout = true
        #endif
        updateMotion()
        onShown?(artwork)
    }

    // MARK: - Il movimento

    /// Lo stato di adesso, con tutte le condizioni che possono fermare il movimento.
    public var motionState: DecorationMotionState {
        DecorationMotionState(
            level: wanted?.level ?? .none, reduceMotion: DecorationConditions.reduceMotion,
            dimFlashingLights: DecorationConditions.dimFlashingLights, lowPower: DecorationConditions.lowPower,
            overheated: DecorationConditions.overheated, appActive: isAppActive, screenVisible: isScreenVisible && isOnScreen)
    }

    public func updateMotion() {
        decoration.setBreathing(motionState.moves)
        // Si confronta con l'ultimo stato detto: anche un disegno nuovo può fermare il respiro.
        guard decoration.isBreathing != toldMotion else { return }
        toldMotion = decoration.isBreathing
        onMotionChange?(toldMotion)
    }

    private var toldMotion = false

    /// Chiamata quando la decorazione comincia a muoversi o si ferma (per il diario del Mac e per le prove: da fuori non si vede, perché
    /// la decorazione non esiste per l'accessibilità).
    public var onMotionChange: ((Bool) -> Void)?

    #if canImport(UIKit)
    private var isAppActive: Bool { appIsActive && (window?.windowScene?.activationState ?? .foregroundActive) == .foregroundActive }
    /// Sotto un foglio che non copre tutto lo schermo la schermata non sa di essere coperta (`viewDidDisappear` non arriva), ma UIKit spegne le
    /// tinte di tutto ciò che ci sta sotto: è il segno che si ascolta qui.
    private var isOnScreen: Bool { window != nil && tintAdjustmentMode != .dimmed }

    public override func tintColorDidChange() {
        super.tintColorDidChange()
        updateMotion()
    }

    public override func didMoveToWindow() {
        super.didMoveToWindow()
        updateMotion()
    }

    public override func layoutSubviews() {
        super.layoutSubviews()
        decoration.frame = layer.bounds
    }
    #else
    private var isAppActive: Bool { appIsActive && (NSApp?.isActive ?? false) }
    private var isOnScreen: Bool { window.map { $0.occlusionState.contains(.visible) } ?? false }

    /// Come UIKit: l'origine in alto a sinistra, così le zone calme hanno le stesse coordinate sulle due piattaforme.
    public override var isFlipped: Bool { true }

    public override func hitTest(_ point: NSPoint) -> NSView? { nil }

    public override var acceptsFirstResponder: Bool { false }

    public override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        updateMotion()
    }

    public override func layout() {
        super.layout()
        decoration.frame = layer?.bounds ?? bounds
    }
    #endif
}
