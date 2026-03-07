//
//  PlayerPill.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/16/25.
//

import SwiftUI

enum PlayerPillSize {
    case small, medium, large

    var font: Font {
        switch self {
        case .small:  .caption
        case .medium: .subheadline
        case .large:  .body.weight(.medium)
        }
    }

    var horizontalPadding: CGFloat {
        switch self {
        case .small:  4
        case .medium: 8
        case .large:  10
        }
    }

    var verticalPadding: CGFloat {
        switch self {
        case .small:  2
        case .medium: 4
        case .large:  6
        }
    }

    var borderWidth: CGFloat {
        switch self {
        case .small:  1.5
        case .medium: 2
        case .large:  2.5
        }
    }
}

struct PlayerPill: View {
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
            .overlay(Capsule().stroke(tint, lineWidth: size.borderWidth))
    }
}

#Preview {
    VStack(alignment: .leading, spacing: 12) {
        PlayerPill(name: "Alex Johnson", tint: .blue, size: .small)
        PlayerPill(name: "Alex Johnson", tint: .blue, size: .medium)
        PlayerPill(name: "Alex Johnson", tint: .blue, size: .large)
    }
    .padding()
}
