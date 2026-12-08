import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../../core/services/api_service.dart';

enum ChatSocketEventType {
  connected,
  disconnected,
  message,
  messagesRead,
  error,
}

class ChatSocketEvent {
  final ChatSocketEventType type;
  final Map<String, dynamic>? data;
  final String? message;
  final bool fatal;
  final int? closeCode;

  const ChatSocketEvent(
    this.type, {
    this.data,
    this.message,
    this.fatal = false,
    this.closeCode,
  });
}

/// Authenticated WebSocket connection for one conversation.
///
/// The backend accepts the JWT as `?token=<access>` for native clients, which
/// is exactly what this client sends. Reconnects use exponential backoff and
/// stop permanently on 4401/4403/4404 (auth, permission, missing chat).
class ChatSocket {
  ChatSocket({required this.conversationId, required this.token});

  final int conversationId;
  final String token;

  final StreamController<ChatSocketEvent> _events =
      StreamController<ChatSocketEvent>.broadcast();

  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _reconnectTimer;
  bool _disposed = false;
  bool _shouldReconnect = true;
  int _attempt = 0;
  int? _lastCloseCode;

  Stream<ChatSocketEvent> get events => _events.stream;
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
    final uri = Uri.parse('$base/ws/chat/conversations/$conversationId/')
        .replace(queryParameters: {'token': token});

    WebSocketChannel channel;
    try {
      channel = WebSocketChannel.connect(uri);
    } catch (error) {
      _emit(
        ChatSocketEvent(
          ChatSocketEventType.error,
          message: 'Could not open the chat connection.',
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
          _events.add(const ChatSocketEvent(ChatSocketEventType.connected));
        })
        .catchError((Object error) {
          if (_disposed || _channel != channel) return;
          _emit(
            ChatSocketEvent(
              ChatSocketEventType.error,
              message: 'Chat connection failed. Retrying...',
            ),
          );
          _scheduleReconnect();
        });

    _subscription = channel.stream.listen(
      _onData,
      onError: (Object error) {
        if (_disposed) return;
        _emit(
          ChatSocketEvent(
            ChatSocketEventType.error,
            message: 'Chat connection lost. Reconnecting...',
          ),
        );
        _scheduleReconnect();
      },
      onDone: () {
        if (_disposed) return;
        final code = channel.closeCode;
        _lastCloseCode = code ?? 1000;
        _emit(
          ChatSocketEvent(ChatSocketEventType.disconnected, closeCode: code),
        );

        if (code == 4401 || code == 4403 || code == 4404) {
          _shouldReconnect = false;
          _emit(
            ChatSocketEvent(
              ChatSocketEventType.error,
              message: code == 4401
                  ? 'Your session has expired. Please log in again.'
                  : 'You cannot open this conversation.',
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

    switch (payload['type']) {
      case 'chat.message':
        final message = payload['message'];
        if (message is Map) {
          _events.add(
            ChatSocketEvent(
              ChatSocketEventType.message,
              data: Map<String, dynamic>.from(message),
            ),
          );
        }
        break;
      case 'chat.messages_read':
        _events.add(
          ChatSocketEvent(ChatSocketEventType.messagesRead, data: payload),
        );
        break;
      case 'chat.error':
        _emit(
          ChatSocketEvent(
            ChatSocketEventType.error,
            message: (payload['detail'] as String?) ?? 'Chat error.',
          ),
        );
        break;
    }
  }

  bool sendMessage(String content) {
    final sink = _channel?.sink;
    if (sink == null || _lastCloseCode != null) return false;
    try {
      sink.add(jsonEncode({'type': 'chat.message', 'content': content}));
      return true;
    } catch (_) {
      return false;
    }
  }

  void markRead() {
    final sink = _channel?.sink;
    if (sink == null || _lastCloseCode != null) return;
    try {
      sink.add(jsonEncode({'type': 'chat.read'}));
    } catch (_) {
      // REST mark-read is the reliable fallback used by the controller.
    }
  }

  void _scheduleReconnect() {
    if (_disposed || !_shouldReconnect) return;
    _reconnectTimer?.cancel();
    _attempt += 1;
    final seconds = math.min(30, 1 << math.min(_attempt, 4));
    _reconnectTimer = Timer(Duration(seconds: seconds), _open);
  }

  void _emit(ChatSocketEvent event) {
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
