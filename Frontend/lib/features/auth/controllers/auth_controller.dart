import 'package:flutter/material.dart';

import '../../../core/services/api_service.dart';

/// Holds login state, the current user's role and their profile, app-wide.
/// Talks to the Django backend through [ApiService].
///
/// Role strings ('farmer' / 'business') match UserProfile.ROLE_CHOICES.
class AuthController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  bool isLoading = false;
  bool isUploadingImage = false;
  bool isRefreshingProfile = false;
  String? errorMessage;
  bool _needsProfileSetup = false;

  String? role; // 'farmer' | 'business' | null while profile setup is pending
  Map<String, dynamic>? profile; // from GET /api/users/profile/
  String? _username;

  // Farm facts shown on the farmer's "My Farm" profile. The backend has no
  // fields for these yet, so they live in the app (reset on logout/restart).
  String farmAcres = '110';
  String farmStock = '4';
  String farmStockLabel = 'Stock'; // e.g. Cows, Beehives, Plants

  void updateFarmStats({
    required String acres,
    required String stock,
    required String stockLabel,
  }) {
    farmAcres = acres;
    farmStock = stock;
    farmStockLabel = stockLabel;
    notifyListeners();
  }

  bool get isLoggedIn => role != null || _needsProfileSetup;
  bool get needsProfileSetup => _needsProfileSetup;
  bool get isFarmer => role == 'farmer';
  bool get isBusiness => role == 'business';

  /// UserProfile id used as participant id by the chat API.
  int? get profileId {
    final value = profile?['id'];
    if (value is int) return value;
    return int.tryParse('$value');
  }

  /// Name shown in greetings: first name if we have one, otherwise the
  /// part of the username/email before the "@".
  String get displayName {
    final full = (profile?['full_name'] as String? ?? '').trim();
    if (full.isNotEmpty) return full.split(' ').first;
    final name = _username ?? '';
    return name.contains('@') ? name.split('@').first : name;
  }

  String get fullName => (profile?['full_name'] as String? ?? '').trim();

  /// Restores a session saved in secure storage on a previous app run.
  /// Returns true when valid tokens restore either a profile or pending setup.
  Future<bool> restoreSession() async {
    try {
      if (!await _api.restoreSession()) return false;
      final setup = await _api.getProfileSetupStatus();
      if (setup['role'] == null) {
        role = null;
        profile = null;
        _username = setup['username'] as String?;
        _needsProfileSetup = true;
        notifyListeners();
        return true;
      }
      final data = await _api.getProfile();
      final restoredRole = data['role'] as String?;
      if (restoredRole != 'farmer' && restoredRole != 'business') {
        _api.clearSession();
        return false;
      }
      profile = data;
      role = restoredRole;
      _username = data['username'] as String?;
      _needsProfileSetup = false;
      notifyListeners();
      return true;
    } catch (_) {
      _api.clearSession();
      role = null;
      profile = null;
      _username = null;
      _needsProfileSetup = false;
      return false;
    }
  }

  /// Reloads the profile from GET /api/users/profile/.
  Future<void> refreshProfile() async {
    if (isRefreshingProfile) return;
    isRefreshingProfile = true;
    errorMessage = null;
    notifyListeners();
    try {
      profile = await _api.getProfile();
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not load your profile.';
    }
    isRefreshingProfile = false;
    notifyListeners();
  }

  /// Registers a farmer or a business. [data] holds the form fields
  /// (see register_screen.dart). Returns true on success.
  Future<bool> register({
    required String role,
    required Map<String, dynamic> data,
    List<int>? imageBytes,
    String? imageFilename,
    String? imageFieldName,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (role != 'farmer' && role != 'business') {
        errorMessage = 'Choose a farmer or business profile to continue.';
        isLoading = false;
        notifyListeners();
        return false;
      }
      if (role == 'farmer') {
        await _api.registerFarmer(
          data,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          imageFieldName: imageFieldName ?? 'farmer_image',
        );
      } else {
        await _api.registerBusiness(
          data,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          imageFieldName: imageFieldName ?? 'business_image',
        );
      }
      isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Something went wrong. Please try again.';
    }
    isLoading = false;
    notifyListeners();
    return false;
  }

  /// [identifier] is the email or the username.
  Future<bool> login({
    required String identifier,
    required String password,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final user = await _api.login(identifier, password);
      role = user['role'] as String?;
      _username = user['username'] as String?;

      if (role == null) {
        profile = null;
        _needsProfileSetup = true;
        isLoading = false;
        notifyListeners();
        return true;
      }

      if (role != 'farmer' && role != 'business') {
        _api.clearSession();
        role = null;
        errorMessage = 'This account has no farmer or business profile.';
        isLoading = false;
        notifyListeners();
        return false;
      }
      _needsProfileSetup = false;

      // The profile is only used for names and details, so a failure here
      // must not block the login.
      try {
        profile = await _api.getProfile();
      } catch (_) {
        profile = null;
      }

      isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Something went wrong. Please try again.';
    }
    isLoading = false;
    notifyListeners();
    return false;
  }

  Future<bool> completeProfile({
    required String role,
    required Map<String, dynamic> data,
    List<int>? imageBytes,
    String? imageFilename,
    String? imageFieldName,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final saved = await _api.completeProfile(
        role,
        data,
        imageBytes: imageBytes,
        imageFilename: imageFilename,
        imageFieldName: imageFieldName,
      );
      profile = saved;
      this.role = saved['role'] as String?;
      _username = saved['username'] as String?;
      _needsProfileSetup = false;
      isLoading = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Something went wrong. Please try again.';
    }

    isLoading = false;
    notifyListeners();
    return false;
  }

  /// Saves changed profile fields (PATCH). Returns true on success.
  Future<bool> updateProfile(Map<String, dynamic> changes) async {
    errorMessage = null;
    try {
      final updated = await _api.updateProfile(changes);
      profile = {...profile ?? {}, ...updated};
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Something went wrong. Please try again.';
    }
    notifyListeners();
    return false;
  }

  Future<bool> uploadProfileImage({
    required String field,
    required List<int> bytes,
    required String filename,
  }) async {
    final apiField = _profileImageField(field);
    if (apiField == null) {
      errorMessage =
          'Choose a farmer or business profile before updating images.';
      notifyListeners();
      return false;
    }

    isUploadingImage = true;
    errorMessage = null;
    notifyListeners();
    try {
      final updated = await _api.uploadProfileImage(
        fieldName: apiField,
        imageBytes: bytes,
        filename: filename,
      );
      profile = {...profile ?? {}, ...updated};
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not update this image.';
    } finally {
      isUploadingImage = false;
      notifyListeners();
    }
    return false;
  }

  Future<bool> removeProfileImage({required String field}) async {
    final apiField = _profileImageField(field);
    if (apiField == null) {
      errorMessage =
          'Choose a farmer or business profile before updating images.';
      notifyListeners();
      return false;
    }

    isUploadingImage = true;
    errorMessage = null;
    notifyListeners();
    try {
      final updated = await _api.removeProfileImage(apiField);
      profile = {...profile ?? {}, ...updated};
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
    } catch (_) {
      errorMessage = 'Could not update this image.';
    } finally {
      isUploadingImage = false;
      notifyListeners();
    }
    return false;
  }

  String? _profileImageField(String field) {
    if (field == 'cover_image') return field;
    if (field != 'profile_picture') return null;
    if (isFarmer) return 'farmer_image';
    if (isBusiness) return 'business_image';
    return null;
  }

  Future<void> logout() async {
    await _api.logout();
    clearLocalState();
  }

  /// Clears what the app remembers about the user (also used when the
  /// session expires and the server has already rejected the tokens).
  void clearLocalState() {
    role = null;
    profile = null;
    _username = null;
    _needsProfileSetup = false;
    isUploadingImage = false;
    errorMessage = null;
    farmAcres = '110';
    farmStock = '4';
    farmStockLabel = 'Stock';
    notifyListeners();
  }
}
