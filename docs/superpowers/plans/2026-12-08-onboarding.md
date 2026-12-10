# First-Launch Onboarding Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Show a welcome / privacy-promise screen and an optional quick-add class list on first launch, then the tab bar.

**Architecture:** A feature-scoped `OnboardingViewModel` (ObservableObject) owns the step, the draft class list and the finished flag, writing classes through the shared `PlannerViewModel`. `HomeworkPalApp` reads the flag with `@AppStorage` and shows `OnboardingView` in place of `RootTabView` until it's set.

**Tech Stack:** Swift 6, SwiftUI, Combine ObservableObject, UserDefaults/@AppStorage, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-08-onboarding-design.md`

## Global Constraints

- iOS 27 target; follow `Documents/CLAUDE.md` (feature-scoped `ObservableObject` VM owned with `@StateObject`, no logic in views, `Theme` tokens, Dynamic Type, `#Preview` wrapped in `#if DEBUG` when it uses DEBUG-only helpers).
- **Never run tests or simulators.** Verify by compiling only:
  `xcodebuild build -project HomeworkPal.xcodeproj -scheme HomeworkPal -destination 'generic/platform=iOS Simulator' -derivedDataPath /tmp/hp-onboarding` then the same with `build-for-testing` (build the app first: the test target has no dependency on it). Expected: `** BUILD SUCCEEDED **` / `** TEST BUILD SUCCEEDED **`. Delete `/tmp/hp-onboarding` at the end.
- Copy (exact): title "HomeworkPal"; promise lines "No account.", "No ads.", "Your data stays on your device."; buttons "Get Started", "How we handle your data", "Continue", "Skip for now"; step title "Add Your Classes"; field prompt "Class name"; duplicate message "You already added a class named \"<name>\"."; color dot label "Color: <color name>", remove label "Remove <name>".
- No permission prompts, no account.
- Branch `features/onboarding`; one commit per task ending `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`.

## Review Focus

1. **Name typed but Return not pressed, then Continue** — the student expects that class saved. (Task 1: `continueIncludesUnsubmittedName`.)
2. **A class fails to save** — onboarding must stay open, keep only the unsaved rows, and not duplicate the saved ones on retry. (Task 1: `failedSaveKeepsOnboardingOpenWithUnsavedClasses`.)
3. **Existing install or synced data** — a student who already has classes must not be sent through onboarding; but a partial save during onboarding must not trigger that skip. (Task 1: `existingPlannerDataSkipsOnboarding`, `plannerDataDoesNotSkipAfterGetStarted`; Task 3 wires it.)
4. **Same name with different case or spaces** ("english ", "English") — rejected as a duplicate. (Task 1: `duplicateNameIgnoringCaseIsRejected`.)
5. **More classes than suggested colors (19+)** — adding still works and reuses colors instead of failing. (Task 1: `colorsWrapWhenAllAreUsed`.)

---

### Task 1: Onboarding view model and flag

**Files:**
- Modify: `HomeworkPal/Features/Settings/Models/PreferenceKey.swift`
- Create: `HomeworkPal/Features/Onboarding/ViewModels/OnboardingViewModel.swift`
- Test: `HomeworkPalTests/Features/Onboarding/OnboardingViewModelTests.swift`

**Interfaces:**
- Produces: `PreferenceKey.hasCompletedOnboarding = "hasCompletedOnboarding"`, appended to `PreferenceKey.allKeys` (so Clear Data resets it).
- Produces `@MainActor final class OnboardingViewModel: ObservableObject`:
  - `enum Step { case welcome, addClasses }`
  - `struct DraftClass: Identifiable, Equatable { let id: UUID; var name: String; var colorHex: String }`
  - `init(planner: PlannerViewModel, userDefaults: UserDefaults = .standard)`
  - `@Published private(set) var step: Step` (starts `.welcome`)
  - `@Published var newClassName: String`
  - `@Published private(set) var draftClasses: [DraftClass]`
  - `@Published private(set) var duplicateName: String?` — set when the last add was a duplicate; cleared by the next successful add or when `newClassName` changes
  - `let colorOptions: [CourseColorOption]` (`CourseColorOption.all`)
  - `var hasDraftClasses: Bool`
  - `func getStarted()`, `func addDraftClass()`, `func removeDraftClass(_ draft: DraftClass)`, `func setColor(_ hex: String, for draft: DraftClass)`
  - `func finish()` — Continue and Skip both call this
  - `func skipIfPlannerHasData()` — sets the flag if the planner has any courses or assignments, but only while `step == .welcome` (once the student is adding classes, their own saves must not close onboarding)
  - `var isFinished: Bool` (reads the flag)

- [ ] **Step 1: Write the failing tests.** Use `PlannerViewModel(courses: [], assignments: [])` and a fresh `UserDefaults(suiteName: "OnboardingViewModelTests-\(UUID())")` per test (remove the domain in `defer`).
  - `startsOnWelcomeAndGetStartedMovesToClasses`: `step == .welcome`; after `getStarted()`, `step == .addClasses`.
  - `addingAssignsNextUnusedSuggestedColor`: add "English", "Chemistry" → `draftClasses.map(\.colorHex) == [suggestionOrder[0].hex, suggestionOrder[1].hex]`, `newClassName == ""`.
  - `nameIsTrimmed`: `newClassName = "  Biology "` → `draftClasses.first?.name == "Biology"`.
  - `blankNameIsIgnored`: `"   "` → `draftClasses.isEmpty`, `duplicateName == nil`.
  - `duplicateNameIgnoringCaseIsRejected`: add "English", then `"english "` → `draftClasses.count == 1`, `duplicateName == "english"`.
  - `removingAndRecoloring`: remove one of two drafts → count 1; `setColor(CourseColorOption.slate.hex, for:)` → that draft's `colorHex == slate.hex`.
  - `colorsWrapWhenAllAreUsed`: add 19 distinct names → `draftClasses.count == 19`; the 19th has a non-empty `colorHex` from `CourseColorOption.all`.
  - `continueSavesClassesAndFinishes`: two drafts, `finish()` → `planner.courses.map(\.name) == ["English", "Chemistry"]`, every `kind == .schoolClass`, colors match drafts, `isFinished`.
  - `continueIncludesUnsubmittedName`: draft "English", `newClassName = "Biology"`, `finish()` → planner names `["English", "Biology"]`.
  - `skipFinishesWithoutSaving`: no drafts, `finish()` → `planner.courses.isEmpty`, `isFinished`.
  - `failedSaveKeepsOnboardingOpenWithUnsavedClasses`: `PlannerViewModel(persistence: UnavailablePlannerService())`, one draft, `finish()` → `!isFinished`, `draftClasses.count == 1`.
  - `existingPlannerDataSkipsOnboarding`: planner with `Course.sampleData` → `skipIfPlannerHasData()` → `isFinished`; with an empty planner → `!isFinished`.
  - `plannerDataDoesNotSkipAfterGetStarted`: empty planner, `getStarted()`, then `planner.addCourse(.english)`, `skipIfPlannerHasData()` → `!isFinished`.
- [ ] **Step 2: Implement.** Next color = first `CourseColorOption.suggestionOrder` hex not used by drafts or `planner.courses`, else `suggestionOrder[draftClasses.count % count]`. Duplicate check normalizes (trim + lowercase) against drafts and `planner.courses`. `finish()`: submit a non-blank `newClassName` first (dropping it silently if it's a duplicate), then `planner.addCourse` each draft as `Course(id: draft.id, name:, colorHex:, kind: .schoolClass, location: nil)`; drop drafts whose id now appears in `planner.courses`; set the flag only if no drafts remain.
- [ ] **Step 3: Verify** — app and test builds succeed (Global Constraints commands).
- [ ] **Step 4: Commit** — `Add onboarding view model and completion flag`

### Task 2: Onboarding screens

**Files:**
- Modify: `HomeworkPal/Features/Onboarding/Views/OnboardingView.swift` (replace placeholder)
- Create: `HomeworkPal/Features/Onboarding/Views/WelcomeStepView.swift`, `HomeworkPal/Features/Onboarding/Views/AddClassesStepView.swift`

**Interfaces:**
- Consumes: Task 1's `OnboardingViewModel`.
- Produces: `struct OnboardingView: View` with `init(planner: PlannerViewModel)`, owning the VM via `@StateObject`; child views take `@ObservedObject var viewModel: OnboardingViewModel`.

- [ ] **Step 1: Implement `WelcomeStepView`.** App name, the three promise lines each with a checkmark icon (decorative, `accessibilityHidden`), **Get Started** (`.glassProminent`, `Theme.accent` tint, `Theme.primaryText` label, like the Add buttons), and a plain "How we handle your data" button presenting `WebPageSheet(url: AppLinks.privacyPolicy)` via `.sheet(item:)` with `PresentedWebPage`.
- [ ] **Step 2: Implement `AddClassesStepView`.** "Add Your Classes" title; a `List` of drafts, each row a `Menu` color dot (lists `colorOptions` by name, label "Color: <name>"), the name, and an ✕ button (label "Remove <name>"); a trailing row `TextField("Class name")` bound to `newClassName`, `.submitLabel(.next)`, `.onSubmit(viewModel.addDraftClass)`, kept focused with `@FocusState` after submit; `duplicateName` shown under the field in `Theme.secondaryText`; bottom button reads "Continue" when `hasDraftClasses`, otherwise "Skip for now", calling `finish()`.
- [ ] **Step 3: Implement `OnboardingView`.** Switches on `viewModel.step` with a default transition; shows the planner's error alert ("Something Went Wrong", bound to `planner.isShowingError`, message `planner.errorMessage`) since `RootTabView` isn't on screen; `Theme.background`.
- [ ] **Step 4: Previews** (in `#if DEBUG`): `OnboardingView(planner: PlannerViewModel(courses: [], assignments: []))`; `AddClassesStepView` with two drafts.
- [ ] **Step 5: Verify** — both builds succeed.
- [ ] **Step 6: Commit** — `Add welcome and add-your-classes onboarding screens`

### Task 3: Show onboarding on first launch

**Files:**
- Modify: `HomeworkPal/App/HomeworkPalApp.swift`
- Modify: `HomeworkPal/Features/Onboarding/Views/OnboardingView.swift`

**Interfaces:**
- Consumes: `PreferenceKey.hasCompletedOnboarding`, `OnboardingView(planner:)`, `OnboardingViewModel.skipIfPlannerHasData()`.

- [ ] **Step 1: Wire the app.** Add `@AppStorage(PreferenceKey.hasCompletedOnboarding) private var hasCompletedOnboarding = false`. Inside `WindowGroup`, wrap a `Group { if hasCompletedOnboarding { RootTabView() } else { OnboardingView(planner: planner) } }` and move the existing `.environment`, `.tint`, `.task` and `.onChange` modifiers onto the `Group` unchanged, so background work runs on either screen.
- [ ] **Step 2: Skip for existing data.** In `OnboardingView`, call `viewModel.skipIfPlannerHasData()` from `.onChange(of: !planner.courses.isEmpty || !planner.assignments.isEmpty, initial: true)` — i.e. on appear and whenever the planner gains data (load or sync). The VM ignores it after Get Started.
- [ ] **Step 3: Verify** — both builds succeed. Manual check for the developer: delete the app → launch shows Welcome → Get Started → add two classes → Continue → Dashboard; relaunch goes straight to Dashboard; Settings → Clear Data → Welcome again.
- [ ] **Step 4: Commit** — `Show onboarding on first launch`
