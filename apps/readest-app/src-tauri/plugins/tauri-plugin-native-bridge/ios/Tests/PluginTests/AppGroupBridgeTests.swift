import XCTest

@testable import tauri_plugin_native_bridge

/// A sideloaded install's group is renamed to "<group>.<TEAMID>"; the bridge
/// must use the name in the bundle's provisioning profile.
final class AppGroupBridgeTests: XCTestCase {
  let base = "group.com.bilingify.readest"

  func profile(_ groups: [String]) throws -> Data {
    let plist: [String: Any] = [
      "Name": "Readest",
      "Entitlements": ["com.apple.security.application-groups": groups],
    ]
    var data = Data([0x30, 0x82, 0x1f, 0x00])  // CMS envelope around the plist
    data += try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
    data += Data([0x00, 0xa0, 0x82])
    return data
  }

  func testUsesTheRenamedGroupOfASideloadedInstall() throws {
    let data = try profile(["group.com.bilingify.readest.ABCDE12345"])
    XCTAssertEqual(
      AppGroupBridge.appGroup(inProvision: data, base: base),
      "group.com.bilingify.readest.ABCDE12345")
  }

  func testKeepsTheNameWhenTheProfileHasIt() throws {
    XCTAssertEqual(AppGroupBridge.appGroup(inProvision: try profile([base]), base: base), base)
  }

  func testIgnoresOtherGroupsAndUnreadableData() throws {
    XCTAssertNil(AppGroupBridge.appGroup(inProvision: try profile(["group.other"]), base: base))
    XCTAssertNil(AppGroupBridge.appGroup(inProvision: Data("garbage".utf8), base: base))
  }
}
