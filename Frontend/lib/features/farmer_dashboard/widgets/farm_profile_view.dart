import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_textfield.dart';
import '../../../core/widgets/profile_widgets.dart';
import '../../auth/controllers/auth_controller.dart';
import '../../marketplace/controllers/orders_controller.dart';

/// "My Farm" tab for farmers.
///
/// Top: a big cover photo of the farm with the farmer's profile picture in the
/// top-right corner. Below it: the farmer's name (the farmer can rename
/// themselves), land and stock, a "Manage your farm" menu, and finally the
/// "Farm details" card showing what businesses see.
///
/// The two photos are read from `assets/images/`:
///   * a file called  Cover_page.<jpg|jpeg|png|webp>  -> cover photo
///   * a file called  Profile.<jpg|jpeg|png|webp>     -> profile picture
/// The extension and upper/lower case do not matter. If a photo is missing a
/// friendly placeholder is shown instead, so the screen never crashes.
class FarmProfileView extends StatelessWidget {
  /// Called when the farmer taps "Ongoing orders" (switch to the Orders tab).
  final VoidCallback? onOpenOrders;

  const FarmProfileView({super.key, this.onOpenOrders});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final orders = context.watch<OrdersController>();
    final profile = auth.profile ?? const <String, dynamic>{};

    String v(String key) {
      final value = (profile[key] as String? ?? '').trim();
      return value.isEmpty ? '—' : value;
    }

    final name = auth.fullName.isEmpty ? 'Add your name' : auth.fullName;
    final place = [
      profile['address'],
      profile['district'],
    ].whereType<String>().where((s) => s.trim().isNotEmpty).join(', ');

    final acresText = '${auth.farmAcres} acres';
    final stockText = '${auth.farmStock} ${auth.farmStockLabel}';

    // Orders that are still open: waiting for a reply, or accepted but not done.
    final ongoing = orders.incoming.where((o) => !o.isClosed).length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        color: AppColors.primaryDark,
        onRefresh: () =>
            Future.wait([auth.refreshProfile(), orders.loadIncoming()]),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FarmHeader(
                place: place.isEmpty ? 'Add your farm location' : place,
                profileImageUrl: profile['farmer_image'] as String? ?? '',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Farmer name with its own edit button.
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.h2,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit name',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          color: AppColors.primaryDark,
                          onPressed: () => _showEditNameSheet(context),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: _FactTile(
                            icon: Icons.landscape_outlined,
                            label: 'Land',
                            value: acresText,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _FactTile(
                            icon: Icons.inventory_2_outlined,
                            label: 'Farm stock',
                            value: stockText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 26),

                    // Manage your farm.
                    Text('Manage your farm', style: AppTextStyles.h3),
                    const SizedBox(height: 10),
                    Material(
                      color: AppColors.surface,
                      clipBehavior: Clip.antiAlias,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: const BorderSide(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _MenuRow(
                            icon: Icons.edit_location_alt_outlined,
                            label: 'Edit details & location',
                            onTap: () => _showEditFarmSheet(context),
                          ),
                          const _RowDivider(),
                          _MenuRow(
                            icon: Icons.receipt_long_outlined,
                            label: 'Ongoing orders',
                            trailingText: ongoing == 0
                                ? 'None'
                                : '$ongoing ongoing',
                            onTap: onOpenOrders,
                          ),
                          const _RowDivider(),
                          _MenuRow(
                            icon: Icons.logout,
                            label: 'Log out',
                            onTap: () => confirmLogout(context),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 28),

                    // What businesses see.
                    Text('Farm details', style: AppTextStyles.h3),
                    const SizedBox(height: 2),
                    Text(
                      'This is how businesses see your farm.',
                      style: AppTextStyles.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        children: [
                          _DetailRow(label: 'Email', value: v('email')),
                          const _RowDivider(),
                          _DetailRow(label: 'Phone', value: v('phone')),
                          const _RowDivider(),
                          _DetailRow(label: 'Location', value: v('address')),
                          const _RowDivider(),
                          _DetailRow(label: 'District', value: v('district')),
                          const _RowDivider(),
                          _DetailRow(label: 'Farm name', value: v('farm_name')),
                          const _RowDivider(),
                          _DetailRow(
                            label: 'Products produced',
                            value: v('products_produced'),
                          ),
                          const _RowDivider(),
                          _DetailRow(
                            label: 'Product categories',
                            value: v('product_categories'),
                          ),
                          const _RowDivider(),
                          _DetailRow(
                            label: 'Description',
                            value: v('farmer_description'),
                          ),
                          const _RowDivider(),
                          _DetailRow(label: 'Land', value: acresText),
                          const _RowDivider(),
                          _DetailRow(label: 'Farm stock', value: stockText),
                        ],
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
}

// ---------------------------------------------------------------------------
// Header (cover photo + profile picture)
// ---------------------------------------------------------------------------

class _FarmHeader extends StatelessWidget {
  final String place;
  final String profileImageUrl;

  const _FarmHeader({required this.place, required this.profileImageUrl});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.of(context).padding.top;

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: SizedBox(
        height: 280 + topInset * 0.5,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Cover photo of the farm.
            _AssetPhoto(
              names: const ['cover_page', 'cover', 'coverpage', 'cover_photo'],
              fallback: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [AppColors.primaryDark, AppColors.primary],
                  ),
                ),
                alignment: Alignment.center,
                child: Icon(
                  Icons.landscape_outlined,
                  size: 72,
                  color: Colors.white.withValues(alpha: 0.35),
                ),
              ),
            ),
            // Dark fade so the white text is always readable.
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0x66000000),
                    Color(0x00000000),
                    Color(0xB3000000),
                  ],
                  stops: [0.0, 0.45, 1.0],
                ),
              ),
            ),
            // Profile picture (top-right).
            Positioned(
              top: topInset + 14,
              right: 16,
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x33000000),
                      blurRadius: 10,
                      offset: Offset(0, 3),
                    ),
                  ],
                ),
                child: ClipOval(
                  child: profileImageUrl.isEmpty
                      ? _AssetPhoto(
                          names: const [
                            'profile',
                            'profile_pic',
                            'profile_photo',
                            'avatar',
                          ],
                          fallback: Container(
                            color: AppColors.surfaceMuted,
                            alignment: Alignment.center,
                            child: const Icon(
                              Icons.person,
                              size: 42,
                              color: AppColors.primaryDark,
                            ),
                          ),
                        )
                      : Image.network(
                          profileImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                color: AppColors.surfaceMuted,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.person,
                                  size: 42,
                                  color: AppColors.primaryDark,
                                ),
                              ),
                        ),
                ),
              ),
            ),
            // Farm location at the bottom of the cover.
            Positioned(
              left: 20,
              right: 20,
              bottom: 20,
              child: Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: Colors.white,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      place,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodyLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Loads `assets/images/<name>.<any extension>` where <name> is one of [names]
/// (case-insensitive). Shows [fallback] when no such file exists.
class _AssetPhoto extends StatefulWidget {
  final List<String> names;
  final Widget fallback;

  const _AssetPhoto({required this.names, required this.fallback});

  @override
  State<_AssetPhoto> createState() => _AssetPhotoState();
}

class _AssetPhotoState extends State<_AssetPhoto> {
  late final Future<String?> _path = _find();

  Future<String?> _find() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      const folder = 'assets/images/';
      final wanted = widget.names.map((n) => n.toLowerCase()).toList();
      for (final path in manifest.listAssets()) {
        if (!path.startsWith(folder)) continue;
        final file = path.substring(folder.length);
        if (file.contains('/')) continue;
        final dot = file.lastIndexOf('.');
        final stem = (dot == -1 ? file : file.substring(0, dot)).toLowerCase();
        if (wanted.contains(stem)) return path;
      }
    } catch (_) {
      // Fall through to the placeholder.
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _path,
      builder: (context, snapshot) {
        final path = snapshot.data;
        if (path == null) return widget.fallback;
        return Image.asset(
          path,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          errorBuilder: (_, __, ___) => widget.fallback,
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Small building blocks
// ---------------------------------------------------------------------------

class _FactTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _FactTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: AppColors.primaryDark),
          const SizedBox(height: 10),
          Text(label, style: AppTextStyles.bodySmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.bodyLarge.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// One tappable line of the "Manage your farm" menu.
class _MenuRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? trailingText;
  final VoidCallback? onTap;

  const _MenuRow({
    required this.icon,
    required this.label,
    this.trailingText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        child: Row(
          children: [
            Icon(icon, size: 22, color: AppColors.textPrimary),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.bodyLarge,
              ),
            ),
            if (trailingText != null) ...[
              const SizedBox(width: 8),
              Text(trailingText!, style: AppTextStyles.bodySmall),
            ],
            const SizedBox(width: 6),
            const Icon(
              Icons.chevron_right,
              size: 22,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    return const Divider(height: 1, thickness: 1, color: AppColors.border);
  }
}

// ---------------------------------------------------------------------------
// Edit name
// ---------------------------------------------------------------------------

Future<void> _showEditNameSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _EditNameSheet(),
  );
}

class _EditNameSheet extends StatefulWidget {
  const _EditNameSheet();

  @override
  State<_EditNameSheet> createState() => _EditNameSheetState();
}

class _EditNameSheetState extends State<_EditNameSheet> {
  late final TextEditingController _name;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _name = TextEditingController(
      text: context.read<AuthController>().fullName,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    final value = _name.text.trim();
    if (value.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Please enter your name.')),
      );
      return;
    }
    if (value == auth.fullName) {
      navigator.pop();
      return;
    }

    setState(() => _saving = true);
    final ok = await auth.updateProfile({'full_name': value});
    if (!mounted) return;
    setState(() => _saving = false);

    if (ok) {
      navigator.pop();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Name updated'),
          backgroundColor: AppColors.success,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(auth.errorMessage ?? 'Could not save your name.'),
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
            Text('Edit your name', style: AppTextStyles.h3),
            const SizedBox(height: 16),
            CustomTextField(label: 'Full name', controller: _name),
            const SizedBox(height: 18),
            CustomButton(
              label: 'Save name',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Edit details & location
// ---------------------------------------------------------------------------

Future<void> _showEditFarmSheet(BuildContext context) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.background,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const _EditFarmSheet(),
  );
}

class _EditFarmSheet extends StatefulWidget {
  const _EditFarmSheet();

  @override
  State<_EditFarmSheet> createState() => _EditFarmSheetState();
}

class _EditFarmSheetState extends State<_EditFarmSheet> {
  // Fields saved on the server (same keys the backend profile uses).
  static const _serverKeys = [
    'email',
    'phone',
    'address',
    'district',
    'farm_name',
    'products_produced',
    'product_categories',
    'farmer_description',
  ];

  late final Map<String, TextEditingController> _server;
  late final TextEditingController _acres;
  late final TextEditingController _stock;
  late final TextEditingController _stockLabel;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final auth = context.read<AuthController>();
    final profile = auth.profile ?? const <String, dynamic>{};
    _server = {
      for (final key in _serverKeys)
        key: TextEditingController(text: (profile[key] as String? ?? '')),
    };
    _acres = TextEditingController(text: auth.farmAcres);
    _stock = TextEditingController(text: auth.farmStock);
    _stockLabel = TextEditingController(text: auth.farmStockLabel);
  }

  @override
  void dispose() {
    for (final c in _server.values) {
      c.dispose();
    }
    _acres.dispose();
    _stock.dispose();
    _stockLabel.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final auth = context.read<AuthController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final profile = auth.profile ?? const <String, dynamic>{};

    void warn(String message) =>
        messenger.showSnackBar(SnackBar(content: Text(message)));

    // ---- validate -------------------------------------------------------
    final email = _server['email']!.text.trim().toLowerCase();
    if (email.isNotEmpty &&
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      warn('Please enter a valid email address.');
      return;
    }

    final acresRaw = _acres.text.trim().replaceAll(',', '');
    final acresValue = double.tryParse(acresRaw);
    if (acresRaw.isEmpty || acresValue == null || acresValue < 0) {
      warn('Land must be a number, for example 110 or 2.5.');
      return;
    }

    final stockRaw = _stock.text.trim().replaceAll(',', '');
    final stockValue = int.tryParse(stockRaw);
    if (stockRaw.isEmpty || stockValue == null || stockValue < 0) {
      warn('Farm stock must be a whole number, for example 4.');
      return;
    }

    var label = _stockLabel.text.trim();
    if (label.isEmpty) label = 'Stock';

    // ---- send only the server fields that changed -----------------------
    final changes = <String, dynamic>{};
    for (final key in _serverKeys) {
      final raw = _server[key]!.text.trim();
      final value = key == 'email' ? email : raw;
      final old = (profile[key] as String? ?? '').trim();
      if (value != old) changes[key] = value;
    }

    setState(() => _saving = true);
    if (changes.isNotEmpty) {
      final ok = await auth.updateProfile(changes);
      if (!mounted) return;
      if (!ok) {
        setState(() => _saving = false);
        warn(auth.errorMessage ?? 'Could not save your changes.');
        return;
      }
    }

    // Land and stock are kept in the app for now (the backend has no fields
    // for them yet).
    auth.updateFarmStats(
      acres: _formatAcres(acresValue),
      stock: stockValue.toString(),
      stockLabel: label,
    );

    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Farm details updated'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  /// 110.0 -> "110", 2.50 -> "2.5"
  static String _formatAcres(double value) {
    if (value == value.roundToDouble()) return value.round().toString();
    return value.toString();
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
            Text('Edit details & location', style: AppTextStyles.h3),
            const SizedBox(height: 16),
            CustomTextField(
              label: 'Email',
              controller: _server['email']!,
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Phone',
              controller: _server['phone']!,
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Farm location',
              controller: _server['address']!,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'District',
              controller: _server['district']!,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Farm or production business name',
              controller: _server['farm_name']!,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Products produced',
              controller: _server['products_produced']!,
              maxLines: 2,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Product categories',
              controller: _server['product_categories']!,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Description',
              controller: _server['farmer_description']!,
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Land (acres)',
              controller: _acres,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Farm stock (how many)',
              controller: _stock,
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 14),
            CustomTextField(
              label: 'Stock type',
              controller: _stockLabel,
              hintText: 'e.g. Cows, Beehives, Plants, Goats',
              helperText: 'Whatever your farm keeps or grows.',
            ),
            const SizedBox(height: 18),
            CustomButton(
              label: 'Save changes',
              isLoading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
