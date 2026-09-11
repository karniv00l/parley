import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/websocket/mm_websocket.dart';

class WsViewState {
  const WsViewState({
    this.status = WsStatus.disconnected,
    this.lastConnectedAt,
  });

  final WsStatus status;
  final DateTime? lastConnectedAt;

  bool get degraded =>
      status == WsStatus.reconnecting || status == WsStatus.connecting;
  bool get connected => status == WsStatus.connected;

  String get label => switch (status) {
    WsStatus.connected => 'Connected',
    WsStatus.connecting => 'Connecting…',
    WsStatus.reconnecting => 'Reconnecting…',
    WsStatus.disconnected => 'Offline',
  };
}

class ConnectionController extends Notifier<WsViewState> {
  @override
  WsViewState build() => const WsViewState();

  void setStatus(WsStatus status) {
    state = WsViewState(
      status: status,
      lastConnectedAt: status == WsStatus.connected
          ? DateTime.now()
          : state.lastConnectedAt,
    );
  }
}
