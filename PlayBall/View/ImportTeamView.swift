//
//  ImportTeamView.swift
//  PlayBall
//

import SwiftUI

struct ImportTeamView: View {
    /// Pre-filled when opened via deep link; nil for manual entry
    var prefillCode: String? = nil

    @Environment(\.dismiss) private var dismiss
    @State private var code = ""
    @State private var preview: TeamSharePreview?
    @State private var isLoadingPreview = false
    @State private var isImporting = false
    @State private var errorMessage: String?
    @State private var didAdd = false

    var body: some View {
        NavigationStack {
            ZStack {
                ColorGradient()

                ScrollView {
                    VStack(spacing: 32) {
                        Spacer().frame(height: 20)

                        // Icon
                        Image(systemName: "person.2.circle.fill")
                            .font(.system(size: 72))
                            .foregroundStyle(.primary)

                        // Title
                        VStack(spacing: 8) {
                            Text("Import Team")
                                .font(.title.bold())
                                .foregroundStyle(.primary)
                            Text("Enter a 6-character code from a PlayBall coach")
                                .font(.subheadline)
                                .foregroundStyle(.primary.opacity(0.8))
                                .multilineTextAlignment(.center)
                        }

                        // Code input
                        VStack(spacing: 16) {
                            TextField("ABC2D9", text: $code)
                                .font(.system(size: 32, weight: .bold, design: .monospaced))
                                .textCase(.uppercase)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                                .multilineTextAlignment(.center)
                                .tracking(6)
                                .padding()
                                .frame(height: 72)
                                .background(RoundedRectangle(cornerRadius: 16).fill(.white.opacity(0.15)))
                                .foregroundStyle(.primary)
                                .onChange(of: code) { _, new in
                                    let filtered = String(
                                        new.uppercased()
                                            .filter { $0.isLetter || $0.isNumber }
                                            .prefix(6)
                                    )
                                    code = filtered
                                    // Clear preview if code changes
                                    if filtered.count < 6 {
                                        preview = nil
                                        errorMessage = nil
                                    }
                                }

                            if let error = errorMessage {
                                HStack(spacing: 6) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption)
                                    Text(error)
                                        .font(.caption)
                                }
                                .foregroundStyle(.red)
                            }

                            // Preview or fetch button
                            if let preview {
                                previewCard(preview)
                            } else {
                                Button {
                                    Task { await fetchPreview() }
                                } label: {
                                    HStack {
                                        if isLoadingPreview {
                                            ProgressView().tint(.white)
                                        } else {
                                            Text("Preview Team")
                                        }
                                    }
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 52)
                                    .background(
                                        RoundedRectangle(cornerRadius: 16)
                                            .fill(code.count == 6 ? Color.blue : Color.gray)
                                    )
                                }
                                .buttonStyle(.plain)
                                .disabled(code.count != 6 || isLoadingPreview)
                            }
                        }
                        .padding(.horizontal, 40)

                        Spacer()
                    }
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Import Team")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") { dismiss() }
                        .foregroundStyle(.primary)
                }
            }
            .task {
                if let prefill = prefillCode {
                    code = prefill
                    await fetchPreview()
                }
            }
        }
    }

    // MARK: - Preview card

    private func previewCard(_ p: TeamSharePreview) -> some View {
        VStack(spacing: 20) {
            // Team info
            VStack(spacing: 12) {
                if let emoji = p.mascotEmoji {
                    Text(emoji).font(.system(size: 52))
                } else {
                    Image(systemName: "sportscourt.fill")
                        .font(.system(size: 40))
                        .foregroundStyle(.primary.opacity(0.6))
                }

                Text(p.teamName)
                    .font(.title2.bold())
                    .foregroundStyle(.primary)

                HStack(spacing: 16) {
                    Label("\(p.playerCount) players", systemImage: "person.3")
                    Label("\(p.gameCount) games", systemImage: "calendar")
                }
                .font(.subheadline)
                .foregroundStyle(.primary.opacity(0.8))

                if p.trainingShareCode != nil {
                    Label("Training sessions included", systemImage: "checkmark.circle.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.green)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.white.opacity(0.12))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.2)))
            )

            Button {
                Task { await addTeam() }
            } label: {
                HStack {
                    if isImporting {
                        ProgressView().tint(.white)
                    } else {
                        Label("Add Team", systemImage: "plus.circle.fill")
                    }
                }
                .font(.headline)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 52)
                .background(RoundedRectangle(cornerRadius: 16).fill(.green))
            }
            .buttonStyle(.plain)
            .disabled(isImporting)
        }
    }

    // MARK: - Actions

    private func fetchPreview() async {
        isLoadingPreview = true
        errorMessage = nil
        do {
            preview = try await TeamShareService.shared.fetchPreview(code: code)
        } catch TeamShareError.notFound {
            errorMessage = "Code not found or has been revoked"
        } catch {
            errorMessage = "Connection error. Please try again."
        }
        isLoadingPreview = false
    }

    private func addTeam() async {
        isImporting = true
        errorMessage = nil
        do {
            let team = try await TeamShareService.shared.importTeam(code: code)
            Coach.shared.saveTeam(team)
            dismiss()
        } catch {
            errorMessage = error.localizedDescription
        }
        isImporting = false
    }
}
