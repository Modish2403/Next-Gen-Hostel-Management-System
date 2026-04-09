import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';

import 'app.dart';
import 'services/auth_service.dart';
import 'services/mongo_config.dart';
import 'utils/seed_data.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();

  String initialRoute = '/login';
  Widget app = const Center(child: CircularProgressIndicator());

  try {
    // Only initialize MongoDB on non-web platforms
    if (!kIsWeb) {
      await MongoConfig.initialize();
      // Auto-seed database if empty
      await SeedData().seedHostelAndRooms();
    }

    // Restore session
    final authService = AuthService();
    await authService.initializeUser();

    if (authService.currentUser != null) {
      if (authService.currentUser!.role == 'admin') {
        initialRoute = '/admin_dashboard';
      } else {
        initialRoute = '/student_dashboard';
      }
    }

    app = MyApp(initialRoute: initialRoute);
  } catch (e, stacktrace) {
    print('Error during initialization: $e');
    print(stacktrace);
    app = MaterialApp(
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              'Initialization Error:\n$e',
              style: const TextStyle(color: Colors.red, fontSize: 16),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }

  runApp(app);
}
