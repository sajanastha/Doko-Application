import 'chat_message_model.dart';

/// A farmer/business conversation from `chat.ChatConversationSerializer`.
class ConversationModel {
  final String id;
  final int? otherParticipantId;
  final String otherParticipantName;
  final String otherParticipantRole;
  final String? otherParticipantImage;
  final String productName;
  final String? orderId;
  final DateTime? updatedAt;
  final ChatMessageModel? lastMessage;
  final int unreadCount;
  final bool lastMessageIsMine;

  const ConversationModel({
    required this.id,
    required this.otherParticipantId,
    required this.otherParticipantName,
    required this.otherParticipantRole,
    required this.otherParticipantImage,
    required this.productName,
    required this.orderId,
    required this.updatedAt,
    required this.lastMessage,
    required this.unreadCount,
    required this.lastMessageIsMine,
  });

  factory ConversationModel.fromJson(
    Map<String, dynamic> json, {
    int? currentProfileId,
  }) {
    final rawOther = json['other_participant'];
    final other = rawOther is Map
        ? Map<String, dynamic>.from(rawOther)
        : const <String, dynamic>{};

    final username = (other['username'] as String?) ?? '';
    final displayName = (other['display_name'] as String?) ?? '';
    final fallbackName = username.contains('@')
        ? username.split('@').first
        : username;

    final rawLast = json['last_message'];
    final last = rawLast is Map
        ? ChatMessageModel.fromJson(Map<String, dynamic>.from(rawLast))
        : null;

    return ConversationModel(
      id: '${json['id']}',
      otherParticipantId: _asInt(other['id']),
      otherParticipantName: displayName.trim().isNotEmpty
          ? displayName
          : (fallbackName.isNotEmpty ? fallbackName : 'Chat'),
      otherParticipantRole: (other['role'] as String?) ?? '',
      otherParticipantImage: other['profile_image'] as String?,
      productName: (json['product_name'] as String?) ?? '',
      orderId: json['order'] == null ? null : '${json['order']}',
      updatedAt: _asDate(json['updated_at']),
      lastMessage: last,
      unreadCount: _asInt(json['unread_count']) ?? 0,
      lastMessageIsMine:
          currentProfileId != null &&
          last != null &&
          last.senderId == currentProfileId,
    );
  }

  String get contextLabel {
    if (productName.trim().isNotEmpty) return productName;
    if (orderId != null && orderId!.isNotEmpty) return 'Order #$orderId';
    return 'General chat';
  }

  String get lastMessagePreview {
    final message = lastMessage;
    if (message == null || message.content.trim().isEmpty) {
      return 'No messages yet';
    }
    final prefix = lastMessageIsMine ? 'You: ' : '';
    return '$prefix${message.content}';
  }

  String get timeAgo {
    final created = lastMessage?.sentAt ?? updatedAt;
    if (created == null) return '';
    final diff = DateTime.now().difference(created);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${created.day}/${created.month}/${created.year}';
  }

  static int? _asInt(dynamic value) {
    if (value is int) return value;
    return int.tryParse('$value');
  }

  static DateTime? _asDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse('$value')?.toLocal();
  }
}
