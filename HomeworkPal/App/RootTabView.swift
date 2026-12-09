import SwiftUI

struct RootTabView: View {
    /// How many text sizes larger everything is drawn on iPad.
    private static let iPadTextSizeSteps = 3

    @Environment(PlannerViewModel.self) private var planner
    @Environment(NotificationsViewModel.self) private var notifications
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedTab = AppTab.dashboard
    @State private var largeTabBarHeight: CGFloat = 0

    /// True on iPad, except in a narrow window, which gets the iPhone layout.
    private var usesLargeLayout: Bool { horizontalSizeClass == .regular }

    private var textSizeSteps: Int { usesLargeLayout ? Self.iPadTextSizeSteps : 0 }

    var body: some View {
        @Bindable var planner = planner
        TabView(selection: $selectedTab) {
            ForEach(AppTab.allCases) { tab in
                Tab(tab.title, systemImage: tab.systemImage, value: tab) {
                    screen(for: tab)
                        .toolbarVisibility(usesLargeLayout ? .hidden : .automatic, for: .tabBar)
                }
            }
        }
        // Each screen reserves this much room itself with `clearsLargeTabBar()`.
        .environment(\.largeTabBarHeight, usesLargeLayout ? largeTabBarHeight : 0)
        .overlay(alignment: .bottom) {
            if usesLargeLayout {
                LargeTabBar(selection: $selectedTab)
                    .padding(.top, 8)
                    .onGeometryChange(for: CGFloat.self, of: \.size.height) { largeTabBarHeight = $0 }
            }
        }
        .dynamicTypeSize(dynamicTypeSize.enlarged(by: textSizeSteps))
        // Passed down for sheets, which don't inherit the text size above.
        .environment(\.textSizeSteps, textSizeSteps)
        // A tapped reminder opens on the Dashboard, which pushes the assignment itself.
        .onChange(of: notifications.assignmentToOpen, initial: true) { _, assignmentID in
            if assignmentID != nil {
                selectedTab = .dashboard
            }
        }
        // Shown here so a failed save is reported no matter which tab it happened in.
        .alert("Something Went Wrong", isPresented: $planner.isShowingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(planner.errorMessage ?? "")
        }
    }

    @ViewBuilder
    private func screen(for tab: AppTab) -> some View {
        switch tab {
        case .dashboard: DashboardView(planner: planner)
        case .calendar: CalendarView(planner: planner)
        case .activities: ActivitiesView(planner: planner)
        case .settings: SettingsView(planner: planner)
        }
    }
}

#if DEBUG
#Preview {
    let planner = PlannerViewModel()
    RootTabView()
        .environment(planner)
        .environment(CloudSyncStatusViewModel.preview(planner: planner))
        .environment(NotificationsViewModel.preview(planner: planner))
        .tint(Theme.primaryText)
}
#endif
