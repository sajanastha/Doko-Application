import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

/// Quick-contact row — call / WhatsApp / in-app message — shown as a
/// footer on produce cards and farmer profile cards.
///
/// Pattern borrowed from a reference marketplace app: a shop owner may
/// want to reach a farmer directly before fully trusting the in-app
/// ordering flow, so this gives them a fast way out to a phone call or
/// WhatsApp chat without leaving the produce card itself.
///
/// Usage:
///   AppCard(
///     child: ProduceCardContent(...),
///     footer: ContactActionRow(
///       phoneNumber: "+977 9841234567",
///       onCallTap: () {...},
///       onWhatsAppTap: () {...},
///       onMessageTap: () {...},
///     ),
///   )
class ContactActionRow extends StatelessWidget {
  final String? phoneNumber;
  final VoidCallback? onCallTap;
  final VoidCallback? onWhatsAppTap;
  final VoidCallback? onMessageTap;

  const ContactActionRow({
    super.key,
    this.phoneNumber,
    this.onCallTap,
    this.onWhatsAppTap,
    this.onMessageTap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (phoneNumber != null) ...[
          Icon(Icons.phone_outlined, size: 14, color: AppColors.textSecondary),
          const SizedBox(width: 4),
          Text(phoneNumber!, style: AppTextStyles.bodySmall),
        ],
        const Spacer(),
        _ContactIconButton(
          icon: Icons.call,
          color: AppColors.contactCall,
          onTap: onCallTap,
        ),
        const SizedBox(width: 8),
        _ContactIconButton(
          // Swap for a WhatsApp SVG/logo asset for production — using the
          // built-in chat-bubble icon here as a placeholder so this file
          // has no external asset dependency.
          icon: Icons.chat,
          color: AppColors.contactWhatsApp,
          onTap: onWhatsAppTap,
        ),
        if (onMessageTap != null) ...[
          const SizedBox(width: 8),
          _ContactIconButton(
            icon: Icons.message_outlined,
            color: AppColors.primaryDark,
            onTap: onMessageTap,
          ),
        ],
      ],
    );
  }
}

class _ContactIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _ContactIconButton({
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: color.withOpacity(0.12),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 16, color: color),
      ),
    );
  }
}
