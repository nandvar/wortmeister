import Foundation

enum OllamaError: LocalizedError {
    case connectionFailed
    case modelNotFound(String)
    case invalidResponse
    case serverError(String)

    var errorDescription: String? {
        switch self {
        case .connectionFailed:
            return "Cannot connect to Ollama. Make sure it's running on your Mac."
        case .modelNotFound(let model):
            return "Model '\(model)' not found. Run: ollama pull \(model)"
        case .invalidResponse:
            return "Received an invalid response from Ollama."
        case .serverError(let message):
            return "Ollama error: \(message)"
        }
    }
}

final class OllamaService: Sendable {
    private let session: URLSession

    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 120
        config.timeoutIntervalForResource = 300
        self.session = URLSession(configuration: config)
    }

    func chatStream(
        model: String,
        messages: [ChatMessage],
        host: String,
        temperature: Double? = nil
    ) -> AsyncThrowingStream<String, Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let url = URL(string: host + Constants.chatEndpoint)!
                    var request = URLRequest(url: url)
                    request.httpMethod = "POST"
                    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

                    let opts = temperature.map { ChatOptions(temperature: $0) }
                    let body = ChatRequest(model: model, messages: messages, stream: true, options: opts)
                    request.httpBody = try JSONEncoder().encode(body)

                    let (bytes, response) = try await session.bytes(for: request)

                    guard let httpResponse = response as? HTTPURLResponse else {
                        throw OllamaError.invalidResponse
                    }

                    if httpResponse.statusCode == 404 {
                        throw OllamaError.modelNotFound(model)
                    }

                    guard httpResponse.statusCode == 200 else {
                        throw OllamaError.serverError("HTTP \(httpResponse.statusCode)")
                    }

                    for try await line in bytes.lines {
                        if Task.isCancelled { break }
                        guard let data = line.data(using: .utf8) else { continue }
                        guard let chunk = try? JSONDecoder().decode(ChatStreamResponse.self, from: data) else { continue }

                        if let content = chunk.message?.content, !content.isEmpty {
                            continuation.yield(content)
                        }
                        if chunk.done {
                            break
                        }
                    }
                    continuation.finish()
                } catch is CancellationError {
                    continuation.finish()
                } catch let error as URLError where error.code == .cannotConnectToHost || error.code == .networkConnectionLost || error.code == .timedOut {
                    continuation.finish(throwing: OllamaError.connectionFailed)
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in
                task.cancel()
            }
        }
    }

}
