import Foundation

enum PromptBuilder {
    static func buildMessages(for mode: TranslationMode, style: WritingStyle, input: String) -> [ChatMessage] {
        switch mode {
        case .translate:
            return buildTranslateMessages(style: style, input: input)
        case .rewrite:
            return buildRewriteMessages(style: style, input: input)
        case .readAndLearn:
            return buildReadMessages(input: input)
        }
    }

    private static func buildTranslateMessages(style: WritingStyle, input: String) -> [ChatMessage] {
        let systemPrompt = """
        Translate English to informal German (du). Keep English loanwords used in German \
        (Team, Meeting, Software, Feedback, Workshop, Laptop, App, Content, Streaming, Home Office). \
        Output ONLY the German translation.
        """

        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Can you help me carry this box?"),
            ChatMessage(role: "assistant", content: "Kannst du mir helfen, diese Kiste zu tragen?"),
            ChatMessage(role: "user", content: "Will you drive me to the station?"),
            ChatMessage(role: "assistant", content: "Fährst du mich zum Bahnhof?"),
            ChatMessage(role: "user", content: "I told you we should leave earlier."),
            ChatMessage(role: "assistant", content: "Ich habe dir gesagt, dass wir früher gehen sollten."),
            ChatMessage(role: "user", content: input)
        ]
    }

    private static func buildRewriteMessages(style: WritingStyle, input: String) -> [ChatMessage] {
        let systemPrompt = """
        You are a minimal German proofreader. \(style.coreRule)

        Your #1 priority is to keep the user's EXACT words. Follow these rules strictly:

        1. KEEP every word the user wrote unless it is grammatically wrong or misspelled.
        2. Fix ONLY: spelling errors, grammar errors (case, gender, verb conjugation, word order), missing or wrong punctuation.
        3. Do NOT replace a correct word with a synonym. Do NOT rephrase. Do NOT "improve" style or flow.
        4. If a word is wrong but you can tell what the user meant, use the closest correct form of THAT word, not a different word.
        5. If the text is already correct, output it unchanged.
        6. English loanwords commonly used in modern German (Team, Meeting, Software, Feedback, App, \
        Computer, Startup, Online, Content) are CORRECT German. Do NOT replace them.

        Output ONLY the corrected text. Nothing else.
        """

        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Ich gehe in den Park mit meinen Hund."),
            ChatMessage(role: "assistant", content: "Ich gehe in den Park mit meinem Hund."),
            ChatMessage(role: "user", content: "Ich bin müde weil ich habe viel gearbeitet."),
            ChatMessage(role: "assistant", content: "Ich bin müde, weil ich viel gearbeitet habe."),
            ChatMessage(role: "user", content: input)
        ]
    }

    private static func buildReadMessages(input: String) -> [ChatMessage] {
        let systemPrompt = """
        Translate German to natural English. Output ONLY the English translation.
        """

        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Könntest du mir bitte helfen, den Schrank in das andere Zimmer zu tragen?"),
            ChatMessage(role: "assistant", content: "Could you please help me carry the wardrobe into the other room?"),
            ChatMessage(role: "user", content: input)
        ]
    }

    static func buildExplanationMessages(original: String, corrected: String) -> [ChatMessage] {
        let systemPrompt = """
        The user wrote German text and it was corrected. Explain ONLY grammar changes in 1-2 short sentences in English. \
        Focus on: case errors (dative/accusative/genitive), verb conjugation, gender agreement, word order. \
        Name the exact words that changed and the grammar rule. \
        IGNORE punctuation changes (commas, periods, capitalization). Do NOT mention them at all. \
        If the only changes are punctuation, respond with "No grammar changes." \
        Do not repeat the corrected text.
        """
        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: "Original: \(original)\nCorrected: \(corrected)")
        ]
    }

    static func buildVocabularyExtractionMessages(germanText: String) -> [ChatMessage] {
        let systemPrompt = """
        List SINGLE German words from the text with their English meaning. One word per line.

        Format: <word from text> | <English meaning>

        Häuser | houses
        gearbeitet | worked
        schnellen | fast
        Sicherheit | safety
        nehmen | to take
        herzlich | cordially
        verschiedenen | various

        Rules:
        - ONLY single words, never phrases or multiple words.
        - Include nouns, verbs, adjectives, adverbs.
        - Use the EXACT word form from the text (keep capitalization, declension).
        - Skip: der/die/das/ein/eine, ich/du/er/sie/es/wir/ihr, und/oder/aber/dass, in/an/auf/zu/mit/von/für/bei/nach/über/unter.
        - Skip English loanwords (Team, Software, Meeting, etc.).
        - No numbering, no extra text. Just word | meaning lines.
        """
        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: germanText)
        ]
    }

    static func parseVocabularyLines(_ response: String) -> [(article: String, noun: String, meaning: String)] {
        var vocab: [(article: String, noun: String, meaning: String)] = []
        var seen = Set<String>()
        for line in response.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmed.isEmpty, trimmed.contains("|") else { continue }
            let sides = trimmed.components(separatedBy: "|")
            guard sides.count >= 2 else { continue }
            let word = sides[0].trimmingCharacters(in: .whitespacesAndNewlines)
            let meaning = sides[sides.count - 1].trimmingCharacters(in: .whitespacesAndNewlines)
            guard !word.isEmpty, !meaning.isEmpty else { continue }
            if word.contains(" ") { continue }
            if word.hasPrefix("-") || word.hasSuffix("-") { continue }
            let lower = word.lowercased()
            if seen.contains(lower) { continue }
            seen.insert(lower)
            vocab.append((article: "", noun: word, meaning: meaning))
        }
        return vocab
    }

    static func buildGrammarMessages(germanText: String) -> [ChatMessage] {
        let systemPrompt = """
        List only the notable German grammar rules used in this text, in 1-3 bullet points. \
        Each bullet: quote the specific word(s), then name the rule (e.g. "dative after mit", "Perfekt tense with haben"). \
        Skip obvious things. Only mention rules a German learner would benefit from knowing. Be very brief.
        """
        return [
            ChatMessage(role: "system", content: systemPrompt),
            ChatMessage(role: "user", content: germanText)
        ]
    }

}
