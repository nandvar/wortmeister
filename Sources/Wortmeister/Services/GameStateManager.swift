import Foundation

@MainActor
final class GameStateManager: ObservableObject {
    @Published var state: GameState

    private var persistencePath: URL {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent(Constants.appSupportSubdirectory)
        return dir.appendingPathComponent(Constants.gameStateFilename)
    }

    init() {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent(Constants.appSupportSubdirectory)
        let path = dir.appendingPathComponent(Constants.gameStateFilename)

        if let data = try? Data(contentsOf: path),
           let loaded = try? JSONDecoder().decode(GameState.self, from: data) {
            self.state = loaded
        } else {
            self.state = .empty
        }
    }

    func save() {
        let dir = persistencePath.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        if let data = try? JSONEncoder().encode(state) {
            try? data.write(to: persistencePath, options: .atomic)
        }
    }

    func addPoints(_ points: Int) {
        state.score += points
        save()
    }

    func deductPoints(_ cost: Int) -> Bool {
        guard state.score >= cost else { return false }
        state.score -= cost
        save()
        return true
    }

    func addVocabulary(_ entries: [VocabularyEntry]) {
        let existingNouns = Set(state.vocabulary.map { $0.noun.lowercased() })
        let newEntries = entries.filter { !existingNouns.contains($0.noun.lowercased()) }
        state.vocabulary.append(contentsOf: newEntries)
        save()
    }

    func markVocabularyUsed(_ noun: String) {
        let lower = noun.lowercased()
        if let idx = state.vocabulary.firstIndex(where: { $0.noun.lowercased() == lower }) {
            state.vocabulary[idx].timesUsedCorrectly += 1
            save()
        }
    }

    func vocabularyNouns() -> Set<String> {
        Set(state.vocabulary.map { $0.noun.lowercased() })
    }
}
