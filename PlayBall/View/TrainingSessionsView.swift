//
//  TrainingSessionsView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//  Updated: Share code flow with 6-character codes
//

import SwiftUI

struct SessionSelection: Identifiable {
    let id: String
    let sessionId: String
    let shareCode: String
    
    init(sessionId: String, shareCode: String) {
        self.id = sessionId
        self.sessionId = sessionId
        self.shareCode = shareCode
    }
}

struct TrainingSessionsView: View {
    let team: Team
    @Binding var isDismissed: Bool
    @State private var sessionList: SessionListResponse?
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showingCodeEntry = false
    @State private var showingPastSessions = false
    @State private var selectedSession: SessionSelection?

    private var shareCode: String? {
        UserDefaults.standard.string(forKey: "shareCode_\(team.id.uuidString)")
    }

    var isLinked: Bool {
        shareCode != nil
    }

    private var dismissedKey: String {
        "trainingDismissed_\(team.id.uuidString)"
    }
    
    private var upcomingSessions: [SessionListItem] {
        sessionList?.sessions.filter { $0.isUpcoming }.sorted { 
            ($0.parsedDate ?? .distantFuture) < ($1.parsedDate ?? .distantFuture)
        } ?? []
    }
    
    private var pastSessions: [SessionListItem] {
        sessionList?.sessions.filter { $0.isPast }.sorted { 
            ($0.parsedDate ?? .distantPast) > ($1.parsedDate ?? .distantPast)
        } ?? []
    }
    
    private var draftSessions: [SessionListItem] {
        sessionList?.sessions.filter { $0.isDraft } ?? []
    }
    
    var body: some View {
        if !isLinked && isDismissed {
            EmptyView()
        } else {
            cardContent
        }
    }

    private var cardContent: some View {
        GlassCard(
            title: "Training Sessions",
            sfSymbol: "figure.run",
            buttonSymbol: isLinked ? "arrow.clockwise" : nil,
            onButtonTap: isLinked ? { Task { await refresh() } } : nil
        ) {
            VStack(spacing: 12) {
                if !isLinked {
                    discoveryCardView
                } else if isLoading {
                    loadingView
                } else if let error = errorMessage {
                    errorView(error)
                } else if sessionList == nil {
                    // First load
                    Button {
                        Task { await refresh() }
                    } label: {
                        Label("Load Training Sessions", systemImage: "arrow.clockwise")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.primary)
                    }
                    .buttonStyle(.plain)
                    .padding(.vertical, 8)
                } else {
                    sessionsListView
                }
            }
        }
        .sheet(isPresented: $showingCodeEntry) {
            ShareCodeEntryView(team: team) { code in
                Task { await refresh() }
            }
        }
        .sheet(item: $selectedSession) { selection in
            SessionDetailView(
                shareCode: selection.shareCode,
                sessionId: selection.sessionId
            )
        }
        .task {
            print("👀 [TrainingView] View appeared for team: \(team.name)")
            print("👀 [TrainingView] Team ID: \(team.id)")
            print("👀 [TrainingView] Is linked: \(isLinked)")
            print("👀 [TrainingView] Share code: \(shareCode ?? "nil")")
            print("👀 [TrainingView] Session list: \(sessionList?.teamName ?? "nil")")
            
            if isLinked && sessionList == nil {
                print("🔄 [TrainingView] Auto-refreshing on first load")
                await refresh()
            }
        }
    }
    
    // MARK: - Discovery Card View

    @Environment(\.openURL) private var openURL

    private var discoveryCardView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    openURL(URL(string: "https://getplayball.app/share/new?ref=ios-app")!)
                } label: {
                    HStack(spacing: 4) {
                        Text("Link training sessions from")
                            .foregroundStyle(.secondary)
                        Text("getplayball.app")
                            .foregroundStyle(.blue)
                    }
                    .font(.subheadline)
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    withAnimation {
                        isDismissed = true
                        UserDefaults.standard.set(true, forKey: dismissedKey)
                    }
                } label: {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(6)
                        .background(
                            Circle()
                                .fill(.primary.opacity(0.08))
                        )
                }
                .buttonStyle(.plain)
            }

            Button {
                showingCodeEntry = true
            } label: {
                Label("Get Started", systemImage: "link")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(.blue)
                    )
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
    }
    
    // MARK: - Loading View
    
    private var loadingView: some View {
        HStack {
            ProgressView()
                .controlSize(.small)
            Text("Loading sessions...")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }
    
    // MARK: - Error View
    
    private func errorView(_ message: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "exclamationmark.triangle")
                    .font(.subheadline)
                Text("Error")
                    .font(.subheadline.weight(.medium))
            }
            .foregroundStyle(.red)
            
            Text(message)
                .font(.caption)
                .foregroundStyle(.secondary)
            
            HStack(spacing: 12) {
                Button {
                    Task { await refresh() }
                } label: {
                    Label("Try Again", systemImage: "arrow.clockwise")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)

                Button {
                    // Clear code and show entry again
                    UserDefaults.standard.removeObject(forKey: "shareCode_\(team.id.uuidString)")
                    showingCodeEntry = true
                } label: {
                    Label("Update Code", systemImage: "link")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 4)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 8)
    }
    
    // MARK: - Sessions List View
    
    private var sessionsListView: some View {
        VStack(spacing: 12) {
            // Upcoming sessions
            if upcomingSessions.isEmpty && pastSessions.isEmpty && draftSessions.isEmpty {
                Text("No training sessions yet")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 8)
            } else {
                // Upcoming
                if !upcomingSessions.isEmpty {
                    ForEach(upcomingSessions) { session in
                        Button {
                            if let code = shareCode {
                                selectedSession = SessionSelection(
                                    sessionId: session.id,
                                    shareCode: code
                                )
                            }
                        } label: {
                            SessionRowCard(session: session, isPast: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                // Drafts (no date)
                if !draftSessions.isEmpty {
                    ForEach(draftSessions) { session in
                        Button {
                            if let code = shareCode {
                                selectedSession = SessionSelection(
                                    sessionId: session.id,
                                    shareCode: code
                                )
                            }
                        } label: {
                            SessionRowCard(session: session, isPast: false)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                // Past sessions - collapsible
                if !pastSessions.isEmpty {
                    Button {
                        withAnimation {
                            showingPastSessions.toggle()
                        }
                    } label: {
                        HStack {
                            Text("Past Sessions (\(pastSessions.count))")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.primary.opacity(0.7))
                            
                            Spacer()
                            
                            Image(systemName: showingPastSessions ? "chevron.up" : "chevron.down")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.primary.opacity(0.5))
                        }
                        .padding(.vertical, 8)
                        .contentShape(Rectangle())
                    }
                    
                    if showingPastSessions {
                        ForEach(pastSessions) { session in
                            Button {
                                if let code = shareCode {
                                    selectedSession = SessionSelection(
                                        sessionId: session.id,
                                        shareCode: code
                                    )
                                }
                            } label: {
                                SessionRowCard(session: session, isPast: true)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Refresh
    
    private func refresh() async {
        guard let code = shareCode else {
            print("⚠️ [TrainingView] No share code found for team \(team.id)")
            return
        }
        
        print("🔄 [TrainingView] Starting refresh for team: \(team.name)")
        print("🔄 [TrainingView] Share code: \(code)")
        
        isLoading = true
        errorMessage = nil
        
        do {
            print("🔄 [TrainingView] Calling API...")
            let response = try await TrainingAPIService.shared.fetchSessionList(shareCode: code)
            
            print("✅ [TrainingView] API call succeeded")
            print("✅ [TrainingView] Team data received: \(response.teamName)")
            print("✅ [TrainingView] Total sessions: \(response.sessions.count)")
            
            sessionList = response
            
            // Log session breakdown
            let upcoming = response.sessions.filter { $0.isUpcoming }
            let past = response.sessions.filter { $0.isPast }
            let drafts = response.sessions.filter { $0.isDraft }
            
            print("📊 [TrainingView] Upcoming: \(upcoming.count)")
            print("📊 [TrainingView] Past: \(past.count)")
            print("📊 [TrainingView] Drafts: \(drafts.count)")
            
            isLoading = false
            print("✅ [TrainingView] Refresh completed successfully")
            
        } catch TrainingAPIError.shareNotFound {
            print("❌ [TrainingView] Share not found error")
            isLoading = false
            errorMessage = "Share code not found or has been revoked. Please update your share code."
            
        } catch let error as TrainingAPIError {
            print("❌ [TrainingView] Training API error: \(error)")
            isLoading = false
            errorMessage = error.localizedDescription
            
        } catch {
            print("❌ [TrainingView] Unexpected error: \(error)")
            print("❌ [TrainingView] Error type: \(type(of: error))")
            isLoading = false
            errorMessage = error.localizedDescription
        }
    }
}

// MARK: - Session Row Card

struct SessionRowCard: View {
    let session: SessionListItem
    let isPast: Bool
    
    private var dateComponents: (month: String, day: String)? {
        guard let date = session.parsedDate else { return nil }
        
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM"
        let month = formatter.string(from: date).uppercased()
        
        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "d"
        let day = dayFormatter.string(from: date)
        
        return (month, day)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Date badge or icon
            if let components = dateComponents {
                VStack(spacing: 2) {
                    Text(components.month)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.primary.opacity(0.6))
                    
                    Text(components.day)
                        .font(.title3.bold())
                        .foregroundStyle(.primary)
                }
                .frame(width: 50)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .fill(.primary.opacity(0.08))
                )
            } else {
                // Draft - no date
                Image(systemName: "doc.text")
                    .font(.title2)
                    .foregroundStyle(.primary.opacity(0.5))
                    .frame(width: 50)
            }
            
            // Session info
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.primary)
                
                HStack(spacing: 6) {
                    if isPast {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.caption)
                            .foregroundStyle(.green)
                        Text("Completed")
                            .font(.caption)
                    } else if session.isDraft {
                        Image(systemName: "pencil")
                            .font(.caption)
                        Text("Draft")
                            .font(.caption)
                    } else {
                        Image(systemName: "clock")
                            .font(.caption)
                        Text("Upcoming")
                            .font(.caption)
                    }
                }
                .foregroundStyle(.primary.opacity(0.6))
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary.opacity(0.3))
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.primary.opacity(isPast ? 0.04 : 0.08))
        )
        .opacity(isPast ? 0.7 : 1.0)
    }
}

#Preview {
    @Previewable @State var dismissed = false
    let mockTeam = Team(name: "Eagles U10", isActive: true)

    ZStack {
        ColorGradient()

        ScrollView {
            VStack {
                TrainingSessionsView(team: mockTeam, isDismissed: $dismissed)
                    .padding()
            }
        }
    }
}
