import Foundation
import SwiftUI
import Testing
import UIKit

@testable import UICompatibility

@Suite("UICompatibility")
struct UICompatibilityTests {
  @MainActor
  private func expectHostsSafely<Content: View>(
    _ view: Content,
    in targetSize: CGSize
  ) {
    let controller = UIHostingController(rootView: view)
    controller.loadViewIfNeeded()
    let fittedSize = controller.sizeThatFits(in: targetSize)
    #expect(fittedSize.width > 0)
    #expect(fittedSize.height > 0)
  }

  @Test("TaskSleepCompatibility completes short delays without throwing")
  func taskSleepCompletes() async throws {
    try await TaskSleepCompatibility.shared.sleep(milliseconds: 10)
  }

  @Test("HapticFeedbackController triggers feedback styles safely on MainActor")
  @MainActor
  func hapticFeedbackControllerTriggersSafely() {
    let controller = HapticFeedbackController()
    controller.trigger(.selection)
    controller.trigger(.success)
  }

  @Test("compatibleButtonStyle hosts standard and prominent buttons safely")
  @MainActor
  func compatibleButtonStyleHostsSafely() {
    let view = VStack {
      Button("Standard") {}
        .compatibleButtonStyle(.standard)
      Button("Prominent") {}
        .compatibleButtonStyle(.prominent)
    }
    expectHostsSafely(view, in: CGSize(width: 320, height: 200))
  }

  @Test("compatibleToolbarPill and compatibleFloatingBar host cleanly")
  @MainActor
  func compatibleToolbarAndFloatingBarHostSafely() {
    let pill = HStack(spacing: 5) {
      Text("3 items")
      Text("·")
      Text("0:29")
    }
    .font(.footnote.weight(.semibold))
    .compatibleToolbarPill()
    expectHostsSafely(pill, in: CGSize(width: 320, height: 100))

    let bar = Text("Action")
      .padding()
      .compatibleFloatingBar()
    expectHostsSafely(bar, in: CGSize(width: 320, height: 100))
  }

  @Test("CompatibleNavigationContainer, CompatibleShareLink, and CompatibleContentUnavailableView host cleanly")
  @MainActor
  func compatibleContainerViewsHostSafely() throws {
    let nav = CompatibleNavigationContainer {
      Text("Root")
    }
    expectHostsSafely(nav, in: CGSize(width: 390, height: 844))

    let url = try #require(URL(string: "https://github.com/fsareshwala/ios-shared"))
    let share = CompatibleShareLink(item: url, message: "Check this out!") {
      Label("Share", systemImage: "square.and.arrow.up")
    }
    expectHostsSafely(share, in: CGSize(width: 320, height: 100))

    let unavailable = CompatibleContentUnavailableView(
      title: "Nothing Here",
      systemImage: "film",
      description: "Add items to get started.",
      actionTitle: "Close",
      action: {}
    )
    expectHostsSafely(unavailable, in: CGSize(width: 390, height: 400))
  }

  @Test("ListCellBackgroundCompatibility produces a valid grouped cell background")
  @MainActor
  func listCellBackgroundCompatibilityProducesBackground() {
    let cell = UICollectionViewListCell()
    let background = ListCellBackgroundCompatibility.shared.groupedCellBackground(for: cell)
    cell.backgroundConfiguration = background
    #expect(cell.backgroundConfiguration != nil)
  }
}
