class SuggestionModel {
  final String? id;
  final String studentId;
  final String studentName;
  final String suggestion;
  final DateTime? date;

  SuggestionModel({
    this.id,
    required this.studentId,
    required this.studentName,
    required this.suggestion,
    this.date,
  });

  factory SuggestionModel.fromMap(Map<String, dynamic> map) {
    return SuggestionModel(
      id: map['_id']?.toString() ?? '',
      studentId: map['studentId'] ?? '',
      studentName: map['studentName'] ?? '',
      suggestion: map['suggestion'] ?? '',
      date: map['date'] != null ? DateTime.parse(map['date']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'studentId': studentId,
      'studentName': studentName,
      'suggestion': suggestion,
    };
  }
}
