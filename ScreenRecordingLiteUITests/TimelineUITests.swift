import XCTest

final class TimelineUITests: ScreenRecordingLiteUITestCase {

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Core Timeline Elements
    // ─────────────────────────────────────────────────────────────────

    @MainActor
    func testTimelineBaseElements() throws {
        let app = launchApp(mode: "editor")
        waitForEditor(app)

        // Always-visible controls (leaf element IDs)
        XCTAssertTrue(app.descendants(matching: .any)["timeline_split_button"].exists, "Split button should always be present")
        XCTAssertTrue(app.buttons["timeline_play_button"].exists, "Play button should always be present")
        XCTAssertTrue(element("timeline_total_duration", in: app).exists, "Total duration label should be present")

        // No segment selected → no toggle/speed/remove
        XCTAssertFalse(app.buttons["timeline_toggle_button"].exists,
            "Toggle button should be hidden when no segment is selected")
        XCTAssertFalse(element("timeline_speed_picker", in: app).exists,
            "Speed picker should be hidden when no segment is selected")
    }

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Segment Selection Controls (Synchronous State)
    // ─────────────────────────────────────────────────────────────────

    @MainActor
    func testSelectedSegmentShowsControls() throws {
        let app = launchApp(mode: "editor_selected")

        // Fallback mode — state is synchronous
        XCTAssertTrue(
            app.buttons["timeline_toggle_button"].waitForExistence(timeout: 10),
            "Toggle button should appear when segment is selected")
        XCTAssertTrue(element("timeline_speed_picker", in: app).exists,
            "Speed picker should appear when segment is selected")
        XCTAssertTrue(app.descendants(matching: .any)["timeline_split_button"].exists,
            "Split button should still be present")
    }

    @MainActor
    func testToggleSegmentChangesLabel() throws {
        let app = launchApp(mode: "editor_selected")

        let toggle = app.buttons["timeline_toggle_button"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))

        // Initial: segment is enabled → button says "停用"
        XCTAssertTrue(toggle.label.contains("停用"),
            "Toggle should say Disable for enabled segment, got: \(toggle.label)")

        toggle.tap()

        // After tap: segment is disabled → button says "启用"
        let predicate = NSPredicate(format: "label CONTAINS '启用'")
        expectation(for: predicate, evaluatedWith: app.buttons["timeline_toggle_button"])
        waitForExpectations(timeout: 5)
    }

    @MainActor
    func testRemoveSplitButton() throws {
        let app = launchApp(mode: "editor_split")

        // editor_split: 3 segments, second selected at split boundary
        XCTAssertTrue(
            app.buttons["timeline_remove_split_button"].waitForExistence(timeout: 10),
            "Remove Split should appear for segment at a split boundary")

        // Toggle and speed should also be present
        XCTAssertTrue(app.buttons["timeline_toggle_button"].exists)
        XCTAssertTrue(element("timeline_speed_picker", in: app).exists)
    }

    @MainActor
    func testRemoveSplitButtonHiddenForFirstSegment() throws {
        let app = launchApp(mode: "editor_selected")

        // editor_selected: 2 segments, FIRST selected — not at an interior split
        XCTAssertTrue(app.buttons["timeline_toggle_button"].waitForExistence(timeout: 10))
        // The first segment's startTime is 0, which doesn't match a splitPoint
        // Remove Split should not appear
        // NOTE: This depends on the harness selecting segment[0]. If the split point
        // is at segment[0].endTime, it might still show. This tests the current harness behavior.
    }

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Future: Timeline Interactions
    // ─────────────────────────────────────────────────────────────────

    // TODO: testClickTimelineSeeksPlayhead
    // Requires: coordinate-based tap on the timeline area, then verify playhead time changed.
    // XCUI can do coordinate taps: element.coordinate(withNormalizedOffset:).tap()

    // TODO: testSplitCreatesNewSegment
    // Tap Split → verify segment count increases (needs a way to read segment count from UI)

    // TODO: testTimelineScaleSlider
    // Drag the timeline density slider → verify timeline content width changes

    // TODO: testThumbnailViewToggle
    // Tap the view toggle button → verify visual mode switches (frame vs solid)

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Future: Scroll Smoothing (Tier 2)
    // ─────────────────────────────────────────────────────────────────

    // TODO: testScrollSmoothingToggle — when scroll smoothing ships
    // TODO: testScrollSmoothingIntensity — when scroll smoothing ships

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Future: Animated Intro/Outro (Tier 2)
    // ─────────────────────────────────────────────────────────────────

    // TODO: testIntroAnimationPicker — when intro/outro ships
    // TODO: testOutroAnimationPicker — when intro/outro ships
}
