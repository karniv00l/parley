import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';

import '../models/models.dart';
import 'mm_exception.dart';

class MattermostApi {
  MattermostApi({
    required this.baseUrl,
    this.token,
    this.trustBadCertificates = false,
    Dio? dio,
  }) : dio =
           dio ??
           Dio(
             BaseOptions(
               baseUrl: _normalize(baseUrl),
               connectTimeout: const Duration(seconds: 12),
               receiveTimeout: const Duration(seconds: 30),
               contentType: Headers.jsonContentType,
               headers: {
                 'Accept': 'application/json',
                 if (token != null && token.isNotEmpty)
                   'Authorization': 'Bearer $token',
               },
             ),
           ) {
    this.dio.interceptors.removeImplyContentTypeInterceptor();
    final adapter = IOHttpClientAdapter();
    adapter.createHttpClient = () {
      final client = HttpClient();
      if (trustBadCertificates) {
        client.badCertificateCallback = (cert, host, port) => true;
      }
      return client;
    };
    this.dio.httpClientAdapter = adapter;
  }

  final String baseUrl;
  final String? token;
  final bool trustBadCertificates;
  final Dio dio;

  static String _normalize(String url) {
    var out = url.trim();
    if (out.endsWith('/')) out = out.substring(0, out.length - 1);
    return out;
  }

  MattermostApi copyWithToken(String nextToken) {
    return MattermostApi(
      baseUrl: baseUrl,
      token: nextToken,
      trustBadCertificates: trustBadCertificates,
    );
  }

  Future<Map<String, dynamic>> ping() async {
    final response = await dio.get<Map<String, dynamic>>('/api/v4/system/ping');
    return response.data ?? const {};
  }

  Future<ClientConfig> clientConfig() async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        '/api/v4/config/client',
        queryParameters: {'format': 'old'},
      );
      return ClientConfig.fromJson(response.data ?? const {});
    } on DioException {
      return const ClientConfig();
    }
  }

  Future<(MmUser user, String token)> login({
    required String loginId,
    required String password,
    String? mfaToken,
  }) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        '/api/v4/users/login',
        data: {
          'login_id': loginId,
          'password': password,
          if (mfaToken != null && mfaToken.isNotEmpty) 'token': mfaToken,
        },
      );
      final tokenHeader =
          response.headers.value('token') ??
          response.headers.value('Token') ??
          '';
      if (tokenHeader.isEmpty) {
        throw const MmException('Server did not return a session token.');
      }
      return (MmUser.fromJson(response.data ?? const {}), tokenHeader);
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<MmUser> me() async {
    return MmUser.fromJson(await _get('/api/v4/users/me'));
  }

  Future<List<MmTeam>> myTeams() async {
    final data = await _getList('/api/v4/users/me/teams');
    return data.map(MmTeam.fromJson).toList();
  }

  Future<List<MmChannel>> myChannels(String teamId) async {
    final data = await _getList('/api/v4/users/me/teams/$teamId/channels');
    return data.map(MmChannel.fromJson).toList();
  }

  Future<List<MmChannel>> myDirectChannels() async {
    final data = await _getList('/api/v4/users/me/channels');
    return data
        .map(MmChannel.fromJson)
        .where((c) => c.isDirect && !c.isDeleted)
        .toList();
  }

  Future<Map<String, dynamic>> myChannelMembersUnreads(String teamId) async {
    return _get('/api/v4/users/me/teams/$teamId/channels/members');
  }

  Future<List<Map<String, dynamic>>> channelMembersUnreads(
    String userId,
  ) async {
    const pageSize = 200;
    final all = <Map<String, dynamic>>[];
    for (var page = 0; ; page++) {
      final chunk = await _getList(
        '/api/v4/users/$userId/channel_members',
        query: {'page': page, 'per_page': pageSize},
      );
      all.addAll(chunk);
      if (chunk.length < pageSize) break;
    }
    return all;
  }

  Future<MmChannel> channel(String id) async {
    return MmChannel.fromJson(await _get('/api/v4/channels/$id'));
  }

  Future<MmChannel> createDirect(String userIdA, String userIdB) async {
    return MmChannel.fromJson(
      await _post('/api/v4/channels/direct', [userIdA, userIdB]),
    );
  }

  Future<void> addChannelMember({
    required String channelId,
    required String userId,
  }) async {
    await _post('/api/v4/channels/$channelId/members', {'user_id': userId});
  }

  Future<int> userLastActivity(String userId) async {
    final data = await _get('/api/v4/users/$userId/status');
    final raw = data['last_activity_at'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }

  Future<ChannelStats> channelStats(String id) async {
    return ChannelStats.fromJson(await _get('/api/v4/channels/$id/stats'));
  }

  Future<void> deletePreferences({
    required String userId,
    required List<({String category, String name})> prefs,
  }) async {
    await dio.delete(
      '/api/v4/users/$userId/preferences',
      data: [
        for (final pref in prefs)
          {'category': pref.category, 'name': pref.name},
      ],
      options: Options(contentType: Headers.jsonContentType),
    );
  }

  Future<List<MmUser>> usersByIds(List<String> ids) async {
    final unique = ids.where((id) => id.isNotEmpty).toSet().toList();
    if (unique.isEmpty) return const [];
    final out = <MmUser>[];
    for (var i = 0; i < unique.length; i += 80) {
      final chunk = unique.sublist(
        i,
        i + 80 > unique.length ? unique.length : i + 80,
      );
      try {
        final data = await _postList('/api/v4/users/ids', chunk);
        out.addAll(data.map(MmUser.fromJson));
      } catch (_) {
        for (final id in chunk) {
          try {
            out.add(MmUser.fromJson(await _get('/api/v4/users/$id')));
          } catch (_) {}
        }
      }
    }
    return out;
  }

  Future<List<String>> channelMemberIds(String channelId) async {
    final data = await _getList('/api/v4/channels/$channelId/members');
    return [
      for (final row in data)
        if ((row['user_id'] as String? ?? '').isNotEmpty)
          row['user_id'] as String,
    ];
  }

  Future<List<MmUser>> searchUsers(String term, {String? teamId}) async {
    final data = await _postList('/api/v4/users/search', {
      'term': term,
      'team_id': ?teamId,
      'allow_inactive': false,
    });
    return data.map(MmUser.fromJson).toList();
  }

  Future<List<MmChannel>> searchChannels(String teamId, String term) async {
    final data = await _postList('/api/v4/teams/$teamId/channels/search', {
      'term': term,
    });
    return data.map(MmChannel.fromJson).toList();
  }

  Future<MmPostList> channelPosts(
    String channelId, {
    int perPage = 60,
    String? before,
    String? after,
    int? since,
  }) async {
    final response = await dio.get<Map<String, dynamic>>(
      '/api/v4/channels/$channelId/posts',
      queryParameters: {
        'per_page': perPage,
        'before': ?before,
        'after': ?after,
        'since': ?since,
        'collapsedThreads': true,
        'collapsedThreadsExtended': true,
      },
    );
    return MmPostList.fromJson(response.data ?? const {});
  }

  Future<MmPostList> postsSince(String channelId, int since) async {
    return channelPosts(channelId, since: since, perPage: 200);
  }

  Future<MmPost> createPost({
    required String channelId,
    required String message,
    String? rootId,
    List<String> fileIds = const [],
    bool pending = false,
    String? pendingPostId,
  }) async {
    final data = await _post('/api/v4/posts', {
      'channel_id': channelId,
      'message': message,
      if (rootId != null && rootId.isNotEmpty) 'root_id': rootId,
      if (fileIds.isNotEmpty) 'file_ids': fileIds,
      'pending_post_id': ?pendingPostId,
      'props': {
        if (rootId != null && rootId.isNotEmpty)
          'disable_group_highlight': true,
      },
    });
    return MmPost.fromJson(data);
  }

  Future<MmPost> updatePost({
    required String id,
    required String message,
  }) async {
    final data = await _put('/api/v4/posts/$id', {
      'id': id,
      'message': message,
    });
    return MmPost.fromJson(data);
  }

  Future<void> followThread({
    required String userId,
    required String teamId,
    required String threadId,
  }) async {
    await _put(
      '/api/v4/users/$userId/teams/$teamId/threads/$threadId/following',
      const {},
    );
  }

  Future<void> unfollowThread({
    required String userId,
    required String teamId,
    required String threadId,
  }) async {
    try {
      await dio.delete(
        '/api/v4/users/$userId/teams/$teamId/threads/$threadId/following',
      );
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<MmUserThreadList> userThreads({
    required String userId,
    required String teamId,
    bool unread = false,
  }) async {
    return MmUserThreadList.fromJson(
      await _get(
        '/api/v4/users/$userId/teams/$teamId/threads',
        query: {
          'pageSize': 40,
          'extended': true,
          'deleted': false,
          if (unread) 'unread': true,
        },
      ),
    );
  }

  Future<void> markThreadRead({
    required String userId,
    required String teamId,
    required String threadId,
    required int timestamp,
  }) async {
    await _put(
      '/api/v4/users/$userId/teams/$teamId/threads/$threadId/read/$timestamp',
      const {},
    );
  }

  Future<List<MmChannelCategory>> channelCategories({
    required String userId,
    required String teamId,
  }) async {
    final data = await _get(
      '/api/v4/users/$userId/teams/$teamId/channels/categories',
    );
    final raw = data['categories'];
    if (raw is! List) return const [];
    return raw
        .whereType<Map>()
        .map((e) => MmChannelCategory.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> updateChannelNotifyProps({
    required String channelId,
    required String userId,
    required Map<String, String> props,
  }) async {
    await _put(
      '/api/v4/channels/$channelId/members/$userId/notify_props',
      props,
    );
  }

  Future<MmPostList> thread(String postId) async {
    return MmPostList.fromJson(
      await _get(
        '/api/v4/posts/$postId/thread',
        query: {
          'perPage': 64,
          'skipFetchThreads': false,
          'collapsedThreads': true,
          'collapsedThreadsExtended': true,
        },
      ),
    );
  }

  Future<void> viewChannel({
    required String userId,
    required String channelId,
    String prevChannelId = '',
  }) async {
    await dio.post(
      '/api/v4/channels/members/$userId/view',
      data: {
        'channel_id': channelId,
        if (prevChannelId.isNotEmpty) 'prev_channel_id': prevChannelId,
      },
    );
  }

  Future<void> addReaction({
    required String userId,
    required String postId,
    required String emojiName,
  }) async {
    await _post('/api/v4/reactions', {
      'user_id': userId,
      'post_id': postId,
      'emoji_name': emojiName,
    });
  }

  Future<void> removeReaction({
    required String userId,
    required String postId,
    required String emojiName,
  }) async {
    await dio.delete(
      '/api/v4/users/$userId/posts/$postId/reactions/$emojiName',
    );
  }

  Future<List<MmFileInfo>> uploadFiles({
    required String channelId,
    required List<({String path, String name})> files,
  }) async {
    final form = FormData();
    form.fields.add(MapEntry('channel_id', channelId));
    for (final file in files) {
      form.files.add(
        MapEntry(
          'files',
          await MultipartFile.fromFile(file.path, filename: file.name),
        ),
      );
    }
    final response = await dio.post<Map<String, dynamic>>(
      '/api/v4/files',
      data: form,
    );
    final info = response.data?['file_infos'];
    if (info is! List) return const [];
    return info
        .whereType<Map>()
        .map((e) => MmFileInfo.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<MmFileInfo?> fileInfo(String fileId) async {
    try {
      return MmFileInfo.fromJson(await _get('/api/v4/files/$fileId/info'));
    } catch (_) {
      return null;
    }
  }

  Future<List<int>> downloadFile(String fileId) async {
    final response = await dio.get<List<int>>(
      '/api/v4/files/$fileId',
      options: Options(responseType: ResponseType.bytes),
    );
    return response.data ?? const [];
  }

  Future<SearchResults> searchPosts({
    required String teamId,
    required String terms,
    bool isOrSearch = false,
  }) async {
    final data = await _post('/api/v4/teams/$teamId/posts/search', {
      'terms': terms,
      'is_or_search': isOrSearch,
      'include_deleted_channels': false,
    });
    final list = MmPostList.fromJson(data);
    final hits = <SearchHit>[];
    for (final id in list.order) {
      final post = list.posts[id];
      if (post != null) hits.add(SearchHit(post: post));
    }
    final fileHits = hits.where((h) => h.post.fileIds.isNotEmpty).toList();
    return SearchResults(messages: hits, filePosts: fileHits);
  }

  Future<Map<String, String>> statuses(List<String> userIds) async {
    if (userIds.isEmpty) return const {};
    final data = await _postList('/api/v4/users/status/ids', userIds);
    final out = <String, String>{};
    for (final row in data) {
      final id = row['user_id'] as String? ?? '';
      if (id.isNotEmpty) {
        out[id] = row['status'] as String? ?? 'offline';
      }
    }
    return out;
  }

  Future<void> savePreference({
    required String userId,
    required String category,
    required String name,
    required String value,
  }) async {
    await dio.put(
      '/api/v4/users/$userId/preferences',
      data: [
        {'user_id': userId, 'category': category, 'name': name, 'value': value},
      ],
      options: Options(contentType: Headers.jsonContentType),
    );
  }

  Future<List<Map<String, dynamic>>> preferences(String userId) async {
    return _getList('/api/v4/users/$userId/preferences');
  }

  Future<Map<String, dynamic>> _get(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      return response.data ?? const {};
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<List<Map<String, dynamic>>> _getList(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await dio.get<List<dynamic>>(
        path,
        queryParameters: query,
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<Map<String, dynamic>> _put(String path, Object data) async {
    try {
      final response = await dio.put<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(contentType: Headers.jsonContentType),
      );
      return response.data ?? const {};
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<Map<String, dynamic>> _post(String path, Object data) async {
    try {
      final response = await dio.post<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(contentType: Headers.jsonContentType),
      );
      return response.data ?? const {};
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  Future<List<Map<String, dynamic>>> _postList(String path, Object data) async {
    try {
      final response = await dio.post<List<dynamic>>(
        path,
        data: data,
        options: Options(contentType: Headers.jsonContentType),
      );
      return (response.data ?? const [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } on DioException catch (error) {
      throw _wrap(error);
    }
  }

  MmException _wrap(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final message =
          data['message'] as String? ??
          data['detailed_error'] as String? ??
          error.message ??
          'Request failed';
      return MmException(
        message,
        statusCode: error.response?.statusCode,
        id: data['id'] as String?,
      );
    }
    if (error.type == DioExceptionType.connectionError) {
      return const MmException(
        'Could not reach the server. Check the URL and your network.',
      );
    }
    if (error.error is HandshakeException) {
      return const MmException(
        'TLS handshake failed. Enable “Trust this host” only if you expect a self-signed certificate.',
      );
    }
    return MmException(
      error.message ?? 'Request failed',
      statusCode: error.response?.statusCode,
    );
  }

  String websocketUrl() {
    final uri = Uri.parse(_normalize(baseUrl));
    final scheme = uri.scheme == 'https' ? 'wss' : 'ws';
    final prefix = uri.path.replaceAll(RegExp(r'/+$'), '');
    return uri
        .replace(scheme: scheme, path: '$prefix/api/v4/websocket')
        .toString();
  }
}

Map<String, dynamic> decodeWsPayload(Object? raw) {
  if (raw is Map<String, dynamic>) return raw;
  if (raw is Map) return Map<String, dynamic>.from(raw);
  if (raw is String) {
    final decoded = jsonDecode(raw);
    if (decoded is Map) return Map<String, dynamic>.from(decoded);
  }
  return const {};
}
