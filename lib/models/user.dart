import '../core/json.dart';

class MmUser {
  const MmUser({
    required this.id,
    required this.username,
    required this.email,
    this.firstName = '',
    this.lastName = '',
    this.nickname = '',
    this.position = '',
    this.locale = 'en',
    this.roles = '',
    this.deleteAt = 0,
    this.lastPictureUpdate = 0,
    this.mfaActive = false,
    this.isBot = false,
    this.notifyProps = const {},
    this.timezone = const MmUserTimezone(),
  });

  final String id;
  final String username;
  final String email;
  final String firstName;
  final String lastName;
  final String nickname;
  final String position;
  final String locale;
  final String roles;
  final int deleteAt;
  final int lastPictureUpdate;
  final bool mfaActive;
  final bool isBot;
  final Map<String, dynamic> notifyProps;
  final MmUserTimezone timezone;

  /// First name or username — matches Slack's "Write to konon" voice.
  String get shortName {
    if (firstName.trim().isNotEmpty) return firstName.trim();
    if (nickname.trim().isNotEmpty) return nickname.trim();
    return username;
  }

  /// Mattermost `display_settings/name_format`: `username`,
  /// `nickname_full_name` or `full_name`. Set from server prefs at bootstrap.
  static String nameFormat = 'username';

  String get fullName => '$firstName $lastName'.trim();

  String get displayName {
    switch (nameFormat) {
      case 'nickname_full_name':
        if (nickname.trim().isNotEmpty) return nickname.trim();
        if (fullName.isNotEmpty) return fullName;
      case 'full_name':
        if (fullName.isNotEmpty) return fullName;
    }
    return username;
  }

  String get initials {
    final parts = displayName
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.length >= 2) {
      return (parts[0][0] + parts[1][0]).toUpperCase();
    }
    final src = displayName;
    if (src.length >= 2) return src.substring(0, 2).toUpperCase();
    return src.toUpperCase();
  }

  ColorSeed get colorSeed => ColorSeed(id);

  bool get deactivated => deleteAt > 0;

  String? get roleBadge {
    final roles = this.roles.toLowerCase();
    if (roles.contains('system_admin')) return 'SYSTEM ADMIN';
    if (roles.contains('system_user_manager')) return 'USER MANAGER';
    if (roles.contains('system_manager')) return 'SYSTEM MANAGER';
    if (roles.contains('team_admin')) return 'TEAM ADMIN';
    return null;
  }

  factory MmUser.fromJson(Map<String, dynamic> json) {
    return MmUser(
      id: json['id'] as String? ?? '',
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      position: json['position'] as String? ?? '',
      locale: json['locale'] as String? ?? 'en',
      roles: json['roles'] as String? ?? '',
      deleteAt: asInt(json['delete_at']),
      lastPictureUpdate: asInt(json['last_picture_update']),
      mfaActive: json['mfa_active'] == true,
      isBot: json['is_bot'] == true,
      notifyProps: asStringMap(json['notify_props']),
      timezone: MmUserTimezone.fromJson(json['timezone']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'email': email,
    'first_name': firstName,
    'last_name': lastName,
    'nickname': nickname,
    'position': position,
    'locale': locale,
    'roles': roles,
    'delete_at': deleteAt,
    'last_picture_update': lastPictureUpdate,
    'mfa_active': mfaActive,
    'is_bot': isBot,
    'notify_props': notifyProps,
    'timezone': timezone.toJson(),
  };
}

class MmUserTimezone {
  const MmUserTimezone({
    this.useAutomatic = true,
    this.automatic = '',
    this.manual = '',
  });

  final bool useAutomatic;
  final String automatic;
  final String manual;

  String? get iana {
    if (useAutomatic && automatic.isNotEmpty) return automatic;
    if (manual.isNotEmpty) return manual;
    if (automatic.isNotEmpty) return automatic;
    return null;
  }

  Map<String, dynamic> toJson() => {
    'useAutomaticTimezone': useAutomatic ? 'true' : 'false',
    'automaticTimezone': automatic,
    'manualTimezone': manual,
  };

  factory MmUserTimezone.fromJson(Object? raw) {
    if (raw is! Map) return const MmUserTimezone();
    final json = asStringMap(raw);
    final flag = json['useAutomaticTimezone'];
    return MmUserTimezone(
      useAutomatic: flag == true || flag == 'true' || flag == null,
      automatic: json['automaticTimezone'] as String? ?? '',
      manual: json['manualTimezone'] as String? ?? '',
    );
  }
}

class ColorSeed {
  const ColorSeed(this.id);
  final String id;

  int get hue {
    var hash = 0;
    for (final unit in id.codeUnits) {
      hash = 0x1fffffff & (hash + unit);
      hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
      hash ^= hash >> 6;
    }
    return hash.abs() % 360;
  }
}
