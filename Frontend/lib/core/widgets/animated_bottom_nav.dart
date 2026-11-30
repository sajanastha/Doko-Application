import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';

class AnimatedBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavItem> items;
  final Color indicatorColor;
  final Color backgroundColor;
  final double indicatorHeight;
  final double itemHeight;

  const AnimatedBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.indicatorColor = AppColors.primaryDark,
    this.backgroundColor = AppColors.surface,
    this.indicatorHeight = 3,
    this.itemHeight = 60,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: itemHeight,
      decoration: BoxDecoration(
        color: backgroundColor,
        border: Border(
          top: BorderSide(color: AppColors.border, width: 0.6),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Stack(
        children: [
          Row(
            children: List.generate(items.length, (index) {
              final item = items[index];
              final isSelected = index == currentIndex;
              return Expanded(
                child: _NavItem(
                  item: item,
                  isSelected: isSelected,
                  onTap: () => onTap(index),
                ),
              );
            }),
          ),
          _SlidingIndicator(
            currentIndex: currentIndex,
            itemCount: items.length,
            color: indicatorColor,
            height: indicatorHeight,
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final BottomNavItem item;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.zero,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isSelected ? item.activeIcon : item.icon,
                size: 24,
                color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
              ),
              const SizedBox(height: 2),
              Text(
                item.label,
                style: AppTextStyles.caption.copyWith(
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                  color: isSelected ? AppColors.primaryDark : AppColors.textSecondary,
                  height: 1.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlidingIndicator extends StatelessWidget {
  final int currentIndex;
  final int itemCount;
  final Color color;
  final double height;

  const _SlidingIndicator({
    required this.currentIndex,
    required this.itemCount,
    required this.color,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final itemWidth = constraints.maxWidth / itemCount;
        final indicatorWidth = itemWidth * 0.5;
        final leftPosition = (currentIndex * itemWidth) + (itemWidth - indicatorWidth) / 2;

        return AnimatedPositioned(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          left: leftPosition,
          top: 0,
          child: Container(
            width: indicatorWidth,
            height: height,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(height * 2),
              ),
            ),
          ),
        );
      },
    );
  }
}

class BottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });

  const BottomNavItem.simple({
    required IconData icon,
    required String label,
  })  : this(icon: icon, activeIcon: icon, label: label);
}