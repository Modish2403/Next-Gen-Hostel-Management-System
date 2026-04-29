import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/complaint_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_helper.dart';
import '../../widgets/custom_textfield.dart';
import 'package:uuid/uuid.dart';

class ComplaintScreen extends StatefulWidget {
  const ComplaintScreen({super.key});

  @override
  State<ComplaintScreen> createState() => _ComplaintScreenState();
}

class _ComplaintScreenState extends State<ComplaintScreen> {
  final _dbHelper = DatabaseHelper();
  final _authService = AuthService();

  @override
  Widget build(BuildContext context) {
    final user = _authService.currentUser;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Error: Not logged in")));
    }

    return Scaffold(
      backgroundColor: const Color(0xFF121420),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('My Complaints',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: StreamBuilder<List<ComplaintModel>>(
        stream: _dbHelper.complaintsStream,
        builder: (context, snapshot) {
          return FutureBuilder<List<ComplaintModel>>(
              future: _dbHelper.getAllComplaints(),
              builder: (context, futureSnapshot) {
                if (futureSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                var complaints = futureSnapshot.data ?? [];
                complaints =
                    complaints.where((c) => c.userId == user.uid).toList();

                if (complaints.isEmpty) {
                  return const Center(
                      child: Text('You have not filed any complaints.',
                          style: TextStyle(color: Colors.white54)));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: complaints.length,
                  itemBuilder: (context, index) {
                    final complaint = complaints[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: (complaint.status == 'resolved' || complaint.status == 'cleared')
                              ? Colors.green.withOpacity(0.3)
                              : complaint.status == 'accepted' 
                                  ? Colors.blue.withOpacity(0.3)
                                  : Colors.orange.withOpacity(0.3),
                        ),
                      ),
                      child: ExpansionTile(
                        leading: CircleAvatar(
                          backgroundColor: (complaint.status == 'resolved' || complaint.status == 'cleared')
                              ? Colors.green
                              : complaint.status == 'accepted'
                                  ? Colors.blueAccent
                                  : Colors.orange,
                          child: Icon(
                            (complaint.status == 'resolved' || complaint.status == 'cleared')
                                ? Icons.check_circle
                                : complaint.status == 'accepted'
                                    ? Icons.thumb_up
                                    : Icons.access_time,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(complaint.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: (complaint.status == 'resolved' || complaint.status == 'cleared')
                                    ? Colors.green.withOpacity(0.1)
                                    : complaint.status == 'accepted'
                                        ? Colors.blueAccent.withOpacity(0.1)
                                        : Colors.orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                complaint.status == 'accepted' 
                                    ? 'Admin accepted the complaint'
                                    : complaint.status == 'cleared'
                                        ? 'Admin cleared the complaint'
                                        : complaint.status == 'resolved'
                                            ? 'Complaint resolved'
                                            : 'Complaint submitted (Pending)',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: (complaint.status == 'resolved' || complaint.status == 'cleared')
                                      ? Colors.green
                                      : complaint.status == 'accepted'
                                          ? Colors.blueAccent
                                          : Colors.orange,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              DateFormat.yMMMd().format(
                                  complaint.timestamp ?? DateTime.now()),
                              style: const TextStyle(
                                  fontSize: 11, color: Colors.grey),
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
                                const Text('Complaint Details:',
                                    style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white70,
                                        fontSize: 13)),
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
                                      color: Colors.white38, fontSize: 11),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              });
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddComplaintDialog(context, user.uid),
        label: const Text('New Complaint'),
        icon: const Icon(Icons.add),
      ),
    );
  }

  void _showAddComplaintDialog(BuildContext context, String userId) {
    final titleController = TextEditingController();
    final descController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Complaint'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(hintText: 'Title', controller: titleController),
            const SizedBox(height: 12),
            CustomTextField(
              hintText: 'Description',
              controller: descController,
              maxLines: 4,
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (titleController.text.isNotEmpty &&
                  descController.text.isNotEmpty) {
                final newComplaint = ComplaintModel(
                    id: const Uuid().v4(),
                    userId: userId,
                    title: titleController.text,
                    description: descController.text,
                    status: 'pending',
                    timestamp: DateTime.now());

                await _dbHelper.insertComplaint(newComplaint);

                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Complaint submitted')));
                  setState(() {}); // Force rebuild to fetch new data
                }
              }
            },
            child: const Text('Submit'),
          ),
        ],
      ),
    );
  }
}
