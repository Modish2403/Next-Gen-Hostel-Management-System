import 'package:flutter/material.dart';
import '../../services/database_helper.dart';
import 'package:uuid/uuid.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:intl/intl.dart';

import '../../models/payment_model.dart';

class PaymentManagement extends StatefulWidget {
  const PaymentManagement({super.key});

  @override
  State<PaymentManagement> createState() => _PaymentManagementState();
}

class _PaymentManagementState extends State<PaymentManagement>
    with SingleTickerProviderStateMixin {
  final _dbHelper = DatabaseHelper();
  late TabController _tabController;

  // Data State
  List<Map<String, dynamic>> _allStudents = [];
  List<Map<String, dynamic>> _filteredStudents = [];
  // History State
  List<Map<String, dynamic>> _allPayments = [];
  List<Map<String, dynamic>> _filteredPayments = [];

  Map<String, List<Map<String, dynamic>>> _studentPayments = {};
  Map<String, double> _studentRent = {};
  Map<String, double> _studentDues = {};
  Map<String, String> _studentRooms = {};

  bool _isLoading = true;
  bool _showOnlyToday = false;
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _historySearchController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadData();
    _searchController.addListener(_filterStudents);
    _historySearchController.addListener(_filterHistory);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args == 'History') {
      _tabController.animateTo(1);
    } else if (args is Map && args['filter'] == 'Today') {
      _tabController.animateTo(1);
      _filterTodayPayment();
    }
  }

  void _filterTodayPayment() {
    setState(() {
      _showOnlyToday = true;
    });
    // Re-apply filter if data is already loaded
    if (!_isLoading) {
      _filterHistory();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _historySearchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  void _loadData() async {
    setState(() => _isLoading = true);

    // 1. Fetch Students
    final students = await _dbHelper.getUsersByRole('student');

    // 2. Fetch Payments
    final payments = await _dbHelper.getAllPayments();

    // 3. Fetch Rooms (to get Rent)
    final rooms = await _dbHelper.getAllRooms();

    // 4. Process Data
    final studentPayments = <String, List<Map<String, dynamic>>>{};
    final studentRent = <String, double>{};
    final studentDues = <String, double>{};
    final studentRooms = <String, String>{};

    // Calculate Rent and Room No per Student
    for (var room in rooms) {
      if (room.occupantIds.isNotEmpty) {
        for (var uid in room.occupantIds) {
          studentRent[uid] = room.rent; // Default rent from room
          studentRooms[uid] = room.roomNumber;
        }
      }
    }

    // Organize Payments by Student
    for (var p in payments) {
      final sid = p['studentId'] as String? ?? 'unknown';
      if (!studentPayments.containsKey(sid)) {
        studentPayments[sid] = [];
      }
      studentPayments[sid]!.add(p);
    }

    // Calculate Dues (Logic: Rent - Paid This Month)
    final now = DateTime.now();
    for (var s in students) {
      final uid = s['uid'];
      final rent =
          studentRent[uid] ?? 0.0; // If no room, rent is 0? Or assume basic?

      // Filter payments for THIS MONTH
      final myPayments = studentPayments[uid] ?? [];
      double paidThisMonth = 0.0;

      for (var p in myPayments) {
        final dateStr = p['date'] as String?;
        if (dateStr != null) {
          final pDate = DateTime.tryParse(dateStr);
          if (pDate != null &&
              pDate.year == now.year &&
              pDate.month == now.month) {
            paidThisMonth += (p['amount'] as num).toDouble();
          }
        }
      }

      double due = rent - paidThisMonth;
      if (due < 0) due = 0; // Overpaid

      studentDues[uid] = due;
    }

    if (mounted) {
      setState(() {
        _allStudents = students;
        _filteredStudents = students;
        _allPayments = payments;
        _filteredPayments = payments; // Initial full list
        _studentPayments = studentPayments;
        _studentRent = studentRent;
        _studentDues = studentDues;
        _studentRooms = studentRooms;
        _isLoading = false;
      });
      _filterStudents(); // Re-apply search if any
      _filterHistory();
    }
  }

  void _updateStatus(String paymentId, String status) async {
    try {
      await _dbHelper.updatePaymentStatus(paymentId, status);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Payment $status successfully!')),
      );
      _loadData(); // Refresh list
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update payment: $e')),
      );
    }
  }

  void _filterStudents() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredStudents = _allStudents;
      } else {
        _filteredStudents = _allStudents.where((s) {
          final name = (s['name'] ?? '').toLowerCase();
          final email = (s['email'] ?? '').toLowerCase();
          return name.contains(query) || email.contains(query);
        }).toList();
      }
    });
  }

  void _filterHistory() {
    final query = _historySearchController.text.toLowerCase();
    final now = DateTime.now();

    setState(() {
      var filtered = _allPayments;

      // Filter by Date (Today)
      if (_showOnlyToday) {
        filtered = filtered.where((p) {
          final dateStr = p['date'] as String?;
          if (dateStr == null) return false;
          final pDate = DateTime.tryParse(dateStr);
          return pDate != null &&
              pDate.year == now.year &&
              pDate.month == now.month &&
              pDate.day == now.day;
        }).toList();
      }

      if (query.isEmpty) {
        _filteredPayments = filtered;
      } else {
        _filteredPayments = filtered.where((p) {
          final studentName = _getStudentName(p['studentId']).toLowerCase();
          final method = (p['method'] as String? ?? '').toLowerCase();
          return studentName.contains(query) || method.contains(query);
        }).toList();
      }
    });
  }

  String _getStudentName(String? uid) {
    if (uid == null) return 'Unknown';
    final student =
        _allStudents.firstWhere((s) => s['uid'] == uid, orElse: () => {});
    return student['name'] ?? 'Unknown';
  }


  // Action: Send Email (Individual)
  Future<void> _sendEmail(String email, String name, double due) async {
    final Uri emailLaunchUri = Uri(
      scheme: 'mailto',
      path: email,
      query: _encodeQueryParameters(<String, String>{
        'subject': 'Fee Due Reminder',
        'body':
            'Dear $name,\n\nThis is a reminder that you have a pending due of ₹$due for this month.\n\nPlease pay as soon as possible.\n\nRegards,\nHostel Management'
      }),
    );

    try {
      if (await canLaunchUrl(emailLaunchUri)) {
        await launchUrl(emailLaunchUri);
      } else {
        // Fallback or error
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Could not open email app')));
        }
      }
    } catch (e) {
      debugPrint("Error launching email: $e");
    }
  }

  // Action: Send Due Emails (Bulk) simulation
  Future<void> _sendBulkDueEmails() async {
    // Sending bulk emails from client is hard (mailto limit).
    // We will count how many and simulate/notify.
    int count = 0;
    for (var s in _allStudents) {
      if ((_studentDues[s['uid']] ?? 0) > 0 && (s['email'] != null)) {
        count++;
      }
    }

    if (count == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No students have pending dues!')));
      return;
    }

    // Show confirmation
    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
              title: const Text("Send Due Emails"),
              content: Text(
                  "You are about to send reminders to $count students who have pending dues.\n\n(Note: This will open your default email app, or in a real app would trigger a backend job)."),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text("Cancel")),
                ElevatedButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: Text(
                              'Reminders sent to $count students (Simulated)')));
                    },
                    child: const Text("Send"))
              ],
            ));
  }

  String? _encodeQueryParameters(Map<String, String> params) {
    return params.entries
        .map((e) =>
            '${Uri.encodeComponent(e.key)}=${Uri.encodeComponent(e.value)}')
        .join('&');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Payments',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          tabs: const [
            Tab(text: 'Dues Overview'),
            Tab(text: 'Payment History'),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: _loadData,
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDuesOverview(),
          _buildPaymentHistory(),
        ],
      ),
    );
  }

  Widget _buildDuesOverview() {
    double totalDue = 0.0;
    double totalPaid = 0.0;
    for (var s in _filteredStudents) {
      final uid = s['uid'];
      final rent = (_studentRent[uid] ?? 0.0).toDouble();
      final due = (_studentDues[uid] ?? 0.0).toDouble();
      totalDue += due;
      totalPaid += (rent - due).clamp(0.0, rent);
    }
    
    return Column(
      children: [
        // Summary Card (replaced chart)
        if (_filteredStudents.isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              color: const Color(0xFF1E2233),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text('\u20B9${totalPaid.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                        const SizedBox(height: 4),
                        const Text('Collected', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                    Container(width: 1, height: 40, color: Colors.white12),
                    Column(
                      children: [
                        Text('\u20B9${totalDue.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.redAccent)),
                        const SizedBox(height: 4),
                        const Text('Pending Dues', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                    Container(width: 1, height: 40, color: Colors.white12),
                    Column(
                      children: [
                        Text('${_filteredStudents.length}',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                        const SizedBox(height: 4),
                        const Text('Students', style: TextStyle(color: Colors.white54, fontSize: 11)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Search Bar
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Search Student',
              prefixIcon: const Icon(Icons.search, color: Colors.white70),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
          ),
        ),

        // List
        Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredStudents.isEmpty
                    ? const Center(child: Text("No students found.", style: TextStyle(color: Colors.white54)))
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: _filteredStudents.length,
                        itemBuilder: (context, index) {
                          final student = _filteredStudents[index];
                          final uid = student['uid'];
                          final name = student['name'] ?? 'Unknown';
                          final email = student['email'] ?? '';
                          // Cast to double to be safe if int is returned
                          final rent = (_studentRent[uid] ?? 0.0).toDouble();
                          final due = (_studentDues[uid] ?? 0.0).toDouble();
                          final roomNo = _studentRooms[uid] ?? 'Not Assigned';
                          final paid = (rent - due).clamp(0.0, rent);

                          final isPaid = due <= 0;

                          return Card(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            child: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: Colors.blueAccent.withValues(alpha: 0.1),
                                        child: const Icon(
                                          Icons.meeting_room,
                                          color: Colors.blueAccent,
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Text(name,
                                                    style: const TextStyle(
                                                        fontWeight: FontWeight.bold,
                                                        fontSize: 16, color: Colors.white)),
                                                const SizedBox(width: 8),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: Colors.white10,
                                                    borderRadius: BorderRadius.circular(4),
                                                  ),
                                                  child: Text("Room: $roomNo", style: const TextStyle(color: Colors.white54, fontSize: 10)),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                                "Total: \u20B9${rent.toStringAsFixed(0)} | Paid: \u20B9${paid.toStringAsFixed(0)}",
                                                style: TextStyle(
                                                    color: isPaid
                                                        ? Colors.greenAccent
                                                        : Colors.orangeAccent,
                                                    fontWeight:
                                                        FontWeight.w600)),
                                          ],
                                        ),
                                      ),
                                      // ),
                                    ],
                                  ),
                                  // Optional: Show Mini History?
                                  if ((_studentPayments[uid]?.isNotEmpty ??
                                      false))
                                    Padding(
                                      padding: const EdgeInsets.only(top: 8.0),
                                      child: Text(
                                          "Last Payment: ${DateFormat.yMMMd().format(DateTime.parse(_studentPayments[uid]!.first['date']))} (\u20B9${_studentPayments[uid]!.first['amount']})",
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Colors.white54)),
                                    ),
                                ],
                              ),
                            ),
                          );
                        },
                      )),
      ],
    );
  }

  Widget _buildPaymentHistory() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    // Calculate Current Month Collection
    final now = DateTime.now();
    double currentMonthTotal = 0.0;
    for (var p in _allPayments) {
      final dateStr = p['date'] as String?;
      if (dateStr != null) {
        final pDate = DateTime.tryParse(dateStr);
        if (pDate != null &&
            pDate.month == now.month &&
            pDate.year == now.year) {
          currentMonthTotal += (p['amount'] as num).toDouble();
        }
      }
    }

    return Column(
      children: [
        // Month Summary Card
        Card(
          margin: const EdgeInsets.all(16),
          color: const Color(0xFF1E2233),
          elevation: 4,
          shadowColor: Colors.black.withValues(alpha: 0.3),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(DateFormat.yMMMM().format(now),
                        style: const TextStyle(fontSize: 16, color: Colors.white70)),
                    const Text("Current Month Collection",
                        style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  ],
                ),
                Text("\u20B9${currentMonthTotal.toStringAsFixed(2)}",
                    style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.greenAccent))
              ],
            ),
          ),
        ),

        // Search History
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _historySearchController,
                  decoration: InputDecoration(
                      labelText: 'Search Payment (Student Name)',
                      prefixIcon: const Icon(Icons.search, color: Colors.white70),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8)),
                ),
              ),
              if (_showOnlyToday) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: () {
                    setState(() {
                      _showOnlyToday = false;
                      _filterHistory();
                    });
                  },
                  icon: const Icon(Icons.close, size: 16),
                  label: const Text("Clear 'Today' Filter"),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white),
                )
              ]
            ],
          ),
        ),
        const SizedBox(height: 8),

        // History List
        Expanded(
            child: _filteredPayments.isEmpty
                ? const Center(child: Text("No payments found."))
                : ListView.separated(
                    padding:
                        const EdgeInsets.only(bottom: 80, left: 16, right: 16),
                    itemCount: _filteredPayments.length,
                    separatorBuilder: (ctx, i) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final payment = _filteredPayments[index];
                      final id =
                          payment['id'].toString().length > 8
                          ? payment['id'].toString().substring(0, 8)
                          : payment['id'].toString();
                      final date = DateTime.tryParse(payment['date'] ?? '');
                      final dateStr = date != null
                          ? DateFormat.yMMMd().add_jm().format(date)
                          : 'Unknown Date';
                      final amount = (payment['amount'] as num).toDouble();
                      final method = payment['method'] ?? payment['paymentMethod'] ?? 'Cash';
                      final studentName = _getStudentName(payment['studentId']);
                      final txnId = payment['transactionId'] ?? '';
                      final status = payment['status'] ?? 'pending';

                      return Card(
                        margin: EdgeInsets.zero,
                        child: ExpansionTile(
                          leading: CircleAvatar(
                            backgroundColor: Colors.blueAccent.withValues(alpha: 0.15),
                            child: const Icon(Icons.attach_money,
                                color: Colors.blueAccent),
                          ),
                          title: Text(studentName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                          subtitle: Text("$dateStr • $method", style: const TextStyle(color: Colors.white54, fontSize: 11)),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text("\u20B9${amount.toStringAsFixed(0)}",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                      color: Colors.greenAccent)),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                                decoration: BoxDecoration(
                                  color: (status == 'completed' || status == 'paid')
                                      ? Colors.greenAccent.withValues(alpha: 0.1)
                                      : Colors.orangeAccent.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(status.toUpperCase(),
                                    style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        color: (status == 'completed' || status == 'paid')
                                            ? Colors.greenAccent
                                            : Colors.orangeAccent)),
                              ),
                            ],
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF121420),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white10),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildPaymentDetailRow('Payment ID', id),
                                    _buildPaymentDetailRow('Student', studentName),
                                    _buildPaymentDetailRow('Amount', '\u20B9${amount.toStringAsFixed(2)}'),
                                    _buildPaymentDetailRow('Method', method),
                                    _buildPaymentDetailRow('Status', status.toUpperCase()),
                                    _buildPaymentDetailRow('Date', dateStr),
                                    if (txnId.isNotEmpty)
                                      _buildPaymentDetailRow('Transaction ID', txnId),
                                    
                                    // Action Buttons for Pending Payments
                                    if (status.toLowerCase() == 'pending') ...[
                                      const SizedBox(height: 12),
                                      const Divider(color: Colors.white10),
                                      const SizedBox(height: 8),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.end,
                                        children: [
                                          TextButton.icon(
                                            onPressed: () => _updateStatus(payment['id'].toString(), 'rejected'),
                                            icon: const Icon(Icons.cancel_outlined, color: Colors.redAccent, size: 18),
                                            label: const Text('Reject', style: TextStyle(color: Colors.redAccent)),
                                          ),
                                          const SizedBox(width: 8),
                                          ElevatedButton.icon(
                                            onPressed: () => _updateStatus(payment['id'].toString(), 'completed'),
                                            icon: const Icon(Icons.check_circle_outline, size: 18),
                                            label: const Text('Approve'),
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.greenAccent,
                                              foregroundColor: Colors.black,
                                              padding: const EdgeInsets.symmetric(horizontal: 16),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ))
      ],
    );
  }

  Widget _buildPaymentDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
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
