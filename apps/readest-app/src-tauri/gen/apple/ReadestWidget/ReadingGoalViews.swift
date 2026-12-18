import SwiftUI
import WidgetKit

// Personal fork (Nina-17/readest): the reading-goal widget's three sizes,
// drawn after docs/design/mockups/2026-12-18-ios-reading-widget/overview-v3.html (row A).

private func goalBookURL(_ hash: String) -> URL { URL(string: "readest://book/\(hash)")! }

private extension ReadingGoal.RGB {
  var color: Color { Color(red: r, green: g, blue: b) }
}

@available(iOS 17.0, *)
struct ReadingGoalView: View {
  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var colorScheme
  let entry: ReadingGoalEntry

  private var books: [WidgetSnapshotBook] { Array(entry.snapshot.books.prefix(2)) }
  private var week: [ReadingGoal.Day] {
    ReadingGoal.week(
      containing: entry.date, calendar: .current, seconds: entry.seconds,
      goalMinutes: entry.goalMinutes)
  }
  private var todaySeconds: Int { entry.seconds[ReadingGoal.key(entry.date, .current)] ?? 0 }
  private var todayProgress: Double {
    min(1, Double(todaySeconds) / Double(entry.goalMinutes * 60))
  }
  private var minutesLeft: Int {
    ReadingGoal.minutesLeft(todaySeconds: todaySeconds, goalMinutes: entry.goalMinutes)
  }
  /// Text and rings: white on the colored schemes, the system's colors otherwise.
  private var ink: Color { entry.scheme == .system ? .primary : .white }
  private var accent: Color { entry.scheme == .system ? .orange : .white }

  var body: some View {
    content
      .foregroundStyle(ink)
      .fontDesign(.rounded)
      .fontWeight(.bold)
      .containerBackground(for: .widget) { background }
  }

  @ViewBuilder private var background: some View {
    switch entry.scheme {
    case .system:
      Color(.systemBackground)
    case .orange:
      let dark = colorScheme == .dark
      LinearGradient(
        colors: dark
          ? [Color(red: 0.66, green: 0.31, blue: 0.10), Color(red: 0.48, green: 0.22, blue: 0.06)]
          : [Color(red: 0.95, green: 0.60, blue: 0.23), Color(red: 0.88, green: 0.44, blue: 0.11)],
        startPoint: .top, endPoint: .bottom)
    case .cover:
      let colors = ReadingGoal.background(average: entry.coverColor, dark: colorScheme == .dark)
      LinearGradient(
        colors: [colors.top.color, colors.bottom.color], startPoint: .top, endPoint: .bottom)
    }
  }

  @ViewBuilder private var content: some View {
    switch family {
    case .systemSmall: small
    case .systemMedium: medium
    default: large
    }
  }

  private var glyph: some View {
    Image("ReadingGoalGlyph").resizable().renderingMode(.template).frame(width: 30, height: 30)
  }

  private func header(_ title: LocalizedStringKey) -> some View {
    HStack(alignment: .top) {
      Text(title).font(.system(size: 16))
      Spacer()
      glyph
    }
  }

  private var goalText: Text {
    minutesLeft == 0
      ? Text("Today's goal reached")
      : family == .systemLarge
        ? Text("\(minutesLeft) min to your daily goal") : Text("\(minutesLeft) min to your goal")
  }

  private var empty: some View {
    Text(entry.snapshot.emptyTitle).font(.system(size: 13)).opacity(0.8)
      .frame(maxWidth: .infinity, maxHeight: .infinity)
  }

  // MARK: Small: cover and icon on top, percent and today's ring below.
  @ViewBuilder private var small: some View {
    if let book = books.first {
      VStack(alignment: .leading, spacing: 0) {
        HStack(alignment: .top) {
          Cover(hash: book.hash, width: 58, height: 92)
          Spacer()
          glyph
        }
        Spacer(minLength: 4)
        HStack(alignment: .center) {
          Text("Finished \(book.percent)%").font(.system(size: 14))
          Spacer()
          GoalRing(progress: todayProgress, size: 20, color: accent)
        }
      }
      .widgetURL(goalBookURL(book.hash))
    } else {
      VStack { header(""); empty }
    }
  }

  // MARK: Medium: two books, then today's ring and the minutes left.
  private var medium: some View {
    VStack(alignment: .leading, spacing: 0) {
      header("Continue")
      if books.isEmpty {
        empty
      } else {
        HStack(alignment: .top, spacing: 10) {
          ForEach(books) { book in
            Link(destination: goalBookURL(book.hash)) {
              HStack(alignment: .top, spacing: 8) {
                Cover(hash: book.hash, width: 46, height: 68)
                VStack(alignment: .leading, spacing: 2) {
                  Text(book.title).lineLimit(3)
                  Text("\(book.percent)%")
                }
                .font(.system(size: 13))
                Spacer(minLength: 0)
              }
            }
            .frame(maxWidth: .infinity)
          }
        }
        .padding(.top, 8)
        Spacer(minLength: 4)
      }
      HStack(spacing: 6) {
        GoalRing(progress: todayProgress, size: 16, color: accent)
        goalText.font(.system(size: 13))
      }
    }
  }

  // MARK: Large: two big covers, then the week of discs.
  private var large: some View {
    VStack(alignment: .leading, spacing: 0) {
      header("Continue")
      if books.isEmpty {
        empty
      } else {
        HStack(spacing: 10) {
          ForEach(books) { book in
            Link(destination: goalBookURL(book.hash)) {
              HStack(spacing: 10) {
                Cover(hash: book.hash, width: 98, height: 156)
                Text("\(book.percent)%").font(.system(size: 14))
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
        .padding(.top, 12)
      }
      Spacer(minLength: 8)
      Text("Today's Reading").font(.system(size: 16))
      HStack {
        ForEach(week, id: \.key) { day in
          DayDisc(day: day, ink: ink, accent: accent)
          if day.key != week.last?.key { Spacer(minLength: 0) }
        }
      }
      .padding(.top, 10)
      goalText.font(.system(size: 14)).frame(maxWidth: .infinity).padding(.top, 12)
    }
  }
}

private struct Cover: View {
  let hash: String
  let width: CGFloat
  let height: CGFloat
  var body: some View {
    Group {
      if let image = WidgetSnapshotStore.coverImage(for: hash) {
        Image(uiImage: image).resizable().fullColorInAccentedMode()
          .aspectRatio(contentMode: .fill)
      } else {
        Color.white.opacity(0.2)
      }
    }
    .frame(width: width, height: height)
    .clipShape(RoundedRectangle(cornerRadius: 3))
    .shadow(color: .black.opacity(0.25), radius: 2.5, y: 2)
  }
}

private struct GoalRing: View {
  let progress: Double
  let size: CGFloat
  let color: Color
  var body: some View {
    let line = size * 0.17
    ZStack {
      Circle().stroke(color.opacity(0.3), lineWidth: line)
      Circle().trim(from: 0, to: progress)
        .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
        .rotationEffect(.degrees(-90))
        .widgetAccentable()
    }
    .padding(line / 2)
    .frame(width: size, height: size)
  }
}

/// A day of the week: solid when the goal was met (its letter cut out), a
/// progress arc around today, an empty outline for days still to come.
private struct DayDisc: View {
  let day: ReadingGoal.Day
  let ink: Color
  let accent: Color

  private var letter: String {
    let calendar = Calendar.current
    return calendar.veryShortStandaloneWeekdaySymbols[calendar.component(.weekday, from: day.date) - 1]
  }

  var body: some View {
    ZStack {
      switch day.kind {
      case .met:
        ZStack {
          Circle().fill(accent.opacity(0.85))
          Text(letter).blendMode(.destinationOut)
        }
        .compositingGroup()
        .widgetAccentable()
      case .past:
        Circle().fill(ink.opacity(0.14))
        Text(letter)
      case .today:
        Circle().fill(ink.opacity(0.14)).padding(3.5)
        Circle().stroke(ink.opacity(0.25), lineWidth: 2.5).padding(1.25)
        Circle().trim(from: 0, to: day.progress)
          .stroke(accent, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
          .rotationEffect(.degrees(-90)).padding(1.25)
          .widgetAccentable()
        Text(letter)
      case .future:
        Circle().stroke(ink.opacity(0.25), lineWidth: 1.5).padding(0.75)
        Text(letter).opacity(0.5)
      }
    }
    .font(.system(size: 15))
    .frame(width: 36, height: 36)
  }
}
