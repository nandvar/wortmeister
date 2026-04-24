.PHONY: build run bundle install clean download-ollama

SOURCES := $(shell find Sources -name "*.swift")
SDK := /Library/Developer/CommandLineTools/SDKs/MacOSX.sdk
TARGET := arm64-apple-macosx14.0
OLLAMA_VERSION := 0.21.2
OLLAMA_CACHE := .cache/ollama-$(OLLAMA_VERSION)

build:
	@mkdir -p .build
	swiftc -swift-version 5 -target $(TARGET) -sdk $(SDK) -O -o .build/Wortmeister $(SOURCES)

run: bundle
	open build/Wortmeister.app

download-ollama:
	@mkdir -p .cache
	@if [ ! -d "$(OLLAMA_CACHE)" ]; then \
		echo "Downloading Ollama v$(OLLAMA_VERSION)..."; \
		curl -L -o .cache/ollama-darwin.tgz \
			"https://github.com/ollama/ollama/releases/download/v$(OLLAMA_VERSION)/ollama-darwin.tgz"; \
		mkdir -p $(OLLAMA_CACHE); \
		tar xzf .cache/ollama-darwin.tgz -C $(OLLAMA_CACHE); \
		rm -f .cache/ollama-darwin.tgz; \
	fi

bundle: build download-ollama
	bash Scripts/bundle.sh

install: bundle
	cp -R build/Wortmeister.app /Applications/
	@echo "Installed Wortmeister.app to /Applications"

clean:
	rm -rf .build/ build/ .cache/
