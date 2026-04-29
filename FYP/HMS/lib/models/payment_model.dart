class PaymentModel {
  final String id;
  final String studentId;
  final double amount;
  final String status; // 'pending', 'approved', 'rejected'
  final DateTime date;
  final String method; // 'UPI', 'Bank Transfer'
  final String? transactionId;
  final String? category; // 'Room Rent', 'Food Fee', 'Maintenance Fee', etc.

  PaymentModel({
    required this.id,
    required this.studentId,
    required this.amount,
    required this.status,
    required this.date,
    required this.method,
    this.transactionId,
    this.category,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'studentId': studentId,
      'amount': amount,
      'status': status,
      'date': date.toIso8601String(),
      'method': method,
      'transactionId': transactionId,
      'category': category,
    };
  }

  factory PaymentModel.fromMap(Map<String, dynamic> map, String? id) {
    return PaymentModel(
      id: id ?? map['id'],
      studentId: map['studentId'],
      amount: (map['amount'] as num).toDouble(),
      status: map['status'],
      date: DateTime.parse(map['date']),
      method: map['method'],
      transactionId: map['transactionId'],
      category: map['category'],
    );
  }
}
