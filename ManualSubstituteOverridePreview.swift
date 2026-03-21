import SwiftUI

// MARK: - Closed State Preview
#Preview("Manual Override - Closed State") {
    Form {
        DisclosureGroup("Advanced Settings") {
            VStack(alignment: .leading, spacing: 20) {
                // Period style
                Picker("Period Style", selection: .constant(0)) {
                    Text("Quarters").tag(0)
                    Text("Halves").tag(1)
                }
                .pickerStyle(.segmented)

                // Period length
                VStack(alignment: .leading) {
                    Text("Minutes per Quarter: 10")
                    Slider(value: .constant(10), in: 1...60, step: 1)
                }

                // Substitution frequency
                VStack(alignment: .leading, spacing: 8) {
                    Picker("Substitution Frequency", selection: .constant(0)) {
                        Text("Long").tag(0)
                        Text("Short").tag(1)
                    }
                    Text("More frequent substitutions - Shorter time on the field before rotating.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Players per sub
                VStack(alignment: .leading, spacing: 8) {
                    Text("Players subbed per interval: 4")
                    Slider(value: .constant(4), in: 1...4, step: 1)
                }

                Divider()

                // Manual override toggle
                VStack(alignment: .leading, spacing: 8) {
                    Button(action: {}) {
                        HStack {
                            Text("Manual Override")
                                .foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "circle")
                                .foregroundStyle(.gray)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Open State Preview
#Preview("Manual Override - Open State (11 Players)") {
    ScrollView {
        VStack(alignment: .leading, spacing: 16) {
            // Warning banner
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                    Text("Edge Case Feature")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                }
                Text("Manual overrides should only be used for edge cases. Using this feature to give specific players more time compromises fairness.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(10)
            .background(Color.orange.opacity(0.1))
            .cornerRadius(8)

            // Manual interval input section
            VStack(alignment: .leading, spacing: 12) {
                Text("Substitution Interval")
                    .font(.subheadline)
                    .fontWeight(.semibold)

                HStack(spacing: 12) {
                    VStack(alignment: .leading) {
                        Text("Minutes")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("0", text: .constant("3"))
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                    }

                    VStack(alignment: .leading) {
                        Text("Seconds")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("0", text: .constant("45"))
                            .keyboardType(.numberPad)
                            .textFieldStyle(.roundedBorder)
                    }

                    Spacer()

                    VStack(alignment: .leading) {
                        Text("Total")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("3:45")
                            .font(.headline)
                            .monospacedDigit()
                    }
                }
            }
            .padding(12)
            .background(Color(.systemBackground))
            .cornerRadius(8)

            // Fine Tune slider
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Fine Tune")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("3:45")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                Slider(value: .constant(225), in: 1...600, step: 1)
            }

            Divider()

            // Time Balance section
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Time Balance")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .font(.caption)
                        Text("Slight Imbalance")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.orange)
                    .cornerRadius(6)
                }

                // Playtime bars with fair-share line
                VStack(spacing: 8) {
                    PlaytimeBarPreview(name: "Addy", color: .red, playtime: 12, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Amelia", color: .orange, playtime: 10.5, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Haley", color: .yellow, playtime: 13, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Samara", color: .green, playtime: 11.2, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Brooke", color: .cyan, playtime: 10.1, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Emma", color: .blue, playtime: 11.8, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Luna", color: .purple, playtime: 11, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Harbor", color: .indigo, playtime: 10.7, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Lyla", color: .teal, playtime: 11.3, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Kealan", color: .mint, playtime: 10.9, maxTime: 13, fairLine: 10.9)
                    PlaytimeBarPreview(name: "Aubrey", color: .pink, playtime: 10.4, maxTime: 13, fairLine: 10.9)
                }
                .padding(8)
                .background(Color.gray.opacity(0.05))
                .cornerRadius(6)

                // Balance explanation
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 8) {
                        Image(systemName: "info.circle.fill")
                            .font(.caption)
                        Text("Fair share: 10:54 per player")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)

                    Text("Some players get 2:54 more/less than others.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(8)
                .background(Color.orange.opacity(0.1))
                .cornerRadius(6)
            }

            // Action buttons
            HStack(spacing: 12) {
                Button(role: .destructive) {
                } label: {
                    Text("Clear Override")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)

                Button {
                } label: {
                    Text("Apply")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
        }
        .padding()
    }
    .background(Color(.systemGroupedBackground))
}

private struct PlaytimeBarPreview: View {
    let name: String
    let color: Color
    let playtime: Double
    let maxTime: Double
    let fairLine: Double

    var body: some View {
        HStack(spacing: 8) {
            Text(name)
                .font(.caption)
                .foregroundStyle(color)
                .frame(width: 50, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.2))

                    RoundedRectangle(cornerRadius: 4)
                        .fill(color.opacity(0.6))
                        .frame(width: geo.size.width * (playtime / maxTime))

                    if fairLine > 0 {
                        VStack {}
                            .frame(width: 1)
                            .background(Color.white.opacity(0.4))
                            .offset(x: geo.size.width * (fairLine / maxTime))
                    }
                }
            }
            .frame(height: 12)

            Text(String(format: "%.1f m", playtime))
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 40, alignment: .trailing)
        }
    }
}
