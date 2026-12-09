import Foundation

enum CopySide: String, CaseIterable, Codable {
    case left
    case right
}

enum Boundary: String, Codable {
    case split
    case merge
}

struct Snippet: Identifiable, Equatable {
    let lines: [Int]
    let text: String

    var id: Int { lines[0] }
}

struct SnippetDocument: Codable {
    var text = ""
    var side: CopySide = .right
    private(set) var boundaries: [Int: Boundary] = [:]

    var lines: [String] { Self.lines(in: text) }

    var snippets: [Snippet] {
        let lines = lines
        let trimmed = lines.map { $0.trimmingCharacters(in: .whitespaces) }
        var groups: [[Int]] = []
        var previous: Int?
        var inList = false

        for index in trimmed.indices where !trimmed[index].isEmpty {
            let line = trimmed[index]
            let isBullet = Self.isBullet(line)
            guard let previousIndex = previous else {
                groups.append([index])
                previous = index
                inList = isBullet
                continue
            }

            let adjacent = index == previousIndex + 1
            let listContinuation = adjacent && inList &&
                (isBullet || lines[index].first?.isWhitespace == true)
            let addressContinuation = adjacent && Self.isStreet(trimmed[previousIndex]) &&
                Self.isCity(line)
            let join: Bool

            switch boundaries[index] {
            case .merge: join = true
            case .split: join = false
            case nil: join = listContinuation || addressContinuation
            }

            if join {
                groups[groups.count - 1].append(index)
            } else {
                groups.append([index])
            }

            previous = index
            inList = isBullet || listContinuation
        }

        return groups.map { group in
            let range = group[0]...group[group.count - 1]
            let text = lines[range].joined(separator: "\n")
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return Snippet(lines: group, text: text)
        }
    }

    mutating func setBoundary(_ boundary: Boundary, before line: Int) {
        boundaries[line] = boundary
    }

    mutating func replaceText(with replacement: String) {
        guard replacement != text else { return }
        if !boundaries.isEmpty {
            let old = lines
            let new = Self.lines(in: replacement)
            let difference = new.difference(from: old)
            let removed = Set(difference.removals.map(\.offset))
            let inserted = Set(difference.insertions.map(\.offset))
            let oldUnchanged = old.indices.filter { !removed.contains($0) }
            let newUnchanged = new.indices.filter { !inserted.contains($0) }

            // Keep boundaries attached to unchanged lines and one-for-one edits.
            var oldStart = 0
            var newStart = 0
            var updated: [Int: Boundary] = [:]
            for (oldEnd, newEnd) in zip(oldUnchanged + [old.count], newUnchanged + [new.count]) {
                if oldEnd - oldStart == newEnd - newStart {
                    for offset in 0..<(oldEnd - oldStart) {
                        updated[newStart + offset] = boundaries[oldStart + offset]
                    }
                }
                if newEnd < new.count {
                    updated[newEnd] = boundaries[oldEnd]
                }
                oldStart = oldEnd + 1
                newStart = newEnd + 1
            }
            boundaries = updated
        }
        text = replacement
    }

    private static func lines(in text: String) -> [String] {
        text.replacingOccurrences(of: "\r\n", with: "\n")
            .components(separatedBy: .newlines)
    }

    private static func isBullet(_ line: String) -> Bool {
        line.range(of: #"^(?:[•◦▪‣]|[-*–—]\s|\d{1,2}[.)]\s)"#, options: .regularExpression) != nil
    }

    private static func isStreet(_ line: String) -> Bool {
        line.range(
            of: #"^\d+[A-Za-z]?\s+.+\b(?:street|st|avenue|ave|road|rd|boulevard|blvd|drive|dr|lane|ln|court|ct|way|place|pl|terrace|ter|parkway|pkwy)\b"#,
            options: [.regularExpression, .caseInsensitive]
        ) != nil
    }

    private static func isCity(_ line: String) -> Bool {
        line.range(
            of: #"^\p{L}[\p{L}\p{M} .'’\-]{0,37}(?:,\s*[\p{L}\p{M} .'’\-]{1,25})?(?:\s+\d{5}(?:-\d{4})?)?$"#,
            options: .regularExpression
        ) != nil
    }
}

private extension CollectionDifference.Change {
    var offset: Int {
        switch self {
        case let .insert(offset, _, _), let .remove(offset, _, _): offset
        }
    }
}
