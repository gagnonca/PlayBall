//
//  TrainingAPIService.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//  Updated: Share code flow with 6-character codes
//

import Foundation

class TrainingAPIService {
    static let shared = TrainingAPIService()
    
    private let baseURL = "https://getplayball.app"
    private let session = URLSession.shared
    
    private init() {}

    // MARK: - Session List Cache

    private func cacheKey(for shareCode: String) -> String {
        "sessionListCache_\(shareCode)"
    }

    func cachedSessionList(for shareCode: String) -> SessionListResponse? {
        guard let data = UserDefaults.standard.data(forKey: cacheKey(for: shareCode)) else { return nil }
        return try? JSONDecoder().decode(SessionListResponse.self, from: data)
    }

    private func cacheSessionList(_ response: SessionListResponse, for shareCode: String) {
        guard let data = try? JSONEncoder().encode(response) else { return }
        UserDefaults.standard.set(data, forKey: cacheKey(for: shareCode))
    }

    // MARK: - Fetch Session List (Lightweight)
    
    func fetchSessionList(shareCode: String) async throws -> SessionListResponse {
        let url = URL(string: "\(baseURL)/api/share/\(shareCode)/sessions")!
        
        print("🌐 [TrainingAPI] Fetching session list...")
        print("🌐 [TrainingAPI] URL: \(url.absoluteString)")
        print("🌐 [TrainingAPI] Share Code: \(shareCode)")
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "GET"
        
        let (data, response) = try await session.data(for: urlRequest)
        
        print("🌐 [TrainingAPI] Response received")
        
        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [TrainingAPI] Invalid response type")
            throw TrainingAPIError.invalidResponse
        }
        
        print("🌐 [TrainingAPI] HTTP Status: \(httpResponse.statusCode)")
        
        // Log raw response data
        if let jsonString = String(data: data, encoding: .utf8) {
            print("📦 [TrainingAPI] Raw JSON Response:")
            print(jsonString)
        } else {
            print("⚠️ [TrainingAPI] Could not convert response to string")
        }
        
        // Handle error status codes
        if httpResponse.statusCode != 200 {
            return try handleErrorResponse(statusCode: httpResponse.statusCode, data: data)
        }
        
        let decoder = JSONDecoder()
        
        print("🔍 [TrainingAPI] Attempting to decode JSON...")
        
        do {
            let listResponse = try decoder.decode(SessionListResponse.self, from: data)
            
            print("✅ [TrainingAPI] JSON decoded successfully")
            print("✅ [TrainingAPI] Success: \(listResponse.success)")
            print("✅ [TrainingAPI] Team: \(listResponse.teamName)")
            print("✅ [TrainingAPI] Age Group: \(listResponse.ageGroup)")
            print("✅ [TrainingAPI] Sessions count: \(listResponse.sessions.count)")
            
            for (index, session) in listResponse.sessions.enumerated() {
                print("  📋 Session \(index + 1):")
                print("    - ID: \(session.id)")
                print("    - Title: \(session.title)")
                print("    - Date: \(session.date ?? "nil")")
            }
            
            if !listResponse.success {
                print("❌ [TrainingAPI] Response success=false")
                throw TrainingAPIError.apiError(
                    code: listResponse.error ?? "unknown",
                    message: listResponse.message ?? "Unknown error"
                )
            }

            cacheSessionList(listResponse, for: shareCode)
            return listResponse
            
        } catch let decodingError as DecodingError {
            logDecodingError(decodingError)
            throw decodingError
            
        } catch {
            print("❌ [TrainingAPI] Unexpected decoding error: \(error)")
            print("❌ [TrainingAPI] Error type: \(type(of: error))")
            throw error
        }
    }
    
    // MARK: - Fetch Session Detail (Full Data)
    
    func fetchSessionDetail(shareCode: String, sessionId: String) async throws -> SessionDetailResponse {
        let url = URL(string: "\(baseURL)/api/share/\(shareCode)/sessions/\(sessionId)")!
        
        print("🌐 [TrainingAPI] Fetching session detail...")
        print("🌐 [TrainingAPI] URL: \(url.absoluteString)")
        print("🌐 [TrainingAPI] Share Code: \(shareCode)")
        print("🌐 [TrainingAPI] Session ID: \(sessionId)")
        
        var urlRequest = URLRequest(url: url)
        urlRequest.httpMethod = "GET"
        urlRequest.setValue("1", forHTTPHeaderField: "X-PlayBall-Version")

        let (data, response) = try await session.data(for: urlRequest)

        print("🌐 [TrainingAPI] Response received")

        guard let httpResponse = response as? HTTPURLResponse else {
            print("❌ [TrainingAPI] Invalid response type")
            throw TrainingAPIError.invalidResponse
        }

        print("🌐 [TrainingAPI] HTTP Status: \(httpResponse.statusCode)")

        // Log raw response data
        if let jsonString = String(data: data, encoding: .utf8) {
            print("📦 [TrainingAPI] Raw JSON Response:")
            print(jsonString)
        } else {
            print("⚠️ [TrainingAPI] Could not convert response to string")
        }

        // Handle error status codes
        if httpResponse.statusCode != 200 {
            return try handleErrorResponse(statusCode: httpResponse.statusCode, data: data)
        }

        let decoder = JSONDecoder()

        print("🔍 [TrainingAPI] Attempting to decode JSON...")

        do {
            let detailResponse = try decoder.decode(SessionDetailResponse.self, from: data)
            
            print("✅ [TrainingAPI] JSON decoded successfully")
            print("✅ [TrainingAPI] Success: \(detailResponse.success)")
            print("✅ [TrainingAPI] Team: \(detailResponse.teamName)")
            print("✅ [TrainingAPI] Session ID: \(detailResponse.session.id)")
            print("✅ [TrainingAPI] Title: \(detailResponse.session.summary.title ?? "nil")")
            print("✅ [TrainingAPI] Sections: \(detailResponse.session.sections?.count ?? 0)")
            
            if !detailResponse.success {
                print("❌ [TrainingAPI] Response success=false")
                throw TrainingAPIError.apiError(
                    code: detailResponse.error ?? "unknown",
                    message: detailResponse.message ?? "Unknown error"
                )
            }
            
            return detailResponse
            
        } catch let decodingError as DecodingError {
            logDecodingError(decodingError)
            throw decodingError
            
        } catch {
            print("❌ [TrainingAPI] Unexpected decoding error: \(error)")
            print("❌ [TrainingAPI] Error type: \(type(of: error))")
            throw error
        }
    }
    
    // MARK: - Helper Methods
    
    private func handleErrorResponse<T>(statusCode: Int, data: Data) throws -> T {
        print("❌ [TrainingAPI] Non-200 status code: \(statusCode)")
        
        // Try to decode error message
        if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
            print("❌ [TrainingAPI] Server error: \(errorResponse.error ?? "unknown")")
            print("❌ [TrainingAPI] Message: \(errorResponse.message ?? "No message")")
            
            // Map specific error codes
            if statusCode == 404 {
                throw TrainingAPIError.shareNotFound
            } else {
                throw TrainingAPIError.apiError(
                    code: errorResponse.error ?? "unknown",
                    message: errorResponse.message ?? "Unknown error"
                )
            }
        }
        
        // Fallback for 404
        if statusCode == 404 {
            print("❌ [TrainingAPI] Share not found (404)")
            throw TrainingAPIError.shareNotFound
        }
        
        // Generic error
        throw TrainingAPIError.apiError(
            code: "http_\(statusCode)",
            message: "Server returned status code \(statusCode)"
        )
    }
    
    private func logDecodingError(_ decodingError: DecodingError) {
        switch decodingError {
        case .keyNotFound(let key, let context):
            print("❌ [TrainingAPI] Decoding error - Key not found: \(key.stringValue)")
            print("❌ [TrainingAPI] Context: \(context.debugDescription)")
            print("❌ [TrainingAPI] Coding path: \(context.codingPath.map { $0.stringValue }.joined(separator: " -> "))")
            
        case .typeMismatch(let type, let context):
            print("❌ [TrainingAPI] Decoding error - Type mismatch")
            print("❌ [TrainingAPI] Expected type: \(type)")
            print("❌ [TrainingAPI] Context: \(context.debugDescription)")
            print("❌ [TrainingAPI] Coding path: \(context.codingPath.map { $0.stringValue }.joined(separator: " -> "))")
            
        case .valueNotFound(let type, let context):
            print("❌ [TrainingAPI] Decoding error - Value not found")
            print("❌ [TrainingAPI] Expected type: \(type)")
            print("❌ [TrainingAPI] Context: \(context.debugDescription)")
            print("❌ [TrainingAPI] Coding path: \(context.codingPath.map { $0.stringValue }.joined(separator: " -> "))")
            
        case .dataCorrupted(let context):
            print("❌ [TrainingAPI] Decoding error - Data corrupted")
            print("❌ [TrainingAPI] Context: \(context.debugDescription)")
            print("❌ [TrainingAPI] Coding path: \(context.codingPath.map { $0.stringValue }.joined(separator: " -> "))")
            
        @unknown default:
            print("❌ [TrainingAPI] Unknown decoding error")
        }
    }
}


// MARK: - Errors

enum TrainingAPIError: LocalizedError {
    case invalidResponse
    case shareNotFound
    case sessionNotFound
    case apiError(code: String, message: String)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response"
        case .shareNotFound:
            return "Share code not found or has been revoked"
        case .sessionNotFound:
            return "Session not found in this shared team"
        case .apiError(_, let message):
            return message
        }
    }
}
