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
    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        title: const Text('Payment History',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _payments.isEmpty
              ? const Center(
                  child: Text("No payments found.",
                      style: TextStyle(color: Colors.white54)))
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: _payments.length,
                  separatorBuilder: (ctx, i) => const Divider(color: Colors.white10),
                  itemBuilder: (context, index) {
                    final payment = _payments[index];
                    final id = payment['id'].toString().substring(0, 8);
                    final date = DateTime.tryParse(payment['date'] ?? '');
                    final dateStr = date != null
                        ? DateFormat.yMMMd().format(date)
                        : 'Unknown Date';
                    final amount = (payment['amount'] as num).toDouble();
                    final method = payment['method'] ?? 'Cash';
                    final status = payment['status'] ?? 'completed';

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: Colors.blueAccent.withOpacity(0.15),
                        child: const Icon(Icons.receipt_long,
                            color: Colors.blueAccent),
                      ),
                      title: Text("\u20B9${amount.toStringAsFixed(0)}",
                          style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                              color: Colors.greenAccent)),
                      subtitle: Text("ID: $id \u2022 $dateStr \u2022 $method",
                          style: const TextStyle(color: Colors.white54)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: status == 'completed' 
                            ? Colors.greenAccent.withOpacity(0.15) 
                            : Colors.orangeAccent.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: status == 'completed' 
                              ? Colors.greenAccent.withOpacity(0.3) 
                              : Colors.orangeAccent.withOpacity(0.3),
                          ),
                        ),
                        child: Text(status.toUpperCase(),
                            style: TextStyle(
                                color: status == 'completed' ? Colors.greenAccent : Colors.orangeAccent,
                                fontSize: 10,
                                fontWeight: FontWeight.bold)),
                      ),
                    );
                  },
                ),
    );
  }
}
