import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../l10n/app_localizations.dart';
import '../controllers/products_controller.dart';
import '../models/farm_model.dart';
import '../models/produce_model.dart';
import 'produce_detail_screen.dart';

/// A farm as another user (a shop/business) sees it.
///
/// Read-only on purpose: there is no edit button and no "Manage your farm"
/// menu here, only what the farmer shares publicly. The farmer's own,
/// editable version of this page lives in the farmer dashboard ("My Farm").
///
/// Photos come from `assets/images/` (Cover_page.* and Profile.*), the same
/// way as on the farmer's own page.
class FarmPublicProfileScreen extends StatefulWidget {
  final FarmModel farm;

  const FarmPublicProfileScreen({super.key, required this.farm});

  @override
  State<FarmPublicProfileScreen> createState() =>
      _FarmPublicProfileScreenState();
}

class _FarmPublicProfileScreenState extends State<FarmPublicProfileScreen> {
  Map<String, dynamic>? _info; // farmer_info from the product detail endpoint

  @override
  void initState() {
    super.initState();
    _loadInfo();
  }

  List<ProduceModel> _farmProducts(ProductsController controller) {
    return controller.products
        .where((p) => p.farmerId == widget.farm.id)
        .toList();
  }

  Future<void> _loadInfo() async {
    final controller = context.read<ProductsController>();
    final products = _farmProducts(controller);
    if (products.isEmpty) return;
    final info = await controller.loadFarmerInfo(products.first.id);
    if (!mounted) return;
    setState(() => _info = info);
  }

  String _text(String key) => (_info?[key] as String? ?? '').trim();

  @override
  Widget build(BuildContext context) {
    final products = _farmProducts(context.watch<ProductsController>());

    final ownerName = _text('full_name').isNotEmpty
        ? _text('full_name')
        : widget.farm.name;
    final phone = _text('phone');
    final address = _text('address').isNotEmpty
        ? _text('address')
        : widget.farm.location;
    final district = _text('district');
    final place = [address, district].where((s) => s.isNotEmpty).join(', ');

    String dash(String value) => value.isEmpty ? '—' : value;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _PublicHeader(
              place: place.isEmpty ? widget.farm.location : place,
              profileImageUrl: resolveApiUrl(_info?['profile_image'] as String?),
              coverImageUrl: resolveApiUrl(_info?['cover_image'] as String?),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                28 + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ownerName,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.h2,
                  ),
                  const SizedBox(height: 2),
                  Text(widget.farm.name, style: AppTextStyles.bodySmall),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _FactTile(
                          icon: Icons.inventory_2_outlined,
                          label: context.l10n.t('activeListings'),
                          value: '${products.length}',
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _FactTile(
                          icon: Icons.map_outlined,
                          label: context.l10n.t('district'),
                          value: dash(district),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 26),

                  Text(context.l10n.t('farmDetails'), style: AppTextStyles.h3),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        _DetailRow(
                          label: context.l10n.t('owner'),
                          value: dash(_text('full_name')),
                        ),
                        const _RowDivider(),
                        _DetailRow(
                          label: context.l10n.t('phone'),
                          value: dash(phone),
                        ),
                        const _RowDivider(),
                        _DetailRow(
                          label: context.l10n.t('location'),
                          value: dash(address),
                        ),
                        const _RowDivider(),
                        _DetailRow(
                          label: context.l10n.t('district'),
                          value: dash(district),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 26),

                  Text(
                    context.l10n.t('produceFromFarm'),
                    style: AppTextStyles.h3,
                  ),
                  const SizedBox(height: 10),
                  if (products.isEmpty)
                    Text(
                      context.l10n.t('noActiveListings'),
                      style: AppTextStyles.bodyMedium,
                    )
                  else
                    for (final p in products) ...[
                      _ProduceTile(
                        produce: p,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProduceDetailScreen(produce: p),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

class _PublicHeader extends StatelessWidget {
  final String place;
  final String? profileImageUrl;
  final String? coverImageUrl;

  const _PublicHeader({
    required this.place,
    this.profileImageUrl,
    this.coverImageUrl,
  });

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: SizedBox(
        height: 280 + topInset * 0.5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            NetworkPhoto(
              url: coverImageUrl,
              fit: BoxFit.cover,
              fallback: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primaryDark, AppColors.primary],
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.landscape_outlined,
                  size: 72,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x66000000),
                    Color(0x00000000),
                    Color(0xB3000000),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
            // Back button (top-left).
            Positioned(
              top: topInset + 10,
              left: 12,
              child: Material(
                color: Colors.black.withValues(alpha: 0.35),
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: context.l10n.t('back'),
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.maybePop(context),
                ),
              ),
            ),
            // Profile picture (top-right).
            Positioned(
              top: topInset + 14,
              right: 16,
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: NetworkPhoto(
                    url: profileImageUrl,
                    fit: BoxFit.cover,
                    fallback: Container(
                      color: AppColors.surfaceMuted,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.person,
                        size: 42,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            // Location (bottom of the cover).
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

class _FactTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _FactTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppColors.primaryDark),
          const SizedBox(height: 10),
          Text(label, style: AppTextStyles.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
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
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: AppColors.border);
  }
}

class _ProduceTile extends StatelessWidget {
  final ProduceModel produce;
  final VoidCallback onTap;

  const _ProduceTile({required this.produce, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      produce.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${context.l10n.moneyPerUnit(produce.pricePerUnit, produce.unit)} · '
                      '${context.l10n.stock(produce.availableQuantity, produce.unit)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: AppColors.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
