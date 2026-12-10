import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import 'password_reset_localizations.dart';

typedef PasswordResetConfirmer = Future<void> Function({
  required String token,
  required String newPassword,
});

class ResetPasswordScreen extends StatefulWidget {
  final String email;
  final VoidCallback onResetComplete;
  final PasswordResetConfirmer? passwordResetConfirmer;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    required this.onResetComplete,
    this.passwordResetConfirmer,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmController = TextEditingController();
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  bool _submitting = false;
  bool _complete = false;
  String? _error;
  Timer? _successRedirect;

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    _successRedirect?.cancel();
    super.dispose();
  }

  Future<void> _resetPassword(PasswordResetLocalizations strings) async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await (widget.passwordResetConfirmer ??
          ApiService.instance.confirmPasswordReset)(
        token: _tokenController.text,
        newPassword: _passwordController.text,
      );
      if (mounted) {
        setState(() => _complete = true);
        _successRedirect = Timer(const Duration(milliseconds: 900), () {
          if (mounted) widget.onResetComplete();
        });
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.statusCode == 429
            ? strings.t('rateLimited')
            : strings.t('resetFailed');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = strings.t('resetFailed'));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = PasswordResetLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(strings.t(_complete ? 'resetSuccessTitle' : 'resetTitle')),
        backgroundColor: AppColors.surface,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: strings.t('back'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: _complete ? _buildSuccess(strings) : _buildForm(strings),
      ),
    );
  }

  Widget _buildSuccess(PasswordResetLocalizations strings) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Icon(
            Icons.check_circle_outline_rounded,
            size: 64,
            color: AppColors.success,
          ),
          const SizedBox(height: 18),
          Text(
            strings.t('resetSuccess'),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium,
          ),
          const SizedBox(height: 24),
          CustomButton(
            label: strings.t('backToLogin'),
            onPressed: widget.onResetComplete,
          ),
        ],
      ),
    );
  }

  Widget _buildForm(PasswordResetLocalizations strings) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.t('resetDescription'),
              style: AppTextStyles.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Text(
              widget.email,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: strings.t('resetCode'),
              controller: _tokenController,
              prefixIcon: Icons.key_outlined,
              validator: (value) =>
                  (value ?? '').trim().isEmpty ? strings.t('required') : null,
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: strings.t('newPassword'),
              controller: _passwordController,
              obscureText: _obscurePassword,
              prefixIcon: Icons.lock_outline,
              suffixIcon: IconButton(
                tooltip: strings.t(
                  _obscurePassword ? 'showPassword' : 'hidePassword',
                ),
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (value) {
                final password = value ?? '';
                if (password.isEmpty) return strings.t('required');
                if (password.length < 8) return strings.t('passwordTooShort');
                return null;
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            CustomTextField(
              label: strings.t('confirmPassword'),
              controller: _confirmController,
              obscureText: _obscureConfirm,
              prefixIcon: Icons.lock_outline,
              suffixIcon: IconButton(
                tooltip: strings.t(
                  _obscureConfirm ? 'showPassword' : 'hidePassword',
                ),
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AppColors.textSecondary,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (value) {
                if ((value ?? '').isEmpty) return strings.t('required');
                if (value != _passwordController.text) {
                  return strings.t('passwordsDoNotMatch');
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            if (_error != null) ...[
              Text(
                _error!,
                style: AppTextStyles.bodySmall.copyWith(color: AppColors.error),
              ),
              const SizedBox(height: 12),
            ],
            CustomButton(
              label: strings.t('resetPassword'),
              isLoading: _submitting,
              onPressed: () => _resetPassword(strings),
            ),
          ],
        ),
      ),
    );
  }
}
