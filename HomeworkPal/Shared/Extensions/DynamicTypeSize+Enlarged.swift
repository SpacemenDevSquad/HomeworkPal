import SwiftUI

extension DynamicTypeSize {
    /// This size raised by `steps`, for screens viewed from farther away, such as an iPad.
    ///
    /// Stops at the largest standard size, and leaves accessibility sizes alone because they're already large.
    func enlarged(by steps: Int) -> DynamicTypeSize {
        guard !isAccessibilitySize else { return self }
        let standardSizes = Self.allCases.filter { !$0.isAccessibilitySize }
        guard let index = standardSizes.firstIndex(of: self) else { return self }
        return standardSizes[min(index + steps, standardSizes.count - 1)]
    }
}
