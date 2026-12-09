# Copy Panel

Copy Panel is a native macOS app that turns a block of text into one-click copy buttons. Use it for contact details, form fields, or replies you paste often.

![Copy Panel turns pasted text into four copy buttons, copies two bullets together, and moves the copy panel to the left.](docs/demo.gif)

## Build and open

You need macOS 14 or later and Xcode or Command Line Tools with Swift 6. From this repository's directory, run:

```sh
./Scripts/build.sh
open "Copy Panel.app"
```

The build creates a local app for your Mac’s architecture. Drag **Copy Panel.app** to the Dock for one-click launch.

To check your installed version, open **Copy Panel → About Copy Panel**. The version and build number come from [`Resources/Info.plist`](Resources/Info.plist).

## Use Copy Panel

1. Paste your source text into the editor. Copy items update as you type.
2. Click a row to copy its full plain-text contents. A checkmark confirms the copy.
3. Use **Left / Right** to move the copy panel. Use a row’s **…** menu to split it before a line or merge it with a neighboring row.

The app normally makes one item per nonempty line. It keeps consecutive bullets and their indented continuations together. It also groups a recognizable street line with the city immediately below.

Text, grouping edits, and the panel side are saved in local macOS app preferences and restored when you reopen the app. Copy Panel runs offline and accesses the clipboard only when you use a copy button or the editor’s standard copy and paste commands.

## Test

```sh
./Scripts/test.sh
```

## Build a tagged version

Commit the app version in [`Resources/Info.plist`](Resources/Info.plist), then create and push a matching tag, such as `v1.0.0`.

```sh
git tag v1.0.0
git push origin v1.0.0
```

GitHub Actions checks the version, runs the tests, and uploads an Apple silicon ZIP and DMG under the workflow run’s **Artifacts**. Both contain an ad-hoc-signed test build. To package an existing tag again, open **Actions → Build Copy Panel → Run workflow** from `main` and enter the tag.

## License

[MIT](LICENSE)
