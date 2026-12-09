import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../localization/dashboard_profile_localizations.dart';

class DashboardProfileCard extends StatelessWidget {
  final Map<String, dynamic> profile;
  final String fallbackName;
  final bool isFarmer;
  final VoidCallback onViewProfile;
  final VoidCallback onEditProfile;

  const DashboardProfileCard({
    super.key,
    required this.profile,
    required this.fallbackName,
    required this.isFarmer,
    required this.onViewProfile,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    final strings = DashboardProfileLocalizations.of(context);
    final name = _text('full_name').isNotEmpty
        ? _text('full_name')
        : fallbackName;
    final title = isFarmer ? _text('farm_name') : _text('company_name');
    final subtitle = isFarmer ? _text('district') : _text('business_type');
    final image = isFarmer ? _text('farmer_image') : _text('business_image');
    final cover = _text('cover_image');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        color: AppColors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 86,
              child: cover.isEmpty
                  ? DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppColors.primaryLight.withValues(alpha: 0.55),
                            AppColors.primaryLight.withValues(alpha: 0.12),
                          ],
                        ),
                      ),
                    )
                  : Image.network(
                      cover,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.2),
                        ),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      _ProfileAvatar(imageUrl: image, isFarmer: isFarmer),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name.isEmpty ? strings.t('profile') : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodyMedium.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            if (title.isNotEmpty || subtitle.isNotEmpty) ...[
                              const SizedBox(height: 3),
                              Text(
                                [title, subtitle]
                                    .where((value) => value.isNotEmpty)
                                    .join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                  const SizedBox(height: 10),
                  Text(
                    strings.t(isFarmer ? 'farmer' : 'business'),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      TextButton.icon(
                        onPressed: onViewProfile,
                        icon: const Icon(Icons.person_outline_rounded),
                        label: Text(strings.t('viewProfile')),
                      ),
                      TextButton.icon(
                        onPressed: onEditProfile,
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(strings.t('editProfile')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _text(String key) => (profile[key] as String? ?? '').trim();
}

class _ProfileAvatar extends StatelessWidget {
  final String imageUrl;
  final bool isFarmer;

  const _ProfileAvatar({required this.imageUrl, required this.isFarmer});

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      isFarmer ? Icons.agriculture_outlined : Icons.storefront_outlined,
      size: 30,
      color: AppColors.primaryDark,
    );
    return CircleAvatar(
      radius: 30,
      backgroundColor: AppColors.surfaceMuted,
      child: ClipOval(
        child: imageUrl.isEmpty
            ? fallback
            : Image.network(
                imageUrl,
                width: 60,
                height: 60,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}
