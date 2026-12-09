import SwiftUI

extension EnvironmentValues {
    /// How many text sizes larger than the student's setting to draw. Set by `RootTabView` on iPad; zero elsewhere.
    @Entry var textSizeSteps = 0
}

extension View {
    /// Draws a sheet's content at the same enlarged text size as the screen behind it.
    ///
    /// Sheets start over from the system text size instead of inheriting the presenting screen's, so each applies it itself.
    func enlargedSheetText() -> some View {
        modifier(EnlargedSheetText())
    }
}

private struct EnlargedSheetText: ViewModifier {
    @Environment(\.textSizeSteps) private var textSizeSteps
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        content.dynamicTypeSize(dynamicTypeSize.enlarged(by: textSizeSteps))
    }
}
