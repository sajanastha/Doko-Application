import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'token_storage.dart';

/// Where the Django backend lives.
///
/// Chrome uses loopback; the Android emulator uses its host alias 10.0.2.2.
/// Override at run time with e.g.
///   flutter run --dart-define=API_BASE_URL=http://192.168.1.20:8000/api
class ApiConfig {
  ApiConfig._();
  static const String _baseUrlOverride = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_baseUrlOverride.isNotEmpty) return _baseUrlOverride;
    if (kIsWeb) return 'http://127.0.0.1:8000/api';
    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000/api';
    }
    return 'http://127.0.0.1:8000/api';
  }
}

String? resolveApiUrl(String? raw) {
  final value = (raw ?? '').trim();
  if (value.isEmpty) return null;
  final parsed = Uri.tryParse(value);
  if (parsed != null && parsed.hasScheme) return value;
  return Uri.parse(ApiConfig.baseUrl).resolve(value).toString();
}

Uri _apiUri(String path) {
  final configured = Uri.parse(ApiConfig.baseUrl);
  final basePath = configured.path.endsWith('/')
      ? configured.path
      : '${configured.path}/';
  final base = configured.replace(path: basePath, query: null, fragment: null);
  return base.resolve(path.startsWith('/') ? path.substring(1) : path);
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
/// - Tokens are kept in memory and mirrored to secure storage so the user
///   stays logged in after restarting the app.
class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  static const Duration _timeout = Duration(seconds: 20);

  final TokenStorage _tokenStorage = TokenStorage.instance;

  String? _access;
  String? _refresh;

  /// Set by the app so it can send the user back to the login screen.
  void Function()? onSessionExpired;

  bool get hasSession => _access != null;
  String? get accessToken => _access;

  Future<String?> refreshAccessToken() async {
    if (_refresh == null || !await _tryRefresh()) return null;
    return _access;
  }

  /// WebSocket host for Django Channels. [ApiConfig.baseUrl] points at
  /// `.../api`, while the chat socket lives at the server root.
  String get webSocketBaseUrl {
    final uri = Uri.parse(ApiConfig.baseUrl);
    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    if (path.endsWith('/api')) {
      path = path.substring(0, path.length - 4);
    }
    return uri
        .replace(
          scheme: uri.scheme == 'https' ? 'wss' : 'ws',
          path: path,
          query: null,
          fragment: null,
        )
        .toString();
  }

  /// Loads tokens saved by a previous app run. Returns false when there is
  /// nothing saved.
  Future<bool> restoreSession() async {
    final (access, refresh) = await _tokenStorage.read();
    if (access == null || access.isEmpty) return false;
    _access = access;
    _refresh = refresh;
    return true;
  }

  // ---------------------------------------------------------------- auth

  Future<Map<String, dynamic>> registerFarmer(
    Map<String, dynamic> body, {
    List<int>? imageBytes,
    String? imageFilename,
    String imageFieldName = 'farmer_image',
  }) async {
    final data = imageBytes == null
        ? await _request(
            'POST',
            '/users/register/farmer/',
            body: body,
            auth: false,
          )
        : await _multipartRequest(
            'POST',
            '/users/register/farmer/',
            fields: _formFields(body),
            imageBytes: imageBytes,
            imageFilename: imageFilename ?? 'farmer.jpg',
            imageFieldName: imageFieldName,
            auth: false,
          );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> registerBusiness(
    Map<String, dynamic> body, {
    List<int>? imageBytes,
    String? imageFilename,
    String imageFieldName = 'business_image',
  }) async {
    final data = imageBytes == null
        ? await _request(
            'POST',
            '/users/register/business/',
            body: body,
            auth: false,
          )
        : await _multipartRequest(
            'POST',
            '/users/register/business/',
            fields: _formFields(body),
            imageBytes: imageBytes,
            imageFilename: imageFilename ?? 'business.jpg',
            imageFieldName: imageFieldName,
            auth: false,
          );
    return Map<String, dynamic>.from(data as Map);
  }

  /// [identifier] may be the username or the email. Returns the user map
  /// from the login response: {id, username, email, role}.
  Future<Map<String, dynamic>> login(String identifier, String password) async {
    final body = identifier.contains('@')
        ? {'email': identifier.trim().toLowerCase(), 'password': password}
        : {'username': identifier.trim(), 'password': password};

    final data = await _request(
      'POST',
      '/users/login/',
      body: body,
      auth: false,
      debugLoginResponse: true,
      diagnosticSecrets: [identifier, password],
    );
    final map = Map<String, dynamic>.from(data as Map);
    _access = map['access'] as String?;
    _refresh = map['refresh'] as String?;
    final access = _access;
    final refresh = _refresh;
    if (access != null && refresh != null) {
      await _tokenStorage.write(access: access, refresh: refresh);
    }
    return Map<String, dynamic>.from(map['user'] as Map);
  }

  Future<void> requestPasswordReset(String email) async {
    await _request(
      'POST',
      '/users/password-reset/',
      body: {'email': email.trim().toLowerCase()},
      auth: false,
    );
  }

  Future<void> confirmPasswordReset({
    required String token,
    required String newPassword,
  }) async {
    await _request(
      'POST',
      '/users/password-reset/confirm/',
      body: {'token': token.trim(), 'new_password': newPassword},
      auth: false,
    );
  }

  Future<void> logout() async {
    final refresh = _refresh;
    try {
      if (refresh != null && _access != null) {
        await _request(
          'POST',
          '/users/logout/',
          body: {'refresh': refresh},
          retryOn401: false,
        );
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
    unawaited(_tokenStorage.clear());
  }

  // ------------------------------------------------------------- profile

  Future<Map<String, dynamic>> getProfile() async {
    final data = await _request('GET', '/users/profile/');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> getProfileSetupStatus() async {
    final data = await _request('GET', '/users/profile/setup/');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> completeProfile(
    String role,
    Map<String, dynamic> body, {
    List<int>? imageBytes,
    String? imageFilename,
    String? imageFieldName,
  }) async {
    final payload = <String, dynamic>{'role': role, ...body};
    final data = imageBytes == null
        ? await _request('POST', '/users/profile/setup/', body: payload)
        : await _multipartRequest(
            'POST',
            '/users/profile/setup/',
            fields: _formFields(payload),
            imageBytes: imageBytes,
            imageFilename: imageFilename ?? 'profile.jpg',
            imageFieldName: imageFieldName ?? 'farmer_image',
          );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> body) async {
    final data = await _request('PATCH', '/users/profile/', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> uploadProfileImage({
    required String fieldName,
    required List<int> imageBytes,
    required String filename,
  }) async {
    final data = await _multipartRequest(
      'PATCH',
      '/users/profile/',
      fields: const {},
      imageBytes: imageBytes,
      imageFilename: filename,
      imageFieldName: fieldName,
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> removeProfileImage(String fieldName) async {
    final data = await _request(
      'PATCH',
      '/users/profile/',
      body: <String, dynamic>{fieldName: null},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  // ------------------------------------------------------------ products

  /// Active products for browsing (farmers and businesses can both call it).
  Future<List<Map<String, dynamic>>> listProducts({
    String? search,
    String? category,
  }) async {
    final data = await _request(
      'GET',
      '/marketplace/products/',
      query: {
        'page_size': '100',
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
        if (category != null && category.isNotEmpty) 'category': category,
      },
    );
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

  Future<Map<String, dynamic>> createProduct(
    Map<String, dynamic> body, {
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final data = imageBytes == null
        ? await _request('POST', '/marketplace/products/', body: body)
        : await _multipartRequest(
            'POST',
            '/marketplace/products/',
            fields: _productFields(body),
            imageBytes: imageBytes,
            imageFilename: imageFilename ?? 'product.jpg',
          );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> updateProduct(
    String id,
    Map<String, dynamic> body, {
    List<int>? imageBytes,
    String? imageFilename,
  }) async {
    final data = imageBytes == null
        ? await _request('PATCH', '/marketplace/products/$id/', body: body)
        : await _multipartRequest(
            'PATCH',
            '/marketplace/products/$id/',
            fields: _productFields(body),
            imageBytes: imageBytes,
            imageFilename: imageFilename ?? 'product.jpg',
          );
    return Map<String, dynamic>.from(data as Map);
  }

  Map<String, String> _productFields(Map<String, dynamic> body) {
    return body.map((key, value) => MapEntry(key, '$value'));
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
    final data = await _request(
      'POST',
      '/orders/',
      body: {
        'product': int.tryParse(productId) ?? productId,
        'quantity': quantity,
        if (note.trim().isNotEmpty) 'note': note.trim(),
      },
    );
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

  Future<Map<String, dynamic>> getOrder(String id) async {
    final data = await _request('GET', '/orders/$id/');
    return Map<String, dynamic>.from(data as Map);
  }

  /// [action] is one of: accept, reject (farmer) / cancel, complete (business).
  Future<Map<String, dynamic>> orderAction(
    String orderId,
    String action,
  ) async {
    final data = await _request('POST', '/orders/$orderId/$action/');
    return Map<String, dynamic>.from(data as Map);
  }

  // ---------------------------------------------------------------- chat

  /// Conversations the current farmer/business participates in.
  Future<List<Map<String, dynamic>>> listConversations() async {
    final data = await _request(
      'GET',
      '/chat/conversations/',
      query: {'page_size': '100'},
    );
    return _asList(data);
  }

  Future<Map<String, dynamic>> getConversation(String id) async {
    final data = await _request('GET', '/chat/conversations/$id/');
    return Map<String, dynamic>.from(data as Map);
  }

  Future<Map<String, dynamic>> getOtherParticipantProfile(
    String conversationId,
  ) async {
    final data = await _request(
      'GET',
      '/chat/conversations/$conversationId/other-profile/',
    );
    return Map<String, dynamic>.from(data as Map);
  }

  /// Creates (or returns) the one conversation for this farmer/business pair,
  /// optionally scoped to a product or an order. [participantId] is the other
  /// user's profile id.
  Future<Map<String, dynamic>> createConversation({
    required int participantId,
    int? productId,
    int? orderId,
    String? message,
  }) async {
    final body = <String, dynamic>{'participant': participantId};
    if (productId != null) body['product'] = productId;
    if (orderId != null) body['order'] = orderId;
    if (message != null && message.trim().isNotEmpty) {
      body['message'] = message.trim();
    }

    final data = await _request('POST', '/chat/conversations/', body: body);
    return Map<String, dynamic>.from(data as Map);
  }

  /// Newest-first paginated history. The UI reverses it for display.
  Future<List<Map<String, dynamic>>> listMessages(String conversationId) async {
    final data = await _request(
      'GET',
      '/chat/conversations/$conversationId/messages/',
      query: {'page_size': '100'},
    );
    return _asList(data);
  }

  Future<Map<String, dynamic>> sendMessage(
    String conversationId,
    String content,
  ) async {
    final data = await _request(
      'POST',
      '/chat/conversations/$conversationId/messages/',
      body: {'content': content},
    );
    return Map<String, dynamic>.from(data as Map);
  }

  Future<void> markConversationRead(String conversationId) async {
    await _request('POST', '/chat/conversations/$conversationId/read/');
  }

  // ------------------------------------------------------- notifications

  Future<List<Map<String, dynamic>>> listNotifications() async {
    final data = await _request(
      'GET',
      '/notifications/',
      query: {'page_size': '100'},
    );
    return _asList(data);
  }

  Future<int> unreadNotificationCount() async {
    final data = await _request('GET', '/notifications/unread-count/');
    final value = data is Map ? data['unread_count'] : null;
    if (value is int) return value;
    final parsed = int.tryParse('$value');
    if (parsed == null) {
      throw const FormatException('Invalid unread notification count.');
    }
    return parsed;
  }

  Future<void> markNotificationRead(String id) async {
    await _request('POST', '/notifications/$id/read/');
  }

  Future<void> markAllNotificationsRead() async {
    await _request('POST', '/notifications/mark-all-read/');
  }

  /// Sends a profile report and only the evidence explicitly chosen by the
  /// reporter. Chat messages are never included.
  Future<Map<String, dynamic>> createReport({
    required int reportedUserId,
    required String category,
    required String description,
    required List<({String filename, List<int> bytes})> evidence,
  }) async {
    final fields = <String, String>{
      'reported_user': '$reportedUserId',
      'category': category,
      'description': description,
    };
    var response = await _sendMultipartFiles(
      'POST',
      '/reports/',
      fields: fields,
      files: evidence,
    );
    if (response.statusCode == 401 && _refresh != null) {
      if (await _tryRefresh()) {
        response = await _sendMultipartFiles(
          'POST',
          '/reports/',
          fields: fields,
          files: evidence,
        );
      }
    }
    return Map<String, dynamic>.from(
      _handleResponse(response, auth: true, retryOn401: true) as Map,
    );
  }

  // ------------------------------------------------------------ internals

  /// Paginated endpoints return {count, next, previous, results: [...]},
  /// unpaginated ones return a plain list. Handle both.
  List<Map<String, dynamic>> _asList(dynamic data) {
    final raw = data is Map
        ? (data['results'] as List? ?? const [])
        : (data as List? ?? const []);
    return raw.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Map<String, String> _formFields(Map<String, dynamic> body) =>
      body.map((key, value) => MapEntry(key, '$value'));

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    bool auth = true,
    bool retryOn401 = true,
    bool debugLoginResponse = false,
    List<String> diagnosticSecrets = const [],
  }) async {
    var response = await _send(
      method,
      path,
      body: body,
      query: query,
      auth: auth,
    );

    if (response.statusCode == 401 && auth && retryOn401 && _refresh != null) {
      if (await _tryRefresh()) {
        response = await _send(
          method,
          path,
          body: body,
          query: query,
          auth: auth,
        );
      }
    }

    return _handleResponse(
      response,
      auth: auth,
      retryOn401: retryOn401,
      debugLoginResponse: debugLoginResponse,
      diagnosticSecrets: diagnosticSecrets,
    );
  }

  Future<dynamic> _multipartRequest(
    String method,
    String path, {
    required Map<String, String> fields,
    required List<int> imageBytes,
    required String imageFilename,
    String imageFieldName = 'image',
    bool auth = true,
  }) async {
    var response = await _sendMultipart(
      method,
      path,
      fields: fields,
      imageBytes: imageBytes,
      imageFilename: imageFilename,
      imageFieldName: imageFieldName,
      auth: auth,
    );

    if (response.statusCode == 401 && auth && _refresh != null) {
      if (await _tryRefresh()) {
        response = await _sendMultipart(
          method,
          path,
          fields: fields,
          imageBytes: imageBytes,
          imageFilename: imageFilename,
          imageFieldName: imageFieldName,
          auth: auth,
        );
      }
    }

    return _handleResponse(response, auth: auth, retryOn401: auth);
  }

  Future<http.Response> _sendMultipartFiles(
    String method,
    String path, {
    required Map<String, String> fields,
    required List<({String filename, List<int> bytes})> files,
  }) async {
    final uri = _apiUri(path);
    final request = http.MultipartRequest(method, uri)
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields);
    for (final file in files) {
      request.files.add(
        http.MultipartFile.fromBytes(
          'evidence',
          file.bytes,
          filename: file.filename,
        ),
      );
    }
    if (_access != null) {
      request.headers['Authorization'] = 'Bearer $_access';
    }

    try {
      final streamed = await request.send().timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Please try again.',
      );
    } catch (_) {
      throw ApiException(
        "Can't reach the server at ${ApiConfig.baseUrl}. "
        'Check that the backend is running and the phone can reach it.',
      );
    }
  }

  dynamic _handleResponse(
    http.Response response, {
    required bool auth,
    required bool retryOn401,
    bool debugLoginResponse = false,
    List<String> diagnosticSecrets = const [],
  }) {
    if (response.statusCode == 401 && auth && retryOn401) {
      clearSession();
      onSessionExpired?.call();
      throw const ApiException(
        'Your session has expired. Please log in again.',
        401,
      );
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (response.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(response.bodyBytes));
    }

    if (debugLoginResponse && kDebugMode) {
      _logSafeLoginError(response, diagnosticSecrets);
    }

    throw ApiException(_errorMessage(response), response.statusCode);
  }

  void _logSafeLoginError(
    http.Response response,
    List<String> diagnosticSecrets,
  ) {
    final contentType = response.headers['content-type'] ?? '(missing)';
    final body = _safeDiagnosticBody(response, contentType, diagnosticSecrets);
    debugPrint(
      '[Login diagnostic] HTTP ${response.statusCode}; '
      'Content-Type: $contentType; Body: $body',
    );
  }

  String _safeDiagnosticBody(
    http.Response response,
    String contentType,
    List<String> diagnosticSecrets,
  ) {
    final raw = utf8.decode(response.bodyBytes, allowMalformed: true);
    if (raw.isEmpty) return '<empty body>';

    if (contentType.toLowerCase().contains('json')) {
      try {
        final decoded = jsonDecode(raw);
        return jsonEncode(_sanitizeDiagnosticValue(decoded, diagnosticSecrets));
      } catch (_) {
        // Fall through to a redacted text representation for invalid JSON.
      }
    }

    if (contentType.toLowerCase().contains('html')) {
      final title = RegExp(
        r'<title[^>]*>(.*?)</title>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(raw)?.group(1);
      final heading = RegExp(
        r'<h1[^>]*>(.*?)</h1>',
        caseSensitive: false,
        dotAll: true,
      ).firstMatch(raw)?.group(1);
      final summary = [title, heading]
          .whereType<String>()
          .map((value) => _sanitizeDiagnosticText(value, diagnosticSecrets))
          .where((value) => value.isNotEmpty)
          .join(' | ');
      return summary.isEmpty
          ? '<HTML body omitted; ${response.bodyBytes.length} bytes>'
          : '$summary <remaining HTML omitted; ${response.bodyBytes.length} bytes>';
    }

    return _sanitizeDiagnosticText(raw, diagnosticSecrets);
  }

  dynamic _sanitizeDiagnosticValue(
    dynamic value,
    List<String> diagnosticSecrets, [
    String? key,
  ]) {
    if (key != null &&
        RegExp(
          r'(password|token|secret|authorization|credential)',
          caseSensitive: false,
        ).hasMatch(key)) {
      return '[REDACTED]';
    }
    if (value is Map) {
      return {
        for (final entry in value.entries)
          entry.key.toString(): _sanitizeDiagnosticValue(
            entry.value,
            diagnosticSecrets,
            entry.key.toString(),
          ),
      };
    }
    if (value is List) {
      return value
          .map((item) => _sanitizeDiagnosticValue(item, diagnosticSecrets))
          .toList();
    }
    if (value is String) {
      return _sanitizeDiagnosticText(value, diagnosticSecrets);
    }
    return value;
  }

  String _sanitizeDiagnosticText(String value, List<String> diagnosticSecrets) {
    var safe = value;
    for (final secret in diagnosticSecrets) {
      if (secret.isNotEmpty) safe = safe.replaceAll(secret, '[REDACTED]');
    }
    safe = safe.replaceAll(RegExp(r'<[^>]*>'), ' ');
    safe = safe.replaceAll(
      RegExp(
        r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b',
        caseSensitive: false,
      ),
      '[REDACTED_EMAIL]',
    );
    safe = safe.replaceAll(
      RegExp(r'\b(?:[A-Z0-9_-]+\.){2}[A-Z0-9_-]+\b', caseSensitive: false),
      '[REDACTED_TOKEN]',
    );
    safe = safe.replaceAll(
      RegExp(r'\+?[0-9][0-9 ().-]{7,}[0-9]'),
      '[REDACTED_PHONE]',
    );
    safe = safe.replaceAllMapped(
      RegExp(
        r'(password|access[_-]?token|refresh[_-]?token|secret|authorization)\s*[:=]\s*[^\s,;"<>]+',
        caseSensitive: false,
      ),
      (match) => '${match[1]}=[REDACTED]',
    );
    safe = safe.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (safe.length > 1000) safe = '${safe.substring(0, 1000)}…';
    return safe;
  }

  Future<http.Response> _send(
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
    required bool auth,
  }) async {
    final uri = _apiUri(
      path,
    ).replace(queryParameters: (query == null || query.isEmpty) ? null : query);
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
      throw const ApiException(
        'The server took too long to respond. Please try again.',
      );
    } catch (_) {
      throw ApiException(
        "Can't reach the server at ${ApiConfig.baseUrl}. "
        'Check that the backend is running and the phone can reach it.',
      );
    }
  }

  Future<http.Response> _sendMultipart(
    String method,
    String path, {
    required Map<String, String> fields,
    required List<int> imageBytes,
    required String imageFilename,
    required String imageFieldName,
    required bool auth,
  }) async {
    final uri = _apiUri(path);
    final request = http.MultipartRequest(method, uri)
      ..headers['Accept'] = 'application/json'
      ..fields.addAll(fields)
      ..files.add(
        http.MultipartFile.fromBytes(
          imageFieldName,
          imageBytes,
          filename: imageFilename,
        ),
      );
    if (auth && _access != null) {
      request.headers['Authorization'] = 'Bearer $_access';
    }

    try {
      final streamed = await request.send().timeout(_timeout);
      return await http.Response.fromStream(streamed).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        'The server took too long to respond. Please try again.',
      );
    } catch (_) {
      throw ApiException(
        "Can't reach the server at ${ApiConfig.baseUrl}. "
        'Check that the backend is running and the phone can reach it.',
      );
    }
  }

  Future<bool> _tryRefresh() async {
    try {
      final response = await _send(
        'POST',
        '/users/token/refresh/',
        body: {'refresh': _refresh},
        auth: false,
      );
      if (response.statusCode != 200) return false;
      final map =
          jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      _access = map['access'] as String?;
      // The backend rotates refresh tokens, so keep the new one.
      _refresh = (map['refresh'] as String?) ?? _refresh;
      final access = _access;
      final refresh = _refresh;
      if (access != null && refresh != null) {
        await _tokenStorage.write(access: access, refresh: refresh);
      }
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

    if (response.statusCode == 401 &&
        decoded is Map &&
        decoded['detail'] != null) {
      return 'Incorrect email/username or password.';
    }
    final text = _flatten(decoded);
    return text.isEmpty
        ? 'Something went wrong (${response.statusCode}).'
        : text;
  }

  String _flatten(dynamic value, [String? field]) {
    if (value is String) {
      return (field == null || field == 'detail' || field == 'non_field_errors')
          ? value
          : '${_pretty(field)}: $value';
    }
    if (value is List) {
      return value
          .map((e) => _flatten(e, field))
          .where((s) => s.isNotEmpty)
          .join(' ');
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
    return spaced.isEmpty
        ? field
        : '${spaced[0].toUpperCase()}${spaced.substring(1)}';
  }
}
