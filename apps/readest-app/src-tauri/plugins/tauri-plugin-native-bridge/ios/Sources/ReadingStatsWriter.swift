import Foundation

/// Personal fork (Nina-17/readest): seconds read on one local day.
struct DailySecondsArgs: Codable {
  let date: String
  let seconds: Int
}

/// Personal fork: stores the recent days read for the reading-goal widget,
/// apart from the upstream book snapshot. See
/// docs/design/2026-12-18-ios-reading-widget.md (D-13, D-14).
enum ReadingStatsWriter {
  static func write(
    _ days: [DailySecondsArgs],
    to defaults: UserDefaults? = UserDefaults(suiteName: AppGroupBridge.suiteName)
  ) {
    guard let data = try? JSONEncoder().encode(days) else { return }
    defaults?.set(data, forKey: "readingStatsSnapshot")
  }
}
