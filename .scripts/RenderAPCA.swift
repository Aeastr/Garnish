// Run on macOS with Ink and Playground/InkPlayground/Example.swift.
import AppKit
import Ink
import SwiftUI

private struct APCAComparison: View {
    @Environment(\.self) private var environment

    var body: some View {
        HStack(alignment: .top, spacing: 32) {
            column("Default · WCAG 2.2", experimental: false)
            column("Experimental · APCA", experimental: true)
        }
        .padding(24)
    }

    private func column(_ title: String, experimental: Bool) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(title).font(.system(size: 20, weight: .semibold))
            let blue = Color(.sRGB, red: 51/255, green: 117/255, blue: 251/255)
            sample("Badge", on: blue, preferred: nil, experimental: experimental)
            ForEach([Example.notification, .project], id: \.self) { item in
                sample(item.label, on: item.background, preferred: item.foreground, experimental: experimental)
            }
        }
    }

    private func sample(_ label: String, on fill: Color, preferred: Color?, experimental: Bool) -> some View {
        let ink = Ink(preferred, on: fill)
        let standard = ink.result(in: environment)!
        let apca = ink.experimentalAPCA(minimumLc: 60).result(in: environment)!
        let surface = Ink.Surface(on: standard.background)!
        let ratio = experimental ? apca.ratio : standard.ratio
        let lc = experimental ? apca.lc : Ink.Experimental.APCA.measure(standard.foreground, on: surface)
        return HStack(spacing: 16) {
            Text(label)
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(experimental ? apca.color : standard.color)
                .frame(width: 204, height: 60)
                .background(fill, in: RoundedRectangle(cornerRadius: 14))
            VStack(alignment: .leading, spacing: 4) {
                Text(String(format: "%.2f:1", ratio))
                Text(String(format: "Lc %+.1f", lc))
            }
            .font(.system(size: 16).monospacedDigit())
            .foregroundStyle(.secondary)
            .frame(width: 90, alignment: .leading)
        }
    }
}

@main struct RenderAPCA {
    @MainActor static func main() throws {
        for scheme in [ColorScheme.light, .dark] {
            let renderer = ImageRenderer(content: APCAComparison().environment(\.colorScheme, scheme))
            renderer.scale = 2
            let data = NSBitmapImageRep(cgImage: renderer.cgImage!).representation(using: .png, properties: [:])!
            let suffix = scheme == .light ? "light" : "dark"
            try data.write(to: URL(fileURLWithPath: "assets/apca-\(suffix).png"))
        }
    }
}
