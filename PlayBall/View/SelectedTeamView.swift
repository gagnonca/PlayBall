//
//  SelectedTeamView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/27/25.
//

import SwiftUI

struct SelectedTeamView: View {
    @Binding var team: Team
    @State private var showingGameCreation = false

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 16) {
                GamesSection(
                    games: team.games,
                    availableHeight: proxy.size.height,
                    addNewGame: {
                        showingGameCreation = true
                    },
                    destination: { game in
                        AnyView(
                            GameDayViewWrapperRedesigned(gameID: game.id, team: $team)
                        )
                    }
                )
                RosterSection(players: team.players)
            }
            .padding(.top, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        }
        .fullScreenCover(isPresented: $showingGameCreation) {
            GameAddView(team: team)
        }
    }
}

struct GamesSection: View {
    var games: [Game]
    var availableHeight: CGFloat
    
    private var sortedGames: [Game] {
        games.sorted { $0.date < $1.date }
    }
    
    var addNewGame: () -> Void
    var destination: (Game) -> AnyView

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // Measure a single row height; provide a sensible default fallback
    @State private var rowHeight: CGFloat = 44

    // Derive the target max visible rows from the available height and dynamic type.
    // We aim to use roughly 40% of the available height for the games list, then convert to rows.
    private var maxVisibleRows: CGFloat {
        let targetHeight = availableHeight * 0.40
        let rows = max(targetHeight / max(rowHeight, 1), 1)
        return rows + 0.5
    }

    private var computedMaxHeight: CGFloat? {
        if sortedGames.isEmpty { return rowHeight } // compact empty state
        let visibleRows = min(CGFloat(sortedGames.count), maxVisibleRows)
        return visibleRows * rowHeight
    }

    var body: some View {
        GlassCard(
            title: "Games",
            sfSymbol: "calendar",
            buttonSymbol: "plus.circle.fill",
            onButtonTap: addNewGame
        ) {
            ScrollView {
                VStack(spacing: 0) {
                    if sortedGames.isEmpty {
                        Text("No games yet.")
                            .padding(.vertical, 8)
                    } else {
                        ForEach(sortedGames) { game in
                            NavigationLink {
                                destination(game)
                            } label: {
                                GameRow(game: game)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .frame(maxHeight: computedMaxHeight)
        }
    }
}

struct RosterSection: View {
    var players: [Player]

    var body: some View {
        GlassCard(
            title: "Roster",
            sfSymbol: "person.3.fill"
        ) {
            VStack() {     
                if players.isEmpty {
                    Text("No players yet.")
                        .foregroundStyle(.primary.opacity(0.7))
                } else {
                    FlowLayout(items: players.sortedByName, spacing: 8) { player in
                        PlayerPill(name: player.name, tint: player.tint)
                    }
                }
            }
        }
    }
}

#Preview ("GameSection") {
    GamesSection(
        games: [
            Game(name: "Game 1", date: Date(), availablePlayers: []),
            Game(name: "Game 2", date: Date(), availablePlayers: [])
        ],
        availableHeight: 600,
        addNewGame: {},
        destination: { _ in AnyView(EmptyView()) }
    )
    
    GamesSection(
        games: [],
        availableHeight: 600,
        addNewGame: {},
        destination: { _ in AnyView(EmptyView()) }
    )
}

#Preview ("RosterSection") {
    RosterSection(players: Coach.previewCoach.teams.first!.players)
    RosterSection(players:[])
}

#Preview ("SelectedTeamView") {
    @Previewable @State var mockTeam = Coach.previewCoach.teams.first!

    return ZStack {
        LinearGradient(
            colors: [
                Color(red: 64/255, green: 160/255, blue: 43/255),
                Color(red: 136/255, green: 57/255, blue: 239/255)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()

        SelectedTeamView(team: $mockTeam)
    }
}

