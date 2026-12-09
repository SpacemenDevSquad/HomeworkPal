import SwiftUI

/// The first screen a new student sees: the privacy promise and a way in.
struct WelcomeStepView: View {
    @ObservedObject var viewModel: OnboardingViewModel

    @State private var presentedWebPage: PresentedWebPage?

    private static let promiseSpacing: CGFloat = 14
    private static let sectionSpacing: CGFloat = 40

    var body: some View {
        VStack(spacing: Self.sectionSpacing) {
            Spacer()

            Text("HomeworkPal")
                .font(.largeTitle.bold())
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: Self.promiseSpacing) {
                promise("No account.")
                promise("No ads.")
                promise("Your data stays on your device.")
            }
            .font(.title3)

            Spacer()

            VStack(spacing: 12) {
                Button {
                    withAnimation { viewModel.getStarted() }
                } label: {
                    Text("Get Started")
                        .font(.headline)
                        .foregroundStyle(Theme.primaryText)
                        .frame(maxWidth: .infinity, minHeight: Theme.minimumTapTarget)
                }
                .buttonStyle(.glassProminent)
                .tint(Theme.accent)

                Button("How we handle your data") {
                    presentedWebPage = PresentedWebPage(url: AppLinks.privacyPolicy)
                }
                .font(.subheadline)
                .foregroundStyle(Theme.secondaryText)
                .frame(minHeight: Theme.minimumTapTarget)
            }
        }
        .foregroundStyle(Theme.primaryText)
        .padding(.horizontal)
        .padding(.bottom, 8)
        .sheet(item: $presentedWebPage) { page in
            WebPageSheet(url: page.url)
        }
    }

    private func promise(_ text: LocalizedStringKey) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(Theme.accent)
                .accessibilityHidden(true)
        }
    }
}

#if DEBUG
#Preview {
    WelcomeStepView(viewModel: OnboardingViewModel(planner: PlannerViewModel(courses: [], assignments: [])))
        .background(Theme.background)
}
#endif
