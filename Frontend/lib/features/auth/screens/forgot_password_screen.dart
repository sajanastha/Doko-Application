import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/api_service.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import 'password_reset_localizations.dart';
import 'reset_password_screen.dart';

class ForgotPasswordScreen extends StatefulWidget {
  final VoidCallback onResetComplete;

  const ForgotPasswordScreen({super.key, required this.onResetComplete});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  bool _submitting = false;
  bool _instructionsRequested = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _requestReset(PasswordResetLocalizations strings) async {
    if (!_formKey.currentState!.validate() || _submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ApiService.instance.requestPasswordReset(_emailController.text);
      if (!mounted) return;
      setState(() => _instructionsRequested = true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.statusCode == 429
            ? strings.t('rateLimited')
            : strings.t('requestFailed');
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _error = strings.t('requestFailed'));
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
        title: Text(strings.t('forgotTitle')),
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
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(
                  Icons.lock_reset_rounded,
                  size: 54,
                  color: AppColors.primaryDark,
                ),
                const SizedBox(height: 18),
                Text(
                  strings.t('forgotDescription'),
                  style: AppTextStyles.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 28),
                CustomTextField(
                  label: strings.t('email'),
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  prefixIcon: Icons.email_outlined,
                  validator: (value) {
                    final email = (value ?? '').trim();
                    if (email.isEmpty) return strings.t('required');
                    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                        .hasMatch(email)) {
                      return strings.t('validEmail');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 18),
                if (_error != null) ...[
                  Text(
                    _error!,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                if (_instructionsRequested) ...[
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      strings.t('instructionsSent'),
                      style: AppTextStyles.bodySmall,
                    ),
                  ),
                  const SizedBox(height: 14),
                  CustomButton(
                    label: strings.t('continueReset'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => ResetPasswordScreen(
                          onResetComplete: widget.onResetComplete,
                        ),
                      ),
                    ),
                  ),
                ] else
                  CustomButton(
                    label: strings.t('sendInstructions'),
                    isLoading: _submitting,
                    onPressed: () => _requestReset(strings),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
