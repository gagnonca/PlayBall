//
//  WhatsNewView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//

import SwiftUI

struct WhatsNewView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 0) {
            Spacer()

            // Header
            VStack(spacing: 12) {
                Image(systemName: "sparkles")
                    .font(.system(size: 44))
                    .foregroundStyle(.primary)

                Text("What's New")
                    .font(.largeTitle.bold())

                Text("PlayBall v2")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            .padding(.bottom, 40)

            // Feature cards
            VStack(spacing: 16) {
                featureCard(
                    icon: "sportscourt.fill",
                    title: "Redesigned for Game Day",
                    description: "Built around what coaches need on the field. Faster access to lineups, rosters, and game details."
                )

                featureCard(
                    icon: "figure.run",
                    title: "Training Sessions",
                    description: "Link your getplayball.app account to access and review training sessions right from the app."
                )
            }
            .padding(.horizontal)

            Spacer()

            // Get Started button
            Button {
                dismiss()
            } label: {
                Text("Get Started")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(
                        RoundedRectangle(cornerRadius: 16)
                            .fill(.blue)
                    )
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 40)
        }
        .background(.ultraThinMaterial)
        .interactiveDismissDisabled()
    }

    private func featureCard(icon: String, title: String, description: String) -> some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(.blue)
                .frame(width: 44, height: 44)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.blue.opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.body.weight(.semibold))

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(.ultraThinMaterial)
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(.white.opacity(0.2), lineWidth: 1)
                )
        )
    }
}

#Preview {
    WhatsNewView()
}
