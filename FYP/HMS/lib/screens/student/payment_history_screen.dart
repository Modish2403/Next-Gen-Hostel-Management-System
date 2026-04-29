import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../services/database_helper.dart';
import '../../services/auth_service.dart';

class PaymentHistoryScreen extends StatefulWidget {
  const PaymentHistoryScreen({super.key});

  @override
  State<PaymentHistoryScreen> createState() => _PaymentHistoryScreenState();
}

class _PaymentHistoryScreenState extends State<PaymentHistoryScreen> {
  final _dbHelper = DatabaseHelper();
  final _authService = AuthService();
  List<Map<String, dynamic>> _payments = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  void _loadPayments() async {
    final user = _authService.currentUser;
    if (user != null) {
      final payments = await _dbHelper.getStudentPayments(user.uid);
      if (mounted) {
        setState(() {
          _payments = payments;
          _isLoading = false;
        });
      }
    } else {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Calculate totals
    double totalPaid = 0;
    for (var p in _payments) {
      totalPaid += (p['amount'] as num).toDouble();
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        title: const Text('Payment History',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadPayments();
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _payments.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 64, color: Colors.white24),
                      SizedBox(height: 16),
                      Text("No payments found.",
                          style: TextStyle(color: Colors.white54, fontSize: 16)),
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Summary Card
                    Container(
                      margin: const EdgeInsets.all(16),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6C63FF), Color(0xFF3F3D9E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Payments',
                                  style: TextStyle(color: Colors.white70, fontSize: 13)),
                              Text('${_payments.length} transactions',
                                  style: const TextStyle(color: Colors.white54, fontSize: 11)),
                            ],
                          ),
                          Text('₹${totalPaid.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                    // Payment List
                    Expanded(
                      child: ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: _payments.length,
                        separatorBuilder: (ctx, i) =>
                            const Divider(color: Colors.white10),
                        itemBuilder: (context, index) {
                          final payment = _payments[index];
                          final id = payment['id'].toString().length > 8
                              ? payment['id'].toString().substring(0, 8)
                              : payment['id'].toString();
                          final date =
                              DateTime.tryParse(payment['date'] ?? '');
                          final dateStr = date != null
                              ? DateFormat.yMMMd().add_jm().format(date)
                              : 'Unknown Date';
                          final amount =
                              (payment['amount'] as num).toDouble();
                          final method = payment['method'] ?? payment['paymentMethod'] ?? 'Cash';
                          final status = payment['status'] ?? 'completed';
                          final txnId = payment['transactionId'] ?? '';

                          return ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            leading: CircleAvatar(
                              backgroundColor:
                                  Colors.blueAccent.withOpacity(0.15),
                              child: const Icon(Icons.receipt_long,
                                  color: Colors.blueAccent),
                            ),
                            title: Text("₹${amount.toStringAsFixed(0)}",
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: Colors.greenAccent)),
                            subtitle: Text("$dateStr • $method",
                                style: const TextStyle(
                                    color: Colors.white54, fontSize: 12)),
                            trailing: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: status == 'completed' || status == 'paid'
                                    ? Colors.greenAccent.withOpacity(0.15)
                                    : Colors.orangeAccent.withOpacity(0.15),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: status == 'completed' || status == 'paid'
                                      ? Colors.greenAccent.withOpacity(0.3)
                                      : Colors.orangeAccent.withOpacity(0.3),
                                ),
                              ),
                              child: Text(status.toUpperCase(),
                                  style: TextStyle(
                                      color: status == 'completed' || status == 'paid'
                                          ? Colors.greenAccent
                                          : Colors.orangeAccent,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold)),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                    16, 0, 16, 12),
                                child: Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF121420),
                                    borderRadius: BorderRadius.circular(10),
                                    border:
                                        Border.all(color: Colors.white10),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      _buildDetailRow(
                                          'Payment ID', id),
                                      _buildDetailRow(
                                          'Amount',
                                          '₹${amount.toStringAsFixed(2)}'),
                                      _buildDetailRow('Method', method),
                                      _buildDetailRow(
                                          'Status', status.toUpperCase()),
                                      _buildDetailRow('Date', dateStr),
                                      if (payment['category'] != null)
                                        _buildDetailRow(
                                            'Category', payment['category']),
                                      if (txnId.isNotEmpty)
                                        _buildDetailRow(
                                            'Transaction ID', txnId),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label,
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ),
          Expanded(
            child: Text(value,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ),
        ],
      ),
    );
  }
}
