//
//  Experimental.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import SwiftUI

public extension Ink {
    /// Opt-in typography experiments. A weight change never alters the measured colour contrast.
    enum Experimental {
        public enum Weight: Int, Comparable, Sendable {
            case ultraLight, thin, light, regular, medium, semibold, bold, heavy, black

            public static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

            public var fontWeight: Font.Weight {
                switch self {
                case .ultraLight: .ultraLight
                case .thin: .thin
                case .light: .light
                case .regular: .regular
                case .medium: .medium
                case .semibold: .semibold
                case .bold: .bold
                case .heavy: .heavy
                case .black: .black
                }
            }
        }

        public struct Recommendation: Sendable {
            public enum Reason: Sendable {
                case preferred, smallText, nearThreshold, belowThreshold, boldText
            }

            public let weight: Font.Weight
            public let reason: Reason
            public let ratio: Double
            public let target: Requirement
            public var meetsTarget: Bool { target.isMet(by: ratio) }
        }

        /// Advises on standard weights only. The caller decides whether to apply the suggestion.
        public static func fontWeight(
            for style: Font.TextStyle,
            foreground: Color,
            background: Color,
            preferred: Weight = .regular,
            range: ClosedRange<Weight> = .ultraLight ... .black,
            over canvas: Color? = nil,
            in environment: EnvironmentValues = .init()
        ) -> Recommendation? {
            guard let ratio = Ink.measure(foreground, against: background, over: canvas, in: environment) else {
                return nil
            }
            let policy = environment.inkAccessibility
            let preferences = Preferences(in: environment)
            let base = environment.inkConfiguration.target
            let target = preferences.increasedContrast && policy.increasedContrast == .automatic ? base.increased : base
            let small = [.caption, .caption2, .footnote].contains(style) && environment.dynamicTypeSize < .xxLarge
            var suggested = preferred
            var reason = Recommendation.Reason.preferred
            if !target.isMet(by: ratio) {
                suggested = max(suggested, .semibold)
                reason = .belowThreshold
            } else if ratio < target.minimumRatio + 1 && preferred < .medium {
                suggested = max(preferred, small ? .medium : .regular)
                reason = .nearThreshold
            } else if small && preferred < .regular {
                suggested = .regular
                reason = .smallText
            }
            if preferences.boldText && policy.boldText == .automatic && suggested < .semibold {
                suggested = .semibold
                reason = .boldText
            }
            let bounded = max(range.lowerBound, min(suggested, range.upperBound))
            return Recommendation(weight: bounded.fontWeight, reason: reason, ratio: ratio, target: target)
        }
    }
}
