/// A temporary stand-in for a real backend + database.
///
/// This lets registration and login actually work end-to-end — storing
/// a user, checking a password, remembering a role — without any network
/// call and without touching the Django backend folder at all.
///
/// IMPORTANT: this is in-memory only. Data lives in app memory and is
/// cleared when the app fully restarts (not just hot reload) — it is
/// NOT the same as your Postgres database, and nothing here writes to
/// it. When you're ready to connect for real, swap AuthController's
/// internals to call ApiService (already built) instead of this class —
/// nothing else in the app needs to change, since every other screen
/// only ever talks to AuthController, never to this store directly.
class LocalUserRecord {
  final String fullName;
  final String password;
  final String
  role; // 'farmer' | 'business' — matches the Django model's choices
  final String phone;

  LocalUserRecord({
    required this.fullName,
    required this.password,
    required this.role,
    required this.phone,
  });
}

class LocalAuthStore {
  LocalAuthStore._internal();
  static final LocalAuthStore instance = LocalAuthStore._internal();

  final Map<String, LocalUserRecord> _users = {};

  bool exists(String fullName) => _users.containsKey(_key(fullName));

  void register(String fullName, String password, String role, String phone) {
    _users[_key(fullName)] = LocalUserRecord(
      fullName: fullName,
      password: password,
      role: role,
      phone: phone,
    );
  }

  LocalUserRecord? login(String fullName, String password) {
    final record = _users[_key(fullName)];
    if (record != null && record.password == password) return record;
    return null;
  }

  String _key(String fullName) => fullName.trim().toLowerCase();
}
