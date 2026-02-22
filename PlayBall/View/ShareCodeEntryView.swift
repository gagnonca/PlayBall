//
//  ShareCodeEntryView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//  Updated: Share code flow with 6-character codes
//

import SwiftUI

struct ShareCodeEntryView: View {
    let team: Team
    @Environment(\.dismiss) private var dismiss
    @State private var shareCode = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    
    let onCodeSaved: (String) -> Void
    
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
                            
                            Text("Enter the 6-character share code from getplayball.app")
                                .font(.subheadline)
                                .foregroundStyle(.primary.opacity(0.8))
                                .multilineTextAlignment(.center)
                        }
                        
                        // Code input
                        VStack(spacing: 16) {
                            TextField("ABC123", text: $shareCode)
                                .font(.system(size: 28, weight: .bold, design: .rounded))
                                .textCase(.uppercase)
                                .autocorrectionDisabled()
                                .textInputAutocapitalization(.characters)
                                .multilineTextAlignment(.center)
                                .padding()
                                .frame(height: 70)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(.white.opacity(0.15))
                                )
                                .foregroundStyle(.primary)
                                .onChange(of: shareCode) { oldValue, newValue in
                                    // Clean input - alphanumeric only, max 6 chars
                                    let filtered = newValue
                                        .uppercased()
                                        .filter { $0.isLetter || $0.isNumber }
                                        .prefix(6)
                                    shareCode = String(filtered)
                                }
                            
                            if let error = errorMessage {
                                HStack(spacing: 8) {
                                    Image(systemName: "exclamationmark.triangle.fill")
                                        .font(.caption)
                                    Text(error)
                                        .font(.caption)
                                }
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
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(
                                    RoundedRectangle(cornerRadius: 16)
                                        .fill(shareCode.count == 6 ? .blue : .gray)
                                )
                            }
                            .buttonStyle(.plain)
                            .disabled(shareCode.count != 6 || isLoading)
                        }
                        .padding(.horizontal, 40)
                        
                        // Instructions
                        VStack(alignment: .leading, spacing: 12) {
                            InstructionRow(
                                number: "1",
                                text: "Open getplayball.app in your browser",
                                url: URL(string: "https://getplayball.app/share/new?ref=ios-app")
                            )
                            
                            InstructionRow(
                                number: "2",
                                text: "Select your team and sessions"
                            )
                            
                            InstructionRow(
                                number: "3",
                                text: "Click \"Share\" to generate a code"
                            )
                            
                            InstructionRow(
                                number: "4",
                                text: "Enter the 6-character code above"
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
        guard shareCode.count == 6 else {
            print("⚠️ [CodeEntry] Invalid code length: \(shareCode.count)")
            errorMessage = "Code must be 6 characters"
            return
        }
        
        print("🔐 [CodeEntry] Validating code for team: \(team.name)")
        print("🔐 [CodeEntry] Team ID: \(team.id)")
        print("🔐 [CodeEntry] Code: \(shareCode)")
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("🔐 [CodeEntry] Testing code by fetching sessions...")
            // Test the code by fetching session list
            let response = try await TrainingAPIService.shared.fetchSessionList(shareCode: shareCode)
            
            print("✅ [CodeEntry] Code validation succeeded")
            print("✅ [CodeEntry] Team data valid: \(response.teamName)")
            print("✅ [CodeEntry] Sessions count: \(response.sessions.count)")
            
            // Save to UserDefaults (keyed by team ID)
            let key = "shareCode_\(team.id.uuidString)"
            print("💾 [CodeEntry] Saving code to UserDefaults with key: \(key)")
            UserDefaults.standard.set(shareCode, forKey: key)
            
            // Verify save
            if let saved = UserDefaults.standard.string(forKey: key) {
                print("✅ [CodeEntry] Code saved successfully: \(saved)")
            } else {
                print("⚠️ [CodeEntry] Code save verification failed")
            }
            
            isLoading = false
            
            print("✅ [CodeEntry] Dismissing and calling onCodeSaved")
            // Success - dismiss and notify
            dismiss()
            onCodeSaved(shareCode)
            
        } catch TrainingAPIError.shareNotFound {
            print("❌ [CodeEntry] Share not found error")
            isLoading = false
            errorMessage = "Invalid code or expired"
            
        } catch let error as TrainingAPIError {
            print("❌ [CodeEntry] Training API error: \(error)")
            isLoading = false
            errorMessage = error.localizedDescription
            
        } catch {
            print("❌ [CodeEntry] Unexpected error: \(error)")
            print("❌ [CodeEntry] Error type: \(type(of: error))")
            isLoading = false
            errorMessage = "Connection error. Please try again."
        }
    }
}

struct InstructionRow: View {
    @Environment(\.openURL) private var openURL
    let number: String
    let text: String
    var url: URL? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(number)
                .font(.body.weight(.bold))
                .foregroundStyle(.primary)
                .frame(width: 28, height: 28)
                .background(
                    Circle()
                        .fill(.white.opacity(0.2))
                )

            if let url {
                Button {
                    openURL(url)
                } label: {
                    HStack(spacing: 4) {
                        Text(text)
                            .font(.body)
                            .foregroundStyle(.primary.opacity(0.9))
                        Image(systemName: "arrow.up.right.square")
                            .font(.caption)
                            .foregroundStyle(.primary.opacity(0.6))
                    }
                }
                .buttonStyle(.plain)
            } else {
                Text(text)
                    .font(.body)
                    .foregroundStyle(.primary.opacity(0.9))
            }
        }
    }
}

#Preview {
    let mockTeam = Team(name: "Eagles U10", isActive: true)
    return ShareCodeEntryView(team: mockTeam, onCodeSaved: { _ in })
}
