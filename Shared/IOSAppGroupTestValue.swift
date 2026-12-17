#if os(iOS)
import Foundation

/// Milestone 1 uses this tiny shared UserDefaults value to prove that the iOS app
/// and widget extension can read and write the same App Group container.
enum IOSAppGroupTestValue {
    static let key = "ios.milestone.testValue"
    static let defaultValue = "Hello from StudyTracker"

    private static var defaults: UserDefaults? {
        UserDefaults(suiteName: StudyStore.appGroupIdentifier)
    }

    static var current: String {
        guard let value = defaults?.string(forKey: key),
              !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return defaultValue
        }
        return value
    }

    static func save(_ value: String) {
        defaults?.set(value, forKey: key)
    }
}
#endif
