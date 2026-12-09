import Foundation

@main
struct GroupingTests {
    static func main() throws {
        let example = """
        42 Example Ave
        Sampleville


        https://example.com/profile


        Sample Company
        Project Coordinator
        Jan 10 2022 - Mar 15 2023
        Example City, Sample Region

        • Maintained the data pipeline
        • Built an internal API
        """
        let expected = [
            "42 Example Ave\nSampleville",
            "https://example.com/profile",
            "Sample Company",
            "Project Coordinator",
            "Jan 10 2022 - Mar 15 2023",
            "Example City, Sample Region",
            "• Maintained the data pipeline\n• Built an internal API",
        ]

        var document = SnippetDocument()
        expect(document, [])
        document.replaceText(with: example)
        expect(document, expected)

        document.setBoundary(.split, before: 1)
        let split = ["42 Example Ave", "Sampleville"] + expected.dropFirst()
        expect(document, split)

        document.replaceText(with: "Name\n\n" + example)
        expect(document, ["Name"] + split)
        document.replaceText(with: document.text.replacingOccurrences(of: "Sampleville", with: "Sampleville, SR"))
        expect(document, ["Name", "42 Example Ave", "Sampleville, SR"] + expected.dropFirst())
        document.setBoundary(.merge, before: 3)
        expect(document, ["Name", "42 Example Ave\nSampleville, SR"] + expected.dropFirst())

        document.side = .left
        let data = try JSONEncoder().encode(document)
        let restored = try JSONDecoder().decode(SnippetDocument.self, from: data)
        precondition(restored.side == .left)
        precondition(restored.snippets == document.snippets)

        document = SnippetDocument()
        document.replaceText(with: "A\r\n  \r\nB\r\n\r\n  - First\r\n    continues\r\n  - Second\r\nC")
        expect(document, ["A", "B", "- First\n    continues\n  - Second", "C"])
        document.setBoundary(.merge, before: 2)
        expect(document, ["A\n  \nB", "- First\n    continues\n  - Second", "C"])
        document.setBoundary(.split, before: 6)
        expect(document, ["A\n  \nB", "- First\n    continues", "- Second", "C"])
        document.replaceText(with: "")
        expect(document, [])
        precondition(document.boundaries.isEmpty)

        print("Grouping, split/merge, edits, and persistence passed.")
    }

    static func expect(_ document: SnippetDocument, _ text: [String]) {
        precondition(document.snippets.map(\.text) == text, "Unexpected snippets: \(document.snippets)")
    }
}
