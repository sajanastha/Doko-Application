import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

class SegmentedOption {
  final IconData icon;
  final String label;
  const SegmentedOption({required this.icon, required this.label});
}

/// Generic pill-style segmented toggle — used for the Products/Farms
/// switch on the Browse screen. (The registration screen's Shop
/// owner/Farmer toggle currently uses its own local version; this is the
/// shared one for anywhere else a 2-option switch is needed.)
class SegmentedToggle extends StatelessWidget {
  final List<SegmentedOption> options;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const SegmentedToggle({
    super.key,
    required this.options,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: List.generate(options.length, (i) {
          final selected = i == selectedIndex;
          return Expanded(
            child: InkWell(
              onTap: () => onChanged(i),
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: selected ? AppColors.primaryDark : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      options[i].icon,
                      size: 16,
                      color: selected
                          ? AppColors.textOnDark
                          : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      options[i].label,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: selected
                            ? AppColors.textOnDark
                            : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
