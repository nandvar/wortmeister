import Foundation

struct ChatMessage: Codable {
    let role: String
    let content: String
}

struct ChatOptions: Codable {
    let temperature: Double?
}

struct ChatRequest: Codable {
    let model: String
    let messages: [ChatMessage]
    let stream: Bool
    let options: ChatOptions?
}

struct ChatStreamResponse: Codable {
    let model: String?
    let message: ChatMessage?
    let done: Bool
}

struct ModelsResponse: Codable {
    let models: [ModelInfo]?
}

struct ModelInfo: Codable {
    let name: String
    let size: Int64?
}

struct PullRequest: Codable {
    let name: String
    let stream: Bool
}

struct PullStreamResponse: Codable {
    let status: String?
    let digest: String?
    let total: Int64?
    let completed: Int64?
    let error: String?
}
