import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/animated_bottom_nav.dart';
import '../../../core/widgets/state_views.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../marketplace/controllers/orders_controller.dart';
import '../../marketplace/controllers/products_controller.dart';
import '../../marketplace/models/order_model.dart';
import '../widgets/farm_profile_view.dart';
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
    _FarmerHomeContent(onNavigateTab: _onTabTap),
    const ProduceInventoryScreen(showBackButton: false),
    const IncomingOrdersScreen(showBackButton: false),
    FarmProfileView(onOpenOrders: () => _onTabTap(2)),
  ];

  final List<BottomNavItem> _navItems = [
    BottomNavItem(icon: Icons.home_outlined, activeIcon: Icons.home, label: 'Home'),
    BottomNavItem(icon: Icons.eco_outlined, activeIcon: Icons.eco, label: 'Produce'),
    BottomNavItem(icon: Icons.receipt_long_outlined, activeIcon: Icons.receipt_long, label: 'Orders'),
    BottomNavItem(icon: Icons.person_outline, activeIcon: Icons.person, label: 'My Farm'),
  ];

  @override
  void initState() {
    super.initState();
    // Load this farmer's data from the backend once the screen is up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAll();
    });
  }

  void _refreshAll() {
    context.read<ProductsController>().loadMyProducts();
    context.read<OrdersController>().loadIncoming();
  }

  void _onTabTap(int index) {
    setState(() => _currentIndex = index);
    // Keep the numbers fresh whenever a tab is opened.
    if (index == 0) _refreshAll();
    if (index == 1) context.read<ProductsController>().loadMyProducts();
    if (index == 2) context.read<OrdersController>().loadIncoming();
  }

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
        onTap: _onTabTap,
        items: _navItems,
      ),
    );
  }
}

class _FarmerHomeContent extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const _FarmerHomeContent({required this.onNavigateTab});

  static String _rs(double v) {
    final s = v.round().toString();
    final buf = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) buf.write(',');
      buf.write(s[i]);
    }
    return 'Rs $buf';
  }

  @override
  Widget build(BuildContext context) {
    final name = context.watch<AuthController>().displayName;
    final orders = context.watch<OrdersController>();
    final products = context.watch<ProductsController>();

    final pending = orders.incoming.where((o) => o.isPending).toList();
    final accepted = orders.incoming.where((o) => o.isAccepted).toList();
    final sales = orders.incoming.where((o) => o.countsAsSale).fold<double>(0, (sum, o) => sum + o.totalPrice);
    final liveListings = products.myProducts.where((p) => p.isActive).length;

    return SafeArea(
      child: RefreshableList(
        onRefresh: () async {
          await Future.wait([products.loadMyProducts(), orders.loadIncoming()]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(name),
              const SizedBox(height: 16),
              _buildOrdersAlertBanner(pending),
              const SizedBox(height: 20),
              _buildSectionTitle('Overview'),
              const SizedBox(height: 10),
              _buildStatsGrid(
                sales: _rs(sales),
                active: pending.length + accepted.length,
                listings: liveListings,
                completed: orders.incoming.where((o) => o.status == 'completed').length,
              ),
              const SizedBox(height: 24),
              _buildSectionHeader('Ready for delivery', 'View orders', () => onNavigateTab(2)),
              const SizedBox(height: 10),
              _buildReadyCard(accepted),
              const SizedBox(height: 24),
              _buildSectionHeader('Your produce', 'View all', () => onNavigateTab(1)),
              const SizedBox(height: 10),
              _buildProduceRow(products),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(String name) {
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
                Text(name.isEmpty ? 'there' : name, style: AppTextStyles.h2),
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
            child: const Icon(Icons.notifications_none_rounded, color: AppColors.textPrimary, size: 22),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersAlertBanner(List<OrderModel> pending) {
    final has = pending.isNotEmpty;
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
                    color: has ? AppColors.warning : AppColors.success,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        has
                            ? (pending.length == 1 ? '1 order waiting for your reply' : '${pending.length} orders waiting for your reply')
                            : 'No orders waiting',
                        style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        has ? 'Tap to review and accept' : "You're all caught up",
                        style: AppTextStyles.bodySmall,
                      ),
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

  Widget _buildSectionHeader(String title, String actionLabel, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
          InkWell(
            onTap: onTap,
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

  Widget _buildStatsGrid({
    required String sales,
    required int active,
    required int listings,
    required int completed,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: StatCard(label: 'Confirmed sales', value: sales)),
              const SizedBox(width: 12),
              Expanded(child: StatCard(label: 'Active orders', value: '$active')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: StatCard(label: 'Live listings', value: '$listings')),
              const SizedBox(width: 12),
              Expanded(child: StatCard(label: 'Completed orders', value: '$completed')),
            ],
          ),
        ],
      ),
    );
  }

  /// Most recent accepted order that is on its way to the shop.
  Widget _buildReadyCard(List<OrderModel> accepted) {
    if (accepted.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Text('No accepted orders to deliver right now.', style: AppTextStyles.bodySmall),
        ),
      );
    }

    final order = accepted.first;
    final shop = order.buyerUsername.contains('@') ? order.buyerUsername.split('@').first : order.buyerUsername;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.storefront_outlined, size: 16, color: AppColors.primaryDark),
                const SizedBox(width: 6),
                Expanded(child: Text(shop, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700))),
                Text('Accepted', style: AppTextStyles.caption.copyWith(color: AppColors.success, fontWeight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 6),
            Text('${order.productName} · ${order.quantityLabel}', style: AppTextStyles.bodySmall),
            const SizedBox(height: 10),
            Text(order.priceLabel, style: AppTextStyles.price),
          ],
        ),
      ),
    );
  }

  Widget _buildProduceRow(ProductsController products) {
    final items = products.myProducts.take(8).toList();

    if (products.isLoadingMine && items.isEmpty) {
      return const SizedBox(height: 100, child: LoadingView());
    }
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Text('You have not listed any produce yet.', style: AppTextStyles.bodySmall),
        ),
      );
    }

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
              Text(items[i].name, style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary), maxLines: 1, overflow: TextOverflow.ellipsis),
              Text(items[i].priceLabel, style: AppTextStyles.caption),
            ],
          ),
        ),
      ),
    );
  }
}