import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../l10n/app_localizations.dart';
import '../models/produce_model.dart';
import 'produce_photo.dart';

/// Compact produce card used in horizontal scroll rows (dashboard) and in
/// the Browse screen's product grid. Image bleeds to the card's top
/// corners (built standalone rather than wrapped in AppCard, since AppCard
/// always pads its child — a full-bleed image needs to sit flush at the top).
class ProduceCard extends StatelessWidget {
  final ProduceModel produce;
  final VoidCallback? onTap;
  final double width;

  const ProduceCard({
    super.key,
    required this.produce,
    this.onTap,
    this.width = 152,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 0.6),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0D000000),
              blurRadius: 6,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(16),
                  ),
                  child: ProducePhoto(
                    produce: produce,
                    height: 96,
                    width: double.infinity,
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produce.name,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    produce.farmName,
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.l10n.moneyPerUnit(
                      produce.pricePerUnit,
                      produce.unit,
                    ),
                    style: AppTextStyles.price.copyWith(fontSize: 14),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.stock(produce.availableQuantity, produce.unit),
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
