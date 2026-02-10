//
//  GameDayViewWrapperRedesigned.swift
//  PlayBall
//
//  Wrapper to connect redesigned view to existing navigation
//

import SwiftUI

struct GameDayViewWrapperRedesigned: View {
    let gameID: UUID
    @Binding var team: Team

    private var theme: TeamTheme {
        if let colors = team.colors {
            return TeamTheme(start: Color(hex: colors.homeHex), end: Color(hex: colors.awayHex))
        }
        return .default
    }

    var body: some View {
        if let index = team.games.firstIndex(where: { $0.id == gameID }) {
            GameDayViewRedesigned(game: $team.games[index], team: team)
                .environment(\.teamTheme, theme)
        } else {
            Text("Game not found or deleted.")
                .foregroundStyle(.secondary)
        }
    }
}
