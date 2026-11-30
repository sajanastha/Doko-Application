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

  final List<Widget> _screens = [
    const _FarmerHomeContent(),
    const ProduceInventoryScreen(showBackButton: false),
    const IncomingOrdersScreen(showBackButton: false),
    const _MyFarmScreen(),
  ];

  final List<BottomNavItem> _navItems = [
    BottomNavItem.simple(icon: Icons.home_outlined, label: 'Home'),
    BottomNavItem.simple(icon: Icons.eco_outlined, label: 'Produce'),
    BottomNavItem.simple(icon: Icons.receipt_long_outlined, label: 'Orders'),
    BottomNavItem.simple(icon: Icons.person_outline, label: 'My Farm'),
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
  const _FarmerHomeContent();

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
        border: Border.all(color: AppColors.border, width: 0.6),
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
        border: Border.all(color: AppColors.border, width: 0.6),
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