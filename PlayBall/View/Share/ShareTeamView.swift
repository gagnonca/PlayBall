//
//  ShareTeamView.swift
//  PlayBall
//

import SwiftUI

struct ShareTeamView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss

    @State private var shareCode: String? = nil
    @State private var isGenerating = false
    @State private var errorMessage: String?
    @State private var showingRegenerateConfirm = false
    @State private var showingRevokeConfirm = false

    private var shareLink: String? {
        guard let code = shareCode else { return nil }
        return "https://getplayball.app/import?code=\(code)"
    }

    private var hasTrainingSessions: Bool {
        UserDefaults.standard.string(forKey: "shareCode_\(team.id.uuidString)") != nil
    }

    var body: some View {
        NavigationStack {
            ZStack {
                ColorGradient()

                ScrollView {
                    VStack(spacing: 32) {
                        Spacer().frame(height: 20)

                        // Mascot + team name
                        VStack(spacing: 12) {
                            TeamMascotView(teamID: team.id, emoji: team.mascotEmoji, size: 72, teamColors: team.colors)
                                .shadow(color: .black.opacity(0.2), radius: 8, y: 3)

                            Text(team.name)
                                .font(.title2.bold())
                                .foregroundStyle(.primary)

                            if hasTrainingSessions {
                                Label("Training sessions included", systemImage: "checkmark.circle.fill")
                                    .font(.caption.weight(.medium))
                                    .foregroundStyle(.primary.opacity(0.8))
                            }
                        }

                        // Code display
                        if let code = shareCode {
                            codeCard(code: code)
                        } else {
                            generateButton
                        }

                        if let error = errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundStyle(.red)
                                .padding(.horizontal, 40)
                        }

                        Spacer()
                    }
                    .padding(.horizontal, 24)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Share Team")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") { dismiss() }
                        .foregroundStyle(.primary)
                }
                if shareCode != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button("Regenerate Code", systemImage: "arrow.triangle.2.circlepath") {
                                showingRegenerateConfirm = true
                            }
                            Button("Stop Sharing", systemImage: "xmark.icloud", role: .destructive) {
                                showingRevokeConfirm = true
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(.primary)
                        }
                    }
                }
            }
            .confirmationDialog("Stop Sharing?", isPresented: $showingRevokeConfirm, titleVisibility: .visible) {
                Button("Stop Sharing", role: .destructive) {
                    Task {
                        await TeamShareService.shared.revokeShare(for: team.id)
                        shareCode = nil
                        dismiss()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This team will no longer be accessible via the share code. Other devices that have already imported it will keep their copy.")
            }
            .confirmationDialog("Regenerate Code?", isPresented: $showingRegenerateConfirm, titleVisibility: .visible) {
                Button("Regenerate", role: .destructive) {
                    Task {
                        // Clear stored code so pushTeam generates a new one
                        UserDefaults.standard.removeObject(forKey: TeamShareService.shareCodeKey(for: team.id))
                        shareCode = nil
                        await generate()
                    }
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The old code will stop working.")
            }
            .task {
                // If already shared, show the existing code; otherwise generate on appear
                if let existing = TeamShareService.shared.storedCode(for: team.id) {
                    shareCode = existing
                } else {
                    await generate()
                }
            }
        }
    }

    // MARK: - Code card

    private func codeCard(code: String) -> some View {
        VStack(spacing: 20) {
            // The code
            VStack(spacing: 8) {
                Text("Share Code")
                    .font(.subheadline)
                    .foregroundStyle(.primary.opacity(0.7))

                Text(code)
                    .font(.system(size: 40, weight: .bold, design: .monospaced))
                    .foregroundStyle(.primary)
                    .tracking(8)
                    .textSelection(.enabled)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 28)
            .background(
                RoundedRectangle(cornerRadius: 20)
                    .fill(.white.opacity(0.12))
                    .overlay(RoundedRectangle(cornerRadius: 20).strokeBorder(.white.opacity(0.2)))
            )

            // Action buttons
            HStack(spacing: 12) {
                actionButton(title: "Copy Code", icon: "doc.on.doc") {
                    UIPasteboard.general.string = code
                }

                if let link = shareLink {
                    actionButton(title: "Copy Link", icon: "link") {
                        UIPasteboard.general.string = link
                    }

                    ShareLink(
                        item: "Join my team \"\(team.name)\" on PlayBall! Use code \(code) or open: \(link)"
                    ) {
                        VStack(spacing: 6) {
                            Image(systemName: "square.and.arrow.up")
                                .font(.title3)
                            Text("Share")
                                .font(.caption.weight(.medium))
                        }
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(RoundedRectangle(cornerRadius: 14).fill(.white.opacity(0.15)))
                    }
                }
            }

            // Instructions
            VStack(alignment: .leading, spacing: 10) {
                instructionRow(number: "1", text: "Share the code or link with your assistant coach")
                instructionRow(number: "2", text: "They open PlayBall and tap \"Import Team\"")
                instructionRow(number: "3", text: "They enter the code or tap the link to import")
            }
            .padding(.top, 8)
        }
    }

    private func actionButton(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.title3)
                Text(title)
                    .font(.caption.weight(.medium))
            }
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(.white.opacity(0.15))
            )
        }
        .buttonStyle(.plain)
    }

    private func instructionRow(number: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.caption.bold())
                .foregroundStyle(.primary)
                .frame(width: 22, height: 22)
                .background(Circle().fill(.white.opacity(0.2)))

            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary.opacity(0.85))
        }
    }

    // MARK: - Generate button

    private var generateButton: some View {
        Button {
            Task { await generate() }
        } label: {
            HStack {
                if isGenerating {
                    ProgressView().tint(.white)
                } else {
                    Label("Generate Share Code", systemImage: "square.and.arrow.up")
                }
            }
            .font(.headline)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity)
            .frame(height: 54)
            .background(RoundedRectangle(cornerRadius: 16).fill(.blue))
        }
        .buttonStyle(.plain)
        .disabled(isGenerating)
    }

    // MARK: - Helpers

    private func generate() async {
        isGenerating = true
        errorMessage = nil
        do {
            shareCode = try await TeamShareService.shared.pushTeam(team)
        } catch {
            errorMessage = error.localizedDescription
        }
        isGenerating = false
    }

}
