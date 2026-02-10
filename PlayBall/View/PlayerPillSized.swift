//
//  PlayerPillSized.swift
//  PlayBall
//
//  Enhanced PlayerPill with size variants
//

import SwiftUI

enum PlayerPillSize {
    case small
    case medium
    case large
    
    var font: Font {
        switch self {
        case .small: return .caption
        case .medium: return .subheadline
        case .large: return .body.weight(.medium)
        }
    }
    
    var horizontalPadding: CGFloat {
        switch self {
        case .small: return 6
        case .medium: return 8
        case .large: return 10
        }
    }
    
    var verticalPadding: CGFloat {
        switch self {
        case .small: return 2
        case .medium: return 4
        case .large: return 6
        }
    }
    
    var borderWidth: CGFloat {
        switch self {
        case .small: return 1.5
        case .medium: return 2
        case .large: return 2.5
        }
    }
}

struct PlayerPillSized: View {
    let name: String
    let tint: Color
    var size: PlayerPillSize = .medium
    
    var body: some View {
        Text(name)
            .font(size.font)
            .lineLimit(1)
            .padding(.horizontal, size.horizontalPadding)
            .padding(.vertical, size.verticalPadding)
            .background(tint.opacity(0.25), in: Capsule())
            .overlay(
                Capsule().stroke(tint, lineWidth: size.borderWidth)
            )
    }
}

// MARK: - Convenience Extension

extension PlayerPill {
    init(name: String, tint: Color, size: PlayerPillSize) {
        self.name = name
        self.tint = tint
        // This is a workaround - we'll actually use PlayerPillSized for sized pills
    }
}

#Preview {
    VStack(spacing: 20) {
        VStack(alignment: .leading, spacing: 8) {
            Text("Small").font(.caption).foregroundStyle(.secondary)
            PlayerPillSized(name: "Alex Johnson", tint: .blue, size: .small)
        }
        
        VStack(alignment: .leading, spacing: 8) {
            Text("Medium").font(.caption).foregroundStyle(.secondary)
            PlayerPillSized(name: "Alex Johnson", tint: .blue, size: .medium)
        }
        
        VStack(alignment: .leading, spacing: 8) {
            Text("Large").font(.caption).foregroundStyle(.secondary)
            PlayerPillSized(name: "Alex Johnson", tint: .blue, size: .large)
        }
    }
    .padding()
}
