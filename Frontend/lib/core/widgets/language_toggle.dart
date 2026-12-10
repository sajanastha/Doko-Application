import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../constants/app_colors.dart';
import '../localization/language_provider.dart';

/// Compact English / नेपाली switch placed at the top of both dashboards so
/// language is always one tap away. Set [onDark] when it sits over the dark
/// green header.
class LanguageToggle extends StatelessWidget {
  final bool onDark;

  const LanguageToggle({super.key, this.onDark = false});

  @override
  Widget build(BuildContext context) {
    final lang = context.watch<LanguageProvider>();

    final activeBg = onDark ? Colors.white : AppColors.primaryDark;
    final activeFg = onDark ? AppColors.primaryDark : Colors.white;
    final inactiveFg = onDark ? Colors.white : AppColors.textSecondary;
    final trackColor =
        onDark ? Colors.white.withOpacity(0.14) : AppColors.surfaceMuted;
    final borderColor = onDark ? Colors.white24 : AppColors.border;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 0.6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _Segment(
            label: 'EN',
            selected: !lang.isNepali,
            activeBg: activeBg,
            activeFg: activeFg,
            inactiveFg: inactiveFg,
            onTap: () => lang.setLanguage(LanguageProvider.english),
          ),
          _Segment(
            label: context.l10n.t('languageNepali'),
            selected: lang.isNepali,
            activeBg: activeBg,
            activeFg: activeFg,
            inactiveFg: inactiveFg,
            onTap: () => lang.setLanguage(LanguageProvider.nepali),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final Color activeBg;
  final Color activeFg;
  final Color inactiveFg;
  final VoidCallback onTap;

  const _Segment({
    required this.label,
    required this.selected,
    required this.activeBg,
    required this.activeFg,
    required this.inactiveFg,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? activeFg : inactiveFg,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
