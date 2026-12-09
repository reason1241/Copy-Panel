#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

mkdir -p .build/cache
xcrun swiftc -swift-version 6 -module-cache-path "$PWD/.build/cache" \
    -o .build/GroupingTests Sources/SnippetDocument.swift Tests/GroupingTests.swift
.build/GroupingTests
