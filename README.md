# Parley

**A fast, focused Mattermost client for macOS.** Built with Flutter.

![Parley with a thread open in the Graphite Warm theme](docs/screenshots/thread-dark.webp)

- **Instant.** Local cache, live WebSocket updates, and automatic catch-up after sleep or a dropped connection.
- **Threads first.** Replies open in a side pane, and a Threads inbox keeps everything you follow in one place.
- **Keyboard-driven.** <kbd>⌘</kbd><kbd>K</kbd> jumps to any channel or person, or searches every message.
- **Rich messages.** Markdown, code blocks with copy, mentions, reactions, link previews, and drag-and-drop or paste uploads.
- **Five themes,** light and dark.

<table>
  <tr>
    <td><img src="docs/screenshots/light.webp" alt="Quiet Paper light theme"></td>
    <td><img src="docs/screenshots/jump-to.webp" alt="Jump to switcher"></td>
    <td><img src="docs/screenshots/themes.webp" alt="Theme settings"></td>
  </tr>
</table>

## Install

Download the latest `.dmg` from [Releases](https://github.com/karniv00l/parley/releases), open it, and drag Parley to Applications. It runs on macOS 12+ (Apple silicon and Intel) and needs a Mattermost 9+ server with Collapsed Reply Threads enabled.

Parley isn't notarized by Apple yet, so macOS blocks the first launch. Open **System Settings → Privacy & Security** and click **Open Anyway**, or run:

```bash
xattr -dr com.apple.quarantine /Applications/Parley.app
```

## Build from source

You need Flutter 3.50+.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d macos
```

No server handy? Choose **Preview the client** on the sign-in screen to look around with demo data.

## Status

Early and in active development, so expect breaking changes, including local data being reset between versions. Playbooks, Boards, Calls, plugins, admin settings, SSO, and mobile are out of scope for now.

## Contributing

Run `dart format . && dart analyze && flutter test` before opening a pull request. CI checks all three.

For UI work, `flutter run -d macos --dart-define=QA_DEMO=true` boots a debug build straight into the demo workspace, with storage kept separate from your real session.

## License

[MIT](LICENSE). The bundled fonts are under the [SIL Open Font License 1.1](assets/fonts/OFL.txt). Parley is an independent project, not affiliated with or endorsed by Mattermost, Inc.
