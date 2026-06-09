import Foundation

enum LanguageDetector {
    private static let germanWords: Set<String> = [
        "der", "die", "das", "und", "ist", "ein", "eine", "nicht",
        "ich", "du", "wir", "sie", "er", "es", "mit", "auf", "für",
        "von", "zu", "den", "dem", "des", "dass", "aber", "auch",
        "noch", "wie", "wenn", "kann", "hat", "haben", "werden",
        "wird", "sind", "war", "nach", "bei", "über", "unter",
        "oder", "kein", "keine", "mein", "dein", "sein", "ihr",
        "mir", "dir", "mich", "dich", "uns", "euch", "ihnen",
        "hier", "dort", "jetzt", "schon", "sehr", "viel", "nur",
        "alle", "dieser", "diese", "dieses", "einem", "einer",
        "zum", "zur", "im", "ins", "ans", "vom", "beim"
    ]

    private static let germanChars: [Character] = ["ä", "ö", "ü", "ß"]

    static func detect(_ text: String) -> String {
        let lower = text.lowercased()
        let words = lower.split(separator: " ")
            .map { $0.trimmingCharacters(in: .punctuationCharacters) }
            .filter { !$0.isEmpty }
        guard !words.isEmpty else { return "german" }

        var score = 0

        for ch in germanChars {
            if lower.contains(ch) { score += 3 }
        }

        for word in words {
            if germanWords.contains(word) { score += 1 }
        }

        return score >= max(1, words.count / 5) ? "german" : "english"
    }
}
