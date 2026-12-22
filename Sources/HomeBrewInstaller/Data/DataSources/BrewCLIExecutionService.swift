import Foundation
import AppKit

/// Owns one `Process` run: the pipe, the accumulated output and the
/// cancellation flag. Kept as a class so the cancellation handler can reach the
/// running process without making `Process`/`Pipe` themselves `Sendable`.
private final class BrewProcessRunner: @unchecked Sendable {
    let process = Process()
    let pipe = Pipe()

    private var output = Data()
    private var isCancelled = false
    private let lock = NSLock()

    func append(_ chunk: Data) {
        guard !chunk.isEmpty else { return }
        lock.lock()
        output.append(chunk)
        lock.unlock()
    }

    var outputText: String {
        lock.lock()
        defer { lock.unlock() }
        return String(data: output, encoding: .utf8) ?? ""
    }

    func cancel() {
        lock.lock()
        isCancelled = true
        lock.unlock()
        terminateIfCancelled()
    }

    func terminateIfCancelled() {
        lock.lock()
        let cancelled = isCancelled
        lock.unlock()
        if cancelled, process.isRunning {
            process.terminate()
        }
    }
}

final class BrewCLIExecutionService: @unchecked Sendable {
    static let shared = BrewCLIExecutionService()
    static let candidatePaths = ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"]

    func findExecutable() -> String? {
        for path in Self.candidatePaths where FileManager.default.fileExists(atPath: path) {
            return path
        }
        return nil
    }

    func run(_ path: String, _ args: [String], extraEnv: [String: String] = [:]) async -> (output: String, success: Bool) {
        let runner = BrewProcessRunner()
        let runnerProcess = runner.process
        runnerProcess.executableURL = URL(fileURLWithPath: path)
        runnerProcess.arguments = args

        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "/opt/homebrew/bin:/opt/homebrew/sbin:/usr/local/bin:" + (env["PATH"] ?? "/usr/bin:/bin")
        for (key, value) in extraEnv { env[key] = value }
        runnerProcess.environment = env

        runnerProcess.standardOutput = runner.pipe
        runnerProcess.standardError = runner.pipe

        let drained = DispatchGroup()

        return await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                // Drain the pipe on its own thread for the whole life of the
                // process. Reading only after termination deadlocks as soon as
                // the child writes past the pipe buffer (~64KB), which
                // `brew install`/`brew upgrade` do routinely: the child blocks
                // on write, never exits, and the termination handler that would
                // resume this continuation never fires.
                //
                // A blocking read-to-EOF (rather than a readability handler)
                // also guarantees every byte has landed in the buffer before
                // the output is snapshotted: the group is only left once EOF is
                // reached, and `terminationHandler` waits for that.
                drained.enter()
                DispatchQueue.global(qos: .userInitiated).async {
                    runner.append(runner.pipe.fileHandleForReading.readDataToEndOfFile())
                    drained.leave()
                }

                runnerProcess.terminationHandler = { process in
                    drained.wait()
                    continuation.resume(returning: (runner.outputText, process.terminationStatus == 0))
                }

                do {
                    try runnerProcess.run()
                    runner.terminateIfCancelled()
                } catch {
                    // Release the write end so the blocked reader finishes.
                    try? runner.pipe.fileHandleForWriting.close()
                    continuation.resume(returning: (LF("실행 실패: %@", error.localizedDescription), false))
                }
            }
        } onCancel: {
            runner.cancel()
        }
    }

    func runElevated(_ path: String, _ args: [String]) async -> (output: String, success: Bool) {
        guard let askpass = makeAskpassScript() else {
            return (L("관리자 암호 입력창을 준비하지 못했습니다."), false)
        }
        defer { try? FileManager.default.removeItem(at: askpass) }
        return await run(path, args, extraEnv: ["SUDO_ASKPASS": askpass.path])
    }

    private func makeAskpassScript() -> URL? {
        let prompt = L("Homebrew 작업에 관리자 암호가 필요합니다.")
        let appleScript = "display dialog \"\(prompt)\" default answer \"\" with hidden answer with icon caution"
        let script = """
        #!/bin/sh
        osascript -e '\(appleScript)' -e 'text returned of result'
        """
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("brewmanager-askpass-\(UUID().uuidString).sh")
        do {
            try script.write(to: url, atomically: true, encoding: .utf8)
            try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: url.path)
            return url
        } catch {
            return nil
        }
    }

    func isPermissionError(_ output: String) -> Bool {
        let needles = [
            "Operation not permitted", "not permitted to send Apple events",
            "App Management", "Permission denied", "you don't have permission",
        ]
        return needles.contains { output.localizedCaseInsensitiveContains($0) }
    }

    func isSudoPasswordNeeded(_ output: String) -> Bool {
        let needles = [
            "a password is required", "sudo: a terminal is required", "sudo: no tty present",
        ]
        return needles.contains { output.localizedCaseInsensitiveContains($0) }
    }
}
