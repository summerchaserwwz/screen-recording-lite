import AppKit
import SwiftUI
import os

private let regionLog = Logger(subsystem: "com.screenrecordinglite.app", category: "RegionSelect")

// MARK: - Persisted Region Rect

enum RegionDefaults {
    static let widthKey = "RegionSelection.lastWidth"
    static let heightKey = "RegionSelection.lastHeight"
    static let xKey = "RegionSelection.lastX"
    static let yKey = "RegionSelection.lastY"
    /// Tracks which screen the rect was saved on (by screen.frame description)
    static let screenKey = "RegionSelection.lastScreenFrame"

    static let defaultSize = CGSize(width: 1280, height: 720)

    /// Full rect (position + size) persisted from last session.
    /// Returns nil if no valid rect was previously saved.
    static var lastRect: CGRect? {
        get {
            let w = UserDefaults.standard.double(forKey: widthKey)
            let h = UserDefaults.standard.double(forKey: heightKey)
            guard w >= 100, h >= 100 else { return nil }
            let x = UserDefaults.standard.double(forKey: xKey)
            let y = UserDefaults.standard.double(forKey: yKey)
            return CGRect(x: x, y: y, width: w, height: h)
        }
        set {
            if let rect = newValue {
                UserDefaults.standard.set(rect.origin.x, forKey: xKey)
                UserDefaults.standard.set(rect.origin.y, forKey: yKey)
                UserDefaults.standard.set(rect.size.width, forKey: widthKey)
                UserDefaults.standard.set(rect.size.height, forKey: heightKey)
            } else {
                UserDefaults.standard.removeObject(forKey: xKey)
                UserDefaults.standard.removeObject(forKey: yKey)
                UserDefaults.standard.removeObject(forKey: widthKey)
                UserDefaults.standard.removeObject(forKey: heightKey)
            }
        }
    }

    /// The size to use when no saved rect exists, or as a fallback.
    static var lastSize: CGSize {
        lastRect?.size ?? defaultSize
    }

    static var lastScreenFrame: String? {
        get { UserDefaults.standard.string(forKey: screenKey) }
        set { UserDefaults.standard.set(newValue, forKey: screenKey) }
    }
}

// MARK: - Region Selector Manager

@Observable
final class RegionSelectorManager {
    private var overlayWindows: [RegionSelectionWindow] = []
    private var onRegionSelected: ((CGRect, NSScreen) -> Void)?
    private var onCancelledCallback: (() -> Void)?
    private var selectionResolution: RecordingResolution = .native
    private var selectionFrameRate: Int = 60
    private var onQualityChanged: ((RecordingResolution, Int) -> Void)?

    func configureSelectionQuality(
        resolution: RecordingResolution,
        frameRate: Int,
        onChanged: @escaping (RecordingResolution, Int) -> Void
    ) {
        selectionResolution = resolution
        selectionFrameRate = frameRate
        onQualityChanged = onChanged
    }

    /// Show region selection overlay on all screens.
    /// - Parameters:
    ///   - onSelected: Called with the screen-coordinate rect and the screen it was drawn on.
    ///   - onCancelled: Called when the user cancels (Escape) or selection is programmatically dismissed.
    func startSelection(onSelected: @escaping (CGRect, NSScreen) -> Void, onCancelled: (() -> Void)? = nil) {
        forceClose()
        onRegionSelected = onSelected
        onCancelledCallback = onCancelled

        let savedRect = RegionDefaults.lastRect

        for screen in NSScreen.screens {
            let window = RegionSelectionWindow(
                screen: screen,
                initialRect: savedRect,
                fallbackSize: RegionDefaults.defaultSize,
                resolution: selectionResolution,
                frameRate: selectionFrameRate,
                onQualityChanged: { [weak self] resolution, frameRate in
                    self?.selectionResolution = resolution
                    self?.selectionFrameRate = frameRate
                    self?.onQualityChanged?(resolution, frameRate)
                },
                onSelected: { [weak self] rect in
                    self?.handleSelection(rect, from: screen)
                },
                onCancelled: { [weak self] in
                    guard let self, !self.overlayWindows.isEmpty else { return }
                    let cb = self.onCancelledCallback
                    self.onRegionSelected = nil
                    self.onCancelledCallback = nil
                    self.teardownWindows()
                    cb?()
                }
            )
            overlayWindows.append(window)
        }

        // Order all windows front (orderFrontRegardless ensures visibility
        // even on non-primary screens), then make the mouse-screen window key.
        let mouseLocation = NSEvent.mouseLocation
        var keyWindow: RegionSelectionWindow?
        for (i, window) in overlayWindows.enumerated() {
            window.orderFrontRegardless()
            if NSScreen.screens.indices.contains(i) {
                let screen = NSScreen.screens[i]
                if screen.frame.contains(mouseLocation) {
                    keyWindow = window
                }
            }
        }
        (keyWindow ?? overlayWindows.first)?.makeKey()
    }

    /// Programmatically cancel the selection. Fires the onCancelled callback.
    func cancelSelection() {
        guard !overlayWindows.isEmpty else { return }
        let cb = onCancelledCallback
        onRegionSelected = nil
        onCancelledCallback = nil
        onQualityChanged = nil
        teardownWindows()
        cb?()
    }

    /// Close all overlays without firing any callbacks. Used during teardown.
    func forceClose() {
        onRegionSelected = nil
        onCancelledCallback = nil
        teardownWindows()
    }

    // MARK: - Private

    private func teardownWindows() {
        let windows = overlayWindows
        overlayWindows.removeAll()

        for window in windows {
            (window.contentView as? RegionSelectionView)?.invalidate()
            window.ignoresMouseEvents = true
            window.close()
        }
    }

    private func handleSelection(_ viewRect: CGRect, from screen: NSScreen) {
        // viewRect is display-relative top-left coords (view is flipped).
        // SCStreamConfiguration.sourceRect uses the SAME coordinate system
        // (display coordinates, top-left origin). Pass viewRect directly — no Y-flip.
        RegionDefaults.lastRect = viewRect
        RegionDefaults.lastScreenFrame = screen.frame.debugDescription

        regionLog.info("""
        [REGION] handleSelection:
          viewRect=\(viewRect.debugDescription)
          screen.frame=\(screen.frame.debugDescription)
          screen.backingScaleFactor=\(screen.backingScaleFactor)
          (passing viewRect directly — display-relative top-left for SCK)
        """)

        let callback = onRegionSelected
        onRegionSelected = nil
        onCancelledCallback = nil
        teardownWindows()
        callback?(viewRect, screen)
    }
}

// MARK: - Region Selection Window

final class RegionSelectionWindow: NSWindow {

    init(
        screen: NSScreen,
        initialRect: CGRect?,
        fallbackSize: CGSize,
        resolution: RecordingResolution = .native,
        frameRate: Int = 60,
        onQualityChanged: @escaping (RecordingResolution, Int) -> Void = { _, _ in },
        onSelected: @escaping (CGRect) -> Void,
        onCancelled: @escaping () -> Void
    ) {
        super.init(
            contentRect: screen.frame,
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        isReleasedWhenClosed = false
        level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
        // The selection UI must stay out of the recorded video. For the
        // explicit showcase harness only, allow system screenshots to include
        // it so documentation can show the complete selection experience.
        let showcaseMode = ProcessInfo.processInfo.environment["SCREEN_RECORDING_LITE_UI_TEST_MODE"] == "recorder_region_overlay"
            || (CommandLine.arguments.firstIndex(of: "--ui-test-mode").map { index in
                CommandLine.arguments.indices.contains(index + 1) && CommandLine.arguments[index + 1] == "recorder_region_overlay"
            } ?? false)
        sharingType = showcaseMode ? .readOnly : .none
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        hidesOnDeactivate = false
        ignoresMouseEvents = false
        collectionBehavior = [.canJoinAllSpaces, .stationary]
        acceptsMouseMovedEvents = true

        let selectionView = RegionSelectionView(
            frame: NSRect(origin: .zero, size: screen.frame.size),
            screenSize: screen.frame.size,
            initialRect: initialRect,
            fallbackSize: fallbackSize,
            resolution: resolution,
            frameRate: frameRate,
            onQualityChanged: onQualityChanged,
            onSelected: onSelected,
            onCancelled: onCancelled
        )
        contentView = selectionView
        setFrame(screen.frame, display: true)
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

// MARK: - Drag Handle

private enum DragHandle: CaseIterable {
    case topLeft, topRight, bottomLeft, bottomRight
    case top, bottom, left, right

    var cursor: NSCursor {
        switch self {
        case .topLeft, .bottomRight: return .crosshair
        case .topRight, .bottomLeft: return .crosshair
        case .top, .bottom: return .resizeUpDown
        case .left, .right: return .resizeLeftRight
        }
    }
}

// MARK: - Region Selection View

final class RegionSelectionView: NSView {
    private enum SelectionPhase: Equatable {
        case waitingForStart
        case previewing
        case readyToConfirm
    }

    private var selectionRect: CGRect
    private let screenSize: CGSize
    private var onSelected: ((CGRect) -> Void)?
    private var onCancelled: (() -> Void)?
    private var onQualityChanged: ((RecordingResolution, Int) -> Void)?
    private var phase: SelectionPhase = .waitingForStart
    private var selectionStart: CGPoint?
    private var cancelButton: NSButton?
    private var confirmButton: NSButton?
    private var qualityStack: NSStackView?
    private var resolutionPopup: NSPopUpButton?
    private var frameRatePopup: NSPopUpButton?

    private var isInvalidated = false

    // Drag state
    private var activeHandle: DragHandle?
    private var isDraggingBody = false
    private var dragStartPoint: NSPoint = .zero
    private var dragStartRect: CGRect = .zero

    // Visual constants
    private let handleSize: CGFloat = 10
    private let edgeBand: CGFloat = 16
    private let overlayColor = NSColor(calibratedWhite: 0.04, alpha: 0.58) // sb-exempt — CGContext drawing
    private let accentColor = SB.Colors.accentNS
    private let accentFillColor = SB.Colors.accentNS.withAlphaComponent(0.05)
    private let dimensionFont = NSFont.monospacedSystemFont(ofSize: 12, weight: .medium)
    private let hintFont = NSFont.systemFont(ofSize: 14, weight: .semibold)
    private let labelBgColor = NSColor.black.withAlphaComponent(0.75) // sb-exempt — CGContext drawing

    init(
        frame: NSRect,
        screenSize: CGSize,
        initialRect: CGRect?,
        fallbackSize: CGSize,
        resolution: RecordingResolution,
        frameRate: Int,
        onQualityChanged: @escaping (RecordingResolution, Int) -> Void,
        onSelected: @escaping (CGRect) -> Void,
        onCancelled: @escaping () -> Void
    ) {
        if let saved = initialRect,
           saved.width >= 100, saved.height >= 100,
           saved.maxX <= screenSize.width, saved.maxY <= screenSize.height,
           saved.origin.x >= 0, saved.origin.y >= 0 {
            // Restore exact saved position + size
            self.selectionRect = saved
        } else {
            // No saved rect, or it doesn't fit this screen — center with fallback size
            let w = min(fallbackSize.width, screenSize.width - 40)
            let h = min(fallbackSize.height, screenSize.height - 40)
            self.selectionRect = CGRect(
                x: (screenSize.width - w) / 2,
                y: (screenSize.height - h) / 2,
                width: w,
                height: h
            )
        }
        self.screenSize = screenSize
        self.onSelected = onSelected
        self.onCancelled = onCancelled
        self.onQualityChanged = onQualityChanged
        super.init(frame: frame)

        let qualityTitle = NSTextField(labelWithString: "录制质量")
        qualityTitle.font = NSFont.systemFont(ofSize: 12, weight: .semibold)
        qualityTitle.textColor = .white

        let resolutionMenu = NSPopUpButton(frame: .zero, pullsDown: false)
        resolutionMenu.addItems(withTitles: RecordingResolution.allCases.map(\.displayName))
        resolutionMenu.selectItem(withTitle: resolution.displayName)
        resolutionMenu.controlSize = .small
        resolutionMenu.target = self
        resolutionMenu.action = #selector(selectionQualityChanged(_:))
        resolutionMenu.setAccessibilityIdentifier("region_resolution_menu")

        let fpsMenu = NSPopUpButton(frame: .zero, pullsDown: false)
        fpsMenu.addItems(withTitles: ["30 fps", "60 fps"])
        fpsMenu.selectItem(withTitle: "\(frameRate) fps")
        fpsMenu.controlSize = .small
        fpsMenu.target = self
        fpsMenu.action = #selector(selectionQualityChanged(_:))
        fpsMenu.setAccessibilityIdentifier("region_framerate_menu")

        let stack = NSStackView(views: [qualityTitle, resolutionMenu, fpsMenu])
        stack.orientation = .horizontal
        stack.alignment = .centerY
        stack.spacing = 8
        stack.edgeInsets = NSEdgeInsets(top: 7, left: 10, bottom: 7, right: 10)
        stack.wantsLayer = true
        stack.layer?.cornerRadius = 8
        stack.layer?.backgroundColor = NSColor.black.withAlphaComponent(0.78).cgColor
        qualityStack = stack
        resolutionPopup = resolutionMenu
        frameRatePopup = fpsMenu
        addSubview(stack)

        let cancel = NSButton(title: "× 取消", target: self, action: #selector(cancelSelection))
        cancel.bezelStyle = .rounded
        cancel.font = NSFont.systemFont(ofSize: 13, weight: .medium)
        cancel.setAccessibilityIdentifier("region_cancel_button")

        let confirm = NSButton(title: "✓ 确定", target: self, action: #selector(confirmSelection))
        confirm.bezelStyle = .rounded
        confirm.font = NSFont.systemFont(ofSize: 13, weight: .semibold)
        confirm.contentTintColor = accentColor
        confirm.setAccessibilityIdentifier("region_confirm_button")

        cancelButton = cancel
        confirmButton = confirm
        addSubview(cancel)
        addSubview(confirm)
        updateActionButtons()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    func invalidate() {
        isInvalidated = true
        onSelected = nil
        onCancelled = nil
    }

    override var acceptsFirstResponder: Bool { !isInvalidated }
    override var isFlipped: Bool { true }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        if !isInvalidated {
            window?.makeFirstResponder(self)
        }
    }

    override func layout() {
        super.layout()
        qualityStack?.frame = CGRect(x: 24, y: 18, width: min(430, bounds.width - 48), height: 34)
        let buttonSize = CGSize(width: 84, height: 32)
        let gap: CGFloat = 10
        let totalWidth = buttonSize.width * 2 + gap
        let originX = bounds.midX - totalWidth / 2
        let originY = bounds.height - buttonSize.height - 26
        cancelButton?.frame = CGRect(x: originX, y: originY, width: buttonSize.width, height: buttonSize.height)
        confirmButton?.frame = CGRect(x: originX + buttonSize.width + gap, y: originY, width: buttonSize.width, height: buttonSize.height)
    }

    @objc private func cancelSelection() {
        guard !isInvalidated else { return }
        isInvalidated = true
        let callback = onCancelled
        onSelected = nil
        onCancelled = nil
        DispatchQueue.main.async { callback?() }
    }

    @objc private func confirmSelection() {
        guard !isInvalidated else { return }
        guard phase == .readyToConfirm else {
            NSSound.beep()
            return
        }
        guard selectionRect.width >= 100, selectionRect.height >= 100 else {
            NSSound.beep()
            return
        }
        isInvalidated = true
        let callback = onSelected
        let rect = selectionRect
        onSelected = nil
        onCancelled = nil
        DispatchQueue.main.async { callback?(rect) }
    }

    @objc private func selectionQualityChanged(_ sender: NSPopUpButton) {
        guard let resolutionTitle = resolutionPopup?.titleOfSelectedItem,
              let resolution = RecordingResolution.allCases.first(where: { $0.displayName == resolutionTitle }),
              let fpsTitle = frameRatePopup?.titleOfSelectedItem,
              let frameRate = Int(fpsTitle.split(separator: " ").first ?? "60") else { return }
        onQualityChanged?(resolution, frameRate)
    }

    // MARK: - Edge-Band Hit Testing

    /// Detects which resize handle (or edge) the point is near.
    /// Uses full edge bands instead of point-based midpoint hit zones,
    /// so the ENTIRE bottom/top/left/right edge is a resize zone.
    /// Returns nil only when the point is deep inside (move zone) or far outside.
    private func handleAt(_ point: NSPoint) -> DragHandle? {
        let r = selectionRect

        // Point must be within the expanded rect (edge band extends outside too)
        let expanded = r.insetBy(dx: -edgeBand, dy: -edgeBand)
        guard expanded.contains(point) else { return nil }

        let nearLeft   = abs(point.x - r.minX) < edgeBand
        let nearRight  = abs(point.x - r.maxX) < edgeBand
        let nearTop    = abs(point.y - r.minY) < edgeBand
        let nearBottom = abs(point.y - r.maxY) < edgeBand

        // Corners: intersection of two edge bands
        if nearTop && nearLeft     { return .topLeft }
        if nearTop && nearRight    { return .topRight }
        if nearBottom && nearLeft  { return .bottomLeft }
        if nearBottom && nearRight { return .bottomRight }

        // Full edges
        if nearTop    { return .top }
        if nearBottom { return .bottom }
        if nearLeft   { return .left }
        if nearRight  { return .right }

        return nil // deep inside — body move zone
    }

    // MARK: - Mouse Handling

    override func mouseDown(with event: NSEvent) {
        guard !isInvalidated else { return }
        let point = convert(event.locationInWindow, from: nil)
        switch phase {
        case .waitingForStart:
            selectionStart = point
            selectionRect = CGRect(origin: point, size: .zero)
            phase = .previewing
            updateActionButtons()
            needsDisplay = true
        case .previewing:
            updatePreview(at: point)
            if selectionRect.width >= 100, selectionRect.height >= 100 {
                // The second click only locks the preview. The user must
                // explicitly confirm so the mask and dashed boundary remain
                // visible long enough to verify the selected region.
                phase = .readyToConfirm
                updateActionButtons()
                needsDisplay = true
            } else {
                NSSound.beep()
            }
        case .readyToConfirm:
            // Keep the verified rectangle stable until the user confirms it.
            // Escape can still cancel and Return can still confirm.
            break
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard !isInvalidated else { return }
        let point = convert(event.locationInWindow, from: nil)
        if phase == .previewing { updatePreview(at: point) }
    }

    override func mouseUp(with event: NSEvent) {
        // Selection is intentionally click-click. Mouse-up does not commit.
    }

    override func mouseMoved(with event: NSEvent) {
        guard !isInvalidated, window != nil else { return }
        let point = convert(event.locationInWindow, from: nil)
        if phase == .previewing { updatePreview(at: point) }
        NSCursor.crosshair.set()
    }

    private func updatePreview(at point: CGPoint) {
        guard let start = selectionStart else { return }
        selectionRect = makeRect(from: start, to: point)
        updateActionButtons()
        needsDisplay = true
    }

    private func makeRect(from start: CGPoint, to end: CGPoint) -> CGRect {
        let minX = max(0, min(start.x, end.x))
        let minY = max(0, min(start.y, end.y))
        let maxX = min(screenSize.width, max(start.x, end.x))
        let maxY = min(screenSize.height, max(start.y, end.y))
        return CGRect(x: minX, y: minY, width: max(0, maxX - minX), height: max(0, maxY - minY))
    }

    override func keyDown(with event: NSEvent) {
        guard !isInvalidated else { return }
        switch event.keyCode {
        case 53: // Escape
            cancelSelection()
        case 36, 76: // Enter / numpad Enter
            confirmSelection()
        default:
            break
        }
    }

    // MARK: - Drawing

    override func draw(_ dirtyRect: NSRect) {
        guard !isInvalidated else { return }
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }

        let r = selectionRect

        let hasSelection = phase != .waitingForStart && (r.width > 0 || r.height > 0)

        // Dim overlay with a punched-out live selection.
        ctx.setFillColor(overlayColor.cgColor)
        ctx.addRect(bounds)
        if hasSelection {
            ctx.addRect(r)
            ctx.fillPath(using: .evenOdd)
        } else {
            ctx.fillPath()
        }

        guard hasSelection else {
            drawInstructionBanner("第 1 步  ·  点击左上角开始框选", in: ctx)
            return
        }

        // Light accent fill inside the live selection.
        ctx.setFillColor(accentFillColor.cgColor)
        ctx.fill(r)

        // High-contrast dashed selection border.
        ctx.setStrokeColor(accentColor.cgColor)
        ctx.setLineWidth(2.5)
        ctx.setLineDash(phase: 0, lengths: [7, 4])
        ctx.stroke(r)
        ctx.setLineDash(phase: 0, lengths: [])

        // Grid lines (rule of thirds)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.1).cgColor)
        ctx.setLineWidth(0.5)
        let thirdW = r.width / 3
        let thirdH = r.height / 3
        for i in 1...2 {
            let x = r.origin.x + thirdW * CGFloat(i)
            ctx.move(to: CGPoint(x: x, y: r.minY))
            ctx.addLine(to: CGPoint(x: x, y: r.maxY))
            let y = r.origin.y + thirdH * CGFloat(i)
            ctx.move(to: CGPoint(x: r.minX, y: y))
            ctx.addLine(to: CGPoint(x: r.maxX, y: y))
        }
        ctx.strokePath()

        if r.width >= 100, r.height >= 100 {
            drawHandles(in: ctx)
        }

        let dimText = "\(Int(r.width)) \u{00D7} \(Int(r.height))"
        let dimensionY = r.maxY + 12 + 30 <= bounds.height - 92
            ? r.maxY + 12
            : max(72, r.minY - 38)
        drawLabel(dimText, centerX: r.midX, y: dimensionY, in: ctx)

        let hint: String
        switch phase {
        case .waitingForStart:
            hint = "第 1 步  ·  点击左上角开始框选"
        case .previewing:
            hint = "第 2 步  ·  移动鼠标实时预览，点击右下角完成选区"
        case .readyToConfirm:
            hint = "选区已生成  ·  点击「✓ 确定」保存，或按 Return"
        }
        drawInstructionBanner(hint, in: ctx)
    }

    private func updateActionButtons() {
        confirmButton?.isEnabled = phase == .readyToConfirm
            && selectionRect.width >= 100
            && selectionRect.height >= 100
    }

    private func drawInstructionBanner(_ text: String, in ctx: CGContext) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: hintFont,
            .foregroundColor: NSColor.white
        ]
        let string = NSAttributedString(string: text, attributes: attrs)
        let horizontalPadding: CGFloat = 18
        let maxWidth = max(220, min(bounds.width - 48, 700))
        let measuredWidth = min(maxWidth, string.size().width + horizontalPadding * 2)
        let rect = CGRect(x: bounds.midX - measuredWidth / 2, y: 68, width: measuredWidth, height: 38)
        let path = NSBezierPath(roundedRect: rect, xRadius: 19, yRadius: 19)

        ctx.saveGState()
        ctx.setFillColor(NSColor.black.withAlphaComponent(0.86).cgColor)
        ctx.setStrokeColor(NSColor.white.withAlphaComponent(0.22).cgColor)
        ctx.setLineWidth(1)
        path.fill()
        path.stroke()
        ctx.restoreGState()

        string.draw(at: NSPoint(x: rect.minX + horizontalPadding, y: rect.minY + 10))
    }

    private func drawHandles(in ctx: CGContext) {
        let r = selectionRect
        let hs = handleSize

        // Corner handles (accent color, larger)
        let corners: [(CGFloat, CGFloat)] = [
            (r.minX, r.minY), (r.maxX, r.minY),
            (r.minX, r.maxY), (r.maxX, r.maxY)
        ]

        // Edge midpoint handles (white, smaller — visual cues for full-edge resize)
        let edges: [(CGFloat, CGFloat)] = [
            (r.midX, r.minY), (r.midX, r.maxY),
            (r.minX, r.midY), (r.maxX, r.midY)
        ]

        ctx.setFillColor(accentColor.cgColor)
        for (cx, cy) in corners {
            let rect = CGRect(x: cx - hs / 2, y: cy - hs / 2, width: hs, height: hs)
            ctx.fill(rect)
        }

        let es = hs * 0.7
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.8).cgColor)
        for (cx, cy) in edges {
            let rect = CGRect(x: cx - es / 2, y: cy - es / 2, width: es, height: es)
            ctx.fill(rect)
        }
    }

    private func drawLabel(_ text: String, centerX: CGFloat, y: CGFloat, in ctx: CGContext, font: NSFont? = nil) {
        let usedFont = font ?? dimensionFont
        let attrs: [NSAttributedString.Key: Any] = [
            .font: usedFont,
            .foregroundColor: NSColor.white
        ]
        let str = NSAttributedString(string: text, attributes: attrs)
        let size = str.size()
        let pad: CGFloat = 8
        let bgW = size.width + pad * 2
        let bgH = size.height + pad

        let bgRect = CGRect(x: centerX - bgW / 2, y: y, width: bgW, height: bgH)
        let path = NSBezierPath(roundedRect: bgRect, xRadius: bgH / 2, yRadius: bgH / 2)
        ctx.saveGState()
        labelBgColor.setFill()
        path.fill()
        ctx.restoreGState()

        str.draw(at: NSPoint(x: bgRect.minX + pad, y: bgRect.minY + (bgH - size.height) / 2))
    }

#if DEBUG
    /// Expose internal selection rect for test diagnostics
    var _selectionRectForTesting: CGRect { selectionRect }
#endif

    private func clampToScreen(_ rect: CGRect) -> CGRect {
        var r = rect
        r.origin.x = max(0, r.origin.x)
        r.origin.y = max(0, r.origin.y)
        if r.maxX > screenSize.width { r.size.width = screenSize.width - r.origin.x }
        if r.maxY > screenSize.height { r.size.height = screenSize.height - r.origin.y }
        return r
    }
}
