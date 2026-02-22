//
//  FormattedQAText.swift
//  PlayBall
//
//  Created by Corey Gagnon on 2/10/26.
//

import SwiftUI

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
                                .foregroundStyle(.primary.opacity(0.9))
                            Text(question)
                                .font(.subheadline)
                                .foregroundStyle(.primary.opacity(0.9))
                        }
                    }

                    if let answer = item.answer {
                        HStack(alignment: .top, spacing: 6) {
                            Text("A\(item.number):")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.primary.opacity(0.7))
                            Text(answer)
                                .font(.subheadline)
                                .foregroundStyle(.primary.opacity(0.8))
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
