# Using Ink

## Requirements

Choose the role of the content explicitly. Ink has no access to the final font or the purpose of a symbol from inside a shape style.

| Requirement | Default | Increase Contrast |
| --- | ---: | ---: |
| `.text` | 4.5:1 | 7:1 |
| `.largeText` | 3:1 | 4.5:1 |
| `.graphic` | 3:1 | 4.5:1 |
| `.enhancedText` | 7:1 | 7:1 |
| `.enhancedLargeText` | 4.5:1 | 4.5:1 |
| `.ratio(6)` | 6:1 | 6:1 |
| `.ratio(6, increased: 8)` | 6:1 | 8:1 |

The default roles follow WCAG 2.2 for [text](https://www.w3.org/TR/WCAG22/#contrast-minimum), [enhanced text](https://www.w3.org/TR/WCAG22/#contrast-enhanced) and [non-text content](https://www.w3.org/TR/WCAG22/#non-text-contrast). The Increase Contrast column is Ink's policy. Large text requires an appropriate size and weight. Use `.text` if you're unsure. A ratio only describes the colour pair. Pair colour-coded states with text or symbols.

Custom ratios must be finite, between 1 and 21, with any increased value at least as high as the normal value. Check `isValid` on user input. Invalid requirements fail every check. Ink compares unrounded ratios.

## Presets and scope

The default preset is `.preserveColor`. For an adjustment, it requests all the original chroma. Use `.balanced` for 80%, `.monochrome` for zero, or a custom fraction. Passing colours remain unchanged under those presets. The `.maximumContrast` preset always picks black or white.

```swift
Text("Departure")
    .foregroundStyle(
        Ink(tint, on: card, for: .text)
            .preservation(.init(chroma: 0.65))
            .direction(.preferDarker)
    )
```

Use `.strongNeutrals` when a grey that just meets the target looks too faint. For example, a white label on the playground’s yellow checkout button resolves to grey at 4.55:1 by default and near-black at 13.00:1 with this preset. Both use the same 4.5:1 minimum.

```swift
Ink(.white, on: yellow, using: .strongNeutrals)
```

When Ink needs to adjust lightness, this preset moves a neutral 60% of the remaining distance from the passing shade towards black or white in OKLab lightness. The effect fades linearly to zero at an original OKLCH chroma of 0.05. Ink checks the rounded result and keeps the original passing candidate if the extra adjustment would reduce contrast. Passing colours and opacity-only fixes keep their usual behaviour.

An explicit `using:` preset replaces the inherited `.inkConfiguration`. A local `for:`, `.direction` or `.preservation` overrides that field. A direction preference allows a fallback to the other direction.

Ink reads appearance and accessibility preferences each time SwiftUI resolves the style. It honours Increase Contrast and Reduce Transparency by default. Reduce Transparency makes the preferred foreground opaque. The caller controls the background and must still supply its actual backing. Bold Text informs the experimental weight recommendation.

```swift
CalendarView()
    .inkAccessibility(.init(increasedContrast: .automatic, reducedTransparency: .disabled))
```

The most specific policy wins, in this order.

1. A style's own `.accessibility(...)`.
2. An explicit accessibility policy in its `using:` preset.
3. The nearest `.inkAccessibility(...)` modifier.
4. The inherited configuration's policy, then `.automatic`.

Disabling Ink's adaptations leaves system settings, dynamic colour resolution and the requested minimum intact. SwiftUI may still supply different colour assets in increased contrast mode.

## Measurement and adjustment

Ink resolves colours in the supplied environment, clips extended components to sRGB, and composites translucent layers in encoded sRGB. A translucent background requires an opaque canvas. With no backing, `measure`, `resolve` and `result(in:)` return nil, and the shape style draws with `.primary`. For dynamic colours, pass `@Environment(\.self)` explicitly to standalone functions. Their default is a fresh environment.

Ink uses [relative luminance](https://www.w3.org/TR/WCAG22/#dfn-relative-luminance) to check the visible foreground against the surface. For a failing seed, it searches lighter and darker variations in [OKLab](https://bottosson.github.io/posts/oklab/), holding the OKLCH hue fixed and reducing chroma as required to stay in gamut. It checks the adjusted 8-bit RGB values and normally chooses the closer of the two passing candidates by OKLab distance.

If opacity prevents a match, Ink tries raising it while preserving RGB, then searches again at full opacity. A fully transparent seed has no visible colour and uses the automatic black or white choice. Check `opacityChanged` and `adjustment` to explain the result. If the strongest possible foreground fails, change the background.

This model assumes flat surfaces. Gradients, images, materials, blend modes, subsequent opacity modifiers and wide-gamut rendering may produce different pixels. Test those in context.

## Standalone calculations and custom strategies

Use `Ink.Surface` with numeric sRGB inputs to reuse a background without a view. Supply preferences explicitly when you have them.

```swift
let accent = Ink.SRGB(red: 0.92, green: 0.32, blue: 0.14)
if let surface = Ink.Surface(on: .white) {
    let before = surface.measure(accent)
    let result = surface.resolve(accent, preferences: .init(increasedContrast: true))
    print(before, result.ratio, result.meetsTarget)
}
```

An app can offer a preferred palette replacement before Ink adjusts a failing colour. Return nil to let Ink continue its search. Ink remeasures any candidate and falls back to adaptive search if it fails.

```swift
extension Ink.Configuration {
    static let brand = Self(strategy: .custom { _, surface, target in
        let navy = Ink.SRGB(red: 0.04, green: 0.12, blue: 0.25)
        return target.isMet(by: surface.measure(navy)) ? navy : nil
    })
}
```

## Experimental APCA

Ink normally chooses and adjusts foregrounds using WCAG 2.2 ratios. The experimental `.experimentalAPCA(minimumLc:increased:)` modifier switches one style to the Advanced Perceptual Contrast Algorithm (APCA 0.0.98G). The API and algorithm may change. Existing styles, `Ink.measure`, `Ink.resolve` and the font weight experiment keep their WCAG behaviour.

### Choose a target

Lc measures lightness contrast. Positive values mean dark text on a lighter background, negative values mean light text on a darker background, and very low contrast is reported as zero. Ink tests the **absolute value** against the requested minimum. Swapping the two colours can change both sign and magnitude.

Choose a target for the typeface, size, weight and reading task. See the [APCA typography guidance](https://github.com/Myndex/SAPC-APCA/blob/master/documentation/APCA_in_a_Nutshell.md). Ink cannot infer typography from a shape style. The values 60 and 75 below illustrate the API. There is no fixed conversion from WCAG ratios to Lc. Check the rendered text at the sizes your app supports.

```swift
let blue = Color(.sRGB, red: 51/255, green: 117/255, blue: 251/255)
let badge = Ink(on: blue).experimentalAPCA(minimumLc: 60, increased: 75)

Text("Badge")
    .foregroundStyle(badge)
    .padding()
    .background(blue, in: .rect(cornerRadius: 10))
```

Use a finite, positive minimum. An optional `increased` value must be finite and at least as high. Ink uses it when Increase Contrast is on and the style follows that setting. Omitting it keeps the target fixed. Reduce Transparency and the [accessibility overrides](#presets-and-scope) still apply.

### Inspect the choice

Pass the view's `@Environment(\.self)` value to inspect the same colours SwiftUI uses. The static measurement takes the foreground first and performs no adjustment.

```swift
let before = Ink.Experimental.APCA.measure(.white, against: blue, in: environment)
if let result = badge.result(in: environment) {
    print(result.lc, result.minimumLc, result.meetsTarget)
    print(result.ratio, Ink.Requirement.text.isMet(by: result.ratio))
}
```

| Foreground on `#3375FB` | WCAG ratio | Signed Lc | Meets Lc 60 | Meets Lc 75 |
| --- | ---: | ---: | --- | --- |
| Black | 5.08:1 | +36.2 | No | No |
| White | 4.14:1 | −73.3 | Yes | No |

At Lc 60 the badge draws white. At Lc 75 it still draws white, the strongest available foreground, with `adjustment == .fallback`, `meetsTarget == false` and nil `passingColor` and `passingForeground`. Invalid targets also produce this fallback. If the target is required, change the background and remeasure. For WCAG requirements, use the default style or separately check `ratio`. APCA provides no WCAG pass guarantee.

### Preserve a colour or use numeric inputs

Start with `Ink(tint, on: fill)` to retain a passing tint or `Ink(of: fill)` for a shade of the fill. Ink reuses its [compositing and OKLab search](#measurement-and-adjustment), scoring candidates by Lc magnitude. The result includes `originalLc` when there was a seed. Direction, preservation, strong neutrals and maximum contrast still apply. The explicit Lc target replaces any ratio requirement, including `for:`. A `.custom` strategy receives a WCAG requirement, so APCA skips that callback and uses adaptive adjustment.

```swift
let fill = Ink.SRGB(red: 0.27, green: 0.73, blue: 0.72)
if let surface = Ink.Surface(on: fill) {
    let seed = Ink.SRGB(red: 0.18, green: 0.59, blue: 0.56)
    let before = Ink.Experimental.APCA.measure(seed, on: surface)
    let result = Ink.Experimental.APCA.resolve(seed, on: surface, minimumLc: 60)
    print(before, result.lc, result.adjustment)
}
```

As with WCAG, a translucent background needs an opaque canvas. Without one the style draws with `.primary` and measurement and inspection return nil. The playground's **Compare experimental APCA** switch shows both metrics on each output. Its Lc stepper stays fixed while you change WCAG roles or preview Increase Contrast.

Ink calculates signed Lc in Swift using Andrew Somers’ APCA 0.0.98G constants. See the [formula in Color.js](https://github.com/color-js/color.js/blob/main/src/contrast/APCA.js) and the [reference test values](https://github.com/Myndex/apca-w3/blob/master/test/test.html).

## Experimental font weights

```swift
let suggestion = Ink.Experimental.fontWeight(
    for: .caption,
    foreground: tint,
    background: card,
    preferred: .light,
    range: .light ... .semibold,
    in: environment
)
```

Read `weight` for a SwiftUI font weight and `reason` for the heuristic. Ink considers small text styles, Dynamic Type, Bold Text and the distance to the target. The cap may limit the suggestion. Ink measures the original colours, and a heavier weight never changes `meetsTarget`. Check the actual typeface and layout.

<a id="moving-from-garnish"></a>

## Migration

When upgrading from Garnish, update the package URL to `https://github.com/Aeastr/Ink.git` and follow the [installation instructions](../README.md#installation).

| Previous call | Ink equivalent |
| --- | --- |
| `Garnish.contrastingShade(of: tint)` | `Ink(of: tint)` |
| `Garnish.contrastingColor(tint, against: card)` | `Ink(tint, on: card)` |
| `GarnishMath.contrastRatio(between: tint, and: card)` | `Ink.measure(tint, against: card, in: environment)` |
| `Garnish.hasGoodContrast(tint, card)` | `Ink.measure(tint, against: card, in: environment).map { Ink.Requirement.text.isMet(by: $0) } ?? false` |

Switch the linked product and import to Ink. Use `Ink.resolve(...)` for a concrete colour and `Ink(...)` for a live SwiftUI style. Palette expansion, gradient generation and general colour conversion remain in the legacy package.
