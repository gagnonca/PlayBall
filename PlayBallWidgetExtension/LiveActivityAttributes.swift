//
//  LiveActivityAttributes.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/30/25.
//

import ActivityKit
import Foundation

struct PlayBallWidgetLiveActivityAttributes: ActivityAttributes {
    // Static — set once at game start, unchanging for the life of the activity
    var homeColorHex: String
    var awayColorHex: String
    var gameName: String
    var periodLabel: String   // "Q" for quarters, "H" for halves

    public struct ContentState: Codable, Hashable {
        var currentTime: TimeInterval    // paused-display fallback for period elapsed
        var periodLength: TimeInterval
        var quarter: Int
        var nextPlayers: [Player]
        var nextSubCountdown: TimeInterval?  // paused-display fallback for sub countdown
        var isRunning: Bool
        /// Absolute Date when the current period started (= callTime − currentTime).
        /// Nil when paused. Widget uses Text(timerInterval:) against this for a live period clock.
        var clockAnchor: Date? = nil
        /// Absolute Date when the next sub fires. Nil when paused or no countdown.
        /// Widget uses Text(timerInterval:) against this for a live sub countdown.
        var subTimerEnd: Date? = nil
    }
}

extension PlayBallWidgetLiveActivityAttributes {
    static var preview: PlayBallWidgetLiveActivityAttributes {
        PlayBallWidgetLiveActivityAttributes(
            homeColorHex: "#40A02B",
            awayColorHex: "#8839EF",
            gameName: "Game 3",
            periodLabel: "Q"
        )
    }
}
