//
//  GlassCard.swift
//  PlayBall
//
//  Created by Corey Gagnon on 4/27/25.
//

import SwiftUI

struct GlassCard<Content: View>: View {
    var title: String?
    var sfSymbol: String?
    var buttonSymbol: String?
    var onButtonTap: (() -> Void)? = nil
    var content: () -> Content

    @Environment(\.teamTheme) private var theme
    private var accent: Color { PlayerPalette.closest(toEither: theme.start, or: theme.end) }

    private var showsHeader: Bool {
        title != nil || sfSymbol != nil || (buttonSymbol != nil && onButtonTap != nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if showsHeader {
                HStack {
                    if let title, let sfSymbol {
                        Label(title, systemImage: sfSymbol)
                            .font(.headline.bold())
                            .foregroundStyle(.primary)
                            .labelStyle(TintedIconLabelStyle(tint: accent))
                            .padding(.bottom, 4)
                    } else if let title {
                        Text(title)
                            .font(.headline.bold())
                            .foregroundStyle(.primary)
                            .padding(.bottom, 4)
                    } else if let sfSymbol {
                        Image(systemName: sfSymbol)
                            .font(.headline.bold())
                            .foregroundStyle(accent)
                            .padding(.bottom, 4)
                    }

                    Spacer()

                    if let buttonSymbol, let onButtonTap {
                        Button(action: onButtonTap) {
                            Image(systemName: buttonSymbol)
                                .font(.headline)
                                .foregroundStyle(accent)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 4)
            }

            content()
        }
        .padding()
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .padding(.horizontal)
    }
}

// Icon tinted with team color, title stays primary
private struct TintedIconLabelStyle: LabelStyle {
    let tint: Color
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.foregroundStyle(tint)
            configuration.title.foregroundStyle(.primary)
        }
    }
}

#Preview("Font Size") {
    let title = "Games"
    let sfSymbol = "calendar"
    
    Label("LargeTitle", systemImage: sfSymbol)
        .font(.largeTitle.bold())
        .padding(.bottom, 4)
    Label("Title", systemImage: sfSymbol)
        .font(.title.bold())
        .padding(.bottom, 4)
    Label("Title2", systemImage: sfSymbol)
        .font(.title2.bold())
        .padding(.bottom, 4)
    Label("Title3", systemImage: sfSymbol)
        .font(.title3.bold())
        .padding(.bottom, 4)
    Label("Headline", systemImage: sfSymbol)
        .font(.headline.bold())
        .padding(.bottom, 4)
    Label("Subheadline", systemImage: sfSymbol)
        .font(.subheadline.bold())
        .padding(.bottom, 4)
    Label("Body", systemImage: sfSymbol)
        .font(.body.bold())
        .padding(.bottom, 4)
    Label("Footnote", systemImage: sfSymbol)
        .font(.footnote.bold())
        .padding(.bottom, 4)
    Label("Callout", systemImage: sfSymbol)
        .font(.callout.bold())
        .padding(.bottom, 4)
    Label("Caption", systemImage: sfSymbol)
        .font(.caption.bold())
        .padding(.bottom, 4)
    Label("Caption2", systemImage: sfSymbol)
        .font(.caption2.bold())
        .padding(.bottom, 4)
}

#Preview("With Button") {
    GlassCard(
        title: "Games",
        sfSymbol: "calendar",
        buttonSymbol: "plus.circle.fill",
        onButtonTap: {}
    ) {
        VStack(alignment: .leading) {
            Text("Game 1")
            Text("Game 2")
            Text("Game 3")
        }
    }
}

#Preview("Without Button") {
    GlassCard(
        title: "Roster",
        sfSymbol: "person.3.fill"
    ) {
        VStack(alignment: .leading) {
            Text("Player 1")
            Text("Player 2")
            Text("Player 3")
        }
    }
}

#Preview("Content Only") {
    GlassCard(title: nil, sfSymbol: nil) {
        VStack(alignment: .leading) {
            Text("No header, just content")
            Text("Line 2")
        }
    }
}
