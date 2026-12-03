# Parley

A faster, sleeker Mattermost client for macOS, built with Flutter.

> **Status:** early and in active development. Expect breaking changes, including local data being wiped between versions.

## Features

- Sign in with server URL, username or email, and password (MFA supported)
- Channels, DMs, and group messages
- Collapsed Reply Threads with a followed-threads inbox
- Markdown, reactions, file uploads and previews
- Search and a quick switcher
- Real-time updates over WebSocket with automatic reconnect and catch-up
- Native notifications and dock badge
- Five themes: Graphite Warm, Quiet Paper, Midnight Console, Editorial Soft, Cobalt Clean

Not planned for now: Playbooks, Boards, Calls, plugins, admin settings, EMM, SSO, and mobile.

## Requirements

- macOS 12+
- Flutter 3.50+ / Dart 3.13+
- Mattermost 9+ with Collapsed Reply Threads enabled

## Run

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d macos
```

No server? Choose **Preview the client** on the sign-in screen to explore the app with demo data.

## Development

After every change:

```bash
dart format . && dart fix --apply && dart analyze
flutter test
```

CI runs both on every push and pull request.

## License

[MIT](LICENSE). The bundled fonts in `assets/fonts/` are licensed separately under the [SIL Open Font License 1.1](assets/fonts/OFL.txt).

Parley is an independent project and is not affiliated with or endorsed by Mattermost, Inc.
