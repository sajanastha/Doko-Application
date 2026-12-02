import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/segmented_toggle.dart';
import '../../../core/widgets/status_badge.dart';

enum _OrderState { pending, confirmed, declined }

class _IncomingOrder {
  final String shopName;
  final String location;
  final String timeAgo;
  final String items;
  final double price;
  final bool isPreOrder;
  _OrderState state;

  _IncomingOrder({
    required this.shopName,
    required this.location,
    required this.timeAgo,
    required this.items,
    required this.price,
    this.isPreOrder = false,
    this.state = _OrderState.pending,
  });
}

/// Farmer's incoming orders screen — the destination for the dashboard's
/// "2 orders need your response" alert and the "View order" link.
/// Accept/decline is the single most time-sensitive action in the whole
/// app (Section 1.9, Functional Requirements): a standing order has a
/// nightly cut-off, so an unanswered order directly costs a sale.
class IncomingOrdersScreen extends StatefulWidget {
  final bool showBackButton;

  const IncomingOrdersScreen({super.key, this.showBackButton = true});

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Today, 2 = Pre-order

  final List<_IncomingOrder> _orders = [
    _IncomingOrder(shopName: 'Hari Mini Mart', location: 'Boharatar', timeAgo: '12 minutes ago', items: 'Fresh tomatoes \u00b7 10 kg \u00d7 Rs 60', price: 600),
    _IncomingOrder(shopName: 'Bina Corner Store', location: 'Minbhawan', timeAgo: '1 hour ago', items: 'Cauliflower \u00b7 30 kg \u00d7 Rs 70', price: 2200, isPreOrder: true),
    _IncomingOrder(shopName: 'Asha Fresh Mart', location: 'Lalitpur', timeAgo: 'Accepted today', items: 'Tomatoes 20 kg + Spinach 10 kg', price: 1700, state: _OrderState.confirmed),
  ];

  void _respond(_IncomingOrder order, _OrderState newState) {
    setState(() => order.state = newState);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(newState == _OrderState.confirmed ? 'Order accepted' : 'Order declined')),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                    IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
                  Text(AppStrings.incomingOrders, style: AppTextStyles.h2),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SegmentedToggle(
                options: const [
                  SegmentedOption(icon: Icons.inbox_outlined, label: 'All'),
                  SegmentedOption(icon: Icons.today_outlined, label: 'Today'),
                  SegmentedOption(icon: Icons.schedule_outlined, label: 'Pre-order'),
                ],
                selectedIndex: _filterIndex,
                onChanged: (i) => setState(() => _filterIndex = i),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: _orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, i) => _buildOrderCard(_orders[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(_IncomingOrder order) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border, width: 0.6),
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
                    Text(order.shopName, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    Text('${order.location} \u00b7 ${order.timeAgo}', style: AppTextStyles.caption),
                  ],
                ),
              ),
              StatusBadge(
                label: order.state == _OrderState.confirmed
                    ? AppStrings.statusConfirmed
                    : (order.isPreOrder ? AppStrings.preOrder : 'New order'),
                type: order.state == _OrderState.confirmed
                    ? BadgeType.success
                    : (order.isPreOrder ? BadgeType.warning : BadgeType.info),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(order.items, style: AppTextStyles.bodySmall),
          const SizedBox(height: 8),
          Text('Rs ${order.price.toStringAsFixed(0)}', style: AppTextStyles.price.copyWith(fontSize: 16)),
          if (order.state == _OrderState.pending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _respond(order, _OrderState.declined),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(AppStrings.decline),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _respond(order, _OrderState.confirmed),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(order.isPreOrder ? AppStrings.acceptPreOrder : AppStrings.acceptOrder),
                  ),
                ),
              ],
            ),
          ] else if (order.state == _OrderState.confirmed) ...[
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {},
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryDark,
                  side: const BorderSide(color: AppColors.primaryDark),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                child: Text(AppStrings.markAsPacked),
              ),
            ),
          ],
        ],
      ),
    );
  }
}