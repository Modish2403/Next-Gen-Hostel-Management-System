import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'database_helper.dart';
import '../models/user_model.dart';
import 'mongo_config.dart';
import 'package:uuid/uuid.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();

  factory AuthService() {
    return _instance;
  }

  AuthService._internal();
  final DatabaseHelper _dbHelper = DatabaseHelper();
  UserModel? _currentUser;

  // Synchronous getter for compatibility
  UserModel? get currentUser => _currentUser;

  // Initialize session on app start
  Future<void> initializeUser() async {
    final prefs = await SharedPreferences.getInstance();
    final uid = prefs.getString('user_uid');
    if (uid != null && !kIsWeb) {
      final userData = await _dbHelper.getUserById(uid);
      if (userData != null) {
        _currentUser = UserModel(
          uid: userData['uid'],
          email: userData['email'],
          name: userData['name'],
          role: userData['role'],
        );
      }
    } else if (uid != null && kIsWeb) {
      // On web, store user data in SharedPreferences
      final email = prefs.getString('user_email');
      final name = prefs.getString('user_name');
      final role = prefs.getString('user_role');

      if (email != null && name != null && role != null) {
        _currentUser = UserModel(
          uid: uid,
          email: email,
          name: name,
          role: role,
        );
      }
    }
  }

  // Sign Up
  Future<void> signUp({
    required String email,
    required String password,
    String? name,
    required String role,
  }) async {
    if (kIsWeb) {
      // Use web API
      final response = await http.post(
        Uri.parse('${MongoConfig.apiBaseUrl}/users'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'email': email,
          'password': password,
          'name': name,
          'role': role,
        }),
      );

      if (response.statusCode == 201) {
        // Success - user created
        return;
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw errorData['error'] ?? 'Validation failed';
      } else {
        throw 'Failed to create user. Please try again.';
      }
    } else {
      // Use local database (mobile/desktop)
      // Check if user exists
      final existingUser = await _dbHelper.getUser(email, password);
      if (existingUser != null) {
        throw 'User already exists using this email';
      }

      // Generate sequential UID
      final adminUsers = await _dbHelper.getUsersByRole('admin');
      final studentUsers = await _dbHelper.getUsersByRole('student');
      final allUsers = [...adminUsers, ...studentUsers];
      
      int maxId = 0;
      for (var u in allUsers) {
        final currentId = int.tryParse(u['uid'].toString()) ?? 0;
        if (currentId > maxId) {
          maxId = currentId;
        }
      }
      final uid = (maxId + 1).toString();

      await _dbHelper.insertUser({
        'uid': uid,
        'email': email,
        'name': name,
        'role': role,
        'createdAt': DateTime.now().toIso8601String(),
      }, password);
    }
  }

  // Sign In
  Future<UserModel> signIn({
    required String identifier,
    required String password,
  }) async {
    Map<String, dynamic>? userData;

    if (kIsWeb) {
      // Use web API
      final response = await http.post(
        Uri.parse('${MongoConfig.apiBaseUrl}/users/login'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'identifier': identifier,
          'password': password,
        }),
      );

      if (response.statusCode == 200) {
        userData = json.decode(response.body);
      } else if (response.statusCode == 400) {
        final errorData = json.decode(response.body);
        throw errorData['error'] ?? 'Invalid credentials';
      } else if (response.statusCode == 401) {
        throw 'Invalid email or password';
      } else {
        throw 'Login failed. Please try again.';
      }
    } else {
      // Use local database (mobile/desktop)
      userData = await _dbHelper.getUser(identifier, password);

      if (userData == null) {
        throw 'Invalid email or password';
      }
    }

    final user = UserModel(
      uid: userData!['uid']?.toString() ?? '',
      email: userData['email']?.toString() ?? '',
      name: userData['name']?.toString() ?? '',
      role: userData['role']?.toString() ?? 'student',
    );

    // Persist Session
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_uid', user.uid);
    await prefs.setString('user_role', user.role);

    // On web, also store email and name for session recovery
    if (kIsWeb) {
      await prefs.setString('user_email', user.email);
      await prefs.setString('user_name', user.name ?? '');
    }

    _currentUser = user;

    return user;
  }

  // Sign Out
  Future<void> signOut() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    _currentUser = null;
  }

  // Get Current User (Restoring session)
  Future<String?> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_uid');
  }

  Future<String?> getUserRole(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_role');
  }
}
