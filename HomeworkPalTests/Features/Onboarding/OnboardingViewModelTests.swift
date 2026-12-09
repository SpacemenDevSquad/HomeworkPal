import Foundation
import Testing
@testable import HomeworkPal

@MainActor
struct OnboardingViewModelTests {
    /// A view model on its own `UserDefaults` suite, so tests never touch the real onboarding flag.
    private func makeViewModel(
        planner: PlannerViewModel = PlannerViewModel(courses: [], assignments: [])
    ) throws -> (OnboardingViewModel, UserDefaults, String) {
        let suiteName = "OnboardingViewModelTests-\(UUID().uuidString)"
        let userDefaults = try #require(UserDefaults(suiteName: suiteName))
        return (OnboardingViewModel(planner: planner, userDefaults: userDefaults), userDefaults, suiteName)
    }

    private func add(_ names: String..., to viewModel: OnboardingViewModel) {
        for name in names {
            viewModel.newClassName = name
            viewModel.addDraftClass()
        }
    }

    @Test func startsOnWelcomeAndGetStartedMovesToClasses() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        #expect(viewModel.step == .welcome)
        viewModel.getStarted()
        #expect(viewModel.step == .addClasses)
    }

    @Test func addingAssignsNextUnusedSuggestedColor() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        add("English", "Chemistry", to: viewModel)

        #expect(viewModel.draftClasses.map(\.colorHex) == [
            CourseColorOption.suggestionOrder[0].hex,
            CourseColorOption.suggestionOrder[1].hex
        ])
        #expect(viewModel.newClassName == "")
        #expect(viewModel.hasDraftClasses)
    }

    @Test func nameIsTrimmed() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        add("  Biology ", to: viewModel)

        #expect(viewModel.draftClasses.first?.name == "Biology")
    }

    @Test func blankNameIsIgnored() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        add("   ", to: viewModel)

        #expect(viewModel.draftClasses.isEmpty)
        #expect(viewModel.duplicateName == nil)
    }

    @Test func duplicateNameIgnoringCaseIsRejected() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        add("English", "english ", to: viewModel)

        #expect(viewModel.draftClasses.count == 1)
        #expect(viewModel.duplicateName == "english")
    }

    @Test func removingAndRecoloring() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }
        add("English", "Chemistry", to: viewModel)

        viewModel.removeDraftClass(viewModel.draftClasses[0])
        #expect(viewModel.draftClasses.count == 1)

        viewModel.setColor(CourseColorOption.slate.hex, for: viewModel.draftClasses[0])
        #expect(viewModel.draftClasses[0].name == "Chemistry")
        #expect(viewModel.draftClasses[0].colorHex == CourseColorOption.slate.hex)
    }

    @Test func colorsWrapWhenAllAreUsed() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        for index in 1...19 {
            add("Class \(index)", to: viewModel)
        }

        #expect(viewModel.draftClasses.count == 19)
        let lastHex = try #require(viewModel.draftClasses.last?.colorHex)
        #expect(CourseColorOption.all.contains { $0.hex == lastHex })
    }

    @Test func typedNameCountsAsClassToSave() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel()
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        #expect(!viewModel.hasClassesToSave)
        viewModel.newClassName = "   "
        #expect(!viewModel.hasClassesToSave)
        viewModel.newClassName = "English"
        #expect(viewModel.hasClassesToSave)
    }

    @Test func continueSavesClassesAndFinishes() throws {
        let planner = PlannerViewModel(courses: [], assignments: [])
        let (viewModel, userDefaults, suiteName) = try makeViewModel(planner: planner)
        defer { userDefaults.removePersistentDomain(forName: suiteName) }
        add("English", "Chemistry", to: viewModel)
        let drafts = viewModel.draftClasses

        viewModel.finish()

        #expect(planner.courses.map(\.name) == ["English", "Chemistry"])
        #expect(planner.courses.allSatisfy { $0.kind == .schoolClass })
        #expect(planner.courses.map(\.colorHex) == drafts.map(\.colorHex))
        #expect(viewModel.isFinished)
    }

    @Test func continueIncludesUnsubmittedName() throws {
        let planner = PlannerViewModel(courses: [], assignments: [])
        let (viewModel, userDefaults, suiteName) = try makeViewModel(planner: planner)
        defer { userDefaults.removePersistentDomain(forName: suiteName) }
        add("English", to: viewModel)
        viewModel.newClassName = "Biology"

        viewModel.finish()

        #expect(planner.courses.map(\.name) == ["English", "Biology"])
    }

    @Test func skipFinishesWithoutSaving() throws {
        let planner = PlannerViewModel(courses: [], assignments: [])
        let (viewModel, userDefaults, suiteName) = try makeViewModel(planner: planner)
        defer { userDefaults.removePersistentDomain(forName: suiteName) }

        viewModel.finish()

        #expect(planner.courses.isEmpty)
        #expect(viewModel.isFinished)
    }

    @Test func failedSaveKeepsOnboardingOpenWithUnsavedClasses() throws {
        let (viewModel, userDefaults, suiteName) = try makeViewModel(
            planner: PlannerViewModel(persistence: UnavailablePlannerService())
        )
        defer { userDefaults.removePersistentDomain(forName: suiteName) }
        add("English", to: viewModel)

        viewModel.finish()

        #expect(!viewModel.isFinished)
        #expect(viewModel.draftClasses.count == 1)
    }

    @Test func existingPlannerDataSkipsOnboarding() throws {
        let (withData, dataDefaults, dataSuite) = try makeViewModel(
            planner: PlannerViewModel(courses: Course.sampleData, assignments: [])
        )
        defer { dataDefaults.removePersistentDomain(forName: dataSuite) }
        let (empty, emptyDefaults, emptySuite) = try makeViewModel()
        defer { emptyDefaults.removePersistentDomain(forName: emptySuite) }

        withData.skipIfPlannerHasData()
        empty.skipIfPlannerHasData()

        #expect(withData.isFinished)
        #expect(!empty.isFinished)
    }

    @Test func plannerDataDoesNotSkipAfterGetStarted() throws {
        let planner = PlannerViewModel(courses: [], assignments: [])
        let (viewModel, userDefaults, suiteName) = try makeViewModel(planner: planner)
        defer { userDefaults.removePersistentDomain(forName: suiteName) }
        viewModel.getStarted()
        planner.addCourse(.english)

        viewModel.skipIfPlannerHasData()

        #expect(!viewModel.isFinished)
    }
}
