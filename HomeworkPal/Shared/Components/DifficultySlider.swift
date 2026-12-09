import SwiftUI

/// A five-step difficulty picker on a green → yellow → red track.
///
/// Custom rather than `Slider`, which can only tint its track a single color. The level is also written
/// out ("3 · Medium"), so it never relies on color alone.
struct DifficultySlider: View {
    @Binding var difficulty: Difficulty

    private static let trackHeight: CGFloat = 8
    private static let thumbSize: CGFloat = 28
    private static let thumbInset: CGFloat = 5
    private static let tickSize: CGFloat = 4
    private static let valueDotSize: CGFloat = 10

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Text("How hard is it?")
                Spacer()
                Circle()
                    .fill(difficulty.color)
                    .frame(width: Self.valueDotSize, height: Self.valueDotSize)
                Text("\(difficulty.rawValue) · \(String(localized: difficulty.name))")
                    .monospacedDigit()
                    .foregroundStyle(Theme.secondaryText)
            }

            track
                .frame(height: Theme.minimumTapTarget)

            HStack {
                Text(Difficulty.easy.name)
                Spacer()
                Text(Difficulty.extreme.name)
            }
            .font(.caption)
            .foregroundStyle(Theme.secondaryText)
        }
        .animation(.snappy, value: difficulty)
        .sensoryFeedback(.selection, trigger: difficulty)
        // One adjustable control for VoiceOver: swipe up or down to change the level.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Difficulty"))
        .accessibilityValue(Text("\(difficulty.rawValue), \(String(localized: difficulty.name))"))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: difficulty = difficulty.higher
            case .decrement: difficulty = difficulty.lower
            @unknown default: break
            }
        }
    }

    private var track: some View {
        GeometryReader { geometry in
            // The thumb's center travels between the track's two ends, in four equal steps.
            let stepWidth = (geometry.size.width - Self.thumbSize) / CGFloat(Difficulty.allCases.count - 1)

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(LinearGradient(gradient: Difficulty.gradient, startPoint: .leading, endPoint: .trailing))
                    .frame(height: Self.trackHeight)
                    .padding(.horizontal, Self.thumbSize / 2)

                ForEach(Difficulty.allCases) { level in
                    Circle()
                        .fill(.white.opacity(0.85))
                        .frame(width: Self.tickSize, height: Self.tickSize)
                        .offset(x: Self.thumbSize / 2 + stepWidth * position(of: level) - Self.tickSize / 2)
                }

                Circle()
                    .fill(.white)
                    .overlay {
                        Circle()
                            .fill(difficulty.color)
                            .padding(Self.thumbInset)
                    }
                    .frame(width: Self.thumbSize, height: Self.thumbSize)
                    .shadow(color: .black.opacity(0.2), radius: 2, y: 1)
                    .offset(x: stepWidth * position(of: difficulty))
            }
            .frame(maxHeight: .infinity)
            .contentShape(.rect)
            // Tapping or dragging anywhere on the track snaps to the nearest level.
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        guard stepWidth > 0 else { return }
                        let nearest = Int(((value.location.x - Self.thumbSize / 2) / stepWidth).rounded()) + 1
                        let clamped = min(max(nearest, Difficulty.easy.rawValue), Difficulty.extreme.rawValue)
                        if let level = Difficulty(rawValue: clamped), level != difficulty {
                            difficulty = level
                        }
                    }
            )
        }
    }

    /// The level's step along the track, from 0 (easy) to 4 (extreme).
    private func position(of level: Difficulty) -> CGFloat {
        CGFloat(level.rawValue - Difficulty.easy.rawValue)
    }
}

/// A compact difficulty marker: a gauge icon in the level's color, and optionally its name.
/// VoiceOver always reads the name, even when it isn't shown.
struct DifficultyLabel: View {
    let difficulty: Difficulty
    var showsName = true

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: difficulty.gaugeSymbolName)
                .foregroundStyle(difficulty.color)
                .accessibilityHidden(true)
            if showsName {
                Text(difficulty.name)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Difficulty: \(String(localized: difficulty.name))"))
    }
}

#if DEBUG
#Preview {
    @Previewable @State var difficulty = Difficulty.medium
    Form {
        DifficultySlider(difficulty: $difficulty)
        DifficultyLabel(difficulty: difficulty)
    }
}
#endif
