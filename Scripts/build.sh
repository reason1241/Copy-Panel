#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

build_dir="$PWD/.build"
app_name="Copy Panel.app"
output="$PWD/$app_name"
mkdir -p "$build_dir/cache"
staging="$(mktemp -d "$build_dir/package.XXXXXX")"
trap 'if [[ -d "$staging" ]]; then rm -r "$staging"; fi' EXIT
bundle="$staging/$app_name"
mkdir -p "$bundle/Contents/MacOS" "$bundle/Contents/Resources"

target="$(uname -m)-apple-macosx14.0"
xcrun swiftc -swift-version 6 -target "$target" -module-cache-path "$build_dir/cache" \
    -O -o "$bundle/Contents/MacOS/JobCopyHelper" Sources/*.swift
xcrun swiftc -target "$target" -module-cache-path "$build_dir/cache" \
    -o "$staging/MakeIcon" Scripts/MakeIcon.swift
"$staging/MakeIcon" "$bundle/Contents/Resources/AppIcon.icns"
cp Resources/Info.plist "$bundle/Contents/Info.plist"
codesign --force --sign - "$bundle"
codesign --verify --strict "$bundle"
ditto "$bundle" "$output"
codesign --verify --strict "$output"
printf '%s\n' "$output"
