import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class MongoConfig {
  static bool _initialized = false;

  // IMPORTANT: For a real Android phone on the same WiFi network,
  // replace 'YOUR_PC_IP' below with your computer's local IP address.
  // Find it by running 'ipconfig' in CMD and looking for IPv4 Address.
  // Example: 192.168.1.5
  //
  // For Android Emulator, use 10.0.2.2
  // For Web / Desktop, use localhost

  static String get _apiBaseUrl {
    if (kIsWeb) {
      return 'http://localhost:3000/api';
    } else if (defaultTargetPlatform == TargetPlatform.android) {
      // Use your PC's local WiFi IP for real Android device
      return 'http://10.253.55.15:3000/api';
    } else {
      return 'http://localhost:3000/api';
    }
  }

  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      final response = await http
          .get(Uri.parse('$_apiBaseUrl/health'))
          .timeout(const Duration(seconds: 5));
      if (response.statusCode == 200) {
        _initialized = true;
        print('✅ API connected successfully at $_apiBaseUrl');
      } else {
        throw Exception('API server returned ${response.statusCode}');
      }
    } catch (e) {
      print('⚠️ API server not available at $_apiBaseUrl: $e');
      // Continue with mock data fallback
      _initialized = true;
    }
  }

  static bool get isInitialized => _initialized;

  static String get apiBaseUrl => _apiBaseUrl;
}
