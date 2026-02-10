//
//  Logger.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//

import Foundation

/// Simple logging utility with levels
enum Logger {
    enum Level: Int {
        case debug = 0
        case info = 1
        case warning = 2
        case error = 3
        
        var emoji: String {
            switch self {
            case .debug: return "🔍"
            case .info: return "ℹ️"
            case .warning: return "⚠️"
            case .error: return "❌"
            }
        }
    }
    
    /// Current log level - set to .warning or .error for production
    static var minimumLevel: Level = .debug
    
    static func debug(_ message: String, tag: String = "") {
        log(message, level: .debug, tag: tag)
    }
    
    static func info(_ message: String, tag: String = "") {
        log(message, level: .info, tag: tag)
    }
    
    static func warning(_ message: String, tag: String = "") {
        log(message, level: .warning, tag: tag)
    }
    
    static func error(_ message: String, tag: String = "") {
        log(message, level: .error, tag: tag)
    }
    
    private static func log(_ message: String, level: Level, tag: String) {
        guard level.rawValue >= minimumLevel.rawValue else { return }
        
        let tagString = tag.isEmpty ? "" : "[\(tag)] "
        print("\(level.emoji) \(tagString)\(message)")
    }
}
