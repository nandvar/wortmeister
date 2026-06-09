# Wortmeister

A macOS menu bar app that helps you learn German by correcting, translating, and explaining your writing — powered by local LLMs via Ollama. No cloud, no API keys, no subscriptions.

## How it works

1. **Copy any text** twice quickly (double ⌘C) — Wortmeister pops up
2. **Choose a mode:**
   - **Write & Score** (C) — writes German? Get corrections, grammar explanations, and earn points. Writes English? Gets translated to German.
   - **Read & Learn** (X) — reads German text, translates it to English, extracts vocabulary, and explains grammar rules.
3. **Result is auto-copied** to your clipboard — paste it wherever you were writing

The app runs entirely on your machine using [Ollama](https://ollama.com) with Qwen 2.5 models (7B for translation, 1.5B for explanations). No data leaves your device.

## Gamification

Wortmeister tracks your progress and turns language learning into a game:

- **Points** — earn points for correct German words, bonus for using vocabulary you've learned
- **Vocabulary bank** — nouns extracted from text you read are saved and tracked
- **Difficulty levels** — Easy → Expert. Higher difficulty gives fewer points per correct word but costs more to translate (forcing you to write in German)
- **Stats** — total rewrites, translations, reads, words written, accuracy

## Requirements

- macOS 14.0+ (Sonoma)
- Apple Silicon (arm64)
- ~5GB disk space (for Ollama + models)

## Install

```bash
git clone https://github.com/nandvar/wortmeister.git
cd wortmeister
make install
```

This will:
1. Compile the Swift binary
2. Download Ollama runtime (bundled inside the app)
3. Bundle everything into `Wortmeister.app`
4. Copy it to `/Applications`

On first launch, the app downloads the required models (~4.5GB total) — this happens once.

## Build without installing

```bash
make bundle    # builds .app in build/
make run       # builds and opens the app
```

## Architecture

```
Sources/Wortmeister/
├── App/              AppDelegate — menu bar, hotkey handling, panel management
├── Models/           TranslationMode, Difficulty, GameState, VocabularyEntry
├── Services/         Ollama process manager, model setup, hotkey detection
├── Utilities/        Constants, PromptBuilder, LanguageDetector, ScoreCalculator
├── ViewModels/       TranslatorViewModel — core logic and LLM orchestration
└── Views/            SwiftUI views — floating panel, translator UI, retro menu
```

- **Self-contained** — Ollama binary is bundled inside the `.app`, no separate install needed
- **Runs as accessory** — menu bar only, no Dock icon
- **Private port** — uses `127.0.0.1:11435` to avoid conflicts with system Ollama

## Models

| Model | Size | Purpose |
|-------|------|---------|
| `qwen2.5:7b` | ~4GB | Translation, rewriting, grammar correction |
| `qwen2.5:1.5b` | ~1GB | Vocabulary extraction, grammar explanations |

## License

MIT
