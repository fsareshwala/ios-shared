import Foundation
import SwiftUI
import Testing
import UIKit

@testable import AppRating

@Suite("AppRating")
struct AppRatingTests {
  private func withIsolatedDefaults(_ body: (UserDefaults) throws -> Void) throws {
    let suiteName = "AppRatingTests.\(UUID().uuidString)"
    let defaults = try #require(UserDefaults(suiteName: suiteName))
    defer {
      defaults.removePersistentDomain(forName: suiteName)
    }

    try body(defaults)
  }

  @Test("Fresh store starts at zero events, undismissed, and ineligible")
  func freshStoreDefaults() throws {
    try withIsolatedDefaults { defaults in
      let store = RatingPromptStore(userDefaults: defaults)
      #expect(store.minimumEventCount == 1)
      #expect(store.eventCount == 0)
      #expect(!store.hasReachedMinimumEvents)
      #expect(!store.isDismissed)
      #expect(!store.isEligible)
    }
  }

  @Test("Recording events reaches eligibility and persists across store instances")
  func eventThresholdAndPersistence() throws {
    try withIsolatedDefaults { defaults in
      let firstStore = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 3,
        eventCountKey: "montage.rating.mergeCount",
        dismissedKey: "montage.rating.isDismissed"
      )

      #expect(firstStore.recordCompletedEvent() == 1)
      #expect(!firstStore.isEligible)

      #expect(firstStore.recordCompletedEvent() == 2)
      #expect(!firstStore.isEligible)

      // Simulates another process or app relaunch reading the same App Group suite.
      let secondStore = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 3,
        eventCountKey: "montage.rating.mergeCount",
        dismissedKey: "montage.rating.isDismissed"
      )
      #expect(secondStore.eventCount == 2)
      #expect(!secondStore.isEligible)

      #expect(secondStore.recordCompletedEvent() == 3)
      #expect(firstStore.eventCount == 3)
      #expect(firstStore.hasReachedMinimumEvents)
      #expect(firstStore.isEligible)
      #expect(secondStore.isEligible)
    }
  }

  @Test("markDismissed permanently suppresses eligibility even after more events")
  func dismissalIsPermanent() throws {
    try withIsolatedDefaults { defaults in
      let store = RatingPromptStore(userDefaults: defaults, minimumEventCount: 1)
      store.recordCompletedEvent()
      #expect(store.isEligible)

      store.markDismissed()
      #expect(store.isDismissed)
      #expect(!store.isEligible)

      store.recordCompletedEvent(count: 5)
      #expect(store.eventCount == 6)
      #expect(store.isDismissed)
      #expect(!store.isEligible)

      let reloaded = RatingPromptStore(userDefaults: defaults, minimumEventCount: 1)
      #expect(reloaded.isDismissed)
      #expect(!reloaded.isEligible)
    }
  }

  @Test("isEligible(where:) combines external predicate and short-circuits when ineligible")
  func externalPredicateEligibility() throws {
    try withIsolatedDefaults { defaults in
      let store = RatingPromptStore(userDefaults: defaults, minimumEventCount: 1)
      var predicateCalls = 0

      let ineligibleResult = store.isEligible {
        predicateCalls += 1
        return true
      }
      #expect(!ineligibleResult)
      #expect(predicateCalls == 0)

      store.recordCompletedEvent()

      let lowHealth = store.isEligible {
        predicateCalls += 1
        return false
      }
      #expect(!lowHealth)
      #expect(predicateCalls == 1)

      let highHealth = store.isEligible {
        predicateCalls += 1
        return true
      }
      #expect(highHealth)
      #expect(predicateCalls == 2)

      store.markDismissed()
      let dismissedResult = store.isEligible {
        predicateCalls += 1
        return true
      }
      #expect(!dismissedResult)
      #expect(predicateCalls == 2)
    }
  }

  @Test("Clamps non-positive minimumEventCount, non-positive increments, and negative stored counts")
  func clampingBehavior() throws {
    try withIsolatedDefaults { defaults in
      defaults.set(-10, forKey: "AppStoreReviewManager.clearedTransactionCount")
      let store = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 0,
        eventCountKey: "AppStoreReviewManager.clearedTransactionCount",
        dismissedKey: "AppStoreReviewManager.hasRequestedReview"
      )
      #expect(store.minimumEventCount == 1)
      #expect(store.eventCount == 0)
      #expect(!store.isEligible)

      #expect(store.recordCompletedEvent(count: 0) == 0)
      #expect(store.recordCompletedEvent(count: -4) == 0)
      #expect(store.recordCompletedEvent() == 1)
      #expect(store.isEligible)
    }
  }

  @Test("Supports Clean Dial legacy boolean keys directly without re-prompting")
  func cleanDialDirectLegacyKeys() throws {
    try withIsolatedDefaults { defaults in
      let cleanupKey = "cleandial.rating.hasCompletedCleanup"
      let dismissedKey = "cleandial.rating.hasDismissedBanner"

      defaults.set(true, forKey: cleanupKey)
      let eligibleStore = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 1,
        eventCountKey: cleanupKey,
        dismissedKey: dismissedKey
      )
      #expect(eligibleStore.eventCount == 1)
      #expect(!eligibleStore.isDismissed)
      #expect(eligibleStore.isEligible)

      defaults.set(true, forKey: dismissedKey)
      #expect(eligibleStore.isDismissed)
      #expect(!eligibleStore.isEligible)
    }
  }

  @Test("Migrates legacy boolean completion and dismissal flags into new keys")
  func legacyBooleanKeyMigration() throws {
    try withIsolatedDefaults { defaults in
      let legacyCompletedKey = "cleandial.rating.hasCompletedCleanup"
      let legacyDismissedKey = "cleandial.rating.hasDismissedBanner"
      let newCountKey = "cleandial.rating.completedEventCount"
      let newDismissedKey = "cleandial.rating.isDismissed"

      defaults.set(true, forKey: legacyCompletedKey)
      defaults.set(false, forKey: legacyDismissedKey)

      let migratedStore = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 1,
        eventCountKey: newCountKey,
        dismissedKey: newDismissedKey,
        legacyCompletedEventKey: legacyCompletedKey,
        legacyDismissedKey: legacyDismissedKey
      )
      #expect(migratedStore.eventCount == 1)
      #expect(defaults.integer(forKey: newCountKey) == 1)
      #expect(!migratedStore.isDismissed)
      #expect(migratedStore.isEligible)

      #expect(migratedStore.recordCompletedEvent() == 2)
      #expect(defaults.integer(forKey: newCountKey) == 2)

      defaults.set(true, forKey: legacyDismissedKey)
      let dismissedMigrationStore = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 1,
        eventCountKey: newCountKey,
        dismissedKey: newDismissedKey,
        legacyCompletedEventKey: legacyCompletedKey,
        legacyDismissedKey: legacyDismissedKey
      )
      #expect(dismissedMigrationStore.isDismissed)
      #expect(defaults.bool(forKey: newDismissedKey))
      #expect(!dismissedMigrationStore.isEligible)
    }
  }

  @Test("Supports Forecash legacy counter and review-requested keys without re-prompting")
  func forecashLegacyKeys() throws {
    try withIsolatedDefaults { defaults in
      let countKey = "AppStoreReviewManager.clearedTransactionCount"
      let dismissedKey = "AppStoreReviewManager.hasRequestedReview"

      defaults.set(6, forKey: countKey)
      defaults.set(false, forKey: dismissedKey)

      let store = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 10,
        eventCountKey: countKey,
        dismissedKey: dismissedKey
      )
      #expect(store.eventCount == 6)
      #expect(!store.isEligible)

      #expect(store.recordCompletedEvent(count: 4) == 10)
      #expect(store.isEligible)

      defaults.set(true, forKey: dismissedKey)
      let alreadyReviewedStore = RatingPromptStore(
        userDefaults: defaults,
        minimumEventCount: 10,
        eventCountKey: countKey,
        dismissedKey: dismissedKey
      )
      #expect(alreadyReviewedStore.eventCount == 10)
      #expect(alreadyReviewedStore.isDismissed)
      #expect(!alreadyReviewedStore.isEligible)
    }
  }

  @Test("RatingPromptCardView hosts cleanly in UIHostingController")
  @MainActor
  func ratingPromptCardViewHostsSafely() {
    let defaultCard = RatingPromptCardView(
      title: "Contacts looking clean!",
      message: "If Clean Dial saved you time, a quick App Store rating helps others discover it.",
      onRate: {},
      onDismiss: {}
    )
    #expect(defaultCard.rateButtonTitle == "Rate on App Store")
    #expect(defaultCard.dismissButtonTitle == "Not Now")

    let defaultController = UIHostingController(rootView: defaultCard)
    defaultController.loadViewIfNeeded()
    let defaultSize = defaultController.sizeThatFits(in: CGSize(width: 390, height: 300))
    #expect(defaultSize.width > 0)
    #expect(defaultSize.height > 0)
    #expect(defaultCard.cornerRadius == RatingPromptCardView.defaultCornerRadius)
    if #available(iOS 26, *) {
      #expect(defaultCard.cornerRadius == 26)
    } else {
      #expect(defaultCard.cornerRadius == 16)
    }

    let customCard = RatingPromptCardView(
      title: "Enjoying Montage?",
      message: "Leave a quick rating if merging clips saved you time.",
      rateButtonTitle: "Write a Review",
      dismissButtonTitle: "Maybe Later",
      cornerRadius: 20,
      onRate: {},
      onDismiss: {}
    )
    #expect(customCard.rateButtonTitle == "Write a Review")
    #expect(customCard.dismissButtonTitle == "Maybe Later")
    #expect(customCard.cornerRadius == 20)

    let customController = UIHostingController(rootView: customCard)
    customController.loadViewIfNeeded()
    let customSize = customController.sizeThatFits(in: CGSize(width: 390, height: 300))
    #expect(customSize.width > 0)
    #expect(customSize.height > 0)
  }
}
