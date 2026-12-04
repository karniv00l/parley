<div align="center">

<img src="docs/icon.png" width="128" alt="Parley app icon">

# Parley

**A fast, focused Mattermost client for the desktop.**<br>
Channels, threads and search for your team's Mattermost server, on macOS, Windows and Linux.

[Download](https://github.com/karniv00l/parley/releases/latest) | [Install](#install) | [Build from source](#build-from-source) | [Report an issue](https://github.com/karniv00l/parley/issues)

</div>

---

Download Parley, sign in with your server URL, and you're in. Channels open instantly from a local cache, replies stay in a thread pane beside the conversation, and every channel, person or message is one keystroke away. No server handy? The built-in demo lets you look around first.

![Parley with a thread open in the Graphite Warm theme](docs/screenshots/thread-dark.webp)

- **Instant.** Local cache, live WebSocket updates, and automatic catch-up after sleep or a dropped connection.
- **Threads first.** Replies open in a side pane, and a Threads inbox keeps everything you follow in one place.
- **Keyboard-driven.** <kbd>⌘</kbd><kbd>K</kbd> (<kbd>Ctrl</kbd><kbd>K</kbd> on Windows and Linux) jumps to any channel or person, or searches every message.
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

Grab the latest build for your OS from [Releases](https://github.com/karniv00l/parley/releases). You need a Mattermost 9+ server with Collapsed Reply Threads enabled.

The builds aren't signed with a developer certificate yet, so expect a warning on first launch:

- **macOS** (12+, Apple silicon and Intel): open the `.dmg` and drag Parley to Applications. When macOS blocks the first launch, open **System Settings → Privacy & Security** and click **Open Anyway**, or run `xattr -dr com.apple.quarantine /Applications/Parley.app`.
- **Windows** (10+, x64): unzip and run `parley.exe`. If SmartScreen appears, click **More info → Run anyway**.
- **Linux** (x64): extract and run `Parley/parley`. Needs GTK 3, and a Secret Service keyring such as GNOME Keyring or KWallet to stay signed in.

To try it without a server, choose **Preview the client** on the sign-in screen.

macOS gets the most testing today. Windows and Linux builds are new, so please [open an issue](https://github.com/karniv00l/parley/issues) if something looks off.

## Build from source

You need Flutter 3.50+. On Linux, also install `libgtk-3-dev` and `libsecret-1-dev`.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run   # picks your desktop: macos, windows or linux
```

## Status

Early and in active development, so expect breaking changes, including local data being reset between versions. Playbooks, Boards, Calls, plugins, admin settings, SSO, and mobile are out of scope for now.

## Contributing

Run `dart format . && dart analyze && flutter test` before opening a pull request. CI checks all three.

For UI work, `flutter run --dart-define=QA_DEMO=true` boots a debug build straight into the demo workspace, with storage kept separate from your real session.

## License

[MIT](LICENSE). The bundled fonts are Open Sans ([SIL Open Font License 1.1](assets/fonts/OFL.txt)) and Metropolis ([public domain](assets/fonts/UNLICENSE-Metropolis.txt)), the same faces Mattermost uses. Parley is an independent project, not affiliated with or endorsed by Mattermost, Inc.
