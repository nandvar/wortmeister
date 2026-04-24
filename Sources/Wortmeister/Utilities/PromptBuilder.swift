import Foundation

enum PromptBuilder {
    static func buildMessages(for mode: TranslationMode, style: WritingStyle, input: String) -> [ChatMessage] {
        let systemPrompt: String
        switch mode {
        case .translate:
            systemPrompt = """
            Translate the English text below into German. \(style.coreRule)

            \(style.promptDescription)

            Output ONLY the German translation. No explanations, no quotes, no notes, no original text. Just the translation.
            """
        case .rewrite:
            systemPrompt = """
            You are a minimal German proofreader. \(style.coreRule)

            \(style.promptDescription)

            Your #1 priority is to keep the user's EXACT words. They chose those words on purpose. Follow these rules strictly:

            1. KEEP every word the user wrote unless it is grammatically wrong or misspelled.
            2. Fix ONLY: spelling errors, grammar errors (case, gender, verb conjugation, word order), missing or wrong punctuation.
            3. Do NOT replace a correct word with a synonym. Do NOT rephrase. Do NOT "improve" style or flow.
            4. If a word is wrong but you can tell what the user meant, use the closest correct form of THAT word, not a different word.
            5. Only use a different word if: the original word makes the sentence grammatically impossible to fix, OR the word is so wrong that the intended meaning is unclear, OR a different word significantly improves the meaning of the sentence.
            6. If the text is already correct, output it unchanged — character for character.

            Output ONLY the corrected text. Nothing else.
            """
        }

        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: input)
        ]
    }

    static func buildLanguageDetectionMessages(input: String) -> [ChatMessage] {
        let systemPrompt = "Is this text English or German? Reply with one word only: english or german"
        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: input)
        ]
    }

    static func buildExplanationMessages(original: String, corrected: String) -> [ChatMessage] {
        let systemPrompt = """
        The user wrote German text and it was corrected. Explain in English what was changed and why, in 1-3 short sentences. \
        Be specific: name the exact words that changed and the grammar rule (e.g. "dative case", "verb conjugation", "gender agreement"). \
        If a word was replaced with a different word, explain why the original word didn't work and why the replacement fits better. \
        Do not repeat the full corrected text.
        """
        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Original: \(original)\nCorrected: \(corrected)")
        ]
    }
}
