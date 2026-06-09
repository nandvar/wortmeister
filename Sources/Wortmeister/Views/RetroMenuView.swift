import SwiftUI

struct RetroMenuView: View {
    let processState: String
    let score: Int
    let vocabCount: Int
    let difficulty: Difficulty
    let writingStyle: WritingStyle
    let totalRewrites: Int
    let totalTranslations: Int
    let totalReads: Int
    let onStyleChange: (WritingStyle) -> Void
    let onDifficultyChange: (Difficulty) -> Void
    let onQuit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            thinDivider

            statsSection
            thinDivider

            settingsSection
            thinDivider

            shortcutsSection
            thinDivider

            quitButton
        }
        .frame(width: 280)
        .background(RetroColors.bg)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(RetroColors.border, lineWidth: 1.5)
        )
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("WORTMEISTER")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(RetroColors.neonPink)
                    .tracking(2)
                Spacer()
                Text(processState)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(processState == "Ready" ? RetroColors.neonGreen : RetroColors.dimText)
            }

            HStack(spacing: 16) {
                statBadge(value: "\(score)", label: "PTS", color: RetroColors.neonYellow)
                statBadge(value: "\(vocabCount)", label: "WORDS", color: RetroColors.neonCyan)
                statBadge(value: difficulty.displayName.uppercased(), label: "LEVEL", color: RetroColors.neonPink)
            }
        }
        .padding(12)
    }

    private func statBadge(value: String, label: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 8, weight: .medium, design: .monospaced))
                .foregroundStyle(RetroColors.dimText)
                .tracking(1)
        }
    }

    private var statsSection: some View {
        HStack(spacing: 12) {
            miniStat(value: "\(totalRewrites)", label: "REWRITES")
            miniStat(value: "\(totalTranslations)", label: "TRANSLATES")
            miniStat(value: "\(totalReads)", label: "READS")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    private func miniStat(value: String, label: String) -> some View {
        VStack(spacing: 1) {
            Text(value)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.bodyText)
            Text(label)
                .font(.system(size: 7, weight: .medium, design: .monospaced))
                .foregroundStyle(RetroColors.dimText)
                .tracking(0.5)
        }
        .frame(maxWidth: .infinity)
    }

    private var settingsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("SETTINGS")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.dimText)
                .tracking(1)

            VStack(alignment: .leading, spacing: 4) {
                Text("STYLE")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
                    .tracking(0.5)

                HStack(spacing: 4) {
                    ForEach(WritingStyle.allCases) { style in
                        Button(action: { onStyleChange(style) }) {
                            Text(style.displayName.prefix(4).uppercased())
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(style == writingStyle ? RetroColors.bg : RetroColors.neonCyan)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(
                                    RoundedRectangle(cornerRadius: 3)
                                        .fill(style == writingStyle ? RetroColors.neonCyan : RetroColors.neonCyan.opacity(0.12))
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("DIFFICULTY")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
                    .tracking(0.5)

                HStack(spacing: 4) {
                    ForEach(Difficulty.allCases) { diff in
                        Button(action: { onDifficultyChange(diff) }) {
                            VStack(spacing: 1) {
                                Text(diff.displayName.prefix(3).uppercased())
                                    .font(.system(size: 9, weight: .bold, design: .monospaced))
                                Text("\(diff.earnMultiplier, specifier: "%.1f")x")
                                    .font(.system(size: 7, design: .monospaced))
                            }
                            .foregroundStyle(diff == difficulty ? RetroColors.bg : RetroColors.neonPink)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(diff == difficulty ? RetroColors.neonPink : RetroColors.neonPink.opacity(0.12))
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .padding(12)
    }

    private var shortcutsSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("SHORTCUTS")
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.dimText)
                .tracking(1)

            shortcutRow(key: "\u{2318}C \u{00D7}2", desc: "Open panel")
            shortcutRow(key: "C", desc: "Write & Score")
            shortcutRow(key: "X", desc: "Read & Learn")
            shortcutRow(key: "\u{2318}V", desc: "Paste result")
            shortcutRow(key: "Esc", desc: "Dismiss")
        }
        .padding(12)
    }

    private func shortcutRow(key: String, desc: String) -> some View {
        HStack(spacing: 8) {
            Text(key)
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.neonGreen)
                .frame(width: 70, alignment: .leading)
            Text(desc)
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(RetroColors.bodyText)
        }
    }

    private var quitButton: some View {
        Button(action: onQuit) {
            HStack {
                Text("QUIT")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(RetroColors.neonRed)
                    .tracking(1)
                Spacer()
                Text("\u{2318}Q")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
            }
            .padding(12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var thinDivider: some View {
        Rectangle()
            .fill(RetroColors.border.opacity(0.5))
            .frame(height: 1)
    }
}
