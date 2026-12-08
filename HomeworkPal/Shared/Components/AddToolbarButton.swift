import SwiftUI

/// The orange + in a main screen's top right corner, drawn larger on iPad to match its enlarged text.
struct AddToolbarButton: ToolbarContent {
    let accessibilityLabel: Text
    let action: () -> Void

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    private var isLarge: Bool { horizontalSizeClass == .regular }

    var body: some ToolbarContent {
        ToolbarItem(placement: .primaryAction) {
            if isLarge {
                LargeAddButton(action: action)
                    .accessibilityLabel(accessibilityLabel)
            } else {
                Button(action: action) {
                    // Brown on orange keeps contrast; the prominent style otherwise defaults to white.
                    Image(systemName: "plus")
                        .foregroundStyle(Theme.primaryText)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)
                .accessibilityLabel(accessibilityLabel)
            }
        }
        // The large button draws its own circle; the toolbar's background would add a smaller one behind it.
        .sharedBackgroundVisibility(isLarge ? .hidden : .automatic)
    }
}

/// Draws its own glass circle because the toolbar limits the height of the system button styles,
/// which squashes a larger one into an oval.
private struct LargeAddButton: View {
    private static let diameter: CGFloat = 56
    private static let iconSize: CGFloat = 28

    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "plus")
                .font(.system(size: Self.iconSize, weight: .semibold))
                .foregroundStyle(Theme.primaryText)
                .frame(width: Self.diameter, height: Self.diameter)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(Theme.accent).interactive(), in: .circle)
        .fixedSize()
    }
}
