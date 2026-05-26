import Foundation

struct GameReportGenerator {
    static func generateReport(gameState: GameState, gameEndReason: String, turnAnalyses: [Int: [AnalyzedMove]] = [:]) -> String {
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .short
        let dateStr = dateFormatter.string(from: Date())

        let players = gameState.players
        let sortedPlayers = players.sorted { $0.score > $1.score }
        let totalTurns = gameState.moveHistory.count
        let snapshots = gameState.boardSnapshots

        // Player cards
        var playerCardsHTML = ""
        for (idx, p) in sortedPlayers.enumerated() {
            let medal = idx == 0 ? "🥇" : idx == 1 ? "🥈" : idx == 2 ? "🥉" : ""
            playerCardsHTML += """
            <div class="glass-card rounded-2xl p-5 reveal">
                <div class="flex items-center justify-between mb-2">
                    <h3 class="text-lg font-bold">\(medal) \(p.name)</h3>
                    <span class="text-xs font-semibold uppercase tracking-wider px-2.5 py-1 rounded-full bg-[#875EF7]/10 text-[#875EF7]">\(p.difficulty?.displayName ?? "Human")</span>
                </div>
                <div class="text-3xl font-bold gradient-text">\(p.score)</div>
                <div class="text-sm text-[#86868B] mt-1">points</div>
                <div class="mt-2 text-xs text-[#86868B]">Rack: \(p.rack.map { String($0.letter) }.joined())</div>
            </div>
            """
        }

        // Board snapshot JSON
        var boardSnapshotsJSON = "[]"
        if !snapshots.isEmpty {
            let boardArray = snapshots.map { board in
                board.map { row in
                    row.map { sq -> [String: Any] in
                        var d: [String: Any] = ["bonus": sq.bonus.rawValue]
                        if let t = sq.tile { d["letter"] = String(t.letter); d["score"] = t.score }
                        return d
                    }
                }
            }
            if let data = try? JSONSerialization.data(withJSONObject: boardArray, options: [.withoutEscapingSlashes]),
               let str = String(data: data, encoding: .utf8) {
                boardSnapshotsJSON = str
            }
        }

        // Turn data JSON
        var turnDataArray: [[String: Any]] = []
        var playCount = 0; var exchangeCount = 0; var passCount = 0
        var bingos = 0; var highestScore = 0; var highestWord = "—"; var totalScore = 0

        for (_, record) in gameState.moveHistory.enumerated() {
            let pName = record.playerIndex < players.count ? players[record.playerIndex].name : "?"
            let isHuman = record.playerIndex < players.count ? players[record.playerIndex].isHuman : false
            var action = "pass"; var word = ""; var score = 0
            switch record.action {
            case .play(let w, let s):
                action = "play"; word = w; score = s; playCount += 1; totalScore += s
                if s > highestScore { highestScore = s; highestWord = w }
                if w.split(separator: ",").count >= 7 || w.count >= 7 { bingos += 1 }
            case .exchange(let c):
                action = "exchange"; word = "\(c) tiles"; exchangeCount += 1
            case .pass:
                passCount += 1
            }
            turnDataArray.append(["turn": record.turnNumber, "player": pName, "isHuman": isHuman, "action": action, "word": word, "score": score])
        }
        let turnDataJSON = (try? String(data: JSONSerialization.data(withJSONObject: turnDataArray, options: []), encoding: .utf8)) ?? "[]"

        // Turn log HTML
        var turnLogHTML = ""
        for (idx, td) in turnDataArray.enumerated() {
            let a = td["action"] as! String
            let color = a == "play" ? "#34C759" : (a == "exchange" ? "#FF9500" : "#8E8E93")
            let label = a.uppercased()
            let word = td["word"] as! String
            let scoreStr = a == "play" ? "+\(td["score"] as! Int)" : "—"
            turnLogHTML += """
            <div class="turn-row" data-idx="\(idx)" onclick="selectTurn(\(idx))">
                <div class="turn-bar" style="background:\(color)"></div>
                <div class="turn-num">T\(td["turn"] as! Int)</div>
                <div class="turn-player">\(td["player"] as! String)</div>
                <div class="turn-action"><span style="background:\(color)20;color:\(color)">\(label)</span></div>
                <div class="turn-word">\(word)</div>
                <div class="turn-score gradient-text">\(scoreStr)</div>
            </div>
            """
        }

        // Analysis data JSON
        var analysisJSON = "{}"
        if !turnAnalyses.isEmpty {
            var anMap: [String: [[String: Any]]] = [:]
            for (turn, moves) in turnAnalyses {
                anMap["\(turn)"] = moves.map { ["word": $0.word, "score": $0.score] }
            }
            if let d = try? JSONSerialization.data(withJSONObject: anMap, options: []),
               let s = String(data: d, encoding: .utf8) { analysisJSON = s }
        }

        // Stats HTML
        let statsHTML = """
        <div class="stat-grid">
            <div class="stat-card"><div class="stat-num gradient-text">\(totalTurns)</div><div class="stat-label">Turns</div></div>
            <div class="stat-card"><div class="stat-num gradient-text">\(playCount)</div><div class="stat-label">Plays</div></div>
            <div class="stat-card"><div class="stat-num gradient-text">\(exchangeCount)</div><div class="stat-label">Exchanges</div></div>
            <div class="stat-card"><div class="stat-num gradient-text">\(passCount)</div><div class="stat-label">Passes</div></div>
            <div class="stat-card"><div class="stat-num gradient-text">\(totalScore)</div><div class="stat-label">Points</div></div>
            <div class="stat-card"><div class="stat-num gradient-text">\(bingos)</div><div class="stat-label">Bingos</div></div>
            <div class="stat-card"><div class="stat-num gradient-text">\(highestScore)</div><div class="stat-label">Best Play</div></div>
            <div class="stat-card"><div class="stat-word gradient-text">\(highestWord)</div><div class="stat-label">Highest Word</div></div>
        </div>
        """

        return """
        <!DOCTYPE html>
        <html lang="en" class="dark">
        <head>
            <meta charset="UTF-8" />
            <meta name="viewport" content="width=device-width, initial-scale=1.0" />
            <title>Nigel — Game Report</title>
            <script src="https://cdn.tailwindcss.com"></script>
            <script>
                tailwind.config = { darkMode: 'class', theme: { extend: { fontFamily: { display: ['-apple-system','BlinkMacSystemFont','"SF Pro Display"','"SF Pro Text"','system-ui','sans-serif'] } } } }
            </script>
            <style>
                :root {
                    --board-bg: #F5F5F7; --square-bg: #E8E8ED; --square-border: #D1D1D6;
                    --tile-bg: #FFFFF7; --tile-text: #26262B; --tile-shadow: rgba(0,0,0,0.12);
                    --tw: #D94747; --dw: #E68C8C; --tl: #59ABE6; --dl: #B3D4F2; --star: #875EF7;
                }
                .dark {
                    --board-bg: #1C1C1F; --square-bg: #2E2E33; --square-border: #4D4D52;
                    --tile-bg: #38383D; --tile-text: #F2F2F7; --tile-shadow: rgba(0,0,0,0.35);
                    --tw: #A63838; --dw: #8C4D4D; --tl: #4080B3; --dl: #598099; --star: #A685FF;
                }
                body { font-family: -apple-system, BlinkMacSystemFont, 'SF Pro Display', 'SF Pro Text', system-ui, sans-serif; margin: 0; padding: 0; background: var(--board-bg); color: #1D1D1F; }
                .dark body { color: #F5F5F7; }
                .gradient-text { background: linear-gradient(135deg, #875EF7, #59ABFA); -webkit-background-clip: text; -webkit-text-fill-color: transparent; background-clip: text; }
                .glass-card { background: rgba(255,255,255,0.7); backdrop-filter: blur(16px); border: 1px solid rgba(255,255,255,0.3); }
                .dark .glass-card { background: rgba(44,44,46,0.7); border: 1px solid rgba(255,255,255,0.06); }
                .board-container { display: grid; grid-template-columns: repeat(15, 1fr); gap: 1.5px; background: var(--square-border); padding: 1.5px; border-radius: 6px; max-width: 620px; width: 100%; box-shadow: 0 8px 32px rgba(0,0,0,0.08); }
                .dark .board-container { box-shadow: 0 8px 32px rgba(0,0,0,0.25); }
                .board-cell { display: flex; align-items: center; justify-content: center; font-size: 7px; font-weight: 700; text-transform: uppercase; position: relative; aspect-ratio: 1; user-select: none; min-height: 0; }
                .board-cell[data-bonus="normal"] { background: var(--square-bg); }
                .board-cell[data-bonus="tw"] { background: var(--tw); color: #fff; }
                .board-cell[data-bonus="dw"] { background: var(--dw); color: #fff; }
                .board-cell[data-bonus="tl"] { background: var(--tl); color: #fff; }
                .board-cell[data-bonus="dl"] { background: var(--dl); color: #26262B; }
                .board-cell[data-bonus="star"] { background: var(--star); color: #fff; }
                .tile-piece { position: absolute; inset: 1px; display: flex; align-items: center; justify-content: center; border-radius: 4px; background: var(--tile-bg); color: var(--tile-text); box-shadow: 0 1px 3px var(--tile-shadow); z-index: 2; }
                .tile-letter { font-size: clamp(10px, 2.2vw, 20px); font-weight: 700; }
                .tile-score { position: absolute; bottom: 1px; right: 2px; font-size: clamp(5px, 0.9vw, 8px); font-weight: 600; opacity: 0.7; }
                .turn-log-container { max-height: 480px; overflow-y: auto; border-radius: 8px; background: var(--board-bg); }
                .dark .turn-log-container { background: #1C1C1F; }
                .turn-row { display: flex; align-items: center; gap: 8px; padding: 6px 10px; cursor: pointer; transition: background 0.15s; font-size: 12px; border-bottom: 1px solid var(--square-border); }
                .turn-row:hover { background: rgba(135,94,247,0.08); }
                .turn-row.active { background: rgba(135,94,247,0.15); box-shadow: inset 3px 0 0 #875EF7; }
                .turn-bar { width: 3px; min-width: 3px; height: 28px; border-radius: 2px; }
                .turn-num { width: 28px; min-width: 28px; font-weight: 700; color: #86868B; }
                .turn-player { width: 80px; min-width: 80px; font-weight: 600; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
                .turn-action span { font-size: 10px; font-weight: 700; padding: 2px 6px; border-radius: 4px; }
                .turn-word { flex: 1; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
                .turn-score { width: 40px; min-width: 40px; text-align: right; font-weight: 700; }
                .stat-grid { display: grid; grid-template-columns: repeat(4, 1fr); gap: 6px; }
                .stat-card { background: var(--board-bg); border-radius: 8px; padding: 10px; text-align: center; }
                .dark .stat-card { background: #2E2E33; }
                .stat-num { font-size: 20px; font-weight: 800; }
                .stat-word { font-size: 13px; font-weight: 700; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
                .stat-label { font-size: 10px; color: #86868B; margin-top: 2px; }
                .effect-bar { height: 6px; border-radius: 3px; transition: width 0.3s; }
                .reveal { opacity: 0; transform: translateY(16px); transition: opacity 0.5s, transform 0.5s; }
                .reveal.visible { opacity: 1; transform: translateY(0); }
                .nav-btn { font-size: 11px; font-weight: 600; padding: 4px 12px; border-radius: 6px; cursor: pointer; transition: background 0.15s; background: var(--square-bg); color: #86868B; border: none; }
                .nav-btn:hover { background: #875EF7; color: #fff; }
                .dark .nav-btn { background: #2E2E33; color: #98989D; }
                .dark .nav-btn:hover { background: #875EF7; color: #fff; }
                #boardView { display: flex; flex-direction: column; align-items: center; }
                .board-header { display: flex; align-items: center; justify-content: space-between; width: 100%; max-width: 620px; margin-bottom: 8px; }
                .analysis-popup { display: none; margin-top: 12px; background: var(--tile-bg); border-radius: 12px; padding: 16px; box-shadow: 0 8px 32px rgba(0,0,0,0.12); border: 1px solid var(--square-border); width: 100%; max-width: 620px; animation: slideUp 0.25s ease-out; position: relative; }
                .analysis-popup.show { display: block; }
                .dark .analysis-popup { background: #2E2E33; box-shadow: 0 8px 32px rgba(0,0,0,0.35); }
                .analysis-popup-header { display: flex; justify-content: space-between; align-items: center; margin-bottom: 10px; padding-bottom: 8px; border-bottom: 1px solid var(--square-border); }
                .analysis-close { cursor: pointer; font-size: 16px; opacity: 0.4; transition: opacity 0.15s; line-height: 1; padding: 2px 6px; border-radius: 4px; }
                .analysis-close:hover { opacity: 1; background: var(--square-bg); }
                .analysis-toggle { display: flex; align-items: center; gap: 10px; cursor: pointer; margin-top: 14px; margin-bottom: 8px; font-size: 13px; color: #86868B; user-select: none; }
                .analysis-toggle input { display: none; }
                .toggle-track { width: 40px; height: 22px; border-radius: 11px; background: var(--square-bg); position: relative; transition: background 0.2s; }
                .toggle-thumb { width: 18px; height: 18px; border-radius: 9px; background: #fff; position: absolute; top: 2px; left: 2px; transition: transform 0.2s; box-shadow: 0 1px 3px rgba(0,0,0,0.2); }
                .analysis-toggle input:checked + .toggle-track { background: #875EF7; }
                .analysis-toggle input:checked + .toggle-track .toggle-thumb { transform: translateX(18px); }
                .toggle-label { font-size: 13px; font-weight: 500; }
                @keyframes slideUp { from { opacity: 0; transform: translateY(12px); } to { opacity: 1; transform: translateY(0); } }
                @media (max-width: 768px) { .two-col { grid-template-columns: 1fr !important; } }
            </style>
        </head>
        <body>
            <nav class="glass-card border-b border-[#D1D1D6]/30 dark:border-[#4D4D52]/30">
                <div class="max-w-7xl mx-auto px-5 h-14 flex items-center justify-between">
                    <span class="text-[9px] font-semibold uppercase tracking-[0.15em] text-[#875EF7]">Game Report</span>
                    <span class="text-xs text-[#86868B]">\(dateStr)</span>
                </div>
            </nav>

            <section class="py-10 text-center reveal" id="hero">
                <h1 class="text-3xl sm:text-4xl font-bold tracking-tight mb-2">Game Report</h1>
                <p class="text-sm text-[#86868B]">\(totalTurns) turns · \(players.count) players · \(gameEndReason)</p>
            </section>

            <section class="px-5 max-w-7xl mx-auto mb-10">
                <h2 class="text-xl font-bold mb-5 reveal">Final Scores</h2>
                <div class="grid md:grid-cols-\(min(players.count, 4)) gap-4 reveal">\(playerCardsHTML)</div>
            </section>

            <section class="px-5 max-w-7xl mx-auto mb-10">
                <div class="two-col" style="display:grid;grid-template-columns:360px 1fr;gap:20px;align-items:start;">
                    <!-- LEFT: Turn Log + Analysis -->
                    <div>
                        <h2 class="text-lg font-bold mb-3">Turn Log</h2>
                        <div class="turn-log-container glass-card">\(turnLogHTML)</div>
                        <div class="flex gap-2 mt-3 flex-wrap">
                            <button class="nav-btn" onclick="jumpToFirst()">First Move</button>
                            <button class="nav-btn" onclick="prevTurn()">←</button>
                            <button class="nav-btn" onclick="nextTurn()">→</button>
                            <button class="nav-btn" onclick="jumpToLast()">Last Move</button>
                            <button class="nav-btn" onclick="toggleAnalysis()" id="analysisToggleBtn">🔍 Show Analysis</button>
                        </div>
                        
                        <!-- Analysis popup overlay -->
                        <div id="analysisPopup" class="analysis-popup" style="margin-top: 12px;">
                            <div class="analysis-popup-header">
                                <span class="text-sm font-bold">Play Analysis</span>
                                <span class="analysis-close" onclick="closeAnalysis()">✕</span>
                            </div>
                            <div id="analysisContent"></div>
                        </div>
                    </div>

                    <!-- RIGHT: Board + Stats -->
                    <div>
                        <div id="boardView">
                            <div class="board-header">
                                <span id="turnLabel" class="text-sm font-bold text-[#86868B]">Turn 1 of \(snapshots.count)</span>
                                <div class="flex gap-2">
                                    <button class="nav-btn" onclick="prevTurn()">← Prev</button>
                                    <button class="nav-btn" onclick="nextTurn()">Next →</button>
                                </div>
                            </div>
                            <div id="boardContainer" class="board-container"></div>
                        </div>

                        <h2 class="text-lg font-bold mt-8 mb-3 reveal">Statistics</h2>
                        <div class="reveal">\(statsHTML)</div>
                    </div>
                </div>
            </section>

            \(DebugLogger.shared.generateHTML())

            <footer class="border-t border-[#D1D1D6]/30 dark:border-[#4D4D52]/30 py-6 mt-10">
                <div class="max-w-7xl mx-auto px-5 text-center text-xs text-[#86868B]">Nigel Game Report &copy; 2026</div>
            </footer>

            <script>
            // Data
            var SNAPSHOTS = \(boardSnapshotsJSON);
            var TURNS = \(turnDataJSON);
            var ANALYSIS = \(analysisJSON);
            var analysisEnabled = false;
            var bonusLabels = {"tripleWord":"TW","doubleWord":"DW","tripleLetter":"TL","doubleLetter":"DL","center":"★","normal":""};
            var bonusClasses = {"tripleWord":"tw","doubleWord":"dw","tripleLetter":"tl","doubleLetter":"dl","center":"star","normal":"normal"};
            var currentIdx = 0;

            function buildBoard(idx) {
                var board = SNAPSHOTS[idx] || SNAPSHOTS[SNAPSHOTS.length-1] || [];
                var html = '';
                for (var r=0; r<15; r++) {
                    for (var c=0; c<15; c++) {
                        var sq = board[r] && board[r][c] || {};
                        var bonus = bonusClasses[sq.bonus] || 'normal';
                        var label = bonusLabels[sq.bonus] || '';
                        var tileHTML = '';
                        if (sq.letter) {
                            tileHTML = '<div class="tile-piece"><span class="tile-letter">'+sq.letter+'</span><span class="tile-score">'+sq.score+'</span></div>';
                        }
                        html += '<div class="board-cell" data-bonus="'+bonus+'">'+label+tileHTML+'</div>';
                    }
                }
                return html;
            }

            function renderAnalysis(idx) {
                if (!analysisEnabled) { closeAnalysis(); return; }
                var turnNum = TURNS[idx] && TURNS[idx].turn;
                var analysis = ANALYSIS[turnNum];
                var popup = document.getElementById('analysisPopup');
                var content = document.getElementById('analysisContent');
                if (!analysis || analysis.length === 0 || !TURNS[idx]) {
                    popup.classList.remove('show');
                    return;
                }

                var word = TURNS[idx].word || '-';
                var playerScore = TURNS[idx].score || 0;
                var playerName = TURNS[idx].player || 'Player';
                var isHuman = TURNS[idx].isHuman || false;
                var best = analysis[analysis.length-1];
                var bestScore = best ? best.score : 0;
                var rank = 1;
                for (var i=0; i<analysis.length; i++) { if (analysis[i].score >= playerScore) { rank = i+1; break; } }
                var pct = bestScore > 0 ? Math.min(100, Math.round((playerScore/bestScore)*100)) : 0;
                var barColor = pct >= 90 ? '#34C759' : (pct >= 50 ? '#FF9500' : '#FF3B30');
                var runner = analysis.length >= 2 ? analysis[analysis.length-2] : null;

                var html = '' +
                    '<div class="flex items-center justify-between mb-3">' +
                        '<div><span class="text-sm font-semibold">'+(isHuman ? 'Your play' : playerName)+'</span></div>' +
                        '<span class="px-2 py-0.5 rounded-full text-xs font-bold" style="background:'+barColor+'20;color:'+barColor+'">#'+rank+' of '+analysis.length+'</span>' +
                    '</div>' +
                    '<div class="flex items-center gap-4 mb-3">' +
                        '<div class="flex-1">' +
                            '<div class="flex justify-between text-xs text-[#86868B] mb-1"><span>Effectiveness</span><span>'+pct+'%</span></div>' +
                            '<div class="w-full h-2 rounded-full bg-[#E8E8ED] dark:bg-[#2E2E33] overflow-hidden"><div class="h-full rounded-full effect-bar" style="width:'+pct+'%;background:'+barColor+'"></div></div>' +
                        '</div>' +
                        '<div class="text-right"><div class="text-xl font-bold gradient-text">+'+playerScore+'</div><div class="text-xs text-[#86868B]">'+(isHuman ? 'your play' : playerName+"'s play")+'</div></div>' +
                    '</div>' +
                    '<div class="text-xs text-[#86868B] space-y-1 pt-3 border-t border-[#D1D1D6]/20 dark:border-[#4D4D52]/20">' +
                        '<div>'+(isHuman ? 'Your' : playerName+"'s")+' word: <strong>'+word+'</strong></div>' +
                        '<div>Best play: <strong>'+(best?best.word:'-')+'</strong> for <strong>'+(best?best.score:0)+'</strong> pts</div>' +
                        (runner ? '<div>2nd best: <strong>'+runner.word+'</strong> for <strong>'+runner.score+'</strong> pts</div>' : '') +
                    '</div>';
                content.innerHTML = html;
                popup.classList.add('show');
            }

            function closeAnalysis() {
                document.getElementById('analysisPopup').classList.remove('show');
            }

            function toggleAnalysis() {
                analysisEnabled = !analysisEnabled;
                var btn = document.getElementById('analysisToggleBtn');
                btn.textContent = analysisEnabled ? '✓ Analysis' : '🔍 Show Analysis';
                if (analysisEnabled) { renderAnalysis(currentIdx); }
                else { closeAnalysis(); }
            }

            function selectTurn(idx) {
                if (idx < 0 || idx >= SNAPSHOTS.length) return;
                currentIdx = idx;
                document.getElementById('boardContainer').innerHTML = buildBoard(idx);
                document.getElementById('turnLabel').textContent = 'Turn '+(idx+1)+' of '+SNAPSHOTS.length;
                document.querySelectorAll('.turn-row').forEach(function(el,i) { el.classList.toggle('active', i===idx); });
                renderAnalysis(idx);
                document.getElementById('hero').scrollIntoView({behavior:'smooth',block:'start'});
            }

            function jumpToFirst() { selectTurn(0); }
            function jumpToLast() { selectTurn(SNAPSHOTS.length-1); }
            function prevTurn() { selectTurn(currentIdx-1); }
            function nextTurn() { selectTurn(currentIdx+1); }

            // Init
            selectTurn(0);

            // Scroll reveal
            (function() {
                var observer = new IntersectionObserver(function(entries) {
                    entries.forEach(function(e) { if (e.isIntersecting) { e.target.classList.add('visible'); observer.unobserve(e.target); } });
                }, { threshold: 0.1 });
                document.querySelectorAll('.reveal').forEach(function(el) { observer.observe(el); });
            })();
            </script>
        </body>
        </html>
        """
    }

    static func saveReport(gameState: GameState, gameEndReason: String, turnAnalyses: [Int: [AnalyzedMove]] = [:]) -> URL? {
        let html = generateReport(gameState: gameState, gameEndReason: gameEndReason, turnAnalyses: turnAnalyses)
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd_HH-mm-ss"
        let timestamp = formatter.string(from: Date())

        let docsDir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let reportsDir = docsDir.appendingPathComponent("Nigel Reports", isDirectory: true)

        do {
            try FileManager.default.createDirectory(at: reportsDir, withIntermediateDirectories: true)
            let fileURL = reportsDir.appendingPathComponent("Nigel_Game_\(timestamp).html")
            try html.write(to: fileURL, atomically: true, encoding: .utf8)
            print("Game report saved to: \(fileURL.path)")
            return fileURL
        } catch {
            print("Failed to save game report: \(error)")
            return nil
        }
    }
}
