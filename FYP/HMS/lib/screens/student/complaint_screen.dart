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

    // We can use the stream from dbHelper, but we need to filter for specific user.
    // DatabaseHelper provides a global stream. We should implement a filtered stream or separate logic.
    // For simplicity with the current helper design, we will use a FutureBuilder or StreamBuilder on a specific method if available.
    // However, DatabaseHelper exposes a BROADCAST stream of all complaints.
    // A better approach for this simplified SQLite implementation is to use FutureBuilder and refresh on add.
    // OR create a filtered stream transformer.

    // Let's modify this to use FutureBuilder + setState for simplicity,
    // OR we can listen to the stream and filter on the client side.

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
        stream: _dbHelper.complaintsStream, // Listens to global updates
        builder: (context, snapshot) {
          // Initiate fetch if no data? No, the stream is broadcast.
          // We should initially load data.
          // Actually, StreamBuilder on a BroadcastStream from a controller won't have the *current* value immediately unless we added it.
          // Let's use FutureBuilder for initial load and then StreamBuilder?
          // Or just FutureBuilder with a manual refresh trigger.
          // Given the requirement for "real-time", let's use the stream but we need to trigger an initial fetch in initState.

          return FutureBuilder<List<ComplaintModel>>(
              future: _dbHelper.getAllComplaints(), // Fetch directly
              builder: (context, futureSnapshot) {
                if (futureSnapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                // In a real app, merging Stream and Future is cleaner.
                // Here we will just display what we have.
                // NOTE: This FutureBuilder doesn't auto-update.
                // Let's rely on the Stream but ensure we trigger a refresh.

                // Changing strategy: StreamBuilder.
                // Logic regarding filtering:

                var complaints = futureSnapshot.data ?? [];
                complaints =
                    complaints.where((c) => c.userId == user.uid).toList();

                if (complaints.isEmpty) {
                  return const Center(
                      child: Text('You have not filed any complaints.'));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: complaints.length,
                  itemBuilder: (context, index) {
                    final complaint = complaints[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: complaint.status == 'resolved'
                              ? Colors.green
                              : Colors.orange,
                          child: Icon(
                            complaint.status == 'resolved'
                                ? Icons.check
                                : Icons.access_time,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(complaint.title,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(complaint.description,
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat.yMMMd().format(
                                  complaint.timestamp ?? DateTime.now()),
                              style: const TextStyle(
                                  fontSize: 10, color: Colors.grey),
                            ),
                          ],
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: complaint.status == 'resolved'
                                ? Colors.green.withValues(alpha: 0.1)
                                : Colors.orange.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            complaint.status.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: complaint.status == 'resolved'
                                  ? Colors.green
                                  : Colors.orange,
                            ),
                          ),
                        ),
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
