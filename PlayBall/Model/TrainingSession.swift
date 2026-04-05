//
//  TrainingSession.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//  Updated: Share code flow with 6-character codes
//

import Foundation

// MARK: - API Response Models

/// Response from GET /api/share/{code}/sessions (lightweight list)
struct SessionListResponse: Codable {
    let success: Bool
    let teamName: String
    let ageGroup: String
    let sessions: [SessionListItem]
    let error: String?
    let message: String?
}

/// Lightweight session metadata for list view
struct SessionListItem: Identifiable, Codable, Hashable {
    let id: String
    let title: String
    let date: String?
    
    var parsedDate: Date? {
        guard let dateString = date, !dateString.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone.current
        return formatter.date(from: dateString)
    }
    
    var isUpcoming: Bool {
        guard let date = parsedDate else { return false }
        return date >= Calendar.current.startOfDay(for: Date())
    }
    
    var isPast: Bool {
        guard let date = parsedDate else { return false }
        return date < Calendar.current.startOfDay(for: Date())
    }
    
    var isDraft: Bool {
        return date == nil || date?.isEmpty == true
    }
}

/// Response from GET /api/share/{code}/sessions/{id} (full detail)
struct SessionDetailResponse: Codable {
    let success: Bool
    let teamName: String
    let ageGroup: String
    let session: TrainingSession
    let error: String?
    let message: String?
}

/// Generic error response
struct ErrorResponse: Codable {
    let success: Bool
    let error: String?
    let message: String?
}

// MARK: - Training Session Models

struct TrainingSession: Identifiable, Codable, Hashable {
    let id: String
    let summary: SessionSummary
    let sections: [SessionSection]?
    let notes: String?
    
    var date: Date? {
        guard let dateString = summary.date, !dateString.isEmpty else { return nil }
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.timeZone = TimeZone.current
        return formatter.date(from: dateString)
    }
    
    var isUpcoming: Bool {
        guard let date = date else { return false }
        return date >= Calendar.current.startOfDay(for: Date())
    }
    
    var isPast: Bool {
        guard let date = date else { return false }
        return date < Calendar.current.startOfDay(for: Date())
    }
    
    var isDraft: Bool {
        return summary.date == nil || summary.date?.isEmpty == true
    }
}

struct SessionSummary: Codable, Hashable {
    let title: String?
    let date: String? // "2026-02-10" or nil
    let duration: String? // String like "60", not a number
    let moment: String? // "Attacking" | "Defending" | "Transition to Attack" | "Transition to Defense"
    let ageGroup: String?
    let playerActions: [String]?
    let keyQualities: [String]?
    let notes: String?
    let keywords: String?
    let reflectionNotes: String?

    var durationInMinutes: Int? {
        guard let duration = duration else { return nil }
        return Int(duration)
    }
}

struct SessionSection: Identifiable, Codable, Hashable {
    let id: String
    let type: String // "Play" or "Practice"
    let name: String?
    let time: String? // String like "15"
    let objective: String?
    let organization: String?
    let notes: String?
    let playerActions: [String]?
    let keyQualities: [String]?
    let guidedQA: String?
    let imageDataUrl: String?
    let variations: [SectionVariation]?

    var durationInMinutes: Int? {
        guard let time = time else { return nil }
        return Int(time)
    }
}

struct SectionVariation: Identifiable, Codable, Hashable {
    let id: String
    let name: String?
    let objective: String?
    let organization: String?
    let notes: String?
    let playerActions: [String]?
    let keyQualities: [String]?
    let guidedQA: String?
    let imageDataUrl: String?
}

