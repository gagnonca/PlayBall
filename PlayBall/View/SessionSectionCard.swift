//
//  SessionSectionCard.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//

import SwiftUI

struct SessionSectionCard: View {
    let section: SessionSection
    let index: Int
    @Binding var isExpanded: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // Header - Tappable to expand/collapse
            Button {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                    isExpanded.toggle()
                }
            } label: {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text("\(index). Activity")
                                .font(.title3.weight(.semibold))
                                .foregroundStyle(.white)

                            if let title = section.title, !title.isEmpty {
                                Text("·")
                                    .font(.title3.weight(.semibold))
                                    .foregroundStyle(.white.opacity(0.5))
                                Text(title)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        }
                    }

                    Spacer()

                    HStack(spacing: 8) {
                        if let duration = section.durationInMinutes {
                            HStack(spacing: 4) {
                                Image(systemName: "clock")
                                    .font(.caption2)
                                Text("\(duration) min")
                                    .font(.caption.weight(.semibold))
                            }
                            .foregroundStyle(.white.opacity(0.7))
                        }

                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.white.opacity(0.7))
                    }
                }
            }
            .buttonStyle(.plain)

            // Type badge
            Text(section.type)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    Capsule()
                        .fill(.white.opacity(0.25))
                )

            // Collapsible content
            if isExpanded {

            // Image (if available)
            if let imageDataUrl = section.imageDataUrl, !imageDataUrl.isEmpty {
                SessionImageView(dataUrl: imageDataUrl)
            }

            // Objective
            if let objective = section.objective, !objective.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Objective")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    Text(objective)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.08))
                )
            }

            // Organization
            if let organization = section.organization, !organization.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Organization")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    Text(organization)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.08))
                )
            }

            // Description (if separate from objective/organization)
            if let description = section.description, !description.isEmpty {
                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.9))
            }

            // Guided Q&A
            if let guidedQA = section.guidedQA, !guidedQA.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Guided Q&A")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    FormattedQAText(text: guidedQA)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.08))
                )
            }

            // Notes
            if let notes = section.notes, !notes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Notes")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    Text(notes)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.85))
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.08))
                )
            }

            // Player Actions
            if let actions = section.playerActions, !actions.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Player Actions")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(actions, id: \.self) { action in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "figure.run")
                                    .font(.caption2)
                                    .foregroundStyle(.white.opacity(0.6))
                                    .frame(width: 16)
                                Text(action)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.08))
                )
            }

            // Key Qualities
            if let qualities = section.keyQualities, !qualities.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Key Qualities")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(qualities, id: \.self) { quality in
                            HStack(alignment: .top, spacing: 8) {
                                Image(systemName: "star.fill")
                                    .font(.caption2)
                                    .foregroundStyle(.yellow)
                                    .frame(width: 16)
                                Text(quality)
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                        }
                    }
                }
                .padding()
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.white.opacity(0.08))
                )
            }

            // Variations
            if let variations = section.variations, !variations.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Variations")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)

                    ForEach(Array(variations.enumerated()), id: \.element.id) { varIndex, variation in
                        VariationCard(variation: variation, index: varIndex + 1)
                    }
                }
            }
            } // End of isExpanded
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(.white.opacity(0.12))
        )
    }
}

// MARK: - Variation Card

struct VariationCard: View {
    let variation: SectionVariation
    let index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Variation \(index)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.9))

            if let title = variation.title, !title.isEmpty {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.85))
            }

            // Image (if available)
            if let imageDataUrl = variation.imageDataUrl, !imageDataUrl.isEmpty {
                SessionImageView(dataUrl: imageDataUrl)
            }

            // Objective & Organization in columns (like web version)
            if (variation.objective != nil && !variation.objective!.isEmpty) ||
               (variation.organization != nil && !variation.organization!.isEmpty) {
                HStack(alignment: .top, spacing: 12) {
                    if let objective = variation.objective, !objective.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Objective")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                                .textCase(.uppercase)
                            Text(objective)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }

                    if let organization = variation.organization, !organization.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Organization")
                                .font(.caption2.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                                .textCase(.uppercase)
                            Text(organization)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }

            // Description (if separate)
            if let description = variation.description, !description.isEmpty {
                Text(description)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))
            }

            // Notes
            if let notes = variation.notes, !notes.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.white.opacity(0.7))
                        .textCase(.uppercase)
                    Text(notes)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.8))
                }
            }

            if let actions = variation.playerActions, !actions.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(actions, id: \.self) { action in
                        HStack(alignment: .top, spacing: 6) {
                            Text("•")
                                .foregroundStyle(.white.opacity(0.6))
                            Text(action)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }
            }

            if let guidedQA = variation.guidedQA, !guidedQA.isEmpty {
                FormattedQAText(text: guidedQA)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(.white.opacity(0.08))
        )
    }
}
