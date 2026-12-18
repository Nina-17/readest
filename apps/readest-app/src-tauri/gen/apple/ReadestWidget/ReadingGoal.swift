import Foundation

/// Personal fork (Nina-17/readest): the reading-goal widget's logic, kept free
/// of SwiftUI so it runs in tests on a Mac.
/// See docs/design/2026-12-18-ios-reading-widget.md.
enum ReadingGoal {
  struct Day: Equatable {
    enum Kind: Equatable { case met, past, today, future }
    let key: String
    let date: Date
    let kind: Kind
    /// Share of the goal read that day, 0...1.
    let progress: Double
  }

  struct RGB: Equatable {
    let r: Double
    let g: Double
    let b: Double

    /// WCAG relative luminance.
    var luminance: Double {
      func linear(_ c: Double) -> Double {
        c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
      }
      return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
    }

    func scaled(_ factor: Double) -> RGB {
      RGB(r: min(1, r * factor), g: min(1, g * factor), b: min(1, b * factor))
    }
  }

  /// White text keeps at least 3:1 contrast (large bold text) up to this luminance.
  static let maxLuminance = 0.3
  static let minLuminance = 0.06
  static let neutralDark = RGB(r: 0.24, g: 0.24, b: 0.26)

  /// Seconds read per local day ("YYYY-MM-DD"), as the app wrote them.
  static func load(from defaults: UserDefaults?) -> [String: Int] {
    struct Entry: Decodable {
      let date: String
      let seconds: Int
    }
    guard
      let data = defaults?.data(forKey: "readingStatsSnapshot"),
      let entries = try? JSONDecoder().decode([Entry].self, from: data)
    else { return [:] }
    return Dictionary(entries.map { ($0.date, $0.seconds) }, uniquingKeysWith: +)
  }

  static func key(_ date: Date, _ calendar: Calendar) -> String {
    let c = calendar.dateComponents([.year, .month, .day], from: date)
    return String(format: "%04d-%02d-%02d", c.year!, c.month!, c.day!)
  }

  /// The calendar week holding `now`, starting on the calendar's first weekday.
  static func week(
    containing now: Date, calendar: Calendar, seconds: [String: Int], goalMinutes: Int
  ) -> [Day] {
    let start = calendar.dateInterval(of: .weekOfYear, for: now)!.start
    let today = calendar.startOfDay(for: now)
    let goal = Double(goalMinutes * 60)
    return (0..<7).map { offset in
      let date = calendar.date(byAdding: .day, value: offset, to: start)!
      let key = key(date, calendar)
      let progress = min(1, Double(seconds[key] ?? 0) / goal)
      let kind: Day.Kind =
        date > today ? .future : progress >= 1 ? .met : date == today ? .today : .past
      return Day(key: key, date: date, kind: kind, progress: date > today ? 0 : progress)
    }
  }

  static func minutesLeft(todaySeconds: Int, goalMinutes: Int) -> Int {
    max(0, Int((Double(goalMinutes * 60 - todaySeconds) / 60).rounded(.up)))
  }

  static func nextMidnight(after now: Date, calendar: Calendar) -> Date {
    calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))!
  }

  /// A gradient from the cover's top and bottom colors (as Apple Books does),
  /// each kept dark enough for white text.
  static func background(top: RGB?, bottom: RGB?, dark: Bool) -> (top: RGB, bottom: RGB) {
    func shade(_ color: RGB?) -> RGB {
      var c = color ?? neutralDark
      if c.luminance < minLuminance {
        c = c.luminance == 0 ? RGB(r: 0.28, g: 0.28, b: 0.28) : c.scaled(1.6)
      }
      while c.luminance > maxLuminance { c = c.scaled(0.92) }
      return dark ? c.scaled(0.7) : c
    }
    return (shade(top), shade(bottom ?? top))
  }
}
