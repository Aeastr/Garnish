// Run from the repository root on macOS after building Ink.
// swiftc -I .build/debug Playground/InkPlayground/Example.swift \
//   .scripts/RenderPreviews.swift .build/debug/Ink.o -o /tmp/ink-gallery && /tmp/ink-gallery
import AppKit
import Ink
import SwiftUI

struct Gallery: View {
    @Environment(\.self) private var environment
    let examples: [Example]
    let presets: Bool

    private var primary: Color { Color(.sRGB, white: environment.colorScheme == .dark ? 0.93 : 0.14) }
    private var secondary: Color { Color(.sRGB, white: environment.colorScheme == .dark ? 0.78 : 0.34) }

    private var control: Color { Color(.sRGB, white: environment.colorScheme == .dark ? 0.20 : 0.94) }

    var body: some View {
        HStack(spacing: 30) {
            column("Original", nil)
            column("Ink", .preserveColor)
            if presets { column("Strong neutrals", .strongNeutrals) }
        }
        .font(.system(size: 17, weight: .semibold))
        .foregroundStyle(primary)
        .padding(2)
    }

    private func column(_ title: String, _ preset: Ink.Configuration?) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            Text(title).font(.system(size: presets ? 23 : 19, weight: .semibold))
            ForEach(examples, id: \.self) { item in
                let result = Ink(item.foreground, on: item.background, using: preset).result(in: environment)!
                let ratio = preset == nil ? result.originalRatio! : result.ratio
                HStack(spacing: 12) {
                    sample(item, preset == nil ? item.foreground : result.color)
                        .frame(width: presets ? 244 : 274, height: 64)
                    Text(String(format: "%.2f:1", ratio))
                        .font(.system(size: presets ? 18 : 16, weight: .medium))
                        .monospacedDigit().foregroundStyle(secondary)
                        .frame(width: presets ? 68 : 52, alignment: .trailing)
                }
            }
        }
    }

    @ViewBuilder private func sample(_ item: Example, _ ink: Color) -> some View {
        let label = Label(item.label, systemImage: item.symbol).foregroundStyle(ink)
        switch item {
        case .calendar:
            HStack {
                Capsule().frame(width: 4, height: 34)
                Text(item.label)
                Spacer()
                Text("10:30").monospacedDigit()
            }
            .foregroundStyle(ink).padding(.horizontal, 16).frame(height: 64)
            .background(item.background, in: RoundedRectangle(cornerRadius: 14))
        case .status:
            HStack {
                Text("Order #1842")
                Spacer()
                label.padding(.horizontal, 12).padding(.vertical, 8).background(item.background, in: Capsule())
            }
        case .filter:
            HStack {
                label.padding(.horizontal, 14).padding(.vertical, 10).background(item.background, in: Capsule())
                Spacer()
                ForEach(["Videos", "GIFs"], id: \.self) { title in
                    Text(title).padding(.horizontal, 12).padding(.vertical, 10)
                        .background(control, in: Capsule())
                }
            }
        case .player, .avatar, .project:
            // The music player has its own renderer. The other two pairs are playground-only.
            EmptyView()
        case .checkout, .brand:
            label.font(.system(size: 20, weight: .semibold))
                .frame(maxWidth: .infinity, minHeight: 60)
                .background(item.background, in: RoundedRectangle(cornerRadius: item == .brand ? 14 : 30))
        case .notification:
            label.frame(maxWidth: .infinity, minHeight: 64)
                .background(item.background, in: RoundedRectangle(cornerRadius: 16))
        }
    }
}

@main struct RenderPreviews {
    @MainActor static func main() throws {
        let groups: [(String, [Example])] = [
            ("preview", [.calendar, .status, .filter]),
            ("neutrals", [.checkout, .notification, .brand])
        ]
        for scheme in [ColorScheme.light, .dark] {
            for (name, examples) in groups {
                let view = Gallery(examples: examples, presets: name == "neutrals")
                    .environment(\.colorScheme, scheme).environment(\.locale, Locale(identifier: "en_GB"))
                let renderer = ImageRenderer(content: view)
                renderer.scale = 2
                let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
                let suffix = scheme == .light ? "light" : "dark"
                try data.write(to: URL(fileURLWithPath: "assets/\(name)-\(suffix).png"))
            }
        }
    }
}
