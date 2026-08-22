import SwiftUI
import AppKit
@preconcurrency import ScreenCaptureKit

// MARK: - Recorder Bar View

/// Compact horizontal floating bar for screen recording.
/// Reads all state from RecorderFlowController — zero business logic here.
/// Hosted inside RecorderFloatingPanel (NSPanel).
struct RecorderBarView: View {
    @State var flow: RecorderFlowController
    var onComplete: (RecordingSession) -> Void
    var onDismiss: () -> Void

    var body: some View {
        Group {
            switch flow.flowState {
            case .idle, .requestingPermission:
                permissionContent
            case .configuring, .selectingRegion:
                configContent
            case .countdown(let count):
                countdownContent(count)
            case .preparing:
                statusContent(text: "准备录制…")
            case .recording:
                recordingContent
            case .stopping:
                statusContent(text: "正在保存录屏…")
            case .completed(let session):
                Color.clear.frame(width: 0, height: 0)
                    .onAppear { onComplete(session) }
            case .failed(let message):
                failedContent(message: message)
            }
        }
        .padding(.horizontal, SB.Space.xl)
        .padding(.vertical, SB.Space.lg)
        .background(barBackground)
        .fixedSize()
        .task {
            if flow.flowState == .idle {
                await flow.requestPermission()
            }
        }
    }

    // MARK: - Permission

    private var permissionContent: some View {
        HStack(spacing: SB.Space.md) {
            ProgressView()
                .controlSize(.small)
                .tint(SB.Colors.accent)
            Text("正在请求录屏权限…")
                .font(SB.Typo.bodyMedium)
                .foregroundStyle(SB.Colors.textSecondary)
        }
    }

    // MARK: - Configuration

    private var configContent: some View {
        HStack(spacing: SB.Space.lg) {
            closeButton

            thinDivider

            SBGlassTabs(
                items: CaptureMode.allCases.map(\.displayName),
                selection: flow.captureMode.displayName
            ) { selected in
                if let mode = CaptureMode.allCases.first(where: { $0.displayName == selected }) {
                    flow.captureMode = mode
                }
            }
            .frame(width: SB.Layout.captureModeSelectorWidth)

            thinDivider

            contextArea

            thinDivider

            qualityArea

            thinDivider

            startButton
        }
    }

    @ViewBuilder
    private var contextArea: some View {
        switch flow.captureMode {
        case .display:
            sourcePicker
        case .window:
            sourcePicker
        case .region:
            regionArea
        }
    }

    private var sourcePicker: some View {
        Menu {
            if flow.captureMode == .display {
                ForEach(flow.availableDisplays, id: \.displayID) { display in
                    Button("\(display.width) \u{00D7} \(display.height)") {
                        flow.selectedDisplay = display
                    }
                }
            } else if flow.captureMode == .window {
                ForEach(flow.availableWindows, id: \.windowID) { window in
                    Button(windowLabel(window)) {
                        flow.selectedWindow = window
                    }
                }
                Divider()
                Button {
                    Task { await flow.refreshWindows() }
                } label: {
                    Label("刷新窗口", systemImage: "arrow.clockwise")
                }
            }
        } label: {
            HStack(spacing: SB.Space.sm) {
                Image(systemName: flow.captureMode == .display ? "display" : "macwindow")
                    .font(SB.Icons.sm)
                    .foregroundStyle(SB.Colors.textTertiary)
                Text(sourceLabel)
                    .font(SB.Typo.bodyMedium)
                    .foregroundStyle(SB.Colors.textPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(SB.Icons.xs)
                    .foregroundStyle(SB.Colors.textTertiary)
            }
            .padding(.horizontal, SB.Space.md)
            .padding(.vertical, SB.Space.sm)
            .background(
                RoundedRectangle(cornerRadius: SB.Radius.sm, style: .continuous)
                    .fill(SB.Glass.subtle)
            )
            .overlay(
                RoundedRectangle(cornerRadius: SB.Radius.sm, style: .continuous)
                    .strokeBorder(SB.Glass.base, lineWidth: 0.5)
            )
        }
        .menuStyle(.borderlessButton)
        .fixedSize()
    }

    @ViewBuilder
    private var regionArea: some View {
        if let region = flow.selectedRegion {
            // Clickable dimension chip — tap to re-select region
            Button {
                flow.beginRegionSelection()
            } label: {
                HStack(spacing: SB.Space.sm) {
                    Image(systemName: "rectangle.dashed")
                        .font(SB.Icons.sm)
                        .foregroundStyle(SB.Colors.accent)
                    Text("\(Int(region.width))\u{00D7}\(Int(region.height))")
                        .font(SB.Typo.monoMd)
                        .foregroundStyle(SB.Colors.textPrimary)
                }
                .padding(.horizontal, SB.Space.md)
                .padding(.vertical, SB.Space.sm)
                .background(
                    RoundedRectangle(cornerRadius: SB.Radius.sm, style: .continuous)
                        .fill(SB.Colors.accentSubtle)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: SB.Radius.sm, style: .continuous)
                        .strokeBorder(SB.Colors.accent.opacity(0.2), lineWidth: 0.5)
                )
            }
            .buttonStyle(.plain)
        } else if flow.flowState == .selectingRegion {
            // Overlay is active
            HStack(spacing: SB.Space.sm) {
                ProgressView()
                    .controlSize(.small)
                    .tint(SB.Colors.accent)
                Text("正在选择区域…")
                    .font(SB.Typo.bodyMedium)
                    .foregroundStyle(SB.Colors.textSecondary)
            }
        } else {
            // Cancelled or fallback — clickable to retry
            Button {
                flow.beginRegionSelection()
            } label: {
                HStack(spacing: SB.Space.sm) {
                    Image(systemName: "rectangle.dashed")
                        .font(SB.Icons.sm)
                        .foregroundStyle(SB.Colors.textTertiary)
                    Text("选择录制区域")
                        .font(SB.Typo.bodyMedium)
                        .foregroundStyle(SB.Colors.textSecondary)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private var startButton: some View {
        Button {
            flow.initiateRecording()
        } label: {
            HStack(spacing: SB.Space.sm) {
                Circle()
                    .fill(flow.canStart ? SB.Colors.accent : SB.Colors.textTertiary)
                    .frame(width: 8, height: 8)
                Text("开始录制")
                    .font(SB.Typo.label)
                    .foregroundStyle(SB.Colors.textPrimary)
            }
            .padding(.horizontal, SB.Space.lg)
            .padding(.vertical, SB.Space.md)
            .background(
                Capsule()
                    .fill(flow.canStart ? SB.Colors.accent : SB.Colors.textTertiary.opacity(0.3))
            )
        }
        .buttonStyle(.plain)
        .disabled(!flow.canStart)
        .accessibilityIdentifier("recorder_start_button")
    }

    private var qualityArea: some View {
        HStack(spacing: SB.Space.xs) {
            Menu {
                ForEach(RecordingResolution.allCases) { resolution in
                    Button(resolution.displayName) {
                        flow.captureResolution = resolution
                    }
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "rectangle.on.rectangle")
                        .font(SB.Icons.xs)
                    Text(flow.captureResolution.displayName)
                        .font(SB.Typo.captionMedium)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(SB.Icons.xs)
                }
                .foregroundStyle(SB.Colors.textSecondary)
                .padding(.horizontal, SB.Space.sm)
                .padding(.vertical, SB.Space.sm)
                .background(RoundedRectangle(cornerRadius: SB.Radius.sm).fill(SB.Glass.subtle))
            }
            .menuStyle(.borderlessButton)
            .accessibilityIdentifier("recorder_resolution_menu")

            Menu {
                Button("30 fps") { flow.frameRate = 30 }
                Button("60 fps") { flow.frameRate = 60 }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "speedometer")
                        .font(SB.Icons.xs)
                    Text("\(flow.frameRate) fps")
                        .font(SB.Typo.captionMedium)
                    Image(systemName: "chevron.down")
                        .font(SB.Icons.xs)
                }
                .foregroundStyle(SB.Colors.textSecondary)
                .padding(.horizontal, SB.Space.sm)
                .padding(.vertical, SB.Space.sm)
                .background(RoundedRectangle(cornerRadius: SB.Radius.sm).fill(SB.Glass.subtle))
            }
            .menuStyle(.borderlessButton)
            .accessibilityIdentifier("recorder_framerate_menu")
        }
    }

    // MARK: - Countdown

    private func countdownContent(_ count: Int) -> some View {
        HStack(spacing: SB.Space.lg) {
            Text("\(count)")
                .font(SB.Typo.counterLg)
                .foregroundStyle(SB.Colors.accent)
                .contentTransition(.numericText())
                .frame(width: 32)

            Text("将在 \(count) 秒后开始录制…")
                .font(SB.Typo.bodyMedium)
                .foregroundStyle(SB.Colors.textSecondary)
                .accessibilityIdentifier("recorder_countdown_label")

            thinDivider

            SBIconButton(icon: "xmark", size: 26) {
                flow.cancelCountdown()
            }
            .accessibilityIdentifier("recorder_cancel_countdown")
        }
        .animation(SB.Anim.countTick, value: count)
    }

    // MARK: - Recording

    private var recordingContent: some View {
        HStack(spacing: SB.Space.lg) {
            SBPulsingDot(color: SB.Colors.accent, size: 8)

            Text(sbFormatDurationPrecise(flow.recordingDuration))
                .font(SB.Typo.timerSm)
                .foregroundStyle(SB.Colors.textPrimary)
                .contentTransition(.numericText())
                .accessibilityIdentifier("recorder_duration_label")

            thinDivider

            Button {
                Task { await flow.stopRecording() }
            } label: {
                HStack(spacing: SB.Space.sm) {
                    RoundedRectangle(cornerRadius: SB.Radius.xxs)
                        .fill(SB.Colors.textPrimary)
                        .frame(width: 10, height: 10)
                        Text("停止")
                        .font(SB.Typo.label)
                        .foregroundStyle(SB.Colors.textPrimary)
                }
                .padding(.horizontal, SB.Space.lg)
                .padding(.vertical, SB.Space.md)
                .background(
                    Capsule()
                        .fill(SB.Colors.accent)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("recorder_stop_button")
        }
    }

    // MARK: - Status (preparing / stopping)

    private func statusContent(text: String) -> some View {
        HStack(spacing: SB.Space.md) {
            ProgressView()
                .controlSize(.small)
                .tint(SB.Colors.accent)
            Text(text)
                .font(SB.Typo.bodyMedium)
                .foregroundStyle(SB.Colors.textSecondary)
        }
    }

    // MARK: - Failed

    private func failedContent(message: String) -> some View {
        HStack(spacing: SB.Space.lg) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(SB.Icons.base)
                .foregroundStyle(SB.Colors.warning)

            Text(message)
                .font(SB.Typo.caption)
                .foregroundStyle(SB.Colors.textSecondary)
                .lineLimit(3)
                .frame(maxWidth: 320)

            thinDivider

            Button("打开设置") {
                flow.openScreenRecordingSettings()
            }
            .font(SB.Typo.label)
            .foregroundStyle(SB.Colors.textSecondary)
            .buttonStyle(.plain)
            .accessibilityIdentifier("recorder_open_settings_button")

            Button("重试") {
                Task { await flow.requestPermission() }
            }
            .font(SB.Typo.label)
            .foregroundStyle(SB.Colors.accent)
            .buttonStyle(.plain)
            .accessibilityIdentifier("recorder_retry_button")

            closeButton
        }
    }

    // MARK: - Shared Components

    private var closeButton: some View {
        SBIconButton(icon: "xmark", size: 26) {
            onDismiss()
        }
        .accessibilityIdentifier("recorder_close_button")
    }

    private var thinDivider: some View {
        RoundedRectangle(cornerRadius: 0.5) // sb-exempt — sub-pixel radius
            .fill(SB.Glass.base)
            .frame(width: 1, height: SB.Space.xl)
    }

    private var barBackground: some View {
        RoundedRectangle(cornerRadius: SB.Radius.xl, style: .continuous)
            .fill(.ultraThinMaterial)
            .overlay {
                RoundedRectangle(cornerRadius: SB.Radius.xl, style: .continuous)
                    .fill(SB.Colors.surfaceRaised.opacity(0.50))
            }
            .sbShadow(SB.Shadows.float)
            .overlay(
                RoundedRectangle(cornerRadius: SB.Radius.xl, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                SB.Glass.strong, // sb-exempt
                                SB.Glass.faint   // sb-exempt
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 0.5
                    )
            )
    }

    // MARK: - Helpers

    private var sourceLabel: String {
        switch flow.captureMode {
        case .display:
            if let d = flow.selectedDisplay {
                return "\(d.width) \u{00D7} \(d.height)"
            }
            return "选择屏幕"
        case .window:
            if let w = flow.selectedWindow {
                return windowLabel(w)
            }
            return "选择窗口"
        case .region:
            return "选择区域"
        }
    }

    private func windowLabel(_ window: SCWindow) -> String {
        let app = window.owningApplication?.applicationName ?? ""
        let title = window.title ?? ""
        if !app.isEmpty && !title.isEmpty {
            return "\(app) — \(title)"
        }
        return app.isEmpty ? (title.isEmpty ? "Untitled" : title) : app
    }
}
