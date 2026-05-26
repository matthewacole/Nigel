import Foundation

enum ServerStatus: Equatable {
    case starting
    case ready(port: Int)
    case failed(String)
}

struct AnalyzedMove: Codable {
    let word: String
    let score: Int
}

class PythonEngineClient: ObservableObject {
    @Published private(set) var serverStatus: ServerStatus = .starting
    private var serverTask: Process?
    private var bunTask: Process?
    private var bunStdin: FileHandle?
    private var bunStdout: FileHandle?
    private let scriptDir: URL
    private let pythonDepsPath: String
    private var bunOutputBuffer = ""
    private var bunSemaphore = DispatchSemaphore(value: 1)

    init() {
        let bundle = Bundle.main
        let dir = bundle.url(forResource: "scrabble-python", withExtension: nil, subdirectory: nil)
            ?? URL(fileURLWithPath: "")
        let deps = dir.appendingPathComponent("python_deps").path
        self.scriptDir = dir
        self.pythonDepsPath = deps
    }

    deinit {
        shutdownServer()
        bunTask?.terminate()
    }

    func startServer() {
        guard case .starting = serverStatus else { return }

        let bridgePath = scriptDir.appendingPathComponent("nigel_bridge.py").path
        guard FileManager.default.fileExists(atPath: bridgePath) else {
            serverStatus = .failed("Missing nigel_bridge.py")
            DebugLogger.shared.log(turnNumber: 0, playerName: "System", category: "SERVER", message: "FAILED: Missing nigel_bridge.py")
            return
        }

        let port = 19654

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/python3")

        var env = ProcessInfo.processInfo.environment
        env["PYTHONPATH"] = pythonDepsPath
        process.environment = env

        process.arguments = [
            "-m", "uvicorn", "nigel_bridge:app",
            "--host", "127.0.0.1",
            "--port", "\(port)",
            "--log-level", "info"
        ]
        process.currentDirectoryURL = scriptDir

        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        DebugLogger.shared.log(turnNumber: 0, playerName: "System", category: "SERVER", message: "Starting Python engine on port \(port)...")

        do {
            try process.run()
            self.serverTask = process
        } catch {
            serverStatus = .failed("Launch failed: \(error.localizedDescription)")
            DebugLogger.shared.log(turnNumber: 0, playerName: "System", category: "SERVER", message: "FAILED: Launch error: \(error.localizedDescription)")
            return
        }

        DispatchQueue.global(qos: .background).async { [weak self] in
            let healthURL = URL(string: "http://127.0.0.1:\(port)/docs")!
            let deadline = Date().addingTimeInterval(15)

            while Date() < deadline {
                if !(self?.serverTask?.isRunning ?? false) {
                    DispatchQueue.main.async {
                        self?.serverStatus = .failed("Python process exited unexpectedly")
                        self?.shutdownServer()
                        DebugLogger.shared.log(turnNumber: 0, playerName: "System", category: "SERVER", message: "FAILED: Python process exited unexpectedly")
                    }
                    return
                }

                let sema = DispatchSemaphore(value: 0)
                var serverUp = false
                URLSession.shared.dataTask(with: healthURL) { _, response, _ in
                    if let http = response as? HTTPURLResponse, http.statusCode == 200 {
                        serverUp = true
                    }
                    sema.signal()
                }.resume()
                _ = sema.wait(timeout: .now() + 2)

                if serverUp {
                    DispatchQueue.main.async {
                        print("[Nigel] Python engine ready on port \(port)")
                        self?.serverStatus = .ready(port: port)
                        DebugLogger.shared.log(turnNumber: 0, playerName: "System", category: "SERVER", message: "Python engine ready on port \(port)")
                    }
                    return
                }

                Thread.sleep(forTimeInterval: 0.1)
            }

            DispatchQueue.main.async {
                self?.serverStatus = .failed("Python server did not become ready within 15 seconds")
                self?.shutdownServer()
                DebugLogger.shared.log(turnNumber: 0, playerName: "System", category: "SERVER", message: "FAILED: Python server did not become ready within 15 seconds")
            }
        }
    }

    func shutdownServer() {
        serverTask?.terminate()
        serverTask = nil
        if case .ready = serverStatus {
            serverStatus = .failed("Shut down")
        }
    }

    // MARK: - API Methods

    func validateMove(board: [[BoardSquare]], word: String, row: Int, col: Int, horizontal: Bool) async -> (valid: Bool, score: Int, explanation: [String], message: String) {
        guard case .ready(let port) = serverStatus else {
            return (false, 0, [], "Server not ready")
        }

        let boardJSON = board.map { row in
            row.map { sq -> String? in
                sq.tile.map { String($0.letter) }
            }
        }

        let payload: [String: Any] = [
            "board": boardJSON,
            "word": word.uppercased(),
            "row": row,
            "col": col,
            "horizontal": horizontal
        ]

        guard let result = await _post(path: "/validate", payload: payload, port: port),
              let valid = result["valid"] as? Bool else {
            return (false, 0, [], "Network error")
        }

        if valid {
            let score = result["score"] as? Int ?? 0
            let explanation = result["explanation"] as? [String] ?? []
            DebugLogger.shared.log(turnNumber: 0, playerName: "Engine", category: "VALIDATE", message: "Python /validate PASSED: word=\"\(word)\" score=\(score)", data: [
                "word": word,
                "row": row,
                "col": col,
                "horizontal": horizontal,
                "score": score,
                "explanation": explanation.joined(separator: "; ")
            ])
            return (true, score, explanation, "")
        } else {
            let message = result["message"] as? String ?? "Invalid move"
            DebugLogger.shared.log(turnNumber: 0, playerName: "Engine", category: "VALIDATE", message: "Python /validate FAILED: \(message)")
            return (false, 0, [], message)
        }
    }

    func getAIMove(board: [[BoardSquare]], rack: [Tile], difficulty: Difficulty) async -> (found: Bool, word: String, row: Int, col: Int, horizontal: Bool, score: Int, explanation: [String]) {
        guard case .ready(let port) = serverStatus else {
            return (false, "", 0, 0, true, 0, [])
        }

        let boardJSON = board.map { row in
            row.map { sq -> String? in
                sq.tile.map { String($0.letter) }
            }
        }

        let rackLetters = rack.map { String($0.letter) }

        let payload: [String: Any] = [
            "board": boardJSON,
            "rack": rackLetters,
            "difficulty": difficulty.rawValue
        ]

        guard let result = await _post(path: "/ai_move", payload: payload, port: port),
              let found = result["found"] as? Bool, found else {
            return (false, "", 0, 0, true, 0, [])
        }

        let word = result["word"] as? String ?? ""
        let row = result["row"] as? Int ?? 0
        let col = result["col"] as? Int ?? 0
        let horizontal = result["horizontal"] as? Bool ?? true
        let score = result["score"] as? Int ?? 0
        let explanation = result["explanation"] as? [String] ?? []

        DebugLogger.shared.log(turnNumber: 0, playerName: "Engine", category: "AI", message: "Python /ai_move response: word=\"\(word)\" at (\(row),\(col)) \(horizontal ? "H" : "V") score=\(score)", data: [
            "word": word,
            "row": row,
            "col": col,
            "horizontal": horizontal,
            "score": score
        ])

        return (true, word, row, col, horizontal, score, explanation)
    }

    func analyzeMove(board: [[String?]], rack: [String]) async -> [AnalyzedMove] {
        return await analyzeMoveViaBun(board: board, rack: rack)
    }

    // MARK: - Private

    private func _post(path: String, payload: [String: Any], port: Int) async -> [String: Any]? {
        let url = URL(string: "http://127.0.0.1:\(port)\(path)")!
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        } catch {
            print("[Nigel] JSON encode error: \(error)")
            return nil
        }

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                print("[Nigel] HTTP error: \(response)")
                return nil
            }
            let json = try JSONSerialization.jsonObject(with: data) as? [String: Any]
            return json
        } catch {
            print("[Nigel] Network error: \(error)")
            return nil
        }
    }

    // MARK: - Bun Analysis

    func startBunAnalyzer() {
        guard bunTask == nil else { return }

        let possiblePaths = [
            "/usr/local/bin/bun",
            "\(FileManager.default.homeDirectoryForCurrentUser.path)/.bun/bin/bun",
            "/opt/homebrew/bin/bun",
        ]
        let bunPath = possiblePaths.first(where: { FileManager.default.fileExists(atPath: $0) })
        guard let bunPath = bunPath else {
            print("[Nigel Bun] Bun not found — analysis won't be available")
            return
        }
        let bridgePath = Bundle.main.url(forResource: "analyze_bridge", withExtension: "ts", subdirectory: "scrabble-solver")
            ?? Bundle.main.url(forResource: "analyze_bridge", withExtension: "ts", subdirectory: nil)

        guard let bridgePath = bridgePath else {
            print("[Nigel Bun] Bridge script not found in bundle")
            return
        }
        guard FileManager.default.fileExists(atPath: bunPath) else {
            print("[Nigel Bun] Bun not found at \(bunPath)")
            return
        }

        let process = Process()
        process.executableURL = URL(fileURLWithPath: bunPath)
        process.arguments = ["run", bridgePath.path]
        process.currentDirectoryURL = bridgePath.deletingLastPathComponent()

        let stdinPipe = Pipe()
        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardInput = stdinPipe
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        // Capture stderr for debugging
        let stderrHandle = stderrPipe.fileHandleForReading
        stderrHandle.readabilityHandler = { handle in
            let data = handle.availableData
            if !data.isEmpty, let error = String(data: data, encoding: .utf8) {
                print("[Nigel Bun] stderr: \(error.trimmingCharacters(in: .whitespacesAndNewlines))")
            }
        }

        do {
            try process.run()
            self.bunTask = process
            self.bunStdin = stdinPipe.fileHandleForWriting
            self.bunStdout = stdoutPipe.fileHandleForReading
            print("[Nigel Bun] Analyzer started")
            
            // Ping-pong handshake: wait for Bun to signal ready
            self.waitForBunReady()
        } catch {
            print("[Nigel Bun] Launch failed: \(error)")
        }
    }

    private func waitForBunReady() {
        // Give Bun time to load the trie, then send ping
        DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 2.0) { [weak self] in
            guard let self = self, let stdin = self.bunStdin else { return }
            let ping = "{\"ping\": true}\n"
            if let data = ping.data(using: .utf8) {
                stdin.write(data)
            }
            // Wait for pong response
            DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + 1.0) { [weak self] in
                guard let stdout = self?.bunStdout else { return }
                if let responseData = try? stdout.availableData,
                   let responseStr = String(data: responseData, encoding: .utf8),
                   responseStr.contains("\"pong\"") {
                    print("[Nigel Bun] Handshake complete — ready for analysis")
                }
            }
        }
    }

    private func analyzeMoveViaBun(board: [[String?]], rack: [String]) async -> [AnalyzedMove] {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async { [weak self] in
                guard let self else {
                    continuation.resume(returning: [])
                    return
                }

                self.bunSemaphore.wait()

                if self.bunTask == nil || self.bunTask?.isRunning != true {
                    self.startBunAnalyzer()
                    Thread.sleep(forTimeInterval: 3)
                }

                let payload: [String: Any] = ["board": board, "rack": rack]
                guard let jsonData = try? JSONSerialization.data(withJSONObject: payload),
                      var line = String(data: jsonData, encoding: .utf8) else {
                    self.bunSemaphore.signal()
                    continuation.resume(returning: [])
                    return
                }
                line += "\n"

                // Write request
                if let data = line.data(using: .utf8) {
                    self.bunStdin?.write(data)
                }

                // Read response with timeout
                let startTime = Date()
                let timeout: TimeInterval = 2.0
                var result: [AnalyzedMove] = []

                while Date().timeIntervalSince(startTime) < timeout {
                    Thread.sleep(forTimeInterval: 0.1)
                    if let responseData = try? self.bunStdout?.availableData,
                       let responseStr = String(data: responseData, encoding: .utf8)?.trimmingCharacters(in: .whitespacesAndNewlines),
                       !responseStr.isEmpty {
                        if let responseJSON = try? JSONSerialization.jsonObject(with: Data(responseStr.utf8)) as? [String: Any],
                           let movesData = responseJSON["moves"] as? [[String: Any]] {
                            for m in movesData {
                                if let word = m["word"] as? String, let score = m["score"] as? Int {
                                    result.append(AnalyzedMove(word: word, score: score))
                                }
                            }
                        }
                        break
                    }
                }

                self.bunSemaphore.signal()
                continuation.resume(returning: result)
            }
        }
    }
}
