//
//  GameLiveActivityHandler.swift
//  PlayBall
//
//  Created by Corey Gagnon on 5/5/25.
//

import ActivityKit
import SwiftUI

@MainActor
final class GameLiveActivityHandler {
    private var liveActivity: Activity<PlayBallWidgetLiveActivityAttributes>?

    var isActive: Bool {
        liveActivity != nil
    }

    func startLiveActivity(
        homeColorHex: String,
        awayColorHex: String,
        gameName: String,
        periodLabel: String,
        currentTime: TimeInterval,
        periodLength: TimeInterval,
        currentQuarter: Int,
        nextPlayers: [Player],
        nextSubCountdown: TimeInterval?,
        isRunning: Bool
    ) {
        let attributes = PlayBallWidgetLiveActivityAttributes(
            homeColorHex: homeColorHex,
            awayColorHex: awayColorHex,
            gameName: gameName,
            periodLabel: periodLabel
        )

        // End any orphaned activities from a previous session before starting fresh
        for orphan in Activity<PlayBallWidgetLiveActivityAttributes>.activities {
            Task { await orphan.end(nil, dismissalPolicy: .immediate) }
        }

        let clockAnchor: Date? = isRunning ? Date().addingTimeInterval(-currentTime) : nil
        let state = PlayBallWidgetLiveActivityAttributes.ContentState(
            currentTime: currentTime,
            periodLength: periodLength,
            quarter: currentQuarter,
            nextPlayers: nextPlayers,
            nextSubCountdown: nextSubCountdown,
            isRunning: isRunning,
            clockAnchor: clockAnchor
        )

        let content = ActivityContent(state: state, staleDate: nil)

        do {
            liveActivity = try Activity<PlayBallWidgetLiveActivityAttributes>.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        } catch {
            print("❌ Failed to start Live Activity: \(error)")
        }
    }

    func updateLiveActivity(
        currentTime: TimeInterval,
        periodLength: TimeInterval,
        currentQuarter: Int,
        nextPlayers: [Player],
        nextSubCountdown: TimeInterval?,
        isRunning: Bool
    ) {
        Task {
            let clockAnchor: Date? = isRunning ? Date().addingTimeInterval(-currentTime) : nil
            let state = PlayBallWidgetLiveActivityAttributes.ContentState(
                currentTime: currentTime,
                periodLength: periodLength,
                quarter: currentQuarter,
                nextPlayers: nextPlayers,
                nextSubCountdown: nextSubCountdown,
                isRunning: isRunning,
                clockAnchor: clockAnchor
            )
            // staleDate: 15 s after the next substitution should fire.
            // If we're paused or no countdown, no stale date needed.
            let staleDate: Date? = isRunning
                ? nextSubCountdown.map { Date().addingTimeInterval($0 + 15) }
                : nil
            let content = ActivityContent(state: state, staleDate: staleDate)
            await liveActivity?.update(content)
        }
    }

    func endLiveActivity(currentTime: TimeInterval, currentQuarter: Int) {
        let state = PlayBallWidgetLiveActivityAttributes.ContentState(
            currentTime: currentTime,
            periodLength: currentTime,
            quarter: currentQuarter,
            nextPlayers: [],
            nextSubCountdown: nil,
            isRunning: false
        )
        let content = ActivityContent(state: state, staleDate: nil)

        Task {
            await liveActivity?.end(content, dismissalPolicy: .immediate)
            liveActivity = nil
        }
    }
}
