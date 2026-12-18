import SwiftUI
import WidgetKit

// Personal fork (Nina-17/readest): the reading-goal widget's three sizes,
// drawn after docs/design/mockups/2026-12-18-ios-reading-widget/overview-v3.html (row A).

private func goalBookURL(_ hash: String) -> URL { URL(string: "readest://book/\(hash)")! }

private extension ReadingGoal.RGB {
  var color: Color { Color(red: r, green: g, blue: b) }
}

/// Colors of one scheme, sampled from Apple Books' widgets for the orange one.
private struct Palette {
  let title: Color
  let icon: Color
  let soft: Color
  let goal: Color
  let metFill: Color
  let metLetter: Color
  let pastFill: Color
  let pastLetter: Color
  let ring: Color
  let progress: Color
  let futureLetter: Color
}

// Sizes in points, measured on Apple Books' widgets (Mason's iPad, 2026-12-18).
private enum Layout {
  static let side: CGFloat = 15.3
  static let titleTop: CGFloat = 16.2
  static let iconTop: CGFloat = 16
  static let iconHeight: CGFloat = 17
  static let headerHeight: CGFloat = 36.2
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
  private var coverColors: (top: ReadingGoal.RGB, bottom: ReadingGoal.RGB) {
    ReadingGoal.background(
      top: entry.coverTop, bottom: entry.coverBottom, dark: colorScheme == .dark)
  }

  /// Apple Books in dark mode: grays on a dark gradient, the icon in orange.
  private var appleDark: Bool { entry.scheme != .cover && colorScheme == .dark }

  private var palette: Palette {
    if appleDark {
      let gray = Color(red: 0.094, green: 0.094, blue: 0.098)
      return Palette(
        title: .white, icon: Color(red: 0.957, green: 0.675, blue: 0.278),
        soft: Color(red: 0.824, green: 0.824, blue: 0.839),
        goal: Color(red: 0.741, green: 0.741, blue: 0.761), metFill: .white.opacity(0.41),
        metLetter: .black, pastFill: .white.opacity(0.22), pastLetter: gray,
        ring: .white.opacity(0.22), progress: .white, futureLetter: .white.opacity(0.23))
    }
    switch entry.scheme {
    case .orange:
      let cream = Color(red: 1, green: 0.992, blue: 0.8)
      let deep = Color(red: 0.63, green: 0.32, blue: 0.06)
      return Palette(
        title: .white, icon: .white, soft: cream, goal: cream, metFill: cream.opacity(0.6),
        metLetter: Color(red: 0.584, green: 0.408, blue: 0.141), pastFill: deep.opacity(0.3),
        pastLetter: cream.opacity(0.55), ring: cream.opacity(0.3), progress: .white,
        futureLetter: deep.opacity(0.7))
    case .cover:
      return Palette(
        title: .white, icon: .white, soft: .white.opacity(0.9), goal: .white.opacity(0.9),
        metFill: .white.opacity(0.6),
        metLetter: coverColors.bottom.color, pastFill: .black.opacity(0.15),
        pastLetter: .white.opacity(0.55), ring: .white.opacity(0.3), progress: .white,
        futureLetter: .black.opacity(0.35))
    case .system:
      return Palette(
        title: .primary, icon: .primary, soft: .secondary, goal: .secondary, metFill: .orange, metLetter: .white,
        pastFill: .orange.opacity(0.15), pastLetter: .orange, ring: .orange.opacity(0.25),
        progress: .orange, futureLetter: .secondary)
    }
  }

  var body: some View {
    content
      .foregroundStyle(palette.title)
      .fontDesign(.rounded)
      .fontWeight(.bold)
      .containerBackground(for: .widget) { background }
  }

  @ViewBuilder private var background: some View {
    if appleDark {
      // The system's dark widget gray, lighter at the top and darker at the
      // bottom, as Apple Books draws it (so it sits level with other widgets).
      ZStack {
        Color(.systemBackground)
        LinearGradient(
          colors: [.white.opacity(0.1), .black.opacity(0.3)], startPoint: .top,
          endPoint: .bottom)
      }
    } else {
      lightBackground
    }
  }

  @ViewBuilder private var lightBackground: some View {
    switch entry.scheme {
    case .system:
      Color(.systemBackground)
    case .orange:
      // Apple Books' orange: yellow at the top, red-orange at the bottom.
      LinearGradient(
        colors: [
          Color(red: 1, green: 0.667, blue: 0.094), Color(red: 0.965, green: 0.412, blue: 0.11),
        ],
        startPoint: .top, endPoint: .bottom)
    case .cover:
      LinearGradient(
        colors: [coverColors.top.color, coverColors.bottom.color],
        startPoint: .top, endPoint: .bottom)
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
    Image("ReadingGoalGlyph").resizable().renderingMode(.template)
      .aspectRatio(contentMode: .fit).frame(height: Layout.iconHeight)
      .foregroundStyle(palette.icon)
  }

  private func header(_ title: LocalizedStringKey) -> some View {
    ZStack(alignment: .topLeading) {
      Text(title).font(.system(size: 15)).frame(height: 20).padding(.top, Layout.titleTop)
      glyph.frame(maxWidth: .infinity, alignment: .trailing).padding(.top, Layout.iconTop)
    }
    .frame(height: Layout.headerHeight, alignment: .top)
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

  // MARK: Small: the cover and icon on top, the percent read below.
  @ViewBuilder private var small: some View {
    if let book = books.first {
      ZStack {
        Cover(hash: book.hash, height: 78)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
          .padding(.top, 14.7).padding(.leading, Layout.side)
        glyph.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
          .padding(.top, Layout.iconTop).padding(.trailing, Layout.side)
        Text("Finished \(book.percent)%").font(.system(size: 11)).frame(height: 20)
          .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
          .padding(.bottom, 8.8).padding(.leading, 16)
      }
      .widgetURL(goalBookURL(book.hash))
    } else {
      VStack { header(""); empty }.padding(.horizontal, Layout.side)
    }
  }

  // MARK: Medium: two books, then today's ring and the minutes left.
  private var medium: some View {
    VStack(alignment: .leading, spacing: 0) {
      header("Continue")
      if books.isEmpty {
        empty
      } else {
        HStack(spacing: 0) {
          ForEach(books) { book in
            Link(destination: goalBookURL(book.hash)) {
              HStack(spacing: 8.8) {
                Cover(hash: book.hash, height: 56)
                VStack(alignment: .leading, spacing: 0) {
                  Text(book.title).lineLimit(3).lineSpacing(-2)
                  Text("\(book.percent)%").foregroundStyle(palette.soft)
                }
                .font(.system(size: 11))
                .padding(.trailing, 8)
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
        .frame(height: 56)
        .padding(.top, 44 - Layout.headerHeight)
        Spacer(minLength: 0)
      }
      HStack(spacing: 5) {
        GoalRing(progress: todayProgress, size: 12, ring: palette.ring, color: palette.progress)
        goalText.font(.system(size: 11)).foregroundStyle(palette.goal)
      }
      .frame(height: 20)
      .padding(.bottom, 12.4)
    }
    .padding(.horizontal, Layout.side)
  }

  // MARK: Large: two covers, then the week of discs.
  private var large: some View {
    VStack(alignment: .leading, spacing: 0) {
      header("Continue")
      if books.isEmpty {
        empty
      } else {
        HStack(spacing: 8) {
          ForEach(books) { book in
            Link(destination: goalBookURL(book.hash)) {
              HStack(spacing: 9.4) {
                Cover(hash: book.hash, height: 132)
                Text("\(book.percent)%").font(.system(size: 11)).foregroundStyle(palette.soft)
                  .fixedSize()
              }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
          }
        }
        .frame(height: 132)
        .padding(.top, 47.6 - Layout.headerHeight)
      }
      Spacer(minLength: 0)
      Text("Today's Reading").font(.system(size: 15)).frame(height: 20)
      HStack(spacing: 0) {
        ForEach(week, id: \.key) { day in
          DayDisc(day: day, palette: palette)
          if day.key != week.last?.key { Spacer(minLength: 0) }
        }
      }
      .frame(height: 30)
      .padding(.top, 15)
      goalText.font(.system(size: 13)).foregroundStyle(palette.goal)
        .frame(maxWidth: .infinity).frame(height: 20)
        .padding(.top, 6.4)
    }
    .padding(.horizontal, Layout.side)
    .padding(.bottom, 15.7)
  }
}

/// A cover at a fixed height, as wide as its own shape, over a soft glow of itself.
private struct Cover: View {
  let hash: String
  let height: CGFloat
  var body: some View {
    if let image = WidgetSnapshotStore.coverImage(for: hash) {
      Image(uiImage: image).resizable().fullColorInAccentedMode()
        .aspectRatio(contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 2.5))
        .background {
          Image(uiImage: image).resizable().fullColorInAccentedMode()
            .blur(radius: 7).brightness(-0.15).opacity(0.5).offset(y: 2)
        }
        .frame(height: height)
    } else {
      RoundedRectangle(cornerRadius: 2.5).fill(.white.opacity(0.2))
        .frame(width: height * 0.66, height: height)
    }
  }
}

private struct GoalRing: View {
  let progress: Double
  let size: CGFloat
  let ring: Color
  let color: Color
  var body: some View {
    let line = size * 0.29
    ZStack {
      Circle().stroke(ring, lineWidth: line)
      Circle().trim(from: 0, to: progress)
        .stroke(color, style: StrokeStyle(lineWidth: line, lineCap: .round))
        .rotationEffect(.degrees(-90))
        .widgetAccentable()
    }
    .padding(line / 2)
    .frame(width: size, height: size)
  }
}

/// A day of the week, as Apple Books draws it: a light disc when the goal was
/// met, a dark disc when it wasn't, a ring around today (filling as you read),
/// a dark ring for days still to come.
private struct DayDisc: View {
  let day: ReadingGoal.Day
  let palette: Palette

  private var letter: Text {
    let calendar = Calendar.current
    return Text(
      calendar.veryShortStandaloneWeekdaySymbols[calendar.component(.weekday, from: day.date) - 1])
  }

  var body: some View {
    ZStack {
      switch day.kind {
      case .met:
        Circle().fill(palette.metFill).widgetAccentable()
        letter.foregroundStyle(palette.metLetter)
      case .past:
        Circle().fill(palette.pastFill)
        letter.foregroundStyle(palette.pastLetter)
      case .today:
        Circle().stroke(palette.ring, lineWidth: 4).padding(2)
        Circle().trim(from: 0, to: day.progress)
          .stroke(palette.progress, style: StrokeStyle(lineWidth: 4, lineCap: .round))
          .rotationEffect(.degrees(-90)).padding(2)
          .widgetAccentable()
        letter
      case .future:
        Circle().stroke(palette.pastFill, lineWidth: 4).padding(2)
        letter.foregroundStyle(palette.futureLetter)
      }
    }
    .font(.system(size: 15))
    .frame(width: 30, height: 30)
  }
}
