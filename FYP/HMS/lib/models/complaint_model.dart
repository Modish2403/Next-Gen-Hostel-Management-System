class ComplaintModel {
  final String id;
  final String userId;
  final String title;
  final String description;
  final String status; // 'pending', 'resolved'
  final DateTime? timestamp;

  ComplaintModel({
    required this.id,
    required this.userId,
    required this.title,
    required this.description,
    required this.status,
    this.timestamp,
  });

  factory ComplaintModel.fromMap(Map<String, dynamic> data, String id) {
    return ComplaintModel(
      id: id,
      userId: data['userId'] ?? data['studentId'] ?? '',
      title: data['title'] ?? data['subject'] ?? '',
      description: data['description'] ?? '',
      status: data['status'] ?? 'pending',
      timestamp: data['timestamp'] != null
          ? DateTime.tryParse(data['timestamp'].toString())
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'studentId': userId, // Send both for backend compatibility
      'title': title,
      'subject': title, // Send both for backend compatibility
      'description': description,
      'status': status,
      'timestamp': timestamp?.toIso8601String(),
    };
  }
}
