import Foundation
import UIKit

struct WidgetSnapshotBook: Codable, Identifiable {
  let hash: String
  let title: String
  let author: String
  let percent: Int
  var id: String { hash }
}

struct WidgetSnapshot: Codable {
  let books: [WidgetSnapshotBook]
  let sectionTitle: String
  let emptyTitle: String
}

enum WidgetSnapshotStore {
  // A sideloaded install is re-signed under another team, and SideStore
  // renames the group to "<group>.<TEAMID>". Use the group named in the
  // provisioning profile the bundle was installed with; App Store builds
  // carry none and keep the original name.
  static let suiteName = resolvedGroup("group.com.bilingify.readest")

  static func resolvedGroup(_ base: String) -> String {
    guard
      let url = Bundle.main.url(forResource: "embedded", withExtension: "mobileprovision"),
      let data = try? Data(contentsOf: url)
    else { return base }
    return appGroup(inProvision: data, base: base) ?? base
  }

  static func appGroup(inProvision data: Data, base: String) -> String? {
    guard
      let start = data.range(of: Data("<?xml".utf8)),
      let end = data.range(of: Data("</plist>".utf8), in: start.lowerBound..<data.endIndex),
      let plist = try? PropertyListSerialization.propertyList(
        from: data[start.lowerBound..<end.upperBound], format: nil) as? [String: Any],
      let entitlements = plist["Entitlements"] as? [String: Any],
      let groups = entitlements["com.apple.security.application-groups"] as? [String]
    else { return nil }
    return groups.first { $0.hasPrefix(base) }
  }
  static let snapshotKey = "readingWidgetSnapshot"

  static func load() -> WidgetSnapshot {
    guard
      let data = UserDefaults(suiteName: suiteName)?.data(forKey: snapshotKey),
      let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    else {
      return WidgetSnapshot(books: [], sectionTitle: "Continue reading", emptyTitle: "")
    }
    return snapshot
  }

  static func coverImage(for hash: String) -> UIImage? {
    guard
      let container = FileManager.default
        .containerURL(forSecurityApplicationGroupIdentifier: suiteName)
    else { return nil }
    let url = container.appendingPathComponent("widget/covers/\(hash).jpg")
    return UIImage(contentsOfFile: url.path)
  }
}
