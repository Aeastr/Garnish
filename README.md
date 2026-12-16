<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/icon/icon-dark.png">
    <source media="(prefers-color-scheme: light)" srcset="assets/icon/icon.png">
    <img src="assets/icon/icon.png" alt="Ink icon" width="108" height="108">
  </picture>
</p>

<h1 align="center">Ink</h1>

<p align="center">Measure contrast in SwiftUI and adapt the colours of text and symbols as backgrounds and accessibility settings change.</p>

<p align="center">
  <img src="https://img.shields.io/badge/iOS-17%2B-007AFF?style=flat" alt="iOS 17 or later">
  <img src="https://img.shields.io/badge/macOS-14%2B-007AFF?style=flat" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/watchOS-10%2B-007AFF?style=flat" alt="watchOS 10 or later">
  <img src="https://img.shields.io/badge/tvOS-17%2B-007AFF?style=flat" alt="tvOS 17 or later">
  <img src="https://img.shields.io/badge/visionOS-1%2B-007AFF?style=flat" alt="visionOS 1 or later">
  <img src="https://img.shields.io/badge/Swift-5.9%2B-F05138?style=flat" alt="Swift 5.9 or later">
</p>

## Preview

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/preview-dark.png">
  <source media="(prefers-color-scheme: light)" srcset="assets/preview-light.png">
  <img src="assets/preview-light.png" width="1460" alt="Three calendar events before and after Ink adjusts the orange, green and purple text. All three reach at least 4.5:1 against their original backgrounds.">
</picture>

Try your own colours in the [Ink playground](Playground/InkPlayground.xcworkspace).

## Installation

Ink is hosted in the Garnish repository. Use the `dev` branch to try Ink before its first stable release. Tags through `0.1.0` provide the older Garnish libraries.

### Xcode

1. Choose **File → Add Package Dependencies** and enter `https://github.com/Aeastr/Garnish.git`.
2. Set **Dependency Rule** to **Branch** and enter `dev`.
3. Add the **Ink** product to your app target and use `import Ink` in your Swift files.

### Swift Package Manager

Add this entry to the package’s `dependencies` array in `Package.swift`.

```swift
.package(url: "https://github.com/Aeastr/Garnish.git", branch: "dev")
```

Add the product to your target’s `dependencies` array. SwiftPM derives the package identity from the repository URL.

```swift
.product(name: "Ink", package: "Garnish")
```

The [development branch](CONTRIBUTING.md#testing-with-dev) can include unreviewed changes. Once Ink 1.0.0 is tagged, choose **Up to Next Major Version** from `1.0.0` in Xcode or replace `branch: "dev"` with `from: "1.0.0"` in SwiftPM.

Already using Garnish? Follow the [migration guide](docs/Ink.md#moving-from-garnish).

## Usage

```swift
import Ink
import SwiftUI

HStack {
    Text(event.title)
    Spacer()
    Text(event.time)
}
.foregroundStyle(Ink(event.tint, on: background))
.padding()
.background(background, in: .rect(cornerRadius: 14))
```

Ink keeps the original tint if it meets the contrast target. Otherwise it adjusts lightness, preserving the hue and as much chroma as sRGB allows.

Use `Ink(of: background)` for a shade of the background itself, or `Ink(on: background)` to choose between black and white.

## Contrast targets

Text defaults to 4.5:1 and rises to 7:1 with Increase Contrast. Use `.largeText` or `.graphic` for other content, or define a preset for your app.

```swift
extension Ink.Configuration {
    static let eventTitle = Self(target: .ratio(6, increased: 7))
}

Text(event.title)
    .foregroundStyle(Ink(event.tint, on: background, using: .eventTitle))
```

## Measuring contrast

```swift
let ratio = Ink.measure(event.tint, against: background, in: environment)
let result = Ink.resolve(event.tint, against: background, in: environment)
```

Pass the view’s `@Environment(\.self)` to resolve dynamic colours. If even black and white fall short, `result?.passingColor` is `nil`.

## Documentation

- [Presets and accessibility](docs/Ink.md#presets-and-scope)
- [Transparency and colour adjustment](docs/Ink.md#measurement-and-adjustment)
- [Standalone calculations and custom strategies](docs/Ink.md#standalone-calculations-and-custom-strategies)
- [Experimental font weights](docs/Ink.md#experimental-font-weights)
- [Migrating from Garnish](docs/Ink.md#moving-from-garnish)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE).
