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
        // (For prime n, cycleLength == n so both styles produce the same count;
        //  for composite n they diverge, e.g. n=6 s=2 → short=6 vs long=3.)
        let totalSegments = substitutionStyle == .short ? n : cycleLength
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

    private func gcd(_ a: Int, _ b: Int) -> Int {
        var (a, b) = (a, b)
        while b != 0 { (a, b) = (b, a % b) }
        return a
    }
}
