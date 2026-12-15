# KDUpStreamer

![Swift](https://img.shields.io/badge/Swift-5.10%2B-orange.svg)
![Platforms](https://img.shields.io/badge/platforms-iOS-lightgrey.svg)
![SPM](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)
[![Release](https://img.shields.io/github/v/tag/KavinduDissanayake/KDUpStreamer?label=release)](https://github.com/KavinduDissanayake/KDUpStreamer/releases)

A simple, elegant App Store update notifier for iOS apps using SwiftUI. `KDUpStreamer` checks the App Store for newer releases, compares versions using semantic versioning, and guides users to update via drop-in alerts, sheets, or customizable views.

## What's New in v1.4.0

- **Semantic Version Comparison (`VersionComparator`)** — Accurately compares versions (`1.10.0 > 1.2.0`, `1.3 == 1.3.0`) so TestFlight or development builds newer than the App Store release never trigger false update prompts.
- **Zero-ID Auto-Lookup & Regional Storefronts** — Look up your app automatically via `Bundle.main.bundleIdentifier` (no hardcoded App ID required), specify a regional `countryCode` (e.g. `"us"`, `"lk"`), and bypass stale App Store CDN cache automatically.
- **1-Line `.upStreamerAlert()` & `.upStreamerSheet()` Modifiers** — Support `.force` (non-dismissible) and `.soft(remindAfterDays:allowSkipVersion:)` policies with persisted **"Remind Me Later"** and **"Skip This Version"** preferences.
- **Apple Privacy Manifest (`PrivacyInfo.xcprivacy`)** — Bundled out of the box for App Store submission compliance.

## Requirements
* iOS 15+
* Xcode 15.3+
* Swift 5.10+

## Installation

### Swift Package Manager (SPM)

Add the following line to your `Package.swift` file:

```swift
dependencies: [
    .package(url: "https://github.com/KavinduDissanayake/KDUpStreamer", from: "1.4.0")
]
```

Alternatively, add the package through Xcode via `File` > `Add Package Dependencies...` using `https://github.com/KavinduDissanayake/KDUpStreamer`.

## Usage

### 1. Drop-In Alert or Sheet (New in v1.4.0)

Automatically check using your app's `bundleIdentifier` (or pass `appId` / `countryCode`) and attach `.upStreamerAlert` or `.upStreamerSheet` to your root view:

```swift
import SwiftUI
import KDUpStreamer

struct ContentView: View {
    // Auto-detects Bundle.main.bundleIdentifier, or pass Upstream(appId: "YOUR_APP_ID", countryCode: "us")
    @StateObject private var upstream = UpstreamButton.Upstream()

    var body: some View {
        HomeView()
            // Soft prompt: users can snooze for 3 days or skip this version
            .upStreamerAlert(
                upstream: upstream,
                policy: .soft(remindAfterDays: 3, allowSkipVersion: true)
            )
    }
}
```

For critical releases, enforce a non-dismissible sheet:

```swift
HomeView()
    .upStreamerSheet(
        upstream: upstream,
        policy: .force,
        displaySections: .whatsNewOnly
    )
```

### 2. Embedded `UpstreamButtonView` (Default or Custom Button)

```swift
import SwiftUI
import KDUpStreamer

struct UpdateScreen: View {
    @StateObject private var upstream = UpstreamButton.Upstream(appId: "YOUR_APP_ID")

    var body: some View {
        NavigationView {
            VStack {
                UpstreamButtonView(
                    upstream: upstream,
                    displaySections: .all,
                    config: UpstreamConfig(
                        defaultButtonBackgroundColor: .blue,
                        defaultButtonCornerRadius: 14
                    )
                )
                .padding()
            }
            .navigationTitle("App Update")
        }
    }
}
```

### Showing Specific Sections

Use `displaySections` to control what `UpstreamButtonView` renders:
- `.all` — What's New, Description, and Update button
- `.whatsNewOnly` — Release notes and Update button
- `.descriptionOnly` — App description and Update button
- `.onlyButton` — Update button only

#### Cover image
<img align="center" src="https://github.com/KavinduDissanayake/KDUpStreamer/blob/main/Sources/KDUpStreamer/cover_image.png">

## License

Kavindu Dissanayake
