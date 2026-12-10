# First-Launch Onboarding — Design

**Date:** 2026-12-08
**Source:** `Documents/project_description.md`, MVP1 "Welcome / Privacy Promise" and "Add Your Classes (onboarding)", First-launch flow, MVP1 Task 1

## Intent

A new student should feel confident and not overwhelmed. The first launch makes the privacy promise, then helps
them get their classes in fast, landing on a working Upcoming list within about a minute (MVP1 Task 1).

## Goals

- Welcome screen with the three-line promise and **Get Started**.
- An optional **Add Your Classes** step: type names, colors are suggested, change a color with one tap.
- Shown once per install; never again after finishing or skipping.

## Non-goals (later)

- Highlighting buttons with a glow when the app is fresh (the student's idea, deferred).
- A feature tour.
- Notification permission (the spec asks for it in context, the first time a reminder is set).
- Restoring from iCloud on the welcome screen (MVP4).

## Anti-goals

- Anything that blocks reaching the app: every step can be skipped.
- Asking for any permission or account.

## Approaches considered

| Approach | Trade-off | Decision |
|---|---|---|
| **A. Quick-add list** — inline rows, auto-suggested colors, tap the dot to change | Fastest for six classes; new screen; no type/location fields | **Chosen** |
| B. Reuse the full Add Class form per class | Less new code; one full form per class is slow | Rejected |
| Send the student to the Activities tab instead | Not what the spec asks for | Rejected |

## Design

### Welcome

```
        HomeworkPal

  ✓ No account.
  ✓ No ads.
  ✓ Your data stays on your device.

     [ Get Started ]
   How we handle your data
```

- "How we handle your data" opens `AppLinks.privacyPolicy` in the existing `WebPageSheet`.

### Add Your Classes

```
Add Your Classes
┌───────────────────────────┐
│ ● English               ✕ │
│ ● Chemistry             ✕ │
│ ● Class name…             │
└───────────────────────────┘
[ Continue ]   (reads "Skip for now" while the list is empty)
```

- Typing a name and pressing Return adds a row and keeps focus in the empty field for the next class.
- Each new class gets the first color from `CourseColorOption.suggestionOrder` not already used in the list.
- Tapping a row's dot opens a menu of `CourseColorOption.all` by name; ✕ removes the row.
- Blank names are ignored. A name matching one already in the list (ignoring case and surrounding spaces) is not
  added, and the field shows "You already added a class named …".
- All entries are `CourseKind.schoolClass`; type and location can be edited later in Activities.
- **Continue** saves every listed class through `PlannerViewModel.addCourse`, then finishes onboarding.
  **Skip for now** (shown instead when the list is empty) finishes without saving.
- After finishing, the app shows the tab bar on Dashboard.

### Calls I made (reviewable)

- **When it shows:** while `PreferenceKey.hasCompletedOnboarding` is false. If the planner already has classes or
  assignments once loaded (an existing install, or data that synced in), the flag is set and onboarding is skipped.
- **Clear Data** in Settings removes the flag (it joins `PreferenceKey.allKeys`), so the app starts fresh with the
  welcome screen.
- **How it's shown:** `HomeworkPalApp` shows the onboarding in place of `RootTabView` until it's finished, rather
  than as a cover on top of the tab bar. That avoids presenting over a screen that may itself be presenting, and
  the app-wide tasks (notifications, sync) keep running either way.
- **Save errors:** the onboarding shows the planner's "Something Went Wrong" alert itself, since `RootTabView`
  (which normally shows it) isn't on screen yet. If any class fails to save, onboarding stays open so nothing is
  silently lost.
- Uses `Theme` colors, Dynamic Type, VoiceOver labels for the color dot and ✕, and `Localizable.xcstrings`.

### Structure

- `Features/Onboarding/Views/OnboardingView.swift` — replaces the placeholder; hosts the two steps.
- `Features/Onboarding/Views/WelcomeStepView.swift`, `AddClassesStepView.swift`.
- `Features/Onboarding/ViewModels/OnboardingViewModel.swift` — feature-scoped `ObservableObject`: step, the
  draft class list, color suggestions, duplicate check, finish/skip.
- `PreferenceKey.hasCompletedOnboarding`; `HomeworkPalApp` chooses onboarding or tab bar.

## Testing

Swift Testing unit tests for `OnboardingViewModel` (written and compiled, run by the developer):
adding assigns the next unused suggested color; blank names are ignored; duplicates are rejected with a message;
removing a row; changing a color; Continue saves the classes and sets the flag; skipping sets the flag and saves
nothing; existing planner data skips onboarding; a failed save keeps onboarding open.

## Left to the builder

Exact spacing, typography, and animation between steps, within the existing `Theme`.
