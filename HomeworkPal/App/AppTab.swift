import SwiftUI

/// The app's main screens, in tab bar order.
enum AppTab: CaseIterable, Identifiable {
    case dashboard, calendar, activities, settings

    var id: Self { self }

    var title: LocalizedStringKey {
        switch self {
        case .dashboard: "Dashboard"
        case .calendar: "Calendar"
        case .activities: "Activities"
        case .settings: "Settings"
        }
    }

    var systemImage: String {
        switch self {
        case .dashboard: "checklist"
        case .calendar: "calendar"
        case .activities: "books.vertical"
        case .settings: "gearshape"
        }
    }
}
