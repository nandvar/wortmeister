import Foundation

@MainActor
final class OllamaProcessManager: ObservableObject {
    enum ProcessState: Equatable {
        case notStarted
        case starting
        case running
        case failed(String)
    }

    @Published var state: ProcessState = .notStarted

    let host = Constants.ollamaHost
    private var process: Process?
    private let session = URLSession.shared

    var modelsDirectory: String {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        return appSupport.appendingPathComponent(Constants.appSupportSubdirectory).appendingPathComponent("models").path
    }

    private var ollamaRuntimeDir: String {
        Bundle.main.bundlePath + "/Contents/Resources/ollama-runtime"
    }

    private var ollamaBinaryPath: String {
        ollamaRuntimeDir + "/ollama"
    }

    func startServer() async {
        state = .starting

        if await portInUse() {
            await killExistingProcess()
            try? await Task.sleep(nanoseconds: 500_000_000)
        }

        let binaryPath = ollamaBinaryPath
        guard FileManager.default.fileExists(atPath: binaryPath) else {
            state = .failed("Ollama binary not found in app bundle.")
            return
        }

        let modelsDir = modelsDirectory
        try? FileManager.default.createDirectory(atPath: modelsDir, withIntermediateDirectories: true)

        let proc = Process()
        proc.executableURL = URL(fileURLWithPath: binaryPath)
        proc.arguments = ["serve"]
        let runtimeDir = ollamaRuntimeDir
        proc.currentDirectoryURL = URL(fileURLWithPath: runtimeDir)
        proc.environment = [
            "OLLAMA_HOST": "127.0.0.1:\(Constants.ollamaPort)",
            "OLLAMA_MODELS": modelsDir,
            "OLLAMA_KEEP_ALIVE": Constants.ollamaKeepAlive,
            "HOME": NSHomeDirectory(),
            "PATH": "/usr/bin:/bin:/usr/sbin:/sbin",
            "DYLD_LIBRARY_PATH": runtimeDir
        ]
        proc.standardOutput = FileHandle.nullDevice
        proc.standardError = FileHandle.nullDevice

        do {
            try proc.run()
            self.process = proc

            proc.terminationHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    guard let self, self.state == .running else { return }
                    self.state = .failed("Ollama process exited unexpectedly.")
                }
            }

            let ready = await waitForReady(timeout: 15)
            if ready {
                state = .running
            } else {
                proc.terminate()
                self.process = nil
                state = .failed("Ollama failed to start within timeout.")
            }
        } catch {
            state = .failed("Failed to launch Ollama: \(error.localizedDescription)")
        }
    }

    func stopServer() {
        guard let proc = process, proc.isRunning else { return }
        proc.terminationHandler = nil
        proc.terminate()
        DispatchQueue.global().asyncAfter(deadline: .now() + 2) {
            if proc.isRunning {
                proc.interrupt()
            }
        }
        process = nil
        state = .notStarted
    }

    private func waitForReady(timeout: Int) async -> Bool {
        let url = URL(string: host + Constants.tagsEndpoint)!
        for _ in 0..<(timeout * 5) {
            if Task.isCancelled { return false }
            do {
                let (_, response) = try await session.data(from: url)
                if (response as? HTTPURLResponse)?.statusCode == 200 {
                    return true
                }
            } catch {}
            try? await Task.sleep(nanoseconds: 200_000_000)
        }
        return false
    }

    private func portInUse() async -> Bool {
        let url = URL(string: host + Constants.tagsEndpoint)!
        do {
            let (_, response) = try await session.data(from: url)
            return (response as? HTTPURLResponse)?.statusCode == 200
        } catch {
            return false
        }
    }

    private func killExistingProcess() async {
        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/bin/lsof")
        task.arguments = ["-ti", ":\(Constants.ollamaPort)"]
        let pipe = Pipe()
        task.standardOutput = pipe
        task.standardError = FileHandle.nullDevice
        try? task.run()
        task.waitUntilExit()

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else { return }
        for line in output.split(separator: "\n") {
            if let pid = Int32(line.trimmingCharacters(in: .whitespaces)) {
                kill(pid, SIGTERM)
            }
        }
    }

    deinit {
        process?.terminationHandler = nil
        if let proc = process, proc.isRunning {
            proc.terminate()
        }
    }
}
