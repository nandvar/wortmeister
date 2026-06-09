import Foundation

struct VocabularyEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let noun: String
    let article: String
    let meaning: String
    let dateAdded: Date
    var timesUsedCorrectly: Int

    init(noun: String, article: String, meaning: String) {
        self.id = UUID()
        self.noun = noun
        self.article = article
        self.meaning = meaning
        self.dateAdded = Date()
        self.timesUsedCorrectly = 0
    }
}
