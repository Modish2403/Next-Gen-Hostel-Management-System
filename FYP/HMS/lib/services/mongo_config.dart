import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class MongoConfig {
  static bool _initialized = false;
  static String get _apiBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000/api';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:3000/api';
    } else {
      return 'http://localhost:3000/api';
    }
  }

  static Future<void> initialize() async {
    if (_initialized) return;

    if (kIsWeb) {
      // Web: Use HTTP API instead of direct MongoDB connection
      try {
        final response = await http.get(Uri.parse('$_apiBaseUrl/health'));
        if (response.statusCode == 200) {
          _initialized = true;
          print('API connected successfully');
        } else {
          throw Exception('API server not available');
        }
      } catch (e) {
        print('Warning: API server not available, using mock data: $e');
        // For development, continue with mock data
        _initialized = true;
      }
    } else {
      // Mobile/Desktop: Use direct MongoDB connection (original code)
      // This would require mongo_dart package for non-web platforms
      print(
          'MongoDB connection for non-web platforms not implemented in this web fix');
      _initialized = true;
    }
  }

  static bool get isInitialized => _initialized;

  static String get apiBaseUrl => _apiBaseUrl;
}
