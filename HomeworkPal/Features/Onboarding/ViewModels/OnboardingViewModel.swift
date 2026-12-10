import Combine
import Foundation

/// Drives the first-launch flow: the welcome promise, then an optional quick list of the student's classes.
@MainActor
final class OnboardingViewModel: ObservableObject {
    enum Step {
        case welcome
        case addClasses
    }

    /// A class typed into the list but not saved yet. Saved with the same ID, so a retry can tell what already saved.
    struct DraftClass: Identifiable, Equatable {
        let id: UUID
        var name: String
        var colorHex: String
    }

    @Published private(set) var step: Step = .welcome
    @Published var newClassName = "" {
        didSet { duplicateName = nil }
    }
    @Published private(set) var draftClasses: [DraftClass] = []
    /// The name the student just tried to add twice, shown under the field until they edit it.
    @Published private(set) var duplicateName: String?

    let colorOptions = CourseColorOption.all

    private let planner: PlannerViewModel
    private let userDefaults: UserDefaults

    init(planner: PlannerViewModel, userDefaults: UserDefaults = .standard) {
        self.planner = planner
        self.userDefaults = userDefaults
    }

    var hasDraftClasses: Bool {
        !draftClasses.isEmpty
    }

    /// Whether finishing would save anything, including a name typed but not yet submitted.
    /// Decides between "Continue" and "Skip for now", so the button never says Skip while it would save.
    var hasClassesToSave: Bool {
        hasDraftClasses || !newClassName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var isFinished: Bool {
        userDefaults.bool(forKey: PreferenceKey.hasCompletedOnboarding)
    }

    func getStarted() {
        step = .addClasses
    }

    /// Adds the typed name as a new row with a suggested color, ignoring blanks and rejecting duplicates.
    func addDraftClass() {
        let name = newClassName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        guard !isDuplicate(name) else {
            duplicateName = name
            return
        }
        draftClasses.append(DraftClass(id: UUID(), name: name, colorHex: nextColorHex()))
        newClassName = ""
    }

    func removeDraftClass(_ draft: DraftClass) {
        draftClasses.removeAll { $0.id == draft.id }
    }

    func setColor(_ hex: String, for draft: DraftClass) {
        guard let index = draftClasses.firstIndex(where: { $0.id == draft.id }) else { return }
        draftClasses[index].colorHex = hex
    }

    /// Saves the listed classes and ends onboarding. With an empty list this is "Skip for now".
    ///
    /// Onboarding stays open if any class fails to save, keeping only the unsaved rows so a retry
    /// doesn't save the others twice. The planner shows the error.
    func finish() {
        // A name typed without pressing Return is still one the student meant to add.
        if !newClassName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            addDraftClass()
        }
        for draft in draftClasses {
            planner.addCourse(Course(id: draft.id, name: draft.name, colorHex: draft.colorHex, kind: .schoolClass))
        }
        let savedIDs = Set(planner.courses.map(\.id))
        draftClasses.removeAll { savedIDs.contains($0.id) }
        if draftClasses.isEmpty {
            userDefaults.set(true, forKey: PreferenceKey.hasCompletedOnboarding)
        }
    }

    /// Ends onboarding for a student who already has data (an existing install, or data synced from iCloud).
    ///
    /// Only on the welcome step: once they're adding classes, their own saves mustn't close the list.
    func skipIfPlannerHasData() {
        guard step == .welcome, !planner.courses.isEmpty || !planner.assignments.isEmpty else { return }
        userDefaults.set(true, forKey: PreferenceKey.hasCompletedOnboarding)
    }

    private func isDuplicate(_ name: String) -> Bool {
        let normalized = Self.normalized(name)
        return draftClasses.contains { Self.normalized($0.name) == normalized }
            || planner.courses.contains { Self.normalized($0.name) == normalized }
    }

    /// The first suggested color not already used, cycling through the suggestions once every one is taken.
    private func nextColorHex() -> String {
        let suggestions = CourseColorOption.suggestionOrder
        let used = Set(draftClasses.map(\.colorHex) + planner.courses.map(\.colorHex))
        if let unused = suggestions.first(where: { !used.contains($0.hex) }) {
            return unused.hex
        }
        return suggestions[draftClasses.count % suggestions.count].hex
    }

    private static func normalized(_ name: String) -> String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}
