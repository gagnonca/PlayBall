//
//  ThemeEnvironment.swift
//  PlayBall
//
//  Created by Corey Gagnon on 9/14/25.
//

import SwiftUI

struct TeamTheme: Equatable {
    var start: Color
    var end: Color
}

extension TeamTheme {
    static let `default` = TeamTheme(
        start: .green,
        end: .pink
    )

    /// Light vs dark based on averaged WCAG luminance of the gradient endpoints.
    /// Threshold 0.35 keeps the default green→pink theme as dark (white text).
    var colorScheme: ColorScheme {
        let avg = (start.luminance + end.luminance) / 2
        return avg > 0.35 ? .light : .dark
    }

    /// Appropriate foreground color for text drawn on this gradient.
    var contentColor: Color {
        colorScheme == .light ? .black : .white
    }
}

extension View {
    /// Sets the team theme environment key **and** the preferred color scheme
    /// so all semantic colors (.primary, .secondary) adapt automatically.
    func teamThemed(_ theme: TeamTheme) -> some View {
        let cs = theme.colorScheme
        return self
            .environment(\.teamTheme, theme)
            .environment(\.colorScheme, cs)   // SwiftUI semantic colors (Color.primary etc.)
            .preferredColorScheme(cs)          // UIKit trait collection (nav bar title, system UI)
            .toolbarColorScheme(cs, for: .navigationBar) // belt-and-suspenders for nav bar
    }
}

private struct TeamThemeKey: EnvironmentKey {
    static let defaultValue: TeamTheme = .default
}

extension EnvironmentValues {
    var teamTheme: TeamTheme {
        get { self[TeamThemeKey.self] }
        set { self[TeamThemeKey.self] = newValue }
    }
}
