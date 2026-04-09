class MenuModel {
  final String day;
  final String breakfast;
  final String lunch;
  final String snacks;
  final String dinner;
  final DateTime? updatedAt;

  MenuModel({
    required this.day,
    this.breakfast = '',
    this.lunch = '',
    this.snacks = '',
    this.dinner = '',
    this.updatedAt,
  });

  factory MenuModel.fromMap(Map<String, dynamic> map) {
    return MenuModel(
      day: map['day'] ?? '',
      breakfast: map['breakfast'] ?? '',
      lunch: map['lunch'] ?? '',
      snacks: map['snacks'] ?? '',
      dinner: map['dinner'] ?? '',
      updatedAt: map['updatedAt'] != null ? DateTime.parse(map['updatedAt']) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'day': day,
      'breakfast': breakfast,
      'lunch': lunch,
      'snacks': snacks,
      'dinner': dinner,
    };
  }
}
