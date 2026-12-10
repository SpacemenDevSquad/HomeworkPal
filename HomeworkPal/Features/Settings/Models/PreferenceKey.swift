import Foundation

/// `UserDefaults` keys for the student's settings, kept in one place so reading, writing, and clearing agree.
enum PreferenceKey {
    static let notificationsEnabled = "notificationsEnabled"
    static let reminderLeadTimes = "reminderLeadTimes"
    static let dailySummaryEnabled = "dailySummaryEnabled"
    static let dailySummaryMinutesAfterMidnight = "dailySummaryMinutesAfterMidnight"
    static let overdueRemindersEnabled = "overdueRemindersEnabled"
    static let iCloudSyncEnabled = "iCloudSyncEnabled"
    /// When this device last finished syncing with iCloud successfully.
    static let lastICloudSyncDate = "lastICloudSyncDate"
    /// Set once the student finishes or skips first-launch onboarding.
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
    /// How Upcoming orders assignments within each section (`UpcomingSortOrder` raw value).
    static let upcomingSortOrder = "upcomingSortOrder"

    /// Every key above, so Clear Data can remove them all.
    static let allKeys = [
        notificationsEnabled,
        reminderLeadTimes,
        dailySummaryEnabled,
        dailySummaryMinutesAfterMidnight,
        overdueRemindersEnabled,
        iCloudSyncEnabled,
        lastICloudSyncDate,
        hasCompletedOnboarding,
        upcomingSortOrder
    ]
}
