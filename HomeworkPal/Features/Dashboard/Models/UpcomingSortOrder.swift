import Foundation

/// How assignments are ordered within each of Upcoming's sections (Overdue, Today, and so on).
/// The sections themselves always stay in due order, so urgent work is never pushed down.
enum UpcomingSortOrder: String, CaseIterable, Identifiable, Sendable {
    case dueDate
    case easiestFirst
    case hardestFirst

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .dueDate: "Due Date"
        case .easiestFirst: "Easiest First"
        case .hardestFirst: "Hardest First"
        }
    }

    /// Whether `first` goes above `second`. Equal difficulties fall back to the sooner due date.
    func areInIncreasingOrder(_ first: Assignment, _ second: Assignment) -> Bool {
        switch self {
        case .dueDate:
            break
        case .easiestFirst where first.difficulty != second.difficulty:
            return first.difficulty.rawValue < second.difficulty.rawValue
        case .hardestFirst where first.difficulty != second.difficulty:
            return first.difficulty.rawValue > second.difficulty.rawValue
        case .easiestFirst, .hardestFirst:
            break
        }
        return first.dueDate < second.dueDate
    }
}
