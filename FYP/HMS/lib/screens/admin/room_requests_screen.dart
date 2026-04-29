import 'package:flutter/material.dart';
import '../../models/room_request_model.dart';
import '../../models/room_model.dart';
import '../../services/database_helper.dart';

class RoomRequestsScreen extends StatefulWidget {
  const RoomRequestsScreen({super.key});

  @override
  State<RoomRequestsScreen> createState() => _RoomRequestsScreenState();
}

class _RoomRequestsScreenState extends State<RoomRequestsScreen> {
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
        title: const Text('Room Change Requests',
            style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        backgroundColor: const Color(0xFF1A1D2E),
        elevation: 0,
      ),
      body: FutureBuilder<List<dynamic>>(
        // Load requests, rooms, and students concurrently
        future: Future.wait([
          _dbHelper.getPendingRoomRequests(),
          _dbHelper.getAllRooms(),
          _dbHelper.getUsersByRole('student'),
        ]),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}', style: const TextStyle(color: Colors.redAccent)));
          }

          final requests = snapshot.data![0] as List<RoomRequestModel>;
          final rooms = snapshot.data![1] as List<RoomModel>;
          final students = snapshot.data![2] as List<Map<String, dynamic>>;

          if (requests.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.white24),
                  SizedBox(height: 16),
                  Text("No pending room change requests",
                      style: TextStyle(color: Colors.white54, fontSize: 16)),
                ],
              ),
            );
          }

          // Build quick lookup maps
          final studentMap = {for (var s in students) s['uid']: s['name'] ?? 'Unknown'};
          final roomMap = {for (var r in rooms) r.id: r};

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: requests.length,
            itemBuilder: (context, index) {
              final req = requests[index];
              final studentName = studentMap[req.studentId] ?? 'Unknown Student';
              final oldRoom = roomMap[req.currentRoomId];
              final newRoom = roomMap[req.requestedRoomId];

              // Edge cases (room got deleted somehow)
              if (oldRoom == null || newRoom == null) {
                return const Card(child: ListTile(title: Text('Invalid request data')));
              }

              final isNewRoomFull = newRoom.occupantIds.length >= newRoom.capacity;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                color: const Color(0xFF1E2233),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colors.blueAccent.withOpacity(0.15),
                            child: const Icon(Icons.person, color: Colors.blueAccent),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(studentName,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                Text('Requested on: ${req.timestamp.toString().split('.')[0]}',
                                    style: const TextStyle(color: Colors.white54, fontSize: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildRoomBox('Current Room', oldRoom.roomNumber, oldRoom.type, false),
                          const Icon(Icons.arrow_forward_ios, color: Colors.white38, size: 16),
                          _buildRoomBox('Requested Room', newRoom.roomNumber, newRoom.type, isNewRoomFull),
                        ],
                      ),
                      const SizedBox(height: 20),
                      if (isNewRoomFull)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.redAccent.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.redAccent.withOpacity(0.3)),
                          ),
                          child: const Text(
                            'Warning: Requested room is full. You cannot accept this request.',
                            style: TextStyle(color: Colors.redAccent, fontSize: 12),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _handleRequest(req, oldRoom, newRoom, 'rejected'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.redAccent,
                                side: const BorderSide(color: Colors.redAccent),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Reject'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: isNewRoomFull ? null : () => _handleRequest(req, oldRoom, newRoom, 'approved'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isNewRoomFull ? Colors.grey : Colors.greenAccent,
                                foregroundColor: Colors.black,
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                              child: const Text('Accept', style: TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildRoomBox(String label, String number, String type, bool isFull) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF121420),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: isFull ? Colors.redAccent : Colors.white12),
          ),
          child: Column(
            children: [
              Text('Room $number',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 2),
              Text(type, style: const TextStyle(color: Colors.blueAccent, fontSize: 10)),
            ],
          ),
        ),
      ],
    );
  }

  void _handleRequest(RoomRequestModel req, RoomModel oldRoom, RoomModel newRoom, String action) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${action == 'approved' ? 'Accept' : 'Reject'} Request?'),
        content: Text('Are you sure you want to $action this room change request?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: action == 'approved' ? Colors.green : Colors.red),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      // 1. Update request status
      await _dbHelper.updateRoomRequestStatus(req.id, action);

      if (action == 'approved') {
        // 2. Perform the actual room swap database transaction
        // Remove from old room
        final oldOccupants = List<String>.from(oldRoom.occupantIds)..remove(req.studentId);
        await _dbHelper.updateRoomOccupants(oldRoom.id, oldOccupants);

        // Add to new room
        final newOccupants = List<String>.from(newRoom.occupantIds)..add(req.studentId);
        await _dbHelper.updateRoomOccupants(newRoom.id, newOccupants);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Request $action successfully')),
        );
        setState(() {}); // Refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating request: $e')),
        );
      }
    }
  }
}
