import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/animated_bottom_nav.dart';
import '../../../core/widgets/dashboard_profile_card.dart';
import '../../../core/widgets/language_toggle.dart';
import '../../../core/widgets/profile_widgets.dart';
import '../../../core/widgets/payment_arrangement_notice.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../core/localization/dashboard_profile_localizations.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/services/api_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../chat/controllers/conversations_controller.dart';
import '../../chat/screens/chat_screen.dart';
import '../../chat/screens/messages_screen.dart';
import '../../notifications/controllers/notification_controller.dart';
import '../../notifications/screens/notification_screen.dart';
import '../../notifications/widgets/notification_bell.dart';
import '../controllers/orders_controller.dart';
import '../controllers/products_controller.dart';
import '../models/farm_model.dart';
import '../models/order_model.dart';
import '../models/produce_model.dart';
import '../widgets/produce_card.dart';
import '../widgets/farm_card.dart';
import '../widgets/business_profile_view.dart';
import 'browse_screen.dart';
import 'farm_public_profile_screen.dart';
import 'produce_detail_screen.dart';

class MarketplaceHomeScreen extends StatefulWidget {
  const MarketplaceHomeScreen({super.key});

  @override
  State<MarketplaceHomeScreen> createState() => _MarketplaceHomeScreenState();
}

class _MarketplaceHomeScreenState extends State<MarketplaceHomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _screens = [
    _MarketplaceHomeContent(
      onNavigateTab: (index) => setState(() => _currentIndex = index),
    ),
    const BrowseScreen(initialTabIndex: 1, showBackButton: false),
    const _BusinessOrdersScreen(),
    const MessagesScreen(showBackButton: false),
    BusinessProfileView(onOpenOrders: () => _onTabTap(2)),
  ];

  List<BottomNavItem> _navItems(BuildContext context) => [
    BottomNavItem(
      icon: Icons.storefront_outlined,
      activeIcon: Icons.storefront,
      label: context.l10n.t('browse'),
    ),
    BottomNavItem(
      icon: Icons.eco_outlined,
      activeIcon: Icons.eco,
      label: context.l10n.t('farmers'),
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
      label: context.l10n.t('account'),
    ),
  ];

  @override
  void initState() {
    super.initState();
    // Load this shop's data from the backend once the screen is up.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<OrdersController>().loadMyOrders();
      context.read<AuthController>().refreshProfile();
      final profileId = context.read<AuthController>().profileId;
      context.read<ConversationsController>().load(currentProfileId: profileId);
      context.read<NotificationController>().start();
    });
  }

  void _onTabTap(int index) {
    setState(() => _currentIndex = index);
    // Refresh data whenever the user opens that tab.
    if (index == 2) context.read<OrdersController>().loadMyOrders();
    if (index == 4) context.read<AuthController>().refreshProfile();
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

class _MarketplaceHomeContent extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;

  const _MarketplaceHomeContent({required this.onNavigateTab});

  @override
  State<_MarketplaceHomeContent> createState() => _MarketplaceHomeContentState();
}

class _MarketplaceHomeContentState extends State<_MarketplaceHomeContent> {
  // farmerId -> {profilePictureUrl, coverImageUrl} from the backend.
  final Map<String, ({String? profilePictureUrl, String? coverImageUrl})>
      _farmerImages = {};

  @override
  void initState() {
    super.initState();
    _loadFarmerImages();
  }

  Future<void> _loadFarmerImages() async {
    final products = context.read<ProductsController>();
    final byFarmer = <String, List<ProduceModel>>{};
    for (final p in products.products) {
      byFarmer.putIfAbsent(p.farmerId, () => []).add(p);
    }
    if (byFarmer.isEmpty) return;

    try {
      for (final entry in byFarmer.entries) {
        final firstProduct = entry.value.first;
        final info = await products.loadFarmerInfo(firstProduct.id);
        if (info != null && mounted) {
          final profilePicture = resolveApiUrl(
            (info['profile_picture'] as String?) ??
                (info['farmer_image'] as String?),
          );
          final coverImage = resolveApiUrl(info['cover_image'] as String?);
          if (mounted) {
            setState(() {
              _farmerImages[entry.key] = (
                profilePictureUrl: profilePicture,
                coverImageUrl: coverImage,
              );
            });
          }
        }
      }
    } catch (_) {
      // Farmer images are optional; failures are silently ignored so the
      // dashboard still shows cards with placeholders.
    }
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductsController>();
    final auth = context.watch<AuthController>();
    final name = auth.displayName;
    final profile = auth.profile ?? const <String, dynamic>{};
    final profileStrings = DashboardProfileLocalizations.of(context);
    final farms = FarmModel.fromProducts(products.products);

    return SafeArea(
      child: RefreshableList(
        onRefresh: () async {
          await Future.wait([
            products.loadProducts(keepFilters: true),
            auth.refreshProfile(),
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
                isFarmer: false,
                onViewProfile: () => widget.onNavigateTab(4),
                onEditProfile: () => showEditProfileSheet(
                  context,
                  title: profileStrings.t('editBusinessProfile'),
                  fields: [
                    ProfileField(
                      'company_name',
                      profileStrings.t('companyName'),
                    ),
                    ProfileField(
                      'business_type',
                      profileStrings.t('businessType'),
                    ),
                    ProfileField(
                      'company_address',
                      profileStrings.t('companyAddress'),
                    ),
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
                    ProfileField(
                      'contact_number',
                      profileStrings.t('contactNumber'),
                      keyboardType: TextInputType.phone,
                    ),
                    ProfileField(
                      'products_interested',
                      profileStrings.t('productsInterested'),
                    ),
                    ProfileField(
                      'business_description',
                      profileStrings.t('businessDescription'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _buildSearchBar(context),
              const SizedBox(height: 20),
              _buildSummary(context, products, farms.length),
              const SizedBox(height: 20),
              _buildSectionHeader(
                context,
                context.l10n.t('freshProduceForYou'),
                destination: const BrowseScreen(initialTabIndex: 0),
              ),
              const SizedBox(height: 12),
              _buildProduceRow(context, products),
              const SizedBox(height: 28),
              _buildSectionHeader(
                context,
                context.l10n.t('farmsNearYou'),
                onTap: () => widget.onNavigateTab(1),
              ),
              const SizedBox(height: 12),
              _buildFarmsRow(context, products, farms),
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
                    NotificationScreen(onOpenOrders: () => widget.onNavigateTab(2)),
              ),
            ),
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
          MaterialPageRoute(
            builder: (_) => const BrowseScreen(initialTabIndex: 0),
          ),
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
                child: Text(
                  context.l10n.t('searchProduceOrFarmers'),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              Icon(Icons.tune, size: 18, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }

  /// Real numbers from the backend: how many listings and farms are live.
  Widget _buildSummary(
    BuildContext context,
    ProductsController products,
    int farmCount,
  ) {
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
                        ? context.l10n.t('loadingProduce')
                        : context.l10n.countListingsAvailable(count),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.fromFarms(farmCount),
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

  Widget _buildSectionHeader(
    BuildContext context,
    String title, {
    Widget? destination,
    VoidCallback? onTap,
  }) {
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
          GestureDetector(
            onTap:
                onTap ??
                () {
                  if (destination != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => destination),
                    );
                  }
                },
            child: Row(
              children: [
                Text(
                  context.l10n.t('viewAll'),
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

  Widget _buildProduceRow(BuildContext context, ProductsController products) {
    final items = products.products.take(10).toList();

    if (products.isLoading && items.isEmpty) {
      return const SizedBox(height: 120, child: LoadingView());
    }
    if (products.error != null && items.isEmpty) {
      return SizedBox(
        height: 140,
        child: ErrorView(
          message: products.error!,
          onRetry: () => products.loadProducts(keepFilters: true),
        ),
      );
    }
    if (items.isEmpty) {
      return SizedBox(
        height: 120,
        child: EmptyView(
          icon: Icons.eco_outlined,
          title: context.l10n.t('noProduceListedYet'),
        ),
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
            MaterialPageRoute(
              builder: (_) => ProduceDetailScreen(produce: items[i]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFarmsRow(
    BuildContext context,
    ProductsController products,
    List<FarmModel> farms,
  ) {
    if (farms.isEmpty) {
      return SizedBox(
        height: 100,
        child: products.isLoading
            ? const LoadingView()
            : EmptyView(
                icon: Icons.landscape_outlined,
                title: context.l10n.t('noFarmsYet'),
              ),
      );
    }
    return SizedBox(
      height: 190,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: farms.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, i) {
          final farm = farms[i];
          final images = _farmerImages[farm.id];
          return FarmCard(
            farm: farm,
            width: 200,
            profilePictureUrl: images?.profilePictureUrl,
            coverImageUrl: images?.coverImageUrl,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FarmPublicProfileScreen(farm: farm),
              ),
            ),
            onChat: () => _openFarmerChat(context, farm),
          );
        },
      ),
    );
  }

  Future<void> _openFarmerChat(BuildContext context, FarmModel farm) async {
    final currentProfileId = context.read<AuthController>().profileId;
    if (currentProfileId == null) return;
    final participantId = int.tryParse(farm.id);
    if (participantId == null) return;
    final conversations = context.read<ConversationsController>();
    final conversation = await conversations.openGeneralConversation(
      participantId: participantId,
      currentProfileId: currentProfileId,
    );
    if (!context.mounted) return;
    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            conversations.actionError ?? context.l10n.t('couldNotStartConversation'),
          ),
        ),
      );
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(conversation: conversation)),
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
                  Text(context.l10n.t('myOrders'), style: AppTextStyles.h2),
                  const Spacer(),
                  IconButton(
                    tooltip: context.l10n.t('refresh'),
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
                      labelStyle: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelStyle: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                      tabs: [
                        Tab(text: context.l10n.t('all')),
                        Tab(text: context.l10n.t('pending')),
                        Tab(text: context.l10n.t('confirmed')),
                        Tab(text: context.l10n.t('history')),
                      ],
                    ),
                    Expanded(
                      child: TabBarView(
                        children: [
                          _OrdersList(orders: orders, filter: (o) => true),
                          _OrdersList(
                            orders: orders,
                            filter: (o) => o.isPending,
                          ),
                          _OrdersList(
                            orders: orders,
                            filter: (o) => o.isAccepted,
                          ),
                          _OrdersList(
                            orders: orders,
                            filter: (o) => o.isClosed,
                          ),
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
    if (orders.isLoadingMine && orders.myOrders.isEmpty) {
      return const LoadingView();
    }
    if (orders.errorMine != null && orders.myOrders.isEmpty) {
      return ErrorView(
        message: orders.errorMine!,
        onRetry: orders.loadMyOrders,
      );
    }

    final items = orders.myOrders.where(filter).toList();
    if (items.isEmpty) {
      return EmptyView(
        icon: Icons.receipt_long_outlined,
        title: context.l10n.t('noOrdersHere'),
        subtitle: context.l10n.t('ordersAppearHere'),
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

  String _info(BuildContext context) {
    switch (order.status) {
      case 'accepted':
        return context.l10n.t('confirmedByFarmer');
      case 'completed':
        return context.l10n.t('received');
      case 'rejected':
        return context.l10n.t('declinedByFarmer');
      case 'cancelled':
        return context.l10n.t('cancelledInfo');
      default:
        return context.l10n.t('awaitingConfirmation');
    }
  }

  Future<void> _run(
    BuildContext context,
    String action,
    String successKey,
  ) async {
    final error = await context.read<OrdersController>().act(
      order,
      action,
      asFarmer: false,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? context.l10n.t(successKey)
              : context.l10n.errorMessage(error),
        ),
      ),
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.t('cancelThisOrder')),
        content: Text('${order.productName} · ${order.quantityLabel}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.t('keepIt')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.t('cancelOrder')),
          ),
        ],
      ),
    );
    if (yes == true && context.mounted) {
      await _run(context, 'cancel', 'orderCancelled');
    }
  }

  void _showDetails(BuildContext context) {
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(context.l10n.orderNumber(order.id), style: AppTextStyles.h3),
              const SizedBox(height: 8),
              row(context.l10n.t('produce'), order.productName),
              row(context.l10n.t('farmer'), order.farmerUsername),
              row(
                context.l10n.t('quantity'),
                context.l10n.quantity(order.quantity, order.unit),
              ),
              row(
                context.l10n.t('price'),
                context.l10n.moneyPerUnit(order.unitPrice, order.unit),
              ),
              row(
                context.l10n.t('total'),
                context.l10n.money(order.totalPrice),
              ),
              row(
                context.l10n.t('status'),
                context.l10n.statusLabel(order.status),
              ),
              row(
                context.l10n.t('placed'),
                context.l10n.timeAgo(order.createdAt),
              ),
              if (order.note.isNotEmpty)
                row(context.l10n.t('note'), order.note),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _arrangeOnlinePayment(BuildContext context) async {
    final currentProfileId = context.read<AuthController>().profileId;
    final farmerId = order.farmerProfileId;
    if (currentProfileId == null || farmerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.t('farmerDetailsUnavailable'))),
      );
      return;
    }

    final conversations = context.read<ConversationsController>();
    final conversation = await conversations.openOrderConversation(
      participantId: farmerId,
      orderId: order.id,
      currentProfileId: currentProfileId,
    );
    if (!context.mounted) return;
    if (conversation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.errorMessage(
              conversations.actionError ??
                  context.l10n.t('couldNotStartConversation'),
            ),
          ),
      ),
    );
  }
  }

  @override
  Widget build(BuildContext context) {
    final farm = order.farmerUsername.contains('@')
        ? order.farmerUsername.split('@').first
        : order.farmerUsername;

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
                    Text(
                      order.productName,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$farm · '
                      '${context.l10n.quantity(order.quantity, order.unit)}',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: context.l10n.statusLabel(order.status),
                type: order.badgeType,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                context.l10n.money(order.totalPrice),
                style: AppTextStyles.price.copyWith(fontSize: 16),
              ),
              const Spacer(),
              Text(_info(context), style: AppTextStyles.caption),
            ],
          ),
          const SizedBox(height: 10),
          PaymentArrangementNotice(
            onArrangeOnlinePayment: () => _arrangeOnlinePayment(context),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showDetails(context),
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: Text(context.l10n.t('viewDetails')),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryDark,
                    side: const BorderSide(color: AppColors.primaryDark),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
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
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(context.l10n.t('cancel')),
                  ),
                ),
              ] else if (order.isAccepted) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () =>
                        _run(context, 'complete', 'markedAsReceived'),
                    icon: const Icon(Icons.check, size: 16),
                    label: Text(context.l10n.t('received')),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryDark,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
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
