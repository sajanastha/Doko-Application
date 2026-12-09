/// One chat message from `chat.ChatMessageSerializer`.
class ChatMessageModel {
  final String id;
  final String conversationId;
  final int? senderId;
  final String senderName;
  final String senderRole;
  final String content;
  final DateTime? sentAt;
  final bool isRead;

  const ChatMessageModel({
    required this.id,
    required this.conversationId,
    required this.senderId,
    required this.senderName,
    required this.senderRole,
    required this.content,
    required this.sentAt,
    required this.isRead,
  });

  factory ChatMessageModel.fromJson(Map<String, dynamic> json) {
    final rawSender = json['sender'];
    final sender = rawSender is Map
        ? Map<String, dynamic>.from(rawSender)
        : const <String, dynamic>{};

    final username = (sender['username'] as String?) ?? '';
    final displayName = (sender['display_name'] as String?) ?? '';
    final fallbackName = username.contains('@')
        ? username.split('@').first
        : username;

    return ChatMessageModel(
      id: '${json['id']}',
      conversationId: '${json['conversation']}',
      senderId: _asInt(json['sender_id'] ?? sender['id']),
      senderName: displayName.trim().isNotEmpty ? displayName : fallbackName,
      senderRole: (sender['role'] as String?) ?? '',
      content: (json['content'] as String?) ?? '',
      sentAt: _asDate(json['sent_at'] ?? json['created_at']),
      isRead: (json['is_read'] as bool?) ?? json['read_at'] != null,
    );
  }

  bool isMine(int? profileId) => senderId != null && senderId == profileId;

  ChatMessageModel copyWith({bool? isRead}) {
    return ChatMessageModel(
      id: id,
      conversationId: conversationId,
      senderId: senderId,
      senderName: senderName,
      senderRole: senderRole,
      content: content,
      sentAt: sentAt,
      isRead: isRead ?? this.isRead,
    );
  }

  String get timeLabel {
    final value = sentAt;
    if (value == null) return '';
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final minute = value.minute.toString().padLeft(2, '0');
    final suffix = value.hour < 12 ? 'AM' : 'PM';
    return '$hour:$minute $suffix';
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
