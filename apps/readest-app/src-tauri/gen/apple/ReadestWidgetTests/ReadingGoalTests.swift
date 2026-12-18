import XCTest

@testable import ReadingGoal

/// Personal fork: the reading-goal widget's pure logic. Not part of the Xcode
/// project; run on a Mac with swiftc (see the implementation plan).
final class ReadingGoalTests: XCTestCase {
  func calendar(firstWeekday: Int) -> Calendar {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    calendar.firstWeekday = firstWeekday
    return calendar
  }

  func date(_ text: String) -> Date {
    let formatter = ISO8601DateFormatter()
    formatter.timeZone = TimeZone(identifier: "Asia/Tokyo")!
    formatter.formatOptions = [.withFullDate, .withTime, .withColonSeparatorInTime]
    return formatter.date(from: text)!
  }

  // 2026-12-18 is a Friday.
  let seconds = ["2026-12-14": 300, "2026-12-15": 120, "2026-12-18": 60]

  func testSundayFirstWeekMarksMetPastTodayAndFuture() {
    let week = ReadingGoal.week(
      containing: date("2026-12-18T15:00:00"), calendar: calendar(firstWeekday: 1),
      seconds: seconds, goalMinutes: 5)
    XCTAssertEqual(week.map(\.key).first, "2026-12-13")
    XCTAssertEqual(
      week.map(\.kind), [.past, .met, .past, .past, .past, .today, .future])
    XCTAssertEqual(week[2].progress, 0.4, accuracy: 0.001)
    XCTAssertEqual(week[5].progress, 0.2, accuracy: 0.001)
  }

  func testMondayFirstWeekPutsSundayLast() {
    let week = ReadingGoal.week(
      containing: date("2026-12-20T09:00:00"), calendar: calendar(firstWeekday: 2),
      seconds: seconds, goalMinutes: 5)
    XCTAssertEqual(week.map(\.key).first, "2026-12-14")
    XCTAssertEqual(week.last?.key, "2026-12-20")
    XCTAssertEqual(week.last?.kind, .today)
  }

  func testTodayMeetingTheGoalExactlyCountsAsMet() {
    let week = ReadingGoal.week(
      containing: date("2026-12-18T15:00:00"), calendar: calendar(firstWeekday: 1),
      seconds: ["2026-12-18": 300], goalMinutes: 5)
    XCTAssertEqual(week[5].kind, .met)
    XCTAssertEqual(ReadingGoal.minutesLeft(todaySeconds: 300, goalMinutes: 5), 0)
  }

  func testMinutesLeftRoundsUp() {
    XCTAssertEqual(ReadingGoal.minutesLeft(todaySeconds: 0, goalMinutes: 5), 5)
    XCTAssertEqual(ReadingGoal.minutesLeft(todaySeconds: 61, goalMinutes: 5), 4)
    XCTAssertEqual(ReadingGoal.minutesLeft(todaySeconds: 600, goalMinutes: 5), 0)
  }

  func testJustAfterMidnightTodayStartsAtZero() {
    let week = ReadingGoal.week(
      containing: date("2026-12-19T00:05:00"), calendar: calendar(firstWeekday: 1),
      seconds: seconds, goalMinutes: 5)
    XCTAssertEqual(week[5].kind, .past)  // the 18th
    XCTAssertEqual(week[6].kind, .today)
    XCTAssertEqual(week[6].progress, 0)
  }

  func testNextMidnightIsTheStartOfTomorrow() {
    XCTAssertEqual(
      ReadingGoal.nextMidnight(after: date("2026-12-18T23:59:00"), calendar: calendar(firstWeekday: 1)),
      date("2026-12-19T00:00:00"))
  }

  func testReadsTheSnapshotAndToleratesItsAbsence() throws {
    let defaults = try XCTUnwrap(UserDefaults(suiteName: "ReadingGoalTests"))
    defaults.removePersistentDomain(forName: "ReadingGoalTests")
    XCTAssertEqual(ReadingGoal.load(from: defaults), [:])
    defaults.set(
      Data(#"[{"date":"2026-12-18","seconds":120}]"#.utf8), forKey: "readingStatsSnapshot")
    XCTAssertEqual(ReadingGoal.load(from: defaults), ["2026-12-18": 120])
  }

  func testCoverColorIsDarkenedForWhiteText() {
    let white = ReadingGoal.background(top: .init(r: 1, g: 1, b: 1), bottom: nil, dark: false)
    XCTAssertLessThanOrEqual(white.top.luminance, ReadingGoal.maxLuminance + 0.001)
    let black = ReadingGoal.background(top: .init(r: 0, g: 0, b: 0), bottom: nil, dark: false)
    XCTAssertGreaterThanOrEqual(black.top.luminance, ReadingGoal.minLuminance - 0.001)
    let red = ReadingGoal.background(top: .init(r: 0.9, g: 0.2, b: 0.2), bottom: nil, dark: false)
    XCTAssertGreaterThan(red.top.r, red.top.g)  // keeps the hue
    let redDark = ReadingGoal.background(top: .init(r: 0.9, g: 0.2, b: 0.2), bottom: nil, dark: true)
    XCTAssertLessThan(redDark.top.luminance, red.top.luminance)
  }

  /// Like Apple Books: the top of the gradient comes from the top of the cover,
  /// the bottom from its bottom, each darkened on its own.
  func testGradientTakesTheCoversTopAndBottom() {
    let purple = ReadingGoal.RGB(r: 0.6, g: 0.5, b: 0.65)
    let teal = ReadingGoal.RGB(r: 0.3, g: 0.6, b: 0.6)
    let colors = ReadingGoal.background(top: purple, bottom: teal, dark: false)
    XCTAssertGreaterThan(colors.top.b, colors.top.g)
    XCTAssertGreaterThan(colors.bottom.g, colors.bottom.r)
    XCTAssertLessThanOrEqual(colors.bottom.luminance, ReadingGoal.maxLuminance + 0.001)
  }

  func testNoCoverFallsBackToNeutralDark() {
    let fallback = ReadingGoal.background(top: nil, bottom: nil, dark: false)
    XCTAssertEqual(fallback.top.r, fallback.top.g, accuracy: 0.05)
    XCTAssertLessThanOrEqual(fallback.top.luminance, ReadingGoal.maxLuminance + 0.001)
  }
}
