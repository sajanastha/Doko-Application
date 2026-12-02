import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../models/produce_model.dart';

class _PriceOption {
  final String farmName;
  final String location;
  final double pricePerKg;
  const _PriceOption({required this.farmName, required this.location, required this.pricePerKg});
}

/// Produce detail screen — the destination for tapping a ProduceCard on
/// the dashboard or Browse screen. Includes the farmer price comparison
/// (the single most important feature from the original project brief:
/// letting a shop owner see whether this is actually a better deal than
/// their usual mandi trip before committing to an order).
class ProduceDetailScreen extends StatefulWidget {
  final ProduceModel produce;

  const ProduceDetailScreen({super.key, required this.produce});

  @override
  State<ProduceDetailScreen> createState() => _ProduceDetailScreenState();
}

class _ProduceDetailScreenState extends State<ProduceDetailScreen> {
  late int _selectedOptionIndex = 0;
  int _quantityKg = 10;
  static const int _minOrderKg = 5;

  late final List<_PriceOption> _options = [
    _PriceOption(farmName: widget.produce.farmName, location: 'Lalitpur, Khokana', pricePerKg: widget.produce.pricePerKg),
    const _PriceOption(farmName: 'Hillside Growers', location: 'Bhaktapur, Nagarkot', pricePerKg: 65),
    const _PriceOption(farmName: 'Green Valley', location: 'Kathmandu, Tokha', pricePerKg: 58),
  ];

  double get _totalPrice => _options[_selectedOptionIndex].pricePerKg * _quantityKg;

  @override
  Widget build(BuildContext context) {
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
                    Text(widget.produce.name, style: AppTextStyles.h1),
                    const SizedBox(height: 6),
                    Text(
                      'Rs ${_options[_selectedOptionIndex].pricePerKg.toStringAsFixed(0)} / kg',
                      style: AppTextStyles.price.copyWith(fontSize: 22),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Picked today \u00b7 ${widget.produce.rating} rating',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 24),

                    Text(AppStrings.comparePrices, style: AppTextStyles.h3),
                    const SizedBox(height: 4),
                    Text(
                      'Some produce is the same price everywhere. Choose your farmer.',
                      style: AppTextStyles.bodySmall.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 12),
                    ...List.generate(_options.length, (i) => _buildPriceOptionCard(i)),

                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(AppStrings.yourQuantity, style: AppTextStyles.h3),
                        _buildQuantityStepper(),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${AppStrings.minimumOrder}: $_minOrderKg kg \u00b7 add in 5 kg steps', style: AppTextStyles.caption),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => Navigator.pop(context)),
          IconButton(icon: const Icon(Icons.favorite_border), onPressed: () {}),
        ],
      ),
    );
  }

  Widget _buildImage() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Image.asset(
            widget.produce.imageAsset,
            height: 200,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 200,
              color: AppColors.surfaceMuted,
              child: Icon(Icons.eco_outlined, color: AppColors.primaryLight, size: 50),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPriceOptionCard(int i) {
    final option = _options[i];
    final selected = i == _selectedOptionIndex;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: () => setState(() => _selectedOptionIndex = i),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: selected ? AppColors.primaryLight.withOpacity(0.15) : AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: selected ? AppColors.primaryDark : AppColors.border, width: selected ? 1.3 : 0.6),
          ),
          child: Row(
            children: [
              Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off, color: selected ? AppColors.primaryDark : AppColors.border, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(option.farmName, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                    Text(option.location, style: AppTextStyles.caption),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(20)),
                child: Text('Rs ${option.pricePerKg.toStringAsFixed(0)}/kg', style: AppTextStyles.bodySmall.copyWith(fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildQuantityStepper() {
    return Row(
      children: [
        _stepperButton(Icons.remove, () {
          if (_quantityKg > _minOrderKg) setState(() => _quantityKg -= 5);
        }),
        SizedBox(width: 40, child: Center(child: Text('$_quantityKg kg', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)))),
        _stepperButton(Icons.add, () => setState(() => _quantityKg += 5)),
      ],
    );
  }

  Widget _stepperButton(IconData icon, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(color: AppColors.surfaceMuted, borderRadius: BorderRadius.circular(8)),
        child: Icon(icon, size: 16, color: AppColors.primaryDark),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 10, offset: Offset(0, -2))],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Total', style: AppTextStyles.caption),
                Text('Rs ${_totalPrice.toStringAsFixed(0)}', style: AppTextStyles.price.copyWith(fontSize: 20)),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: CustomButton(
                label: AppStrings.addToCart,
                icon: Icons.shopping_basket_outlined,
                onPressed: () {
                  // TODO: push to CartController once cart state exists
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Added $_quantityKg kg to cart \u2014 Rs ${_totalPrice.toStringAsFixed(0)}')),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}