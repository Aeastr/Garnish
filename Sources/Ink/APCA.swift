//
//  APCA.swift
//  Ink
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import SwiftUI

public extension Ink {
    /// Opt this style into experimental APCA contrast. Supply a positive Lc magnitude
    /// appropriate for your type. This replaces the WCAG target for this style only.
    func experimentalAPCA(minimumLc: Double, increased: Double? = nil) -> Experimental.APCA {
        .init(style: self, minimumLc: minimumLc, increased: increased)
    }
}

public extension Ink.Experimental {
    /// Experimental APCA 0.0.98G. Positive Lc means dark on light, negative means light on dark.
    /// Create a style with Ink.experimentalAPCA(minimumLc:increased:).
    struct APCA: ShapeStyle, Sendable {
        fileprivate let style: Ink
        fileprivate let minimumLc: Double
        fileprivate let increased: Double?

        public struct Result: Equatable, Sendable {
            public let foreground: Ink.SRGB
            public let background: Ink.SRGB
            public let original: Ink.SRGB?
            public let adjustment: Ink.Adjustment
            /// Signed lightness contrast after adjustment.
            public let lc: Double
            public let originalLc: Double?
            /// Effective target magnitude after Increase Contrast.
            public let minimumLc: Double
            /// WCAG 2.2 ratio for the same output. Independent of the Lc target.
            public let ratio: Double

            public var meetsTarget: Bool { adjustment != .fallback && abs(lc) >= minimumLc }
            public var color: Color { foreground.color }
            public var passingForeground: Ink.SRGB? { meetsTarget ? foreground : nil }
            public var passingColor: Color? { passingForeground?.color }
            public var opacityChanged: Bool { original.map { $0.opacity != foreground.opacity } ?? false }
        }

        /// Signed Lc before adjustment. Supply an opaque canvas for translucent backgrounds.
        public static func measure(
            _ foreground: Color,
            against background: Color,
            over canvas: Color? = nil,
            in environment: EnvironmentValues = .init()
        ) -> Double? {
            guard let surface = Ink.Surface(background, over: canvas, in: environment) else { return nil }
            return measure(Ink.SRGB(foreground, in: environment), on: surface)
        }

        /// Signed Lc of a foreground composited on a resolved surface.
        public static func measure(_ foreground: Ink.SRGB, on surface: Ink.Surface) -> Double {
            Contrast(background: surface.background).lc(foreground)
        }

        /// Use an explicit Lc target. Ratio requirements and WCAG custom strategies do not apply.
        /// Invalid or unreachable targets return the strongest endpoint with adjustment .fallback.
        public static func resolve(
            _ preferred: Ink.SRGB? = nil,
            on surface: Ink.Surface,
            minimumLc: Double,
            increased: Double? = nil,
            using configuration: Ink.Configuration = .preserveColor,
            preferences: Ink.Preferences = .init()
        ) -> Result {
            let policy = configuration.accessibility ?? .automatic
            let increase = preferences.increasedContrast && policy.increasedContrast == .automatic
            let opaque = preferences.reducedTransparency && policy.reducedTransparency == .automatic
            let target = increase ? (increased ?? minimumLc) : minimumLc
            let valid = minimumLc.isFinite && minimumLc > 0
                && (increased.map { $0.isFinite && $0 >= minimumLc } ?? true)
            let contrast = Contrast(background: surface.background)
            let metric = Ink.Surface.Metric(score: { abs(contrast.lc($0)) }, passes: { valid && $0 >= target })
            let choice = surface.choose(preferred, using: configuration, opaque: opaque, target: nil, metric: metric)
            return Result(foreground: choice.color, background: surface.background, original: preferred,
                          adjustment: choice.adjustment, lc: contrast.lc(choice.color),
                          originalLc: preferred.map(contrast.lc), minimumLc: target,
                          ratio: surface.measure(choice.color))
        }

        /// The same decision used to draw the style, or nil for an unresolved background.
        public func result(in environment: EnvironmentValues) -> Result? {
            guard let inputs = style.inputs(in: environment) else { return nil }
            return Self.resolve(inputs.seed, on: inputs.surface, minimumLc: minimumLc, increased: increased,
                                using: inputs.settings, preferences: .init(in: environment))
        }

        public func resolve(in environment: EnvironmentValues) -> Color {
            result(in: environment)?.color ?? .primary
        }
    }
}

// APCA 0.0.98G (Andrew Somers). See docs/Ink.md for the formula references.
// Cache the background term throughout the OKLab search.
private struct Contrast {
    let background: Ink.SRGB
    let backgroundLuminance: Double

    init(background: Ink.SRGB) {
        self.background = background
        backgroundLuminance = Self.luminance(background)
    }

    private static func luminance(_ color: Ink.SRGB) -> Double {
        let value = 0.2126729 * pow(color.red, 2.4) + 0.7151522 * pow(color.green, 2.4)
            + 0.072175 * pow(color.blue, 2.4)
        return value + pow(max(0, 0.022 - value), 1.414)
    }

    func lc(_ foreground: Ink.SRGB) -> Double {
        let text = Self.luminance(foreground.over(background))
        guard abs(backgroundLuminance - text) >= 0.0005 else { return 0 }
        if text < backgroundLuminance {
            let raw = 1.14 * (pow(backgroundLuminance, 0.56) - pow(text, 0.57))
            return raw < 0.1 ? 0 : (raw - 0.027) * 100
        }
        let raw = 1.14 * (pow(backgroundLuminance, 0.65) - pow(text, 0.62))
        return raw > -0.1 ? 0 : (raw + 0.027) * 100
    }
}
