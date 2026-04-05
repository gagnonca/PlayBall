//
//  GameDayViewRedesigned.swift
//  PlayBall
//
//  Modern redesign with hero countdown and swipe-up overview
//

import SwiftUI

struct GameDayView: View {
    @Binding var game: Game
    let team: Team

    @State private var session: GameSession
    @State private var showingGameOverview = false
    @State private var showingGameEditor = false
    @State private var showingResyncSheet = false
    @State private var showingDeleteConfirmation = false
    @State private var shouldDeleteGame = false

    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var scenePhase

    init(game: Binding<Game>, team: Team) {
        _game = game
        self.team = team
        _session = State(wrappedValue: GameSession(game: game.wrappedValue, team: team))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // HERO COUNTDOWN SECTION
            HeroCountdownSection(clock: session.clockManager)
                .padding(.top, 8)

            // NEXT PLAYERS SECTION (Prominent)
            if !session.substitutionState.nextPlayers.isEmpty {
                NextPlayersSection(state: session.substitutionState)
                    .padding(.top, 16)
            }

            // COMPACT CLOCK & CURRENT PLAYERS
            CompactGameInfoSection(
                clock: session.clockManager,
                state: session.substitutionState,
                numberOfPeriods: session.game.numberOfPeriods,
                onTogglePlayPause: { session.togglePlayPause() }
            )
            .padding(.top, 16)

            // FLEXIBLE SPACER - pushes "Swipe up" to bottom
            Spacer(minLength: 20)

            // GESTURE HINT (pinned to bottom)
            swipeUpHint
                .padding(.bottom, 20)
        }
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text(game.name)
                        .font(.headline)
                    Text(game.date, style: .date)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            
            ToolbarItem(placement: .primaryAction) {
                Menu {
                    Button("Edit Game", systemImage: "pencil") {
                        showingGameEditor = true
                    }
                    
                    Button("Resync Timer", systemImage: "clock.arrow.circlepath") {
                        showingResyncSheet = true
                    }
                    
                    Divider()
                    
                    Button("Delete Game", systemImage: "trash", role: .destructive) {
                        showingDeleteConfirmation = true
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .gesture(
            DragGesture(minimumDistance: 20)
                .onEnded { value in
                    if value.translation.height < -50 {
                        showingGameOverview = true
                    }
                }
        )
        .sheet(isPresented: $showingGameOverview) {
            GameOverviewSheet(
                plan: session.substitutionState.plan,
                currentIndex: session.substitutionState.currentIndex,
                periodLengthMinutes: game.periodLengthMinutes,
                gameFormat: game.numberOfPeriods
            )
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showingGameEditor) {
            GameEditView(game: $game, team: team)
        }
        .sheet(isPresented: $showingResyncSheet) {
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
        .onChange(of: game) {
            session.applyGameChanges(game)
        }
        .onChange(of: scenePhase) { _, newPhase in
            session.handleScenePhaseChange(newPhase)
        }
        .onReceive(NotificationCenter.default.publisher(for: .playBallToggleClock)) { _ in
            session.togglePlayPause()
        }
        .onDisappear {
            if shouldDeleteGame {
                session.endLiveActivity()
                session.team.removeGame(session.game)
                Coach.shared.updateTeam(session.team)
            }
        }
    }
    
    // MARK: - Swipe Up Hint
    private var swipeUpHint: some View {
        VStack(spacing: 8) {
            Image(systemName: "chevron.compact.up")
                .font(.title2)
                .foregroundStyle(.secondary)
            
            Button {
                showingGameOverview = true
            } label: {
                Text("Swipe up for full plan")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .opacity(0.7)
    }
}

// MARK: - Next Players Section

struct NextPlayersSection: View {
    @ObservedObject var state: SubstitutionState
    
    var body: some View {
        GlassCard(title: "Next On Field") {
            FlowLayout(items: state.nextPlayers, spacing: 8) { player in
                PlayerPill(name: player.name, tint: player.tint, size: .large)
            }
        }
    }
}

// MARK: - Hero Countdown Section

struct HeroCountdownSection: View {
    @ObservedObject var clock: GameClockManager
    @Environment(\.teamTheme) private var theme

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [theme.start, theme.end],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 8) {
                Text(clock.subRemainingSeconds.timeFormatted)
                    .font(.system(size: 72, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .contentTransition(.numericText())
                    .animation(.snappy, value: clock.subRemainingSeconds)

                Text("NEXT SUB IN")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .tracking(2)
            }
            .frame(maxWidth: .infinity)
        }
        .environment(\.colorScheme, theme.colorScheme)
        .frame(height: 180)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: .black.opacity(0.2), radius: 10, y: 5)
        .padding(.horizontal)
        .countdownUrgency(seconds: clock.subRemainingSeconds)
    }
}

// MARK: - Compact Game Info Section

struct CompactGameInfoSection: View {
    @ObservedObject var clock: GameClockManager
    @ObservedObject var state: SubstitutionState
    let numberOfPeriods: GameFormat
    let onTogglePlayPause: () -> Void
    
    var body: some View {
        GlassCard {
            VStack(spacing: 16) {
                // Clock controls (larger and more prominent)
                HStack(spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(numberOfPeriods == .quarter ? "Q" : "H")\(clock.currentQuarter == 0 ? 1 : clock.currentQuarter)")
                            .font(.body.weight(.semibold))
                            .foregroundStyle(.secondary)

                        Text("\(clock.elapsedSeconds.timeFormatted) / \(clock.periodLength.timeFormatted)")
                            .font(.title2.monospacedDigit().weight(.semibold))
                            .foregroundStyle(.primary)
                    }

                    Spacer()

                    Button {
                        onTogglePlayPause()
                    } label: {
                        Image(systemName: clock.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.system(size: 52))
                            .foregroundStyle(.primary)
                            .symbolEffect(.bounce, value: clock.isRunning)
                    }
                    .disabled(clock.isGameOver)
                }

                // Current players
                VStack(alignment: .leading, spacing: 8) {
                    Text("Now Playing")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)

                    if state.currentPlayers.isEmpty {
                        Text("No players on field")
                            .font(.subheadline)
                            .foregroundStyle(.tertiary)
                    } else {
                        FlowLayout(items: state.currentPlayers, spacing: 6) { player in
                            PlayerPill(name: player.name, tint: player.tint, size: .medium)
                        }
                    }
                }

                // Bench players with fairness hints
                if !state.benchPlayers.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Bench")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.secondary)

                        FlowLayout(items: state.benchPlayers, spacing: 6) { player in
                            PlayerPill(name: player.name, tint: player.tint, size: .medium)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Countdown Urgency Modifier

extension View {
    func countdownUrgency(seconds: Int) -> some View {
        self.modifier(CountdownUrgencyModifier(seconds: seconds))
    }
}

struct CountdownUrgencyModifier: ViewModifier {
    let seconds: Int
    @State private var pulse = false
    
    func body(content: Content) -> some View {
        Group {
            if seconds < 10 {
                // RED ALERT: Pulse synced with timer (every second)
                content
                    .overlay(
                        RoundedRectangle(cornerRadius: 32, style: .continuous)
                            .stroke(Color.red, lineWidth: 4)
                            .scaleEffect(pulse ? 1.05 : 1.0)
                            .opacity(pulse ? 0 : 0.8)
                    )
                    .shadow(color: .red.opacity(0.5), radius: pulse ? 30 : 10)
                    .onChange(of: seconds) { _, _ in
                        // Pulse once every time the second changes
                        pulse = false
                        withAnimation(.easeOut(duration: 0.3)) {
                            pulse = true
                        }
                    }
                    .onAppear {
                        // Initial pulse
                        withAnimation(.easeOut(duration: 0.3)) {
                            pulse = true
                        }
                    }
            } else if seconds < 30 {
                // YELLOW WARNING: Subtle glow
                content
                    .shadow(color: .yellow.opacity(0.3), radius: 15)
            } else {
                // NORMAL: Clean display
                content
            }
        }
    }
}

// MARK: - Timer Resync Sheet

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

// MARK: - Preview

#Preview {
    @Previewable @State var game = Coach.previewCoach.teams.first!.games.first!
    
    NavigationStack {
        GameDayView(
            game: $game,
            team: Coach.previewCoach.teams.first!
        )
    }
}

