import 'package:flutter/material.dart';
import '../../../core/services/api_service.dart';

/// Holds login state, the current user's role and their profile, app-wide.
/// Talks to the Django backend through [ApiService].
///
/// Role strings ('farmer' / 'business') match UserProfile.ROLE_CHOICES.
class AuthController extends ChangeNotifier {
  final ApiService _api = ApiService.instance;

  bool isLoading = false;
  String? errorMessage;

  String? role; // 'farmer' | 'business' | null (not logged in)
  Map<String, dynamic>? profile; // from GET /api/users/profile/
  String? _username;

  bool get isLoggedIn => role != null;
  bool get isFarmer => role == 'farmer';
  bool get isBusiness => role == 'business';

  /// Name shown in greetings: first name if we have one, otherwise the
  /// part of the username/email before the "@".
  String get displayName {
    final full = (profile?['full_name'] as String? ?? '').trim();
    if (full.isNotEmpty) return full.split(' ').first;
    final name = _username ?? '';
    return name.contains('@') ? name.split('@').first : name;
  }

  String get fullName => (profile?['full_name'] as String? ?? '').trim();

  /// Registers a farmer or a business. [data] holds the form fields
  /// (see register_screen.dart). Returns true on success.
  Future<bool> register({required String role, required Map<String, dynamic> data}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (role == 'farmer') {
        await _api.registerFarmer(data);
      } else {
        await _api.registerBusiness(data);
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
  Future<bool> login({required String identifier, required String password}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      final user = await _api.login(identifier, password);
      role = user['role'] as String?;
      _username = user['username'] as String?;

      if (role != 'farmer' && role != 'business') {
        _api.clearSession();
        role = null;
        errorMessage = 'This account has no farmer or business profile.';
        isLoading = false;
        notifyListeners();
        return false;
      }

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

  /// Saves changed profile fields (PATCH). Returns true on success.
  Future<bool> updateProfile(Map<String, dynamic> changes) async {
    errorMessage = null;
    try {
      profile = await _api.updateProfile(changes);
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
    errorMessage = null;
    notifyListeners();
  }
}