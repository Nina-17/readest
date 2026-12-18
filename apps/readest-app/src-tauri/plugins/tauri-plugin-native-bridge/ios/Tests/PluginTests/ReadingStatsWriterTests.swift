import XCTest

@testable import tauri_plugin_native_bridge

/// Personal fork: the reading-goal widget reads this JSON from the App Group.
final class ReadingStatsWriterTests: XCTestCase {
  func testWritesTheDaysAsJSONUnderTheSnapshotKey() throws {
    let defaults = try XCTUnwrap(UserDefaults(suiteName: "ReadingStatsWriterTests"))
    defaults.removePersistentDomain(forName: "ReadingStatsWriterTests")
    ReadingStatsWriter.write([DailySecondsArgs(date: "2026-12-18", seconds: 120)], to: defaults)
    let data = try XCTUnwrap(defaults.data(forKey: "readingStatsSnapshot"))
    let days = try XCTUnwrap(JSONSerialization.jsonObject(with: data) as? [[String: Any]])
    XCTAssertEqual(days.count, 1)
    XCTAssertEqual(days[0]["date"] as? String, "2026-12-18")
    XCTAssertEqual(days[0]["seconds"] as? Int, 120)
  }
}
