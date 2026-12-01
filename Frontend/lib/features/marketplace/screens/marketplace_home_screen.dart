import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/animated_bottom_nav.dart';
import '../../../core/widgets/status_badge.dart';
import '../models/produce_model.dart';
import '../models/farm_model.dart';
import '../widgets/produce_card.dart';
import '../widgets/farm_card.dart';
import 'browse_screen.dart';
import 'produce_detail_screen.dart';

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    _MarketplaceHomeContent(onNavigateTab: (index) => setState(() => _currentIndex = index)),
    const BrowseScreen(initialTabIndex: 1),
    const _BusinessOrdersScreen(),
    const _BusinessAccountScreen(),
  ];

  final List<BottomNavItem> _navItems = [
    BottomNavItem(icon: Icons.storefront_outlined, activeIcon: Icons.storefront, label: 'Browse'),
    BottomNavItem(icon: Icons.eco_outlined, activeIcon: Icons.eco, label: 'Farmers'),
    BottomNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Orders'),
    BottomNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'Account'),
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

class _MarketplaceHomeContent extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const _MarketplaceHomeContent({required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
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
            _buildSectionHeader(context, 'Fresh produce for you', destination: const BrowseScreen(initialTabIndex: 0)),
            const SizedBox(height: 12),
            _buildProduceRow(context),
            const SizedBox(height: 28),
            _buildSectionHeader(context, 'Farms near you', onTap: () => onNavigateTab(1)),
            const SizedBox(height: 12),
            _buildFarmsRow(),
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
                Text('Asha', style: AppTextStyles.h2),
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

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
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

  Widget _buildSurplusBanner(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              width: 4,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.surplus,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('3 surplus deals today',
                      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text('Up to 20% off bulk orders', style: AppTextStyles.bodySmall),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title, {Widget? destination, VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
          GestureDetector(
            onTap: onTap ?? () {
              if (destination != null) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => destination));
              }
            },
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
}

class _BusinessOrdersScreen extends StatelessWidget {
  const _BusinessOrdersScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Text('My Orders', style: AppTextStyles.h2),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.filter_list_outlined),
                    onPressed: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: DefaultTabController(
                length: 4,
                child: Column(
                  children: [
                    TabBar(
                      isScrollable: true,
                      tabAlignment: TabAlignment.start,
                      labelColor: AppColors.primaryDark,
                      unselectedLabelColor: AppColors.textSecondary,
                      indicatorColor: AppColors.primaryDark,
                      indicatorWeight: 3,
                      labelStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600),
                      unselectedLabelStyle: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w500),
                      tabs: const [
                        Tab(text: 'All'),
                        Tab(text: 'Pending'),
                        Tab(text: 'Confirmed'),
                        Tab(text: 'History'),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _buildOrdersList(context, [
                            _OrderData('Fresh tomatoes', 'Maya\'s Organic Farm', '20 kg', 'Rs 1,200', 'Confirmed', BadgeType.success, 'Delivering tomorrow'),
                            _OrderData('Cauliflower', 'Sunrise Farm', '30 kg', 'Rs 2,100', 'Pending', BadgeType.info, 'Awaiting confirmation'),
                            _OrderData('Spinach', 'Green Valley Farm', '15 kg', 'Rs 900', 'Confirmed', BadgeType.success, 'Delivered today'),
                          ]),
                          _buildOrdersList(context, [
                            _OrderData('Cauliflower', 'Sunrise Farm', '30 kg', 'Rs 2,100', 'Pending', BadgeType.info, 'Awaiting confirmation'),
                          ]),
                          _buildOrdersList(context, [
                            _OrderData('Fresh tomatoes', 'Maya\'s Organic Farm', '20 kg', 'Rs 1,200', 'Confirmed', BadgeType.success, 'Delivering tomorrow'),
                            _OrderData('Spinach', 'Green Valley Farm', '15 kg', 'Rs 900', 'Confirmed', BadgeType.success, 'Delivered today'),
                          ]),
                          _buildOrdersList(context, [
                            _OrderData('Carrots', 'Hillside Farm', '25 kg', 'Rs 1,500', 'Completed', BadgeType.success, 'Delivered Oct 25'),
                            _OrderData('Potatoes', 'River Farm', '50 kg', 'Rs 3,000', 'Completed', BadgeType.success, 'Delivered Oct 20'),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrdersList(BuildContext context, List<_OrderData> orders) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined, size: 64, color: AppColors.textSecondary.withOpacity(0.5)),
            const SizedBox(height: 16),
            Text('No orders yet', style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 8),
            Text('Orders you place will appear here', style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, i) => _buildOrderCard(orders[i]),
    );
  }

  Widget _buildOrderCard(_OrderData order) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(order.produce, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    Text('${order.farm} \u00b7 ${order.quantity}', style: AppTextStyles.caption),
                  ],
                ),
              ),
              StatusBadge(label: order.status, type: order.badgeType),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(order.price, style: AppTextStyles.price.copyWith(fontSize: 16)),
              const Spacer(),
              Text(order.deliveryInfo, style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('View Details'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.primaryDark),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {},
                  icon: const Icon(Icons.message_outlined, size: 16),
                  label: const Text('Chat'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryDark,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _OrderData {
  final String produce;
  final String farm;
  final String quantity;
  final String price;
  final String status;
  final BadgeType badgeType;
  final String deliveryInfo;

  _OrderData(this.produce, this.farm, this.quantity, this.price, this.status, this.badgeType, this.deliveryInfo);
}

class _BusinessAccountScreen extends StatelessWidget {
  const _BusinessAccountScreen();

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
                  Text('Account', style: AppTextStyles.h2),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.settings_outlined),
                    onPressed: () {},
                  ),
                ],
              ),
              const SizedBox(height: 24),
              _buildShopProfile(),
              const SizedBox(height: 24),
              _buildSectionTitle('Shop Information'),
              const SizedBox(height: 12),
              _buildShopDetails(),
              const SizedBox(height: 24),
              _buildSectionTitle('Preferences'),
              const SizedBox(height: 12),
              _buildPreferences(),
              const SizedBox(height: 24),
              _buildSectionTitle('Notifications'),
              const SizedBox(height: 12),
              _buildNotifications(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildShopProfile() {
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
            child: Icon(Icons.storefront_outlined, size: 40, color: AppColors.primaryDark),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Asha Fresh Mart', style: AppTextStyles.h3),
                const SizedBox(height: 4),
                Text('Lalitpur, Kathmandu Valley', style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _buildStatChip('4.8', Icons.star_outline, AppColors.warning),
                    const SizedBox(width: 8),
                    _buildStatChip('Verified', Icons.verified_outlined, AppColors.success),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, color: AppColors.textSecondary),
            onPressed: () {},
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

  Widget _buildShopDetails() {
    final details = [
      ('Shop Name', 'Asha Fresh Mart'),
      ('Owner', 'Asha Sharma'),
      ('Phone', '+977 98XXXXXXXX'),
      ('Email', 'asha@freshmart.com'),
      ('Address', 'Lalitpur, Kathmandu Valley'),
      ('Business Type', 'Grocery / Fresh Produce'),
      ('Operating Hours', '6:00 AM \u2013 9:00 PM'),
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

  Widget _buildPreferences() {
    final prefs = [
      ('Push Notifications', true, 'Receive order updates and promotions'),
      ('Email Updates', true, 'Weekly market insights and deals'),
      ('Surplus Alerts', true, 'Get notified of nearby surplus deals'),
      ('Auto-reorder', false, 'Automatically reorder frequent items'),
    ];

    return Column(
      children: prefs.map((pref) => _buildPreferenceRow(pref.$1, pref.$2, pref.$3)).toList(),
    );
  }

  Widget _buildPreferenceRow(String title, bool value, String subtitle) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                Text(subtitle, style: AppTextStyles.caption.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: (_) {},
            activeColor: AppColors.primaryDark,
          ),
        ],
      ),
    );
  }

  Widget _buildNotifications() {
    final notifications = [
      'New order received from Maya\'s Organic Farm',
      'Surplus deal: 20% off tomatoes at Green Valley Farm',
      'Your order #1234 has been confirmed',
      'Weekly market report is ready',
    ];

    return Column(
      children: notifications.map((n) => _buildNotificationItem(n)).toList(),
    );
  }

  Widget _buildNotificationItem(String text) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.primaryLight.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.notifications_outlined, color: AppColors.primaryDark, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: AppTextStyles.bodySmall),
          ),
        ],
      ),
    );
  }
}