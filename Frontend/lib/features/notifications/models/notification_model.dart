import '../../../core/models/participant_model.dart';

/// One row from the Django `notifications.Notification` API.
class AppNotificationModel {
  final String id;
  final String type;
  final String title;
  final String body;
  final bool isRead;
  final DateTime? createdAt;
  final String? orderId;
  final String? conversationId;
  final ParticipantModel? actor;

  const AppNotificationModel({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    required this.orderId,
    required this.conversationId,
    required this.actor,
  });

  factory AppNotificationModel.fromJson(Map<String, dynamic> json) {
    final rawActor = json['actor'];
    final actor = rawActor is Map
        ? ParticipantModel.fromJson(Map<String, dynamic>.from(rawActor))
        : null;

    return AppNotificationModel(
      id: '${json['id']}',
      type: (json['type'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      isRead: json['is_read'] == true,
      createdAt: _asDate(json['created_at']),
      orderId: json['order'] == null ? null : '${json['order']}',
      conversationId: json['conversation'] == null
          ? null
          : '${json['conversation']}',
      actor: actor,
    );
  }

  bool get isChatMessage => type == 'chat_message';

  bool get isOrderEvent => type.startsWith('order_');

  AppNotificationModel copyWith({bool? isRead}) {
    return AppNotificationModel(
      id: id,
      type: type,
      title: title,
      body: body,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
      orderId: orderId,
      conversationId: conversationId,
      actor: actor,
    );
  }

  static DateTime? _asDate(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse('$value')?.toLocal();
  }
}
