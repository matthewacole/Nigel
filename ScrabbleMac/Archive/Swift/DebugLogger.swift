import Foundation

/// Collects detailed MAGPIE pipeline logs for troubleshooting AI issues.
/// Entries are appended during gameplay and included in the HTML game report.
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
    }
    
    func log(turnNumber: Int, playerName: String, category: String, message: String) {
        let timestamp = ISO8601DateFormatter().string(from: Date())
        let entry = DebugEntry(timestamp: timestamp, turnNumber: turnNumber, playerName: playerName, category: category, message: message)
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
    
    func generateHTML() -> String {
        let logs = queue.sync { Array(entries) }
        guard !logs.isEmpty else { return "" }
        
        var rows = ""
        for log in logs {
            let categoryColor: String
            switch log.category {
            case "CGP": categoryColor = "#59ABE6"
            case "MAGPIE": categoryColor = "#875EF7"
            case "PARSE": categoryColor = "#34C759"
            case "VALIDATE": categoryColor = "#FF9500"
            case "ERROR": categoryColor = "#FF3B30"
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
        <!-- DEBUG LOG -->
        <section class="py-12 bg-[#FF3B30]/5 dark:bg-[#FF3B30]/10">
            <div class="max-w-7xl mx-auto px-5 sm:px-8">
                <details class="group">
                    <summary class="flex items-center justify-between cursor-pointer list-none">
                        <h2 class="text-lg font-bold text-[#FF3B30]">🐞 AI Debug Log (Developer Only)</h2>
                        <span class="text-xs font-semibold text-[#FF3B30] bg-[#FF3B30]/10 px-2 py-1 rounded-full group-open:hidden">Click to expand \(logs.count) entries</span>
                        <span class="text-xs font-semibold text-[#FF3B30] bg-[#FF3B30]/10 px-2 py-1 rounded-full hidden group-open:inline">Expanded</span>
                    </summary>
                    <div class="mt-4 glass-card rounded-2xl overflow-hidden">
                        <div class="overflow-x-auto max-h-[600px] overflow-y-auto">
                            <table class="w-full text-left">
                                <thead class="sticky top-0 bg-[#F5F5F7] dark:bg-[#1C1C1F] z-10">
                                    <tr class="text-xs font-semibold uppercase tracking-wider text-[#86868B] dark:text-[#98989D] border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30">
                                        <th class="py-2 px-3">Timestamp</th>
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
                    <p class="text-xs text-[#86868B] dark:text-[#98989D] mt-3 italic">This section is hidden by default and contains internal MAGPIE pipeline logs for troubleshooting AI move generation issues.</p>
                </details>
            </div>
        </section>
        """
    }
}
