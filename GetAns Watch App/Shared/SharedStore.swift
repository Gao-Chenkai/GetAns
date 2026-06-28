import Foundation

// MARK: - Shared App Group bridge
// Thin wrapper over the App Group `UserDefaults` suite. The main watch app
// writes the latest snapshot; the widget extension reads it. Both processes
// share the same container, so there's no IPC needed — UserDefaults changes
// are visible to the widget at the next timeline reload.
//
// `UserDefaults(suiteName:)` returns `nil` when the App Group capability is
// not enabled on the target that links this code, so every call site is
// defensive. Without the capability, the widget simply shows the placeholder.
enum SharedStore {
    static let appGroupID = "group.com.GaoChenkai.GetAns"
    static let snapshotKey = "GetAns.lastSolve.v1"

    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupID)
    }

    static func write(_ snapshot: LastSolveSnapshot) {
        guard let defaults = sharedDefaults else { return }
        guard let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: snapshotKey)
    }

    static func read() -> LastSolveSnapshot? {
        guard let defaults = sharedDefaults,
              let data = defaults.data(forKey: snapshotKey) else { return nil }
        return try? JSONDecoder().decode(LastSolveSnapshot.self, from: data)
    }
}
