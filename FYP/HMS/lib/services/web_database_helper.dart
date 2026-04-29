import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';


import '../models/room_model.dart';
import '../models/complaint_model.dart';
import '../models/payment_model.dart';
import '../models/menu_model.dart';
import '../models/suggestion_model.dart';
import '../models/room_request_model.dart';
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

  // --- API Request Helper ---

  Future<void> resetSystemData() async {
    try {
      await _makeRequest('/maintenance/clear-data', method: 'POST');
    } catch (e) {
      print('resetSystemData failed: $e');
    }
  }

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
  Future<Map<String, dynamic>> insertUser(Map<String, dynamic> user, String password) async {
    try {
      final response = await _makeRequest('/users', method: 'POST', body: {...user, 'password': password});
      final decoded = json.decode(response.body);
      if (response.statusCode == 201) {
        return {'success': true, 'message': 'User created successfully', 'user': decoded};
      } else {
        return {'success': false, 'message': decoded['error'] ?? 'Failed to create user'};
      }
    } catch (e) {
      print('insertUser failed: $e');
      return {'success': false, 'message': 'API connection error'};
    }
  }

  Future<Map<String, dynamic>> updateUser(Map<String, dynamic> user) async {
    try {
      final response = await _makeRequest('/users/${user['uid']}', method: 'PUT', body: user);
      final decoded = json.decode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'message': 'User updated successfully', 'user': decoded};
      } else {
        return {'success': false, 'message': decoded['error'] ?? 'Failed to update user'};
      }
    } catch (e) {
      print('updateUser failed: $e');
      return {'success': false, 'message': 'API connection error'};
    }
  }

  Future<Map<String, dynamic>?> getUser(String identifier, String password) async {
    try {
      final response = await _makeRequest('/users/login', method: 'POST', body: {'identifier': identifier, 'password': password});
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return null;
    } catch (e) {
      print('getUser failed: $e');
      return null;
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
      print('getUserById failed: $e');
      return null;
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
      print('getUsersByIds failed: $e');
      return [];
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
      print('getUsersByRole failed: $e');
      return [];
    }
  }

  Future<void> deleteUser(String uid) async {
    try {
      await _makeRequest('/users/$uid', method: 'DELETE');
    } catch (e) {
      print('deleteUser failed: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getOldStudentRecords() async {
    try {
      final response = await _makeRequest('/users/old-records/list');
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(json.decode(response.body));
      }
      return [];
    } catch (e) {
      print('Using mock data for getOldStudentRecords');
      return [];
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
      print('insertRoom failed: $e');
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
      print('getAllRooms failed: $e');
      return [];
    }
  }

  Future<void> updateRoom(RoomModel room) async {
    try {
      await _makeRequest('/rooms/${room.id}', method: 'PUT', body: room.toMap());
      _refreshRooms();
    } catch (e) {
      print('updateRoom failed: $e');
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
      print('getStudentRoom failed: $e');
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
      print('updateRoomOccupants failed: $e');
      return 0;
    }
  }

  Future<void> deleteRoom(String id) async {
    try {
      await _makeRequest('/rooms/$id', method: 'DELETE');
      _refreshRooms();
    } catch (e) {
      print('deleteRoom failed: $e');
    }
  }

  // --- Complaints CRUD ---
  Future<void> insertComplaint(ComplaintModel complaint) async {
    try {
      await _makeRequest('/complaints', method: 'POST', body: complaint.toMap());
      _refreshComplaints();
    } catch (e) {
      print('insertComplaint failed: $e');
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
      print('getAllComplaints failed: $e');
      return [];
    }
  }

  Future<void> updateComplaintStatus(String complaintId, String status) async {
    try {
      await _makeRequest('/complaints/$complaintId', method: 'PUT', body: {'status': status});
      _refreshComplaints();
    } catch (e) {
      print('Error updating complaint status: $e');
      rethrow;
    }
  }

  // Admin Stats
  Future<Map<String, int>> getAdminStats() async {
    try {
      final response = await _makeRequest('/admin/stats');
      if (response.statusCode == 200) {
        return Map<String, int>.from(json.decode(response.body));
      }
      return {'rooms': 0, 'pendingComplaints': 0};
    } catch (e) {
      print('getAdminStats failed: $e');
      return {'rooms': 0, 'pendingComplaints': 0};
    }
  }

  Future<Map<String, dynamic>> getOverviewStats() async {
    try {
      final response = await _makeRequest('/admin/overview');
      if (response.statusCode == 200) {
        return json.decode(response.body);
      }
      return {
        'totalStudents': 0,
        'totalRooms': 0,
        'occupiedRooms': 0,
        'availableRooms': 0,
        'fullRooms': 0,
        'totalRevenue': 0.0,
        'monthRevenue': 0.0,
        'todayRevenue': 0.0,
        'presentToday': 0,
        'absentToday': 0,
      };
    } catch (e) {
      print('getOverviewStats failed: $e');
      return {
        'totalStudents': 0,
        'totalRooms': 0,
        'occupiedRooms': 0,
        'availableRooms': 0,
        'fullRooms': 0,
        'totalRevenue': 0.0,
        'monthRevenue': 0.0,
        'todayRevenue': 0.0,
        'presentToday': 0,
        'absentToday': 0,
      };
    }
  }

  // --- Payment CRUD ---
  Future<void> insertPayment(PaymentModel payment) async {
    try {
      await _makeRequest('/payments', method: 'POST', body: payment.toMap());
    } catch (e) {
      print('insertPayment failed: $e');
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
      print('getAllPayments failed: $e');
      return [];
    }
  }

  Future<void> updatePaymentStatus(String paymentId, String status) async {
    try {
      await _makeRequest('/payments/$paymentId', method: 'PUT', body: {'status': status});
    } catch (e) {
      print('updatePaymentStatus failed: $e');
      rethrow;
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
      print('getStudentPayments failed: $e');
      return [];
    }
  }

  // --- Attendance CRUD ---
  Future<void> insertAttendance(Map<String, dynamic> attendance) async {
    try {
      await _makeRequest('/attendance', method: 'POST', body: attendance);
    } catch (e) {
      print('insertAttendance failed: $e');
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
      print('getAttendanceByDate failed: $e');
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
      print('getAttendanceByUser failed: $e');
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

  // --- Room Requests CRUD ---
  Future<List<RoomRequestModel>> getPendingRoomRequests() async {
    try {
      final response = await _makeRequest('/room-requests/status/pending');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((e) => RoomRequestModel.fromMap(e)).toList();
      }
      return [];
    } catch (e) {
      print('Error fetching pending room requests: $e');
      return [];
    }
  }

  Future<RoomRequestModel?> getStudentPendingRequest(String studentId) async {
    try {
      final response = await _makeRequest('/room-requests/student/$studentId');
      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        final pending = data.where((req) => req['status'] == 'pending');
        if (pending.isNotEmpty) {
          return RoomRequestModel.fromMap(pending.first);
        }
      }
      return null;
    } catch (e) {
      print('Error fetching student request: $e');
      return null;
    }
  }

  Future<void> submitRoomRequest(RoomRequestModel request) async {
    try {
      await _makeRequest('/room-requests', method: 'POST', body: request.toMap());
    } catch (e) {
      print('Error submitting room request: $e');
      throw e;
    }
  }

  Future<void> updateRoomRequestStatus(String requestId, String status) async {
    try {
      await _makeRequest('/room-requests/$requestId/status', method: 'PUT', body: {'status': status});
    } catch (e) {
      print('Error updating room request status: $e');
      throw e;
    }
  }
}
