import SwiftUI

struct HighlightedTextView: View {
    let text: String
    let vocabulary: [(article: String, noun: String, meaning: String)]

    var body: some View {
        let paragraphs = text.components(separatedBy: "\n")

        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(paragraphs.enumerated()), id: \.offset) { paraIdx, paragraph in
                if paragraph.trimmingCharacters(in: .whitespaces).isEmpty {
                    Spacer().frame(height: 8)
                } else {
                    let words = paragraph.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
                    FlowLayout(spacing: 5) {
                        ForEach(Array(words.enumerated()), id: \.offset) { wordIdx, word in
                            let stripped = word.trimmingCharacters(in: CharacterSet.punctuationCharacters).lowercased()
                            let match = findMatch(stripped)
                            if let match = match {
                                VocabWordView(word: word, article: match.article, noun: match.noun, meaning: match.meaning)
                            } else {
                                Text(word)
                                    .font(.system(size: 14, design: .monospaced))
                                    .foregroundStyle(RetroColors.bodyText)
                            }
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func findMatch(_ word: String) -> (article: String, noun: String, meaning: String)? {
        for entry in vocabulary {
            let noun = entry.noun.lowercased()
            if noun.contains(" ") { continue }
            if word == noun { return entry }
            if word.count >= 3 && noun.count >= 3 {
                if word.hasPrefix(noun) || noun.hasPrefix(word) { return entry }
            }
        }
        return nil
    }
}

private struct VocabWordView: View {
    let word: String
    let article: String
    let noun: String
    let meaning: String
    @State private var isHovered = false

    var body: some View {
        Text(word)
            .font(.system(size: 14, weight: .medium, design: .monospaced))
            .foregroundStyle(RetroColors.neonCyan)
            .padding(.horizontal, 3)
            .padding(.vertical, 1)
            .background(isHovered ? RetroColors.neonCyan.opacity(0.3) : RetroColors.neonCyan.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 3))
            .onHover { hovering in
                isHovered = hovering
            }
            .popover(isPresented: $isHovered, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 4) {
                    if !article.isEmpty {
                        Text(article)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(RetroColors.neonCyan)
                    } else {
                        Text(noun)
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundStyle(RetroColors.neonCyan)
                    }
                    Text(meaning)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundStyle(RetroColors.bodyText)
                }
                .padding(10)
                .background(RetroColors.surface)
            }
    }
}

private struct WordItem: Identifiable {
    let id: Int
    let word: String
}

struct FlowLayout: Layout {
    var spacing: CGFloat = 5

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var height: CGFloat = 0
        for (i, row) in rows.enumerated() {
            let rowHeight = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            height += rowHeight
            if i < rows.count - 1 { height += spacing }
        }
        return CGSize(width: proposal.width ?? 0, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        var y = bounds.minY
        for row in rows {
            var x = bounds.minX
            let rowHeight = row.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
            for subview in row {
                let size = subview.sizeThatFits(.unspecified)
                subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += rowHeight + spacing
        }
    }

    private func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [[LayoutSubviews.Element]] {
        let maxWidth = proposal.width ?? .infinity
        var rows: [[LayoutSubviews.Element]] = [[]]
        var currentWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if currentWidth + size.width > maxWidth && !rows[rows.count - 1].isEmpty {
                rows.append([])
                currentWidth = 0
            }
            rows[rows.count - 1].append(subview)
            currentWidth += size.width + spacing
        }
        return rows
    }
}
