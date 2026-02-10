//
//  TeamSwitcher.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/9/26.
//

import SwiftUI

struct TeamSwitcher: View {
    let currentTeamID: UUID
    let teams: [Team]
    let onTeamSelected: (UUID) -> Void
    
    @State private var showingTeams = false
    
    private var currentTeam: Team? {
        teams.first(where: { $0.id == currentTeamID })
    }
    
    var body: some View {
        Button {
            showingTeams = true
        } label: {
            HStack(spacing: 6) {
                if let emoji = currentTeam?.mascotEmoji {
                    Text(emoji)
                        .font(.title3)
                } else {
                    Image(systemName: "sportscourt.circle.fill")
                        .font(.title3)
                        .foregroundStyle(.primary)
                }
                
                Image(systemName: "chevron.down.circle.fill")
                    .font(.caption)
                    .foregroundStyle(.primary.opacity(0.5))
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 6)
            .background(
                Capsule()
                    .fill(.primary.opacity(0.08))
            )
        }
        .buttonStyle(.plain)
        .popover(isPresented: $showingTeams) {
            TeamSwitcherPopover(
                teams: teams,
                currentTeamID: currentTeamID,
                onTeamSelected: { teamID in
                    onTeamSelected(teamID)
                    showingTeams = false
                }
            )
            .presentationCompactAdaptation(.popover)
        }
    }
}

struct TeamSwitcherPopover: View {
    let teams: [Team]
    let currentTeamID: UUID
    let onTeamSelected: (UUID) -> Void
    
    private var activeTeams: [Team] {
        teams.filter { $0.isActive }
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Switch Team")
                .font(.headline)
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 8)
            
            Divider()
            
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(activeTeams) { team in
                        Button {
                            onTeamSelected(team.id)
                        } label: {
                            HStack(spacing: 12) {
                                if let emoji = team.mascotEmoji {
                                    Text(emoji)
                                        .font(.title3)
                                } else {
                                    Image(systemName: "sportscourt.fill")
                                        .font(.title3)
                                        .foregroundStyle(.secondary)
                                }
                                
                                Text(team.name)
                                    .font(.body)
                                    .foregroundStyle(.primary)
                                
                                Spacer()
                                
                                if team.id == currentTeamID {
                                    Image(systemName: "checkmark")
                                        .font(.body.weight(.semibold))
                                        .foregroundStyle(.blue)
                                }
                            }
                            .padding(.horizontal)
                            .padding(.vertical, 12)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        
                        if team.id != activeTeams.last?.id {
                            Divider()
                                .padding(.leading, 56)
                        }
                    }
                }
            }
            .frame(maxHeight: 300)
        }
        .frame(width: 280)
    }
}

#Preview {
    @Previewable @State var showingTeams = true
    
    let mockTeams = [
        Team(
            name: "Eagles U10",
            mascotEmoji: "🦅",
            isActive: true
        ),
        Team(
            name: "Thunder U12",
            mascotEmoji: "⚡️",
            isActive: true
        ),
        Team(
            name: "Dragons U14",
            mascotEmoji: "🐉",
            isActive: true
        )
    ]
    
    return ZStack {
        Color.gray.opacity(0.2)
            .ignoresSafeArea()
        
        VStack {
            TeamSwitcher(
                currentTeamID: mockTeams[0].id,
                teams: mockTeams,
                onTeamSelected: { _ in }
            )
        }
    }
}
