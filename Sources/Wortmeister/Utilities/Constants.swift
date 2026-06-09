import Foundation

enum Constants {
    static let ollamaHost = "http://127.0.0.1:11435"
    static let ollamaPort = 11435
    static let translationModel = "qwen2.5:7b"
    static let utilityModel = "qwen2.5:1.5b"
    static let chatEndpoint = "/api/chat"
    static let tagsEndpoint = "/api/tags"
    static let pullEndpoint = "/api/pull"
    static let doubleTapInterval: TimeInterval = 0.4
    static let appSupportSubdirectory = "com.wortmeister.app"
    static let ollamaKeepAlive = "5m"
    static let gameStateFilename = "gamestate.json"
    static let basePointsPerCorrectWord = 1
    static let vocabularyBonusPoints = 3
}
