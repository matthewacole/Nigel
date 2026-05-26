import Foundation

class DebugLogger {
    static let shared = DebugLogger()

    private var entries: [DebugEntry] = []
    private let queue = DispatchQueue(label: "ai.nigel.debuglogger", qos: .utility)

    struct DebugEntry {
        let timestamp: String
        let turnNumber: Int
        let playerName: String
        let category: String
        let message: String
        let data: [String: Any]?

        init(timestamp: String = ISO8601DateFormatter().string(from: Date()), turnNumber: Int, playerName: String, category: String, message: String, data: [String: Any]? = nil) {
            self.timestamp = timestamp
            self.turnNumber = turnNumber
            self.playerName = playerName
            self.category = category
            self.message = message
            self.data = data
        }
    }

    func log(turnNumber: Int, playerName: String, category: String, message: String, data: [String: Any]? = nil) {
        let entry = DebugEntry(turnNumber: turnNumber, playerName: playerName, category: category, message: message, data: data)
        queue.async {
            self.entries.append(entry)
        }
    }

    func clear() {
        queue.async {
            self.entries.removeAll()
        }
    }

    func getEntries() -> [DebugEntry] {
        queue.sync { Array(entries) }
    }

    func exportJSON() -> String {
        let logs = queue.sync { Array(entries) }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]

        var jsonEntries: [[String: Any]] = []
        for log in logs {
            var entry: [String: Any] = [
                "timestamp": log.timestamp,
                "turn": log.turnNumber,
                "player": log.playerName,
                "category": log.category,
                "message": log.message
            ]
            if let data = log.data {
                let sortedData = data.sorted { $0.key < $1.key }
                for (key, value) in sortedData {
                    entry[key] = value
                }
            }
            jsonEntries.append(entry)
        }

        let jsonObject: [String: Any] = [
            "nigel_version": "1.0",
            "log_entries": jsonEntries
        ]

        do {
            let jsonData = try JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys])
            return String(data: jsonData, encoding: .utf8) ?? "{}"
        } catch {
            return "{\"error\": \"\(error.localizedDescription)\"}"
        }
    }

    func generateHTML() -> String {
        let logs = queue.sync { Array(entries) }
        guard !logs.isEmpty else { return "" }

        var rows = ""
        for log in logs {
            let categoryColor: String
            switch log.category {
            case "SERVER": categoryColor = "#34C759"
            case "VALIDATE": categoryColor = "#59ABE6"
            case "AI": categoryColor = "#875EF7"
            case "PLAY": categoryColor = "#34C759"
            case "RECALL": categoryColor = "#FF9500"
            case "EXCHANGE": categoryColor = "#59ABE6"
            case "PASS": categoryColor = "#8E8E93"
            case "FORFEIT": categoryColor = "#FF3B30"
            case "PLACE": categoryColor = "#59ABE6"
            case "REMOVE": categoryColor = "#FF9500"
            case "COMMIT": categoryColor = "#34C759"
            case "DRAW": categoryColor = "#875EF7"
            case "ERROR": categoryColor = "#FF3B30"
            case "STATE": categoryColor = "#FF9500"
            case "BINGO": categoryColor = "#FF2D55"
            default: categoryColor = "#86868B"
            }
            let escapedMessage = log.message
                .replacingOccurrences(of: "&", with: "&amp;")
                .replacingOccurrences(of: "<", with: "&lt;")
                .replacingOccurrences(of: ">", with: "&gt;")
                .replacingOccurrences(of: "\"", with: "&quot;")
            rows += """
            <tr class="border-b border-[#D1D1D6]/20 dark:border-[#4D4D52]/20 hover:bg-[#E8E8ED]/20 dark:hover:bg-[#2E2E33]/20">
                <td class="py-2 px-3 text-xs font-mono text-[#86868B] dark:text-[#98989D] whitespace-nowrap">\(log.timestamp)</td>
                <td class="py-2 px-3 text-xs font-bold text-[#1D1D1F] dark:text-[#F5F5F7] whitespace-nowrap">T\(log.turnNumber)</td>
                <td class="py-2 px-3 text-xs font-semibold whitespace-nowrap">\(log.playerName)</td>
                <td class="py-2 px-3 text-xs whitespace-nowrap"><span class="px-1.5 py-0.5 rounded font-bold" style="background:\(categoryColor)15;color:\(categoryColor)">\(log.category)</span></td>
                <td class="py-2 px-3 text-xs font-mono text-[#1D1D1F] dark:text-[#F5F5F7] break-all">\(escapedMessage)</td>
            </tr>
            """
        }

        return """
        <!-- PROGRAM LOG -->
        <section class="py-12 bg-[#F5F5F7]/50 dark:bg-[#1C1C1F]/50">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <details class="group">
                    <summary class="flex items-center justify-between cursor-pointer list-none">
                        <h2 class="text-lg font-bold text-[#1D1D1F] dark:text-[#F5F5F7]">📋 Program Log (\(logs.count) entries)</h2>
                        <span class="text-xs font-semibold text-[#875EF7] dark:text-[#A685FF] bg-[#875EF7]/10 px-2 py-1 rounded-full group-open:hidden">Click to expand</span>
                        <span class="text-xs font-semibold text-[#875EF7] dark:text-[#A685FF] bg-[#875EF7]/10 px-2 py-1 rounded-full hidden group-open:inline">Collapse</span>
                    </summary>
                    <div class="mt-4 glass-card rounded-2xl overflow-hidden">
                        <div class="overflow-x-auto max-h-[600px] overflow-y-auto">
                            <table class="w-full text-left">
                                <thead class="sticky top-0 bg-[#F5F5F7] dark:bg-[#1C1C1F] z-10">
                                    <tr class="text-xs font-semibold uppercase tracking-wider text-[#86868B] dark:text-[#98989D] border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30">
                                        <th class="py-2 px-3">Time</th>
                                        <th class="py-2 px-3">Turn</th>
                                        <th class="py-2 px-3">Player</th>
                                        <th class="py-2 px-3">Category</th>
                                        <th class="py-2 px-3">Details</th>
                                    </tr>
                                </thead>
                                <tbody>
                                    \(rows)
                                </tbody>
                            </table>
                        </div>
                    </div>
                    <details class="mt-4 group/inner">
                        <summary class="flex items-center justify-between cursor-pointer list-none">
                            <span class="text-xs font-semibold text-[#86868B] dark:text-[#98989D]">Show Raw JSON (for debugging)</span>
                            <span class="text-xs text-[#86868B] dark:text-[#98989D] group-open/inner:hidden">+</span>
                            <span class="text-xs text-[#86868B] dark:text-[#98989D] hidden group-open/inner:inline">-</span>
                        </summary>
                        <pre class="mt-2 p-4 bg-[#1C1C1F] text-[#F5F5F7] text-xs font-mono rounded-xl overflow-x-auto max-h-[400px] overflow-y-auto"><code id="nigel-log">\(exportJSON().htmlEscaped)</code></pre>
                    </details>
                </details>
            </div>
        </section>
        """
    }
}

private extension String {
    var htmlEscaped: String {
        self.replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }
}