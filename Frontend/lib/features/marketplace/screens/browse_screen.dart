import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/segmented_toggle.dart';
import '../../../core/widgets/state_views.dart';
import '../../../l10n/app_localizations.dart';
import '../controllers/products_controller.dart';
import '../models/farm_model.dart';
import '../widgets/produce_card.dart';
import '../widgets/farm_card.dart';
import 'farm_public_profile_screen.dart';
import 'produce_detail_screen.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../chat/controllers/conversations_controller.dart';
import '../../chat/screens/chat_screen.dart';

/// Data comes from the backend: the search box and the filter menu call
/// GET /api/marketplace/products/ with `search` and `category`.
class BrowseScreen extends StatefulWidget {
  final int initialTabIndex; // 0 = Products, 1 = Farms

  /// False when the screen is used as a bottom-nav tab (nothing to go back to).
  final bool showBackButton;

  const BrowseScreen({
    super.key,
    this.initialTabIndex = 0,
    this.showBackButton = true,
  });

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late int _tabIndex = widget.initialTabIndex;
  final _searchController = TextEditingController();

  static const _categories = {
    'wheat': 'Wheat',
    'rice': 'Rice',
    'maize': 'Maize',
    'soybean': 'Soybean',
    'other': 'Other',
  };

  @override
  void initState() {
    super.initState();
    // Start from a clean list so an old search doesn't linger.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProductsController>().loadProducts();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _search() {
    context.read<ProductsController>().loadProducts(
      search: _searchController.text,
      category: context.read<ProductsController>().category,
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductsController>();
    final isProducts = _tabIndex == 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(width: 12),
                  Text(context.l10n.t('browse'), style: AppTextStyles.h2),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Container(
                padding: const EdgeInsets.only(left: 14, right: 4),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.search,
                      color: AppColors.textSecondary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => _search(),
                        style: AppTextStyles.bodyMedium,
                        decoration: InputDecoration(
                          hintText: context.l10n.t('searchProduce'),
                          hintStyle: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    PopupMenuButton<String?>(
                      tooltip: context.l10n.t('filterByCategory'),
                      icon: Icon(
                        Icons.tune,
                        size: 18,
                        color: products.category == null
                            ? AppColors.textSecondary
                            : AppColors.primaryDark,
                      ),
                      onSelected: (value) =>
                          context.read<ProductsController>().loadProducts(
                            search: _searchController.text,
                            category: value == '' ? null : value,
                          ),
                      itemBuilder: (_) => [
                        PopupMenuItem<String?>(
                          value: '',
                          child: Text(context.l10n.t('allCategories')),
                        ),
                        ..._categories.entries.map(
                          (e) => PopupMenuItem<String?>(
                            value: e.key,
                            child: Text(context.l10n.t('cat_${e.key}')),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SegmentedToggle(
                options: [
                  SegmentedOption(
                    icon: Icons.shopping_basket_outlined,
                    label: context.l10n.t('products'),
                  ),
                  SegmentedOption(
                    icon: Icons.landscape_outlined,
                    label: context.l10n.t('farms'),
                  ),
                ],
                selectedIndex: _tabIndex,
                onChanged: (i) => setState(() => _tabIndex = i),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildBody(products, isProducts)),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(ProductsController products, bool isProducts) {
    if (products.isLoading && products.products.isEmpty)
      return const LoadingView();
    if (products.error != null && products.products.isEmpty) {
      return ErrorView(
        message: products.error!,
        onRetry: () => products.loadProducts(keepFilters: true),
      );
    }
    return isProducts
        ? _buildProductsGrid(products)
        : _buildFarmsList(products);
  }

  Widget _buildProductsGrid(ProductsController products) {
    final items = products.products;
    if (items.isEmpty) {
      return EmptyView(
        icon: Icons.search_off_outlined,
        title: context.l10n.t('noProduceFound'),
        subtitle: context.l10n.t('tryDifferentSearch'),
      );
    }
    return RefreshableList(
      onRefresh: () => products.loadProducts(keepFilters: true),
      child: GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: items.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.78,
        ),
        itemBuilder: (context, i) => ProduceCard(
          produce: items[i],
          width: double.infinity,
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

  Widget _buildFarmsList(ProductsController products) {
    final farms = FarmModel.fromProducts(products.products);
    if (farms.isEmpty) {
      return EmptyView(
        icon: Icons.landscape_outlined,
        title: context.l10n.t('noFarmsYet'),
        subtitle: context.l10n.t('farmsAppearHere'),
      );
    }
    return RefreshableList(
      onRefresh: () => products.loadProducts(keepFilters: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: farms.length,
        separatorBuilder: (_, __) => const SizedBox(height: 14),
        itemBuilder: (context, i) => FarmCard(
          farm: farms[i],
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => FarmPublicProfileScreen(farm: farms[i]),
            ),
          ),
          onChat: () => _openFarmerChat(context, farms[i]),
        ),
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
