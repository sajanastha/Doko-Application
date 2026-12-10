import 'package:flutter/foundation.dart';

import '../../../core/services/api_service.dart';
import '../models/conversation_model.dart';

/// Loads the current user's chat conversations.
class ConversationsController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  List<ConversationModel> _conversations = [];
  bool isLoading = false;
  bool hasLoaded = false;
  String? errorMessage;
  String? actionError;

  List<ConversationModel> get conversations =>
      List.unmodifiable(_conversations);

  int get unreadCount => _conversations.fold(
    0,
    (total, conversation) => total + conversation.unreadCount,
  );

  Future<void> load({int? currentProfileId}) async {
    if (isLoading) return;
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final rows = await _api.listConversations();
      _conversations = rows
          .map(
            (row) => ConversationModel.fromJson(
              row,
              currentProfileId: currentProfileId,
            ),
          )
          .toList();
      hasLoaded = true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not load your messages.';
    }

    isLoading = false;
    notifyListeners();
  }

  Future<ConversationModel?> fetchConversationById(
    String id, {
    int? currentProfileId,
  }) async {
    actionError = null;
    try {
      final data = await _api.getConversation(id);
      final conversation = ConversationModel.fromJson(
        data,
        currentProfileId: currentProfileId,
      );
      final index = _conversations.indexWhere(
        (item) => item.id == conversation.id,
      );
      if (index >= 0) {
        _conversations[index] = conversation;
      } else {
        _conversations.insert(0, conversation);
      }
      notifyListeners();
      return conversation;
    } on ApiException catch (e) {
      actionError = e.message;
    } catch (_) {
      actionError = 'Could not load this conversation.';
    }
    notifyListeners();
    return null;
  }

  /// Creates/reuses the conversation for an order and returns it.
  Future<ConversationModel?> openOrderConversation({
    required int participantId,
    required String orderId,
    required int currentProfileId,
  }) async {
    return _create(
      participantId: participantId,
      orderId: int.tryParse(orderId),
      currentProfileId: currentProfileId,
    );
  }

  Future<ConversationModel?> openProductConversation({
    required int participantId,
    required String productId,
    required int currentProfileId,
  }) async {
    return _create(
      participantId: participantId,
      productId: int.tryParse(productId),
      currentProfileId: currentProfileId,
    );
  }

  /// Creates/reuses the general conversation for a farmer/buyer pair
  /// (no product or order attached) and returns it.
  Future<ConversationModel?> openGeneralConversation({
    required int participantId,
    required int currentProfileId,
  }) async {
    return _create(
      participantId: participantId,
      currentProfileId: currentProfileId,
    );
  }

  Future<ConversationModel?> _create({
    required int participantId,
    required int currentProfileId,
    int? productId,
    int? orderId,
  }) async {
    actionError = null;
    try {
      final data = await _api.createConversation(
        participantId: participantId,
        productId: productId,
        orderId: orderId,
      );
      final conversation = ConversationModel.fromJson(
        data,
        currentProfileId: currentProfileId,
      );
      final index = _conversations.indexWhere((c) => c.id == conversation.id);
      if (index >= 0) {
        _conversations[index] = conversation;
      } else {
        _conversations.insert(0, conversation);
      }
      notifyListeners();
      return conversation;
    } on ApiException catch (e) {
      actionError = e.message;
      notifyListeners();
      return null;
    } catch (_) {
      actionError = 'Could not start the conversation.';
      notifyListeners();
      return null;
    }
  }

  void clear() {
    _conversations = [];
    hasLoaded = false;
    errorMessage = null;
    actionError = null;
    notifyListeners();
  }

  ConversationModel? byId(String id) {
    for (final conversation in _conversations) {
      if (conversation.id == id) return conversation;
    }
    return null;
  }
}
