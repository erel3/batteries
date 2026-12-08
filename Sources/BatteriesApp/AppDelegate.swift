import AppKit
import ServiceManagement
import SwiftUI
import UserNotifications

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
  let monitor = Monitor()
  private var window: NSWindow?

  func applicationDidFinishLaunching(_ notification: Notification) {
    UNUserNotificationCenter.current().delegate = self
    NSApp.mainMenu = Self.mainMenu()
    monitor.start()
    Updater.shared.start()
    // Started at login: stay quiet. Started by hand: show where the app is.
    if SMAppService.mainApp.status != .enabled { showSettings() }
  }

  /// Opening the already running app from Finder or Spotlight lands here.
  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
    showSettings()
    return false
  }

  private func showSettings() {
    if window == nil {
      let window = Self.settingsWindow(SettingsView(monitor: monitor))
      window.setFrameAutosaveName("Settings")
      self.window = window
    }
    NSApp.activate()
    window?.makeKeyAndOrderFront(nil)
  }

  /// An agent app shows no menu bar, but key equivalents still come from its main menu:
  /// without one, ⌘W and ⌘Q do nothing. Both close the window and keep alerts and the widget
  /// running (owner, 2026-12-08: a reflexive ⌘Q must not stop them); Quit is the button in General.
  /// Logout and restart still quit: they do not come through a key press.
  static func mainMenu() -> NSMenu {
    let app = NSMenu()
    app.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
    let commandQ = app.addItem(withTitle: "Close Window", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "q")
    commandQ.isHidden = true
    commandQ.allowsKeyEquivalentWhenHidden = true
    app.addItem(withTitle: "Quit Batteries", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")
    let root = NSMenuItem()
    root.submenu = app
    let menu = NSMenu()
    menu.addItem(root)
    return menu
  }

  static func settingsWindow(_ view: SettingsView) -> NSWindow {
    let host = NSHostingController(rootView: view)
    // As in Expenses: the selected pane's navigationTitle becomes the window title, and SwiftUI
    // owns the window's toolbar.
    host.sceneBridgingOptions = [.toolbars, .title]
    let window = NSWindow(contentViewController: host)
    window.title = "Batteries"
    // System Settings look: sidebar running to the top, title in a unified toolbar.
    window.styleMask = [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView]
    window.toolbarStyle = .unified
    window.isReleasedWhenClosed = false
    window.setContentSize(NSSize(width: 720, height: 540))
    window.center()
    return window
  }

  /// An agent app counts as frontmost while its settings window is open; show banners anyway.
  nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                          willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
    [.banner, .list, .sound]
  }
}
