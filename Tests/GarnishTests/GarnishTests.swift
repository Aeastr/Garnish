//
//  GarnishTests.swift
//  Garnish
//
//  Created by Garnish Contributors, 2025.
//
//  Copyright © 2025 Garnish Contributors. All rights reserved.
//  Licensed under the MIT License.
//

import SwiftUI
import Testing
import Garnish

@Test func contrastRatioForBlackAndWhite() throws {
    let ratio = try #require(GarnishMath.contrastRatio(between: .black, and: .white))
    #expect(abs(ratio - 21) < 0.001)
    #expect(GarnishMath.contrastRatio(between: .black, and: .black) == 1)
}

@Test func contrastThresholdsIncludeTheirLowerBounds() {
    #expect(!GarnishMath.meetsWCAGAA(4.499))
    #expect(GarnishMath.meetsWCAGAA(4.5))
    #expect(!GarnishMath.meetsWCAGAAA(6.999))
    #expect(GarnishMath.meetsWCAGAAA(7))
}

@Test func contrastingShadeMeetsTargetOnLightAndDarkBackgrounds() throws {
    for background in [Color.white, Color.black] {
        let shade = try #require(Garnish.contrastingShade(of: background, targetRatio: 4.5))
        let ratio = try #require(GarnishMath.contrastRatio(between: shade, and: background))
        #expect(ratio >= 4.5)
    }
}
