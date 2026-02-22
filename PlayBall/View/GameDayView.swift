import SwiftUI
import SwiftUI
import MijickTimer

struct GameDayView: View {
    @Binding var game: Game
    let team: Team
    
    @State private var session: GameSession

    @State private var showingGameEditor = false
    @State private var showingGameOverview = false
    @State private var shouldDeleteGame = false
    @State private var showingResyncTimerSheet = false
    @State private var showingDeleteConfirmation = false
    @State private var showingFullPlan = false

    @Environment(\.dismiss) private var dismiss

    init(game: Binding<Game>, team: Team) {
        _game = game
        self.team = team
        _session = State(wrappedValue: GameSession(game: game.wrappedValue, team: team))
    }

    var body: some View {
        ZStack {
            ColorGradient()
            
            VStack(spacing: 12) {
                // Game header
                GlassCard {
                    VStack {
                        Text(session.game.name)
                            .font(.title.bold())
                            .foregroundStyle(.primary)

                        Text(session.game.date, style: .date)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                
                // Next Sub Countdown - prominent at top
                if !session.substitutionState.nextPlayers.isEmpty {
                    NextSubCountdownCard(clock: session.clockManager)
                }
                
                // Next On Field preview
                if !session.substitutionState.nextPlayers.isEmpty {
                    NextOnFieldCard(state: session.substitutionState)
                }
                
                Spacer()
                
                // Now Playing card at bottom
                NowPlayingCard(
                    clock: session.clockManager,
                    state: session.substitutionState,
                    numberOfPeriods: session.game.numberOfPeriods,
                    onPlayPauseTap: { session.clockManager.togglePlayPause() }
                )
                
                // Swipe up hint
                VStack(spacing: 8) {
                    Image(systemName: "chevron.up")
                        .font(.caption)
                        .foregroundStyle(.secondary.opacity(0.5))
                    Text("Swipe up for full plan")
                        .font(.caption)
                        .foregroundStyle(.secondary.opacity(0.7))
                }
                .padding(.bottom, 8)
                .onTapGesture {
                    showingFullPlan = true
                }
            }
            .padding(.horizontal)
            .toolbar {
                GameDayToolbar(
                    dismiss: dismiss,
                    session: session,
                    showingGameEditor: $showingGameEditor,
                    showingGameOverview: $showingGameOverview,
                    shouldDeleteGame: $shouldDeleteGame,
                    showingResyncTimerSheet: $showingResyncTimerSheet,
                    showingDeleteConfirmation: $showingDeleteConfirmation
                )
            }
            .onChange(of: game) {
                session.applyGameChanges(game)
            }
            .fullScreenCover(isPresented: $showingGameEditor) {
                GameEditView(game: $game, team: team)
            }
            .sheet(isPresented: $showingGameOverview) {
                GameOverviewView(plan: session.substitutionState.plan)
            }
            .sheet(isPresented: $showingFullPlan) {
                FullSubstitutionPlanSheet(
                    plan: session.substitutionState.plan,
                    numberOfPeriods: session.game.numberOfPeriods
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingResyncTimerSheet) {
                TimerResyncSheet(
                    maxSeconds: session.clockManager.periodLength,
                    currentElapsed: session.clockManager.elapsedSeconds,
                    maxQuarter: session.game.numberOfPeriods.rawValue,
                    currentQuarter: max(session.clockManager.currentQuarter, 1),
                    gameFormat: session.game.numberOfPeriods
                ) { newSeconds, targetQuarter in
                    session.resyncTimer(to: newSeconds, inQuarter: targetQuarter)
                }
                .presentationDetents([.height(360), .medium])
                .presentationDragIndicator(.visible)
                .presentationCornerRadius(16)
            }
            .alert("Delete Game?", isPresented: $showingDeleteConfirmation) {
                Button("Delete", role: .destructive) {
                    session.endLiveActivity()
                    shouldDeleteGame = true
                    dismiss()
                }
                Button("Cancel", role: .cancel) { }
            } message: {
                Text("This action cannot be undone.")
            }
            .onDisappear {
                session.endLiveActivity()
                if shouldDeleteGame {
                    session.team.removeGame(session.game)
                    Coach.shared.updateTeam(session.team)
                }
            }
        }
    }
}

// MARK: - New Card Components

struct NextSubCountdownCard: View {
    @ObservedObject var clock: GameClockManager
    
    var body: some View {
        GlassCard {
            VStack(spacing: 8) {
                Text(clock.subRemainingSeconds.timeFormatted)
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .foregroundStyle(.primary)
                
                Text("NEXT SUB IN")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .tracking(2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
        }
    }
}

struct NextOnFieldCard: View {
    @ObservedObject var state: SubstitutionState
    
    var body: some View {
        GlassCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Next On Field")
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                if state.nextPlayers.isEmpty {
                    Text("No more substitutions")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 8)
                } else {
                    FlowLayout(items: state.nextPlayers, spacing: 8) { player in
                        PlayerPill(name: player.name, tint: player.tint)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct NowPlayingCard: View {
    @ObservedObject var clock: GameClockManager
    @ObservedObject var state: SubstitutionState
    let numberOfPeriods: GameFormat
    let onPlayPauseTap: () -> Void
    
    var body: some View {
        GlassCard {
            VStack(spacing: 16) {
                // Header with quarter and time
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(numberOfPeriods == .quarter ? "Q" : "H")\(clock.currentQuarter == 0 ? 1 : clock.currentQuarter)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        HStack(spacing: 4) {
                            Text(clock.elapsedSeconds.timeFormatted)
                                .font(.title.bold())
                                .foregroundStyle(.primary)
                            
                            Text("/")
                                .font(.title2)
                                .foregroundStyle(.secondary)
                            
                            Text(Int(clock.periodLength).timeFormatted)
                                .font(.title2)
                                .foregroundStyle(.secondary)
                        }
                    }
                    
                    Spacer()
                    
                    // Play/Pause button
                    Button(action: onPlayPauseTap) {
                        Image(systemName: clock.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 60))
                            .foregroundStyle(.blue)
                    }
                    .disabled(clock.isGameOver)
                }
                
                // Now Playing section
                VStack(alignment: .leading, spacing: 8) {
                    Text("Now Playing")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    if state.currentPlayers.isEmpty {
                        Text("No players on field")
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 8)
                    } else {
                        FlowLayout(items: state.currentPlayers, spacing: 8) { player in
                            PlayerPill(name: player.name, tint: player.tint)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
}

// MARK: - Full Plan Sheet

struct FullSubstitutionPlanSheet: View {
    let plan: SubstitutionPlan
    let numberOfPeriods: GameFormat
    
    @Environment(\.teamTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    let quarterGroups = buildQuarterSegments()
                    
                    ForEach(Array(quarterGroups.keys).sorted(), id: \.self) { quarter in
                        // Quarter header
                        HStack {
                            Text("\(numberOfPeriods.displayName) \(quarter)")
                                .font(.title3.bold())
                                .foregroundStyle(.primary)
                            Spacer()
                        }
                        .padding()
                        .background(Color.primary.opacity(0.08))
                        
                        // Segments within quarter
                        ForEach(Array(quarterGroups[quarter]!.enumerated()), id: \.offset) { idx, seg in
                            VStack(spacing: 8) {
                                HStack {
                                    Text("\(timeString(seg.startInQuarter)) to \(timeString(seg.endInQuarter))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Spacer()
                                }
                                
                                FlowLayout(items: seg.players, spacing: 8) { player in
                                    PlayerPill(name: player.name, tint: player.tint)
                                }
                            }
                            .padding()
                            .background(
                                idx.isMultiple(of: 2)
                                    ? Color.primary.opacity(0.04)
                                    : Color.primary.opacity(0.02)
                            )
                        }
                    }
                }
            }
            .navigationTitle("Substitution Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func buildQuarterSegments() -> [Int: [QuarterSegment]] {
        var result: [Int: [QuarterSegment]] = [:]
        
        // Infer quarter length from the plan
        let inferredQuarterLength: Int = {
            let m = Mirror(reflecting: plan)
            for c in m.children {
                if c.label == "periodLength" || c.label == "quarterLength" {
                    if let v = c.value as? Int { return v }
                }
                if c.label == "periodLengthMinutes" {
                    if let v = c.value as? Int { return v * 60 }
                }
            }
            return 10 * 60 // default 10 minutes
        }()
        
        let subLen = max(1, Int(plan.subDuration))
        
        for (idx, seg) in plan.segments.enumerated() {
            let globalStart = idx * subLen
            let globalEnd = (idx + 1) * subLen
            guard globalEnd > globalStart else { continue }
            
            var cursor = globalStart
            while cursor < globalEnd {
                let quarterIndex = cursor / inferredQuarterLength
                let qStart = quarterIndex * inferredQuarterLength
                let qEnd = qStart + inferredQuarterLength
                
                let sliceStartGlobal = cursor
                let sliceEndGlobal = min(globalEnd, qEnd)
                
                let startInQuarter = sliceStartGlobal - qStart
                let endInQuarter = sliceEndGlobal - qStart
                
                let q = quarterIndex + 1
                let piece = QuarterSegment(
                    quarter: q,
                    players: seg.players,
                    startInQuarter: startInQuarter,
                    endInQuarter: endInQuarter
                )
                result[q, default: []].append(piece)
                
                cursor = sliceEndGlobal
            }
        }
        
        for q in result.keys {
            result[q]?.sort { $0.startInQuarter < $1.startInQuarter }
        }
        
        return result
    }
    
    private func timeString(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}

private struct QuarterSegment: Identifiable {
    let id = UUID()
    let quarter: Int
    let players: [Player]
    let startInQuarter: Int
    let endInQuarter: Int
}

// MARK: - Legacy Components (kept for compatibility)

struct GameClockSection: View {
    @ObservedObject var clock: GameClockManager
    let numberOfPeriods: GameFormat

    var body: some View {
        GlassCard(title: "Game Clock", sfSymbol: "timer") {
            HStack(spacing: 50) {
                VStack {
                    Text(numberOfPeriods == .quarter ? "Quarter" : "Half")
                        .font(.callout.bold())
                        .foregroundStyle(.secondary)
                    Text("\(clock.currentQuarter == 0 ? 1 : clock.currentQuarter)")
                        .font(.largeTitle.bold())
                        .foregroundStyle(.primary)
                }

                VStack {
                    Text("Time")
                        .font(.callout.bold())
                        .foregroundStyle(.secondary)
                    Text(clock.elapsedSeconds.timeFormatted)
                        .font(.largeTitle.bold())
                        .foregroundStyle(.primary)
                }
                
                Button(action: clock.togglePlayPause) {
                    Image(clock.isRunning ? .pause : .play)
                        .padding(12)
                        .background(.regularMaterial, in: Circle())
                }
                .disabled(clock.isGameOver)
                .font(.title2)
                .foregroundStyle(.primary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
        }
    }
}

struct OnFieldSection: View {
    @ObservedObject var state: SubstitutionState

    var body: some View {
        GlassCard(title: "On Field", sfSymbol: "sportscourt") {
            VStack {
                if state.currentPlayers.isEmpty {
                    Text("No players on field")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    FlowLayout(items: state.currentPlayers, spacing: 8) { player in
                        PlayerPill(name: player.name, tint: player.tint)
                    }
                }
            }
        }
    }
}

struct NextOnSection: View {
    @ObservedObject var state: SubstitutionState
    @ObservedObject var clock: GameClockManager

    var body: some View {
        GlassCard(title: "Next On", sfSymbol: "arrow.right.circle") {
            VStack(alignment: .leading, spacing: 8) {
                if state.nextPlayers.isEmpty {
                    Text("No more substitutions")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text("Next Sub In: \(clock.subRemainingSeconds.timeFormatted)")
                        .foregroundStyle(.secondary)
                        .padding(.bottom, 8)

                    FlowLayout(items: state.nextPlayers, spacing: 8) { player in
                        PlayerPill(name: player.name, tint: player.tint)
                    }
                }
            }
        }
    }
}

extension View {
    func getFormatter(_ formatter: DateComponentsFormatter) -> DateComponentsFormatter {
        formatter.allowedUnits = [.minute, .second]
        return formatter
    }
}

struct BenchSection: View {
    @ObservedObject var state: SubstitutionState

    var body: some View {
        GlassCard(title: "Bench", sfSymbol: "chair.lounge") {
            VStack {
                if state.benchPlayers.isEmpty {
                    Text("No players on bench")
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    FlowLayout(items: state.benchPlayers, spacing: 8) { player in
                        PlayerPill(name: player.name, tint: player.tint)
                    }
                }
            }
        }
    }
}

private struct GameDayToolbar: ToolbarContent {
    var dismiss: DismissAction
    var session: GameSession
    @Binding var showingGameEditor: Bool
    @Binding var showingGameOverview: Bool
    @Binding var shouldDeleteGame: Bool
    @Binding var showingResyncTimerSheet: Bool
    @Binding var showingDeleteConfirmation: Bool

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Button("Game Overview", systemImage: "list.bullet.rectangle") {
                showingGameOverview = true
            }
            .tint(.primary)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button("Resync Timer", systemImage: "clock.arrow.circlepath") {
                showingResyncTimerSheet = true
            }
            .tint(.primary)
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                Button("Edit Game", systemImage: "pencil") {
                    showingGameEditor = true
                }
                Button(role: .destructive) {
                    showingDeleteConfirmation = true
                } label: {
                    Label("Delete Game", systemImage: "trash")
                }
            } label: {
                Image(.edit)
                    .tint(.primary)
            }
        }
    }
}

struct GameDayViewWrapper: View {
    let gameID: UUID
    @Binding var team: Team

    var body: some View {
        if let index = team.games.firstIndex(where: { $0.id == gameID }) {
            GameDayView(game: $team.games[index], team: team)
        } else {
            Text("Game not found or deleted.")
                .foregroundStyle(.secondary)
        }
    }
}

struct TimerResyncSheet: View {
    let maxSeconds: Int
    let currentElapsed: Int
    let maxQuarter: Int
    let currentQuarter: Int
    let gameFormat: GameFormat
    let onSave: (Int, Int) -> Void

    @Environment(\.dismiss) private var dismiss

    @State private var selectedMinutes: Int = 0
    @State private var selectedSeconds: Int = 0
    @State private var selectedQuarter: Int = 1

    private var maxMinutes: Int {
        maxSeconds / 60
    }
    private var maxSecondsForSelectedMinute: Int {
        if selectedMinutes == maxMinutes {
            return maxSeconds % 60
        } else {
            return 59
        }
    }

    var body: some View {
        NavigationView {
            VStack {
                Picker(gameFormat.displayName, selection: $selectedQuarter) {
                    ForEach(1...maxQuarter, id: \.self) { q in
                        Text("\(gameFormat == .quarter ? "Q" : "H")\(q)").tag(q)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                HStack {
                    Picker("Minutes", selection: $selectedMinutes) {
                        ForEach(0...maxMinutes, id: \.self) { minute in
                            Text("\(minute) min").tag(minute)
                        }
                    }
                    .pickerStyle(WheelPickerStyle())
                    .frame(maxWidth: .infinity)

                    Picker("Seconds", selection: $selectedSeconds) {
                        ForEach(0...maxSecondsForSelectedMinute, id: \.self) { second in
                            Text("\(second) sec").tag(second)
                        }
                    }
                    .pickerStyle(WheelPickerStyle())
                    .frame(maxWidth: .infinity)
                }
                .padding()
                Spacer()
            }
            .navigationTitle("Resync Timer")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let total = selectedMinutes * 60 + selectedSeconds
                        onSave(total, selectedQuarter)
                        dismiss()
                    }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                selectedQuarter = min(max(currentQuarter, 1), maxQuarter)
                let minutes = currentElapsed / 60
                let seconds = currentElapsed % 60
                if minutes <= maxMinutes {
                    selectedMinutes = minutes
                    selectedSeconds = seconds <= (minutes == maxMinutes ? maxSeconds % 60 : 59) ? seconds : 0
                } else {
                    selectedMinutes = maxMinutes
                    selectedSeconds = maxSeconds % 60
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var game = Coach.previewCoach.teams.first!.games.first!
    GameDayView(
        game: $game,
        team: Coach.previewCoach.teams.first!
    )
}
