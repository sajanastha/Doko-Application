import 'package:flutter/material.dart';

import '../constants/app_colors.dart';

/// Small pill-shaped counter used on the notification bell and the
/// Messages bottom-nav tab. Hidden when [count] is zero.
class CountBadge extends StatelessWidget {
  final int count;
  final Color color;

  const CountBadge({
    super.key,
    required this.count,
    this.color = AppColors.error,
  });

  @override
  Widget build(BuildContext context) {
    if (count <= 0) return const SizedBox.shrink();
    final label = count > 99 ? '99+' : '$count';

    return Container(
      constraints: const BoxConstraints(minWidth: 17, minHeight: 17),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.surface, width: 1.4),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w700,
          height: 1.1,
        ),
      ),
    );
  }
}
