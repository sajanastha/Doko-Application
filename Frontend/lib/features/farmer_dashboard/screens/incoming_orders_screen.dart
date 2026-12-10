import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/segmented_toggle.dart';
import '../../../core/widgets/payment_arrangement_notice.dart';
import '../../../core/widgets/state_views.dart';
import '../../../core/widgets/status_badge.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../chat/controllers/conversations_controller.dart';
import '../../chat/screens/chat_screen.dart';
import '../../marketplace/controllers/orders_controller.dart';
import '../../marketplace/models/order_model.dart';

/// Farmer's incoming orders — GET /api/orders/incoming/.
/// Accept / Decline call POST /api/orders/<id>/accept|reject/. Accepting
/// reduces the product's stock on the server.
class IncomingOrdersScreen extends StatefulWidget {
  final bool showBackButton;

  const IncomingOrdersScreen({super.key, this.showBackButton = true});

  @override
  State<IncomingOrdersScreen> createState() => _IncomingOrdersScreenState();
}

class _IncomingOrdersScreenState extends State<IncomingOrdersScreen> {
  int _filterIndex = 0; // 0 = All, 1 = Pending, 2 = Accepted, 3 = Closed
  String? _busyOrderId;
  String? _openingChatId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<OrdersController>().loadIncoming();
    });
  }

  bool _matches(OrderModel o) {
    switch (_filterIndex) {
      case 1:
        return o.isPending;
      case 2:
        return o.isAccepted;
      case 3:
        return o.isClosed;
      default:
        return true;
    }
  }

  Future<void> _respond(OrderModel order, String action) async {
    setState(() => _busyOrderId = order.id);
    final error = await context.read<OrdersController>().act(
      order,
      action,
      asFarmer: true,
    );
    if (!mounted) return;
    setState(() => _busyOrderId = null);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          error == null
              ? context.l10n.t(
                  action == 'accept' ? 'orderAccepted' : 'orderDeclined',
                )
              : context.l10n.errorMessage(error),
        ),
      ),
    );
  }

  Future<void> _openChat(OrderModel order) async {
    final currentProfileId = context.read<AuthController>().profileId;
    final buyerId = order.buyerProfileId;
    if (currentProfileId == null || buyerId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.t('shopDetailsUnavailable'))),
      );
      return;
    }

    setState(() => _openingChatId = order.id);
    final conversations = context.read<ConversationsController>();
    final conversation = await conversations.openOrderConversation(
      participantId: buyerId,
      orderId: order.id,
      currentProfileId: currentProfileId,
    );
    if (!mounted) return;
    setState(() => _openingChatId = null);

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
      return;
    }

    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ChatScreen(conversation: conversation)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orders = context.watch<OrdersController>();
    final items = orders.incoming.where(_matches).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    )
                  else
                    const SizedBox(width: 12),
                  Text(
                    context.l10n.t('incomingOrders'),
                    style: AppTextStyles.h2,
                  ),
                  const Spacer(),
                  IconButton(
                    tooltip: context.l10n.t('refresh'),
                    icon: const Icon(Icons.refresh),
                    onPressed: orders.loadIncoming,
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SegmentedToggle(
                options: [
                  SegmentedOption(
                    icon: Icons.inbox_outlined,
                    label: context.l10n.t('all'),
                  ),
                  SegmentedOption(
                    icon: Icons.hourglass_empty,
                    label: context.l10n.t('pending'),
                  ),
                  SegmentedOption(
                    icon: Icons.check_circle_outline,
                    label: context.l10n.t('accepted'),
                  ),
                  SegmentedOption(
                    icon: Icons.history,
                    label: context.l10n.t('closed'),
                  ),
                ],
                selectedIndex: _filterIndex,
                onChanged: (i) => setState(() => _filterIndex = i),
              ),
            ),
            Expanded(child: _buildList(orders, items)),
          ],
        ),
      ),
    );
  }

  Widget _buildList(OrdersController orders, List<OrderModel> items) {
    if (orders.isLoadingIncoming && orders.incoming.isEmpty) {
      return const LoadingView();
    }
    if (orders.errorIncoming != null && orders.incoming.isEmpty) {
      return ErrorView(
        message: orders.errorIncoming!,
        onRetry: orders.loadIncoming,
      );
    }
    if (items.isEmpty) {
      return EmptyView(
        icon: Icons.inbox_outlined,
        title: context.l10n.t('noOrdersHere'),
        subtitle: context.l10n.t('newOrdersFromShops'),
      );
    }
    return RefreshableList(
      onRefresh: orders.loadIncoming,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _buildOrderCard(items[i]),
      ),
    );
  }

  Widget _buildOrderCard(OrderModel order) {
    final busy = _busyOrderId == order.id;
    final shop = order.buyerUsername.contains('@')
        ? order.buyerUsername.split('@').first
        : order.buyerUsername;

    return Container(
      padding: const EdgeInsets.all(14),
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
                      shop,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      context.l10n.timeAgo(order.createdAt),
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: order.isPending
                    ? context.l10n.t('newOrder')
                    : context.l10n.statusLabel(order.status),
                type: order.isPending ? BadgeType.info : order.badgeType,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '${order.productName} · '
            '${context.l10n.quantity(order.quantity, order.unit)} × '
            '${context.l10n.money(order.unitPrice)}',
            style: AppTextStyles.bodySmall,
          ),
          if (order.note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              '${context.l10n.t('note')}: ${order.note}',
              style: AppTextStyles.caption,
            ),
          ],
          const SizedBox(height: 8),
          Text(
            context.l10n.money(order.totalPrice),
            style: AppTextStyles.price.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 10),
          PaymentArrangementNotice(
            onArrangeOnlinePayment: _openingChatId == order.id
                ? null
                : () => _openChat(order),
          ),
          if (order.isPending) ...[
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: busy ? null : () => _respond(order, 'reject'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: const BorderSide(color: AppColors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(context.l10n.t('decline')),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: busy ? null : () => _respond(order, 'accept'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: busy
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(context.l10n.t('acceptOrder')),
                  ),
                ),
              ],
            ),
          ] else if (order.isAccepted) ...[
            const SizedBox(height: 8),
            Text(
              context.l10n.t('waitingForShopConfirm'),
              style: AppTextStyles.caption,
            ),
          ],
        ],
      ),
    );
  }
}
