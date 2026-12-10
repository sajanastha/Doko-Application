import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import '../../../l10n/app_localizations.dart';
import '../../farmer_dashboard/screens/dashboard_screen.dart';
import '../../marketplace/screens/marketplace_home_screen.dart';
import '../controllers/auth_controller.dart';
import 'role_selection_screen.dart';
import 'forgot_password_screen.dart';
import 'password_reset_localizations.dart';

/// Login screen with a full-bleed photo banner at the top, matching the
/// reference layout — but using a "Don't have an account? Register"
/// link at the bottom instead of a Login/Register tab switcher, since
/// that's a lighter, less committal pattern for someone who's already
/// decided they're returning (not choosing between two options).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _rememberMe = false;
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final identifier = _usernameController.text.trim();
    if (identifier.isEmpty || _passwordController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.t('fillAllRequiredFields'))),
      );
      return;
    }

    final auth = context.read<AuthController>();
    final success = await auth.login(
      identifier: identifier,
      password: _passwordController.text,
    );

    if (!mounted) return;

    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.errorMessage(auth.errorMessage))),
      );
      return;
    }

    if (auth.needsProfileSetup) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => const RoleSelectionScreen(completingProfile: true),
        ),
      );
      return;
    }

    // Role comes straight from the /api/users/login/ response —
    // 'farmer' or 'business', matching UserProfile.ROLE_CHOICES exactly.
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => auth.isFarmer
            ? const FarmerDashboardScreen()
            : const MarketplaceHomeScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildPhotoBanner(),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.l10n.t('welcomeBack'),
                      style: AppTextStyles.h1,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.l10n.t('welcomeBackSubtitle'),
                      style: AppTextStyles.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 28),

                    CustomTextField(
                      label: context.l10n.t('usernameOrEmail'),
                      controller: _usernameController,
                      hintText: context.l10n.t('loginEmailHint'),
                      prefixIcon: Icons.person_outline,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 16),
                    CustomTextField(
                      label: context.l10n.t('password'),
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      prefixIcon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        onPressed: () => setState(
                          () => _obscurePassword = !_obscurePassword,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              height: 22,
                              width: 22,
                              child: Checkbox(
                                value: _rememberMe,
                                activeColor: AppColors.primary,
                                onChanged: (v) =>
                                    setState(() => _rememberMe = v ?? false),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              context.l10n.t('rememberMe'),
                              style: AppTextStyles.bodySmall,
                            ),
                          ],
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.primaryDark,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            minimumSize: const Size(0, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ForgotPasswordScreen(
                                onResetComplete: () {
                                  Navigator.of(context).pushAndRemoveUntil(
                                    MaterialPageRoute<void>(
                                      builder: (_) => const LoginScreen(),
                                    ),
                                    (route) => false,
                                  );
                                },
                              ),
                            ),
                          ),
                          child: Text(
                            PasswordResetLocalizations.of(context)
                                .t('forgotTitle'),
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.primaryDark,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    Consumer<AuthController>(
                      builder: (context, auth, _) => CustomButton(
                        label: context.l10n.t('login'),
                        isLoading: auth.isLoading,
                        onPressed: _handleLogin,
                      ),
                    ),
                    const SizedBox(height: 24),

                    _buildDividerWithText(context.l10n.t('or')),
                    const SizedBox(height: 20),

                    CustomButton(
                      label: context.l10n.t('signInWithGoogle'),
                      isOutlined: true,
                      icon: Icons
                          .g_mobiledata, // swap for a proper Google logo asset
                      onPressed: () {},
                    ),
                    const SizedBox(height: 12),
                    CustomButton(
                      label: context.l10n.t('signInWithApple'),
                      isOutlined: true,
                      icon: Icons.apple,
                      onPressed: () {},
                    ),
                    const SizedBox(height: 28),

                    // "Don't have an account? Register" — replaces the
                    // tab-switcher pattern from the reference image.
                    Center(
                      child: GestureDetector(
                        onTap: () {
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const RoleSelectionScreen(),
                            ),
                          );
                        },
                        child: Text.rich(
                          TextSpan(
                            style: AppTextStyles.bodyMedium,
                            children: [
                              TextSpan(text: context.l10n.t('dontHaveAccount')),
                              TextSpan(
                                text: context.l10n.t('register'),
                                style: AppTextStyles.bodyMedium.copyWith(
                                  color: AppColors.primaryDark,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Full-bleed photo banner with a dark gradient fade at the bottom so
  /// the app name text stays readable over any photo.
  Widget _buildPhotoBanner() {
    return SizedBox(
      height: 260,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // --- The banner photo itself ---
          Image.asset('assets/images/login-image.jpg', fit: BoxFit.cover),
          // --- Gradient overlay so white text stays readable ---
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Color(0xCC1B5E20),
                ], // fades to primaryDark
                stops: [0.4, 1.0],
              ),
            ),
          ),
          // --- App name + tagline over the photo ---
          Positioned(
            left: 24,
            right: 24,
            bottom: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.l10n.t('appName'),
                  style: AppTextStyles.h1.copyWith(
                    color: AppColors.textOnDark,
                    fontSize: 32,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.t('appTagline'),
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textOnDark.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDividerWithText(String text) {
    return Row(
      children: [
        Expanded(child: Divider(color: AppColors.border)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(text, style: AppTextStyles.bodySmall),
        ),
        Expanded(child: Divider(color: AppColors.border)),
      ],
    );
  }
}
