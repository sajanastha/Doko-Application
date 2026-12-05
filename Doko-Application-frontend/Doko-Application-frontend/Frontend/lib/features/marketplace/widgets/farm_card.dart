import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/contact_action_row.dart';
import '../models/farm_model.dart';

/// Farm profile card — used both in the dashboard's horizontal "Farms
/// near you" row (narrower, compact) and the Browse screen's full-width
/// Farms list. Wraps AppCard so it automatically gets the call/WhatsApp
/// footer row via AppCard's `footer` slot.
class FarmCard extends StatelessWidget {
  final FarmModel farm;
  final VoidCallback? onTap;
  final double? width;

  const FarmCard({super.key, required this.farm, this.onTap, this.width});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(10),
        footer: ContactActionRow(
          phoneNumber: farm.phoneNumber,
          onCallTap: () {},
          onWhatsAppTap: () {},
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Image.asset(
                farm.imageAsset,
                height: 88,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  height: 88,
                  color: AppColors.surfaceMuted,
                  child: Icon(Icons.landscape_outlined, color: AppColors.primaryLight, size: 30),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(farm.name, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(Icons.location_on_outlined, size: 12, color: AppColors.textSecondary),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(farm.location, style: AppTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.star, size: 13, color: AppColors.warning),
                const SizedBox(width: 3),
                Text(farm.rating.toStringAsFixed(1), style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(width: 10),
                Icon(Icons.people_outline, size: 13, color: AppColors.textSecondary),
                const SizedBox(width: 3),
                Text('${farm.followers}', style: AppTextStyles.bodySmall),
                const Spacer(),
                Text('${farm.activeListings} listings', style: AppTextStyles.caption),
              ],
            ),
          ],
        ),
      ),
    );
  }
}