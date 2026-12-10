import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../features/auth/screens/welcome_screen.dart';
import '../../features/chat/controllers/conversations_controller.dart';
import '../../features/marketplace/controllers/orders_controller.dart';
import '../../features/marketplace/controllers/products_controller.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../../l10n/app_localizations.dart';
import 'custom_button.dart';
import 'custom_textfield.dart';

/// One editable profile field: the backend key and the label shown to the user.
class ProfileField {
  final String key;
  final String label;
  final TextInputType keyboardType;
  const ProfileField(
    this.key,
    this.label, {
    this.keyboardType = TextInputType.text,
  });
}

/// Bottom sheet that edits the logged-in user's profile (PATCH /api/users/profile/).
Future<void> showEditProfileSheet(
  BuildContext context, {
  required String title,
  required List<ProfileField> fields,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _EditProfileSheet(title: title, fields: fields),
  );
}

class _EditProfileSheet extends StatefulWidget {
  final String title;
  final List<ProfileField> fields;
  const _EditProfileSheet({required this.title, required this.fields});

  @override
  State<_EditProfileSheet> createState() => _EditProfileSheetState();
}

class _EditProfileSheetState extends State<_EditProfileSheet> {
  late final Map<String, TextEditingController> _controllers;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final profile = context.read<AuthController>().profile ?? {};
    _controllers = {
      for (final f in widget.fields)
        f.key: TextEditingController(text: (profile[f.key] as String?) ?? ''),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final auth = context.read<AuthController>();
    final profile = auth.profile ?? {};
    // Only send what actually changed.
    final changes = <String, dynamic>{};
    for (final f in widget.fields) {
      final value = _controllers[f.key]!.text.trim();
      if (value != ((profile[f.key] as String?) ?? '')) changes[f.key] = value;
    }
    if (changes.isEmpty) {
      Navigator.pop(context);
      return;
    }

    setState(() => _saving = true);
    final ok = await auth.updateProfile(changes);
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.l10n.t('profileUpdated')),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            auth.errorMessage == null
                ? context.l10n.t('couldNotSaveChanges')
                : context.l10n.errorMessage(auth.errorMessage),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: AppTextStyles.h3),
            const SizedBox(height: 16),
            for (final f in widget.fields) ...[
              CustomTextField(
                label: f.label,
                controller: _controllers[f.key]!,
                keyboardType: f.keyboardType,
              ),
              const SizedBox(height: 14),
            ],
            const SizedBox(height: 4),
            CustomButton(
              label: context.l10n.t('saveChanges'),
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

/// Asks for confirmation, logs out on the server, clears local data and
/// returns to the welcome screen.
Future<void> confirmLogout(BuildContext context) async {
  final yes = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(ctx.l10n.t('logoutConfirmTitle')),
      content: Text(ctx.l10n.t('logoutConfirmBody')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(ctx.l10n.t('cancel')),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(ctx.l10n.t('logOut')),
        ),
      ],
    ),
  );
  if (yes != true || !context.mounted) return;

  final navigator = Navigator.of(context);
  final auth = context.read<AuthController>();
  final products = context.read<ProductsController>();
  final orders = context.read<OrdersController>();
  final conversations = context.read<ConversationsController>();

  await auth.logout();
  products.reset();
  orders.reset();
  conversations.clear();

  navigator.pushAndRemoveUntil(
    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    (route) => false,
  );
}
