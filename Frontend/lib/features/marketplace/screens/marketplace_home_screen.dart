import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../models/produce_model.dart';
import '../models/farm_model.dart';
import '../widgets/produce_card.dart';
import '../widgets/farm_card.dart';
import 'browse_screen.dart';
import 'produce_detail_screen.dart';

/// Shop owner's main dashboard/home screen.
///
/// Layout decision: rather than one long undifferentiated feed, the
/// screen is split into two distinct horizontally-scrolling sections —
/// "Fresh produce for you" first, then "Farms near you" below it on the
/// same vertical scroll. A shop owner's first instinct is "what can I
/// order right now", so produce leads; farms (a slower, relationship-
/// building action — following, calling, browsing a profile) comes
/// second. Each row scrolls independently left/right, and each section's
/// "View all" opens the full Browse screen pre-set to that tab.
class MarketplaceHomeScreen extends StatelessWidget {
  const MarketplaceHomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 16),
              _buildSearchBar(context),
              const SizedBox(height: 20),
              _buildSurplusBanner(context),
              const SizedBox(height: 20),
              _buildSectionHeader(context, 'Fresh produce for you', const BrowseScreen(initialTabIndex: 0)),
              const SizedBox(height: 12),
              _buildProduceRow(context),
              const SizedBox(height: 28),
              _buildSectionHeader(context, 'Farms near you', const BrowseScreen(initialTabIndex: 1)),
              const SizedBox(height: 12),
              _buildFarmsRow(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Good morning', style: AppTextStyles.bodySmall),
              Text('Asha', style: AppTextStyles.h2),
            ],
          ),
          Stack(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: AppColors.surfaceMuted,
                child: Icon(Icons.notifications_outlined, color: AppColors.primaryDark),
              ),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: const BoxDecoration(color: AppColors.error, shape: BoxShape.circle),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border, width: 0.6),
        ),
        child: Row(
          children: [
            Icon(Icons.search, color: AppColors.textSecondary, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text('Search produce or farmers', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
            ),
            Container(width: 1, height: 18, color: AppColors.border),
            const SizedBox(width: 8),
            Icon(Icons.location_on_outlined, color: AppColors.primaryDark, size: 16),
            const SizedBox(width: 2),
            Text('Lalitpur', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600)),
            Icon(Icons.keyboard_arrow_down, size: 16, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  /// A small, deliberately understated promo strip — not a big flashy
  /// banner, since a daily-use B2B tool should read as calm, not like a
  /// consumer shopping app chasing impulse clicks.
  Widget _buildSurplusBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surplus.withOpacity(0.10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.surplus.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.bolt, color: AppColors.surplus, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '3 surplus deals today — up to 20% off bulk orders',
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600),
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.surplus, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, Widget destination) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.h3),
          GestureDetector(
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => destination)),
            child: Row(
              children: [
                Text('View all', style: AppTextStyles.bodySmall.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                Icon(Icons.chevron_right, size: 16, color: AppColors.primaryDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProduceRow(BuildContext context) {
    return SizedBox(
      height: 198,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: demoProduce.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => ProduceCard(
          produce: demoProduce[i],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProduceDetailScreen(produce: demoProduce[i])),
          ),
        ),
      ),
    );
  }

  Widget _buildFarmsRow() {
    return SizedBox(
      height: 240,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: demoFarms.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => FarmCard(farm: demoFarms[i], width: 200, onTap: () {}),
      ),
    );
  }

  /// Cosmetic for now — wire up real IndexedStack navigation once the
  /// Orders and Account screens exist.
  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: 0,
      type: BottomNavigationBarType.fixed,
      onTap: (_) {},
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Browse'),
        BottomNavigationBarItem(icon: Icon(Icons.eco_outlined), label: 'Farmers'),
        BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Account'),
      ],
    );
  }
}