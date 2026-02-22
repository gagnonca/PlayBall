//
//  ShareTokenEntryView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import SwiftUI

struct ShareTokenEntryView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @State private var shareToken = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    let onTokenSaved: (String) -> Void
    
    var body: some View {
        NavigationStack {
            ZStack {
                ColorGradient()
                
                ScrollView {
                    VStack(spacing: 32) {
                        Spacer()
                            .frame(height: 40)
                        
                        // Icon
                        Image(systemName: "link.circle.fill")
                            .font(.system(size: 80))
                            .foregroundStyle(.primary)
                        
                        // Title
                        VStack(spacing: 8) {
                            Text("Link Training Sessions")
                                .font(.title.bold())
                                .foregroundStyle(.primary)
                            
                            Text("Enter the share token from getplayball.app")
                                .font(.subheadline)
                                .foregroundStyle(.primary.opacity(0.8))
                                .multilineTextAlignment(.center)
                        }
                        
                        // Token input
                        VStack(spacing: 16) {
                            TextField("Share Token", text: $shareToken)
                                .font(.system(size: 20, weight: .medium, design: .monospaced))
                                .textCase(.lowercase)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.never)
                                .multilineTextAlignment(.center)
                                .padding()
                                .frame(height: 60)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(.white.opacity(0.15))
                                )
                                .foregroundStyle(.primary)
                                .onChange(of: shareToken) { oldValue, newValue in
                                    // Remove whitespace
                                    shareToken = newValue.trimmingCharacters(in: .whitespacesAndNewlines)
                                }
                            
                            if let error = errorMessage {
                                Text(error)
                                    .font(.caption)
                                    .foregroundStyle(.red)
                                    .padding(.horizontal)
                            }
                            
                            Button {
                                Task {
                                    await validateAndSave()
                                }
                            } label: {
                                HStack {
                                    if isLoading {
                                        ProgressView()
                                            .tint(.white)
                                    } else {
                                        Text("Link Sessions")
                                    }
                                }
                                .font(.headline)
                                .foregroundStyle(.primary)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(.blue)
                                )
                            }
                            .disabled(shareToken.isEmpty || isLoading)
                            .opacity(shareToken.isEmpty ? 0.5 : 1.0)
                        }
                        .padding(.horizontal, 40)
                        
                        // Instructions
                        VStack(alignment: .leading, spacing: 12) {
                            InstructionRow(
                                number: "1",
                                text: "Open getplayball.app in your browser"
                            )
                            
                            InstructionRow(
                                number: "2",
                                text: "Select your team"
                            )
                            
                            InstructionRow(
                                number: "3",
                                text: "Click \"Share\" and copy the token"
                            )
                            
                            InstructionRow(
                                number: "4",
                                text: "Paste the token above"
                            )
                        }
                        .padding(.horizontal, 40)
                        
                        Spacer()
                    }
                }
            }
            .navigationTitle("Link Training")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundStyle(.primary)
                }
            }
        }
    }
    
    private func validateAndSave() async {
        guard !shareToken.isEmpty else {
            print("⚠️ [TokenEntry] Empty token")
            return
        }
        
        print("🔐 [TokenEntry] Validating token for team: \(team.name)")
        print("🔐 [TokenEntry] Team ID: \(team.id)")
        print("🔐 [TokenEntry] Token: \(shareToken)")
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("🔐 [TokenEntry] Testing token by fetching sessions...")
            // Test the token by fetching sessions
            let response = try await TrainingAPIService.shared.fetchSessionList(shareCode: shareToken)
            
            print("✅ [TokenEntry] Token validation succeeded")
            
            // Response now has teamName directly instead of a team object
            guard !response.teamName.isEmpty else {
                print("❌ [TokenEntry] No team data in response")
                errorMessage = "Invalid response from server"
                isLoading = false
                return
            }
            
            print("✅ [TokenEntry] Team data valid: \(response.teamName)")
            
            // Save to UserDefaults (keyed by team ID)
            let key = "shareToken_\(team.id.uuidString)"
            print("💾 [TokenEntry] Saving token to UserDefaults with key: \(key)")
            UserDefaults.standard.set(shareToken, forKey: key)
            
            // Verify save
            if let saved = UserDefaults.standard.string(forKey: key) {
                print("✅ [TokenEntry] Token saved successfully: \(saved)")
            } else {
                print("⚠️ [TokenEntry] Token save verification failed")
            }
            
            isLoading = false
            
            print("✅ [TokenEntry] Dismissing and calling onTokenSaved")
            // Success - dismiss and notify
            dismiss()
            onTokenSaved(shareToken)
            
        } catch TrainingAPIError.shareNotFound {
            print("❌ [TokenEntry] Share not found error")
            isLoading = false
            errorMessage = "Share link not found or has been revoked"
            
        } catch let error as TrainingAPIError {
            print("❌ [TokenEntry] Training API error: \(error)")
            isLoading = false
            errorMessage = error.localizedDescription
            
        } catch {
            print("❌ [TokenEntry] Unexpected error: \(error)")
            print("❌ [TokenEntry] Error type: \(type(of: error))")
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
}

// InstructionRow is defined in ShareCodeEntryView.swift

#Preview {
    let mockTeam = Team(name: "Eagles U10", isActive: true)
    return ShareTokenEntryView(team: mockTeam, onTokenSaved: { _ in })
}
