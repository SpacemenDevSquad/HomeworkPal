import SwiftUI

extension View {
    /// Title style for a tab's main screen: the usual large title on iPhone, and on iPad a large title that
    /// shares a row with the toolbar buttons, so there's no empty strip above it.
    func mainScreenTitleStyle() -> some View {
        modifier(MainScreenTitleStyle())
    }
}

private struct MainScreenTitleStyle: ViewModifier {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    func body(content: Content) -> some View {
        content.toolbarTitleDisplayMode(horizontalSizeClass == .regular ? .inlineLarge : .automatic)
    }
}
