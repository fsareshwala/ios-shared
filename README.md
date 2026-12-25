# ios-shared

Shared Swift Package libraries and GitHub Actions automation used across various iOS apps.

## Libraries

### `AppRating`

Provides a shared SwiftUI inline App Store rating prompt card (`RatingPromptCardView`) and a
`UserDefaults`-backed milestone and dismissal tracker (`RatingPromptStore`) without any bundled
image assets so App Extensions with tight memory ceilings can link it cleanly.

- **Minimum iOS version:** iOS 15.0+
- **Zero third-party dependencies:** Built purely on SwiftUI, UIKit, and Foundation.
- **No bundled image assets:** Safe to link from App Extensions (e.g., Share Extensions).
- **Flexible persistence & migration:** Supports `.standard` or App Group `UserDefaults` suites,
  configurable `minimumEventCount`, custom storage keys, optional legacy boolean key migration,
  and external eligibility predicates.

#### Usage

```swift
import AppRating
import OtherApps
import SwiftUI

let store = RatingPromptStore(
  userDefaults: .standard,
  minimumEventCount: 1,
  eventCountKey: "myapp.rating.completedEventCount",
  dismissedKey: "myapp.rating.isDismissed"
)

if store.isEligible {
  RatingPromptCardView(
    title: "Enjoying the app?",
    message: "If this app saved you time, a quick App Store rating helps others discover it.",
    onRate: {
      store.markDismissed()
      if let reviewURL = DeveloperAppsCatalog.app()?.writeReviewURL {
        openURL(reviewURL)
      }
    },
    onDismiss: {
      store.markDismissed()
    }
  )
}
```

### `OtherApps`

Provides a single source of truth and SwiftUI section rows with bundled app icons to cross promote
other apps from the developer without duplicating metadata or icon assets across repositories.

- **Minimum iOS version:** iOS 15.0+
- **Zero network requests:** All metadata and icons are bundled offline inside the Swift Package.
- **Automatic self-exclusion:** Excludes the running host app via `Bundle.main.bundleIdentifier`.
- **Self lookup & review links:** Look up the running host app with
  `DeveloperAppsCatalog.app(forBundleIdentifier:)` and derive its `?action=write-review` link via
  `DeveloperAppInfo.writeReviewURL`.
- **Unreleased placeholder guard:** Entries with `appStoreURL == nil` are hidden until their App
  Store URL is added.

#### Usage

```swift
import OtherApps
import SwiftUI

Form {
  Section("Other Apps from the Developer") {
    OtherAppsView()
  }
}
```

With an optional tap handler (e.g. for analytics):

```swift
Section("Other Apps from the Developer") {
  OtherAppsView { app in
    analytics.logTap(app.appName)
  }
}
```

### `UICompatibility`

Provides single-API SwiftUI, UIKit, and concurrency compatibility wrappers spanning iOS 15 through
iOS 26+ (including Liquid Glass `.glass` / `.glassProminent` buttons, floating bars, toolbar pills,
`CompatibleNavigationContainer`, `CompatibleShareLink`, `CompatibleContentUnavailableView`,
`AnimationCompatibility`, `ToolbarPlacementCompatibility`, `HapticFeedbackController`,
`ListCellBackgroundCompatibility`, and `TaskSleepCompatibility`).

- **Minimum iOS version:** iOS 15.0+
- **Zero third-party dependencies:** Built purely on SwiftUI, UIKit, and Foundation.

## Adding or Updating an App

1. Add the app's `.imageset` to `Sources/OtherApps/Resources/Assets.xcassets/`.
2. Add or update its `DeveloperAppInfo` entry in `Sources/OtherApps/DeveloperAppsCatalog.swift`.
3. Run tests and tag a new SemVer release (e.g., `1.1.0`).
4. In each consumer Xcode project, run **File → Packages → Update to Latest Package Versions**.

## GitHub Actions

### `ios-release`

Composite action at `.github/actions/ios-release` that bumps (or resubmits) `MARKETING_VERSION` in
`project.xcproj`, creates or updates the release tag and GitHub
Release, waits for the Xcode Cloud build to finish processing, attaches it in App Store Connect,
and submits the version for App Review.

```yaml
- uses: fsareshwala/ios-shared/.github/actions/ios-release@master
  with:
    app_bundle_id: com.example.app
    project_file: MyApp.xcodeproj/project.xcproj
    targets: MyApp
    bump: ${{ inputs.bump }}
    whats_new: ${{ inputs.whats_new }}
    custom_version: ${{ inputs.custom_version }}
    dry_run: ${{ inputs.dry_run }}
    github_token: ${{ secrets.GITHUB_TOKEN }}
    asc_issuer_id: ${{ secrets.ASC_ISSUER_ID }}
    asc_key_id: ${{ secrets.ASC_KEY_ID }}
    asc_private_key: ${{ secrets.ASC_PRIVATE_KEY }}
```
