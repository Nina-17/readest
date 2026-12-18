import AppIntents
import SwiftUI
import WidgetKit

// Personal fork (Nina-17/readest): Apple Books-style "Continue" plus
// "Today's Reading" widget. See docs/design/2026-12-18-ios-reading-widget.md.

@available(iOS 17.0, *)
enum GoalMinutes: Int, AppEnum {
  case m5 = 5, m10 = 10, m15 = 15, m20 = 20, m30 = 30, m45 = 45, m60 = 60
  static var typeDisplayRepresentation: TypeDisplayRepresentation = "Daily Goal"
  // Literals: the App Intents metadata extractor reads these at build time.
  static var caseDisplayRepresentations: [GoalMinutes: DisplayRepresentation] = [
    .m5: "5 min", .m10: "10 min", .m15: "15 min", .m20: "20 min",
    .m30: "30 min", .m45: "45 min", .m60: "60 min",
  ]
}

@available(iOS 17.0, *)
enum GoalScheme: String, AppEnum {
  case cover, orange, system
  static var typeDisplayRepresentation: TypeDisplayRepresentation = "Colors"
  static var caseDisplayRepresentations: [GoalScheme: DisplayRepresentation] = [
    .cover: "Cover Color", .orange: "Orange", .system: "System",
  ]
}

@available(iOS 17.0, *)
struct ReadingGoalIntent: WidgetConfigurationIntent {
  static var title: LocalizedStringResource = "Reading Goal"
  @Parameter(title: "Daily Goal", default: .m5) var goal: GoalMinutes
  @Parameter(title: "Colors", default: .cover) var scheme: GoalScheme
}

@available(iOS 17.0, *)
struct ReadingGoalEntry: TimelineEntry {
  let date: Date
  let snapshot: WidgetSnapshot
  let seconds: [String: Int]
  let goalMinutes: Int
  let scheme: GoalScheme
  /// Average colors of the first book's cover, top half and bottom half, for
  /// the cover color scheme.
  let coverTop: ReadingGoal.RGB?
  let coverBottom: ReadingGoal.RGB?
}

@available(iOS 17.0, *)
struct ReadingGoalProvider: AppIntentTimelineProvider {
  func entry(_ date: Date, _ intent: ReadingGoalIntent) -> ReadingGoalEntry {
    let snapshot = WidgetSnapshotStore.load()
    let colors = snapshot.books.first
      .flatMap { WidgetSnapshotStore.coverImage(for: $0.hash) }
      .flatMap(averageColors)
    return ReadingGoalEntry(
      date: date, snapshot: snapshot,
      seconds: ReadingGoal.load(from: UserDefaults(suiteName: WidgetSnapshotStore.suiteName)),
      goalMinutes: intent.goal.rawValue, scheme: intent.scheme,
      coverTop: colors?.top, coverBottom: colors?.bottom)
  }

  func placeholder(in context: Context) -> ReadingGoalEntry { entry(Date(), ReadingGoalIntent()) }

  func snapshot(for intent: ReadingGoalIntent, in context: Context) async -> ReadingGoalEntry {
    entry(Date(), intent)
  }

  // Now, and again at midnight so today starts at zero; the app reloads on change.
  func timeline(for intent: ReadingGoalIntent, in context: Context) async -> Timeline<
    ReadingGoalEntry
  > {
    let now = Date()
    let midnight = ReadingGoal.nextMidnight(after: now, calendar: .current)
    return Timeline(entries: [entry(now, intent), entry(midnight, intent)], policy: .atEnd)
  }
}

/// The cover scaled down to two pixels: its top half and its bottom half.
private func averageColors(_ image: UIImage) -> (top: ReadingGoal.RGB, bottom: ReadingGoal.RGB)? {
  guard let cgImage = image.cgImage else { return nil }
  var pixels = [UInt8](repeating: 0, count: 8)
  guard
    let context = CGContext(
      data: &pixels, width: 1, height: 2, bitsPerComponent: 8, bytesPerRow: 4,
      space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
  else { return nil }
  context.interpolationQuality = .medium
  context.draw(cgImage, in: CGRect(x: 0, y: 0, width: 1, height: 2))
  // A bitmap context's first row in memory is the top of the image.
  func rgb(_ i: Int) -> ReadingGoal.RGB {
    .init(r: Double(pixels[i]) / 255, g: Double(pixels[i + 1]) / 255, b: Double(pixels[i + 2]) / 255)
  }
  return (rgb(0), rgb(4))
}

@available(iOS 17.0, *)
struct ReadingGoalWidget: Widget {
  var body: some WidgetConfiguration {
    AppIntentConfiguration(
      kind: "ReadingGoalWidget", intent: ReadingGoalIntent.self, provider: ReadingGoalProvider()
    ) { entry in
      ReadingGoalView(entry: entry)
    }
    .configurationDisplayName("Reading Goal")
    .description("Continue reading and track your daily goal.")
    .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    .contentMarginsDisabled()  // the views set Apple Books' own margins
  }
}
