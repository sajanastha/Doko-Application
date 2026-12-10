import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../chat/controllers/conversations_controller.dart';
import '../../chat/screens/chat_screen.dart';
import '../../marketplace/screens/order_details_screen.dart';
import '../controllers/notification_controller.dart';
import '../models/notification_model.dart';

/// Full notification feed. Opened from the bell on either dashboard.
class NotificationScreen extends StatefulWidget {
  /// Fallback for order notifications without an order id: switches the
  /// dashboard to its Orders tab. Null when used outside a dashboard.
  final VoidCallback? onOpenOrders;

  const NotificationScreen({super.key, this.onOpenOrders});

  @override
  State<NotificationScreen> createState() => _NotificationScreenState();
}

class _NotificationScreenState extends State<NotificationScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<NotificationController>().start();
    });
  }

  Future<void> _refresh() async {
    await context.read<NotificationController>().load();
  }

  Future<void> _open(AppNotificationModel notification) async {
    // Optimistic: the tile flips to read immediately; the REST call runs in
    // the background so navigation is never blocked by the network.
    unawaited(context.read<NotificationController>().markRead(notification));

    if (notification.isChatMessage && notification.conversationId != null) {
      await _openConversation(notification);
      return;
    }

    if (notification.isOrderEvent) {
      final orderId = notification.orderId;
      if (orderId != null) {
        await _openOrder(orderId);
        return;
      }

      final onOpenOrders = widget.onOpenOrders;
      if (onOpenOrders != null) {
        Navigator.of(context).pop();
        onOpenOrders();
      }
    }
  }

  Future<void> _openOrder(String orderId) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => OrderDetailsScreen(orderId: orderId)),
    );
    if (!mounted) return;
    await context.read<NotificationController>().load();
  }

  Future<void> _openConversation(AppNotificationModel notification) async {
    final auth = context.read<AuthController>();
    final conversations = context.read<ConversationsController>();

    final conversation = await conversations.fetchConversationById(
      notification.conversationId!,
      currentProfileId: auth.profileId,
    );
    if (!mounted) return;

    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.errorMessage(
              conversations.actionError ??
                  context.l10n.t('couldNotStartConversation'),
            ),
          ),
        ),
      );
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(conversation: conversation)),
    );
    if (!mounted) return;
    await context.read<NotificationController>().load();
  }

  Future<void> _markAllRead() async {
    final controller = context.read<NotificationController>();
    await controller.markAllRead();
    if (!mounted) return;
    final error = controller.actionError;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? context.l10n.t('notificationsAllRead')
                : context.l10n.errorMessage(error),
          ),
          backgroundColor: error == null ? AppColors.success : AppColors.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<NotificationController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    tooltip: context.l10n.t('back'),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text(
                    context.l10n.t('notifications'),
                    style: AppTextStyles.h2,
                  ),
                  const Spacer(),
                  if (controller.unreadCount > 0)
                    TextButton(
                      onPressed: controller.isMarkingAll ? null : _markAllRead,
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryDark,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: Text(
                        context.l10n.t('markAllRead'),
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  IconButton(
                    tooltip: context.l10n.t('refresh'),
                    onPressed: controller.isLoading ? null : _refresh,
                    icon: const Icon(Icons.refresh),
                  ),
                ],
              ),
            ),
            Expanded(child: _buildBody(controller)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(NotificationController controller) {
    if (controller.isLoading && !controller.hasLoaded) {
      return const LoadingView();
    }
    if (controller.errorMessage != null && !controller.hasLoaded) {
      return ErrorView(message: controller.errorMessage!, onRetry: _refresh);
    }
    if (controller.notifications.isEmpty) {
      return RefreshableList(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 70),
            EmptyView(
              icon: Icons.notifications_none_rounded,
              title: context.l10n.t('notificationsEmptyTitle'),
              subtitle: context.l10n.t('notificationsEmptySubtitle'),
            ),
          ],
        ),
      );
    }

    return RefreshableList(
      onRefresh: _refresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: controller.notifications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final notification = controller.notifications[index];
          return _NotificationTile(
            notification: notification,
            onTap: () => _open(notification),
          );
        },
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  final AppNotificationModel notification;
  final VoidCallback onTap;

  const _NotificationTile({required this.notification, required this.onTap});

  static IconData _iconFor(String type) {
    switch (type) {
      case 'chat_message':
        return Icons.chat_bubble_outline_rounded;
      case 'order_received':
        return Icons.receipt_long_outlined;
      case 'order_accepted':
        return Icons.check_circle_outline_rounded;
      case 'order_rejected':
        return Icons.cancel_outlined;
      case 'order_completed':
        return Icons.verified_outlined;
      case 'order_cancelled':
        return Icons.remove_circle_outline_rounded;
      default:
        return Icons.notifications_none_rounded;
    }
  }

  static Color _colorFor(String type) {
    switch (type) {
      case 'chat_message':
        return AppColors.info;
      case 'order_received':
        return AppColors.primaryDark;
      case 'order_accepted':
      case 'order_completed':
        return AppColors.success;
      case 'order_rejected':
      case 'order_cancelled':
        return AppColors.error;
      default:
        return AppColors.warning;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorFor(notification.type);
    final title = context.l10n.notificationTitle(notification.type);
    final body = notification.isChatMessage
        ? notification.body.trim().isNotEmpty
              ? notification.body
              : context.l10n.t('noMessagesYet')
        : context.l10n.notificationBody(
                notification.type,
                actorName: notification.actor?.displayName,
              ) ??
              (notification.body.trim().isNotEmpty
                  ? notification.body
                  : notification.title);
    final time = context.l10n.timeAgo(notification.createdAt);

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: notification.isRead
                  ? AppColors.border
                  : color.withValues(alpha: 0.55),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  _iconFor(notification.type),
                  size: 20,
                  color: color,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.bodyMedium.copyWith(
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 8),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryDark,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    if (body.trim().isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                    if (time.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        time,
                        style: AppTextStyles.caption.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
