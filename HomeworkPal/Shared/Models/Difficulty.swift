import Foundation

/// How hard an assignment is, from 1 (easy) to 5 (extreme). New assignments start at medium.
///
/// `nonisolated` because it's plain data stored with assignments off the main actor.
nonisolated enum Difficulty: Int, CaseIterable, Codable, Sendable, Identifiable {
    case easy = 1
    case light
    case medium
    case hard
    case extreme

    var id: Int { rawValue }

    var name: LocalizedStringResource {
        switch self {
        case .easy: "Easy"
        case .light: "Light"
        case .medium: "Medium"
        case .hard: "Hard"
        case .extreme: "Extreme"
        }
    }

    /// One level easier, staying at easy.
    var lower: Difficulty {
        Difficulty(rawValue: rawValue - 1) ?? self
    }

    /// One level harder, staying at extreme.
    var higher: Difficulty {
        Difficulty(rawValue: rawValue + 1) ?? self
    }
}
