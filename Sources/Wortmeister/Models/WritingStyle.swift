import Foundation

enum WritingStyle: String, CaseIterable, Identifiable {
    case formal
    case informal
    case business
    case academic
    case casual

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }

    var coreRule: String {
        switch self {
        case .formal, .business, .academic:
            return "Use \"Sie\" (formal). NEVER use \"du\"."
        case .informal, .casual:
            return "Use \"du\" (informal). NEVER use \"Sie\"."
        }
    }

    var promptDescription: String {
        switch self {
        case .formal:
            return """
            Rules:
            - ALWAYS use "Sie", NEVER "du".
            - Formal register, complete sentences.
            - No slang, no contractions.
            """
        case .informal:
            return """
            Rules:
            - ALWAYS use "du", NEVER "Sie".
            - Friendly, conversational tone.
            - Contractions like "geht's" are fine.
            """
        case .business:
            return """
            Rules:
            - ALWAYS use "Sie", NEVER "du".
            - Professional business German for emails.
            - Concise and clear.
            """
        case .academic:
            return """
            Rules:
            - ALWAYS use "Sie" if addressing someone, prefer impersonal constructions.
            - Formal academic register, precise language.
            - No colloquial expressions.
            """
        case .casual:
            return """
            Rules:
            - ALWAYS use "du", NEVER "Sie".
            - Colloquial everyday German, like texting a friend.
            - Slang and relaxed grammar are fine.
            """
        }
    }
}
