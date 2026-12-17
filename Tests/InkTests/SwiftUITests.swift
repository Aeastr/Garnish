//
//  SwiftUITests.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import XCTest
import SwiftUI
import Ink

private extension ShapeStyle where Self == Color {
    static var ink: Color { .indigo }
}

private extension Ink.Configuration {
    static let eventTitle = Self(target: .ratio(6), preservation: .high)
}

final class SwiftUITests: XCTestCase {
    @MainActor func testAppDefinedInkAndPublicAPI() {
        _ = VStack {
            Text("Original").foregroundStyle(.ink)
            Text("Event").foregroundStyle(Ink(.ink, on: .white, using: .eventTitle))
            Text("Date").foregroundStyle(Ink(of: .ink).accessibility(.disabled).preservation(.high))
            Circle().fill(Ink(on: .ink, for: .graphic))
        }
        .inkAccessibility(.automatic)
        .inkConfiguration(.eventTitle)
    }

    func testEnvironmentAndOverrides() throws {
        var environment = EnvironmentValues()
        environment.inkConfiguration = .eventTitle
        environment.inkAccessibility = .disabled
        let style = Ink(.orange, on: .white)
        XCTAssertEqual(style.result(in: environment)?.target, .ratio(6))
        XCTAssertEqual(Ink(on: .white, for: .graphic).result(in: environment)?.target, .graphic)
        XCTAssertEqual(Ink.resolve(.orange, against: .white, in: environment), style.result(in: environment))
        let fixed = Ink(.orange, on: .white, using: .maximumContrast)
        XCTAssertEqual(fixed.result(in: environment)?.foreground, .black)
        let result = try XCTUnwrap(style.result(in: environment))
        let measured = try XCTUnwrap(Ink.measure(style.resolve(in: environment), against: .white, in: environment))
        XCTAssertTrue(result.target.isMet(by: measured))
        XCTAssertEqual(result.ratio, measured, accuracy: 0.00001)
    }

    func testStyleTracksAppearanceAndCanvas() throws {
        var environment = EnvironmentValues()
        let style = Ink(on: .primary, over: .white)
        environment.colorScheme = .light
        XCTAssertEqual(style.result(in: environment)?.foreground, .white)
        environment.colorScheme = .dark
        XCTAssertEqual(style.result(in: environment)?.foreground, .black)
        XCTAssertNil(Ink(on: .clear).result(in: environment))
        XCTAssertNil(Ink.measure(.white, against: .clear))
        let shade = try XCTUnwrap(Ink(of: .black.opacity(0.5), over: .white).result(in: environment))
        XCTAssertEqual(shade.originalRatio, 1)
        XCTAssertTrue(shade.meetsTarget)
        XCTAssertEqual(Ink(of: .orange).result(in: environment), Ink(.orange, on: .orange).result(in: environment))
    }

    func testExperimentalWeightRespectsRangeAndContrast() throws {
        let failed = try XCTUnwrap(Ink.Experimental.fontWeight(
            for: .body, foreground: .white, background: .white, preferred: .light, range: .light ... .medium))
        XCTAssertEqual(failed.weight, .medium)
        XCTAssertEqual(failed.reason, .belowThreshold)
        XCTAssertFalse(failed.meetsTarget)
        var environment = EnvironmentValues()
        environment.legibilityWeight = .bold
        let bold = Ink.Experimental.fontWeight(for: .body, foreground: .black, background: .white, in: environment)
        XCTAssertEqual(bold?.weight, .semibold)
        environment.inkAccessibility = .disabled
        let normal = Ink.Experimental.fontWeight(for: .body, foreground: .black, background: .white, in: environment)
        XCTAssertEqual(normal?.weight, .regular)
    }

    func testRenderedRecommendationsAcrossSurfaces() throws {
        let environment = EnvironmentValues()
        for byte in 0...255 {
            let surface = Color(.sRGB, white: Double(byte) / 255)
            for seed in [Color.orange, .pink, .blue.opacity(0.5)] {
                let style = Ink(seed, on: surface)
                let result = try XCTUnwrap(style.result(in: environment))
                let rendered = style.resolve(in: environment)
                let ratio = try XCTUnwrap(Ink.measure(rendered, against: surface, in: environment))
                XCTAssertTrue(result.meetsTarget)
                XCTAssertGreaterThanOrEqual(ratio, 4.5)
                XCTAssertEqual(result.ratio, ratio, accuracy: 0.00002)
            }
        }
    }

    func testExperimentalSmallTextAndDynamicType() throws {
        var environment = EnvironmentValues()
        environment.dynamicTypeSize = .medium
        let small = Ink.Experimental.fontWeight(
            for: .caption, foreground: .black, background: .white, preferred: .light, in: environment)
        XCTAssertEqual(small?.reason, .smallText)
        XCTAssertEqual(small?.weight, .regular)
        environment.dynamicTypeSize = .accessibility2
        let larger = Ink.Experimental.fontWeight(
            for: .caption, foreground: .black, background: .white, preferred: .light, in: environment)
        XCTAssertEqual(larger?.weight, .light)
        let close = Ink.Experimental.fontWeight(
            for: .body, foreground: Color(.sRGB, white: 0.46), background: .white, preferred: .thin, in: environment)
        XCTAssertEqual(close?.reason, .nearThreshold)
        XCTAssertEqual(close?.weight, .regular)
        XCTAssertEqual(close?.meetsTarget, true)
    }
}
