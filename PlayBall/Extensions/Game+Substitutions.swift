//
//  Game+Substitutions.swift
//  PlayBall
//
//  Created by Corey Gagnon on 5/10/25.
//

import Foundation

extension Game {
    func buildSubstitutionPlan() -> SubstitutionPlan {
        let players = availablePlayers
        guard !players.isEmpty else {
            return SubstitutionPlan(subDuration: 0, segments: [], availablePlayers: [])
        }

        if players.count <= playersOnField {
            return SubstitutionPlan(
                subDuration: Double(periodLengthMinutes * numberOfPeriods.rawValue * 60),
                segments: [SubSegment(players: players)],
                availablePlayers: players
            )
        }

        let n = players.count
        let f = playersOnField
        let totalGameSeconds = Double(self.numberOfPeriods.rawValue * periodLengthMinutes * 60)

        // Use custom interval if set, otherwise calculate from style
        if let customInterval = customSubInterval {
            return buildSegmentsWithCustomInterval(players, customInterval: customInterval, totalSeconds: totalGameSeconds)
        }

        // Determine how many players to swap per substitution interval.
        // Fairness condition: gcd(n, s) must divide f, so every player gets
        // equal segments over one full cycle (n / gcd(n,s) steps).
        // We try the requested value and step down until fair.
        var s = min(subsPerInterval ?? f, f)
        while s > 1 && f % gcd(n, s) != 0 {
            s -= 1
        }

        let cycleLength = n / gcd(n, s)  // minimum fair number of segments (one full cycle)

        // .short  → one "rotation" per player: n segments, each player plays equally often.
        // .long   → minimum fair segments: cycleLength segments, maximally long shifts.
        //           When n and s are coprime (gcd=1), cycleLength == n and no fair reduction
        //           is possible (e.g. prime n); fall back to n/2 to guarantee longer intervals.
        let longSegments = cycleLength < n ? cycleLength : max(2, n / 2)
        let totalSegments = substitutionStyle == .short ? n : longSegments
        let segmentLengthSeconds = totalGameSeconds / Double(totalSegments)

        // Build segments using a sliding window of size f, advancing by s each step.
        var segments: [SubSegment] = []
        var startIndex = 0

        for _ in 0..<totalSegments {
            let group = (0..<f).map { offset in
                players[(startIndex + offset) % n]
            }
            segments.append(SubSegment(players: group))
            startIndex = (startIndex + s) % n
        }

        return SubstitutionPlan(subDuration: segmentLengthSeconds, segments: segments, availablePlayers: players)
    }

    /// Builds a substitution plan with a custom interval, prioritizing fairness over exact intervals
    private func buildSegmentsWithCustomInterval(_ players: [Player], customInterval: TimeInterval, totalSeconds: Double) -> SubstitutionPlan {
        let n = players.count
        let f = playersOnField
        var s = min(subsPerInterval ?? f, f)
        while s > 1 && f % gcd(n, s) != 0 {
            s -= 1
        }

        // Build segments using the custom interval
        var segments: [SubSegment] = []
        var startIndex = 0
        var elapsed = 0.0

        while elapsed < totalSeconds - 0.5 {
            let group = (0..<f).map { offset in
                players[(startIndex + offset) % n]
            }
            segments.append(SubSegment(players: group))
            elapsed += customInterval
            startIndex = (startIndex + s) % n
        }

        return SubstitutionPlan(subDuration: customInterval, segments: segments, availablePlayers: players)
    }

    private func gcd(_ a: Int, _ b: Int) -> Int {
        var (a, b) = (a, b)
        while b != 0 { (a, b) = (b, a % b) }
        return a
    }
}
