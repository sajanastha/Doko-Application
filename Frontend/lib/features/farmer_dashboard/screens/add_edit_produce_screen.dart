import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import '../../../l10n/app_localizations.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../marketplace/controllers/products_controller.dart';
import '../../marketplace/models/produce_model.dart';
import '../../marketplace/widgets/produce_photo.dart';

/// Create or edit a produce listing (POST / PATCH /api/marketplace/products/).
/// Pass [produce] to edit; leave it null to add a new one.
class AddEditProduceScreen extends StatefulWidget {
  final ProduceModel? produce;

  const AddEditProduceScreen({super.key, this.produce});

  @override
  State<AddEditProduceScreen> createState() => _AddEditProduceScreenState();
}

class _AddEditProduceScreenState extends State<AddEditProduceScreen> {
  // Values the backend accepts for marketplace.models.ProductCategory.
  static const _categories = {
    'wheat': 'Wheat',
    'rice': 'Rice',
    'maize': 'Maize',
    'soybean': 'Soybean',
    'other': 'Other (vegetables, fruit...)',
  };
  static const _maxImageBytes = 5 * 1024 * 1024;
  static const _allowedImageExtensions = {'jpg', 'jpeg', 'png'};

  final _imagePicker = ImagePicker();

  late final _nameController = TextEditingController(
    text: widget.produce?.name ?? '',
  );
  late final _otherCategoryController = TextEditingController(
    text: widget.produce?.otherCategory ?? '',
  );
  late final _quantityController = TextEditingController(
    text: widget.produce == null
        ? ''
        : _plain(widget.produce!.availableQuantity),
  );
  late final _unitController = TextEditingController(
    text: widget.produce?.unit ?? '',
  );
  late final _priceController = TextEditingController(
    text: widget.produce == null ? '' : _plain(widget.produce!.pricePerUnit),
  );
  late final _locationController = TextEditingController(
    text: widget.produce?.location ?? '',
  );
  late final _descriptionController = TextEditingController(
    text: widget.produce?.description ?? '',
  );

  late String _category = widget.produce?.category ?? 'other';
  late bool _isActive = widget.produce?.isActive ?? true;
  bool _saving = false;
  bool _pickingImage = false;
  Uint8List? _selectedImageBytes;
  String? _selectedImageName;
  bool _removeExistingImage = false;
  String? _imageError;

  bool get _isEdit => widget.produce != null;

  static String _plain(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  String get _unitLabel =>
      _unitController.text.trim().replaceAll(RegExp(r'\s+'), ' ');

  String _quantityDescription(BuildContext context) {
    final quantity = double.tryParse(_quantityController.text.trim());
    if (quantity == null || quantity <= 0 || _unitLabel.isEmpty) {
      return context.l10n.t('enterQuantityAndUnit');
    }
    return '${_plain(quantity)} $_unitLabel';
  }

  bool get _hasPreview {
    if (_selectedImageBytes != null) return true;
    if (_removeExistingImage) return false;
    final product = widget.produce;
    return product != null &&
        (product.imageUrl != null || product.imageAsset.isNotEmpty);
  }

  @override
  void initState() {
    super.initState();
    _quantityController.addListener(_onQuantityChanged);
    _unitController.addListener(_onQuantityChanged);
    if (!_isEdit) {
      // Pre-fill the location from the farmer's profile.
      final profile = context.read<AuthController>().profile ?? const {};
      _locationController.text = [
        profile['address'],
        profile['district'],
      ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');
    }
  }

  void _onQuantityChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _quantityController.removeListener(_onQuantityChanged);
    _unitController.removeListener(_onQuantityChanged);
    _nameController.dispose();
    _otherCategoryController.dispose();
    _quantityController.dispose();
    _unitController.dispose();
    _priceController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage(ImageSource source) async {
    setState(() {
      _pickingImage = true;
      _imageError = null;
    });

    try {
      final picked = await _imagePicker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2000,
        maxHeight: 2000,
      );
      if (picked == null) return;

      final name = picked.name.trim();
      final dot = name.lastIndexOf('.');
      final extension = dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
      final mimeType = picked.mimeType?.toLowerCase();
      final mimeAllowed = mimeType == 'image/jpeg' || mimeType == 'image/png';
      final extensionAllowed = _allowedImageExtensions.contains(extension);

      if ((!extensionAllowed && !(extension.isEmpty && mimeAllowed)) ||
          (extension.isNotEmpty && !extensionAllowed)) {
        setState(() => _imageError = context.l10n.t('imageInvalidFormat'));
        return;
      }

      final length = await picked.length();
      if (length > _maxImageBytes) {
        setState(() => _imageError = context.l10n.t('imageTooLarge'));
        return;
      }

      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        setState(() => _imageError = context.l10n.t('imageTooLarge'));
        return;
      }

      var filename = name;
      if (extension.isEmpty) {
        filename = mimeType == 'image/png' ? 'product.png' : 'product.jpg';
      }

      if (!mounted) return;
      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = filename;
        _removeExistingImage = false;
        _imageError = null;
      });
    } on PlatformException {
      if (!mounted) return;
      setState(() {
        _imageError = context.l10n.t(
          source == ImageSource.camera
              ? 'cameraPermissionError'
              : 'galleryPermissionError',
        );
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _imageError = context.l10n.t(
          source == ImageSource.camera ? 'cameraError' : 'galleryError',
        );
      });
    } finally {
      if (mounted) setState(() => _pickingImage = false);
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImageBytes = null;
      _selectedImageName = null;
      _removeExistingImage = widget.produce?.imageUrl != null;
      _imageError = null;
    });
  }

  Future<void> _save() async {
    final name = _nameController.text.trim();
    final location = _locationController.text.trim();
    final quantity = double.tryParse(_quantityController.text.trim());
    final unit = _unitLabel;
    final price = double.tryParse(_priceController.text.trim());
    final other = _otherCategoryController.text.trim();

    if (name.isEmpty ||
        location.isEmpty ||
        unit.isEmpty ||
        (_category == 'other' && other.isEmpty)) {
      _toast(context.l10n.t('fillAllRequiredFields'));
      return;
    }
    if (quantity == null || quantity <= 0) {
      _toast(context.l10n.t('enterValidQuantity'));
      return;
    }
    if (price == null || price <= 0) {
      _toast(context.l10n.t('priceGreaterThanZero'));
      return;
    }

    setState(() => _saving = true);
    final removeImage =
        _isEdit && _removeExistingImage && _selectedImageBytes == null;
    final error = await context.read<ProductsController>().saveProduct(
      id: widget.produce?.id,
      imageBytes: _selectedImageBytes,
      imageFilename: _selectedImageName,
      body: {
        'name': name,
        'category': _category,
        'other_category': _category == 'other' ? other : '',
        'available_quantity': quantity.toStringAsFixed(2),
        'unit': unit,
        'price_per_unit': price.toStringAsFixed(2),
        'location': location,
        'description': _descriptionController.text.trim(),
        if (removeImage) 'remove_image': true,
        'is_active': _isActive,
      },
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _toast(context.l10n.errorMessage(error));
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          context.l10n.t(_isEdit ? 'listingUpdated' : 'listingAdded'),
        ),
        backgroundColor: AppColors.success,
      ),
    );
  }

  Future<void> _delete() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(context.l10n.t('deleteThisListingTitle')),
        content: Text(context.l10n.t('deleteListingHint')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(context.l10n.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(context.l10n.t('delete')),
          ),
        ],
      ),
    );
    if (yes != true || !mounted) return;

    setState(() => _saving = true);
    final error = await context.read<ProductsController>().deleteProduct(
      widget.produce!.id,
    );
    if (!mounted) return;
    setState(() => _saving = false);

    if (error != null) {
      _toast(context.l10n.errorMessage(error));
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.l10n.t('listingDeleted'))));
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
    ),
  );

  Widget _buildImageSection() {
    final buttonStyle = OutlinedButton.styleFrom(
      foregroundColor: AppColors.primaryDark,
      side: const BorderSide(color: AppColors.primaryDark),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
      minimumSize: const Size.fromHeight(46),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context.l10n.t('productPhoto')),
        Text(context.l10n.t('photoHint'), style: AppTextStyles.caption),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: _buildImagePreview(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickingImage
                      ? null
                      : () => _pickImage(ImageSource.gallery),
                  style: buttonStyle,
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(context.l10n.t('chooseFromGallery')),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _pickingImage
                      ? null
                      : () => _pickImage(ImageSource.camera),
                  style: buttonStyle,
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(context.l10n.t('takePhoto')),
                ),
              ),
              if (_hasPreview)
                TextButton.icon(
                  onPressed: _pickingImage ? null : _removeImage,
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  icon: const Icon(Icons.delete_outline),
                  label: Text(context.l10n.t('removePhoto')),
                ),
              if (_imageError != null)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: AppColors.error,
                        size: 18,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _imageError!,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                context.l10n.t('photoFormatNote'),
                style: AppTextStyles.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildImagePreview() {
    final bytes = _selectedImageBytes;
    if (bytes != null) {
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }

    final product = widget.produce;
    if (!_removeExistingImage &&
        product != null &&
        (product.imageUrl != null || product.imageAsset.isNotEmpty)) {
      return ProducePhoto(
        produce: product,
        width: double.infinity,
        height: double.infinity,
        iconSize: 44,
      );
    }

    return Container(
      color: AppColors.surfaceMuted,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.add_a_photo_outlined,
            color: AppColors.primaryLight,
            size: 42,
          ),
          const SizedBox(height: 8),
          Text(context.l10n.t('noPhotoSelected'), style: AppTextStyles.caption),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          context.l10n.t(_isEdit ? 'editProduce' : 'addProduceListing'),
        ),
        actions: [
          if (_isEdit)
            IconButton(
              tooltip: context.l10n.t('delete'),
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
                label: context.l10n.t('produceName'),
                controller: _nameController,
                hintText: context.l10n.t('produceNameHint'),
                prefixIcon: Icons.eco_outlined,
              ),
              const SizedBox(height: 16),

              _label(context.l10n.t('category')),
              DropdownButtonFormField<String>(
                initialValue: _category,
                isExpanded: true,
                items: _categories.entries
                    .map(
                      (e) => DropdownMenuItem(
                        value: e.key,
                        child: Text(context.l10n.t('cat_${e.key}')),
                      ),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _category = v ?? 'other'),
              ),
              const SizedBox(height: 16),

              if (_category == 'other') ...[
                CustomTextField(
                  label: context.l10n.t('whatIsIt'),
                  controller: _otherCategoryController,
                  hintText: context.l10n.t('whatIsItHint'),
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
                      label: context.l10n.t('quantityAvailable'),
                      controller: _quantityController,
                      hintText: '50',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: CustomTextField(
                      label: context.l10n.t('unit'),
                      controller: _unitController,
                      hintText: context.l10n.t('unitHint'),
                      inputFormatters: [LengthLimitingTextInputFormatter(50)],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${context.l10n.t('quantity')}: ${_quantityDescription(context)}',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.primaryDark,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: _unitLabel.isEmpty
                    ? context.l10n.t('pricePerUnitRs')
                    : context.l10n.pricePerUnit(_unitLabel),
                controller: _priceController,
                hintText: '60',
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                prefixIcon: Icons.payments_outlined,
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: context.l10n.t('location'),
                controller: _locationController,
                hintText: context.l10n.t('locationHint'),
                prefixIcon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),

              CustomTextField(
                label: context.l10n.t('notesForShopOwners'),
                controller: _descriptionController,
                hintText: context.l10n.t('notesHint'),
              ),
              const SizedBox(height: 16),

              _buildImageSection(),

              if (_isEdit) ...[
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: AppColors.primaryDark,
                  title: Text(
                    context.l10n.t('visibleToShops'),
                    style: AppTextStyles.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    context.l10n.t('visibleToShopsHint'),
                    style: AppTextStyles.caption,
                  ),
                  value: _isActive,
                  onChanged: (v) => setState(() => _isActive = v),
                ),
              ],

              const SizedBox(height: 24),
              CustomButton(
                label: _isEdit
                    ? context.l10n.t('saveChanges')
                    : context.l10n.t('addProduceListing'),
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
