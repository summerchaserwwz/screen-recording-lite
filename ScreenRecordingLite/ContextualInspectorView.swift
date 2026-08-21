import SwiftUI

struct ContextualInspectorView: View {
    var controller: EditorSettingsController

    private var project: Project { controller.project }

    var body: some View {
        VStack(spacing: 0) {
            if let segment = controller.selectedSegment {
                segmentInspector(segment: segment)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(SB.Anim.springSnappy, value: controller.selectedSegment?.id)
    }

    // MARK: - Segment Inspector

    private func segmentInspector(segment: Segment) -> some View {
        inspectorCard {
            HStack {
                SBSectionLabel(text: "Segment")
                Spacer()
                dismissButton
            }

            // Duration label
            HStack {
                Text("片段时长")
                    .font(SB.Typo.caption)
                    .foregroundStyle(SB.Colors.textSecondary)
                Spacer()
                Text(String(format: "%.1fs", segment.duration))
                    .font(SB.Typo.mono)
                    .foregroundStyle(SB.Colors.textTertiary)
            }

            // Speed tabs
            VStack(alignment: .leading, spacing: SB.Space.sm) {
                Text("播放速度")
                    .font(SB.Typo.caption)
                    .foregroundStyle(SB.Colors.textSecondary)

                SBGlassTabs(
                    items: ["0.5x", "1x", "2x", "4x"],
                    selection: speedTabSelection(segment.speed),
                    onSelect: { name in
                        let speed = speedFromTab(name)
                        controller.setSegmentSpeed(speed, for: segment.id)
                    }
                )

                HStack(spacing: SB.Space.xs) {
                    Image(systemName: "waveform.path.ecg")
                        .font(SB.Icons.xs)
                        .foregroundStyle(SB.Colors.accent)
                    Text("速度切换会自动平滑过渡")
                        .font(SB.Typo.caption)
                        .foregroundStyle(SB.Colors.textTertiary)
                }

                // Custom speed slider
                SBSliderRow(
                    label: "自定义",
                    value: Binding(
                        get: { CGFloat(segment.speed) },
                        set: { controller.setSegmentSpeed(Double($0), for: segment.id) }
                    ),
                    range: 0.25...8.0,
                    step: 0.25,
                    format: "%.2fx"
                )
            }

            Toggle(isOn: Binding(
                get: { segment.isEnabled },
                set: { _ in controller.toggleSegment(segment.id) }
            )) {
                Text("保留片段")
                    .font(SB.Typo.body)
                    .foregroundStyle(SB.Colors.textPrimary)
            }
            .toggleStyle(.switch)
            .tint(SB.Colors.accent)
        }
    }

    // MARK: - Helpers

    private var dismissButton: some View {
        Button(action: { controller.dismissInspector() }) {
            Image(systemName: "xmark")
                .font(SB.Icons.xs)
                .foregroundStyle(SB.Colors.textTertiary)
                .frame(width: 20, height: 20)
                .background(Circle().fill(SB.Glass.subtle))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("inspector_dismiss_button")
    }

    private func inspectorCard<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: SB.Space.md) {
            content()
        }
        .padding(SB.Space.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: SB.Radius.md, style: .continuous)
                .fill(.thinMaterial)
                .overlay {
                    RoundedRectangle(cornerRadius: SB.Radius.md, style: .continuous)
                        .fill(SB.Colors.surfaceRaised.opacity(0.48))
                }
        )
        .overlay(alignment: .leading) {
            RoundedRectangle(cornerRadius: SB.Radius.xxs)
                .fill(SB.Colors.accent)
                .frame(width: 3)
                .padding(.vertical, SB.Space.sm)
        }
        .overlay(
            RoundedRectangle(cornerRadius: SB.Radius.md, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [SB.Glass.medium, SB.Glass.faint], // sb-exempt
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.5
                )
        )
        .clipShape(RoundedRectangle(cornerRadius: SB.Radius.md, style: .continuous))
    }

    private func speedTabSelection(_ speed: Double) -> String? {
        switch speed {
        case 0.5: return "0.5x"
        case 1.0: return "1x"
        case 2.0: return "2x"
        case 4.0: return "4x"
        default: return nil
        }
    }

    private func speedFromTab(_ name: String) -> Double {
        switch name {
        case "0.5x": return 0.5
        case "1x": return 1.0
        case "2x": return 2.0
        case "4x": return 4.0
        default: return 1.0
        }
    }
}
