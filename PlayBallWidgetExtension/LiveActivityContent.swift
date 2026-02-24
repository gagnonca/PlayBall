//
//  LiveActivityContent.swift
//  PlayBallWidgetExtension
//
//  Lock screen / notification banner Live Activity view.
//

import SwiftUI
import ActivityKit
import WidgetKit

// MARK: - Lock screen content

struct LiveActivityContent: View {
    let context: ActivityViewContext<PlayBallWidgetLiveActivityAttributes>

    private var state: PlayBallWidgetLiveActivityAttributes.ContentState { context.state }
    private var attrs: PlayBallWidgetLiveActivityAttributes { context.attributes }

    private var homeColor: Color { Color(hex: attrs.homeColorHex) }
    private var awayColor: Color { Color(hex: attrs.awayColorHex) }

    var body: some View {
        ZStack {
            // Team gradient background
            LinearGradient(
                colors: [homeColor, awayColor],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            // Inner card
            VStack(spacing: 0) {

                // ── Top: countdown + NEXT SUB (centered) ─────────────────
                VStack(alignment: .center, spacing: 4) {
                    if state.isRunning, let countdown = state.nextSubCountdown, countdown > 0 {
                        Text(timerInterval: Date()...Date().addingTimeInterval(countdown), countsDown: true)
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                    } else if let countdown = state.nextSubCountdown {
                        Text(formatTime(Int(countdown)))
                            .font(.system(size: 42, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white.opacity(0.5))
                    }
                    Text("NEXT SUB")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.6))
                        .tracking(1.5)
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.top, 12)

                Spacer(minLength: 8)

                // ── Player badges (centered) ──────────────────────────────
                if !state.nextPlayers.isEmpty {
                    HStack(spacing: 8) {
                        ForEach(state.nextPlayers, id: \.id) { player in
                            Text(player.name)
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color(hex: player.tintHex).opacity(0.85)))
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.horizontal, 14)
                }

                Spacer(minLength: 10)

                // ── Divider ───────────────────────────────────────────────
                Rectangle()
                    .fill(.white.opacity(0.2))
                    .frame(height: 0.5)

                // ── Footer: quarter + elapsed time + play/pause ──────────
                HStack {
                    Text("\(attrs.periodLabel)\(max(state.quarter, 1))")
                        .font(.subheadline.weight(.bold))
                        .foregroundStyle(.white)
                    Spacer()
                    Group {
                        if let anchor = state.clockAnchor {
                            (Text(timerInterval: anchor...anchor.addingTimeInterval(state.periodLength), countsDown: false)
                             + Text(" / \(formatTime(Int(state.periodLength)))"))
                                .monospacedDigit()
                        } else {
                            Text("\(formatTime(Int(state.currentTime))) / \(formatTime(Int(state.periodLength)))")
                                .monospacedDigit()
                        }
                    }
                    .multilineTextAlignment(.center)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
                    Spacer()
                    Link(destination: URL(string: "playball://toggle-clock")!) {
                        Image(systemName: state.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white)
                            .symbolRenderingMode(.hierarchical)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
            }
            .background(
                RoundedRectangle(cornerRadius: 18)
                    .fill(.white.opacity(0.1))
            )
            .padding(6)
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
        isRunning: true,
        clockAnchor: Date().addingTimeInterval(-323)
    )
}
