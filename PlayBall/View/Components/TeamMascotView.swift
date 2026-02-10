//
//  TeamMascotView.swift
//  PlayBall
//

import SwiftUI

struct TeamMascotView: View {
    let teamID: UUID
    let emoji: String?
    var size: CGFloat = 44
    var teamColors: Team.TeamColors? = nil

    @State private var mascotImage: UIImage?

    private var ringWidth: CGFloat { max(2, size * 0.05) }

    var body: some View {
        mascotContent
            .frame(width: size, height: size)
            .overlay {
                if let teamColors {
                    Circle()
                        .strokeBorder(
                            AngularGradient(
                                colors: [Color(hex: teamColors.homeHex), Color(hex: teamColors.awayHex), Color(hex: teamColors.homeHex)],
                                center: .center
                            ),
                            lineWidth: ringWidth
                        )
                }
            }
            .task {
                mascotImage = MascotImageStore.shared.loadImage(for: teamID)
            }
    }

    @ViewBuilder
    private var mascotContent: some View {
        if let mascotImage {
            Image(uiImage: mascotImage)
                .resizable()
                .scaledToFill()
                .frame(width: size, height: size)
                .clipShape(Circle())
        } else if let emoji {
            Text(emoji)
                .font(.system(size: size * 0.7))
        } else {
            Image(systemName: "sportscourt.fill")
                .font(.system(size: size * 0.5))
                .foregroundStyle(.secondary)
        }
    }
}
