import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../l10n/app_localizations.dart';
import '../models/farm_model.dart';

/// Farm profile card — used both in the dashboard's horizontal "Farms
/// near you" row (narrower, compact) and the Browse screen's full-width
/// Farms list.
class FarmCard extends StatelessWidget {
  final FarmModel farm;
  final VoidCallback? onTap;
  final VoidCallback? onChat;
  final double? width;
  final String? profilePictureUrl;
  final String? coverImageUrl;

  const FarmCard({
    super.key,
    required this.farm,
    this.onTap,
    this.onChat,
    this.width,
    this.profilePictureUrl,
    this.coverImageUrl,
  });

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
                child: NetworkPhoto(
                  url: coverImageUrl,
                  fit: BoxFit.cover,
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
            Row(
              children: [
                if (profilePictureUrl != null && profilePictureUrl!.isNotEmpty)
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: ClipOval(
                      child: NetworkPhoto(
                        url: profilePictureUrl,
                        fit: BoxFit.cover,
                        fallback: Container(
                          color: AppColors.surfaceMuted,
                          alignment: Alignment.center,
                          child: Icon(
                            Icons.agriculture_outlined,
                            color: AppColors.primaryLight,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceMuted,
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      Icons.agriculture_outlined,
                      color: AppColors.primaryLight,
                      size: 16,
                    ),
                  ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        farm.name,
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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
                    ],
                  ),
                ),
                if (onChat != null)
                  Material(
                    color: AppColors.surface.withValues(alpha: 0.94),
                    shape: const CircleBorder(),
                    child: IconButton(
                      tooltip: context.l10n.t('chat'),
                      icon: const Icon(Icons.chat_bubble_outline, size: 20),
                      onPressed: onChat,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              context.l10n.listingsCount(farm.activeListings),
              style: AppTextStyles.caption,
            ),
          ],
        ),
      ),
    );
  }
}
