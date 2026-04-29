import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/complaint_model.dart';
import '../../services/database_helper.dart';

class ViewComplaints extends StatefulWidget {
  const ViewComplaints({super.key});

  @override
  State<ViewComplaints> createState() => _ViewComplaintsState();
}

class _ViewComplaintsState extends State<ViewComplaints> {
  final _dbHelper = DatabaseHelper();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Student Complaints',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: FutureBuilder<List<ComplaintModel>>(
        future: _dbHelper.getAllComplaints(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No complaints found.',
                style: TextStyle(color: Colors.white54)));
          }

          final complaints = snapshot.data!;
          final resolved = complaints.where((c) =>
              c.status == 'resolved' || c.status == 'Resolved').length;
          final pending = complaints.length - resolved;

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
                        _buildStat('Total', complaints.length.toString(), Colors.blueAccent),
                        Container(width: 1, height: 40, color: Colors.white12),
                        _buildStat('Resolved', resolved.toString(), Colors.greenAccent),
                        Container(width: 1, height: 40, color: Colors.white12),
                        _buildStat('Pending', pending.toString(), Colors.orangeAccent),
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
                    final complaint = complaints[index];
                    final isResolved = complaint.status == 'resolved' || complaint.status == 'Resolved';

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: (isResolved ? Colors.green : Colors.orange).withOpacity(0.2),
                        ),
                      ),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: isResolved
                              ? Colors.green
                              : Colors.red,
                          radius: 10,
                        ),
                        title: Text(complaint.title,
                            style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: (isResolved ? Colors.greenAccent : Colors.orangeAccent).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                complaint.status.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: isResolved ? Colors.greenAccent : Colors.orangeAccent,
                                ),
                              ),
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
                                const Text('Description:',
                                    style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white70, fontSize: 13)),
                                const SizedBox(height: 8),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF121420),
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.white10),
                                  ),
                                  child: Text(
                                    complaint.description,
                                    style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 14,
                                        height: 1.5),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(
                                    'Submitted on: ${DateFormat.yMMMd().add_jm().format(complaint.timestamp ?? DateTime.now())}',
                                    style: const TextStyle(
                                        color: Colors.white38, fontSize: 12)),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    if (complaint.status == 'pending')
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () async {
                                            try {
                                              await _dbHelper.updateComplaintStatus(complaint.id, 'accepted');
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
                                          icon: const Icon(Icons.thumb_up_alt_outlined),
                                          label: const Text('Accept'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.blueAccent,
                                            foregroundColor: Colors.white,
                                          ),
                                        ),
                                      ),
                                    if (complaint.status == 'pending' || complaint.status == 'accepted' || complaint.status == 'in-progress')
                                      const SizedBox(width: 8),
                                    if (complaint.status != 'cleared' && complaint.status != 'resolved')
                                      Expanded(
                                        child: ElevatedButton.icon(
                                          onPressed: () async {
                                            try {
                                              await _dbHelper.updateComplaintStatus(complaint.id, 'cleared');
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
                                          icon: const Icon(Icons.check_circle_outline),
                                          label: const Text('Clear'),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: Colors.greenAccent,
                                            foregroundColor: Colors.black87,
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
      ),
    );
  }

  Widget _buildStat(String label, String value, Color color) {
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
