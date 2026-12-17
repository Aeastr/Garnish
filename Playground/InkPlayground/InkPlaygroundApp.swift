import SwiftUI
import Ink

@main
struct InkPlaygroundApp: App {
    var body: some Scene {
        WindowGroup("Ink") {
            InkPlayground()
                #if os(macOS)
                .frame(minWidth: 480, minHeight: 540)
                #endif
        }
        #if os(macOS)
        .defaultSize(width: 680, height: 760)
        #endif
    }
}

struct InkPlayground: View {
    enum Mode: String, CaseIterable {
        case pair = "Colour pair", shade = "Same colour", automatic = "Automatic"
    }

    enum Content: String, CaseIterable {
        case text = "Text", large = "Large text", graphic = "Graphic"

        var target: Ink.Requirement {
            switch self {
            case .text: .text
            case .large: .largeText
            case .graphic: .graphic
            }
        }
    }

    @Environment(\.self) private var environment
    @State private var example = Example.calendar
    @State private var background = Example.calendar.background
    @State private var preferred = Example.calendar.foreground
    @State private var mode = Mode.pair
    @State private var content = Content.text
    @State private var chroma = 1.0
    @State private var strongNeutrals = false
    @State private var increase = false
    @State private var followSystem = true

    private var style: Ink {
        let requirement = increase ? content.target.increased : content.target
        let preset: Ink.Configuration = strongNeutrals ? .strongNeutrals : .preserveColor
        let ink: Ink
        switch mode {
        case .pair: ink = Ink(preferred, on: background, for: requirement, using: preset)
        case .shade: ink = Ink(of: background, for: requirement, using: preset)
        case .automatic: ink = Ink(on: background, for: requirement, using: preset)
        }
        return ink.preservation(.init(chroma: chroma))
            .accessibility(followSystem ? .automatic : .disabled)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack {
                    Text("Ink").font(.largeTitle.bold())
                    Spacer()
                    Menu("Try an example") {
                        ForEach(Example.allCases, id: \.self) { item in
                            Button(item.rawValue, systemImage: item.symbol) {
                                example = item
                                background = item.background
                                preferred = item.foreground
                                mode = .pair
                                content = .text
                                chroma = 1
                            }
                        }
                    }
                    .fixedSize()
                }
                Picker("Foreground", selection: $mode) {
                    ForEach(Mode.allCases, id: \.self) { Text($0.rawValue) }
                }
                .labelsHidden()
                .pickerStyle(.segmented)
                if let result = style.result(in: environment) {
                    Comparison(example: example, result: result, style: style, content: content)
                }
                Divider()
                VStack(spacing: 14) {
                    ColorPicker("Background", selection: $background, supportsOpacity: false)
                    if mode == .pair {
                        ColorPicker("Preferred foreground", selection: $preferred)
                    }
                    Picker("Content", selection: $content) {
                        ForEach(Content.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.menu)
                    if mode != .automatic {
                        Toggle("Strong neutrals", isOn: $strongNeutrals)
                        LabeledContent("Chroma") {
                            Slider(value: $chroma, in: 0...1)
                                .accessibilityLabel("Chroma retention")
                            Text(chroma.formatted(.percent.precision(.fractionLength(0))))
                                .monospacedDigit().frame(minWidth: 52, alignment: .trailing)
                        }
                    }
                    Toggle("Follow accessibility settings", isOn: $followSystem)
                    if followSystem && environment.colorSchemeContrast == .increased {
                        Label("Increase Contrast is on", systemImage: "circle.lefthalf.filled")
                    } else {
                        Toggle("Preview increased contrast", isOn: $increase)
                    }
                }
                .toggleStyle(.switch)
                .controlSize(.large)
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(24)
            .frame(maxWidth: .infinity)
        }
    }
}

struct Comparison: View {
    let example: Example
    let result: Ink.Result
    let style: Ink
    let content: InkPlayground.Content
    @Environment(\.dynamicTypeSize) private var size

    var body: some View {
        let layout = size.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 20)) : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        VStack(alignment: .leading, spacing: 20) {
            layout {
                if let original = result.original, let ratio = result.originalRatio {
                    sample("Original", color: original, ratio: ratio, style: original.color)
                } else {
                    let other: Ink.SRGB = result.foreground == .black ? .white : .black
                    if let surface = Ink.Surface(on: result.background) {
                        sample("Alternative", color: other, ratio: surface.measure(other), style: other.color)
                    }
                }
                sample(result.meetsTarget ? "Ink" : "Best available",
                       color: result.foreground, ratio: result.ratio, style: style)
            }
            VStack(alignment: .leading, spacing: 6) {
                Label("Target \(result.target.minimumRatio.formatted()):1", systemImage: "scope")
                    .font(.headline)
                Text(explanation)
                if result.opacityChanged && result.adjustment != .opacity { Text("Ink also increased the foreground opacity.") }
            }
        }
    }

    private var explanation: String {
        switch result.adjustment {
        case .fallback: "Even black and white fall short. Change the background to reach this target."
        case .unchanged: "The original already meets this target."
        case .maximumContrast: result.foreground == .black ? "Black gives the strongest contrast." : "White gives the strongest contrast."
        case .lighter: "A lighter shade meets the target."
        case .darker: "A darker shade meets the target."
        case .opacity: "The same RGB values work at higher opacity."
        case .custom: "The custom colour meets the target."
        }
    }

    private func sample(_ title: String, color: Ink.SRGB, ratio: Double, style: some ShapeStyle) -> some View {
        let passes = result.target.isMet(by: ratio)
        let channels = [color.red, color.green, color.blue] + (color.opacity == 1 ? [] : [color.opacity])
        let hex = channels.map { String(format: "%02X", Int(($0 * 255).rounded())) }.joined()
        return VStack(alignment: .leading, spacing: 9) {
            Text(title).font(.headline)
            VStack(spacing: 10) {
                Image(systemName: example.symbol).font(.system(size: 44))
                if content != .graphic {
                    Text(example.label)
                        .font(content == .large ? .title.bold() : .body)
                        .multilineTextAlignment(.center)
                }
            }
            .foregroundStyle(style)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 156)
            .background(result.background.color, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(.primary.opacity(0.12)))
            .accessibilityHidden(true)
            Text("\(ratio, specifier: "%.3f"):1").font(.title2.bold().monospacedDigit())
            Label(passes ? "Pass" : "Below target", systemImage: passes ? "checkmark.circle.fill" : "xmark.circle")
            Text("#" + hex).font(.body.monospaced()).textSelection(.enabled)
        }
        .accessibilityElement(children: .combine)
    }
}
