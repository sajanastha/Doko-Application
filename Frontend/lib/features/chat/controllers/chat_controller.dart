import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_service.dart';
import '../models/chat_message_model.dart';
import '../models/conversation_model.dart';
import '../services/chat_socket.dart';

/// State for one open conversation: history, sending, and live socket updates.
class ChatController extends ChangeNotifier {
  ChatController({required this.conversation, required this.currentProfileId});

  final ConversationModel conversation;
  final int? currentProfileId;

  final ApiService _api = ApiService.instance;

  List<ChatMessageModel> _messages = [];
  bool isLoading = true;
  bool isSending = false;
  bool isConnected = false;
  bool isReconnecting = false;
  String? errorMessage;
  String? connectionError;

  ChatSocket? _socket;
  StreamSubscription<ChatSocketEvent>? _socketSubscription;
  Timer? _readTimer;
  bool _disposed = false;

  List<ChatMessageModel> get messages => List.unmodifiable(_messages);

  Future<void> initialize() async {
    await loadMessages();
    _connectSocket();
  }

  Future<void> loadMessages() async {
    isLoading = true;
    errorMessage = null;
    _safeNotify();

    try {
      final rows = await _api.listMessages(conversation.id);
      _messages = rows
          .map(ChatMessageModel.fromJson)
          .where(
            (message) =>
                message.conversationId.isEmpty ||
                message.conversationId == conversation.id,
          )
          .toList();

      // The API returns newest-first; the chat UI reads oldest-first.
      _messages.sort((a, b) {
        final aTime = a.sentAt?.millisecondsSinceEpoch ?? 0;
        final bTime = b.sentAt?.millisecondsSinceEpoch ?? 0;
        return aTime.compareTo(bTime);
      });
      _markRead();
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not load this conversation.';
    }

    isLoading = false;
    _safeNotify();
  }

  Future<String?> sendMessage(String text) async {
    final content = text.trim();
    if (content.isEmpty || isSending) return null;

    isSending = true;
    _safeNotify();
    try {
      final data = await _api.sendMessage(conversation.id, content);
      _upsert(ChatMessageModel.fromJson(data));
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Message could not be sent. Please try again.';
    } finally {
      isSending = false;
      _safeNotify();
    }
  }

  Future<void> retryConnection() async {
    connectionError = null;
    _safeNotify();
    _connectSocket();
  }

  void _connectSocket() {
    final token = _api.accessToken;
    if (token == null || token.isEmpty) {
      connectionError = 'No active session. Please log in again.';
      _safeNotify();
      return;
    }

    _socketSubscription?.cancel();
    _socket?.dispose();
    isReconnecting = true;
    _safeNotify();

    final socket = ChatSocket(
      conversationId: int.tryParse(conversation.id) ?? 0,
      token: token,
    );
    _socket = socket;
    _socketSubscription = socket.events.listen(_onSocketEvent);
    socket.connect();
  }

  void _onSocketEvent(ChatSocketEvent event) {
    if (_disposed) return;

    switch (event.type) {
      case ChatSocketEventType.connected:
        isConnected = true;
        isReconnecting = false;
        connectionError = null;
        _safeNotify();
        break;
      case ChatSocketEventType.disconnected:
        isConnected = false;
        if (!event.fatal) isReconnecting = true;
        _safeNotify();
        break;
      case ChatSocketEventType.message:
        final data = event.data;
        if (data == null) return;
        final message = ChatMessageModel.fromJson(data);
        _upsert(message);
        if (message.senderId != currentProfileId) _markRead();
        _safeNotify();
        break;
      case ChatSocketEventType.messagesRead:
        _messages = _messages
            .map((message) => message.copyWith(isRead: true))
            .toList();
        _safeNotify();
        break;
      case ChatSocketEventType.error:
        connectionError = event.message;
        isConnected = false;
        isReconnecting = !event.fatal;
        if (event.closeCode == 4401) {
          ApiService.instance.onSessionExpired?.call();
        }
        _safeNotify();
        break;
    }
  }

  void _upsert(ChatMessageModel message) {
    final index = _messages.indexWhere((existing) => existing.id == message.id);
    if (index >= 0) {
      _messages[index] = message;
      return;
    }
    _messages.add(message);
    _messages.sort((a, b) {
      final aTime = a.sentAt?.millisecondsSinceEpoch ?? 0;
      final bTime = b.sentAt?.millisecondsSinceEpoch ?? 0;
      return aTime.compareTo(bTime);
    });
  }

  void _markRead() {
    _readTimer?.cancel();
    _readTimer = Timer(const Duration(milliseconds: 400), () {
      if (_disposed) return;
      _messages = _messages
          .map((message) => message.copyWith(isRead: true))
          .toList();
      _safeNotify();
      unawaited(_api.markConversationRead(conversation.id).catchError((_) {}));
      _socket?.markRead();
    });
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _readTimer?.cancel();
    _socketSubscription?.cancel();
    _socket?.dispose();
    super.dispose();
  }
}
