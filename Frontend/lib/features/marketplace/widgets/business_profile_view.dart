import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/asset_photo.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/profile_widgets.dart';
import '../../../core/widgets/status_badge.dart';
import '../../auth/controllers/auth_controller.dart';
import '../controllers/orders_controller.dart';
import '../models/order_model.dart';

/// "Account" tab for business buyers (shops, factories, restaurants...).
///
/// Optional photos in `assets/images/` (extension and case do not matter):
///   * Business_banner.<jpg|png|...>  -> wide banner at the top
///   * Shop_logo.<jpg|png|...>        -> square shop logo
/// Without them a green banner and a shop icon are shown.
class BusinessProfileView extends StatefulWidget {
  /// Called when the shop owner wants to see all orders (switches tab).
  final VoidCallback? onOpenOrders;

  const BusinessProfileView({super.key, this.onOpenOrders});

  @override
  State<BusinessProfileView> createState() => _BusinessProfileViewState();
}

class _BusinessProfileViewState extends State<BusinessProfileView> {
  int _tab = 0; // 0 Overview, 1 Orders, 2 Contact

  static const _tabs = ['Overview', 'Orders', 'Contact'];

  void _editShop(BuildContext context) {
    showEditProfileSheet(
      context,
      title: 'Edit shop details',
      fields: const [
        ProfileField('company_name', 'Shop name'),
        ProfileField('business_type', 'Business type'),
        ProfileField('company_address', 'Shop address'),
        ProfileField('full_name', 'Owner name'),
        ProfileField(
          'email',
          'Email',
          keyboardType: TextInputType.emailAddress,
        ),
        ProfileField('phone', 'Phone', keyboardType: TextInputType.phone),
        ProfileField(
          'contact_number',
          'Contact number',
          keyboardType: TextInputType.phone,
        ),
        ProfileField(
          'products_interested',
          'Products interested in purchasing',
        ),
        ProfileField('business_description', 'Business description'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final orders = context.watch<OrdersController>();
    final profile = auth.profile ?? const <String, dynamic>{};

    String raw(String key) => (profile[key] as String? ?? '').trim();
    String v(String key) => raw(key).isEmpty ? '—' : raw(key);

    final shopName = raw('company_name').isNotEmpty
        ? raw('company_name')
        : (auth.displayName.isNotEmpty ? auth.displayName : 'Your shop');
    final type = raw('business_type');
    final address = raw('company_address');
    final description = raw('business_description');
    final businessImage = raw('business_image');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Banner(),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo + name.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(17),
                          child: businessImage.isEmpty
                              ? AssetPhoto(
                                  names: const [
                                    'shop_logo',
                                    'logo',
                                    'business_logo',
                                  ],
                                  fallback: Container(
                                    color: AppColors.primaryLight.withValues(
                                      alpha: 0.18,
                                    ),
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.storefront_outlined,
                                      size: 34,
                                      color: AppColors.primaryDark,
                                    ),
                                  ),
                                )
                              : Image.network(
                                  businessImage,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                        Icons.storefront_outlined,
                                        size: 34,
                                        color: AppColors.primaryDark,
                                      ),
                                ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              shopName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.h2,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              type.isEmpty
                                  ? 'Business buyer'
                                  : 'Business buyer · $type',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(
                        Icons.place_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          address.isEmpty ? 'Add your shop address' : address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description.isEmpty
                        ? 'Buying fresh produce straight from local farmers.'
                        : description,
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          label: 'Edit shop',
                          onPressed: () => _editShop(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          label: 'My orders',
                          isOutlined: true,
                          onPressed: widget.onOpenOrders,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 22),

                  // Tabs.
                  Container(
                    decoration: const BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: AppColors.border),
                      ),
                    ),
                    child: Row(
                      children: [
                        for (var i = 0; i < _tabs.length; i++) ...[
                          _TabLabel(
                            text: _tabs[i],
                            selected: _tab == i,
                            onTap: () => setState(() => _tab = i),
                          ),
                          const SizedBox(width: 22),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (_tab == 0) _overview(orders, v),
                  if (_tab == 1) _ordersTab(orders),
                  if (_tab == 2) _contactTab(v),

                  const SizedBox(height: 28),
                  OutlinedButton.icon(
                    onPressed: () => confirmLogout(context),
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Log out'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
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

  // ---- Overview ----------------------------------------------------------

  Widget _overview(OrdersController orders, String Function(String) v) {
    final all = orders.myOrders;
    final ongoing = all.where((o) => !o.isClosed).length;
    final completed = all.where((o) => o.status == 'completed').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Buying activity', style: AppTextStyles.h3),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatTile(value: '${all.length}', label: 'Total orders'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(value: '$ongoing', label: 'Ongoing'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(value: '$completed', label: 'Received'),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text('Shop information', style: AppTextStyles.h3),
        const SizedBox(height: 10),
        _InfoCard(
          rows: [
            _InfoRow('Shop name', v('company_name')),
            _InfoRow('Business type', v('business_type')),
            _InfoRow('Address', v('company_address')),
            _InfoRow('Products interested in', v('products_interested')),
            _InfoRow('Description', v('business_description')),
          ],
        ),
      ],
    );
  }

  // ---- Orders ------------------------------------------------------------

  Widget _ordersTab(OrdersController orders) {
    final recent = orders.myOrders.take(3).toList();

    if (orders.isLoadingMine && recent.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (recent.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.receipt_long_outlined,
              color: AppColors.textSecondary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'No orders yet. Browse produce and place your first order.',
                style: AppTextStyles.bodyMedium,
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: Text('Recent orders', style: AppTextStyles.h3)),
            TextButton(
              onPressed: widget.onOpenOrders,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
              ),
              child: const Text('View all'),
            ),
          ],
        ),
        const SizedBox(height: 4),
        for (final order in recent) ...[
          _RecentOrderTile(order: order),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  // ---- Contact -----------------------------------------------------------

  Widget _contactTab(String Function(String) v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Contact details', style: AppTextStyles.h3),
        const SizedBox(height: 2),
        Text(
          'Keep these up to date so farmers can reach you.',
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 10),
        _InfoCard(
          rows: [
            _InfoRow('Owner', v('full_name')),
            _InfoRow('Email', v('email')),
            _InfoRow('Phone', v('phone')),
            _InfoRow('Contact number', v('contact_number')),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Banner
// ---------------------------------------------------------------------------

class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return SizedBox(
      height: 150 + topInset,
      child: AssetPhoto(
        names: const ['business_banner', 'banner', 'shop_banner'],
        fallback: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [AppColors.primaryDark, AppColors.primary],
            ),
          ),
          padding: EdgeInsets.fromLTRB(20, topInset + 12, 20, 18),
          child: Stack(
            children: [
              Positioned(
                right: -6,
                top: 6,
                child: Icon(
                  Icons.eco,
                  size: 96,
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              Align(
                alignment: Alignment.bottomLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BUYING BETTER, TOGETHER',
                      style: AppTextStyles.caption.copyWith(
                        color: Colors.white70,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Straight from\nlocal farms.',
                      style: AppTextStyles.h1.copyWith(
                        color: Colors.white,
                        fontSize: 26,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

class _TabLabel extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _TabLabel({
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 10),
            child: Text(
              text,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: selected
                    ? AppColors.primaryDark
                    : AppColors.textSecondary,
              ),
            ),
          ),
          Container(
            height: 2.5,
            width: 40,
            color: selected ? AppColors.primaryDark : Colors.transparent,
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final String value;
  final String label;

  const _StatTile({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTextStyles.h2),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String value;
  const _InfoRow(this.label, this.value);
}

class _InfoCard extends StatelessWidget {
  final List<_InfoRow> rows;

  const _InfoCard({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, thickness: 1, color: AppColors.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      rows[i].label,
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      rows[i].value,
                      textAlign: TextAlign.right,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  final OrderModel order;

  const _RecentOrderTile({required this.order});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  order.productName.isEmpty ? 'Order' : order.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${order.quantityLabel} · ${order.priceLabel}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall,
                ),
                if (order.timeAgo.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(order.timeAgo, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusBadge(label: order.statusLabel, type: order.badgeType),
        ],
      ),
    );
  }
}
