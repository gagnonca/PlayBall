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
    @State private var selectedTeamID: UUID
    @State private var showingGameCreation = false
    @State private var showingEditTeam = false
    @State private var showingShareTeam = false
    @State private var showingDeleteConfirmation = false
    @Environment(\.dismiss) private var dismiss

    init(team: Binding<Team>, namespace: Namespace.ID, navigationPath: Binding<NavigationPath>) {
        self._team = team
        self.namespace = namespace
        self._navigationPath = navigationPath
        self._selectedTeamID = State(initialValue: team.wrappedValue.id)
    }

    // MARK: - Derived state

    private var activeTeams: [Team] {
        coach.teams.filter { $0.isActive }
    }

    private var selectedTeam: Team {
        coach.teams.first { $0.id == selectedTeamID } ?? team
    }

    private var selectedTeamBinding: Binding<Team> {
        Binding(
            get: { self.coach.teams.first { $0.id == self.selectedTeamID } ?? self.team },
            set: { updated in
                if let idx = self.coach.teams.firstIndex(where: { $0.id == self.selectedTeamID }) {
                    self.coach.teams[idx] = updated
                }
            }
        )
    }

    // UserDefaults-backed so it automatically reflects the correct value per team
    private var trainingDismissedBinding: Binding<Bool> {
        Binding(
            get: { UserDefaults.standard.bool(forKey: "trainingDismissed_\(self.selectedTeamID.uuidString)") },
            set: { UserDefaults.standard.set($0, forKey: "trainingDismissed_\(self.selectedTeamID.uuidString)") }
        )
    }

    private var isTrainingLinked: Bool {
        UserDefaults.standard.string(forKey: "shareCode_\(selectedTeamID.uuidString)") != nil
    }

    private func theme(for t: Team) -> TeamTheme {
        if let colors = t.colors {
            return TeamTheme(start: Color(hex: colors.homeHex), end: Color(hex: colors.awayHex))
        }
        return .default
    }

    private var selectedTheme: TeamTheme { theme(for: selectedTeam) }

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                heroSection

                // Rebuild entirely when team switches — resets all child state correctly
                VStack(spacing: 20) {
                    ImprovedGamesSection(
                        team: selectedTeamBinding,
                        showingGameCreation: $showingGameCreation
                    )
                    TrainingSessionsSection(
                        team: selectedTeam,
                        isDismissed: trainingDismissedBinding
                    )
                    RosterSection(players: selectedTeam.players)
                }
                .id(selectedTeamID)
                .animation(.easeInOut(duration: 0.2), value: selectedTeamID)
            }
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(selectedTeam.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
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
                                trainingDismissedBinding.wrappedValue = false
                            } label: {
                                Label("Link Training Sessions", systemImage: "link")
                            }
                        }
                    }

                    Section {
                        Button {
                            selectedTeamBinding.wrappedValue.isActive.toggle()
                            Coach.shared.saveTeamsToJson()
                        } label: {
                            Label(
                                selectedTeam.isActive ? "Mark as Past Season" : "Mark as Active",
                                systemImage: selectedTeam.isActive ? "clock" : "checkmark.circle"
                            )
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
                }
            }
        }
        .fullScreenCover(isPresented: $showingGameCreation) {
            GameAddView(team: selectedTeam)
        }
        .fullScreenCover(isPresented: $showingEditTeam) {
            TeamEditView(team: selectedTeamBinding)
        }
        .sheet(isPresented: $showingShareTeam) {
            ShareTeamView(team: selectedTeam)
        }
        .alert("Delete Team?", isPresented: $showingDeleteConfirmation) {
            Button("Delete", role: .destructive) {
                Coach.shared.deleteTeam(selectedTeam)
                dismiss()
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This action cannot be undone.")
        }
        .environment(\.teamTheme, selectedTheme)
    }

    // MARK: - Hero section

    @ViewBuilder
    private var heroSection: some View {
        if activeTeams.count > 1 {
            // Peek carousel — the edge of the next card is the swipe affordance
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 12) {
                    ForEach(activeTeams) { t in
                        TeamCard(team: t, namespace: namespace)
                            .frame(width: UIScreen.main.bounds.width - 48)
                            .scrollTransition(.interactive) { content, phase in
                                content.scaleEffect(phase.isIdentity ? 1 : 0.95)
                            }
                    }
                }
                .scrollTargetLayout()
            }
            .contentMargins(.horizontal, 16, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
            .scrollPosition(id: Binding<UUID?>(
                get: { selectedTeamID },
                set: { if let id = $0 { selectedTeamID = id } }
            ))
            .scrollClipDisabled()
            .frame(height: 180)
        } else {
            // Single team — keep matched geometry transition from home
            TeamCard(team: selectedTeam, namespace: namespace)
                .padding(.horizontal)
        }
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

    private var today: Date { Calendar.current.startOfDay(for: Date()) }

    private var upcomingGames: [Game] {
        team.games
            .filter { $0.date >= today }
            .sorted { $0.date < $1.date }
    }

    private var pastGames: [Game] {
        team.games
            .filter { $0.date < today }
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
                                let _ = index
                                GameDayViewWrapperRedesigned(gameID: game.id, team: $team)
                            }
                        } label: {
                            GameRowCard(game: game, isPast: false)
                        }
                        .buttonStyle(.plain)
                    }
                }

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

                    if showingPastGames {
                        ForEach(pastGames) { game in
                            NavigationLink {
                                if let index = team.games.firstIndex(where: { $0.id == game.id }) {
                                    let _ = index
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

    @Environment(\.teamTheme) private var theme

    private var kitColor: Color { game.isHome ? theme.start : theme.end }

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
            // Date badge tinted with home/away kit color
            VStack(spacing: 2) {
                Text(dateComponents.month)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(kitColor.opacity(0.8))
                Text(dateComponents.day)
                    .font(.title3.bold())
                    .foregroundStyle(kitColor)
            }
            .frame(width: 50)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(kitColor.opacity(isPast ? 0.15 : 0.25))
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(game.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)

                    Text(game.isHome ? "HOME" : "AWAY")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(kitColor)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(kitColor.opacity(0.15)))
                }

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
            Game(name: "Game 2", date: Date().addingTimeInterval(86400 * 14), availablePlayers: []),
            Game(name: "Game 3", date: Date().addingTimeInterval(-86400), availablePlayers: [])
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
