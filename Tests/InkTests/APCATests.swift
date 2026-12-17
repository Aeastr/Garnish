//
//  APCATests.swift
//  Ink
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import Ink
import SwiftUI
import XCTest

final class APCATests: XCTestCase {
    typealias APCA = Ink.Experimental.APCA

    private func rgb(_ hex: Int) -> Ink.SRGB {
        .init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255, blue: Double(hex & 255) / 255)
    }

    func testSignedReferenceValues() throws {
        // https://github.com/Myndex/apca-w3/blob/master/test/test.html
        struct Reference {
            let dark: Int
            let light: Int
            let forward: Double
            let reverse: Double
        }
        let pairs = [
            Reference(dark: 0x888888, light: 0xffffff, forward: 63.056469930209424, reverse: -68.54146436644962),
            Reference(dark: 0x000000, light: 0xaaaaaa, forward: 58.146262578561334, reverse: -56.24113336839742),
            Reference(dark: 0x112233, light: 0xddeeff, forward: 91.66830811481631, reverse: -93.06770049484275),
            Reference(dark: 0x112233, light: 0x444444, forward: 8.32326136957393, reverse: -7.526878460278154)
        ]
        for pair in pairs {
            let dark = try XCTUnwrap(Ink.Surface(on: rgb(pair.dark)))
            let light = try XCTUnwrap(Ink.Surface(on: rgb(pair.light)))
            XCTAssertEqual(APCA.measure(rgb(pair.dark), on: light), pair.forward, accuracy: 1e-9)
            XCTAssertEqual(APCA.measure(rgb(pair.light), on: dark), pair.reverse, accuracy: 1e-9)
            XCTAssertEqual(APCA.measure(rgb(pair.light), on: light), 0)
        }
        let white = try XCTUnwrap(Ink.Surface(on: .white))
        XCTAssertEqual(APCA.measure(rgb(0xfefefe), on: white), 0)
    }

    func testBadgeOptInAndFallback() throws {
        let blue = rgb(0x3375fb).color
        let environment = EnvironmentValues()
        let ink = Ink(on: blue)
        let apca = ink.experimentalAPCA(minimumLc: 60)
        let result = try XCTUnwrap(apca.result(in: environment))
        XCTAssertEqual(ink.result(in: environment)?.foreground, .black)
        XCTAssertEqual(result.passingForeground, .white)
        XCTAssertEqual(result.lc, -73.3387, accuracy: 0.0001)
        XCTAssertEqual(result.ratio, 4.13525, accuracy: 0.0001)
        XCTAssertEqual(result.color, apca.resolve(in: environment))
        XCTAssertEqual(result.lc, APCA.measure(.white, against: blue))
        let fallback = try XCTUnwrap(Ink(.white, on: blue).experimentalAPCA(minimumLc: 75).result(in: environment))
        XCTAssertEqual(fallback.adjustment, .fallback)
        XCTAssertEqual(fallback.foreground, .white)
        XCTAssertEqual(fallback.originalLc, result.lc)
        XCTAssertFalse(fallback.meetsTarget)
        XCTAssertNil(fallback.passingColor)
    }

    func testInvalidAndIncreasedTargets() throws {
        let surface = try XCTUnwrap(Ink.Surface(on: rgb(0x3375fb)))
        for value in [0, -1, Double.infinity, .nan] {
            XCTAssertNil(APCA.resolve(on: surface, minimumLc: value).passingForeground)
            XCTAssertNil(APCA.resolve(on: surface, minimumLc: 60, increased: value).passingForeground)
        }
        XCTAssertNil(APCA.resolve(on: surface, minimumLc: 60, increased: 59).passingForeground)
        let prefs = Ink.Preferences(increasedContrast: true)
        let increased = APCA.resolve(on: surface, minimumLc: 60, increased: 75, preferences: prefs)
        XCTAssertEqual(increased.minimumLc, 75)
        XCTAssertFalse(increased.meetsTarget)
        XCTAssertTrue(APCA.resolve(on: surface, minimumLc: 60, preferences: prefs).meetsTarget)
        let fixed = APCA.resolve(on: surface, minimumLc: 60, increased: 75,
                                 using: .init(accessibility: .disabled), preferences: prefs)
        XCTAssertEqual(fixed.minimumLc, 60)
        XCTAssertTrue(fixed.meetsTarget)
    }

    func testCanvasAndOpacity() throws {
        let wash = Color.black.opacity(0.5)
        XCTAssertNil(APCA.measure(.white, against: wash))
        XCTAssertNil(Ink(on: wash).experimentalAPCA(minimumLc: 60).result(in: .init()))
        let layered = try XCTUnwrap(APCA.measure(wash, against: wash, over: .white))
        let flat = try XCTUnwrap(APCA.measure(Color(.sRGB, white: 0.25), against: Color(.sRGB, white: 0.5)))
        XCTAssertEqual(layered, flat, accuracy: 0.0001)
        let white = try XCTUnwrap(Ink.Surface(on: .white))
        let seed = Ink.SRGB(red: 0, green: 0, blue: 0, opacity: 0.3)
        let adjusted = APCA.resolve(seed, on: white, minimumLc: 60)
        XCTAssertTrue(adjusted.opacityChanged && adjusted.meetsTarget)
        XCTAssertLessThan(adjusted.foreground.opacity, 1)
        let opaque = APCA.resolve(seed, on: white, minimumLc: 60, preferences: .init(reducedTransparency: true))
        XCTAssertEqual(opaque.foreground, .black)
    }

    func testEnvironmentAndStrategies() throws {
        var environment = EnvironmentValues()
        let style = Ink(of: .white).experimentalAPCA(minimumLc: 60)
        let standard = try XCTUnwrap(style.result(in: environment))
        XCTAssertEqual(standard.originalLc, 0)
        environment.inkConfiguration = .strongNeutrals
        let strong = try XCTUnwrap(style.result(in: environment))
        XCTAssertGreaterThan(strong.lc, standard.lc)
        environment.inkConfiguration = .maximumContrast
        XCTAssertEqual(style.result(in: environment)?.foreground, .black)
        environment.inkConfiguration = .init(target: .ratio(21), strategy: .custom { _, _, _ in
            XCTFail("Ratio strategies cannot evaluate Lc")
            return .black
        })
        XCTAssertEqual(style.result(in: environment), standard)
    }

    func testEveryGrayWithMultipleTargets() throws {
        for byte in 0...255 {
            let surface = try XCTUnwrap(Ink.Surface(on: rgb(byte * 0x010101)))
            let best = max(abs(APCA.measure(.black, on: surface)), abs(APCA.measure(.white, on: surface)))
            for goal in [45.0, 60, 75, 90] {
                for seed in [surface.background, rgb(0x32aafa), .white] {
                    let result = APCA.resolve(seed, on: surface, minimumLc: goal)
                    XCTAssertEqual(result.meetsTarget, best >= goal)
                    XCTAssertEqual(result.lc, APCA.measure(result.foreground, on: surface))
                    XCTAssertEqual(result.ratio, surface.measure(result.foreground))
                    if abs(APCA.measure(seed, on: surface)) >= goal {
                        XCTAssertEqual(result.foreground, seed)
                    }
                    if !result.meetsTarget { XCTAssertEqual(abs(result.lc), best) }
                }
            }
        }
    }
}
