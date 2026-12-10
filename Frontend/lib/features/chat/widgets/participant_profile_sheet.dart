import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/models/participant_model.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../l10n/app_localizations.dart';

/// Read-only identity card for the other side of a chat or an order.
///
/// Shows only the public fields exposed by the backend, so it works the same
/// for a business looking at a farmer and a farmer looking at a shop.
class ParticipantProfileSheet extends StatelessWidget {
  final ParticipantModel participant;

  const ParticipantProfileSheet({super.key, required this.participant});

  static Future<void> show(BuildContext context, ParticipantModel participant) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ParticipantProfileSheet(participant: participant),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = _rows(context);

    return SafeArea(
      top: false,
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.background,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            _Header(participant: participant),
            const SizedBox(height: 8),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Text(
                  l10n.t('noDetailsAvailable'),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                child: Column(children: rows),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.primary),
                  ),
                  child: Text(l10n.t('close')),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _rows(BuildContext context) {
    final l10n = context.l10n;
    final rows = <Widget>[];

    void add(String label, String value) {
      if (value.trim().isEmpty) return;
      rows.add(_InfoRow(label: label, value: value.trim()));
    }

    if (participant.isBusiness) {
      add(
        l10n.t('shopName'),
        participant.companyName.isEmpty
            ? participant.displayName
            : participant.companyName,
      );
      add(l10n.t('businessType'), participant.businessType);
      add(l10n.t('location'), participant.place);
    } else {
      add(l10n.t('owner'), participant.fullName);
      add(l10n.t('district'), participant.district);
      add(l10n.t('location'), participant.address);
    }

    return rows;
  }
}

class _Header extends StatelessWidget {
  final ParticipantModel participant;

  const _Header({required this.participant});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Column(
      children: [
        const SizedBox(height: 12),
        SizedBox(
          width: 64,
          height: 64,
          child: NetworkPhoto(
            url: participant.profilePictureUrl,
            circle: true,
            fallback: Container(
              color: AppColors.surfaceMuted,
              alignment: Alignment.center,
              child: const Icon(
                Icons.person,
                size: 34,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            participant.displayName,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.h3,
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.surfaceMuted,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            participant.isBusiness ? l10n.t('business') : l10n.t('farmer'),
            style: AppTextStyles.caption.copyWith(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(child: Text(value, style: AppTextStyles.bodyMedium)),
        ],
      ),
    );
  }
}
