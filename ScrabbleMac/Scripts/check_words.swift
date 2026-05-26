import Foundation

let path = "/Volumes/SKEPTA/Swift UI Scrabble Game/ScrabbleMac/ScrabbleMac/Data/CSW21_words.txt"
let text = try! String(contentsOfFile: path, encoding: .utf8)
let wordSet = Set(text.components(separatedBy: .newlines).map { 
    $0.uppercased().trimmingCharacters(in: .whitespacesAndNewlines) 
}.filter { !$0.isEmpty && $0.allSatisfy { $0.isLetter } })

print("Total words: \(wordSet.count)")
let testWords = ["GAKS", "GOONIE", "GOONIES", "AREDD", "ZOBU", "DITA", "UG", "ASK", "CASK", "FORME", "NAEVI", "SH", "TI", "LAC", "EL", "DAN", "ANE", "IXIA", "GI", "OX", "NA", "OUD", "IRE", "DI", "ER", "NE", "TAG", "DIT", "ERA", "NEG", "YEN", "ON", "AMI", "BE", "PIER", "RAMI", "AWRY", "HI", "PI", "WE", "JO", "OU"]
for word in testWords {
    print("\(word): \(wordSet.contains(word) ? "YES" : "NO")")
}
