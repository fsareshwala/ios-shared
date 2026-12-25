import Foundation

/// Persists non-PII milestone counts and permanent dismissal state in `UserDefaults`
/// to govern when an inline App Store rating prompt should be shown.
///
/// Reads directly from the injected `UserDefaults` (`.standard` or an App Group suite)
/// so state stays consistent across app launches and App Extensions.
public struct RatingPromptStore: @unchecked Sendable {
  public static let defaultEventCountKey = "appRating.completedEventCount"
  public static let defaultDismissedKey = "appRating.isDismissed"

  public let minimumEventCount: Int
  public let eventCountKey: String
  public let dismissedKey: String
  public let legacyCompletedEventKey: String?
  public let legacyDismissedKey: String?

  private let userDefaults: UserDefaults

  /// Creates a store backed by `userDefaults`.
  ///
  /// - Parameters:
  ///   - userDefaults: Storage backing milestone and dismissal state (`.standard` or an App Group
  ///     suite).
  ///   - minimumEventCount: Minimum number of completed events required before the prompt becomes
  ///     eligible. Clamped to at least `1`.
  ///   - eventCountKey: `UserDefaults` key storing the completed-event count (also reads existing
  ///     legacy boolean `true` values stored under the same key as `1`).
  ///   - dismissedKey: `UserDefaults` key storing permanent dismissal state.
  ///   - legacyCompletedEventKey: Optional legacy boolean key migrated into `eventCountKey` as `1`
  ///     when `eventCountKey` has no positive count yet.
  ///   - legacyDismissedKey: Optional legacy boolean key migrated into `dismissedKey` when `true`
  ///     so existing users are never re-prompted.
  public init(
    userDefaults: UserDefaults = .standard,
    minimumEventCount: Int = 1,
    eventCountKey: String = RatingPromptStore.defaultEventCountKey,
    dismissedKey: String = RatingPromptStore.defaultDismissedKey,
    legacyCompletedEventKey: String? = nil,
    legacyDismissedKey: String? = nil
  ) {
    self.userDefaults = userDefaults
    self.minimumEventCount = max(1, minimumEventCount)
    self.eventCountKey = eventCountKey
    self.dismissedKey = dismissedKey
    self.legacyCompletedEventKey = legacyCompletedEventKey
    self.legacyDismissedKey = legacyDismissedKey
    migrateLegacyStateIfNeeded()
  }

  // MARK: - State

  /// Current number of recorded completed events, clamped to at least `0`.
  public var eventCount: Int {
    let storedCount = max(0, userDefaults.integer(forKey: eventCountKey))
    if storedCount > 0 {
      return storedCount
    }

    if let legacyCompletedEventKey, userDefaults.bool(forKey: legacyCompletedEventKey) {
      return 1
    }

    return 0
  }

  /// Whether `eventCount` has met or exceeded `minimumEventCount`.
  public var hasReachedMinimumEvents: Bool {
    return eventCount >= minimumEventCount
  }

  /// Whether the prompt has been permanently dismissed or completed.
  public var isDismissed: Bool {
    if userDefaults.bool(forKey: dismissedKey) {
      return true
    }

    if let legacyDismissedKey, userDefaults.bool(forKey: legacyDismissedKey) {
      return true
    }

    return false
  }

  /// Whether the user has reached `minimumEventCount` and has not permanently dismissed the prompt.
  public var isEligible: Bool {
    if isDismissed {
      return false
    }

    return hasReachedMinimumEvents
  }

  // MARK: - Actions

  /// Returns whether the user is eligible and satisfies an additional host-app predicate
  /// (for example, Clean Dial's address-book health >= 95%).
  ///
  /// The `condition` closure is only evaluated when `isEligible` is `true`.
  public func isEligible(where condition: () -> Bool) -> Bool {
    guard isEligible else {
      return false
    }

    return condition()
  }

  /// Increments the persisted completed-event count by `count` (ignoring non-positive values)
  /// and returns the updated total.
  @discardableResult
  public func recordCompletedEvent(count: Int = 1) -> Int {
    guard count > 0 else {
      return eventCount
    }

    let updatedCount = eventCount + count
    userDefaults.set(updatedCount, forKey: eventCountKey)
    return updatedCount
  }

  /// Permanently marks the rating prompt as dismissed so it will no longer be eligible.
  ///
  /// Call this from `onRate`, `onDismiss`, or when the user taps a manual "Rate App" entry in
  /// Settings or About.
  public func markDismissed() {
    userDefaults.set(true, forKey: dismissedKey)
  }

  // MARK: - Private Helpers

  private func migrateLegacyStateIfNeeded() {
    if let legacyCompletedEventKey, legacyCompletedEventKey != eventCountKey {
      let storedCount = max(0, userDefaults.integer(forKey: eventCountKey))
      if storedCount == 0 && userDefaults.bool(forKey: legacyCompletedEventKey) {
        userDefaults.set(1, forKey: eventCountKey)
      }
    }

    if let legacyDismissedKey, legacyDismissedKey != dismissedKey {
      let isAlreadyDismissed = userDefaults.bool(forKey: dismissedKey)
      if isAlreadyDismissed == false && userDefaults.bool(forKey: legacyDismissedKey) {
        userDefaults.set(true, forKey: dismissedKey)
      }
    }
  }
}
