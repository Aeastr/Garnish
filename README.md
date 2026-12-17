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

### Similar colours

Ink darkens the text and symbols on each pastel fill while keeping the event, status and filter colours recognisable.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/preview-dark.png">
  <img src="assets/preview-light.png" width="1460" alt="Contrast rises from 1.32:1 to 4.53:1 for Studio visit, 1.46:1 to 4.56:1 for Delivered and 1.42:1 to 4.54:1 for Photos.">
</picture>

### One setting, three backgrounds

Each player starts with white text and controls. The same `Ink(.white, on: background, using: .strongNeutrals)` darkens them on lime and sky blue and keeps them white on charcoal.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/dynamic-dark.png">
  <img src="assets/dynamic-light.png" width="1460" alt="Three compact music players, each shown before and after Ink. Ink raises contrast from 1.47:1 to 12.55:1 on lime, keeps 12.12:1 on charcoal and raises 1.78:1 to 10.66:1 on sky blue.">
</picture>

### Stronger neutrals

The `.strongNeutrals` preset takes the payment label closer to black and the notification closer to white. The purple label gets the same adjustment as the default.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/neutrals-dark.png">
  <img src="assets/neutrals-light.png" width="1460" alt="Original, Ink and Strong neutrals. Payment improves from 1.40:1 to 4.55:1 or 13.00:1, backup from 1.67:1 to 4.53:1 or 8.83:1 and Go Pro from 1.98:1 to 4.51:1 with either preset.">
</picture>

Choose **Try an example** in the [Ink playground](Playground/InkPlayground.xcworkspace) to explore more colour pairs and toggle **Strong neutrals**.

## Installation

### Xcode

Choose **File → Add Package Dependencies** and enter `https://github.com/Aeastr/Ink.git`. Select **Up to Next Major Version** from `1.0.0` and add **Ink** to your app target.

### Swift Package Manager

Add Ink to your dependencies in `Package.swift`.

```swift
.package(url: "https://github.com/Aeastr/Ink.git", from: "1.0.0")
```

Then add the **Ink** product to your target’s dependencies.

```swift
.product(name: "Ink", package: "Ink")
```

### Trying unreleased changes

Use `dev` to try new features and fixes before they’re released. They may change or be removed before the next release. In Xcode, choose **Branch** and enter `dev`. In SwiftPM, use the following dependency.

```swift
.package(url: "https://github.com/Aeastr/Ink.git", branch: "dev")
```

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

For a bolder label on the yellow checkout button, try **Strong neutrals** in the playground. This preset moves failing greys closer to black or white while leaving passing colours alone.

```swift
Label("Pay £24.00", systemImage: "lock.fill")
    .foregroundStyle(Ink(.white, on: yellow, using: .strongNeutrals))
```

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

## Experimental APCA

Ink uses WCAG 2.2 by default. To try the [Advanced Perceptual Contrast Algorithm (APCA)](docs/Ink.md#experimental-apca) on one label, add `.experimentalAPCA(minimumLc:)` to its Ink style.

```swift
let blue = Color(.sRGB, red: 51/255, green: 117/255, blue: 251/255)

Text("Badge").foregroundStyle(Ink(on: blue)).padding().background(blue)
Text("Badge").foregroundStyle(Ink(on: blue).experimentalAPCA(minimumLc: 60))
    .padding().background(blue)
```

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/apca-dark.png">
  <img src="assets/apca-light.png" width="700" alt="On blue, Ink picks black at 5.08:1 and APCA picks white at Lc −73.3. APCA lightens Backup complete and falls back to black for Field notes at Lc +58.2.">
</picture>

On blue, black has the higher WCAG ratio. APCA favours white because its lightness contrast has the larger magnitude. The minus sign means light text on a darker background. White reaches the example target of Lc 60 but falls short of 4.5:1.

For **Field notes**, even black reaches only Lc 58.2. Check `result(in:)` before relying on a target. Choose Lc for the actual font size and weight. The [APCA guide](docs/Ink.md#experimental-apca) covers measurement, fallback and Increase Contrast.

Turn on **Compare experimental APCA** in the [playground](Playground/InkPlayground.xcworkspace) to try both styles on the same colours.

## Experimental font weights

[`Ink.Experimental.fontWeight`](docs/Ink.md#experimental-font-weights) suggests a weight you can apply with `.fontWeight(_:)`. Each example starts with a Light caption and shows Ink’s suggestion underneath at the default Dynamic Type size.

<img src="assets/font-weights.png" width="834" alt="Ink suggests Regular at 7.45:1, Medium at 5.12:1 and Semibold at 3.84:1 for the same Light caption.">

Changing the weight leaves the contrast ratio unchanged. The Semibold caption still falls short of the default 4.5:1 target.

## Documentation

- [Presets and accessibility](docs/Ink.md#presets-and-scope)
- [Transparency and colour adjustment](docs/Ink.md#measurement-and-adjustment)
- [Standalone calculations and custom strategies](docs/Ink.md#standalone-calculations-and-custom-strategies)
- [Migration guide](docs/Ink.md#migration)

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE).
