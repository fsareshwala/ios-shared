import SwiftUI
import UIKit

/// Inline card encouraging satisfied users to leave an App Store rating.
public struct RatingPromptCardView: View {
  /// Default continuous corner radius matching `.insetGrouped` `List` / `Form` section cards
  /// (`26pt` on iOS 26+, `16pt` on iOS 15–25) so the border renders cleanly around all corners.
  public static var defaultCornerRadius: CGFloat {
    if #available(iOS 26, *) {
      return 26
    } else {
      return 16
    }
  }

  public let title: String
  public let message: String
  public let rateButtonTitle: String
  public let dismissButtonTitle: String
  public let cornerRadius: CGFloat
  public let onRate: () -> Void
  public let onDismiss: () -> Void

  public init(
    title: String,
    message: String,
    rateButtonTitle: String = "Rate on App Store",
    dismissButtonTitle: String = "Not Now",
    cornerRadius: CGFloat? = nil,
    onRate: @escaping () -> Void,
    onDismiss: @escaping () -> Void
  ) {
    self.title = title
    self.message = message
    self.rateButtonTitle = rateButtonTitle
    self.dismissButtonTitle = dismissButtonTitle
    self.cornerRadius = cornerRadius ?? Self.defaultCornerRadius
    self.onRate = onRate
    self.onDismiss = onDismiss
  }

  public var body: some View {
    let cardShape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)

    VStack(alignment: .leading, spacing: 12) {
      HStack(alignment: .top, spacing: 12) {
        Image(systemName: "star.fill")
          .font(.subheadline.weight(.bold))
          .foregroundStyle(.orange)
          .frame(width: 36, height: 36)
          .background(
            Color.orange.opacity(0.15),
            in: RoundedRectangle(cornerRadius: 11, style: .continuous)
          )
          .accessibilityHidden(true)

        VStack(alignment: .leading, spacing: 3) {
          Text(title)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.primary)

          Text(message)
            .font(.footnote)
            .foregroundStyle(.secondary)
            .fixedSize(horizontal: false, vertical: true)
        }

        Spacer(minLength: 0)

        Button(action: onDismiss) {
          Image(systemName: "xmark")
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(width: 24, height: 24)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Dismiss rating banner")
      }

      HStack(spacing: 8) {
        Spacer(minLength: 0)

        Button(action: onDismiss) {
          Text(dismissButtonTitle)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(Color(uiColor: .tertiarySystemFill), in: Capsule())
        }
        .buttonStyle(.plain)

        Button(action: onRate) {
          HStack(spacing: 4) {
            Text(rateButtonTitle)
            Image(systemName: "arrow.up.forward")
              .font(.system(size: 10, weight: .bold))
          }
          .font(.caption.weight(.semibold))
          .foregroundStyle(.white)
          .padding(.horizontal, 14)
          .padding(.vertical, 7)
          .background(Color.accentColor, in: Capsule())
        }
        .buttonStyle(.plain)
      }
    }
    .padding(14)
    .background(
      Color(uiColor: .secondarySystemGroupedBackground),
      in: cardShape
    )
    .overlay {
      cardShape
        .strokeBorder(Color.orange.opacity(0.28), lineWidth: 1)
    }
  }
}

#Preview {
  RatingPromptCardView(
    title: "Enjoying the app?",
    message: "If this app saved you time, a quick App Store rating helps others discover it.",
    onRate: {},
    onDismiss: {}
  )
  .padding()
  .background(Color(uiColor: .systemGroupedBackground))
}
