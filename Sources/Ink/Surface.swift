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
            let choice = choose(preferred, using: configuration, opaque: opaque, target: target,
                                metric: Metric(score: measure, passes: target.isMet))
            return Result(foreground: choice.color, background: background, target: target,
                          ratio: measure(choice.color), original: preferred, originalRatio: preferred.map(measure),
                          adjustment: choice.adjustment)
        }

        internal struct Metric {
            let score: (SRGB) -> Double
            let passes: (Double) -> Bool

            func accepts(_ color: SRGB) -> Bool { passes(score(color)) }
        }

        // Both metrics use the same gamut, direction, opacity and fallback rules.
        // Scores increase with contrast. Only WCAG strategies receive a ratio requirement.
        internal func choose(
            _ preferred: SRGB?,
            using configuration: Configuration,
            opaque: Bool,
            target: Requirement?,
            metric: Metric
        ) -> (color: SRGB, adjustment: Adjustment) {
            let strongest: SRGB = metric.score(.black) >= metric.score(.white) ? .black : .white
            guard metric.accepts(strongest) else {
                return (strongest, .fallback)
            }
            guard let preferred, preferred.opacity > 0 else { return (strongest, .maximumContrast) }
            if case .maximumContrast = configuration.strategy { return (strongest, .maximumContrast) }

            let seed = opaque ? preferred.opaque : preferred
            if metric.accepts(seed) {
                return (seed, seed == preferred ? .unchanged : .opacity)
            }
            if let target, case .custom(let propose) = configuration.strategy,
               let proposed = propose(seed, self, target) {
                let candidate = opaque ? proposed.opaque : proposed
                if metric.accepts(candidate) { return (candidate, .custom) }
            }

            // Preserve opacity whenever it permits a solution. Otherwise retry the original hue opaque.
            let lab = OKLab(seed)
            if let match = adjusted(lab, opacity: seed.opacity, configuration: configuration, metric: metric) {
                return (match.color, match.adjustment)
            }
            if seed.opacity < 1 {
                if metric.accepts(seed.opaque) {
                    return (minimumOpacity(for: seed, metric: metric), .opacity)
                }
                if let match = adjusted(lab, opacity: 1, configuration: configuration, metric: metric) {
                    return (match.color, match.adjustment)
                }
            }
            return (strongest, .fallback)
        }

        // The opaque seed passes. Find the smallest passing 8-bit alpha step without changing RGB.
        private func minimumOpacity(for seed: SRGB, metric: Metric) -> SRGB {
            func candidate(_ byte: Int) -> SRGB {
                SRGB(red: seed.red, green: seed.green, blue: seed.blue, opacity: Double(byte) / 255)
            }
            var low = Int((seed.opacity * 255).rounded(.down)), high = 255
            while high - low > 1 {
                let mid = (high + low) / 2
                if metric.accepts(candidate(mid)) { high = mid } else { low = mid }
            }
            return candidate(high)
        }

        private func adjusted(
            _ lab: OKLab,
            opacity: Double,
            configuration: Configuration,
            metric: Metric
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
                guard metric.accepts(best) else { return nil }
                var near = lab.lightness, far = endpoint
                // Keep a measured passing candidate, including when only the endpoint can pass.
                for _ in 0..<16 {
                    let mid = (near + far) / 2
                    let color = candidate(mid)
                    if metric.accepts(color) {
                        best = color
                        far = mid
                    } else {
                        near = mid
                    }
                }
                if strength > 0 {
                    let stronger = candidate(far + (endpoint - far) * strength)
                    if metric.score(stronger) >= metric.score(best) { return stronger }
                }
                return best
            }

            let dark = search(toward: 0)
            let light = search(toward: 1)
            func result(_ color: SRGB, _ adjustment: Adjustment) -> (SRGB, Adjustment) {
                guard configuration.preservation.refinesRounding else { return (color, adjustment) }
                let refined = lab.refineRounding(of: color) { passes(score($0)) }
                return (refined, adjustment)
            }

            switch (dark, light) {
            case let (dark?, light?):
                switch configuration.direction {
                case .preferDarker: return result(dark, .darker)
                case .preferLighter: return result(light, .lighter)
                case .automatic:
                    return lab.squaredDistance(to: OKLab(dark)) <= lab.squaredDistance(to: OKLab(light))
                        ? result(dark, .darker) : result(light, .lighter)
                }
            case (let dark?, nil): return result(dark, .darker)
            case (nil, let light?): return result(light, .lighter)
            case (nil, nil): return nil
            }
        }
    }
}
