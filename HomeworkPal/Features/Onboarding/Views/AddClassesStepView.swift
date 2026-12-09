import SwiftUI

/// A quick list for typing in the student's classes, each given a suggested color they can change.
struct AddClassesStepView: View {
    @ObservedObject var viewModel: OnboardingViewModel

    @FocusState private var isNameFieldFocused: Bool

    private static let dotSize: CGFloat = 14

    var body: some View {
        List {
            Section {
                ForEach(viewModel.draftClasses) { draft in
                    row(for: draft)
                }
                nameField
            } header: {
                Text("Add Your Classes")
                    .font(.largeTitle.bold())
                    .foregroundStyle(Theme.primaryText)
                    .textCase(nil)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, 8)
            }
            .listRowBackground(Theme.surface)
        }
        .scrollContentBackground(.hidden)
        .foregroundStyle(Theme.primaryText)
        .animation(.default, value: viewModel.draftClasses)
        .safeAreaInset(edge: .bottom) {
            Button {
                viewModel.finish()
            } label: {
                Text(viewModel.hasClassesToSave ? "Continue" : "Skip for now")
                    .font(.headline)
                    .foregroundStyle(Theme.primaryText)
                    .frame(maxWidth: .infinity, minHeight: Theme.minimumTapTarget)
            }
            .buttonStyle(.glassProminent)
            .tint(Theme.accent)
            .padding(.horizontal)
            .padding(.bottom, 8)
        }
        .onAppear { isNameFieldFocused = true }
    }

    private func row(for draft: OnboardingViewModel.DraftClass) -> some View {
        HStack {
            colorMenu(for: draft)
            Text(draft.name)
            Spacer()
            Button {
                viewModel.removeDraftClass(draft)
            } label: {
                Image(systemName: "xmark")
                    .foregroundStyle(Theme.secondaryText)
                    .frame(minWidth: Theme.minimumTapTarget, minHeight: Theme.minimumTapTarget)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("Remove \(draft.name)"))
        }
    }

    private func colorMenu(for draft: OnboardingViewModel.DraftClass) -> some View {
        let colorName = viewModel.colorOptions.first { $0.hex == draft.colorHex }.map { String(localized: $0.name) } ?? ""
        return Menu {
            ForEach(viewModel.colorOptions) { option in
                Button {
                    viewModel.setColor(option.hex, for: draft)
                } label: {
                    if option.hex == draft.colorHex {
                        Label(option.name, systemImage: "checkmark")
                    } else {
                        Text(option.name)
                    }
                }
            }
        } label: {
            Circle()
                .fill(Color(hex: draft.colorHex) ?? Theme.accent)
                .frame(width: Self.dotSize, height: Self.dotSize)
                .frame(minWidth: Theme.minimumTapTarget, minHeight: Theme.minimumTapTarget)
                .contentShape(.rect)
        }
        .accessibilityLabel(Text("Color: \(colorName)"))
    }

    private var nameField: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Circle()
                    .strokeBorder(Theme.secondaryText, lineWidth: 1)
                    .frame(width: Self.dotSize, height: Self.dotSize)
                    .frame(minWidth: Theme.minimumTapTarget, minHeight: Theme.minimumTapTarget)
                    .accessibilityHidden(true)
                TextField("Class name", text: $viewModel.newClassName)
                    .focused($isNameFieldFocused)
                    .submitLabel(.next)
                    .onSubmit {
                        viewModel.addDraftClass()
                        // Stays in the field so the next class can be typed straight away. Refocused on the
                        // next turn, after Return has resigned the field, so the change isn't lost.
                        Task { @MainActor in isNameFieldFocused = true }
                    }
            }
            if let duplicateName = viewModel.duplicateName {
                Text("You already added a class named \"\(duplicateName)\".")
                    .font(.footnote)
                    .foregroundStyle(Theme.secondaryText)
            }
        }
    }
}

#if DEBUG
#Preview {
    let viewModel = OnboardingViewModel(planner: PlannerViewModel(courses: [], assignments: []))
    for name in ["English", "Chemistry"] {
        viewModel.newClassName = name
        viewModel.addDraftClass()
    }
    viewModel.getStarted()
    return AddClassesStepView(viewModel: viewModel)
        .background(Theme.background)
}
#endif
