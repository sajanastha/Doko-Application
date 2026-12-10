import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../models/order_model.dart';

/// Read-only order view used by notification deep links.
class OrderDetailsScreen extends StatefulWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  OrderModel? _order;
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final data = await ApiService.instance.getOrder(widget.orderId);
      if (!mounted) return;
      setState(() => _order = OrderModel.fromJson(data));
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _error = e.message);
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = 'Could not load this order.');
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        title: Text(context.l10n.t('viewOrder'), style: AppTextStyles.h3),
      ),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const LoadingView();
    if (_error != null) {
      return ErrorView(message: _error!, onRetry: _load);
    }

    final order = _order;
    final l10n = context.l10n;
    if (order == null) {
      return EmptyView(
        icon: Icons.receipt_long_outlined,
        title: l10n.t('noOrdersHere'),
      );
    }

    final isFarmer = context.read<AuthController>().isFarmer;
    final counterpart = isFarmer ? order.buyerUsername : order.farmerUsername;

    return RefreshIndicator(
      color: AppColors.primaryDark,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        children: [
          Container(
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
                      child: Text(
                        l10n.orderNumber(order.id),
                        style: AppTextStyles.h3,
                      ),
                    ),
                    StatusBadge(
                      label: l10n.statusLabel(order.status),
                      type: order.badgeType,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _row(l10n.t('produce'), order.productName),
                _row(
                  isFarmer ? l10n.t('shopOwner') : l10n.t('farmer'),
                  counterpart,
                ),
                _row(
                  l10n.t('quantity'),
                  l10n.quantity(order.quantity, order.unit),
                ),
                _row(
                  l10n.t('price'),
                  l10n.moneyPerUnit(order.unitPrice, order.unit),
                ),
                _row(l10n.t('total'), l10n.money(order.totalPrice)),
                _row(l10n.t('status'), l10n.statusLabel(order.status)),
                _row(l10n.t('placed'), l10n.timeAgo(order.createdAt)),
                if (order.note.isNotEmpty) _row(l10n.t('note'), order.note),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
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
  }
}
