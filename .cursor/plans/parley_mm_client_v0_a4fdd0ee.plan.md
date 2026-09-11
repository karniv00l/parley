---
name: Parley MM Client v0
overview: Build a macOS-only Flutter Mattermost client using the Graphite Warm (1d) shell and five switchable palettes, delivered as incremental milestones from foundation through a usable v0 (login, channels/DMs, threads, markdown, reactions, files, search, realtime, notifications, tray, reconnect).
todos:
  - id: m0-foundation
    content: "M0: design tokens (5 palettes), 1d shell with fixture data, fonts, window chrome, macOS network/file entitlements"
    status: in_progress
  - id: m1-auth
    content: "M1: server URL + password + MFA login, Keychain session, team picker, restore on launch"
    status: pending
  - id: m2-channels
    content: "M2: channel/DM sidebar, post history, send message, mark viewed, Drift cache"
    status: pending
  - id: m3-realtime
    content: "M3: WebSocket events, typing, reconnect + since= catch-up"
    status: pending
  - id: m4-threads
    content: "M4: 334px thread pane, markdown, reactions"
    status: pending
  - id: m5-files-search
    content: "M5: file upload/download/previews, search + Jump to / ⌘K"
    status: pending
  - id: m6-desktop
    content: "M6: local notifications, tray, dock badge, hide-to-tray"
    status: pending
  - id: m7-polish
    content: "M7: theme settings, drafts, keyboard, empty/reconnect states, icon, v0 cut"
    status: pending
isProject: false
---

# Parley v0 — macOS Mattermost client

Greenfield: [`lib/main.dart`](lib/main.dart) is still the counter demo. Only platform is macOS 12+. Designs in [`design/`](design/) are the visual source; **1d Graphite Warm** is the product shell.

**Product lock-ins**
- Self-hosted Mattermost only (API v4, target server **9+ / 10+** with Collapsed Reply Threads).
- Default layout from `#1d`: 64px icon rail + 256px channel sidebar + timeline + 334px thread pane.
- Five palettes as switchable themes (same layout): Graphite Warm (default), Quiet Paper, Midnight Console, Editorial Soft, Cobalt Clean.
- Auth: server URL + username/password + MFA. Session token in Keychain. **One-time personal/team key deferred** (monetization).
- Design extras that are **not** v0: Parley AI / Ask Parley / Catch me up, Playbooks, Boards, Calls (optional later: “Open in browser”), plugins, admin, EMM, mobile.

Login is not in the mocks — invent it in the 1d language (dark graphite, amber accent, Instrument Sans + Newsreader + IBM Plex Mono).

```mermaid
flowchart LR
  subgraph ui [Flutter UI]
    Shell[1d Shell]
    Themes[Theme tokens]
  end
  subgraph data [Client]
    Repos[Repositories]
    Cache[Drift cache]
    Rest[REST dio]
    Ws[WebSocket]
  end
  MM[Self-hosted Mattermost]
  Shell --> Repos
  Themes --> Shell
  Repos --> Cache
  Repos --> Rest
  Repos --> Ws
  Rest --> MM
  Ws --> MM
```

## Architecture (set once in M0)

Feature-first folders, not a dump of widgets:

- `lib/core/theme` — `ThemeExtension` tokens for all 5 palettes + typography/spacing from 1d
- `lib/core/window` — `window_manager` (min size ~1100×700, traffic-light inset)
- `lib/api` — Mattermost REST + WebSocket, generated/freezed models
- `lib/data` — Drift SQLite cache (users, channels, posts, threads, files metadata), repositories
- `lib/features/{auth,shell,channels,messages,threads,composer,search,files,notify,settings}`
- `lib/widgets` — shared primitives (avatars, unread badge, composer chrome)

**Stack:** Riverpod, go_router, dio, web_socket_channel, drift, flutter_secure_storage, window_manager, tray_manager, local_notifier, file_picker, url_launcher, markdown (custom MM builders). Bundle fonts locally (Instrument Sans, Newsreader, IBM Plex Mono, IBM Plex Sans, Public Sans, Space Grotesk, Bricolage Grotesque) so themes do not depend on the network.

**macOS sandbox (blocker today):** [`macos/Runner/Release.entitlements`](macos/Runner/Release.entitlements) has only app-sandbox. [`DebugProfile.entitlements`](macos/Runner/DebugProfile.entitlements) has JIT + `network.server` but **no client network**. Add `com.apple.security.network.client`, user-selected file read/write, and downloads. Rename bundle id off `com.example.parley`.

**Speed (the product pitch):** cache-first reads from Drift; REST fills gaps; WebSocket patches live. History pagination by `since` / `before`. Never refetch a full channel on every focus.

**Server assumptions:** Collapsed threads on. If CRT is off, still show a thread pane from `root_id` posts (degraded, no follow/unread-thread APIs).

## Milestone 0 — Foundation + design system

Ship a themed empty shell that matches 1d chrome (rail, sidebar, header, composer, closed thread pane) with **fixture data**, no server.

- Replace the counter app; set window title to Parley.
- Encode tokens: Graphite Warm `#1A1917` / `#1C1B19` / accent `#E8A33D`; plus the other four palettes from [`design/parley-standalone-src.dc.html`](design/parley-standalone-src.dc.html).
- Rail items for v0: Channels, Mentions, DMs, Search, Profile. Hide the AI glyph from the mock.
- Header: channel name (Newsreader), topic, member stack. **No Huddle / Catch me up.**
- Composer: attach, bold, code, mention, send. **No Ask Parley.**
- Theme switcher stub in settings (palettes work on the shell immediately).
- Unit/golden-ish widget tests for theme tokens and shell layout breakpoints.

**Exit:** `flutter run -d macos` shows the 1d desktop frame; switching themes recolors it.

## Milestone 1 — Login + session

Invent a first-run + login screen (not in designs): server URL → probe `GET /api/v4/system/ping` + `GET /api/v4/config/client` → username/password → MFA if `mfa_required` → team picker if multiple teams.

- `POST /api/v4/users/login` (token in `Token` header / cookie; store in Keychain).
- Restore session on launch (`GET /api/v4/users/me`); logout clears token + cache.
- TLS as the server presents it (self-signed: explicit “trust this host” toggle, default off).
- Out of M1: SSO/SAML/LDAP browser flow, personal access tokens, the monetization key.

**Exit:** log into a real self-hosted server, quit, relaunch still signed in.

## Milestone 2 — Channels, DMs, message history, send

Wire the 1d sidebar and timeline to Mattermost.

- Teams / channels: `users/me/teams`, `users/me/teams/{id}/channels`, channel members, unread counts, categories if present (`channel_categories`) else Unread / Channels / Direct as in 1d.
- DMs/GMs as Direct section (avatars + presence later).
- Posts: `GET /channels/{id}/posts`, infinite scroll up, date dividers (“Today”).
- Composer: `POST /posts` (plain text first).
- Mark viewed: `POST /channels/{id}/view`.
- Channel header topic + member overflow (`+N`) as in the mock.

**Exit:** browse channels/DMs, read history, send a message. Still REST-only.

## Milestone 3 — WebSocket + reconnect

This is what makes it feel faster than the official client.

- Connect `wss://{host}/api/v4/websocket` with the session token; handle `hello`, `posted`, `post_edited`, `post_deleted`, `reaction_*`, `typing`, `status_change`, `channel_*`, `preference_*`, `thread_*`.
- Outbound `user_typing` while composing.
- Reconnect: exponential backoff, jitter, “Reconnecting…” in the header; on resume, `since=` catch-up so nothing is lost.
- Connection state in Riverpod; banner only when degraded (not a permanent status bar).

**Exit:** two clients side by side; posts/edits/deletes appear live; kill network, restore, missed messages appear without a full reload.

## Milestone 4 — Threads, markdown, reactions

Match 1d’s reason for existing: the split pane.

- Click “N replies” → open 334px pane (`GET /posts/{id}/thread`, `POST /posts` with `root_id`).
- “Also send to #channel” → `props.notify_props` / MM `root_id` + follow official “also send” (`POST` with empty root vs `root_id` + channel follow — use MM’s `skip_slack_parsing` / `set root_id` + user pref; implement the CRT “also send to channel” flag the web app uses).
- Follow / unread thread via `thread_updated`, `thread_follow_changed`, `thread_read_changed`.
- Markdown: MM flavor — `*bold*`, `_italic_`, `~strike~`, `` `code` ``, fenced blocks, lists, links, `@user`, `~channel` / `#channel`, emoji shortcodes. Custom builders, not stock `flutter_markdown` defaults.
- Reactions: pills + picker (`POST/DELETE /reactions`); live via WS.

**Exit:** open/reply in the 1d pane, formatted posts render, reactions round-trip.

## Milestone 5 — Files + search

- Upload: `POST /files` then attach `file_ids` on the post. Preview strip like mobile compose in 2a (images + filename chips).
- Download / open: user-selected save or reveal in Finder. Image inline thumbs; other types as file cards (PR/GitHub attachments from the mock are **link unfurls** if the server sends them — render `attachments`/`props` cards, no GitHub integration).
- Search: sidebar “Jump to…” and a search view with chips Messages / Files / Channels / People (`POST /posts/search`, channel/user search APIs). Highlight matches (`#F7E5B0` in Quiet Paper; amber-tinted in Graphite). ⌘K can route here in v0 (full command palette later).

**Exit:** attach and download files; search finds posts/people/channels.

## Milestone 6 — Notifications + tray

Desktop client behavior, not a mobile port.

- Local notifications on `posted` when the window is unfocused and MM notify prefs say so (DM, mention, channel highlight). Click focuses the app and opens that channel/thread.
- Menu bar tray: show/hide window, unread badge, Quit. Closing the last window hides to tray (override current `applicationShouldTerminateAfterLastWindowClosed` in [`macos/Runner/AppDelegate.swift`](macos/Runner/AppDelegate.swift)).
- Dock badge = mention count.
- Respect Mattermost `notify_props` and desktop notification sound preference (system sound is enough).

**Exit:** mention while app is backgrounded → banner + tray/dock badge → click lands on the post.

## Milestone 7 — Themes, polish, v0 cut

- Settings: theme picker (5 named palettes), current user, logout, server URL (read-only).
- Presence dots, custom status if cheap, draft persistence in Drift.
- Keyboard: ⌘K search, ⌘1–n later optional, Enter send / Shift+Enter newline, Esc close thread.
- Empty/error/reconnect states in the 1d voice.
- Replace default Flutter icon; basic README (self-hosted URL, MM version).
- Drop the counter widget test; add repository/WS reconnect tests with a fake server.

**Exit:** a daily-driver on one self-hosted workspace. That is v0.

## Explicitly later (not in these milestones)

SSO, monetization key, AI assistant, huddles/calls (except a future “Open in browser”), Playbooks/Boards, plugins, admin, EMM, Windows/Linux/iOS/Android, inbox layout (1b), bubble layout (1c) as a separate shell.

## Verification

Each milestone: run the macOS app against a real self-hosted Mattermost (or a local `mattermost-preview` docker). This is not a web app — browser checks only apply when opening the design HTML as a visual reference. After UI work, exercise the changed flow in the running desktop app (login, switch channel, open thread, theme switch, reconnect), not a single screenshot.

## Suggested first implementation slice (after plan approval)

M0 only: tokens + 1d shell + entitlements + fonts. Do not start the API client until the shell looks like the Graphite Warm mock.
