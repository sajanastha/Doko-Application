import 'package:flutter/material.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/segmented_toggle.dart';
import '../models/produce_model.dart';
import '../models/farm_model.dart';
import '../widgets/produce_card.dart';
import '../widgets/farm_card.dart';
import 'produce_detail_screen.dart';

/// Full Browse screen — the "look at farms OR products" view reached via
/// "View all" on the dashboard. Products render as a 2-column grid
/// (better for comparing many items at once); Farms render as a
/// full-width vertical list (each card needs more room for the
/// call/WhatsApp footer and farm stats than a grid cell allows).
class BrowseScreen extends StatefulWidget {
  final int initialTabIndex; // 0 = Products, 1 = Farms

  const BrowseScreen({super.key, this.initialTabIndex = 0});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  late int _tabIndex = widget.initialTabIndex;

  @override
  Widget build(BuildContext context) {
    final isProducts = _tabIndex == 0;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Text('Browse', style: AppTextStyles.h2),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.border, width: 0.6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.search, color: AppColors.textSecondary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isProducts ? 'Search produce' : 'Search farms',
                        style: AppTextStyles.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                    ),
                    Icon(Icons.tune, color: AppColors.textSecondary, size: 18),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SegmentedToggle(
                options: const [
                  SegmentedOption(icon: Icons.shopping_basket_outlined, label: 'Products'),
                  SegmentedOption(icon: Icons.landscape_outlined, label: 'Farms'),
                ],
                selectedIndex: _tabIndex,
                onChanged: (i) => setState(() => _tabIndex = i),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: isProducts ? _buildProductsGrid() : _buildFarmsList()),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsGrid() {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: demoProduce.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 14,
        crossAxisSpacing: 14,
        childAspectRatio: 0.72,
      ),
      itemBuilder: (context, i) => ProduceCard(
        produce: demoProduce[i],
        width: double.infinity,
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ProduceDetailScreen(produce: demoProduce[i])),
        ),
      ),
    );
  }

  Widget _buildFarmsList() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: demoFarms.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, i) => FarmCard(farm: demoFarms[i], onTap: () {}),
    );
  }
}