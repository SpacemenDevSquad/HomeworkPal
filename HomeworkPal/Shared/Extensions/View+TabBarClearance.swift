import SwiftUI

extension EnvironmentValues {
    /// The height of iPad's `LargeTabBar`, or zero when the system tab bar is showing.
    @Entry var largeTabBarHeight: CGFloat = 0
}

extension View {
    /// Reserves room for iPad's large tab bar, so lists can scroll clear of it and pinned buttons sit above it.
    ///
    /// Every screen inside a tab needs this, including pushed ones, because neither `TabView` nor
    /// `NavigationStack` passes a custom safe area on to the screens it contains.
    func clearsLargeTabBar() -> some View {
        modifier(LargeTabBarClearance())
    }
}

private struct LargeTabBarClearance: ViewModifier {
    @Environment(\.largeTabBarHeight) private var largeTabBarHeight

    func body(content: Content) -> some View {
        content.safeAreaPadding(.bottom, largeTabBarHeight)
    }
}
