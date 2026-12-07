import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Where the Django backend lives.
///
/// Default works with an Android emulator or a USB phone when you run
///   adb reverse tcp:8000 tcp:8000
/// once (no backend change needed). Override at run time with e.g.
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api
class ApiConfig {
  ApiConfig._();
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );
}

/// Any failed request. [message] is already written for the user.
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  const ApiException(this.message, [this.statusCode]);

  @override
  String toString() => message;
}

/// Single place that talks to the Django REST API.
///
/// - Sends the JWT access token on every authenticated call.
/// - If the server answers 401, it tries the refresh token once, then
///   repeats the call. If that fails too, [onSessionExpired] fires.
/// - Tokens are kept in memory only (they are lost when the app is fully
///   closed). Persisting them needs an extra package such as
///   flutter_secure_storage.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const Duration _timeout = Duration(seconds: 20);

  String? _access;
  String? _refresh;

  /// Set by the app so it can send the user back to the login screen.
  void Function()? onSessionExpired;

  bool get hasSession => _access != null;

  // ---------------------------------------------------------------- auth

  Future<Map<String, dynamic>> registerFarmer(Map<String, dynamic> body) async {
    final data = await _request('POST', '/users/register/farmer/', body: body, auth: false);
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> registerBusiness(Map<String, dynamic> body) async {
    final data = await _request('POST', '/users/register/business/', body: body, auth: false);
    return Map<String, dynamic>.from(data as Map);
  }

  /// [identifier] may be the username or the email. Returns the user map
  /// from the login response: {id, username, email, role}.
  Future<Map<String, dynamic>> login(String identifier, String password) async {
    final body = identifier.contains('@')
        ? {'email': identifier.trim().toLowerCase(), 'password': password}
        : {'username': identifier.trim(), 'password': password};

    final data = await _request('POST', '/users/login/', body: body, auth: false);
    final map = Map<String, dynamic>.from(data as Map);
    _access = map['access'] as String?;
    _refresh = map['refresh'] as String?;
    return Map<String, dynamic>.from(map['user'] as Map);
  }

  Future<void> logout() async {
    final refresh = _refresh;
    try {
      if (refresh != null && _access != null) {
        await _request('POST', '/users/logout/', body: {'refresh': refresh}, retryOn401: false);
      }
    } catch (_) {
      // Logging out locally must always work, even if the server is unreachable.
    } finally {
      clearSession();
    }
  }

  void clearSession() {
    _access = null;
    _refresh = null;
  }

  // ------------------------------------------------------------- profile

  Future<Map<String, dynamic>> getProfile() async {
    final data = await _request('GET', '/users/profile/');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    final data = await _request('PATCH', '/users/profile/', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  // ------------------------------------------------------------ products

  /// Active products for browsing (farmers and businesses can both call it).
  Future<List<Map<String, dynamic>>> listProducts({String? search, String? category}) async {
    final data = await _request('GET', '/marketplace/products/', query: {
      'page_size': '100',
      if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      if (category != null && category.isNotEmpty) 'category': category,
    });
    return _asList(data);
  }

  Future<Map<String, dynamic>> getProduct(String id) async {
    final data = await _request('GET', '/marketplace/products/$id/');
    return Map<String, dynamic>.from(data as Map);
  }

  /// Farmer only: all of my products, including inactive ones.
  Future<List<Map<String, dynamic>>> myProducts() async {
    final data = await _request('GET', '/marketplace/my-products/');
    return _asList(data);
  }

  Future<Map<String, dynamic>> createProduct(Map<String, dynamic> body) async {
    final data = await _request('POST', '/marketplace/products/', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> updateProduct(String id, Map<String, dynamic> body) async {
    final data = await _request('PATCH', '/marketplace/products/$id/', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> deleteProduct(String id) async {
    await _request('DELETE', '/marketplace/products/$id/');
  }

  // -------------------------------------------------------------- orders

  Future<Map<String, dynamic>> createOrder({
    required String productId,
    required String quantity,
    String note = '',
  }) async {
    final data = await _request('POST', '/orders/', body: {
      'product': int.tryParse(productId) ?? productId,
      'quantity': quantity,
      if (note.trim().isNotEmpty) 'note': note.trim(),
    });
    return Map<String, dynamic>.from(data as Map);
  }

  /// Business: orders I placed.
  Future<List<Map<String, dynamic>>> myOrders() async {
    final data = await _request('GET', '/orders/my-orders/');
    return _asList(data);
  }

  /// Farmer: orders for my products.
  Future<List<Map<String, dynamic>>> incomingOrders() async {
    final data = await _request('GET', '/orders/incoming/');
    return _asList(data);
  }

  /// [action] is one of: accept, reject (farmer) / cancel, complete (business).
  Future<Map<String, dynamic>> orderAction(String orderId, String action) async {
    final data = await _request('POST', '/orders/$orderId/$action/');
    return Map<String, dynamic>.from(data as Map);
  }

  // ------------------------------------------------------------ internals

  /// Paginated endpoints return {count, next, previous, results: [...]},
  /// unpaginated ones return a plain list. Handle both.
  List<Map<String, dynamic>> _asList(dynamic data) {
    final raw = data is Map ? (data['results'] as List? ?? const []) : (data as List? ?? const []);
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<dynamic> _request(
      String method,
      String path, {
        Map<String, dynamic>? body,
        Map<String, String>? query,
        bool auth = true,
        bool retryOn401 = true,
      }) async {
    var response = await _send(method, path, body: body, query: query, auth: auth);

    if (response.statusCode == 401 && auth && retryOn401 && _refresh != null) {
      if (await _tryRefresh()) {
        response = await _send(method, path, body: body, query: query, auth: auth);
      }
    }

    if (response.statusCode == 401 && auth && retryOn401) {
      clearSession();
      onSessionExpired?.call();
      throw const ApiException('Your session has expired. Please log in again.', 401);
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }

    throw ApiException(_errorMessage(response), response.statusCode);
  }

  Future<http.Response> _send(
      String method,
      String path, {
        Map<String, dynamic>? body,
        Map<String, String>? query,
        required bool auth,
      }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}$path').replace(
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
    final headers = <String, String>{
      'Accept': 'application/json',
      if (body != null) 'Content-Type': 'application/json',
      if (auth && _access != null) 'Authorization': 'Bearer $_access',
    };
    final encoded = body == null ? null : jsonEncode(body);

    try {
      final Future<http.Response> call;
      switch (method) {
        case 'POST':
          call = http.post(uri, headers: headers, body: encoded);
          break;
        case 'PATCH':
          call = http.patch(uri, headers: headers, body: encoded);
          break;
        case 'DELETE':
          call = http.delete(uri, headers: headers);
          break;
        default:
          call = http.get(uri, headers: headers);
      }
      return await call.timeout(_timeout);
    } on TimeoutException {
      throw const ApiException('The server took too long to respond. Please try again.');
    } catch (_) {
      throw ApiException(
        "Can't reach the server at ${ApiConfig.baseUrl}. "
            'Check that the backend is running and the phone can reach it.',
      );
    }
  }

  Future<bool> _tryRefresh() async {
    try {
      final response = await _send('POST', '/users/token/refresh/', body: {'refresh': _refresh}, auth: false);
      if (response.statusCode != 200) return false;
      final map = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      _access = map['access'] as String?;
      // The backend rotates refresh tokens, so keep the new one.
      _refresh = (map['refresh'] as String?) ?? _refresh;
      return _access != null;
    } catch (_) {
      return false;
    }
  }

  /// Turns Django REST Framework error bodies into one readable sentence.
  String _errorMessage(http.Response response) {
    if (response.statusCode == 429) {
      return 'Too many attempts. Please wait a little and try again.';
    }
    if (response.statusCode >= 500) {
      return 'The server ran into a problem. Please try again.';
    }

    dynamic decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      return 'Something went wrong (${response.statusCode}).';
    }

    if (response.statusCode == 401 && decoded is Map && decoded['detail'] != null) {
      return 'Incorrect email/username or password.';
    }
    final text = _flatten(decoded);
    return text.isEmpty ? 'Something went wrong (${response.statusCode}).' : text;
  }

  String _flatten(dynamic value, [String? field]) {
    if (value is String) {
      return (field == null || field == 'detail' || field == 'non_field_errors')
          ? value
          : '${_pretty(field)}: $value';
    }
    if (value is List) {
      return value.map((e) => _flatten(e, field)).where((s) => s.isNotEmpty).join(' ');
    }
    if (value is Map) {
      return value.entries
          .map((e) => _flatten(e.value, e.key.toString()))
          .where((s) => s.isNotEmpty)
          .join(' ');
    }
    return '';
  }

  String _pretty(String field) {
    final spaced = field.replaceAll('_', ' ');
    return spaced.isEmpty ? field : '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }
}