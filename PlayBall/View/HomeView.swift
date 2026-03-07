//
//  HomeView.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import SwiftUI

struct HomeView: View {
    @Binding var pendingImportCode: String?
    @State private var coach = Coach.shared
    @State private var showingTeamCreation = false
    @State private var showingPastTeams = false
    @State private var showingWhatsNew = false
    @State private var showingImportTeam = false
    @State private var navigationPath = NavigationPath()
    @AppStorage("hasSeenWhatsNewV2") private var hasSeenWhatsNewV2 = false
    @Namespace private var namespace
    
    private var activeTeams: [Team] {
        coach.teams.filter { $0.isActive }
    }
    
    private var pastTeams: [Team] {
        coach.teams.filter { !$0.isActive }
    }
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                // Default gradient background
//                ColorGradient()
                
                ScrollView {
                    VStack(spacing: 20) {
                        if activeTeams.isEmpty && pastTeams.isEmpty {
                            // Empty state
                            emptyStateView
                        } else {
                            // Active teams section
                            if !activeTeams.isEmpty {
                                activeTeamsSection
                            }
                            
                            // New team button
                            newTeamButton
                            
                            // Past seasons section
                            if !pastTeams.isEmpty {
                                pastTeamsSection
                            }
                        }
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 40)
                }
            }
            .navigationTitle("Your Teams")
            .navigationBarTitleDisplayMode(.large)
        }
        .fullScreenCover(isPresented: $showingTeamCreation) {
            TeamAddView { newTeam in
                coach.saveTeam(newTeam)
            }
        }
        .sheet(isPresented: $showingWhatsNew, onDismiss: {
            hasSeenWhatsNewV2 = true
        }) {
            WhatsNewView()
        }
        .sheet(isPresented: $showingImportTeam, onDismiss: {
            pendingImportCode = nil
        }) {
            ImportTeamView(prefillCode: pendingImportCode)
        }
        .onChange(of: pendingImportCode) { _, code in
            if code != nil { showingImportTeam = true }
        }
        .onAppear {
            if !hasSeenWhatsNewV2 {
                showingWhatsNew = true
            }
            if pendingImportCode != nil {
                showingImportTeam = true
            }
        }
    }
    
    // MARK: - Empty State
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "figure.run.circle.fill")
                .font(.system(size: 80))
                .foregroundStyle(.primary.opacity(0.3))

            VStack(spacing: 6) {
                Text("No Teams Yet")
                    .font(.title.bold())
                    .foregroundStyle(.primary)
                Text("Create or join a team to get started")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            VStack(spacing: 12) {
                Button {
                    showingTeamCreation = true
                } label: {
                    Label("Create New Team", systemImage: "plus.circle.fill")
                        .font(.headline)
                        .foregroundStyle(.primary)
                        .frame(maxWidth: .infinity)
                        .frame(height: 54)
                        .background(RoundedRectangle(cornerRadius: 16).fill(.ultraThinMaterial))
                }
                .padding(.horizontal, 40)

                Button {
                    showingImportTeam = true
                } label: {
                    Text("Link an existing team")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.top, 8)

            Spacer()
        }
        .frame(maxWidth: .infinity)
    }
    
    // MARK: - Active Teams Section
    
    private var activeTeamsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(activeTeams) { team in
                NavigationLink(value: team.id) {
                    TeamCard(team: team, namespace: namespace)
                        .padding(.horizontal)
                }
                .buttonStyle(.plain)
            }
        }
        .navigationDestination(for: UUID.self) { teamID in
            if let index = coach.teams.firstIndex(where: { $0.id == teamID }) {
                TeamDetailView(
                    team: $coach.teams[index],
                    namespace: namespace,
                    navigationPath: $navigationPath
                )
            }
        }
    }
    
    // MARK: - New Team Button

    private var newTeamButton: some View {
        VStack(spacing: 12) {
            Button {
                showingTeamCreation = true
            } label: {
                HStack {
                    Image(systemName: "plus.circle.fill")
                        .font(.title3)
                    Text("New Team")
                        .font(.headline)
                }
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity)
                .frame(height: 60)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(.ultraThinMaterial)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(Color.primary.opacity(0.3), style: StrokeStyle(lineWidth: 2, dash: [8, 4]))
                        )
                )
                .padding(.horizontal)
            }

            Button {
                showingImportTeam = true
            } label: {
                Text("Link an existing team")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    // MARK: - Past Teams Section
    
    private var pastTeamsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Button {
                withAnimation {
                    showingPastTeams.toggle()
                }
            } label: {
                HStack {
                    Text("Past Seasons")
                        .font(.title3.bold())
                        .foregroundStyle(.primary.opacity(0.6))
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        Text("\(pastTeams.count)")
                            .font(.subheadline.weight(.semibold))
                        
                        Image(systemName: showingPastTeams ? "chevron.up" : "chevron.down")
                            .font(.caption.weight(.semibold))
                    }
                    .foregroundStyle(.primary.opacity(0.5))
                }
                .padding(.horizontal)
            }
            
            if showingPastTeams {
                ForEach(pastTeams) { team in
                    NavigationLink(value: team.id) {
                        TeamCard(team: team, namespace: namespace)
                            .padding(.horizontal)
                            .opacity(0.7)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

#Preview {
    @Previewable @State var code: String? = nil
    HomeView(pendingImportCode: $code)
}
