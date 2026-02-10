//
//  SessionImageView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//

import SwiftUI

struct SessionImageView: View {
    let dataUrl: String
    @State private var image: UIImage?

    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.white.opacity(0.1))
                    .frame(height: 200)
                    .overlay {
                        ProgressView()
                            .tint(.white)
                    }
            }
        }
        .task {
            loadImage()
        }
    }

    private func loadImage() {
        // Parse data URL format: "data:image/png;base64,iVBORw0KGgo..."
        guard dataUrl.hasPrefix("data:image/") else { return }

        let components = dataUrl.components(separatedBy: ",")
        guard components.count == 2,
              let base64String = components.last,
              let data = Data(base64Encoded: base64String) else {
            return
        }

        image = UIImage(data: data)
    }
}
