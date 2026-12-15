//
//  Environment.swift
//  Ink
//
//  Created by Aether, 2026.
//
//  Copyright © 2026 Aether. All rights reserved.
//  Licensed under the MIT License.
//

import SwiftUI

public extension Ink.Preferences {
    init(in environment: EnvironmentValues) {
        self.init(increasedContrast: environment.colorSchemeContrast == .increased,
                  reducedTransparency: environment.accessibilityReduceTransparency,
                  boldText: environment.legibilityWeight == .bold)
    }
}

private enum ConfigurationKey: EnvironmentKey {
    static let defaultValue = Ink.Configuration.preserveColor
}

private enum AccessibilityKey: EnvironmentKey {
    static let defaultValue: Ink.Accessibility? = nil
}

public extension EnvironmentValues {
    var inkConfiguration: Ink.Configuration {
        get { self[ConfigurationKey.self] }
        set { self[ConfigurationKey.self] = newValue }
    }

    var inkAccessibility: Ink.Accessibility {
        get { self[AccessibilityKey.self] ?? inkConfiguration.accessibility ?? .automatic }
        set { self[AccessibilityKey.self] = newValue }
    }
}

public extension View {
    /// Sets the default Ink preset for this subtree.
    func inkConfiguration(_ value: Ink.Configuration) -> some View {
        environment(\.inkConfiguration, value)
    }

    /// Overrides Ink's response to accessibility preferences for this subtree.
    func inkAccessibility(_ value: Ink.Accessibility) -> some View {
        environment(\.inkAccessibility, value)
    }
}
