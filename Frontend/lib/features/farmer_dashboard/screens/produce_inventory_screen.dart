import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/segmented_toggle.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../marketplace/controllers/products_controller.dart';
import '../../marketplace/models/produce_model.dart';
import '../../marketplace/widgets/produce_photo.dart';
import '../../../l10n/app_localizations.dart';
import 'add_edit_produce_screen.dart';

/// Farmer's produce inventory screen — the farmer's own listings from
/// GET /api/marketplace/my-products/ (including hidden ones).
class ProduceInventoryScreen extends StatefulWidget {
  final bool showBackButton;

  const ProduceInventoryScreen({super.key, this.showBackButton = true});

  @override
  State<ProduceInventoryScreen> createState() => _ProduceInventoryScreenState();
}

class _ProduceInventoryScreenState extends State<ProduceInventoryScreen> {
  int _filterIndex = 0; // All / Visible / Hidden
  String? _busyId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<ProductsController>().loadMyProducts();
    });
  }

  List<ProduceModel> _filtered(List<ProduceModel> all) {
    switch (_filterIndex) {
      case 1:
        return all.where((p) => p.isActive).toList();
      case 2:
        return all.where((p) => !p.isActive).toList();
      default:
        return all;
    }
  }

  void _openEditor([ProduceModel? produce]) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => AddEditProduceScreen(produce: produce)),
    );
  }

  Future<void> _toggleVisibility(ProduceModel produce) async {
    setState(() => _busyId = produce.id);
    final error = await context.read<ProductsController>().setProductActive(
      produce,
      !produce.isActive,
    );
    if (!mounted) return;
    setState(() => _busyId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? context.l10n.t(
                  produce.isActive ? 'listingHidden' : 'listingVisible',
                )
              : context.l10n.errorMessage(error),
        ),
      ),
    );
  }

  Future<void> _confirmDelete(ProduceModel produce) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.l10n.t('deleteListingTitle')),
        content: Text(context.l10n.deleteListingBody(produce.name)),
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
    if (confirmed != true || !mounted) return;

    setState(() => _busyId = produce.id);
    final error = await context.read<ProductsController>().deleteProduct(
      produce.id,
    );
    if (!mounted) return;
    setState(() => _busyId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? context.l10n.t('listingDeleted')
              : context.l10n.errorMessage(error),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final products = context.watch<ProductsController>();
    final items = _filtered(products.myProducts);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(width: 12),
                  Text(context.l10n.t('myProduce'), style: AppTextStyles.h2),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SegmentedToggle(
                options: [
                  SegmentedOption(
                    icon: Icons.grid_view,
                    label: context.l10n.t('all'),
                  ),
                  SegmentedOption(
                    icon: Icons.visibility_outlined,
                    label: context.l10n.t('visible'),
                  ),
                  SegmentedOption(
                    icon: Icons.visibility_off_outlined,
                    label: context.l10n.t('hidden'),
                  ),
                ],
                selectedIndex: _filterIndex,
                onChanged: (i) => setState(() => _filterIndex = i),
              ),
            ),
            Expanded(child: _buildList(products, items)),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: CustomButton(
          label: context.l10n.t('addProduceListing'),
          icon: Icons.add,
          onPressed: () => _openEditor(),
        ),
      ),
    );
  }

  Widget _buildList(ProductsController products, List<ProduceModel> items) {
    if (products.isLoadingMine && products.myProducts.isEmpty) {
      return const LoadingView();
    }
    if (products.errorMine != null && products.myProducts.isEmpty) {
      return ErrorView(
        message: products.errorMine!,
        onRetry: products.loadMyProducts,
      );
    }
    if (items.isEmpty) {
      return EmptyView(
        icon: Icons.eco_outlined,
        title: context.l10n.t('noListingsHere'),
        subtitle: context.l10n.t('tapAddListingToSell'),
      );
    }

    return RefreshableList(
      onRefresh: products.loadMyProducts,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, i) => _buildListingTile(items[i]),
      ),
    );
  }

  Widget _buildListingTile(ProduceModel produce) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _openEditor(produce),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: ProducePhoto(produce: produce, height: 56, width: 56),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    produce.name,
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${context.l10n.moneyPerUnit(produce.pricePerUnit, produce.unit)} · '
                    '${context.l10n.stock(produce.availableQuantity, produce.unit)}',
                    style: AppTextStyles.caption,
                  ),
                  if (!produce.isActive) ...[
                    const SizedBox(height: 4),
                    StatusBadge(
                      label: context.l10n.t('hidden'),
                      type: BadgeType.neutral,
                    ),
                  ],
                ],
              ),
            ),
            if (_busyId == produce.id)
              const Padding(
                padding: EdgeInsets.all(12),
                child: SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            else
              PopupMenuButton<String>(
                tooltip: context.l10n.t('listingActions'),
                icon: const Icon(
                  Icons.more_vert,
                  color: AppColors.textSecondary,
                  size: 20,
                ),
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      _openEditor(produce);
                      break;
                    case 'toggle':
                      _toggleVisibility(produce);
                      break;
                    case 'delete':
                      _confirmDelete(produce);
                      break;
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(context.l10n.t('editListing')),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(
                      context.l10n.t(
                        produce.isActive ? 'hideFromShops' : 'showToShops',
                      ),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      context.l10n.t('delete'),
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
