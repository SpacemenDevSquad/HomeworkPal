import SwiftUI

/// First-launch flow, shown in place of the tab bar until the student finishes or skips it.
struct OnboardingView: View {
    @Bindable private var planner: PlannerViewModel
    @StateObject private var viewModel: OnboardingViewModel

    init(planner: PlannerViewModel) {
        self.planner = planner
        _viewModel = StateObject(wrappedValue: OnboardingViewModel(planner: planner))
    }

    var body: some View {
        ZStack {
            Theme.background
                .ignoresSafeArea()

            switch viewModel.step {
            case .welcome:
                WelcomeStepView(viewModel: viewModel)
                    .transition(.move(edge: .leading).combined(with: .opacity))
            case .addClasses:
                AddClassesStepView(viewModel: viewModel)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        // A student who already has classes or assignments (an existing install, or data synced from
        // iCloud) skips onboarding as soon as the planner has loaded them.
        .onChange(of: !planner.courses.isEmpty || !planner.assignments.isEmpty, initial: true) {
            viewModel.skipIfPlannerHasData()
        }
        // The tab bar normally shows planner errors, but it isn't on screen yet.
        .alert("Something Went Wrong", isPresented: $planner.isShowingError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(planner.errorMessage ?? "")
        }
    }
}

#if DEBUG
#Preview {
    OnboardingView(planner: PlannerViewModel(courses: [], assignments: []))
}
#endif
