import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/services/api_service.dart';
import '../models/notification_model.dart';
import '../services/notification_socket.dart';

/// Loads and live-updates the current user's notifications.
class NotificationController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  final List<AppNotificationModel> _notifications = [];
  NotificationSocket? _socket;
  StreamSubscription<NotificationSocketEvent>? _subscription;

  bool _started = false;
  bool _disposed = false;
  bool isMarkingAll = false;

  int unreadCount = 0;
  bool isLoading = false;
  bool hasLoaded = false;
  String? errorMessage;
  String? actionError;

  /// Called after a fresh notification arrives over the socket so the rest
  /// of the app (chat unread badge, order lists) can refresh.
  void Function(AppNotificationModel notification)? onNewNotification;

  List<AppNotificationModel> get notifications =>
      List.unmodifiable(_notifications);

  /// Loads once, then keeps an authenticated socket open for live updates.
  Future<void> start() async {
    if (_disposed) return;
    final alreadyStarted = _started;
    _started = true;

    await load();
    if (_disposed || !_started || alreadyStarted) return;
    _connect();
  }

  Future<void> load() async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final rows = await _api.listNotifications();
      _notifications
        ..clear()
        ..addAll(rows.map(AppNotificationModel.fromJson));
      hasLoaded = true;
      unreadCount = _notifications.where((n) => !n.isRead).length;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not load your notifications.';
    }

    isLoading = false;
    notifyListeners();
  }

  /// Lightweight sync used when returning to a dashboard.
  Future<void> refreshUnreadCount() async {
    try {
      unreadCount = await _api.unreadNotificationCount();
      notifyListeners();
    } catch (_) {
      // The open socket (or next load) will correct the count.
    }
  }

  Future<void> markRead(AppNotificationModel notification) async {
    if (notification.isRead) return;

    _setReadState(notification.id, true);
    try {
      await _api.markNotificationRead(notification.id);
    } on ApiException catch (e) {
      actionError = e.message;
      _setReadState(notification.id, false);
    } catch (_) {
      actionError = 'Could not update the notification.';
      _setReadState(notification.id, false);
    }
  }

  Future<void> markAllRead() async {
    if (isMarkingAll) return;
    isMarkingAll = true;
    actionError = null;
    notifyListeners();

    final previous = List<AppNotificationModel>.from(_notifications);
    _notifications
      ..clear()
      ..addAll(previous.map((n) => n.copyWith(isRead: true)));
    unreadCount = 0;
    notifyListeners();

    try {
      await _api.markAllNotificationsRead();
    } on ApiException catch (e) {
      _restore(previous);
      actionError = e.message;
    } catch (_) {
      _restore(previous);
      actionError = 'Could not mark notifications as read.';
    }

    isMarkingAll = false;
    notifyListeners();
  }

  void _connect() {
    final token = _api.accessToken;
    if (token == null || token.isEmpty) return;

    _subscription?.cancel();
    final socket = NotificationSocket(
      token: token,
      refreshToken: _api.refreshAccessToken,
    );
    _socket = socket;
    _subscription = socket.events.listen(_onSocketEvent);
    socket.connect();
  }

  void _onSocketEvent(NotificationSocketEvent event) {
    if (_disposed) return;

    if (event.type != NotificationSocketEventType.update) return;

    if (event.unreadCount != null && event.unreadCount != unreadCount) {
      unreadCount = event.unreadCount!;
      notifyListeners();
    }

    final raw = event.notification;
    if (raw == null) return;

    final model = AppNotificationModel.fromJson(raw);
    final index = _indexOf(model.id);
    if (index >= 0) {
      _notifications[index] = model;
    } else {
      _notifications.insert(0, model);
    }
    hasLoaded = true;
    notifyListeners();
    onNewNotification?.call(model);
  }

  void _setReadState(String id, bool isRead) {
    final index = _indexOf(id);
    if (index < 0) return;
    final current = _notifications[index];
    if (current.isRead == isRead) return;

    _notifications[index] = current.copyWith(isRead: isRead);
    unreadCount += isRead ? -1 : 1;
    if (unreadCount < 0) unreadCount = 0;
    notifyListeners();
  }

  void _restore(List<AppNotificationModel> previous) {
    _notifications
      ..clear()
      ..addAll(previous);
    unreadCount = previous.where((n) => !n.isRead).length;
  }

  int _indexOf(String id) {
    return _notifications.indexWhere((n) => n.id == id);
  }

  /// Stops live updates without dropping the loaded list.
  void stop() {
    _started = false;
    _subscription?.cancel();
    _subscription = null;
    _socket?.dispose();
    _socket = null;
  }

  void clear() {
    stop();
    _notifications.clear();
    unreadCount = 0;
    hasLoaded = false;
    errorMessage = null;
    actionError = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    stop();
    super.dispose();
  }
}
