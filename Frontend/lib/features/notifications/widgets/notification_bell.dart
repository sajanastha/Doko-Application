import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/widgets/count_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../controllers/notification_controller.dart';

/// Dashboard header bell with the live unread-notification count.
class NotificationBell extends StatelessWidget {
  final VoidCallback onTap;

  const NotificationBell({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final count = context.select<NotificationController, int>(
      (controller) => controller.unreadCount,
    );

    return Semantics(
      button: true,
      label: context.l10n.t('notifications'),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                const Icon(
                  Icons.notifications_none_rounded,
                  color: AppColors.textPrimary,
                  size: 22,
                ),
                if (count > 0)
                  Positioned(top: 1, right: 1, child: CountBadge(count: count)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
