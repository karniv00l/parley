import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

class ComposerState {
  const ComposerState({
    this.drafts = const {},
    this.pending = const {},
    this.alsoSendToChannel = false,
    this.editingPostId,
    this.priority,
    this.requestedAck = false,
    this.scheduledAt,
    this.focusEpoch = 0,
  });

  final Map<String, String> drafts;

  /// Uploaded-but-unsent attachments, keyed like [drafts] so they survive
  /// switching channels and threads.
  final Map<String, List<MmFileInfo>> pending;
  final bool alsoSendToChannel;
  final String? editingPostId;
  final String? priority;
  final bool requestedAck;
  final int? scheduledAt;

  /// Bumped to hand keyboard focus back to the channel composer.
  final int focusEpoch;

  int get draftCount => drafts.length;

  static String draftKey(String channelId, String? rootId) =>
      rootId == null || rootId.isEmpty ? channelId : '$channelId:$rootId';

  List<MmFileInfo> pendingFor(String? channelId, String? rootId) {
    if (channelId == null) return const [];
    return pending[draftKey(channelId, rootId)] ?? const [];
  }

  ComposerState copyWith({
    Map<String, String>? drafts,
    Map<String, List<MmFileInfo>>? pending,
    bool? alsoSendToChannel,
    String? editingPostId,
    bool clearEditing = false,
    String? priority,
    bool clearPriority = false,
    bool? requestedAck,
    int? scheduledAt,
    bool clearScheduled = false,
    int? focusEpoch,
  }) {
    return ComposerState(
      drafts: drafts ?? this.drafts,
      pending: pending ?? this.pending,
      alsoSendToChannel: alsoSendToChannel ?? this.alsoSendToChannel,
      editingPostId: clearEditing
          ? null
          : (editingPostId ?? this.editingPostId),
      priority: clearPriority ? null : (priority ?? this.priority),
      requestedAck: requestedAck ?? this.requestedAck,
      scheduledAt: clearScheduled ? null : (scheduledAt ?? this.scheduledAt),
      focusEpoch: focusEpoch ?? this.focusEpoch,
    );
  }
}

class ComposerController extends Notifier<ComposerState> {
  @override
  ComposerState build() => const ComposerState();

  void set(ComposerState next) => state = next;

  void update(ComposerState Function(ComposerState current) fn) {
    state = fn(state);
  }
}

final composerControllerProvider =
    NotifierProvider<ComposerController, ComposerState>(ComposerController.new);
