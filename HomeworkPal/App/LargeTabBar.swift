import SwiftUI

/// A larger version of the iPhone's bottom tab bar, for iPad.
///
/// Drawn by hand because the system bar has a fixed size that looks tiny beside iPad's enlarged text.
struct LargeTabBar: View {
    private static let itemMinWidth: CGFloat = 148
    private static let itemMinHeight: CGFloat = 84
    private static let barPadding: CGFloat = 6
    private static let selectionOpacity = 0.12

    @ScaledMetric(relativeTo: .title) private var iconHeight: CGFloat = 32
    @Binding var selection: AppTab
    @Namespace private var selectionNamespace

    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases) { tab in
                item(for: tab)
            }
        }
        .padding(Self.barPadding)
        .glassEffect(.regular, in: .capsule)
        // Keeps all four tabs on screen at the accessibility text sizes.
        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

    // The selected tab has a filled capsule behind it, so it doesn't rely on color alone.
    private func item(for tab: AppTab) -> some View {
        let isSelected = selection == tab
        return Button {
            withAnimation(.snappy) { selection = tab }
        } label: {
            VStack(spacing: 4) {
                Image(systemName: tab.systemImage)
                    .symbolVariant(.fill)
                    .font(.title)
                    // The symbols differ in height; a shared frame keeps every title on the same line.
                    .frame(height: iconHeight)
                    .accessibilityHidden(true)
                Text(tab.title)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            .foregroundStyle(Theme.primaryText)
            .padding(.horizontal, 8)
            .frame(minWidth: Self.itemMinWidth, minHeight: Self.itemMinHeight)
            .background {
                if isSelected {
                    Capsule()
                        .fill(Theme.primaryText.opacity(Self.selectionOpacity))
                        .matchedGeometryEffect(id: "selection", in: selectionNamespace)
                }
            }
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#if DEBUG
#Preview {
    @Previewable @State var selection = AppTab.dashboard
    LargeTabBar(selection: $selection)
        .padding()
        .background(Theme.background)
}
#endif
