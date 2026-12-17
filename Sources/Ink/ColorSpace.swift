//
//  ColorSpace.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import Foundation

public extension Ink {
    /// Straight-alpha, encoded sRGB. Extended channels are clipped to the sRGB gamut.
    struct SRGB: Hashable, Sendable {
        public let red: Double
        public let green: Double
        public let blue: Double
        public let opacity: Double

        public static let black = Self(red: 0, green: 0, blue: 0)
        public static let white = Self(red: 1, green: 1, blue: 1)

        public init(red: Double, green: Double, blue: Double, opacity: Double = 1) {
            func unit(_ value: Double) -> Double { min(max(0, value), 1) }
            self.red = unit(red)
            self.green = unit(green)
            self.blue = unit(blue)
            self.opacity = unit(opacity)
        }

        static func linear(_ value: Double) -> Double {
            value <= 0.04045 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }

        /// WCAG 2.2 luminance of the channels alone. Use Surface.measure for translucent layers.
        public var relativeLuminance: Double {
            0.2126 * Self.linear(red) + 0.7152 * Self.linear(green) + 0.0722 * Self.linear(blue)
        }

        var opaque: Self { Self(red: red, green: green, blue: blue) }

        func over(_ surface: Self) -> Self {
            if opacity == 1 { return self }
            func channel(_ front: Double, _ back: Double) -> Double { back + (front - back) * opacity }
            return Self(red: channel(red, surface.red), green: channel(green, surface.green),
                        blue: channel(blue, surface.blue))
        }
    }
}

// OKLab matrices from Björn Ottosson, https://bottosson.github.io/posts/oklab/.
// Scaling a and b together changes OKLCH chroma while retaining the original hue.
struct OKLab {
    let lightness: Double
    let a: Double
    let b: Double

    init(_ color: Ink.SRGB) {
        let red = Ink.SRGB.linear(color.red)
        let green = Ink.SRGB.linear(color.green)
        let blue = Ink.SRGB.linear(color.blue)
        let long = cbrt(0.4122214708 * red + 0.5363325363 * green + 0.0514459929 * blue)
        let medium = cbrt(0.2119034982 * red + 0.6806995451 * green + 0.1073969566 * blue)
        let short = cbrt(0.0883024619 * red + 0.2817188376 * green + 0.6299787005 * blue)
        lightness = 0.2104542553 * long + 0.7936177850 * medium - 0.0040720468 * short
        a = 1.9779984951 * long - 2.4285922050 * medium + 0.4505937099 * short
        b = 0.0259040371 * long + 0.7827717662 * medium - 0.8086757660 * short
    }

    func squaredDistance(to other: OKLab) -> Double {
        let deltaL = lightness - other.lightness, deltaA = a - other.a, deltaB = b - other.b
        return deltaL * deltaL + deltaA * deltaA + deltaB * deltaB
    }

    /// Gamut map at fixed lightness and hue, then quantise so an exported RGB triplet still passes.
    func color(lightness: Double, chroma: Double, opacity: Double) -> Ink.SRGB {
        typealias RGB = SIMD3<Double>
        func linear(_ scale: Double) -> RGB {
            let scaledA = a * scale, scaledB = b * scale
            func cube(_ value: Double) -> Double { value * value * value }
            let long = cube(lightness + 0.3963377774 * scaledA + 0.2158037573 * scaledB)
            let medium = cube(lightness - 0.1055613458 * scaledA - 0.0638541728 * scaledB)
            let short = cube(lightness - 0.0894841775 * scaledA - 1.2914855480 * scaledB)
            return RGB(4.0767416621 * long - 3.3077115913 * medium + 0.2309699292 * short,
                       -1.2684380046 * long + 2.6097574011 * medium - 0.3413193965 * short,
                       -0.0041960863 * long - 0.7034186147 * medium + 1.7076147010 * short)
        }
        func inGamut(_ rgb: RGB) -> Bool { rgb.min() >= -1e-9 && rgb.max() <= 1 + 1e-9 }
        var rgb = linear(chroma)
        if !inGamut(rgb) {
            var low = 0.0, high = chroma
            for _ in 0..<13 {
                let mid = (low + high) / 2
                if inGamut(linear(mid)) { low = mid } else { high = mid }
            }
            rgb = linear(low)
        }
        func encoded(_ value: Double) -> Double {
            let channel = value <= 0.0031308 ? 12.92 * value : 1.055 * pow(value, 1 / 2.4) - 0.055
            return (channel * 255).rounded() / 255
        }
        return Ink.SRGB(red: encoded(rgb.x), green: encoded(rgb.y), blue: encoded(rgb.z), opacity: opacity)
    }
}

extension OKLab {
    /// Search one RGB code in each direction around the passing, gamut-mapped result.
    /// Only trade rounding error for better hue when chroma and total distance also hold up.
    func refineRounding(of rounded: Ink.SRGB, passes: (Ink.SRGB) -> Bool) -> Ink.SRGB {
        let baseline = OKLab(rounded)
        let chroma = hypot(a, b)
        // Near the neutral axis hue is unstable, and a one-code tint can be visible.
        guard min(chroma, hypot(baseline.a, baseline.b)) >= 0.01 else { return rounded }

        func hueError(_ other: OKLab) -> Double {
            abs(atan2(a * other.b - b * other.a, a * other.a + b * other.b))
        }

        let distanceLimit = squaredDistance(to: baseline)
        let chromaLimit = abs(chroma - hypot(baseline.a, baseline.b))
        var best = rounded
        var bestError = hueError(baseline)
        let bytes = (SIMD3(rounded.red, rounded.green, rounded.blue) * 255).rounded()
        for red in -1...1 {
            for green in -1...1 {
                for blue in -1...1 {
                    if red == 0 && green == 0 && blue == 0 { continue }
                    let rgb = bytes + SIMD3(Double(red), Double(green), Double(blue))
                    guard rgb.min() >= 0, rgb.max() <= 255 else { continue }
                    let candidate = Ink.SRGB(red: rgb.x / 255, green: rgb.y / 255,
                                             blue: rgb.z / 255, opacity: rounded.opacity)
                    let lab = OKLab(candidate)
                    guard squaredDistance(to: lab) <= distanceLimit,
                          abs(chroma - hypot(lab.a, lab.b)) <= chromaLimit else { continue }
                    let error = hueError(lab)
                    if error < bestError && passes(candidate) {
                        best = candidate
                        bestError = error
                    }
                }
            }
        }
        return best
    }
}
