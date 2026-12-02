import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/animated_bottom_nav.dart';
import '../widgets/stat_card.dart';
import 'incoming_orders_screen.dart';
import 'produce_inventory_screen.dart';

class FarmerDashboardScreen extends StatefulWidget {
  const FarmerDashboardScreen({super.key});

  @override
  State<FarmerDashboardScreen> createState() => _FarmerDashboardScreenState();
}

class _FarmerDashboardScreenState extends State<FarmerDashboardScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    _FarmerHomeContent(onNavigateTab: (index) => setState(() => _currentIndex = index)),
    const ProduceInventoryScreen(showBackButton: false),
    const IncomingOrdersScreen(showBackButton: false),
    const _MyFarmScreen(),
  ];

  final List<BottomNavItem> _navItems = [
    BottomNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    BottomNavItem(icon: Icons.eco_outlined, activeIcon: Icons.eco, label: 'Produce'),
    BottomNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Orders'),
    BottomNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'My Farm'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(
        index: _currentIndex,
        children: _screens,
      ),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: _navItems,
      ),
    );
  }
}

class _FarmerHomeContent extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const _FarmerHomeContent({required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
            _buildSectionHeader(context, 'Ready for tomorrow', 'View order', () => onNavigateTab(2)),
            const SizedBox(height: 10),
            _buildReadyForTomorrowCard(),
            const SizedBox(height: 24),
            _buildSectionHeader(context, 'Your produce', 'View all', () => onNavigateTab(1)),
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
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Good morning', style: AppTextStyles.bodySmall),
                const SizedBox(height: 2),
                Text('Maya', style: AppTextStyles.h2),
              ],
            ),
          ),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 22),
                Positioned(
                  right: 10,
                  top: 10,
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: AppColors.error,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.surface, width: 1.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersAlertBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => onNavigateTab(2),
          child: Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 4,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.warning,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('2 orders waiting for your reply',
                          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 2),
                      Text('1 fresh listing, 1 pre-order', style: AppTextStyles.bodySmall),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, String actionLabel, VoidCallback? onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
          InkWell(
            onTap: onTap ?? () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Farm updates feed \u2014 coming soon')),
              );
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
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: StatCard(label: 'Confirmed sales', value: 'Rs 8,600')),
              SizedBox(width: 12),
              Expanded(child: StatCard(label: 'Active orders', value: '3')),
            ],
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: StatCard(label: 'Live listings', value: '4')),
              SizedBox(width: 12),
              Expanded(child: StatCard(label: 'Followers', value: '126')),
            ],
          ),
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
          border: Border.all(color: AppColors.border),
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
            Text('Deliver: Fri 30 Oct \u00b7 7\u20139 am', style: AppTextStyles.caption),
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
            border: Border.all(color: AppColors.border),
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
}

class _MyFarmScreen extends StatelessWidget {
  const _MyFarmScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text('My Farm', style: AppTextStyles.h2),
                ],
              ),
              const SizedBox(height: 24),
              _buildFarmProfile(),
              const SizedBox(height: 24),
              _buildSectionTitle('Farm Details'),
              const SizedBox(height: 12),
              _buildFarmDetails(),
              const SizedBox(height: 24),
              _buildSectionTitle('Certifications'),
              const SizedBox(height: 12),
              _buildCertifications(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFarmProfile() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: AppColors.primaryLight.withOpacity(0.2),
            child: Icon(Icons.agriculture_outlined, size: 40, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Maya\'s Organic Farm', style: AppTextStyles.h3),
                const SizedBox(height: 4),
                Text('Lalitpur, Kathmandu Valley', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildStatChip('4.9', Icons.star_outline, AppColors.warning),
                    const SizedBox(width: 8),
                    _buildStatChip('126', Icons.people_outline, AppColors.primaryDark),
                    const SizedBox(width: 8),
                    _buildStatChip('Verified', Icons.verified_outlined, AppColors.success),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatChip(String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(value, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(title, style: AppTextStyles.h3);
  }

  Widget _buildFarmDetails() {
    final details = [
      ('Farm Size', '2.5 hectares'),
      ('Established', '2018'),
      ('Farming Type', 'Organic'),
      ('Water Source', 'Natural spring + rainwater harvesting'),
      ('Soil Type', 'Loamy, pH 6.5'),
    ];

    return Column(
      children: details.map((detail) => _buildDetailRow(detail.$1, detail.$2)).toList(),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
          ),
          Text(value, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _buildCertifications() {
    final certs = [
      ('Organic Certified', 'NOC Nepal', 'Valid until Dec 2025'),
      ('Good Agricultural Practices', 'FAO', 'Valid until Mar 2026'),
      ('Fair Trade', 'WFTO', 'Valid until Jun 2026'),
    ];

    return Column(
      children: certs.map((cert) => _buildCertCard(cert.$1, cert.$2, cert.$3)).toList(),
    );
  }

  Widget _buildCertCard(String name, String issuer, String validity) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(Icons.verified_outlined, color: AppColors.primaryDark, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                Text(issuer, style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(validity, style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Icon(Icons.check_circle, color: AppColors.success, size: 16),
            ],
          ),
        ],
      ),
    );
  }
}