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

// MARK: - Supporting Views

struct InfoPill: View {
    let icon: String
    let text: String
    
    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption)
            Text(text)
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            Capsule()
                .fill(.white.opacity(0.2))
        )
    }
}

struct InfoCard: View {
    let title: String
    let content: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.headline)
                .foregroundStyle(.white.opacity(0.7))
            
            Text(content)
                .font(.body)
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(.white.opacity(0.1))
        )
    }
}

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
                        Text("\(index). Activity")
                            .font(.title3.weight(.semibold))
                            .foregroundStyle(.white)
                        
                        if let title = section.title, !title.isEmpty {
                            Text(title)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.8))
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
            
            // Objective & Organization in columns
            if (section.objective != nil && !section.objective!.isEmpty) ||
               (section.organization != nil && !section.organization!.isEmpty) {
                HStack(alignment: .top, spacing: 16) {
                    if let objective = section.objective, !objective.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Objective")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                                .textCase(.uppercase)
                            Text(objective)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    
                    if let organization = section.organization, !organization.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Organization")
                                .font(.caption.weight(.semibold))
                                .foregroundStyle(.white.opacity(0.7))
                                .textCase(.uppercase)
                            Text(organization)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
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
            
            // Guided Q&A
            if let guidedQA = section.guidedQA, !guidedQA.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Guided Questions")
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

// MARK: - Session Image View

struct SessionImageView: View {
    let dataUrl: String
    @State private var image: UIImage?
    
    var body: some View {
        Group {
            if let image = image {
                Image(uiImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .frame(maxWidth: .infinity)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            } else {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.white.opacity(0.1))
                    .frame(height: 200)
                    .overlay {
                        ProgressView()
                            .tint(.white)
                    }
            }
        }
        .task {
            loadImage()
        }
    }
    
    private func loadImage() {
        // Parse data URL format: "data:image/png;base64,iVBORw0KGgo..."
        guard dataUrl.hasPrefix("data:image/") else { return }
        
        let components = dataUrl.components(separatedBy: ",")
        guard components.count == 2,
              let base64String = components.last,
              let data = Data(base64Encoded: base64String) else {
            return
        }
        
        image = UIImage(data: data)
    }
}

// MARK: - Formatted Q&A Text

struct FormattedQAText: View {
    let text: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(parseQA(), id: \.id) { item in
                VStack(alignment: .leading, spacing: 4) {
                    if let question = item.question {
                        HStack(alignment: .top, spacing: 6) {
                            Text("Q\(item.number):")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white.opacity(0.9))
                            Text(question)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.9))
                        }
                    }
                    
                    if let answer = item.answer {
                        HStack(alignment: .top, spacing: 6) {
                            Text("A\(item.number):")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.white.opacity(0.7))
                            Text(answer)
                                .font(.subheadline)
                                .foregroundStyle(.white.opacity(0.8))
                        }
                    }
                }
            }
        }
    }
    
    private struct QAItem: Identifiable {
        let id = UUID()
        let number: Int
        let question: String?
        let answer: String?
    }
    
    private func parseQA() -> [QAItem] {
        // Parse text like:
        // Q1: Question text?
        // A1: Answer text.
        // Q2: Another question?
        // A2: Another answer.
        
        var items: [QAItem] = []
        var currentNumber = 0
        var currentQuestion: String?
        var currentAnswer: String?
        
        let lines = text.components(separatedBy: .newlines)
        
        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            guard !trimmed.isEmpty else { continue }
            
            // Check for Q pattern
            if let range = trimmed.range(of: #"^Q(\d+):\s*(.+)$"#, options: .regularExpression) {
                // Save previous item if exists
                if currentNumber > 0 {
                    items.append(QAItem(number: currentNumber, question: currentQuestion, answer: currentAnswer))
                }
                
                // Extract number and question
                let components = trimmed.components(separatedBy: ":")
                if components.count >= 2 {
                    let numStr = String(components[0].filter({ $0.isNumber }))
                    if let num = Int(numStr) {
                        currentNumber = num
                        currentQuestion = components.dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
                        currentAnswer = nil
                    }
                }
            }
            // Check for A pattern
            else if let range = trimmed.range(of: #"^A(\d+):\s*(.+)$"#, options: .regularExpression) {
                // Extract answer
                let components = trimmed.components(separatedBy: ":")
                if components.count >= 2 {
                    currentAnswer = components.dropFirst().joined(separator: ":").trimmingCharacters(in: .whitespaces)
                }
            }
            // Continuation of previous line
            else if currentNumber > 0 {
                if currentAnswer != nil {
                    currentAnswer = (currentAnswer ?? "") + " " + trimmed
                } else if currentQuestion != nil {
                    currentQuestion = (currentQuestion ?? "") + " " + trimmed
                }
            }
        }
        
        // Add last item
        if currentNumber > 0 {
            items.append(QAItem(number: currentNumber, question: currentQuestion, answer: currentAnswer))
        }
        
        // Fallback: if no Q/A pattern detected, just show the text
        if items.isEmpty && !text.isEmpty {
            return [QAItem(number: 0, question: text, answer: nil)]
        }
        
        return items
    }
}

#Preview {
    SessionDetailView(shareCode: "ABC123", sessionId: "test123")
}
