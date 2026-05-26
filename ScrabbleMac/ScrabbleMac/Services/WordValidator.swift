import Foundation

class WordValidator {
    private var wordSet: Set<String> = []
    private var isLoaded = false

    var wordCount: Int { wordSet.count }
    var loaded: Bool { isLoaded }

    func loadWordsSynchronously(from filename: String = "CSW21_words") throws {
        let possibleURLs: [URL] = [
            URL(fileURLWithPath: Bundle.main.resourcePath ?? "").appendingPathComponent("Data/\(filename).txt"),
            URL(fileURLWithPath: Bundle.main.resourcePath ?? "").appendingPathComponent("\(filename).txt"),
            URL(fileURLWithPath: Bundle.main.bundlePath).appendingPathComponent("Contents/Resources/Data/\(filename).txt"),
            URL(fileURLWithPath: Bundle.main.bundlePath).appendingPathComponent("Contents/Resources/\(filename).txt"),
        ]

        var url: URL?
        for possibleURL in possibleURLs {
            if FileManager.default.fileExists(atPath: possibleURL.path) {
                url = possibleURL
                break
            }
        }

        if url == nil, let bundleURL = Bundle.main.url(forResource: filename, withExtension: "txt") {
            url = bundleURL
        }

        guard let fileURL = url else {
            throw WordValidatorError.fileNotFound
        }

        let text = try String(contentsOf: fileURL, encoding: .utf8)
        wordSet = Set(
            text.components(separatedBy: .newlines)
                .map { $0.uppercased().trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && $0.allSatisfy { $0.isLetter } }
        )
        isLoaded = true
    }

    func loadWords(from filename: String = "CSW21_words") async throws {
        try loadWordsSynchronously(from: filename)
    }

    func loadWords(from strings: [String]) {
        wordSet = Set(strings.map { $0.uppercased() })
        isLoaded = true
    }

    func isValidWord(_ word: String) -> Bool {
        guard isLoaded else { return true }
        return wordSet.contains(word.uppercased())
    }

    func validateWords(_ words: [String]) -> (valid: Bool, invalidWords: [String]) {
        guard isLoaded else { return (true, []) }
        let invalid = words.filter { !isValidWord($0) }
        return (invalid.isEmpty, invalid)
    }

    func wordsMatching(prefix: String) -> [String] {
        guard isLoaded else { return [] }
        let upperPrefix = prefix.uppercased()
        return wordSet.filter { $0.hasPrefix(upperPrefix) }.sorted()
    }

    enum WordValidatorError: Error, LocalizedError {
        case fileNotFound
        case loadFailed(String)

        var errorDescription: String? {
            switch self {
            case .fileNotFound: return "Dictionary file not found in app bundle"
            case .loadFailed(let reason): return "Failed to load dictionary: \(reason)"
            }
        }
    }
}