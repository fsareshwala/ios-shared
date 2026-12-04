import Foundation

/// Single-API task delay utility that uses `Duration` clocks on iOS 16+ and nanosecond sleep on iOS 15.
public final class TaskSleepCompatibility: Sendable {
  public static let shared = TaskSleepCompatibility()

  public init() {}

  public func sleep(milliseconds: UInt64) async throws {
    if #available(iOS 16, *) {
      try await Task.sleep(for: .milliseconds(Int64(milliseconds)))
    } else {
      try await Task.sleep(nanoseconds: milliseconds * 1_000_000)
    }
  }
}
