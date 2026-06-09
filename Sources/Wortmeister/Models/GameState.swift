import Foundation

struct GameState: Codable {
    var score: Int
    var totalWordsWritten: Int
    var totalCorrectWords: Int
    var totalRewrites: Int
    var totalTranslations: Int
    var totalReads: Int
    var vocabulary: [VocabularyEntry]
    var difficulty: Difficulty

    static let empty = GameState(
        score: 100,
        totalWordsWritten: 0,
        totalCorrectWords: 0,
        totalRewrites: 0,
        totalTranslations: 0,
        totalReads: 0,
        vocabulary: [],
        difficulty: .medium
    )
}
