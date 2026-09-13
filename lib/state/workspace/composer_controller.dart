import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/models.dart';

class ComposerState {
  const ComposerState({
    this.drafts = const {},
    this.pendingFiles = const [],
    this.pendingThreadFiles = const [],
    this.alsoSendToChannel = false,
    this.editingPostId,
    this.priority,
    this.requestedAck = false,
    this.scheduledAt,
  });

  final Map<String, String> drafts;
  final List<MmFileInfo> pendingFiles;
  final List<MmFileInfo> pendingThreadFiles;
  final bool alsoSendToChannel;
  final String? editingPostId;
  final String? priority;
  final bool requestedAck;
  final int? scheduledAt;

  int get draftCount => drafts.length;

  List<MmFileInfo> pendingFor(String? rootId) =>
      rootId == null || rootId.isEmpty ? pendingFiles : pendingThreadFiles;

  ComposerState copyWith({
    Map<String, String>? drafts,
    List<MmFileInfo>? pendingFiles,
    List<MmFileInfo>? pendingThreadFiles,
    bool? alsoSendToChannel,
    String? editingPostId,
    bool clearEditing = false,
    String? priority,
    bool clearPriority = false,
    bool? requestedAck,
    int? scheduledAt,
    bool clearScheduled = false,
  }) {
    return ComposerState(
      drafts: drafts ?? this.drafts,
      pendingFiles: pendingFiles ?? this.pendingFiles,
      pendingThreadFiles: pendingThreadFiles ?? this.pendingThreadFiles,
      alsoSendToChannel: alsoSendToChannel ?? this.alsoSendToChannel,
      editingPostId: clearEditing
          ? null
          : (editingPostId ?? this.editingPostId),
      priority: clearPriority ? null : (priority ?? this.priority),
      requestedAck: requestedAck ?? this.requestedAck,
      scheduledAt: clearScheduled ? null : (scheduledAt ?? this.scheduledAt),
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
