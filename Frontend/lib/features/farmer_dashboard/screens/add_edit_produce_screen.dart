import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../marketplace/controllers/products_controller.dart';
import '../../marketplace/models/produce_model.dart';

/// Create or edit a produce listing (POST / PATCH /api/marketplace/products/).
/// Pass [produce] to edit; leave it null to add a new one.
class AddEditProduceScreen extends StatefulWidget {
  final ProduceModel? produce;

  const AddEditProduceScreen({super.key, this.produce});

  @override
  State<AddEditProduceScreen> createState() => _AddEditProduceScreenState();
}

class _AddEditProduceScreenState extends State<AddEditProduceScreen> {
  // Values the backend accepts (marketplace.models.ProductCategory / QuantityUnit).
  static const _categories = {
    'wheat': 'Wheat',
    'rice': 'Rice',
    'maize': 'Maize',
    'soybean': 'Soybean',
    'other': 'Other (vegetables, fruit...)',
  };
  static const _units = ['kg', 'quintal', 'ton'];

  late final _nameController = TextEditingController(text: widget.produce?.name ?? '');
  late final _otherCategoryController = TextEditingController(text: widget.produce?.otherCategory ?? '');
  late final _quantityController = TextEditingController(
    text: widget.produce == null ? '' : _plain(widget.produce!.availableQuantity),
  );
  late final _priceController = TextEditingController(
    text: widget.produce == null ? '' : _plain(widget.produce!.pricePerUnit),
  );
  late final _locationController = TextEditingController(text: widget.produce?.location ?? '');
  late final _descriptionController = TextEditingController(text: widget.produce?.description ?? '');

  late String _category = widget.produce?.category ?? 'other';
  late String _unit = widget.produce?.unit ?? 'kg';
  late bool _isActive = widget.produce?.isActive ?? true;
  bool _saving = false;

  bool get _isEdit => widget.produce != null;

  static String _plain(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  void initState() {
    super.initState();
    if (!_isEdit) {
      // Pre-fill the location from the farmer's profile.
      final profile = context.read<AuthController>().profile ?? const {};
      _locationController.text = [profile['address'], profile['district']]
          .whereType<String>()
          .where((s) => s.trim().isNotEmpty)
          .join(', ');
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _otherCategoryController.dispose();
    _quantityController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final location = _locationController.text.trim();
    final quantity = double.tryParse(_quantityController.text.trim());
    final price = double.tryParse(_priceController.text.trim());
    final other = _otherCategoryController.text.trim();

    if (name.isEmpty || location.isEmpty || (_category == 'other' && other.isEmpty)) {
      _toast(AppStrings.fillAllRequiredFields);
      return;
    }
    if (quantity == null || quantity <= 0) {
      _toast(AppStrings.enterValidQuantity);
      return;
    }
    if (price == null || price <= 0) {
      _toast('Please enter a price greater than zero');
      return;
    }

    setState(() => _saving = true);
    final error = await context.read<ProductsController>().saveProduct(
      id: widget.produce?.id,
      body: {
        'name': name,
        'category': _category,
        'other_category': _category == 'other' ? other : '',
        'available_quantity': quantity.toStringAsFixed(2),
        'unit': _unit,
        'price_per_unit': price.toStringAsFixed(2),
        'location': location,
        'description': _descriptionController.text.trim(),
        'is_active': _isActive,
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _toast(error);
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_isEdit ? 'Listing updated' : 'Listing added'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this listing?'),
        content: const Text('If it already has orders, hide it instead.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    setState(() => _saving = true);
    final error = await context.read<ProductsController>().deleteProduct(widget.produce!.id);
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _toast(error);
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Listing deleted')));
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_isEdit ? AppStrings.editProduce : AppStrings.addProduceListing),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomTextField(
                label: AppStrings.produceName,
                controller: _nameController,
                hintText: 'e.g. Fresh tomatoes',
                prefixIcon: Icons.eco_outlined,
              ),
              const SizedBox(height: 16),

              _label('Category'),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                items: _categories.entries
                    .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? 'other'),
              ),
              const SizedBox(height: 16),

              if (_category == 'other') ...[
                CustomTextField(
                  label: 'What is it?',
                  controller: _otherCategoryController,
                  hintText: 'e.g. Tomatoes',
                  prefixIcon: Icons.grass_outlined,
                ),
                const SizedBox(height: 16),
              ],

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: CustomTextField(
                      label: 'Quantity available',
                      controller: _quantityController,
                      hintText: '100',
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(AppStrings.unit),
                        DropdownButtonFormField<String>(
                          initialValue: _unit,
                          isExpanded: true,
                          items: _units.map((u) => DropdownMenuItem(value: u, child: Text(u))).toList(),
                          onChanged: (v) => setState(() => _unit = v ?? 'kg'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: 'Price per $_unit (Rs)',
                controller: _priceController,
                hintText: '60',
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                prefixIcon: Icons.payments_outlined,
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: 'Location',
                controller: _locationController,
                hintText: 'Village, municipality or district',
                prefixIcon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: AppStrings.notesForShopOwners,
                controller: _descriptionController,
                hintText: 'Optional: how it was grown, when it was picked...',
              ),

              if (_isEdit) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryDark,
                  title: Text('Visible to shops', style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600)),
                  subtitle: Text('Turn off to hide this listing without deleting it.', style: AppTextStyles.caption),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],

              const SizedBox(height: 24),
              CustomButton(
                label: _isEdit ? AppStrings.saveChanges : AppStrings.addProduceListing,
                isLoading: _saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}