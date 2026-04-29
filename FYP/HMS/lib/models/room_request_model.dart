class RoomRequestModel {
  final String id;
  final String studentId;
  final String currentRoomId;
  final String requestedRoomId;
  final String status;
  final DateTime timestamp;

  RoomRequestModel({
    required this.id,
    required this.studentId,
    required this.currentRoomId,
    required this.requestedRoomId,
    required this.status,
    required this.timestamp,
  });

  factory RoomRequestModel.fromMap(Map<String, dynamic> data) {
    return RoomRequestModel(
      id: data['id']?.toString() ?? data['_id']?.toString() ?? '',
      studentId: data['studentId'] ?? '',
      currentRoomId: data['currentRoomId'] ?? '',
      requestedRoomId: data['requestedRoomId'] ?? '',
      status: data['status'] ?? 'pending',
      timestamp: data['timestamp'] != null
          ? DateTime.tryParse(data['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'studentId': studentId,
      'currentRoomId': currentRoomId,
      'requestedRoomId': requestedRoomId,
      'status': status,
      'timestamp': timestamp.toIso8601String(),
    };
  }
}
