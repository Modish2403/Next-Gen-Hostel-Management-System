import 'package:flutter/material.dart';
import '../../services/database_helper.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../models/complaint_model.dart';
import '../../models/room_model.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _dbHelper = DatabaseHelper();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _normalizeId(dynamic id) {
    if (id == null) return '';
    if (id is String) return id.trim();
    if (id is Map) {
      if (id.containsKey('\$oid')) return id['\$oid'].toString().trim();
      if (id.containsKey('_id')) return _normalizeId(id['_id']);
    }
    return id.toString().trim();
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
        title: const Text('Reports',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.blueAccent,
          tabs: const [
            Tab(text: 'Financial', icon: Icon(Icons.attach_money)),
            Tab(text: 'Attendance', icon: Icon(Icons.calendar_today)),
            Tab(text: 'Complaints', icon: Icon(Icons.report)),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildFinancialReport(),
          _buildAttendanceReport(),
          _buildComplaintsReport(),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _generateAndDownloadPDF,
        icon: const Icon(Icons.picture_as_pdf),
        label: const Text('Download PDF'),
        backgroundColor: Colors.blueAccent,
      ),
    );
  }

  // PDF Generation Logic
  Future<void> _generateAndDownloadPDF() async {
    final pdf = pw.Document();

    // Fetch data for the report
    final payments = await _dbHelper.getAllPayments();
    final todayStr = DateTime.now().toIso8601String().split('T')[0];
    final attendanceRecords = await _dbHelper.getAttendanceByDate(todayStr);
    final complaints = await _dbHelper.getAllComplaints();
    final students = await _dbHelper.getUsersByRole('student');

    // Build extremely resilient student name map
    final studentNameMap = <String, String>{};
    for (var s in students) {
      final normalizedId = _normalizeId(s['uid'] ?? s['_id'] ?? s['id']);
      if (normalizedId.isNotEmpty) {
        studentNameMap[normalizedId] = s['name']?.toString() ?? 'Unknown';
      }
    }

    // Financial Analysis
    final totalRevenue = payments.fold(0.0, (sum, item) => sum + (item['amount'] as num));
    
    // Attendance Analysis
    final present = attendanceRecords.where((r) => r['status'] == 'present').length;
    final absent = attendanceRecords.where((r) => r['status'] == 'absent').length;

    // Complaints Analysis
    final resolved = complaints.where((c) => c.status == 'resolved' || c.status == 'Resolved').length;
    final pending = complaints.length - resolved;

    // Build the PDF Document
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return [
            pw.Center(
              child: pw.Text('Hostel Management System', style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
            ),
            pw.Center(
              child: pw.Text('System Overview Report', style: const pw.TextStyle(fontSize: 18, color: PdfColors.grey700)),
            ),
            pw.SizedBox(height: 10),
            pw.Divider(),
            pw.SizedBox(height: 20),
            
            // Financials
            pw.Text('1. Financial Summary', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Total Revenue Collected: INR ${totalRevenue.toStringAsFixed(2)}'),
            pw.SizedBox(height: 10),
            pw.Text('Recent Payments:', style: const pw.TextStyle(decoration: pw.TextDecoration.underline)),
            pw.SizedBox(height: 4),
            ...payments.take(10).map((p) {
              final date = p['date'].toString().split('T')[0];
              final name = studentNameMap[p['studentId']] ?? 'Unknown';
              final txnId = p['transactionId'] ?? '';
              return pw.Text('• INR ${p['amount']} via ${p['method'] ?? p['paymentMethod'] ?? 'Unknown'} on $date by $name ${txnId.isNotEmpty ? '(TxnID: $txnId)' : ''}');
            }),
            pw.SizedBox(height: 20),

            // Attendance
            pw.Text('2. Daily Attendance ($todayStr)', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Total Present: $present'),
            pw.Text('Total Absent: ${students.length - present}'),
            pw.Text('Overall Attendance Rate: ${((present / (students.isEmpty ? 1 : students.length)) * 100).toStringAsFixed(1)}%'),
            pw.SizedBox(height: 10),
            ...attendanceRecords.map((r) {
              final studentId = _normalizeId(r['studentId'] ?? r['userId']);
              final name = studentNameMap[studentId] ?? 'Unknown';
              return pw.Text('• $name: ${(r['status'] ?? 'unknown').toString().toUpperCase()}');
            }),
            pw.SizedBox(height: 20),

            // Complaints
            pw.Text('3. Complaints Status', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 8),
            pw.Text('Total Resolved Complaints: $resolved'),
            pw.Text('Total Pending Complaints: $pending'),
            pw.SizedBox(height: 10),
            ...complaints.take(10).map((c) {
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text('• ${c.title} [${c.status.toUpperCase()}]', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                  pw.Padding(
                    padding: const pw.EdgeInsets.only(left: 12, bottom: 4),
                    child: pw.Text(c.description, style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
                  ),
                ],
              );
            }),
            pw.SizedBox(height: 30),

            // Footer
            pw.Divider(),
            pw.SizedBox(height: 8),
            pw.Text('Report Generated on: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
          ];
        },
      ),
    );

    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'HMS_System_Report_${DateTime.now().millisecondsSinceEpoch}.pdf'
    );
  }

  Widget _buildFinancialReport() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: Future.wait([_dbHelper.getAllPayments(), _dbHelper.getUsersByRole('student')])
          .then((results) => results[0] as List<Map<String, dynamic>>),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No financial records.'));
        }

        final payments = snapshot.data!;
        final totalRevenue = payments.fold(0.0, (sum, item) => sum + (item['amount'] as num));

        return FutureBuilder<List<Map<String, dynamic>>>(
          future: _dbHelper.getUsersByRole('student'),
          builder: (context, studentsSnapshot) {
            final students = studentsSnapshot.data ?? [];
            final studentNameMap = <String, String>{};
            for (var s in students) {
              final normalizedId = _normalizeId(s['uid'] ?? s['_id'] ?? s['id']);
              if (normalizedId.isNotEmpty) {
                studentNameMap[normalizedId] = s['name']?.toString() ?? 'Unknown';
              }
            }

            return Column(
              children: [
                // Revenue Summary Card
                Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Card(
                    color: const Color(0xFF1E2233),
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Total Revenue',
                                  style: TextStyle(fontSize: 14, color: Colors.white54)),
                              Text('${payments.length} payments',
                                  style: const TextStyle(fontSize: 11, color: Colors.white38)),
                            ],
                          ),
                          Text('\u20B9${totalRevenue.toStringAsFixed(2)}',
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                        ],
                      ),
                    ),
                  ),
                ),
                // Payment History List
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: payments.length,
                    itemBuilder: (context, index) {
                      final p = payments[index];
                      final date = DateTime.tryParse(p['date']?.toString() ?? '');
                      final dateStr = date != null
                          ? DateFormat.yMMMd().add_jm().format(date)
                          : 'Unknown';
                      final method = p['method'] ?? p['paymentMethod'] ?? 'Unknown';
                      final studentId = _normalizeId(p['studentId'] ?? p['userId']);
                      final studentName = studentNameMap[studentId] ?? 'Unknown Student';
                      final txnId = p['transactionId'] ?? '';
                      final status = p['status'] ?? 'pending';

                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ExpansionTile(
                          leading: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: Colors.greenAccent.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.payment, color: Colors.greenAccent, size: 20),
                          ),
                          title: Text(studentName,
                              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                          subtitle: Text('\u20B9${p['amount']} • $method • $dateStr',
                              style: const TextStyle(color: Colors.white54, fontSize: 11)),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: (status == 'completed' || status == 'paid')
                                  ? Colors.greenAccent.withOpacity(0.1)
                                  : Colors.orangeAccent.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(status.toUpperCase(),
                                style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: (status == 'completed' || status == 'paid')
                                        ? Colors.greenAccent
                                        : Colors.orangeAccent)),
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
                                    _buildDetailRow('Student', studentName),
                                    _buildDetailRow('Amount', '\u20B9${(p['amount'] as num).toDouble().toStringAsFixed(2)}'),
                                    _buildDetailRow('Method', method),
                                    _buildDetailRow('Status', status.toUpperCase()),
                                    _buildDetailRow('Date', dateStr),
                                    if (txnId.isNotEmpty)
                                      _buildDetailRow('Transaction ID', txnId),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildDetailRow(String label, String value) {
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

  Widget _buildAttendanceReport() {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _dbHelper.getAttendanceByDate(DateTime.now().toIso8601String().split('T')[0]),
        _dbHelper.getUsersByRole('student'),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final today = DateTime.now().toIso8601String().split('T')[0];

        if (!snapshot.hasData) {
          return Center(
              child: Text('No attendance records for today ($today).', style: const TextStyle(color: Colors.white54)));
        }

        final records = snapshot.data![0] as List<Map<String, dynamic>>;
        final students = snapshot.data![1] as List<Map<String, dynamic>>;

        // Build extremely resilient student name map
        final studentNameMap = <String, String>{};
        for (var s in students) {
          final normalizedId = _normalizeId(s['uid'] ?? s['_id'] ?? s['id']);
          if (normalizedId.isNotEmpty) {
            studentNameMap[normalizedId] = s['name']?.toString() ?? 'Unknown';
          }
        }

        if (records.isEmpty) {
          return Center(
              child: Text('No attendance records for today ($today).', style: const TextStyle(color: Colors.white54)));
        }

        final present = records.where((r) => r['status'] == 'present').length;
        final total = students.length;
        final absentCount = total - present;

        return Column(
          children: [
            // Summary Card
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: const Color(0xFF1E2233),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildAttendanceStat('Present', present.toString(), Colors.greenAccent),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _buildAttendanceStat('Absent', absentCount.toString(), Colors.redAccent),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _buildAttendanceStat('Total', total.toString(), Colors.blueAccent),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _buildAttendanceStat('Rate', '${(present / (total == 0 ? 1 : total) * 100).toStringAsFixed(0)}%', Colors.amber),
                    ],
                  ),
                ),
              ),
            ),
            // Date Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.calendar_today, size: 16, color: Colors.white54),
                  const SizedBox(width: 8),
                  Text('Date: $today', style: const TextStyle(color: Colors.white54, fontSize: 13)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // Students List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: records.length,
                itemBuilder: (context, index) {
                  final r = records[index];
                  final studentId = _normalizeId(r['studentId'] ?? r['userId']);
                  final studentName = studentNameMap[studentId] ?? 'Unknown Student';
                  final isPresent = r['status'] == 'present';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: (isPresent ? Colors.greenAccent : Colors.redAccent).withOpacity(0.15),
                        child: Text(
                          studentName.isNotEmpty ? studentName[0].toUpperCase() : '?',
                          style: TextStyle(
                            color: isPresent ? Colors.greenAccent : Colors.redAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(studentName,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      trailing: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: (isPresent ? Colors.greenAccent : Colors.redAccent).withOpacity(0.15),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: isPresent ? Colors.greenAccent : Colors.redAccent),
                        ),
                        child: Text(
                          r['status'].toString().toUpperCase(),
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: isPresent ? Colors.greenAccent : Colors.redAccent),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAttendanceStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }

  Widget _buildComplaintsReport() {
    return FutureBuilder<List<dynamic>>(
      future: Future.wait([
        _dbHelper.getAllComplaints(),
        _dbHelper.getUsersByRole('student'),
        _dbHelper.getAllRooms(),
      ]),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || (snapshot.data![0] as List).isEmpty) {
          return const Center(child: Text('No complaints found.', style: TextStyle(color: Colors.white54)));
        }

        final complaints = snapshot.data![0] as List<ComplaintModel>;
        final students = snapshot.data![1] as List<Map<String, dynamic>>;
        final rooms = snapshot.data![2] as List<RoomModel>;

        // Build extremely resilient student name map
        final studentNameMap = <String, String>{};
        for (var s in students) {
          final normalizedId = _normalizeId(s['uid'] ?? s['_id'] ?? s['id']);
          if (normalizedId.isNotEmpty) {
            studentNameMap[normalizedId] = s['name']?.toString() ?? 'Unknown';
          }
        }

        // Build student room map
        final studentRoomMap = <String, String>{};
        for (var r in rooms) {
          for (var occupantId in r.occupantIds) {
            studentRoomMap[_normalizeId(occupantId)] = r.roomNumber;
          }
        }
        final resolved = complaints.where((c) => 
            c.status == 'resolved' || c.status == 'Resolved' || c.status == 'cleared').length;
        final accepted = complaints.where((c) => c.status == 'accepted').length;
        final pending = complaints.length - resolved - accepted;
        final total = complaints.length;

        return Column(
          children: [
            // Summary Card
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: const Color(0xFF1E2233),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildComplaintStat('Total', total.toString(), Colors.blueAccent),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _buildComplaintStat('Resolved', resolved.toString(), Colors.greenAccent),
                      Container(width: 1, height: 40, color: Colors.white12),
                      _buildComplaintStat('Pending', pending.toString(), Colors.orangeAccent),
                    ],
                  ),
                ),
              ),
            ),
            // Complaints List
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: complaints.length,
                itemBuilder: (context, index) {
                  final c = complaints[index];
                  final date = c.timestamp?.toIso8601String().split('T')[0] ?? '';
                  final isResolved = c.status == 'Resolved' || c.status == 'resolved';

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ExpansionTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (isResolved ? Colors.greenAccent : Colors.orangeAccent).withOpacity(0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isResolved ? Icons.check_circle : Icons.report_problem,
                          color: isResolved ? Colors.greenAccent : Colors.orangeAccent,
                          size: 20,
                        ),
                      ),
                      title: Text(c.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14)),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 4),
                          Builder(builder: (context) {
                            final sid = _normalizeId(c.userId);
                            final name = studentNameMap[sid] ?? 'Unknown Student';
                            final room = studentRoomMap[sid];
                            return Text('By: $name${room != null ? " (Room: $room)" : ""}', 
                                style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500));
                          }),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (isResolved ? Colors.greenAccent : Colors.orangeAccent).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(c.status.toUpperCase(),
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: isResolved ? Colors.greenAccent : Colors.orangeAccent)),
                              ),
                              const SizedBox(width: 8),
                              Text(date, style: const TextStyle(color: Colors.white38, fontSize: 11)),
                            ],
                          ),
                        ],
                      ),
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Divider(color: Colors.white12),
                              const SizedBox(height: 8),
                              const Text('Complaint Description:',
                                  style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70, fontSize: 12)),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF121420),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white10),
                                ),
                                child: Text(
                                  c.description,
                                  style: const TextStyle(color: Colors.white70, fontSize: 13, height: 1.5),
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (c.timestamp != null)
                                Text(
                                  'Submitted: ${DateFormat.yMMMd().add_jm().format(c.timestamp!)}',
                                  style: const TextStyle(color: Colors.white38, fontSize: 11),
                                ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  if (c.status == 'pending')
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          try {
                                            await _dbHelper.updateComplaintStatus(c.id, 'accepted');
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Complaint Accepted')),
                                              );
                                              setState(() {});
                                            }
                                          } catch (e) {
                                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                                          }
                                        },
                                        icon: const Icon(Icons.thumb_up_alt_outlined, size: 16),
                                        label: const Text('Accept', style: TextStyle(fontSize: 12)),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.blueAccent,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                        ),
                                      ),
                                    ),
                                  if (c.status == 'pending' || c.status == 'accepted' || c.status == 'in-progress')
                                    const SizedBox(width: 8),
                                  if (c.status != 'cleared' && c.status != 'resolved')
                                    Expanded(
                                      child: ElevatedButton.icon(
                                        onPressed: () async {
                                          try {
                                            await _dbHelper.updateComplaintStatus(c.id, 'cleared');
                                            if (mounted) {
                                              ScaffoldMessenger.of(context).showSnackBar(
                                                const SnackBar(content: Text('Complaint Cleared')),
                                              );
                                              setState(() {});
                                            }
                                          } catch (e) {
                                            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
                                          }
                                        },
                                        icon: const Icon(Icons.check_circle_outline, size: 16),
                                        label: const Text('Clear', style: TextStyle(fontSize: 12)),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.greenAccent,
                                          foregroundColor: Colors.black87,
                                          padding: const EdgeInsets.symmetric(vertical: 8),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildComplaintStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
        const SizedBox(height: 4),
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
      ],
    );
  }
}
