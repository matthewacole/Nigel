import Foundation
import Darwin

class MagpieEngine {
    private var libraryHandle: UnsafeMutableRawPointer?
    private var magpieContext: UnsafeMutableRawPointer?
    private var isInitialized = false
    private let dataPath: String

    private var magpie_create: (@convention(c) (UnsafePointer<CChar>) -> UnsafeMutableRawPointer?)?
    private var magpie_destroy: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?
    private var magpie_run_sync: (@convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CChar>) -> Int32)?
    private var magpie_get_and_clear_error: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutablePointer<CChar>?)?
    private var magpie_get_last_command_output: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutablePointer<CChar>?)?
    private var magpie_get_last_command_status_message: (@convention(c) (UnsafeMutableRawPointer?) -> UnsafeMutablePointer<CChar>?)?
    private var magpie_stop_current_command: (@convention(c) (UnsafeMutableRawPointer?) -> Void)?
    private var magpie_get_thread_status: (@convention(c) (UnsafeMutableRawPointer?) -> Int32)?

    enum MagpieError: Error {
        case libraryNotFound
        case symbolNotFound(String)
        case initializationFailed
        case commandFailed(String)
    }

    init(dataPath: String) {
        // Find MAGPIE data directory — check bundle first, then fallback paths
        var resolvedPath = dataPath
        let possibleDataPaths: [String?] = [
            Bundle.main.url(forResource: "MAGPIE_Data", withExtension: nil)?.path,
            Bundle.main.url(forResource: "data", withExtension: nil, subdirectory: "MAGPIE_Data")?.path,
            "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/External/MAGPIE/data",
        ]
        for path in possibleDataPaths {
            if let path = path, FileManager.default.fileExists(atPath: path) {
                resolvedPath = path
                break
            }
        }
        self.dataPath = resolvedPath
    }

    deinit {
        if let ctx = magpieContext {
            magpie_destroy?(ctx)
        }
        if let lib = libraryHandle {
            dlclose(lib)
        }
    }

    func initialize() -> Bool {
        guard !isInitialized else { return true }

        let libraryPaths = [
            "@executable_path/../Frameworks/libmagpie.dylib",
            "@executable_path/../Resources/lib/libmagpie.dylib",
            "/usr/local/lib/libmagpie.dylib",
            "libmagpie"
        ]

        for path in libraryPaths {
            libraryHandle = dlopen(path, RTLD_NOW | RTLD_GLOBAL)
            if libraryHandle != nil { break }
        }

        guard let lib = libraryHandle else {
            print("MAGPIE: Library not found. AI opponents will use fallback logic.")
            return false
        }

        magpie_create = loadSymbol(lib, "magpie_create")
        magpie_destroy = loadSymbol(lib, "magpie_destroy")
        magpie_run_sync = loadSymbol(lib, "magpie_run_sync")
        magpie_get_and_clear_error = loadSymbol(lib, "magpie_get_and_clear_error")
        magpie_get_last_command_output = loadSymbol(lib, "magpie_get_last_command_output")
        magpie_get_last_command_status_message = loadSymbol(lib, "magpie_get_last_command_status_message")
        magpie_stop_current_command = loadSymbol(lib, "magpie_stop_current_command")
        magpie_get_thread_status = loadSymbol(lib, "magpie_get_thread_status")

        guard magpie_create != nil, magpie_destroy != nil, magpie_run_sync != nil else {
            print("MAGPIE: Failed to load required symbols.")
            return false
        }

        guard FileManager.default.fileExists(atPath: dataPath) else {
            print("MAGPIE: Data path does not exist: \(dataPath)")
            return false
        }

        let cPath = dataPath.cString(using: .utf8)
        guard let path = cPath, let ctx = magpie_create?(path) else {
            print("MAGPIE: magpie_create failed for path: \(dataPath)")
            return false
        }

        magpieContext = ctx
        isInitialized = true

        let setupCommand = "set -lex CSW21 -ld english"
        let setupResult = magpie_run_sync?(ctx, setupCommand)
        if setupResult != 0 {
            print("MAGPIE: Warning - lexicon setup returned \(setupResult ?? -1)")
        }

        // Use UCGI output format (no board grid, easier to parse)
        _ = execute("hr false")

        print("MAGPIE: Initialized successfully with data path: \(dataPath)")
        return true
    }

    func execute(_ command: String) -> String? {
        guard isInitialized, let ctx = magpieContext, let runSync = magpie_run_sync else { return nil }

        // Use withCString to guarantee the pointer is valid for the C call lifetime.
        // Do NOT free pointers returned by MAGPIE — they are internal static buffers.
        let result = command.withCString { cmdPtr -> Int32 in
            return runSync(ctx, cmdPtr)
        }
        guard result == 0 else {
            if let getError = magpie_get_and_clear_error {
                if let errorPtr = getError(ctx) {
                    let error = String(cString: errorPtr)
                    // DO NOT free(errorPtr) — pointer owned by MAGPIE
                    return error
                }
            }
            return nil
        }

        if let getOutput = magpie_get_last_command_output {
            if let outputPtr = getOutput(ctx) {
                let output = String(cString: outputPtr)
                // DO NOT free(outputPtr) — pointer owned by MAGPIE
                return output
            }
        }

        return nil
    }

    func getError() -> String? {
        guard isInitialized, let ctx = magpieContext, let getError = magpie_get_and_clear_error else { return nil }
        if let errorPtr = getError(ctx) {
            let error = String(cString: errorPtr)
            // DO NOT free(errorPtr) — pointer owned by MAGPIE
            return error
        }
        return nil
    }

    func startNewGame() -> String? {
        return execute("new")
    }

    func setRack(_ rack: String) -> String? {
        return execute("r \(rack)")
    }

    func generateMoves() -> [MoveParser.ParsedMove] {
        guard let output = execute("generate") else { return [] }
        return MoveParser.parseMoveList(output)
    }

    func simulateMoves(iterations: Int = 1000, threads: Int = 4) -> String? {
        return execute("sim -numplays 15 -threads \(threads) -iters \(iterations)")
    }

    func commitMove(index: Int) -> String? {
        return execute("c \(index)")
    }

    func loadCGP(_ cgp: String) -> String? {
        return execute("cgp \(cgp)")
    }

    func getAIMove(difficulty: Difficulty, forPlayer playerIndex: Int, gameState: GameState) -> Move? {
        guard isInitialized else { return nil }

        let cgp = CGPEncoder.encode(gameState: gameState)
        if let cgpError = loadCGP(cgp) {
            print("MAGPIE loadCGP error: \(cgpError)")
        }

        let rack = gameState.players[playerIndex].rackString()
        if let rackError = setRack(rack) {
            print("MAGPIE setRack error: \(rackError)")
        }

        let moves = generateMoves()
        print("MAGPIE generated \(moves.count) moves")
        guard !moves.isEmpty else { return nil }

        let selectedMove: MoveParser.ParsedMove
        switch difficulty {
        case .novice:
            let bottomRange = max(1, Int(Double(moves.count) * (1.0 - difficulty.moveSelectionPercentile)))
            let availableMoves = moves.suffix(from: bottomRange)
            if availableMoves.isEmpty {
                selectedMove = moves.last!
            } else {
                selectedMove = availableMoves.randomElement() ?? moves.last!
            }
        case .casual:
            if let topMove = moves.first {
                selectedMove = topMove
            } else {
                return nil
            }
        case .intermediate:
            if let topMove = moves.first {
                selectedMove = topMove
            } else {
                return nil
            }
        case .advanced:
            _ = simulateMoves(iterations: 100, threads: 2)
            let updatedMoves = generateMoves()
            selectedMove = updatedMoves.first ?? moves.first!
        case .expert:
            _ = simulateMoves(iterations: 2000, threads: 4)
            let updatedMoves = generateMoves()
            selectedMove = updatedMoves.first ?? moves.first!
        }

        return MoveParser.moveFromParsed(selectedMove, board: gameState.board, rack: gameState.players[playerIndex].rack)
    }

    private func loadSymbol<T>(_ handle: UnsafeMutableRawPointer, _ name: String) -> T? {
        guard let sym = dlsym(handle, name) else { return nil }
        return unsafeBitCast(sym, to: T.self)
    }
}