import Foundation

@MainActor
final class ModelSetupManager: ObservableObject {
    enum SetupState: Equatable {
        case checking
        case needsDownload
        case downloading
        case ready
        case failed(String)
    }

    @Published var state: SetupState = .checking

    private let host: String
    private let models: [String]
    private let session: URLSession

    init(host: String, models: [String] = [Constants.translationModel, Constants.utilityModel]) {
        self.host = host
        self.models = models
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 300
        config.timeoutIntervalForResource = 3600
        self.session = URLSession(configuration: config)
    }

    func checkModelAvailability() async {
        state = .checking
        let available = await listModels()
        let missing = models.filter { model in
            !available.contains(where: { $0.hasPrefix(model.split(separator: ":").first.map(String.init) ?? model) })
        }
        if missing.isEmpty {
            state = .ready
        } else {
            state = .needsDownload
        }
    }

    func pullModel() async {
        state = .downloading

        for model in models {
            let available = await listModels()
            if available.contains(where: { $0.hasPrefix(model.split(separator: ":").first.map(String.init) ?? model) }) {
                continue
            }

            guard let url = URL(string: host + Constants.pullEndpoint) else {
                state = .failed("Invalid server URL.")
                return
            }

            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")

            do {
                let body = PullRequest(name: model, stream: true)
                request.httpBody = try JSONEncoder().encode(body)

                let (bytes, response) = try await session.bytes(for: request)

                guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                    state = .failed("Server returned an error during model download.")
                    return
                }

                for try await line in bytes.lines {
                    if Task.isCancelled {
                        state = .failed("Download cancelled.")
                        return
                    }
                    guard let data = line.data(using: .utf8),
                          let chunk = try? JSONDecoder().decode(PullStreamResponse.self, from: data) else { continue }

                    if let error = chunk.error {
                        state = .failed(error)
                        return
                    }
                }
            } catch {
                if !Task.isCancelled {
                    state = .failed("Download failed: \(error.localizedDescription)")
                }
                return
            }
        }

        state = .ready
    }

    private func listModels() async -> [String] {
        guard let url = URL(string: host + Constants.tagsEndpoint) else { return [] }
        do {
            let (data, _) = try await session.data(from: url)
            let response = try JSONDecoder().decode(ModelsResponse.self, from: data)
            return response.models?.map(\.name) ?? []
        } catch {
            return []
        }
    }
}
