import Foundation
import GameController

/// Game controllers (DualSense, Xbox): macOS keeps their battery in the GameController framework,
/// not in the power sources, and System Settings › Game Controllers reads it from there too.
/// The framework finds controllers on its own a moment after the process starts and posts
/// `GCControllerDidConnect`; until then the list is empty.
public enum GameControllers {
  public struct Reading: Equatable, Sendable {
    public var name: String
    public var level: Float
    public var charging: Bool

    public init(name: String, level: Float, charging: Bool) {
      self.name = name
      self.level = level
      self.charging = charging
    }
  }

  public static func read() -> [Device] {
    parse(GCController.controllers().compactMap { controller in
      guard let battery = controller.battery else { return nil }
      return Reading(name: controller.vendorName ?? controller.productCategory, level: battery.batteryLevel,
                     charging: battery.batteryState == .charging)
    })
  }

  /// Pure. The framework gives a controller no stable identifier, so the name is the ID.
  /// ponytail: two controllers with the same name get "-2", "-3" by connection order, so their
  /// values can swap after a reconnect; read a Bluetooth address via IOKit if that ever matters.
  public static func parse(_ readings: [Reading]) -> [Device] {
    var seen: [String: Int] = [:]
    return readings.map { reading in
      seen[reading.name, default: 0] += 1
      let count = seen[reading.name] ?? 1
      let id = "controller-\(reading.name)" + (count > 1 ? "-\(count)" : "")
      let percent = Int((min(max(reading.level, 0), 1) * 100).rounded())
      return Device(id: id, name: reading.name, kind: .gamepad, parts: [Part(role: .main, percent: percent, charging: reading.charging)])
    }
  }
}
