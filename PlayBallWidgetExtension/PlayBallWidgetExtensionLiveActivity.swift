//
//  PlayBallWidgetExtensionLiveActivity.swift
//  PlayBallWidgetExtension
//

import ActivityKit
import WidgetKit
import SwiftUI

struct PlayBallWidgetExtensionLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PlayBallWidgetLiveActivityAttributes.self) { context in
            // Lock screen / notification banner
            LiveActivityContent(context: context)
                .activityBackgroundTint(Color.clear)
        } dynamicIsland: { context in
            let attrs = context.attributes
            let state = context.state
            let homeColor = Color(hex: attrs.homeColorHex)
            let awayColor = Color(hex: attrs.awayColorHex)
            let periodText = "\(attrs.periodLabel)\(max(state.quarter, 1))"

            return DynamicIsland {
                // MARK: Expanded
                DynamicIslandExpandedRegion(.leading) {
                    Text(periodText)
                        .font(.title.bold())
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Link(destination: URL(string: "playball://toggle-clock")!) {
                        Image(systemName: state.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title)
//                            .foregroundStyle(.primary)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Group {
                            if let endDate = state.subTimerEnd {
                                Text(timerInterval: Date.now...endDate, countsDown: true)
                                    .monospacedDigit()
                            } else {
                                Text(formatTime(Int(state.nextSubCountdown ?? 0)))
                                    .monospacedDigit()
                            }
                        }
                        .monospacedDigit()
                        .multilineTextAlignment(.center)
                        .font(.system(size: 36, weight: .bold, design: .rounded))

                        Text("NEXT SUB")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .tracking(1)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    if !state.nextPlayers.isEmpty {
                        HStack(spacing: 8) {
                            ForEach(state.nextPlayers.prefix(4), id: \.id) { player in
                                Text(player.name)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Capsule().fill(Color(hex: player.tintHex).opacity(0.85)))
                            }
                        }
                        .padding(.horizontal, 8)
                    }
                }
            } compactLeading: {
                Text(periodText)
            } compactTrailing: {
                if let endDate = state.subTimerEnd {
                    Text(timerInterval: Date.now...endDate, countsDown: true)
                        .monospacedDigit()
                        .frame(width: 40)
                } else {
                    Text(formatTime(Int(state.nextSubCountdown ?? 0)))
                }
            } minimal: {
                if let endDate = state.subTimerEnd {
                    Text(timerInterval: Date.now...endDate, countsDown: true)
                        .font(.caption2.monospacedDigit())
                } else {
                    Image(systemName: "figure.run")
                }
            }
        }
    }
}

private func formatTime(_ seconds: Int) -> String {
    let m = seconds / 60
    let s = seconds % 60
    return String(format: "%d:%02d", m, s)
}

#Preview("Dynamic Island", as: .dynamicIsland(.expanded), using: PlayBallWidgetLiveActivityAttributes.preview) {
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
        clockAnchor: Date().addingTimeInterval(-323),
        subTimerEnd: Date().addingTimeInterval(90)
    )
}

#Preview("Dynamic Island Compact", as: .dynamicIsland(.compact), using: PlayBallWidgetLiveActivityAttributes.preview) {
    PlayBallWidgetExtensionLiveActivity()
} contentStates: {
    PlayBallWidgetLiveActivityAttributes.ContentState(
        currentTime: 323,
        periodLength: 600,
        quarter: 2,
        nextPlayers: [],
        nextSubCountdown: 9,
        isRunning: true,
        clockAnchor: Date().addingTimeInterval(-323),
        subTimerEnd: Date().addingTimeInterval(9)
    )
}

#Preview("Dynamic Island Minimal", as: .dynamicIsland(.minimal), using: PlayBallWidgetLiveActivityAttributes.preview) {
    PlayBallWidgetExtensionLiveActivity()
} contentStates: {
    PlayBallWidgetLiveActivityAttributes.ContentState(
        currentTime: 323,
        periodLength: 600,
        quarter: 2,
        nextPlayers: [],
        nextSubCountdown: 9,
        isRunning: true,
        clockAnchor: Date().addingTimeInterval(-323),
        subTimerEnd: Date().addingTimeInterval(9)
    )
}
