import 'package:flutter/material.dart';
import '../../../core/services/local_auth_store.dart';

// Not used yet — kept here so reconnecting later is a one-line swap:
// import '../../../core/services/api_service.dart';

/// Holds login state and the current user's role, app-wide.
///
/// CURRENT MODE: backed by LocalAuthStore (in-memory, no network, no
/// Django backend involved) — this is deliberate, so every button
/// actually works end-to-end while the real backend connection is
/// still being finished separately. To reconnect to Django later,
/// only the two method bodies below need to change (call ApiService
/// instead of LocalAuthStore) — every screen that uses AuthController
/// stays exactly the same.
///
/// Role strings ('farmer' / 'business') intentionally match
/// UserProfile.ROLE_CHOICES in the Django model, for that same reason.
class AuthController extends ChangeNotifier {
  bool isLoading = false;
  String? errorMessage;

  String? role; // 'farmer' | 'business' | null (not logged in)
  String? fullName;

  bool get isLoggedIn => role != null;
  bool get isFarmer => role == 'farmer';
  bool get isBusiness => role == 'business';

  Future<bool> register({
    required String fullName,
    required String password,
    required String role,
    required String phone,
  }) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    // Small artificial delay so the button's loading spinner is visible —
    // a real network call will have its own natural delay once connected.
    await Future.delayed(const Duration(milliseconds: 400));

    if (LocalAuthStore.instance.exists(fullName)) {
      errorMessage = 'Someone with this name already registered. Try logging in instead.';
      isLoading = false;
      notifyListeners();
      return false;
    }

    LocalAuthStore.instance.register(fullName, password, role, phone);
    isLoading = false;
    notifyListeners();
    return true;
  }

  Future<bool> login({required String fullName, required String password}) async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 400));

    final record = LocalAuthStore.instance.login(fullName, password);
    if (record == null) {
      errorMessage = "Name or password not recognized — check what you registered with.";
      isLoading = false;
      notifyListeners();
      return false;
    }

    role = record.role;
    this.fullName = record.fullName;
    isLoading = false;
    notifyListeners();
    return true;
  }

  void logout() {
    role = null;
    fullName = null;
    notifyListeners();
  }
}