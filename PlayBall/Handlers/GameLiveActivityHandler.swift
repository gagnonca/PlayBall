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

        // Capture Date synchronously so anchors are exact at call time
        let now = Date()
        let clockAnchor: Date? = isRunning ? now.addingTimeInterval(-currentTime) : nil
        let subTimerEnd: Date? = isRunning ? nextSubCountdown.map { now.addingTimeInterval($0) } : nil

        let state = PlayBallWidgetLiveActivityAttributes.ContentState(
            currentTime: currentTime,
            periodLength: periodLength,
            quarter: currentQuarter,
            nextPlayers: nextPlayers,
            nextSubCountdown: nextSubCountdown,
            isRunning: isRunning,
            clockAnchor: clockAnchor,
            subTimerEnd: subTimerEnd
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
        // Capture Date synchronously on @MainActor — do NOT compute inside Task
        let now = Date()
        let clockAnchor: Date? = isRunning ? now.addingTimeInterval(-currentTime) : nil
        let subTimerEnd: Date? = isRunning ? nextSubCountdown.map { now.addingTimeInterval($0) } : nil
        let staleDate: Date? = subTimerEnd?.addingTimeInterval(15)

        let state = PlayBallWidgetLiveActivityAttributes.ContentState(
            currentTime: currentTime,
            periodLength: periodLength,
            quarter: currentQuarter,
            nextPlayers: nextPlayers,
            nextSubCountdown: nextSubCountdown,
            isRunning: isRunning,
            clockAnchor: clockAnchor,
            subTimerEnd: subTimerEnd
        )
        let content = ActivityContent(state: state, staleDate: staleDate)
        Task { await liveActivity?.update(content) }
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

        // Nil out immediately so isActive flips synchronously
        let captured = liveActivity
        liveActivity = nil

        Task {
            await captured?.end(content, dismissalPolicy: .immediate)
            // Belt-and-suspenders: end any orphaned activities in case the
            // stored reference was stale or the task raced with deallocation
            for orphan in Activity<PlayBallWidgetLiveActivityAttributes>.activities {
                await orphan.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
