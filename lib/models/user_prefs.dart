import 'dart:convert';

/// How ⌘+Enter interacts with sending (Mattermost "Send Messages on ⌘+ENTER").
enum CtrlEnterMode {
  /// Enter sends; ⌘+Enter also sends.
  off,

  /// Enter inserts a newline; ⌘+Enter sends.
  all,

  /// Like [off], except inside a message starting with ``` where Enter
  /// inserts a newline and ⌘+Enter sends.
  codeBlocks,
}

/// The current user's Mattermost display, sidebar and advanced preferences,
/// read from and written to `/users/{id}/preferences` so every client agrees.
class UserPrefs {
  const UserPrefs({
    this.clock24 = false,
    this.nameFormat = 'username',
    this.compact = false,
    this.showAvailability = true,
    this.linkPreviews = true,
    this.collapsePreviews = false,
    this.clickToReply = true,
    this.centered = false,
    this.quickReactions = true,
    this.renderEmoticons = true,
    this.groupUnreads = false,
    this.dmLimit = 40,
    this.ctrlEnter = CtrlEnterMode.codeBlocks,
    this.formatting = true,
    this.joinLeave = true,
    this.scrollToNewest = false,
    this.syncDrafts = true,
    this.emailInterval = 30,
    this.recentEmoji = const [],
  });

  final bool clock24;
  final String nameFormat;
  final bool compact;
  final bool showAvailability;
  final bool linkPreviews;
  final bool collapsePreviews;
  final bool clickToReply;
  final bool centered;
  final bool quickReactions;
  final bool renderEmoticons;
  final bool groupUnreads;
  final int dmLimit;
  final CtrlEnterMode ctrlEnter;
  final bool formatting;
  final bool joinLeave;
  final bool scrollToNewest;
  final bool syncDrafts;

  /// Email batching in seconds: 30 = immediately, 900, 3600.
  final int emailInterval;

  /// Mattermost's `recent_emojis` preference: (name, usage count), oldest
  /// use first. Saved separately because its preference name is the user id.
  final List<(String, int)> recentEmoji;

  /// Recently used emoji names, most used first; ties favour the latest.
  List<String> get topEmoji {
    final indexed = recentEmoji.indexed.toList()
      ..sort((a, b) {
        final byCount = b.$2.$2.compareTo(a.$2.$2);
        return byCount != 0 ? byCount : b.$1.compareTo(a.$1);
      });
    return [for (final (_, (name, _)) in indexed) name];
  }

  /// Counts one more use of [name], moving it to the most recent end.
  UserPrefs withEmojiUse(String name) {
    final count = recentEmoji
        .where((e) => e.$1 == name)
        .map((e) => e.$2)
        .firstOrNull;
    final next = [
      for (final entry in recentEmoji)
        if (entry.$1 != name) entry,
      (name, (count ?? 0) + 1),
    ];
    return copyWith(
      recentEmoji: next.length > _maxRecentEmoji
          ? next.sublist(next.length - _maxRecentEmoji)
          : next,
    );
  }

  static const _maxRecentEmoji = 27;

  String get recentEmojiValue => jsonEncode([
    for (final (name, count) in recentEmoji)
      {'name': name, 'usageCount': count},
  ]);

  static List<(String, int)> _parseRecent(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final entry in decoded)
          if (entry is Map && entry['name'] is String)
            (
              entry['name'] as String,
              (entry['usageCount'] as num?)?.toInt() ?? 1,
            )
          else if (entry is String)
            (entry, 1),
      ];
    } on FormatException {
      return const [];
    }
  }

  /// Builds prefs from `category/name → value` pairs, falling back to
  /// Mattermost's defaults for anything unset.
  factory UserPrefs.fromValues(
    Map<String, String> values, {
    required String nameFormat,
  }) {
    bool flag(String key, bool fallback) {
      final raw = values[key];
      if (raw == null) return fallback;
      return raw == 'true';
    }

    final sendAll = flag('advanced_settings/send_on_ctrl_enter', false);
    final codeBlocks = flag('advanced_settings/code_block_ctrl_enter', true);
    return UserPrefs(
      clock24: flag('display_settings/use_military_time', false),
      nameFormat: nameFormat,
      compact: values['display_settings/message_display'] == 'compact',
      showAvailability: flag(
        'display_settings/availability_status_on_posts',
        true,
      ),
      linkPreviews: flag('display_settings/link_previews', true),
      collapsePreviews: flag('display_settings/collapse_previews', false),
      clickToReply: flag('display_settings/click_to_reply', true),
      centered: values['display_settings/channel_display_mode'] == 'centered',
      quickReactions: flag(
        'display_settings/one_click_reactions_enabled',
        true,
      ),
      renderEmoticons: flag('display_settings/render_emoticons_as_emoji', true),
      groupUnreads: flag('sidebar_settings/show_unread_section', false),
      dmLimit: int.tryParse(values['sidebar_settings/limit_dcs'] ?? '') ?? 40,
      ctrlEnter: sendAll
          ? CtrlEnterMode.all
          : codeBlocks
          ? CtrlEnterMode.codeBlocks
          : CtrlEnterMode.off,
      formatting: flag('advanced_settings/formatting', true),
      joinLeave: flag('advanced_settings/join_leave', true),
      scrollToNewest:
          values['advanced_settings/unread_scroll_position'] ==
          'start_from_newest',
      syncDrafts: flag('advanced_settings/sync_drafts', true),
      emailInterval:
          int.tryParse(values['notifications/email_interval'] ?? '') ?? 30,
      recentEmoji: _parseRecent(
        values.entries
            .where((e) => e.key.startsWith('recent_emojis/'))
            .map((e) => e.value)
            .firstOrNull,
      ),
    );
  }

  /// Every stored preference as `(category, name, value)`.
  List<(String, String, String)> toPreferences() => [
    ('display_settings', 'use_military_time', '$clock24'),
    ('display_settings', 'name_format', nameFormat),
    ('display_settings', 'message_display', compact ? 'compact' : 'clean'),
    ('display_settings', 'availability_status_on_posts', '$showAvailability'),
    ('display_settings', 'link_previews', '$linkPreviews'),
    ('display_settings', 'collapse_previews', '$collapsePreviews'),
    ('display_settings', 'click_to_reply', '$clickToReply'),
    (
      'display_settings',
      'channel_display_mode',
      centered ? 'centered' : 'full',
    ),
    ('display_settings', 'one_click_reactions_enabled', '$quickReactions'),
    ('display_settings', 'render_emoticons_as_emoji', '$renderEmoticons'),
    ('sidebar_settings', 'show_unread_section', '$groupUnreads'),
    ('sidebar_settings', 'limit_dcs', '$dmLimit'),
    (
      'advanced_settings',
      'send_on_ctrl_enter',
      '${ctrlEnter == CtrlEnterMode.all}',
    ),
    (
      'advanced_settings',
      'code_block_ctrl_enter',
      '${ctrlEnter == CtrlEnterMode.codeBlocks}',
    ),
    ('advanced_settings', 'formatting', '$formatting'),
    ('advanced_settings', 'join_leave', '$joinLeave'),
    (
      'advanced_settings',
      'unread_scroll_position',
      scrollToNewest ? 'start_from_newest' : 'start_from_left_off',
    ),
    ('advanced_settings', 'sync_drafts', '$syncDrafts'),
    ('notifications', 'email_interval', '$emailInterval'),
  ];

  UserPrefs copyWith({
    bool? clock24,
    String? nameFormat,
    bool? compact,
    bool? showAvailability,
    bool? linkPreviews,
    bool? collapsePreviews,
    bool? clickToReply,
    bool? centered,
    bool? quickReactions,
    bool? renderEmoticons,
    bool? groupUnreads,
    int? dmLimit,
    CtrlEnterMode? ctrlEnter,
    bool? formatting,
    bool? joinLeave,
    bool? scrollToNewest,
    bool? syncDrafts,
    int? emailInterval,
    List<(String, int)>? recentEmoji,
  }) {
    return UserPrefs(
      clock24: clock24 ?? this.clock24,
      nameFormat: nameFormat ?? this.nameFormat,
      compact: compact ?? this.compact,
      showAvailability: showAvailability ?? this.showAvailability,
      linkPreviews: linkPreviews ?? this.linkPreviews,
      collapsePreviews: collapsePreviews ?? this.collapsePreviews,
      clickToReply: clickToReply ?? this.clickToReply,
      centered: centered ?? this.centered,
      quickReactions: quickReactions ?? this.quickReactions,
      renderEmoticons: renderEmoticons ?? this.renderEmoticons,
      groupUnreads: groupUnreads ?? this.groupUnreads,
      dmLimit: dmLimit ?? this.dmLimit,
      ctrlEnter: ctrlEnter ?? this.ctrlEnter,
      formatting: formatting ?? this.formatting,
      joinLeave: joinLeave ?? this.joinLeave,
      scrollToNewest: scrollToNewest ?? this.scrollToNewest,
      syncDrafts: syncDrafts ?? this.syncDrafts,
      emailInterval: emailInterval ?? this.emailInterval,
      recentEmoji: recentEmoji ?? this.recentEmoji,
    );
  }
}
