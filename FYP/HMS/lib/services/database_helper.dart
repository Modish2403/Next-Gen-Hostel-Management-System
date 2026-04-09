import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:mongo_dart/mongo_dart.dart' show Db, where, modify, ObjectId;


import '../models/room_model.dart';
import '../models/complaint_model.dart';
import '../models/payment_model.dart';
import '../models/menu_model.dart';
import '../models/suggestion_model.dart';
import 'web_database_helper.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  final WebDatabaseHelper _webHelper = WebDatabaseHelper();

  // Stream Controllers for Reactive UI
  final _roomController = StreamController<List<RoomModel>>.broadcast();
  final _complaintController =
      StreamController<List<ComplaintModel>>.broadcast();

  Stream<List<RoomModel>> get roomsStream =>
      kIsWeb ? _webHelper.roomsStream : _roomController.stream;
  Stream<List<ComplaintModel>> get complaintsStream =>
      kIsWeb ? _webHelper.complaintsStream : _complaintController.stream;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Db get _db {
    if (kIsWeb) {
      throw Exception(
          'Direct MongoDB access not available on web platform. Use WebDatabaseHelper instead.');
    }
    // This will need to be implemented for non-web platforms
    throw Exception('MongoDB connection not implemented in this web fix');
  }

  // --- Helper to Notify Streams ---

  Future<void> _refreshRooms() async {
    final rooms = await getAllRooms();
    _roomController.add(rooms);
  }

  // Public method to trigger room refresh
  void loadRooms() {
    if (kIsWeb) {
      _webHelper.loadRooms();
    } else {
      _refreshRooms();
    }
  }

  Future<void> _refreshComplaints() async {
    final complaints = await getAllComplaints();
    _complaintController.add(complaints);
  }

  // --- Users CRUD ---
  Future<int> insertUser(Map<String, dynamic> user, String password) async {
    if (kIsWeb) {
      return await _webHelper.insertUser(user, password);
    }

    user['password'] = password;
    user['_id'] = user['uid']; // Make uid the primary key in mongo

    final userWithDefaults = Map<String, dynamic>.from(user);
    if (!userWithDefaults.containsKey('fatherName'))
      userWithDefaults['fatherName'] = null;
    if (!userWithDefaults.containsKey('motherName'))
      userWithDefaults['motherName'] = null;
    if (!userWithDefaults.containsKey('parentContact'))
      userWithDefaults['parentContact'] = null;
    if (!userWithDefaults.containsKey('state'))
      userWithDefaults['state'] = null;
    if (!userWithDefaults.containsKey('district'))
      userWithDefaults['district'] = null;
    if (!userWithDefaults.containsKey('address'))
      userWithDefaults['address'] = null;
    if (!userWithDefaults.containsKey('aadharNumber'))
      userWithDefaults['aadharNumber'] = null;
    if (!userWithDefaults.containsKey('bloodGroup'))
      userWithDefaults['bloodGroup'] = null;

    final coll = _db.collection('users');
    await coll.insert(userWithDefaults);
    return 1;
  }

  Future<int> updateUser(Map<String, dynamic> user) async {
    if (kIsWeb) {
      return await _webHelper.updateUser(user);
    }

    final coll = _db.collection('users');
    await coll.update(where.eq('_id', user['uid']), user, upsert: true);
    return 1;
  }

  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    if (kIsWeb) {
      return await _webHelper.getUser(email, password);
    }

    final coll = _db.collection('users');
    final user = await coll
        .findOne(where.eq('email', email).and(where.eq('password', password)));
    return user;
  }

  Future<Map<String, dynamic>?> getUserById(String uid) async {
    if (kIsWeb) {
      return await _webHelper.getUserById(uid);
    }

    final coll = _db.collection('users');
    final user = await coll.findOne(where.eq('_id', uid));
    if (user != null) {
      user['uid'] = user['_id'];
    }
    return user;
  }

  Future<List<Map<String, dynamic>>> getUsersByIds(List<String> uids) async {
    if (kIsWeb) {
      return await _webHelper.getUsersByIds(uids);
    }

    if (uids.isEmpty) return [];
    final coll = _db.collection('users');
    final users = await coll.find(where.oneFrom('_id', uids)).toList();
    for (var u in users) {
      u['uid'] = u['_id'];
    }
    return users;
  }

  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    if (kIsWeb) {
      return await _webHelper.getUsersByRole(role);
    }

    final coll = _db.collection('users');
    final users = await coll.find(where.eq('role', role)).toList();
    for (var u in users) {
      u['uid'] = u['_id'];
    }
    return users;
  }

  Future<void> deleteUser(String uid) async {
    if (kIsWeb) {
      await _webHelper.deleteUser(uid);
      return;
    }

    final rooms = await getAllRooms();
    for (var room in rooms) {
      if (room.occupantIds.contains(uid)) {
        final newOccupants = List<String>.from(room.occupantIds)..remove(uid);
        await updateRoomOccupants(room.id, newOccupants);
      }
    }
    final coll = _db.collection('users');
    await coll.remove(where.eq('_id', uid));
  }

  Future<List<Map<String, dynamic>>> getUnassignedStudents() async {
    if (kIsWeb) {
      return await _webHelper.getUnassignedStudents();
    }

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
    if (kIsWeb) {
      await _webHelper.insertRoom(room);
      return;
    }
    final coll = _db.collection('rooms');
    final map = room.toMap();
    map['_id'] = room.id;
    await coll.insertOne(map);
    _refreshRooms();
  }

  Future<List<RoomModel>> getAllRooms() async {
    if (kIsWeb) {
      return await _webHelper.getAllRooms();
    }
    final coll = _db.collection('rooms');
    final rooms = await coll.find().toList();
    return rooms.map((e) {
      String id = e['_id'].toString();
      if (e['_id'] is ObjectId) {
        id = (e['_id'] as ObjectId).oid;
      }
      if (e['occupantIds'] == null) e['occupantIds'] = <String>[];
      return RoomModel.fromMap(e, id);
    }).toList();
  }

  Future<void> updateRoom(RoomModel room) async {
    if (kIsWeb) {
      await _webHelper.updateRoom(room);
      return;
    }
    final coll = _db.collection('rooms');
    final map = room.toMap();
    map['_id'] = room.id;
    await coll.update(where.eq('_id', room.id), map, upsert: true);
    _refreshRooms();
  }

  Future<List<RoomModel>> getRooms() async {
    if (kIsWeb) {
      return await _webHelper.getAllRooms();
    }
    return getAllRooms();
  }

  Future<RoomModel?> getStudentRoom(String userId) async {
    if (kIsWeb) {
      return await _webHelper.getStudentRoom(userId);
    }
    final coll = _db.collection('rooms');
    // Find a room where occupantIds contains userId
    final roomMap = await coll.findOne(where.eq('occupantIds', userId));
    if (roomMap != null) {
      String id = roomMap['_id'].toString();
      if (roomMap['_id'] is ObjectId) id = (roomMap['_id'] as ObjectId).oid;
      return RoomModel.fromMap(roomMap, id);
    }
    return null;
  }

  Future<int> updateRoomOccupants(
      String roomId, List<String> occupantIds) async {
    if (kIsWeb) {
      return await _webHelper.updateRoomOccupants(roomId, occupantIds);
    }
    final coll = _db.collection('rooms');
    await coll.update(
        where.eq('_id', roomId), modify.set('occupantIds', occupantIds));

    final roomMap = await coll.findOne(where.eq('_id', roomId));
    _refreshRooms();
    return 1;
  }

  Future<void> deleteRoom(String id) async {
    if (kIsWeb) {
      await _webHelper.deleteRoom(id);
      return;
    }
    final coll = _db.collection('rooms');
    final roomMap = await coll.findOne(where.eq('_id', id));
    await coll.remove(where.eq('_id', id));
    _refreshRooms();
  }

  // --- Complaints CRUD ---
  Future<void> insertComplaint(ComplaintModel complaint) async {
    if (kIsWeb) {
      await _webHelper.insertComplaint(complaint);
      return;
    }
    final coll = _db.collection('complaints');
    final map = complaint.toMap();
    map['_id'] = complaint.id;
    await coll.insertOne(map);
    _refreshComplaints();
  }

  Future<List<ComplaintModel>> getAllComplaints() async {
    if (kIsWeb) {
      return await _webHelper.getAllComplaints();
    }
    final coll = _db.collection('complaints');
    final complaints = await coll.find().toList();

    final models = complaints.map((e) {
      String id = e['_id'].toString();
      if (e['_id'] is ObjectId) id = (e['_id'] as ObjectId).oid;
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

  // Admin Stats
  Future<Map<String, int>> getAdminStats() async {
    if (kIsWeb) {
      return await _webHelper.getAdminStats();
    }
    final rooms = await getAllRooms();
    final complaints = await getAllComplaints();

    final pendingCount = complaints.where((c) => c.status == 'pending').length;

    return {
      'rooms': rooms.length,
      'pendingComplaints': pendingCount,
    };
  }

  // Admin Dashboard Detailed Stats
  Future<Map<String, dynamic>> getOverviewStats() async {
    if (kIsWeb) {
      return await _webHelper.getOverviewStats();
    }
    final usersColl = _db.collection('users');
    final students = await usersColl.count(where.eq('role', 'student'));

    final rooms = await getAllRooms();
    int occupied = 0;
    int full = 0;
    int available = 0;

    for (var r in rooms) {
      int count = r.occupantIds.length;
      if (count > 0) occupied++;
      if (count >= r.capacity) {
        full++;
      } else {
        available++;
      }
    }

    final payments = await getAllPayments();
    double totalRevenue = 0;
    double monthRevenue = 0;
    double todayRevenue = 0;

    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1);
    final todayStr = now.toIso8601String().split('T')[0];

    for (var p in payments) {
      final amt = (p['amount'] as num?)?.toDouble() ?? 0.0;
      totalRevenue += amt;

      if (p['date'] != null) {
        final d = DateTime.tryParse(p['date'].toString());
        if (d != null) {
          if (d.isAfter(startOfMonth) || d.isAtSameMomentAs(startOfMonth)) {
            monthRevenue += amt;
          }
          if (p['date'].toString().startsWith(todayStr)) {
            todayRevenue += amt;
          }
        }
      }
    }

    final todayAttendance = await getAttendanceByDate(todayStr);
    int present = 0;
    int absent = 0;
    for (var a in todayAttendance) {
      if (a['status'] == 'present') present++;
      if (a['status'] == 'absent') absent++;
    }

    return {
      'totalStudents': students,
      'totalRooms': rooms.length,
      'occupiedRooms': occupied,
      'availableRooms': available,
      'fullRooms': full,
      'totalRevenue': totalRevenue,
      'monthRevenue': monthRevenue,
      'todayRevenue': todayRevenue,
      'presentToday': present,
      'absentToday': absent,
    };
  }

  // --- Payment CRUD ---
  Future<void> insertPayment(PaymentModel payment) async {
    if (kIsWeb) {
      await _webHelper.insertPayment(payment);
      return;
    }
    final coll = _db.collection('payments');
    final map = payment.toMap();
    map['_id'] = payment.id;
    await coll.insertOne(map);
  }

  Future<List<Map<String, dynamic>>> getAllPayments() async {
    if (kIsWeb) {
      return await _webHelper.getAllPayments();
    }
    final coll = _db.collection('payments');
    final payments = await coll.find().toList();

    payments.sort((a, b) {
      if (a['date'] == null && b['date'] == null) return 0;
      if (a['date'] == null) return 1;
      if (b['date'] == null) return -1;
      return b['date'].toString().compareTo(a['date'].toString());
    });
    return payments;
  }

  Future<List<Map<String, dynamic>>> getStudentPayments(String studentId) async {
    if (kIsWeb) {
      return await _webHelper.getStudentPayments(studentId);
    }
    final coll = _db.collection('payments');
    final payments = await coll.find(where.eq('studentId', studentId)).toList();
    
    payments.sort((a, b) {
      if (a['date'] == null && b['date'] == null) return 0;
      if (a['date'] == null) return 1;
      if (b['date'] == null) return -1;
      return b['date'].toString().compareTo(a['date'].toString());
    });
    return payments;
  }

  // ... Attendance CRUD ...
  Future<void> insertAttendance(Map<String, dynamic> attendance) async {
    if (kIsWeb) {
      await _webHelper.insertAttendance(attendance);
      return;
    }
    final coll = _db.collection('attendance');
    attendance['_id'] = attendance['id'];
    await coll.insertOne(attendance);
  }

  Future<List<Map<String, dynamic>>> getAttendanceByDate(String date) async {
    if (kIsWeb) {
      return await _webHelper.getAttendanceByDate(date);
    }
    final coll = _db.collection('attendance');
    // Uses regex to find entries starting with the date
    final list = await coll.find(where.match('date', '^$date')).toList();
    return list;
  }

  Future<List<Map<String, dynamic>>> getAttendanceByUser(String userId, [int days = 30]) async {
    if (kIsWeb) {
      return await _webHelper.getAttendanceByUser(userId, days);
    }
    final coll = _db.collection('attendance');
    final list = await coll.find(where.eq('userId', userId).sortBy('date', descending: true).limit(days)).toList();
    return list;
  }

  // Add loadComplaints if needed, or ensure delegation
  void loadComplaints() {
    if (kIsWeb) {
      _webHelper.loadComplaints();
    } else {
      _refreshComplaints();
    }
  }

  // --- Menu CRUD ---
  Future<List<MenuModel>> getWeeklyMenu() async {
    if (kIsWeb) {
      return await _webHelper.getWeeklyMenu();
    }
    // Mobile/Mongo implementation could go here
    return [];
  }

  Future<List<MenuModel>> resetWeeklyMenu() async {
    if (kIsWeb) {
      return await _webHelper.resetWeeklyMenu();
    }
    return [];
  }

  Future<void> updateMenuDay(MenuModel menu) async {
    if (kIsWeb) {
      await _webHelper.updateMenuDay(menu);
    }
  }

  // --- Suggestions CRUD ---
  Future<List<SuggestionModel>> getAllSuggestions() async {
    if (kIsWeb) {
      return await _webHelper.getAllSuggestions();
    }
    return [];
  }

  Future<void> submitSuggestion(SuggestionModel suggestion) async {
    if (kIsWeb) {
      await _webHelper.submitSuggestion(suggestion);
    }
  }

  Future<void> deleteSuggestion(String id) async {
    if (kIsWeb) {
      await _webHelper.deleteSuggestion(id);
    }
  }
}
