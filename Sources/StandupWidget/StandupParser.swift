import Foundation

struct StandupDay {
    let dateString: String
    let repos: [String]
    let done: [BulletItem]
    let inProgress: [BulletItem]
    let summaryEN: String
    let summaryTR: String
}

struct BulletItem {
    let text: String
    let hashes: [String]
}

enum StandupParser {
    static func parse(_ content: String) -> StandupDay? {
        let lines = content.components(separatedBy: "\n")

        // Parse frontmatter
        var dateString = ""
        var repos: [String] = []
        var inFrontmatter = false
        var bodyStartIndex = 0

        for (i, line) in lines.enumerated() {
            if line.trimmingCharacters(in: .whitespaces) == "---" {
                if !inFrontmatter {
                    inFrontmatter = true
                    continue
                } else {
                    bodyStartIndex = i + 1
                    break
                }
            }
            if inFrontmatter {
                if line.hasPrefix("date:") {
                    dateString = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
                } else if line.hasPrefix("repos:") {
                    let raw = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
                    let stripped = raw.trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
                    repos = stripped.components(separatedBy: ",").map {
                        $0.trimmingCharacters(in: .whitespaces)
                    }
                }
            }
        }

        guard !dateString.isEmpty else { return nil }

        // Parse body sections
        enum Section { case none, done, inProgress }
        var section: Section = .none
        var done: [BulletItem] = []
        var inProgressItems: [BulletItem] = []
        var summaryEN = ""
        var summaryTR = ""

        var currentText: String?
        var currentHashes: [String] = []

        func flushBullet() {
            if let text = currentText {
                let item = BulletItem(text: text, hashes: currentHashes)
                switch section {
                case .done: done.append(item)
                case .inProgress: inProgressItems.append(item)
                case .none: break
                }
            }
            currentText = nil
            currentHashes = []
        }

        let bodyLines = lines.dropFirst(bodyStartIndex)
        for line in bodyLines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed == "## Done" {
                flushBullet()
                section = .done
                continue
            }
            if trimmed == "## In Progress" {
                flushBullet()
                section = .inProgress
                continue
            }
            if trimmed.hasPrefix("**EN:**") {
                flushBullet()
                section = .none
                summaryEN = trimmed.dropFirst(7).trimmingCharacters(in: .whitespaces)
                continue
            }
            if trimmed.hasPrefix("**TR:**") {
                summaryTR = trimmed.dropFirst(6).trimmingCharacters(in: .whitespaces)
                continue
            }

            // Bullet start
            if trimmed.hasPrefix("- ") && (section == .done || section == .inProgress) {
                flushBullet()
                currentText = String(trimmed.dropFirst(2))
                continue
            }

            // Hash line: indented, contains backtick-wrapped tokens
            if line.hasPrefix("  ") && trimmed.contains("`") && currentText != nil {
                let hashes = extractHashes(trimmed)
                if !hashes.isEmpty {
                    currentHashes.append(contentsOf: hashes)
                    continue
                }
            }
        }
        flushBullet()

        return StandupDay(
            dateString: dateString,
            repos: repos,
            done: done,
            inProgress: inProgressItems,
            summaryEN: summaryEN,
            summaryTR: summaryTR
        )
    }

    private static func extractHashes(_ line: String) -> [String] {
        var hashes: [String] = []
        var inBacktick = false
        var current = ""
        for ch in line {
            if ch == "`" {
                if inBacktick {
                    let trimmed = current.trimmingCharacters(in: .whitespaces)
                    if !trimmed.isEmpty {
                        hashes.append(trimmed)
                    }
                    current = ""
                }
                inBacktick.toggle()
            } else if inBacktick {
                current.append(ch)
            }
        }
        return hashes
    }
}
