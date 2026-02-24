//
//  LiveActivityContent.swift
//  PlayBallWidgetExtension
//
//  Lock screen / notification banner Live Activity view.
//

import SwiftUI
import ActivityKit
import WidgetKit

// MARK: - Custom capsule progress style (works for both timerInterval and static value)

private struct WhiteCapsuleProgressStyle: ProgressViewStyle {
    func makeBody(configuration: Configuration) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(.white.opacity(0.2))
                Capsule()
                    .fill(.white.opacity(0.9))
                    .frame(width: max((configuration.fractionCompleted ?? 0) * geo.size.width, 0))
            }
        }
    }
}

// MARK: - Lock screen content

struct LiveActivityContent: View {
    let context: ActivityViewContext<PlayBallWidgetLiveActivityAttributes>

    private var state: PlayBallWidgetLiveActivityAttributes.ContentState { context.state }
    private var attrs: PlayBallWidgetLiveActivityAttributes { context.attributes }

    private var homeColor: Color { Color(hex: attrs.homeColorHex) }
    private var awayColor: Color { Color(hex: attrs.awayColorHex) }

    private var periodProgress: Double {
        guard state.periodLength > 0 else { return 0 }
        return min(state.currentTime / state.periodLength, 1.0)
    }

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [homeColor, awayColor],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            VStack(spacing: 0) {
                // Header: period label (left) + play/pause (right)
                HStack {
                    Text("\(attrs.periodLabel)\(max(state.quarter, 1))")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(.white.opacity(0.85))
                    Spacer()
                    Link(destination: URL(string: "playball://toggle-clock")!) {
                        Image(systemName: state.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .symbolRenderingMode(.hierarchical)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)

                Spacer(minLength: 6)

                // Sub countdown: label + auto-depleting bar
                // Uses ProgressView(timerInterval:) instead of Text(timerInterval:) —
                // avoids the SwiftUI centering bug with timer text in Live Activities.
                VStack(alignment: .leading, spacing: 5) {
                    HStack {
                        Text("NEXT SUB IN")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))
                            .tracking(1.5)
                        Spacer()
                        // Small timerInterval text — alignment bug is imperceptible at caption size
                        if state.isRunning, let countdown = state.nextSubCountdown, countdown > 0 {
                            Text(timerInterval: Date()...Date().addingTimeInterval(countdown), countsDown: true)
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.white)
                                .frame(width: 44, alignment: .trailing)
                        } else if let countdown = state.nextSubCountdown {
                            Text(formatTime(Int(countdown)))
                                .font(.caption.monospacedDigit().weight(.semibold))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }

                    if state.isRunning, let countdown = state.nextSubCountdown, countdown > 0 {
                        // Native .linear style is required for OS-level auto-depletion between pushes.
                        // Custom ProgressViewStyle only renders at push time and does not update.
                        ProgressView(
                            timerInterval: Date()...Date().addingTimeInterval(countdown),
                            countsDown: true
                        ) { EmptyView() } currentValueLabel: { EmptyView() }
                            .progressViewStyle(.linear)
                            .tint(.white)
                            .clipShape(Capsule())
                            .frame(height: 8)
                    } else {
                        // Paused: static depleted bar
                        Capsule()
                            .fill(.white.opacity(0.2))
                            .frame(height: 8)
                    }
                }
                .padding(.horizontal, 16)

                Spacer(minLength: 6)

                // Player pills
                if !state.nextPlayers.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(state.nextPlayers, id: \.id) { player in
                            Text(player.name)
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color(hex: player.tintHex).opacity(0.4)))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 16)
                }

                Spacer(minLength: 4)

                // Period progress bar at bottom
                HStack(spacing: 8) {
                    ProgressView(value: periodProgress)
                        .progressViewStyle(WhiteCapsuleProgressStyle())
                        .frame(height: 3)

                    Text("\(formatTime(Int(state.currentTime)))/\(formatTime(Int(state.periodLength)))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.65))
                        .fixedSize()
                }
                .padding(.horizontal, 16)
                .padding(.top, 2)
                .padding(.bottom, 10)
            }
        }
        .environment(\.colorScheme, .dark)
    }
}

private func formatTime(_ seconds: Int) -> String {
    let m = seconds / 60
    let s = seconds % 60
    return String(format: "%d:%02d", m, s)
}

#Preview("Live Activity", as: .content, using: PlayBallWidgetLiveActivityAttributes.preview) {
    PlayBallWidgetExtensionLiveActivity()
} contentStates: {
    PlayBallWidgetLiveActivityAttributes.ContentState(
        currentTime: 323,
        periodLength: 600,
        quarter: 2,
        nextPlayers: [
            Player(name: "Addy", tintHex: "dc8a78"),
            Player(name: "Lucy", tintHex: "8839ef"),
            Player(name: "Haley", tintHex: "fe640b"),
            Player(name: "Eliza", tintHex: "1e66f5")
        ],
        nextSubCountdown: 90,
        isRunning: true
    )
}
