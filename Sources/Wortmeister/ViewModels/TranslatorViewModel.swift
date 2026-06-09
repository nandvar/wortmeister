import SwiftUI

@MainActor
class TranslatorViewModel: ObservableObject {
    @Published var inputText: String = ""
    @Published var outputText: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var diffSegments: [DiffSegment] = []
    @Published var isVisible: Bool = false
    @Published var copiedToClipboard: Bool = false
    @Published var explanation: String = ""
    @Published var isLoadingExplanation: Bool = false
    @Published var mode: TranslationMode?
    @Published var scoreResult: ScoreResult?
    @Published var translationBlocked: Bool = false
    @Published var readTranslation: String = ""
    @Published var extractedVocabulary: [(article: String, noun: String, meaning: String)] = []
    @Published var translateVocabulary: [(article: String, noun: String, meaning: String)] = []
    @Published var isLoadingTranslateVocab: Bool = false
    @Published var readExplanation: String = ""
    @Published var isLoadingReadExplanation: Bool = false

    @AppStorage("writingStyle") var writingStyle: WritingStyle = .informal

    let host: String
    let translationModel: String
    let utilityModel: String
    let gameStateManager: GameStateManager
    private let ollamaService = OllamaService()
    private var currentTask: Task<Void, Never>?

    var onCopied: (() -> Void)?

    init(host: String = Constants.ollamaHost, translationModel: String = Constants.translationModel, utilityModel: String = Constants.utilityModel, gameStateManager: GameStateManager) {
        self.host = host
        self.translationModel = translationModel
        self.utilityModel = utilityModel
        self.gameStateManager = gameStateManager
    }

    func showModeSelection() {
        if let text = ClipboardService.read(), !text.isEmpty {
            inputText = text
            isVisible = true
            mode = nil
        }
    }

    func selectWriteAndScore() {
        guard !inputText.isEmpty else { return }
        detectAndSubmit()
    }

    func selectReadAndTranslate() {
        guard !inputText.isEmpty else { return }
        startReadAndLearn(inputText)
    }

    func detectAndSubmit() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }

        currentTask?.cancel()
        let savedInput = inputText
        resetState()
        inputText = savedInput
        isLoading = true

        let lang = LanguageDetector.detect(text)

        if lang == "english" {
            mode = .translate
            let cost = gameStateManager.state.difficulty.translationCost
            if !gameStateManager.deductPoints(cost) {
                translationBlocked = true
                isLoading = false
                return
            }
            gameStateManager.state.totalTranslations += 1
            gameStateManager.save()
        } else {
            mode = .rewrite
        }

        currentTask = Task {
            do {
                let messages = PromptBuilder.buildMessages(for: mode!, style: writingStyle, input: text)
                let stream = ollamaService.chatStream(model: translationModel, messages: messages, host: host, temperature: 0)
                for try await token in stream {
                    if Task.isCancelled { break }
                    outputText += token
                }
                if Task.isCancelled { return }
                outputText = outputText.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "^[\"']|[\"']$", with: "", options: .regularExpression)

                if mode == .rewrite {
                    diffSegments = TextDiff.compute(old: text, new: outputText)
                    let vocabNouns = gameStateManager.vocabularyNouns()
                    let result = ScoreCalculator.calculate(
                        segments: diffSegments,
                        difficulty: gameStateManager.state.difficulty,
                        vocabularyNouns: vocabNouns
                    )
                    scoreResult = result
                    gameStateManager.addPoints(result.totalPoints)
                    for noun in result.vocabularyWordsUsed {
                        gameStateManager.markVocabularyUsed(noun)
                    }
                    gameStateManager.state.totalRewrites += 1
                    gameStateManager.state.totalWordsWritten += result.totalWords
                    gameStateManager.state.totalCorrectWords += result.correctWords
                    gameStateManager.save()
                }

                isLoading = false

                if !outputText.isEmpty {
                    onCopied?()
                    ClipboardService.write(outputText)
                    copiedToClipboard = true
                }

                if mode == .rewrite {
                    let hasChanges = diffSegments.contains {
                        if case .added = $0 { return true }
                        if case .removed = $0 { return true }
                        return false
                    }
                    if hasChanges && !outputText.isEmpty {
                        isLoadingExplanation = true
                        var result = await fetchExplanation(original: text, corrected: outputText)
                        if result.isEmpty && !Task.isCancelled {
                            result = await fetchExplanation(original: text, corrected: outputText)
                        }
                        explanation = result
                        isLoadingExplanation = false
                    }
                }

                if mode == .translate && !outputText.isEmpty {
                    isLoadingTranslateVocab = true
                    translateVocabulary = await fetchVocabulary(germanText: outputText)
                    isLoadingTranslateVocab = false
                }
            } catch {
                if !Task.isCancelled {
                    errorMessage = error.localizedDescription
                }
                isLoading = false
            }
        }
    }

    private func startReadAndLearn(_ text: String) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        currentTask?.cancel()
        let savedInput = inputText
        resetState()
        inputText = savedInput
        mode = .readAndLearn
        isLoading = true

        currentTask = Task {
            do {
                let messages = PromptBuilder.buildMessages(for: .readAndLearn, style: writingStyle, input: trimmed)
                let stream = ollamaService.chatStream(model: translationModel, messages: messages, host: host, temperature: 0)
                for try await token in stream {
                    if Task.isCancelled { break }
                    readTranslation += token
                }
                if Task.isCancelled { return }
                readTranslation = readTranslation.trimmingCharacters(in: .whitespacesAndNewlines)
                    .replacingOccurrences(of: "^[\"']|[\"']$", with: "", options: .regularExpression)

                isLoading = false

                if !Task.isCancelled {
                    extractedVocabulary = await fetchVocabulary(germanText: trimmed)
                }

                let entries = extractedVocabulary
                    .filter { !$0.noun.contains(" ") && $0.noun.count >= 3 }
                    .map { VocabularyEntry(noun: $0.noun, article: $0.article, meaning: $0.meaning) }
                gameStateManager.addVocabulary(entries)
                gameStateManager.state.totalReads += 1
                gameStateManager.save()

                if !readTranslation.isEmpty {
                    onCopied?()
                    ClipboardService.write(readTranslation)
                    copiedToClipboard = true

                    isLoadingReadExplanation = true
                    let grammarResult = await fetchGrammarExplanation(germanText: trimmed)
                    readExplanation = grammarResult
                    isLoadingReadExplanation = false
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
        resetState()
    }

    private func resetState() {
        errorMessage = nil
        outputText = ""
        diffSegments = []
        copiedToClipboard = false
        explanation = ""
        isLoadingExplanation = false
        scoreResult = nil
        translationBlocked = false
        readTranslation = ""
        extractedVocabulary = []
        translateVocabulary = []
        isLoadingTranslateVocab = false
        readExplanation = ""
        isLoadingReadExplanation = false
        mode = nil
    }

    private func fetchVocabulary(germanText: String) async -> [(article: String, noun: String, meaning: String)] {
        let messages = PromptBuilder.buildVocabularyExtractionMessages(germanText: germanText)
        var result = ""
        do {
            let stream = ollamaService.chatStream(model: utilityModel, messages: messages, host: host, temperature: 0)
            for try await token in stream {
                if Task.isCancelled { return [] }
                result += token
            }
        } catch {
            return []
        }
        return PromptBuilder.parseVocabularyLines(result)
    }

    private func fetchGrammarExplanation(germanText: String) async -> String {
        let messages = PromptBuilder.buildGrammarMessages(germanText: germanText)
        var result = ""
        do {
            let stream = ollamaService.chatStream(model: utilityModel, messages: messages, host: host, temperature: 0)
            for try await token in stream {
                if Task.isCancelled { return result }
                result += token
            }
        } catch {
            return ""
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func fetchExplanation(original: String, corrected: String) async -> String {
        let messages = PromptBuilder.buildExplanationMessages(original: original, corrected: corrected)
        var result = ""
        do {
            let stream = ollamaService.chatStream(model: utilityModel, messages: messages, host: host, temperature: 0)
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
