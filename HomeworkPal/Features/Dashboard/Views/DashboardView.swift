import SwiftUI

struct DashboardView: View {
    private static let iPadEmptyStateTopPadding: CGFloat = 160
    private static let filterDotSize: CGFloat = 10

    @StateObject private var viewModel: DashboardViewModel
    @Environment(NotificationsViewModel.self) private var notifications
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    /// Held so a tapped notification can push its assignment.
    @State private var path: [AssignmentLink] = []

    /// Kept to build each assignment's detail screen.
    private let planner: PlannerViewModel

    init(planner: PlannerViewModel) {
        self.planner = planner
        _viewModel = StateObject(wrappedValue: DashboardViewModel(planner: planner))
    }

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                if viewModel.isEmpty {
                    emptyState
                } else {
                    if let course = viewModel.selectedCourse {
                        filterBanner(for: course)
                    }
                    if viewModel.isFilteredEmpty {
                        filteredEmptyState
                    } else {
                        assignmentList
                    }
                }
            }
            .background(Theme.background)
            .tint(Theme.primaryText)
            .clearsLargeTabBar()
            .navigationTitle("Upcoming")
            .mainScreenTitleStyle()
            .navigationDestination(for: AssignmentLink.self) { link in
                AssignmentDetailView(planner: planner, assignmentID: link.id)
            }
            .animation(.default, value: viewModel.selectedCourseID)
            .animation(.default, value: viewModel.sortOrder)
            .toolbar {
                if !viewModel.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        filterMenu
                    }
                }
                AddToolbarButton(
                    accessibilityLabel: Text("Add Assignment"),
                    action: viewModel.startAddingAssignment
                )
            }
            .sheet(isPresented: $viewModel.isAddingAssignment, onDismiss: viewModel.presentQueuedCalendarEvent) {
                AddAssignmentView(courses: viewModel.courses, onSave: viewModel.addAssignment)
            }
            .sheet(item: $viewModel.assignmentToAddToCalendar) { assignment in
                AddToCalendarSheet(assignment: assignment) {
                    viewModel.markAddedToCalendar(assignment)
                }
                // Apple's form is embedded rather than presented, so it can't block a swipe-down itself;
                // without this, a swipe would silently discard the student's edits.
                .interactiveDismissDisabled()
            }
        }
        // `initial` covers a tap that launched the app, which arrives before this view first appears.
        .onChange(of: notifications.assignmentToOpen, initial: true) { _, assignmentID in
            guard let assignmentID else { return }
            // Replaces whatever was open, so the tapped assignment is the only screen on top of the list.
            path = [AssignmentLink(id: assignmentID)]
            notifications.assignmentToOpen = nil
        }
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "Nothing Due",
            systemImage: "checkmark.circle",
            description: viewModel.courses.isEmpty
                ? Text("Add your classes in the Activities tab, then tap + to add homework.")
                : Text("Tap + to add homework.")
        )
        .foregroundStyle(Theme.primaryText)
        // Sits lower on iPad's taller screen instead of crowding the title.
        .padding(.top, horizontalSizeClass == .regular ? Self.iPadEmptyStateTopPadding : 0)
    }

    // MARK: - Class filter

    private var filterMenu: some View {
        Menu {
            Picker("Show", selection: $viewModel.selectedCourseID) {
                Text("All Classes").tag(Course.ID?.none)
                if !viewModel.filterClasses.isEmpty {
                    Section("Classes") {
                        ForEach(viewModel.filterClasses) { course in
                            Text(course.name).tag(Optional(course.id))
                        }
                    }
                }
                if !viewModel.filterActivities.isEmpty {
                    Section("Activities") {
                        ForEach(viewModel.filterActivities) { course in
                            Text(course.name).tag(Optional(course.id))
                        }
                    }
                }
            }

            Section("Sort") {
                Picker("Sort", selection: $viewModel.sortOrder) {
                    ForEach(UpcomingSortOrder.allCases) { order in
                        Text(order.title).tag(order)
                    }
                }
            }
        } label: {
            // Filled while a filter is on, so it's clear some work is hidden.
            Image(systemName: viewModel.isFiltering
                ? "line.3.horizontal.decrease.circle.fill"
                : "line.3.horizontal.decrease.circle")
                .foregroundStyle(Theme.primaryText)
        }
        .accessibilityLabel(Text("Filter and Sort"))
        .accessibilityValue(viewModel.selectedCourse.map { Text($0.name) } ?? Text("All Classes"))
    }

    /// Shown above the list while filtered, naming the class and offering a one-tap way back to everything.
    private func filterBanner(for course: Course) -> some View {
        HStack(spacing: 8) {
            Circle()
                .fill(course.color)
                .frame(width: Self.filterDotSize, height: Self.filterDotSize)
                .accessibilityHidden(true)
            Text("Showing only \(course.name)")
                .font(.subheadline.weight(.medium))
                .lineLimit(2)
            Spacer()
            Button("Show All", action: viewModel.clearFilter)
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: Theme.minimumTapTarget)
        }
        .foregroundStyle(Theme.primaryText)
        .padding(.horizontal, 14)
        .background(Theme.surface, in: .rect(cornerRadius: Theme.cornerRadius))
        .padding(.horizontal)
        .padding(.top, 4)
    }

    private var filteredEmptyState: some View {
        ContentUnavailableView(
            "Nothing Due",
            systemImage: "line.3.horizontal.decrease.circle",
            description: Text("Nothing is due for \(viewModel.selectedCourse?.name ?? "").")
        )
        .foregroundStyle(Theme.primaryText)
        .padding(.top, horizontalSizeClass == .regular ? Self.iPadEmptyStateTopPadding : 0)
    }

    private var assignmentList: some View {
        // Headers scroll with their rows rather than pinning: a pinned header's solid band clashed with the
        // translucent navigation bar above it, leaving two mismatched strips at the top of the screen.
        LazyVStack(alignment: .leading, spacing: 10) {
            ForEach(viewModel.sections) { section in
                Section {
                    ForEach(section.assignments) { assignment in
                        AssignmentRow(
                            assignment: assignment,
                            isOverdue: section.bucket == .overdue,
                            dueDateStyle: section.bucket.showsDateInsteadOfTime ? .date : .weekdayAndTime,
                            onToggle: { viewModel.markComplete(assignment) },
                            onAddToCalendar: { viewModel.requestCalendarEvent(for: assignment) }
                        )
                        // Scoped to the section: when an edit moves an assignment to another section, the lazy
                        // stack would otherwise reuse the old row and keep showing its old title and date.
                        .id(SectionedRowID(section: section.id, assignment: assignment.id))
                    }
                } header: {
                    SectionHeader(title: section.bucket.title)
                }
            }
        }
        .padding([.horizontal, .bottom])
    }
}

#if DEBUG
#Preview {
    let planner = PlannerViewModel()
    DashboardView(planner: planner)
        .environment(NotificationsViewModel.preview(planner: planner))
}

#Preview("Empty") {
    let planner = PlannerViewModel(assignments: [])
    DashboardView(planner: planner)
        .environment(NotificationsViewModel.preview(planner: planner))
}
#endif
