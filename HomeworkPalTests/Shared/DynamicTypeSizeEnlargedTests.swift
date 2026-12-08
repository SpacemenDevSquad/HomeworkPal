import SwiftUI
import Testing
@testable import HomeworkPal

@MainActor
struct DynamicTypeSizeEnlargedTests {
    @Test func raisesStandardSizesAndStopsAtTheLargest() {
        #expect(DynamicTypeSize.large.enlarged(by: 3) == .xxxLarge)
        #expect(DynamicTypeSize.xSmall.enlarged(by: 3) == .large)
        #expect(DynamicTypeSize.xxLarge.enlarged(by: 3) == .xxxLarge)
    }

    @Test func leavesAccessibilitySizesAlone() {
        #expect(DynamicTypeSize.accessibility2.enlarged(by: 3) == .accessibility2)
    }
}
