import SwiftUI

struct ControlsPanel: View {
    var controller: EditorSettingsController

    var body: some View {
        HStack(spacing: 0) {
            SBIconTabBar(
                tabs: controller.availableTabs.map { tab in
                    (id: tab, icon: tab.icon, label: tab.label, enabled: !tab.isComingSoon)
                },
                selection: Binding(
                    get: { controller.selectedTab },
                    set: { controller.selectedTab = $0 }
                )
            )
            .padding(.top, SB.Space.sm)

            Rectangle()
                .fill(SB.Glass.subtle)
                .frame(width: 0.5)

            ScrollView {
                VStack(alignment: .leading, spacing: SB.Space.md) {
                    ContextualInspectorView(controller: controller)
                    tabContent
                }
                .padding(SB.Space.md)
            }
        }
        .sbGlassPanel()
    }

    @ViewBuilder
    private var tabContent: some View {
        switch controller.selectedTab {
        case .appearance:
            AppearanceTabView(controller: controller)
        case .cursor:
            CursorTabView(controller: controller)
        }
    }
}
