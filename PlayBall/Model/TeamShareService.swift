//
//  TeamShareService.swift
//  PlayBall
//

import Foundation

struct TeamSharePreview {
    let teamName: String
    let mascotEmoji: String?
    let playerCount: Int
    let gameCount: Int
    let trainingShareCode: String?
}

enum TeamShareError: LocalizedError {
    case notFound
    case invalidCode
    case networkError(Error)

    var errorDescription: String? {
        switch self {
        case .notFound: return "Share code not found or has been revoked"
        case .invalidCode: return "Invalid share code"
        case .networkError(let e): return e.localizedDescription
        }
    }
}

class TeamShareService {
    static let shared = TeamShareService()
    private let baseURL = "https://getplayball.app"
    private init() {}

    // MARK: - Code generation (same charset as web app)

    static func generateCode() -> String {
        let chars = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<6).map { _ in chars[Int.random(in: 0..<chars.count)] })
    }

    // MARK: - UserDefaults keys

    static func shareCodeKey(for teamID: UUID) -> String {
        "teamShareCode_\(teamID.uuidString)"
    }

    func storedCode(for teamID: UUID) -> String? {
        UserDefaults.standard.string(forKey: Self.shareCodeKey(for: teamID))
    }

    // MARK: - Push

    func pushTeam(_ team: Team) async throws -> String {
        let code = storedCode(for: team.id) ?? Self.generateCode()
        print("POST /api/team-share/push team=\(team.name) code=\(code)")

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let teamData = try? encoder.encode(team),
              let teamJSON = try? JSONSerialization.jsonObject(with: teamData) else {
            throw TeamShareError.networkError(URLError(.cannotParseResponse))
        }

        let trainingCode = UserDefaults.standard.string(forKey: "shareCode_\(team.id.uuidString)")

        var payload: [String: Any] = ["code": code, "team": teamJSON]
        if let tc = trainingCode { payload["trainingShareCode"] = tc }

        // Include mascot image if one exists (base64-encoded)
        let mascotURL = MascotImageStore.shared.imageURL(for: team.id)
        if let imageData = try? Data(contentsOf: mascotURL) {
            payload["mascotImageBase64"] = imageData.base64EncodedString()
        }

        let url = URL(string: "\(baseURL)/api/team-share/push")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)

        let (_, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let status = (response as? HTTPURLResponse)?.statusCode ?? -1
            print("POST /api/team-share/push failed status=\(status)")
            throw TeamShareError.networkError(URLError(.badServerResponse))
        }
        print("POST /api/team-share/push success code=\(code)")

        UserDefaults.standard.set(code, forKey: Self.shareCodeKey(for: team.id))
        await MainActor.run { team.shareCode = code }
        return code
    }

    // MARK: - Fetch preview

    func fetchPreview(code: String) async throws -> TeamSharePreview {
        let url = URL(string: "\(baseURL)/api/team-share/\(code)")!
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let http = response as? HTTPURLResponse else {
            throw TeamShareError.networkError(URLError(.badServerResponse))
        }
        if http.statusCode == 404 { throw TeamShareError.notFound }
        guard http.statusCode == 200 else {
            throw TeamShareError.networkError(URLError(.badServerResponse))
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let teamJSON = json["team"] as? [String: Any] else {
            throw TeamShareError.networkError(URLError(.cannotParseResponse))
        }

        let name = teamJSON["_name"] as? String ?? teamJSON["name"] as? String ?? "Unknown Team"
        let emoji = teamJSON["_mascotEmoji"] as? String ?? teamJSON["mascotEmoji"] as? String
        let players = (teamJSON["_players"] as? [[String: Any]])?.count
                   ?? (teamJSON["players"] as? [[String: Any]])?.count ?? 0
        let games = (teamJSON["_games"] as? [[String: Any]])?.count
                 ?? (teamJSON["games"] as? [[String: Any]])?.count ?? 0
        let trainingCode = json["trainingShareCode"] as? String

        return TeamSharePreview(
            teamName: name,
            mascotEmoji: emoji,
            playerCount: players,
            gameCount: games,
            trainingShareCode: trainingCode
        )
    }

    // MARK: - Import full team

    func importTeam(code: String) async throws -> Team {
        print("GET /api/team-share/\(code)")
        let url = URL(string: "\(baseURL)/api/team-share/\(code)")!
        let (data, response) = try await URLSession.shared.data(from: url)

        guard let http = response as? HTTPURLResponse else {
            throw TeamShareError.networkError(URLError(.badServerResponse))
        }
        if http.statusCode == 404 {
            print("GET /api/team-share/\(code) → 404 not found")
            throw TeamShareError.notFound
        }
        guard http.statusCode == 200 else {
            print("GET /api/team-share/\(code) → status \(http.statusCode)")
            throw TeamShareError.networkError(URLError(.badServerResponse))
        }

        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let teamJSON = json["team"] as? [String: Any],
              let teamData = try? JSONSerialization.data(withJSONObject: teamJSON) else {
            print("GET /api/team-share/\(code) → parse error")
            throw TeamShareError.networkError(URLError(.cannotParseResponse))
        }

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let team = try decoder.decode(Team.self, from: teamData)
        print("GET /api/team-share/\(code) → decoded \(team.name) id=\(team.id.uuidString.prefix(8))")

        // Restore mascot image — prefer CDN URL, fall back to legacy base64
        if let urlString = json["mascotImageUrl"] as? String,
           let imageURL = URL(string: urlString),
           let (imageData, _) = try? await URLSession.shared.data(from: imageURL) {
            try? imageData.write(to: MascotImageStore.shared.imageURL(for: team.id), options: .atomic)
        } else if let base64 = json["mascotImageBase64"] as? String,
                  let imageData = Data(base64Encoded: base64) {
            try? imageData.write(to: MascotImageStore.shared.imageURL(for: team.id), options: .atomic)
        }

        // Persist the share code so this device can sync later
        UserDefaults.standard.set(code, forKey: Self.shareCodeKey(for: team.id))
        team.shareCode = code

        // Save training sessions link if included
        if let trainingCode = json["trainingShareCode"] as? String {
            UserDefaults.standard.set(trainingCode, forKey: "shareCode_\(team.id.uuidString)")
        }

        return team
    }

    // MARK: - Refresh (fetch → merge → push merged back)

    func refreshTeam(for team: Team) async throws -> Team {
        guard let code = storedCode(for: team.id) else {
            print("refreshTeam: no code stored for \(team.name)")
            throw TeamShareError.notFound
        }
        print("refreshTeam: starting for \(team.name) code=\(code)")
        let remote = try await importTeam(code: code)
        print("refreshTeam: import done, local=\(team.games.count) remote=\(remote.games.count) games")
        let merged = team.merged(with: remote)
        print("refreshTeam: merged=\(merged.games.count) games, pushing back")
        _ = try? await pushTeam(merged)
        return merged
    }

    // MARK: - Revoke

    func revokeShare(for teamID: UUID) async {
        guard let code = storedCode(for: teamID) else { return }
        let url = URL(string: "\(baseURL)/api/team-share/\(code)")!
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        try? await URLSession.shared.data(for: request)
        UserDefaults.standard.removeObject(forKey: Self.shareCodeKey(for: teamID))
        await MainActor.run {
            if let team = Coach.shared.teams.first(where: { $0.id == teamID }) {
                team.shareCode = nil
            }
        }
    }
}
