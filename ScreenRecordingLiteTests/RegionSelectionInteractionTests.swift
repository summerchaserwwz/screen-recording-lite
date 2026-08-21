import Testing
import AppKit
@testable import ScreenRecordingLite

@MainActor
struct RegionSelectionInteractionTests {
    final class CallbackBox {
        var selectedRect: CGRect?
        var cancelCount = 0
    }

    private func makeHarness(
        screenSize: CGSize = CGSize(width: 1000, height: 800),
        callback: CallbackBox
    ) -> (view: RegionSelectionView, window: NSWindow) {
        let view = RegionSelectionView(
            frame: NSRect(origin: .zero, size: screenSize),
            screenSize: screenSize,
            initialRect: nil,
            fallbackSize: CGSize(width: 400, height: 300),
            resolution: .fullHD1080,
            frameRate: 60,
            onQualityChanged: { _, _ in },
            onSelected: { callback.selectedRect = $0 },
            onCancelled: { callback.cancelCount += 1 }
        )
        let window = NSWindow(
            contentRect: NSRect(origin: .zero, size: screenSize),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.isReleasedWhenClosed = false
        window.contentView = view
        view.frame = NSRect(origin: .zero, size: screenSize)
        view.layoutSubtreeIfNeeded()
        return (view, window)
    }

    private func mouseEvent(
        _ type: NSEvent.EventType,
        atView point: CGPoint,
        screenHeight: CGFloat,
        window: NSWindow
    ) -> NSEvent {
        NSEvent.mouseEvent(
            with: type,
            location: CGPoint(x: point.x, y: screenHeight - point.y),
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber,
            context: nil,
            eventNumber: 0,
            clickCount: 1,
            pressure: 1
        )!
    }

    private func tearDown(_ harness: (view: RegionSelectionView, window: NSWindow)) {
        harness.view.invalidate()
        harness.window.contentView = nil
        harness.window.orderOut(nil)
    }

    @Test func firstClickStartsPreviewWithoutCommitting() async {
        let callback = CallbackBox()
        let harness = makeHarness(callback: callback)
        defer { tearDown(harness) }

        harness.view.mouseDown(with: mouseEvent(.leftMouseDown, atView: CGPoint(x: 180, y: 140), screenHeight: 800, window: harness.window))
        harness.view.mouseMoved(with: mouseEvent(.mouseMoved, atView: CGPoint(x: 620, y: 500), screenHeight: 800, window: harness.window))

        #expect(callback.selectedRect == nil)
    }

    @Test func secondClickLocksThePreviewUntilExplicitConfirmation() async {
        let callback = CallbackBox()
        let harness = makeHarness(callback: callback)
        defer { tearDown(harness) }

        let start = CGPoint(x: 180, y: 140)
        let end = CGPoint(x: 620, y: 500)
        harness.view.mouseDown(with: mouseEvent(.leftMouseDown, atView: start, screenHeight: 800, window: harness.window))
        harness.view.mouseMoved(with: mouseEvent(.mouseMoved, atView: end, screenHeight: 800, window: harness.window))
        harness.view.mouseDown(with: mouseEvent(.leftMouseDown, atView: end, screenHeight: 800, window: harness.window))
        try? await Task.sleep(for: .milliseconds(20))

        #expect(callback.selectedRect == nil)
        harness.view.subviews
            .compactMap { $0 as? NSButton }
            .first { $0.accessibilityIdentifier() == "region_confirm_button" }?
            .performClick()
        try? await Task.sleep(for: .milliseconds(20))

        #expect(callback.selectedRect != nil)
        #expect(abs((callback.selectedRect?.minX ?? 0) - 180) < 1)
        #expect(abs((callback.selectedRect?.minY ?? 0) - 140) < 1)
        #expect(abs((callback.selectedRect?.width ?? 0) - 440) < 1)
        #expect(abs((callback.selectedRect?.height ?? 0) - 360) < 1)
    }

    @Test func reverseCornerSelectionNormalizesRect() async {
        let callback = CallbackBox()
        let harness = makeHarness(callback: callback)
        defer { tearDown(harness) }

        let start = CGPoint(x: 620, y: 500)
        let end = CGPoint(x: 180, y: 140)
        harness.view.mouseDown(with: mouseEvent(.leftMouseDown, atView: start, screenHeight: 800, window: harness.window))
        harness.view.mouseMoved(with: mouseEvent(.mouseMoved, atView: end, screenHeight: 800, window: harness.window))
        harness.view.mouseDown(with: mouseEvent(.leftMouseDown, atView: end, screenHeight: 800, window: harness.window))
        harness.view.subviews
            .compactMap { $0 as? NSButton }
            .first { $0.accessibilityIdentifier() == "region_confirm_button" }?
            .performClick()
        try? await Task.sleep(for: .milliseconds(20))

        #expect(abs((callback.selectedRect?.minX ?? 0) - 180) < 1)
        #expect(abs((callback.selectedRect?.minY ?? 0) - 140) < 1)
    }

    @Test func confirmAndCancelButtonsAreVisible() {
        let callback = CallbackBox()
        let harness = makeHarness(callback: callback)
        defer { tearDown(harness) }

        let buttons = harness.view.subviews.compactMap { $0 as? NSButton }
        #expect(buttons.contains { $0.accessibilityIdentifier() == "region_confirm_button" })
        #expect(buttons.contains { $0.accessibilityIdentifier() == "region_cancel_button" })
    }

    @Test func selectionQualityControlsAreVisible() {
        let callback = CallbackBox()
        let harness = makeHarness(callback: callback)
        defer { tearDown(harness) }

        let stack = harness.view.subviews.compactMap { $0 as? NSStackView }.first
        let controls = stack?.arrangedSubviews.compactMap { $0 as? NSPopUpButton } ?? []
        #expect(controls.contains { $0.accessibilityIdentifier() == "region_resolution_menu" })
        #expect(controls.contains { $0.accessibilityIdentifier() == "region_framerate_menu" })
    }

    @Test func escapeCancelsWithoutCommitting() async {
        let callback = CallbackBox()
        let harness = makeHarness(callback: callback)
        defer { tearDown(harness) }

        let event = NSEvent.keyEvent(
            with: .keyDown,
            location: .zero,
            modifierFlags: [],
            timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: harness.window.windowNumber,
            context: nil,
            characters: "\u{1B}",
            charactersIgnoringModifiers: "\u{1B}",
            isARepeat: false,
            keyCode: 53
        )!
        harness.view.keyDown(with: event)
        try? await Task.sleep(for: .milliseconds(20))

        #expect(callback.selectedRect == nil)
        #expect(callback.cancelCount == 1)
    }
}
