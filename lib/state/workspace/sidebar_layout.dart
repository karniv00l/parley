import '../../core/channel_label.dart';
import '../../models/models.dart';
import 'session_controller.dart';

/// One sidebar category as rendered: its header count and visible rows.
class SidebarSection {
  const SidebarSection({
    required this.category,
    required this.count,
    required this.channels,
  });

  final MmChannelCategory category;
  final int count;
  final List<MmChannel> channels;
}

/// Category sections exactly as the sidebar shows them: hidden DMs dropped,
/// empty Favorites skipped, per-category sorting, the DM limit, collapsed
/// categories reduced to unread/selected rows, and [grouped] channels (the
/// separate Unread section) removed.
List<SidebarSection> sidebarSections(
  SessionState session, {
  required String? me,
  required int dmLimit,
  Set<String> grouped = const {},
}) {
  final byId = {for (final channel in session.channels) channel.id: channel};
  final selectedId = session.selectedChannelId;
  final sections = <SidebarSection>[];
  for (final category in session.categories) {
    final all = [
      for (final id in category.channelIds)
        if (byId[id] case final channel?)
          if (!channel.isDeleted || channel.id == selectedId)
            if (!session.hiddenDmIds.contains(id) ||
                id == selectedId ||
                channel.unread ||
                channel.mentionCount > 0)
              channel,
    ];
    if (category.type == 'favorites' && all.isEmpty) continue;
    var items = _sorted(category, all, session, me);
    if (category.type == 'direct_messages') {
      items = limitedDms(items, dmLimit, session);
    }
    sections.add(
      SidebarSection(
        category: category,
        count: all.length,
        channels: [
          for (final channel in items)
            if (!grouped.contains(channel.id) &&
                (!category.collapsed ||
                    channel.id == selectedId ||
                    channel.unread ||
                    channel.mentionCount > 0))
              channel,
        ],
      ),
    );
  }
  return sections;
}

/// Every channel row in visual top-to-bottom order, for keyboard navigation
/// and ⌘1–9.
List<MmChannel> sidebarOrder(
  SessionState session, {
  required String? me,
  required int dmLimit,
  required bool groupUnreads,
}) {
  final unread = groupUnreads ? session.unread : const <MmChannel>[];
  final grouped = {for (final channel in unread) channel.id};
  if (session.categories.isEmpty) {
    return [
      ...unread,
      for (final channel in session.publicChannels)
        if (!grouped.contains(channel.id)) channel,
      ...limitedDms(session.dms, dmLimit, session),
    ];
  }
  return [
    ...unread,
    for (final section in sidebarSections(
      session,
      me: me,
      dmLimit: dmLimit,
      grouped: grouped,
    ))
      ...section.channels,
  ];
}

/// Applies the "direct messages to show" limit while always keeping the
/// open conversation and anything unread visible.
List<MmChannel> limitedDms(
  List<MmChannel> dms,
  int limit,
  SessionState session,
) {
  if (limit <= 0 || dms.length <= limit) return dms;
  final kept = dms.take(limit).toList();
  for (final channel in dms.skip(limit)) {
    if (channel.id == session.selectedChannelId ||
        channel.unread ||
        channel.mentionCount > 0) {
      kept.add(channel);
    }
  }
  return kept;
}

/// A category's channel ids in the order the sidebar shows them, followed by
/// any ids not loaded locally. Used as the base for manual reordering.
List<String> categoryOrder(
  MmChannelCategory category,
  SessionState session, {
  required String? me,
}) {
  final byId = {for (final channel in session.channels) channel.id: channel};
  final loaded = [
    for (final id in category.channelIds)
      ?byId[id],
  ];
  return [
    for (final channel in _sorted(category, loaded, session, me)) channel.id,
    for (final id in category.channelIds)
      if (!byId.containsKey(id)) id,
  ];
}

/// Mattermost keeps channels out of Direct Messages and DMs out of Channels;
/// Favorites and custom categories take both.
bool categoryAccepts(MmChannelCategory category, MmChannel channel) {
  return switch (category.type) {
    'direct_messages' => channel.isDirect,
    'channels' => !channel.isDirect,
    _ => true,
  };
}

List<MmChannel> _sorted(
  MmChannelCategory category,
  List<MmChannel> channels,
  SessionState session,
  String? me,
) {
  final sorting = category.sorting.isEmpty
      ? (category.type == 'direct_messages' ? 'recent' : 'manual')
      : category.sorting;
  if (sorting == 'recent') {
    return [...channels]..sort((a, b) => b.lastPostAt.compareTo(a.lastPostAt));
  }
  if (sorting == 'alpha') {
    String label(MmChannel channel) => channelLabel(
      channel,
      session.users,
      me,
      memberIds: session.channelMembers[channel.id] ?? const [],
    ).toLowerCase();
    return [...channels]..sort((a, b) => label(a).compareTo(label(b)));
  }
  return channels;
}
