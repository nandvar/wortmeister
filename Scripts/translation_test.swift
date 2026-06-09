#!/usr/bin/env swift
import Foundation

struct TestCase {
    let input: String
    let direction: String // "en-de" or "de-en"
    let expectedContains: [String]
    let mustNotContain: [String]
    let category: String
    let description: String
}

let tests: [TestCase] = [

    // ═══════════════════════════════════════════════════════
    // CATEGORY: I/You Pronoun Preservation (the core bug)
    // ═══════════════════════════════════════════════════════

    // "Can you help me" → du=subject, mir/mich=object. NOT "Kann ich dir/dich helfen"
    TestCase(
        input: "Can you help me move the furniture this weekend? I will bring pizza.",
        direction: "en-de",
        expectedContains: ["du", "helfen", "Möbel"],
        mustNotContain: ["kann ich dir", "kann ich dich"],
        category: "I/YOU",
        description: "'Can you help me' — du is subject, not ich"
    ),
    // "I need you to" → Ich=subject, dich=object. NOT "Du brauchst mich"
    TestCase(
        input: "I need you to pick up the kids from school today.",
        direction: "en-de",
        expectedContains: ["ich", "dich", "Kinder"],
        mustNotContain: ["du brauchst mich", "du musst mich"],
        category: "I/YOU",
        description: "'I need you to' — ich is subject, dich is object"
    ),
    // "I told you" → Ich=subject, dir=object. NOT "Du hast mir gesagt"
    TestCase(
        input: "I told you this would happen if we didn't prepare.",
        direction: "en-de",
        expectedContains: ["ich", "dir"],
        mustNotContain: ["du hast mir gesagt", "du sagtest mir"],
        category: "I/YOU",
        description: "'I told you' — ich is speaker, dir is recipient"
    ),
    // "You promised me" → Du=subject, mir=object. NOT "Ich habe dir versprochen"
    TestCase(
        input: "You promised me you would be here by eight.",
        direction: "en-de",
        expectedContains: ["du", "mir", "verspr"],
        mustNotContain: ["ich habe dir versprochen", "ich versprech"],
        category: "I/YOU",
        description: "'You promised me' — du is subject, mir is object"
    ),
    // "I am asking you" → Ich=subject, dich=object
    TestCase(
        input: "I am asking you nicely to please turn down the music.",
        direction: "en-de",
        expectedContains: ["ich", "Musik"],
        mustNotContain: ["du bittest mich", "du fragst mich"],
        category: "I/YOU",
        description: "'I am asking you' — ich asks, not du asks"
    ),
    // "Will you give me" — du=subject, mir/mich=object
    TestCase(
        input: "Will you give me a ride to the airport tomorrow morning?",
        direction: "en-de",
        expectedContains: ["du", "Flughafen", "morgen"],
        mustNotContain: ["ich gebe dir", "ich bringe dich", "ich fahre dich"],
        category: "I/YOU",
        description: "'Will you give me' — du is asked to do something"
    ),
    // First person narrative — must stay first person throughout
    TestCase(
        input: "I woke up late, I missed the bus, and I had to walk to work in the rain.",
        direction: "en-de",
        expectedContains: ["ich", "Bus", "Regen"],
        mustNotContain: ["du bist", "du hast", "du warst"],
        category: "I/YOU",
        description: "First person narrative — all 'I' stays 'ich', no 'du'"
    ),
    // Mixed: "I...you...I" in same sentence — roles preserved
    TestCase(
        input: "I saw you at the supermarket yesterday but you didn't see me.",
        direction: "en-de",
        expectedContains: ["ich", "dich", "gesehen", "Supermarkt"],
        mustNotContain: ["du sahst mich", "du hast mich gesehen"],
        category: "I/YOU",
        description: "'I saw you...you didn't see me' — both directions correct"
    ),
    // "I'm waiting for you" — NOT "du wartest auf mich"
    TestCase(
        input: "I'm waiting for you downstairs, hurry up!",
        direction: "en-de",
        expectedContains: ["ich", "wart", "dich"],
        mustNotContain: ["du wartest auf mich"],
        category: "I/YOU",
        description: "'I wait for you' — ich wartet, not du wartest"
    ),
    // "You owe me" — du=subject, mir=object
    TestCase(
        input: "You still owe me twenty euros from last week.",
        direction: "en-de",
        expectedContains: ["du", "mir", "zwanzig"],
        mustNotContain: ["ich schulde dir"],
        category: "I/YOU",
        description: "'You owe me' — du schuldet mir, not ich schulde dir"
    ),
    // "I'll send you" — ich=subject, dir=object
    TestCase(
        input: "I'll send you the address later tonight.",
        direction: "en-de",
        expectedContains: ["ich", "dir", "Adresse"],
        mustNotContain: ["du schickst mir"],
        category: "I/YOU",
        description: "'I send you' — ich schicke dir, not du schickst mir"
    ),

    // ═══════════════════════════════════════════════════════
    // CATEGORY: Grammar — Cases & Prepositions
    // ═══════════════════════════════════════════════════════

    TestCase(
        input: "I have been working on this project for three weeks and I am really tired.",
        direction: "en-de",
        expectedContains: ["seit", "Wochen", "Projekt", "müde"],
        mustNotContain: ["für drei wochen"],
        category: "GRAMMAR",
        description: "Duration 'for X weeks' → 'seit' (not 'für') with present tense"
    ),
    TestCase(
        input: "I am going to my friend's house after work.",
        direction: "en-de",
        expectedContains: ["ich", "Freund", "Arbeit"],
        mustNotContain: [],
        category: "GRAMMAR",
        description: "Possessive + motion: natural dative/accusative usage"
    ),
    TestCase(
        input: "We have been living in Berlin since 2019.",
        direction: "en-de",
        expectedContains: ["wir", "seit", "2019", "Berlin"],
        mustNotContain: ["für"],
        category: "GRAMMAR",
        description: "'since 2019' → 'seit 2019' with present tense (not Perfekt)"
    ),
    TestCase(
        input: "I put the book on the table next to the window.",
        direction: "en-de",
        expectedContains: ["Buch", "Tisch", "Fenster"],
        mustNotContain: [],
        category: "GRAMMAR",
        description: "Two-way preposition with accusative (movement → auf den Tisch)"
    ),

    // ═══════════════════════════════════════════════════════
    // CATEGORY: Register / Formality (du vs Sie)
    // ═══════════════════════════════════════════════════════

    TestCase(
        input: "Could you please send me the report by tomorrow?",
        direction: "en-de",
        expectedContains: ["du", "mir", "Bericht", "morgen"],
        mustNotContain: ["Sie", "Ihnen"],
        category: "REGISTER",
        description: "Informal: must use 'du/dir/dich', never 'Sie/Ihnen'"
    ),
    TestCase(
        input: "Let me know when you're free and we can grab coffee.",
        direction: "en-de",
        expectedContains: ["du", "Kaffee"],
        mustNotContain: ["Sie"],
        category: "REGISTER",
        description: "Casual invitation — informal register"
    ),
    TestCase(
        input: "Don't forget to call your mom tonight.",
        direction: "en-de",
        expectedContains: ["dein", "Mama"],
        mustNotContain: ["Ihre"],
        category: "REGISTER",
        description: "Imperative with possessive — informal 'deine' not 'Ihre'"
    ),

    // ═══════════════════════════════════════════════════════
    // CATEGORY: Vocabulary / Loanwords
    // ═══════════════════════════════════════════════════════

    TestCase(
        input: "I just finished watching the new series on Netflix. It was really good, you should check it out.",
        direction: "en-de",
        expectedContains: ["Serie", "Netflix"],
        mustNotContain: ["gelesen"],
        category: "VOCAB",
        description: "'watching' → 'geschaut/angesehen' (not 'gelesen'=reading)"
    ),
    TestCase(
        input: "The team meeting got cancelled so I worked from home instead.",
        direction: "en-de",
        expectedContains: ["Meeting", "Home"],
        mustNotContain: [],
        category: "VOCAB",
        description: "English loanwords: Team, Meeting, Home Office kept as-is"
    ),
    TestCase(
        input: "I need to update the software on my laptop before the presentation.",
        direction: "en-de",
        expectedContains: ["Software", "Laptop"],
        mustNotContain: [],
        category: "VOCAB",
        description: "Tech loanwords: Software, Laptop preserved"
    ),
    TestCase(
        input: "Can you share the feedback from the customer workshop?",
        direction: "en-de",
        expectedContains: ["Feedback", "Workshop"],
        mustNotContain: [],
        category: "VOCAB",
        description: "Business loanwords: Feedback, Workshop kept in German"
    ),

    // ═══════════════════════════════════════════════════════
    // CATEGORY: Natural Expression
    // ═══════════════════════════════════════════════════════

    TestCase(
        input: "I think we should go to the park today because I feel like getting some fresh air.",
        direction: "en-de",
        expectedContains: ["ich", "Park", "frische Luft"],
        mustNotContain: ["du denkst"],
        category: "NATURAL",
        description: "'I feel like' → natural German idiom (Lust haben / Lust auf)"
    ),
    TestCase(
        input: "It doesn't matter, let's just figure it out when we get there.",
        direction: "en-de",
        expectedContains: ["egal"],
        mustNotContain: [],
        category: "NATURAL",
        description: "Casual idiom 'doesn't matter' → 'egal/macht nichts'"
    ),
    TestCase(
        input: "I'm running late, can you let them know I'll be there in ten minutes?",
        direction: "en-de",
        expectedContains: ["spät", "zehn Minuten"],
        mustNotContain: [],
        category: "NATURAL",
        description: "'running late' → natural German (spät dran / verspätet)"
    ),

    // ═══════════════════════════════════════════════════════
    // CATEGORY: DE→EN Accuracy
    // ═══════════════════════════════════════════════════════

    TestCase(
        input: "Ich habe gestern einen neuen Laptop gekauft, weil mein alter kaputt gegangen ist.",
        direction: "de-en",
        expectedContains: ["bought", "laptop", "broke"],
        mustNotContain: [],
        category: "DE→EN",
        description: "Basic past tense narrative"
    ),
    TestCase(
        input: "Könntest du mir bitte helfen, den Schrank in das andere Zimmer zu tragen?",
        direction: "de-en",
        expectedContains: ["help", "carry", "room"],
        mustNotContain: [],
        category: "DE→EN",
        description: "Konjunktiv II polite request"
    ),
    TestCase(
        input: "Wenn ich das früher gewusst hätte, wäre ich anders vorgegangen.",
        direction: "de-en",
        expectedContains: ["known", "earlier", "differently"],
        mustNotContain: [],
        category: "DE→EN",
        description: "Konjunktiv II Plusquamperfekt (hypothetical past)"
    ),
    TestCase(
        input: "Es lohnt sich nicht, darüber nachzudenken, weil wir es sowieso nicht ändern können.",
        direction: "de-en",
        expectedContains: ["worth", "change"],
        mustNotContain: [],
        category: "DE→EN",
        description: "Reflexive + separable verb + modal"
    ),
    TestCase(
        input: "Ich habe mich so auf das Konzert gefreut, aber es wurde leider abgesagt.",
        direction: "de-en",
        expectedContains: ["concert", "cancel"],
        mustNotContain: [],
        category: "DE→EN",
        description: "Reflexive verb + passive (wurde abgesagt)"
    ),

    // ═══════════════════════════════════════════════════════
    // CATEGORY: Longer / Multi-sentence
    // ═══════════════════════════════════════════════════════

    TestCase(
        input: "Hey, I wanted to ask if you're free on Saturday. I'm planning a barbecue and it would be great if you could come. Let me know!",
        direction: "en-de",
        expectedContains: ["ich", "Samstag", "Grillen", "du"],
        mustNotContain: ["Sie"],
        category: "MULTI",
        description: "Casual multi-sentence invitation — consistent register"
    ),
    TestCase(
        input: "I've been thinking about what you said yesterday and I think you're right. We should start earlier next time.",
        direction: "en-de",
        expectedContains: ["ich", "nachgedacht", "du", "Recht", "früher"],
        mustNotContain: [],
        category: "MULTI",
        description: "Multi-sentence with I/you interplay — roles preserved"
    ),
]


// --- Ollama LLM test ---
func testOllama(host: String, model: String) async {
    print("═══════════════════════════════════════════════════════════════")
    print(" Ollama LLM Tests (\(model))")
    print("═══════════════════════════════════════════════════════════════\n")

    var passed = 0
    var failed = 0
    var categoryResults: [String: (passed: Int, total: Int)] = [:]
    var currentCategory = ""

    for (i, test) in tests.enumerated() {
        if test.category != currentCategory {
            currentCategory = test.category
            print("  ── \(currentCategory) ──────────────────────────────────")
        }

        let messages: [[String: String]]
        if test.direction == "en-de" {
            messages = [
                ["role": "system", "content": "Translate English to informal German (du). Keep English loanwords used in German (Team, Meeting, Software, Feedback, Workshop, Laptop, App, Content, Streaming, Home Office). Output ONLY the German translation."],
                ["role": "user", "content": "Can you help me carry this box?"],
                ["role": "assistant", "content": "Kannst du mir helfen, diese Kiste zu tragen?"],
                ["role": "user", "content": "Will you drive me to the station?"],
                ["role": "assistant", "content": "Fährst du mich zum Bahnhof?"],
                ["role": "user", "content": "I told you we should leave earlier."],
                ["role": "assistant", "content": "Ich habe dir gesagt, dass wir früher gehen sollten."],
                ["role": "user", "content": test.input]
            ]
        } else {
            messages = [
                ["role": "system", "content": "Translate German to natural English. Output ONLY the English translation."],
                ["role": "user", "content": "Könntest du mir bitte helfen, den Schrank in das andere Zimmer zu tragen?"],
                ["role": "assistant", "content": "Could you please help me carry the wardrobe into the other room?"],
                ["role": "user", "content": test.input]
            ]
        }

        let body: [String: Any] = [
            "model": model,
            "messages": messages,
            "stream": false,
            "options": ["temperature": 0]
        ]

        var request = URLRequest(url: URL(string: "\(host)/api/chat")!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try! JSONSerialization.data(withJSONObject: body)
        request.timeoutInterval = 60

        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let message = json["message"] as? [String: Any],
                  let translated = message["content"] as? String else {
                print("  [\(i+1)] ✗ Parse error")
                failed += 1
                categoryResults[test.category, default: (0, 0)].total += 1
                continue
            }

            let cleaned = translated.trimmingCharacters(in: .whitespacesAndNewlines)
            let lower = cleaned.lowercased()
            var testPassed = true
            var issues: [String] = []

            for expected in test.expectedContains {
                if !lower.contains(expected.lowercased()) {
                    testPassed = false
                    issues.append("missing '\(expected)'")
                }
            }
            for banned in test.mustNotContain {
                if lower.contains(banned.lowercased()) {
                    testPassed = false
                    issues.append("has '\(banned)'")
                }
            }

            let mark = testPassed ? "✓" : "✗"
            if testPassed { passed += 1 } else { failed += 1 }
            categoryResults[test.category, default: (0, 0)].total += 1
            if testPassed { categoryResults[test.category, default: (0, 0)].passed += 1 }

            print("  [\(i+1)] \(mark) \(test.description)")
            print("       IN:  \(test.input.prefix(80))\(test.input.count > 80 ? "..." : "")")
            print("       OUT: \(cleaned)")
            if !issues.isEmpty {
                print("       ⚠️  \(issues.joined(separator: ", "))")
            }
            print("")
        } catch {
            print("  [\(i+1)] ✗ Error: \(error.localizedDescription)")
            failed += 1
            categoryResults[test.category, default: (0, 0)].total += 1
        }
    }

    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━")
    print(" OLLAMA TOTAL: \(passed)/\(passed + failed) passed (\(Int(Double(passed) / Double(passed + failed) * 100))%)")
    print("")
    for cat in ["I/YOU", "GRAMMAR", "REGISTER", "VOCAB", "NATURAL", "DE→EN", "MULTI"] {
        if let r = categoryResults[cat] {
            let pct = r.total > 0 ? Int(Double(r.passed) / Double(r.total) * 100) : 0
            print("   \(cat.padding(toLength: 10, withPad: " ", startingAt: 0)) \(r.passed)/\(r.total) (\(pct)%)")
        }
    }
    print("━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\n")
}

// --- Main ---
let ollamaHost = "http://127.0.0.1:11435"
let translationModel = "qwen2.5:7b"

let semaphore = DispatchSemaphore(value: 0)

Task {
    await testOllama(host: ollamaHost, model: translationModel)
    semaphore.signal()
}

semaphore.wait()
