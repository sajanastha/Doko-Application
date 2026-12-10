import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/services/api_service.dart';

enum NotificationSocketEventType { connected, disconnected, update, error }

class NotificationSocketEvent {
  final NotificationSocketEventType type;
  final int? unreadCount;
  final Map<String, dynamic>? notification;
  final String? message;
  final bool fatal;
  final int? closeCode;

  const NotificationSocketEvent(
    this.type, {
    this.unreadCount,
    this.notification,
    this.message,
    this.fatal = false,
    this.closeCode,
  });
}

/// Authenticated live stream of the current user's notification count.
///
/// Mirrors [ChatSocket]: JWT is sent as a WebSocket subprotocol, reconnects use
/// exponential backoff, 4401 triggers one token refresh, and 4403 is fatal.
class NotificationSocket {
  NotificationSocket({required String token, this.refreshToken})
    : _token = token;

  final Future<String?> Function()? refreshToken;

  String _token;

  final StreamController<NotificationSocketEvent> _events =
      StreamController<NotificationSocketEvent>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  bool _disposed = false;
  bool _shouldReconnect = true;
  bool _authRetryUsed = false;
  int _attempt = 0;
  int? _lastCloseCode;

  Stream<NotificationSocketEvent> get events => _events.stream;
  bool get isConnected => _channel != null && _lastCloseCode == null;

  void connect() {
    if (_disposed) return;
    _shouldReconnect = true;
    _attempt = 0;
    _open();
  }

  void _open() {
    if (_disposed || !_shouldReconnect) return;
    _reconnectTimer?.cancel();

    final base = ApiService.instance.webSocketBaseUrl;
    final uri = Uri.parse('$base/ws/notifications/');

    WebSocketChannel channel;
    try {
      channel = WebSocketChannel.connect(
        uri,
        protocols: ['doko-auth.$_token'],
      );
    } catch (_) {
      _emit(
        NotificationSocketEvent(
          NotificationSocketEventType.error,
          message: 'Could not open the notification connection.',
        ),
      );
      _scheduleReconnect();
      return;
    }

    _channel = channel;
    _lastCloseCode = null;

    channel.ready
        .then((_) {
          if (_disposed || _channel != channel) {
            unawaited(channel.sink.close());
            return;
          }
          _attempt = 0;
          _authRetryUsed = false;
          _events.add(
            const NotificationSocketEvent(
              NotificationSocketEventType.connected,
            ),
          );
        })
        .catchError((Object error) {
          if (_disposed || _channel != channel) return;
          _emit(
            NotificationSocketEvent(
              NotificationSocketEventType.error,
              message: 'Notification connection failed. Retrying...',
            ),
          );
          _scheduleReconnect();
        });

    _subscription = channel.stream.listen(
      _onData,
      onError: (Object error) {
        if (_disposed) return;
        _scheduleReconnect();
      },
      onDone: () {
        if (_disposed) return;
        final code = channel.closeCode;
        _lastCloseCode = code ?? 1000;
        _emit(
          NotificationSocketEvent(
            NotificationSocketEventType.disconnected,
            closeCode: code,
          ),
        );

        if (code == 4401) {
          unawaited(_refreshAndReconnect(4401));
          return;
        }
        if (code == 4403) {
          _shouldReconnect = false;
          _emit(
            NotificationSocketEvent(
              NotificationSocketEventType.error,
              message: 'You cannot receive notifications for this account.',
              fatal: true,
              closeCode: code,
            ),
          );
          return;
        }
        _scheduleReconnect();
      },
      cancelOnError: false,
    );
  }

  Future<void> _refreshAndReconnect(int code) async {
    if (_disposed || !_shouldReconnect) return;

    final refreshToken = this.refreshToken;
    if (_authRetryUsed || refreshToken == null) {
      _stopForExpiredSession(code);
      return;
    }

    _authRetryUsed = true;
    String? token;
    try {
      token = await refreshToken();
    } catch (_) {
      token = null;
    }
    if (_disposed || !_shouldReconnect) return;
    if (token == null || token.isEmpty) {
      _stopForExpiredSession(code);
      return;
    }

    _token = token;
    _attempt = 0;
    _open();
  }

  void _stopForExpiredSession(int code) {
    _shouldReconnect = false;
    _emit(
      NotificationSocketEvent(
        NotificationSocketEventType.error,
        message: 'Your session has expired. Please log in again.',
        fatal: true,
        closeCode: code,
      ),
    );
  }

  void _onData(dynamic raw) {
    if (_disposed || raw is! String) return;
    Map<String, dynamic> payload;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return;
      payload = Map<String, dynamic>.from(decoded);
    } catch (_) {
      return;
    }

    if (payload['type'] != 'notifications.update') return;

    final rawNotification = payload['notification'];
    _events.add(
      NotificationSocketEvent(
        NotificationSocketEventType.update,
        unreadCount: (payload['unread_count'] as num?)?.toInt(),
        notification: rawNotification is Map
            ? Map<String, dynamic>.from(rawNotification)
            : null,
      ),
    );
  }

  void _scheduleReconnect() {
    if (_disposed || !_shouldReconnect) return;
    _reconnectTimer?.cancel();
    _attempt += 1;
    final seconds = math.min(30, 1 << math.min(_attempt, 4));
    _reconnectTimer = Timer(Duration(seconds: seconds), _open);
  }

  void _emit(NotificationSocketEvent event) {
    if (_disposed || _events.isClosed) return;
    _events.add(event);
  }

  Future<void> dispose() async {
    _disposed = true;
    _shouldReconnect = false;
    _reconnectTimer?.cancel();
    await _subscription?.cancel();
    _subscription = null;
    final channel = _channel;
    _channel = null;
    if (channel != null) {
      try {
        await channel.sink.close();
      } catch (_) {
        // Already closed.
      }
    }
    await _events.close();
  }
}
