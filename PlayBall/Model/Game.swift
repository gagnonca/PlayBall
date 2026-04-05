//
//  Game.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/16/25.
//

import Foundation

struct Game: Identifiable, Hashable, Codable {
    let id: UUID
    var name: String        // name of the game (e.g. Game 1)
    var date: Date          // date and time of the game
    var isHome: Bool        // true = home, false = away
    var availablePlayers: [Player]  // players who were available for the game

    var substitutionStyle: SubstitutionStyle // .short or .long
    var playersOnField: Int                 // number of players on the field (e.g. 4 for 4v4)
    var subsPerInterval: Int?               // players swapped per sub; nil = full rotation (all playersOnField)
    var periodLengthMinutes: Int            // length of each "period" of a game
    var numberOfPeriods: GameFormat    // .quarter = 4, .half = 2
    var customSubInterval: TimeInterval?    // manual override for sub duration (seconds); nil = use style
    var captainID: UUID?   // nil = no captain designated

    init(
        id: UUID = UUID(),
        name: String,
        date: Date,
        isHome: Bool = true,
        availablePlayers: [Player],
        substitutionStyle: SubstitutionStyle = .short,
        playersOnField: Int = 4,
        subsPerInterval: Int? = nil,
        periodLengthMinutes: Int = 10,
        numberOfPeriods: GameFormat = .quarter,
        customSubInterval: TimeInterval? = nil,
        captainID: UUID? = nil,
    ) {
        self.id = id
        self.name = name
        self.date = date
        self.isHome = isHome
        self.availablePlayers = availablePlayers
        self.substitutionStyle = substitutionStyle
        self.playersOnField = playersOnField
        self.subsPerInterval = subsPerInterval
        self.periodLengthMinutes = periodLengthMinutes
        self.numberOfPeriods = numberOfPeriods
        self.customSubInterval = customSubInterval
        self.captainID = captainID
    }

    enum CodingKeys: String, CodingKey {
        case id, name, date, isHome, availablePlayers, substitutionStyle
        case playersOnField, subsPerInterval, periodLengthMinutes, numberOfPeriods
        case customSubInterval, captainID
    }

    func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(date, forKey: .date)
        try c.encode(isHome, forKey: .isHome)
        try c.encode(availablePlayers, forKey: .availablePlayers)
        try c.encode(substitutionStyle, forKey: .substitutionStyle)
        try c.encode(playersOnField, forKey: .playersOnField)
        try c.encodeIfPresent(subsPerInterval, forKey: .subsPerInterval)
        try c.encode(periodLengthMinutes, forKey: .periodLengthMinutes)
        try c.encode(numberOfPeriods, forKey: .numberOfPeriods)
        try c.encodeIfPresent(customSubInterval, forKey: .customSubInterval)
        try c.encodeIfPresent(captainID, forKey: .captainID)
    }

    // Custom decoder so fields added after v1 don't break existing saved data.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id                 = try c.decode(UUID.self,             forKey: .id)
        name               = try c.decode(String.self,           forKey: .name)
        date               = try c.decode(Date.self,             forKey: .date)
        isHome             = try c.decodeIfPresent(Bool.self,    forKey: .isHome) ?? true
        availablePlayers   = try c.decode([Player].self,         forKey: .availablePlayers)
        substitutionStyle  = try c.decode(SubstitutionStyle.self,forKey: .substitutionStyle)
        playersOnField     = try c.decode(Int.self,              forKey: .playersOnField)
        subsPerInterval    = try c.decodeIfPresent(Int.self,     forKey: .subsPerInterval)
        periodLengthMinutes = try c.decode(Int.self,             forKey: .periodLengthMinutes)
        numberOfPeriods    = try c.decode(GameFormat.self,       forKey: .numberOfPeriods)
        customSubInterval  = try c.decodeIfPresent(TimeInterval.self, forKey: .customSubInterval)
        captainID          = try c.decodeIfPresent(UUID.self,    forKey: .captainID)
    }
}
