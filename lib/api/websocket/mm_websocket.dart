import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

enum WsStatus { disconnected, connecting, connected, reconnecting }

class MmWsEvent {
  const MmWsEvent({
    required this.event,
    required this.data,
    this.broadcast = const {},
  });

  final String event;
  final Map<String, dynamic> data;
  final Map<String, dynamic> broadcast;

  factory MmWsEvent.fromJson(Map<String, dynamic> json) {
    return MmWsEvent(
      event: json['event'] as String? ?? '',
      data: Map<String, dynamic>.from(json['data'] as Map? ?? const {}),
      broadcast: Map<String, dynamic>.from(
        json['broadcast'] as Map? ?? const {},
      ),
    );
  }

  String get channelId {
    final raw = data['channel_id'] ?? broadcast['channel_id'];
    return raw == null ? '' : '$raw';
  }

  Map<String, dynamic>? postJson() {
    final raw = data['post'];
    if (raw is String) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    if (raw is Map) return Map<String, dynamic>.from(raw);
    return null;
  }
}

class ReconnectPolicy {
  const ReconnectPolicy({
    this.initial = const Duration(milliseconds: 400),
    this.max = const Duration(seconds: 20),
    this.factor = 1.8,
  });

  final Duration initial;
  final Duration max;
  final double factor;

  Duration delayFor(int attempt, {int jitterMs = 0}) {
    final ms = (initial.inMilliseconds * pow(factor, attempt)).round();
    final clamped = min(ms, max.inMilliseconds) + jitterMs;
    return Duration(milliseconds: clamped);
  }
}

class MattermostWebsocket {
  MattermostWebsocket({
    required this.url,
    required this.token,
    this.policy = const ReconnectPolicy(),
    this.random = const DefaultRandom(),
  });

  final String url;
  final String token;
  final ReconnectPolicy policy;
  final RandomSource random;

  final _events = StreamController<MmWsEvent>.broadcast();
  final _status = StreamController<WsStatus>.broadcast();

  Stream<MmWsEvent> get events => _events.stream;
  Stream<WsStatus> get statuses => _status.stream;

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _sub;
  Timer? _reconnectTimer;
  Timer? _helloWatchdog;
  int _attempt = 0;
  int _seq = 1;
  bool _closed = false;
  WsStatus _current = WsStatus.disconnected;

  WsStatus get status => _current;

  Future<void> connect() async {
    if (_closed) return;
    _setStatus(_attempt == 0 ? WsStatus.connecting : WsStatus.reconnecting);
    try {
      final uri = Uri.parse(url);
      _channel = IOWebSocketChannel.connect(
        uri,
        headers: {'Authorization': 'Bearer $token'},
      );
      _sub = _channel!.stream.listen(
        _onMessage,
        onError: (_) => _scheduleReconnect(),
        onDone: _scheduleReconnect,
        cancelOnError: true,
      );
      _send({
        'seq': _seq++,
        'action': 'authentication_challenge',
        'data': {'token': token},
      });
      _helloWatchdog?.cancel();
      _helloWatchdog = Timer(const Duration(seconds: 8), () {
        if (_current != WsStatus.connected) {
          _scheduleReconnect();
        }
      });
    } catch (_) {
      _scheduleReconnect();
    }
  }

  void userTyping({required String channelId, String parentId = ''}) {
    _send({
      'seq': _seq++,
      'action': 'user_typing',
      'data': {
        'channel_id': channelId,
        if (parentId.isNotEmpty) 'parent_id': parentId,
      },
    });
  }

  void _onMessage(dynamic raw) {
    Map<String, dynamic> json;
    try {
      if (raw is String) {
        json = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      } else if (raw is Map) {
        json = Map<String, dynamic>.from(raw);
      } else {
        return;
      }
    } catch (_) {
      return;
    }

    final event = json['event'] as String? ?? '';
    if (event == 'hello' || event == 'authenticated') {
      _attempt = 0;
      _helloWatchdog?.cancel();
      _setStatus(WsStatus.connected);
    }
    if (event.isNotEmpty) {
      _events.add(MmWsEvent.fromJson(json));
    }
  }

  void _send(Map<String, dynamic> payload) {
    final channel = _channel;
    if (channel == null) return;
    try {
      channel.sink.add(jsonEncode(payload));
    } catch (_) {}
  }

  void _scheduleReconnect() {
    if (_closed) return;
    _sub?.cancel();
    _sub = null;
    try {
      _channel?.sink.close();
    } catch (_) {}
    _channel = null;
    _setStatus(WsStatus.reconnecting);
    _reconnectTimer?.cancel();
    final jitter = random.nextInt(350);
    final delay = policy.delayFor(_attempt, jitterMs: jitter);
    _attempt += 1;
    _reconnectTimer = Timer(delay, connect);
  }

  void _setStatus(WsStatus next) {
    if (_current == next) return;
    _current = next;
    if (!_status.isClosed) _status.add(next);
  }

  Future<void> dispose() async {
    _closed = true;
    _reconnectTimer?.cancel();
    _helloWatchdog?.cancel();
    await _sub?.cancel();
    try {
      await _channel?.sink.close();
    } catch (_) {}
    await _events.close();
    await _status.close();
  }
}

abstract class RandomSource {
  const RandomSource();
  int nextInt(int max);
}

class DefaultRandom implements RandomSource {
  const DefaultRandom();
  @override
  int nextInt(int max) => Random().nextInt(max);
}

class SeededRandom implements RandomSource {
  SeededRandom(int seed) : _random = Random(seed);
  final Random _random;
  @override
  int nextInt(int max) => _random.nextInt(max);
}
