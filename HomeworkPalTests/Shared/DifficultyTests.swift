import Foundation
import Testing
@testable import HomeworkPal

struct DifficultyTests {
    @Test func levelsRunFromOneToFive() {
        #expect(Difficulty.allCases.map(\.rawValue) == [1, 2, 3, 4, 5])
        #expect(Difficulty.allCases.map { String(localized: $0.name) } == ["Easy", "Light", "Medium", "Hard", "Extreme"])
    }

    @Test func steppingStopsAtTheEnds() {
        #expect(Difficulty.easy.lower == .easy)
        #expect(Difficulty.easy.higher == .light)
        #expect(Difficulty.extreme.higher == .extreme)
        #expect(Difficulty.medium.lower == .light)
    }
}
