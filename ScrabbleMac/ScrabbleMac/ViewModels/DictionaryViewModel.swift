import Foundation
import Combine

class DictionaryViewModel: ObservableObject {
    @Published var searchText: String = ""
    @Published var searchResults: [String] = []
    @Published var isSearching: Bool = false
    @Published var selectedWord: String?
    @Published var isValid: Bool?

    private let wordValidator: WordValidator

    init(wordValidator: WordValidator? = nil) {
        self.wordValidator = wordValidator ?? WordValidator()
        if !self.wordValidator.loaded {
            try? self.wordValidator.loadWordsSynchronously()
        }
    }

    func search() {
        guard !searchText.isEmpty else {
            searchResults = []
            isValid = nil
            return
        }

        isSearching = true
        let query = searchText.uppercased()

        isValid = wordValidator.isValidWord(query)

        if query.count >= 2 {
            searchResults = wordValidator.wordsMatching(prefix: query).prefix(50).map { $0 }
        } else {
            searchResults = []
        }

        isSearching = false
    }

    func checkWord(_ word: String) -> Bool {
        return wordValidator.isValidWord(word)
    }
}