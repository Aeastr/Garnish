//
//  Surface.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

public extension Ink {
    enum Adjustment: Sendable {
        case unchanged, lighter, darker, opacity, custom, maximumContrast, fallback
    }

    struct Result: Equatable, Sendable {
        public let foreground: SRGB
        public let background: SRGB
        public let target: Requirement
        public let ratio: Double
        public let original: SRGB?
        public let originalRatio: Double?
        public let adjustment: Adjustment

        public var opacityChanged: Bool { original.map { $0.opacity != foreground.opacity } ?? false }
        public var meetsTarget: Bool { target.isMet(by: ratio) }
        public var passingForeground: SRGB? { meetsTarget ? foreground : nil }
    }

    /// A flat, fully resolved surface. Multiple foregrounds can share one measurement context.
    struct Surface: Sendable {
        public let background: SRGB
        private let luminance: Double

        public init?(on background: SRGB, over canvas: SRGB? = nil) {
            if background.opacity == 1 {
                self.background = background
            } else {
                guard let canvas, canvas.opacity == 1 else { return nil }
                self.background = background.over(canvas)
            }
            luminance = self.background.relativeLuminance
        }

        public func measure(_ foreground: SRGB) -> Double {
            let other = foreground.over(background).relativeLuminance
            return (max(luminance, other) + 0.05) / (min(luminance, other) + 0.05)
        }

        /// Chooses the strongest endpoint when there is no seed. A failing best effort is
        /// reported explicitly through Result.meetsTarget and Result.passingForeground.
        public func resolve(
            _ preferred: SRGB? = nil,
            using configuration: Configuration = .preserveColor,
            preferences: Preferences = .init()
        ) -> Result {
            let policy = configuration.accessibility ?? .automatic
            let increase = preferences.increasedContrast && policy.increasedContrast == .automatic
            let opaque = preferences.reducedTransparency && policy.reducedTransparency == .automatic
            let target = increase ? configuration.target.increased : configuration.target
            let original = preferred.map(measure)

            func result(_ color: SRGB, _ adjustment: Adjustment) -> Result {
                Result(foreground: color, background: background, target: target, ratio: measure(color),
                       original: preferred, originalRatio: original, adjustment: adjustment)
            }

            let strongest: SRGB = measure(.black) >= measure(.white) ? .black : .white
            guard target.isValid, target.isMet(by: measure(strongest)) else {
                return result(strongest, .fallback)
            }
            guard let preferred, preferred.opacity > 0 else { return result(strongest, .maximumContrast) }
            if case .maximumContrast = configuration.strategy { return result(strongest, .maximumContrast) }

            let seed = opaque ? preferred.opaque : preferred
            if target.isMet(by: measure(seed)) {
                return result(seed, seed == preferred ? .unchanged : .opacity)
            }
            if case .custom(let propose) = configuration.strategy,
               let proposed = propose(seed, self, target) {
                let candidate = opaque ? proposed.opaque : proposed
                if target.isMet(by: measure(candidate)) { return result(candidate, .custom) }
            }

            // Preserve opacity whenever it permits a solution. Otherwise retry the original hue opaque.
            let lab = OKLab(seed)
            if let match = adjusted(lab, opacity: seed.opacity, target: target, configuration: configuration) {
                return result(match.color, match.adjustment)
            }
            if seed.opacity < 1 {
                if target.isMet(by: measure(seed.opaque)) {
                    // Keep RGB unchanged and increase alpha by the smallest passing 8-bit step.
                    var low = Int((seed.opacity * 255).rounded(.down)), high = 255
                    func candidate(_ byte: Int) -> SRGB {
                        SRGB(red: seed.red, green: seed.green, blue: seed.blue, opacity: Double(byte) / 255)
                    }
                    while high - low > 1 {
                        let mid = (high + low) / 2
                        if target.isMet(by: measure(candidate(mid))) { high = mid } else { low = mid }
                    }
                    return result(candidate(high), .opacity)
                }
                if let match = adjusted(lab, opacity: 1, target: target, configuration: configuration) {
                    return result(match.color, match.adjustment)
                }
            }
            return result(strongest, .fallback)
        }

        private func adjusted(
            _ lab: OKLab,
            opacity: Double,
            target: Requirement,
            configuration: Configuration
        ) -> (color: SRGB, adjustment: Adjustment)? {
            let strength: Double
            if case .strongNeutrals = configuration.strategy {
                // Fade out over the near-neutral range using the original OKLCH chroma.
                let chroma = (lab.a * lab.a + lab.b * lab.b).squareRoot()
                strength = 0.6 * max(0, 1 - chroma / 0.05)
            } else {
                strength = 0
            }

            func search(toward endpoint: Double) -> SRGB? {
                func candidate(_ value: Double) -> SRGB {
                    lab.color(lightness: value, chroma: configuration.preservation.chroma, opacity: opacity)
                }
                var best = SRGB(red: endpoint, green: endpoint, blue: endpoint, opacity: opacity)
                guard target.isMet(by: measure(best)) else { return nil }
                var near = lab.lightness, far = endpoint
                // Keep a measured passing candidate, including when only the endpoint can pass.
                for _ in 0..<16 {
                    let mid = (near + far) / 2
                    let color = candidate(mid)
                    if target.isMet(by: measure(color)) {
                        best = color
                        far = mid
                    } else {
                        near = mid
                    }
                }
                if strength > 0 {
                    let stronger = candidate(far + (endpoint - far) * strength)
                    if measure(stronger) >= measure(best) { return stronger }
                }
                return best
            }

            let dark = search(toward: 0)
            let light = search(toward: 1)
            switch (dark, light) {
            case let (dark?, light?):
                switch configuration.direction {
                case .preferDarker: return (dark, .darker)
                case .preferLighter: return (light, .lighter)
                case .automatic:
                    return lab.squaredDistance(to: OKLab(dark)) <= lab.squaredDistance(to: OKLab(light))
                        ? (dark, .darker) : (light, .lighter)
                }
            case (let dark?, nil): return (dark, .darker)
            case (nil, let light?): return (light, .lighter)
            case (nil, nil): return nil
            }
        }
    }
}
