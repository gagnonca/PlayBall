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

    // MARK: - Codable

    enum CodingKeys: String, CodingKey {
        case id // let — not transformed by @Observable
        case name = "_name"
        case players = "_players"
        case games = "_games"
        case matchFormat = "_matchFormat"
        case gameFormat = "_gameFormat"
        case periodLengthMinutes = "_periodLengthMinutes"
        case colors = "_colors"
        case mascotEmoji = "_mascotEmoji"
        case isActive = "_isActive"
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
        isActive: Bool = true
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
    }

    func addPlayer(_ player: Player) {
        players.append(player)
        Coach.shared.saveTeamsToJson()
    }

    func removePlayer(_ player: Player) {
        players.removeAll { $0.id == player.id }
        Coach.shared.saveTeamsToJson()
    }

    func addGame(_ game: Game) {
        games.append(game)
        Coach.shared.saveTeamsToJson()
    }

    func removeGame(_ game: Game) {
        games.removeAll { $0.id == game.id }
        Coach.shared.saveTeamsToJson()
    }
    
    /// Cleanup associated data when team is deleted
    func cleanup() {
        // Remove stored share code
        let shareCodeKey = "shareCode_\(id.uuidString)"
        UserDefaults.standard.removeObject(forKey: shareCodeKey)
        // Remove training dismissed flag
        let dismissedKey = "trainingDismissed_\(id.uuidString)"
        UserDefaults.standard.removeObject(forKey: dismissedKey)
        // Remove mascot image
        MascotImageStore.shared.deleteImage(for: id)
        // Revoke team share if active
        Task { await TeamShareService.shared.revokeShare(for: id) }
    }
}

extension Team {
    struct TeamColors: Codable, Hashable {
        var homeHex: String
        var awayHex: String
    }
}
