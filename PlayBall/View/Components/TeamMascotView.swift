//
//  TeamMascotView.swift
//  PlayBall
//

import SwiftUI

struct TeamMascotView: View {
    let teamID: UUID
    let emoji: String?
    var size: CGFloat = 44

    @State private var mascotImage: UIImage?

    var body: some View {
        Group {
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
        .task {
            mascotImage = MascotImageStore.shared.loadImage(for: teamID)
        }
    }
}
