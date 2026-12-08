import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_strings.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import '../../farmer_dashboard/screens/dashboard_screen.dart';
import '../../marketplace/screens/marketplace_home_screen.dart';
import '../controllers/auth_controller.dart';
import '../user_role.dart';
import 'login_screen.dart';

/// Shared form used by the role-specific Farmer and Business registration routes.
class RegisterScreen extends StatefulWidget {
  final UserRole initialRole;
  final bool completingProfile;

  const RegisterScreen({
    super.key,
    required this.initialRole,
    this.completingProfile = false,
  });

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  late final UserRole _role = widget.initialRole;
  bool _agreedToTerms = true; // defaults checked, matching the reference image
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  // --- Shared controllers ---
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _mobileController = TextEditingController();
  final _locationController =
      TextEditingController(); // Shop address OR Farm location
  final _shopNameController = TextEditingController(); // Business-only
  final _farmNameController = TextEditingController(); // Farmer-only
  final _districtController = TextEditingController(); // Farmer-only
  final _productsProducedController = TextEditingController();
  final _productCategoriesController = TextEditingController();
  final _farmerDescriptionController = TextEditingController();
  final _productsInterestedController = TextEditingController();
  final _businessDescriptionController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _imagePicker = ImagePicker();
  String? _businessType;
  Uint8List? _imageBytes;
  String? _imageFilename;

  bool get _isShopOwner => _role == UserRole.business;

  static const _businessTypes = [
    'Shop',
    'Restaurant',
    'Wholesale',
    'Retail',
    'Other',
  ];

  Future<void> _pickProfileImage() async {
    try {
      final image = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 1400,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _imageBytes = bytes;
        _imageFilename = image.name;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message ?? 'Could not select a profile image.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _mobileController.dispose();
    _locationController.dispose();
    _shopNameController.dispose();
    _farmNameController.dispose();
    _districtController.dispose();
    _productsProducedController.dispose();
    _productCategoriesController.dispose();
    _farmerDescriptionController.dispose();
    _productsInterestedController.dispose();
    _businessDescriptionController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _onSubmit() async {
    if (!widget.completingProfile && !_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.mustAgreeToTerms)),
      );
      return;
    }
    if (!widget.completingProfile &&
        _passwordController.text != _confirmPasswordController.text) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.passwordsDoNotMatch)),
      );
      return;
    }

    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim().toLowerCase();
    // The backend limits phone numbers to 15 characters, so keep digits and "+" only.
    final phone = _mobileController.text.replaceAll(RegExp(r'[^0-9+]'), '');
    final location = _locationController.text.trim();
    final shopName = _shopNameController.text.trim();
    final businessType = _businessType ?? '';
    final district = _districtController.text.trim();
    final farmName = _farmNameController.text.trim();

    final missing =
        fullName.isEmpty ||
        (!widget.completingProfile && email.isEmpty) ||
        phone.isEmpty ||
        location.isEmpty ||
        (!widget.completingProfile && _passwordController.text.isEmpty) ||
        (_isShopOwner
            ? (shopName.isEmpty || businessType.isEmpty)
            : (district.isEmpty || farmName.isEmpty));
    if (missing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.fillAllRequiredFields)),
      );
      return;
    }
    if (!widget.completingProfile &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid email address')),
      );
      return;
    }
    if (phone.length < 7 || phone.length > 15) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text(AppStrings.invalidPhoneNumber)),
      );
      return;
    }

    final auth = context.read<AuthController>();
    // 'farmer' / 'business' match UserProfile.ROLE_CHOICES in Django.
    final storedRole = _isShopOwner ? 'business' : 'farmer';

    // The email doubles as the username, so people only have to remember
    // one thing and the login screen can accept it directly.
    final data = <String, dynamic>{
      'full_name': fullName,
      'phone': phone,
      if (!widget.completingProfile) ...{
        'username': email,
        'email': email,
        'password': _passwordController.text,
      },
      if (_isShopOwner) ...{
        'company_name': shopName,
        'business_type': businessType,
        'company_address': location,
        'contact_number': phone,
        'products_interested': _productsInterestedController.text.trim(),
        'business_description': _businessDescriptionController.text.trim(),
      } else ...{
        'address': location,
        'district': district,
        'farm_name': farmName,
        'products_produced': _productsProducedController.text.trim(),
        'product_categories': _productCategoriesController.text.trim(),
        'farmer_description': _farmerDescriptionController.text.trim(),
      },
    };

    final success = widget.completingProfile
        ? await auth.completeProfile(
            role: storedRole,
            data: data,
            imageBytes: _imageBytes,
            imageFilename: _imageFilename,
            imageFieldName: _isShopOwner ? 'business_image' : 'farmer_image',
          )
        : await auth.register(
            role: storedRole,
            data: data,
            imageBytes: _imageBytes,
            imageFilename: _imageFilename,
            imageFieldName: _isShopOwner ? 'business_image' : 'farmer_image',
          );

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? AppStrings.somethingWentWrong),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          widget.completingProfile
              ? 'Your ${_isShopOwner ? 'Business' : 'Farmer'} profile is ready.'
              : _isShopOwner
              ? 'Successfully registered as a Business! Please log in.'
              : 'Successfully registered as a Farmer! Please log in.',
        ),
        backgroundColor: AppColors.success,
      ),
    );
    if (widget.completingProfile) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => _isShopOwner
              ? const MarketplaceHomeScreen()
              : const FarmerDashboardScreen(),
        ),
        (route) => false,
      );
      return;
    }
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              Text(
                _isShopOwner
                    ? AppStrings.joinCommunityLabel.toUpperCase()
                    : AppStrings.grownLocallyLabel.toUpperCase(),
                style: AppTextStyles.caption.copyWith(letterSpacing: 0.6),
              ),
              const SizedBox(height: 8),
              Text(
                _isShopOwner
                    ? AppStrings.shopOwnerRegisterTitle
                    : AppStrings.farmerRegisterTitle,
                style: AppTextStyles.h1,
              ),
              const SizedBox(height: 8),
              Text(
                _isShopOwner
                    ? AppStrings.shopOwnerRegisterSubtitle
                    : AppStrings.farmerRegisterSubtitle,
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 24),

              CustomTextField(
                label: _isShopOwner ? "Owner's name" : AppStrings.fullName,
                controller: _fullNameController,
                hintText: 'Your full name',
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: 16),

              if (!widget.completingProfile) ...[
                CustomTextField(
                  label: 'Email',
                  controller: _emailController,
                  hintText: 'you@example.com',
                  prefixIcon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                ),
                const SizedBox(height: 16),
              ],

              CustomTextField(
                label: AppStrings.mobileNumber,
                controller: _mobileController,
                hintText: '+9779841234567',
                prefixIcon: Icons.call_outlined,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 16),

              // Business-only fields.
              if (_isShopOwner) ...[
                CustomTextField(
                  label: 'Business name',
                  controller: _shopNameController,
                  hintText: 'e.g. Maya Fresh Store',
                  prefixIcon: Icons.storefront_outlined,
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _businessType,
                  decoration: const InputDecoration(
                    labelText: 'Business type',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  hint: const Text('Select a business type'),
                  items: _businessTypes
                      .map(
                        (type) =>
                            DropdownMenuItem(value: type, child: Text(type)),
                      )
                      .toList(),
                  onChanged: (value) => setState(() => _businessType = value),
                ),
                const SizedBox(height: 16),
              ] else ...[
                CustomTextField(
                  label: 'Farm or production business name',
                  controller: _farmNameController,
                  hintText: 'e.g. Green Valley Farm',
                  prefixIcon: Icons.agriculture_outlined,
                ),
                const SizedBox(height: 16),
              ],

              CustomTextField(
                label: _isShopOwner
                    ? 'Business address'
                    : AppStrings.farmLocation,
                controller: _locationController,
                hintText: _isShopOwner
                    ? 'Area, municipality or city'
                    : 'Village or municipality',
                prefixIcon: Icons.location_on_outlined,
              ),
              const SizedBox(height: 16),

              // Farmer-only field.
              if (!_isShopOwner) ...[
                CustomTextField(
                  label: 'District',
                  controller: _districtController,
                  hintText: 'e.g. Lalitpur',
                  prefixIcon: Icons.map_outlined,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Products produced',
                  controller: _productsProducedController,
                  hintText: 'e.g. tomatoes, honey, tea',
                  prefixIcon: Icons.grass_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Product categories',
                  controller: _productCategoriesController,
                  hintText: 'e.g. vegetables, fruit, spices',
                  prefixIcon: Icons.category_outlined,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Farm or production description',
                  controller: _farmerDescriptionController,
                  hintText: 'Tell buyers about your farm or products',
                  prefixIcon: Icons.notes_outlined,
                  maxLines: 3,
                ),
              ] else ...[
                CustomTextField(
                  label: 'Products interested in purchasing',
                  controller: _productsInterestedController,
                  hintText: 'e.g. seasonal vegetables, honey, tea',
                  prefixIcon: Icons.shopping_basket_outlined,
                  maxLines: 2,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  label: 'Business description',
                  controller: _businessDescriptionController,
                  hintText: 'Tell suppliers about your business',
                  prefixIcon: Icons.notes_outlined,
                  maxLines: 3,
                ),
              ],
              const SizedBox(height: 16),
              _buildProfileImagePicker(),
              const SizedBox(height: 16),

              if (!widget.completingProfile) ...[
                CustomTextField(
                  label: AppStrings.password,
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  hintText: AppStrings.createPassword,
                  helperText: AppStrings.passwordHint,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                const SizedBox(height: 16),

                CustomTextField(
                  label: AppStrings.confirmPassword,
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  hintText: 'Re-enter your password',
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscureConfirmPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      size: 20,
                      color: AppColors.textSecondary,
                    ),
                    onPressed: () => setState(
                      () => _obscureConfirmPassword = !_obscureConfirmPassword,
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                _buildTermsCheckbox(),
                const SizedBox(height: 20),
              ],

              Consumer<AuthController>(
                builder: (context, auth, _) => CustomButton(
                  label: widget.completingProfile
                      ? 'Create profile'
                      : _isShopOwner
                      ? AppStrings.createShopAccount
                      : AppStrings.createFarmAccount,
                  icon: Icons.arrow_forward,
                  isLoading: auth.isLoading,
                  onPressed: _onSubmit,
                ),
              ),
              if (!widget.completingProfile) ...[
                const SizedBox(height: 16),
                Center(
                  child: GestureDetector(
                    onTap: () => Navigator.pushReplacement(
                      context,
                      MaterialPageRoute(builder: (_) => const LoginScreen()),
                    ),
                    child: Text.rich(
                      TextSpan(
                        style: AppTextStyles.bodySmall,
                        children: [
                          TextSpan(text: '${AppStrings.alreadyHaveAccount} '),
                          TextSpan(
                            text: AppStrings.login,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          icon: const Icon(Icons.arrow_back),
          color: AppColors.textPrimary,
          onPressed: () => Navigator.pop(context),
        ),
        Row(
          children: [
            Image.asset(
              'assets/images/doko_logo.png',
              height: 22,
              width: 22,
              errorBuilder: (context, error, stackTrace) =>
                  Icon(Icons.eco, color: AppColors.primaryDark, size: 22),
            ),
            const SizedBox(width: 6),
            Text(
              AppStrings.appName,
              style: AppTextStyles.h3.copyWith(color: AppColors.primaryDark),
            ),
          ],
        ),
        TextButton(
          onPressed: () {
            // TODO: link to a help/FAQ screen
          },
          child: Text(AppStrings.help, style: AppTextStyles.bodySmall),
        ),
      ],
    );
  }

  Widget _buildProfileImagePicker() {
    final image = _imageBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _isShopOwner
              ? 'Business image (optional)'
              : 'Profile image (optional)',
          style: AppTextStyles.bodyMedium.copyWith(fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            if (image != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.memory(
                  image,
                  width: 64,
                  height: 64,
                  fit: BoxFit.cover,
                ),
              )
            else
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppColors.surfaceMuted,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isShopOwner
                      ? Icons.storefront_outlined
                      : Icons.agriculture_outlined,
                  color: AppColors.primaryDark,
                ),
              ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: _pickProfileImage,
              icon: const Icon(Icons.photo_library_outlined),
              label: Text(image == null ? 'Choose image' : 'Change image'),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTermsCheckbox() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 22,
          width: 22,
          child: Checkbox(
            value: _agreedToTerms,
            activeColor: AppColors.primary,
            onChanged: (v) => setState(() => _agreedToTerms = v ?? false),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text.rich(
              TextSpan(
                style: AppTextStyles.bodySmall,
                children: [
                  const TextSpan(text: "I agree to Doko's "),
                  TextSpan(
                    text: 'Terms of service',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: ' and '),
                  TextSpan(
                    text: 'Privacy policy',
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
