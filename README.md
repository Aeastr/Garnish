<div align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="resources/icons/icon-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="resources/icons/icon.png">
    <img src="resources/icons/icon.png" alt="Ink icon" width="108" height="108">
  </picture>
  <h1>Ink</h1>
  <p>Adaptive foreground colours for SwiftUI.</p>
</div>

Give Ink a surface and an optional colour. It keeps a passing foreground, finds a lighter or darker variation when needed, and tells you when the background itself has to change.

```swift
import SwiftUI
import Ink

struct EventLabel: View {
    let accent: Color
    let surface: Color

    var body: some View {
        Text("Golden hour")
            .foregroundStyle(Ink(accent, on: surface))
            .padding()
            .background(surface, in: Capsule())
    }
}
```

<img src="resources/examples/Ink.png" width="640" alt="Orange on peach starts at 2.715 to 1. Ink chooses a darker orange that reaches 4.522 to 1.">

## Choose a foreground

| Style | Behaviour |
| --- | --- |
| `Ink(on: surface)` | Picks the stronger of black and white. |
| `Ink(accent, on: surface)` | Keeps the accent when possible and preserves its hue during adjustment. |
| `Ink(of: surface)` | Starts with the surface colour itself. |
| `Ink(accent, on: surface, for: .graphic)` | Uses the target for a meaningful graphic or control. |
| `Ink(accent, on: wash, over: canvas)` | Composites a translucent background over an opaque canvas first. |

Ink is a `ShapeStyle`. Use it in a fill, stroke or foreground. Your own `.ink` colour remains available.

## Define an app preset

```swift
extension Ink.Configuration {
    static let eventTitle = Self(
        target: .ratio(6, increased: 7),
        preservation: .high,
        direction: .preferDarker
    )
}

Text("Studio visit")
    .foregroundStyle(Ink(accent, on: surface, using: .eventTitle))

CalendarView()
    .inkConfiguration(.eventTitle)
    .inkAccessibility(.automatic)
```

For a single style, chain `.preservation(.init(chroma: 0.75))`, `.direction(.preferLighter)` or `.accessibility(.disabled)` directly on Ink. The [guide](docs/Ink.md) covers precedence, custom strategies, accessibility and experimental font weights.

## Inspect the result

```swift
@Environment(\.self) private var environment

// Inside a view, supply the same environment the style will use.
let before = Ink.measure(accent, against: surface, in: environment)
let result = Ink.resolve(accent, against: surface, in: environment)
```

Read `result?.passingColor` when you need a verified match. A missing backing produces no result. An impossible target produces a result with `meetsTarget == false` and the strongest available colour. For an enhanced text target on mid-grey, even black and white may fall short.

## Installation

Open [InkPlayground](Playground/InkPlayground.xcworkspace) in Xcode. Select the InkPlayground scheme to compare colours, adjust chroma and preview increased contrast. Run `swift test` from the package root for the numerical and SwiftUI tests.

In Xcode, add this checkout as a local package and choose **Ink**. The library has no external dependencies. It uses Swift 5.9 or later and supports iOS 17, macOS 14, tvOS 17, watchOS 10 and visionOS 1 or later. The example app targets OS 26.

For [development builds](CONTRIBUTING.md#testing-with-dev) once this revision is published, the repository URL remains unchanged. Select the Ink product from the local checkout until the branch contains it.

```swift
.package(url: "https://github.com/Aeastr/Garnish.git", branch: "dev")
```

[SwiftLint](https://github.com/Aeastr/Garnish/actions/workflows/swift-lint.yml) · [Report an issue](https://github.com/Aeastr/Garnish/issues/new/choose)

This is a breaking replacement for Garnish. Projects that use Garnish or GarnishExpansion should remain on their existing version until migrated. [Migration notes](docs/Ink.md#moving-from-garnish) · [Contributing](CONTRIBUTING.md) · [MIT licence](LICENSE)
