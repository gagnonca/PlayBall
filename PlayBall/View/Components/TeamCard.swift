//
//  TeamCard.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import SwiftUI

struct TeamCard: View {
    let team: Team
    let namespace: Namespace.ID
    
    private var theme: TeamTheme {
        if let colors = team.colors {
            return TeamTheme(start: Color(hex: colors.homeHex), end: Color(hex: colors.awayHex))
        }
        return .default
    }
    
    private var isCloudSynced: Bool { team.shareCode != nil }

    private var nextGame: Game? {
        team.games
            .filter { $0.date >= Date() }
            .sorted { $0.date < $1.date }
            .first
    }
    
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [theme.start, theme.end],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .matchedGeometryEffect(id: "gradient-\(team.id)", in: namespace)

            // Watermark mascot
            HStack {
                Spacer()
                VStack {
                    Spacer()
                    TeamMascotView(teamID: team.id, emoji: team.mascotEmoji, size: 120)
                        .opacity(0.5)
                }
            }
            .padding(10)

            // Content
            VStack(alignment: .leading, spacing: 12) {
                HStack {
//                    TeamMascotView(teamID: team.id, emoji: team.mascotEmoji, size: 48, teamColors: team.colors)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack{
                            Text(team.name)
                                .font(.title2.bold())
                                .foregroundStyle(.primary)
                                .matchedGeometryEffect(id: "title-\(team.id)", in: namespace)
                            
                            Spacer()

//                            Image(systemName: isCloudSynced ? "icloud.fill" : "iphone")
//                                .font(.caption)
//                                .foregroundStyle(.primary.opacity(0.6))
                        }

                        Text(seasonLabel)
                            .font(.subheadline)
                            .foregroundStyle(.primary.opacity(0.9))
                    }
                }

                Spacer()

                VStack(alignment: .leading, spacing: 8) {
                    if let next = nextGame {
                        HStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .font(.caption)
                            Text("Next: \(next.date, format: .dateTime.month().day().hour().minute())")
                                .font(.subheadline.weight(.medium))
                        }
                        .foregroundStyle(.primary.opacity(0.95))
                    }

                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.caption)
                        Text("\(team.games.count) game\(team.games.count == 1 ? "" : "s") scheduled")
                            .font(.subheadline)
                    }
                    .foregroundStyle(.primary.opacity(0.8))
                }
            }
            .padding(20)
        }
        .teamThemed(theme)
        .frame(height: 180)
        .clipShape(RoundedRectangle(cornerRadius: 24))
        .shadow(color: .black.opacity(0.2), radius: 10, y: 5)
    }
    
    private var seasonLabel: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy"
        
        if let mostRecentGameDate = team.games.map(\.date).max() {
            let year = formatter.string(from: mostRecentGameDate)
            return "Season \(year)"
        }
        
        return "New Team"
    }
}

#Preview {
    @Previewable @Namespace var namespace
    
    let mockTeam = Team(
        name: "Eagles U10",
        players: [],
        games: [
            Game(name: "Game 1", date: Date().addingTimeInterval(86400 * 7), availablePlayers: []),
            Game(name: "Game 2", date: Date().addingTimeInterval(86400 * 14), availablePlayers: [])
        ],
        colors: Team.TeamColors(homeHex: "#40A02B", awayHex: "#8839EF"),
        mascotEmoji: "🦅",
        isActive: true
    )
    
    return TeamCard(team: mockTeam, namespace: namespace)
        .padding()
}
