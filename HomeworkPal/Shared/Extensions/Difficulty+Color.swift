import SwiftUI

extension Difficulty {
    /// The ends and middle of the green → yellow → red scale, in the palette's muted tones.
    private static let easyHex = "#6FA772"
    private static let mediumHex = "#D4A94A"
    private static let extremeHex = "#C8605A"

    /// The slider's track: green at easy, yellow at medium, red at extreme.
    static let gradient = Gradient(colors: [easyHex, mediumHex, extremeHex].map { Color(hex: $0) ?? Theme.accent })

    /// This level's point on the gradient. Light and hard sit halfway between their neighbors.
    var color: Color {
        let hex = switch self {
        case .easy: Self.easyHex
        case .light: "#A2A85E"
        case .medium: Self.mediumHex
        case .hard: "#CE8452"
        case .extreme: Self.extremeHex
        }
        return Color(hex: hex) ?? Theme.accent
    }

    /// A gauge whose needle rises with the level, so rows show difficulty by shape as well as color.
    var gaugeSymbolName: String {
        switch self {
        case .easy: "gauge.with.dots.needle.0percent"
        case .light: "gauge.with.dots.needle.33percent"
        case .medium: "gauge.with.dots.needle.50percent"
        case .hard: "gauge.with.dots.needle.67percent"
        case .extreme: "gauge.with.dots.needle.100percent"
        }
    }
}
