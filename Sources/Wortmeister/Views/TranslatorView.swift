import SwiftUI

struct RetroColors {
    static let bg = Color(red: 0.08, green: 0.08, blue: 0.12)
    static let surface = Color(red: 0.12, green: 0.11, blue: 0.18)
    static let border = Color(red: 0.35, green: 0.15, blue: 0.55)
    static let neonPink = Color(red: 1.0, green: 0.25, blue: 0.5)
    static let neonCyan = Color(red: 0.0, green: 0.95, blue: 0.9)
    static let neonGreen = Color(red: 0.2, green: 1.0, blue: 0.4)
    static let neonRed = Color(red: 1.0, green: 0.3, blue: 0.3)
    static let dimText = Color(red: 0.55, green: 0.45, blue: 0.65)
    static let bodyText = Color(red: 0.85, green: 0.82, blue: 0.92)
    static let neonYellow = Color(red: 1.0, green: 0.92, blue: 0.3)
}

struct TranslatorView: View {
    @ObservedObject var viewModel: TranslatorViewModel

    private var hasExplanation: Bool {
        !viewModel.explanation.isEmpty || viewModel.isLoadingExplanation
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerBar
            gradientDivider
            ScrollView(.vertical, showsIndicators: true) {
                mainContent
            }
            .frame(maxHeight: 500)
        }
        .frame(width: 560)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(RetroColors.bg)
        )
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(RetroColors.border, lineWidth: 1.5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(RetroColors.neonPink.opacity(0.3), lineWidth: 0.5)
                .blur(radius: 4)
        )
        .shadow(color: RetroColors.neonPink.opacity(0.15), radius: 20, y: 6)
    }

    private var gradientDivider: some View {
        Rectangle()
            .fill(
                LinearGradient(
                    colors: [RetroColors.neonPink.opacity(0.6), RetroColors.neonCyan.opacity(0.6)],
                    startPoint: .leading, endPoint: .trailing
                )
            )
            .frame(height: 1)
    }

    private var headerBar: some View {
        HStack(spacing: 8) {
            Text("WORTMEISTER")
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.neonPink)
                .tracking(2)

            modeBadge

            Spacer()

            if viewModel.isLoading {
                ProgressView()
                    .controlSize(.small)
                    .scaleEffect(0.8)
                    .tint(RetroColors.neonCyan)
            }

            if viewModel.copiedToClipboard {
                Text("COPIED — \u{2318}V TO PASTE")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(RetroColors.neonGreen)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RetroColors.neonGreen.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
            }

            Text("\(viewModel.gameStateManager.state.score) PTS")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.neonYellow)
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(RetroColors.neonYellow.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 3))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(RetroColors.surface)
    }

    @ViewBuilder
    private var modeBadge: some View {
        switch viewModel.mode {
        case .rewrite:
            badge("REWRITE", color: RetroColors.neonCyan)
        case .translate:
            badge("EN\u{2192}DE", color: RetroColors.neonCyan)
        case .readAndLearn:
            badge("READ & LEARN", color: RetroColors.neonYellow)
        case nil:
            EmptyView()
        }
    }

    private func badge(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .medium, design: .monospaced))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 3))
    }

    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if viewModel.isLoading && viewModel.outputText.isEmpty && viewModel.readTranslation.isEmpty {
                Text("PROCESSING...")
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
                    .padding(14)
            }

            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.system(size: 12, design: .monospaced))
                    .foregroundStyle(RetroColors.neonRed)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
            }

            if viewModel.translationBlocked {
                blockedContent
            } else {
                switch viewModel.mode {
                case .rewrite:
                    rewriteView
                case .translate:
                    translateView
                case .readAndLearn:
                    readAndLearnView
                case nil:
                    modeSelectView
                }
            }
        }
    }

    // MARK: - Mode Select

    private var modeSelectView: some View {
        VStack(spacing: 16) {
            Text("\(viewModel.gameStateManager.state.score)")
                .font(.system(size: 36, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.neonYellow)
            Text("POINTS")
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.dimText)
                .tracking(2)

            if !viewModel.inputText.isEmpty {
                Text(String(viewModel.inputText.prefix(80)) + (viewModel.inputText.count > 80 ? "..." : ""))
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
                    .lineLimit(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(RetroColors.surface)
                    .clipShape(RoundedRectangle(cornerRadius: 4))
            }

            HStack(spacing: 12) {
                modeButton(
                    title: "WRITE & SCORE",
                    subtitle: "Rewrite / Translate",
                    key: "C",
                    color: RetroColors.neonCyan,
                    action: { viewModel.selectWriteAndScore() }
                )
                modeButton(
                    title: "READ & LEARN",
                    subtitle: "Translate DE\u{2192}EN + Vocab",
                    key: "X",
                    color: RetroColors.neonYellow,
                    action: { viewModel.selectReadAndTranslate() }
                )
            }
        }
        .padding(20)
    }

    private func modeButton(title: String, subtitle: String, key: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(color)
                Text(subtitle)
                    .font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
                Text(key)
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(color.opacity(0.6))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(color.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(color.opacity(0.1))
            .clipShape(RoundedRectangle(cornerRadius: 6))
            .overlay(
                RoundedRectangle(cornerRadius: 6)
                    .stroke(color.opacity(0.4), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Translate

    private var translateView: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !viewModel.inputText.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ENGLISH")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.dimText)
                        .tracking(1)
                    Text(viewModel.inputText)
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundStyle(RetroColors.dimText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
            }

            if !viewModel.outputText.isEmpty {
                Rectangle()
                    .fill(RetroColors.dimText.opacity(0.3))
                    .frame(height: 1)
                    .padding(.horizontal, 14)

                VStack(alignment: .leading, spacing: 4) {
                    Text("GERMAN")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.dimText)
                        .tracking(1)

                    if !viewModel.translateVocabulary.isEmpty {
                        HighlightedTextView(
                            text: viewModel.outputText,
                            vocabulary: viewModel.translateVocabulary
                        )
                    } else {
                        Text(viewModel.outputText)
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundStyle(RetroColors.bodyText)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(14)
            }

            if !viewModel.translateVocabulary.isEmpty || viewModel.isLoadingTranslateVocab {
                Rectangle()
                    .fill(RetroColors.dimText.opacity(0.3))
                    .frame(height: 1)
                    .padding(.horizontal, 14)

                HStack(spacing: 6) {
                    if viewModel.isLoadingTranslateVocab {
                        Text("EXTRACTING VOCAB...")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(RetroColors.dimText)
                            .tracking(1)
                    } else {
                        Text("VOCAB +\(viewModel.translateVocabulary.count)")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(RetroColors.neonYellow)
                            .tracking(1)
                        Text("hover highlighted words")
                            .font(.system(size: 9, design: .monospaced))
                            .foregroundStyle(RetroColors.dimText)
                    }
                }
                .padding(14)
            }
        }
    }

    // MARK: - Blocked

    private var blockedContent: some View {
        VStack(spacing: 8) {
            Text("NOT ENOUGH POINTS")
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundStyle(RetroColors.neonRed)
            Text("Translation costs \(viewModel.gameStateManager.state.difficulty.translationCost) pts. You have \(viewModel.gameStateManager.state.score).")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(RetroColors.dimText)
            Text("Write more German to earn points!")
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(RetroColors.neonCyan)
        }
        .frame(maxWidth: .infinity)
        .padding(14)
    }

    // MARK: - Rewrite

    private var rewriteView: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !viewModel.diffSegments.isEmpty && !viewModel.isLoading {
                HStack(alignment: .top, spacing: 0) {
                    buildDiffText()
                        .font(.system(size: 14, design: .monospaced))
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(14)

                    if hasExplanation {
                        Rectangle()
                            .fill(RetroColors.dimText.opacity(0.3))
                            .frame(width: 1)
                            .padding(.vertical, 8)

                        VStack(alignment: .leading, spacing: 6) {
                            Text("WHY")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(RetroColors.neonYellow)
                                .tracking(1)

                            if viewModel.isLoadingExplanation && viewModel.explanation.isEmpty {
                                Text("...")
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(RetroColors.dimText)
                            } else {
                                Text(viewModel.explanation)
                                    .font(.system(size: 12, design: .monospaced))
                                    .foregroundStyle(RetroColors.dimText)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                        .frame(width: 180)
                        .padding(12)
                    }
                }

                if let score = viewModel.scoreResult {
                    scoreBar(score)
                }
            } else if !viewModel.outputText.isEmpty {
                Text(viewModel.outputText)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundStyle(RetroColors.bodyText)
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
            }
        }
    }

    private func scoreBar(_ score: ScoreResult) -> some View {
        let ratio = score.totalWords > 0 ? Double(score.correctWords) / Double(score.totalWords) : 0
        let barColor: Color = ratio >= 0.9 ? RetroColors.neonGreen :
                              ratio >= 0.6 ? RetroColors.neonYellow : RetroColors.neonRed

        return VStack(spacing: 6) {
            HStack(spacing: 8) {
                Text("+\(score.totalPoints) PTS")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(score.totalPoints > 0 ? RetroColors.neonGreen : RetroColors.dimText)

                if !score.vocabularyWordsUsed.isEmpty {
                    Text("VOCAB BONUS!")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.neonYellow)
                }

                Spacer()

                Text("\(score.correctWords)/\(score.totalWords)")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(RetroColors.dimText)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(RetroColors.bg)
                        .frame(height: 6)
                    RoundedRectangle(cornerRadius: 3)
                        .fill(barColor)
                        .frame(width: geo.size.width * ratio, height: 6)
                }
            }
            .frame(height: 6)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(RetroColors.surface)
    }

    // MARK: - Read & Learn

    private var readAndLearnView: some View {
        VStack(alignment: .leading, spacing: 0) {
            if !viewModel.inputText.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("GERMAN")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.dimText)
                        .tracking(1)
                    if !viewModel.extractedVocabulary.isEmpty {
                        HighlightedTextView(
                            text: viewModel.inputText,
                            vocabulary: viewModel.extractedVocabulary
                        )
                    } else {
                        Text(viewModel.inputText)
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundStyle(RetroColors.bodyText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(14)

                Rectangle()
                    .fill(RetroColors.dimText.opacity(0.3))
                    .frame(height: 1)
                    .padding(.horizontal, 14)
            }

            if !viewModel.readTranslation.isEmpty {
                VStack(alignment: .leading, spacing: 4) {
                    Text("ENGLISH")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.dimText)
                        .tracking(1)
                    Text(viewModel.readTranslation)
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundStyle(RetroColors.bodyText)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(14)
            }

            if !viewModel.extractedVocabulary.isEmpty {
                Rectangle()
                    .fill(RetroColors.dimText.opacity(0.3))
                    .frame(height: 1)
                    .padding(.horizontal, 14)

                HStack(spacing: 6) {
                    Text("WORD BANK +\(viewModel.extractedVocabulary.count)")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.neonYellow)
                        .tracking(1)
                    Text("hover highlighted words above")
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(RetroColors.dimText)
                }
                .padding(14)
            }

            if !viewModel.readExplanation.isEmpty || viewModel.isLoadingReadExplanation {
                Rectangle()
                    .fill(RetroColors.dimText.opacity(0.3))
                    .frame(height: 1)
                    .padding(.horizontal, 14)

                VStack(alignment: .leading, spacing: 4) {
                    Text("GRAMMAR")
                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                        .foregroundStyle(RetroColors.neonYellow)
                        .tracking(1)

                    if viewModel.isLoadingReadExplanation && viewModel.readExplanation.isEmpty {
                        Text("...")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(RetroColors.dimText)
                    } else {
                        Text(viewModel.readExplanation)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(RetroColors.dimText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(14)
            }
        }
    }

    // MARK: - Diff

    private func buildDiffText() -> Text {
        var result = Text("")
        for segment in viewModel.diffSegments {
            switch segment {
            case .unchanged(let str):
                result = result + Text(str).foregroundColor(RetroColors.bodyText)
            case .added(let str):
                result = result + Text(str)
                    .foregroundColor(RetroColors.neonGreen)
                    .bold()
            case .removed(let str):
                result = result + Text(str)
                    .foregroundColor(RetroColors.neonRed)
                    .strikethrough()
            }
        }
        return result
    }
}
