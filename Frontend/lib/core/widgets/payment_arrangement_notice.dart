import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../../l10n/app_localizations.dart';

class PaymentArrangementNotice extends StatelessWidget {
  final VoidCallback? onArrangeOnlinePayment;

  const PaymentArrangementNotice({super.key, this.onArrangeOnlinePayment});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.payments_outlined,
                size: 19,
                color: AppColors.primaryDark,
              ),
              const SizedBox(width: 8),
              Text(
                l10n.t('paymentArrangement'),
                style: AppTextStyles.bodyMedium.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(l10n.t('cashAfterDelivery'), style: AppTextStyles.bodySmall),
          const SizedBox(height: 4),
          Text(
            l10n.t('onlinePaymentThroughChat'),
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (onArrangeOnlinePayment != null) ...[
            const SizedBox(height: 6),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onArrangeOnlinePayment,
                icon: const Icon(Icons.chat_bubble_outline, size: 17),
                label: Text(l10n.t('arrangeOnlinePayment')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
