import AppKit
@testable import BatteriesApp
import XCTest

@MainActor
final class MainMenuTests: XCTestCase {
  /// ⌘Q and ⌘W close the window; no shortcut quits, so alerts and the widget keep running.
  func testCommandQClosesTheWindowAndNothingQuitsByKey() throws {
    let items = try XCTUnwrap(AppDelegate.mainMenu().items.first?.submenu).items
    func action(for key: String) -> Selector? { items.first { $0.keyEquivalent == key }?.action }
    XCTAssertEqual(action(for: "q"), #selector(NSWindow.performClose(_:)))
    XCTAssertEqual(action(for: "w"), #selector(NSWindow.performClose(_:)))
    let quit = try XCTUnwrap(items.first { $0.action == #selector(NSApplication.terminate(_:)) })
    XCTAssertEqual(quit.keyEquivalent, "")
  }
}
