import Foundation

enum Difficulty: String, CaseIterable, Identifiable, Codable {
    case easy
    case medium
    case hard
    case expert

    var id: String { rawValue }
    var displayName: String { rawValue.capitalized }

    var earnMultiplier: Double {
        switch self {
        case .easy: return 1.5
        case .medium: return 1.0
        case .hard: return 0.75
        case .expert: return 0.5
        }
    }

    var translationCost: Int {
        switch self {
        case .easy: return 5
        case .medium: return 10
        case .hard: return 20
        case .expert: return 35
        }
    }
}
