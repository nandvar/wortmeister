import SwiftUI

@MainActor
class TranslatorViewModel: ObservableObject {
    @Published var inputText: String = ""
    @Published var outputText: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var detectedLanguage: String?
    @Published var diffSegments: [DiffSegment] = []
    @Published var isVisible: Bool = false
    @Published var copiedToClipboard: Bool = false
    @Published var explanation: String = ""
    @Published var isLoadingExplanation: Bool = false

    @AppStorage("writingStyle") var writingStyle: WritingStyle = .informal

    let host: String
    let model: String
    private let ollamaService = OllamaService()
    private var currentTask: Task<Void, Never>?

    var onCopied: (() -> Void)?

    init(host: String = Constants.ollamaHost, model: String = Constants.defaultModel) {
        self.host = host
        self.model = model
    }

    func submitFromClipboard() {
        if let text = ClipboardService.read(), !text.isEmpty {
            inputText = text
            isVisible = true
            detectAndSubmit()
        }
    }

    func detectAndSubmit() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        currentTask?.cancel()
        isLoading = true
        errorMessage = nil
        outputText = ""
        diffSegments = []
        detectedLanguage = nil
        copiedToClipboard = false
        explanation = ""
        isLoadingExplanation = false

        currentTask = Task {
            let lang = await detectLanguage(text)
            if Task.isCancelled { return }
            detectedLanguage = lang

            let mode: TranslationMode = lang == "english" ? .translate : .rewrite
            let messages = PromptBuilder.buildMessages(for: mode, style: writingStyle, input: text)

            do {
                let stream = ollamaService.chatStream(model: model, messages: messages, host: host, temperature: 0)
                for try await token in stream {
                    if Task.isCancelled { break }
                    outputText += token
                }
                if Task.isCancelled { return }

                let cleaned = outputText.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "^[\"']|[\"']$", with: "", options: .regularExpression)
                outputText = cleaned

                if mode == .rewrite {
                    diffSegments = TextDiff.compute(old: text, new: cleaned)
                }

                isLoading = false

                if !cleaned.isEmpty {
                    onCopied?()
                    ClipboardService.write(cleaned)
                    copiedToClipboard = true
                }

                let hasChanges = mode == .rewrite && !cleaned.isEmpty &&
                    diffSegments.contains(where: { if case .added = $0 { return true }; if case .removed = $0 { return true }; return false })

                if hasChanges {
                    isLoadingExplanation = true
                    var result = await fetchExplanation(original: text, corrected: cleaned)
                    if result.isEmpty && !Task.isCancelled {
                        result = await fetchExplanation(original: text, corrected: cleaned)
                    }
                    explanation = result
                    isLoadingExplanation = false
                }
            } catch {
                if !Task.isCancelled {
                    errorMessage = error.localizedDescription
                }
                isLoading = false
            }
        }
    }

    func cancelRequest() {
        currentTask?.cancel()
        currentTask = nil
        isLoading = false
    }

    func dismiss() {
        cancelRequest()
        isVisible = false
        inputText = ""
        outputText = ""
        errorMessage = nil
        diffSegments = []
        detectedLanguage = nil
        copiedToClipboard = false
        explanation = ""
        isLoadingExplanation = false
    }

    private func detectLanguage(_ text: String) async -> String {
        let trimmed = text.prefix(200)
        let messages = PromptBuilder.buildLanguageDetectionMessages(input: String(trimmed))
        var result = ""
        do {
            let stream = ollamaService.chatStream(model: model, messages: messages, host: host, temperature: 0)
            for try await token in stream {
                if Task.isCancelled { return "german" }
                result += token
            }
        } catch {
            return "german"
        }
        let cleaned = result.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return cleaned.contains("english") ? "english" : "german"
    }

    private func fetchExplanation(original: String, corrected: String) async -> String {
        let messages = PromptBuilder.buildExplanationMessages(original: original, corrected: corrected)
        var result = ""
        do {
            let stream = ollamaService.chatStream(model: model, messages: messages, host: host, temperature: 0)
            for try await token in stream {
                if Task.isCancelled { return result }
                result += token
            }
        } catch {
            return ""
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
