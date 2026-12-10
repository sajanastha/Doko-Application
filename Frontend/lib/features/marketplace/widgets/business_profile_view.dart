import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/profile_header_images.dart';
import '../../../core/widgets/profile_widgets.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../l10n/app_localizations.dart';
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

  void _editShop(BuildContext context) {
    showEditProfileSheet(
      context,
      title: context.l10n.t('editShopDetails'),
      fields: [
        ProfileField('company_name', context.l10n.t('shopName')),
        ProfileField('business_type', context.l10n.t('businessType')),
        ProfileField('company_address', context.l10n.t('shopAddress')),
        ProfileField('full_name', context.l10n.t('ownerName')),
        ProfileField(
          'email',
          context.l10n.t('email'),
          keyboardType: TextInputType.emailAddress,
        ),
        ProfileField(
          'phone',
          context.l10n.t('phone'),
          keyboardType: TextInputType.phone,
        ),
        ProfileField(
          'contact_number',
          context.l10n.t('contactNumber'),
          keyboardType: TextInputType.phone,
        ),
        ProfileField(
          'products_interested',
          context.l10n.t('productsInterestedIn'),
        ),
        ProfileField(
          'business_description',
          context.l10n.t('businessDescription'),
        ),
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
        : (auth.displayName.isNotEmpty
              ? auth.displayName
              : context.l10n.t('yourShop'));
    final type = raw('business_type');
    final address = raw('company_address');
    final description = raw('business_description');
    final businessImage = raw('business_image');
    final coverImage = raw('cover_image');

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ProfileHeaderImages(
              coverImageUrl: coverImage.isEmpty ? null : coverImage,
              profileImageUrl: businessImage.isEmpty ? null : businessImage,
              place: address,
              coverFallbackIcon: Icons.storefront_outlined,
              avatarFallbackIcon: Icons.storefront_outlined,
              coverHeight: 150,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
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
                        ? context.l10n.t('businessBuyer')
                        : context.l10n.buyerWithType(type),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.bodySmall,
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
                          address.isEmpty
                              ? context.l10n.t('addShopAddress')
                              : address,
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
                        ? context.l10n.t('buyingFresh')
                        : description,
                    style: AppTextStyles.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: CustomButton(
                          label: context.l10n.t('editShop'),
                          onPressed: () => _editShop(context),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: CustomButton(
                          label: context.l10n.t('myOrders'),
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
                        for (var i = 0; i < 3; i++) ...[
                          _TabLabel(
                            text: context.l10n.t(
                              ['overview', 'orders', 'contact'][i],
                            ),
                            selected: _tab == i,
                            onTap: () => setState(() => _tab = i),
                          ),
                          const SizedBox(width: 22),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (_tab == 0) _overview(context, orders, v),
                  if (_tab == 1) _ordersTab(context, orders),
                  if (_tab == 2) _contactTab(context, v),

                  const SizedBox(height: 28),
                  OutlinedButton.icon(
                    onPressed: () => confirmLogout(context),
                    icon: const Icon(Icons.logout, size: 18),
                    label: Text(context.l10n.t('logOut')),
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

  Widget _overview(
    BuildContext context,
    OrdersController orders,
    String Function(String) v,
  ) {
    final all = orders.myOrders;
    final ongoing = all.where((o) => !o.isClosed).length;
    final completed = all.where((o) => o.status == 'completed').length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.t('buyingActivity'), style: AppTextStyles.h3),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _StatTile(
                value: '${all.length}',
                label: context.l10n.t('totalOrders'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                value: '$ongoing',
                label: context.l10n.t('ongoing'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatTile(
                value: '$completed',
                label: context.l10n.t('received'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(context.l10n.t('shopInformation'), style: AppTextStyles.h3),
        const SizedBox(height: 10),
        _InfoCard(
          rows: [
            _InfoRow(context.l10n.t('shopName'), v('company_name')),
            _InfoRow(context.l10n.t('businessType'), v('business_type')),
            _InfoRow(context.l10n.t('address'), v('company_address')),
            _InfoRow(
              context.l10n.t('productsInterestedIn'),
              v('products_interested'),
            ),
            _InfoRow(context.l10n.t('description'), v('business_description')),
          ],
        ),
      ],
    );
  }

  // ---- Orders ------------------------------------------------------------

  Widget _ordersTab(BuildContext context, OrdersController orders) {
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
                context.l10n.t('noOrdersYetBrowse'),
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
            Expanded(
              child: Text(
                context.l10n.t('recentOrders'),
                style: AppTextStyles.h3,
              ),
            ),
            TextButton(
              onPressed: widget.onOpenOrders,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
              ),
              child: Text(context.l10n.t('viewAll')),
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

  Widget _contactTab(BuildContext context, String Function(String) v) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(context.l10n.t('contactDetails'), style: AppTextStyles.h3),
        const SizedBox(height: 2),
        Text(
          context.l10n.t('contactDetailsSubtitle'),
          style: AppTextStyles.bodySmall,
        ),
        const SizedBox(height: 10),
        _InfoCard(
          rows: [
            _InfoRow(context.l10n.t('owner'), v('full_name')),
            _InfoRow(context.l10n.t('email'), v('email')),
            _InfoRow(context.l10n.t('phone'), v('phone')),
            _InfoRow(context.l10n.t('contactNumber'), v('contact_number')),
          ],
        ),
      ],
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
                  order.productName.isEmpty
                      ? context.l10n.t('order')
                      : order.productName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodyLarge.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${context.l10n.quantity(order.quantity, order.unit)} · '
                  '${context.l10n.money(order.totalPrice)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.bodySmall,
                ),
                if (order.createdAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    context.l10n.timeAgo(order.createdAt),
                    style: AppTextStyles.caption,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          StatusBadge(
            label: context.l10n.statusLabel(order.status),
            type: order.badgeType,
          ),
        ],
      ),
    );
  }
}
