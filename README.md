# Parley

A faster, sleeker Mattermost client for desktop and mobile.

## Requirements

- Flutter 3.47+ / Dart 3.13+
- macOS 12+
- Mattermost 9+ or 10+ with Collapsed Reply Threads enabled

## Run

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run -d macos
```

Sign in with your server URL, username or email, and password. MFA is supported. Use **Preview the client** to explore the Graphite Warm shell with fixture data.

## v0

Login, channels and DMs, threads, markdown, reactions, files, search, WebSocket, reconnect, notifications, and five themes (Graphite Warm, Quiet Paper, Midnight Console, Editorial Soft, Cobalt Clean).

Out of scope: Playbooks, Boards, Calls, plugins, admin, EMM, mobile, SSO.
