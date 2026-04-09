import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';


import '../models/room_model.dart';
import '../models/complaint_model.dart';
import '../models/payment_model.dart';
import '../models/menu_model.dart';
import '../models/suggestion_model.dart';
import 'mongo_config.dart';

class WebDatabaseHelper {
  static final WebDatabaseHelper _instance = WebDatabaseHelper._internal();
  
  // Stream Controllers for Reactive UI
  final _roomController = StreamController<List<RoomModel>>.broadcast();
  final _complaintController = StreamController<List<ComplaintModel>>.broadcast();

  Stream<List<RoomModel>> get roomsStream => _roomController.stream;
  Stream<List<ComplaintModel>> get complaintsStream => _complaintController.stream;

  factory WebDatabaseHelper() {
    return _instance;
  }

  WebDatabaseHelper._internal();
  
  String get _apiBaseUrl => MongoConfig.apiBaseUrl;

  // Mock data for development when API server is not available
  final List<Map<String, dynamic>> _mockUsers = [
    {
      'uid': 'admin1',
      'email': 'admin@hostel.com',
      'password': 'admin123',
      'name': 'Admin User',
      'role': 'admin',
    },
    {
      'uid': 'student1',
      'email': 'student@hostel.com',
      'password': 'student123',
      'name': 'Student User',
      'role': 'student',
    }
  ];



  final List<Map<String, dynamic>> _mockRooms = [
    {
      'id': 'room1',
      'roomNumber': '101',
      'capacity': 3,
      'occupantIds': [],
      'floor': 1,
      'type': 'Standard',
      'baseRent': 5000.0,
      'maintenanceFee': 1000.0,
      'electricityFee': 500.0,
      'rent': 6500.0,
    }
  ];

  Future<http.Response> _makeRequest(String endpoint, {String method = 'GET', Map<String, dynamic>? body}) async {
    final url = Uri.parse('$_apiBaseUrl$endpoint');
    
    try {
      switch (method) {
        case 'GET':
          return await http.get(url);
        case 'POST':
          return await http.post(url, headers: {'Content-Type': 'application/json'}, body: body != null ? json.encode(body) : null);
        case 'PUT':
          return await http.put(url, headers: {'Content-Type': 'application/json'}, body: body != null ? json.encode(body) : null);
        case 'DELETE':
          return await http.delete(url);
        default:
          throw Exception('Unsupported HTTP method: $method');
      }
    } catch (e) {
      print('API request failed: $e');
      rethrow;
    }
  }

  // --- Helper to Notify Streams ---

  Future<void> _refreshRooms() async {
    final rooms = await getAllRooms();
    _roomController.add(rooms);
  }

  void loadRooms() {
    _refreshRooms();
  }

  Future<void> _refreshComplaints() async {
    final complaints = await getAllComplaints();
    _complaintController.add(complaints);
  }

  void loadComplaints() {
    _refreshComplaints();
  }

  // --- Users CRUD ---
  Future<int> insertUser(Map<String, dynamic> user, String password) async {
    try {
      final response = await _makeRequest('/users', method: 'POST', body: {...user, 'password': password});
      return response.statusCode == 201 ? 1 : 0;
    } catch (e) {
      print('Using mock data for insertUser');
      _mockUsers.add({...user, 'password': password});
      return 1;
    }
  }

  Future<int> updateUser(Map<String, dynamic> user) async {
    try {
      final response = await _makeRequest('/users/${user['uid']}', method: 'PUT', body: user);
      return response.statusCode == 200 ? 1 : 0;
    } catch (e) {
      print('Using mock data for updateUser');
      final index = _mockUsers.indexWhere((u) => u['uid'] == user['uid']);
      if (index != -1) {
        _mockUsers[index] = {..._mockUsers[index], ...user};
      }
      return 1;
    }
  }

  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    try {
      final response = await _makeRequest('/users/login', method: 'POST', body: {'email': email, 'password': password});
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('Using mock data for getUser');
      return _mockUsers.firstWhere(
        (u) => u['email'] == email && u['password'] == password,
        orElse: () => {},
      );
    }
  }

  Future<Map<String, dynamic>?> getUserById(String uid) async {
    try {
      final response = await _makeRequest('/users/$uid');
      if (response.statusCode == 200) {
        final user = json.decode(response.body);
        user['uid'] = user['uid']?.toString() ?? user['_id']?.toString() ?? '';
        return user;
      }
      return null;
    } catch (e) {
      print('Using mock data for getUserById');
      final user = _mockUsers.firstWhere((u) => u['uid'] == uid, orElse: () => {});
      return user.isNotEmpty ? user : null;
    }
  }

  Future<List<Map<String, dynamic>>> getUsersByIds(List<String> uids) async {
    if (uids.isEmpty) return [];
    try {
      final response = await _makeRequest('/users/batch', method: 'POST', body: {'uids': uids});
      if (response.statusCode == 200) {
        final users = List<Map<String, dynamic>>.from(json.decode(response.body));
        for (var u in users) {
          u['uid'] = u['uid']?.toString() ?? u['_id']?.toString() ?? '';
        }
        return users;
      }
      return [];
    } catch (e) {
      print('Using mock data for getUsersByIds');
      return _mockUsers.where((u) => uids.contains(u['uid'])).toList();
    }
  }

  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    try {
      final response = await _makeRequest('/users/role/$role');
      if (response.statusCode == 200) {
        final users = List<Map<String, dynamic>>.from(json.decode(response.body));
        for (var u in users) {
          u['uid'] = u['uid']?.toString() ?? u['_id']?.toString() ?? '';
        }
        return users;
      }
      return [];
    } catch (e) {
      print('Using mock data for getUsersByRole');
      return _mockUsers.where((u) => u['role'] == role).toList();
    }
  }

  Future<void> deleteUser(String uid) async {
    try {
      await _makeRequest('/users/$uid', method: 'DELETE');
    } catch (e) {
      print('Using mock data for deleteUser');
      _mockUsers.removeWhere((u) => u['uid'] == uid);
    }
  }

  Future<List<Map<String, dynamic>>> getUnassignedStudents() async {
    final students = await getUsersByRole('student');
    final rooms = await getAllRooms();

    final assignedIds = <String>{};
    for (var room in rooms) {
      assignedIds.addAll(room.occupantIds);
    }

    return students.where((s) => !assignedIds.contains(s['uid'])).toList();
  }

  // --- Rooms CRUD ---
  Future<void> insertRoom(RoomModel room) async {
    try {
      await _makeRequest('/rooms', method: 'POST', body: room.toMap());
      _refreshRooms();
    } catch (e) {
      print('Using mock data for insertRoom');
      _mockRooms.add({...room.toMap(), '_id': room.id});
      _refreshRooms();
    }
  }

  Future<List<RoomModel>> getAllRooms() async {
    try {
      final response = await _makeRequest('/rooms');
      if (response.statusCode == 200) {
        final rooms = List<Map<String, dynamic>>.from(json.decode(response.body));
        return rooms.map((e) {
          String id = e['id']?.toString() ?? e['_id']?.toString() ?? '';
          if (e['occupantIds'] == null) e['occupantIds'] = <String>[];
          return RoomModel.fromMap(e, id);
        }).toList();
      }
      return [];
    } catch (e) {
      print('Using mock data for getAllRooms');
      return _mockRooms.map((e) {
        if (e['occupantIds'] == null) e['occupantIds'] = <String>[];
        return RoomModel.fromMap(e, e['id']);
      }).toList();
    }
  }

  Future<void> updateRoom(RoomModel room) async {
    try {
      await _makeRequest('/rooms/${room.id}', method: 'PUT', body: room.toMap());
      _refreshRooms();
    } catch (e) {
      print('Using mock data for updateRoom');
      final index = _mockRooms.indexWhere((r) => r['id'] == room.id);
      if (index != -1) {
        _mockRooms[index] = {...room.toMap(), '_id': room.id};
      }
      _refreshRooms();
    }
  }


  Future<RoomModel?> getStudentRoom(String userId) async {
    try {
      final response = await _makeRequest('/rooms/student/$userId');
      if (response.statusCode == 200) {
        final roomMap = json.decode(response.body);
        String id = roomMap['id']?.toString() ?? roomMap['_id']?.toString() ?? '';
        return RoomModel.fromMap(roomMap, id);
      }
      return null;
    } catch (e) {
      print('Using mock data for getStudentRoom');
      for (var room in _mockRooms) {
        if (room['occupantIds']?.contains(userId) == true) {
          return RoomModel.fromMap(room, room['id']);
        }
      }
      return null;
    }
  }

  Future<int> updateRoomOccupants(String roomId, List<String> occupantIds) async {
    try {
      final response = await _makeRequest('/rooms/$roomId/occupants', method: 'PUT', body: {'occupantIds': occupantIds});
      if (response.statusCode == 200) {
        _refreshRooms();
      }
      return 1;
    } catch (e) {
      print('Using mock data for updateRoomOccupants');
      final index = _mockRooms.indexWhere((r) => r['id'] == roomId);
      if (index != -1) {
        _mockRooms[index]['occupantIds'] = occupantIds;
      }
      return 1;
    }
  }

  Future<void> deleteRoom(String id) async {
    try {
      await _makeRequest('/rooms/$id', method: 'DELETE');
      _refreshRooms();
    } catch (e) {
      print('Using mock data for deleteRoom');
      _mockRooms.removeWhere((r) => r['id'] == id);
      _refreshRooms();
    }
  }

  // --- Complaints CRUD ---
  Future<void> insertComplaint(ComplaintModel complaint) async {
    try {
      await _makeRequest('/complaints', method: 'POST', body: complaint.toMap());
      _refreshComplaints();
    } catch (e) {
      print('Mock data for insertComplaint - not implemented');
      _refreshComplaints();
    }
  }

  Future<List<ComplaintModel>> getAllComplaints() async {
    try {
      final response = await _makeRequest('/complaints');
      if (response.statusCode == 200) {
        final complaints = List<Map<String, dynamic>>.from(json.decode(response.body));
        final models = complaints.map((e) {
          String id = e['id']?.toString() ?? e['_id']?.toString() ?? '';
          return ComplaintModel.fromMap(e, id);
        }).toList();
        
        models.sort((a, b) {
          if (a.timestamp == null && b.timestamp == null) return 0;
          if (a.timestamp == null) return 1;
          if (b.timestamp == null) return -1;
          return b.timestamp!.compareTo(a.timestamp!);
        });
        return models;
      }
      return [];
    } catch (e) {
      print('Using mock data for getAllComplaints - returning empty list');
      return [];
    }
  }

  // Admin Stats
  Future<Map<String, int>> getAdminStats() async {
    try {
      final response = await _makeRequest('/admin/stats');
      if (response.statusCode == 200) {
        return Map<String, int>.from(json.decode(response.body));
      }
    } catch (e) {
      print('Using mock data for getAdminStats');
    }
    
    // Fallback to mock data
    final rooms = await getAllRooms();
    final complaints = await getAllComplaints();
    
    final pendingCount = complaints.where((c) => c.status == 'pending').length;

    return {
      'rooms': rooms.length,
      'pendingComplaints': pendingCount,
    };
  }

  Future<Map<String, dynamic>> getOverviewStats() async {
    try {
      final response = await _makeRequest('/admin/overview');
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
    } catch (e) {
      print('Using mock data for getOverviewStats');
    }
    
    // Fallback mock data
    final users = await getUsersByRole('student');
    final rooms = await getAllRooms();
    
    return {
      'totalStudents': users.length,
      'totalRooms': rooms.length,
      'occupiedRooms': 0,
      'availableRooms': rooms.length,
      'fullRooms': 0,
      'totalRevenue': 0.0,
      'monthRevenue': 0.0,
      'todayRevenue': 0.0,
      'presentToday': 0,
      'absentToday': 0,
    };
  }

  // --- Payment CRUD ---
  Future<void> insertPayment(PaymentModel payment) async {
    try {
      await _makeRequest('/payments', method: 'POST', body: payment.toMap());
    } catch (e) {
      print('Mock data for insertPayment - not implemented');
    }
  }

  Future<List<Map<String, dynamic>>> getAllPayments() async {
    try {
      final response = await _makeRequest('/payments');
      if (response.statusCode == 200) {
        final payments = List<Map<String, dynamic>>.from(json.decode(response.body));
        payments.sort((a, b) {
          if (a['date'] == null && b['date'] == null) return 0;
          if (a['date'] == null) return 1;
          if (b['date'] == null) return -1;
          return b['date'].toString().compareTo(a['date'].toString());
        });
        return payments;
      }
      return [];
    } catch (e) {
      print('Using mock data for getAllPayments - returning empty list');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getStudentPayments(String studentId) async {
    try {
      final response = await _makeRequest('/payments/student/$studentId');
      if (response.statusCode == 200) {
        final payments = List<Map<String, dynamic>>.from(json.decode(response.body));
        payments.sort((a, b) {
          if (a['date'] == null && b['date'] == null) return 0;
          if (a['date'] == null) return 1;
          if (b['date'] == null) return -1;
          return b['date'].toString().compareTo(a['date'].toString());
        });
        return payments;
      }
      return [];
    } catch (e) {
      print('Using mock data for getStudentPayments');
      return [];
    }
  }

  // --- Attendance CRUD ---
  Future<void> insertAttendance(Map<String, dynamic> attendance) async {
    try {
      await _makeRequest('/attendance', method: 'POST', body: attendance);
    } catch (e) {
      print('Mock data for insertAttendance - not implemented');
    }
  }

  Future<List<Map<String, dynamic>>> getAttendanceByDate(String date) async {
    try {
      final response = await _makeRequest('/attendance/date/$date');
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Using mock data for getAttendanceByDate - returning empty list');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAttendanceByUser(String userId, [int days = 30]) async {
    try {
      final response = await _makeRequest('/attendance/user/$userId?limit=$days');
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Mock getAttendanceByUser');
      return [];
    }
  }
  // --- Menu CRUD ---
  Future<List<MenuModel>> getWeeklyMenu() async {
    try {
      print('WebDatabaseHelper: Initializing menu...');
      await _makeRequest('/menu/init', method: 'POST');
      print('WebDatabaseHelper: Fetching menu...');
      final response = await _makeRequest('/menu');
      print('WebDatabaseHelper: GET /menu status ${response.statusCode}');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('WebDatabaseHelper: Received ${data.length} menu items');
        return data.map((e) => MenuModel.fromMap(e)).toList();
      } else {
        print('WebDatabaseHelper: GET /menu Error body: ${response.body}');
      }
      return [];
    } catch (e) {
      print('Error fetching menu: $e');
      return [];
    }
  }

  Future<List<MenuModel>> resetWeeklyMenu() async {
    try {
      print('WebDatabaseHelper: Resetting menu...');
      final response = await _makeRequest('/menu/reset', method: 'POST');
      print('WebDatabaseHelper: POST /menu/reset status ${response.statusCode}');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        print('WebDatabaseHelper: Received ${data.length} menu items after reset');
        return data.map((e) => MenuModel.fromMap(e)).toList();
      } else {
        print('WebDatabaseHelper: POST /menu/reset Error body: ${response.body}');
      }
      return [];
    } catch (e) {
      print('Error resetting menu: $e');
      return [];
    }
  }

  Future<void> updateMenuDay(MenuModel menu) async {
    try {
      await _makeRequest('/menu', method: 'POST', body: menu.toMap());
    } catch (e) {
      print('Error updating menu: $e');
    }
  }

  // --- Suggestions CRUD ---
  Future<List<SuggestionModel>> getAllSuggestions() async {
    try {
      final response = await _makeRequest('/suggestions');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((e) => SuggestionModel.fromMap(e)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching suggestions: $e');
      return [];
    }
  }

  Future<void> submitSuggestion(SuggestionModel suggestion) async {
    try {
      await _makeRequest('/suggestions', method: 'POST', body: suggestion.toMap());
    } catch (e) {
      print('Error submitting suggestion: $e');
    }
  }

  Future<void> deleteSuggestion(String id) async {
    try {
      await _makeRequest('/suggestions/$id', method: 'DELETE');
    } catch (e) {
      print('Error deleting suggestion: $e');
    }
  }
}
