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

    private var isRewrite: Bool {
        !viewModel.diffSegments.isEmpty && !viewModel.isLoading
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerBar
            divider
            mainContent
        }
        .frame(width: 560)
        .fixedSize(horizontal: false, vertical: true)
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

    private var divider: some View {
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

            if let lang = viewModel.detectedLanguage {
                Text(lang == "english" ? "EN\u{2192}DE" : "REWRITE")
                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                    .foregroundStyle(RetroColors.neonCyan)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(RetroColors.neonCyan.opacity(0.12))
                    .clipShape(RoundedRectangle(cornerRadius: 3))
            }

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
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(RetroColors.surface)
    }

    private var mainContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            if viewModel.isLoading && viewModel.outputText.isEmpty {
                Text(viewModel.detectedLanguage == nil ? "DETECTING..." : "PROCESSING...")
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

            if isRewrite {
                rewriteContent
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

    private var rewriteContent: some View {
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
    }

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
