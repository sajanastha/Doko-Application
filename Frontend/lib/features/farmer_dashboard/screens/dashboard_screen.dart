import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../widgets/stat_card.dart';
import 'incoming_orders_screen.dart';
import 'produce_inventory_screen.dart';

/// Farmer's main dashboard.
///
/// Section order is deliberate, not decorative — top to bottom follows
/// urgency, not vanity:
///   1. Greeting + notifications
///   2. "Orders need your response" alert — the single most
///      time-sensitive item on this screen. A shop owner's standing
///      order has a nightly cut-off (Section 1.5); an unanswered order
///      directly costs the farmer a sale, so this sits above even the
///      sales stats.
///   3. This week's stats — overview numbers, useful but not actionable
///      right now, so they come after the thing that actually needs a tap.
///   4. "Ready for tomorrow" — tomorrow's confirmed deliveries, i.e. what
///      needs physical preparation today.
///   5. "Your produce" — inventory management, lower urgency than orders
///      or tomorrow's prep, but still a frequent daily task.
///   6. Latest farm update — the social/engagement feature (status
///      posts followers see), placed last since it affects relationship-
///      building, not today's operations.
class FarmerDashboardScreen extends StatelessWidget {
  const FarmerDashboardScreen({super.key});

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
              _buildOrdersAlertBanner(context),
              const SizedBox(height: 20),
              _buildSectionTitle('This week'),
              const SizedBox(height: 10),
              _buildStatsRow(),
              const SizedBox(height: 24),
              _buildSectionHeader(context, 'Ready for tomorrow', 'View order', const IncomingOrdersScreen()),
              const SizedBox(height: 10),
              _buildReadyForTomorrowCard(),
              const SizedBox(height: 24),
              _buildSectionHeader(context, 'Your produce', 'View all', const ProduceInventoryScreen()),
              const SizedBox(height: 10),
              _buildProduceRow(),
              const SizedBox(height: 24),
              _buildSectionHeader(context, 'Latest farm update', 'All updates', null),
              const SizedBox(height: 10),
              _buildFarmUpdateCard(),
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
              Text('Hello', style: AppTextStyles.bodySmall),
              Text('Maya', style: AppTextStyles.h2),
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

  /// The highest-priority element on the screen, placed directly under
  /// the greeting — see the class-level comment for the reasoning.
  Widget _buildOrdersAlertBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IncomingOrdersScreen())),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryDark,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), shape: BoxShape.circle),
                child: const Icon(Icons.notifications_active_outlined, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('2 orders need your response', style: AppTextStyles.bodyMedium.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                    Text('1 fresh listing · 1 pre-order', style: AppTextStyles.caption.copyWith(color: Colors.white70)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title, style: AppTextStyles.h3),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, String actionLabel, Widget? destination) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.h3),
          InkWell(
            onTap: () {
              if (destination != null) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => destination));
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Farm updates feed \u2014 coming soon')),
                );
              }
            },
            child: Row(
              children: [
                Text(actionLabel, style: AppTextStyles.bodySmall.copyWith(color: AppColors.primaryDark, fontWeight: FontWeight.w600)),
                Icon(Icons.chevron_right, size: 16, color: AppColors.primaryDark),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsRow() {
    return SizedBox(
      height: 110,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: const [
          StatCard(label: 'Confirmed sales', value: 'Rs 8,600', icon: Icons.payments_outlined),
          SizedBox(width: 12),
          StatCard(label: 'Active orders', value: '3', icon: Icons.receipt_long_outlined),
          SizedBox(width: 12),
          StatCard(label: 'Live listings', value: '4', icon: Icons.eco_outlined),
          SizedBox(width: 12),
          StatCard(label: 'Followers', value: '126', icon: Icons.people_outline),
        ],
      ),
    );
  }

  Widget _buildReadyForTomorrowCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border, width: 0.6),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.storefront_outlined, size: 16, color: AppColors.primaryDark),
                const SizedBox(width: 6),
                Text('Asha Fresh Mart', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('Confirmed', style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 6),
            Text('20 kg tomatoes + 10 bunches spinach', style: AppTextStyles.bodySmall),
            const SizedBox(height: 4),
            Text('Deliver: Fri 30 Oct · 7–9 am', style: AppTextStyles.caption),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: Text('Rs 1,700', style: AppTextStyles.price),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProduceRow() {
    // Placeholder tiles — swap for real ProduceModel data wired to the
    // farmer's own listings once the inventory feature is connected.
    final items = ['Fresh tomatoes', 'Local spinach', 'White radish', 'Cauliflower'];
    return SizedBox(
      height: 100,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) => Container(
          width: 130,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border, width: 0.6),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.eco_outlined, color: AppColors.primaryLight, size: 20),
              const Spacer(),
              Text(items[i], style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFarmUpdateCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fresh start to the day', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(
                    'Tomatoes and spinach picked this morning, ready for tomorrow\u2019s deliveries.',
                    style: AppTextStyles.caption,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(Icons.image_outlined, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: 0,
      type: BottomNavigationBarType.fixed,
      onTap: (_) {},
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home_outlined), label: 'Home'),
        BottomNavigationBarItem(icon: Icon(Icons.eco_outlined), label: 'Produce'),
        BottomNavigationBarItem(icon: Icon(Icons.receipt_long_outlined), label: 'Orders'),
        BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'My Farm'),
      ],
    );
  }
}