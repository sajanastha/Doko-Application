import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Stores JWT tokens in the platform's secure keystore/keychain.
///
/// Every operation is defensive: if secure storage is unavailable (for
/// example inside a widget test or on an unsupported platform) the app keeps
/// working with in-memory tokens instead of crashing.
class TokenStorage {
  TokenStorage._();

  static final TokenStorage instance = TokenStorage._();

  static const _accessKey = 'doko_access_token';
  static const _refreshKey = 'doko_refresh_token';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<(String?, String?)> read() async {
    try {
      final values = await Future.wait([
        _storage.read(key: _accessKey),
        _storage.read(key: _refreshKey),
      ]);
      return (values[0], values[1]);
    } catch (_) {
      return (null, null);
    }
  }

  Future<void> write({required String access, required String refresh}) async {
    try {
      await Future.wait([
        _storage.write(key: _accessKey, value: access),
        _storage.write(key: _refreshKey, value: refresh),
      ]);
    } catch (_) {
      // In-memory session still works for this app run.
    }
  }

  Future<void> clear() async {
    try {
      await Future.wait([
        _storage.delete(key: _accessKey),
        _storage.delete(key: _refreshKey),
      ]);
    } catch (_) {
      // Nothing else to do; the in-memory tokens are cleared by ApiService.
    }
  }
}
