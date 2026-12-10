import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_text_styles.dart';
import '../../../core/services/api_service.dart';
import 'report_localizations.dart';

class ChatParticipantProfileScreen extends StatefulWidget {
  final String conversationId;

  const ChatParticipantProfileScreen({super.key, required this.conversationId});

  @override
  State<ChatParticipantProfileScreen> createState() =>
      _ChatParticipantProfileScreenState();
}

class _ChatParticipantProfileScreenState
    extends State<ChatParticipantProfileScreen> {
  late Future<Map<String, dynamic>> _profile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  void _loadProfile() {
    _profile = ApiService.instance.getOtherParticipantProfile(
      widget.conversationId,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = ReportLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(strings.t('profile')),
        backgroundColor: AppColors.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          tooltip: strings.t('back'),
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<Map<String, dynamic>>(
        future: _profile,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(strings.t('profileLoadError')),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: () => setState(_loadProfile),
                    child: Text(strings.t('retry')),
                  ),
                ],
              ),
            );
          }
          return _buildProfile(context, snapshot.data!, strings);
        },
      ),
    );
  }

  Widget _buildProfile(
    BuildContext context,
    Map<String, dynamic> profile,
    ReportLocalizations strings,
  ) {
    final role = profile['role'] as String? ?? '';
    final isFarmer = role == 'farmer';
    final name = profile['display_name'] as String? ?? strings.t('profile');
    final image = resolveApiUrl(profile['profile_image'] as String?);
    final title = isFarmer
        ? (profile['farm_name'] as String? ?? '')
        : (profile['company_name'] as String? ?? '');
    final rows = <(String, String)>[];

    void add(String label, String key) {
      final value = (profile[key] as String? ?? '').trim();
      if (value.isNotEmpty) rows.add((label, value));
    }

    if (isFarmer) {
      add(strings.t('district'), 'district');
      add(strings.t('address'), 'address');
      add(strings.t('phone'), 'phone');
      add(strings.t('products'), 'products_produced');
      add(strings.t('about'), 'description');
    } else {
      add(strings.t('businessType'), 'business_type');
      add(strings.t('address'), 'company_address');
      add(strings.t('contactNumber'), 'contact_number');
      add(strings.t('interestedIn'), 'products_interested');
      add(strings.t('about'), 'description');
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Center(
          child: CircleAvatar(
            radius: 48,
            backgroundColor: AppColors.surfaceMuted,
            child: ClipOval(
              child: image == null || image.isEmpty
                  ? Icon(
                      isFarmer
                          ? Icons.agriculture_outlined
                          : Icons.storefront_outlined,
                      size: 42,
                      color: AppColors.primaryDark,
                    )
                  : Image.network(
                      image,
                      width: 96,
                      height: 96,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Icon(
                        isFarmer
                            ? Icons.agriculture_outlined
                            : Icons.storefront_outlined,
                        size: 42,
                        color: AppColors.primaryDark,
                      ),
                    ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(name, textAlign: TextAlign.center, style: AppTextStyles.h2),
        if (title.trim().isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            title,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
        const SizedBox(height: 24),
        for (final row in rows) ...[
          Card(
            color: AppColors.surface,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: AppColors.border),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.$1,
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(row.$2, style: AppTextStyles.bodyMedium),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
