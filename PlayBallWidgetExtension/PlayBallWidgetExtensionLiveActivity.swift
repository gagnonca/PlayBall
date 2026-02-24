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
                    VStack(alignment: .leading, spacing: 2) {
                        Text(periodText)
                            .font(.title2.bold())
                            .foregroundStyle(homeColor)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                        Text(formatTime(Int(state.currentTime)))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    .padding(.leading, 4)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    Link(destination: URL(string: "playball://toggle-clock")!) {
                        Image(systemName: state.isRunning ? "pause.circle.fill" : "play.circle.fill")
                            .font(.title2)
                            .foregroundStyle(awayColor)
                            .symbolRenderingMode(.hierarchical)
                    }
                    .padding(.trailing, 4)
                }

                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Group {
                            if state.isRunning, let countdown = state.nextSubCountdown, countdown > 0 {
                                Text(timerInterval: Date()...Date().addingTimeInterval(countdown), countsDown: true)
                                    .monospacedDigit()
                            } else {
                                Text(formatTime(Int(state.nextSubCountdown ?? 0)))
                                    .monospacedDigit()
                            }
                        }
                        .font(.system(size: 36, weight: .bold, design: .rounded))

                        Text("NEXT SUB")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .tracking(1)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    if !state.nextPlayers.isEmpty {
                        HStack(spacing: 6) {
                            Text("Next:")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.secondary)
                            ForEach(state.nextPlayers.prefix(4), id: \.id) { player in
                                Text(player.name)
                                    .font(.caption.weight(.medium))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Capsule().fill(Color(hex: player.tintHex).opacity(0.3)))
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.bottom, 4)
                    }
                }
            } compactLeading: {
                Text(periodText)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(homeColor)
            } compactTrailing: {
                Group {
                    if state.isRunning, let countdown = state.nextSubCountdown, countdown > 0 {
                        Text(timerInterval: Date()...Date().addingTimeInterval(countdown), countsDown: true)
                            .monospacedDigit()
                    } else {
                        Text(formatTime(Int(state.nextSubCountdown ?? 0)))
                            .monospacedDigit()
                    }
                }
                .font(.caption.weight(.semibold))
                .foregroundStyle(awayColor)
            } minimal: {
                if state.isRunning, let countdown = state.nextSubCountdown, countdown > 0 {
                    Text(timerInterval: Date()...Date().addingTimeInterval(countdown), countsDown: true)
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(homeColor)
                } else {
                    Image(systemName: "figure.run")
                        .font(.caption)
                        .foregroundStyle(homeColor)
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
