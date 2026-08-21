import SwiftUI
import AVFoundation
import AppKit

/// 单视频编辑时间线。
///
/// 交互优先级很明确：点击/拖动预览，点击片段编辑，拖动分割线微调切点。
/// 片段的速度变化由 Project 和 CompositionEngine 统一处理，预览与导出保持一致。
struct TimelineView: View {
    @Bindable var project: Project
    @State private var timelineScale: CGFloat = 1.0
    @State private var hoverFraction: CGFloat?
    @State private var activeSplitDrag: SplitDrag?
    @State private var isShowingResizeCursor = false

    private let splitGap: CGFloat = 4
    private let splitHitZone: CGFloat = 12

    private struct SplitDrag: Equatable {
        var index: Int
    }

    var body: some View {
        VStack(spacing: 0) {
            segmentControlsBar
                .padding(.horizontal, SB.Space.md)
                .padding(.vertical, SB.Space.xs + 2)

            Divider()

            GeometryReader { geo in
                let width = geo.size.width * timelineScale

                ScrollView(.horizontal, showsIndicators: false) {
                    ZStack(alignment: .leading) {
                        if project.showThumbnails {
                            thumbnailStrip(width: width)
                                .mask(segmentShapes(width: width))
                        }

                        segmentOverlays(width: width)
                        splitMarkers(width: width)
                        hoverIndicator(width: width, height: geo.size.height)
                        playhead(width: width, height: geo.size.height)
                    }
                    .frame(width: width, height: geo.size.height)
                    .contentShape(Rectangle())
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                if activeSplitDrag != nil {
                                    handleSplitDragContinue(x: value.location.x, width: width)
                                } else if let index = splitIndex(near: value.location.x, width: width) {
                                    activeSplitDrag = SplitDrag(index: index)
                                } else {
                                    handleTimelineInteraction(x: value.location.x, width: width)
                                }
                            }
                            .onEnded { _ in
                                activeSplitDrag = nil
                            }
                    )
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            let duration = project.duration.seconds
                            guard duration > 0 else { return }
                            let fraction = max(0, min(1, location.x / width))
                            hoverFraction = fraction
                            if !project.isPlaying {
                                project.currentTime = fraction * duration
                                project.seek(toFraction: fraction)
                            }

                            let nearSplit = splitIndex(near: location.x, width: width) != nil
                            if nearSplit && !isShowingResizeCursor {
                                NSCursor.resizeLeftRight.push()
                                isShowingResizeCursor = true
                            } else if !nearSplit && isShowingResizeCursor {
                                NSCursor.pop()
                                isShowingResizeCursor = false
                            }

                        case .ended:
                            hoverFraction = nil
                            if isShowingResizeCursor {
                                NSCursor.pop()
                                isShowingResizeCursor = false
                            }
                        }
                    }
                    .contextMenu {
                        if let id = project.selectedSegmentId,
                           let segment = project.segments.first(where: { $0.id == id }) {
                            Button(segment.isEnabled ? "停用片段" : "启用片段") {
                project.toggleSegment(id)
                            }
                            Menu("速度") {
                                ForEach([0.5, 1.0, 1.5, 2.0, 4.0, 8.0], id: \.self) { speed in
                                    Button(String(format: "%.1fx", speed)) {
                                        project.setSpeed(speed, for: id)
                                    }
                                }
                            }
                            if let splitIndex = splitIndexForSegment(id) {
                                Divider()
                                Button("移除切点") {
                                    project.removeSplit(at: splitIndex)
                                    project.selectedSegmentId = nil
                                }
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, SB.Space.md)

            Divider()

            playbackControls
                .padding(.horizontal, SB.Space.md)
                .padding(.vertical, SB.Space.xs + 2)
        }
        .background(Color(nsColor: .controlBackgroundColor))
        .onDisappear {
            if isShowingResizeCursor { NSCursor.pop() }
        }
    }

    // MARK: - Timeline interaction

    func handleTimelineInteraction(x: CGFloat, width: CGFloat) {
        let duration = project.duration.seconds
        guard duration > 0, width > 0 else { return }

        let fraction = max(0, min(1, x / width))
        let sourceTime = fraction * duration
        project.selectedSegmentId = project.segments.first(where: {
            sourceTime >= $0.startTime && sourceTime < $0.endTime
        })?.id ?? project.segments.last?.id
        project.playheadTime = sourceTime
        project.currentTime = sourceTime
        project.seek(toFraction: fraction)
    }

    private func splitIndex(near x: CGFloat, width: CGFloat) -> Int? {
        guard width > 0, project.duration.seconds > 0 else { return nil }
        let duration = project.duration.seconds
        for (index, point) in project.splitPoints.enumerated() {
            let pointX = CGFloat(point / duration) * width
            if abs(pointX - x) <= splitHitZone { return index }
        }
        return nil
    }

    private func handleSplitDragContinue(x: CGFloat, width: CGFloat) {
        guard let drag = activeSplitDrag, width > 0 else { return }
        let duration = project.duration.seconds
        let time = max(0, min(duration, Double(x / width) * duration))
        project.moveSplitPoint(at: drag.index, to: time)
        project.playheadTime = time
        project.currentTime = time
        project.seek(toFraction: time / duration)
    }

    // MARK: - Segment controls

    var segmentControlsBar: some View {
        HStack(spacing: SB.Space.md) {
            Button("切分") {
                project.splitAtPlayhead()
            }
            .font(SB.Typo.captionMedium)
            .buttonStyle(.borderedProminent)
            .controlSize(.small)
            .keyboardShortcut("s", modifiers: [])
            .help("切分（S 或 ⌘B）")
            .accessibilityIdentifier("timeline_split_button")

            if let selectedId = project.selectedSegmentId,
               let segment = project.segments.first(where: { $0.id == selectedId }) {
                Divider().frame(height: 20)

                Button(segment.isEnabled ? "停用" : "启用") {
                    project.toggleSegment(selectedId)
                }
                .font(SB.Typo.captionMedium)
                .buttonStyle(.bordered)
                .controlSize(.small)
                .keyboardShortcut(.delete, modifiers: [])
                .accessibilityIdentifier("timeline_toggle_button")

                HStack(spacing: SB.Space.xs) {
                    Text("速度")
                        .font(SB.Typo.caption)
                        .foregroundStyle(SB.Colors.textSecondary)
                    Picker("速度", selection: Binding(
                        get: { segment.speed },
                        set: { project.setSpeed($0, for: selectedId) }
                    )) {
                        ForEach([0.25, 0.5, 0.75, 1.0, 1.2, 1.5, 2.0, 3.0, 4.0, 6.0, 8.0, 16.0, 24.0, 32.0], id: \.self) { speed in
                            Text(String(format: "%.2gx", speed)).tag(speed)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: SB.Layout.speedPickerWidth)
                    .accessibilityIdentifier("timeline_speed_picker")
                }

                if let splitIndex = splitIndexForSegment(selectedId) {
                    Button("移除切点") {
                        project.removeSplit(at: splitIndex)
                        project.selectedSegmentId = nil
                    }
                    .font(SB.Typo.captionMedium)
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                    .accessibilityIdentifier("timeline_remove_split_button")
                }
            } else {
                Text("点击片段进行编辑，拖动分割线调整切点")
                    .font(SB.Typo.caption)
                    .foregroundStyle(SB.Colors.textTertiary)
            }

            Spacer()

            Button(action: { project.showThumbnails.toggle(); project.saveState() }) {
                Image(systemName: project.showThumbnails ? "photo.fill" : "rectangle.fill")
            }
            .buttonStyle(.borderless)
            .help(project.showThumbnails ? "显示纯色时间线" : "显示缩略图")

            HStack(spacing: SB.Space.xs + 2) {
                Button(action: { timelineScale = max(1, timelineScale - 1) }) {
                    Image(systemName: "minus")
                }
                .buttonStyle(.borderless)
                .disabled(timelineScale <= 1)

                Text(String(Int(timelineScale)) + "x")
                    .font(SB.Typo.mono)
                    .foregroundStyle(SB.Colors.textSecondary)
                    .frame(width: 30)

                Button(action: { timelineScale = min(20, timelineScale + 1) }) {
                    Image(systemName: "plus")
                }
                .buttonStyle(.borderless)

                Slider(value: $timelineScale, in: 1...20, step: 1)
                    .frame(width: 80)
                    .help("时间线密度")
            }

            Text("成片 " + formatTime(project.totalOutputDuration))
                .font(SB.Typo.mono)
                .foregroundStyle(SB.Colors.textSecondary)
                .accessibilityIdentifier("timeline_total_duration")
        }
    }

    // MARK: - Visual track

    func thumbnailStrip(width: CGFloat) -> some View {
        HStack(spacing: 0) {
            if project.thumbnails.isEmpty {
                Rectangle()
                    .fill(SB.Colors.surface.opacity(0.3))
                    .frame(width: width, height: SB.Layout.segmentTrackHeight)
            } else {
                let thumbWidth = width / CGFloat(project.thumbnails.count)
                ForEach(Array(project.thumbnails.enumerated()), id: \.offset) { _, cgImage in
                    Image(nsImage: NSImage(cgImage: cgImage, size: NSSize(width: 200, height: 120)))
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: thumbWidth, height: 80)
                        .clipped()
                }
            }
        }
        .frame(height: SB.Layout.segmentTrackHeight)
    }

    func segmentOverlays(width: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            ForEach(Array(project.segments.enumerated()), id: \.element.id) { index, segment in
                let frame = segmentVisualFrame(index: index, totalWidth: width)
                let isSelected = project.selectedSegmentId == segment.id
                let radius = min(SB.Radius.sm, frame.width / 3)

                ZStack {
                    if !project.showThumbnails {
                        RoundedRectangle(cornerRadius: radius)
                            .fill(segmentFillColor(segment, isSelected: isSelected))
                    }
                    if project.showThumbnails && isSelected {
                        RoundedRectangle(cornerRadius: radius)
                            .fill(SB.Colors.accent.opacity(0.2))
                    }
                    if !segment.isEnabled {
                        RoundedRectangle(cornerRadius: radius)
                            .fill(SB.Colors.surfaceOverlay.opacity(project.showThumbnails ? 1.1 : 0))
                            Text("已停用")
                            .font(SB.Typo.caption)
                            .foregroundStyle(SB.Colors.textSecondary)
                    }
                    if segment.isEnabled && segment.speed != 1.0 {
                        VStack {
                            Spacer()
                            Text(String(format: "%.2gx", segment.speed))
                                .font(SB.Typo.mono)
                                .bold()
                                .foregroundStyle(SB.Colors.textPrimary)
                                .padding(.horizontal, SB.Space.xs + 1)
                                .padding(.vertical, SB.Space.xxs)
                                .background(Capsule().fill(SB.Colors.accent.opacity(0.75)))
                                .padding(.bottom, SB.Space.xs)
                        }
                    }
                    RoundedRectangle(cornerRadius: radius)
                        .stroke(
                            isSelected ? SB.Colors.accent : SB.Colors.textTertiary.opacity(0.5),
                            lineWidth: isSelected ? 2.5 : 1
                        )
                }
                .frame(width: frame.width, height: 80)
                .offset(x: frame.x)
                .allowsHitTesting(false)
            }
        }
    }

    func segmentShapes(width: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            Color.clear.frame(width: width, height: SB.Layout.segmentTrackHeight)
            ForEach(Array(project.segments.enumerated()), id: \.element.id) { index, _ in
                let frame = segmentVisualFrame(index: index, totalWidth: width)
                RoundedRectangle(cornerRadius: min(SB.Radius.sm, frame.width / 3))
                    .fill(.white)
                    .frame(width: frame.width, height: SB.Layout.segmentTrackHeight)
                    .offset(x: frame.x)
            }
        }
    }

    func splitMarkers(width: CGFloat) -> some View {
        ZStack(alignment: .leading) {
            ForEach(Array(project.splitPoints.enumerated()), id: \.offset) { _, point in
                let x = CGFloat(point / max(0.001, project.duration.seconds)) * width
                Rectangle()
                    .fill(SB.Colors.accent)
                    .frame(width: 2, height: SB.Layout.segmentTrackHeight + 12)
                    .offset(x: x - 1)
                    .allowsHitTesting(false)
            }
        }
    }

    private func segmentVisualFrame(index: Int, totalWidth: CGFloat) -> (x: CGFloat, width: CGFloat) {
        let segment = project.segments[index]
        let duration = project.duration.seconds
        guard duration > 0 else { return (0, totalWidth) }

        let halfGap = splitGap / 2
        let rawX = CGFloat(segment.startTime / duration) * totalWidth
        let rawWidth = CGFloat(segment.duration / duration) * totalWidth
        let leftInset: CGFloat = index > 0 ? halfGap : 0
        let rightInset: CGFloat = index < project.segments.count - 1 ? halfGap : 0
        return (rawX + leftInset, max(2, rawWidth - leftInset - rightInset))
    }

    private func segmentFillColor(_ segment: Segment, isSelected: Bool) -> Color {
        if !segment.isEnabled { return SB.Colors.surfaceOverlay }
        if isSelected { return SB.Colors.accent.opacity(0.35) }
        return SB.Colors.surface
    }

    @ViewBuilder
    func hoverIndicator(width: CGFloat, height: CGFloat) -> some View {
        if let fraction = hoverFraction {
            Rectangle()
                .fill(SB.Glass.strong)
                .frame(width: 1, height: height + 10)
                .offset(x: max(0, min(width - 1, fraction * width)))
                .allowsHitTesting(false)
        }
    }

    func playhead(width: CGFloat, height: CGFloat) -> some View {
        let duration = project.duration.seconds
        let fraction = duration > 0 ? project.playheadTime / duration : 0
        return Rectangle()
            .fill(SB.Colors.playhead)
            .frame(width: 2, height: height + 6)
            .sbShadow(SB.Shadows.playhead)
            .offset(x: max(0, min(width - 2, fraction * width)) - 1)
            .allowsHitTesting(false)
    }

    // MARK: - Playback

    var playbackControls: some View {
        HStack {
            Button(action: { project.togglePlayback() }) {
                Image(systemName: project.isPlaying ? "pause.fill" : "play.fill")
                    .frame(width: 20)
            }
            .buttonStyle(.bordered)
            .controlSize(.small)
            .keyboardShortcut(.space, modifiers: [])
            .accessibilityIdentifier("timeline_play_button")

            let duration = project.duration.seconds
            let current = min(project.currentTime, duration)
            Text(formatTime(current) + " / " + formatTime(duration))
                .font(SB.Typo.mono)
                .foregroundStyle(SB.Colors.textSecondary)

            Spacer()
        }
    }

    func splitIndexForSegment(_ segmentID: UUID) -> Int? {
        guard let segment = project.segments.first(where: { $0.id == segmentID }) else { return nil }
        return project.splitPoints.firstIndex(where: { abs($0 - segment.startTime) < 0.02 })
            ?? project.splitPoints.firstIndex(where: { abs($0 - segment.endTime) < 0.02 })
    }

    func formatTime(_ seconds: Double) -> String {
        let minutes = Int(seconds) / 60
        let secs = Int(seconds) % 60
        let tenths = Int((seconds.truncatingRemainder(dividingBy: 1)) * 10)
        return String(format: "%d:%02d.%d", minutes, secs, tenths)
    }
}
