import Foundation

struct ScoreResult {
    let basePoints: Int
    let bonusPoints: Int
    let totalPoints: Int
    let correctWords: Int
    let totalWords: Int
    let vocabularyWordsUsed: [String]
    let breakdown: String
}

enum ScoreCalculator {
    static func calculate(
        segments: [DiffSegment],
        difficulty: Difficulty,
        vocabularyNouns: Set<String>
    ) -> ScoreResult {
        var correctWords = 0
        var totalWords = 0
        var vocabUsed: [String] = []

        for segment in segments {
            switch segment {
            case .unchanged(let str):
                let words = extractWords(str)
                correctWords += words.count
                totalWords += words.count
                for word in words {
                    if vocabularyNouns.contains(word.lowercased()) && !vocabUsed.contains(word.lowercased()) {
                        vocabUsed.append(word.lowercased())
                    }
                }
            case .removed(let str):
                totalWords += extractWords(str).count
            case .added:
                break
            }
        }

        guard totalWords > 0 && correctWords > 0 else {
            return ScoreResult(
                basePoints: 0, bonusPoints: 0, totalPoints: 0,
                correctWords: correctWords, totalWords: totalWords,
                vocabularyWordsUsed: [], breakdown: "\(correctWords)/\(totalWords) correct"
            )
        }

        let basePoints = correctWords * Constants.basePointsPerCorrectWord
        let bonusPoints = vocabUsed.count * Constants.vocabularyBonusPoints
        let totalPoints = Int(Double(basePoints + bonusPoints) * difficulty.earnMultiplier)

        var breakdown = "\(correctWords)/\(totalWords) correct"
        if !vocabUsed.isEmpty {
            breakdown += ", +\(vocabUsed.count) vocab"
        }
        breakdown += " (\(difficulty.displayName) \(difficulty.earnMultiplier)x)"

        return ScoreResult(
            basePoints: basePoints,
            bonusPoints: bonusPoints,
            totalPoints: totalPoints,
            correctWords: correctWords,
            totalWords: totalWords,
            vocabularyWordsUsed: vocabUsed,
            breakdown: breakdown
        )
    }

    private static func extractWords(_ str: String) -> [String] {
        str.split(separator: " ")
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty }
    }
}
