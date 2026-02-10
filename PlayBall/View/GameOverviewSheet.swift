//
//  GameOverviewSheet.swift
//  PlayBall
//
//  Swipe-up sheet showing full substitution schedule (like Music "Up Next")
//

import SwiftUI

struct GameOverviewSheet: View {
    let plan: SubstitutionPlan
    let currentIndex: Int
    let periodLengthMinutes: Int
    
    @Environment(\.teamTheme) private var theme
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Background with subtle gradient
                LinearGradient(
                    colors: [
                        theme.start.opacity(0.1),
                        theme.end.opacity(0.1)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .ignoresSafeArea()
                
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(spacing: 0) {
                            ForEach(Array(quarterGroups.keys).sorted(), id: \.self) { quarter in
                                quarterSection(quarter: quarter, proxy: proxy)
                            }
                        }
                        .padding(.top, 8)
                    }
                    .onAppear {
                        // Scroll to current segment on appear
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            withAnimation {
                                proxy.scrollTo(currentIndex, anchor: .center)
                            }
                        }
                    }
                    .onChange(of: currentIndex) { _, newIndex in
                        // Auto-scroll when currentIndex changes (timer advances)
                        withAnimation(.smooth) {
                            proxy.scrollTo(newIndex, anchor: .center)
                        }
                    }
                }
            }
            .navigationTitle("Substitution Plan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    // MARK: - Quarter Section
    
    @ViewBuilder
    private func quarterSection(quarter: Int, proxy: ScrollViewProxy) -> some View {
        VStack(spacing: 0) {
            // Quarter header
            HStack {
                Text("Quarter \(quarter)")
                    .font(.headline)
                    .foregroundStyle(.primary)
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(theme.end.opacity(0.15))
            
            // Segments within quarter
            if let segments = quarterGroups[quarter] {
                ForEach(Array(segments.enumerated()), id: \.offset) { idx, seg in
                    segmentRow(seg, isEven: idx.isMultiple(of: 2))
                        .id(seg.globalIndex) // For scroll targeting
                }
            }
        }
    }
    
    // MARK: - Segment Row
    
    @ViewBuilder
    private func segmentRow(_ seg: QuarterSegmentInfo, isEven: Bool) -> some View {
        let isCurrent = seg.globalIndex == currentIndex
        let isPast = seg.globalIndex < currentIndex
        
        HStack(alignment: .top, spacing: 12) {
            // Time range
            VStack(alignment: .trailing, spacing: 2) {
                Text(timeString(seg.startInQuarter))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(isPast ? .tertiary : .secondary)
                
                Text("to")
                    .font(.caption2)
                    .foregroundStyle(.quaternary)
                
                Text(timeString(seg.endInQuarter))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(isPast ? .tertiary : .secondary)
            }
            .frame(width: 50)
            
            // Player pills
            FlowLayout(items: seg.players, spacing: 8) { player in
                PlayerPill(name: player.name, tint: player.tint)
                    .opacity(isPast ? 0.5 : 1.0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(
            ZStack {
                if isCurrent {
                    // Current segment: highlighted
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(theme.start.opacity(0.3))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(theme.start, lineWidth: 2)
                        )
                } else {
                    // Alternating background
                    theme.end.opacity(isEven ? 0.05 : 0.1)
                }
            }
        )
    }
    
    // MARK: - Helpers
    
    private var quarterGroups: [Int: [QuarterSegmentInfo]] {
        buildQuarterSegments()
    }
    
    private func buildQuarterSegments() -> [Int: [QuarterSegmentInfo]] {
        var result: [Int: [QuarterSegmentInfo]] = [:]
        
        // Use the actual period length from the game
        let quarterLengthSeconds = periodLengthMinutes * 60
        
        let subLen = max(1, Int(plan.subDuration))
        
        for (idx, seg) in plan.segments.enumerated() {
            let globalStart = idx * subLen
            let globalEnd = (idx + 1) * subLen
            guard globalEnd > globalStart else { continue }
            
            var cursor = globalStart
            while cursor < globalEnd {
                let quarterIndex = cursor / quarterLengthSeconds
                let qStart = quarterIndex * quarterLengthSeconds
                let qEnd = qStart + quarterLengthSeconds
                
                let sliceStartGlobal = cursor
                let sliceEndGlobal = min(globalEnd, qEnd)
                
                let startInQuarter = sliceStartGlobal - qStart
                let endInQuarter = sliceEndGlobal - qStart
                
                let q = quarterIndex + 1
                let info = QuarterSegmentInfo(
                    quarter: q,
                    players: seg.players,
                    startInQuarter: startInQuarter,
                    endInQuarter: endInQuarter,
                    globalIndex: idx
                )
                result[q, default: []].append(info)
                
                cursor = sliceEndGlobal
            }
        }
        
        // Sort segments within each quarter by start time
        for q in result.keys {
            result[q]?.sort { $0.startInQuarter < $1.startInQuarter }
        }
        
        return result
    }
    
    private func timeString(_ seconds: Int) -> String {
        let m = seconds / 60
        let s = seconds % 60
        return String(format: "%d:%02d", m, s)
    }
}

// MARK: - Supporting Types

private struct QuarterSegmentInfo: Identifiable {
    let id = UUID()
    let quarter: Int
    let players: [Player]
    let startInQuarter: Int
    let endInQuarter: Int
    let globalIndex: Int // For tracking current position
}

// MARK: - Preview

#Preview {
    let game = Coach.previewCoach.teams.first!.games.first!
    let plan = game.buildSubstitutionPlan()
    GameOverviewSheet(plan: plan, currentIndex: 2, periodLengthMinutes: game.periodLengthMinutes)
}
