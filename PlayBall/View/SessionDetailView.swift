//
//  SessionDetailView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//

import SwiftUI

struct SessionDetailView: View {
    let shareCode: String
    let sessionId: String
    
    @Environment(\.dismiss) private var dismiss
    @State private var session: TrainingSession?
    @State private var teamName: String?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var expandedSections: Set<String> = []
    
    var body: some View {
        NavigationStack {
            ZStack {
                ColorGradient()
                
                if isLoading {
                    ProgressView("Loading session...")
                        .tint(.white)
                        .foregroundStyle(.white)
                } else if let error = errorMessage {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 60))
                            .foregroundStyle(.red)
                        
                        Text("Error Loading Session")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        
                        Text(error)
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        
                        Button {
                            Task {
                                await loadSession()
                            }
                        } label: {
                            Label("Try Again", systemImage: "arrow.clockwise")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 24)
                                .padding(.vertical, 12)
                                .background(
                                    Capsule()
                                        .fill(.blue)
                                )
                        }
                    }
                    .padding()
                } else if let session = session {
                    ScrollView {
                        VStack(spacing: 24) {
                            // Header
                            VStack(spacing: 8) {
                                if let teamName = teamName {
                                    Text(teamName)
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(.white.opacity(0.7))
                                        .textCase(.uppercase)
                                }
                                
                                Text(session.summary.title ?? "Training Session")
                                    .font(.title.bold())
                                    .foregroundStyle(.white)
                                    .multilineTextAlignment(.center)
                                
                                if let date = session.date {
                                    Text(date, style: .date)
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                            }
                            .padding(.top, 20)
                            .padding(.horizontal)
                            
                            // Summary Info
                            HStack(spacing: 20) {
                                if let duration = session.summary.durationInMinutes {
                                    InfoPill(icon: "clock", text: "\(duration) min")
                                }
                                
                                if let playerCount = session.summary.playerCountInt {
                                    InfoPill(icon: "person.2", text: "\(playerCount) players")
                                }
                            }
                            
                            // Session Info Card
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Session Info")
                                    .font(.title2.bold())
                                    .foregroundStyle(.white)
                                
                                HStack(spacing: 40) {
                                    if let theme = session.summary.theme, !theme.isEmpty {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("Moment")
                                                .font(.subheadline)
                                                .foregroundStyle(.white.opacity(0.7))
                                            Text(theme)
                                                .font(.body)
                                                .foregroundStyle(.white)
                                        }
                                    }
                                    
                                    if let duration = session.summary.durationInMinutes {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text("Duration")
                                                .font(.subheadline)
                                                .foregroundStyle(.white.opacity(0.7))
                                            Text("\(duration) min")
                                                .font(.body)
                                                .foregroundStyle(.white)
                                        }
                                    }
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding()
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(.white.opacity(0.1))
                            )
                            .padding(.horizontal)
                            
                            // Notes
                            if let notes = session.notes, !notes.isEmpty {
                                InfoCard(title: "Notes", content: notes)
                                    .padding(.horizontal)
                            }
                            
                            // Sections
                            if let sections = session.sections, !sections.isEmpty {
                                VStack(spacing: 16) {
                                    HStack {
                                        Text("Sections (\(sections.count))")
                                            .font(.title2.bold())
                                            .foregroundStyle(.white)
                                        
                                        Spacer()
                                        
                                        Button {
                                            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                                if expandedSections.count == sections.count {
                                                    // All expanded, so collapse all
                                                    expandedSections.removeAll()
                                                } else {
                                                    // Some or none expanded, so expand all
                                                    expandedSections = Set(sections.map { $0.id })
                                                }
                                            }
                                        } label: {
                                            HStack(spacing: 4) {
                                                Image(systemName: expandedSections.count == sections.count ? "chevron.up.circle.fill" : "chevron.down.circle.fill")
                                                    .font(.subheadline)
                                                Text(expandedSections.count == sections.count ? "Collapse All" : "Expand All")
                                                    .font(.subheadline.weight(.medium))
                                            }
                                            .foregroundStyle(.white.opacity(0.8))
                                        }
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.horizontal)
                                    
                                    ForEach(Array(sections.enumerated()), id: \.element.id) { index, section in
                                        SessionSectionCard(
                                            section: section,
                                            index: index + 1,
                                            isExpanded: Binding(
                                                get: { expandedSections.contains(section.id) },
                                                set: { isExpanded in
                                                    if isExpanded {
                                                        expandedSections.insert(section.id)
                                                    } else {
                                                        expandedSections.remove(section.id)
                                                    }
                                                }
                                            )
                                        )
                                            .padding(.horizontal)
                                    }
                                }
                                .padding(.top, 8)
                            }
                            
                            Spacer()
                                .frame(height: 40)
                        }
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundStyle(.white)
                }
            }
        }
        .task {
            await loadSession()
        }
    }
    
    private func loadSession() async {
        print("🔍 [SessionDetail] Loading session detail")
        print("🔍 [SessionDetail] Share code: \(shareCode)")
        print("🔍 [SessionDetail] Session ID: \(sessionId)")
        
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await TrainingAPIService.shared.fetchSessionDetail(
                shareCode: shareCode,
                sessionId: sessionId
            )
            
            print("✅ [SessionDetail] Session loaded successfully")
            print("✅ [SessionDetail] Team: \(response.teamName)")
            print("✅ [SessionDetail] Title: \(response.session.summary.title ?? "nil")")
            
            session = response.session
            teamName = response.teamName
            
            // Initialize all sections as expanded by default
            if let sections = response.session.sections {
                expandedSections = Set(sections.map { $0.id })
            }
            
            isLoading = false
            
        } catch TrainingAPIError.sessionNotFound {
            print("❌ [SessionDetail] Session not found")
            isLoading = false
            errorMessage = "Session not found"
            
        } catch let error as TrainingAPIError {
            print("❌ [SessionDetail] API error: \(error)")
            isLoading = false
            errorMessage = error.localizedDescription
            
        } catch {
            print("❌ [SessionDetail] Unexpected error: \(error)")
            isLoading = false
            errorMessage = "Failed to load session"
        }
    }
}

#Preview("Good") {
    SessionDetailView(shareCode: "TZV5DH", sessionId: "5876d1705210b819c1e780058")
}

#Preview("Error") {
    SessionDetailView(shareCode: "TZV5DH", sessionId: "FAKE")
}
