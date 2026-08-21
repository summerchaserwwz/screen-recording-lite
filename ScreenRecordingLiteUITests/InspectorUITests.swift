import XCTest

final class InspectorUITests: ScreenRecordingLiteUITestCase {

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Segment Inspector
    // ─────────────────────────────────────────────────────────────────

    @MainActor
    func testSegmentInspectorShowsAllControls() throws {
        let app = launchApp(mode: "editor_selected")

        // Segment inspector should appear (pre-selected in fallback mode).
        // Detect via unique content: "Duration" label only appears in segment inspector.
        XCTAssertTrue(
            app.staticTexts["片段时长"].waitForExistence(timeout: 10),
            "Segment inspector should appear when a segment is selected")

        // Speed section
        XCTAssertTrue(app.staticTexts["播放速度"].exists, "Speed label")

        // Speed quick tabs (SBGlassTabs → buttons)
        XCTAssertTrue(app.buttons["0.5x"].exists, "0.5x speed option")
        XCTAssertTrue(app.buttons["1x"].exists, "1x speed option")
        XCTAssertTrue(app.buttons["2x"].exists, "2x speed option")
        XCTAssertTrue(app.buttons["4x"].exists, "4x speed option")

        // Custom speed slider
        XCTAssertTrue(app.staticTexts["自定义"].exists, "Custom speed slider label")

        // Enabled toggle
        XCTAssertTrue(app.staticTexts["保留片段"].exists, "Enabled toggle label")

        // Dismiss button (leaf ID, no longer overridden by parent container)
        XCTAssertTrue(app.buttons["inspector_dismiss_button"].exists, "Dismiss button")
    }

    @MainActor
    func testSegmentInspectorDismiss() throws {
        let app = launchApp(mode: "editor_selected")

        // Wait for inspector content
        XCTAssertTrue(app.staticTexts["片段时长"].waitForExistence(timeout: 10))

        app.buttons["inspector_dismiss_button"].tap()

        // Inspector should disappear — "Duration" label goes away
        let gone = NSPredicate(format: "exists == false")
        expectation(for: gone, evaluatedWith: app.staticTexts["片段时长"])
        waitForExpectations(timeout: 5)
    }

    // ─────────────────────────────────────────────────────────────────
    // MARK: - Future: Annotations Inspector (Tier 3)
    // ─────────────────────────────────────────────────────────────────

    // TODO: testAnnotationInspectorShowsControls — when annotations ship
    // Would appear when tapping an annotation overlay on the preview
}
