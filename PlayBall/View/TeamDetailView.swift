//
//  TeamDetailView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import SwiftUI

struct TeamDetailView: View {
    @Binding var team: Team
    let namespace: Namespace.ID
    @Binding var navigationPath: NavigationPath
    
    @State private var coach = Coach.shared
    @State private var showingGameCreation = false
    @State private var showingEditTeam = false
    @State private var showingShareTeam = false
    @State private var showingDeleteConfirmation = false
    @State private var trainingDismissed: Bool
    @Environment(\.dismiss) private var dismiss

    private var isTrainingLinked: Bool {
        UserDefaults.standard.string(forKey: "shareCode_\(team.id.uuidString)") != nil
    }

    init(team: Binding<Team>, namespace: Namespace.ID, navigationPath: Binding<NavigationPath>) {
        self._team = team
        self.namespace = namespace
        self._navigationPath = navigationPath
        self._trainingDismissed = State(initialValue: UserDefaults.standard.bool(forKey: "trainingDismissed_\(team.wrappedValue.id.uuidString)"))
    }
    
    private var theme: TeamTheme {
        if let colors = team.colors {
            return TeamTheme(start: Color(hex: colors.homeHex), end: Color(hex: colors.awayHex))
        }
        return .default
    }
    
    var body: some View {
        ZStack {
            // Background gradient with matched geometry effect
            LinearGradient(
                colors: [theme.start, theme.end],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .matchedGeometryEffect(id: "gradient-\(team.id)", in: namespace)
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 20) {
                    // Team name header — rendered in SwiftUI so foreground color adapts to theme
                    Text(team.name)
                        .font(.largeTitle.bold())
                        .foregroundStyle(theme.contentColor)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 20)
                        .padding(.top, 8)

                    // Games section - prominent with upcoming/past split
                    ImprovedGamesSection(
                        team: $team,
                        showingGameCreation: $showingGameCreation
                    )

                    // Training sessions
                    TrainingSessionsSection(team: team, isDismissed: $trainingDismissed)

                    // Roster section - compact
                    RosterSection(players: team.players)
                }
                .padding(.top, 8)
                .padding(.bottom, 40)
            }
        }
        .navigationTitle("")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                // Team switcher for quick navigation
                if coach.teams.filter({ $0.isActive }).count > 1 {
                    TeamSwitcher(
                        currentTeamID: team.id,
                        teams: coach.teams,
                        onTeamSelected: { newTeamID in
                            // Pop to root and push new team
                            navigationPath.removeLast(navigationPath.count)
                            navigationPath.append(newTeamID)
                        }
                    )
                }
            }
            
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit Team", systemImage: "pencil") {
                        showingEditTeam = true
                    }

                    Button("Share Team", systemImage: "square.and.arrow.up") {
                        showingShareTeam = true
                    }
                    
                    if !isTrainingLinked {
                        Section {
                            Button {
                                trainingDismissed = false
                                UserDefaults.standard.set(false, forKey: "trainingDismissed_\(team.id.uuidString)")
                            } label: {
                                Label("Link Training Sessions", systemImage: "link")
                            }
                        }
                    }

                    Section {
                        Button {
                            team.isActive.toggle()
                            Coach.shared.saveTeamsToJson()
                        } label: {
                            Label(team.isActive ? "Mark as Past Season" : "Mark as Active",
                                  systemImage: team.isActive ? "clock" : "checkmark.circle")
                        }
                    }
                    
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        Label("Delete Team", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.primary)
                }
            }
        }
        .fullScreenCover(isPresented: $showingGameCreation) {
            GameAddView(team: team)
        }
        .fullScreenCover(isPresented: $showingEditTeam) {
            TeamEditView(team: $team)
        }
        .sheet(isPresented: $showingShareTeam) {
            ShareTeamView(team: team)
        }
        .alert("Delete Team?", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                Coach.shared.deleteTeam(team)
                dismiss()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This action cannot be undone.")
        }
        .teamThemed(theme)
    }
}

// MARK: - Training Sessions Placeholder

struct TrainingSessionsSection: View {
    let team: Team
    @Binding var isDismissed: Bool

    var body: some View {
        TrainingSessionsView(team: team, isDismissed: $isDismissed)
    }
}

// MARK: - Improved Games Section

struct ImprovedGamesSection: View {
    @Binding var team: Team
    @Binding var showingGameCreation: Bool
    @State private var showingPastGames = false
    
    private var upcomingGames: [Game] {
        team.games
            .filter { $0.date >= Date() }
            .sorted { $0.date < $1.date }
    }
    
    private var pastGames: [Game] {
        team.games
            .filter { $0.date < Date() }
            .sorted { $0.date > $1.date }
    }
    
    var body: some View {
        GlassCard(
            title: "Games",
            sfSymbol: "calendar",
            buttonSymbol: "plus.circle.fill",
            onButtonTap: { showingGameCreation = true }
        ) {
            VStack(spacing: 12) {
                // Upcoming games - always visible
                if upcomingGames.isEmpty {
                    Text("No upcoming games")
                        .font(.subheadline)
                        .foregroundStyle(.primary.opacity(0.6))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.vertical, 8)
                } else {
                    ForEach(upcomingGames) { game in
                        NavigationLink {
                            if let index = team.games.firstIndex(where: { $0.id == game.id }) {
                                GameDayViewWrapperRedesigned(gameID: game.id, team: $team)
                            }
                        } label: {
                            GameRowCard(game: game, isPast: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                // Past games - collapsible
                if !pastGames.isEmpty {
                    Button {
                        withAnimation {
                            showingPastGames.toggle()
                        }
                    } label: {
                        HStack {
                            Text("Past Games (\(pastGames.count))")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary.opacity(0.7))

                            Spacer()

                            Image(systemName: showingPastGames ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary.opacity(0.5))
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    
                    if showingPastGames {
                        ForEach(pastGames) { game in
                            NavigationLink {
                                if let index = team.games.firstIndex(where: { $0.id == game.id }) {
                                    GameDayViewWrapperRedesigned(gameID: game.id, team: $team)
                                }
                            } label: {
                                GameRowCard(game: game, isPast: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Game Row Card

struct GameRowCard: View {
    let game: Game
    let isPast: Bool
    
    private var dateComponents: (month: String, day: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        let month = formatter.string(from: game.date).uppercased()
        
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "d"
        let day = dayFormatter.string(from: game.date)
        
        return (month, day)
    }
    
    private var timeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: game.date)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Date badge
            VStack(spacing: 2) {
                Text(dateComponents.month)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.primary.opacity(0.6))
                
                Text(dateComponents.day)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
            }
            .frame(width: 50)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.primary.opacity(0.08))
            )
            
            // Game info
            VStack(alignment: .leading, spacing: 4) {
                Text(game.name)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                
                HStack(spacing: 6) {
                    if isPast {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        Text("Completed")
                            .font(.caption)
                            .foregroundStyle(.primary.opacity(0.6))
                    } else {
                        Image(systemName: "clock")
                            .font(.caption)
                        Text(timeString)
                            .font(.caption)
                    }
                }
                .foregroundStyle(.primary.opacity(0.6))
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary.opacity(0.3))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.primary.opacity(isPast ? 0.04 : 0.08))
        )
        .opacity(isPast ? 0.7 : 1.0)
    }
}

#Preview {
    @Previewable @Namespace var namespace
    @Previewable @State var mockTeam = Team(
        name: "Eagles U10",
        players: [
            Player(name: "Alice", tintHex: "#FF0000"),
            Player(name: "Bob", tintHex: "#00FF00"),
            Player(name: "Charlie", tintHex: "#0000FF")
        ],
        games: [
            Game(name: "Game 1", date: Date().addingTimeInterval(86400 * 7), availablePlayers: []),
            Game(name: "Game 2", date: Date().addingTimeInterval(86400 * 14), availablePlayers: [])
        ],
        colors: Team.TeamColors(homeHex: "#40A02B", awayHex: "#8839EF"),
        mascotEmoji: "🦅",
        isActive: true
    )
    @Previewable @State var path = NavigationPath()
    
    return NavigationStack {
        TeamDetailView(team: $mockTeam, namespace: namespace, navigationPath: $path)
    }
}
