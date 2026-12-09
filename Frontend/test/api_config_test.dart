import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:assignment2_doko/core/services/api_service.dart';

void main() {
  test('API_BASE_URL override takes precedence over platform defaults', () {
    const override = String.fromEnvironment('API_BASE_URL');
    if (override.isNotEmpty) {
      expect(ApiConfig.baseUrl, override);
      return;
    }

    if (kIsWeb) {
      expect(ApiConfig.baseUrl, 'http://127.0.0.1:8000/api');
      return;
    }

    final originalPlatform = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() {
      debugDefaultTargetPlatformOverride = originalPlatform;
    });
    expect(ApiConfig.baseUrl, 'http://10.0.2.2:8000/api');
  });
}
