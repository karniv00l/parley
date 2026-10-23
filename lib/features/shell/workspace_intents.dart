import 'package:flutter/widgets.dart';

class OpenSearchIntent extends Intent {
  const OpenSearchIntent();
}

class OpenFindIntent extends Intent {
  const OpenFindIntent();
}

class OpenSettingsIntent extends Intent {
  const OpenSettingsIntent();
}

class OpenMentionsIntent extends Intent {
  const OpenMentionsIntent();
}

class OpenDmsIntent extends Intent {
  const OpenDmsIntent();
}

class OpenChannelInfoIntent extends Intent {
  const OpenChannelInfoIntent();
}

class ToggleThreadIntent extends Intent {
  const ToggleThreadIntent();
}

class OpenShortcutsIntent extends Intent {
  const OpenShortcutsIntent();
}

class UploadFileIntent extends Intent {
  const UploadFileIntent();
}

class MoveSidebarIntent extends Intent {
  const MoveSidebarIntent(this.delta);
  final int delta;
}

class MoveUnreadIntent extends Intent {
  const MoveUnreadIntent(this.delta);
  final int delta;
}

/// ⌥↑/⌥↓: previous/next channel, even while typing (Mattermost parity).
class StepChannelIntent extends Intent {
  const StepChannelIntent(this.delta);
  final int delta;
}

class HistoryIntent extends Intent {
  const HistoryIntent({required this.forward});
  final bool forward;
}

class JumpIndexIntent extends Intent {
  const JumpIndexIntent(this.index);
  final int index;
}
