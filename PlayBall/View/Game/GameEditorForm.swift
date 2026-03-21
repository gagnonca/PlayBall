//
//  GameEditorForm.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/27/25.
//


import SwiftUI

// MARK: - Opening GameEditorForm in Add mode
struct GameAddView: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var team: Team
    @State private var game: Game

    init(team: Team) {
        self.team = team
        _game = State(initialValue: Game(
            name: "Game \(team.games.count + 1)",
            date: Date(),
            availablePlayers: [],
        ))
    }

    var body: some View {
        GameEditorForm(
            game: $game,
            team: team,
            title: "New Game",
            showDelete: false,
            onSave: {
                team.addGame(game)
                dismiss()
            },
            onCancel: { dismiss() },
            onDelete: nil
        )
    }
}

// MARK: - Opening GameEditorForm in Edit mode
struct GameEditView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var game: Game
    @Bindable var team: Team

    var body: some View {
        GameEditorForm(
            game: $game,
            team: team,
            title: "Edit Game",
            showDelete: true,
            onSave: {
                Coach.shared.updateTeam(team)
                dismiss()
            },
            onCancel: { dismiss() },
            onDelete: {
                team.removeGame(game)
            }
        )
    }
}

struct GameEditorForm: View {
    @Binding var game: Game
    @Environment(\.dismiss) private var dismiss

    let team: Team
    let title: String
    let showDelete: Bool
    let onSave: () -> Void
    let onCancel: () -> Void
    let onDelete: (() -> Void)?

    var body: some View {
        NavigationStack {
            Form {
                GameDetailsSection(game: $game)
                AvailablePlayersGameSection(availablePlayers: $game.availablePlayers, fullRoster: team.players)
                GameSettingsSection(game: $game)
            }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    DismissButton {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    SaveButton(isEnabled: isSaveEnabled) {
                        onSave()
                    }
                }
            }

            if showDelete, let onDelete = onDelete {
                DeleteButton(title: "Delete Game") {
                    onDelete()
                    dismiss()
                }
            }
        }
    }

    private var isSaveEnabled: Bool {
        !game.name.trimmingCharacters(in: .whitespaces).isEmpty && !game.availablePlayers.isEmpty
    }
}

private struct GameDetailsSection: View {
    @Binding var game: Game

    var body: some View {
        Section {
            TextField("Game Name", text: $game.name)
            DatePicker("Date & Time", selection: $game.date, displayedComponents: [.date, .hourAndMinute])
            Picker("Location", selection: $game.isHome) {
                Text("Home").tag(true)
                Text("Away").tag(false)
            }
            .pickerStyle(.segmented)
        } header: {
            Text("Game Details")
        }
    }
}

private struct AvailablePlayersGameSection: View {
    @Binding var availablePlayers: [Player]
    let fullRoster: [Player]

    var body: some View {
        Section("Available Players") {
            if availablePlayers.isEmpty {
                Text("No players selected").foregroundStyle(.secondary)
            } else {
                ForEach(Array(availablePlayers.enumerated()), id: \.element.id) { index, player in
                    HStack {
                        Text("\(index + 1). \(player.name)")
                            .foregroundStyle(player.tint)
                        Spacer()
                        Image(.reorder)
                            .foregroundStyle(.secondary)
                    }
                }
                .onDelete { availablePlayers.remove(atOffsets: $0) }
                .onMove { availablePlayers.move(fromOffsets: $0, toOffset: $1) }
            }
        }

        if availablePlayers.count < fullRoster.count {
            Section("Team Roster") {
                ForEach(fullRoster.sortedByName.filter { !availablePlayers.contains($0) }) { player in
                    HStack {
                        Text(player.name)
                        Spacer()
                        Button {
                            availablePlayers.append(player)
                        } label: {
                            Image(.add)
                                .foregroundStyle(player.tint)
                        }
                        .buttonStyle(.borderless)
                    }
                }
            }
        }
    }
}

struct GameInfoSection: View {
    @Binding var gameName: String
    @Binding var gameDate: Date

    var body: some View {
        GlassCard(
            title: "Game Info",
            sfSymbol: "calendar.badge.plus"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                TextField("Enter Game Name", text: $gameName)
                    .textInputAutocapitalization(.words)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                    )
                    .foregroundStyle(.primary)

                DatePicker("Game Date", selection: $gameDate, displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(.ultraThinMaterial)
                    )
                    .foregroundStyle(.primary)
            }
        }
    }
}

struct AvailablePlayersSection: View {
    @Binding var availablePlayers: [Player]
    var removePlayer: (Player) -> Void

    var body: some View {
        GlassCard(
            title: "Available Players",
            sfSymbol: "person.crop.circle.badge.checkmark"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if availablePlayers.isEmpty {
                    Text("No players selected yet.")
                        .foregroundStyle(.primary.opacity(0.7))
                } else {
                    ForEach(Array(availablePlayers.enumerated()), id: \.element.id) { index, player in
                        HStack {
                            Text("\(index + 1). \(player.name)")
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity, alignment: .leading)

                            Button {
                                removePlayer(player)
                            } label: {
                                Image(.remove)
                                    .foregroundStyle(.red)
                            }
                            .buttonStyle(.borderless)
                        }
                    }
                }
            }
        }
    }
}

struct RosterSelectionSection: View {
    var team: Team
    @Binding var availablePlayers: [Player]
    var addPlayer: (Player) -> Void

    var body: some View {
        GlassCard(
            title: "Roster",
            sfSymbol: "person.3.fill"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                let rosterPlayers = team.players.filter { player in
                    !availablePlayers.contains(where: { $0.id == player.id })
                }

                if rosterPlayers.isEmpty {
                    Text("All players are selected.")
                        .foregroundStyle(.primary.opacity(0.7))
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    ForEach(rosterPlayers) { player in
                        HStack {
                            Text(player.name)
                                .foregroundStyle(.primary)

                            Spacer()

                            Button {
                                addPlayer(player)
                            } label: {
                                Image(.add)
                                    .foregroundStyle(player.tint)
                            }
                        }
                    }
                }
            }
        }
    }
}

private struct GameSettingsSection: View {
    @Binding var game: Game
    @State private var showManualOverride = false

    var body: some View {
        DisclosureGroup("Advanced Settings") {
            Picker("Period Style", selection: $game.numberOfPeriods) {
                Text("Quarters").tag(GameFormat.quarter)
                Text("Halves").tag(GameFormat.half)
            }
            .pickerStyle(.segmented)
            VStack(alignment: .leading) {
                Text("Minutes per \(game.numberOfPeriods.displayName): \(game.periodLengthMinutes)")
                Slider(value: Binding(get: {
                    Double(game.periodLengthMinutes)
                }, set: {
                    game.periodLengthMinutes = Int($0)
                }), in: 1...60, step: 1)
            }
            VStack(alignment: .leading, spacing: 8) {
                Picker("Substitution Frequency", selection: $game.substitutionStyle) {
                    Text("Long").tag(SubstitutionStyle.long)
                    Text("Short").tag(SubstitutionStyle.short)
                }

                Text(game.substitutionStyle == .long
                     ? "Minimum substitutions — Longer time on the field before rotating."
                     : "More frequent substitutions - Shorter time on the field before rotating.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Stepper(
                    "Players subbed per interval: \(game.subsPerInterval ?? game.playersOnField)",
                    value: Binding(
                        get: { game.subsPerInterval ?? game.playersOnField },
                        set: { game.subsPerInterval = $0 }
                    ),
                    in: 1...game.playersOnField
                )

                Text("How many players swap out at each substitution. All options keep play time equal.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 8) {
                Button(action: { showManualOverride.toggle() }) {
                    HStack {
                        Text("Manual Override")
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: game.customSubInterval != nil ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(game.customSubInterval != nil ? .green : .gray)
                    }
                }

                if game.customSubInterval != nil {
                    Text("Using custom substitution interval")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }

            if showManualOverride {
                ManualSubstituteOverrideView(game: $game)
            }
        }
    }
}

// MARK: - Manual Substitute Override View

private struct ManualSubstituteOverrideView: View {
    @Binding var game: Game
    @State private var minutes: Int
    @State private var seconds: Int

    init(game: Binding<Game>) {
        self._game = game

        if let customInterval = game.wrappedValue.customSubInterval {
            let total = Int(customInterval)
            _minutes = State(initialValue: total / 60)
            _seconds = State(initialValue: total % 60)
        } else {
            // Default to a reasonable starting point (3:30)
            _minutes = State(initialValue: 3)
            _seconds = State(initialValue: 30)
        }
    }

    var customIntervalSeconds: TimeInterval {
        TimeInterval(minutes * 60 + seconds)
    }

    var plan: SubstitutionPlan {
        var tempGame = game
        tempGame.customSubInterval = customIntervalSeconds
        return tempGame.buildSubstitutionPlan()
    }

    var totalGameSeconds: TimeInterval {
        TimeInterval(game.periodLengthMinutes * game.numberOfPeriods.rawValue * 60)
    }

    var playtimeStats: [PlaytimeInfo] {
        var stats: [String: TimeInterval] = [:]
        game.availablePlayers.forEach { stats[$0.id.uuidString] = 0 }

        let segmentDuration = plan.subDuration
        var elapsed: TimeInterval = 0

        for segment in plan.segments {
            let segmentEnd = min(elapsed + segmentDuration, totalGameSeconds)
            let actualDuration = segmentEnd - elapsed

            for player in segment.players {
                stats[player.id.uuidString, default: 0] += actualDuration
            }

            elapsed = segmentEnd
            if elapsed >= totalGameSeconds {
                break
            }
        }

        return game.availablePlayers.map { player in
            PlaytimeInfo(player: player, playtime: stats[player.id.uuidString] ?? 0)
        }
    }

    var maxPlaytime: TimeInterval {
        playtimeStats.map { $0.playtime }.max() ?? 0
    }

    var minPlaytime: TimeInterval {
        playtimeStats.map { $0.playtime }.min() ?? 0
    }

    var fairShare: TimeInterval {
        let n = game.availablePlayers.count
        let f = game.playersOnField
        guard n > f else { return totalGameSeconds }
        return totalGameSeconds * TimeInterval(f) / TimeInterval(n)
    }

    var imbalance: TimeInterval {
        maxPlaytime - minPlaytime
    }

    var balanceStatus: BalanceStatus {
        if imbalance <= 20 { return .fair }
        else if imbalance <= 180 { return .warning }
        else { return .critical }
    }

    /// Finds the best substitution combinations to achieve fairness
    var fairnessOptions: [FairnessOption] {
        let n = game.availablePlayers.count
        let f = game.playersOnField
        let totalSeconds = Int(totalGameSeconds)
        guard n > f else { return [] }

        var options: [FairnessOption] = []
        var seenIntervals: Set<Int> = []

        // Try different sub intervals (4 minutes minimum to 10 minutes, stepping by 5 sec)
        let minInterval = 4 * 60  // 4 minutes minimum
        let maxInterval = min(10 * 60, totalSeconds)  // 10 minutes max

        for interval in stride(from: minInterval, through: maxInterval, by: 5) {
            // Try different swap counts (prioritize variety: 1, 2, 3, 4)
            for swapCount in 1...min(f, 4) {
                let stats = calculatePlaytimeStats(
                    players: game.availablePlayers,
                    interval: TimeInterval(interval),
                    swapCount: swapCount,
                    totalSeconds: totalSeconds
                )

                let imbalance = (stats.max() ?? 0) - (stats.min() ?? 0)
                options.append(FairnessOption(
                    interval: TimeInterval(interval),
                    swapPerInterval: swapCount,
                    imbalance: imbalance,
                    playtimes: stats
                ))
            }
        }

        // Sort by imbalance, then deduplicate by interval to show variety
        let sorted = options.sorted { $0.imbalance < $1.imbalance }
        var result: [FairnessOption] = []

        for option in sorted {
            let roundedInterval = Int(option.interval / 5) * 5  // Round to nearest 5 sec
            if !seenIntervals.contains(roundedInterval) {
                result.append(option)
                seenIntervals.insert(roundedInterval)
                if result.count >= 3 {
                    break
                }
            }
        }

        return result
    }

    private func calculatePlaytimeStats(
        players: [Player],
        interval: TimeInterval,
        swapCount: Int,
        totalSeconds: Int
    ) -> [TimeInterval] {
        var playtimes = [UUID: TimeInterval]()
        players.forEach { playtimes[$0.id] = 0 }

        let n = players.count
        var startIndex = 0
        var elapsed = 0.0

        while elapsed < Double(totalSeconds) - 0.5 {
            let segmentEnd = min(elapsed + interval, Double(totalSeconds))
            let actualDuration = segmentEnd - elapsed

            for j in 0..<game.playersOnField {
                let player = players[(startIndex + j) % n]
                playtimes[player.id, default: 0] += actualDuration
            }

            elapsed = segmentEnd
            startIndex = (startIndex + swapCount) % n
        }

        return players.map { playtimes[$0.id] ?? 0 }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Fair balance suggestions
            if !fairnessOptions.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(spacing: 8) {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.green)
                        Text("Fair Balance Options")
                            .font(.subheadline)
                            .fontWeight(.semibold)
                    }

                    VStack(spacing: 8) {
                        ForEach(fairnessOptions.prefix(3), id: \.id) { option in
                            Button(action: {
                                game.customSubInterval = option.interval
                                game.subsPerInterval = option.swapPerInterval
                                minutes = Int(option.interval) / 60
                                seconds = Int(option.interval) % 60
                            }) {
                                HStack(spacing: 12) {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text("Every \(option.displayInterval)")
                                            .font(.subheadline)
                                            .fontWeight(.semibold)
                                        Text("\(option.swapPerInterval) player\(option.swapPerInterval == 1 ? "" : "s") per sub")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }

                                    Spacer()

                                    VStack(alignment: .trailing, spacing: 4) {
                                        Text(String(format: "±%d sec", Int(option.imbalance)))
                                            .font(.caption.monospacedDigit())
                                            .fontWeight(.semibold)
                                            .foregroundStyle(option.imbalance < 20 ? .green : .orange)
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(10)
                                .background(Color.gray.opacity(0.05))
                                .cornerRadius(8)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(10)
                .background(Color.green.opacity(0.05))
                .cornerRadius(8)

                Divider()
            }

            // Warning banner
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("Manual Override")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                Text("Or enter custom values below. Fair share is \(formatTime(Int(fairShare))) per player.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(8)

            // Manual interval input
            VStack(alignment: .leading, spacing: 8) {
                Text("Substitution Interval")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                HStack(spacing: 12) {
                    VStack(alignment: .leading) {
                        Text("Minutes")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("0", value: Binding(
                            get: { minutes },
                            set: { minutes = max(0, $0) }
                        ), format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                    }

                    VStack(alignment: .leading) {
                        Text("Seconds")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("0", value: Binding(
                            get: { seconds },
                            set: { seconds = min(59, max(0, $0)) }
                        ), format: .number)
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                    }

                    Spacer()

                    VStack(alignment: .leading) {
                        Text("Total")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(formatTime(Int(customIntervalSeconds)))
                            .font(.headline)
                            .monospacedDigit()
                    }
                }
            }

            // Slider for quick adjustment
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Fine Tune")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(formatTime(Int(customIntervalSeconds)))")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                let maxSeconds = Double(game.periodLengthMinutes * 60)
                Slider(
                    value: Binding(
                        get: { customIntervalSeconds },
                        set: {
                            let total = Int($0)
                            minutes = total / 60
                            seconds = total % 60
                        }
                    ),
                    in: 1...maxSeconds,
                    step: 1
                )
            }

            // Balance indicator
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Time Balance")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    BalanceBadge(status: balanceStatus, imbalance: Int(imbalance))
                }

                // Playtime bars with fair-share line
                VStack(spacing: 6) {
                    ForEach(playtimeStats, id: \.player.id) { info in
                        HStack(spacing: 8) {
                            Text(info.player.name)
                                .font(.caption)
                                .foregroundStyle(info.player.tint)
                                .frame(width: 50, alignment: .leading)

                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.gray.opacity(0.2))

                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(info.player.tint.opacity(0.6))
                                        .frame(width: geo.size.width * (info.playtime / max(maxPlaytime, 1)))

                                    // Fair-share marker line
                                    VStack {}
                                        .frame(width: 1.5)
                                        .background(Color.white.opacity(0.5))
                                        .offset(x: geo.size.width * (fairShare / max(maxPlaytime, 1)))
                                }
                            }
                            .frame(height: 12)

                            Text(formatTime(Int(info.playtime)))
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                                .frame(width: 40, alignment: .trailing)
                        }
                    }
                }
                .padding(8)
                .background(Color.gray.opacity(0.05))
                .cornerRadius(6)

                // Balance explanation
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.caption)
                        Text("Fair share: \(formatTime(Int(fairShare))) per player")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)

                    Group {
                        switch balanceStatus {
                        case .fair:
                            Text("Everyone gets nearly equal playtime. ✓")
                        case .warning:
                            Text("Some players get \(formatTime(Int(imbalance))) more/less than others.")
                        case .critical:
                            Text("Large disparity: \(formatTime(Int(imbalance))) difference between players.")
                        }
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }
                .padding(8)
                .background(balanceStatus.color.opacity(0.1))
                .cornerRadius(6)
            }

            // Action buttons
            HStack(spacing: 12) {
                Button(role: .destructive) {
                    game.customSubInterval = nil
                    minutes = 0
                    seconds = 0
                } label: {
                    Text("Clear Override")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                    game.customSubInterval = customIntervalSeconds
                } label: {
                    Text("Apply")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private func formatTime(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Supporting Types

private struct PlaytimeInfo {
    let player: Player
    let playtime: TimeInterval
}

private struct FairnessOption: Identifiable {
    let id = UUID()
    let interval: TimeInterval
    let swapPerInterval: Int
    let imbalance: TimeInterval
    let playtimes: [TimeInterval]

    var displayInterval: String {
        let m = Int(interval) / 60
        let s = Int(interval) % 60
        return String(format: "%d:%02d", m, s)
    }

    var avgPlaytime: TimeInterval {
        playtimes.isEmpty ? 0 : playtimes.reduce(0, +) / TimeInterval(playtimes.count)
    }
}

private enum BalanceStatus {
    case fair       // < 20 seconds difference
    case warning    // 20 sec - 3 min difference
    case critical   // > 3 min difference

    var color: Color {
        switch self {
        case .fair: return .green
        case .warning: return .orange
        case .critical: return .red
        }
    }

    var label: String {
        switch self {
        case .fair: return "Fair (< 20s)"
        case .warning: return "Slight Imbalance (20s - 3m)"
        case .critical: return "Significant Imbalance (> 3m)"
        }
    }

    var description: String {
        switch self {
        case .fair: return "Everyone gets nearly equal playtime."
        case .warning: return "Some players get noticeably different time, but acceptable for edge cases."
        case .critical: return "Major fairness issue - some players get significantly more time."
        }
    }
}

private struct BalanceBadge: View {
    let status: BalanceStatus
    let imbalance: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: statusIcon)
                .font(.caption)
            Text(status.label)
                .font(.caption)
                .fontWeight(.semibold)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(status.color)
        .cornerRadius(6)
    }

    private var statusIcon: String {
        switch status {
        case .fair: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.circle.fill"
        case .critical: return "xmark.circle.fill"
        }
    }
}

#Preview("Game Editor Form - Advanced Settings") {
    @Previewable @State var game = Game(
        name: "Game 1",
        date: Date(),
        availablePlayers: [
            Player(name: "Addy", tintHex: "#F87171"),
            Player(name: "Amelia", tintHex: "#FB923C"),
            Player(name: "Haley", tintHex: "#FBBF24"),
            Player(name: "Samara", tintHex: "#34D399"),
            Player(name: "Brooke", tintHex: "#F472B6"),
            Player(name: "Emma", tintHex: "#EC4899"),
            Player(name: "Luna", tintHex: "#A78BFA"),
            Player(name: "Harbor", tintHex: "#60A5FA"),
            Player(name: "Lyla", tintHex: "#22D3EE"),
            Player(name: "Kealan", tintHex: "#818CF8"),
            Player(name: "Aubrey", tintHex: "#2DD4BF"),
        ],
        substitutionStyle: .short,
        playersOnField: 4,
        periodLengthMinutes: 10
    )

    let mockTeam = Team(name: "Test Team", players: game.availablePlayers)

    GameEditorForm(
        game: $game,
        team: mockTeam,
        title: "Edit Game",
        showDelete: false,
        onSave: {},
        onCancel: {},
        onDelete: nil
    )
}
