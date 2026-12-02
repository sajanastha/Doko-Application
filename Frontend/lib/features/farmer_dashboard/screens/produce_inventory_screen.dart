import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/segmented_toggle.dart';
import '../../../core/widgets/status_badge.dart';
import '../../marketplace/models/produce_model.dart';

/// Farmer's produce inventory screen — the destination for the
/// dashboard's "Your produce \u2192 View all" link. Reuses ProduceModel
/// since a farmer's own listing and a shop owner's view of that same
/// listing are the same underlying data, just shown differently.
class ProduceInventoryScreen extends StatefulWidget {
  final bool showBackButton;

  const ProduceInventoryScreen({super.key, this.showBackButton = true});

  @override
  State<ProduceInventoryScreen> createState() => _ProduceInventoryScreenState();
}

class _ProduceInventoryScreenState extends State<ProduceInventoryScreen> {
  int _filterIndex = 0; // All / Available / Surplus / Pre-order

  List<ProduceModel> get _filtered {
    switch (_filterIndex) {
      case 1:
        return demoProduce.where((p) => !p.isSurplus && !p.isPreOrder).toList();
      case 2:
        return demoProduce.where((p) => p.isSurplus).toList();
      case 3:
        return demoProduce.where((p) => p.isPreOrder).toList();
      default:
        return demoProduce;
    }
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
                  Text(AppStrings.myProduce, style: AppTextStyles.h2),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: SegmentedToggle(
                options: const [
                  SegmentedOption(icon: Icons.grid_view, label: 'All'),
                  SegmentedOption(icon: Icons.check_circle_outline, label: 'Available'),
                  SegmentedOption(icon: Icons.bolt, label: 'Surplus'),
                  SegmentedOption(icon: Icons.schedule_outlined, label: 'Pre-order'),
                ],
                selectedIndex: _filterIndex,
                onChanged: (i) => setState(() => _filterIndex = i),
              ),
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 90),
                itemCount: _filtered.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, i) => _buildListingTile(_filtered[i]),
              ),
            ),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: CustomButton(
          label: AppStrings.addProduceListing,
          icon: Icons.add,
          onPressed: () {
            // TODO: navigate to AddEditProduceScreen once it's built
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Add produce listing \u2014 screen coming next')),
            );
          },
        ),
      ),
    );
  }

  Widget _buildListingTile(ProduceModel produce) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border, width: 0.6),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.asset(
              produce.imageAsset,
              height: 56,
              width: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => Container(
                height: 56,
                width: 56,
                color: AppColors.surfaceMuted,
                child: Icon(Icons.eco_outlined, color: AppColors.primaryLight),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(produce.name, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text('Rs ${produce.pricePerKg.toStringAsFixed(0)}/kg \u00b7 Min 5 kg', style: AppTextStyles.caption),
                if (produce.isSurplus || produce.isPreOrder) ...[
                  const SizedBox(height: 4),
                  StatusBadge(
                    label: produce.isSurplus ? 'Surplus' : AppStrings.preOrder,
                    type: produce.isSurplus ? BadgeType.surplus : BadgeType.warning,
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit_outlined, color: AppColors.textSecondary, size: 20),
            onPressed: () {
              // TODO: navigate to AddEditProduceScreen(produce: produce)
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Edit ${produce.name} \u2014 screen coming next')),
              );
            },
          ),
        ],
      ),
    );
  }
}