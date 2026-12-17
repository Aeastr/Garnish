// Copyright © 2026 Aether. All rights reserved.
// Licensed under the MIT License.

@testable import Ink
import XCTest

final class OKLCHTests: XCTestCase {
    private let refined = Ink.Configuration(preservation: .experimentalOKLCH)

    func testRoundedColourIdentity() throws {
        let channels = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0]
        let seeds = channels.flatMap { r in
            channels.flatMap { g in channels.map { Ink.SRGB(red: r, green: g, blue: $0) } }
        }
        var improvements = 0
        for background in [Ink.SRGB.white, .black] {
            let surface = try XCTUnwrap(Ink.Surface(on: background))
            for seed in seeds {
                let standard = surface.resolve(seed)
                let result = surface.resolve(seed, using: refined)
                XCTAssertTrue(result.meetsTarget)
                XCTAssertEqual(result.ratio, surface.measure(result.foreground))
                XCTAssertEqual(result.adjustment, standard.adjustment)
                if standard.foreground == result.foreground { continue }
                XCTAssertLessThan(standard.originalRatio ?? 21, 4.5)
                let original = OKLab(seed)
                let before = OKLab(standard.foreground)
                let after = OKLab(result.foreground)
                func hueError(_ lab: OKLab) -> Double {
                    let delta = atan2(lab.b, lab.a) - atan2(original.b, original.a)
                    return abs(atan2(sin(delta), cos(delta)))
                }
                let chroma = hypot(original.a, original.b)
                XCTAssertLessThan(hueError(after), hueError(before))
                XCTAssertLessThanOrEqual(abs(chroma - hypot(after.a, after.b)), abs(chroma - hypot(before.a, before.b)))
                XCTAssertLessThanOrEqual(original.squaredDistance(to: after), original.squaredDistance(to: before))
                improvements += 1
            }
        }
        print("Improved", improvements)
        XCTAssertGreaterThan(improvements, 0)
    }

    func testNeutralOpacityAndFallback() throws {
        let white = try XCTUnwrap(Ink.Surface(on: .white))
        XCTAssertEqual(white.resolve(.white, using: refined), white.resolve(.white))
        let tint = Ink.SRGB(red: 1, green: 0.5, blue: 0.3, opacity: 0.9)
        let result = white.resolve(tint, using: refined)
        XCTAssertTrue(result.meetsTarget)
        XCTAssertEqual(result.foreground.opacity, tint.opacity)
        let middle = try XCTUnwrap(Ink.Surface(on: .init(red: 0.5, green: 0.5, blue: 0.5)))
        var impossible = refined
        impossible.target = .ratio(21)
        XCTAssertEqual(middle.resolve(tint, using: impossible).adjustment, .fallback)
    }
}
