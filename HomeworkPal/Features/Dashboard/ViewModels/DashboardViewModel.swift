import Combine
import Foundation

@MainActor
final class DashboardViewModel: ObservableObject {
    /// A group of assignments that share a due bucket.
    struct Section: Identifiable {
        let bucket: DueBucket
        let assignments: [Assignment]

        var id: DueBucket { bucket }
    }

    @Published var isAddingAssignment = false
    /// The assignment Apple's Add Event sheet is open for. Drives the calendar sheet.
    @Published var assignmentToAddToCalendar: Assignment?
    /// The class or activity Upcoming is narrowed to, or `nil` to show everything.
    /// Not saved between launches, so a forgotten filter can never hide work after a relaunch.
    @Published var selectedCourseID: Course.ID?
    /// Saved between launches: unlike the filter, a sort order never hides any work.
    @Published var sortOrder: UpcomingSortOrder {
        didSet { userDefaults.set(sortOrder.rawValue, forKey: PreferenceKey.upcomingSortOrder) }
    }

    /// A just-added assignment waiting for the New Assignment sheet to finish closing, since one sheet
    /// can't be presented while another is still dismissing.
    private var queuedCalendarAssignment: Assignment?

    private let planner: PlannerViewModel
    private let userDefaults: UserDefaults

    init(planner: PlannerViewModel, userDefaults: UserDefaults = .standard) {
        self.planner = planner
        self.userDefaults = userDefaults
        sortOrder = userDefaults.string(forKey: PreferenceKey.upcomingSortOrder)
            .flatMap(UpcomingSortOrder.init(rawValue:)) ?? .dueDate
        PlannerObservation.forwardChanges(from: planner, to: self)
    }

    var courses: [Course] {
        planner.courses
    }

    /// The class or activity being filtered to. `nil` when there's no filter, or the filtered class was deleted.
    var selectedCourse: Course? {
        guard let selectedCourseID else { return nil }
        return planner.courses.first { $0.id == selectedCourseID }
    }

    var isFiltering: Bool {
        selectedCourse != nil
    }

    /// Classes offered in the filter menu.
    var filterClasses: [Course] {
        planner.courses.filter { $0.kind == .schoolClass }
    }

    /// Activities offered in the filter menu, listed separately from classes.
    var filterActivities: [Course] {
        planner.courses.filter { $0.kind == .activity }
    }

    /// Open assignments grouped into time buckets, narrowed to the selected class if any, and ordered
    /// within each bucket by the sort order. Empty buckets are left out.
    var sections: [Section] {
        let selectedCourse = selectedCourse
        let openAssignments = planner.assignments
            .filter { !$0.isCompleted && (selectedCourse == nil || $0.course.id == selectedCourse?.id) }
            .sorted(by: sortOrder.areInIncreasingOrder)
        let assignmentsByBucket = Dictionary(grouping: openAssignments) { DueBucket.bucket(for: $0.dueDate) }

        return DueBucket.allCases.compactMap { bucket in
            guard let bucketAssignments = assignmentsByBucket[bucket] else { return nil }
            return Section(bucket: bucket, assignments: bucketAssignments)
        }
    }

    /// No open work at all, so the dashboard shows its empty state.
    var isEmpty: Bool {
        !planner.assignments.contains { !$0.isCompleted }
    }

    /// There is open work, but none for the selected class.
    var isFilteredEmpty: Bool {
        !isEmpty && sections.isEmpty
    }

    func clearFilter() {
        selectedCourseID = nil
    }

    func markComplete(_ assignment: Assignment) {
        planner.markComplete(assignment)
    }

    func startAddingAssignment() {
        isAddingAssignment = true
    }

    func addAssignment(_ assignment: Assignment, addToCalendar: Bool) {
        planner.addAssignment(assignment)
        // Only offer the calendar if the assignment was actually saved; a failed save is reported by the planner.
        guard addToCalendar, planner.assignments.contains(where: { $0.id == assignment.id }) else { return }
        queuedCalendarAssignment = assignment
    }

    /// Opens Apple's Add Event sheet for the assignment queued by `addAssignment(_:addToCalendar:)`, if any.
    func presentQueuedCalendarEvent() {
        guard let queuedCalendarAssignment else { return }
        assignmentToAddToCalendar = queuedCalendarAssignment
        self.queuedCalendarAssignment = nil
    }

    func requestCalendarEvent(for assignment: Assignment) {
        assignmentToAddToCalendar = assignment
    }

    func markAddedToCalendar(_ assignment: Assignment) {
        planner.markAddedToCalendar(assignment)
    }
}
