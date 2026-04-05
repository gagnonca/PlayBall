//
//  Team.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/16/25.
//

import Foundation

@Observable
class Team: Identifiable, Codable {
    let id: UUID
    var name: String
    var players: [Player]
    var games: [Game]

    // League rules
    var matchFormat: MatchFormat
    var gameFormat: GameFormat
    var periodLengthMinutes: Int

    // Team colors
    var colors: TeamColors? = nil

    // Optional emoji mascot
    var mascotEmoji: String? = nil

    // Active status for current season
    var isActive: Bool = true

    // Last local modification time — used for merge conflict resolution during sync
    var updatedAt: Date = .distantPast

    // Share code for cloud sync — persisted in JSON
    var shareCode: String?

    // Share code for linked training sessions from getplayball.app — persisted in JSON
    var trainingShareCode: String?

    // Settings
    var trackCaptains: Bool = false

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id
        case name = "_name"
        case players = "_players"
        case games = "_games"
        case matchFormat = "_matchFormat"
        case gameFormat = "_gameFormat"
        case periodLengthMinutes = "_periodLengthMinutes"
        case colors = "_colors"
        case mascotEmoji = "_mascotEmoji"
        case isActive = "_isActive"
        case updatedAt = "_updatedAt"
        case shareCode
        case trainingShareCode
        case trackCaptains = "_trackCaptains"
    }

    required init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        players = try container.decode([Player].self, forKey: .players)
        games = try container.decode([Game].self, forKey: .games)
        matchFormat = try container.decode(MatchFormat.self, forKey: .matchFormat)
        gameFormat = try container.decode(GameFormat.self, forKey: .gameFormat)
        periodLengthMinutes = try container.decode(Int.self, forKey: .periodLengthMinutes)
        colors = try container.decodeIfPresent(TeamColors.self, forKey: .colors)
        mascotEmoji = try container.decodeIfPresent(String.self, forKey: .mascotEmoji)
        isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt) ?? .distantPast
        shareCode = try container.decodeIfPresent(String.self, forKey: .shareCode)
        trainingShareCode = try container.decodeIfPresent(String.self, forKey: .trainingShareCode)
        trackCaptains = try container.decodeIfPresent(Bool.self, forKey: .trackCaptains) ?? false
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(players, forKey: .players)
        try container.encode(games, forKey: .games)
        try container.encode(matchFormat, forKey: .matchFormat)
        try container.encode(gameFormat, forKey: .gameFormat)
        try container.encode(periodLengthMinutes, forKey: .periodLengthMinutes)
        try container.encodeIfPresent(colors, forKey: .colors)
        try container.encodeIfPresent(mascotEmoji, forKey: .mascotEmoji)
        try container.encode(isActive, forKey: .isActive)
        try container.encode(updatedAt, forKey: .updatedAt)
        try container.encodeIfPresent(shareCode, forKey: .shareCode)
        try container.encodeIfPresent(trainingShareCode, forKey: .trainingShareCode)
        try container.encode(trackCaptains, forKey: .trackCaptains)
    }

    init(
        id: UUID = UUID(),
        name: String,
        players: [Player] = [],
        games: [Game] = [],
        matchFormat: MatchFormat = .fourVFour,
        gameFormat: GameFormat = .quarter,
        periodLengthMinutes: Int = 10,
        colors: TeamColors? = nil,
        mascotEmoji: String? = nil,
        isActive: Bool = true,
        updatedAt: Date = Date(),
        shareCode: String? = nil,
        trainingShareCode: String? = nil,
        trackCaptains: Bool = false
    ) {
        self.id = id
        self.name = name
        self.players = players
        self.games = games
        self.matchFormat = matchFormat
        self.gameFormat = gameFormat
        self.periodLengthMinutes = periodLengthMinutes
        self.colors = colors
        self.mascotEmoji = mascotEmoji
        self.isActive = isActive
        self.updatedAt = updatedAt
        self.shareCode = shareCode
        self.trainingShareCode = trainingShareCode
        self.trackCaptains = trackCaptains
    }

    func addPlayer(_ player: Player) {
        players.append(player)
        updatedAt = Date()
        Coach.shared.updateTeam(self)
    }

    func removePlayer(_ player: Player) {
        players.removeAll { $0.id == player.id }
        updatedAt = Date()
        Coach.shared.updateTeam(self)
    }

    func addGame(_ game: Game) {
        games.append(game)
        updatedAt = Date()
        Coach.shared.updateTeam(self)
    }

    func removeGame(_ game: Game) {
        games.removeAll { $0.id == game.id }
        updatedAt = Date()
        Coach.shared.updateTeam(self)
    }

    /// Cleanup associated data when team is deleted.
    func cleanup() {
        // Remove any UserDefaults remnants (legacy keys pre-migration + ongoing state)
        UserDefaults.standard.removeObject(forKey: "teamShareCode_\(id.uuidString)")
        UserDefaults.standard.removeObject(forKey: "shareCode_\(id.uuidString)")
        UserDefaults.standard.removeObject(forKey: "trainingDismissed_\(id.uuidString)")
        UserDefaults.standard.removeObject(forKey: "pendingSync_\(id.uuidString)")
        MascotImageStore.shared.deleteImage(for: id)
        Task { await TeamShareService.shared.revokeShare(for: id) }
    }
}

extension Team {
    struct TeamColors: Codable, Hashable {
        var homeHex: String
        var awayHex: String
    }
}

// MARK: - Sync merge

extension Team {
    /// Merges local team with a remote team, returning a new Team with the union of both.
    ///
    /// Strategy:
    /// - **Games**: union by ID. New games from either side survive.
    ///   For same-ID conflicts, the newer team's version wins.
    /// - **Players**: last-write-wins at the team level.
    ///   This correctly propagates player removals (no zombie players from stale device).
    /// - **Team metadata** (name, colors, format): newer timestamp wins.
    func merged(with remote: Team) -> Team {
        let remoteIsNewer = remote.updatedAt > self.updatedAt

        // Games: union, remote version wins for same-ID conflicts if remote is newer
        var gameMap: [UUID: Game] = Dictionary(uniqueKeysWithValues: games.map { ($0.id, $0) })
        for remoteGame in remote.games {
            if gameMap[remoteGame.id] == nil || remoteIsNewer {
                gameMap[remoteGame.id] = remoteGame
            }
        }

        return Team(
            id: id,
            name: remoteIsNewer ? remote.name : name,
            players: remoteIsNewer ? remote.players : players,
            games: Array(gameMap.values).sorted { $0.date < $1.date },
            matchFormat: remoteIsNewer ? remote.matchFormat : matchFormat,
            gameFormat: remoteIsNewer ? remote.gameFormat : gameFormat,
            periodLengthMinutes: remoteIsNewer ? remote.periodLengthMinutes : periodLengthMinutes,
            colors: remoteIsNewer ? remote.colors : colors,
            mascotEmoji: remoteIsNewer ? remote.mascotEmoji : mascotEmoji,
            isActive: remoteIsNewer ? remote.isActive : isActive,
            updatedAt: max(updatedAt, remote.updatedAt),
            shareCode: shareCode,           // always preserve local share code
            trainingShareCode: trainingShareCode ?? remote.trainingShareCode
        )
    }
}
