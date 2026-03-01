//
//  Coach.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/16/25.
//

import Foundation

@Observable
class Coach {
    static let shared = Coach()

    var teams: [Team] = []
    var isSyncing = false
    
    init() {
        loadTeams()
    }

    func saveTeam(_ team: Team) {
        if let index = teams.firstIndex(where: { $0.id == team.id }) {
            teams[index] = team
        } else {
            teams.append(team)
        }
        saveTeamsToJson()
    }

    func updateTeam(_ updatedTeam: Team) {
        guard let index = teams.firstIndex(where: { $0.id == updatedTeam.id }) else { return }
        updatedTeam.updatedAt = Date()
        teams[index] = updatedTeam
        saveTeamsToJson()
        pushSharedTeamInBackground(updatedTeam)
    }

    /// Apply a remote update without triggering a push back to the server.
    /// Updates properties in place on the existing instance so all @Observable observers
    /// (bindings, computed properties) see changes immediately without reference swaps.
    func applyRemoteUpdate(_ updated: Team) {
        if let existing = teams.first(where: { $0.id == updated.id }) {
            existing.name = updated.name
            existing.players = updated.players
            existing.games = updated.games
            existing.matchFormat = updated.matchFormat
            existing.gameFormat = updated.gameFormat
            existing.periodLengthMinutes = updated.periodLengthMinutes
            existing.colors = updated.colors
            existing.mascotEmoji = updated.mascotEmoji
            existing.isActive = updated.isActive
            existing.updatedAt = updated.updatedAt
            // Only update share codes if the incoming team has them set
            // (remote-decoded teams won't have shareCode; importTeam sets it explicitly)
            if let code = updated.shareCode { existing.shareCode = code }
            if let code = updated.trainingShareCode { existing.trainingShareCode = code }
        } else {
            teams.append(updated)
        }
        saveTeamsToJson()
    }

    private func pushSharedTeamInBackground(_ team: Team) {
        guard team.shareCode != nil else { return }
        let pendingKey = "pendingSync_\(team.id.uuidString)"
        print("⬆ Pushing \(team.name) [\(team.id.uuidString.prefix(8))]")
        Task.detached(priority: .background) {
            do {
                let code = try await TeamShareService.shared.pushTeam(team)
                print("⬆ Push succeeded for \(team.name), code=\(code)")
                UserDefaults.standard.removeObject(forKey: pendingKey)
                await MainActor.run { team.shareCode = code }
            } catch {
                print("⬆ Push failed for \(team.name): \(error)")
                UserDefaults.standard.set(true, forKey: pendingKey)
            }
        }
    }

    func retryPendingSyncs() {
        let pending = teams.filter { UserDefaults.standard.bool(forKey: "pendingSync_\($0.id.uuidString)") }
        if !pending.isEmpty {
            print("↺ Retrying \(pending.count) pending sync(s)")
        }
        for team in pending {
            pushSharedTeamInBackground(team)
        }
    }

    /// Pull latest from server for all shared teams and merge locally.
    /// Called on foreground so both devices converge without manual interaction.
    func syncAllSharedTeams() {
        guard !isSyncing else {
            print("↓ syncAllSharedTeams: already in progress, skipping")
            return
        }
        let sharedTeams = teams.filter { $0.shareCode != nil }
        guard !sharedTeams.isEmpty else {
            print("↓ syncAllSharedTeams: no shared teams, skipping")
            return
        }
        print("↓ syncAllSharedTeams: pulling \(sharedTeams.count) team(s)")
        isSyncing = true
        Task.detached(priority: .background) {
            for team in sharedTeams {
                print("↓ Refreshing \(team.name) [\(team.id.uuidString.prefix(8))]")
                do {
                    let merged = try await TeamShareService.shared.refreshTeam(for: team)
                    print("↓ Refresh succeeded for \(team.name)")
                    await MainActor.run { Coach.shared.applyRemoteUpdate(merged) }
                } catch {
                    print("↓ Refresh failed for \(team.name): \(error)")
                }
            }
            await MainActor.run { Coach.shared.isSyncing = false }
            print("↓ syncAllSharedTeams complete")
        }
    }
        
    func deleteTeam(_ team: Team) {
        team.cleanup()
        teams.removeAll { $0.id == team.id }
        saveTeamsToJson()
    }

    var games: [Game] {
        teams.flatMap { $0.games }
    }
}

extension Coach {

    private var teamsFileURL: URL {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return documents.appendingPathComponent("teams.json")
    }

    func saveTeamsToJson() {
        DataModel.shared.save(teams: teams)
    }

    func loadTeams() {
        let url = teamsFileURL
        if !FileManager.default.fileExists(atPath: url.path) {
            teams = DataModel.shared.loadTeamsFromBundle()
            DataModel.shared.save(teams: teams)
            return
        }

        let loaded = DataModel.shared.loadTeams()

        // One-time migration: move share codes from UserDefaults into the team JSON.
        // After first run the JSON carries these values and UserDefaults keys are removed.
        var needsSave = false
        for team in loaded {
            if team.shareCode == nil,
               let code = UserDefaults.standard.string(forKey: "teamShareCode_\(team.id.uuidString)") {
                team.shareCode = code
                UserDefaults.standard.removeObject(forKey: "teamShareCode_\(team.id.uuidString)")
                needsSave = true
            }
            if team.trainingShareCode == nil,
               let code = UserDefaults.standard.string(forKey: "shareCode_\(team.id.uuidString)") {
                team.trainingShareCode = code
                UserDefaults.standard.removeObject(forKey: "shareCode_\(team.id.uuidString)")
                needsSave = true
            }
        }

        teams = loaded
        if needsSave { saveTeamsToJson() }
    }

}

/// Preview Coach for UI Previews
extension Coach {
    static var previewCoach: Coach {
        let coach = Coach()
        coach.teams = DataModel.shared.loadTeamsFromBundle()
        return coach
    }
    static var previewEmptyCoach: Coach {
        let coach = Coach()
        return coach
    }
}

/// For File sharing to Assistant Coaches
extension Coach {
    @discardableResult
    func export(team: Team) -> URL? {
        return DataModel.shared.export(team: team)
    }

    func importFrom(url: URL) {
        guard let importedTeam = DataModel.shared.importTeam(from: url) else { return }
        saveTeam(importedTeam)
    }
}
