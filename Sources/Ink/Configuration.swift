//
//  Configuration.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

public extension Ink {
    /// Minimum contrast for a particular use. Custom ratios must be between 1 and 21.
    enum Requirement: Hashable, Sendable {
        case text, largeText, graphic, enhancedText, enhancedLargeText
        case ratio(Double, increased: Double? = nil)

        public var minimumRatio: Double {
            switch self {
            case .text, .enhancedLargeText: 4.5
            case .largeText, .graphic: 3
            case .enhancedText: 7
            case .ratio(let value, _): value
            }
        }

        public var isValid: Bool {
            guard (1...21).contains(minimumRatio) else { return false }
            if case .ratio(_, let higher?) = self {
                return (minimumRatio...21).contains(higher)
            }
            return true
        }

        /// Ink's Increase Contrast policy. Graphics get an optional higher design target.
        public var increased: Self {
            switch self {
            case .text: .enhancedText
            case .largeText: .enhancedLargeText
            case .graphic: .ratio(4.5)
            case .ratio(_, let higher?) where isValid: .ratio(higher)
            default: self
            }
        }

        public func isMet(by ratio: Double) -> Bool {
            isValid && ratio >= minimumRatio && ratio <= 21
        }
    }

    enum Direction: Sendable {
        case automatic, preferLighter, preferDarker
    }

    /// Fraction of the original OKLCH chroma requested when adjusting a colour.
    struct Preservation: Hashable, Sendable {
        public let chroma: Double
        internal let refinesRounding: Bool

        public init(chroma: Double) {
            self.chroma = min(max(0, chroma), 1)
            refinesRounding = false
        }

        private init(refinesRounding: Bool) {
            chroma = 1
            self.refinesRounding = refinesRounding
        }

        /// Request full chroma and check nearby 8-bit colours for a closer hue match.
        /// Costs up to 26 extra candidate checks per adjusted colour.
        public static let experimentalOKLCH = Self(refinesRounding: true)
        public static let high = Self(chroma: 1)
        public static let balanced = Self(chroma: 0.8)
        public static let monochrome = Self(chroma: 0)
    }

    struct Accessibility: Hashable, Sendable {
        public enum Policy: Sendable { case automatic, disabled }

        public var increasedContrast: Policy
        public var reducedTransparency: Policy
        public var boldText: Policy

        public init(
            increasedContrast: Policy = .automatic,
            reducedTransparency: Policy = .automatic,
            boldText: Policy = .automatic
        ) {
            self.increasedContrast = increasedContrast
            self.reducedTransparency = reducedTransparency
            self.boldText = boldText
        }

        public static let automatic = Self()
        public static let disabled = Self(
            increasedContrast: .disabled, reducedTransparency: .disabled, boldText: .disabled
        )
    }

    /// System settings supplied explicitly to the standalone engine, or by SwiftUI for a style.
    struct Preferences: Hashable, Sendable {
        public var increasedContrast: Bool
        public var reducedTransparency: Bool
        public var boldText: Bool

        public init(increasedContrast: Bool = false, reducedTransparency: Bool = false, boldText: Bool = false) {
            self.increasedContrast = increasedContrast
            self.reducedTransparency = reducedTransparency
            self.boldText = boldText
        }
    }

    enum Strategy: Sendable {
        case adaptive
        /// Give failing neutrals more contrast while retaining the usual adjustment for vivid colours.
        case strongNeutrals
        case maximumContrast
        /// Offer an alternative after a failed measurement. Ink checks it before accepting it.
        case custom(@Sendable (SRGB, Surface, Requirement) -> SRGB?)
    }

    struct Configuration: Sendable {
        public var target: Requirement
        public var preservation: Preservation
        public var direction: Direction
        public var strategy: Strategy
        /// Nil inherits the view's policy, defaulting to automatic.
        public var accessibility: Accessibility?

        public init(
            target: Requirement = .text,
            preservation: Preservation = .high,
            direction: Direction = .automatic,
            strategy: Strategy = .adaptive,
            accessibility: Accessibility? = nil
        ) {
            self.target = target
            self.preservation = preservation
            self.direction = direction
            self.strategy = strategy
            self.accessibility = accessibility
        }

        public static let preserveColor = Self()
        public static let balanced = Self(preservation: .balanced)
        public static let monochrome = Self(preservation: .monochrome)
        /// Push adjusted greys towards black or white without changing the minimum ratio.
        public static let strongNeutrals = Self(strategy: .strongNeutrals)
        public static let maximumContrast = Self(strategy: .maximumContrast)
    }
}
