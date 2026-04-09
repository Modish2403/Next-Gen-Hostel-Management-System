import 'package:flutter/material.dart';
import '../../services/database_helper.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';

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

    // Financial Analysis
    final totalRevenue = payments.fold(0.0, (sum, item) => sum + (item['amount'] as num));
    
    // Attendance Analysis
    final present = attendanceRecords.where((r) => r['status'] == 'present').length;
    final absent = attendanceRecords.where((r) => r['status'] == 'absent').length;

    // Complaints Analysis
    final resolved = complaints.where((c) => c.status == 'Resolved').length;
    final pending = complaints.length - resolved;

    // Build the PDF Document
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(24),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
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
                ...payments.take(5).map((p) {
                  final date = p['date'].toString().split('T')[0];
                  return pw.Text('• INR ${p['amount']} via ${p['method']} on $date');
                }),
                pw.SizedBox(height: 20),

                // Attendance
                pw.Text('2. Daily Attendance ($todayStr)', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),
                pw.Text('Total Present: $present'),
                pw.Text('Total Absent: $absent'),
                pw.Text('Overall Attendance Rate: ${((present / (present + absent == 0 ? 1 : present + absent)) * 100).toStringAsFixed(1)}%'),
                pw.SizedBox(height: 20),

                // Complaints
                pw.Text('3. Complaints Status', style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                pw.SizedBox(height: 8),
                pw.Text('Total Resolved Complaints: $resolved'),
                pw.Text('Total Pending Complaints: $pending'),
                pw.SizedBox(height: 30),

                // Footer
                pw.Divider(),
                pw.SizedBox(height: 8),
                pw.Text('Report Generated on: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600)),
              ],
            ),
          );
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
      future: _dbHelper.getAllPayments(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No financial records.'));
        }

        final payments = snapshot.data!;
        final totalRevenue = payments.fold(0.0, (sum, item) => sum + (item['amount'] as num));

        // Group by Payment Method
        final methodTotals = <String, double>{};
        for (var p in payments) {
          final method = p['method'] ?? 'Unknown';
          methodTotals[method] = (methodTotals[method] ?? 0.0) + (p['amount'] as num).toDouble();
        }

        final colors = [Colors.blueAccent, Colors.purpleAccent, Colors.orangeAccent, Colors.greenAccent, Colors.pinkAccent];
        int colorIdx = 0;

        return Column(
          children: [
            Container(
              height: 220,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: methodTotals.entries.map((e) {
                          final color = colors[colorIdx++ % colors.length];
                          return PieChartSectionData(
                            color: color,
                            value: e.value,
                            title: '\u20B9${e.value.toStringAsFixed(0)}',
                            radius: 50,
                            titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: methodTotals.entries.map((e) {
                      final color = colors[(colorIdx - methodTotals.length + methodTotals.keys.toList().indexOf(e.key)) % colors.length];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 4.0),
                        child: Row(
                          children: [
                            Container(width: 12, height: 12, color: color),
                            const SizedBox(width: 8),
                            Text('${e.key} (${(e.value / totalRevenue * 100).toStringAsFixed(1)}%)', style: const TextStyle(color: Colors.white70, fontSize: 12)),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Card(
                color: const Color(0xFF1E2233),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Revenue:',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                      Text('\u20B9${totalRevenue.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.greenAccent)),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: payments.length,
                itemBuilder: (context, index) {
                  final p = payments[index];
                  final date = p['date'].toString().split('T')[0];
                  return ListTile(
                    leading: const Icon(Icons.payment, color: Colors.greenAccent),
                    title: Text('\u20B9${p['amount']} (${p['method'] ?? 'Unknown'})'),
                    subtitle: Text('Date: $date'),
                    trailing: const Chip(label: Text('Paid')),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildAttendanceReport() {
    final today = DateTime.now().toIso8601String().split('T')[0];

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _dbHelper.getAttendanceByDate(today),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Center(
              child: Text('No attendance records for today ($today).', style: const TextStyle(color: Colors.white54)));
        }

        final records = snapshot.data!;
        final present = records.where((r) => r['status'] == 'present').length;
        final absent = records.where((r) => r['status'] == 'absent').length;
        final total = records.length;

        return Column(
          children: [
            Container(
              height: 220,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: [
                          PieChartSectionData(
                            color: Colors.greenAccent,
                            value: present.toDouble(),
                            title: '$present',
                            radius: 50,
                            titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                          ),
                          if (absent > 0)
                            PieChartSectionData(
                              color: Colors.redAccent,
                              value: absent.toDouble(),
                              title: '$absent',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 12, height: 12, color: Colors.greenAccent),
                          const SizedBox(width: 8),
                          Text('Present (${(present / total * 100).toStringAsFixed(0)}%)', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(width: 12, height: 12, color: Colors.redAccent),
                          const SizedBox(width: 8),
                          Text('Absent (${(absent / total * 100).toStringAsFixed(0)}%)', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: records.length,
                itemBuilder: (context, index) {
                  final r = records[index];
                  return ListTile(
                    title: Text(
                        'User ID: ${r['userId'].toString().substring(0, 8)}...', style: const TextStyle(color: Colors.white)),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: (r['status'] == 'present' ? Colors.greenAccent : Colors.redAccent).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: r['status'] == 'present' ? Colors.greenAccent : Colors.redAccent),
                      ),
                      child: Text(
                        r['status'].toString().toUpperCase(),
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: r['status'] == 'present'
                                ? Colors.greenAccent
                                : Colors.redAccent),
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

  Widget _buildComplaintsReport() {
    return FutureBuilder(
      future: _dbHelper.getAllComplaints(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No complaints found.', style: TextStyle(color: Colors.white54)));
        }

        final complaints = snapshot.data!;
        final resolved = complaints.where((c) => c.status == 'Resolved').length;
        final pending = complaints.length - resolved;
        final total = complaints.length;

        return Column(
          children: [
            Container(
              height: 220,
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: PieChart(
                      PieChartData(
                        sectionsSpace: 2,
                        centerSpaceRadius: 40,
                        sections: [
                          if (resolved > 0)
                            PieChartSectionData(
                              color: Colors.greenAccent,
                              value: resolved.toDouble(),
                              title: '$resolved',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87),
                            ),
                          if (pending > 0)
                            PieChartSectionData(
                              color: Colors.orangeAccent,
                              value: pending.toDouble(),
                              title: '$pending',
                              radius: 50,
                              titleStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                            ),
                        ],
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 12, height: 12, color: Colors.greenAccent),
                          const SizedBox(width: 8),
                          Text('Resolved (${(resolved / total * 100).toStringAsFixed(0)}%)', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(width: 12, height: 12, color: Colors.orangeAccent),
                          const SizedBox(width: 8),
                          Text('Pending (${(pending / total * 100).toStringAsFixed(0)}%)', style: const TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: complaints.length,
                itemBuilder: (context, index) {
                  final c = complaints[index];
                  final date = c.timestamp?.toIso8601String().split('T')[0] ?? '';
                  return Card(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: (c.status == 'Resolved' ? Colors.greenAccent : Colors.orangeAccent).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.report_problem,
                          color: c.status == 'Resolved' ? Colors.greenAccent : Colors.orangeAccent,
                        ),
                      ),
                      title: Text(c.title, style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                      subtitle: Text('Status: ${c.status}\nDate: $date', style: const TextStyle(color: Colors.white54)),
                      isThreeLine: true,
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
}
