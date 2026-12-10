import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/network_photo.dart';
import '../../../core/widgets/payment_arrangement_notice.dart';
import '../../../core/localization/dashboard_profile_localizations.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/services/api_service.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../chat/controllers/conversations_controller.dart';
import '../../chat/screens/chat_screen.dart';
import '../controllers/orders_controller.dart';
import '../controllers/products_controller.dart';
import '../models/farm_model.dart';
import '../models/produce_model.dart';
import '../widgets/produce_photo.dart';
import 'farm_public_profile_screen.dart';

/// Produce detail screen — the destination for tapping a ProduceCard.
///
/// "Compare local farmers" is real: it lists every active listing with the
/// same name (from the backend product list), so a shop owner can pick the
/// cheapest farmer. "Place order" sends POST /api/orders/.
class ProduceDetailScreen extends StatefulWidget {
  final ProduceModel produce;

  const ProduceDetailScreen({super.key, required this.produce});

  @override
  State<ProduceDetailScreen> createState() => _ProduceDetailScreenState();
}

class _ProduceDetailScreenState extends State<ProduceDetailScreen> {
  late List<ProduceModel> _options;
  int _selectedOptionIndex = 0;
  double _quantity = 1;
  bool _isOrdering = false;
  bool _isOpeningChat = false;
  Map<String, dynamic>? _farmerInfo;

  ProduceModel get _selected => _options[_selectedOptionIndex];

  /// Step size for the +/- buttons — always exactly 1 unit.
  double get _step => 1;

  double get _totalPrice => _selected.pricePerUnit * _quantity;

  @override
  void initState() {
    super.initState();
    _options = _buildOptions();
    _resetQuantity();
    _loadFarmerInfo();
  }

  List<ProduceModel> _buildOptions() {
    final all = context.read<ProductsController>().products;
    final sameName = all
        .where(
          (p) =>
              p.name.trim().toLowerCase() ==
              widget.produce.name.trim().toLowerCase(),
        )
        .toList();
    // Always include the product that was tapped, and show it first.
    final others = sameName.where((p) => p.id != widget.produce.id).toList()
      ..sort((a, b) => a.pricePerUnit.compareTo(b.pricePerUnit));
    return [widget.produce, ...others];
  }

  void _resetQuantity() {
    final available = _selected.availableQuantity;
    _quantity = available < _step ? available : _step;
  }

  Future<void> _loadFarmerInfo() async {
    final id = _selected.id;
    final info = await context.read<ProductsController>().loadFarmerInfo(id);
    if (!mounted || id != _selected.id) return;
    setState(() => _farmerInfo = info);
  }

  void _selectOption(int i) {
    setState(() {
      _selectedOptionIndex = i;
      _farmerInfo = null;
      _resetQuantity();
    });
    _loadFarmerInfo();
  }

  Future<void> _messageFarmer() async {
    final currentProfileId = context.read<AuthController>().profileId;
    final farmerId = _farmerInfo?['id'];
    final participantId = farmerId is int
        ? farmerId
        : int.tryParse('$farmerId');
    if (currentProfileId == null || participantId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.t('farmerDetailsUnavailable'))),
      );
      return;
    }

    setState(() => _isOpeningChat = true);
    final conversations = context.read<ConversationsController>();
    final conversation = await conversations.openProductConversation(
      participantId: participantId,
      productId: _selected.id,
      currentProfileId: currentProfileId,
    );
    if (!mounted) return;
    setState(() => _isOpeningChat = false);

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

  Future<void> _viewFarmerProfile() async {
    final farm = FarmModel(
      id: _selected.farmerId,
      name: '${_selected.farmName}\'s Farm',
      location: _selected.location,
      activeListings:
          _options.where((p) => p.farmerId == _selected.farmerId).length,
    );
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FarmPublicProfileScreen(farm: farm),
      ),
    );
  }

  Future<void> _placeOrder() async {
    if (_quantity <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.t('enterValidQuantity'))),
      );
      return;
    }
    setState(() => _isOrdering = true);
    final error = await context.read<OrdersController>().placeOrder(
      productId: _selected.id,
      quantity: _quantity,
    );
    if (!mounted) return;
    setState(() => _isOrdering = false);

    if (error != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.l10n.errorMessage(error))));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.t('orderSent')),
        backgroundColor: AppColors.success,
      ),
    );
    // Refresh the stock figures shown in the lists.
    context.read<ProductsController>().loadProducts(keepFilters: true);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = _selected;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(context),
              _buildImage(),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: AppTextStyles.h1),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.moneyPerUnit(p.pricePerUnit, p.unit),
                      style: AppTextStyles.price.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${context.l10n.stock(p.availableQuantity, p.unit)} · '
                      '${context.l10n.produceCategory(p.category, p.otherCategory)}',
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (p.description.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Text(p.description, style: AppTextStyles.bodyMedium),
                    ],
                    const SizedBox(height: 20),
                    _buildFarmerCard(),
                    const SizedBox(height: 16),
                    if (_farmerInfo != null) ...[
                      Row(
                        children: [
                          Expanded(
                            child: CustomButton(
                              label: context.l10n.t('messageFarmer'),
                              icon: Icons.chat_bubble_outline,
                              onPressed: _isOpeningChat ? null : _messageFarmer,
                              isLoading: _isOpeningChat,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _isOpeningChat
                                  ? null
                                  : _viewFarmerProfile,
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.primaryDark,
                                side: const BorderSide(
                                    color: AppColors.primaryDark),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                minimumSize: const Size.fromHeight(50),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                      Icons.person_outline, size: 20),
                                  const SizedBox(width: 8),
                                  Text(
                                      DashboardProfileLocalizations.of(context)
                                          .t('viewProfile')),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),

                    Text(
                      context.l10n.t('comparePrices'),
                      style: AppTextStyles.h3,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _options.length > 1
                          ? context.l10n.t('sameProduceOther')
                          : context.l10n.t('noOtherFarmer'),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(
                      _options.length,
                      (i) => _buildPriceOptionCard(i),
                    ),

                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          context.l10n.t('yourQuantity'),
                          style: AppTextStyles.h3,
                        ),
                        _buildQuantityStepper(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      context.l10n.upToAvailable(
                        '${_qtyText(p.availableQuantity)} ${p.unit}',
                      ),
                      style: AppTextStyles.caption,
                    ),
                    const SizedBox(height: 16),
                    PaymentArrangementNotice(
                      onArrangeOnlinePayment: _isOpeningChat
                          ? null
                          : _messageFarmer,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }

  Widget _buildImage() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: ProducePhoto(
          produce: _selected,
          height: 200,
          width: double.infinity,
          iconSize: 50,
        ),
      ),
    );
  }

  Widget _buildFarmerCard() {
    final info = _farmerInfo;
    final name = (info?['full_name'] as String? ?? '').trim();
    final phone = (info?['phone'] as String? ?? '').trim();
    final place = [
      info?['address'],
      info?['district'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');
    final profilePictureUrl = resolveApiUrl(
      (info?['profile_picture'] as String?) ?? (info?['farmer_image'] as String?),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: ClipOval(
              child: NetworkPhoto(
                url: profilePictureUrl,
                fit: BoxFit.cover,
                fallback: Container(
                  color: AppColors.surfaceMuted,
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.agriculture_outlined,
                    color: AppColors.primaryDark,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isNotEmpty ? name : _selected.farmName,
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (place.isNotEmpty || _selected.location.isNotEmpty)
                  Text(
                    place.isNotEmpty ? place : _selected.location,
                    style: AppTextStyles.caption,
                  ),
                if (phone.isNotEmpty) Text(phone, style: AppTextStyles.caption),
              ],
            ),
          ),
          IconButton(
            tooltip: context.l10n.t('messageFarmer'),
            onPressed: _isOpeningChat || _farmerInfo == null
                ? null
                : _messageFarmer,
            icon: _isOpeningChat
                ? const SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(
                    Icons.chat_bubble_outline,
                    color: AppColors.primaryDark,
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceOptionCard(int i) {
    final option = _options[i];
    final selected = i == _selectedOptionIndex;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => _selectOption(i),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.primaryLight.withValues(alpha: 0.15)
                : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? AppColors.primaryDark : AppColors.border,
              width: selected ? 1.3 : 0.6,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.primaryDark : AppColors.border,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.farmName,
                      style: AppTextStyles.bodyMedium.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(option.location, style: AppTextStyles.caption),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  context.l10n.moneyPerUnit(option.pricePerUnit, option.unit),
                  style: AppTextStyles.bodySmall.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _qtyText(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  Widget _buildQuantityStepper() {
    return Row(
      children: [
        _stepperButton(Icons.remove, () {
          final next = _quantity - _step;
          if (next > 0) setState(() => _quantity = next);
        }),
        SizedBox(
          width: 72,
          child: Center(
            child: Text(
              '${_qtyText(_quantity)} ${_selected.unit}',
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        _stepperButton(Icons.add, () {
          final next = _quantity + _step;
          if (next <= _selected.availableQuantity) {
            setState(() => _quantity = next);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(context.l10n.t('allTheStock'))),
            );
          }
        }),
      ],
    );
  }

  Widget _stepperButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 16, color: AppColors.primaryDark),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(context.l10n.t('total'), style: AppTextStyles.caption),
                Text(
                  context.l10n.money(_totalPrice),
                  style: AppTextStyles.price.copyWith(fontSize: 20),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CustomButton(
                label: context.l10n.t('placeOrder'),
                icon: Icons.shopping_basket_outlined,
                isLoading: _isOrdering,
                onPressed: _placeOrder,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
