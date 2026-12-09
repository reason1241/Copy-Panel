import AppKit
import SwiftUI

@main
struct CopyPanelApp: App {
    var body: some Scene {
        Window("Copy Panel", id: "main") {
            ContentView()
                .frame(minWidth: 610, minHeight: 350)
        }
        .defaultSize(width: 900, height: 610)
    }
}

private struct ContentView: View {
    @AppStorage("snippetDocument") private var savedDocument = Data()
    @State private var copied: Snippet?
    @State private var clipboardFailed = false
    @State private var feedbackTask: Task<Void, Never>?
    @FocusState private var editorFocused: Bool

    private var document: SnippetDocument {
        (try? JSONDecoder().decode(SnippetDocument.self, from: savedDocument)) ?? SnippetDocument()
    }

    var body: some View {
        let document = document
        GeometryReader { geometry in
            let copyWidth = min(400, max(254, geometry.size.width * 0.43))
            HStack(spacing: 0) {
                if document.side == .left {
                    copyPanel(document)
                        .frame(width: copyWidth)
                    Divider()
                }

                editor(document)

                if document.side == .right {
                    Divider()
                    copyPanel(document)
                        .frame(width: copyWidth)
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Picker("Copy panel side", selection: Binding(
                    get: { self.document.side },
                    set: { side in update { $0.side = side } }
                )) {
                    Text("Left").tag(CopySide.left)
                    Text("Right").tag(CopySide.right)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                .help("Move the copy panel")
            }
        }
        .defaultFocus($editorFocused, true)
    }

    private func editor(_ document: SnippetDocument) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Source text")
                .font(.headline)
                .padding(.horizontal, 24)
                .padding(.vertical, 18)

            ZStack(alignment: .topLeading) {
                if document.text.isEmpty {
                    Text("Paste or type your text")
                        .font(.system(size: 15))
                        .foregroundStyle(.secondary)
                        .padding(.leading, 5)
                        .padding(.top, 5)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                }

                TextEditor(text: Binding(
                    get: { self.document.text },
                    set: { text in
                        update { $0.replaceText(with: text) }
                        clearFeedback()
                    }
                ))
                .font(.system(size: 15))
                .lineSpacing(5)
                .scrollContentBackground(.hidden)
                .focused($editorFocused)
                .accessibilityLabel("Source text")
                .accessibilityIdentifier("source-text")
            }
            .padding(.horizontal, 19)
            .padding(.bottom, 18)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .textBackgroundColor))
    }

    private func copyPanel(_ document: SnippetDocument) -> some View {
        let snippets = document.snippets
        let lines = document.lines

        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Copy items")
                    .font(.headline)

                Spacer()

                if !snippets.isEmpty {
                    Text(snippets.count.formatted())
                        .font(.subheadline.monospacedDigit())
                        .foregroundStyle(.secondary)
                        .accessibilityLabel("\(snippets.count) copy items")
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 18)

            if snippets.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "document.on.document")
                        .font(.system(size: 24))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                    Text("Copy buttons appear here")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(spacing: 7) {
                        ForEach(snippets.indices, id: \.self) { index in
                            let snippet = snippets[index]
                            CopyRow(snippet: snippet, copied: copied == snippet, copy: { copy(snippet) }) {
                                Menu {
                                    ForEach(snippet.lines.dropFirst(), id: \.self) { line in
                                        let preview = String(lines[line].trimmingCharacters(in: .whitespaces).prefix(44))
                                        Button("Split before “\(preview)”") {
                                            setBoundary(.split, before: line)
                                        }
                                    }

                                    if snippet.lines.count > 1 && snippets.count > 1 {
                                        Divider()
                                    }

                                    if index > snippets.startIndex {
                                        Button("Merge with previous") {
                                            setBoundary(.merge, before: snippet.id)
                                        }
                                    }

                                    if index + 1 < snippets.endIndex {
                                        Button("Merge with next") {
                                            setBoundary(.merge, before: snippets[index + 1].id)
                                        }
                                    }
                                } label: {
                                    Image(systemName: "ellipsis")
                                        .font(.system(size: 13, weight: .semibold))
                                        .frame(width: 24, height: 28)
                                }
                                .menuStyle(.borderlessButton)
                                .menuIndicator(.hidden)
                                .fixedSize()
                                .accessibilityLabel("Grouping options")
                                .accessibilityIdentifier("grouping-\(index)")
                                .help("Split or merge items")
                                .opacity(snippets.count > 1 || snippet.lines.count > 1 ? 1 : 0)
                            }
                            .accessibilityIdentifier("snippet-\(index)")
                        }
                    }
                    .padding(.horizontal, 15)
                    .padding(.top, 2)
                    .padding(.bottom, 15)
                }
            }

            if clipboardFailed {
                Text("Couldn’t copy. Click the item to try again.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(14)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func update(_ change: (inout SnippetDocument) -> Void) {
        var document = document
        change(&document)
        if let encoded = try? JSONEncoder().encode(document) {
            savedDocument = encoded
        }
    }

    private func setBoundary(_ boundary: Boundary, before line: Int) {
        update { $0.setBoundary(boundary, before: line) }
        clearFeedback()
    }

    private func clearFeedback() {
        feedbackTask?.cancel()
        copied = nil
        clipboardFailed = false
    }

    private func copy(_ snippet: Snippet) {
        clearFeedback()
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        guard pasteboard.setString(snippet.text, forType: .string) else {
            clipboardFailed = true
            return
        }

        copied = snippet
        feedbackTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.6))
            if !Task.isCancelled {
                copied = nil
            }
        }
    }
}

private struct CopyRow<Actions: View>: View {
    let snippet: Snippet
    let copied: Bool
    let copy: () -> Void
    @ViewBuilder let actions: () -> Actions
    @State private var hovered = false

    var body: some View {
        HStack(spacing: 0) {
            Button(action: copy) {
                HStack(spacing: 12) {
                    Text(snippet.text)
                        .font(.system(size: 13))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    Image(systemName: copied ? "checkmark" : "document.on.document")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(copied ? Color.accentColor : Color.secondary)
                        .frame(width: 19)
                }
                .padding(.leading, 12)
                .padding(.trailing, 8)
                .padding(.vertical, 9)
                .frame(minHeight: 39)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Copy \(snippet.text)")
            .accessibilityValue(copied ? "Copied" : "")
            .help(copied ? "Copied" : "Copy item")

            actions()
                .padding(.trailing, 6)
        }
        .background {
            RoundedRectangle(cornerRadius: 9)
                .fill(copied || hovered ? Color.accentColor.opacity(0.09) : Color(nsColor: .textBackgroundColor))
        }
        .overlay {
            RoundedRectangle(cornerRadius: 9)
                .strokeBorder(copied ? Color.accentColor.opacity(0.45) : Color.primary.opacity(0.10))
                .allowsHitTesting(false)
        }
        .onHover { hovered = $0 }
    }
}
