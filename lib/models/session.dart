import 'user.dart';

class ParleySession {
  const ParleySession({
    required this.baseUrl,
    required this.token,
    required this.user,
    this.trustBadCertificates = false,
    this.demo = false,
  });

  final String baseUrl;
  final String token;
  final MmUser user;
  final bool trustBadCertificates;
  final bool demo;

  String get normalizedUrl {
    var url = baseUrl.trim();
    if (url.endsWith('/')) url = url.substring(0, url.length - 1);
    return url;
  }

  /// True only when [url] is on this server (same scheme, host and port), so
  /// the session token is never attached to look-alike or third-party hosts.
  bool isServerUrl(String url) {
    final target = Uri.tryParse(url);
    final server = Uri.tryParse(normalizedUrl);
    if (target == null || server == null || !target.hasAuthority) return false;
    return target.scheme == server.scheme &&
        target.host.toLowerCase() == server.host.toLowerCase() &&
        target.port == server.port;
  }

  String fileUrl(String fileId) => '$normalizedUrl/api/v4/files/$fileId';

  String filePreviewUrl(String fileId) =>
      '$normalizedUrl/api/v4/files/$fileId/preview';

  String fileThumbnailUrl(String fileId) =>
      '$normalizedUrl/api/v4/files/$fileId/thumbnail';

  String avatarUrl(String userId, {int lastPictureUpdate = 0}) {
    return '$normalizedUrl/api/v4/users/$userId/image?_=+$lastPictureUpdate';
  }

  Map<String, dynamic> toJson({bool includeToken = true}) => {
    'baseUrl': baseUrl,
    if (includeToken) 'token': token,
    'user': user.toJson(),
    'trustBadCertificates': trustBadCertificates,
    'demo': demo,
  };

  factory ParleySession.fromJson(Map<String, dynamic> json) {
    return ParleySession(
      baseUrl: json['baseUrl'] as String? ?? '',
      token: json['token'] as String? ?? '',
      user: MmUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
      trustBadCertificates: json['trustBadCertificates'] == true,
      demo: json['demo'] == true,
    );
  }

  static ParleySession demoSession(MmUser user) {
    return ParleySession(
      baseUrl: 'https://demo.parley.local',
      token: 'demo',
      user: user,
      demo: true,
    );
  }
}

class ClientConfig {
  const ClientConfig({
    this.siteName = 'Mattermost',
    this.enableMultifactorAuthentication = false,
    this.collapsedThreads = 'always_on',
    this.version = '',
    this.teammateNameDisplay = 'username',
    this.lockTeammateNameDisplay = false,
  });

  final String siteName;
  final bool enableMultifactorAuthentication;
  final String collapsedThreads;
  final String version;
  final String teammateNameDisplay;
  final bool lockTeammateNameDisplay;

  bool get threadsEnabled => collapsedThreads != 'disabled';

  factory ClientConfig.fromJson(Map<String, dynamic> json) {
    String read(List<String> keys, [String fallback = '']) {
      for (final key in keys) {
        final value = json[key];
        if (value is String && value.isNotEmpty) return value;
      }
      return fallback;
    }

    bool flag(List<String> keys) {
      for (final key in keys) {
        final value = json[key];
        if (value == true || value == 'true') return true;
      }
      return false;
    }

    return ClientConfig(
      siteName: read(['SiteName', 'siteName'], 'Mattermost'),
      enableMultifactorAuthentication: flag([
        'EnableMultifactorAuthentication',
        'EnableMfa',
      ]),
      collapsedThreads: read([
        'CollapsedThreads',
        'collapsedThreads',
      ], 'always_on'),
      version: read(['Version', 'version']),
      teammateNameDisplay: read(['TeammateNameDisplay'], 'username'),
      lockTeammateNameDisplay: flag(['LockTeammateNameDisplay']),
    );
  }
}
