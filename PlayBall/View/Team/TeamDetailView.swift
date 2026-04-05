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
    @State private var selectedTeamID: UUID? = nil   // nil → use team.id on first render
    @Namespace private var detailNamespace             // isolates page cards from hero animation
    @State private var showingGameCreation = false
    @State private var showingEditTeam = false
    @State private var showingShareTeam = false
    @State private var showingDeleteConfirmation = false
    @State private var syncError: String?
    @Environment(\.dismiss) private var dismiss

    // No custom init — synthesized init handles @Binding params without touching wrappedValue

    // MARK: - Derived state

    /// Safe: evaluates team.id during rendering, never in init
    private var effectiveSelectedTeamID: UUID {
        selectedTeamID ?? team.id
    }

    private var activeTeams: [Team] {
        coach.teams.filter { $0.isActive }
    }

    private var selectedTeam: Team {
        coach.teams.first { $0.id == effectiveSelectedTeamID } ?? team
    }

    private var selectedTeamBinding: Binding<Team> {
        Binding(
            get: { self.coach.teams.first { $0.id == self.effectiveSelectedTeamID } ?? self.team },
            set: { updated in
                if let idx = self.coach.teams.firstIndex(where: { $0.id == self.effectiveSelectedTeamID }) {
                    self.coach.teams[idx] = updated
                }
            }
        )
    }

    // UserDefaults-backed so it automatically reflects the correct value per team
    private var trainingDismissedBinding: Binding<Bool> {
        Binding(
            get: { UserDefaults.standard.bool(forKey: "trainingDismissed_\(self.effectiveSelectedTeamID.uuidString)") },
            set: { UserDefaults.standard.set($0, forKey: "trainingDismissed_\(self.effectiveSelectedTeamID.uuidString)") }
        )
    }

    private var isTrainingLinked: Bool { selectedTeam.trainingShareCode != nil }

    private var hasShareCode: Bool { selectedTeam.shareCode != nil }

    private var isActivelySyncing: Bool { coach.isSyncing && hasShareCode }


    /// Binding<UUID> for TabView selection, derived from optional selectedTeamID
    private var selectionBinding: Binding<UUID> {
        Binding(
            get: { effectiveSelectedTeamID },
            set: { selectedTeamID = $0 }
        )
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
                    RosterSection(team: selectedTeam)
                }
                .id(effectiveSelectedTeamID)
                .animation(.easeInOut(duration: 0.2), value: effectiveSelectedTeamID)
            }
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .refreshable {
            guard hasShareCode else { return }
            await syncTeam()
        }
        .task(id: effectiveSelectedTeamID) {
            guard hasShareCode else { return }
            await syncTeam()
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationTitle(selectedTeam.name)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingShareTeam = true
                } label: {
                    ZStack {
                        if isActivelySyncing {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Image(systemName: hasShareCode ? "checkmark.icloud" : "iphone")
                                .font(.body.weight(.medium))
                        }
                    }
                    .frame(width: 28, height: 28)
                }
                .disabled(isActivelySyncing)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("Edit Team", systemImage: "pencil") {
                        showingEditTeam = true
                    }

                    Section {
                        if !isTrainingLinked {
                            Button {
                                trainingDismissedBinding.wrappedValue = false
                            } label: {
                                Label("Link Training Sessions", systemImage: "link")
                            }
                        } else {
                            Button {
                                selectedTeam.trainingShareCode = nil
                                trainingDismissedBinding.wrappedValue = false
                                Coach.shared.updateTeam(selectedTeam)
                            } label: {
                                Label("Unlink Training Sessions", systemImage: "link")
                            }
                        }
                    }

                    Section {
                        Button {
                            selectedTeam.trackCaptains.toggle()
                            Coach.shared.updateTeam(selectedTeam)
                        } label: {
                            Label(
                                selectedTeam.trackCaptains ? "Disable Captains" : "Enable Captains",
                                systemImage: selectedTeam.trackCaptains ? "star.fill" : "star"
                            )
                        }

                        Button {
                            selectedTeam.isActive.toggle()
                            Coach.shared.updateTeam(selectedTeam)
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
        .alert("Sync Failed", isPresented: Binding(get: { syncError != nil }, set: { if !$0 { syncError = nil } })) {
            Button("OK", role: .cancel) { syncError = nil }
        } message: {
            Text(syncError ?? "")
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

    // MARK: - Sync

    private func syncTeam() async {
        do {
            let updated = try await TeamShareService.shared.refreshTeam(for: selectedTeam)
            Coach.shared.applyRemoteUpdate(updated)
        } catch let urlError as URLError where urlError.code == .cancelled {
            print("syncTeam: cancelled (URLError.cancelled)")
        } catch is CancellationError {
            print("syncTeam: cancelled (CancellationError)")
        } catch {
            print("syncTeam: error \(error)")
            syncError = error.localizedDescription
        }
    }

    // MARK: - Hero section

    @ViewBuilder
    private var heroSection: some View {
        if activeTeams.count > 1 && team.isActive {
            // Paged TabView — dot indicators show which team is selected
            TabView(selection: selectionBinding) {
                ForEach(activeTeams) { t in
                    // detailNamespace isolates cards from the HomeView hero animation
                    TeamCard(team: t, namespace: detailNamespace)
                        .padding(.horizontal)
                        .tag(t.id)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .always))
            .frame(height: 210)     // 180 card + ~30 for dot indicators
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
    @Environment(\.teamTheme) private var theme
    private var accent: Color { PlayerPalette.closest(toEither: theme.start, or: theme.end) }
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
                                GameDayViewWrapper(gameID: game.id, team: $team)
                            }
                        } label: {
                            GameRowCard(game: game, isPast: false, trackCaptains: team.trackCaptains)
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
                                .foregroundStyle(accent)
                            Spacer()
                            Image(systemName: showingPastGames ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(accent.opacity(0.7))
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }

                    if showingPastGames {
                        ForEach(pastGames) { game in
                            NavigationLink {
                                if let index = team.games.firstIndex(where: { $0.id == game.id }) {
                                    let _ = index
                                    GameDayViewWrapper(gameID: game.id, team: $team)
                                }
                            } label: {
                                GameRowCard(game: game, isPast: true, trackCaptains: team.trackCaptains)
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
    let trackCaptains: Bool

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
            // Date badge — neutral so it reads in any light/dark mode
            VStack(spacing: 2) {
                Text(dateComponents.month)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(dateComponents.day)
                    .font(.title3.bold())
                    .foregroundStyle(.primary)
            }
            .frame(width: 50)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(.primary.opacity(isPast ? 0.06 : 0.1))
            )

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(game.name)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.primary)

                    // Solid fill badge: WCAG luminance picks white/black text for any kit color
                    Text(game.isHome ? "HOME" : "AWAY")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(kitColor.luminance > 0.35 ? Color.black : Color.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(kitColor))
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

            if trackCaptains, let captainID = game.captainID, let captain = game.availablePlayers.first(where: { $0.id == captainID }) {
                VStack(spacing: 2) {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                    Text(captain.name)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .lineLimit(1)
                }
                .frame(width: 50)
            }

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
            Game(name: "Game 2", date: Date().addingTimeInterval(86400 * 14), isHome:false, availablePlayers: []),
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

// MARK: - Roster Section

struct RosterSection: View {
    let team: Team

    private var playerStats: [UUID: (gamesPlayed: Int, wasCaptain: Bool)] {
        var stats: [UUID: (gamesPlayed: Int, wasCaptain: Bool)] = [:]
        let pastGames = team.games.filter { $0.date < Date() }
        let currentIDs = Set(team.players.map { $0.id })

        for player in team.players {
            stats[player.id] = (gamesPlayed: 0, wasCaptain: false)
        }

        for game in pastGames {
            let eligible = game.availablePlayers.filter { currentIDs.contains($0.id) }
            for player in eligible {
                var current = stats[player.id] ?? (0, false)
                current.gamesPlayed += 1
                if game.captainID == player.id {
                    current.wasCaptain = true
                }
                stats[player.id] = current
            }
        }

        return stats
    }

    var body: some View {
        GlassCard(
            title: "Roster",
            sfSymbol: "person.3.fill"
        ) {
            Group {
                if team.players.isEmpty {
                    Text("No players yet.")
                        .foregroundStyle(.primary.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    VStack(spacing: 8) {
                        ForEach(team.players.sortedByName, id: \.id) { player in
                            let stats = playerStats[player.id] ?? (0, false)
                            HStack(spacing: 12) {
                                HStack(spacing: 6) {
                                    Text(player.name)
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(player.tint)
                                    if stats.wasCaptain {
                                        Image(systemName: "star.fill")
                                            .font(.subheadline)
                                            .foregroundStyle(.orange)
                                    }
                                }

                                Spacer()

                                Text("\(stats.gamesPlayed) Games")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.primary)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Color.gray.opacity(0.2))
                                    .cornerRadius(6)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(Color.gray.opacity(0.08))
                            .cornerRadius(8)
                        }
                    }
                }
            }
        }
    }
}
