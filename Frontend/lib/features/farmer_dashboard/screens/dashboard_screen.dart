import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/animated_bottom_nav.dart';
import '../../../core/widgets/dashboard_profile_card.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/profile_widgets.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/localization/dashboard_profile_localizations.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../chat/controllers/conversations_controller.dart';
import '../../chat/screens/messages_screen.dart';
import '../../marketplace/controllers/orders_controller.dart';
import '../../marketplace/controllers/products_controller.dart';
import '../../marketplace/models/order_model.dart';
import '../../marketplace/models/produce_model.dart';
import '../../marketplace/widgets/produce_photo.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../notifications/screens/notification_screen.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../widgets/farm_profile_view.dart';
import '../widgets/stat_card.dart';
import 'add_edit_produce_screen.dart';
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
    const MessagesScreen(showBackButton: false),
    FarmProfileView(onOpenOrders: () => _onTabTap(2)),
  ];

  List<BottomNavItem> _navItems(BuildContext context) => [
    BottomNavItem(
      icon: Icons.home_outlined,
      activeIcon: Icons.home,
      label: context.l10n.t('home'),
    ),
    BottomNavItem(
      icon: Icons.eco_outlined,
      activeIcon: Icons.eco,
      label: context.l10n.t('products'),
    ),
    BottomNavItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long,
      label: context.l10n.t('orders'),
    ),
    BottomNavItem(
      icon: Icons.forum_outlined,
      activeIcon: Icons.forum,
      label: context.l10n.t('messages'),
    ),
    BottomNavItem(
      icon: Icons.person_outline,
      activeIcon: Icons.person,
      label: context.l10n.t('profile'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Load this farmer's data from the backend once the screen is up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAll();
      final profileId = context.read<AuthController>().profileId;
      context.read<ConversationsController>().load(currentProfileId: profileId);
      context.read<NotificationController>().start();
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
    if (index == 3) {
      final profileId = context.read<AuthController>().profileId;
      context.read<ConversationsController>().load(currentProfileId: profileId);
    }
  }

  @override
  Widget build(BuildContext context) {
    final unreadMessages = context.watch<ConversationsController>().unreadCount;
    final navItems = _navItems(context);
    navItems[3] = navItems[3].copyWith(badgeCount: unreadMessages);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: IndexedStack(index: _currentIndex, children: _screens),
      bottomNavigationBar: AnimatedBottomNav(
        currentIndex: _currentIndex,
        onTap: _onTabTap,
        items: navItems,
      ),
    );
  }
}

class _FarmerHomeContent extends StatelessWidget {
  final ValueChanged<int> onNavigateTab;

  const _FarmerHomeContent({required this.onNavigateTab});

  Future<void> _openEditProduct(
    BuildContext context,
    ProduceModel produce,
  ) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddEditProduceScreen(produce: produce)),
    );
    if (!context.mounted) return;
    await context.read<ProductsController>().loadMyProducts();
  }

  Future<void> _confirmDeleteProduct(
    BuildContext context,
    ProduceModel produce,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.deleteProduceTitle(produce.name)),
        content: Text(context.l10n.deleteProduceBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(context.l10n.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(context.l10n.t('delete')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final error = await context.read<ProductsController>().deleteProduct(
      produce.id,
    );
    if (!context.mounted) return;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            error == null
                ? context.l10n.produceDeleted(produce.name)
                : context.l10n.errorMessage(error),
          ),
          backgroundColor: error == null ? AppColors.success : AppColors.error,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final name = auth.displayName;
    final profile = auth.profile ?? const <String, dynamic>{};
    final profileStrings = DashboardProfileLocalizations.of(context);
    final orders = context.watch<OrdersController>();
    final products = context.watch<ProductsController>();

    final pending = orders.incoming.where((o) => o.isPending).toList();
    final accepted = orders.incoming.where((o) => o.isAccepted).toList();
    final sales = orders.incoming
        .where((o) => o.countsAsSale)
        .fold<double>(0, (sum, o) => sum + o.totalPrice);
    final liveListings = products.myProducts.where((p) => p.isActive).length;

    return SafeArea(
      child: RefreshableList(
        onRefresh: () async {
          await Future.wait([
            auth.refreshProfile(),
            products.loadMyProducts(),
            orders.loadIncoming(),
          ]);
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context, name),
              const SizedBox(height: 16),
              DashboardProfileCard(
                profile: profile,
                fallbackName: name,
                isFarmer: true,
                onViewProfile: () => onNavigateTab(4),
                onEditProfile: () => showEditProfileSheet(
                  context,
                  title: profileStrings.t('editFarmerProfile'),
                  fields: [
                    ProfileField('full_name', profileStrings.t('fullName')),
                    ProfileField(
                      'email',
                      profileStrings.t('email'),
                      keyboardType: TextInputType.emailAddress,
                    ),
                    ProfileField(
                      'phone',
                      profileStrings.t('phone'),
                      keyboardType: TextInputType.phone,
                    ),
                    ProfileField('address', profileStrings.t('address')),
                    ProfileField('district', profileStrings.t('district')),
                    ProfileField('farm_name', profileStrings.t('farmName')),
                    ProfileField(
                      'products_produced',
                      profileStrings.t('productsProduced'),
                    ),
                    ProfileField(
                      'product_categories',
                      profileStrings.t('productCategories'),
                    ),
                    ProfileField(
                      'farmer_description',
                      profileStrings.t('farmerDescription'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildOrdersAlertBanner(context, pending),
              const SizedBox(height: 20),
              _buildSectionTitle(context.l10n.t('overview')),
              const SizedBox(height: 10),
              _buildStatsGrid(
                context,
                sales: context.l10n.money(sales),
                active: pending.length + accepted.length,
                listings: liveListings,
                completed: orders.incoming
                    .where((o) => o.status == 'completed')
                    .length,
              ),
              const SizedBox(height: 24),
              _buildSectionHeader(
                context.l10n.t('readyForDelivery'),
                context.l10n.t('viewOrders'),
                () => onNavigateTab(2),
              ),
              const SizedBox(height: 10),
              _buildReadyCard(context, accepted),
              const SizedBox(height: 24),
              _buildSectionHeader(
                context.l10n.t('yourProduce'),
                context.l10n.t('viewAll'),
                () => onNavigateTab(1),
              ),
              const SizedBox(height: 10),
              _buildProduceRow(context, products),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String name) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.t('goodMorning'),
                  style: AppTextStyles.bodySmall,
                ),
                const SizedBox(height: 2),
                Text(
                  name.isEmpty ? context.l10n.t('there') : name,
                  style: AppTextStyles.h2,
                ),
              ],
            ),
          ),
          const LanguageToggle(),
          const SizedBox(width: 8),
          NotificationBell(
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    NotificationScreen(onOpenOrders: () => onNavigateTab(2)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersAlertBanner(
    BuildContext context,
    List<OrderModel> pending,
  ) {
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
                            ? context.l10n.ordersWaitingReply(pending.length)
                            : context.l10n.t('noOrdersWaiting'),
                        style: AppTextStyles.bodyMedium.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        has
                            ? context.l10n.t('tapToReview')
                            : context.l10n.t('allCaughtUp'),
                        style: AppTextStyles.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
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
      child: Text(
        title,
        style: AppTextStyles.bodyLarge.copyWith(fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildSectionHeader(
    String title,
    String actionLabel,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          InkWell(
            onTap: onTap,
            child: Row(
              children: [
                Text(
                  actionLabel,
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 16,
                  color: AppColors.primaryDark,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsGrid(
    BuildContext context, {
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
              Expanded(
                child: StatCard(
                  label: context.l10n.t('confirmedSales'),
                  value: sales,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: context.l10n.t('activeOrders'),
                  value: '$active',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: StatCard(
                  label: context.l10n.t('liveListings'),
                  value: '$listings',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  label: context.l10n.t('completedOrders'),
                  value: '$completed',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Most recent accepted order that is on its way to the shop.
  Widget _buildReadyCard(BuildContext context, List<OrderModel> accepted) {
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
          child: Text(
            context.l10n.t('noAcceptedOrders'),
            style: AppTextStyles.bodySmall,
          ),
        ),
      );
    }

    final order = accepted.first;
    final shop = order.buyerUsername.contains('@')
        ? order.buyerUsername.split('@').first
        : order.buyerUsername;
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
                Icon(
                  Icons.storefront_outlined,
                  size: 16,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    shop,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(
                  context.l10n.t('accepted'),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${order.productName} · '
              '${context.l10n.quantity(order.quantity, order.unit)}',
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: 10),
            Text(
              context.l10n.money(order.totalPrice),
              style: AppTextStyles.price,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProduceRow(BuildContext context, ProductsController products) {
    final items = products.myProducts.take(8).toList();

    if (products.isLoadingMine && items.isEmpty) {
      return const SizedBox(height: 224, child: LoadingView());
    }
    if (products.errorMine != null && items.isEmpty) {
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
          child: Row(
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                color: AppColors.error,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.l10n.errorMessage(products.errorMine),
                  style: AppTextStyles.bodySmall,
                ),
              ),
              TextButton(
                onPressed: products.loadMyProducts,
                child: Text(context.l10n.t('retry')),
              ),
            ],
          ),
        ),
      );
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
          child: Text(
            context.l10n.t('noProduceListed'),
            style: AppTextStyles.bodySmall,
          ),
        ),
      );
    }

    return SizedBox(
      height: 224,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, i) => _HomeProduceCard(
          produce: items[i],
          onEdit: () => _openEditProduct(context, items[i]),
          onDelete: () => _confirmDeleteProduct(context, items[i]),
        ),
      ),
    );
  }
}

class _HomeProduceCard extends StatelessWidget {
  final ProduceModel produce;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _HomeProduceCard({
    required this.produce,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 216,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            children: [
              ProducePhoto(
                produce: produce,
                height: 100,
                width: double.infinity,
              ),
              Positioned(
                top: 6,
                right: 6,
                child: Material(
                  color: AppColors.surface.withValues(alpha: 0.94),
                  shape: const CircleBorder(),
                  child: PopupMenuButton<String>(
                    tooltip: context.l10n.t('productActions'),
                    padding: EdgeInsets.zero,
                    icon: const Icon(
                      Icons.more_vert,
                      size: 20,
                      color: AppColors.textPrimary,
                    ),
                    onSelected: (value) {
                      if (value == 'edit') {
                        onEdit();
                      } else if (value == 'delete') {
                        onDelete();
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(context.l10n.t('editProduct')),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          context.l10n.t('deleteProduct'),
                          style: TextStyle(color: AppColors.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  produce.name,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  context.l10n.quantity(
                    produce.availableQuantity,
                    produce.unit,
                  ),
                  style: AppTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.moneyPerUnit(produce.pricePerUnit, produce.unit),
                  style: AppTextStyles.price.copyWith(fontSize: 16),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                StatusBadge(
                  label: produce.isActive ? 'Active' : 'Inactive',
                  type: produce.isActive
                      ? BadgeType.success
                      : BadgeType.neutral,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
