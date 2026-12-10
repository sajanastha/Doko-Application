import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import 'count_badge.dart';

/// Bottom navigation bar shared by the farmer and business dashboards.
///
/// Selected tab: green top indicator + green filled icon + green label.
/// Unselected tabs: muted grey.
///
/// Notes on the old "dark line" bug:
///  * The old bar painted a black box-shadow above itself, which showed up as
///    a faint dark line along the top edge. It now uses a solid 1px border.
///  * The old bar had a fixed height and ignored the system gesture/nav-bar
///    inset, so the system bar was drawn over the bottom of the icons. The
///    bar now pads itself by the bottom inset and paints its own background
///    underneath it.
class AnimatedBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<BottomNavItem> items;
  final Color activeColor;
  final Color inactiveColor;
  final Color backgroundColor;
  final double indicatorHeight;
  final double itemHeight;

  const AnimatedBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
    this.activeColor = AppColors.primaryDark,
    this.inactiveColor = AppColors.textSecondary,
    this.backgroundColor = AppColors.surface,
    this.indicatorHeight = 3,
    this.itemHeight = 58,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewPadding.bottom;

    return Container(
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: BoxDecoration(
        color: backgroundColor,
        border: const Border(
          top: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      child: SizedBox(
        height: itemHeight,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final itemWidth = constraints.maxWidth / items.length;
            final indicatorWidth = itemWidth * 0.45;
            final left =
                currentIndex * itemWidth + (itemWidth - indicatorWidth) / 2;

            return Stack(
              children: [
                // Sliding top indicator
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOutCubic,
                  left: left,
                  top: 0,
                  width: indicatorWidth,
                  height: indicatorHeight,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: activeColor,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(indicatorHeight),
                      ),
                    ),
                  ),
                ),
                // Items
                Row(
                  children: List.generate(items.length, (index) {
                    return Expanded(
                      child: _NavItem(
                        item: items[index],
                        isSelected: index == currentIndex,
                        activeColor: activeColor,
                        inactiveColor: inactiveColor,
                        onTap: () => onTap(index),
                      ),
                    );
                  }),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final BottomNavItem item;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveColor;
  final VoidCallback onTap;

  const _NavItem({
    required this.item,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = isSelected ? activeColor : inactiveColor;

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        splashColor: activeColor.withValues(alpha: 0.08),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Animate icon + label colour together so both turn green
              // at the same moment as the indicator slides in.
              TweenAnimationBuilder<Color?>(
                tween: ColorTween(end: color),
                duration: const Duration(milliseconds: 200),
                builder: (context, animated, _) {
                  final c = animated ?? color;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(
                            isSelected ? item.activeIcon : item.icon,
                            size: 23,
                            color: c,
                          ),
                          if (item.badgeCount > 0)
                            Positioned(
                              top: -5,
                              right: -9,
                              child: CountBadge(count: item.badgeCount),
                            ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.caption.copyWith(
                          fontWeight: isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: c,
                          height: 1.2,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BottomNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final int badgeCount;

  const BottomNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    this.badgeCount = 0,
  }) : assert(badgeCount >= 0);

  const BottomNavItem.simple({
    required IconData icon,
    required String label,
    int badgeCount = 0,
  }) : this(icon: icon, activeIcon: icon, label: label, badgeCount: badgeCount);

  BottomNavItem copyWith({int? badgeCount}) => BottomNavItem(
    icon: icon,
    activeIcon: activeIcon,
    label: label,
    badgeCount: badgeCount ?? this.badgeCount,
  );
}
