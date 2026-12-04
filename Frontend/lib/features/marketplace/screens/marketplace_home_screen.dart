import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/animated_bottom_nav.dart';
import '../../../core/widgets/profile_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/orders_controller.dart';
import '../controllers/products_controller.dart';
import '../models/farm_model.dart';
import '../models/order_model.dart';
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
    const BrowseScreen(initialTabIndex: 1, showBackButton: false),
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
  void initState() {
    super.initState();
    // Load this shop's data from the backend once the screen is up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OrdersController>().loadMyOrders();
    });
  }

  void _onTabTap(int index) {
    setState(() => _currentIndex = index);
    // Refresh orders whenever the user opens that tab.
    if (index == 2) context.read<OrdersController>().loadMyOrders();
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

class _MarketplaceHomeContent extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const _MarketplaceHomeContent({required this.onNavigateTab});

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductsController>();
    final name = context.watch<AuthController>().displayName;
    final farms = FarmModel.fromProducts(products.products);

    return SafeArea(
      child: RefreshableList(
        onRefresh: () => products.loadProducts(keepFilters: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(name),
              const SizedBox(height: 16),
              _buildSearchBar(context),
              const SizedBox(height: 20),
              _buildSummary(products, farms.length),
              const SizedBox(height: 20),
              _buildSectionHeader(context, 'Fresh produce for you', destination: const BrowseScreen(initialTabIndex: 0)),
              const SizedBox(height: 12),
              _buildProduceRow(context, products),
              const SizedBox(height: 28),
              _buildSectionHeader(context, 'Farms near you', onTap: () => onNavigateTab(1)),
              const SizedBox(height: 12),
              _buildFarmsRow(products, farms),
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

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const BrowseScreen(initialTabIndex: 0)),
        ),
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
              Icon(Icons.tune, size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  /// Real numbers from the backend: how many listings and farms are live.
  Widget _buildSummary(ProductsController products, int farmCount) {
    final count = products.products.length;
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
                color: AppColors.primaryLight,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    products.isLoading && count == 0
                        ? 'Loading produce...'
                        : (count == 1 ? '1 listing available today' : '$count listings available today'),
                    style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    farmCount == 1 ? 'From 1 farm' : 'From $farmCount farms',
                    style: AppTextStyles.bodySmall,
                  ),
                ],
              ),
            ),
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

  Widget _buildProduceRow(BuildContext context, ProductsController products) {
    final items = products.products.take(10).toList();

    if (products.isLoading && items.isEmpty) {
      return const SizedBox(height: 120, child: LoadingView());
    }
    if (products.error != null && items.isEmpty) {
      return SizedBox(
        height: 140,
        child: ErrorView(message: products.error!, onRetry: () => products.loadProducts(keepFilters: true)),
      );
    }
    if (items.isEmpty) {
      return const SizedBox(
        height: 120,
        child: EmptyView(icon: Icons.eco_outlined, title: 'No produce listed yet'),
      );
    }

    return SizedBox(
      height: 198,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => ProduceCard(
          produce: items[i],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ProduceDetailScreen(produce: items[i])),
          ),
        ),
      ),
    );
  }

  Widget _buildFarmsRow(ProductsController products, List<FarmModel> farms) {
    if (farms.isEmpty) {
      return SizedBox(
        height: 100,
        child: products.isLoading
            ? const LoadingView()
            : const EmptyView(icon: Icons.landscape_outlined, title: 'No farms yet'),
      );
    }
    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: farms.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) => FarmCard(farm: farms[i], width: 200, onTap: () => onNavigateTab(1)),
      ),
    );
  }
}

// ---------------------------------------------------------------- Orders

class _BusinessOrdersScreen extends StatelessWidget {
  const _BusinessOrdersScreen();

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersController>();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(
                children: [
                  Text('My Orders', style: AppTextStyles.h2),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Refresh',
                    icon: const Icon(Icons.refresh),
                    onPressed: orders.loadMyOrders,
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
                          _OrdersList(orders: orders, filter: (o) => true),
                          _OrdersList(orders: orders, filter: (o) => o.isPending),
                          _OrdersList(orders: orders, filter: (o) => o.isAccepted),
                          _OrdersList(orders: orders, filter: (o) => o.isClosed),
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
}

class _OrdersList extends StatelessWidget {
  final OrdersController orders;
  final bool Function(OrderModel) filter;

  const _OrdersList({required this.orders, required this.filter});

  @override
  Widget build(BuildContext context) {
    if (orders.isLoadingMine && orders.myOrders.isEmpty) return const LoadingView();
    if (orders.errorMine != null && orders.myOrders.isEmpty) {
      return ErrorView(message: orders.errorMine!, onRetry: orders.loadMyOrders);
    }

    final items = orders.myOrders.where(filter).toList();
    if (items.isEmpty) {
      return const EmptyView(
        icon: Icons.receipt_long_outlined,
        title: 'No orders here',
        subtitle: 'Orders you place will appear here.',
      );
    }

    return RefreshableList(
      onRefresh: orders.loadMyOrders,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _OrderCard(order: items[i]),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final OrderModel order;
  const _OrderCard({required this.order});

  String get _info {
    switch (order.status) {
      case 'accepted':
        return 'Confirmed by the farmer';
      case 'completed':
        return 'Received';
      case 'rejected':
        return 'Declined by the farmer';
      case 'cancelled':
        return 'Cancelled';
      default:
        return 'Awaiting confirmation';
    }
  }

  Future<void> _run(BuildContext context, String action, String done) async {
    final error = await context.read<OrdersController>().act(order, action, asFarmer: false);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error ?? done)));
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: Text('${order.productName} · ${order.quantityLabel}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Keep it')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Cancel order')),
        ],
      ),
    );
    if (yes == true && context.mounted) await _run(context, 'cancel', 'Order cancelled');
  }

  void _showDetails(BuildContext context) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary))),
          Flexible(
            child: Text(value, textAlign: TextAlign.right, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Order #${order.id}', style: AppTextStyles.h3),
              const SizedBox(height: 8),
              row('Produce', order.productName),
              row('Farmer', order.farmerUsername),
              row('Quantity', order.quantityLabel),
              row('Price', order.unitPriceLabel),
              row('Total', order.priceLabel),
              row('Status', order.statusLabel),
              row('Placed', order.timeAgo),
              if (order.note.isNotEmpty) row('Note', order.note),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final farm = order.farmerUsername.contains('@') ? order.farmerUsername.split('@').first : order.farmerUsername;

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
                    Text(order.productName, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    Text('$farm · ${order.quantityLabel}', style: AppTextStyles.caption),
                  ],
                ),
              ),
              StatusBadge(label: order.statusLabel, type: order.badgeType),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(order.priceLabel, style: AppTextStyles.price.copyWith(fontSize: 16)),
              const Spacer(),
              Text(_info, style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showDetails(context),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('View Details'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.primaryDark),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
              ),
              if (order.isPending) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _confirmCancel(context),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
              ] else if (order.isAccepted) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _run(context, 'complete', 'Marked as received'),
                    icon: const Icon(Icons.check, size: 16),
                    label: const Text('Received'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- Account

class _BusinessAccountScreen extends StatelessWidget {
  const _BusinessAccountScreen();

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final profile = auth.profile ?? const <String, dynamic>{};

    String v(String key) {
      final value = (profile[key] as String? ?? '').trim();
      return value.isEmpty ? '—' : value;
    }

    final shopName = (profile['company_name'] as String? ?? '').trim();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Account', style: AppTextStyles.h2),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor: AppColors.primaryLight.withValues(alpha: 0.2),
                      child: Icon(Icons.storefront_outlined, size: 32, color: AppColors.primaryDark),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(shopName.isEmpty ? auth.displayName : shopName, style: AppTextStyles.h3),
                          const SizedBox(height: 4),
                          Text(v('company_address'), style: AppTextStyles.bodySmall),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit profile',
                      icon: Icon(Icons.edit_outlined, color: AppColors.textSecondary),
                      onPressed: () => showEditProfileSheet(
                        context,
                        title: 'Edit shop details',
                        fields: const [
                          ProfileField('full_name', 'Owner name'),
                          ProfileField('company_name', 'Shop name'),
                          ProfileField('business_type', 'Business type'),
                          ProfileField('company_address', 'Shop address'),
                          ProfileField('phone', 'Phone', keyboardType: TextInputType.phone),
                          ProfileField('contact_number', 'Contact number', keyboardType: TextInputType.phone),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Text('Shop information', style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 8),
              _detailRow('Shop name', v('company_name')),
              _detailRow('Owner', v('full_name')),
              _detailRow('Email', v('email')),
              _detailRow('Phone', v('phone')),
              _detailRow('Contact number', v('contact_number')),
              _detailRow('Address', v('company_address')),
              _detailRow('Business type', v('business_type')),
              const SizedBox(height: 28),
              OutlinedButton.icon(
                onPressed: () => confirmLogout(context),
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Log out'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.error),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary)),
          ),
          Flexible(
            child: Text(value, textAlign: TextAlign.right, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
          ),
        ],
      ),
    );
  }
}