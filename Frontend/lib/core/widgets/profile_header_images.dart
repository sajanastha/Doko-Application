import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../features/auth/controllers/auth_controller.dart';
import '../../l10n/app_localizations.dart';
import '../constants/app_colors.dart';
import '../constants/app_text_styles.dart';
import '../services/api_service.dart';

const int _maxImageBytes = 5 * 1024 * 1024;
const Set<String> _allowedExtensions = {'jpg', 'jpeg', 'png'};

/// Editable cover image and overlapping circular profile picture shared by the
/// farmer and business profile screens.
///
/// Tapping either photo opens a sheet to pick a new image from the gallery or
/// camera, or to remove the current one. Uploads/removals go through
/// [AuthController] so the whole app updates as soon as the server confirms.
class ProfileHeaderImages extends StatefulWidget {
  /// URL (absolute or backend-relative) of the saved cover image.
  final String? coverImageUrl;

  /// URL (absolute or backend-relative) of the saved profile picture.
  final String? profileImageUrl;

  /// Optional location text shown on the cover.
  final String? place;

  final IconData coverFallbackIcon;
  final IconData avatarFallbackIcon;
  final double coverHeight;

  const ProfileHeaderImages({
    super.key,
    required this.coverImageUrl,
    required this.profileImageUrl,
    this.place,
    this.coverFallbackIcon = Icons.landscape_outlined,
    this.avatarFallbackIcon = Icons.person,
    this.coverHeight = 200,
  });

  @override
  State<ProfileHeaderImages> createState() => _ProfileHeaderImagesState();
}

class _ProfileHeaderImagesState extends State<ProfileHeaderImages> {
  static const double _avatarSize = 112;

  final ImagePicker _picker = ImagePicker();
  bool _busy = false;

  // Track previous URLs to add cache-busting only when an image actually
  // changes. Flutter's Image.network caches by URL; if the backend reuses the
  // same URL for a replaced image, the cached (old) image would be shown.
  String? _previousAvatarUrl;
  String? _previousCoverUrl;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final topInset = MediaQuery.of(context).padding.top;
    final coverTop = widget.coverHeight + topInset;
    final totalHeight = coverTop + _avatarSize / 2;
    final coverUrl = resolveApiUrl(widget.coverImageUrl);
    final avatarUrl = resolveApiUrl(widget.profileImageUrl);
    final busy = _busy || auth.isUploadingImage;
    final place = (widget.place ?? '').trim();

    // Cache-bust when a URL changes so the newly uploaded image is loaded
    // immediately instead of a stale cached copy.
    final avatarSource = _cacheBusted(avatarUrl, _previousAvatarUrl);
    final coverSource = _cacheBusted(coverUrl, _previousCoverUrl);
    _previousAvatarUrl = avatarUrl;
    _previousCoverUrl = coverUrl;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: coverTop,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(28),
              ),
              child: GestureDetector(
                onTap: busy ? null : () => _openPicker('cover_image'),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _CoverImage(url: coverSource, icon: widget.coverFallbackIcon),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color(0x66000000),
                            Color(0x00000000),
                            Color(0x8A000000),
                          ],
                          stops: [0.0, 0.5, 1.0],
                        ),
                      ),
                    ),
                    if (place.isNotEmpty)
                      Positioned(
                        left: 20 + _avatarSize + 4,
                        right: 20,
                        bottom: 18,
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
                    Positioned(
                      top: topInset + 12,
                      right: 16,
                      child: const _CameraBadge(),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            top: coverTop - _avatarSize / 2,
            left: 20,
            width: _avatarSize,
            height: _avatarSize,
            child: GestureDetector(
              onTap: busy ? null : () => _openPicker('profile_picture'),
              child: Stack(
                children: [
                  Container(
                    width: _avatarSize,
                    height: _avatarSize,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.surfaceMuted,
                      border: Border.all(color: AppColors.background, width: 4),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x33000000),
                          blurRadius: 12,
                          offset: Offset(0, 4),
                        ),
                      ],
                    ),
                    child: ClipOval(
                      child: _AvatarImage(
                        url: avatarSource,
                        icon: widget.avatarFallbackIcon,
                      ),
                    ),
                  ),
                  const Positioned(
                    right: 2,
                    bottom: 2,
                    child: _CameraBadge(small: true),
                  ),
                ],
              ),
            ),
          ),
          if (busy)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: totalHeight,
              child: IgnorePointer(
                child: Container(
                  color: Colors.black26,
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 34,
                    height: 34,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _openPicker(String field) async {
    final l10n = context.l10n;
    final current = field == 'profile_picture'
        ? widget.profileImageUrl
        : widget.coverImageUrl;
    final hasImage = (current ?? '').trim().isNotEmpty;

    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    field == 'profile_picture'
                        ? l10n.t('changeProfilePicture')
                        : l10n.t('changeCoverImage'),
                    style: AppTextStyles.h3,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primaryDark,
                ),
                title: Text(
                  l10n.t('chooseFromGallery'),
                  style: AppTextStyles.bodyLarge,
                ),
                onTap: () => Navigator.of(sheetContext).pop('gallery'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.primaryDark,
                ),
                title: Text(
                  l10n.t('takePhoto'),
                  style: AppTextStyles.bodyLarge,
                ),
                onTap: () => Navigator.of(sheetContext).pop('camera'),
              ),
              if (hasImage)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  title: Text(
                    l10n.t('removePhoto'),
                    style: AppTextStyles.bodyLarge.copyWith(
                      color: AppColors.error,
                    ),
                  ),
                  onTap: () => Navigator.of(sheetContext).pop('remove'),
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (action == 'gallery') {
      await _pickImage(field, ImageSource.gallery);
    } else if (action == 'camera') {
      await _pickImage(field, ImageSource.camera);
    } else if (action == 'remove') {
      await _confirmRemove(field);
    }
  }

  Future<void> _pickImage(String field, ImageSource source) async {
    if (_busy) return;
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 88,
        maxWidth: 2000,
        maxHeight: 2000,
      );
      if (picked == null) return;

      final filename = _safeFilename(picked.name);
      final dot = filename.lastIndexOf('.');
      final extension = dot == -1
          ? ''
          : filename.substring(dot + 1).toLowerCase();
      final mimeType = picked.mimeType?.toLowerCase();
      final validMime = mimeType == null || mimeType.startsWith('image/');
      if (!validMime || !_allowedExtensions.contains(extension)) {
        _showMessage(l10n.t('imageInvalidFormat'), isError: true);
        return;
      }

      final length = await picked.length();
      if (length > _maxImageBytes) {
        _showMessage(l10n.t('imageTooLarge'), isError: true);
        return;
      }
      final bytes = await picked.readAsBytes();
      if (bytes.length > _maxImageBytes) {
        _showMessage(l10n.t('imageTooLarge'), isError: true);
        return;
      }

      if (!mounted) return;
      final auth = context.read<AuthController>();
      final success = await auth.uploadProfileImage(
        field: field,
        bytes: bytes,
        filename: filename,
      );
      if (!mounted) return;
      if (success) {
        // Re-fetch the profile from the backend so every screen that reads
        // auth.profile sees the latest image URL immediately.
        await auth.refreshProfile();
      }
      _showMessage(
        success
            ? (field == 'profile_picture'
                  ? l10n.t('profilePictureUpdated')
                  : l10n.t('coverImageUpdated'))
            : (auth.errorMessage == null
                  ? l10n.t('couldNotUpdateImage')
                  : l10n.errorMessage(auth.errorMessage)),
        isError: !success,
      );
    } on PlatformException {
      _showMessage(
        source == ImageSource.camera
            ? l10n.t('cameraPermissionError')
            : l10n.t('galleryPermissionError'),
        isError: true,
      );
    } catch (_) {
      _showMessage(
        source == ImageSource.camera
            ? l10n.t('cameraError')
            : l10n.t('galleryError'),
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmRemove(String field) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Text(
          field == 'profile_picture'
              ? l10n.t('removeProfilePictureTitle')
              : l10n.t('removeCoverImageTitle'),
          style: AppTextStyles.h3,
        ),
        content: Text(
          l10n.t('removeImageBody'),
          style: AppTextStyles.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(
              l10n.t('removePhoto'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _busy = true);
    final auth = context.read<AuthController>();
    final success = await auth.removeProfileImage(field: field);
    if (!mounted) return;
    if (success) {
      await auth.refreshProfile();
    }
    setState(() => _busy = false);
    _showMessage(
      success
          ? (field == 'profile_picture'
                ? l10n.t('profilePictureRemoved')
                : l10n.t('coverImageRemoved'))
          : (auth.errorMessage == null
                ? l10n.t('couldNotUpdateImage')
                : l10n.errorMessage(auth.errorMessage)),
      isError: !success,
    );
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.maybeOf(context);
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: isError ? AppColors.error : AppColors.primaryDark,
        ),
      );
  }

  String _safeFilename(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'[/\\]'), '_');
    if (trimmed.isEmpty || !trimmed.contains('.')) return 'photo.jpg';
    return trimmed;
  }

  /// Returns [url] with a cache-busting query parameter when it differs from
  /// [previousUrl]. This forces Flutter's Image.network to load the new image
  /// instead of showing a stale cached copy when the backend reuses the same
  //  URL for a replaced image file.
  String? _cacheBusted(String? url, String? previousUrl) {
    if (url == null || url == previousUrl) return url;
    final separator = url.contains('?') ? '&' : '?';
    return '$url$separator=t=${DateTime.now().millisecondsSinceEpoch}';
  }
}

class _CoverImage extends StatelessWidget {
  final String? url;
  final IconData icon;

  const _CoverImage({required this.url, required this.icon});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.primaryDark, AppColors.primary],
        ),
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 72, color: Colors.white.withValues(alpha: 0.35)),
    );
    final source = url;
    if (source == null) return fallback;
    return Image.network(
      source,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => fallback,
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return Container(
          color: AppColors.surfaceMuted,
          alignment: Alignment.center,
          child: const SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        );
      },
    );
  }
}

class _AvatarImage extends StatelessWidget {
  final String? url;
  final IconData icon;

  const _AvatarImage({required this.url, required this.icon});

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: AppColors.surfaceMuted,
      alignment: Alignment.center,
      child: Icon(icon, size: 52, color: AppColors.primaryDark),
    );
    final source = url;
    if (source == null) return fallback;
    return Image.network(
      source,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => fallback,
    );
  }
}

class _CameraBadge extends StatelessWidget {
  final bool small;

  const _CameraBadge({this.small = false});

  @override
  Widget build(BuildContext context) {
    final size = small ? 32.0 : 38.0;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.55),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Icon(
        Icons.photo_camera_outlined,
        size: small ? 17 : 20,
        color: Colors.white,
      ),
    );
  }
}
