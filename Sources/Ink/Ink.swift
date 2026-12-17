//
//  Ink.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import SwiftUI

/// A foreground that resolves in the environment where it is drawn.
public struct Ink: ShapeStyle, Sendable {
    private enum Source: Sendable {
        case automatic, shade, preferred(Color)
    }

    private var source: Source
    private let background: Color
    private let canvas: Color?
    private let configuration: Configuration?
    private let target: Requirement?
    private var policy: Accessibility?
    private var preservationOverride: Preservation?
    private var directionOverride: Direction?

    /// With no preferred colour, chooses the stronger of black and white.
    public init(
        _ preferred: Color? = nil,
        on background: Color,
        for target: Requirement? = nil,
        using configuration: Configuration? = nil,
        over canvas: Color? = nil
    ) {
        self.source = preferred.map(Source.preferred) ?? .automatic
        self.background = background
        self.canvas = canvas
        self.configuration = configuration
        self.target = target
    }

    /// Adapts the visible background itself, after compositing over the canvas.
    public init(
        of background: Color,
        for target: Requirement? = nil,
        using configuration: Configuration? = nil,
        over canvas: Color? = nil
    ) {
        self.init(on: background, for: target, using: configuration, over: canvas)
        source = .shade
    }

    public func accessibility(_ value: Accessibility) -> Self {
        var copy = self
        copy.policy = value
        return copy
    }

    public func preservation(_ value: Preservation) -> Self {
        var copy = self
        copy.preservationOverride = value
        return copy
    }

    public func direction(_ value: Direction) -> Self {
        var copy = self
        copy.directionOverride = value
        return copy
    }

    /// Inspects the same decision as ShapeStyle. Unknown backgrounds produce no measurement.
    public func result(in environment: EnvironmentValues) -> Result? {
        guard let inputs = inputs(in: environment) else { return nil }
        return inputs.surface.resolve(inputs.seed, using: inputs.settings, preferences: Preferences(in: environment))
    }

    struct Inputs {
        let surface: Surface
        let seed: SRGB?
        let settings: Configuration
    }

    func inputs(in environment: EnvironmentValues) -> Inputs? {
        guard let surface = Surface(background, over: canvas, in: environment) else { return nil }
        let seed: SRGB?
        switch source {
        case .automatic: seed = nil
        case .shade: seed = surface.background
        case .preferred(let color): seed = SRGB(color, in: environment)
        }
        var settings = configuration ?? environment.inkConfiguration
        if let target { settings.target = target }
        if let preservationOverride { settings.preservation = preservationOverride }
        if let directionOverride { settings.direction = directionOverride }
        settings.accessibility = policy ?? configuration?.accessibility ?? environment.inkAccessibility
        return Inputs(surface: surface, seed: seed, settings: settings)
    }

    /// Falls back to the system primary colour when the background has no known backing.
    public func resolve(in environment: EnvironmentValues) -> Color {
        result(in: environment)?.color ?? .primary
    }

    /// Supply the view's environment for dynamic colours and system settings.
    public static func resolve(
        _ preferred: Color? = nil,
        against background: Color,
        for target: Requirement? = nil,
        using configuration: Configuration? = nil,
        over canvas: Color? = nil,
        in environment: EnvironmentValues = .init()
    ) -> Result? {
        Self(preferred, on: background, for: target, using: configuration, over: canvas).result(in: environment)
    }

    /// Actual contrast before any adaptation. The first colour is the foreground.
    public static func measure(
        _ foreground: Color,
        against background: Color,
        over canvas: Color? = nil,
        in environment: EnvironmentValues = .init()
    ) -> Double? {
        Surface(background, over: canvas, in: environment)?.measure(SRGB(foreground, in: environment))
    }
}

public extension Ink.SRGB {
    init(_ color: Color, in environment: EnvironmentValues) {
        let value = color.resolve(in: environment)
        self.init(red: Double(value.red), green: Double(value.green), blue: Double(value.blue),
                  opacity: Double(value.opacity))
    }

    var color: Color { Color(.sRGB, red: red, green: green, blue: blue, opacity: opacity) }
}

public extension Ink.Result {
    var color: Color { foreground.color }
    var passingColor: Color? { passingForeground?.color }
}

extension Ink.Surface {
    init?(_ color: Color, over canvas: Color?, in environment: EnvironmentValues) {
        self.init(on: Ink.SRGB(color, in: environment), over: canvas.map { Ink.SRGB($0, in: environment) })
    }
}
