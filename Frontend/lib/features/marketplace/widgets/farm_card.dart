import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/asset_photo.dart';
import '../models/farm_model.dart';

/// Farm profile card — used both in the dashboard's horizontal "Farms
/// near you" row (narrower, compact) and the Browse screen's full-width
/// Farms list.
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 88,
                width: double.infinity,
                child: AssetPhoto(
                  names: const [
                    'cover_page',
                    'cover',
                    'coverpage',
                    'cover_photo',
                  ],
                  fallback: Container(
                    color: AppColors.surfaceMuted,
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.landscape_outlined,
                      color: AppColors.primaryLight,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              farm.name,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 12,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    farm.location,
                    style: AppTextStyles.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              farm.activeListings == 1
                  ? '1 listing'
                  : '${farm.activeListings} listings',
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}
