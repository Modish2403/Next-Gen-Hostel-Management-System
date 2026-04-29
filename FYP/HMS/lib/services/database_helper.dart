import 'dart:async';

import '../models/room_model.dart';
import '../models/complaint_model.dart';
import '../models/payment_model.dart';
import '../models/menu_model.dart';
import '../models/suggestion_model.dart';
import '../models/room_request_model.dart';
import 'web_database_helper.dart';

/// DatabaseHelper now delegates ALL operations to WebDatabaseHelper,
/// which talks to the Node.js backend API. This works on all platforms
/// (Web, Android, iOS, Desktop).
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  final WebDatabaseHelper _apiHelper = WebDatabaseHelper();

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  // --- Streams for Reactive UI ---
  Stream<List<RoomModel>> get roomsStream => _apiHelper.roomsStream;
  Stream<List<ComplaintModel>> get complaintsStream =>
      _apiHelper.complaintsStream;

  void loadRooms() => _apiHelper.loadRooms();
  void loadComplaints() => _apiHelper.loadComplaints();

  // --- Users CRUD ---
  Future<Map<String, dynamic>> insertUser(Map<String, dynamic> user, String password) async {
    return await _apiHelper.insertUser(user, password);
  }

  Future<Map<String, dynamic>> updateUser(Map<String, dynamic> user) async {
    return await _apiHelper.updateUser(user);
  }

  Future<Map<String, dynamic>?> getUser(String email, String password) async {
    return await _apiHelper.getUser(email, password);
  }

  Future<Map<String, dynamic>?> getUserById(String uid) async {
    return await _apiHelper.getUserById(uid);
  }

  Future<List<Map<String, dynamic>>> getUsersByIds(List<String> uids) async {
    return await _apiHelper.getUsersByIds(uids);
  }

  Future<List<Map<String, dynamic>>> getUsersByRole(String role) async {
    return await _apiHelper.getUsersByRole(role);
  }

  Future<void> deleteUser(String uid) async {
    await _apiHelper.deleteUser(uid);
  }

  Future<void> resetSystemData() => _apiHelper.resetSystemData();

  Future<List<Map<String, dynamic>>> getOldStudentRecords() async {
    return await _apiHelper.getOldStudentRecords();
  }

  Future<List<Map<String, dynamic>>> getUnassignedStudents() async {
    return await _apiHelper.getUnassignedStudents();
  }

  // --- Rooms CRUD ---
  Future<void> insertRoom(RoomModel room) async {
    await _apiHelper.insertRoom(room);
  }

  Future<List<RoomModel>> getAllRooms() async {
    return await _apiHelper.getAllRooms();
  }

  Future<List<RoomModel>> getRooms() async {
    return await _apiHelper.getAllRooms();
  }

  Future<void> updateRoom(RoomModel room) async {
    await _apiHelper.updateRoom(room);
  }

  Future<RoomModel?> getStudentRoom(String userId) async {
    return await _apiHelper.getStudentRoom(userId);
  }

  Future<int> updateRoomOccupants(
      String roomId, List<String> occupantIds) async {
    return await _apiHelper.updateRoomOccupants(roomId, occupantIds);
  }

  Future<void> deleteRoom(String id) async {
    await _apiHelper.deleteRoom(id);
  }

  // --- Complaints CRUD ---
  Future<void> insertComplaint(ComplaintModel complaint) async {
    await _apiHelper.insertComplaint(complaint);
  }

  Future<List<ComplaintModel>> getAllComplaints() async {
    return await _apiHelper.getAllComplaints();
  }

  Future<void> updateComplaintStatus(String complaintId, String status) async {
    await _apiHelper.updateComplaintStatus(complaintId, status);
  }

  // --- Admin Stats ---
  Future<Map<String, int>> getAdminStats() async {
    return await _apiHelper.getAdminStats();
  }

  Future<Map<String, dynamic>> getOverviewStats() async {
    return await _apiHelper.getOverviewStats();
  }

  // --- Payment CRUD ---
  Future<void> insertPayment(PaymentModel payment) async {
    await _apiHelper.insertPayment(payment);
  }

  Future<List<Map<String, dynamic>>> getAllPayments() async {
    return await _apiHelper.getAllPayments();
  }

  Future<void> updatePaymentStatus(String paymentId, String status) async {
    await _apiHelper.updatePaymentStatus(paymentId, status);
  }

  Future<List<Map<String, dynamic>>> getStudentPayments(
      String studentId) async {
    return await _apiHelper.getStudentPayments(studentId);
  }

  // --- Attendance CRUD ---
  Future<void> insertAttendance(Map<String, dynamic> attendance) async {
    await _apiHelper.insertAttendance(attendance);
  }

  Future<List<Map<String, dynamic>>> getAttendanceByDate(String date) async {
    return await _apiHelper.getAttendanceByDate(date);
  }

  Future<List<Map<String, dynamic>>> getAttendanceByUser(String userId,
      [int days = 30]) async {
    return await _apiHelper.getAttendanceByUser(userId, days);
  }

  // --- Menu CRUD ---
  Future<List<MenuModel>> getWeeklyMenu() async {
    return await _apiHelper.getWeeklyMenu();
  }

  Future<List<MenuModel>> resetWeeklyMenu() async {
    return await _apiHelper.resetWeeklyMenu();
  }

  Future<void> updateMenuDay(MenuModel menu) async {
    await _apiHelper.updateMenuDay(menu);
  }

  // --- Suggestions CRUD ---
  Future<List<SuggestionModel>> getAllSuggestions() async {
    return await _apiHelper.getAllSuggestions();
  }

  Future<void> submitSuggestion(SuggestionModel suggestion) async {
    await _apiHelper.submitSuggestion(suggestion);
  }

  Future<void> deleteSuggestion(String id) async {
    await _apiHelper.deleteSuggestion(id);
  }

  // --- Room Requests CRUD ---
  Future<List<RoomRequestModel>> getPendingRoomRequests() async {
    return await _apiHelper.getPendingRoomRequests();
  }

  Future<RoomRequestModel?> getStudentPendingRequest(String studentId) async {
    return await _apiHelper.getStudentPendingRequest(studentId);
  }

  Future<void> submitRoomRequest(RoomRequestModel request) async {
    await _apiHelper.submitRoomRequest(request);
  }

  Future<void> updateRoomRequestStatus(String requestId, String status) async {
    await _apiHelper.updateRoomRequestStatus(requestId, status);
  }
}
