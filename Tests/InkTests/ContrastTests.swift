//
//  ContrastTests.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import XCTest
@testable import Ink
import SwiftUI

final class ContrastTests: XCTestCase {
    typealias SRGB = Ink.SRGB
    private func gray(_ byte: Int) -> SRGB {
        let value = Double(byte) / 255
        return SRGB(red: value, green: value, blue: value)
    }

    func testWCAGReferenceValues() throws {
        let white = try XCTUnwrap(Ink.Surface(on: .white))
        let black = try XCTUnwrap(Ink.Surface(on: .black))
        XCTAssertEqual(white.measure(.black), 21)
        XCTAssertEqual(black.measure(.white), 21)
        XCTAssertEqual(black.measure(.black), 1)
        XCTAssertEqual(white.measure(SRGB(red: 1, green: 0, blue: 0)), 3.99847677, accuracy: 1e-8)
        XCTAssertEqual(SRGB(red: 0.04, green: 0.04, blue: 0.04).relativeLuminance, 0.04 / 12.92, accuracy: 1e-12)
        XCTAssertEqual(white.measure(gray(119)), 4.47808945, accuracy: 1e-8)
        XCTAssertFalse(Ink.Requirement.text.isMet(by: white.measure(gray(119))))
        XCTAssertTrue(Ink.Requirement.text.isMet(by: white.measure(gray(118))))
    }

    func testStrongNeutralsOnCheckoutButton() throws {
        let yellow = try XCTUnwrap(Ink.Surface(on: SRGB(red: 1, green: 0.84, blue: 0.23)))
        let standard = yellow.resolve(.white)
        let strong = yellow.resolve(.white, using: .strongNeutrals)
        XCTAssertEqual(standard.foreground, gray(95))
        XCTAssertEqual(strong.target, standard.target)
        XCTAssertEqual(strong.adjustment, .darker)
        XCTAssertGreaterThan(strong.ratio, standard.ratio)
        XCTAssertLessThan(strong.foreground.red, 0.15)
        XCTAssertNotEqual(strong.foreground, .black)
        XCTAssertEqual(strong.ratio, yellow.measure(strong.foreground))
        XCTAssertEqual(yellow.resolve(gray(64), using: .strongNeutrals).adjustment, .unchanged)
    }

    func testStrongNeutralsFadeWithChroma() throws {
        let night = try XCTUnwrap(Ink.Surface(on: SRGB(red: 0.10, green: 0.09, blue: 0.24)))
        let purple = SRGB(red: 0.30, green: 0.20, blue: 0.52)
        XCTAssertEqual(night.resolve(purple, using: .strongNeutrals), night.resolve(purple))
        let grey = gray(50)
        let tinted = SRGB(red: 0.2, green: 0.2, blue: 0.25)
        let strong = night.resolve(grey, using: .strongNeutrals)
        let subtle = night.resolve(tinted, using: .strongNeutrals)
        XCTAssertEqual(strong.adjustment, .lighter)
        XCTAssertGreaterThan(strong.ratio, subtle.ratio)
        XCTAssertGreaterThan(subtle.ratio, night.resolve(tinted).ratio)
        let translucent = SRGB(red: 0, green: 0, blue: 0, opacity: 0.85)
        let increased = night.resolve(translucent, using: .strongNeutrals,
                                      preferences: .init(increasedContrast: true))
        XCTAssertEqual(increased.target, .enhancedText)
        XCTAssertTrue(increased.meetsTarget)
        XCTAssertEqual(increased.foreground.opacity, translucent.opacity)
    }

    func testTargets() throws {
        XCTAssertTrue(Ink.Requirement.text.isMet(by: 4.5))
        XCTAssertFalse(Ink.Requirement.text.isMet(by: 4.5.nextDown))
        XCTAssertEqual(Ink.Requirement.largeText.minimumRatio, 3)
        XCTAssertEqual(Ink.Requirement.graphic.minimumRatio, 3)
        XCTAssertEqual(Ink.Requirement.text.increased, .enhancedText)
        XCTAssertEqual(Ink.Requirement.largeText.increased, .enhancedLargeText)
        XCTAssertEqual(Ink.Requirement.graphic.increased.minimumRatio, 4.5)
        XCTAssertEqual(Ink.Requirement.enhancedText.increased.minimumRatio, 7)
        for invalid in [Double.nan, .infinity, 0.5, 22] {
            XCTAssertFalse(Ink.Requirement.ratio(invalid).isValid)
        }
        XCTAssertFalse(Ink.Requirement.ratio(6, increased: 3).isValid)
        XCTAssertEqual(Ink.Requirement.ratio(6).increased.minimumRatio, 6)
    }

    func testBothLayersCompositeInOrder() throws {
        let wash = SRGB(red: 0, green: 0, blue: 0, opacity: 0.5)
        XCTAssertNil(Ink.Surface(on: wash))
        XCTAssertNil(Ink.Surface(on: wash, over: wash))
        let surface = try XCTUnwrap(Ink.Surface(on: wash, over: .white))
        XCTAssertEqual(surface.background, SRGB(red: 0.5, green: 0.5, blue: 0.5))
        XCTAssertEqual(surface.measure(.white), 3.976653, accuracy: 1e-6)
        XCTAssertEqual(surface.measure(wash), 2.61748, accuracy: 0.00001)
        let clear = SRGB(red: 0, green: 0, blue: 1, opacity: 0)
        let recommendation = surface.resolve(clear)
        XCTAssertEqual(recommendation.originalRatio, 1)
        XCTAssertEqual(recommendation.passingForeground, .black)
    }

    func testKeepOrMakeSmallestPassingChange() throws {
        let white = try XCTUnwrap(Ink.Surface(on: .white))
        XCTAssertEqual(white.resolve(gray(118)).foreground, gray(118))
        XCTAssertEqual(white.resolve(gray(119)).foreground, gray(118))
        XCTAssertEqual(white.resolve(.white).foreground, gray(118))
        let mid = try XCTUnwrap(Ink.Surface(on: gray(117)))
        XCTAssertEqual(mid.resolve(gray(240)).foreground, gray(253))
        let wash = SRGB(red: 1, green: 0.8, blue: 0.5, opacity: 0.85)
        let shade = white.resolve(wash)
        XCTAssertEqual(shade.foreground.opacity, wash.opacity)
        XCTAssertGreaterThan(shade.foreground.red, shade.foreground.blue)
        XCTAssertTrue(shade.meetsTarget)
    }

    func testImpossibleAndEndpointOnly() throws {
        let middle = try XCTUnwrap(Ink.Surface(on: gray(119)))
        let inaccessible = middle.resolve(middle.background, using: .init(target: .enhancedText))
        XCTAssertFalse(inaccessible.meetsTarget)
        XCTAssertNil(inaccessible.passingForeground)
        XCTAssertEqual(inaccessible.foreground, .black)
        let black = try XCTUnwrap(Ink.Surface(on: .black))
        XCTAssertEqual(black.resolve(.black, using: .init(target: .ratio(21))).passingForeground, .white)
    }

    func testEveryGrayAgainstMultipleForegrounds() throws {
        for byte in 0...255 {
            let surface = try XCTUnwrap(Ink.Surface(on: gray(byte)))
            let best = max(surface.measure(.black), surface.measure(.white))
            for target in [Ink.Requirement.graphic, .text, .enhancedText] {
                for seed in [gray(byte), gray(120), SRGB(red: 0.2, green: 0.7, blue: 1)] {
                    let result = surface.resolve(seed, using: .init(target: target))
                    XCTAssertEqual(result.ratio, surface.measure(result.foreground))
                    XCTAssertEqual(result.meetsTarget, best >= target.minimumRatio)
                    if surface.measure(seed) >= target.minimumRatio {
                        XCTAssertEqual(result.foreground, seed)
                    }
                }
            }
        }
    }

    func testOKLabReferenceAndPreservation() throws {
        let red = OKLab(SRGB(red: 1, green: 0, blue: 0))
        XCTAssertEqual(red.lightness, 0.627955, accuracy: 0.000001)
        XCTAssertEqual(red.a, 0.224863, accuracy: 0.000001)
        XCTAssertEqual(red.b, 0.125846, accuracy: 0.000001)
        let surface = try XCTUnwrap(Ink.Surface(on: .white))
        let seed = SRGB(red: 0.95, green: 0.41, blue: 0.22)
        let adjusted = surface.resolve(seed)
        let before = OKLab(seed), after = OKLab(adjusted.foreground)
        XCTAssertTrue(adjusted.meetsTarget)
        XCTAssertEqual(atan2(before.b, before.a), atan2(after.b, after.a), accuracy: 0.02)
        let muted = surface.resolve(seed, using: .init(preservation: .init(chroma: 0.4)))
        let lab = OKLab(muted.foreground)
        XCTAssertEqual(hypot(lab.a, lab.b), 0.4 * hypot(before.a, before.b), accuracy: 0.003)
        XCTAssertEqual(surface.resolve(seed, using: .monochrome).foreground, gray(118))
    }

    func testDirectionsAndStrategies() throws {
        let middle = try XCTUnwrap(Ink.Surface(on: gray(117)))
        let dark = middle.resolve(gray(117), using: .init(direction: .preferDarker))
        let light = middle.resolve(gray(117), using: .init(direction: .preferLighter))
        XCTAssertEqual(dark.adjustment, .darker)
        XCTAssertEqual(light.adjustment, .lighter)
        XCTAssertTrue(light.meetsTarget && dark.meetsTarget)

        let white = try XCTUnwrap(Ink.Surface(on: .white))
        let fallback = white.resolve(.white, using: .init(direction: .preferLighter))
        XCTAssertEqual(fallback.adjustment, .darker)
        XCTAssertEqual(white.resolve(gray(90), using: .maximumContrast).foreground, .black)
        let accepted = white.resolve(.white, using: .init(strategy: .custom { _, _, _ in .black }))
        XCTAssertEqual(accepted.adjustment, .custom)
        let rejected = white.resolve(.white, using: .init(strategy: .custom { _, _, _ in .white }))
        XCTAssertEqual(rejected.adjustment, .darker)
        XCTAssertTrue(rejected.meetsTarget)
    }

    func testPreferences() throws {
        let white = try XCTUnwrap(Ink.Surface(on: .white))
        let tint = SRGB(red: 0, green: 0, blue: 0, opacity: 0.6)
        let settings = Ink.Preferences(increasedContrast: true, reducedTransparency: true)
        let adapted = white.resolve(tint, preferences: settings)
        XCTAssertEqual(adapted.target, .enhancedText)
        XCTAssertEqual(adapted.foreground, .black)
        XCTAssertEqual(adapted.adjustment, .opacity)
        let disabled = white.resolve(tint, using: .init(accessibility: .disabled), preferences: settings)
        XCTAssertEqual(disabled.foreground, tint)
        XCTAssertEqual(disabled.target, .text)
        let selective = Ink.Configuration(target: .ratio(5, increased: 6),
                                          accessibility: .init(reducedTransparency: .disabled))
        let result = white.resolve(tint, using: selective, preferences: settings)
        XCTAssertEqual(result.target.minimumRatio, 6)
        XCTAssertEqual(result.adjustment, .opacity)
        XCTAssertTrue(result.opacityChanged)
        XCTAssertGreaterThan(result.foreground.opacity, 0.6)
        XCTAssertLessThan(result.foreground.opacity, 0.63)
        let sufficient = SRGB(red: 0, green: 0, blue: 0, opacity: 0.65)
        let unchanged = white.resolve(sufficient, using: selective, preferences: settings)
        XCTAssertEqual(unchanged.foreground, sufficient)
        XCTAssertFalse(unchanged.opacityChanged)
        XCTAssertTrue(result.meetsTarget)
    }
}
